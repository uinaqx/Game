// Nine real battles without altering actors or simulating victory flags.
module.exports=async(p,shot)=>{
 await require('./pilot.cjs')(p);
 console.log(await p.evaluate(()=>{
  function ok(v,msg){if(!v)throw Error(msg+' '+JSON.stringify([mode,expedition,results]))}
  const results=[];
  for(const difficulty of [false,true]){
   standard=difficulty;beginSea(1);
   for(let n=1;n<=9;n++){
    ok(mode==='sail','sail');
    const route=passage();let pick=route.length===1||route[1].curse===1||expedition.hp<73?0:1;
    takePassage(pick);const old=results.length;
    let values=pilot();results.push([n,route[pick].name,...values]);
    if(n===9){ok(mode==='expResults'&&expedition.result==='won','clear');break}
    ok(mode==='offering','survive '+n+' stats '+JSON.stringify(results[old]));
    const offers=offerings();
    let useful=offers.findIndex(w=>['drain','spirit','echo','might','life'].includes(w[0]));
    if(expedition.hp<70&&offers[useful]?.[0]!=='life')useful=2;
    takeWard(Math.max(0,useful));
    if(n===4){const state=JSON.stringify(passage());seaExit();resumeSea();ok(state===JSON.stringify(passage()),'saved')}
   }
   seaExit()
  }
  return results
 }))
}
