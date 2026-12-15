const foes=[
 {form:'hart',skin:'sentinel',name:'霜冠白鹿 · 凛',title:'雾 阶',hp:338,scale:1.34,posture:88,color:ice,walk:1.84,seq:['cut','back','tithe','slam','cut','dash','toll']},
 {form:'wyrm',skin:'shade',name:'赤绡翼龙 · 弦',title:'绯 影',hp:574,scale:1.47,posture:126,color:lilac,walk:2.46,seq:['dash','veil','rake','back','whirl','veil','toll','cut']},
 {skin:'oracle',name:'蚀日之王 · 晦',title:'蚀 日',hp:1048,scale:1.94,posture:159,color:amber,walk:1.819,seq:['cut','back','slam','dash','whirl','cut','slam']}
];
const acts={
 toll:[.942,.67,23,3.9,1.87,1.44],
 rake:[.69,.372,19,3.02,1.91,.85],
 tithe:[1.06,.76,29,3.1,1.47,1.4],
 cut:[.724,.738,21,3.036,1.483,.497],
 back:[.576,.689,18,2.87,1.582,.348],
 slam:[1.163,1.098,32,3.43,1.321,1.16],
 dash:[.973,.832,24,2.78,.738,3.943],
 whirl:[1.044,.868,29,3.326,3.2,.36],
 nova:[1.481,1.166,34,4.46,3.2,0]
};
let sigils=[],ghosts=[],P,B,mode='menu',prevMode='play',stage=2,roundTime=0,clock=0,stats,bonus=[],streak=0,freeze=0,slow=0,slowMax=.16,queue=null,notice='',noticeT=0,opening=0,closing=0,respawns=0,guideT=0,standard=true,theta=0,keys={},stick=[0,0],grace=0,menuTime=0;
const camRig={
 active:false,tier:'perfect',t:0,pushDur:.09,holdDur:.138,recoverDur:.49,
 impactPos:[0,1.2,0],impactDir:[0,0,1],tiltSign:1,
 shockT:0,shockAmp:0,shockDir:[0,0,1],shockOffset:[0,0,0],
 blurT:0,blurAmp:0,flashAge:-1,
 curZoom:0,curFovW:0,curTilt:0,curFocus:0,
 startZoom:0,startFovW:0,startTilt:0,startFocus:0
};
function camRigReset(){
 Object.assign(camRig,{
  active:false,tier:'perfect',t:0,shockT:0,shockAmp:0,shockOffset:[0,0,0],
  blurT:0,blurAmp:0,flashAge:-1,curZoom:0,curFovW:0,curTilt:0,curFocus:0,
  startZoom:0,startFovW:0,startTilt:0,startFocus:0
 })
}
function camRigTrigger(tier,impactPos,impactDir,tiltSign=1){
 let dir=norm(impactDir||[0,0,1]);
 camRig.impactPos=impactPos.slice();
 camRig.impactDir=dir;
 camRig.shockDir=norm([dir[0],dir[1]*.25+.14,dir[2]]);
 camRig.shockT=0;
 camRig.active=true;camRig.tier=tier;
 camRig.startZoom=camRig.curZoom;camRig.startFovW=camRig.curFovW;
 camRig.startTilt=camRig.curTilt;camRig.startFocus=camRig.curFocus;
 camRig.t=0;camRig.tiltSign=tiltSign>=0?1:-1;camRig.shockAmp=tier==='block'?.164:.421;
 camRig.blurT=0;camRig.blurAmp=tier==='block'?.07:.18;camRig.flashAge=tier==='block'?-1:0
}
function camRigStep(dt){
 if(!camRig.active)return;
 camRig.shockT+=dt;
 let st=camRig.shockT;
 let imp=st<.22?sin(st*PI/.048)*exp(-st*22)*camRig.shockAmp:0;
 camRig.shockOffset=mul(camRig.shockDir,imp);
 if(camRig.tier==='block'){
  camRig.t=st;
  let enter=1-pow(1-clamp(st/.073),3),out=1-smooth((st-.114)/.276);
  camRig.curZoom=mix(camRig.startZoom,.414,enter)*out;
  camRig.curFovW=mix(camRig.startFovW,.323,enter)*out;
  camRig.curTilt=mix(camRig.startTilt,.028*camRig.tiltSign,enter)*out;
  camRig.curFocus=mix(camRig.startFocus,.397,enter)*out;
  camRig.blurAmp=.247*(1-smooth((st-.039)/.097));camRig.flashAge=-1;
  if(st>=.39)camRigReset()
  return
 }
 camRig.t+=dt;camRig.blurT+=dt;
 if(camRig.flashAge>=0){
  camRig.flashAge+=dt;
  if(camRig.flashAge>.34)camRig.flashAge=-1
 }
 let bt=camRig.blurT;
 if(bt<.018)camRig.blurAmp=.85*smooth(bt/.018);
 else if(bt<.085)camRig.blurAmp=.85;
 else if(bt<.26)camRig.blurAmp=.85*(1-smooth((bt-.085)/.175));
 else camRig.blurAmp=0;

 let t=camRig.t,pDur=camRig.pushDur,hDur=camRig.holdDur,rDur=camRig.recoverDur;
 let peakTilt=camRig.tiltSign*.078;
 if(t<pDur){
  let w=1-pow(1-clamp(t/pDur),4);
  camRig.curZoom=mix(camRig.startZoom,1,w);
  camRig.curFovW=mix(camRig.startFovW,1,w);
  camRig.curTilt=mix(camRig.startTilt,peakTilt,w);
  camRig.curFocus=mix(camRig.startFocus,.91,w)
 }else if(t<pDur+hDur){
  camRig.curZoom=1;camRig.curFovW=1;camRig.curTilt=peakTilt;camRig.curFocus=.91
 }else if(t<pDur+hDur+rDur){
  let u=clamp((t-pDur-hDur)/rDur),rec=pow(1-u,2.2)*(1+2.2*u);
  camRig.curZoom=rec;camRig.curFovW=rec;camRig.curTilt=peakTilt*rec;camRig.curFocus=.91*rec
 }else camRigReset()
}
let saveKey='ashmoon.save.2',cached=readSave(),savedBest=Number(readValue('ashmoon.best'))||0;
function readSave(){
 const x=readJson(saveKey);
 if(!x||!Number.isInteger(x.stage)||x.stage<0||x.stage>2||
    !Array.isArray(x.bonus)||x.bonus.length>2||!x.bonus.every(k=>['life','wind','might','flask','echo'].includes(k))||
    !safeNumber(x.clock)||![x.respawns,x.streak].every(n=>Number.isInteger(n)&&safeNumber(n,1e6))||
    typeof x.standard!=='boolean'||!x.stats||typeof x.stats!=='object'||Array.isArray(x.stats))return null;
 const stats={};
 for(const k of ['hits','parries','dodges','ripostes','finals','arts','bestChain']){
  const n=x.stats[k]??0;if(!Number.isInteger(n)||!safeNumber(n))return null;
  stats[k]=n
 }
 return {stage:x.stage,bonus:x.bonus,stats,clock:x.clock,respawns:x.respawns,standard:x.standard,streak:x.streak}
}
function saveProgress(){
 if(typeof courier!=='undefined'&&courier)return;
 if(hunt||expedition||drill)return;
 if(quest){remember();return}
 cached={stage,bonus:bonus.slice(),stats:{...stats},clock,respawns,standard,streak};
 writeValue(saveKey,JSON.stringify(cached))
}
function actor(skin,pos,yaw,size,hp,color){
 return {skin,pos,yaw,size,hp,maxhp:hp,ghost:hp,color,st:100,stDelay:0,post:0,trail:[],speed:0,pace:0,step:0,act:'idle',t:0,dur:1,wind:.1,hit:0,fade:0,phase:0,inv:0,mats:{},lastStep:0,back:false,seq:0,wait:.39,combo:0,comboT:0}
}
function act(a,name,dur=1){
 if(a===P){kataResetAction(a,name);a.swapAfter=false}
 a.act=name;a.t=0;a.dur=dur;a.done=false;a.speed=0;a.unblock=false;a.whoosh=false;
 if(name!=='strike')a.type='';if(name!=='dead')a.fade=0;
}
function spawn(i,menu=false){
 cutFx();
 elemental=[];rain=null;bridge=null;roster=[];killFocus=0;nextStrike=0;ruptures=[];document.body.classList.remove('cinema');
 chainHeld=false;camRigReset();if(menu){zone=0;quest=null;duel=false}
 stage=i;
 let d=foes[i];
 P=actor('hero',[0,0,menu?7.3:6.67],menu?-.098:0,1,100+(bonus.includes('life')?33:0),sunGold);
 P.pots=3+(bonus.includes('flask')?1:0);
 B=actor(d.form||d.skin,[menu?-1.84:0,0,menu?-5.96:-4.15],menu?PI+.127:PI,d.scale,Math.round(d.hp*(1+streak*.16)*(standard?1.43:1)),d.color);
 P.fire=50;P.q=0;P.stance=quest?.stance||hunt?.owner?.stance||0;resetAccent();
 if(menu){P.portrait=true;P.pos=[0,6,126.55];P.yaw=2.313;B.fade=1;B.pos=[0,0,51]}
 actorList=[P,B];theta=0;phaseTint=0;roundTime=0;noticeT=0;opening=menu?0:2.19;closing=0;freeze=0;hurt=0;flash=0;shake=0;slow=0;
 sparks=[];rings=[];sigils=[];ghosts=[];queue=null;signal=[0,0,0,0];grace=0;keys={};stick=[0,0];guideT=8.8;
 for(let a of actorList)pose(a,false);
 cameraStep(0,true)
}
let trialPreference=null;
function restartTrial(hard){
 if(mode!=='trialReset'||quest||hunt||expedition||drill)return;
 if(trialPreference===null)trialPreference=standard;
 standard=hard;startGame()
}
function startGame(resume=false,again=false){
 if(trialPreference===null)trialPreference=standard;
 drill=null;expedition=null;
 hunt=null;
 quest=null;duel=false;
 if(resume&&cached){
  ({stage,clock,respawns,standard,streak}=cached);bonus=cached.bonus.slice();stats={...cached.stats}
 }else{
  stage=0;clock=0;stats={parries:0,hits:0,ripostes:0,dodges:0};respawns=0;bonus=[];streak=again?streak+1:0
 }
 mode='play';spawn(stage);saveProgress();sfx('bell');uiMode()
}
function toMenu(){
 if(drill)drill=null;
 if(expedition){rememberSea();expedition=null;standard=runDifficulty;mode='menu'}
 if(hunt){huntReturn();return}
 if(mode==='play'||mode==='pause')saveProgress();
 if(trialPreference!==null){standard=trialPreference;trialPreference=null}
 stopVoice();mode='menu';spawn(2,true);uiMode()
}
function retry(){if(hunt){retryHunt();return}if(quest){stopVoice();arrive(quest.at);return}mode='play';spawn(stage);opening=1;saveProgress();uiMode();sfx('bell')}
function choose(id){
 if(mode!=='gift')return;
 bonus.push(id);mode='play';spawn(stage+1);saveProgress();uiMode();sfx('bell')
}
function pauseToggle(){
 if(mode==='play'&&!closing){mode='pause';keys={};queue=null;stick=[0,0];uiMode()}
 else if(mode==='pause'){mode='play';uiMode()}
}
function note(str,t=1.05){notice=str;noticeT=t}
const dist=()=>hypot(P.pos[0]-B.pos[0],P.pos[2]-B.pos[2]);
const face=(a,b)=>atan2(a.pos[0]-b.pos[0],a.pos[2]-b.pos[2]);
function slide(a,yaw,d){
 if(quest){worldStep(a,yaw,d);return}
 a.pos[0]-=sin(yaw)*d;a.pos[2]-=cos(yaw)*d;
 let r=hypot(a.pos[0],a.pos[2]);
 if(r>10.27){a.pos[0]*=10.27/r;a.pos[2]*=10.27/r}
}
function axis(){
 let x=Number(!!keys.KeyD||!roaming()&&!!keys.ArrowRight)-Number(!!keys.KeyA||!roaming()&&!!keys.ArrowLeft)+stick[0];
 let y=Number(!!keys.KeyW||!roaming()&&!!keys.ArrowUp)-Number(!!keys.KeyS||!roaming()&&!!keys.ArrowDown)+stick[1];
 return [x,y]
}
// The visual cue, its chime and the input window all use the same game clock.
function parryWindow(){return standard?.60:.78}
const CATCH_TIME=.065,PERFECT_STOP=.148,BLOCK_STOP=.116;
function settleContact(){
 const edge=P.contact;if(!edge)return;
 P.contact=null;
 let before=stats.parries;
 against(edge.foe,()=>enemyHit(true));
 if(stats.parries===before)freeze=max(0,freeze-edge.age)
}
function goldCue(a=B){
 return !rain&&mode==='play'&&!closing&&a.act==='strike'&&!a.done&&!a.unblock&&a.t<a.wind&&a.wind-a.t<=parryWindow()+1e-7
}
function guardLive(lag=0){return P.act==='guard'&&P.t-lag<=P.guardTime+1e-7}
function covered(a=B){return guardLive()&&P.t+max(0,a.wind-a.t)<=P.guardTime+1e-7}
function ordinaryAttack(){return P.act==='strike'}
function stopAttack(){
 cutFx('sword');
 // End both the attack's pending hit and the visual swing, including hitstop.
 P.trail.length=0;P.combo=0;P.comboT=0;P.lunge=0;P.damage=0;P.break=0;
 if(P.act==='strike'&&['riposte','dawn','blink','surge','deluge','swan','gather'].includes(P.type))P.inv=0;P.reach=0;freeze=0;P.flight=0;P.special=null;
}
function guardNow(force=false,attacker=B){
 if(P.act==='guard'){
  let foe=warningFoe();if(!force&&(covered(foe)&&goldCue(foe)||!goldCue(foe)&&P.t<.145))return true
 }else if(P.act==='roll'){
  if(P.t<.417)return false;
  P.inv=0
 }else if(P.act!=='idle'&&!ordinaryAttack())return false;
 if(ordinaryAttack())stopAttack();
 queue=null;chainHeld=false;P.comboT=0;P.releasedParry=false;
 // Guard takes at most 8 stamina and never fails due to a previous swing.
 spend(min(8,P.st));
 P.yaw=roaming()?P.yaw:face(P,attacker);P.guardTime=parryWindow();
 act(P,'guard',P.guardTime+.145);
 // An old joint snapshot must never pull the arms back into the interrupted swing.
 P.mixSource=null;P.previousPose=null;P.lastMotion='guard';
 P.drive=P.sprint=0;P.feet={};P.travel=null;P.gaitYaw=P.yaw;
 animateActor(P,false);Mantle.update(P,1/120);
 sfx('guard');
 return true
}
function rollNow(){
 // Use the direction at key-down. Neither the combat buffer nor hitstop delays a roll.
 const [x,y]=axis(),aim=roaming()?freeYaw:face(P,B);
 const phase=P.act==='roll'?rollPhase(P)%1:0;
 queue=null;stopAttack();slow=0;
 spend(min(22,P.st));
 P.yaw=roaming()?P.yaw:aim;
 P.rollYaw=aim+(hypot(x,y)>.17?atan2(-x,y):roaming()?0:PI);
 P.rollStart=phase;
 P.rollEnd=phase>.58?2:1;
 act(P,'roll',.596);P.awarded=false;P.dodgeCounted=false;P.counter=0;
 P.inv=.392;P.foamUntil=elapsed+1;
 pose(P,false);Mantle.update(P,1/120);
 sfx('roll');wave(P.pos,ice,.91,.348)
}
// A stagger is owned by a particular enemy. Its input buffer can never transfer
// to another target or skip the last hit of a multi-part move.
const openBreak=()=>!roaming()&&B.hp>0&&B.act==='stun'&&B.t<B.dur&&!closing&&!rain&&P.hp>0;
const lockedFinish=()=>P.act==='strike'&&(P.type==='surge'||P.type==='deluge');
const followWindow=()=>lockedFinish()&&P.done&&P.dur-P.t<=.26;
function push(type){
 if(mode!=='play'||closing>0||P.hp<=0||P.act==='dead')return;
 // A very late press can still catch this one contact. No health or
 // rewards have been committed yet and no attack can sneak through this step.
 if(P.contact){
  if(type==='guard'){guardNow(true,P.contact.foe);settleContact();return}
  if(type!=='roll')return;
  settleContact();if(closing||P.hp<=0)return
 }
 if(type==='stance'){changeStance();return}
 if(rain){
  if(type==='roll'||type==='guard'){endRain(true);if(type==='roll')rollNow();else guardNow()}
  return
 }
 if(type==='ultimate'||type==='special'){specialPress();return}
 chainHeld=type==='light';
 if(type==='roll'){rollNow();return}
 if(opening>1.754&&type!=='guard')return;
 // Keyboard, pointer and gamepad all use this path before the next physics step.
 if(type==='guard'&&guardNow(false,goldCue(warningFoe())?warningFoe():B))return;
 if(lockedFinish()&&type!=='guard'){
  if((type==='light'||type==='heavy')&&followWindow()&&openBreak()&&dist()<=3.038&&queue?.type!=='guard'){
   queue={type:'execute',target:B,time:.303};chainHeld=false
  }
  return
 }
 if(['blink','tide','dawn'].includes(type)&&P.act!=='dead'&&P.act!=='hurt'&&P.act!=='heal'&&P.act!=='roll'&&P.type!=='riposte'&&P.type!=='dawn'){
  queue=null;startArt(inkAction(type));return
 }
 if((type==='light'||type==='heavy')&&P.counter>0&&P.act==='roll'){
  if(queue?.type!=='guard')queue={type,time:.52};
  return
 }
 if(type==='light'||type==='heavy'){ 
  if(queue?.type==='guard')return;
  if(P.act==='guard'&&P.dur-P.t>.14){
   if(P.t<.2||holdingGuard()||goldCue(warningFoe()))return;
   act(P,'idle')
  }
 }
 queue={type,time:type==='guard'?(P.act==='roll'?max(.33,.474-P.t):.33):(P.kata?.contact ? .426 : .295)};
}
function spend(n){P.st=max(0,P.st-n);P.stDelay=.576}
function playerAction(){
 if(!queue)return;
 let name=queue.type;
 if(name==='execute'){
  if(B!==queue.target||!openBreak()||dist()>3.038||P.act!=='idle'&&!lockedFinish()){queue=null;return}
  if(P.act==='idle'){queue=null;startArt('riposte')}
  return
 }
 if(name==='guard'){
  if(guardNow())queue=null;
  return
 }
 if((name==='light'||name==='heavy')&&kataCounter(name))return;
 const comboReady=P.act==='strike'&&P.type!=='riposte'&&P.type!=='dawn'&&P.done&&P.t>P.wind+.077;
 if(P.act!=='idle'&&!comboReady)return;
 if(name==='special'){
  if(P.act==='idle'){queue=null;startSpecial()}
  return
 }
 queue=null;
 if(name==='heal'){
  if(seaCurse()===1){note('碎灯　·　本潮无法恢复');return}
  if(P.pots<=0||P.hp>=P.maxhp){note(P.pots?'生命已满':'余烬已耗尽',.78);return}
  act(P,'heal',.984);P.pots--;sfx('heal');return
 }
 if(openBreak()&&dist()<=3.038){startArt('riposte');return}
 if(name==='light'&&kataPlayLink())return;
 if(name!=='heavy'&&arts[name]){startArt(name);return}
 let active=P.comboT>0,index=active?(P.combo+1)%5:0;
 let choice=name==='heavy'?(P.stance?(active?'flareInk':'knot'):active?(index===1||index===3?'split':'draw'):'heavy'):currentDance()[index];
 if(P.reversal>0&&name==='heavy'){choice=P.stance?'reverseInk':'draw';P.reversal=0}
 startArt(choice);
 if(P.type===choice){P.combo=index;P.comboT=name==='heavy'?0:.97}
}
// Hit stops use real seconds, independent of time dilation and render cadence.
// The whole sweep shares one impulse. Each victim still receives its own recoil.
function contactHold(){
 const t=P.type,i=P.swingIndex;
 if(t==='riposte')return .116;
 if(t==='surge')return [.036,.043,.109][i];
 if(t==='dawn')return i===4?.097:.032;
 if(P.kata&&P.kata.move.beats.length>1)return i?.073:.038;
 if(t==='fullMoon'||t==='deluge')return .105;
 if(t==='eclipse'||t==='cinnabar')return .089;
 if(kataHeavy.has(t)||t==='counter')return .078;
 return clamp(.027+P.damage*.0008,.043,.072)
}
function strikeContact(a,first,final=false){
 if(first){
  const stop=final?.132:contactHold(),power=clamp(stop/.113);
  const stroke=final?'eclipse':P.stroke;
  const vertical=['lark','vault','eclipse','edict'].includes(stroke);
  const side=['silk','storm','point','sweepInk','seal'].includes(stroke)?-1:1;
  const rise=vertical?(stroke==='lark'||stroke==='vault'?1:-1):0;
  P.impact={age:0,stop,power,side,rise,angle:rise?rise*1.17:side*.34,points:[],color:final?seaFoam:arts[P.type][8]};
  // The cinematic owns a separate clock and must never leak its stop into exploration.
  if(final)rain.hold=stop;else freeze=max(freeze,stop);
  shake=0;
  if(P.type!=='riposte')sfx('hit');
  tactile(.13+power*.62,Math.round(stop*1000+8))
 }
 const beat=P.impact,yaw=face(P,a),large=beast(a);
 // Preserve detail on bright armour through the held frame.
 a.hit=(.31+.38*beat.power)*(inkPulse===2?.24:subtleInk?.5:1);
 const point=localPt(a.pos,yaw,0,(large?.95:1.18)*a.size,large?-.56:-.24);
 a.struck={at:elapsed,yaw,power:beat.power,side:beat.side,large};
 // Give the contact point depth against a curved shell instead of hiding it inside.
 if(large&&a.heart)for(let j=0;j<3;j++)point[j]=mix(point[j],a.heart[j],.48);
 if(beat.points.length<4)beat.points.push(point);
 const start=sparks.length;
 burst(point,a.color,first?Math.round(12+beat.power*29):12,.68+.57*beat.power);
 for(let i=start;i<sparks.length;i++){
  const s=sparks[i];s.p=plus(s.p,mul(s.v,.034+.012*(i%5)))
 }
}
function playerHit(){
 const surge=P.type==='surge';
 let wide=surge||P.type==='wheel'||strokeWide.has(P.type)||P.kata&&P.swingIndex===1;
 if(dist()>P.reach+(B.size-1)*.391||(!wide&&abs(turn(P.yaw,face(P,B)))>1.515)||B.act==='dead'||B.act==='change')return;
 let crit=P.type==='riposte',d=Math.round(schoolPower(B)*(1+(quest?.power||hunt?.owner?.power||0)*.105)*(bonus.includes('might')?1.22:1)*(standard?1:1.24));
 if(hunt?.eclipse)d=eclipseStrikeDamage(d);
 if(typeof flourishCue==='function'&&!P.scored&&d>0&&P.type===currentDance()[4])flourishCue('final',B,B.heart);
 B.hp=max(0,B.hp-d);stats.hits++;scoredHit(B,d,crit);
 strikeContact(B,!P.scored);
 // A paid three-hit sequence cannot recharge itself on every target.
 if(!P.scored){if(!surge)chargeQ(crit?15:P.type==='dawn'?3:6);P.scored=true}
 if(!arts[P.type][6])empower(crit?25:9);
 if(crit){
  stats.ripostes++;wave(B.pos,sunGold,3.09);flash=.38;B.post=0;act(B,'hurt',.741);B.wait=.39;note('处决   ·   '+d);sfx('break')
 }else{
  if(B.act!=='stun'){B.post+=P.break+(P.breakBoost||0);B.postDelay=2.114}
 }
 slide(B,face(P,B),crit?.626:.119);
 if(B.hp<=0){defeat(B);return}
 checkBoss()
}
function checkBoss(){
 if(!drill&&kinPhase())return;
 if(B.skin==='abyss'&&B.hp>0&&!B.phase&&B.hp<=B.maxhp*.5){
  B.phase=1;B.color=amber;B.post=0;B.seq=2;B.wait=.14;
  act(B,'change',1.526);wave(B.pos,emerald,6.022,1.36);burst(B.heart,emerald,87,1.9);
  sfx('change');note('逆 潮',1.57);P.st=100;return
 }
 if(B.hp<=0||B.act==='dead')return;
 if(stage===2&&!kinOf(B)&&!B.minion&&!B.phase&&!B.spoke&&B.hp<B.maxhp*.79&&B.hp>B.maxhp*.61){B.spoke=true;speak('rise',false)}
 if(stage===2&&!kinOf(B)&&!B.minion&&!B.phase&&B.hp<=B.maxhp*.5){
  speak('phase');B.phase=1;B.color=ruby;B.post=0;act(B,'change',2.201);B.seq=0;B.wait=.204;
  wave(B.pos,ruby,6,1.491);burst(B.heart,amber,119,1.66);sfx('change');note('天 光 将 尽',1.968);shake=.137;P.st=100;return
 }
 if(B.post>=poise(B)&&B.act!=='stun'){
  B.post=poise(B);act(B,'stun',standard?1.49:2.564);B.wait=.5;
  if(typeof flourishCue==='function')flourishCue('break',B,B.pos);
  burst(B.heart,amber,75);wave(B.pos,sunGold,2.6);sfx('break')
 }
}
function enemyHit(settled=false){
 if(P.contact||closing)return;
 let radial=B.unblock,range=B.reach;
 if(!settled&&(dist()>range||(!radial&&abs(turn(B.yaw,face(B,P)))>B.arc)))return;
 // Test the exact instant of contact, even when the physics step overshoots it.
 const parried=!B.unblock&&guardLive(max(0,B.t-B.wind));
 if(P.inv>0&&!parried){
  if(P.act==='roll'){kataDodge()}
  return
 }
 if(!settled&&!radial&&!parried&&!P.contact&&(ordinaryAttack()||P.act==='idle'||P.act==='guard')){
  P.contact={foe:B,age:max(0,B.t-B.wind)};return
 }
 if(parried){
  P.releasedParry=true;P.inv=max(P.inv,.085);
  P.dur=P.t+.063;P.guardTime=P.t;
  if(queue?.type==='guard')queue=null;
  stats.parries++;tactile(.83,126);award('first');if(stats.parries>=30)award('parrier');if(jade(1)||bonus.includes('drain'))P.hp=min(P.maxhp,P.hp+(jade(1)?5:7));P.reversal=.88;empower(32);chargeQ(17);B.post+=bonus.includes('echo')?79:55;B.postDelay=3;P.st=min(100,P.st+31);
  let q=plus(mul(P.base,.672),mul(P.tip,.328));
  let hitDir=norm(sub(P.pos,B.pos)),tiltSign=B.type==='back'?-1:1;
  camRigTrigger('perfect',q,norm(plus(hitDir,mul([-hitDir[2],0,hitDir[0]],tiltSign*.55))),tiltSign);
  burst(q,sunGold,101,1.71);
  if(typeof flourishCue==='function')flourishCue('parry',B,q);
  // Frozen sparks have already left the contact point, so the crossed blades stay readable.
  for(let spark of sparks.slice(-101)){spark.p=plus(spark.p,mul(spark.v,.026+.063*random()));spark.size*=.51}
  P.mantleKick=1;wave(P.pos,ice,2.674);flash=.169;shake=0;freeze=PERFECT_STOP;slow=slowMax=.25;sfx('parry');
  act(B,'hurt',standard?(stage===1?.32:.415):.704);B.wait=standard?.078:.19;note('完美弹反',.83);checkBoss();return
 }
 if(!B.unblock&&P.act==='guard'){
  let q=plus(mul(P.base,.729),mul(P.tip,.271));
  note('格挡　·　抵消'+(bonus.includes('alloy')?'九':'七')+'成伤害',.75);sfx('block');
  camRigTrigger('block',q,sub(P.pos,B.pos),B.type==='back'?-1:1);
  burst(q,ice,29,.68);P.mantleKick=.52;P.releasedParry=false;
  P.wounded=true;P.hp=max(0,P.hp-safeHeart(incomingDamage(B.damage,bonus.includes('alloy')?.1:.3)));hitChain=0;
  P.stDelay=.238;shake=0;freeze=BLOCK_STOP;P.dur=max(P.dur,P.t+.149);
  if(!P.hp)vanish(P);return
 }
 if(queue?.type==='guard')queue=null;
 takeDamage(B.damage)
}
function incomingDamage(raw,guard=1){
 return Math.round(raw*pilgrimPower(quest||hunt?.owner)*(seaCurse()===2?1.25:1)*guard*(standard?1.26:.567)*(1+streak*.117))
}
function takeDamage(raw){
 if(P.inv>0||closing>0||P.hp<=0)return;
 let damage=incomingDamage(raw);
 P.wounded=true;P.hp=max(0,P.hp-safeHeart(damage));hitChain=0;P.hit=.873;
 let weight=clamp(raw/42);
 P.impact=null;freeze=.072+.046*weight;shake=.076+.068*weight;hurt=1;
 tactile(.36+.41*weight,Math.round(freeze*1000+17));sfx('damage');
 cutFx('sword');P.flight=0;P.special=null;burst(P.heart,ruby,47);act(P,'hurt',.453);P.inv=.652;
 slide(P,face(B,P),.752);P.stDelay=.238;
 if(!P.hp)vanish(P)
}
function vanish(a){
 sigils=[];ghosts=[];act(a,'dead',1.362);closing=a===P||!quest||a.named?2.514:1.14;freeze=.125;shake=.128;noticeT=0;queue=null;
 burst(a.heart,a.color,138,1.362);wave(a.pos,a.color,4.014,.974);sfx(a===P?'death':'win');
 if(a===P){respawns++;speak('fall')}
}
function finish(){
 if(expedition){crossingDone();return}
 if(hunt){huntOver();return}
 if(quest){afterDuel();return}
 if(P.hp===0){mode='death';saveProgress()}
 else if(stage<2){mode='gift'}
 else{
  mode='victory';award('triple');cached=null;writeValue(saveKey,null);
  if(standard&&!streak&&(!savedBest||clock<savedBest)){savedBest=clock;writeValue('ashmoon.best',String(clock))}
 }
 uiMode()
}
function attackEnemy(name){
 let [wind,rest,dmg,reach,arc,lunge]=acts[name],f=(B.phase?.78:stage===1?.89:1)*(standard?.83:1.168);
 f=max(f,(standard?.464:.611)/wind);
 act(B,'strike',wind*f+max(.164,rest*(standard?(B.phase?.39:.53):.94)));
 B.next=name==='pair'?'hook':'';
 nextStrike=max(nextStrike,wind*f+(standard?.075:.28));
 B.wind=wind*f;B.type=name;B.reach=reach+(stage===2?.308:0);B.arc=arc;B.damage=Math.round((dmg+stage*2+(B.phase?5:0))*(B.minion?.81:1));B.lunge=lunge;
 B.unblock=['whirl','nova','slam','wavefront','vault','hooves','frozen','cinders','updraft','undertow','gyre'].includes(name);B.yaw=face(B,P);
 if(['dash','arcDash','vault'].includes(name))B.lunge=clamp(dist()-1.31,2.9,8.53);
 if(beast(B)){
  if(name==='gallop'||name==='swoop'||name==='drift')B.lunge=clamp(dist()-1.96,0,8.75);
  wildThreat(name)
 }else castThreat(name);
 if(hunt?.eclipse)eclipseAttack(name);
 if(B.unblock)sfx('warning');
 if(name==='tithe'||name==='toll'){
  let t=face(P,B);
  for(let j of [-1,1])sigil(plus(P.pos,[j*cos(t)*2.6,0,-j*sin(t)*2.6]),1.56,B.wind+.45,B.color);
  if(B.named!==false&&stage<2)speak(stage?'tide':'frost',false)
 }
}
function holdingGuard(){return !!(keys.Space||keys.KeyG||mouseGuard||prevButtons[4])}
function updateHero(dt){
 P.counter=max(0,(P.counter||0)-dt);P.reversal=max(0,(P.reversal||0)-dt);P.comboT-=dt;P.stDelay-=dt;
 if(P.stDelay<=0&&!['strike','roll','heal'].includes(P.act))P.st=min(100,P.st+dt*(bonus.includes('wind')?49:35));
 const braced=P.act==='guard'&&holdingGuard()&&!P.releasedParry;
 if(braced&&P.t>P.guardTime+.01)P.t=P.guardTime+.01;
 if(P.act!=='idle'&&P.t>=P.dur){
  const swap=P.swapAfter;act(P,'idle');P.special=null;P.flight=0;
  if(swap)changeStance()
 }
 if(chainHeld&&!(keys.KeyJ||mouseCut||prevButtons[5]))chainHeld=false;
 if(chainHeld&&!queue&&P.act==='strike'&&(P.type===currentDance()[P.combo]||kataLinkMove(P.type))&&P.combo<4&&P.done&&P.st>=12)queue={type:'light',time:.25};
 if(queue){
  queue.time-=dt;
  if(queue.time<=0)queue=null;else playerAction()
 }
 let aim=roaming()?freeYaw:face(P,B);
 if(P.act==='idle'){
  let [x,y]=axis(),mag=clamp(hypot(x,y));P.speed=mag;P.back=!roaming()&&y<0;
  P.yaw+=turn(P.yaw,roaming()?(mag>.1?aim+atan2(-x,y):P.yaw):aim)*(1-exp(-dt*18));
  if(mag>.1){
   let dir=aim+atan2(-x,y);
   let before=P.pos.slice();
   if(roaming()&&(keys.ShiftLeft||keys.ShiftRight||prevButtons[1]))P.windRush=.117;
   slide(P,dir,mag*dt*(roaming()?(P.windRush>0?12.3:8.67):y<-.2?3.62:4.92));
   P.travel=sub(P.pos,before)
  }
 }else if(P.act==='roll'){
  // Give the first frame actual travel, even on quickly chained inputs.
  const travel=t=>{let u=clamp(t/.489);return u+u*u-u*u*u};
  slide(P,P.rollYaw,3.476*(travel(P.t)-travel(P.t-dt)))
 }else if(P.act==='strike'){
  if(P.kata)kataStrike(dt,aim);
  else if(P.type==='surge')specialStep(dt);
  else{strikeUpdate(dt,aim);kataAfterStrike()}
 }else if(P.act==='heal'&&!P.done&&P.t>=.588){
  P.done=true;P.hp=min(P.maxhp,P.hp+51+(jade(0)?12:0)+(quest?.tide||hunt?.owner?.tide?16:0));wave(P.pos,amber,1.35);burst(P.pos,sunGold,52,.573)
 }
}
function sigil(p,r,t,c){
 sigils.push({p:p.slice(),r,life:t,orig:t,c})
}
function updateSigils(dt){
 for(let trap of sigils){
  trap.life-=dt;
  if(trap.life<=0){
   eruption(trap);burst(trap.p,trap.c,trap.element?27:62,1.22);wave(trap.p,trap.c,trap.r+.36,.51);sfx('boom');shake=.057;
   if(hypot(P.pos[0]-trap.p[0],P.pos[2]-trap.p[2])<trap.r){
    if(P.inv>0&&P.act==='roll'){if(!P.awarded)kataDodge()}
    else takeDamage(18)
   }
  }
 }
 sigils=sigils.filter(trap=>trap.life>0);
 ghosts=ghosts.filter(g=>(g.life-=dt)>0)
}
function updateEnemy(dt){
 B.postDelay=(B.postDelay||0)-dt;
 if(B.act!=='stun'&&B.postDelay<0)B.post=max(0,B.post-dt*(B.phase?8:5.7));
 if(B.act!=='idle'&&B.t>=B.dur){
  if(B.act==='stun')B.post=0;
  if(B.act==='strike'){
   if(B.next){let next=B.next;B.next='';attackEnemy(next);return}
   B.wait=standard?(B.phase?.025:.07):.213
  }
  act(B,'idle')
 }
 let d=dist(),aim=face(B,P);
 if(B.act==='idle'){
  B.wait-=dt;
  B.yaw+=turn(B.yaw,aim)*min(1,dt*8.33);
  let order=hunt?.eclipse?eclipseOrder():pattern();
  let name=order[B.seq%order.length];
  if(name==='veil'&&B.wait<=0&&nextStrike<=0){
   if(B.named)speak('tide',false);B.seq++;B.veilSide=B.seq%2?1:-1;act(B,'veil',.862);sfx('warning');
   sigil(P.pos,1.875,1.233,lilac);note('离开脚下的影印',1.134);return
  }
  if(beast(B)){
   if(!kinOf(B)&&d>5.4&&!['frozen','cinders','undertow'].includes(name))name=B.skin==='hart'?'gallop':B.skin==='abyss'?'drift':'swoop'
  }else if(d>5.48&&name!=='nova'&&name!=='veil'&&name!=='vault')name=(B.seq+stage)%2?'arcDash':'dash';
  let range=beast(B)?(['swoop','gallop','drift'].includes(name)?10.73:['frozen','cinders','undertow'].includes(name)?8.83:acts[name][3]-.03):['dash','arcDash','vault'].includes(name)?9.53:name==='wavefront'?5.49:name==='nova'?4.39:name==='slam'?3.736:2.71+B.size*.26;
  if(kinOf(B))[name,range]=kinRange(name,d);
  if(drill&&(drill.i>=0||drillScript)){
   name=order[B.seq%order.length];range=max(2.13,acts[name][3]-.1)
  }
  if(d<range&&B.wait<=0&&nextStrike<=0&&name!=='veil'){
   attackEnemy(name);B.seq++;

   if(B.phase&&name==='nova'){
    let a=face(P,B);
    for(let i of [-1,0,1])sigil(plus(P.pos,[cos(a)*i*3.66,0,-sin(a)*i*3.66]),1.626,B.wind+1.037,ruby)
   }
  }
  else{
   let far=d>=range-.13;B.speed=far?.97:.36;
   let dir=aim+(far?(B.slot%2?.145:-.109):(B.slot||B.seq)%2?1.531:-1.531);
   slide(B,dir,dt*(far?foes[stage].walk*(standard?1.46:1.1)*(B.phase?1.41:1):1.34))
  }
 }else if(B.act==='veil'){
  B.speed=.883;B.yaw=aim;
  let q=B.t/B.dur;B.fade=.812*sin(q*PI);
  if(B.t+dt>=B.dur){B.fade=0;B.wait=.18}
  if(q<.83){
   slide(B,aim+B.veilSide*(d<3.3?2.043:1.283),dt*6.56*sin(PI*q));
   if(!ghosts.length||ghosts.at(-1).life<.281)ghosts.push({mats:B.mats,skin:B.skin,life:.354})
  }
 }else if(B.act==='strike'){
  let q=B.t/B.wind;
  if(!['frozen','cinders'].includes(B.type)&&q<(B.type==='dash'?.79:.577))B.yaw+=turn(B.yaw,aim)*min(dt*6.8,1);
  let span=B.type==='dash'?.37:B.type==='vault'?.83:.47;
  if(B.type==='arcDash'&&q<.65){
   slide(B,aim+(B.seq%2?1.51:-1.51),dt*5.4*sin(q*PI/.65));
   if(elapsed-(B.echoTime||0)>.053){ghosts.push({mats:B.mats,skin:B.skin,life:.27});B.echoTime=elapsed}
  }
  let amt=B.lunge*(smooth((q-1+span)/span)-smooth((q-dt/B.wind-1+span)/span));
  let spacing=beast(B)&&!B.minion?1.97:1.215;
  if(d>spacing)slide(B,B.yaw,min(d-spacing,amt));
  if(B.type==='slam'&&q<=1)B.arc=3.2;
  if(B.unblock&&q<=1)signal=[B.pos[0],B.pos[2],B.reach,.354+.572*q];
  if(!B.whoosh&&((B.unblock&&B.t>B.wind-.223)||goldCue())){
   B.whoosh=true;sfx(B.unblock?'charge':'parryCue')
  }
  if(!B.done&&q>=1){
   B.done=true;if(!B.unblock)sfx(beast(B)?B.skin==='wyrm'?'bite':'beast':'enemySwing');
   if(B.unblock){
    wave(B.pos,ruby,B.reach+.41,.572);burst(B.pos,ruby,79,1.024);shake=.086;sfx('boom')
   }
   enemyHit()
  }
 }else if(B.act==='change'&&random()<dt*17)burst(B.pos,ruby,5,1.412)
}
function cameraStep(dt,hard=false){
 if(rain){rainCamera();return}
 if(exploreCamera(dt,hard)){followSurge();return}
 let menu=mode==='menu',d=dist(),aim=face(P,B);
 if(menu){
  camera={p:[-1.048+.119*sin(menuTime*.271),1.416+.037*sin(menuTime*.581),10.829+.122*cos(menuTime*.218)],yaw:.148+.009*sin(menuTime*.274),pitch:.026,fov:max(.479,.654/aspect),roll:0};return
 }
 let k=1-exp(-dt*8.6);
 if(hard)theta=aim;else theta+=clamp(turn(theta,aim)*k,-dt*4.718,dt*4.718);
 let intro=smooth((opening-.74)/1.45);let close=1-smooth((d-1.36)/6.29),angle=theta+.463+.119*close-.372*intro,side=1.046+.314*close-.53*intro;
 let back=3.916+close*.642+max(0,1.38-aspect)*.66;
 let pitch=-.216-.032*close+(stage===2?.078:0)*close+.249*intro;
 if(beast(B)&&!B.minion){
  let far=smooth((d-1.87)/6),big=B.skin==='wyrm';
  angle=theta+.457-.406*far;side=1.083-.796*far;
  back=4.62+1.01*close+(big?.18:0);pitch=-.161+.052*close;
  if(kinOf(B)){const large=['oriole','registrar','basalt','koi'].includes(B.skin);back+=large?1.31:.53;pitch+=large?.052:.012}
 }
 let want=[P.pos[0]+sin(angle)*back+cos(angle)*side,P.pos[1]+2.246+close*.453-.914*intro,P.pos[2]+cos(angle)*back-sin(angle)*side];
 let baseFov=max(beast(B)?.605+.013*close:.61+.027*close,.7/aspect),fov=baseFov,yaw=angle,roll=0;
 if(beast(B))want[1]=P.pos[1]+2.264+.496*close;
 if(camRig.active&&shakes){
  // Apply comfort once at presentation. The parry clock and the impact
  // position stay independent from camera settings, including at zero.
  const zoom=camRig.curZoom*shakes,focus=camRig.curFocus*shakes,narrow=camRig.curFovW*shakes;
  if(zoom>0||focus>0){
   let toImp=sub(camRig.impactPos,want),dImp=hypot(...toImp)||1;
   let pull=min(.335*dImp,max(0,dImp-2.32))*zoom;
   want=plus(want,mul(toImp,pull/dImp));
   let sweep=(.39-.29*smooth((camRig.t-.052)/.272))*zoom;
   want[0]-=cos(angle)*sweep;want[2]+=sin(angle)*sweep;
   want[1]-=.435*zoom;
   want[1]=max(.72+P.pos[1],want[1]);
   let rel=sub(camRig.impactPos,want),horiz=max(.001,hypot(rel[0],rel[2]));
   let targetYaw=atan2(-rel[0],-rel[2]),targetPitch=atan2(rel[1],horiz);
   yaw=angle+turn(angle,targetYaw)*focus;
   pitch=mix(pitch,targetPitch,focus);
   fov=mix(baseFov,max(.475,.60/aspect),narrow);
   roll=clamp(camRig.curTilt,-.085,.085)
  }
  want=plus(want,mul(camRig.shockOffset,shakes));
  want[1]=max(.72+P.pos[1],want[1])
 }
 let sh=camRig.active&&camRig.tier==='perfect'?0:shake;
 let noise=()=>sh*shakes*(random()-.5);
 if(quest&&lockTime<.47&&!hard){
  let blend=1-exp(-dt*12);
  want=want.map((v,j)=>mix(camera.p[j],v,blend));yaw=camera.yaw+turn(camera.yaw,yaw)*blend;pitch=mix(camera.pitch,pitch,blend)
 }
 camera={p:[want[0]+noise(),want[1]+noise(),want[2]+noise()],pitch:pitch+noise()*.053,yaw:yaw+noise()*.054,fov,roll};followSurge();
 if(P.kata&&shakes&&!camRig.active&&(!quest||lockTime>=.47))kataCamera();
 if(hunt?.eclipse)eclipseCamera(dt)
}
function tick(dt){
 if(mode!=='play'&&mode!=='menu')return;
 if(P.impact&&(P.impact.age+=dt)>.31)P.impact=null;
 if(rain){tickRain(dt);return}
 if(mode!=='menu')camRigStep(dt);
 if(P.contact){
  P.contact.age+=dt;
  if(P.contact.age+1e-8>=CATCH_TIME)settleContact();
  cameraStep(dt);return
 }
 if(freeze>0){
  const held=min(freeze,dt);freeze-=held;
  if(mode!=='menu')cameraStep(held);
  dt-=held;if(dt<1e-8)return
 }
 if(slow>0){
  let u=1-clamp(slow/max(slowMax,.001));
  let rate=u<.5?mix(.34,.48,u*2):mix(.48,1,smooth((u-.5)*2));
  slow=max(0,slow-dt);dt*=rate
 }
 elapsed+=dt;signal=[0,0,0,0];noticeT-=dt;guideT-=dt;
 if(mode==='menu')menuTime+=dt;
 else{
  roundTime+=dt;opening=max(0,opening-dt);
  phaseTint=mix(phaseTint,B.phase?1:0,1-exp(-dt*1.31));
  for(let a of actorList){a.t+=dt;a.inv=max(0,a.inv-dt);a.ghost=max(a.hp,a.ghost-dt*a.maxhp*.431)}
  if(closing>0){
   closing-=dt;let a=P.hp?B:P;
   for(let fallen of actorList)if(fallen!==a&&fallen!==P&&!fallen.hp)fallen.fade=smooth((fallen.t-.17)/.66);
   if(P.hp&&P.act==='strike'&&P.special&&P.t<P.dur)specialStep(dt);
   a.fade=smooth((a.t-.38)/(a===P||!quest||a.named?1.55:.69));
   if(random()<dt*24)burst(a.heart,a.color,4,.77);
   if(closing<=0){finish();return}
  }else{
   clock+=dt;enterTime-=dt;navTime-=dt;studyTick(dt);if(mode!=='play')return;driftTime(dt);
   if(opening<1.75||P.act!=='idle')updateHero(dt);
   tour(dt);if(mode!=='play')return;if(opening<.862&&!closing){
    if(hunt?.eclipse)eclipseTick(dt);
    if(!closing)updateSigils(dt);if(!closing)movePack(dt)
   }
  }
 }
 motionFX(dt);cameraStep(dt);for(let a of actorList)animateActor(a);
 if(dt>0)Mantle.update(P,dt);
 if(mode==='play'&&typeof flourishTick==='function')flourishTick(dt)
}

