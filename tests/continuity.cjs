// Run with tests/run.cjs so that campaign and hunt records live in an isolated browser profile.
module.exports=async p=>{
 console.log('continuity',await p.evaluate(()=>{
  let checks=0;
  const check=(ok,why)=>{if(!ok)throw Error(why+' '+JSON.stringify({mode,zone,tag:speechTag}));checks++};
  const closeScene=()=>{if(filmActive())endReel()};
  const countLeaves=()=>books.people.filter((_,i)=>paperOpen('people',i)).length;
  const medal=id=>distinctions.find(row=>row[0]===id)[2];

  // Locked films should identify the decision, not a distant island used for its camera.
  const previous=[...recordings];recordings.clear();
  openBook('screen');
  for(const [id,clue] of Object.entries({dawn:'王钟',vigil:'王钟',chorus:'王钟',abyss:'余火',rollcall:'收据',clearpage:'收据'})){
   const page=Math.floor(Object.keys(reels).indexOf(id)/5);
   if(page!==reading.page)changeLeaf(page-reading.page);
   const tile=document.querySelector('[data-reel="'+id+'"]');
   check(tile?.getAttribute('aria-disabled')==='true'&&tile.textContent.includes(clue),'reel '+id)
  }
  closeBook();previous.forEach(id=>recordings.add(id));
  check(medal('hunter').includes('同一难度')&&medal('deepHunt').includes('十位'),'hunt difficulties');
  check(medal('legacy').includes('南海')&&medal('ticket').includes('两半'),'regional medals');
  check(landmarks[6].includes(lands[6][4])&&landmarks[18].includes(chartRelics[5]),'island and lamp names');
  check(letters[2].echo.includes('妹妹')&&letters[2].echo.includes('今夜'),'wedding before decision');
  check(books.scrolls[23].some(t=>t.includes('下个月办喜事')),'wedding chronology');
  check(fieldClue(3).includes('余火')&&fieldClue(13).includes('据点')&&fieldClue(11).includes('猎场'),'field unlocks');

  // One half-pass from each guardian. Either order must be playable.
  for(const [first,last] of [[20,27],[27,20]]){
   openKing();
   check(isLocked(23,30)&&gateNeed(23,30).includes('两半'),'pass gate');
   for(const island of [first,last]){
    zone=island;prepareFoe();duel=true;afterDuel();
    check(notice.includes(island===first?'半张':'已集齐')&&isLocked(23,30)===(island===first),'pass '+island)
   }
  }
  // Commission bonuses apply to both replies, never to an unfulfilled request or a standalone hunt.
  for(const state of [0,1,2,3]){
   openKing();quest.vows=[state,state,state];quest.taken=[5,9];quest.bonus=['flask','wind'];
   arrive(0);
   const valid=()=>P.fire===(state>1?70:50)&&P.q===(state>1?12:0)&&P.pots===4&&P.hp===(state>1?122:110);
   check(valid(),'journey '+state);
   P.pos=camp(0);interact();startHunt(3,true);check(hunt?.owner&&valid(),'eye '+state);
   P.fire=P.q=0;retryHunt();check(valid(),'eye retry '+state);
   huntReturn();resumeTour();
   P.q=0;P.pos=watches[1].spot.slice();
   check(detectPatrol()&&P.q===(state>1?12:0),'bridge '+state)
  }
  startHunt(3);check(!hunt.owner&&P.fire===50&&P.q===0&&P.pots===3,'independent hunt');

  // Defeating the king only opens the choice. Revisiting it may reverse the sky.
  openKing();quest.narrative=true;quest.cleared.push(13);storyChoice();resumeTour();
  check(weatherVector(true)[3]===0,'deferred choice at dusk');
  quest.writ=true;quest.chimes=[19,22,26];
  for(const id of ['vigil','dawn','vigil','chorus']){
   storyChoice();resolveStory(id);
   const light=Number(id!=='vigil');
   check(weatherVector(true)[3]===light,'film light '+id);
   closeScene();resumeTour();
   check(weatherVector(true)[3]===light&&quest.endings.at(-1)===id,'journey light '+id)
  }
  quest.seen.push(32);zone=40;
  check(nextDive()===41&&!landmarks[41].includes('第二份'),'southern evidence first');
  quest.prisms.push(41);
  check(nextDive()===43&&!deepLock(42,43)&&!!deepLock(34,36),'independent witnesses');
  quest.cleared.push(43);check(nextDive()===34,'return to northern witness');
  quest.cleared.push(36,47);quest.vows=[2,3,2];
  for(const id of ['rollcall','clearpage']){leaveReceipt();afterScene(id);closeScene()}
  check(countLeaves()===8,'one reply per household');
  nextCycle();closeScene();
  check(!royalDaybreak()&&countLeaves()===8&&quest.vows.every(n=>!n),'new cycle keeps pages only');
  check(paperOpen('people',9,readSlot(saveSlot))&&!completeLetter(2),'saved coda without rewards');
  quest.vows=[3,2,3];check(countLeaves()===11,'opposite replies complete the collection');

  // Fix the draw, not the speakers. Exercise 33 boss entries across the full long voyage.
  const priorRoute=readValue(seaKey);
  toMenu();beginSea(2,true);expedition.seed=20261215;
  const seen=new Set();
  for(let turn=2;turn<99;turn+=3){
   expedition.turn=turn;mode='sail';const {boss,name}=passage()[0];
   stopVoice();takePassage(0);
   check(dialogues.get(speechTag)?.[2]===name.split(' · ').at(-1),'voyage '+(turn+1)+' '+name);
   seen.add(boss)
  }
  check(seen.size===10,'all boss voices');
  expedition.result='won';toMenu();writeValue(seaKey,priorRoute);
  return {checks,bosses:seen.size}
 }))
}
