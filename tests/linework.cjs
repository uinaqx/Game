// The regular post-pass is already a finished print. Read that exact buffer too,
// so both samples have the same pose, grain, timestamp, pixel size and lights.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const report=await p.evaluate(async()=>{
  const setting=inkFilter;
  inkFilter=1;elapsed=4.17;
  for(let i=0;i<34;i++)tick(.01);
  render();
  if(!edgeRT||edgeRT?.w!==W||edgeRT?.h!==H)throw Error('edge target missing');
  const pixel=()=>{const out=new Uint8Array(W*H*4);gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,out);return out};
  const plate=pixel();target(edgeRT);const raw=pixel();target(null);
  const width=W,height=H;
  const color=(arr,i)=>(arr[4*i]*.213+arr[4*i+1]*.715+arr[4*i+2]*.072);
  let quiet=0,ink=0,error=0,sumRaw=0,sumPrint=0,gradRaw=0,gradPrint=0,max=0;
  for(let i=W+1;i<W*(H-1)-1;i++){
   const a=color(raw,i),b=color(plate,i);
   sumRaw+=a;sumPrint+=b;
   const diff=Math.abs(a-b);error+=diff;
   max=Math.max(diff,max);
   const high=(tile,mid)=>Math.abs(mid-(color(tile,i+1)+color(tile,i-1)+color(tile,i+width)+color(tile,i-width))*.25);
   const h0=high(raw,a),h1=high(plate,b);
   if(h0>48){ink++;gradRaw+=h0;gradPrint+=h1}
   if(diff<.2)quiet++
  }
  const n=W*(H-2)-2;
  function unfiltered(){
   const data=new ImageData(W,H);for(let y=0;y<H;y++){
    const row=raw.subarray(4*(H-y-1)*W,4*(H-y)*W);
    data.data.set(row,y*W*4)
   }
   for(let i=3;i<data.data.length;i+=4)data.data[i]=255;
   const c=document.createElement('canvas');c.width=W;c.height=H;const ctx=c.getContext('2d');ctx.putImageData(data,0,0);
   return c.toDataURL('image/png').split(',')[1]
  }
  const before=unfiltered(),after=canvas.toDataURL('image/png').split(',')[1];
  inkFilter=2;render();if(edgeRT)throw Error('still has edge attachment');
  inkFilter=0;lightweight=true;render();if(edgeRT)throw Error('compatibility');
  lightweight=false;inkFilter=setting;
  return {before,after,gl:gl.getError(),width,height,ink,diff:error/n,max,quiet:quiet/n,delta:(sumRaw-sumPrint)/n,edgeRatio:gradPrint/gradRaw}
 });
 const {before,after,...measured}=report;console.log('AA',measured);
 if(process.env.CAPTURES)for(const [name,url] of [['orig',before],['antialias',after]])fs.writeFileSync(path.join(process.env.CAPTURES,name+'.png'),Buffer.from(url,'base64'));
 assert.equal(report.gl,0);
 assert(Math.abs(report.delta)<1.5&&report.diff<6&&report.quiet>.52);
 assert(report.ink>75&&report.edgeRatio<.965&&report.edgeRatio>.52);
}
