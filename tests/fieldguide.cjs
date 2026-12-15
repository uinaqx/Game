// Actual O / 3 / Enter inputs and Chromium downloads in a disposable context.
// Only the camera coordinates and clock are set deterministically. Neither
// collection progress nor the animal's screen-space test is overridden.
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
module.exports=async(p,shot)=>{
 const captures=process.env.CAPTURES;
 const subjects=[
  // elapsed, aim relative to habitat, camera yaw, pitch, radius, tan(half vertical FOV).
  [1.193,[.839,.633,1.012],-.528,-.061,4.52,.315],
  [1.243,[0,.218,0],.59,.265,4.348,.377],
  [3.104,[.149,1.081,.111],.347,-.113,3.982,.414],
  [1.04,[0,1.066,0],-.679,-.055,3.072,.341],
  [2.53,[-1.162,-.621,1.927],-1.137,.633,6.311,.362],
  [.765,[0,1.355,0],-.051,-.266,4.117,.388],
  [.523,[-1.081,.493,-.426],-.311,-.293,3.393,.303],
  [2.426,[.563,.084,1.711],-.77,-.202,5.871,.374]
 ];
 const layout=()=>p.evaluate(()=>{
  const el=$('contents'),list=$('fieldCollection'),sheet=$('sheet');
  if(!list||!el||el.scrollHeight-el.clientHeight>1||el.scrollWidth-el.clientWidth>1||
     sheet.scrollHeight-sheet.clientHeight>1||sheet.scrollWidth-sheet.clientWidth>1)
   throw Error('field layout '+JSON.stringify([el.scrollHeight,el.clientHeight,el.scrollWidth,el.clientWidth,sheet.scrollHeight,sheet.clientHeight]));
  return [reading.page,reading.max,list.querySelectorAll('button[data-track]').length]
 });
 const openPhotoAt=async(id,override={})=>{
  await p.evaluate(([id,opts])=>{
   if(mode==='photo')exitPhoto();
   if(mode==='library')closeBook();
   const h=FieldGuide.habitats[id];
   arrive(h.isle);stopVoice();enterTime=0;$('statusToast').hidden=true;
   if(opts.block){
    P.pos=plus(h.pos,[0,0,1.52]);P.yaw=0;pose(P,false);cameraStep(0,true)
   }
  },[id,override]);
  await p.keyboard.press('o');
  if(!override.block)await p.keyboard.press('3');
  await p.evaluate(([id,preset,opts])=>{
   if(mode!=='photo'||!lens||lens.people!==!!opts.block)throw Error('photo input');
   const [t,focus,yaw,pitch,dist,fov]=preset,h=FieldGuide.habitats[id];
   elapsed=t;
   Object.assign(lens,{focus:plus(h.pos,focus),yaw,pitch,dist,fov});
   if(opts.crop)Object.assign(lens,{dist:2.44,fov:.184});
   if(opts.miss)lens.focus=plus(centre(zone),[-4,1.7,-5]);
   if(opts.block)Object.assign(lens,{focus:plus(h.pos,[0,.98,0]),yaw:0,pitch:0,dist:2.19,fov:.582});
   applyPhoto()
  },[id,subjects[id],override])
 };
 const shutter=async id=>{
  const download=p.waitForEvent('download',{timeout:120000});
  await p.keyboard.press('Enter');
  const file=await download;
  assert.match(file.suggestedFilename(),/^InkSea-\d+\.png$/);
  const bytes=fs.readFileSync(await file.path());
  assert.equal(bytes.toString('hex',0,8),'89504e470d0a1a0a');
  assert.ok(bytes.length>2048,'empty PNG');
  if(captures&&id>=0)fs.writeFileSync(path.join(captures,'field-'+id+'.png'),bytes);
  await p.waitForFunction(()=>!lens.saving,null,{polling:100});
  const info=await p.evaluate(id=>({
   id,badge:$('fieldNotice')?.dataset.state,recorded:FieldGuide.known(id),count:FieldGuide.tally(),
   thumb:readValue('ashmoon.fauna.photo.'+id)?.length,error:gl.getError(),W,H
  }),id);
  assert.equal(info.error,0);assert.equal(bytes.readUInt32BE(16),info.W);assert.equal(bytes.readUInt32BE(20),info.H);
  console.log('capture',JSON.stringify(info));return info
 };
 await p.evaluate(()=>{
  openKing();stopVoice();
  if(FieldGuide.tally()!==0)throw Error('use a fresh test profile');
  arrive(22);if(!enemies().length)throw Error('missing encounter');
  quest.cleared.push(22);arrive(0);openBook('fauna')
 });
 assert.deepEqual(await layout(),[0,2,4]);
 await shot('field-first');
 await p.locator('[data-track="2"]').click();
 await p.locator('#fieldPin').click();
 assert.equal(await p.evaluate(()=>quest.pin),7);
 await p.locator('#fieldPin').click();
 assert.equal(await p.evaluate(()=>quest.pin),-1);
 await openPhotoAt(0,{miss:true});assert.equal((await shutter(-1)).count,0);
 await openPhotoAt(2,{block:true});assert.equal((await shutter(-1)).count,0);
 await openPhotoAt(2,{crop:true});assert.equal((await shutter(-1)).count,0);
 await openPhotoAt(0);
 await p.evaluate(()=>tickLens(.016));
 await p.waitForFunction(()=>$('fieldNotice')?.dataset.state==='ready',null,{polling:50,timeout:5200});
 await shot('field-ready');
 // Fail the normal canvas export once. A valid preview alone must not grant an entry.
 await p.evaluate(async()=>{
  const encode=canvas.toBlob;
  canvas.toBlob=done=>done(null);
  try{await snapPhoto()}finally{canvas.toBlob=encode}
  if(FieldGuide.tally()||honors.has('fieldLens'))throw Error('failed export unlocked an entry')
 });
 const missed=[];
 for(let id=0;id<subjects.length;id++){
  if(id>0)await openPhotoAt(id);
  if(id===1)await p.keyboard.press('h');
  const state=await shutter(id);
  if(!state.recorded||!state.thumb)missed.push(id);
  if(id===0)assert.equal(await p.evaluate(()=>honors.has('fieldLens')),true);
  if(id===1)assert.equal(await p.locator('#fieldNotice').isVisible(),false)
 }
 assert.deepEqual(missed,[]);
 assert.equal(await p.evaluate(()=>FieldGuide.tally()===8&&honors.has('fieldAll')&&setting('fauna.mask.1',0,0,255)===255),true);
 await p.keyboard.press('Escape');
 await p.keyboard.press('n');
 await p.evaluate(()=>{changeShelf('fauna');$('statusToast').hidden=true});
 await p.locator('[data-track="2"]').click();
 await p.evaluate(()=>$('fieldCollection').querySelector('img').decode());
 assert.deepEqual(await layout(),[0,2,4]);
 await shot('field-filled');
 await p.keyboard.press('PageDown');
 await p.locator('[data-track="7"]').click();
 await p.evaluate(()=>$('fieldCollection').querySelector('img').decode());
 assert.deepEqual(await layout(),[1,2,4]);
 await shot('field-turtle');
 await p.evaluate(()=>closeBook());
 if(process.env.CHECK_RELOAD==='1'){
  await p.reload();
  await p.waitForFunction(()=>window.ready,null,{polling:200,timeout:120000});
  const restored=await p.evaluate(()=>{
   openBook('fauna');
   return [FieldGuide.tally(),honors.has('fieldLens'),honors.has('fieldAll'),$('fieldCollection').querySelector('img').src.startsWith('data:image/webp;base64,')]
  });
  assert.deepEqual(restored,[8,true,true,true]);
  await p.evaluate(()=>closeBook())
 }
}
