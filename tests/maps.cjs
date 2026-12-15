module.exports=async(p,shot)=>{
 await p.evaluate(()=>{
  openKing();quest.fires=firePlaces();quest.seen=lands.map((_,i)=>i);quest.cleared=[4,8,20,27,30];quest.pin=31;survey();render()
 });
 await shot('chartNorth');
 await p.evaluate(()=>{switchChart();inspectLand(31)});
 await shot('chartSouth');
 console.log(await p.evaluate(()=>{
  if(routeBetween(31,13).at(-1)!==13)throw Error('connected');
  warp(31);if(zone!==31||mode!=='play')throw Error('warp');
  survey();overflight();if(surveyT<32)throw Error('wrong chart');
  for(let i=0;i<8;i++)nextVista();
  overflight();survey();toMenu();pendingSlot=saveSlot;page('slots');render();return [mode,chartLeaf,saveSlot]
 }));
 await shot('slots');
 await p.evaluate(()=>{toMenu();page('hunts');render()});await shot('huntlist')
}
