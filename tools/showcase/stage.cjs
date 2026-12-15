// Render the real character, cape, buildings, sky beast and weather with the shipping shader.
// Framing guides for the title treatment and a selection of in-game scenes.
module.exports=async p=>p.evaluate(async()=>{
 await document.fonts.ready;
 window.studio=function(section,args){
  if(reel)endReel();if(courier)FlightPost.leave();
  toMenu();openKing();guideT=enterTime=0;stopVoice();
  quest.patrols=[0,1,2,3,4];quest.seen=lands.map((l,i)=>i);quest.cleared=[4,8,13,20,27,30];
  if(section==='title'){
   let [isle,angle,hero,from,to,fov,roll,clock,poseId]=args;
   arrive(isle);let loc=centre(isle);
   guideT=enterTime=0;elapsed=clock;P.pos=plus(loc,hero);P.yaw=angle;P.gaitYaw=angle;
   if(poseId===1)act(P,'guard',.61);
   P.t=poseId===1?.31:1.33;
   freeYaw=0;look=-.13;
   camera=focusPoint(plus(loc,from),plus(loc,to),fov,roll);
   for(let i=0;i<87;i++){elapsed+=1/120;pose(P,false);Mantle.update(P,1/120)}
   weatherVector(true);guideT=enterTime=0;render()
  }
  if(section==='location'){
   let [isle,eye,point,fov,time=1.96,hide=true,roll=0]=args;
   arrive(isle);
   P.pos=plus(centre(isle),[0,0,-.61]);P.fade=+hide;B.fade=1;P.yaw=.179;
   elapsed=time;guideT=enterTime=0;
   camera=focusPoint(plus(centre(isle),eye),plus(centre(isle),point),fov,roll);
   pose(P,false);Mantle.update(P,1/60);weatherVector(true);render()
  }
  if(section==='movie'){
   const [id,index,time]=args;
   startReel(id,null,null,true);
   for(let k=0;k<index;k++)cutNext();
   elapsed=.58;reel.t=time;
   for(let j=0;j<33;j++)filmTick(1/120);
   render()
  }
  if(section==='duel'){
   const [place,distance,angle,name,delay,ability,at,style]=args;
   if(place<0){startHunt(-place-1);P.pos=[.2,0,distance-2.51];B.pos=[0,0,-2.51];B.yaw=face(B,P)}
   else{
    guideT=enterTime=0;quest.cleared=[];zone=place;spawn(lands[place][7]);season=[+(stage===0),+(stage===1)];mode='play';
    P.pos=localPt(centre(place),angle,0,0,-distance);prepareFoe();duel=true;lockTime=1;
    for(const enemy of roster){enemy.yaw=face(enemy,P);enemy.wait=20;pose(enemy,false)}
   }
   P.yaw=theta=face(P,B);P.fire=P.st=100;P.q=100;P.stance=style||0;opening=guideT=enterTime=0;B.wait=20;
   pose(P,false);pose(B,false);cameraStep(0,true);weatherVector(true);uiMode();
   if(name)attackEnemy(name);
   for(let i=0;i<delay;i++)tick(1/120);
   if(ability)push(ability);
   for(let i=0;i<at;i++)tick(1/120);
   cameraEffects();render();updateHud()
  }
  if(gl.getError()||gl.isContextLost())throw Error('scene '+section);
  return [B.skin,mode,zone]
 };
});
