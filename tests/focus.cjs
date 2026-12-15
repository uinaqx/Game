// A stationary pointer must not mark a second action as selected, especially
// on the new-game and overwrite dialogs. Move the pointer to take control back.
const check=require('node:assert/strict');
module.exports=async p=>{
 await p.evaluate(()=>{document.body.dataset.motion='low';toMenu();page('confirm')});
 const button=p.locator('#sheet button').nth(1),first=p.locator('#sheet button').first();
 const selected=()=>p.evaluate(()=>opts[selected]?.textContent);
 const ink=el=>el.evaluate(el=>getComputedStyle(el).color);
 await button.hover();check.equal(await selected(),'重新开始');check.notEqual(await ink(button),await ink(first));
 await p.keyboard.press('ArrowUp');check.equal(await selected(),'保留存档');
 check.notEqual(await ink(button),await ink(first));
 await p.evaluate(()=>uiMode());check.equal(await selected(),'保留存档');
 check.notEqual(await ink(button),await ink(first));
 await p.keyboard.press('Enter');check.equal(await p.evaluate(()=>mode),'menu');
 await p.keyboard.press('ArrowDown');check.equal(await selected(),'归潮远征');
 await p.locator('#menu button').nth(2).hover();check.equal(await selected(),'飞鸦急递');
 await p.keyboard.press('ArrowDown');check.equal(await selected(),'雾海猎场');
 await p.keyboard.press('Enter');check.equal(await p.evaluate(()=>mode),'hunts');
 console.log('Stationary pointer kept clear on dialog transitions, pointer and keyboard share one selection.')
}
