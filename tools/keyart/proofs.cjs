// Proof sheets are QA aids only. They never replace the individual text-free hero,
// transparent wordmark or the four capsules in the deliverable directories.
const fs=require('node:fs'),path=require('node:path');
const cards=require('./sizes.cjs');
const {chromium}=require('playwright-core');
async function proofs(root){
 const executablePath=process.env.CHROME||'/usr/bin/chromium';
 const browser=await chromium.launch({...(fs.existsSync(executablePath)?{executablePath}:{channel:'chrome'}),headless:true,args:['--disable-background-networking','--disable-dev-shm-usage']});
 try{
  const page=await browser.newPage();
  const face=name=>'data:font/woff2;base64,'+fs.readFileSync(path.join(__dirname,'../../work/fonts',name+'.woff2')).toString('base64');
  const book=Object.fromEntries(cards.map(({kind,file,w,h})=>[kind,{w,h,uri:'data:image/png;base64,'+fs.readFileSync(path.join(root,file)).toString('base64')}]));
  const data=await page.evaluate(async ({book,brush,sans,number})=>{
   for(const [family,src] of Object.entries({brush,sans,number})){
    const font=new FontFace(family,'url('+src+')');
    await font.load();document.fonts.add(font)
   }
   const load=async src=>{const im=new Image();im.src=src;await im.decode();return im};
   for(const item of Object.values(book))item.img=await load(item.uri);
   const paper=(w,h)=>{
    const a=document.createElement('canvas');a.width=w;a.height=h;
    const g=a.getContext('2d');g.imageSmoothingEnabled=true;g.imageSmoothingQuality='high';
    g.fillStyle='#11212b';g.fillRect(0,0,w,h);return g
   };
   const data=g=>g.canvas.toDataURL('image/jpeg',.961).split(',')[1];
   const g=paper(1544,1560);
   g.fillStyle='#fae1b0';g.font='45px brush';g.fillText('烬月 · 墨海绘卷',40,62);
   g.fillStyle='#debe88';g.font='23px sans';g.textAlign='end';g.fillText('商店与游戏库 · 画幅校样',1503,57);
   g.textAlign='start';
   function label(text,x,y){
    g.fillStyle='#e7d2a8';g.font='21px number, sans';g.fillText(text,x,y)
   }
   const one=(kind,name,x,y,width,caption)=>{
    const {img,w,h}=book[kind],a=Math.round(width*h/w);
    g.drawImage(img,x,y,width,a);
    label(name+'    '+w+' × '+h,x,caption??(y+a+32))
   };
   one('main','商店主图',40,94,760,561);
   one('vertical','商店竖图',825,94,363,561);
   one('library','游戏库封面',1213,94,290,561);
   one('header','商店头图',40,599,640,934);
   one('small','商店小图',705,599,462,798);
   one('logo','透明标识',1192,599,311,798);
   const s=book.small.img;
   g.drawImage(s,705,829,231,87);g.drawImage(s,957,847,184,69);
   label('缩略预览',1188,894);
   label('231 × 87    /    184 × 69',1188,925);
   one('hero','游戏库横幅',40,972,1463,1480);
   g.fillStyle='#b3b5ab';g.font='19px sans';g.fillText('单图位于 store 及 library 文件夹。此页仅供核对裁切与文字。',40,1520);
   // A mock-up checks the centre-safe subject and potential overlap with a
   // lower-left logo placement. It is separated from all actual library files.
   const h=paper(1920,620);
   h.drawImage(book.hero.img,0,0,1920,620);
   const grad=h.createLinearGradient(455,194,425,620);
   grad.addColorStop(0,'#0d192300');grad.addColorStop(1,'#061321b2');h.fillStyle=grad;h.fillRect(0,0,1920,620);
   h.drawImage(book.logo.img,371,296,491,276);
   return [data(g),data(h)]
  },{book,brush:face('Brush'),sans:face('Sans'),number:face('Air')});
  const out=path.join(root,'proofs');fs.mkdirSync(out,{recursive:true});
  ['contact-sheet.jpg','placement.jpg'].forEach((name,i)=>fs.writeFileSync(path.join(out,name),Buffer.from(data[i],'base64')));
 }finally{await browser.close()}
}
if(require.main===module)proofs(process.argv[2]).catch(e=>{console.error(e);process.exitCode=1});
module.exports={proofs};
