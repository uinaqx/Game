// A guided continuous UI recording. Use tests/run.cjs and an empty CAPTURES
// folder. Rendering and DOM compositing are by the actual game and Chromium.
'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const env=process.env;
const fps=24,total=576;
const events=new Map([
 [19,['ArrowDown']],[31,['ArrowUp']],
 [42,['Enter','Escape','warmup']],[65,['+F1']],[98,['-F1','+w']],[108,['-w']],
 [118,['Tab']],[138,['g']],[154,['t']],[178,['e']],[198,['w']],[215,['/']],
 [238,['Escape','Escape','Escape']],[252,['ArrowDown']],[263,['Enter']],[282,['e']],[303,['e']],
 [324,['Escape','n']],[347,['@#library aside button:nth-of-type(3)']],[369,['@[data-paper="0"]']],
 [396,['ArrowRight']],[422,['ArrowRight']],[450,['Escape','Escape']],
 [467,['o']],[483,['t']],[499,['4']],[512,['@#lens-sky']],[530,['@#lensPresets [data-preset="3"]']],
 [548,['4','h']],[549,['+s']],[561,['-s']]
]);
const checks={
 0:['menu',0],19:['menu',1],31:['menu',0],
 42:['play',false],65:['play',true],98:['play',false],
 118:['atlas',0],138:['atlas',0],154:['atlas',0],178:['atlas',1],215:['atlas',1],
 238:['pause',0],252:['pause',1],263:['help',0],282:['help',1],303:['help',2],
 324:['library','log',-1],347:['library','history',-1],369:['library','history',0],
 396:['library','history',1],422:['library','history',2],450:['pause',0],
 467:['photo',false,false,0,false],483:['photo',true,false,0,false],499:['photo',true,true,0,false],
 530:['photo',true,true,3,false],548:['photo',true,false,3,true]
};
const fileHash=file=>crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
module.exports=async page=>{
 const dir=path.resolve(env.CAPTURES),start=Date.now(),proof=!!Number(env.PROOF);
 const meta={htmlHash:fileHash(env.HTML),size:page.viewportSize(),fps,total,proof,detail:env.DETAIL};
 const name=path.join(dir,'take.json');
 if(fs.existsSync(name))assert.deepEqual(JSON.parse(fs.readFileSync(name)),meta,'Use a new directory for a different game or resolution');
 fs.mkdirSync(dir,{recursive:true});fs.writeFileSync(name,JSON.stringify(meta,null,2));
 const cd=await page.context().newCDPSession(page);
 await cd.send('Animation.enable');await cd.send('Animation.setPlaybackRate',{playbackRate:0});
 await page.evaluate(async()=>{
  // Studio audio is the built-in alternative on a fresh private test profile.
  legacySFX=false;audioStart();await decoded;
  window.toneEvents=[];window.takeFrame=0;
  const origPlay=playFx;
  playFx=(key,gain,from=0,to=20,rate=1,group='',tail=.066,pan=0,delay=0,bus=actionBus)=>{
   if(key==='ink_ui')toneEvents.push({frame:takeFrame,key,gain,from,to,rate,pan,delay});
   return origPlay(key,gain,from,to,rate,group,tail,pan,delay,bus)
  };
  const seen=new WeakMap();
  window.seekInk=clock=>{
   // Advance native CSS/WAAPI effects in their own easing curves. During
   // expensive GPU frames wall-clock time does not advance this timeline.
   for(const a of document.getAnimations()){
    if(!seen.has(a)){a.pause();seen.set(a,clock)}
    a.currentTime=clock-seen.get(a)
   }
  };
  window.pressFrame=(i,wantRender)=>{
   if(mode==='play'||mode==='menu'){
    for(let k=0;k<5;k++)tick(1/120);
    if(wantRender){
     const saved=camera;
     if(mode==='play'){camera={...saved,p:saved.p.slice()};cameraEffects();openSight(1/24)}
     render();camera=saved
    }
    updateHud();
   }
   if(mode==='photo'){
    if(wantRender)tickLens(1/24);
    else if(keys.KeyS){pausedRender=true;tickLens(1/24)}
   }
   seekInk(i*1000/24);
   return mode==='play'?[mode,detailVisible()]:mode==='atlas'?[mode,chartLeaf]:
    mode==='library'?[mode,reading.tab,reading.index]:mode==='help'?[mode,helpChapter]:
    mode==='photo'?[mode,!!lens.tray,lens.grid,lens.sky,lens.hide]:[mode,selected]
  };
  uiMode();await document.fonts.ready
 });
 const log=[];
 async function issue(key){
  if(key==='warmup'){
   // Skip the opening cinematic and its location card, then record in order.
   await page.evaluate(()=>{
    if(mode!=='play'||zone!==0)throw Error('Cape entrance missing');
    for(let j=0;j<371;j++){tick(1/120);if(j%5===4)updateHud()}
   });
  }else if(key.startsWith('@')){
   const selector=key.slice(1),box=await page.locator(selector).boundingBox();
   assert(box&&box.width>0,'Missing action '+selector);
   await page.mouse.click(box.x+box.width*.5,box.y+box.height*.5)
  }else if(key[0]==='+')await page.keyboard.down(key.slice(1));
  else if(key[0]==='-')await page.keyboard.up(key.slice(1));
  else await page.keyboard.press(key)
 }
 const pathAt=i=>path.join(dir,String(i).padStart(5,'0')+'.jpg');
 for(let i=0;i<total;i++){
  const ops=events.get(i)||[];
  if(ops.length){
   await page.evaluate(i=>takeFrame=i,i);
   for(const k of ops)await issue(k)
  }
  const record=!proof||ops.length||i%24===13||i===total-1;
  const file=pathAt(i),exists=fs.existsSync(file)&&env.OVERWRITE!=='1';
  const draw=record&&!exists||i===117||i===548;
  const actual=await page.evaluate(([i,draw])=>pressFrame(i,draw),[i,draw]);
  if(checks[i])assert.deepEqual(actual,checks[i],'frame '+i+' expected '+checks[i]+' got '+actual);
  if(i===0||ops.length){
   await page.evaluate(async()=>{
    await document.fonts.ready;
    await Promise.all([...document.images].filter(im=>im.offsetWidth).map(im=>im.decode()));
    if(gl.isContextLost()||gl.getError())throw Error('GPU error')
   });
   log.push({frame:i,time:i/fps,keys:ops,screen:actual})
  }
  if(record&&!exists){
   const image=await cd.send('Page.captureScreenshot',{format:'jpeg',quality:96,optimizeForSpeed:true});
   fs.writeFileSync(file+'.part',Buffer.from(image.data,'base64'));fs.renameSync(file+'.part',file)
  }
  if(i%12===0||ops.length||i===total-1)console.log(i,actual,ops.join(' '),Math.round((Date.now()-start)/1000)+'s');
 }
 const tones=await page.evaluate(()=>toneEvents);
 assert(tones.length>12,'Expected the studio gesture bank to play');
 fs.writeFileSync(path.join(dir,'cues.json'),JSON.stringify({log,tones},null,2));
 console.log(total,'frames,',tones.length,'studio cues',meta)
}
