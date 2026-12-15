// The ten eclipses. A rite takes the place of a normal action. A boss never
// begins one while an old floor mark, an attack or a phase transition is live.
let eclipsePane=false,eclipseTier=true,eclipsePrompt=false;
const eclipseRoster=[
 ['霜辙','让开正中的冰道，再回到鹿角之间。','gallop',
  ['gallop','prong','hooves','crown','frozen','prong'],['crown','prong']],
 ['逐焰','每团火都记下你曾停留的位置。保持移动。','cinders',
  ['swoop','talon','updraft','fang','cinders','swoop'],['talon','fang']],
 ['缺日','明暗扇面交替落下。绕进刚熄灭的扇面。','nova',
  ['arcDash','pierce','pair','vault','prison','nova','whirl','pair'],['pierce','back']],
 ['潮眼','退潮时进入青圈，涨潮时尽快离开圆心。','gyre',
  ['drift','grasp','gyre','spine','undertow','grasp'],['grasp','spine']],
 ['三叩','三道钟波从内向外。钻进已经响过的内圈。','tuning',
  ['bellCharge','doubleClaw','hammerFall','clamp','tuning','doubleClaw'],['bellCharge','clamp']],
 ['换笔','七印齐落前切换流派解印，也能翻滚躲开。','brush',
  ['foxLeap','brush','paperStorm','biteInk','redSeal','brush'],['brush','biteInk']],
 ['归羽','抢先拾取青色落羽，可令火雨熄灭。','quills',
  ['skyDive','fanWind','quills','talonFlare','sunfall','quills'],['fanWind','talonFlare']],
 ['折水','两页水帘交错。第一道缝在右，第二道在左。','letterFold',
  ['breach','finPair','moonSpring','finRake','letterFold','scatterScales'],['finRake','whisk']],
 ['沉城','趁城基升起削减架势，或在坠城前离开方印。','vaultTown',
  ['boulder','forePaw','lighthouse','snap','vaultTown','ebbGate'],['forePaw','snap']],
 ['勾销','线、点、扇依次落下，极限闪避勾销下一印。','finalSeal',
  ['redact','number','ledger','strikeOut','firstSeal','turnPage','finalSeal'],['redact','sealHand']]
];
const eclipseKey=(tier,part)=>'ashmoon.eclipse.1.'+Number(tier)+'.'+part;
const eclipseGrade=['—','丙','乙','甲'];
const eclipseDifficultyName=tier=>tier?'苦战':'旅人';
const eclipseClock=n=>Math.floor(n/60).toString().padStart(2,'0')+'∶'+Math.floor(n%60).toString().padStart(2,'0')+'.'+Math.floor((n*10+.00001)%10);
function eclipseRecord(i,tier=eclipseTier){
 const r=readJson(eclipseKey(tier,i)),circuit=i==='circuit';
 if(!r||!safeNumber(r.time)||!r.time||!Number.isInteger(r.rank)||r.rank<(circuit?10:1)||r.rank>(circuit?30:3))return null;
 return {time:r.time,rank:r.rank}
}
function eclipseRoute(tier=eclipseTier){
 const list=readJson(eclipseKey(tier,'route'));
 if(!Array.isArray(list)||list.length>=eclipseRoster.length||!list.every(r=>r&&safeNumber(r.time)&&r.time>0&&[1,2,3].includes(r.rank)))return [];
 return list.map(r=>({time:r.time,rank:r.rank}))
}
function eclipseSave(i,time,rank){
 const tier=hunt.tier,old=eclipseRecord(i,tier);
 const faster=!old||time<old.time,better=!old||rank>old.rank;
 if(faster||better)writeValue(eclipseKey(tier,i),JSON.stringify({time:faster?time:old.time,rank:better?rank:old.rank}));
 return {faster,better}
}
function eclipseSelect(value){
 if(eclipsePrompt&&!value){eclipseSeriesPrompt(false);return}
 eclipsePane=value;eclipsePrompt=false;
 if(value){
  const chosen=readValue('ashmoon.eclipse.tier');
  eclipseTier=chosen==='1'||chosen!=='0'&&standard
 }
 uiMode();
 if(!value)select(huntBook.length,false)
}
function eclipseChooseDifficulty(){
 if(mode!=='hunts'||!eclipsePane)return;
 eclipseTier=!eclipseTier;writeValue('ashmoon.eclipse.tier',Number(eclipseTier));eclipsePrompt=false;uiMode();select(eclipseRoster.length+1,false)
}
function eclipseSeriesPrompt(show){
 eclipsePrompt=show;uiMode();if(!show)select(eclipseRoster.length,false)
}
function odSeriesCard(){
 const route=eclipseRoute(),best=eclipseRecord('circuit');
 return {art:'arrival',icon:'sail',place:eclipseDifficultyName(eclipseTier)+' · 连战',title:route.length?'第 '+(route.length+1)+' 相 · '+eclipseRoster[route.length][0]:'十相连战',
  tip:'按顺序挑战十位首领。逐场记录进度，每场开始时补满生命与余烬。',
  mark:best?'最快 '+odTime(eclipseClock(best.time))+' · 最高 '+best.rank+' 印':''}
}
function eclipseShelf(){
 const route=eclipseRoute();
 if(eclipsePrompt){
  odResult(odSeriesCard(),'从头连战',
   '<p>本次已通过 '+route.length+' 相。重新开始会替换当前难度的连战进度，个人纪录与单场评级会保留。</p>',
   odAction('保留进度','eclipseSeriesPrompt(false)','back')+odAction('从第一相重新开始','startEclipse(0,[])','repeat'));return
 }
 const records=eclipseRoster.map((_,i)=>eclipseRecord(i)).filter(Boolean);
 const stars=records.reduce((n,r)=>n+r.rank,0);
 const status='已破 <b>'+records.length+' / 10</b>　印记 <b>'+stars+' / 30</b>';
 odPage('od-split od-hunts od-other',
  odHero(odBossCard(0,true),'alt-0')+'<section class="od-main">'+odHeadline('异相猎场',status)+
  '<p class="od-intro">极限翻滚可破护阵。战胜首领、未用余烬、躲开全部红印各得一印。</p>'+
  odHuntChoices(true)+'<footer class="od-footer">'+
  odAction(route.length?'继续连战 · 第 '+(route.length+1)+' 相':'十相连战','startEclipse('+route.length+',eclipseRoute())','sail','series')+
  odAction(eclipseDifficultyName(eclipseTier),'eclipseChooseDifficulty()','switch')+
  (route.length?odAction('从头连战','eclipseSeriesPrompt(true)','','series'):'')+
  odAction('返回','eclipseSelect(false)','back')+'</footer></section>')
}
function startEclipse(i,route=null){
 if(!Number.isInteger(i)||!eclipseRoster[i]||route!==null&&(!Array.isArray(route)||route.length!==i))return;
 if(hunt&&!hunt.eclipse||quest||expedition||drill)return;
 const previous=hunt?.previous??standard;
 if(eclipsePrompt&&i===0&&route)writeValue(eclipseKey(eclipseTier,'route'),null);
 eclipsePane=eclipsePrompt=false;
 hunt={eclipse:true,i,owner:null,previous,tier:eclipseTier,route};
 standard=hunt.tier;retryHunt()
}
function eclipseNext(){
 if(mode!=='report'||!hunt?.eclipse||!hunt.won||hunt.i>=eclipseRoster.length-1)return;
 startEclipse(hunt.i+1,hunt.result.next)
}
function eclipseSetup(){
 const i=hunt.i;
 hunt.result=null;
 hunt.rite={active:null,casts:0,attacks:0,wounds:0,breaks:0,evades:0,lift:0,after:[],message:'',messageTime:0};
 const hp=max(i===0?(standard?634:472):0,Math.round(B.maxhp*(i<2?1.18:1.08)));
 B.hp=B.maxhp=B.ghost=hp;
 P.pos=[0,0,3.84];B.pos=[0,0,-3.06];P.yaw=face(P,B);B.yaw=face(B,P);
 B.wait=.44;guideT=0;opening=2.04;
 pose(P,false);pose(B,false)
}
function eclipseFinish(){
 const h=hunt,x=h.rite;
 h.won=P.hp>0;
 const intact=!x.wounds,unspent=P.pots===3;
 const time=max(.001,Math.round(clock*1000)/1000),rank=h.won?1+Number(intact)+Number(unspent):0;
 const r=h.result={intact,unspent,time,rank,next:null};
 if(h.won){
  Object.assign(r,eclipseSave(h.i,time,rank));award('eclipseFirst');
  if(eclipseRoster.every((_,i)=>eclipseRecord(i,h.tier)))award('eclipseAll');
  if(h.route){
   r.next=[...h.route,{time,rank}];
   if(r.next.length===eclipseRoster.length){
    r.total=r.next.reduce((s,v)=>s+v.time,0);
    r.stars=r.next.reduce((s,v)=>s+v.rank,0);
    r.circuit=eclipseSave('circuit',r.total,r.stars);
    writeValue(eclipseKey(h.tier,'route'),null)
   }else writeValue(eclipseKey(h.tier,'route'),JSON.stringify(r.next))
  }
 }
 mode='report';uiMode()
}
function eclipseLabel(){
 return eclipseDifficultyName(hunt.tier)+' · '+(hunt.route?'十相连战 '+(hunt.i+1)+' / 10':'单场挑战')
}
function eclipsePause(){
 const card=odBossCard(hunt.i,true);
 card.place=eclipseLabel();
 odResult(card,'战斗暂停',
  '<div id="eclipsePause"><p>红印无法格挡。护阵减伤四成，终结技可穿透。极限翻滚击碎护阵，破架势可中止异相。</p></div>',
  odAction('继续战斗','pauseToggle()')+odAction('重试本场','retryHunt()')+odAction('战斗指引',"page('help')")+
  odAction('游戏设置',"page('settings')")+odAction(hunt.route?'保留连战并离开':'返回异相猎场','huntReturn()'),true)
}
function eclipsePanel(){
 const h=hunt,x=h.rite,r=h.result,done=!!r.total,i=h.i;
 const title=done?'十相圆满':h.won?'破相 · '+eclipseGrade[r.rank]+'等':'异相未破';
 const goal=(on,label)=>'<span class="'+(on?'met':'')+'">'+odIcon(on?'check':'shoal')+label+'</span>';
 const info=done?'连战用时 '+odTime(eclipseClock(r.total))+' · '+r.stars+' / 30 印'+(r.circuit.faster?' · 连战新纪录':''):
  !h.won?'重试本场，或回到异相猎场。':r.faster?'刷新本场最快纪录。':r.better?'本场最佳评级提升。':'本场最佳用时 '+odTime(eclipseClock(eclipseRecord(i,h.tier)?.time||r.time));
 const next=h.won&&i<eclipseRoster.length-1?odAction('下一相 · '+eclipseRoster[i+1][0],'eclipseNext()','enter'):'';
 const again=done?odAction('重新连战','startEclipse(0,[])','repeat'):!h.won||!h.route?odAction('重试本场','retryHunt()','repeat'):'';
 const card=odBossCard(i,true);card.place=eclipseLabel();card.mark='';
 if(h.won)card.tip='';
 odResult(card,title,
  '<div id="eclipseReport"><p>'+info+'</p><div class="od-goals">'+goal(h.won,'战胜首领')+goal(h.won&&r.unspent,'未用余烬')+goal(h.won&&r.intact,'异相无伤')+'</div>'+
   odStats([['用时',eclipseClock(r.time)],['弹反',stats.parries],['破阵',x.breaks],['异相受击',x.wounds]])+'</div>',
  next+again+odAction(h.route&&!done?'保留连战并离开':'返回异相猎场','huntReturn()','back'))
}
// The warning and the contact test share the very same world-space shapes.
// Nothing follows a moving target once its outline has appeared.
function eclipseArc(p,outer,inner=0,yaw=0,span=TAU){
 return {kind:'arc',p:p.slice(),outer,inner,yaw,span}
}
function eclipseLane(p,yaw,left,right,half=22){
 return {kind:'lane',p:p.slice(),yaw,left,right,half}
}
function eclipseContains(z,p){
 const dx=p[0]-z.p[0],dz=p[2]-z.p[2];
 if(z.kind==='lane'){
  const x=dx*cos(z.yaw)-dz*sin(z.yaw),f=-dx*sin(z.yaw)-dz*cos(z.yaw);
  return x>=z.left&&x<=z.right&&abs(f)<=z.half
 }
 const r=hypot(dx,dz);
 return r>=z.inner&&r<=z.outer&&(z.span===TAU||abs(turn(z.yaw,atan2(-dx,-dz)))<=z.span*.5)
}
const eclipseDanger=(beat,p=P.pos)=>!!beat?.zones?.some(z=>eclipseContains(z,p));
const eclipseNextBeat=r=>r?.beats.find(b=>!b.done&&!b.skip);
const eclipseOrder=()=>eclipseRoster[hunt.i][3];
function eclipseAttack(name){
 const x=hunt.rite,[lead,follow]=eclipseRoster[hunt.i][4];
 x.attacks++;
 // Leaving this opener unopposed gives the keeper a second strike. A clean
 // parry still moves the actor to hurt and interrupts the entire chain.
 if(!B.next&&name===lead&&(B.hp<=B.maxhp*.56||standard))B.next=follow
}
function eclipsePrepare(x){
 const i=hunt.i,late=B.phase||B.hp<=B.maxhp*.56,scale=standard?1:1.23;
 const origin=P.pos.slice(),core=B.pos.slice(),yaw=face(P,B),facing=face(B,P);
 const r=x.active={late,beats:[],start:P.stance,post:B.post,pressure:0,cleared:false,broken:false};
 const beat=(time,lead,tip,draw,power=18)=>{
  r.beats.push({at:time*scale,tell:max(0,time-lead)*scale,tip,draw,power,zones:null,done:false,skip:false})
 };
 const line=(l,h)=>eclipseLane(origin,yaw,l,h);
 const fan=(offset,n=4)=>Array.from({length:n},(_,j)=>eclipseArc(core,22,0,facing+offset+j*TAU/n,PI/n));
 switch(i){
  case 0:{
   beat(1.04,1.04,'侧让冰道',()=>[line(-1.36,1.36)],19);
   beat(1.88,.84,'回到中间',()=>[line(-5.31,-1.22),line(1.22,5.31)]);
   if(late)beat(2.71,.83,'再让一步',()=>[line(-1.54,1.54)],20);
   break
  }
  case 1:{
   for(let j=0;j<(late?4:3);j++)
    beat(1.04+.713*j,1.04,'离开旧脚印',()=>[eclipseArc(P.pos,late?2.23:1.99)],16);
   break
  }
  case 2:{
   const n=late?5:4;
   beat(1.26,1.26,'绕出明面',()=>fan(0,n),22);
   beat(2.26,1,'踏入暗面',()=>fan(PI/n,n),22);
   if(late)beat(3.18,.92,'明暗再换',()=>fan(0,n),22);
   break
  }
  case 3:{
   const eye=between(origin,core,min(.57,3.77/max(.1,dist())));
   const shelter=()=>[eclipseArc(eye,22,2.96)];
   beat(1.34,1.34,'进入青圈',shelter,22);
   beat(2.39,1.05,'离开潮眼',()=>[eclipseArc(eye,3.04)],22);
   if(late)beat(3.41,1.02,'再入青圈',shelter,22);
   break
  }
  case 4:{
   const a=late?3.62:3.11,b=late?6.31:6.02;
   beat(1.08,1.08,'第一叩 · 近处',()=>[eclipseArc(core,a)]);
   beat(1.91,.83,'第二叩 · 中段',()=>[eclipseArc(core,b,a)]);
   beat(2.74,.83,'第三叩 · 外圈',()=>[eclipseArc(core,22,b)],23);
   break
  }
  case 5:{
   r.switchTo=1-r.start;
   beat(1.51,1.51,'换至'+styleNames[r.switchTo]+'解印',()=>[
    eclipseArc(origin,1.74),...Array.from({length:6},(_,j)=>eclipseArc(localPt(origin,yaw+j*TAU/6,0,0,2.65),1.47))
   ],25);
   if(late)beat(2.4,.89,'离开残印',()=>[eclipseArc(P.pos,2.26)]);
   break
  }
  case 6:{
   const feather={pos:origin.slice()};
   slide(feather,yaw+(x.casts%2?.45:-.45),3.07);
   if(rangeXZ(feather.pos,origin)<1.81)slide(feather,face(feather,{pos:[0,0,0]}),2.6);
   r.feather=feather.pos;
   beat(1.55,1.55,'触碰青羽',()=>[eclipseArc(r.feather,22,1.16)],26);
   if(late)beat(2.41,.86,'再避火雨',()=>[eclipseArc(r.feather,22,1.16)],22);
   break
  }
  case 7:{
   const gap=g=>[line(-22,g-1.23),line(g+1.23,22)];
   beat(1.26,1.26,'进右侧空隙',()=>gap(1.92),20);
   beat(2.46,1.2,'移到左侧',()=>gap(-1.92),20);
   if(late)beat(3.43,.97,'回到中间',()=>gap(0),20);
   break
  }
  case 8:{
   r.limit=standard?40:30;
   beat(1.86,1.86,'击破城基',()=>[eclipseLane(origin,yaw,-3.44,3.44,3.44)],28);
   if(late)beat(2.88,1.02,'城角坠落',()=>[eclipseLane(origin,yaw+PI/4,-3.62,3.62,3.62)],21);
   break
  }
  case 9:{
   beat(1.08,1.08,'横移避线',()=>[line(-1.56,1.56)],20);
   beat(1.98,.9,'离开脚印',()=>[eclipseArc(P.pos,2.14)],20);
   beat(2.94,.96,'绕过扇面',()=>fan(turn(facing,face(B,P))),22);
   if(late)beat(3.93,.99,'终印 · 进青圈',()=>[eclipseArc(P.pos,22,2.31)],24);
   break
  }
 }
 x.casts++;x.attacks=0;
 act(B,'omen',r.beats.at(-1).at+.354);
 B.wind=r.beats[0].at;B.type=eclipseRoster[i][2];B.yaw=facing;B.next='';B.wait=.135;
 x.messageTime=0;
 sfx('omen');burst(B.heart,B.color,32,1.11)
}
function eclipsePose(a){
 // Render a native pose of the specific creature, without publishing a gold
 // parry cue or a normal strike event during the channel.
 a.act='strike';
 try{pose(a,false)}finally{a.act='omen'}
}
function eclipseStrikeDamage(d){
 const r=hunt.rite.active;
 return r&&!r.broken&&!r.cleared&&B.act==='omen'?max(1,Math.round(d*.6)):d
}
function eclipsePraise(x,word){
 x.message=word;x.messageTime=1.21;
 if(x.active.broken)return;
 x.active.broken=true;x.breaks++;
 sfx('omenBreak');tactile(.4,73);wave(B.pos,malachite,3.71,.45);burst(B.heart,malachite,41,1.14);
 empower(10);chargeQ(6)
}
function eclipseInterrupt(x,word){
 eclipsePraise(x,word);x.active=null;
 if(B.act==='omen'){
  act(B,'hurt',.501);B.wait=.21;B.post+=17;B.postDelay=2.1;checkBoss()
 }
}
function eclipseImpact(x,r,b,j){
 b.done=true;
 x.after.push({zones:b.zones,t:0});
 sfx('omenBeat');shake=max(shake,.051);
 if(!eclipseDanger(b))return;
 if(P.inv>0){
  if(P.act==='roll'){
   const was=P.awarded;kataDodge();
   if(!was&&P.awarded){
    x.evades++;
    const next=r.beats[j+1];
    if(hunt.i===9&&next&&!next.done){next.skip=true;eclipsePraise(x,'勾销下一印')}
    else if(!r.broken)eclipsePraise(x,'极限闪避 · 护阵已破')
   }
  }
  return
 }
 const hp=P.hp;takeDamage(b.power);
 if(P.hp<hp)x.wounds++
}
function eclipseTick(dt){
 const x=hunt.rite;
 x.messageTime-=dt;
 if(x.after.length)x.after=x.after.filter(a=>(a.t+=dt)<.378);
 if(x.active&&B.act!=='omen'){
  if(B.act==='stun'&&!x.active.cleared)eclipsePraise(x,'破架中止异相');
  x.active=null
 }
 if(!x.active){
  if(B.act!=='idle'||closing||sigils.length||x.casts&&x.attacks<(standard?2:3))return;
  eclipsePrepare(x)
 }
 const r=x.active;
 if(r.cleared)return;
 if(r.switchTo===P.stance){eclipseInterrupt(x,'换笔解印');return}
 if(r.feather&&rangeXZ(P.pos,r.feather)<=1.16){eclipseInterrupt(x,'青羽归巢');return}
 if(r.limit){
  r.pressure+=max(0,B.post-r.post);r.post=B.post;
  if(r.pressure>=r.limit){eclipseInterrupt(x,'城基已破');return}
 }
 for(let j=0;j<r.beats.length;j++){
  const b=r.beats[j];if(b.skip||b.done)continue;
  if(!b.zones&&B.t>=b.tell-1e-7)b.zones=b.draw();
  if(B.t>=b.at-1e-7){eclipseImpact(x,r,b,j);if(closing)return}
 }
 if(!eclipseNextBeat(r))r.cleared=true
}

// Area overlays use projected geometry, so the moving camera and the shallows
// of the archive cannot detach a danger mark from the playable floor.
function eclipseCamera(dt){
 const x=hunt.rite;if(!x)return;
 const target=B.act==='omen'&&!P.special&&!(camRig.active&&shakes)?1:0;
 x.lift=mix(x.lift,target,1-exp(-dt*9));
 if(x.lift<.001)return;
 const w=x.lift;
 camera.p=localPt(camera.p,camera.yaw,0,1.061*w,-.23*w);
 camera.pitch-=.118*w;camera.fov+=.086*w
}
const eclipseRed=[1,.177,.077],eclipseEdge=[1,.626,.253];
function eclipseStrip(a,b,width,color,opacity){
 const diff=sub(b,a),len=hypot(diff[0],diff[2]);if(len<.001)return;
 const side=[diff[2]*width/len,0,-diff[0]*width/len];
 quad(between(a,b,.5),mul(diff,.5),side,color,opacity)
}
function eclipseTrace(z,u,fade=0,danger=false){
 const glowIn=smooth((u-.56)/.44),impact=fade>0;
 const alpha=impact?(1-fade)**2:1;
 const tint=impact?eclipseEdge:eclipseRed,edge=impact?pale:eclipseEdge;
 const floor=alpha*(impact?.66:.205+glowIn*.174),strength=alpha*(impact?1.18:.89+glowIn*.34);
 const lift=.071+(impact?.574*sin(fade*PI):0);
 if(z.kind==='lane'){
  const {p,yaw,left,right,half}=z;
  const lateral=rightAt(yaw),along=mul(forwardAt(yaw),half),w=(right-left)/2;
  const center=localPt(p,yaw,(left+right)*.5,lift,0);
  quad(center,mul(lateral,w),along,tint,floor);
  quad(center,mul(lateral,w*smooth(u)),along,tint,.1*alpha);
  for(const sign of [-1,1]){
   const P=plus(center,mul(lateral,sign*w));
   quad(P,mul(lateral,.043),along,edge,strength);
   quad(plus(P,mul(lateral,-.094*sign)),mul(lateral,.081),along,tint,.91*strength);
   if(half<20)quad(plus(center,mul(along,sign)),mul(lateral,w),mul(forwardAt(yaw),.058),edge,strength);
   const h=impact?.867*(1-fade):.089+.231*glowIn;
   quad(plus(P,[0,h,0]),along,[0,h,0],tint,.381*strength)
  }
  return
 }
 const {p,inner,outer,span,yaw}=z,full=span===TAU;
 const n=Math.ceil((lightweight||quality===0?36:60)*span/TAU);
 const point=(phi,dist,height=lift)=>localPt(p,phi,0,height,dist);
 const top=lift+(impact?.971*(1-fade):.097+.277*glowIn);
 const from=yaw-span/2,step=span/n;
 for(let j=0;j<n;j++){
  let a=from+step*j,b=a+step;
  const innerA=point(a,inner),innerB=point(b,inner),outerA=point(a,outer),outerB=point(b,outer);
  ribbon(innerA,outerA,outerB,innerB,tint,floor,floor);
  ribbon(outerA,innerA,innerB,outerB,tint,floor,floor);
  if(outer<21){
   eclipseStrip(outerA,outerB,.054,edge,strength);
   ribbon(point(a,outer-.232),outerA,outerB,point(b,outer-.232),tint,strength,strength);
   ribbon(point(a,outer,top),outerA,outerB,point(b,outer,top),tint,strength*.72,strength*.72)
  }
  if(inner>0){
   const color=full&&outer>=21&&!impact?malachite:edge;
   eclipseStrip(innerA,innerB,.079,color,strength);
   ribbon(point(a,inner+.21),innerA,innerB,point(b,inner+.21),color,strength,strength);
   if(outer>=21&&full&&j%3===0)glow(point(a,inner,top),.204,color,.719*strength)
  }
  if(!full){
   if(j===0)eclipseStrip(innerA,outerA,.068,edge,strength);
   if(j===n-1)eclipseStrip(innerB,outerB,.068,edge,strength)
  }
  if(!impact&&danger&&outer<10){
   let radius=mix(inner,outer,smooth(u));
   eclipseStrip(point(a,radius),point(b,radius),.029,whiteFire,.62)
  }
 }
}
function eclipseAureole(r,b,t){
 const p=B.heart,size=1.397+.293*sin(PI*t),y=plus(p,[0,.232,0]);
 const dir=camRight,up=camUp;
 const point=(a,R)=>plus(y,plus(mul(dir,sin(a)*R),mul(up,cos(a)*R)));
 const n=32,offset=hunt.i*.712+B.t*.724;
 if(!r.broken)for(let i=0;i<n;i++){
  const a=offset+i*TAU/n,j=a+TAU/n,light=i/n<t;
  const l=point(a,size),m=point(j,size);
  ribbon(point(a,size-.117),l,m,point(j,size-.117),light?whiteFire:B.color,.81,.86);
  if(i%4===0){
   let top=point(a,size+.228),left=point(a-.053,size+.046),right=point(a+.053,size+.046);
   ribbon(l,left,top,right,light?whiteFire:B.color,.791,1.24)
  }
 }
 for(const side of [-1,1]){
  let a=plus(B.heart,mul(dir,.64*side)),d=sub(a,B.pos);
  let foot=plus(B.pos,[d[0],.1,d[2]]);
  ribbon(foot,plus(foot,mul(dir,.113)),plus(a,mul(dir,.036)),a,B.color,.379,.722)
 }
 if(r.feather){
  const bank=sin(B.t*4)*.19,feather=plus(r.feather,[0,.86+.148*sin(5*B.t),0]);
  const shaft=plus(mul(up,.714),mul(dir,.264+bank)),left=mul(dir,.227);
  const top=plus(feather,shaft),bottom=sub(feather,shaft);
  ribbon(bottom,sub(feather,left),top,feather,whiteFire,1.52,1.72);
  ribbon(bottom,feather,top,plus(feather,left),malachite,1.82,1.55);
  glow(feather,.96,malachite,.912)
 }
 if(r.switchTo!==undefined){
  const color=r.switchTo?malachite:ice;
  for(let j=0;j<7;j++){
   let a=TAU*j/7+B.t*.865;
   let pt=localPt(P.pos,a,0,1.289+.548*sin(j*3.127+B.t),1.57);
   glow(pt,.252,color,.786)
  }
 }
 if(eclipseDanger(b)){
  const place=plus(P.pos,[0,.098,0]);
  const danger=b.at-B.t<.297;
  for(let j=0;j<4;j++){
   const a=j*TAU/4+B.t;
   const v=localPt(place,a,0,0,.84-.31*t);
   const left=localPt(v,a,-.102,.1,-.342),right=localPt(v,a,.102,.1,-.342);
   ribbon(left,v,right,right,danger?whiteFire:eclipseEdge,.98,1.42)
  }
 }
}
function eclipseEffects(){
 const x=hunt.rite;if(closing||!x)return;
 for(const a of x.after)for(const z of a.zones)eclipseTrace(z,1,max(.001,a.t/.378));
 const r=x.active,b=eclipseNextBeat(r);if(!b||B.act!=='omen')return;
 for(const beat of r.beats){
  if(!beat.zones||beat.done||beat.skip)continue;
  const progress=clamp((B.t-beat.tell)/(beat.at-beat.tell));
  for(const z of beat.zones)eclipseTrace(z,progress,0,eclipseContains(z,P.pos))
 }
 eclipseAureole(r,b,clamp((B.t-b.tell)/(b.at-b.tell)))
}

const eclipseReadout=document.createElement('div');
eclipseReadout.id='eclipseReadout';eclipseReadout.hidden=true;
$('hud').append(eclipseReadout);
function eclipseHUD(){
 const el=eclipseReadout;
 const active=hunt?.eclipse&&hunt.rite&&!closing&&!rain;
 if(!active){if(!el.hidden)el.hidden=true;return}
 const h=hunt,x=h.rite,r=x.active,b=eclipseNextBeat(r);
 const [name,tip]=eclipseRoster[h.i];
 if(x.casts)$('stageTitle').hidden=true;
 else if(opening>0)$('stageTitle').innerHTML='<small>异 相 猎 场　·　'+eclipseDifficultyName(h.tier)+'</small>'+name;
 el.hidden=false;
 const danger=eclipseDanger(b);
 const title=(b?r.broken?'阵破':'护阵':h.route?'第 '+(h.i+1)+' 相':'异相')+'　·　'+name;
 let status=x.messageTime>0?x.message:x.casts?(x.casts===1&&!x.breaks?'极限滚过红印可破护阵':'异相受击 '+x.wounds+'　·　破阵 '+x.breaks):tip;
 let cue='',progress=0;
 if(b?.zones&&B.act==='omen'){
  cue=(danger?'危　':'安　')+Math.max(.1,Math.ceil((b.at-B.t)*10)*.1).toFixed(1);
  status=b.tip;
  if(r.switchTo!==undefined)status=key(isPad?'↓':bound('KeyE'))+status;
  if(r.limit)status+='　'+min(r.limit,Math.floor(r.pressure))+' / '+r.limit;
  progress=clamp((B.t-b.tell)/(b.at-b.tell))
 }
 htmlIfChanged(el,'<div class="'+(danger?'threat':'clear')+'"><header>'+title+'<em>'+cue+'</em></header>'+
  '<span>'+status+'</span>'+(cue?'<div class="eclipseMeter"><i></i></div>':'')+'</div>');
 if(cue)el.style.setProperty('--eclipseProgress',String(progress))
}
