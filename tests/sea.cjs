module.exports=async p=>{
 console.log(await p.evaluate(()=>{
  function ok(v,msg){if(!v)throw Error(msg+' '+JSON.stringify([mode,zone,P.pos,P.hp,B?.label,B?.pos,B?.hp]))}
  function wait(n){for(let i=0;i<n;i++)tick(.01)}
  openKing();
  let results=[],g=0;
  function fight(){
   let n=0;
   while((mode==='play')&&!closing&&n++<15000){
    const f=warningFoe(),d=dist();
    if(rain){tick(.01);continue}
    const hazard=sigils.some(s=>s.life<.115&&rangeXZ(P.pos,s.p)<s.r+.06);
    if(P.q>=100&&B.act!=='change'&&(B.hp>170||enemies().length>1))push('ultimate');
    else if((hazard||f.unblock&&f.t<f.wind&&f.wind-f.t<.14)&&P.inv<.01)push('roll');
    else if(goldCue(f)&&!covered(f)&&P.type!=='surge')push('guard');
    else if(P.act==='idle'&&!queue&&P.pots&&P.hp<65)push('heal');
    else if(P.act==='idle'&&!queue&&d<4.5&&qSegments()>0&&qSegments()<3&&meterTarget())push('ultimate');
    else if(P.act==='idle'&&!queue&&d<2.55&&P.fire>=100)push('dawn');
    else if(!queue&&d<2.59&&P.st>=12&&(!f.unblock||f.t>=f.wind)&&(P.act==='idle'||P.act==='strike'&&P.done))push('light');
    keys={KeyW:d>2.15};tick(.01);
    if(n%120===1)for(const a of actorList)for(const [k,m] of Object.entries(a.mats))ok(m.every(Number.isFinite),'nonfinite '+a.skin+k);
   }
   keys={};
   results.push([zone,B.skin,n,P.hp,P.pots,stats.parries]);
   ok(n<15000&&P.hp>0&&B.hp===0,'fight');wait(470)
  }
  function go(j){
   let goal=centre(j);let n=0;
   while(rangeXZ(P.pos,goal)>.18&&n++<2400){
    if(duel){fight();continue}
    freeYaw=face(P,{pos:goal});keys={KeyW:true};tick(.01)
   }
   keys={};if(duel)fight();
   ok(zone===j&&n<2400,'walk '+j);
   if(lands[j][6]==='fire'){
    interact();ok(mode==='camp','camp');
    if(quest.souls>=price())levelUp(g++%2?'level':'power');resumeTour()
   }
   if(lands[j][6]==='cache'){
    P.pos=loot(j);interact();ok(quest.taken.includes(j),'treasure');P.pos=centre(j)
   }
  }
  for(const j of [0,16,17,18,19,20,21,22,23,29,28,27,25,26,25,24,16,23,30,31])go(j);
  ok(quest.seen.length===17&&quest.cleared.length===11&&quest.fires.includes(31),'completion');
  toMenu();openKing(true);ok(zone===31&&bonus.includes('paper')&&bonus.includes('alloy'),'save');
  for(let mode of [false,true]){
   standard=mode;
   for(let i=4;i<7;i++){
    startHunt(i);
    for(let name of new Set([...kinOf(B).order,...kinOf(B).late])){
     B.hp=B.maxhp;P.hp=P.maxhp;B.pos=[0,0,-1];P.pos=[0,0,1.4];sigils=[];P.inv=3;
     B.phase=1;opening=0;attackEnemy(name);
     for(let j=0;j<195;j++){
      tick(.008);ok(B.heart.every(Number.isFinite)&&B.tip.every(Number.isFinite),name);
     }
    }
    retryHunt();fight();ok(hunt.won,'new boss '+[closing,rain?.t,slow,hunt.won])
   }
  }
  return results
 }))
}
