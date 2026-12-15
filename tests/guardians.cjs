module.exports=async(p,shot)=>{
 await require('./pilot.cjs')(p);
 for(let i=0;i<6;i++){
  console.log(await p.evaluate(i=>{
   startHunt(7+i%3);
   if(i>=3){B=kinEnemy(deepKinds[i],[0,0,-2.1]);actorList=[P,B]}
   B.pos=[0,0,-1.9];P.pos=[0,0,i>=3?1.66:4.27];B.yaw=face(B,P);B.wait=60;opening=guideT=0;
   cameraStep(0,true);for(let j=0;j<86;j++)tick(1/120);
   render();updateHud();return [B.label,B.heart,Object.keys(B.mats).length]
  },i));await shot('guardian'+i)
 }
 console.log(await p.evaluate(()=>{
  let results=[];
  for(const k of deepKinds){
   startHunt(7);B=kinEnemy(k,[0,0,-1.93]);actorList=[P,B];guideT=opening=0;
   const f=kinOf(B);
   for(const name of new Set([...f.order,...(f.late||[])])){
    P.pos=[0,0,1.44];P.inv=4;P.hp=100;B.pos=[0,0,-1.91];B.hp=B.maxhp;B.phase=+!!f.boss;sigils=[];
    attackEnemy(name);
    for(let j=0;j<230;j++){
     tick(.009);
     if(![...B.tip,...B.base,...B.heart,...Object.values(B.mats).flatMap(v=>Array.from(v))].every(Number.isFinite))throw Error(k+' '+name)
    }
   }
  }
  for(let s of [false,true]){
   standard=s;
   for(let i=7;i<huntBook.length;i++){startHunt(i);let r=pilot();results.push(r);if(!hunt.won)throw Error('defeat '+r)}
  }
  return results
 }))
}
