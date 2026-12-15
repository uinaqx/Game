// The guide reads the chart and the combat state. It never writes a map pin,
// turns the camera or moves the player. Only the active card incurs HUD work.
const {toggleCompass,closeCompass,compassHUD,compassArrival,compassAim,compassLight}=(()=>{
 let card=null,journey=null,landing=null,goal=null,progress='',route=[],origin=-1;
 const needle='<svg aria-hidden="true" viewBox="-32 -32 64 64"><g fill="none" stroke="currentColor">'+
  '<circle r="26" stroke-width=".8"/><circle r="23" stroke-width="2" stroke-dasharray=".83 3.18"/>'+
  '<path d="M0-31v11M31 0H20M0 31V20M-31 0h11M-19-19l5 5M19-19l-5 5M19 19l-5-5M-19 19l5-5"/>'+
  '</g><g id="routeNeedle"><path fill="#ff9f59" d="M0-22 8 6 0 2-8 6Z"/><path fill="#ffe392" d="M0-22V2L-8 6Z"/>'+
  '<path fill="#faf1d4" d="M0 20 4 7 0 5-4 7Z"/><circle r="2" fill="#94321b"/></g>'+
  '<path id="routeCheck" d="M-12 1-4 9 13-11" fill="none" stroke="#9bedd1" stroke-width="4"/></svg>';
 function create(){
  const node=document.createElement('aside');
  node.id='wayfinder';node.setAttribute('aria-label','目标指引');
  node.innerHTML='<header><strong id="routeLeaf"></strong><b id="routePlace"></b><small><kbd id="routeKeyCap"></kbd> 收起</small></header>'+
   '<div id="routeOrder" role="status"></div><footer>'+needle+'<div><b id="routeStop"></b><span id="routeHeading"></span></div></footer>';
  $('hud').append(node);
  return node
 }
 function closeCompass(){
  if(!card||card.hidden)return;
  card.hidden=true;$('hud').classList.remove('guiding');
  goal=null;navTime=0
 }
 function toggleCompass(){
  if(mode!=='play')return;
  if(card&&!card.hidden)closeCompass();
  else{
   card??=create();card.hidden=false;$('hud').classList.add('guiding');
   navTime=0;compassHUD()
  }
  sfx('nav')
 }
 // Reaching a marked island clears its map pin. Keep the final few metres to
 // the quest giver, relic or bell even across the island's entry cutscene.
 function compassArrival(i){
  const n=letters.findIndex((a,n)=>!completeLetter(n)&&(a.isle===i||quest.vows[n]===1&&a.get.includes(i)));
  landing={journey:quest,i,n};goal=null
 }
 function localTask(i){
  if(bellSongs[i]&&!quest.chimes.includes(i))return [bellSpot(i),'听钟','照着旋律敲响分钟'];
  if(refractions[i]&&!quest.prisms.includes(i))return [bellSpot(i),'折光引路','转动金镜，点亮镜灯'];
  if(chartRelics[i]&&!quest.taken.includes(i))return [loot(i),'拾取遗物','取走'+chartRelics[i]];
  if(i===13&&held(13))return [centre(i),'重听王钟','在王座前重听王钟'];
  if(i===47&&held(47))return [centre(i),'重写收据','到案前写下收据'];
  if(i===31&&!quest.writ)return [npcSpot(i),'交谈 · 小满','找到沈小满，取回新户册'];
  if(inhabitants[i]&&letters.some((a,n)=>a.isle===i&&!completeLetter(n))){
   const name=inhabitants[i][1];
   return [npcSpot(i),'交谈 · '+name,'找到'+name+'交谈']
  }
 }
 const directives={
  1:'穿过朱门，沿长桥向北走',4:'击败白鹿凛，取回雾阶印',8:'击败翼龙弦，取回赤绡印',
  13:'登上王座，击败蚀日之王',20:'击败巨蟹铎，取回半张通行符',27:'击败书狐缄，取回半张通行符',
  30:'击败天鸾，打开鲸路',32:'从听雨廊向东，潜入索海',36:'击败锦鲤绡，取回证词',43:'击败玄龟拓，取回证词',47:'进入档案馆，面见司契人'
 };
 function destination(i,leaf){
  const task=localTask(i);
  const order=task?.[2]||(!held(i)&&directives[i])||'沿金色路标抵达此岛';
  if(leaf==='标记'&&!task&&inhabitants[i]&&!directives[i]){
   const name=inhabitants[i][1];
   return {i,leaf,order:'拜访'+name,task:[npcSpot(i),'交谈 · '+name]}
  }
  return {i,leaf,order,task}
 }
 function letter(n){
  const a=letters[n],i=quest.vows[n]===1?a.get.find(i=>!quest.taken.includes(i))??a.isle:a.isle;
  const mark=destination(i,'委托');
  if(i!==a.isle)mark.order='为'+a.giver+'取回'+chartRelics[i];
  else if(quest.vows[n]===1)mark.order='回去答复'+a.giver;
  return mark
 }
 function choose(){
  if(lands[quest.pin]){landing=null;return destination(quest.pin,'标记')}
  if(landing?.journey===quest){
   const {i,n}=landing;
   if(n>=0&&!completeLetter(n)&&(quest.vows[n]===1||zone===i))return letter(n);
   if(i===zone&&localTask(i))return destination(i,'标记');
   landing=null
  }
  const dive=nextDive();
  if(zone>=32&&dive>=0)return destination(dive,'索海');
  if(held(13)&&(!quest.endings.length||trueDoor()&&!quest.endings.includes('chorus'))){
   if(zone===13)return destination(13,'王钟');
   const i=quest.fires.includes(zone)?zone:quest.at;
   return {i,leaf:'王钟',order:'在余火选择「重听王钟」',task:[camp(i),'在余火旁休息']}
  }
  let i=defaultGoal();
  if(!lands[i]&&!held(13))i=seals()===2?13:held(4)?8:4;
  if(!lands[i]&&held(13)&&!trueDoor()){
   i=!quest.writ?(!held(20)?20:!held(27)?27:!held(30)?30:31):[19,22,26].find(i=>!quest.chimes.includes(i))
  }
  if(lands[i])return destination(i,i>=32?'索海':i>=16?'鲸路':'主线');
  const n=quest.vows.indexOf(1);
  if(n>=0)return letter(n);
  const missing=quest.vows.indexOf(0);
  if(missing>=0)return letter(missing);
  const relic=Object.keys(chartRelics).map(Number).find(k=>!quest.taken.includes(k));
  if(relic!==undefined)return destination(relic,'遗物');
  const paper=lands.findIndex((_,k)=>!quest.papers.includes(k));
  if(paper>=0)return {i:paper,leaf:'手札',order:'循蓝光收集散落的手札',task:[scrollSpot(paper),'拾取手札']};
  return {i:quest.at,leaf:'余韵',order:'旅程已成，可回余火重温结局',task:[camp(quest.at),'在余火旁休息']}
 }
 // Keep the selected story thread stable when a route crosses another sea.
 // Re-run graph search only on progress changes or entering the next span.
 function plan(){
  const key=[quest.pin,quest.seen.includes(1),quest.seen.includes(32),quest.cleared.length,quest.endings.length,quest.writ,quest.testaments.length,
   quest.chimes.length,quest.prisms.length,quest.taken.length,quest.papers.length,...quest.vows,held(13)&&quest.at].join('.');
  if(journey!==quest||!goal||progress!==key){
   journey=quest;goal=choose();progress=key;origin=-1
  }
  if(origin!==zone){route=routeBetween(zone,goal.i);origin=zone}
  return goal
 }
 function compassAim(){
  if(!card||card.hidden||!roaming()||mode!=='play')return null;
  const {i,task}=plan();
  if(!route.length)return null;
  const aim=trailAim(route);
  if(aim){
   // Keep aiming at the island centre until landfall. The displayed
   // distance, however, ends at the shore, where the next turn begins.
   return {...aim,distance:max(1,aim.distance-lands[aim.id][3]+.9)}
  }
  const point=task?.[0]||centre(i);
  return {id:i,point,distance:rangeXZ(P.pos,point),local:true,label:task?.[1]||lands[i][4]}
 }
 function combat(){
  if(drill)return ['习武',drill.i<0?'自由对练':studies[drill.i][0],drill.i<0?'自由练习，暂停可换对手':studyHint(drill.i,true)];
  if(hunt?.eclipse)return ['异相',eclipseRoster[hunt.i][0],eclipseRoster[hunt.i][1]];
  if(hunt)return ['猎场',huntBook[hunt.i][0],huntBook[hunt.i][2]];
  if(expedition?.current){
   const x=expedition.current;
   return ['远征','第 '+(expedition.turn+1)+' 潮',x.name+' · '+penalties[x.curse][0]+'。'+(x.curse?penalties[x.curse][1]:'击败此处守敌。')]
  }
  if(!quest)return ['试炼','第 '+(stage+1)+' 战',huntBook[stage][2]];
  const remaining=enemies().length;
  if(!remaining||closing)return ['战局',bridge?.name||lands[zone][4],P.hp?'此战告捷，稍候继续赶路':'回到余火，再行挑战'];
  if(bridge)return ['过桥',bridge.name,'击败拦路巡队，剩余 '+remaining+' 人'];
  if(B.named)return ['首领',lands[zone][4],zone===47?'击败司契人，重开卷宗':directives[zone]||'击败'+B.label];
  return ['迎战',lands[zone][4],'清除岛上守敌，剩余 '+remaining+' 名']
 }
 function compassHUD(){
  if(!card||card.hidden||mode!=='play')return;
  const travel=roaming(),aim=travel?compassAim():null;
  const [leaf,place,order]=travel?[goal.leaf,lands[goal.i][4],goal.order]:combat();
  textIfChanged($('routeKeyCap'),isPad?'↑':bound('KeyT'));
  textIfChanged($('routeLeaf'),leaf);textIfChanged($('routePlace'),place);textIfChanged($('routeOrder'),order);
  if(card.dataset.mode!==(travel?'road':'fight'))card.dataset.mode=travel?'road':'fight';
  if(!travel){
   textIfChanged($('routeStop'),'');textIfChanged($('routeHeading'),'');return
  }
  const ready=!!(aim?.local&&goal.task&&nearby()===goal.task[1]);
  card.classList.toggle('arrived',ready);
  if(!aim){
   textIfChanged($('routeStop'),'道路封锁');textIfChanged($('routeHeading'),chartBlock(goal.i));return
  }
  if(ready){
   textIfChanged($('routeStop'),'按 '+(isPad?'A':bound('KeyR'))+'　'+goal.task[1]);
   textIfChanged($('routeHeading'),'已到达');return
  }
  const angle=-turn(camera.yaw,atan2(P.pos[0]-aim.point[0],P.pos[2]-aim.point[2]));
  const sign=angle<0?'左':'右',a=abs(angle),side=a<.19?'正前方':a<1.16?sign+'前方':a<1.98?sign+'侧':a<2.82?sign+'后方':'身后';
  const step=aim.local?aim.label:aim.id===zone?'上岸 · '+lands[zone][4]:
   aim.id===goal.i&&watches.some(w=>!quest.patrols.includes(w.n)&&
    (w.road.i===zone&&w.road.j===aim.id||w.road.j===zone&&w.road.i===aim.id))?'过桥 · 前有巡队':'下一站 · '+lands[aim.id][4];
  textIfChanged($('routeStop'),step);
  textIfChanged($('routeHeading'),side+'　'+Math.round(aim.distance)+' 米');
  $('routeNeedle').style.transform='rotate('+angle.toFixed(3)+'rad)'
 }
 // Leave a short trail of gold strokes at foot level, following the slope of
 // the actual bridge. All strokes share the existing additive FX draw.
 function compassLight(){
  const aim=compassAim();
  if(!aim||aim.local&&goal.task&&nearby()===goal.task[1])return;
  const [x,,z]=P.pos,dx=aim.point[0]-x,dz=aim.point[2]-z,d=hypot(dx,dz);
  if(d<1.5)return;
  const u=dx/d,v=dz/d,hub=lands[zone];
  for(let n=0;n<4;n++){
   const offset=2.65+3.48*n;
   if(offset>d-.1)break;
   const px=x+u*offset,pz=z+v*offset;
   let y=hub[1];
   if(hypot(px-hub[0],pz-hub[2])>hub[3]-.82){
    for(const road of roads){
     if(road.i!==zone&&road.j!==zone)continue;
     const ax=px-road.a[0],az=pz-road.a[2],along=ax*road.v[0]+az*road.v[2];
     if(along<road.lo-1||abs(ax*road.v[2]-az*road.v[0])>roadHalfWidth+.2)continue;
     y=mix(road.a[1],road.b[1],clamp((along-road.lo)/(road.hi-road.lo)));break
    }
   }
   const tip=[px,y+.41,pz],base=[px-.54*u,y+.22,pz-.54*v];
   for(const w of [-.77,.77]){
    const wing=[base[0]-v*w,base[1],base[2]+u*w];
    ribbon(wing,tip,plus(tip,[-.29*u,-.11,-.29*v]),wing,amber,2.15,1.66)
   }
   glow(tip,.41,sunGold,.82)
  }
 }
 return {toggleCompass,closeCompass,compassHUD,compassArrival,compassAim,compassLight}
})();
