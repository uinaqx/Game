// tests/run.cjs supplies a deterministic browser and verifies every screenshot for GL errors.
// CITIZEN_SHOTS=all adds portraits. A comma-separated list of shot names is also accepted.
module.exports=async(p,shot)=>{
 const checks=await p.evaluate(()=>{
  openKing();stopVoice();const {streets,pose,clear}=HarborLife;
  const violations=[],jobs=new Set(),seen=new Set(),active={},reach={};
  let tested=0,crowd=0,closest=[Infinity],route=[Infinity];
  function expect(good,message){if(!good&&violations.length<24)violations.push(message)}
  function sample(pt,i,a,r=0){
   for(const road of roads){
    if(road.i!==i&&road.j!==i)continue;
    const u=sub(pt,road.a),along=clamp(dot(u,road.v),0,road.L);
    const d=rangeXZ(pt,plus(road.a,mul(road.v,along)))-r;
    if(d<route[0])route=[d,i,a.job,road.i,road.j]
   }
   for(let target of [scrollSpot(i),camp(i),...(inhabitants[i]?[npcSpot(i)]:[]),plus(centre(i),[0,0,i?3.5:6.4])]){
    const d=rangeXZ(pt,target)-r;
    if(d<closest[0])closest=[d,i,a.job,sub(target,centre(i))]
   }
   expect(rangeXZ(pt,centre(i))+r<lands[i][3]-.734,'coast '+i+' '+a.job)
  }
  for(const [i,cast] of streets){
   if(i===33){
    arrive(i);
    const point=cast[0].p.slice();clear(point);expect(rangeXZ(point,cast[0].p)===0,'class visible too early');
    quest.cleared.push(i)
   }
   arrive(i);
   expect(roaming()&&enemies().length===0,'combat '+i);
   for(const a of cast){
    crowd++;jobs.add(a.job);
    for(let [x,z,w,h,r] of a.blocks)for(const u of [-w,w])for(const v of [-h,h])sample(xf(a.T,x+u,0,z+v),i,a,r*a.size);
    if(!a.orbit){
     const [x,z]=a.blocks.at(-1),spot=xf(a.T,x,0,z);
     const pt=spot.slice();clear(pt);
     expect(rangeXZ(pt,spot)>.43,'no separation '+i+' '+a.job)
    }
    let offset=null,moving=false;
    for(let j=0;j<61;j++){
     elapsed=.137*j;
     const parts=pose(a);
     if(a.orbit)sample(a.track,i,a,.351);
     for(const [id,matrix] of parts){
      tested++;seen.add(id);
      expect(meshes[id]&&meshes['distant_'+id],'mesh '+id);
      expect(matrix.length===16&&matrix.every(Number.isFinite),'invalid pose '+id);
      if(id.endsWith('_arm')||id.endsWith('_sleeve')){
       const gain=hypot(matrix[4],matrix[5],matrix[6])/a.size;
       reach[a.job]=max(gain,reach[a.job]||0);
       expect(gain<1.12,'arm stretch '+a.job+' '+gain.toFixed(2))
      }
     }
     const head=parts.find(([id])=>id==='civ_'+(a.face||'catHead'))[1];
     if(!offset)offset=head.slice();
     else if(offset.some((n,k)=>abs(n-head[k])>.015))moving=true
    }
    expect(a.job==='weigh'?!moving:moving,'cycle '+a.job)
   }
   for(const road of roads){
    if(i!==road.i&&i!==road.j)continue;
    for(let k=0;k<lands[i][3];k+=.31)for(let side of [-3.34,0,3.34]){
     const v=mul(road.v,i===road.i?k:-k),pt=plus(centre(i),plus(v,[road.v[2]*side,0,-road.v[0]*side]));
     const old=pt.slice();clear(pt);
     expect(rangeXZ(pt,old)===0,'bridge obstructed '+i+' '+road.i+' '+road.j)
    }
   }
   for(let target of [scrollSpot(i),camp(i),...(inhabitants[i]?[npcSpot(i)]:[]),P.pos]){
    const pt=target.slice();clear(pt);expect(rangeXZ(pt,target)===0,'landmark obstructed '+i)
   }
   function suspended(label){
    const original=cast[0].p.slice();
    clear(original);expect(rangeXZ(original,cast[0].p)===0,'obstacle in '+label)
   }
   duel=true;suspended('duel');duel=false;
   mode='panorama';suspended('panorama');mode='play';
   mode='photo';lens={people:false};suspended('photo');mode='play';lens=null;
   reel={};suspended('conversation');reel=null;
   courier={};suspended('courier');courier=null;
   active[i]=cast.length
  }
  // Leaving the covered bowl or sharing sprouts changes the counter.
  arrive(16);
  for(let [option,token] of [[2,'sprouts'],[3,'cover']]){
   quest.vows[1]=option;
   expect(pose(streets.get(16)[0]).some(([m])=>m==='civ_'+token&&meshes[m]),'missing '+token)
  }
  // A quest ending releases the frozen arm of the pear seller.
  arrive(10);quest.cleared.push(13);quest.endings.push('dawn');
  const later=t=>{elapsed=t;return pose(streets.get(10)[0]).find(v=>v[0]==='civ_scaleBeam')[1]};
  expect(later(.35).some((v,j)=>abs(v-later(2.98)[j])>.01),'weight stayed still after dawn');
  expect(closest[0]>3.77,'near a reserved landmark '+JSON.stringify(closest));
  expect(route[0]>3.34,'near a bridge '+JSON.stringify(route));
  return {active,crowd,jobs:[...jobs],meshes:seen.size,tested,route,closest,reach,violations}
 });
 console.log(JSON.stringify(checks));
 if(checks.violations.length)throw Error(checks.violations.join('\n'));
 const selected=process.env.CITIZEN_SHOTS||'market,harbor,whale';
 const frames={
  start:[0,-2],trade:[16,-2],pier:[18,-2],
  market:[16,-1,[-3.47,2.72,9.23],[-2.7,1.741,-9.2],.406],
  harbor:[23,-1,[-2.79,2.64,8.226],[-2.19,1.754,-9.443],.432],
  whale:[31,-1,[.296,2.91,-13.32],[.32,2.21,3.51],.395],
  cape:[0,-1,[.6,1.99,10.634],[0,1.206,-4.29],.422],
  soup:[16,0,[.816,1.81,-4.459],[0,1.445,-.3],.439,.153],
  lamps:[16,2,[.641,1.586,-4.117],[0,1.286,0],.394,3.127],
  net:[18,0,[2.96,2.01,-3.94],[0,.94,-.35],.352,.182],
  letter:[23,0,[-1.26,2.02,-3.294],[0,1.164,-.419],.423,.886],
  read:[23,1,[1.193,1.661,-2.372],[0,1.106,0],.371,2.773],
  cat:[31,3,[1.256,1.358,-2.374],[0,1.295,-.147],.363,.241],
  cloth:[31,2,[.001,1.55,-4.229],[.897,1.016,-.456],.398,1.173],
  pear:[0,0,[1.296,1.997,-3.932],[0,1.36,-.42],.369,.914],
  children:[31,6,[1.35,1.361,-5.267],[0,.91,0],.394,3.417],
  school:[33,0,[3.7,2.121,-4.941],[0,1.183,-1.266],.371,.228]
 };
 for(const [id,args] of Object.entries(frames)){
  if(selected!=='all'&&!selected.split(',').includes(id))continue;
  console.log(await p.evaluate(([i,j,from,to,fov,t])=>{
   arrive(i);elapsed=t??1.576;enterTime=0;
   if(j===-2){cameraStep(0,true);updateHud()}
   else{
    P.fade=B.fade=1;
    const a=HarborLife.streets.get(i)[j];
    const T=a?chain(move(...a.p),ry(a.orbit?0:a.yaw)):move(...centre(i));
    camera=focusPoint(xf(T,...from),xf(T,...to),fov);
    $('hud').hidden=true
   }
   let actual=0,calls=0;
   const meshForStart=new Map(Object.entries(meshes).map(([id,m])=>[m.start,id]));
   const draw=gl.drawArrays.bind(gl),many=gl.drawArraysInstanced.bind(gl);
   function count(start,n,c){if(meshForStart.get(start)?.includes('civ_')){actual+=n*c/3;calls++}}
   gl.drawArrays=(m,l,n)=>{count(l,n,1);draw(m,l,n)};
   gl.drawArraysInstanced=(m,l,n,c)=>{count(l,n,c);many(m,l,n,c)};
   try{render()}finally{gl.drawArrays=draw;gl.drawArraysInstanced=many}
   if(actual<1)throw Error('empty frame '+i);
   return {i,j,calls,triangles:actual}
  },args));await shot('citizens-'+id)
 }
}
