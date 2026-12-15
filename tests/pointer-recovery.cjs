// Chromium requires a recent user gesture after a long cutscene. Reproduce
// a rejected request, then use a real mouse press to lock the real canvas.
const assert=require('node:assert/strict');
module.exports=async p=>{
 const locked=()=>p.waitForFunction(()=>document.pointerLockElement===canvas&&$('mouseHint').hidden,null,{timeout:5000});
 await p.evaluate(()=>{
  canvas.requestPointerLock=()=>Promise.reject(new DOMException('User gesture required','NotAllowedError'));
  openKing();stopVoice();
 });
 await p.waitForFunction(()=>!$('mouseHint').hidden);
 const yaw=await p.evaluate(()=>{delete canvas.requestPointerLock;return freeYaw});
 await p.mouse.move(180,80);await p.mouse.move(210,125);
 assert.equal(await p.evaluate(()=>freeYaw),yaw);
 await p.mouse.click(210,125);await locked();
 assert.ok(await p.evaluate(()=>!queue&&P.act==='idle'&&!mouseCut),'activation click attacked');
 await p.mouse.down();
 assert.ok(await p.evaluate(()=>mouseCut&&queue?.type==='light'),'attack missing after lock');
 await p.mouse.up();
 await p.evaluate(()=>{pauseToggle();canvas.requestPointerLock=()=>Promise.reject(new DOMException('Host denial','SecurityError'))});
 await p.waitForFunction(()=>!document.pointerLockElement);
 await p.keyboard.press('Enter');
 await p.waitForFunction(()=>!$('mouseHint').hidden);
 await p.mouse.click(210,125);
 await p.waitForFunction(()=>$('mouseHint').hidden);
 await p.mouse.down();assert.ok(await p.evaluate(()=>mouseCut),'host refusal blocked attack');await p.mouse.up();
 await p.evaluate(()=>{delete canvas.requestPointerLock});
 await p.keyboard.press('v');await locked();
 await p.evaluate(()=>{pauseToggle();pauseToggle();pauseToggle()});
 await p.waitForFunction(()=>mode==='pause'&&!document.pointerLockElement);
 await p.keyboard.press('Enter');await locked();
 console.log('Capture after movie, first click isolation, host denial and rapid menu transitions OK')
}
