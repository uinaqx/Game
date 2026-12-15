// Offline album builder. Original game captures are copied byte for byte.
// Only the directory sheet is rendered separately from album.html.
'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),crypto=require('node:crypto');
const path=require('node:path'),{execFileSync}=require('node:child_process');
const {chromium}=require('playwright-core'),sharp=require('../../desktop/node_modules/sharp');
sharp.concurrency(1);
const scenes=require('./scenes.cjs'),captions=require('./captions.cjs');
const home=path.resolve(__dirname,'../..'),scratch=path.resolve(home,'../scratch/gallery');
const frames=path.resolve(process.env.CAPTURES||path.join(scratch,'edition'));
const dest=path.resolve(scratch,'AshenMoon-Gallery');
const archive=path.resolve(home,'outputs/AshenMoon-Gallery.zip');
const dim=[1920,1080],keys=Object.keys(scenes),hash=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const out=(name,data)=>{fs.writeFileSync(path.join(dest,name),data);entries.push(name)};
const entries=[],links=[],summary=[],metrics=[];
const escape=text=>text.replace(/[&"<>]/g,k=>({'&':'&amp;','"':'&quot;','<':'&lt;','>':'&gt;'}[k]));
(async()=>{
 assert.deepEqual(keys,Object.keys(captions));
 assert.ok(keys.length>=12&&keys.length<=16);
 for(const dir of ['frames','paper'])fs.mkdirSync(path.join(dest,dir),{recursive:true});
 let hudCount=0,sourceHash=null;
 for(const [i,name] of keys.entries()){
  const source=path.join(frames,name),file='frames/'+name+'.jpg';
  const [title,type,detail]=captions[name],num=String(i+1).padStart(2,'0');
  assert.ok(/^[a-zA-Z0-9-]+$/.test(name)&&name.startsWith(num+'-'));
  const json=JSON.parse(fs.readFileSync(source+'.json','utf8'));
  assert.equal(json.name,name);
  assert.match(json.edition,/^[a-f0-9]{64}$/);
  if(sourceHash===null)sourceHash=json.edition;
  assert.equal(json.edition,sourceHash,name+' was captured from another build');
  assert.equal(json.quality,1,name);
  assert.deepEqual([json.W,json.H],dim,name);
  assert.deepEqual(json.view,dim,name);
  assert.deepEqual(json.args,scenes[name],name);
  if((json.result.mode==='play'&&json.result.pose!=='rain')||json.result.mode==='courierRace')hudCount++;
  const jpeg=fs.readFileSync(source+'.jpg'),img=sharp(jpeg,{failOn:'warning'});
  const meta=await img.metadata();
  assert.equal(meta.format,'jpeg');assert.deepEqual([meta.width,meta.height],dim);
  const {channels,entropy,sharpness}=await img.stats();
  const luminance=channels.reduce((y,c,j)=>y+c.mean*[.2126,.7152,.0722][j],0);
  assert.ok(luminance>20&&luminance<236&&entropy>3.25,name+' frame lacks detail');
  metrics.push({name,luminance:Math.round(luminance),entropy:+entropy.toFixed(2),sharpness:+sharpness.toFixed(2),bytes:jpeg.length});
  out(file,jpeg);
  links.push('<a aria-haspopup="dialog" href="'+file+'" data-name="'+escape(title)+'" data-type="'+escape(type)+'" data-detail="'+escape(detail)+'"><figure><img src="'+file+'" width="'+dim[0]+'" height="'+dim[1]+'" alt="'+escape(detail)+'"><figcaption><b>'+num+'</b> '+escape(title)+'<small>'+escape(type)+'</small></figcaption></figure></a>');
  summary.push(num+'　'+title+'　·　'+type+'\n'+detail)
 }
 assert.ok(hudCount>=6);
 console.table(metrics);
 fs.writeFileSync(path.join(scratch,'verification.json'),JSON.stringify({sourceHash,dim,hudCount,metrics},null,2));
 // file:// font loading varies by browser. Bundle the game fonts and paper in
 // the page, leaving the original license texts readable as separate files.
 let album=fs.readFileSync(path.join(__dirname,'album.html'),'utf8')
  .replace('@@COUNT@@',keys.length).replace('@@DIM@@',dim.join(' × ')).replace('@@LINKS@@',links.join('\n'));
 for(const name of ['Title','Brush','Song']){
  const file=name+'.LICENSE';out('paper/'+file,fs.readFileSync(path.join(home,'work/fonts',file)));
  const font=fs.readFileSync(path.join(home,'work/fonts',name+'.woff2')).toString('base64');
  album=album.replace('paper/'+name+'.woff2','data:font/woff2;base64,'+font)
 }
 const texture=fs.readFileSync(path.join(home,'work/interface/vellum.webp')).toString('base64');
 album=album.replace('paper/vellum.webp','data:image/webp;base64,'+texture);
 assert.equal(album.includes('@@'),false);
 out('index.html',album);
 const browser=await chromium.launch({
  ...(process.env.CHROME?{executablePath:process.env.CHROME}:fs.existsSync('/usr/bin/chromium')?{executablePath:'/usr/bin/chromium'}:{channel:'chrome'}),
  headless:true,args:['--disable-gpu','--disable-background-networking','--disable-dev-shm-usage']
 });
 try{
  const p=await browser.newPage({viewport:{width:2000,height:1680}}),errors=[];
  p.on('pageerror',e=>errors.push(e.message));
  // Chromium on managed machines can reject all file:// navigations. Fulfil
  // only archive members from memory on a local test origin, with no server.
  const origin='http://127.0.0.1/gallery/';
  await p.route('**/*',route=>{
   const url=route.request().url(),file=url.slice(origin.length);
   if(!url.startsWith(origin)||!entries.includes(file)){errors.push(url);return route.abort()}
   return route.fulfill({body:fs.readFileSync(path.join(dest,file)),contentType:file.endsWith('.html')?'text/html; charset=utf-8':'image/jpeg'})
  });
  p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
  await p.goto(origin+'index.html');
  const check=async w=>{
   if(w)await p.setViewportSize({width:w,height:Math.ceil(w*.75)});
   const sample=await p.evaluate(async()=>{
    await document.fonts.ready;
    const pictures=[...document.querySelectorAll('nav img')];
    await Promise.all(pictures.map(a=>a.decode()));
    return [document.documentElement.scrollWidth-innerWidth,pictures.length,[...document.querySelectorAll('figcaption')].filter(e=>e.scrollWidth>e.clientWidth+1).length]
   });
   assert.deepEqual(sample,[0,keys.length,0])
  };
  await check();
  await p.addStyleTag({content:'footer span{display:none}footer{justify-content:flex-end;margin-top:.92em}'});
  const bottom=await p.evaluate(()=>Math.ceil(document.querySelector('main').getBoundingClientRect().bottom)+25);
  await p.setViewportSize({width:2000,height:bottom});
  out('Overview.jpg',await p.screenshot({type:'jpeg',quality:96}));
  await p.reload();
  for(const w of [1440,1024,768,412,320]){
   await check(w);
   await p.locator('nav a').first().click();
   const validate=async n=>{
    const current=await p.evaluate(async()=>{
     const dialog=document.querySelector('dialog'),img=document.querySelector('#photo');
     await img.decode();
     return [dialog.open,img.src.split('/').pop(),dialog.scrollWidth<=dialog.clientWidth+1,document.querySelector('#bottom').scrollWidth<=innerWidth+1]
    });
    assert.deepEqual(current,[true,keys[n]+'.jpg',true,true],w+' dialog')
   };
   await validate(0);
   await p.keyboard.press('ArrowLeft');await validate(keys.length-1);
   await p.keyboard.press('ArrowRight');await validate(0);
   await p.keyboard.press('End');await validate(keys.length-1);
   await p.keyboard.press('Home');await validate(0);
   await p.keyboard.press('Escape');await p.waitForSelector('dialog',{state:'hidden'});
  }
  assert.deepEqual(errors,[]);
 }finally{await browser.close()}
 out('截图导读.txt','\uFEFF'+[
  '烬月 · 墨海绘卷　　实机图录',
  '解压整个文件夹后，打开 index.html 浏览。方向键翻页，Esc 返回。点击放大后的图片，可在新标签页查看原图。Overview.jpg 是整册缩略图，frames 文件夹保存 '+keys.length+' 幅 '+dim.join(' × ')+' 原始截图。',
  '本册取自游戏开发版，使用本地 Chromium 和 WebGL 渲染。每幅独立取景，未对原图做后期补画或调色。',
  '探索、战斗与飞行共 '+hudCount+' 幅，保留正常游玩界面。探索与战斗预设存档进度、成就记录、位置及资源，按游戏时钟分步运行。飞行用脚本输入方向。每幅画面单独取景，未录制连续通关过程。',
  '留影使用游戏内镜头手动构图并隐藏界面。过场与招式取自游戏内实时运镜。海图和手札展示游戏中的菜单。',
  ...summary,
  '图录使用游戏自带字体与纸纹。字体许可见 paper 文件夹。'
 ].join('\n\n').replaceAll('\n','\r\n')+'\r\n');
 out('SHA256SUMS.txt',entries.map(f=>hash(fs.readFileSync(path.join(dest,f)))+'  '+f+'\n').join(''));
 // Build from the explicit list. A previous edition, log or source file cannot leak into the archive.
 const code=`import sys, zipfile, json, pathlib
d=pathlib.Path(sys.argv[1])
z=pathlib.Path(sys.argv[2])
files=json.load(sys.stdin)
tmp=d.parent/'pack.tmp'
with zipfile.ZipFile(tmp,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=4) as o:
    for name in files:
        key=d.name+'/'+name
        method=zipfile.ZIP_STORED if name.endswith(('.jpg','.webp','.woff2')) else zipfile.ZIP_DEFLATED
        o.write(d/name,key,compress_type=method)
with zipfile.ZipFile(tmp) as o:
    assert o.testzip() is None and len(o.infolist())==len(files)
    for f in files:
        assert (d/f).read_bytes()==o.read(d.name+'/'+f)
tmp.replace(z)`;
 execFileSync('python3',['-c',code,dest,archive],{input:JSON.stringify(entries)});
 console.log(JSON.stringify({frames:keys.length,hudCount,bytes:fs.statSync(archive).size,sha256:hash(fs.readFileSync(archive))}))
})().catch(e=>{console.error(e);process.exitCode=1})
