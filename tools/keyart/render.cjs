// Invoked via node tests/run.cjs tools/keyart/render.cjs. This uses an isolated
// ephemeral Playwright profile served on loopback. No real saves are accessed.
const fs=require('node:fs'),path=require('node:path');
const rig=require('./scene.cjs'),press=require('./press.cjs'),sizes=require('./sizes.cjs');
const {lettering}=require('./lettering.cjs');
const withTextures=name=>'data:image/webp;base64,'+fs.readFileSync(path.resolve(__dirname,'../../work/interface/'+name+'.webp')).toString('base64');
module.exports=async page=>{
 const root=process.env.ART_PRESS;
 if(!root)throw Error('Set ART_PRESS to an empty working directory for this edition');
 const proof=process.env.ART_PROOF==='1';
 const only=new Set((process.env.ART_ONLY||'').split(',').filter(Boolean));
 for(const k of only)if(!sizes.some(x=>x.kind===k))throw Error('Unknown ART_ONLY name: '+k);
 fs.mkdirSync(root,{recursive:true});await rig(page);
 for(const card of sizes){
  const {kind,file,shot}=card;
  if(only.size&&!only.has(kind))continue;
  const ratio=proof?Math.min(1,kind==='hero'?860/card.w:540/Math.max(card.w,card.h)):1;
  const w=Math.round(card.w*ratio),h=Math.round(card.h*ratio);
  const scale=proof?1:card.s;
  const place=path.join(root,file);
  fs.mkdirSync(path.dirname(place),{recursive:true});
  if(fs.existsSync(place))throw Error('Already present, choose a new working directory: '+place);
  await page.setViewportSize({width:w,height:h});
  if(shot)await page.evaluate(args=>composeCover(args),{...shot,scale});
  const svg=lettering({width:2560,height:1440,ivory:w<h||kind==='logo',mini:kind==='small'});
  const ink=w<h?withTextures('indigo'):null;
  const paper=w>=h&&kind!=='logo'&&kind!=='hero'?withTextures('vellum'):null;
  const bytes=await page.evaluate(press,{w,h,kind,svg,paper,ink,mini:kind==='small'});
  const buffer=Buffer.from(bytes,'base64');
  if(buffer.readUInt32BE(16)!==w||buffer.readUInt32BE(20)!==h)throw Error('Incorrect PNG dimensions');
  fs.writeFileSync(place,buffer,{flag:'wx'});console.log(file,w,h,Date.now())
 }
 if(only.size&&!sizes.every(({file})=>fs.existsSync(path.join(root,file))))return;
 const extras=path.join(root,'vector');
 fs.mkdirSync(extras,{recursive:true});
 for(const ivory of [true,false]){
  const file=path.join(extras,'AshenMoon-'+(ivory?'ivory':'ink')+'.svg');
  const svg=lettering({ivory});
  if(!fs.existsSync(file))fs.writeFileSync(file,svg,{flag:'wx'});
  else if(fs.readFileSync(file,'utf8')!==svg)throw Error('Existing vector is different. Choose a new directory.')
 }
}
