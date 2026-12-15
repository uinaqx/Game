// Deterministic combat tests using the same tick loop as the game.
module.exports=async p=>{
 console.log(await p.evaluate(()=>{
  let total=0,first=0,after=0,red=0;
  const assert=(x,msg)=>{if(!x)throw Error(msg)};
  function setup(stageIndex,name,normal,phase=false){
   mode='play';spawn(stageIndex);opening=0;P.pos=[0,0,1.13];B.pos=[0,0,-1.1];B.phase=phase?1:0;
   standard=normal;stats={parries:0,hits:0,ripostes:0,dodges:0};
   cameraStep(0,true);pose(P);pose(B);attackEnemy(name);
  }
  function run(sec,dt){for(let i=0;i<Math.round(sec/dt);i++)tick(dt)}
  for(let normal of [true,false])for(let [index,phase] of [[0,false],[1,false],[2,false],[2,true]])for(let type of ['cut','back','dash'])for(let fps of [30,60,144]){
   const steps=Math.ceil(100/fps),dt=1/fps/steps;
   for(let delay of [0,.18,.312]){
    setup(index,type,normal,phase);
    while(B.t<B.wind&&!goldCue())run(1/fps,dt);
    assert(goldCue(),'No cue for '+type);
    if(!delay)first++;
    run(delay,dt);
    assert(goldCue(),'Cue ended before input');
    push('guard');run(dt,dt);assert(covered(),'input lost');
    run(parryWindow()+.081,dt);assert(stats.parries===1&&P.hp===100,'Parry miss '+[type,normal,index,phase,delay,fps]);total++
   }
  }
  for(let attack of ['light','heavy'])for(let initial of [.03,.13,.25,.35]){
   setup(0,'cut',true);B.t=B.wind-.405;
   push(attack);playerAction();P.t=initial;push('guard');push('light');tick(.008);assert(covered(),'strike cancel failed');
   run(.543,.008);assert(stats.parries===1&&P.hp===100,'attack cancel failed');after++
  }
  for(let name of ['slam','whirl','nova']){
   setup(2,name,true);B.t=B.wind-.26;assert(!goldCue(),'Red warning mixed with gold');
   push('guard');run(.46,.008);assert(stats.parries===0&&P.hp<100,'unblockable became parryable');red++
  }
  setup(0,'toll',true);push('guard');run(.342,.008);assert(!covered(),'early guard should not cover');push('guard');run(.51,.008);assert(stats.parries===1,'early tap prevents correction');
  setup(0,'toll',true);push('guard');run(.96,.008);assert(stats.parries===0&&P.hp<100,'too early succeeded');
  setup(0,'cut',true);B.t=B.wind-.201;P.st=8;push('guard');run(.38,.008);assert(stats.parries===1,'minimum stamina failed');
  return {total,first,after,red,earlyTapCorrected:true}
 }))
}
