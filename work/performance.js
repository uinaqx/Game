// Visible transforms are grouped per pass. No shadow or reflection borrows the eye's culling results.
let batched=[],batchTable=new Map();
// A small uniform palette fits the WebGL 2 minimum of 256 vertex uniform
// vectors. No batch overwrites a vertex buffer still in flight on the GPU.
const batchScratch=new Float32Array(16*32);
function instanceGroup(id){
 let group=batchTable.get(id);
 if(!group){group={id,items:[]};batchTable.set(id,group)}
 return group
}
function queueInstance(group,transform){
 if(!group.items.length)batched.push(group);
 group.items.push(transform)
}
function scheduleMesh(name,transform,far){
 const id=far&&meshes['distant_'+name]?'distant_'+name:name;
 queueInstance(instanceGroup(id),transform)
}
function flushInstances(){
 if(!batched.length)return;
 let enabled=false;
 for(let {id,items} of batched){
  const total=items.length;
  if(total===1){
   if(enabled){enabled=false;f1('instanced',0)}
   drawMesh(id,items[0]);items.length=0;continue
  }
  if(!enabled){f1('instanced',1);enabled=true}
  const mesh=meshes[id];
  for(let j=0;j<total;j+=32){
   const count=min(32,total-j);
   for(let i=0;i<count;i++)batchScratch.set(items[i+j],i*16);
   gpu.uniformMatrix4fv(loc('instanceWorld[0]'),false,batchScratch,0,16*count);
   gpu.drawArraysInstanced(gpu.TRIANGLES,mesh.start,mesh.n,count)
  }
  items.length=0
 }
 if(enabled)f1('instanced',0);batched.length=0
}
// The reflective floor is confined to the current island. A ray grazing its
// farthest point bounds every screen row that can possibly sample the mirror.
// Reserve extra texels in the reflection pass for the shader's ripple offset.
function floorCoverage(area,p,fov){
 const radius=area[3],dy=p[1]-area[1];
 if(dy<=0)return 0;
 if(radius&&!inFrustum([area[0],area[1],area[2],radius,.01,radius],clipPlanes(VP)))return 0;
 if(camUp[1]<.01)return 1;
 const reach=radius?hypot(p[0]-area[0],p[2]-area[2])+radius:Infinity;
 const slope=dy/hypot(dy,reach);
 return clamp(.5+.5*(abs(camRight[1])*fov*aspect-camF[1]-slope)/(camUp[1]*fov))
}
function cropFloor(t,coverage){
 if(coverage>=1)return;
 gpu.enable(gpu.SCISSOR_TEST);
 gpu.scissor(0,0,t.w,min(t.h,Math.ceil(t.h*coverage)+2))
}
// Overlapping masonry and trees can cover a pixel many times. Record their
// nearest surface once, then light only the visible pixels. Colour stays at
// the source precision; world-space normals use 10 bits per component.
const blankPaint=new Float32Array(4);
function freeSurface(t){
 if(!t.surface)return;
 const {paint,normal,fb,resolve}=t.surface;
 gpu.deleteFramebuffer(fb);gpu.deleteFramebuffer(resolve);
 gpu.deleteTexture(paint);gpu.deleteTexture(normal);
 t.surface=null
}
function makeSurface(t){
 if(lightweight||t.w*t.h>4400000||!programs.resolve)return;
 const {w,h}=t,F=gpu.FRAMEBUFFER,K=gpu.TEXTURE_2D,A=gpu.COLOR_ATTACHMENT0;
 const surface=t.surface={w,h,fb:gpu.createFramebuffer(),resolve:gpu.createFramebuffer()};
 function attach(colour,slot){
  gpu.framebufferTexture2D(F,slot,K,colour,0)
 }
 function layer(format){
  const texture=gpu.createTexture();
  gpu.bindTexture(K,texture);
  gpu.texStorage2D(K,1,format,w,h);
  gpu.texParameteri(K,gpu.TEXTURE_MIN_FILTER,gpu.NEAREST);
  gpu.texParameteri(K,gpu.TEXTURE_MAG_FILTER,gpu.NEAREST);
  return texture
 }
 surface.paint=layer(gpu.RGBA8);surface.normal=layer(gpu.RGB10_A2);
 gpu.bindFramebuffer(F,surface.fb);
 attach(surface.paint,A);attach(surface.normal,A+1);attach(t.z,gpu.DEPTH_ATTACHMENT);
 gpu.drawBuffers([A,A+1]);
 const ready=gpu.checkFramebufferStatus(F)===gpu.FRAMEBUFFER_COMPLETE;
 // Resolve into the scene colour alone, never sampling an attached depth texture.
 gpu.bindFramebuffer(F,surface.resolve);attach(t.c,A);
 if(!ready||gpu.checkFramebufferStatus(F)!==gpu.FRAMEBUFFER_COMPLETE)freeSurface(t);
 gpu.bindFramebuffer(F,null)
}
// One geometry pass for the compatibility preset. Normal presets retain dynamic shadows
// and reflected geometry, including when the user switches off just the sun shafts.
let lightweight=!!desk?.software||readValue('ashmoon.lite')==='1';
let autoScale=readValue('ashmoon.dynamic')!=='0',resolutionFactor=1,fpsTarget=Math.floor(setting('cap',0,0,3));
let fpsVisible=readValue('ashmoon.counter')==='1',frameSample=0,frameWindow=[],fpsLast=0;
const fpsCaps=[0,30,60,120];
let resizing=false,stableWindows=0;
function measureFrame(ms){
 if(resizing){frameWindow.length=0;resizing=false;frameSample=fpsLast=ms;stableWindows=0;return}
 let d=ms-fpsLast;fpsLast=ms;
 if(d<=0||d>3000||document.hidden||!['menu','play','film','photo','panorama','courierRace'].includes(mode)){
  frameWindow.length=0;frameSample=ms;stableWindows=0;return
 }
 frameWindow.push(d);
 const total=ms-frameSample,count=frameWindow.length;
 if(count<3||total<1000)return;
 const fps=count*1000/total;
 if(fpsVisible)$('performance').textContent=Math.round(fps)+' FPS  ·  '+W+' × '+H;
 if(autoScale&&mode!=='photo'){
  // One upload, room transition or GC spike should not resize every render
  // target. Recover slowly after a sustained stretch at the target cadence.
  let longest=0;
  for(let i=0;i<count;i++)longest=max(longest,frameWindow[i]);
  const sustained=(count-1)*1000/max(1,total-longest);
  const goal=fpsCaps[fpsTarget]===30?30:60;
  if(sustained<goal*.87){
   const amount=sustained<goal*.58?.17:.08;
   resolutionFactor=max(.62,resolutionFactor-amount);stableWindows=0
  }else if(fps>=goal*.977&&resolutionFactor<1){
   if(++stableWindows>=4){resolutionFactor=min(1,resolutionFactor+.045);stableWindows=0}
  }else stableWindows=0
 }else stableWindows=0;
 frameSample=ms;frameWindow.length=0
}
function graphicsFailure(msg){
 if(window.ready&&mode==='play'&&!closing)pauseToggle();
 window.ready=false;
 $('loading').hidden=false;
 $('status').textContent=msg;
 $('retryRenderer').hidden=false
}
function reenter(){
 try{location.reload()}catch{}
}
canvas.addEventListener('webglcontextlost',e=>{
 e.preventDefault();
 graphicsFailure('显卡连接中断，正在等待恢复。已记录的旅程会保留。');
 if(desk&&!desk.software)setTimeout(()=>{if(gl.isContextLost())desk.retryGL()},2500)
});
canvas.addEventListener('webglcontextrestored',()=>{
 try{
  if(sessionStorage.getItem('ashmoon.contextRetry')==='1'){
   graphicsFailure('画面尚未恢复，请更新显卡驱动或重启游戏。');return
  }
  sessionStorage.setItem('ashmoon.contextRetry','1')
 }catch{}
 reenter()
});
function fitShadow(){
 const n=lightweight?8:[896,1536,2048][quality];
 if(shadowRT?.w===n)return;
 if(shadowRT){gpu.deleteTexture(shadowRT.z);gpu.deleteFramebuffer(shadowRT.fb)}
 shadowRT=rt(n,n,true,true)
}
