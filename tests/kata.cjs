// Regression tests for the original dance, its transitions and charge timing.
// Use the same input entry points, collision resolver and fixed steps as the game.
module.exports=async(p,shot)=>{
 const saved=await p.evaluate(()=>['ashmoon.lessons','ashmoon.advancedLessons',badgesKey].map(key=>[key,readValue(key)]));
 await p.evaluate(()=>{
  window.kataTest={
   ok(v,label){if(!v)throw Error(label+' '+JSON.stringify([mode,P?.act,P?.type,P?.t,P?.st,P?.counter,P?.stance,P?.combo,B?.act,B?.ink,stats,drill]))},
   run(sec,dt=.008){for(let i=0;i<Math.round(sec/dt);i++)tick(dt)},
   until(fn,limit=2,dt=.008){
    for(let i=0;i<Math.ceil(limit/dt)&&!fn();i++)tick(dt);
    this.ok(fn(),'Timed out waiting for '+fn.toString())
   },
   setup(stance=0){
    quest=hunt=expedition=drill=null;standard=true;mode='play';stats={parries:0,hits:0,ripostes:0,dodges:0};bonus=[];streak=0;spawn(2);B=actor('sentinel',[0,0,-.92],PI,1.17,5000,ice);
    P.pos=[0,0,1.27];P.stance=stance;P.q=0;P.fire=0;P.st=100;B.wait=100;
    keys={};prevButtons=[];isPad=false;mouseCut=mouseGuard=false;guideT=opening=0;actorList=[P,B];
    pose(B,false);pose(P,false);cameraStep(0,true)
   },
   link(){
    push('light');this.until(()=>P.done&&P.scored);changeStance();push('light');
    this.until(()=>!!P.kata)
   },
   perfect(){
    attackEnemy('slam');B.t=B.wind-.071;push('roll');this.until(()=>P.awarded)
   },
   charge(){
    keys.KeyK=true;push('heavy');this.until(()=>P.type==='stillWater')
   },
   draw(){
    render();updateHud();
    this.ok(!gl.getError()&&!gl.isContextLost(),'WebGL');
    this.ok(Object.values(P.mats).every(m=>Array.from(m).every(Number.isFinite)),'non-finite rig')
   }
  }
 });
 console.log('kata combat',await p.evaluate(()=>{
  const x=kataTest,ok=x.ok;let matrix=0;
  for(const dt of [1/144,1/120,1/100])for(const stance of [0,1]){
   x.setup(stance);x.link();let move=stance?'snowWake':'wildGoose';ok(P.type===move,'branch');
   ok(P.st===72,'light and transition cost');let peak=0;const contacts=[];
   for(let j=0;j<Math.ceil(1/dt);j++){
    let hp=B.hp;tick(dt);peak=max(peak,P.flight||0);
    if(hp!==B.hp)contacts.push(hp-B.hp)
   }
   ok(contacts.join()===(stance?'21,55':'24,42'),'link contacts '+contacts);
   ok((B.ink||0)===(stance?0:2),'ink transfer');
   ok(stance||peak>1.08,'flight');ok(P.act==='idle'&&P.q===18&&P.fire===27,'link recovery');
   x.setup(stance);x.perfect();push('heavy');x.run(1.44,dt);
   ok(stats.hits===2&&B.maxhp-B.hp===95&&P.q===21&&P.hp===100,'mirror retaliation');
   ok((B.ink||0)===(stance?2:0),'mirror style');
   x.setup(stance);x.perfect();push('light');x.run(1.44,dt);
   ok(stats.hits===1&&B.maxhp-B.hp===61&&honors.has('drift'),'legacy counter');
   for(const [release,expected] of [[.135,31],[.424,119],[.728,31],[1.18,31]]){
    x.setup(stance);x.charge();let hp=B.hp;ok(P.st===58,'charge stamina');
    x.run(release,dt);keys.KeyK=false;x.run(.87,dt);
    ok(stats.hits===2&&hp-B.hp===expected&&P.act==='idle','timed release '+[release,expected,hp-B.hp]);matrix++
   }
  }
  x.setup();push('light');x.run(.105);changeStance();ok(P.pendingSwap,'swap buffer');x.run(.128);ok(P.link&&P.stance===1,'buffered switch');
  x.setup();B.pos=[0,0,-8];push('light');x.run(.1);changeStance();x.run(.24);
  ok(P.stance===1&&!P.link,'whiff must not open a link');
  x.setup();push('light');x.run(.97);changeStance();push('light');x.run(.022);
  ok(P.type==='dot','swap after window');
  x.setup();push('light');x.run(.236);changeStance();x.run(.88);push('light');x.run(.024);
  ok(P.type==='dot','link expiry');
  x.setup();keys.KeyJ=true;push('light');x.run(.199);changeStance();x.run(3.7);
  ok(stats.hits===7&&P.combo===4&&B.ink===0,'auto link keeps finisher');
  x.setup();x.perfect();P.st=11;push('heavy');x.run(.39);ok(P.counter>0&&P.st===11&&!stats.hits,'low stamina keeps free option');
  push('light');x.run(.6);ok(B.maxhp-B.hp===61,'low stamina free counter');
  x.setup();P.st=34;keys.KeyK=true;push('heavy');x.run(1.3);ok(stats.hits===1&&B.maxhp-B.hp===57,'no charge without stamina');
  x.setup();B.pos=[0,0,-8];keys.KeyK=true;push('heavy');x.run(1.5);ok(!stats.hits&&P.act==='idle','whiff charge');
  x.setup();P.t=.1;push('roll');x.run(.256);sigil(P.pos,3,.012,ice);x.run(.052);
  ok(P.hp===100&&!P.awarded,'ordinary roll');push('heavy');x.run(1);ok(P.type!=='mirrorStep','ordinary roll has no mirror');
  x.setup();push('roll');sigil(P.pos,3,.046,ice);x.run(.09);ok(P.awarded,'sigil perfect step');push('heavy');x.run(.89);
  ok(B.maxhp-B.hp===95,'sigil counter');
  return {timingMatrix:matrix,swaps:true,counters:true}
 }));
 console.log('kata interrupts',await p.evaluate(()=>{
  const x=kataTest,ok=x.ok;let cancelled=0;
  for(const style of [0,1])for(const at of ['air','charge','preRelease','secondSwing'])for(const defense of ['guard','roll','hit']){
   x.setup(style);
   if(at==='air'){x.link();x.run(.28)}
   if(at==='charge'){x.charge();x.run(.413)}
   if(at==='preRelease'){x.charge();x.run(.4);keys.KeyK=false;x.run(.162);ok(P.type==='fullMoon','launch')}
   if(at==='secondSwing'){x.perfect();push('heavy');x.until(()=>P.type==='mirrorStep'&&P.swingIndex===1)}
   let hp=B.hp;
   if(defense==='hit')takeDamage(13);else push(defense);
   ok(!P.kata&&!P.holdHeavy&&!P.flight&&!P.weave&&!P.link&&P.act===(defense==='hit'?'hurt':defense),'instant clear');
   if(defense==='guard')ok(guardLive()&&!freeze&&!P.inv&&!P.trail.length,'guard cleanup');
   keys={};x.run(1.63);ok(B.hp===hp&&!P.kata,'no ghost hits');cancelled++
  }
  x.setup();x.charge();x.run(.22);P.q=100;push('ultimate');
  ok(!!rain&&!P.kata&&P.q===0,'ultimate cancels charge');push('guard');
  ok(!rain&&P.act==='guard'&&!P.kata,'ultimate to guard');
  x.setup();x.link();x.run(.246);P.q=Q_SEGMENT;push('ultimate');ok(P.type==='surge'&&P.special&&!P.kata,'special interrupts');
  x.setup();P.st=68;P.q=Q_SEGMENT;push('ultimate');x.until(()=>P.act==='idle');push('light');x.until(()=>P.type==='reed'&&P.scored);
  changeStance();push('light');x.until(()=>P.type==='wildGoose');
  ok(!P.special&&P.stance===1,'surge into light into switch');
  x.setup();x.charge();x.run(.19);P.fire=100;push('blink');ok(P.type==='blink'&&!P.kata,'energy art interrupts');
  x.setup();x.charge();x.run(.23);attackEnemy('cut');B.t=B.wind-.001;tick(.008);ok(P.contact,'contact window');push('guard');
  ok(!P.contact&&!P.kata&&stats.parries===1,'last moment guard');keys={};let hp=B.hp;x.run(.88);ok(hp===B.hp,'no phantom charge');
  x.setup();x.perfect();act(B,'stun',2);P.pos=[0,0,1.12];P.t=.418;P.inv=0;push('heavy');tick(.008);
  ok(P.type==='riposte','execution keeps priority');
  x.setup();x.link();x.run(.175);let t=P.t;pauseToggle();x.run(.93);ok(P.t===t,'pause');pauseToggle();x.run(.89);
  ok(stats.hits===3&&P.act==='idle','resume');
  x.setup();let add=actor('shade',[.75,0,-.46],PI,1.1,1940,lilac);add.wait=99;pose(add,false);
  actorList.push(add);roster=[B,add];x.link();x.run(.88);
  ok(stats.hits===6&&P.q===18&&B.ink===2&&add.ink===2,'both targets, single gauge gain per beat');
  x.setup();B.minion=true;B.hp=34;x.link();x.run(.6);
  ok(B.hp===0&&closing&&stats.hits===2,'first strike kill drops second');
  return {cancelled,overrides:true,groups:true}
 }));
 console.log('kata opponents and pose',await p.evaluate(()=>{
  const x=kataTest,ok=x.ok;
  x.setup();x.perfect();push('light');x.until(()=>P.type==='counter'&&P.scored);
  changeStance();push('light');x.until(()=>B.ink===2);
  ok(P.type==='wildGoose'&&stats.hits===3,'dodge into weave');
  for(const hard of [true,false]){
   x.setup();standard=hard;x.charge();x.run(.32);keys.KeyK=false;tick(.008);
   ok(P.type===(hard?'ebbMoon':'fullMoon'),'traveler timing assistance')
  }
  standard=true;
  let bosses=[];
  for(let i=0;i<huntBook.length;i++){
   startHunt(i);B.wait=60;guideT=opening=0;P.pos=[0,0,1.43];B.pos=[0,0,-1.016];
   P.yaw=face(P,B);B.yaw=face(B,P);pose(P,false);pose(B,false);cameraStep(0,true);
   x.link();x.until(()=>P.act==='idle');
   ok(B.ink===2&&stats.hits===3,'opening transition on '+B.skin);
   x.link();x.until(()=>P.act==='idle');
   ok(B.ink===0&&stats.hits===6&&P.q===36,'return transition on '+B.skin);
   bosses.push(B.skin)
  }
  let checks=0;
  for(const move of Object.keys(kataMoves)){
   x.setup();startArt(move);keys.KeyK=true;
   for(let i=0;i<Math.round((move==='stillWater'?.84:P.dur-.02)*125);i++){
    tick(.008);
    if(P.t<.096)continue;
    const M=P.mats;
    for(const side of ['L','R']){
     const points=['thigh','shin','foot'].map(part=>xf(M[part+side],0,0,0));
     const error=(n,d)=>abs(hypot(...sub(points[n],points[n+1]))-d);
     ok(error(0,.408)<.0001&&error(1,.395)<.0001,'leg lengths '+move);
     ok(points[2][1]>P.pos[1]+.061,'boot below floor '+move)
    }
    const grip=xf(M.foreR,0,-.293,0);
    ok(hypot(...sub(grip,xf(M.blade,0,0,0)))<.0001,'grip alignment '+move);
    ok([...camera.p,camera.pitch,camera.yaw,camera.fov].every(Number.isFinite),'camera '+move);
    checks++
   }
  }
  return {bosses,checks}
 }));
 console.log('kata pad',await p.evaluate(()=>{
  const x=kataTest,ok=x.ok;
  const pad={connected:true,buttons:Array.from({length:16},()=>({pressed:false,value:0})),axes:[0,0,0,0]};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
  const set=(i,state)=>{pad.buttons[i].pressed=state;gamepad()};
  const tap=i=>{set(i,true);set(i,false)};
  try{
   x.setup();tap(5);x.run(.199);tap(13);tap(5);x.run(.166);
   ok(P.type==='wildGoose'&&isPad,'pad swap');x.run(.78);ok(B.ink===2,'pad link');
   x.setup();set(14,true);x.until(()=>P.type==='stillWater');x.run(.46);updateHud();
   ok(kataDisplay.textContent.includes('←')&&kataDisplay.querySelector('.gold'),'pad gold meter');
   set(14,false);x.run(.54);ok(P.type==='fullMoon'&&B.maxhp-B.hp===176,'pad charge');
   x.setup();attackEnemy('slam');B.t=B.wind-.06;tap(1);x.until(()=>P.awarded);tap(14);x.until(()=>stats.hits===2);
   ok(P.type==='mirrorStep'&&stats.hits===2,'pad perfect step');
   x.setup();set(14,true);x.until(()=>P.type==='stillWater');set(4,true);set(14,false);set(4,false);x.run(1.3);
   ok(B.maxhp-B.hp===57,'pad cancellation');
   return true
  }finally{delete navigator.getGamepads;prevButtons=[];stick=[0,0];isPad=false}
 }));
 // Check actual key events after remapping, including holding and releasing a heavy attack.
 await p.evaluate(()=>{
  kataTest.setup();window.origKataBinds={...bindings};
  bindings={...bindings,KeyK:'KeyU',KeyE:'Digit3',KeyJ:'KeyI'};
  kataTest.ok(kataGuide().includes('>U<')&&studyHint(6).includes('3')&&studyHint(0).includes('I'),'dynamic help')
 });
 await p.keyboard.press('i');await p.evaluate(async()=>{await decoded;kataTest.run(.23)});await p.keyboard.press('3');await p.keyboard.press('i');
 await p.evaluate(()=>{kataTest.run(.83);kataTest.ok(B.ink===2,'key swap');kataTest.setup()});
 await p.keyboard.down('u');await p.evaluate(()=>{kataTest.until(()=>P.type==='stillWater');kataTest.run(.458)});
 await p.keyboard.up('u');await p.evaluate(()=>{
  kataTest.run(.44);kataTest.ok(P.type==='fullMoon'&&B.maxhp-B.hp===176,'key release');
  kataTest.ok(['weave','moonReady','moonBreak'].every(name=>Number.isFinite(fxLast[name])),'transition, charge and impact cues');
  bindings=window.origKataBinds;delete window.origKataBinds
 });
 console.log('kata lessons',await p.evaluate(()=>{
  const x=kataTest,ok=x.ok;
  writeValue('ashmoon.lessons',63);writeValue('ashmoon.advancedLessons',null);
  const original=readValue(kingKey),trial=readValue(saveKey);
  startStudy(6);x.link();x.run(.952);
  ok(drill.links===1&&!drill.done&&!advancedDone(),'first school');
  x.link();x.run(2.04);
  ok(mode==='graduation'&&advancedDone()===1,'both schools');
  confirmAction();ok(drill.i===7&&mode==='play','next lesson');
  x.until(()=>B.act==='strike'&&B.wind-B.t<.105&&!B.done,4);
  push('roll');x.until(()=>P.awarded);push('heavy');x.run(2.6);
  ok(mode==='graduation'&&advancedDone()===3,'dodge lesson');
  confirmAction();ok(drill.i===8,'lesson 9');x.charge();x.run(.19);keys.KeyK=false;x.run(.89);
  ok(!drill.done,'weak release is not mastery');x.charge();x.run(.473);keys.KeyK=false;x.run(2.09);
  ok(mode==='graduation'&&advancedDone()===7&&honors.has('master')&&studyDone()===63,'advanced badge and old record');
  leaveStudy();ok($('lessons').querySelectorAll('.learned').length===9,'lesson stamps');
  changeTutor();ok(selected===studies.length,'tutor selection');cyclePattern();ok(selected===studies.length+1,'pattern selection');
  changePhase();ok(selected===studies.length+2,'phase selection');
  ok(readValue(kingKey)===original&&readValue(saveKey)===trial,'save isolation');
  return {lessons:studyDone(),advanced:advancedDone(),achievement:honors.has('master')}
 }));
 await p.evaluate(()=>{
  clearTimeout(prizeTimer);prizeTimer=null;queuedPrize=[];$('honor').hidden=true;
  kataTest.draw()
 });await shot('kata-school');
 await p.evaluate(()=>{startStudy(8);kataTest.charge();kataTest.run(.438);kataTest.draw()});await shot('kata-gold');
 await p.evaluate(()=>{keys.KeyK=false;kataTest.run(.255);kataTest.draw()});await shot('kata-break');
 await p.evaluate(()=>{startStudy(6);kataTest.link();kataTest.run(.333);kataTest.draw()});await shot('kata-link');
 await p.evaluate(saved=>{
  for(let [k,v] of saved)writeValue(k,v);
  honors.clear();for(let badge of indexList(badgesKey))honors.add(badge);
  leaveStudy();toMenu()
 },saved)
}
