// Stroke icons share the same 40-unit circle on maps, scrolls, chapter pages and the status HUD.
const etchings={
 camp:'M8 31H32M4 35H36M20 29Q6 26 13 14Q16 21 18 19Q16 11 23 3Q21 13 27 16Q35 24 20 29ZM20 17Q14 24 20 27Q25 25 20 17Z',
 bell:'M7 28H33L30 24L28 13Q27 8 20 8Q13 8 12 13L10 24ZM16 8L20 3L24 8M10 23H30M12 15H28M16 29Q20 39 24 29',
 page:'M10 9H30V31H10ZM6 6H34V10H6ZM6 30H34V34H6ZM24 14V26M20 14V23M16 14V19',
 medal:'M20 3L35 18L20 33L5 18ZM20 10L22 16L28 18L22 20L20 26L18 20L12 18L18 16ZM12 26L10 37L20 32L30 37L28 26',
 lock:'M10 15H30V32H10ZM13 15V11A7 7 0 1 1 27 11V15M20 20V27',
 dawn:'M3 26H37M8 30H28M17 34H22M10 26A10 10 0 0 1 30 26M20 4V13M5 11L11 17M35 11L29 17',
 vigil:'M19 4A16 16 0 1 0 36 24A15 15 0 0 1 19 4ZM29 6L30 12L36 13L30 14L29 21L28 14L22 13L28 12Z',
 chorus:'M4 28Q20 34 36 28M9 24V15L20 6L31 15V24M4 15L20 4L36 15M16 25V17H24V25M6 34Q20 38 34 34',
 map:'M4 9L15 6L25 10L36 6V30L25 34L15 30L4 34ZM15 6V30M25 10V34M17 19L20 14L23 19L20 24Z',
 blade:'M7 33L17 23L28 7L35 4L32 12L17 25L10 34ZM9 17L23 31M15 17L23 25',
 waves:'M2 25Q8 21 13 25T24 25T37 25M4 30Q9 26 14 30T25 30T36 30M11 20Q23 16 21 6Q34 8 30 20M8 17L13 14',
 ink:'M8 29L27 6L31 10L13 32L5 34ZM13 23L19 28M22 13L26 17M21 32H36M29 26L32 20L35 26Q32 32 29 26Z',
 star:'M20 3L23 16L36 20L23 23L20 37L17 23L4 20L17 16ZM9 9L16 13M31 9L24 13M9 31L16 26M31 31L24 26',
 bird:'M19 21L8 17L3 6L13 9L20 15L26 8L36 5L31 17L21 21L25 34L20 29L15 34ZM10 11L16 16M30 11L24 16',
 camera:'M4 12H12L15 8H25L28 12H36V32H4ZM27 22A7 7 0 1 1 13 22A7 7 0 1 1 27 22M29 16H32',
 eye:'M2 20Q20 -2 38 20Q20 42 2 20ZM27 20A7 7 0 1 0 13 20A7 7 0 1 0 27 20M20 16V24',
 play:'M14 9L30 20L14 31ZM37 20A17 17 0 1 1 3 20A17 17 0 1 1 37 20'
};
function stamp(name){
 return '<svg aria-hidden="true" viewBox="0 0 40 40" class="stamp"><path d="'+(etchings[name]||etchings.star)+'" fill="none" stroke="currentColor" stroke-width="1.57" stroke-linecap="round" stroke-linejoin="round"/></svg>'
}
const distinctions=[
 ['reader','灯下开卷','拾起第一份手札','page'],['first','借力','第一次完美弹反','blade'],
 ['parrier','钟有余音','一段旅程内弹反三十次','star'],['judge','锋刃无声','第一次架势处决','blade'],
 ['torrent','万剑归潮','第一次让剑阵落下','waves'],['drift','一苇渡江','极限闪避后以回锋命中','waves'],
 ['twins','双印','让东西两岸的王印重逢','dawn'],['ticket','末班船','在南海凑齐两半通行符','chorus'],
 ['eye','深海也在看你','在旅程里战胜溟海之眼','eye'],['triad','合奏','调齐三座分钟','bell'],
 ['sister','红绳仍在','在鲸背长街见到小满','bird'],['post','信使','完成三个居民委托','ink'],
 ['explorer','墨海行脚','走遍沉钟与南海的三十二座岛','map'],['atlas','灯下万言','收齐沉钟与南海的三十二份手札','page'],
 ['warden','长桥无人','平定沉钟与南海的二十一处据点和五支巡队','blade'],['legacy','拾遗','集齐沉钟与南海的六件遗物','medal'],
 ['dawn','第一趟早船','让明天到来','dawn'],['vigil','守夜人','选择留下','vigil'],
 ['chorus','万家灯火','交还一座城的时间','chorus'],['rebirth','梨花又一年','踏入新周目','ink'],
 ['triple','三王之上','通过三王试炼','medal'],['hunter','山海俱伏','同一难度下征服猎场前七位首领','eye'],
 ['wanderer','九潮尽头','走完一轮归潮远征','waves'],['flawless','一叶不沾','无伤完成一场单独的猎场战斗','star'],
 ['glass','玻璃心','点亮索海的三盏镜灯','star'],['evidence','窗子那边','取得绡与拓的两份证词','page'],
 ['pearl','第三道扣','取得白瓷滩的珠母扣，集齐七件遗物','chorus'],['binder','拾字成书','收齐四十八份手札','ink'],
 ['depth','盘桓三海','走遍全部四十八座岛','map'],['undertaker','长夜已尽','平定所有据点和巡队','medal'],
 ['rollcall','课前点名','为三十二个人写下收据','dawn'],['clearpage','往旁边挪挪','让后来的学生写上名字','vigil'],
 ['deepHunt','见证者','同一难度下征服猎场全部十位首领','eye'],
 ['seaguide','有风自海上来','在远征中收齐十份航志','waves'],['horizon','天海相接','踏过九十九潮','dawn'],
 ['eclipseFirst','照见另一面','首次战胜异相首领','eye'],['eclipseAll','十日凌空','同一难度下战胜全部十位异相','medal'],
 ['fieldLens','眼中有灵','首次捕捉寻踪目标','camera'],['fieldAll','海上万物','拍到百景寻踪的八种生灵','bird'],
 ['rook','展翅','首次完成合格投递','bird'],['plume','不负所托','九条常设赛道全部获金羽','dawn'],
 ['master','印落潮生','完成全部进阶课','blade'],
 ['photo','留影','保存一幅实机留影','camera'],['tutor','初试锋芒','完成全部六门基础课','blade']
];

const stillUrls=new Map();
function printUrl(id){
 const source=prints[id]||prints.sun;
 if(splitAssets)return source;
 if(!stillUrls.has(id)){
  const raw=Uint8Array.fromBase64?Uint8Array.fromBase64(source):Uint8Array.from(atob(source),x=>x.charCodeAt(0));
  stillUrls.set(id,URL.createObjectURL(new Blob([raw],{type:'image/webp'})))
 }
 return stillUrls.get(id)
}
const printImage=(id,alt='')=>'<img draggable="false" alt="'+alt+'" src="'+printUrl(id)+'">';
const shelfNames={log:'行程',scrolls:'手札',history:'旧史',mail:'鱼书',people:'后日谈',field:'异闻',voyages:'航志',fauna:'寻踪',screen:'映卷',album:'雅乐',medals:'功业',info:'制作'};
const shelfTitles={log:'旅人手记',scrolls:'散落的手札',history:'墨海旧史',mail:'鲸背来信',people:'灯下余生',field:'山海异闻',voyages:'归潮航志',fauna:'百景寻踪',screen:'重放过场',album:'听潮室',medals:'旅途功业',info:'制作与鸣谢'};
const stationPrint=['sun','yard','cedar','bloom','frostCourt','abyss','forest','bloom','stage','forest','bridge','debt','gate','throne','cedar','forest','port','cedar','arrival','bells','crab','beast9','clock','temple','beast8','bloom','pool','ink','beast5','pool','paper','whaleStreet','descent','school','glass','corals','scales','shells','stacks','glass','theatre','shells','dam','carried','glass','stacks','office','affidavit'];
const trackList=[
 ['estuary','余　潮','落日岬 · 系在岸边的一条船','sun'],
 ['harbor','千帆市','系舟市 · 炊烟穿过灯笼','market'],
 ['pursuit','逐　猎','雾阶 · 踏着雪声追逐','beast0'],
 ['tempest','群鸟回旋','天书台 · 掠过鼓面的飞羽','paper'],
 ['coronation','蚀日加冕','王座 · 欠下的年岁','throne'],
 ['letters','迟寄','信局 · 一枚收不到的回执','whaleStreet'],
 ['subsea','窗外的海','索海 · 水下的学堂','descent'],
 ['undertow','落印','无名档案馆 · 六枚朱印','affidavit'],
 ['cloudpost','衔风九渡','飞鸦急递 · 信使穿云','crossing'],
 ['quietcourt','松影入砚','习武场 · 一息之间','cedar'],
 ['sunward','灯火入海','终章 · 万家相和','arrival']
];
// The open spread and the catalogue share the same ordering. Skipping a locked
// page never changes what the player's save file has actually unlocked.
const journalPaths={
 log:'M4 5 9 3l6 2 5-2v16l-5 2-6-2-5 2zM9 3v16m6-14v16',
 scrolls:'M5 5a2 2 0 0 1 2-2h12v18H7a2 2 0 0 1-2-2Zm0 14a2 2 0 0 1 2-2h12M9 7h6M9 11h4',
 history:'M4 17h16c-2-2-2-5-2-8a6 6 0 0 0-12 0c0 3 0 6-2 8ZM12 3V1m-2 19q2 3 4 0M8 13h8',
 mail:'M3 5h18v14H3zM3 6l9 7 9-7M3 18l6-7m6 0 6 7',
 people:'M15.5 7a3.5 3.5 0 1 1-7 0 3.5 3.5 0 1 1 7 0ZM5 20c0-8 14-8 14 0M3 6v6H1M21 6v6h2',
 field:'M2 12q10-15 20 0-10 15-20 0ZM15.5 12a3.5 3.5 0 1 1-7 0 3.5 3.5 0 1 1 7 0Z',
 voyages:'M3 16h18l-3 4H7zM11 3 4 13h7zM14 6l5 7h-5zM3 21q3-2 6 0t6 0 6 0',
 fauna:'M3 7h5l1.5-3h5L16 7h5v13H3zM16 13a4 4 0 1 1-8 0 4 4 0 1 1 8 0Z',
 screen:'M3 4h18v16H3zM3 8h18M7 4l3 4m3-4 3 4m-6 3v6l5-3z',
 album:'M9 17V5l11-2v12M9 9l11-2M9 17a3 2.5 0 1 1-6 0 3 2.5 0 1 1 6 0Zm11-2a3 2.5 0 1 1-6 0 3 2.5 0 1 1 6 0Z',
 medals:'M18 9A6 6 0 1 1 6 9a6 6 0 1 1 12 0ZM8 14l-2 7 6-3 6 3-2-7M12 6v6M9 9h6',
 library:'M3 5q5-2 9 1 4-3 9-1v14q-5-2-9 1-4-3-9-1zM12 6v14',
 info:'M3 21 15 9M6 18 8 9 19 3l2 2-3 8-3 1 1 1-2 2-8 1z',
 next:'M9 5l7 7-7 7',prev:'M15 5l-7 7 7 7',check:'M4 12l5 5L20 6',
 pin:'M6 6a7 7 0 0 1 13 4c0 4-7 11-7 11S5 14 5 10q0-2 1-4ZM14.5 10a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0Z',
 lock:'M5 10h14v11H5zM8 10V7a4 4 0 0 1 8 0v3m-4 5v2',
 play:'M8 5v14l11-7z',wave:'M3 10v4m4-8v12m5-15v18m5-14v10m4-7v4',
 clock:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 7v5l3 2',
 type:'M2 19 7 5h1l5 14m-9-5h7M15 19l3-9 4 9m-6-3h5'
};
function journalIcon(type){
 return '<svg class="folioIcon" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="'+journalPaths[type]+'"/></svg>'
}
// A tide cut into the cloth binding and the foot of the landscape plate.
const folioWave='<svg class="folioWave" aria-hidden="true" viewBox="0 0 208 126" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round">'+
 '<path d="M-6 111Q44 111 80 82C106 60 102 30 133 16Q148 9 162 14Q150 14 147 24Q160 14 177 28Q161 27 161 36Q168 35 172 44C158 36 142 50 155 65Q171 82 214 71M124 25Q106 67 147 79T214 88M131 20Q117 64 149 74T216 82M138 21Q129 44 139 58M147 32Q135 45 148 61M98 81C107 68 111 49 111 49Q112 74 137 82M67 115Q99 108 117 91L127 95M86 118Q105 113 116 103"/>'+
 '<path d="M-6 118Q62 116 101 83M-8 126Q54 124 86 105M107 127Q135 106 169 110T218 95M130 126Q140 116 174 116T211 108M187 124 214 115M183 51Q196 43 207 47M181 61Q201 53 215 57"/>'+
 '<path d="M23 96Q60 95 72 71C83 52 76 37 94 35Q88 27 77 32Q73 26 66 27Q77 37 63 40Q42 39 32 55Q50 47 51 60Q47 79 8 79M-3 91Q54 88 61 62M42 88Q71 80 69 52M32 103Q82 96 92 56M13 72Q41 67 42 60"/>'+
 '<path d="M101 22q5-9 11-10M83 15q8 1 13 8M121 5q7-2 11-1M48 26q4 5 3 9M12 57q14-6 16-16"/>'+
 '<g fill="currentColor"><circle cx="114" cy="4" r="1.7"/><circle cx="94" cy="30" r="2"/><circle cx="190" cy="36" r="2"/><circle cx="54" cy="19" r="1.5"/><circle cx="43" cy="27" r="1"/></g></svg>';
const folioSeal='<i class="folioSeal" aria-hidden="true">墨海</i>';
const folioNumber=n=>String(n).padStart(2,'0');
const pagesPerShelf=tab=>tab==='scrolls'?8:6;
let reading=null;
function bookQuest(){return quest||cachedKing}
function categories(){
 return Object.keys(shelfNames).filter(k=>(k!=='fauna'||typeof faunaIndex==='function')&&(k!=='log'||quest)&&(!['history','mail','people','field','voyages'].includes(k)||books[k]?.length))
}
function focusBook(selector){
 const id=opts.findIndex(b=>b.matches(selector));
 if(id>=0)select(id,false)
}
function folioPointer(e){
 const b=e.target.closest('button');
 if(!b||b.disabled||opts[selected]===b)return;
 const i=opts.indexOf(b);
 if(i>=0)select(i,false)
}
function openGallery(){openBook('screen')}
function openBook(tab='log',paper=-1){
 if(rain||closing>0&&mode==='play'||filmActive()||!['menu','pause','play','camp','voyage','sail','offering','expResults'].includes(mode))return;
 if(!categories().includes(tab))tab='screen';
 reading={from:mode,page:0,tab,index:paper,fromScroll:paper>=0,size:Math.floor(setting('readSize',1,0,2))};
 keys={};queue=null;stick=[0,0];stopVoice();mode='library';
 sfx('paper');uiMode();
 if(paper<0)focusBook(tab==='screen'?'[data-reel="arrival"]':'#library aside .chosen')
}
function readPaper(n){openBook('scrolls',n)}
function closeBook(){
 if(!reading)return;
 if($('noticeList')&&mode==='library'){termsPage(false);return}
 if(reading.index!==-1&&!reading.fromScroll){
  const prior=reading.index;
  reading.page=Math.floor(prior/pagesPerShelf(reading.tab));reading.index=-1;
  uiMode();focusBook('[data-paper="'+prior+'"]');return
 }
 musicPreview='';mode=reading.from;reading=null;uiMode()
}
function changeShelf(name,step=0){
 const tabs=categories();
 if(step)name=tabs[(tabs.indexOf(reading.tab)+step+tabs.length)%tabs.length];
 if(name!=='album')musicPreview='';
 reading.tab=name;reading.page=0;reading.index=-1;reading.fromScroll=false;
 sfx('paper');uiMode();focusBook('#library aside .chosen')
}
function changeLeaf(n){
 const target=reading.page+n;if(target<0||target>=reading.max)return;
 reading.page=target;reading.index=-1;sfx('paper');uiMode();
 const first=opts.findIndex(b=>b.closest('#contents')&&!b.disabled);
 if(first>=0)select(first,false);
 else focusBook(target===0||n>0&&target+1<reading.max?'#folioNext':'#folioPrev')
}
function bookHotkey(code){
 if(mode!=='library')return false;
 if(code==='KeyN'||code==='Escape'){closeBook();return true}
 if(code==='KeyQ'||code==='KeyE'){changeShelf(null,code==='KeyE'?1:-1);return true}
 const paper=$('parchment');
 const page=paper||$('folioCredits');
 if(code==='PageUp'||code==='PageDown'){
  const d=code==='PageDown'?1:-1;
  if(page)page.scrollBy({top:d*page.clientHeight*.78});
  else changeLeaf(d);
  return true
 }
 if(paper&&['ArrowUp','ArrowDown','Home','End'].includes(code)){
  if(code==='Home'||code==='End')paper.scrollTop=code==='Home'?0:paper.scrollHeight;
  else paper.scrollBy({top:(code==='ArrowDown'?1:-1)*paper.clientHeight*.31});
  return true
 }
 if(paper&&['ArrowLeft','ArrowRight'].includes(code)){
  neighborPage(code==='ArrowLeft'?-1:1);return true
 }
 return false
}
function folioHeader(note='',count=null,total=0){
 const tab=reading.tab;
 const meter=total?'<div class="folioCounter"><span>'+folioNumber(count)+'</span> / '+folioNumber(total)+
  '<i><u style="width:'+100*count/total+'%"></u></i></div>':count?'<div class="folioCounter">'+count+'</div>':'';
 $('folioHead').innerHTML='<h2>'+shelfTitles[tab]+folioSeal+'</h2><small>'+note+'</small>'+meter
}
function bookPanel(){
 const tab=reading.tab;
 if(reading.index>=0){readLeaf();return}
 const sections=categories();
 $('sheet').innerHTML='<div id="library" data-shelf="'+tab+'" onpointermove="folioPointer(event)"><aside>'+folioWave+'<div class="shelfBrand">'+journalIcon('library')+'藏卷阁</div>'+
 sections.map(k=>'<button aria-pressed="'+(tab===k)+'" class="'+(tab===k?'chosen':'')+'" onclick="changeShelf(\''+k+'\')">'+journalIcon(k)+shelfNames[k]+'</button>').join('')+'</aside>'+
 '<section id="reading"><header id="folioHead"></header><div id="contents"></div><footer id="shelfFooter"></footer></section></div>';
 reading.max=1;
 if(tab==='log')showTasks();
 else if(tab==='fauna')faunaIndex();
 else if(tab==='screen')screenings();
 else if(tab==='album')showTracks();
 else if(tab==='medals')showMedals();
 else if(tab==='info')credits();
 else showIndex(bookQuest(),tab);
 const count=reading.max;
 $('shelfFooter').innerHTML='<span class="shelfHint"><i class="padOnly">'+key('LB')+key('RB')+'</i><i class="keysOnly">'+key('Q')+key('E')+'</i>分类</span>'+
  (count>1?'<div class="shelfPaging"><button id="folioPrev" aria-label="上页" '+(reading.page?'':'disabled')+' onclick="changeLeaf(-1)">'+journalIcon('prev')+'</button><small><b>'+folioNumber(reading.page+1)+'</b> / '+folioNumber(count)+'</small>'+
  '<button id="folioNext" aria-label="下页" '+(reading.page+1<count?'':'disabled')+' onclick="changeLeaf(1)">'+journalIcon('next')+'</button></div>':'')+
  (tab==='info'?'<button id="termsView" onclick="termsPage()">素材许可</button>':'')+
  '<button class="folioExit" onclick="closeBook()">'+folioEscape+'返回</button>'
}
// Each saved volume owns its archive. Earlier choices unlock reading, never
// quest bonuses, encounters, appearance unlocks or a shortcut to an ending.
function bindLeaves(q){
 const result={};
 for(const tab of ['field','mail','people']){
  result[tab]=books[tab].reduce((mask,entry,i)=>paperOpen(tab,i,q)?mask|(1<<i):mask,0)
 }
 return result
}
function paperOpen(tab,i,q=bookQuest()){
 if(q?.boundLeaves?.[tab]&(1<<i))return true;
 if(tab==='history')return true;
 if(tab==='voyages')return chartedShoal(i);
 if(tab==='field'){
  if(i>=10&&i<13)return q?.cleared.includes([36,43,47][i-10])||[0,1].some(k=>Number(readValue('ashmoon.hunts.'+k+'.'+(i-3))));
  if(i>=13)return q?.cleared.some(n=>seats[n]?.includes(['leaflet','eel','shell'][i-13]));
  const killed=[4,8,13,-1,20,27,30,17,24,21][i];
  if(killed===-1)return q?.tide||[0,1].some(k=>Number(readValue('ashmoon.hunts.'+k+'.3')));
  if(i<7)return q?.cleared.includes(killed)||[0,1].some(k=>Number(readValue('ashmoon.hunts.'+k+'.'+i)));
  return q?.cleared.some(n=>seats[n]?.includes(['medusa','manta','ticker'][i-7]))
 }
 if(!q)return false;
 if(tab==='mail')return q.writ||q.papers.length>=(i+1)*2;
 if(tab==='people'&&i>=9)return q.testaments?.includes(['rollcall','clearpage'][i-9]);
 if(tab==='people')return i<6?q.vows[Math.floor(i/2)]===2+i%2:q.endings.includes(['dawn','vigil','chorus'][i-6]);
 return q.papers.includes(i)
}
const folioEscape='<kbd class="keysOnly">Esc</kbd><kbd class="padOnly">B</kbd>';
function paperArt(tab,i){
 if(tab==='scrolls')return stationPrint[i];
 if(tab==='voyages')return ['bridge','bells','port','pool','market','stage','gate','glass','sun','theatre'][i];
 if(tab==='field')return 'beast'+i;
 if(tab==='mail')return ['arrival','port','temple','sun','crossing','whaleStreet'][i%6];
 if(tab==='people')return ['arrival','port','market','whaleStreet','clock','temple','dawn','vigil','chorus','rollcall','clearpage'][i];
 return ['gate','yard','abyss','port','frostCourt','price','bells','home','throne','ink','arrival','sun'][i%12]
}
const bookLead={
 scrolls:'寻找岛上的蓝色手札',field:'王国与猎场的讨伐见闻',history:'墨海信局校订本',
 voyages:'通过远征航路，收录海上故事',mail:'在海上写下，寄给岸边的你',people:'当初的选择，后来的回音'
};
// Closed entries show a view of the coast, without revealing a character,
// a story still, or the outcome of a choice.
const shelfScenery=['sun','yard','bridge','cedar','forest','glass','corals','bloom'];
function closedPlate(tab,i){
 const start={scrolls:0,people:7,mail:2,field:3,voyages:6}[tab]||0;
 return shelfScenery[(i+start)%shelfScenery.length]
}
function openingWords(first){
 if(first.length<=47)return first;
 const line=first.slice(0,47);
 const end=max(...['。','！','？'].map(c=>line.lastIndexOf(c)));
 if(end>=15)return line.slice(0,end+1);
 const pause=line.lastIndexOf('，');
 return (pause>=19?line.slice(0,pause):line)+'…'
}
function showIndex(q,tab){
 const data=books[tab],length=pagesPerShelf(tab),offset=reading.page*length;
 reading.max=Math.ceil(data.length/length);
 const total=data.filter((_,i)=>paperOpen(tab,i,q)).length,items=data.slice(offset,offset+length);
 const lead=items.findIndex((_,k)=>paperOpen(tab,offset+k,q));
 folioHeader(bookLead[tab],total,data.length);
 $('contents').innerHTML='<div class="folioIndex" style="--entries:'+max(4,items.length)+'">'+items.map(([title,by,first],k)=>{
  const i=offset+k,open=paperOpen(tab,i,q),n=folioNumber(i+1);
  const place=by.split(' · ')[0];
  let name=title,detail=place;
  if(!open){
   if(tab==='people'){
    name=i<6?letters[Math.floor(i/2)].title+' · '+(i%2?'其二':'其一'):i<9?'王钟 · 结局 '+(i-5):'第八排 · '+(i===9?'其一':'其二');
    detail=i<6?(q?.vows?.[i>>1]>=2?'新周目选择另一封回信':'完成居民委托'):i<9?'完成对应的结局':'在索海写下收据'
   }
   if(tab==='voyages'){name=shoals[i][0];detail='远征 · 通过这条航路'}
   if(tab==='mail'){name=place;detail='收集 '+(i+1)*2+' 篇手札或找到新户册'}
  }
  const image=open?paperArt(tab,i):closedPlate(tab,i);
  const preview=open?openingWords(first):tab==='scrolls'?'前往'+place+'，寻找这份手札。':tab==='field'?fieldClue(i):detail;
  return '<button class="folioEntry '+(open?'available':'undiscovered')+(k===max(0,lead)?' featured':'')+'" data-paper="'+i+'" aria-disabled="'+!open+'" onclick="openLeaf('+i+')">'+
   '<span class="entryLine"><i>'+n+'</i><span><b>'+name+'</b><small>'+detail+'</small></span>'+journalIcon(open?'next':'lock')+'</span>'+
   '<span class="entryArt" aria-hidden="true">'+printImage(image)+'<span class="entryShade"></span><span class="entryCode">'+journalIcon(open?tab:'lock')+(open?'卷 '+n:'未收录')+'</span>'+
   '<span class="entryExcerpt"><b>'+name+'</b><small>'+preview+'</small></span></span></button>'
 }).join('')+'</div>'
}
function fieldClue(i){
 if(i===3)return '在余火或雾海猎场击败朔。';
 if(i<7||i>=10&&i<13)return '在旅程或雾海猎场击败这位首领。';
 return '在旅程中平定有这种敌人的据点。'
}
function openLeaf(i){
 if(!paperOpen(reading.tab,i)){sfx('block');return}
 reading.index=i;sfx('paper');uiMode()
}
function nextPaper(direction){
 const {tab,index}=reading;
 for(let i=index+direction;i>=0&&i<books[tab].length;i+=direction)if(paperOpen(tab,i))return i;
 return -1
}
function neighborPage(direction){
 const i=nextPaper(direction);
 if(i<0)return;
 openLeaf(i);
 focusBook('[data-turn="'+direction+'"]')
}
function leafProgress(){
 const page=$('parchment');
 if(!page||mode!=='library')return;
 const maxScroll=page.scrollHeight-page.clientHeight;
 const done=maxScroll-page.scrollTop<=1,ratio=done?1:clamp(page.scrollTop/maxScroll);
 page.classList.toggle('moreText',!done);
 page.classList.toggle('pastFirst',page.scrollTop>1);
 $('folioReadBar').style.transform='scaleX('+ratio+')';
 $('folioReadPct').textContent=(done?100:Math.floor(ratio*100))+'%'
}
const leafSizeLabel=()=>journalIcon('type')+'字号 · '+['小','中','大'][reading.size];
function leafResize(){
 const page=$('parchment'),ratio=page.scrollTop/max(1,page.scrollHeight-page.clientHeight);
 reading.size=(reading.size+1)%3;
 writeValue('ashmoon.readSize',reading.size);page.dataset.size=reading.size;
 page.scrollTo({top:ratio*(page.scrollHeight-page.clientHeight),behavior:'instant'});
 $('folioZoom').innerHTML=leafSizeLabel();leafProgress();sfx('nav')
}
addEventListener('resize',leafProgress);
function readLeaf(){
 const {tab,index:i}=reading,[title,by,...text]=books[tab][i];
 const more=d=>nextPaper(d)>=0?'<button data-turn="'+d+'" onclick="neighborPage('+d+')">'+(d===1?'下篇'+journalIcon('next'):journalIcon('prev')+'上篇')+'</button>':'';
 $('sheet').innerHTML='<div id="spread" onpointermove="folioPointer(event)"><div class="frontispiece">'+printImage(paperArt(tab,i))+
 '<div class="folioSeries">'+shelfTitles[tab]+'</div>'+folioWave+'<div class="frontNumber">卷 <b>'+folioNumber(i+1)+'</b><small> / '+folioNumber(books[tab].length)+'</small></div></div>'+
 '<section id="leafPage"><div id="parchment" tabindex="-1" data-size="'+reading.size+'" onscroll="leafProgress()"><header><h2>'+title+folioSeal+'</h2><small>'+by+'</small></header>'+
 text.map(t=>'<p>'+t+'</p>').join('')+
 '<div class="colophon">'+journalIcon('mail')+'墨海信局</div></div><div class="folioRule"><i id="folioReadBar"></i></div>'+
 '<footer><button class="folioExit" onclick="closeBook()">'+folioEscape+(reading.fromScroll?'回到岛上':'收卷')+'</button>'+
 '<button id="folioZoom" onclick="leafResize()">'+leafSizeLabel()+'</button><small id="folioReadPct"></small>'+more(-1)+more(1)+'</footer></section></div>';
 leafProgress();document.fonts.ready.then(leafProgress)
}
function showTasks(){
 const q=quest;
 const tasks=[
  [seals()===2?'最后一级台阶':'东西两印',held(13)?'重听王钟，可在余火选择其他结局。':seals()===2?'向北登王座，向晦交还钥匙。':'击败凛与弦，打开北门。　'+seals()+' / 2',held(13)?-1:held(4)?held(8)?13:8:4,'dawn'],
  ['末班船',q.writ?'已取得新户册。':held(30)?'到鲸背长街寻找沈小满。':southKeys()===2?'两半通行符已经齐备，登上天书台。':'击败铎与缄，取得通行符。　'+southKeys()+' / 2',q.writ?-1:!held(20)?20:!held(27)?27:!held(30)?30:31,'bird'],
  ['三地分钟',allBells()?'分钟已经和鸣。':'依照旋律调钟，或开启谱面。　'+q.chimes.length+' / 3',[19,22,26].find(i=>!q.chimes.includes(i))??-1,'bell'],
  ['潮底之眼',q.tide?'还潮生效，余烬多恢复 16 点生命。':q.taken.length>=2?'在任何余火挑战溟海之眼。':'集齐两件遗物后回到余火。',q.tide?-1:q.taken.length>=2?q.at:!q.taken.includes(5)?5:9,'eye'],
  ['谁在第八排',archiveTask(),nextDive(),'page'],
  ...letters.map((a,i)=>[a.title,completeLetter(i)?[a.a,a.b][q.vows[i]-2]+'。'+a.reward+'。':!q.vows[i]?'前往'+lands[a.isle][4]+'拜访'+a.giver+'。':a.get.every(n=>q.taken.includes(n))?'回去告诉'+a.giver+'你的发现。':a.tip,completeLetter(i)?-1:q.vows[i]?a.get.find(n=>!q.taken.includes(n))??a.isle:a.isle,'ink'])
 ];
 const offset=reading.page*4;reading.max=Math.ceil(tasks.length/4);
 const art=['gate','arrival','clock','abyss','school','port','market','temple'];
 folioHeader(zone>=32?archiveTally():'王印 '+seals()+' / 2　·　'+southKeyLabel(),journalIcon('clock')+timeText(clock));
 $('contents').innerHTML='<div id="errands">'+tasks.slice(offset,offset+4).map(([name,tip,i],j)=>{
  const here=i===zone,done=i===-1,locked=offset+j===4&&!q.endings.length,tracking=q.pin===i&&!done;
  const action=locked?'待解锁':done?'已达成':tracking?'取消追踪':here?'当前岛屿':'追踪';
  const state=locked?'lock':done?'check':'pin';
  return '<button data-task="'+j+'" class="'+(tracking?'onRoute':'')+'" aria-disabled="'+(done||here)+'" onclick="pinTask('+i+','+j+')">'+
   '<span class="errandArt">'+printImage(art[offset+j])+'</span><span class="errandCopy"><b>'+name+'</b><small>'+tip+'</small></span>'+
   '<em>'+journalIcon(state)+action+'</em></button>'
 }).join('')+'</div>'
}
function pinTask(i,row){
 if(!quest||i<0||i===zone)return;
 if(!routeBetween(zone,i).length){reportIO('道路封锁，请先完成对应的守关任务。');return}
 quest.pin=i===quest.pin?-1:i;remember();showTasks();menuOptions();
 focusBook('[data-task="'+row+'"]');
 reportIO(quest.pin===-1?'已取消追踪':'已标记　·　'+lands[i][4])
}
// The last scenes are staged away from the clock or the desk where the choice is made.
const reelClues={
 dawn:'王钟结局 · 其一',vigil:'王钟结局 · 其二',chorus:'王钟结局 · 其三',abyss:'余火挑战',
 rollcall:'档案馆收据 · 其一',clearpage:'档案馆收据 · 其二'
};
function screenings(){
 const ids=Object.keys(reels),length=5,offset=reading.page*length;
 const available=id=>id==='arrival'||recordings.has(id);
 reading.max=Math.ceil(ids.length/length);
 folioHeader('沉钟城 · 鲸背长街 · 索海',ids.filter(available).length,ids.length);
 const batch=ids.slice(offset,offset+length);
 $('contents').innerHTML='<div class="cinemaGrid" data-count="'+batch.length+'">'+batch.map((id,j)=>{
  const open=available(id),data=reels[id],place=lands[data[0]][4],name=open?data[1].replaceAll('　',''):reelClues[id]||place;
  const len=data[3].reduce((t,k)=>t+max(2.22,dialogues.get(k)[4]-.22),0);
  const label=open?timeText(len):'未解锁',image=open?id:shelfScenery[(offset+j)%shelfScenery.length];
  return '<button data-reel="'+id+'" class="filmTile '+(open?'available':'undiscovered')+'" aria-disabled="'+!open+'" onclick="projectReel(\''+id+'\')">'+
   '<span class="reelStill">'+printImage(image)+'</span><span class="reelShade"></span><span class="reelNumber">'+folioNumber(offset+j+1)+'</span>'+
   '<span class="reelMark">'+journalIcon(open?'play':'lock')+'</span><span class="reelTitle"><b>'+name+'</b><small>'+(open&&j===0&&batch.length===5?place+'　':'')+label+'</small></span></button>'
 }).join('')+'</div>'
}
function projectReel(id){
 if(id!=='arrival'&&!recordings.has(id)){sfx('block');return}
 audioStart();startReel(id,()=>focusBook('[data-reel="'+id+'"]'),null,true)
}
// Motifs reserved for these achievements, distinct from the small HUD marks.
const honorMarks={
 judge:'M5 30 29 6h5v5L10 35M18 29l-7-7M5 9h10M10 4v10M25 31h9m-4.5-4.5v9',
 drift:'M5 32 28 9M12 25C9 13 20 6 35 5L31 17l-8 1 5 3c-5 6-9 7-16 4ZM7 35q5-4 12-1t13-1',
 twins:'M25 20a11 11 0 1 1-22 0 11 11 0 1 1 22 0ZM37 20a11 11 0 1 1-22 0 11 11 0 1 1 22 0ZM9 16v8m22-8v8',
 ticket:'M4 8h32v8a4 4 0 1 0 0 8v8H4v-8a4 4 0 1 0 0-8ZM26 9v5m0 4v4m0 4v5M12 23h10l-3 3h-5ZM16 20v-6l4 6z',
 sister:'M6 29Q20 31 19 16T8 9C2 18 27 30 34 18 36 5 20 7 20 16q0 11 9 15M5 26l3 6m19 1 5-5',
 post:'M4 10h32v21H4zM4 10l16 12 16-12M6 29l10-10m18 10L24 19',
 warden:'M5 34V9h8v7h14V9h8v25h-8v-6a7 7 0 1 0-14 0v6zM9 9V3h8l-3 2 3 2H9M31 9V3h6',
 rebirth:'M20 17q-8-7-1-12t7 9q12-2 10 6t-12 3q6 10-2 12t-6-10Q5 31 4 22t11-5q-7-8 1-10M18 20h4M20 18v4',
 hunter:'M4 17A16 16 0 0 1 17 4M23 4a16 16 0 0 1 13 13m0 6a16 16 0 0 1-13 13m-6 0A16 16 0 0 1 4 23M20 9v22M9 20h22M15 20l5-5 5 5-5 5z',
 glass:'M4 14 12 6h16l8 8-16 21zM4 14h32M20 6l-7 8 7 21 7-21z',
 evidence:'M5 5h30v30H5zM20 5v30M5 18h30M12 12h3M25 12h3M12 27h3M25 27h3',
 pearl:'M29 20a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM5 19a15 15 0 1 0 30 0M20 16q-3 0-4 4M8 4v8m-4-4h8m19-2v6m-3-3h6',
 binder:'M4 8q9-4 16 2 7-6 16-2v24q-9-4-16 2-7-6-16-2ZM20 10v24M9 15h5m-5 5h6m10-5h6m-6 5h4',
 rollcall:'M8 12h2m-2 8h2m-2 8h2m6-16h10m-10 8h7m-7 8h3m4 0 4 4 8-11M32 15V5H4v30h14',
 clearpage:'M7 7h26v26H7ZM13 14h10m-10 6h6m6-1v11m-5-5h10',
 seaguide:'M20 4v5m0 22v5M4 20h5m22 0h5M13 27l3-11 11-3-3 11zM34 20a14 14 0 1 1-28 0 14 14 0 1 1 28 0Z',
 horizon:'M3 24h34M8 29h24M15 34h10M8 24a12 12 0 0 1 24 0M20 4v4M4 9l4 4m28-4-4 4',
 fieldLens:'M13 5H5v8m22-8h8v8M5 27v8h8m22-8v8h-8M27 20a7 7 0 1 1-14 0 7 7 0 1 1 14 0ZM20 16a4 4 0 0 0-4 4',
 plume:'M20 35V12M20 28Q6 21 14 10l6-6 6 6q8 11-6 18M13 15l7 5 7-5m-14 6 7 5 7-5',
 tutor:'M4 13 20 6l16 7-16 7zM10 17v10q10 7 20 0V17M35 14v11m-2 2h4'
};
function showMedals(){
 const i=reading.page*8;reading.max=Math.ceil(distinctions.length/8);
 folioHeader('所有旅程共享　·　本机记录',distinctions.filter(([id])=>honors.has(id)).length,distinctions.length);
 $('contents').innerHTML='<div class="folioMedals">'+distinctions.slice(i,i+8).map(([id,title,desc,icon])=>{
  const won=honors.has(id);
  const mark=honorMarks[id]?'<svg class="stamp" aria-hidden="true" viewBox="0 0 40 40"><path d="'+honorMarks[id]+'" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"/></svg>':stamp(icon);
  return '<div class="honorTile '+(won?'honorEarned':'')+'"><div class="honorSeal">'+mark+'<i aria-label="'+(won?'已达成':'未达成')+'">'+journalIcon(won?'check':'lock')+'</i></div>'+
   '<b>'+title+'</b><small>'+desc+'</small></div>'
 }).join('')+'</div>'
}
function showTracks(){
 const cur=trackList.find(t=>t[0]===(musicPreview||'quietcourt'))||trackList[0];
 folioHeader('墨海原声　·　'+trackList.length+' 曲');
 $('contents').innerHTML='<div class="musicRoom"><div class="sleeve">'+printImage(cur[3])+
  '<div><span class="trackSignal">'+journalIcon('wave')+(musicPreview?'正在试听':'手记配乐')+'</span><b>'+cur[1]+'</b><small>'+cur[2]+'</small></div></div><div class="songQueue">'+
  trackList.map(([id,title,caption],i)=>'<button data-song="'+i+'" aria-pressed="'+(cur[0]===id)+'" class="'+(cur[0]===id?'sing':'')+'" onclick="listenTrack('+i+')"><i>'+folioNumber(i+1)+'</i><b>'+title+'</b><small>'+caption.split(' · ')[0]+'</small>'+journalIcon(cur[0]===id?'wave':'play')+'</button>').join('')+'</div></div>'
}
function listenTrack(i){
 audioStart();musicPreview=musicPreview===trackList[i][0]?'':trackList[i][0];music();showTracks();menuOptions();
 focusBook('[data-song="'+i+'"]')
}
function credits(){
 const text=[
  ['烬月 · 墨海绘卷','本作角色与事件均属虚构。场景由 Blender 制作，光影、布料和角色关节在游玩时实时计算。'],
  ['声音','中文对白使用 Kokoro-82M v1.1 中文模型与 sherpa-onnx 离线合成，经分角色调音与空间混响处理。配乐和新版动作音效由程序合成。'+(oldFX?'私测包包含九段原有参考录音，可在设置中切换音效组。':'' )],
  ['动作与字体','跑步动捕　CMU Graphics Lab Motion Capture Database · 09_01','The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.','字体　Barlow、Noto Sans CJK SC、Noto Serif CJK SC、Zhi Mang Xing、Ma Shan Zheng，均以 SIL Open Font License 1.1 授权。','引擎许可与素材说明详见随包的第三方声明。']
 ];
 folioHeader('万家灯火　·　'+(desk?'Windows x64':'离线版')+' 私测版 0.9.0');
 $('contents').innerHTML='<div class="folioTeam"><div class="sleeve">'+printImage('sun')+
 '<div><b>谢谢你来过</b><small>献给每一位在岸上等船的人。</small></div></div><div id="folioCredits">'+text.map(([h,...p])=>'<h3>'+h+'</h3>'+p.map(t=>'<p>'+t+'</p>').join('')).join('')+'</div></div>'
}
// Notices are inserted as text nodes, including in the offline single-file game.
function termsPage(show=!$('noticeList')){
 if(mode!=='library'||reading?.tab!=='info')return;
 if(!show){
  credits();textIfChanged($('termsView'),'素材许可');menuOptions();focusBook('#termsView');return
 }
 folioHeader(isPad?'LT / RT　翻页':'Page Up / Page Down　翻页');
 $('contents').innerHTML='<div id="noticeList"><nav>'+assetNotices.map((pair,i)=>'<button onclick="termsSelect('+i+')" data-notice="'+i+'"></button>').join('')+'</nav><div id="folioCredits" lang="en"></div></div>';
 for(const button of $('noticeList').querySelectorAll('button'))button.textContent=assetNotices[Number(button.dataset.notice)][0];
 textIfChanged($('termsView'),'返回制作页');menuOptions();termsSelect(0);focusBook('[data-notice="0"]')
}
function termsSelect(i){
 if(!$('noticeList')||!assetNotices[i])return;
 const view=$('folioCredits');
 view.textContent=assetNotices[i][1];view.scrollTop=0;
 for(const b of $('noticeList').querySelectorAll('button'))b.setAttribute('aria-pressed',String(Number(b.dataset.notice)===i))
}
