// First-use prompts are local, unobtrusive and independent of quest progression.
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const inspect=()=>p.evaluate(()=>[$('firstSteps').hidden,$('firstSteps').textContent,explainKeys]);
 await p.evaluate(()=>{
  writeValue('ashmoon.cuts','skip');embark(false);stopVoice();
  for(let i=0;i<290;i++)tick(.01);
  render();updateHud()
 });
 let a=await inspect();assert.equal(a[0],false);assert.match(a[1],/F1/);await shot('discover-controls');
 await p.keyboard.down('F1');assert.equal((await inspect())[2],true);
 await p.evaluate(()=>contextHelp());assert.equal((await inspect())[0],true);
 await p.keyboard.up('F1');await p.evaluate(()=>{tick(.013);contextHelp()});
 a=await inspect();assert(!a[0]);assert.match(a[1],/手札/);
 await p.evaluate(()=>{
  for(let i=0;i<450;i++)tick(.01);contextHelp()
 });
 assert.equal((await inspect())[0],true);
 await p.evaluate(()=>{P.pos=watches[0].spot.slice();tour(.01)});
 assert(await p.evaluate(()=>{render();updateHud();return mode==='play'&&firstFightLive()&&!$('firstFight').hidden}));await shot('first-steps');
 await p.evaluate(()=>{P.hp=39;P.ghost=54;updateHud()});
 a=await inspect();assert.equal(a[0],false);assert.match(a[1],/恢复/);
 await p.evaluate(()=>{tutorialOn=false;updateHud()});assert.equal((await inspect())[0],true);
 await p.evaluate(()=>{tutorialOn=true;interfaceStyle=2;updatePreferences();contextHelp()});assert.equal((await inspect())[0],true);
 console.log('Keyboard help, first page, bridge lesson and recovery hints')
}
