module.exports=async(p,shot)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(118);
 await p.evaluate(()=>{openKing();stopVoice();window.sim=sec=>{for(let i=0;i<Math.round(sec*200);i++)tick(.005);render();updateHud()};
 window.at=(i,d=4,ang=0)=>{zone=i;stage=lands[i][5];duel=false;spawn(stage);mode='play';season=[+(stage===0),+(stage===1)];opening=0;enterTime=0;P.q=26;P.pos=localPt(centre(i),ang,0,0,-d);P.yaw=ang;prepareFoe();duel=true;theta=ang;lockTime=1;guideT=0;for(let a of roster){a.wait=10;a.yaw=face(a,P);pose(a,false)} cameraStep(0,true);pose(P,false);uiMode();sim(.01)};
 enterTime=0;sim(.31)});
 await shot('port');
 for(let [n,f] of Object.entries({walk:"keys.KeyW=true;sim(.57)",hart:"at(4,6)",hart2:"at(4,2.31,.45)",wyrm:"at(8,7.15)",wyrm2:"at(8,2.66,-.38)",flight:"at(8,7.15);attackEnemy('swoop');sim(.48)",side:"at(8,3,.47);camera={p:localPt(P.pos,.47,3.69,1.4,.44),yaw:.47+1.41,pitch:-.046,fov:.43};sim(0)",guard:"push('guard');sim(.11)",sided:"at(4,5,.13);window.sidecam=()=>{camera={p:localPt(P.pos,P.yaw,2.823,1.11,.41),yaw:P.yaw+1.397,pitch:-.05,fov:.413};sim(0)};sidecam()",sprint:"keys.KeyW=true;sim(.354);sidecam()",block:"push('guard');sim(.27);sidecam()",king:"at(13,4,.28)",trial:"startGame();opening=0;cameraStep(0,true);sim(.28)"})){
  await p.evaluate(code=>eval(code),f);await shot(n)
 }
 console.log(await p.evaluate(()=>[gl.getError(),B.skin]))
}
