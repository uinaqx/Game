/* The southern weather stays in world space, including the floor's projected raindrops. */
let weatherEnabled=readValue('ashmoon.weather')!=='0';
let skyGrade=[0,0,0,0],lastWeatherTime=-1;
const rainySet=new Set([9,24,25,26,27,28,29]);
const coldSet=new Set([2,3,4,5,14,17,18,19]);
const nightSet=new Set([16,20,21,22,23,24,26,27,28,29,30,31]);
const rainLocal=()=>weatherEnabled&&!!quest&&rainySet.has(zone);
const isVista=()=>mode==='panorama'||(reel&&['sea','tower','north','city','ark','sky','whale','deepRun','office','school'].includes(reel.shot));
function royalDaybreak(){
 const ending=filmActive()?reel.id:held(13)&&quest.endings?.at(-1);
 return ending==='dawn'||ending==='chorus'
}
function weatherVector(instant=false){
 let i=landscape()?zone:-1;
 if(mode==='panorama')i=[0,4,8,13,16,20,25,31,32,36,43,47][Math.floor(surveyT/8)%panoramas.length];
 if(reel&&['sea','whale','moon','gate'].includes(reel.shot))i=0;
 let sunset=royalDaybreak();
 let night=nightSet.has(i)?1:i===13&&reel?.id==='vigil'?1:0;
 let cold=Number(coldSet.has(i)||i<0&&[0,4].includes(hunt?.i));
 let rain=Number(rainySet.has(i)||i<0&&[3,5].includes(hunt?.i));
 if(i===31&&reel?.id==='home')night=.89;
 if(sunset){night*=.266;rain*=.48}
 if(mode==='photo'&&lens?.sky){
  [rain,cold,night,sunset]=[[0,0,0,0],[0,0,0,1],[0,0,1,0],[1,0,.84,0],[0,1,0,0]][lens.sky-1]
 }
 const target=[weatherEnabled?rain:0,weatherEnabled?cold:0,night,+sunset];
 const dt=elapsed-lastWeatherTime;lastWeatherTime=elapsed;
 let k=instant||dt<=0||dt>.39||filmActive()||(mode!=='play'&&mode!=='courierRace')||roundTime<.12?1:1-exp(-dt*.92);
 skyGrade=target.map((v,j)=>mix(skyGrade[j],v,k));return skyGrade
}
const dropsField=(()=>{
 let seed=62291;
 const rnd=()=>((seed=Math.imul(seed,1664525)+1013904223)>>>0)/4294967296;
 return Array.from({length:682},()=>[rnd(),rnd(),rnd(),rnd()])
})();
function weatherFX(){
 const [rain,cold,night]=skyGrade,t=elapsed;
 if(waterDepth()>.15&&weatherEnabled)bubbleField(t,waterDepth());
 if((rain<.015&&cold<.015&&night<.15)||mode==='panorama')return;
 const length=lightweight?128:quality===0?226:quality===1?438:682;
 const o=camera.p;
 const wrap=(x,y,width)=>x-width*Math.floor((x-y)/width+.5);
 for(let i=0;i<length;i++){
  const [u,v,w,j]=dropsField[i];
  let x=wrap(u*23+t*(rain>cold?1.9:.74),o[0],23);
  let z=wrap(v*21+t*.29,o[2],21);
  let speed=rain>cold?11.08+2.36*j:1.16+j*.481;
  const y=wrap(w*12-t*speed,o[1],12);
  if(y<P.pos[1]||dot(camF,[x-o[0],y-o[1],z-o[2]])<1.67)continue;
  if(rain>.025){
   let p=[x,y,z];quad(p,mul(camRight,.0041+.0026*j),[-.025,.144+.049*j,-.003],[.54,.78,.891],rain*(.17+j*.41))
  }
  if(cold>.025){
   let p=[x+.37*sin(t*1.46+j*30),y,z+.54*cos(t*1.17+i)];
   const w=.012+.014*j;
   quad(p,mul(camRight,w),mul(camUp,w*.76),pale,cold*.911);if(i%6===0)glow(p,.14,ice,.43*cold)
  }
  if(night>.19&&j>.72){
   let p=[x+.22*sin(t*2+j),P.pos[1]+w*3.41+.43*sin(t*1.36+j*18),z];
   const a=night*(.37+.63*sin(1.61*t+i)**2);
   glow(p,.157,sunGold,a*.79);glow(p,.044,pale,a)
  }
 }
}
// A stationary lens can use any weather treatment without changing the game clock.
let lens=null;
const photoEdges=[0,1920,3840];
const photoStyles=['原彩','清墨','丹砂','旧金','青瓷'];
const photoSky=['随景','晴空','破晓','月夜','听雨','初雪'];
let shakes=setting('shake',1),blurPower=setting('blur',1),lookSpeed=setting('lookSpeed',1,.4,2);
let invertY=readValue('ashmoon.flip')==='1',lensAngle=setting('lens',1,.83,1.25);
const effectStrength=()=>subtleInk?.38:1;
function cameraEffects(){
 if(mode!=='play')return;
 if(!rain&&roaming())camera.fov=clamp(camera.fov*lensAngle,.38,1.53);
 if(P.act==='strike'&&P.stance&&P.type==='deluge'){
  const u=clamp(P.t/.616),w=smooth(u)*(1-smooth((P.t-.635)/.432));
  let pos=localPt(P.pos,P.yaw,2.06,2.25+1.34*w,-5.2-w*1.01);
  let toward=localPt(P.pos,P.yaw,0,1.48+1.73*sin(PI*u),1);
  let pose=focusPoint(pos,toward,.68);
  camera.p=between(camera.p,pose.p,w);camera.yaw+=turn(camera.yaw,pose.yaw)*w;
  camera.pitch=mix(camera.pitch,pose.pitch,w);camera.roll=(camera.roll||0)+.038*w
 }
 camera.roll=(camera.roll||0)*shakes;
 contactCamera()
}
function openPhoto(){
 if(!['play','pause'].includes(mode)||closing||rain)return;
 const leader=roaming()?P.heart:between(P.heart,B.heart,.37);
 let z=max(1.37,rangeXZ(camera.p,leader)/max(.1,cos(camera.pitch)));
 const axis=[-sin(camera.yaw)*cos(camera.pitch),sin(camera.pitch),-cos(camera.yaw)*cos(camera.pitch)];
 lens={from:mode,camera,focus:plus(camera.p,mul(axis,z)),dist:z,pitch:camera.pitch,yaw:camera.yaw,fov:camera.fov,roll:0,
  sky:0,style:0,exposure:1,hide:false,people:true,grid:false,saving:false,aperture:0,output:Math.floor(setting('photoEdge',0,0,2))};
 lens.origin={focus:lens.focus.slice(),dist:z,pitch:lens.pitch,yaw:lens.yaw,roll:0,exposure:1,aperture:0,fov:lens.fov};
 keys={};queue=null;stick=[0,0];mode='photo';uiMode();applyPhoto()
}
function exitPhoto(){
 if(!lens||lens.saving)return;
 mode=lens.from;camera=lens.camera;lens=null;keys={};stick=[0,0];$('lens').hidden=true;
 uiMode();weatherVector(true)
}
// The viewfinder is built once per session. Camera motion only changes numbers.
// Presets, adjustments and the full control reference open on demand.
const LensAir=(()=>{
 const presets={
  style:['色彩',photoStyles,'palette','1'],sky:['天气',photoSky,'weather','2'],
  aperture:['景深',['关闭','柔和','浓郁'],'aperture','5'],output:['输出',['原画','长边 1920','长边 3840'],'output','6']
 };
 const dials={
  fov:['视角','angle',18,98,1,'°','− / +'],
  dist:['距离','frame',.72,28,.01,' m','W / S'],
  exposure:['曝光','exposure',.5,1.6,.1,'','[ / ]'],
  roll:['倾斜','roll',-69,69,1,'°','Z / X']
 };
 const icon=travelGlyph;
 const toolKeys=text=>text.replace(/\b[A-Z0-9]\b/g,k=>k===bound('KeyO')?'O':k);
 const button=(name,label,body,action,extra='')=>'<button type="button" id="lens-'+name+'" title="'+toolKeys(label)+'" aria-label="'+toolKeys(label)+'" '+extra+' onclick="'+action+'">'+body+'</button>';
 const pop=(name,label,body,extra='')=>button(name,label,body,"LensAir.toggle('"+name+"')",'aria-expanded="false" data-lens="'+name+'" '+extra);
 const option=name=>{
  const [label,,symbol,k]=presets[name];
  return pop(name,label+' ('+k+')',icon(symbol)+'<b id="photo-'+name+'"></b>')
 };
 const tag=(name,caption,symbol,k)=>button(name,caption+' ('+k+')',icon(symbol)+'<b>'+caption+'</b>',"photoKey('Digit"+k+"')",'aria-pressed="false"');
 const symbolButton=(name,caption,symbol,k)=>button(name,caption,icon(symbol),"photoKey('"+k+"')");
 const meter=name=>{
  const [title,symbol,,,,,keys]=dials[name];
  return pop(name,title+' ('+keys+')',icon(symbol)+'<b id="photo-'+name+'"></b>','class="lensMeter"')
 };
 let active=null,noticeTime=0;
 function build(m){
  active=m;m.panel='';m.tray=false;m.rendered=null;
  const top=$('lensTool'),dock=$('photoActions');
  top.innerHTML='<div class="lensBar" role="group" aria-label="镜头">'+
   button('exit','退出留影 (Esc)',icon('back')+'<b>留影</b>','exitPhoto()')+
   '<div id="lensValues" hidden>'+meter('fov')+meter('dist')+meter('exposure')+meter('roll')+
   symbolButton('reset','重置镜头 (R)','reset','KeyR')+'</div>'+
   pop('help','操作指引 (Tab)',icon('guide')+'<b>指引</b>')+'</div><div id="lensPopup" hidden></div>';
  dock.innerHTML='<div id="lensPresets" hidden></div><output id="lensReadout" hidden></output>'+
   '<div class="lensDock" role="group" aria-label="留影工具">'+
   pop('tray','调镜 (T)',icon('tune')+'<b>调镜</b>')+
   '<div id="lensAdjustments" hidden>'+option('style')+option('sky')+tag('people','人物','people','3')+
   tag('grid','网格','grid','4')+option('aperture')+option('output')+'</div>'+
   button('hide','隐藏界面 (H)',icon('hide')+'<b>隐藏</b>',"photoKey('KeyH')")+
   button('save','保存留影 (Enter)',icon('aperture')+'<b>保存</b>','snapPhoto()')+'</div>';
  for(const root of [top,dock]){
   root.onmousemove=e=>e.stopPropagation();
   root.onwheel=e=>e.stopPropagation()
  }
 }
 const val=(m,name)=>name==='fov'?Math.round(Math.atan(m.fov)*360/PI):
  name==='roll'?Math.round(m.roll*180/PI):Number(m[name].toFixed(2));
 function text(m,name){
  if(name==='style')return photoStyles[m.style];
  if(name==='sky')return photoSky[m.sky];
  if(name==='aperture')return m.aperture?presets.aperture[1][m.aperture]:'景深';
  if(name==='output')return m.output?String(photoEdges[m.output]):'原画';
  const n=val(m,name);
  return (name==='dist'||name==='exposure'?n.toFixed(1):String(n))+dials[name][5]
 }
 const head=label=>'<div class="lensHeading"><b>'+label+'</b>'+button('dismiss','收起',icon('close'),"LensAir.toggle('')")+'</div>';
 function showHelp(){
  const controls=isPad?[
   ['环绕','右摇杆'],['移动','左摇杆'],['升降 / 倾斜','十字键'],['视角','LT / RT'],
   ['色彩 / 天气','收起后 LB / RB'],['人物 / 景深','收起后 X / Y'],['指引中调曝光','LB / RB'],['指引中换输出','X'],
   ['重置 / 网格','左 / 右摇杆按下'],['隐藏 / 指引','视图键 / 菜单键'],['保存 / 返回','A / B']
  ]:[
   ['环绕','拖动 / 方向键'],['推拉','W S / 滚轮'],['横移 / 升降','A D / Q E'],['倾斜 / 视角','Z X / − +'],
   ['曝光','[ / ]'],['色彩 / 天气','1 / 2'],['人物 / 网格','3 / 4'],['景深 / 输出','5 / 6'],
   ['调镜 / 指引','T / Tab'],['重置 / 隐藏界面','R / H'],['保存 / 返回','Enter / Esc']
  ];
  return head('操作指引')+'<dl>'+controls.map(([label,k])=>'<div><dt>'+label+'</dt><dd>'+(isPad?k:toolKeys(k))+'</dd></div>').join('')+'</dl>'
 }
 function refreshPanel(m){
  const n=m.panel,source=dials[n],options=presets[n],sheet=$('lensPopup'),presetsEl=$('lensPresets');
  const marker=n+'-'+isPad+'-'+m.tray;
  if(m.rendered!==marker){
   m.rendered=marker;
   for(const btn of $('lens').querySelectorAll('[data-lens]'))btn.setAttribute('aria-expanded',String(btn.dataset.lens==='tray'?m.tray:btn.dataset.lens===n));
   $('lensValues').hidden=$('lensAdjustments').hidden=!m.tray;
   $('lens-tray').querySelector('b').textContent=m.tray?'收起':'调镜';
   $('lensReadout').hidden=true;
   sheet.hidden=!source&&n!=='help';presetsEl.hidden=!options;
   if(n==='help')sheet.innerHTML=showHelp();
   else if(source){
    sheet.innerHTML=head(source[0])+'<div class="lensRange">'+
     button('minus','减小','−','LensAir.adjust(-1)')+'<input id="lensMeter" type="range" aria-label="'+source[0]+'" min="'+source[2]+'" max="'+source[3]+'" step="'+source[4]+'" oninput="LensAir.setDial(Number(this.value))">'+
     button('plus','增大','+','LensAir.adjust(1)')+'</div>'
   }else sheet.replaceChildren();
   if(options){
    presetsEl.innerHTML='<strong>'+options[0]+'</strong>'+options[1].map((s,i)=>
     '<button type="button" data-preset="'+i+'" onclick="LensAir.choose('+i+')">'+(n==='style'?'<i class="filmTint tint'+i+'"></i>':'')+s+'</button>'
    ).join('')
   }else presetsEl.replaceChildren()
  }
  if(options)for(const b of presetsEl.querySelectorAll('[data-preset]'))b.setAttribute('aria-pressed',String(Number(b.dataset.preset)===m[n]));
  if(source){
   const r=$('lensMeter'),v=val(m,n);
   if(Number(r.value)!==v)r.value=v;
   r.setAttribute('aria-valuetext',text(m,n));
   r.style.setProperty('--read',((v-source[2])*100/(source[3]-source[2]))+'%')
  }
 }
 function toggle(name){
  if(mode!=='photo'||lens.saving)return;
  if(name==='tray'){lens.tray=!lens.tray;lens.panel=''}
  else lens.panel=lens.panel===name?'':name;
  update()
 }
 function choose(i){
  if(mode!=='photo'||lens.saving)return;
  const n=lens.panel;
  if(!presets[n]||presets[n][1][i]===undefined)return;
  lens[n]=i;
  if(n==='output')writeValue('ashmoon.photoEdge',i);
  applyPhoto()
 }
 function setDial(value){
  if(mode!=='photo'||lens.saving||!dials[lens.panel])return;
  const n=lens.panel,d=dials[n];
  const v=clamp(value,d[2],d[3]);
  lens[n]=n==='fov'?Math.tan(v*PI/360):n==='roll'?v*PI/180:v;
  applyPhoto()
 }
 function adjust(sign){
  if(!lens||!dials[lens.panel])return;
  setDial(val(lens,lens.panel)+(lens.panel==='dist'?.25:dials[lens.panel][4])*sign)
 }
 // Keyboard and gamepad shortcuts work with the tools folded. Show only the
 // changed value, and only long enough to read it.
 const shortcut={Digit1:'style',Digit2:'sky',Digit3:'people',Digit4:'grid',Digit5:'aperture',Digit6:'output',BracketLeft:'exposure',BracketRight:'exposure',KeyR:'reset'};
 function cue(code){
  const m=lens,n=shortcut[code]||code;
  if(!m||m.tray||m.hide||m.saving)return;
  let caption='';
  if(dials[n])caption=dials[n][0]+'　'+text(m,n);
  else if(presets[n])caption=presets[n][0]+'　'+presets[n][1][m[n]];
  else if(n==='people'||n==='grid')caption=(n==='people'?'人物':'网格')+(m[n]?'已显示':'已隐藏');
  else if(n==='reset')caption='镜头已重置';
  if(!caption)return;
  const readout=$('lensReadout');
  if(readout.textContent!==caption)readout.textContent=caption;
  readout.hidden=false;clearTimeout(noticeTime);
  noticeTime=setTimeout(()=>readout.hidden=true,1300)
 }
 function update(){
  const m=lens,hide=m.hide||m.saving;
  if(m!==active)build(m);
  $('lensGrid').hidden=!m.grid||hide;$('lensTool').hidden=hide;$('photoActions').hidden=hide;
  if(hide)return;
  for(const name of ['fov','dist','exposure','roll','style','sky','aperture','output']){
   const caption=text(m,name),el=$('photo-'+name);
   if(el.textContent!==caption)el.textContent=caption
  }
  for(const name of ['people','grid']){
   const b=$('lens-'+name);
   if(b.getAttribute('aria-pressed')!==String(m[name])){
    b.setAttribute('aria-pressed',String(m[name]));
    if(name==='people')b.querySelector('path').setAttribute('d',travelMarks[m.people?'people':'alone'])
   }
  }
  refreshPanel(m)
 }
 // A single click restores a hidden viewfinder. Orbiting with a drag does not.
 let tap=null;
 canvas.addEventListener('pointerdown',e=>{
  if(mode!=='photo'||lens.saving||e.button!==0)return;
  if(lens.hide)tap=[e.clientX,e.clientY];
  else if(lens.panel)toggle('')
 });
 canvas.addEventListener('pointerup',e=>{
  if(tap&&mode==='photo'&&lens.hide&&hypot(e.clientX-tap[0],e.clientY-tap[1])<4)photoKey('KeyH');
  tap=null
 });
 return {update,toggle,choose,adjust,setDial,cue}
})();
function photoText(){LensAir.update()}
function applyPhoto(){
 let m=lens;
 m.pitch=clamp(m.pitch,-1.346,.86);m.dist=clamp(m.dist,.72,28);m.fov=clamp(m.fov,.157,1.15);
 let L=m.dist*cos(m.pitch);
 let pos=plus(m.focus,[sin(m.yaw)*L,-sin(m.pitch)*m.dist,cos(m.yaw)*L]);
 pos[1]=max(P.pos[1]+.182,pos[1]);
 camera=focusPoint(pos,m.focus,m.fov,m.roll);
 photoText();pausedRender=false
}
function touchLens(dir){if(mode!=='photo'||lens.saving)return;lens.dist+=dir;applyPhoto();LensAir.cue('dist')}
function photoKey(n){
 if(mode!=='photo')return false;
 let m=lens;
 if(m.saving)return true;
 if(n==='Escape'||n==='KeyO')exitPhoto();
 else if(n==='Enter'||n==='Space')snapPhoto();
 else{
  if(n==='KeyT'){if(!m.hide)LensAir.toggle('tray');return true}
  if(n==='Tab'||n==='Slash'){if(!m.hide)LensAir.toggle('help');return true}
  if(n==='KeyH'){m.hide=!m.hide;m.panel=''}
  if(n==='Digit1')m.style=(m.style+1)%photoStyles.length;
  if(n==='Digit2')m.sky=(m.sky+1)%photoSky.length;
  if(n==='Digit3')m.people=!m.people;
  if(n==='Digit4')m.grid=!m.grid;
  if(n==='Digit5')m.aperture=(m.aperture+1)%3;
  if(n==='Digit6'){m.output=(m.output+1)%3;writeValue('ashmoon.photoEdge',m.output)}
  if(n==='KeyR')Object.assign(m,m.origin,{focus:m.origin.focus.slice()});
  if(n==='BracketLeft'||n==='BracketRight')m.exposure=clamp(m.exposure+(n==='BracketRight'?.1:-.1),.5,1.6);
  applyPhoto();LensAir.cue(n)
 }
 return true
}
function tickLens(dt){
 if(lens.saving)return;
 if(lens.rendered!==lens.panel+'-'+isPad+'-'+lens.tray&&!lens.hide)photoText();
 const k=a=>+!!keys[a],m=lens;
 const x=k('ArrowLeft')-k('ArrowRight')-axisR[0],y=k('ArrowUp')-k('ArrowDown')-axisR[1];
 const pressed=i=>isPad&&prevButtons[i]?1:0;
 const dx=k('KeyD')-k('KeyA')+stick[0],dy=k('KeyE')-k('KeyQ')+pressed(12)-pressed(13),z=k('KeyS')-k('KeyW')-stick[1],f=k('Minus')-k('Equal')+pressed(6)-pressed(7);
 const tilt=k('KeyZ')-k('KeyX')+pressed(14)-pressed(15);
 if(x||y||z||dx||dy||f||tilt){
  m.roll=clamp(m.roll+dt*tilt*.61,-1.21,1.21);
  m.yaw+=x*dt*1.31;m.pitch+=y*dt*.76;m.dist+=z*dt*5.33;
  m.focus=plus(m.focus,mul(rightAt(m.yaw),dx*dt*3.52));
  for(let i=0;i<3;i++)m.focus[i]=clamp(m.focus[i]+(i===1?dy*dt*3.52:0),P.pos[i]+(i===1?.12:-17),P.pos[i]+17);
  m.fov+=dt*f*.41;applyPhoto();
  if(f||tilt||z)LensAir.cue(f?'fov':tilt?'roll':'dist')
 }
 if(!pausedRender){render();pausedRender=true}
}
async function snapPhoto(){
 if(mode!=='photo'||lens.saving)return;
 lens.saving=true;photoText();$('statusToast').hidden=true;$('honor').hidden=true;
 let ok=false;
 try{
  render();
  const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/png'));
  if(blob&&!gl.isContextLost()){
   if(desk)ok=await desk.photo(new Uint8Array(await blob.arrayBuffer()));
   else{
    const a=document.createElement('a');a.href=URL.createObjectURL(blob);a.download='InkSea-'+Date.now()+'.png';
    a.click();setTimeout(()=>URL.revokeObjectURL(a.href),3000);ok=true
   }
  }
 }catch(e){console.warn('留影未完成',e.message)}finally{
  lens.saving=false;photoText();pausedRender=false;
  reportIO(ok?desk?'已保存至图片 / Ashen Moon':'已导出留影':'保存失败，请检查图片文件夹');
  if(ok)award('photo');fieldGuideSaved(!!ok)
 }
}
addEventListener('wheel',e=>{if(mode==='photo')touchLens(Math.sign(e.deltaY)*.41)},{passive:true});
