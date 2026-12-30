/** Replay measured digital inputs on the exported canvas with a fixed 10 Hz clock.
 * The only game state this reads is the public local save. It never calls game
 * actions, loads an instrumented .pck, or touches the player's position.
 */
const assert=require('node:assert/strict');
const variants={
  course:{key:'direct',where:'roofs',touch:false},
  waitCourse:{key:'delayed',where:'roofs',touch:false},
  keyRace:{key:'trial',where:'',touch:false},
  touchRace:{key:'trial',where:'',touch:true}
};

async function install(context,which,data){
  const {key,touch}=variants[which];
  const run=data[key];
  assert.ok(run.tape.length>300&&run.tape.every(keys=>/^[WASDJ]*$/.test(keys)));
  await context.addInitScript(({touch,run})=>{
    const origin=performance.now(),fingers=new Map();
    let frame=0,step=0,jumps=0,held='',active=false,finished=false;
    Object.defineProperty(performance,'now',{configurable:true,value:()=>origin+frame*100});
    const canvas=()=>document.getElementById('game');
    function contact(type,identifier,x,y){
      const node=canvas();
      const hand=new Touch({identifier,target:node,clientX:x,clientY:y,pageX:x,pageY:y,
        screenX:x,screenY:y,radiusX:5,radiusY:5,force:1});
      if(type==='touchend')fingers.delete(identifier);
      else fingers.set(identifier,hand);
      const list=Array.from(fingers.values());
      node.dispatchEvent(new TouchEvent(type,{bubbles:true,cancelable:true,touches:list,
        targetTouches:list,changedTouches:[hand]}));
    }
    function key(code,letter,on,modifier=false){
      canvas().dispatchEvent(new KeyboardEvent(on?'keydown':'keyup',{
        key:letter,code,shiftKey:modifier,repeat:false,bubbles:true,cancelable:true}));
    }
    function keys(next){
      for(const k of ['F','W','A','S','D','J']){
        const on=next.includes(k);
        if(on===held.includes(k))continue;
        key(k==='F'?'ShiftLeft':k==='J'?'Space':'Key'+k,
          k==='F'?'Shift':k==='J'?' ':k,on,next.includes('F'));
      }
    }
    function thumbs(next){
      if(!step){
        contact('touchstart',0,70,551);
        contact('touchstart',1,221,580);
        contact('touchend',1,221,580);
      }
      if(!next)contact('touchend',0,70,551);
      else {
        const dx=Number(next.includes('D'))-Number(next.includes('A'));
        const dy=-Number(next.includes('W'))+Number(next.includes('S'));
        const radius=42/Math.max(1,Math.hypot(dx,dy));
        contact('touchmove',0,70+dx*radius,551+dy*radius);
      }
      if(next.includes('J')!==held.includes('J')){
        contact(next.includes('J')?'touchstart':'touchend',2,283,554);
      }
    }
    function tick(){
      frame++;
      if(active&&!finished){
        if(!run.trial&&step===-run.delay){
          key('Enter','Enter',true);
          key('Enter','Enter',false);
        }
        if(step>=0){
          const next=step<run.tape.length?'F'+run.tape[step]:'';
          if(next.includes('J')&&!held.includes('J'))jumps++;
          if(touch)thumbs(next);else keys(next);
          held=next;
          if(!held)finished=true;
        }
        step++;
      }
      requestAnimationFrame(tick);
    }
    window.startKeys=()=>{step=-run.delay;active=true};
    window.checkKeys=()=>({finished,jumps,step});
    requestAnimationFrame(tick);
  },{touch,run});
  return run;
}

async function play({run,p,touch,press,hit,save,boot,bands,seed,idx}){
  if(run.trial)await hit(touch?81:75,touch?500:166);
  if(touch)await hit(161,200);else await press('Enter');
  await bands(42);await save('brief');
  if(run.trial){
    if(touch)await hit(122,524);else await press('Enter');
    await save('start');
  }
  await p.evaluate(()=>window.startKeys());
  await p.waitForFunction(()=>window.checkKeys().finished,null,{timeout:3600000});
  await bands(17);
  await save('finish');
  const stats=await p.evaluate(()=>window.checkKeys());
  assert.equal(stats.jumps,run.jumps);
  if(!run.trial){await press('f');await p.waitForFunction(n=>JSON.parse(PostOffice.readLocal()).run.at===n,idx('f04'));}
  const profile=()=>p.evaluate(()=>JSON.parse(PostOffice.readLocal()));
  const actual=await profile();
  if(run.trial){
    assert.equal(actual.trial.route,3);
    assert.ok(Math.abs(actual.trial.time-run.seconds)<.02);
    assert.ok(actual.trial.tape.length>3000);
    assert.equal(actual.rooftop_plus,actual.trial.time);
    assert.deepEqual(actual.run,seed.run);
    assert.ok(await p.evaluate(()=>window.clips.some(e=>e[2]==='running')),'sound on course');
    await p.reload({waitUntil:'domcontentloaded'});
    await boot();
    const restored=await profile();
    assert.deepEqual(restored.trial,actual.trial);
    assert.equal(restored.rooftop_plus,actual.rooftop_plus);
    // Confirm training can still be opened after restoring the lap.
    await hit(touch?81:75,touch?500:166);
    await bands(4);
  }else{
    assert.equal(actual.run.at,idx('f04'));
    assert.equal(actual.run.falls,0);
    assert.equal(actual.run.aided,false);
    assert.ok(!actual.rooftop_plus&&!actual.trial?.time);
    assert.ok(Math.abs(actual.run.records.roofs-run.seconds)<.02);
  }
  console.log('Traversed',run.trial?'time trial':'campaign','delay',run.delay,'jumps',stats.jumps,
    'time',Number((run.trial?actual.trial.time:actual.run.records.roofs).toFixed(4)));
}
module.exports={variants,install,play};
