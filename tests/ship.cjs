module.exports=async p=>{
 const clean=process.env.LEGACY_FX==='0';
 console.log(await p.evaluate(async clean=>{
  function ok(value,label){if(!value)throw Error(label)}
  const missing=[...stationPrint,...trackList.map(t=>t[3]),...Object.keys(reels),...Array.from({length:16},(_,i)=>'beast'+i)].filter(id=>!prints[id]);
  ok(!missing.length,'prints '+missing);
  for(const id of Object.keys(prints)){
   const picture=new Image();picture.src=printUrl(id);await picture.decode();ok(picture.naturalWidth>240,'print '+id)
  }
  ok(assetNotices.length===6&&assetNotices.every(v=>v[0]&&v[1].length>200),'embedded licenses');
  ok(dialogues.size===218&&Object.keys(translations.lines).length===218,'voice and translation totals');
  for(const [id,row] of dialogues)ok(sounds[id]&&translations.lines[id]&&translations.cast[row[2]],'missing voice or translation '+id);
  ok(trackList.length===11&&trackList.every(([id])=>sounds[id]),'missing score');
  ok(Object.values(books).flat().length===113&&distinctions.length===44,'shelf and achievement totals');
  ok(lands.length===stationPrint.length&&lands.length===books.scrolls.length,'scrolls');
  ok(Object.keys(reels).length===24&&panoramas.length===12,'camera coverage');
  ok(huntBook.length===10&&huntBadge.length===10&&eclipseRoster.length===10,'hunt data');
  ok(Object.keys(seats).length===19,'coastal encounters');
  for(let [id,data] of Object.entries(reels)){
   ok(data[3].length===data[4].length&&data[3].every(c=>dialogues.has(c)&&sounds[c]),'scene '+id);
   ok(sounds[data[5]],'score '+id)
  }
  for(const [name,k] of Object.entries(tideKin)){
   for(let id of [k.rush,...k.order,...(k.late||[])])ok(acts[id]?.length>=6,'attack '+name+' '+id)
  }
  ok(!clean===legacySFX&&oldFX===!clean,'default pack');togglePack();togglePack();
  ok(!clean===legacySFX&&Object.keys(sounds).filter(k=>k.startsWith('fx_')).length===(clean?0:9),'switch pack');
  ok(new Set(distinctions.map(v=>v[0])).size===distinctions.length,'duplicate medals');
  for(let [id,,title,icon] of distinctions)ok(title&&etchings[icon],'achievement '+id);
  ok(Object.keys(books).every(k=>shelfNames[k]),'library tabs');
  for(const [key,list] of Object.entries(books))for(let i=0;i<list.length;i++)ok(prints[paperArt(key,i)],'missing art '+key+' '+i);
  openKing();quest.endings=['dawn'];quest.prisms=[34,41,44];quest.cleared=[4,8,13,20,27,30,36,43,47];
  for(let i=0;i<lands.length;i++){
   ok(landmarks[i],'landmark '+i);
   ok(routeBetween(0,i).at(-1)===i,'unreachable '+i)
  }
  for(let [n,guide] of shoals.entries()){
   ok(books.voyages[n][1].startsWith(guide[0]),'legend '+n);
   chartArrival(n);ok(paperOpen('voyages',n),'unlock '+n)
  }
  ok(honors.has('seaguide')&&harborCount()===10,'shoals');
  const old=readSlot(0),state=backupText(old);
  for(let [key,value] of Object.entries({at:898,fires:[99],power:-1,cycle:999,level:7.3,stats:{hits:-1},papers:[-1],vows:{},chimes:[4],prisms:[3],bonus:['nonsense'],taken:[2],patrols:[18],loss:{n:1,pos:[null,2,1]}})){
   if(key==='vows')continue;
   ok(decodeJourney(JSON.stringify({...old,[key]:value}))===null,'malformed save '+key)
  }
  ok(!decodeJourney('x'.repeat(132000))&&!decodeJourney('[]')&&!decodeJourney('not a save'),'invalid data');
  ok(decodeJourney('\uFEFF'+state).at===0,'BOM');
  ok(gl.getError()===0&&!gl.isContextLost(),'WebGL');
  return {assets:Object.keys(sounds).length,dialogue:dialogues.size,plates:Object.keys(prints).length,book:books.scrolls.length,chapters:Object.values(books).reduce((n,v)=>n+v.length,0),achievements:distinctions.length}
 },clean))
}
