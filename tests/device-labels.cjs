// Switch input without redrawing an open page. Guard the player's selection
// and scroll offset when the controller wakes up halfway through the guide.
module.exports=async page=>{
 const samples=await page.evaluate(()=>{
  function check(v,label){if(!v)throw Error(label)}
  const rows=[];
  function verify(){
   usePad(false);const focus=opts[selected],sheet=document.querySelector('#sheet');
   const items=Array.from(sheet.querySelectorAll('kbd[data-controller]'));
   check(items.length>0,'missing device labels '+mode);
   const position=sheet.scrollTop;
   for(let i=0;i<3;i++){
    usePad(true);
    check(items.every(el=>el.textContent===el.dataset.controller),'pad labels '+mode);
    usePad(false);
    check(items.every(el=>el.textContent===el.dataset.keys),'keyboard labels '+mode);
   }
   check(items.every(el=>el.isConnected)&&focus===opts[selected]&&position===sheet.scrollTop,'lost focus or scroll '+mode);
   rows.push([mode,items.map(el=>el.textContent).join(',')])
  }
  document.body.dataset.motion='low';toMenu();openKing();
  pauseToggle();select(1,false);verify();page('help');
  for(let chapter=0;chapter<5;chapter++){
   manualOpen(chapter);verify()
  }
  navBack();navBack();bindings={Space:'KeyI',KeyR:'KeyU'};
  quest.narrative=true;P.pos=watches[0].spot.slice();tour(.01);
  for(let n=0;n<383;n++)tick(.01);
  P.hp=38;updateHud();
  const tutorial=()=>$('firstFight').textContent+' '+$('firstSteps').textContent;
  check(firstFightLive()&&tutorial().includes('I')&&tutorial().includes('U'),'bindings missing');
  usePad(true);updateHud();check(tutorial().includes('LB')&&tutorial().includes('Y'),'pad prompts');
  usePad(false);updateHud();check(tutorial().includes('I')&&tutorial().includes('U'),'keyboard prompts');
  rows.push(['first fight',tutorial()]);retry();
  return rows
 });
 console.log('Contextual keys preserved focus and page identity',samples);
 await page.evaluate(()=>{bindings={KeyO:'KeyW',KeyW:'KeyO',KeyN:'KeyQ',KeyQ:'KeyN'}});
 await page.keyboard.press('w');await page.keyboard.press('Tab');
 if(!await page.evaluate(()=>mode==='photo'&&$('lensPopup').textContent.includes('O S / 滚轮')))throw Error('camera help not swapped');
 await page.keyboard.down('o');
 if(!await page.evaluate(()=>!!keys.KeyW))throw Error('camera move');
 await page.keyboard.up('o');
 if(!await page.evaluate(()=>!keys.KeyW))throw Error('camera move release');
 await page.keyboard.press('w');await page.keyboard.press('q');await page.keyboard.press('n');
 if(!await page.evaluate(()=>mode==='library'&&reading.tab===categories().at(-1)))throw Error('displaced chapter key');
 await page.keyboard.press('q');
 await page.evaluate(()=>{bindings={KeyO:'Digit3'};openPhoto()});
 await page.keyboard.press('o');
 if(!await page.evaluate(()=>mode==='photo'&&!lens.people))throw Error('displaced subject toggle');
 await page.keyboard.press('3');if(!(await page.evaluate(()=>mode==='play')))throw Error('numeric camera exit')
}
