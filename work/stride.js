function bendJoint(a,b,pole,upper,lower){
 let axis=sub(b,a),l=clamp(hypot(...axis),abs(upper-lower)+.001,upper+lower-.001);
 let v=norm(axis),n=norm(sub(pole,mul(v,dot(v,pole))));
 let along=(upper*upper-lower*lower+l*l)/(2*l);
 return plus(plus(a,mul(v,along)),mul(n,sqrt(max(0,upper*upper-along*along))))
}
// Data is resampled from CMU 09_01. Phase 0 is right forefoot contact.
// A locked boot rotates around the ball of the foot. Flight uses the measured
// recovery arc, scaled to this character's proportions and speed.
function sampleRun(t){
 const data=measuredRun,n=data.length,at=(t+1)%1*n,i=Math.floor(at),u=at-i;
 let a=data[(i+n-1)%n],b=data[i%n],c=data[(i+1)%n],d=data[(i+2)%n];
 return b.map((v,j)=>v+.5*u*(c[j]-a[j]+u*(2*a[j]-5*v+4*c[j]-d[j]+u*(3*(v-c[j])+d[j]-a[j]))))
}
function heroStride(dt){
 let a=P;if(!a)return;
 // Only the displacement resolved by terrain collision drives the stride.
 let travel=a.travel||[0,0,0];a.travel=null;
 let speed=a.act==='idle'?min(a.windRush?12.3:8.68,hypot(travel[0],travel[2])/max(.00001,dt)):0;
 if(a.gait===undefined)Object.assign(a,{gait:.914,drive:0,sprint:0,dirX:0,dirF:1,bank:0,
   stride:4.121,lengthY:0,feet:{},carry:roaming()?1:0,stopped:1});
 let moving=speed>.26;
 // Heading inertia is purely visual. The input direction and hit tests don't wait for a turn.
 let last=a.gaitYaw??a.yaw;
 a.gaitYaw=roaming()&&a.act==='idle'&&a.drive>.02&&dt>0?
   last+clamp(turn(last,a.yaw),-dt*13.34,dt*13.34):a.yaw;
 if(moving){
  let vel=xf(ry(-a.gaitYaw),...travel),len=hypot(vel[0],vel[2])||1;
  let x=vel[0]/len,z=-vel[2]/len;
  let turnIn=clamp(atan2(-x,z),-.8,.8);
  if(a.stopped>.139){a.gait=Math.floor(a.gait)+.922;a.feet={}}
  let k=a.drive<.071?1:1-exp(-dt*23);
  a.dirX=mix(a.dirX,x,k);a.dirF=mix(a.dirF,z,k);
  a.bank=mix(a.bank,roaming()?turnIn:-x*.21,1-exp(-dt*10));
  let hz=clamp(1.07+.1165*speed,1.03,a.windRush?2.66:2.1);
  a.stride=speed/hz;a.lengthY=clamp(travel[1]/len,-.31,.31);
  a.gait+=len/a.stride;a.stopped=0
 }else{
  a.bank*=exp(-dt*11);
  a.stopped+=dt;
  if(a.drive>.01&&a.act==='idle')a.gait+=dt*.81*a.drive;
  a.feet={}
 }
 let target=moving?min(1,.21+.35*speed):0;
 a.drive=mix(a.drive,target,1-exp(-dt*(moving?20:16)));
 a.sprint=mix(a.sprint,smooth((speed-4.7)/3.83),1-exp(-dt*12));
 a.carry=mix(a.carry,roaming()?1:0,1-exp(-dt*7.9));
 // No old position or contact anchor may be carried across an evasive or attack animation.
 if(a.act!=='idle'){a.drive=0;a.sprint=0;a.feet={}}
 if(a.drive<.001)a.drive=0
}
function legFrame(a,b,yaw){
 // Project the lateral axis onto the plane normal to the limb. The shin can
 // pass through horizontal without a 180 degree flip of the knee guard.
 let y=norm(sub(a,b)),z=norm(cross([cos(yaw),0,-sin(yaw)],y)),x=cross(y,z);
 return [...x,0,...y,0,...z,0,...a,1]
}
const bootFloor=p=>.077*max(0,cos(p))+.047*max(0,-cos(p))+max(.086*sin(p),-.196*sin(p));
function strideTarget(a,i,g,weight,dash){
 let k=i===1?'R':'L',phase=a.gait+(i===1?0:.5),f=phase%1;
 let dx=a.dirX,dz=a.dirF,lateral=abs(dx),forward=clamp(dz);
 let length=a.stride,span=mix(.769+.052*dash,.459,smooth(lateral));
 if(dz<0)span=mix(span,.608,-dz);
 let contact=clamp(span/max(.1,length),.168,.353);
 let zLand=-(.237+.016*dash)*(1-.19*lateral),back=clamp(-dz);
 if(back>0)zLand=mix(zLand,-.325,back);
 // Shift toe-off for higher velocities while keeping the full captured swing.
 let pc=f<contact?f*.302/contact:.302+(f-contact)*.698/(1-contact);
 let row=sampleRun(pc);
 let pitch=(row[3]+.38)*(.666+.256*forward);
 let u=f/contact,stand=f<contact,df=max(0,f-contact);
 if(stand)pitch=-(.815+.104*dash)*forward*pow(u,2.41)+back*.226*pow(u,2.12);
 else{
  pitch=clamp(pitch,-1.54,.149);
  let extend=df/(1+18*df)/contact;
  pitch=mix(-(.815+.104*dash)*forward*(1+2.41*extend)+back*.226*(1+2.12*extend),pitch,smooth(df/.135));
  pitch*=1-smooth((f-.908)/.092)
 }
 let lift=max(0,row[2]-bootFloor(pitch));
 // Retain the heel recovery and swing-through, without dropping the tip below ground.
 lift=(lift*(.53+.58*forward+.294*dash)+.041*dash)*smooth(df/.109)*(1-smooth((f-.833)/.167));
 if(!stand)lift+=forward*.026*(1-exp(-df*81))*(1-smooth(df/.13));
 let fore=row[1]*(1+.203*dash);
 let yaw=-i*(.068+.114*lateral)-.233*dx,anchorZ=-.196;
 let soleZ=-.077*sin(pitch)+anchorZ*cos(pitch);
 let pivot=anchorZ-soleZ;
 let start=zLand+length*(min(f,contact)+df*exp(-9.57*df));
 let push=start+forward*pivot;
 let rise=mix(push,fore,smooth((f-contact)/.121));
 let arrival=zLand+length*(f-1);
 let reach=mix(rise,arrival,smooth((f-.838)/.162));
 let width=.08+.039*(1-forward)+.092*lateral;
 let out=width+.54*row[11]*smooth((f-contact)/.12)*(1-smooth((f-.8)/.2));
 let strideX=-dx*reach, strideZ=dz*reach;
 if(lateral>.3){
  let other=clamp(i*strideX,-out+.044,.377);
  strideX=mix(strideX,other*i,smooth((lateral-.3)/.67))
 }
 let x=i*out+strideX,z=strideZ-.109*i*lateral;
 let y=bootFloor(pitch)+lift-reach*a.lengthY;
 if(stand&&weight>.045&&a.stopped===0){
  let prior=a.feet[k],id=Math.floor(phase);
  let target=localPt(a.pos,a.gaitYaw,x,0,-z);
  let ball=localPt(target,a.gaitYaw+yaw,0,0,-soleZ);
  if(!prior||prior.id!==id){
   prior=a.feet[k]={id,p:ball};
   if(weight>.165){
    let event=[ball[0],a.pos[1]-reach*a.lengthY,ball[2]];
    sfx('step');wave(event,ice,.222+.076*dash,.221)
   }
  }
  let pinned=localPt(prior.p,a.gaitYaw+yaw,0,0,soleZ);
  let lock=xf(ry(-a.gaitYaw),...sub(pinned,a.pos)),error=hypot(lock[0]-x,lock[2]-z);
  let w=(1-smooth((error-.059)/.17))*smooth((weight-.28)/.52);
  prior.error=[(lock[0]-x)*w,(lock[2]-z)*w];x+=prior.error[0];z+=prior.error[1]
 }else if(a.feet[k]?.error&&df<.112&&a.stopped===0){
  let residual=1-smooth(df/.112);
  x+=a.feet[k].error[0]*residual;z+=a.feet[k].error[1]*residual
 }else delete a.feet[k];
 let tilt=pitch*weight;
 return {k,i,stand,df,f,yaw:mix(-i*(.162+.111*g),yaw,weight),pitch:tilt,
   pt:[mix(i*(.188+.067*g),x,weight),max(bootFloor(tilt)-reach*a.lengthY*weight,mix(.079,y,weight)),-i*(.151+.176*g)*(1-weight)+z*weight]}
}
function heroStand(a){
 const guard=a.act==='guard',heal=a.act==='heal',t=a.t,u=clamp(t/a.dur);
 if(a.gait===undefined)heroStride(0);
 let g=guard?(1-smooth((t-a.guardTime)/max(.001,a.dur-a.guardTime))):0;
 let sip=heal?smooth(u/.37)*(1-smooth((u-.65)/.35)):0;
 let osc=sin(elapsed*2.173),w=a.drive,dash=a.sprint,open=a.carry*(1-g)*(1-sip);
 let phase=a.gait,R=sampleRun(phase),L=sampleRun(phase+.5);
 let steer=clamp(a.bank,-.64,.64);
 let twist=mix(.264+.039*osc-.214*open,R[6]*(.685+.22*dash)-.082*open,w)-.198*g+.21*sip;
 let lean=mix(-.095+.013*osc,(R[8]+.041-.092*dash)*a.dirF-.084*abs(a.dirX)-.067*max(0,-a.dirF),w)-.115*g+.089*sip;
 let bank=.014-.171*steer+w*(R[7]*.862-.064*a.dirX);
 let centreX=.021*cos(TAU*(phase-.081))*w;
 let hipY=mix(.847+.008*osc,.817+(R[0]-.854)*(1.08+.185*dash)-.044*abs(a.dirX)-.032*max(0,-a.dirF),w)-.117*g-.067*sip;
 let pelvis=chain(ry(.068*(1-w)+w*(.062*cos(phase*TAU)+.335*R[9])),rz(w*.63*R[10]));
 let feet=[strideTarget(a,-1,g,w,dash),strideTarget(a,1,g,w,dash)];
 // Resolve the stance height first. Knees bend into compression and a fully
 // extended leg cannot pull a planted ankle away from the floor.
 for(let b of feet){
  b.offset=xf(pelvis,b.i*.111,0,0);
  
  let maxY=b.pt[1]-b.offset[1]+sqrt(max(.084,.801**2-(b.pt[0]-centreX-b.offset[0])**2-(b.pt[2]-b.offset[2])**2));
  let margin=maxY-hipY;
  let pressure=b.stand?1:max(1-smooth(b.df/.048),smooth((b.f-.974)/.026));
  hipY-=pressure*.5*(sqrt(margin*margin+.000064)-margin)
 }
 let M=a.mats={},base=chain(move(...a.pos),ry(a.act==='idle'&&w>0?a.gaitYaw:a.yaw));
 let hip=[centreX,hipY,0];
 M.body=chain(move(...hip),ry(twist),rx(lean),rz(bank),move(0,.08,0));
 const point=(k,parent)=>xf(M[parent],...meshes['hero_'+k].p);
 M.head=chain(move(...point('head','body')),ry(twist*.149+steer*.349),rz(bank*.227),rx(-.091+.211*sip+.158*lean+.016*osc));
 // In the living title portrait the gaze follows the moving lights above the harbour.
 if(a.portrait&&document.body.dataset.motion!=='low'&&!systemMotion.matches){
  const look=smooth((sin(menuTime*.54)+.41)*.71);
  M.head=chain(M.head,ry(.126*look-.037),rx(-.074*look),rz(.009*sin(menuTime*.772)))
 }
 M.cape=chain(move(...point('cape','body')),ry(twist*.25-.193*open-.079*w+.19*steer+.146*a.dirX*w),
   rx(-.087-.274*w-.28*dash+.11*R[6]*w-.161*g-.041*osc),rz(-.13*steer-.025*open+.046*w*L[6]));
 for(let b of feet){
  let {k,i,pt:foot}=b,origin=plus(hip,b.offset),v=sub(foot,origin);
  if(hypot(...v)>.786)foot=plus(origin,mul(norm(v),.786+.016*(1-exp(-62.5*(hypot(...v)-.786)))));
  let knee=bendJoint(origin,foot,[i*(.098+.089*g)-.235*w*a.dirX,0,-1],.408,.395);
  M['thigh'+k]=legFrame(origin,knee,b.yaw*.65);
  M['shin'+k]=legFrame(knee,foot,b.yaw);
  M['foot'+k]=chain(move(...foot),ry(b.yaw),rx(b.pitch))
 }
 // Keep the measured shoulder/elbow opposition in the free arm. The sword arm
 // has a shorter follow-through so the wrist can absorb the step.
 function setArm(k,upper,lower,abduct,yaw){
  let shoulder=point('arm'+k,'body');
  M['arm'+k]=chain(move(...shoulder),ry(yaw),rz(abduct),rx(upper));
  M['fore'+k]=chain(move(...point('fore'+k,'arm'+k)),ry(k==='L'?-.16:.044),rz(k==='L'?.06:-.064),rx(lower))
 }
 let pump=clamp((L[4]+.409)*2.5,-1,1),drive=R[4]+.4;
 let lUpper=mix(-.223+.041*osc,L[4]*1.021+.263+.081*pump,w);
 let lLower=mix(.354,L[5]-.217+.141*dash,w);
 setArm('L',lUpper,lLower,-.197-.046*osc-.061*w,-.12);
 let rUpper=mix(.475-.768*open+.026*osc,mix(.338+.255*drive,-.649+.566*drive,open),w);
 let rLower=mix(1.063-.868*open,mix(1.242+.112*drive,.271+.452*drive,open),w);
 setArm('R',rUpper,rLower,.199+.118*open+.024*osc,.094);
 function reachHand(k,goal){
  let i=k==='R'?1:-1,shoulder=point('arm'+k,'body'),v=sub(goal,shoulder);
  if(hypot(...v)>.604)goal=plus(shoulder,mul(norm(v),.604));
  let elbow=bendJoint(shoulder,goal,[i*.701,-.787,.86],.314,.293);
  M['arm'+k]=legFrame(shoulder,elbow,.024);M['fore'+k]=legFrame(elbow,goal,.071);
  return goal
 }
 let handle=xf(M.foreR,0,-.293,0);
 if(open<.999||g>0){
  let ready=[.192+.034*drive*w,.873+.016*osc+.024*w+.08*drive*w,-.471-.043*w-.057*drive*w];
  if(g>0)ready=between(ready,[.143,1.117,-.59],g);
  handle=reachHand('R',between(ready,handle,open))
 }
 if(g>0||sip>0){
  let free=xf(M.foreL,0,-.293,0);
  free=between(free,[-.174,1.453,-.278],sip);
  reachHand('L',between(free,[handle[0]-.09,handle[1]-.111,handle[2]+.041],g))
 }
 let by=mix(1.537+.043*osc-.151*drive*w,-1.941-.638*w+.108*drive*w,open);
 let bp=mix(-.361-.037*osc+.033*drive*w,-.395+.091*w+.13*drive*w+.016*osc,open);
 let br=mix(.12,.347+.158*w,open);
 by=mix(by,1.183,g);bp=mix(bp,.773,g);br=mix(br,1.323,g);
 M.blade=chain(move(...handle),ry(by),rx(bp),rz(br));
 for(let k in M)M[k]=mat(base,M[k]);
 a.tip=xf(M.blade,0,0,-1.61);a.base=xf(M.blade,0,0,-.201);a.heart=xf(M.body,0,.301,-.239);
 a.curve=[hipY-.873,twist,lean,bank,rUpper,.246,rLower-rUpper,by,bp,br,.239-.299*R[1]*w,lUpper,0]
}

// Blend the previous local joint transforms, then re-orthogonalise the axes.
// Root motion, damage timing, invulnerability and collision never wait for the blend.
function animateActor(a,record=true){
 if(a!==P){pose(a,record);return}
 const tag=a.act+(a.type||'');
 const now=elapsed;
 if(tag!==a.lastMotion){
  if(a.previousPose&&a.act!=='guard'&&a.act!=='roll'&&a.act!=='rain'&&a.act!=='dead'){
   a.mixSource=a.previousPose;a.mixTime=now;a.mixLength=a.act==='strike'?.063:.114
  }else a.mixSource=null;
  a.lastMotion=tag
 }
 pose(a,record);
 let origin=chain(ry(-a.yaw),move(...mul(a.pos,-1)));
 let source=a.mixSource,t=source?smooth((now-a.mixTime)/a.mixLength):1;
 if(t>=1)a.mixSource=null;
 let world=chain(move(...a.pos),ry(a.yaw)),local={};
 for(let k in a.mats){
  let v=local[k]=mat(origin,a.mats[k]);
  if(t>=1||!source[k])continue;
  let q=source[k],w=Array.from(v,(x,j)=>mix(q[j],x,t));
  let y=norm(w.slice(4,7)),z=norm(cross(w.slice(0,3),y)),x=cross(y,z);
  if(hypot(...z)<.92)continue;
  v=local[k]=[...x,0,...y,0,...z,0,w[12],w[13],w[14],1];
  a.mats[k]=mat(world,v)
 }
 if(t<1){
  let hand=xf(a.mats.foreR,0,-.293,0);
  for(let i=0;i<3;i++)a.mats.blade[12+i]=hand[i];
  a.tip=xf(a.mats.blade,0,0,-1.61);a.base=xf(a.mats.blade,0,0,-.201)
 }
 a.previousPose=local
}

