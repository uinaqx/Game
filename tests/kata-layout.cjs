// Verify overlays at common desktop sizes. Resizing only measures DOM layout.
module.exports=async p=>{
 const old=p.viewportSize();
 const saved=await p.evaluate(()=>{
  const prev=[readValue('ashmoon.lessons'),readValue('ashmoon.advancedLessons'),isPad];
  writeValue('ashmoon.lessons',63);writeValue('ashmoon.advancedLessons',7);
  toMenu();page('classroom');return prev
 });
 const conflicts=[];
 for(const [width,height] of [[560,315],[800,496],[960,540],[1280,720],[1366,768],[1920,1080],[1280,1024],[2560,1080]]){
  await p.setViewportSize({width,height});
  const shape=await p.evaluate(()=>{
   if(drill)leaveStudy();
   const sheet=$('sheet'),overlap=[];
   if($('lessons').childElementCount!==9)throw Error('missing lessons');
   const scroll=sheet.scrollHeight-sheet.clientHeight;
   for(const pad of [false,true]){
    isPad=pad;page('help');manualOpen(3);
    const area=sheet.querySelector('.manualText');
    if(!['卷雪','落雁','照影','定潮',pad?'RB':bound('KeyJ')].every(s=>area.innerText.includes(s)))throw Error('manual text');
    const end=sheet.querySelector('footer').getBoundingClientRect().bottom;
    if(end>sheet.getBoundingClientRect().bottom+1)overlap.push(['guide',pad?'gamepad':'keyboard']);
    backPage()
   }
   isPad=false;
   startStudy(6);P.stance=1;B.ink=3;hitChain=4;chainDeadline=elapsed+2;
   P.weave={stance:1,until:elapsed+.6};attackEnemy('cut');B.t=B.wind-.1;updateHud();
   const boxes=['health','chainDisplay','kataDisplay','lessonTag','pauseTag','tele','inkStrip','bossName','finisher','moves'];
   function rect(id){
    if(id!=='bossName')return $(id).getBoundingClientRect();
    const range=document.createRange();range.selectNodeContents($(id));return range.getBoundingClientRect()
   }
   for(const [n,name] of boxes.entries())for(const other of boxes.slice(n+1)){
    const a=rect(name),b=rect(other);
    if(Math.min(a.right,b.right)-Math.max(a.left,b.left)>2&&Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top)>2)overlap.push([name,other])
   }
   return {scroll,overlap}
  });
  console.log(width,height,'classroom scroll',shape.scroll,'guide/HUD overlaps',shape.overlap);
  if(shape.scroll>1||shape.overlap.length)conflicts.push([width,height,shape.scroll,shape.overlap])
 }
 await p.setViewportSize(old);
 await p.evaluate(([base,advanced,pad])=>{
  writeValue('ashmoon.lessons',base);writeValue('ashmoon.advancedLessons',advanced);isPad=pad;leaveStudy();toMenu()
 },saved);
 if(conflicts.length)throw Error('HUD overlaps '+JSON.stringify(conflicts))
}
