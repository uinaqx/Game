// Deterministic input policy for the shipping simulation. No writes to actor resources or AI.
module.exports=async p=>p.evaluate(()=>{
 window.pilot=function({limit=25000}={}){
  let n=0,first=B.skin;
  while(mode==='play'&&!closing&&n++<limit){
   const f=warningFoe(),d=dist();
   if(rain){tick(.01);continue}
   const hazard=sigils.some(s=>s.life<.135&&rangeXZ(P.pos,s.p)<s.r+.06);
   if(P.q>=100&&B.act!=='change'&&(B.hp>170||enemies().length>1))push('ultimate');
   else if((hazard||f.unblock&&f.t<f.wind&&f.wind-f.t<.14)&&P.inv<.01)push('roll');
   else if(goldCue(f)&&!covered(f)&&P.type!=='surge')push('guard');
   else if(P.act==='idle'&&!queue&&P.pots&&P.hp<64)push('heal');
   else if(P.act==='idle'&&!queue&&d<4.5&&qSegments()>0&&qSegments()<3&&meterTarget())push('ultimate');
   else if(P.act==='idle'&&!queue&&d<2.55&&P.fire>=100)push('dawn');
   else if(!queue&&d<2.59&&P.st>=12&&(!f.unblock||f.t>=f.wind)&&(P.act==='idle'||P.act==='strike'&&P.done))push('light');
   keys={KeyW:d>2.15};tick(.01);
   if(n%73===0)for(const a of actorList)if(![...a.heart,...a.pos,...a.tip,...Object.values(a.mats).flatMap(x=>Array.from(x))].every(Number.isFinite))throw Error('transform '+a.skin+' '+a.act)
  }
  keys={};
  const row=[first,n,P.hp,B.hp,P.pots,stats.parries,B.phase];
  if(n>=limit)throw Error('no resolution '+row);
  for(let i=0;i<471;i++)tick(.01);
  return row
 }
})
