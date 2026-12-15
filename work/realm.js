// Traversable kingdom. Island heights, ramps, the atlas and the mesh are generated from one layout.
const [lands,paths,props]=layout;
let season=[0,0];
let quest=null,zone=0,duel=false,freeYaw=0,look=-.12,lockTime=0,enterTime=0,navTime=0,axisR=[0,0],mapFrom='play',cachedKing=null;
cachedKing=readSlot(saveSlot);
const landscape=()=>!!quest||!!courier||filmActive()||mode==='menu'||(!hunt&&P?.portrait===true);
const roaming=()=>!!quest&&!duel;
const centre=i=>lands[i].slice(0,3);
const rangeXZ=(a,b)=>hypot(a[0]-b[0],a[2]-b[2]);
const camp=i=>plus(centre(i),[-2,0,2.3]),loot=i=>plus(centre(i),[0,0,-3]);
const held=(i)=>quest?.cleared.includes(i),seals=()=>Number(held(4))+Number(held(8));
const southKeys=()=>Number(!!held(20))+Number(!!held(27));
const isLocked=(a,b)=>b>=32?!!deepLock(a,b):a===23&&b===30?southKeys()<2:a===30&&b===31?!held(30):seals()<2&&((a===10&&b===11)||([14,15].includes(a)&&b===12));
const roadHalfWidth=3.34;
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
 const vertices=new DataView(data.buffer,data.byteOffset,data.byteLength),boxes=new Map(),kinds=new Map();
 sceneryWindow.x=Infinity;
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
   kinds.set(id,sceneryType(id));
   boxes.set(id,[mul(plus(low,high),.5),mul(sub(high,low),.5).map(v=>v+pad)])
  }
  const [local,extent]=boxes.get(id);
  let box=xf(T,...local);
  for(let j=0;j<3;j++)box.push(abs(T[j])*extent[0]+abs(T[j+4])*extent[1]+abs(T[j+8])*extent[2]);
  obj.box=box;obj.kind=kinds.get(id);
  obj.mirror2=(75+obj.r)**2;obj.local2=(28+obj.r)**2;obj.range2=0;
  obj.outline2=(45+.62*obj.r)**2;
  obj.poseAt=NaN;obj.pose=null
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
// Distance changes by no more than the horizontal movement of the eye. A list
// padded by 12 m therefore stays conservative until the eye travels that far.
// It stores candidates in export order, never the result of a frustum test.
// Each pass still sees its own clipping planes, occluders and exact LOD limits.
const sceneryWindow={
 x:Infinity,z:Infinity,pad:12,main:[],reflection:[],localShadow:[]
};
function sceneryType(id){
 const normal=instanceGroup(id),name='distant_'+id;
 const proxy=meshes[name]?instanceGroup(name):normal;
 const inset=id.startsWith('inset');
 return {
  normal,proxy,inset,horizon:meshes['horizon_'+id]?instanceGroup('horizon_'+id):proxy,
  animate:['junk','moonShrine','bellRock','wheel','monolith','lantern'].includes(id),
  sideClip:['inkPine','gallery','moonShrine','votive','bellRock','chapel','maple','meadow'].includes(id),
  small:['meadow','maple','bamboo'].includes(id),
  sparse:['meadow','lantern','banner','grass'].includes(id),
  wide:['meadow','banner','maple'].includes(id),
  simpleLimit:inset?-1:
   ['meadow','grass','maple','bamboo','lantern','banner','sconce','votive'].includes(id)?50:
   ['chapel','wheel','inkPine','skyHouse','redShop','gallery'].includes(id)?88:Infinity
 }
}
function nearbyScenery(depth,mirror,panorama){
 const cache=sceneryWindow,eye=camera.p;
 const simple=lightweight&&!isVista();
 const x=eye[0],z=eye[2],offX=x-cache.x,offZ=z-cache.z;
 if(cache.simple!==simple||cache.panorama!==panorama||offX*offX+offZ*offZ>cache.pad*cache.pad){
  cache.x=x;cache.z=z;cache.simple=simple;cache.panorama=panorama;
  cache.main.length=cache.reflection.length=cache.localShadow.length=0;
  const pad=cache.pad+.001;
  for(const item of scenery){
   const {p,r,kind}=item;
   if(panorama&&item.id==='lantern'||simple&&kind.inset)continue;
   // Extend landmarks more than small props. Do not exceed the camera far plane.
   let far=panorama&&kind.wide?232:min(915,item.far*(item.far<100?1.18:1.34));
   if(simple)far=min(far,162+r,kind.simpleLimit);
   const dx=p[0]-x,dz=p[2]-z,d2=dx*dx+dz*dz;
   if(d2>(far+pad)**2)continue;
   item.range2=far*far;
   cache.main.push(item);
   if(d2<=(75+r+pad)**2)cache.reflection.push(item);
   if(d2<=(28+r+pad)**2)cache.localShadow.push(item)
  }
 }
 return mirror?cache.reflection:depth&&!beamLevel?cache.localShadow:cache.main
}
// These transforms are functions of game time, independent of the camera.
// A moving lantern that casts a shadow and has a reflection only needs one pose.
function sceneryPose(item){
 if(item.poseAt===elapsed)return item.pose;
 const {p,T,id}=item;
 let pose;
 if(id==='junk'){
  const bob=sin(elapsed*.66+p[0]);
  pose=chain(T,move(0,bob*.82,0),rz(bob*.046),rx(.033*cos(elapsed*.77+p[2])))
 }else if(id==='moonShrine'||id==='bellRock'){
  const y=id==='bellRock'?1.05*sin(elapsed*.79+p[2]):sin(elapsed*.424+p[0])*.61;
  pose=mat(move(0,y,0),T)
 }else if(id==='wheel')pose=mat(T,rz(elapsed*.072));
 else if(id==='monolith')pose=chain(T,move(0,sin(elapsed*.61+p[0])*.78,0),ry(elapsed*.087));
 else pose=mat(T,move(.27*sin(elapsed+p[0]),.48*sin(elapsed*1.57+p[2]),0));
 item.poseAt=elapsed;item.pose=pose;return pose
}
function drawKingdom(depth,mir,vp){
 const planes=clipPlanes(vp),eye=camera.p,hidden=courier?.hidden;
 const mirror=mir<0,aux=depth||mirror,panorama=mode==='panorama';
 const list=nearbyScenery(depth,mirror,panorama);
 const cutoff2=((lightweight?8:quality===0?24:quality===1?43:72)*(aux?.494:1))**2;
 const horizon2=((lightweight?49:quality===0?70:quality===1?96:147)*(aux?.68:1)*max(1,.51/camera.fov))**2;
 const small2=(aux?7:quality===0?12:21)**2,inset2=(quality===0?42:76)**2;
 const narrow=!depth&&!panorama&&abs(camera.pitch)<.61&&abs(camera.roll)<.4;
 const aperture=camera.fov*aspect*1.5,c=cos(camera.yaw),s=sin(camera.yaw);
 for(let i=0;i<list.length;i++){
  const item=list[i],{id,p,T,r,kind}=item;
  const dx=p[0]-eye[0],dz=p[2]-eye[2],d2=dx*dx+dz*dz;
  if(d2>item.range2||mirror&&d2>item.mirror2||depth&&!beamLevel&&d2>item.local2)continue;
  if(mirror&&item.box[1]+item.box[4]<lands[zone][1])continue;
  if(kind.inset&&(aux||d2>inset2)||quality===0&&aux&&kind.sparse&&d2>100)continue;
  if(!inFrustum(item.box,planes))continue;
  if(!depth){
   const front=dx*camF[0]+dz*camF[2];
   if(front< -r)continue;
   if(narrow&&kind.sideClip&&abs(dx*c-dz*s)>(max(0,front)+r+.91*abs(p[1]-eye[1]))*aperture+1.83*r)continue
  }
  if(hidden?.has(T))continue;
  if(P?.portrait&&id==='shrineGate'&&rangeXZ(p,P.pos)<6)continue;
  if(id==='treasure'&&quest&&quest.taken.some(i=>rangeXZ(loot(i),p)<1))continue;
  const distant=d2>cutoff2||kind.small&&(lightweight||d2>small2)||lightweight&&id==='grass';
  const batch=d2>horizon2&&d2>item.outline2?kind.horizon:distant?kind.proxy:kind.normal;
  queueInstance(batch,kind.animate?sceneryPose(item):T)
 }
 flushInstances()
}
const litPosts=scenery.filter(s=>s.id==='sconce');
function scenicFX(){
 if(courier){courierFX();return}
 if(mode==='panorama')return;
 for(let light of litPosts){
  let p=light.p,d=rangeXZ(camera.p,p);
  if(d>35||d<3.6||dot(sub(p,camera.p),camF)<0)continue;
  let q=plus(p,[0,1.34,0]),k=1-smooth((d-21)/14);
  glow(q,.88+.055*sin(elapsed*4.72+p[0]*2+p[2]),amber,.67*k);glow(q,.27,pale,.687*k)
 }
 for(let i=0;i<lands.length;i++){
  let kind=lands[i][6],fire=kind==='fire'||kind==='gate';
  if(!fire&&(!['relic','flask','cache'].includes(kind)||quest?.taken.includes(i)))continue;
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
 chartLight();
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
   if(lock&&along>=lo-.65&&hypot(x-a[0]-v[0]*along,z-a[2]-v[2]*along)<4.1&&noticeT<=0)note(j>=32?deepLock(i,j):i===23?'天书台封锁　·　找铎与缄凑齐两半通行符':i===30?'先解开天鸾的封印':'王门封锁　·　收集东西两枚王印',1.5);
   test(a[0]+v[0]*along,a[2]+v[2]*along,roadHalfWidth,mix(a[1],b[1],clamp((along-lo)/(hi-lo))),along<L/2?i:j)
  }
 }
 pt[0]=clX;pt[1]=h;pt[2]=clZ;
 if(a===P&&next!==zone){zone=next;prepareFoe()}
 if(a===P&&typeof clearCitizens==='function')clearCitizens(pt)
 if(a===P&&typeof clearFieldGuide==='function')clearFieldGuide(pt)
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
 Object.assign(quest,{signed:Date.now(),stats:{...stats},clock,respawns,bonus:bonus.slice()});
 cachedKing=JSON.parse(JSON.stringify(quest));writeValue(kingKey,JSON.stringify(quest));campaignProgress()
}
function openKing(resume=false,legacy=null){
 drill=expedition=null;
 hunt=null;
 quest=resume&&cachedKing?JSON.parse(JSON.stringify(cachedKing)):{at:0,seen:[0],fires:[0],cleared:[],taken:[],souls:0,spent:0,level:0,power:0,stats:{parries:0,hits:0,ripostes:0,dodges:0},clock:0,respawns:0,bonus:[],loss:null};
 // Construct the next journey before the first autosave, so a restart can
 // never leave an empty scroll in between the two cycles.
 if(legacy)Object.assign(quest,legacy);
 quest.patrols??=[];initTales();
 ({clock,respawns}=quest);stats={...quest.stats};bonus=quest.bonus.slice();streak=0;
 arrive(quest.at);if(!resume)speak('wake')
}
function campLoadout(q){
 P.maxhp=P.hp=P.ghost=heroLife(q);P.pots=q.taken.includes(5)?4:3;
 P.fire=completeLetter(0,q)?70:50;P.q=completeLetter(2,q)?12:0
}
function arrive(i){
 zone=i;quest.at=i;if(quest.pin===i){compassArrival(i);quest.pin=-1}
 duel=false;mode='play';freeYaw=0;look=i===0?-.043:-.119;lockTime=0;
 spawn(lands[i][7]);season=[+(stage===0),+(stage===1)];opening=0;enterTime=3;navTime=0;
 campLoadout(quest);P.pos=plus(centre(i),[0,0,i===0?6.4:3.5]);
 prepareFoe();pose(P,false);cameraStep(0,true);
 remember();uiMode();sfx('rest')
}
function tour(dt){
 if(!quest)return;
 let k=1-exp(-dt*1.3);
 for(let j=0;j<2;j++)season[j]=mix(season[j],+(lands[zone][7]===j),k);
 // A patrol or island can lock on before the fallen traveller reaches the ashes.
 if(quest.loss&&P.hp>0&&!closing&&rangeXZ(P.pos,quest.loss.pos)<2.67){
  quest.souls+=quest.loss.n;note('取回 '+quest.loss.n+' 残烬',1.45);quest.loss=null;sfx('rest');remember()
 }
 if(duel)return;
 if(entryFilmEligible())return;
 let d=lands[zone],r=rangeXZ(P.pos,d);
 // zone changes mid-bridge. A pin is fulfilled only on shore, including
 // revisits, and must not retrigger a discovery, camp or entry cinematic.
 if(r<d[3]-.9&&!quest.seen.includes(zone)){
  quest.seen.push(zone);enterTime=2.69;
  if(zone===1&&!quest.narrative)speak('fork');
  if(zone===5)speak('tower');
  if(d[6]==='fire'||d[6]==='gate'){
   quest.at=zone;quest.fires.push(zone);note('余火已点燃　·　重生点已更新',2.4);sfx('rest')
  }
  if(quest.pin===zone){compassArrival(zone);quest.pin=-1}
  remember();if(entryFilm())return
 }else if(r<d[3]-.9&&quest.pin===zone){
  compassArrival(zone);quest.pin=-1;remember()
 }
 if(detectPatrol())return;
 if(B.fade===0&&r<d[3]-1.43){
  duel=true;guideT=quest.cleared.length<2?10:0;lockTime=0;theta=face(P,B);P.st=100;P.comboT=0;
  P.fire=max(P.fire,30);if(completeLetter(2))P.q=max(12,P.q);for(let foe of roster)foe.yaw=face(foe,P);
  if(B.named&&challengeFilm())return;
  if(!B.named)firstFightBegin();
  if(B.named)speak(kinOf(B)?B.skin+'Entry':['west','east','king'][stage]);else note(roster.length>1?lands[zone][4]+'　·　'+roster.length+' 人迎战':'已锁定　·　'+B.label,1.5)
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
 if(wasBridge){
  const r=wasBridge.road,target=wasBridge.forward?r.b:r.a;
  freeYaw=atan2(P.pos[0]-target[0],P.pos[2]-target[2]);
  P.crossingView={start:camera.yaw,time:0,duration:clamp(abs(turn(camera.yaw,freeYaw))*.21,.19,.59)}
 }
 prepareFoe();remember();note((won?zone>=32?zone===47?'卷宗已启':'证词入手':zone>=16?zone===30?'鲸路已开':southKeys()===2?'两半通行符已集齐':'半张通行符入手':'王印入手':'余火归还')+'　·　获得 '+amount+' 残烬',2.76);
 if(zone===13&&!wasBridge){
  if(quest.narrative)playOnce('price',storyChoice);else{mode='victory';speak('win');uiMode()}return
 }
 if(!wasBridge&&quest.narrative){departureFilm();return}
 if(won&&zone<16)speak(seals()===1?'sigil':'gate')
}
function nearby(){
 if(!roaming()||P.act!=='idle')return '';
 if(specialAction())return specialAction();
 if(quest.fires.includes(zone)&&rangeXZ(P.pos,camp(zone))<4.3)return '在余火旁休息';
 if(['flask','relic','cache'].includes(lands[zone][6])&&!quest.taken.includes(zone)&&rangeXZ(P.pos,loot(zone))<4.1)return '拾取遗物';
 return ''
}
function interact(){
 if(mode!=='play'||closing||!nearby()||specialInteract())return;
 if(quest.fires.includes(zone)){
  quest.at=zone;P.hp=P.maxhp;P.st=100;P.pots=quest.taken.includes(5)?4:3;P.fire=max(P.fire,completeLetter(0)?70:50);
  keys={};queue=null;stick=[0,0];mode='camp';remember();sfx('rest');uiMode()
 }else{
  quest.taken.push(zone);speak(zone===5?'flask':'found');sfx('rest');
  if(zone===37)bonus.push('nacre');if(zone===21)bonus.push('alloy');if(zone===28)bonus.push('paper');
  if(zone===5){P.pots=4;bonus.push('flask')}
  if(zone===9)bonus.push('wind');if(zone===14)bonus.push('echo');if(zone===15)bonus.push('might');
  note(({5:'潮汐盏　·　余烬上限增至 4',9:'旅人的靴　·　体力回复加快',14:'星之核　·　弹反强化',15:'蔷薇刻印　·　伤害提升 22%',21:'青铜铆钉　·　格挡减伤增至九成',28:'百家姓帖　·　月华收益提升三成',37:'珠母扣　·　可同时镶嵌三枚刻印'})[zone],3);remember()
 }
}
const price=()=>90+quest.spent*30;
function levelUp(k){
 if(quest.souls<price()){sfx('nav');return}
 quest.souls-=price();quest.spent++;quest[k]++;
 P.maxhp=P.hp=P.ghost=heroLife(quest);sfx('rest');remember();uiMode()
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
  camera=harborView(dt,hard);return true
 }
 if(!quest)return false;
 if(duel){lockTime=min(lockTime+dt,1);return false}
 freeYaw+=dt*((keys.ArrowLeft?1:0)-(keys.ArrowRight?1:0)-axisR[0])*2.34*lookSpeed;
 look=clamp(look+dt*((keys.ArrowUp?1:0)-(keys.ArrowDown?1:0)-axisR[1])*1.54*lookSpeed*(invertY?-1:1),-.72,.22);
 let dist=4.27,a=freeYaw,k=hard?1:1-exp(-dt*15.5);
 // Orbit around the hero on the way out of lock-on. Walking uses the destination
 // heading straight away. Manual camera turns and hard cuts override the return.
 const orbit=P.crossingView;
 if(orbit){
  orbit.time+=dt;
  if(hard||orbit.time>=orbit.duration||axisR[0]||keys.ArrowLeft||keys.ArrowRight)P.crossingView=null;
  else a=orbit.start+turn(orbit.start,freeYaw)*smooth(orbit.time/orbit.duration)
 }
 const pos=plus(P.pos,[sin(a)*dist+.62*cos(a),max(.88,1.85-sin(look)*dist),cos(a)*dist-.62*sin(a)]);
 camera={p:pos.map((v,j)=>mix(camera.p[j],v,k)),yaw:hard?a:camera.yaw+turn(camera.yaw,a)*k,pitch:mix(camera.pitch,look,k),roll:0,fov:mix(camera.fov,max(.595+.037*P.pace,.74/aspect),k)};
 return true
}

function renderHUD(){
 $('energy').style.transform='scaleX('+P.fire/100+')';
 $('enemy').hidden=roaming();$('journey').hidden=!quest;
 document.body.classList.toggle('peace',roaming());movesPanel();
 if(!quest){for(const name of ['travel','trailNames','interact'])$(name).hidden=true;return}
 textIfChanged($('region'),lands[zone][4]);
 textIfChanged($('errand'),mission());
 textIfChanged($('counter'),(zone>=32?archiveTally():zone>=16?southKeyLabel():'王印 '+seals()+' / 2')+'　　残烬 '+quest.souls);
 $('bearing').style.transform='rotate('+(camera.yaw)+'rad)';
 $('travel').hidden=!roaming();$('trailNames').hidden=!roaming();
 if(navTime<=0){navTime=.095;htmlIfChanged($('trailNames'),markers())}
 let action=nearby();$('interact').hidden=!action;
 if(action)htmlIfChanged($('interact'),key(isPad?'A':bound('KeyR'))+action);
 textIfChanged($('travel'),isPad?'左摇杆 移动　右摇杆 环视　视图键 舆图　↑ 引路　↓ 换式':['KeyW','KeyA','KeyS','KeyD'].map(bound).join('')+' 移动　 长按 '+bound('ShiftLeft')+' 疾行　 '+bound('KeyV')+' 锁定 / 释放鼠标　 Tab 舆图　 '+bound('KeyN')+' 手记　 '+bound('KeyT')+' 引路');
 $('hint').style.opacity=duel?(explainKeys?1:clamp(guideT)):0;
 if(duel&&guideT>0)textIfChanged($('hint'),playHints());
 if(enterTime>0&&roaming()){
  $('stageTitle').hidden=false;$('stageTitle').style.opacity=clamp(enterTime*1.45);
  htmlIfChanged($('stageTitle'),'<small>'+(zone>=32?'索 海':'沉'+(zone>=16?' 鲸 列 岛':' 钟 王 国'))+'</small>'+lands[zone][4])
 }
}
function restPage(){sanctuary()}
// Fly over the same geometry the player can walk through. Gameplay remains paused.
let surveyT=0,surveyPose=null,skyOrigin=0;
function overflight(){
 if(mode==='panorama'){
  camera=surveyPose;mode='atlas';uiMode();return
 }
 if(mode!=='atlas')return;
 surveyT=chartLeaf*32;skyOrigin=zone;surveyPose=camera;mode='panorama';uiMode();skyView(0)
}
const panoramas=[
 [[-42,65,192],[38,57,134],[0,17,7],'沉 钟 王 国'],
 [[-202,74,52],[-164,53,13],[-112,27,-85],'雾 阶 诸 岛'],
 [[180,43,49],[213,67,12],[119,19,-92],'绯 叶 林'],
 [[94,99,-46],[39,82,-104],[0,56,-244],'蚀 日 王 城'],
 [[-81,69,121],[46,49,149],[0,14,207],'系 舟 市'],
 [[-259,75,72],[-162,55,96],[-219,23,179],'沉 鲸 西 港'],
 [[231,82,50],[146,53,95],[195,21,154],'听 雨 长 廊'],
 [[76,98,554],[-26,80,592],[0,53,460],'鲸 背 长 街']
];
function skyView(dt){
 surveyT+=dt;let i=Math.floor(surveyT/8)%panoramas.length,[a,b,point,title]=panoramas[i],u=(surveyT%8)/8;
 let o=plus(a,mul(sub(b,a),smooth(u))),v=sub(point,o);
 camera={p:o,yaw:atan2(-v[0],-v[2]),pitch:atan2(v[1],hypot(v[0],v[2])),fov:max(.48,.64/aspect),roll:0};
 $('horizon').innerHTML=title+'<small>空格 切换视角　　 Esc 返回舆图</small>';
 shadeOut=.4+.6*min(1,Math.min(u,1-u)*29);
}
function nextVista(){surveyT=(Math.floor(surveyT/8)+1)*8;skyView(.21)}


