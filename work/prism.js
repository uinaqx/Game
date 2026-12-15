// Fold light across the three lacquer panels. Cells are indexed in board space (7 columns by 5).
const refractions={
 34:{name:'月白',sub:'玻璃窑',input:3,output:3,prisms:[[1,3,0],[1,1,0],[5,1,1],[5,3,1],[3,3,0]],
     wrong:[1,0,1,1,0],pearls:[[1,2],[3,1],[5,2]],walls:[[0,0],[3,2],[4,4],[6,0]],cue:'mirror1'},
 41:{name:'照影',sub:'螺钿坊',input:1,output:2,prisms:[[2,1,1],[2,4,1],[5,4,0],[5,0,1],[3,0,0],[3,2,1],[6,3,1],[1,3,0]],
     wrong:[0,1,0,1,1,1,0,1],pearls:[[1,1],[4,4],[5,3],[4,0],[3,1],[6,2]],walls:[[0,3],[2,0],[4,3],[6,1]],cue:'mirror2'},
 44:{name:'回天',sub:'漏天桥',input:4,output:2,prisms:[[1,4,0],[1,0,0],[6,0,1],[6,3,0],[2,3,1],[2,1,0],[4,1,1],[4,4,1],[5,4,0],[5,2,0],[0,2,1]],
     wrong:[1,0,0,1,0,1,1,1,0,1,1],pearls:[[1,2],[3,0],[6,1],[3,3],[2,2],[3,1],[4,2],[5,3]],walls:[[0,0],[2,4],[3,2],[6,4]],cue:'mirror3'}
};
let lightPanel=null;
function traceRay(pattern,angles){
 const points=[[-1,pattern.input]],passed=new Set(),pearls=new Set(),turns=[];
 let x=-1,y=pattern.input,dx=1,dy=0,cause='edge';
 for(let hops=0;hops<150;hops++){
  x+=dx;y+=dy;
  if(x<0||x>=7||y<0||y>=5){
   if(x===7&&pattern.output===y)cause=pearls.size===pattern.pearls.length?'lit':'dark';
   break
  }
  let key=[x,y,dx,dy].join('/');
  if(passed.has(key)){cause='loop';break}
  passed.add(key);
  const at=([a,b])=>x===a&&y===b;
  if(pattern.walls.some(at)){cause='wall';break}
  const id=pattern.pearls.findIndex(at);if(id>=0)pearls.add(id);
  const k=pattern.prisms.findIndex(at);
  if(k>=0){
   points.push([x,y]);turns.push(k);
   [dx,dy]=angles[k]?[dy,dx]:[-dy,-dx]
  }
 }
 if(cause!=='lit'&&cause!=='dark'){x-=dx*.52;y-=dy*.52}
 return {points:[...points,[x,y]],pearls,turns,cause}
}
function newGlass(){
 const def=refractions[zone];if(!def)return;
 lightPanel={def,turns:0,hint:-1,solved:false,angles:def.prisms.map((p,k)=>p[2]^def.wrong[k]),history:[]};
 keys={};queue=null;stick=[0,0];mode='prism';uiMode()
}
function turnGlass(k){
 if(mode!=='prism'||lightPanel.solved||!lightPanel.def.prisms[k])return;
 let m=lightPanel;
 m.hint=-1;m.angles[k]^=1;m.turns++;m.history.push(k);
 sfx('prism');paintGlass();select(m.solved?opts.length-1:k,false)
}
function reverseGlass(){
 const m=lightPanel;if(!m||m.solved||!m.history.length)return;
 const k=m.history.pop();m.turns--;m.angles[k]^=1;m.hint=-1;sfx('nav');paintGlass();select(k,false)
}
function hintGlass(){
 const m=lightPanel;if(!m||m.solved)return;
 const win=m.def.prisms.map(v=>v[2]);
 m.hint=traceRay(m.def,win).turns.find(i=>win[i]!==m.angles[i])??-1;
 paintGlass();sfx('paper');if(m.hint>=0)select(m.hint,false)
}
function glassKeys(code){
 if(mode!=='prism')return false;
 if(code==='KeyH'){hintGlass();return true}
 if(code==='Backspace'){reverseGlass();return true}
 if(code==='KeyR'){newGlass();return true}
 if(code.startsWith('Digit')){turnGlass((+code.slice(-1)+9)%10);return true}
 return false
}
// The etched board and mirror buttons use the same 60-unit pitch. Only the
// light path and pearl states need updating when a mirror turns.
const glassPoint=([x,y])=>[90+60*x,33+60*y];
function glassLattice(p){
 let art=`<defs>
  <linearGradient id="mirrorGold" x1="0" x2="1" y1=".3" y2=".62"><stop stop-color="#986236"/><stop offset=".44" stop-color="#ffe9a8"/><stop offset=".87" stop-color="#dda856"/><stop offset="1" stop-color="#b57736"/></linearGradient>
  <radialGradient id="pearlCold" cx=".36" cy=".27" r=".81"><stop stop-color="#d5e4db"/><stop offset=".28" stop-color="#8faeaa"/><stop offset=".7" stop-color="#4f716e"/><stop offset="1" stop-color="#21333a"/></radialGradient>
  <radialGradient id="pearlWarm" cx=".43" cy=".36" r=".79"><stop stop-color="#fffef1"/><stop offset=".5" stop-color="#fff9a9"/><stop offset=".91" stop-color="#e2a536"/><stop offset="1" stop-color="#c67a1f"/></radialGradient>
  <radialGradient id="litWash"><stop stop-color="#ffdf70" stop-opacity=".51"/><stop offset="1" stop-color="#ffcb44" stop-opacity="0"/></radialGradient>
  <pattern id="mirrorCells" x="60" y="3" width="60" height="60" patternUnits="userSpaceOnUse">
   <path fill="none" stroke="#d0a05b" stroke-opacity=".28" d="M0 0H60V60H0Z"/>
   <path fill="none" stroke="#dec997" opacity=".42" stroke-width=".85" d="M24 30h12m-6-6v12M0 5V0H5M55 0h5v5M0 55v5h5m50 0h5v-5"/>
   <path fill="#ac8a55" opacity=".57" d="M27 30l3-3 3 3-3 3Z"/>
  </pattern>
  <g id="mirrorStone">
   <path d="M-20-6L-10-19 8-20 19-9 20 7 9 19-9 20-20 9Z" fill="#0d161d" stroke="#85795f" stroke-width="1.2"/>
   <path d="M-17-6L-9-16 7-17 16-8 17 6 8 16-8 17-17 8Z" fill="#354049"/>
   <path d="M-17-6L-9-16 7-17 12-12 2-9-1-3-9-1-14 6Z" fill="#596365"/>
   <path d="M-8-8L8 8M-8 8L8-8" fill="none" stroke="#151d24" stroke-width="3.6"/>
   <path d="M-10-8L7 9M-8 9L8-7" fill="none" stroke="#a5a799" stroke-width="1.6"/>
  </g>
  <g id="mirrorCorner" fill="none" stroke="#c59c57" stroke-width=".94">
   <path d="M3 42V3H52M6 28V6H36M11 22H17V11H26M11 12L19 20M46 7v7h9v12"/>
   <path fill="#ecc177" d="M37 17l4 4-4 4-4-4Z"/>
  </g>
 </defs>
 <g aria-hidden="true">
  <path fill="url(#mirrorCells)" stroke="#cfa968" stroke-width=".78" d="M60 3H480V303H60Z"/>
  <path fill="none" stroke="url(#mirrorGold)" stroke-width=".9" d="M55 3V303M485 3V303"/>
  <use href="#mirrorCorner"/><use href="#mirrorCorner" transform="translate(540 0) scale(-1 1)"/>
  ${p.input===4?'<path d="M3 261V303H52M6 281V300H41" fill="none" stroke="#c59c57"/>':'<use href="#mirrorCorner" transform="translate(0 306) scale(1 -1)"/>'}
  <use href="#mirrorCorner" transform="translate(540 306) scale(-1)"/>
 </g>`;
 for(const cell of p.walls)art+='<use href="#mirrorStone" transform="translate('+glassPoint(cell).join(' ')+')"/>';
 art+=`<g id="glassRay" fill="none" stroke-linejoin="round" stroke-linecap="round">
  <polyline stroke="#df9046" stroke-opacity=".21" stroke-width="12"/>
  <polyline stroke="#feb74b" stroke-width="4.15"/>
  <polyline stroke="#fff2a8" stroke-width="1.93"/>
  <polyline class="rayTravel" stroke="#ffffed" stroke-width="2.8" stroke-dasharray="3 24"/>
 </g>
 <g id="beamStop"><path d="M0-7 1-2 6-4 3 0 7 4 2 3 0 8-2 2-7 4-4 0-7-5-1-2Z" fill="#e76439" stroke="#ffda8a" stroke-width=".8"/></g>`;
 p.pearls.forEach((point,i)=>{
  art+='<g class="mirrorPearl" id="pearl'+i+'" transform="translate('+glassPoint(point).join(' ')+')">'+
   '<circle class="pearlWash" r="28" fill="url(#litWash)"/><circle class="pearlRim" r="16" fill="none" stroke-width="1.19"/>'+
   '<path d="M0-21l3 5-3 3-3-3ZM0 21l3-5-3-3-3 3Z" class="pearlClaws"/>'+
   '<circle class="pearlCore" r="11" stroke-width="1.3"/><circle cx="-3" cy="-4" r="2.38" fill="#ffffe6"/>'+
   '<path class="pearlFlash" fill="#fff" d="M-6-16-4-7 4-6-4-4-6 3-7-4-15-6-7-7Z"/></g>'
 });
 return art+`<g class="glassPost" transform="translate(30 ${glassPoint([0,p.input])[1]})">
  <text y="-32">光源</text><circle r="29" fill="url(#litWash)"/><circle r="19.5" stroke-dasharray="2.5 3.63" stroke-width="3" stroke="#ffca6e" fill="none"/>
  <circle r="14" stroke="url(#mirrorGold)" fill="url(#pearlWarm)" stroke-width="2"/>
  <path d="M-7 0L-1 1 0 9 2 2 9 0 1-2 0-11-2-2Z" fill="#fff"/><path d="M18-5 25 0 18 5" fill="none" stroke="#fff1a2" stroke-width="2"/>
 </g>
 <g id="receiver" class="glassPost" transform="translate(510 ${glassPoint([0,p.output])[1]})">
  <text y="-32">镜灯</text><circle class="lanternHalo" r="30" fill="url(#litWash)"/>
  <g stroke="url(#mirrorGold)" stroke-width="1.6" stroke-linejoin="round">
   <path d="M-9-15Q-22 0-9 15H9Q22 0 9-15Z" class="lanternCore"/>
   <path d="M-4-14Q-10 0-4 15M4-14Q10 0 4 15M0 16V27M-5 24H5M0-24V-14" fill="none"/>
   <path d="M-12-15 0-21 12-15ZM-10 15 0 19 10 15Z" fill="#c2904d"/>
  </g><path stroke="#d04b34" stroke-width="4" d="M0 26V36"/>
 </g>`
}
function paintGlass(){
 const game=lightPanel,p=game.def,path=traceRay(p,game.angles);
 const line=path.points.map(t=>glassPoint(t).join(',')).join(' ');
 for(const ray of $('glassRay').children)ray.setAttribute('points',line);
 $('beamStop').setAttribute('transform','translate('+glassPoint(path.points.at(-1)).join(' ')+')'+(path.cause==='edge'?' scale(.5)':''));
 $('glassRoom').dataset.cause=path.cause;
 p.pearls.forEach((_,i)=>$('pearl'+i).classList.toggle('touched',path.pearls.has(i)));
 p.prisms.forEach((_,i)=>{
  const el=$('turn'+i);el.classList.toggle('guiding',game.hint===i);el.classList.toggle('lit',path.turns.includes(i));
  el.setAttribute('aria-label','第 '+(i+1)+' 面镜，'+(game.angles[i]?'左上至右下':'左下至右上')+(game.hint===i?'，提示镜片':''));
  el.style.setProperty('--angle',game.angles[i]?'45deg':'-45deg')
 });
 if(!game.solved&&path.cause==='lit'){
  game.solved=true;
  if(!quest.prisms.includes(zone)){
   quest.prisms.push(zone);quest.souls+=198;remember();game.prize=true;
   if(quest.prisms.length===3)award('glass')
  }
  sfx('rest');speak(p.cue)
 }
 $('glassCount').innerHTML='<span>明珠 <b>'+path.pearls.size+'</b> / '+p.pearls.length+'</span><span>转镜 <b>'+game.turns+'</b> 次</span>';
 const cues={wall:'石块挡住了光，试试从旁边绕过。',loop:'光在镜片之间来回折返。',dark:'镜灯接到了光，还差 '+(p.pearls.length-path.pearls.size)+' 颗明珠。',edge:'光越过了镜匣的边缘。'};
 $('glassTip').textContent=game.solved?(game.prize?'镜灯已亮 · 残烬 +198':'镜灯已亮，光已抵达彼岸。'):game.hint>=0?'将标出的第 '+(game.hint+1)+' 面镜转动一次。':cues[path.cause];
 $('glassUndo').disabled=game.solved||!game.history.length;
 $('glassHint').disabled=game.solved;
 $('glassLeave').textContent=game.solved?'收起镜匣':'离开';
 if(game.solved||game.hint>=0)glassManual(false)
}
function glassManual(open=$('glassKeys').hidden){
 $('glassGuide').setAttribute('aria-expanded',open);
 $('glassGuide').textContent=open?'查看原理':'操作指引';
 $('glassKeys').hidden=!open;$('glassGoal').hidden=open
}
function glassPanel(){
 const p=lightPanel.def;
 $('sheet').innerHTML='<div id="glassRoom"><header class="craftHead"><span>'+p.sub+'</span><h2>折光 · '+p.name+'</h2><div id="glassCount"></div></header>'+
  '<div id="mirrorframe"><div id="glassbox"><svg viewBox="0 0 540 306" id="lattice" aria-hidden="true">'+glassLattice(p)+'</svg>'+
  p.prisms.map(([x,y],i)=>'<button class="turnPrism" id="turn'+i+'" style="left:'+((90+x*60)/5.4)+'%;top:'+((33+y*60)/3.06)+'%" onclick="turnGlass('+i+')"><i></i><small>'+(i+1)+'</small></button>').join('')+
  '</div><aside><div id="glassGoal"><h3>引光入灯</h3><p>转动金镜，让光穿过全部明珠，再照进右侧的镜灯。</p>'+
  '<p>光线相交时会各自穿过，遇到石块则停下。</p></div>'+
  '<div id="glassKeys" hidden><h3>转镜法</h3><div class="craftKeyboard"><p>点按金镜，或用方向键选镜，按 Enter 旋转。</p><p>数字 1 至 9 和 0 依次对应前十面镜。</p><p>H 提示，退格撤回，R 重排。</p></div>'+
  '<div class="craftPad"><p>用方向键选镜，按 A 旋转。</p><p>X 撤回一步，Y 提示一面，B 离开。</p></div></div>'+
  '<p id="glassTip" aria-live="polite"></p></aside></div>'+
  '<div class="glassRow craftRow"><button id="glassUndo" onclick="reverseGlass()">撤回一步</button><button onclick="newGlass()">重新排列</button>'+
  '<button id="glassHint" onclick="hintGlass()">提示一面</button><button id="glassGuide" aria-expanded="false" aria-controls="glassKeys" onclick="glassManual()">操作指引</button>'+
  '<button id="glassLeave" onclick="resumeTour()">离开</button></div></div>';
 paintGlass()
}
