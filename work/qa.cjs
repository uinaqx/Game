module.exports=async(p,shot)=>{
 const events=await p.evaluate(()=>{
  let logs=[];
  function ck(x,m){if(!x)throw new Error(m);logs.push(m)}
  function run(n,fn){for(let i=0;i<Math.round(n*120);i++){if(fn)fn(i);tick(1/120)}}
  startGame();run(23);
  ck(mode==='death'&&respawns===1,'death and save');retry();ck(P.hp===100&&stage===0&&P.pots===3,'retry');
  run(1);push('roll');run(.1);ck(P.inv>0&&P.st<100,'roll stamina and iframe');run(.7);P.hp=41;push('heal');run(.92);ck(P.hp===92&&P.pots===2,'heal and consume');
  pauseToggle();let pos=P.pos.slice(),hp=P.hp;run(2);ck(dist()>0&&P.pos.every((n,i)=>n===pos[i])&&P.hp===hp,'pause freezes');pauseToggle();
  let virtual={connected:true,axes:[0,0,0,0],buttons:Array.from({length:16},()=>({pressed:false,value:0}))};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[virtual]});
  function press(i){virtual.buttons[i].pressed=true;gamepad();virtual.buttons[i].pressed=false;gamepad()}
  press(9);ck(mode==='pause','gamepad pause');press(0);ck(mode==='play','gamepad resume');press(5);ck(queue.type==='light','R1 light');P.st=100;press(7);ck(queue?.type==='special'&&queue.strong,'R2 special buffered during heal');press(1);ck(P.act==='roll'&&P.inv>0&&!queue,'circle roll interrupts heal');run(.31);press(4);ck(P.act==='roll'&&queue?.type==='guard','L1 buffered during roll');run(.35);ck(guardLive()&&!queue,'L1 after roll');press(3);ck(queue.type==='heal','triangle heal');delete navigator.getGamepads;usePad(false);
  startGame();let phase=false;
  for(let tr=0;tr<3;tr++){
   let log=[],last='';
   for(let i=0;mode==='play'&&i<120*95;i++){
    let d=dist(),enemy=B.act==='strike',remain=enemy?B.wind-B.t:99;
    keys.KeyW=d>2.15&&!enemy;keys.KeyS=false;
    if(P.act==='idle'&&!queue&&!closing){
     if(B.act==='stun'&&d<=2.85)push('light');
     else if(enemy&&remain>0&&remain<.171)push(B.unblock?'roll':'guard');
     else if(!enemy&&B.act!=='change'&&d<2.5&&P.st>42)push('light');
     else if(enemy&&remain<-.08&&B.dur-B.t>.303&&d<2.5&&P.st>39)push('light')
    }
    tick(1/120);if(B.phase)phase=true;
    let now=[P.hp,B.hp,stats.parries,stats.dodges,P.act,B.act,B.type].join('/');
    if(last!==now)log.push(now);last=now
   }
   logs.push([mode,stage,P.hp,B.hp,stats.parries,stats.dodges,stats.ripostes,clock,log.slice(-3)]);
   if(mode==='gift'){
    choose(tr===0?'might':'echo');toMenu();startGame(true);
    ck(stage===tr+1&&bonus.length===tr+1,'resume checkpoint '+stage);
   }else if(mode!=='victory')throw Error('bot failed '+JSON.stringify(log.slice(-15)))
  }
  ck(mode==='victory'&&phase&&!cached,'two-phase victory');return logs
 });console.log(JSON.stringify(events));await shot('victory')
}


