// World-space calligraphy. Cues are snapshots taken AFTER the hit test.
// No additional input windows, simulation randomness, draw calls or timers.
const {flourishCue,flourishTick,flourishDraw}=(()=>{
 const gold=[1,.66,.213],ivory=[1,.907,.569],jadeLight=[.302,1,.663],
       water=[.226,.709,1],foam=[.728,.957,1],red=[1,.235,.087];
 const life={stance:.646,parry:.422,final:.568};
 // Half-width of each broad shell or ceremonial wheel in the stunned pose.
 const shoulders={carapace:2.41,basalt:2.012,registrar:1.907};
 const marks=[];
 let owner=null;
 function restrained(){
  return lightweight||subtleInk||systemMotion.matches||document.body.dataset.motion==='low'
 }
 function alive(m){
  if(m.name==='break')return m.actor.act==='stun'&&m.actor.hp>0&&m.actor.t<m.actor.dur&&actorList.includes(m.actor);
  return elapsed>=m.at&&elapsed-m.at<life[m.name]
 }
 function cue(name,actor,point){
  if(mode!=='play'||rain||!point||restrained())return;
  if(owner!==P){marks.length=0;owner=P}
  // Per-event caps, including during rapid tapping and wide-area attacks.
  for(let i=marks.length-1;i>=0;i--){
   const old=marks[i];
   if(!alive(old)||old.name===name&&(name!=='break'||actor===old.actor))marks.splice(i,1)
  }
  if(marks.length>=6)marks.shift();
  // Freeze the facing at contact. Moving the camera after a cast will reveal
  // the same foreshortening and depth as the other effects in the scene.
  const yaw=name==='stance'?camera.yaw:P.yaw+clamp(turn(P.yaw,camera.yaw),-.41,.41);
  marks.push({name,actor,at:elapsed,center:point.slice(),yaw,school:P.stance})
 }
 function tick(){
  if(!marks.length)return;
  if(owner!==P){marks.length=0;owner=null;return}
  for(let i=marks.length-1;i>=0;i--)if(!alive(marks[i]))marks.splice(i,1);
  if(!marks.length)owner=null
 }
 // Sample each stroke once. Knots encode radius from the character, height,
 // depth and brush pressure. The nib is normal to the curve in its local plane.
 function cut(knots,steps){
  const points=[];
  for(let i=0;i<=steps;i++){
   const s=i*(knots.length-1)/steps,k=min(knots.length-2,Math.floor(s)),t=s-k;
   const a=knots[max(0,k-1)],b=knots[k],c=knots[k+1],d=knots[min(knots.length-1,k+2)];
   points.push(b.map((x,j)=>x+.5*t*(c[j]-a[j]+t*(2*a[j]-5*x+4*c[j]-d[j]+t*(3*(x-c[j])+d[j]-a[j])))))
  }
  return points.map(([x,y,z,w],i)=>{
   const a=points[max(0,i-1)],b=points[min(steps,i+1)],dx=b[0]-a[0],dy=b[1]-a[1];
   const scale=max(0,w)/max(.001,hypot(dx,dy));
   return [x,y,z,-dy*scale,dx*scale,i/steps]
  })
 }
 const crests=[
  // A long surging wall followed by a curling lip of spray.
  [[.145,.19,-.63,0],[.75,.17,-.58,.051],[1.286,.259,-.337,.139],
   [1.614,.467,-.058,.192],[1.776,.863,.247,.154],[1.64,1.201,.382,.105],
   [1.324,1.204,.293,.069],[1.236,1.025,.181,.037],[1.393,.952,.027,0]],
  // A rising, jointed bamboo stem and its short return stroke.
  [[.224,.23,.51,0],[.555,.322,.333,.061],[.852,.47,.159,.119],
   [1.08,.851,-.174,.077],[1.244,1.271,-.281,.104],[1.402,1.594,-.254,.062],
   [1.763,1.935,.032,0]]
 ].map(points=>[cut(points,14),cut(points,32)]);
 // Two facets sharing a crease. Actual 3-D pitch and roll make the sides
 // alternate in brightness as spray or gilt leaves turn in flight.
 function leaf(p,yaw,theta,tilt,length,width,c,amount){
  if(amount<.01)return;
  const dx=cos(theta),dy=sin(theta),w=width*cos(tilt),z=width*sin(tilt);
  const a=localPt(p,yaw,-dx*length,-dy*length,-z*.36),b=localPt(p,yaw,dx*length,dy*length,z*.47);
  const l=localPt(p,yaw,-dy*w,dx*w,z),r=localPt(p,yaw,dy*w*.71,-dx*w*.71,-z*.63);
  vx(a,c,.44*amount);vx(l,c,.91*amount);vx(b,c,amount);
  vx(b,c,amount);vx(r,c,.38*amount);vx(a,c,.44*amount)
 }
 function stance(m,u,low,strength){
  const ink=m.school===1,col=ink?jadeLight:water,tip=ink?ivory:foam;
  const path=crests[+ink][+!low],o=between(m.center,P.pos,.74-.36*u);
  // Alternate schools unwind in opposite directions about the upright axis.
  const yaw=m.yaw+(ink?-1:1)*(.238-.57*u);
  const sweep=1-(1-clamp((u+.03)/.496))**2,tail=smooth((u-.26)/.75);
  const gain=strength*(1-smooth((u-.374)/.61));
  const radius=.83+.323*smooth(u/.7);
  for(const side of [-1,1]){
   let inner=null,outer=null,edge=null,old=0;
   const h=(side>0?1:.874)*(.756+.365*smooth(u/.54));
   const at=(x,y,z)=>localPt(o,yaw,side*x*radius,y*h,z+side*.13);
   for(let i=0;i<path.length;i++){
    const [x,y,z,dx,dy,t]=path[i];
    const k=gain*smooth((t-tail+.065)*8)*smooth((sweep-t+.06)*11);
    if(k+old<.01){inner=null;old=0;continue}
    const a=at(x+dx*1.28,y+dy*1.28,z),b=at(x,y,z);
    const d=low?null:at(x-dx*.34,y-dy*.34,z-.015);
    if(inner){
     ribbon(inner,outer,b,a,col,old*1.19,k*1.19);
     if(!low&&i%9!==4)ribbon(outer,edge,d,b,tip,old*.68,k*.68)
    }
    inner=a;outer=b;edge=d;old=k
   }
   if(ink){
    for(let i=0;i<(low?3:7);i++){
     const v=clamp((u-.022-i*.034)*4.57),a=(i%2?.41:2.71)+.283*sin(2.41*i+u*4.1);
     const stem=.694+i*.137,z=i%2?-.338:-.085;
     const reach=.33*smooth(v),x=1.004+i*.069+reach*cos(a),y=stem+reach*sin(a);
     leaf(at(x,y,z),yaw,side>0?a:PI-a,.53*sin(i+.64*u),.343*sqrt(v),.094*v,i%3?jadeLight:ivory,gain*1.13*v)
    }
   }else for(let i=0;i<(low?3:8);i++){
    const v=clamp((u-.078-i*.018)*1.51);
    const x=1.575+.19*sin(i*2.61)+v*(.606+.641*cos(i*4.139));
    const y=.528+v*(2.75+.779*cos(5.12*i))-2.64*v*v;
    leaf(at(x,y,.242+.17*sin(i*1.742)-v*.217),yaw,side*(1.43-v*1.7+sin(i)*.52),v*3.4+i*.2,
     .123-.086*v,.049-.021*v,i%2?water:foam,gain*sin(PI*v))
   }
  }
 }
 // Eclipse cleaves down. Let the water divide at the confirmed point of
 // contact, leaving the vertical blade path and the target's face clear.
 function splitWave(m,u,low,strength){
  const lead=1-(1-clamp(u/.55))**2,tail=smooth((u-.228)/.598);
  const span=lead-tail,amp=strength*(1-smooth((u-.375)/.423));
  if(span<.04||amp<.01)return;
  const steps=low?5:10;
  for(const side of [-1,1]){
   let bottom=null,top=null,lip=null,old=0;
   for(let i=0;i<=steps;i++){
    const k=i/steps,v=tail+k*span;
    const taper=sin(PI*k)**.74,gain=taper*amp;
    const x=side*(.326+v*(1.68+side*.17));
    const y=-.259+v*(1.61*v-1.082+.193*side)-u*.518;
    const p=localPt(m.center,m.yaw,x,y,-.63+.73*v-.332*side*sin(PI*v));
    const a=plus(p,[0,-.183*taper*span,0]);
    const b=low?null:plus(p,[0,.046*taper,0]);
    if(i){
     ribbon(bottom,top,p,a,water,old*1.37,gain*1.37);
     if(!low&&i!==4)ribbon(top,lip,b,p,foam,old,gain)
    }
    bottom=a;top=p;lip=b;old=gain
   }
  }
 }
 function scatter(m,u,low,strength){
  const parry=m.name==='parry',amp=(parry?.91:1.11)*strength*(1-smooth((u-.34)/.64));
  if(!parry&&!m.school)splitWave(m,u,low,strength);
  const n=low?6:parry?12:16;
  for(let i=0;i<n;i++){
   const side=i%2?1:-1,k=sin(i*17.732),f=cos(i*4.1);
   const t=clamp((u-.042-i%4*.029)*1.159);
   if(t<=0)continue;
   const v=1-(1-t)**2;
   const spread=(.92+.5*k+.51*f*f)*(parry?1.064:1.48);
   const x=side*(.331+spread*v),y=(parry?.23:-.1)+(1.18+f*1.23)*t-1.76*t*t;
   const p=localPt(m.center,m.yaw,x,y,v*(.257+.965*sin(7.98*i)));
   if(p[1]<P.pos[1]+.021)continue;
   const col=parry?(i%3?gold:ivory):m.school?(i%2?red:jadeLight):(i%3?foam:gold);
   const angle=side*(f-t*1.84),size=.755+.324*k;
   leaf(p,m.yaw,angle,t*4.38+i*1.344,.246*size*(1-.43*t),.068*size,col,amp*smooth(t*4));
   if(!low&&i%3===0){
    const v=localPt(p,m.yaw,-.293*side*(1-t),-.18*f,.062);
    const a=plus(p,[0,.041*size,0]);
    ribbon(v,v,a,p,col,.16*amp,.64*amp)
   }
  }
 }
 // The two halves of the broken seal close as the actual stagger window
 // runs out. Neither gameplay time nor the enemy's posture is written here.
 function seal(m,low,strength){
  const a=m.actor;
  if(a!==B||closing||P.act==='strike'&&P.type==='riposte')return;
  const u=clamp(a.t/a.dur);
  const reach=1-smooth(u),pop=1-pow(1-clamp(a.t/.27),3);
  // Boss rigs use model units instead of human scales. Frame the lowered
  // head in front of the carapace or folded wings without disabling depth.
  const large=beast(a)&&!a.minion,wide=shoulders[a.skin];
  const r=(wide||(large?1.263:clamp(a.size*.74,.79,1.36)))+.26*pop*reach+.088;
  const scaleY=min(1,1.523/r);
  const gain=strength*smooth((a.t+.012)/.156)*(1-smooth((u-.85)/.15));
  if(gain<.01)return;
  const yaw=large?m.yaw:face(P,a);
  const root=large?between(a.pos,a.heart,wide?.18:.56):a.pos;
  const o=localPt(root,yaw,0,wide?1.276:large?.684:.86*clamp(a.size,.9,1.75),wide?-1.176:large?-.548:-.267);
  if(large&&dot(sub(o,camera.p),camF)<2.4)return;
  const count=low?8:15,arc=.35+.64*reach;
  for(let side of [-1,1]){
   let p=null,q=null,old=0;
   for(let i=0;i<=count;i++){
    const k=i/count,angle=(2*k-1)*arc,fade=sin(PI*k)**.51;
    const x=side*cos(angle),y=sin(angle)*scaleY,depth=.197*y-.266*fade;
    const w=.082*fade+.017;
    const h=localPt(o,yaw,(r-w)*x,(r-w)*y,depth);
    const b=localPt(o,yaw,r*x,r*y,depth);
    if(i)ribbon(p,q,b,h,gold,old*gain*1.316,fade*gain*1.316);
    p=h;q=b;old=fade;
   }
   const gem=localPt(o,yaw,side*(r+.086),0,-.261);
   leaf(gem,yaw,PI*.5,.26,.196,.111,ivory,1.17*gain);
   if(!low){
    glow(gem,.311,gold,.47*gain);
    for(const s of [-1,1]){
     const tip=localPt(o,yaw,side*r*cos(arc),s*r*sin(arc)*scaleY,s*.124);
     leaf(tip,yaw,-side*s*arc,.26,.119,.052,gold,gain)
    }
   }
  }
 }
 function draw(){
  if(!marks.length||owner!==P||rain||P.contact||P.hp<=0||restrained())return;
  // Reserve complete triangles and yield to all combat warnings, even when
  // the dangerous attack is coming from a target other than the locked one.
  const low=quality===0;
  if(fxcount+(low?600:1900)*10>fxdata.length)return;
  for(const a of actorList){
   if(a!==P&&a.hp>0&&a.act==='strike'&&!a.done&&(a.unblock||a.wind-a.t<=parryWindow()+1e-7))return
  }
  if(sigils.some(s=>rangeXZ(s.p,P.pos)<s.r+1.5))return;
  for(const m of marks){
   if(!alive(m))continue;
   const near=dot(sub(m.center,camera.p),camF);
   if(near<2.2)continue;
   const strength=smooth((near-2.2)/1.43);
   if(m.name==='break'){seal(m,low,strength);continue}
   const u=clamp((elapsed-m.at)/life[m.name]);
   if(m.name==='stance')stance(m,u,low,strength);
   else scatter(m,u,low,strength)
  }
 }
 return {flourishCue:cue,flourishTick:tick,flourishDraw:draw}
})();
