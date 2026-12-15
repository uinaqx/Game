module.exports=async (page,shot)=>{
 const names=await page.evaluate(()=>{
  openKing();return Object.keys(insertCues)
 });
 const stages=new Set();
 for(const tag of names){
  const id=await page.evaluate(tag=>{
   if(reel)endReel();
   const name=Object.keys(reels).find(k=>reels[k][3].includes(tag));
   if(name){startReel(name);while(reel.tag!==tag)cutNext()}
   else startReel(null,null,[18,'书信','wright',[tag],['pair'],'letters']);
   for(let t of [0,.13,.37,.71,.97]){
    reel.t=reel.len*t;filmAct(.01);filmCamera();
    if(!reel.stage||!camera.p.every(Number.isFinite)||reel.stage.models.some(([id,T])=>!meshes[id]||!T.every(Number.isFinite)))throw Error(tag)
   }
   return reel.stage.id
  },tag);
  if(stages.has(id))continue;
  stages.add(id);
  await page.evaluate(()=>{reel.t=.681*reel.len;filmTick(.01);render()});
  await shot('prop-'+id)
 }
 console.log(names.length,'cues',stages.size,'sets')
}
