const beamLabels=['关闭','柔和','标准','强烈'];
let beamLevel=Number(readValue('ashmoon.shafts')??2);
if(!Number.isInteger(beamLevel)||beamLevel<0||beamLevel>3)beamLevel=2;
let lastBeam=beamLevel||Number(readValue('ashmoon.shafts.last')??2);
if(![1,2,3].includes(lastBeam))lastBeam=2;
function setBeam(level){
 if(level&&lightweight){lightweight=false;writeValue('ashmoon.lite','0');W=0;resolutionFactor=1}
 beamLevel=level;if(level){lastBeam=level;writeValue('ashmoon.shafts.last',level)}
 writeValue('ashmoon.shafts',level);optionsText();pausedRender=false
}
let normalBeams=Math.floor(setting('normalBeams',beamLevel,0,3));
let mistLevel=Math.floor(setting('fog',1,0,2));
function mistToggle(dir=1){mistLevel=(mistLevel+3+dir)%3;writeValue("ashmoon.fog",mistLevel);optionsText();pausedRender=false}
let selected=0,opts=[],isPad=false,prevButtons=[],rememberVol=.58,lastFrame=0,mouseActive=false,pausedRender=false;
let mouseGuard=false,mouseCut=false,mouseHeavy=false,chainHeld=false;
const keyNames={KeyJ:'light',KeyK:'heavy',KeyQ:'ultimate',KeyG:'guard',KeyZ:'blink',KeyX:'tide',KeyC:'dawn',Space:'guard',ShiftLeft:'roll',ShiftRight:'roll'};
const gifts=[
 [['life','✧','长明','生命上限增加 33 点'],['might','✴','锋芒','攻击伤害提高 22%'],['wind','✥','回风','体力恢复速度提高 40%']],
 [['flask','♢','续火','每场多带一瓶余烬'],['echo','✵','震颤','弹反削减更多架势'],['might','✴','锋芒','攻击伤害提高 22%']]
];
const timeText=t=>String(~~(t/60)).padStart(2,'0')+'∶'+String(~~(t%60)).padStart(2,'0');
const key=x=>'<kbd>'+x+'</kbd>',btn=(t,call)=>'<button class="menuBtn" onclick="audioStart();'+call+'">'+t+'</button>';
function panel(top,title,body,cl=''){
 $('sheet').innerHTML='<div class="eyebrow">'+top+'</div><h2 class="'+cl+'">'+title+'</h2><div class="rule"></div>'+body
}
function menuOptions(){
 opts=[...(mode==='menu'?$('home'):$('sheet')).querySelectorAll('button:not([hidden])')];
 opts.forEach((e,i)=>{
  e.classList.add('menuTarget');
  e.onpointermove=event=>{
   if(e.disabled||event.pointerType==='touch'||mode==='bindings'&&capturingCode)return;
   mouseActive=true;usePad(false);
   if(i!==selected)select(i)
  };
  e.onpointerdown=()=>{
   if(!e.disabled&&opts[i]===e&&i!==selected)select(i,false)
  }
 });
 select(0,false)
}
function select(n,sound=true){
 if(!opts.length)return;
 const previous=selected;
 selected=(n+opts.length)%opts.length;
 const active=document.activeElement;
 if(active!==opts[selected]&&active?.classList.contains('menuTarget'))active.blur();
 opts.forEach((e,i)=>e.classList.toggle('sel',selected===i));
 if(mode==='menu')selectPortal(selected);
 else if(mode==='settings'||mode==='comfort')settingInfo(opts[selected]);
 else if(typeof odysseySelect==='function')odysseySelect(opts[selected]);
 if(mode!=='menu')opts[selected].scrollIntoView({block:'nearest',inline:'nearest'});if(sound&&previous!==selected&&typeof uiFocusSound==='function')uiFocusSound(opts[selected],previous,selected)
}
// Fixed pages stay open when the player puts the controller down. Update
// their inline keys without replacing a button under the mouse or moving focus.
function deviceKey(k,p){
 return '<kbd data-keys="'+k+'" data-controller="'+p+'">'+(isPad?p:k)+'</kbd>'
}
function labels(){
 for(const badge of document.querySelectorAll('kbd[data-controller]'))textIfChanged(badge,isPad?badge.dataset.controller:badge.dataset.keys);
 document.body.dataset.pad=isPad?'1':'0';
 if($('adjustTip'))textIfChanged($('adjustTip'),isPad?'LB / RB　调节':'Q / E　调节');
 updatePortalSound();
 if(mode==='menu')textIfChanged($('prompt'),opts[selected]?.dataset.note||'');
 $('flaskKey').innerHTML=key(isPad?'Y':bound('KeyR'))+'余烬';
 $('pauseTag').innerHTML=key(isPad?'菜单键':'Esc')+'暂停';
 textIfChanged($('hint'),playHints());
}
function uiMode(){
 closeCompass();
 document.body.dataset.screen=mode;
 if(explainKeys)showControls(false);
 if(typeof uiSceneSound==='function')uiSceneSound(mode);
 pausedRender=false;mouseActive=false;mouseGuard=false;mouseCut=false;mouseHeavy=false;chainHeld=false;
 if(mode!=='play'){cutFx('rain');cutFx('sword')}
 gameMouse.sync();
 $('home').hidden=mode!=='menu';$('hud').hidden=mode!=='play';$('modal').hidden=mode==='menu'||mode==='play';opts=[];
 $('horizon').hidden=mode!=='panorama';showAward();
 if(mode==='photo'){$('lens').hidden=false;$('modal').hidden=true;return}
 if(filmActive()){$('modal').hidden=true;return}
 if(mode==='panorama'){$('modal').hidden=true;return}
 shadeOut=1;
 if(courierUI())return;
 switch(mode){
  case 'menu':
   paintPortal();break;
  case 'library':bookPanel();break;
  case 'voyage':case 'logConfirm':case 'sail':case 'offering':case 'expResults':voyagePanels();break;
  case 'classroom':classroom();break;
  case 'graduation':graduate();break;
  case 'engrave':engravePanel();break;
  case 'tune':tuneShelf();break;
  case 'prism':glassPanel();break;
  case 'receipt':receipt();break;
  case 'archiveEnd':archiveEnd();break;
  case 'judgment':judgment();break;
  case 'reply':replyPanel();break;
  case 'cycleConfirm':cycleConfirm();break;
  case 'slots':case 'rewrite':case 'verifyImport':savePanel();break;
  case 'hunts':huntShelf();break;
  case 'report':huntPanel();break;
  case 'atlas':atlas();break;
  case 'camp':restPage();break;
  case 'trialReset':
   panel('三 王 试 炼','重开试炼','<p>将从第一周目的白鹿开始，重置试炼赐福与进度。<br>王国旅程和最佳纪录会保留。</p>'+
    btn('保留进度','backPage()')+btn('重开 · 旅人','restartTrial(false)')+btn('重开 · 苦战','restartTrial(true)'));break;
  case 'confirm':
   panel('重 书 画 卷','重启征途','<p>新征途会覆盖当前关卡存档。</p>'+btn('保留存档','backPage()')+btn('重新开始','openKing()'));break;
  case 'pause':
   if(expedition){logPause();break}
   if(drill){studyPause();break}
   if(hunt?.eclipse){eclipsePause();break}
   if(hunt){huntPause();break}
   journeyPause();break;
  case 'help':manualPanel();break;
  case 'settings':displaySettings();break;
  case 'comfort':displaySettings(true);break;
  case 'bindings':bindMenu();break;
  case 'exitGame':
   panel('潮 落 再 会','退出游戏','<p>已记录的旅程会在下次启动时保留。</p>'+btn('继续停留','backPage()')+btn('确认退出','desk.quit()'));break;
  case 'death':
   if(quest){panel(lands[zone][4]+'　·　潮退','烬 灭','<p>余火在'+lands[quest.at][4]+'等你。'+(quest.loss?'回到陨落处取回 '+quest.loss.n+' 残烬。':'')+'</p>'+btn('从余火重生','retry()')+btn('返回主菜单','toMenu()'),'death');break}
   panel('三 王 试 炼','烬 灭','<p>'+['看见十字金光就按一次弹反，出现「已架招」即可松手。','突进快要命中时，向侧面翻滚。','红圈出现后先等一拍，留体力躲开落击。'][stage]+'</p>'+btn('再战本场','retry()')+btn('返回主菜单','toMenu()'),'death');break;
  case 'gift':trialGifts();break;
  case 'victory':
   if(quest?.narrative){endingCard();break}
   if(quest){panel('潮 水 归 来','破 晓','<p>海水第一次退到了钟楼以下。<br>在那座曾经沉没的城里，一扇接一扇的窗亮了起来。</p><div id="stats">'+[['旅途',timeText(clock)],['弹反',stats.parries],['处决',stats.ripostes],['探索',quest.seen.length+' / '+lands.length],['陨落',respawns]].map(v=>'<div>'+v[0]+'<b>'+v[1]+'</b></div>').join('')+'</div>'+btn('继续探索','resumeTour()')+btn('返回主菜单','toMenu()'));break}
   panel('三 王 试 炼','月华归来','<p>最后一顶王冠沉入水中。<br>很久以后，山谷里的人又看见了月亮。</p><div id="stats">'+[['征途用时',timeText(clock)],['完美弹反',stats.parries],['处决',stats.ripostes],['陨落',respawns]].map(v=>'<div>'+v[0]+'<b>'+v[1]+'</b></div>').join('')+'</div>'+btn('下一周目','startGame(false,true)')+btn('返回主菜单','toMenu()'));break
 }
 if(mode==='pause'&&canReviewFight())($('odPauseLinks')||$('restLinks')||$('sheet')).insertAdjacentHTML('beforeend',btn(firstFightLive()?'跳过初战教学':'重看初战教学','reviewFirstFight()'));
 if(mode==='pause'&&!rain)($('odPauseLinks')||$('restLinks')||$('sheet')).insertAdjacentHTML('beforeend',btn('留影模式','openPhoto()'));
 labels();menuOptions();updateHud()
}
function page(name){if(name==='help')helpChapter=0;prevMode=mode;mode=name;uiMode()}
function backPage(){mode=prevMode;uiMode()}
function setQuality(dir=1){
 const wasSimple=lightweight,next=((wasSimple?3:quality)+4+dir)%4;
 lightweight=next===3;quality=lightweight?0:next;
 if(lightweight){
  normalBeams=beamLevel;writeValue('ashmoon.normalBeams',normalBeams);setBeam(0)
 }else if(wasSimple)setBeam(normalBeams);
 writeValue('ashmoon.lite',+lightweight);writeValue('ashmoon.q',quality);
 resolutionFactor=1;W=0;optionsText();pausedRender=false
}
function setVol(dir=1){audioStart();volumeTo(((Math.round(volume*5)+6+dir)%6)/5);sfx('nav');optionsText();labels()}
function toggleSound(){audioStart();if(volume){rememberVol=volume;volumeTo(0)}else{volumeTo(rememberVol);sfx('nav')}optionsText();labels()}
const fixedDifficulty=()=>!!(expedition||hunt||trialPreference!==null&&!quest&&!drill);
function setDifficulty(){
 if(fixedDifficulty()){
  const note=$('diffText');
  if(note)note.textContent=expedition||hunt?'远征和单场讨伐中难度锁定。回主菜单可调整。':'试炼难度已锁定。可在暂停页重开试炼。';
  return
 }
 standard=!standard;writeValue('ashmoon.std',standard?'1':'0');
 if(quest)for(const enemy of roster)resizeEncounter(enemy);
 optionsText()
}
function fullscreen(){
 if(desk){desk.fullscreen().then(v=>{nativeFull=v;optionsText()});return}
 if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});else document.documentElement.requestFullscreen().catch(()=>{})
}
document.addEventListener('fullscreenchange',optionsText);
function updateHud(){
 if(mode!=='play')return;
 updateBattleHUD();
 for(let [id,v] of [['pFill',P.hp/P.maxhp],['pGhost',P.ghost/P.maxhp],['sFill',P.st/100],['eFill',B.hp/B.maxhp],['eGhost',B.ghost/B.maxhp],['post',B.post/poise(B)]])$(id).style.transform='scaleX('+clamp(v)+')';
 let text=(B.label||foes[stage].name)+(B.phase?'　·　'+(kinOf(B)?.phase||(B.skin==='abyss'?'逆潮':'永夜')):'')+(streak?'　⁺'+streak:'');
 if($('bossName').textContent!==text)$('bossName').textContent=text;
 let count=P.pots+':'+bonus.length;
 if($('drops').dataset.count!==count){$('drops').dataset.count=count;$('drops').innerHTML=Array.from({length:bonus.includes('flask')?4:3},(_,i)=>'<i class="'+(i>=P.pots?'empty':'')+'"></i>').join('')}
 $('stageTitle').hidden=opening<=0;
 if(opening>0){
  $('stageTitle').style.opacity=clamp(opening*1.391);htmlIfChanged($('stageTitle'),hunt?'<small>雾 海 猎 场</small>'+huntBook[hunt.i][1]:'<small>三王试炼 · 第'+['一','二','三'][stage]+'战</small>'+foes[stage].title)
 }
 $('hint').style.opacity=explainKeys?1:stage===0?clamp(guideT):0;
 textIfChanged($('toast'),noticeT>0?notice:'');
 $('toast').style.opacity=clamp(noticeT*4);
 renderHUD();voyageHUD();eclipseHUD();contextHelp();
 let attacker=warningFoe(),warn=attacker.act==='strike'&&attacker.t<attacker.wind&&closing===0&&!rain;
 let red=warn&&attacker.unblock;
 let parry=goldCue(attacker);
 const execute=openBreak()&&!(P.act==='strike'&&P.type==='riposte');
 $('tele').hidden=!red&&!parry&&!execute;
 if(red||parry){
  $('tele').className=red?'danger':covered(attacker)?'ready':'gold';
  $('tele').textContent=red?(attacker.t>attacker.wind-.34?(isPad?'危　·　翻滚':bound('ShiftLeft')+'　翻滚'):'危　·　不可弹反'):covered(attacker)?'已架招':(isPad?'LB':bound('Space'))+'　弹反'
 }else if(execute){
  const near=dist()<=3.038;
  $('tele').className=near?'gold':'ready';
  const input=isPad?'RB':'左键 / '+bound('KeyJ');
  const text=!near?'靠近处决':queue?.type==='execute'?'已接续 · 处决':lockedFinish()&&!followWindow()?'架势崩解':input+'　处决';
  textIfChanged($('tele'),text)
 }else textIfChanged($('tele'),'');
 compassHUD();paintFirstFight()
}
function navBack(){
 if(courierBack())return;
 if(mode==='bindings'){cancelBind();return}
 if(mode==='comfort'){optionsReturn();return}
 if(mode==='exitGame'){backPage();return}
 if(mode==='victory'&&quest){resumeTour();return}
 if(mode==='menu'&&desk){openExit();return}
 if(mode==='library'){closeBook();return}
 if(filmActive()){endReel();return}
 if(['reply','judgment','tune','receipt','archiveEnd','prism'].includes(mode)){resumeTour();return}
 if(['slots','classroom','voyage'].includes(mode)){toMenu();return}
 if(mode==='logConfirm'){mode='voyage';uiMode();return}
 if(mode==='graduation'){leaveStudy();return}
 if(['sail','offering','expResults'].includes(mode)){seaExit();return}
 if(mode==='cycleConfirm'||mode==='engrave'){backPage();return}
 if(['verifyImport','rewrite'].includes(mode)){mode='slots';uiMode();return}
 if(mode==='report'){huntReturn();return}
 if(mode==='hunts'&&eclipsePane){eclipseSelect(false);return}
 if(mode==='hunts'){backPage();return}
 if(mode==='panorama'){overflight();return}
 if(mode==='atlas'){if(!chartKeys('Escape'))survey();return}if(mode==='camp'){resumeTour();return}
 if(mode==='pause'||mode==='play')pauseToggle();else if(['help','settings','confirm','trialReset'].includes(mode))backPage()
}
function confirmAction(){if(opts[selected]){audioStart();opts[selected].click()}}
function usePad(b){if(b!==isPad){isPad=b;labels()}}
addEventListener('keydown',e=>{
 if(!window.ready||e.ctrlKey||e.altKey||e.metaKey)return;
 if(['Space','ArrowLeft','ArrowRight','ArrowUp','ArrowDown','Enter','Tab'].includes(e.code))e.preventDefault();
 if(navRepeat(e))return;
 if(mode==='bindings'&&capturingCode){takeKey(e.code);return}
 audioStart();usePad(false);mouseActive=false;
 let n=mode==='play'?gameCode(e.code):e.code;
 // Rebound shortcuts also close their own page. Other page controls remain local.
 if(mode!=='play'){
  if(['pause','photo'].includes(mode))n=pageShortcut(n,'KeyO');
  if(['pause','camp','library'].includes(mode))n=pageShortcut(n,'KeyN',e.code)
 }
 if(n==='F1'&&['play','courierRace'].includes(mode)){e.preventDefault();showControls(true);return}
 if(mode==='photo'){keys[n]=true;photoKey(n);return}
 if((n==='KeyQ'||n==='KeyE')&&stepSetting(opts[selected],n==='KeyE'?1:-1))return;
 if(mode==='help'&&(n==='KeyQ'||n==='KeyE')){manualStep(n==='KeyE'?1:-1);return}
 if(n==='KeyO'&&['play','pause'].includes(mode)){openPhoto();return}
 if(n==='KeyF'){fullscreen();return}
 if(n==='KeyM'){toggleSound();return}
 if(filmInput(n)||bookHotkey(n)||glassKeys(n))return;
 if(mode==='atlas'&&chartKeys(n))return;
 if(mode==='tune'&&/^Digit[123]$/.test(n)){answerBell(Number(n[5])-1);return}
 if(n==='KeyN'&&quest&&['play','camp','pause'].includes(mode)&&!rain&&!closing){openBook();return}
 if(mode==='play'&&(keyNames[n]||['KeyW','KeyA','KeyS','KeyD','KeyE','KeyR','KeyT','KeyB'].includes(n)))gameMouse.capture();
 if(mode==='play'||mode==='courierRace')keys[n]=true;
 if(n==='KeyH'&&['play','menu','panorama','settings'].includes(mode)){setBeam(beamLevel?0:lastBeam);return}
 if(mode==='panorama'){if(n==='Space'||n==='Enter')nextVista();else if(n==='Escape'||n==='Tab')overflight();return}
 if(n==='Tab'&&quest&&['play','atlas','camp'].includes(mode)){survey();return}
 if(n==='KeyR'&&mode==='play'){if(nearby())interact();else push('heal');return}
 if(n==='KeyE'&&mode==='play'){changeStance();return}
 if(n==='KeyB'&&mode==='play'){cycleTarget();return}
 if(n==='KeyT'&&mode==='play'){toggleCompass();return}
 if(n==='KeyV'&&mode==='play'){gameMouse.toggle();return}
 if(n==='Escape'||n==='KeyP'){navBack();return}
 if(mode==='play'){if(keyNames[n])push(keyNames[n]);return}
 if(n==='Tab')stepSelection(e.shiftKey?-1:1);
 else if(navCodes[n])moveSelection(n);
 if(n==='Enter'||n==='Space')confirmAction()
});
addEventListener('keyup',e=>{if(e.code==='F1')showControls(false);keys[mode==='play'?gameCode(e.code):mode==='photo'?pageShortcut(e.code,'KeyO'):e.code]=false});
addEventListener('mousemove',e=>{mouseActive=true;
 if(mode==='photo'&&e.buttons===1&&!lens.saving){lens.yaw-=e.movementX*.006; lens.pitch+=e.movementY*.004;applyPhoto();return}
 if(roaming()&&mode==='play'&&!isPad&&e.target===canvas&&(gameMouse.locked()||!canvas.requestPointerLock)){
  if(e.movementX)P.crossingView=null;
  freeYaw-=clamp(e.movementX,-55,55)*.0041*lookSpeed;look=clamp(look-clamp(e.movementY,-50,50)*.0028*lookSpeed*(invertY?-1:1),-.72,.22)
 }
});
addEventListener('contextmenu',e=>e.preventDefault());
addEventListener('pointercancel',()=>{mouseCut=mouseGuard=mouseHeavy=chainHeld=false});
addEventListener('pointerup',e=>{if(e.button===0)mouseCut=false;if(e.button===1)mouseGuard=false;if(e.button===2)mouseHeavy=false});
addEventListener('pointerdown',e=>{
 if(!window.ready)return;
 audioStart();usePad(false);
 if(e.target!==canvas||mode!=='play')return;
 e.preventDefault();
 if(e.pointerType==='mouse'&&gameMouse.mouseDown()&&e.button===0)return;
 if(e.button===0)mouseCut=true;
 if(e.button===1)mouseGuard=true;
 if(e.button===2)mouseHeavy=true;
 if(e.button<=2)push(['light','guard','heavy'][e.button])
});
let padOwner=null,padNeutral=false,padBlur=false;
function clearPad(wait=false){
 if(prevButtons[10])showControls(false);
 axisR=[0,0];stick=[0,0];prevButtons=[];
 padNeutral=wait
}
addEventListener('focus',()=>{padBlur=false});
addEventListener('blur',()=>{padBlur=true;gameMouse.release();clearPad(padOwner!==null||padNeutral);showControls(false);keys={};mouseCut=mouseGuard=mouseHeavy=chainHeld=false;if(filmActive()&&!reel.paused)pauseReel();if(mode==='play'&&!closing)pauseToggle()});
addEventListener('resize',()=>{pausedRender=false});
const padId=p=>String(p.index??0)+'/'+(p.id||'');
const downPad=b=>b.pressed||b.value>.479;
function padInUse(p){
 const a=p.axes;
 return hypot(a[0]||0,a[1]||0)>.213||abs(a[2]||0)>.19||abs(a[3]||0)>.19||p.buttons.some(downPad)
}
function gamepad(){
 if(padBlur||!document.hasFocus()){
  if(prevButtons.length)clearPad(true);
  return
 }
 let pads=[];
 try{pads=Array.from(navigator.getGamepads?.()||[]).filter(p=>p?.connected)}catch{}
 let pad=padOwner===null?null:pads.find(p=>padId(p)===padOwner);
 if(!pad&&padOwner!==null){
  // Never hand a running fight to another already-held controller.
  if(isPad&&mode==='play'&&!closing)pauseToggle();
  else if(isPad&&mode==='courierRace')courierBack();
  else if(isPad&&filmActive()&&!reel.paused)pauseReel();
  padOwner=null;clearPad(true);return
 }
 if(!pads.length)return;
 if(padNeutral){
  if(pads.some(padInUse))return;
  padNeutral=false
 }
 if(!pad||pads.length>1&&!padInUse(pad))pad=pads.find(padInUse)||pad||pads[0];
 const id=padId(pad);
 if(id!==padOwner){clearPad();padOwner=id}
 axisR=[pad.axes[2]||0,pad.axes[3]||0].map(v=>abs(v)>.19?v:0);
 const x=pad.axes[0]||0,y=-(pad.axes[1]||0);
 stick=hypot(x,y)>.213?[x,y]:[0,0];
 if(stick[0]||stick[1]||axisR[0]||axisR[1])usePad(true);
 const now=pad.buttons.map(downPad),startMode=mode;
 if(!!now[10]!==!!prevButtons[10])showControls(now[10]);
 // Schmitt trigger prevents repeated page turns from stick jitter near the edge.
 [y,-y,-x,x].forEach((v,k)=>now[20+k]=v>(prevButtons[20+k]?.48:.681));
 let handled=false;
 for(let i=0;i<now.length&&mode===startMode;i++)if(now[i]&&!prevButtons[i]){
  if(handled&&mode!=='play')break;
  if(i>=20&&i<24&&mode!=='play'&&mode!=='atlas'&&now[i-8])continue;
  usePad(true);audioStart();
  if(mode==='bindings'&&capturingCode){if(i===1||i===9)cancelBind();continue}
  handled=i!==10&&i!==16;
  if(mode==='photo'){
   const dial=lens.panel==='help'&&({2:'Digit6',4:'BracketLeft',5:'BracketRight'})[i];
   const code=dial||({0:'Enter',1:'Escape',2:'Digit3',3:'Digit5',4:'Digit1',5:'Digit2',8:'KeyH',9:'Tab',10:'KeyR',11:'Digit4',17:'Tab'})[i];
   if(code)photoKey(code);continue
  }
  if(filmActive()){if(i===14)filmInput('ArrowLeft');if(i===3)nextCaption();if(i===9)pauseReel();if(i===0)cutNext();if(i===1)endReel();continue}
  if(i===9){navBack();continue}
  if((i===4||i===5)&&stepSetting(opts[selected],i===5?1:-1))continue;
  if(mode==='help'&&(i===4||i===5)){manualStep(i===5?1:-1);continue}
  if(mode==='library'&&(i===4||i===5)){changeShelf(null,i===4?-1:1);continue}
  if(mode==='library'&&(i===6||i===7)){bookHotkey(i===6?'PageUp':'PageDown');continue}
  if(mode==='atlas'&&i>=20&&i<=23){selectPoint(...[[0,-1],[0,1],[-1,0],[1,0]][i-20]);continue}
  if(mode==='atlas'&&(i===4||i===5)){switchChart(i===4?-1:1);continue}
  if(mode==='prism'&&(i===2||i===3)){if(i===2)reverseGlass();else hintGlass();continue}
  if(mode==='panorama'){if(i===0)nextVista();else if(i===1||i===8)overflight();continue}
  if(quest&&['play','atlas','camp'].includes(mode)&&(i===8||i===17)){survey();continue}
  if(mode==='play'&&i===0){interact();continue}
  if(mode==='play'&&i===12){toggleCompass();continue}
  if(mode==='play'&&i===13){changeStance();continue}
  if(mode==='play'&&i===14){push('heavy');continue}
  if(mode==='play'&&i===15){cycleTarget();continue}
  if(mode==='play'){let k={2:'blink',6:'tide',11:'dawn',1:'roll',3:'heal',4:'guard',5:'light',7:'ultimate'}[i];if(k)push(k)}
  else if(navPad[i])moveSelection(navPad[i]);
  else if(i===0)confirmAction();else if(i===1)navBack()
 }
 // Consume the rest of a chord used to leave a menu, including held actions.
 if(mode!==startMode&&['play','courierRace','photo'].includes(mode)&&(mode==='courierRace'&&now[0]||now.filter(Boolean).length>1)){clearPad(true);return}
 prevButtons=now
}
// Carry excess time forward. Resetting the timer to the last actual draw
// locks a 60 fps game to 48 fps on a 144 Hz display, or 37.5 fps on 75 Hz.
let nextPresent=0,previousLimit=0;
function frameDue(ms,limit){
 if(limit!==previousLimit){nextPresent=0;previousLimit=limit}
 if(!limit)return true;
 const period=1000/limit;
 if(ms+.65<nextPresent)return false;
 nextPresent=nextPresent&&ms-nextPresent<period?nextPresent+period:ms+period;
 return true
}
function frame(ms){
 if(!window.ready)return;
 if(!frameDue(ms,fpsCaps[fpsTarget])){requestAnimationFrame(frame);return}
 measureFrame(ms);
 let dt=lastFrame?clamp((ms-lastFrame)/1000,0,.088):1/60;lastFrame=ms;
 gamepad();music();
 if(mode==='courierRace'){courierFrame(dt);requestAnimationFrame(frame);return}
 if(mode==='photo'){tickLens(dt);requestAnimationFrame(frame);return}
 if(filmActive()){filmTick(dt);if(!reel?.paused)render();requestAnimationFrame(frame);return}
 if(mode==='panorama'){elapsed+=dt;skyView(dt);render();requestAnimationFrame(frame);return}
 if(!pausedRender||mode==='menu'||mode==='play'){
  let steps=Math.ceil(dt*100);
  for(let i=0;i<steps;i++)tick(dt/steps);
  // Presentation offsets are applied once, never integrated into the next camera step.
  const baseCamera=camera;
  if(mode==='play'){camera={...baseCamera,p:baseCamera.p.slice()};cameraEffects();if(typeof openSight==='function')openSight(dt)}
  render();updateHud();camera=baseCamera;
  pausedRender=mode!=='play'&&mode!=='menu'
 }
 requestAnimationFrame(frame)
}
async function boot(){
 try{
  quality=Math.floor(setting('q',1,0,2));
  if(lightweight){quality=0;beamLevel=0}
  scoreVol=setting('score',1);voiceVol=setting('dialog',1);volume=setting('vol',.74);
  standard=readValue('ashmoon.std')!=='0';$('homeExit').hidden=!desk;updatePreferences();
  if(desk?.software){quality=0;beamLevel=0;resolutionFactor=.64;autoScale=false;document.body.classList.add('software')}
  if(!gl&&desk&&!desk.software){$('status').textContent='显卡初始化失败，正在尝试兼容模式…';desk.retryGL();return}
  await Promise.all([initEngine(),document.fonts.load('32px InkLogo'),document.fonts.load('16px InkSans'),document.fonts.load('700 19px InkSans'),document.fonts.load('600 18px AirNum'),document.fonts.load('italic 700 28px AirNum')]);spawn(2,true);cameraStep(0,true);uiMode();render();
  if(gl.isContextLost())throw Error('graphics reset');
  window.ready=true;$('loading').hidden=true;$('performance').hidden=!fpsVisible;requestAnimationFrame(frame);
  setTimeout(()=>{try{sessionStorage.removeItem('ashmoon.contextRetry')}catch{}},12000);
  if(desk)audioStart()
 }catch(e){graphicsFailure('未能进入遗迹。请更新显卡驱动，确认硬件加速已开启，再重新启动。');console.error(e)}
}
boot()

