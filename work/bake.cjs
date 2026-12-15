// Extract one in-place stride at a steady 8.67 m/s for the editable Blender preview.
const path=require('path'),fs=require('fs');
module.exports=async page=>{
 const data=await page.evaluate(()=>{
  window.requestAnimationFrame=()=>1;openKing();P.pos=[4,6,143];P.yaw=freeYaw=0;keys={KeyW:true};
  let hz=1.07+.1165*8.67,dt=1/(hz*29*5);
  for(let j=0;j<295;j++)tick(dt);
  P.gait=3;P.feet={};P.drive=P.sprint=P.carry=1;
  let result=[];
  for(let i=0;i<29;i++){
   pose(P,false);let parts={};
   for(let [k,m] of Object.entries(P.mats)){
    let local=Array.from(m);for(let j=0;j<3;j++)local[12+j]-=P.pos[j];
    if(!local.every(Number.isFinite))throw Error(k);
    parts[k]=local
   }
   const world=P.mantle.p,m=P.mats.cape,points=[];
   for(let j=0;j<world.length;j+=3){
    let x=world[j]-m[12],y=world[j+1]-m[13],z=world[j+2]-m[14];
    for(let k of [0,4,8])points.push(+(x*m[k]+y*m[k+1]+z*m[k+2]).toFixed(6))
   }
   result.push({phase:i/29,parts,cloth:points});
   for(let j=0;j<5;j++)tick(dt)
  }
  return result
 });
 fs.writeFileSync(path.join(__dirname,'run-pose.json'),JSON.stringify(data))
}
