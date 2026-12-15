// A second camera for the poster press. Run only in the independent, paused QA page.
// All character joints, cloth, sky and lighting are the shipping game's own passes.
module.exports=async function rig(p){
 await p.evaluate(async()=>{
  await Promise.all([document.fonts.load('192px InkLogo','烬月'),document.fonts.load('56px InkBrush','墨海绘卷')]);
  // Reset only the decorative airborne seeds for reproducibility in this QA tab.
  let seed=0x1cc8824;
  const mote=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
  for(let i=0;i<leaves.length;i++)leaves[i]=[mote()*32-16,mote()*10,mote()*32-16,mote()*TAU];
  window.composeCover=function(spec){
   const {time=12.72,motion='idle',phase=.33,x=.735,y=.405,v=1.264,z=-6.45,
          yaw=.19,pitch=.207,roll=-.054,fov=.312,turnTo=2.392,beam=2,
          island=0,mark=1,look=0,offset=0,focus=0,scale:oversample=1}=spec;
   const windowW=innerWidth,windowH=innerHeight;
   // Preserve the aspect ratio of the requested art, including very tall covers.
   // Lift the regular in-play resolution ceiling for offline supersampling only.
   if(reel)endReel();
   toMenu();
   if(island){
    openKing();stopVoice();quest.cleared=lands.map((_,i)=>i);
    arrive(island);quest.look=look;
   }
   const rigP=P;
   rigP.portrait=true;
   rigP.pos=plus(centre(island),[offset,0,z]);rigP.yaw=rigP.gaitYaw=turnTo;
   elapsed=time;menuTime=mark;guideT=enterTime=opening=0;stopVoice();B.fade=1;
   P.carry=focus;
   if(motion==='guard'){act(P,'guard',.61);P.guardTime=.46;P.t=.195}
   else if(motion==='roam')P.carry=1;
   else if(motion!=='idle'){
    const [wind,dur]=arts[motion];act(P,'strike',dur);
    Object.assign(P,{type:motion,wind,dur,t:phase,from:neutral,flight:0,arcTime:-wind})
   }
   beamLevel=beam;lightweight=false;
   resolutionFactor=oversample/(Math.min(1.75,devicePixelRatio,1920/windowW)*[.67,1,1.35][quality]);
   resize();
   const distance=v/(2*fov);
   const f=[-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)],r=[cos(yaw),0,-sin(yaw)],up=cross(r,f);
   const right=plus(mul(r,cos(roll)),mul(up,sin(roll)));
   const upright=sub(mul(up,cos(roll)),mul(r,sin(roll)));
   const frameOffset=plus(mul(f,distance),plus(mul(right,(x-.5)*v*aspect),mul(upright,(.5-y)*v)));
   for(let i=0;i<64;i++){
    elapsed=time-(63-i)/120;
    if(P.act==='strike')P.t=max(.001,phase-(63-i)/120);
    pose(rigP,false);Mantle.update(rigP,1/120)
   }
   const eye=xf(rigP.mats.head,0,.127,-.09);
   camera={p:sub(eye,frameOffset),yaw,pitch,roll,fov};
   weatherVector(true);render();
   if(gl.isContextLost()||gl.getError())throw Error('WebGL error');
   const pixels={w:canvas.width,h:canvas.height};
   if(pixels.w!==Math.round(windowW*oversample)||pixels.h!==Math.round(windowH*oversample))throw Error('Resolution mismatch '+JSON.stringify(pixels));
   return pixels
  }
 })
}
