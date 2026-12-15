// Traversable kingdom. Island heights, ramps, the atlas and the mesh are generated from one layout.
const [lands,paths,props]=layout,kingKey='ashmoon.drowned.1';
let season=[0,0];
let quest=null,zone=0,duel=false,freeYaw=0,look=-.12,lockTime=0,enterTime=0,navTime=0,axisR=[0,0],mapFrom='play',cachedKing=null;
try{cachedKing=JSON.parse(readValue(kingKey));if(!cachedKing?.seen?.length||!lands[cachedKing.at])cachedKing=null}catch{}
const landscape=()=>!!quest||mode==='menu'||(prevMode==='menu'&&['help','confirm','settings','hunts'].includes(mode));
const roaming=()=>!!quest&&!duel;
const centre=i=>lands[i].slice(0,3);
const rangeXZ=(a,b)=>hypot(a[0]-b[0],a[2]-b[2]);
const camp=i=>plus(centre(i),[-2,0,2.3]),loot=i=>plus(centre(i),[0,0,-3]);
const held=(i)=>quest?.cleared.includes(i),seals=()=>Number(held(4))+Number(held(8));
const isLocked=(a,b)=>seals()<2&&((a===10&&b===11)||([14,15].includes(a)&&b===12));
const roads=paths.map(([i,j])=>{
 let a=centre(i),b=centre(j),L=rangeXZ(a,b),v=[(b[0]-a[0])/L,0,(b[2]-a[2])/L],lo=lands[i][3]-.82,hi=L-lands[j][3]+.82;
 return {i,j,a,b,L,v,lo,hi}
});
let scenery=props.map(([id,x,y,z,s,yaw,far,r])=>{
 let p=[x,y,z],T=chain(move(...p),ry(yaw),scale(s)),road=id.startsWith('road');
 if(road||id.startsWith('inset')){
  let [i,j]=id.slice(road?4:5).split('_').map(Number);
  p=mul(plus(centre(i),centre(j)),.5);r=rangeXZ(centre(i),centre(j))*.6
 }
 return {id,p,T,r,far,road}
});
// Precompute bounds from the actual export. The reflection and shadow
// cameras each get their own frustum, including casters behind the player.
function measureScenery(data){
 const vertices=new DataView(data.buffer,data.byteOffset,data.byteLength),boxes=new Map();
 for(let obj of scenery){
  const {id,T}=obj;
  if(!boxes.has(id)){
   let mesh=meshes[id],end=(mesh.start+mesh.n)*20;
   let low=[Infinity,Infinity,Infinity],high=[-Infinity,-Infinity,-Infinity];
   for(let offset=mesh.start*20;offset<end;offset+=20)
    for(let j=0;j<3;j++){
     let x=vertices.getFloat32(offset+4*j,true);
     low[j]=min(low[j],x);high[j]=max(high[j],x)
    }
   // Allow cloth, leaves, rotating wheels, pendants and suspended islands to move.
   const pad={drape:13,lantern:1,monolith:2,wheel:1,moonShrine:2,bellRock:2,banner:1.5}[id]||.55;
   boxes.set(id,[mul(plus(low,high),.5),mul(sub(high,low),.5).map(v=>v+pad)])
  }
  const [local,extent]=boxes.get(id);
  let box=xf(T,...local);
  for(let j=0;j<3;j++)box.push(abs(T[j])*extent[0]+abs(T[j+4])*extent[1]+abs(T[j+8])*extent[2]);
  obj.box=box
 }
}
function clipPlanes(m){
 const planes=[];
 for(let i=0;i<3;i++)for(let s of [-1,1]){
  const a=m[3]+s*m[i],b=m[7]+s*m[4+i],c=m[11]+s*m[8+i];
  planes.push([a,b,c,m[15]+s*m[12+i],abs(a),abs(b),abs(c)])
 }
 return planes
}
function inFrustum(b,planes){
 for(let i=0;i<6;i++){
  const f=planes[i];
  if(f[0]*b[0]+f[1]*b[1]+f[2]*b[2]+f[3]+f[4]*b[3]+f[5]*b[4]+f[6]*b[5]<0)return false
 }
 return true
}
function drawKingdom(depth,mir,vp){
 const planes=clipPlanes(vp);
 let eye=camera.p;
 for(let {id,p,T,r,far,road,box} of scenery){
  let dx=p[0]-eye[0],dz=p[2]-eye[2],d2=dx*dx+dz*dz;
  if(mode==='panorama'&&id==='lantern')continue;
  if(mode==='panorama'&&(id==='meadow'||id==='banner'||id==='maple'))far=210;
  if(d2>far*far||mir<0&&d2>(75+r)**2)continue;
  if(depth&&!beamLevel&&d2>(28+r)**2)continue;
  if(!inFrustum(box,planes))continue;
  if(!depth){
   let front=dx*camF[0]+dz*camF[2];
   if(front< -r)continue;
   if(mode!=='panorama'&&Math.abs(camera.pitch)<.61&&Math.abs(camera.roll)<.4&&['inkPine','gallery','moonShrine','votive','bellRock','chapel','maple','meadow'].includes(id)){
    // Generous side margin for the parry camera roll and the mirrored pass.
    let aperture=camera.fov*aspect*1.5,side=Math.abs(dx*cos(camera.yaw)-dz*sin(camera.yaw));
    if(side>(max(0,front)+r+.91*Math.abs(p[1]-eye[1]))*aperture+1.83*r)continue
   }
  }
  if(id==='treasure'&&quest&&quest.taken.some(i=>rangeXZ(loot(i),p)<1))continue;
  if(id==='moonShrine'||id==='bellRock'){
   let rock=id==='bellRock',y=rock?1.05*sin(elapsed*.79+p[2]):sin(elapsed*.424+p[0])*.61;
   drawMesh(id,mat(move(0,y,0),T));continue
  }
  let dynamic=id==='wheel'?mat(T,rz(elapsed*.072)):id==='monolith'?chain(T,move(0,sin(elapsed*.61+p[0])*.78,0),ry(elapsed*.087)):id==='lantern'?mat(T,move(.27*sin(elapsed+p[0]),.48*sin(elapsed*1.57+p[2]),0)):T;
  drawMesh(id,dynamic)
 }
}
const litPosts=scenery.filter(s=>s.id==='sconce');
function scenicFX(){
 if(mode==='panorama')return;
 for(let light of litPosts){
  let p=light.p,d=rangeXZ(camera.p,p);
  if(d>35||d<3.6||dot(sub(p,camera.p),camF)<0)continue;
  let q=plus(p,[0,1.34,0]),k=1-smooth((d-21)/14);
  glow(q,.88+.055*sin(elapsed*4.72+p[0]*2+p[2]),amber,.67*k);glow(q,.27,pale,.687*k)
 }
 for(let i=0;i<lands.length;i++){
  let kind=lands[i][6],fire=kind==='fire'||kind==='gate';
  if(!fire&&(!['relic','flask'].includes(kind)||quest?.taken.includes(i)))continue;
  let p=fire?camp(i):loot(i),d=rangeXZ(p,P.pos);
  if(d>105)continue;
  let c=fire?amber:ice;
  glow(plus(p,[0,1.4,0]),2.5,c,.68+.1*sin(elapsed*5));
  glow(plus(p,[0,1.22,0]),.89,pale,1.2,.36);
  for(let j=0;j<23;j++){
   let t=(elapsed*.65+j*.321)%1,a=j*12.71+t*1.39;
   glow(plus(p,[sin(a)*.47*t,.63+t*2.79,cos(a)*.47*t]),.105,c,1-t)
  }
 }
 if(!quest)return;
 for(let rd of roads)if(isLocked(rd.i,rd.j)){
  let p=plus(rd.a,mul(rd.v,rd.lo-1.35));
  if(rangeXZ(p,P.pos)>88)continue;
  for(let j=-28;j<=28;j++){
   let h=2.5+sin(j*.49+elapsed*2)*.36+1.2*(j/28)**4;
   let o=plus(p,[rd.v[2]*j*.136,h,-rd.v[0]*j*.136]);
   quad(o,[-rd.v[2]*.078,0,rd.v[0]*.078],[0,h,0],ruby,.28+.28*cos(j*1.197))
  }
  glow(plus(p,[0,2.7,0]),4,ruby,.68)
 }
 if(quest.loss){
  let p=quest.loss.pos;
  glow(plus(p,[0,1,0]),2,ruby,1,.5);glow(plus(p,[0,.72,0]),.73,amber,1.8)
 }
}
function worldStep(a,yaw,dl){
 const pt=a.pos,x=pt[0]-sin(yaw)*dl,z=pt[2]-cos(yaw)*dl;
 if(duel&&bridge){bridgeClip(pt,x,z);return}
 let nearest=1e7,clX=x,clZ=z,h=pt[1],next=zone;
 function test(cx,cz,r,y,i){
  let dx=x-cx,dz=z-cz,d=hypot(dx,dz),err=max(0,d-r);
  if(err>=nearest)return;
  nearest=err;clX=x-dx*err/(d||1);clZ=z-dz*err/(d||1);h=y;next=i
 }
 if(duel){
  let [X,Y,Z,R]=lands[zone];
  test(X,Z,R-1.24,Y,zone)
 }else{
  for(let i=0;i<lands.length;i++){
   let [X,Y,Z,R]=lands[i];
   test(X,Z,R-.74,Y,i)
  }
  if(nearest>0)for(let {a,b,i,j,L,lo,hi,v} of roads){
   let lock=isLocked(i,j),along=clamp((x-a[0])*v[0]+(z-a[2])*v[2],lo-2,lock?lo-.65:hi+2);
   if(lock&&along>=lo-.65&&hypot(x-a[0]-v[0]*along,z-a[2]-v[2]*along)<4.1&&noticeT<=0)note('王门封锁　·　收集东西两枚王印',1.5);
   test(a[0]+v[0]*along,a[2]+v[2]*along,3.34,mix(a[1],b[1],clamp((along-lo)/(hi-lo))),along<L/2?i:j)
  }
 }
 pt[0]=clX;pt[1]=h;pt[2]=clZ;
 if(a===P&&next!==zone){zone=next;prepareFoe()}
}
function prepareFoe(){
 let d=lands[zone],f=foes[d[5]];
 if(f&&!held(zone)){
  let boss=d[6]==='boss',elite=d[6]==='elite';
  stage=d[5];
  B=actor(boss&&f.form?f.form:f.skin,centre(zone),PI,boss?f.scale:elite?1.44:1.17,boss?[472,633,1470][stage]:elite?389:zone===9||zone===15?212:148,f.color);
  B.label=boss?f.name:({2:'白潮巡卫',6:'殉花舞者',9:'守墓骑士',11:'狱主 · 寂',15:'蔷薇侍从'})[zone];
  B.wait=.5;B.named=boss;B.rank=elite?1:boss?2:0
 }else{B=actor('sentinel',plus(centre(zone),[0,-26,-60]),PI,1,1,ice);B.fade=1;stage=d[7]}
 setupGroup()
}
function remember(){
 if(!quest)return;
 Object.assign(quest,{stats:{...stats},clock,respawns,bonus:bonus.slice()});
 cachedKing=JSON.parse(JSON.stringify(quest));writeValue(kingKey,JSON.stringify(quest))
}
function openKing(resume=false){
 hunt=null;
 quest=resume&&cachedKing?JSON.parse(JSON.stringify(cachedKing)):{at:0,seen:[0],fires:[0],cleared:[],taken:[],souls:0,spent:0,level:0,power:0,stats:{parries:0,hits:0,ripostes:0,dodges:0},clock:0,respawns:0,bonus:[],loss:null};
 quest.patrols??=[];
 ({clock,respawns}=quest);stats={...quest.stats};bonus=quest.bonus.slice();streak=0;
 arrive(quest.at);if(!resume)speak('wake')
}
function arrive(i){
 zone=i;quest.at=i;duel=false;mode='play';freeYaw=0;look=i===0?-.043:-.119;lockTime=0;
 spawn(lands[i][7]);season=[+(stage===0),+(stage===1)];opening=0;enterTime=3;navTime=0;
 P.maxhp=P.hp=P.ghost=110+quest.level*14;P.pos=plus(centre(i),[0,0,i===0?6.4:3.5]);P.fire=50;
 P.pots=quest.taken.includes(5)?4:3;prepareFoe();pose(P,false);cameraStep(0,true);
 remember();uiMode();sfx('rest')
}
function tour(dt){
 if(!quest)return;
 let k=1-exp(-dt*1.3);
 for(let j=0;j<2;j++)season[j]=mix(season[j],+(lands[zone][7]===j),k);
 if(duel)return;
 let d=lands[zone],r=rangeXZ(P.pos,d);
 if(r<d[3]-.9&&!quest.seen.includes(zone)){
  quest.seen.push(zone);enterTime=2.69;
  if(zone===1)speak('fork');
  if(zone===5)speak('tower');
  if(d[6]==='fire'||d[6]==='gate'){
   quest.at=zone;quest.fires.push(zone);note('余火已点燃　·　重生点已更新',2.4);sfx('rest')
  }
  remember()
 }
 if(quest.loss&&rangeXZ(P.pos,quest.loss.pos)<2.67){
  quest.souls+=quest.loss.n;note('取回 '+quest.loss.n+' 残烬',1.45);quest.loss=null;sfx('rest');remember()
 }
 if(detectPatrol())return;
 if(B.fade===0&&r<d[3]-1.43){
  duel=true;guideT=quest.cleared.length<2?10:0;lockTime=0;theta=face(P,B);P.st=100;P.comboT=0;
  P.fire=max(P.fire,30);for(let foe of roster)foe.yaw=face(foe,P);
  if(B.named)speak(['west','east','king'][stage]);else note('已锁定　·　'+B.label,1.5)
 }
}
function afterDuel(){
 if(!P.hp){
  quest.loss=quest.souls?{n:quest.souls,pos:P.pos.slice()}:null;quest.souls=0;mode='death';remember();uiMode();return
 }
 let won=B.named,amount=packWorth,wasBridge=bridge;
 if(bridge){quest.patrols.push(bridge.n);bridge=null}
 else {quest.cleared.push(zone)}
 quest.souls+=amount;P.hp=min(P.maxhp,P.hp+(won?100:33));P.st=100;
 P.inv=0;P.special=null;P.flight=0;act(P,'idle');duel=false;freeYaw=camera.yaw;look=-.16;enterTime=0;closing=0;camRigReset();
 prepareFoe();remember();note((won?'王印入手':'余火归还')+'　·　获得 '+amount+' 残烬',2.76);
 if(zone===13&&!wasBridge){mode='victory';speak('win');uiMode();return}
 if(won)speak(seals()===1?'sigil':'gate')
}
function nearby(){
 if(!roaming()||P.act!=='idle')return '';
 if(quest.fires.includes(zone)&&rangeXZ(P.pos,camp(zone))<4.3)return '在余火旁休息';
 if(['flask','relic'].includes(lands[zone][6])&&!quest.taken.includes(zone)&&rangeXZ(P.pos,loot(zone))<4.1)return '拾取遗物';
 return ''
}
function interact(){
 if(mode!=='play'||closing||!nearby())return;
 if(quest.fires.includes(zone)){
  quest.at=zone;P.hp=P.maxhp;P.st=100;P.pots=quest.taken.includes(5)?4:3;P.fire=max(P.fire,50);
  keys={};queue=null;stick=[0,0];mode='camp';remember();sfx('rest');uiMode()
 }else{
  quest.taken.push(zone);speak(zone===5?'flask':'found');sfx('rest');
  if(zone===5){P.pots=4;bonus.push('flask')}
  if(zone===9)bonus.push('wind');if(zone===14)bonus.push('echo');if(zone===15)bonus.push('might');
  note(({5:'潮汐盏　·　余烬上限增至 4',9:'旅人的靴　·　体力回复加快',14:'星之核　·　弹反强化',15:'蔷薇刻印　·　伤害提升 22%'})[zone],3);remember()
 }
}
const price=()=>90+quest.spent*30;
function levelUp(k){
 if(quest.souls<price()){sfx('nav');return}
 quest.souls-=price();quest.spent++;quest[k]++;
 P.maxhp=P.hp=P.ghost=110+quest.level*14;sfx('rest');remember();uiMode()
}
function resumeTour(){mode='play';stick=[0,0];queue=null;keys={};uiMode()}
function survey(){
 if(!quest||closing||rain||!['play','atlas','camp'].includes(mode))return;
 if(mode==='atlas'){mode=mapFrom}else{mapFrom=mode;mode='atlas'}
 keys={};queue=null;stick=[0,0];uiMode()
}
function warp(i){if(!duel&&quest?.fires.includes(i)&&mode==='atlas'){let q=P.q;arrive(i);P.q=q}}
function exploreCamera(dt,hard){
 if(!quest&&mode==='menu'){
  camera={p:[-.78+.22*sin(menuTime*.3),7.59,142.93],yaw:.101+.021*sin(menuTime*.2),pitch:.093,fov:max(.48,.68/aspect),roll:0};return true
 }
 if(!quest)return false;
 if(duel){lockTime=min(lockTime+dt,1);return false}
 freeYaw+=dt*((keys.ArrowLeft?1:0)-(keys.ArrowRight?1:0)-axisR[0])*2.34;
 look=clamp(look+dt*((keys.ArrowUp?1:0)-(keys.ArrowDown?1:0)-axisR[1])*1.54,-.72,.22);
 let dist=4.27,a=freeYaw,k=hard?1:1-exp(-dt*15.5),pos=plus(P.pos,[sin(a)*dist+.62*cos(a),max(.88,1.85-sin(look)*dist),cos(a)*dist-.62*sin(a)]);
 camera={p:pos.map((v,j)=>mix(camera.p[j],v,k)),yaw:hard?a:camera.yaw+turn(camera.yaw,a)*k,pitch:mix(camera.pitch,look,k),roll:0,fov:mix(camera.fov,max(.595+.037*P.pace,.74/aspect),k)};
 return true
}

function mission(){
 return held(13)?'长夜已尽　·　寻访遗迹':!quest.seen.includes(1)?'沿长桥前往渡鸦庭':seals()===2?'登上蚀日王座':!seals()?'取回雾阶与赤绡的王印':held(4)?'东行　·　赤绡剧场':'西行　·　雾阶大教堂'
}
function markers(){
 if(!roaming())return '';
 let html='',labels=paths.filter(([i,j])=>zone===i||zone===j).map(([i,j])=>i===zone?j:i);
 for(let i of labels){
  let c=centre(i),angle=turn(camera.yaw,atan2(P.pos[0]-c[0],P.pos[2]-c[2])),left=50-Math.tan(angle)/camera.fov/aspect*50;
  if(abs(angle)>1.49||left<25||left>79)continue;
  let target=i===4&&!held(4)||i===8&&!held(8)||i===13;
  let name=(target?'✦ ':'')+lands[i][4];
  html+='<span style="left:'+left+'%">'+name+'<small>'+Math.round(rangeXZ(P.pos,c))+' m</small></span>'
 }
 return html
}
function renderHUD(){
 $('energy').style.transform='scaleX('+P.fire/100+')';
 $('enemy').hidden=roaming();$('journey').hidden=!quest;
 $('moves').innerHTML=[[20,isPad?'□':'Z','踏影'],[35,isPad?'L2':'X','潮生'],[100,isPad?'R3':'C','长夜尽']].map(([cost,k,t])=>'<span class="'+(P.fire>=cost?'lit':'')+'">'+key(k)+t+' <small>'+cost+'</small></span>').join('')+'<strong>月华 '+Math.floor(P.fire)+'</strong>';
 if(!quest)return;
 $('region').textContent=lands[zone][4];
 $('errand').textContent=mission();
 $('counter').textContent='王印 '+seals()+' / 2　　残烬 '+quest.souls;
 $('bearing').style.transform='rotate('+(camera.yaw)+'rad)';
 $('travel').hidden=!roaming();$('trailNames').hidden=!roaming();
 if(navTime<=0){navTime=.095;$('trailNames').innerHTML=markers()}
 let action=nearby();$('interact').hidden=!action;
 if(action)$('interact').innerHTML=key(isPad?'×':'R')+action;
 $('travel').innerHTML=isPad?'左摇杆 移动　右摇杆 环视　触摸板 舆图':'WASD 移动　 鼠标 / 方向键 环视　 V 锁定鼠标　 Tab 舆图';
 $('hint').style.opacity=duel?clamp(guideT):0;
 if(duel&&guideT>0)$('hint').textContent=isPad?'按住 R1 五连击　　R2 特殊技　　↑ 终结技　　L1 格挡　　○ 翻滚　　△ 恢复':'按住左键五连击　　E / 右键 特殊技　　Q 终结技　　空格 格挡 / 弹反　　Shift 翻滚　　R 恢复';
 if(enterTime>0&&roaming()){
  $('stageTitle').hidden=false;$('stageTitle').style.opacity=clamp(enterTime*1.45);
  $('stageTitle').innerHTML='<small>THE DROWNED KINGDOM</small>'+lands[zone][4]
 }
}
function restPage(){
 panel('SANCTUARY',lands[zone][4],'<p>生命与余烬已恢复　·　持有 <span class="gold">'+quest.souls+'</span> 残烬<br>生命 '+P.maxhp+'　　攻击增幅 '+Math.round(quest.power*10.5)+' %</p>'+btn('离开余火','resumeTour()')+btn('生命 +14　◇ '+price(),"levelUp('level')")+btn('攻击 +10.5%　◇ '+price(),"levelUp('power')")+btn('展开舆图','survey()')+tideOffer())
}
function atlas(){
 const xy=p=>[p[0]*1.38+346,p[2]*1.18+322],str=p=>xy(p).join(' ');
 let ink='';
 for(let j=0;j<46;j++){
  let pts=[];
  for(let i=0;i<=120;i++){
   let a=TAU*i/120,r=171+j*6+17*sin(7*a+.05*j)+9*cos(15*a+j*.09)+4*sin(24*a);
   pts.push((346+cos(a)*r*1.32).toFixed(2)+','+(264+sin(a)*r).toFixed(2))
  }
  ink+='<polygon points="'+pts.join(' ')+'" stroke="#c6a56b" opacity=".095" fill="none" stroke-width=".7"/>'
 }
 for(let [i,j] of paths){
  let a=lands[i],b=lands[j],l=isLocked(i,j);
  ink+='<path d="M'+str(a)+' L'+str(b)+'" stroke="'+(l?'#bb5d44':'#e3ca97')+'" stroke-width="'+(l?2:1.35)+'" opacity=".79" '+(l?'stroke-dasharray="6 6"':'')+'/>'
 }
 for(let {spot,n} of watches)if(!quest.patrols.includes(n))ink+='<path d="M-4 -4L4 4M-4 4L4 -4" transform="translate('+str(spot)+')" stroke="#ff976d" stroke-width="2.5"/>';
 for(let [i,l] of lands.entries()){
  let [x,y]=xy(l),done=held(i)||quest.taken.includes(i),fire=quest.fires.includes(i),enemy=(l[5]>=0||reinforcements[i])&&!done;
  let special=['flask','relic'].includes(l[6])&&!quest.taken.includes(i);
  let c=done?'#90c8b8':fire?'#ffd777':enemy?'#f19974':'#dcc79d';
  if(special)ink+='<path d="M0 -25L4 -20L0 -15L-4 -20Z" transform="translate('+x+' '+y+')" fill="#72d9ff" stroke="#c6f5ff"/>';
  ink+='<g transform="translate('+x+' '+y+')"><circle r="14" stroke="'+c+'" fill="#101d25"/><path d="M0 -9 L6 0 0 9 -6 0Z" stroke="'+c+'" fill="'+(quest.seen.includes(i)?c:'none')+'"/><text y="31" text-anchor="middle" style="paint-order:stroke;stroke:#0d1820;stroke-width:4px" font-size="14" fill="'+c+'">'+l[4]+'</text></g>'
 }
 ink+='<g transform="translate('+str(P.pos)+') rotate('+(-camera.yaw*180/PI)+')"><path d="M0 -13 L7 9 0 5 -7 9Z" fill="#fff7ec" stroke="#18232d" stroke-width="1.4"/></g>';
 if(quest.loss)ink+='<g transform="translate('+str(quest.loss.pos)+')"><circle r="6" fill="#ff4939"/></g>';
 $('sheet').innerHTML='<div id="atlas"><svg viewBox="0 0 692 530">'+ink+'</svg><section><div class="eyebrow">THE SUNKEN REALM</div><h2>沉钟王国</h2><p>'+mission()+'</p><div class="rule"></div><p>发现 '+quest.seen.length+' / 16　　王印 '+seals()+' / 2<br>金色余火　朱红敌人　青色已清<br>交叉为巡队　蓝菱形为遗物<br>遗物 '+quest.taken.length+' / 4　'+(quest.tide?'已获得还潮':quest.taken.length>=2?'余火可挑战溟海之眼':'两件可唤醒溟海之眼')+'</p>'+btn('收起舆图','survey()')+btn('俯瞰王国','overflight()')+(duel?'<p>战斗中无法传送</p>':'<p class="gold">传送至已点亮的余火</p>'+quest.fires.map(i=>btn(lands[i][4],'warp('+i+')')).join(''))+'</section></div>'
}


// Fly over the same geometry the player can walk through. Gameplay remains paused.
let surveyT=0,surveyPose=null,skyOrigin=0;
function overflight(){
 if(mode==='panorama'){
  camera=surveyPose;mode='atlas';uiMode();return
 }
 if(mode!=='atlas')return;
 surveyT=0;skyOrigin=zone;surveyPose=camera;mode='panorama';uiMode();skyView(0)
}
const panoramas=[
 [[-42,65,192],[38,57,134],[0,17,7],'沉 钟 王 国'],
 [[-202,74,52],[-164,53,13],[-112,27,-85],'雾 阶 诸 岛'],
 [[180,43,49],[213,67,12],[119,19,-92],'绯 叶 林'],
 [[94,99,-46],[39,82,-104],[0,56,-244],'蚀 日 王 城']
];
function skyView(dt){
 surveyT+=dt;let i=Math.floor(surveyT/8)%4,[a,b,point,title]=panoramas[i],u=(surveyT%8)/8;
 let o=plus(a,mul(sub(b,a),smooth(u))),v=sub(point,o);
 camera={p:o,yaw:atan2(-v[0],-v[2]),pitch:atan2(v[1],hypot(v[0],v[2])),fov:max(.48,.64/aspect),roll:0};
 $('horizon').innerHTML=title+'<small>空格 切换视角　　 Esc 返回舆图</small>';
 shadeOut=.4+.6*min(1,Math.min(u,1-u)*29);
}
function nextVista(){surveyT=(Math.floor(surveyT/8)+1)*8;skyView(.21)}


