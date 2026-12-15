const amber=[1,.56,.146],sunGold=[1,.84,.42],ruby=[1,.073,.021],ice=[.256,.773,1],lilac=[1,.245,.628],pale=[.95,.975,1];
let sparks=[],rings=[],leaves=[],shake=0;
for(let i=0;i<537;i++)leaves.push([random()*32-16,random()*10,random()*32-16,random()*TAU]);
function burst(p,c,n=33,power=1){
 for(let i=0;i<n;i++){
  let a=random()*TAU,v=(random()*5+1)*power,life=.23+random()*.56;
  sparks.push({p:p.slice(),v:[sin(a)*v,(random()-.18)*v,cos(a)*v],c:i%5?c:pale,life,orig:life,size:(.012+random()*.024)*power})
 }
}
function wave(p,c,r=2,life=.48){rings.push({p:p.slice(),c,r,life,orig:life})}
function motionFX(dt){
 heroStride(dt);inkUpdates(dt);
 for(let s of sparks){
  s.life-=dt;s.v[1]-=dt*8;s.p=plus(s.p,mul(s.v,dt));
  if(s.p[1]<P.pos[1]+.024){s.v[1]*=-.37;s.p[1]=P.pos[1]+.028}
 }
 sparks=sparks.filter(s=>s.life>0).slice(-450);
 for(let r of rings)r.life-=dt;rings=rings.filter(r=>r.life>0);
 for(let a of actorList){
  a.hit=max(0,a.hit-dt*3.63);
  a.trail=a.trail.filter(v=>elapsed-v.t<.205);
  if(a!==P)a.step+=dt*6.9*a.speed;
  a.pace=mix(a.pace,a.speed,1-exp(-dt*13))
 }
 hurt=max(0,hurt-dt*1.72);flash=max(0,flash-dt*2.45);shake=max(0,shake-dt*.71);
}
function rollPhase(a){
 const t=clamp(a.t/a.dur);
 return mix(a.rollStart,a.rollEnd,t+t*t-t*t*t)
}
// Deflect the upper rig briefly around its root without moving the physics
// body, attack sockets, world markers or feet. Pose generation starts fresh
// each frame, so the tilt cannot accumulate when taking a photo or pausing.
function hitPose(a){
 const h=a.struck,m=a.mats,pivot=m.body;
 const t=elapsed-h.at;
 if(t<0||t>=.21||!pivot){a.struck=null;return}
 const k=(1-smooth(t/.21))*cos(13*t)*h.power*(h.large?.083:.191);
 const x=pivot[12],y=pivot[13],z=pivot[14];
 const recoil=chain(move(x,y,z),ry(h.yaw),rx(-k),rz(-k*h.side*.48),ry(-h.yaw),move(-x,-y,-z));
 for(const part in m)if(!/^(thigh|shin|foot|leg|ank|paw)/.test(part))m[part]=mat(recoil,m[part])
}
function pose(a,record=true){
 poseActor(a,record);
 if(a.struck)hitPose(a)
}
function poseActor(a,record){
 if(a.act==='omen'){eclipsePose(a);return}
 if(beast(a)){poseBeast(a);return}
 let me=a===P,boss=a.skin==='oracle',s=a.size,t=a.t,action=a.act,u=clamp(t/(a.dur||1)),pace=a.pace,step=a.step;
 let idle=sin(elapsed*2.36+(me?0:2)),stride=sin(step)*pace,walk=cos(step)*pace;
 if(action==='strike'||action==='rain'){
  attackFrame(a,action==='rain'?rainShape():choreography(a));
  a.tip=xf(a.mats.blade,0,0,boss?-1.62:me?-1.61:-1.33);a.base=xf(a.mats.blade,0,0,-.201);a.heart=xf(a.mats.body,0,.301,-.239);
  if(record&&action==='strike'&&a.arcTime>-.112&&a.arcTime<.153&&(!a.trail.length||a.trail.at(-1).t!==elapsed))a.trail.push({a:a.base,b:a.tip,t:elapsed});
  return
 }
 if(me&&['idle','guard','heal'].includes(action)){heroStand(a);return}
 let force=0,cast=action==='change'?sin(PI*u):0;
 let rolling=action==='roll',roll=rolling?abs(sin(PI*rollPhase(a))):0,guard=action==='guard'?1-smooth((t-a.guardTime)/max(.001,a.dur-a.guardTime)):0,heal=action==='heal'?sin(PI*u):0;
 let dead=action==='dead'?smooth(u):0,hit=action==='hurt'?sin(PI*u):0,kneel=action==='stun'?min(smooth(t/.19),1-smooth((t-a.dur+.21)/.21)):0;
 let tilt=-.045-(me&&roaming()?.274:.129)*pace-.38*kneel+.294*hit+.241*cast-.82*dead;
 let twist=.164+.144*stride-guard*.36,hop=0;
 let by=.953+idle*.009-.052*abs(stride)-.087*force-.158*guard-.111*heal-.36*kneel-.602*dead-.387*roll+hop+.148*cast;
 let root=chain(move(...a.pos),ry(a.yaw),scale(s),move(0,by,0));
 if(rolling)root=chain(root,ry(a.rollYaw-a.yaw),rx(-TAU*rollPhase(a)),ry(a.yaw-a.rollYaw));
 let M=a.mats={};
 M.body=chain(root,ry(twist),rx(tilt),rz(-.042*stride-.114*hit));
 function add(k,parent,...trans){M[k]=chain(M[parent],move(...meshes[a.skin+'_'+k].p),...trans)}
 add('head','body',ry(-twist*.63),rx(-tilt*.547-.088+.044*idle-.469*kneel-.241*dead));
 add('cape','body',ry(-.13*stride),rx(-.027-.355*pace-.095*force+.267*dead+.139*tilt));
 if(boss||a.skin==='shade')add('halo','body',rx(-tilt*.7),rz(elapsed*(a.phase?.64:.121)+cast*PI));
 for(let i of [-1,1]){
  let l=i<0?'L':'R',adv=stride*i*(a.back?-1:1),knee=.13+.726*max(0,-walk*i)+.196*pace+.241*force+.412*guard+1.59*roll+1.447*max(dead,kneel)*(i>0?1:.526);
  add('thigh'+l,'body',ry(-twist*.81),rz(i*(.123+.156*force+.106*guard)),rx(.067+adv*.625+.48*knee-.09+i*(.154+.27*force)-tilt*.74));
  add('shin'+l,'thigh'+l,rx(-knee));
  add('foot'+l,'shin'+l,rx(.62*knee-adv*.522-.168*i-.055));
  let right=i===1;
  let arm=.138-adv*.426+.049*idle+(right?.023:-.241),elbow=right?.394:.342,side=i*(.189+.047*idle+.096*pace);
  if(right){
   arm-=.18*pace;
   arm+=guard*.812-1.052*kneel+cast*1.854;side+=cast*.627-.634*guard;elbow+=guard*1.24;
  }else{
   arm+=.345*guard+heal*.986+-.22*pace+cast*1.162;
   side+=.579*heal-.589*force-.827*cast+.617*guard;elbow+=1.238*heal+1.04*guard
  }
  add('arm'+l,'body',rz(side),rx(arm+roll*1.04));
  add('fore'+l,'arm'+l,rx(elbow+roll*.619));
 }
 let hand=xf(M.foreR,0,-.293,0);
 let bladeYaw=me?-1.093:-1.334,bladePitch=me?-.356:-.281,bank=0;
 bladePitch+=guard*1.146+cast*1.871-.161*hit+.147*idle*.26;
 bladeYaw+=guard*2.122;
 if(rolling){bladePitch=-.44*PI+1.58*roll;bladeYaw=-1.533}
 M.blade=chain(move(...hand),ry(a.yaw+bladeYaw),rx(bladePitch),rz(bank),scale(s));
 a.tip=xf(M.blade,0,0,boss?-1.62:me?-1.61:-1.33);a.base=xf(M.blade,0,0,-.201);
 a.heart=xf(M.body,0,.301,-.239);
}
// The lens and flying slivers run on the impact clock while the pose is held.
// They share the existing effect buffer and never consume simulation randomness.
function restrainedImpact(){
 return subtleInk||systemMotion.matches||document.body.dataset.motion==='low'
}
function contactCamera(){
 const h=P.impact;
 if(!h||!shakes||P.contact||camRig.active||restrainedImpact()||P.act==='guard'||P.act==='roll')return;
 const t=h.age+.007,amp=h.power*shakes;
 const pulse=amp*sin(t*49)*exp(-t*19);
 const press=amp*(1-exp(-t*86))*(1-smooth(t/.253));
 camera.p=localPt(camera.p,camera.yaw,.062*h.side*pulse,.071*(h.rise||.26)*pulse,.108*press);
 camera.fov-=.023*press;
 camera.roll+=h.side*.012*pulse
}
function contactRays(){
 const h=P.impact;
 if(!h||h.age>h.stop+.097||lightweight||P.contact||restrainedImpact())return;
 const n=quality===0?4:8,u=clamp(h.age/(h.stop+.097)),fade=1-smooth(u);
 for(const origin of h.points){
  if(dot(sub(origin,camera.p),camF)<2.1||fxcount+60*n>fxdata.length)continue;
  // A narrow double taper along the cut and shorter broken sparks fanning out.
  for(let i=0;i<n;i++){
   const primary=i<2,a=h.angle+(i%2)*PI+Math.floor(i/2)*.79,c=cos(a),s=sin(a);
   const dir=plus(mul(camRight,c),mul(camUp,s));
   const len=(primary?1.08:.38+.2*sin(i*7))*(.6+.63*h.power);
   const width=(primary?.047:.03)*fade*(.52+.54*h.power);
   const normal=plus(mul(camRight,-s*width),mul(camUp,c*width));
   const tail=plus(origin,mul(dir,len*u*u));
   const peak=plus(origin,mul(dir,len*(.19+.81*u)));
   const tip=plus(origin,mul(dir,len*(.47+.53*(1-(1-u)**3))));
   const col=primary?whiteFire:i%3?h.color:pale;
   const a1=plus(peak,normal),a2=sub(peak,normal);
   vx(tail,col,fade*.24);vx(a1,col,fade*1.62);vx(a2,col,fade*1.62);
   vx(a2,col,fade*1.62);vx(a1,col,fade*1.62);vx(tip,col,0)
  }
 }
}
function effects(){
 if(mode==='panorama')return;
 let t=elapsed;
 for(let [xx,yy,z,k] of leaves){
  let x=((xx+16+t*(.44+k*.144))%32)-16,y=(yy+10-(t*(.321+k*.062))%10)%10;
  let p=[x+.424*sin(k+t),y,z+.709*cos(t*.831+k)];
  if(landscape()){
   p[0]=((p[0]-P.pos[0]+1616)%32)-16+P.pos[0];p[2]=((p[2]-P.pos[2]+1616)%32)-16+P.pos[2];p[1]+=P.pos[1]
  }
  if(dot(sub(p,camera.p),camF)<1.89)continue;
  let w=.013+.011*sin(k*121+t*2);
  if(k<2.6){
   let h=t*2.221+k;
   quad(p,[cos(h)*.043,.026*sin(k+t),.018],[.007*cos(k),.021*cos(h*1.36),.021],stage===0?ice:stage===1?lilac:k>1.42?ruby:amber,.71)
  }else{
   p[1]=10-y+P.pos[1];glow(p,.067+w*2,stage===0?ice:amber,.83);glow(p,.023+w,stage===0?pale:sunGold,1.68)
  }
 }
 if(landscape())scenicFX();else for(let i=0;i<12;i++){
  let a=TAU*(i+.5)/12,p=[11.41*sin(a),1.56+.04*sin(13*t+i),-11.41*cos(a)];
  if(hypot(p[0]-camera.p[0],p[2]-camera.p[2])<4.96)continue;
  glow(p,1.39,amber,.63+.15*sin(i+t*9));glow(p,.426,sunGold,.883,.726);
  glow([p[0],.078,p[2]],1.19,amber,.364,1.47)
 }
 for(let o of actorList){
  if(o.fade>.86)continue;
  let c=o===P&&o.act==='strike'?arts[o.type][8]:o.color;
  if(beast(o))beastFX(o);
  glow(o.heart,.25*o.size,c,.698);
  if(o===B&&stage===2)glow(o.heart,1.326,c,o.phase?.52:.26);
  if(!rain&&o.act==='strike'){
   if(!beast(o))slashFX(o);else wildArc(o);let q=clamp(o.t/o.wind);
   let col=o.unblock?ruby:amber;
   if(o===P)col=sunGold;
   if(o.t<o.wind+.15){
    glow(o.tip,(.461+q*.26)*o.size,col,.573+q*.554);
    if(o!==P&&o.unblock&&o.t>o.wind-.34&&o.t<o.wind)glow(o.heart,1.29,ruby,1.19);
    if(o!==P&&goldCue(o)&&covered(o))glow(o.heart,.744,ice,.781);
   }
  }
  if(o===P&&guardLive()){glow(o.base,.89,ice,1.17);glow(o.tip,.455,pale,.92)}
  if(o.act==='heal'||o.act==='change'||o.act==='stun')glow(o.heart,1.41,o.act==='heal'?amber:o.act==='stun'?sunGold:ruby,1.18);
  for(let i=1;i<o.trail.length;i++){
   let a=o.trail[i-1],b=o.trail[i],l=1-(t-a.t)/.205,r=1-(t-b.t)/.205;
   ribbon(a.a,a.b,b.b,b.a,c,l*.813,r*.813);
   ribbon(plus(mul(a.b,.93),mul(a.a,.07)),a.b,b.b,plus(mul(b.b,.93),mul(b.a,.07)),pale,l,r);
  }
 }
 contactRays();
 for(let s of sparks){
  let q=s.life/s.orig;
  quad(s.p,mul(s.v,.02*q),mul(camRight,s.size*.44),s.c,1.2*q);glow(s.p,s.size*5,s.c,q)
 }
 quakeFX();if(rain)rainFX();else{elementalFX();crestFX()}
 if(hunt?.eclipse&&!rain)eclipseEffects();
 if(!rain)for(let o of sigils){
  let progress=1-o.life/o.orig,d=o.r,y=o.p[1]+.058;
  function f(i,b,h=0){return [o.p[0]+sin(i*TAU/64)*b,y+h,o.p[2]+cos(i*TAU/64)*b]}
  for(let j=0;j<64;j++){
   ribbon(f(j,d-.36),f(j,d),f(j+1,d),f(j+1,d-.36),o.c,.79,.79);
   ribbon(f(j,d+.073),f(j,d),f(j+1,d),f(j+1,d+.073),pale,.83,.83);
   let r=d*progress;
   ribbon(f(j,0),f(j,r),f(j+1,r),f(j+1,0),o.c,.53,.53);
   ribbon(f(j,r-.114),f(j,r),f(j+1,r),f(j+1,r-.114),pale,.768,.768);
   if(j%2===0){
    let h=.48*progress*Math.abs(sin(j*78.68+elapsed*3.27));
    ribbon(f(j,d,h),f(j,d),f(j+.093,d),f(j+.093,d,h),o.c,.98,.98)
   }
  }
  for(let j=0;j<8;j++){
   let a=j*8+elapsed*3;
   ribbon(f(a,d*.93),f(a,d*.991),f(a+24,d*.991),f(a+24,d*.93),o.c,.714,.714)
  }
 }
 for(let a of rings){
  let u=1-a.life/a.orig,d=a.r*(1-(1-u)**2),y=a.p[1]+.054+.083*u;
  let f=(i,b)=>[a.p[0]+sin(i*TAU/72)*b,y,a.p[2]+cos(i*TAU/72)*b];
  for(let i=0;i<72;i++){
   ribbon(f(i,d-.273),f(i,d),f(i+1,d),f(i+1,d-.273),a.c,.66*(1-u),.66*(1-u));
   ribbon(f(i,d+.036),f(i,d),f(i+1,d),f(i+1,d+.036),a.c,1-u,1-u)
  }
 }
}

