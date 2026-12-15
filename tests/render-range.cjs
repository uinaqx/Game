// Run in a fresh, frame-stepped page using node tests/run.cjs tests/render-range.cjs.
// Use synthetic presentation times to distinguish persistent load from single
// frame hitching. Real device performance requires a separately timed run.
module.exports=async p=>console.log(JSON.stringify(await p.evaluate(()=>{
 const assert=(x,s)=>{if(!x)throw Error(s)};
 const info={};
 assert(autoScale,'autoScale did not default to on');
 resizing=true;resolutionFactor=1;fpsTarget=0;let t=1000;measureFrame(t);
 const run=(n,d)=>{while(n-->0)measureFrame(t+=d)};
 run(42,16.667);run(1,370);
 assert(resolutionFactor===1,'one transition should not downscale');
 run(45,33.334);assert(resolutionFactor<1,'sustained 30 fps expected to scale down');
 run(120,70);assert(resolutionFactor===.62,'lower bound');
 info.floorScale=resolutionFactor;
 run(330,16.667);assert(resolutionFactor>.62,'no slow recovery');
 info.recovery=resolutionFactor;
 autoScale=false;resolutionFactor=1;run(60,40);assert(resolutionFactor===1,'disabled');
 autoScale=true;fpsTarget=1;run(60,33.334);assert(resolutionFactor===1,'cap');
 openKing();stopVoice();quality=1;lightweight=false;
 // Count distance/frustum candidates at the balanced preset. This excludes
 // gameplay occluders and decorative inlays. scene-cost.cjs independently
 // checks exact per-pass draw submissions and every transform.
 let counts={before:0,after:0,beforeVerts:0,afterVerts:0,extended:0,first:null,max:0};
 let seed=17533;
 const rnd=()=>((seed=Math.imul(seed,1664525)+1013904223)>>>0)/4294967296;
 let visN=0,skip=0,partial=0,paths=0;
 // Challenge the scissor with long bridges, tight lenses, steep pitch,
 // rolled cameras, and points right on the boundary of each island.
 for(let k=0;k<2400;k++){
   let loc=k%lands.length,pos=centre(loc),rad=lands[loc][3];
   const p=plus(pos,[(rnd()-.5)*125,rnd()*48+.05,(rnd()-.5)*125]);
   let yaw=rnd()*6.2,pitch=(rnd()-.67)*2.1,roll=(rnd()-.5)*2.9;
   if(k%2){
    const focus=focusPoint(p,pos,.51,roll);
    yaw=focus.yaw;pitch=focus.pitch;
   }
   const fov=.18+1.19*rnd();aspect=.86+1.58*rnd();
   camF=[-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)];
   let r0=[cos(yaw),0,-sin(yaw)],u0=cross(r0,camF),cr=cos(roll),sr=sin(roll);
   camRight=plus(mul(r0,cr),mul(u0,sr));camUp=sub(mul(u0,cr),mul(r0,sr));
   VP=mat(perspective(fov,aspect),view(p,camF,camRight,camUp));
   const coverage=floorCoverage(lands[loc],p,fov);
   if(!coverage)skip++;else if(coverage<1)partial++;
   for(let j=0;j<128;j++){
     const a=TAU*rnd(),r=rad*(j%2?rnd():1);
     const q=plus(pos,[cos(a)*r,0,sin(a)*r]);
     const z=dot(sub(q,p),camF);if(z<.055||z>920)continue;
     const [x,y]=xf(VP,...q);if(abs(x)>z||abs(y)>z)continue;
     assert((y/z+1)*.5<=coverage+.00001,'bad crop '+JSON.stringify([p,q,coverage]));
     visN++;
   }
   if(k%3!==0)continue;
   camera={p,pitch,yaw,roll,fov};paths++;
   const planes=clipPlanes(VP),list=nearbyScenery(false,false,false);
   const horizon=(96*max(1,.51/fov))**2;
   for(const item of list){
    let {id,box,kind,r}=item;
    if(!inFrustum(box,planes)||kind.inset)continue;
    const dx=item.p[0]-p[0],dz=item.p[2]-p[2];
    const d2=dx*dx+dz*dz,d=sqrt(d2);
    if(d2>item.range2)continue;
    const old=d>43||kind.small&&d>21?kind.proxy:kind.normal;
    const now=d2>horizon&&d2>item.outline2?kind.horizon:old;
    counts.after++;counts.afterVerts+=meshes[now.id].n;
    if(d>item.far){
     counts.extended++;
     if(!counts.first&&id==='belltower')counts.first={id,far:item.far,d};
    }else{
     counts.before++;counts.beforeVerts+=meshes[old.id].n
    }
    counts.max=max(counts.max,d)
   }
 }
 assert(counts.extended>0&&counts.max>900,'no extended skyline');
 assert(counts.afterVerts<counts.beforeVerts,'skyline LOD did not reduce the vertex budget');
 assert(skip&&partial&&visN>100000,'insufficient floor coverage');
 info.crop={visN,skip,partial,cameras:2400};info.frustum={paths,...counts};
 return info
})))
