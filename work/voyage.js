// Nine tide crossings. Every offer is reproducible from its seed and crossing number.
// Only completed encounters advance the independent checkpoint.
const seaKey='ashmoon.expedition.1';
let expedition=null,drill=null,requestSeed=null,runDifficulty=true;
const wards=[
 ['wind','回风','提高四成体力回复。','waves'],
 ['echo','金铁','弹反额外削减 24 点架势。','bell'],
 ['might','心火','所有攻击伤害提升 22%。','blade'],
 ['life','长明','生命上限提高 33，并恢复 33。','camp'],
 ['flask','引泉','余烬上限增加一瓶，立即装满。','camp'],
 ['alloy','铜心','普通格挡抵消九成伤害。','medal'],
 ['paper','蘸墨','月华获取量提高三成。','ink'],
 ['swell','扬帆','每关起始至少有 45 点终结能量。','bird'],
 ['drain','回响','每次完美弹反回复 7 点生命。','vigil'],
 ['foam','碎浪','翻滚后的一秒内造成 32% 额外伤害。','waves'],
 ['broken','残月','生命低于一半时，伤害提升 45%。','vigil'],
 ['spirit','灯市','过关恢复 28 点生命和一瓶余烬。','chorus'],
 ['leap','跃鲤','重击额外削减 23 点架势。','blade'],
 ['seal','朱批','每次墨印引爆额外造成 28 点伤害。','ink'],
 ['haze','雾步','极限闪避蓄满体力，恢复 12 点终结能量。','star']
];
const shoals=[
 ['走马渡','雾里有人喊着借过。对面只有一匹空鞍。',['guard','shade']],
 ['珠光浅滩','水灯成双浮起来。有人把系灯的线剪断了。',['medusa','medusa']],
 ['枯井街','井底每响一次，街上就少一盏灯。',['ticker','guard']],
 ['晒网埠','被割破的网晾在屋脊上，洞口比月亮还圆。',['manta','shade']],
 ['乌蓬栈','红纸伞在桥那边一开一合，风里夹着铃响。',['medusa','manta','ticker']],
 ['无昼巷','前方有一座戏台，帷幕下伸出三双脚。',['shade','ticker','shade']],
 ['飞白关','一群灯围住渡船。舵手往海里扔了一把盐。',['manta','medusa','guard']],
 ['泥金台','钟匠在给铜兽上最后一道发条。别让他敲出第四声。',['ticker','ticker','medusa']],
 ['偏月塘','退潮的淤泥里埋着另一片星空。',['guard','shade','medusa','manta']],
 ['回风亭','四面都有人叫你的名字。你记不起该应哪一声。',['manta','ticker','manta','shade']]
];
const penalties=[
 ['顺潮','没有额外限制。',1],
 ['碎灯','本场无法使用余烬。',1.48],
 ['赤浪','敌人伤害增加四分之一。',1.36],
 ['迟月','月华和终结能量的积攒速度减半。',1.27],
 ['暗涌','每隔七秒，你所在的位置升起一道潮印。',1.32]
];
const chartedKey='ashmoon.harbors.1';
let shoalMask=Math.floor(setting('harbors.1',0,0,1023));
const chartedShoal=i=>!!(shoalMask&(1<<i));
const harborCount=()=>shoals.filter((_,i)=>chartedShoal(i)).length;
function chartArrival(id){
 if(id>=shoals.length||chartedShoal(id))return;
 shoalMask|=1<<id;writeValue(chartedKey,shoalMask);
 if(harborCount()===shoals.length)award('seaguide')
}
const dayKey=()=>new Date().toISOString().slice(0,10);
function dailyCode(){
 return Number(dayKey().replaceAll('-',''))
}
// Keep the calendar date as the daily save and record key. Mix all seed bits
// before the first draw, so adjacent dates no longer share the same first boss.
// Unversioned journeys retain their original routes, offers and opponents.
function routeSeed(s){
 if(s.tideTable!==2)return s.seed;
 let h=s.seed>>>0;
 h=Math.imul(h^(h>>>16),0x85ebca6b);
 h=Math.imul(h^(h>>>13),0xc2b2ae35);
 return (h^(h>>>16))>>>0
}
function drawSet(array,n,seed){
 let list=array.slice(),a=[];
 for(let k=0;k<n&&list.length;k++){
  seed=(Math.imul(seed,1664525)+1013904223)>>>0;
  a.push(list.splice(Math.floor(list.length*seed/4294967296),1)[0])
 }
 return a
}
function challengeRank(type,diff=standard,date=dayKey()){return 'ashmoon.voyageBest.'+type+'.'+Number(diff)+(type===1?'.'+date:'')}
const highScore=(type,diff=standard,date=dayKey())=>Math.floor(setting(challengeRank(type,diff,date).slice(8),0,0,1e8));
function currentRun(){
 const q=readJson(seaKey);
 if(!q||![0,1,2].includes(q.type)||![true,false].includes(q.standard)||!Number.isInteger(q.turn)||q.turn<0||q.turn>99||
   ![q.seed,q.score,q.hp,q.max,q.pots,q.energy,q.clock,q.fire].every(n=>safeNumber(n,2**32))||
   !q.hp||!q.max||q.hp>q.max||q.pots>4||!Array.isArray(q.perks)||!q.perks.every(s=>wards.some(w=>w[0]===s))||
   !['route','reward'].includes(q.step)||![0,1].includes(q.stance)||!Array.isArray(q.trace)||q.trace.length>100||
   !q.trace.every(id=>Number.isInteger(id)&&id>=0&&id<10+huntBook.length)||!q.stats||
   !['hits','parries','dodges','ripostes'].every(k=>safeNumber(q.stats[k])))return null;
 if(q.tideTable!==undefined&&q.tideTable!==2)return null;
 if(q.type===1&&q.seed!==dailyCode())return null;
 if(!Number.isInteger(q.seed)||q.turn>=(q.type===2?99:9)||q.trace.length!==q.turn||
   !Number.isInteger(q.pots)||q.energy>100||q.fire>100||q.max>151||
   new Set(q.perks).size!==q.perks.length||q.perks.length>q.turn||q.step==='reward'&&!q.turn)return null;
 return q
}
function passage(){
 const s=expedition,round=s.turn+1,seed=(routeSeed(s)^Math.imul(round,0xa11ce5))>>>0;
 if(round%3===0){
  const ids=drawSet(Array.from({length:huntBook.length},(_,i)=>i),huntBook.length,routeSeed(s)^0xa37b);
  const n=ids[(round/3-1)%ids.length];
  return [{boss:n,tag:n+10,curse:0,name:huntBook[n][0],story:huntBook[n][2],skins:null}]
 }
 let wave=min(3,Math.floor(s.turn/3)),pool=shoals.map((_,i)=>i).filter(i=>wave===0?i<5:wave===1?i>=2&&i<8:i>3);
 const options=drawSet(pool,2,seed);
 return options.map((id,n)=>{
  const [name,story,skins]=shoals[id];
  return {name,story,skins,tag:id,curse:n?1+((seed>>>5)%4):0}
 })
}
function rememberSea(){
 if(expedition&&!expedition.result){
  const {current,limit,record, ...stable}=expedition;
  writeValue(seaKey,JSON.stringify(stable))
 }
}
const odRoutes=[
 ['九潮远征','arrival','sail','穿过九片海域，取得三位守关者的信物。每次出航都会生成新的航路。'],
 ['今日潮汐','bells','challenge','全球同一条航路，世界时零点更新。个人纪录保存在本机。'],
 ['九十九潮','theatre','vigil','第九潮后风浪继续增强。直到陨落，或抵达第九十九潮。']
];
const odShoalArt=['bridge','shells','clock','port','bloom','stage','whaleStreet','temple','pool','market'];
const odWardArt={wind:'crossing',echo:'bells',might:'hero',life:'forest',flask:'port',alloy:'throne',paper:'ink',swell:'arrival',drain:'whaleStreet',foam:'school',broken:'stage',spirit:'market',leap:'scales',seal:'glass',haze:'pool',fill:'temple',gold:'bridge',rest:'dawn'};
function odPoster(art,title,caption,desc,meta,call,style=''){
 return '<button class="od-poster '+style+'" onclick="audioStart();'+call+'">'+
  '<span class="od-cover">'+odPicture(art)+'<span class="od-photo-mark">'+caption+'</span></span>'+
  '<span class="od-blurb"><span class="od-card-name"><b>'+title+'</b>'+odIcon('enter')+'</span>'+
  '<span class="od-card-text">'+desc+'</span><span class="od-card-meta">'+meta+'</span></span></button>'
}
function seaStartPage(){
 const q=currentRun();
 const routes=odRoutes.map(([title,art,icon,desc],i)=>{
  const score=highScore(i),best=score?'最佳航分 <b>'+score+'</b>':'尚无纪录';
  const mark=i===1?dayKey():i===0?'9 潮':'99 潮';
  return odPoster(art,title,odIcon(icon)+mark,desc,odIcon('award')+best,'beginSea('+i+')','judgment')
 }).join('');
 const resume=q?odAction('继续'+odRoutes[q.type][0]+' · 第 '+(q.turn+(q.step==='route'?1:0))+' 潮','resumeSea()','sail'):'';
 const log=books.voyages?odAction('归潮航志　'+harborCount()+' / 10',"openBook('voyages')",'journal'):'';
 odPage('od-sea od-harbor',
  odHeadline('归潮远征',resume)+
  '<p class="od-intro">生命和余烬会带到下一潮。每三潮挑战一位首领，每次靠岸自动记录进度。</p>'+
  '<div class="od-deck">'+routes+'</div><footer class="od-footer">'+
   '<span class="od-details">'+eclipseDifficultyName(standard)+'难度 · 启航后锁定</span>'+log+odAction('返回','toMenu()','back')+'</footer>')
}

function beginSea(type,overwrite=false){
 if(currentRun()&&!overwrite){requestSeed=type;mode='logConfirm';uiMode();return}
 expedition={type,standard,tideTable:2,seed:type===1?dailyCode():Math.floor(random()*2**32),turn:0,score:0,
  hp:118,max:118,pots:3,energy:0,fire:50,step:'route',stance:0,perks:[],trace:[],clock:0,
  stats:{parries:0,hits:0,dodges:0,ripostes:0}};
 rememberSea();resumeSea()
}
function resumeSea(){
 let q=currentRun();if(!q){mode='voyage';uiMode();return}
 runDifficulty=standard;standard=q.standard;
 quest=null;hunt=null;duel=false;drill=null;expedition=q;mode=q.step==='route'?'sail':'offering';uiMode()
}
function seaExit(){
 if(!expedition)return;
 rememberSea();expedition=null;standard=runDifficulty;mode='menu';stopVoice();spawn(2,true);mode='voyage';uiMode()
}
function seaSummary(title){
 const q=expedition,total=q.type===2?99:9;
 const active=Math.min(total-1,q.turn),start=Math.floor(active/9)*9;
 const trail=Array.from({length:9},(_,i)=>{
  const j=start+i,boss=j%3===2;
  return '<li class="'+(j<q.turn?'passed':j===active?'current':'')+'" aria-label="第 '+(j+1)+' 潮'+(boss?' 首领战':'')+'">'+
   '<span>'+(j<q.turn?odIcon('check'):boss?odIcon('crest'):j+1)+'</span></li>'
 }).join('');
 const vital=(icon,label,n)=>'<span>'+odIcon(icon)+label+'<b>'+n+'</b></span>';
 return odHeadline(title,'<div class="od-vitals">'+vital('heart','生命',q.hp+' / '+q.max)+vital('camp','余烬',q.pots)+
   vital('star','终结',Math.floor(q.energy)+'%')+vital('award','航分',q.score)+'</div>')+
   '<div class="od-journey"><span>'+(q.step==='reward'?'已过 '+q.turn+' 潮':'第 '+(q.turn+1)+' 潮')+' <small>/ '+total+'</small></span>'+
   '<ol>'+trail+'</ol></div>'
}
function sailedPerks(){
 const q=expedition,names=q.perks.map(k=>wards.find(w=>w[0]===k)[1]);
 return '<div class="od-perks">'+odIcon('dawn')+'<span>'+(names.length?'<b>赐福</b>'+names.join('　'):'尚未获得赐福')+'</span></div>'
}
function odCrossingFooter(){
 return '<footer class="od-footer">'+sailedPerks()+odAction('保留航程并离开','seaExit()','back')+'</footer>'
}
function routePage(){
 const route=passage();
 const chips=route.map(({name,story,skins,curse,boss,tag},i)=>{
  const [limit,note,mult]=penalties[curse];
  const opposition=skins?skins.map(x=>tideKin[x]?.name||(x==='shade'?'夜行侍刃':'沉钟扈从')).join(' · '):'守关战';
  const mark=odIcon(skins?'blade':'crest')+opposition;
  const threat=curse?'<b>'+limit+' ×'+mult+'</b> '+note:skins?'顺潮 · 没有额外限制':'守关首领 · '+huntBook[boss][1];
  const label=skins&&chartedShoal(tag)?name+'<span class="od-seen">'+odIcon('journal')+'已收录</span>':name;
  return odPoster(skins?odShoalArt[tag]:odBossImage(boss),label,mark,story,threat,'takePassage('+i+')','passage'+(curse?' od-hazard':''))
 }).join('');
 odPage('od-sea od-journey-page',seaSummary('选择航路')+'<div class="od-deck od-passages'+(route.length===1?' od-single':'')+'">'+chips+'</div>'+odCrossingFooter())
}

function callBoss(i,mult=1){
 if(i>=4)return kinEnemy(southHunts[i-4],[0,0,-3.68],0,mult);
 if(i===3){
  let enemy=actor('abyss',[0,0,-3.4],PI,1.55,Math.round((standard?1320:910)*mult),emerald);
  enemy.label=huntBook[3][0];enemy.wait=.49;pose(enemy,false);return enemy
 }
 const f=foes[i],a=actor(f.form||f.skin,[0,0,-3.88],PI,f.scale,Math.round(f.hp*(standard?1.43:1)*mult),f.color);
 a.label=f.name;a.wait=.43;pose(a,false);return a
}
function tideBoss(i,s){
 const growth=.59+s.turn*.074;
 if(s.tideTable!==2)return callBoss(i,growth);
 // Campaign health spans an entire adventure. In the voyage the third
 // guardian should outlast the first even when they are drawn in reverse.
 const a=callBoss(i),base=standard?1500:1075;
 a.hp=a.ghost=a.maxhp=Math.round((.11*a.maxhp+.89*base)*growth);
 return a
}
const bossTone=i=>i>=4?tideKin[southHunts[i-4]].stage:[0,1,2,0][i];
const voyageBarks=['west','east','king','eye1','round1','round2','round3'];
function takePassage(i){
 if(mode!=='sail'||!expedition)return;
 const q=expedition,choice=passage()[i];if(!choice)return;
 q.current=choice;q.limit=7;
 mode='play';streak=0;clock=q.clock;respawns=0;bonus=q.perks.slice();stats={...q.stats};
 spawn(choice.skins?(q.turn+1)%3:bossTone(choice.boss));
 const growth=1+.073*q.turn;
 roster=choice.skins?choice.skins.map((s,k)=>{
  const x=(k-(choice.skins.length-1)/2)*2.56,p=[x,0,k%2?-3.62:-1.22];
  if(kinOf({skin:s}))return kinEnemy(s,p,k,growth);
  const a=soldier(s==='guard'?0:1,p,k);a.hp=a.maxhp=a.ghost=Math.round(a.hp*growth);return a
 }):[tideBoss(choice.boss,q)];
 actorList=[P,...roster];B=roster[0];stage=B.variant??stage;
 P.hp=P.ghost=q.hp;P.maxhp=q.max;P.pots=q.pots;P.q=max(q.energy,bonus.includes('swell')?45:0);
 P.fire=q.fire;P.stance=q.stance;opening=1.63;guideT=0;
 cameraStep(0,true);sfx('bell');
 if(!choice.skins)speak(voyageBarks[choice.boss]||B.skin+'Entry');
 uiMode()
}
function seaCurse(){return expedition?.current?.curse||0}
function driftTime(dt){
 if(seaCurse()!==4||opening>0)return;
 expedition.limit-=dt;
 if(expedition.limit<0){sigil(P.pos,2.3,1.29,emerald);sigils.at(-1).element='tide';expedition.limit=7;sfx('warning')}
}
function crossingDone(){
 const s=expedition;
 s.clock=clock;s.stats={...stats};s.hp=P.hp;
 if(P.hp>0){
  s.trace.push(s.current.tag);chartArrival(s.current.tag);
  s.score+=Math.round(penalties[s.current.curse][2]*((s.turn%3===2?2400:1120)+max(0,800-16*roundTime)+(P.wounded?0:320)));
  s.turn++;s.pots=P.pots;s.energy=P.q;s.fire=max(30,P.fire);
  if(bonus.includes('spirit')){s.pots=min(bonus.includes('flask')?4:3,s.pots+1);s.hp=min(s.max,s.hp+28)}
  s.stance=P.stance;
  if(s.turn===9)award('wanderer');if(s.turn===99)award('horizon');
  if(s.turn<(s.type===2?99:9)){s.step='reward';mode='offering';rememberSea();uiMode();return}
 }
 s.result=P.hp>0?'won':'lost';
 // A crossing already underway keeps its original date, even if it ends at midnight.
 const d=String(s.seed),date=s.type===1?d.slice(0,4)+'-'+d.slice(4,6)+'-'+d.slice(6,8):dayKey();
 s.record=s.score>highScore(s.type,s.standard,date);
 if(s.record)writeValue(challengeRank(s.type,s.standard,date),s.score);
 writeValue(seaKey,null);mode='expResults';uiMode()
}
function offerings(){
 const s=expedition;
 const pool=wards.filter(x=>!s.perks.includes(x[0]));
 const draft=drawSet(pool,2,routeSeed(s)^Math.imul(0x721ae3,s.turn));
 if(draft.length<2)draft.push(['fill','换灯','补满余烬，获得 40 月华。','camp']);
 if(draft.length<2)draft.push(['gold','拾金','额外获得 720 航分。','medal']);
 return [...draft,['rest','靠岸','立即恢复 65 点生命，补充一瓶余烬。','chorus']]
}
function offeringPage(){
 const cards=offerings().map(([id,title,note,icon],i)=>{
  const instant=['rest','fill','gold'].includes(id);
  return odPoster(odWardArt[id],title,odIcon(odGlyphs[id]?id:icon),note,instant?'立即生效':'本次航程持续生效','takeWard('+i+')','judgment'+(instant?' od-instant':''))
 }).join('');
 odPage('od-sea od-journey-page',seaSummary('潮间赐福')+'<div class="od-deck od-gifts">'+cards+'</div>'+odCrossingFooter())
}

function takeWard(index){
 if(mode!=='offering'||!expedition)return;
 const s=expedition,item=offerings()[index];if(!item)return;
 const [id]=item;
 if(id==='rest'){s.hp=min(s.hp+65,s.max);s.pots=min(s.perks.includes('flask')?4:3,s.pots+1)}
 else if(id==='fill'){s.pots=s.perks.includes('flask')?4:3;s.fire=min(s.fire+40,100)}
 else if(id==='gold'){s.score+=720}
 else{
  s.perks.push(id);
  if(id==='life'){s.max+=33;s.hp+=33}
  if(id==='flask')s.pots=4
 }
 s.step='route';sfx('rest');mode='sail';rememberSea();uiMode()
}
function voyagePanels(){
 if(mode==='voyage')seaStartPage();
 if(mode==='logConfirm'){
  const old=currentRun();
  const card={art:odRoutes[requestSeed][1],title:odRoutes[requestSeed][0],place:'归潮远征',icon:'sail'};
  const before=old?odRoutes[old.type][0]+'已渡过 '+old.turn+' 潮。':'';
  odResult(card,'另起航程','<p>'+before+'启航后会覆盖未完成的远征。王国进度会保留。</p>',
   odAction('返回',"mode='voyage';uiMode()",'back')+odAction('覆盖并启航','beginSea(requestSeed,true)','sail'))
 }
 if(mode==='sail')routePage();
 if(mode==='offering')offeringPage();
 if(mode==='expResults'){
  const s=expedition,won=s.result==='won';
  const card={art:won?'sun':'pool',title:odRoutes[s.type][0],icon:'sail',place:eclipseDifficultyName(s.standard)+' · 归潮远征',
   tip:won?'风浪已息，船只靠岸。':'本次航程已结束。',mark:s.record?'刷新航路纪录':''};
  odResult(card,won?'潮平两岸':'沉舟记',
   odStats([['渡过',s.turn],['航分',s.score],['航时',timeText(s.clock)],['弹反',s.stats.parries]])+sailedPerks(),
   odAction('再启航','seaExit()','sail')+odAction('返回主菜单','seaExit();toMenu()','back'))
 }
}
function logPause(){
 const q=expedition,c=q.current,art=c.skins?odShoalArt[c.tag]:odBossImage(c.boss);
 const card={art,title:c.name,place:odRoutes[q.type][0]+' · 第 '+(q.turn+1)+' 潮',icon:'sail',
  mark:penalties[c.curse][0],tip:penalties[c.curse][1]};
 odResult(card,'远征暂停',sailedPerks(),odAction('继续远征','pauseToggle()')+
  odAction('战斗指引',"page('help')")+odAction('游戏设置',"page('settings')")+odAction('回到本潮出发前','seaExit()'),true)
}

// Lessons are scored on actual contacts and resource changes. The free room can repeat any boss phase.
let practiceBoss=0,drillPhase=false,drillScript=0;
const studies=[
 ['五段连击','blade'],['听金声','bell'],['避红潮','waves'],
 ['破架势','medal'],['写意流','ink'],['万剑归潮','star'],
 ['合流','bird'],['照影','vigil'],['定潮','dawn']
];
// Preserve the original six-lesson medal and save key on upgrade.
const studyDone=()=>Math.floor(setting('lessons',0,0,63));
const advancedDone=()=>Math.floor(setting('advancedLessons',0,0,7));
function studyHint(i,live=false){
 const k=kataKeys(),cut=k.light+(isPad?'':' 或左键');
 if(live){
  if(drill.done)return '修习完成';
  if(i===1)return '金光亮起时按 '+k.guard+' 弹反。　'+min(2,stats.parries)+' / 2';
  if(i===6){
   let name=P.stance?'落雁':'卷雪';
   if(kataCanLink())return '现在按 '+k.light+' 接「'+name+'」。';
   if(kataCanSwap())return '按 '+k.swap+' 换式，再按 '+k.light+'。';
   if(drill.links){
    const next=drill.links===1?'卷雪':'落雁';
    if(name===next)return '先按 '+k.swap+' 换式，再从轻击起手。';
    return '换向再练「'+next+'」。按 '+k.light+' 命中，按 '+k.swap+' 换式，再按 '+k.light+'。'
   }
  }
  if(i===7&&kataPerfect())return '极限闪避！按 '+k.heavy+' 追击两次。';
  if((i===2||i===7)&&P.act==='roll'&&P.dodgeCounted&&!P.awarded)return '起步早了，再等半拍翻滚。';
  if(i===8&&P.type==='ebbMoon')return P.kata.mistime+'。再次按住 '+k.heavy+' 重击。';
  if(i===8&&P.type==='stillWater'){
   const [start,end]=P.kata.window;
   return P.t<start?'按住 '+k.heavy+'，等指针进入金区。':P.t<=end?'就是现在！松开 '+k.heavy+'。':'错过时机，重新蓄力。'
  }
 }
 return [
  '靠近后按住 '+cut+'，直到第五击落地。',
  '亮起金色十字时按 '+k.guard+'，完成两次完美弹反。',
  '红圈即将爆开时按 '+k.roll+'，完成一次极限闪避。',
  '弹反至敌人跪地，靠近按 '+k.light+' 处决。',
  '按 '+k.swap+' 换至写意，用 '+k.tide+' 落印，再按 '+k.heavy+' 引爆。',
  '终结能量已满，按 '+k.finish+' 让剑阵落地。',
  '轻击 '+k.light+' 命中，按 '+k.swap+' 换式，再按 '+k.light+'。两个方向各一次。',
  '红圈爆开前按 '+k.roll+' 极限闪避，再按 '+k.heavy+' 追击。',
  '按住 '+k.heavy+' 重击命中，听到钟声，在金区松手。'
 ][i]
}
const odLessonArt=['hero','bells','stage','throne','ink','sun','crossing','vigil','dawn'];
function odLessonCard(i){
 if(!Number.isInteger(i)||i<0){
  return {art:odBossImage(practiceBoss),place:'自由对练',icon:'blade',title:huntBook[practiceBoss][0],
   tip:huntBook[practiceBoss][2],mark:['完整招式','只练金光','只练红圈'][drillScript]+' · '+(drillPhase?'后半场':'前半场')}
 }
 return {art:odLessonArt[i],place:(i>=6?'进阶':'基础')+' · 第 '+(i+1)+' 课',icon:studies[i][1],
  title:studies[i][0],tip:studyHint(i),mark:(studyDone()|(advancedDone()<<6))&(1<<i)?'已掌握':''}
}
function odPracticeLabels(){
 return [huntBook[practiceBoss][0].split(' · ')[0],['完整招式','只练金光','只练红圈'][drillScript],
  practiceBoss<2?'仅前半场':drillPhase?'后半场':'前半场']
}
function odPracticeText(label,i){
 return '<span>'+label+'</span>'+(i===2&&practiceBoss<2?'':odIcon('switch'))
}
function classroom(){
 const done=studyDone()|(advancedDone()<<6),count=studies.filter((_,i)=>done&1<<i).length;
 const classes=studies.map(([title,icon],i)=>{
  const pass=done&1<<i;
  return '<button data-od-focus="study-'+i+'" onclick="audioStart();startStudy('+i+')" class="'+(i>=6?'advanced ':'')+(pass?'learned':'')+'">'+
   odIcon(icon)+'<b>'+title+'</b>'+(pass?'<span class="od-learned">'+odIcon('check')+'</span>':'')+'</button>'
 }).join('');
 const controls=odPracticeLabels().map((name,i)=>'<button data-od-focus="lab" aria-label="'+['对练首领','招式','阶段'][i]+' · '+name+'" onclick="audioStart();'+['changeTutor','cyclePattern','changePhase'][i]+'()"'+(i===2&&practiceBoss<2?' disabled':'')+'>'+odPracticeText(name,i)+'</button>').join('');
 odPage('od-split od-court',odHero(odLessonCard(0),'study-0')+
  '<section class="od-main">'+odHeadline('习武场',odIcon('medal')+'已掌握 <b>'+count+' / 9</b>')+
  '<div id="lessons">'+classes+'</div>'+
  '<div class="od-lab"><header><h3>自由对练</h3><span>生命月华全满，终结保底一段</span></header>'+
  '<div id="freeLab">'+controls+'<button data-od-focus="lab" onclick="audioStart();startStudy(-1)">开始对练</button></div></div>'+
  '<footer class="od-footer">'+odAction('战斗指引',"page('help')",'journal')+odAction('返回主菜单','toMenu()','back')+'</footer></section>')
}
function odRefreshPractice(n){
 const fields=$('freeLab')?.querySelectorAll('button');
 if(!fields)return;
 odPracticeLabels().forEach((name,i)=>{
  fields[i].innerHTML=odPracticeText(name,i);
  fields[i].setAttribute('aria-label',['对练首领','招式','阶段'][i]+' · '+name);
  fields[i].disabled=i===2&&practiceBoss<2
 });
 $('od-page').querySelector('.od-hero').dataset.showing='';
 select(studies.length+n,false)
}
function changeTutor(){practiceBoss=(practiceBoss+1)%huntBook.length;if(practiceBoss<2)drillPhase=false;odRefreshPractice(0)}
function cyclePattern(){drillScript=(drillScript+1)%3;odRefreshPractice(1)}
function changePhase(){drillPhase=practiceBoss>=2&&!drillPhase;odRefreshPractice(2)}
function startStudy(i){
 stopVoice();quest=null;hunt=null;expedition=null;duel=false;streak=0;clock=0;respawns=0;bonus=[];
 stats={parries:0,hits:0,dodges:0,ripostes:0};
 mode='play';spawn(i<0?bossTone(practiceBoss):0);opening=guideT=0;
 drill={i,done:0,t:0,damage:0,miss:0,links:0,stamp:0};
 if(i<0){
  B=callBoss(practiceBoss);
  if(drillPhase){
   B.phase=1;B.color=B.skin==='abyss'?amber:ruby;B.seq=0
  }
 }else{
  B=actor('sentinel',[0,0,-.91],PI,1.17,1200,ice);B.label='练武人 · 桐';B.wait=1.29
 }
 B.maxhp=B.hp=B.ghost=50000;P.pos=[0,0,i<0?2.41:1.19];
 P.q=i===5?100:i===-1?Q_SEGMENT:0;P.fire=100;B.yaw=face(B,P);P.yaw=face(P,B);
 actorList=[P,B];pose(B,false);pose(P,false);cameraStep(0,true);sfx('bell');uiMode()
}
function leaveStudy(){
 drill=null;stopVoice();mode='menu';spawn(2,true);mode='classroom';uiMode()
}
function drillPattern(){
 let i=drill.i;
 if(i>=0)return i===2||i===7?['slam']:['cut'];
 let order=kinOf(B)?B.phase&&kinOf(B).late||kinOf(B).order:beast(B)?wildOrders[B.skin]:assault[B.phase?3:2];
 if(drillScript===0)return order;
 const red=['whirl','nova','slam','wavefront','vault','hooves','frozen','cinders','updraft','undertow','gyre'];
 const subset=order.filter(t=>t!=='veil'&&(red.includes(t)||tidalReds.has(t))===(drillScript===2));
 return subset.length?subset:order
}
function gradeLesson(hit){
 if(!drill||drill.i<0||drill.done)return;
 const s=drill.i;
 if(s===6&&kataLinkMove(hit)&&P.swingIndex===1&&P.kata.firstHit){
  drill.links|=hit==='wildGoose'?1:2;
  if(drill.links!==3)note('合流　·　'+kataMoves[hit].name+'　1 / 2',.91)
 }
 const pass=[hit==='eclipse',stats.parries>=2,P.awarded,stats.ripostes>=1,
  (hit==='knot'||hit==='flareInk'||hit==='cinnabar')&&P.breakBoost>0,stats.finals>0,
  drill.links===3,hit==='mirrorStep'&&P.swingIndex===1&&P.kata.firstHit,hit==='fullMoon'][s];
 if(!pass)return;
 drill.done=1;drill.stamp=elapsed+1.14;
 if(s<6){
  const state=studyDone()|1<<s;writeValue('ashmoon.lessons',state);
  if(state===63)award('tutor')
 }else{
  const state=advancedDone()|1<<(s-6);writeValue('ashmoon.advancedLessons',state);
  if(state===7)award('master')
 }
 note('修习完成',1.09);sfx('rest')
}
function studyTick(dt){
 if(!drill)return;
 let d=drill;
 d.t+=dt;
 d.damage+=max(0,B.maxhp-B.hp);B.hp=B.maxhp;
 if(P.hp<P.maxhp){d.miss++;P.hp=P.maxhp}
 if(d.i===-1){P.fire=100;P.q=max(P.q,Q_SEGMENT);P.st=100;P.pots=3}
 else{
  if([0,4,5,6,8].includes(d.i))B.wait=100;
  if(d.i===5)P.q=100;
  if(d.i===4)P.fire=100;
  if(d.i===0||d.i>=6)P.st=100;
  if(d.i===6||d.i===8&&P.act==='idle')B.post=0;
  gradeLesson('');
  if(d.done){
   B.wait=100;if(elapsed>=d.stamp){mode='graduation';uiMode()}
  }
 }
}
function odStudyStats(){
 return odStats([['用时',timeText(drill.t)],['累计伤害',drill.damage],['弹反',stats.parries],['受击',drill.miss]])
}
function graduate(){
 const i=drill.i;
 odResult(odLessonCard(i),'修习完成',odStudyStats(),
  (i<studies.length-1?odAction('下一课 · '+studies[i+1][0],'startStudy('+(i+1)+')','enter'):'')+
  odAction('再练一次','startStudy('+i+')','repeat')+odAction('返回习武场','leaveStudy()','back'))
}
function studyPause(){
 odResult(odLessonCard(drill.i),'对练暂停',odStudyStats(),
  odAction('继续对练','pauseToggle()')+odAction('重新开始','startStudy('+drill.i+')')+
  odAction('战斗指引',"page('help')")+odAction('返回习武场','leaveStudy()'),true)
}
function voyageHUD(){
 const tag=$('lessonTag');
 tag.hidden=!drill&&!expedition;
 if(drill){
  let d=drill;
  const label=d.i<0?'自由对练　·　'+(drillPhase?'后半场':'前半场'):'第 '+(d.i+1)+' 课　·　'+studies[d.i][0];
  const action=d.i<0?'伤害 '+d.damage+'　弹反 '+stats.parries+'　受击 '+d.miss:studyHint(d.i,true);
  htmlIfChanged(tag,'<b>'+label+'</b><span>'+action+'</span>')
 }else if(expedition?.current){
  const x=expedition.current;
  htmlIfChanged(tag,'<b>第 '+(expedition.turn+1)+' 潮　·　'+x.name+'</b><span>'+penalties[x.curse][0]+'　·　'+expedition.score+' 分</span>');
  $('stageTitle').hidden=opening<=0;
  if(opening>0)htmlIfChanged($('stageTitle'),'<small>归潮远征 · 第 '+(expedition.turn+1)+' 潮</small>'+x.name)
 }
}
