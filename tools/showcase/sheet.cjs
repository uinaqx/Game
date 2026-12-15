// A contact sheet of four unaltered 16:9 screens from screens.cjs.
const {chromium}=require('playwright-core');
const fs=require('node:fs'),path=require('node:path');
(async()=>{
 const root=path.resolve(__dirname,'../../outputs');
 const from=path.resolve(process.env.CAPTURES||path.join(root,'tests'));
 const source=name=>path.join(from,'AshenMoon-'+name+'.jpg');
 const image=name=>'data:image/jpeg;base64,'+fs.readFileSync(source(name)).toString('base64');
 const browser=await chromium.launch({
  headless:true,...(process.env.CHROME?{executablePath:process.env.CHROME}:fs.existsSync('/usr/bin/chromium')?{executablePath:'/usr/bin/chromium'}:{channel:'chrome'}),
  args:['--disable-background-networking','--disable-dev-shm-usage']
 });
 try{
  const page=await browser.newPage({viewport:{width:1612,height:912}});
  await page.setContent('<!doctype html><style>body{margin:4px;display:grid;grid-template-columns:800px 800px;gap:4px;background:#e5d6b4}img{display:block;width:800px;height:450px}</style>'+
    ['Title','Cape','Map','Pause'].map(n=>'<img src="'+image(n)+'">').join(''));
  await page.evaluate(async()=>Promise.all(Array.from(document.images,async el=>{
   await el.decode();if(el.naturalWidth*9!==el.naturalHeight*16)throw Error('Different aspect ratio')
  })));
  await page.screenshot({path:path.join(root,'AshenMoon-Interface.jpg'),quality:97});
  for(const n of ['Title','Cape'])fs.copyFileSync(source(n),path.join(root,path.basename(source(n))));
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
