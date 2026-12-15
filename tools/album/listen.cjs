// Default to a memory-backed, network-offline test origin. Some managed browsers
// block file: navigation entirely. On a machine allowing it, ALBUM_FILE_URL=1
// exercises the real file: URL. Neither mode starts or needs a server.
// PLAY_RATE=1 plays every sample in real time. By default, quickly exercise all
// natural ended events by seeking near each tail. PLAY_RATE=4 decodes in full at 4x.
const path=require('node:path'),fs=require('node:fs'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const {pathToFileURL,fileURLToPath}=require('node:url');
const {chromium}=require('playwright-core');
const dir=path.resolve(process.argv[2]),stage=path.join(dir,'edition'),target=path.join(stage,'听潮室.html');
const speed=Number(process.env.PLAY_RATE||0),rows=JSON.parse(fs.readFileSync(path.join(dir,'masters.json'),'utf8'));
const names=rows.map(x=>'Music/'+String(x.number).padStart(2,'0')+' '+x.title+'.flac');
const hash=file=>crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const files=process.env.ALBUM_FILE_URL==='1',origin='http://127.0.0.1/';
const localURL=file=>files?pathToFileURL(file).href:new URL(path.basename(file),origin).href;
const localPath=url=>files?fileURLToPath(url):path.resolve(stage,decodeURIComponent(new URL(url).pathname.slice(1)));
const types={'.html':'text/html; charset=utf-8','.jpg':'image/jpeg','.webp':'image/webp','.woff2':'font/woff2','.flac':'audio/flac'};
async function verify(){
 const browser=await chromium.launch({
   ...(process.env.CHROME?{executablePath:process.env.CHROME}:
      fs.existsSync('/usr/bin/chromium')?{executablePath:'/usr/bin/chromium'}:{channel:'chrome'}),
   headless:true,args:['--disable-background-networking','--disable-dev-shm-usage','--disable-gpu']
 });
 try{
  const p=await browser.newPage({viewport:{width:1366,height:768},offline:true});
  p.setDefaultTimeout(22000);
  const external=[],errors=[],requests=new Set();
  if(!files)await p.route('**/*',async route=>{
   const r=route.request();
   if(!r.url().startsWith(origin))return route.abort();
   const file=localPath(r.url());
   if(!file.startsWith(stage+path.sep)||!fs.existsSync(file)||!types[path.extname(file)])return route.fulfill({status:404});
   const data=fs.readFileSync(file),range=r.headers().range;
   const headers={'Content-Type':types[path.extname(file)],'Accept-Ranges':'bytes'};
   if(!range)return route.fulfill({status:200,headers,body:data});
   const [,a,b]=/^bytes=(\d+)-(\d*)$/.exec(range);
   const last=b?Math.min(data.length-1,+b):data.length-1;
   if(+a>last)return route.fulfill({status:416});
   headers['Content-Range']='bytes '+a+'-'+last+'/'+data.length;
   return route.fulfill({status:206,headers,body:data.subarray(+a,last+1)});
  });
  p.on('request',r=>{
   if(r.url().startsWith(files?'file:':origin)){
    const file=path.relative(stage,localPath(r.url())).split(path.sep).join('/');
    if(file.startsWith('..'))external.push(file);
    requests.add(file);
   }else external.push(r.url())
  });
  p.on('pageerror',error=>{console.error(error);errors.push(error.message)});
  p.on('console',msg=>{if(msg.type()==='error'){console.error(msg.text());errors.push(msg.text())}});
  await p.goto(localURL(target),{waitUntil:'load'});
  await p.evaluate(async()=>{await document.fonts.ready;await document.getElementById('cover').decode()});
  await p.waitForFunction(()=>document.querySelectorAll('#rows button').length===11&&document.querySelector('audio').readyState>=2);
  const screenshot=async name=>p.screenshot({path:path.join(dir,name+'.jpg'),quality:95,animations:'disabled',fullPage:true});
  const layout=[];
  for(const [w,h] of [[1366,768],[1920,1080],[1280,720],[1024,640],[800,600],[768,576],[390,844],[360,740],[320,690]]){
   await p.setViewportSize({width:w,height:h});
   const box=await p.evaluate(()=>{
    const clipped=[...document.querySelectorAll('.track,.place,.legend,.length,#book,#deck,#modeText')].filter(x=>x.scrollWidth>x.clientWidth+1).map(x=>x.className||x.id);
    const rect=id=>document.getElementById(id).getBoundingClientRect();
    const a=rect('deck'),b=rect('book');
    return {width:innerWidth,height:innerHeight,pageWidth:document.documentElement.scrollWidth,
      pageHeight:document.documentElement.scrollHeight,clipped,
      overlap:a.right>b.left&&a.bottom>b.top,
      fonts:[...document.fonts].map(f=>f.status)}
   });
   if(w===390||w===1366||w===1024||w===800||w===320)await screenshot('review-'+w);
   console.log('View',w,h,box.pageWidth,box.pageHeight,box.clipped);
   assert.equal(box.pageWidth,w,'Horizontal scrollbar');
   assert.equal(box.overlap,false,'Paper over the controls');
   assert.deepEqual(box.fonts,['loaded','loaded'],'Offline fonts');
   assert.deepEqual(box.clipped,[],'Clipped text');
   layout.push(box);
  }
  await p.setViewportSize({width:1366,height:768});
  const track=async i=>{
   await p.waitForFunction(i=>{
    const a=document.querySelector('audio');
    return a.readyState>=2&&!a.paused&&a.currentTime>.023&&document.querySelectorAll('#rows button')[i].getAttribute('aria-current')==='true';
   },i);
   const data=await p.evaluate(()=>{
    const a=document.querySelector('audio');return {duration:a.duration,src:a.currentSrc,title:document.querySelector('#name').textContent}
   });
   assert.equal(data.title,rows[i].title);assert.ok(Math.abs(data.duration-rows[i].frames/32000)<.001,'Browser duration mismatch');
   assert.equal(localPath(data.src),path.join(stage,names[i]));
   return names[i];
  };
  const tail=()=>p.evaluate(()=>{const a=document.querySelector('audio');a.currentTime=a.duration-.21});
  const click=selector=>p.locator(selector).click(),press=key=>p.keyboard.press(key);
  await click('#play');await track(0);
  await click('#play');assert(await p.evaluate(()=>document.querySelector('audio').paused));
  await press('Space');await track(0);
  await press('ArrowRight');
  assert(await p.evaluate(()=>document.querySelector('audio').currentTime>=5));
  await click('#next');await track(1);
  await click('#prev');await track(0);
  await press('PageUp');await track(10);
  await press('PageDown');await track(0);
  await click('#mute');assert(await p.evaluate(()=>document.querySelector('audio').muted));
  await press('m');assert(await p.evaluate(()=>!document.querySelector('audio').muted));
  await p.locator('#gain').press('ArrowLeft');
  assert.equal(await p.evaluate(()=>document.querySelector('audio').volume),.81);
  await p.locator('#seek').press('Home');
  assert(await p.evaluate(()=>document.querySelector('audio').currentTime<1));
  await click('#mode');await click('#rows li:last-child button');await track(10);
  await tail();await track(0);
  await press('r');
  await click('#rows li:nth-child(9) button');await track(8);
  await tail();
  await p.waitForFunction(()=>{const a=document.querySelector('audio');return a.currentTime>.012&&a.currentTime<2&&!a.paused});
  await track(8);
  await screenshot('review-live');
  await press('r');
  assert.equal(await p.locator('#modeText').innerText(),'顺序播放');
  await p.evaluate(rate=>{
   const a=document.querySelector('audio');
   window.completed=[];window.stalls=[];
   a.addEventListener('ended',()=>window.completed.push(a.currentTime),{capture:true});
   a.addEventListener('stalled',()=>window.stalls.push(a.currentSrc));
   if(rate>0){a.defaultPlaybackRate=rate;a.playbackRate=rate}
  },speed);
  const started=Date.now();
  await click('#rows li:first-child button');
  const sequential=[];
  for(let i=0;i<names.length;i++){
   sequential.push(await track(i));
   console.log('Decoded',sequential.at(-1));
   if(!speed)await tail();
   await p.waitForFunction(n=>window.completed.length>=n,i+1,{timeout:speed?Math.ceil(rows[i].frames/32/speed)+30000:16000});
  }
  const elapsed=(Date.now()-started)/1000;
  assert.deepEqual(sequential,names);
  const ended=await p.evaluate(()=>({paused:document.querySelector('audio').paused,
     durations:window.completed,stalls:window.stalls,errors:document.querySelector('#message').textContent}));
  assert(ended.paused&&ended.errors==='');
  for(const [i,seconds] of ended.durations.entries())assert(Math.abs(seconds-rows[i].frames/32000)<.005,'Natural ending time');
  assert.deepEqual(ended.stalls,[]);
  await click('#play');await track(0);
  assert.deepEqual(errors,[]);assert.deepEqual(external,[]);
  assert(names.every(n=>requests.has(n)));
  const report={html_sha256:hash(target),browser:browser.version(),external_requests:external.length,
    html_mode:files?'offline file:':'offline in-memory HTTP responses',sequential,elapsed,rate:speed||'tail seeks',ended,layout,
    controls:['pause','resume','previous','next','clock seek','volume','mute','single loop','all loop','stop at end','restart','keyboard']};
  fs.writeFileSync(path.join(dir,'listen.json'),JSON.stringify(report,null,2)+'\n');
  console.log('Offline verification passed',elapsed,'s')
 } finally{await browser.close()}
}
verify().catch(e=>{console.error(e);process.exitCode=1});
