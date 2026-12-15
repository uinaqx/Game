// Music, voices and effects have independent buses. Transitions and dialogue ducking
// use scheduled gain envelopes, so the same mix is usable in an OfflineAudioContext.
let ac=null,volume=.74,master,noise,scoreBus,sceneMusic='',loops={},samples={},vo=null,voiceEnd=0,lastBark=-15,voiceTag=0,decoded;
let scoreVol=1,voiceVol=1,scoreMix,voiceMix,actionBus,airBus,voiceGain;
function busLevel(k,dir=1){
 let song=k===0,v=((Math.round((song?scoreVol:voiceVol)*5)+6+dir)%6)/5;
 if(song)scoreVol=v;else voiceVol=v;
 writeValue(song?'ashmoon.score':'ashmoon.dialog',v);
 if(ac)(song?scoreMix:voiceMix).gain.setTargetAtTime(v,ac.currentTime,.025);
 if(!song){duckForSpeech();showSpeech()}
 optionsText();sfx('nav')
}
// Offsets are seconds in the nine supplied recordings. Closely grouped hits share an accent.
let fxVol=setting('fx',.8),fxBus;
let activeFx=new Set(),fxLast={};
const oldFX=!!sounds.fx_cue,dialogues=new Map(lines.map(row=>[row[0],row]));
let legacySFX=oldFX&&readValue('ashmoon.sfxPack')!=='studio',clipLoads=new Map(),spoken=new Map(),lastSong='';
let musicPreview='',ambienceVoice=null,speechTag='',speechMode='',speechMissing=false;
const failedClips=new Map(),extraScores=new Map(),riteClips=new Map(),airClips=new Map();
const generalTracks=new Set(['estuary','pursuit','breeze','rainfall','undersea']);
// Keep random takes independent of encounter rolls and game simulation speed.
let soundSeed=30481,lastTake={},lastSprint=-60,rushSince=-1,nextDetail=0,fieldName='';
const foleyRand=()=>((soundSeed=Math.imul(soundSeed,1664525)+1013904223)>>>0)/4294967296;
// Each cell in studio/interface.py lasts 480 ms including the silent guard.
// The first five cells are a single pentatonic scale.
const uiNotes={
 focus:[0,.171,.134],open:[5,.468,.298],back:[6,.466,.264],accept:[7,.253,.274],
 on:[8,.254,.249],off:[9,.254,.241],adjust:[10,.158,.208],page:[11,.31,.151],
 locked:[12,.211,.232],pin:[13,.419,.284],pause:[14,.421,.246],resume:[15,.421,.238],
 media:[16,.19,.101],count:[17,.235,.332]
};
const uiAudio={scene:'',detail:false,pin:-1,focus:-10,action:-10,streak:0};
const focusInterval=.096,afterAction=.131;
let uiPress=null;
function livePress(){return uiPress?.event.eventPhase?uiPress:null}
// A browser may only grant its audio context on the very first selection.
// Keep that gesture responsive even while the local Ogg is still decoding.
function coldUITone(slot,gain,group,t){
 const node=ac.createBufferSource(),amp=ac.createGain(),rate=ac.sampleRate;
 const hz=slot<5?[392,440,523,587,659][slot]:[5,8,15].includes(slot)?440:294;
 const b=ac.createBuffer(1,Math.round(rate*.125),rate),v=b.getChannelData(0),white=noise.getChannelData(0);
 let dark=0,light=0;
 for(let i=0;i<v.length;i++){
  const u=i/rate,p=TAU*hz*u;
  dark+=.052*(white[i]-dark);light+=.213*(white[i]-light);
  const rim=(slot===11||slot===16)?0:.219*(sin(p)+.201*sin(p*1.866))*exp(-u*33);
  v[i]=(rim+.353*(light-dark)*exp(-u*26))*smooth(u/.006)*smooth((.124-u)/.041)
 }
 node.buffer=b;amp.gain.value=gain;
 node.connect(amp).connect(fxBus);
 const rec={node,amp,group,key:'ui_cold',end:t+.125};
 activeFx.add(rec);node.onended=()=>activeFx.delete(rec);
 node.start(t);node.stop(rec.end)
}
function uiTone(name,index=0,pan=0,rate=1){
 const press=livePress();if(press)press.heard=true;
 if(!ac||!volume||!fxVol||reel?.paused)return;
 const u=uiAudio,t=ac.currentTime,focus=name==='focus';
 let [slot,span,gain]=uiNotes[name];
 if(focus){
  // Cap pointer sweeps at roughly 10 notes/s. A held direction gets
  // softer; the first deliberate selection after the sweep is always clear.
  const gap=t-u.focus;
  if(gap<focusInterval||t-u.action<afterAction)return;
  u.streak=gap<.192?min(u.streak+1,5):0;u.focus=t;
  slot+=index%5;gain*=1-.119*u.streak;span-=.009*u.streak
  // The audition owns the pitch. A trace of air still marks each movement.
  if(musicPreview){slot=uiNotes.media[0];gain*=.493}
 }else{
  const gap=t-u.action;
  if(gap<.053)return;
  if(gap<.183)gain*=.762;
  u.action=t;u.streak=0
 }
 // One decaying focus or confirmation at a time. No music ducking,
 // compressor change, timers, or queued UI events after navigation stops.
 cutFx('uiFocus');cutFx('uiAction');
 const group=focus?'uiFocus':'uiAction';
 if(!samples.ink_ui){coldUITone(slot,gain,group,t);return}
 const from=slot*.48;
 playFx('ink_ui',gain,from,from+span,rate,group,.023,pan,0,fxBus);
 // Keep the supplied confirm recording as a quiet attack in the private
 // pack, never as a repeating hover or cursor movement.
 if(legacySFX&&(name==='accept'||name==='open'))
  playFx('confirm',.043,.006,.123,1,group,.041,pan*.41,0,fxBus)
}
function uiFocusSound(button,previous,index){
 if(!ac||!volume||!fxVol||!button||mode==='tune'&&(chime?.playing||button.closest('#keys3')))return;
 if(ac.currentTime-uiAudio.focus<focusInterval||ac.currentTime-uiAudio.action<afterAction)return;
 const r=button.getBoundingClientRect(),pan=clamp((r.left+r.width*.5)/max(1,innerWidth)-.5,-.31,.31);
 const low=button.matches('.locked,.inactive,[aria-disabled="true"]')||mode==='tune';
 const offset=button.closest('#library aside,#menu')?1:button.closest('#options')?2:0;
 const tone=low?0:4-(index+offset)%5;
 uiTone('focus',tone,pan,low?.813:index<previous?1.014:.986)
}
function uiSceneSound(next){
 const u=uiAudio,prior=u.scene,detail=u.detail;
 u.scene=next;
 u.detail=next==='library'?reading?.index>=0:next==='hunts'?eclipsePane:false;
 if(next==='atlas')u.pin=quest?.pin;
 if(!prior||!window.ready||!ac)return;
 if(prior===next){
  if(detail!==u.detail){
   if(!u.detail)uiTone('back');
   else if(next==='hunts')uiTone('open')
  }
  return
 }
 if(next==='pause'&&prior==='play'||next==='courierPause'&&prior==='courierRace'){uiTone('pause');return}
 if(next==='play'&&prior==='pause'||next==='courierRace'&&prior==='courierPause'){uiTone('resume');return}
 if(next==='film'||next==='conversation'||next==='courierRace')return;
 if(next==='tune'){uiTone('media');return}
 if(next==='play'){
  if(['atlas','library','camp','photo','tune','prism','engrave','help'].includes(prior))uiTone('back');
  return
 }
 if(['death','report','graduation','victory','archiveEnd','courierResult','expResults','camp'].includes(next))return;
 const back=next==='menu'||next==='pause'||next==='courierPause'||
  next==='settings'&&['comfort','bindings'].includes(prior)||
  next==='library'&&prior==='film'||next==='hunts'&&prior==='report'||
  next==='courier'&&prior!=='menu'||next==='classroom'&&prior!=='menu'||
  next==='atlas'&&prior==='panorama'||next==='slots'&&prior!=='menu';
 uiTone(back?'back':'open')
}
function uiOptionValue(id){
 switch(id){
  case 'audioBtn':return !!volume;
  case 'vol':return volume;
  case 'fxVol':return fxVol;
  case 'voiceVol':return voiceVol;
  case 'scoreVol':return scoreVol;
  case 'weather':return weatherEnabled;
  case 'dynamic':return autoScale;
  case 'reverseY':return invertY;
  case 'cutOption':return showReels;
  case 'showHits':return numbersOn;
  case 'showFPS':return fpsVisible;
  case 'showPad':return rumbleOn;
  case 'showTutor':return tutorialOn;
  case 'motionOption':return readValue('ashmoon.motion')!=='off';
  case 'flashes':return 1-inkPulse*.5;
  case 'showText':return readValue('ashmoon.subtitle')!=='off'
 }
}
function uiSettingSound(button,dir=1){
 if(livePress()||!button?.isConnected||!['settings','comfort'].includes(mode))return;
 if(button.id==='diff'&&fixedDifficulty()){uiTone('locked');return}
 const value=uiOptionValue(button.id);
 if(typeof value==='boolean')uiTone(value?'on':'off');
 else uiTone('adjust',0,0,typeof value==='number'?.843+.349*value:dir<0?.934:1.024)
}
// Keyboard and controller confirmation call the same button.click() as a
// pointer. Capture the source before the new panel replaces its DOM, then
// fill in a click only if the action didn't already play its own sound.
document.addEventListener('click',event=>{
 if(!window.ready||['play','courierRace','film','conversation','panorama'].includes(mode))return;
 const button=event.target.closest?.('button');
 if(!button||button.disabled||!button.closest('#view')||button.closest('#keys3,.turnPrism'))return;
 const locked=button.matches('.locked,.inactive,[aria-disabled="true"]')||button.id==='diff'&&fixedDifficulty();
 const kind=locked?'locked':button.closest('.musicRoom')?'media':
  button.closest('#options,#freeLab,#audioBtn,#photoActions,#folioZoom')?'adjust':
  button.closest('.folio,[data-task],#errands,#fieldPin,#pinButton')?'pin':'accept';
 uiPress={event,button,kind,at:mode,heard:false}
},true);
document.addEventListener('click',event=>{
 const input=uiPress;if(input?.event!==event)return;
 uiPress=null;
 if(input.heard||input.at!==mode)return;
 const {button,kind}=input;
 if(kind!=='adjust'){uiTone(kind);return}
 if(button.closest('#options')){uiSettingSound(button);return}
 const value=uiOptionValue(button.id);
 if(typeof value==='boolean')uiTone(value?'on':'off');
 else uiTone('adjust',0,0,typeof value==='number'?.843+.349*value:1)
});
function uiEffect(name){
 const press=livePress();
 if(name==='nav'&&mode!=='play'){
  if(mode==='courierRace')uiTone('count',0,0,courier?.ready>.91 ? .891 : 1.122);
  else if(mode==='atlas'){
   if(uiAudio.pin!==quest?.pin){uiAudio.pin=quest?.pin;uiTone('pin')}
   else uiTone('focus',previewLand%5)
  }else if(mode==='camp')uiTone('locked');
  else if(mode==='bindings')uiTone('pin');
  else if(!press&&['settings','comfort'].includes(mode))uiSettingSound(opts[selected]);
  else if(!press)uiTone('adjust');
  return true
 }
 if(name==='paper'&&mode!=='play'&&mode!=='courierRace'&&!filmActive()){
  uiTone(uiAudio.scene===mode?'page':'open');return true
 }
 if(name==='block'&&['library','camp','engrave'].includes(mode)){uiTone('locked');return true}
 if(name==='spark'&&mode==='engrave'){uiTone('pin');return true}
 if(press)press.heard=true;
 return false
}
function togglePack(){
 if(oldFX){legacySFX=!legacySFX;writeValue('ashmoon.sfxPack',legacySFX?'legacy':'studio')}
 optionsText();cutFx();
 if(mode==='settings'){
  uiTone('adjust');
  if(legacySFX)playFx('hit',.047,.014,.394,1,'uiAction',.119);
  else playFx('ink_parry',.119,0,.396,1,'uiAction',.119)
 }else sfx('parry')
}
function recentClip(list,tag,limit){
 list.delete(tag);list.set(tag,true);
 while(list.size>limit){
  const k=list.keys().next().value;list.delete(k);
  if(!loops[k])delete samples[k]
 }
}
function fetchSound(tag){
 if(!ac||!sounds[tag])return Promise.resolve(null);
 if(samples[tag]){
  if(spoken.has(tag))recentClip(spoken,tag,14);
  if(extraScores.has(tag))recentClip(extraScores,tag,2);
  if(riteClips.has(tag))recentClip(riteClips,tag,2);
  if(airClips.has(tag))recentClip(airClips,tag,2);
  return Promise.resolve(samples[tag])
 }
 if(clipLoads.has(tag))return clipLoads.get(tag);
 if((failedClips.get(tag)||0)>ac.currentTime)return Promise.resolve(null);
 const ctx=ac;
 const load=assetBytes(sounds[tag]).then(raw=>ctx.decodeAudioData(raw.buffer)).then(buffer=>{
  if(ctx!==ac)return null;
  samples[tag]=buffer;failedClips.delete(tag);
  if(dialogues.has(tag))recentClip(spoken,tag,14);
  else if(tag.startsWith('rite_'))recentClip(riteClips,tag,2);
  else if(tag.startsWith('air_'))recentClip(airClips,tag,2);
  else if(!generalTracks.has(tag)&&!tag.startsWith('fx_')&&!tag.startsWith('ink_'))recentClip(extraScores,tag,2);
  return buffer
 }).catch(err=>{
  if(ac===ctx){failedClips.set(tag,ctx.currentTime+8);console.warn('音频未能载入',tag,err.message)}
  return null
 }).finally(()=>{if(clipLoads.get(tag)===load)clipLoads.delete(tag)});
 clipLoads.set(tag,load);return load
}
const precacheSpeech=tags=>tags.forEach(tag=>fetchSound(tag));
function adjustFx(dir=1){
 fxVol=((Math.round(fxVol*5)+6+dir)%6)/5;writeValue('ashmoon.fx',fxVol);
 if(fxBus)fxBus.gain.setTargetAtTime(fxVol,ac.currentTime,.016);
 optionsText();sfx('nav')
}
function fadeSource(node,amp,t){
 const g=amp.gain;
 if(g.cancelAndHoldAtTime)g.cancelAndHoldAtTime(t);else g.cancelScheduledValues(t);
 g.setTargetAtTime(.00001,t,.006);
 try{node.stop(t+.036)}catch{}
}
function cutFx(group){
 if(!ac)return;
 for(let x of activeFx)if(!group||x.group===group){
  fadeSource(x.node,x.amp,ac.currentTime);activeFx.delete(x)
 }
}
function playFx(key,gain,from=0,to=20,rate=1,group='',tail=.066,pan=0,delay=0,bus=actionBus){
 if(!ac||!volume||!fxVol)return;
 key=key.startsWith('ink_')?key:'fx_'+key;
 const b=samples[key];if(!b)return;
 let t=ac.currentTime+delay,span=(min(b.duration,to)-from)/rate;
 if(span<=.005)return;
 if(activeFx.size>30){
  for(const x of activeFx)if(x.end<=ac.currentTime)activeFx.delete(x);
  if(activeFx.size>30&&['step','field','layer'].includes(group))return
 }
 let node=ac.createBufferSource(),amp=ac.createGain();node.buffer=b;node.playbackRate.value=rate;
 if(pan&&ac.createStereoPanner){
  const stereo=ac.createStereoPanner();stereo.pan.value=clamp(pan,-1,1);
  node.connect(stereo).connect(amp);
  if(b.numberOfChannels===1)gain*=Math.SQRT2
 }else node.connect(amp);
 amp.connect(bus);amp.gain.value=0;
 amp.gain.setValueAtTime(.00001,t);amp.gain.linearRampToValueAtTime(gain,t+.004);
 amp.gain.setValueAtTime(gain,t+span-min(span*.36,tail));amp.gain.linearRampToValueAtTime(.00001,t+span);
 let rec={node,amp,group,key,pan,end:t+span};activeFx.add(rec);node.onended=()=>activeFx.delete(rec);
 node.start(t,from);node.stop(t+span)
}
const actionSfx={
 parryCue:['cue',1.97,.062],parry:['hit',.39,.014],guard:['slash',.42,.216,.492,.95],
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
const studioSfx={
 moonReady:['moonReady',.96],moonBreak:['moonBreak',1.15],weave:['weave',.83],stamp:['stamp',.72],
 prism:['prism',.83],
 parryCue:['cue',.87],parry:['parry',1.12],guard:['block',.42],block:['block',.87],nav:['nav',.46],
 roll:['swing',.62,0,.38,.79],dash:['swing',.91,0,.38,1.12],swing:['swing',1.04,0,.38,1,'sword'],
 crush:['crush',1.04,0,1,.97,'sword'],hit:['hit',.94],damage:['crush',1.01,0,.81,.71],break:['parry',.97,0,1.1,.72],
 spark:['spark',1.05,0,1,1,'sword'],surging:['surge',1.17,0,.62,1,'sword'],launch:['surge',1.04,0,.52,1.3,'sword'],
 slam:['crush',1.07,0,1,.88,'sword'],shot:['shot',1.07],boom:['crush',1,0,1,.69],beast:['beast',1.13],
 bite:['beast',1.04,0,.47,1.31],enemySwing:['swing',.97,0,.38,.69],charge:['spark',.67,0,.52,.68],
 ascent:['ascent',.954,0,1.69,1,'rain'],shower:['shower',1.19,0,1.91,1,'rain'],bell:['bell',.83],
 rest:['rest',.83],paper:['paper',.47],win:['victory',.709],heal:['rest',.86,0,1.6,1.25]
};
// Each compact bank has equal-length takes with a clean end. Rotate takes
// before varying playback rate so rapid steps never retrigger the same grain.
function foleyBank(name,count,gain,pan,rate=1,group='layer',delay=0){
 const key='ink_'+name,b=samples[key];if(!b)return false;
 let take=Math.floor(foleyRand()*count);
 if(take===lastTake[key])take=(take+1)%count;
 lastTake[key]=take;
 const span=b.duration/count;
 playFx(key,gain,take*span,(take+1)*span,rate,group,.028,pan,delay,group==='field'?airBus:actionBus);
 return true
}
function worldPan(pos){
 if(!pos||!P)return 0;
 const x=pos[0]-P.pos[0],z=pos[2]-P.pos[2];
 return .78*(x*cos(camera.yaw)-z*sin(camera.yaw))/max(3.5,hypot(x,z))
}
function wetWeather(){
 return weatherEnabled&&(landscape()?rainySet.has(zone):hunt?.i===3||hunt?.i===5)
}
function floorSound(point){
 if(waterDepth()>.42)return 'Deep';
 if(wetWeather())return 'Rain';
 if(!landscape())return weatherEnabled&&(hunt?.i===0||hunt?.i===4)?'Frost':'Stone';
 if(rangeXZ(point,lands[zone])>lands[zone][3]-.82){
  // Match the actual timber spans exported by studio/archipelago.py.
  for(const {i,j,a,v,lo,hi} of roads){
   if((zone!==i&&zone!==j)||max(i,j)<16||max(i,j)>=32||[29,30,23,21,22].includes(i)||j===30)continue;
   const x=point[0]-a[0],z=point[2]-a[2],along=x*v[0]+z*v[2];
   if(along>lo-.48&&along<hi+.48&&abs(x*v[2]-z*v[0])<4.23)return 'Wood'
  }
  return 'Stone'
 }
 if(weatherEnabled&&coldSet.has(zone))return 'Frost';
 if([6,7,25,29].includes(zone))return 'Leaf';
 return [8,16,18,20,23,24,26,27,28,31].includes(zone)?'Wood':'Stone'
}
function stepSound(t){
 if(!P)return false;
 if(t-(fxLast.step??-1)<.073)return true;
 fxLast.step=t;
 const side=P.gait%1<.5?1:-1,point=P.feet?.[side>0?'R':'L']?.p||P.pos;
 const material=floorSound(point),rush=P.windRush>0;
 const speed=clamp(.24*(P.drive||0)+.48*(P.sprint||0)+.28*Number(rush));
 const gain=(.219+.18*speed)*(filmActive()?.53:roaming()?1:.91);
 const pan=side*.124*cos((P.gaitYaw??P.yaw)-camera.yaw);
 const rate=.904+.168*speed+.084*foleyRand();
 if(!foleyBank('step'+material,4,gain,pan,rate,'step'))return false;
 if(side>0||rush)foleyBank('silk',4,gain*(.24+.19*speed),-pan,rate,'step',.049);
 if(speed>.36&&t-(fxLast.jade??-1)>1.92&&foleyRand()<.23){
  fxLast.jade=t;foleyBank('jade',3,.074+.033*speed,-.161,.943+.117*foleyRand(),'step',.084)
 }
 return true
}
const nearFoe=new Set(['hit','parry','block','enemySwing','charge','beast','bite','break','parryCue']);
const clearCue=new Set(['moonReady','parryCue','charge','nav','paper','prism']);
const soundGap={hit:.068,damage:.067,boom:.115,break:.134,nav:.028,stamp:.137,rest:.29};
const phraseSfx={
 rest:['hearth',.963,0,2.64,1,'phrase'],heal:['hearth',.794,0,1.64,1.23,'phrase',.21],
 win:['homecoming',.948,0,3.89,1,'phrase'],death:['ashfall',.79,0,3.31,1,'phrase']
};
// A low double bell (warning), short skin strike (mark), or rising hammered
// strings (release). Stretch the warning to the first mark on either difficulty.
const riteTimbre=[0,1,1,2,0,1,1,2,0,2];
function omenSound(name,elapsed=0){
 const key='ink_'+name,b=samples[key];if(!b)return false;
 const index=hunt?.i??0,slot=riteTimbre[index]??0,span=b.duration/3;
 const wind=hunt?.rite?.active?.beats?.[0]?.at||1.2;
 const rate=name==='omen'?span/wind:.961+(index%4)*.026;
 const level=name==='omen'?.82:name==='omenBeat'?.861:.873;
 if(name!=='omenBeat')cutFx('omen');
 playFx(key,level,span*slot+elapsed*rate,span*(slot+1),rate,'omen',.042,worldPan(B?.pos)*.37,0,fxBus);
 return true
}
function recordedSfx(name,t){
 if(name==='step')return stepSound(t);
 if(name==='omen'||name==='omenBeat'||name==='omenBreak')return omenSound(name);
 const legacy=legacySFX&&actionSfx[name],useOld=legacy&&samples['fx_'+legacy[0]];
 const phrase=phraseSfx[name];
 const s=useOld?legacy:phrase&&samples['ink_'+phrase[0]]?phrase:studioSfx[name];
 if(!s||!samples[(useOld?'fx_':'ink_')+s[0]])return false;
 const prev=fxLast[name]??-1;
 if(t>=prev&&t-prev<(soundGap[name]||0))return true;
 fxLast[name]=t;
 const [key,gain,from,to,rate,group,tail]=s;
 if(group==='phrase')cutFx('phrase');
 const pan=nearFoe.has(name)?worldPan(B?.pos):0;
 playFx(useOld?key:'ink_'+key,gain,from,to,rate,group,tail,pan*.67,0,clearCue.has(name)?fxBus:actionBus);
 if(name==='hit'||name==='damage'||name==='slam'||name==='break'&&P?.type==='riposte'){
  // A short, bright attack for a glancing stroke. Broader hits reach lower
  // and decay later. The first enemy in a sweep supplies the single accent.
  const power=name==='damage'||name==='slam'?.56:P?.impact?.power??.4;
  const pitch=1.175-.42*power+.09*foleyRand();
  foleyBank('impact',3,.222+.5*power,pan,pitch,'layer',.004);
  if(name!=='slam'&&power>.55){
   const bass=ac.createOscillator(),level=ac.createGain(),tail=.092+.104*power;
   bass.frequency.setValueAtTime(189-56*power,t);
   bass.frequency.exponentialRampToValueAtTime(78-29*power,t+tail*.46);
   level.gain.setValueAtTime(.0001,t);
   level.gain.exponentialRampToValueAtTime(.154*power,t+.005);
   level.gain.exponentialRampToValueAtTime(.0001,t+tail);
   bass.connect(level).connect(actionBus);bass.start(t);bass.stop(t+tail)
  }
 }
 if(name==='roll'||name==='dash')foleyBank('silk',4,.417,name==='roll'?-.21:.21,.81+.17*foleyRand(),'layer',.022);
 if(name==='parry')foleyBank('jade',3,.233,-pan,.83+.11*foleyRand(),'layer',.065);
 if(P?.stance&&(name==='hit'&&P.type==='imprint'||name==='break'||name==='slam'))
  foleyBank('stamp',1,.68,worldPan(B?.pos),.86+.1*foleyRand(),'layer',.021);
 return true
}
function connectMaster(){
 const limiter=ac.createDynamicsCompressor();
 limiter.threshold.value=-9;limiter.knee.value=12;limiter.ratio.value=8;
 limiter.attack.value=.0027;limiter.release.value=.18;
 master=ac.createGain();master.gain.value=volume;master.connect(limiter);
 // A compressor alone can overshoot on stacked transients. Leave the signal
 // linear through ±0.61, then round off the peaks below full scale. The input
 // trim lets WaveShaper model the entire ±4 range before it clamps its input.
 const trim=ac.createGain(),ceiling=ac.createWaveShaper();
 trim.gain.value=.25;
 ceiling.curve=Float32Array.from({length:4097},(_,i)=>{
  const x=(i-2048)/512;
  return abs(x)<=.61?x:Math.sign(x)*(.61+.293*Math.tanh((abs(x)-.61)/.293))
 });
 ceiling.oversample='2x';limiter.connect(trim).connect(ceiling).connect(ac.destination)
}
function audioStart(){
 if(ac&&ac.state!=='closed'){
  if((ac.state==='suspended'||ac.state==='interrupted')&&!reel?.paused)ac.resume?.().catch(()=>{});
  return
 }
 if(!window.AudioContext)return;
 try{ac=new AudioContext()}catch{return}
 connectMaster();
 fxBus=ac.createGain();fxBus.gain.value=fxVol;fxBus.connect(master);fxLast={};
 actionBus=ac.createGain();actionBus.connect(fxBus);
 airBus=ac.createGain();airBus.connect(fxBus);
 scoreMix=ac.createGain();scoreMix.gain.value=scoreVol;scoreMix.connect(master);
 voiceMix=ac.createGain();voiceMix.gain.value=voiceVol;voiceMix.connect(master);
 scoreBus=ac.createGain();scoreBus.connect(scoreMix);
 noise=ac.createBuffer(1,ac.sampleRate*3,ac.sampleRate);
 let a=noise.getChannelData(0);for(let i=0;i<a.length;i++)a[i]=foleyRand()*2-1;
 sceneMusic='';loops={};samples={};clipLoads.clear();spoken.clear();lastSong='';ambienceVoice=null;
 activeFx.clear();extraScores.clear();riteClips.clear();ritePlayer=heldOmen=null;failedClips.clear();lastTake={};fieldName='';nextDetail=0;
 airClips.clear();regionalVoice=retiringAir=null;airZone=-1;streetZone=-1;lastTrade=-1;nextBamboo=0;
 uiAudio.focus=uiAudio.action=-10;uiAudio.streak=0;
 vo=null;voiceGain=null;voiceEnd=0;speechTag='';voiceTag++;lastBark=-15;lastSprint=-60;rushSince=-1;
 const ctx=ac;
 $('speech').hidden=true;
 const immediate=new Set(['ink_ui','pro1','pro2','wake','ink_bell','ink_hearth','fx_confirm',...generalTracks,
  ...Object.keys(sounds).filter(k=>k.startsWith('ink_')&&k!=='ink_workday'||k.startsWith('fx_'))]);
 decoded=Promise.all(Array.from(immediate,fetchSound)).then(()=>{if(ctx===ac)music()})
}
function volumeTo(n){
 volume=n;writeValue('ashmoon.vol',n);if(master)master.gain.setTargetAtTime(n,ac.currentTime,.028);
 showSpeech()
}
function voiceOff(){
 if(vo&&voiceGain)fadeSource(vo,voiceGain,ac.currentTime);
 vo=null;voiceGain=null
}
function duckForSpeech(){
 if(!ac||!scoreBus)return;
 const t=ac.currentTime,speaking=vo&&voiceVol>0&&voiceEnd>t;
 for(const [bus,target] of [[scoreBus,.38],[actionBus,.74],[airBus,.48]]){
  const g=bus.gain;g.cancelScheduledValues(t);
  g.setTargetAtTime(speaking?target:1,t,speaking?.062:.25);
  if(speaking)g.setTargetAtTime(1,voiceEnd,.37)
 }
}
function showSpeech(){
 const film=mode==='film'||mode==='conversation';
 const hide=readValue('ashmoon.subtitle')==='off'&&!!ac&&voiceVol>0&&volume>0&&!speechMissing;
 if(film)$('filmCaptions').hidden=hide;
 $('speech').hidden=hide||!speechTag||film||mode==='photo';
 speechMode=mode
}
function stopVoice(){
 voiceTag++;voiceOff();voiceEnd=0;speechTag='';$('speech').hidden=true;
 duckForSpeech()
}
function speak(tag,force=true){
 const data=dialogues.get(tag);if(!data)return false;
 const now=ac?.currentTime??performance.now()/1000;
 if(!force&&(voiceEnd>0&&now<voiceEnd+.18||now-lastBark<9.7))return false;
 if(!force)lastBark=now;
 const ticket=++voiceTag,ctx=ac,len=data[4];
 voiceOff();duckForSpeech();
 voiceEnd=now+max(1.43,len-.28);speechTag=tag;speechMissing=!ac||!sounds[tag];
 setSongCaption(data);showSpeech();
 function say(buffer){
  if(ticket!==voiceTag||ctx!==ac)return;
  if(!buffer){speechMissing=true;showSpeech();return}
  const t=ac.currentTime;
  if(!force&&t-now>.85||t>=voiceEnd)return;
  if(reel?.tag===tag&&t-now>.13){
   // First line of a cold scene may still be decoding when the shot begins.
   reel.t=0;reel.lastAudio=t
  }
  const node=vo=ac.createBufferSource();node.buffer=buffer;
  voiceGain=ac.createGain();voiceGain.gain.value=force?1.04:.93;
  node.connect(voiceGain).connect(voiceMix);node.start(t);
  voiceEnd=t+max(1.43,buffer.duration-.28);
  node.onended=()=>{if(vo===node){vo=null;voiceGain=null}};
  duckForSpeech()
 }
 if(!speechMissing){if(samples[tag])say(samples[tag]);else fetchSound(tag).then(say)}
 return true
}
const fieldTakes={eaves:[3,.167],foam:[3,.174],pier:[2,.218],wings:[2,.176],gust:[2,.243],drips:[3,.203],embers:[3,.248]};
let regionalVoice=null,retiringAir=null,airZone=-1,airAt=0,airFlying=false,nextBamboo=0,groves=null;
let streetZone=-1,streetPhase=0,streetAt=0,lastTrade=-1;
function fieldSound(name,pan=0,strength=1){
 const [count,gain]=fieldTakes[name];
 return foleyBank(name,count,gain*strength,pan,.89+.193*foleyRand(),'field')
}
function warmFieldClip(key,t){
 if(sounds[key]&&!samples[key]&&!clipLoads.has(key)&&(failedClips.get(key)||0)<=t)fetchSound(key)
}
// Match the local movement cycles from citizens.js. An audible contact is
// triggered by crossing its phase, never just by approaching the workbench.
const tradeSounds={
 kitchen:[6.48,[3.58],0,.256],sip:[5.68,[4.04],1,.227],
 letters:[6.38,[.09,1.021,1.952,2.883,3.814],2,.118],
 lights:[5.71,[2.65],2,.115],washing:[TAU/4.773,[PI/9.546],3,.238],
 read:[8.16,[1.97],4,.151],fishing:[3.31,[.823],5,.174],
 pears:[5.78,[2.754],6,.201],weigh:[5.78,[2.754],6,.201]
};
function tradeSound(slot,gain,pos,deep){
 const span=1.04,rate=(deep?.811:1)*(.957+.086*foleyRand());
 playFx('ink_workday',gain*(deep?.414:1),slot*span,(slot+1)*span,rate,'street',.062,worldPan(pos)*.86,0,airBus)
}
function streetSounds(t,deep,slots){
 if(streetZone!==zone){
  streetZone=zone;streetPhase=elapsed;streetAt=t;cutFx('street')
 }
 if(!slots?.length||zone===33&&!quest?.cleared?.includes(33)||t<streetAt)return;
 streetAt=t+.036;
 const previous=streetPhase;streetPhase=elapsed;
 if(!samples.ink_workday){warmFieldClip('ink_workday',t);return}
 if(previous>=elapsed||elapsed-previous>.31||t-lastTrade<.221)return;
 let closest=null,best=10.5;
 for(const actor of slots){
  const voice=tradeSounds[actor.job];if(!voice)continue;
  // At the gate time is stopped until the story releases the brass weight.
  if(actor.job==='weigh'&&(!quest?.cleared?.includes(13)||!quest?.endings?.length||quest.endings.at(-1)==='vigil'))continue;
  const d=rangeXZ(actor.focus,P.pos);if(d>=best)continue;
  const [period,hits]=voice;
  for(const at of hits){
   const p=actor.offset-at;
   if(Math.floor((previous+p)/period)<Math.floor((elapsed+p)/period)){
    best=d;closest=actor;break
   }
  }
 }
 if(!closest)return;
 const [,,slot,gain]=tradeSounds[closest.job];
 tradeSound(slot,gain*(1-smooth((best-1.47)/9.03)),closest.focus,deep);lastTrade=t
}
// Index only the playable groves, once. No pass over the full scenery list
// is needed during camera movement or a flight.
function nearbyGrove(){
 if(!groves){
  groves=lands.map(()=>[]);
  for(const plant of scenery)if(plant.id==='maple'||plant.id==='bamboo'){
   for(let i=0;i<32;i++)if(rangeXZ(plant.p,lands[i])<lands[i][3]+5){
    groves[i].push(plant);break
   }
  }
 }
 let nearest=null,d=22;
 for(const plant of groves[zone]){
  const radius=rangeXZ(plant.p,P.pos);
  if(radius<d){d=radius;nearest=plant}
 }
 return nearest
}
function regionalMix(flying,deep,slots){
 const point=P.pos,height=point[1],dive=waterDepth();
 if(flying){
  const speed=clamp((courier.speed-6)/22),boost=courier.boost?.073:0;
  const lean=clamp((courier.vx||0)*.036+(courier.bank||0)*.68,-.419,.419);
  const level=.157+.423*speed+boost+(courier.gust>0?.074:0);
  return {key:'air_flight',level,pan:lean,rate:.691+.497*speed-.144*dive,
   cutoff:mix(1790+speed*5510,669+speed*534,dive)}
 }
 if(deep||dive>.13){
  const depth=clamp(-height/45);
  return {key:'air_trench',level:(.256+.247*depth)*dive,rate:1.081-.267*depth,
   cutoff:1976-1133*depth,pan:.151*sin(elapsed*.34+zone)}
 }
 const island=lands[zone],edge=1-smooth((rangeXZ(point,island)-island[3]+4)/12);
 if([16,23,24,31].includes(zone)&&edge>.015){
  let source=null,d=21;
  for(const person of slots||[]){
   const p=person.track||person.focus,dist=rangeXZ(point,p);
   if(dist<d){source=p;d=dist}
  }
  const near=1-smooth((d-1.68)/16);
  return {key:'air_market',level:edge*((zone===24?.127:.239)+near*.214),rate:zone===31?.94:1,
   cutoff:1237+near*2591,pan:source?worldPan(source)*.47:0}
 }
 const tree=edge>.02?nearbyGrove():null;
 if(tree){
  const near=1-smooth((rangeXZ(point,tree.p)-1.66)/21),bamboo=tree.id==='bamboo';
  return {key:'air_grove',tree,level:edge*(.139+.254*near+.054*(P.drive||0)),
   pan:worldPan(tree.p)*.575,rate:bamboo?1.038:.874,cutoff:(bamboo?3580:2070)+near*2240}
 }
 if(height>19){
  const altitude=smooth((height-19)/23);
  return {key:'air_ridge',level:.087+.37*altitude,rate:.853+.219*altitude,
   pan:.351*sin(camera.yaw+zone*.57),cutoff:1824+2731*altitude}
 }
 return null
}
function releaseAir(t){
 if(!regionalVoice)return;
 // Even a rapid sequence of warps is bounded to one crossfade.
 if(retiringAir)fadeSource(retiringAir.node,retiringAir.bus,t);
 const voice=retiringAir=regionalVoice;regionalVoice=null;
 voice.bus.gain.setTargetAtTime(0,t,.166);voice.node.stop(t+1.021);
 voice.node.onended=()=>{if(retiringAir===voice)retiringAir=null}
}
function regionalSound(t,walking,flying,deep){
 if(!volume||!fxVol||rain||!walking&&!flying){
  releaseAir(t);airZone=streetZone=-1;nextBamboo=0;
  if(streetAt){cutFx('street');streetAt=0}
  return
 }
 const slots=walking?HarborLife.streets.get(zone):null;
 if(walking)streetSounds(t,deep,slots);
 if(airZone===zone&&airFlying===!!flying&&t<airAt)return;
 airZone=zone;airFlying=!!flying;airAt=t+(flying?.073:.129);
 const mix=regionalMix(flying,deep,slots);
 if(regionalVoice&&regionalVoice.key!==mix?.key)releaseAir(t);
 if(mix?.tree?.id==='bamboo'){
  warmFieldClip('ink_workday',t);
  if(!nextBamboo)nextBamboo=t+1.41+foleyRand()*1.79;
  else if(t>=nextBamboo){
   tradeSound(7,.71*mix.level,mix.tree.p,false);nextBamboo=t+4.61+foleyRand()*5.93
  }
 }else nextBamboo=0;
 if(!mix)return;
 if(!regionalVoice){
  const key=mix.key,b=samples[key];
  if(!b){warmFieldClip(key,t);return}
  const node=ac.createBufferSource(),bus=ac.createGain(),filter=ac.createBiquadFilter();
  const stereo=ac.createStereoPanner?.();
  node.buffer=b;node.loop=true;node.playbackRate.value=mix.rate;
  filter.type='lowpass';filter.Q.value=-2;filter.frequency.value=mix.cutoff;
  node.connect(filter);
  if(stereo){stereo.pan.value=mix.pan;filter.connect(stereo).connect(bus)}else filter.connect(bus);
  bus.gain.value=0;bus.connect(airBus);node.start(t,foleyRand()*b.duration);
  regionalVoice={key,node,bus,filter,stereo,level:0,rate:mix.rate,pan:mix.pan,cutoff:mix.cutoff}
 }
 const v=regionalVoice,speed=flying?.086:.237;
 if(abs(v.level-mix.level)>.009)v.bus.gain.setTargetAtTime(v.level=mix.level,t,speed);
 if(abs(v.rate-mix.rate)>.011)v.node.playbackRate.setTargetAtTime(v.rate=mix.rate,t,speed);
 if(abs(v.pan-mix.pan)>.024)v.stereo?.pan.setTargetAtTime(v.pan=mix.pan,t,speed);
 if(abs(v.cutoff-mix.cutoff)>96)v.filter.frequency.setTargetAtTime(v.cutoff=mix.cutoff,t,speed)
}
function ambience(t,deep){
 const race=mode==='courierRace',film=filmActive(),playing=mode==='play',walking=playing&&roaming();
 const flying=race&&courier&&!courier.done&&courier.ready<=0;
 const env=playing||race||film?(deep?'undersea':wetWeather()?'rainfall':'breeze'):'';
 const rush=walking&&P.windRush>0&&P.drive>.6;
 if(race&&courier?.ready>0&&volume&&fxVol)warmFieldClip('air_flight',t);
 regionalSound(t,walking,flying,deep);
 const background=regionalVoice?.key==='air_market'?.51:regionalVoice?.76:1;
 const force=(flying?.64+.31*clamp((courier.speed-8)/20):rush?.91:walking?.69:film?.44:.31)*background;
 if((ambienceVoice?.name||'')!==env){
  if(ambienceVoice){const {bus,node}=ambienceVoice;bus.gain.setTargetAtTime(0,t,.23);node.stop(t+1.59);ambienceVoice=null}
  if(env&&samples[env]){
   let node=ac.createBufferSource(),bus=ac.createGain();node.buffer=samples[env];node.loop=true;
   node.connect(bus).connect(airBus);bus.gain.value=0;node.start(t,foleyRand()*node.buffer.duration);
   ambienceVoice={bus,node,name:env,force:0}
  }
 }
 if(ambienceVoice&&abs(ambienceVoice.force-force)>.039){
  ambienceVoice.bus.gain.setTargetAtTime(force,t,.37);ambienceVoice.force=force
 }
 if(!rush)rushSince=-1;
 else if(rushSince<0){
  rushSince=t;
  if(t-(fxLast.gust??-10)>3.2){fxLast.gust=t;fieldSound('gust',-.19,.96)}
 }else if(t-rushSince>1.07&&t-lastSprint>49){
  lastSprint=t;speak('sprint',false)
 }
 // Each detail has an acoustic source or a location. Keep the longer beds
 // continuous across islands and recalculate local details after a crossing.
 const field=(walking||flying)?env+zone:'';
 if(field!==fieldName){
  fieldName=field;nextDetail=t+.86+foleyRand()*.79;
  if(!field)cutFx('field')
 }
 if(!field||t<nextDetail||!fxVol||!volume)return;
 let pan=foleyRand()*1.36-.68,kind=lands[zone]?.[6];
 let hearth=!deep&&walking&&(kind==='fire'||kind==='gate')?camp(zone):null;
 const distance=hearth?rangeXZ(P.pos,hearth):100;
 if(distance<6.6){
  fieldSound('embers',worldPan(hearth),1.06-.084*distance);
  nextDetail=t+1.68+foleyRand()*2.61;return
 }
 const local=deep?'foam':env==='rainfall'?'drips':flying?'wings':
  [16,18,19,20,23].includes(zone)?'pier':[1,3,5,8,10,12,22,25,26,31].includes(zone)?'eaves':'gust';
 fieldSound(local,pan,flying?.69:1);
 nextDetail=t+(flying?2.9:local==='drips'?2.1:4.5)+foleyRand()*(flying?2.7:5.1)
}
// Bars per drum part are 4 in all scores, including the 7+7+7+8 passage in
// Undertow. Derive playback speed from the decoded periods to avoid drift
// from codec rounding. A late load enters at the running score's exact phase.
const riteRepeats={pursuit:4,coronation:4,tempest:8,undertow:8};
let ritePlayer=null,heldOmen=null;
function syncRite(song,t){
 const rite=hunt?.rite?.active;
 if(!rite||rite.broken||rite.cleared)heldOmen=null;
 else if(mode!=='play'&&heldOmen!==rite){heldOmen=rite;cutFx('omen')}
 else if(mode==='play'&&heldOmen){
  if(heldOmen===rite&&B.t<rite.beats[0].at-.085)omenSound('omen',B.t);
  heldOmen=null
 }
 const enabled=mode==='play'&&hunt?.eclipse&&P.hp>0&&B.hp>0&&riteRepeats[song];
 const key=enabled?'rite_'+song:'',host=loops[song];
 if(ritePlayer&&(ritePlayer.key!==key||host!==ritePlayer.host)){
  const {node,bus}=ritePlayer;
  bus.gain.setTargetAtTime(0,t,.095);node.stop(t+.69);ritePlayer=null
 }
 if(!key)return;
 if(!ritePlayer){
  if(!samples[key]){
   if(sounds[key]&&!clipLoads.has(key)&&(failedClips.get(key)||0)<=t)
    fetchSound(key).then(b=>{if(b&&lastSong===song)syncRite(song,ac.currentTime)});
   return
  }
  if(!host)return;
  const period=host.source.buffer.duration/riteRepeats[song];
  const node=ac.createBufferSource(),bus=ac.createGain();
  node.buffer=samples[key];node.loop=true;
  node.playbackRate.value=node.buffer.duration/period;
  node.connect(bus).connect(scoreBus);bus.gain.value=0;
  node.start(t,(max(0,t-host.started)%period)*node.playbackRate.value);
  ritePlayer={node,bus,key,host,level:0}
 }
 const strong=B.phase||B.hp<=B.maxhp*.56,active=rite&&!rite.cleared&&!rite.broken;
 const level=(strong?.293:.117)+(active?.259:0);
 if(level!==ritePlayer.level){
  ritePlayer.bus.gain.setTargetAtTime(level,t,active?.083:.27);
  ritePlayer.level=level
 }
}
function music(){
 const t=ac?.currentTime??performance.now()/1000;
 if(speechTag&&t>=voiceEnd){speechTag='';$('speech').hidden=true}
 else if(speechTag&&mode!==speechMode)showSpeech();
 if(!ac)return;
 const south=quest&&zone>=16,deep=zone>=32&&!!(quest||courier||filmActive())||hunt?.i>=7||drill?.i===-1&&practiceBoss>=7;
 if(musicPreview&&mode!=='library'&&mode!=='album')musicPreview='';
 const racing=mode==='courierRace'||mode==='courierPause';
 const calm=mode==='library'||mode==='classroom'||mode==='graduation'||mode==='play'&&drill?.i>=0;
 // The route's own song returns at delivery. Pausing only softens the
 // running flight cue. Free sparring keeps the chosen opponent's score.
 const flight=racing&&sounds.cloudpost&&(failedClips.get('cloudpost')||0)<=t;
 const study=calm&&sounds.quietcourt&&(failedClips.get('quietcourt')||0)<=t;
 let song=musicPreview||(filmActive()?filmScore():flight?'cloudpost':study?'quietcourt':courier?.song||
  (deep?(mode==='play'&&!roaming()?'undertow':'subsea'):mode==='play'&&!roaming()?(stage===2&&B.phase?'coronation':kinOf(B)||B.phase?'tempest':'pursuit'):south?'harbor':'estuary'));
 if((mode==='pause'||mode==='photo'||mode==='settings'||mode==='comfort'||mode==='bindings')&&lastSong)song=lastSong;
 ambience(t,deep||!!(quest||courier)&&waterDepth()>.42);
 const soft=!['menu','play','film','conversation','victory','album','library','classroom','graduation','courierRace'].includes(mode)&&!musicPreview;
 const state=song+(soft?'soft':'');
 lastSong=song;
 if(mode==='courierBrief'&&sounds.cloudpost&&!samples.cloudpost&&!clipLoads.has('cloudpost')&&(failedClips.get('cloudpost')||0)<=t)
  fetchSound('cloudpost');
 if(hunt?.eclipse||ritePlayer||heldOmen)syncRite(song,t);
 if(!samples[song]){
  if(!clipLoads.has(song)&&(failedClips.get(song)||0)<=t){
   fetchSound(song).then(b=>{if(b&&lastSong===song)music()})
  }
  return
 }
 if(sceneMusic===state)return;
 sceneMusic=state;
 if(!loops[song]){
  let node=ac.createBufferSource(),amp=ac.createGain();
  node.buffer=samples[song];node.loop=true;amp.gain.value=0;node.connect(amp).connect(scoreBus);node.start(t);
  loops[song]=amp;amp.source=node;amp.started=t;
  if(hunt?.eclipse)syncRite(song,t)
 }
 for(let [s,b] of Object.entries(loops)){
  b.gain.cancelScheduledValues(t);
  const level={estuary:.58,pursuit:.601,coronation:.613,undertow:.646,subsea:.758,cloudpost:.667,quietcourt:.708}[song]||.711;
  b.gain.setTargetAtTime(s===song?(soft?.18:level):.00001,t,s===song?.38:.31);
  if(s!==song){
   b.source.stop(t+2.2);delete loops[s];
   if(!generalTracks.has(s)&&!extraScores.has(s))delete samples[s]
  }
 }
}
function sfx(name){
 // Barks have their own bus and cooldown, even when the effects bus is muted.
 if(name==='surging'&&mode==='play'&&!roaming())speak('surgeArt',false);
 if(!ac||!volume||!fxVol)return;
 if(uiEffect(name))return;
 let t=ac.currentTime;
 if(name==='wings'||name==='gust'){
  if(t-(fxLast[name]??-10)>.38){fxLast[name]=t;fieldSound(name,.17,1.54)}
  return
 }
 if(recordedSfx(name,t))return;
 function env(v,len,delay=0,attack=.004){
  let g=ac.createGain(),u=t+delay;g.connect(fxBus);
  g.gain.setValueAtTime(.00001,u);g.gain.exponentialRampToValueAtTime(v,u+attack);
  g.gain.exponentialRampToValueAtTime(.00001,u+len);return g
 }
 function blow(f,to,v,len,d=0,attack=.009,q=1){
  let a=ac.createBufferSource(),b=ac.createBiquadFilter();b.type='bandpass';b.Q.value=q;
  b.frequency.setValueAtTime(f,t+d);b.frequency.exponentialRampToValueAtTime(to,t+d+len*.64);
  a.buffer=noise;a.connect(b).connect(env(v,len,d,attack));a.start(t+d,foleyRand()*.54);a.stop(t+d+len+.02)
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
 let j=.95+foleyRand()*.13;
 if(name==='moonReady'){thud(1480,1480,.176,.11);thud(1976,1976,.168,.177,.061);return}
 if(name==='stamp'){thud(208,127,.411,.18);blow(1804,231,.29,.18);return}
 if(name==='weave'){blow(512,3612,.33,.316,0,.077);thud(988,982,.146,.51,.203);return}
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
