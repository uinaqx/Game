// Compare the per-pass visibility cache with the previous exhaustive traversal.
// Run with tests/run.cjs in an isolated, frame-stepped browser. SCENE_PIXELS=1
// also renders paired frames and checks the displayed, main and reflection buffers.
// SCENE_BENCH=1 times the JS part only. Candidate totals count exact culling
// tests; each window rebuild also visits all props. The benchmark includes these
// rebuilds, and records their count during the same flight and walk sequences.
module.exports=async p=>console.log(JSON.stringify(await p.evaluate(({pixels,bench})=>{
 const liveDraw=drawKingdom,liveFlush=flushInstances,liveRender=render;
 const old={quality,lightweight,beamLevel,aspect};
 // Reference intentionally evaluates the original rules directly over every
 // prop. Preserve the submission order, not merely the number of instances.
 function reference(depth,mir,vp){
  const planes=clipPlanes(vp);
  let eye=camera.p;
  for(let {id,p,T,r,far,road,box} of scenery){
   if(courier?.hidden?.has(T))continue;
   if(P?.portrait&&id==='shrineGate'&&rangeXZ(p,P.pos)<6)continue;
   let dx=p[0]-eye[0],dz=p[2]-eye[2],d2=dx*dx+dz*dz;
   if(mode==='panorama'&&id==='lantern')continue;
   if(mode==='panorama'&&(id==='meadow'||id==='banner'||id==='maple'))far=232;
   else far=min(915,far*(far<100?1.18:1.34));
   if(lightweight&&!isVista()){
    if(d2>(162+r)**2)continue;
    if(d2>50**2&&['meadow','grass','maple','bamboo','lantern','banner','sconce','votive'].includes(id))continue;
    if(d2>88**2&&['chapel','wheel','inkPine','skyHouse','redShop','gallery'].includes(id))continue;
    if(id.startsWith('inset'))continue
   }
   if(d2>far*far||mir<0&&d2>(75+r)**2)continue;
   if(mir<0&&box[1]+box[4]<lands[zone][1])continue;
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
   const aux=depth||mir<0;
   const cutoff=(lightweight?8:quality===0?24:quality===1?43:72)*(aux?.494:1);
   const proxy=lightweight&&['meadow','maple','grass','bamboo'].includes(id)||d2>cutoff*cutoff||((id==='meadow'||id==='maple'||id==='bamboo')&&d2>(aux?7:quality===0?12:21)**2);
   const limit=(lightweight?49:[70,96,147][quality])*(aux?.68:1)*max(1,.51/camera.fov);
   const name=meshes['horizon_'+id]&&d2>max(45+.62*r,limit)**2?'horizon_'+id:id;
   if(id.startsWith('inset')&&(aux||d2>(quality===0?42:76)**2))continue;
   if(quality===0&&aux&&(id==='meadow'||id==='lantern'||id==='banner'||id==='grass')&&d2>10**2)continue;
   if(id==='junk'){
    const bob=sin(elapsed*.66+p[0]);
    scheduleMesh(name,chain(T,move(0,bob*.82,0),rz(bob*.046),rx(.033*cos(elapsed*.77+p[2]))),proxy);continue
   }
   if(id==='treasure'&&quest&&quest.taken.some(i=>rangeXZ(loot(i),p)<1))continue;
   if(id==='moonShrine'||id==='bellRock'){
    let rock=id==='bellRock',y=rock?1.05*sin(elapsed*.79+p[2]):sin(elapsed*.424+p[0])*.61;
    scheduleMesh(name,mat(move(0,y,0),T),proxy);continue
   }
   let dynamic=id==='wheel'?mat(T,rz(elapsed*.072)):id==='monolith'?chain(T,move(0,sin(elapsed*.61+p[0])*.78,0),ry(elapsed*.087)):id==='lantern'?mat(T,move(.27*sin(elapsed+p[0]),.48*sin(elapsed*1.57+p[2]),0)):T;
   scheduleMesh(name,dynamic,proxy)
  }
  flushInstances()
 }
 const report={sceneCount:scenery.length,frames:0,drawComparisons:0,passes:{},islands:0,photos:0,panoramas:0,films:0,shots:0,routes:0,raceFrames:0,images:[],cost:[]};
 let before=false,record=true,label='',seen=[],committed=0,sink=0;
 function ok(test,msg){if(!test)throw Error(label+': '+msg)}
 function inspectQueue(){
  if(record){
   if(before)seen=batched.map(g=>[g.id,g.items.slice()]);
   else{
    ok(seen.length===batched.length,'group count '+seen.length+' vs '+batched.length);
    committed=0;
    for(let j=0;j<batched.length;j++){
     const [id,expected]=seen[j],group=batched[j];
     ok(id===group.id,'order: '+id+' vs '+group.id);
     ok(expected.length===group.items.length,'count: '+id+' '+expected.length+' vs '+group.items.length);
     committed+=expected.length;
     for(let k=0;k<expected.length;k++){
      const a=expected[k],b=group.items[k];
      if(a===b)continue;
      for(let l=0;l<16;l++)if(!Object.is(a[l],b[l]))throw Error(label+': '+id+' matrix '+k+' coefficient '+l);
     }
    }
   }
  }
  for(const group of batched){sink+=group.items.length;group.items.length=0}
  batched.length=0
 }
 function projection(){
  const {p,yaw,pitch,fov,roll=0}=camera;
  camF=[-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)];
  const side=[cos(yaw),0,-sin(yaw)],up=cross(side,camF),cr=cos(roll),sr=sin(roll);
  camRight=plus(mul(side,cr),mul(up,sr));camUp=sub(mul(up,cr),mul(side,sr));
  VP=mat(perspective(fov,aspect),view(p,camF,camRight,camUp));
  const m=[1,0,0,0,0,-1,0,0,0,0,1,0,0,2*lands[zone][1],0,1];
  const sun=[14.1,22.5,-22.2];
  lightM=beamLevel?SunShafts.shadowMatrix([896,1536,2048][quality]):
   mat([1/16,0,0,0,0,1/16,0,0,0,0,-2/75,0,0,0,-1,1],view(plus(P.pos,sun),norm(mul(sun,-1))));
  return lightweight?[[false,1,VP]]:[[true,1,lightM],[false,-1,mat(VP,m)],[false,1,VP]]
 }
 function compare(name){
  report.frames++;
  for(const args of projection()){
   const [depth,mir]=args,group=lightweight?'lite':depth?beamLevel?'cast':'local':mir<0?'water':'world';
   label=name+' '+group;
   report.drawComparisons++;before=true;reference(...args);
   before=false;liveDraw(...args);
   const list=nearbyScenery(depth,mir<0,mode==='panorama');
   const stat=report.passes[group]??={passes:0,naive:0,exact:0,submitted:0};
   stat.passes++;stat.naive+=scenery.length;stat.exact+=list.length;stat.submitted+=committed
  }
 }
 function sweep(name){
  for(const [detail,lite,light] of [[0,0,0],[1,0,2],[2,0,3],[0,1,0]]){
   quality=detail;lightweight=!!lite;beamLevel=light;compare(name)
  }
 }
 function framebuffer(target){
  const width=target?.w||W,height=target?.h||H,bytes=new Uint8Array(width*height*4);
  gl.bindFramebuffer(gl.FRAMEBUFFER,target?.fb??null);
  gl.readPixels(0,0,width,height,gl.RGBA,gl.UNSIGNED_BYTE,bytes);
  return bytes
 }
 function pair(name){
  if(!pixels)return;
  label=name;
  quality=old.quality;lightweight=false;beamLevel=2;aspect=old.aspect;weatherVector(true);
  flushInstances=liveFlush;
  function draw(fn){
   drawKingdom=fn;
   liveRender();
   const captures=[framebuffer(reflectRT),framebuffer(mainRT),framebuffer()];
   ok(!gl.getError()&&!gl.isContextLost(),'WebGL');
   return captures
  }
  const first=draw(reference),last=draw(liveDraw);
  flushInstances=inspectQueue;
  for(let i=0;i<first.length;i++){
   const a=first[i],b=last[i];
   ok(a.length===b.length,'buffer size');
   for(let k=0;k<a.length;k++)if(a[k]!==b[k])throw Error(name+' buffer '+i+' at byte '+k+' '+a[k]+' vs '+b[k])
  }
  report.images.push({name,width:W,height:H,bytes:first.reduce((sum,x)=>sum+x.length,0),mismatches:0})
 }
 // The timed loop excludes GPU work, camera construction and validation. Both
 // paths use the exact same batches, cameras and time sequence. No FPS claim.
 function timeWalk(name,a,b,lite=false,flight=null){
  if(!bench)return;
  const series=[];
  quality=lite?0:1;lightweight=lite;beamLevel=lite?0:2;aspect=16/9;
  const start=elapsed;
  for(let i=0;i<84;i++){
   const t=i/84;
   if(flight)camera=flight[i];
   else camera=focusPoint(between(a,b,t),plus(b,[2,1,-20]),.546,.183*sin(3*t));
   const args=projection();
   series.push({camera,forward:camF,args,time:start+t*3.26})
  }
  let cx=Infinity,cz=Infinity,rebuilds=0,candidates=0;
  sceneryWindow.x=Infinity;
  for(const frame of series){
   camera=frame.camera;
   for(const [depth,mir] of frame.args){
    candidates+=nearbyScenery(depth,mir<0,mode==='panorama').length;
    if(cx!==sceneryWindow.x||cz!==sceneryWindow.z){
     cx=sceneryWindow.x;cz=sceneryWindow.z;rebuilds++
    }
   }
  }
  record=false;
  function run(fn){
   sceneryWindow.x=Infinity;sink=0;
   const t=performance.now();
   for(const frame of series){
    camera=frame.camera;camF=frame.forward;elapsed=frame.time;
    for(const args of frame.args)fn(...args)
   }
   return [(performance.now()-t)/series.length,sink]
  }
  const a0=run(reference),b0=run(liveDraw);
  ok(a0[1]===b0[1],'benchmark batch discrepancy');
  const slow=[],fast=[];
  for(let i=0;i<7;i++){
   if(i%2){slow.push(run(reference)[0]);fast.push(run(liveDraw)[0])}
   else{fast.push(run(liveDraw)[0]);slow.push(run(reference)[0])}
  }
  const med=a=>a.sort((x,y)=>x-y)[3];
  report.cost.push({name,framesPerRun:series.length,passes:series[0].args.length,instances:a0[1],
   rebuilds,candidates,originalVisits:series.length*series[0].args.length*scenery.length,
   cachedVisits:rebuilds*scenery.length+candidates,
   originalMs:+med(slow).toFixed(4),cachedMs:+med(fast).toFixed(4),ratio:+(med(slow)/med(fast)).toFixed(2)});
  record=true
 }
 try{
  flushInstances=inspectQueue;render=()=>{};
  sweep('menu');pair('menu');
  openKing();stopVoice();
  for(let i=0;i<lands.length;i++){
   arrive(i);stopVoice();report.islands++;
   quest.taken=i%2?[5,9,14,15,21,28,37]:[];
   const pos=centre(i),target=plus(pos,[0,1,0]);
   for(let k=0;k<6;k++){
    elapsed+=.177;aspect=[4/3,16/9,21/9,1,16/10,1.64][k];
    const u=(k*.333+.048*i)*PI;
    camera=focusPoint(plus(pos,[sin(u)*10,k===4?19:3,cos(u)*10]),target,.41+.059*k,k===5?.53:0);
    sweep('isle '+i+' yaw '+k)
   }
   if([0,16,31,41].includes(i)){
    camera=focusPoint(plus(pos,[1,4.1,11]),target,.53);
    pair('isle-'+i)
   }
   // Moving within the padded window, crossing it, and teleporting. Compare
   // constant time too: paused camera pan must not reuse any prior visibility.
   quality=1;lightweight=false;beamLevel=2;aspect=16/9;
   const edge=sceneryWindow.pad;
   for(const d of [0,edge-.001,edge,edge+.0001,-edge,.1,-.2]){
    camera=focusPoint(plus(pos,[d,2,6.7]),target,.46);
    compare('edge '+i+' '+d)
   }
   openPhoto();
   for(const height of [3.5,23]){
    camera=focusPoint(plus(pos,[-7,height,12]),target,.68,.47);
    compare('photo '+i+' '+height);report.photos++
   }
   if(i===31)pair('whale-photo');exitPhoto()
  }
  mode='panorama';
  for(let i=0;i<panoramas.length;i++){
   report.panoramas++;
   for(const t of [.2,3.56,7.99]){
    surveyT=i*8+t;skyView(0);sweep('panorama '+i+' '+t)
   }
   if(i===4)pair('panorama')
  }
  mode='play';
  for(const id of Object.keys(reels)){
   startReel(id);report.films++;
   for(let j=0;j<reels[id][3].length;j++){
    reel.t=reel.len*.47;filmAct(.007);filmCamera();sweep('film '+id+' '+j);report.shots++;
    if(id==='arrival'&&j===0)pair('arrival-sea');
    if(j+1<reels[id][3].length)cutNext()
   }
   endReel()
  }
  toMenu();page('courier');
  for(const route of FlightPost.manifest()){
   FlightPost.brief(route.i);FlightPost.begin();report.routes++;
   FlightPost.advance(2.4);
   for(let k=0;k<24;k++){
    const q=courier;
    q.s=route.length*k/24;q.t=k*1.09;
    q.step=route.gates.filter(g=>g.s<=q.s).length;
    q.x=3.1*sin(k/2);q.y=1.5*cos(k/2);
    elapsed+=.24;courierFrame(0);
    sweep('route '+route.i+' '+k);report.raceFrames++;
    if(route.i===3&&k===4)pair('flight')
   }
   if(bench&&route.i===3){
    const flight=[];
    for(let k=0;k<84;k++){
     const q=courier;
     q.s=20+.75*k;q.t=1+k/24;q.step=route.gates.filter(g=>g.s<=q.s).length;
     q.x=3.1*sin(k*.07);q.y=1.5*cos(k*.092);q.speed=18;
     courierFrame(0);flight.push(camera)
    }
    timeWalk('flight',null,null,false,flight)
   }
  }
  FlightPost.leave();toMenu();openKing();stopVoice();
  timeWalk('causeway',[0,8,143],[0,10,114]);
  timeWalk('causeway-lite',[0,8,143],[0,10,114],true);
  arrive(31);timeWalk('whale',plus(P.pos,[-7,4,2]),plus(P.pos,[8,2,-2]));
  arrive(16);timeWalk('port',plus(P.pos,[-8,3,3]),plus(P.pos,[8,2,-2]));
  mode='panorama';timeWalk('survey',[-42,65,192],[38,57,134]);
  mode='play';
  ok(report.islands===48&&report.photos===96&&report.panoramas===12&&report.films===24&&report.routes===10,'matrix coverage');
  if(pixels)ok(report.images.length===9,'frame-pair coverage');
  return report
 }finally{
  drawKingdom=liveDraw;flushInstances=liveFlush;render=liveRender;
  quality=old.quality;lightweight=old.lightweight;beamLevel=old.beamLevel;aspect=old.aspect
 }
},{pixels:process.env.SCENE_PIXELS==='1',bench:process.env.SCENE_BENCH==='1'})))
