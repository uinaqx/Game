// Measure contact at real action boundaries, including clocks kept by the finisher.
module.exports=async (p,shot)=>{
 const result=await p.evaluate(()=>{
  const ok=(v,label)=>{if(!v)throw Error(label+' '+JSON.stringify({move:P.type,at:P.t,freeze,stats}))};
  const setup=(group=false)=>{
   quest=hunt=expedition=drill=null;mode='play';standard=true;bonus=[];streak=0;
   stats={hits:0,parries:0,dodges:0,ripostes:0};spawn(2);
   P.pos=[0,0,1.19];P.fire=P.st=100;
   B=actor('sentinel',[0,0,-.93],PI,1.14,5000,ice);
   actorList=[P,B];if(group)actorList.push(actor('shade',[.46,0,-.7],PI,1.09,5000,lilac));
   for(const a of actorList){pose(a,false);a.wait=90}
   keys={};prevButtons=[];mouseGuard=mouseCut=false;
   guideT=opening=0;cameraStep(0,true);
  };
  const run=(sec,dt=.005)=>{for(let i=0;i<Math.round(sec/dt);i++)tick(dt)};
  const until=(fn,dt=.005)=>{
   for(let i=0;i<Math.ceil(4/dt)&&!fn();i++)tick(dt);
   ok(fn(),'action timeout')
  };
  const start=type=>{
   if(type==='surge'||type==='rain'){P.q=type==='surge'?40:100;push('ultimate')}
   else startArt(type)
  };
  const durations={},saved={shakes,subtleInk,lightweight,motion:document.body.dataset.motion};
  try{
   for(const type of [...Object.keys(arts),'rain']){
    if(type==='stillWater')continue; // a hold, no hit test until release
    setup();P.stance=Number(!!strokeNames[type]);start(type);
    const count=type==='surge'?3:type==='dawn'?5:kataMoves[type]?.beats.length||1;
    const times=durations[type]=[];
    for(let i=0;i<count;i++){
     until(()=>stats.hits===i+1);
     const h=P.impact,duration=rain?rain.hold:freeze;
     ok(h&&duration>=.03&&duration<=.14&&h.points.length===1,'missing or doubled stop '+type);
     ok(B.struck&&B.hit>0&&B.mats.body.every(Number.isFinite),'missing reaction');
     times.push(Math.round(duration*1000));
     const token=[P.t,B.t,elapsed,clock,B.hp,P.st,P.inv].join();
     tick(duration-.001);
     ok(token===[P.t,B.t,elapsed,clock,B.hp,P.st,P.inv].join(),'pose leaked during stop');
     const at=elapsed;tick(.005);
     ok(abs(elapsed-at-.004)<1e-6,'overshoot lost '+type)
    }
    run(1.6);
    ok(!P.impact&&!B.struck&&!freeze&&!rain&&stats.hits===count,'failed recovery '+type)
   }
   ok(durations.heavy[0]>durations.reed[0]&&durations.rain[0]>durations.heavy[0],'weight');
   for(const m of ['surge','dawn','mirrorStep','snowWake','wildGoose']){
    ok(durations[m].at(-1)>durations[m][0],'missing final accent '+m)
   }
   let timings=0;
   for(const dt of [1/90,1/120,1/144,1/240]){
    setup(true);start('wheel');until(()=>stats.hits,dt);
    const h=P.impact,begin=elapsed;
    ok(h.points.length===2&&stats.hits===2&&freeze===h.stop,'one stop per sweep');
    const frames=Math.ceil(h.stop/dt)+1;
    for(let i=0;i<frames;i++)tick(dt);
    ok(abs(elapsed-begin-frames*dt+h.stop)<1e-7,'step rate '+dt);timings++
   }
   for(const type of ['reed','heavy','surge']){
    setup();P.pos=[0,0,9];B.pos=[0,0,-9];start(type);
    for(let i=0;i<200;i++){tick(.01);ok(!freeze&&!P.impact&&!stats.hits,'whiff '+type)}
   }
   for(const cmd of ['guard','roll']){
    setup();start('heavy');until(()=>stats.hits);push(cmd);
    ok(!freeze&&P.act===cmd,'defense during stop')
   }
   setup();push('light');until(()=>stats.hits);push('heavy');until(()=>kataHeavy.has(P.type));
   ok(stats.hits===1,'lost buffered hit');
   setup();start('heavy');until(()=>stats.hits);run(.02);
   const still=P.impact.age;
   pauseToggle();run(.5);pauseToggle();
   ok(P.impact.age===still&&freeze>0,'pause advanced stop');
   lightweight=false;subtleInk=false;document.body.dataset.motion='full';
   const base=camera;
   const punch=amount=>{
    shakes=amount;camera={...base,p:base.p.slice()};cameraEffects();
    const strength=abs(camera.fov-base.fov)+abs(camera.roll-base.roll)+hypot(...sub(camera.p,base.p));
    camera=base;return strength
   };
   const power=[0,.5,1].map(punch);
   ok(power[0]===0&&power[2]>.02&&abs(power[1]*2-power[2])<1e-6,'camera factor '+power);
   const mesh=()=>{
    const last=fxcount;fxcount=0;contactRays();
    const n=fxcount;fxcount=last;
    ok(n%30===0&&fxdata.slice(0,n).every(Number.isFinite),'rays buffer');return n
   };
   ok(mesh()>0,'no hit detail');
   for(const setting of ['low','soft']){
    document.body.dataset.motion=setting==='low'?'low':'full';subtleInk=setting==='soft';
    ok(!mesh()&&!punch(1),'reduced effects '+setting)
   }
   const duration=freeze;run(.01);
   ok(abs(duration-freeze-.01)<1e-7,'low motion changed gameplay');
   for(let i=0;i<huntBook.length;i++){
    startHunt(i);opening=0;B.wait=50;P.pos=[0,0,1.1];B.pos=[0,0,-.94];
    start('reed');until(()=>stats.hits);
    ok(Object.values(B.mats).every(m=>m.every(Number.isFinite)),'rig '+B.skin)
   }
   setup();takeDamage(15);const light=freeze;
   setup();takeDamage(33);ok(freeze>light&&P.hit>0,'incoming hit weight');
   setup();start('rain');until(()=>rain.hit);push('guard');run(.02);
   ok(!rain&&!freeze&&P.t>.01,'finisher hold leaked');
   return {durations,timings,power,bosses:huntBook.length}
  }finally{
   ({shakes,subtleInk,lightweight}=saved);document.body.dataset.motion=saved.motion;toMenu()
  }
 });
 console.log('Contact stops (ms)',JSON.stringify(result));
 if(process.env.IMPACT_FRAME){
  await p.evaluate(()=>{
   startHunt(2);P.pos=[0,0,1.13];B.pos=[0,0,-.89];B.wait=60;opening=guideT=0;
   pose(P,false);pose(B,false);cameraStep(0,true);startArt('heavy');
   for(let i=0;i<91;i++)tick(.005);
   cameraEffects();render();updateHud()
  });
  await shot('impact')
 }
};
