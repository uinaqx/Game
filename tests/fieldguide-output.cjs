// Optional high-resolution check. One 4K exposure, even in a small browser.
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
module.exports=async(p,shot)=>{
 const viewport=p.viewportSize();
 await p.evaluate(()=>{
  openKing();stopVoice();arrive(0);
  enterTime=0;elapsed=1.193;
  if(FieldGuide.tally())throw Error('fresh profile required')
 });
 await p.keyboard.press('o');await p.keyboard.press('3');
 for(let i=0;i<2;i++)await p.keyboard.press('6');
 await p.evaluate(()=>{
  Object.assign(lens,{focus:plus(FieldGuide.habitats[0].pos,[.839,.633,1.012]),yaw:-.528,pitch:-.061,dist:4.52,fov:.315});
  applyPhoto()
 });
 const received=p.waitForEvent('download',{timeout:240000});
 await p.keyboard.press('Enter');
 const file=await received;
 const data=fs.readFileSync(await file.path()),W=data.readUInt32BE(16),H=data.readUInt32BE(20);
 console.log('high-res PNG',W,H,data.length);
 assert.equal(Math.max(W,H),3840);assert.ok(Math.abs(W/H-viewport.width/viewport.height)<.01);
 if(process.env.CAPTURES)fs.writeFileSync(path.join(process.env.CAPTURES,'field-4k.png'),data);
 assert.equal(await p.evaluate(()=>FieldGuide.known(0)&&FieldGuide.tally()===1&&gl.getError()===0),true);
 await p.keyboard.press('Escape');
 await p.evaluate(()=>{render();openBook('fauna');$('statusToast').hidden=true});
 for(const v of [[960,540],[768,576],[1024,440]]){
  await p.setViewportSize({width:v[0],height:v[1]});
  const result=await p.evaluate(async()=>{
   await $('fieldCollection').querySelector('img').decode();
   const sheet=$('sheet'),list=$('contents');
   return [sheet.scrollHeight-sheet.clientHeight,list.scrollWidth-list.clientWidth,list.scrollHeight-list.clientHeight,gl.getError()]
  });
  console.log('layout',v,result);
  assert.ok(result.every(d=>d<=1)&&!result.at(-1),'layout or GL error');
  if(v[0]===960)await shot('field-large')
 }
 await p.setViewportSize(viewport);await p.evaluate(()=>closeBook())
}
