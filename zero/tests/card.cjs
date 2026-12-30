/** Self-contained replay. No host API, storage or game canvas. */
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),http=require('node:http');
const {chromium}=require('playwright-core');
const out=path.resolve(process.argv[2]||process.env.POST_TEST_OUT||'outputs');
const app=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(app,fs.existsSync(path.join(app,'../toy/project.godot'))?'../outputs':'outputs','零点二秒-天台路线图.html'));
const host=http.createServer((req,res)=>{
 if(req.url!=='/toy-map/')return res.writeHead(404).end();
 res.writeHead(200,{'Content-Type':'text/html; charset=utf-8',
   'Content-Security-Policy':"default-src 'none'; base-uri 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'"});
 res.end(html)
});
(async()=>{
 fs.mkdirSync(out,{recursive:true});
 await new Promise(done=>host.listen(0,'127.0.0.1',done));
 const url='http://127.0.0.1:'+host.address().port+'/toy-map/';
 const b=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',headless:true});
 try{
  let clicks=0;
  const c=await b.newContext({viewport:{width:1300,height:948},locale:'zh-CN',deviceScaleFactor:1});
  const errors=[];
  await c.route('**/*',r=>{if(r.request().url()!==url){errors.push(r.request().url());return r.abort()}return r.continue()});
  const p=await c.newPage();
  p.on('pageerror',e=>errors.push(e.toString()));
  const still=async n=>p.screenshot({path:path.join(out,n+'.jpg'),quality:95,fullPage:true});
  const chosen=async h=>p.evaluate(selector=>document.querySelector(selector).textContent,h);
  const click=async id=>p.locator('#'+id).click({timeout:12000});
  await p.goto(url);
  assert.deepEqual(errors,[]);
  assert.equal(await p.locator('#jumps button').count(),22);
  assert.equal(await p.locator('#parts button').count(),5);
  assert.match(await chosen('#compare'),/0.41 秒/);
  assert.deepEqual((await p.locator('#parts .num').allTextContents()).slice(-5),['0.00','-0.57','+0.57','-0.51','+0.10']);
  assert.equal(await chosen('#tm'),'00:08.60');
  await click('back');assert.equal(await chosen('#tm'),'00:08.57');
  await click('ahead');assert.equal(await chosen('#tm'),'00:08.60');
  assert.equal(await chosen('#phase'),'起跳　/　TAKEOFF');
  await still('route-desk');
  await click('next');assert.match(await chosen('#goal'),/跳回屋顶/);
  await click('prev');assert.match(await chosen('#goal'),/第一条梁/);
  await click('again');
  await p.waitForFunction(()=>document.querySelector('#go').textContent==='播放',null,{timeout:45000});
  await click('go');
  await p.waitForFunction(()=>document.querySelector('#go').textContent==='暂停');
  await click('go');
  for(const [width,height] of [[320,568],[390,844],[632,900],[696,540],[844,390],[1280,800],[1920,1080]]){
   await p.setViewportSize({width,height});
   const result=await p.evaluate(()=>{
    let hidden=[...document.querySelectorAll('button,dd,time,h2,.num')].filter(x=>x.scrollWidth>x.clientWidth+3&&x.clientWidth>2).map(x=>x.textContent);
    return [document.documentElement.scrollWidth<=innerWidth+1,hidden]
   });
   assert.deepEqual(result,[true,[]],width+'px clipping '+JSON.stringify(result));
   assert.ok(await p.locator('.controls').evaluate(e=>e.clientHeight<48),'controls wrap at '+width);
   if(width===390||width===844||width===320)await still('route-'+width);
  }
  await p.setViewportSize({width:1180,height:895});
  for(const [route,count] of [['standard',24],['fast',22]]){
   await click(route);
   assert.equal(await p.locator('#jumps button').count(),count);
   for(let i=0;i<5;i++){
    await p.locator('#parts button').nth(i).evaluate(e=>e.click());
    assert.equal(await chosen('#sector'),'0'+(i+1)+' / 05');
    assert.equal(await p.locator('#parts button').nth(i).getAttribute('aria-current'),'step');
   }
   await p.evaluate(()=>window.scrollTo(0,0));
   for(let i=0;i<count;i++){
     await p.locator('#jumps button').nth(i).evaluate(e=>e.click());
     assert.equal(await chosen('#jumpname'),'第 '+(i+1)+' 跳 / '+count);
     assert.match(await chosen('#phase'),/起跳/);
     assert.ok(await p.locator('#space').evaluate(e=>e.classList.contains('held')));
     clicks++;
     if(route==='standard'&&i===6)await still('route-main');
     if(route==='fast'&&i===16)await still('route-beam2');
   }
   await p.locator('#range').evaluate(e=>{e.value=e.max;e.dispatchEvent(new Event('input'))});
   assert.equal(await chosen('#phase'),'已抵达值勤室');
   assert.equal(await chosen('#tm'),route==='fast'?'00:40.57':'00:40.98');
   assert.equal(await chosen('#metres'),'302.4 m');
   assert.ok(await p.locator('#ahead').isDisabled());
   assert.equal(await chosen('#go'),'从头播放');
   await click('prev');assert.equal(await chosen('#go'),'播放');
   await p.locator('#range').evaluate(e=>{e.value=e.max;e.dispatchEvent(new Event('input'))});
   await click(route==='fast'?'standard':'fast');
   assert.equal(await chosen('#phase'),'已抵达值勤室');
  }
  assert.equal(await p.evaluate(()=>localStorage.length),0);
  assert.deepEqual(errors,[]);
  console.log('PASS route guide',clicks,'takeoffs, 2 routes, 7 layouts, replay, timeline and offline network');
  await c.close();
 }finally{await b.close();host.close()}
})().catch(e=>{console.error(e);host.close();process.exitCode=1});
