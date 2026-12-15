const fs=require('node:fs'),path=require('node:path');
module.exports=async p=>{
 await require('./stage.cjs')(p);
 const folder=process.env.ART_DIR;
 fs.mkdirSync(folder,{recursive:true});
 let i=0;
 for(const entry of require('./angles.cjs').candidates){
  const data=await p.evaluate(pair=>{studio(...pair);return canvas.toDataURL('image/jpeg',.949).split(',')[1]},entry);
  fs.writeFileSync(path.join(folder,'look'+String(i).padStart(2,'0')+'.jpg'),Buffer.from(data,'base64'));console.log(i++)
 }
}
