// Regenerate three small seamless, original material swatches for the offline UI.
// No photographs. Fibres wrap at tile edges and use the same field in each dye.
const { chromium }=require('playwright-core'),fs=require('node:fs'),path=require('node:path');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',headless:true});
 try{
  const page=await browser.newPage();
  const tiles=await page.evaluate(()=>{
   const N=384,tau=Math.PI*2,result={};
   function paint(name,pigment,roughness,silk){
    const c=document.createElement('canvas');c.width=c.height=N;
    const g=c.getContext('2d'),img=g.createImageData(N,N);
    let seed=1137291;const rand=()=>((seed=Math.imul(seed,1664525)+1013904223)>>>0)/4294967296;
    const layers=[3,7,17,39,64].map(f=>[f,Array.from({length:f*f},()=>rand()-.5)]);
    const mix=(a,b,k)=>a+(b-a)*k;
    function field([f,b],x,y){
     const u=x*f/N,v=y*f/N,i=Math.floor(u),j=Math.floor(v);
     const at=(i,j)=>b[i%f+f*(j%f)];
     return mix(mix(at(i,j),at(i+1,j),u-i),mix(at(i,j+1),at(i+1,j+1),u-i),v-j)
    }
    for(let y=0;y<N;y++)for(let x=0;x<N;x++){
     const k=4*(x+N*y),sum=layers.reduce((a,L,i)=>a+field(L,x,y)*(i<2?7:5),0);
     const grain=roughness*((rand()+rand()-1)*12+sum+(silk?1.8*Math.cos((x-y)*tau/4):0));
     for(let i=0;i<3;i++)img.data[k+i]=pigment[i]+grain*(1+i*.13);
     img.data[k+3]=255
    }
    g.putImageData(img,0,0);
    const wrap=(x,y,fn)=>{
     for(let i of [-1,0,1])for(let j of [-1,0,1]){
      const u=x+i*N,v=y+j*N;if(u<-51||u>N+51||v<-51||v>N+51)continue;
      g.save();g.translate(u,v);fn();g.restore()
     }
    };
    for(let i=0;i<4000;i++){
     const a=silk?(-.12+rand()*.19):rand()*tau,n=rand()**5*36+1,v=rand()-.5;
     g.strokeStyle=rand()<.54?'#441e10':'#fffefa';g.lineWidth=rand()*.86+.26;g.globalAlpha=.04+.13*rand();
     wrap(N*rand(),N*rand(),()=>{g.rotate(a);g.beginPath();g.moveTo(0,0);g.quadraticCurveTo(n*.4,v*n*.19,n,0);g.stroke()})
    }
    for(let i=0;i<236;i++){
     const r=.3+1.02*rand()**3;
     g.fillStyle=rand()>.21?'#281408':'#f8ca6a';g.globalAlpha=.075+.23*rand();
     wrap(N*rand(),N*rand(),()=>{g.beginPath();g.moveTo(-r,-.28*r);g.lineTo(.36*r,-r);g.lineTo(r,0);g.lineTo(-.49*r,.53*r);g.fill()})
    }
    result[name]=c.toDataURL('image/webp',.97).split(',')[1]
   }
   paint('vellum',[249,240,216],.9,false);
   paint('redlake',[166,45,33],1.92,true);
   paint('indigo',[29,46,56],1.16,false);
   return result
  });
  for(let [name,data] of Object.entries(tiles))fs.writeFileSync(path.join(__dirname,'../interface',name+'.webp'),Buffer.from(data,'base64'))
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
