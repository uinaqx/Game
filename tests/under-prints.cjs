// Photo prints for the third chart. Portraits 0-9 are from the surface expedition.
const fs=require('node:fs'),path=require('node:path');
module.exports=async p=>{
 const target=path.resolve(process.env.PRINT_DIR||path.join(__dirname,'../work/prints'));fs.mkdirSync(target,{recursive:true});
 const scenes={arrival:4,descent:1,scales:2,carried:0,affidavit:4,witness:0,rollcall:0,clearpage:2,school:33,glass:34,corals:35,shells:41,stacks:38,theatre:40,dam:42,office:47};
 const items=[...Object.entries(scenes),...Array.from({length:6},(_,i)=>['beast'+(i+10),i])];
 for(const [name,i] of items){
  const data=await p.evaluate(([name,i])=>{
   if(reel)endReel();
   if(name.startsWith('beast')){
    startHunt(i%3+7);
    if(i>=3)B=kinEnemy(deepKinds[i],[0,0,0]);
    actorList=[P,B];P.pos=[0,0,-6];P.fade=1;B.pos=[0,0,0];B.wait=31;
    elapsed=1.37;
    const [yaw,dist,height,above,fov]=[[-.781,5.29,1.99,.59,.446],[-.52,7.53,1.91,.86,.39],[-.246,6.33,2.21,.36,.413],[-.624,3.56,1.25,.17,.38],[-.882,3.407,1.38,.36,.39],[-.33,3.79,.97,.47,.397]][i];
    B.yaw=yaw;stage=B.variant;opening=guideT=0;pose(P,false);pose(B,false);
    camera=focusPoint([-.22,height+above,-dist],[i===0||i===4?.49:0,height,-.32],fov);
   }else if(reels[name]){
    openKing();startReel(name,null,null,true);
    for(let k=0;k<i;k++)cutNext();
    elapsed=1.24;reel.t=1.54;filmTick(.017)
   }else{
    openKing();quest.cleared=lands.map((l,i)=>i);arrive(i);P.fade=B.fade=1;elapsed=2.16;
    const rel=(x,y,z)=>plus(centre(i),[x,y,z]);
    let from=rel(2.11,3.2,11),aim=rel(-7,4.31,-6),fov=.36;
    if(i===34){from=rel(-1.83,2.67,3.99);aim=rel(.74,2.68,-3.9)}
    if(i===35){from=rel(.88,2.67,1);aim=rel(16,5.8,5.1)}
    if(i===41){from=rel(-1,2.33,-.62);aim=rel(-6,5,-18)}
    if(i===38){from=rel(-4.67,5.29,8.33);aim=rel(7,7.64,-14)}
    if(i===40){from=rel(-5,3.68,12.5);aim=rel(9,7.29,-9)}
    if(i===42){from=rel(-1.7,2.18,4.6);aim=rel(-2,1.73,2.3);fov=.686}
    camera=focusPoint(from,aim,fov)
   }
   render();if(gl.getError())throw Error(name);
   return canvas.toDataURL('image/webp',.9).split(',')[1]
  },[name,i]);
  fs.writeFileSync(path.join(target,name+'.webp'),Buffer.from(data,'base64'));console.log(name)
 }
}
