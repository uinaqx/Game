module.exports=async(p,shot)=>{
 console.log(await p.evaluate(()=>{
  const ok=(v,s)=>{if(!v)throw Error(s)};
  const reset=(style=1)=>{
   startHunt(4);opening=0;guideT=0;B.wait=60;B.pos=[0,0,-.93];P.pos=[0,0,1.285];P.stance=style;P.fire=100;P.st=100;cameraStep(0,true)
  };
  const move=(n)=>{for(let i=0;i<n;i++)tick(.008)};
  let arc=[];
  for(let type of Object.keys(strokeNames)){
   reset();startArt(type);move(194);ok(P.act==='idle'&&B.hp<B.maxhp&&P.heart.every(Number.isFinite),type);arc.push([type,B.maxhp-B.hp])
  }
  reset();push('tide');move(98);ok(B.ink===3,'triple');let b=B.hp;
  push('heavy');move(149);ok(B.ink===0&&b-B.hp>94,'detonate');reset();keys.KeyJ=true;mouseCut=true;push('light');
  move(390);ok(stats.hits>=5&&B.ink===0,'auto combo '+stats.hits);
  reset();push('dawn');move(22);push('guard');ok(P.act==='guard'&&P.inv===0&&!P.damage,'guard interrupt');
  reset();push('blink');move(4);push('roll');ok(P.act==='roll','roll interrupt');
  openKing();quest.papers=[0,1,2,3,4,5];quest.cleared=[4,8,20,27];P.pos=camp(0);interact();
  page('engrave');equipJade(0);equipJade(1);equipJade(2);ok(!jade(0)&&jade(1)&&jade(2),'two seals');wearRobe(2);render();
  return arc
 }));
 await shot('engrave');
 await p.evaluate(()=>{
  startHunt(5);B.wait=66;P.pos=[0,0,1.39];B.pos=[0,0,-1.47];guideT=opening=0;P.stance=1;P.fire=100;cameraStep(0,true);push('dawn');
  for(let i=0;i<83;i++)tick(.008);render();updateHud()
 });await shot('inkfinish')
}
