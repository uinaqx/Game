// Exercise both directions on every setting and verify a temporary controls peek never
// changes persisted preferences. Geometry is read from the actual rendered DOM.
module.exports=async (p,shot)=>{
 const check=require('node:assert/strict'),previous=p.viewportSize(),errors=[];
 const samples=process.env.FULL_SHOTS==='1';
 for(const [width,height] of [[800,450],[800,600],[1024,768],[1366,768],[1920,800],[1920,1080],[3840,2160]]){
  await p.setViewportSize({width,height});
  let report=await p.evaluate(async()=>{
   const bad=[];
   function test(label){
    const el=$('sheet'),cols=el.querySelectorAll('#options span, #options button, #keyRows button, #slotActions button, .menuBtn, #giftRow small');
    if(el.scrollHeight>el.clientHeight+2||el.scrollWidth>el.clientWidth+2)bad.push([label,'overrun',el.scrollHeight-el.clientHeight,el.scrollWidth-el.clientWidth]);
    const b=el.getBoundingClientRect();
    for(const c of cols){
     const r=c.getBoundingClientRect();
     if(r.left<b.left-1||r.right>b.right+1||r.top<b.top-1||r.bottom>b.bottom+1||
        c.scrollWidth>c.clientWidth+3||c.scrollHeight>c.clientHeight+4)bad.push([label,c.textContent.slice(0,10),r.x,r.y,r.width]);
    }
   }
   toMenu();document.body.dataset.motion='low';await document.fonts.ready;
   for(let label of ['settings','comfort','bindings','slots']){
    mode=label;uiMode();test(label)
   }
   toMenu();openKing();toMenu();page('slots');test('used');
   toMenu();openKing();pauseToggle();test('pause');
   pauseToggle();quest.narrative=true;P.pos=watches[0].spot.slice();tour(.01);pauseToggle();test('bridge pause');
   toMenu();startGame(false);mode='gift';uiMode();test('gift');mode='pause';uiMode();test('trial pause');toMenu();
   return bad
  });
  if(report.length)errors.push([width,height,report]);
  if(width===1366){
   for(let id of ['settings','comfort','bindings','slots','pause','gift']){
    if(!samples&&!['settings','comfort'].includes(id))continue;
    await p.evaluate(id=>{toMenu();if(id==='pause')openKing();if(id==='gift')startGame(false);page(id)},id);
    await shot('ui-'+id)
   }
  }
 }
 console.log('geometry',JSON.stringify(errors));
 await p.setViewportSize(previous);
 await p.evaluate(()=>{toMenu();page('settings')});
 let query=id=>p.locator('#'+id).textContent();
 check.equal(await query('qual'),await p.evaluate(()=>lightweight?'兼容':['流畅','精细','极致'][quality]));
 const q=await query('qual');
 await p.keyboard.press('e');check.notEqual(await query('qual'),q);
 await p.keyboard.press('q');check.equal(await query('qual'),q);
 const knob=p.locator('#shafts'),a=await query('shafts');
 await knob.click({position:{x:3,y:5}});check.notEqual(await query('shafts'),a);
 await knob.click();check.equal(await query('shafts'),a);
 const results=await p.evaluate(()=>{
  const checks=[],bad=[];
  const pad={connected:true,axes:[0,0,0,0],buttons:Array.from({length:18},()=>({value:0,pressed:false}))};
  window.testPad=pad;
  Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
  function tap(i){
   pad.buttons[i].pressed=true;gamepad();pad.buttons[i].pressed=false;gamepad()
  }
  function tryPage(extra){
   showOptions(extra?'comfort':'settings');
   const items=extra?extraRows:menuRows;
   for(const [,id] of items){
    if(id==='fs'||id==='showKeys')continue;
    const b=$(id);select(opts.indexOf(b),false);
    if(id==='vol'&&volume===.74){volumeTo(.8);optionsText()}
    const old=b.textContent;
    tap(5);const mid=b.textContent;
    tap(4);const back=b.textContent;
    if(old!==back||(mid===old&&!(id==='packFX'&&!oldFX)))bad.push([id,old,mid,back]);
    checks.push(id)
   }
  }
  tryPage(false);tryPage(true);
  toMenu();openKing();usePad(false);
  return {checks:checks.length,bad}
 });
 console.log(results);
 check.deepEqual(results.bad,[]);
 const old=await p.evaluate(()=>readValue('ashmoon.uiStyle'));
 await p.keyboard.down('F1');check.equal(await p.evaluate(()=>document.body.dataset.hud),'0');
 await p.keyboard.up('F1');check.equal(await p.evaluate(()=>document.body.dataset.hud),'1');
 check.equal(await p.evaluate(()=>readValue('ashmoon.uiStyle')),old);
 check(await p.evaluate(()=>{
  testPad.buttons[10].pressed=true;gamepad();const one=detailVisible();
  testPad.buttons[10].pressed=false;gamepad();
  return one&&!detailVisible()
 }));
 check.deepEqual(errors,[])
}
