// Simulated W3C standard controller. The browser's native devices are never polled by this fixture.
async function withStandardPad(page,run){
 await page.evaluate(async()=>{
  await document.fonts.ready;
  const style=document.createElement('style');
  style.textContent='*{transition:none!important;animation:none!important;scroll-behavior:auto!important}';
  document.head.append(style);
  const original=Object.getOwnPropertyDescriptor(navigator,'getGamepads');
  const previous={isPad,prevButtons,stick,axisR};
  if(typeof padOwner!=='undefined')Object.assign(previous,{padOwner,padNeutral,padBlur});
  const makePad=index=>({id:'QA standard '+index,index,mapping:'standard',connected:true,
   axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,value:0}))});
  const pad=makePad(0),slots=[pad];
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>slots});
  function poll(...down){
   pad.buttons.forEach((button,i)=>{button.pressed=down.includes(i);button.value=+button.pressed});
   gamepad()
  }
  function tap(...down){poll(...down);poll()}
  function check(ok,why){if(!ok)throw Error(why+' ('+mode+', focus '+selected+')')}
  function at(name){check(mode===name,'Expected '+name)}
  window.padQA={makePad,slots,pad,poll,tap,at,check,restore(){
   style.remove();
   if(original)Object.defineProperty(navigator,'getGamepads',original);
   else delete navigator.getGamepads;
   // run.cjs may run a second controller fixture in this same browser tab.
   ({prevButtons,stick,axisR}=previous);
   if('padOwner' in previous)({padOwner,padNeutral,padBlur}=previous);
   usePad(previous.isPad);delete window.padQA
  }};
  toMenu();poll();poll()
 });
 try{await run()}finally{await page.evaluate(()=>window.padQA?.restore())}
}

module.exports=async page=>withStandardPad(page,async()=>{
 const count=await page.evaluate(async()=>{
  const {tap,poll,check,at}=padQA;
  let visits=0;
  // Learn the directional graph by walking it. Never set selected, call select(), or click a target.
  // Each step either follows a known path or discovers an edge, up to four per control.
  function walk(label){
   const target=opts.findIndex(b=>typeof label==='string'?b.textContent.trim()===label:label(b));
   check(target>=0,'Missing '+label);
   const edges=opts.map(()=>new Map());
   const dirs=[13,15,12,14];
   for(let attempt=0;selected!==target&&attempt<opts.length*4;attempt++){
    const frontier=[[selected,[]]],seen=new Set([selected]);
    let path;
    search:for(const [i,route] of frontier){
     const here=opts[i].getBoundingClientRect(),dest=opts[target].getBoundingClientRect();
     const score=d=>[here.top-dest.top,dest.top-here.top,here.left-dest.left,dest.left-here.left][d-12];
     for(const d of dirs.slice().sort((a,b)=>score(b)-score(a))){
      const next=edges[i].get(d);
      if(next===undefined){path=route.concat(d);break search}
      if(!seen.has(next)){seen.add(next);frontier.push([next,route.concat(d)])}
     }
    }
    check(path,'Unreachable '+label);
    for(const d of path){
     const from=selected;tap(d);edges[from].set(d,selected);
     if(selected===target)break
    }
   }
   check(selected===target&&opts[selected].classList.contains('sel')&&!opts[selected].disabled,'Bad focus '+label);
   const b=opts[selected],r=b.getBoundingClientRect();
   check(b.contains(document.elementFromPoint(r.left+r.width/2,r.top+r.height/2)),'Hidden focus '+label);
   visits++
  }
  function open(label,name){walk(label);tap(0);at(name)}
  function back(name){tap(1);at(name)}
  at('menu');poll(13);const row=selected;
  for(let i=0;i<4;i++)poll(13);
  check(row!==0&&selected===row,'Held D-pad repeated');poll();

  open('游戏设置','settings');open('操作与辅助','comfort');back('settings');
  open('键位配置','bindings');tap(0);check(!!capturingCode,'Capture did not start');
  back('bindings');check(!capturingCode,'Capture not cancelled');back('settings');back('menu');
  open(b=>b.id==='guideHome','help');tap(5);check(helpChapter===1,'Next manual page');
  tap(4);check(helpChapter===0,'Previous manual page');back('menu');

  open('藏卷阁','library');open(b=>b.dataset.reel==='arrival','film');
  tap(9);check(reel.paused,'Pause replay');tap(9);check(!reel.paused,'Resume replay');
  const first=reel.index;poll(0);poll(0);poll();check(reel.index===first+1,'Replay advanced twice');
  back('library');check(opts[selected].dataset.reel==='arrival','Lost gallery focus');back('menu');

  open('飞鸦急递','courier');open(b=>b.matches('.paRoute'),'courierBrief');
  open('慢飞练习','courierRace');poll(10);check(explainKeys,'Flight controls missing');poll();
  tap(9);at('courierPause');open('飞行指南','courierPause');
  check(!!$('postLeaf'),'Missing flight guide');back('courierPause');
  check(!$('postLeaf')&&opts[selected].textContent.trim()==='飞行指南','Guide return focus');
  back('courierRace');tap(9);open('返回主菜单','menu');

  open('习武场','classroom');open(b=>b.closest('#lessons'),'play');
  check(!!drill,'No exercise');tap(9);at('pause');
  open('返回习武场','classroom');back('menu');

  tap(0);if(filmActive())tap(1);at('play');check(!!quest,'Missing journey');
  poll(10);check(explainKeys,'Controls missing');poll();check(!explainKeys,'Controls stuck');
  tap(8);await Promise.resolve();at('atlas');tap(5);check(chartLeaf===1,'Wrong atlas page');tap(4);
  open(b=>b.id==='chartHelp','atlas');check(!$('chartGuide').hidden,'Missing legend');tap(0);
  check($('chartGuide').hidden,'Legend not dismissed');tap(8);at('play');
  tap(9);at('pause');open('旅人手记','library');tap(5);
  check(reading.tab==='scrolls','Wrong shelf');tap(7);check(reading.page===1,'Next leaf');
  tap(6);check(reading.page===0,'Previous leaf');back('pause');
  open('留影模式','photo');tap(11);check(lens.grid,'Viewfinder grid');back('pause');
  open('返回主菜单','menu');
  return visits
 });
 console.log('Simulated standard pad reached',count,'targets via D-pad and A')
});
module.exports.withStandardPad=withStandardPad;
