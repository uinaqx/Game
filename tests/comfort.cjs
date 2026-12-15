// Sample actual presentation poses, without drawing the whole animation.
// Only the GPU uniform checks need a frame. A test profile is used.
const assert=require('node:assert/strict');
module.exports=async p=>{
 const title=()=>p.evaluate(()=>{
  const view=(x,time)=>{
   portalX=portalY=x;menuTime=time;
   cameraStep(.016,true);
   return [...camera.p,camera.yaw,camera.pitch,camera.roll,camera.fov]
  };
  const badge=getComputedStyle($('brand'));
  const duration=badge.animationName==='none'?0:parseFloat(badge.animationDuration);
  return {drift:hypot(...sub(view(-.2,.1),view(.4,7))),duration}
 });
 const motion=async value=>{
  await p.emulateMedia({reducedMotion:value});
  await p.waitForFunction(v=>systemMotion.matches===v,value==='reduce',{polling:30});
 };
 try{
  await motion('no-preference');
  await p.evaluate(()=>{toMenu();document.body.dataset.motion='full'});
  const full=await title();
  assert(full.drift>.01&&full.duration>.01,'missing title movement in full mode');
  await p.evaluate(()=>{document.body.dataset.motion='low'});
  const quiet=await title();
  assert(quiet.drift<1e-8&&quiet.duration<.001,'low-motion title');
  await p.evaluate(()=>{document.body.dataset.motion='full'});
  await motion('reduce');
  const system=await title();
  assert(system.drift<1e-8&&system.duration<.001,'system low-motion title');
  await motion('no-preference');
  console.log('Title',{full,quiet,system});
  const data=await p.evaluate(()=>{
   const saved={subtleInk,inkPulse,inkSetting:readValue('ashmoon.subtle'),shakes,blurPower,flash,original:readValue(saveKey)};
   const rows=[0,.5,1],report={};
   const levels=(name,series)=>{
    const [off,low,high]=series;
    if(!(off<1e-6&&high>1e-5&&low>high*.34&&low<high*.66))throw Error(name+' '+JSON.stringify(series));
    report[name]=series
   };
   try{
    startGame();opening=0;shake=0;
    // Freeze the base shot and measure the shot's added push, roll and FOV.
    for(const tier of ['perfect','block']){
     const impacts=rows.map(n=>{
      shakes=n;camRigReset();cameraStep(0,true);
      const start=camera;
      camRigTrigger(tier,P.heart,[1,1,1]);camRigStep(.04);cameraStep(0,true);cameraEffects();
      return [hypot(...sub(start.p,camera.p)),abs(start.fov-camera.fov),abs(camera.roll)]
     });
     for(const [index,label] of ['push','FOV','roll'].entries())levels(tier+' '+label,impacts.map(row=>row[index]))
    }
    camRigReset();cameraStep(0,true);
    const off=camera,savedMove={type:P.type,t:P.t,kata:P.kata};
    Object.assign(P,{type:'wildGoose',t:.32,kata:{}});
    const link=rows.map(n=>{
     shakes=n;cameraStep(0,true);cameraEffects();
     return [abs(camera.p[1]-off.p[1]),abs(camera.pitch-off.pitch),abs(camera.fov-off.fov)]
    });
    Object.assign(P,savedMove);
    for(const [index,label] of ['height','pitch','FOV'].entries())levels('link '+label,link.map(row=>row[index]));
    // Eclipse warnings lift the camera to reveal the floor. An inactive
    // parry shot must not cancel that lift or hide a pending warning.
    const prior=B.act;
    try{
     shakes=0;B.act='omen';hunt={eclipse:true,rite:{lift:1}};
     cameraStep(.016,true);const revealed=camera;
     camRigTrigger('perfect',P.heart,[1,1,1]);camRigStep(.04);cameraStep(.016,true);cameraEffects();
     const jump=hypot(...sub(camera.p,revealed.p));
     if(hunt.rite.lift!==1||jump>1e-6)throw Error('omen lift interrupted '+jump);
     report.omenJump=jump
    }finally{B.act=prior;hunt=null;camRigReset()}
    // On the rim of the trial arena the boom already avoids pillars.
    // A disabled parry dolly must not cancel that clearance for a frame.
    const home=[P.pos,B.pos];shakes=0;
    let jumps=0,compressed=0;
    for(let i=0;i<60;i++){
     const ray=forwardAt(i*TAU/60);
     P.pos=mul(ray,9.83);B.pos=mul(ray,7.7);pose(P,false);
     camRigReset();cameraStep(0,true);cameraEffects();
     const raw=camera.p.slice();
     openSight(0);const before=camera.p.slice();
     if(hypot(...sub(before,raw))>.5)compressed++;
     camRigTrigger('perfect',P.heart,[1,1,1]);camRigStep(.04);cameraStep(0,true);cameraEffects();openSight(.016);
     jumps=max(jumps,hypot(...sub(camera.p,before)))
    }
    if(!compressed||jumps>1e-6)throw Error('zero-shake boom pop '+JSON.stringify({compressed,jumps}));
    report.boom={compressed,jumps};
    [P.pos,B.pos]=home;pose(P,false);
    camRigReset();cameraStep(0,true);P.q=100;startRain();
    if(!rain)throw Error('no finale');
    const dropPose=(t,n)=>{
     shakes=n;rain.t=t;rainCamera();cameraEffects();
     return [camera.p[1],camera.fov,camera.roll]
    };
    const drops=rows.map(n=>{
     // Once the lens has finished easing, the dolly is linear. Subtract
     // this slow travel using a centred second difference to isolate shake.
     const samples=Array.from({length:111},(_,i)=>dropPose(DROP+.17+i*.001,n));
     return [0,1,2].map(j=>max(...samples.slice(19,-19).map((a,i)=>
      abs(2*a[j]-samples[i][j]-samples[i+38][j]))))
    });
    for(const [index,label] of ['height','FOV','roll'].entries())levels('drop '+label,drops.map(row=>row[index]));
    // Check what reaches the post shader, including when ink AA is enabled.
    const uniforms=rows.map(n=>{
     dropPose(DROP+.01,n);subtleInk=n===0;blurPower=n;flash=.3;render();
     const post=programs.post.p,read=k=>gl.getUniform(post,gl.getUniformLocation(post,k));
     const result=[read('radialBlur')[2],read('bloomCut')[1],read('flash')];
     if(gl.getError()||gl.isContextLost())throw Error('comfort GL');
     return result
    });
    levels('radial blur',uniforms.map(a=>a[0]));
    if(!(uniforms[0][1]<.2*uniforms[2][1]&&uniforms[0][2]<.5*uniforms[2][2]&&uniforms[2][1]>.9&&uniforms[2][2]>.2))throw Error('reduced flashes '+JSON.stringify(uniforms));
    report.post=uniforms;
    inkPulse=0;toggleInk(-1);
    if(inkPulse!==2||!subtleInk||readValue('ashmoon.subtle')!=='2')throw Error('off preference');
    dropPose(DROP+.005,1);flash=.3;camRig.active=true;camRig.flashAge=.01;
    render();
    const post=programs.post.p,read=k=>gl.getUniform(post,gl.getUniformLocation(post,k));
    const suppressed=[read('bloomCut')[1],read('flash'),read('clashFlash')[2]];
    if(suppressed.join()!=='0,0,-1')throw Error('unwanted screen flash '+suppressed);
    report.off=suppressed;camRigReset();
    toggleInk(-1);if(!subtleInk||inkPulse!==1)throw Error('soft preset');
    toggleInk(-1);if(subtleInk||inkPulse!==0)throw Error('normal preset');
    return report
   }finally{
    if(rain)endRain(true);
    toMenu();writeValue(saveKey,saved.original);cached=readSave();
    inkPulse=saved.inkPulse;writeValue('ashmoon.subtle',saved.inkSetting);subtleInk=saved.subtleInk;shakes=saved.shakes;blurPower=saved.blurPower;flash=saved.flash;
    updatePreferences()
   }
  });
  console.log('Camera and final pass',JSON.stringify(data))
 }finally{await p.emulateMedia({reducedMotion:null})}
}
