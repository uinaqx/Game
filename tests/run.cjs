// Desktop Chromium, deterministic frame stepping, no server outside the loopback interface.
const {chromium}=require('playwright-core'),fs=require('node:fs'),http=require('node:http'),path=require('node:path');
const base=path.resolve(__dirname,'../outputs'),html=path.resolve(process.env.HTML||path.join(base,'烬月.html'));
const out=path.resolve(process.env.CAPTURES||path.join(base,'tests'));
fs.mkdirSync(out,{recursive:true});
const source=fs.readFileSync(html),server=http.createServer((req,res)=>{
 if(req.url==='/favicon.ico')return res.writeHead(204).end();
 if(req.url!=='/')return res.writeHead(404).end();
 res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'}).end(source)
});
const step=process.env.LIVE!=='1',v={width:+process.env.WIDTH||960,height:+process.env.HEIGHT||540};
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await chromium.launch({
  ...(process.env.CHROME?{executablePath:process.env.CHROME}:fs.existsSync('/usr/bin/chromium')?{executablePath:'/usr/bin/chromium'}:{channel:'chrome'}),
  headless:true,args:['--enable-unsafe-swiftshader','--disable-background-networking','--disable-dev-shm-usage']
 });
 try{
  const p=await browser.newPage({viewport:v});p.setDefaultTimeout(80000);
  const errors=[];p.on('pageerror',e=>{console.error(e);errors.push(e.message)});
  p.on('console',m=>{if(m.type()==='error'){console.error(m.text().slice(0,500));errors.push(m.text().slice(0,180))}});
  if(step)await p.addInitScript((quality)=>{
   const anim=window.requestAnimationFrame.bind(window);
   window.requestAnimationFrame=fn=>fn.name==='frame'?1:anim(fn);
   const context=HTMLCanvasElement.prototype.getContext;
   HTMLCanvasElement.prototype.getContext=function(k,opt){return context.call(this,k,k==='webgl2'?{...opt,preserveDrawingBuffer:true}:opt)};
   if(quality!==null)localStorage.setItem('ashmoon.q',String(quality))
  },process.env.DETAIL??null);
  await p.goto('http://127.0.0.1:'+server.address().port+'/#qa');
  await p.waitForFunction(()=>window.ready||document.querySelector('#status')?.textContent.includes('未能'),{},{polling:100,timeout:120000});
  if(!(await p.evaluate(()=>window.ready)))throw Error(await p.locator('#status').textContent());
  async function shot(name){
   await p.screenshot({path:path.join(out,name+'.jpg'),quality:96,animations:'disabled',timeout:120000});
   if(await p.evaluate(()=>gl.getError()||gl.isContextLost()))throw Error('GL '+name);
   console.log(name)
  }
  console.log('ready',await p.evaluate(()=>[W,H,lands.length,roads.length,Object.keys(meshes).length]));
  for(const file of process.argv.slice(2))await require(path.resolve(file))(p,shot);
  if(!process.argv[2])await shot('home');
  if(errors.length)throw Error(errors.join('\n'));
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close());
