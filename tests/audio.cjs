// Exercise the packaged clips and Web Audio graph, including delayed loads and
// output levels. No speaker device, server for audio or test-only samples needed.
module.exports=async page=>{
 const result=await page.evaluate(async()=>{
  const check=(ok,why)=>{if(!ok)throw Error(why)};
  const rate=24000,seconds=25,ctx=new OfflineAudioContext(2,seconds*rate,rate);
  const native=window.AudioContext,events=[],levels=[];
  let clock=0;
  // Schedule the same calls as the game without needing real-time frame stepping.
  const source=()=>{
   const node=ctx.createBufferSource(),start=node.start.bind(node);
   node.start=(when=0,from=0,...args)=>{
    const key=Object.keys(samples).find(k=>samples[k]===node.buffer);
    events.push({key,when,from,rate:node.playbackRate.value});
    start(when,from,...args)
   };
   return node
  };
  window.AudioContext=class{constructor(){return new Proxy(ctx,{get(target,k){
   if(k==='currentTime')return clock;
   if(k==='createBufferSource')return source;
   const v=target[k];return typeof v==='function'?v.bind(target):v
  }})}};
  const saved={mode,quest,zone,duel,courier,weatherEnabled,volume,fxVol,scoreVol,voiceVol,legacySFX,P};
  const prefs=['vol','dialog','subtitle','fx','score','sfxPack'].map(k=>['ashmoon.'+k,readValue('ashmoon.'+k)]);
  if(ac)await ac.close();
  ac=null;audioStart();await decoded;
  const keys=Object.keys(sounds),legacy=keys.filter(k=>k.startsWith('fx_'));
  check(legacy.length===0||legacy.length===9,'incomplete recording pack');
  check(legacySFX===!!legacy.length,'incorrect default recording pack');
  const transcripts=lines.map(l=>l[0]);
  check(transcripts.length===new Set(transcripts).size,'duplicate speech tags');
  check(transcripts.every(k=>keys.includes(k)),'missing speech');
  let total=0,quietest=1,loudest=0;
  for(const k of keys){
   const b=await fetchSound(k);
   check(b&&b.duration>.1&&b.numberOfChannels<=2,'decode '+k);
   if(dialogues.has(k))check(Math.abs(b.duration-dialogues.get(k)[4])<.006,'edit length '+k);
   total+=b.duration;
   for(let channel=0;channel<b.numberOfChannels;channel++){
    const data=b.getChannelData(channel);
    let energy=0,peak=0;
    for(let i=0;i<data.length;i++){
     const v=data[i];energy+=v*v;peak=Math.max(peak,Math.abs(v))
    }
    const rms=Math.sqrt(energy/data.length);
    check(Number.isFinite(rms)&&rms>.001&&peak>.015,'empty or invalid '+k);
    if(dialogues.has(k)){
     quietest=Math.min(quietest,rms);loudest=Math.max(loudest,rms);
     check(peak<.99,'overloaded voice '+k)
    }
   }
  }
  check(spoken.size<=14&&extraScores.size<=2&&riteClips.size<=2&&!failedClips.size,'cache bounds');
  check(quietest>.055&&loudest<.163,'voice levelling');
  for(const [name,bus] of Object.entries({master,scoreBus,voiceMix,airBus,actionBus,fxBus})){
   const real=bus.gain.setTargetAtTime.bind(bus.gain);
   bus.gain.setTargetAtTime=(target,t,span)=>{
    levels.push({name,target,t,span});return real(target,t,span)
   }
  }
  await Promise.all(['wake','surgeArt','sprint','chimeArt','shout'].map(fetchSound));
  const started=k=>events.some(e=>e.key===k);
  const scene=async tag=>{
   await fetchSound(tag);music();
   check(sceneMusic===tag&&Object.keys(loops).length===1,'track '+tag+' playing '+sceneMusic)
  };
  const place=i=>{zone=i;P.pos=plus(centre(i),[6,0,4])};
  clock=.66;volumeTo(0);
  clock=1.19;adjustFx();adjustFx();busLevel(0);
  check(!scoreVol&&!fxVol,'bus controls');
  clock=1.49;volumeTo(.74);
  mode='play';quest=null;P={...P,feet:{},drive:1,sprint:.7,windRush:0};
  clock=1.8;sfx('surging');
  check(speechTag==='surgeArt'&&vo?.buffer===samples.surgeArt,'bark with effects muted');
  check(!speak('shout',false),'overlapping bark');
  const end=voiceEnd;
  for(const name of ['scoreBus','actionBus','airBus']){
   check(levels.some(e=>e.name===name&&e.t===1.8&&e.target<1),'duck '+name);
   check(levels.some(e=>e.name===name&&e.t===end&&e.target===1),'release '+name)
  }
  clock=3.81;check(!speak('shout',false),'bark repeat cooldown');
  delete samples.pro1;
  speak('pro1');speak('wake');await fetchSound('pro1');
  check(vo.buffer===samples.wake&&speechTag==='wake','late decode replaced speech');
  clock=4.43;stopVoice();check($('speech').hidden&&!vo,'stale subtitle');
  clock=4.67;busLevel(1);writeValue('ashmoon.subtitle','off');speak('wake');
  check(!$('speech').hidden&&!voiceVol,'no accessible caption when muted');
  clock=4.97;stopVoice();writeValue('ashmoon.subtitle','on');
  clock=5.13;adjustFx();adjustFx();adjustFx();adjustFx();
  check(fxVol===.8,'restore effect volume');
  clock=5.7;foleyBank('impact',3,.82,-.88);
  clock=6.4;foleyBank('impact',3,.82,.88);
  quest={};duel=false;weatherEnabled=true;
  const floors=[[0,'Stone'],[16,'Wood'],[7,'Leaf'],[3,'Frost'],[26,'Rain'],[36,'Deep']];
  for(let i=0;i<floors.length;i++){
   clock=7.2+i*.42;const [isle,surface]=floors[i];place(isle);
   P.gait=i*.5+.019;sfx('step');
   check(started('ink_step'+surface),'wrong surface at '+isle)
  }
  clock=9.68;place(26);weatherEnabled=false;
  check(floorSound(P.pos)==='Wood','weather disabled');
  const bridge=roads.find(r=>r.i===0&&r.j===16);
  place(0);check(floorSound(between(bridge.a,bridge.b,.5))==='Wood','wooden span');
  check(floorSound(between(centre(0),centre(1),.5))==='Stone','stone span north of cape');
  weatherEnabled=true;P.gait=3.52;sfx('step');
  const heels=events.filter(e=>e.key==='ink_stepStone');
  check(heels.length===2&&heels[0].from!==heels[1].from,'identical repeated footfalls');
  clock=10.03;sfx('moonReady');clock=10.34;sfx('moonBreak');
  clock=10.79;sfx('weave');clock=11.23;sfx('stamp');clock=11.51;sfx('wings');clock=11.9;sfx('gust');
  for(const k of ['moonReady','moonBreak','weave','stamp','wings','gust','silk','impact'])check(started('ink_'+k),'missing '+k);
  clock=12.12;sfx('ascent');cutFx('rain');
  check(!Array.from(activeFx).some(e=>e.group==='rain'),'cancelled rain persists');
  clock=12.25;sfx('rest');clock=12.33;sfx('death');clock=12.41;sfx('win');
  check(['hearth','ashfall','homecoming'].every(k=>started('ink_'+k)),'missing cadence');
  check(Array.from(activeFx).filter(x=>x.group==='phrase').length===1,'overlapping cadences');
  clock=12.5;busLevel(0);busLevel(1);
  clock=12.82;await scene('estuary');check(ambienceVoice.name==='breeze','cape wind');
  P.pos=camp(zone);nextDetail=0;music();check(started('ink_embers'),'hearth');
  clock=13.31;place(16);await scene('harbor');nextDetail=0;music();check(started('ink_pier'),'harbor detail');
  clock=13.96;place(26);music();nextDetail=0;music();
  check(ambienceVoice.name==='rainfall'&&started('ink_drips'),'rain layer');
  clock=14.54;place(36);await scene('subsea');nextDetail=0;music();
  check(ambienceVoice.name==='undersea'&&started('ink_foam'),'underwater layer');
  clock=15.01;duel=true;await scene('undertow');
  clock=15.42;duel=false;place(1);await scene('estuary');nextDetail=0;music();check(started('ink_eaves'),'bell layer');
  clock=15.82;mode='courierRace';courier={song:'sunward',speed:21,ready:0};await scene('cloudpost');
  const flight=loops.cloudpost.source;
  clock=15.98;mode='courierPause';music();
  check(sceneMusic==='cloudpostsoft'&&loops.cloudpost.source===flight,'pause restarted flight');
  clock=16.05;mode='courierRace';music();check(loops.cloudpost.source===flight,'flight resume');
  clock=16.19;mode='courierResult';await fetchSound('sunward');music();
  check(sceneMusic==='sunwardsoft','missing route handoff');
  clock=16.27;courier=null;mode='library';await scene('quietcourt');
  clock=16.38;musicPreview='letters';await scene('letters');
  clock=16.49;musicPreview='';await scene('quietcourt');
  const quiet=loops.quietcourt.source;
  clock=16.61;mode='classroom';music();check(loops.quietcourt.source===quiet,'quiet theme restarted');
  clock=16.82;mode='play';P.windRush=.11;await scene('estuary');
  clock=18.1;music();check(speechTag==='sprint','long sprint cue');
  clock=18.44;stopVoice();check(!speak('shout',false),'sprint ignored cooldown');
  P.windRush=0;
  for(const k of ['parryCue','parry','guard','block','nav','spark','launch','shot','ascent','shower']){
   clock+=.303;sfx(k)
  }
  for(const k of legacy)check(started(k),'missing legacy sample '+k);
  if(legacy.length)check(events.some(e=>e.key==='fx_end'&&e.from>3),'rain cue offset');
  clock=21.82;legacySFX=false;sfx('parry');sfx('hit');
  check(started('ink_parry')&&started('ink_hit')&&started('ink_jade'),'studio mix');
  // Simulate a single damaged file after all real recordings were verified.
  clock=22.1;writeValue('ashmoon.subtitle','off');
  const sourceBackup=sounds.pro2;
  try{
   delete samples.pro2;sounds.pro2='YQ==';speak('pro2');
   await fetchSound('pro2');
   check(failedClips.has('pro2')&&!$('speech').hidden,'missing audio must restore text');
   check(await fetchSound('pro2')===null&&!clipLoads.has('pro2'),'decode failure retry loop')
  }finally{sounds.pro2=sourceBackup;failedClips.delete('pro2');stopVoice()}
  clock=22.33;mode='film';speak('wake');
  check($('filmCaptions').hidden,'film subtitle disabled');
  clock=22.58;volumeTo(0);
  check(!$('filmCaptions').hidden,'film mute caption fallback');
  clock=23.17;mode='play';music();check(!$('speech').hidden,'game caption restore');
  clock=23.6;stopVoice();
  const output=await ctx.startRendering();
  const power=(a,b,c=0)=>{
   const x=output.getChannelData(c);let e=0;
   for(let i=Math.round(a*rate);i<Math.round(b*rate);i++)e+=x[i]*x[i];
   return Math.sqrt(e/((b-a)*rate))
  };
  check(power(1.09,1.17)<.00001&&power(23.42,24.7)<.00001,'master mute');
  check(power(1.93,2.44)>.028&&power(4.92,5.03)<.00001,'speech isolation');
  check(power(5.71,5.97)>power(5.71,5.97,1)*4,'left spatial image');
  check(power(6.41,6.67,1)>power(6.41,6.67)*4,'right spatial image');
  check(power(10.04,10.24)>.018&&power(10.35,10.59)>.03,'moon cues silent');
  let peak=0;
  for(let c=0;c<2;c++)for(const v of output.getChannelData(c))peak=Math.max(peak,Math.abs(v));
  check(peak<.99&&peak>.13,'mix peak '+peak);
  window.AudioContext=native;ac=null;master=null;fxBus=null;voiceMix=null;scoreMix=null;
  ({mode,quest,zone,duel,courier,weatherEnabled,volume,fxVol,scoreVol,voiceVol,legacySFX,P}=saved);
  for(const [key,value] of prefs)writeValue(key,value);
  return {decoded:keys.length,voices:transcripts.length,legacy:legacy.length,duration:total.toFixed(1),
   peak:peak.toFixed(3),steps:floors.length,starts:events.length,voiceRMS:[quietest,loudest].map(v=>v.toFixed(3))}
 });
 console.log('Decoded every recording and rendered timed mix',result)
};
