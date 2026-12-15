// A miniature set for close-up insert shots. All parts are 3-D meshes, shaded and reflected
// with the surrounding island. Each insert is keyed to the exact spoken sentence.
const insertCues={
 pro3:'raise',crow2:'onePear',crow3:'splitPear',market4:'soup',north2:'balance',prison1:'debt',
 fox3:'letter',whale4:'knot',whale8:'book',court1:'key',choice3:'splitPear',dawn2:'returnTime',
 dawn5:'both',vigil4:'letter',chorus9:'ship',ferry4:'ticket',soup4:'soup',letter1:'ship',
 sink6:'register',scale3:'hands',index5:'ticket',paperwork2:'hands',rollcall1:'names',clearpage1:'blank'
};
function composeInsert(shot){
 const id=insertCues[shot.tag];
 if(!id){shot.stage=null;return}
 const t=shot.t,u=clamp(t/shot.len),v=smooth(u);
 const base=plus(centre(zone),[.21,.816,-.66]);
 const model=(name,...trans)=>shot.stage.models.push(['film'+name,chain(move(...base),...trans)]);
 const point=(...p)=>plus(base,p);
 const light=(x,y,z,k,color=amber)=>shot.stage.lights.push([point(x,y,z),k,color]);
 const lens=(a,b,look,fov,tilt=0)=>{
  camera=focusPoint(plus(base,between(a,b,v)),plus(base,look),fov,tilt);
  shot.stage.focus=hypot(...sub(camera.p,plus(base,look)))
 };
 shot.stage={id,models:[],lights:[],focus:0,base};
 const isSky=['raise','key','ship'].includes(id);
 if(!isSky)model('Table',move());
 if(id==='raise'){
  const height=.729+1.027*smooth((u-.03)/.771),sway=.041*sin(4.28*t)-.091*exp(-1.3*t);
  const pivot=chain(move(0,2.314,0),rz(sway),move(0,height-2.314,0));
  const length=move();length[5]=2.314-height-.412;
  model('Pole',move());model('Lantern',pivot,ry(.13*sin(t*2.61)));
  model('Cord',pivot,move(0,.412,0),length);
  light(0,height,.02,1.39);light(0,height+.16,.132,.893,pale);
  lens([1.79,.826,3.2],[-1.664,1.14,2.62],[.04,height-.186,0],.347,.045-.037*v)
 }else if(id==='onePear'||id==='both'||id==='splitPear'){
  if(id==='onePear')model('Pear',move(.018,.017,0),ry(.41),scale(1.31));
  if(id==='both'){
   model('Pear',move(-.191,.015,-.081),ry(-.69),scale(1.034));
   model('Pear',move(.176,.017,.046),ry(.61),scale(1.27))
  }
  if(id==='splitPear'){
   const open=smooth((u-.138)/.387);
   for(const s of [-1,1]){
    const radius=s<0?1.117:1.396;
    model(s<0?'HalfL':'HalfR',move(s*(.24*open+.015),.024,.014*s),ry(s*(1.08*open+.053)),scale(radius))
   }
  }
  model('Bowl',move(.714,.012,-.431),scale(.92));model('Red',move(-.493,.018,.31),ry(-.73),scale(.667));
  light(-.66,.29,.41,.431);lens([.683,.537,1.186],[-.34,.661,1.085],[0,.249,0],.406,-.041)
 }else if(id==='soup'){
  model('Bowl',move(.06,.014,.03),ry(-.76));
  model('Bowl',move(-.66,.02,-.46),ry(.29));model('Quill',move(.593,.012,.094),ry(.81));
  lens([-.487,1.12,1.58],[.41,.74,1.156],[.005,.174,.052],.284,-.031)
 }else if(id==='balance'||id==='returnTime'){
  const resume=id==='returnTime',s=resume?smooth((u-.071)/.26):0;
  const ring=resume&&s>=1?sin((u-.331)*37)*exp(-6.6*(u-.331))*.169:0;
  const tilt=.218-.51*s+ring;
  model('Scales',move());model('Beam',move(0,1.037,0),rz(tilt));
  for(const side of [-1,1]){
   const x=side*.869*cos(tilt),y=1.037+side*.869*sin(tilt);
   model(side<0?'Dish':'Weight',move(x,y,0),rz(ring*.48));
   if(side<0)model('Pear',move(x,y-.589,0),ry(-.51),scale(1.31));
   if(side===1)light(x,y-.437,.031,.35)
  }
  lens(resume?[-.61,.83,3.524]:[.218,.747,3.467],resume?[.873,.914,2.783]:[1.664,1.12,2.069],
       resume?[.06,.644,0]:[.355,.691,0],.361,.036*(1-v))
 }else if(id==='key'){
  const w=.41*sin(PI*v);
  model('Key',move(0,.78+w,0),ry(-.61+v*1.463),rz(.21*sin(t*1.83)),rx(.121));
  light(0,1+w,0,.85);lens([1.14,.72,3.33],[-.741,1.29,2.867],[0,.723+w,0],.397,-.086)
 }else if(id==='ship'){
  const y=-.788+.014*sin(t*2.85);
  model('Junk',move(.162*sin(t*1.49),y,.092),rz(.061*sin(t*1.92)),ry(.841-.62*v),scale(1.47));
  for(let i=0;i<13;i++){
   const ph=t*.431+i*2.399;
   model('Petal',move(.747*cos(ph)*(1+i*.09),-.776+.011*cos(ph*4),1.21*sin(ph)),ry(t*.26+i),scale(.061))
  }
  light(.23,y+.23,.081,.292,ice);lens([-1.103,.051,2.2],[.54,-.296,1.73],[0,y+.113,0],.293,.027)
 }else if(['register','hands','names','blank'].includes(id)){
  model('Docket',move(0,.043,0));model('Quill',move(1.084,.019,-.117),ry(.417));
  if(id!=='blank')model('Roll',move(0,.043,0));
  const n=id==='blank'?0:id==='hands'?Math.floor(clamp((u-.059)/.733)*32):32;
  for(let i=0;i<n;i++){
   const x=(i%8-3.5)*.174,z=Math.floor(i/8)*.124-.09;
   model((i*13+5)%11<4?'Cyan':'Print',move(x,.062,z),ry(.162*sin(2.36*i)),scale(.512+.103*cos(2.1*i)))
  }
  if(id!=='hands')model('Junk',move(-.83,.061,-.446),ry(-.282),scale(.614));
  lens([.427,1.406,.707],[-.127,1.617,.24],[0,.081,.01],.398,-.057+.132*v)
 }else{
  const text=({debt:'Debt',letter:'Letter',book:'Book',ticket:'Permit',knot:'Letter'})[id];
  const angle=.115*(1-v)-.036;
  model(text,move(0,.061,0),ry(angle));
  model('Quill',move(.593,.021,-.063),ry(-.219));
  if(id==='knot')model('Red',move(-.04,.094,.067),ry(-.14));
  else model('Red',move(-.593,.033,-.121),ry(-1.017),scale(.727));
  if(id==='letter'||id==='book')for(let j=0;j<4;j++)model('Letter',move(-.62,.04+j*.035,-.57),ry(.61+j*.61),scale(.65));
  lens(id==='knot'?[.517,.857,.592]:[.32,1.23,.871],[-.083,.947,.43],[.007,.055,.019],id==='knot'?.381:.356,.012)
 }
}
function drawKeepsakes(){
 const stage=reel?.stage;
 if(!stage)return false;
 for(const [mesh,matrix] of stage.models)drawMesh(mesh,matrix);
 return true
}
function insertEffects(){
 const s=reel.stage;
 for(const [p,r,c] of s.lights)glow(p,r,c,.512+.115*sin(elapsed*4.13+p[2]));
 if(s.id==='soup'){
  for(let j=0;j<18;j++){
   const u=(reel.t*.53+j*.312)%1,p=plus(s.base,[.027+.087*cos(j*2.28+u*6.43),.216+.37*u,.018+.091*sin(j*1.723)]);
   glow(p,.04+.239*u,pale,.116*sin(PI*u))
  }
 }
 for(let j=0;j<33;j++){
  const a=j*2.39996+reel.t*.27,h=(j*.347+.082*elapsed)%1,p=plus(s.base,[1.32*sin(a),h*1.69,.47*cos(a*1.56)]);
  if(dot(sub(p,camera.p),camF)>.26)glow(p,.011,amber,.378*sin(h*PI))
 }
}
