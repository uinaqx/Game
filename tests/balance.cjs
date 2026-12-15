// Snapshot tests of campaign and trial transitions. Position, damage and victory
// are fixtures here. The full input-only fights live in story.cjs and passage.cjs.
module.exports=async page=>{
 console.log(await page.evaluate(()=>{
  const cases=[];
  function check(value,label){
   if(!value)throw Error(label+' '+JSON.stringify({mode,standard,stage,streak,duel,zone,stored:readSave()?.standard,heroes:P?.hp,pack:roster.map(a=>a.hp)}));
   cases.push(label)
  }
  function click(label){
   const normal=s=>s.replace(/\s+/g,'');
   const button=opts.find(el=>normal(el.textContent)===normal(label));
   if(!button||button.disabled)throw Error(mode+' missing '+label+' in '+opts.map(el=>el.textContent));
   button.click()
  }
  function difficulty(){
   page('settings');setDifficulty();backPage()
  }
  const rosterLife=()=>roster.map(a=>a.maxhp);
  const fresh=a=>a.hp===a.maxhp&&a.hp===a.ghost;
  const first=watches[0];
  const bridgeSpot=distance=>plus(first.spot,mul(first.road.v,distance));
  function bridgeFight(distance=-6){
   P.pos=bridgeSpot(distance);tour(.01)
  }
  function isleFight(i){
   zone=i;P.pos=centre(i);prepareFoe();tour(.01)
  }
  function death(){
   P.hp=0;afterDuel()
  }

  // Choosing the easier tier while learning changes the *current* patrol. There
  // should be no need to die and respawn for the chosen difficulty to work.
  if(!standard)difficulty();
  openKing();stopVoice();quest.narrative=true;tutorialOn=true;
  writeValue('ashmoon.taught',null);bridgeFight();
  check(mode==='play'&&firstFightLive()&&duel&&rosterLife().join()==='216,195','first challenge');
  pauseToggle();difficulty();pauseToggle();
  check(mode==='play'&&!standard&&rosterLife().join()==='168,152'&&roster.every(fresh),'ease before first input');
  retry();bridgeFight();
  check(mode==='play'&&rosterLife().join()==='168,152','same after retry');

  // Dying in the middle of the bridge forces lock-on long before reaching
  // the death spot. Recover exactly once, even if still under attack.
  P.pos=first.spot.slice();quest.souls=128;death();
  check(mode==='death'&&readSlot(saveSlot).loss?.n===128&&!quest.souls,'persist dropped embers');
  retry();bridgeFight();
  check(duel&&!!bridge&&!quest.souls&&quest.loss?.n===128,'return outside pickup radius');
  P.pos=first.spot.slice();tour(.01);tour(.01);
  const recovered=readSlot(saveSlot);
  check(duel&&quest.souls===128&&!quest.loss&&recovered.souls===128&&!recovered.loss,'recover during patrol, exactly once');
  death();check(quest.loss?.n===128&&!quest.souls,'retrieved embers can be lost again');
  retry();bridgeFight();death();
  check(!quest.loss&&!quest.souls,'unclaimed embers expire on next death');
  retry();quest.narrative=false;isleFight(2);quest.souls=339;death();retry();
  zone=2;P.pos=plus(centre(zone),[0,0,5]);prepareFoe();tour(.01);
  check(duel&&!bridge&&!quest.souls,'island lock-on before pickup');
  P.pos=centre(2);tour(.01);tour(.01);
  check(quest.souls===339&&!quest.loss&&duel,'recover during island fight');

  // Wounds are per encounter. Retargeting is not a new encounter.
  openKing();stopVoice();quest.cleared=[47];quest.testaments=['rollcall'];quest.jades=[11];
  const readPower=()=>{P.type='reed';P.damage=80;return schoolPower(B)};
  isleFight(2);
  check(duel&&readPower()===108,'blank page buff');
  takeDamage(10);cycleTarget();
  check(P.wounded&&readPower()===80,'buff ends on damage and stays off on retarget');
  afterDuel();isleFight(6);
  check(duel&&!P.wounded&&readPower()===108,'buff refreshes at next island');
  takeDamage(10);afterDuel();zone=0;bridgeFight();
  check(duel&&bridge&&!P.wounded&&readPower()===108,'buff refreshes at next patrol');

  // Incoming HP, ghost bars and remaining HP must agree on first spawn.
  const scaled=[];
  for(const tier of [false,true]){
   openKing();stopVoice();
   if(standard!==tier){pauseToggle();difficulty();pauseToggle()}
   check(standard===tier,'journey difficulty '+tier);
   const strength=cycle=>{
    quest.cycle=cycle;
    const life=[];
    for(const site of watches){
     duel=false;zone=site.road.i;P.pos=site.spot.slice();tour(.01);
     check(bridge?.n===site.n&&roster.length===2&&roster.every(fresh),'patrol '+site.n+' cycle '+cycle);
     life.push(...rosterLife())
    }
    retry();quest.taken=[5,9];bonus=['flask','wind'];mode='camp';startHunt(3,true);
    check(hunt?.owner?.cycle===cycle&&fresh(B),'camp eye cycle '+cycle);
    life.push(B.maxhp);huntReturn();resumeTour();
    return life
   };
   const base=strength(0),later=strength(3);
   const k=pilgrimPower({cycle:3});
   check(later.every((hp,i)=>Math.abs(hp-base[i]*k)<=1.5),'all five patrols plus camp eye scale '+tier);
   scaled.push([tier,base,later]);
   toMenu();startHunt(3);
   check(B.maxhp===base.at(-1)&&fresh(B),'independent hunt keeps base strength '+tier);
   huntReturn();toMenu()
  }

  // An island difficulty change rescales wounded opponents. It must never
  // revive a defeated companion or replace the player with a fresh actor.
  openKing();stopVoice();quest.cycle=3;
  for(const i of [2,11,13,19,20,37,47]){
   duel=false;isleFight(i);stopVoice();
   const hp=rosterLife(),player=P;
   const life=roster.map((a,j)=>{
    a.hp=j===1?0:Math.floor(a.maxhp*.57);a.ghost=Math.floor(a.maxhp*.79);
    return [a.hp/a.maxhp,a.ghost/a.maxhp]
   });
   for(const tier of [false,true]){
    pauseToggle();difficulty();pauseToggle();
    check(duel&&P===player&&standard===tier&&roster.every((a,j)=>
     (tier?a.maxhp===hp[j]:a.maxhp<hp[j])&&(j!==1||!a.hp)&&
     Math.abs(a.hp-life[j][0]*a.maxhp)<=1.6&&Math.abs(a.ghost-life[j][1]*a.maxhp)<=1.6
    ),'preserve remaining HP '+i+' '+tier)
   }
  }
  toMenu();

  // Ordinary blocking should report the same mitigation that was applied.
  for(const alloy of [false,true]){
   openKing();stopVoice();bonus=alloy?['alloy']:[];
   isleFight(2);act(P,'guard',1);P.t=.72;P.guardTime=.6;B.damage=40;
   const before=P.hp;
   enemyHit(true);
   check(before-P.hp===Math.round(40*1.26*(alloy?.1:.3))&&notice.includes(alloy?'九成':'七成'),'block mitigation '+alloy);
   toMenu()
  }

  // Progress a traveller run through the three victory transitions, then
  // resume its harder cycle. Changing the global tier cannot upgrade a run.
  if(standard)difficulty();
  const oldBest=readValue('ashmoon.best');
  startGame();pauseToggle();difficulty();
  check(!standard&&!readSave().standard&&B.maxhp===foes[0].hp,'trial difficulty locked');
  pauseToggle();
  for(let i=0;i<3;i++){
   clock+=12;B.hp=0;finish();
   if(i<2)choose(i?'echo':'life')
  }
  check(mode==='victory'&&readValue('ashmoon.best')===oldBest,'traveller cannot claim a hard record');
  click('下一周目');pauseToggle();toMenu();
  const saved=readValue(saveKey);
  check(readSave().streak===1&&!readSave().standard,'trial cycle checkpoint');
  difficulty();
  check(standard&&saved===readValue(saveKey)&&!cached.standard,'independent menu preference');
  openKing();stopVoice();pauseToggle();difficulty();
  check(!standard&&saved===readValue(saveKey)&&!cached.standard,'independent campaign preference');
  difficulty();toMenu();
  const globalTier=readValue('ashmoon.std'),campaign=readValue(kingKey);
  click('继续试炼');
  check(!standard&&streak===1&&mode==='play','resume original trial tier');
  pauseToggle();click('重开试炼');
  check(mode==='trialReset'&&opts[selected].textContent.includes('保留进度'),'reset defaults to retain');
  click('保留进度');
  check(mode==='pause'&&streak===1&&readSave().streak===1,'cancel reset');
  for(const tier of [false,true]){
   click('重开试炼');click('重开 · '+(tier?'苦战':'旅人'));
   const current=readSave();
   check(mode==='play'&&stage===0&&!streak&&!clock&&!respawns&&!bonus.length&&standard===tier,'restart '+tier);
   check(current?.stage===0&&current.standard===tier&&!current.streak&&B.maxhp===Math.round(foes[0].hp*(tier?1.43:1)),'restart checkpoint '+tier);
   check(readValue('ashmoon.std')===globalTier&&readValue(kingKey)===campaign,'restart only affects trial '+tier);
   pauseToggle();toMenu();
   check(standard&&readValue('ashmoon.std')===globalTier,'restore global tier '+tier);
   click('继续试炼');pauseToggle()
  }
  return {passed:cases.length,scaled}
 }))
}
