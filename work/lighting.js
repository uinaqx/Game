// Light-space cloud transmission, shadow sampling, and participating media.
// Coordinates in the aperture plane are ground metres. A point and all points
// towards the light above it sample the same opening, independent of the eye.
const SunShafts=(()=>{
 const slope=[.96,-.69],axis=[slope[0],1,slope[1]];
 const gains=[0,.57,1,1.47];
 let cloud,compare,air;
 function buildCloud(){
  const size=768,rate=size/48,data=new Uint8Array(size*size*4);
  // Each break has a bright core, a feathered border and smaller gaps.
  // Wrap both axes so there is no edge in the light field when travelling.
  function gap(x,z,w,h,tilt,power){
   const dz=Math.ceil(1.7*h*rate),dx=Math.ceil((1.65*w+1.7*h*Math.abs(tilt))*rate);
   const a=Math.round((x+24)*rate),b=Math.round((z+24)*rate);
   for(let j=-dz;j<=dz;j++){
    let y=j/(rate*h),off=4*((b+j+size)%size)*size;
    let shift=tilt*j+.057*rate*Math.sin(.16*j+x)+.081*rate*Math.sin(.28*j+z);
    for(let i=-dx;i<=dx;i++){
     let u=(i-shift)/(rate*w),r=u*u+y*y;
     if(r>2.7)continue;
     const k=off+4*((a+i+size)%size);
     data[k]=Math.max(data[k],Math.round(255*power*Math.exp(-3.6*r*r)));
     data[k+1]=Math.max(data[k+1],Math.round(255*power*Math.exp(-1.52*r)));
    }
   }
  }
  function group(x,z,w,h,tilt,power){
   gap(x,z,w,h,tilt,power);
   gap(x+w*1.26,z-.15,w*.29,h*.91,tilt,power*.8);
   gap(x+w*1.83,z+.12,w*.15,h*.88,tilt,power*.61);
   gap(x-w*1.27,z+.38,w*.51,h*.63,tilt,power*.48);
  }
  // The first three pools fall across the shrine threshold, trees and paving.
  group(-2.53,-4.45,1.07,3.66,-.113,1);
  group(-9.54,-.78,1.67,3.4,.37,.95);
  group(3.16,1.46,.84,2.69,-.41,.94);
  group(.14,6.54,.61,1.17,-.13,.67);
  group(8.59,-8.6,1.96,4.76,-.54,.89);
  group(-15.08,-12.78,1.17,4.4,.24,.88);
  group(.9,-17.78,1.06,3.37,.15,.82);
  let seed=883;
  const rnd=()=>((seed=Math.imul(seed,1664525)+1013904223)>>>0)/4294967296;
  for(let i=0;i<51;i++){
   let x=rnd()*48-24,z=rnd()*48-24;
   if(Math.abs(x)<13&&z<9&&z>-18)continue;
   group(x,z,.47+rnd()*1.52,1.27+rnd()*3.65,rnd()*1.38-.69,.53+.47*rnd())
  }
  for(let i=0;i<110;i++){
   let x=rnd()*48-24,z=rnd()*48-24;
   gap(x,z,.132+rnd()*.462,1.23+rnd()*1.92,rnd()*.88-.44,.24+rnd()*.33)
  }
  return tex(size,size,data);
 }
 function init(){
  cloud=buildCloud();
  compare=gpu.createSampler();
  for(let k of [gpu.TEXTURE_MIN_FILTER,gpu.TEXTURE_MAG_FILTER])gpu.samplerParameteri(compare,k,gpu.LINEAR);
  for(let k of [gpu.TEXTURE_WRAP_S,gpu.TEXTURE_WRAP_T])gpu.samplerParameteri(compare,k,gpu.CLAMP_TO_EDGE);
  gpu.samplerParameteri(compare,gpu.TEXTURE_COMPARE_MODE,gpu.COMPARE_REF_TO_TEXTURE);
  gpu.samplerParameteri(compare,gpu.TEXTURE_COMPARE_FUNC,gpu.LEQUAL);
  gpu.bindSampler(4,compare);
  compile('air',quadVS,shared+lighting+volume);
  compile('motes',shared+motesVS,shared+lighting+motesFS);
 }
 function resizeAir(w,h){
  if(air){gpu.deleteFramebuffer(air.fb);gpu.deleteTexture(air.c)}
  const ratio=[.32,.414,.5][quality];
  air=rt(max(1,Math.ceil(w*ratio)),max(1,Math.ceil(h*ratio)),false);
 }
 // Quantize only the shadow projection. The cloud layer never follows the player.
 function shadowMatrix(w){
  const wide=!!isVista(),radius=wide?139:23.5,plane=wide?208:76;
  let centre=wide?plus(camera.p,mul(camF,105)):P.pos;
  const f=norm(mul(axis,-1)),r=norm(cross(f,[0,1,0])),u=cross(r,f);
  let m=view(centre,f,r,u),k=w/(2*radius);
  m[12]=Math.round(m[12]*k)/k;m[13]=Math.round(m[13]*k)/k;
  return mat([1/radius,0,0,0,0,1/radius,0,0,0,0,-1/plane,0,0,0,0,1],m)
 }
 function localLights(){
  let lamp=[0,0,0,0],bounce=[0,0,0,0],heat=0;
  if(beamLevel&&mode!=='panorama'){
   if(landscape()){
    for(let i=0;i<lands.length;i++){
     let type=lands[i][6],fire=type==='fire'||type==='gate';
     if(!fire&&(!['relic','flask','cache'].includes(type)||quest?.taken.includes(i)))continue;
     let pt=fire?camp(i):loot(i),d=rangeXZ(P.pos,pt);
     if(d>=24)continue;
     const pulsate=1+.052*sin(5.6*elapsed)+.027*sin(12.71*elapsed+i);
     lamp=[pt[0],pt[1]+1.24,pt[2],(fire?1:-.64)*(1-smooth((d-13)/11))*pulsate];
     break
    }
   }
   if(inkPulse!==2&&typeof camRig!=='undefined'&&camRig.flashAge>=0&&camRig.flashAge<.54){
    heat=(subtleInk?.52:1)*exp(-camRig.flashAge*8.2);
    bounce=[...camRig.impactPos,heat];
   }
  }
  return {lamp,bounce}
 }
 function set(maps,lights){
  f1('strength',gains[beamLevel]*(1-.47*skyGrade[2]));
  f3('lightAxis',axis);
  let o=landscape()?lands[0]:[0,0,0];
  f2('cloudOrigin',o[0]-slope[0]*o[1],o[2]-slope[1]*o[1]);
  f4('lamp',lights.lamp);f4('bounce',lights.bounce);
  if(maps){bind('shadowPCF',shadowRT.z,4);bind('cloudMap',cloud,5)}
 }
 function integrate(common,screen){
  if(!beamLevel)return;
  target(air);use('air');common();
  bind('sceneZ',mainRT.z,2);
  f1('ground',P.pos[1]);f1('fogScale',[.37,1,1.51][mistLevel]);
  gpu.uniform1i(loc('steps'),[16,32,48][quality]);
  screen()
 }
 function particles(common){
  if(!beamLevel||mode==='panorama')return;
  use('motes');common();matrix('vp',VP);
  f1('pixelScale',H/(2*camera.fov));
  gpu.drawArrays(gpu.POINTS,0,[1080,2370,3460][quality])
 }
 function composite(lights){
  bind('scattering',air.c,6);f1('strength',gains[beamLevel]*(1-.47*skyGrade[2]));f1('aerial',+!!isVista());
  f3('lightAxis',axis);f3('emberTint',lights.lamp[3]<0?[.19,.78,1]:[1,.527,.129])
 }
 const lighting=`
 uniform highp sampler2DShadow shadowPCF;
 uniform highp sampler2D cloudMap;
 uniform mat4 lightM;
 uniform float strength;
 uniform vec3 lightAxis;
 uniform vec2 cloudOrigin;
 uniform vec4 lamp,bounce;
 vec3 daylight(){
  return mix(mix(vec3(1.,.765,.385),vec3(.59,.867,1.),season.x),vec3(1.,.51,.294),season.y);
 }
 vec3 lampColor(){return lamp.w<0.?vec3(.19,.78,1.):vec3(1.,.433,.086);}
 vec3 lightCoord(vec3 p){return (lightM*vec4(p,1.)).xyz*.5+.5;}
 float edgeFade(vec3 o){
  vec3 e=abs(2.*o-1.);
  return 1.-smoothstep(.854,.998,max(max(e.x,e.y),e.z));
 }
 // Gradual transition to unshadowed distant haze outside the local depth map.
 float visibleLight(vec3 s){
  float border=edgeFade(s);
  if(border<=0.)return 1.;
  return mix(1.,textureLod(shadowPCF,s-vec3(0.,0.,.00013),0.),border);
 }
 float surfaceLight(vec3 p,vec3 normal){
  float slope=1.-abs(dot(normal,normalize(lightAxis)));
  vec3 s=lightCoord(p+normal*(.018+.029*slope)*(1.+4.*highView));
  float border=edgeFade(s);
  if(border<=0.)return 1.;
  s.z-=(.00014+(.00031+.00048*slope)*slope)*(1.+1.7*highView);
  vec2 k=vec2(1.42,.489)/float(textureSize(shadowPCF,0).x);
  float t=textureLod(shadowPCF,s,0.)*.28;
  t+=.18*(textureLod(shadowPCF,s+vec3(k,0.),0.)+textureLod(shadowPCF,s-vec3(k,0.),0.));
  k=vec2(-k.y,k.x);
  t+=.18*(textureLod(shadowPCF,s+vec3(k,0.),0.)+textureLod(shadowPCF,s-vec3(k,0.),0.));
  return mix(1.,t,border);
 }
 vec2 openings(vec3 p){
  vec2 q=p.xz-p.y*lightAxis.xz-cloudOrigin;
  vec2 wind=vec2(.81*sin(time*.18)+.39*sin(time*.327),.65*sin(time*.23));
  vec2 eddy=textureLod(noiseMap,(q*.421+time*vec2(.19,-.113))/256.,0.).gb;
  q+=wind+.386*(eddy-.5);
  vec2 f=textureLod(cloudMap,q/48.+.5,0.).rg;
  return f*(.693+.55*eddy.r);
 }
 float aperture(vec2 f){return .82*f.x+.62*f.y;}
 vec3 lanternLight(vec3 p,vec3 normal){
  vec3 d=lamp.xyz-p;float r2=dot(d,d);
  float falloff=abs(lamp.w)*max(0.,4.6/(r2+1.44)-.073);
  vec3 local=lampColor()*falloff*(.135+.91*max(0.,dot(normal,d)*inversesqrt(.01+r2)));
  vec3 fire=bounce.xyz-p;
  local+=vec3(1.,.592,.18)*bounce.w*3.5/(dot(fire,fire)+1.);
  return local;
 }
 `;
 // Stable, gently advected particles. GPU depth testing hides individual
 // motes behind the scene. Light-space visibility extinguishes them in shade.
 const motesVS=`
 uniform mat4 vp;
 uniform float pixelScale;
 out vec3 worldPoint;
 out float intensity;
 void main(){
  float j=float(gl_VertexID)+.37;
  vec3 seed=vec3(hash(vec2(j,1.7)),hash(vec2(6.22,j)),hash(vec2(j,j*3.731)));
  vec3 box=vec3(35.,17.,35.);
  vec3 x=seed*box+vec3(.119,-.048,.037)*time;
  float a=time*(.43+.27*seed.x)+j;
  x+=vec3(.246*cos(a),.133*sin(a*1.317),.166*cos(a*.854));
  vec3 diff=mod(x-eye+.5*box,box)-.5*box;
  vec3 p=eye+diff;
  float dist=length(diff);
  float fade=smoothstep(1.06,3.85,dist)*(1.-smoothstep(12.3,17.5,dist))*(1.-smoothstep(6.,8.45,abs(diff.y)));
  worldPoint=p;
  intensity=fade*(.61+.38*sin(a*3.17));
  gl_Position=vp*vec4(p,1.);
  gl_PointSize=clamp(pixelScale*(.077+.073*seed.z)/max(dist,1.),2.,18.);
 }
 `,motesFS=`
 in vec3 worldPoint;
 in float intensity;
 out vec4 frag;
 void main(){
  vec2 coord=gl_PointCoord*2.-1.;float d=dot(coord,coord);
  vec3 p=worldPoint;
  float fire=abs(lamp.w)*exp(-.31*dot(p-lamp.xyz,p-lamp.xyz));
  float lit=visibleLight(lightCoord(p))*aperture(openings(p));
  float energy=intensity*(.55+.45*strength);
  vec3 c=mix(daylight(),vec3(1.),.41)*lit+lampColor()*fire;
  frag=vec4(c,energy*(1.57*exp(-26.*d)+.24*exp(-4.75*d)));
 }
 `;
 const volume=`
 uniform highp sampler2D sceneZ;
 uniform float ground,fogScale;
 uniform int steps;
 in vec2 uv;out vec4 frag;
 void main(){
  vec3 dir=ray(uv);
  float z=texture(sceneZ,uv).x;
  float dist=(.055*920.)/(max(.055,920.-z*(920.-.055))*max(.01,dot(dir,fw)));
  float farD=mix(48.,169.,highView);
  float reach=min(dist,farD);
  float jitter=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))));
  float start=mix(1.07,9.,highView);
  float ds=max(0.,reach-start)/float(steps);
  float x=start+ds*jitter;
  vec3 l0=lightCoord(eye),ld=(lightM*vec4(dir,0.)).xyz*.5;
  vec2 wind=vec2(-.184,.066)*time;
  float lit=0.,mist=0.,fires=0.;
  for(int i=0;i<48;i++){
   if(i>=steps)break;
   vec3 p=eye+dir*x;
   float h=p.y-ground;
   vec2 st=p.xz*.285+wind+h*vec2(-.43,.114);
   vec3 grain=textureLod(noiseMap,(st+.5)/256.,0.).rgb;
   float puff=grain.r+.33*textureLod(noiseMap,(st.yx*3.34+wind*.9+h*.97+.5)/256.,0.).r;
   float base=h-.34-.97*(puff-.54);
   float low=exp(-max(0.,base)*max(.66,2.06-puff))*(.162+1.35*smoothstep(.44,1.177,puff));
   float d=x/farD;
   float density=(.715+.56*grain.g+.31*low)*smoothstep(.024,.12,d)*(1.-smoothstep(.53,1.,d));
   float visibility=visibleLight(l0+x*ld);
   float gap=aperture(openings(p));
   float dL=ds*exp(-1.67*d);
   lit+=visibility*(gap+.013)*density*dL;
   mist+=(.78*low+.038)*smoothstep(3.67,10.58,x)*ds;
   vec3 toLamp=p-lamp.xyz;
   fires+=abs(lamp.w)*ds*exp(-.56*dot(toLamp,toLamp))*(.45+.89*grain.b);
   x+=ds;
  }
  float mu=max(0.,dot(dir,normalize(lightAxis)));
  float phase=.88+.66*mu*mu+1.77*pow(mu,13.);
  lit*=phase*mix(.156,.021,highView)*mix(.81,1.13,min(fogScale*.75,1.));
  // Per-channel optical depths in a bounded format, plus logarithmic depth
  // for the joint bilateral reconstruction in the final pass.
  frag=vec4(sqrt(1.-exp(-lit)),1.-exp(-mist*.049*fogScale*(1.-.965*highView)),
            1.-exp(-fires*.27),log2(1.+reach)/8.);
 }
 `;
 return {init,resizeAir,shadowMatrix,localLights,set,integrate,particles,composite,lighting};
})();
