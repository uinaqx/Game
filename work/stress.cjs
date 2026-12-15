module.exports=async(p,shot)=>{
 const errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(90);
 let res=await p.evaluate(async()=>{
  window.ck=(v,m)=>{if(!v)throw Error(m)};
  window.run=n=>{for(let i=0;i<n*120;i++)tick(1/120)};
  window.duelAt=(i,d=2.39)=>{startHunt(i);P.pos=[0,0,d];B.pos=[0,0,0];B.wait=100;P.yaw=0;B.yaw=PI;opening=0;cameraStep(0,true);pose(P,false);pose(B,false)};
  let success=[],bad=[];
  for(let i of [0,1,3]){
   startHunt(i);
   for(let name of new Set(wildOrders[B.skin])){
    duelAt(i);attackEnemy(name);let time=B.wind;
    run(time-.14);let red=B.unblock;ck(red||goldCue(),'no cue '+name);
    if(red){keys.KeyD=true;push('roll')}else push('guard');
    run(.206);
    ck(P.hp===P.maxhp&&(!red?stats.parries===1:stats.dodges>0),'evade '+name);
    duelAt(i);attackEnemy(name);run(time+.096);ck(P.hp<P.maxhp,'missed '+name);
    for(let a of actorList)for(let [key,v] of Object.entries(a.mats)){
     ck(meshes[a.skin+'_'+key],key);if(!v.every(Number.isFinite))bad.push(name+key)
    }
    success.push(name)
   }
  }
  ck(!bad.length,bad.join(','));
  let result=[];
  for(let i=0;i<4;i++){
   startHunt(i);let phase=false;
   for(let j=0;j<120*145&&mode==='play';j++){
    let d=dist(),atk=B.act==='strike',remaining=atk?B.wind-B.t:99,red=B.unblock;
    keys.KeyW=d>2.29&&!atk;keys.KeyS=false;
    if(!rain&&!closing){
     if(P.q>=100&&B.act!=='change')push('ultimate');
     else if(atk&&remaining>0&&remaining<.137){
      if(red&&P.act!=='roll')push('roll');else if(!red&&!covered(B))push('guard')
     }else if(P.act==='idle'&&!queue){
      if(B.act==='stun'&&d<3.01)push('light');
      else if(!atk&&B.act!=='change'&&d<3.24&&qSegments()>0&&qSegments()<3&&meterTarget())push('ultimate');
      else if(!atk&&B.act!=='change'&&d<2.6&&P.st>29)push('light');
      else if(atk&&remaining<-.087&&B.dur-B.t>.298&&d<2.58&&P.st>34)push('light')
     }
    }
    tick(1/120);phase||=!!B.phase;
   }
   result.push([i,mode,P.hp,B.hp,stats.parries,stats.dodges,stats.finals,phase,Math.round(clock)]);
   ck(mode==='report'&&hunt.won,'failed '+JSON.stringify(result));
  }
  return {success,result}
 });
 console.log(res);
 if(errors.length)throw Error(errors.join(' / '))
}
