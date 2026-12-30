/** Web launcher acceptance. Serves the upload ZIP in memory on a temporary local
 * origin, then the single file on a separate isolated browser profile.
 * Run: node tests/host.cjs [--out DIR] [--shots DIR] [--mock|--real|--saves-only] [--toy-only]
 */
'use strict';
const {chromium}=require('playwright-core');
const {execFileSync}=require('node:child_process');
const fs=require('node:fs');
const path=require('node:path');
const http=require('node:http');
const assert=require('node:assert/strict');

const argv=process.argv.slice(2);
const option=k=>argv.includes(k) ? argv[argv.indexOf(k)+1] : undefined;
const root=path.resolve(__dirname,'..');
const full=path.basename(root)==='zero'&&fs.existsSync(path.resolve(root,'../toy/project.godot'));
const out=path.resolve(option('--out')||path.join(root,full?'../outputs':'outputs'));
const shots=option('--shots')||process.env.POST_TEST_OUT;
const archive=path.join(out,'零点二秒-Toy.zip');
const preview=path.join(out,'零点二秒-离线试玩.html');
const prefix='/toy/point-two/';
const second='/toy/point-two-copy/';
const py=process.env.PYTHON||'python';
const cmd=(code,...args)=>execFileSync(py,['-c','import sys, zipfile; z=zipfile.ZipFile(sys.argv[1]); '+code,archive,...args],
  {maxBuffer:256*1024*1024});
const names=JSON.parse(cmd('import json;print(json.dumps(z.namelist()))').toString());
assert.equal(names.length,12);
assert.equal(names[0],'index.html');
const content=new Map();
function packet(name){
  if(!content.has(name))content.set(name,cmd('sys.stdout.buffer.write(z.read(sys.argv[2]))',name));
  return content.get(name);
}
const mime={html:'text/html; charset=utf-8',js:'text/javascript; charset=utf-8',css:'text/css; charset=utf-8',svg:'image/svg+xml',
  wasm:'application/wasm',txt:'text/plain; charset=utf-8',pck:'application/octet-stream'};
const shellStub="window.Engine=class {static isWebGLAvailable(){return true} constructor(opts){window.opt=opts}startGame(){window.opt.onProgress(32,49);return new Promise(()=>{})}}";
function serve(req,res) {
  const scope=[prefix,second].find(p=>req.url.startsWith(p));
  if(!scope)return res.writeHead(404).end();
  const name=req.url.slice(scope.length)||'index.html';
  const isPreview=name==='preview.html';
  if(!isPreview&&!names.includes(name))return res.writeHead(404).end();
  const csp=["default-src 'none'","script-src 'self' 'wasm-unsafe-eval' blob:"+(isPreview?" 'unsafe-inline'":""),
    "worker-src 'self' blob:","connect-src 'self' data: blob:","img-src 'self' data: blob:","font-src 'self'",
    "media-src 'self' data: blob:","style-src 'self' 'unsafe-inline'","base-uri 'none'","form-action 'none'"].join('; ');
  const payload=isPreview?fs.readFileSync(preview):packet(name);
  res.writeHead(200,{'Content-Type':mime[name.split('.').pop()],'Content-Security-Policy':csp,
    'Content-Length':payload.length,'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
  res.end(payload);
}
async function shot(p,tag) {
  if(!shots)return;
  fs.mkdirSync(shots,{recursive:true});
  await p.screenshot({path:path.join(shots,'host-'+tag+'.jpg'),quality:90,timeout:180000});
}
const server=http.createServer(serve);
async function checkNetwork(c,base,stub=false){
  const blocked=[],seen=[];
  await c.route('**/*',route=>{
    const url=route.request().url();
    if(!url.startsWith(base)){blocked.push(url);return route.abort()}
    const asset=url.slice(base.length);
    seen.push(asset);
    if(stub&&asset==='post.js')return route.fulfill({status:200,contentType:'text/javascript',body:shellStub});
    return route.continue();
  });
  return {blocked,seen};
}
async function positions(p,insets,fail=false){
  return p.evaluate(({insets,fail})=>{
    const invalid=[];
    for(const id of fail?['.status','#step','#retry']:['.stamp','h1','.status','#rail','#ratio','.tip']){
      const e=document.querySelector(id);
      if(!e||!e.getClientRects().length)continue;
      const b=e.getBoundingClientRect();
      if(b.top<insets.top-1||b.left<insets.left-1||
         b.right>innerWidth-insets.right+1||b.bottom>innerHeight-insets.bottom+1||
         e.scrollWidth>e.clientWidth+1)invalid.push([id,Math.round(b.left),Math.round(b.top),Math.round(b.width),Math.round(b.height)]);
    }
    return invalid;
  },{insets,fail});
}
async function mock(browser,base) {
  const c=await browser.newContext({locale:'zh-CN',reducedMotion:'reduce',hasTouch:true});
  const {blocked}=await checkNetwork(c,base,true);
  try{
    const p=await c.newPage();
    const issues=[];
    p.on('pageerror',e=>issues.push(String(e)));
    p.on('console',m=>{if(m.type()==='error')issues.push(m.text())});
    await p.addInitScript(()=>{
      window.toy={
        isSupport:async key=>key==='getContainerState'||key==='onContainerChange',
        onContainerChange:fn=>{window.sendInsets=fn;return ()=>{}},
        getContainerState:async()=>({deviceType:'phone',safeAreaInsets:{top:0,left:0,right:0,bottom:0}})
      };
    });
    await p.goto(base);
    await p.waitForFunction(()=>window.opt&&window.sendInsets);
    await p.evaluate(()=>opt.onProgress(0,0));
    assert.equal(await p.locator('#ratio').innerText(),'63%');
    const cases=[
      [1280,720,0,0,0,0],[1680,900,0,0,0,0],[1024,768,0,0,0,0],
      [390,844,53,0,0,34],[844,390,0,47,47,24],[360,640,32,0,0,17],
      [320,568,20,0,0,14],[568,320,0,27,27,12],[720,720,0,0,0,0],
      [768,1024,24,0,0,20],[915,412,0,44,0,24],[480,300,0,34,0,12]
    ];
    const layouts=async fail=>{
      for(const [width,height,top,left,right,bottom] of cases){
        await p.setViewportSize({width,height});
        const insets={top,left,right,bottom};
        const live=await p.evaluate(safeArea=>{
          sendInsets({safeArea});
          return [PostOffice.left,PostOffice.top,PostOffice.right,PostOffice.bottom];
        },insets);
        assert.deepEqual(live,[left/width,top/height,right/width,bottom/height]);
        const overflow=await positions(p,insets,fail);
        assert.deepEqual(overflow,[],JSON.stringify({width,height,fail,overflow}));
        if([1280,390,844,320].includes(width))await shot(p,(fail?'error-':'splash-')+width);
      }
    };
    await layouts(false);
    await p.evaluate(()=>{opt.onProgress(49,49);opt.onProgress(0,0)});
    assert.equal(await p.locator('#ratio').innerText(),'96%');
    await p.evaluate(()=>PostOffice.ready());
    await p.waitForSelector('#splash',{state:'detached'});
    assert.equal(await p.evaluate(()=>document.activeElement===document.querySelector('#game')),true);
    await p.evaluate(()=>document.querySelector('#game').dispatchEvent(new Event('webglcontextlost',{cancelable:true})));
    await p.waitForSelector('#retry:visible');
    assert.equal(await p.locator('#rail').isVisible(),false);
    await layouts(true);
    await Promise.all([p.waitForNavigation(),p.click('#retry')]);
    assert.equal(await p.locator('#retry').isVisible(),false);
    await p.evaluate(()=>{PostOffice.ready();requestAnimationFrame(()=>opt.onExit(2))});
    await p.waitForSelector('#retry:visible');
    // The page must still show the error after the fade-removal timer expires.
    await p.waitForTimeout(450);
    assert.equal(await p.locator('#retry').isVisible(),true);
    for(const kind of ['wasm','simd','webgl','launcher']){
      const q=await c.newPage();
      await q.addInitScript(k=>{
        if(k==='wasm')window.WebAssembly=undefined;
        if(k==='simd')WebAssembly.validate=()=>false;
        if(k==='webgl')Object.defineProperty(window,'Engine',{configurable:true,set(){},get(){return {isWebGLAvailable:()=>false}}});
        if(k==='launcher')Object.defineProperty(window,'Engine',{configurable:true,set(){},get(){return undefined}});
      },kind);
      await q.goto(base);
      await q.waitForSelector('#retry:visible');
      assert.match(await q.locator('#step').innerText(),kind==='launcher'?/引擎/:kind==='webgl'?/WebGL/:/WebAssembly/);
      await q.close();
    }
    assert.deepEqual(issues,[]);
    assert.deepEqual(blocked,[]);
    console.log('PASS launcher · '+cases.length+' layouts in normal and failure mode · rotation · progress · retry · context loss · unsupported devices');
  }finally{await c.close()}
}
// Use one storage partition and two slugs on the same origin. A bridge-only
// test cannot catch a shared Emscripten /userfs backup database.
async function saves(browser,base) {
  const c=await browser.newContext({locale:'zh-CN',viewport:{width:650,height:368}});
  const {blocked}=await checkNetwork(c,new URL('/toy/',base).href);
  const issues=[];
  try {
    const p=await c.newPage();
    p.setDefaultTimeout(240000);
    p.on('pageerror',e=>issues.push(String(e)));
    p.on('console',msg=>{if(msg.type()==='error')issues.push(msg.text().slice(0,150))});
    // Lower the cost on software WebGL. Do not seed a run, local save or
    // achievement. Every stored checkpoint comes from an actual new game.
    await c.addInitScript(()=>Object.defineProperty(navigator,'maxTouchPoints',{value:1}));
    async function boot(url,tag) {
      await p.goto(url,{waitUntil:'domcontentloaded'});
      await p.waitForFunction(()=>!document.getElementById('splash'));
      await shot(p,tag);
    }
    const read=()=>p.evaluate(()=>JSON.parse(PostOffice.readLocal()||'null'));
    async function firstCheckpoint(){
      await p.keyboard.press('Enter');
      await p.waitForFunction(()=>JSON.parse(PostOffice.readLocal()||'{}').run?.at===0);
      await p.keyboard.press('p');
      const key=await p.evaluate(()=>PostOffice.storageKey);
      const db='/userfs:'+key;
      await p.waitForFunction(async name=>{
        if(!(await indexedDB.databases()).some(item=>item.name===name))return false;
        const handle=await new Promise((yes,no)=>{
          const op=indexedDB.open(name);op.onsuccess=()=>yes(op.result);op.onerror=no;
        });
        try{
          const paths=await new Promise((yes,no)=>{
            const req=handle.transaction('FILE_DATA','readonly').objectStore('FILE_DATA').getAllKeys();
            req.onsuccess=()=>yes(req.result);req.onerror=no;
          });
          return paths.some(path=>path.endsWith('/zero02.json'));
        }finally{handle.close()}
      },db);
      const seed=(await read()).run.seed_no;
      assert.ok(Number.isInteger(seed)&&seed>=5);
      return seed;
    }
    await boot(base,'first-deployment');
    assert.equal(await read(),null);
    const a=await firstCheckpoint();
    // Simulate an unavailable primary store on the next load.
    await p.evaluate(()=>localStorage.removeItem(PostOffice.storageKey));
    await boot(new URL(second+'index.html',base).href,'other-deployment');
    assert.equal(await read(),null);
    const b=await firstCheckpoint();
    assert.notEqual(a,b,'independent campaigns on one origin');
    await boot(base+'index.html','restored-fallback');
    assert.equal(await read(),null);
    assert.equal(await firstCheckpoint(),a,'recover only the original deployment from IndexedDB');
    assert.deepEqual(blocked,[]);
    assert.deepEqual(issues,[]);
    console.log('PASS separate same-origin campaigns, directory / index alias, primary missing, IndexedDB restore');
  }finally{await c.close()}
}
async function live(browser,base,offline) {
  const c=await browser.newContext({locale:'zh-CN',viewport:{width:896,height:504},deviceScaleFactor:1});
  const {blocked,seen}=await checkNetwork(c,base);
  const issues=[];
  try{
    const p=await c.newPage();
    p.on('pageerror',e=>issues.push(String(e)));
    p.on('console',msg=>{if(msg.type()==='error')issues.push(msg.text())});
    p.on('response',r=>{if(r.status()>=400)issues.push(r.url()+' '+r.status())});
    p.on('requestfailed',r=>issues.push(r.url()+' '+r.failure()?.errorText));
    await p.goto(base+(offline?'preview.html':''),{waitUntil:'domcontentloaded',timeout:180000});
    await p.waitForFunction(()=>!document.getElementById('splash')||document.getElementById('splash').classList.contains('error'),
      null,{timeout:180000});
    const stage=await p.evaluate(()=>({
      err:document.getElementById('splash')?document.getElementById('step').textContent:'',
      focused:document.activeElement?.id, width:document.getElementById('game').width,
      height:document.getElementById('game').height, isolated:crossOriginIsolated,
      bridge:typeof window.PostOffice?.readLocal
    }));
    assert.equal(stage.err,'');
    assert.equal(stage.focused,'game');
    assert(stage.width>0&&stage.height>0&&!stage.isolated&&stage.bridge==='function');
    await shot(p,offline?'single':'upload');
    if(offline)assert.deepEqual([...new Set(seen)],['preview.html']);
    else for(const name of ['post.js','post.wasm','post.pck'])assert.ok(seen.includes(name),name);
    assert.deepEqual(blocked,[]);
    assert.deepEqual(issues,[]);
    console.log('PASS '+(offline?'standalone over HTTP':'ZIP under /toy/point-two/')+' · '+stage.width+'×'+stage.height+' · no cross-origin isolation · no external requests');
  }catch(err){
    if(issues.length)console.error(issues.slice(0,5));
    throw err;
  }finally{await c.close()}
}
(async()=>{
  const browser=await chromium.launch({headless:true,executablePath:process.env.CHROME||'/usr/bin/chromium',
    args:['--use-angle=swiftshader','--enable-webgl','--enable-unsafe-swiftshader','--disable-dev-shm-usage','--autoplay-policy=user-gesture-required']});
  try {
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
    const url='http://127.0.0.1:'+server.address().port+prefix;
    if(argv.includes('--saves-only')){await saves(browser,url);return}
    if(!argv.includes('--real'))await mock(browser,url);
    if(!argv.includes('--mock')) {
      await live(browser,url,false);
      if(!argv.includes('--toy-only'))await live(browser,url,true);
      await saves(browser,url);
    }
  }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
