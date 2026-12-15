const beamLabels=['关闭','柔和','标准','强烈'];
let beamLevel=Number(readValue('ashmoon.shafts')??2);
if(!Number.isInteger(beamLevel)||beamLevel<0||beamLevel>3)beamLevel=2;
let lastBeam=beamLevel||Number(readValue('ashmoon.shafts.last')??2);
if(![1,2,3].includes(lastBeam))lastBeam=2;
function setBeam(level){
 beamLevel=level;if(level){lastBeam=level;writeValue('ashmoon.shafts.last',level)}
 writeValue('ashmoon.shafts',level);optionsText();pausedRender=false
}
let mistLevel=Number(readValue("ashmoon.fog")??1);
function mistToggle(){mistLevel=(mistLevel+1)%3;writeValue("ashmoon.fog",mistLevel);optionsText();pausedRender=false}
let selected=0,opts=[],isPad=false,prevButtons=[],rememberVol=.58,lastFrame=0,mouseActive=false,pausedRender=false;
let mouseGuard=false,mouseCut=false,chainHeld=false;
const keyNames={KeyJ:'light',KeyK:'heavy',KeyL:'guard',KeyQ:'ultimate',KeyE:'special',KeyG:'guard',KeyZ:'blink',KeyX:'tide',KeyC:'dawn',Space:'guard',ShiftLeft:'roll',ShiftRight:'roll'};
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
 opts=[...(mode==='menu'?$('menu'):$('sheet')).querySelectorAll('button')];
 opts.forEach((e,i)=>{e.onmouseenter=()=>{if(mouseActive&&i!==selected)select(i)}});
 select(0,false)
}
function select(n,sound=true){
 if(!opts.length)return;
 selected=(n+opts.length)%opts.length;
 opts.forEach((e,i)=>e.classList.toggle('sel',selected===i));
 if(mode!=='menu')opts[selected].scrollIntoView({block:'nearest'});if(sound)sfx('nav')
}
function labels(){
 $('audioBtn').innerHTML=key('M')+(volume?'声音 开':'声音 关');
 $('prompt').innerHTML=isPad?'方向键 选择　'+key('× / A')+'确认':key('↑ ↓')+'选择　'+key('Enter')+'确认';
 $('flaskKey').innerHTML=key(isPad?'△ / Y':'R')+'余烬';
 $('pauseTag').innerHTML=key(isPad?'Options':'Esc')+'暂停';
 $('hint').innerHTML=isPad?'左摇杆 移动　　R1 轻击　　R2 特殊技　↑ 终结技　　○ 翻滚　　L1 弹反　　△ 恢复':'WASD 移动　　 鼠标左键 轻击　　 E / 右键 特殊技　 Q 终结技　 空格 格挡 / 弹反　 Shift 翻滚　 R 恢复'
}
function uiMode(){
 pausedRender=false;mouseActive=false;mouseGuard=false;mouseCut=false;chainHeld=false;
 if(mode!=='play'){cutFx('rain');cutFx('sword')}
 if(mode!=='play'&&document.pointerLockElement)document.exitPointerLock();
 document.body.style.cursor=mode==='play'?'none':'default';
 $('home').hidden=mode!=='menu';$('hud').hidden=mode!=='play';$('modal').hidden=mode==='menu'||mode==='play';opts=[];
 $('horizon').hidden=mode!=='panorama';
 if(mode==='panorama'){$('modal').hidden=true;return}
 shadeOut=1;
 switch(mode){
  case 'menu':
   $('menu').innerHTML=(cachedKing?btn('继续旅程','openKing(true)'):'')+btn('踏入王国',cachedKing?"page('confirm')":"openKing()")+btn(cached?'继续试炼':'三王试炼','startGame(true)')+btn('雾海猎场',"page('hunts')")+btn('战斗指引',"page('help')")+btn('游戏设置',"page('settings')");
   break;
  case 'hunts':huntShelf();break;
  case 'report':huntPanel();break;
  case 'atlas':atlas();break;
  case 'camp':restPage();break;
  case 'confirm':
   panel('NEW JOURNEY','重启征途','<p>新征途会覆盖当前关卡存档。</p>'+btn('保留存档','backPage()')+btn('重新开始','openKing()'));break;
  case 'pause':
   if(hunt){panel('THE TIDAL OBSERVATORY',huntBook[hunt.i][0],'<p>'+huntBook[hunt.i][2]+'</p>'+btn('继续战斗','pauseToggle()')+btn('重试本场','retryHunt()')+btn('游戏设置',"page('settings')")+btn(hunt.owner?'返回余火':'另选首领','huntReturn()'));break}
   if(quest){
    panel('PAUSED',lands[zone][4],'<p>'+mission()+'　·　'+timeText(clock)+'</p>'+btn('继续旅程','pauseToggle()')+btn('战斗指引',"page('help')")+btn('游戏设置',"page('settings')")+btn('返回余火','retry()')+btn('返回主菜单','toMenu()'));break
   }
   panel('PAUSED','暂 停','<p>第 '+['一','二','三'][stage]+' 战　·　'+foes[stage].name+'</p>'+btn('继续战斗','pauseToggle()')+btn('战斗指引',"page('help')")+btn('游戏设置',"page('settings')")+btn('重试本场','retry()')+btn('返回主菜单','toMenu()'));break;
  case 'help':
   panel('THE ART OF COMBAT','战斗指引',
    '<p>在东西两岸击败守关者，收齐王印后北上。接敌自动锁定，探索时移动鼠标或右摇杆转向。</p>'+
    '<div id="helpgrid">'+[['进退 / 绕行','W S / A D','左摇杆'],['五段轻击','左键 / J','R1'],['翻滚','Shift + 方向','○ / B'],['特殊技','E / 鼠标右键','R2'],['终结技','Q','方向键 ↑'],['弹反 / 格挡','空格 / 中键 / L / G','L1'],['余烬回血','R','△ / Y'],['切换目标','T','方向键 →'],['踏影突进','Z','□ / X'],['潮生远斩','X','L2'],['长夜尽','C','R3'],['拾取 / 休息','R','× / A'],['舆图 / 传送','Tab','Select'],['环视','方向键','右摇杆']].map(v=>'<div><span>'+v[0]+'</span>'+v[1]+'　·　'+v[2]+'</div>').join('')+'</div>'+
    '<p><span class="gold">十字金光</span>亮起按空格，普攻中也能立刻架剑。按住格挡可减伤七成。敌人血条下的金条积满，靠近攻击即可处决。<br><span class="danger">红圈与地面潮印</span>无法弹反。随时按翻滚都能躲，空体力也行。极限翻滚后点轻击，可以免费追击「回锋」。<br>按住左键五连击，K 可接重击。体力达到 70 时，特殊技自动变为左右连扫和跃空砸地。<br>命中、弹反和极限翻滚积攒终结能量。满格后对锁定目标释放「万剑归潮」。<br>靠近余火休息并强化。陨落后返回原地可取回残烬，再次陨落会失去上次遗落的残烬。</p>'+btn('返回','backPage()'));break;
  case 'settings':
   panel('OPTIONS','游戏设置','<div id="options">'+[['画面精度','qual','setQuality()'],['丁达尔效应 <kbd>H</kbd>','shafts','setBeam((beamLevel+1)%4)'],['流雾浓度','mistLevel','mistToggle()'],['总音量','vol','setVol()'],['战斗音效','fxVol','adjustFx()'],['配乐','scoreVol','busLevel(0)'],['对白','voiceVol','busLevel(1)'],['难度','diff','setDifficulty()'],['终结技闪光','flashes','toggleInk()'],['显示模式','fs','fullscreen()']].map(([title,id,call])=>'<div><span>'+title+'</span><button id="'+id+'" onclick="'+call+'"></button></div>').join('')+'</div><p id="diffText"></p>'+btn('返回','backPage()'));optionsText();break;
  case 'death':
   if(quest){panel('THE TIDE RECEDES','烬 灭','<p>余火在'+lands[quest.at][4]+'等你。'+(quest.loss?'回到陨落处取回 '+quest.loss.n+' 残烬。':'')+'</p>'+btn('从余火重生','retry()')+btn('返回主菜单','toMenu()'),'death');break}
   panel('THE MOON FADES','烬 灭','<p>'+['看见十字金光就按一次弹反，出现「已架招」即可松手。','突进快要命中时，向侧面翻滚。','红圈出现后先等一拍，留体力躲开落击。'][stage]+'</p>'+btn('再战本场','retry()')+btn('返回主菜单','toMenu()'),'death');break;
  case 'gift':{
   let choices=gifts[stage].slice();
   if(bonus.includes('might'))choices[2]=gifts[0][0];
   panel('ECHOES OF THE FALLEN','余烬赐福','<p>选取一项赐福，带入接下来的战斗。生命和余烬将补满。</p><div id="giftRow">'+choices.map(([id,s,title,desc])=>'<button onclick="choose(\''+id+'\')"><i>'+s+'</i><b>'+title+'</b>'+desc+'</button>').join('')+'</div><p>下一战　·　'+foes[stage+1].name+'</p>');break
  }
  case 'victory':
   if(quest){panel('WHEN THE TIDE RETURNS','破 晓','<p>海水第一次退到了钟楼以下。<br>在那座曾经沉没的城里，一扇接一扇的窗亮了起来。</p><div id="stats">'+[['旅途',timeText(clock)],['弹反',stats.parries],['处决',stats.ripostes],['探索',quest.seen.length+' / 16'],['陨落',respawns]].map(v=>'<div>'+v[0]+'<b>'+v[1]+'</b></div>').join('')+'</div>'+btn('继续探索','resumeTour()')+btn('返回主菜单','toMenu()'));break}
   panel('DAWN RETURNS','月华归来','<p>最后一顶王冠沉入水中。<br>很久以后，山谷里的人又看见了月亮。</p><div id="stats">'+[['征途用时',timeText(clock)],['完美弹反',stats.parries],['处决',stats.ripostes],['陨落',respawns]].map(v=>'<div>'+v[0]+'<b>'+v[1]+'</b></div>').join('')+'</div>'+btn('下一周目','startGame(false,true)')+btn('返回主菜单','toMenu()'));break
 }
 labels();menuOptions();updateHud()
}
function page(name){prevMode=mode;mode=name;uiMode()}
function backPage(){mode=prevMode;uiMode()}
function optionsText(){
 if(mode!=='settings')return;
 $('qual').textContent='‹　'+['流畅','精细','极致'][quality]+'　›';
 $('fxVol').textContent='‹　'+Math.round(fxVol*100)+'%　›';
 $('scoreVol').textContent='‹　'+Math.round(scoreVol*100)+'%　›';
 $('voiceVol').textContent='‹　'+Math.round(voiceVol*100)+'%　›';
 $('shafts').textContent='‹　'+beamLabels[beamLevel]+'　›';
 $('mistLevel').textContent='‹　'+['薄雾','标准','浓雾'][mistLevel]+'　›';
 $('vol').textContent='‹　'+Math.round(volume*100)+'%　›';
 $('diff').textContent=standard?'‹　苦战　›':'‹　旅人　›';
 $('diffText').textContent=standard?'高速连击与多敌围攻。用弹反攒能量，红圈翻滚躲开。':'敌人蓄力更久，受到的伤害更低。';
 $('flashes').textContent=subtleInk?'‹　柔和　›':'‹　黑白闪　›';
 $('fs').textContent=document.fullscreenElement?'退出全屏':'进入全屏'
}
function setQuality(){quality=(quality+1)%3;writeValue('ashmoon.q',quality);optionsText();pausedRender=false}
function setVol(){audioStart();volumeTo((Math.round(volume*5)+1)%6/5);sfx('nav');optionsText();labels()}
function toggleSound(){audioStart();if(volume){rememberVol=volume;volumeTo(0)}else{volumeTo(rememberVol);sfx('nav')}optionsText();labels()}
function setDifficulty(){standard=!standard;writeValue('ashmoon.std',standard?'1':'0');if(cached){cached.standard=standard;writeValue(saveKey,JSON.stringify(cached))}optionsText()}
function fullscreen(){
 if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});else document.documentElement.requestFullscreen().catch(()=>{})
}
document.addEventListener('fullscreenchange',optionsText);
function updateHud(){
 if(mode!=='play')return;
 updateBattleHUD();
 for(let [id,v] of [['pFill',P.hp/P.maxhp],['pGhost',P.ghost/P.maxhp],['sFill',P.st/100],['eFill',B.hp/B.maxhp],['eGhost',B.ghost/B.maxhp],['post',B.post/poise(B)]])$(id).style.transform='scaleX('+clamp(v)+')';
 let text=(B.label||foes[stage].name)+(B.phase?B.skin==='abyss'?'　·　逆潮':'　·　永夜':'')+(streak?'　⁺'+streak:'');
 if($('bossName').textContent!==text)$('bossName').textContent=text;
 let count=P.pots+':'+bonus.length;
 if($('drops').dataset.count!==count){$('drops').dataset.count=count;$('drops').innerHTML=Array.from({length:bonus.includes('flask')?4:3},(_,i)=>'<i class="'+(i>=P.pots?'empty':'')+'"></i>').join('')}
 $('stageTitle').hidden=opening<=0;
 if(opening>0){
  $('stageTitle').style.opacity=clamp(opening*1.391);$('stageTitle').innerHTML=hunt?'<small>雾 海 猎 场</small>'+huntBook[hunt.i][1]:'<small>TRIAL　'+['I','II','III'][stage]+'</small>'+foes[stage].title
 }
 $('hint').style.opacity=stage===0?clamp(guideT):0;
 $('toast').textContent=noticeT>0?notice:'';
 $('toast').style.opacity=clamp(noticeT*4);
 renderHUD();
 let attacker=warningFoe(),warn=attacker.act==='strike'&&attacker.t<attacker.wind&&closing===0&&!rain;
 let red=warn&&attacker.unblock;
 let parry=goldCue(attacker);
 $('tele').hidden=!red&&!parry;
 if(red||parry){
  $('tele').className=red?'danger':covered(attacker)?'ready':'gold';
  $('tele').textContent=red?(attacker.t>attacker.wind-.34?(isPad?'危　·　翻滚':'Shift　翻滚'):'危　·　不可弹反'):covered(attacker)?'已架招':(isPad?'L1':'空格')+'　弹反'
 }
}
function navBack(){
 if(mode==='report'){huntReturn();return}
 if(mode==='hunts'){backPage();return}
 if(mode==='panorama'){overflight();return}
 if(mode==='atlas'){survey();return}if(mode==='camp'){resumeTour();return}
 if(mode==='pause'||mode==='play')pauseToggle();else if(['help','settings','confirm'].includes(mode))backPage()
}
function confirmAction(){if(opts[selected]){audioStart();opts[selected].click()}}
function usePad(b){if(b!==isPad){isPad=b;labels()}}
addEventListener('keydown',e=>{
 if(!window.ready||e.ctrlKey||e.altKey||e.metaKey)return;
 if(['Space','ArrowLeft','ArrowRight','ArrowUp','ArrowDown','Enter','Tab'].includes(e.code))e.preventDefault();
 if(e.repeat)return;
 audioStart();usePad(false);mouseActive=false;
 let n=e.code;keys[n]=true;
 if(n==='KeyH'&&['play','menu','panorama','settings'].includes(mode)){setBeam(beamLevel?0:lastBeam);return}
 if(mode==='panorama'){if(n==='Space'||n==='Enter')nextVista();else if(n==='Escape'||n==='Tab')overflight();return}
 if(n==='Tab'&&quest&&['play','atlas','camp'].includes(mode)){survey();return}
 if(n==='KeyR'&&mode==='play'){if(nearby())interact();else push('heal');return}
 if(n==='KeyT'&&mode==='play'){cycleTarget();return}
 if(n==='KeyV'&&quest&&mode==='play'){
  if(document.pointerLockElement)document.exitPointerLock();
  else if(canvas.requestPointerLock)canvas.requestPointerLock()?.catch(()=>note('请用方向键调整镜头'));
  return
 }
 if(n==='KeyF'){fullscreen();return}
 if(n==='KeyM'){toggleSound();return}
 if(n==='Escape'||n==='KeyP'){navBack();return}
 if(mode==='play'){if(keyNames[n])push(keyNames[n]);return}
 if(['ArrowUp','ArrowLeft','KeyW','KeyA'].includes(n))select(selected-1);
 if(['ArrowDown','ArrowRight','KeyS','KeyD','Tab'].includes(n))select(selected+1);
 if(n==='Enter'||n==='Space')confirmAction()
});
addEventListener('keyup',e=>{keys[e.code]=false});
addEventListener('mousemove',e=>{mouseActive=true;
 if(roaming()&&mode==='play'&&!isPad&&e.target===canvas){
  freeYaw-=clamp(e.movementX,-55,55)*.0041;look=clamp(look-clamp(e.movementY,-50,50)*.0028,-.72,.22)
 }
});
addEventListener('contextmenu',e=>e.preventDefault());
addEventListener('pointerup',e=>{if(e.button===0)mouseCut=false;if(e.button===1)mouseGuard=false});
addEventListener('pointerdown',e=>{if(!window.ready)return;audioStart();usePad(false);if(e.target===canvas&&mode==='play'){e.preventDefault();if(e.button===0)mouseCut=true;if(e.button===1)mouseGuard=true;push(e.button===2?'special':e.button===1?'guard':'light')}});
addEventListener('blur',()=>{keys={};stick=[0,0];if(mode==='play'&&!closing)pauseToggle()});
addEventListener('resize',()=>{pausedRender=false});
function gamepad(){
 let pad;try{pad=Array.from(navigator.getGamepads?.()||[]).find(v=>v&&v.connected)}catch{return}
 if(!pad){axisR=[0,0];stick=[0,0];prevButtons=[];return}
 axisR=[pad.axes[2]||0,pad.axes[3]||0].map(v=>abs(v)>.19?v:0);let x=pad.axes[0]||0,y=-(pad.axes[1]||0);
 stick=hypot(x,y)>.213?[x,y]:[0,0];
 if(stick[0]||stick[1])usePad(true);
 let now=pad.buttons.map(v=>v.pressed||v.value>.479);
 now[20]=y>.681;now[21]=y<-.681;now[22]=x<-.681;now[23]=x>.681;
 for(let i=0;i<now.length;i++)if(now[i]&&!prevButtons[i]){
  usePad(true);audioStart();
  if(i===9){navBack();continue}
  if(mode==='panorama'){if(i===0)nextVista();else if(i===1||i===8)overflight();continue}
  if(quest&&(i===8||i===17)){survey();continue}
  if(mode==='play'&&i===0){interact();continue}
  if(mode==='play'&&i===15){cycleTarget();continue}
  if(mode==='play'){let k={2:'blink',6:'tide',11:'dawn',1:'roll',3:'heal',4:'guard',5:'light',7:'special',12:'ultimate'}[i];if(k)push(k)}
  else if([12,14,20,22].includes(i))select(selected-1);
  else if([13,15,21,23].includes(i))select(selected+1);
  else if(i===0)confirmAction();else if(i===1)navBack()
 }
 prevButtons=now
}
function frame(ms){
 let dt=lastFrame?clamp((ms-lastFrame)/1000,0,.088):1/60;lastFrame=ms;
 gamepad();music();
 if(mode==='panorama'){elapsed+=dt;skyView(dt);render();requestAnimationFrame(frame);return}
 if(!pausedRender||mode==='menu'||mode==='play'){
  let steps=Math.ceil(dt*100);
  for(let i=0;i<steps;i++)tick(dt/steps);
  render();updateHud();
  pausedRender=mode!=='play'&&mode!=='menu'
 }
 requestAnimationFrame(frame)
}
async function boot(){
 try{
  if(readValue('ashmoon.q')!==null)quality=clamp(+readValue('ashmoon.q'),0,2);
  scoreVol=clamp(+(readValue('ashmoon.score')??1));voiceVol=clamp(+(readValue('ashmoon.dialog')??1));
  if(readValue('ashmoon.vol')!==null)volume=clamp(+readValue('ashmoon.vol'));
  standard=readValue('ashmoon.std')!=='0';
  await initEngine();spawn(2,true);cameraStep(0,true);uiMode();render();
  window.ready=true;$('loading').hidden=true;requestAnimationFrame(frame)
 }catch(e){$('status').textContent='未能进入遗迹。'+e.message;console.error(e)}
}
boot()

