// Street life in the ports. Stages are in island coordinates, all working
// distances and articulated joints are in the local space of Citizens.blend.
const HarborLife=(()=>{
 const streets=new Map();
 const stands={
  // x, z, half width, half depth and the rounded margin, in metres.
  kitchen:[0,-.56,1.33,.36,.313],lights:[0,-.58,1.33,.34,.31],
  letters:[0,-.61,1.074,.33,.336],fishing:[0,-.69,1.53,.36,.29],
  washing:[1.001,-.45,1.735,.125,.313],pears:[0,-.58,1.177,.37,.318],
  perched:[0,0,.33,.24,.286]
 };
 function place(i,job,cloth,face,x,z,degrees,offset,size=1,orbit=0){
  const yaw=degrees*PI/180,p=plus(centre(i),[x,0,z]);
  const T=chain(move(...p),ry(yaw),scale(size));
  const stand=stands[job==='weigh'?'pears':job];
  const near=stand?2.06:orbit?orbit+.91:1.08;
  const focus=stand?xf(T,stand[0],1.35,stand[1]):xf(T,0,.972,0);
  const bounds=[...focus,near,1.9,near];
  const apron=job==='washing'?[-.211,-.26,0,0,.58]:[0,0,0,0,.61];
  const blocks=orbit?[]:job==='perched'?[stand]:stand?[stand,apron]:[[0,0,0,0,max(.605,.464/size)]];
  const slot={i,job,cloth,face,p,T,offset,size,orbit,yaw,focus,bounds,blocks};
  if(!streets.has(i))streets.set(i,[]);
  streets.get(i).push(slot);
  return slot
 }
 // At the cape the pear seller and an old woman leave a clear view of the red gate.
 place(0,'pears','bamboo','rice',-7.65,-4.18,-123,.7);
 place(0,'cradle','plum','grey',6.3,-3.86,128,3.9,.976);
 place(1,'kitchen','river','cook',8.7,-11.56,147,2);
 place(1,'sip','cloud','veil',9.07,-9.094,11,1.9,.98);
 place(1,'perched','','',-9.84,5.6,-118,.81);
 place(1,'lantern','coral','bird',-7.662,8.6,0,.231,.731,1.62);
 place(1,'read','bamboo','rice',-11.59,7.132,-66,1.64);
 // In the gatekeeper's story the brass weight has not yet fallen.
 place(10,'weigh','cloud','rice',-8.662,-10.84,-135,1.29);
 place(16,'kitchen','bamboo','cook',-12.793,-10.514,-139,1.224,1.048);
 place(16,'sip','cinnabar','veil',-13.339,-8.619,-17,4.6,1.008);
 place(16,'lights','plum','flower',7.575,-10.541,141,3.602,1.069);
 place(16,'pears','river','rice',-9.87,8.71,-42,2.16);
 place(16,'cradle','cloud','grey',-7.93,6.762,104,4.07,.984);
 place(16,'wheel','sun','bun',9.87,8.04,0,1.174,.712,1.918);
 place(16,'perched','','',12.09,5.06,24,.773);
 place(18,'fishing','river','straw',7.14,-4.12,94,3.884,1.013);
 place(18,'perched','','',5.941,-6.307,176,2.01,1.13);
 place(18,'washing','cloud','veil',-12.993,-2.966,-101,1.064);
 place(18,'read','bamboo','boy',-4.046,10.347,-46,4.82);
 place(18,'wheel','coral','bun',1.12,9.29,0,2.1,.754,1.47);
 place(23,'letters','cloud','scholar',7.629,-10.46,149,4.611,1.034);
 place(23,'read','cinnabar','flower',8.086,-8.312,87,3.14);
 place(23,'fishing','bamboo','straw',-12.536,-10.448,-136,.917);
 place(23,'washing','plum','veil',-12.223,5.416,-74,6.317);
 place(23,'lights','river','rice',11.652,8.984,58,2.21);
 place(23,'lantern','sun','bird',-7.994,13.676,0,3.064,.728,1.759);
 place(23,'cradle','bamboo','grey',7.383,12.691,29,3.94);
 place(25,'sip','cloud','veil',-8.131,-9.05,-142,2.41);
 place(25,'read','plum','scholar',-9.792,-8.082,-57,5.37);
 place(25,'perched','','',-10.109,-5.863,-73,1);
 // Whale Street. Laundry and the letter office flank the approach. Two
 // children go round the same circle, following one another's lights.
 place(31,'letters','river','scholar',7.552,-6.221,113,3.772);
 place(31,'read','cloud','rice',8.192,-3.917,54,.77,.985);
 place(31,'washing','bamboo','veil',-11.291,-7.604,-114,3.843);
 place(31,'cradle','cinnabar','grey',-10.241,-2.935,-62,1.75,.967);
 place(31,'lights','plum','flower',9.355,8.376,49,5.377);
 place(31,'sip','river','straw',-10.306,6.063,-62,1.946);
 place(31,'wheel','sun','bun',-6.764,10.28,0,1.746,.724,1.948);
 place(31,'lantern','coral','bird',-6.764,10.28,0,1.746+PI/.828,.711,1.948);
 place(31,'perched','','',8.013,10.43,35,4.11);
 // Underwater. The classroom is only staffed after the encounter has ended.
 place(32,'kitchen','reef','diver',6.412,-7.297,131,2.37);
 place(32,'sip','river','shell',7.048,-5.147,33,3.46);
 place(33,'letters','reef','diver',9.764,-11.904,154,1.611);
 place(33,'read','sun','shell',9.78,-8.452,4,2.472,.756);
 place(33,'read','coral','shell',8.675,-9.631,-35,1.303,.698);
 place(35,'letters','bamboo','diver',-9.539,4.178,-56,3.464);
 place(35,'read','reef','shell',-7.634,5.608,37,1.738);
 place(39,'read','bamboo','diver',-1.311,11.094,-5,3.274);

 function active(){
  if(!roaming()||reel||courier||rain||mode==='panorama'||mode==='photo'&&!lens.people)return;
  if(zone!==33||held(33))return streets.get(zone)
 }

 // Resolve only the current player's last step. Rounded corners let a diagonal
 // approach slide along a worktop. No obstacle is on a bridge or in a fight.
 function clear(pt){
  const slots=active();
  if(!slots||mode!=='play')return;
  for(const a of slots){
   if(!a.blocks.length||abs(pt[0]-a.p[0])>3.7||abs(pt[2]-a.p[2])>3.7)continue;
   const c=cos(a.yaw),s=sin(a.yaw),dx=(pt[0]-a.p[0])/a.size,dz=(pt[2]-a.p[2])/a.size;
   let x=dx*c-dz*s,z=dx*s+dz*c,changed=false;
   for(const [u,v,w,h,r] of a.blocks){
    let vx=x-clamp(x,u-w,u+w),vz=z-clamp(z,v-h,v+h);
    const d2=vx*vx+vz*vz;
    if(d2>=r*r)continue;
    if(d2<1e-10)z=v+(z<v?-1:1)*(h+r);
    else{
     const f=r/sqrt(d2)-1;
     x+=f*vx;z+=f*vz
    }
    changed=true
   }
   if(changed){pt[0]=a.p[0]+(x*c+z*s)*a.size;pt[2]=a.p[2]+(z*c-x*s)*a.size}
  }
 }
 function span(x,y,z){return [x,0,0,0,0,y,0,0,0,0,z,0,0,0,0,1]}
 // Construct an orthonormal work frame along local -Y. The sleeves meet
 // the target even when the wrist crosses the body. The pole keeps the
 // elbow outside the coat, and the knee in front of the supporting foot.
 function link(p,q,length){
  const y=norm(sub(p,q)),x=norm(cross(y,abs(y[2])<.94?[0,0,1]:[1,0,0])),z=cross(x,y);
  return [...x,0,...mul(sub(p,q),1/length),0,...z,0,...p,1]
 }
 function bend(p,q,pole,u,v){
  const dir=norm(sub(q,p)),d=max(.001,hypot(...sub(q,p)));
  const along=clamp(.5*(d+(u*u-v*v)/d),0,d);
  const normal=norm(sub(pole,mul(dir,dot(pole,dir))));
  return plus(plus(p,mul(dir,along)),mul(normal,sqrt(max(0,u*u-along*along))))
 }
 const pulse=(v,a,b,c,d)=>smooth((v-a)/(b-a))*(1-smooth((v-c)/(d-c)));

 function pose(a){
  const {job,cloth,face,orbit,i}=a;
  const frozen=job==='weigh'&&(!held(13)||!quest.endings?.length||quest.endings.at(-1)==='vigil');
  const t=frozen?2.6:elapsed+a.offset;
  const phase=sin(t*2.31),breath=.011*phase;
  const meshesHere=[];
  let T=a.T,lean=-.063+.021*phase,turnHead=.073*sin(1.31*t),slope=-.052,twist=.016*cos(t*1.04),tilt=.011*sin(t*2);
  let left=[.304,.816,-.194],right=[-.304,.816,-.194];
  let run=0,waist=.905+breath;
  const submit=(id,M)=>{meshesHere.push(['civ_'+id,mat(T,M)]);return M};
  const item=(id,...m)=>submit(id,m.length===1?m[0]:chain(...m));
  const peg=(id,p)=>submit(id,move(...p));
  const wrist=(h,m,x,y,z)=>h.splice(0,3,...xf(m,x,y,z));
  function cat(frame,heldCat){
   const scan=sin(t*.751)*.5+.42*pulse(t%6,.62,1.01,1.81,2.22);
   submit('cat',frame);
   item('catHead',frame,move(0,.129,-.166),ry(scan),rx(.076+.127*sin(2.43*t)),rz(.123*cos(1.38*t)));
   let tail=item('catTail',frame,move(0,.024,.186),ry(.732*sin(2.78*t)),rx(heldCat?.97:-.692+.202*sin(t)));
   item('catTip',tail,move(.009,.103,.236),ry(.79*sin(2.78*t-.72)),rx(.339*cos(t*3.13)))
  }
  function steam(p,s=1){
   if(i>=32||lightweight||quality===0&&rangeXZ(a.focus,camera.p)>11)return;
   for(let j=0;j<3;j++){
    let f=(t*.546+j/3)%1;
    item('mist',move(...p),move(.102*cos(t+j)*s,.042+f*.57*s,.087*s*sin(t+j)),ry(sin(t*2+j)*.83),scale(.77*s*sin(f*PI)))
   }
  }
  if(job==='perched'){
   submit('stool',move());
   cat(chain(move(0,.704+.003*phase,0),ry(.337*sin(.51*t))),false);
   return meshesHere
  }
  if(orbit||cloth==='coral'||cloth==='sun'){
   const angle=.828*t;
   // The two children on Whale Street share the same speed and a half-turn
   // gap. Move the outer footpath gently aside for a visitor.
   const x=cos(angle),z=sin(angle);
   const dx=a.p[0]+x*orbit-P.pos[0],dz=a.p[2]+z*orbit-P.pos[2];
   const d=hypot(dx,dz),near=clamp((1.93-d)/1.31);
   // Pick one side for the entire pass so a visitor cannot make the child
   // jump between the inside and the outside of the circle.
   if(!near||!a.dodge)a.dodge=hypot(a.p[0]-P.pos[0],a.p[2]-P.pos[2])<orbit?.693:-.693;
   const radius=orbit+a.dodge*smooth(near);
   const tangent=a.dodge*6*near*(1-near)*(dx*z-dz*x)*orbit/max(1.31*d,.001);
   if(orbit)T=chain(move(a.p[0]+x*radius,a.p[1],a.p[2]+z*radius),ry(PI-angle+atan2(tangent,radius)),scale(a.size));
   if(orbit)a.track=xf(T,0,.947,0);
   run=t*.828*orbit*TAU/(a.size*.962);
   if(orbit){lean=-.164+.041*sin(run*2);tilt=-.124+.029*sin(run);waist=.842+.048*cos(run*2)}
   else waist=.891+breath;
   for(const sign of [-1,1]){
    let beat=run+(sign===1?0:PI),lift=max(0,-sin(beat));
    const hip=[.108*sign,waist-.075,0],heel=[.131*sign,.081+.236*lift,-(orbit?.242:.058)*cos(beat)];
    const knee=bend(hip,heel,[sign*.122,0,-1],.401,.349);
    submit(cloth+'_leg',link(hip,knee,.401));submit(cloth+'_calf',link(knee,heel,.349));
    item(cloth+'_shoe',move(...heel),rx(-.614*lift*lift))
   }
  }
  if(orbit){
   turnHead=.282+.241*sin(t*2.17);slope=.059+.057*sin(t*2.71);
   twist=-.148*cos(run);
   right=[-.237,.852+.088*cos(run),-.06+.305*cos(run)];
   left=[.389,.992+.081*sin(run*2),-.386-.091*cos(run)];
   if(job==='wheel'){
    const pole=item('pole',move(...left),rz(-.262+.134*sin(4*t)),rx(-.122+.148*cos(run)));
    item('wheel',pole,move(0,.637,-.13),rz(9.63*t+1.6*sin(1.91*t)))
   }else{
    left[1]+=.343+.086*sin(t*2.733);
    item('guidingLamp',move(...left),rx(-.301+.317*cos(run-.45)),rz(.263*sin(run)))
   }
  }else if(job==='kitchen'){
   submit('kitchen',move());
   const u=t%6.48;
   const over=pulse(u,2.08,3.276,4.656,5.724);
   const lift=pulse(u,1.67,2.69,5.258,6.146);
   const tip=pulse(u,3.29,3.87,4.051,4.56);
   const brothX=.205+.046*over;
   let b=peg('bowl',[brothX,1.114+.041*over,-.329-.03*over]);
   wrist(left,b,.026,-.073,.009);
   const spoon=item('spoon',move(mix(-.157+.127*sin(3.12*t),.113,over),1.018+.291*lift,mix(-.575+.117*cos(3.12*t),-.391,over)),rz(-.764*tip));
   wrist(right,spoon,-.208,.117,.181);
   if(tip<.781)submit('broth',spoon);
   if(tip>.506){
    const start=xf(spoon,.067,.006,0),end=xf(b,-.066,.045,0);
    submit('pour',link(start,end,1))
   }
   steam([-.157,1.069,-.571]);lean=-.137-.108*(1-lift);turnHead=.186-.392*over;
   slope=-.262-.121*tip;twist=.064-.172*over;
   if(i===16&&quest.vows?.[1]>1)peg(quest.vows[1]===2?'sprouts':'cover',[.992,.898,-.621])
  }else if(job==='sip'){
   const sip=pulse(t%5.68,.916,1.982,3.107,4.181);
   const bowl=item('bowl',move(0,1.091+.326*sip+breath,-.364+.056*sip),rx(-.642*sip));
   wrist(right,bowl,-.122,-.021,0);wrist(left,bowl,.11,-.041,.011);
   lean=-.136+.146*sip;slope=-.171+.258*sip;turnHead*=1-sip;steam(xf(bowl,0,.056,-.01),.58*(1-sip))
  }else if(job==='read'){
   const hold=pulse(t%8.16,1.74,2.779,4.174,5.013);
   let letter=item('paper',move(.024*cos(1.78*t),1.124+.128*hold+breath,-.399-.049*hold),rz(.072*phase),rx(-.279-.095*cos(1.38*t)));
   wrist(left,letter,.126,-.127,0);wrist(right,letter,-.121,.087+.067*cos(t*2.1),0);
   slope=-.301+.116*hold+.043*sin(t*2.79);turnHead+=.26*pulse(t%8.16,5.94,6.374,7.218,7.771)
  }else if(job==='cradle'){
   const purr=.5+.5*sin(t*3.87),raise=pulse(t%6.13,1.16,2.17,3.187,4.344);
   const m=chain(move(.002,1.072+.136*raise+breath,-.329),rz(.073+.091*raise),ry(-1.226),scale(.864));
   cat(m,true);
   wrist(right,m,0,-.126,.077);wrist(left,m,-.072,.208+.037*purr,-.284+.243*purr);
   turnHead=-.179+.109*phase;slope=-.236+.107*raise;tilt=-.055-.058*raise
  }else if(job==='letters'){
   submit('letterBox',move());
   const u=t%6.38,nib=pulse(u,4.594,5.119,5.61,6.23);
   const above=pulse(u,4.321,4.809,4.934,5.289)+pulse(u,5.518,5.822,5.931,6.337);
   const pass=min(5,u/.931),row=pass%1,returning=smooth((row-.702)/.298);
   const column=u<5.38?Math.floor(pass)+returning:0;
   const x=mix(-.147+.01*sin(t*15)+.05*column,-.449,nib);
   const z=mix(-.476-.213*(smooth(row/.703)-returning),-.606,nib);
   const y=.958+.027*nib+.118*above+.073*sin(PI*returning);
   const brush=item('brush',move(x,y,z),rz(.31+.074*sin(t*12)),rx(.269+.124*phase));
   wrist(right,brush,0,.176,0);
   left=[.193,1.019,-.433+.028*phase];
   lean=-.294+.091*nib;slope=-.267;turnHead=-.031+.367*nib;twist=.043+.113*nib
  }else if(job==='lights'){
   submit('lightBooth',move());
   for(let j=0;j<4;j++){
    let x=[-1.48,-.843,.843,1.48][j],l=[.822,.494,.686,.917][j];
    const woodY=abs(x)>1?2.438:2.326;
    const pend=chain(move(x,woodY,.071),rx(.087*sin(1.492*t+j)),rz(.17*sin(1.962*t+.7*j)));
    item('cord',pend,span(1,l,1));
    item(j%2?'seaFish':'goldfish',pend,move(0,-l-.114,0),ry(.286*sin(t*1.368+j)),rz(.102*sin(t+j)),scale(j%2?.856:1.026))
   }
   const examine=pulse(t%5.71,2.46,3.51,4.33,5.51);
   const fish=item('goldfish',move(.074,1.143+.193*examine+breath,-.432),ry(.206*phase+.418*examine),rz(.12*cos(t*1.4)),scale(.789));
   wrist(left,fish,.147,-.086,0);
   const brush=item('brush',fish,move(-.249-.08*examine,.037+.028*sin(10.63*t),.127+.17*examine),rx(1.231),rz(.452));
   wrist(right,brush,0,.193,0);
   slope=-.246+.209*examine;turnHead=.169-.224*examine;tilt=.058+.081*examine
  }else if(job==='fishing'){
   submit('net',move());
   let pull=pulse(t%3.31,.638,1.228,1.886,3.16),weave=sin(6.372*t);
   left=[.173,.929+.054*phase,-.539+.073*pull];
   right=[-.104-.381*pull,.999+.128*pull+.078*weave,-.542+.246*pull+.036*weave];
   item('shuttle',move(...right),rz(-.643+.302*weave),rx(.493*phase));
   submit('cord',link(left,right,1));
   twist=.114+.197*pull;turnHead=.071+.222*pull;slope=.032-.055*phase;lean=-.184+.101*pull
  }else if(job==='washing'){
   submit('washFrame',move());
   const flap=.077*sin(2.131*t)+.064*max(0,sin(t*4.773));
   const quilt=item('quilt',move(0,1.971,-.456),rx(-flap));
   T=mat(T,move(-.211,0,-.26));
   left=plus(xf(quilt,.233,-.643+.17*phase,-.018),[.211,0,.26]);
   right=[.161,1.077+.083*phase,-.244+.091*sin(4.773*t)];
   item('beater',move(...right),rz(-1.221),rx(-.002+.413*sin(4.773*t)));
   twist=-.511;turnHead=-.429;slope=-.11+.124*phase
  }else if(job==='pears'||job==='weigh'){
   submit('fruitStand',move());
   let adjust=pulse(t%5.78,1.53,2.868,3.137,4.317);
   const lever=item('scaleBeam',move(.132,1.321+breath+.048*adjust,-.443),rz(.14-.273*adjust+.097*sin(t*5.52)));
   wrist(right,lever,0,.072,0);
   const weightAt=.21+.181*adjust;
   wrist(left,lever,weightAt,0,.011);
   peg('pan',xf(lever,-.315,0,0));peg('weight',xf(lever,weightAt,0,0));
   turnHead=.206-.532*adjust;slope=-.083+.053*adjust;lean=-.089
  }
  a.root=T;
  if(!orbit&&cloth!=='sun'&&cloth!=='coral')submit(cloth+'_base',move());
  const torso=item(cloth+'_coat',move(0,waist,0),ry(twist),rx(lean),rz(tilt));
  const aware=!frozen&&!orbit&&(job==='read'||job==='sip'||job==='cradle'||job==='lights');
  if(aware){
   const dx=P.pos[0]-a.p[0],dz=P.pos[2]-a.p[2],d=hypot(dx,dz);
   let yaw=turn(a.yaw+twist,atan2(-dx,-dz));
   let weight=smooth((3.44-d)/1.68)*smooth((2.191-abs(yaw))/.809);
   if(job==='sip')weight*=1-pulse(t%5.68,.797,1.967,3.367,4.38);
   turnHead=mix(turnHead,clamp(yaw,-.911,.911),weight);
   slope=mix(slope,-lean+.033,weight)
  }
  item(face,torso,move(0,.47,0),ry(turnHead),rx(slope),rz(.046*phase-tilt*.562),scale(orbit||cloth==='sun'||cloth==='coral'?1.142:1));
  for(const sign of [-1,1]){
   const hand=sign<0?right:left;
   const shoulder=xf(torso,.204*sign,.39,0);
   const elbow=bend(shoulder,hand,[.697*sign,-1,.316],.321,.314);
   submit(cloth+'_arm',link(shoulder,elbow,.321));
   submit(cloth+'_sleeve',link(elbow,hand,.314))
  }
  return meshesHere
 }

 // Shadow, reflection and main passes share a single pose, but use separate
 // frusta. Camera fades cover both the merchant and the tools in their hands.
 const silhouettes=new Set(['civ_kitchen','civ_lightBooth','civ_net','civ_letterBox','civ_fruitStand','civ_washFrame','civ_quilt','civ_goldfish','civ_seaFish','civ_guidingLamp','civ_wheel','civ_cat','civ_catHead']);
 function draw(depth,mir){
  const slots=active();
  if(!slots)return;
  const y=lands[zone][1];
  const vp=depth?lightM:mir>0?VP:mat(VP,[1,0,0,0,0,-1,0,0,0,0,1,0,0,2*y,0,1]);
  const planes=clipPlanes(vp),eye=camera.p;
  const maxDistance=depth?(quality===0?17:26):mir<0?(quality===0?14:24):lightweight?27:quality===0?36:49;
  const detailed=depth||mir<0?5:lightweight?8:mode==='photo'?31:[12,18,25][quality];
  const ray=sub(P.pos,eye);
  ray[1]+=1.146;
  const span2=max(.0001,dot(ray,ray));
  let faded=0;
  for(const a of slots){
   const d=rangeXZ(a.focus,eye);
   if(d>maxDistance||!inFrustum(a.bounds,planes))continue;
   if(!a.parts||a.frame!==elapsed||P.pos[0]!==a.px||P.pos[2]!==a.pz){
    a.parts=pose(a);a.frame=elapsed;a.px=P.pos[0];a.pz=P.pos[2]
   }
   const offset=sub(a.track||a.focus,eye),wide=!!stands[a.job]||a.job==='weigh';
   const front=dot(offset,ray)/span2;
   const cut=hypot(...sub(offset,mul(ray,clamp(front))));
   const width=wide?1.42:.491;
   const distance=hypot(...offset);
   if(distance<width*.71)continue;
   let visibility=1;
   if(!depth){
    visibility=smooth((maxDistance-d)/4.6)*smooth((distance-width*.71)/.594);
    if(mode!=='photo'&&front>0&&front<.994){
     const cover=smooth((width+.254-cut)/.431)*smooth((1-front)*6);
     visibility*=1-cover
    }
    if(visibility<=.004)continue
   }
   if(visibility<.996){flushInstances();f1('fade',1-visibility);faded=1}
   else if(faded){flushInstances();f1('fade',0);faded=0}
   const proxy=(depth||mir<0)&&d>8&&a.cloth;
   if(proxy)scheduleMesh('distant_civ_'+a.cloth+'_figure',a.root,false);
   for(const [id,M] of a.parts)if(!proxy||silhouettes.has(id))scheduleMesh(id,M,d>detailed)
  }
  flushInstances();if(faded)f1('fade',0)
 }
 return {draw,clear,streets,pose}
})();
function drawCitizens(depth,mir){HarborLife.draw(depth,mir)}
function clearCitizens(pt){HarborLife.clear(pt)}

