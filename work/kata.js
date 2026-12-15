// These techniques use the normal strike state, hurt boxes, contact order and cancel rules.
// Only the training stamps persist. The input windows live on the current actor.
function kataKeys(){
 return isPad?{light:'RB',heavy:'←',swap:'↓',roll:'B',guard:'LB',tide:'LT',finish:'RT'}:
  {light:bound('KeyJ'),heavy:bound('KeyK'),swap:bound('KeyE'),roll:bound('ShiftLeft'),guard:bound('Space'),tide:bound('KeyX'),finish:bound('KeyQ')}
}
function kataGuide(){
 const k=kataKeys();
 return '<p><span class="gold">合流</span>　轻击或回锋命中，按 '+key(k.swap)+'换式，再按 '+key(k.light)+'消耗 16 体力。入写意用「落雁」叠两枚墨印，入听潮用「卷雪」引爆墨印。按住轻击换式也可接招。<br>'+
  '<span class="gold">照影</span>　极限翻滚后按 '+key(k.heavy)+'，消耗 20 体力追击两次。按 '+key(k.light)+'仍可免费回锋。<br>'+
  '<span class="gold">定潮</span>　按住 '+key(k.heavy)+'，重击命中后再消耗 18 体力蓄力。听到钟声，在金色区间松开即可破势。过早或过晚都会削弱威力。蓄力时仍能格挡或翻滚。</p>'
}
const kataLinkTime=.64,kataReadyTime=.78,kataHoldTime=.9;
const kataWindow=()=>standard?[.36,.62]:[.29,.71];
const holdingHeavy=()=>!!(keys.KeyK||mouseHeavy||prevButtons[14]);
const kataHeavy=new Set(['heavy','draw','split','knot','flareInk','reverseInk']);
const kataLinkMove=t=>t==='wildGoose'||t==='snowWake';
const kataWeavable=t=>dance.includes(t)||wetStroke.includes(t)||t==='counter';
const kataCanSwap=()=>P.weave&&P.weave.until>=elapsed&&P.weave.stance===P.stance;
const kataCanLink=()=>P.link&&P.link.until>=elapsed&&P.link.stance===P.stance;
const kataPerfect=()=>P.counter>0&&!roaming()&&(P.act==='idle'||P.act==='roll');

// Each beat supplies its own time, damage, posture loss, reach and trail plane.
// A second beat starts only after the first has resolved against the entire group.
const kataMoves={
 wildGoose:{name:'落雁',cost:16,color:malachite,dur:.744,travel:2.16,beats:[[.161,24,11,3.31,'lark'],[.482,42,23,3.84,'eclipse']]},
 snowWake:{name:'卷雪',cost:16,color:seaFoam,dur:.644,travel:2.34,beats:[[.142,21,12,3.14,'silk'],[.382,39,18,3.65,'wheel']]},
 mirrorStep:{name:'照影',cost:20,color:violet,dur:.693,travel:5.61,beats:[[.171,36,18,3.39,'lance'],[.413,59,27,3.69,'storm']]},
 stillWater:{name:'定潮',cost:18,color:ice,dur:1.2,travel:0,beats:[[1.15,0,0,0,'draw']]},
 fullMoon:{name:'定潮',cost:0,color:sunGold,dur:.632,travel:2.28,beats:[[.217,119,84,4.77,'eclipse']]},
 ebbMoon:{name:'定潮',cost:0,color:ice,dur:.569,travel:.95,beats:[[.234,31,14,2.86,'reed']]}
};
for(let [type,m] of Object.entries(kataMoves)){
 const [wind,damage,post,reach,stroke]=m.beats[0];
 arts[type]=[wind,m.dur,damage,post,m.travel,reach,0,stroke,m.color]
}
strokeWide.add('snowWake');

function kataResetAction(a,name){
 a.kata=null;a.holdHeavy=false;a.pendingSwap=false;
 if(name!=='idle'){a.weave=null;a.link=null}
}
function kataContact(){
 if(kataWeavable(P.type)&&!P.scored){
  P.weave={stance:P.stance,until:elapsed+kataLinkTime,combo:P.type==='counter'||P.combo===4?-1:P.combo}
 }
}
function kataOpenLink(){
 if(!kataCanSwap()||roaming())return null;
 return {stance:1-P.stance,until:elapsed+kataReadyTime,combo:P.weave.combo}
}
function kataPlayLink(){
 if(!kataCanLink()||roaming())return false;
 const move=P.stance?'wildGoose':'snowWake',index=P.link.combo;
 if(P.st<kataMoves[move].cost)return false;
 startArt(move);
 // Inserting a transition never skips the fifth hit of the original chain.
 P.combo=index;P.comboT=1.19;
 return true
}
function kataDodge(){
 const was=P.awarded;
 perfectStep();
 if(!was&&P.awarded)note('极限闪避',.58)
}
function kataCounter(name){
 if(!kataPerfect()||P.act==='roll'&&P.t<=.405)return false;
 const execute=B.act==='stun'&&dist()<=3.038;
 queue=null;
 if(!execute&&name==='heavy'&&P.st<kataMoves.mirrorStep.cost){
  note('体力不足　·　轻击可免费回锋',.54);return true
 }
 P.inv=0;P.counter=0;P.comboT=0;
 if(execute)startArt('riposte');
 else if(name==='heavy')startArt('mirrorStep');
 else{startArt('counter');sfx('dash');note('回 锋',.46)}
 return true
}
function kataBegin(type){
 P.holdHeavy=kataHeavy.has(type)&&holdingHeavy()&&!roaming();
 const move=kataMoves[type];if(!move)return;
 const side=sin((P.rollYaw||0)-P.yaw)>.1?-1:1;
 const lead=move.beats[0];
 P.kata={move,yaw:P.yaw,side,lastEcho:-1,ready:false};
 P.stroke=lead[4];P.comboT=0;P.trail.length=0;
 if(type==='stillWater'){
  P.kata.window=kataWindow();
  P.kata.releaseAt=kataHoldTime;
  sfx('charge');wave(P.pos,ice,1.66,.42)
 }else if(type==='mirrorStep'){
  sfx('dash');wave(P.pos,violet,1.84,.34)
 }else if(type==='fullMoon'){
  sfx('launch');burst(P.heart,whiteFire,26,1.18)
 }
}
function kataAfterStrike(){
 if(P.pendingSwap&&P.done){
  P.pendingSwap=false;
  if(!closing)changeStance();
  return
 }
 if(!P.holdHeavy)return;
 if(!holdingHeavy()||queue||closing||roaming()){P.holdHeavy=false;return}
 if(!P.done||!P.scored||P.t<P.wind+.127)return;
 P.holdHeavy=false;
 if(P.st<kataMoves.stillWater.cost){note('定潮需要 18 体力',.6);return}
 startArt('stillWater')
}
function kataCharge(dt){
 const k=P.kata,[open,close]=k.window;
 // Compare a release with the pose and meter displayed when the button came up.
 const t=holdingHeavy()?P.t:max(0,P.t-dt);
 if(!k.ready&&t>=open){
  k.ready=true;burst(P.tip,sunGold,19,.68);sfx('moonReady');tactile(.36,57)
 }
 if(holdingHeavy()&&t<k.releaseAt)return;
 const full=t>=open&&t<=close;
 startArt(full?'fullMoon':'ebbMoon');
 if(!full)P.kata.mistime=t<open?'松手太早':'松手太晚'
}

// Timed root, spine, arm, wrist and step curves in the same local space as the base dance.
// The contact poses stay square to the target. The turn happens in the air between them.
const waterSet=[-.249,-1.14,-.33,-.207,.134,-.39,1.462,2.327,.126,1.215,-.452,1.33,0];
const kataCurves={
 wildGoose:[
  [.077,[-.287,-.87,-.37,-.198,.16,.934,1.21,-1.36,-.594,.363,-.51,-.393,0]],
  [.161,[-.117,.123,-.24,.143,1.326,.06,.18,.043,.249,.327,.714,.013,0]],
  [.248,[-.057,1.037,.078,.356,2.24,-.464,.497,1.31,1.57,.72,.316,1.41,0]],
  [.366,[-.154,-.549,.21,-.27,2.477,.391,.614,-.308,2.48,.115,-.432,1.56,0]],
  [.482,[-.284,.044,-.493,.126,1.337,.014,.111,.012,-.264,.261,.762,1.31,0]],
  [.558,[-.32,.767,-.542,.27,.773,-.673,.38,1.324,-.58,.584,.618,.696,0]]
 ],
 snowWake:[
  [.068,[-.258,1.36,-.127,.311,1.031,-.866,.75,2.343,-.236,1.742,.343,.619,0]],
  [.142,[-.237,-.224,-.33,-.206,1.411,.019,.127,-.07,-.151,1.75,-.66,-.253,0]],
  [.238,[-.284,-1.396,-.32,-.33,.573,1.228,.974,-2.634,.064,1.493,-.518,-.986,0]],
  [.302,[-.163,-.887,.06,-.207,1.335,.832,.496,-1.861,.413,1.26,-.32,-.815,0]],
  [.382,[-.137,.072,-.196,.013,1.579,.023,.138,.001,.167,1.372,.721,-1.294,0]],
  [.477,[-.163,1.417,-.271,.283,1.32,-.906,.488,2.725,.154,1.51,.47,.614,.044]]
 ],
 mirrorStep:[
  [.067,[-.251,-.789,-.23,-.214,-.516,.586,1.714,-.441,.211,.526,-.537,1.47,.036]],
  [.171,[-.227,.378,-.461,.053,1.744,-.074,.094,-.04,.135,.355,.844,-1.2,.104]],
  [.273,[-.094,1.169,-.068,.318,1.579,-.629,.536,2.14,.826,1.193,.508,.546,.206]],
  [.334,[-.102,1.348,.142,.426,2.377,-.599,.557,1.863,1.673,1.157,.49,1.46,.153]],
  [.413,[-.217,-.075,-.348,-.171,1.49,.112,.16,.018,-.096,1.39,-.72,-.694,.034]],
  [.511,[-.279,-1.304,-.425,-.303,.807,1.243,.657,-2.632,-.442,1.57,-.54,-.836,0]]
 ],
 stillWater:[
  [.168,waterSet],
  [.363,[-.223,-1.037,-.294,-.094,.29,-.525,1.498,2.697,.095,1.341,-.377,1.286,0]],
  [.91,[-.164,-.876,-.217,-.085,.345,-.572,1.384,2.597,.027,1.33,-.348,1.336,0]]
 ],
 fullMoon:[
  [.082,[-.104,-1.062,.104,-.325,1.971,.638,.734,-.764,1.987,.226,-.423,1.32,0]],
  [.143,[-.109,-.515,.181,-.208,2.474,.164,.744,-.102,2.415,.131,-.47,1.603,0]],
  [.217,[-.291,.184,-.557,.097,1.462,-.038,.037,.053,-.102,.03,.788,.913,0]],
  [.312,[-.32,.891,-.642,.243,.694,-.563,.134,1.429,-.859,.381,.589,.41,0]],
  [.428,[-.256,1.162,-.436,.261,.593,-.475,.568,1.764,-.707,.84,.483,-.117,0]]
 ],
 ebbMoon:[[.102,forms.draw[0]],[.234,forms.draw[1]],[.342,forms.draw[2]]]
};
function kataShape(a){
 const t=a.t,type=a.type,curves=kataCurves[type];
 const from=a.from.slice(),settle=neutral.slice(),first=curves[0][1][7],last=curves.at(-1)[1][7];
 from[7]=first+turn(first,from[7]);settle[7]=last+turn(last,settle[7]);
 let v=spline([[0,from],...curves,[a.dur,settle]],t),spin=0;
 if(type==='wildGoose'){
  const phase=clamp((t-.148)/.334);
  spin=TAU*smooth(phase);
  v[12]=4.44*phase*(1-phase)
 }
 if(type==='snowWake')v[12]=.227*sin(PI*clamp((t-.237)/.227));
 if(type==='fullMoon')v[12]=.438*sin(PI*clamp(t/.217));
 a.flight=v[12]=max(0,v[12]);
 a.arcTime=type==='stillWater'?-1:t-a.wind;
 return {v,spin}
}
// Retain the measured bone lengths when the front knee tucks under the torso.
// The planted heel stays above the floor as the ankle turns onto the toe.
function kataLeg(a,side,i,hip,step,jump,spin){
 const yaw=a.yaw+spin,M=a.mats,lead=i>0;
 const tuck=a.type==='wildGoose'?smooth(jump/1.11):.44*smooth(jump/.438);
 const pitch=-(lead?.72:.34)*tuck,footYaw=yaw-.182*i;
 const lift=jump+(lead?.157:.315)*tuck;
 const stride=mix(i*step*.56,lead?-.27:.19,tuck);
 let foot=localPt(a.pos,yaw,i*(.18+.069*abs(step)),bootFloor(pitch)+.007+lift,stride);
 const rel=sub(foot,hip),length=hypot(...rel);
 if(length>.802)foot=plus(hip,mul(rel,.802/length));
 const knee=bendJoint(hip,foot,xf(ry(yaw),i*.213,0,-1),.408,.395);
 M['thigh'+side]=legFrame(hip,knee,yaw-.077*i);
 M['shin'+side]=legFrame(knee,foot,footYaw);
 M['foot'+side]=chain(move(...foot),ry(footYaw),rx(pitch))
}
function kataCamera(){
 const t=P.t;
 if(P.type==='wildGoose'){
  const lift=shakes*smooth((t-.106)/.181)*(1-smooth((t-.368)/.197));
  camera.p[1]+=.213*lift;camera.pitch+=.016*lift;camera.fov+=.039*lift
 }else if(P.type==='stillWater'){
  const focus=smooth(t/.313)*shakes;
  camera.fov-=.034*focus;camera.roll-=.015*focus
 }else if(P.type==='fullMoon'||P.type==='ebbMoon'){
  const focus=shakes*(1-smooth(t/.248));
  camera.fov-=.034*focus;camera.roll-=.015*focus;
  if(P.type==='fullMoon')camera.fov+=.046*shakes*smooth((t-.074)/.156)*(1-smooth((t-.272)/.258))
 }
}
function kataTravel(dt,aim){
 const a=P,k=a.kata,t=a.t;
 if(t<a.wind-.019)a.yaw+=turn(a.yaw,aim)*min(dt*22,1);
 const step=(start,end)=>smooth((t-start)/(end-start))-smooth((t-dt-start)/(end-start));
 let forward=0,lateral=0;
 switch(a.type){
  case 'wildGoose':{
   let up=step(.028,.161),down=step(.161,.482);
   forward=.62*up+.38*down;lateral=-.436*up+.631*down;break
  }
  case 'snowWake':{
   let sweep=step(.013,.142),returning=step(.21,.382);
   forward=.55*sweep+.45*returning;lateral=.89*sweep-1.63*returning;break
  }
  case 'mirrorStep':{
   let cross=step(.021,.171),back=step(.222,.413);
   forward=.83*cross+.17*back;lateral=k.side*(1.16*cross-2.12*back);break
  }
  case 'fullMoon':forward=step(.043,.217);break;
  case 'ebbMoon':forward=step(.044,.234);break
 }
 // Apply deltas through the regular island and bridge collision resolver.
 if(lateral)slide(a,k.yaw-PI/2,lateral);
 if(forward)slide(a,a.yaw,min(forward*a.lunge,max(0,dist()-(beast(B)&&!B.minion?1.966:1.37))));
 if(t<a.wind+.033&&t-k.lastEcho>.061&&a.type!=='ebbMoon'&&!lightweight){
  ghosts.push({skin:'hero',mats:a.mats,life:.236});k.lastEcho=t
 }
}
function kataStrike(dt,aim){
 const a=P,k=a.kata,m=k.move;
 if(a.type==='stillWater'){kataCharge(dt);return}
 const t=a.t,idx=a.swingIndex;
 if(k.contact&&idx+1<m.beats.length&&t>=a.wind+.095){
  const [wind,damage,post,reach,stroke]=m.beats[++a.swingIndex];
  Object.assign(a,{wind,damage,break:post,reach,stroke,scored:false,whoosh:false});
  k.contact=false
 }
 kataTravel(dt,aim);
 if(!a.whoosh&&t>=a.wind-.084){
  a.whoosh=true;
  if(a.type!=='fullMoon')sfx(a.swingIndex===1&&a.type==='wildGoose'?'crush':'swing')
 }
 if(k.contact||t<a.wind)return;
 k.contact=true;a.done=a.swingIndex===m.beats.length-1;
 const full=a.type==='fullMoon',drop=a.type==='wildGoose'&&a.done;
 if(drop||full)a.flight=0;
 wave(P.pos,m.color,full?4.74:drop?3.46:a.done?2.62:1.97,.36);
 if(full){sfx('moonBreak');P.mantleKick=.86}
 sweepTargets();
 if(!a.scored)return;
 if(!a.swingIndex)k.firstHit=true;
 if(full){
  freeze=max(freeze,.092);shake=.097;flash=max(flash,.098);
  burst(localPt(a.pos,a.yaw,0,.21,1.62),sunGold,54,1.26);
  speak('chimeArt',false)
 }else if(a.done&&m.beats.length>1){
  freeze=max(freeze,.046);P.mantleKick=.48;burst(a.heart,m.color,19,.874)
 }
}

// A pair of tapered crescents turns around the raised hand. Their meeting point
// follows the same interval used to judge the release, including slow motion.
function kataRim(origin,yaw,roll,radius,start,sweep,width,color,level,depth=0){
 if(level<=.004)return;
 const plane=chain(move(...origin),ry(yaw),rx(roll));
 const count=quality===0?22:36;
 function at(u,r){
  let t=start+sweep*u;
  return xf(plane,sin(t)*r,cos(t)*r,depth*(u-.5))
 }
 let last=at(0,radius),inner=last,edge=last,opacity=0;
 for(let i=1;i<=count;i++){
  let u=i/count,w=sin(PI*u),alpha=level*w;
  const p=at(u,radius),q=at(u,radius-width*w),rim=at(u,radius+.037);
  ribbon(inner,last,p,q,color,opacity,alpha);
  ribbon(last,edge,rim,p,whiteFire,opacity*.8,alpha*.8);
  last=p;inner=q;edge=rim;opacity=alpha
 }
}
function kataFX(){
 const a=P,k=a.kata;if(!k||a.act!=='strike')return;
 const t=a.t,yaw=a.yaw,heart=a.heart,color=k.move.color;
 if(a.type==='stillWater'){
  let [begin,end]=k.window,u=clamp(t/begin),w=clamp(t/kataHoldTime);
  let ready=t>=begin&&t<=end,level=smooth(t/.137)*(1-.65*smooth((t-end)/.193));
  let col=ready?sunGold:ice;
  const r=1.32-.37*smooth(u),base=localPt(a.pos,yaw,0,1.07,-.442);
  for(let i of [0,1]){
   const angle=PI*i+2.41*w;
   kataRim(base,yaw,.094,r,angle,1.13+1.91*u,.149,col,level*1.32);
   const p=localPt(base,yaw,r*sin(angle),r*cos(angle),0);
   glow(p,.24,whiteFire,.82*level)
  }
  glow(a.base,.52,col,level);glow(a.tip,ready?.77:.39,col,level*1.12);
  return
 }
 const age=t-a.wind,env=sin(PI*clamp((age+.089)/.358));
 if(a.type==='fullMoon'){
  const u=clamp((age+.095)/.436),amount=sin(PI*u);
  const p=localPt(a.pos,yaw,0,1.57,.42+2.53*smooth(u));
  const r=.49+1.56*smooth(u*2.57);
  for(let i of [0,1]){
   kataRim(p,yaw,.51-i*1.02,r,i*PI+.18+u,3.39,.304,i?whiteFire:sunGold,amount*1.44,1.086);
   kataRim(p,yaw,.51-i*1.02,r*1.094,i*PI+.61+u,2.49,.062,seaFoam,amount*.85,.98)
  }
  glow(p,.86,whiteFire,.52*amount)
 }else if(a.type==='mirrorStep'){
  const d=a.swingIndex?-k.side:k.side;
  let p=localPt(heart,yaw,.47*d,0,1.36);
  kataRim(p,yaw,1.06*d,1.73,.24,4.91,.214,color,env*1.12,3.66);
  kataRim(p,yaw,-1.14*d,1.44,1.373,4.38,.121,seaFoam,env,2.54)
 }else if(a.type==='wildGoose'){
  const u=clamp((t-.118)/.465),level=sin(u*PI);
  for(let i of [-1,1]){
   const p=localPt(heart,yaw,i*.71,-.18,.191);
   kataRim(p,yaw,.79*i,1.21,1.57*i-u*PI,3.63,.147,malachite,level,1.41)
  }
 }else if(a.type==='snowWake'){
  const u=clamp(t/.536);
  for(let i of [0,1]){
   const p=plus(a.pos,[0,.427+.267*i,0]);
   kataRim(p,yaw,1.357+i*.279,1.47+u*.894,u*TAU+i*PI,3.71,.26,i?ice:pale,sin(PI*u),.57)
  }
 }
}
const kataDisplay=document.createElement('div');
kataDisplay.id='kataDisplay';kataDisplay.hidden=true;
$('hud').append(kataDisplay);
function kataHUD(){
 const el=kataDisplay;
 const hide=()=>{if(!el.hidden)el.hidden=true};
 if(mode!=='play'||rain||closing||roaming()){hide();return}
 let title='',desc='',pct=0,tone='',gauge='';
 const k=P.kata;
 const hint=(detailVisible()&&(!chainHeld||P.combo===4)||drill?.i>=6);
 if(k&&P.type==='stillWater'){
  const t=P.t,[open,close]=k.window;
  title='定潮';tone=t>=open&&t<=close?'gold':'cold';
  desc=tone==='gold'?'松开 '+key(kataKeys().heavy):t>close?'错过时机':'进入金区松手';
  pct=clamp(t/kataHoldTime);
  gauge='<i style="left:'+100*open/kataHoldTime+'%;width:'+100*(close-open)/kataHoldTime+'%"></i>'
 }else if(k){
  title=k.move.name;tone=P.type==='fullMoon'?'gold':P.type==='wildGoose'?'jade':'cold';
  desc=k.mistime||({fullMoon:'满月',wildGoose:'合流 · 写意',snowWake:'合流 · 听潮',mirrorStep:'极限反击'})[P.type];
  pct=1-clamp(P.t/P.dur)
 }else if(kataPerfect()&&!(B.act==='stun'&&dist()<3.038)){
  const keys=kataKeys();title='回锋';tone='cold';
  desc=key(keys.light)+(P.st>=20?'　照影 '+key(keys.heavy):'');
  pct=clamp(P.counter/.967)
 }else if(kataCanLink()&&P.st>=16&&!(B.act==='stun'&&dist()<3.038)){
  title=P.stance?'落雁':'卷雪';tone=P.stance?'jade':'cold';
  desc=key(kataKeys().light)+'合流';pct=(P.link.until-elapsed)/kataReadyTime
 }else if(hint&&kataCanSwap()&&P.st>=16&&!(B.act==='stun'&&dist()<3.038)){
  title='合流';tone='gold';desc=key(kataKeys().swap)+'换式';pct=(P.weave.until-elapsed)/kataLinkTime
 }else{hide();return}
 el.hidden=false;
 htmlIfChanged(el,'<div class="'+tone+'"><b>'+title+'</b><span>'+desc+'</span><div>'+gauge+'<em></em></div></div>');
 el.style.setProperty('--progress',String(pct))
}
