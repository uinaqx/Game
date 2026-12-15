module.exports=async(p,shot)=>{
 await p.getByText('游戏设置',{exact:true}).click();
 await shot('firstSettings');
 await p.locator('#packFX').click();
 await p.locator('#voiceVol').click();
 await p.locator('#dynamic').click();
 await p.getByText('操作与辅助',{exact:true}).click();await p.locator('#shakeOption').click();await p.locator('#subtitleSize').click();await shot('extraSettings');
 await p.locator('#showKeys').click();await p.locator('[data-key=KeyK]').click();await p.keyboard.press('i');await shot('keyboard');
 await p.locator('[data-key=Space]').click();await p.keyboard.press('1');
 console.log(await p.evaluate(()=>{
  const ok=(x,s)=>{if(!x)throw Error(s)};
  ok(!legacySFX&&voiceVol===0&&!autoScale&&shakes===0&&subtitleSize===2,'settings');
  ok(bound('Space')==='1'&&bound('KeyJ')==='空格'&&bound('KeyK')==='I','swap');
  startHunt(0);opening=0;B.wait=55;return [mode,opts.length]
 }));
 await p.keyboard.press('i');await p.evaluate(()=>{tick(.01);if(P.type!=='heavy')throw Error('rebind '+P.type)});
 await p.keyboard.press('1');await p.evaluate(()=>{if(P.act!=='guard')throw Error('swap');toMenu()});
 await p.reload({waitUntil:'domcontentloaded'});await p.waitForFunction(()=>window.ready);
 console.log(await p.evaluate(()=>{
  if(legacySFX||voiceVol!==0||gameCode('KeyI')!=='KeyK'||shakes>0||subtitleSize!==2)throw Error('did not persist');
  resetKeys();openKing();quest.narrative=true;P.pos=watches[0].spot.slice();tour(.01);render();updateHud();if(mode!=='play'||!firstFightLive()||$('firstFight').hidden)throw Error(mode);
  return [bound('Space'),mode]
 }));await shot('tutorial')
}
