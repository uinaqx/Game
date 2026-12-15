// Subtitles use the same speech clock as the scene. Muting speech, or losing
// a recording, still gives the player a readable line even in the off mode.
const captionTypes=translations?.lines?['on','dual','en','off']:['on','off'];
const captionName={on:'中文',dual:'中英',en:'English',off:'关闭'};
function captionChoice(){
 const requested=readValue('ashmoon.subtitle');
 return captionTypes.includes(requested)?requested:'on'
}
function captionText(text,english,extra=false){
 const line=document.createElement('span');
 line.className=extra?'translation':'spoken';
 line.lang=english?'en':'zh-CN';
 // Hold short clauses together at the longer line breaks. Keep the actual
 // script intact for the transcript, punctuation and accessibility tools.
 const parts=text.split(english?/(?<=[.!?,] )/u:/(?<=[。！？，])/u);
 if(parts.length===1||text.length<(english?60:25))line.textContent=text;
 else for(const part of parts){
  if(part.length>(english?44:18))line.append(part);
  else{
   const phrase=document.createElement('span');
   phrase.className='phrase';phrase.textContent=part.trimEnd();line.append(phrase);
   if(part.endsWith(' '))line.append(' ')
  }
 }
 return line
}
function setSongCaption(data){
 if(!data)return;
 const [tag,,original,text]=data,choice=captionChoice();
 const en=translations?.lines?.[tag],english=!!en&&choice==='en',dual=!!en&&choice==='dual';
 const foreign=translations?.cast?.[original]||original;
 function show(where,speaker){
  where.replaceChildren();
  where.classList.toggle('english',english);where.classList.toggle('bilingual',dual);
  speaker.textContent=english?foreign:original;speaker.lang=english?'en':'zh-CN';
  if(speaker===stageName){
   speaker.classList.toggle('otherScript',english);
   if(dual&&foreign!==original){
    const name=document.createElement('small');name.lang='en';name.textContent=foreign;speaker.append(name)
   }
  }else where.append(speaker);
  where.append(captionText(english?en:text,english));
  if(dual)where.append(captionText(en,true,true))
 }
 const stageName=$('filmVoice');
 show($('speech'),document.createElement('b'));
 if(filmActive()){
  show($('filmLine'),stageName);
  updateReelLabels(choice)
 }
}
function nextCaption(dir=1){
 if(!Number.isInteger(dir))dir=1;
 const next=captionTypes[(captionTypes.indexOf(captionChoice())+captionTypes.length+dir)%captionTypes.length];
 writeValue('ashmoon.subtitle',next);
 if(filmActive()){
  setSongCaption(dialogues.get(reel?.tag||speechTag));showSpeech();revealReelControls()
 }else $('speech').hidden=true
}

// Only the temporary controls fade. The captions and title never change
// height or jump when a pointer is moved, or when the player pauses.
let reelIdleTimer=0;
function revealReelControls(){
 if(!reel)return;
 const film=$('film');
 if(film.dataset.pad!==(isPad?'1':'0'))updateReelLabels();
 clearTimeout(reelIdleTimer);
 film.classList.remove('quiet');
 if(reel.paused||film.classList.contains('keyFocus'))return;
 reelIdleTimer=setTimeout(()=>{
  if($('filmControls').contains(document.activeElement))document.activeElement.blur();
  film.classList.add('quiet')
 },2350)
}
function releaseReelControls(){
 clearTimeout(reelIdleTimer);
 if($('filmControls').contains(document.activeElement))document.activeElement.blur();
 $('film').classList.remove('quiet','still','keyFocus')
}
function previousCaption(){
 if(!reel)return;
 revealReelControls();
 if(reel.index>0){reel.index-=2;cutNext()}
}
function updateReelLabels(choice=captionChoice()){
 const film=$('film'),row=$('filmControls');
 if(!$('filmNext')){
  const skip=row.lastElementChild,next=skip.previousElementSibling;
  next.id='filmNext';skip.id='filmSkip';
  const prev=document.createElement('button');
  prev.id='filmPrevious';prev.onclick=previousCaption;next.before(prev);
  row.setAttribute('role','group');row.setAttribute('aria-label','影片操作')
 }
 const label=(id,shortcut,caption)=>{
  const button=$(id);
  if(button.textContent!==shortcut+caption){
   const badge=document.createElement('kbd');badge.textContent=shortcut;
   button.replaceChildren(badge,caption)
  }
 };
 film.dataset.pad=isPad?'1':'0';
 const esc=isPad?'B':'Esc';
 label('filmBack',esc,'返回映卷');
 label('filmLanguage',isPad?'Y':'L','字幕 · '+captionName[choice]);
 label('filmPause',isPad?'菜单键':'P',reel?.paused?'继续':'暂停');
 label('filmPrevious','←','上句');
 label('filmNext',isPad?'A':'Space','下句');
 label('filmSkip',esc,'跳过');
 $('filmSkip').hidden=!!reel?.replay;
 $('filmPrevious').setAttribute('aria-disabled',String(!reel?.index));
 $('filmPause').setAttribute('aria-pressed',String(!!reel?.paused))
}
function titleReel(title){
 const plate=$('letterbox');
 plate.replaceChildren();plate.style.opacity='1';
 if(!title)return;
 const words=title.replaceAll('　','').split('·');
 if(words.length>1){
  const chapter=document.createElement('small');chapter.textContent=words.shift();plate.append(chapter)
 }
 const name=document.createElement('span');name.textContent=words[0];plate.append(name)
}
function reelPointer(){
 const film=$('film');
 if(film.classList.contains('keyFocus')){
  film.classList.remove('keyFocus');
  if(film.contains(document.activeElement))document.activeElement.blur()
 }
 revealReelControls()
}
$('film').addEventListener('pointermove',reelPointer);
$('film').addEventListener('pointerdown',reelPointer);
addEventListener('keydown',event=>{
 if(event.code!=='Tab'||!reel||event.ctrlKey||event.metaKey||event.altKey)return;
 event.preventDefault();
 const buttons=[...$('filmControls').querySelectorAll('button:not([hidden]):not([aria-disabled="true"])')];
 const i=buttons.indexOf(document.activeElement),n=buttons.length;
 const next=i<0?(event.shiftKey?n-1:0):(i+(event.shiftKey?-1:1)+n)%n;
 $('film').classList.add('keyFocus');buttons[next].focus({preventScroll:true});
 revealReelControls()
});

// Short field lines share the lower edge with interaction prompts and
// notifications. Track their real wrapped height at the chosen font size.
const speechBounds=new ResizeObserver(entries=>{
 for(const entry of entries){
  const name=entry.target.id==='speech'?'--spoken-height':'--action-height';
  $('hud').style.setProperty(name,entry.borderBoxSize[0].blockSize+'px')
 }
});
speechBounds.observe($('speech'));speechBounds.observe($('interact'));
