// Q uses the existing 0..100 voyage resource; each segment is exactly one third.
let rain=null,ruptures=[];
// 0 and 1 preserve the old preference. Level 2 also suppresses the
// screen-wide hit tint and parry flash while leaving danger cues visible.
let inkPulse=Math.floor(setting('subtle',0,0,2)),subtleInk=inkPulse>0;
const seaFoam=[.23,.94,1],whiteFire=[1,.93,.63],violet=[.5,.44,1];
const forwardAt=a=>[-sin(a),0,-cos(a)],rightAt=a=>[cos(a),0,-sin(a)];
const localPt=(p,a,x,y,z)=>[p[0]+x*cos(a)-z*sin(a),p[1]+y,p[2]-x*sin(a)-z*cos(a)];
const between=(a,b,k)=>a.map((x,i)=>mix(x,b[i],k));
function toggleInk(dir=1){
 inkPulse=(inkPulse+3+dir)%3;subtleInk=inkPulse>0;
 writeValue('ashmoon.subtle',String(inkPulse));optionsText()
}
const Q_SEGMENT=100/3;
function qSegments(value=P.q){
 // The epsilon absorbs rounding when two thirds are spent one at a time.
 return clamp(Math.floor(value/Q_SEGMENT+1e-9),0,3)
}
function chargeQ(n){
 if(rain||roaming()||mode!=='play')return;
 const before=qSegments();
 P.q=min(100,P.q+n*(jade(3)?1.24:1)*(seaCurse()===3?.5:1));
 const now=qSegments();
 if(now===3)P.q=100;
 if(now<=before)return;
 if(now===3){sfx('rest');burst(P.heart,whiteFire,18,.71)}
 else burst(P.heart,seaFoam,8,.39)
}
const specialTimes=[.203,.494,1.152];
arts.surge=[specialTimes[0],1.504,37,19,0,4.33,0,'silk',seaFoam];
function meterTarget(){
 return !roaming()&&B.hp>0&&B.act!=='change'&&B.fade<=.7
}
function specialPress(){
 const segments=qSegments();
 if(!segments){note('未满一段　·　命中、弹反或极限闪避蓄能',1.14);return}
 if(!meterTarget()){note('等待锁定可攻击的目标',.9);return}
 if(segments===3){startRain();return}
 if(P.act==='strike'&&['surge','dawn','deluge','riposte'].includes(P.type)||
     P.act==='hurt'||P.act==='heal'||P.act==='roll'){
  // An early tap must neither steal an execution nor debit a cancelled input.
  if(P.dur-P.t<=.28&&queue?.type!=='guard'&&queue?.type!=='execute')queue={type:'special',time:.32};
  return
 }
 startSpecial()
}
function startSpecial(){
 if(!qSegments()||!meterTarget())return;
 P.q=max(0,P.q-Q_SEGMENT);
 if(P.q<1e-8)P.q=0;
 queue=null;chainHeld=false;slow=freeze=0;P.comboT=0;
 const from=(P.curve||neutral).slice(),prepYaw=forms.silk[0][7];
 from[7]=prepYaw+turn(prepYaw,from[7]);
 if(P.act==='strike')stopAttack();
 const yaw=face(P,B),[wind,duration,damage,post,dl,reach]=arts.surge;
 act(P,'strike',duration);
 Object.assign(P,{type:'surge',from,wind,damage,reach,lunge:dl,break:post,scored:false,yaw,
  swingIndex:0,stroke:'silk',arcTime:-wind,flight:0,
  special:{home:P.pos.slice(),yaw,advance:clamp(dist()-1.53,0,5.94),after:-1}});
 sfx('surging');P.inv=wind+.394;wave(P.pos,seaFoam,1.91,.37);burst(P.heart,seaFoam,18,.53);
 pose(P,false)
}
function specialShape(a){
 const t=a.t;
 const v=spline([[0,a.from],[.073,forms.silk[0]],[.203,forms.silk[1]],[.317,forms.silk[2]],
   [.38,forms.reed[0]],[.494,forms.reed[1]],[.598,forms.reed[2]],
   [.676,[-.32,.64,-.48,.21,.3,-.36,.54,1.53,-.39,.48,.42,.23,0]],
   [.849,[-.081,-.98,.14,-.3,1.82,.48,.61,-1.46,1.44,.35,-.63,1.35,0]],
   [1.027,[-.104,-.41,.31,-.16,2.44,.08,.77,-.09,2.48,.16,.41,1.76,0]],
   [1.152,[-.314,.08,-.58,.06,1.26,-.1,.32,0,-.73,.05,.71,1.36,0]],
   [1.253,[-.361,.21,-.62,.18,.89,-.33,.15,.05,-.99,.15,.51,1.22,0]],[1.504,neutral]],t);
 v[12]=a.flight||0;
 a.arcTime=t-a.wind;a.stroke=['silk','reed','eclipse'][a.swingIndex];
 return {v,spin:0}
}
function specialStep(dt){
 const a=P,t=a.t,e=a.special;
 const hitIndex=t<.342?0:t<.68?1:2;
 if(hitIndex!==a.swingIndex){
  a.swingIndex=hitIndex;a.wind=specialTimes[hitIndex];a.done=false;a.whoosh=false;a.scored=false;
  if(hitIndex===1){a.damage=41;a.break=19;sfx('dash')}
  else {a.damage=121;a.break=57;a.reach=5.63;a.inv=max(a.inv,.502);sfx('launch')}
 }
 const sidestep=-2.29*smooth(t/.207)+4.58*smooth((t-.252)/.247)-2.29*smooth((t-.566)/.423);
 const advance=.49*smooth(t/.211)+.28*smooth((t-.252)/.252)+.23*smooth((t-.573)/.486);
 const u=clamp((t-.663)/.489);
 a.flight=3.59*(1-(1-u)**3)*(1-u**5);
 if(t>.6&&t<1.153&&a.inv<=.018)a.inv=.1;
 let dest=localPt(e.home,e.yaw,sidestep,0,e.advance*advance),delta=sub(dest,P.pos);
 if(hypot(delta[0],delta[2])>.000001)slide(a,atan2(-delta[0],-delta[2]),hypot(delta[0],delta[2]));
 if(!roaming()&&t<a.wind-.035)a.yaw+=turn(a.yaw,face(a,B))*min(1,dt*19);
 if(t<1.16&&t-e.after>.049){ghosts.push({skin:'hero',mats:a.mats,life:.331});e.after=t}
 if(!a.whoosh&&t>a.wind-.117){a.whoosh=true;if(hitIndex===2)sfx('crush')}
 if(!a.done&&t>=a.wind){
  a.done=true;
  if(hitIndex===2){
   a.flight=0;quake(a.pos,5.69,amber);sfx('slam');shake=.149;flash=.182
  }else{
   wave(a.pos,seaFoam,3.5,.315);
   burst(a.heart,hitIndex?sunGold:seaFoam,24,.83)
  }
  sweepTargets();
 }
}
function quake(p,size,c){
 ruptures.push({p:p.slice(),size,c,born:elapsed});
 wave(p,c,size,.49);wave(p,pale,size*.73,.63);wave(p,seaFoam,size*1.18,.58);
 burst(plus(p,[0,.15,0]),c,108,1.59);burst(plus(p,[0,.26,0]),pale,45,1.07)
}
function quakeFX(){
 ruptures=ruptures.filter(r=>elapsed-r.born<.83);
 for(let {p,size,c,born} of ruptures){
  let t=(elapsed-born)/.83,u=1-(1-t)**4;
  glow(plus(p,[0,.23,0]),4.9,c,.79*(1-t),1.87);
  for(let i=0;i<28;i++){
   let a=i*2.39996,d=size*(.49+.48*(sin(i*13.7)*.5+.5))*u,k=(1-t)**2;
   let prev=plus(p,[0,.067,0]);
   for(let j=1;j<=5;j++){
    let q=localPt(p,a,.22*sin(j*2.67+i*3.5),.079,d*j/5),w=mul(rightAt(a),.124*(1-j*.155));
    ribbon(prev,plus(prev,w),plus(q,w),q,c,k*1.85,k*1.85);prev=q
   }
   let h=(.46+.83*(1+sin(9*i)))*sin(PI*t**.57),tall=plus(prev,[0,h,0]);
   ribbon(tall,prev,localPt(prev,a,.16,0,.12),localPt(tall,a,.08,0,.06),i%3?c:pale,1.63*k,1.27*k);
   glow(tall,.23,pale,k)
  }
 }
}

// Q. Freeze enemy decision clocks for the cut, but animate the hero, effects and camera.
// All summoned blades are visual. The collapse is a single combat event per target.
const DROP=2.315,RAIN_END=3.43;
function startRain(){
 if(qSegments()!==3||!meterTarget())return;
 if(P.act==='dead'||rain)return;
 let yaw=face(P,B),start=P.pos.slice(),dir=forwardAt(yaw);
 // Reserve landing room in the same playable polygon, even at an arena edge.
 let dest={pos:B.pos.slice()};slide(dest,yaw,3.74);
 let room=dot(sub(dest.pos,B.pos),dir);
 if(room<2.96){
  let target={pos:B.pos.slice()};slide(target,yaw+PI,3.31-room);
  B.pos=target.pos;dest.pos=B.pos.slice();slide(dest,yaw,3.31)
 }
 if(dot(sub(dest.pos,B.pos),dir)<1.62){
  // Along a narrow bridge, pivot the crossing so the strike follows the lane.
  let a=bridge?atan2(-bridge.road.v[0],-bridge.road.v[2]):face(B,{pos:quest?centre(zone):[0,0,0]});
  for(let h of [a,a+PI]){let end={pos:B.pos.slice()};slide(end,h,3.67);if(rangeXZ(end.pos,B.pos)>2.82){yaw=h;dest=end;break}}
 }
 let mark=B.pos.slice(),near=localPt(mark,yaw,0,0,-clamp(rangeXZ(start,mark),2.3,5.2));
 if(bridge)bridgeClip(near,near[0],near[2]);
 P.impact=null;P.q=0;P.counter=0;P.inv=RAIN_END;queue=null;chainHeld=false;P.comboT=0;P.trail=[];slow=freeze=0;
 P.special=null;P.flight=0;P.yaw=yaw;act(P,'rain',RAIN_END);camRigReset();signal=[0,0,0,0];
 let blades=[];
 for(let j=0;j<3;j++){
  let n=[12,20,32][j];
  for(let i=0;i<n;i++){
   let a=TAU*(i+.43*j)/n;
   blades.push({a,j,r:2.68+j*1.84,h:.8+j*1.09+.39*sin(a*4+j),s:.86+j*.139+.106*cos(i*2.71),idx:i})
  }
 }
 rain={t:0,start,near,mark,end:dest.pos,yaw,blades,hit:false,entry:{...camera,p:camera.p.slice()},target:B,trail:-1};
 document.body.classList.add('cinema');cutFx('sword');sfx('ascent');speak('final',false);pose(P,false);rainCamera()
}
function endRain(interrupt=false){
 if(!rain)return;
 if(interrupt)cutFx('rain');
 let q=rain;rain=null;document.body.classList.remove('cinema');
 if(interrupt&&q.t<1.86){
  let p=P.pos.slice();P.pos=q.start.slice();slide(P,face(P,{pos:p}),rangeXZ(P.pos,p))
 }
 act(P,'idle');P.inv=interrupt?0:.21;P.flight=0;P.trail=[];P.special=null;queue=null;
 if(!closing){theta=face(P,B);P.yaw=theta}
 pose(P,false);cameraStep(0,true)
}
function rainShape(){
 const t=rain.t;
 let v=spline([
  [0,neutral],[.245,[-.274,-.84,-.39,-.26,.38,-.67,1.36,2.59,.12,.94,-.38,1.27,0]],
  [.433,[-.071,.41,.09,.13,1.83,-.33,.63,.66,1.52,.32,.42,1.05,0]],
  [.887,[-.086,-.62,.23,-.18,2.47,.31,.28,-.63,1.67,.24,-.45,-.42,0]],
  [1.289,[-.081,-.87,.04,-.32,1.96,1.33,.42,-2.33,.69,1.41,-.41,.63,0]],
  [1.54,[-.203,-.94,-.56,-.28,-.1,.55,1.51,-.41,-.31,.72,-.53,1.12,0]],
  [1.775,[-.246,.42,-.63,.12,1.82,.07,.16,.03,-.21,.26,.89,-1.27,0]],
  [1.949,[-.276,1.12,-.42,.2,1.28,-.82,.47,1.61,-.23,1.53,.68,-.58,0]],
  [2.21,[-.074,.59,-.13,.03,.2,.88,.26,-1.61,-.37,1.49,.32,-.32,0]],
  [2.385,[-.123,.31,-.22,-.06,.02,.69,.42,-1.17,-.49,1.05,.33,-.24,0]],
  [2.976,[-.034,.14,-.04,-.07,.1,.4,.34,-1.32,-.43,.96,.28,-.16,0]],
  [RAIN_END,neutral]],t);
 v[12]=P.flight;
 return {v,spin:TAU*smooth((t-.24)/.683)}
}
function collapse(){
 let q=rain;if(q.hit)return;
 q.hit=true;
 let victims=enemies().filter(a=>rangeXZ(a.pos,q.mark)<7.5);
 let d=Math.round(boostedPower(396)*(1+(quest?.power||hunt?.owner?.power||0)*.105)*(bonus.includes('might')?1.22:1)*(standard?1:1.24));
 for(let a of victims)against(a,()=>{
  B.hp=max(0,B.hp-d);scoredHit(B,d);stats.hits++;B.trail=[];B.next='';
  strikeContact(B,a===victims[0],true);
  if(B.hp===0)defeat(B);else{
   act(B,'hurt',.61);B.wait=.061;B.post=0;checkBoss()
  }
 });
 if(!B.hp&&!closing)focusEnemy(enemies()[0]);
 shake=.178;freeze=0;flash=0;sigils=[];quake(q.mark,7.54,whiteFire);quake(q.mark,5.29,seaFoam);
 stats.finals=(stats.finals||0)+1;award('torrent')
}
function tickRain(dt){
 let q=rain;
 if(q.hold>0){
  const held=min(q.hold,dt);q.hold-=held;
  dt-=held;if(dt<1e-8)return
 }
 let prev=q.t,t=q.t+=dt;
 elapsed+=dt;clock+=dt;roundTime+=dt;P.t=t;P.inv=RAIN_END-t;noticeT=0;
 let hover=smooth((t-.245)/.657),descent=clamp((t-1.493)/.321);
 P.flight=(6.51+.11*sin(t*6))*hover*(1-descent**2.3);
 let up=between(q.start,q.near,hover);
 P.pos=between(between(up,q.mark,descent**2.15),q.end,1-(1-clamp((t-1.814)/.171))**2.04);
 if(t>=1.808)P.flight=0;
 P.yaw=q.yaw;
 if(prev<.756&&t>=.756){burst(plus(P.pos,[0,P.flight+1.2,0]),seaFoam,77,1.8)}
 if(prev<1.509&&t>=1.509)sfx('shower');
 if(prev<1.823&&t>=1.823){burst(q.mark,seaFoam,55,1.33)}
 
 if(t>=DROP&&!q.hit)collapse();
 for(let a of actorList)if(a!==P){
  if(a.act==='dead'||q.hit&&a.act==='hurt')a.t+=dt*.53;
  if(!a.hp)a.fade=smooth((a.t-.29)/.51);
  a.ghost=max(a.hp,a.ghost-a.maxhp*.69*dt)
 }
 if(t>1.55&&t<2.02&&t-q.trail>.024){ghosts.push({skin:'hero',mats:P.mats,life:.33});q.trail=t}
 ghosts=ghosts.filter(g=>(g.life-=dt)>0);motionFX(dt);
 for(let a of actorList)pose(a,false);
 rainCamera();if(t>=RAIN_END)endRain();if(dt>0)Mantle.update(P,dt)
}
// Anchor the wide shot to the take-off position so each crossing stays readable.
function followSurge(){
 if(P.act!=='strike'||P.type!=='surge'||!P.special)return;
 let {home,yaw,advance}=P.special,t=P.t,w=smooth(t/.152)*(1-smooth((t-1.236)/.259)),lift=P.flight||0;
 let pos=localPt(home,yaw,1.08,2.15+lift*.46,-5.32+advance*.37);
 let target=localPt(home,yaw,0,1.18+lift*.67,advance*.72+.61),v=sub(target,pos);
 camera.p=between(camera.p,pos,w);camera.yaw+=turn(camera.yaw,atan2(-v[0],-v[2]))*w;
 camera.pitch=mix(camera.pitch,atan2(v[1],hypot(v[0],v[2])),w);
 camera.fov=mix(camera.fov,max(.618,.791/aspect),w)
}
function rainCamera(){
 let {t,yaw:y,near,mark,end,entry}=rain;
 let focus=plus(P.pos,[0,P.flight+1.14,0]);
 function look(p,target,fov,roll=0){
  let v=sub(target,p);
  return {p,yaw:atan2(-v[0],-v[2]),pitch:atan2(v[1],hypot(v[0],v[2])),fov:max(fov,.65/aspect),roll}
 }
 let eye,aim,roll=0,fov=.48;
 if(t<.302){
  let u=smooth(t/.285);
  eye=localPt(P.pos,y,1.84-u*.42,1.05-u*.31,1.74-u*.63);
  aim=plus(focus,[0,-.09,0]);fov=.486-u*.07;roll=-.143*u
 }else if(t<1.536){
  let k=smooth((t-.302)/.848),a=1.39+k*2.26;
  let r=mix(3.17,9.63,smooth((t-.36)/.69))-.91*smooth((t-1.17)/.333);
  eye=localPt(P.pos,y,r*sin(a),max(.7,P.flight+.43-.57*k),r*cos(a));
  aim=plus(focus,[0,1.19*k,0]);fov=.476+.113*k;roll=.139*cos(k*PI)
 }else if(t<1.862){
  let u=clamp((t-1.536)/.326);
  eye=localPt(mark,y,6.89-1.69*u,4.38-.66*u,-.53+1.82*u);
  aim=between(focus,plus(mark,[0,1.64,0]),.41);fov=.614;roll=-.24+.25*u
 }else{
  let u=clamp((t-1.862)/1.23),shock=t>DROP?sin((t-DROP)*81)*exp(-(t-DROP)*13):0;
  eye=localPt(end,y,1.47+1.26*u,.91+.5*u+shock*.163*shakes,3.53+.73*u);
  aim=localPt(end,y,-.21,1.38+sin(PI*u)*.42+.693*(1-smooth((t-2.23)/.251)),-1.26);
  fov=.529+.038*u+.037*shock*shakes+.068*(1-smooth((t-2.23)/.241));roll=.027*shock
 }
 camera=look(eye,aim,fov,roll);
 if(t>2.97&&!closing){
  let u=smooth((t-2.97)/.46),lock=face(P,B),a=lock+.56;
  let pos=localPt(P.pos,a,1.32,2.66,-4.53);
  camera.p=between(camera.p,pos,u);camera.yaw+=turn(camera.yaw,a)*u;
  camera.pitch=mix(camera.pitch,-.212,u);camera.fov=mix(camera.fov,.637,u)
 }
}
function rainMesh(){
 const {t,near,mark,yaw}=rain;
 if(t<.728||t>DROP+.071)return;
 for(let b of rain.blades){
  let u=smooth((t-.728-.033*b.j)/.154),a=b.a+.23*(t-.75)*(b.j%2?1:-1);
  let fall=clamp((t-1.87-b.j*.02)/(DROP-1.87-b.j*.02));
  let travel=smooth((t-1.534)/.64);
  let rad=b.r*u*(1-.847*fall**1.33);
  let ctr=between(near,mark,travel),dx=b.r*cos(a),dz=b.r*sin(a);
  // Expand out of the character in three tiers, then converge with a vertical plunge.
  let pos=localPt(ctr,yaw,rad*cos(a),mix(7.86+u*b.h,-.03,fall**1.63),rad*sin(a));
  let length=b.s*(1.1+.18*cos(a*3.0));
  b.pos=pos;b.d=length;b.k=u;
  if(u>.001)drawMesh('hero_blade',chain(move(...pos),ry(a+t),rx(-PI*.5),scale(length*max(.03,u))))
 }
}
function rainFX(){
 let {t,yaw,near,mark,blades,end}=rain;
 let center=plus(P.pos,[0,1.08+P.flight,0]);
 if(t<1.9){
  let s=sin(PI*clamp(t/1.9));
  glow(center,1.4,seaFoam,.58*s);
  for(let i=0;i<50;i++){
   let a=i*2.3999+t*2.87,h=(i*.27+t*4.4)%5.4-2.8;
   let v=localPt(center,a,0,h,1.16+.264*cos(i*12.6));
   glow(v,.138,i%3?seaFoam:pale,s*.76)
  }
 }
 if(t>.668&&t<1.84){
  let s=smooth((t-.668)/.197)*(1-smooth((t-1.536)/.304)),o=plus(near,[0,7.1,0]);
  for(let k=0;k<3;k++){
   let radius=[2.1,4.21,6.21][k]*s;
   for(let j=0;j<96;j++){
    let a=t*.373*(k%2?1:-1)+TAU*j/96,b=a+TAU/96;
    let pt=(z,r,h)=>localPt(o,z,0,k*.76+h,r);
    ribbon(pt(a,radius-.16,0),pt(a,radius,0),pt(b,radius,0),pt(b,radius-.16,0),k===1?whiteFire:seaFoam,.81*s,.81*s);
    if(j%3===0)ribbon(pt(a,radius-.11,.18),pt(a,radius,.18),pt(a+.014,radius+.03,.18),pt(a+.014,radius-.11,.18),pale,s,s)
   }
  }
 }
 if(t>.728&&t<=DROP+.03){
  for(let b of blades){
   if(!b.pos||!b.k)continue;
   let k=b.k,p=b.pos,l=b.d*k,c=b.j===1?whiteFire:seaFoam;
   glow(p,.54*k,c,.94);
   let width=mul(camRight,.031*l);
   quad(plus(p,[0,-.71*l,0]),width,[0,.73*l,0],c,.85);
   quad(plus(p,[0,-.11*l,0]),mul(camRight,.24*l),[0,.024*l,0],pale,.8);
   let h=.89+4.3*smooth((t-1.957)/.355);
   ribbon(sub(plus(p,[0,h,0]),width),sub(p,width),plus(p,width),plus(plus(p,[0,h,0]),width),c,k,k)
  }
 }
 if(t>1.581&&t<2.4){
  let q=1-smooth((t-1.961)/.414);
  let p=plus(near,[0,7.37,0]),h=plus(mark,[0,.96,0]),tail=plus(end,[0,.82,0]);
  for(let [x,z] of [[p,t<1.81?center:h],[h,t<1.989?center:tail]]){
   let w=mul(rightAt(yaw),.21*q);if(t<1.81&&x===h)continue;
   ribbon(sub(x,w),x,z,sub(z,w),seaFoam,q,1.96*q);
   ribbon(plus(x,w),x,z,plus(z,w),pale,q,1.56*q)
  }
 }
 if(t>DROP&&t<DROP+.62){
  let s=1-(t-DROP)/.62;
  for(let i=0;i<41;i++){
   let a=i*2.4,r=(.75+(i%10)*.27)*(1.6-s),p=localPt(mark,a,0,.04,r);
   let h=plus(p,[0,s*(2.4+2.1*sin(i*1.85)),0]),w=mul(rightAt(a),.091*s);
   ribbon(h,p,plus(p,w),plus(h,w),i%2?whiteFire:seaFoam,s*1.51,s)
  }
  glow(plus(mark,[0,.84,0]),4.8,amber,.84*s)
 }
}
