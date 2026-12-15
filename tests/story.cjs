// Traverse the shipping game with ordinary movement and combat. The harness never places an actor,
// changes combat resources or marks a quest as complete. It steps dialogue and the bell demos.
module.exports=async (page,shot)=>{
 console.log(await page.evaluate(()=>{
  function ok(v,why){if(!v)throw Error(why+' '+JSON.stringify({zone,mode,pos:P?.pos,enemy:B?.skin,hp:P?.hp,bhp:B?.hp,act:P?.act,at:quest?.at,id:reel?.id,duel,trace:expedition?.trace}))}
  const step=n=>{for(let i=0;i<n;i++)tick(.01)};
  const found=new Set(),cine=new Set();
  let fights=0,linesHeard=0,met=0;
  function listen(){
   if(mode==='teaching'){endTutorial();return}
   while(filmActive()){
    const old=reel;
    if(old.id)cine.add(old.id);
    const where=old.restore.zone;
    while(reel===old){
     ok(dialogues.has(reel.tag)&&$('filmLine').textContent,'line');
     ok(camera.p.every(Number.isFinite),'camera');
     filmTick(.012);cutNext();linesHeard++
    }
    if(!reel)ok(zone===where,'zone restoration')
   }
  }
  function fight(){
   listen();let n=0;
   while(mode==='play'&&!closing&&n++<19000){
    const f=warningFoe(),d=dist();
    if(rain){tick(.01);continue}
    const hazard=sigils.some(s=>s.life<.115&&rangeXZ(P.pos,s.p)<s.r+.06);
    if(P.q>=100&&B.act!=='change'&&(B.hp>170||enemies().length>1))push('ultimate');
    else if((hazard||f.unblock&&f.t<f.wind&&f.wind-f.t<.14)&&P.inv<.01)push('roll');
    else if(goldCue(f)&&!covered(f)&&P.type!=='surge')push('guard');
    else if(P.act==='idle'&&!queue&&P.pots&&P.hp<65)push('heal');
    else if(P.act==='idle'&&!queue&&d<4.5&&P.st>=70)push('special');
    else if(P.act==='idle'&&!queue&&d<2.55&&P.fire>=100)push('dawn');
    else if(!queue&&d<2.59&&P.st>=12&&(!f.unblock||f.t>=f.wind)&&(P.act==='idle'||P.act==='strike'&&P.done))push('light');
    keys={KeyW:d>2.15};tick(.01)
   }
   keys={};ok(n<19000&&P.hp>0&&B.hp===0,'duel');fights++;
   step(499);listen()
  }
  function walk(p,check=true){
   let n=0;
   while(rangeXZ(P.pos,p)>.14&&n++<3600){
    if(duel){fight();continue}
    listen();
    if(mode==='judgment'||mode==='receipt')return;
    ok(mode==='play','walking');
    freeYaw=face(P,{pos:p});keys={KeyW:true};tick(.01)
   }
   keys={};if(duel)fight();listen();
   if(mode==='judgment'||mode==='receipt')return;
   if(check)ok(n<3600,'walk '+p);
   step(24)
  }
  function meet(j,n){
   walk(npcSpot(j));interact();ok(mode==='conversation','neighbor');listen();met++;
   if(mode==='reply'){giveReply(n%2);listen()}
   if(n>=0)ok(completeLetter(n),'commission '+n);
   walk(centre(j))
  }
  function visit(j){
   walk(centre(j));ok(zone===j,'arrive '+j);
   if(mode==='judgment'){
    ok(held(13)&&zone===13&&trueDoor(),'choices on arrival');resumeTour();walk(centre(j))
   }
   if(mode==='receipt'){
    ok(held(47)&&zone===47,'second epilogue');resumeTour();walk(centre(j))
   }
   const k=lands[j][6];
   if(quest.fires.includes(j)){
    interact();ok(mode==='camp','rest');
    if(j===39){
     ok(quest.taken.includes(37),'nacre treasure');page('engrave');
     if(!found.has(j))for(const i of [1,6,9])equipJade(i);
     ok(quest.jades.length===3&&readSlot(0)?.jades.length===3,'third socket '+JSON.stringify([quest.jades,readSlot(0)?.jades,quest.taken,quest.cleared]));backPage()
    }
    while(quest.souls>=price())levelUp(quest.power>quest.level?'level':'power');
    resumeTour()
   }
   if(found.has(j))return;
   found.add(j);
   walk(scrollSpot(j));interact();
   ok(mode==='library'&&reading.index===j&&$('parchment').innerText.length>155,'scroll '+j);
   closeBook();walk(centre(j));
   if(['flask','relic','cache'].includes(k)){
    walk(loot(j));interact();ok(quest.taken.includes(j),'treasure');walk(centre(j))
   }
   if(k==='chime'){
    walk(bellSpot(j));interact();ok(mode==='tune','tune');
    const notes=bellSongs[j][2];
    answerBell((notes[0]+1)%3);answerBell((notes[0]+1)%3);
    ok(chime.help&&chime.cursor===0,'assist');notes.forEach(answerBell);
    ok(chime.won&&quest.chimes.includes(j),'bell '+j);const coins=quest.souls;
    resumeTour();interact();notes.forEach(answerBell);
    ok(quest.souls===coins,'one reward per bell');resumeTour();walk(centre(j))
   }
   if(k==='prism'){
    walk(bellSpot(j));interact();ok(mode==='prism','prism');
    for(let a=0;a<12&&!lightPanel.solved;a++){hintGlass();turnGlass(lightPanel.hint)}
    ok(lightPanel.solved&&quest.prisms.includes(j),'prism '+j);resumeTour();walk(centre(j))
   }
   if(inhabitants[j])meet(j,letters.findIndex(e=>e.isle===j));
   if(j===16){
    walk(camp(j));interact();ok(mode==='camp','eye camp');
    startHunt(3,true);fight();ok(hunt.won&&mode==='report','tide');
    huntReturn();listen();ok(mode==='camp'&&quest.tide,'tide reward');resumeTour();walk(centre(j))
   }
   ok(readSlot(saveSlot)?.papers.includes(j),'disk snapshot')
  }
  embark();listen();
  for(let j of [0,1,10,1,2,3,5,3,4,14,4,3,10,7,6,7,9,7,8,15,8,7,10,1,0,16,17,18,19,20,21,22,23,29,28,27,25,26,25,24,16,23,30,31])visit(j);
  survey();warp(10);ok(mode==='play'&&zone===10,'fast travel');
  for(let j of [10,11,12,13])visit(j);
  ok(found.size===32&&quest.seen.length===32&&quest.papers.length===32&&quest.cleared.length===21&&quest.patrols.length===5&&quest.taken.length===6,'completion');
  for(let id of ['vigil','dawn','chorus']){
   storyChoice();resolveStory(id);listen();
   ok(mode==='victory'&&quest.endings.at(-1)===id&&honors.has(id),'ending '+id)
  }
  ok(quest.endings.length===3&&cine.size===17,'main reels '+[...cine]);
  claimDive();ok(mode==='atlas'&&chartLeaf===2&&previewLand===32,'afterlight entry');
  warp(25);ok(mode==='play'&&zone===25,'sea transfer');visit(25);
  for(let j of [26,32,33,34,35,36,37,38,39,40,41,42,43,42,39,44,45,46,47])visit(j);
  ok(quest.seen.length===48&&quest.cleared.length===29&&quest.taken.length===7&&quest.prisms.length===3,'whole sea '+JSON.stringify({seen:quest.seen,cleared:quest.cleared,taken:quest.taken,prisms:quest.prisms}));
  for(let id of ['rollcall','clearpage']){
   leaveReceipt();afterScene(id);listen();
   ok(mode==='archiveEnd'&&quest.testaments.includes(id),'second epilogue '+id)
  }
  ok(cine.size===Object.keys(reels).length,'all reels '+[...cine]);
  ok(readSlot(saveSlot)?.prisms.length===3&&readSlot(saveSlot)?.testaments.length===2,'archive persisted');
  const result={fights,met,linesHeard,cine:[...cine],stats:{...stats},clock,awards:[...honors],level:quest.level,power:quest.power};
  resumeTour();toMenu();activateSlot(0);embark(true);
  ok(quest.vows.join()==='2,3,2'&&quest.tide&&quest.endings.length===3&&trueDoor(),'resume');
  for(let key of ['scrolls','history','field','people','mail']){
   openBook(key);
   for(let i=0;i<books[key].length;i++){
    if(!paperOpen(key,i)){ok(key==='people'&&i<6,'unreadable '+key+i);continue}
    openLeaf(i);ok($('parchment')?.innerText.length>77,'text '+key+' '+i);closeBook()
   }
   closeBook()
  }
  const snapshot=backupText(quest);toMenu();activateSlot(1);
  ok(!cachedKing,'independent scroll');pendingSlot=1;pendingImport=decodeJourney(snapshot);mode='verifyImport';applyImport();
  ok(readSlot(0).endings.length===3&&readSlot(1).endings.length===3,'import');
  embark(true);storyChoice();nextCycle();listen();
  ok(quest.cycle===1&&quest.seen.length===1&&quest.endings.length===3&&quest.papers.length===48&&!quest.tide&&quest.vows.every(n=>!n),'new cycle');
  ok(readSlot(0).tide&&!readSlot(1).tide&&readSlot(2)===null,'slot safety');
  return result
 }))
}
