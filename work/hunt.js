// The tidal observatory. Single fights are independent of the kingdom and the sequential trial.
let hunt=null;
const emerald=[.22,1,.758];
const huntBook=[
 ['霜冠白鹿 · 凛','雾阶','犄角下沉后会直冲。躲过踏地，再穿过冰痕之间的空隙。','#afe7f5'],
 ['赤绡翼龙 · 弦','赤绡','展翼俯冲可以弹反。吐息会沿三条路径依次炸开。','#ff9874'],
 ['蚀日之王 · 晦','蚀日','半血后会进入永夜。留意回身追斩，等变身结束再放终结技。','#fada81'],
 ['溟海之眼 · 朔','潮渊','八臂收拢时贴身防守。避开接连浮现的潮印，半血后节奏加快。','#87efce']
];
const huntBadge=[
 'M0 14L-6 3L-4 -5L0 -8L4 -5L6 3Z M-3 -3L-12 -10L-16 -18M-8 -7L-7 -16M-12 -10L-18 -11M3 -3L12 -10L16 -18M8 -7L7 -16M12 -10L18 -11M0 -6V3',
 'M0 14L-5 2L-3 -6L0 -2L3 -6L5 2Z M-4 0L-13 -11L-20 -14L-13 6L-5 4M4 0L13 -11L20 -14L13 6L5 4M-6 2L-16 -7M6 2L16 -7',
 'M-11 8L-16 -10L-6 -3L0 -16L6 -3L16 -10L11 8ZM-10 12H10M0 -9L-3 0L0 4L3 0Z',
 'M-17 0Q0 -20 17 0Q0 20 -17 0ZM0 -6L-4 0L0 6L4 0Z M-10 9L-15 15M10 9L15 15M0 13V18M-10 -9L-15 -15M10 -9L15 -15M0 -13V-18'
];
const huntKey=i=>'ashmoon.hunts.'+Number(standard)+'.'+i;
// Shared visual language for the observatory, practice court and voyage panels.
// The portrait is a preview of the currently focused action. It adds no extra
// focus stop, and the actual battle still begins with the original button.
// A small relief print of the last ferry. It sits behind the page margin
// rather than adding another selectable panel or a texture dependency.
const odCoast='<svg class="od-coast" viewBox="0 0 568 116" aria-hidden="true" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round">'+
 '<g stroke-width="1.3"><path d="M4 106q56-5 100-19t78-8q74 9 105-7t45-8q24 11 54 7t50-26q14-21 37-18 15 2 19 14-20-11-30 3 14-8 24 3-30-1-31 20-2 24 44 22t65-19"/>'+
 '<path d="M50 110q53-23 102-16t73-2m-79-7q80 6 117-4t64-2q67 13 100-27 27-37 51-28M189 107q47-1 77-16t77-3q70 13 100-28 12-20 29-21M248 106q41-20 81-11t80-1q31-8 37-23-3 23 29 28t67-3"/>'+
 '<path d="M345 109q52-2 90-17 20 17 90 15m-76-8 1 8m-34-6 4 6m-13-7 3 5M450 29q7-13 27-11m-42 8q8-10 18-11M500 85q26-5 61-28m-51 8q16-2 28-14"/>'+
 '<path d="M112 72q39-8 54-23l22 11 40-33q24 27 46 35l19 6m-102-9 32-24-7 17 10-7 6 17m-96 7 30-13-5 8m9-10 23 12m21-5 13-11-3 14M169 70l47 5 65-9"/>'+
 '<path d="M307 70v-36l-18 24 18-2m4-17 12 15h-12Zm-32 24q32 5 50-5l-8 10h-30Zm19 7h26m11 4h22M147 22q13-2 19 7 4-12 17-14m-51 23q10-3 14 1 7-7 14-6m115-8q10-2 16 4 4-9 14-10"/>'+
 '<path d="M335 34h55q14-1 11-7-2-4-7-1 2-12-10-11-6 0-7 7-5-3-10 2h-25m23 5h22m-20 10h54"/></g>'+
 '<g fill="currentColor" stroke="none"><path d="m208 46 20-19 25 24-22-14 6 12-10-8-4-9zm79 11 17-20-3 13zm26-14 10 11-7-3zM431 47q19-32 48-26-29 1-42 24-19 28-47 31 27-7 41-29Z"/>'+
 '<circle cx="270" cy="43" r="9.2"/><circle cx="466" cy="10" r="2.2"/><circle cx="491" cy="23" r="2.6"/><circle cx="502" cy="29" r="1.68"/></g></svg>';
const odChop='<svg class="od-chop" viewBox="0 0 34 37" aria-hidden="true">'+
 '<path fill="currentColor" d="m3 3 12-2 3 1 13-1 1 8-1 4 2 5-1 16-7 1-4-1-5 2-13-1L1 21l2-6L1 8Z"/>'+
 '<path stroke="#f9e0ae" fill="none" stroke-width="1.65" d="M5 6 28 4l1 26-23 2ZM7 19l6-8 5 8 4-4 5 6M8 24q4-3 9-1t10 0M9 28l14-1"/>'+
 '<circle cx="22" cy="10" r="2.55" fill="#ffebbc"/></svg>';
const odRule='<svg class="od-rule" viewBox="0 0 194 10" fill="none" aria-hidden="true" stroke="currentColor">'+
 '<path d="M1 5 5 1l4 4-4 4Zm8 0h42l4-3 5 3-5 3-4-3m9 0 133-.4-50 1.1Z"/><path fill="currentColor" stroke="none" d="m4 5 1.1-1 1.5 1L5 6.4ZM12 4 47 5l-31 .8ZM66 1l28 1-30 .6Z"/></svg>';
const odSilkEdge='<svg class="od-edge" viewBox="0 0 27 468" preserveAspectRatio="none" fill="none" aria-hidden="true">'+
 '<path fill="#d1a055" opacity=".53" d="M19 0h8v468h-9l5-41-6 21 3-94-5 37 3-62-2-27 5-66-4 21 1-48-4 18 3-62-3-37 4-41-5-30 4 6-3-37 5 12Z"/>'+
 '<path d="M10-1 16 47 11 31l3 53-3 44 2 62-1 29 3 14-2 86 4 58-3 90M9 69l-1 79m0 16 1 12m-2 47 3 81m-1 42 3 77" stroke="#f0c681" opacity=".69" stroke-width="1.18"/></svg>';
const odGlyphs={
 place:'M2 10q4-1 10-7 6 6 10 7H2Zm2 4h16M6 14v6m12-6v6m-15 1h18M12 3V1',
 watch:'M20.5 13a8.5 8.5 0 1 1-17 0 8.5 8.5 0 0 1 17 0M9 2h6m-3 0v2m0 9 3.5-4M18 6l2-2',
 award:'M12 2 2 10l10 9 10-9ZM7 10l5-4 5 4-5 5Zm0 7-3 5 5-2 2 2 1-3 2 3 2-2 5 2-4-5',
 enter:'M3 12h17m-6-5 6 5-6 5M6 9l3 3-3 3m-3-6 3 3-3 3',back:'M21 12H4m6-5-6 5 6 5m8-8-3 3 3 3m3-6-3 3 3 3',
 repeat:'M20 10a8 8 0 1 0-1.8 7M20 4v6h-6',
 eclipse:'M16 3a9.5 9.5 0 1 0 5.3 12A9 9 0 0 1 16 3Zm2 3 1.1 2.1L21 9l-1.9.9L18 12l-1-2-2-1 2-1Z',
 sail:'M3 16h18l-3 5H6l-3-5ZM11 13V2L3 13h8Zm3-9v9h6l-6-9Z',
 journal:'M4 4h12a3 3 0 0 1 3 3v14H6a2 2 0 0 1-2-2V4ZM4 19a2 2 0 0 1 2-2h13M8 8h7m-7 4h4',
 switch:'M3 11q2-7 10-6l5 1-2-4m2 4-4 2M21 13q-2 7-10 6l-5-1 2 4m-2-4 4-2',check:'m4 12 5 5L20 6',
 blade:'m3 21 6-6m-3-4 7 7M8 13l9-10h4v4l-10 9',
 bell:'M5 14v-4a7 7 0 0 1 14 0v4l2 3H3l2-3ZM12 1v2m-3 17q3 4 6 0',
 waves:'M2 18q2-2 5 0t5 0 5 0 5 0M4 14c8-1 5-9 11-10q5 0 5 5c-1-2-4-2-5 0q-1 4 5 5M9 13l2-1',
 medal:'M4 8 12 2l8 6-2 10-6 4-6-4Zm4 1 4 3 4-3m-4 3v6',
 ink:'M8 14 18 3q4-1 3 3L11 17M8 14l3 3c-2 4-5 4-9 4 3-2 1-6 6-7Zm7-6 2 2M15 20h6',
 star:'M12 2l2.3 7.5L22 12l-7.7 2.5L12 22l-2.3-7.5L2 12l7.7-2.5ZM18 3v3m-1.5-1.5h3',
 bird:'M12 11 20 4l-1 7 3 2-7 2-3 6-3-6-7-2 3-2-1-7 8 7Zm0 0v4',
 vigil:'M18 4A9.5 9.5 0 1 0 21 16C13 19 6 8 15 3m3 5v5m-2.5-2.5h5',
 dawn:'M2 16h20M6 16a6 6 0 0 1 12 0M12 3v3M4 7l2 2m14-2-2 2M6 20h12',
 camp:'M12 2c0 8-7 6-7 13a7 7 0 0 0 14 0c0-4-1-6-3-8q1 4-2 5c2-5-2-10-2-10Zm0 12q-5 6 0 8 5-2 0-8Z',
 chorus:'M3 12h18M6 8v8m4-12v16m4-14v12m4-10v8',
 heart:'M12 21 4 13A6 6 0 1 1 12 5a6 6 0 1 1 8 8Z',
 sun:'M18 12a6 6 0 1 1-12 0 6 6 0 1 1 12 0ZM12 1v2m0 18v2M1 12h2m18 0h2M4 4l1.5 1.5m13 13L20 20M20 4l-1.5 1.5m-13 13L4 20',
 challenge:'M4 4h16v16H4zM4 8h16M8 2v4m8-4v4m-8 8 3 3 5-5',
 crest:'M3 7l5 3 4-7 4 7 5-3-2 10H5L3 7Zm3 13h12',
 tuning:'M3 7h5m4 0h9M8 5h4v4H8zM3 17h9m4 0h5m-9-2h4v4h-4z',
 cross:'M12 4v16M4 12h16',
 wind:'M2 8h11a3 3 0 1 0-3-3M4 12h15a2.5 2.5 0 1 0-2.5-2.5M3 16h10a3 3 0 1 1-3 3',
 flask:'M8 3h8l-1 3v2c5 3 6 9 2 13H7c-4-4-3-10 2-13V6ZM9 6h6M6 14q2-1 6 0t6 0',
 alloy:'M12 2Q8 5 4 5v6q0 7 8 11 8-4 8-11V5q-4 0-8-3ZM8 11l3 3 5-6',
 paper:'M5 4h13v13H5a2 2 0 1 0 0 4h14a2 2 0 0 0 0-4h-1M5 4a2 2 0 1 0 0 4V4Zm0 13V8m4 0h5m-5 4h4',
 broken:'M10 3Q2 5 3 13t10 8q6-1 8-7-6 3-9-2T10 3ZM17 2l-1 4 3 1-2 3',
 spirit:'M12 2v2M6 5h12M7 5q-7 6 0 12h10q7-6 0-12M9 5q-4 6 0 12M15 5q4 6 0 12M6 17h12m-6 0v5m-3-2v1m6-1v1',
 leap:'M5 15q0-12 15-12 1 13-12 14l-4 4-1-6h2ZM7 10q2-4 6-8m0 6q2 3 6 3m-3-5v.1m-6 8q3 2 4 5m1-11h.1',
 seal:'M4 3h16v17H4zM8 7h8m-4 0v4m-4 0h8m-8 4h8M12 11v6',
 haze:'M3 13h17M5 17h14m-15 4h12M6 10a3 3 0 1 1 2-6 5 5 0 0 1 9 2 3 3 0 1 1 1 5',
 gold:'M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0ZM9 9h6v6H9ZM5 12h1m12 0h1',
 rest:'M15 5a3 3 0 1 1-6 0 3 3 0 0 1 6 0Zm-3 3v13m-5-10h10M2 14q1 6 10 7 9-1 10-7m-19-1 3 2m15-2-3 2',
 shoal:'M17 12A5 5 0 1 1 7 12a5 5 0 0 1 10 0ZM12 2v5m0 10v5M2 12h5m10 0h5'
};
function odIcon(name){
 return '<svg class="od-icon" viewBox="0 0 24 24" fill="none" aria-hidden="true" stroke="currentColor" stroke-width="1.62" stroke-linejoin="round" stroke-linecap="round"><path d="'+(odGlyphs[name]||odGlyphs.star)+'"/></svg>'
}
function odAction(title,call,icon='',focus=''){
 return '<button class="menuBtn od-action" '+(focus?'data-od-focus="'+focus+'" ':'')+'onclick="audioStart();'+call+'">'+(icon?odIcon(icon):'')+'<span>'+title+'</span></button>'
}
function odPage(style,content){
 $('sheet').innerHTML='<div id="od-page" class="'+style+'">'+odCoast+content+'</div>'
}
const odTime=n=>String(n).replace('∶',':');
const odBossImage=i=>'beast'+(i>=7?i+3:i);
const odHuntArt=['frostCourt','beast1','throne','abyss','crab','ink','paper','scales','carried','beast12'];
const odX={hero:64,stage:76,price:35,frostCourt:58,beast0:51,beast1:55,beast2:51,beast3:48,beast4:39,beast5:46,beast6:48,beast10:42,beast11:51,beast12:49,ink:57,carried:48,crab:47,scales:39,glass:46,port:61};
function odPicture(id){
 return '<img draggable="false" decoding="async" alt="" style="object-position:'+(odX[id]||50)+'% 50%" src="'+printUrl(id)+'">'
}
function odBossCard(i,other=false){
 const [name,where,tip]=huntBook[i],best=other?eclipseRecord(i):Number(readValue(huntKey(i)));
 return {art:other?odHuntArt[i]:odBossImage(i),place:where,title:other?eclipseRoster[i][0]+' · '+name.split(' · ')[0]:name,
  tip:other?eclipseRoster[i][1]:tip,mark:best?(other?'最佳 '+eclipseGrade[best.rank]+'等 · '+odTime(eclipseClock(best.time)):'最快 '+odTime(timeText(best))):'',seal:i}
}
function odHeroCaption(card){
 const {place,icon='place',title,tip,mark,seal}=card;
 const emblem=seal===undefined?'':'<svg class="od-emblem" viewBox="-23 -23 46 46" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="'+huntBadge[seal]+'"/></svg>';
 return '<div class="od-hero-top">'+odIcon(icon)+'<span>'+place+'</span>'+emblem+'</div>'+
  '<div class="od-hero-caption">'+(mark?'<div class="od-hero-note">'+mark+'</div>':'')+'<h3>'+title+'</h3>'+(tip?odRule+'<p>'+tip+'</p>':'')+'</div>'
}
function odHero(card,focus=''){
 return '<aside class="od-hero" data-showing="'+focus+'" data-art="'+card.art+'"><div class="od-photos">'+odPicture(card.art)+'</div><div class="od-overprint">'+odHeroCaption(card)+'</div>'+odSilkEdge+'</aside>'
}
function odysseySelect(button){
 if(mode==='engrave')return engraveSelect(button);
 const key=button?.dataset.odFocus;if(!key)return;
 const aside=$('od-page')?.querySelector('.od-hero');
 if(!aside||aside.dataset.showing===key)return;
 const [kind,index]=key.split('-'),i=Number(index);
 const card=kind==='hunt'||kind==='alt'?odBossCard(i,kind==='alt'):kind==='series'?odSeriesCard():odLessonCard(i);
 const photos=aside.querySelector('.od-photos');
 if(aside.dataset.art!==card.art){
  // The previous plate stays behind the new one during its short dissolve.
  while(photos.children.length>1)photos.firstElementChild.remove();
  photos.insertAdjacentHTML('beforeend',odPicture(card.art));
  aside.dataset.art=card.art
 }
 aside.querySelector('.od-overprint').innerHTML=odHeroCaption(card);
 aside.dataset.showing=key
}
function odHuntChoices(other){
 const id=other?'eclipseCards':'tides';
 return '<div id="'+id+'" class="od-roster">'+huntBook.map(([name,where],i)=>{
  const best=other?eclipseRecord(i):Number(readValue(huntKey(i)));
  const label=other?eclipseRoster[i][0]:name;
  const sub=other?name.split(' · ')[0]:best?odTime(timeText(best)):where;
  return '<button data-od-focus="'+(other?'alt':'hunt')+'-'+i+'" aria-label="'+(other?label+' · ':'')+name+'" onclick="audioStart();'+(other?'startEclipse':'startHunt')+'('+i+')">'+
   odPicture(odBossImage(i))+'<span><b>'+label+'</b><span class="od-roster-meta">'+(best&&!other?odIcon('watch'):'')+sub+'</span></span>'+
   (best?'<span class="od-medal">'+(other?eclipseGrade[best.rank]:odIcon('check'))+'</span>':'')+'</button>'
 }).join('')+'</div>'
}
function odHeadline(title,aside=''){
 return '<header class="od-head"><h2>'+title+odChop+'</h2>'+(aside?'<div class="od-context">'+aside+'</div>':'')+'</header>'
}
function odStats(pairs){
 return '<div class="od-stats">'+pairs.map(([k,v])=>'<span>'+k+'<b>'+odTime(v)+'</b></span>').join('')+'</div>'
}
function odResult(card,title,content,links,pause=false){
 odPage('od-split od-small '+(pause?'od-paused':'od-result'),
  odHero(card)+'<section class="od-main">'+odHeadline(title)+content+'<div class="od-links"'+(pause?' id="odPauseLinks"':'')+'>'+links+'</div></section>')
}
function huntShelf(){
 if(eclipsePane){eclipseShelf();return}
 const count=huntBook.filter((_,i)=>Number(readValue(huntKey(i)))>0).length;
 odPage('od-split od-hunts',
  odHero(odBossCard(0),'hunt-0')+'<section class="od-main">'+odHeadline('雾海猎场',odIcon('award')+'已讨伐 <b>'+count+' / 10</b>')+
  '<p class="od-intro">'+eclipseDifficultyName(standard)+'难度 · 单场计时，旅程与试炼进度保持不变。</p>'+
  odHuntChoices(false)+'<footer class="od-footer">'+odAction('异相猎场','eclipseSelect(true)','eclipse')+odAction('返回','backPage()','back')+'</footer></section>')
}
function startHunt(i,camp=false){
 eclipsePane=false;
 drill=expedition=null;
 if(camp){
  if(!quest||mode!=='camp'||quest.taken.length<2)return;
  remember()
 }
 let owner=camp?JSON.parse(JSON.stringify(quest)):null;
 hunt={i,owner,won:false};retryHunt()
}
function retryHunt(){
 let {i,owner}=hunt;stopVoice();quest=null;duel=false;streak=0;clock=0;respawns=0;
 hunt.won=false;hunt.reward=0;stats={parries:0,hits:0,ripostes:0,dodges:0};
 bonus=owner?owner.bonus.slice():[];mode='play';spawn(i>=4?tideKin[southHunts[i-4]].stage:i===3?0:i);
 if(i>=4){
  B=kinEnemy(southHunts[i-4],[0,0,-3.15]);actorList=[P,B];B.wait=.57
 }
 if(i===3){
  B=actor('abyss',[0,0,-3.47],PI,1.55,Math.round((standard?1320:910)*pilgrimPower(owner)),emerald);
  B.label=huntBook[i][0];B.wait=.185;actorList=[P,B];pose(B,false);
  if(owner)campLoadout(owner)
 }
 if(hunt.eclipse)eclipseSetup();
 cameraStep(0,true);sfx('bell');uiMode()
}
function huntOver(){
 if(hunt.eclipse){eclipseFinish();return}
 hunt.won=P.hp>0;
 if(hunt.won){
  let old=Number(readValue(huntKey(hunt.i)));
  hunt.record=!hunt.owner&&(!old||clock<old);
  if(hunt.record)writeValue(huntKey(hunt.i),clock.toFixed(3));
  if(!hunt.owner&&!P.wounded)award('flawless');
  if(huntBook.slice(0,7).every((_,i)=>Number(readValue(huntKey(i)))))award('hunter');
  if(huntBook.every((_,i)=>Number(readValue(huntKey(i)))))award('deepHunt');
  if(hunt.owner&&!hunt.owner.tide){
   hunt.reward=380;hunt.owner.souls+=hunt.reward;hunt.owner.tide=true;
   cachedKing=JSON.parse(JSON.stringify(hunt.owner));writeValue(kingKey,JSON.stringify(cachedKing))
  }
 }
 mode='report';uiMode()
}
function huntReturn(){
 let {owner,eclipse,i,previous}=hunt;hunt=null;stopVoice();
 if(eclipse)standard=previous;
 if(owner){
  cachedKing=owner;openKing(true);P.pos=plus(camp(zone),[0,0,1.75]);pose(P,false);cameraStep(0,true);
  mode='camp';uiMode();if(quest.tide){award('eye');playOnce('abyss')}
 }else{
  // An abandoned hunt has no campaign or trial checkpoint to save.
  mode='menu';toMenu();eclipsePane=!!eclipse;page('hunts');
  if(eclipse)select(i,false)
 }
}
function huntPause(){
 const {i,owner}=hunt;
 odResult(odBossCard(i),'战斗暂停','<p>雾海猎场 · '+eclipseDifficultyName(standard)+'</p>',
  odAction('继续战斗','pauseToggle()')+odAction('重试本场','retryHunt()')+odAction('游戏设置',"page('settings')")+odAction(owner?'返回余火':'另选首领','huntReturn()'),true)
}
function huntPanel(){
 if(hunt.eclipse){eclipsePanel();return}
 const {won,i,owner,record,reward}=hunt;
 const info=won?(reward?'获得 380 残烬与还潮。今后每瓶余烬额外恢复 16 点生命。':record?'刷新了本场最快纪录。':'潮声渐远，海面恢复了平静。'):'再试一次，或换一位首领。';
 const card=odBossCard(i);
 if(won)card.tip='';
 odResult(card,won?'讨伐成功':'烬灭','<p>'+info+'</p>'+
  odStats([['耗时',timeText(clock)],['弹反',stats.parries],['处决',stats.ripostes],['闪避',stats.dodges]]),
  odAction('再战本场','retryHunt()','repeat')+odAction(owner?'返回余火':'另选首领','huntReturn()','back'))
}
function tideOffer(){
 if(quest.taken.length<2)return '<p>拾得两件遗物可在余火挑战溟海之眼　'+quest.taken.length+' / 2</p>';
 return btn(quest.tide?'再战 · 溟海之眼':'挑战 · 溟海之眼','startHunt(3,true)')+'<p>'+(quest.tide?'还潮　每瓶余烬额外恢复 16 点生命':'首次讨伐可获得还潮与 380 残烬，落败不会丢失残烬')+'</p>'
}
wildOrders.abyss=['drift','grasp','undertow','spine','gyre','grasp','drift','undertow'];
Object.assign(acts,{
 drift:[1.092,.781,26,3.372,1.673,6.7],grasp:[.73,.606,21,3.96,2.176,.77],
 spine:[.894,.634,26,4.36,1.386,.48],undertow:[1.352,.916,29,3.47,3.2,0],gyre:[1.312,1.01,34,4.85,3.2,0]
});
function deepThreat(name){
 let a=face(B,P);
 if(name==='undertow'){
  for(let i=0;i<7;i++){
   let q=a+(i-3)*.403,r=4.61+(i%2)*.89;
   sigil(localPt(B.pos,q,0,0,r),1.424,B.wind+.142+.12*(B.seq%2?6-i:i),emerald);sigils.at(-1).element='tide'
  }
 }else if(name==='gyre'){
  for(let i=0;i<9;i++){
   let q=a+(i+.5)*TAU/9;
   sigil(localPt(B.pos,q,0,0,6.914),1.76,B.wind+.48+.046*i,ice);sigils.at(-1).element='tide'
  }
 }
}
function eyePose(a){
 let m=a.mats={},t=elapsed,k=a.type,wind=a.act==='strike'?a.t/a.wind:0;
 let prep=smooth(wind/.62)*(1-smooth((wind-.665)/.329));
 let hit=a.act==='strike'?smooth((wind-.64)/.36)*(1-smooth((a.t-a.wind)/max(.17,a.dur-a.wind))):0;
 let low=a.act==='stun'?min(smooth(a.t/.28),smooth((a.dur-a.t)/.27)):a.act==='dead'?smooth(a.t/.96):0;
 let hurt=a.act==='hurt'?sin(PI*clamp(a.t/a.dur)):0,cast=a.act==='change'?sin(PI*a.t/a.dur):0;
 let h=2.439+.147*sin(t*2.423)-1.17*low+.583*prep-.939*hit+cast*1.067;
 m.body=chain(move(...a.pos),ry(a.yaw),move(0,h,.536+.332*prep-.193*hit),rx(-.107-.214*low+.148*hurt+.164*prep),rz(.093*cos(t*1.47)+.216*hit));
 m.eye=chain(m.body,move(0,0,-1.256),ry(clamp(turn(a.yaw,face(a,P)),-.214,.214)+.084*sin(t*1.462)),rx(-.093+.082*sin(t*1.674)-.226*prep));
 m.halo=chain(m.body,move(0,0,1.253),rz(-t*.268+hit*.416+cast*1.525));
 for(let j=0;j<8;j++){
  let yaw=j*PI/4,phase=j*2.367+t*(a.phase?3.035:1.91);
  let reach=k==='grasp'||k==='spine'||k==='drift'?hit*max(0,-sin(yaw)):hit;
  let prev=m.body;
  for(let i=0;i<5;i++){
   let n='coil'+j+i;
   let segment=[1.051,.408,.024,-.417,-.617][i];
   let curl=segment+.148*sin(phase-i*.54)+[.517,.242,-.343,-.292,-.169][i]*prep+.7*low*(i===0?1:0);
   curl=mix(curl,[1.477,-.169,-.094,-.149,-.069][i],reach);
   let base=chain(prev,move(...meshes['abyss_'+n].p));
   if(i===0)base=chain(base,ry(-yaw+.148*sin(phase)+.33*prep+(k==='gyre'?hit*1.62:0)));
   prev=m[n]=chain(base,rz(curl),rx(.171*cos(phase+i*.71)))
  }
 }
 a.heart=xf(m.eye,0,0,-.738);a.base=xf(m.body,0,0,-.774);a.tip=xf(m.coil64,0,-1.14,0)
}
function eyeFX(a){
 let c=a.phase?[1,.43,.19]:emerald;
 glow(a.heart,.943,c,.54+.165*sin(elapsed*3));
 for(let j=0;j<8;j++){
  let p=xf(a.mats['coil'+j+'4'],0,-1.173,0);
  glow(p,.45,c,.787);
  let b=j*PI/4+elapsed*.367;
  glow(xf(a.mats.halo,2.405*cos(b),2.405*sin(b),0),.826,c,.465)
 }
}

