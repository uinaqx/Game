// A walk from the bamboo and maples to the summit, the working stalls and
// the flooded archive, followed by a banked flight. Uses actual scene points
// and gesture phases. No rendering or timeouts are needed between sound events.
module.exports=async page=>{
 const {report,pcm}=await page.evaluate(async preview=>{
  const rate=24000,ctx=new OfflineAudioContext(2,rate*47,rate),native=window.AudioContext;
  const before={mode,P,quest,zone,courier,duel,elapsed,camera,weatherEnabled,volume,fxVol,scoreVol,rain};
  const contacts=[],starts=[],report={};
  let now=0;
  const check=(ok,msg)=>{if(!ok)throw Error(msg+' '+JSON.stringify({zone,now,elapsed,air:regionalVoice?.key,contacts}))};
  function source(){
   const node=ctx.createBufferSource(),start=node.start.bind(node);
   node.start=(at,from=0,...args)=>{
    if(node.buffer===samples.ink_workday)contacts.push([+at.toFixed(2),zone,Math.round(from/1.04)]);
    const key=Object.keys(samples).find(k=>k.startsWith('air_')&&samples[k]===node.buffer);
    if(key)starts.push(key);
    start(at,from,...args)
   };
   return node
  }
  window.AudioContext=class{constructor(){return new Proxy(ctx,{get(o,k){
   if(k==='state')return 'running';
   if(k==='currentTime')return now;
   if(k==='createBufferSource')return source;
   const v=o[k];return typeof v==='function'?v.bind(o):v
  }})}};
  if(ac)await ac.close();
  ac=null;volume=fxVol=1;scoreVol=0;audioStart();await decoded;
  check(!airClips.size&&!samples.ink_workday,'region sounds decoded on menu');
  const warm=async key=>{
   const b=await fetchSound(key);check(!!b,'missing '+key);
   if(key.startsWith('air_')){
    const c=b.getChannelData(0);check(abs(c[0]-c.at(-1))<.011,'audible boundary '+key)
   }
  };
  const hear=()=>ambience(now,waterDepth()>.42);
  const run=duration=>{
   const n=Math.ceil(duration*60);
   for(let j=0;j<n;j++){now+=duration/n;elapsed+=duration/n;hear()}
  };
  const place=(i,pos)=>{zone=i;P.pos=pos||centre(i);P.pos[1]=lands[i][1]};
  const region=async name=>{
   await warm('air_'+name);run(.172);
   check(regionalVoice?.key==='air_'+name,'wrong region '+name)
  };
  const record=(key,v=regionalVoice)=>{
   report[key]=[+v.level.toFixed(3),+v.rate.toFixed(3),+v.pan.toFixed(3),Math.round(v.cutoff)]
  };
  mode='play';P=actor('hero',centre(0),0,1,100,sunGold);
  quest={cleared:[33],endings:[]};duel=false;rain=null;weatherEnabled=true;
  elapsed=0;camera={...camera,yaw:0};
  const plant=(i,id)=>scenery.find(s=>s.id===id&&rangeXZ(s.p,lands[i])<lands[i][3]+2);
  await warm('ink_workday');
  place(25,plus(plant(25,'bamboo').p,[1.72,0,.3]));await region('grove');
  record('bamboo');const oldPan=regionalVoice.pan;run(1.7);camera.yaw=PI;run(.221);
  check(oldPan*regionalVoice.pan<0,'grove did not follow camera');
  run(2.69);check(contacts.some(e=>e[2]===7),'bamboo knock');
  place(7,plus(plant(7,'maple').p,[1.45,0,.25]));run(2.36);record('maple');
  check(regionalVoice.key==='air_grove'&&regionalVoice.rate<1,'maple timbre');
  camera.yaw=0;place(13);P.pos[1]=23;await region('ridge');record('pass');run(1.09);
  const prior=regionalVoice.level;P.pos[1]=42;run(3.72);record('summit');
  check(regionalVoice.level>prior*1.8,'height response');
  place(16);await region('market');run(.78);record('market');
  async function contact(i,job,slot,audible=true,far=false){
   const actor=HarborLife.streets.get(i).find(a=>a.job===job);
   const [period,phases]=tradeSounds[job];
   place(i,plus(actor.focus,[far?21:1.68,0,.06]));
   elapsed=period*5+phases[0]-actor.offset-.151;
   const prior=contacts.length;run(.491);
   check(contacts.slice(prior).some(e=>e[2]===slot)===audible,'contact '+job);
   run(.773)
  }
  await contact(16,'kitchen',0);record('atStove');
  check(regionalVoice.level>report.market[0],'market proximity');
  await contact(16,'sip',1);await contact(16,'pears',6);
  await contact(16,'kitchen',0,false,true);
  await contact(23,'letters',2);await contact(23,'read',4);
  await contact(23,'fishing',5);await contact(23,'washing',3);
  await contact(10,'weigh',6,false);
  quest.cleared.push(13);quest.endings.push('dawn');await contact(10,'weigh',6);
  check(new Set(contacts.map(e=>e[2])).size===8,'workday bank');
  place(32);await region('trench');run(2.53);record('shallows');
  place(47);run(3.66);record('trench');
  check(report.trench[1]<report.shallows[1]&&report.trench[3]<report.shallows[3],'depth response');
  mode='courierRace';quest=null;courier={speed:8,bank:-.19,vx:-5,ready:0,done:false};
  place(1);await region('flight');run(1.62);record('glide');const feather=regionalVoice.node;
  Object.assign(courier,{speed:26,vx:5,boost:true,gust:1.6,bank:.2});run(2.32);record('boost');
  check(regionalVoice.node===feather&&report.boost[0]>report.glide[0]*2&&
   report.boost[1]>report.glide[1]&&report.boost[2]*report.glide[2]<0,'rush and bank');
  place(36);run(2.68);record('diveFlight');
  check(regionalVoice.node===feather&&report.diveFlight[3]<report.boost[3]*.36,'underwater flight');
  mode='courierPause';run(.43);check(!regionalVoice,'flight pause');
  courier=null;mode='play';quest={};duel=true;run(.19);
  check(!regionalVoice,'extra sound in combat');
  for(const state of ['film','conversation','library','classroom']){
   mode=state;run(.28);check(!regionalVoice,'regional bleed '+state)
  }
  check(starts.length<=7&&airClips.size<=2&&Object.keys(samples).filter(k=>k.startsWith('air_')).length<=2,'unbounded layers');
  check(now<45,'timeline exceeds context');
  const result=await ctx.startRendering(),channels=[result.getChannelData(0),result.getChannelData(1)];
  let peak=0,energy=0,silence=0;
  for(const channel of channels)for(let i=0;i<channel.length;i++){
   const v=channel[i];peak=max(peak,abs(v));energy+=v*v;
   if(i>45*rate)silence=max(silence,abs(v))
  }
  const rms=sqrt(energy/(2*result.length));
  check(silence<.0001&&peak<.739&&rms>.009&&rms<.099,'ambient mix '+[peak,rms,silence]);
  report.played=starts;report.contacts=contacts.length;report.peak=+peak.toFixed(3);report.rms=+rms.toFixed(4);
  let pcm='';
  if(preview){
   const data=new Int16Array(result.length*2);
   for(let i=0;i<result.length;i++)for(let j=0;j<2;j++)data[i*2+j]=channels[j][i]*32767;
   const bytes=new Uint8Array(data.buffer);
   for(let i=0;i<bytes.length;i+=24576)pcm+=btoa(String.fromCharCode(...bytes.subarray(i,i+24576)))
  }
  ({mode,P,quest,zone,courier,duel,elapsed,camera,weatherEnabled,volume,fxVol,scoreVol,rain}=before);
  window.AudioContext=native;ac=null;master=fxBus=voiceMix=scoreMix=null;
  return {report,pcm}
 },!!process.env.AIR_PREVIEW);
 if(pcm)require('node:fs').writeFileSync(process.env.AIR_PREVIEW,Buffer.from(pcm,'base64'));
 console.log('Regional sound, gain/rate/pan/cutoff',report)
};
