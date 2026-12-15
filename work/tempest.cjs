// Offline browser regression tests for real keyboard / pointer / gamepad edges and timed damage.
module.exports=async(p,shot)=>{
 const errors=[];
 p.on('pageerror',e=>errors.push(e.message));
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(120);
 await p.getByText('踏入王国',{exact:true}).click();await p.keyboard.press('Escape');
 await p.evaluate(async()=>{
  await decoded;
  window.ck=(v,n)=>{if(!v)throw Error(n)};
  window.steps=n=>{for(let i=0;i<n;i++)tick(.005)};
  window.renderOnce=()=>{render();updateHud();ck(!gl.getError(),'WebGL')};
  window.stand=(st=100,q=0)=>{
   startGame();spawn(2);opening=0;mode='play';B.wait=88;P.pos=[0,0,1.4];B.pos=[0,0,-1.4];
   B.hp=B.maxhp=5000;P.fire=10;P.st=st;P.q=q;P.yaw=0;pose(P,false);pose(B,false);cameraStep(0,true);renderOnce()
  };
  ck(P.q===0,'energy on spawn');
  ck(samples.fx_hit.duration>0&&samples.fx_cue.duration>0,'audio decode');
  let old=ac.createBufferSource.bind(ac);
  window.sampleLog=[];
  ac.createBufferSource=function(){
   let src=old(),run=src.start.bind(src);
   src.start=function(...args){for(let k of ['fx_hit','fx_cue'])if(src.buffer===samples[k])sampleLog.push(k);return run(...args)};
   return src
  };
  stand(70,33)
 });
 await p.keyboard.press('q');
 await p.evaluate(()=>ck(!rain&&P.q===33&&P.act==='idle'&&notice.includes('一段'),'Q before ready'));
 await p.keyboard.press('e');
 await p.evaluate(()=>ck(P.stance===1&&P.q===33&&P.act==='idle','E changes stance'));
 await p.mouse.click(570,360,{button:'right'});
 await p.evaluate(()=>{steps(3);ck(P.type==='knot','right click is heavy')});
 for(let st of [0,69.99,70,100]){
  await p.evaluate(s=>stand(s,99),st);
  await p.keyboard.press('q');
  console.log('Q',st,await p.evaluate(s=>{
   ck(P.type==='surge','special at '+s+' got '+P.type);
   ck(P.st===s&&qSegments()===1&&abs(P.q-(99-Q_SEGMENT))<1e-8,'cost');
   let hp=B.hp,events=[],rise=0,x=[];
   for(let i=0;i<380;i++){
    tick(.005);rise=Math.max(rise,P.flight||0);
    if(B.hp!==hp){events.push(hp-B.hp);x.push(P.pos[0]);hp=B.hp;renderOnce()}
   }
   ck(events.join()==='37,41,121','hit counts '+events);
   ck(rise>2.9&&x[0]<-2&&x[1]>2&&Math.abs(x[2])<.1,'choreography '+rise+' '+x);
   ck(abs(P.q-(99-Q_SEGMENT))<1e-8,'energy after special '+P.q);
   return [events,rise.toFixed(2),P.q]
  },st))
 }
 await p.evaluate(()=>{
  stand(70,Q_SEGMENT);push('ultimate');steps(186);ck(P.flight>1,'before cancel')
 });
 await p.keyboard.press('Space');
 await p.evaluate(()=>{
  ck(P.act==='guard'&&!P.flight,'air guard');let hp=B.hp;steps(180);ck(hp===B.hp,'ghost slam');
  stand(70,Q_SEGMENT);push('ultimate');steps(81)
 });
 await p.keyboard.press('ShiftLeft');
 await p.evaluate(()=>{
  ck(P.act==='roll'&&P.inv>0,'roll cancel');let hp=B.hp;steps(256);ck(hp===B.hp,'late damage');
  stand(100);attackEnemy('cut');steps(Math.ceil((B.wind-.275)*200));ck(goldCue(),'gold cue expected')
 });
 await p.mouse.click(570,360,{button:'middle'});
 console.log(await p.evaluate(()=>{
  steps(68);ck(stats.parries===1&&P.q===17&&camRig.active,'parry');
  ck(sampleLog.join()==='fx_cue,fx_hit','samples '+sampleLog);
  for(let k=0;k<5;k++){
   steps(204);B.post=0;B.wait=30;P.pos=[0,0,1];B.pos=[0,0,-1];
   attackEnemy('cut');steps(Math.ceil((B.wind-.2)*200));push('guard');steps(65)
  }
  ck(P.q===100,'six parries '+P.q);renderOnce();
  return [stats.parries,P.q,sampleLog.length]
 }));
 await p.keyboard.press('q');
 console.log(await p.evaluate(()=>{
  ck(P.q===0&&rain&&rain.blades.length===64,'Q debit and blades');let hp=B.hp;
  steps(235);renderOnce();ck(P.flight>6&&rain.blades.every(v=>v.pos&&v.k===1),'sword field');
  steps(196);renderOnce();
  let delta=sub(P.pos,B.pos),away=dot(delta,forwardAt(P.yaw)),front=dot(sub(camera.p,P.pos),forwardAt(P.yaw));
  ck(away>3&&front>2&&hp===B.hp,'pass-through');
  steps(31);ck(B.hp===hp,'early damage');steps(3);renderOnce();ck(hp-B.hp===396,'damage on drop');
  steps(250);renderOnce();ck(!rain&&!document.body.classList.contains('cinema')&&hp-B.hp===396&&P.q===0,'single hit exit');
  return {away,front,damage:hp-B.hp,remaining:P.q}
 }));
 await p.evaluate(()=>{
  openKing();zone=2;duel=false;P.pos=localPt(centre(2),0,0,0,-3.8);prepareFoe();tour(0);P.q=100;
  ck(duel&&enemies().length===3,'three soldiers');for(let a of enemies())a.hp=a.maxhp=700;
  window.locked=B
 });
 await p.keyboard.press('b');
 console.log(await p.evaluate(()=>{
  ck(B!==locked,'B target lock');push('ultimate');steps(472);renderOnce();
  ck(roster.every(a=>a.hp===304),'damage in group '+roster.map(a=>a.hp));steps(240);
  ck(roster.every(a=>a.hp===304),'repeat damage');
  let edge=0;
  for(let i of [0,1,2,3,4])for(let sign of [-1,1]){
   openKing();let site=watches[i],r=site.road;P.pos=site.spot.slice();detectPatrol();
   P.pos=bridgePoint(r,(r.lo+r.hi)*.5,0);B.pos=bridgePoint(r,sign>0?r.hi-.41:r.lo+.41,0);
   roster[1].pos=bridgePoint(r,sign>0?r.hi-2.1:r.lo+2.1,1.9);
   P.q=100;push('ultimate');steps(435);renderOnce();
   ck(dot(sub(P.pos,rain.mark),forwardAt(P.yaw))>2.7,'edge crossing '+i);
   steps(534);ck(!bridge&&!duel&&quest.patrols.includes(i),'clear bridge '+i);edge++
  }
  return {bridgeEdges:edge}
 }));
 if(errors.length)throw Error(errors.join())
}
