// Follow the player's three mutually exclusive replies through two New Games.
// Verify a backup, another slot and a pre-expansion save independently.
const assert=require('node:assert/strict');
module.exports=async (p,shot)=>{
 console.log('new game archives',await p.evaluate(()=>{
  const ok=(v,s)=>{if(!v)throw Error(s)};
  const count=(q,k)=>books[k].filter((_,n)=>paperOpen(k,n,q)).length;
  openKing();showReels=false;
  const virgin=JSON.parse(JSON.stringify(quest));
  const old=decodeJourney(JSON.stringify(virgin));
  ok(old&&count(old,'people')===0&&count(old,'mail')===0,'pre-expansion');
  const bad=decodeJourney(JSON.stringify({...virgin,boundLeaves:{people:-1,field:'one',mail:2**books.mail.length}}));
  ok(bad&&Object.keys(bad.boundLeaves).length===0,'invalid masks');
  const write=writeValue,states=[];
  writeValue=(k,v)=>{if(k===kingKey)states.push(decodeJourney(v));return write(k,v)};
  function start(){
   states.length=0;nextCycle();if(filmActive())endReel();
   ok(states.length>0&&states.every(q=>q&&q.cycle===quest.cycle&&q.power===3&&q.boundLeaves.people),'intermediate save');
   ok(quest.cleared.length===0&&quest.patrols.length===0&&!quest.writ&&!quest.testaments.length&&!quest.prisms.length,'no world flags');
   ok(!quest.vows.some(Boolean)&&!quest.taken.length&&!quest.bonus.length&&!quest.jades.length&&quest.souls===0,'no rewards');
   ok(quest.level===2&&quest.power===3&&quest.spent===5&&quest.papers.length===1&&quest.look===1,'inherited stats');
   ok(P.fire===50&&P.q===0&&P.maxhp===138&&P.pots===3,'no hidden inherited bonuses');
   return readSlot(saveSlot)
  }
  try{
   Object.assign(quest,{vows:[2,3,2],endings:['dawn','vigil'],testaments:['rollcall'],writ:true,
    level:2,power:3,spent:5,souls:999,papers:[36],look:1,prisms:[34,41,44],taken:[5,37],jades:[3],cleared:[4,8,13,36,43,47]});
   const q=start();
   ok(q.cycle===1&&count(q,'people')===6&&count(q,'mail')===16&&count(q,'field')>=6,'first archive');
   ok(!paperOpen('people',1,q)&&paperOpen('people',0,q)&&!paperOpen('people',10,q),'unseen alternatives locked');
   Object.assign(quest,{vows:[3,2,3],testaments:['clearpage'],endings:['vigil','dawn','chorus']});
   const again=start(),back=decodeJourney(backupText(again));
   ok(back.cycle===2&&count(back,'people')===11&&count(back,'mail')===16&&count(back,'field')>=6,'second archive');
   activateSlot(1);openKing();ok(!count(quest,'people')&&!count(quest,'mail'),'separate volume');
   activateSlot(0);openKing(true);ok(count(quest,'people')===11,'recover saved volume');
   const values=[];
   for(const initial of [0,7,12,58]){
    arrive(0);quest.narrative=false;quest.vows=[0,0,2];P.q=initial;P.pos=watches[0].spot.slice();
    ok(detectPatrol()&&P.q===Math.max(12,initial),'letter patrol '+initial);values.push(P.q)
   }
   return {afterwords:count(back,'people'),mail:count(back,'mail'),values}
  }finally{writeValue=write}
 }));
 await p.evaluate(()=>{toMenu();openBook('info')});await p.locator('#termsView').click();
 const n=await p.evaluate(()=>assetNotices.length);assert.equal(n,6);
 for(const [width,height] of [[560,315],[960,540],[1280,720],[1024,768]]){
  await p.setViewportSize({width,height});
  for(let j=0;j<n;j++)await p.evaluate(async j=>{
   await document.fonts.ready;
   const b=document.querySelector('[data-notice="'+j+'"]');b.click();
   const view=$('folioCredits'),a=view.getBoundingClientRect(),root=$('noticeList');
   if(view.textContent!==assetNotices[j][1]||view.textContent.length<200||view.scrollTop!==0)throw Error('notice '+j);
   if(view.scrollWidth>view.clientWidth+1||root.scrollWidth>root.clientWidth+1||a.bottom>innerHeight+1||a.height<40)throw Error('clipping '+JSON.stringify([innerWidth,innerHeight,a,root.scrollWidth,root.clientWidth,view.scrollWidth,view.clientWidth]));
  },j)
 }
 await p.keyboard.press('PageDown');
 await p.waitForFunction(()=>$('folioCredits').scrollTop>0);
 await p.keyboard.press('Escape');
 assert.equal(await p.evaluate(()=>mode==='library'&&!$('noticeList')&&opts[selected]?.id==='termsView'),true);
 await p.keyboard.press('Escape');assert.equal(await p.evaluate(()=>mode),'menu');
 console.log('Six offline licenses, paging, back and focus passed')
}
