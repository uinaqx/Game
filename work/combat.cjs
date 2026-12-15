module.exports=async(p,shot)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(180);
 let result=await p.evaluate(()=>{
  let ok=(b,n)=>{if(!b)throw Error(n)},step=(n)=>{for(let i=0;i<n;i++)tick(.005)};
  function fight(){
   spawn(0);opening=0;mode='play';B.wait=88;P.pos=[0,0,1];B.pos=[0,0,-1];B.hp=B.maxhp=5000;P.fire=100;pose(P,false);pose(B,false);cameraStep(0,true)
  }
  startGame();let cancel=0;
  for(let type in arts)for(let n of [.1,.5,.95,1.1,1.23])for(let action of ['roll','guard']){
   fight();if(type==='sweep'||type==='surge')startSpecial(type==='surge');else startArt(type);step(Math.floor(arts[type][0]*n*200));let hp=B.hp;
   P.st=0;push(action);
   ok(P.act===action&&P.t===0&&!queue&&!freeze,'cancel '+type+'->'+action);
   step(243);ok(B.hp===hp,'phantom '+type);cancel++
  }
  fight();keys={KeyJ:true};push('light');let moves=[];
  for(let j=0;j<480;j++){
   tick(.005);
   if(P.act==='strike'&&P.type!==moves.at(-1))moves.push(P.type);
   for(let mat of Object.values(P.mats))ok(mat.every(Number.isFinite),'NaN')
  }
  ok(moves.join()==dance.join(),'hold '+moves);
  fight();startArt('dawn');let before=stats.hits;step(305);
  ok(stats.hits-before===5,'dawn');
  fight();P.pos[2]=10.4;push('tide');step(75);ok(B.hp<5000,'range');
  fight();attackEnemy('cut');B.t=B.wind-.1;push('guard');step(29);
  ok(camRig.active&&camRig.curZoom>.25&&camRig.blurAmp>0,'parry camera');
  fight();keys={KeyG:true};push('guard');step(197);ok(P.act==='guard'&&!guardLive(),'hold guard');
  attackEnemy('cut');B.t=B.wind-.031;step(38);ok(P.hp===92,'block not live '+P.hp);
  fight();let shots=0;
  for(let nm of ['reed','silk','lark','wheel','eclipse','heavy','blink','tide','dawn','riposte']){
   fight();startArt(nm);for(let t=0;t<265;t++){tick(.005);if(t%45===0){render();ok(!gl.getError(),'GL '+nm);shots++}}
  }
  return {cancel,moves,shots}
 });console.log(result)
}
