// Style changes must affect the scene itself, not just the post-process.
// Compare the same pose, camera, time and lighting before and after switching.
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const state=async()=>p.evaluate(()=>[artStyle,$('artChoice')?.textContent,readValue('ashmoon.artStyle')]);
 await p.getByText('游戏设置',{exact:true}).click();
 assert.deepEqual(await state(),[0,'漫画',null]);
 await p.locator('#artChoice').click();
 assert.deepEqual(await state(),[1,'写实','1']);
 await p.reload({waitUntil:'domcontentloaded'});await p.waitForFunction(()=>window.ready);
 assert.equal((await state())[0],1);
 await p.getByText('游戏设置',{exact:true}).click();
 await p.locator('#artChoice').click();
 assert.deepEqual(await state(),[0,'漫画','0']);
 await p.evaluate(()=>{openKing();elapsed=2.47;cameraStep(0,true);weatherVector(true);guideT=enterTime=0;updateHud()});
 for(const id of [0,1,2]){
  const result=await p.evaluate(id=>{
   if(id)switchOption(menuRows.find(row=>row[1]==='artChoice')[2]);
   render();
   const read=()=>{
    const b=new Uint8Array(W*H*4);
    gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,b);
    return b
   };
   const final=read();target(mainRT);const scene=read();target(null);
   const data=[scene,final];
   if(id===0)window.__refStyle=data;
   const compare=data.map((pixels,j)=>{
    let error=0,bright=0;
    const ref=window.__refStyle[j];
    for(let k=0;k<pixels.length;k+=4){
     const y=(pixels[k]+2*pixels[k+1]+pixels[k+2])*.25;
     bright+=y;
     error+=Math.abs(y-(ref[k]+2*ref[k+1]+ref[k+2])*.25)
    }
    return {delta:error/(W*H),mean:bright/(W*H)}
   });
   if(id===2)delete window.__refStyle;
   const shaders=['sky','floor','solid','post'];
   if(mainRT.surface&&!lightweight)shaders.push('resolve');
   const uniforms=shaders.map(key=>{
    const program=programs[key].p;
    return gl.getUniform(program,gl.getUniformLocation(program,'artStyle'))
   });
   gl.bindVertexArray(geo);
   const stride=gl.getVertexAttrib(1,gl.VERTEX_ATTRIB_ARRAY_STRIDE);
   gl.bindVertexArray(null);
   return {compare,uniforms,stride,error:gl.getError()}
  },id);
  console.log('Style',id,result);
  assert.equal(result.error,0);
  assert(result.uniforms.every(v=>v===id%2));
  assert.equal(result.stride,id===1?3:20);
  for(const {delta,mean} of result.compare){
   assert(mean>18&&mean<235,'scene luminance');
   if(id===1)assert(delta>7,'the natural style did not reach the rendered scene');
   if(id===2)assert(delta<1,'returning to the comic style changed the original image')
  }
  if(id!==2)await shot(id?'natural':'comic')
 }
 for(const lite of [false,true]){
  const frame=await p.evaluate(lite=>{
   lightweight=lite;quality=0;beamLevel=0;artStyle=1;W=0;
   render();const pix=new Uint8Array(W*H*4);
   gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,pix);
   let mean=0;for(let i=1;i<pix.length;i+=4)mean+=pix[i];
   return [gl.getError(),mean/(W*H)]
  },lite);
  assert.equal(frame[0],0);assert(frame[1]>18&&frame[1]<235,lite?'compatibility preset':'shafts off')
 }
};
