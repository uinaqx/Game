module.exports=async(p,shot)=>{
 await p.evaluate(()=>{toMenu();render()});await shot('sunset');
 for(let i of [0,16,25,27,31,5]){
  await p.evaluate(i=>{
   openKing();quest.seen.push(i);quest.look=i===16?2:i===27?3:i===5?1:0;quest.cleared=[4,8,27];
   arrive(i);P.pos=plus(centre(i),[0,0,7.7]);freeYaw=i===31?3:0;guideT=enterTime=0;look=-.087;cameraStep(0,true);
   for(let j=0;j<8;j++)tick(.008);render();updateHud()
  },i);
  await shot('weather'+i)
 }
 console.log(await p.evaluate(()=>{
  const before=camera;
  openPhoto();photoKey('Digit1');photoKey('Digit2');photoKey('Digit4');tickLens(.016);
  return [mode,lens.style,lens.sky,camera.fov]
 }));await shot('photopanel');
 await p.evaluate(()=>{photoKey('KeyH');tickLens(.016)});await shot('photoRaw');
 await p.evaluate(()=>{exitPhoto();startReel('home');reel.t=1.8;filmTick(.016);render()});await shot('arkSky')
}
