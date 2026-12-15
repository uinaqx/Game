// Exercise the shipping UI events (including DOM replacement during a click),
// then render the busiest cursor sweep over a stable musical reference.
module.exports=async page=>{
 const {report,pcm}=await page.evaluate(async preview=>{
  const rate=48000,ctx=new OfflineAudioContext(2,21*rate,rate),native=window.AudioContext;
  const old={volume,scoreVol,voiceVol,fxVol,legacySFX,weatherEnabled,mistLevel,stats};
  const prefs=['weather','fog','sfxPack','vol','score','dialog','fx'].map(k=>['ashmoon.'+k,readValue('ashmoon.'+k)]);
  const live=[],events=[];
  let time=0;
  const check=(v,why)=>{if(!v)throw Error(why+' '+JSON.stringify({time,mode,last:events.slice(-4)}))};
  function source(){
   const node=ctx.createBufferSource(),start=node.start.bind(node);
   node.start=(at,from=0,...rest)=>{
    if(node.buffer===samples.ink_ui)events.push({time:at,slot:Math.round(from/.48),rate:node.playbackRate.value});
    if(node.buffer===samples.fx_confirm)live.push(at);
    start(at,from,...rest)
   };
   return node
  }
  window.AudioContext=class{constructor(){return new Proxy(ctx,{get(o,k){
   if(k==='state')return 'running';
   if(k==='currentTime')return time;
   if(k==='createBufferSource')return source;
   const value=o[k];return typeof value==='function'?value.bind(o):value
  }})}};
  if(ac)await ac.close();
  mode='menu';uiMode();ac=null;volume=voiceVol=fxVol=1;scoreVol=0;
  audioStart();await decoded;
  check(abs(samples.ink_ui.duration-18*.48)<.002,'gesture bank duration');
  function heard(slot){
   const hits=events.filter(x=>abs(x.time-time)<.0001);
   check(hits.length===1&&hits[0].slot===slot,'expected one gesture '+slot)
  }
  time=.2;mouseActive=true;opts[1].dispatchEvent(new MouseEvent('mouseenter'));
  check(events.length===0&&selected===0,'stationary pointer should not steal focus');
  opts[1].dispatchEvent(new PointerEvent('pointermove',{pointerType:'mouse',movementX:2,bubbles:true}));
  check(events.length===1&&selected===1,'pointer focus');
  time=.478;select(1);check(events.length===1,'same focus repeated');
  time=.62;dispatchEvent(new KeyboardEvent('keydown',{code:'Tab',cancelable:true}));
  check(events.length===2&&selected===2,'keyboard focus');
  const pad={connected:true,buttons:Array.from({length:18},()=>({pressed:false,value:0})),axes:[0,0,0,0]};
  const original=Object.getOwnPropertyDescriptor(navigator,'getGamepads');
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
  function button(i){
   pad.buttons[i].pressed=true;gamepad();pad.buttons[i].pressed=false;gamepad()
  }
  time=.97;button(13);check(events.length===3&&isPad,'gamepad focus');
  const before=events.length;
  for(let k=0;k<600;k++){
   time=1.31+.005*k+.00126*sin(1.23*k);select((k+2)%opts.length);
   check([...activeFx].filter(x=>x.group==='uiFocus').length<=1,'queued hover voices')
  }
  const sweep=events.slice(before);
  check(sweep.length>=30&&sweep.length<=32,'pointer sweep count');
  check(sweep.every((e,i)=>e.slot<5&&(!i||e.time-sweep[i-1].time>=.0959)),'sweep spacing');
  check(new Set(sweep.map(e=>e.slot)).size>=4,'focus pitch variety');
  check(!live.length,'original confirm played on focus');
  time=4.78;
  select(opts.findIndex(el=>el.getAttribute('onclick')?.includes('settings')),false);
  button(0);check(mode==='settings','controller confirm');heard(5);
  if(original)Object.defineProperty(navigator,'getGamepads',original);else delete navigator.getGamepads;
  prevButtons=[];usePad(false);
  time=5.31;$('weather').click();heard(weatherEnabled?8:9);
  time=5.6;$('weather').click();heard(weatherEnabled?8:9);
  time=5.93;$('mistLevel').click();heard(10);
  const mist=mistLevel;
  time=6.05;dispatchEvent(new KeyboardEvent('keydown',{code:'KeyQ'}));heard(10);
  check(mistLevel===(mist+2)%3,'keyboard reverse adjustment');
  time=6.17;dispatchEvent(new KeyboardEvent('keydown',{code:'KeyE'}));heard(10);
  check(mistLevel===mist,'keyboard forward adjustment');
  time=6.29;$('packFX').click();heard(10);
  time=6.77;$('packFX').click();heard(10);
  time=7.32;navBack();heard(6);
  time=7.87;openGallery();heard(5);
  time=8.43;changeShelf('album');heard(11);
  time=8.84;document.querySelector('.musicRoom button').click();heard(16);
  time=9.03;select(selected+1);heard(16);
  time=9.19;changeShelf('screen');heard(11);
  time=9.58;
  const lock=document.querySelector('[data-reel][aria-disabled="true"],.filmstrip button.locked');
  if(lock)lock.click();else sfx('block');
  heard(12);
  time=9.98;closeBook();heard(6);
  time=10.52;stats={parries:0,hits:0,ripostes:0,dodges:0};mode='play';uiMode();
  time=10.87;pauseToggle();heard(14);
  time=11.41;pauseToggle();heard(15);
  time=11.98;mode='bindings';sfx('nav');heard(13);
  time=12.59;mode='courierRace';courier={ready:1.6};sfx('nav');heard(17);
  time=13.39;courier.ready=.8;sfx('nav');heard(17);
  check(events.at(-1).rate>events.at(-2).rate,'countdown contour');
  time=13.8;courier=null;mode='menu';uiMode();
  time=14.34;uiTone('accept');heard(7);
  time=14.61;mode='tune';uiSceneSound(mode);heard(16);
  const melody=chime;chime={playing:true};
  time=14.82;const demo=events.length;select(selected+1);
  check(events.length===demo,'cursor obscured bell demo');chime=melody;mode='menu';
  check(!legacySFX||live.length>=2,'private pack confirm layer');
  time=14.92;fxVol=0;fxBus.gain.setTargetAtTime(0,time,.016);
  uiSceneSound(mode);
  const muted=events.length;
  for(let i=0;i<9;i++){time+=.063;select(i)}
  busLevel(0,-1);check(scoreVol===1,'music backwards from zero');
  busLevel(0);check(scoreVol===0,'music forward from full');
  busLevel(1,-1);check(voiceVol===.8,'voice backwards');
  busLevel(1);check(voiceVol===1,'voice forward');
  time=15.66;volumeTo(0);fxVol=1;fxBus.gain.setTargetAtTime(1,time,.016);
  adjustFx();check(fxVol===0,'effects wrap at full');
  adjustFx(-1);check(fxVol===1,'effects backwards from zero');
  for(let i=0;i<9;i++){time+=.063;select(i)}
  check(events.length===muted,'silent controls generated clicks');
  // Compare the same 432 Hz signal in the score bus before and during 360
  // changes of focus. The test also catches accidental dialogue ducking.
  time=16.42;volumeTo(1);
  for(const b of Object.values(loops))b.source.stop(time);
  const ref=ac.createOscillator(),trim=ac.createGain();
  ref.frequency.value=432;trim.gain.value=.101;
  ref.connect(trim).connect(scoreBus);scoreMix.gain.setTargetAtTime(1,time,.016);
  ref.start(16.8);ref.stop(20.78);
  for(let i=0;i<360;i++){time=18.21+.006*i;select(i%opts.length)}
  check(Object.keys(loops).length===1&&!vo,'focus disturbed the score');
  const out=await ctx.startRendering(),a=out.getChannelData(0),b=out.getChannelData(1);
  function peak(lo,hi){
   let p=0;
   for(let i=Math.round(lo*rate);i<Math.round(hi*rate);i++)p=max(p,abs(a[i]),abs(b[i]));
   return p
  }
  function tone(start){
   let x=0,y=0;
   for(let i=0;i<rate;i++){
    const t=i*432*TAU/rate,v=a[Math.round(start*rate)+i];
    x+=v*sin(t);y+=v*cos(t)
   }
   return hypot(x,y)*2/rate
  }
  const single=peak(.19,1.19),rapid=peak(1.31,4.56),late=peak(3.1,4.56),actions=peak(4.68,14.79);
  const baseline=tone(17.04),underCursor=tone(18.9);
  const mutedPeak=peak(15.14,16.41);
  let pcm='';
  if(preview){
   const data=new Int16Array(2*16*rate);
   for(let i=0;i<16*rate;i++){data[2*i]=a[i]*32767;data[2*i+1]=b[i]*32767}
   const bytes=new Uint8Array(data.buffer);
   for(let i=0;i<bytes.length;i+=24576)pcm+=btoa(String.fromCharCode(...bytes.subarray(i,i+24576)))
  }
  const report={attempts:600,sounded:sweep.length,gestures:new Set(events.map(e=>e.slot)).size,
   peaks:[single,rapid,late,actions].map(v=>+v.toFixed(4)),mutedPeak,reference:[baseline,underCursor].map(v=>+v.toFixed(5))};
  ({volume,scoreVol,voiceVol,fxVol,legacySFX,weatherEnabled,mistLevel,stats}=old);
  for(const [key,v] of prefs)writeValue(key,v);
  window.AudioContext=native;ac=null;master=fxBus=voiceMix=scoreMix=null;
  return {report,pcm}
 },!!process.env.UI_PREVIEW);
 if(pcm)require('node:fs').writeFileSync(process.env.UI_PREVIEW,Buffer.from(pcm,'base64'));
 console.log('UI navigation, actions and music isolation',report);
 const [single,rapid,late,actions]=report.peaks,[baseline,underCursor]=report.reference;
 if(!(single>.021&&single<.147))throw Error('focus level');
 if(!(rapid<.151&&late<rapid*.82))throw Error('rapid focus level');
 if(!(actions<.24&&actions>single))throw Error('UI action peak');
 if(!(report.mutedPeak<.0001))throw Error('muted output has a tail');
 if(!(Math.abs(underCursor-baseline)<.002&&baseline>.08))throw Error('score level changed')
};
