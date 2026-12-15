// Run via tests/run.cjs. Use the live dialogue index, scene player and input
// handlers. Layout checks use the installed game fonts, including English.
const assert=require('node:assert/strict');
module.exports=async(p,shot)=>{
 const before=await p.evaluate(()=>({
  caption:readValue('ashmoon.subtitle'),scale:subtitleSize,volume,width:innerWidth,height:innerHeight
 }));
 const wait=fn=>p.waitForFunction(fn,null,{timeout:10000,polling:70});
 const key=k=>p.keyboard.press(k);
 try{
  await p.setViewportSize({width:960,height:540});
  const catalogue=await p.evaluate(async()=>{
   const check=(v,msg)=>{if(!v)throw Error(msg)};
   toMenu();openKing();writeValue('ashmoon.subtitle','on');
   await document.fonts.ready;
   check(dialogues.size===218&&Object.keys(reels).length===24,'voice catalogue');
   check(Object.keys(translations.lines).length===dialogues.size,'unmatched translations');
   const seen=new Set();
   function inspect(scene){
    const tags=reel.lines;
    for(let i=0;i<tags.length;i++){
     const d=dialogues.get(tags[i]);seen.add(tags[i]);
     check(reel.tag===tags[i]&&reel.index===i,'cue sequence '+scene);
     check(!$('filmCaptions').hidden&&$('filmLine').textContent===d[3]&&$('filmVoice').textContent===d[2],'scene text '+tags[i]);
     check(reel.len===max(2.22,d[4]-.22),'changed time '+tags[i]);
     check($('filmBack').hidden===!reel.replay,'replay action');
     check($('filmSkip').hidden===reel.replay,'skip action');
     cutNext()
    }
    check(!reel&&mode==='play','did not return after '+scene)
   }
   for(const id of Object.keys(reels)){
    const q=JSON.stringify(quest);startReel(id,null,null,true);inspect(id);
    check(JSON.stringify(quest)===q,'save changed by replay '+id)
   }
   const scripted=seen.size;
   const talks=[
    ...Object.entries(diveTalk).map(([id,tags])=>[Number(id),tags]),
    ...letters.map(a=>[a.isle,[...a.ask,...a.reply,...a.last],a.title]),
    [1,['fork','crow6']],[5,['tower','north2']],[25,['rest2','rest1']],[31,['street1','street2','street3','bell4','street4']]
   ];
   const home=zone;
   for(const [id,tags,title] of talks){zone=id;neighborTalk(tags,null,title);inspect(id)}
   // Some cues are also used in combat and exploration. Exercise the
   // narrower field caption, including every line outside a staged scene.
   zone=home;
   const field=[...dialogues.keys()].filter(tag=>!seen.has(tag)||['wake','west','east','king','fork','tower','bell4'].includes(tag));
   const peace=document.body.classList.contains('peace');
   document.body.classList.remove('peace');speak('gate');
   for(const size of [1,2])for(const lang of ['on','en','dual']){
    subtitleSize=size;updatePreferences();writeValue('ashmoon.subtitle',lang);
    for(const tag of field){
     const d=dialogues.get(tag),box=$('speech');
     setSongCaption(d);
     check(!box.hidden&&box.scrollWidth<=box.clientWidth+1,'field overflow '+lang+' '+tag);
     check(box.querySelector('.spoken').textContent===(lang==='en'?translations.lines[tag]:d[3]),'field '+tag);
     check(box.querySelector('b').textContent===(lang==='en'?translations.cast[d[2]]:d[2]),'field speaker '+tag)
    }
   }
   document.body.classList.toggle('peace',peace);
   toMenu();openGallery();projectReel('arrival');
   return {reels:Object.keys(reels).length,scripted,residents:talks.length,distinct:seen.size,field:field.length}
  });
  console.log('Subtitles',catalogue);
  for(const [width,height] of [[800,450],[1024,440],[1024,768],[1280,720]]){
   await p.setViewportSize({width,height});
   const metrics=await p.evaluate(async()=>{
    await document.fonts.ready;
    const rect=id=>$(id).getBoundingClientRect(),issues=[];
    const check=(v,msg)=>{if(!v&&issues.length<12)issues.push(msg)};
    let maxTitle=0,minCaption=innerHeight,maxPrimary=0,maxExtra=0,n=0;
    for(const data of Object.values(reels)){
     titleReel(data[1]);
     const r=rect('letterbox');
     check(r.top>=rect('filmTop').bottom&&r.left>=0&&r.right<=innerWidth,'title '+data[1]);
     maxTitle=max(maxTitle,r.bottom)
    }
    titleReel('');
    const line=$('filmLine'),name=$('filmVoice');
    const rows=el=>Math.round(el.getBoundingClientRect().height/parseFloat(getComputedStyle(el).lineHeight));
    for(const size of [1,2]){
     subtitleSize=size;updatePreferences();
     for(const lang of ['on','en','dual']){
      writeValue('ashmoon.subtitle',lang);
      for(const d of dialogues.values()){
       const [tag,,speaker,zh]=d,en=translations.lines[tag],actor=translations.cast[speaker];
       const msg=tag+' '+lang+' '+size;
       check(en&&actor,'missing translation '+msg);
       setSongCaption(d);n++;
       const text=line.querySelector('.spoken'),translation=line.querySelector('.translation');
       check(text.textContent===(lang==='en'?en:zh),'line '+msg);
       check(name.firstChild.data===(lang==='en'?actor:speaker),'actor '+msg);
       check(lang==='dual'?translation?.textContent===en:!translation,'translation '+msg);
       check(!translation||name.lastChild.textContent===actor,'dual actor '+msg);
       const box=rect('filmCaptions');
       minCaption=min(minCaption,box.top);
       check(box.left>=0&&box.right<=innerWidth&&box.bottom<rect('filmControls').top,'edges '+msg);
       check(line.scrollWidth<=line.clientWidth+1&&name.scrollWidth<=name.clientWidth+1,'horizontal overflow '+msg);
       const primary=rows(text),extra=translation?rows(translation):0;
       maxPrimary=max(primary,maxPrimary);maxExtra=max(extra,maxExtra);
       check(primary<=2&&extra<=2,'line count '+primary+'+'+extra+' '+msg)
      }
      const row=$('filmControls'),buttons=[...row.querySelectorAll('button:not([hidden])')];
      check(row.scrollWidth<=row.clientWidth+1,'actions '+lang);
      let end=0;
      for(const b of buttons){
       const r=b.getBoundingClientRect();
       check(r.left>=end&&r.right<=innerWidth&&r.top>rect('filmCaptions').bottom&&r.bottom<=innerHeight,'control '+b.id);
       end=r.right
      }
     }
    }
    check(maxTitle<minCaption,'title crossed subtitle area');
    return {n,maxPrimary,maxExtra,clearance:Math.floor(minCaption-maxTitle),issues}
   });
   console.log(width,height,metrics);
   assert.deepEqual(metrics.issues,[])
  }
  await p.setViewportSize({width:960,height:540});
  await p.evaluate(()=>{
   endReel();closeBook();writeValue('ashmoon.subtitle','on');subtitleSize=1;updatePreferences();
   nextCaption(-1);if(captionChoice()!=='off')throw Error('reverse language');
   nextCaption(new Event('click'));if(captionChoice()!=='on')throw Error('click language');
   openGallery()
  });
  // Press actual bindings, including after the controls have faded away.
  await key('Enter');
  await wait(()=>reel?.tag==='pro1'&&!$('film').classList.contains('quiet'));
  await wait(()=>$('film').classList.contains('quiet')&&Number(getComputedStyle($('filmControls')).opacity)<.02);
  await p.evaluate(()=>{
   reel.t=reel.len;filmTick(.016);
   if(reel.tag!=='pro2'||!$('film').classList.contains('quiet')||$('filmCaptions').hidden)throw Error('cut reset controls')
  });
  await p.mouse.move(273,219);
  await wait(()=>!$('film').classList.contains('quiet'));
  await key('p');await key('l');
  await wait(()=>reel.paused&&captionChoice()==='dual'&&$('filmLine').querySelector('.translation'));
  await p.waitForTimeout(2620);
  assert(await p.evaluate(()=>reel.paused&&reel.index===1&&!$('film').classList.contains('quiet')));
  await key('l');
  assert(await p.evaluate(()=>$('filmLine').textContent===translations.lines.pro2&&reel.paused));
  await key('l');
  assert(await p.evaluate(()=>captionChoice()==='off'&&$('filmCaptions').hidden));
  await p.evaluate(()=>volumeTo(0));
  assert(await p.evaluate(()=>!$('filmCaptions').hidden&&$('filmLine').textContent===dialogues.get('pro2')[3]));
  await p.evaluate(()=>volumeTo(.6));await key('l');await key('p');
  await key('ArrowLeft');
  assert(await p.evaluate(()=>reel.index===0&&!reel.paused));
  await key('Space');await key('ArrowRight');
  assert.equal(await p.evaluate(()=>reel.index),2);
  await p.locator('#filmPrevious').click();
  assert.equal(await p.evaluate(()=>reel.index),1);
  await p.mouse.move(125,125);
  await wait(()=>$('film').classList.contains('quiet'));
  await key('Tab');
  assert(await p.evaluate(()=>$('filmControls').contains(document.activeElement)&&!$('film').classList.contains('quiet')));
  for(let i=0;i<5&&!await p.evaluate(()=>document.activeElement.id==='filmLanguage');i++)await key('Tab');
  assert.equal(await p.evaluate(()=>document.activeElement.id),'filmLanguage');
  await key('Enter');
  assert(await p.evaluate(()=>captionChoice()==='dual'&&reel.index===1));
  await key('Tab');await key('Space');
  assert(await p.evaluate(()=>reel.paused&&reel.index===1));
  await key('Shift+Tab');
  assert.equal(await p.evaluate(()=>document.activeElement.id),'filmLanguage');
  await key('Escape');
  assert(await p.evaluate(()=>mode==='library'&&opts[selected].dataset.reel==='arrival'));
  await p.evaluate(()=>{
   const prior=Object.getOwnPropertyDescriptor(navigator,'getGamepads');
   const pad={connected:true,axes:[0,0,0,0],buttons:Array.from({length:18},()=>({value:0,pressed:false}))};
   const press=i=>{pad.buttons[i].pressed=true;gamepad();pad.buttons[i].pressed=false;gamepad()};
   const check=(v,msg)=>{if(!v)throw Error('pad '+msg)};
   Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
   try{
    press(0);check(reel.index===0,'start');
    press(0);check(reel.index===1,'advance');
    press(14);check(reel.index===0,'rewind');
    press(3);check(captionChoice()==='en'&&$('filmLanguage').textContent.includes('Y'),'language');
    press(9);check(reel.paused,'pause');
    press(1);check(!reel&&mode==='library','exit')
   }finally{
    if(prior)Object.defineProperty(navigator,'getGamepads',prior);else delete navigator.getGamepads;
    usePad(false)
   }
   closeBook();openKing();subtitleSize=2;updatePreferences();
   writeValue('ashmoon.subtitle','dual');speak('gate');
   $('interact').hidden=false;$('interact').textContent='拜访渡鸦';
   $('toast').textContent='取得钥匙'
  });
  await wait(()=>$('toast').getBoundingClientRect().bottom<$('interact').getBoundingClientRect().top&&$('interact').getBoundingClientRect().bottom<$('speech').getBoundingClientRect().top);
  if(process.env.SUBTITLE_SHOTS==='1'){
   for(const [id,k,lang] of [['chorus',0,'dual'],['rollcall',2,'dual'],['affidavit',4,'en']]){
    await p.evaluate(([id,k,lang])=>{
     if(reel)endReel();
     writeValue('ashmoon.subtitle',lang);startReel(id,null,null,true);
     for(let i=0;i<k;i++)cutNext();
     reel.t=.98;filmTick(.016);pauseReel();render()
    },[id,k,lang]);
    await shot('caption-'+id)
   }
  }
 }finally{
  await p.evaluate(old=>{
   if(reel)endReel();stopVoice();toMenu();writeValue('ashmoon.subtitle',old.caption);
   subtitleSize=old.scale;volumeTo(old.volume);updatePreferences()
  },before);
  await p.setViewportSize({width:before.width,height:before.height})
 }
}
