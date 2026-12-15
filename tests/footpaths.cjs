// Exercise the same KeyW, movement, collision, activation and tracking path as
// exploration. Spawn only at each test's start. No position writes in transit.
// ALL_FOOTPATHS=1 includes all ordered endpoints with alternating walk/sprint.
module.exports=async page=>{
 console.log('footpaths',await page.evaluate(exhaustive=>{
  const check=(ok,label)=>{if(!ok)throw Error(label+' '+JSON.stringify({zone,pos:P.pos,pin:quest.pin,mode,notice}))};
  openKing();stopVoice();showReels=false;
  const at=lands.map((_,i)=>i),fires=firePlaces(),cleared=at.filter(i=>lands[i][5]>=0||reinforcements[i]||seats[i]);
  const dt=.01,step=8.67*dt;
  let walks=0,locks=0,interactions=0,turns=0,steps=0,highest=0,longest=0;
  function complete(){
   Object.assign(quest,{at:0,seen:at.slice(),cleared:cleared.slice(),fires:fires.slice(),patrols:watches.map(x=>x.n),
    writ:true,endings:['dawn'],chimes:[19,22,26],prisms:[34,41,44],pin:-1,narrative:false})
  }
  function start(i,pin=-1){
   zone=i;P.pos=centre(i);duel=false;mode='play';prepareFoe();quest.pin=pin;keys={KeyW:true};P.windRush=0;notice='';noticeT=0
  }
  function aim(point){freeYaw=face(P,{pos:point})}
  function walk(target,arrivals=true){
   const before=P.pos.slice();
   if(target)aim(target);
   updateHero(dt);if(arrivals)tour(dt);steps++;
   highest=Math.max(highest,Math.abs(P.pos[1]-before[1]));
   longest=Math.max(longest,rangeXZ(P.pos,before));
   check(mode==='play'&&!duel&&P.pos.every(Number.isFinite),'unexpected interruption');
  }
  const onShore=i=>zone===i&&rangeXZ(P.pos,lands[i])<lands[i][3]-.9;
  function approach(point,span){
   let n=0;
   while(rangeXZ(P.pos,point)>.12&&n++<(span+9)/step)walk(point);
   check(rangeXZ(P.pos,point)<=.12,'blocked on approach to '+point)
  }

  // Both halves of each seal are required. A sealed span may have a short
  // walkable lip, but it must neither change zones nor slip into a route.
  const gates=[
   [[10,11],[14,12],[15,12],'cleared',[4,8],'王印'],
   [[23,30],'cleared',[20,27],'通行符'],[[30,31],'cleared',[30],'天鸾'],
   [[26,32],'endings',['dawn'],'结局'],
   [[35,36],[34,36],[37,36],'prisms',[34],'玻璃窑'],[[42,43],'prisms',[41],'螺钿坊'],
   [[39,44],'cleared',[36,43],'证词'],[[38,45],[44,45],'prisms',[44],'漏天桥']
  ];
  for(const row of gates){
   const [property,parts,clue]=row.slice(-3);
   for(const [a,b] of row.slice(0,-3))for(const key of parts){
    complete();quest[property]=quest[property].filter(x=>x!==key);
    if(b===44)quest.prisms=[34,41];
    start(a);
    check(isLocked(a,b)&&!routeBetween(a,b).length&&!routeBetween(b,a).length,'gate graph '+[a,b,key]);
    check(chartBlock(b).includes(clue),'atlas clue '+[a,b,key]);
    // Bypass encounter dispatch only for the sealed approach. Some locks
    // deliberately sit on the same island as a still undefeated guardian.
    for(let n=0;n<(lands[a][3]+8)/step;n++)walk(lands[b],false);
    const d=rangeXZ(P.pos,lands[a]);
    check(zone===a&&d>lands[a][3]-1&&d<lands[a][3]+2&&notice.includes(clue),'gate collision '+[a,b,key]);
    locks++
   }
  }

  // An arrival fulfils tracking on discovery, on foot after a previous visit,
  // or by warping. Only the initial discovery may create a camp.
  complete();quest.fires=[0];quest.seen=[0];start(0,1);
  approach(lands[1],rangeXZ(lands[0],lands[1]));
  check(quest.pin===-1&&quest.seen.join()==='0,1'&&quest.fires.join()==='0,1'&&quest.at===1,'discovery');
  start(0,1);survey();warp(1);
  check(zone===1&&mode==='play'&&quest.pin===-1&&readSlot(saveSlot).pin===-1,'tracked warp');
  complete();
  for(const road of roads)for(const [a,b] of [[road.i,road.j],[road.j,road.i]]){
   start(a,b);
   check(!isLocked(road.i,road.j)&&routeBetween(a,b).join()===[a,b].join(),'open span '+[a,b]);
   const label='crossing '+[a,b];
   let changed=0,n=0;
   while(rangeXZ(P.pos,lands[b])>.12&&n++<(road.L+9)/step){
    const prev=zone;
    walk(lands[b]);
    if(prev!==zone){
     changed++;
     check(zone===b&&!onShore(b)&&quest.pin===b&&trailAim()?.id===b,'last span midpoint '+label);
     check(markers().includes('◆ '+lands[b][4]),'missing arrival marker '+label)
    }
    if(!onShore(b))check(quest.pin===b,'pin dropped early '+label)
   }
   check(changed===1&&onShore(b)&&rangeXZ(P.pos,lands[b])<=.12,label);
   check(quest.pin===-1&&readSlot(saveSlot).pin===-1&&quest.at===0&&quest.fires.length===fires.length,'revisit '+label);
   walks++
  }
  check(walks===130&&highest<.12&&longest<.17,'step discontinuity '+[walks,highest,longest]);
  for(const i of at){
   const points=[[scrollSpot(i),'拾取手札']];
   if(fires.includes(i))points.push([camp(i),'在余火旁休息']);
   if(inhabitants[i])points.push([npcSpot(i),'交谈 · '+inhabitants[i][1]]);
   if(chartRelics[i])points.push([loot(i),'拾取遗物']);
   if(bellSongs[i])points.push([bellSpot(i),'听钟']);
   if(refractions[i])points.push([bellSpot(i),'折光引路']);
   if(i===13||i===47)points.push([centre(i),i===13?'重听王钟':'重写收据']);
   for(const [point,label] of points){
    start(i);approach(point,8);
    check(zone===i&&nearby()===label,'interaction '+i+' '+label+' got '+nearby());interactions++
   }
  }

  // Follow the marker at the HUD refresh rate, not an ideal line between
  // centres. Previously 0 -> 16 -> 17 steered straight into the guard rail.
  let routes=0;
  for(const a of at)for(const b of at){
   if(a===b)continue;
   const q=routeBetween(a,b);
   check(q.length>1,'unreachable '+[a,b]);
   if(!exhaustive&&q.length!==3)continue;
   start(a,b);routes++;
   if(q.length===3)turns++;
   const sprint=exhaustive&&(a+b)%2;
   keys.ShiftLeft=!!sprint;
   let length=0;
   for(let k=1;k<q.length;k++)length+=rangeXZ(lands[q[k-1]],lands[q[k]]);
   const label='route '+q.join('>');
   let touched=0,changes=0;
   for(let n=0;n<(length*1.18+24)/(sprint?12.3*dt:step)&&!onShore(b);n++){
    if(n%10===0){
     const guide=trailAim();
     check(guide&&Number.isFinite(guide.distance),'missing compass '+label);aim(guide.point)
    }
    const prev=zone;
    walk();
    if(prev!==zone){
     changes++;
     check(touched===changes-1&&zone===q[changes]&&trailAim()?.id===zone,'premature turn '+label)
    }
    if(touched<changes&&onShore(zone)){
     touched=changes;
     const next=q[changes+1];
     if(next!==undefined)check(quest.pin===b&&trailAim()?.id===next&&markers().includes('◆ '+lands[next][4]),'turn on shore '+label)
    }
   }
   check(touched===q.length-1&&onShore(b)&&quest.pin===-1,label)
  }
  // A player may choose the southern witness first without pinning it.
  // At the midpoint the active zone changes to 43 before the fight begins.
  // Keep the destination until that witness is actually won.
  let southFirst=0;
  for(const north of [false,true]){
   complete();
   quest.cleared=quest.cleared.filter(i=>![36,43,47].includes(i));
   quest.prisms=north?[34,41]:[41];
   start(42);
   check(defaultGoal()===43,'south-first departure');
   const length=rangeXZ(lands[42],lands[43]);
   for(let n=0;n<length/step&&!onShore(43);n++){
    if(n%10===0){
     const guide=trailAim();
     check(guide?.id===43,'south-first route reversed toward '+guide?.id);
     aim(guide.point)
    }
    walk()
   }
   check(onShore(43)&&defaultGoal()===43,'south-first arrival');
   quest.cleared.push(43);
   check(defaultGoal()===(north?36:34)&&trailAim()?.id===42,'return to northern witness');southFirst++
  }
  check(locks===18&&turns===212&&interactions===91&&routes===(exhaustive?2256:212),'coverage '+[locks,turns,interactions,routes]);
  keys={};
  return {walks,locks,turns,routes,interactions,southFirst,steps,maxRise:highest,maxStride:longest}
 },process.env.ALL_FOOTPATHS==='1'))
}
