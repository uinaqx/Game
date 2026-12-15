// The first scroll shares the pre-expansion kingdom key. Slots two and three are independent.
const desk=window.inkDesk||null;
let nativeFull=false,storageFault=false;
function storageWarning(){
 storageFault=true;
 let warning=$('storageWarning');if(!warning)return;
 warning.hidden=false;
 warning.textContent='进度未写入　·　请在暂停菜单中备份旅程'
}
function readValue(k){try{return desk?desk.read(k):localStorage.getItem(k)}catch{storageWarning();return null}}
function writeValue(k,v){
 try{
  if(desk)desk.write(k,v);
  else if(v===null)localStorage.removeItem(k);else localStorage.setItem(k,String(v))
 }catch{storageWarning()}
}
function setting(key,fallback,lo=0,hi=1){
 const raw=readValue('ashmoon.'+key),n=Number(raw);
 return raw===null||!Number.isFinite(n)?fallback:clamp(n,lo,hi)
}
function readJson(key,fallback=null){
 try{return JSON.parse(readValue(key))??fallback}catch{return fallback}
}
function safeNumber(n,limit=1e8){return typeof n==='number'&&Number.isFinite(n)&&n>=0&&n<=limit}
const savePath=i=>'ashmoon.drowned.'+(i+1);
let saveSlot=Math.floor(setting('slot',0,0,2)),kingKey=savePath(saveSlot);
const badgesKey='ashmoon.honors.1',filmKey='ashmoon.screenings.1';
function indexList(key){
 let v=readJson(key,[]);
 return Array.isArray(v)?v.filter(s=>typeof s==='string'&&/^[a-zA-Z0-9_-]{1,40}$/.test(s)):[]
}
const honors=new Set(indexList(badgesKey)),recordings=new Set(indexList(filmKey));
let queuedPrize=[],prizeTimer=null,prizePending=false;
function award(id){
 if(honors.has(id))return;
 const item=distinctions.find(a=>a[0]===id);
 if(!item)return;
 honors.add(id);writeValue(badgesKey,JSON.stringify([...honors]));
 queuedPrize.push({title:item[1],remaining:3300});
 showAward()
}
// Picking up a letter, finishing a duel and leaving a reel can each change
// screens twice in one task. Wait for the final screen before sounding the seal.
function showAward(){
 if(prizePending||!queuedPrize.length)return;
 prizePending=true;
 queueMicrotask(()=>{
  prizePending=false;
  const prize=queuedPrize[0],tag=$('honor');
  if(!prize)return;
  if(document.hidden||mode!=='play'&&mode!=='menu'){
   if(prizeTimer!==null){
    clearTimeout(prizeTimer);prizeTimer=null;tag.hidden=true;
    prize.remaining-=performance.now()-prize.since;
    if(prize.remaining<=0)queuedPrize.shift()
   }
   return
  }
  if(prizeTimer!==null)return;
  const resumed=prize.since!==undefined;
  tag.classList.toggle('resumed',resumed);
  if(!resumed){
   tag.innerHTML='<i>'+stamp('medal')+'</i><span>成就达成<b>'+prize.title+'</b></span>';
   sfx('stamp')
  }
  tag.hidden=false;prize.since=performance.now();
  prizeTimer=setTimeout(()=>{
   tag.hidden=true;prizeTimer=null;queuedPrize.shift();showAward()
  },prize.remaining)
 })
}
document.addEventListener('visibilitychange',showAward);
function registerFilm(id){
 if(recordings.has(id))return;
 recordings.add(id);writeValue(filmKey,JSON.stringify([...recordings]))
}
function decodeJourney(text){
 if(typeof text!=='string'||!text||text.length>131072)return null;
 try{
  let raw=JSON.parse(text.replace(/^\uFEFF/,''));
  if(raw?.format==='AshenMoon/1')raw=raw.journey;
  if(!raw||typeof raw!=='object'||Array.isArray(raw))return null;
  const q={},island=n=>Number.isInteger(n)&&lands[n];
  for(let key of ['seen','cleared','taken','fires','patrols','papers','chimes','prisms']){
   const list=raw[key]??[];
   if(!Array.isArray(list)||list.length>128||!list.every(island))return null;
   q[key]=[...new Set(list)]
  }
  if(!q.seen.includes(0)||!island(raw.at)||!q.fires.includes(raw.at)||!q.fires.every(n=>['fire','gate'].includes(lands[n][6])))return null;
  if(q.patrols.some(n=>n>=5)||q.taken.some(n=>![5,9,14,15,21,28,37].includes(n))||q.prisms.some(n=>![34,41,44].includes(n))||q.chimes.some(n=>![19,22,26].includes(n)))return null;
  q.at=raw.at;
  for(const key of ['souls','spent','level','power','respawns','clock','cycle']){
   const n=raw[key]??0;
   if(!safeNumber(n,['level','power','spent'].includes(key)?10000:key==='cycle'?99:1e9)||key!=='clock'&&!Number.isInteger(n))return null;
   q[key]=n
  }
  q.stats={};
  for(const key of ['parries','hits','ripostes','dodges','finals','arts','bestChain']){
   const n=raw.stats?.[key]??0;if(!safeNumber(n)||!Number.isInteger(n))return null;q.stats[key]=n
  }
  if(!Array.isArray(raw.bonus)||!raw.bonus.every(s=>['flask','wind','echo','might','alloy','paper','nacre'].includes(s)))return null;
  q.bonus=[...new Set(raw.bonus)];
  q.loss=null;
  if(raw.loss){
   let {pos,n}=raw.loss;
   if(!Array.isArray(pos)||pos.length!==3||!pos.every(f=>Number.isFinite(f)&&abs(f)<1500)||!safeNumber(n))return null;
   q.loss={pos,n}
  }
  for(let key of ['tide','writ','narrative','intro','openedGate'])q[key]=raw[key]===true;
  q.events=Array.isArray(raw.events)?raw.events.filter(s=>typeof s==='string'&&/^[a-zA-Z]{1,30}$/.test(s)).slice(0,80):[];
  q.endings=Array.isArray(raw.endings)?[...new Set(raw.endings.filter(s=>['dawn','vigil','chorus'].includes(s)))]:[];
  q.testaments=Array.isArray(raw.testaments)?[...new Set(raw.testaments.filter(s=>['rollcall','clearpage'].includes(s)))]:[];
  q.boundLeaves={};
  for(const section of ['field','mail','people']){
   const mask=raw.boundLeaves?.[section];
   if(Number.isInteger(mask)&&mask>=0&&mask<2**books[section].length)q.boundLeaves[section]=mask
  }
  q.vows=[0,1,2].map(i=>[0,1,2,3].includes(raw.vows?.[i])?raw.vows[i]:0);
  q.pin=island(raw.pin)?raw.pin:-1;
  q.jades=Array.isArray(raw.jades)?[...new Set(raw.jades.filter(x=>Number.isInteger(x)&&x>=0&&x<12))].slice(0,q.taken.includes(37)?3:2):[];
  q.stance=raw.stance===1?1:0;
  q.signed=Number.isSafeInteger(raw.signed)&&raw.signed>0&&raw.signed<8640000000000000?raw.signed:0;
  q.look=[0,1,2,3,4].includes(raw.look)?raw.look:0;
  return q
 }catch{return null}
}
function initTales(){
 for(let key of ['papers','chimes','events','endings','jades','prisms','testaments'])quest[key]??=[];
 quest.pin??=-1;quest.cycle??=0;quest.vows??=[0,0,0];quest.stance??=0;quest.look??=0
}
function readSlot(i){return decodeJourney(readValue(savePath(i)))}
function activateSlot(i){
 saveSlot=i;kingKey=savePath(i);writeValue('ashmoon.slot',i);
 cachedKing=readSlot(i)
}
function backupText(q){return JSON.stringify({format:'AshenMoon/1',journey:q},null,2)}
function reportIO(msg){
 let tag=$('ioMessage');
 if(tag)tag.textContent=msg;
 else{const el=$('statusToast');el.hidden=false;el.textContent=msg;clearTimeout(el.hide);el.hide=setTimeout(()=>el.hidden=true,3200)}
}
async function exportProgress(i=saveSlot){
 if(quest&&i===saveSlot)remember();
 const q=readSlot(i)||(i===saveSlot?cachedKing:null);
 if(!q){reportIO('这个位置还没有旅程。');return}
 const data=backupText(q);
 if(desk){
  const ok=await desk.exportJourney(data);
  reportIO(ok===null?'':ok?'备份已写入。':'无法写入文件，请检查所选位置。')
 }else{
  const a=document.createElement('a'),u=URL.createObjectURL(new Blob([data],{type:'application/json'}));
  a.href=u;a.download='AshenMoon-'+(i+1)+'.json';a.click();setTimeout(()=>URL.revokeObjectURL(u),2500);
  reportIO('浏览器已收到备份文件。')
 }
}
let pendingSlot=0,pendingImport=null;
async function importProgress(){
 const validate=text=>{
  const q=decodeJourney(text);
  if(!q){reportIO('无法识别这份旅程，原有存档未改动。');return}
  pendingImport=q;mode='verifyImport';uiMode()
 };
 if(desk){const file=await desk.importJourney();if(file!==null)validate(file);return}
 const field=document.createElement('input');field.type='file';field.accept='.json,application/json';
 field.onchange=async()=>{try{const f=field.files[0];if(f)validate(f.size>524288?'':await f.text())}catch{reportIO('文件读取失败。')}};
 field.click()
}
function applyImport(){
 if(!pendingImport||mode!=='verifyImport')return;
 activateSlot(pendingSlot);cachedKing=pendingImport;pendingImport=null;
 writeValue(kingKey,JSON.stringify(cachedKing));mode='slots';uiMode();reportIO('旅程已导入第 '+(saveSlot+1)+' 卷。')
}
function slotSummary(q){
 if(!q)return '空白画卷';
 return lands[q.at][4]+'　·　'+timeText(q.clock)+'　·　'+q.seen.length+' 岛'+(q.endings.length?'　·　已通关':'')
}
function slotShelf(){
 const list=[0,1,2].map(i=>{
  const q=readSlot(i),art=q?stationPrint[q.at]:['sun','bridge','whaleStreet'][i];
  const stampText=['壹','贰','叁'][i];
  const details=q?'探索 '+q.seen.length+' / '+lands.length+'　　结局 '+q.endings.length+'/3':'可从落日岬启程';
  const time=q?.signed?new Date(q.signed):null;
  const date=time?[time.getFullYear(),time.getMonth()+1,time.getDate()].map(n=>String(n).padStart(2,'0')).join('.'):'';
  return '<button class="folio '+(pendingSlot===i?'chosen ':'')+(!q?'virgin':'')+'" onclick="inspectSlot('+i+')" aria-pressed="'+(pendingSlot===i)+'">'+
   '<div>'+printImage(art)+'<i>'+stampText+'</i>'+(i===saveSlot?'<em>当前</em>':'')+
   '<b>'+(q?lands[q.at][4]:'空白画卷')+'</b></div><span><strong>'+(q?timeText(q.clock):'尚未启程')+'</strong>'+date+'</span><small>'+details+'</small></button>'
 }).join('');
 const s=readSlot(pendingSlot);
 panel('归 火 者 · 手 录','旅程存档','<div id="volumes">'+list+'</div><div id="slotActions">'+
  (s?btn('继续第 '+(pendingSlot+1)+' 卷','slotPlay(true)'):'')+btn(s?'重写此卷':'开启此卷','slotPlay(false)')+
  (s?btn('导出备份','exportProgress('+pendingSlot+')'):'')+btn('导入旅程','importProgress()')+
  btn('返回','toMenu()')+'</div><p id="ioMessage" role="status">已选第 '+(pendingSlot+1)+' 卷。'+(s?'可以继续这段旅程，或将进度另存为备份。':'可以开启新旅程，或导入已有备份。')+'</p>')
}
function slotPlay(load){
 if(load){activateSlot(pendingSlot);embark(true)}
 else if(readSlot(pendingSlot)){mode='rewrite';uiMode()}
 else{activateSlot(pendingSlot);embark(false)}
}
function rewriteSlot(){activateSlot(pendingSlot);embark(false)}
function inspectSlot(i){pendingSlot=i;uiMode();select(i,false)}
function savePanel(){
 if(mode==='slots')slotShelf();
 else if(mode==='rewrite'||mode==='verifyImport'){
  const incoming=mode==='verifyImport',q=readSlot(pendingSlot);
  panel('旅 程 存 档',incoming?'导入旅程':'重写画卷','<p>第 '+(pendingSlot+1)+' 卷　·　'+slotSummary(q)+'</p>'+
   (incoming?'<p class="gold">导入　'+slotSummary(pendingImport)+'</p>':'')+
   (q?'<p>确认后会覆盖这一卷现有的进度。</p>':'')+btn('取消','mode=\'slots\';uiMode()')+
   (q?btn('先导出备份','exportProgress('+pendingSlot+')'):'')+
   btn(incoming?'确认导入':'确认重写',incoming?'applyImport()':'rewriteSlot()')+'<p id="ioMessage"></p>')
 }
}
if(desk){
 desk.onFailure(storageWarning);
 nativeFull=readValue('ashmoon.fullscreen')==='1';
 desk.onDisplay(isFull=>{nativeFull=isFull;optionsText()});
 if(desk.state==='bad')storageWarning();
 if(desk.state==='backup')reportIO('检测到进度异常，已恢复上一次完整记录。')
}
