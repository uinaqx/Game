// A second school. Longer recoveries and broad arcs pay off when spending a full ink mark.
// Prep, impact and follow-through are poses in the same hip and shoulder space as the first school.
const malachite=[.239,1,.714],pinkInk=[1,.217,.382];
Object.assign(forms,{
 point:[[-.201,1.042,-.044,.173,.49,-.48,1.428,1.41,.87,.374,-.32,1.01,0],[-.242,-.405,-.418,.058,1.639,.132,.056,-.08,-.04,1.37,-.755,-.52,.057],[-.251,-.608,-.44,-.183,1.37,.14,.34,-1.18,-.25,1.774,-.63,-.13,.022]],
 hook:[[-.18,-.996,-.293,-.28,.59,1.137,1.05,-1.534,-.81,.48,-.38,.02,0],[-.041,.17,.005,.034,1.24,.167,.287,.021,.42,1.372,.61,-.311,.27],[-.067,1.27,.17,.23,2.32,-.44,.41,1.618,1.667,2.1,.23,1.4,.401]],
 sweepInk:[[-.217,.941,.12,.27,1.97,-.912,.827,2.72,.738,1.631,.577,1.28,.109],[-.316,-.093,-.45,.227,1.16,.17,.09,.025,-.384,1.651,-.653,-.899,0],[-.31,-1.471,-.271,-.32,1.197,1.03,.23,-2.732,.19,1.15,-.49,-.315,.017]],
 vault:[[-.31,-1.07,-.28,-.34,.024,.419,1.54,-2.4,.28,.739,-.48,.432,0],[-.045,.47,-.22,.14,2.22,-.25,.095,.14,.556,.74,.531,.919,1.2],[-.114,1.414,-.317,.419,1.63,-.74,.348,2.427,-.532,1.56,.47,.77,.614]],
 edict:[[-.144,-.17,.209,-.107,2.481,.528,.89,-.421,2.176,-.004,-.373,2.112,.43],[-.349,.227,-.534,.037,1.219,-.017,.079,.041,-.557,.056,.82,1.12,0],[-.314,.928,-.393,.174,.678,-.662,.428,1.482,-.948,.499,.675,.473,0]],
 seal:[[-.197,1.479,-.449,.391,.227,-.543,1.516,2.237,-.44,1.431,-.341,.039,0],[-.17,.147,-.119,.109,1.337,.03,.238,.047,.496,.729,.686,1.114,.321],[-.097,-1.162,.117,-.22,2.346,.51,.644,-1.696,1.406,.32,.636,.182,.09]],
 well:[[-.269,-1.417,-.31,-.237,1.061,.724,.978,-2.319,.294,.736,-.58,-.321,.06],[-.12,.098,-.084,.047,1.198,.038,.174,0,-.24,.911,.637,1.468,.341],[-.186,1.26,-.31,.46,1.412,-1.208,.267,2.693,.518,1.495,.567,.503,.101]]
});
Object.assign(arts,{
 dot:[.144,.338,18,10,1.57,3.01,0,'point',malachite],
 kite:[.222,.434,27,15,.86,2.918,0,'hook',sunGold],
 brushArc:[.247,.479,31,19,1.32,3.78,0,'sweepInk',malachite],
 swan:[.318,.591,43,21,1.61,3.26,0,'vault',ice],
 cinnabar:[.433,.856,72,42,1.04,4.014,0,'edict',pinkInk],
 knot:[.498,.892,52,38,1.87,5.23,0,'well',malachite],
 flareInk:[.308,.636,49,29,1.784,4.42,0,'seal',sunGold],
 reverseInk:[.191,.429,59,46,2.041,3.66,0,'sweepInk',whiteFire],
 gather:[.194,.517,36,24,.93,6.67,20,'well',malachite],
 imprint:[.347,.731,53,31,.58,11.41,35,'seal',pinkInk],
 deluge:[.621,1.24,169,74,1.21,7.81,100,'edict',sunGold]
});
const wetStroke=['dot','kite','brushArc','swan','cinnabar'];
const styleNames=['听潮','写意'];
const strokeNames={dot:'点水',kite:'提锋',brushArc:'抹云',swan:'飞白',cinnabar:'朱批',knot:'盘根',flareInk:'回澜',reverseInk:'折锋',gather:'引川',imprint:'落印',deluge:'天河倒悬'};
const inkStyles=['gather','imprint','deluge'];
const strokeWide=new Set(['brushArc','knot','flareInk','gather','cinnabar','deluge']);
let decals=[],popups=[],hitChain=0,chainDeadline=0;
const jadeList=[
 ['渔火','每瓶余烬额外恢复 12 点生命','收集一份手札','camp',q=>q.papers.length>=1],
 ['白鹿','完美弹反恢复 5 点生命','击败雾阶白鹿','star',q=>q.cleared.includes(4)],
 ['绯绫','五段轻击的末击伤害增加 40%','击败赤绡翼龙','blade',q=>q.cleared.includes(8)],
 ['鲸歌','终结能量获取量增加 24%','调齐任意一座分钟','bell',q=>q.chimes.length>0],
 ['断潮','回锋命中时额外获得 25 点月华','收集六份手札','waves',q=>q.papers.length>=6],
 ['铜心','每场战斗抵消首次致命伤，保留 1 点生命','战胜负钟巨蟹','medal',q=>q.cleared.includes(20)],
 ['七封','每次月华技命中时追加一枚墨印','战胜七尾书狐','ink',q=>q.cleared.includes(27)],
 ['落羽','生命不足四成时伤害增加 32%','战胜焚简天鸾','bird',q=>q.cleared.includes(30)],
 ['共明','获得的月华增加 35%','完成三位居民的委托','chorus',q=>q.vows.every(v=>v>1)],
 ['逆鳞','引爆墨印时，每枚墨印恢复 4 点生命','获得绡的证词','ink',q=>q.cleared.includes(36)],
 ['担山','普通重击命中，额外削减 23 点架势','获得拓的证词','blade',q=>q.cleared.includes(43)],
 ['留白','每战首次受伤前，招式基础伤害提高 35%','在档案馆写下收据','page',q=>q.testaments.length>0]
];
function jade(n){
 const q=quest||hunt?.owner;
 return q?.jades?.includes(n)&&jadeList[n][4](q)
}
const jadeSlots=()=>quest.taken.includes(37)?3:2;
function equipJade(n){
 if(!quest||mode!=='engrave'||!jadeList[n])return;
 if(!jadeList[n][4](quest))return engravingLocked(n);
 const list=quest.jades;
 if(list.includes(n))list.splice(list.indexOf(n),1);
 else{if(list.length>=jadeSlots())list.shift();list.push(n)}
 sfx('spark');remember();engravingRefresh(n)
}
const robeNames=['朱砂','月白','孔雀','照夜','流金'];
function robeOpen(i,q=quest){
 return i===0||i===1&&q.cleared.includes(4)||i===2&&q.cleared.includes(27)||i===3&&q.endings.length>0||i===4&&q.testaments.length>0
}
function wearRobe(i){
 if(!quest||mode!=='engrave'||!robeNames[i])return;
 if(!robeOpen(i))return engravingLocked(jadeList.length+i);
 quest.look=i;remember();sfx('paper');engravingRefresh(jadeList.length+i)
}
// The short label lets the twelve effects be compared at a glance. The second
// column names another stone, never a requirement or a separate set bonus.
const jadePairings=[
 ['药效 +12',5,()=>`挡下致命一击后，趁隙喝一瓶余烬，恢复 ${quest.tide?79:63} 点生命。`],
 ['弹反回血',10,'完美弹反后接一记重击，稳住血量，再压低敌人架势。'],
 ['末击 +40%',11,'无伤打到第五击，两枚刻印合计让这一击的基础伤害提高 89%。'],
 ['终结聚能',1,'抓准金光连续弹反，积攒终结能量的同时回复生命。'],
 ['回锋补月华',8,'极限翻滚后接轻击使出回锋。额外获得的月华也能增加 35%。'],
 ['抵消致命伤',7,'铜心生效后只剩一点生命。抓住敌人的收招空当反击。'],
 ['月华技落印',9,'写意流用引川将敌人拉近，接重击引爆墨印并回血。'],
 ['濒危 +32%',5,'低血量时留好铜心，等敌人出招后再贴身反击。'],
 ['月华 +35%',4,'极限翻滚后接回锋，再用攒下的月华施展招式。'],
 ['引爆回血',6,'墨印最多叠三枚。一举引爆三枚，能恢复 12 点生命。'],
 ['重击破势',1,'完美弹反恢复生命，紧接重击让敌人更快跪地。'],
 ['无伤 +35%',2,'守住前四击，第五击的基础伤害可提高 89%。受伤后补血无法恢复留白。']
];
// Shadow and direct-light endpoints from the world shader's five cloth dyes.
const robeDyes=[
 ['#650518','#e00b14','初入墨海便可穿戴。','褶间藏着绛色，迎光时红如新印。'],
 ['#52748a','#fff5d1','战胜雾阶的霜冠白鹿。','雾蓝染上月白，像白鹿角上未化的霜。'],
 ['#05353a','#1bdbc1','战胜假面馆的七尾书狐。','背光时是墨青，抖开时泛出孔雀翎的碧色。'],
 ['#160d24','#7b3da8','完成任意一种王钟结局。','深紫的衣褶没入夜色，只留下金线和一弯月。'],
 ['#6a250a','#ffc847','在无名档案馆写下收据。','衣料从赤褐渐染成金，走动时像日光落在潮头。']
];
const robeInk=i=>'--loom-dusk:'+robeDyes[i][0]+';--loom-day:'+robeDyes[i][1];
// A tailor's drawing of hero_cape. Its crescent, paired feather rows, broken
// hem and free ribbons follow the embroidery and rest cut of atelier.py.
const robePattern=`<svg class="loom-silk" viewBox="0 0 324 278" aria-hidden="true" fill="none" stroke-linejoin="round">
 <defs>
  <linearGradient id="loom-main" x1=".27" y1="0" x2=".64" y2="1">
   <stop stop-color="var(--loom-day)"/><stop offset=".58" stop-color="var(--loom-dusk)"/><stop offset=".88" stop-color="var(--loom-day)"/><stop offset="1" stop-color="var(--loom-dusk)"/>
  </linearGradient>
  <linearGradient id="loom-gold" x1=".31" y1=".13" x2=".63" y2=".94"><stop stop-color="#ffe7a2"/><stop offset=".41" stop-color="#bd7632"/><stop offset=".75" stop-color="#ffdf8e"/><stop offset="1" stop-color="#bd772e"/></linearGradient>
  <path id="loom-cut" d="M99 31Q142 16 195 25C203 85 224 128 243 153Q257 175 285 211L266 206L267 221L246 218L239 242L225 234L208 255L180 244L156 249L141 235L118 260L98 245L76 253L71 224L43 231L48 205L31 209Q73 158 84 112Q95 77 99 31Z"/>
  <path id="loom-ribbon" d="M-48 0Q-65 70-90 94Q-138 142-135 180L-147 212L-145 174Q-146 139-110 97Q-69 47-62 2Z"/>
  <g id="loom-hem" fill="url(#loom-gold)">
   <path d="m0 0 5 11-4 10-5-10Zm16-5 7 12-4 9-6-11Zm16-1 9 9-3 12-8-13Zm17-4 11 10-2 12L47 0Z"/>
   <path d="M1-12Q13-4 14-2L2-6Zm15-8 16 13-14-7Zm14-7 18 11-16-5Zm14-8 19 8-15-2Z" fill="#ffefc4"/>
  </g>
 </defs>
 <g stroke="#ebc881" stroke-width=".84" opacity=".71">
  <circle cx="159" cy="136" r="113"/><path d="M43 151A117 117 0 0 1 176 20M227 41A117 117 0 0 1 266 179M32 125H9m8-5h21m241-29h33m-16-5h21M46 181H3m24 4h21"/>
  <path d="M39 95l4 8 4-8-4-9Zm229 32 5 7 5-7-5-8Zm-25-87 4 5 4-5-4-5Z" fill="#eac277"/>
 </g>
 <g fill="url(#loom-main)" stroke="#e1a653" stroke-width="1.7">
  <use href="#loom-ribbon" transform="translate(155 36)"/><use href="#loom-ribbon" transform="translate(148 28) scale(-1 .86)"/>
 </g>
 <use href="#loom-cut" transform="translate(1 6)" fill="#080d18" opacity=".47"/>
 <use href="#loom-cut" fill="url(#loom-main)" stroke="#341f27" stroke-width="3.1"/>
 <g fill="var(--loom-day)">
  <path d="M101 36L86 130L36 205L62 191L104 97L78 198L130 61L143 105L141 51L170 69L171 115L187 80L206 109L192 29L138 25Z" opacity=".86"/>
  <path d="M130 71L119 151L99 240L116 227L153 95L152 165L170 218L180 226L171 145L181 126L211 193L184 84L170 118L160 97L146 123Z" opacity=".61"/>
  <path d="M183 59L208 125L255 198L236 188L256 218L220 178L203 137L198 136Z" opacity=".77"/>
 </g>
 <g fill="var(--loom-dusk)">
  <path d="M111 39L89 150L104 126L68 220L117 110L118 74L128 62L96 204L141 61L147 151L164 230L157 134L167 31L134 33Z" opacity=".59"/>
  <path d="M173 31L189 88L199 163L231 220L201 145L201 105L195 79L213 127L254 196L205 87L192 29Z" opacity=".77"/>
  <path d="M55 224L67 201L53 214ZM105 242L117 256L132 232L111 243L142 142ZM150 228L173 241L169 220ZM183 143L204 240L221 232L200 213Z" opacity=".67"/>
 </g>
 <use href="#loom-cut" fill="none" stroke="url(#loom-gold)" stroke-width="2.7"/>
 <g stroke="url(#loom-gold)" stroke-linecap="round">
  <path d="M104 34Q96 132 44 202L54 198L51 222L75 216L81 245L102 239L118 251L141 227L159 243L181 237L207 247L225 226L235 233L242 210L260 215L258 199L271 202Q209 121 190 28" stroke-width="3.2"/>
  <path d="M110 41Q94 156 53 192M181 32Q205 125 251 195M100 41Q144 74 192 36" stroke-width="1.45"/>
  <path d="M109 52Q91 147 57 192M187 43Q205 129 252 193" stroke-width="2.9" stroke-dasharray="3 7"/>
 </g>
 <g fill="#fff0c8" stroke="#94602f" stroke-width=".8">
  <path d="M116 144Q147 160 171 134L166 137Q182 121 166 107Q157 98 141 98L146 96L129 98Q144 85 165 89L161 87Q186 88 194 112L190 108Q202 131 176 149L179 145Q150 169 116 144Z"/>
  <path d="m136 99 3 16 12 2-12 2-3 17-2-17-13-2 13-2Zm-15 26 1 7 6 1-6 1-1 7-1-7-6-1 6-1Zm31 28 2 14 10 2-10 1-2 13-2-13-12-1 12-2Z"/>
 </g>
 <path d="M136 88Q185 71 198 115M170 150Q139 167 117 148" stroke="#f4ca79" stroke-width="1.5" stroke-dasharray="13 2 2 4"/>
 <use href="#loom-hem" transform="translate(162 195) rotate(-4)"/><use href="#loom-hem" transform="translate(145 195) scale(-1 1)"/>
 <g fill="url(#loom-gold)" stroke="#5d391b" stroke-width="1.8">
  <path d="m94 31 27-11q28 12 55-4l24 11-13 20-10-12q-34 14-61 4l-9 15Z"/>
  <path d="m113 15 12 15-13 14-13-14Zm67-5 11 14-11 15-13-15Z"/>
 </g>
 <path fill="var(--loom-dusk)" d="m113 21 6 9-7 8-6-8Zm67-5 6 8-6 8-6-8Z"/>
</svg>`;
function engravingLocked(index){
 select(index,false);sfx('block');
 const e=$('loomAction');
 e.classList.remove('denied');void e.offsetWidth;e.classList.add('denied')
}
function engravingRefresh(index){
 // Changes to a socket or a dye never replace the input target under the pointer.
 $('loomRow').innerHTML=engravingSlots();
 $('engravings').querySelectorAll('button').forEach((e,i)=>{
  const on=quest.jades.includes(i);
  e.classList.toggle('equipped',on);e.setAttribute('aria-pressed',on)
 });
 $('robes').querySelectorAll('button').forEach((e,i)=>{
  e.classList.toggle('equipped',quest.look===i);e.setAttribute('aria-pressed',quest.look===i)
 });
 $('loomInfo').dataset.slot='';
 select(index,false)
}
function engravingSlots(){
 const count=jadeSlots(),stones=Array.from({length:count},(_,i)=>{
  const id=quest.jades[i],stone=jadeList[id];
  return '<span class="'+(stone?'set':'')+'">'+(stone?stamp(stone[3])+stone[0]:odIcon('shoal')+'空位')+'</span>'
 });
 return '<b>佩戴</b>'+stones.join('<i></i>')+(count===2?'<small>白瓷滩的珠母扣可添一孔</small>':'')
}
function engraveSelect(button){
 const index=Number(button?.dataset.loom),info=$('loomInfo');
 if(!info||info.dataset.slot===String(index))return;
 const active=quest.look||0,isRobe=index>=jadeList.length;
 const dye=isRobe?index-jadeList.length:active,wearing=dye===active;
 const cloth=$('loomCloth');
 if(cloth.dataset.dye!==String(dye)){
  cloth.style.cssText=robeInk(dye);cloth.dataset.dye=dye
 }
 textIfChanged($('loomCurrent'),(wearing?'穿戴中':'试色')+' · '+robeNames[dye]);
 let body='',action='';
 if(isRobe){
  const open=robeOpen(dye);
  body='<h3>'+robeNames[dye]+'<small>披风</small></h3><p>'+robeDyes[dye][3]+'</p>'+
   '<div class="loom-advice"><b>'+(open?'来处':'获取')+'</b>　'+robeDyes[dye][2]+'</div>';
  action=wearing?(open?'披风只改变外观':'已沿用，换下后需重新获得'):open?'选择后换上「'+robeNames[dye]+'」':stamp('lock')+'尚未获得这件披风'
 }else if(Number.isInteger(index)){
  const [name,power,lock,,can]=jadeList[index],[,pair,text]=jadePairings[index];
  const open=can(quest),on=quest.jades.includes(index),partner=jadeList[pair][0];
  const tag=on?'已佩戴':open?'已获得':'未获得';
  const progress=index===4?'　'+quest.papers.length+' / 6':index===8?'　'+quest.vows.filter(v=>v>=2).length+' / 3':'';
  action=!open?stamp('lock')+lock+progress:on?'再次选择即可取下「'+name+'」':quest.jades.length<jadeSlots()?'选择后镶入空位':'已满，选择后替下「'+jadeList[quest.jades[0]][0]+'」';
  body='<h3>'+name+'<small>'+tag+'</small></h3><p>'+power+'。</p>'+
   '<div class="loom-advice"><b>'+(on&&jade(pair)?'已搭配':'可搭配')+'「'+partner+'」</b> '+(typeof text==='function'?text():text)+'</div>'
 }else{
  body='<h3>鲸骨刻印</h3><p>可同时佩戴 '+jadeSlots()+' 枚刻印。'+(jadeSlots()===2?'在白瓷滩找到珠母扣可再添一孔。':'')+'</p>'+
   '<div class="loom-advice">再次选择可取下刻印。位置已满时，新刻印会替下最早佩戴的那一枚。</div>';
  action='可在任一处余火更换'
 }
 info.innerHTML=body;info.dataset.slot=String(index);
 $('loomAction').innerHTML=action
}
function engravePanel(){
 const count=jadeList.filter(row=>row[4](quest)).length;
 const jewels=jadeList.map(([name,power,lock,icon,can],i)=>{
  const open=can(quest),on=quest.jades.includes(i);
  return '<button class="'+(on?'equipped':open?'':'unlit')+'" data-loom="'+i+'" aria-pressed="'+on+'" aria-disabled="'+!open+'" aria-label="'+name+' · '+power+(open?'':' · '+lock)+'" onclick="audioStart();equipJade('+i+')">'+
   stamp(icon)+'<span><b>'+name+'</b><small>'+jadePairings[i][0]+'</small></span>'+(open?odIcon('check'):stamp('lock'))+'</button>'
 }).join('');
 const robes=robeNames.map((name,i)=>{
  const open=robeOpen(i),on=quest.look===i;
  return '<button style="'+robeInk(i)+'" data-loom="'+(jadeList.length+i)+'" aria-pressed="'+on+'" aria-disabled="'+!open+'" class="'+(on?'equipped':open?'':'unlit')+'" onclick="audioStart();wearRobe('+i+')">'+
   '<i aria-hidden="true"></i>'+name+((open||on)?odIcon('check'):stamp('lock'))+'</button>'
 }).join('');
 odPage('od-split od-loom',
  '<aside class="od-hero"><div class="od-photos">'+odPicture('crown')+'</div>'+odSilkEdge+
   '<div class="loom-display"><div class="od-hero-top">'+odIcon('vigil')+'<span id="loomCurrent"></span></div>'+
    '<div id="loomCloth">'+robePattern+'</div><div id="loomInfo" aria-live="polite"></div></div></aside>'+
  '<section class="od-main">'+odHeadline('鲸骨刻印',odIcon('award')+'已得 <b>'+count+' / '+jadeList.length+'</b>')+
   '<div id="loomRow">'+engravingSlots()+'</div><div id="engravings">'+jewels+'</div>'+
   '<h3 class="loom-title">披风</h3><div id="robes">'+robes+'</div>'+
   '<footer class="od-footer"><div id="loomAction" role="status"></div>'+odAction('返回余火','backPage()','back')+'</footer></section>')
}
function currentDance(){return P.stance?wetStroke:dance}
function changeStance(){
 if(mode!=='play'||rain||closing||P.contact||P.hp<=0)return;
 // Light attacks finish in the original stance and may still branch into a link.
 if(P.act==='strike'&&!P.done&&kataWeavable(P.type)){
  P.pendingSwap=true;return
 }
 // Other moves finish before switching, so a change of style cannot cancel
 // a paid hit, detonate a mark early, or alter the last beat of a combo.
 if(P.act==='strike'&&(!P.done||P.special||P.kata||['dawn','deluge','riposte'].includes(P.type))){
  P.swapAfter=true;note('收招后换式',.69);return
 }
 const carry=P.act==='idle'||queue?.type==='guard'?queue:null;
 const link=kataOpenLink(),held=!!(keys.KeyJ||mouseCut||prevButtons[5]||chainHeld&&queue?.type==='light');
 const value=P.stance?0:1;P.stance=value;
 if(quest)quest.stance=value;
 if(typeof expedition!=='undefined'&&expedition)expedition.stance=value;
 P.comboT=0;P.combo=0;chainHeld=carry?.type==='light';queue=carry;P.link=link;P.weave=null;P.holdHeavy=false;
 if(typeof flourishCue==='function')flourishCue('stance',P,P.pos);
 burst(P.heart,value?malachite:ice,27,.87);wave(P.pos,value?malachite:amber,1.71,.29);
 if(link&&P.st>=16){
  if(held&&!carry){chainHeld=true;queue={type:'light',time:.338}}
  sfx('weave')
 }else{note(value?'写 意　·　积印引爆':'听 潮　·　连斩追击',.933);sfx('spark')}
}
function inkAction(type){
 if(!P.stance)return type;
 return ({blink:'gather',tide:'imprint',dawn:'deluge'})[type]||type
}
function resetAccent(){
 decals=[];popups=[];hitChain=0;chainDeadline=0
}
function skillSetup(type){
 if(!strokeNames[type])return;
 if(type==='deluge'){
  P.inv=P.dur*.83;P.comboT=0;sfx('ascent');speak('sealArt',false);
  wave(P.pos,malachite,4.21,.49)
 }else if(type==='gather'){P.inv=.214;sfx('dash')}
 else if(type==='imprint')sfx('shot');
 else if(type==='swan'){P.inv=.14;speak('vaultArt',false)}
}
function shapeInk(a,t,w,d,v){
 if(a.type==='swan')v[12]=1.19*sin(PI*clamp((t-.027)/(d-.064)));
 if(a.type==='deluge'||a.type==='cinnabar')v[12]=(a.type==='deluge'?2.67:1.21)*sin(PI*clamp((t-.063)/(w-.063)));
 if(a.type==='gather'||a.type==='knot')return TAU*smooth(t/w);
 if(a.type==='swan')return -TAU*smooth(t/(w+.123));
 if(a.type==='deluge')return TAU*1.98*smooth(clamp(t/(w-.047)))*.5;
 return 0
}
function inkStartHit(){
 if(!strokeNames[P.type])return;
 const t=P.type,style=arts[t],radius=style[5];
 if(['deluge','cinnabar','knot','imprint','gather','swan'].includes(t)){
  let point=t==='imprint'&&!roaming()&&dist()<radius?B.pos:P.pos;
  decals.push({point:point.slice(),time:elapsed,type:t,color:style[8],size:t==='imprint'?2.59:radius});
  wave(point,style[8],t==='imprint'?2.3:radius,.51);
  if(t==='deluge'||t==='cinnabar'){quake(point,radius,style[8]);sfx('slam');flash=.136;shake=.115}
 }
}
function boostedPower(d){
 if(bonus.includes('foam')&&elapsed<P.foamUntil)d*=1.32;
 if(bonus.includes('broken')&&P.hp<P.maxhp/2)d*=1.45;
 if(jade(11)&&!P.wounded)d*=1.35;
 if(jade(7)&&P.hp/P.maxhp<.4)d*=1.32;
 return d
}
function schoolPower(target){
 const t=P.type;
 let d=boostedPower(P.damage);
 if(jade(2)&&(t==='cinnabar'||t==='eclipse'))d*=1.4;
 if(t==='counter'){
  award('drift');if(jade(4))empower(25)
 }
 const caster=arts[t]?.[6]>0;
 const linkInk=t==='wildGoose'||P.stance&&t==='mirrorStep';
 const apply=(linkInk?1:0)+(strokeNames[t]&&!['deluge','cinnabar','flareInk','knot'].includes(t)?t==='imprint'?3:1:0)+(jade(6)&&caster?1:0);
 const marks=target.ink||0;
 if(marks&&(t==='snowWake'&&P.swingIndex===1||P.stance&&['cinnabar','knot','flareInk','deluge','riposte','reverseInk'].includes(t))){
  if(jade(9))P.hp=min(P.maxhp,P.hp+4*marks);
  d+=marks*(t==='deluge'?41:16)+(bonus.includes('seal')?28:0);P.breakBoost=marks*7;
  decals.push({point:target.pos.slice(),time:elapsed,type:'burst',color:malachite,size:1.55+marks*.47});
  burst(target.heart,malachite,33,1.21);target.ink=0;sfx('break');
  if(target===B)note('墨绽　× '+marks,.611)
 }else P.breakBoost=0;
 if(apply){target.ink=min(3,(target.ink||0)+apply);target.wet=elapsed+9}
 if((bonus.includes('leap')||jade(10))&&kataHeavy.has(t))P.breakBoost+=23;
 if(t==='gather'){
  slide(target,face(target,P),max(0,dist()-2.16)*.83);
  if(!target.named&&target.act==='idle')act(target,'hurt',.276)
 }
 return d
}
function safeHeart(d){
 if(d<P.hp||!jade(5)||P.spentHeart||roaming())return d;
 P.spentHeart=true;note('铜心　·　留住一息',1.47);P.inv=.87;burst(P.heart,sunGold,68);sfx('rest');return P.hp-1
}
function scoredHit(target,d,large=false){
 hitChain=elapsed<chainDeadline?hitChain+1:1;chainDeadline=elapsed+2.24;
 stats.bestChain=max(stats.bestChain||0,hitChain);
 if(large)award('judge');
 if(strokeNames[P.type]||P.kata)stats.arts=(stats.arts||0)+1;
 kataContact();gradeLesson(P.type);
 if(!numbersOn)return;
 popups.push({p:plus(target.heart||target.pos,[0,.296,0]),v:d,time:elapsed,x:(hitChain%3-1)*.439,big:large||d>95});
 if(popups.length>12)popups.shift()
}
let numbersOn=readValue('ashmoon.numbers')!=='0';
function inkUpdates(dt){
 if(P.windRush)P.windRush=max(0,P.windRush-dt);
 for(let a of actorList)if(a.ink&&a.wet<elapsed)a.ink=0;
 if(decals.length)decals=decals.filter(d=>elapsed-d.time<.77);
 if(popups.length)popups=popups.filter(d=>elapsed-d.time<.74)
}
function crestFX(){
 kataFX();
 for(let h of decals){
  const u=(elapsed-h.time)/.77,k=1-smooth((u-.27)/.72),r=h.size*(.49+.57*smooth(u*3.6));
  const center=h.point,c=h.color;
  for(let j=0;j<48;j++){
   let a=TAU*j/48+u*.73,b=a+TAU/48;
   let p=localPt(center,a,0,.078,r),q=localPt(center,b,0,.078,r);
   let t=localPt(center,a,0,.1,r*.915),v=localPt(center,b,0,.1,r*.915);
   ribbon(t,p,q,v,c,.93*k,.72*k);
   if(j%4===0){
    let m=localPt(center,a+TAU/96,0,.08,r*.599);
    let e=localPt(center,b,0,.14+r*sin(u*PI)*.32,r*.917);
    ribbon(q,t,e,e,whiteFire,.69*k,k);ribbon(p,q,m,m,c,.49*k,.42*k);
    const end=localPt(center,a,0,.14+r*(1-u)*.73,r+.28);
    glow(end,.17,c,.79*k)
   }
  }
 }
 if(!P.stance&&!P.windRush)return;
 if(P.stance&&P.act==='strike'&&strokeNames[P.type]){
  let c=arts[P.type][8];glow(P.tip,.78,c,.72);
  for(let j=0;j<7;j++){
   let a=elapsed*5+TAU*j/7;
   let v=plus(P.heart,[1.12*sin(a),.56*cos(a*3),1.12*cos(a)]);
   glow(v,.19,c,.64)
  }
 }
 if(P.windRush>0&&P.speed>.1)for(let s of [-1,1]){
  let a=localPt(P.pos,P.yaw,s*.49,.71,.27);
  for(let j=0;j<10;j++){
   let t=j/10,p=localPt(a,P.yaw,s*.246*t,.146*sin(t*TAU+elapsed*7),-2.31*t),q=localPt(a,P.yaw,s*.246*(t+.1),.146*sin((t+.1)*TAU+elapsed*7),-2.31*(t+.1));
   ribbon(p,plus(p,[0,.071,0]),plus(q,[0,.071,0]),q,malachite,.65*(1-t),.65*(1-t))
  }
 }
}
function showStrikes(){
 const area=$('strikeText');let txt='';
 if(!roaming()&&!rain){
  for(let d of popups){
   let u=clamp((elapsed-d.time)/.74),p=plus(plus(d.p,mul(camRight,d.x)),[0,.17+1.37*(1-(1-u)**3),0]);
   let depth=dot(sub(p,camera.p),camF);
   if(depth<1.53)continue;
   let xy=xf(VP,...p),x=50+50*xy[0]/depth,y=50-50*xy[1]/depth;
   if(x<0||x>99||y<8||y>79)continue;
   txt+='<i class="'+(d.big?'heavy':'')+'" style="left:'+x+'%;top:'+y+'%;opacity:'+(1-smooth((u-.51)/.49))+';transform:scale('+(1+.27*exp(-u*12))+')">'+d.v+'</i>'
  }
 }
 if(txt||area.childElementCount)area.innerHTML=txt;
 const combo=$('chainDisplay'),value=hitChain>1&&elapsed<chainDeadline&&numbersOn&&!roaming()&&!rain?hitChain+' 连击':'';
 textIfChanged(combo,value);
 kataHUD();
 $('inkStrip').hidden=roaming()||!P.stance&&!(B.ink&&(kataCanLink()||P.type==='snowWake'));
 if(!$('inkStrip').hidden)textIfChanged($('inkStrip'),'墨印　'+'◆'.repeat(B.ink||0)+'◇'.repeat(3-(B.ink||0)))
}
function textIfChanged(elem,value){if(elem.textContent!==value)elem.textContent=value}
function htmlIfChanged(elem,value){if(elem._html!==value){elem._html=value;elem.innerHTML=value}}
// Each school has three distinct silhouettes. Gold rims follow the actual resource check.
const moonCuts=[
 ['M3 27 15 7l-3 12L37 9 21 19l5 1L8 35l9-13ZM4 31l6-3-9 10Zm13-14 4-12-1 10Z',
  'M1 28q13-3 17-17 5 9 1 15l9-7q-2 10-10 12 5 2 16-2Q19 41 1 28Zm19-19Q27 14 30 7q8 10 2 16l-2-8-5 2ZM10 22l4-17 2 9Z',
  'M23 3Q9 11 14 23q6 13 23 1Q29 41 12 34-3 25 6 12 11 4 23 3Zm1 5 2 9 8 2-8 2-3 8-2-8-6-2 6-2Z'],
 ['M3 31q8-18 22-23L16 20Q36 8 28 5q12 2-2 17L9 35l13-16ZM11 6l6 3-9 7Zm16 19 8-5-8 14-7 1Z',
  'M6 19 20 5l14 14-14 15ZM10 19 20 29 30 19 20 9ZM14 19l6-6 6 6-6 6ZM4 13l9-10h-3L1 14Zm31 12-9 11h4l8-13Z',
  'M8 3 14 21l-4 8 9-4L22 1l3 18 8-8-5 15 6 2-15 10-12-6 7-2 5 3-6-13ZM3 12l3 9-3 4Zm29 4 3-12-4 5Z']
];
function movesPanel(){
 const style=+!!P.stance;
 const keys=isPad?['X','LT','RS']:['KeyZ','KeyX','KeyC'].map(bound);
 const names=style?['引川','落印','天河倒悬']:['踏影','潮生','长夜尽'];
 const id=[style,+isPad,P.fire>=20,P.fire>=35,P.fire>=100].join('/');
 const el=$('moves');
 if(el.dataset.s!==id){
  el.dataset.s=id;
  el.innerHTML='<b>'+key(isPad?'↓':bound('KeyE'))+styleNames[style]+'<em> · 换式</em></b><div id="skills">'+[20,35,100].map((cost,i)=>
   '<span class="'+(P.fire>=cost?'lit':'')+'"><i><svg viewBox="0 0 40 40" fill="currentColor" aria-hidden="true"><path fill-rule="evenodd" d="'+moonCuts[style][i]+'"/></svg></i>'+
   '<label>'+key(keys[i])+names[i]+' <small>'+cost+'</small></label></span>').join('')+'</div><strong></strong>'
 }
 textIfChanged(el.lastElementChild,'月华 '+Math.floor(P.fire));
 showStrikes()
}
