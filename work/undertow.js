// The flood plane is a region of the same connected world. Gradual immersion on the long bridge.
function waterDepth(){
 if(!landscape())return Number((hunt?.i??-1)>=7||drill?.i===-1&&practiceBoss>=7);
 if(mode==='panorama'||filmActive())return mode==='panorama'?+(surveyT>=64&&Math.floor(surveyT/8)%panoramas.length>=8):+(zone>=32);
 return smooth((P.pos[0]-244)/59)
}
function drawShoal(t,visible){
 const centreX=Math.round(camera.p[0]/63),centreZ=Math.round(camera.p[2]/66);
 for(let i=-1;i<=1;i++)for(let j=-1;j<=1;j++){
  const x=centreX+i,z=centreZ+j,k=abs(x*491-z*719),n=k%13;
  const a=t*.288+n,radX=23+n*.86,radZ=12+n*.65;
  const cx=x*63+radX*cos(a),cz=z*66+radZ*sin(a),cy=13+n*.72+P.pos[1]+1.64*cos(a*2);
  if(!visible(cx,cz,92,29,cy))continue;
  const yaw=atan2(radX*sin(a),-radZ*cos(a));
  f1('schoolFish',1+n);
  for(let b=0;b<(lightweight?5:15);b++){
   const side=(b%2?1:-1),back=Math.ceil(b/2);
   const p=localPt([cx,cy,cz],yaw,side*(.61*back+.267*sin(t+b)),1.121*cos(t+2.73*b),-1.2*back);
   const size=(.91+1.17*sin(7.2*b)**2)*(b===0?1.67:1);
   scheduleMesh('shoalfish',chain(move(...p),ry(yaw+.146*sin(t*2.6+2*b)),rx(.114*cos(t*2.53+b)),rz(.29*sin(t*1.63+b)),scale(size)),false)
  }
  flushInstances()
 }
 f1('schoolFish',0)
}
function bubbleField(t,depth){
 const cam=camera.p;
 for(let i=0;i<(lightweight?65:253);i++){
  let [u,v,w,j]=dropsField[i];
  let x=u*46+.57*sin(t*1.89+j*75.37),z=w*46+.91*cos(t*.68+u*69);
  const tile=(k,c)=>k-46*Math.floor((k-c)/46+.5);
  let h=v*25+(1.54+j*.92)*t;
  const p=[tile(x,cam[0]),h-25*Math.floor((h-cam[1])/25+.29),tile(z,cam[2])];
  if(p[1]<P.pos[1]||dot(sub(p,cam),camF)<1.67)continue;
  const d=rangeXZ(p,cam),s=(.009+.032*w*w)*min(1,d*.29);
  const a=depth*smooth((24-d)/9)*(.24+.72*sin(t*1.2+j*71)**2);
  glow(p,s,emerald,a);if(i%4===0)glow(p,.19,ice,.112*a)
 }
}
// Inhabitants of the third sea. Their long attacks leave visible routes between adjacent impacts.
const deepKinds=['koi','basalt','registrar','leaflet','eel','shell'];
Object.assign(tideKin,{
 koi:{name:'鳞书锦鲤 · 绡',stage:1,scale:1.034,hp:2060,poise:164,color:[1,.58,.332],boss:true,phase:'逆鳞信',rush:'breach',
  order:['breach','finRake','letterFold','whisk','finRake','moonSpring'],late:['moonSpring','breach','finPair','whisk','letterFold','finPair','scatterScales']},
 basalt:{name:'负城玄龟 · 拓',stage:0,scale:.935,hp:2430,poise:206,color:[.28,.934,.822],boss:true,phase:'城池倾覆',rush:'boulder',
  order:['boulder','forePaw','ebbGate','snap','vaultTown','forePaw'],late:['vaultTown','boulder','snap','ebbGate','forePaw','lighthouse','boulder','vaultTown']},
 registrar:{name:'司契人 · 砚',stage:2,scale:1,hp:2980,poise:198,color:[.93,.616,.326],boss:true,phase:'生者名册',rush:'redact',
  order:['redact','number','firstSeal','strikeOut','ledger','sealHand','firstSeal'],late:['ledger','number','redact','finalSeal','firstSeal','strikeOut','number','ledger','turnPage']},
 leaflet:{name:'折页鱼',stage:1,scale:.94,hp:302,poise:78,color:[.501,1,.77],rush:'crease',order:['crease','paperCut','crease','scatterScales']},
 eel:{name:'墨鳗',stage:0,scale:1.12,hp:329,poise:79,color:[.31,.612,1],rush:'evasion',order:['evasion','tailWhip','blot','tailWhip']},
 shell:{name:'姑灯螺',stage:2,scale:1.02,hp:354,poise:99,color:[1,.719,.314],rush:'spiral',order:['spiral','lid','lampRing','lid']}
});
Object.assign(seats,{33:['leaflet','eel','leaflet'],36:['koi'],37:['shell','ticker','eel'],38:['eel','medusa','leaflet','shell'],40:['leaflet','ticker','leaflet','manta'],43:['basalt'],45:['eel','shell','shell','medusa'],47:['registrar']});
const depthHints=[
 ['下弦阙','身体绷直就要跃起。两列墨印交错落下，沿亮起的缝隙靠近。甩尾后留心第二次金光。','#ffbb82','M-16 0Q-2 -15 9 -4L17 -10L14 0L17 10L9 4Q-2 15 -16 0ZM-5 -6Q1 0 -5 6M-11 0H-8M-3 -8L2 -14L6 -6'],
 ['无底之庭','前脚抬起两次才落地。背甲上的塔亮起来时，顺着潮印移动，站到刚熄灭的位置。','#7ef2cf','M0 -14L13 -6L13 6L0 14L-13 6L-13 -6ZM0 -7L6 -3L6 3L0 7L-6 3L-6 -3ZM-13 -6L-18 -13M13 -6L18 -13M13 6L18 13M-13 6L-18 13'],
 ['无名档案馆','六只手轮流落印。一枚金印之后还有一枚。两侧墨线亮起，立刻穿过空白处。','#ffd29a','M-12 -13H12V13H-12ZM-7 -8V8M-7 0H7M1 -8L7 -8V8H1ZM-17 -10H-12M-17 0H-12M-17 10H-12M12 -10H17M12 0H17M12 10H17']
];
for(let i=0;i<3;i++){
 let [place,note,tone,path]=depthHints[i],skin=deepKinds[i];
 southHunts.push(skin);huntBook.push([tideKin[skin].name,place,note,tone]);huntBadge.push(path)
}
Object.assign(acts,{
 breach:[1.26,.94,27,3.78,1.36,9],finRake:[.81,.72,24,4.129,2.44,.78],whisk:[.687,.723,24,4.17,1.73,1.32],
 finPair:[.754,.418,18,4.28,2.8,.81],letterFold:[1.43,.96,33,2.931,3.2,0],moonSpring:[1.49,1.09,30,3.63,3.2,.23],
 scatterScales:[1.23,1.04,24,3.32,3.2,.04],boulder:[1.352,1.037,31,4.37,1.28,9],
 forePaw:[1.11,.87,26,4.66,1.94,1.07],ebbGate:[1.51,1.18,34,3.41,3.2,0],
 snap:[.829,.72,28,4.233,1.13,.61],vaultTown:[1.64,1.3,36,5.16,3.2,.37],lighthouse:[1.24,.88,34,4.41,3.2,0],
 redact:[1.212,.87,28,3.88,1.66,8.6],number:[.88,.524,23,4.23,1.64,.91],sealHand:[.657,.73,21,4.2,1.92,1.19],
 firstSeal:[1.256,.976,31,3.28,3.17,0],strikeOut:[.877,.778,31,4.59,2.68,1.16],ledger:[1.474,1.14,34,3.62,3.2,0],
 finalSeal:[1.573,1.37,38,4.12,3.2,0],turnPage:[.92,.48,29,4.59,2.88,1.03],
 crease:[.834,.66,19,2.81,1.24,6.84],paperCut:[.79,.66,21,2.97,1.23,.574],
 evasion:[.89,.67,22,3.02,1.45,8.74],tailWhip:[.867,.679,19,3.351,2.41,1.19],blot:[1.142,.91,25,2.44,3.2,0],
 spiral:[1.098,.76,23,3.11,1.91,6.91],lid:[.782,.746,20,3.078,2.04,.593],lampRing:[1.286,.979,24,2.36,3.2,0]
});
for(let name of ['letterFold','moonSpring','scatterScales','ebbGate','vaultTown','lighthouse','firstSeal','ledger','finalSeal','blot','lampRing']){
 tidalReds.add(name);
 if(name!=='vaultTown')tidalCasts.push(name)
}
function archiveThreat(name,p,a,mark){
 const radial=(q,r,n,off,delay,step=0,rad=1.611)=>{
  for(let i=0;i<n;i++)mark(localPt(q,a+off+i*TAU/n,0,0,r),rad,delay+i*step)
 };
 const lane=(x,z,s,delay,r=1.331)=>mark(localPt(P.pos,a,x,0,z),r,delay,s);
 if(name==='finPair')B.next='whisk';
 if(name==='number'||name==='turnPage')B.next='sealHand';
 if(name==='letterFold'){
  for(let j=-2;j<=2;j++){
   lane(j*2.4,j*1.47,'fire',.162+.151*(j+2));
   if(j)lane(j*2.4,-j*1.47,'frost',.219+.141*(j+2))
  }
 }
 if(name==='moonSpring'){radial(P.pos,3.49,7,0,.73,.073,1.398);mark(P.pos,1.96,.17,'fire')}
 if(name==='scatterScales')for(let j=0;j<5;j++)lane((j-2)*2.36,.6*(j%2),'fire',.11+j*.136);
 if(name==='ebbGate'||name==='ledger'){
  for(let j=-3;j<=3;j++){
   if(j!==1)lane(j*2.483,1.85,'frost',.47+.11*abs(j));
   if(j!==-1)lane(j*2.483,-1.41,'tide',.15+.084*abs(j))
  }
 }
 if(name==='vaultTown'){radial(p,6.72,11,.11,.67,.036,1.783);if(B.phase)radial(p,10.14,14,.36,1.24,.029,2.21)}
 if(name==='lighthouse'){for(let j=0;j<5;j++)mark(localPt(p,a,0,0,3.7+j*2.46),1.711,.09+j*.173,'fire')}
 if(name==='firstSeal'||name==='blot'){mark(P.pos,1.918,.21,'tide');if(B.phase)radial(P.pos,3.36,6,0,.853,.031,1.33)}
 if(name==='finalSeal'){radial(p,8.19,13,.01,.147,.057,1.986);radial(p,4.46,7,.51,.87,.086,1.57);mark(p,2.92,1.807,'fire')}
 if(name==='lampRing')radial(P.pos,2.65,4,PI/4,.194,.106,1.31)
}
// Coordinates in Guardians.blend are parent-relative. The body carries the recoil into each branch.
function archivePose(a,rig){
 const {m,t,k,wind,windUp,hit,cast,down,hurt,pace,walk,side,stride,pulse,part,root,focus}=rig;
 if(['koi','eel','leaflet'].includes(a.skin)){
  const large=a.skin==='koi',slim=a.skin==='eel',spin=['finRake','tailWhip','finPair'].includes(k)?smooth((wind-.427)/.56):0;
  const swim=sin(t*3.37-.26),dive=k==='breach'||k==='crease',jump=dive?sin(PI*smooth(wind)):0;
  const slide=.21*sin(t*1.769+a.slot)+.081*pace;
  root(slide+jump*(large?1.74:.84)+windUp*(a.unblock?.519:.129)-.322*hit+cast*.711-down*(large?.991:.718),
   .22*swim+TAU*spin*side,.083*pulse+.31*windUp-.421*hit-.144*down+.283*hurt,.163*stride+.114*swim+.31*hit*side+.84*down+.284*jump);
  part('head','body',ry(.117*sin(t*3.37+.413)),rx(.091*pulse+.233*windUp-.19*hit));
  part('jaw','head',rx(-.089-.342*windUp-.191*abs(sin(t*3.37))-.13*hit));
  const fins=slim?6:large?3:2;
  for(let j=0;j<fins;j++){
   const u=j/fins;
   part('tail'+j,j?'tail'+(j-1):'body',ry((slim?.368:.323)*(1+.57*pace+.76*windUp)*sin(3.37*t-j*.819)+.263*side*hit),
    rx(.091*cos(t*2.06-.766*j)-.184*jump+.21*down*(1-u)),rz(.069*swim))
  }
  for(const s of [-1,1]){
   const flap=sin(t*(large?3.21:5.6)-s*.31);
   part('fin'+(s>0?'R':'L'),'body',ry(-s*(.226*flap+.23*hit)),rz(s*(.28*flap+.52*cast+.37*windUp-.281*hit)))
  }
  if(large){part('aureole','body',rz(t*.157+cast*2.87));part('lamp','body',rx(.262*swim-.241*windUp))}
  focus(xf(m.head,0,.084,-.513),spin?xf(m['tail'+(fins-1)],0,.29,1.34):xf(m.jaw,0,-.041,-.344),'head')
 }else if(a.skin==='basalt'){
  const rearing=k==='vaultTown',bite=k==='snap',rock=k==='boulder';
  let stamp=rearing?.4*windUp-.17*hit:0;
  root(.041*pulse+.091*abs(stride)-.48*down+stamp+.22*cast,.059*stride+.092*side*hit,
   .123*hurt-.11*down+stamp*.697+.048*stride+.092*hit,.034*stride+(k==='forePaw'?.183:0)*side*(windUp-.5*hit));
  part('aureole','body',rz(.071*t+cast*PI*.81));
  part('neck','body',rx(.09*pulse+.348*windUp-.45*hit-.34*down),ry(.18*sin(t*1.63)+.161*windUp*side),
   move(0,0,.39*windUp-(bite?.734:.357)*hit+.53*down));
  part('head','neck',rx(.021*pulse+.194*hurt-.161*windUp+.13*hit),ry(-.081*stride));
  part('jaw','head',rx(-.076-.066*pulse-.62*windUp-(bite?.13:.32)*hit));
  part('tail','body',ry(.39*sin(t*1.3)+.41*stride));
  for(let s of [-1,1])for(let f of [-1,1]){
   const key=(s<0?'L':'R')+(f<0?'f':'h'),leg='leg'+key;
   const beat=walk+(s*f<0?PI:0),stridePower=pace+.267*(rock?hit:0);
   const raise=max(0,sin(beat))*stridePower+.61*down+(f<0?(rearing?1:s===side?.86:0)*windUp:0);
   part(leg,'body',rx(.513*cos(beat)*stridePower+.54*raise),rz(s*(.122+.375*raise)),ry(-.23*s*stride));
   part('foot'+key,leg,rx(-.459*cos(beat)*stridePower-.51*raise),rz(-s*.28*raise));
   const shift=a.pos[1]+.031+.417*raise-xf(m['foot'+key],0,-.623,0)[1];
   m[leg][13]+=.391*shift;m['foot'+key][13]+=shift
  }
  focus(xf(m.head,0,.211,-.596),k==='forePaw'?xf(m['foot'+(side>0?'Rf':'Lf')],0,0,-.671):xf(m.jaw,0,0,-.641),'neck')
 }else if(a.skin==='registrar'){
  const fans=k==='finalSeal'||k==='firstSeal'||k==='ledger',turning=k==='turnPage'||k==='strikeOut';
  const spin=turning?side*TAU*smooth((wind-.56)/.5):0;
  root(.073*pulse+.23*windUp-.141*hit+.36*cast-1.061*down,spin+.089*stride+.133*side*(hit-windUp),.21*hurt-.167*down+.112*windUp-.076*hit,.048*stride);
  part('head','body',ry(.154*sin(t*1.49)),rx(-.12*windUp-.42*down+.06*pulse+.226*hit),rz(.087*sin(t*1.79)));
  part('aureole','body',rz(t*(a.phase?-.41:-.161)+cast*1.247+hit*.83));
  let leader=(k==='number'?0:k==='sealHand'?2:1);
  for(let s of [-1,1])for(let j=0;j<3;j++){
   const tag=(s<0?'L':'R')+j,active=fans?1:j===leader&&s===side?1:.146;
   const curve=.079*sin(t*2.11+j*.617+s*.283),strength=active*hit;
   const spread=(1-j)*(.69+.287*cast+.081*windUp);
   const lift=(spread+curve+.182+windUp*(fans?.44:.383*active))*(1-.86*strength);
   part('elbow'+tag,'body',ry(s*(-.238+1.43*strength-.261*windUp)),rz(s*(lift-.67*down)));
   part('wrist'+tag,'elbow'+tag,rz(s*((j===2?-.512:.413)+curve+.43*windUp-.241*strength)),ry(s*(.53+.133*pulse+.031*strength)));
   part('hand'+tag,'wrist'+tag,rz(-s*(.318+.109*pulse+.424*windUp)),ry(-s*(.547+1.031*strength-.178*cast)))
  }
  focus(xf(m.body,0,.26,-.411),xf(m['hand'+(side>0?'R':'L')+leader],0,0,-.412),'head')
 }else if(a.skin==='shell'){
  const spin=k==='spiral'?smooth((wind-.412)/.59):0;
  root(.038*pulse+.076*abs(stride)+.136*windUp-.187*hit-.4*down,side*spin*TAU+.09*stride,
   .13*hit-.091*windUp+.157*hurt,.069*stride-.146*down);
  part('wheel','body',rz(.277*t+spin*TAU+cast*1.18),rx(.081*pulse-.343*windUp));
  part('head','body',rx(.077*pulse),move(0,0,.272*windUp-.392*hit));
  for(let s of [-1,1]){
   let h=s>0?'R':'L';
   part('arm'+h,'body',rz(s*(.27+.58*windUp-.273*hit)),ry(s*(.211+.942*hit)));
   for(let j=0;j<2;j++)part('leg'+h+j,'body',rx((j?1:-1)*s*stride*.67))
  }
  focus(xf(m.wheel,0,0,-.511),xf(m.head,0,0,-.473),'head')
 }
}
function depthFX(a,lit){
 const m=a.mats,t=elapsed;
 if(a.skin==='registrar'){
  for(const s of ['L','R'])for(let j=0;j<3;j++){
   const p=xf(m['hand'+s+j],0,0,-.51);
   glow(p,.38+.29*lit,j===1?emerald:amber,.568+.42*lit)
  }
 }else if(a.skin==='basalt')glow(xf(m.body,0,3.48,0),.96,a.color,.72+.26*lit);
 else if(a.skin==='koi')glow(xf(m.lamp,0,.91,-.84),.71,amber,.6+.34*lit);
 if(a.act==='change'){
  for(let j=0;j<21;j++){
   const u=(t*.761+j*.248)%1,phi=j*2.41+t*1.21;
   glow(localPt(a.pos,phi,0,.26+u*4.7,2.368),.24,a.color,sin(u*PI))
  }
 }
}
