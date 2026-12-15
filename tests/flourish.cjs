// Exercise the actual swap, fifth contact, parry and stagger hooks. Geometry
// checks use the shared interleaved FX buffer, not a copy of the drawing code.
// FLOURISH_PAIRS=1 also renders matched normal / restrained camera stills.
module.exports=async (p,shot)=>{
 const state=await p.evaluate(()=>({
  quality,lightweight,subtleInk,standard,motion:document.body.dataset.motion
 }));
 await p.evaluate(()=>{
  window.sealTest={
   check(value,message){
    if(!value)throw Error(message+' '+JSON.stringify([mode,P?.type,P?.stance,P?.act,B?.act,quality,stats]))
   },
   setup(style=0,foe=2){
    standard=true;lightweight=false;subtleInk=false;document.body.dataset.motion=this.quiet?'low':'full';
    startHunt(foe);B.wait=100;P.pos=[0,0,1.26];B.pos=[.1,0,-1.05];
    P.yaw=face(P,B);B.yaw=face(B,P);P.stance=style;opening=guideT=0;
    keys={};prevButtons=[];mouseGuard=mouseCut=false;
    pose(P,false);pose(B,false);cameraStep(0,true);this.run(.065)
   },
   run(t){for(let i=0;i<Math.round(t*120);i++)tick(1/120)},
   mesh(){
    // Frame stepping skips render(), including refreshing the camera basis.
    const {yaw,pitch,roll=0}=camera;
    camF=[-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)];
    const right=[cos(yaw),0,-sin(yaw)],up=cross(right,camF);
    camRight=plus(mul(right,cos(roll)),mul(up,sin(roll)));
    camUp=sub(mul(up,cos(roll)),mul(right,sin(roll)));
    const last=fxcount;fxcount=0;flourishDraw();
    const xyz=fxdata.slice(0,fxcount);fxcount=last;
    this.check(xyz.length%30===0&&xyz.every(Number.isFinite),'invalid triangle stream');
    return xyz
   },
   measure(){return this.mesh().length/10},
   combatState(){
    return JSON.stringify([P.hp,P.st,P.q,P.fire,P.stance,P.combo,P.act,P.t,P.inv,P.pos,
     B.hp,B.post,B.act,B.t,B.ink,B.pos,queue,freeze,slow,stats,bonus,elapsed,clock,rings.length,sparks.length])
   },
   parry(breaking){
    this.setup();if(breaking)B.post=poise(B)-3;
    attackEnemy('cut');B.t=B.wind-.025;push('guard');this.run(breaking?.86:.437)
   },
   finish(style){
    this.setup(style);
    keys.KeyJ=true;push('light');
    for(let i=0;i<430&&stats.hits<5;i++)tick(1/120);
    keys.KeyJ=false;this.run(.241);
    this.check(stats.hits===5&&P.type===currentDance()[4],'fifth contact')
   },
   capture(low){
    document.body.dataset.motion=low?'low':'full';render();
    const pixels=new Uint8Array(W*H*4);
    gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
    if(low){this.base=pixels;return}
    const a=this.base;let changed=0;
    this.check(a.length===pixels.length,'capture size changed');
    for(let i=0;i<a.length;i+=4){
     if(abs(a[i]-pixels[i])+abs(a[i+1]-pixels[i+1])+abs(a[i+2]-pixels[i+2])>35)changed++
    }
    delete this.base;
    return {changed,total:W*H}
   }
  }
 });
 console.log('brush effects',await p.evaluate(()=>{
  const t=sealTest,ok=t.check,counts={};
  const checkMark=name=>{
   const before=t.combatState(),a=t.mesh(),b=t.mesh();
   ok(a.length>0&&a.length===b.length&&a.every((v,i)=>v===b[i]),'unstable '+name);
   ok(before===t.combatState(),'drawing wrote to combat');
   counts[name]=a.length/10;
   return a
  };
  quality=1;t.setup();changeStance();t.run(.242);
  const bamboo=checkMark('bamboo');
  pauseToggle();t.run(.79);pauseToggle();
  ok(t.measure()===bamboo.length/10,'pause changed mark');
  openPhoto();t.run(.55);
  ok(mode==='photo'&&lens.people&&t.measure()===bamboo.length/10,'photo changed mark');
  lens.dist=.76;applyPhoto();ok(!t.measure(),'near camera clipping');
  exitPhoto();ok(t.measure()===bamboo.length/10,'photo exit');
  for(const key of ['motion','subtleInk','compat']){
   document.body.dataset.motion=key==='motion'?'low':'full';subtleInk=key==='subtleInk';lightweight=key==='compat';
   ok(!t.measure(),'not suppressed in '+key)
  }
  lightweight=false;subtleInk=false;
  changeStance();t.run(.248);const wave=checkMark('wave');
  ok(wave.length!==bamboo.length||wave.some((v,i)=>v!==bamboo[i]),'schools visually identical');
  const high=wave.length;quality=0;
  ok(t.measure()>0&&t.measure()*20<high,'low detail budget');
  quality=1;
  const end=fxdata.length-30,saved=fxcount;fxcount=end;flourishDraw();
  ok(fxcount===end,'must yield before FX capacity');fxcount=saved;
  attackEnemy('cut');B.t=B.wind-parryWindow();ok(!t.measure(),'gold warning hidden');
  attackEnemy('slam');ok(!t.measure(),'red warning hidden');
  act(B,'idle');sigil([10,0,0],2,1.72,amber);ok(t.measure()>0,'unrelated trap');
  sigil(P.pos,2,1.72,amber);ok(!t.measure(),'overlapping trap');
  sigils=[];t.run(.83);ok(!t.measure(),'unexpired stance');
  t.parry(false);ok(stats.parries===1,'parry missed');checkMark('parry');
  t.run(.63);ok(!t.measure(),'unexpired parry');
  t.setup();attackEnemy('cut');B.t=B.wind-.017;P.st=0;push('guard');
  P.t=P.guardTime+.042;t.run(.34);
  ok(!stats.parries&&!t.measure(),'ordinary guard must not give parry feedback');
  t.parry(true);ok(B.act==='stun','no stagger');checkMark('brokenSeal');
  push('light');tick(1/120);
  ok(P.type==='riposte'&&!t.measure(),'stagger mark remained during execution');
  t.run(.48);ok(stats.ripostes===1&&!t.measure(),'mark after execution');
  t.parry(true);t.run(1.57);
  ok(B.act!=='stun'&&!t.measure(),'mark after natural recovery');
  for(const style of [0,1]){
   t.finish(style);checkMark('fifth'+style);
   t.run(.84);ok(!t.measure(),'unexpired finisher');
   t.setup(style);B.pos=[0,0,-15];P.combo=3;P.comboT=.82;push('light');t.run(.62);
   ok(P.type===currentDance()[4]&&!stats.hits&&!t.measure(),'whiff painted a hit');
  }
  // Replay the inputs on the same combat clock. Check the hook itself as
  // well as the draw-only checks above, including hit stop and slow motion.
  for(const play of [()=>t.parry(true),()=>t.finish(0),()=>t.finish(1)]){
   const trace=quiet=>{
    t.quiet=quiet;play();
    ok((t.measure()===0)===quiet,'unexpected motion setting');
    return JSON.stringify([P.hp,P.st,P.q,P.fire,P.stance,P.combo,P.act,P.t,P.pos,B.hp,B.post,
     B.act,B.t,B.ink,B.pos,freeze,slow,stats,clock])
   };
   ok(trace(true)===trace(false),'flourish changed combat outcomes')
  }
  let samples=0,peak=0,litePeak=0;
  for(let i=0;i<huntBook.length;i++){
   t.setup(i%2,i);
   // Three enemies can stagger in the same wide stroke. The execution marker
   // belongs solely to the current lock and must follow a lock change.
   const others=[actor('sentinel',[1.71,0,-.38],PI,1.18,500,ice),actor('shade',[-1,0,.13],PI,1.07,500,lilac)];
   actorList.push(...others);roster=[B,...others];
   for(const actor of actorList.slice(1))against(actor,()=>{pose(actor,false);actor.post=poise(actor);checkBoss()});
   for(const actor of roster)ok(actor.act==='stun','multi-target stagger');
   for(const actor of roster){
    focusEnemy(actor);actor.t=.5;const one=checkMark('focus');
    ok(one.length<=2400,'stacked stagger ornaments');
   }
   against(others[0],()=>{attackEnemy('cut');B.t=B.wind-.124});
   ok(!t.measure(),'off-target gold cue');act(others[0],'idle');
   for(let k=0;k<12;k++)changeStance();
   flourishCue('parry',B,P.heart);flourishCue('final',B,B.heart);
   for(let j=0;j<64;j++){
    elapsed+=.0095;flourishTick(.0095);
    quality=1;peak=max(peak,t.measure());quality=0;litePeak=max(litePeak,t.measure());samples++
   }
   quality=1;retryHunt();ok(!t.measure(),'stale mark on respawn')
  }
  ok(peak<=1900&&litePeak<=600,'FX budget');
  return {counts,peak,litePeak,samples}
 }));
 await p.emulateMedia({reducedMotion:'reduce'});
 await p.evaluate(()=>{
  const t=sealTest;t.setup();changeStance();t.run(.241);
  t.check(systemMotion.matches&&!t.measure(),'OS motion preference')
 });
 await p.emulateMedia({reducedMotion:null});
 if(process.env.FLOURISH_PAIRS==='1'){
  for(const name of ['ink','water','parry','break','final-ink','final-water','photo','scenery']){
   await p.evaluate(name=>{
    const t=sealTest;quality=1;
    if(name==='parry'||name==='break')t.parry(name==='break');
    else if(name.startsWith('final'))t.finish(+(name==='final-ink'));
    else{t.setup(+(name==='water'));changeStance();t.run(.268)}
    if(prizeTimer){clearTimeout(prizeTimer);prizeTimer=null}
    queuedPrize.length=0;$('honor').hidden=true;updateHud();
    if(name==='photo'||name==='scenery'){
     openPhoto();lens.yaw+=.39;lens.people=name==='photo';lens.hide=true;applyPhoto()
    }
    t.capture(true)
   },name);
   await shot('flourish-'+name+'-quiet');
   const delta=await p.evaluate(()=>sealTest.capture(false));
   const invalid=name==='scenery'?delta.changed!==0:delta.changed<2||delta.changed>delta.total*.06;
   if(invalid)throw Error(name+' coverage '+JSON.stringify(delta));
   console.log('pixel coverage',name,delta);
   await shot('flourish-'+name);
   await p.evaluate(()=>{if(mode==='photo')exitPhoto()})
  }
 }
 await p.evaluate(saved=>{
  delete window.sealTest;quality=saved.quality;lightweight=saved.lightweight;subtleInk=saved.subtleInk;
  standard=saved.standard;document.body.dataset.motion=saved.motion;hunt=null;toMenu()
 },state)
}
