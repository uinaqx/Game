// The two sovereigns use the same combat clock and parry rules as knights.
const beast=a=>a&&(a.skin==='hart'||a.skin==='wyrm'||a.skin==='abyss'||!!kinOf(a));
const wildOrders={
 hart:['gallop','crown','frozen','prong','crown','gallop','hooves','prong'],
 wyrm:['swoop','fang','cinders','talon','updraft','fang','swoop','cinders']
};
Object.assign(acts,{
 gallop:[1.047,.756,26,3.37,1.04,5.9],crown:[.789,.64,21,3.79,2.36,.81],
 prong:[.69,.681,19,3.5,1.19,1.44],frozen:[1.314,.968,31,3.786,3.2,0],
 hooves:[1.126,.938,32,4.56,3.2,.4],swoop:[1.381,.97,31,4.149,1.38,6.3],
 fang:[.762,.74,23,3.884,1.28,1.154],cinders:[1.459,1.199,27,2.93,3.2,0],
 talon:[.823,.581,23,4.017,1.94,1.51],updraft:[1.276,.921,34,4.972,3.2,.44]
});
function wildThreat(name){
 if(kinOf(B))return kinThreat(name);
 if(B.skin==='abyss')return deepThreat(name);
 let o=B.pos,a=B.yaw;
 if(name==='frozen'||name==='cinders'){
  let fire=name==='cinders';
  speak(fire?'tide':'frost',false);
  for(let i=-1;i<=1;i++)for(let j=0;j<3;j++){
   let u=a+i*(fire?.534:.719),r=3.938+j*2.529;
   let mark=[o[0]-r*sin(u),o[1],o[2]-r*cos(u)];
   sigil(mark,fire?1.73:1.526,B.wind+.078+j*.144+abs(i)*.095,fire?[1,.24,.052]:ice);
   sigils.at(-1).element=fire?'fire':'frost'
  }
 }else if(name==='updraft'||name==='hooves'){
  let count=name==='hooves'?6:8;
  for(let j=0;j<count;j++){
   let q=a+(j+.5)*TAU/count;
   sigil([o[0]-6.238*sin(q),o[1],o[2]-6.238*cos(q)],1.369,B.wind+.46,B.color)
  }
 }
}
function poseBeast(a){
 if(kinOf(a))return kinPose(a);
 if(a.skin==='abyss')return eyePose(a);
 const dr=a.skin==='wyrm',M=a.mats={},p=k=>meshes[a.skin+'_'+k].p;
 let action=a.act,q=action==='strike'?a.t/a.wind:0,k=a.type,pace=a.pace,t=elapsed;
 let w=action==='strike'?smooth(q/.653)*(1-smooth((q-.66)/.34)):0;
 let connect=action==='strike'?smooth((q-.684)/.31)*(1-smooth((a.t-a.wind)/max(.14,a.dur-a.wind))):0;
 let down=action==='dead'?smooth(a.t/.948):action==='stun'?min(smooth(a.t/.249),smooth((a.dur-a.t)/.272)):0;
 let recoil=action==='hurt'?sin(PI*clamp(a.t/a.dur)):0;
 let walk=a.step*.913,hop=abs(sin(walk))*pace,breath=sin(t*2.872);
 let high=k==='swoop'||k==='updraft'||k==='hooves',leap=high?sin(PI*smooth(q)):0;
 let attack=k==='crown'||k==='talon',howl=k==='frozen'||k==='cinders',rush=k==='gallop'||k==='swoop';
 let pitch=.035*breath+.078*hop+.209*recoil+(.24+(high?.163:0))*w-.206*connect-.266*down;
 let lift=.031*breath+.106*hop-down*(dr?.929:.764)+leap*(dr?1.827:.6)-(high?.18:.077)*connect;
 let stepTurn=attack?-.599*w+.66*connect:.045*cos(walk)*pace;
 let anchor=plus(a.pos,[0,lift,0]);
 M.body=chain(move(...anchor),ry(a.yaw),move(...p('body')),ry(stepTurn*.38),rx(pitch),rz((attack?.217:0)*connect+.046*pace*sin(walk)+down*.075));
 const joint=(part,parent,...ts)=>M[part]=chain(M[parent],move(...p(part)),...ts);
 joint('neck','body',ry(stepTurn*.71+.061*sin(1.68*t)),rx(-.089+.052*breath-.546*down-(rush?.763:howl?-.275:.147)*w-.487*connect+.207*recoil));
 joint('head','neck',ry(.089*sin(t*1.71+1)+stepTurn*.357),rx((dr?-.144:-.194)-pitch*.532+.27*down+.127*connect+.053*sin(t*2.42)),rz(.053*cos(t*1.313)+stepTurn*.36));
 joint('jaw','head',rx(-.039-.024*breath-(dr?.626:.137)*(max(w*.8,connect)+.32*recoil)));
 for(let i of [-1,1]){
  let lr=i>0?'R':'L';
  for(let back of [0,1]){
   let L=(back?'h':'f')+lr,leg='leg'+L,ank='ank'+L,paw='paw'+L;
   let sign=i*(back?-1:1),stride=sin(walk)*pace*sign;
   let foot=max(0,cos(walk)*sign)*pace,claw=!back&&k==='talon'&&i<0;
   let fold=leap*.958+foot*.45+down*.59+(claw?connect*.893:0);
   let flex=.453*stride+.27*fold+(claw?.851*w:0)+(!back?.231:0)*w;
   joint(leg,'body',rx(flex-pitch),rz(i*.154*fold));
   joint(ank,leg,rx(-fold*(back?-.697:1.109)+(back?.67:-.58)*down));
   joint(paw,ank,rx(-flex+.44*fold));
   let target=a.pos[1]+.15+foot*.204+leap*(dr?2.27:back?.15:.944)+(claw?.716*w:0)+(!back?.15*w:0);
   let correction=target-M[paw][13];
   M[leg][13]+=correction*.265;M[ank][13]+=correction*.666;M[paw][13]+=correction;
  }
  if(dr){
   let beat=sin(t*3.412)+.14*sin(t*6.824),thrust=sin(PI*smooth(q));
   joint('wing'+lr,'body',ry(-i*(.044+.11*pace+.25*connect+.537*down)),rz(i*(.076+.119*beat+(.54+.067*i)*w-.36*connect-.57*down+leap*.237*sin(PI*q*4))),rx(-pitch*.72));
   joint('fan'+lr,'wing'+lr,ry(-i*(.12+.618*down+thrust*.173)),rz(i*(-.044+.105*sin(t*3.412-.87)-.216*w+.234*connect+.188*down)))
  }
 }
 for(let j=0;j<7;j++)joint('tail'+j,j?'tail'+(j-1):'body',ry(.171*sin(t*1.71-j*.568)+.101*pace*sin(walk-j*.673)-stepTurn*.219),rx((j===0?.376:-.088)+.071*cos(t*2.65-j*.803)-(j===0?.412:0)*leap));
 a.tip=xf(M.head,0,-.136,dr?-1.119:-.783);a.base=xf(M.neck,0,.54,-.627);a.heart=xf(M.head,0,.196,-.492)
}
function beastFX(a){
 if(kinOf(a))return kinEffects(a);
 if(a.skin==='abyss')return eyeFX(a);
 let dr=a.skin==='wyrm',c=dr?[1,.259,.048]:[.327,.918,1],m=a.mats;
 let prep=a.act==='strike'&&!a.done?clamp(a.t/a.wind):0;
 for(let i of [-1,1]){
  glow(xf(m.head,(dr?.447:.31)*i,.109,-.474),.264,c,.976);
  if(dr)glow(xf(m['fan'+(i<0?'L':'R')],0,0,-.163),.41,c,.884);
  else for(let j=0;j<4;j++)glow(xf(m.head,i*(.481+j*.471),1.817+.351*sin(j*3.8+elapsed),.38),.671,c,.379+.148*sin(j*3.51+elapsed*3))
 }
 glow(a.tip,(dr?.492:.276)+prep*.517,c,.514+prep*.612);
 if(a.act==='strike'&&(a.type==='frozen'||a.type==='cinders')){
  let t=a.t-a.wind;
  if(t<-.104||t>.497)return;
  for(let i of [-1,0,1])for(let j=0;j<20;j++){
   let s=j/19,u=a.yaw+i*(dr?.534:.719),r=4.17+min(1,(t+.082)*3.08)*5.46;
   let centre=plus(a.pos,[-sin(u)*r,0,-cos(u)*r]);
   let x=plus(mul(a.tip,1-s),mul(centre,s));x[1]+=sin(s*PI)*.53;
   glow(x,.28+.81*s,c,.561*smooth((t+.104)/.164)*(1-smooth((t-.271)/.226)))
  }
 }
}


// Short, non-damaging remnants make the transition from warning to impact legible.
let elemental=[];
function eruption(o){
 if(!o.element)return;
 elemental.push({p:o.p,el:o.element,born:elapsed,r:o.r});
 if(elemental.length>18)elemental.shift()
}
function elementalFX(){
 elemental=elemental.filter(x=>elapsed-x.born<.714);
 for(let {p,el,born,r} of elemental){
  let u=(elapsed-born)/.714,a=1-smooth((u-.11)/.89),fire=el==='fire',water=el==='tide';
  let c=fire?[1,.231,.03]:water?emerald:ice;
  glow(plus(p,[0,.28,0]),1.72,c,.764*a,1.3);
  for(let j=0;j<7;j++){
   let phi=TAU*j/7+.124*born;
   let s=(j%3===0?1.68:.857)+.24*cos(j*11.14+born);
   let h=sin(PI*pow(u,.48))*s*(fire?1.31:1);
   let bottom=localPt(p,phi,0,.05,(water?u*.95:.445)*r),tip=localPt(bottom,phi,fire?.12*sin(u*16+j):0,h,(fire?-.18:water?.32:.392)*h);
   let dx=mul(rightAt(phi),.165+.092*sin(j*71.7));
   let ridge=plus(bottom,mul(forwardAt(phi),.28));
   ribbon(plus(bottom,dx),ridge,tip,tip,c,.98*a,.74*a);
   ribbon(ridge,sub(bottom,dx),tip,tip,fire?amber:water?emerald:pale,1.22*a,a*.36);
   if(fire)glow(plus(mul(bottom,.58),mul(tip,.42)),.981,amber,.833*a,.593);
   else glow(tip,.147,pale,.754*a)
  }
 }
}
function wildArc(a){
 let t=a.t-a.wind;if(t<-.155||t>.24||a.unblock)return;
 let type=a.type,cut=['talon','crown','grasp'].includes(type),claw=type==='talon';
 let c=a.skin==='wyrm'?amber:a.color,s=(t+.155)/.395,env=sin(s*PI);
 if(!cut){
  if(type==='fang'||type==='spine')glow(a.tip,1.244,c,env);
  if(!['swoop','drift','gallop'].includes(type))return;
  for(let dir of [-1,1])for(let j=0;j<6;j++){
   let p=localPt(a.pos,a.yaw,dir*(.69+.14*j),.33+j*.257,.51);
   let q=localPt(p,a.yaw,dir*.312,.29,-2.6-.83*cos(j*31.7));
   ribbon(p,plus(p,[0,.076,0]),q,plus(q,[0,.035,0]),c,env*.972,env*.25)
  }
  return
 }
 let start=smooth((s-.26)/.73),end=smooth(s/.724);
 for(let j=0;j<(claw?3:1);j++){
  function pt(p,f){
   let k=-1.62+3.24*mix(start,end,p);
   return localPt(a.pos,a.yaw+k,0,1.27+.274*sin(k*1.71)+j*.163,a.reach*.911*f)
  }
  for(let i=0;i<24;i++){
   let u=i/24,v=(i+1)/24,h=claw?.93:.798;
   ribbon(pt(u,h),pt(u,1),pt(v,1),pt(v,h),c,env*sin(PI*u),env*sin(PI*v))
  }
 }
}
function perfectStep(){
 if(P.act==='roll'&&!P.dodgeCounted){stats.dodges++;P.dodgeCounted=true}
 if(P.act!=='roll'||P.t>=.224||P.awarded)return;
 if(bonus.includes('haze')){P.st=100;chargeQ(12)}
 P.awarded=true;P.counter=.967;P.st=min(100,P.st+13);
 note((isPad?'RB':'左键')+'　·　回锋',.939);slow=.105;slowMax=.105;
 empower(18);chargeQ(9);burst(P.heart,ice,16);wave(P.pos,seaFoam,1.867,.345)
}
arts.counter=[.186,.519,61,31,4.523,3.25,0,'storm',seaFoam];

