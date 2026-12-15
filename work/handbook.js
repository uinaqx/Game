// Shared outline symbols for the reference, the sanctuary and the viewfinder.
const travelMarks={
 left:'M16 4 6 12l10 8m-4-8h6',right:'M8 4l10 8-10 8m4-8H6',
 back:'M20 12H4m7-7-7 7 7 7',close:'M6 6l12 12M18 6 6 18',
 guide:'M3 5q4-3 9 0 5-3 9 0v14q-4-3-9 0-5-3-9 0zM12 5v14M6 8h3m-3 3h3m6 .5h3m-3 3h3',
 keyboard:'M4 5h16q2 0 2 2v10q0 2-2 2H4q-2 0-2-2V7q0-2 2-2zM6 9h.1M10 9h.1M14 9h.1M18 9h.1M6 12h.1M10 12h.1M14 12h.1M18 12h.1M8 15h8',
 pad:'M8 5.5h8q3.1 0 4.1 3l1.6 7q.7 5.2-3.6 2.8l-2.9-2.8H8.8l-2.9 2.8q-4.3 2.4-3.6-2.8l1.6-7q1-3 4.1-3zM6 10.4h4m-2-2v4m7-.9h.1m2.6-2.2h.1',
 camp:'M12 2c1 5-6 6-3 11-2 0-3-2-3-3-4 5 0 11 6 11s10-6 6-11c0 2-1 3-2 3 2-4 0-8-4-11zm-1 18c-2-2 0-4 1-5 1 2 3 3 1 5',
 gem:'M12 2 5 14l7 8 7-8ZM12 7l-3 7 3 4 3-4zM2 12l2-3m16 0 2 3',
 heart:'M11 20C6 20 2 17 2 10c3 0 4 1 6 3M13 20c5 0 9-3 9-10-3 0-4 1-6 3M12 3c-5 6-6 10 0 15 6-5 5-9 0-15Zm-6 19 6-2 6 2',
 power:'m4 21 5-5M5 13l6 6m-4-5 9-10 5-1-2 5-9 8M3 7l4 1-1-5m11 14 4 .2m-5 2 2 2',
 map:'m3 5 6-2 6 3 6-2v15l-6 2-6-3-6 2zM9 3v15m6-12v15',
 seal:'m12 2 9 6v8l-9 6-9-6V8zM12 7l4 5-4 5-4-5z',
 bell:'M4 17q2-2 2-7a6 6 0 0 1 12 0q0 5 2 7zM12 2v2m-2 16q2 2 4 0',
 deep:'M3 9q3 2 6 0 3-2 6 0 3 2 6 0M3 14q3 2 6 0 3-2 6 0 3 2 6 0M3 19q3 2 6 0 3-2 6 0 3 2 6 0M12 2v3m-2-2 2 2 2-2',
 contract:'M7 3h11v8m-4 10H5q-2 0-2-2v-2h10m-8 0V5q0-2 2-2m2 4h5m-5 4h3m3.2 6L21 11.3l1.6 1.6-5.8 5.8L14 20z',
 lock:'M7 10V8a5 5 0 0 1 10 0v2M6 10h12q2 0 2 2v7q0 2-2 2H6q-2 0-2-2v-7q0-2 2-2zm6 4v3',
 tide:'M2 11Q11-1 22 11 12 23 2 11Zm7 0a3 3 0 1 0 6 0 3 3 0 1 0-6 0ZM4 18q3 3 6 1t5 0 6-1M12 2v2M3 5l2 1m14 0 2-1',
 aperture:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M8 3l6 10m5-8-6 10M22 13H10M16 21l-6-10m-5 8 6-10M2 11h12',
 frame:'M3 9V4h5M16 4h5v5m0 6v5h-5m-8 0H3v-5M12 9v6m-3-3h6',
 angle:'M4 19 19 5M4 19h17m-8-9q4 4 4 9M4 19h.1',
 exposure:'M3 7q0-4 4-4h10q4 0 4 4v10q0 4-4 4H7q-4 0-4-4zM5 19 19 5M6.3 8.5h4.4M8.5 6.3v4.4M13.6 15.8H18',
 roll:'M2 12h4m12 0h4M9 12h6M4 18a10 10 0 0 1 4-15M20 6a10 10 0 0 1-4 15M4 9l4-6 2 5M20 15l-4 6-2-5',
 reset:'M4 10a8.1 8.1 0 1 1 1 8M4 4v6h6',
 hide:'m3 3 18 18M5 7q-2 2-3 5 4 7 10 7 3 0 5-1M8 6q8-3 14 6l-2 3M9 9a4.2 4.2 0 0 0 6 6',
 palette:'M16.5 9a4.5 4.5 0 1 1-9 0 4.5 4.5 0 1 1 9 0zm-4 6.5a4.5 4.5 0 1 1-9 0 4.5 4.5 0 1 1 9 0zm8 0a4.5 4.5 0 1 1-9 0 4.5 4.5 0 1 1 9 0z',
 weather:'M11 10a4 4 0 1 0-5 4M8 3v2m-6 5h2M3 5l1 1m9-1-1 1m-6 9q-3 5 2 5h10a3.5 3.5 0 0 0 0-7 5 5 0 0 0-9 1q-2 0-3 1z',
 people:'M16 8a4 4 0 1 1-8 0 4 4 0 1 1 8 0zM4 21a8 7 0 0 1 16 0',
 alone:'m3 3 18 18M9 5a4 4 0 0 1 6 6m-8 4a8 7 0 0 0-3 6m4-6q4-2 8 0',
 grid:'M4 3h16q1 0 1 1v16q0 1-1 1H4q-1 0-1-1V4q0-1 1-1zM9 3v18m6 0V3M3 9h18m0 6H3',
 output:'M4 4h16q2 0 2 2v11q0 2-2 2H4q-2 0-2-2V6q0-2 2-2zm2 8v3h3m6-7h3v3m-6 1 5-3M7 14l3-2',
 tune:'M2 8h6m4 0h10M2 16h10m4 0h6m-14-8 2-3 2 3-2 3zM12 16l2-3 2 3-2 3Z'
};
function travelGlyph(name){
 return '<svg aria-hidden="true" class="travelGlyph" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.62" stroke-linejoin="round" stroke-linecap="square"><path d="'+travelMarks[name]+'"/></svg>'
}

// A hand-cut tidal border for the underside of the illustrated leaf.
function travelBorder(){
 return '<svg aria-hidden="true" class="travelTide" viewBox="0 0 330 102" fill="none"><g stroke="currentColor" stroke-width="1.04">'+
  '<path d="M-18 83q42-34 85-9c36 21 79 35 119 1s62-47 86-36q15 8 10 19c-5 12-23 5-16-6q3-4 7-1M-10 90q40-34 77-8t87 22M195 76c47-43 66-38 69-36-19 10-18 33-2 37 30 8 50-32 87-33M139 101c39-1 70-32 107-47M167 103c43-8 55-30 78-36M206 100c46-23 33 4 83-18s39-22 64-22"/>'+
  '<path d="M-18 61q28-11 52 3m-41 1q20-5 30 0M47 63c49 15 72 45 126 13s70-70 114-47q18 11 16 23M107 73q19 9 41 6m22-12c29-16 43-48 82-51M215 36c36-19 68-19 81 18M238 77q15 10 39 4M295 86q21-9 46-10m-27-38q10-8 23-7"/>'+
  '<path d="M310 33q-14-23-44-23 36-2 44 23Zm-90-16 7-8 11 1M175 51q24-26 39-29" stroke-width=".77"/></g>'+
  '<path d="M8 100Q36 73 60 84T95 102ZM188 101c62-34 39-14 84-13-25 8-55 9-84 13ZM313 56q4-23 21-25-8 5-11 13Z" fill="currentColor" opacity=".6"/></svg>'
}
function travelRule(){
 return '<svg aria-hidden="true" class="travelRule" viewBox="0 0 140 13" fill="none" stroke="currentColor" stroke-width="1"><path d="M0 6.5h117l6-5 6 5-6 5-6-5m12 0h10M17 3.5h37l4 3-4 3H39"/><path d="m121 6.5 2-2 2 2-2 2Z" fill="currentColor"/></svg>'
}

// Every keyboard binding shown in the travel handbook follows the live profile.
let helpChapter=0;
const manualTitles=['启程','攻防','流派','连招','旅途'];
function manualStep(step){
 helpChapter=(helpChapter+manualTitles.length+step)%manualTitles.length;
 sfx('paper');uiMode();select(helpChapter,false)
}
function manualOpen(i){helpChapter=i;manualStep(0)}
function manualPanel(){
 const labels=['渡口初行','见招拆招','听潮与写意','进阶连段','旅途小事'];
 const art=['sun','beast2','ink','hero','whaleStreet'];
 const paragraph=(title,body)=>'<p><b>'+title+'</b>'+body+'</p>';
 const pair=(name,k,pad)=>'<div role="row"><span role="cell">'+name+'</span><div role="cell">'+(Array.isArray(k)?k.map(key).join(''):key(k))+'</div><small role="cell">'+pad+'</small></div>';
 const list=rows=>'<div class="manualKeys" role="table" aria-label="操作对照"><header role="row"><strong role="columnheader">操作</strong><strong role="columnheader">'+travelGlyph('keyboard')+'键鼠</strong><strong role="columnheader">'+travelGlyph('pad')+'手柄</strong></header>'+rows.map(a=>pair(...a)).join('')+'</div>';
 const K=bound,press=(n,pad)=>deviceKey(K(n),pad);
 let detail='';
 if(helpChapter===0){
  detail=list([['移动',['KeyW','KeyA','KeyS','KeyD'].map(K),'左摇杆'],['转向','鼠标 / 方向键','右摇杆'],
   ['翻滚 / 长按疾行',K('ShiftLeft'),'B'],['交互 / 恢复',K('KeyR'),'A / Y'],['展开舆图','Tab','视图键'],['旅人手记',K('KeyN'),'暂停菜单']])+
   paragraph('从落日岬出发','按 '+press('KeyT','方向上')+' 查看当前目标和路线，再按收起。穿过朱门到渡鸦庭。取回东西两枚王印，再往北找王。向南可追查末班船。舆图上的菱形指向目的地，红色虚线表示道路封锁。')+
   paragraph('余火与残烬','在余火旁休息、强化或更换刻印。可从舆图传送到点亮的余火。陨落后，记得在下次陨落前回到原地取回残烬。')
 }else if(helpChapter===1){
  detail=list([['五段轻击','左键 / '+K('KeyJ'),'RB'],['重击 / 派生','右键 / '+K('KeyK'),'方向左'],['格挡 / 弹反',K('Space')+' / 中键','LB'],
   ['飞瀑 / 万剑归潮',K('KeyQ'),'RT'],['切换流派',K('KeyE'),'方向下'],['切换目标',K('KeyB'),'方向右']])+
   paragraph('金光','十字金光亮起时按 '+press('Space','LB')+' 弹反，可中断连击。架势条满后，靠近跪地的敌人轻击处决。')+
   paragraph('红圈','范围攻击与地面潮印无法格挡。离开红圈或按 '+press('ShiftLeft','B')+' 翻滚，体力耗尽时也能用。极限闪避后可反击。')+
   paragraph('终结能量','命中、弹反或极限闪避可以蓄能。有一至两段时按 '+press('KeyQ','RT')+'，消耗一段发动「飞瀑」，不消耗体力。满三段再按，耗尽能量释放「万剑归潮」。')
 }else if(helpChapter===2){
  detail=list([['切换流派',K('KeyE'),'方向下'],['踏影 / 引川',K('KeyZ'),'X'],['潮生 / 落印',K('KeyX'),'LT'],['长夜尽 / 天河倒悬',K('KeyC'),'右摇杆按下']])+
   paragraph('月华','普通攻击命中或弹反可积攒月华。三种月华技分别消耗 20、35、100 点。格挡或翻滚可以中断动作，已经花掉的月华不会返还。')+
   paragraph('听潮','用踏影贴身，或从远处以潮生起手。按住轻击连出五段，途中接重击会改变招式。贴近敌人后，用长夜尽追击。')+
   paragraph('写意','用引川把近处的敌人拉回来。按 '+press('KeyX','LT')+' 施放落印，叠三枚墨印后接重击引爆。天河倒悬能同时引爆多名敌人身上的印记。')
 }else if(helpChapter===3){
  detail=list([['接续轻击',K('KeyJ'),'RB'],['蓄力 / 破势',K('KeyK'),'方向左'],['极限闪避',K('ShiftLeft'),'B'],['换式 / 合流',K('KeyE'),'方向下']])+
    kataGuide().replaceAll('<br>','</p><p>')+paragraph('练习','在主菜单的习武场挑战进阶课。自由对练会恢复生命和能量。')
 }else{
  detail=list([['锁定 / 释放鼠标',K('KeyV'),'—'],['留影',K('KeyO'),'暂停菜单'],['暂停游戏','Esc / P','菜单键'],
   ['全屏 / 静音','F / M','设置'],['前进一句','空格 / →','A'],['跳过过场','Esc / S','B']])+
   paragraph('操作提示','探索、战斗或飞行时，按住 '+key('F1')+' 或手柄左摇杆（LS）查看。')+
   paragraph('留影','手记「寻踪」可标记岛屿。见「入镜」后保存，按 '+deviceKey('H','视图键')+' 隐藏界面。')+
   paragraph('观影与手记','过场中按 P 暂停，按左方向键回看。到藏卷阁可重放过场。手记用 Q / E 或肩键换分类，Page Up / Down 或扳机键翻页。收集手札可解锁来信。')+
   paragraph('舒适度','在游戏设置中更换难度，或进入操作与辅助调整按键、字幕、震动和冲击闪光。')
 }
 const turnButton=step=>'<button type="button" onclick="manualStep('+step+')" aria-label="'+(step<0?'上一页':'下一页')+'">'+
  (step<0?travelGlyph('left')+deviceKey('Q','LB')+'上一页':'下一页'+deviceKey('E','RB')+travelGlyph('right'))+'</button>';
 $('sheet').innerHTML='<div id="manual"><div class="travelArt chapterArt" style="--anchor:'+['48%','50%','63%','65%','52%'][helpChapter]+'">'+printImage(art[helpChapter])+
  travelBorder()+'<div class="travelCaption">操作指引</div><div class="chapterHeading"><div class="chapterNumber">第'+['一','二','三','四','五'][helpChapter]+'卷'+travelRule()+'</div><h2>'+labels[helpChapter]+'</h2></div></div>'+
  '<article><nav class="manualNav" aria-label="指引章节">'+manualTitles.map((v,i)=>'<button class="'+(helpChapter===i?'chosen':'')+'" aria-pressed="'+(helpChapter===i)+'" onclick="manualOpen('+i+')">'+v+'</button>').join('')+
  '</nav><div class="manualText">'+detail+'</div><footer>'+turnButton(-1)+turnButton(1)+'<button class="manualReturn" onclick="backPage()">'+deviceKey('Esc','B')+'返回</button></footer></article></div>'
}

// Keep controller focus on the stat the player just raised. An unaffordable
// choice gives the exact shortfall, without consuming embers.
function shelterRaise(kind){
 if(mode!=='camp'||!quest||!['level','power'].includes(kind))return;
 if(quest.souls<price()){
  sfx('block');$('campCost').textContent='还差 '+(price()-quest.souls)+' 残烬';return
 }
 levelUp(kind);
 select(opts.findIndex(b=>b.dataset.raise===kind),false);
 const value=$('camp-'+kind);
 if(value)value.classList.add('raised')
}
function sanctuary(){
 const q=quest,cost=price(),can=q.souls>=cost;
 const value=(kind,title,text)=>'<div><small>'+title+'</small><b id="camp-'+kind+'">'+text+'</b></div>';
 const raise=(kind,icon,title,amount)=>'<button data-raise="'+kind+'" class="raise'+(can?' can':'')+'" aria-disabled="'+!can+'" onclick="shelterRaise(\''+kind+'\')">'+
  travelGlyph(icon)+'<b>'+title+'</b><i>+'+amount+'</i><small>'+q[kind]+' 阶</small><em>'+travelGlyph('gem')+cost+'</em></button>';
 const route=(icon,title,handler,detail='')=>'<button class="campRoute" onclick="audioStart();'+handler+'">'+travelGlyph(icon)+'<b>'+title+'</b>'+detail+travelGlyph('right')+'</button>';
 const count=q.taken.includes(37)?3:2;
 const stones=Array.from({length:count},(_,i)=>{
  const stone=jadeList[q.jades[i]];
  return '<span class="'+(stone?'set':'free')+'">'+(stone?stamp(stone[3]):travelGlyph('gem'))+(stone?.[0]||'空位')+'</span>'
 }).join('');
 const bonusActions=(held(13)?route('bell','重听王钟','storyChoice()'):'')+
  (held(47)?route('contract','重写收据','leaveReceipt()'):q.endings.length?route('deep','索海别卷','claimDive()'):'');
 $('sheet').innerHTML='<div id="shelter"><div class="travelArt campView">'+printImage(stationPrint[zone])+
  travelBorder()+'<div class="travelCaption">余火休整</div><div class="campLocation"><h2>'+lands[zone][4]+'</h2><div class="campRestored">'+travelGlyph('camp')+'生命与余烬已恢复</div></div>'+
  '<div class="campStats">'+value('level','生命上限',P.maxhp)+value('power','攻击强化','+'+Number((q.power*10.5).toFixed(1))+'%')+value('clock','旅途用时',timeText(clock).replace('∶',':'))+'</div></div>'+
  '<div class="campPane"><button class="campLeave" onclick="audioStart();resumeTour()">'+travelRule()+'离开余火'+travelRule()+'</button>'+
  '<div class="campFunds"><strong>强化</strong>'+travelRule()+'<div>'+travelGlyph('gem')+'持有残烬<b>'+q.souls.toLocaleString('en-US')+'</b></div></div>'+
  '<div class="campRaises">'+raise('level','heart','生命上限','14')+raise('power','power','攻击','10.5%')+'</div>'+
  '<div id="campCost" role="status">'+(can?'':'还差 '+(cost-q.souls)+' 残烬才能强化。')+'</div>'+
  '<div class="campRoutes">'+route('map','展开舆图','survey()')+route('guide','旅人手记','openBook()')+
  route('seal','鲸骨刻印',"page('engrave')",'<div class="campJewels">'+stones+'</div>')+bonusActions+'</div>'+
  '<div class="campTrial">'+travelGlyph(q.taken.length<2?'lock':'tide')+'<div>'+tideOffer()+'</div></div></div></div>'
}
