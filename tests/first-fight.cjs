// Fresh profile, real controls, paused review, saved preferences and alternate entry.
// Hold enemy decisions after the initial timing check to isolate player inputs.
const assert=require('node:assert/strict');
module.exports=async (p,shot)=>{
 const original=p.viewportSize();
 const advance=s=>p.evaluate(s=>{for(let i=0;i<Math.round(s*120);i++)tick(1/120);updateHud()},s);
 const text=()=>p.locator('#firstFight').innerText();
 await p.setViewportSize({width:960,height:540});
 await p.evaluate(()=>{
  writeValue('ashmoon.taught',null);tutorialOn=true;
  openKing();stopVoice();quest.narrative=true;
  const first=watches[0];P.pos=plus(first.spot,mul(first.road.v,-6));
  tour(.01);updateHud()
 });
 assert(await p.evaluate(()=>mode==='play'&&firstFightLive()&&duel&&readValue('ashmoon.taught')==='1'));
 assert.match(await text(),/左键.*连击/);assert.match(await text(),/右键.*重击/);
 await advance(1.8);
 assert(await p.evaluate(()=>P.hp===P.maxhp&&roster.every(a=>a.act==='idle')));
 await p.evaluate(()=>{for(const a of roster)a.wait=120;render();updateHud()});
 await shot('first-contact');
 await p.mouse.click(480,290);
 await advance(.65);
 assert(await p.evaluate(()=>stats.hits>0&&firstFight.step===1));
 assert.match(await text(),/金光.*空格.*弹反/);
 await p.keyboard.down('F1');await advance(.05);
 assert(await p.locator('#firstFight').isHidden());
 await p.keyboard.up('F1');await advance(.05);
 assert(await p.locator('#firstFight').isVisible());
 await p.keyboard.press('Space');await advance(1.6);
 assert.match(await text(),/E.*写意/);
 await p.keyboard.press('e');await advance(.15);
 assert.match(await text(),/换式成功/);
 await advance(1.37);assert.match(await text(),/Q.*一段.*三段/);
 await p.evaluate(()=>{P.q=100;updateHud()});
 assert.match(await text(),/Q.*释放终结技/);
 await p.evaluate(()=>{P.q=48;updateHud()});
 assert.match(await text(),/Q.*耗一段/);
 for(const [width,height] of [[800,450],[1024,768],[1280,720],[2560,1080]]){
  await p.setViewportSize({width,height});
  assert(await p.evaluate(()=>{
   const box=$('firstFight').getBoundingClientRect();
   return box.left>.66*innerWidth&&box.right<innerWidth&&box.top>.27*innerHeight&&box.bottom<.61*innerHeight
    &&$('firstFight').scrollWidth<=$('firstFight').clientWidth+1
  }), 'lesson geometry '+width+'x'+height)
 }
 await p.setViewportSize({width:960,height:540});
 await p.keyboard.press('q');await advance(.05);
 assert(await p.evaluate(()=>P.type==='surge'&&firstFight.spent&&P.q<16));
 await advance(2.6);assert(await p.locator('#firstFight').isHidden());
 async function pauseAction(name){
  await p.keyboard.press('Escape');
  const t=await p.evaluate(()=>clock);await advance(.25);assert.equal(await p.evaluate(()=>clock),t);
  await p.getByRole('button',{name}).click();
  assert.equal(await p.evaluate(()=>mode),'play')
 }
 await pauseAction('重看初战教学');assert(await p.locator('#firstFight').isVisible());
 assert(await p.evaluate(()=>{
  act(B,'stun',1.2);updateHud();return $('firstFight').textContent.includes('处决')
 }));
 await pauseAction('跳过初战教学');assert(await p.locator('#firstFight').isHidden());
 console.log(await p.evaluate(()=>{
  function check(ok,why){if(!ok)throw Error(why)}
  const bridge=()=>{P.pos=watches[0].spot.slice();tour(.01);updateHud()};
  retry();bridge();check(!firstFightLive(),'read profile reactivated');
  retry();writeValue('ashmoon.taught',null);tutorialOn=false;bridge();check(!firstFightLive(),'disabled');
  pauseToggle();reviewFirstFight();tick(.01);check(firstFightLive(),'explicit review');
  retry();tutorialOn=true;writeValue('ashmoon.taught',null);quest.cleared=[2];bridge();
  check(!firstFightLive(),'resumed advanced journey');
  retry();quest.cleared=[];zone=17;P.pos=centre(zone);prepareFoe();tour(.01);tick(.01);
  check(firstFightLive()&&B.skin==='medusa','southern route');
  startGame();updateHud();check(!firstFightLive()&&$('firstFight').hidden,'trial leaked tutorial');
  return 'first-fight inputs, spacing, automatic completion, review, skip and save isolation OK'
 }));
 await p.setViewportSize(original)
}
