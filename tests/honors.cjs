// Awards are persisted when earned. Their timer only runs on an unobstructed
// HUD or title screen, including after a transition through a temporary menu.
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const start=Date.now();
 await p.clock.install({time:new Date(start)});
 await p.clock.pauseAt(new Date(start+2000));
 const advance=ms=>p.clock.fastForward(ms);
 const check=async(screen,id,sounds,animation='none')=>{
  const state=await p.evaluate(()=>{
   const tag=$('honor'),style=getComputedStyle(tag),box=tag.getBoundingClientRect();
   const visible=tag.checkVisibility()&&box.width>0&&box.height>0;
   return [mode,visible?distinctions.find(row=>row[1]===tag.querySelector('b').textContent)?.[0]:null,
    window.stamps,visible?style.animationName:'none',!!prizeTimer]
  });
  assert.deepEqual(state,[screen,id,sounds,animation,!!id])
 };
 await p.evaluate(()=>{
  document.body.dataset.motion='low';
  window.stamps=0;
  window.originalBadgeSound=sfx;
  sfx=name=>{if(name==='stamp')window.stamps++;else window.originalBadgeSound(name)};
  toMenu();startGame(false);stage=2;P.hp=1;B.hp=0;finish()
 });
 await check('victory',null,0);
 assert(await p.evaluate(()=>indexList(badgesKey).includes('triple')));
 await advance(6500);await p.evaluate(()=>toMenu());
 await check('menu','triple',1);
 await advance(3301);await check('menu',null,1);

 await p.evaluate(()=>{startHunt(0);P.wounded=false;B.hp=0;clock=25;finish()});
 await check('report',null,1);
 await advance(4000);await p.evaluate(()=>huntReturn());
 await check('hunts',null,1);
 await p.evaluate(()=>toMenu());await check('menu','flawless',2);
 await advance(3301);

 await p.evaluate(()=>{openKing();stopVoice();P.pos=plus(scrollSpot(0),[1.7,0,1.7]);interact()});
 await check('library',null,2);
 await advance(7000);await p.evaluate(()=>closeBook());
 await check('play','reader',3);
 if(process.env.HONORS_SHOTS==='1'){
  await p.evaluate(()=>{enterTime=guideT=0;pose(P,false);cameraStep(0,true);render();updateHud()});
  await shot('first-scroll')
 }
 await advance(900);await p.evaluate(()=>{award('reader');survey()});
 await check('atlas',null,3);
 await advance(4100);
 const [to,here]=await p.evaluate(async()=>{
  const target=firePlaces().find(i=>i>0);
  quest.seen.push(target);quest.fires.push(target);
  await Promise.resolve();warp(target);
  return [target,zone]
 });
 assert.equal(here,to);
 await check('play','reader',3);
 await advance(2350);await check('play','reader',3);
 await advance(51);await check('play',null,3);

 // Queue multiple honors under a film, then enter a book from its callback.
 await p.evaluate(()=>{
  startReel('arrival',()=>openBook());
  award('twins');award('ticket');award('twins')
 });
 await check('film',null,3);
 await advance(4000);await p.evaluate(()=>endReel());
 await check('library',null,3);
 await p.evaluate(()=>closeBook());await check('play','twins',4);
 await p.evaluate(()=>{pauseToggle();openPhoto();award('photo')});
 await check('photo',null,4);
 await advance(7300);await p.evaluate(()=>exitPhoto());await check('pause',null,4);
 await p.evaluate(()=>pauseToggle());await check('play','twins',4);
 await advance(3301);await check('play','ticket',5);
 await advance(3301);await check('play','photo',6);
 await advance(3301);await check('play',null,6);

 await p.emulateMedia({reducedMotion:'reduce'});
 await p.evaluate(()=>{
  document.body.dataset.motion='full';toMenu();beginSea(0,true);
  expedition.turn=8;expedition.trace=Array(8).fill(0);takePassage(0);finish()
 });
 await check('expResults',null,6);
 await advance(4500);await p.evaluate(()=>{seaExit();toMenu()});
 await check('menu','wanderer',7);
 await advance(3301);
 await p.emulateMedia({reducedMotion:'no-preference'});
 await p.evaluate(()=>award('first'));await check('menu','first',8,'awardIn');
 await p.evaluate(()=>{
  Object.defineProperty(document,'hidden',{configurable:true,value:true});
  document.dispatchEvent(new Event('visibilitychange'))
 });
 await advance(5000);await check('menu',null,8);
 await p.evaluate(()=>{delete document.hidden;document.dispatchEvent(new Event('visibilitychange'))});
 await check('menu','first',8);
 await advance(3301);await check('menu',null,8);
 assert(await p.evaluate(()=>!queuedPrize.length&&indexList(badgesKey).length===8));
 await p.evaluate(()=>{sfx=window.originalBadgeSound;delete window.originalBadgeSound;delete window.stamps});
 await p.emulateMedia({reducedMotion:null});
 await p.clock.resume();
 console.log('Eight awards replayed once each across modal screens, travel, films, visibility and reduced motion.')
}
