'use strict';
const $=s=>document.getElementById(s),canvas=$('scene'),gl=canvas.getContext('webgl2',{antialias:false,alpha:false,preserveDrawingBuffer:false,powerPreference:'high-performance'});
const {sin,cos,atan2,hypot,PI,abs,min,max,sqrt,pow,random,exp}=Math,TAU=2*PI,clamp=(x,a=0,b=1)=>max(a,min(x,b)),mix=(a,b,t)=>a+(b-a)*t,smooth=x=>(x=clamp(x),x*x*(3-2*x)),turn=(a,b)=>atan2(sin(b-a),cos(b-a));
const plus=(a,b)=>a.map((n,i)=>n+b[i]),sub=(a,b)=>a.map((n,i)=>n-b[i]),mul=(a,s)=>a.map(x=>x*s),dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),norm=a=>mul(a,1/(hypot(...a)||1)),cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d];
function mat(a,b){
 let o=new Float32Array(16);
 for(let i=0;i<16;i++){let j=i&3,k=i&12;o[i]=a[j]*b[k]+a[j+4]*b[k+1]+a[j+8]*b[k+2]+a[j+12]*b[k+3]}
 return o
}
const move=(x=0,y=0,z=0)=>[1,0,0,0,0,1,0,0,0,0,1,0,x,y,z,1],scale=s=>[s,0,0,0,0,s,0,0,0,0,s,0,0,0,0,1],rx=a=>[1,0,0,0,0,cos(a),sin(a),0,0,-sin(a),cos(a),0,0,0,0,1],ry=a=>[cos(a),0,-sin(a),0,0,1,0,0,sin(a),0,cos(a),0,0,0,0,1],rz=a=>[cos(a),sin(a),0,0,-sin(a),cos(a),0,0,0,0,1,0,0,0,0,1],chain=(...a)=>a.reduce(mat),xf=(m,x,y,z)=>[0,1,2].map(i=>m[i]*x+m[i+4]*y+m[i+8]*z+m[i+12]);
function view(p,f,r,u){
 r=r||norm(cross(f,[0,1,0]));u=u||cross(r,f);let v=mul(f,-1);
 return [r[0],u[0],v[0],0,r[1],u[1],v[1],0,r[2],u[2],v[2],0,-dot(r,p),-dot(u,p),-dot(v,p),1]
}
function perspective(f,a,n=.055,z=920){return [1/f/a,0,0,0,0,1/f,0,0,0,0,(z+n)/(n-z),-1,0,0,2*n*z/(n-z),0]}
let meshes={},geo,noiseTex,reflectRT,mainRT,shadowRT,blurA,blurB,W=0,H=0,aspect=1,quality=1,lightM,elapsed=0,phaseTint=0;
let camera={p:[-1,1.48,10.1],yaw:.2,pitch:.028,fov:.48,roll:0},programs={},program;
const gpu=gl;
function shader(type,src){
 const o=gpu.createShader(type);gpu.shaderSource(o,'#version 300 es\nprecision highp float;\n'+src);gpu.compileShader(o);
 if(!gpu.getShaderParameter(o,gpu.COMPILE_STATUS))throw Error(gpu.getShaderInfoLog(o)+'\n'+src);return o
}
function compile(name,v,f){
 const p=gpu.createProgram();gpu.attachShader(p,shader(gpu.VERTEX_SHADER,v));gpu.attachShader(p,shader(gpu.FRAGMENT_SHADER,f));gpu.linkProgram(p);
 if(!gpu.getProgramParameter(p,gpu.LINK_STATUS))throw Error(gpu.getProgramInfoLog(p));programs[name]={p,uniforms:{}};
}
function use(n){program=programs[n];gpu.useProgram(program.p)}
function loc(n){const u=program.uniforms;return u[n]===undefined?(u[n]=gpu.getUniformLocation(program.p,n)):u[n]}
const f1=(n,v)=>gpu.uniform1f(loc(n),v),f2=(n,v,u)=>gpu.uniform2f(loc(n),v,u),f3=(n,v)=>gpu.uniform3fv(loc(n),v),f4=(n,v)=>gpu.uniform4fv(loc(n),v),matrix=(n,m)=>gpu.uniformMatrix4fv(loc(n),false,m);
function bind(n,t,id=0){gpu.activeTexture(gpu.TEXTURE0+id);gpu.bindTexture(gpu.TEXTURE_2D,t);gpu.uniform1i(loc(n),id)}
function tex(w,h,data=null,depth=false){
 const t=gpu.createTexture(),k=gpu.TEXTURE_2D;gpu.bindTexture(k,t);
 gpu.texImage2D(k,0,depth?gpu.DEPTH_COMPONENT24:gpu.RGBA8,w,h,0,depth?gpu.DEPTH_COMPONENT:gpu.RGBA,depth?gpu.UNSIGNED_INT:gpu.UNSIGNED_BYTE,data);
 for(let i of [gpu.TEXTURE_MAG_FILTER,gpu.TEXTURE_MIN_FILTER])gpu.texParameteri(k,i,depth?gpu.NEAREST:gpu.LINEAR);
 for(let i of [gpu.TEXTURE_WRAP_S,gpu.TEXTURE_WRAP_T])gpu.texParameteri(k,i,data?gpu.REPEAT:gpu.CLAMP_TO_EDGE);
 return t
}
function rt(w,h,d=true,only=false){
 let fb=gpu.createFramebuffer(),c=only?null:tex(w,h),z=d?tex(w,h,null,true):null;
 gpu.bindFramebuffer(gpu.FRAMEBUFFER,fb);
 if(c)gpu.framebufferTexture2D(gpu.FRAMEBUFFER,gpu.COLOR_ATTACHMENT0,gpu.TEXTURE_2D,c,0);
 if(z)gpu.framebufferTexture2D(gpu.FRAMEBUFFER,gpu.DEPTH_ATTACHMENT,gpu.TEXTURE_2D,z,0);
 if(only){gpu.drawBuffers([gpu.NONE]);gpu.readBuffer(gpu.NONE)}
 if(gpu.checkFramebufferStatus(gpu.FRAMEBUFFER)!==gpu.FRAMEBUFFER_COMPLETE)throw Error('Framebuffer error');
 return {w,h,c,z,fb}
}
function target(t){
 gpu.bindFramebuffer(gpu.FRAMEBUFFER,t?t.fb:null);gpu.viewport(0,0,t?t.w:W,t?t.h:H);
}
function resize(){
 fitShadow();
 let d=min(1.75,devicePixelRatio,1920/innerWidth)*[.67,1,1.35][quality]*(mode==='photo'?1:resolutionFactor);
 if(mode==='photo'&&lens?.saving&&lens.output){
  const edge=min(photoEdges[lens.output],gpu.getParameter(gpu.MAX_RENDERBUFFER_SIZE),gpu.getParameter(gpu.MAX_TEXTURE_SIZE));
  d=min(edge/max(innerWidth,innerHeight),sqrt(8900000/(innerWidth*innerHeight)))
 }
 let w=max(2,Math.round(innerWidth*d)),h=max(2,Math.round(innerHeight*d));
 if(w===W&&h===H)return;resizing=true;
 for(let t of [reflectRT,mainRT,blurA,blurB])if(t){freeSurface(t);gpu.deleteFramebuffer(t.fb);gpu.deleteTexture(t.c);gpu.deleteTexture(t.z)}
 canvas.width=W=w;canvas.height=H=h;aspect=w/h;
 const reflectScale=lightweight?0:[.34,.51,.65][quality];
 mainRT=rt(w,h);reflectRT=rt(max(1,~~(w*reflectScale)),max(1,~~(h*reflectScale)));blurA=rt(max(1,w>>2),max(1,h>>2),false);blurB=rt(max(1,w>>2),max(1,h>>2),false);
 makeSurface(mainRT);makeSurface(reflectRT);SunShafts.resizeAir(w,h)
}
const quadVS=`
out vec2 uv;
void main(){vec2 p=vec2((gl_VertexID<<1)&2, gl_VertexID&2);uv=p;gl_Position=vec4(p*2.-1.,0.,1.);}
`;
const shared=`
uniform float artStyle;
uniform float time,tint,realm,simple,submerged; uniform vec4 isle;uniform float height,highView,sunrise;uniform vec2 season;uniform vec4 weather;
uniform vec3 eye;
uniform sampler2D noiseMap;
const float PI=3.14159265359;
const vec3 sun=vec3(0.,.232,-.9727);
const vec3 sunlit=vec3(1.,.711,.364);
float sat(float v){return clamp(v,0.,1.);}
float hash(vec2 p){vec3 v=fract(p.xyx*.1031);v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
float n(vec2 p){return texture(noiseMap,p/256.).r;}
float fb(vec2 p){
 if(simple>.5)return n(p)*.64+.311*n(p*2.11);
 mat2 m=mat2(1.65,1.17,-1.17,1.65);
 float a=n(p)*.5;p=m*p+14.;a+=.25*n(p);p=m*p+1.;a+=.125*n(p);p=m*p+18.;a+=.0625*n(p);p=m*p+7.;a+=.03125*n(p);
 return a;
}
// Colour separations for the three chapters. Dense low, clean at the skyline.
// Caustics are projected in world coordinates so the light continues across the
// paving, submerged masonry and moving characters as the camera passes.
float caustic(vec3 p){
 vec2 q=(p.xz+vec2(-.41,.55)*p.y)*.33;
 vec2 drift=vec2(.179,.127)*time;
 float a=n(q+drift)+n(q*1.83-drift);
 float b=n(q*.863-1.36*drift+vec2(7.1,32.5))+n(q*1.52+drift.yx);
 return (1.-smoothstep(.001,.096,abs(a-b)))*(.67+.33*n(q*.57-drift));
}
vec3 paper(){
 if(artStyle>.5){
  // Share a horizon colour between the sky and distant geometry. In moonlight
  // a white fog limit would make a mountain brighter than the open night sky.
  vec3 haze=mix(vec3(.961,.832,.671),vec3(.776,.847,.898),season.x);
  haze=mix(haze,vec3(.998,.652,.461),season.y*.69);
  haze=mix(haze,vec3(1.,.746,.493),weather.w*.82);
  haze=mix(haze,vec3(.181,.286,.393),weather.z);
  return mix(haze,vec3(.137,.484,.589),submerged);
 }
 vec3 base=mix(mix(vec3(1.,.931,.759),vec3(.929,.97,.969),season.x),vec3(1.,.872,.797),season.y);
 return mix(mix(mix(base,vec3(1.,.863,.679),weather.w*.79),vec3(.282,.477,.551),weather.z*.91),vec3(.159,.524,.61),submerged);
}
vec3 azur(){
 if(artStyle>.5){
  vec3 haze=mix(vec3(.302,.436,.564),vec3(.427,.352,.473),season.y);
  haze=mix(haze,vec3(.081,.155,.269),weather.z);
  return mix(haze,vec3(.014,.138,.226),submerged);
 }
 vec3 base=mix(mix(vec3(.121,.419,.514),vec3(.192,.373,.585),season.x),vec3(.303,.206,.412),season.y);
 return mix(mix(mix(base,vec3(.31,.52,.631),weather.w),vec3(.032,.072,.173),weather.z),vec3(.017,.134,.244),submerged);
}
vec3 foggy(vec3 c,vec3 p){
 vec3 v=p-eye;float d=length(v),h=max(0.,v.y/max(d,.1));
 float low=1.-smoothstep(height-13.,height+6.,p.y);
 // Keep nearby depth cues while letting the horizon read through the mist.
 // d*k remains monotonic, including through the near-to-far transition.
 float outer=1./(1.+.012*d);
 float k=mix(.43+.57*outer,.31+.16*outer,highView);
 k=mix(k,1.65,submerged);
 float veil=(1.-exp(-max(0.,d-4.)*(.011+.008*low)*k));
 vec3 mist=mix(azur()*.93,paper(),smoothstep(12.,166.,d*k)*.79+.15);
 mist=mix(mist,paper(),.62*low*smoothstep(6.,61.,d));
 mist=mix(mist,vec3(.87,.264,.182),tint*.33);
 c=mix(c,mist,veil);
 return mix(c,paper(),.89*smoothstep(4.,50.,height-p.y));
}
uniform vec3 fw,rtv,upv;
vec3 ray(vec2 uv){vec2 p=uv*2.-1.;return normalize(fw+rtv*p.x+upv*p.y);}
`;
const skyFS=shared+SunShafts.lighting+NaturalLight.sky+`
in vec2 uv;out vec4 frag;
uniform float mirror;
void main(){
 vec3 v=ray(uv);v.y*=mirror;float h=max(.0,v.y);
 vec3 axis=normalize(vec3(-.123,.315,-1.));vec2 dv=vec2(dot(v,normalize(cross(axis,vec3(0.,1.,0.)))),dot(v,normalize(cross(cross(axis,vec3(0.,1.,0.)),axis))));
 float d=length(v-axis);
 vec2 str=vec2(v.x-.46*v.z,v.y+.02*v.z);
 vec3 c;
 if(artStyle>.5)c=naturalSky(v,dv,d);
 else{
 vec3 ivory=paper(),deep=azur();
 c=mix(ivory,deep,smoothstep(-.055,.651,v.y)*.93);
 c=mix(c,vec3(.05,.125,.232),.68*smoothstep(.51,1.,h));
 vec2 coord=v.xz/(.132+abs(v.y));
 // Long broken strips of pale dry-brush cloud, painted in ray space.
 float brush=fb(str*vec2(6.,61.)-vec2(.047*time,0.))*.65+.35*fb(coord*1.373-.009*time);
 float broad=fb(coord*1.881-.017*time+vec2(3.3,0.));
 float cloud=.66*brush+.34*broad;
 c=mix(c,mix(ivory,vec3(.99,.979,.906),.55),smoothstep(.512,.524,cloud)*.74*smoothstep(.019,.183,h));
 c=mix(c,deep,(1.-smoothstep(.326,.347,cloud))*.137);
 // Lacquer red moon and two imperfect circular brush marks.
 float a=atan(dv.y,dv.x);
 float rough=n(dv*181.)-.5;
 float r=d+rough*.0018;
 vec3 cinnabar=mix(vec3(.984,.221,.109),vec3(.817,.036,.067),smoothstep(-.108,.101,dv.y));
 cinnabar=mix(cinnabar,vec3(.987,.493,.207),.13*step(.63,brush));
 c=mix(c,ivory,(1.-smoothstep(.164,.232,d))*.46);
 cinnabar=mix(cinnabar,vec3(1.,.867,.472),weather.w);
 cinnabar=mix(cinnabar,vec3(.951,.931,.779),weather.z*.96);
 c=mix(c,cinnabar,1.-smoothstep(.138,.1397,r));
 float ring=abs(r-.148-.0017*sin(4.*a)-rough*.0016);
 float hoop=1.-smoothstep(.0006,.0019,ring-.0011*sin(3.*a));
 hoop+=.63*(1.-smoothstep(.00042,.0013,abs(r-.159+sin(a*2.)*.002)))*step(.405,brush);
 c=mix(c,cinnabar,min(1.,hoop));
 float stroke=smoothstep(.596,.609,brush)*smoothstep(.032,.11,h)*(1.-smoothstep(.32,.58,h));
 c=mix(c,ivory,stroke*.91);
 c=mix(c,mix(ivory,deep,.42),smoothstep(.011,.34,-v.y));
 c=mix(c,vec3(.843,.257,.147),tint*.28);
 if(strength>.0){
  // Warm openings in the same direction as the light falling on the islands.
  float mu=sat(dot(v,normalize(lightAxis)));
  float sunward=pow(mu,9.);
  vec3 skyShade=mix(vec3(.36,.568,.738),vec3(.407,.493,.677),season.y);
  float clear=smoothstep(.14,.34,d);
  c*=mix(vec3(1.),skyShade,mix(.11,.93,clear)*(1.-sunward*.54));
  c+=daylight()*sunward*(.137+.261*smoothstep(.42,.59,cloud));
  c+=vec3(1.,.437,.19)*.165*exp(-abs(d-.141)*20.);
  c+=daylight()*.57*pow(mu,107.);
 }
 }
 if(weather.z>.005){
  // Sparse stars in camera-independent sky coordinates. The horizon holds a band of travelling light.
  vec2 field=vec2(atan(v.x,v.z),asin(clamp(v.y,-1.,1.)))*81.;
  float hsh=hash(floor(field));
  float st=(1.-smoothstep(.015,.129,length(fract(field)-.5)))*smoothstep(.945,.995,hsh);
  float band=.37+.14*sin(4.*v.x+.21*time)+.083*sin(7.*v.z-.11*time);
  float aurora=exp(-abs(h-band)*12.)*smoothstep(.24,.75,n(str*vec2(116.,8.)-time*.49));
  if(artStyle<.5)c=mix(c,c*vec3(.37,.523,.737)+vec3(.013,.035,.078),weather.z*smoothstep(.119,.16,d));
  c+=weather.z*(vec3(.085,.53,.456)*aurora+vec3(.81,.922,1.)*st*(.61+.389*cos(time*1.6+316.*hsh))*smoothstep(.08,.29,h))*smoothstep(.143,.171,d);
  if(artStyle<.5)c+=weather.z*vec3(.69,.828,.72)*.25*exp(-abs(d-.139)*21.);
 }
 c=mix(c,c*vec3(.711,.843,.912)+vec3(.057,.103,.132),weather.x*.68);
 if(submerged>.001){
  vec2 p=v.xz/(.19+abs(v.y))*.842;
  float foam=fb(vec2(p.x*4.7,p.y*12.81)+vec2(-time*.14,time*.19));
  float opening=smoothstep(.03,.79,h);
  float drift=.87+.13*sin(2.1*time+p.y);
  vec3 water=mix(vec3(.007,.064,.151),vec3(.026,.333,.438),smoothstep(-.47,.369,v.y));
  vec3 pool=mix(vec3(.04,.523,.631),vec3(.711,.982,.822),smoothstep(.31,.73,foam));
  water=mix(water,pool,opening);
  float ripple=(1.-smoothstep(.004,.068,abs(foam-.581)))*drift;
  water+=vec3(.51,.77,.643)*ripple*opening;
  float shimmer=n(vec2((v.x-v.y*.74)*53.+time*.29,v.z*1.51+time*.06));
  water+=vec3(.17,.49,.44)*smoothstep(.51,.92,shimmer)*smoothstep(-.12,.56,h);
  c=mix(c,water,submerged);
 }
 frag=vec4(c,1.);
}
`;
const objVS=`
layout(location=0)in vec3 pos;layout(location=1)in vec3 nor;layout(location=2)in vec4 color;
uniform mat4 world,vp,instanceWorld[32];uniform float instanced;
uniform float time,heroSteel,draped,skyBeast,wingBeat,schoolFish;uniform vec3 plume;
out vec3 N,P,C;
out vec2 grainUV;
flat out int kind;
void main(){
 kind=int(color.w+.5);vec3 a=pos;
 grainUV=pos.xy+vec2(.71,.47)*pos.z;
 if(schoolFish>.5){
  float u=smoothstep(-.21,.67,pos.z);
  a.x+=.211*u*sin(6.62*time-4.9*pos.z+schoolFish);
  a.y+=.026*u*cos(2.271*time+3.7*pos.z);
 }
 if(wingBeat>.001){
  float s=abs(pos.x),a1=(wingBeat-.93)*smoothstep(.08,.43,s);
  a.y+=s*a1;
  a.x*=1.-.371*a1*a1;
 }
 if(skyBeast>.5){
  float stroke=time*1.36-a.x*.207;
  float tail=smoothstep(2.6,15.8,a.x);
  float fin=smoothstep(3.,9.,abs(a.z));
  a.y+=tail*1.65*sin(stroke)+fin*1.15*sin(stroke+.3);
  a.z+=tail*.961*cos(stroke)*tail;
  a.x-=fin*.419*cos(stroke);
 }
 if(heroSteel>.5){a.z+=min(0.,a.z+.18)*.244;a.y*=1.+.39*smoothstep(.18,.36,-a.z);}
 if(plume.z>.5&&kind==3){
  float u=smoothstep(.109,.573,pos.z);
  a.x+=u*(.054*sin(5.2*time-u*2.31)+plume.y*.117);
  a.y+=u*(.032*sin(time*4.4-u*3.+2.*a.x)+plume.x*.181);
  a.z+=u*(.047*plume.x+.022*sin(time*3.+u));
 }
 if(draped<.5&&(kind==7||kind==8)){
 float t=kind==7?max(-pos.y,0.):max(pos.z-.1,0.);
 a.x+=t*t*.148*sin(time*2.25-pos.y*4.+pos.z*3.4);
 a.z+=t*(.062*cos(11.*pos.x+time*3.1+pos.y*4.)+.046);
 if(kind==8)a.y+=t*.128*sin(time*4.21-t*4.);

 }
 mat4 transform=instanced>.5?instanceWorld[gl_InstanceID]:world;
 vec3 q=(transform*vec4(a,1.)).xyz;
 if(kind==4||kind==5||kind==9){
 float w=sin(time*1.9+q.z*.389+q.y*2.34)+sin(time*2.71+q.x*1.92)*.459;
 q.x+=w*(kind==5?.121:kind==9?.159:.07)*smoothstep(.03,.751,q.y);
 if(kind==9)q.z+=.143*sin(time*2.43+q.y*3.);
 }
 P=q;N=mat3(transform)*nor;C=color.xyz/255.;gl_Position=vp*vec4(q,1.);
}
`;
const shadow=SunShafts.lighting+`
uniform highp sampler2D depthMap;
float shade(vec3 p){
 if(simple>.5)return .91;
 vec3 o=(lightM*vec4(p,1.)).xyz*.5+.5;
 if(any(lessThan(o,vec3(.001)))||any(greaterThan(o,vec3(.999))))return 1.;
 float f=0.;
 for(int j=0;j<4;j++){
 vec2 a=vec2(j%2,j/2)-.5;
 f+=.25*step(o.z-.00154,texture(depthMap,o.xy+a*.00087).r);
 }
 return f;
}
`;
const materialInputs=`
uniform vec4 sightRamp;
#ifdef TERRAIN
uniform sampler2D pigment,orientation;
uniform highp sampler2D terrainZ;
in vec2 uv;
vec3 N,P,C;int kind;
const vec2 grainUV=vec2(0.);
#else
in vec3 N,P,C;flat in int kind;
in vec2 grainUV;
#endif
uniform float hit,actor,mirror,fade,echo,skyBeast,wardrobe;
`;
const clipSurface=`
 if(mirror<0.&&P.y<height)discard;
 // Cut away obstructing scenery above the current walking surface. A sloped
 // bridge can rise several metres above the origin island before halfway.
 if(actor<.5&&distance(P.xz,eye.xz)<(isle.w>.0?3.56:4.96)&&(isle.w>.0||length(P.xz)>10.46)){
  float deck=height;
  if(sightRamp.w<999.)deck=clamp(dot(sightRamp.xy,P.xz-eye.xz)+sightRamp.z,min(height,sightRamp.w),max(height,sightRamp.w));
  if(P.y>deck+.12)discard;
 }
 if(fade>.0&&echo<.5&&hash(floor(P.xy*131.+P.z*31.))<fade)discard;
`;
// Record only opaque scenery. The actor pass keeps its original precision,
// fades and translucent echoes, and shares the depth buffer with this pass.
const terrainFS=shared+materialInputs+`
layout(location=0)out vec4 paint;
layout(location=1)out vec4 normal;
void main(){
 `+clipSurface+`
 paint=vec4(C,float(kind+1)/255.);
 normal=vec4(.5+.5*normalize(N+vec3(.00001)),1.);
}
`;
const objFS=shared+shadow+materialInputs+`
out vec4 frag;
`+NaturalLight.material+NaturalLight.surface+`
void main(){
#ifdef TERRAIN
 ivec2 pixel=ivec2(gl_FragCoord.xy);
 vec4 paint=texelFetch(pigment,pixel,0);
 if(paint.a<.5/255.)discard;
 C=paint.rgb;kind=int(paint.a*255.+.5)-1;
 N=2.*texelFetch(orientation,pixel,0).rgb-1.;
 float z=texelFetch(terrainZ,pixel,0).r;
 float distanceAlongView=(.055*920.)/(920.-z*(920.-.055));
 vec2 ndc=uv*2.-1.;
 vec3 direction=fw+rtv*ndc.x+upv*ndc.y;
 direction.y*=mirror;
 P=eye+distanceAlongView*direction;
#else
 `+clipSurface+`
#endif
 vec3 V=normalize(eye-P),nrm=normalize(N+vec3(.00001));if(dot(V,nrm)<0.)nrm=-nrm;
 // Three ink values plus a reserved highlight plate for armour.
 vec3 L=normalize(vec3(-.6,.79,.43));
 float face=dot(nrm,L),side=sat(face);
 float rim=1.-abs(dot(V,nrm));
 float key=face*.73+.16*nrm.y+.11*dot(V,nrm);
 float sh=strength>0.?surfaceLight(P,nrm):(actor>.5||distance(P,eye)>32.?1.:shade(P));
 vec3 c;
 if(artStyle>.5)c=naturalSurface(V,nrm,sh);
 else{
 float band=smoothstep(.024,.069,key-.29*(1.-sh));
 float shine=smoothstep(.567,.596,key)*sh;
 float hue=dot(C,vec3(.27,.53,.2));
 vec3 soot=vec3(.042,.065,.119),cold=vec3(.144,.287,.393);
 c=C*mix(vec3(.54,.626,.813),vec3(1.129,1.081,.976),band)+shine*.107;
 if(kind==0){
  float value=smoothstep(.046,.491,hue);
  c=mix(soot,cold,value*.871);
  c=mix(c,mix(vec3(.176,.296,.349),vec3(.7,.764,.718),value),band*.85);
  c+=shine*vec3(.133,.096,.057);
  if(actor>.5)c*=.53;
 }
 if(kind==1){
  float gold=smoothstep(.015,.136,C.r-C.b);
  vec3 shadeA=mix(soot,mix(vec3(.095,.202,.287),vec3(.368,.495,.559),hue),hue);
  vec3 lightA=mix(vec3(.129,.242,.306),vec3(.922,.941,.859),hue);
  vec3 gilding=mix(vec3(.434,.141,.084),vec3(.994,.659,.145),band);
  c=mix(mix(shadeA,lightA,band),gilding,gold);
  c*=.69+.42*smoothstep(.184,.662,hue);
  float g=abs(dot(reflect(-V,nrm),normalize(vec3(-.53,.836,-.15))));
  float glint=1.-smoothstep(.076,.099,abs(g-.574));
  float edge=smoothstep(.73,.795,rim)*step(-.57,face);
  float k=max(max(.47*shine,edge),glint*(.28+.57*band));
  c=mix(c,mix(vec3(.804,.927,.985),vec3(1.,.948,.65),gold),k*(actor>.5?.94:.61));
 }
 bool cloth=(kind==3&&C.r>C.b*1.425&&C.g<.302)||kind==9||kind==7||kind==8;
 if(cloth){
  float bright=C.r-.77*C.g;
  vec3 red=mix(vec3(.398,.019,.096),vec3(.878,.042,.077),band);
  red=mix(red,vec3(1.,.23,.077),max(shine*.81,smoothstep(.78,.82,rim)*.798));
  red*=.45+.61*smoothstep(.23,.72,bright);
  c=mix(red,mix(vec3(.898,.401,.101),vec3(1.,.901,.492),band),smoothstep(.23,.398,C.g));
  if(kind==7&&C.g>.917)c=mix(vec3(.899,.784,.62),vec3(.998,.961,.841),band);
 }
 if(kind==4){
  c=mix(vec3(.486,.047,.116),vec3(.964,.147,.056),smoothstep(.123,.293,hue+.081*face));
  c=mix(c,vec3(1.,.421,.111),step(.368,hue+.14*face));
  c=mix(c,mix(vec3(.095,.36,.47),vec3(.724,.907,.924),band),season.x);
  c=mix(c,vec3(.964,.314,.371),season.y*.52);
 }
 if(kind==5)c=mix(vec3(.145,.33,.326),vec3(.914,.803,.501),smoothstep(.21,.48,hue))*mix(.69,1.12,band);
 if(kind==6){
  float f=n(P.xz*2.537+vec2(0.,P.y*.28+time*.97));
  c=mix(vec3(.227,.598,.655),paper(),smoothstep(.562,.59,f));
 }
 if(cloth&&actor>.5&&wardrobe>.5&&C.r>C.b*1.39&&C.g<.359){
  vec3 shade=wardrobe<1.5?vec3(.32,.453,.54):wardrobe<2.5?vec3(.018,.209,.227):wardrobe<3.5?vec3(.087,.051,.143):vec3(.414,.146,.038);
  vec3 highlight=wardrobe<1.5?vec3(1.,.96,.82):wardrobe<2.5?vec3(.104,.861,.757):wardrobe<3.5?vec3(.482,.238,.66):vec3(1.,.784,.278);
  c=mix(shade,highlight,clamp(.73*band+.21*shine+.36*rim,0.,1.));
 }
 if(kind==2)c=C*1.33+vec3(.129,.066,.016);
 if(strength>0.&&kind!=2){
  vec3 keyDir=normalize(lightAxis);
  float catchLight=dot(nrm,keyDir);
  float high=sat(catchLight);
  float windowLight=aperture(openings(P));
  float incident=(.27+windowLight*(.46+.30*strength))*sh;
  vec3 honey=daylight();
  float translucence=kind==4||kind==5||cloth?.46:.0;
  float thin=translucence*sat(-catchLight);
  float back=pow(sat(rim),2.62)*smoothstep(-.48,.31,catchLight);
  float hero=step(.5,actor);
  vec3 base=mix(vec3(.555,.706,.864),vec3(.755,.818,.949),hero);
  base=mix(base,vec3(1.,.905,.802),min(.9,sh*(high*.77+.23)));
  c*=base;
  c+=honey*(high*.74+thin+.1)*incident*(.213+.96*c);
  c+=mix(honey,vec3(1.),.22)*back*sh*(.42+.24*hero+.53*windowLight);
  if(kind==1){
   float spec=pow(sat(dot(nrm,normalize(V+keyDir))),39.);
   c+=mix(honey,vec3(1.),.32)*spec*sh*(.627+windowLight);
  }
  c+=lanternLight(P,nrm)*(.136+.371*c);
  // Roll bright paint towards paper white before the eight-bit colour buffer.
  vec3 hot=max(c-.738,0.);
  c=min(c,vec3(.738))+.297*(1.-exp(-hot/.297));
 }
 }
 if(actor>.5){
  if(artStyle<.5)c=mix(c,vec3(1.,.935,.754),smoothstep(.851,.912,rim)*.61);
  c+=vec3(1.,.48,.204)*hit;
 }else{
  if(artStyle<.5){
  c=mix(c,c*vec3(.78,1.,1.12)+vec3(.024,.044,.068),season.x*.695);
  c=mix(c,c*vec3(1.19,.744,1.031)+vec3(.059,.011,.081),season.y*.74);
  }
  vec3 air=foggy(c,P);
  if(strength>0.&&artStyle<.5){
   vec3 shade=mix(vec3(.477,.681,.835),vec3(.62,.552,.741),season.y);
   air*=mix(vec3(1.),shade,.77*smoothstep(7.,69.,distance(eye,P)));
  }
  c=mix(air,c,skyBeast*.64);
 }
 if(kind!=2&&weather.z>.01&&artStyle<.5){
  float bronze=step(.06,C.r-C.b)*step(.37,C.g)*step(C.g,C.r);
  vec3 hue=mix(vec3(.386,.56,.778),vec3(.946,.833,.76),bronze*.76);
  c*=mix(vec3(1.),hue,weather.z*(actor>.5?.398:.91));
  float rimCold=pow(sat(rim),3.6)*(.32+.68*sat(dot(nrm,vec3(-.35,.71,-.432))));
  c+=vec3(.14,.393,.558)*weather.z*rimCold;
 }
 if(weather.y>.015&&actor<.5&&kind==0)c=mix(c,vec3(.753,.882,.955),weather.y*.55*smoothstep(.741,.96,nrm.y));
 if(submerged>.01){
  float ca=caustic(P)*(.679+.321*nrm.y);
  float glint=pow(1.-abs(dot(V,nrm)),3.);
  if(kind!=2){
   vec3 absorb=actor>.5?vec3(.862,.962,.987):vec3(.57,.881,.949);
   c=mix(c,c*absorb,submerged);
   c+=submerged*(vec3(.036,.319,.37)*glint+vec3(.164,.502,.411)*ca)*mix(.91,.521,step(.5,actor));
  }
 }
 if(actor>1.5)frag=vec4(mix(vec3(.13,.57,.91),vec3(.94,1.,1.),.32+.56*side+.74*rim+.61*C.r),1.);
 else if(echo>.5)frag=vec4(mix(vec3(.057,.30,.47),vec3(.52,.91,1.),rim),(.32+1.13*rim)*(1.-fade));
 else frag=vec4(c,actor>1.125?.376:actor>.5?.224:1.);
}
`;
const floorFS=shared+shadow+`
uniform sampler2D refl;
uniform vec3 heroPos,foePos,signalPos;
uniform vec2 warning;uniform float groundStyle;
in vec2 uv;out vec4 frag;
uniform mat4 vp;
`+NaturalLight.material+NaturalLight.paving+`
float line(float d,float w,float aa){return 1.-smoothstep(w,w+aa,abs(d));}
float repeatD(float a,float d){return mod(a+d*.5,d)-d*.5;}
void main(){
 vec3 v=ray(uv);
 if(v.y>=-.001)discard;
 vec3 p=eye+v*((height-eye.y)/v.y);if(isle.w>.0&&(distance(p.xz,isle.xz)>isle.w||abs(height-isle.y)>.012))discard;
 vec4 clip=vp*vec4(p,1.);
 gl_FragDepth=.5+.5*clip.z/clip.w;
 vec2 q=p.xz-isle.xz;float rad=length(q),dst=length(p-eye);
 float aa=min(.047,.00083*dst/max(.22,-v.y));
 float a=atan(q.x,q.y);
 float h=distance(p.xz,heroPos.xz),b=distance(p.xz,foePos.xz);
 float sh=strength>.0?surfaceLight(p,vec3(0.,1.,0.)):shade(p);
 vec2 warp=vec2(n(q*vec2(3.,24.)+time*.49),n(q*vec2(6.,45.)-time*.5))-.5;
 warp+=.74*vec2(n(q*vec2(.91,4.1)+time*.25),n(q*vec2(1.,6.1)-time*.29))-.37;
 float puddle=smoothstep(.34,.619,.55*n(q*1.43)+.3*n(q*4.6)+.15*n(q*14.));
 float rip=sin(h*27.-time*6.)*exp(-h*1.35)+sin(b*26.-time*5.)*exp(-b);
 vec2 w=vec2(.005,.011)*warp+vec2(.003,.011)*rip;
 float rainRing=0.;
 if(weather.x>.01){
  vec2 grid=p.xz*.86;
  float id=hash(floor(grid)),age=fract(time*1.24+id*32.);
  vec2 uvh=fract(grid)-.5+vec2(id-.5,fract(116.*id)-.5)*.28;
  float ring=length(uvh)-age*.44;
  rainRing=weather.x*(1.-smoothstep(.005,.035,abs(ring)))*(1.-age);
  w+=uvh*.113*rainRing;
 }
 vec3 reflection=simple>.5?mix(paper(),azur(),.45-.28*v.y):texture(refl,clamp(uv+w,vec2(.001),vec2(.999))).rgb;
 float r=floor(rad/.79);
 float sections=floor(3.5*r+6.);
 float u=(a/6.283185+.5)*sections+r*.417;
 float seam=min(abs(fract(u+.5)-.5)*max(.3,rad*6.283185/sections),abs(repeatD(rad,.79)));
 float grain=.41*n(q*10.)+.33*n(q*36.)+.26*n(q*91.);
 float metal=0.;
 for(int j=0;j<4;j++){
 float R= j==0?1.421:j==1?3.277:j==2?7.494:10.365;
 float d=abs(rad-R);
 metal+=line(d,.012,aa)+.72*line(d-.114,.008,aa);
 float t=abs(repeatD(a,6.283185/48.))*R;
 metal+=line(abs(t*.55)+d-.26,.011,aa)*.67;
 }
 float s=repeatD(a,PI/6.);
 vec2 local=vec2(sin(s)*rad,cos(s)*rad);
 metal+=line(abs(local.x)-(.91-.128*local.y),.009,aa)*step(1.5,rad)*step(rad,7.1);
 metal+=line(abs(local.x)-(.451-.063*local.y),.012,aa)*step(1.5,rad)*step(rad,7.1);
 metal+=line(abs(repeatD(a,PI/48.))*rad,.013,aa)*step(7.71,rad)*step(rad,8.04);
 metal+=line(rad-8.09,.021,aa);
 metal=sat(metal)*(grain+.389);
 // Print the stone paving in two values. Reflections only collect in cutouts.
 if(groundStyle>1.5&&groundStyle<2.5){
  // Petals cut from nested sinusoids on a celadon pool.
  float blossom=5.2+2.46*cos(8.*a+sin(a*4.))+.19*sin(a*32.);
  metal=clamp(.31*metal+line(rad-blossom,.033,aa)+.68*line(rad-blossom*.78,.021,aa)+
    .79*line(rad-(9.6+1.55*sin(16.*a)),.026,aa),0.,1.);
 }
 if(groundStyle>2.5){
  float tooth=abs(repeatD(a,PI/16.));
  float stepT=smoothstep(.051,.058,tooth);
  float dial=line(rad-7.2-stepT*.871,.045,aa)+line(rad-8.61,.04,aa);
  metal=clamp(metal*.5+dial+.7*line(abs(rad-6.8)+tooth*24.-.61,.041,aa),0.,1.);
 }
 float pools=smoothstep(.519,.608,puddle+.154*warp.y);
 float lit=smoothstep(.348,.684,sh);
 float patina=hash(vec2(floor(u),r));
 vec3 col=mix(vec3(.133,.233,.294),vec3(.395,.557,.588),lit);
 if(groundStyle>.5&&groundStyle<1.5){
  float plank=floor(q.y*1.65);
  float join=min(abs(repeatD(q.y,.606)),abs(repeatD(q.x+plank*1.7,5.41)));
  float knots=n(q*vec2(.72,19.31)+n(q*vec2(.43,1.08))*1.64);
  col=mix(vec3(.203,.131,.152),vec3(.538,.324,.207),lit)+.064*knots;
  patina=hash(vec2(plank,13.));seam=join;
  metal=max(.56*metal,line(abs(q.x)-3.6,.024,aa)*.62);
 }else if(groundStyle>1.5&&groundStyle<2.5){
  col=mix(vec3(.064,.246,.26),vec3(.296,.587,.522),lit);pools=min(1.,pools+.34);
 }
 if(artStyle>.5)col=naturalPaving(p,v,reflection,metal,grain,puddle,warp,seam,patina,sh,aa,h,b);
 else{
 col*=.876+.191*patina+.062*step(.526,grain);
 col=mix(col,reflection,pools*(.136+.125*(1.+v.y)));
 col+=vec3(.17,.201,.157)*smoothstep(.412,.519,puddle)*step(puddle,.558)*step(.155,warp.y);
 col*=1.-.58*line(seam,.006,.008+aa*.693);
 col+=.073*line(seam-.031,.003,aa);
 col=mix(col,mix(vec3(.75,.398,.151),vec3(1.,.859,.477),lit),sat(metal)*.864);
 col+=.16*sunlit*step(.213,rip);
 col*=1.-.758*max(1.-smoothstep(.31,.555,h),1.-smoothstep(.511,.791,b));
 col*=mix(vec3(1.),vec3(.788,1.,1.158),season.x);
 col*=mix(vec3(1.),vec3(1.05,.753,1.021),season.y);
 if(strength>0.){
  // Mirror the broken sky light in wet stone and gilded inlays.
  vec3 keyDir=normalize(lightAxis),honey=daylight();
  vec3 normal=normalize(vec3(.061*warp.x,1.,.079*warp.y));
  float beam=aperture(openings(p))*sh;
  float glint=pow(sat(dot(reflect(v,normal),keyDir)),36.);
  float direct=beam*(.282+.193*strength+.142*grain+.058*warp.x);
  float wet=.12+.54*pools+.45*metal;
  col*=mix(vec3(.416,.535,.723),vec3(.65,.781,.87),sh);
  col+=honey*direct*(.182+.81*col);
  col+=honey*sh*glint*wet*(.57+beam);
  col=mix(col,reflection,pools*(1.+v.y)*.147);
  col+=lanternLight(p,normal)*(.258+.556*col);
  vec3 toLamp=lamp.xyz-p;
  float path=dot(reflect(v,normal),normalize(toLamp));
  col+=lampColor()*abs(lamp.w)*pow(sat(path),24.)*(.267+wet)*min(1.,4./(1.+length(toLamp)));
  col*=1.-.23*max(exp(-1.3*h*h),exp(-.73*b*b));
  vec3 hot=max(col-.781,0.);
  col=min(col,vec3(.781))+.266*(1.-exp(-hot/.266));
 }
 col=mix(col,col*vec3(.511,.633,.771)+.097*reflection,weather.z*.855);
 col=mix(col,reflection,.286*weather.x*(.4+pools*.6));
 }
 if(submerged>.001){
  float silver=caustic(p);
  float petal=(1.-smoothstep(.016,.059,abs(rad-7.41-1.17*cos(8.*a))))*.37;
  float thread=(1.-smoothstep(.009,.034,abs(repeatD(rad+.13*sin(8.*a),2.36))))*.29;
  vec3 enamel=col*vec3(.47,.83,.91)+vec3(.017,.076,.144);
  enamel+=vec3(.079,.323,.299)*silver*(.47+.53*sh)+vec3(.386,.892,.749)*(petal+thread);
  col=mix(col,enamel,submerged);
 }
 col+=vec3(.283,.524,.576)*rainRing*(artStyle>.5?.417:1.);
 col+=vec3(1.,.416,.137)*line(rad-10.91,.016,aa)*.827;
 float sd=length(p.xz-signalPos.xz);
 col+=vec3(1.,.159,.039)*warning.y*(line(sd-warning.x,.027,aa)+.255*step(sd,warning.x)*(.4+.6*abs(sin(sd*8.-time*9.))));
 frag=vec4(mix(col,foggy(col,p),smoothstep(8.,47.,dst)),1.);
}
`;
const blurFS=`
uniform sampler2D source;
uniform vec2 axis;
in vec2 uv;out vec4 frag;
uniform float bright;
void main(){
 vec3 sum=vec3(0.);float total=0.;
 for(int i=-6;i<=6;i++){
 float j=float(i);float wt=exp(-j*j*.067);
 vec3 s=texture(source,uv+axis*j).rgb;
 if(bright>.5)s*=smoothstep(.663,.997,max(max(s.r,s.g),s.b))*.78;
 sum+=s*wt;total+=wt;
 }
 frag=vec4(sum/total,1.);
}
`;
const postFS=`
uniform float artStyle;
uniform sampler2D source,glow;
// Integrate flowing layers only between the eye and the nearest opaque surface.
uniform highp sampler2D sceneZ;
uniform sampler2D hazeMap;
uniform vec3 mistEye,mistF,mistR,mistU;
uniform vec4 mistInfo;
uniform vec2 month;
uniform highp sampler2D scattering;
uniform float strength,aerial,simple,focusDistance,focusAperture;
uniform vec3 lightAxis,emberTint;
// A depth-guided reconstruction prevents low-resolution fog from leaking
// over foreground silhouettes. Encode depth as log2(1 + ray length) / 8.
vec3 gatherLight(vec2 tc, float z, vec3 eyeRay){
 vec2 size=vec2(textureSize(scattering,0));
 vec2 g=tc*size-.5;
 ivec2 center=ivec2(floor(g+.5));
 float d=log2(1.+min(z*length(eyeRay),mix(48.,169.,aerial)))*.125;
 vec3 light=vec3(0.);float sum=0.;
 for(int j=-1;j<=1;j++){
  for(int i=-1;i<=1;i++){
   ivec2 p=center+ivec2(i,j);vec2 delta=vec2(p)-g;
   vec4 s=texelFetch(scattering,clamp(p,ivec2(0),ivec2(size)-1),0);
   float error=abs(s.w-d);
   float weight=exp2(-1.13*dot(delta,delta)-min(23.,error*error*4150.));
   light+=s.xyz*weight;sum+=weight;
  }
 }
 light/=max(.001,sum);
 light.x*=light.x;
 return light;
}
// Paired screen-space horizon samples. Slopes cancel on a flat surface.
// Reject disconnected layers instead of painting a dark line behind a silhouette.
float horizon(vec2 tc,vec2 tap,float z,float radius){
 float raw=texture(sceneZ,tc+tap).x;
 float dz=z-(.055*920.)/max(.055,920.-raw*(920.-.055));
 return dz*inversesqrt(radius*radius+dz*dz)*(1.-smoothstep(.34,.81,abs(dz)));
}
float contact(vec2 tc,float z){
 if(mistInfo.w<.5||z>24.||aerial>.5)return 1.;
 vec2 size=vec2(textureSize(sceneZ,0));
 float metre=2.*length(mistU)*z/size.y;
 float span=clamp(.152/metre,3.,23.);
 float occlusion=0.;
 vec2 angle=vec2(.959,.284);
 for(int i=0;i<4;i++){
  float r=span*(i%2==0?.621:1.19);
  vec2 offset=angle*r/size;
  float a=horizon(tc,offset,z,r*metre)+horizon(tc,-offset,z,r*metre);
  occlusion+=max(0.,a-.12);
  angle=vec2(angle.x-angle.y,angle.x+angle.y)*.707107;
 }
 return 1.-min(.36,occlusion*.114)*(1.-smoothstep(11.,24.,z));
}
vec3 scatterLight(vec3 col,vec2 tc,float z,float figure){
 vec3 eyeRay=mistF+(tc.x*2.-1.)*mistR+(tc.y*2.-1.)*mistU;
 vec3 layers=gatherLight(tc,z,eyeRay);
 vec3 dir=normalize(eyeRay);
 float mu=max(0.,dot(dir,normalize(lightAxis)));
 vec3 sun=mix(mix(vec3(1.,.793,.435),vec3(.592,.857,1.),month.x),vec3(1.,.589,.342),month.y);
 vec3 mist=mix(mix(vec3(.351,.526,.574),vec3(.325,.509,.66),month.x),vec3(.489,.335,.466),month.y);
 mist=mix(mist,sun,.365*mu*mu);
 float protect=smoothstep(.69,1.,max(col.r,max(col.g,col.b)));
 float near=smoothstep(2.5,8.,z);
 float clean=(1.-.55*protect)*(1.-.69*figure);
 col=mix(col*contact(tc,z),mist,layers.y*clean);
 float shafts=layers.x*strength*(1.-.71*figure)*(.33+.67*near);
 // The red moon is a flat cinnabar print behind the cloud layer.
 float moon=length(dir-normalize(vec3(-.123,.315,-1.)));
 shafts*=1.-.71*(1.-smoothstep(.138,.181,moon))*smoothstep(640.,740.,z);
 shafts*=1.-.18*protect;
 col*=mix(vec3(1.),vec3(.835,.909,.99),.74*near*(1.-figure));
 col+=sun*shafts*(1.21-.728*col)*(artStyle>.5?.58:1.);
 col+=emberTint*layers.z*clean;
 return col;
}
float vapour(vec2 p){return textureLod(hazeMap,(p+.5)/256.,0.).r;}
vec3 lowMist(vec3 col,vec2 tc) {
 float z=texture(sceneZ,tc).x;
 float viewZ=.055*920./max(.055,920.-z*(920.-.055));
 vec3 dir=mistF+(tc.x*2.-1.)*mistR+(tc.y*2.-1.)*mistU;
 float dist=viewZ*length(dir);
 dir=normalize(dir);
 float reach=min(43.,dist),amount=mistInfo.z;
 if(amount<.01||reach<3.15)return col;
 float t=mistInfo.x;
 vec2 wind=vec2(-.51,.183)*t;
 float scatter=0.,haze=0.;
 int count=mistInfo.w<.5?4:(mistInfo.w<1.5?8:12);
 float stepL=(reach-3.)/float(count);
 float jitter=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.005837))));
 for(int i=0;i<12;i++){
  if(i==count)break;
  float x=3.+(float(i)+mix(.5,jitter,.49))*stepL;
  vec3 pt=mistEye+dir*x;
  float altitude=pt.y-mistInfo.y;
  vec2 uvw=pt.xz*.285+wind*.36+altitude*vec2(-.43,.114);
  float puff=vapour(uvw)+.33*vapour(uvw.yx*3.34+wind*.32+altitude*.97);
  float base=altitude-.34-.97*(puff-.54);
  float d=exp(-max(0.,base)*max(.66,2.06-puff))*(.162+1.35*smoothstep(.44,1.177,puff));
  d*=smoothstep(3.67,10.58,x)*stepL;
  scatter+=d;
  haze+=d*puff;
 }
 float ray=max(0.,dot(dir,vec3(0.,.232,-.9727)));
 float forward=pow(ray,8.);
 float depth=1.-exp(-(.052*scatter+.0036*max(0.,reach-7.5))*amount);
 vec3 color=mix(vec3(.58,.762,.795),vec3(.97,.912,.771),forward);
 color=mix(color,mix(vec3(.373,.537,.639),vec3(.716,.853,.945),forward),month.x);
 color=mix(color,mix(vec3(.514,.417,.529),vec3(.894,.531,.39),forward),month.y);
 color*=.915+.152*haze/max(.01,scatter);
 depth*=1.-.75*smoothstep(.16,.53,dir.y)*step(160.,dist);
 float protect=smoothstep(.68,1.1,max(col.r,max(col.g,col.b)));
 vec3 outC=mix(col,color,depth*(1.-.42*protect));
 outC+=vec3(.101,.084,.056)*forward*(.45+.55*sin(atan(dir.x,dir.y-.232)*31.))*depth;
 return outC;
}
uniform float hurt,flash,shadeOut;
uniform vec3 crossCue,radialBlur,clashFlash; uniform vec3 bloomCut;
uniform float screenRatio;uniform vec3 lensFilm;
// Project the attacker's chest into the scene after bloom. Aspect correction
// keeps the sharp core crisp and the two rays legible at any lock-on distance.
vec3 warningStar(vec3 scene,vec2 pos,float age){
 float t=max(age,0.);
 float snap=.69+.31*smoothstep(0.,.043,t);
 float decay=exp(-max(t-.047,0.)*5.8);
 float power=.61+.39*decay;
 float span=snap*(.76+.24*decay);
 vec2 p=pos/span;
 vec2 a=abs(p);float d=length(p);
 float h=max(0.,1.-a.x/.63),v=max(0.,1.-a.y/.347);
 float rayX=h*exp(-a.y/(.00065+.0032*h*h));
 float rayY=v*exp(-a.x/(.00064+.0031*v*v));
 float needleX=h*h*exp(-a.y/(.00124+.011*h*h));
 float needleY=v*v*exp(-a.x/(.00117+.010*v*v));
 float flare=h*exp(-a.y*63.-a.x*2.7)+v*exp(-a.x*68.-a.y*4.9);
 float sun=exp(-d*18.);
 float hard=1.-smoothstep(.113,.13,sqrt(a.x*.58)+sqrt(a.y));
 float glints=exp(-abs(a.x-a.y)*590.)*exp(-d*31.);
 float ripple=exp(-abs(d-(.034+.155*(1.-exp(-t*6.8))))*569.)*.31*exp(-t*9.);
 float streak=exp(-abs(a.y-.007)*1176.)*exp(-a.x*4.)*.53*decay;
 vec3 gold=vec3(1.,.554,.034);
 vec3 white=vec3(1.,.96,.644);
 vec3 base=scene*(1.-.28*exp(-d*3.6)*power);
 base+=vec3(1.,.359,.016)*(.39*flare+.71*sun)*power;
 base+=gold*(1.65*(needleX+needleY)+.77*glints+ripple+streak)*power;
 float core=clamp((rayX+rayY)*2.75+hard+1.24*exp(-d*59.),0.,1.);
 return mix(base,white+vec3(.0,.0,.28)*exp(-d*24.),core);
}
vec3 clashStar(vec3 scene,vec2 pos,float age){
 float t=max(age,0.);
 float env=exp(-t*11.5);
 if(env<.004)return scene;
 float snap=.55+.45*smoothstep(0.,.022,t);
 vec2 p=pos/max(snap,.001);
 vec2 a=abs(p);float d=length(p);
 float h=max(0.,1.-a.x/.78),v=max(0.,1.-a.y/.46);
 float rayX=h*exp(-a.y/(.0009+.0042*h*h));
 float rayY=v*exp(-a.x/(.0008+.0038*v*v));
 vec2 rot=vec2(p.x+p.y,p.x-p.y)*.7071;
 vec2 ar=abs(rot);
 float d1=max(0.,1.-ar.x/.34),d2=max(0.,1.-ar.y/.34);
 float diag=d1*exp(-ar.y/(.0012+.003*d1*d1))+d2*exp(-ar.x/(.0012+.003*d2*d2));
 float ringR=.025+.24*(1.-exp(-t*18.));
 float ring=exp(-abs(d-ringR)*240.)*(1.-smoothstep(.16,.34,t))*1.45;
 float core=exp(-d*22.)*1.55+exp(-d*68.)*2.4;
 vec3 gold=vec3(1.,.72,.22);
 vec3 hot=vec3(1.,.98,.86);
 return scene+gold*(diag*.95+ring*.85)*env+hot*(rayX*1.35+rayY*1.25+core)*env;
}
in vec2 uv;out vec4 frag;
void main(){
 vec2 q=uv-.5;float d=dot(q,q);
 vec2 offset=q*.002*hurt;
 vec4 base=texture(source,uv);
 vec3 c=base.rgb;
 if(hurt>.0002){
  c.r=texture(source,uv+offset).r;
  c.b=texture(source,uv-offset).b;
 }
 vec2 rdir=uv-radialBlur.xy;
 float blurAmt=radialBlur.z*smoothstep(.05,.45,length(rdir));
 if(blurAmt>.001){
  vec3 acc=vec3(0.);
  for(int i=0;i<8;i++){
   float f=float(i)/7.;
   vec2 suv=clamp(uv-rdir*(f*.068*blurAmt),vec2(.001),vec2(.999));
   acc+=texture(source,suv).rgb;
  }
  c=mix(c,acc*.125,clamp(blurAmt*1.15,0.,1.));
  vec2 split=rdir*(.008*blurAmt);
  c.r=mix(c.r,texture(source,clamp(uv+split,vec2(.001),vec2(.999))).r,.65);
  c.b=mix(c.b,texture(source,clamp(uv-split,vec2(.001),vec2(.999))).b,.65);
 }
 vec2 res=vec2(textureSize(source,0)),px=1./res;
 vec3 luma=vec3(.299,.587,.114);
 vec2 grad=px*clamp(res.y/785.,.89,2.);
 vec4 n=texture(source,uv+vec2(0,grad.y)),e=texture(source,uv+vec2(grad.x,0));
 vec4 s=texture(source,uv-vec2(0,grad.y)),w=texture(source,uv-vec2(grad.x,0));
 float figure=1.-smoothstep(.49,.95,min(min(min(s.a,n.a),min(w.a,e.a)),base.a));
 vec2 tap=grad*(1.+figure*.53);
 // Relative depth at the four neighbouring samples. Silhouettes get the wide nib,
 // material boundaries the fine nib. Suppress lines along the plane of the paving.
 float dep=texture(sceneZ,uv).r;
 float z=.055*920./max(.055,920.-dep*(920.-.055));
 float diff=length(vec2(dot(n.rgb-s.rgb,luma),dot(e.rgb-w.rgb,luma)));
 float keyline=0.;
 if(artStyle<.5){
 vec4 other=vec4(texture(sceneZ,uv+vec2(0,tap.y)).r,texture(sceneZ,uv-vec2(0,tap.y)).r,
                 texture(sceneZ,uv+vec2(tap.x,0)).r,texture(sceneZ,uv-vec2(tap.x,0)).r);
 vec4 rel=abs(other-dep)*z/.055;
 float jump=max(max(rel.x,rel.y),max(rel.z,rel.w));
 float hard=smoothstep(.024,.116,jump);
 float fine=smoothstep(.244,.604,diff)*.38;
 float distInk=mix(1.,.072,smoothstep(7.,54.,z));
 keyline=max(hard*(.84+.147*figure),fine*(.55+.61*figure))*max(figure,distInk);
 }
 c=mix(c,(n.rgb+s.rgb+e.rgb+w.rgb)*.25,.223*smoothstep(.153,.449,diff));
 if(strength>0.){
  c=scatterLight(c,uv,z,figure);
  vec3 halo=texture(glow,uv).rgb;
  c+=halo*(.143-.094*c);
  vec3 hot=max(c-.857,0.);
  c=min(c,vec3(.857))+.216*(1.-exp(-hot/.216));
 }else{
  if(simple<.5)c=lowMist(c,uv);
  c+=texture(glow,uv).rgb*.079;
 }
 vec3 black=vec3(.027,.033,.069);
 if(artStyle<.5){
 if(strength>0.){
  keyline*=mix(1.,.63,smoothstep(.545,.914,dot(c,luma))*(1.-figure));
 }
 c=mix(c,black,keyline*(1.-.71*blurAmt));
 // Screen-space halftone, a second diagonal screen in darks, fine paper fibre.
 vec2 sheet=gl_FragCoord.xy*min(1.,925./res.y);
 vec2 cell=mat2(.866,.5,-.5,.866)*sheet/4.27;
 float tone=dot(c,luma);
 float ink=1.-smoothstep(.109,.354,length(fract(cell)-.5));
 float crosshatch=(1.-smoothstep(.064,.226,abs(fract((sheet.x-sheet.y*.62)/5.04)-.5)));
 float mid=smoothstep(.14,.41,tone)*(1.-smoothstep(.47,.82,tone));
 float hatch=smoothstep(.049,.172,tone)*(1.-smoothstep(.21,.33,tone));
 c=mix(c,black,.16*ink*mid+.225*hatch*crosshatch);
 c=(c-.323)*1.057+.321;
 }else{
  float y=dot(c,luma);
  c=mix(vec3(y),c,.931);
  c=(c-.337)*1.086+.343;
  c+=mix(vec3(-.014,.004,.013),vec3(.029,.012,-.008),smoothstep(.107,.873,y));
 }
 float tooth=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.005837))));
 c*=1.-.29*d;
 c+=vec3(.686,.017,.0)*hurt*smoothstep(.058,.42,d);
 c+=vec3(1.,.889,.732)*flash;
 c+=(tooth-.5)*(artStyle>.5?.006:.033);
 if(artStyle<.5&&(radialBlur.z>.036||clashFlash.z>=0.)){
  vec2 origin=clashFlash.z>=0.?clashFlash.xy:radialBlur.xy;
  vec2 delta=(uv-origin)*vec2(screenRatio,1.);
  float angle=atan(delta.y,delta.x),r=length(delta);
  float spoke=floor(angle*98.);
  float rand=fract(sin(spoke*91.234)*4786.3);
  float brush=1.-smoothstep(.016,.169,abs(fract(angle*98.)-.5));
  float gate=clashFlash.z>=0.?1.-smoothstep(.03,.384,clashFlash.z):0.;
  float amp=clamp(gate+radialBlur.z*.69,0.,1.)*mix(.36,1.,bloomCut.y);
  float speed=brush*smoothstep(.177+rand*.538,.478+rand*.35,r)*amp;
  c=mix(c,rand<.5?vec3(1.,.964,.787):black,speed*.93);
 }
 if(crossCue.z>=0.)c=warningStar(c,(uv-crossCue.xy)*vec2(screenRatio,1.),crossCue.z);
 if(clashFlash.z>=0.)c=clashStar(c,(uv-clashFlash.xy)*vec2(screenRatio,1.),clashFlash.z);
 if(bloomCut.x>=0.){
  float t=bloomCut.x;
  float on=smoothstep(.0,.24,t)*(1.-smoothstep(2.68,3.39,t));
  float dim=.55*on;
  c=mix(c,vec3(.055,.095,.161)+vec3(.54,.66,.83)*dot(c,vec3(.244,.665,.091)),dim);
  c+=vec3(.05,.14,.23)*d*on;
  float f=max(1.-smoothstep(.017,.112,abs(t-.304)),1.-smoothstep(.017,.074,abs(t-bloomCut.z)));
  float pulse=max(0.,bloomCut.y)*f;
  float l=dot(c,vec3(.28,.61,.11));
  vec3 ink=mix(vec3(.012,.015,.024),vec3(1.),smoothstep(.351,.485,l));
  if(t<.314||t>1.&&t<bloomCut.z+.017)ink=1.-ink;
  c=mix(c,ink,pulse);
 }
 if(lensFilm.x>.5){
  float light=dot(c,luma);
  if(lensFilm.x<1.5)c=mix(vec3(.022,.046,.071),vec3(1.,.944,.794),smoothstep(.087,.932,light));
  else if(lensFilm.x<2.5)c=mix(vec3(.013,.062,.094)+light*vec3(.87,.846,.712),c,smoothstep(.09,.259,c.r-max(c.g,c.b)));
  else if(lensFilm.x<3.5)c=mix(c,vec3(light*1.14,light*.89,light*.57)+vec3(.081,.03,.018),.76);
  else c=mix(c,vec3(.026,.117,.144)+light*vec3(.733,.891,.828),.585);
 }
 if(focusDistance>.001){
  float blur=smoothstep(.077,.521,abs(z-focusDistance)/focusDistance);
  if(blur>.003){
   vec3 soft=vec3(0.);
   vec2 radius=vec2(1./screenRatio,1.)*.0051*blur*focusAperture;
   for(int i=0;i<9;i++){
    float a=float(i)*2.3999;
    soft+=texture(source,uv+vec2(cos(a),sin(a))*radius*sqrt(float(i)*.125)).rgb;
   }
   c=mix(c,soft/9.,.81*blur);
  }
  if(lensFilm.z<.5)c=mix(c,c*vec3(1.052,.991,.895),.66);
  c*=1.-.38*smoothstep(.134,.47,d);
 }
 vec3 plate=c*shadeOut*lensFilm.y;
 frag=vec4(plate,dot(plate,luma));
}
`;

// Follow the tangent of long, high-contrast cuts in the finished print. Half
// the width of a pixel in the normal direction is enough to soften a staircase.
// Broad flat fills, screen dots, text and the depth mask are left untouched.
const inkEdgeFS=`
uniform sampler2D plate;
in vec2 uv;
out vec4 frag;
void main(){
 vec2 px=1./vec2(textureSize(plate,0));
 vec4 paper=texture(plate,uv);
 vec4 c=vec4(texture(plate,uv+px*vec2(-1.,1.)).a,texture(plate,uv+px).a,
             texture(plate,uv-px).a,texture(plate,uv+px*vec2(1.,-1.)).a);
 float hi=max(paper.a,max(max(c.x,c.y),max(c.z,c.w)));
 float lo=min(paper.a,min(min(c.x,c.y),min(c.z,c.w)));
 float contrast=smoothstep(.109+hi*.062,.362,hi-lo);
 if(contrast<=0.){frag=vec4(paper.rgb,1.);return;}
 vec2 dir=vec2(c.x+c.y-c.z-c.w,c.x+c.z-c.y-c.w);
 float mag=max(abs(dir.x),abs(dir.y));
 vec2 stepDir=px*dir/max(.042,mag);
 vec4 a=texture(plate,uv-stepDir*.66),b=texture(plate,uv+stepDir*.66);
 vec4 pair=(a+b)*.5;
 // A second, longer sample must agree with the inner pair on strand width,
 // otherwise this is a corner, highlight, or crossing and should remain sharp.
 float slope=min(abs(dir.x),abs(dir.y))/max(.031,mag);
 vec4 along=(texture(plate,uv-stepDir*1.47)+texture(plate,uv+stepDir*1.47))*.5;
 float weight=1.-smoothstep(.06,.49,abs(pair.a-along.a));
 vec4 f=mix(pair,along,weight*.31);
 float clipped=smoothstep(.03,.15,max(lo-f.a,f.a-hi));
 float detail=smoothstep(.07,.46,mag);
 float ease=contrast*detail*(1.-clipped)*mix(.475,.723,smoothstep(.07,.44,slope));
 // Preserve narrow gilded strokes and bright highlights between dark outlines.
 ease*=1.-.61*smoothstep(.373,.626,abs(paper.a-f.a));
 frag=vec4(mix(paper.rgb,f.rgb,ease),1.);
}
`;
let edgeRT=null;
function edgeActive(){
 return inkFilter===1||inkFilter===0&&!lightweight&&quality>=1
}
function edgeTarget(){
 if(edgeRT&&(edgeRT.w!==W||edgeRT.h!==H||!edgeActive())){
  gpu.deleteFramebuffer(edgeRT.fb);gpu.deleteTexture(edgeRT.c);edgeRT=null
 }
 if(!edgeRT&&edgeActive())edgeRT=rt(W,H,false);
 return edgeRT
}

let fxvao,fxbuf,fxcount=0,fxdata=new Float32Array(600000),camRight,camUp,VP,camF;
let hurt=0,flash=0,shadeOut=1,signal=[0,0,0,0],actorList=[];
const fxVS=`
layout(location=0) in vec3 pos;
layout(location=1) in vec4 color;
layout(location=2) in vec3 aux;
uniform mat4 vp;
out vec3 tex;out vec4 col;
void main(){gl_Position=vp*vec4(pos,1.);col=color;tex=aux;}
`,fxFS=`
in vec3 tex;in vec4 col;out vec4 frag;
void main(){float r=length(tex.xy);float a=col.a;
if(tex.z>.5)a*=pow(max(.0,1.-r),tex.z);
frag=vec4(col.rgb,a);}
`;
function vx(p,c,a,u=0,v=0,k=0){
 if(fxcount>=fxdata.length)return;
 fxdata[fxcount++]=p[0];fxdata[fxcount++]=p[1];fxdata[fxcount++]=p[2];
 fxdata[fxcount++]=c[0];fxdata[fxcount++]=c[1];fxdata[fxcount++]=c[2];fxdata[fxcount++]=a;
 fxdata[fxcount++]=u;fxdata[fxcount++]=v;fxdata[fxcount++]=k;
}
function quad(o,u,v,c,a,k=0){
 const x=plus(o,u),y=sub(o,u),A=plus(x,v),B=plus(y,v),C=sub(y,v),D=sub(x,v);
 vx(A,c,a,1,1,k);vx(B,c,a,-1,1,k);vx(C,c,a,-1,-1,k);vx(A,c,a,1,1,k);vx(C,c,a,-1,-1,k);vx(D,c,a,1,-1,k)
}
function glow(o,s,c,a,w=1){quad(o,mul(camRight,s*w),mul(camUp,s),c,a,2.6)}
function ribbon(a,b,c,d,col,l,r){
 vx(a,col,l*.096);vx(b,col,l);vx(c,col,r);vx(a,col,l*.096);vx(c,col,r);vx(d,col,r*.096)
}
async function assetBytes(source){
 if(splitAssets){
  const res=await fetch(source);
  if(!res.ok)throw Error('资源读取失败 '+source);
  return new Uint8Array(await res.arrayBuffer())
 }
 if(Uint8Array.fromBase64)return Uint8Array.fromBase64(source);
 const bytes=atob(source),out=new Uint8Array(bytes.length);
 for(let i=0;i<out.length;i++)out[i]=bytes.charCodeAt(i);
 return out
}
async function initEngine(){
 if(!gpu)throw Error('请用已开启硬件加速的 Chrome 或 Edge 浏览器打开游戏。');
 const raw=await assetBytes(DATA),out=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
 const len=new DataView(out).getUint32(0,true),desc=JSON.parse(new TextDecoder().decode(new Uint8Array(out,4,len)));
 let start=0;
 for(let [key,[n,p,parent]] of Object.entries(desc)){meshes[key]={start,n,p,parent};start+=n}
 geo=gpu.createVertexArray();gpu.bindVertexArray(geo);
 const staticMesh=gpu.createBuffer();
 gpu.bindBuffer(gpu.ARRAY_BUFFER,staticMesh);gpu.bufferData(gpu.ARRAY_BUFFER,new Uint8Array(out,4+len),gpu.STATIC_DRAW);
 NaturalNormals.prepare(new Uint8Array(out,4+len),staticMesh);
 function attrib(l,n,type,s,o,b=false){gpu.enableVertexAttribArray(l);gpu.vertexAttribPointer(l,n,type,b,s,o)}
 attrib(0,3,gpu.FLOAT,20,0);attrib(1,3,gpu.BYTE,20,12,true);attrib(2,4,gpu.UNSIGNED_BYTE,20,16);
 measureScenery(new Uint8Array(out,4+len));
 if(typeof openSight==='function'&&openSight.init)openSight.init(new Uint8Array(out,4+len));
 Mantle.init(new Uint8Array(out,4+len));
 fxvao=gpu.createVertexArray();gpu.bindVertexArray(fxvao);fxbuf=gpu.createBuffer();gpu.bindBuffer(gpu.ARRAY_BUFFER,fxbuf);
 attrib(0,3,gpu.FLOAT,40,0);attrib(1,4,gpu.FLOAT,40,12);attrib(2,3,gpu.FLOAT,40,28);
 gpu.bindVertexArray(null);
 let seed=17,bytes=Uint8Array.from({length:256*256*4},()=>((seed=Math.imul(seed,1664525)+1013904223)>>>24));
 noiseTex=tex(256,256,bytes);
 compile('depth',objVS,'void main(){}');compile('solid',objVS,objFS);compile('sky',quadVS,skyFS);compile('floor',quadVS,floorFS);compile('fx',fxVS,fxFS);compile('blur',quadVS,blurFS);compile('post',quadVS,postFS);compile('cut',quadVS,inkEdgeFS);
 compile('surface',objVS,terrainFS);compile('resolve',quadVS,'#define TERRAIN\n'+objFS);
 fitShadow();
 SunShafts.init();
 let lp=[14.1,22.5,-22.2];lightM=mat([1/16,0,0,0,0,1/16,0,0,0,0,-2/75,0,0,0,-1,1],view(lp,norm(mul(lp,-1))));
 resize();
}
function drawMesh(id,T){
 let g=meshes[id];if(id==='hero_head')f3('plume',[P.mantle?.run||0,P.mantle?.turn||0,1]);
 if(id==='hero_blade')f1('heroSteel',1);

 matrix('world',T);gpu.drawArrays(gpu.TRIANGLES,g.start,g.n);
 if(id==='hero_blade')f1('heroSteel',0);
 if(id==='hero_head')f3('plume',[0,0,0]);

}
function render(){
 NaturalNormals.select();
 resize();if(!courier)Mantle.prepare();
 let {p,yaw,pitch,fov,roll=0}=camera;
 camF=[-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)];
 let r0=[cos(yaw),0,-sin(yaw)],u0=cross(r0,camF),cr=cos(roll),sr=sin(roll);
 camRight=plus(mul(r0,cr),mul(u0,sr));camUp=sub(mul(u0,cr),mul(r0,sr));
 VP=mat(perspective(fov,aspect),view(p,camF,camRight,camUp));
 const area=landscape()?lands[zone]:[0,0,0,0],y0=area[1];
 let lp=[14.1,22.5,-22.2];
 lightM=beamLevel?SunShafts.shadowMatrix(shadowRT.w):mat([1/16,0,0,0,0,1/16,0,0,0,0,-2/75,0,0,0,-1,1],view(landscape()?plus(P.pos,lp):lp,norm(mul(lp,-1))));
 const lamps=SunShafts.localLights(),airState=weatherVector(),immersion=waterDepth();
 const vista=mode==='panorama'?Math.floor(surveyT/8)%4:-1;
 const palette=filmActive()?season:vista>=0?[+(vista===1),+(vista===2)]:(quest||courier)?season:[+(mode!=='menu'&&stage===0),+(mode!=='menu'&&stage===1)];
 function common(mir=1){
  f1('artStyle',artStyle);
  let sky=!!isVista();
  f1('simple',+lightweight);f1('submerged',immersion);f1('highView',sky?1:0);f1('sunrise',+royalDaybreak());
  f2('season',...palette);f4('weather',airState);
  f4('isle',area.slice(0,4));f1('height',y0);
  f1('time',elapsed);f1('realm',landscape()?area[7]:stage);f1('tint',phaseTint);f1('mirror',mir);f3('eye',[p[0],(p[1]-y0)*mir+y0,p[2]]);f3('fw',camF);f3('upv',mul(camUp,fov));f3('rtv',mul(camRight,fov*aspect));
  bind('noiseMap',noiseTex);matrix('lightM',lightM);
  if(program!==programs.depth)SunShafts.set(program!==programs.sky,lamps);
 }
 function geometry(m,mir,depth=false){
  const t=mir<0?reflectRT:mainRT,surface=!depth&&!lightweight&&t.surface;
  gpu.enable(gpu.DEPTH_TEST);gpu.bindVertexArray(geo);
  function solid(){
   use('solid');common(mir);matrix('vp',m);
   f4('sightRamp',camera.ramp||[0,0,0,1000]);bind('depthMap',shadowRT.z,1);
   f1('actor',0);f1('hit',0);f1('fade',0);f1('echo',0);
  }
  if(depth){use('depth');f1('time',elapsed);matrix('vp',m)}
  else if(surface){
   target(surface);gpu.clearBufferfv(gpu.COLOR,0,blankPaint);
   use('surface');matrix('vp',m);f1('time',elapsed);f1('mirror',mir);
   f1('height',y0);f3('eye',p);f4('isle',area.slice(0,4));
   f4('sightRamp',camera.ramp||[0,0,0,1000])
  }else solid();
  if(landscape())drawKingdom(depth,mir,m);else {const proxy=mir<0||depth||quality===0;
  drawMesh(proxy?'distant_world':'world',move());drawMesh(proxy?'distant_trees':'trees',move());
  if(!depth&&mir===1&&!lightweight)drawMesh('grass',move())}
  if(surface){
   gpu.bindVertexArray(null);gpu.disable(gpu.DEPTH_TEST);
   gpu.bindFramebuffer(gpu.FRAMEBUFFER,surface.resolve);
   use('resolve');common(mir);bind('depthMap',shadowRT.z,1);
   bind('pigment',surface.paint,7);bind('orientation',surface.normal,8);bind('terrainZ',t.z,9);
   screen();
   target(t);gpu.enable(gpu.DEPTH_TEST);gpu.bindVertexArray(geo);
   solid()
  }
  drawInkSea(depth,mir);
  drawFieldGuide(depth,mir);
  f1('actor',1);if(mode==='photo'&&!lens.people){gpu.bindVertexArray(null);return}
  f1('wardrobe',0);
  if(drawKeepsakes()){gpu.bindVertexArray(null);return}
  drawResident(depth,mir);
  if(typeof drawCitizens==='function')drawCitizens(depth,mir);
  if(ghosts.length&&!depth&&mir>0){gpu.colorMask(true,true,true,false);
   gpu.enable(gpu.BLEND);gpu.depthMask(false);gpu.blendFunc(gpu.SRC_ALPHA,courier?gpu.ONE_MINUS_SRC_ALPHA:gpu.ONE);f1('echo',1);
   for(let g of ghosts){
    f1('hit',0);f1('fade',1.-.39*g.life);
    for(let [n,t] of Object.entries(g.mats))drawMesh((g.skin||B.skin)+'_'+n,t)
   }
   gpu.depthMask(true);gpu.disable(gpu.BLEND);gpu.colorMask(true,true,true,true);f1('echo',0);
  }
  for(let a of actorList){
   let fade=a.fade||0;
   if(rain&&a!==P&&rain.t<.916){
    // Keep the close camera clear of frozen enemies and their held gear.
    if(rain.t<.546)continue;
    fade=max(fade,1-smooth((rain.t-.546)/.37))
   }
   if(fade>=1)continue;
   f1('wardrobe',a===P?(quest?.look||hunt?.owner?.look||0):0);
   if(a===P&&quest?.jades?.length&&a.mats.foreL)drawMesh('bracelet',chain(a.mats.foreL,move(0,-.24,0)));
   f1('hit',a.hit||0);f1('fade',fade);
   for(let [n,t] of Object.entries(a.mats))if(a===P&&n==='cape')Mantle.draw();else drawMesh(a.skin+'_'+n,t)
  }
  if(rain&&!depth&&mir>0){
   f1('actor',2);f1('fade',0);f1('hit',0);rainMesh()
  }
  gpu.bindVertexArray(null)
 }
 function screen(){gpu.drawArrays(gpu.TRIANGLES,0,3)}
 if(!lightweight){target(shadowRT);gpu.clear(gpu.DEPTH_BUFFER_BIT);geometry(lightM,1,true)}
 const coverage=floorCoverage(area,p,fov);
 for(let mir of lightweight||!coverage?[1]:[-1,1]){
  target(mir<0?reflectRT:mainRT);
  if(mir<0)cropFloor(reflectRT,coverage+(airState[0]>.01?.084:.026));
  gpu.clear(gpu.DEPTH_BUFFER_BIT);
  gpu.disable(gpu.DEPTH_TEST);use('sky');common(mir);screen();
  let m=mir<0?mat(VP,[1,0,0,0,0,-1,0,0,0,0,1,0,0,2*y0,0,1]):VP;
  geometry(m,mir)
  if(mir<0)gpu.disable(gpu.SCISSOR_TEST);
 }
 if(coverage){
 cropFloor(mainRT,coverage);
 use('floor');common();
 f1('groundStyle',!landscape()?0:[16,18,23,24,28,31].includes(zone)?1:[25,26,27,29].includes(zone)?2:[20,21,22,30].includes(zone)?3:0);matrix('vp',VP);bind('refl',reflectRT.c,2);bind('depthMap',shadowRT.z,1);
 f3('heroPos',actorList[0].pos);f3('foePos',actorList[1].pos);f3('signalPos',[signal[0],0,signal[1]]);f2('warning',signal[2],signal[3]);screen();
 gpu.disable(gpu.SCISSOR_TEST)
 }
 fxcount=0;if(reel?.stage)insertEffects();else {if(mode!=='photo'||lens.people)effects();weatherFX();if((mode==='play'||mode==='photo'&&lens.people)&&typeof flourishDraw==='function')flourishDraw()}gpu.colorMask(true,true,true,false);
 gpu.enable(gpu.BLEND);gpu.depthMask(false);gpu.blendFunc(gpu.SRC_ALPHA,gpu.ONE);
 use('fx');matrix('vp',VP);gpu.bindVertexArray(fxvao);gpu.bindBuffer(gpu.ARRAY_BUFFER,fxbuf);
 gpu.bufferData(gpu.ARRAY_BUFFER,fxdata.subarray(0,fxcount),gpu.DYNAMIC_DRAW);gpu.drawArrays(gpu.TRIANGLES,0,fxcount/10);
 gpu.bindVertexArray(null);SunShafts.particles(common);
 gpu.disable(gpu.BLEND);gpu.depthMask(true);gpu.disable(gpu.DEPTH_TEST);
 gpu.colorMask(true,true,true,true);use('blur');target(blurA);bind('source',mainRT.c);f2('axis',1.2/blurA.w,0);f1('bright',1);screen();
 target(blurB);bind('source',blurA.c);f2('axis',0,1.2/blurA.h);f1('bright',0);screen();
 SunShafts.integrate(common,screen);
 target(edgeTarget());use('post');f1('simple',+lightweight);SunShafts.composite(lamps);bind('source',mainRT.c);bind('glow',blurB.c,1);f1('hurt',hurt);f1('flash',inkPulse===2?0:flash*effectStrength());f1('shadeOut',shadeOut);
 f1('artStyle',artStyle);
 bind('sceneZ',mainRT.z,2);bind('hazeMap',noiseTex,3);
 f3('mistEye',p);f3('mistF',camF);f3('mistR',mul(camRight,fov*aspect));f3('mistU',mul(camUp,fov));
 f4('mistInfo',[elapsed,P.pos[1],mode==='panorama'?.04:[.37,1,1.51][mistLevel],quality]);
 f2('month',...palette);
 function projectUV(pt){
  const depth=dot(sub(pt,camera.p),camF);
  if(depth<=.055)return null;
  let xyz=xf(VP,...pt);
  return [.5+.5*xyz[0]/depth,.5+.5*xyz[1]/depth]
 }
 let cue=[0,0,-1],foe=warningFoe();
 if(goldCue(foe)&&!covered(foe)){
  let uv=projectUV(foe.heart)||[dot(sub(foe.pos,P.pos),camRight)>0?.9:.1,.43];
  if(uv){
   let age=min(parryWindow(),foe.wind)-(foe.wind-foe.t);
   cue=[clamp(uv[0],.1,.9),clamp(uv[1],.17,.86),max(0,age)]
  }
 }
 let rBlur=[.5,.5,0],cFlash=[.5,.5,-1];
 if(typeof camRig!=='undefined'&&camRig.active){
  let uv=projectUV(camRig.impactPos)||[.5,.5];
  if(camRig.blurAmp>.001)rBlur=[uv[0],uv[1],camRig.blurAmp];
  if(inkPulse!==2&&camRig.flashAge>=0)cFlash=[uv[0],uv[1],camRig.flashAge];
 }
 if(rain){
  let r=rain.t;
  rBlur=[.5,.52,.84*smooth((r-1.51)/.15)*(1-smooth((r-1.845)/.17))+.46*(1-smooth(abs(r-DROP)/.21))]
 }
 f3('bloomCut',[rain?rain.t:-1,inkPulse===2?0:subtleInk?.165:1,DROP]);
 if(mode==='photo'){rBlur[2]=0;cFlash[2]=-1;cue[2]=-1}
 rBlur[2]*=blurPower;
 f3('lensFilm',[lens?.style||0,lens?.exposure||1,+(mode==='photo')]);f3('crossCue',cue);f3('radialBlur',rBlur);f3('clashFlash',cFlash);f1('screenRatio',aspect);f1('focusDistance',mode==='photo'&&lens.aperture?lens.dist:reel?.stage?.focus||0);
 f1('focusAperture',mode==='photo'?lens.aperture:1);screen();
 if(edgeRT){target(null);use('cut');bind('plate',edgeRT.c);screen()}
 if(mode==='photo')fieldGuideFrame()
}

