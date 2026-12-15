// A first journey can begin at the north bridge or among the southern shoals.
// The roster, unlike the locked enemy, stays the same throughout a group fight.
let firstFightPack=null,firstFight=null,firstFightPanel=null;
function canReviewFight(){
 return !!(quest?.narrative&&duel&&!closing&&!rain&&P.hp>0)
}
function firstFightLive(){
 return !!(firstFight&&firstFightPack===roster&&canReviewFight()&&(tutorialOn||firstFight.manual))
}
function firstFightBegin(manual=false){
 firstFightPack=roster;firstFight=null;
 if(!canReviewFight())return;
 const taught=readValue('ashmoon.taught');
 if(!manual&&(!tutorialOn||taught==='1'||taught!=='0'&&
    (quest.cycle||quest.cleared.length||quest.patrols.length)))return;
 firstFight={manual,step:0,age:0,time:0,hits:stats.hits,parries:stats.parries,
  stance:P.stance,finals:stats.finals||0,guarded:false,swapped:false,spent:false};
 writeValue('ashmoon.taught','1');
 // Let the player read the first move. Reopening the guide cannot stall enemies.
 if(!manual)guideT=0
}
function reviewFirstFight(){
 if(mode!=='pause'||!canReviewFight())return;
 if(firstFightLive())firstFight=null;
 else firstFightBegin(true);
 pauseToggle()
}
function tickFirstFight(dt){
 if(!quest?.narrative||!duel)return;
 if(firstFightPack!==roster)return;
 const f=firstFight;
 if(!f)return;
 if(!tutorialOn&&!f.manual){firstFight=null;return}
 f.time+=dt;f.age+=dt;
 const landed=stats.hits>f.hits;
 // Only pace the opening attacks. Do not alter the telegraph, guard window,
 // damage, enemy health, reward or the player's input and simulation clocks.
 if(!f.manual&&f.age<8){
  if(f.age<1.3||f.age<2.65&&!landed)nextStrike=max(nextStrike,dt+.01);
  const foe=warningFoe();
  if(foe.act==='strike'&&!foe.done&&foe.t<foe.wind)nextStrike=max(nextStrike,.97)
 }
 f.guarded||=stats.parries>f.parries||P.act==='guard'||P.act==='roll';
 f.swapped||=P.stance!==f.stance;
 f.spent||=P.type==='surge'||stats.finals>f.finals;
 // Recognise actions taken ahead of the prompt. No input or particular build
 // is mandatory to finish this encounter. Give a broken enemy priority.
 if(openBreak()&&P.type!=='riposte'){f.time-=dt;return}
 const done=[landed,f.guarded,f.swapped,f.spent][f.step];
 if(f.time>=(done?1.42:[3.7,4.95,4.17,6.3][f.step])){
  f.time=0;
  if(++f.step===4)firstFight=null
 }
}
function paintFirstFight(){
 if(!firstFightLive()||explainKeys){
  if(firstFightPanel&&!firstFightPanel.hidden)firstFightPanel.hidden=true;
  return
 }
 if(!firstFightPanel){
  firstFightPanel=document.createElement('aside');
  firstFightPanel.id='firstFight';firstFightPanel.setAttribute('role','status');
  $('hud').append(firstFightPanel)
 }
 const field=firstFightPanel,f=firstFight;
 const input=(k,p)=>key(isPad?p:k),light=input('左键','RB'),roll=input(bound('ShiftLeft'),'B');
 let title,action,detail,ok=false;
 if(openBreak()&&P.type!=='riposte'&&(!lockedFinish()||followWindow())){
  title='架势已破';
  action=(dist()>3.038?'靠近后按 ':'按 ')+light+' 处决';
  detail='趁敌人跪地，打出致命一击'
 }else if(f.step===0){
  ok=stats.hits>f.hits;
  title=ok?'命中':'近身迎战';
  action=(dist()>3.15?input(bound('KeyW'),'左摇杆')+' 靠近，':'按住 ')+light+' 连击';
  detail='连击中接 '+input('右键','←')+' 重击破势'
 }else if(f.step===1){
  ok=f.guarded;
  title=stats.parries>f.parries?'弹反成功':'格挡与弹反';
  action='金光亮起，按 '+input(bound('Space'),'LB')+' 弹反';
  detail='长按格挡，红圈用 '+roll+' 翻滚'
 }else if(f.step===2){
  ok=f.swapped;title=ok?'换式成功':'切换流派';
  const style=ok?P.stance:1-P.stance;
  action=(ok?'当前流派':'按 '+input(bound('KeyE'),'↓')+' 切到')+'「'+styleNames[style]+'」';
  detail=style?'写意轻击落印，重击引爆':'听潮连斩，适合贴身追击'
 }else{
  const n=qSegments(),q=input(bound('KeyQ'),'RT');
  ok=f.spent;title=['积攒能量','一段就绪','两段就绪','三段已满'][n];
  action=n===3?'按 '+q+' 释放终结技':n?'按 '+q+' 耗一段放飞瀑':'命中或弹反积攒能量';
  detail=n===3?'一次用尽三段能量':n?'攒满三段，再按即是终结技':q+' 一段飞瀑，三段终结技';
  if(P.type==='surge'){title='飞瀑';action='已消耗一段能量';detail='留满三段，'+q+' 释放终结技'}
 }
 const ticks=[0,1,2,3].map(i=>'<i class="'+(i<f.step||i===f.step&&ok?'done':i===f.step?'now':'')+'"></i>').join('');
 htmlIfChanged(field,'<header><b>初战</b>'+title+'<span aria-hidden="true">'+ticks+'</span></header>'+
  '<p>'+action+'</p><div>'+detail+'</div><small>'+input('Esc','菜单键')+' 暂停可跳过教学</small>');
 if(field.hidden)field.hidden=false
}
