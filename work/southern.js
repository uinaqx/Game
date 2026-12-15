// The keepers of the south. All timings share the guard, hit stop and posture clocks.
const tideKin={
 carapace:{name:'负钟巨蟹 · 铎',stage:0,scale:1,hp:1340,poise:183,color:[.39,1,.82],boss:true,phase:'沸海',rush:'bellCharge',
  order:['bellCharge','clamp','tuning','clamp','hammerFall','tuning'],late:['tuning','doubleClaw','bellCharge','hammerFall','clamp','tuning']},
 vixen:{name:'七尾书狐 · 缄',stage:1,scale:1,hp:1490,poise:128,color:[1,.43,.62],boss:true,phase:'泼墨',rush:'foxLeap',
  order:['foxLeap','brush','redSeal','biteInk','foxLeap','brush'],late:['redSeal','foxLeap','brush','paperStorm','biteInk','foxLeap','paperStorm']},
 oriole:{name:'焚简天鸾 · 翎',stage:2,scale:1,hp:1870,poise:169,color:[1,.62,.17],boss:true,phase:'百鸟朝日',rush:'skyDive',
  order:['skyDive','fanWind','sunfall','talonFlare','fanWind','skyDive','quills'],late:['quills','skyDive','sunfall','talonFlare','fanWind','quills','skyDive','fanWind']},
 medusa:{name:'潮灯水母',stage:0,scale:1,hp:178,poise:48,color:[.29,1,.81],rush:'pulse',order:['pulse','lash','lash','pulse']},
 ticker:{name:'报时偶',stage:2,scale:1,hp:235,poise:72,color:[1,.64,.15],rush:'tickJump',order:['tickJump','tickTock','tickTock','pendulum']},
 manta:{name:'墨鳐',stage:1,scale:.94,hp:206,poise:58,color:[.93,.28,.63],rush:'rayDive',order:['rayDive','fishTail','riptide','fishTail']}
};
const kinOf=a=>a&&tideKin[a.skin];
const seats={17:['medusa','ticker','medusa'],19:['manta','medusa'],20:['carapace'],21:['ticker','ticker','medusa'],22:['manta','ticker'],24:['manta','ticker','manta'],26:['ticker','medusa'],27:['vixen'],28:['manta','medusa','ticker'],29:['medusa','medusa','manta','ticker'],30:['oriole']};
const southHunts=['carapace','vixen','oriole'];
const southHints=[
 ['铜壳砦','钳口有金光就弹反。背钟摇动时，等第一道钟波散开，再跨过第二道。','#78ecd4','M-11 1L-18 -5L-15 -15L-11 -7L-6 -11L-8 -2M11 1L18 -5L15 -15L11 -7L6 -11L8 -2M-12 5Q0 -7 12 5L6 12H-6ZM-7 8L-15 13M7 8L15 13M0 0V-10M-4 -7H4'],
 ['假面馆','七尾展开时脚下会依次落印。向侧面绕出旧位置，等扑击的金光。','#ff95aa','M0 16L-10 4L-16 -16L-4 -8H4L16 -16L10 4ZM-8 0L-2 4M8 0L2 4M-3 11H3M0 -5V0'],
 ['天书台','掠地时弹反。鸾鸟升空后，红色羽阵从外向内合拢，往刚刚熄灭的空隙走。','#ffd47e','M0 -16L4 -8L0 15L-4 -8ZM-4 2L-14 -4L-20 -16L-7 -10M4 2L14 -4L20 -16L7 -10M-4 7L-11 6L-16 0M4 7L11 6L16 0']
];
for(let i=0;i<3;i++){
 const [where,hint,tone,path]=southHints[i];
 huntBook.push([tideKin[southHunts[i]].name,where,hint,tone]);huntBadge.push(path)
}
// Wind-up, recovery, damage, radius, arc, displacement.
Object.assign(acts,{
 bellCharge:[1.17,.98,24,3.72,1.19,8],clamp:[.91,.77,24,4.21,1.86,.66],tuning:[1.36,1.09,26,3.17,3.2,0],
 hammerFall:[1.55,1.26,34,5.23,3.2,2.42],doubleClaw:[.91,.49,19,4.32,1.92,.61],
 foxLeap:[1.01,.91,21,3.57,1.27,8],brush:[.86,.65,22,4.09,2.08,.51],biteInk:[.78,.66,19,3.53,1.23,1.68],
 redSeal:[1.37,.92,25,2.71,3.2,0],paperStorm:[1.398,1.18,29,4.03,3.2,.35],
 skyDive:[1.36,.97,25,4.1,1.38,9],fanWind:[.98,.69,22,4.64,1.97,1.28],
 sunfall:[1.59,1.22,32,4.782,3.2,1.16],talonFlare:[.84,.682,21,3.66,1.51,2.11],quills:[1.47,1.13,29,3.13,3.2,0],
 pulse:[1.31,1.23,17,2.49,3.2,0],lash:[.9,.84,17,2.96,2.18,.83],
 tickJump:[1.12,.94,18,2.96,1.23,8],tickTock:[.81,.77,20,3.046,1.66,.8],pendulum:[1.21,.88,23,3.51,3.2,.64],
 rayDive:[1.14,.91,21,3.098,1.12,8],fishTail:[.87,.81,18,3.41,2.39,.47],riptide:[1.36,1.1,24,3.07,3.2,0]
});
const tidalReds=new Set(['tuning','hammerFall','redSeal','paperStorm','sunfall','quills','pulse','riptide','pendulum']);
const tidalCasts=['tuning','redSeal','pulse','quills','paperStorm','riptide'];
function kinEnemy(skin,pos,slot=0,mult=1){
 const f=tideKin[skin];
 const a=actor(skin,pos.slice(),PI,f.scale,Math.round(f.hp*(standard?1:.73)*mult),f.color);
 if(quest)a.caps=[Math.round(f.hp*.73*mult),Math.round(f.hp*mult)];
 Object.assign(a,{variant:f.stage,label:f.name,slot,rank:f.boss?2:0,minion:!f.boss,named:!!f.boss,
  seq:slot,wait:.345+.202*slot});
 a.yaw=face(a,P);pose(a,false);return a
}
function southernPack(){
 const skins=seats[zone];
 if(!skins||held(zone))return false;
 roster=skins.map((name,i)=>kinEnemy(name,plus(centre(zone),skins.length===1?[0,0,0]:[i===0?0:i===1?-3.1:i===2?3.1:0,0,i===0?2.4:i===3?-3.34:-.68]),i,pilgrimPower(quest)));
 B=roster[0];stage=B.variant;actorList=[P,...roster];
 packWorth=B.named?465:80+skins.length*36;bridge=null;nextStrike=killFocus=0;
 return true
}
function kinRange(name,d){
 const k=kinOf(B),cast=tidalCasts.includes(name);
 if(d>5.79&&!cast)name=k.rush;
 return [name,tidalCasts.includes(name)?10.56:name===k.rush?11.7:acts[name][3]-.146]
}
function kinThreat(name){
 const k=kinOf(B),p=B.pos,a=face(B,P),c=B.color,t=B.wind;
 B.unblock=tidalReds.has(name);B.swingSide=B.seq%2?-1:1;
 if(k.rush===name&&name!=='pulse')B.lunge=clamp(dist()-(k.boss?2.14:1.21),0,9.03);
 if(name==='doubleClaw')B.next='clamp';
 const mark=(point,r,delay,element='tide')=>{
  sigil(point,r,t+delay,c);sigils.at(-1).element=element
 };
 if(deepKinds.includes(B.skin)){archiveThreat(name,p,a,mark);return}
 if(name==='pulse')mark(P.pos,1.85,.164);
 if(name==='tuning'){
  // Progressively delayed circular fronts leave a band to roll through.
  for(let i=0;i<10;i++)mark(localPt(p,a+i*TAU/10,0,0,5.86),1.768,.53);
  if(B.phase)for(let i=0;i<12;i++)mark(localPt(p,a+(i+.5)*TAU/12,0,0,9.29),2.11,1.132)
 }
 if(name==='redSeal'){
  for(let i=0;i<5;i++)mark(localPt(P.pos,a,(i-2)*2.72,0,0),1.739,i*.201,'fire')
 }
 if(name==='riptide'||name==='paperStorm'){
  let n=name==='riptide'?3:7;
  for(let i=0;i<n;i++)mark(localPt(P.pos,a+i*TAU/n,0,0,2.94),1.528,.29+i*.119,'frost')
 }
 if(name==='quills'){
  for(let j=0;j<3;j++)for(let i=0;i<7;i++)mark(localPt(p,a+(i-3)*.487,0,0,10.21-j*3.11),1.68,.12+j*.373,'fire')
 }
 if(name==='sunfall'||name==='hammerFall'){
  for(let i=0;i<6;i++)mark(localPt(p,a+(i+.5)*TAU/6,0,0,6.58),1.725,.26+.118*(i%3),'fire')
 }
}
function kinPhase(){
 const f=kinOf(B);
 if(!f?.boss||B.phase||B.hp<=0||B.hp>B.maxhp*.524)return false;
 B.phase=1;B.color= B.skin==='vixen'?ice:B.skin==='oriole'?ruby:amber;
 B.post=0;B.seq=0;B.next='';B.wait=.31;
 act(B,'change',1.82);wave(B.pos,B.color,6.9,1.47);burst(B.heart,B.color,102,1.51);
 sfx('change');speak(B.skin+'Phase');note(f.phase,1.68);P.st=100;return true
}

// Evaluate joint transforms from local pivots saved in Couriers.blend.
function kinPose(a){
 let m=a.mats={},t=elapsed,k=a.type,wind=a.act==='strike'?a.t/a.wind:0;
 const windUp=smooth(wind/.655)*(1-smooth((wind-.66)/.329));
 const hit=a.act==='strike'?smooth((wind-.633)/.34)*(1-smooth((a.t-a.wind)/max(.15,a.dur-a.wind))):0;
 const cast=a.act==='change'?sin(PI*a.t/a.dur):0;
 const down=a.act==='dead'?smooth(a.t/.88):a.act==='stun'?min(smooth(a.t/.2),smooth((a.dur-a.t)/.245)):0;
 const hurt=a.act==='hurt'?sin(PI*clamp(a.t/a.dur)):0,pace=a.pace,walk=a.step,side=a.swingSide||1;
 let stride=pace*sin(walk),pulse=sin(t*2.19+(a.slot||0)*.29);
 const part=(key,parent,...ts)=>m[key]=chain(m[parent],move(...meshes[a.skin+'_'+key].p),...ts);
 const root=(h,yaw=0,pitch=0,roll=0)=>m.body=chain(move(...a.pos),ry(a.yaw),scale(a.size),move(...meshes[a.skin+'_body'].p),move(0,h,0),ry(yaw),rx(pitch),rz(roll));
 const focus=(heart,tip,base='body')=>{a.heart=heart;a.tip=tip;a.base=xf(m[base],0,0,0)};
 if(deepKinds.includes(a.skin)){
  archivePose(a,{m,t,k,wind,windUp,hit,cast,down,hurt,pace,walk,side,stride,pulse,part,root,focus});return
 }
 if(a.skin==='carapace'){
  let smash=k==='hammerFall',ring=k==='tuning',sweep=['clamp','doubleClaw'].includes(k);
  const h=.056*pulse+.104*abs(stride)+.171*windUp-(smash?.481:.211)*hit-.741*down+.34*cast;
  root(h,.19*(windUp-hit)*side,.057*pace+.143*hurt-.11*down,.041*stride+.071*hit*side);
  part('head','body',rx(-.12+.121*pulse+.221*windUp-.164*hit),ry(.162*sin(2.72*t)));
  part('gong','body',ry(t*.32+cast*3),rz((ring?.71:.092)*sin(4*t+wind*6)));
  for(let s of [-1,1]){
   let l=s<0?'L':'R';
   for(let j=0;j<4;j++){
    let id=l+j,ph=walk*1.32+j*PI+s*PI*.5;
    let lift=pace*max(0,sin(ph))*.34;
    part('coxa'+id,'body',ry(s*.38*pace*cos(ph)),rz(s*(lift-.32*down-h*.34)));
    part('tibia'+id,'coxa'+id,rz(-s*(lift+.55*down-.22*hit)),rx(.17*pace*cos(ph)));
    let foot=xf(m['tibia'+id],.38*s,-1.802,(j-1.5)*.59*.36);
    let correct=a.pos[1]+lift-.016-foot[1];
    m['coxa'+id][13]+=correct*.41;m['tibia'+id][13]+=correct
   }
   let active=smash||ring||side===s?1:.26;
   part('shoulder'+l,'body',ry(s*(.12+.69*active*hit-.32*windUp)),rx(.142+.117*pulse+windUp*active*(smash?1.28:.83)-.38*hit*active-.31*down),rz(.17*s*stride));
   part('claw'+l,'shoulder'+l,ry(s*(.122+.192*windUp+(sweep?.81:.11)*hit*active)),rx(-.154+windUp*.173-.296*hit+.062*cos(t*2+s)),rz(s*.27*(windUp-hit)));
   part('jaw'+l,'claw'+l,rx(-.254-.073*sin(t*2.61+s)-.61*windUp+.334*hit))
  }
  focus(xf(m.head,0,.27,-.417),xf(m[side===1?'clawR':'clawL'],0,.212,-2.31),'head')
 }else if(a.skin==='vixen'){
  const leap=k==='foxLeap'?sin(PI*smooth(wind)):0,spin=k==='brush'?TAU*smooth((wind-.41)/.61)*side:0;
  root(.042*pulse+.119*abs(stride)+1.28*leap-.39*windUp-.326*hit-.69*down+.34*cast,spin+.13*stride,.143*windUp-.317*hit+.238*hurt-.33*down,.054*stride+.17*leap);
  part('neck','body',rx(.061*pulse+.16*windUp-.306*hit-.441*down),ry(-.095*stride));
  part('head','neck',rx(.041*pulse-.196*windUp+.175*hit+.132*down),ry(.127*sin(t*1.31)),rz(.105*windUp*side+.051*cos(t*2.71)));
  part('jaw','head',rx(-.039-.46*windUp-.193*hit));
  part('aureole','body',rz(t*.155+cast*1.19+.55*hit));
  for(let s of [-1,1])for(let j of [0,1]){
   let l=(j?'h':'f')+(s===1?'R':'L'),w=walk+(s>0?0:PI)+j*PI;
   let fold=max(0,sin(w))*pace+.86*leap+.61*down,angle=cos(w)*pace*.67+.19*fold;
   part('leg'+l,'body',rx(angle+.681*leap*(j?-1:1)),rz(s*(.119+fold*.17)));
   part('hock'+l,'leg'+l,rx(-fold*(j?-.79:1.2)));
   part('paw'+l,'hock'+l,rx(-angle+.61*fold));
   const off=a.pos[1]+.18+.234*fold+leap-m['paw'+l][13];
   for(let [part,gain] of [['leg',.21],['hock',.64],['paw',1]])m[part+l][13]+=off*gain
  }
  for(let j=0;j<7;j++){
   let curl=(j-3)/3,flutter=t*(a.phase?3.55:2.34)+j*.732;
   for(let k=0;k<3;k++){
    let n='brush'+j+k,par=k?'brush'+j+(k-1):'body';
    part(n,par,ry(k===0?curl*(1.28+.31*windUp+.414*cast):.087*sin(flutter-k*.63)),rx([-1.06,.084,.102][k]+(k===0?.53*abs(curl)+.8*down:0)+.258*sin(flutter-k*.94)+.14*hit-.093*windUp),rz(.113*cos(flutter-k)))
   }
  }
  focus(xf(m.head,0,.1,-.72),k==='brush'?xf(m.brush32,0,0,1.28):xf(m.head,0,-.176,-1.01),'neck')
 }else if(a.skin==='oriole'||a.skin==='courier'){
  const dive=k==='skyDive'||k==='sunfall',flight=dive?sin(PI*smooth(wind)):0;
  root(.192*pulse+.12*pace+.376*windUp-.612*hit+flight*2.63+cast*1.31-1.116*down,.094*stride+.27*side*(hit-windUp),.184*windUp-.333*hit-.24*down-.211*pace,.097*sin(t*2.12)+.129*hit*side);
  part('neck','body',rx(.112*pulse+.21*windUp-.306*hit-.46*down),ry(.084*sin(1.23*t)));
  part('head','neck',rx(-.112-.158*windUp+.138*hit),rz(.095*sin(1.96*t)));
  part('jaw','head',rx(-.026-.32*windUp-.17*cast));
  part('crown','head',rx(.066*sin(t*3.726)-.247*hit));
  if(a.skin==='oriole')part('aureole','body',rz(-.21*t-1.3*cast));
  for(let s of [-1,1]){
   let l=s===1?'R':'L',b=t*(a.skin==='courier'?6.6:a.phase?4.69:3.57);
   part('wing'+l,'body',ry(-s*(.208+.56*down+.38*flight-.55*hit)),rz(s*(.39*sin(b)+windUp*.78-hit*.834-down*1.05+cast*.77)),rx(.087*cos(t*3)));
   part('fan'+l,'wing'+l,ry(-s*(.24+.591*down+.21*flight)),rz(s*(.41*sin(b-.79)+.22*windUp-.38*hit-.53*down)))
  }
  for(let j=0;j<7;j++)part('plume'+j,'body',ry((j-3)*.256+.052*sin(t*2+j)),rx(.047+.15*sin(t*2.46+j*.521)-.353*down-.31*hit+.23*windUp),rz(.108*cos(j+t)));
  focus(xf(m.head,0,.04,-.54),k==='fanWind'?xf(m[side===1?'fanR':'fanL'],side*1.86,.5,.3):xf(m.head,0,-.15,-1.19),'neck')
 }else if(a.skin==='medusa'){
  root(.132*pulse-.84*down+.43*windUp-.523*hit+.21*hurt,.124*sin(t*1.4),.113*pace-.127*down,.151*stride);
  part('aureole','body',ry(t*1.1+wind*2.8),rz(windUp*.48));
  for(let j=0;j<8;j++){
   let ph=j*PI*.25,z=.26+.372*sin(t*3.81+j*.24)+windUp*.59;
   part('cord'+j,'body',rz(z*sin(ph)),rx(z*cos(ph)+hit*1.02));
   part('pend'+j,'cord'+j,rx(.412*cos(t*3.77+j)+.46*hit),rz(.43*sin(t*2.89+j)))
  }
  focus(xf(m.body,0,-.302,-.868),xf(m.pend0,0,-.52,-.399))
 }else if(a.skin==='manta'){
  root(.137*pulse+.25-.71*down+.93*windUp-.424*hit+.21*hurt,k==='fishTail'?TAU*smooth((wind-.47)/.56):.072*sin(t*1.4),.21*windUp-.177*hit,.151*stride);
  for(let s of [-1,1]){
   let l=s<0?'L':'R';
   part('fin'+l,'body',rz((sin(t*4.41)*.56+.63*windUp-.72*hit)*s));
   part('finTip'+l,'fin'+l,rz((sin(t*4.41-.81)*.476-.611*hit)*s))
  }
  for(let j=0;j<5;j++)part('whip'+j,j?'whip'+(j-1):'body',ry(.26*sin(4*t-j*.66)+.248*windUp),rx(.19*cos(2.46*t-j*.761)-.193*hit));
  focus(xf(m.body,0,.085,-.949),xf(m.whip4,0,0,.76))
 }else{
  const jump=k==='tickJump'?sin(PI*smooth(wind)):0;
  root(.037*pulse+.127*abs(stride)+1.13*jump-.17*windUp-.16*hit-.41*down,.14*stride,.183*windUp-.322*hit+.23*hurt,.093*stride);
  part('head','body',ry(.154*sin(t*2)),rz(.217*windUp+.146*hurt));
  part('pendulum','body',rz(.733*sin(t*6.1)));
  for(let s of [-1,1]){
   let n=s===1?'R':'L',w=s===side?1:.62;
   part('leg'+n,'body',rx(stride*s*.73+.612*jump),rz(.171*s));
   part('arm'+n,'body',rx(.35+1.876*windUp*w-.116*hit+.14*stride*s),rz(s*(.096+.324*hit)));
   part('hammer'+n,'arm'+n,rx(-.642+.313*windUp-.628*hit))
  }
  focus(xf(m.head,0,.27,-.63),xf(m[side===1?'hammerR':'hammerL'],0,.43,-.49))
 }
}

function kinEffects(a){
 const k=a.skin,c=a.color,m=a.mats,t=elapsed,lit=a.act==='strike'?clamp(a.t/a.wind):0;
 glow(a.heart,.74,c,.54+.25*lit);
 if(deepKinds.includes(k))depthFX(a,lit);
 if(k==='carapace')for(let s of ['R','L'])glow(xf(m['claw'+s],0,.19,-1.277),.81,c,.48+.42*lit);
 if(k==='vixen')for(let i=0;i<7;i++){
  let p=xf(m['brush'+i+'2'],0,0,1.32);
  glow(p,.88,c,.73+.21*sin(t*3.23+i));glow(p,.19,pale,.9)
 }
 if(k==='oriole')for(let s of [-1,1])for(let i=0;i<8;i++){
  let pos=xf(m[s<0?'fanL':'fanR'],(1.59+i*.357)*s,.243+i*.39,3.06-i*.25);
  glow(pos,1.17,c,.286+.31*lit);glow(pos,.21,amber,.87)
 }
 if(k==='medusa')for(let i=0;i<8;i++)glow(xf(m['pend'+i],0,-.52,0),.39,c,.58);
 if(k==='ticker')glow(xf(m.pendulum,0,-.156,0),.51,amber,.47);
 if(a.act!=='strike')return;
 let alpha=1-smooth((a.t-a.wind)/.39);
 if(a.unblock){
  for(let i=0;i<16;i++){
   let dir=i*TAU/16+t*.481;
   let p=localPt(a.pos,dir,0,.15,lit*a.reach),q=plus(p,[0,.24+lit*.62,0]);
   glow(q,.246,c,alpha*lit);ribbon(p,q,plus(q,[.038,0,.02]),plus(p,[.038,0,.02]),c,alpha*.5,alpha*.79)
  }
 }else if(lit>.71){
  let point=a.tip,env=alpha*smooth((lit-.71)/.28);
  glow(point,1.4,c,env);
  for(let s of [-1,1]){
   let u=localPt(a.pos,a.yaw,s*1.07,1.3,-.43),v=plus(u,[0,.238,.02]);
   ribbon(u,v,point,point,c,env*.36,env)
  }
 }
}
