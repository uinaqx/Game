// Run with tests/run.cjs. The pilot uses only mapped steering and boost.
module.exports=async(p,shot)=>{
 const shotAt=async name=>{
  await p.evaluate(async()=>{
   await document.fonts.ready;
   await Promise.all(Array.from(document.querySelectorAll('#sheet img'),img=>img.decode()));
   for(const id of ['sheet','flightBoard','flightRoutes','flightPreview','flightBrief','flightReport','flightPause']){
    const el=document.getElementById(id);
    if(!el||!el.offsetHeight)continue;
    if(el.scrollWidth>el.clientWidth+2||el.scrollHeight>el.clientHeight+2)throw Error(id+' overflow '+[el.scrollWidth,el.clientWidth,el.scrollHeight,el.clientHeight]);
   }
  });
  await shot('courier-'+name)
 };
 await p.evaluate(()=>{
  openKing();quest.souls=191;remember();toMenu();
  startGame();toMenu();
  window.postCheck={
   before:[...Array.from({length:3},(_,i)=>savePath(i)),saveKey,seaKey,'ashmoon.slot','ashmoon.std'].map(v=>[v,readValue(v)]),
   ok(cond,label){if(!cond)throw Error(label+' '+JSON.stringify([mode,zone,courier?.t,courier?.step,courier?.rank]))},
   // The same centre positions that the sight displays, including moving rings.
   pilot(until=Infinity,hz=60,hold=true,stopAtPost=false){
    const q=courier;
    const press=(k,val)=>keys[bindings[k]||k]=val;
    for(let f=0;f<hz*155&&mode==='courierRace'&&q.t<until&&(!stopAtPost||!q.done);f++){
     const g=q.r.gates[q.step],goal=g?.targets.at(-1);
     const [x,y]=goal?FlightPost.target(goal,q.t):[0,0];
     const dx=x-q.x-q.vx*.055,dy=y-q.y-q.vy*.055;
     press('KeyD',dx>.11);press('KeyA',dx<-.11);press('KeyW',dy>.11);press('KeyS',dy<-.11);press('ShiftLeft',hold);
     FlightPost.advance(1/hz);
    }
    keys={};
    return [q.r.name,q.r.count,q.hits,q.cores,q.winds,q.t,q.points,q.rank,q.trace.length]
   }
  };
  postCheck.ok($('menu').textContent.includes('飞鸦急递'),'menu');
  [...$('menu').children].find(x=>x.textContent==='飞鸦急递').click();render()
 });
 await shotAt('manifest');
 await p.keyboard.press('ArrowDown');
 await p.keyboard.press('Enter');
 await p.evaluate(()=>postCheck.ok(mode==='courierBrief'&&document.querySelector('#flightBrief h2').textContent===FlightPost.manifest()[1].name,'keyboard route'));
 await p.keyboard.press('Escape');
 await p.keyboard.press('ArrowUp');
 await p.keyboard.press('Enter');
 await shotAt('brief');
 await p.keyboard.press('Enter');
 await p.evaluate(()=>{
  const {ok}=postCheck;ok(mode==='courierRace'&&P.skin==='courier'&&!quest,'start');
  const routes=FlightPost.manifest(),used=new Set();
  for(const r of routes){
   for(let i=1;i<r.ids.length;i++){
    const a=r.ids[i-1],b=r.ids[i];ok(roads.some(v=>v.i===a&&v.j===b||v.i===b&&v.j===a),'road '+[a,b]);
    if(!r.special)used.add([a,b].sort().join('-'))
   }
   for(let s=0;s<r.length;s+=.37){
    const b=FlightPost.axisAt(r,s);ok([b.x,b.y,b.z,b.yaw,b.rise].every(Number.isFinite),'route finite');
    const c=FlightPost.axisAt(r,s+.02);ok(Math.abs(Math.hypot(c.x-b.x,c.z-b.z)-.02)<.0002,'constant arc length')
   }
  }
  ok(used.size===65&&new Set(routes.slice(0,-1).flatMap(r=>r.ids)).size===48,'full map');
  FlightPost.advance(2.47);frame(100);ok(!courier.ready,'countdown');saveProgress()
 });
 await p.keyboard.down('w');await p.keyboard.down('d');
 await p.evaluate(()=>{FlightPost.advance(.27);postCheck.ok(courier.x>1&&courier.y>.82,'real WASD')});
 await p.keyboard.up('w');await p.keyboard.up('d');await p.keyboard.press('Escape');
 await p.evaluate(()=>{
  const t=courier.t;FlightPost.advance(18);postCheck.ok(mode==='courierPause'&&courier.t===t,'pause');
 });
 await p.keyboard.press('Enter');
 await p.evaluate(()=>{window.dispatchEvent(new Event('blur'));postCheck.ok(mode==='courierPause','blur pause');window.dispatchEvent(new Event('focus'))});
 await p.keyboard.press('Tab');await p.keyboard.press('Enter');
 await p.evaluate(()=>{postCheck.ok(mode==='courierRace'&&courier.t===0,'retry');postCheck.pilot(1.02);courierFrame(0)});
 await shotAt('flight');
 console.log('first',await p.evaluate(()=>{
  const row=postCheck.pilot(Infinity,60,true,true);
  postCheck.ok(courier.done&&courier.arrived,'reached the post');
  courierFrame(.16);postCheck.ok(courier.packet&&P.mats.mail,'in flight');
  courierFrame(1.08);postCheck.ok(courier.stamped&&!P.mats.mail&&hypot(...sub(courier.packet,courier.slot))<.001,'in slot');
  FlightPost.advance(1);
  postCheck.ok(mode==='courierResult'&&courier.rank===3&&courier.saved&&honors.has('rook'),'delivery '+row);
  render();return row
 }));
 await shotAt('award');
 console.log('routes',await p.evaluate(()=>{
  const {ok,pilot}=postCheck,rows=[],r=courier.r,one=readValue(r.key);
  FlightPost.begin();pilot(.63);keys={KeyD:true};FlightPost.advance(.32);keys={};courierFrame(0);
  ok(ghosts.length===1&&ghosts[0].skin==='courier'&&!$('flightChase').hidden,'fastest ghost');
  const g=courier.prior.trace,n=Math.floor(courier.t*20)*3;ok(g[n]>0,'sample');
  const target=FlightPost.axisAt(r,courier.blue*r.length);
  ok(rangeXZ([target.x,0,target.z],courier.ghost.pos)<.02,'playback coordinates');
  FlightPost.pause();FlightPost.toggleGhost();FlightPost.resume();courierFrame(0);ok(!ghosts.length&&$('flightChase').hidden,'hide ghost');
  FlightPost.pause();FlightPost.toggleGhost();FlightPost.retry();FlightPost.advance(90);
  ok(mode==='courierResult'&&!courier.rank&&readValue(r.key)===one,'idle failure, preserve record');
  const fixed=hz=>{
   FlightPost.begin();
   for(let i=0;i<7*hz;i++){
    keys={KeyA:i>=4*hz&&i<4.5*hz,KeyD:i>=5*hz&&i<6*hz,ShiftLeft:i<5*hz};
    FlightPost.advance(1/hz)
   }
   keys={};return JSON.stringify([courier.trace,courier.splits,courier.energy,courier.t])
  };
  ok(fixed(30)===fixed(120),'frame rate independent recording');
  FlightPost.begin(true);pilot();ok(mode==='courierResult'&&courier.rank>0&&readValue(r.key)===one,'practice unranked');
  FlightPost.begin();const initial=courier.prior.ms;const slower=pilot(Infinity,30,false);
  ok(courier.rank>0&&FlightPost.best(r).ms===initial&&JSON.stringify(FlightPost.best(r).trace)===JSON.stringify(courier.prior.trace),'keep fastest '+slower);
  const old=bindings;bindings={...bindings,KeyD:'KeyJ',KeyJ:'KeyD'};
  for(const route of FlightPost.manifest().slice(1)){
   FlightPost.brief(route.i);FlightPost.begin();
   const record=pilot(Infinity,route.i%2?60:30);rows.push(record);
   ok(mode==='courierResult'&&courier.rank===3&&courier.saved,'gold '+record);
   ok($('sheet').scrollHeight<=$('sheet').clientHeight+1,'result height '+route.name);
   ok($('sheet').scrollWidth<=$('sheet').clientWidth+1,'result width '+route.name);
   ok(readValue(route.key).length<131072,'desktop save budget');
  }
  bindings=old;
  ok(honors.has('plume'),'gold all');
  const route=courier.r,key=route.key,saved=readValue(key),bad=JSON.parse(saved);bad.trace[3]=null;writeValue(key,JSON.stringify(bad));
  ok(!FlightPost.best(route),'invalid ghost');writeValue(key,saved);
  FlightPost.list();ok(courier===null&&mode==='courier'&&P.skin==='hero','restore menu');
  FlightPost.brief(1);FlightPost.begin();FlightPost.advance(2.5);
  const prior=navigator.getGamepads;
  let pad={connected:true,axes:[-.8,-.6,0,0],buttons:Array.from({length:18},(_,i)=>({pressed:i===7,value:i===7?1:0}))};
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>pad?[pad]:[]});gamepad();FlightPost.advance(.31);
  ok(isPad&&courier.x<-.9&&courier.y>.55&&courier.boost,'gamepad flight');
  pad.axes=[0,0,0,0];pad.buttons[7]={pressed:false,value:0};pad.buttons[2]={pressed:true,value:1};gamepad();FlightPost.advance(.17);
  ok(!courier.boost&&courier.brake,'gamepad brake');
  pad.buttons[9]={pressed:true,value:1};gamepad();ok(mode==='courierPause','gamepad pause');
  pad.buttons[9]={pressed:false,value:0};pad.buttons[0]={pressed:true,value:1};gamepad();ok(mode==='courierRace','gamepad resume');
  pad=null;gamepad();ok(mode==='courierPause','gamepad detach');
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:prior});
  FlightPost.leave();usePad(false);render();ok(!courier&&mode==='menu'&&P.skin==='hero'&&$('flightHUD').hidden,'exit');
  for(const [k,v] of postCheck.before)ok(readValue(k)===v,'isolated '+k);
  const Calendar=window.Date,paths=new Set();
  let today=Calendar.UTC(new Calendar().getUTCFullYear()+1,0,1);
  try{
   window.Date=class extends Calendar{
    constructor(...args){super(...(args.length?args:[today]))}
   };
   for(let i=0;i<366;i++,today+=86400000){
    const daily=FlightPost.manifest().at(-1);
    ok(daily.id===dayKey()&&daily.ids.length===8&&new Set(daily.ids).size===8,'daily '+dayKey());
    ok(!FlightPost.best(daily),'previous date ghost');
    paths.add(daily.ids.join(','));
    for(let j=1;j<daily.ids.length;j++){
     const a=daily.ids[j-1],b=daily.ids[j];
     ok(roads.some(v=>v.i===a&&v.j===b||v.i===b&&v.j===a),'daily route '+dayKey())
    }
   }
   ok(paths.size>160,'route variety '+paths.size);
  }finally{window.Date=Calendar;FlightPost.manifest()}
  return rows
 }));
}
