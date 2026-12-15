// A loudness pass at 48 kHz with every volume control at maximum. Optional
// AUDIO_PREVIEW saves stereo float32 PCM for listening to the exact browser mix.
module.exports=async page=>{
 const {report,raw}=await page.evaluate(async save=>{
  const rate=48000,context=new OfflineAudioContext(2,rate*19,rate);
  const native=window.AudioContext;
  let t=0;
  window.AudioContext=class{constructor(){return new Proxy(context,{get(o,k){
   if(k==='currentTime')return t;
   const v=o[k];return typeof v==='function'?v.bind(o):v
  }})}};
  const before={volume,scoreVol,voiceVol,fxVol,P,B,zone,quest,duel,mode,legacySFX};
  if(ac)await ac.close();
  ac=null;volume=scoreVol=voiceVol=fxVol=1;audioStart();await decoded;
  for(const name of ['harbor','wake','surgeArt','final'])await fetchSound(name);
  P=actor('hero',centre(0),0,1,100,sunGold);
  B=actor('sentinel',[0,0,1],0,1,100,ice);
  mode='play';quest={};duel=false;zone=0;
  // Generate the footsteps through the same stance transitions as play.
  for(let frame=0;frame<385;frame++){
   t=frame/60;
   if(frame===174){zone=26;P.pos=centre(zone);speak('wake')}
   P.travel=[0,0,-7.2/60];heroStride(1/60);heroStand(P);music()
  }
  t=6.5;zone=0;P.pos=centre(0);B.pos=plus(P.pos,[1,0,-2]);duel=true;music();
  for(let i=0;i<2;i++){
   const s=6.75+i*3.1;legacySFX=!!oldFX&&!i;
   t=s;sfx('parryCue');t=s+.18;sfx('parry');sfx('guard');
   t=s+.38;sfx('dash');t=s+.59;sfx('swing');t=s+.77;sfx('hit');
   t=s+1.12;sfx('surging');t=s+1.47;sfx('launch');t=s+1.94;sfx('crush');
   t=s+2.11;sfx('slam');sfx('hit');sfx('break')
  }
  t=13.37;legacySFX=!!oldFX;speak('final');sfx('ascent');
  t=14.879;sfx('shower');
  t=15.24;sfx('boom');sfx('hit');t=15.57;sfx('boom');
  t=15.93;sfx('moonBreak');sfx('win');
  const out=await context.startRendering();
  const stereo=[out.getChannelData(0),out.getChannelData(1)];
  const report={};
  for(const [name,start,end] of [['run',0,2.9],['rainSpeech',2.9,6.5],['firstFight',6.75,9.85],['secondFight',9.85,13],['finish',13.37,19]]){
   let peak=0,at=0,energy=0,count=0,overs=0;
   for(const channel of stereo)for(let i=Math.round(start*rate);i<Math.round(end*rate);i++){
    const v=Math.abs(channel[i]);
    if(v>peak){peak=v;at=i/rate}
    energy+=v*v;count++;if(v>=1)overs++
   }
   report[name]={peak:+peak.toFixed(3),at:+at.toFixed(3),dB:+(10*Math.log10(energy/count)).toFixed(1),overs}
  }
  let raw='';
  if(save){
   const data=new Float32Array(out.length*2);
   for(let i=0;i<out.length;i++)for(let j=0;j<2;j++)data[2*i+j]=stereo[j][i];
   const bytes=new Uint8Array(data.buffer);
   for(let i=0;i<bytes.length;i+=24576)raw+=btoa(String.fromCharCode(...bytes.subarray(i,i+24576)))
  }
  ({volume,scoreVol,voiceVol,fxVol,P,B,zone,quest,duel,mode,legacySFX}=before);
  window.AudioContext=native;ac=null;master=fxBus=voiceMix=scoreMix=null;
  return {report,raw}
 },!!process.env.AUDIO_PREVIEW);
 if(raw)require('node:fs').writeFileSync(process.env.AUDIO_PREVIEW,Buffer.from(raw,'base64'));
 console.log('Full-volume browser mix',report);
 for(const [section,stats] of Object.entries(report)){
  if(!(stats.dB>-42&&stats.dB<-8&&stats.peak<.99&&stats.overs===0))throw Error('mix level '+section)
 }
};
