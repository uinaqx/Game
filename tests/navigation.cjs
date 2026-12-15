module.exports=async(p,shot)=>{
 const assert=require('node:assert/strict');
 const step=k=>p.keyboard.press(k),focus=()=>p.evaluate(()=>opts[selected]?.id||opts[selected]?.textContent.trim());
 const isMode=async name=>assert.equal(await p.evaluate(()=>mode),name);
 await p.evaluate(()=>{toMenu();page('settings')});
 assert.equal(await focus(),'qual');
 await step('ArrowRight');assert.equal(await focus(),'shafts');
 await step('ArrowDown');assert.equal(await focus(),'weather');
 await step('ArrowLeft');assert.equal(await focus(),'mistLevel');
 await step('Tab');assert.equal(await focus(),'weather');
 await step('Shift+Tab');assert.equal(await focus(),'mistLevel');
 await step('Escape');await isMode('menu');
 await p.evaluate(()=>page('hunts'));
 await step('ArrowRight');await step('ArrowDown');
 assert((await focus()).includes('朔'));
 await step('Enter');assert.equal(await p.evaluate(()=>hunt.i),3);
 await step('Escape');await isMode('pause');await step('Enter');await isMode('play');
 await p.evaluate(()=>{huntReturn();toMenu();openKing();openBook()});
 await isMode('library');
 await step('e');assert.equal(await p.evaluate(()=>reading.tab),'scrolls');
 await step('PageDown');assert.equal(await p.evaluate(()=>reading.page),1);
 await step('Escape');await isMode('play');
 await step('Tab');await isMode('atlas');await step('q');
 assert.equal(await p.evaluate(()=>chartLeaf),2);
 await step('e');await step('Escape');await isMode('play');
 await step('Escape');await isMode('pause');
 await step('ArrowDown');await step('Enter');await isMode('help');
 await step('q');assert.equal(await p.evaluate(()=>helpChapter),4);
 await step('e');await step('Escape');await isMode('pause');
 await p.evaluate(()=>{
  const pad={id:'QA',index:0,connected:true,axes:[0,0,0,0],buttons:Array.from({length:18},()=>({value:0,pressed:false}))};
  window.padOn=true;
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>padOn?[pad]:[]});
  window.hitPad=i=>{pad.buttons[i].pressed=true;gamepad();pad.buttons[i].pressed=false;gamepad()};
  hitPad(0);if(mode!=='play')throw Error(mode);
  hitPad(8);if(mode!=='atlas')throw Error('chart');
  hitPad(5);hitPad(5);if(chartLeaf!==2)throw Error('next leaf');
  hitPad(8);padOn=false;gamepad();if(mode!=='pause')throw Error('unplug');
  padOn=true;gamepad();page('help');hitPad(4);if(helpChapter!==4)throw Error('manual');hitPad(1);
  hitPad(0);openPhoto();hitPad(3);
  if(lens.aperture!==1)throw Error('focus');
  hitPad(8);if(!lens.hide)throw Error('HUD hidden');hitPad(1);
  if(mode!=='play')throw Error('camera close')
 });
 await step('n');await isMode('library');
 await p.evaluate(()=>{
  changeShelf('history');openLeaf(1);
  if(!document.querySelector('#parchment'))throw Error('paper')
 });
 await step('ArrowRight');assert.equal(await p.evaluate(()=>reading.index),2);
 await step('Escape');await isMode('library');
 await step('Escape');await isMode('play');
 console.log('Settings, hunting, controller unplug, keyboard focus, gallery and hotkey routing passed')
}
