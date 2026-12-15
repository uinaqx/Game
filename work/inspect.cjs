module.exports=async(p,shot)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(100);
 let tag=process.argv[2]==='draft'?'old':'new';
 await p.evaluate(()=>{openKing();look=-.043;elapsed=0;cameraStep(0,true);enterTime=guideT=0;quality=1;resize();uiMode();window.sim=(t=0)=>{for(let j=0;j<Math.round(t*120);j++)tick(1/120)};window.film=()=>{render();document.querySelectorAll('body>*:not(canvas)').forEach(e=>{e.style.visibility='hidden'})};
 window.orbit=(y=0,z=3.7,h=1.15,aim=1,f=.51)=>{camera={p:plus(P.pos,[z*sin(y),h,z*cos(y)]),yaw:y,pitch:atan2(aim-h,z),roll:0,fov:f}};sim(.28)});
 const views={};const take=async(name,js)=>{views[name]=await p.evaluate(j=>{eval(j);film();return [camera,P.pos,gl.getError()]},js);await shot(tag+name)};
 await take('port','');await take('back','orbit(.1,2.72,1.11,1,.387)');await take('front','orbit(2.82,2.32,1.41,1.265,.318)');
 await take('travel','keys.KeyW=true;sim(.51)');await take('gate','sim(1.03);camera.pitch=.11');await take('road','sim(1.476)');
 await take('hall',"quest=null;startGame();spawn(2);P.pos=[0,0,2.33];B.pos=[0,0,-.72];opening=0;B.wait=99;cameraStep(0,true);sim(.3)");
 await take('guard',"attackEnemy('cut');B.t=B.wind-.289;push('guard');sim(.252)");await take('parry','sim(.128)');await take('parry2','sim(.2)');
 require('fs').writeFileSync(require('path').resolve(__dirname,tag+'cameras.json'),JSON.stringify(views));
 console.log(await p.evaluate(()=>[gl.getError(),stats.parries,camera,Object.entries(meshes).filter(([k])=>k.startsWith("hero_")).map(([k,g])=>[k,g.n/3])]))
}
