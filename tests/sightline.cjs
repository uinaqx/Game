// Verify the exported ramps, physical camera clearance and actor visibility.
// Use SIGHT_STILLS=1 to save the matched scenes before and after the boom solve.
const assert=require('node:assert/strict');
module.exports=async (p,shot)=>{
 const geometry=await p.evaluate(async()=>{
  const bytes=await assetBytes(DATA),raw=await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
  const start=4+new DataView(raw).getUint32(0,true),v=new DataView(raw,start);
  let pairs=0,vertices=0,high=-Infinity;
  for(const r of roads){
   const positions=new Map();
   for(const prefix of ['road','distant_road']){
    const id=prefix+r.i+'_'+r.j,mesh=meshes[id];
    if(!mesh)throw Error('missing bridge '+id);
    for(let i=20*mesh.start;i<20*(mesh.start+mesh.n);i+=20){
     const x=v.getFloat32(i,true),y=v.getFloat32(i+4,true),z=v.getFloat32(i+8,true);
     const dx=x-r.a[0],dz=z-r.a[2],t=dx*r.v[0]+dz*r.v[2],side=dz*r.v[0]-dx*r.v[2];
     if(abs(side)>3.35)continue;
     const h=mix(r.a[1],r.b[1],clamp((t-r.lo)/(r.hi-r.lo)));
     if(y-h>.075)throw Error('pier or inlay above deck: '+[id,x,y,z,h]);
     high=max(high,y-h);vertices++;
     const key=x+','+z;
     if(prefix==='road'){
      if(!positions.has(key))positions.set(key,new Set());
      positions.get(key).add(y)
     }else if(!positions.get(key)?.has(y))throw Error('LOD mismatch '+[id,x,y,z])
    }
   }
   pairs++
  }
  return {pairs,vertices,high}
 });
 assert.equal(geometry.pairs,65);console.log('bridge meshes',geometry);
 const report=await p.evaluate(()=>{
  const ok=(value,msg)=>{if(!value)throw Error(msg)};
  const exact=(a,b)=>a.pitch===b.pitch&&a.yaw===b.yaw&&a.fov===b.fov&&a.roll===b.roll&&a.p.every((v,i)=>v===b.p[i]);
  function view(dt=0){
   cameraStep(1/120,true);
   const base=camera;
   camera={...base,p:base.p.slice()};cameraEffects();
   const before={...camera,p:camera.p.slice()};
   const pos=P.pos.slice(),yaw=P.yaw,angle=freeYaw;
   openSight(dt);
   const c=camera;
   ok(P.pos.every((v,i)=>v===pos[i])&&P.yaw===yaw&&angle===freeYaw,'simulation changed');
   ok([...c.p,c.pitch,c.yaw,c.fov,c.roll,...(c.ramp||[])].every(Number.isFinite)&&c.yaw===before.yaw&&c.roll===before.roll,'unstable view');
   camera=base;
   return [c,before]
  }
  toMenu();openKing();
  for(let i=0;i<lands.length;i++){
   arrive(i);
   const [c,original]=view();ok(exact(c,original),'unnecessary movement on arrival '+i)
  }
  let sweeps=0,margin=Infinity,clear=0;
  for(const r of roads){
   const heading=atan2(r.v[0],r.v[2]);
   for(const fraction of [.02,.14,.37,.55,.95])for(const side of [-2.9,0,2.9]){
    const along=mix(r.lo,r.hi,fraction);
    P.pos=bridgePoint(r,along,side);zone=along<r.L*.5?r.i:r.j;
    for(const pitch of [-.72,-.12,.22])for(let i=0;i<12;i++){
     look=pitch;freeYaw=heading+i*PI/6;
     const [c,base]=view(),[x,y,z]=c.p;
     const s=(x-r.a[0])*r.v[0]+(z-r.a[2])*r.v[2],across=(z-r.a[2])*r.v[0]-(x-r.a[0])*r.v[2];
     if(exact(c,base))clear++;
     if(s>=r.lo&&s<=r.hi&&abs(across)<4.13){
      const deck=mix(r.a[1],r.b[1],(s-r.lo)/(r.hi-r.lo));
      margin=min(margin,y-deck);
      ok(c.ramp&&abs(c.ramp[2]-deck)<.001,'shader and movement planes disagree '+[r.i,r.j])
     }
     sweeps++
    }
   }
  }
  ok(margin>.50,'camera under bridge '+margin);
  ok(clear>sweeps*.65,'over-active camera');
  // Cross the upper landing obliquely. The camera may already be over
  // the island while the character is still climbing the ramp.
  const landing=[],steep=roads.find(r=>r.i===16&&r.j===23);
  for(const hz of [30,60,120]){
   let jump=0,minGap=Infinity;
   for(const side of [-3.21,0,3.21])for(const facing of [0,-1.14,.39,.74]){
    let last=null;
    for(let s=steep.lo-9;s<=steep.hi+9;s+=7.4/hz){
     zone=s<steep.L*.5?steep.i:steep.j;
     P.pos=bridgePoint(steep,s,side);look=.17;freeYaw=facing;
     const [c,base]=view(last?1/hz:0);
     const rise=c.p[1]-base.p[1];
     if(last)jump=max(jump,abs(rise-last.rise));
     last={rise};
     const dx=c.p[0]-steep.a[0],dz=c.p[2]-steep.a[2];
     if(abs(dx)<4.13&&dz>=steep.lo&&dz<=steep.hi){
      const h=mix(steep.a[1],steep.b[1],(dz-steep.lo)/(steep.hi-steep.lo));
      minGap=min(minGap,c.p[1]-h)
     }
    }
   }
   landing.push({hz,minGap,jump});
   ok(minGap>.28&&jump<.42,'abrupt or buried landing '+[hz,jump,minGap])
  }
  arrive(0);
  const responses=[];
  for(const hz of [30,60,120]){
   const dt=1/hz;
   P.pos=plus(centre(0),[1.45,0,-10.69]);freeYaw=0;look=-.12;
   const start=rangeXZ(view()[0].p,P.pos);
   let previous=start,minDistance=start,maxStep=0;
   for(let k=0;k<hz*3;k++){
    if(k<hz)worldStep(P,-PI/2,3.9*dt);
    const distance=rangeXZ(view(dt)[0].p,P.pos);
    minDistance=min(minDistance,distance);maxStep=max(maxStep,abs(distance-previous));previous=distance
   }
   ok(minDistance>2.89&&minDistance<3.22&&abs(previous-start)<.01&&maxStep<.79,'camera recovery '+[hz,minDistance,start,previous,maxStep]);
   responses.push({hz,minDistance,maxStep})
  }
  // A hard cut to another island must not keep the previous compression.
  P.pos=plus(centre(0),[3.45,0,-10.69]);view();
  arrive(1);ok(exact(...view(1/60)),'old boom after a warp');
  for(const test of ['menu','photo','panorama','film','conversation','courierRace','pause']){
   mode=test;
   const base=camera;camera={...base,p:base.p.slice()};openSight(.016);
   ok(exact(camera,base)&&!camera.ramp,'override '+test);camera=base
  }
  mode='play';toMenu();startHunt(0);opening=0;
  for(const r of [0,9.8,10.26])for(let turn=0;turn<24;turn++){
   P.pos=[r*sin(turn*PI/12),0,r*cos(turn*PI/12)];const [c]=view();
   ok(rangeXZ(c.p,P.pos)>2.6,'arena view inside cape')
  }
  huntReturn();toMenu();
  return {sweeps,clear,margin,landing,responses}
 });
 console.log('camera',JSON.stringify(report));
 const records=[];
 for(const scene of ['road','shrine','maple','bell','arch']){
  const samples=[];
  for(const solve of [false,true]){
   samples.push(await p.evaluate(([scene,solve])=>{
    toMenu();openKing();arrive(scene==='road'?23:scene==='maple'?7:scene==='bell'?19:0);
    if(scene==='road'){
     const r=roads.find(r=>r.i===16&&r.j===23);
     P.pos=bridgePoint(r,mix(r.lo,r.hi,.68),0)
    }else P.pos=plus(centre(zone),{shrine:[3.451,0,-10.69],maple:[1.615,0,17.851],bell:[-.083,0,-5.34],arch:[0,0,-11.54]}[scene]);
    freeYaw=0;look=scene==='road'?.17:-.12;P.yaw=P.gaitYaw=0;
    elapsed=2.431;enterTime=guideT=0;stopVoice();P.pace=0;pose(P,false);cameraStep(0,true);
    for(let n=0;n<40;n++)Mantle.update(P,.01);
    $('hud').hidden=true;
    const base=camera;
    camera={...base,p:base.p.slice()};cameraEffects();if(solve)openSight(0);
    render();
    const pixels=new Uint8Array(W*H*4);
    target(mainRT);gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,pixels);target(null);
    let actor=0;
    // The opaque target stores 0.224 in the main actor's classification mask.
    for(let i=3;i<pixels.length;i+=4)if(pixels[i]===57)actor++;
    const result={actor,total:W*H,p:camera.p};
    camera=base;
    if(gl.isContextLost()||gl.getError())throw Error('WebGL failed at '+scene);
    return result
   },[scene,solve]));
   if(process.env.SIGHT_STILLS==='1')await shot('sight-'+scene+(solve?'-clear':'-before'))
  }
  const [before,after]=samples;
  assert(after.actor/after.total>.018,scene+' missing actor');
  if(scene==='arch'){
   assert.deepEqual(before.p,after.p);
   assert.equal(before.actor,after.actor,'gate aperture changed')
  }else assert(after.actor>before.actor*1.38,scene+' still blocked '+[before.actor,after.actor]);
  records.push([scene,before.actor,after.actor])
 }
 console.log('opaque actor pixels before and after',records);
 await p.evaluate(()=>toMenu())
}
