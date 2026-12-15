const path=require('path'),fs=require('fs');
module.exports=async(p)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(100);
 let result=await p.evaluate(()=>{
  function trace(kind){
   let free=kind==='run'||kind==='turn'||kind==='stop'||kind==='reverse';
   openKing();P.pos=[3.8,6,142];P.yaw=freeYaw=0;keys={};let v=kind==='jog'||kind==='back'||kind==='right'||kind==='left'||kind==='diagonal';
   if(v){startGame();opening=0;P.pos=[0,0,kind==='back'?1:7];B.pos=[0,0,-5];B.wait=300;P.yaw=0}
   let rows=[];
   for(let j=0;j<455;j++){
    keys={KeyW:free||kind==='jog'||kind==='diagonal',KeyD:kind==='right'||kind==='diagonal',KeyS:kind==='back',KeyA:kind==='left'};
    if(kind==='turn'&&j>158)keys={KeyD:true};
    if(kind==='stop'&&j>143&&j<271)keys={};
    if(kind==='reverse'&&j>176)keys={KeyS:true};
    tick(1/240);
    let m=P.mats,points=[...P.pos];
    for(let name of ['body','head','armL','armR','foreL','foreR','thighL','thighR','shinL','shinR','footL','footR','blade'])points.push(...xf(m[name],0,0,0));
    for(let side of ['L','R'])points.push(...xf(m['foot'+side],0,-.077,-.196),...xf(m['foot'+side],0,-.077,.086),...xf(m['fore'+side],0,-.293,0));
    points.push(...P.tip);rows.push([P.gait,P.yaw,P.drive,P.sprint,...points])
   }
   return rows
  }
  return Object.fromEntries(['run','jog','back','right','diagonal','turn','stop','reverse'].map(k=>[k,trace(k)]))
 });
 fs.writeFileSync(path.resolve(__dirname,(process.env.TAG||'after')+'trace.json'),JSON.stringify(result))
}
