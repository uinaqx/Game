// Play the full ten-fight circuit on both settings through movement and button
// presses. No direct changes to combat resources, positions, enemies or clocks.
module.exports=async(p,shot)=>{
 await p.evaluate(()=>{
  toMenu();page('hunts');eclipseSelect(true);
  window.eclipsePilot={
   previous:standard,
   saved:[saveKey,kingKey,seaKey,'ashmoon.std',...huntBook.flatMap((_,i)=>[0,1].map(k=>'ashmoon.hunts.'+k+'.'+i))].map(k=>[k,readValue(k)]),
   ok(v,n){if(!v)throw Error(n+' '+JSON.stringify([mode,hunt?.tier,hunt?.i,P?.hp,B?.hp,P?.act,B?.act,hunt?.rite?.wounds,clock]))},
   fight(){
    let frames=0,normal=0,peak=0;
    while(mode==='play'&&!closing&&frames++<17000){
     if(rain){tick(.01);continue}
     const d=dist(),r=hunt.rite.active,beat=eclipseNextBeat(r),near=beat?.at-B.t<.114;
     const warning=near&&eclipseDanger(beat);
     const hazard=sigils.some(s=>s.life<.126&&rangeXZ(P.pos,s.p)<s.r+.078);
     const blow=B.act==='strike'&&B.unblock&&!B.done&&B.wind-B.t<.132;
     keys={KeyW:d>2.15&&!near};
     if(P.q>=100&&B.act!=='change'&&B.hp>143)push('ultimate');
     else if((hazard||warning||blow)&&P.inv<.01){
      keys=d>4?{KeyW:true}:{KeyD:true};push('roll')
     }else if(goldCue()&&!covered()&&P.type!=='surge')push('guard');
     else if(r?.switchTo!==undefined&&P.stance!==r.switchTo&&P.act==='idle')changeStance();
     else if(P.act==='idle'&&!queue&&P.pots&&P.hp<62)push('heal');
     else if(P.act==='idle'&&!queue&&d<4.47&&qSegments()>0&&qSegments()<3&&meterTarget())push('ultimate');
     else if(P.act==='idle'&&!queue&&d<2.58&&P.fire>=100)push('dawn');
     else if(!queue&&d<2.59&&P.st>=12&&(B.act!=='strike'||!B.unblock||B.done)&&(P.act==='idle'||P.act==='strike'&&P.done))push('light');
     tick(.01);
     if(B.act==='strike')normal++;
     peak=Math.max(peak,hunt.rite.casts);
     if(frames%73===0)this.ok(actorList.every(a=>[...a.heart,...a.tip,...a.pos].every(Number.isFinite)),'finite')
    }
    keys={};
    this.ok(!!closing&&frames<17000,'no outcome');
    while(mode==='play'&&frames++<18000)tick(.01);
    this.ok(mode==='report'&&hunt.won&&peak>0,'defeat');
    const r=hunt.result,x=hunt.rite;
    this.ok(r.rank===1+Number(!x.wounds)+Number(P.pots===3),'rating');
    const best=eclipseRecord(hunt.i,hunt.tier);
    this.ok(best.time<=r.time&&best.rank>=r.rank,'best record');
    return {i:hunt.i,seconds:+r.time.toFixed(2),hp:P.hp,normal,casts:peak,wounds:x.wounds,parries:stats.parries,rank:r.rank}
   }
  }
 });
 for(const tier of [true,false]){
  await p.evaluate(tier=>{
   if(eclipseTier!==tier)eclipseChooseDifficulty();
   startEclipse(0,[]);
  },tier);
  let total=0,stars=0;
  for(let index=0;index<10;index++){
   const result=await p.evaluate(i=>{
    const x=eclipsePilot;
    if(i){
     if(i===4){
      huntReturn();const route=eclipseRoute();x.ok(route.length===4&&eclipsePane,'checkpoint');
      startEclipse(route.length,route)
     }else eclipseNext()
    }
    x.ok(mode==='play'&&hunt.i===i&&hunt.route.length===i,'advance');
    const row=x.fight();
    x.ok(eclipseRoute().length===(i===9?0:i+1),'route persistence');
    x.ok(x.saved.every(([k,v])=>readValue(k)===v),'no write to ordinary records');
    return row
   },index);
   console.log(tier?'hard':'traveler',result);total+=result.seconds;stars+=result.rank
  }
  await p.evaluate(({total,stars,tier})=>{
   const x=eclipsePilot;
   x.ok(honors.has('eclipseFirst')&&honors.has('eclipseAll'),'awards');
   x.ok(Math.abs(hunt.result.total-total)<.08&&hunt.result.stars===stars,'summary');
   x.ok(eclipseRecord('circuit',tier).rank>=stars,'circuit record');
   if(tier)x.ok(!eclipseRecord('circuit',false),'other difficulty unchanged')
  },{total,stars,tier});
  await shot('eclipse-complete-'+Number(tier));
  await p.evaluate(()=>{huntReturn();eclipsePilot.ok(standard===eclipsePilot.previous&&eclipsePane,'difficulty restore')})
 }
 await p.evaluate(()=>{navBack();navBack();eclipsePilot.ok(mode==='menu','menu exit')})
}
