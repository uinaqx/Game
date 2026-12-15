module.exports=async(p,shot)=>{
 console.log(await p.evaluate(()=>{
  const check=(v,msg)=>{if(!v)throw Error(msg)};
  embark();
  check(reel&&mode==='film'&&reel.id==='arrival','intro');endReel();
  const results={};
  for(let id of Object.keys(reels)){
   const before=JSON.stringify(quest);
   startReel(id,null,null,true);
   let hero=reel.restore.P;
   let unique=new Set();
   while(reel){
    const line=reel.tag;unique.add(line);
    reel.t=.9;filmTick(.025);
    const vectors=[camera.p,...actorList.flatMap(a=>Object.values(a.mats))];
    for(let m of vectors)check(m.every(Number.isFinite),'invalid joint '+line);
    check([camera.yaw,camera.pitch,camera.fov].every(Number.isFinite),'camera '+line);
    cutNext()
   }
   check(P===hero&&mode==='play'&&JSON.stringify(quest)===before,'replay mutation '+id);
   results[id]=unique.size
  }
  return results
 }));
 for(const [id,index] of [['arrival',0],['arrival',3],['arrival',4],['arrival',5],['crossing',1],['crab',2],['ink',3],['paper',1],['home',0],['home',3],['throne',4]]){
  await p.evaluate(([id,index])=>{
   if(reel)endReel();
   startReel(id);
   for(let j=0;j<index;j++)cutNext();
   reel.t=1.69;for(let i=0;i<20;i++)filmTick(.016);
   render()
  },[id,index]);
  await shot(id+index)
 }
 await p.evaluate(()=>{endReel();quest.cleared.push(13);storyChoice();render()});await shot('judgment')
}
