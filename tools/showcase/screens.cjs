// Front door and first steps on a fresh profile. The only inputs are normal
// keys. Capture the live game and DOM together. No retouching or overlays.
const assert=require('node:assert/strict');
module.exports=async(page,shot)=>{
 const capture=async(name,screen)=>{
  await page.evaluate(async modeWanted=>{
   if(mode!==modeWanted)throw Error('expected '+modeWanted+' got '+mode);
   await document.fonts.ready;
   const visible=[...document.images].filter(img=>img.offsetWidth);
   await Promise.all(visible.map(img=>img.decode()));
   const sim=camera;
   if(mode==='play'){camera={...sim,p:sim.p.slice()};cameraEffects();openSight(.016)}
   render();updateHud();camera=sim;
  },screen);
  await shot(name)
 };
 const advance=t=>page.evaluate(secs=>{
  for(let n=0;n<Math.round(secs*120);n++)tick(1/120);
 },t);
 const key=k=>page.keyboard.press(k);
 await advance(1.8);await capture('AshenMoon-Title','menu');
 await key('Enter');assert.equal(await page.evaluate(()=>mode),'film');await key('Escape');
 await advance(10.5);
 assert.equal(await page.evaluate(()=>[mode,zone,detailVisible()].join()),'play,0,false');
 await capture('AshenMoon-Cape','play');
 await page.keyboard.down('F1');
 try{
  assert(await page.evaluate(()=>detailVisible()));
  await capture('AshenMoon-Controls','play')
 }finally{await page.keyboard.up('F1')}
 assert(!(await page.evaluate(()=>detailVisible())));
 await key('Tab');await capture('AshenMoon-Map','atlas');await key('Escape');
 await key('Escape');await capture('AshenMoon-Pause','pause');
 await key('ArrowDown');await key('Enter');await capture('AshenMoon-Manual','help');
 await key('Escape');await key('Escape');await key('n');
 await capture('AshenMoon-Journal','library');await key('Escape');
 console.log('Final screen proof',await page.evaluate(()=>[mode,zone,W,H,gl.getError()]))
}
