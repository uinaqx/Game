// Run on an isolated Linux Xvfb display only, with xdotool and the packaged
// app.asar installed in ELECTRON_RUNNER's resources, just like desktop.cjs.
const {_electron}=require('playwright-core');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
if(process.platform!=='linux'||!process.env.ELECTRON_RUNNER||process.env.ASHEN_TEST_DISPLAY!=='isolated')throw Error('Isolated Xvfb display required');
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'ink-mouse-'));
const mouse=(...args)=>execFileSync('xdotool',args.map(String),{encoding:'utf8'}).trim();
(async()=>{
 let app;
 try{
  app=await _electron.launch({executablePath:process.env.ELECTRON_RUNNER,
   args:['--ink-software','--disable-dev-shm-usage'],timeout:90000,
   env:{...process.env,HOME:dir,XDG_CONFIG_HOME:dir,XDG_DATA_HOME:dir,XDG_CACHE_HOME:dir}});
  const p=await app.firstWindow({timeout:90000});
  p.on('pageerror',e=>console.error('Error:',e.message));
  p.on('console',m=>{if(m.type()==='error')console.error(m.text().slice(0,150))});
  await p.waitForFunction(()=>window.ready,null,{polling:100,timeout:90000});
  p.on('console',m=>{if(m.text().startsWith('[mouse]'))console.log(m.text())});
  await p.evaluate(()=>{
   const log=(...msg)=>console.info('[mouse]',performance.now().toFixed(0),mode,...msg);
   const capture=canvas.requestPointerLock.bind(canvas);
   canvas.requestPointerLock=function(){
    log('capture',navigator.userActivation.isActive);
    const r=capture();
    r.then(()=>log('success'),e=>log('failure',e.name,e.message));return r
   };
   document.addEventListener('pointerlockchange',()=>log('locked',!!document.pointerLockElement));
   window.addEventListener('keydown',ev=>log('keydown',ev.code),true)
  });
  const bounds=await app.evaluate(({BrowserWindow})=>{
   const w=BrowserWindow.getAllWindows()[0];w.focus();return w.getContentBounds()
  });
  async function expect(m,locked){
   try{
    await p.waitForFunction(([m,l])=>mode===m&&(document.pointerLockElement===canvas)===l,[m,locked],{timeout:6800,polling:40})
   }catch(e){
    console.log('Unexpected state',await p.evaluate(()=>[mode,!!document.pointerLockElement,notice,document.hasFocus(),window.ready]));
    throw e
   }
   console.log(m,locked?'locked':'free')
  }
  // Read the X server directly. Electron's screen point may be cached while
  // the pointer is outside its windows or the renderer is busy.
  const cursor=()=>{
   const pos=Object.fromEntries(mouse('getmouselocation','--shell').split('\n').map(line=>line.split('=')));
   return {x:Number(pos.X),y:Number(pos.Y)}
  };
  const inside=({x,y})=>x>=bounds.x&&y>=bounds.y&&x<bounds.x+bounds.width&&y<bounds.y+bounds.height;
  console.log('Window bounds',bounds);
  await expect('menu',false);
  const button=await p.locator('#menu button').first().boundingBox();
  mouse('mousemove',bounds.x+Math.round(button.x+0.5*button.width),bounds.y+Math.round(button.y+0.5*button.height),'click',1);
  await expect('film',false);
  // Let the initiating click's activation expire, then finish the last shot
  // from the animation loop, without a fresh gesture from the automation API.
  await p.evaluate(()=>{
   window.lockAfterFilm=new Promise(resolve=>{
    const check=()=>{
     if(navigator.userActivation.isActive){setTimeout(check,120);return}
     reel.index=reel.lines.length-1;reel.t=reel.len;
     setTimeout(()=>resolve([mode,!!document.pointerLockElement]),950)
    };
    check()
   })
  });
  await new Promise(r=>setTimeout(r,6600));
  const entry=await p.evaluate(()=>window.lockAfterFilm);
  console.log('End of film without user activation',entry);
  if(!entry[1])mouse('key','w');
  await expect('play',true);
  await p.evaluate(()=>{window.motion={distance:0,events:0,heading:freeYaw};document.addEventListener('mousemove',e=>{
   if(document.pointerLockElement===canvas){motion.distance+=e.movementX;motion.events++}
  })});
  for(let i=0;i<32;i++)mouse('mousemove_relative','--',115,0,'sleep','0.042');
  await p.waitForFunction(()=>motion.distance>2*innerWidth&&Math.abs(freeYaw-motion.heading)>.2,null,{timeout:5000});
  const result=await p.evaluate(()=>({...motion,turn:freeYaw-motion.heading,locked:document.pointerLockElement===canvas}));
  const end=await cursor();
  console.log('Relative motion',result,'OS pointer',end);
  assert.ok(inside(end)&&result.locked);
  mouse('key','Escape');await expect('pause',false);
  // The OS can finish restoring the old pointer position asynchronously.
  // Move it outside, then check it stays free across several input events.
  mouse('mousemove',8,8,'sleep',.12,'mousemove',22,18,'sleep',.1);
  const free=cursor();console.log('Released OS pointer',free);
  assert.deepEqual(free,{x:22,y:18});assert.ok(!inside(free));
  mouse('mousemove',bounds.x+120,bounds.y+145);
  mouse('key','Return');await expect('play',true);
  mouse('key','v');await expect('play',false);
  mouse('key','v');await expect('play',true);
  mouse('key','Tab');await expect('atlas',false);
  mouse('key','Tab');await expect('play',true);
  await app.evaluate(({BrowserWindow})=>BrowserWindow.getAllWindows()[0].hide());
  await expect('pause',false);
  console.log('Pointer containment, manual release and native focus loss OK')
 }finally{
  if(app)await app.close();
  fs.rmSync(dir,{recursive:true,force:true})
 }
})().catch(e=>{console.error(e);process.exitCode=1});
