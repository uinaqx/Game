// The party shares attack timing and collision resolution. Each fighter keeps a separate
// animation, hit window, stagger gauge and health pool. B is the current lock-on.
let bridge=null,roster=[],nextStrike=0,killFocus=0,packWorth=0;
const reinforcements={2:[0,1],6:[1,0],9:[0,0],11:[1,0],15:[1],5:[0,1],14:[0,1]};
const watches=[[0,1],[1,10],[3,10],[7,10],[12,13]].map(([a,b],n)=>{
 let road=roads.find(r=>r.i===a&&r.j===b);
 return {road,n,spot:bridgePoint(road,(road.lo+road.hi)*.5,0),name:['断桥斥候','王门扈从','沉雾巡队','夜行巡队','王庭禁卫'][n]}
});
function bridgePoint(r,h,side){
 let {a,b,v,lo,hi}=r;
 return [a[0]+v[0]*h-v[2]*side,mix(a[1],b[1],clamp((h-lo)/(hi-lo))),a[2]+v[2]*h+v[0]*side]
}
function bridgeClip(pt,x,z){
 let {road:r}=bridge,{a,v,lo,hi}=r,u=x-a[0],w=z-a[2];
 let out=bridgePoint(r,clamp(u*v[0]+w*v[2],lo+.31,hi-.31),clamp(-u*v[2]+w*v[0],-3.2,3.2));
 pt.splice(0,3,...out)
}
// Store both caps at spawn. Switching difficulty in a journey keeps the
// surviving fraction of each enemy, including a partially wounded party.
function resizeEncounter(a){
 if(!a?.caps)return;
 const cap=a.caps[standard?1:0];
 if(cap===a.maxhp)return;
 const health=n=>n>0?max(1,Math.round(n*cap/a.maxhp)):0;
 a.hp=health(a.hp);a.ghost=health(a.ghost);a.maxhp=cap
}
function encounterCaps(a,easy,hard){
 const m=pilgrimPower(quest);
 a.caps=[Math.round(easy*m),Math.round(hard*m)];resizeEncounter(a)
}
function soldier(variant,pos,slot,hard=false){
 let hp=hard?277:variant?195:216;
 let a=actor(variant?'shade':'sentinel',pos,PI,variant?1.02:1.09,Math.round(hp*(standard?1:.78)),variant?lilac:ice);
 encounterCaps(a,Math.round(hp*.78),hp);
 a.variant=variant;a.label=hard?'拱卫骑士':variant?'夜行侍刃':'沉钟扈从';a.rank=0;a.minion=true;
 a.wait=.29+.27*slot;a.slot=slot;a.named=false;a.seq=slot%3;
 a.yaw=face(a,P);pose(a,false);return a
}
function setupGroup(){
 P.wounded=P.spentHeart=false;if(southernPack())return;
 let l=lands[zone],ids=held(zone)?null:reinforcements[zone];
 roster=[];bridge=null;nextStrike=0;killFocus=0;
 let leader=B.fade<1;
 if(leader){
  B.variant=stage;B.slot=0;B.wait=.21;B.seq=0;
  encounterCaps(B,B.hp,Math.round(B.hp*(B.named?1.44:B.rank===1?1.5:1.68)));roster.push(B)
 }
 if(ids){
  ids.forEach((variant,i)=>{
   let pos=plus(centre(zone),[(i?1:-1)*(ids.length>1?2.73:2.15),0,i?-.54:1.41]);
   roster.push(soldier(variant,pos,roster.length,zone===11))
  });
  B=roster[0];stage=B.variant
 }
 actorList=[P,...(roster.length?roster:[B])];
 packWorth=B.named?490:B.rank===1?315:160;
 for(let a of actorList)pose(a,false)
}
const enemies=()=>actorList.filter(a=>a!==P&&a.hp>0&&a.act!=='dead'&&a.fade<1);
function detectPatrol(){
 if(!quest||duel||rain)return false;
 for(let site of watches){
  if(quest.patrols.includes(site.n))continue;
  let {road:r,spot}=site;
  if(rangeXZ(P.pos,spot)>min(12.9,(r.hi-r.lo)*.48))continue;
  // Remember which way the incoming traveller was crossing before lock-on.
  const along=dot(sub(P.pos,spot),r.v);
  bridge={...site,forward:abs(along)<.12?zone===r.i:along<0};duel=true;P.wounded=P.spentHeart=false;stage=site.n%2;let mid=(r.lo+r.hi)/2;
  roster=[soldier(stage,bridgePoint(r,mid-.78,-1.24),0,site.n===4),soldier(1-stage,bridgePoint(r,mid+1.26,1.3),1,site.n===4)];
  B=roster[0];actorList=[P,...roster];packWorth=site.n===4?165:75;killFocus=0;nextStrike=0;
  if(completeLetter(2))P.q=max(P.q,12);
  lockTime=0;theta=face(P,B);guideT=site.n===0?13:0;
  P.comboT=0;note(site.name+'　·　双人夹击',1.6);sfx('warning');
  if(site.n===0&&quest.narrative&&tutorialOn&&readValue('ashmoon.taught')!=='1'){
   keys={};queue=null;stick=[0,0];mode='teaching';uiMode()
  }
  return true
 }
 return false
}
function warningFoe(){
 let pick=null;
 for(let a of actorList){
  if(a===P||a.hp<=0||a.act!=='strike'||a.done||a.t>=a.wind)continue;
  if(!pick||a.wind-a.t<pick.wind-pick.t)pick=a
 }
 return pick||B
}
function focusEnemy(a){
 if(!a||a===B)return;
 if(queue?.type==='execute')queue=null;
 B=a;stage=a.variant??stage;
 actorList=[P,a,...actorList.filter(x=>x!==P&&x!==a)]
}
function cycleTarget(){
 if(roaming()||closing||rain||mode!=='play')return;
 let alive=roster.filter(a=>a.hp>0);
 if(alive.length>1){focusEnemy(alive[(alive.indexOf(B)+1)%alive.length]);killFocus=1.59}
}
// Scope legacy one-on-one calculations to one of several independent actors.
function against(a,fn){
 let lock=B,area=stage;
 B=a;stage=a.variant??stage;
 try{return fn()}finally{B=lock;stage=area}
}
function poise(a){if(kinOf(a))return Math.round(kinOf(a).poise*(standard?1:.82));return a.minion?66:Math.round(foes[a.variant??stage].posture*(standard?1.36:1))}
function sweepTargets(){
 if(roaming()||closing)return;
 let all=enemies(),area=['surge','sweep','wheel','eclipse','dawn','tide','split'].includes(P.type);
 for(let a of all){
  if(a!==B&&!area&&P.type==='riposte')continue;
  against(a,()=>playerHit());
 }
 if(B.hp<=0&&!closing)focusEnemy(enemies().sort((a,b)=>rangeXZ(a.pos,P.pos)-rangeXZ(b.pos,P.pos))[0])
}
function defeat(a){
 if(a===P||!enemies().length){vanish(a);return}
 act(a,'dead',.65);a.trail=[];a.speed=0;a.post=0;
 burst(a.heart,a.color,58,1.12);wave(a.pos,a.color,1.79,.4);
 if(!rain)chargeQ(7)
}
function movePack(dt){
 if(closing||roaming())return;
 nextStrike=max(0,nextStrike-dt);killFocus=max(0,killFocus-dt);
 let alive=enemies();
 for(let a of actorList)if(a!==P&&!a.hp)a.fade=smooth((a.t-.17)/.66);
 for(let a of alive){
  if(closing)break;
  against(a,()=>updateEnemy(dt))
 }
 if(closing)return;
 for(let i=0;i<alive.length;i++){
  let a=alive[i],ds=rangeXZ(a.pos,P.pos),overlap=(beast(a)&&!a.minion?1.93:1.07+.139*a.size)-ds;
  if(overlap>0&&P.act!=='roll'&&P.type!=='surge'){
   let angle=face(a,P),share=P.act==='idle'&&a.act!=='strike'?.93:.51;
   slide(P,angle,overlap*share);slide(a,angle,-overlap*(1-share))
  }
  for(let b of alive.slice(i+1)){
   let gap=1.19-rangeXZ(a.pos,b.pos);if(gap<=0)continue;
   let axis=face(a,b);slide(a,axis,-gap*.5);slide(b,axis,gap*.5)
  }
 }
 if(alive.length>1&&!killFocus&&P.act==='idle'&&!camRig.active){
  let near=alive.sort((a,b)=>rangeXZ(a.pos,P.pos)-rangeXZ(b.pos,P.pos))[0];
  if(rangeXZ(near.pos,P.pos)+1.85<dist()){focusEnemy(near);killFocus=.52}
 }
}
Object.assign(acts,{
 pair:[.62,.19,18,3.32,1.94,.86],
 hook:[.514,.594,23,3.39,2.27,.9],
 arcDash:[.807,.41,24,3.25,1.37,4.23],
 prison:[1.18,.63,28,3.56,1.28,1.74],
 vault:[1.139,.76,37,4.33,3.2,4.7],
 wavefront:[1.31,.78,35,5.44,3.2,.37],
 pierce:[.76,.51,23,3.63,1.47,1.52]
});
const assault=[
 ['dash','pair','tithe','vault','prison','back','arcDash','wavefront','pair','slam','toll'],
 ['arcDash','pair','veil','pierce','vault','rake','prison','whirl','veil','pair','arcDash'],
 ['pierce','pair','vault','back','prison','arcDash','tithe','wavefront','pair','toll','whirl'],
 ['nova','arcDash','pair','wavefront','pierce','vault','prison','pair','arcDash','whirl','tithe']
];
function pattern(){
 if(drill)return drillPattern();
 if(kinOf(B))return B.phase&&kinOf(B).late||kinOf(B).order;
 if(beast(B))return wildOrders[B.skin];
 if(B.minion)return B.variant?['arcDash','rake','back','pair','dash','cut']:['cut','dash','pair','back','tithe','cut'];
 return assault[B.phase?3:stage]
}
function castThreat(name){
 let angle=face(P,B);
 if(name==='prison'){
  // A delayed ring closes around the old position, leaving a narrow central lane.
  for(let j=0;j<7;j++){
   let a=angle+j*TAU/7;
   sigil(plus(P.pos,[3.22*cos(a),0,3.22*sin(a)]),1.55,B.wind+.47+.073*(j%2),lilac)
  }
 }
 if(name==='pierce'){
  for(let k=0;k<4;k++)sigil(plus(P.pos,[sin(angle)*(k-1)*2.33,0,cos(angle)*(k-1)*2.33]),1.37,B.wind+.18*k+.35,amber)
 }
 if(name==='wavefront'){
  for(let i=0;i<11;i++){
   let a=i*TAU/11;
   sigil(plus(B.pos,[sin(a)*6.44,0,cos(a)*6.44]),1.87,B.wind+.57,ruby)
  }
 }
}
function updateBattleHUD(){
 let ready=P.st>=70;
 document.body.classList.toggle('cinema',!!rain);
 $('health').classList.toggle('charged',ready);
 htmlIfChanged($('skillKey'),key(isPad?'RT':bound('KeyE')+' / 右键'));
 $('skillTitle').textContent=ready?'强化 · 飞瀑':'横扫';
 textIfChanged($('stNumber'),String(Math.floor(P.st))+' / 100');
 textIfChanged($('lifeRead'),Math.ceil(P.hp)+' / '+P.maxhp);
 $('health').classList.toggle('wounded',P.hp<=P.maxhp*.25);
 $('finPulse').style.strokeDashoffset=String(100-clamp(P.q,0,100));
 htmlIfChanged($('qKey'),key(isPad?'↑':bound('KeyQ')));
 $('finisher').classList.toggle('full',P.q>=100);
 $('finNumber').textContent=Math.floor(P.q)+'%';
 $('qFill').style.transform='scaleX('+P.q/100+')';
 $('finHint').textContent=P.q>=100?(roaming()?'接敌后释放':'终结技就绪'):'终结能量';
 let active=!roaming()&&!closing&&!rain&&roster.length>1;
 $('crowd').hidden=!active;$('enemyTags').hidden=!active;
 if(!active)return;
 const list=$('enemyTags'),alive=enemies(),taken=[];
 textIfChanged($('crowd'),'余敌 '+alive.length+(detailVisible()?'　'+(isPad?'方向键 →':bound('KeyT'))+' 切换锁定':''));
 if(alive.length>1){
  // Work in percentages of the render surface, never remeasure the HUD inside
  // combat. Preserve the current lock, and stack nearby readings above it.
  const unit=min(aspect<=1.5?1.5:1.26,(aspect<=1.5?2.17:2.24)/aspect);
  const w=unit*5.89,h=unit*aspect*1.12;
  for(const a of alive){
   const p=plus(a.pos,[0,2.47*a.size,0]),d=dot(sub(p,camera.p),camF);
   if(d<.23)continue;
   const coords=xf(VP,...p),x=50+50*coords[0]/d;
   let y=50-50*coords[1]/d;
   if(y<11||y>85||x<w*.55||x>100-w*.55)continue;
   const minY=x>34&&x<66?23:x<30?22:15;
   y=max(minY,y);
   const offset=taken.find(pt=>abs(pt[0]-x)<w&&abs(pt[1]-y)<h);
   if(offset){
    for(const shift of [-1,1,-2,2,-3,3]){
     const candidate=offset[1]+h*shift;
     if(candidate<minY||candidate>85)continue;
     if(taken.every(pt=>abs(pt[0]-x)>=w||abs(pt[1]-candidate)>=h-.01)){y=candidate;break}
    }
   }
   let mark=list.children[taken.length];
   if(!mark){
    mark=document.createElement('span');mark.innerHTML='<i></i><b>◇</b>';list.appendChild(mark)
   }
   mark.style.transform='translate3d(calc('+x.toFixed(2)+'vw - 50%),'+y.toFixed(2)+'vh,0)';
   mark.firstChild.style.transform='scaleX('+clamp(a.hp/a.maxhp)+')';
   mark.lastChild.hidden=a!==B;
   mark.classList.toggle('targeted',a===B);
   taken.push([x,y])
  }
 }
 while(list.childElementCount>taken.length)list.lastChild.remove()
}
