// Guard must be active synchronously, even if no simulation step follows the input.
module.exports=async p=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>0});
 await p.waitForTimeout(150);
 const result=await p.evaluate(()=>{
  let total=0,windups=0,impacts=0,recoveries=0,parries=0;
  const check=(ok,what)=>{if(!ok)throw Error(what)};
  startGame();
  function setup(){
   spawn(0);opening=0;P.pos=[0,0,.94];B.pos=[0,0,-1];B.wait=3;stats.parries=0;
   cameraStep(0,true);pose(P,false);pose(B,false)
  }
  for(let normal of [true,false])for(let kind of ['cut','back','third','heavy'])for(let step of [1/100,1/120,1/144])for(let state of ['first','mid','preHit','impact','after','end'])for(let low of [true,false]){
   setup();standard=normal;
   if(kind==='back'||kind==='third'){P.combo=kind==='back'?0:1;P.comboT=.8}
   const attack=kind==='heavy'?'heavy':'light';
   P.st=low?(attack==='light'?15:29):100;
   push(attack);playerAction();check(ordinaryAttack(),'not attacking');
   const when={first:0,mid:P.wind*.5,preHit:P.wind-step/2,impact:P.wind,after:P.wind+.07,end:P.dur-.004}[state];
   for(let i=0;i<180&&P.t<when-1e-8;i++)tick(Math.min(step,when-P.t));
   if(state==='impact'&&!P.done)tick(.000001);
   if(state==='impact'){check(freeze>0,'missing hitstop');impacts++}
   else if(P.done)recoveries++;else windups++;
   let before=B.hp,wasDone=P.done;
   check(wasDone===['impact','after','end'].includes(state),kind+' '+state);
   attackEnemy('cut');B.t=B.wind-parryWindow();
   push('light');push('guard');
   check(P.act==='guard'&&P.t===0&&guardLive()&&covered(),'guard not instant '+kind+' '+state);
   check(!queue&&P.trail.length===0&&!freeze,'stale attack or hitstop');
   if(low)check(P.st===0,'low stamina should clamp');
   push('light');push('heavy');check(!queue,'mashing overrode defense');
   for(let i=0;i<Math.ceil((parryWindow()+.282)/step);i++)tick(step);
   check(stats.parries===1&&P.hp===P.maxhp,'parry lost at boundary '+[normal,kind,step,state,low]);
   check(B.hp===before&&(wasDone?before<B.maxhp:before===B.maxhp),'phantom hit');
   total++;parries+=stats.parries
  }
  setup();push('heavy');playerAction();push('roll');check(P.act==='roll'&&P.inv>0,'roll cancel');
  setup();push('light');playerAction();attackEnemy('whirl');B.t=B.wind-.11;push('guard');
  for(let i=0;i<25;i++)tick(.008);check(P.hp<100&&!stats.parries,'red blocked');
  setup();let pad={connected:true,buttons:Array.from({length:16},()=>({pressed:false,value:0})),axes:[0,0]};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
  push('heavy');playerAction();pad.buttons[4].pressed=true;pad.buttons[5].pressed=true;gamepad();
  check(P.act==='guard'&&!queue,'L1/R1 interference');pad.buttons[4].pressed=pad.buttons[5].pressed=false;gamepad();delete navigator.getGamepads;
  return {total,windups,impacts,recoveries,parries}
 });console.log(result);
 for(const input of ['Space','g','l','middle']){
  await p.evaluate(()=>{
   spawn(0);opening=0;B.wait=3;P.pos=[0,0,1];B.pos=[0,0,-1];standard=true;uiMode()
  });
  await p.keyboard.press('k');
  await p.evaluate(()=>{
   tick(.008);for(let i=0;i<52;i++)tick(.008);
   if(!ordinaryAttack()||freeze<=0)throw Error('setup needs heavy hitstop');
   attackEnemy('cut');B.t=B.wind-.211;
  });
  if(input==='middle')await p.mouse.click(580,380,{button:'middle'});else await p.keyboard.press(input);
  await p.mouse.click(580,380);
  await p.evaluate(()=>{
   if(P.act!=='guard'||!covered()||queue||freeze!==0||P.t!==0)throw Error('real input not applied');
   updateHud();render();
   if($('tele').textContent!=='已架招')throw Error('HUD feedback missing')
  });
  console.log(input,'immediate guard during hitstop, before next frame')
 }
 await p.evaluate(()=>{
   spawn(0);opening=0;B.wait=8;P.pos=[0,0,1];B.pos=[0,0,-1];uiMode();
   if(Object.keys(keyNames).filter(k=>keyNames[k]==='roll').sort().join()!=='ShiftLeft,ShiftRight')throw Error('roll bindings')
 });
 await p.keyboard.down('Space');
 await p.evaluate(()=>{
   if(P.act!=='guard'||!guardLive()||P.inv>0)throw Error('Space must guard on keydown');
   for(let i=0;i<155;i++)tick(.008);
   if(P.act!=='guard'||guardLive())throw Error('Space hold');
 });
 await p.keyboard.up('Space');
 await p.evaluate(()=>{
   for(let i=0;i<45;i++)tick(.008);
   if(P.act!=='idle')throw Error('guard release');
   attackEnemy('cut');B.t=B.wind-.21;updateHud();
   if(!$('tele').textContent.includes('空格'))throw Error('cue binding')
 });
 await p.keyboard.press('Space');
 await p.evaluate(()=>{
   let count=stats.parries;for(let i=0;i<40;i++)tick(.008);
   if(stats.parries!==count+1||!camRig.active)throw Error('Space parry')
 });
 console.log('Space guard, hold, release, cue and actual parry passed')
}

