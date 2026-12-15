// Precise cross-action windows, not a balance playthrough. Use fixed contact times
// and deliberately separate the staggered target from the current one.
module.exports=async(p,shot)=>{
 const log=await p.evaluate(()=>{
  let good=0,abort=0;
  function ok(x,t){if(!x)throw Error(t+' '+JSON.stringify({act:P.act,type:P.type,t:P.t,queued:queue?.type,foe:B.act,left:B.dur-B.t,mode}))}
  function prepare(type,remaining,wait=.82){
   startHunt(0);opening=0;freeze=0;B.hp=B.maxhp=B.ghost=3400;
   P.pos=[0,0,1.97];B.pos=[0,0,0];P.yaw=0;B.yaw=PI;P.fire=P.st=100;
   if(type==='surge'){P.q=Q_SEGMENT;push('ultimate')}else startArt(type);
   P.t=P.dur-remaining;P.swingIndex=type==='surge'?2:0;P.done=P.scored=true;
   B.post=poise(B);checkBoss();ok(openBreak(),'break');B.t=B.dur-wait;
   updateHud();ok(!$('tele').hidden&&$('tele').textContent.includes('处决')===followWindow(),'actionable prompt')
  }
  for(const standardMode of [false,true])for(const type of ['surge','deluge'])for(const rate of [60,120,180]){
   standard=standardMode;
   for(const pending of [.006,.14,.258]){
    prepare(type,pending);push('light');
    ok(queue?.type==='execute'&&P.type===type,'reserve');
    const dt=1/rate;
    for(let i=0;i<rate;i++){
     const advance=P.t+dt<P.dur-.00001;
     tick(dt);
     if(!advance)break;
     ok(P.type===type&&P.act==='strike'&&B.act==='stun','no early cancel')
    }
    ok(P.type==='riposte'&&!queue,'consume once');updateHud();ok(!$('tele').textContent.includes('处决'),'consumed prompt');
    good++
   }
   prepare(type,.269);push('light');ok(!queue,'outside window');abort++;
   prepare(type,.221,.065);push('light');
   for(let i=0;i<rate*.3;i++)tick(1/rate);
   updateHud();ok(P.type!=='riposte'&&!queue&&$('tele').hidden&&!$('toast').textContent.includes('靠近后'),'cannot use expired stagger');abort++;
   prepare(type,.226);push('light');push('guard');ok(!queue&&P.act==='guard','guard cancels');abort++;
   prepare(type,.196);push('heavy');push('roll');ok(!queue&&P.act==='roll','roll cancels');abort++;
   prepare(type,.192);push('light');const prev=B;const other=actor('sentinel',[0,0,-.5],PI,1,120,ice);
   other.variant=0;focusEnemy(other);ok(!queue&&B!==prev,'target changed');abort++;
   prepare(type,.181);push('light');B.pos[2]=-3.7;tick(1/rate);ok(!queue,'out of reach');abort++
  }
  huntReturn();toMenu();openKing();stopVoice();quest.narrative=false;let bridges=0;
  for(const post of watches)for(const side of [-1,1]){
   const r=post.road;
   quest.patrols=[];zone=side<0?r.i:r.j;P.pos=plus(post.spot,mul(r.v,side*2));duel=false;
   ok(detectPatrol(),'encounter');let target=side<0?r.b:r.a;
   const expected=face(P,{pos:target});camera.yaw=expected+PI*.84;
   for(const enemy of roster)enemy.hp=0;
   afterDuel();ok(abs(turn(freeYaw,expected))<.001,'return to forward control');
   for(let n=0;n<120;n++)cameraStep(1/120);
   ok(abs(turn(camera.yaw,expected))<.006,'camera rotation');bridges++
  }
  return {good,abort,bridges}
 });
 console.log('Held follow-up',log);
 await p.evaluate(()=>{
  toMenu();openKing();arrive(2);stopVoice();opening=0;guideT=0;enterTime=0;P.pos=plus(centre(2),[0,0,6.2]);duel=true;
  camera=focusPoint(plus(P.pos,[0,2.31,4.39]),plus(centre(2),[0,1.41,0]),.57);
  roster.forEach((a,i)=>{a.pos=plus(centre(2),[0,0,.14*i]);pose(a,false)});
  pose(P,false);render();updateHud();
  if($('enemyTags').childElementCount!==3)throw Error('expected three health bars')
 });
 for(const [width,height] of [[800,450],[960,540],[1024,768],[1280,720],[1920,800]]){
  await p.setViewportSize({width,height});
  const errors=await p.evaluate(()=>{
   updateBattleHUD();
   const rect=Array.from($('enemyTags').children,e=>e.getBoundingClientRect());
   return rect.filter((a,i)=>rect.slice(i+1).some(b=>a.right>b.left&&a.left<b.right&&a.bottom>b.top&&a.top<b.bottom)).length
  });
  if(errors)throw Error('health bar collision '+width);
  if(width===960)await shot('three-bands')
 }
}
