// A standalone, local PNG readback. Tests alpha over every pixel and records the
// logotype's true occupied rectangle instead of trusting the exported viewBox.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright-core');
const cards=require('./sizes.cjs');
const sha256=bytes=>crypto.createHash('sha256').update(bytes).digest('hex');
async function check(bundle){
 const executablePath=process.env.CHROME||'/usr/bin/chromium';
 const browser=await chromium.launch({...(fs.existsSync(executablePath)?{executablePath}:{channel:'chrome'}),headless:true,args:['--disable-background-networking','--disable-dev-shm-usage']});
 try{
  const p=await browser.newPage();
  const records={};
  for(const {file,kind,w,h} of cards){
   const bytes=fs.readFileSync(path.join(bundle,file));
   if(bytes.readBigUInt64BE(0)!==0x89504e470d0a1a0an||bytes.readUInt32BE(16)!==w||bytes.readUInt32BE(20)!==h)throw Error('Dimension mismatch '+file);
   const result=await p.evaluate(async ({uri,w,h,isLogo})=>{
    const pic=new Image();pic.src=uri;await pic.decode();
    if(pic.naturalWidth!==w||pic.naturalHeight!==h)throw Error('Bad decoded image size');
    const context=new OffscreenCanvas(w,h).getContext('2d');
    context.drawImage(pic,0,0);
    const raw=context.getImageData(0,0,w,h).data;
    let x0=w,y0=h,x1=-1,y1=-1,count=0,visible=0,total=0,second=0,red=0;
    for(let i=0;i<w*h;i++){
     const ix=i*4,a=raw[ix+3];
     if(a>0){
      x0=Math.min(i%w,x0);x1=Math.max(i%w,x1);y0=Math.min(Math.floor(i/w),y0);y1=Math.max(Math.floor(i/w),y1);
      visible++;
     }
     if(a===255){
      count++;
      const l=.2126*raw[ix]+.7152*raw[ix+1]+.0722*raw[ix+2];total+=l;second+=l*l;
      if(raw[ix]>128&&raw[ix]>raw[ix+1]*1.5&&raw[ix]>raw[ix+2]*1.5)red++
     }
    }
    const bounds=[x0,y0,x1,y1];
    const spread=Math.sqrt(second/count-(total/count)**2);
    if(isLogo){
     if(visible<w*h*.078||visible>w*h*.57||x0<1||x1>=w-1||y0<1||y1>=h-1)throw Error('Logo alpha extends beyond plate or is empty '+bounds);
    }else if(count!==w*h||spread<24||red<w*h*.009)throw Error('Scene or colour readback failed '+JSON.stringify({count,spread,red,w,h}));
    return {w,h,opaque:count,transparent:w*h-visible,mark:isLogo?bounds:undefined};
   },{uri:'data:image/png;base64,'+bytes.toString('base64'),w,h,isLogo:kind==='logo'});
   records[file]={...result,bytes:bytes.length,sha256:sha256(bytes)};
   console.log('checked',file,result)
  }
  for(const role of ['ivory','ink']){
   const file='vector/AshenMoon-'+role+'.svg',src=fs.readFileSync(path.join(bundle,file));
   if(/<(?:text|script|foreignObject|image)| href=|@font-face|@import/i.test(src.toString()))throw Error('Non-vector content '+file);
   records[file]={bytes:src.length,sha256:sha256(src)}
  }
  return records
 }finally{await browser.close()}
}
if(require.main===module){
 const target=process.argv[2];if(!target)throw Error('node tools/keyart/check.cjs <plates>');
 check(target).then(d=>fs.writeFileSync(path.join(target,'metrics.json'),JSON.stringify(d,null,2)+'\n')).catch(e=>{console.error(e);process.exitCode=1})
}
module.exports={check};
