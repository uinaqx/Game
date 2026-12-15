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
function huntShelf(){
 let row=huntBook.map(([name,where,txt,c],i)=>{
  let t=Number(readValue(huntKey(i)));
  return '<button style="--tone:'+c+'" onclick="audioStart();startHunt('+i+')"><svg viewBox="-30 -30 60 60" fill="none" stroke="currentColor"><circle r="26" opacity=".35"/><path d="M0 -29L29 0L0 29L-29 0Z" opacity=".48"/><path stroke-width="1.55" d="'+huntBadge[i]+'"/></svg><span><strong>'+name+'</strong><small>'+txt+'</small></span><em>'+(t?timeText(t):'未讨伐')+'</em></button>'
 }).join('');
 panel('THE TIDAL OBSERVATORY','雾海猎场','<div id="tides">'+row+'</div><p>'+(standard?'苦战':'旅人')+'　·　单独计时，王国与三王试炼进度不变</p>'+btn('返回','backPage()'))
}
function startHunt(i,camp=false){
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
 bonus=owner?owner.bonus.slice():[];mode='play';spawn(i===3?0:i);
 if(i===3){
  B=actor('abyss',[0,0,-3.47],PI,1.55,standard?1320:910,emerald);
  B.label=huntBook[i][0];B.wait=.185;actorList=[P,B];pose(B,false);
  if(owner){P.maxhp=P.hp=P.ghost=110+owner.level*14;P.pots=owner.taken.includes(5)?4:3}
 }
 cameraStep(0,true);sfx('bell');uiMode()
}
function huntOver(){
 hunt.won=P.hp>0;
 if(hunt.won){
  let old=Number(readValue(huntKey(hunt.i)));
  hunt.record=!hunt.owner&&(!old||clock<old);
  if(hunt.record)writeValue(huntKey(hunt.i),clock.toFixed(3));
  if(hunt.owner&&!hunt.owner.tide){
   hunt.reward=380;hunt.owner.souls+=hunt.reward;hunt.owner.tide=true;
   cachedKing=JSON.parse(JSON.stringify(hunt.owner));writeValue(kingKey,JSON.stringify(cachedKing))
  }
 }
 mode='report';uiMode()
}
function huntReturn(){
 let owner=hunt.owner;hunt=null;stopVoice();
 if(owner){
  cachedKing=owner;openKing(true);P.pos=plus(camp(zone),[0,0,1.75]);pose(P,false);cameraStep(0,true);
  mode='camp';uiMode()
 }else{toMenu();page('hunts')}
}
function huntPanel(){
 let {won,i,owner,record,reward}=hunt;
 let info=won?(reward?'获得 380 残烬。还潮已生效，今后每瓶余烬额外恢复 16 点生命。':record?'刷新了本场最快纪录。':'潮声渐远，海面恢复了平静。'):huntBook[i][2];
 panel(huntBook[i][0],won?'讨 伐 成 功':'烬 灭','<p>'+info+'</p><div id="stats">'+[['耗时',timeText(clock)],['弹反',stats.parries],['处决',stats.ripostes],['闪避',stats.dodges]].map(([t,v])=>'<div>'+t+'<b>'+v+'</b></div>').join('')+'</div>'+btn('再战本场','retryHunt()')+btn(owner?'返回余火':'另选首领','huntReturn()'),won?'':'death')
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

