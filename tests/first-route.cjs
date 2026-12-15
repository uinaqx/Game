/* Replay the first leg using movement and live combat cues. No power, progress or position overrides.
   Start with WIDTH=960 HEIGHT=540 DETAIL=0. NO_EXECUTE=1 replays the missed
   window and the rest of the bossfight, otherwise the late execution input is tested. */
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const inspect=()=>p.evaluate(()=>({mode,zone,pos:P.pos.map(v=>+v.toFixed(3)),maxhp:P.maxhp,hp:P.hp,pots:P.pots,st:+P.st.toFixed(2),fire:P.fire,q:P.q,act:P.act,type:P.type,t:+P.t.toFixed(4),dur:P.dur,foe:B?.label,enemy:B?.hp,move:B?.act,foetime:+B.t.toFixed(3),distance:Math.round(dist()*100)/100,clock:+clock.toFixed(2),notice:$('toast').textContent,warning:$('tele').hidden?'':$('tele').textContent,intro:$('firstSteps')&&!$('firstSteps').hidden?[$('firstSteps').textContent,$('firstSteps').style.opacity]:[],yaw:+camera.yaw.toFixed(4),goal:$('trailNames').firstElementChild?.textContent,souls:quest?.souls}));
 const advance=async t=>p.evaluate(t=>{for(let i=0;i<Math.round(120*t);i++){if(!['menu','play'].includes(mode))break;tick(1/120)}updateHud()},t);
 const pad=async i=>p.evaluate(i=>{if(!window.fakePad){window.fakePad={connected:true,axes:[0,0,0,0],buttons:Array.from({length:18},()=>({value:0,pressed:false}))};Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[window.fakePad]})}window.fakePad.buttons[i].pressed=true;gamepad();window.fakePad.buttons[i].pressed=false;gamepad()},i);
 const mark=async(name,zoneNo,expected)=>{
  const result=await inspect();console.log(name,JSON.stringify(result));
  assert.equal(result.zone,zoneNo,name);assert.equal(result.mode,expected,name);
  if((process.env.TRACE_SHOTS||'').split(',').includes(name)){await p.evaluate(()=>{render();updateHud()});await shot(name)}
 };
 const run=async cmd=>{for(let k of cmd.split(' ')){
  if(!k)continue;
  if(k.startsWith('+'))await p.keyboard.down(k.slice(1));
  else if(k.startsWith('-'))await p.keyboard.up(k.slice(1));
  else if(k==='L+')await p.mouse.down();
  else if(k==='L-')await p.mouse.up();
  else if(k[0]==='#')await pad(+k.slice(1));
  else if(k[0]==='^'){const a=k.slice(1).split(',').map(Number);await p.evaluate(a=>{window.fakePad.axes=a;gamepad()},a)}
  else if(/^\d/.test(k))await advance(+k);
  else await p.keyboard.press(k)
 }};
 // Choose follow-ups against the visible windows instead of assuming a fixed
 // number of seconds after a swing. Hitstop now depends on successful contacts.
 const fight=async()=>{
  const result=await p.evaluate(()=>{
   let held=false;
   function press(code,down=true){
    window.dispatchEvent(new KeyboardEvent(down?'keydown':'keyup',{code,bubbles:true,cancelable:true}));
   }
   function tap(code){press(code);press(code,false)}
   const start=clock;
   let moves=0;
   for(let i=0;i<90*120&&mode==='play'&&duel&&!closing;i++){
    const d=dist(),move=d>2.2;
    if(move!==held){held=move;press('KeyW',held)}
    const f=warningFoe();
    if(!rain){
     if(f.unblock&&f.t<f.wind&&f.wind-f.t<.15&&P.inv<.01)tap('ShiftLeft');
     else if(goldCue(f)&&!covered(f)&&P.type!=='surge'&&P.type!=='riposte'&&P.inv<.01)tap('Space');
     else if(P.act==='idle'&&!queue){
      if(openBreak()&&d<3.038)tap('Digit1');
      else if(P.hp<P.maxhp*.48&&P.pots)tap('KeyR');
      else if(qSegments()===3)tap('KeyQ');
      else if(P.fire>=100&&d<2.85)tap('KeyC');
      else if(qSegments()&&d<4.8)tap('KeyQ');
      else if(P.st>=12&&d<2.62)tap('Digit1')
     }else if(!queue&&P.act==='strike'&&P.done&&P.st>=12&&P.type!=='riposte'&&!lockedFinish()&&d<2.6)tap('Digit1');
    }
    tick(1/120);moves++
   }
   if(held)press('KeyW',false);
   updateHud();return {t:clock-start,moves,hp:P.hp,bhp:B.hp,pos:P.pos,mode,duel,closing,act:P.act,parries:stats.parries,ripostes:stats.ripostes}
  });
  console.log('fight',result);assert(result.moves<90*120&&result.hp>0)
 };
 // After a group fight the final impact shifts the player and camera. Walk
 // using the controller's camera-relative stick instead of a fixed heading.
 const steer=async ids=>p.evaluate(ids=>{
  function stickTo(x,y){fakePad.axes=[x,y,0,0];gamepad()}
  for(const id of ids){
   const goal=id<0?camp(-id):centre(id);
   let i=0;
   while(mode==='play'&&!duel&&rangeXZ(P.pos,goal)>.13&&++i<1800){
    const dir=face(P,{pos:goal})-freeYaw;
    stickTo(-sin(dir),-cos(dir));tick(1/120)
   }
   if(i>=1800)throw Error('stuck walking '+id+' '+P.pos)
  }
  stickTo(0,0);updateHud()
 },ids);
 await run('Enter Space Space Space Space Space Space Space Space 1 1.3 1.5');
 await mark('peek',0,'play');await run('2.6 0.4');
 await mark('paper',0,'play');await run('+w 0.5 -w r');
 await mark('restA',0,'camp');
 await run('Enter +w 4 -w');
 await mark('encounter',0,'play');assert(await p.evaluate(()=>duel&&firstFightLive()));
 await run('0.3');await p.mouse.move(510,300);await run('L+ 5.2');await mark('remedy',0,'play');await run('10.8 L-');
 await mark('defeat',0,'death');
 await run('Enter +w 3 -w +F1 0.01 -F1 e 0.16 e');await fight();await advance(1.6);
 await mark('afterFirst',0,'play');
 await run('1 0.32 +w 4.2 1.8 1.55 -w Space Space Space Space Space Space 3.2');
 await mark('choice',1,'play');
 const layout=[];
 for(let [width,height] of [[800,450],[1024,768],[1280,720],[1920,1080],[2560,1080],[960,540]]){
  await p.setViewportSize({width,height});layout.push(await p.evaluate(()=>{let a=$('lifeRead').getBoundingClientRect(),b=$('trailNames').firstElementChild?.getBoundingClientRect(),c=$('lifeRail').getBoundingClientRect();return {width:innerWidth,height:innerHeight,gapToText:b?.left-a.right,gapToMeter:b?.left-c.right}}))
 }
 console.log('layout',JSON.stringify(layout));
 await run('Tab Tab +ArrowLeft 0.025 -ArrowLeft 0.35 +a 0.2 -a +w 2.2 -w r 0.42 Enter +ArrowLeft 0.55 -ArrowLeft 0.36 +w 1.7 2 2 -w 0.005 +d 0.7 -d +ArrowRight 0.18 -ArrowRight 0.5 +w 2 2 1 -w 0.3');
 await mark('water',2,'play');
 const bars=await p.evaluate(()=>{render();updateHud();return [...$('enemyTags').children].map(e=>e.getBoundingClientRect().toJSON())});
 console.log('bars',JSON.stringify(bars));
 await fight();await advance(3.5);await run('#8 #8');await steer([2,3,-3]);await run('0.31 #0 #12 #12 #12 #0 #12 #0');
 await mark('restB',3,'camp');assert.equal((await inspect()).maxhp,124);
 await run('#1 0.3');await steer([3,4]);await run('#0 #0 #0 #0 #0 0.25');
 await mark('hart',4,'play');
 await p.evaluate(()=>{
  // Wait for two real parries to fill the initial segment. Start the
  // three-hit move and stop inside its actual buffered execution window.
  const tap=i=>{
   fakePad.buttons[i].pressed=true;gamepad();
   fakePad.buttons[i].pressed=false;gamepad()
  };
  if(!duel||!B.named)throw Error('boss did not engage');
  for(let n=0;n<1800;n++){
   const f=warningFoe();
   if(followWindow()&&openBreak()&&dist()<=3.038&&P.dur-P.t<.089){updateHud();return}
   if(!lockedFinish()){
    if(goldCue(f)&&!covered(f))tap(4);
    else if(P.act==='idle'&&qSegments()&&B.post>70&&dist()<4.7)tap(7)
   }
   fakePad.axes=[0,dist()>2.1?-1:0,0,0];gamepad();
   tick(1/120)
  }
  throw Error('missed window '+JSON.stringify({mode,act:P.act,type:P.type,enemy:B.act,post:B.post,life:B.hp,q:P.q,hp:P.hp,distance:dist()}))
 });
 const before=await p.evaluate(()=>stats.ripostes);
 await mark('finishFrame',4,'play');
 await run(process.env.NO_EXECUTE==='1'?'^0,-1,0,0':'^0,-1,0,0 #5');
 const queued=await p.evaluate(()=>queue?.type==='execute'&&queue.target===B&&queue.time>0);
 assert.equal(queued,process.env.NO_EXECUTE!=='1','late follow-up ownership');
 await run('0.5');await mark('executed',4,'play');await run('^0,0,0,0 0.45 0.35 0.4');
 await mark('stale',4,'play');
 const a=await inspect();
 assert(!a.notice.includes('靠近')&&!a.notice.includes('架势')&&!a.warning.includes('处决'),'stale execution');
 assert(layout.every(x=>x.gapToMeter>1&&x.gapToText>1),'overlap');
 assert(bars.length===3&&bars.every((b,i)=>bars.slice(0,i).every(t=>b.top>t.bottom||t.top>b.bottom||b.right<t.left||t.right<b.left)),'crowded');
 if(process.env.NO_EXECUTE==='1'){
  assert.equal(a.enemy,460,'unrequested execution');assert.equal(await p.evaluate(()=>stats.ripostes),before);
  await fight();await advance(3.4);
  await mark('won',4,'play');assert(await p.evaluate(()=>quest.cleared.includes(4)))
 }else{
  assert.equal(a.enemy,325,'missing execution');
  assert.equal(await p.evaluate(()=>stats.ripostes),before+1,'exactly one execution')
 }
}
