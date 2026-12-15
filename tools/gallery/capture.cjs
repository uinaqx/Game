// Called from tests/run.cjs in an isolated, stepped Chromium context.
// This file contains capture directions only. All art is drawn by the game.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async (p,shot)=>{
 const scenes=require(process.env.GALLERY_PLAN?path.resolve(process.env.GALLERY_PLAN):'./scenes.cjs');
 const edition=process.env.HTML?require('node:crypto').createHash('sha256').update(fs.readFileSync(process.env.HTML)).digest('hex'):null;
 const dir=path.resolve(process.env.CAPTURES||'outputs/tests');
 const chosen=process.env.SELECT?.split(',')||[];
 for(const name of chosen)assert.ok(Object.hasOwn(scenes,name),'Unknown frame '+name);
 const first=await p.evaluate(async()=>{
  await Promise.all(['16px InkSans','16px InkSong','16px InkBrush','600 19px AirNum'].map(s=>document.fonts.load(s)));
  // Use a returning player's disposable profile so achievement banners do not obscure photographs.
  for(const [key] of distinctions)honors.add(key);
  // Sample animation by simulation steps. Particle positions can vary between runs.
  window.setGalleryShot=function(args){
   if(mode==='photo')exitPhoto();
   if(reel)endReel();
   if(FlightPost&&courier)FlightPost.leave();
   if(mode==='library')closeBook();
   if(mode==='atlas')survey();
   if(hunt)huntReturn();
   if(mode!=='menu')toMenu();
   const [kind,...spec]=args;
   const t0=performance.now();
   const steps=n=>{for(let i=0;i<n;i++)tick(1/120)};
   const t=()=>{if(gl.isContextLost()||gl.getError())throw Error('GL error');return Math.round(performance.now()-t0)};
   const hud=()=>{
    const base=camera;camera={...base,p:base.p.slice()};
    cameraEffects();if(typeof openSight==='function')openSight(1/60);
    render();updateHud();camera=base
   };
   P.mantleKick=0;elapsed=2.43;interfaceStyle=1;updatePreferences();
   if(kind==='fly'){
    const [route,gate,distance,useBoost=1,target=-1]=spec;
    page('courier');FlightPost.brief(route);FlightPost.begin();
    const q=courier,d=q.r.gates[gate].s-distance;
    for(let n=0;n<6700&&q.s<d&&!q.done;n++){
     const choice=q.r.gates[q.step]?.targets.at(target);
     const [x,y]=choice?FlightPost.target(choice,q.t):[0,0];
     const dx=x-q.x-.054*q.vx,dy=y-q.y-.054*q.vy;
     keys={KeyA:dx<-.13,KeyD:dx>.13,KeyW:dy>.13,KeyS:dy<-.13,ShiftLeft:!!useBoost};
     FlightPost.advance(1/60)
    }
    keys={};courierFrame(0);
    return {mode,route:q.r.name,step:q.step,zone,elapsed,dt:t()}
   }
   openKing();stopVoice();guideT=enterTime=opening=noticeT=0;
   const setup=(i,armored=false)=>{
    quest.seen=Array.from({length:i+1},(_,j)=>j);
    quest.cleared=[4,8,20,27,30,36,43].filter(n=>n<i);
    if(i>=32)quest.cleared.push(13);
    quest.patrols=i>0?[0,1,2,3,4]:[];
    if(!armored&&i!==0)quest.cleared.push(i);
    if(i>=32)quest.endings=['vigil'];
    arrive(i);guideT=enterTime=opening=noticeT=0;
    P.q=i===0?0:25;stopVoice();weatherVector(true)
   };
   if(kind==='walk'){
    const [i,offset,angle,pitch,run=0,robecolor=0,lens=1,clock=1.87,dirs='W']=spec;
    setup(i);elapsed=clock;
    quest.look=robecolor;P.pos=plus(centre(i),[offset[0],0,offset[1]]);P.yaw=P.gaitYaw=freeYaw=angle;look=pitch;
    lensAngle=lens;pose(P,false);
    cameraStep(0,true);steps(27);
    if(run){keys={ShiftLeft:true};for(const d of dirs)keys['Key'+d]=true;steps(run)}
    keys={};weatherVector(true);hud();lensAngle=1;
    return {mode,zone,act:P.act,travel:sub(P.pos,centre(i)),labels:$('region').textContent,dt:t()}
   }
   if(kind==='photo'){
    const [i,n,from,to,fov,clock=1.87,dof=0,roll=0,exp=1]=spec;
    setup(i);elapsed=clock;
    const local=n<0?null:HarborLife.streets.get(i)[n];
    const T=local?chain(move(...local.p),ry(local.orbit?0:local.yaw)):move(...centre(i));
    const eye=xf(T,...from),aim=xf(T,...to);
    const shot=focusPoint(eye,aim,fov,roll);
    // Subjects remain in the simulation. Only the player steps behind the lens.
    const dir=norm(sub(eye,aim)),where=plus(eye,mul(dir,1.52));
    P.pos=[where[0],centre(i)[1],where[2]];
    if(rangeXZ(P.pos,centre(i))>lands[i][3]-1.14){
     const projected=mul(norm(sub(P.pos,centre(i))),lands[i][3]-1.14);
     P.pos=plus(centre(i),projected)
    }
    P.yaw=shot.yaw;pose(P,false);openPhoto();
    Object.assign(lens,{focus:aim,dist:hypot(...sub(aim,eye)),yaw:shot.yaw,pitch:shot.pitch,fov:shot.fov,roll,exposure:exp,aperture:dof,hide:true});
    weatherVector(true);applyPhoto();render();
    return {mode,zone,subject:local?.job||lands[i][4],move:sub(P.pos,centre(i)),reach:sub(aim,P.pos),dt:t()}
   }
   if(kind==='wild'){
    const [id,time,offset,yaw,pitch,dist,fov]=spec,animal=FieldGuide.habitats[id];
    setup(animal.isle);elapsed=time;openPhoto();
    Object.assign(lens,{focus:plus(animal.pos,offset),dist,yaw,pitch,fov,hide:true,people:false});
    weatherVector(true);applyPhoto();render();
    return {mode,zone,subject:animal.name,dt:t()}
   }
   if(kind==='reel'){
    const [name,index,fraction,time=1.3]=spec;
    startReel(name,null,null,true);
    for(let i=0;i<index;i++)cutNext();
    elapsed=time;reel.t=reel.len*fraction-.16;
    for(let i=0;i<20;i++)filmTick(.008);
    render();
    return {mode,zone,scene:name,shot:reel.shot,line:reel.tag,caption:$('filmLine').textContent,dt:t()}
   }
   if(kind==='atlas'){
    const [i,leaf,detail=0]=spec;
    setup(i);quest.seen=[0,1,2,3,4,5,6,7,8,9,10,14,15,16,18,17,19,20,22,23,24,25,26,27,29];
    quest.cleared=[2,4,5,6,8,9,14,15,17,19,20,22,24,26,27,29];
    quest.fires=firePlaces().filter(i=>quest.seen.includes(i));quest.taken=[5,9,14,15,21];
    quest.chimes=[19,22,26];quest.papers=quest.seen.slice(0,16);
    survey();chartLeaf=leaf;chartLayer=detail;inspectLand(i);render();
    return {mode,leaf,isle:i,dt:t()}
   }
   if(kind==='book'){
    const [i]=spec;
    setup(i);quest.papers=quest.seen.slice();readPaper(i);
    return {mode,zone,paper:books.scrolls[i][0],dt:t()}
   }
   if(kind==='duel'){
    const [i,dist0,angle,name,delay,ability,at,style=0,charge=38,robe=0]=spec;
    setup(i,true);elapsed=1.61;
    duel=true;lockTime=1;
    P.pos=localPt(centre(i),angle,0,0,-dist0);
    P.yaw=theta=face(P,B);P.st=P.fire=100;P.stance=style;P.q=charge;quest.look=robe;
    for(let a of roster){a.wait=15;a.yaw=face(a,P);pose(a,false)}
    pose(P,false);cameraStep(0,true);weatherVector(true);uiMode();
    if(name)attackEnemy(name);
    if(delay>0)steps(delay);if(ability)push(ability);if(at>0)steps(at);
    hud();
    return {mode,zone,skin:B.skin,hp:B.hp,pose:P.act,attack:P.type,enemy:B.type,wind:B.wind,bossTime:B.t,parries:stats.parries,dt:t()}
   }
   throw Error('Unrecognised scene '+kind)
  };
  return {islands:lands.length,actors:Object.keys(meshes).length,W,H,quality,view:[innerWidth,innerHeight]}
 });
 console.log('plate',JSON.stringify(first));
 for(const [name,args] of Object.entries(scenes)){
  if(chosen.length&&!chosen.includes(name))continue;
  const file=path.join(dir,name+'.jpg');
  const meta=path.join(dir,name+'.json');
  if(process.env.RESUME==='1'&&fs.existsSync(file)&&fs.existsSync(meta)){
   const last=JSON.parse(fs.readFileSync(meta,'utf8'));
   if(last.edition===edition&&last.W===first.W&&last.H===first.H&&last.quality===first.quality&&JSON.stringify(last.args)===JSON.stringify(args))continue;
  }
  const result=await p.evaluate(async args=>{
   const result=window.setGalleryShot(args);
   await document.fonts.ready;
   await Promise.all([...document.querySelectorAll('img')].filter(i=>i.getClientRects().length).map(i=>i.decode()));
   return result
  },args);
  const mode={walk:'play',photo:'photo',wild:'photo',reel:'film',fly:'courierRace',duel:'play',atlas:'atlas',book:'library'}[args[0]];
  assert.equal(result.mode,mode,name+' unexpected state '+result.mode);
  if(args[0]==='reel')await p.waitForFunction(()=>$('film').classList.contains('quiet')||!$('filmControls').getClientRects().length||getComputedStyle($('filmControls')).opacity<.05,null,{timeout:125000,polling:100}).catch(()=>{});
  if(await p.evaluate(()=>!$('honor').hidden))await p.waitForFunction(()=>$('honor').hidden,null,{timeout:125000,polling:100});
  await shot(name);
  fs.writeFileSync(meta,JSON.stringify({name,edition,args,result,...first},null,2)+'\n');
  console.log(new Date().toISOString(),JSON.stringify(result));
 }
}
