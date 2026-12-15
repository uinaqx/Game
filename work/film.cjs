// In-engine highlight reel. Cuts place the same hero at different checkpoints.
// Gameplay, hitstop, skills and audio are evaluated by the shipping code.
const {spawn}=require('child_process'),fs=require('fs'),path=require('path'),{once}=require('events');
module.exports=async(page)=>{
 const fps=30,duration=30,frames=duration*fps;
 await page.evaluate(async duration=>{
  window.requestAnimationFrame=()=>1;
  window.clipAudio=new OfflineAudioContext(2,48000*duration,48000);
  window.clipTime=0;
  window.AudioContext=class {constructor(){return new Proxy(window.clipAudio,{get(t,k){if(k==='currentTime')return window.clipTime;let x=t[k];return typeof x==='function'?x.bind(t):x}})}};
  ac=null;volume=.83;quality=2;resize();toMenu();audioStart();await decoded;sfx('bell');
  function fight(i,d,heading,energy=0){
   stopVoice();quest.cleared=i===13?[2,4,6,8,11]:i===8?[2,4,6]:[];quest.seen=[0,1,2,3,4,7,8,10,12,13];
   stage=lands[i][5];zone=i;duel=false;spawn(stage);mode='play';season=[+(stage===0),+(stage===1)];opening=0;enterTime=0;
   P.fire=64;P.q=energy;P.pos=localPt(centre(i),heading,0,0,-d);P.yaw=heading;
   prepareFoe();duel=true;theta=heading;lockTime=1;guideT=0;for(let a of roster){a.yaw=face(a,P);a.wait=.66+a.slot*.31;pose(a,false)}
   pose(P,false);cameraStep(0,true);uiMode();
  }
  function readyGuard(){
   let a=warningFoe();
   if(goldCue(a)&&!covered(a)&&a.wind-a.t<.164)push('guard')
  }
  window.clipFrame=(n,preview=false)=>{
   let t=n/30;window.clipTime=t;
   if(n===38){openKing();stopVoice();P.pos=[0,6,131.84];keys={KeyW:true};look=-.085;cameraStep(0,true);enterTime=0}
   if(n===106){fight(4,7.36,.19,24);B.wait=9;P.st=15;P.stDelay=2.41}
   if(n===128){attackEnemy('gallop');B.seq=1}
   if(n>=128&&n<173)readyGuard();
   if(n===167)B.wait=1.2;
   if(n===172)push('special');
   if(n===193){attackEnemy('frozen');B.seq=3}
   if(n===221){keys.KeyA=true;push('roll')}
   if(n===232){keys={};push('light')}
   if(n>245&&n<269)readyGuard();
   if(n===269){fight(8,7.86,-.184,42);B.wait=12;keys.KeyD=true}
   if(n===287){keys={};attackEnemy('cinders');B.seq=0}
   if(n===322){keys.KeyA=true;push('roll')}
   if(n===339)keys={};
   if(n>330&&n<381)readyGuard();
   if(n===383){push('special')}
   if(n===449){startHunt(3);opening=0;P.pos=[0,0,3.76];B.pos=[0,0,-2.34];B.wait=10;guideT=0;P.q=37;cameraStep(0,true)}
   if(n===469){attackEnemy('undertow');B.seq=0}
   if(n===492){keys.KeyD=true;push('roll')}
   if(n===507)keys={};
   if(n>508&&n<614)readyGuard();
   if(n===557){keys={KeyJ:true};push('light')}
   if(n===602){keys={};push('tide')}
   if(n===628){hunt=null;openKing();fight(13,3.06,.126,83);B.wait=10;attackEnemy('pierce')}
   if(n>=628&&n<672)readyGuard();
   if(n===670){if(P.q!==100)throw Error('opening parry missed');push('ultimate')}
   if(n===779){keys={KeyJ:true};push('light')}
   if(n===823){stopVoice();toMenu()}
   for(let j=0;j<4;j++)tick(1/120);
   if(n>843)shadeOut=clamp((899-n)/56);
   music();if(!preview||n%15===0){render();updateHud()}
   return n%15?null:[mode,zone,P.act,P.type,B.act,B.type,stats?.parries,P.hp,B.hp,P.q,gl.getError()]
  }

 },duration);
 await page.waitForTimeout(100);

 if(process.env.PREVIEW){
  for(let i=0;i<frames;i+=15){
   let n=await page.evaluate(i=>{let out=clipFrame(i,true);for(let j=i+1;j<i+15;j++)clipFrame(j,true);return out},i);
   console.log(i,JSON.stringify(n));
   await page.screenshot({path:path.resolve(__dirname,'rush'+(i/15)+'.jpg'),quality:90})
  }
  return
 }
 let enc=spawn('ffmpeg.exe',['-nostdin','-loglevel','error','-y','-f','image2pipe','-framerate','30','-c:v','mjpeg','-i','pipe:0','-c:v','libx264','-preset','veryfast','-crf','16','-threads','6','-pix_fmt','yuv420p','-an',path.resolve(__dirname,'film.mp4')],{windowsHide:true,stdio:['pipe','ignore','inherit']});
 let done=once(enc,'exit');
 for(let n=0;n<frames;n++){
  let v=await page.evaluate(n=>clipFrame(n),n);
  if(n%15===0)console.log(n,JSON.stringify(v));
  let jpg=await page.screenshot({type:'jpeg',quality:91,timeout:12000});
  if(!enc.stdin.write(jpg))await once(enc.stdin,'drain')
 }
 enc.stdin.end();console.log('encoder',await done);
 await page.evaluate(async()=>{window.pcmClip=await clipAudio.startRendering()});
 let pcm=fs.createWriteStream(path.resolve(__dirname,'film.f32'));
 for(let i=0;i<duration;i++){
  let b64=await page.evaluate(i=>{
   let v=new Float32Array(96000);
   for(let k=0;k<2;k++){
    let channel=pcmClip.getChannelData(k);
    for(let j=0;j<48000;j++)v[2*j+k]=channel[i*48000+j];
   }
   let bytes=new Uint8Array(v.buffer),s='';for(let j=0;j<bytes.length;j+=16384)s+=String.fromCharCode(...bytes.subarray(j,j+16384));
   return btoa(s)
  },i);pcm.write(Buffer.from(b64,'base64'))
 }
 pcm.end();await once(pcm,'finish');
}
