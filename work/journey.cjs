module.exports=async(p,shot)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(110);
 console.log(await p.evaluate(()=>{
 const ok=(v,n)=>{if(!v)throw Error(n+' / '+mode+' / '+zone+' '+P.pos+' / '+B.act+' '+P.act+' / '+B.hp)};
 const step=n=>{for(let i=0;i<n;i++)tick(.01)};
 openKing();
 // Validate every road in both directions including the three locked routes.
 let traversals=0;
 for(let state of [[],[4],[4,8]]){
  quest.cleared=state;
  for(let {i,j,L} of roads){
   for(let forward of [true,false]){
    zone=forward?i:j;let dest=forward?j:i;
    if(!forward&&isLocked(i,j))continue;
    P.pos=centre(zone);
    let a=face(P,{pos:centre(dest)}),was=P.pos[1];
    for(let k=0;k<Math.ceil(L*10);k++){
      worldStep(P,a,.1);ok(Math.abs(P.pos[1]-was)<.12,'step on '+i+' '+j);was=P.pos[1]
    }
    ok(isLocked(i,j)?zone===i:zone===dest&&rangeXZ(P.pos,centre(dest))<.21,'road '+i+'-'+j);
    traversals++
   }
  }
 }
 openKing();
 // Travel a complete game by walking each road, spending, collecting and engaging all enemy types.
 let total=0;
 function walk(j){
  let goal=centre(j);let n=0;
  while(rangeXZ(P.pos,goal)>.19&&!duel&&n++<1800){
   freeYaw=face(P,{pos:goal});keys={KeyW:true};tick(.01)
  }
  keys={};ok((bridge||zone===j)&&n<1800,'walk '+j);
  if(duel){
    let encounter=0,patrol=bridge?.n;
    while(!closing&&encounter++<20000){
     let foe=warningFoe();
     if(rain){tick(.01);continue}
     if(P.q===100&&B.act!=='change'&&(B.hp>170||enemies().length>1))push('ultimate');
     else if(goldCue(foe)&&!covered(foe)&&P.type!=='surge')push('guard');
     else if((foe.unblock&&foe.t<foe.wind&&foe.wind-foe.t<.095||sigils.some(g=>g.life<.065&&rangeXZ(g.p,P.pos)<g.r+.14))&&P.inv<.01)push('roll');
     else if(P.act==='idle'&&!queue&&P.hp<66&&P.pots>0)push('heal');
     else if(P.act==='idle'&&!queue&&dist()<4.5&&qSegments()>0&&qSegments()<3&&meterTarget())push('ultimate');
     else if(P.act==='idle'&&!queue&&dist()<2.55&&P.fire>=100)push('dawn');
     else if(!queue&&dist()<2.45&&P.st>=12&&(!B.unblock||B.t>=B.wind)&&(P.act==='idle'||P.act==='strike'&&P.done))push('light');
     keys={KeyW:dist()>2.16};tick(.01)
    }
    keys={};ok(P.hp&&B.hp===0,'survive '+j+' hp'+P.hp+' after '+encounter);
    step(405);ok(patrol!==undefined?quest.patrols.includes(patrol):held(j),'complete '+j);total++;
    if(mode==='victory')return;
    walk(j);return
  }
  if(['relic','flask'].includes(lands[j][6])&&!quest.taken.includes(j)){
   freeYaw=face(P,{pos:loot(j)});keys={KeyW:true};step(33);keys={};interact();ok(quest.taken.includes(j),'treasure '+j);walk(j)
  }
  if(quest.fires.includes(j)){
   interact();ok(mode==='camp','camp');if(quest.souls>=price())levelUp('power');
   survey();ok(mode==='atlas','map');survey();resumeTour()
  }
 }
 walk(0);walk(1);walk(10);walk(1);walk(2);walk(3);walk(5);walk(3);walk(4);walk(14);walk(4);walk(3);walk(10);walk(7);walk(6);walk(7);walk(9);walk(7);walk(8);walk(15);walk(8);walk(7);walk(10);walk(11);walk(12);walk(13);
 ok(mode==='victory'&&total===15&&quest.patrols.length===5&&quest.seen.length===16,'ending');
 let result=[stats,total,quest.patrols,quest.seen,quest.cleared,quest.taken,bonus,clock];
 resumeTour();toMenu();openKing(true);ok(quest.cleared.length===10&&quest.patrols.length===5&&zone===12,'resume');
 survey();warp(3);ok(mode==='play'&&zone===3,'warp');
 quest.souls=200;P.inv=0;takeDamage(570);step(300);ok(mode==='death'&&quest.loss.n===200,'death');retry();step(2);ok(quest.souls===200&&!quest.loss,'reclaim');
 return result
 }));
}
