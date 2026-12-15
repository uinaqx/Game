// The three song buffers all play in the same graph. Transitions and dialogue ducking
// use scheduled gain envelopes, so the same mix is usable in an OfflineAudioContext.
let ac=null,volume=.74,master,noise,scoreBus,sceneMusic='',loops={},samples={},vo=null,voiceEnd=0,lastBark=-15,voiceTag=0,decoded;
let scoreVol=1,voiceVol=1,scoreMix,voiceMix;
function busLevel(k){
 let song=k===0,v=((Math.round((song?scoreVol:voiceVol)*5)+1)%6)/5;
 if(song)scoreVol=v;else voiceVol=v;
 writeValue(song?'ashmoon.score':'ashmoon.dialog',v);
 if(ac)(song?scoreMix:voiceMix).gain.setTargetAtTime(v,ac.currentTime,.025);
 optionsText();sfx('nav')
}
// Offsets are seconds in the nine supplied recordings. Closely grouped hits share an accent.
let fxVol=Number(readValue('ashmoon.fx')??.8),fxBus;
let activeFx=new Set(),fxLast={};
function adjustFx(){
 fxVol=((Math.round(fxVol*5)+1)%6)/5;writeValue('ashmoon.fx',fxVol);
 if(fxBus)fxBus.gain.setTargetAtTime(fxVol,ac.currentTime,.016);
 optionsText();sfx('nav')
}
function cutFx(group){
 if(!ac)return;
 for(let x of activeFx)if(!group||x.group===group){
  let t=ac.currentTime;
  x.amp.gain.cancelScheduledValues(t);x.amp.gain.setTargetAtTime(.0001,t,.009);
  try{x.node.stop(t+.034)}catch{}activeFx.delete(x)
 }
}
function playFx(key,gain,from=0,to=20,rate=1,group='',tail=.066){
 if(!ac||!volume||!fxVol)return;
 let b=samples['fx_'+key];if(!b)return;
 let t=ac.currentTime,span=(min(b.duration,to)-from)/rate;
 if(span<=.005)return;
 let node=ac.createBufferSource(),amp=ac.createGain();node.buffer=b;node.playbackRate.value=rate;
 node.connect(amp).connect(fxBus);
 amp.gain.setValueAtTime(.00001,t);amp.gain.linearRampToValueAtTime(gain,t+.004);
 amp.gain.setValueAtTime(gain,t+span-min(span*.36,tail));amp.gain.linearRampToValueAtTime(.00001,t+span);
 let rec={node,amp,group};activeFx.add(rec);node.onended=()=>activeFx.delete(rec);
 node.start(t,from);node.stop(t+span)
}
const actionSfx={
 parryCue:['cue',1.97,.062],parry:['hit',.49,.014],guard:['slash',.42,.216,.492,.95],
 block:['crush',.6,.246,.666,.92],nav:['confirm',.46],roll:['slash',.64,.204,.53,.89],
 dash:['slash',.94,.199,.58,1.1],swing:['slash',1.38,.018,.298,1,'sword'],
 crush:['crush',.97,.175,1.04,.98,'sword'],hit:['slash',1.09,.606,.959,1.05],
 damage:['crush',.85,.218,.862,.853],break:['ex',.952,.605,1.64,.94],
 spark:['spark',1.29,.041,1.195,1,'sword'],surging:['ex',1.22,.048,.566,1,'sword'],
 launch:['ex',.946,.087,.697,1.13,'sword'],slam:['ex',1.05,.682,2.348,.94,'sword'],
 shot:['shot',1.37,.108,.768,1.05],boom:['crush',.749,.202,.938,.778],
 beast:['ex',.93,.058,.481,.72],bite:['crush',.81,.164,.746,.8],
 enemySwing:['slash',1.05,.22,.61,.843],charge:['spark',.58,.036,.479,.692],
 ascent:['end',1.02,.032,1.649,1,'rain'],shower:['end',1.21,3.353,5.95,1,'rain',.27]
};
function recordedSfx(name,t){
 let s=actionSfx[name];if(!s||!samples['fx_'+s[0]])return false;
 let gate={hit:.068,damage:.067,boom:.115,break:.134,nav:.028}[name]||0;
 if(t>=(fxLast[name]??-1)&&t-(fxLast[name]??-1)<gate)return true;
 fxLast[name]=t;playFx(...s);return true
}
function audioStart(){
 if(ac){if(ac.state==='suspended')ac.resume();return}
 if(!window.AudioContext)return;
 ac=new AudioContext();
 let limiter=ac.createDynamicsCompressor();limiter.threshold.value=-11;limiter.ratio.value=4;limiter.attack.value=.004;limiter.release.value=.21;limiter.connect(ac.destination);
 master=ac.createGain();master.gain.value=volume;master.connect(limiter);
 fxBus=ac.createGain();fxBus.gain.value=fxVol;fxBus.connect(master);fxLast={};
 scoreMix=ac.createGain();scoreMix.gain.value=scoreVol;scoreMix.connect(master);
 voiceMix=ac.createGain();voiceMix.gain.value=voiceVol;voiceMix.connect(master);
 scoreBus=ac.createGain();scoreBus.connect(scoreMix);
 noise=ac.createBuffer(1,ac.sampleRate*3,ac.sampleRate);
 let a=noise.getChannelData(0);for(let i=0;i<a.length;i++)a[i]=random()*2-1;
 sceneMusic='';loops={};samples={};
 decoded=Promise.all(Object.entries(sounds).map(async([k,b])=>{
  let data=Uint8Array.from(atob(b),c=>c.charCodeAt(0));
  samples[k]=await ac.decodeAudioData(data.buffer)
 })).then(()=>music()).catch(console.error)
}
function volumeTo(n){volume=n;writeValue('ashmoon.vol',n);if(master)master.gain.setTargetAtTime(n,ac.currentTime,.028)}
function voiceOff(){if(vo)try{vo.stop(ac.currentTime)}catch{}vo=null}
function stopVoice(){voiceTag++;voiceOff();voiceEnd=0;$('speech').hidden=true}
function speak(tag,force=true){
 if(!ac||!sounds[tag])return;
 if(!force&&(ac.currentTime<voiceEnd||ac.currentTime-lastBark<9.7))return;
 if(!force)lastBark=ac.currentTime;
 let ticket=++voiceTag;
 function say(){
  if(ticket!==voiceTag||!samples[tag])return;
  voiceOff();vo=ac.createBufferSource();vo.buffer=samples[tag];
  let amp=ac.createGain();amp.gain.value=.99;vo.connect(amp).connect(voiceMix);
  let t=ac.currentTime;vo.start(t);voiceEnd=t+max(.82,vo.buffer.duration-1.42);
  let [,,name,txt]=lines.find(v=>v[0]===tag);$('speech').innerHTML='<b>'+name+'</b>'+txt;$('speech').hidden=false;
  let g=scoreBus.gain;g.cancelScheduledValues(t);g.setTargetAtTime(voiceVol?.39:1,t,.09);g.setTargetAtTime(1,voiceEnd,.52)
 }
 if(samples[tag])say();else decoded.then(say)
}
function music(){
 if(!ac)return;
 let t=ac.currentTime;
 if(t>voiceEnd)$('speech').hidden=true;
 let song=mode==='play'&&!roaming()?(stage===2&&B.phase?'coronation':'pursuit'):'estuary';
 let state=song+(['menu','play','victory'].includes(mode)?'':'soft');
 if(!samples[song]||sceneMusic===state)return;
 sceneMusic=state;
 if(!loops[song]){
  let node=ac.createBufferSource(),amp=ac.createGain();
  node.buffer=samples[song];node.loop=true;amp.gain.value=0;node.connect(amp).connect(scoreBus);node.start(t);
  loops[song]=amp
 }
 for(let [s,b] of Object.entries(loops)){
  b.gain.cancelScheduledValues(t);
  b.gain.setTargetAtTime(s===song?(state.endsWith('soft')?.18:song==='estuary'?.58:.74):.00001,t,s===song?.45:.28)
 }
}
function sfx(name){
 if(!ac||!volume)return;
 let t=ac.currentTime;
 if(recordedSfx(name,t))return;
 function env(v,len,delay=0,attack=.004){
  let g=ac.createGain(),u=t+delay;g.connect(master);
  g.gain.setValueAtTime(.00001,u);g.gain.exponentialRampToValueAtTime(v,u+attack);
  g.gain.exponentialRampToValueAtTime(.00001,u+len);return g
 }
 function blow(f,to,v,len,d=0,attack=.009,q=1){
  let a=ac.createBufferSource(),b=ac.createBiquadFilter();b.type='bandpass';b.Q.value=q;
  b.frequency.setValueAtTime(f,t+d);b.frequency.exponentialRampToValueAtTime(to,t+d+len*.64);
  a.buffer=noise;a.connect(b).connect(env(v,len,d,attack));a.start(t+d,random()*.54);a.stop(t+d+len+.02)
 }
 function thud(f,to,v,len,d=0){
  let o=ac.createOscillator();o.type='sine';o.frequency.setValueAtTime(f,t+d);
  o.frequency.exponentialRampToValueAtTime(to,t+d+len*.47);
  o.connect(env(v,len,d));o.start(t+d);o.stop(t+d+len)
 }
 if(name==='ascend'){
  blow(145,2980,.49,1.31,0,.34,.75);thud(96,43,.48,1.77);
  for(let k of [0,1,2])blow(470+k*611,4900,.19,.76,.18*k,.11,3);
  return
 }
 if(name==='rain'){
  for(let i=0;i<14;i++)blow(4900-i*145,300+i*95,.135,.54,i*.018,.09,1.76);
  thud(222,36,.38,.43);return
 }
 if(name==='quench'){
  blow(5600,167,.78,.79);blow(896,62,.86,1.92,.042,.087,.81);
  thud(169,33,.72,1.78);thud(209,66,.34,.54,.085);thud(86,39,.37,.84,.216);
  return
 }
 let j=.95+random()*.13;
 if(name==='step'){blow(800,174,.094,.19);thud(98*j,52,.054,.108);return}
 if(name==='nav'){blow(392,120,.123,.195);return}
 if(name==='swing'||name==='crush'||name==='dash'||name==='roll'){
  let h=name==='crush',a=name==='roll'?.47:1;
  blow(210*j,h?588:1870,.4*a,.444,0,.082,.76);blow(2500,312,.31*a,.31,.053,.047);
  thud(h?154:214,47,h?.22:.08,.295,.063);if(name==='dash')blow(1195,3456,.15,.54,.03,.067);return
 }
 if(name==='parryCue'||name==='guard'||name==='charge'||name==='warning'){
  let red=name==='warning'||name==='charge';
  blow(red?353:994,red?96:4517,name==='guard'?.19:.37,.42,0,.067,2);
  thud(red?114:196,red?47:365,red?.21:.076,.394);return
 }
 if(name==='parry'||name==='block'){
  let v=name==='block'?.47:1;
  blow(7200,460,.91*v,.37);blow(2390,183,.62*v,1.06,.04,.044);
  thud(211,44,.64*v,.681);thud(1180,791,.102*v,.284);thud(2227,1599,.09*v,.325);
  blow(349,86,.48*v,.96,.081);return
 }
 if(['hit','damage','break'].includes(name)){
  thud(174*j,42,.38,.432);blow(1673,182,.59,.352);blow(5194,773,.24,.19);
  if(name==='break')blow(5243,136,.87,.98,.04);return
 }
 if(name==='heal'||name==='rest'||name==='bell'){
  blow(150,876,.192,1.43,0,.26);thud(76,53,.19,1.63);blow(1960,420,.176,1.47,.15,.093);return
 }
 blow(712,82,.76,1.91);thud(148,36,.59,1.265);blow(191,65,.77,2.15,.122,.11);
 if(name==='change'||name==='death'||name==='win')thud(69,37,.272,2.4,.19)
}
