module.exports=async(p,shot)=>{
 for(let i of [4,5,6,7,8,9]){
  console.log(await p.evaluate(i=>{
   if(i<7)startHunt(i);else{startHunt(0);B=kinEnemy(['medusa','manta','ticker'][i-7],[0,0,-2]);actorList=[P,B]}
   B.pos=[0,0,-1.9];P.pos=[0,0,i>6?1.75:3.5];B.yaw=face(B,P);B.wait=60;opening=guideT=0;
   cameraStep(0,true);
   for(let i=0;i<80;i++)tick(1/120);
   render();updateHud();return [B.label,B.heart,...[B].map(a=>Object.keys(a.mats).length)]
  },i));
  await shot('hunt'+i)
 }
 for(let i of [16,19,22,25,29,30,31]){
  await p.evaluate(i=>{
   openKing();quest.cleared=[...Array(32).keys()];arrive(i);P.pos=plus(centre(i),[0,0,8]);freeYaw=i===31?Math.PI:0;
   guideT=enterTime=0;look=-.09;cameraStep(0,true);for(let j=0;j<4;j++)tick(.008);
   render();updateHud()
  },i);await shot('isle'+i)
 }
}
