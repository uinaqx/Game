// Run with: node work/test.cjs check rays.cjs
// Test on an isolated file: URL. Nothing is written to the player's save.
module.exports=async(p,shot)=>{
 const errors=[];
 p.on('pageerror',e=>errors.push(e.message));
 p.on('console',m=>{if(/GL_INVALID|CONTEXT_LOST|lost context/i.test(m.text()))errors.push(m.text())});
 const check=async(level,at)=>{
  const state=await p.evaluate(()=>[beamLevel,mode,gl.isContextLost(),gl.getError()]);
  if(state.join()!==[level,at,false,0].join())throw Error('Unexpected lighting setting '+state)
 };
 await check(2,'menu');
 await p.keyboard.press('h');await check(0,'menu');
 await p.keyboard.press('h');await check(2,'menu');
 await p.getByText('游戏设置',{exact:true}).click();await check(2,'settings');await shot('options');
 await p.keyboard.press('h');await check(0,'settings');
 await p.keyboard.press('h');await check(2,'settings');
 for(let n of [3,0,1,2,3]){
  await p.locator('#shafts').click();
  await check(n,'settings');
  if(!(await p.locator('#shafts').textContent()).includes(['关闭','柔和','标准','强烈'][n]))throw Error('label');
 }
 await p.reload();await p.waitForFunction(()=>window.ready);await check(3,'menu');
 await p.getByText('踏入王国',{exact:true}).click();await check(3,'film');await p.keyboard.press('Escape');await check(3,'play');
 await p.keyboard.press('h');await check(0,'play');
 await p.keyboard.press('h');await check(3,'play');
 await p.keyboard.press('Escape');await p.locator('#sheet').getByText('游戏设置',{exact:true}).click();
 for(let n of [0,1,2]){await p.locator('#shafts').click();await check(n,'settings')}
 await p.keyboard.press('Escape');await p.keyboard.press('Escape');await check(2,'play');
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});
 await p.waitForTimeout(130);
 const result=await p.evaluate(()=>{
  writeValue('ashmoon.cuts','skip');let frames=0;
  function draw(){
   render();frames++;
   if(gl.isContextLost()||gl.getError())throw Error('WebGL at frame '+frames);
  }
  function average(level){
   beamLevel=level;draw();
   const bytes=new Uint8Array(W*H*4);
   gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,bytes);
   let total=0,lit=0,clipped=0;
   for(let i=0;i<bytes.length;i+=4){
    total+=.21*bytes[i]+.72*bytes[i+1]+.07*bytes[i+2];
    if(bytes[i]>200&&bytes[i+1]>155)lit++;
    if(bytes[i]>253&&bytes[i+1]>253&&bytes[i+2]>253)clipped++;
   }
   return [total/W/H,lit/W/H,clipped/W/H].map(x=>+x.toFixed(4));
  }
  elapsed=.28;cameraStep(0,true);enterTime=guideT=0;
  let shades=[0,1,2,3].map(average);
  if(!(shades[1][0]+1<shades[2][0]&&shades[2][0]+1<shades[3][0]&&shades[3][2]<.13))
   throw Error('No separation between settings or highlights clipped '+JSON.stringify(shades));
  // Freeze gameplay and query just the in-scattering buffer. Removing
  // all shadow-casters must increase its first channel. Do not change the
  // scene's colour, the eye or its depth. The next render recreates the map.
  let original=SunShafts.integrate,unshadowed=false,levels=[];
  beamLevel=2;
  SunShafts.integrate=(common,screen)=>{
   if(unshadowed){target(shadowRT);gl.clear(gl.DEPTH_BUFFER_BIT)}
   original(common,screen);
   let [,,w,h]=gl.getParameter(gl.VIEWPORT);
   const sample=new Uint8Array(w*h*4);
   gl.readPixels(0,0,w,h,gl.RGBA,gl.UNSIGNED_BYTE,sample);
   let n=0;for(let i=0;i<sample.length;i+=4)n+=sample[i];
   levels.push(+(n/(w*h)).toFixed(3));
  };
  try{draw();unshadowed=true;draw()}finally{SunShafts.integrate=original}
  if(!(levels[1]>levels[0]+.02))throw Error('No volume shadow response '+levels);
  for(let q of [2,0,1]){
   quality=q;
   for(let fog of [2,0,1]){
    mistLevel=fog;
    for(let level of [0,1,3,2]){beamLevel=level;draw()}
   }
  }
  // Hit every region, every panorama, all arenas and slowly crossing shadows.
  for(let i=0;i<lands.length;i++){
   arrive(i);
   for(let a=0;a<8;a++){freeYaw=a*Math.PI*.25;cameraStep(0,true);tick(1/120);draw()}
  }
  mode='panorama';
  for(let s=0;s<panoramas.length;s++){surveyT=s*8+3;skyView(0);draw()}
  quest=null;
  for(let j=0;j<huntBook.length;j++){
   startHunt(j);
   for(let k=0;k<22;k++){for(let n=0;n<12;n++)tick(1/120);draw()}
  }
  const pixel=new Uint8Array(4);gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel);
  if(gl.isContextLost()||gl.getError())throw Error('context lost at end');
  return {frames,shades,shadowTest:levels,isles:lands.length,quality,mistLevel,beamLevel};
 });
 if(errors.length)throw Error(errors.join(' / '));
 console.log(JSON.stringify(result))
}
