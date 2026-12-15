// Three chart leaves share the actual graph. Routing weights are the world-space bridge lengths.
const landmarks={
 0:'北桥通往渡鸦庭。回身向南，末班船的线索在系舟市。',1:'从西岸取雾阶印，东岸取赤绡印。两枚凑齐才能开启王门。',
 2:'白潮巡卫盘踞的水道。沿桥往西北去月镜院。',3:'西线余火。北去雾阶，西行抵鲸骨灯塔。',4:'白鹿凛守着雾阶印。背后的小径通向坠星井。',
 5:'潮汐盏能增加余烬的携带上限。船匠想借它看一行字。',6:'穿过殉花舞者守卫的殉花径，沿桥去绯叶林。',7:'东线余火。北去赤绡，东行抵无名墓园。',
 8:'弦的剧场。取回赤绡印后，可以从侧桥前往蔷薇殿。',9:'有一只空碗埋在石下。碑背的口信要捎给辛娘。',
 10:'北桥需要两枚王印。从这里登上长明台。',11:'末班船的契书保存在狱卒手中。',12:'王座前最后的余火。休息后北上。',
 13:'晦等你交还钥匙。见过他以后，可以在此重听王钟。',14:'星之核在井口闪光，能增强弹反对架势的伤害。',15:'蔷薇刻印为攻击增幅。取它辨认信上的密文。',
 16:'沿着汤香寻找辛娘，西去船坞，东边是纸灯渡。',17:'盐滩上漂浮的灯会在脚下留下潮印。',18:'借鲸骨灯塔的潮汐盏，帮申伯照清船底的客名。',
 19:'西方分钟。外海的鲸骨替它托住余声。',20:'负钟巨蟹铎守着半张通行符。',21:'青铜铆钉可以进一步降低格挡时的损伤。',
 22:'南方分钟。潮汐工坊与归帆港都能到达这里。',23:'阿霁在余火旁等信。凑齐两半通行符，才能登上天书台。',
 24:'墨鳐爱跟在纸灯底下。看好身后。',25:'青瓷色的竹林。北桥通听雨廊，东桥通假面馆。',26:'东方分钟。雨里还留着叫卖糖人的拍子。',
 27:'书狐缄的信里夹着另一半通行符。',28:'百家姓帖能增加每次获得的月华。',29:'向南穿过浮莲，西行是归帆港。',30:'飞过天书台的鸟都学会了一个人的声音。',31:'抬头就是灯火。沿鲸背长街寻找信局，取回新户册。'
};
const gateNeed=(i,j)=>i===23?'需凑齐两半通行符':i===30?'先击败天鸾':'需要东西两枚王印';
const northOf=i=>i<16;
function routeBetween(from,to,ignoreLocks=false){
 const price=lands.map(()=>Infinity),via=lands.map(()=>-1),closed=new Set();
 price[from]=0;
 for(let k=0;k<lands.length;k++){
  let i=-1;
  price.forEach((d,x)=>{if(!closed.has(x)&&d<(i<0?Infinity:price[i]))i=x});
  if(i===-1||i===to)break;closed.add(i);
  for(let rd of roads){
   let v=rd.i===i?rd.j:rd.j===i?rd.i:-1;
   if(v<0||!ignoreLocks&&isLocked(rd.i,rd.j))continue;
   if(price[v]>price[i]+rd.L){price[v]=price[i]+rd.L;via[v]=i}
  }
 }
 if(!Number.isFinite(price[to]))return [];
 let path=[to];while(path[0]!==from)path.unshift(via[path[0]]);
 return path
}
function defaultGoal(){
 if(zone>=32)return nextDive();
 if(zone>=16){
  if(!held(20)&&!held(27))return lands[zone][0]>0?27:20;
  if(southKeys()<2)return held(20)?27:20;
  if(!held(30))return 30;
  if(!quest.writ)return 31;
  if(!allBells())return [19,22,26].filter(i=>!quest.chimes.includes(i)).sort((i,j)=>rangeXZ(lands[zone],lands[i])-rangeXZ(lands[zone],lands[j]))[0]
 }
 if(!quest.seen.includes(1))return 1;
 if(seals()<2)return !seals()?lands[zone][0]>0?8:4:held(4)?8:4;
 if(!held(13))return 13;
 if(!trueDoor()&&!quest.endings.includes('chorus'))return !quest.writ?(!held(20)?20:!held(27)?27:!held(30)?30:31):[19,22,26].find(i=>!quest.chimes.includes(i));
 return nextDive()
}
let routeKey='',routeCached=[];
function activePath(){
 if(!quest)return [];
 const id=lands[quest.pin]?quest.pin:defaultGoal();
 if(!lands[id])return [];
 const key=[zone,id,seals(),southKeys(),+!!held(30),quest.endings.length,quest.prisms.join(","),+!!held(36),+!!held(43)].join('.');
 if(key!==routeKey){routeKey=key;routeCached=routeBetween(zone,id)}
 return routeCached
}
function mission(){
 if(!quest)return '';
 const chosen=lands[quest.pin];
 if(chosen)return '标记　·　'+chosen[4];
 if(zone>=32)return archiveTask();
 if(quest.endings.length&&trueDoor()&&!quest.seen.includes(32))return '索海别卷　·　自听雨廊向东潜行';
 if(zone>=16){
  if(held(30)&&!quest.writ)return '随鲸路寻找沈小满';
  if(quest.writ&&!allBells())return '调齐白骨湾、星轨台与听雨廊的分钟';
  if(southKeys()<2)return southKeys()===0?'从巨蟹与书狐手里取得通行符':held(20)?'东行　·　假面馆':'西行　·　铜壳砦';
  if(!held(30))return '穿过归帆港，登天书台'
 }
 return held(13)?trueDoor()&&!quest.endings.includes('chorus')?'回余火重听王钟':quest.endings.length?'余火可重听王钟　·　寻访遗迹':'重听王钟，决定城的明天':!quest.seen.includes(1)?'沿长桥前往渡鸦庭':seals()===2?'登上蚀日王座':!seals()?'取回雾阶与赤绡的王印':held(4)?'东行　·　赤绡剧场':'西行　·　雾阶大教堂'
}
// The simulation switches islands halfway across each span. The compass
// must still point at the landing until we can actually turn onto dry land.
function trailAim(route=activePath()){
 if(!route.length)return null;
 const hub=lands[zone],radius=hub[3],here=rangeXZ(P.pos,hub),next=route[1];
 const landing={id:zone,point:hub,distance:here};
 if(next===undefined)return here>=radius-.9?landing:null;
 const goal=lands[next],length=rangeXZ(hub,goal);
 const x=(goal[0]-hub[0])/length,z=(goal[2]-hub[2])/length;
 const dx=P.pos[0]-hub[0],dz=P.pos[2]-hub[2],along=dx*x+dz*z,side=abs(dx*z-dz*x);
 if(here>=radius-.9&&(along<0||side>roadHalfWidth+.01))return landing;
 if(side<2.9||here>=radius-.9)return {id:next,point:goal,distance:rangeXZ(P.pos,goal)};
 // On the island aim at the mouth of the next bridge, not straight across the shore.
 const approach=radius+2.4,point=[hub[0]+x*approach,hub[1],hub[2]+z*approach];
 return {id:next,point,distance:rangeXZ(P.pos,point)+length-approach}
}
function markers(){
 if(!roaming())return '';
 const aim=compassAim()||trailAim(),spots=[];
 // Leave the full width of the status bars and travel note clear, including
 // the direction glyph on a long island name when the player turns away.
 const west=37,east=63,spacing=12.5;
 const add=(point,title,tone,priority,distance=rangeXZ(P.pos,point))=>{
  const angle=turn(camera.yaw,atan2(P.pos[0]-point[0],P.pos[2]-point[2]));
  const left=50-Math.tan(angle)/camera.fov/aspect*50,off=abs(angle)>1.495||left<west||left>east;
  if(distance<3.45||off&&!priority)return;
  spots.push({left:off?(angle>0?west:east):left,title:(off&&angle>0?'‹ ':'')+title+(off&&angle<0?' ›':''),tone,distance,priority})
 };
 if(aim)add(aim.point,'◆ '+(aim.label||lands[aim.id][4]),'goal',2,aim.distance);
 for(let [a,b] of paths){
  let i=a===zone?b:b===zone?a:-1;
  if(i<0||i===aim?.id)continue;
  add(centre(i),lands[i][4],isLocked(a,b)?'closed':'',false)
 }
 if(!quest.papers.includes(zone))add(scrollSpot(zone),'手札','paper',false);
 if(lands[zone][6]==='chime'&&!quest.chimes.includes(zone))add(bellSpot(zone),'分钟','paper',false);
 if(refractions[zone]&&!quest.prisms.includes(zone))add(bellSpot(zone),'镜灯','paper',true);
 if(inhabitants[zone])add(npcSpot(zone),inhabitants[zone][1],'speaker',false);
 let used=[];
 return spots.sort((a,b)=>Number(b.priority)-Number(a.priority)||a.distance-b.distance).map(s=>{
  if(used.some(x=>abs(s.left-x)<spacing))return '';
  used.push(s.left);
  return '<span class="'+s.tone+'" style="left:'+s.left.toFixed(1)+'%">'+s.title+'<small>'+Math.round(s.distance)+' m</small></span>'
 }).join('')
}
function chartLight(){
 if(!quest||!roaming()||filmActive()||mode==='panorama')return;
 compassLight();
 const mark=(p,tone)=>{
  const a=elapsed*2,v=plus(p,[0,2.91+.16*sin(a),0]);
  if(rangeXZ(p,P.pos)>42)return;
  glow(v,.79,tone,.93);
  let A=plus(v,[0,.315,0]),D=sub(v,[0,.315,0]),R=mul(camRight,.152);
  ribbon(A,plus(v,R),D,sub(v,R),tone,1.41,1.29);
  for(let j=0;j<8;j++){
   const u=(elapsed*.271+j*.125)%1;
   glow(plus(p,[.68*sin(a+j),1.44+1.836*u,.68*cos(a+j)]),.091,tone,1-u)
  }
 };
 if(!quest.papers.includes(zone))mark(scrollSpot(zone),ice);
 if(inhabitants[zone])mark(npcSpot(zone),sunGold);
 if(refractions[zone]&&!quest.prisms.includes(zone))mark(bellSpot(zone),emerald);
 if(bellSongs[zone]&&!quest.chimes.includes(zone))mark(bellSpot(zone),emerald)
}
let chartLeaf=0,previewLand=0,chartLayer=0,returnChart=null;
const chartSeas=['沉钟王国','沉鲸列岛','索海旧城'];
const chartRelics={5:'潮汐盏',9:'旅人的靴',14:'星之核',15:'蔷薇刻印',21:'青铜铆钉',28:'百家姓帖',37:'珠母扣'};
const chartWardens={4:0,8:1,13:2,20:4,27:5,30:6,36:7,43:8,47:9};
const chartIslands=()=>lands.map((_,i)=>i).filter(i=>chartLeaf===0?i<=16:chartLeaf===1?i>=16&&i<=32||[0,5,9].includes(i):i>=32||i===26);
const chartGoal=()=>lands[quest.pin]?quest.pin:defaultGoal();
const chartHabitat=i=>FieldGuide.habitats.find(h=>h.isle===i);

// Each chart is an affine projection of the world. This also puts a moving
// player, a fallen ember, and the patrols on their actual bridge segments.
const atlasTall=matchMedia('(max-aspect-ratio: 3/2)');
function chartPoint([x,y,z]){
 let [a,b]=chartLeaf===2?[77+(x-213)*1.235,54+(z+112)*1.35]:chartLeaf===1?[395+x*1.34,54+(z+15)*.97]:[450+x*1.87,55+(z+237)*1.06];
 return [a,b*(atlasTall.matches?1.21:1)]
}
const xyText=p=>chartPoint(p).map(v=>v.toFixed(1)).join(' ');
// Label anchors avoid crossings, watch posts and the narrow central causeways.
const chartLabels=[
 {0:[37,1],1:[38,1],2:[-39,8],4:[-39,-4],6:[39,8],8:[39,-5],10:[35,-26],11:[37,0],12:[27,-29],13:[40,0],14:[0,-43],15:[0,-43],16:[39,0]},
 {0:[0,-44],5:[38,-1],9:[38,0],16:[36,12],17:[0,-44],19:[41,-3],23:[37,24],24:[0,-44],26:[-40,-13],28:[39,14],29:[40,8],30:[43,0],31:[39,0]},
 {32:[0,-43],33:[14,48],34:[-37,-2],35:[-38,0],36:[43,-2],37:[40,0],38:[0,-43],39:[0,-44],40:[-40,3],42:[0,-45],43:[41,3],45:[39,-1],47:[0,-48]}
];
const atlasGlyphs={
 close:'M6 6l12 12M6 18 18 6',
 island:'M2 18l6-10 3.8 5L16 6l6 12ZM15 7.5 18 12l1.5-1.2M2 21h13m3 0h3',
 target:'M12 2v5m0 10v5M2 12h5m10 0h5M20 12a8 8 0 1 0-16 0 8 8 0 1 0 16 0ZM12 12h.01',
 goal:'M12 2 21 12 12 22 3 12ZM12 9l2.5 3-2.5 3-2.5-3Z',
 eye:'M2 12Q12-3 22 12Q12 27 2 12ZM15.5 12a3.5 3.5 0 1 0-7 0 3.5 3.5 0 1 0 7 0Z',
 scroll:'M5 18V5a2 2 0 0 1 2-2h13a2 2 0 0 0-2 2v13a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3h10a3 3 0 0 0 3 3M9 8h5m-5 4h3',
 camera:'M4 7h4l1.7-3h4.6L16 7h4q2 0 2 2v9q0 2-2 2H4q-2 0-2-2V9q0-2 2-2ZM16 13a4 4 0 1 0-8 0 4 4 0 1 0 8 0ZM19 10h.1',
 jewel:'M3 9l4-5h10l4 5-9 12ZM3 9h18M9 9l3-5 3 5-3 12Z',
 pin:'M19 9c0 5-7 12-7 12S5 14 5 9a7 7 0 0 1 14 0ZM14.5 9a2.5 2.5 0 1 0-5 0 2.5 2.5 0 1 0 5 0Z',
 clear:'M3 3l18 18M5.7 6A7 7 0 0 0 5 9c0 5 7 12 7 12s2-2 4-5m2-3a9 9 0 0 0 1-4A7 7 0 0 0 9 2.7',
 fire:'M13 2c2 6-2 7 1 10 2-1 3-3 3-5 6 7 2 14-5 14-5 0-9-5-7-11 1 2 2 3 3 3-1-5 5-7 5-11ZM12 16q-5 6 0 5t0-5Z',
 jump:'M8 11 12 2l4 9-4 5ZM6 13c-6 1-5 4 1 5 3 1 7 1 10 0 6-1 7-4 1-5M8 21q4 1 8 0',
 check:'M4 12l5 5L20 6',
 bell:'M4 17q2-2 2-8a6 6 0 1 1 12 0q0 6 2 8ZM9 20q3 3 6 0M12 1v2M7 14h5',
 prism:'M12 2 14 9 21 12 14 15 12 22 10 15 3 12 10 9ZM18 3v4m-2-2h4',
 fort:'M4 5 12 2l8 3v6q0 6-8 11-8-5-8-11ZM8 10l4-3 4 3m-8 4 4-3 4 3',
 gate:'M2 5q10 3 20 0M4 10h16M7 7l-1 13M17 7l1 13M12 7v3',
 boss:'M5 12 3 5l6 4 3-6 3 6 6-4-2 7-3 2-1 5-3 2-3-2-1-5ZM9 13l1.5 1M15 13l-1.5 1',
 lock:'M5 10h14v10H5ZM8 10V7a4 4 0 1 1 8 0v3M12 14v2',
 route:'M8 17a3 3 0 1 1-6 0 3 3 0 1 1 6 0ZM22 7a3 3 0 1 1-6 0 3 3 0 1 1 6 0ZM8 17h9c4 0 4-5 0-5H7c-4 0-4-5 0-5h9',
 person:'M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0ZM4 20v-1a8 5 0 0 1 16 0v1',
 loss:'M12 2c1 4 7 8 7 12a7 7 0 0 1-14 0c0-4 6-8 7-12ZM9 14q0 3 3 3',
 patrol:'M5 22V2M6 4L13 3L19 6L22 4L21 14L16 16L9 13H6',
 player:'M12 2 21 21 12 17 3 21Z'
};
const atlasIcon=id=>'<svg class="coastalIcon" aria-hidden="true" viewBox="0 0 24 24"><path d="'+atlasGlyphs[id]+'"/></svg>';
const atlasUse=id=>'<use href="#atlas-'+id+'" x="-12" y="-12"/>';
function chartShapes(){
 // Use the glyph's own stroke: SVG <use> has a separate style tree.
 return '<defs>'+Object.entries(atlasGlyphs).map(([k,d])=>'<path stroke="currentColor" fill="'+(k==='player'?'currentColor':'none')+'" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.94" id="atlas-'+k+'" d="'+d+'"/>').join('')+
 ` <path id="mark-seal" d="M-16-17L-9-18 12-17 17-14 18 4 16 16-10 18-17 15-18-10Z"/>
 <path id="mark-jade" d="M-5-20L2-22 20-5 22 1 6 19 0 22-21 4-21-2Z"/>
 <path id="mark-round" d="M-17-9C-15-15-9-19-2-19Q9-20 16-11C23 1 17 16 6 18Q-9 22-17 10Q-21 1-17-9Z"/>
 <linearGradient id="chartRidge" x2="0" y2="1">
  <stop stop-color="#214451"/><stop offset=".52" stop-color="#547875"/><stop offset="1" stop-color="#708779" stop-opacity=".08"/>
 </linearGradient>
 <linearGradient id="chartSun" x2=".17" y2="1">
  <stop stop-color="#b7381e"/><stop offset="1" stop-color="#e47842"/>
 </linearGradient>
 <pattern id="chartScales" patternUnits="userSpaceOnUse" width="36" height="18">
  <path d="M0 18Q18-4 36 18M-18 9Q0-13 18 9Q36-13 54 9M0 0Q18 22 36 0M0 18Q18 3 36 18M-18 9Q0-7 18 9Q36-7 54 9" fill="none" stroke="#4b756e" stroke-width=".85"/>
 </pattern>
 <g id="chartPine">
  <path d="M-2 3L0-7-3-11 1-16 0-25M0-4L5-12 10-12M-1-6-7-8" fill="none" stroke="#503c29" stroke-width="1.7"/>
  <path fill="#284e44" d="M-1-27Q3-26 4-22L9-20 -2-19 -8-21ZM-7-19Q-2-16-1-13L-14-12 -10-15ZM6-16L11-14 16-10H2ZM-8-12 0-8-2-6-16-6Z"/>
  <path d="M-6-21L0-24 5-21M3-13L7-14 11-13M-11-8L-7-10-4-8" stroke="#88a18a" stroke-width="1.2" fill="none"/>
 </g>
 <g id="chartTower">
  <path fill="#f6e5b7" stroke="#785332" d="M-9 3v-12h2v-12h2v-10H5v10h2v12h2V3Z"/>
  <path fill="#273f43" d="M-16-10Q-9-8 0-16Q9-8 16-10L10-6H-10ZM-13-21Q-9-19 0-27Q9-19 13-21L8-18H-8ZM-10-32Q-4-31 0-37Q4-31 10-32L5-29H-5ZM-2 3v-7h4v7Z"/>
  <path d="M0-37v-7M-4-17v5M4-17v5M-6-5V3M6-5V3" stroke="#994b2c" stroke-width="1.8"/>
 </g>
 <g id="chartTorii">
  <path d="M-9 4l2-25M9 4 7-21M-14-14H14M-16-23Q0-19 16-23" stroke="#ac4026" stroke-width="3.7" fill="none"/>
  <path d="M-17-26Q0-22 17-26M-12 3H12" stroke="#3c4039" stroke-width="3" fill="none"/>
 </g>
 <g id="chartReef"><path fill="none" stroke="#b1543d" stroke-width="2.9" stroke-linecap="round" d="M0 0v-22M0-4l-7-6v-6M0-10l6-6v-9M6-17h5M-7-11h-5"/></g>
 <g id="chartDistant">
  <path d="M-6 2Q10-3 18-2Q34-4 42 1L26 3H10ZM3 5H23L18 6H6Z" fill="#fff2d2"/>
  <path d="M4 1Q6-3 15-9L19-4 23-11 29-12 36 1Z" fill="#446063"/>
 </g>
 <g id="chartMountains">
  <path d="M-38 0L-13-41-2-29 26-70 36-61 55-80 69-65 75-45 83-50 119-104 135-92 150-62 161-67 174-43 206-72 215-66 235-31 247-40 286-6Z" fill="url(#chartRidge)" opacity=".48"/>
  <path d="M-30 4L0-18 8-45 15-53 26-49 43-22 59-42 68-40 94-95 105-98 117-92 129-61 136-63 146-45 164-32 171-11 203-44 214-36 235-39 246-21 275-3Z" fill="url(#chartRidge)"/>
  <path d="M66-11 77-35 89-53 96-90 108-96 103-82 113-77 102-65 99-48 95-52 82-23M11-49 13-29 8-18 24-35 26-47 19-50M218-28 231-33 208-11Z" fill="#f7eac7" opacity=".61"/>
  <path d="M24-45L36-21 36-13M39-16 51-26 59-40 66-38M121-78 116-74 124-62 126-47 142-36M119-54 117-46 125-29M93-93 71-37 60-22M96-42 105-55 110-74M105-31 110-49 116-57M132-49 145-39 150-23M181-18 199-41 202-35 190-19M222-26 233-36 242-20M6-19 15-34 17-48" stroke="#1d393e" stroke-width="1.6" fill="none"/>
  <path d="M0-9H97L41-6H7M89-18h65l-43 1M108-29h87l-71 4 28 1H91L107-26ZM68-54h44l-29 2H45M141-6h130l-93 3H83" fill="#fff2ce" opacity=".91"/>
  <use href="#chartPine" transform="translate(45 -10) scale(.86)"/><use href="#chartPine" transform="translate(59 -13) scale(1.16)"/>
  <use href="#chartTower" transform="translate(205 -20) scale(.93)"/>
 </g>
 <g id="atlas-cloud" fill="none" stroke="#937042" stroke-width="1.2" stroke-linecap="round">
  <path d="M-78 5H19Q25 5 25 0Q25-7 18-7Q13-7 13-3Q13 0 16 0M-42-2H3C0-25 36-27 38-5C57-11 57 5 48 5H34M32 0H81M-19 12H58"/>
 </g>
 <g id="atlas-sails">
  <path d="M-17-3Q0 0 18-3L11 3H-10Z" fill="#463a28"/>
  <path d="M1-36V-4M-9-27H12M-16 6H10M-20 9H18M7 12H21" fill="none" stroke="#614b30" stroke-width="1.2"/>
  <path d="M-8-26H11Q1-16 8-7H-10Q-16-18-8-26Z" stroke="#796044" fill="#f7e5bc"/>
  <path d="M-10-21H7M-12-16H6M-12-11H6M2-36L-10-33 2-31" stroke="#ae5a31" fill="none"/>
 </g>
 <g id="atlas-birds" fill="#243f49"><path d="M0 2Q11 2 14 8Q22 1 34 4Q21 5 14 13Q10 6 0 2M28-10Q38-10 43-5Q51-11 61-8Q48-7 43-1Q39-7 28-10M43 12Q50 11 54 15Q60 9 68 11Q58 13 55 18Z"/></g>
 </defs>`
}

// Soft contour rings around a broken coastline. All paths use deterministic
// world seeds, independent of the random stream used by encounters.
function bankOutline(seed,rx,ry,steps=17){
 const p=[];
 for(let j=0;j<steps;j++){
  const a=TAU*j/steps,r=1+.13*sin(a*3+seed)+.112*cos(a*5-seed*4.7)+.092*sin(a*7.0+seed*21);
  p.push([rx*cos(a)*r,ry*sin(a)*r])
 }
 const mid=j=>p[j].map((v,k)=>((v+p[(j+1)%steps][k])/2).toFixed(1)).join(' ');
 return 'M'+mid(steps-1)+'Q'+p.map(([a,b],j)=>a.toFixed(1)+' '+b.toFixed(1)+' '+mid(j)).join(' ')+'Z'
}
function atlasBanks(i){
 const [,,,r,,,,biome]=lands[i];
 const shore=bankOutline(i+1,24+r*.96,12+r*.56);
 const top=bankOutline(i+1,20+r*.89,10+r*.48);
 const tint=chartLeaf===2?['#719a87','#878d91','#92aba8'][biome]:['#8eaa98','#d79e69','#b3ac76'][biome];
 const building=[0,3,4,7,8,10,12,13,16,18,23,25,30,31,32,33,35,39,40,46,47].includes(i);
 const front=chartLeaf===2?'Reef':'Pine';
 const stand=(id,x,y,s)=>'<use href="#chart'+id+'" transform="translate('+x+' '+y+') scale('+s+')"/>';
 const side=chartLabels[chartLeaf][i]?.[0]>0?-1:chartLabels[chartLeaf][i]?.[0]<0?1:i%3===0?-1:1;
 let features=stand(front,-side*27,-3,.73)+stand(front,side*18,-3,.8);
 if(building)features+=stand([10,0,7,32,23,40].includes(i)?'Torii':'Tower',side*26,-4,.81);
 else features+=stand(front,side*25,-7,.97)+stand(front,side*32,-2,.53);
 const band=(s,c,stroke,w,dy=0)=>'<use href="#bank-'+i+'" transform="translate(0 '+dy+') scale('+s+')" fill="'+c+'" stroke="'+stroke+'" stroke-width="'+w+'"/>';
 return '<g transform="translate('+xyText(lands[i])+')"><defs><path id="bank-'+i+'" d="'+shore+'"/></defs>'+
  band('1.26 1.49','#efe2b34d','#6e8d894f',.9)+band('1.13 1.28','none','#ffefcc',1.6)+
  band('1','#847150','#655539',1.2,3.4)+band('1','#f3dba6','#765b37',1.15)+
  '<path fill="'+tint+'" d="'+top+'"/><path fill="#f7ebc4" opacity=".37" transform="translate(2 -2) scale(.74)" d="'+top+'"/>'+
  '<path d="M-36 2l4 4 4-2 5 3m-4 5 8 2M19 11l5-5 7 3 4-3" fill="none" stroke="#76603b" opacity=".68"/>'+features+'</g>'
}

// A small engraved sky-whale and the city carried between its fins.
function whalePrint(){
 const pos=chartLeaf===0?'translate(682 447) scale(.93)':chartLeaf===1?'translate(681 444) scale(.88)':'translate(715 122) scale(.77)';
 return `<g transform="${pos}" stroke="#2e4f56" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" opacity=".56">
  <use href="#chartTower" transform="translate(-25 -25) scale(.93)"/><use href="#chartTower" transform="translate(-7 -25) scale(.62)"/>
  <use href="#chartPine" transform="translate(-43 -24) scale(1.1)"/><use href="#chartTorii" transform="translate(12 -20) scale(.79)"/>
  <path d="M-110 4C-107-25-48-40 3-21C47-4 72 30 97-5Q90-32 106-54Q110-23 105-8Q118-29 146-28Q137-14 115-7C103-1 95 34 64 35Q35 37-4 31Q-38 58-63 50L-39 32Q-101 34-110 4Z" fill="#6a8d8a"/>
  <path d="M-109 5Q-95 29-26 15Q29 12 64 33Q41 36 1 27Q-30 54-62 49L-39 32Q-101 34-109 5Z" fill="#f5e3ba"/>
  <path d="M-100 13Q-86 29-39 23M-97 19Q-86 29-51 28M-86 11h2M-39 32l28-11M-44-24Q-59-47-48-51M-44-26Q-37-40-28-44M-46-27Q-69-42-76-37M-36-34l4 3M-50-58l2-3M-67-47l-4-2M-4-13l18 8m-22 1 9 4M-88 46h18M-5 41h48M12 45h9M-115-21h-17m206-7h8" fill="none"/>
  <path d="M-73-13Q-12-34 25-2M-54-7Q-26-16-10-12M27 4Q58 30 83 12M-60 45L-33 37M-58 49L-31 41M99-9L103-37M112-11L133-23" fill="none" stroke="#f6e7bd"/>
  <ellipse cx="-89" cy="3" rx="3.5" ry="2.5" fill="#f6e7bd"/><circle cx="-90" cy="3" r="1"/>
  <path d="M-110 64H92M-140 68h65M-74 71h118M6 76h54M75 70h37" fill="none" stroke-width=".89"/>
 </g>`
}
function tidesUnderlay(){
 const scaleY=atlasTall.matches?1.21:1;
 let sea=chartShapes()+'<g aria-hidden="true" transform="scale(1 '+scaleY+')">';
 const stamp=(name,x,y,s,opacity)=>'<use href="#'+name+'" transform="translate('+x+' '+y+') scale('+s+')" opacity="'+opacity+'"/>';
 // Hand-cut mountain blocks and a vermilion sun sit in the negative space
 // beyond each sea. They never share a hit surface with the island labels.
 const [x,y,rx,ry]=[[704,119,769,47],[287,130,422,50],[31,248,162,173]][chartLeaf];
 sea+='<circle cx="'+rx+'" cy="'+ry+'" r="32" fill="url(#chartSun)" opacity=".72"/>'+
  stamp('chartMountains',x,y,.91,.63)+stamp('atlas-cloud',rx-51,ry+12,.82,.56)+stamp('atlas-birds',rx-103,ry-6,.76,.71);
 if(chartLeaf!==2)sea+=stamp('chartMountains',-28,485,.98,.61)+stamp('atlas-cloud',170,456,.83,.63)+stamp('atlas-birds',111,389,.74,.65);
 else sea+=stamp('chartMountains',681,528,.84,.63)+stamp('atlas-cloud',745,489,.71,.68)+stamp('atlas-birds',729,427,.67,.78);
 for(const [cx,cy,rx,ry] of [[-68,42,264,212],[870,583,340,177],[536,-115,299,221],[126,605,320,132]]){
  const shape=bankOutline(cx+cy,rx,ry,36);
  sea+='<g transform="translate('+cx+' '+cy+')"><defs><path id="sound-'+rx+'" d="'+shape+'"/></defs><use href="#sound-'+rx+'" fill="url(#chartScales)" opacity=".15"/>';
  for(const s of [.75,.88,.96,1,1.12,1.17])sea+='<use href="#sound-'+rx+'" transform="scale('+s+')" fill="none" stroke="#517d78" opacity=".36" stroke-width="1.1"/>';
  sea+='</g>'
 }
 for(let j=0;j<72;j++){
  const px=(16+((j*173.81)%876)).toFixed(1),py=((j*127.47)%568).toFixed(1),s=(.51+.35*cos(j*13.78)).toFixed(2);
  if(j%6===0)sea+=stamp('chartDistant',px,py,s,.48);
  else sea+='<path transform="translate('+px+' '+py+') scale('+s+')" fill="none" stroke="#517576" opacity=".37" stroke-width="1.64" stroke-linecap="round" d="M-15 0q7 3 12 0t12 0 14 0M-5 6H8"/>'
 }
 sea+=whalePrint()+stamp('atlas-sails',chartLeaf===2?100:chartLeaf===1?760:241,chartLeaf===2?449:chartLeaf===1?371:476,1,.85);
 sea+='</g>'+ `<g transform="translate(52 64)" stroke="#805630" fill="none" opacity=".92">
  <circle r="28" stroke-width="1.3"/><circle r="24" stroke-dasharray="1 4.03" stroke-width="3.5"/>
  <circle r="19" opacity=".6"/><path d="M-17-17L17 17M-17 17 17-17M-31 0H31M0-31V31" stroke-width="1.2" opacity=".73"/>
  <path fill="#254551" d="M-31 0 0-4 31 0 0 4Z"/><path d="M0-28 7 0 0 28-7 0Z" stroke-width="1.45" fill="#fff0ca"/>
  <path d="M0-28 7 0-7 0Z" stroke="#8a2c20" fill="#ae3620"/><circle r="3" fill="#e8bd72"/>
  <text y="-34" font-size="21" stroke="none" fill="#402b1a" text-anchor="middle">北</text>
 </g>`;
 return sea
}

function chartFlag(k){
 const [, , , , ,foe,kind]=lands[k],alt=chartHabitat(k);
 const lit=quest.fires.includes(k),camp=kind==='fire'||kind==='gate',guardian=k in chartWardens;
 const fight=foe>=0||reinforcements[k]||seats[k],guarded=fight&&!held(k);
 const relic=chartRelics[k],found=quest.taken.includes(k);
 const bell=kind==='chime'||kind==='prism',tuned=kind==='chime'?quest.chimes.includes(k):quest.prisms.includes(k);
 let type=guardian?'首领':camp?'余火':kind==='chime'?'分钟':kind==='prism'?'镜灯':relic?'遗物':'据点';
 let state=guardian||type==='据点'?(guarded?'待平定':'已平定'):camp?(lit?'已点亮':'未点亮'):kind==='chime'?(tuned?'已调律':'未调律'):bell?(tuned?'已点亮':'未点亮'):(found?'已拾取':'未拾取');
 let icon=lit?'fire':guardian&&guarded?'boss':bell&&!tuned?kind==='prism'?'prism':'bell':guarded?'fort':relic&&!found?'jewel':camp?'fire':'check';
 let color=lit?'amber':guarded&&['fort','boss'].includes(icon)?'coral':icon==='jewel'||icon==='prism'||icon==='bell'?'violet':camp?'quiet':'sea';
 let quiet=false,done=false;
 if(chartLayer){
  quiet=chartLayer===1?!relic:chartLayer===3?!alt:false;
  done=chartLayer===1?found:chartLayer===2?quest.papers.includes(k):alt&&FieldGuide.known(alt.id);
  icon=quiet?'island':done?'check':['','jewel','scroll','camera'][chartLayer];
  color=quiet?'quiet':done?'sea':chartLayer===2?'azure':'violet'
 }
 const badge=guardian?'boss':camp?'fire':kind==='chime'?'bell':kind==='prism'?'prism':relic?'jewel':'fort';
 return {icon,color,quiet,done,lit,guarded,alt,camp,type,state,badge}
}
function islandMarker(k){
 const {icon,color,quiet,done,alt}=chartFlag(k);
 const title=chartLayer===3&&alt?alt.name:lands[k][4];
 const [x,y]=chartLabels[chartLeaf][k]||[0,42];
 const portal=Math.floor(k/16)!==chartLeaf;
 const w=title.length*21+(portal?19:0)+16,beg=x-(x<0?w:x>0?0:w/2);
 const angle=chartLeaf===0?180:chartLeaf===2?-90:k===32?90:0;
 const square=['boss','fort','scroll'].includes(icon),diamond=['jewel','prism','bell'].includes(icon);
 const cut=k===zone?'round':square?'seal':diamond?'jade':'round';
 const ink='M0-13L8-14 3-16H'+(w-4)+'L'+w+'-8 '+(w-4)+'-9 '+w+' 6 '+(w-3)+' 15H16L22 14 0 15 3 8 0 9 2-2Z';
 return '<g class="atoll '+color+(quiet?' quietIsle':done?' recorded':'')+'" id="atoll-'+k+'" role="option" aria-label="'+lands[k][4]+'" data-isle="'+k+'" onclick="inspectLand('+k+')" transform="translate('+xyText(lands[k])+')">'+
  '<circle class="isleHit" r="30" fill="transparent"/>'+
  '<g class="islandBadge"><circle class="choiceHalo" r="28"/><path class="choiceRing" d="M-26-7Q-23-26-4-26M5-26Q24-24 26-6M26 6Q22 27 5 26M-5 26Q-23 25-26 7"/>'+
  '<use class="markerShadow" href="#mark-'+cut+'" y="1.7"/><use class="badgeFace" href="#mark-'+cut+'"/>'+
  '<g class="badgeArt">'+atlasUse(icon)+'</g>'+
  (k===zone?'<g class="youAreHere" transform="rotate('+(-camera.yaw*180/PI)+')">'+atlasUse('player')+'</g>':'')+
  '<g class="goalSign" transform="translate(18 -17)"><path d="M0-11 10 0 0 11-10 0Z"/><path d="M0-5 4 0 0 5-4 0Z"/></g></g>'+
  '<g class="islandName" transform="translate('+beg+' '+y+')"><path class="namePlate" d="'+ink+'"/>'+
  (portal?'<path class="portalMark" transform="translate(16 0) rotate('+angle+')" d="M0 8V-7m-6 6 6-6 6 6"/>':'')+
  '<text x="'+(w/2+(portal?9.5:0))+'" y="7.5">'+title+'</text></g></g>'
}
function chartLoss(){
 if(!quest.loss)return -1;
 return lands.reduce((best,p,i)=>rangeXZ(p,quest.loss.pos)<rangeXZ(lands[best],quest.loss.pos)?i:best,0)
}
function chartRoutes(ids){
 let lane='',locked='',posts='';
 for(const [a,b] of paths){
  if(!ids.includes(a)||!ids.includes(b))continue;
  const segment='M'+xyText(lands[a])+'L'+xyText(lands[b]);
  if(isLocked(a,b)){
   locked+=segment;
   const mid=mul(plus(centre(a),centre(b)),.5);
   posts+='<g class="mapLock" transform="translate('+xyText(mid)+')"><circle r="11.5"/><g transform="scale(.8)">'+atlasUse('lock')+'</g></g>'
  }else lane+=segment
 }
 if(!chartLeaf)for(const {spot,n,name} of watches){
  if(!quest.patrols.includes(n))posts+='<g class="mapWatch" transform="translate('+xyText(spot)+')"><title>'+name+'</title><circle r="10.5"/><g transform="scale(.71)">'+atlasUse('patrol')+'</g></g>'
 }
 const fallen=chartLoss();
 if(ids.includes(fallen)){
  const [x,y]=chartPoint(quest.loss.pos),[a,b]=chartPoint(lands[fallen]);
  posts+='<g class="mapLoss" transform="translate('+x+' '+y+')">'+(hypot(x-a,y-b)<33?'<path d="M0 0l-25-22"/><g transform="translate(-25 -22)">':'<g>')+'<circle r="11"/><g transform="scale(.71)">'+atlasUse('loss')+'</g></g></g>'
 }
 return '<g class="bridgePaths"><path class="roadBorder" d="'+lane+locked+'"/><path class="roadOpen" d="'+lane+'"/><path class="bridgePlanks" d="'+lane+'"/><path class="roadClosed" d="'+locked+'"/><g id="chartCourse"></g></g>'+posts
}
function chartCourse(route,ids){
 let d='',last=-1;
 for(const k of route){
  if(ids.includes(k)){
   if(last>=0)d+='M'+xyText(lands[last])+'L'+xyText(lands[k]);
   last=k
  }else last=-1
 }
 return d
}
function mapLine(d,tracking){
 if(!d)return '';
 return '<g class="'+(tracking?'trackedLine':'previewLine')+'"><path class="roadBorder" d="'+d+'"/><path d="'+d+'"/><path class="currentDots" d="'+d+'"/></g>'
}
function chartBlock(i){
 const full=routeBetween(zone,i,true);
 for(let j=1;j<full.length;j++){
  const {i:a,j:b}=roads.find(r=>r.i===full[j-1]&&r.j===full[j]||r.j===full[j-1]&&r.i===full[j]);
  if(isLocked(a,b))return b===32?'先完成一个王钟结局':b>32?deepLock(a,b):gateNeed(a,b)
 }
 return '此处暂时无法通行'
}
function chartDetail(i,route){
 const l=lands[i],flag=chartFlag(i),seen=quest.seen.includes(i),found=quest.papers.includes(i);
 const here=i===zone,pinned=quest.pin===i,locked=!route.length;
 const photo=flag.alt&&FieldGuide.known(flag.alt.id);
 const art=stationPrint[i];
 if($('chartImage').dataset.art!==art){
  $('chartImage').dataset.art=art;$('chartImage').src=printUrl(art)
 }
 $('chartTitle').textContent=l[4];
 $('chartType').innerHTML=atlasIcon(flag.badge)+'<span>'+flag.type+' · '+flag.state+'</span>';
 $('chartStatus').innerHTML='<span>'+atlasIcon(seen?'check':'island')+(seen?'已发现':'未到访')+'</span><span>'+atlasIcon('scroll')+(found?'手札已收':'手札未取')+'</span>';
 $('chartText').textContent=chartLayer===3&&flag.alt?flag.alt.hint:landmarks[i];
 let note='';
 if(chartLoss()===i)note=atlasIcon('loss')+'遗落残烬 · '+quest.loss.n;
 else if(flag.alt)note=(inhabitants[i]?atlasIcon('person')+inhabitants[i][1]+'　':'')+atlasIcon('camera')+flag.alt.name+' · '+(photo?'已收录':'待留影');
 else if(chartRelics[i])note=atlasIcon('jewel')+chartRelics[i]+(flag.guarded?' · 据点未平定':'');
 else if(i in chartWardens)note=atlasIcon('boss')+huntBook[chartWardens[i]][0];
 else if(inhabitants[i])note=atlasIcon('person')+inhabitants[i][1];
 else if(i===10)note=atlasIcon('gate')+'王印 '+seals()+' / 2';
 else if(l[6]==='prism')note=atlasIcon('prism')+'镜灯 '+quest.prisms.length+' / 3';
 else if(l[6]==='chime')note=atlasIcon('bell')+'分钟 '+quest.chimes.length+' / 3';
 $('chartNote').innerHTML=note;
 $('routeRead').classList.toggle('routeLocked',locked);
 const journey=here?activePath():route;
 const length=journey.reduce((d,k,n)=>n?d+rangeXZ(lands[k],lands[journey[n-1]]):0,0);
 const heading=locked?'道路未通':journey.length>1?(here?'从此出发':'行程')+' · '+(journey.length-1)+' 座桥 · 约 '+Math.round(length)+' 米':'当前位置';
 const next=locked?chartBlock(i):journey.length>1?'下一站　'+lands[journey[1]][4]:'身处此岛';
 $('routeRead').innerHTML=atlasIcon(locked?'lock':here?'target':'route')+'<span><small>'+heading+'</small><strong>'+next+'</strong></span>';
 const pin=$('pinButton'),jump=$('jumpButton');
 pin.disabled=!pinned&&(locked||here);jump.disabled=duel||!flag.lit;
 pin.innerHTML=atlasIcon(pinned?'clear':'pin')+(pinned?'取消追踪':locked?'道路封锁':here?'当前位置':'追踪此岛');
 jump.innerHTML=atlasIcon('jump')+(duel?'战斗中':flag.lit?'传送至此':flag.camp?'余火未亮':'此岛无余火');
 pin.setAttribute('aria-pressed',pinned);
 jump.title=duel?'战斗中无法传送':flag.lit?'传送到已点亮的余火':'此地没有已点亮的余火'
}
function drawChart(){
 const ids=chartIslands(),i=previewLand,goal=chartGoal(),graph=$('seaGraph'),root=$('atlas');
 const route=routeBetween(zone,i),listed=activePath();
 // Moving the cursor never rebuilds terrain. Layer changes replace just the stamps.
 const stamp=[chartLeaf,atlasTall.matches,zone,quest.loss?.pos,quest.fires,quest.taken,quest.cleared,quest.papers,quest.patrols,quest.chimes,quest.prisms,quest.endings,FieldGuide.tally()].join('/');
 const pageChanged=graph.dataset.page!==stamp;
 if(pageChanged){
  root.dataset.sea=chartLeaf;
  graph.dataset.page=stamp;
  graph.setAttribute('viewBox','0 0 900 '+(atlasTall.matches?702:580));
  graph.innerHTML=tidesUnderlay()+'<g class="atlasBanks" aria-hidden="true">'+ids.map(atlasBanks).join('')+'</g>'+chartRoutes(ids)+
   '<g id="chartIslets"></g>'+
   (ids.includes(zone)&&rangeXZ(P.pos,lands[zone])>lands[zone][3]?'<circle class="playerDot" transform="translate('+xyText(P.pos)+')" r="7"/>':'');
  for(const b of root.querySelectorAll('[data-chart-leaf]')){
   const n=Number(b.dataset.chartLeaf);
   b.setAttribute('aria-pressed',n===chartLeaf);
   b.id=n===(chartLeaf+1)%3?'chartPage':''
  }
  if(opts[selected]?.hasAttribute('data-chart-leaf'))select(opts.findIndex(b=>Number(b.dataset.chartLeaf)===chartLeaf),false)
 }
 if(pageChanged||Number(root.dataset.layer)!==chartLayer){
  root.dataset.layer=chartLayer;
  $('chartIslets').innerHTML=ids.map(islandMarker).join('');
  for(const b of root.querySelectorAll('[data-chart-layer]'))b.setAttribute('aria-pressed',Number(b.dataset.chartLayer)===chartLayer)
 }
 for(const k of ids){
  const el=$('atoll-'+k);
  el.classList.toggle('chartGoal',k===goal);
  el.classList.toggle('chartCurrent',k===zone);
  if((el.getAttribute('aria-selected')==='true')!==(i===k))el.setAttribute('aria-selected',i===k)
 }
 graph.setAttribute('aria-activedescendant','atoll-'+i);
 const trail=chartCourse(listed,ids),hint=i!==goal?chartCourse(route,ids):'';
 $('chartCourse').innerHTML=mapLine(trail,true)+mapLine(hint,false);
 const locator=$('chartGo');
 locator.disabled=!lands[goal];
 locator.innerHTML=atlasIcon('goal')+(lands[goal]?(lands[quest.pin]?'追踪':'目标')+' · '+lands[goal][4]:'暂无目标');
 chartDetail(i,route)
}
atlasTall.addEventListener('change',()=>{if(mode==='atlas'&&$('seaGraph'))drawChart()});
function inspectLand(i){
 if(!lands[i])return;
 if(!chartIslands().includes(i))chartLeaf=Math.floor(i/16);
 previewLand=i;chartHelp(false);sfx('nav');drawChart()
}
function chooseChartSpot(){
 const ids=chartIslands(),fits=k=>chartLayer===1?!!chartRelics[k]:chartLayer===3?!!chartHabitat(k):true;
 if(ids.includes(previewLand)&&fits(previewLand)&&(!chartLayer||Math.floor(previewLand/16)===chartLeaf))return;
 const choices=ids.filter(k=>fits(k)&&Math.floor(k/16)===chartLeaf);
 const todo=choices.find(k=>chartLayer===1?!quest.taken.includes(k):chartLayer===3?!FieldGuide.known(chartHabitat(k).id):false);
 const home=[0,16,32][chartLeaf];
 previewLand=todo??(choices.includes(home)?home:choices[0]??home)
}
function switchChart(step=1){
 chartLeaf=(chartLeaf+step+3)%3;chooseChartSpot();
 chartHelp(false);drawChart();sfx('paper')
}
function chartFilter(layer){
 chartLayer=layer;chooseChartSpot();chartHelp(false);drawChart();sfx('paper')
}
function locateChart(i){
 if(!lands[i])return;
 chartLeaf=Math.floor(i/16);inspectLand(i)
}
function markLand(){
 if(quest.pin===previewLand)quest.pin=-1;
 else if(previewLand===zone||!routeBetween(zone,previewLand).length)return;
 else quest.pin=previewLand;
 chartHelp(false);remember();sfx('nav');drawChart()
}
function selectPoint(dx,dy){
 const [x,y]=chartPoint(lands[previewLand]);let best=Infinity,pick=null;
 for(const i of chartIslands()){
  const [a,b]=chartPoint(lands[i]),v=(a-x)*dx+(b-y)*dy;
  if(v<=.5)continue;
  const side=abs((a-x)*dy-(b-y)*dx);
  const score=v+side*1.5+side*side/max(1,v)*.75;
  if(score<best){best=score;pick=i}
 }
 if(pick!==null)inspectLand(pick)
}
function chartHelp(open=$('chartGuide').hidden){
 $('chartGuide').hidden=!open;
 $('chartHelp').setAttribute('aria-expanded',open)
}
function tourChart(){
 returnChart={chartLeaf,previewLand,chartLayer};overflight()
}
function chartKeys(n){
 const dirs={KeyA:[-1,0],KeyD:[1,0],KeyW:[0,-1],KeyS:[0,1]};
 if(dirs[n])selectPoint(...dirs[n]);
 else if(n==='KeyE'||n==='KeyQ')switchChart(n==='KeyE'?1:-1);
 else if(n==='KeyR')warp(previewLand);
 else if(n==='KeyT')markLand();
 else if(n==='KeyV')tourChart();
 else if(n==='KeyG')locateChart(chartGoal());
 else if(n==='KeyC')locateChart(zone);
 else if(n==='Slash')chartHelp();
 else if(n==='Escape'&&!$('chartGuide').hidden)chartHelp(false);
 else return false;
 return true
}
function chartGuide(){
 const legend=[['player','当前位置'],['goal','旅途目标'],['fire','余火'],['fort','据点'],['boss','首领'],['patrol','巡队'],['jewel','遗物'],['bell','分钟'],['prism','镜灯'],['check','已完成'],['lock','道路封锁'],['loss','遗落残烬']];
 const keys=list=>list.map(([k,t])=>'<span>'+key(k)+t+'</span>').join('');
 return '<div id="chartGuide" hidden><strong>舆图图例</strong><div class="chartLegend">'+legend.map(([a,b])=>'<span class="mapSymbol-'+a+'">'+atlasIcon(a)+b+'</span>').join('')+'</div>'+
  '<div class="chartLines"><span>目标路线</span><span>预览路线</span><span>道路封锁</span></div>'+
  '<div class="chartKeyboard">'+keys([['WASD','选岛'],['Q / E','切换海域'],['T','追踪'],['R','传送'],['C','定位'],['G','查看目标'],['V','俯瞰'],['Tab','返回']])+'</div>'+
  '<div class="chartPad">'+keys([['左摇杆','选岛'],['LB / RB','切换海域'],['方向键','选择操作'],['A','确认'],['B','返回']])+'</div></div>'
}
function atlas(){
 if(returnChart){({chartLeaf,previewLand,chartLayer}=returnChart);returnChart=null}
 else{previewLand=zone;chartLeaf=Math.floor(zone/16);chartLayer=0}
 const layers=[['island','探索',quest.seen.length,lands.length],['jewel','遗物',quest.taken.length,Object.keys(chartRelics).length],['scroll','手札',quest.papers.length,lands.length],['camera','寻踪',FieldGuide.tally(),FieldGuide.habitats.length]];
 $('sheet').innerHTML='<div id="atlas"><article><header class="chartHead"><strong><svg class="atlasSeal" viewBox="0 0 28 34" aria-hidden="true"><path fill="#a03424" d="M1 2L25 1 27 31 3 33Z"/><path stroke="#ffeac2" stroke-width="1.7" fill="none" d="M5 5L23 4 24 28 6 29ZM9 8v6h10V8M14 7v7M9 19h3l-4 6M14 17v9m0-6 6 5M16 20l4-3"/></svg>墨海舆图</strong>'+
 '<nav aria-label="海域">'+chartSeas.map((name,n)=>'<button data-chart-leaf="'+n+'" onclick="switchChart('+n+'-chartLeaf)">'+name+'</button>').join('')+'</nav>'+
 '<button id="chartHelp" aria-label="查看图例与操作" aria-controls="chartGuide" aria-expanded="false" onclick="chartHelp()">'+atlasIcon('scroll')+'图例</button></header>'+
 '<div class="chartSea"><svg id="seaGraph" role="listbox" aria-label="岛屿" viewBox="0 0 900 580"></svg>'+
 '<div class="chartLocate"><button id="chartNow" title="定位当前岛屿" aria-label="定位当前岛屿" onclick="locateChart(zone)">'+atlasIcon('target')+'</button>'+
 '<button id="chartGo" onclick="locateChart(chartGoal())"></button></div><button id="chartFly" onclick="tourChart()" title="俯瞰王国">'+atlasIcon('eye')+'俯瞰</button></div>'+
 '<nav class="chartLayers" aria-label="舆图图层">'+layers.map(([icon,name,k,n],i)=>'<button onclick="chartFilter('+i+')" data-chart-layer="'+i+'">'+atlasIcon(icon)+name+'<span><b>'+k+'</b> / '+n+'</span></button>').join('')+'</nav>'+chartGuide()+'</article>'+
 '<section class="coast"><div class="chartArt"><img id="chartImage" draggable="false" alt=""><div><div id="chartType"></div><h2 id="chartTitle"></h2></div></div>'+
 '<div class="chartInfo"><div id="chartStatus"></div><p id="chartText"></p><div id="chartNote"></div><div id="routeRead" aria-live="polite"></div>'+
 '<div class="chartActs"><button id="pinButton" onclick="markLand()"></button><button id="jumpButton" onclick="warp(previewLand)"></button></div></div>'+
 '<button id="chartClose" title="收起舆图" aria-label="收起舆图" onclick="survey()">'+atlasIcon('close')+'</button></section></div>';
 drawChart();
 queueMicrotask(()=>{if(mode==='atlas'&&opts[0]?.hasAttribute('data-chart-leaf'))select(chartLeaf,false)})
}
