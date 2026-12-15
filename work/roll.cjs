module.exports=async p=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>0});await p.waitForTimeout(120);
 const counts=await p.evaluate(()=>{
  startGame();
  let n=0;
  const ck=(q,m)=>{if(!q)throw Error(m)};
  function setup(){
   spawn(0);mode='play';opening=0;B.wait=4;P.pos=[0,0,1];B.pos=[0,0,-1];cameraStep(0,true);pose(P);pose(B);
  }
  function run(t){for(let i=0;i<Math.round(t*125);i++)tick(.008)}
  for(let kind of ['idle','light','heavy','hitstop','guard','heal','hurt','riposte','roll','lateRoll','parried','third'])for(let st of [0,6,22,77])for(let [key,yaw] of [['',PI],['KeyD',-PI/2],['KeyA',PI/2],['KeyS',PI],['KeyW',0]]){
   setup();
   if(kind==='heal'){P.hp=48;push('heal');run(.31)}
   if(kind==='hurt')takeDamage(27);
   if(kind==='riposte'){act(B,'stun',2);push('heavy');run(.144)}
   if(kind==='light'||kind==='heavy'){push(kind);run(.104)}
   if(kind==='third'){P.combo=1;P.comboT=1;push('light');run(.16)}
   if(kind==='hitstop'){push('light');run(.184);ck(freeze>0,'missing hitstop')}
   if(kind==='guard')push('guard');
   if(kind==='parried'){attackEnemy('cut');B.t=B.wind-.04;push('guard');run(.057);ck(freeze>0,'missing parry pause')}
   if(kind==='roll'||kind==='lateRoll'){keys.KeyA=true;push('roll');run(kind==='roll'?.192:.481);keys={}}
   P.st=st;let hp=P.hp,opponent=B.hp,here=P.pos.slice(),aim=face(P,B);
   queue={type:'heavy',time:.2};if(key)keys[key]=true;push('roll');
   ck(!queue&&!freeze&&P.act==='roll'&&P.t===0&&P.inv===.392,'did not roll immediately '+kind);
   ck(P.st===Math.max(0,st-22),'stamina');
   ck(Math.abs(turn(P.rollYaw,aim+yaw))<1e-5,'direction '+kind+key);
   keys={};tick(.008);
   ck(hypot(P.pos[0]-here[0],P.pos[2]-here[2])>.01,'movement delayed');
   run(.36);ck(P.inv>0,'too short');run(.04);ck(P.inv===0,'too long');
   run(.35);ck(B.hp===opponent&&P.hp===hp,'late hit/heal '+kind);
   ck(P.act==='idle'&&P.mats.body.every(Number.isFinite),'pose');
   n++
  }
  setup();attackEnemy('nova');B.t=B.wind-.015;push('guard');P.st=0;push('roll');run(.048);ck(P.hp===100,'red attack');
  setup();pauseToggle();push('roll');ck(P.act==='idle','pause');pauseToggle();takeDamage(200);push('roll');ck(P.act==='dead','death');
  setup();let pad={connected:true,axes:[1,0],buttons:Array.from({length:16},()=>({pressed:false,value:0}))};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
  push('guard');P.st=0;pad.buttons[1].pressed=true;gamepad();
  ck(P.act==='roll'&&P.inv>0&&P.rollYaw<0,'gamepad roll');run(.15);gamepad();ck(P.t>.1,'auto repeating');
  delete navigator.getGamepads;stick=[0,0];
  setup();P.st=0;push('guard');uiMode();return n
 });
 console.log('roll cancel cases',counts);
 await p.keyboard.down('a');await p.keyboard.press('ShiftRight');await p.keyboard.up('a');
 await p.evaluate(()=>{if(P.act!=='roll'||P.t!==0||P.inv<=0||P.rollYaw<=0)throw Error('keyboard');for(let i=0;i<27;i++)tick(.008)});
 await p.keyboard.down('d');await p.keyboard.press('ShiftLeft');await p.keyboard.up('d');
 await p.evaluate(()=>{if(P.act!=='roll'||P.t!==0||P.rollYaw>=0||P.inv!==.392)throw Error('reversal');render();if(gl.getError())throw Error('render')});
 console.log('Right and left Shift immediate direction reversal, gamepad, red, death and pause pass')
}

