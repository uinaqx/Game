// Smoke-test the production app.asar in a matching Linux Electron runtime. No game records are shared.
// ELECTRON_RUNNER must point to the dedicated test runtime whose resources/app.asar has been staged.
const {_electron:electron}=require('playwright-core');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),assert=require('node:assert/strict');
if(process.platform!=='linux'||!process.env.ELECTRON_RUNNER)throw Error('Set ELECTRON_RUNNER to an isolated Linux Electron runtime');
const isolated=fs.mkdtempSync(path.join(os.tmpdir(),'inksea-profile-'));
const picture=path.join(isolated,'Pictures'),backup=path.join(isolated,'旅程 测试.json');
fs.mkdirSync(picture);
async function launch(){
 const app=await electron.launch({
  executablePath:path.resolve(process.env.ELECTRON_RUNNER),
  args:['--ink-software','--disable-dev-shm-usage',...(process.env.TEST_NO_SANDBOX==='1'?['--no-sandbox']:[])],
  env:{...process.env,HOME:isolated,XDG_CONFIG_HOME:isolated,XDG_CACHE_HOME:isolated,XDG_DATA_HOME:isolated},
  timeout:120000
 });
 const page=await app.firstWindow({timeout:120000});
 page.setDefaultTimeout(120000);
 const errors=[];
 page.on('console',m=>{if(m.type()==='error'&&!m.text().includes('Autofill'))errors.push(m.text().slice(0,200))});
 page.on('pageerror',e=>errors.push(e.message));
 await app.evaluate(({app,dialog},params)=>{
  app.setPath('pictures',params.picture);
  dialog.showSaveDialog=async()=>({filePath:params.backup,canceled:false});
  dialog.showOpenDialog=async()=>({filePaths:[params.backup],canceled:false});
 },{picture,backup});
 const folder=await app.evaluate(({app})=>app.getPath('userData'));
 assert.equal(path.resolve(folder),path.join(isolated,'AshenMoon'));
 await page.waitForFunction(()=>window.ready,{},{polling:200,timeout:160000});
 assert.equal(page.url(),'ash://game/index.html');
 const info=await page.evaluate(()=>[mode,desk.software,desk.state,Object.keys(meshes).length,lands.length,roads.length,Object.keys(sounds).length,oldFX,gl.getError()]);
 console.log('desktop',info);
 assert.equal(info[0],'menu');assert.equal(info[1],true);
 assert.equal(info.at(-1),0);
 assert.equal(info[4],48);assert.equal(info[5],65);
 return {app,page,errors}
}
(async()=>{
 let env;
 try{
  env=await launch();let {page,app,errors}=env;
  await page.keyboard.press('Enter');
  await page.waitForFunction(()=>mode==='film');
  await page.keyboard.press('Escape');
  await page.waitForFunction(()=>mode==='play');
  await page.evaluate(async()=>{
   P.pos=scrollSpot(0);interact();if(!quest.papers.includes(0))throw Error('Pickup');
   closeBook();openPhoto();await snapPhoto()
  });
  const photos=fs.readdirSync(path.join(picture,'Ashen Moon'));assert.equal(photos.length,1);
  const png=fs.readFileSync(path.join(picture,'Ashen Moon',photos[0]));
  console.log('Native PNG',png.readUInt32BE(16),png.readUInt32BE(20),png.length);
  assert.equal(png.readBigUInt64BE(),0x89504e470d0a1a0an);assert(png.length>10000);
  await page.evaluate(async()=>{
   exitPhoto();pauseToggle();await exportProgress();
   if(!honors.has('photo'))throw Error('photo award')
  });
  const data=JSON.parse(fs.readFileSync(backup,'utf-8'));
  assert.equal(data.format,'AshenMoon/1');assert.deepEqual(data.journey.papers,[0]);
  await page.evaluate(async()=>{
   toMenu();page('slots');inspectSlot(1);await importProgress();
   if(mode!=='verifyImport'||pendingSlot!==1)throw Error('import preview');
   applyImport()
  });
  assert.equal(await page.evaluate(()=>!!readSlot(1)?.papers.includes(0)),true);
  fs.writeFileSync(backup,'{"seen":[0],"at":9000}');
  await page.evaluate(async()=>{await importProgress();if(mode!=='slots'||!readSlot(1)?.papers.includes(0))throw Error('bad import replaced save')});
  assert.deepEqual(errors,[]);
  await app.close();env=null;
  const archive=path.join(isolated,'AshenMoon','saves','progress.json');
  assert(fs.existsSync(archive));
  env=await launch();
  assert.deepEqual(await env.page.evaluate(()=>[saveSlot,readSlot(0).papers,readSlot(1).papers,readSlot(2),honors.has('photo'),recordings.has('arrival')]),[1,[0],[0],null,true,true]);
  assert.deepEqual(env.errors,[]);
  await env.app.close();env=null;
  console.log('Independent saves, backup picker, invalid import, persistence, photo IPC and relaunch passed')
 }finally{
  if(env)await env.app.close();
  fs.rmSync(isolated,{recursive:true,force:true})
 }
})().catch(e=>{console.error(e);process.exitCode=1})
