// Pointer capture is a browser permission, not a cursor style. Keep menu
// transitions and asynchronous lock results in sync, including after a movie.
const gameMouse=(()=>{
 let enabled=true,held=false,pending=false,releasing=false;
 let resumeAfter=0,resumeTimer=0;
 const hint=$('mouseHint');
 const locked=()=>document.pointerLockElement===canvas;
 const playing=()=>window.ready&&mode==='play'&&!document.hidden&&document.hasFocus()&&!padBlur;
 const cursor=hide=>{document.body.style.cursor=hide?'none':'default'};
 function release(){
  clearTimeout(resumeTimer);resumeTimer=0;
  held=false;hint.hidden=true;cursor(false);
  if(locked()&&!releasing){
   releasing=true;document.exitPointerLock()
  }
 }
 function failed(){
  if(!pending)return;
  pending=false;
  if(!playing()||!enabled||locked())return;
  cursor(false);
  // A film can finish long after the last gesture. The next click or
  // movement key supplies a fresh gesture, without stealing menu input.
  if(!hint.hidden){
   // If the host refuses even a fresh gesture, leave attack buttons usable.
   enabled=false;hint.hidden=true;
   note('鼠标未锁定　·　方向键转向，按 '+bound('KeyV')+' 重试',2.8)
  }else hint.hidden=isPad
 }
 function capture(){
  if(!playing()||!enabled||isPad||pending||releasing||locked()||!canvas.requestPointerLock)return;
  // On native Escape Chromium briefly disallows new requests. Only defer
  // a capture after the player has explicitly returned from the pause menu.
  const remaining=resumeAfter-performance.now();
  if(remaining>0){
   if(!resumeTimer)resumeTimer=setTimeout(()=>{resumeTimer=0;capture()},Math.ceil(remaining));
   return
  }
  pending=true;
  try{
   // Some Chromium versions signal failures only via pointerlockerror.
   canvas.requestPointerLock()?.catch(failed)
  }catch{failed()}
 }
 function sync(){
  if(mode==='menu')enabled=true;
  if(!playing()||!enabled){release();return}
  // A new journey first sets up the world and then enters its opening film.
  // Wait until the final mode of this input has been selected before locking.
  queueMicrotask(capture)
 }
 function toggle(){
  if(locked()||pending||resumeTimer){
   enabled=false;release();
   note('鼠标已释放　·　按 '+bound('KeyV')+' 重新锁定',1.8)
  }else{
   enabled=true;capture()
  }
 }
 document.addEventListener('pointerlockerror',failed);
 document.addEventListener('pointerlockchange',()=>{
  if(locked()){
   pending=false;hint.hidden=true;
   if(!playing()||!enabled){release();return}
   held=true;cursor(true);
   return
  }
  const lost=held;
  held=false;releasing=false;cursor(false);
  if(lost){
   // Escape may be consumed by the browser. Never immediately recapture
   // after a system unlock. A paused player can resume with a new gesture.
   if(mode==='play'&&!closing){resumeAfter=performance.now()+1550;pauseToggle()}
  }else if(playing()&&enabled)capture()
 });
 document.addEventListener('visibilitychange',()=>{
  if(document.hidden){
   release();if(mode==='play'&&!closing)pauseToggle()
  }
 });
 function mouseDown(){
  const waiting=!hint.hidden;
  capture();
  return waiting
 }
 return {sync,capture,mouseDown,toggle,release,locked}
})();
