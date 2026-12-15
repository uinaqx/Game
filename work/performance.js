// Visible transforms are grouped per pass. No shadow or reflection borrows the eye's culling results.
let instanceBuffer,batched=[],batchTable=new Map();
const batchScratch=new Float32Array(16*512);
function prepareInstances(){
 instanceBuffer=gpu.createBuffer();gpu.bindBuffer(gpu.ARRAY_BUFFER,instanceBuffer);
 gpu.bufferData(gpu.ARRAY_BUFFER,batchScratch.byteLength,gpu.DYNAMIC_DRAW);
 for(let index=0;index<4;index++){
  const i=3+index;
  gpu.enableVertexAttribArray(i);gpu.vertexAttribPointer(i,4,gpu.FLOAT,false,64,index*16);gpu.vertexAttribDivisor(i,1)
 }
}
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
 gpu.bindBuffer(gpu.ARRAY_BUFFER,instanceBuffer);
 let enabled=false;
 for(let {id,items} of batched){
  const total=items.length;
  if(total===1){
   if(enabled){enabled=false;f1('instanced',0)}
   drawMesh(id,items[0]);items.length=0;continue
  }
  if(!enabled){f1('instanced',1);enabled=true}
  const mesh=meshes[id];
  for(let j=0;j<total;j+=512){
   const count=min(512,total-j);
   for(let i=0;i<count;i++)batchScratch.set(items[i+j],i*16);
   gpu.bufferSubData(gpu.ARRAY_BUFFER,0,batchScratch,0,16*count);
   gpu.drawArraysInstanced(gpu.TRIANGLES,mesh.start,mesh.n,count)
  }
  items.length=0
 }
 if(enabled)f1('instanced',0);batched.length=0
}
// One geometry pass for the compatibility preset. Normal presets retain dynamic shadows
// and reflected geometry, including when the user switches off just the sun shafts.
let lightweight=!!desk?.software||readValue('ashmoon.lite')==='1';
let autoScale=readValue('ashmoon.dynamic')==='1',resolutionFactor=1,fpsTarget=Math.floor(setting('cap',0,0,3));
let fpsVisible=readValue('ashmoon.counter')==='1',frameSample=0,frameWindow=[],fpsLast=0;
const fpsCaps=[0,30,60,120];
let resizing=false;
function measureFrame(ms){
 if(resizing){frameWindow=[];resizing=false;fpsLast=ms;return}
 let d=ms-fpsLast;fpsLast=ms;
 if(d<=0||d>1000||!['menu','play','film','photo','panorama','courierRace'].includes(mode)){frameWindow=[];return}
 frameWindow.push(d);
 if(ms-frameSample<1400||frameWindow.length<8)return;
 const fps=frameWindow.length*1000/frameWindow.reduce((a,b)=>a+b,0);
 if(fpsVisible)$('performance').textContent=Math.round(fps)+' FPS  ·  '+W+' × '+H;
 if(autoScale&&mode!=='photo'){
  const goal=fpsCaps[fpsTarget]===30?30:60;
  if(fps<goal*.83)resolutionFactor=max(.61,resolutionFactor-.087);
  else if(fps>=goal*.98)resolutionFactor=min(1,resolutionFactor+.033)
 }
 frameSample=ms;frameWindow=[]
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
