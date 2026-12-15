/* Reproducible input trace from an unassisted playtest. No power, progress or position overrides.
   Start with WIDTH=960 HEIGHT=540 DETAIL=0. NO_EXECUTE=1 replays the missed
   window and the rest of the bossfight, otherwise the last-frame input is tested. */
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
 await run('Enter Space Space Space Space Space Space Space Space 1 1.3 1.5');
 await mark('peek',0,'play');await run('2.6 0.4');
 await mark('paper',0,'play');await run('+w 0.5 -w r');
 await mark('restA',0,'camp');
 await run('Enter +w 4 -w');
 await mark('encounter',0,'teaching');
 await run('Enter 0.3');await p.mouse.move(510,300);await run('L+ 4');await mark('remedy',0,'play');await run('12 L-');
 await mark('defeat',0,'death');
 await run('Enter +w 3 -w +F1 0.01 -F1 0.3 0.2 0.2 0.2 Space 0.25 0.25 e 0.4 0.5 0.4 +w L+ 0.7 -w 0.7 0.7 0.7 0.7 L- Space 0.65 r 0.55 0.45 Space 0.62 +j 0.5 0.73 0.67 -j 0.23 e 0.5 0.8 2 2 0.7');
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
 await run('q 0.2 1 1.8 1.4 1.2 #8 #8 ^0,0,-1,0 1.1 ^0,0,0,0 0.28 ^0,0,1,0 0.24 ^0,0,0,0 0.31 ^0,-1,0,0 1.5 1.5 2 2 2 ^0,0,0,0 #0 #12 #12 #12 #0 #12 #0');
 await mark('restB',3,'camp');assert.equal((await inspect()).maxhp,124);
 await run('#1 0.3 ^0,0,1,0 0.15 ^0,0,0,0 0.3 ^0,-1,0,0 2 2 2 1 ^0,0,0,0 #0 #0 #0 #0 #0 0.25');
 await mark('hart',4,'play');
 await run('#11 0.4 0.5 0.5 0.55 #4 0.6 #7 0.62 0.6 0.4');
 await mark('finishFrame',4,'play');
 await run(process.env.NO_EXECUTE==='1'?'^0,-1,0,0':'^0,-1,0,0 #5');
 console.log('queued',await p.evaluate(()=>[queue?.type,queue?.target===B,queue?.time]));
 await run('0.5');await mark('executed',4,'play');await run('^0,0,0,0 0.45 0.35 0.4');
 await mark('stale',4,'play');
 const a=await inspect();
 assert(!a.notice.includes('靠近')&&!a.notice.includes('架势')&&!a.warning.includes('处决'),'stale execution');
 assert(layout.every(x=>x.gapToMeter>1&&x.gapToText>1),'overlap');
 assert(bars.length===3&&bars.every((b,i)=>bars.slice(0,i).every(t=>b.top>t.bottom||t.top>b.bottom||b.right<t.left||t.right<b.left)),'crowded');
 if(process.env.NO_EXECUTE==='1'){
  assert.equal(a.enemy,460,'unrequested execution');
  await run('0.58 ^1,0,0,0 #1 0.6 ^0,0,0,0 0.4 0.3 0.2 0.3 0.3 0.17 0.19 #3 0.6 0.32 0.2 #7 0.52 0.4 0.5 0.25 0.45 0.25 0.18 ^1,0,0,0 #1 0.38 ^0,0,0,0 #5 0.51 0.25 #5 0.55 0.46 #7 0.7 3.4');
  await mark('won',4,'play');assert(await p.evaluate(()=>quest.cleared.includes(4)))
 }else assert.equal(a.enemy,325,'missing execution')
}
