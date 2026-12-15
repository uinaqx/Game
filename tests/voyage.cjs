module.exports=async(p,shot)=>{
 await p.evaluate(()=>{openKing();quest.souls=234;remember();toMenu();page('voyage');render()});
 await shot('voyage');
 console.log(await p.evaluate(()=>{
  let checks=[];
  const ok=(v,s)=>{if(!v)throw Error(s+' mode='+mode+' i='+drill?.i+' '+P?.act+' '+P?.type);checks.push(s)};
  const sim=t=>{for(let j=0;j<Math.round(t*125);j++)tick(.008)};
  const original=readValue(kingKey);
  beginSea(1);
  const route=JSON.stringify(passage());seaExit();resumeSea();
  ok(JSON.stringify(passage())===route,'replay daily');
  for(let i=0;i<9;i++){
   takePassage(i%3===2?0:i%2);sim(.25);ok(mode==='play'&&quest===null&&actorList.length>=2,'start '+i);
   if(i===1){pauseToggle();seaExit();resumeSea();ok(expedition.turn===i,'save');takePassage(0)}
   for(let a of enemies()){a.hp=0;defeat(a)}sim(4.82);
   if(i<8){
    ok(mode==='offering','draft '+i);
    const opts=JSON.stringify(offerings());seaExit();resumeSea();
    ok(mode==='offering'&&JSON.stringify(offerings())===opts,'stable rewards');
    takeWard(i%3);
   }
  }
  ok(mode==='expResults'&&expedition.result==='won'&&highScore(1)>0&&currentRun()===null,'finish daily');
  seaExit();beginSea(2);takePassage(0);P.hp=0;vanish(P);sim(4.8);ok(expedition.result==='lost','death');seaExit();
  ok(original===readValue(kingKey)&&!readValue(saveKey),'isolation');toMenu();page('classroom');render();return checks.length
 }));
 await shot('academy');
 console.log(await p.evaluate(()=>{
  function ok(v,s){if(!v)throw Error(s+' '+JSON.stringify([mode,P.act,P.type,P.stance,P.q,B.act,B.type,B.ink,drill,stats]))}
  function sim(t,fn){for(let j=0;j<Math.round(t*125);j++){if(fn)fn();tick(.008)}}
  for(let i=0;i<6;i++){
   startStudy(i);
   if(!i){keys.KeyJ=true;push('light');sim(5)}
   if(i===1||i===3)sim(14,()=>{if(goldCue()&&!covered())push('guard');if(B.act==='stun'&&P.act==='idle')push('light')});
   if(i===2)sim(7,()=>{if(B.act==='strike'&&B.wind-B.t<.125&&!B.done&&P.act==='idle')push('roll')});
   if(i===4){changeStance();push('tide');sim(1);push('heavy');sim(3)}
   if(i===5){push('ultimate');sim(6)}
   ok(mode==='graduation','lesson '+i)
  }
  ok(studyDone()===63,'certified');
  for(let i=0;i<7;i++){
   practiceBoss=i;drillPhase=i>=2;
   for(let j=0;j<3;j++){
    drillScript=j;startStudy(-1);sim(5);ok(P.hp>0&&B.hp>0&&mode==='play','spar')
   }
  }
  leaveStudy();return [studyDone(),mode,!!cachedKing]
 }))
}
