// Real browser pointer lock, including the first transition from the opening film.
const assert=require('node:assert/strict');
module.exports=async p=>{
 const state=()=>p.evaluate(()=>[mode,document.pointerLockElement===canvas,document.body.style.cursor]);
 const expect=async (screen,locked)=>{
  try{
   await p.waitForFunction(([s,l])=>mode===s&&(document.pointerLockElement===canvas)===l&&
     (document.body.style.cursor==='none')===l,[screen,locked],{polling:30,timeout:4500})
  }catch{assert.deepEqual(await state(),[screen,locked,locked?'none':'default'])}
 };
 const key=k=>p.keyboard.press(k);
 await expect('menu',false);
 await key('Enter');await expect('film',false);
 await key('Escape');await expect('play',true);
 console.log('Start and skip movie: captured');
 await key('Tab');await expect('atlas',false);
 await key('Tab');await expect('play',true);
 await key('n');await expect('library',false);
 await key('n');await expect('play',true);
 await key('o');await expect('photo',false);
 await key('o');await expect('play',true);
 await key('Escape');await expect('pause',false);
 await key('Enter');await expect('play',true);
 console.log('Map, journal, photo, pause and resume: OK');
 await key('v');await expect('play',false);
 const yaw=await p.evaluate(()=>freeYaw);
 await p.mouse.move(110,120);await p.mouse.move(390,182);
 await key('w');assert.equal(await p.evaluate(()=>freeYaw),yaw);
 await expect('play',false);
 await key('v');await expect('play',true);
 await p.evaluate(()=>{bindings.KeyV='KeyI'});
 await key('v');await expect('play',true);
 await key('i');await expect('play',false);
 await key('i');await expect('play',true);
 console.log('Manual release, camera isolation and rebinding: OK');
 await p.evaluate(()=>document.exitPointerLock());
 await expect('pause',false);
 await key('Enter');await expect('play',true);
 await p.evaluate(()=>window.dispatchEvent(new Event('blur')));
 await expect('pause',false);
 await p.evaluate(()=>window.dispatchEvent(new Event('focus')));
 await expect('pause',false);
 await key('Enter');await expect('play',true);
 await p.evaluate(()=>toMenu());await expect('menu',false);
 await p.evaluate(()=>startHunt(0));await expect('play',true);
 await key('i');await expect('play',false);
 await p.evaluate(()=>toMenu());await expect('hunts',false);
 console.log('External release, focus loss, hunt and exit: OK');
}
