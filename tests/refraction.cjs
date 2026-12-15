module.exports=async(p,shot)=>{
 console.log(await p.evaluate(()=>{
  openKing();let branches=0,solutions=[];
  if(routeBetween(0,32).length)throw Error('postgame unlocked too soon');
  quest.cleared=[4,8,13];quest.endings=['vigil'];quest.narrative=true;
  if(routeBetween(0,32).at(-1)!==32||routeBetween(0,36).length||routeBetween(32,47).length)throw Error('postgame gates');
  for(let plan of Object.values(refractions)){
   let count=0;
   for(let k=0;k<2**plan.prisms.length;k++){
    let v=plan.prisms.map((_,i)=>+!!(k&1<<i));
    if(traceRay(plan,v).cause==='lit')count++;
    branches++
   }
   if(!count||traceRay(plan,plan.prisms.map(p=>p[2])).cause!=='lit')throw Error(plan.name+' cannot solve');
   solutions.push(count)
  }
  survey();switchChart();switchChart();inspectLand(47);render();return {branches,solutions}
 }));
 await shot('sunkenChart');await p.keyboard.press('Tab');
 for(const i of [34,41,44]){
  await p.evaluate(i=>{
   if(i===44)quest.cleared.push(36,43);
   zone=i;P.pos=bellSpot(i);prepareFoe();interact();render();
   if(mode!=='prism')throw Error('glass room '+[i,mode])
  },i);
  if(i===34){
   await p.keyboard.press('1');await p.keyboard.press('Backspace');await p.keyboard.press('h');
   if(!await p.evaluate(()=>lightPanel.hint>=0&&lightPanel.turns===0))throw Error('hint')
  }
  await shot('mirror'+i);
  const answer=await p.evaluate(()=>lightPanel.def.wrong.map((v,i)=>v?i:-1).filter(x=>x>=0));
  for(let id of answer){
   await p.locator('#turn'+id).click();
   if(await p.evaluate(()=>lightPanel.solved))break
  }
  await p.evaluate(i=>{
   if(!lightPanel.solved||!quest.prisms.includes(i)||!readSlot(0).prisms.includes(i))throw Error('reflection '+i)
  },i);
  if(i===44)await shot('litMirror');
  await p.keyboard.press('Enter');
  await p.evaluate(()=>{
   if(mode!=='play')throw Error('leave panel '+mode);
   const prior=quest.souls;interact();
   for(let j=0;j<12&&!lightPanel.solved;j++){hintGlass();turnGlass(lightPanel.hint)}
   if(!lightPanel.solved||quest.souls!==prior)throw Error('duplicate prize');
   resumeTour()
  })
 }
 await p.evaluate(()=>{
  if(routeBetween(26,47).at(-1)!==47)throw Error('postgame route');
  toMenu();page('hunts');render()
 });
 await shot('tenHunts');
 await p.evaluate(()=>{openKing();quest.taken=[37];quest.cleared.push(36,43);quest.testaments=['rollcall'];P.pos=camp(0);interact();page('engrave');for(let k of [9,10,11])equipJade(k);if(quest.jades.length!==3)throw Error('slots');wearRobe(4);render()});
 await shot('twelveSeals')
}
