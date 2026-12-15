const test=require('node:test'),assert=require('node:assert/strict');
const os=require('node:os'),fs=require('node:fs'),path=require('node:path');
const {GameStore,allowed}=require('../app/storage.cjs');
test('recover from the previous complete generation',()=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'inksea-'));
 const k='ashmoon.drowned.1';
 try{
  const db=new GameStore(dir);
  db.set(k,'first');db.flush();db.set(k,'second');db.flush();
  assert.equal(new GameStore(dir).data[k],'second');
  fs.writeFileSync(db.file,'{partial');
  const reload=new GameStore(dir);assert.equal(reload.recovered,true);assert.equal(reload.data[k],'first');
  reload.set(k,'third');reload.flush();assert.equal(new GameStore(dir).data[k],'third');
  reload.set(k,null);reload.flush();assert.equal(new GameStore(dir).data[k],undefined);
  assert.equal(Object.keys(new GameStore(dir).data).length,0)
 }finally{fs.rmSync(dir,{recursive:true})}
});
test('store accepts only game keys and bounded scalar values',()=>{
 assert.equal(allowed('ashmoon.drowned.1','[]'),true);
 for(const bad of ['','ashmoon../escape','__proto__','ashmoon.静','game'])assert.equal(allowed(bad,'text'),false);
 assert.equal(allowed('ashmoon.good',[]),false);
 assert.equal(allowed('ashmoon.good','x'.repeat(131072)),false)
});
