// A separate coda to all three resolutions of the main clock. No ending is replaced by this choice.
Object.assign(reels,{
 descent:[32,'谁在第八排','diver',cues('sink',7),['deepRun','diver','hero','lamp','school','hand','pair'],'subsea'],
 scales:[36,'一封鱼形的信','koi',cues('scale',5),['wide','hero','koiFin','side','close'],'subsea'],
 carried:[43,'窗纸那一边','basalt',cues('carried',5),['cityBack','hero','side','close','school'],'subsea'],
 affidavit:[47,'受理申诉','registrar',cues('index',6),['office','diver','hands','hero','diver','boss'],'undertow'],
 witness:[47,'三十二只手','registrar',cues('paperwork',6),['hands','close','diver','hero','lamp','office'],'letters'],
 rollcall:[35,'海上点名','diver',cues('rollcall',5),['close','school','mailbox','pair','window'],'letters'],
 clearpage:[31,'请往旁边挪一挪','diver',cues('clearpage',6),['diver','hero','pair','ark','port','window'],'sunward']
});
Object.assign(inhabitants,{
 32:['diver','小篆'],35:['diver','小篆'],39:['courier','渡鸦'],42:['diver','小篆'],46:['diver','小篆']
});
const diveTalk={32:cues('depth',3),35:cues('wash',4),39:cues('cistern',3),42:cues('dam',3),46:cues('lastboat',4)};
function deepFilmGuests(){
 if(!['affidavit','witness'].includes(reel.id))return;
 const pos=plus(P.pos,[-1.71,0,-.74]);
 const extra=citizen('diver',pos,face({pos},B));
 actorList.push(extra);reel.diver=extra;inhabitantPose(extra)
}
// Replaying a coda does not reorder the saved collection. Keep the displayed
// scene separate and scoped to this journey so a new game never inherits it.
const viewedCoda=new WeakMap();
function afterScene(id){
 if(!['rollcall','clearpage'].includes(id)||!held(47))return;
 if(!quest.testaments.includes(id))quest.testaments.push(id);
 award(id);registerFilm(id);remember();
 function complete(){mode='archiveEnd';viewedCoda.set(quest,id);uiMode();sfx('win')}
 if(!showReels)complete();else startReel(id,complete)
}
function receipt(){
 const {leaf,heading,option,defer}=taleFolio;
 const one=(id,label,detail,icon)=>option("afterScene('"+id+"')",label,detail,icon,quest.testaments.includes(id));
 leaf('receipt','witness','索海别卷','给谁的收据','砚把笔递给小篆。<br>她在纸上轻轻点了两下，<br>把笔搁在你手边。',
  heading('抬头怎么写','后日谈　'+quest.testaments.length+' / 2')+
  '<div class="decisions twins">'+
  one('rollcall','写给第八排','去寻访他们的亲友，<br>抄下三十二个名字，立在信局门前。','ink')+
  one('clearpage','留出一行空白','把收据留给后来的人。<br>在海上办一间没有名额限制的夜学。','page')+
  '</div>'+defer('先去别处','王钟结局会保留。<br>可在无名档案馆或余火重写收据。'),'12%')
}
function leaveReceipt(){
 mode='receipt';stopVoice();uiMode()
}
function archiveEnd(){
 const scene=viewedCoda.get(quest)||quest.testaments.at(-1)||'rollcall';
 const line=scene==='rollcall'?'信局门前，念完一个名字，<br>街上就有人答一声「到」。':'海上又添了一扇窗。隔着窗，<br>谁都能看清粉笔写下的字。';
 taleFolio.ending(scene,'索海别卷　·　'+reels[scene][1],'第八排',line,
  [['折光',quest.prisms.length+' / 3'],['手札',quest.papers.length+' / '+lands.length],['旅途',timeText(clock).replace('∶',':')],['后日谈',quest.testaments.length+' / 2']],
  [['再写一次收据','leaveReceipt()'],['继续探索','resumeTour()'],['回浮字渡','arrive(46)'],['返回主菜单','toMenu()']])
}
function claimDive(){
 if(!quest?.endings.length)return;
 quest.pin=nextDive();remember();resumeTour();survey();
 chartLeaf=2;inspectLand(quest.pin>=32?quest.pin:32)
}
function nextDive(){
 if(!quest?.endings.length)return -1;
 if(!quest.seen.includes(32))return 32;
 if(!held(43)&&[40,41,42,43].includes(zone))return !quest.prisms.includes(41)?41:43;
 if(!quest.prisms.includes(34))return 34;
 if(!held(36))return 36;
 if(!quest.prisms.includes(41))return 41;
 if(!held(43))return 43;
 if(!quest.prisms.includes(44))return 44;
 if(!held(47)||!quest.testaments.length)return 47;
 return -1
}
function archiveTask(){
 const i=nextDive();
 if(i===-1)return quest.testaments.length?'在余火重写收据　·　寻访旧址':'完成一个结局，下潜索海';
 return ({32:'自听雨廊东行进入索海',34:'北去玻璃窑　·　折光引路',36:'去下弦阙，问锦鲤绡',41:'南下螺钿坊　·　折光引路',43:'过归潮坝，找玄龟拓',44:'两份证词齐备　·　照亮漏天桥',47:held(47)?'重访档案馆写收据':'进入无名档案馆，面见司契人'})[i]
}
function deepLock(a,b){
 if(b===32)return quest?.endings?.length?'':'看过一个王钟结局，才能潜入索海';
 if(b===36)return quest?.prisms?.includes(34)?'':'照亮玻璃窑的镜灯';
 if(b===43)return quest?.prisms?.includes(41)?'':'照亮螺钿坊的镜灯';
 if(b===44&&(!held(36)||!held(43)))return '取回锦鲤与玄龟的两份证词';
 if(b===45&&!quest?.prisms?.includes(44))return '照亮漏天桥的镜灯';
 return ''
}
function deepReason(i){
 if(!quest.endings.length)return '先在王钟前完成一个结局';
 if([36,43].includes(i)||i>=44)return deepLock(0,i>45?45:i)||archiveTask();
 return '从听雨廊下潜索海'
}
function archiveTally(){
 return '证词 '+(Number(held(36))+Number(held(43)))+'/2　·　镜灯 '+quest.prisms.length+'/3'
}
function archiveProgress(){
 if(!quest)return;
 if(quest.cleared.includes(36)&&quest.cleared.includes(43))award('evidence');
 if(quest.seen.length===lands.length)award('depth');
 if(quest.papers.length===lands.length)award('binder');
 if(quest.taken.length===7)award('pearl');
 if(quest.cleared.length===29&&quest.patrols.length===5)award('undertaker')
}
Object.assign(landmarks,{
 32:'月门向东沉入水底，掌灯的小篆正等着你。',33:'名册上写着七排座位。窗台的另一边，还能看见粉笔字。',
 34:'调转金镜，引一道光穿过所有明珠，进入右侧的灯。',35:'鱼把最重的信停在这里。出去问问小篆。',
 36:'照亮玻璃窑，才能从三座桥进入这幢月牙形的旧房。',37:'白瓷里封着珠母扣。拾取后便能同时佩戴三枚刻印。',
 38:'最后几排书架里，七间房子的产权落在同一个人名下。',39:'去码头和学堂的两条街在这里交会。向东要有两份证词。',
 40:'倒挂的灯笼和木船都是从水面拆下来的旧道具。',41:'用交错的光线走完螺钿的回纹，找出玄龟拓的下落。',
 42:'从这里向东南走，水底的泥沙里还有很深的脚印。',43:'螺钿坊的灯亮了，背着一座城的拓才肯停步。',
 44:'找到绡与拓以后，为最后一块玻璃指路。',45:'水底的纸船记得每一个被人折起的角。',
 46:'最后一处余火。过了桥，进档案馆和司契人对质。',47:'亲耳听见那一夜的回答，然后把笔递给小篆。'
});
panoramas.push(
 [[275,26,126],[307,19,107],[354,3,73],'潜 潮 埠'],
 [[392,23,-52],[344,21,-112],[447,-13,-104],'下 弦 阙'],
 [[527,9,234],[554,6,267],[609,-18,234],'无 底 之 庭'],
 [[690,-6,-1],[726,-4,42],[815,-29,81],'无 名 档 案 馆']
);
