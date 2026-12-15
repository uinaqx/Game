// A small print press for the album. All scene geometry and illumination are
// rendered by plate.cjs in the same game build used for the QA capture.
const fs=require('node:fs'), path=require('node:path'), { chromium }=require('playwright-core');
const { lettering }=require('../keyart/lettering.cjs');
const here=path.resolve(__dirname,'../../work');
const local=(name,mime)=>'data:'+mime+';base64,'+fs.readFileSync(name).toString('base64');
async function press({plate,indigo,brush,svg}){
 const get=async src=>{const i=new Image();i.src=src;await i.decode();return i};
 const [stage,dye,mark,font]=await Promise.all([get(plate),get(indigo),get('data:image/svg+xml,'+encodeURIComponent(svg)),
   new FontFace('Brush','url('+brush+')').load()]);
 document.fonts.add(font);
 const square=n=>{const c=document.createElement('canvas');c.width=c.height=n;
   const g=c.getContext('2d',{alpha:true});g.imageSmoothingEnabled=true;g.imageSmoothingQuality='high';
   g.scale(n/1000,n/1000);return g};
 const side=stage.naturalWidth;
 if(stage.naturalHeight!==side||side<720)throw Error('Invalid game plate');
 const g=square(side);
 g.drawImage(stage,0,0,1000,1000);
 const pool=g.createRadialGradient(112,945,16,119,933,535);
 for(const [stop,ink] of [[0,'#061723f7'],[.46,'#091926e4'],[.74,'#112534aa'],[1,'#11253400']])pool.addColorStop(stop,ink);
 g.fillStyle=pool;g.fillRect(0,0,1000,1000);
 const floor=g.createLinearGradient(0,1000,28,771);
 floor.addColorStop(0,'#08131dbb');floor.addColorStop(1,'#070e1d00');
 g.fillStyle=floor;g.fillRect(0,0,1000,1000);
 // Pigment grain in the lower margin. Preserve the in-game light on the mask.
 g.save();g.globalCompositeOperation='soft-light';g.globalAlpha=.25;
 g.fillStyle=g.createPattern(dye,'repeat');g.fillRect(0,0,1000,1000);g.restore();
 const path=(ctx,d,color,w=1,solid=false)=>{
   const p=new Path2D(d);ctx.lineWidth=w;
   if(solid){ctx.fillStyle=color;ctx.fill(p)}else{ctx.strokeStyle=color;ctx.stroke(p)}
 };
 // Eleven tuning pegs on seven strings. The outer two lines of the fret
 // marker turn back at the edge in the same manner as the book's corners.
 g.save();g.translate(52,915);
 for(let i=-3;i<=3;i++){
   const len=116+12*(3-Math.abs(i));
   const y=i*3;
   path(g,'M0 '+y+' Q85 '+(y*1.02)+' '+len+' '+(y*.25),'#edbe72',i===0?1.6:.65);
   path(g,'M456 '+y+' Q371 '+(y*1.02)+' '+(456-len)+' '+(y*.25),'#edbe72',i===0?1.6:.65);
 }
 for(let i=0;i<11;i++){
   const x=i*9-45,s=i%5===0?2.15:1.36;
   g.fillStyle='#fcc679';g.beginPath();g.arc(x+228,20,s,0,Math.PI*2);g.fill()
 }
 g.font='35px Brush,serif';g.textAlign='center';g.textBaseline='middle';g.fillStyle='#ffe9b9';
 [...'游戏原声'].forEach((c,i)=>g.fillText(c,228+(i-1.5)*36,-1));g.restore();
 g.save();g.shadowColor='#05111eb0';g.shadowBlur=side*.008;g.shadowOffsetY=side*.004;
 g.drawImage(mark,7,558,548,548*9/16);g.restore();
 // The twin edge rules resemble the ruled border of an old record insert.
 g.save();
 g.lineWidth=1.1;g.strokeStyle='#2d1e0e66';g.strokeRect(23,23,954,954);
 g.lineWidth=1.3;g.strokeStyle='#f8d990e0';g.strokeRect(22,22,956,956);
 for(let i=0;i<4;i++){
   g.translate(1000,0);g.rotate(Math.PI/2);
   path(g,'M113 29H49V37H37V49H29V113M62 22V36H53V44H44V53H36V62H22','#57320c88',2.2);
   path(g,'M113 28H48V36H36V48H28V113M61 22V35H52V43H43V52H35V61H22','#f3d091',1.8);
   path(g,'M28 28 L32 28 L34 24 L36 28 L43 31 L36 34 L34 40 L32 34 L28 34 Z','#f8d396',1,true)
 }
 g.restore();
 const small=square(720);small.drawImage(g.canvas,0,0,1000,1000);
 const jpg=(ctx,q)=>ctx.canvas.toDataURL('image/jpeg',q).split(',')[1];
 return {full:jpg(g,.954),tag:jpg(small,.932),side};
}
async function run(folder){
 const browser=await chromium.launch({...(process.env.CHROME?{executablePath:process.env.CHROME}:
   fs.existsSync('/usr/bin/chromium')?{executablePath:'/usr/bin/chromium'}:{channel:'chrome'}),
   args:['--disable-background-networking','--disable-dev-shm-usage','--disable-gpu'],headless:true});
 try{
   const p=await browser.newPage();
   const out=await p.evaluate(press,{
     plate:local(path.join(folder,'plate.png'),'image/png'),
     indigo:local(path.join(here,'interface/indigo.webp'),'image/webp'),
     brush:local(path.join(here,'fonts/Brush.woff2'),'font/woff2'),
     svg:lettering({ivory:true,width:1920,height:1080})
   });
   for(const [key,file] of [['full','cover.jpg'],['tag','tag.jpg']])
     fs.writeFileSync(path.join(folder,file),Buffer.from(out[key],'base64'));
   console.log('Album sleeve',out.side,'and front tag',720);
 }finally{await browser.close()}
}
run(path.resolve(process.argv[2])).catch(e=>{console.error(e);process.exitCode=1});
