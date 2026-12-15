// Isolated fixtures exercise the longest localized labels in both shelves and
// the route confirmation. A real idle defeat checks retry and record isolation.
module.exports=async(p,shot)=>{
 const initial=p.viewportSize(),issues=[];
 const viewports=[[560,315],[800,464],[800,496],[1024,768],[1280,720],[1920,810],[2560,1440]];
 const saved=await p.evaluate(()=>{
  toMenu();page('hunts');
  const ids=[...eclipseRoster.keys(),'route','circuit'],bag=ids.map(id=>[eclipseKey(true,id),readValue(eclipseKey(true,id))]);
  const sample={time:98.68,rank:3};
  for(const [key] of bag)writeValue(key,JSON.stringify(key.endsWith('.route')?Array.from({length:9},()=>sample):key.endsWith('.circuit')?{time:889.97,rank:29}:sample));
  window.eclipseLayout=(name)=>{
   const sheet=$('sheet'),bounds=sheet.getBoundingClientRect(),errors=[];
   const dh=sheet.scrollHeight-sheet.clientHeight,dw=sheet.scrollWidth-sheet.clientWidth;
   if(dh>3||dw>3)errors.push([name,'scroll',dh,dw]);
   for(const b of sheet.querySelectorAll('button')){
    const rect=b.getBoundingClientRect();
    if(rect.bottom>bounds.bottom+3||rect.right>bounds.right+3||b.scrollWidth>b.clientWidth+4||b.scrollHeight>b.clientHeight+4)
     errors.push([name,b.textContent.slice(0,12),rect.bottom-bounds.bottom,b.scrollWidth-b.clientWidth])
   }
   return errors
  };
  return bag
 });
 for(const [width,height] of viewports){
  await p.setViewportSize({width,height});
  const alerts=await p.evaluate(()=>{
   eclipsePane=eclipsePrompt=false;uiMode();const a=eclipseLayout('normal');
   eclipseSelect(true);eclipseTier=true;uiMode();a.push(...eclipseLayout('eclipse'));
   eclipseSeriesPrompt(true);a.push(...eclipseLayout('reset'));
   navBack();if(!eclipsePane||eclipsePrompt||eclipseRoute().length!==9)throw Error('cancel reset');
   return a
  });
  if(alerts.length)issues.push([width,height,alerts]);
  if(width===800&&height===496)await shot('eclipse-continued')
 }
 await p.evaluate(()=>{
  startEclipse(9,eclipseRoute());for(let j=0;j<143;j++)tick(.01);
  pauseToggle();if(mode!=='pause'||!hunt.eclipse)throw Error('pause')
 });
 for(const [width,height] of viewports){
  await p.setViewportSize({width,height});
  const alerts=await p.evaluate(()=>eclipseLayout('pause'));
  if(alerts.length)issues.push([width,height,alerts])
 }
 await p.evaluate(()=>{
  pauseToggle();
  for(let j=0;j<4100&&mode==='play';j++)tick(.01);
  if(mode!=='report'||hunt.won||eclipseRoute().length!==9||eclipseRecord(9).time!==98.68)throw Error('loss overwritten a record');
 });
 for(const [width,height] of viewports){
  await p.setViewportSize({width,height});
  const alerts=await p.evaluate(()=>eclipseLayout('defeat'));
  if(alerts.length)issues.push([width,height,alerts])
 }
 await p.setViewportSize(initial);
 await p.evaluate(saved=>{
  confirmAction();
  if(mode!=='play'||hunt.i!==9||P.hp!==100||hunt.rite.wounds||hunt.route.length!==9)throw Error('retry after defeat');
  pauseToggle();huntReturn();
  eclipseSeriesPrompt(true);select(1,false);confirmAction();
  if(mode!=='play'||hunt.i!==0||eclipseRoute().length)throw Error('route reset');
  pauseToggle();huntReturn();navBack();navBack();
  for(const [key,previous] of saved)writeValue(key,previous)
 },saved);
 if(issues.length)throw Error(JSON.stringify(issues));
 console.log('Eclipse menu, route restore, retry and record isolation passed',viewports)
}
