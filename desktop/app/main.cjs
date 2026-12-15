'use strict';
const {app,BrowserWindow,Menu,dialog,protocol,session,ipcMain,screen}=require('electron');
const fs=require('node:fs'),path=require('node:path');
const {GameStore}=require('./storage.cjs');
// Prefer the OS graphics driver. Only retry once if the offline renderer cannot obtain WebGL2.
const software=process.argv.includes('--ink-software');
const portable=process.argv.includes('--ink-portable');
if(software){
 app.commandLine.appendSwitch('use-gl','angle');
 app.commandLine.appendSwitch('use-angle','swiftshader');
 app.commandLine.appendSwitch('disable-gpu-compositing')
}else if(process.platform==='win32'){
 // Ask ANGLE for the faster adapter on switchable-graphics notebooks. Respect
 // OS policy and the normal Chromium driver safety checks.
 app.commandLine.appendSwitch('force_high_performance_gpu')
}
app.setName('烬月 · 墨海绘卷');
app.setAppUserModelId('AshenMoon.InkSea');
app.setPath('userData',path.join(app.getPath('appData'),'AshenMoon'));
app.commandLine.appendSwitch('disable-background-networking');
app.commandLine.appendSwitch('autoplay-policy','no-user-gesture-required');
protocol.registerSchemesAsPrivileged([{scheme:'ash',privileges:{standard:true,secure:true,supportFetchAPI:true}}]);
const entry='ash://game/index.html',root=path.join(__dirname,'game');
const types={'.html':'text/html; charset=utf-8','.js':'application/javascript; charset=utf-8','.webp':'image/webp','.woff2':'font/woff2','.bin':'application/octet-stream','.ogg':'audio/ogg','.mp3':'audio/mpeg'};
function serve(req){
 const url=new URL(req.url),file=url.pathname.slice(1);
 if(req.method!=='GET'||url.host!=='game'||! /^(?:index\.html|game\.js|assets\/[a-zA-Z0-9_-]+\.(?:bin|ogg|mp3|woff2|webp))$/.test(file))
  return new Response('',{status:404});
 const data=fs.readFileSync(path.join(root,file));
 return new Response(data,{headers:{
  'Content-Type':types[path.extname(file)],
  'Content-Security-Policy':"default-src 'self'; script-src 'self'; script-src-attr 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' blob: data:; media-src 'self' blob:; connect-src 'self'; object-src 'none'; frame-src 'none'; base-uri 'none'; form-action 'none'",
  'X-Content-Type-Options':'nosniff'
 }})
}
let win,store,timer,failure=false,restarting=false;
function flush(){
 clearTimeout(timer);
 try{store?.flush();failure=false}catch{
  if(!failure&&!win?.isDestroyed())win.webContents.send('save-failure');
  failure=true
 }
}
function linked(event){
 return win&&!win.isDestroyed()&&event.sender===win.webContents&&event.senderFrame?.url===entry
}
function bindIPC(){
 ipcMain.on('archive-open',event=>{
  event.returnValue=linked(event)?{software,state:store.bad?'bad':store.recovered?'backup':'ok',values:{...store.data}}:{state:'bad',values:{}}
 });
 ipcMain.on('archive-write',(event,k,v)=>{
  if(!linked(event)||!store.set(k,v))return;
  clearTimeout(timer);timer=setTimeout(flush,80)
 });
 ipcMain.on('graphics-fallback',e=>{
  if(!linked(e)||software||restarting)return;
  restarting=true;flush();
  if(portable){app.exit(79);return}
  app.relaunch({args:['--ink-software']});app.quit()
 });
 ipcMain.on('game-exit',e=>{if(linked(e))app.quit()});
 ipcMain.handle('display-toggle',e=>{
  if(!linked(e))return;
  const full=!win.isFullScreen();win.setFullScreen(full);return full
 });
 ipcMain.handle('save-photo',async(e,bytes)=>{
  if(!linked(e)||dialogOpen||!(bytes instanceof Uint8Array)||bytes.length<33||bytes.length>46000000)return '';
  const png=Buffer.from(bytes.buffer,bytes.byteOffset,bytes.byteLength);
  if(png.readBigUInt64BE(0)!==0x89504e470d0a1a0an||png.toString('ascii',12,16)!=='IHDR')return '';
  const width=png.readUInt32BE(16),height=png.readUInt32BE(20);
  if(!width||!height||width*height>11500000)return '';
  try{
   const folder=path.join(app.getPath('pictures'),'Ashen Moon');
   await fs.promises.mkdir(folder,{recursive:true});
   const name='InkSea-'+Date.now()+'.png';
   await fs.promises.writeFile(path.join(folder,name),png,{flag:'wx'});
   return name
  }catch{return ''}
 });
 let dialogOpen=false;
 ipcMain.handle('journey-copy',async(e,text)=>{
  if(!linked(e)||dialogOpen||typeof text!=='string'||text.length>131072)return false;
  try{
   dialogOpen=true;
   const {canceled,filePath}=await dialog.showSaveDialog(win,{title:'备份旅程',defaultPath:'AshenMoon-journey.json',filters:[{name:'烬月存档',extensions:['json']}]});
   if(canceled||!filePath)return null;
   await fs.promises.writeFile(filePath,text,'utf8');return true
  }catch{return false}finally{dialogOpen=false}
 });
 ipcMain.handle('journey-read',async e=>{
  if(!linked(e)||dialogOpen)return null;
  try{
   dialogOpen=true;
   const {canceled,filePaths:[name]}=await dialog.showOpenDialog(win,{title:'选取旅程备份',properties:['openFile'],filters:[{name:'烬月存档',extensions:['json']}]});
   if(canceled||!name)return null;
   if(!name.toLowerCase().endsWith('.json')||(await fs.promises.stat(name)).size>524288)return '';
   return await fs.promises.readFile(name,'utf8')
  }catch{return ''}finally{dialogOpen=false}
 })
}
function start(){
 store=new GameStore(path.join(app.getPath('userData'),'saves'));
 protocol.handle('ash',serve);
 session.defaultSession.setPermissionRequestHandler((web,permission,cb)=>cb(web===win?.webContents&&['pointerLock','fullscreen'].includes(permission)));
 session.defaultSession.setPermissionCheckHandler((web,permission)=>web===win?.webContents&&['pointerLock','fullscreen'].includes(permission));
 const area=screen.getPrimaryDisplay().workAreaSize;
 const w=Math.floor(Math.min(software?1000:1600,area.width*.91,(area.height-62)*16/9));
 Menu.setApplicationMenu(null);
 win=new BrowserWindow({
  useContentSize:true,width:w,height:Math.floor(w*9/16),minWidth:800,minHeight:496,
  title:app.getName(),backgroundColor:'#0b1820',show:false,autoHideMenuBar:true,
  fullscreen:store.data['ashmoon.fullscreen']==='1',
  webPreferences:{preload:path.join(__dirname,'preload.cjs'),nodeIntegration:false,
   contextIsolation:true,sandbox:true,webSecurity:true,devTools:false,spellcheck:false,webgl:true}
 });
 win.webContents.setWindowOpenHandler(()=>({action:'deny'}));
 win.webContents.on('will-navigate',e=>e.preventDefault());
 win.webContents.on('will-attach-webview',e=>e.preventDefault());
 win.webContents.on('render-process-gone',(_e,info)=>{
  if(!win.isDestroyed()&&info.reason!=='clean-exit'){
   flush();
   if(!dialog.showMessageBoxSync(win,{message:'画面进程停止，是否从最近的记录重新进入？',buttons:['重新进入','退出游戏']}))win.reload();
   else app.quit()
  }
 });
 for(const evt of ['enter-full-screen','leave-full-screen'])win.on(evt,()=>{
  const full=win.isFullScreen();store.set('ashmoon.fullscreen',full?'1':'0');flush();win.webContents.send('display-changed',full)
 });
 win.once('ready-to-show',()=>win.show());
 win.on('close',flush);
 bindIPC();
 win.loadURL(entry).catch(()=>{if(restarting||win.isDestroyed())return;dialog.showErrorBox('烬月','未能读取游戏资源，请完整解压游戏再启动。');app.quit()})
}
if(!app.requestSingleInstanceLock())app.quit();
else{
 app.on('second-instance',()=>{if(!win)return;if(win.isMinimized())win.restore();win.show();win.focus()});
 app.on('window-all-closed',()=>app.quit());
 app.on('before-quit',flush);
 app.whenReady().then(start).catch(e=>{dialog.showErrorBox('烬月','无法启动游戏。'+e.message);app.quit()})
}
