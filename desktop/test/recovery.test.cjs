'use strict';
const test=require('node:test'),assert=require('node:assert/strict');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const crypto=require('node:crypto'),{spawnSync}=require('node:child_process');
const {GameStore}=require('../app/storage.cjs');
const key='ashmoon.drowned.1';
function sandbox(t){
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'ashmoon-存档 '));
 t.after(()=>fs.rmSync(dir,{recursive:true,force:true}));
 const file=path.join(dir,'progress.json');
 return {dir,file,open:()=>new GameStore(dir),write:(suffix,bytes)=>fs.writeFileSync(file+suffix,bytes),
  read:suffix=>fs.readFileSync(file+suffix)}
}
function packet(values){
 const saves=typeof values==='string'?{[key]:values}:values;
 const hash=crypto.createHash('sha256').update(JSON.stringify(saves)).digest('hex');
 return Buffer.from(JSON.stringify({format:1,hash,saves}))
}
function save(store,value){
 assert.ok(store.set(key,value));
 assert.ok(store.flush());
 assert.equal(store.dirty,false)
}
function fail(code){throw Object.assign(Error(code),{code})}
function older(file){fs.utimesSync(file,new Date(0),new Date(0))}

for(const [suffix,source] of [['.next','pending progress'],['.bak.next','pending backup'],['.bak','backup']]){
 test('recover an isolated '+source+' before committing another change',t=>{
  const {open,write,read}=sandbox(t);
  const data=packet('旧进度 · 归途');
  write(suffix,data);
  const db=open();
  assert.equal(db.bad,false);assert.equal(db.recovered,true);
  assert.equal(db.data[key],'旧进度 · 归途');
  save(db,'third');
  assert.deepEqual(read(''),packet('third'));
  assert.deepEqual(read('.bak'),data);
  assert.equal(open().recovered,false)
 })
}
test('prefer a completed newer stage but respect a later manual restore',t=>{
 const {file,open,write,read,dir}=sandbox(t);
 write('',packet('last'));write('.next',packet('newer'));
 older(file);
 const db=open();
 assert.equal(db.data[key],'newer');
 db.set('ashmoon.score','0.4');db.flush();
 assert.equal(open().data[key],'newer');
 assert.deepEqual(read('.bak'),packet('newer'));
 write('.next',packet('leftover'));older(file+'.next');
 const restored=open();
 assert.equal(restored.data[key],'newer');
 save(restored,'latest');
 const stale=fs.readdirSync(dir).find(f=>f.startsWith('progress.json.next.stale-'));
 assert.ok(stale);
 assert.deepEqual(fs.readFileSync(path.join(dir,stale)),packet('leftover'))
});
test('an older backup never shadows a completed backup stage after loss of the live file',t=>{
 const {file,open,write,read}=sandbox(t);
 write('',Buffer.from([0,0xff,0xfe]));write('.bak',packet('old'));
 older(file+'.bak');write('.bak.next',packet('recent'));
 const db=open();
 assert.equal(db.data[key],'recent');
 save(db,'new');
 assert.deepEqual(read('.bak'),packet('recent'))
});
test('save rotation preserves damaged originals, including both backups and interrupted stages',t=>{
 const {open,write,dir,read}=sandbox(t),broken=[
  ['',Buffer.from([0xae,0,0xff,0x43])],
  ['.bak',Buffer.from('{"saves":{"ashmoon.drowned.2":"can recover manually"}')],
  ['.next',packet({'ashmoon.slot':2})],
  ['.bak.next',packet({'foreign.marker':'1'})]
 ];
 for(const [name,data] of broken)write(name,data);
 const db=open();
 assert.equal(db.bad,true);assert.deepEqual(Object.keys(db.data),[]);
 assert.ok(db.flush()); // merely opening a damaged profile must not touch its bytes
 for(const [name,data] of broken)assert.deepEqual(read(name),data);
 save(db,'fresh');save(db,'later');
 for(const [suffix,data] of broken){
  const found=fs.readdirSync(dir).filter(f=>f.startsWith('progress.json'+suffix+'.unreadable-'));
  assert.equal(found.length,1);
  assert.deepEqual(fs.readFileSync(path.join(dir,found[0])),data)
 }
 assert.deepEqual(read(''),packet('later'));assert.deepEqual(read('.bak'),packet('fresh'))
});
test('a valid live save is retained when a pending checksum is wrong or the backup is corrupt',t=>{
 const {open,write,read}=sandbox(t);
 write('',packet('valid'));write('.bak','bad');
 write('.next',packet('valid').toString().replace('valid','torn'));
 const db=open();assert.equal(db.data[key],'valid');
 save(db,'next');
 assert.deepEqual(read('.bak'),packet('valid'));assert.deepEqual(read(''),packet('next'))
});
test('legacy hashes, BOM, namespaced values and duplicate writes keep the previous distinct generation',t=>{
 const {open,write,read}=sandbox(t);
 const values={[key]:'落日岬','ashmoon.courier.2.1':'a'.repeat(131071),'ashmoon.fauna.photo.0':'中文'};
 const legacy=JSON.parse(packet(values));delete legacy.format;
 const previous=Buffer.from('\uFEFF'+JSON.stringify(legacy));
 write('',previous);
 const store=open();assert.deepEqual({...store.data},values);
 save(store,'第二卷');save(store,'第二卷');
 store.set('ashmoon.none',null);store.set(key,'b');store.set(key,'第二卷');store.flush();
 assert.deepEqual(read('.bak'),previous);
 assert.equal(open().data['ashmoon.courier.2.1'].length,131071);
 store.set('ashmoon.courier.2.1',null);store.flush();
 assert.equal(open().data['ashmoon.courier.2.1'],undefined)
});
test('a competing writer or a restored save cannot be silently overwritten',t=>{
 const {open,read,write}=sandbox(t);
 const a=open(),b=open();
 save(a,'new session');b.set(key,'obsolete session');
 assert.throws(()=>b.flush(),{code:'ESTALE'});
 assert.equal(b.dirty,true);assert.deepEqual(read(''),packet('new session'));
 write('',packet('manual restore'));
 a.set(key,'old content');assert.throws(()=>a.flush(),{code:'ESTALE'});
 assert.deepEqual(read(''),packet('manual restore'))
});
test('retry an interrupted first save after the save directory becomes writable',t=>{
 const {dir}=sandbox(t),sub=path.join(dir,'locked');
 fs.writeFileSync(sub,'keep');
 const store=new GameStore(sub);
 assert.equal(store.bad,true);
 store.set(key,'journey');
 assert.throws(()=>store.flush());
 assert.equal(store.dirty,true);
 assert.equal(fs.readFileSync(sub,'utf8'),'keep');
 fs.renameSync(sub,sub+'.old');
 assert.ok(store.flush());
 assert.equal(new GameStore(sub).data[key],'journey');
 fs.writeFileSync(store.file,'truncated');
 assert.equal(new GameStore(sub).data[key],'journey')
});
test('a read permission error cannot grant permission to replace an unreadable save',t=>{
 const {open,write,read,file}=sandbox(t);
 write('',packet('real'));write('.bak',packet('fallback'));
 const original=fs.readFileSync;
 const hook=t.mock.method(fs,'readFileSync',function(name,...args){
  if(name===file)fail('EACCES');
  return original.call(this,name,...args)
 });
 const store=open();assert.equal(store.bad,true);assert.equal(store.data[key],'fallback');
 store.set(key,'provisional');
 assert.throws(()=>store.flush(),{code:'EACCES'});
 hook.mock.restore();
 assert.throws(()=>store.flush(),{code:'ESTALE'});
 assert.deepEqual(read(''),packet('real'));assert.deepEqual(read('.bak'),packet('fallback'))
});
for(const [method,index,code] of [
 ['writeFileSync',1,'ENOSPC'],['fsyncSync',1,'EIO'],['writeFileSync',2,'ENOSPC'],
 ['renameSync',1,'EPERM'],['renameSync',2,'EACCES']
]){
 test('failed '+method+' #'+index+' preserves progress and permits retry ('+code+')',t=>{
  const {open,read}=sandbox(t);
  const db=open();save(db,'prior');save(db,'current');
  const original=fs[method];let calls=0;
  const hook=t.mock.method(fs,method,function(...args){
   if(++calls===index){
    if(method==='writeFileSync')original.call(this,args[0],Buffer.from('{"incomplete"'));
    fail(code)
   }
   return original.apply(this,args)
  });
  db.set(key,'next');
  assert.throws(()=>db.flush(),{code});assert.equal(db.dirty,true);
  hook.mock.restore();
  assert.deepEqual(read(''),packet('current'));
  assert.deepEqual(read('.bak'),packet(method==='renameSync'&&index===2?'current':'prior'));
  const reopened=open();
  assert.equal(reopened.data[key],index===1&&method!=='renameSync'?'current':'next');
  assert.ok(db.flush());assert.deepEqual(read(''),packet('next'));
  assert.deepEqual(read('.bak'),packet('current'));assert.equal(db.dirty,false)
 })
}
test('a terminated child process leaves a readable complete checkpoint before the final rename',t=>{
 const {dir,open,read}=sandbox(t);save(open(),'old');
 const driver=`
  const fs=require('node:fs');
  const {GameStore}=require(process.argv[1]);
  const db=new GameStore(process.argv[2]);
  const rename=fs.renameSync;
  fs.renameSync=(from,to)=>{if(to===db.file)process.exit(79);return rename(from,to)};
  db.set('ashmoon.drowned.1','pending');db.flush();`;
 const child=spawnSync(process.execPath,['-e',driver,require.resolve('../app/storage.cjs'),dir],{encoding:'utf8'});
 assert.equal(child.status,79,child.stderr);
 assert.deepEqual(read('.next'),packet('pending'));assert.deepEqual(read(''),packet('old'));
 const recovered=open();assert.equal(recovered.data[key],'pending');
 save(recovered,'continued');
 assert.deepEqual(read('.bak'),packet('pending'));
 assert.deepEqual(read(''),packet('continued'))
});
test('a short write reporting success still fails before rotation and is retryable',t=>{
 const {open,read}=sandbox(t);
 const db=open();save(db,'one');save(db,'two');
 const original=fs.writeFileSync;
 const hook=t.mock.method(fs,'writeFileSync',(file,bytes)=>original(file,bytes.subarray(0,12)));
 db.set(key,'three');assert.throws(()=>db.flush(),{code:'EIO'});
 hook.mock.restore();
 assert.deepEqual(read(''),packet('two'));assert.deepEqual(read('.bak'),packet('one'));
 assert.equal(open().data[key],'two');assert.ok(db.flush());
 assert.deepEqual(read(''),packet('three'));assert.deepEqual(read('.bak'),packet('two'))
});
test('an interrupted first save remains usable through another failed save and later edits',t=>{
 const {open,write,read}=sandbox(t);
 write('.next',packet('checkpoint'));
 const db=open(),hook=t.mock.method(fs,'renameSync',()=>fail('EPERM'));
 db.set(key,'second');assert.throws(()=>db.flush(),{code:'EPERM'});
 assert.equal(open().data[key],'checkpoint');assert.deepEqual(read('.next'),packet('checkpoint'));
 hook.mock.restore();save(db,'third');
 assert.deepEqual(read(''),packet('third'));assert.deepEqual(read('.bak'),packet('checkpoint'))
});
test('a failed forensic copy does not destroy the damaged bytes',t=>{
 const {open,write,read}=sandbox(t);
 write('','partial original');write('.bak',packet('prior'));
 const db=open();db.set(key,'new');
 const original=fs.writeFileSync;let hits=0;
 const hook=t.mock.method(fs,'writeFileSync',function(...args){
  if(++hits===2)fail('ENOSPC');
  return original.apply(this,args)
 });
 assert.throws(()=>db.flush(),{code:'ENOSPC'});hook.mock.restore();
 assert.equal(read('').toString(),'partial original');assert.deepEqual(read('.bak'),packet('prior'));
 assert.equal(open().data[key],'new');assert.ok(db.flush());
 assert.deepEqual(read('.bak'),packet('prior'));assert.deepEqual(read(''),packet('new'))
});
test('all combinations of absent, damaged and complete main, backup and staging files',t=>{
 const {dir}=sandbox(t);
 const suffixes=['','.next','.bak','.bak.next'],age=new Date('2023-01-01T00:00:00Z');
 for(const pendingFirst of [true,false])for(let k=0;k<81;k++){
  const states=suffixes.map((_,i)=>Math.floor(k/(3**i))%3);
  const folder=path.join(dir,'case-'+k+'-'+Number(pendingFirst)),file=path.join(folder,'progress.json');
  fs.mkdirSync(folder);
  for(let i=0;i<4;i++){
   if(!states[i])continue;
   const name=file+suffixes[i];
   fs.writeFileSync(name,states[i]===2?packet('slot '+i):'damaged '+i);
   if(Boolean(i%2)!==pendingFirst)fs.utimesSync(name,age,age)
  }
  const src=(pendingFirst?[1,0,3,2]:[0,1,2,3]).find(i=>states[i]===2);
  const db=new GameStore(folder),label='states '+states+' pending '+pendingFirst;
  assert.equal(db.data[key],src==null?undefined:'slot '+src,label);
  assert.equal(db.bad,src==null&&k!==0,label);
  assert.equal(db.recovered,src!=null&&src!==0,label);
  save(db,'next');
  assert.equal(new GameStore(folder).data[key],'next',label);
  assert.deepEqual(fs.readFileSync(file+'.bak'),packet(src==null?'next':'slot '+src),label)
 }
});
