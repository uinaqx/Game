// Render the original hero print and outlined title at build time. The Windows
// launcher only needs LoadImage, even if the OS has no Chinese fonts installed.
import fs from 'node:fs';
import sharp from 'sharp';

export async function writeSplash(dest){
 const width=720,height=405;
 const {data,info}=await sharp(fs.readFileSync(new URL('../work/prints/hero.webp',import.meta.url)))
  .resize(width,height).extract({left:0,top:0,width:width-96,height})
  .extend({left:96,background:'#0b1b26'})
  .composite([{input:fs.readFileSync(new URL('loading.svg',import.meta.url))}])
  .raw().toBuffer({resolveWithObject:true});
 // Standard Windows BITMAPINFOHEADER followed by 4-byte-aligned, bottom-up BGR rows.
 const stride=(width*3+3)&~3,bmp=Buffer.alloc(54+stride*height);
 bmp.write('BM');bmp.writeUInt32LE(bmp.length,2);bmp.writeUInt32LE(54,10);
 bmp.writeUInt32LE(40,14);bmp.writeInt32LE(width,18);bmp.writeInt32LE(height,22);
 bmp.writeUInt16LE(1,26);bmp.writeUInt16LE(24,28);bmp.writeUInt32LE(stride*height,34);
 for(let y=0;y<height;y++){
  let i=54+(height-y-1)*stride;
  for(let x=0;x<width;x++,i+=3){
   const p=(y*width+x)*info.channels;
   bmp[i]=data[p+2];bmp[i+1]=data[p+1];bmp[i+2]=data[p]
  }
 }
 fs.writeFileSync(dest,bmp);
}
