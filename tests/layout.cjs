// Check all common screen geometries for unreachable or clipped controls.
module.exports=async(p,shot)=>{
 const anomalies=[];
 for(let [width,height] of [[800,464],[1024,768],[1280,720],[1440,900],[1920,810],[2560,1440]]){
  await p.setViewportSize({width,height});
  const alerts=await p.evaluate(async()=>{
   await document.fonts.ready;
   const results=[];
   function check(id){
    const m=mode==='menu'?$('home'):$('sheet'),bounds=m.getBoundingClientRect();
    const scroll=m.scrollHeight-m.clientHeight;
    if(m.id!=='home'&&(scroll>6||m.scrollWidth>m.clientWidth+5))results.push([id,'sheet',Math.round(scroll),m.scrollWidth-m.clientWidth]);
    if(bounds.x<-.5||bounds.y<-.5||bounds.right>innerWidth+1||bounds.bottom>innerHeight+1)results.push([id,'out']);
    let clipped=new Set();
    for(const el of m.querySelectorAll('button:not([hidden]),.coast,.subline,.leaves,.practiceCard,#library aside, .decisions, .practiceCard b, .practiceCard p')){
     const box=el.getBoundingClientRect();if(!box.width)continue;
     const hint=el.id||el.textContent.trim().slice(0,7);
     if(el.clientWidth>0&&el.scrollWidth>el.clientWidth+7||m.id!=='home'&&el.clientHeight>0&&el.scrollHeight>el.clientHeight+4)clipped.add(hint);
     if(Math.floor(box.left)<bounds.left-4||box.right>bounds.right+4||!scroll&&(box.top<bounds.top-3||box.bottom>bounds.bottom+3))clipped.add(hint+' →outside')
    }
    if(clipped.size)results.push([id,'text',...[...clipped].slice(0,4)])
   }
   function see(name){mode=name;uiMode();check(name)}
   toMenu();check('menu');
   for(let n of ['help','settings','comfort','bindings','slots','hunts','voyage','classroom'])see(n);
   for(let j=0;j<manualTitles.length;j++){helpChapter=j;see('help')}
   openKing();
   Object.assign(quest,{seen:lands.map((_,i)=>i),fires:firePlaces(),vows:[3,3,2],taken:[5,9,14,15,21,28,37],
      cleared:[4,8,13,20,27,30,36,43,47],writ:true,prisms:[34,41,44],chimes:[19,22,26],endings:['dawn','vigil','chorus'],papers:lands.map((_,i)=>i),testaments:['rollcall','clearpage']});
   for(let n of ['pause','camp','engrave','judgment','victory','receipt','archiveEnd','teaching','atlas'])see(n);
   chartLeaf=2;inspectLand(47);check('archiveAtlas');
   zone=44;newGlass();check('prism');zone=1;
   resumeTour();openBook();
   for(const tab of categories()){
    changeShelf(tab);check(tab);
    if(reading.max>1){changeLeaf(reading.max-1);check(tab+'Last')}
   }
   if($('library'))closeBook();
   toMenu();beginSea(0,true);check('sail');seaExit();writeValue(seaKey,null);toMenu();
   return results
  });
  console.log(width,height,JSON.stringify(alerts));
  if(alerts.length)anomalies.push(...alerts);
  if(width===1280){
   await shot('titleNine');
   for(const n of ['help','classroom','viewer','camp','attacks']){
    await p.evaluate(n=>{if(n==='attacks'){helpChapter=3;mode='help';uiMode()}else if(n==='viewer'){toMenu();openGallery()}else if(n==='camp'){openKing(true);mode='camp';uiMode()}else{mode=n;uiMode()}},n);
    await shot('lay'+n)
   }
  }
 }
 if(process.env.STRICT_UI==='1'&&anomalies.length)throw Error('Layout anomalies: '+JSON.stringify(anomalies.slice(0,6)))
}
