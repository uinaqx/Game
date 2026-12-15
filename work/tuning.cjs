module.exports=async(p,shot)=>{
 let err=[];p.on('pageerror',e=>err.push(e.message));
 await p.evaluate(()=>window.requestAnimationFrame=()=>1);await p.waitForTimeout(120);
 await p.getByText('雾海猎场',{exact:true}).click();await p.locator('#tides button').first().click();
 await p.evaluate(async()=>{
  await decoded;
  window.ck=(v,n)=>{if(!v)throw Error(n)};
  window.snap=()=>{render();updateHud();ck(!gl.getError(),'WebGL error')};
  window.go=t=>{for(let j=0;j<Math.round(t*120);j++)tick(1/120)};
  window.station=()=>{retryHunt();P.pos=[0,0,2.07];B.pos=[0,0,0];opening=0;B.wait=100;B.hp=B.maxhp=5000;P.fire=100;P.st=100;P.q=100;guideT=0;cameraStep(0,true);pose(B,false);pose(P,false)};
  window.heard=[];let make=ac.createBufferSource.bind(ac);
  ac.createBufferSource=()=>{let src=make(),start=src.start.bind(src);src.start=(...a)=>{for(let [key,sample] of Object.entries(samples))if(src.buffer===sample&&key.startsWith('fx_'))heard.push([key,...a]);start(...a)};return src};
  station();attackEnemy('hooves');go(B.wind-.115);snap()
 });
 await p.keyboard.down('a');await p.keyboard.press('Shift');await p.keyboard.up('a');
 await p.evaluate(()=>{go(.191);ck(P.counter>0&&P.act==='roll'&&P.q===100,'perfect dodge');P.st=0;P.stDelay=2});
 await p.mouse.click(553,363);
 await p.evaluate(()=>{go(.367);ck(P.act==='strike'&&P.type==='counter','queued counter');go(.183);ck(B.hp===4939&&P.st===0,'zero stamina counter');snap()});
 await shot('evade');
 console.log(await p.evaluate(()=>{
  station();attackEnemy('crown');go(B.wind-.136);push('guard');go(.32);
  station();push('light');go(.275);station();push('heavy');go(.72);station();push('tide');go(.531);
  station();changeStance();go(.24);
  station();P.q=Q_SEGMENT;P.st=0;push('ultimate');go(.331);station();P.q=2*Q_SEGMENT;push('ultimate');go(1.83);
  station();push('ultimate');go(.58);push('guard');go(2.59);ck(!rain&&P.q===0&&B.hp===5000&&!Array.from(activeFx).some(x=>x.group==='rain'),'interrupt cancels audio');
  station();push('ultimate');go(2.59);ck(B.hp===4604,'finisher');sfx('nav');snap();
  let hits=Array.from(new Set(heard.map(x=>x[0])));ck(hits.length===9,'samples '+hits);
  let shakeTime=heard.find(x=>x[0]==='fx_end'&&x[2]>3);ck(!!shakeTime,'second cue');
  station();let results=[];
  for(let v=0;v<3;v++){mistLevel=v;snap();results.push([mistLevel,gl.getError()])}
  return {hits,results}
 }));
 if(err.length)throw Error(err.join(' / '))
}
