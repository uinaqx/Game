// In-engine teaser. Linux example:
// HTML=outputs/烬月.html FILM_DIR=/tmp/rushes WIDTH=1280 HEIGHT=720 DETAIL=1 node tests/run.cjs tools/trailer/shoot.cjs
// Set EVERY=24 to sample one frame per second. Unchanged frames can be reused after an interrupted render.
const fs=require('node:fs'),path=require('node:path'),fps=24,frames=fps*60;
module.exports=async page=>{
 const directory=path.resolve(process.env.FILM_DIR||'outputs/rushes');
 fs.mkdirSync(directory,{recursive:true});
 const every=+process.env.EVERY||1,reset=process.env.OVERWRITE==='1';
 await page.evaluate(async fps=>{
  window.filmSounds=[];window.filmLog=[];
  let cur=0;
  const oldSound=sfx;
  sfx=(id,...args)=>{if(!filmActive()&&mode==='play')filmSounds.push([cur/fps,id]);oldSound(id,...args)};
  const board=document.createElement('canvas');board.width=innerWidth;board.height=innerHeight;
  const ctx=board.getContext('2d',{alpha:false}),scale=board.width/1280;
  await document.fonts.ready;
  const dialogue=[[.54,'pro3'],[5.84,'pro4'],[11.57,'wake'],[17.25,'fox1'],[22.05,'fox3'],[43.5,'court5'],[50.19,'whale3']];
  window.scriptMix=dialogue;
  const shots=[
   [0,'arrival',0],[4.5,'arrival',3],[7.5,'arrival',4],[11.25,'run',0],
   [14.5,'arrival',5],[16.625,'home',0],[19.625,'ink',3],[22,'crossing',1],[24.75,'crab',0],
   [27.5,'duel',20],[31.25,'duel',27],[34.625,'duel',30],[38,'duel',13],
   [43.25,'throne',0],[46.5,'throne',4],[50,'street',31],[53.5,'outro',0]
  ];
  function checkpoint(i){
   openKing();quest.seen=lands.map((_,i)=>i);quest.patrols=[0,1,2,3,4];
   quest.cleared=[];zone=i;duel=false;spawn(lands[i][7]);mode='play';
   season=[+(stage===0),+(stage===1)];opening=guideT=enterTime=0;elapsed=1.44;P.pos=centre(i);
   P.yaw=freeYaw=0;look=-.078;prepareFoe();weatherVector(true);uiMode()
  }
  function entry(name,i){
   if(reel)endReel();shadeOut=1;hitChain=0;
   if(name==='run'){
    checkpoint(0);P.pos=[0,6,131.79];keys={KeyW:true};cameraStep(0,true)
   }else if(name==='street'){
    checkpoint(31);P.pos=plus(centre(31),[0,0,-10.77]);freeYaw=PI;look=.019;
    P.yaw=freeYaw;keys={KeyW:true};cameraStep(0,true)
   }else if(name==='outro'){
    checkpoint(0);P.fade=B.fade=1;elapsed=3.2;quest.cleared=[13]
   }else if(name==='duel'){
    checkpoint(i);let [heading,d]=({20:[.31,7.51],27:[-.34,2.87],30:[-.06,6.94],13:[.12,3.21]})[i];
    P.pos=localPt(centre(i),heading,0,0,-d);P.yaw=heading;P.stance=+(i===27);
    P.st=100;P.fire=100;P.q=i===13?89:53;duel=true;theta=heading;lockTime=1;
    for(const a of roster){a.yaw=face(a,P);a.wait=9;pose(a,false)}
    pose(P,false);cameraStep(0,true);
    if(i===20)attackEnemy('bellCharge');
    if(i===27)push('tide');
    if(i===30)attackEnemy('skyDive');
    if(i===13)attackEnemy('pierce')
   }else{
    checkpoint(0);startReel(name,null,null,true);
    for(let k=0;k<i;k++)cutNext();
    elapsed=1.22;
    if(name==='home')elapsed=3.84;
   }
  }
  function control(i,n){
   if(goldCue(B)&&!covered(B)&&B.wind-B.t<.172)push('guard');
   if(i===20&&n===43)push('special');
   if(i===27){
    if(n===22)push('heavy');
    if(n===49){keys={KeyJ:true};push('light')}
   }
   if(i===30){
    if(n===50)push('special');
    if(n===73)push('light')
   }
   if(i===13&&n===32)push('ultimate')
  }
  function caption(t){
   ctx.save();ctx.scale(scale,scale);
   const sound=dialogue.find(([start,id])=>t>=start&&t<start+dialogues.get(id)[4]-.215);
   const fade=(start,stop,edge=.27)=>min(clamp((t-start)/edge),clamp((stop-t)/edge));
   const grad=ctx.createLinearGradient(0,630,0,710);
   grad.addColorStop(0,'rgba(5,15,21,0)');grad.addColorStop(1,'rgba(5,15,21,.82)');
   if(sound){
    const [start,id]=sound,[,,,line,len]=dialogues.get(id);
    ctx.globalAlpha=fade(start,start+len-.215,.208);
    ctx.fillStyle=grad;ctx.fillRect(0,618,1280,102);
    ctx.textAlign='center';ctx.fillStyle='#fff6df';ctx.font='25px InkSong';ctx.shadowBlur=7;ctx.shadowColor='#061422';ctx.shadowOffsetY=2;
    ctx.lineWidth=3;ctx.strokeStyle='#0b1a22ee';ctx.strokeText(line,640,668);ctx.fillText(line,640,668);
    ctx.shadowColor='transparent';ctx.globalAlpha=1
   }
   ctx.fillStyle='#06131b';ctx.fillRect(0,0,1280,26);ctx.fillRect(0,694,1280,26);
   if(t>53.5){
    let u=smooth((t-53.6)/1.19);
    const v=ctx.createLinearGradient(0,0,1280,0);
    v.addColorStop(0,'rgba(6,20,27,.985)');v.addColorStop(.41,'rgba(6,20,27,.84)');v.addColorStop(.82,'rgba(8,19,28,.019)');
    ctx.fillStyle=v;ctx.globalAlpha=u;ctx.fillRect(0,0,1280,720);
    ctx.textAlign='center';ctx.translate(327,311+13*(1-u));
    ctx.lineWidth=1.2;ctx.strokeStyle='#ba8e4f91';ctx.beginPath();ctx.arc(88,-13,97,0,2*PI);ctx.stroke();
    ctx.fillStyle='#f9dea9';ctx.shadowColor='#070f1a';ctx.shadowBlur=19;ctx.font='212px InkLogo';ctx.fillText('烬月',0,62);
    ctx.shadowBlur=0;ctx.fillStyle='#b23a26';ctx.translate(179,31);ctx.rotate(.085);ctx.fillRect(0,0,50,51);ctx.strokeStyle='#efaf71';ctx.strokeRect(3,3,44,45);
    ctx.fillStyle='#ffecbd';ctx.font='20px InkBrush';ctx.fillText('万家',25,24);ctx.fillText('灯火',25,43);
    ctx.rotate(-.085);ctx.translate(-179,-31);ctx.font='24px InkSong';ctx.fillStyle='#f1d193';ctx.fillText('墨 海 绘 卷',0,139);
    ctx.fillRect(-151,129,64,1);ctx.fillRect(87,129,64,1);
    ctx.font='13px Georgia';ctx.fillStyle='#dbc09a';ctx.fillText('A S H E N    M O O N       /       T H E    I N K    S E A',0,184)
   }
   ctx.restore();
   let a=1-min(fade(0,59.89,.83),clamp(abs(t-53.46)/.55));
   if(a>0){ctx.globalAlpha=a;ctx.fillStyle='#06131b';ctx.fillRect(0,0,board.width,board.height);ctx.globalAlpha=1}
  }
  window.captureFrame=(frame,renderFrame)=>{
   cur=frame;const t=frame/fps;
   const s=shots.findLastIndex(row=>row[0]<=t),[start,name,i]=shots[s],length=(shots[s+1]?.[0]||60)-start;
   const n=frame-start*fps;
   if(n===0)entry(name,i);
   if(filmActive()){
    reel.len=length+1.1;reel.t=.49+n/fps;filmTick(1/fps);shadeOut=1
   }else if(name==='outro'){
    elapsed+=1/fps;
    const v=smooth(n/(fps*length)),whale=[19+12*cos(elapsed*.142+.763),20.4+.891*sin(elapsed*1.235),86+4*sin(elapsed*.17)];
    camera=focusPoint(between([-3.13,11.5,119],[2.19,14,115],v),plus(whale,[-12.24,1.47,0]),.418)
   }else{
    if(name==='duel')control(i,n);
    if(name==='street'&&n===54)keys={};
    for(let j=0;j<5;j++)tick(1/120)
   }
   if(!(n%12))filmLog.push([t,name,i,P.act,P.type,B.act,B.type,stats.parries,Math.round(P.hp),Math.round(B.hp),P.q]);
   if(!renderFrame)return null;
   const base=camera;camera={...base};
   cameraEffects();render();
   if(gl.getError()||gl.isContextLost())throw Error('GPU error in '+frame);
   ctx.drawImage(canvas,0,0,board.width,board.height);caption(t);camera=base;
   return board.toDataURL('image/jpeg',.972).split(',')[1]
  }
 },fps);
 for(let f=0;f<frames;f++){
  const name=path.join(directory,String(f).padStart(5,'0')+'.jpg');
  const render=f%every===0&&(reset||!fs.existsSync(name));
  const data=await page.evaluate(([f,r])=>window.captureFrame(f,r),[f,render]);
  if(data)fs.writeFileSync(name,Buffer.from(data,'base64'));
  if(f%48===0)console.log(f,Math.round(f*100/frames)+'%',new Date().toISOString())
 }
 const meta=await page.evaluate(()=>({log:filmLog,fx:filmSounds,lines:scriptMix}));
 fs.writeFileSync(path.join(directory,'sound.json'),JSON.stringify(meta,null,1));
 console.log(meta.log.filter(q=>q[1]==='duel').map(q=>q.join(' ')).join('\n'))
}
