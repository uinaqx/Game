/** Exercise the production Web export through a real Chromium canvas. Only
 * the temporary origin and the test profile are seeded. No test build hooks.
 * Usage: node tests/web.cjs [--out folder] [--shots folder] [chapter ...]
 * --full includes pad, ledge, screening, range, drag and thumbs.
 * --profile accepts the JSON written by tests/trial.gd for best-lap testing.
 * --tracks uses roof_tracks.gd output for four full browser runs, with a
 * deterministic clock in those specific browser profiles only.
 */
const {chromium}=require('playwright-core');
const {execFileSync}=require('node:child_process');
const {readFileSync, mkdirSync, existsSync}=require('node:fs');
const path=require('node:path');
const routes=require('./roof_browser.cjs');
const http=require('node:http');
const assert=require('node:assert/strict');
const args=process.argv.slice(2);
const opt=k=>args.includes(k)?args[args.indexOf(k)+1]:undefined;
const base=path.resolve(__dirname,'..');
const full=path.basename(base)==='zero'&&existsSync(path.resolve(base,'../toy/project.godot'));
const out=path.resolve(opt('--out')||path.join(base,full?'../outputs':'outputs'));
const zip=path.join(out,'零点二秒-Toy.zip');
const shots=opt('--shots')||process.env.POST_TEST_OUT;
const route=JSON.parse(readFileSync(path.join(base,'game/story/route.json'),'utf8')).cuts;
const takes=JSON.parse(readFileSync(path.join(base,'game/voice/index.json'),'utf8'));
if(!args.includes('--subtitle-only')){
  execFileSync('python',[path.join(base,'pipeline/articulation.py'),'--check']);
  assert.ok(Object.keys(takes).length,'voice bank missing');
}else assert.deepEqual(takes,{},'subtitle-only build cannot include recordings');
const mime={html:'text/html; charset=utf-8',js:'text/javascript',svg:'image/svg+xml',css:'text/css',pck:'application/octet-stream',wasm:'application/wasm',txt:'text/plain'};
const sdkUrl='https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js';
const pfx='/toy/second/';
const load=name=>execFileSync('python',['-c',"import sys,zipfile;z=zipfile.ZipFile(sys.argv[1]);sys.stdout.buffer.write(z.read(sys.argv[2]))",zip,name],{maxBuffer:96000000});
const members=execFileSync('python',['-c',"import sys,zipfile;print('\\n'.join(zipfile.ZipFile(sys.argv[1]).namelist()))",zip]).toString().trim().split('\n');
const packets=new Map(members.map(k=>[k,load(k)]));
const server=http.createServer((req,res)=>{
  const name=req.url===pfx?'index.html':req.url.startsWith(pfx)?req.url.slice(pfx.length):'';
  const single=name==='solo.html';
  if(!single&&!packets.has(name))return res.writeHead(404).end();
  const csp=["default-src 'none'", "script-src 'self' https://s1.hdslb.com 'wasm-unsafe-eval' blob:"+(single?" 'unsafe-inline'":''),
    "worker-src 'self' blob:", "connect-src 'self' data: blob:", "font-src 'self' data:","img-src 'self' data: blob:",
    "style-src 'self' 'unsafe-inline'", "media-src 'self' blob: data:","form-action 'none'","base-uri 'none'"].join('; ');
  const b=single?readFileSync(path.join(out,'零点二秒-离线试玩.html')):packets.get(name);
  res.writeHead(200,{'Content-Type':mime[name.split('.').pop()],'Content-Length':b.length,
    'Cache-Control':'no-store','Content-Security-Policy':csp,'X-Content-Type-Options':'nosniff'});
  res.end(b);
});
const idx=id=>route.findIndex(s=>s.id===id);
const data=(where,routeChoice=0)=>{
  if(!where)return {};
  const at=idx(where);
  assert.ok(at>=0);
  const choice=at>idx('watch')?routeChoice:-1;
  const step=route.slice(0,at);
  return {at,choice,seed_no:7351,version:6,reader:-1,bypassed:0,incidents:0,silent:false,weapon:"rifle",armed:at>idx("f00"),cleared:false,pier:at>=idx('skiff'),
    stage:0,deck:0,falls:0,jobs:step.filter(t=>t.kind==='job').length,
    elapsed:120.3,lap:0,lost:0,hits:20,kills:4,perfects:3,best:9,heard:0,page:0,clues:0,records:{},aided:false};
};
const queries={
  induction:['',false],desktop:['failure',false],roof:['roofs',true],gates:['bells',true],mirror:['mirrors',false],
  boat:['skiff',true],crane:['gondola',true],voice:['down',false],vault:['iris',true],
  ending:['breathe',false],memory:['cache',false],single:['failure',false],reload:['f06',true],pigeon:['',true],cloud:['roofs',true]
};
// Optional long tests. Keyboard events are sent to the shipping browser;
// only the controller state is simulated. No game variables are changed.
if(args.includes('mobile')||args.includes('--full'))queries.mobile=['',true];
if(args.includes('density')||args.includes('--full'))queries.density=['',true];
if(args.includes('comicload')||args.includes('--full'))queries.comicload=['lift_up',false];
if(args.includes('stairs')||args.includes('--full'))queries.stairs=['service_stair',false];
if(args.includes('ward')||args.includes('--full'))queries.ward=['infirmary',false];
const coast={pilotage:'f20',foreshore:'f21',overwatch:'overwatch',whitecap:'f22'};
for(const [name,site] of Object.entries(coast))if(args.includes(name)||args.includes('--full'))queries[name]=[site,false];
if(args.includes('sight')||args.includes('--full'))queries.sight=['f14',false];
if(args.includes('runway')||args.includes('--full'))queries.runway=['f14',false];
if(args.includes('fieldtouch')||args.includes('--full'))queries.fieldtouch=['',true];
if(args.includes('blackout')||args.includes('--full'))queries.blackout=['f08',false];
if(args.includes('threshold')||args.includes('--full'))queries.threshold=['f07',false];
if(args.includes('bunker')||args.includes('--full'))queries.bunker=['f07',false];
if(args.includes('stealth')||args.includes('--full'))queries.stealth=['inspection',false];
if(args.includes('crawl')||args.includes('--full'))queries.crawl=['inspection',true];
if(args.includes('pad')||args.includes('--full'))queries.pad=['roofs',false];
if(args.includes('screening')||args.includes('--full'))queries.screening=['holdfire',false];
if(args.includes('ledge')||args.includes('--full'))queries.ledge=['roofs',false];
if(args.includes('range')||args.includes('--full'))queries.range=['',false];
if(args.includes('drag')||args.includes('--full'))queries.drag=['',false];
if(args.includes('thumbs')||args.includes('--full'))queries.thumbs=['',true];
const tracks=opt('--tracks')?JSON.parse(readFileSync(opt('--tracks'),'utf8')):null;
if(tracks)for(const [name,r] of Object.entries(routes.variants))queries[name]=[r.where,r.touch];
const chosen=Object.keys(queries).filter(k=>args.includes(k));
const states=chosen.length?chosen:tracks?Object.keys(routes.variants):Object.keys(queries);
if(opt('--profile')){queries.timeTrial=['',true];states.push('timeTrial')}
const dims={density:[736,360],comicload:[640,360],mobile:[320,680],pilotage:[688,387],foreshore:[576,324],whitecap:[576,324],overwatch:[672,378],stairs:[568,320],ward:[568,320],sight:[576,324],runway:[672,378],crane:[300,538],desktop:[896,504],single:[792,445],gates:[360,670],cloud:[390,780],ending:[768,432],vault:[324,624]};
if(tracks)for(const [name,r] of Object.entries(routes.variants))dims[name]=r.touch?[336,684]:[480,270];
async function exercise(browser,url,k){
  const [where,touch]=queries[k], [w,h]=dims[k]|| (touch?[336,684]:[752,423]);
  const start=Date.now();
  const c=await browser.newContext({viewport:{width:w,height:h},locale:'zh-CN',hasTouch:touch,isMobile:touch,deviceScaleFactor:k==='density'?2:1});
  const errors=[],all=[];
  const initial=data(where);
  if(k==='foreshore'||k==='overwatch'||k==='whitecap')Object.assign(initial,{rescue:{doubles:2,alarm:false,observer:k!=='foreshore'}});
  if(k==='sight')Object.assign(initial,{weapon:'sniper',patrol:{task:2,seconds:62.5,x:0,z:-84,mask:(1<<19)-1}});
  if(k==='blackout')Object.assign(initial,{hot_from:7,link:-1});
  if(k==='threshold')Object.assign(initial,{hot_from:6,link:6});
  const seed={story:"0.2",revision:6,taught:{},run:initial,seen:initial.at??-1,options:{auto:true,difficulty:0,quality:0},watched:false,badges:0,best:{}};
  if(k==='screening')Object.assign(seed,{watched:true,seen:route.length-1,options:{...seed.options,auto:false}});
  if(k==='timeTrial')Object.assign(seed, JSON.parse(readFileSync(opt('--profile'),'utf8')));
  let sdkCount=0;
  await c.route('**/*',async r=>{
    const u=r.request().url();
    if(u===sdkUrl && r.request().resourceType()==='script'){
      sdkCount++;
      // Simulate the documented SDK loaded from the exact script URL.
      // Ordinary Web hosts may have no container implementation at all.
      if(k==='density'){
        await new Promise(done=>setTimeout(done,650));
        return r.fulfill({contentType:'application/javascript',body:`(() => {
          const state={deviceType:'phone',orientation:'landscape',immersive:false,viewport:{width:712,height:338},
            safeArea:{left:0,right:0,top:0,bottom:0},changedFields:[]};
          window.events=[];
          let listener;
          window.toy={
            isSupport:async name=>['onContainerChange','setContainerMode','getContainerState'].includes(name),
            onContainerChange:fn=>{window.events.push('listen');listener=fn;fn(state);return ()=>{}},
            getContainerState:async()=>state,
            async setContainerMode({orientation,immersive}){
              window.events.push(orientation,immersive);
              Object.assign(state,{orientation,immersive,safeArea:{left:24,right:20,top:54,bottom:26}});
              listener(state);
            }
          }
        })();`});
      }
      const body=k==='mobile' ? `(() => {
        window.orientations=[];
        let notify=null;
        let state={deviceType:'phone',orientation:'portrait',immersive:false,
          viewport:{width:320,height:680},safeArea:{top:28,bottom:12,left:0,right:0},changedFields:[]};
        window.reportContainer = next=>{state={...state,...next};notify(state)};
        window.toy={
          isSupport:async name=>['onContainerChange','setContainerMode','getContainerState'].includes(name),
          getContainerState:async()=>state,
          onContainerChange:fn=>{notify=fn;fn(state);return ()=>{notify=null}},
          setContainerMode:async o=>window.orientations.push([!!notify,o.orientation,o.immersive])
        };
      })();` : '';
      return r.fulfill({contentType:'application/javascript',body});
    }
    if(!u.startsWith(url)){errors.push('External: '+u.slice(0,72));return r.abort()}
    all.push(u.slice(url.length));
    return r.continue();
  });
  await c.addInitScript(({seed,k})=>{
    const key='zero02-v1:'+location.pathname.replace(/index\.html?$/i,'');
    if(!localStorage.getItem(key))localStorage.setItem(key,JSON.stringify(seed));
    window.changes=[];window.clips=[];window.messages=[];window.frames=0;
    const write=Storage.prototype.setItem;
    Storage.prototype.setItem=function(a,b){
      if(a===key){
        try{
          const {run}=JSON.parse(b);
          window.changes.push([run.at,run.deck,run.stage,run.lost]);
        }catch{}
      }
      return write.call(this,a,b);
    };
    if(k==='pad'){
      const pad={index:0,mapping:'standard',id:'Standard USB Gamepad',axes:[0,0,0,0],connected:true,
        buttons:Array.from({length:17},()=>({value:0,pressed:false,touched:false})),timestamp:0};
      window.stick=(x=0,y=0,r=0,v=0)=>{pad.axes=[x,y,r,v];pad.timestamp=performance.now()};
      window.btn=(b,pressed)=>{pad.buttons[b]={value:Number(pressed),pressed,touched:pressed};pad.timestamp=performance.now()};
      window.pollCount=0;
      Object.defineProperty(navigator,'getGamepads',{value:()=>{window.pollCount++;return [pad]}});
    }
    const start=AudioBufferSourceNode.prototype.start;
    // Title music can start on the same keypress that resumes a save.
    // Godot may restart a WebAudio sample by disconnecting the source
    // before replacing it. Observe both termination paths.
    const loops=new Map();
    if(k==='ending'){
      window.scoreEvents=[];
      window.liveScore=()=>Array.from(loops.values());
      const finish=(node,reason)=>{
        if(!loops.has(node))return;
        window.scoreEvents.push([reason,loops.get(node),window.frames,window.changes.at(-1)?.[0]]);
        loops.delete(node);
      };
      const disconnect=AudioNode.prototype.disconnect;
      AudioBufferSourceNode.prototype.disconnect=function(...args){
        const result=disconnect.apply(this,args);
        if(!args.length)finish(this,'disconnect');
        return result;
      };
      const stop=AudioBufferSourceNode.prototype.stop;
      AudioBufferSourceNode.prototype.stop=function(...args){
        const result=stop.apply(this,args);
        if(!args.length||args[0]<=this.context.currentTime)finish(this,'stop');
        return result;
      };
    }
    AudioBufferSourceNode.prototype.start=function(...args){
      if(this.buffer)window.clips.push([+this.buffer.duration.toFixed(3),this.loop,this.context.state]);
      if(k==='ending'&&this.buffer&&this.loop){
        const duration=+this.buffer.duration.toFixed(3);
        loops.set(this,duration);
        window.scoreEvents.push(['start',duration,window.frames,window.changes.at(-1)?.[0]]);
      }
      return start.apply(this,args);
    };
    if(['pilotage','foreshore','whitecap','overwatch','range','crane','runway','fieldtouch','sight','mirror','gates','stairs','ward'].includes(k)){
      const start=performance.now();
      Object.defineProperty(performance,'now',{configurable:true,value:()=>start+window.frames*100});
    }
    if(k==='drag'){
      HTMLCanvasElement.prototype.requestPointerLock=async function(){
        ++window.rejected;
        throw new DOMException('Denied by embedded host','NotAllowedError');
      };
      window.rejected=0;
    }
    function clock(){window.frames++; requestAnimationFrame(clock)}
    requestAnimationFrame(clock);
    if(k==='cloud'){
      let backup={};
      window.toy={
        isSupport:async a=>['setCloudStorage','getCloudStorage','getContainerState','onContainerChange'].includes(a),
        getContainerState:async()=>({safeAreaInsets:{top:19,left:0,bottom:17,right:0},deviceType:'phone'}),
        onContainerChange:fn=>{window.update=fn;return ()=>{}},
        setCloudStorage:async data=>{window.messages.push('backup');backup={...data};return {}},
        getCloudStorage:async names=>{window.messages.push('restore');return backup}
      };
    }
  },{k,seed});
  const track=tracks&&routes.variants[k]?await routes.install(c,k,tracks):null;
  const p=await c.newPage();
  let stage='loading';
  p.setDefaultTimeout(180000);
  p.on('pageerror',e=>errors.push(String(e)));
  p.on('console',m=>{
    let s=m.text();
    if(m.type()==='error'||/SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR:/.test(s)){
      errors.push(s.slice(0,250));
      if(errors.length<=4)console.log('ERROR',k,s.slice(0,210));
    }
  });
  p.on('requestfailed',r=>{if(!r.url().startsWith('blob:'))errors.push(r.url().slice(0,110)+' '+r.failure().errorText)});
  const save=async id=>{
    stage=id;
    if(!shots)return;
    mkdirSync(shots,{recursive:true});
    // Software WebGL readback may block while machine-level renders run.
    await p.screenshot({path:path.join(shots,k+'-'+id+'.jpg'),quality:93,timeout:240000});
    console.log('Captured',k,id);
  };
  const bands=async(n=3)=>p.evaluate(n=>new Promise(done=>{
    const wait=()=>--n<=0?done():requestAnimationFrame(wait);
    requestAnimationFrame(wait)
  }),n);
  const press=async key=>{await p.keyboard.press(key);await bands(2)};
  const read=()=>p.evaluate(()=>JSON.parse(PostOffice.readLocal()).run);
  const pos=async id=>{
    const n=idx(id);assert.ok(n>=0);
    stage='wait-'+id;
    await p.waitForFunction(n=>window.changes.some(e=>e[0]===n),n,{timeout:580000});
    await bands(18);
  };
  const hit=async(x,y)=>{if(touch)await p.touchscreen.tap(x,y);else await p.mouse.click(x,y);await bands(3)};
  const frame=async()=>p.evaluate(()=>({frame:window.frames,at:window.changes.at(-1)?.[0],clips:window.clips.length}));
  // Subtitle timing remains independent of audio and manual advances.
  const subtitle=async key=>{
    const cue=route.flatMap(s=>s.lines||[]).find(r=>r.uid===key);
    assert.ok(cue&&cue.text.length&&cue.seconds>0);
    await bands(6);
  };
  const status=async()=>p.evaluate(()=>({j:window.changes,clips:window.clips.length,longEffects:window.clips.filter(e=>e[0]>1&&!e[1]).map(e=>e[0]),frame:window.frames,location:location.pathname}));
  const boot=async()=>{
    await p.waitForFunction(()=>!document.getElementById('splash')||document.getElementById('splash').classList.contains('error'),null,{timeout:240000});
    assert.equal(await p.locator('#splash').count(),0);
    await bands(2);
  };
  try{
    await p.goto(url+(k==='single'?'solo.html':''),{waitUntil:'domcontentloaded',timeout:190000});
    await boot();
    console.log('Ready',k,JSON.stringify(await frame()),Math.round((Date.now()-start)*.001)+'s');
    if(['desktop','single','cloud','pigeon'].includes(k))await save('home');
    if(k==='density'){
      assert.deepEqual(await p.evaluate(()=>window.events),['listen','landscape',true]);
      const layout=await p.evaluate(()=>{
        const g=document.getElementById('game'),r=g.getBoundingClientRect();
        const pos=PostOffice.position({clientX:r.x+r.width/2,clientY:r.y+r.height/2},r,g);
        return [devicePixelRatio,PostOffice.modeApplied,r.left,r.top,r.width,r.height,
          g.width,g.height,pos[0],pos[1]];
      });
      assert.deepEqual(layout.slice(0,6),[2,true,24,54,668,258]);
      assert.equal(layout[6],2*layout[8]);
      assert.equal(layout[7],2*layout[9]);
      assert.ok(layout[6]===668 || layout[6]===1336);
      assert.ok(layout[7]===258 || layout[7]===516);
      await save('safe');
      // Tap the start button inside the shifted canvas at DPR 2.
      await hit(24+112,54+124);
      await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()||'{}').run?.tutorial?.step===0,null,{timeout:115000});
      await p.waitForFunction(()=>window.clips.some(([d,loop])=>!loop&&Math.abs(d-1.265)<.006),null,{timeout:120000});
      await bands(8);await save('training');
    }else if(k==='mobile'){
      const surface=()=>p.evaluate(()=>{
        const game=document.getElementById('game'),box=game.getBoundingClientRect();
        if(document.elementFromPoint(innerWidth/2,innerHeight/2)!==game)
          throw Error('Canvas outside viewport '+JSON.stringify(box));
        return [PostOffice.turned,game.width,game.height,box.left,box.top,box.width,box.height];
      });
      assert.equal(sdkCount,1);
      assert.deepEqual(await surface(),[true,640,320,0,28,320,640]);
      const calls=await p.evaluate(()=>window.orientations);
      assert.ok(calls.length>=1 && calls.length<=2);
      for(const call of calls)assert.deepEqual(call,[true,'landscape',true]);
      assert.equal(await p.evaluate(()=>PostOffice.modeApplied),false);
      await save('menu');
      // Use physical screen coordinates. Read only ordinary WebAudio and the
      // production save, never inject actions into Godot.
      const cd=await c.newCDPSession(p);
      const send=async(type,points)=>cd.send('Input.dispatchTouchEvent',{type,touchPoints:
        points.map(([id,x,y])=>({id,x:w-y,y:x,radiusX:4,radiusY:4,force:1}))});
      const tap=async(x,y)=>{await send('touchStart',[[1,x,y]]);await send('touchEnd',[]);await bands(2)};
      await tap(156,154);
      await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()||'{}').run?.tutorial?.step===0,null,{timeout:220000});
      await p.waitForFunction(()=>window.clips.some(([d,loop])=>!loop&&Math.abs(d-1.265)<.006),null,{timeout:200000});
      await bands(5);await save('trainer');
      // Safe area is 640x320, the virtual HUD is 1200x600.
      await tap(150,171);
      await send('touchStart',[[2,98,245]]);
      await send('touchMove',[[2,98,221]]);
      await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.tutorial.step===1,null,{timeout:110000});
      await save('sprint');
      await send('touchStart',[[2,98,221],[3,549,270]]);
      await send('touchEnd',[]);
      await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.tutorial.step===2,null,{timeout:100000});
      // Simulate the container and WebView resizing on different frames.
      await p.evaluate(()=>reportContainer({orientation:'landscape',immersive:true,
        viewport:{width:680,height:320},safeArea:{left:28,right:12,top:44,bottom:28}}));
      await bands(5);
      assert.deepEqual(await surface(),[true,640,248,28,28,248,640]);
      await p.setViewportSize({width:h,height:w});
      await bands(5);
      assert.deepEqual(await surface(),[false,640,248,28,44,640,248]);
      assert.equal(await p.evaluate(()=>PostOffice.modeApplied),true);
      await save('native');
      await p.evaluate(()=>reportContainer({viewport:{width:668,height:312},safeArea:{top:76,bottom:46,left:14,right:18}}));
      await bands(5);
      assert.deepEqual(await surface(),[false,636,190,14,76,636,190]);
      await save('bars');
      await p.setViewportSize({width:w,height:h});
      await p.evaluate(()=>reportContainer({orientation:'portrait',immersive:false,
        viewport:{width:320,height:680},safeArea:{top:28,bottom:12,left:0,right:0}}));
      await bands(5);
      assert.deepEqual(await surface(),[true,640,320,0,28,320,640]);
      assert.equal((await read()).tutorial.step,2);
    }else if(k==='comicload'){
      await press('Enter');await pos('lift_up');
      await press('f');await press('ArrowRight');await press('Enter');
      await press('Space');await save('pending');
      await pos('f19');await bands(15);await save('arrival');
      assert.equal((await read()).at,idx('f19'));
      assert.equal((await p.evaluate(()=>window.changes)).filter(([id])=>id===idx('f19')).length,1);
    }else if(k in coast){
      const st=coast[k];
      await press('Enter');await pos(st);await bands(10);
      await save('arrival');
      let r=await read();
      assert.equal(r.at,idx(st));
      assert.equal(r.version,6);
      if(k==='pilotage'){
        assert.equal(r.loadout.hand,'sniper');
        assert.equal(r.loadout.slots.length,4);
        assert.ok(r.case_kit.p1 && r.case_kit.p2);
        await p.mouse.down({button:'right'});await bands(7);
        await save('scope');
        await p.mouse.down();await bands(2);await p.mouse.up();
        await p.mouse.up({button:'right'});await bands(12);
      }else if(k==='overwatch'){
        await press('2');await p.mouse.down();await bands(6);await p.mouse.up();
        await save('salvo');
        await press('3');await p.mouse.down();await bands(2);await p.mouse.up();
        await save('missile');
        await press('1');await press('e');await bands(3);
        await p.keyboard.down('Shift');await bands(8);
        await save('thermal');
        await p.keyboard.up('Shift');
        assert.equal(r.rescue.observer,true);
      }else{
        assert.equal(r.rescue.doubles,2);
        await p.keyboard.down('w');await bands(9);await p.keyboard.up('w');
        await press('h');await bands(13);
        await save('ground');
      }
      const list=await p.evaluate(()=>window.clips);
      const duration=({pilotage:43.574,foreshore:54,whitecap:44.6512,overwatch:44.444})[k];
      console.log('Coast audio',k,JSON.stringify(list.filter(r=>r[1]).slice(-5)));
      assert.ok(list.some(row=>row[1] && Math.abs(row[0]-duration)<.03),'location score');
      if(k==='pilotage')assert.ok(list.some(row=>Math.abs(row[0]-2.327)<.007),'sniper report');
      await press('p');await bands(3);await save('pause');
      assert.equal((await read()).at,idx(st));
    }else if(['runway','fieldtouch','sight'].includes(k)){
      const samples=()=>p.evaluate(()=>window.clips.map(item=>[item[0],item[1]]));
      const heard=(list,dur,bed=false)=>list.some(item=>item[1]===bed&&Math.abs(item[0]-dur)<.006);
      const before=await read();
      if(touch){
        await save('home');
        await hit(Math.round(w*.707),Math.round(h*.795));
        await bands(4);await save('select');
        await hit(Math.round(w*.27),Math.round(h*.32));
        await bands(24);
      }else{
        await press('Enter');await pos('f14');
      }
      await save('apron');
      let list=await samples();
      console.log('Runway audio',k,JSON.stringify(list.slice(-7)));
      if(k!=='sight')assert.ok(heard(list,30,true),'runway BGM is active');
      if(touch){
        assert.deepEqual(await read(),before,'practice protects campaign progress');
        await hit(Math.round(w*.63),Math.round(w*.361));
      }else{
        if(k!=='sight'){await press('h');await bands(13);await press('4');await bands(7);}
        await p.mouse.down({button:'right'});
        await bands(5);await save('optic');
        await p.mouse.down();await bands(2);await p.mouse.up();
        await p.mouse.up({button:'right'});
        await bands(11);
        await press('g');if(k==='sight')await press('h');
        assert.equal((await read()).at,idx('f14'),'continue lands in the correct mission');
        list=await samples();
        assert.ok(heard(list,2.327),'sniper fires');
        console.log('Live reports',k,JSON.stringify(list.filter(x=>!x[1]).map(x=>x[0])));
        // A hostile hit can cancel the weapon animation. Measure the full
        // stroke again at a real cleared checkpoint, with the same gun.
        if(k==='sight')assert.ok(heard(list,.431)&&heard(list,.225),'bolt stroke');
      }
      await bands(22);await save('screen');
      list=await samples();
      assert.ok(heard(list,.188)&&heard(list,6.143),'throw and impact cues');
      await press('Escape');await bands(2);await save('pause');
    }else if(['range','drag','thumbs'].includes(k)){
      const profile=()=>p.evaluate(()=>JSON.parse(PostOffice.readLocal()));
      const clips=()=>p.evaluate(()=>window.clips.map(a=>a[0]));
      const before=await profile();
      await save('home');
      await hit(touch?131:139,touch?543:299);
      await bands(29);await save('enter');
      if(k==='thumbs'){
        const cd=await c.newCDPSession(p);
        const move=async(type,pts,n=2)=>{
          await cd.send('Input.dispatchTouchEvent',{type,touchPoints:pts.map(([x,y],i)=>({id:i+1,x,y,radiusX:5,radiusY:5,force:.9}))});
          await bands(n);
        };
        await move('touchStart',[[267,454]]);
        await move('touchStart',[[267,454],[282,592]]);
        await move('touchMove',[[269,454],[300,578]],5);
        await save('trigger');
        await move('touchEnd',[]);
        await hit(222,454);
        await save('left');
      }else{
        await p.mouse.move(w*.5,h*.5);
        await p.mouse.down({button:'right'});
        await bands(4);
        await save('zoom');
        const lock=()=>p.evaluate(()=>document.pointerLockElement===document.getElementById('game'));
        const granted=await lock();
        console.log('Pointer capture',k,granted);
        if(k==='drag'){
          assert.equal(granted,false);
          assert.ok(await p.evaluate(()=>window.rejected>0));
        }
        await p.mouse.down();
        await bands(4);
        await p.mouse.up();
        await press('c');
        await bands(2);
        await save('shoulder');
        await p.mouse.move(w*.5+37,h*.5-7,{steps:3});
        await bands(2);
        await p.mouse.up({button:'right'});
        await bands(3);
        if(granted)assert.equal(await lock(),true,'releasing RMB must keep the captured cursor');
        await press('r');
        await bands(3);
        await save('reload');
        await bands(11);
        await press('2');await bands(3);
        await p.mouse.click(w*.5,h*.5);
        await bands(3);await save('pistol');
      }
      const q=await clips();
      console.log('Live samples',k,q.slice(-25));
      assert.ok(q.some(n=>[.567,.579,.545].some(d=>Math.abs(n-d)<.004)),'rifle');
      if(!touch)assert.ok(q.some(n=>Math.abs(n-.554)<.004),'pistol');
      assert.deepEqual((await profile()).run,before.run);
      if(k==='range'){
        await press('Home');await press('3');await bands(5);
        await press('e');await press('t');
        await p.mouse.move(w*.5,h*.5);
        await p.mouse.click(w*.5,h*.5);
        await bands(14);
        await p.mouse.click(w*.5,h*.5);
        await p.keyboard.down('j');
        await bands(12);await save('score');
        await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).range_best>0,null,{timeout:900000});
        await p.keyboard.up('j');
        await save('best');
        const after=await profile();
        assert.ok(after.range_best>=5&&after.range_best%5===0&&after.range_best<420,'holding the trigger must not auto-cycle the plates');
        assert.deepEqual(after.run,before.run);
        await p.reload({waitUntil:'domcontentloaded'});await boot();
        await save('saved');
        await hit(139,299);
        await bands(4);
        assert.equal((await profile()).range_best,after.range_best);
        console.log('Stored high score',after.range_best);
      }
    }else if(track){
      await routes.play({run:track,p,touch,press,hit,save,boot,bands,seed,idx});
    }else if(k==='screening'){
      // Launch the replay from the actual menu and jump past the first act.
      const profile=()=>p.evaluate(()=>JSON.parse(PostOffice.readLocal()));
      const before=await profile();
      await save('home');
      await press('ArrowDown');await press('ArrowDown');await press('Enter');await save('chapters');
      await press('Enter');await subtitle('failure0');await save('first');
      await press('a');await bands(4);await press('a');await press('f');await press('ArrowRight');await press('Enter');
      await save('skip');
      const q=await profile();
      assert.deepEqual(q.run,before.run);assert.equal(q.options.auto,false);
      assert.equal(q.watched,true);
      assert.ok(!q.run.aided);
      assert.ok((await status()).j.every(row=>row[0]===before.run.at));
    }else if(k==='cloud'){
      await hit(362,46);
      await save('options');
      await hit(105,710);
      await p.waitForFunction(()=>window.messages.includes('backup'));
      await bands(8);
      const before=await read();
      await p.waitForTimeout(4560);
      await hit(285,710);
      await p.waitForFunction(()=>window.messages.includes('restore'));
      await bands(6);
      await save('question');
      await press('Escape');
      assert.deepEqual(await read(),before);
      await press('Escape');
      await press('Enter');
      await pos('roofs');
      await save('recovered');
    }else if(k==='timeTrial'){
      await hit(87,501);await save('library');await press('Enter');await save('about');
      await press('ArrowDown');await press('Enter');await save('toggle');
      const profile=()=>p.evaluate(()=>JSON.parse(PostOffice.readLocal()));
      assert.equal((await profile()).pace,false);
      await p.reload({waitUntil:'domcontentloaded'});await boot();await hit(87,501);
      await press('Enter');await save('reload');
      assert.equal((await profile()).pace,false);
      await press('ArrowDown');await press('Enter');
      assert.equal((await profile()).pace,true);
      await press('ArrowUp');await press('Enter');
      await p.keyboard.down('w');await bands(11);await p.keyboard.up('w');await save('ghost');
      await press('p');await save('pause');
      assert.deepEqual((await profile()).trial.tape,seed.trial.tape);
      assert.deepEqual(await read(),seed.run);
    }else if(k==='pigeon'){
      await hit(93,521);
      await save('training');
      await hit(153,597);
      await save('about');
      await press('Enter');
      await save('flying');
      await press('c');await press('ArrowRight');await press('Enter');await bands(21);
      await save('flight');
      assert.deepEqual(await read(),{});
      assert.ok(await p.evaluate(()=>window.clips.some(e=>!e[1])));
    }else{
      await press('Enter');
      await pos(where||'failure');
      if(k==='induction'){
        await bands(12);await save('intro');
        assert.equal((await read()).tutorial.step,0);
        await p.keyboard.down('Shift');await p.keyboard.down('w');
        try {await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.tutorial.step>=1,null,{timeout:100000});}
        finally {await p.keyboard.up('w');await p.keyboard.up('Shift')}
        await press('p');await save('after-sprint');
        const lesson=await read();
        assert.equal(lesson.tutorial.step,1);
        assert.equal(lesson.armed,false);
      }else if(k==='ward'||k==='stairs'){
        // The web build must prepare the passage incrementally and accept
        // real controls again after the curtain leaves. The pier is a
        // checkpoint within the same scene, before boarding the RHIB.
        const ward=k==='ward';
        await bands(8);await save('start');
        await press('4');
        await p.mouse.down({button:'right'});
        await bands(5);
        await p.mouse.down();await bands(2);await p.mouse.up();
        await p.mouse.up({button:'right'});
        await bands(12);await save('shot');
        assert.ok(await p.evaluate(()=>window.clips.some(([d])=>Math.abs(d-2.327)<.006)),'sniper live while walking');
        await press('3');
        const forward=async n=>{
          await p.keyboard.down('Shift');await p.keyboard.down('w');
          await bands(n);
          await p.keyboard.up('w');await p.keyboard.up('Shift');await bands(3);
        };
        await forward(ward?42:74);
        if(ward){
          await save('ward-door');await press('f');await bands(9);
          const deck=await read();assert.equal(deck.pier,true);assert.equal(deck.at,idx('infirmary'));
          await forward(58);
        }
        await save('gate');await press('f');await pos(ward?'skiff':'roofs');
        assert.equal((await read()).at,idx(ward?'skiff':'roofs'));
        await bands(15);await save('after');
      }else if(k==='single'||k==='desktop'){
        await subtitle('failure0');
        await save('first');
        if(k==='desktop'){
          await press('p');await save('pause');await press('p');
          await press('f');await save('skip');await press('ArrowRight');await press('Enter');
          await pos('f00');await save('yard');
          await p.keyboard.down('j');
          await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.cleared,null,{timeout:300000});
          await p.keyboard.up('j');
          await save('walk');
          const cleared=await read();
          assert.ok(!cleared.armed&&!Object.hasOwn(cleared,'perks'));
          await p.reload({waitUntil:'domcontentloaded'});await boot();
          await press('Enter');await pos('f00');await bands(14);
          const restored=await read();
          assert.equal(restored.cleared,true);
          assert.equal(restored.armed,false);
          assert.equal(restored.kills,cleared.kills);
          await save('held');
          await p.reload({waitUntil:'domcontentloaded'});await boot();
          await save('continue');
          await press('Enter');
          await pos('f00');
          assert.equal((await read()).cleared,true);
        }
      }else if(k==='blackout'||k==='threshold'){
        if(k==='threshold'){
          assert.equal((await read()).link,6);
          await save('walk');
          await p.keyboard.down('Shift');await p.keyboard.down('w');await bands(159);
          await p.keyboard.up('w');await p.keyboard.up('Shift');
          await save('arrived');
          await press('f');
          await p.keyboard.down('w');
          await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.link===-1,null,{timeout:160000});
          await p.keyboard.up('w');
          await bands(43);
        }
        const row=await read();
        assert.equal(row.hot_from,k==='blackout'?7:6);
        assert.equal(row.at,idx(where));
        assert.equal(row.link,-1);
        assert.equal(row.cleared,false);
        await save('arrival');
        await press('Escape');await bands(3);await save('pause');
      }else if(k==='bunker'){
        await save('start');
        const at=idx('f07');
        assert.equal((await read()).at,at);
        assert.deepEqual((await read()).hides,[]);
        assert.equal((await read()).covert,0);
        assert.equal((await read()).hot_from,-1);
        await press('Control');await press('2');await bands(10);
        await save('pistol');
        const before=await p.evaluate(()=>window.clips.length);
        await press('j');await bands(8);await save('shot');
        const clip=await p.evaluate(i=>window.clips.slice(i),before);
        assert.ok(clip.some(x=>!x[1]&&Math.abs(x[0]-.327)<.034),'no suppressed shot '+JSON.stringify(clip));
        await press('3');await bands(6);await press('j');await bands(12);
        await save('alarm');
        await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.hot_from===7,null,{timeout:90000});
        assert.equal((await read()).link,-1);
        await press('Escape');await bands(4);await save('pause');
        assert.equal((await read()).at,at);
      }else if(k==='stealth'||k==='crawl'){
        await bands(14);
        await save('patrol');
        const loops=()=>p.evaluate(()=>window.clips.filter(a=>a[1]).map(a=>a[0]));
        const initial=await loops();
        assert.ok(initial.some(x=>Math.abs(x-36)<.08),'yard score '+JSON.stringify(initial));
        if(touch){
          await hit(237,564);
          await hit(178,576);
        }else{
          await press('Control');
          await press('g');
        }
        await bands(8);await save('shell');
        if(touch)await hit(282,614);else await press('j');
        await bands(22);
        await save('combat');
        const live=await loops();
        assert.ok(live.filter(x=>Math.abs(x-36)<.08).length>=2,'patrol changed to combat music '+JSON.stringify(live));
        assert.equal((await read()).at,idx('inspection'));
        await press('Escape');await bands(4);await save('pause');
      }else if(k==='pad'||k==='ledge'){
        const down=async(b,on)=>{await p.evaluate(([b,on])=>window.btn(b,on),[b,on]);await bands(3)};
        const tap=async b=>{await down(b,true);await down(b,false)};
        const stick=async(...axes)=>{await p.evaluate(a=>window.stick(...a),axes);await bands(3)};
        if(k==='pad'){
          assert.ok(await p.evaluate(()=>window.pollCount>1));
          await tap(0);await save('hud');
          await stick(0,0,.89,.12);await stick();await save('pan');
          await tap(11);await down(5,true);await down(0,true);await save('jump');
          await down(0,false);await down(5,false);
          await bands(20);
          assert.equal((await read()).deck,0);
          await stick(0,-1);await down(5,true);
        }else{
          await press('Enter');await bands(3);
          for(const [x,y] of [[115,147],[396,180],[620,220]]){
            await p.mouse.move(x,y);await p.mouse.down();await bands(5);
            await p.mouse.up();await bands(21);
            assert.equal((await read()).deck,0);assert.equal((await read()).falls,0);
          }
          await save('standing');
          await p.mouse.move(356,213);await p.mouse.down({button:'right'});
          await p.mouse.move(490,183,{steps:6});await p.mouse.up({button:'right'});
          await bands(5);await save('pan');await press('Home');
          await p.keyboard.down('Shift');await p.keyboard.down('w');
        }
        // Keep running without a jump. A real ledge must produce a fall.
        await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.falls>=1,null,{timeout:240000});
        if(k==='pad'){await stick();await down(5,false)}
        else{await p.keyboard.up('w');await p.keyboard.up('Shift')}
        await bands(10);await save('fell');
        const lost=await read();
        assert.equal(lost.deck,0);assert.equal(lost.aided,false);
        assert.ok(lost.lap>1.1&&lost.falls>=1);
        if(k==='pad')await tap(9);else await press('Escape');
        await save('pause');
      }else if(k==='roof'){
        await save('instructions');
        await press('Enter');
        await save('ready');
        const cd=await c.newCDPSession(p);
        const drag=async(type,items)=>{await cd.send('Input.dispatchTouchEvent',{type,touchPoints:items.map(([x,y],i)=>({id:i+1,x,y,radiusX:5,radiusY:5,force:.8}))});await bands(2)};
        await drag('touchStart',[[75,550]]);await drag('touchMove',[[75,491]]);
        await drag('touchStart',[[75,491],[283,556]]);
        await bands(4);await save('jump');
        await drag('touchEnd',[]);
        await p.setViewportSize({width:h,height:w});await bands(4);
        await press('r');await bands(3);
        await save('wide');
        await press('c');await press('ArrowRight');await press('Enter');
        await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.deck!==0,null,{timeout:170000});
        const old=await read();assert.ok(old.deck>0);
        await save('landed');
        await press('p');
        const spot=await read();await p.reload({waitUntil:'domcontentloaded'});await boot();await press('Enter');await pos('roofs');await press('Enter');
        await save('resume');assert.equal((await read()).deck,spot.deck);
      }else if(k==='mirror'||k==='gates'){
        // In the campaign the device is already active. Enter rotates a mirror.
        await bands(4);await save('lock');
        if(k==='gates'){
          await p.waitForFunction(()=>window.clips.filter(a=>!a[1]).length>=5,null,{timeout:140000});
          await bands(11);await save('pattern');
          for(const id of [2,4,3,1,4])await hit(...[[108,298],[241,298],[108,420],[241,420]][id-1]);
          await bands(12);await press('f');await pos('f09');
        }else{
          for(const id of [5,4,1,2,6])await press(String(id));
          await bands(25);await save('lit');await press('f');await bands(8);await save('greenhouse-comic');await press('f');await pos('f18');
        }
        await save('restored');
      }else if(k==='voice'){
        await pos('wire');await subtitle('wire0');await save('nick');
        await pos('call');await save('heard');
        if(takes.wire0){
          const played=await p.evaluate(()=>window.clips.filter(e=>!e[1]).map(e=>e[0]));
          for(const id of ['wire_armor','wire0','call0']){
            assert.ok(played.some(d=>Math.abs(d-takes[id][2])<.009),'live WebAudio sample '+id);
          }
        }
      }else if(k==='ending'){
        const score=()=>p.evaluate(()=>({active:window.liveScore(),history:window.scoreEvents,frame:window.frames}));
        const breathe=await score();
        assert.deepEqual(breathe.active,[],'music stopped on resume '+JSON.stringify(breathe));
        const starts=breathe.history.filter(e=>e[0]==='start').map(e=>e[1]);
        assert.equal(starts.length,new Set(starts).size,'do not restart the title upon entering the scene');
        await pos('scar');await save('wound');
        await pos('pocket');await save('hand');await pos('reply');
        await subtitle('reply0');await save('answer');
        const q=await p.evaluate(()=>window.clips);
        const turn=await score();
        console.log('Ending',JSON.stringify({breathe,turn,q}));
        assert.deepEqual(turn.active,[],'silence through the turn');
        assert.deepEqual(turn.history,breathe.history,'no new music before the last line');
        assert.ok(q.some(e=>!e[1]&&Math.abs(e[0]-.5)<.005),'lighter click');
        await pos('credits');await bands(25);await save('credits');
        const credits=await score();
        const outro=credits.history.slice(turn.history.length);
        assert.ok(outro.length>0&&outro.every(e=>e[3]===idx('credits')),'end score only after blackout');
        console.log('End score',JSON.stringify(outro));
        assert.ok(credits.active.length===1&&Math.abs(credits.active[0]-39)<.02,'credit music');
      }else if(k==='memory'){
        await save('cache');
        await press('a');
        const old=(await read()).page;
        await press('ArrowRight');await save('next');
        assert.equal((await read()).page,old+1);
        await press('z');await press('x');await save('detail');await press('Escape');
        assert.equal((await read()).page,old+1);
        for(let j=0;j<7;j++)await press('Enter');
        await pos('grief');await save('truth');
      }else if(k==='vault'){
        await subtitle('iris0');await save('scanner');
        await pos('threat');await bands(14);await save('armour');
        await pos('trigger');await save('fire');await pos('clear');await save('emp');
        await pos('lighter');await bands(10);await save('flame');
        await pos('recognise');await save('reveal');
      }else if(k==='reload'){
        await save('rifle');await press('v');await bands(18);await save('knife');
        await press('3');await bands(18);await p.keyboard.down('j');await bands(12);
        await p.keyboard.up('j');await press('r');await save('round');
        assert.ok((await p.evaluate(()=>window.clips)).some(a=>!a[1]&&a[0]<.87));
      }else if(k==='crane'||k==='boat'){
        await press('Enter');await save('before');
        await press(k==='boat'?'Space':'ArrowRight');await bands(12);
        await save('moving');await p.setViewportSize({width:h,height:w});await bands(3);await save('wide');
        await press('r');
        if(k==='crane'){
          // R uses the streamed rebuild. Input while its loader is up is
          // deliberately ignored. Wait for the idle frame before C.
          await bands(44);
          await save('retry');
        }
        await press('c');await press('ArrowRight');await press('Enter');
        if(k==='boat')await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.stage===1,null,{timeout:350000});
        else {
          // 7 volleys: the coach stops 5.90 m short. A blind descent
          // must fail. Five .97 m corrections plus three .36 m taps.
          await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.aided,null,{timeout:55000});
          await bands(303);
          assert.equal((await read()).hot_from,8);
          await press('Space');await press('f');
          assert.equal((await read()).at,idx('gondola'));
          await save('line');
          for(let j=0;j<8;j++)await press('w');
          await bands(30);await save('aligned');
          await press('Space');await bands(38);await press('f');await pos('f08');
          const entry=await read();
          assert.equal(entry.hot_from,8);
          assert.equal(entry.link,14);
          await save('bridge');
          await bands(20);
          await p.keyboard.down('Shift');await p.keyboard.down('w');
          await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()).run.link===-1,null,{timeout:360000});
          await p.keyboard.up('w');await p.keyboard.up('Shift');
          await bands(14);
          assert.equal((await read()).hot_from,8);
        }
        await save('success');
      }
    }
    assert.deepEqual(errors,[]);
    if(!track?.trial)assert.ok(await p.evaluate(()=>window.clips.some(e=>e[2]==='running')),'sounds after user gesture');
    if(k==='single')assert.deepEqual([...new Set(all)],['solo.html']);
    else assert.ok(['post.pck','post.wasm','post.js'].every(n=>all.includes(n)));
    console.log('PASS',k,Math.round((Date.now()-start)/1000)+'s',JSON.stringify(await status()));
  }catch(e){
    console.error('check stopped',k,stage,errors.slice(0,6));
    try{console.error(JSON.stringify(await status()));await save('error')}catch{}
    throw e;
  }finally{await c.close()}
}
(async()=>{
  await new Promise(r=>server.listen(0,'127.0.0.1',r));
  const browser=await chromium.launch({headless:true,executablePath:process.env.CHROME||'/usr/bin/chromium',args:['--enable-webgl',...(process.env.TEST_GL==='mesa'?['--use-gl=angle','--use-angle=gl','--ignore-gpu-blocklist']:['--use-angle=swiftshader','--enable-unsafe-swiftshader']),'--disable-dev-shm-usage','--autoplay-policy=user-gesture-required']});
  try{
    const url='http://127.0.0.1:'+server.address().port+pfx;
    let count=0;
    for(const k of states){
      try{await exercise(browser,url,k);count++}
      catch(e){console.error(String(e).slice(0,420));process.exitCode=1}
    }
    console.log('Browser runs',count,'/',states.length);
  }finally{await browser.close();server.close()}
})().catch(e=>{server.close();console.error(e);process.exitCode=1});
