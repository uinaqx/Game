// Game renderer, opening tracking shots and closing panorama use showcase cameras.
// Set PREVIEW=1 to inspect contact frames without rendering the whole edit.
const {spawn}=require('child_process'),fs=require('fs'),path=require('path'),{once}=require('events');
module.exports=async(page)=>{
 const fps=60,duration=20,frames=duration*fps;
 const preview=!!process.env.PREVIEW;
 await page.evaluate(async ({duration,preview})=>{
  window.requestAnimationFrame=()=>1;
  window.clipAudio=new OfflineAudioContext(2,48000*duration,48000);
  window.clipTime=0;
  window.AudioContext=class {constructor(){return new Proxy(window.clipAudio,{get(t,k){if(k==='currentTime')return window.clipTime;let x=t[k];return typeof x==='function'?x.bind(t):x}})}};
  ac=null;volume=.91;quality=1;resize();toMenu();audioStart();await decoded;
  let off=document.createElement('canvas');off.width=1280;off.height=720;
  let ctx=off.getContext('2d',{alpha:false});
  function fight(i,d,heading=0){
   startHunt(i);standard=true;P.pos=[0,0,d*.54];B.pos=[0,0,-d*.46];opening=guideT=enterTime=0;stopVoice();B.wait=40;
   P.yaw=face(P,B);B.yaw=face(B,P);
   for(let a of actorList)pose(a,false);cameraStep(0,true);
   for(let j=0;j<30;j++)tick(1/120)
  }
  function shot(eye,aim,f){
   let v=sub(aim,eye);
   camera={p:eye,yaw:atan2(-v[0],-v[2]),pitch:atan2(v[1],hypot(v[0],v[2])),roll:0,fov:f}
  }
  window.clipFrame=(frameNo,capture=true)=>{
   window.clipTime=frameNo/60;
   let n=frameNo-240;
   if(n===-240){
    openKing();elapsed=0;stopVoice();freeYaw=0;look=-.037;keys={};
    for(let j=0;j<48;j++)tick(1/120);sfx('bell')
   }
   if(n===0){
    stopVoice();freeYaw=0;look=-.039;keys={};P.pos=[.1,6,142.54];P.yaw=0;
    for(let j=0;j<69;j++)tick(1/120)
   }
   if(n===142)keys={KeyW:true};
   if(n===235){push('roll')}
   if(n===255)look=.053;
   if(n===332)fight(2,3.2);
   if(n===361)attackEnemy('cut');
   if(n===365){keys.KeyJ=true;push('light')}
   if(n===391){
    if(P.act!=='strike')throw Error('cancel setup: '+P.act);
    push('guard');keys={};
    if(!guardLive()||queue)throw Error('guard priority')
   }
   if([412,504,777].includes(n))B.wait=40;
   if(n===428&&stats.parries!==1)throw Error('first clash');
   if(n===464){attackEnemy('back')}
   if(n===485)push('guard');
   if(n===536&&stats.parries!==2)throw Error('second clash');
   if(n===553){P.st=100;B.wait=7;push('special')}
   if(n===696){fight(0,6.84)}
   if(n===713)attackEnemy('gallop');
   if(n===760)push('guard');
   if(n===793&&stats.parries!==1)throw Error('antler clash');
   if(n===830){
    hunt=null;stopVoice();keys={};openKing();stopVoice();mode='panorama';surveyT=16.63;shadeOut=1
   }
   if(n>=830){elapsed+=1/60;skyView(.026)}
   else for(let j=0;j<2;j++)tick(1/120);
   if(n<-120){
    let f=frameNo/120;
    shot([-.686+1.601*f,7.516+.94*f,143.26-.39*f],[.91,9.207+1.37*f,122.51],.522-.018*f)
   }else if(n<0){
    let f=(n+120)/120,t=elapsed;
    shot([6+10*f,16.3+3.31*f,117.43-2.35*f],[23.8+8*cos(t*.195+.886),25.165,86+4*sin(.17*t)],.383-.049*f)
   }else if(n<166){
    let a=3.04-2.898*smooth((n+3)/166),f=smooth(n/166),d=2.54+1.78*f;
    camera={p:plus(P.pos,[d*sin(a),1.27+f*.882,d*cos(a)]),yaw:a,pitch:-.027-.039*f,roll:0,fov:.342+f*.253}
   }
   if(n>922)shadeOut=clamp((959-n)/37);
   music();
   if(!capture)return;
   render();ctx.drawImage(canvas,0,0,1280,720);
   if(n>=836){
    ctx.save();ctx.globalAlpha=smooth((n-836)/22)*shadeOut;ctx.translate(630,357);ctx.rotate(-.063);
    ctx.fillStyle='#d32917';ctx.beginPath();ctx.arc(83,-12,87,0,Math.PI*2);ctx.fill();
    ctx.fillStyle='#fff3d6';ctx.strokeStyle='#162432';ctx.font='166px STXingkai,KaiTi,serif';ctx.lineJoin='round';ctx.lineWidth=11;
    ctx.textAlign='center';ctx.strokeText('烬月',0,34);ctx.fillText('烬月',0,34);
    ctx.font='bold 27px KaiTi,serif';ctx.lineWidth=7;ctx.strokeText('墨 海 绘 卷',0,99);ctx.fillText('墨 海 绘 卷',0,99);ctx.restore()
   }
   if(gl.getError())throw Error('webgl');
   return off.toDataURL('image/jpeg',.947).split(',')[1]
  }
 },{duration,preview});
 await page.waitForTimeout(110);
 if(preview){
  let N=0;
  for(let start=0;start<frames;start+=30){
   let snaps=await page.evaluate(begin=>{
    let list=[];for(let j=begin;j<begin+30;j++){
     let show=j%30===12||[370,390,393,401,407,489,497,765,907].includes(j-240);
     let data=clipFrame(j,show);
     if(show)list.push({data,j,act:P.act,tp:P.type,s:stats.parries,freeze})
    }return list
   },start);
   for(let {data,j,act,tp,s,freeze} of snaps){fs.writeFileSync(path.resolve(__dirname,'c'+N+'.jpg'),Buffer.from(data,'base64'));console.log(N++,j,act,tp,s,freeze.toFixed(2))}
  }return
 }
 const enc=spawn('ffmpeg.exe',['-nostdin','-loglevel','error','-y','-f','image2pipe','-framerate','60','-c:v','mjpeg','-i','pipe:0','-c:v','libx264','-preset','veryfast','-crf','16.5','-threads','4','-pix_fmt','yuv420p','-an',path.resolve(__dirname,'clash.mp4')],{windowsHide:true,stdio:['pipe','ignore','inherit']});
 const done=once(enc,'exit');
 try{
 for(let n=0;n<frames;n++){
  let v=await page.evaluate(n=>clipFrame(n),n);
  if(n%120===0)console.log(n,frames);
  if(!enc.stdin.write(Buffer.from(v,'base64')))await once(enc.stdin,'drain')
 }
 }finally{enc.stdin.end();console.log('encoder',await done)}
 await page.evaluate(async()=>{window.pcmClip=await clipAudio.startRendering()});
 let pcm=fs.createWriteStream(path.resolve(__dirname,'clash.f32'));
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
