// Per-shot editing and staging. Scenes use the same meshes, lighting, joints and cloth as exploration.
// The original combat actors are suspended, including their timers, until the final cut.
const cues=(prefix,n,first=1)=>Array.from({length:n},(_,i)=>prefix+(i+first));
const reels={
 arrival:[0,'序　·　海底的钟','courier',[...cues('pro',5),'wake','pro6','pro7'],['sea','moon','fire','hand','whale','wing','hero','gate'],'letters'],
 crossing:[1,'渡鸦记得','courier',cues('crow',6),['run','hero','wing','hand','close','north'],'letters'],
 market:[16,'一个故事的价钱','scribe',cues('market',4),['port','hero','close','pair'],'harbor'],
 frostCourt:[4,'代按的手印','hart',[...cues('hart',4),'west'],['wide','close','hero','mark','boss'],'letters'],
 stage:[8,'借　日','wyrm',[...cues('wyrm',4),'east'],['wide','boss','side','hero','close'],'letters'],
 gate:[10,'那颗秤砣','keeper',cues('north',3),['tower','city','hero'],'letters'],
 debt:[11,'第二个名字','keeper',cues('prison',3),['tower','close','hero'],'letters'],
 crab:[20,'封港的人','carapace',cues('crab',5),['wide','hero','close','side','boss'],'harbor'],
 ink:[27,'信有多重','vixen',cues('fox',5),['side','wide','hero','close','mark'],'letters'],
 paper:[30,'百鸟的来历','oriole',cues('bird',5),['wide','boss','hero','side','sky'],'sunward'],
 home:[31,'红　绳','postmaster',cues('whale',8),['ark','hero','close','hand','hero','pair','port','close'],'letters'],
 throne:[13,'最后一级台阶','oracle',[...cues('court',5),'king'],['city','hero','mark','side','close','boss'],'coronation'],
 price:[13,'借来的明天','oracle',cues('choice',5),['side','close','wing','hero','moon'],'letters'],
 dawn:[0,'结局一　·　第一趟早船','courier',cues('dawn',5),['hand','tower','fire','whale','gate'],'sunward'],
 vigil:[13,'结局二　·　守夜人','courier',cues('vigil',6),['hero','wing','city','tower','hand','pair'],'letters'],
 chorus:[31,'结局三　·　万家灯火','postmaster',cues('chorus',9),['hero','harbor','astral','grotto','ark','city','sea','close','whale'],'sunward'],
 abyss:[5,'水底的眼睛','abyss',cues('eye',3),['wide','close','sea'],'letters']
};
const inhabitants={
 1:['courier','渡鸦'],5:['keeper','守塔人'],16:['scribe','辛娘'],18:['wright','申伯'],23:['keeper','阿霁'],25:['courier','渡鸦'],31:['postmaster','小满']
};
const npcSpot=i=>plus(centre(i),[-5.4,0,-3.7]);
let reel=null,houseGuest=null;
function citizen(skin,pos,yaw){
 let a=actor(skin,pos.slice(),yaw,skin==='courier'?.277:1.09,1,amber);
 a.slot=0;a.civil=true;a.step=0;return a
}
function inhabitantPose(a,speaking=false){
 if(a.skin==='courier'){
  kinPose(a);return
 }
 let m=a.mats={},t=elapsed,s=sin(2.61*t),talk=speaking?sin(6.34*t):0;
 const part=(key,...ts)=>m[key]=chain(m.body,move(...meshes[a.skin+'_'+key].p),...ts);
 m.body=chain(move(...a.pos),ry(a.yaw),scale(a.size),move(0,1.068+.009*s,0),rx(-.06+.019*s),ry(.042*cos(t*.91)));
 part('head',rx(-.041+.044*talk),ry(.125*sin(t*.83)),rz(.033*s));
 part('armR',rz(.214+.012*s),rx(.14+.09*s+(speaking?.326+.139*talk:0)));
 part('armL',rz(-.23-.059*s),rx(.67+.07*cos(t*1.39)));
 a.heart=xf(m.head,0,.21,-.212)
}
function drawResident(depth,mir){
 if(!quest||!roaming()||!inhabitants[zone]||reel||mode==='panorama'||rain)return;
 const p=npcSpot(zone),d=rangeXZ(P.pos,p);
 if(d>51)return;
 const [skin]=inhabitants[zone];
 if(!houseGuest||houseGuest.island!==zone){
  houseGuest=citizen(skin,p,PI);houseGuest.island=zone
 }
 let a=houseGuest;
 a.yaw=face(a,P);a.pos[1]=p[1]+(skin==='courier'?.83+.156*sin(elapsed*2.16):0);
 inhabitantPose(a,d<3.7);
 for(let [key,T] of Object.entries(a.mats))drawMesh(a.skin+'_'+key,T)
}
const filmActive=()=>mode==='film'||mode==='conversation';
function filmScore(){return reel?.song||'letters'}
function filmTitle(){return reel?.title||''}
function onceSeen(id){return quest?.events.includes(id)}
function playOnce(id,done=null){
 if(!quest?.narrative||onceSeen(id)){done?.();return false}
 quest.events.push(id);
 if(id==='home')quest.writ=true;
 registerFilm(id);remember();
 if(readValue('ashmoon.cuts')==='skip'){done?.();return false}
 startReel(id,done);return true
}
function focusPoint(p,q,fov,roll=0){
 let v=sub(q,p);
 return {p,yaw:atan2(-v[0],-v[2]),pitch:atan2(v[1],hypot(v[0],v[2])),fov:max(fov,fov*1.42/aspect),roll}
}
function startReel(id,done=null,custom=null,replay=false){
 if(reel)return;
 const [place,title,guest,linesToPlay,shots,song]=custom||reels[id];
 let pausedState={P,B,zone,stage,camera,actorList,season,phaseTint,signal,elapsed,mode,shadeOut,freeYaw,look,shake,
    sparks,rings,elemental,ghosts,sigils,ruptures,flash,hurt,noticeT};
 reel={id,title,guest,lines:linesToPlay,shots,song,place,done,restore:pausedState,replay,custom,
  index:-1,t:0,seconds:0,paused:false};
 stopVoice();keys={};queue=null;stick=[0,0];cutFx('sword');cutFx('rain');
 mode=custom?'conversation':'film';uiMode();signal=[0,0,0,0];
 sparks=[];rings=[];elemental=[];ghosts=[];sigils=[];ruptures=[];flash=hurt=shake=0;shadeOut=1;
 $('film').hidden=false;$('film').classList.toggle('talk',!!custom);$('filmName').textContent=title;
 $('filmBack').hidden=!replay;
 precacheSpeech(linesToPlay.slice(0,3));
 stageFilm(place,guest);
 sfx(custom?'paper':'bell');cutNext()
}
function stageFilm(i,guest){
 zone=i;stage=lands[i][7];season=[+(stage===0),+(stage===1)];
 phaseTint=reel.id==='vigil'?.74:0;
 const place=plus(centre(i),i===13?[4.62,0,5.14]:[0,0,0]),crow=guest==='courier';
 let [side,distance]=crow?[1.47,2.34]:['wright','keeper','scribe','postmaster','diver'].includes(guest)?[.9,2.14]:[.41,5.48];
 let anchor=plus(place,reel.custom?[-5.4,0,-3.7]:[0,0,-1.36]);
 let pos=plus(anchor,[-side,0,distance]);
 P=actor('hero',pos,0,1,110,sunGold);P.fire=0;P.q=0;P.pots=3;
 let visitor;
 if(tideKin[guest])visitor=kinEnemy(guest,anchor);
 else if(['hart','wyrm','oracle','abyss'].includes(guest)){
  visitor=actor(guest,anchor,PI,guest==='oracle'?1.88:1.47,500,guest==='hart'?ice:guest==='wyrm'?lilac:amber);pose(visitor,false)
 }else visitor=citizen(guest,anchor,PI);
 if(crow)visitor.pos[1]=place[1]+1.03;
 B=visitor;P.yaw=face(P,B);B.yaw=face(B,P);P.gaitYaw=P.yaw;P.travel=[0,0,0];
 const messenger=citizen('courier',plus(P.pos,[1.12,1.14,-.65]),PI);
 reel.extra=messenger;reel.anchor=anchor;reel.heroBase=pos.slice();reel.initialYaw=P.yaw;
 actorList=[P,B];if(!crow&&['price','home','chorus'].includes(reel.id))actorList.push(messenger);
 deepFilmGuests();pose(P,false);Mantle.update(P,1/60);
 filmAct(0)
}
function cutNext(automatic=false){
 const s=reel;if(!s)return;
 if(s.paused)pauseReel();
 if(++s.index>=s.lines.length){endReel();return}
 const tag=s.lines[s.index],data=dialogues.get(tag);
 if(!data)throw Error('Missing cue '+tag);
 s.t=0;s.tag=tag;s.len=max(2.22,data[4]-.22);
 s.shot=s.shots[s.index%s.shots.length];s.voice=data[2];s.seconds=0;
 s.lastAudio=ac?.currentTime||0;
 $('filmCount').textContent=String(s.index+1).padStart(2,'0')+'  /  '+String(s.lines.length).padStart(2,'0');
 titleReel(s.index===0&&!s.custom?s.title:'');
 $('filmBar').style.transform='scaleX('+s.index/s.lines.length+')';
 if(!automatic)revealReelControls();
 const newZone=({harbor:19,astral:22,grotto:26})[s.shot];
 if(s.id==='chorus'){
  const area=newZone??(s.shot==='city'?13:s.shot==='whale'?0:s.place);
  if(area!==zone)stageFilm(area,s.guest)
 }
 precacheSpeech(s.lines.slice(s.index+1,s.index+3));
 speak(tag);filmAct(0);filmCamera()
}
function pauseReel(){
 if(!reel)return;
 reel.paused=!reel.paused;
 if(ac){if(reel.paused)ac.suspend?.().catch(()=>{});else ac.resume?.().catch(()=>{})}
 updateReelLabels();revealReelControls();
 $('film').classList.toggle('still',reel.paused)
}
function endReel(){
 if(!reel)return;
 if(reel.paused)pauseReel();
 const s=reel;
 releaseReelControls();stopVoice();$('film').hidden=true;reel=null;
 ({P,B,zone,stage,camera,actorList,season,phaseTint,signal,elapsed,mode,shadeOut,freeYaw,look,shake,
   sparks,rings,elemental,ghosts,sigils,ruptures,flash,hurt,noticeT}=s.restore);
 keys={};queue=null;stick=[0,0];
 if(mode==='play')cameraStep(0,true);
 uiMode();s.done?.()
}
function filmAct(dt){
 const r=reel,t=elapsed,travel=['run','gate','port'].includes(r.shot);
 let w=clamp(r.t/(r.len||1)),walk=travel?min(1.97,r.t*.397):0;
 P.pos=plus(r.heroBase,[0,0,-walk]);P.yaw=travel?0:r.initialYaw;
 P.pace=P.speed=travel?.218:0;P.step+=dt*5.19;
 P.t+=dt;P.travel=[0,0,travel?-.397*dt:0];
 if(travel)heroStride(dt);
 pose(P,false);
 // A restrained nod when the ferryman speaks, with the neck pivot and tassel following it.
 if(r.voice==='归火者')P.mats.head=mat(P.mats.head,rx(.043*sin(t*5.38)));
 if(dt>0)Mantle.update(P,dt);
 for(let a of actorList.slice(1)){
  if(a.civil){
   if(a.skin==='courier'){
    const v=a===B?r.anchor:plus(P.pos,[1.12,0,-.67]);
    a.pos=plus(v,[.214*sin(t*1.33),1.024+.148*sin(t*2.56),.29*cos(t*.96)]);a.yaw=face(a,P)
   }
   inhabitantPose(a,a.skin==='diver'?r.voice==='小篆':a===B&&r.voice!=='归火者')
  }else{
   a.t+=dt;
   if(a.skin==='oracle'&&r.id==='price'){a.act='stun';a.dur=100;a.t=1}
   if(kinOf(a)&&r.shot==='boss'){a.act='change';a.dur=4;a.t=4*w}
   else if(a.act==='change'){a.act='idle';a.t=0}
   pose(a,false)
  }
 }
}
function filmCamera(){
 const r=reel,u=clamp(r.t/r.len),v=smooth(u);
 const pos=centre(zone),lookAt=(p,q,fov,roll=0)=>camera=focusPoint(p,q,fov,roll);
 const c=(x,y,z)=>plus(pos,[x,y,z]),to=(p,x,y,z)=>plus(p,[x,y,z]);
 const eyes=xf(P.mats.head,0,.139,-.146),target=B.civil&&B.skin!=='courier'?xf(B.mats.head,0,.16,-.21):
 B.skin==='oracle'?xf(B.mats.head,0,.13,-.16):B.heart;
 let angle=P.yaw,forward=forwardAt(angle),right=rightAt(angle);
 const over=(a,l,h,d)=>plus(plus(a,mul(right,l)),plus(mul(forward,d),[0,h,0]));
 const middle=mul(plus(eyes,target),.5);
 const bodySize=kinOf(B)?.boss||['hart','wyrm','oracle','abyss'].includes(B.skin)?1.84:1;
 const fly=(a,b,q,f=.459)=>lookAt(between(a,b,v),q,f);
 switch(r.shot){
  case 'deepRun':fly([278,8.7,77.16],[306,8.8,77.26],[338,2.2,75.4],.43);break;
  case 'school':fly([369,11,110],[387,.32,101],[407,-1,79],.37);break;
  case 'office':fly(c(-10,9,16),c(-2,4,9),c(1.77,2.49,-1.2),.409);break;
  case 'lamp':case 'diver':{
   const diver=r.diver||B,p=xf(diver.mats.head,0,.173,-.221),front=forwardAt(diver.yaw),side=rightAt(diver.yaw);
   const ext=r.shot==='lamp'?.73:1;
   lookAt(plus(plus(plus(p,mul(front,(2.74-.34*v)*ext)),mul(side,.883-.51*v)),[0,.077-.211*v,0]),to(p,.07,-.093,0),.268);break
  }
  case 'mailbox':fly(c(1,3.56,10),c(8,3.82,8),c(-4,1.91,-9),.441);break;
  case 'window':fly(c(-2,2.67,-6),c(-6,2.89,-9),c(3,3.16,-21),.452);break;
  case 'hands':lookAt(over(target,-3.19+.476*v,.16,-3.81),xf(B.mats.handL1,0,0,-.28),.29);break;
  case 'koiFin':lookAt(over(target,6.56-1.26*v,-.781+.53*v,-2.31),xf(B.mats.body,0,.162,1.41),.397);break;
  case 'cityBack':lookAt(over(target,6.83-1.76*v,1.46,-1.48),xf(B.mats.body,0,1.68,0),.368);break;
  case 'sea':fly([-67,76,216],[12,43,154],[0,19,73],.397);break;
  case 'north':fly([12,46,117],[-29,22,84],[0,15,-34]);break;
  case 'tower':fly([-77,45,3],[-28,26,2],[0,24,-98],.387);break;
  case 'city':fly([77,84,-97],[20,65,-151],[0,55,-249],.388);break;
  case 'ark':fly([-58,87,605],[30,75,568],[2,55,462],.399);break;
  case 'sky':fly([47,81,316],[23,66,335],[0,59,461],.391);break;
  case 'moon':fly([4,11,151],[-1,9,141],[-6,17,98],.392);break;
  case 'whale':{
   let whale=[19+12*cos(elapsed*.142+.763),20.4+.891*sin(elapsed*1.235),86+4*sin(elapsed*.17)];
   fly([-.7,10.34,119],[8.6,14.7,115],whale,.43);break
  }
  case 'fire':{
   const coal=plus(camp(zone),[0,1.25,0]);
   fly(to(coal,-2.93,-.14,3.71),to(coal,1.49,.39,2.46),coal,.47);break
  }
  case 'harbor':case 'astral':case 'grotto':fly(c(7,5,11),c(-3,3,6),c(0,2.28,-3.8),.337);break;
  case 'port':fly(c(-13,7.4,16.1),c(-4,3.9,10),c(0,2.13,-1.4),.466);break;
  case 'gate':case 'run':lookAt(to(P.pos,-1.22+v*.83,1.48+v*.37,4.48-v),c(0,2.41,-6),.405);break;
  case 'hero':lookAt(over(eyes,-.86+.33*v,-.049+.094*v,1.94-.34*v),over(eyes,.128,-.066,0),.263);break;
  case 'hand':lookAt(over(eyes,1.03+.27*v,-1.42+.17*v,1.136),over(eyes,.27,-.657+.27*v,0),.367);break;
  case 'wing':{
   const a=B.skin==='courier'?B:r.extra,spot=xf(a.mats.body,0,.147,0);
   lookAt(over(spot,.82,-.076, -3.05+.39*v),to(spot,0,.12,0),.387);break
  }
  case 'wide':lookAt(over(middle,-4.47+v*1.74,2.87-1.741*v,-10.1+2.19*v),middle,.506);break;
  case 'close':lookAt(over(target,.77*bodySize,-.16-.071*v,(-2.4+.31*v)*bodySize),to(target,-.12,.06,0),.256+.022*(bodySize-1));break;
  case 'side':lookAt(over(middle,(6.31-1.6*v)*bodySize,.17+1.13*v,-.56),middle,.419);break;
  case 'boss':lookAt(over(target,2.17-2.76*v,-1.82+.67*v,-5.3),to(target,0,.12,0),.477);break;
  case 'mark':lookAt(over(target,-2.53+.44*v,-1.7+.59*v,-3.17),to(target,0,-.34,0),.396);break;
  default:lookAt(over(middle,-3.95+.76*v,.27+.31*v,-1.4+.53*v),middle,.416)
 }
 composeInsert(r);
 shadeOut=.21+.79*min(1,r.t/.36,(r.len-r.t)/.34)
}
function filmTick(dt){
 if(!reel||reel.paused)return;
 const r=reel;
 // Audio time keeps narration, captions and editing in sync even if a frame is expensive.
 let passed=dt;
 if(ac&&ac.state==='running'){
  const delta=ac.currentTime-r.lastAudio;
  if(delta>0)passed=delta;r.lastAudio=ac.currentTime
 }
 r.t+=passed;
 if(r.t>=r.len){cutNext(true);return}
 elapsed+=min(.091,dt);
 const steps=Math.max(1,Math.ceil(dt*65));
 for(let i=0;i<steps;i++)filmAct(dt/steps);
 filmCamera();
 $('filmBar').style.transform='scaleX('+((r.index+r.t/r.len)/r.lines.length)+')';
 $('letterbox').style.opacity=clamp((3.89-r.t)*1.5)
}
function filmInput(code){
 if(!filmActive())return false;
 revealReelControls();
 if((code==='Space'||code==='Enter')&&$('film').classList.contains('keyFocus')&&$('filmControls').contains(document.activeElement))document.activeElement.click();
 else if(code==='Escape'||code==='KeyS')endReel();
 else if(code==='Space'||code==='Enter'||code==='ArrowRight')cutNext();
 else if(code==='KeyP')pauseReel();
 else if(code==='KeyL')nextCaption();
 else if(code==='ArrowLeft')previousCaption();
 return true
}
