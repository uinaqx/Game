// Inspect the actual album/lesson/courier states, then exercise every eclipse
// with its own timings. Audio is rendered on the Web Audio clock at 48 kHz.
module.exports=async page=>{
 const {report,pcm}=await page.evaluate(async preview=>{
  const check=(ok,why)=>{if(!ok)throw Error(why+' '+JSON.stringify([mode,sceneMusic,hunt?.i]))};
  const rate=48000,ctx=new OfflineAudioContext(2,38*rate,rate);
  const native=window.AudioContext,offsets=new Map(),report={songs:{},rites:[]};
  const old={volume,scoreVol,voiceVol,fxVol,practiceBoss,eclipseTier,standard};
  let time=0;
  function source(){
   const node=ctx.createBufferSource(),start=node.start.bind(node);
   node.start=(at,offset=0,...args)=>{offsets.set(node,offset);start(at,offset,...args)};
   return node
  }
  window.AudioContext=class{constructor(){return new Proxy(ctx,{get(o,k){
   if(k==='state')return 'running';
   if(k==='currentTime')return time;
   if(k==='createBufferSource')return source;
   const v=o[k];return typeof v==='function'?v.bind(o):v
  }})}};
  if(ac)await ac.close();
  ac=null;volume=scoreVol=voiceVol=fxVol=1;audioStart();await decoded;
  const get=async k=>{const b=await fetchSound(k);check(b,'cannot decode '+k);return b};
  const assertSong=async key=>{
   await get(key);music();
   check(sceneMusic===key&&Object.keys(loops).length===1,'expected '+key)
  };
  for(const name of ['cloudpost','quietcourt']){
   check(trackList.filter(row=>row[0]===name).length===1,'album '+name);
   const b=await get(name);
   check(b.duration>60&&b.numberOfChannels===2,'duration or format '+name);
   const a=b.getChannelData(0),c=b.getChannelData(1);
   const jump=max(abs(a[0]-a.at(-1)),abs(c[0]-c.at(-1)));
   const blocks=[];let side=0,main=0;
   for(let j=0;j+rate<a.length;j+=rate){
    let sum=0;
    for(let i=j;i<j+rate;i+=4){
     sum+=a[i]**2+c[i]**2;side+=(a[i]-c[i])**2;main+=(a[i]+c[i])**2
    }
    blocks.push(Math.sqrt(sum*2/rate))
   }
   check(jump<.01,'loop discontinuity '+name+' '+jump);
   check(Math.min(...blocks)>.003&&Math.max(...blocks)>1.56*Math.min(...blocks),'missing phrase dynamics');
   check(side/main>.006,'collapsed stereo '+name);
   report.songs[name]={seconds:+b.duration.toFixed(3),jump:+jump.toFixed(6),width:+Math.sqrt(side/main).toFixed(3)}
  }
  time=.15;openGallery();await assertSong('quietcourt');changeShelf('album');
  time=.66;listenTrack(trackList.findIndex(row=>row[0]==='cloudpost'));await assertSong('cloudpost');
  time=1.03;startReel('arrival',null,null,true);await assertSong('letters');
  check(!musicPreview&&reel?.tag==='pro1','preview over reel');
  time=1.52;endReel();await assertSong('quietcourt');closeBook();
  time=1.76;page('classroom');await assertSong('quietcourt');
  const room=loops.quietcourt.source;
  time=1.92;startStudy(0);music();check(loops.quietcourt?.source===room,'lesson restarted theme');
  time=2.27;practiceBoss=0;startStudy(-1);await assertSong('pursuit');
  time=2.62;leaveStudy();await assertSong('quietcourt');toMenu();
  FlightPost.manifest();FlightPost.brief(1);music();
  time=2.95;FlightPost.begin(true);await assertSong('cloudpost');
  const flight=loops.cloudpost.source;
  time=3.41;FlightPost.pause();music();
  check(loops.cloudpost.source===flight&&sceneMusic==='cloudpostsoft','flight changed during pause');
  time=3.77;FlightPost.resume();music();
  check(loops.cloudpost.source===flight&&sceneMusic==='cloudpost','flight restarted on resume');
  time=4.01;FlightPost.leave();
  const active=name=>Array.from(activeFx).find(x=>x.key==='ink_'+name);
  const expected=new Set();
  for(let i=0;i<10;i++){
   time+=.076;eclipseTier=i%2===0;startEclipse(i);
   if(i===2)B.phase=1;
   const score=i>=7?'undertow':i>=4?'tempest':i===2?'coronation':'pursuit';
   const key='rite_'+score;
   // Let the underlying score start first. The drum must join mid-measure.
   hunt.eclipse=false;await assertSong(score);
   await get(key);time+=.438;hunt.eclipse=true;music();
   check(ritePlayer?.key===key,'pulse setup '+key);
   const {host,node,level}=ritePlayer,period=host.source.buffer.duration/riteRepeats[score];
   check(abs(node.buffer.duration/node.playbackRate.value-period)<.00001,'drum loop drift');
   check(abs(offsets.get(node)-(time-host.started)%period*node.playbackRate.value)<.00001,'drum phase');
   expected.add(key);
   B.hp=.55*B.maxhp;music();
   if(i!==2)check(ritePlayer.level>level,'low health accent');
   const strong=ritePlayer.level;
   eclipsePrepare(hunt.rite);music();
   const cast=hunt.rite.active,beat=cast.beats[0],cue=active('omen');
   check(ritePlayer.level>strong&&cue,'active accent');
   check(abs(cue.end-time-beat.at)<.002,'warning length');
   if(!i){
    B.t=.19;time+=.19;pauseToggle();music();
    check(!ritePlayer&&heldOmen===cast&&!active('omen'),'held warning');
    time+=.239;pauseToggle();music();
    const remaining=active('omen').end-time;
    check(abs(remaining-(beat.at-B.t))<.002,'remaining warning');
    time-=.19
   }
   time+=beat.at;B.t=beat.at;P.inv=2;beat.zones=beat.draw();
   eclipseImpact(hunt.rite,cast,beat,0);
   check(!!active('omenBeat'),'missing mark');
   time+=.261;eclipsePraise(hunt.rite,'破阵');music();
   check(!!active('omenBreak')&&!active('omen')&&ritePlayer.level===strong,'release');
   report.rites.push([i,score,+beat.at.toFixed(3)]);
   time+=.864
  }
  check(expected.size===4,'incomplete layer set');
  huntReturn();startHunt(0);music();
  check(!ritePlayer,'pulse leaked into normal encounter');
  huntReturn();toMenu();music();
  check(time+.83<38,'test timeline overflow');
  fxVol=0;fxBus.gain.setTargetAtTime(0,time,.015);busLevel(0);
  const output=await ctx.startRendering(),channels=[output.getChannelData(0),output.getChannelData(1)];
  let peak=0,silent=0,pcm='';
  for(const channel of channels){
   for(let i=0;i<channel.length;i++){
    peak=max(peak,abs(channel[i]));
    if(i>(time+.77)*rate)silent=max(silent,abs(channel[i]))
   }
  }
  check(peak<.99&&peak>.17&&silent<.001,'full level or mute '+[peak,silent]);
  report.peak=+peak.toFixed(3);
  if(preview){
   const data=new Int16Array(2*output.length);
   for(let i=0;i<output.length;i++)for(let j=0;j<2;j++)data[i*2+j]=channels[j][i]*32767;
   const bytes=new Uint8Array(data.buffer);
   for(let i=0;i<bytes.length;i+=24576)pcm+=btoa(String.fromCharCode(...bytes.subarray(i,i+24576)))
  }
  ({volume,scoreVol,voiceVol,fxVol,practiceBoss,eclipseTier,standard}=old);
  writeValue('ashmoon.score',scoreVol);window.AudioContext=native;ac=null;master=fxBus=voiceMix=scoreMix=null;
  return {report,pcm}
 },!!process.env.SCORE_PREVIEW);
 if(pcm)require('node:fs').writeFileSync(process.env.SCORE_PREVIEW,Buffer.from(pcm,'base64'));
 console.log('Album, court, flight and ten eclipse parts',report)
};
