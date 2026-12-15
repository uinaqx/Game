// Optional extended run. The test fixes only the seed and difficulty at departure.
// From the first onward, fights use the standard input policy, including healing,
// dodging and parrying. No actor, resource, clock or victory flag is overridden.
module.exports=async p=>{
 await require('./pilot.cjs')(p);
 const seed=Number(process.env.TIDE_SEED||20261215);
 for(const tier of [false,true]){
  await p.evaluate(({tier,seed})=>{
   standard=tier;beginSea(2,true);expedition.seed=seed;rememberSea();seaExit();resumeSea();
   if(expedition.tideTable!==2||expedition.seed!==seed||expedition.turn!==0)throw Error('bad departure')
  },{tier,seed});
  for(let group=0;group<11;group++){
   const report=await p.evaluate(()=>{
    const rows=[];
    for(let k=0;k<9;k++){
     const {turn,hp}=expedition,choice=passage()[0],before=expedition.clock;
     takePassage(0);
     const maxhp=roster.reduce((n,a)=>n+a.maxhp,0),fight=pilot({limit:42000});
     const draft=mode==='offering'?offerings():[];
     let pick=-1;
     for(const key of ['drain','spirit','echo','might','life','haze','alloy','wind','paper','flask','swell','foam','broken','leap','seal','gold','fill']){
      pick=draft.findIndex(o=>o[0]===key);if(pick>=0)break
     }
     if(draft.length&&expedition.hp<70&&draft[pick]?.[0]!=='life')pick=2;
     rows.push([turn+1,choice.name,maxhp,hp,fight[2],fight[4],Math.round(clock-before),draft[pick]?.[0]]);
     if(mode==='expResults')break;
     if(mode!=='offering'||pick<0)throw Error('missing reward '+JSON.stringify(rows));
     takeWard(pick);
     if(currentRun()?.turn!==turn+1)throw Error('bad checkpoint '+JSON.stringify(rows))
    }
    return {mode,score:expedition.score,turn:expedition.turn,rows,result:expedition.result,medal:honors.has('horizon'),checkpoint:!!currentRun()}
   });
   console.log(JSON.stringify({tier,seed,group,report}));
   if(group===10){
    if(report.mode!=='expResults'||report.result!=='won'||!report.medal||report.checkpoint)throw Error('incomplete voyage')
   }else if(report.mode!=='sail'||!report.checkpoint)throw Error('interrupted voyage');
   if(report.turn!==(group+1)*9)throw Error('unexpected tide')
  }
  await p.evaluate(()=>seaExit())
 }
}
