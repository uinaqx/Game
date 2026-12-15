module.exports=async(p,shot)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(100);
 await p.evaluate(()=>{toMenu();menuTime=.5;elapsed=.5;cameraStep(.1,true);render()});
 await shot('cover');
 await p.evaluate(()=>{openKing();for(let i=0;i<120;i++)tick(1/120);render()});await shot('screen');
 await p.evaluate(()=>{guideT=0;enterTime=0;for(let i=0;i<2;i++)tick(1/120);render()});await shot('screen2');
 await p.evaluate(()=>{quest=null;startHunt(0);P.pos=[0,0,3];B.pos=[0,0,-2];B.wait=50;opening=guideT=0;cameraStep(0,true);for(let i=0;i<40;i++)tick(1/120);render()});await shot('beast0');
 await p.evaluate(()=>{startHunt(1);P.pos=[0,0,3];B.pos=[0,0,-2];B.wait=50;opening=guideT=0;cameraStep(0,true);for(let i=0;i<40;i++)tick(1/120);render()});await shot('beast1');
 console.log(await p.evaluate(()=>[mode,gl.getError()]))
}
