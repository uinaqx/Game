// Real atlas inputs, chart/album pin sharing, and all aspect-ratio layouts.
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const initial=p.viewportSize(),press=button=>p.keyboard.press(button);
 const state=()=>p.evaluate(()=>[mode,chartLeaf,previewLand,chartLayer,quest.pin]);
 const image=async name=>{
  await p.evaluate(async()=>{await document.fonts.ready;await $('chartImage').decode()});
  await shot(name)
 };
 await p.evaluate(()=>{
  toMenu();openKing();stopVoice();
  // Looking back along the bridge used to put the next stop over the health bar.
  const before=camera.yaw,goal=centre(activePath()[1]);
  for(const side of [-1,1]){
   camera.yaw=atan2(P.pos[0]-goal[0],P.pos[2]-goal[2])+side*1.73;
   navTime=0;renderHUD();
   const label=$('trailNames').querySelector('.goal')?.getBoundingClientRect();
   const bar=$('lifeRail').getBoundingClientRect(),note=$('journey').getBoundingClientRect();
   if(!label||label.left<bar.right||note.width&&label.right>note.left)throw Error('Travel marker collides with HUD');
   if((label.left+label.width/2-innerWidth/2)*side<=0)throw Error('Travel marker points the wrong way')
  }
  camera.yaw=before;navTime=0;survey();render()
 });
 assert.deepEqual(await state(),['atlas',0,0,0,-1]);
 await press('w');assert.equal((await state())[2],1);
 await p.locator('[data-isle="4"] .namePlate').click();
 await press('t');assert.equal((await state())[4],4);
 await press('c');assert.equal((await state())[2],0);
 await press('g');assert.equal((await state())[2],4);
 await p.locator('#pinButton').click();assert.equal((await state())[4],-1);
 await press('q');assert.equal((await state())[1],2);
 await p.locator('[data-isle="47"] .namePlate').click();
 await press('t');assert.equal((await state())[4],-1);
 assert.equal(await p.locator('#pinButton').isDisabled(),true);
 assert.match(await p.locator('#routeRead').textContent(),/结局/);
 await press('v');assert.equal((await state())[0],'panorama');
 await press('Tab');assert.deepEqual(await state(),['atlas',2,47,0,-1]);
 await p.locator('[data-chart-leaf="1"]').click();
 await p.locator('[data-chart-layer="3"]').click();
 await p.locator('[data-isle="22"] .namePlate').click();
 assert.match(await p.locator('#chartNote').textContent(),/巡星鳐/);
 await p.locator('#pinButton').click();
 assert.deepEqual(await state(),['atlas',1,22,3,22]);
 await p.locator('#chartHelp').click();
 assert.equal(await p.locator('#chartGuide').isVisible(),true);
 await p.evaluate(()=>usePad(true));assert.equal(await p.locator('.chartPad').isVisible(),true);
 await press('Escape');assert.equal(await p.locator('#chartGuide').isVisible(),false);
 await press('Tab');
 await p.evaluate(()=>{openBook('fauna');FieldGuide.choose(2);FieldGuide.pin();closeBook();survey()});
 await press('g');assert.deepEqual(await state(),['atlas',0,7,0,7]);

 for(const [width,height,leaf,isle,layer] of [[960,540,0,0,0],[1280,720,1,22,3],[1024,768,2,47,0],[800,600,1,25,0],[1920,800,0,4,0],[800,464,2,34,2],[640,360,2,47,1],[560,315,1,22,3]]){
  await p.setViewportSize({width,height});
  const errors=await p.evaluate(async([leaf,isle,layer])=>{
   await document.fonts.ready;
   const misses=[];
   const bounds=el=>el.getBoundingClientRect(),sheet=bounds($('sheet'));
   const overlaps=(a,b)=>a.left+1<b.right&&a.top+1<b.bottom&&a.right-1>b.left&&a.bottom-1>b.top;
   const check=el=>{
    const r=bounds(el);
    if(el.scrollHeight>el.clientHeight+3||el.scrollWidth>el.clientWidth+3||r.x<sheet.x-2||r.y<sheet.y-2||r.right>sheet.right+2||r.bottom>sheet.bottom+2)
     misses.push([previewLand,el.id||el.className])
   };
   for(const num of [0,1,2]){
    chartLeaf=num;chartLayer=0;inspectLand([0,16,32][num]);
    for(let k of chartIslands()){
     inspectLand(k);
     for(const el of $('atlas').querySelectorAll('.coast,.chartInfo,button,#chartTitle,#chartText,#routeRead'))check(el)
    }
    const pins=[...document.querySelectorAll('.atoll')];
    for(const pin of pins){
     const label=bounds(pin.querySelector('text'));
     for(const q of pins){
      if(q!==pin&&overlaps(label,bounds(q.querySelector('text'))))misses.push(['name',pin.id,q.id]);
      if(overlaps(label,bounds(q.querySelector('.badgeFace'))))misses.push(['pin',pin.id,q.id])
     }
     for(const el of [pin.querySelector('text'),pin.querySelector('.badgeFace')]){
      const r=bounds(el);
      if(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2)?.closest('.atoll')!==pin)misses.push(['covered',pin.id])
     }
    }
   }
   chartLeaf=leaf;chartLayer=layer;inspectLand(isle);
   for(const el of $('atlas').querySelectorAll('button')){
    const r=bounds(el);
    if(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2)?.closest('button')!==el)misses.push(['covered',el.id||el.textContent])
   }
   chartHelp(true);check($('chartGuide'));chartHelp(false);
   return misses
  },[leaf,isle,layer]);
  assert.deepEqual(errors,[],'Chart '+width+'x'+height+' '+JSON.stringify(errors.slice(0,8)));
  await image('atlas-'+width+'x'+height)
 }
 await p.setViewportSize(initial);
 await p.evaluate(()=>{
  chartLayer=0;quest.fires=firePlaces();quest.seen=lands.map((_,i)=>i);quest.cleared=[4,8,13,20,27,30,36,43];
  quest.prisms=[34,41,44];quest.endings=['dawn'];quest.loss={pos:centre(18),n:73};
  chartLeaf=1;inspectLand(31);duel=true;drawChart()
 });
 await press('r');assert.equal((await state())[0],'atlas');
 await p.evaluate(()=>{duel=false;drawChart()});
 assert.equal(await p.locator('.mapLoss').count(),1);
 await press('r');assert.deepEqual(await p.evaluate(()=>[mode,zone]),['play',31]);
 await p.evaluate(()=>{toMenu()});
 console.log('Map inputs, habitat tracking, route locks, panorama, combat travel, loss and eight layouts passed')
};
