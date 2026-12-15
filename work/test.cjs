const {chromium}=require('playwright-core'),path=require('path'),url=require('url');
(async()=>{
 let b=await chromium.launch({...(process.env.CHROME?{executablePath:process.env.CHROME}:require('node:fs').existsSync('/usr/bin/chromium')?{executablePath:'/usr/bin/chromium'}:{channel:'chrome'}),headless:true,args:['--enable-unsafe-swiftshader','--disable-background-networking']});
 try{
 let p=await b.newPage({viewport:{width:+process.env.WIDTH||1280,height:+process.env.HEIGHT||720}});
 p.on('pageerror',e=>console.error(e));p.on('console',m=>console.log(m.type(),m.text().slice(0,1000)));
 await p.goto(url.pathToFileURL(path.resolve(__dirname,process.argv[2]==='draft'?'draft.html.tmp.html':'../outputs/烬月.html')).href+'#qa');
 await p.waitForFunction(()=>window.ready,{},{timeout:120000});
 async function shot(name){await p.screenshot({path:path.resolve(__dirname,name+'.jpg'),quality:93,timeout:100000})}
 console.log(await p.evaluate(()=>[gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL),gl.getError()]));
 if(process.argv[3])await require('./'+process.argv[3])(p,shot);
 else await shot(process.argv[2]||'start')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
