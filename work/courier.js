// 飞鸦急递. The nine letters form an edge decomposition of the kingdom's road graph.
// Positions, gate tests and the fastest flight all use arc length along the same route.
let courier=null;
const FlightPost=(()=>{
 const letters=[
  ['盐风捎信',[22,21,20,19],'初飞','clock','harbor',
   '把观星人的第一张海图送到白骨湾。','给阿爹','我把我们的船画得比星星还大。你认得它，就知道从哪儿回家了。',
   '白点代表渡鸦。把它移进圈内，再松开方向键。'],
  ['水底看戏',[40,39,44,45],'起伏','theatre','subsea',
   '戏班还差一位客人。带上末排的两张票。','给纸船匠','上回您说船上听得清锣，听不清唱。这回戏台转过来了，开场见。',
   '海里的青环带着顺流。穿过青环会自动加速，先松开加速键。'],
  ['云上红绳',[27,25,24,16,23,30,31],'爬升','whaleStreet','sunward',
   '穿过南边的雨，给鲸背上的信局送一卷红线。','给小满','别急着拿去捆信。先剪三尺扎辫子。你小时候戴红绳，我隔着一条街就认得。',
   '从归帆港一路爬升。高低环接得紧，试着减速对准金心。'],
  ['纸灯双渡',[20,18,17,22,23,29,24],'岔风','pool','harbor',
   '把工匠改好的灯架图送给纸灯渡的孩子。','给做灯的人','照图折就是只大螃蟹。右钳别粘死，风一来，它还会冲你招手。',
   '双环只取一个。小青环能借风，大铜环容易穿。入弯贴内侧，能少飞几米。'],
  ['浮字来函',[36,34,38,45,46,47],'浮游','stacks','undertow',
   '字正从纸上浮起来。趁它们还在，把信送进档案馆。','给抄书人','末行留了两个空格。母亲的乳名不在册上，她愿意亲手补进去。',
   '浮环会上下或左右移动。靠近时，再微调方向对准金心。'],
  ['潜潮夜航',[29,28,27,26,32,33,39,42,43],'连风','descent','pursuit',
   '随水道潜入深庭，给夜班看闸人带去新排班。','给守闸人','初一我替你。你只管上岸，赶在孩子吹蜡烛之前敲门。',
   '两岸的风会接力。让青环帮你跑直线，剩下的风留到潜潮埠以后。'],
  ['珊瑚点名',[39,38,37,36,35,34,33,40,41,42],'回旋','corals','subsea',
   '绕过珊瑚邮亭，替学堂的孩子送一页新点名簿。','给先生','最后一行是那条常来听课的小鱼。它还没学会答到，会朝您吐三个泡泡。',
   '留意转向提示，贴内侧省路。频繁换向会慢下来。'],
  ['一夜两季',[25,26,9,7,6,1,2,3,4,14,12,13],'竞逐','frostCourt','tempest',
   '从雨林飞到王城。送信人托你沿途捎一片红叶。','给北门的伙计','东边的枫树又红了。你铺子里那杆秤，今天可称得出一片叶子的分量？',
   '收翅能放慢速度。两环相隔很远时，提早横移，接近金心再松手。'],
  ['末班归舟',[17,16,0,1,10,11,12,15,8,7,10,3,5,19,18],'长程','bridge','sunward',
   '飞越两次王门，把末班船的船期送回退潮船坞。','给申伯','我今天还坐船头。鞋已经脱好，就等您喊一声开船。',
   '这趟会遇上所有风环。贴内线转弯，沿平缓的弧线穿环，能再快一点。']
 ];
 const ranks=['未投递','铜羽','银羽','金羽'];
 const STEP=1/120,STRIDE=6,RATE=1/(STEP*STRIDE),XMAX=5,YMAX=3.4;
 const ghostKey='ashmoon.courier.ghost';
 let routes=[],day='',choice=0,observer=null,showGhost=readValue(ghostKey)!=='0';
 const rng=seed=>()=>((seed=Math.imul(seed,1664525)+1013904223)>>>0)/4294967296;
 const pad=n=>String(n).padStart(2,'0');
 const seconds=t=>(Math.max(0,t)).toFixed(2)+' 秒';
 const time=(t,precise=false)=>{
  const n=Math.round(max(0,t)*1000);
  const decimal=String(n%1000).padStart(3,'0');
  return pad(Math.floor(n/60000))+':'+pad(Math.floor(n/1000)%60)+'.'+(precise?decimal:decimal.slice(0,2))
 };
 const sign=t=>(t<-.0005?'−':'+')+abs(t).toFixed(3);
 const stampNumber=i=>i===letters.length?'今':pad(i+1);
 const routeNames=r=>lands[r.ids[0]][4]+'　→　'+lands[r.ids.at(-1)][4];
 const heading=(a,b)=>atan2(b[2]-a[2],b[0]-a[0]);
 // Today's route is a deterministic simple path. Dead ends are valid destinations.
 function dayRoute(seed){
  const draw=rng(Math.imul(seed^(seed>>>16),0x9e3779b1)),adj=lands.map(()=>[]);
  for(const {i,j} of roads){adj[i].push(j);adj[j].push(i)}
  function visit(path){
   if(path.length===8)return path;
   const a=path.at(-1),b=path.at(-2),next=adj[a].filter(n=>!path.includes(n)&&
    (b===undefined||abs(turn(heading(lands[b],lands[a]),heading(lands[a],lands[n])))<1.89));
   while(next.length){
    const k=next.splice(Math.floor(draw()*next.length),1)[0],end=visit([...path,k]);
    if(end)return end
   }
  }
  const first=Math.floor(draw()*lands.length);
  for(let i=0;i<lands.length;i++){
   const line=visit([(first+i)%lands.length]);if(line)return line
  }
 }
 function manifest(){
  const today=dayKey();
  if(day!==today){
   day=today;const seed=Number(day.replaceAll('-','')),ids=dayRoute(seed);
   const special=['今日特递',ids,'变奏',stationPrint[ids.at(-1)],'letters',
    '信局每日重排一条航线。当天的蓝影只随当天的风。','给今天值班的信使',
    '廊下的灯还亮着，你的那份晚饭温在锅里。记得从后门进，别吵醒猫。',
    '每天零时（UTC）更换航线和纪录。今日特递不计入九封金羽。'];
   routes=[...letters,special].map((letter,i)=>makeRoute(letter,i,i===letters.length?seed:3814+i*751))
  }
  return routes
 }
 function makeRoute([name,ids,style,art,song,task,to,reply,tip],i,seed){
  const special=i===letters.length;
  const r={name,ids,style,art,song,task,to,reply,tip,i,special,
   key:'ashmoon.courier.2.'+(special?'daily':i),id:special?day:String(i)};
  // Join the roads with tangent arcs, keeping lateral offsets continuous at island turns.
  const points=ids.map(n=>centre(n)),stations=[0],parts=[];
  let length=0,from=points[0];
  function line(end){
   const angle=heading(from,end),span=rangeXZ(from,end);
   parts.push({p:from,start:length,span,angle});length+=span;from=end
  }
  for(let j=1;j<points.length-1;j++){
   const a=points[j-1],b=points[j],c=points[j+1];
   const angle=heading(a,b),next=heading(b,c),bend=turn(angle,next);
   if(abs(bend)<.01){line(b);stations.push(length);continue}
   const ratio=Math.tan(abs(bend)/2);
   const trim=min(.43*min(rangeXZ(a,b),rangeXZ(b,c)),max(7,27*ratio));
   const radius=trim/ratio*Math.sign(bend),span=radius*bend;
   line([b[0]-cos(angle)*trim,0,b[2]-sin(angle)*trim]);
   const p=[from[0]-sin(angle)*radius,0,from[2]+cos(angle)*radius];
   parts.push({p,start:length,span,angle,radius});stations.push(length+.5*span);
   length+=span;from=[b[0]+cos(next)*trim,0,b[2]+sin(next)*trim]
  }
  line(points.at(-1));stations.push(length);
  const altitude=ids.map((n,k)=>lands[n][1]+(n>=32?10.4:11.8)+1.38*sin(k*1.89+i));
  Object.assign(r,{length,stations,altitude,parts});
  const difficulty=min(8,i),base=11.3+difficulty*.58;
  const count=Math.round(length/(i<2?27.3:i===7?23.6:25.9));
  const gates=gatePattern(r,count,seed);
  // Bronze sets the delivery contract. Higher grades reward both speed and accuracy.
  const req=[
   [Math.ceil(length/base*1.25),Math.ceil(count*(i<2?.5:i<5?.58:.65)),0],
   [Math.ceil(length/base*.926*10)/10,Math.ceil(count*.74),Math.floor(count*.23)],
   [Math.ceil(length/base*(i<2?.787:i<6?.747:.715)*10)/10,Math.ceil(count*.89),Math.ceil(count*(i<2?.4:.5))]
  ];
  return Object.assign(r,{base,count,gates,req,limit:req[0][0]})
 }
 function axisAt(r,s){
  let k=0;const {parts,stations,altitude}=r;
  while(k+1<parts.length&&parts[k+1].start<=s)k++;
  const {p,start,angle,radius}=parts[k],d=s-start,a=angle+(radius?d/radius:0);
  const c=cos(a),v=sin(a);
  let j=0;while(j+2<stations.length&&s>=stations[j+1])j++;
  const l=stations[j+1]-stations[j],u=clamp((s-stations[j])/l);
  const dy=altitude[j+1]-altitude[j],arc=.93*sin(j*1.46+r.i+.4);
  const h=altitude[j]+dy*smooth(u)+arc*sin(PI*u)**2;
  const rise=(6*u*(1-u)*dy+arc*PI*sin(TAU*u))/l;
  return {x:p[0]+(radius?v*radius:d*c),y:h,z:p[2]+(radius?-c*radius:d*v),
   c,v,yaw:atan2(-c,-v),rise,place:j+(u>=.5?1:0)}
 }
 const offset=(b,x,y)=>[b.x-b.v*x,b.y+y,b.z+b.c*x];
 // A gate is one crossing plane. A fork offers two targets on that plane, never two points.
 function gatePattern(r,count,seed){
  const draw=rng(seed),i=r.i,out=[];
  const patterns=[
   [[0,0],[-2.7,0],[2.75,0],[2.35,1.95],[.1,-1.96],[-2.92,-.42],[-2.77,1.62],[.21,2.25],[2.93,.23],[0,-.35]],
   [[0,0],[.24,2.34],[2.96,1.15],[2.52,-1.61],[0,-2.32],[-2.87,-.38],[-2.27,2.04],[1.73,1.61]],
   [[0,0],[-2.53,-1.53],[-2.94,1.44],[.48,2.12],[3.19,1.88],[2.89,-1.57],[0,-2.24],[-1.49,.17]],
   [[0,0],[-2.94,-.27],[-2.34,1.61],[1.22,2.02],[2.98,-.03],[1.16,-2.33],[-1.45,-1.57]],
   [[0,0],[2.18,1.63],[2.52,-1.13],[-.15,-1.58],[-2.41,.61],[-2.37,1.51],[.71,1.43]],
   [[0,0],[2.67,-1.56],[3.23,.23],[2.47,2.27],[-1.62,1.78],[-3.21,.38],[-2.56,-2.04],[.87,-1.51]],
   [[0,0],[2.52,1.63],[3.06,-1.84],[.52,-2.09],[-2.8,-.33],[-1.71,1.68],[.7,2.01],[-1.83,.79]],
   [[0,0],[-2.75,.28],[.42,1.96],[3.29,.75],[.88,-1.72],[-2.95,-.97],[-2.36,2.16],[1.87,2.21]]
  ];
  for(let j=0;j<count;j++){
   const s=mix(21,r.length-10,j/(count-1)),axis=axisAt(r,s);
   const pattern=patterns[i<8?i:Math.floor(draw()*patterns.length)];
   let [x,y]=pattern[j%pattern.length];
   if(i>0&&Math.floor(j/pattern.length)%2)x=-x;
   const fork=j>1&&j<count-1&&((i===3&&j%3===2)||(i>=5&&j%5===3));
   const wind=(i===0?j===5:i===5?j%5===1||j%5===2:j%4===2)&&j<count-1;
   const mobile=i>=4&&j>0&&j<count-1&&(i===4?j%3!==0:j%3===1);
   const radius=i===0?2.34:i<4?2.2:i<7?2.09:1.95;
   let targets;
   if(fork){
    const side=draw()>.5?1:-1;
    targets=[{x:-side*2.7,y:y*.41,r:2.12,wind:false},{x:side*2.85,y:-y*.75,r:1.52,wind:true}]
   }else targets=[{x,y,r:radius,wind}];
   for(const g of targets){
    g.inner=g.r*(i<2?.49:.46);
    if(mobile&&!fork){
     g.fx=draw()>.46?min(.98,4-abs(g.x)):0;
     g.fy=g.fx?0:min(.82,2.95-abs(g.y));g.phase=draw()*TAU
    }
   }
   out.push({s,axis,targets})
  }
  return out
 }
 function target(g,t){
  const m=g.phase===undefined?0:sin(t*1.82+g.phase);
  return [g.x+(g.fx||0)*m,g.y+(g.fy||0)*m]
 }
 // Cull only obstructions inside this flight corridor. Story scenery is never changed.
 function corridor(r){
  const hidden=new Set(),samples=[];
  for(let s=-6;s<r.length+9;s+=3)samples.push(axisAt(r,s));
  for(const {id,T,box} of scenery){
   if(!box||id.startsWith('road')||id.startsWith('inset')||id.startsWith('isle')||id==='ark'||id==='seabed')continue;
   const [x,y,z,w,h,d]=box;
   for(const b of samples){
    const dx=x-b.x,dz=z-b.z;
    if(abs(y-b.y)>h+4.7||abs(dx)>w+6.6||abs(dz)>d+6.6)continue;
    if(abs(dx*b.c+dz*b.v)<abs(b.c)*w+abs(b.v)*d+1.67&&
       abs(dx*b.v-dz*b.c)<abs(b.v)*w+abs(b.c)*d+5.75){hidden.add(T);break}
   }
  }
  return hidden
 }
 function grade(r,t,hits,cores){
  let rank=0;
  for(const [cut,need,stars] of r.req)if(t<=cut&&hits>=need&&cores>=stars)rank++;
  return rank
 }
 function best(r){
  const row=readJson(r.key);
  if(!row||row.id!==r.id)return null;
  const {ms,splits,trace,points,rank,wins}=row;
  if(![ms,points,rank,wins].every(Number.isSafeInteger)||ms<r.length*20||ms>r.limit*1000||
     points<1||points>1e7||rank<1||rank>3||wins<1||wins>1e8)return null;
  if(!Array.isArray(splits)||splits.length!==r.count||
     !splits.every((x,i)=>Number.isInteger(x)&&x>0&&x<=ms&&(!i||x>splits[i-1])))return null;
  // Three signed integers per 50 ms. Only route distance may exceed the flight envelope.
  if(!Array.isArray(trace)||trace.length%3||abs(trace.length/3-(1+ms*RATE/1000))>1.01)return null;
  let last=0;
  for(let i=0;i<trace.length;i+=3){
   const s=trace[i];
   if(!Number.isInteger(s)||s<last||s-last>200||!Number.isInteger(trace[i+1])||abs(trace[i+1])>100*XMAX||
      !Number.isInteger(trace[i+2])||abs(trace[i+2])>100*YMAX)return null;
   if(!i&&(s||trace[1]||trace[2]))return null;
   if(i&&(abs(trace[i+1]-trace[i-2])>48||abs(trace[i+2]-trace[i-1])>39))return null;
   last=s
  }
  return abs(last-r.length*100)<210?row:null
 }
 function commit(q){
  const {r,prior,rank,points}=q;
  if(!rank||q.practice)return;
  const ms=Math.round(q.t*1000),faster=!prior||ms<prior.ms;
  const row={id:r.id,wins:(prior?.wins||0)+1,points:max(prior?.points||0,points),rank:max(prior?.rank||0,rank),
   ms:faster?ms:prior.ms,splits:faster?q.splits:prior.splits,trace:faster?q.trace:prior.trace};
  q.faster=faster;q.top=!prior||points>prior.points;
  writeValue(r.key,JSON.stringify(row));
  q.saved=best(r)?.wins===row.wins;
  if(!q.saved)return;
  award('rook');
  if(!r.special&&rank===3&&routes.slice(0,letters.length).every(x=>best(x)?.rank===3))award('plume')
 }
 function input(){
  const p=prevButtons,held=k=>!!keys[bindings[k]||k];
  let x=+(held('KeyD')||keys.ArrowRight||!!p[15])-+(held('KeyA')||keys.ArrowLeft||!!p[14])+stick[0];
  let y=+(held('KeyW')||keys.ArrowUp||!!p[12])-+(held('KeyS')||keys.ArrowDown||!!p[13])+stick[1];
  return {x:clamp(x,-1,1),y:clamp(y,-1,1),boost:!!(held('ShiftLeft')||keys.ShiftRight||p[0]||p[7]),
   brake:!!(held('Space')||p[2]||p[6])}
 }
 function begin(practice=false){
  const r=routes[choice];
  if(!r)return;
  if(r.special&&day!==dayKey()){manifest();brief(choice);return}
  stopVoice();mode='courierRace';
  zone=r.ids[0];spawn(lands[zone][7]);opening=0;
  season=[+(stage===0),+(stage===1)];
  P=citizen('courier',centre(zone),0);P.size=.241;P.color=sunGold;
  B.fade=1;B.pos=[-1000,-1000,-1000];B.hp=0;actorList=[P,B];
  courier={r,song:r.song,hidden:corridor(r),prior:best(r),practice,ghost:citizen('courier',centre(zone),0),
   ready:2.4,t:0,ticks:0,debt:0,end:0,done:false,s:0,x:0,y:0,vx:0,vy:0,speed:0,gust:0,energy:60,
   part:0,corner:0,shorter:0,cut:0,
   boost:false,brake:false,drag:0,combo:0,bestCombo:0,hits:0,cores:0,winds:0,step:0,
   trace:[0,0,0],splits:[],comment:'',commentAt:-2,trail:[],bursts:[],models:[],visible:[],bank:0,
   post:actor('post',centre(r.ids.at(-1)),0,1,0,amber),arrival:axisAt(r,r.length+4.77)};
  present(0);uiMode();sfx('paper')
 }
 function crossGate(q,gate,t,x,y){
  const g0=gate.targets.map(g=>{
   const [u,v]=target(g,t);return {u,v,g,dist:hypot(u-x,v-y)}
  }).sort((a,b)=>a.dist/a.g.r-b.dist/b.g.r)[0];
  const {u,v,g,dist}=g0,hit=dist<=g.r,core=dist<=g.inner;
  const ms=Math.round(t*1000);
  q.splits.push(ms);q.step++;
  q.commentAt=t;q.accent=hit?core?'heart':'hit':'miss';
  q.split=q.prior?(ms-q.prior.splits[q.step-1])/1000:null;
  if(hit){
   q.hits++;q.combo++;q.bestCombo=max(q.bestCombo,q.combo);
   if(core)q.cores++;
   if(g.wind){q.winds++;q.gust=gate.targets.length===2?1.86:1.29}
   q.energy=min(100,q.energy+(core?27:12));
   q.comment=(core?'金心':'穿环')+(g.wind?'　·　借风':q.combo>=2?'　·　连穿 '+q.combo:'');
   q.bursts.push({p:offset(gate.axis,u,v),age:t,basis:gate.axis,r:g.r,color:g.wind?celadonFX:core?sunGold:amber});
   tactile(core?.27:.12,core?61:34);
   sfx(g.wind?'gust':core?'stamp':'paper')
  }else{
   q.gust=0;q.combo=0;q.drag=.61;q.speed*=.71;q.comment='漏环　·　失速';
   sfx('roll')
  }
 }
 function endFlight(q){
  const {r}=q;
  q.done=true;
  q.t=Math.round(min(r.limit,q.t)*1000)/1000;
  q.arrived=q.s>=r.length-1e-6;
  q.rank=q.arrived?grade(r,q.t,q.hits,q.cores):0;
  q.points=100*q.hits+80*q.cores+60*q.winds+45*q.bestCombo+Math.round(max(0,r.limit-q.t)*80);
  q.boost=q.brake=false;
  commit(q);
  sfx(q.rank?'win':'bell');if(q.rank)tactile(.36,94)
 }
 // The same fixed step drives control response, gate interpolation, scoring and replay.
 function step(q,cmd){
  const {r}=q;
  elapsed+=STEP;roundTime+=STEP;
  if(q.ready>0){
   const before=Math.ceil(q.ready/.8);
   q.ready=max(0,q.ready-STEP);
   if(q.ready<1e-8){q.ready=0;sfx('wings')}
   else if(Math.ceil(q.ready/.8)<before)sfx('nav');
   return
  }
  if(q.done){
   q.end+=STEP;
   if(q.rank&&q.end>=1.08&&!q.stamped){q.stamped=true;sfx('stamp');tactile(.19,46)}
   if(q.end>(q.rank?1.69:1.16))results();
   return
  }
  const {s,t,x,y}=q;
  q.t=(++q.ticks)*STEP;
  q.drag=max(0,q.drag-STEP);q.gust=max(0,q.gust-STEP);
  q.brake=cmd.brake;
  q.boost=!q.brake&&!q.drag&&(q.gust>0||cmd.boost&&q.energy>0);
  if(q.boost&&!q.gust)q.energy=max(0,q.energy-STEP*27);
  const chain=.016*min(q.combo,8);
  const cruise=q.brake?.62:q.drag?.74:q.gust?1.625:q.boost?1.436:1;
  q.speed=mix(q.speed,r.base*(cruise+chain),1-exp(-STEP*(q.brake?10:6.1)));
  const rate=(q.brake?.69:1)*(1+.18*r.i/9);
  const k=1-exp(-STEP*15);
  q.vx=mix(q.vx,cmd.x*7.35*rate,k);q.vy=mix(q.vy,cmd.y*5.96*rate,k);
  q.x=clamp(x+STEP*q.vx,-XMAX,XMAX);q.y=clamp(y+STEP*q.vy,-YMAX,YMAX);
  if(abs(q.x)===XMAX)q.vx=0;if(abs(q.y)===YMAX)q.vy=0;
  // At lateral offset x a circular arc of signed radius R is (1-x/R) times
  // as long. Cutting the bend saves actual metres. Banking and climbing spend
  // some of the airspeed, so a steady diagonal beats repeated full corrections.
  while(r.parts[q.part+1]?.start<=s)q.part++;
  const arc=r.parts[q.part],next=r.parts[q.part+1];
  const hint=arc.radius?arc:next&&next.start-s<q.speed*.89?next:null;
  q.corner=hint?.radius&&hint.span>8?Math.sign(hint.radius):0;
  const f=arc.radius?smooth((s-arc.start)/2)*smooth((arc.start+arc.span-s)/2):0;
  q.cut=arc.radius?clamp(f*(x+q.x)*.5/arc.radius,-.16,.16):0;
  const lateral=q.vx*q.vx+q.vy*q.vy;
  const forward=q.speed*sqrt(max(.62,1-.44*lateral/max(85,q.speed*q.speed)));
  const ds=forward*STEP/(1-q.cut);
  q.shorter+=ds*q.cut;
  q.s+=ds;
  const gate=r.gates[q.step];
  if(gate&&q.s>=gate.s){
   const u=clamp((gate.s-s)/(q.s-s));
   crossGate(q,gate,mix(t,q.t,u),mix(x,q.x,u),mix(y,q.y,u))
  }
  if(q.s>=r.length){
   const a=clamp((r.length-s)/(q.s-s));
   q.t=mix(t,q.t,a);q.x=mix(x,q.x,a);q.y=mix(y,q.y,a);q.s=r.length
  }
  if(q.ticks%STRIDE===0)q.trace.push(Math.round(q.s*100),Math.round(q.x*100),Math.round(q.y*100));
  if(q.s>=r.length||q.t>=r.limit)endFlight(q)
 }
 function advance(dt){
  if(!courier||mode!=='courierRace')return;
  const q=courier,cmd=input();
  q.debt+=dt*(q.practice&&!q.ready&&!q.done?.69:1);
  while(q.debt>=STEP-1e-9&&mode==='courierRace'){q.debt-=STEP;step(q,cmd)}
 }
 const celadonFX=[.09,.91,.78];
 // The courier skeleton has distinct shoulder, primary fan and seven tail joints.
 // Bank the whole body, stabilise the head and lag the tips behind the power stroke.
 function bird(a,b,x,y,vx,vy,bank,t,speed,glide){
  const m=a.mats={},yaw=b.yaw-clamp(vx*.031,-.3,.3);
  const pitch=atan2(b.rise,1)+clamp(vy*.037,-.21,.21);
  const phase=t*9.8,fold=.14*glide;
  const stroke=(sin(phase)+.11*sin(2*phase))*(.43-.25*glide);
  const roll=bank-clamp(vx*.061,-.58,.58);
  a.pos=offset(b,x,y);a.yaw=yaw;a.size=.241;
  const node=(part,parent,...ts)=>m[part]=chain(m[parent],move(...meshes['courier_'+part].p),...ts);
  m.body=chain(move(...a.pos),ry(yaw),rx(pitch-.135-.145*speed-.032*cos(phase)),rz(roll),scale(a.size));
  node('neck','body',rx(-.12+.06*cos(phase)),ry(-.015*vx));
  node('head','neck',rx(.184-.58*pitch+.083*speed),rz(-.62*roll));
  node('jaw','head',rx(-.037));node('crown','head',rx(.044*sin(t*4)));
  for(let side of [-1,1]){
   const n=side===1?'R':'L';
   node('wing'+n,'body',ry(-side*(.176+fold)),rz(side*(stroke-.102)-roll*.17),rx(.087*cos(phase)-.15));
   node('fan'+n,'wing'+n,ry(-side*(.126+.42*fold+.163*max(0,-cos(phase)))),
    rz(side*((.331-.18*glide)*sin(phase-.91)-.174)-roll*.08))
  }
  for(let i=0;i<7;i++)node('plume'+i,'body',ry((i-3)*(.15-.098*glide)+.047*sin(t*3.77+i)+roll*.296),
   rx(.267+.061*sin(phase-.52*i)+.13*pitch),rz(.097*cos(i+t)));
  node('mail','body',move(0,.617,.681),rx(.13));
  a.heart=xf(m.body,0,.19,0)
 }
 function replay(q,t){
  ghosts=[];q.blue=null;
  if(!showGhost||!q.prior||q.ready||q.done)return;
  if(t>=q.prior.ms/1000){q.blue=1;return}
  const data=q.prior.trace,n=min(data.length/3-1,t*RATE);
  const i=3*min(data.length/3-2,Math.floor(n)),ratio=n-i/3;
  const sample=k=>mix(data[i+k],data[i+k+3],ratio)/100;
  const velocity=k=>(data[i+k+3]-data[i+k])*RATE/100;
  const s=sample(0),x=sample(1),y=sample(2),v=velocity(0);
  q.blue=clamp(s/q.r.length);
  if(s<q.s-3.2||s>q.s+75)return;
  const delta=hypot(q.x-x,q.y-y,q.s-s);
  const fade=smooth((delta-.43)/1.31)*smooth((s-q.s+3.2)/1.5)*smooth((q.s+75-s)/18);
  if(fade<.017)return;
  const b=axisAt(q.r,s),bend=turn(b.yaw,axisAt(q.r,s+6).yaw);
  bird(q.ghost,b,x,y,velocity(1),velocity(2),bend*.69,t,v/26,smooth(v/q.r.base-1));
  ghosts=[{skin:'courier',mats:q.ghost.mats,life:.91*fade}]
 }
 function stageGates(q){
  q.visible.length=0;actorList.length=2;
  for(let i=q.step;i<min(q.step+2,q.r.count);i++){
   const gate=q.r.gates[i],b=gate.axis,d=gate.s-q.s;
   if(d>94)break;
   for(const spec of gate.targets){
    const n=q.visible.length,[x,y]=target(spec,q.t);
    const c=offset(b,x,y),matrix=chain(move(...c),ry(b.yaw));
    q.visible.push({c,d,matrix,spec,active:i===q.step});
    // Only the live crossing uses the solid, ink-outlined fittings. A distant metal
    // hoop would turn into a black coin on low settings and hide the next gold seal.
    if(i!==q.step)continue;
    const o=q.models[n]??=actor('post',[0,0,0],0,1,0,amber);
    o.pos=o.heart=c;o.color=spec.wind?celadonFX:amber;
    o.mats={rim:mat(matrix,scale(spec.r))};
    if(spec.wind)o.mats.wind=o.mats.rim;
    o.mats.seal=chain(matrix,rz((q.t-q.ready)*.71),scale(spec.inner));
    actorList.push(o)
   }
  }
 }
 // The parcel leaves its mount only on a successful arrival. The arc ends in the
 // slot on the same animated transform as the lantern, including its pendulum swing.
 function deliver(q,t){
  if(q.r.length-q.s>40)return;
  const b=q.arrival,box=q.post;
  box.pos=offset(b,-2.22,.19+.104*sin(t*1.82));
  const frame=chain(move(...box.pos),ry(b.yaw+.128+.079*cos(t*1.52)),rz(.039*sin(t*2.61)));
  box.mats={house:frame};box.heart=xf(frame,0,1.348,0);
  actorList.push(box);
  q.slot=xf(frame,0,0,.735);
  if(!q.rank||q.end<.14)return;
  const u=clamp((q.end-.14)/.94);
  q.origin??=xf(P.mats.mail,0,0,0);
  const p=packetPoint(q,u);q.packet=p;
  if(u<1){
   P.mats.mail=chain(move(...p),ry(b.yaw+.38*sin(PI*u)),rx(TAU*smooth(u)),
    rz(-.26*sin(TAU*u)),scale(.241+.093*sin(PI*u)))
  }else delete P.mats.mail
 }
 function packetPoint(q,u){
  const p=between(q.origin,q.slot,smooth(u));
  p[1]+=1.35*sin(PI*u);
  return p
 }
 function present(dt){
  const q=courier,{r}=q;
  const s=q.s+min(q.end,1.37)*3.34;
  const b=axisAt(r,s),ahead=axisAt(r,s+7),bend=turn(b.yaw,ahead.yaw);
  zone=r.ids[b.place];stage=lands[zone][7];
  for(let j=0;j<2;j++)season[j]=mix(season[j],+(stage===j),dt>0?1-exp(-dt*2.04):1);
  const t=q.t+q.end-q.ready,speed=clamp(q.speed/26),glide=smooth((q.speed/r.base-1)*1.8);
  q.bank=mix(q.bank,clamp(.81*bend,-.234,.234),1-exp(-dt*8));
  const landing=q.rank?smooth(q.end/1.06):0;
  const y=mix(q.y,.15,landing)+.067*sin(t*9.8)*clamp(q.ready+q.end),steer=1-smooth(q.end*2.6);
  const x=mix(q.x,.55,landing);
  bird(P,b,x,y,q.vx*steer,q.vy*steer,q.bank,t,speed,glide*(1-landing));
  replay(q,t);stageGates(q);deliver(q,t);
  // A predictive chase camera looks through the bend. Its roll honours camera comfort settings.
  const yaw=b.yaw+bend*.34+landing*.17+.012*x;
  const pitch=atan2(.63*b.rise+.37*ahead.rise,1)-.147-.019*y;
  const fov=max((.559+.043*speed+.049*glide*effectStrength())*lensAngle,.78/aspect);
  // Place the bird in camera space first. Steep climbs and narrow lens settings
  // otherwise push it below the frame just as the arch comes into view.
  const depth=max(5.28+.46*glide,3.41/fov),lift=depth*fov*(.27-.017*y);
  const back=depth*cos(pitch)+lift*sin(pitch),side=.237*x+1.17*landing;
  const eye=plus(P.pos,[sin(yaw)*back-cos(yaw)*side,lift*cos(pitch)-depth*sin(pitch),
   cos(yaw)*back+sin(yaw)*side]);
  camera={p:eye,yaw,pitch,roll:shakes*(q.bank*.179-q.vx*.0024),fov};
  q.trail=q.trail.filter(row=>t-row.t<.245);
  if(!q.ready&&!q.done&&q.trail.at(-1)?.t!==t)q.trail.push({t,tips:[
   xf(P.mats.fanL,-4.2,2.84,1.44),xf(P.mats.mail,.01,.29,.43),xf(P.mats.fanR,4.2,2.84,1.44)]});
  q.bursts=q.bursts.filter(row=>t-row.age<.53)
 }
 // Little pieces of the letters live beside the flight corridor, never on its centre
 // line. Positions depend only on the route and the clock, with no gameplay random calls.
 const floatingType=[
  [[1,10,2,6,2,1,8,1,8,10,6,9],[2,4,8,4],[2,7,8,7]], // 月
  [[1,4,4,4,3,7,0,9],[5,0,5,10,3,9],[6,5,9,2],[6,5,8,8,10,9]], // 水
  [[5,0,4,2],[1,10,2,6,2,2,8,2,8,10,6,9],[4,3,5,5],[0,6,10,6],[4,7,5,9]], // 舟
  [[1,3,9,3],[5,0,5,10],[5,3,3,6,0,9],[5,3,7,6,10,9]], // 木
  [[5,1,5,9],[1,4,1,9,9,9,9,4]], // 山
  [[5,0,5,2,3,7,0,10],[5,2,7,7,10,10]], // 人
  [[4,0,5,1],[1,4,1,2,9,2,9,4],[3,4,7,4,5,6,5,10,3,9],[0,7,10,7]], // 字
  [[2,1,8,1],[0,4,10,4],[5,4,2,9,9,8],[7,6,10,10]] // 云
 ];
 const charts=[
  [[-1.52,.78],[-.77,.3],[-.27,.12],[.37,-.37],[1.08,-.81],[1.57,-.15],[.71,.31],[.37,-.37]],
  [[-1.68,-.39],[-1.08,.43],[-.53,-.61],[.33,.88],[1.22,.09],[1.65,.64]],
  [[-1.78,.53],[-.69,-.24],[-.18,.89],[.41,.32],[.06,-.61],[-.69,-.24],[.12,-1.16],[1.34,-.41]]
 ];
 function flightScenery(q,t){
  if(lightweight||!weatherEnabled||subtleInk||q.done||systemMotion.matches||document.body.dataset.motion==='low')return;
  const {r,s}=q,low=quality===0,spacing=low?15:12;
  const visible=[];
  for(const {active,c,spec} of q.visible)if(active){
   const v=sub(c,camera.p),d=max(1,dot(v,camF));
   visible.push([dot(v,camRight)/d,dot(v,camUp)/d,spec.r*1.23/d])
  }
  for(let i=Math.ceil((s-7)/spacing);i*spacing<min(s+41,r.length-12);i++){
   const at=i*spacing+8,side=i%2===0?1:-1,axis=axisAt(r,at),h=i*7.43+r.i;
   const theme=r.special?axis.place%8:r.i;
   const beat=t*.84+h,x=side*(8.4+1.26*sin(h*1.72)+.48*cos(beat*.69));
   const y=(theme===0?2.63:theme===8?-.47:1.34)+1.91*cos(h*1.16)+.73*sin(beat);
   const c=offset(axis,x,y),v=sub(c,camera.p),d=dot(v,camF);
   if(d<5||d>43)continue;
   const u=dot(v,camRight)/d,w=dot(v,camUp)/d,nx=abs(u)/(camera.fov*aspect),ny=abs(w)/camera.fov;
   // Protect the steering area and both openings at a fork, even on the tightest turns.
   let gain=smooth((nx-.23)/.17)*smooth((1.19-nx)/.24)*smooth((1.18-ny)/.28)*smooth((d-5)/6)*smooth((43-d)/13);
   for(const [gx,gy,rad] of visible)gain*=smooth((hypot(gx-u,gy-w)-rad-.014)/.118);
   if(gain<.035)continue;
   // Keep the paper silhouettes legible when the road bends away from the camera.
   const face=axis.yaw+.68*turn(axis.yaw,camera.yaw),co=cos(face),si=sin(face);
   const draw=(a,b,depth=0)=>[c[0]+co*a-si*depth,c[1]+b,c[2]-si*a-co*depth];
   const light=(p,width,color,alpha=1)=>glow(p,width,color,alpha*gain);
   function brush(a,b,width,color,alpha=1){
    const l=mul(sub(b,a),.5);
    quad(plus(a,l),l,mul(norm(cross(l,camF)),width),color,alpha*gain)
   }
   function tri(a,b,c,color,alpha){
    const v=gain*alpha;vx(a,color,v);vx(b,color,v);vx(c,color,v)
   }
   function lantern(cx,cy,size){
    const point=(a,b)=>draw(cx+a*size,cy+b*size);
    const top=point(0,.62),bottom=point(0,-.62);
    brush(top,bottom,.281*size,ruby,.91);light(point(0,0),1.41*size,amber,.57);
    for(const sign of [-1,1]){
     const a=point(.29*sign,.58),b=point(.51*sign,.31),e=point(.51*sign,-.31),f=point(.29*sign,-.58);
     tri(a,b,e,ruby,.61);tri(a,e,f,amber,.53);
     brush(point(-.38,.59*sign),point(.38,.59*sign),.047*size,sunGold,.77);
     brush(point(.26*sign,.55),point(.26*sign,-.55),.021*size,sunGold,.57)
    }
    brush(bottom,point(.14*sin(beat),-1.17),.024*size,amber,.81);
    light(point(.14*sin(beat),-1.17),.147*size,sunGold)
   }
   if(theme===0){
    // The first letter is a child's star chart over Whitebone Bay.
    let previous;
    for(const [x,y] of charts[i%3]){
     const p=draw(x,y);
     if(previous)brush(previous,p,.016,sunGold,.54);
     light(p,.38,amber,.87);
     light(p,.16,pale,1.5);
     brush(draw(x-.112,y),draw(x+.112,y),.012,pale,.87);
     brush(draw(x,y-.151),draw(x,y+.151),.012,pale,.86);
     previous=p
    }
   }else if(theme===1||theme===5&&axis.x>267){
    // Umbrellas and tendrils flex on different phases of the tide.
    const color=theme===1?lilac:ice,spread=.86+.093*sin(beat*2.72);
    const p=draw(0,.61);
    for(let j=-5;j<5;j++){
     const node=k=>draw(sin(k*.314)*spread,.49*cos(k*.314));
     const a=node(j),b=node(j+1);
     tri(p,a,b,color,.42);brush(a,b,.026,pale,.675);
     if(j%2===0){
      const x0=.117*j;
      let last=draw(x0,0);
      for(let n=1;n<=(low?3:5);n++){
       const z=n/(low?3:5);
       const next=draw(x0+.21*sin(beat*2.51+j-z*4)*z,-z*(1.53+.31*cos(j)),.13*z);
       brush(last,next,.036*(1-.61*z),color,.84);last=next
      }
     }
    }
    light(c,1.61,color,.46);light(c,.73,theme===1?pale:amber,.79)
   }else if(theme===2){
    // A pair of silk cords and a small knotted tassel.
    for(const sign of [-1,1]){
     let last=draw(-2,0);
     for(let j=1;j<=12;j++){
      const z=j/12,a=draw(4*z-2,sin(PI*z)*(.34*sin(beat*2+j*.69)+sign*.31),.25*sin(z*TAU));
      const edge=plus(a,[0,.166+.055*sin(beat+j*.482),0]);
      ribbon(plus(last,[0,.167,0]),last,a,edge,sign>0?ruby:amber,.92*gain,.92*gain);
      last=a
     }
     const knot=draw(sign*2,0);
     light(knot,.51,amber,.94);
     const tip=draw(sign*2,-.46);
     for(const k of [-1,1]){
      const corner=draw(sign*2+.19*k,-.23);
      brush(knot,corner,.031,sunGold,.86);brush(corner,tip,.031,sunGold,.86)
     }
     brush(tip,draw(sign*2+.17*sin(beat+sign),-1.08),.058,ruby,.91)
    }
   }else if(theme===3||theme===5){
    lantern(.31,.31,1);
    if(!low)lantern(-.76,-.61+.23*sin(beat),.58)
   }else if(theme===4){
    // Loose brush strokes from the archive. Each character is turned in the current.
    const lean=.19*sin(beat),scale=.158;
    const mark=(x,y)=>draw((x-5)*scale+lean*(y-5)*scale,(5-y)*scale,.31*sin(beat*.61)*(x-5)*scale);
    for(const line of floatingType[(i*3)%8]){
     let last=mark(line[0],line[1]);
     for(let j=2;j<line.length;j+=2){
      const pt=mark(line[j],line[j+1]);brush(last,pt,.044,sunGold,.936);last=pt
     }
    }
    light(c,1.91,amber,.23)
   }else if(theme===6){
    for(let j=0;j<(low?3:5);j++){
     const f=beat*1.82+j*.96,b=.83*j-1.32+.31*cos(f),h=.86*sin(f*.41)+.44*sin(j*2.63),k=j?.54:.8;
     const nose=draw(b-side*k,h),tail=draw(b+side*k,h,.12*sin(f));
     const dorsal=draw(b,h+.36*k),fin=draw(b,h-.34*k);
     tri(nose,tail,dorsal,amber,.91);tri(nose,tail,fin,ruby,.67);
     for(const a of [-1,1])tri(tail,draw(b+side*k*1.64,h+.34*k*a,.3*cos(f*2)),draw(b+.81*side*k,h-.16*k*a),amber,.71);
     brush(nose,dorsal,.019,sunGold,.86);light(nose,.21,pale,.83)
    }
   }else if(theme===7){
    const cold=at>r.stations[5];
    for(let j=0;j<(low?3:6);j++){
     const a=beat*.82+j*1.26,b=cos(a)*1.31,h=.93*sin(a+1.12);
     const p=draw(b,h),radial=(r,z)=>draw(b+r*cos(a+z),h+r*sin(a+z));
     if(cold){
      for(let n=0;n<6;n++)brush(p,radial(.232,TAU*n/6),.024,pale,.94)
     }else{
      for(let n=-2;n<=2;n++){
       const z=n*.83;
       tri(radial(.161,z-.59),radial(.33-.046*abs(n),z),radial(.161,z+.59),n%2?ruby:amber,.87)
      }
      brush(radial(.12,0),radial(-.23,0),.023,amber,.9)
     }
     light(p,.68,cold?ice:ruby,.65)
    }
   }else{
    const mast=draw(.19,1.38),base=draw(.19,-.19);
    brush(base,mast,.027,sunGold,.91);
    tri(mast,draw(-.82,1.31+.14*sin(beat*2)),draw(.19,1.17),ruby,.87);
    tri(draw(.12,1.11),draw(-.79,.067),draw(.12,.067),ruby,.64);
    tri(draw(.26,.8),draw(.76,.067),draw(.26,.067),amber,.71);
    const a=draw(-1.27,-.04),b=draw(1.27,-.04);
    tri(a,b,draw(0,-.48),amber,.62);
    brush(a,b,.031,pale,.94);
    brush(draw(-1.45,-.42),draw(.33,-.42),.019,sunGold,.82);
    brush(draw(-.24,-.55),draw(1.42,-.55),.022,sunGold,.71);
    light(mast,.39,amber,.81);light(base,1.46,amber,.221)
   }
  }
 }
 function effects(){
  const q=courier,t=q.t+q.end-q.ready,k=effectStrength();
  flightScenery(q,t);
  if(ghosts.length){
   const g=q.ghost;
   for(const s of [-1,1]){
    const tip=xf(g.mats[s<0?'fanL':'fanR'],4.17*s,2.79,1.33);
    const tail=plus(tip,[sin(g.yaw)*2.17,-.16,cos(g.yaw)*2.17]);
    const a=ghosts[0].life*k;
    glow(tip,.31,ice,a);
    ribbon(plus(tip,mul(camUp,.079)),tip,tail,plus(tail,mul(camUp,.014)),ice,a,0)
   }
  }
  if(q.slot){
   glow(q.post.heart,.78,amber,.79*k);
   if(q.packet&&!q.stamped){
    glow(q.packet,.63,sunGold,.54*k);
    let p=q.packet;
    for(let i=1;i<=14;i++){
     const point=packetPoint(q,clamp((q.end-.14)/.94-i*.028));
     const a=1-i/14;
     ribbon(plus(p,mul(camUp,.067)),p,point,plus(point,mul(camUp,.067)),sunGold,a*k,a*k);
     if(i%3===0)glow(point,.145,amber,a*k);
     p=point
    }
   }
   if(q.stamped){
    const u=clamp((q.end-1.08)/.61),a=(1-u)*k;
    glow(q.slot,1.32,sunGold,a);
    for(let i=0;i<25;i++){
     const angle=i*2.4,r=(.166+1.36*u)*(.69+.29*sin(i*143));
     const p=xf(q.post.mats.house,cos(angle)*r,sin(angle)*r+.26*u,.83+.54*u);
     glow(p,.145,amber,a);glow(p,.067,pale,a*1.23)
    }
   }
  }
  for(const {c,d,matrix,spec,active} of q.visible){
   if(!active&&d>49)continue;
   const color=spec.wind?celadonFX:sunGold,w=spec.r;
   const gain=(active?1:.59*smooth((49-d)/15))*(.93+.11*sin(4.3*t))*(.28+.72*k);
   function ring(a,r,z=0){return xf(matrix,r*cos(a),r*sin(a),z)}
   glow(c,spec.inner*(active?1.76:1.22),color,1.24*gain);
   if(!active){
    for(let i=0;i<24;i++){
     const a=TAU*i/24,b=a+TAU/24;
     ribbon(ring(a,w*.84),ring(a,w),ring(b,w),ring(b,w*.84),color,gain,gain);
     if(i%4===0)glow(ring(a,w),.61,color,gain)
    }
    continue
   }
   for(let j=0;j<32;j++){
    const a=TAU*j/32+t*.647,b=a+TAU/32;
    const minor=.09*sin(j*.87+t*3.1);
    const pulse=.82+.18*cos(a*6-t*6);
    for(const [outer,inner,alpha] of [[.73,.96,1.22],[1.276,1.05,.57],[.96,.933,1.76]]){
     ribbon(ring(a,w*outer,.17),ring(a,w*inner,.17),ring(b,w*inner,.17),ring(b,w*outer,.17),
      color,gain*alpha*pulse,gain*alpha*pulse)
    }
    if(j%4===0)glow(ring(a,w*.898,.27),.75,color,gain*1.31);
    const y=(100+t*1.25+j*.197)%1;
    glow(ring(a,w*(.81+minor),.46+1.72*y),.115*(1+y),color,gain*1.25);
    if(spec.wind){
     const z=7.2*((100+t*.71+j*.345)%1);
     ribbon(ring(a,w*.968,-z),ring(a+.057,w*.968,-z),ring(a+.197,w*.88,-z-1.71),ring(a+.181,w*.88,-z-1.71),color,gain*.36,0)
    }
   }
  }
  for(const row of q.bursts){
   const u=clamp((t-row.age)/.53),gain=k*(1-u),r=row.r*(.89+u),b=row.basis;
   for(let j=0;j<27;j++){
    const a=TAU*j/27+.43*u,d=r*(.83+.145*cos(j*7.11));
    const x=cos(a)*d,y=sin(a)*d,z=u*(4+j%5);
    const p=plus(row.p,[-b.v*x+b.c*z,y-.381*u*u,b.c*x+b.v*z]);
    const f=[b.c*.24,.054*sin(a),b.v*.24];
    quad(p,mul(f,.47+u),mul(camUp,.029*gain),row.color,gain);
    glow(p,.19,row.color,gain)
   }
  }
  for(let i=1;i<q.trail.length;i++){
   const a=q.trail[i-1],b=q.trail[i];
   const fade=v=>clamp(1-(t-v.t)/.245)**1.41;
   const f=fade(a),g=fade(b);
   for(let j=0;j<3;j++){
    const c=j===1?amber:q.gust?celadonFX:ice,h=j===1?.053:.033;
    const alpha=k*(q.boost?1.02:.429);
    const p=a.tips[j],z=b.tips[j];
    ribbon(plus(p,mul(camUp,h*f)),p,z,plus(z,mul(camUp,h*g)),c,alpha*f,alpha*g);
    ribbon(sub(p,mul(camUp,h*.64*f)),p,z,sub(z,mul(camUp,h*.64*g)),c,alpha*f,alpha*g)
   }
  }
  if(q.boost&&!q.done)for(let i=0;i<29;i++){
   const a=1.87*i+sin(t*.49+i)*.09,b=(100+(i*.617-t*1.379))%1;
   const axis=plus(mul(camRight,cos(a)*aspect),mul(camUp,sin(a)));
   const at=u=>plus(camera.p,plus(mul(camF,3.7+u*9),mul(axis,(3.4+.7*cos(i*2.97)))));
   const p=at(b),z=at(b+.23);
   ribbon(plus(p,mul(camUp,.029)),p,z,plus(z,mul(camUp,.009)),q.gust?celadonFX:sunGold,.38*k*sin(PI*b),0)
  }
 }
 // Shared artwork for the post office. All course outlines follow the actual flight arcs.
 const postIcons={
  bird:'M2 6.5 8.7 8 13 11l3.2-5 5.3-2-1.6 5.3-4.1 5.2-4 1-3.2 4.6-1-4.2-4.5-1.5 4.5-1.8ZM8 8l3.6 6M16.2 6l.5 4.1',
  mail:'M3 5h18v14H3zM3 6l9 7 9-7M3 18l6-6m12 6-6-6',
  letter:'M3 9l9-6 9 6v11H3ZM3 10l9 6 9-6M3 20l6-6m12 6-6-6',
  next:'M4 12h15M13 5l7 7-7 7',back:'M20 12H5M11 5l-7 7 7 7',chevron:'m9 5 7 7-7 7',
  time:'M4 3h16M4 21h16M6 4q0 5 5 8-5 3-5 8M18 4q0 5-5 8 5 3 5 8M8 7h8M8 19l4-3 4 3',
  ring:'M12 2a10 10 0 1 0 .01 0M12 7l1.5 3.5L17 12l-3.5 1.5L12 17l-1.5-3.5L7 12l3.5-1.5z',
  route:'M2 5l6-2 8 2 6-2v16l-6 2-8-2-6 2ZM8 3v16M16 5v16M3 15l4-5 6 3 7-5',
  guide:'M12 6Q8 3 2.5 5v14Q8 17 12 20q4-3 9.5-1V5Q16 3 12 6ZM12 6v14M6 9h2.5M6 13h2.5',
  practice:'M2 9h11a3 3 0 1 0-3-3M4 13h15a2.5 2.5 0 1 0-2.5-2.5M3 17h10a2.5 2.5 0 1 1-2.5 2.5',
  wing:'M2 22Q10 12 17 8M6 17Q4 5 22 2l-2 7-4 2 3 1-3 3-5 1 2 1-7 1',
  sun:'M12 6.8a5.2 5.2 0 1 1-.01 0M12 1.8v1.7M12 20.5v1.7M1.8 12h1.7m17 0h1.7M4.9 4.9l1.2 1.2m11.8 11.8 1.2 1.2M4.9 19.1l1.2-1.2M17.9 6.1l1.2-1.2',
  medal:'M12 2 22 12 12 22 2 12ZM8 12l3 3 5-6M5 15l-2 6 6-2M19 15l2 6-6-2',
  replay:'M3 12a9 9 0 1 1 2.64 6.36M3 6v6h6M10.5 8.8l5.6 3.2-5.6 3.2z',
  retry:'M4 10a8.4 8.4 0 1 1 .6 5.6M4 4.8V10h5.2',
  stop:'M12 2.5a9.5 9.5 0 1 0 .01 0M10 8v8m4-8v8',
  play:'M2 17 10 11 3 4l12 5 3-2 4 2-6 3-4 6-5 3 3-6Z',home:'M2 11 12 3l10 8M5 9v12h5v-7h4v7h5V9',
  list:'M4 6h.4m0 6H4m0 6h.4M9 6h11M9 12h11M9 18h11',
  check:'m4 12 5 5L20 6',stats:'M6 6H18V18H6ZM4 3H20V6H4ZM4 18H20V21H4ZM10 9v6m4-6v4'
 };
 const glyph=name=>'<svg class="paIcon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true"><path d="'+postIcons[name]+'"/></svg>';
 const routeTitle=r=>'<div class="paJourney" aria-label="'+routeNames(r)+'"><span>'+lands[r.ids[0]][4]+'</span>'+glyph('next')+'<span>'+lands[r.ids.at(-1)][4]+'</span></div>';
 const postArt=(r,hero=false)=>printImage(r.i===0?hero?'crossing':'bells':r.i===7?'forest':r.art);
 const postNumber=i=>'一二三四五六七八九'[i];
 const routeLabel=r=>r.special?day+' UTC':'第'+postNumber(r.i)+'程 · '+r.style;
 const shortTime=n=>Number(n.toFixed(1));
 // The bird, seal and postmark are cut as separate ink and colour plates.
 function postRaven(){
  return '<svg class="paRaven" viewBox="0 0 114 88" aria-hidden="true">'+
   '<path fill="#b03723" d="M78 60Q62 74 43 63C21 52 23 24 40 13Q55 3 72 10L66 10C90 17 96 42 78 60Z"/>'+
   '<path fill="#f9e6bb" d="M19 23H40L36 25H16ZM27 29H58L53 31H22ZM68 16H96L93 18H65Z"/>'+
   '<path fill="#22303a" d="M63 44Q46 24 32 12Q21 4 5 3L28 17 8 10 24 23 5 17Q12 26 29 34L13 30Q26 45 46 46L34 48 28 55Q50 57 63 44Z"/>'+
   '<path fill="#354951" d="M51 43Q44 23 53 8L54 17 61 4 59 20 67 9 61 32 71 21 63 44Z"/>'+
   '<path fill="#1b2730" d="M111 36 97 33Q88 22 78 31Q69 37 53 39Q44 36 35 28L47 43Q28 51 5 49L21 55 1 58 29 61 6 72Q23 72 37 65L22 82Q39 77 52 61Q74 62 85 45L91 41 88 44 100 39Z"/>'+
   '<path fill="#dcac5e" d="M108 36 96 34 93 39 98 37Z"/><circle cx="89" cy="34.5" r="2" fill="#f8dc9b"/>'+
   '<path fill="#f9eace" d="M20 10Q39 22 48 36 32 19 20 10ZM17 22Q34 31 44 40L35 35ZM27 37Q38 39 44 43L32 41ZM25 56 48 51 29 57ZM25 65 50 55 40 61ZM57 55Q71 45 75 34Q74 46 57 55Z"/>'+
   '<path fill="#ad3121" d="M78 30 84 43 81 44 75 34Q66 38 59 33L68 33Q74 34 78 30Z"/>'+
   '<path fill="none" stroke="#a03927" stroke-width="2" d="M99 37 96 51l-6 7m6-7 5 7"/>'+
   '<g transform="translate(96 61)rotate(13)"><path fill="#fcdf9e" stroke="#532f22" stroke-width="1.7" d="M-10-6H10V6H-10Z"/><path d="M-10-6 0 1 10-6" fill="none" stroke="#a83123" stroke-width="2"/></g></svg>'
 }
 function franking(){
  return '<svg class="paFranking" viewBox="0 0 176 78" aria-hidden="true">'+
   '<g fill="currentColor" opacity=".64"><path d="M0 43Q22 35 36 41T68 36Q89 24 102 29L147 42Q123 40 102 32Q86 27 69 39Q54 48 37 44T0 43Z"/>'+
   '<path d="M15 49Q28 44 42 48T73 41Q94 29 111 39T164 46Q133 52 110 42Q92 35 74 45T41 51T15 49Z"/>'+
   '<path d="M31 57Q55 60 73 50Q90 41 107 47T143 53Q122 58 107 50T74 53Q51 64 31 57ZM10 37Q21 27 41 32T70 25Q58 37 41 35T10 37Z"/></g>'+
   '<g transform="translate(134 38) rotate(-8)"><path d="M-29-31 2-30 27-32 31-28 30 3 31 7 30 22 31 29 4 31-5 29-29 30-31 25-30 9-32-7-31-28Z" fill="currentColor"/>'+
   '<path d="M-26-26-10-25 1-26 26-27 25-7 27 26 7 25-2 26-26 26-25 6Z" fill="none" stroke="#fae9c4" stroke-width="1.15"/>'+
   '<g fill="#fff1cf" text-anchor="middle"><text x="-12.2" y="-2">信</text><text x="-12" y="21">局</text><text x="12" y="-2">墨</text><text x="12.3" y="21">海</text></g>'+
   '<path fill="#fff1cf" d="m-29 17 5-4-6 3zm28 14 5-4-8 3zM29-14l-4 5 6-3ZM3-32l-5 6 8-5Z"/></g></svg>'
 }
 const circularCut='M-2-75Q33-76 54-52Q76-30 74 1Q77 27 55 50Q35 73 0 75Q-34 75-54 53Q-77 31-75 0Q-76-29-53-53Q-34-73-2-75Z';
 function routeMap(r){
  const xx=r.ids.map(n=>lands[n][0]),zz=r.ids.map(n=>lands[n][2]);
  const left=min(...xx),top=min(...zz),w=max(...xx)-left,h=max(...zz)-top;
  const k=min(94/max(w,1),61/max(h,1));
  const project=s=>{
   const b=axisAt(r,s);
   return [((b.x-left-w*.5)*k).toFixed(2),((b.z-top-h*.5)*k).toFixed(2)]
  };
  const path='M'+Array.from({length:100},(_,j)=>project(r.length*j/99).join(',')).join('L');
  return '<svg class="paMap" viewBox="-163 -85 248 170" aria-hidden="true">'+
   '<g stroke="currentColor" fill="none" transform="rotate(-7)">'+
   '<g opacity=".78" stroke-width="2">'+[-8,0,8].map(d=>'<path d="M-154 '+d+'q18-5 36 1t32-1 28 1"/>').join('')+'</g>'+
   '<path d="'+circularCut+'" fill="#11273398" stroke-width="2.3"/><circle r="70" stroke-width=".85" stroke-dasharray="86 2 27 1 32 2"/>'+
   '<path d="M-58-25  -38-41H38L58-25M-57 27-38 41H38L57 27" stroke-width="1.3"/>'+
   '<path fill="currentColor" stroke="none" d="M-61-19l3 7-3 8-3-8ZM61-19l3 7-3 8-3-8ZM-61 4l3 7-3 8-3-8ZM61 4l3 7-3 8-3-8Z"/>'+
   '<g text-anchor="middle" stroke="none" fill="currentColor"><text y="-46">墨海</text><text y="61">信局</text></g></g>'+
   '<path d="'+path+'" stroke="#171d24ba" stroke-width="5" fill="none" stroke-linecap="round"/>'+
   '<path class="paTrace" pathLength="100" d="'+path+'" stroke="#ffe3a0" stroke-width="2.8" fill="none" stroke-linecap="round"/>'+
   r.stations.map((s,j)=>{
    const [x,y]=project(s),last=j===r.ids.length-1;
    return '<g transform="translate('+x+' '+y+')">'+
     (last||!j?'<circle r="9.7" stroke="#fff2cf9e" stroke-width=".95" fill="none"/>':'')+
     '<circle r="'+(j===0||last?6.1:3.45)+'" fill="'+(j===0?'#365a5e':last?'#c53d25':'#fff2cf')+'" stroke="'+(last||!j?'#fff3cd':'#5f3f21')+'" stroke-width="1.9"/></g>'
   }).join('')+'</svg>'
 }
 // A paired feather print and a pressed, irregular medallion for each delivery grade.
 function postPin(n){
  const [ink,light]=[['#483529','#ffe5aa'],['#6b3425','#ffb994'],['#253744','#e4f6ff'],['#813524','#ffdf8b']][n];
  const wings=[-1,1].map(s=>'<g transform="scale('+s+' 1)">'+
   '<path fill="currentColor" d="M30 9Q58-12 104-27L94-17 116-31Q110-13 78-5L46 8Q73 2 103-11Q97 3 65 10L37 16ZM33 20Q68 15 89 8Q80 22 45 24L74 22Q62 31 30 28Z"/>'+
   '<path fill="none" stroke="'+ink+'" stroke-width="1.3" d="M43 6Q87-8 105-20M41 13Q83 4 94-4M40 22 80 14"/>'+
   '<path fill="currentColor" d="M44 0Q60-21 88-23Q60-11 44 0ZM37 34Q59 30 74 34L53 35 62 39ZM56-32l3 6 6 3-6 2-3 7-2-7-7-2 7-3Z"/></g>').join('');
  return '<svg class="paPin" viewBox="-120 -61 240 121" aria-hidden="true" style="color:'+light+'">'+wings+
   '<g transform="scale(.61)"><path d="'+circularCut+'" fill="'+ink+'" stroke="currentColor" stroke-width="4.4"/>'+
   '<circle r="65" fill="none" stroke="currentColor" stroke-width="1.9"/>'+
   '<path d="M0-91 8-75 0-60-8-75ZM0 91 8 75 0 60-8 75Z" fill="currentColor"/></g>'+
   '<text text-anchor="middle" y="18" fill="currentColor">'+ranks[n][0]+'</text></svg>'
 }
 function paButton(label,call,icon='',style=''){
  const toggle=style==='paToggle'?' aria-pressed="'+showGhost+'"':'';
  return '<button class="paButton '+style+'"'+toggle+' onclick="audioStart();FlightPost.'+call+'">'+(icon?glyph(icon):'')+label+'</button>'
 }
 function paInfo(leaf,label,icon){
  return '<button class="paButton paLink" data-leaf="'+leaf+'">'+glyph(icon)+label+'</button>'
 }
 const badge=n=>'<span class="paBadge paGrade'+n+'">'+glyph('wing')+ranks[n]+'</span>';
 function metrics(r){
  return '<div class="paMetrics">'+[
   ['route','航程',Math.round(r.length),'米'],['time','时限',r.limit,'秒'],['ring','最少穿环',r.req[0][1],'/ '+r.count]
  ].map(([ic,k,v,u])=>'<div><small>'+glyph(ic)+k+'</small><strong>'+v+'</strong><span>'+u+'</span></div>').join('')+'</div>'
 }
 function record(b){
  return b?'<div class="paRecord">'+badge(b.rank)+'<span>最快 <b>'+time(b.ms/1000,true)+'</b></span><span>最高 <b>'+b.points+'</b> 分</span><span>送达 <b>'+b.wins+'</b> 次</span></div>':''
 }
 function pane(r,b){
  const root=$('flightPreview');
  root.innerHTML='<div class="paVista">'+postArt(r,true)+
   '<div class="paVistaLabel"><small>'+routeLabel(r)+'</small><strong>'+r.name+'</strong>'+routeTitle(r)+'</div>'+routeMap(r)+'</div>'+
   '<div class="paRouteSummary"><div class="paOneLine">'+(b?record(b):'<p>'+r.task+'</p>')+'</div>'+metrics(r)+'</div>';
  const context=$('postContext');
  context.innerHTML=glyph(b?'letter':'guide')+(b?'重读信笺':'飞行指南');
  context.dataset.leaf=b?'letter':'help';
  for(const [j,button] of Array.from($('flightRoutes').children).entries())button.setAttribute('aria-current',String(j===r.i))
 }
 function board(){
  const all=manifest(),rows=all.map(best),fixed=rows.slice(0,letters.length);
  $('sheet').innerHTML='<section id="flightBoard" class="postAir"><div class="paDepartures">'+
   '<div class="paBrand">'+postRaven()+'<h2>飞鸦急递</h2></div>'+
   '<div class="paTally"><span>'+glyph('mail')+'送达 <b>'+fixed.filter(Boolean).length+'</b> / 9</span><span>'+glyph('wing')+'金羽 <b>'+fixed.filter(b=>b?.rank===3).length+'</b> / 9</span></div>'+
   '<nav id="flightRoutes" aria-label="选择航线">'+all.map((r,i)=>{
    const rank=rows[i]?.rank||0;
    return '<button class="paRoute" aria-label="'+r.name+'，'+r.style+'，'+ranks[rank]+'" onclick="audioStart();FlightPost.brief('+i+')">'+
     '<span class="paSeq">'+(r.special?glyph('sun'):postNumber(i))+'</span><b>'+r.name+'</b><small>'+r.style+'</small>'+
     (rank?badge(rank):glyph('chevron'))+'</button>'
   }).join('')+'</nav>'+paButton('返回主菜单','leave()','back','paLink')+'</div>'+
   '<div class="paPreview"><article id="flightPreview" aria-live="polite"></article>'+
   '<div class="paActions"><button class="paButton paLink" id="postContext" data-leaf="help"></button><button class="paButton paMain" id="postContinue">投递详情'+glyph('next')+'</button></div></div></section>';
  pane(all[choice],rows[choice]);
  $('postContinue').onclick=()=>{audioStart();brief(choice)};
  bindLeaves();
  observer=new MutationObserver(()=>{
   if(mode==='courier'&&selected!==choice&&all[selected]){choice=selected;pane(all[choice],rows[choice])}
  });
  observer.observe($('flightRoutes'),{subtree:true,attributeFilter:['class']})
 }
 function ghostChoice(){
  return paButton('蓝影 '+(showGhost?'开':'关'),'toggleGhost()','replay','paToggle')
 }
 function preview(){
  const r=routes[choice],b=best(r);
  $('sheet').innerHTML='<section id="flightBrief" class="postAir paPair">'+
   '<div class="paVista">'+postArt(r)+'<div class="paVistaLabel"><small>'+routeLabel(r)+'</small><h2>'+r.name+'</h2>'+routeTitle(r)+'</div></div>'+
   '<div class="paSide">'+franking()+'<div class="paEyebrow">'+glyph('mail')+(r.special?'今日特递':'第'+postNumber(r.i)+'封信')+'</div>'+
   '<h3>投递要求</h3><p>'+r.task+'</p>'+metrics(r)+record(b)+
   '<div class="paActions">'+paButton('启程','begin()','play','paMain')+paButton('慢飞练习','begin(true)','practice')+(b?ghostChoice():'')+'</div>'+
   '<div class="paLinks">'+paInfo('help','飞行指南','guide')+paInfo('rank','评等规则','medal')+paButton('另选航线','list()','list','paLink')+'</div></div></section>';
  bindLeaves()
 }
 function pauseCard(){
  const q=courier,r=q.r;
  $('sheet').innerHTML='<section id="flightPause" class="postAir">'+postRaven()+'<div class="paEyebrow">'+glyph('stop')+(q.practice?'练习暂停':'投递暂停')+'</div>'+
   '<h2>'+r.name+'</h2><div class="paBar" role="progressbar" aria-valuenow="'+Math.floor(100*q.s/r.length)+'" aria-label="航程"><i style="width:'+100*q.s/r.length+'%">'+glyph('bird')+'</i></div>'+routeTitle(r)+
   '<div class="paPauseData"><div><small>已用时</small><strong>'+time(q.t)+'</strong></div><div><small>穿环</small><strong>'+q.hits+'</strong><span> / '+r.count+'</span></div></div>'+
   '<div class="paPauseActions">'+paButton('继续飞行','resume()','play','paMain')+paButton('重新起飞','retry()','retry')+
   paInfo('help','飞行指南','guide')+(q.prior?ghostChoice():'')+paButton('另选航线','list()','list')+paButton('返回主菜单','leave()','home')+'</div></section>';
  bindLeaves()
 }
 function report(){
  const q=courier,r=q.r,b=q.prior,ok=q.rank>0;
  const title=q.practice?'练习结束':ok?'信已送达':q.arrived?'印记不足':'投递超时';
  const status=q.practice?'练习不计纪录':!ok?'未达投递要求':!q.saved?'未能保存纪录':!b?'首次送达':q.faster?'刷新最快纪录 '+sign(q.t-b.ms/1000)+' 秒':q.top?'刷新最高分':q.t===b.ms/1000?'追平最快纪录':'比最快慢 '+seconds(q.t-b.ms/1000);
  const advice=!ok?(q.arrived?'还差 '+(r.req[0][1]-q.hits)+' 环。试着在接近金心时减速。':'还差 '+Math.ceil(r.length-q.s)+' 米。连穿风环可以追回时间。'):'你已达到投递要求，可以正式启程了。';
  const letter=ok&&!q.practice?letterText(r):'<p class="paAdvice">'+advice+'</p>';
  $('sheet').innerHTML='<section id="flightReport" class="postAir paPair">'+
   '<div class="paVista paDelivery">'+postArt(r)+'<div class="paResultTitle">'+
   (ok?postPin(q.rank):glyph('mail'))+'<h2>'+title+'</h2><span>'+r.name+(ok?' · '+ranks[q.rank]:'')+'</span>'+routeTitle(r)+'</div></div>'+
   '<div class="paSide"><div class="paEyebrow">'+glyph(ok?'check':'time')+status+'</div>'+
   '<div class="paTime"><strong>'+time(q.t,true)+'</strong><span><b>'+q.points+'</b> 分</span></div>'+
   '<div class="paCounts"><span>穿环 <b>'+q.hits+'</b> / '+r.count+'</span><span>金心 <b>'+q.cores+'</b></span><span>最高连穿 <b>'+q.bestCombo+'</b></span></div>'+
   letter+'<div class="paActions">'+paButton(q.practice?'正式投递':'再飞一次','begin()',q.practice?'play':'retry','paMain')+
   (ok&&!r.special&&!q.practice&&choice<letters.length-1?paButton('下一封','brief('+(choice+1)+')','mail'):'')+
   (q.practice||!ok?paButton('慢飞练习','begin(true)','practice'):'')+'</div>'+
   '<div class="paLinks">'+paInfo('rank','计分详情','stats')+paButton('另选航线','list()','list','paLink')+paButton('返回主菜单','leave()','home','paLink')+'</div></div></section>';
  bindLeaves()
 }
 function letterText(r){
  const cut=r.reply.lastIndexOf('。',r.reply.length-2)+1;
  return '<div class="paLetter"><strong>'+glyph('letter')+r.to+'</strong><p>'+
   r.reply.slice(0,cut)+(cut?'<br>':'')+r.reply.slice(cut)+'</p></div>'
 }
 function instructions(r){
  const keysOf=(...names)=>names.map(n=>key(bound(n))).join('');
  return '<div class="paGuideText"><p>渡鸦自动前飞。穿环得印，连穿提速，漏环失速。金心补充更多风力。</p>'+
   '<div class="paControls">'+[
    ['横移、升降',keysOf('KeyA','KeyD')+' '+keysOf('KeyW','KeyS'),'左摇杆'],
    ['按住加速',keysOf('ShiftLeft'),'A / RT'],['按住减速',keysOf('Space'),'X / LT'],['暂停、继续',key('Esc'),'开始 / B']
   ].map(([action,keys,pad])=>'<div><b>'+action+'</b><span>'+keys+'</span><span>'+pad+'</span></div>').join('')+'</div>'+
   '<p class="paPeek">飞行时按住 '+key('F1')+' 或手柄左摇杆键显示按键和雷达。</p>'+
   '<p>穿青环自动加速。双环任选其一。加速会消耗风力，减速更容易瞄准。</p><p class="paTip">'+r.tip+'</p>'+
   '<small>成绩单独保存，慢飞练习不计纪录。蓝影会重现你的最快投递。</small></div>'
 }
 function scoring(r,q){
  return '<div class="paRules"><div class="paGrades"><div><span>评等</span><span>时限</span><span>穿环</span><span>金心</span></div>'+
   r.req.map(([sec,num,stars],j)=>'<div>'+badge(j+1)+'<span>'+shortTime(sec)+' 秒</span><span>'+num+' / '+r.count+
    '</span><span>'+(stars||'—')+'</span></div>').reverse().join('')+'</div>'+
   '<p>三项都达标，即可获得对应羽章。取得铜羽就算送达。</p>'+
   (q?'<div class="paScoreLines">'+[['穿环',q.hits*100],['金心',q.cores*80],['借风 '+q.winds+' 次',q.winds*60],['最高连穿',q.bestCombo*45],['剩余时间',Math.round(max(0,r.limit-q.t)*80)]].map(([name,v])=>'<span>'+name+'<b>+'+v+'</b></span>').join('')+'</div>'+
     '<small>比弯道中线'+(q.shorter>=0?'少飞':'多飞')+' '+abs(q.shorter).toFixed(1)+' 米</small>':'')+
   '<p>每环 100 分，金心另加 80 分，借风另加 60 分。最高连穿每环 45 分，剩余每秒 80 分。</p></div>'
 }
 function bindLeaves(){
  for(const button of $('sheet').querySelectorAll('[data-leaf]'))button.onclick=()=>{
   audioStart();sfx('paper');
   const index=opts.indexOf(button),r=courier?.r||routes[choice],id=button.dataset.leaf;
   const title=id==='letter'?'信笺':id==='rank'?courier?'计分详情':'评等规则':'飞行指南';
   const text=id==='letter'?letterText(r)+record(best(r)):id==='rank'?scoring(r,courier):instructions(r);
   observer?.disconnect();
   $('sheet').innerHTML='<section id="postLeaf" data-return="'+index+'" class="postAir paPair paLeaf"><div class="paVista">'+
    postArt(r,id==='help')+'<div class="paVistaLabel"><small>'+routeLabel(r)+'</small><strong>'+r.name+'</strong>'+routeTitle(r)+'</div></div>'+
    '<div class="paSide">'+(id==='letter'?franking():'')+'<h2>'+title+'</h2>'+text+'<div class="paActions"><button id="postClose" class="paButton paMain">'+glyph('back')+'返回</button></div></div></section>';
   $('postClose').onclick=closeLeaf;menuOptions()
  }
 }
 function closeLeaf(){
  const previous=Number($('postLeaf').dataset.return);
  uiMode();select(previous,false);sfx('paper')
 }
 function clearInput(){keys={};queue=null;stick=[0,0]}
 function brief(i){
  if(!routes[i])return;
  if(courier)resetScene();
  choice=i;mode='courierBrief';uiMode();sfx('paper')
 }
 function resetScene(){
  courier=null;mode='menu';spawn(2,true)
 }
 function list(){
  if(courier)resetScene();
  mode='courier';uiMode()
 }
 function results(){
  clearInput();mode='courierResult';uiMode()
 }
 function pause(){
  if(mode!=='courierRace')return;
  if(courier.done){results();return}
  clearInput();mode='courierPause';uiMode()
 }
 function resume(){
  clearInput();mode='courierRace';uiMode()
 }
 function retry(){begin(courier.practice)}
 function leave(){
  courier=null;toMenu()
 }
 function toggleGhost(){
  const i=selected;
  showGhost=!showGhost;writeValue(ghostKey,showGhost?'1':'0');uiMode();select(i,false)
 }
 function back(){
  if(!$('modal').hidden&&$('postLeaf')){closeLeaf();return true}
  if(mode==='courier')leave();
  else if(mode==='courierRace')pause();
  else if(mode==='courierPause')resume();
  else if(mode==='courierBrief'||mode==='courierResult')list();
  else return false;
  return true
 }
 function ui(){
  observer?.disconnect();observer=null;
  const hud=$('flightHUD');
  if(hud)hud.hidden=mode!=='courierRace';
  if(mode==='courierRace'){
   $('modal').hidden=true;mountHUD();return true
  }
  if(mode==='courier')board();
  else if(mode==='courierBrief')preview();
  else if(mode==='courierPause')pauseCard();
  else if(mode==='courierResult')report();
  else{courier=null;return false}
  labels();menuOptions();
  if(mode==='courier'&&choice)select(choice,false);
  return true
 }
 // The small reticle lives in the plane of the NEXT hoop. Its projection tracks
 // the same axis and lateral coordinates used by crossGate, including bends.
 function crossingGuide(q,g,chosen,dist){
  const pip=$('flightPip'),edge=$('flightEdge');
  const project=(x,y)=>{
   const p=offset(g.axis,x,y),z=dot(sub(p,camera.p),camF),v=xf(VP,...p);
   return [v[0]/max(z,.5),-v[1]/max(z,.5),z]
  };
  const [x,y,z]=project(q.x,q.y);
  const [u,v,w]=project(...target(chosen,q.t));
  const unsafe=z<.25||abs(x)>.91||abs(y)>.75;
  pip.hidden=unsafe||q.done;
  if(!pip.hidden){
   pip.style.left=50+50*x+'%';pip.style.top=50+50*y+'%';
   pip.className=dist<=chosen.inner?'perfect':dist<=chosen.r?'inside':'';
   // At the instant of crossing the character occludes its own projection.
   pip.style.opacity=String(.21+.79*smooth(clamp((g.s-q.s-1)/3.6)))
  }
  edge.hidden=(!unsafe&&w>.25&&abs(u)<.91&&abs(v)<.77)||q.done;
  if(!edge.hidden){
   const a=max(abs(u)/.87,abs(v)/.68,.001);
   edge.style.left=50+50*u/a+'%';edge.style.top=50+50*v/a+'%';
   edge.style.transform='translate(-50%,-50%) rotate('+atan2(v,u*aspect)+'rad)'
  }
 }
 function mountHUD(){
  const r=courier.r;
  if(!$('flightHUD'))$('view').insertAdjacentHTML('beforeend','<div id="flightHUD"></div>');
  const hud=$('flightHUD');hud.hidden=false;
  const wing='<path d="M4 1C30 10 72 14 126 14L132 21Q31 17 4 1Z M34 15Q72 21 123 22L126 25Q58 24 34 15Z"/>';
  hud.innerHTML=`
   <header>
    <div class="flightWhere">
     <svg class="postBird" viewBox="0 0 90 90" aria-hidden="true">
      <path fill="#762418" stroke="#ffe9be" stroke-width="1.6" d="M44 3C68 2 85 22 86 43c1 22-17 43-39 44C23 89 4 70 3 46 2 22 21 4 44 3Z"/>
      <path fill="#b9321e" d="M46 5A40 40 0 1 0 85 48L81 60l1-14q-1-21-16-32l7 3q-9-10-27-12"/>
      <g fill="none" stroke="#f9dda1" stroke-width="1.16"><circle cx="45" cy="45" r="36.8" stroke-dasharray="89 6 16 2 27 1 71 28"/><path d="M11 42A34 34 0 0 1 49 11M79 49Q76 72 52 78M8 69l4-4m7 16l5-7M69 6l-3 6M83 20l-6 4"/></g>
      <g fill="#fff1c4">
       <path d="M14 28Q27 26 38 33L27 22Q45 24 52 38L57 34Q62 27 68 33L77 36L67 38Q61 39 61 45C58 52 52 55 43 55L27 72l3-10-16 4 21-15Q26 50 18 42L32 44 14 35 30 38Z"/>
       <path d="m45 54-3 8-7 6 9-4 4-9M51 53l1 6-5 4 8-2-1-8M52 13l1.7 5.6 5.3 1.8-5.3 1.5-1.7 5.8-1.7-5.8-5.3-1.5 5.3-1.8Z"/>
      </g>
      <g fill="none" stroke="#92271b" stroke-width="1.55" stroke-linecap="round">
       <path d="M29 28Q43 34 48 44M21 31Q40 36 45 47M32 41 41 47M36 51Q53 50 60 38M66 35l6 .5"/><circle cx="62.6" cy="33.9" r="1" fill="#92271b"/>
      </g>
      <path d="M55 41 52 50l5 1 3-9Zm8 7h11M57 54h9m-8 3h12m-6 3h3" stroke="#f9d591" stroke-width="1.3" fill="none"/>
     </svg>
     <div class="postMeta">
      <div class="postName"><b>${r.name}</b><span id="flightLeg"></span></div>
      <div class="postCount">
       <svg class="postTarget" viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="2.4"><circle cx="16" cy="16" r="11"/><path d="M16 1v7M16 24v7M1 16h7M24 16h7"/><circle cx="16" cy="16" r="2.7" fill="currentColor" stroke="none"/></svg>
       <b id="flightHit"></b><small>/ ${r.count}</small>
       <span class="postCore"><svg viewBox="0 0 36 36"><path d="m18 1 5 12 12 5-12 5-5 12-5-12-12-5 12-5Z" fill="#ffce53" stroke="white" stroke-width="2"/><path d="M18 8 20 16 28 18 20 20 18 28 16 20 8 18 16 16Z" fill="white"/></svg><em id="flightGold"></em></span>
       <span id="flightChain"></span>
      </div>
     </div>
    </div>
    <div class="flightProgress"><div class="flightRail"><i id="flightBar"></i><b id="flightChase" hidden></b>${r.stations.map(s=>'<em style="left:'+s/r.length*100+'%"></em>').join('')}</div></div>
    <div class="flightTime">
     <div id="timerFace">
      <svg viewBox="0 0 38 42" fill="none" aria-hidden="true" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
       <path d="M7 5h24m-22 2q0 7 10 14Q8 28 9 35m20 0q0-7-10-14Q29 14 29 7M7 37h24M4 2h30M4 40h30"/>
       <path fill="currentColor" stroke="none" d="M13 11h12l-6 7ZM12 33q3-6 7-6 4 0 7 6Z"/>
       <path d="M19 23v1M5 12v18M33 12v18" stroke-width="1.2"/>
      </svg>
      <b id="flightClock"></b><small id="flightCenti"></small>
     </div>
     <button id="flightStop" onclick="FlightPost.pause()" aria-label="暂停"><svg viewBox="0 0 24 24" fill="currentColor"><rect x="5" y="4" width="5" height="16" rx="1.6"/><rect x="14" y="4" width="5" height="16" rx="1.6"/></svg></button>
     <span id="flightSplit"></span>
    </div>
   </header>
   <span id="flightPip" hidden><svg viewBox="0 0 58 22"><path d="M0 2 20 8 20 13 9 10ZM58 2 38 8 38 13 49 10Z" fill="currentColor"/><circle cx="29" cy="11" r="6" fill="#fff" stroke="#143b59" stroke-width="2"/><path d="M29 21 26 18H32Z" fill="#fff"/></svg></span>
   <span id="flightEdge" hidden><svg viewBox="0 0 28 32"><path d="M4 2 24 16 4 30 10 16Z" fill="#ffcf57" stroke="#fff" stroke-width="2.5"/></svg></span>
   <div id="flightMessage" aria-live="polite"></div><span id="flightEcho" hidden>蓝影</span>
   <div id="flightStart"><b></b><span>${courier.practice?'慢飞练习':lands[r.ids.at(-1)][4]+'　·　'+Math.ceil(r.length)+' m'}</span></div>
   <div id="flightMotor">
    <span id="flightCorner" hidden></span>
    <svg class="fuelWing" viewBox="0 0 364 34" aria-hidden="true">
     <defs><linearGradient id="fuelFade" x1="0" x2="1"><stop stop-color="#ffe9a6"/><stop offset=".69" stop-color="#ffbd4d"/><stop offset="1" stop-color="#fff9cc"/></linearGradient>
     <clipPath id="flightCharge"><rect id="flightFuel" width="134" height="32" /></clipPath>
     <g id="wingPath"><g fill="#26303bd9" stroke="#fff0c1b2" stroke-width="1.4">${wing}</g>
      <g clip-path="url(#flightCharge)" fill="url(#fuelFade)">${wing}</g>
      <path d="m78 12 5 7M108 14l5 7M50 9l4 6" stroke="#5e321a" stroke-width="1.65"/>
     </g></defs>
     <use href="#wingPath"/><use href="#wingPath" transform="translate(364,0) scale(-1,1)"/>
    </svg>
    <div class="postVelocity"><b id="flightSpeed"></b><small>米 / 秒</small></div><span id="flightMode"></span>
   </div>
   <aside id="flightSight"><div id="flightAim"><i></i><i></i><b></b></div><span id="flightRange"></span></aside>
   <div id="flightGuide"><span id="flightSteer"></span><span id="flightBoost"></span></div>`;
  courier.hudPad=null;courier.hudStep=-1;updateHUD()
 }
 function updateHUD(){
  const q=courier,r=q.r,g=r.gates[q.step],full=detailVisible();
  const text=(id,v)=>textIfChanged($(id),v);
  if(q.hudPad!==isPad){
   $('flightStop').title=isPad?'开始 · 暂停':'Esc · 暂停';
   $('flightBoost').innerHTML=key(isPad?'A':bound('ShiftLeft'))+'加速　'+key(isPad?'X':bound('Space'))+'减速';
   $('flightSteer').innerHTML=isPad?'左摇杆　横移 / 升降':key(bound('KeyA'))+key(bound('KeyD'))+'横移　'+key(bound('KeyW'))+key(bound('KeyS'))+'升降';
   q.hudPad=isPad
  }
  const left=max(0,r.limit-q.t),zoneGoal=r.ids.at(-1);
  const stamp=time(left).split('.');
  text('flightClock',stamp[0].replace(/^00:/,''));text('flightCenti','.'+stamp[1]);
  $('timerFace').classList.toggle('urgent',left<6&&!q.done);
  $('timerFace').classList.toggle('minutes',stamp[0].slice(0,2)!=='00');
  text('flightSpeed',q.speed.toFixed(1));
  text('flightMode',q.brake?'收翅':q.drag?'失速':q.gust?'借风':q.boost?'振翅':'滑翔');
  text('flightLeg',(q.practice?'练习 · ':'')+Math.ceil(max(0,r.length-q.s))+' m');
  const corner=$('flightCorner');corner.hidden=!q.corner||q.done;
  if(!corner.hidden){
   const saving=q.cut>.016;
   text('flightCorner',(q.corner>0?'右弯':'左弯')+(saving?'　−'+Math.round(q.cut*100)+'%':''));
   corner.classList.toggle('saving',saving);
   corner.classList.toggle('right',q.corner>0)
  }
  $('flightFuel').style.transform='scaleX('+q.energy/100+')';
  $('flightBar').style.transform='scaleX('+q.s/r.length+')';
  $('flightChase').hidden=q.blue===null;
  if(q.blue!==null)$('flightChase').style.left=q.blue*100+'%';
  const echo=$('flightEcho');
  let visible=false;
  if(ghosts.length&&q.blue*r.length>q.s+1.67&&full){
   const marker=plus(q.ghost.pos,[0,1.04,0]);
   const depth=dot(sub(marker,camera.p),camF);
   if(depth>1){
    const p=xf(VP,...marker),x=50+50*p[0]/depth,y=50-50*p[1]/depth;
    visible=x>12&&x<87&&y>31&&y<68;
    if(visible){echo.style.left=x+'%';echo.style.top=y+'%';echo.style.opacity=ghosts[0].life}
   }
  }
  echo.hidden=!visible;
  $('flightStart').hidden=!q.ready;
  if(q.ready)textIfChanged($('flightStart').firstElementChild,String(Math.ceil((q.ready-1e-8)/.8)));
  if(q.hudStep!==q.step){
   text('flightHit',String(q.hits));
   $('flightHit').classList.toggle('qualified',q.hits>=r.req[0][1]);
   text('flightGold',String(q.cores));text('flightChain','连穿 '+q.combo);
   if(q.prior){
    const gap=q.split;
    text('flightSplit',gap==null?'最快 '+time(q.prior.ms/1000):abs(gap)<.005?'与最快持平':(gap<0?'领先 ':'落后 ')+seconds(abs(gap)));
    $('flightSplit').classList.toggle('ahead',gap<0)
   }
   q.hudStep=q.step
  }
  $('flightSplit').hidden=!full&&(q.t-q.commentAt>1.75||q.done);
  const toast=$('flightMessage'),age=q.t-q.commentAt,note=q.done?q.rank?q.stamped?'信已送达':lands[zoneGoal][4]+' · 投信':q.arrived?'印记不足':'超时':age<.83?q.comment:'';
  text('flightMessage',note.replaceAll('　·　',' · '));
  toast.dataset.accent=q.done?q.rank?'heart':'miss':q.accent||'';
  toast.hidden=!note;
  if(note){
   toast.style.opacity=q.done?1:clamp((.83-age)*5);
   toast.style.marginTop=(!q.done&&document.body.dataset.motion!=='low'?-age*.86:0)+'em'
  }
  $('flightSight').hidden=!g||!full;
  if(g&&!q.done){
   let chosen=null,dist=Infinity;
   const place=(el,x,y)=>{el.style.left=(50+x*100/14)+'%';el.style.top=(50-y*100/10.5)+'%'};
   const [a,b,me]=$('flightAim').children;
   if(full){place(me,q.x,q.y);b.hidden=g.targets.length===1}
   let tag=g.targets.length===2?'任选一环':g.targets[0].wind?'青环借风':'下一环';
   for(let j=0;j<g.targets.length;j++){
    const obj=g.targets[j],el=j?b:a,[x,y]=target(obj,q.t),d=hypot(x-q.x,y-q.y);
    if(!chosen||d/obj.r<dist/chosen.r){chosen=obj;dist=d}
    if(full){
     place(el,x,y);el.style.width=(obj.r*100/7)+'%';
     el.className=(obj.wind?'wind ':'')+(d<=obj.inner?'core':d<=obj.r?'aligned':'');
     if(d<=obj.r)tag=d<=obj.inner?'对准金心':'已对准'
    }
   }
   if(full)text('flightRange',tag+'　'+Math.ceil(g.s-q.s)+' m');
   crossingGuide(q,g,chosen,dist)
  }else $('flightPip').hidden=$('flightEdge').hidden=true;
  $('flightGuide').hidden=q.done||!full;
  $('flightMotor').hidden=q.done||!!q.ready;
  $('flightMotor').classList.toggle('surge',q.boost);
  $('flightHUD').classList.toggle('draft',q.boost&&!subtleInk);
  $('flightHUD').classList.toggle('delivered',q.done)
 }
 function frame(dt){
  advance(dt);
  if(!courier)return;
  present(dt);render();if(mode==='courierRace')updateHUD()
 }
 addEventListener('blur',pause);
 document.addEventListener('visibilitychange',()=>{if(document.hidden)pause()});
 return {ui,back,effects,frame,begin,pause,resume,brief,retry,list,leave,toggleGhost,
  manifest,best,target,axisAt,advance}
})();
function courierUI(){return FlightPost.ui()}
function courierBack(){return FlightPost.back()}
function courierFrame(dt){FlightPost.frame(dt)}
function courierFX(){FlightPost.effects()}

