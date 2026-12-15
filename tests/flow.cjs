// Exercise the physical mouse buttons, numeric fallback, old binding migration
// and display timing with deterministic refresh intervals.
module.exports=async(p,shot)=>{
 const assert=require('node:assert/strict');
 console.log('Frame caps',await p.evaluate(()=>{
  const results=[];
  for(const hz of [60,75,90,120,144,165,240]){
   for(const cap of [30,60,120,0]){
    nextPresent=previousLimit=0;
    let shown=0;
    for(let i=0;i<hz*10;i++)if(frameDue(1+i*1000/hz,cap))shown++;
    if(Math.abs(shown/10-Math.min(hz,cap||hz))>.1)throw Error([hz,cap,shown]);
    results.push([hz,cap,shown/10])
   }
  }
  const old=readValue('ashmoon.keys');
  writeValue('ashmoon.keys',JSON.stringify({KeyJ:'KeyJ',KeyK:'KeyK',KeyW:'Digit1',KeyQ:'KeyQ'}));
  const q=readBinds();
  if(new Set(Object.values(q)).size!==controls.length||q.KeyW!=='Digit1'||q.KeyK!=='Digit2')throw Error('migrate defaults and keep swaps');
  writeValue('ashmoon.keys',old);
  nextPresent=previousLimit=0;
  startHunt(0);opening=0;B.wait=20;P.pos=[0,0,1];B.pos=[0,0,-1];
  P.q=78;P.st=100;pose(P,false);pose(B,false);cameraStep(0,true);render();updateHud();
  return results
 }));
 assert.deepEqual(await p.evaluate(()=>[bound('KeyJ'),bound('KeyK'),bound('KeyQ'),bound('KeyE'),bound('KeyT')]),['1','2','Q','E','T']);
 for(const k of ['j','k','l'])await p.keyboard.press(k);
 assert.equal(await p.evaluate(()=>{tick(.008);return P.act}),'idle');
 await p.evaluate(()=>{
  const rail=$('qRail');
  if(!rail.offsetWidth||!$('qKey').offsetWidth||$('finNumber').textContent!=='2 / 3'||$('finName').textContent!=='飞瀑')throw Error('two bars');
  for(const pseudo of [':before',':after'])if(getComputedStyle(rail,pseudo).content==='none')throw Error('missing segment');
 });
 await shot('two-bars');
 await p.mouse.move(410,276);await p.mouse.down({button:'right'});
 assert.equal(await p.evaluate(()=>{tick(.008);return P.type==='heavy'&&holdingHeavy()}),true);
 await p.evaluate(()=>{
  for(let i=0;i<200&&P.type!=='stillWater';i++)tick(.008);
  if(P.type!=='stillWater')throw Error('no mouse charge');
  for(let i=0;i<56;i++)tick(.008)
 });
 await p.mouse.up({button:'right'});
 assert.equal(await p.evaluate(()=>{tick(.008);return P.type==='fullMoon'&&!holdingHeavy()}),true);
 await p.evaluate(()=>{startHunt(1);opening=0;P.q=100;B.wait=88;cameraStep(0,true);render();updateHud()});
 await shot('three-bars');
 await p.keyboard.press('e');
 assert.equal(await p.evaluate(()=>P.stance),1);
 await p.keyboard.press('q');
 assert.equal(await p.evaluate(()=>!!rain&&P.q===0),true);
 await p.evaluate(()=>{endRain(true);toMenu();openKing();quest.narrative=true;enterTime=0;cameraStep(0,true);render();updateHud()});
 await p.keyboard.press('t');
 await p.evaluate(()=>{render();updateHud()});await shot('journey-route');
 await p.keyboard.press('t');
 await p.evaluate(()=>{P.pos=watches[0].spot.slice();tour(.01);P.q=44;cameraStep(0,true);render();updateHud()});
 await shot('first-contact');
 await p.keyboard.press('Escape');
 await p.evaluate(()=>{if(!canReviewFight()||!firstFightLive())throw Error('first fight action');reviewFirstFight()});
 await p.keyboard.press('2');await p.evaluate(()=>{tick(.008);if(P.type!=='heavy')throw Error('number key heavy')});
 console.log('Physical controls and three-part HUD OK')
}
