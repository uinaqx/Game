module.exports=async(p,shot)=>{
 const errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.getByText('游戏设置',{exact:true}).click();await p.locator('#scoreVol').click();await p.locator('#voiceVol').click();
 let m=await p.evaluate(()=>[scoreVol,voiceVol]);
 if(m.join()!=='0,0')throw Error('audio settings');await p.keyboard.press('Escape');await p.keyboard.press('Enter');await p.evaluate(()=>decoded);await p.keyboard.press('Escape');
 await p.keyboard.press('Tab');await p.locator('#chartFly[title="俯瞰王国"]').click();
 if(await p.evaluate(()=>mode)!=='panorama')throw Error('panorama');await p.keyboard.press('Space');await p.keyboard.press('Escape');await p.keyboard.press('Tab');
 if(await p.evaluate(()=>mode)!=='play')throw Error('atlas');
 await p.keyboard.down('w');await p.evaluate(()=>{for(let j=0;j<45;j++)tick(.008)});await p.keyboard.up('w');await p.keyboard.press('r');
 console.log('first rest',await p.evaluate(()=>[mode,zone,P.pos]));await p.keyboard.press('Escape');
 await p.reload();await p.waitForFunction(()=>window.ready);await p.getByText('继续旅程',{exact:true}).click();
 console.log(await p.evaluate(async()=>{await decoded;return [mode,scoreVol,voiceVol,Object.keys(samples).length,zone,gl.getError()]}));
 if(errors.length)throw Error(errors.join())
}
