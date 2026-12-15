// Keyboard, pad, chart routing and final interactions use the actual HUD.
// The regular footpaths suite exercises collision and travel along the spans.
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const visible=()=>p.locator('#wayfinder').isVisible();
 const original=p.viewportSize();
 await p.setViewportSize({width:960,height:540});
 await p.evaluate(()=>{openKing();stopVoice();showReels=false;quest.narrative=true;enterTime=0;cameraStep(0,true);updateHud()});
 assert.equal(await visible(),false);
 await p.keyboard.press('t');
 assert.equal(await visible(),true);
 const before=await p.evaluate(()=>[camera.yaw,P.pos,quest.pin]);
 await p.evaluate(()=>{render();updateHud()});
 assert.deepEqual(await p.evaluate(()=>[camera.yaw,P.pos,quest.pin]),before);
 assert.match(await p.locator('#wayfinder').textContent(),/渡鸦庭.*朱门.*正前方.*米/);
 await shot('trail');
 await p.keyboard.press('t');assert.equal(await visible(),false);
 await p.evaluate(()=>{bindings.KeyT='Digit4'});
 await p.keyboard.press('t');assert.equal(await visible(),false);
 await p.keyboard.press('4');assert.equal(await visible(),true);
 assert.equal(await p.locator('#routeKeyCap').textContent(),'4');
 await p.keyboard.press('Escape');assert.equal(await visible(),false);
 await p.keyboard.press('Escape');
 await p.evaluate(()=>{
  bindings={};
  const controller={id:'wayfinder',connected:true,index:0,axes:[0,0,0,0],buttons:Array.from({length:18},()=>({pressed:false,value:0}))};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[controller]});
  for(const value of [false,true,false]){controller.buttons[12].pressed=value;gamepad()}
 });
 assert.equal(await p.locator('#routeKeyCap').textContent(),'↑');
 console.log('Compass',await p.evaluate(()=>{
  const check=(ok,why)=>{if(!ok)throw Error(why+' '+JSON.stringify({zone,pin:quest?.pin,message:$('wayfinder').textContent}))};
  const hud=()=>{navTime=0;updateHud();return $('wayfinder').textContent};
  const at=(i,point=centre(i))=>{zone=i;duel=false;P.pos=point;prepareFoe();cameraStep(0,true)};
  delete navigator.getGamepads;clearPad();padOwner=null;usePad(false);
  const all=lands.map((_,i)=>i);
  Object.assign(quest,{seen:all.slice(),cleared:all.slice(),patrols:watches.map(x=>x.n),fires:firePlaces(),endings:['dawn'],writ:true,prisms:[34,41,44],chimes:[19,22,26]});
  let checked=0;
  for(const a of all){
   at(a);
   for(const b of all){
    if(b===a)continue;
    quest.pin=b;
    const route=routeBetween(a,b),aim=compassAim();
    check(aim?.id===route[1]&&Number.isFinite(aim.distance)&&aim.distance>0,'wrong next bridge '+a+' to '+b);
    check(quest.pin===b,'guide changed manual pin');
    checked++
   }
  }
  // A rearward target should point left or right according to the camera.
  at(0);quest.pin=1;camera.yaw=-Math.PI/2;check(hud().includes('左侧'),'left');
  camera.yaw=Math.PI/2;check(hud().includes('右侧'),'right');
  camera.yaw=Math.PI;check(hud().includes('身后'),'behind');
  // Zone changes halfway over a bridge. Point to dry land before turning.
  const rd=roads.find(r=>r.i===0&&r.j===1);
  quest.pin=4;at(1,bridgePoint(rd,rd.L*.61,0));check(compassAim().id===1&&hud().includes('上岸'),'mid-span');
  at(1);check(hud().includes('白潮水道')&&$('routePlace').textContent==='雾阶大教堂','junction');
  // Locks: no route should steer the player toward a closed door.
  at(10);quest.cleared=[];quest.pin=-1;quest.endings=[];quest.writ=false;quest.chimes=[];quest.prisms=[];
  check(hud().includes('雾阶印'),'west sigil');
  quest.cleared.push(4);check(hud().includes('赤绡印'),'east sigil');
  quest.cleared.push(8);check(hud().includes('蚀日之王'),'royal gate');
  quest.cleared.push(13);check(hud().includes('重听王钟'),'unresolved ending');
  quest.endings.push('dawn');at(23);closeCompass();toggleCompass();check(hud().includes('通行符'),'south');
  quest.cleared.push(20,27);check(hud().includes('天书台'),'twin keys');
  quest.cleared.push(30);check(hud().includes('沈小满'),'street');
  at(31,npcSpot(31));check(hud().includes('按 R')&&hud().includes('小满'),'talk');
  quest.writ=true;quest.cleared.push(19);quest.pin=19;at(19,bellSpot(19));tour(.01);
  check(quest.pin===-1&&hud().includes('按 R')&&hud().includes('听钟'),'last metres to bell');
  quest.chimes=[19,22,26];quest.endings.push('chorus');at(34,bellSpot(34));
  check(hud().includes('折光引路')&&hud().includes('已到达'),'mirror');
  quest.prisms.push(34);check(hud().includes('锦鲤'),'first evidence');
  quest.cleared.push(36);check(hud().includes('螺钿坊'),'second mirror');
  quest.pin=18;at(18,npcSpot(18));tour(.01);
  check(!lands[quest.pin]&&hud().includes('申伯'),'contract');
  quest.vows[0]=1;check(hud().includes('潮汐盏'),'relic request');
  at(5,loot(5));check(hud().includes('拾取遗物'),'loot');
  quest.taken.push(5);check(hud().includes('答复申伯'),'return');
  quest.vows[0]=2;check(!hud().includes('答复申伯'),'completed');
  Object.assign(quest,{patrols:[],narrative:false});at(0,watches[0].spot.slice());detectPatrol();
  check(duel&&hud().includes('断桥斥候')&&hud().includes('剩余 2 人'),'first patrol');
  startStudy(1);toggleCompass();check(hud().includes('弹反'),'class');
  leaveStudy();startGame();toggleCompass();check(hud().includes('试炼'),'trial');
  toMenu();beginSea(1,true);takePassage(0);toggleCompass();
  check(hud().includes('远征')&&hud().includes(expedition.current.name),'voyage');
  seaExit();startEclipse(0);toggleCompass();check(hud().includes(eclipseRoster[0][1]),'eclipse');
  huntReturn();startHunt(0);toggleCompass();check(hud().includes('霜冠白鹿'),'hunt');
  return {routes:checked}
 }));
 for(const [width,height] of [[800,464],[1024,768],[1920,800],[2560,1440]]){
  await p.setViewportSize({width,height});
  await p.evaluate(()=>{
   const box=$('wayfinder').getBoundingClientRect(),title=$('wayfinder').querySelector('header');
   if(box.left<innerWidth*.66||box.right>innerWidth||box.bottom>innerHeight*.29||title.scrollWidth>title.clientWidth+1)
    throw Error('Compass clipped: '+JSON.stringify({width:innerWidth,height:innerHeight,box,title:title.scrollWidth,usable:title.clientWidth}))
  })
 }
 await p.setViewportSize(original)
};
