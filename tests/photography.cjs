const fs=require('node:fs/promises');
module.exports=async(p,shot)=>{
 await p.evaluate(()=>{
  openKing();mode='play';cameraStep(.01,true);guideT=enterTime=0;
  openPhoto();photoKey('Digit5');photoKey('Digit4');
  keys={KeyZ:true,KeyQ:true};tickLens(.227);keys={};tickLens(.02)
 });
 await shot('photoTilt');
 const sizes=[];
 for(let i=1;i<=2;i++){
  const wait=p.waitForEvent('download',{timeout:250000});
  await p.evaluate(()=>{photoKey('Digit6');photoKey('Digit2');return snapPhoto()});
  const download=await wait;
  const data=await fs.readFile(await download.path()),w=data.readUInt32BE(16),h=data.readUInt32BE(20);
  if(w!==[0,1920,3840][i]||Math.abs(w/h-16/9)>.011||data.length<50000)throw Error('bad PNG '+[w,h,data.length]);
  sizes.push([w,h,data.length])
 }
 const output=await p.evaluate(()=>{
  if(!honors.has('photo'))throw Error('photo stamp');
  photoKey('KeyR');if(lens.roll||lens.aperture)throw Error('reset');
  exitPhoto();render();return [mode,W,H,gl.getError()]
 });
 console.log(sizes,output)
}
