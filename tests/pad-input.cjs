const assert=require('node:assert/strict');
const {withStandardPad}=require('./pad-travel.cjs');

module.exports=async page=>withStandardPad(page,async()=>{
 await page.evaluate(async()=>{
  const {tap,poll,check,at,slots,pad,makePad}=padQA;
  const disconnect=()=>{slots.length=0;gamepad()};
  const reconnect=()=>{slots.push(pad);poll(0);poll(0)};
  const resume=()=>{poll();tap(0)};
  function loseFocus(){
   window.dispatchEvent(new Event('blur'));
   try{poll(0);poll()}finally{window.dispatchEvent(new Event('focus'))}
   poll(0);poll(0)
  }
  function moveFrom(selector,dir){
   const i=opts.findIndex(b=>b.matches(selector));
   check(i>=0,'Missing origin '+selector);select(i,false);tap(dir);
   const dest=opts[selected];check(dest&&!dest.disabled&&dest.getClientRects().length,'Invalid focus '+selector)
  }

  // Left stick and D-pad share a navigation edge. Noise cannot repeat a held direction.
  page('classroom');tap(13);const row=selected;select(0,false);
  pad.axes[1]=.85;poll(13);check(selected===row,'D-pad + stick advanced twice');
  for(const v of [.678,.687,.677,.69]){pad.axes[1]=v;poll();check(selected===row,'Stick chatter')}
  pad.axes[1]=0;poll();pad.axes[1]=.85;poll();check(selected!==row,'Neutral did not re-arm');
  pad.axes[1]=0;poll();

  toMenu();page('settings');showOptions('bindings');tap(0);
  const key=capturingCode;
  opts[3].dispatchEvent(new PointerEvent('pointermove',{bubbles:true,pointerType:'mouse'}));
  check(opts[selected].dataset.key===key,'Mouse hover changed capture focus');
  tap(13);tap(0);
  check(key&&capturingCode===key&&opts[selected].dataset.key===key,'Capture moved to a different key');
  tap(1);at('bindings');check(!capturingCode,'Capture unresolved');

  toMenu();page('help');tap(4);
  const rows=[...document.querySelectorAll('.manualKeys [role="row"]')];
  const lock=rows.find(b=>b.firstElementChild?.textContent==='锁定 / 释放鼠标');
  check(lock&&!lock.lastElementChild.textContent.includes('右摇杆'),'Right stick mislabeled as pointer lock');

  // Use a replay so A+B cannot accidentally pass because there was a saved journey.
  toMenu();openGallery();tap(0,1);at('film');check(reel.index===0,'Opening skipped');
  loseFocus();check(reel?.paused,'Replay ran during blur or held reconnect');poll();
  tap(9);check(!reel.paused,'Replay did not resume');tap(1);at('library');
  changeShelf('medals');check($('folioPrev').disabled,'Expected first medals page');
  select(opts.indexOf($('folioPrev'))-1,false);tap(13);
  check(!opts[selected].disabled,'Focused disabled previous page');tap(1);at('menu');

  openKing();stopVoice();pauseToggle();
  const stance=P.stance;
  tap(0,13);at('play');check(P.stance===stance,'Resume changed stance');
  tap(9);tap(0,5);at('play');check(!queue,'Resume queued an attack');
  tap(9);poll(0,4);poll(4);at('play');check(!holdingGuard(),'Held shoulder leaked on resume');
  poll();poll(4);check(holdingGuard(),'Guard not re-armed');poll();

  tap(8);await Promise.resolve();at('atlas');
  select(opts.indexOf($('chartHelp')),false);tap(0);check(!$('chartGuide').hidden,'Legend did not open');
  tap(1);at('atlas');check($('chartGuide').hidden,'Back did not dismiss legend first');
  check($('pinButton').disabled,'Expected current island');
  moveFrom('[data-chart-layer="3"]',13);inspectLand(4);
  check($('jumpButton').disabled,'Expected unvisited island');
  moveFrom('#chartClose',12);tap(1,13);at('play');check(P.stance===stance,'Map exit changed stance');

  openPhoto();tap(9);at('photo');check(lens.panel==='help','Menu must open photo help on a 17-button pad');
  const guide=$('lensPopup'),box=guide.getBoundingClientRect();
  check(box.left>=0&&box.top>=0&&box.right<=innerWidth&&box.bottom<=innerHeight&&
   guide.scrollHeight<=guide.clientHeight+1&&guide.scrollWidth<=guide.clientWidth+1,'Clipped controller guide');
  const {output,exposure,style,sky,people}=lens,rawEdge=readValue('ashmoon.photoEdge');
  try{
   tap(4);check(lens.exposure<exposure&&lens.style===style,'LB changed color instead of exposure');
   tap(5);check(Math.abs(lens.exposure-exposure)<.001&&lens.sky===sky,'RB changed weather instead of exposure');
   tap(2);check(lens.output!==output&&lens.people===people,'X changed actors instead of output');
   tap(9);check(!lens.panel,'Help stayed open');tap(4);tap(5);tap(2);
   check(lens.style!==style&&lens.sky!==sky&&lens.people!==people,'Photo controls did not recover')
  }finally{writeValue('ashmoon.photoEdge',rawEdge)}
  tap(1);at('play');

  // Fake focus transitions exercise the game listener, without moving the host window.
  loseFocus();at('pause');resume();at('play');
  const original=Object.getOwnPropertyDescriptor(document,'hasFocus');
  pauseToggle();Object.defineProperty(document,'hasFocus',{configurable:true,value:()=>false});
  try{tap(0);at('pause')}finally{
   if(original)Object.defineProperty(document,'hasFocus',original);else delete document.hasFocus
  }
  resume();at('play');

  usePad(false);pad.axes[2]=.75;poll();check(isPad&&axisR[0]>.5,'Right stick did not activate pad');
  pad.axes[2]=0;disconnect();at('pause');check(!axisR[0],'Stale camera axis');
  reconnect();at('pause');resume();at('play');

  // Standby pad can take over. Disconnecting the active one must not transfer held input.
  const other=makePad(1);slots.push(other);other.axes[0]=.8;poll();
  check(stick[0]>.6,'Second pad ignored');
  const pulses=[],oldRumble=rumbleOn,oldTime=lastVibrate;
  try{
   for(const p of slots)p.vibrationActuator={playEffect:async()=>{pulses.push(p.index)}};
   rumbleOn=true;lastVibrate=-10;tactile();
   check(pulses.join()==='1','Rumble went to the wrong controller')
  }finally{rumbleOn=oldRumble;lastVibrate=oldTime;for(const p of slots)delete p.vibrationActuator}
  slots.pop();pad.axes[0]=1;poll(0);poll(0);at('pause');check(!stick[0],'Standby stick leaked');
  pad.axes[0]=0;resume();at('play');

  toMenu();page('courier');FlightPost.brief(1);FlightPost.begin(true);
  loseFocus();at('courierPause');resume();at('courierRace');
  disconnect();at('courierPause');reconnect();at('courierPause');resume();at('courierRace');
  FlightPost.advance(courier.ready+.05);tap(9);at('courierPause');
  const energy=courier.energy;poll(0);at('courierRace');FlightPost.advance(.14);
  check(!courier.boost&&courier.energy>=energy,'Confirm consumed flight energy');poll();
  poll(2);FlightPost.advance(.05);check(courier.brake,'Brake not active');
  poll(2,9);at('courierPause');poll(2,0);at('courierRace');FlightPost.advance(.05);
  check(!courier.boost&&!courier.brake,'Pause chord leaked into flight controls');poll();
  FlightPost.leave();page('classroom');startStudy(0);tap(4);
  disconnect();at('pause');reconnect();at('pause');resume();at('play');leaveStudy();toMenu()
 });
 await keyboardTransitions(page);
 console.log('Simulated 17-button pad chords, focus, hotplug, device handoff and keyboard remaps passed')
});

async function keyboardTransitions(page){
 const prior=await page.evaluate(()=>({bindings:{...bindings},raw:readValue('ashmoon.keys')}));
 const key=async(name,expected)=>{
  await page.keyboard.press(name);
  assert.equal(await page.evaluate(()=>mode),expected,'Unexpected page after '+name)
 };
 try{
  await page.evaluate(()=>{
   bindings={};page('settings');showOptions('bindings');
   for(const [from,to] of [['Space','Digit8'],['KeyW','KeyU'],['KeyO','KeyI'],['KeyN','KeyY']]){
    beginBind(from);takeKey(to)
   }
   openKing();stopVoice()
  });
  await key('Escape','pause');await key('Space','play');
  assert.equal(await page.evaluate(()=>holdingGuard()),false,'Rebound Space stuck after confirming resume');
  await key('Escape','pause');await page.keyboard.down('w');
  try{await key('Escape','play')}finally{await page.keyboard.up('w')}
  assert.equal(await page.evaluate(()=>!!keys.KeyW),false,'Movement stuck across pause');
  for(const origin of ['play','pause']){
   if(origin==='pause')await key('Escape','pause');
   await key('o',origin);await key('n',origin);
   await key('i','photo');await key('i',origin);
   await key('y','library');await key('y',origin)
  }
  await page.evaluate(()=>page('camp'));
  await key('n','camp');await key('y','library');await key('y','camp')
 }finally{
  await page.evaluate(({bindings:old,raw})=>{
   bindings=old;writeValue('ashmoon.keys',raw??null);keys={};toMenu()
  },prior)
 }
}
