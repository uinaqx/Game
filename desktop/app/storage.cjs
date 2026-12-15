'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const digest=str=>crypto.createHash('sha256').update(str).digest('hex');
const allowed=(k,v)=>typeof k==='string'&&/^ashmoon\.[a-zA-Z0-9_.-]{1,90}$/.test(k)&&
 (v===null||(typeof v==='string'&&v.length<131072));
const suffixes=['','.next','.bak','.bak.next'];

function read(file){
 try{return fs.readFileSync(file)}
 catch(e){if(e.code==='ENOENT')return null;throw e}
}
function parse(bytes){
 if(!bytes)return null;
 try{
  const {saves,hash}=JSON.parse(bytes.toString('utf8').replace(/^\uFEFF/,''));
  if(saves&&typeof saves==='object'&&!Array.isArray(saves)&&digest(JSON.stringify(saves))===hash&&
     Object.entries(saves).every(([k,v])=>allowed(k,v)))return {saves,hash}
 }catch{}
 return null
}
function equal(a,b){return a===b||!!(a&&b&&a.equals(b))}

// The game also runs on removable drives. Write through to the file before
// publishing its name. An interrupted stage is accepted only after checksum verification.
function writeComplete(file,bytes){
 const fd=fs.openSync(file,'wx');
 try{
  try{
   fs.writeFileSync(fd,bytes);fs.fsyncSync(fd);
   const stat=fs.fstatSync(fd,{bigint:true});
   if(stat.size!==BigInt(bytes.length))throw Object.assign(Error('Incomplete save write'),{code:'EIO'});
   return stat.mtimeNs
  }finally{fs.closeSync(fd)}
 }catch(error){
  // The exclusive open above ensures this is our incomplete file.
  try{fs.unlinkSync(file)}catch{}
  throw error
 }
}

class GameStore {
 constructor(dir){
  this.file=path.join(dir,'progress.json');
  this.data=Object.create(null);
  this.dirty=false;this.recovered=false;this.bad=false;
  this.disk=Object.create(null);
  try{fs.mkdirSync(dir,{recursive:true})}catch{this.bad=true}
  for(const suffix of suffixes){
   let bytes=null,modified=0n;
   try{
    bytes=read(this.file+suffix);
    if(bytes)modified=fs.statSync(this.file+suffix,{bigint:true}).mtimeNs
   }catch{this.bad=true}
   this.disk[suffix]={bytes,modified,...parse(bytes)}
  }
  // A restored live file takes priority over older staging debris. A tie
  // favours the completed stage, as filesystems can round both times together.
  const origin=this.newest('')??this.newest('.bak');
  if(origin!==null){
   Object.assign(this.data,this.disk[origin].saves);
   this.recovered=origin!==''
  }else if(suffixes.some(s=>this.disk[s].bytes))this.bad=true;
 }
 newest(suffix){
  const original=this.disk[suffix],pending=this.disk[suffix+'.next'];
  if(pending.hash&&(!original.hash||pending.modified>=original.modified&&pending.hash!==original.hash))return suffix+'.next';
  return original.hash?suffix:null
 }
 set(k,v){
  if(!allowed(k,v))return false;
  if(!this.recovered&&!this.bad&&(v===null?!Object.hasOwn(this.data,k):this.data[k]===v))return true;
  if(v===null)delete this.data[k];else this.data[k]=v;
  this.dirty=true;return true
 }
 check(suffix){
  if(!equal(read(this.file+suffix),this.disk[suffix].bytes)){
   throw Object.assign(Error('The save changed outside this session. Reload it before saving.'),{code:'ESTALE'})
  }
 }
 stage(suffix,record){
  this.check(suffix);
  const old=this.disk[suffix],name=this.file+suffix;
  if(equal(old.bytes,record.bytes))return;
  if(old.bytes){
   // Keep stale and truncated stages too. Never truncate the only usable copy.
   fs.renameSync(name,name+(old.hash?'.stale-':'.unreadable-')+crypto.randomUUID());
   this.disk[suffix]={bytes:null}
  }
  const modified=writeComplete(name,record.bytes);
  this.disk[suffix]={bytes:record.bytes,hash:record.hash,modified}
 }
 publish(suffix){
  const from=suffix+'.next',dest=this.file+suffix,old=this.disk[suffix];
  this.check(from);this.check(suffix);
  if(old.bytes&&!old.hash&&!old.archived){
   // Keep each damaged original byte-for-byte for manual recovery, even when
   // both generations are corrupt and normal backup rotation resumes.
   writeComplete(dest+'.unreadable-'+Date.now()+'-'+crypto.randomUUID(),old.bytes);
   old.archived=true
  }
  fs.renameSync(this.file+from,dest);
  this.disk[suffix]=this.disk[from];
  this.disk[from]={bytes:null}
 }
 commit(){
  const disk=this.disk;
  // A damaged live file must never replace a good backup. On first save
  // initialise both copies so the very first journey is protected too.
  const prior=disk[''].hash?disk['']:disk[this.newest('.bak')??'.next'];
  if(!equal(prior.bytes,disk['.bak'].bytes)){
   this.stage('.bak.next',prior);
   this.publish('.bak')
  }
  this.publish('')
 }
 flush(){
  if(!this.dirty)return true;
  if(this.bad)fs.mkdirSync(path.dirname(this.file),{recursive:true});
  // A failed read (for example, a locked drive) is never treated as permission
  // to replace a file that was inaccessible or restored since startup.
  for(const suffix of suffixes)this.check(suffix);
  const body=JSON.stringify(this.data),hash=digest(body);
  if(this.newest('')==='.next')this.commit();
  if(this.disk[''].hash!==hash){
   // Serialise only once: a full album of thumbnails and ghost paths may be large.
   this.stage('.next',{hash,bytes:Buffer.from('{"format":1,"hash":"'+hash+'","saves":'+body+'}')});
   this.commit()
  }
  this.recovered=this.bad=this.dirty=false;
  return true
 }
}
module.exports={GameStore,allowed};
