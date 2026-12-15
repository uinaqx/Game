const actions={
 KeyW:'前进',KeyS:'后退',KeyA:'左移',KeyD:'右移',KeyJ:'轻击',KeyK:'重击',Space:'格挡 / 弹反',ShiftLeft:'翻滚 / 疾行',
 KeyE:'特殊技',KeyQ:'终结技',KeyZ:'踏影 / 引川',KeyX:'潮生 / 落印',KeyC:'长夜尽 / 天河倒悬',
 KeyB:'换式',KeyT:'切换目标',KeyR:'交互 / 恢复',KeyN:'旅人手记',KeyO:'留影模式',KeyV:'鼠标锁定'
};
const spareKey=code=>/^(Key[A-Z]|Digit[0-9]|Space|ShiftLeft)$/.test(code)&&!['KeyF','KeyM','KeyH','KeyG','KeyP','KeyL'].includes(code);
const controls=Object.keys(actions);
function readBinds(){
 const q=readJson('ashmoon.keys',{});
 if(!q||typeof q!=='object'||Array.isArray(q))return {};
 const values=controls.map(code=>q[code]||code);
 if(!values.every(code=>typeof code==='string'&&spareKey(code))||new Set(values).size!==values.length)return {};
 return Object.fromEntries(controls.map((code,i)=>[code,values[i]]))
}
let bindings=readBinds(),capturingCode='',pendingReset=false,inputSheet=0;
let interfaceStyle=Math.floor(setting('uiStyle',1,0,2)),subtitleSize=Math.floor(setting('textSize',1,0,2));
let tutorialOn=readValue('ashmoon.tutorial')!=='off',rumbleOn=readValue('ashmoon.rumble')!=='off';
let showReels=readValue('ashmoon.cuts')!=='skip',lastVibrate=-10;
const fmtBind=code=>code.replace('Key','').replace('Digit','').replace('ShiftLeft','Shift').replace('Space','空格');
const bound=action=>fmtBind(bindings[action]||action);
function gameCode(code){
 for(let a of controls)if((bindings[a]||a)===code)return a;
 return actions[code]?'Unbound':code
}
function pageShortcut(code,action,raw=code){
 const assigned=bindings[action]||action;
 if(assigned===raw)return action;
 if(raw!==action||code!==raw)return code;
 // Keep the original tool reachable when a player assigns its key to
 // opening the camera or journal. Mirror the swap in the on-page legends.
 const displaced=mode==='photo'?/^(Key[WASDQEZXRT]|Digit[1-6])$/:mode==='library'?/^Key[QE]$/:null;
 return displaced?.test(assigned)?assigned:'Unbound'
}
function bindMenu(){
 panel('操 作 与 辅 助','键位配置','<p id="bindHelp">选择动作后按新键。使用过的键会互换位置，Esc 取消。</p><div id="keyRows">'+controls.map(k=>
  '<button data-key="'+k+'" onclick="beginBind(\''+k+'\')"><span>'+actions[k]+'</span><kbd>'+bound(k)+'</kbd></button>'
 ).join('')+'</div><p>保留键　Esc 暂停　Tab 舆图　F 全屏　H 光束　M 静音　G / L 格挡</p><div class="flatButtons">'+
 btn('恢复默认键位','resetKeys()')+btn('返回设置','optionsReturn()')+'</div>')
}
function beginBind(code){
 if(!actions[code])return;
 capturingCode=code;
 for(let b of document.querySelectorAll('#keyRows button'))b.classList.toggle('waiting',b.dataset.key===code);
 $('bindHelp').textContent='正在设置「'+actions[code]+'」　·　按字母、数字、空格或左 Shift'
}
function cancelBind(){
 if(capturingCode){let i=controls.indexOf(capturingCode);capturingCode='';uiMode();select(i,false);return}
 optionsReturn()
}
function takeKey(code){
 if(code==='Escape'){cancelBind();return}
 if(!spareKey(code)){
  $('bindHelp').textContent='此键用于系统功能。请选择其他字母、数字、空格或左 Shift。';return
 }
 const old=bindings[capturingCode]||capturingCode;
 const used=controls.find(k=>(bindings[k]||k)===code);
 if(used)bindings[used]=old;
 bindings[capturingCode]=code;
 writeValue('ashmoon.keys',JSON.stringify(bindings));
 $('moves').dataset.s='';keys={};cancelBind();sfx('nav')
}
function resetKeys(){bindings={};capturingCode='';writeValue('ashmoon.keys',null);$('moves').dataset.s='';uiMode();sfx('nav')}
function tactile(strength=.53,dur=84){
 if(!isPad||!rumbleOn||elapsed-lastVibrate<.068&&elapsed>=lastVibrate)return;
 try{
  const pad=Array.from(navigator.getGamepads()).find(p=>p?.connected&&padId(p)===padOwner);
  pad?.vibrationActuator?.playEffect?.('dual-rumble',{startDelay:0,duration:dur,strongMagnitude:strength,weakMagnitude:strength*.66})?.catch(()=>{});
  lastVibrate=elapsed
 }catch{}
}
let inkFilter=Math.floor(setting('smooth',0,0,2));
let explainKeys=false;
const detailVisible=()=>interfaceStyle===0||explainKeys;
function showControls(now){
 now=!!now&&(mode==='play'||mode==='courierRace');
 if(explainKeys===now)return;
 explainKeys=now;document.body.dataset.hud=String(now?0:interfaceStyle);
 document.body.classList.toggle('revealed',now);
 navTime=0
}
function updatePreferences(){
 document.body.dataset.hud=String(explainKeys?0:interfaceStyle);
 document.body.dataset.motion=readValue('ashmoon.motion')==='off'?'low':'full';
 document.body.style.setProperty('--captionScale',[.91,1,1.27][subtitleSize]);
 $('performance').hidden=!fpsVisible;
 pausedRender=false
}
// Arrow keys move between settings. Within a setting the two ends of the value
// or Q/E and the shoulder buttons adjust either way without moving focus.
const menuRows=[
 ['画面精度','qual',setQuality,'精细保留动态阴影与水面倒影。设备负担较高时，先试流畅或兼容。'],
 ['丁达尔光束','shafts',d=>setBeam((beamLevel+4+d)%4),'调节雾中透光。按 H 可在关闭和上次亮度之间切换。'],
 ['流雾浓度','mistLevel',mistToggle,'薄雾利于远望，浓雾让灯火与山影更柔和。'],
 ['区域天气','weather',0,'在相应海域显示落雨、飘雪和环境雾气。'],
 ['动态分辨率','dynamic',1,'负载较高时自动下调内部渲染尺寸，文字始终按窗口分辨率绘制。'],
 ['帧率上限','cap',2,'限制每秒绘制的画面数。降低帧率上限可以减少耗电。'],
 ['描线抗锯齿','smoothInk',17,'沿墨线方向平滑台阶状边缘。自动仅在精细和极致画质下开启。'],
 ['总音量','vol',setVol,'调节游戏的整体音量。按 M 可随时静音或恢复。'],
 ['战斗音效','fxVol',adjustFx,'影响招式、脚步、命中和界面音。'],
 ['配乐','scoreVol',d=>busLevel(0,d),'调整背景音乐。藏卷阁中可单独试听曲目。'],
 ['对白','voiceVol',d=>busLevel(1,d),'调整角色语音。关闭语音时仍能阅读对白。'],
 [oldFX?'音效组':'试听音效','packFX',togglePack,oldFX?'墨海新声为本作合成的环境与战斗音。原版录音保留给私人试玩。':'试听墨海新声的弹反音效。可调节战斗音效和总音量。'],
 ['剧情演出','cutOption',3,'选择是否播放旅程中的过场，已解锁的映卷可以在藏卷阁重看。'],
 ['难度','diff',setDifficulty,'旅人适合初次游玩。试炼、单场讨伐和远征开始后，难度会锁定。'],
 ['显示模式','fs',fullscreen,'在窗口与全屏之间切换。也可以随时按 F。']
];
const extraRows=[
 ['镜头转速','sensitivity',4,'调整鼠标和右摇杆在探索时的转向速度。'],
 ['上下反转','reverseY',5,'反转探索视角的上下方向。'],
 ['探索视野','fieldAngle',6,'宽阔视野能看到更多两侧景物，近景更贴近角色。'],
 ['镜头震动','shakeOption',7,'调节弹反推镜、受击和终结技的震动，以及飞行转弯时的镜头倾斜。'],
 ['冲击模糊','blurOption',8,'调节重击时的径向模糊。对快速运动敏感时建议关闭。'],
 ['冲击闪光','flashes',toggleInk,'可减弱或关闭终结技黑白闪、命中亮屏和弹反闪光。保留金色预警和场景光效。'],
 ['字幕大小','subtitleSize',9,'改变旅途对白和映卷字幕的字号。'],
 ['对白字幕','showText',10,'中文、中英双语、英文或关闭。过场中按 L 或手柄 Y 可切换。'],
 ['界面信息','uiStyle',11,'简洁保留关键读数。沉浸会进一步收起探索界面。按住 F1 或左摇杆键临时查看操作。'],
 ['伤害数字','showHits',12,'显示命中伤害和连续命中计数。'],
 ['帧率显示','showFPS',13,'显示帧率与内部渲染尺寸，便于选择合适的画质。'],
 ['手柄震动','showPad',14,'在支持震动的手柄上反馈弹反、撞击和飞行。'],
 ['首次遇敌教学','showTutor',15,'初次在断桥遇敌时暂停说明弹反、翻滚与架势。'],
 ['界面动效','motionOption',16,'精简模式关闭界面过渡与标题镜头摆动。'],
 ['按键配置','showKeys',()=>showOptions('bindings'),'选中需要调整的动作，再按下新键。重复键位将自动互换。']
];
function settingInfo(control){
 const row=(mode==='comfort'?extraRows:menuRows).find(a=>a[1]===control?.id);
 if(!$('settingNote'))return;
 const name=row?.[0]||control?.textContent||'';
 const info=row?.[3]||({操作与辅助:'调整镜头、字幕、手柄与提示。',键位配置:'自定义键位或恢复初始设置。',返回:'已自动保存改动。',返回设置:'已自动保存改动。'})[name]||'';
 textIfChanged($('settingName'),name);
 textIfChanged($('settingNote'),info)
}
function stepSetting(button,dir){
 if(!['settings','comfort'].includes(mode))return false;
 const rows=mode==='comfort'?extraRows:menuRows,row=rows.find(a=>a[1]===button?.id);
 if(!row)return false;
 const index=opts.indexOf(button);if(index>=0&&index!==selected)select(index,false);
 audioStart();
 const fn=row[2];
 if(typeof fn==='number')switchOption(fn,dir);else fn(dir);
 if(typeof uiSettingSound==='function')uiSettingSound(button,dir);
 return true
}
function clickSetting(el,event){
 const r=el.getBoundingClientRect();
 stepSetting(el,event.detail>0&&event.clientX-r.left<r.width*.34?-1:1)
}
function displaySettings(extra=false){
 const rows=extra?extraRows:menuRows;
 const scene=extra?'hero':'arrival';
 $('sheet').innerHTML='<div class="preferenceLeaf"><aside>'+printImage(scene)+
  '<h2>'+(extra?'操作与辅助':'游戏设置')+'</h2><div><strong id="settingName"></strong><p id="settingNote"></p></div></aside>'+
  '<section><div class="settingTitle"><b>'+(extra?'镜头 · 字幕 · 输入':'画面 · 声音 · 旅程')+'</b><span id="adjustTip"></span></div>'+
  '<div id="options">'+rows.map(([title,id])=>
   '<div><span>'+title+'</span><button aria-label="'+title+'" id="'+id+'" onclick="clickSetting(this,event)"></button></div>').join('')+'</div>'+
  '<p id="diffText"></p><div class="flatButtons">'+(extra?'':btn('操作与辅助',"showOptions('comfort')"))+
  (extra?btn('返回设置','optionsReturn()'):btn('键位配置',"showOptions('bindings')")+btn('返回','backPage()'))+'</div></section></div>';
 optionsText()
}
function showOptions(name){
 capturingCode='';mode=name;uiMode()
}
function optionsReturn(){capturingCode='';mode='settings';uiMode()}
function optionsText(){
 if(!['settings','comfort'].includes(mode))return;
 const show=(id,text)=>{const el=$(id);if(!el)return;textIfChanged(el,text);el.setAttribute('aria-label',el.previousElementSibling.textContent+'　'+text)};
 if($('adjustTip'))textIfChanged($('adjustTip'),isPad?'LB / RB　调节':'Q / E　调节');
 const pct=n=>Math.round(n*100)+'%',on=v=>v?'开启':'关闭',scale=n=>['关闭','轻微','标准'][Math.round(n*2)];
 if(mode==='settings'){
  show('qual',lightweight?'兼容':['流畅','精细','极致'][quality]);show('shafts',beamLabels[beamLevel]);show('mistLevel',['薄雾','标准','浓雾'][mistLevel]);
  show('vol',pct(volume));show('fxVol',pct(fxVol));show('scoreVol',pct(scoreVol));show('voiceVol',pct(voiceVol));
  show('diff',standard?'苦战':'旅人');show('weather',on(weatherEnabled));show('cap',fpsTarget?fpsCaps[fpsTarget]+' FPS':'随显示器');
  show('smoothInk',['自动','开启','关闭'][inkFilter]);
  show('dynamic',on(autoScale));show('packFX',legacySFX?'原版录音':'墨海新声');show('cutOption',showReels?'播放':'跳过');
  show('fs',(desk?nativeFull:document.fullscreenElement)?'全屏':'窗口');
  $('diffText').textContent=(standard?'苦战　·　敌人连续追击，完美弹反最长 0.6 秒。':'旅人　·　降低所受伤害，完美弹反最长 0.78 秒。')+(oldFX?'　原版录音仅供私测。':'');
  if(lightweight)$('diffText').textContent=(desk?.software?'软件渲染　·　':'兼容画质　·　')+'简化远景、阴影与水面。打开光束会切回流畅画质。';
  else if(desk?.software)$('diffText').textContent='正在使用软件渲染。建议选择兼容画质。';
 }else{
  show('sensitivity',pct(lookSpeed));show('reverseY',on(invertY));show('fieldAngle',lensAngle<.96?'近景':lensAngle>1.05?'宽阔':'标准');
  show('shakeOption',scale(shakes));show('blurOption',scale(blurPower));show('flashes',['标准','柔和','关闭'][inkPulse]);
  show('subtitleSize',['小','标准','大'][subtitleSize]);show('showText',captionName[captionChoice()]);
  show('uiStyle',['完整','简洁','沉浸'][interfaceStyle]);show('showHits',on(numbersOn));show('showFPS',on(fpsVisible));show('showPad',on(rumbleOn));
  show('motionOption',document.body.dataset.motion==='low'?'精简':'标准');show('showTutor',on(tutorialOn));show('showKeys','修改键位');
  $('diffText').textContent='按住 F1 或手柄左摇杆键展开提示。沉浸模式在探索时还会隐藏战斗读数。'
 }
}
function switchOption(n,dir=1){
 const write=(k,v)=>writeValue('ashmoon.'+k,v);
 switch(n){
  case 0:write('weather',+(weatherEnabled=!weatherEnabled));weatherVector(true);break;
  case 1:write('dynamic',+(autoScale=!autoScale));resolutionFactor=1;break;
  case 2:write('cap',fpsTarget=(fpsTarget+4+dir)%4);break;
  case 3:write('cuts',(showReels=!showReels)?'all':'skip');break;
  case 4:write('lookSpeed',lookSpeed=(((Math.round(lookSpeed*5)-2+9+dir)%9)+2)/5);break;
  case 5:write('flip',+(invertY=!invertY));break;
  case 6:write('lens',lensAngle=[.87,1,1.184][((lensAngle<.96?0:lensAngle>1.05?2:1)+3+dir)%3]);break;
  case 7:write('shake',shakes=((Math.round(shakes*2)+3+dir)%3)/2);break;
  case 8:write('blur',blurPower=((Math.round(blurPower*2)+3+dir)%3)/2);break;
  case 9:write('textSize',subtitleSize=(subtitleSize+3+dir)%3);break;
  case 10:nextCaption(dir);break;
  case 11:write('uiStyle',interfaceStyle=(interfaceStyle+3+dir)%3);break;
  case 12:write('numbers',+(numbersOn=!numbersOn));break;
  case 13:write('counter',+(fpsVisible=!fpsVisible));break;
  case 14:write('rumble',(rumbleOn=!rumbleOn)?'on':'off');if(rumbleOn)tactile();break;
  case 17:write('smooth',inkFilter=(inkFilter+dir+3)%3);break;
  case 16:write('motion',document.body.dataset.motion==='low'?'on':'off');break;
  case 15:write('tutorial',(tutorialOn=!tutorialOn)?'on':'off');break
 }
 sfx('nav');updatePreferences();optionsText()
}
function playHints(){
 const [walk,hit,guard,special,finish,roll,heal]=isPad?['左摇杆','RB','LB','RT','↑','B','Y']:
 [['KeyW','KeyA','KeyS','KeyD'].map(bound).join(''),'左键',bound('Space'),bound('KeyE'),bound('KeyQ'),bound('ShiftLeft'),bound('KeyR')];
 return walk+' 移动　　'+hit+' 轻击　　'+special+' 特殊技　　'+finish+' 终结技　　'+guard+' 弹反　　'+roll+' 翻滚　　'+heal+' 恢复'
}
function teaching(){
 panel('渡 鸦 庭 · 巡 队','断桥初战','<div class="practiceCard">'+printImage('hero')+'<div><b>金光出现，立即弹反</b><p>看见十字金光，按 '+deviceKey(bound('Space'),'LB')+'。正在挥刀也能立刻格挡。红圈无法格挡，按 '+deviceKey(bound('ShiftLeft'),'B')+' 翻滚离开。</p><b>打破架势，靠近处决</b><p>按住 '+deviceKey('左键','RB')+' 连击。受击或第五段结束后，松开再按。体力越过白线（70）时按 '+deviceKey(bound('KeyE'),'RT')+' 发动飞瀑。敌人跪地时靠近轻击处决。</p><b>用余烬恢复</b><p>拉开距离，按 '+deviceKey(bound('KeyR'),'Y')+' 回血。按住 '+deviceKey('F1','LS')+' 查看操作。</p></div></div>'+
 btn('迎战','endTutorial()')+btn('选择旅人难度','endTutorial(true)'))
}
function endTutorial(ease=false){
 if(ease&&standard)setDifficulty();
 writeValue('ashmoon.taught','1');mode='play';opening=0;guideT=10;uiMode()
}
function openExit(){
 if(!desk)return;
 page('exitGame')
}

// A first-time visitor can discover the controls without a permanent key strip.
// The general and healing hints are dismissed independently in a local profile.
let learnedPeek=readValue('ashmoon.peeked')==='1',learnedHealth=readValue('ashmoon.remedy')==='1';
let peekSince=-1,remedySince=-1,paperSince=-1,learnedPaper=readValue('ashmoon.paperHint')==='1';
function contextHelp(){
 const field=$('firstSteps');
 function acknowledge(){
  if(!learnedPeek){learnedPeek=true;writeValue('ashmoon.peeked','1')}
 }
 if(explainKeys)acknowledge();
 let note='',phase=1,under=false;
 if(tutorialOn&&interfaceStyle===1&&quest?.narrative&&!rain&&!closing&&!explainKeys){
  if(!learnedPeek&&roaming()&&zone===0&&enterTime<=.8){
   if(peekSince<0)peekSince=elapsed;
   const t=elapsed-peekSince;
   if(t>4)acknowledge();
   else{
    phase=min(clamp(t*4),clamp((4-t)*3));
    note='按住 '+key(isPad?'LS':'F1')+' 查看操作';
   }
  }
  if(!learnedPaper&&!quest.papers.length&&roaming()&&learnedPeek&&!note&&zone<2&&enterTime<=0&&
     (rangeXZ(P.pos,camp(0))<6.2||zone===1&&rangeXZ(P.pos,centre(zone))<10.5)){
   if(paperSince<0)paperSince=elapsed;
   const t=elapsed-paperSince;
   if(t>=3.86){learnedPaper=true;writeValue('ashmoon.paperHint','1')}
   else{phase=min(clamp(t*3),clamp((3.86-t)*3));note='蓝光处有手札，靠近按 '+key(isPad?'A':bound('KeyR'))+' 拾取'}
  }
  if(!learnedHealth&&duel&&P.hp>0&&P.hp<P.maxhp*.46&&P.pots&&P.act!=='heal'){
   if(remedySince<0)remedySince=elapsed;
   const t=elapsed-remedySince;
   if(t<=3.6){
    under=true;phase=clamp((3.6-t)*3);note=key(isPad?'Y':bound('KeyR'))+' 恢复生命'
   }else{learnedHealth=true;writeValue('ashmoon.remedy','1')}
  }
 }
 field.hidden=!note;
 if(note){
  htmlIfChanged(field,note);field.style.opacity=phase;field.classList.toggle('remedy',under)
 }
}
