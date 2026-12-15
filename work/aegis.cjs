// Boundary presses with a genuine mouse/key sequence, then deterministic physics on both difficulties.
module.exports=async(page)=>{
 await page.evaluate(()=>{window.requestAnimationFrame=()=>1});await page.waitForTimeout(90);
 await page.evaluate(()=>{
  window.expectA=(x,msg)=>{if(!x)throw Error(msg)};
  window.duelTest=(normal=true,name='prison')=>{
   startHunt(2);standard=normal;P.pos=[0,0,1.15];B.pos=[0,0,-1.18];opening=0;B.wait=40;
   P.st=100;P.hp=100;cameraStep(0,true);pose(P,false);pose(B,false);
   attackEnemy(name);keys={};mouseCut=false;uiMode()
  };
  window.advanceA=(n,dt=.005)=>{for(let j=0;j<n;j++)tick(dt)};
  duelTest();B.t=B.wind-.16
 });
 await page.mouse.move(851,412);await page.mouse.down({button:'left'});
 await page.evaluate(()=>{advanceA(17);expectA(ordinaryAttack(),'held input');P.st=0});
 await page.keyboard.down('Space');
 await page.evaluate(()=>{
  expectA(guardLive()&&!queue&&!chainHeld&&P.trail.length===0,'immediate keyboard priority');
  let pose1=P.tip.slice();tick(.005);
  expectA(!P.mixSource&&hypot(...sub(P.tip,pose1))<.02,'swing resurfaced');
  advanceA(29);expectA(P.act==='guard'&&stats.parries===1,'actual parry')
 });
 await page.keyboard.up('Space');await page.mouse.up();
// Keep the primary button physically down in the browser, cancel each combo step with Space.
 for(let step=0;step<5;step++)for(let portion of [.15,.85,1.01,1.27]){
  await page.evaluate(()=>{duelTest(true,'cut');act(B,'idle');B.wait=26;B.hp=B.maxhp=1e4;B.post=0});
  await page.mouse.down({button:'left'});
  await page.evaluate(([idx,fraction])=>{
   for(let j=0;j<675&&(P.type!==dance[idx]||P.t<Math.min(P.wind*fraction,P.wind+.06));j++)tick(.005);
   expectA(P.act==='strike'&&P.type===dance[idx],'failed to reach '+dance[idx]);
   P.st=0;P.comboBefore=B.hp;B.pos=[P.pos[0],0,P.pos[2]-2.28];
   attackEnemy('cut');B.t=B.wind-.088
  },[step,portion]);
  await page.keyboard.down('Space');
  await page.evaluate(()=>{
   expectA(P.act==='guard'&&P.t===0&&!freeze&&!queue&&!P.mixSource,'input dropped');
   advanceA(61);
   expectA(P.comboBefore===B.hp&&stats.parries===1&&P.hp===100,'counter during combo '+[P.comboBefore,B.hp,stats.parries,P.hp,P.act,B.act,B.type,B.post,P.q,P.t,P.inv])
  });
  await page.keyboard.up('Space');await page.mouse.up()
 }
 console.log('Verified 5 held chains x 4 interruption times in browser');
 const r=await page.evaluate(()=>{
  let ok=expectA,count=0,late=0,seconds=0,cameras=0;
  for(let normal of [true,false])for(let rate of [100,120,144,240]){
   let dt=1/rate;
   for(let name of dance)for(let stage of [0,.31,.98,1.16,1.74]){
    duelTest(normal);startArt(name);
    P.t=min(P.dur-.01,stage*P.wind);P.done=P.t>=P.wind;P.st=0;P.trail=[{t:0}];animateActor(P,false);
    B.t=B.wind-parryWindow();ok(goldCue(),'extended cue');
    push('guard');ok(covered()&&!queue&&!P.trail.length&&!P.mixSource,'interruption '+name);
    let hp=B.hp;advanceA(Math.ceil((parryWindow()+.02)*rate),dt);
    ok(stats.parries===1&&B.hp===hp&&P.hp===100,'boundary '+name);count++
   }
   for(let delay of [.012,.037,.057,.089]){
    duelTest(normal);startArt('reed');B.t=B.wind-dt*.98;tick(dt);advanceA(Math.floor(rate*delay),dt);
    push('guard');advanceA(3,dt);
    if(delay<.065){ok(P.hp===100&&stats.parries===1&&P.q===17,'late '+rate+' '+delay);late++}
    else ok(P.hp<100&&stats.parries===0,'late guard must expire')
   }
   duelTest(normal,'back');B.t=B.wind-dt*.89;push('guard');tick(dt);
   let baseTime=elapsed,garment=P.mantle.p.slice(),origin=camera.p.slice(),fov=camera.fov;
   let ticks=0;
   while(freeze>0&&ticks<120){tick(dt);ticks++}
   seconds=ticks*dt;
   ok(seconds>.147&&seconds<.16&&elapsed===baseTime,'freeze length');
   ok(garment.every((x,i)=>P.mantle.p[i]===x),'cape advanced in hitstop');
   ok(camera.roll<-.07&&camera.fov<fov-.105&&hypot(...sub(origin,camera.p))>1.12,'impact framing');
   advanceA(Math.ceil(.66*rate),dt);ok(!camRig.active&&camera.roll===0,'release to combat');
   duelTest(normal,'cut');B.t=B.wind-.012;keys.Space=true;push('guard');P.t=P.guardTime+.01;
   advanceA(Math.ceil(.099*rate),dt);
   ok(stats.parries===0&&P.hp===100-Math.round(B.damage*.3*(normal?1.26:.567)),'block chip');
   ok(camRig.active&&camRig.tier==='block'&&freeze>0,'block freeze');
   advanceA(Math.ceil(.08*rate),dt);ok(P.act==='guard'&&camRig.curZoom>.29,'block camera');
   cameras+=2;
   duelTest(normal,'slam');B.t=B.wind-.01;push('guard');advanceA(4,dt);
   ok(!P.contact&&P.hp<100&&!stats.parries,'unblockable')
  }
  return {count,late,seconds,cameras}
 });
 console.log(r)
}
