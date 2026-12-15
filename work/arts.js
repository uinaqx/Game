// Body-space pose curves. Angles are continuous through spins and wrapped only at action boundaries.
// descent, hips, spine, bank, shoulder, abduction, elbow, edge heading, edge elevation, roll, step, left arm, jump
const neutral=[-.024,.264,-.108,.03,.441,.267,.589,1.537,-.361,.12,.244,-.207,0];
const forms={
 reed:[[-.12,-.82,.06,-.21,1.29,1.07,.83,-2.34,.79,1.12,-.24,-.91,0],[-.149,.09,-.26,-.07,1.48,.14,.19,0,.16,1.35,.43,.32,.028],[-.19,1.27,-.32,.26,1.15,-.96,.51,2.34,-.56,1.71,.35,.81,0]],
 silk:[[-.176,1.22,-.33,.27,.87,-.91,.74,2.74,-.42,1.74,.37,.69,0],[-.115,-.1,-.174,.11,1.29,.01,.19,0,.04,1.81,-.46,-.22,.045],[-.08,-1.38,.06,-.21,1.55,.64,.33,-2.61,.89,1.93,-.39,-.68,0]],
 lark:[[-.294,-1.15,-.46,-.31,.13,.97,.83,-1.49,-.68,.35,-.68,-.6,0],[-.094,.09,-.22,.12,1.16,.07,.22,0,.1,.37,.65,.7,.17],[-.098,.96,.13,.24,2.21,-.71,.49,1.19,1.82,.69,.38,1.21,.43]],
 wheel:[[-.127,-.83,.14,-.21,1.28,.68,.58,-2.1,.28,1.6,-.39,-.55,.02],[-.165,.022,-.198,-.03,1.51,.04,.1,0,.051,1.53,.72,-1.28,.29],[-.21,1.26,-.29,.28,1.42,-.88,.32,2.7,-.21,1.47,.54,.63,.13]],
 eclipse:[[-.132,-.61,.22,-.32,2.43,.46,.88,-.38,2.38,.19,-.43,1.56,.59],[-.21,.03,-.46,.07,1.49,-.03,.17,-.01,.09,.16,.81,1.42,.008],[-.277,.73,-.55,.22,.72,-.61,.26,1.24,-.67,.54,.57,.49,0]],
 draw:[[-.252,-.99,-.24,-.12,.24,-.67,1.47,2.68,-.41,1.18,-.51,1.19,0],[-.24,.09,-.27,.05,1.45,.03,.13,0,-.04,1.31,.76,-1.04,0],[-.217,1.42,-.38,.22,1.05,-.53,.74,2.72,.25,1.56,.7,-.56,0]],
 lance:[[-.17,-.78,-.02,-.092,-.66,.53,1.66,-.62,.15,.31,-.46,1.23,0],[-.204,.36,-.428,.04,1.74,-.06,.07,0,.09,.45,.82,-1.09,.091],[-.23,.64,-.47,.14,1.65,-.17,.28,.13,.05,.51,.64,-.85,0]],
 storm:[[-.118,1.19,.076,.35,1.98,-.98,.74,2.1,1.72,1.06,.55,.65,.2],[-.149,-.19,-.22,.07,1.51,.11,.19,0,.04,1.07,-.69,-.82,.15],[-.219,-1.28,-.37,-.39,.88,1.32,.54,-2.14,-.41,1.33,-.54,-.96,0]]
};
// windup, duration, power, posture, travel, reach, energy cost, pose, visual accent
const arts={
 reed:[.164,.383,23,11,.84,2.42,0,'reed',sunGold],
 silk:[.161,.387,25,12,.78,2.56,0,'silk',ice],
 lark:[.206,.464,33,18,1.09,2.62,0,'lark',sunGold],
 wheel:[.29,.586,41,24,1.32,2.86,0,'wheel',ice],
 eclipse:[.369,.741,66,37,1.73,3.04,0,'eclipse',amber],
 heavy:[.403,.749,57,34,1.49,2.94,0,'eclipse',amber],
 split:[.267,.55,46,28,1.37,2.9,0,'storm',lilac],
 draw:[.201,.501,42,28,1.54,2.85,0,'draw',ice],
 riposte:[.309,.81,122,0,.96,3.16,0,'lance',ruby],
 blink:[.181,.432,49,23,5.56,2.99,20,'draw',ice],
 tide:[.302,.635,70,26,.42,12.85,35,'storm',lilac],
 dawn:[.176,1.204,28,8,3.21,3.68,100,'reed',sunGold]
};
const dance=['reed','silk','lark','wheel','eclipse'];
const chainHits=[[.176,'reed'],[.363,'silk'],[.552,'lark'],[.808,'wheel'],[1.061,'eclipse']];
function resolvePose(a){
 if(a===P)return arts[a.type]?.[7]||'reed';
 return ({pair:'reed',hook:'silk',arcDash:'draw',prison:'storm',vault:'eclipse',pierce:'lance',wavefront:'wheel',back:'silk',whirl:'wheel',dash:'lance',slam:'eclipse',nova:'eclipse',tithe:'lark',rake:'storm',toll:'draw'})[a.type]||'reed'
}
function spline(keys,t){
 let j=0;
 while(j<keys.length-2&&keys[j+1][0]<t)j++;
 let [a,A]=keys[j],[b,B]=keys[j+1],[c,C]=keys[max(0,j-1)],[d,D]=keys[min(j+2,keys.length-1)],u=clamp((t-a)/(b-a)),v=1-u;
 return A.map((x,i)=>x*v*v*(1+2*u)+B[i]*u*u*(1+2*v)+.82*u*v*(b-a)*(v*(B[i]-C[i])/(b-c)-u*(D[i]-x)/(d-a)))
}
function choreography(a){
 if(a===P&&a.kata)return kataShape(a);
 if(a===P&&(a.type==='sweep'||a.type==='surge'))return specialShape(a);
 let t=a.t,w=a.wind,d=a.dur,name=resolvePose(a),from=(a.from||neutral).slice();
 if(a.type==='dawn'){
  const idx=a.swingIndex||0; name=chainHits[idx][1];let start=idx===0?0:chainHits[idx-1][0]+.06;
  if(idx>0)from=forms[chainHits[idx-1][1]][2].slice();
  w=chainHits[idx][0]-start;t-=start;d=idx===4?a.dur-start:w+.142
 }
 let [prep,impact,end]=forms[name],swing=name==='wheel',large=name==='eclipse';
 from[7]=prep[7]+turn(prep[7],from[7]);
 let lead=min(large?.167:.117,w*.61),lag=min(.147,(d-w)*.65);
 let settle=neutral.slice();settle[7]=end[7]+turn(end[7],settle[7]);
 let v=spline([[0,from],[w-lead,prep],[w,impact],[w+lag,end],[d,settle]],t);
 let spin=swing?TAU*smooth((t-w*.13)/(.87*w)):0;
 if(large)v[12]=.8*sin(PI*clamp((t-w*.115)/(w*.885)));
 if(a.type==='dawn')v[12]*=.5;
 if(a===P&&strokeNames[a.type])spin=shapeInk(a,t,w,d,v);
 if(a!==P&&a.type!=='slam'&&a.type!=='nova')v[12]*=.11;
 if(a.type==='vault')v[12]=2.22*sin(PI*clamp((t/w-.19)/.81));
 a.arcTime=t-w;a.stroke=name;
 return {v,spin}
}
function attackFrame(a,clip){
 let {v,spin}=clip,[rise,tw,lean,bank,arm,side,elbow,by,bp,br,step,left,jump]=v;
 let M=a.mats={},s=a.size,root=chain(move(...a.pos),ry(a.yaw+spin),scale(s),move(0,.953+rise+jump,0));
 a.curve=v;
 M.body=chain(root,ry(tw),rx(lean),rz(bank));
 const add=(k,par,...ts)=>M[k]=chain(M[par],move(...meshes[a.skin+'_'+k].p),...ts);
 add('head','body',ry(-tw*.72),rz(-bank*.64),rx(-lean*.6-.099));
 add('cape','body',ry(-tw*.47),rx(-.287-.29*jump-.126*cos(spin)),rz(-bank));
 if(a.skin==='shade'||a.skin==='oracle')add('halo','body',rx(-lean*.73),rz(elapsed*.3+spin*.43));
 for(let i of [-1,1]){
  let r=i>0,k=r?'R':'L',p=meshes[a.skin+'_thigh'+k].p;
  let hip=xf(M.body,...p);
  if(a===P&&a.kata)kataLeg(a,k,i,hip,step,jump,spin);
  else{
   // Plant each boot on the stone. Solve the knee flexion from the animated hip-to-ankle span.
   let off=xf(root,i*(.17+.104*abs(step)),-.865-rise-(r?.23:.4)*jump,-i*step*.63);
   let rel=xf(ry(-a.yaw-spin),...sub(off,hip)).map(x=>x/s);
   let len=clamp(hypot(...rel),.31,.802),knee=2*Math.acos(clamp(len/.803));
   let flex=atan2(-rel[2],-rel[1])+.49*knee;
   M['thigh'+k]=chain(move(...hip),ry(a.yaw+spin),scale(s),rz(atan2(rel[0],-rel[1])),rx(flex));
   add('shin'+k,'thigh'+k,rx(-knee));add('foot'+k,'shin'+k,rx(knee-flex-.027),ry(-.19*i));
  }
  add('arm'+k,'body',rz(r?side:-.36-.37*abs(tw)),rx(r?arm:left));
  add('fore'+k,'arm'+k,rx(r?elbow:.49+.29*abs(lean)))
 }
 let hand=xf(M.foreR,0,-.293,0);
 M.blade=chain(move(...hand),ry(a.yaw+spin+by),rx(bp),rz(br),scale(s))
}
function empower(amount){P.fire=min(100,(P.fire||0)+amount*(bonus.includes('paper')?1.3:1)*(seaCurse()===3?.5:1)*(jade(8)?1.35:1))}
function startArt(type){
 const [w,d,damage,post,dl,reach,cost]=arts[type];
 let stamina=kataMoves[type]?.cost??(cost||type==='riposte'||type==='counter'?0:['heavy','split','knot','flareInk'].includes(type)?24:12);
 if(P.st<stamina){note('体力不足',.52);return}
 if(P.fire<cost){note('月华不足　·　命中或弹反可积攒',1.03);return}
 let from=P.curve||neutral;
 P.fire-=cost;spend(stamina);
 P.yaw=roaming()?P.yaw:face(P,B);
 act(P,'strike',d);P.special=null;P.scored=false;P.flight=0;
 Object.assign(P,{type,from,wind:w,damage,break:post,lunge:dl,reach,swingIndex:0,arcTime:-w,stroke:resolvePose(P)});
 skillSetup(type);kataBegin(type);
 if(type==='riposte'){speak('shout',false);P.inv=d;B.dur=max(B.dur,B.t+.62)}
 if(type==='blink'){P.inv=.21;wave(P.pos,ice,1.72);sfx('dash')}
 if(type==='dawn'){P.inv=d;slow=0;wave(P.pos,amber,3);speak('final',false);sfx('change')}
 if(cost){P.comboT=0;note(strokeNames[type]||({blink:'踏 影',tide:'潮 生',dawn:'长 夜 尽'})[type],.64)}
}
function strikeUpdate(dt,aim){
 let a=P,t=a.t,ult=a.type==='dawn',blink=a.type==='blink',idx=a.swingIndex;
 if(ult&&idx<4&&t>a.wind+.061){
  idx=++a.swingIndex;a.done=false;a.scored=false;a.whoosh=false;a.wind=chainHits[idx][0];a.damage=idx===4?89:29;a.break=idx===4?49:9
 }
 if(!roaming()&&(t<a.wind-.023||ult))a.yaw+=turn(a.yaw,aim)*min(dt*23,1);
 let w=ult?chainHits[0][0]:a.wind;
 let travel=x=>smooth((x/w-.145)/.855);
 let l=a.lunge*(travel(t)-travel(t-dt));
 if(ult&&t>w&&t<a.wind)l+=dt*3.6;
 if(!roaming())l=clamp(l,0,max(0,dist()-1.29));
 slide(a,a.yaw,l);
 if((blink||ult||a.type==='counter'||a.type==='wheel')&&t<a.wind+.087&&(!a.afterAt||elapsed-a.afterAt>.043)){
  ghosts.push({skin:'hero',mats:a.mats,life:.336});a.afterAt=elapsed
 }
 if(!a.whoosh&&t>a.wind-.104){
  a.whoosh=true;sfx(ult&&idx<4?'dash':a.type==='tide'?'shot':['heavy','eclipse'].includes(a.type)||ult?'crush':'swing')
 }
 if(!a.done&&t>=a.wind){
  a.done=true;
  inkStartHit();
  let color=arts[a.type][8],big=['heavy','eclipse','tide'].includes(a.type)||ult&&idx===4;
  if(big||blink||ult)wave(a.pos,color,big?3.25:1.83,.37);
  if(a.type==='counter'){wave(a.pos,seaFoam,3.39,.35);burst(a.heart,seaFoam,19,.77)}
  if(big){shake=.069;burst(plus(a.pos,[-sin(aim),.15,-cos(aim)]),color,32,.87)}
  if(ult&&idx===4){flash=.27;shake=.13;sfx('boom')}
  sweepTargets()
 }
}
function slashFX(o){
 let isMe=o===P,style=isMe?arts[o.type]:null,t=o.t-o.wind;
 if(!style&&isMe||!isMe&&o.fade>.7||o.type==='stillWater')return;
 let c=isMe?style[8]:o.unblock?ruby:o.color;
 let boost=isMe&&o.type==='surge',flat=isMe&&(o.type==='sweep'||boost&&o.swingIndex!==2);
 if(boost)c=[seaFoam,whiteFire,sunGold][o.swingIndex];
 if(t<-.112||t>.256)return;
 let total=(t+.112)/.368,alpha=sin(total*PI),s=o.size;
 let vertical=['lark','eclipse','lance'].includes(o.stroke),rev=['silk','storm'].includes(o.stroke)?-1:1;
 let broad=['wheel','storm','draw'].includes(o.stroke),ranged=o.type==='tide'||o.type==='imprint';
 let span=flat?(boost?5.79:3.74):broad?4.39:3.23,ang=o.yaw;
 let head=smooth((t+.111)/.224)*span,tail=span*smooth((t+.049)/.297);
 let size=(flat?(boost?4.14:3.1):boost?3.38:ranged?3.78:broad?2.81:2.31)*s*(.95+total*.17);
 let advance=ranged?clamp((t+.105)*87,0,10):0;
 let center=plus(o.pos,[-sin(ang)*advance,1.14*s+(isMe?o.flight||0:0),-cos(ang)*advance]);
 let matx=chain(move(...center),ry(ang),rz(flat?rev*.069:vertical?(o.stroke==='lark'?1.14:-1.27):rev*(o.stroke==='storm'?.58:-.22)));
 const path=(x,k,h=0)=>{let a=rev*(mix(tail,head,x)-span*.5)*(ranged?.56:1);return xf(matx,k*size*sin(a),h+.04*cos(5*a),-size*k*cos(a))};
 for(let i=0;i<37;i++){
  let u=i/37,v=(i+1)/37,L=alpha*pow(sin(PI*u),.54),R=alpha*pow(max(0,sin(PI*v)),.54);
  if(boost){
   for(let j of [-1,1])ribbon(path(u,1.05,.146*j),path(u,1.088,.143*j),path(v,1.088,.143*j),path(v,1.05,.146*j),j>0?seaFoam:whiteFire,L*.82,R*.82)
  }
  for(let [a,b,col,p,h] of [[.64,1,c,.82,0],[.966,1.008,pale,1.29,0],[1.044,1.056,c,.89,.046],[.837,.854,pale,.52,-.076]]){
   ribbon(path(u,a,h),path(u,b,h),path(v,b,h),path(v,a,h),col,L*p,R*p)
  }
 }
 glow(path(.75,1),.79,c,alpha*.72)
}

