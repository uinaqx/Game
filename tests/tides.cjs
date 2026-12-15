// The old unversioned save belongs to its original deck, even after an upgrade.
// Sample daily offers without changing the machine clock or rendering each one.
module.exports=async p=>{
 console.log(await p.evaluate(()=>{
  const check=(ok,why)=>{if(!ok)throw Error(why)};
  standard=true;beginSea(0,true);
  const old=currentRun();check(old.tideTable===2,'new table version');
  delete old.tideTable;
  Object.assign(old,{seed:20261215,turn:1,trace:[3],step:'reward'});
  writeValue(seaKey,JSON.stringify(old));resumeSea();
  check(mode==='offering'&&offerings().map(x=>x[0]).join()==='broken,seal,rest','old offers');
  takeWard(2);seaExit();resumeSea();
  check(passage().map(x=>x.tag+'-'+x.curse).join()==='1-0,2-1','old passage');
  expedition.turn=2;expedition.trace.push(1);takePassage(0);
  check(B.skin==='wyrm'&&B.maxhp===606,'old boss and HP');
  seaExit();check(currentRun().tideTable===undefined,'old table persisted');
  beginSea(1,true);const s=expedition;
  check(s.seed===dailyCode()&&s.tideTable===2,'daily record key');
  const years=[];
  for(let year=2025;year<=2028;year++){
   let count=0,repeat=0,last=-1;
   const options=new Set(),leaders=new Set(),itineraries=new Set();
   for(let t=Date.UTC(year,0,1);t<Date.UTC(year+1,0,1);t+=86400000){
    count++;s.seed=Number(new Date(t).toISOString().slice(0,10).replaceAll('-',''));
    const itinerary=[];
    for(s.turn=0;s.turn<9;s.turn++){
     const route=passage(),id=route[0].tag;
     if(!s.turn)options.add(id);
     if(s.turn===2){leaders.add(id);if(last===id)repeat++;last=id}
     itinerary.push(id)
    }
    check(new Set([itinerary[2],itinerary[5],itinerary[8]]).size===3,'boss repeat '+s.seed);
    itineraries.add(itinerary.join())
   }
   check(leaders.size===10&&options.size===5&&repeat<count*.25&&itineraries.size>count*.95,'daily diversity '+year);
   years.push([year,count,repeat,itineraries.size])
  }
  const ranges=[];
  for(const tier of [false,true]){
   standard=tier;let previous=0;
   for(const turn of [2,5,8]){
    const hp=huntBook.map((_,i)=>{
     const a=tideBoss(i,{turn,tideTable:2});
     check(a.hp===a.maxhp&&a.hp===a.ghost&&a.hp>previous,'growth '+tier+' '+turn+' '+i);
     return a.hp
    });
    previous=Math.max(...hp);ranges.push([tier,turn+1,Math.min(...hp),previous])
   }
  }
  return {years,ranges}
 }))
}
