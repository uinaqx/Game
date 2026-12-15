// Persistent story choices, correspondence, tuned bells and routes.
const endings={
 dawn:['第一趟早船','敲碎王钟。让黄昏结束，城里人也将承受四十三年的时间。'],
 vigil:['守夜人','接过王冠。以你的一段段记忆换取钟楼下的安宁。'],
 chorus:['万家灯火','将钟声传给每一户。海上与城里，各自偿还一部分时光。']
};
const bellSongs={
 19:['白骨湾','船底擦过浅滩',[0,2,1,0],'bell1'],
 22:['星轨台','群星迟了半拍',[1,0,2,1,2],'bell2'],
 26:['听雨廊','雨打卖糖人的担子',[2,2,0,1,0,2],'bell3']
};
const letters=[
 {isle:18,giver:'申伯',title:'船底的名字',get:[5],ask:cues('ferry',3),reply:cues('ferry',3,4),a:'替他保管那张船票',b:'请他亲自去道歉',last:['ferry7','ferry8'],tip:'带着鲸骨灯塔的潮汐盏去见申伯。',echo:'末班船的空位一直留给你。',reward:'余火休整后月华至少 70 点'},
 {isle:16,giver:'辛娘',title:'空碗里的盐',get:[9],ask:cues('soup',2),reply:cues('soup',3,3),a:'陪她吃完这碗汤',b:'请她留一碗给儿子',last:['soup6','soup7'],tip:'在无名墓园取走遗物，带回碑后的口信。',echo:'儿子记得家里那碗汤的味道。',reward:'生命上限提高 12 点'},
 {isle:23,giver:'阿霁',title:'迟到的讣告',get:[14,15],ask:cues('letter',2),reply:cues('letter',2,3),a:'今天就让她知道',b:'等婚礼结束再送',last:['letter5','letter6'],tip:'将坠星井的星之核与蔷薇殿的刻印交给阿霁辨认。',echo:'收信的姑娘今夜出嫁。哥哥的遗愿，是让妹妹明早再读到他的讣告。',reward:'战斗起始终结能量至少 12 点'}
];
const pilgrimPower=q=>1+.29*(q?.cycle||0);
const heroLife=q=>110+q.level*14+(q.vows?.[1]>1?12:0);
const completeLetter=(n,q=quest)=>q?.vows?.[n]>=2;
const allBells=()=>quest?.chimes.length===3;
const trueDoor=()=>quest?.writ&&allBells();
const firePlaces=()=>lands.map((a,i)=>['fire','gate'].includes(a[6])?i:-1).filter(i=>i>=0);
const scrollSpot=i=>plus(centre(i),[5.4,0,2.8]);
const bellSpot=i=>plus(centre(i),[0,0,-3.8]);
const southKeyLabel=()=>'通行符 '+southKeys()+'/2　·　分钟 '+quest.chimes.length+'/3';
function embark(resume=false){
 openKing(resume);
 quest.narrative=true;remember();
 if(!resume)playOnce('arrival',()=>{enterTime=2.58;guideT=10;note('穿过朱门，前往渡鸦庭',3)});
 else if(held(13)&&!quest.endings.length)storyChoice()
}
function nextCycle(){
 const q=quest;
 openKing(false,{
  cycle:min(99,(q.cycle||0)+1),narrative:true,boundLeaves:bindLeaves(q),
  papers:q.papers.slice(),endings:q.endings.slice(),level:q.level,power:q.power,spent:q.spent,look:q.look
 });
 playOnce('arrival');award('rebirth')
}
function entryFilmEligible(){
 return quest.narrative&&zone===10&&seals()===2&&rangeXZ(P.pos,lands[zone])<lands[zone][3]-1&&quest.seen.includes(zone)&&!onceSeen('gate')&&entryFilm()
}
function entryFilm(){
 if(!quest.narrative)return false;
 const id=({1:'crossing',16:'market',10:seals()===2?'gate':null,31:'home',32:'descent'})[zone];
 if(!id||onceSeen(id))return false;
 return playOnce(id,()=>{
  if(id==='home'){
   quest.writ=true;award('sister');remember();note('新户册　·　带它回王座',3)
  }else{enterTime=2.44}
 })
}
function challengeFilm(){
 if(!quest.narrative)return false;
 const id=({4:'frostCourt',8:'stage',13:'throne',47:'affidavit'})[zone];
 if(!id||onceSeen(id))return false;
 return playOnce(id,()=>{lockTime=0;B.wait=1.19})
}
function departureFilm(){
 if(!quest.narrative)return;
 if(zone===47){playOnce('witness',leaveReceipt);return}
 const id=({11:'debt',20:'crab',27:'ink',30:'paper',36:'scales',43:'carried'})[zone];
 if(id)playOnce(id);
 if(zone===4||zone===8)speak(zone===4?'hart5':'wyrm5')
}
function storyChoice(){
 stopVoice();mode='judgment';uiMode()
}
// The paper on the right is used for the player's words. The illustrated
// leaf on the left belongs to the person waiting for the answer.
const taleFolio=(()=>{
 function leaf(type,art,caption,title,description,contents,anchor='50%',object=''){
  $('sheet').innerHTML='<section id="talePage" data-leaf="'+type+'">'+
   '<div class="travelArt talePlate" style="--anchor:'+anchor+'">'+printImage(art)+object+travelBorder()+
   '<div class="travelCaption">'+caption+'</div><h2>'+title+'</h2><p>'+description+'</p></div>'+
   '<article>'+contents+'</article></section>'
 }
 function heading(title,note){
  return '<header><h3>'+title+'</h3>'+travelRule()+(note?'<span>'+note+'</span>':'')+'</header>'
 }
 function option(action,title,detail,icon,seen=false){
  const open=action?'<button type="button" class="judgment" onclick="audioStart();'+action+'">':'<div class="judgment sealed">';
  return open+stamp(icon)+'<div><b>'+title+'</b>'+(seen?'<em>已阅</em>':'')+
   '<small>'+detail+'</small></div>'+(action?travelGlyph('right')+'</button>':'</div>')
 }
 function defer(label,note){
  return '<footer><p>'+note+'</p>'+btn(label,'resumeTour()')+'</footer>'
 }
 // Lamps in the windows of Whale Street, with a few rising above the roofs.
 function lanterns(){
  const lights=[[131,253,15],[155,218,11],[188,307,27],[228,271,12],[232,94,9],
   [298,65,13],[346,293,21],[397,83,8],[436,271,12],[468,108,19],[500,261,17],
   [526,137,10],[566,75,27],[582,119,13],[640,252,24],[664,174,10],[656,64,8]];
  return '<svg class="taleLights" viewBox="0 0 720 405" preserveAspectRatio="xMidYMid slice" aria-hidden="true">'+
   '<defs><radialGradient id="lampHaze"><stop stop-color="#fff7a0" stop-opacity=".87"/><stop offset=".25" stop-color="#ffbc49" stop-opacity=".63"/><stop offset="1" stop-color="#fc7316" stop-opacity="0"/></radialGradient></defs>'+
   lights.map(([x,y,h])=>'<g transform="translate('+x+' '+y+') scale('+h/20+')">'+
    '<circle fill="url(#lampHaze)" r="29"/><path d="M-7-9q7-3 14 0L5 8q-5 2-10 0Z" fill="#ffbf4b" stroke="#ac4a18" stroke-width=".82"/>'+
    '<path d="M-6-7q6-2 12 0M-4 7l-2-15M5 6l1-13" stroke="#eb742a" fill="none"/>'+
    '<path d="M-4 6Q-3-4 0-6 5 1 4 6Z" fill="#fffac0"/></g>').join('')+
   '<g fill="#ffe88f">'+[[211,170],[244,137],[242,160],[243,184],[244,201],[310,172],[369,198],[414,170],[417,208],[422,146],[290,201],[195,205],[331,188]].map(([x,y])=>
    '<g transform="translate('+x+' '+y+')"><circle r="21" fill="url(#lampHaze)"/><path d="M-4-3h3v6h-3zm5 0h3v6H1Z"/></g>').join('')+'</g></svg>'
 }
 function ending(art,caption,title,line,values,actions){
  const figures=values.map(([k,v])=>'<div>'+k+'<b>'+v+'</b></div>').join('');
  $('sheet').innerHTML='<section id="taleCoda" data-scene="'+art+'"><div class="talePanorama">'+
   printImage(art)+(art==='chorus'?lanterns():'')+travelBorder()+'<div class="taleVerse"><header>'+caption+travelRule()+'</header>'+
   '<h2>'+title+'</h2><p>'+line+'</p></div></div>'+
   '<div id="stats">'+figures+'</div><footer>'+actions.map(([label,act])=>btn(label,act)).join('')+'</footer></section>'
 }
 return {leaf,heading,option,defer,ending}
})();
function judgment(){
 const {leaf,heading,option,defer}=taleFolio;
 const one=id=>{
  const [title,detail]=endings[id];
  return option("resolveStory('"+id+"')",title,detail.replace(id==='dawn'?'，':'。','$&<br>'),id,quest.endings.includes(id))
 };
 const missing=[19,22,26].filter(i=>!quest.chimes.includes(i)).map(i=>bellSongs[i][0]);
 const clue=(quest.writ?'':'从鲸背长街带回新户册。')+(missing.length?'调好'+missing.join('、')+'的分钟。':'')+'已调 '+quest.chimes.length+' / 3';
 leaf('judgment','throne','王钟终章','钟响之前','晦朝你伸出了手。<br>钟楼下，每一扇窗都在等。',
  heading('你的回答','王钟结局　'+quest.endings.length+' / 3')+
  '<div class="decisions">'+one('dawn')+one('vigil')+
  (trueDoor()?one('chorus'):option('','第三种答案',clue,'lock'))+'</div>'+
  defer('先去别处看看','日后可在余火重听王钟，<br>再做一次选择。'),'55%')
}
let latestEnding='dawn';
function resolveStory(id){
 if(!quest||!held(13)||!Object.hasOwn(endings,id)||id==='chorus'&&!trueDoor())return;
 latestEnding=id;
 if(!quest.endings.includes(id))quest.endings.push(id);
 quest.endings=quest.endings.filter(e=>e!==id).concat(id);
 registerFilm(id);remember();award(id);
 const completed=()=>{mode='victory';uiMode();sfx('win')};
 if(readValue('ashmoon.cuts')==='skip')completed();else startReel(id,completed)
}
function endingCard(){
 const id=quest.endings.at(-1)||latestEnding;
 const caption={dawn:'王钟结局　其一',vigil:'王钟结局　其二',chorus:'王钟结局　其三'}[id];
 const line={dawn:'街上又有了早市。<br>第一艘渡船在晨光里靠岸。',vigil:'你忘了自己的名字。<br>窗边那只鸟，还会一遍遍念给你听。',chorus:'灯火从岸上传到海上，<br>像天上又多了一条银河。'}[id];
 taleFolio.ending(id,caption,endings[id][0],line,
  [['旅途',timeText(clock).replace('∶',':')],['弹反',stats.parries],['处决',stats.ripostes],['探索',quest.seen.length+' / '+lands.length],['陨落',respawns]],
  [['继续探索','resumeTour()'],['索海别卷 · 谁在第八排','claimDive()'],['重听王钟','storyChoice()'],['新周目',"page('cycleConfirm')"],['返回主菜单','toMenu()']])
}
function cycleConfirm(){
 const {leaf,heading}=taleFolio,q=quest;
 leaf('cycle','arrival','再渡墨海','新周目','第 '+(saveSlot+1)+' 卷　·　'+lands[zone][4]+'<br>旅途用时　'+timeText(clock).replace('∶',':'),
  heading('启程之前','第 '+(min(99,(q.cycle||0)+1)+1)+' 周目')+
  '<dl><dt>随身带走</dt><dd>生命与攻击强化、已收录的书页、王钟结局和当前装束。</dd>'+
  '<dt>重新开始</dt><dd>岛屿探索、委托与索海别卷的进度会重置。<br>遗物与残烬会清空。'+
   ((q.cycle||0)<99?'敌人将变得更强。':'敌人强度已达上限。')+'</dd></dl>'+
  '<div class="taleWarning"><b>确认后将覆盖第 '+(saveSlot+1)+' 卷当前的旅程。</b><p>要保留这次旅程，可先备份本卷。</p></div>'+
  '<div class="taleConfirm">'+btn('返回','backPage()')+btn('备份本卷','exportProgress()')+btn('确认启程','nextCycle()')+'</div>'+
  '<p id="ioMessage" role="status"></p>','39%')
}
function neighborTalk(tags,done,title){
 const guest=inhabitants[zone];
 startReel(null,done,[zone,title||guest[1],guest[0],tags,tags.map((t,i)=>dialogues.get(t)[2]==='归火者'?'hero':i%3===0?'pair':guest[0]==='courier'?'wing':'close'),'letters'])
}
function meetNeighbor(){
 if(diveTalk[zone]){neighborTalk(diveTalk[zone]);return}
 const n=letters.findIndex(x=>x.isle===zone);
 if(n<0){
  const tags=({1:quest.writ?['rest1','rest2']:['fork','crow6'],5:['tower','north2'],25:['rest2','rest1'],31:allBells()?['street1','street2','bell4','street4']:['street1','street2','street3']})[zone];
  if(zone===31){quest.writ=true;remember();award('sister')}
  neighborTalk(tags);return
 }
 const a=letters[n];
 if(completeLetter(n)){neighborTalk([a.last[quest.vows[n]-2]],null,a.title);return}
 if(!quest.vows[n]){
  quest.vows[n]=1;remember();
  neighborTalk(a.ask,()=>{
   if(a.get.every(i=>quest.taken.includes(i)))startReply(n);else note('新委托　·　'+a.title+'　　手记已更新',2.64)
  },a.title)
 }else if(a.get.every(i=>quest.taken.includes(i)))startReply(n);
 else note(a.tip,3.27)
}
let pendingReply=0;
function startReply(n){
 pendingReply=n;
 neighborTalk(letters[n].reply,()=>{mode='reply';uiMode()},letters[n].title)
}
// Three colour woodcuts laid over the harbour prints. These are the objects
// the residents actually show us in the preceding conversation.
function replyWoodcut(n){
 const objects=[
  // Last sailing. One unpunched place, a stub, and a loop of red cord.
  '<g transform="rotate(-12 112 86)">'+
   '<path fill="#af723d" d="M23 49h174v86H23Z"/><path fill="#f9d894" d="M21 43h174v36q-11 6 0 12v38H21V91q11-6 0-12Z"/>'+
   '<path fill="#ffebbd" stroke="#943b28" d="M32 51h113v71H32v-20l6-1V68l-6-1Z"/>'+
   '<path stroke="#913625" fill="none" d="M37 56h103v60H37v-10l6-2V65l-6-1ZM159 52h27v66h-27Z"/>'+
   '<path stroke="#8f603c" stroke-width="1.5" stroke-dasharray="4 3" d="M152 44v86"/>'+
   '<path stroke="#ab7139" stroke-width=".96" fill="none" d="M42 111q11-12 27 0t27 0 27 0 16-2m-92 3q10-6 20 0m31 0q11-9 21 1M50 66h24l5-5 5 5h50"/>'+
   '<text x="51" y="99" stroke="none" fill="#213d46" font-size="28">末班船</text>'+
   '<path fill="#ac3021" stroke="none" d="M162 77h21v27h-21Z"/><path fill="none" stroke="#ffda98" stroke-width="1.12" d="M165 80h15v21h-15ZM167 95h11m-9-3h7l2-6h-11Zm3-3v-5h5M52 72h50"/>'+
   '<circle fill="#49301e" stroke="#b17d38" cx="172" cy="64" r="5"/>'+
   '<path stroke="#8c271d" stroke-width="4" d="M171 64c-4-12-24-47-7-49 12-2 26 31 8 48 0-12 6-35 17-33 13 2-2 27-17 34" fill="none"/>'+
   '<path stroke="#e15e32" stroke-width="1" d="M171 64c-4-12-24-47-7-49 12-2 26 31 8 48" fill="none"/></g>',
  // A sea-blue glaze, a pair of chopsticks, and the last pinch of salt.
  '<g stroke-linecap="round"><path stroke="#fff3d5" stroke-width="1.28" fill="none" d="M84 78C54 44 133 56 92 12m28 49q20-10 8-21t3-28M92 48q13-9 5-24m30 3q-8-5-2-11"/>'+
   '<path fill="#fff6dd" opacity=".66" stroke="none" d="M69 69q-8-13 12-23 16-7 8-18 12 7 2 14T69 69m37-3c30-31-9-30 8-57-5 16 26 35-8 57"/>'+
   '<path fill="#96311e" d="m128 77 64-67 5 5-65 64Zm6 10 72-53 4 6-73 50Z"/>'+
   '<path stroke="#fabe67" stroke-width="2.4" d="m180 23 5 4m-10 1 5 4m14 11 3 5m-9-1 3 5"/>'+
   '<path fill="#b4894b" d="M77 129h68v18q-27 14-68 0Z"/><path fill="#ffebbd" d="M80 135h61v12q-28 8-61 0Z"/>'+
   '<path fill="#fce6bb" d="M33 79q8 54 66 63 74 7 86-63Z"/>'+
   '<path fill="#295562" d="M38 95q67 34 142 0-13 25-31 33-33 14-80 1-22-13-31-34Z"/>'+
   '<path stroke="none" fill="#a57037" opacity=".38" d="M151 91q-6 39-46 51 64 0 79-54Z"/>'+
   '<path fill="none" stroke="#ffe2a0" stroke-width="1.14" d="M58 113q12 14 28 4c-9 12 25 16 20 3-5-9-11 5-5 4m-30 3q14-8 15-10m17 13q14 3 22-12-1 10 11 6c7-2 0-9-2-3m-7 8q6 0 13-5t17-11m-45 13 2-5"/>'+
   '<ellipse cx="109" cy="82" rx="77" ry="21" fill="#ffebc2"/><ellipse cx="109" cy="82" rx="69" ry="16" fill="#ca8742"/>'+
   '<path fill="#f4b452" stroke="none" d="M41 83q64-23 135 0-70 28-135 0Z"/>'+
   '<path fill="none" stroke="#ffe8a7" stroke-width="2" d="M59 85q20 6 34 3m2-13h22m10 15 14-2M63 78l8-1"/>'+
   '<path fill="#55745c" stroke="#314537" stroke-width="1" d="m83 80 9-3 1 3-10 3Zm28 6 7-3v4l-6 1Zm22-9 6 1-2 3-5-1Zm-30 14 5 1v2h-5Z"/></g>',
  // A folded letter with a vermilion blossom where the folds cross.
  '<g transform="rotate(7 110 97)">'+
   '<path fill="#d09b57" d="m16 66 192 2-38 58-108 4Z"/>'+
   '<path fill="#e7ba71" d="m29 68 68-25 85 28Z"/><path fill="#ffe5ab" d="m55 100 63-81 57 83Z"/>'+
   '<path fill="#bc7345" d="M118 19 116 105l55-5Z"/><path fill="#f0bf72" d="m118 21 10 74 41 4Z"/>'+
   '<path fill="none" stroke="#9a6a42" stroke-width="1.08" d="M109 42v41m-5-36v16m0 4v13m-6-24v18m-6-10v16m-5-10v10"/>'+
   '<path fill="#fff2c8" d="M9 66q49 9 105 32l99-31-45 61-108 3Z"/>'+
   '<path fill="#d69c61" d="m114 98-54 33 108-3Z"/><path fill="#e7bf7d" d="m114 98 54 30-11-24 52-35Z"/>'+
   '<path stroke="#9f4929" stroke-width="1.4" fill="none" d="m21 75 94 28 86-29m-159 27 38 14m-25-7 19 8m-17-4 11 6"/>'+
   '<path fill="#9d2719" d="M112 88q17 1 16 13-2 17-17 16-13-1-14-14 0-12 15-15Z"/>'+
   '<path fill="#fdd491" stroke="none" d="M112 101c-11-10 5-15 2-1 5-14 16-2 2 2 16 0 3 15-1 3 5 14-13 11-5 0-12 10-15-6 0-3Z"/>'+
   '<path fill="none" stroke="#ffdc90" stroke-width="1.36" d="M33 139q29 4 57 0m-12 7h99m-83 8h38m10-16h48"/></g>'
 ];
 const hatching=[
  '<path transform="rotate(-12 112 86)" d="M22 44h171v85H22Z"/>',
  '<path d="M34 82q4-25 78-19 67-2 73 19-10 42-45 54v11q-27 12-62 0v-11Q41 124 34 82Z"/>',
  '<path transform="rotate(7 110 97)" d="m9 66 73 9 36-55 35 62 60-15-45 61-108 3Z"/>'
 ];
 return '<svg class="taleObject" aria-hidden="true" viewBox="0 0 224 172" fill="none" stroke="#291f24" stroke-width="2" stroke-linejoin="round">'+
  '<defs><pattern id="taleDots" width="3.94" height="3.94" patternUnits="userSpaceOnUse" fill="#422912" stroke="none">'+
   '<circle cx="1" cy="1" r=".58"/><circle cx="3" cy="3" r=".51"/></pattern></defs>'+
   objects[n]+'<g fill="url(#taleDots)" stroke="none" opacity=".234">'+hatching[n]+'</g></svg>'
}
function replyPanel(){
 const n=pendingReply,a=letters[n],{leaf,heading,defer}=taleFolio;
 const quote=dialogues.get(['ferry6','soup5','letter4'][n])[3];
 const choice=(i,label)=>'<button type="button" onclick="audioStart();giveReply('+i+')">'+stamp('ink')+label+travelGlyph('right')+'</button>';
 leaf('reply',['arrival','market','port'][n],'居民委托',a.title,a.echo,
  heading('给'+a.giver+'的回信',lands[a.isle][4])+
  '<blockquote>「'+quote+'」</blockquote>'+
  '<div class="taleAnswers">'+choice(0,a.a)+choice(1,a.b)+'</div>'+
  '<p class="taleGift"><b>谢礼</b>'+a.reward+'，另得 120 残烬。</p>'+
  defer('再想想','回信将记入手记，本周目不能改写。'),
  ['38%','58%','62%'][n],replyWoodcut(n))
}
function giveReply(i){
 const n=pendingReply,a=letters[n];
 if(mode!=='reply'||completeLetter(n))return;
 quest.vows[n]=i+2;
 if(n===1){P.maxhp=heroLife(quest);P.hp=min(P.maxhp,P.hp+12)}
 if(n===0)empower(20);if(n===2)P.q=max(P.q,12);
 quest.souls+=120;remember();resumeTour();
 neighborTalk([a.last[i]],()=>{note(a.reward+'　·　残烬 +120',3.76);sfx('rest');if(quest.vows.every(x=>x>1))award('post')},a.title)
}
function specialAction(){
 if(!roaming()||P.act!=='idle'||closing)return '';
 if(refractions[zone]&&rangeXZ(P.pos,bellSpot(zone))<3.48)return '折光引路';
 if(zone===47&&held(47)&&rangeXZ(P.pos,centre(47))<4.58)return '重写收据';
 if(lands[zone][6]==='chime'&&rangeXZ(P.pos,bellSpot(zone))<3.96)return '听钟';
 if(inhabitants[zone]&&rangeXZ(P.pos,npcSpot(zone))<3.76)return '交谈 · '+inhabitants[zone][1];
 if(rangeXZ(P.pos,scrollSpot(zone))<3.21)return quest.papers.includes(zone)?'重读手札':'拾取手札';
 if(zone===13&&held(13)&&rangeXZ(P.pos,centre(13))<4.58)return '重听王钟';
 return ''
}
function specialInteract(){
 let act=specialAction();if(!act)return false;
 if(act==='折光引路'){newGlass();return true}
 if(act==='重写收据'){leaveReceipt();return true}
 if(act==='听钟'){beginBell();return true}
 if(act.includes('交谈')){meetNeighbor();return true}
 if(act==='重听王钟'){storyChoice();return true}
 if(!quest.papers.includes(zone)){
  quest.papers.push(zone);quest.souls+=32;remember();award('reader');
  if(quest.papers.filter(i=>i<32).length===32)award('atlas')
 }
 readPaper(zone);return true
}
let chime=null;
const bellNames=['宫','角','羽'],bellHz=[261.626,329.628,440];
function playChime(i){
 ringMinuteBell(i);
 if(!ac)return;
 const t=ac.currentTime;
 for(let [k,v,s] of [[1,.18,1.62],[2,.106,1.1],[2.438,.058,.63],[4.13,.031,.39],[5.81,.014,.26]]){
  let o=ac.createOscillator(),g=ac.createGain();o.frequency.value=bellHz[i]*k;
  g.gain.setValueAtTime(.0001,t);g.gain.linearRampToValueAtTime(v,t+.006);g.gain.exponentialRampToValueAtTime(.0001,t+s);
  o.connect(g).connect(fxBus);o.start(t);o.stop(t+s+.01)
 }
}
function beginBell(){
 chime={zone,notes:bellSongs[zone][2],cursor:0,help:false,seq:0,won:false,playing:false,wrong:0};
 keys={};queue=null;mode='tune';uiMode();demoChime()
}
function demoChime(){
 if(!chime||mode!=='tune'||chime.won)return;
 const c=chime,serial=++c.seq;
 c.cursor=0;c.playing=true;c.miss=false;scoreGuide(false);toneDisplay(-1);
 c.notes.forEach((tone,i)=>setTimeout(()=>{
  if(mode!=='tune'||c!==chime||c.seq!==serial)return;
  playChime(tone);toneDisplay(i);
  if(i===c.notes.length-1)setTimeout(()=>{
   if(c!==chime||mode!=='tune'||c.seq!==serial)return;
   c.playing=false;toneDisplay()
  },426)
 },i*674+122))
}
// The three cast bells have different sizes, finishes and pitches. The clapper
// animation is cosmetic, independent of the audio context and puzzle timer.
function minuteBell(i){
 const finishes=[['#243c35','#598073','#b2a76d'],['#523219','#ad7436','#f7cc7c'],['#51251e','#995039','#efad6e']];
 const [shade,base,glint]=finishes[i],metal='bellMetal'+i,gilt='bellGold'+i;
 const studs=[-1,1].map(side=>'<g transform="scale('+side+' 1)">'+
  '<path d="M32 57L42 125M38 57L48 123M26 56L34 126" stroke="#482e18" stroke-width="1.55" fill="none"/>'+
  [61,76,91,106,121].map((y,k)=>'<circle cx="'+(35+k*1.9)+'" cy="'+y+'" r="4.1" fill="url(#'+gilt+')" stroke="#49341d" stroke-width="1.4"/>').join('')+
  '<path d="M3 34L18 34 26 40 21 45H13V40H18M34 40h8M9 134h16v6H15m19-6h18l2 6H38" fill="none" stroke="#ffda84" stroke-width="1.9"/></g>').join('');
 return `<svg class="bronzeBell" viewBox="0 0 160 222" aria-hidden="true">
  <defs>
   <linearGradient id="${metal}">
    <stop stop-color="${shade}"/><stop offset=".16" stop-color="${base}"/><stop offset=".31" stop-color="${glint}"/><stop offset=".59" stop-color="${base}"/><stop offset=".86" stop-color="${shade}"/><stop offset="1" stop-color="${base}"/>
   </linearGradient>
   <linearGradient id="${gilt}" x2=".75" y2="1"><stop stop-color="#fff1b0"/><stop offset=".3" stop-color="#dfa14a"/><stop offset=".45" stop-color="#fff3af"/><stop offset=".82" stop-color="#a55b27"/><stop offset="1" stop-color="#f3bd6e"/></linearGradient>
  </defs>
  <g transform="translate(80 11) scale(${[1,.91,.82][i]})" stroke-linejoin="round">
   <path d="M0 143V186M-7 184H7" stroke="#371f13" stroke-width="5"/>
   <path d="M0 158L7 175 0 185-7 175Z" fill="url(#${gilt})" stroke="#492f16" stroke-width="2"/>
   <path d="M-4 185L-7 206 1 203 3 207 8 204 4 185Z" fill="#bf3c24" stroke="#6a2418" stroke-width="1.4"/>
   <path d="M-4 190L-4 202M1 188L1 201M4 190L6 202" stroke="#efa94c" fill="none"/>
   <ellipse cy="159" rx="61" ry="10.8" fill="#171c1b" stroke="#b47d42" stroke-width="2"/>
   <path d="M-21 24C-29 13-12 4-10 18M21 24C29 13 12 4 10 18M0 24V-8" stroke="#412617" stroke-width="11" fill="none"/>
   <path d="M-21 24C-29 13-12 4-10 18M21 24C29 13 12 4 10 18M0 24V-8" stroke="url(#${gilt})" stroke-width="6.5" fill="none"/>
   <path d="M-5-10H5V10H-5Z" fill="#922916"/><path d="M-6-6L5-2-6 2 5 6" fill="none" stroke="#ff9b48" stroke-width="2.8"/>
   <path d="M-4 19Q-33 19-47 36L-53 57Q-56 129-68 162Q0 141 68 162Q56 129 53 57L47 36Q33 19 4 19Z" fill="url(#${metal})" stroke="#2c2115" stroke-width="3.3"/>
   <path d="M-66 155C-43 119-56 49-35 33L-23 31Q-37 49-25 148Z" fill="#ffebac" opacity=".13"/>
   <path d="M2 28Q25 59 30 148L63 155C49 125 59 34 27 27Z" fill="#1a211d" opacity=".19"/>
   <path d="M-56 52Q0 45 56 52L54 58Q0 52-54 58ZM-63 133Q0 120 63 133L63 128Q0 115-63 128ZM-16 21H16V28H-16Z" fill="url(#${gilt})" stroke="#372619" stroke-width="1.3"/>
   <path d="M-48 37Q0 22 48 37M-62 146Q0 128 62 146M-68 162Q0 141 68 162" fill="none" stroke="#ddae65" stroke-width="2.7"/>
   ${studs}
   <path d="M0 51L37 87 0 124-37 87Z" fill="${shade}" stroke="url(#${gilt})" stroke-width="2.2"/>
   <circle cy="87" r="26.5" fill="#192729" stroke="#f8d384" stroke-width="2"/>
   <circle cy="87" r="23.3" fill="none" stroke="#ae7d46"/>
   <text x="0" y="99" text-anchor="middle">${bellNames[i]}</text>
   <path d="M0 125L9 134 0 143-9 134ZM-2 43l-5-5 7-7 7 7-5 5Z" fill="#ae3c21" stroke="#ffd887" stroke-width="1.4"/>
  </g>
 </svg>`
}
function ringMinuteBell(i){
 const el=$('tone'+i)?.querySelector('.bronzeBell');
 if(!el||document.body.dataset.motion==='low'||systemMotion.matches)return;
 for(const a of el.getAnimations())a.cancel();
 el.animate([{transform:'rotate(0)'},{transform:'rotate(-4deg)',offset:.14},{transform:'rotate(2.5deg)',offset:.43},
  {transform:'rotate(-1deg)',offset:.73},{transform:'rotate(0)'}],{duration:575,easing:'ease-out'})
}
function scoreGuide(open=$('tuneInstructions').hidden){
 $('tuneInstructions').hidden=!open;$('tuneScore').hidden=open;
 $('bellGuide').setAttribute('aria-expanded',open);$('bellGuide').textContent=open?'返回钟谱':'操作指引'
}
function toneDisplay(beat=chime.playing?chime.beat:-1){
 const c=chime,ring=c.playing&&beat>=0?c.notes[beat]:-1;
 // Showing or hiding the score during playback keeps the current note lit.
 c.beat=beat;
 $('toneEcho').textContent=c.won?'和声已成':c.playing?ring<0?'听示范':'第 '+(beat+1)+' 声 · '+bellNames[ring]:c.miss?'走音了，从第一声重新敲起。':'依照刚才的顺序敲响分钟';
 $('toneEcho').classList.toggle('offKey',!c.playing&&!!c.miss);
 $('keys3').classList.toggle('demonstrating',c.playing);
 $('runes').innerHTML=c.notes.map((x,i)=>'<i class="'+(i<c.cursor?'hit':i===beat?'heard':'')+'">'+(c.help||i<c.cursor||i===beat?bellNames[x]:'·')+'</i>').join('');
 for(let i=0;i<bellNames.length;i++)$('tone'+i).classList.toggle('sounding',i===ring);
 $('bellNotes').textContent=c.help?'收起谱面':'显示谱面';
 $('bellNotes').setAttribute('aria-pressed',c.help);
 $('bellReplay').disabled=c.won;$('bellNotes').disabled=c.won
}
function answerBell(i){
 if(mode!=='tune'||chime.won)return;
 const c=chime;c.seq++;c.playing=false;scoreGuide(false);playChime(i);c.miss=false;
 if(c.notes[c.cursor]!==i){c.cursor=0;c.miss=true;if(++c.wrong>=2)c.help=true}
 else c.cursor++;
 if(c.cursor===c.notes.length){
  c.won=true;const first=!quest.chimes.includes(zone);
  if(first){
   quest.chimes.push(zone);quest.souls+=150;remember();
   if(allBells())award('triad')
  }
  $('tuneReward').textContent=first?'分钟已调律　·　残烬 +150':'钟声与海面共鸣';
  speak(bellSongs[zone][3]);select(opts.length-1,false)
 }
 toneDisplay()
}
function tuneShelf(){
 const [place,title]=bellSongs[zone];
 $('sheet').innerHTML='<div id="bellRoom"><header class="craftHead"><span>'+place+'</span><h2>分钟调律</h2><div class="bellSong">'+title+'</div></header>'+
  '<div id="bellStage"><img alt="" draggable="false" src="'+printUrl(stationPrint[zone])+'"><div class="beamCarving" aria-hidden="true"></div>'+
  '<div id="keys3">'+bellNames.map((s,i)=>'<button id="tone'+i+'" aria-label="'+s+'，第 '+(i+1)+' 钟" onclick="audioStart();answerBell('+i+')">'+minuteBell(i)+'<span>'+(i+1)+'</span></button>').join('')+'</div></div>'+
  '<div id="tuneScore"><div id="runes"></div><div class="tuningSignal" aria-live="polite"><span id="toneEcho"></span><span id="tuneReward"></span></div></div>'+
  '<div id="tuneInstructions" hidden><p class="craftKeyboard">按 1、2、3 敲响宫、角、羽。也可以点按钟身，或用方向键选钟，按 Enter 确认。</p>'+
  '<p class="craftPad">用方向键选择宫、角、羽，按 A 敲钟，按 B 离开。</p><p>忘记旋律时可以再听一遍，或打开谱面跟着敲。</p></div>'+
  '<div class="craftRow"><button id="bellReplay" onclick="audioStart();demoChime()">再听一遍</button>'+
  '<button id="bellNotes" onclick="scoreGuide(false);chime.help=!chime.help;toneDisplay()">显示谱面</button>'+
  '<button id="bellGuide" aria-expanded="false" aria-controls="tuneInstructions" onclick="scoreGuide()">操作指引</button>'+
  '<button onclick="resumeTour()">离开</button></div></div>';
 toneDisplay()
}
function campaignProgress(){
 if(!quest)return;
 archiveProgress();
 if(quest.seen.filter(i=>i<32).length===32)award('explorer');
 if(quest.cleared.filter(i=>i<32).length===21&&quest.patrols.length===5)award('warden');
 if(quest.taken.filter(i=>i<32).length===6)award('legacy');
 if(seals()===2)award('twins');
 if(southKeys()===2)award('ticket')
}
