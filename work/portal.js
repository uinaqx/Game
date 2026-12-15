// Menu artwork is the live harbour. The same geometry, light and cloth are used in play.
const skyGlyphs={
 journey:'M5 28h26M9 24l-3-9 8 4 4-12 4 12 8-4-3 9H9ZM18 4v1M4.5 10v3m-1.5-1.5h3M31 7v4m-2-2h4',
 horizon:'M3 26q4-4 8 0t8 0 8 0q3 3 6 1M7 31q3-2 6 0t6 0 6 0M10 21 19 6v15H10Zm12-12 6 12h-6M6 7v5M3.5 9.5h5',
 swift:'M3 7l16 7 6-5 8 2-9 7-5 7-8 5 3-9-8-8 9 3L3 7ZM16 5l5 5M26 23h6m-9 4h5',
 hunt:'M5 16A13 13 0 0 1 16 5M20 5a13 13 0 0 1 11 11M31 20a13 13 0 0 1-11 11M16 31A13 13 0 0 1 5 20M18 3v6m0 18v6M3 18h6m18 0h6M12 18l6-6 6 6-6 6Z',
 trial:'M5 5 9 6l15 15-3 3L6 9ZM18 27l9-9M25 25l6 6m-3 0 3-3M20 12l7-6 4-1-1 4-6 6M9 18l9 9M11 25l-6 6m0-3 3 3',
 dojo:'M4 12q9-2 14-8 5 6 14 8H4ZM6 17h24M9 17v12m18-12v12M5 30h26M15 30v-8h6v8',
 library:'M18 10q-6-5-14-3v21q7-2 14 2 7-4 14-2V7q-8-2-14 3Zm0 0v19M8.5 13q3 0 5 1.2m-5 4q3 0 5 1.2M23 14l5-1',
 tune:'M4 9h4m6 0h18M4 18h18m6 0h4M4 27h9m6 0h13M14 9a3 3 0 1 0-6 0 3 3 0 1 0 6 0Zm14 9a3 3 0 1 0-6 0 3 3 0 1 0 6 0Zm-9 9a3 3 0 1 0-6 0 3 3 0 1 0 6 0Z',
 save:'M6 13h24v16H6ZM4 7h28v6H4Zm10 11h8',
 help:'M32 18a14 14 0 1 0-28 0 14 14 0 1 0 28 0Zm-19.2-4.5c0-6.3 10.4-6.7 10.4-.4 0 4.6-5.2 4-5.2 8M18 26v.1',
 sound:'M4 14h5l8-7v22l-8-7H4ZM22 12q5 6 0 12M26.5 7q10 11 0 22',
 mute:'M4 14h5l8-7v22l-8-7H4ZM23 14l8 8m0-8-8 8',
 full:'M5 14V6h9M5 22v8h9m8 0h9v-8m0-8V6h-9',
 exit:'M18 4v13M12 8a12 12 0 1 0 12 0',
 next:'M12 8l10 10-10 10',
 chevron:'M8 14l10 9 10-9'
};
function skyIcon(name,more=''){
 return '<svg aria-hidden="true" viewBox="0 0 36 36" class="skyGlyph '+more+'" fill="none" stroke="currentColor" stroke-width="2.39" stroke-linecap="round" stroke-linejoin="round"><path d="'+skyGlyphs[name]+'"/></svg>'
}
function homeUtility(id,icon,hint){
 const el=$(id);el.innerHTML=skyIcon(icon);
 el.setAttribute('aria-label',hint);el.dataset.note=hint
}
function paintPortal(){
 const listing=[
  [cachedKing?'继续旅程':'踏入王国',cachedKing?'embark(true)':'embark()','journey'],
  ['归潮远征',"page('voyage')",'horizon'],
  ['飞鸦急递',"page('courier')",'swift'],
  ['雾海猎场',"page('hunts')",'hunt'],
  [cached?'继续试炼':'三王试炼','startGame(true)','trial'],
  ['习武场',"page('classroom')",'dojo'],
  ['藏卷阁','openGallery()','library'],
  ['旅程存档',"pendingSlot=saveSlot;page('slots')",'save'],
  ['游戏设置',"page('settings')",'tune']
 ];
 const row=([name,action,icon],i)=>'<button onclick="audioStart();'+action+'" style="--delay:'+(.08+i*.029).toFixed(3)+'s">'+skyIcon(icon)+'<span>'+name+'</span>'+skyIcon('next','slip')+'</button>';
 $('menu').innerHTML='<i class="currentWind"></i>'+listing.slice(0,6).map(row).join('');
 $('harborDock').innerHTML=listing.slice(6).map(row).join('');
 homeUtility('guideHome','help','战斗指引');
 homeUtility('fillHome','full','全屏 · F');homeUtility('homeExit','exit','退出游戏');
 updatePortalSound()
}
function updatePortalSound(){homeUtility('audioBtn',volume?'sound':'mute',volume?'静音 · M':'开启声音 · M')}
function selectPortal(i){
 $('menu').style.setProperty('--index',String(min(5,i)));
 $('menu').classList.toggle('loose',i>=6);
 textIfChanged($('prompt'),opts[i]?.dataset.note||'')
}
// A moving camera can be disabled without changing the combat camera or the simulation.
const systemMotion=matchMedia('(prefers-reduced-motion: reduce)');
let portalX=0,portalY=0;
addEventListener('pointermove',event=>{
 if(mode!=='menu')return;
 portalX=event.clientX/innerWidth-.5;portalY=event.clientY/innerHeight-.5
},{passive:true});
function harborView(dt,hard){
 const still=systemMotion.matches||document.body.dataset.motion==='low';
 const t=still?0:menuTime;
 const wide=clamp((aspect-1.778)*.9),tight=clamp((1.72-aspect)*2);
 const targetX=-.659+.153*tight-.29*wide;
 const drift=still?0:.055*sin(t*.243)+.069*portalX;
 const d=2.448+.074*sin(t*.296);
 const loc=P.pos,aim=[targetX,1.649+.014*sin(t*.367),0];
 const c=focusPoint(plus(loc,[-.421+drift,1.153+.017*sin(t*.45)+(still?0:.039*portalY),d]),plus(loc,aim),.274,-.027+.008*sin(t*.437));
 if(hard||still||!camera||!camera.portal)return {...c,portal:true};
 const a=1-exp(-dt*5.75);
 return {...c,portal:true,p:between(camera.p,c.p,a),yaw:mix(camera.yaw,c.yaw,a),pitch:mix(camera.pitch,c.pitch,a)}
}
// Menus reached during a journey share the player's current location and the same
// plate names used by the chart. Trial combats use the corresponding mask instead.
function journeyPause(){
 const place=quest?stationPrint[zone]:'beast'+stage;
 const title=quest?lands[zone][4]:foes[stage].name;
 const label=quest?'第 '+['一','二','三'][saveSlot]+' 卷 · '+(zone>=32?'索海':zone>=16?'沉鲸列岛':'沉钟王国'):(standard?'苦战':'旅人')+' · 第 '+(streak+1)+' 周目 · 第 '+['一','二','三'][stage]+' 战';
 const back=quest?btn('继续旅程','pauseToggle()'):btn('继续战斗','pauseToggle()');
 const extra=quest?btn('旅人手记','openBook()')+btn('备份旅程','exportProgress()')+btn('返回余火','retry()'):btn('重试本场','retry()')+btn('重开试炼',"page('trialReset')");
 $('sheet').innerHTML='<div id="restScroll"><aside>'+printImage(place)+'<div><span>'+label+'</span><h2>'+title+'</h2><p>'+
  (quest?mission():[ '听见蹄声，等白鹿踏实落地。','认准影子落下的位置。','给最后一记追击留出体力。'][stage])+'</p>'+
  '<footer><span>用时　'+timeText(clock)+'</span><span>'+(quest?'残烬　'+quest.souls:'弹反　'+stats.parries)+'</span></footer></div></aside>'+
  '<section><h2>暂停</h2><div class="rule"></div><nav id="restLinks">'+back+btn('战斗指引',"page(\'help\')")+btn('游戏设置',"page(\'settings\')")+extra+btn('返回主菜单','toMenu()')+
  '</nav><small>游玩时按住 '+deviceKey('F1','LS')+' 查看操作</small></section></div>'
}
function trialGifts(){
 const choices=gifts[stage].slice();
 if(bonus.includes('might'))choices[2]=gifts[0][0];
 const glyph={life:'camp',might:'blade',wind:'waves',flask:'dawn',echo:'bell'};
 panel('三 王 试 炼','余烬赐福','<p>选择一项赐福。下一战开始时，生命与余烬会补满。</p><div id="giftRow">'+
 choices.map(([id,,title,desc])=>'<button onclick="choose(\''+id+'\')"><i>'+stamp(glyph[id])+'</i><b>'+title+'</b><small>'+desc+'</small></button>').join('')+'</div><p>下一战　·　'+foes[stage+1].name+'</p>')
}
