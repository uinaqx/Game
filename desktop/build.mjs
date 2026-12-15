// Windows cross-package using Electron's pinned, unmodified runtime files and the game's own icon.
import {fileURLToPath} from 'node:url';
import {parseArgs} from 'node:util';
import path from 'node:path';
import {execFileSync} from 'node:child_process';
import * as fs from 'node:fs';
import {createHash} from 'node:crypto';
import {createPackage,extractFile,listPackage} from '@electron/asar';
import * as R from 'resedit';
import sharp from 'sharp';
import {writeSplash} from './splash.mjs';
const here=path.dirname(fileURLToPath(import.meta.url)),root=path.resolve(here,'..');
const {values:args}=parseArgs({options:{out:{type:'string'},quick:{type:'boolean'},'original-only':{type:'boolean'}}});
const privateFX=!args['original-only'],standard=path.join(root,'outputs');
if(args.out!==undefined&&!args.out.trim())throw Error('Expected a directory after --out');
const out=path.resolve(args.out??(privateFX?standard:path.join(standard,'original-only')));
if(!privateFX&&out===standard)throw Error('Use a separate --out directory for --original-only');
const cached=path.resolve(process.env.ELECTRON_CACHE||path.join(here,'.cache'));
const v='45.7.0',binary='electron-v'+v+'-win32-x64.zip';
const sha='911cf1d9f6f0af55971f53a3e316b5c22706eaba6c54095f976446932c3cfd82';
const source=path.join(cached,binary);
const hash=b=>createHash('sha256').update(b).digest('hex');
const run=(exe,args,cwd=here)=>execFileSync(exe,args,{cwd,stdio:'inherit'});
fs.mkdirSync(cached,{recursive:true});fs.mkdirSync(out,{recursive:true});
if(!fs.existsSync(source)){
 run('curl',['-fL','--retry','3','-o',source+'.part','https://github.com/electron/electron/releases/download/v'+v+'/'+binary]);
 if(hash(fs.readFileSync(source+'.part'))!==sha)throw Error('Electron download checksum');
 fs.renameSync(source+'.part',source)
}
if(hash(fs.readFileSync(source))!==sha)throw Error('Electron runtime checksum mismatch');
// Build beside the destination so --out can point to a different drive.
// No wrappers or assets from an earlier build are reused.
const staging=fs.mkdtempSync(path.join(out,'.win-'));
try{
 await build();
}finally{
 fs.rmSync(staging,{recursive:true,force:true});
}

async function build(){
 const folder=path.join(staging,'Windows','AshenMoon');
 const player=path.join(folder,'resources','app.asar');
 const step=path.join(staging,'app');
 fs.cpSync(path.join(here,'app'),step,{recursive:true});
 run(process.env.PYTHON||'python3',[path.join(root,'work','build.py'),'--desktop',path.join(step,'game'),...(privateFX?[]:['--original-only'])]);
 run(process.env.PYTHON||'python3',['-m','zipfile','-e',source,folder]);
 for(const name of fs.readdirSync(path.join(folder,'locales'))){
  if(!['zh-CN.pak','zh-TW.pak','en-US.pak'].includes(name))fs.unlinkSync(path.join(folder,'locales',name))
 }
 const builtin=path.join(folder,'resources','default_app.asar');
 if(fs.existsSync(builtin))fs.unlinkSync(builtin);
 await createPackage(step,player);
 // Verify the full runtime payload before replacing the previous build.
 const members=fs.readdirSync(step,{recursive:true}).filter(name=>fs.statSync(path.join(step,name)).isFile());
 for(const file of ['package.json','main.cjs','preload.cjs','storage.cjs','game/index.html','game/game.js','game/assets/scenes.bin']){
  if(!members.includes(path.normalize(file)))throw Error('Missing app file: '+file)
 }
 for(const file of members){
  if(!extractFile(player,file).equals(fs.readFileSync(path.join(step,file))))throw Error('App verification failed: '+file)
 }
 console.log('Verified',members.length,'staged files against app.asar');
 const fx=listPackage(player).filter(f=>/\.mp3$/i.test(f));
 if(fx.length!==(privateFX?9:0))throw Error('Audio selection failed');
 for(const name of fx){
  const file=name.split(/[\\/]/).pop();
  if(!file.startsWith('fx_')||!extractFile(player,'game/assets/'+file).equals(fs.readFileSync(path.join(root,'work','sound',file))))
   throw Error('Legacy recording verification failed: '+file)
 }
 const icon=new R.Data.IconFile();
 for(const size of [16,24,32,48,64,128,256]){
  const png=await sharp(path.join(here,'mark.svg'),{density:160}).resize(size,size).png().toBuffer();
  icon.icons.push({data:R.Data.RawIconItem.from(png,size,size,32)})
 }
 fs.writeFileSync(path.join(staging,'app.ico'),Buffer.from(icon.generate()));
 const file=path.join(folder,'electron.exe'),exe=R.NtExecutable.from(fs.readFileSync(file),{ignoreCert:true}),res=R.NtExecutableResource.from(exe);
 R.Resource.IconGroupEntry.replaceIconsForResource(res.entries,1,1033,icon.icons.map(i=>i.data));
 const info=R.Resource.VersionInfo.fromEntries(res.entries)[0];
 const product='烬月 · 墨海绘卷';
 info.setFileVersion(0,9,2,0,1033);info.setProductVersion(0,9,2,0,1033);
 info.setStringValues({lang:1033,codepage:1200},{CompanyName:'',ProductName:product,FileDescription:product+' | 万家灯火',InternalName:'AshenMoon',OriginalFilename:'AshenMoon.exe',LegalCopyright:'Engine notices: LICENSE and LICENSES.chromium.html'});
 info.outputToResourceEntries(res.entries);res.outputResource(exe);
 fs.writeFileSync(path.join(folder,'AshenMoon.exe'),Buffer.from(exe.generate()));
 fs.unlinkSync(file);
 for(const doc of ['游玩说明.txt','第三方声明.txt','licenses']){
  const src=path.join(root,'distribution',doc);
  if(args.quick&&!fs.existsSync(src))continue;
  fs.cpSync(src,path.join(folder,doc),{recursive:true});
 }
 console.log('Verified archive',hash(fs.readFileSync(player)),'legacy audio',fx.length);
 const deliverables=[];
 if(!args.quick){
  const zip=path.join(staging,'AshenMoon-Win64.zip');
  await writeSplash(path.join(staging,'loading.bmp'));
  run(process.env.PYTHON||'python3',['-m','zipfile','-c',zip,'AshenMoon'],path.dirname(folder));
  const flag=process.platform==='win32'?'/':'-';
  run('makensis',[flag+'V2',flag+'NOCD',flag+'INPUTCHARSET','UTF8',path.join(here,'portable.nsi')],staging);
  const files=['AshenMoon.exe',path.basename(zip),'Windows/AshenMoon/AshenMoon.exe'];
  const manifest=files.map(name=>hash(fs.readFileSync(path.join(staging,name)))+'  '+name+'\n');
  fs.writeFileSync(path.join(staging,'Windows.sha256'),manifest.join(''));
  deliverables.push('AshenMoon.exe',path.basename(zip),'Windows.sha256');
  console.log(manifest.join(''));
 }
 // Avoid replacing a working build until packaging and verification have succeeded.
 fs.mkdirSync(path.join(out,'Windows'),{recursive:true});
 const previous=path.join(staging,'previous'),dist=path.join(out,'Windows','AshenMoon');
 if(fs.existsSync(dist))fs.renameSync(dist,previous);
 try{fs.renameSync(folder,dist)}
 catch(e){
  if(fs.existsSync(previous))fs.renameSync(previous,dist);
  throw e
 }
 for(const name of deliverables)fs.renameSync(path.join(staging,name),path.join(out,name));
 console.log('Windows output',out);
}
