module.exports=async(p,shot)=>{
 const err=[];p.on('pageerror',e=>err.push(e.message));
 await p.evaluate(()=>window.requestAnimationFrame=()=>1);await p.waitForTimeout(130);
 await p.evaluate(()=>{window.check=(v,m)=>{if(!v)throw Error(m)};window.sim=n=>{for(let i=0;i<Math.round(n*120);i++)tick(1/120);render();updateHud();check(gl.getError()===0,'WebGL')};startGame();toMenu();openKing();toMenu();sim(.2)});
 await shot('home');
 await p.getByText('雾海猎场',{exact:true}).click();
 await p.evaluate(()=>{window.first=readValue(saveKey);window.second=readValue(kingKey);render()});await shot('shelf');
 await p.locator('#tides button').nth(3).click();
 await p.evaluate(async()=>{await decoded;check(Object.keys(samples).filter(k=>k.startsWith('fx_')).length===9,'all recordings');opening=0;B.wait=10;cameraStep(0,true);P.pos[2]=2.8;sim(.39)});
 await shot('watcher');
 await p.evaluate(()=>{B.hp=B.maxhp*.44;checkBoss();sim(1.756)});await shot('watcher2');
 await p.evaluate(()=>{B.hp=0;defeat(B);sim(3);check(mode==='report'&&hunt.won,'clear screen')});await shot('report');
 await p.keyboard.press('Escape');await p.keyboard.press('Escape');
 await p.evaluate(()=>{
  check(mode==='menu'&&first===readValue(saveKey)&&second===readValue(kingKey),'independent encounters');
  for(let i=0;i<huntBook.length;i++){
   startHunt(i);sim(2.5);pauseToggle();check(mode==='pause','pause');retryHunt();
   P.hp=0;vanish(P);sim(3.3);check(mode==='report'&&!hunt.won,'defeat');huntReturn();backPage();
  }
  check(first===readValue(saveKey)&&second===readValue(kingKey),'save after loss');
  openKing(true);P.pos=camp(zone);interact();check(mode==='camp'&&!document.body.innerText.includes('挑战 · 溟海之眼'),'locked side fight');
  quest.taken=[5,9];bonus=['wind','flask'];quest.souls=234;quest.level=3;quest.power=1;remember();uiMode();render()
 });await shot('campOffer');
 await p.getByText('挑战 · 溟海之眼',{exact:true}).click();
 await p.evaluate(()=>{
  check(hunt.owner&&P.hp===152&&P.pots===4,'kingdom bonuses');P.hp=0;vanish(P);sim(3.4);huntReturn();
  check(quest.souls===234&&!quest.tide&&mode==='camp','no death penalty');
  startHunt(3,true);B.hp=0;defeat(B);sim(3.3);retryHunt();B.hp=0;defeat(B);sim(3.3);huntReturn();
  check(quest.souls===614&&quest.tide&&first===readValue(saveKey),'unique reward');
  toMenu();openKing(true);P.hp=11;P.pos[0]=5;push('heal');sim(.77);check(P.hp===78,'persist +16');toMenu();
  page('settings');render()
 });await shot('settings');
 console.log('9 decoded recordings. 10 hunt retries, isolated saves, defeat, campaign unlock, single award, persistence and healing passed.');
 if(err.length)throw Error(err.join(' / '))
}
