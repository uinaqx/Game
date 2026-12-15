// Capture WebGL directly. The menu prints and film index are stills of the actual playable models.
const fs=require('node:fs'),path=require('node:path');
module.exports=async p=>{
 const store=path.resolve(__dirname,'../work/prints');
 fs.mkdirSync(store,{recursive:true});
 const names=await p.evaluate(()=>Object.keys(reels));
 names.length=17;
 const cut=[4,4,0,1,2,1,1,2,3,1,0,4,2,2,4,4,1];
 const items=[...names.map((id,i)=>[id,cut[i]]),...Array.from({length:10},(_,i)=>['beast'+i,i]),['hero',1],['port',16],['crown',13],['forest',8],['cedar',3],['pool',29],['temple',23],['sun',0],['yard',1],['whaleStreet',31],['bells',19],['clock',22],['bridge',10],['bloom',25]];
 for(let [id,i] of items){
  const data=await p.evaluate(([id,i])=>{
   if(reel)endReel();
   if(id.startsWith('beast')){
    if(i<7)startHunt(i);else{startHunt(0);B=kinEnemy(['medusa','manta','ticker'][i-7],[0,0,0])}
    B.pos=[0,0,0];B.yaw=-.32;B.wait=100;guideT=opening=0;
    P.pos=[0,0,-6.27];P.fade=1;actorList=[P,B];stage=B.variant??stage;
    elapsed=({0:1.38,1:2.61,5:.81,6:.28})[i]||1.51;
    pose(P,false);pose(B,false);
    const [dist,height,above,fov]=[[6.31,2.44,.11,.454],[7.37,2.1,.37,.413],[4.29,2.83,.04,.418],[6.5,2.41,.06,.438],[6.17,1.66,.31,.412],[4.869,2.276,.02,.449],[6.91,2.79,.28,.452],[4.68,1.651,0,.41],[4.14,1.42,0,.41],[4.31,1.27,0,.418]][i];
    camera=focusPoint([-.2,height+above,-dist],[i===1?.36:.07,height,-.11],fov);
   }else if(reels[id]||id==='hero'){
    openKing();startReel(id==='hero'?'crossing':id,null,null,true);
    for(let j=0;j<i;j++)cutNext();
    elapsed=1.13;reel.t=1.36;filmTick(.016);
    if(id==='hero')camera.fov=.341
   }else{
    openKing();quest.cleared=[4,8,20,27,30];quest.seen=lands.map((_,i)=>i);arrive(i);
    P.fade=1;B.fade=1;elapsed=2.47;
    const c=centre(i),rel=(x,y,z)=>plus(c,[x,y,z]);
    let from=rel(-4,3.1,10.8),aim=rel(0,2.24,-4);
    if(id==='sun'){from=[.21,7.71,141.8];aim=[-3,10.69,112]}
    if(id==='forest'){from=rel(-8,2.59,12);aim=rel(6,4.61,-6)}
    if(id==='clock'){from=rel(-8,4.64,4);aim=rel(3,4,-7)}
    if(id==='whaleStreet'){from=rel(0,3.34,-12);aim=rel(0,2.88,9)}
    if(id==='port'){from=rel(2,2.98,8);aim=rel(-13,4.17,-8)}
    if(id==='pool'){from=rel(6,2.48,2);aim=rel(21,1.96,1)}
    if(id==='temple'){from=rel(6,2.32,-5);aim=rel(17,6,-19)}
    camera=focusPoint(from,aim,.399)
   }
   render();if(gl.getError())throw Error('print '+id);
   return canvas.toDataURL('image/webp',.895).split(',')[1]
  },[id,i]);
  fs.writeFileSync(path.join(store,id+'.webp'),Buffer.from(data,'base64'));console.log(id)
 }
}
