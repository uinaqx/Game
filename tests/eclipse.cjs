// Check every rite through the normal combat loop. Test the gamepad menu,
// pause clock, geometric telegraphs, damage and the four alternate counters.
module.exports=async(p,shot)=>{
 await p.evaluate(()=>{
  toMenu();page('hunts');
  if($('tides').querySelectorAll('button').length!==10)throw Error('ordinary shelf changed');
  window.eclipseTest={
   ok(test,label){if(!test)throw Error(label+' '+JSON.stringify([mode,hunt?.i,B?.act,P?.act,P?.hp,hunt?.rite?.wounds,B?.t]))},
   wait(fn,limit=4){for(let i=0;i<Math.ceil(limit*100)&&!fn();i++)tick(.01);this.ok(fn(),'timeout '+fn.toString())},
   run(s){for(let i=0;i<Math.round(100*s);i++)tick(.01)},
   open(i){startEclipse(i);this.wait(()=>B.act==='omen');this.ok(!goldCue(B)&&hunt.rite.casts===1,'cast '+i)},
   draw(){
    render();updateHud();
    this.ok(!gl.getError()&&!gl.isContextLost()&&fxcount<fxdata.length,'frame budget');
    this.ok(actorList.every(a=>[...a.heart,...a.tip,...Object.values(a.mats).flatMap(m=>Array.from(m))].every(Number.isFinite)),'pose')
   }
  }
 });
 await shot('eclipse-entrance');
 await p.getByText('异相猎场',{exact:true}).click();
 await p.evaluate(async()=>{
  await decoded;
  eclipseTest.ok(mode==='hunts'&&eclipsePane&&$('eclipseCards').childElementCount===10,'second leaf')
 });
 await shot('eclipse-selection');
 await p.keyboard.press('Escape');
 await p.evaluate(()=>{eclipseTest.ok(!eclipsePane&&selected===10,'focus returns to entrance')});
 await p.keyboard.press('Enter');
 console.log('rites',await p.evaluate(()=>{
  const x=eclipseTest,ok=x.ok,prior=standard;
  const keysBefore=[kingKey,saveKey,seaKey,'ashmoon.std',...huntBook.map((_,i)=>huntKey(i))].map(k=>[k,readValue(k)]);
  const out=[],heard=name=>Array.from(activeFx).some(x=>x.key==='ink_'+name);
  const chosen=eclipseTier;eclipseChooseDifficulty();ok(standard===prior&&eclipseTier!==chosen,'difficulty independent');
  if(!eclipseTier)eclipseChooseDifficulty();
  for(let i=0;i<10;i++){
   x.open(i);const current=hunt.rite,rite=current.active;
   ok(heard('omen'),'audible warning');
   ok(rite.beats.every(b=>b.at-b.tell>.79)&&rite.beats[0].zones?.length,'warning lead');
   x.run(.416);
   if(!i){
    const time=B.t;pauseToggle();x.run(.64);ok(mode==='pause'&&time===B.t&&!!$('eclipsePause'),'pause clock');
    navBack();ok(mode==='play','resume');
   }
   x.draw();ok(!eclipseReadout.hidden&&eclipseReadout.textContent.includes(eclipseRoster[i][0]),'live readout');
   x.wait(()=>rite.cleared||!P.hp||!current.active,5.2);
   ok(current.wounds>0&&current.wounds<=rite.beats.length&&P.hp<100,'standing in active rite');
   ok(heard('omenBeat'),'audible impact');
   out.push([i,rite.beats.length,current.wounds,P.hp]);
   retryHunt();
   ok(hunt.rite!==current&&!hunt.rite.casts&&!hunt.rite.wounds&&!hunt.rite.after.length&&P.hp===100,'clean retry')
  }
  x.open(0);push('blink');x.wait(()=>P.scored);ok(B.maxhp-B.hp===29&&B.post===23,'ward protects health only');
  x.wait(()=>B.t>=hunt.rite.active.beats[0].at-.068);keys.KeyS=true;push('roll');keys={};x.run(.164);
  ok(P.awarded&&hunt.rite.active.broken&&hunt.rite.breaks===1&&eclipseStrikeDamage(49)===49,'perfect roll breaks ward');
  x.open(5);changeStance();x.run(.044);ok(!hunt.rite.active&&hunt.rite.breaks===1&&P.hp===100,'vixen switch');
  ok(heard('omenBreak'),'audible dismissal');
  x.open(6);stick=[sin(.45),cos(.45)];x.wait(()=>!hunt.rite.active,1.1);stick=[0,0];ok(hunt.rite.breaks===1&&P.hp===100,'feather pickup');
  x.open(8);push('blink');x.wait(()=>P.scored);push('heavy');x.wait(()=>!hunt.rite.active,1.32);ok(hunt.rite.breaks===1&&P.hp===100,'foundation');
  x.open(9);const scroll=hunt.rite.active;x.wait(()=>B.t>=scroll.beats[0].at-.098);keys.KeyW=true;push('roll');keys={};x.run(.23);
  ok(P.awarded&&scroll.beats[1].skip&&hunt.rite.evades===1&&!hunt.rite.wounds,'strike out');
  pauseToggle();huntReturn();ok(standard===prior&&mode==='hunts'&&eclipsePane,'shelf and difficulty restored');
  eclipseSelect(false);startHunt(2);x.run(2);pauseToggle();huntReturn();
  ok(!eclipsePane&&mode==='hunts'&&!hunt,'ordinary return');
  ok(keysBefore.every(([k,v])=>readValue(k)===v),'independent saves');
  return out
 }));
 for(const i of [2,6,8]){
  await p.evaluate(i=>{eclipseTest.open(i);eclipseTest.run(.72);eclipseTest.draw()},i);
  await shot('eclipse-cast-'+i)
 }
 await p.evaluate(()=>{
  const x=eclipseTest;pauseToggle();huntReturn();eclipseSelect(false);
  const pad={connected:true,buttons:Array.from({length:16},()=>({pressed:false,value:0})),axes:[0,0,0,0]};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
  const click=i=>{pad.buttons[i].pressed=true;gamepad();pad.buttons[i].pressed=false;gamepad()};
  try{
   click(0);x.ok(eclipsePane&&mode==='hunts','pad entrance');click(0);
   x.ok(hunt.eclipse&&hunt.i===0&&mode==='play','pad direct hunt');click(9);click(1);x.ok(mode==='play','pad resume');
   click(9);huntReturn();click(1);click(1);x.ok(mode==='menu','pad exits')
  }finally{delete navigator.getGamepads;prevButtons=[];stick=[0,0];isPad=false}
 })
}
