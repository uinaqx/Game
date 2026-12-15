module.exports=async(p,shot)=>{
 await p.evaluate(()=>{openKing();quest.endings=['vigil'];quest.seen=lands.map((_,i)=>i);quest.cleared=[4,8,20,27,30,13];});
 for(let j of [32,34,36,38,41,43,45,47]){
  await p.evaluate(j=>{
   arrive(j);elapsed=j;freeYaw=j%3*.75;cameraStep(0,true);enterTime=0;
   render();updateHud()
  },j);
  await shot('depth'+j)
 }
}
