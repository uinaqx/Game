// One living subject per habitat. The numbers used by the album are stable
// across all save slots. Only a small local preview is stored with the album.
const FieldGuide=(()=>{
 const habitats=[
  [0,'归笺鹭',[7.46,3.641,-7.61],1.053,2.12,0,
   '朱门东侧，抬头找一封迎风摆动的信。','纸鹭飞得低，翅尖时常擦过灯穗。每逢风停，它把喙里的信往里送一送，免得朱印沾上露水。'],
  [3,'照水鲤',[6.215,1.961,-7.847],1.167,2.361,31,
   '院子东北角，两条鱼在蓝晶石前绕圈。','金鲤翻身，青鲤总慢一摆尾。守院人把两面听水镜分送两岸，从此两头的孩子都说，自己那条先动。'],
  [7,'拾红鹿',[-8.21,0,-7.697],1.122,1.653,-112,
   '往西北走，留意低枝下的白斑。','小鹿拿角尖去够枝头的红果，回回带下一把叶子。等它低头去拣，背上便又多了几片秋天。'],
  [18,'听贝獭',[1.16,0,-9.684],1.106,1.239,153,
   '北门前有根缠着三圈旧绳的系缆桩。','它把贝壳捧到耳边，一连听上好几回。船匠说是在挑珍珠。我见它扔了两颗，独独留着那片空壳。'],
  [22,'巡星鳐',[7.611,5.424,-7.93],1.169,3.289,0,
   '平定星轨台后，从钟旁仰望东北方。','暮色里，鳐翼下的小星挨次掠过钟楼。最后一颗拖得最久，正好补上这座钟慢的半拍。'],
  [25,'霁青蝶',[.479,0,-9.726],1.119,1.697,0,
   '沿北门方向找一只开着小白花的瓷瓶。','这群蝶爱停在开了片的瓷器上。双翅合拢，翅脉同釉面的细纹接起来，远看倒像瓶口又生出一簇花。'],
  [35,'寄信蟹',[3.762,0,-9.616],1.344,1.128,157,
   '看北面红珊瑚底下，有只螺壳横着走。','信封系在壳外，夜里借珍珠的光认路。一遇见收信的人，它便躲进壳里，等脚步声远了才伸出两只眼。'],
  [46,'摇灯龟',[5.651,2.922,-8.353],1.166,2.11,0,
   '渡口东北，沿着白珊瑚往上看。','水面上来一只纸船，它就游到船底下，放慢两只前鳍。灯光从纸背透出来，船肚里藏的小字也能读了。']
 ].map(([isle,name,offset,size,radius,yaw,hint,note],id)=>{
  const pos=plus(centre(isle),offset);
  return {id,isle,name,pos,size,radius,hint,note,base:chain(move(...pos),ry(yaw*PI/180),scale(size))}
 });
 const byIsle=new Map(habitats.map(v=>[v.isle,v]));
 const key='fauna.mask.1',all=(1<<habitats.length)-1;
 const thumbKey=id=>'ashmoon.fauna.photo.'+id;
 let marks=Math.floor(setting(key,0,0,all));
 const known=id=>(marks&(1<<id))!==0;
 const tally=()=>habitats.reduce((n,h)=>n+Number(known(h.id)),0);
 function local(){
  if(!roaming()||reel||rain||courier||mode==='panorama'||zone===22&&!held(22))return null;
  return byIsle.get(zone)
 }
 // Land animals sit in small clearings away from roads and interactions.
 function clear(pt){
  const h=local();
  if(!h||mode!=='play')return;
  const r=({7:1.26,18:.927,25:.858})[zone];
  if(!r)return;
  const x=pt[0]-h.pos[0],z=pt[2]-h.pos[2],d=hypot(x,z);
  if(d<r){
   pt[0]=h.pos[0]+(d?x*r/d:0);pt[2]=h.pos[2]+(d?z*r/d:r)
  }
 }

 // All poses and the visibility marks below use the same bone transforms.
 // Positive Y is up. A swimming or flying creature faces local -Z.
 const sides=[[-1,'L'],[1,'R']];
 function pose(h){
  const t=elapsed,T=h.base,id=h.id;
  const parts=[],props=[],centres=[],rig={};
  const at=(name,m)=>{
   parts.push(['fg_'+name,m]);rig[name]=m;return m
  };
  const root=(name,...m)=>at(name,chain(T,...m));
  function joint(name,...transforms){
   const {p,parent}=meshes['fg_'+name];
   return at(name,chain(rig[parent.slice(3)],move(...p),...transforms))
  }
  const mark=(m,x=0,y=0,z=0)=>centres.push(xf(m,x,y,z));
  function orbit(name,u,x,z,y,pitch,bank){
   const yaw=atan2(x*sin(u),-z*cos(u));
   return root(name,move(x*cos(u),y,z*sin(u)),ry(yaw),rx(pitch),rz(bank))
  }
  const near=smooth((3.46-rangeXZ(P.pos,h.pos))/2.14);
  if(id===0){
   const u=t*.839+.061,b=t*5.761+.173*sin(t*.76);
   const m=orbit('egret',u,1.651,1.088,.417*sin(2*u)+.093*cos(b),.089*sin(b)-.117*sin(u),.212+.116*sin(u));
   mark(m);
   joint('egretNeck',ry(.159*sin(u)),rx(.081*cos(b-.61)));
   joint('egretHead',rx(-.057*cos(b-.61)),ry(.217*sin(1.623*t)));
   joint('egretNote',rx(.261+.097*sin(b)),rz(-.202+.148*cos(u*3)));
   for(const [s,tag] of sides){
    joint('egretWing'+tag,rz(s*(.116+.658*sin(b))),ry(s*.082*cos(b)));
    joint('egretFan'+tag,rz(s*(.298*sin(b-.863)-.128)),ry(-s*(.125+.151*cos(b-.372))))
   }
  }else if(id===1){
   for(const [index,name] of ['amber','mist'].entries()){
    const u=t*.822+index*PI,b=t*5.08+index*1.746;
    const m=orbit(name,u,.962,.618,.452*sin(u)+.171*sin(2*u)+near*.86,.419*cos(u)+.098*cos(b),.149*sin(b)+.18);
    mark(m,0,0,-.067);
    joint(name+'Tail',ry(.391*sin(b-.42)),rx(.137*cos(b)));
    joint(name+'Silk',ry(.533*sin(b-1.147)),rx(.199*cos(b-.632)));
    for(const [s,tag] of sides)joint(name+'Fin'+tag,rz(s*(.282*sin(b)+.107)),ry(-s*.21*cos(b)))
   }
  }else if(id===2){
   const graze=(1-near)*smooth((cos(t*.849)+.177)*1.54);
   const m=root('fawn',move());
   joint('fawnNeck',ry(.134*sin(t*1.534)),rx(-.094-.986*graze+.053*sin(t*2.64)));
   const head=joint('fawnHead',rx(.067-.43*graze+.051*sin(7.452*t)),ry(-.112+.321*sin(t*.743)-near*.21),rz(.074*sin(t*1.23)));
   mark(head,0,0,-.092);mark(m,0,.854,-.11);
   for(const [s,tag] of sides){
    const flick=sin(18.18*t+s)*smooth((cos(2.99*t+.741*s)-.614)*2.61);
    joint('fawnEar'+tag,rz(s*(.173+.16*sin(2.26*t+s)+.264*flick)),ry(.39*flick))
   }
   joint('fawnTail',ry(.566*sin(5.334*t)),rx(.123*cos(2.32*t)))
  }else if(id===3){
   props.push(['fg_bollard',T]);
   const listen=smooth((.271+sin(1.238*t))*.891);
   root('otter',move(...meshes.fg_otter.p),ry(.113*cos(t)),rx(-.059+.029*sin(t*2.8)));
   const head=joint('otterHead',ry(.13*sin(t*1.7)+.23*listen),rz(.24*listen+.059*sin(t*1.186)),rx(-.175*(1-listen)));
   mark(head);mark(rig.otter,0,.286,0);
   joint('otterTail',ry(.319*cos(t*3.86)));
   // The otter cups the shell between both paws, then lifts it to one ear.
   const clasp=chain(move(-.181*listen,.304+.119*listen+.013*sin(3*t),-.273+.056*listen),ry(.251*listen),rx(.184*listen),rz(-.42*listen));
   at('shell',mat(rig.otter,clasp));
   for(const [side,tag] of sides){
    const name='otterPaw'+tag,shoulder=meshes['fg_'+name].p;
    const end=xf(clasp,.12*side,0,-.037),paw=legFrame(shoulder,end,0);
    const stretch=hypot(...sub(end,shoulder))/.241;
    for(let k=4;k<=6;k++)paw[k]*=stretch;
    at(name,mat(rig.otter,paw))
   }
   joint('shellLid',rx(.318+.722*listen+.209*sin(t*4.63)))
  }else if(id===4){
   const u=t*.303+1.137,b=t*2.362;
   const m=orbit('ray',u,2.66,1.793,.329*sin(b)+.641*cos(2*u),.084*cos(b)-.077*sin(2*u),.26*sin(u+.31));
   mark(m);
   for(const [s,tag] of sides){
    joint('rayWing'+tag,rz(s*(.059+.407*sin(b))),ry(-s*.041*sin(b-.257)));
    joint('rayTip'+tag,rz(s*(.486*sin(b-.735)-.123)))
   }
   for(let j=0;j<5;j++)joint('rayTail'+j,ry(-.124+.214*sin(b-j*.678)),rx(.213*cos(b-j*.644)-.021))
  }else if(id===5){
   props.push(['fg_jar',T]);
   for(let j=0;j<6;j++){
    const u=t*(.726+.067*j)+j*2.343,b=t*(9.374+j*.417)+j;
    const drink=j===0?smooth((1.043-cos(t*1.286))*.431):0;
    const r=.826+.214*cos(t*1.32+j)+.048*j;
    const y=1.639+.532*sin(u*1.331+j)+.096*cos(b*.45);
    const m=root('moth',move(mix(r*cos(u),0,drink),mix(y,.996,drink),mix(.819*r*sin(u),-.366,drink)),ry(PI-u),rx(-.534+.254*sin(u)),rz(.189*sin(b*.55)),scale(j===0?1.103:.721+.175*cos(3.54*j)));
    mark(m);
    for(const [s,tag] of sides)joint('mothWing'+tag,rz(s*(.562+(.737-.332*drink)*sin(b))))
   }
  }else if(id===6){
   const arc=.826*t+.76,travel=.962*sin(arc),beat=travel*24.33;
   const pause=1-abs(cos(arc)),skitter=sin(beat);
   const m=root('runner',move(travel,.221+.014*abs(skitter),.081*cos(arc)+near*.796),ry(-.221*cos(t*1.46)),rz(skitter*.029));
   const shell=joint('spiral',ry(.083*sin(t*1.602)),rz(-.091+.058*cos(beat)));
   mark(shell,0,.056,0);mark(m,0,.041,-.155);
   for(const [s,tag] of sides){
    joint('runnerClaw'+tag,ry(s*(.162+.224*sin(t*3.67))),rx(.192*skitter*s+.391*pause*(1+sin(t*7.3))));
    for(let j=0;j<3;j++){
     const n=tag+j,lift=max(0,sin(beat+j*PI+(s<0?PI:0)));
     joint('runner'+n,rz(s*.383*lift),ry(-s*.229*cos(beat+j*PI)));
     joint('runnerToe'+n,rz(-s*.248*lift))
    }
   }
  }else{
   const u=t*.349+.494,b=t*2.226;
   const m=orbit('turtle',u,2.201,1.518,.247*sin(2*u)+.107*sin(b)+.713*near,.072*cos(b),.106*sin(u*2));
   mark(m);
   const head=joint('turtleHead',ry(-.287+.246*sin(t*1.831)),rx(-.081+.103*sin(b-.347)));
   mark(head,0,.131,-.378);
   joint('lantern',rz(.039*cos(t*3.235)),rx(.041*cos(b)));
   for(const [s,tag] of sides){
    joint('turtleFin'+tag,rz(s*(.485*sin(b)-.124)),ry(s*.387*cos(b)),rx(.193*cos(b-.71)));
    joint('turtleBack'+tag,rz(s*.147*sin(b-.816)),ry(s*.19*cos(b-.483)))
   }
  }
  const point=mul(centres.reduce(plus),1/centres.length);
  return {parts,props,centres,point}
 }

 let imageState=null;
 function draw(depth,mir){
  if(!depth&&mir>0)imageState=null;
  const h=local();
  if(!h)return;
  const dist=rangeXZ(camera.p,h.pos);
  if(dist>(depth?22:mir<0?19:lightweight&&mode!=='photo'?28:48))return;
  if(!h.state||h.t!==elapsed||h.px!==P.pos[0]||h.pz!==P.pos[2]){
   h.state=pose(h);h.t=elapsed;h.px=P.pos[0];h.pz=P.pos[2]
  }
  const s=h.state,r=h.radius;
  if(!depth&&dot(sub(s.point,camera.p),camF)<-r)return;
  const vp=depth?lightM:mir>0?VP:mat(VP,[1,0,0,0,0,-1,0,0,0,0,1,0,0,2*lands[zone][1],0,1]);
  if(!inFrustum([...s.point,r,r,r],clipPlanes(vp)))return;
  const fromEye=sub(s.point,camera.p),range=hypot(...fromEye);
  if(range<.201*r)return;
  let fade=0;
  if(!depth&&mode!=='photo'){
   const view=sub(P.pos,camera.p);view[1]+=1.196;
   const k=dot(fromEye,view)/max(.01,dot(view,view));
   if(k>0&&k<.944){
    fade=smooth((r*.664+.33-hypot(...sub(fromEye,mul(view,k))))/.481);
    if(fade>=.99)return
   }
  }
  f1('wardrobe',0);f1('actor',1);
  if(fade)f1('fade',fade);
  for(const [id,T] of s.props)drawMesh(id,T);
  // The shader reserves a distinct alpha value for wildlife. A covered
  // subject leaves no mark in the final colour buffer, even in a mixed shot.
  f1('actor',1.25);
  for(const [id,T] of s.parts)scheduleMesh(id,T,false);
  flushInstances();f1('actor',0);
  if(fade)f1('fade',0);
  if(!depth&&mir>0&&mode==='photo')imageState={h,s}
 }

 // Read only a 160 × 96 copy of the wildlife plate, after the camera stops
 // or synchronously for an actual shutter press. Cost stays fixed at 4K.
 const sw=160,sh=96,buffer=new Uint8Array(sw*sh*4);
 let sampleRT=null,settling=null,pending=null;
 function samplePlate(){
  const read=gpu.getParameter(gpu.READ_FRAMEBUFFER_BINDING),draw=gpu.getParameter(gpu.DRAW_FRAMEBUFFER_BINDING);
  try{
   if(!sampleRT){
    const texture=gpu.getParameter(gpu.TEXTURE_BINDING_2D);
    sampleRT=rt(sw,sh,false);
    gpu.bindTexture(gpu.TEXTURE_2D,texture)
   }
   gpu.bindFramebuffer(gpu.READ_FRAMEBUFFER,mainRT.fb);
   gpu.bindFramebuffer(gpu.DRAW_FRAMEBUFFER,sampleRT.fb);
   gpu.blitFramebuffer(0,0,W,H,0,0,sw,sh,gpu.COLOR_BUFFER_BIT,gpu.NEAREST);
   gpu.bindFramebuffer(gpu.READ_FRAMEBUFFER,sampleRT.fb);
   gpu.readPixels(0,0,sw,sh,gpu.RGBA,gpu.UNSIGNED_BYTE,buffer)
  }finally{
   gpu.bindFramebuffer(gpu.READ_FRAMEBUFFER,read);gpu.bindFramebuffer(gpu.DRAW_FRAMEBUFFER,draw)
  }
 }
 function project(pt){
  const depth=dot(sub(pt,camera.p),camF);
  if(depth<=.055)return null;
  const clip=xf(VP,...pt);
  return [.5+.5*clip[0]/depth,.5+.5*clip[1]/depth,depth]
 }
 function composition({h,s},at){
  samplePlate();
  let count=0,x0=sw,x1=-1,y0=sh,y1=-1,hits=0;
  const anchors=s.centres.map(project);
  const tolerance=clamp(.087*h.radius/(at[2]*camera.fov),.018,.068);
  for(let k=3;k<buffer.length;k+=4){
   if(abs(buffer[k]-96)>1)continue;
   const j=k>>2,x=j%sw,y=Math.floor(j/sw);
   count++;x0=min(x0,x);x1=max(x1,x);y0=min(y0,y);y1=max(y1,y);
   for(let i=0;i<anchors.length;i++){
    const p=anchors[i];
    if(p&&abs((x+.5)/sw-p[0])<tolerance/aspect&&abs((y+.5)/sh-p[1])<tolerance)hits|=1<<i
   }
  }
  if(!count||!hits)return 'blocked';
  const w=(x1-x0+1)/sw,t=(y1-y0+1)/sh;
  if(x0<=0||y0<=0||x1>=sw-1||y1>=sh-1||w>.907||t>.943)return 'cropped';
  if(count<27||max(w,t)<.136)return 'small';
  if((h.id===1||h.id===2)&&hits!==3||h.id===5&&(hits&(hits-1))===0)return 'blocked';
  return 'ready'
 }
 const prompts={
  small:'再靠近些，或缩小视角',cropped:'往后拉，给边缘留些空隙',
  blocked:'有遮挡，试着横移或隐去人物',pending:'稍停一下，等它入画'
 };
 function notice(h,state){
  let panel=$('fieldNotice');
  if(!panel){
   panel=document.createElement('div');panel.id='fieldNotice';panel.setAttribute('aria-live','polite');
   $('lens').appendChild(panel)
  }
  panel.hidden=!h||lens.hide||lens.saving;
  if(panel.hidden)return;
  const ready=state==='ready';
  const text=ready?(isPad?'A':'Enter')+(known(h.id)?' 保存并更新图录':' 保存并收录'):prompts[state]||h.hint;
  let bearing='';
  if(state==='search'){
   const v=sub(h.state?.point||h.pos,camera.p),x=dot(v,camRight),y=dot(v,camUp);
   bearing=dot(v,camF)<0?'转向身后':abs(x)>abs(y)?x<0?'向左看':'向右看':y<0?'向下看':'抬头看'
  }
  const code=h.id+'-'+state+'-'+tally()+'-'+isPad+bearing;
  if(panel.dataset.code===code)return;
  panel.dataset.code=code;panel.dataset.state=state;
  panel.innerHTML=(ready?'<strong>入镜</strong>':'')+'<div>'+(ready?'':travelGlyph('tide'))+'<b>'+h.name+'</b>'+(bearing?'<span>'+bearing+'</span>':'')+'<em>'+tally()+' / '+habitats.length+'</em></div><small>'+text+'</small>'
 }
 function preview(){
  try{
   const pic=document.createElement('canvas'),ratio=min(1,448/W,280/H);
   pic.width=max(1,Math.round(W*ratio));pic.height=max(1,Math.round(H*ratio));
   const paint=pic.getContext('2d',{alpha:false});
   paint.imageSmoothingQuality='high';paint.drawImage(canvas,0,0,pic.width,pic.height);
   const data=pic.toDataURL('image/webp',.79);
   if(data.length<=110000&&data.startsWith('data:image/webp;base64,'))return data
  }catch{}
  return null
 }
 function frame(){
  clearTimeout(settling);
  const h=local(),m=lens,snapshot=imageState;
  if(m.saving)pending=null;
  if(!h||m.hide&&!m.saving||!snapshot||snapshot.h!==h){notice(h,'search');return}
  const p=project(snapshot.s.point);
  if(!p||abs(p[0]-.5)>.369||abs(p[1]-.5)>.386){notice(h,'search');return}
  if(h.radius/(p[2]*camera.fov)<.101){notice(h,'small');return}
  if(m.saving){
   notice(h,'pending');
   if(composition(snapshot,p)==='ready')pending={lens:m,id:h.id,thumb:preview()};
   return
  }
  notice(h,'pending');
  const source=mainRT;
  settling=setTimeout(()=>{
   if(mode==='photo'&&lens===m&&!m.saving&&source===mainRT&&imageState===snapshot&&!gl.isContextLost()){
    notice(h,composition(snapshot,p))
   }
  },170)
 }
 function saved(ok){
  const shot=pending;pending=null;
  if(!ok||!shot||shot.lens!==lens)return;
  const id=shot.id,h=habitats[id],repeat=known(id);
  marks|=Math.floor(setting(key,0,0,all))|(1<<id);
  writeValue('ashmoon.'+key,String(marks));
  if(shot.thumb)writeValue(thumbKey(id),shot.thumb);
  award('fieldLens');if(marks===all)award('fieldAll');
  notice(h,'ready');
  const toast=$('statusToast');
  if(toast&&!toast.hidden)toast.textContent+='　·　'+h.name+(repeat?'图录已更新':'已收录')+'　'+tally()+' / '+habitats.length
 }

 // Original woodcuts for the unphotographed entries. Each one is replaced
 // by a small local copy of the player's own latest successful photograph.
 const prints=[
  ['M8 46L39 35L47 37L56 47L74 42L113 46L91 54L76 53L61 65L37 53L32 46ZM46 44L49 15L59 29L69 45M49 54L93 16L87 39L74 55L67 60Z','M32 46L41 40L48 49L61 61L88 25M82 47L96 50M63 63L95 70M69 65L101 75M24 41V54L34 59L25 65L16 59L24 54','M39 40h2M51 52L66 53L61 61Z'],
  ['M26 49Q6 37 27 23Q61 1 90 44Q104 44 112 23L110 48L118 60Q99 61 87 52Q67 27 43 43ZM102 60Q103 78 80 82Q58 88 39 61Q31 59 22 76L22 61L9 54Q25 49 38 54Q62 75 81 56Z','M48 18Q55 27 49 38M80 60Q76 72 82 82M21 34Q8 42 18 51M98 68Q118 65 109 54M54 42L69 36L78 44L68 44','M32 32h3M93 66h3M69 24L76 20M56 78L62 86'],
  ['M19 47Q37 45 55 46L73 44L83 30L80 19L91 24L98 22L112 33L110 38L96 38L84 55L79 65L84 87L79 87L71 68L65 62L44 61L33 71L29 87L24 87L28 67L25 58L15 40Z','M88 25L84 10L75 7M84 11L89 4M95 27L101 16L112 12M101 16L97 9M96 24L109 19M33 61L41 86H46L42 71M65 62L59 86H64L71 69M97 30h2','M47 50h1M58 53h1M37 53h1M75 8L68 16L78 15ZM108 9L114 6L111 16Z'],
  ['M46 83Q14 91 13 68Q35 79 43 61L47 42C30 25 36 12 48 16Q66 7 83 17C99 10 102 32 87 41L91 58Q99 88 70 88Q59 90 46 83Z','M49 28h1M82 28h1M52 39Q64 45 78 38M65 32v8M56 34L31 34M56 36L32 44M73 35L97 37M77 36L95 43M42 54L59 64M88 53L74 66','M59 32h10L64 36ZM66 73L49 57Q68 42 82 57L66 73M67 55L66 70M56 59L65 70M75 58L68 68'],
  ['M5 16Q31 43 55 34L56 21L65 31L73 18L74 34Q93 43 123 16Q119 48 89 58L66 69L39 55Q17 54 5 16Z','M66 64Q58 80 66 89T89 84M31 37L43 47L56 40L66 55L79 42L91 47L105 34M59 34L65 45L70 34','M29 36h3M42 47h3M54 40h3M65 55h3M77 42h3M91 47h3M103 34h3'],
  ['M64 45C29 2 1 13 24 43L43 55C23 63 30 76 45 76L37 91L55 78L64 57L74 78L91 91L84 76C97 76 106 63 85 55L104 43C127 13 98 2 64 45Z','M64 33V69M64 43L49 26M64 43L79 26M64 54L28 25L43 49L64 57L43 69M64 54L100 25L85 49L64 57L85 69','M35 31h3M90 31h3M49 65L44 59L54 59ZM79 65L74 59L84 59Z'],
  ['M32 61Q25 25 48 19Q72 2 91 24Q104 39 91 59L84 72L43 72ZM40 57L26 50L21 33L15 47L9 38Q2 62 29 64ZM87 58L103 48L107 34L113 46L119 37Q126 62 99 64Z','M37 63L21 65L10 75M40 68L26 73L19 83M47 69L39 76L36 86M91 63L107 65L118 75M88 68L102 73L109 83M81 69L89 76L92 86M55 68V52M74 68V52M41 26L71 40L93 24M56 56Q72 49 75 60','M51 53h5M72 53h5M60 40L65 34L70 40L65 46Z'],
  ['M22 58C6 48 0 65 11 71L26 71Q62 87 106 66L119 60L102 58Q77 27 45 43Q34 46 22 58Z','M25 68L45 88L52 86L54 74M79 72L95 85L98 81L93 69M31 61L97 61M46 47L52 60M74 44L68 60M66 41V18M55 37V21L75 21V37L55 37M52 21L66 12L78 21M65 12V7M13 59h1','M61 26H70V32H61ZM49 55h2M81 55h2M44 70L49 74']
 ];
 const palettes=['#80ccd1','#7fc7bc','#efa46e','#e0b988','#99c1eb','#5bd4bc','#ef997c','#89dccc'];
 function woodcut(id){
  const [shape,lines,accent]=prints[id],tone=palettes[id];
  return '<svg aria-hidden="true" viewBox="0 0 240 132" preserveAspectRatio="xMidYMid slice">'+
   '<circle cx="120" cy="64" r="48" fill="'+tone+'" opacity=".17"/><circle cx="120" cy="64" r="54" stroke="'+tone+'" opacity=".35" fill="none"/>'+
   '<path d="M0 42H53L71 38H23L44 34H83M186 57H240M168 62H220L199 67H240M0 88H67L37 94H91M156 95H211L184 101H240M76 116H163" fill="none" stroke="'+tone+'" opacity=".38" stroke-width=".71"/>'+
   '<g transform="translate(55 12)" fill="#112733" stroke="'+tone+'" stroke-width="1.86" stroke-linejoin="round" stroke-linecap="round">'+
   '<path d="'+shape+'"/><path d="'+lines+'" fill="none"/><path d="'+accent+'" stroke="#f4cc88" fill="#d26138" stroke-width="2.46"/></g></svg>'
 }
 function plate(h){
  const image=known(h.id)&&readValue(thumbKey(h.id));
  return image&&image.length<=110000&&/^data:image\/webp;base64,[a-zA-Z0-9+/]+=*$/.test(image)
   ?'<img alt="'+h.name+'的留影" src="'+image+'">':woodcut(h.id)
 }
 function index(){
  reading.max=2;
  const begin=reading.page*4;
  if(!(reading.field>=begin&&reading.field<begin+4))reading.field=begin;
  const h=habitats[reading.field],seen=known(h.id);
  const follow=quest&&h.isle!==zone;
  const marker=follow?'<button id="fieldPin" onclick="FieldGuide.pin()">'+stamp('map')+(quest.pin===h.isle?'取消追踪':'追踪岛屿')+'</button>':'';
  const label=isPad?'留影时按 X 隐去人物，按 A 保存。':bound('KeyO')+' 取景　·　3 隐去人物　·　Enter 保存';
  folioHeader(label,tally(),habitats.length);
  $('contents').innerHTML='<div id="fieldCollection"><div class="fieldList">'+habitats.slice(begin,begin+4).map(a=>{
    const hot=a.id===h.id,collected=known(a.id);
    return '<button data-track="'+a.id+'" aria-pressed="'+hot+'" onclick="FieldGuide.choose('+a.id+')">'+
     '<i>'+woodcut(a.id)+'</i><span><small>0'+(a.id+1)+'　'+lands[a.isle][4]+'</small><b>'+a.name+'</b></span>'+
     (collected?stamp('camera'):'')+'</button>'
   }).join('')+'</div><section class="fieldLeaf"><div class="fieldArt" data-sighted="'+seen+'">'+plate(h)+'<small>'+(seen?'已收录':'待访')+'</small></div>'+
   '<div class="fieldTitle"><b>'+h.name+'</b><small>'+lands[h.isle][4]+'</small>'+marker+'</div>'+
   '<p>'+(seen?h.note:h.hint)+'</p><small class="fieldClue">'+(seen?h.hint:'让生灵完整入画。镜头停稳，见到「入镜」印后保存。')+'</small></section></div>'
 }
 function choose(i){
  if(reading?.tab!=='fauna'||!habitats[i])return;
  reading.field=i;index();menuOptions();
  select(opts.findIndex(a=>a.dataset.track===String(i)),false);sfx('paper')
 }
 function pin(){
  if(reading?.tab!=='fauna'||!quest)return;
  const h=habitats[reading.field];
  if(quest.pin!==h.isle&&!routeBetween(zone,h.isle).length){reportIO('道路尚未开放，先随主线前行。');return}
  quest.pin=quest.pin===h.isle?-1:h.isle;remember();
  index();menuOptions();select(opts.findIndex(a=>a.id==='fieldPin'),false);
  reportIO(quest.pin===-1?'已取消追踪':'已标记　·　'+lands[h.isle][4])
 }
 return {draw,clear,frame,saved,index,choose,pin,habitats,known,tally}
})();
function drawFieldGuide(depth,mir){FieldGuide.draw(depth,mir)}
function clearFieldGuide(pt){FieldGuide.clear(pt)}
function fieldGuideFrame(){FieldGuide.frame()}
function fieldGuideSaved(ok){FieldGuide.saved(ok)}
function faunaIndex(){FieldGuide.index()}

