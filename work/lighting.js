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

// Alternative lighting model for the same meshes. Keep the two paths in the
// existing programs so a style change never recompiles shaders or rebuilds a
// render target. All material lighting is evaluated before display encoding.
const NaturalLight=(()=>{
 const sky=`
 vec3 naturalSky(vec3 rayDir,vec2 diskUV,float radius){
  float up=sat(rayDir.y),night=weather.z,rain=weather.x;
  vec3 sunDir=normalize(lightAxis);
  float viewSun=sat(dot(rayDir,sunDir));
  float halo=pow(viewSun,8.);
  vec3 warm=mix(vec3(1.,.771,.486),vec3(.781,.895,1.),season.x);
  warm=mix(warm,vec3(1.,.551,.329),season.y);
  vec3 horizon=paper();
  vec3 zenith=mix(vec3(.116,.299,.501),vec3(.149,.266,.416),season.x);
  zenith=mix(zenith,vec3(.209,.172,.317),season.y);
  zenith=mix(zenith,vec3(.014,.039,.091),night);
  vec3 sky=mix(horizon,zenith,pow(up,.556));
  sky+=warm*(.147*halo+.626*pow(viewSun,104.))*(1.-night);
  sky=mix(sky,sky*vec3(.63,.76,.85),rain*.61);
  // Mottled lunar maria behind the cloud deck, with a warm atmospheric limb.
  float moonR=radius/.101;
  if(moonR<1.035){
   float relief=fb(diskUV*45.+vec2(21.,-7.));
   float z=sqrt(max(0.,1.-moonR*moonR));
   float facing=sat(z*.71+dot(diskUV,vec2(4.9,3.5)));
   vec3 moon=mix(vec3(.824,.237,.117),vec3(1.,.738,.472),facing);
   moon=mix(moon,vec3(.789,.865,.946)*(.646+.418*facing),night);
   moon*=.742+.411*smoothstep(.265,.641,relief);
   moon+=vec3(1.,.691,.294)*(.17+.38*weather.w)*(1.-night);
   sky=mix(sky,moon,(.86+.1*night)*(1.-smoothstep(.983,1.012,moonR)));
  }
  sky+=mix(vec3(.914,.358,.093),vec3(.386,.672,1.),night)*(.177*exp(-10.*abs(moonR-1.))+.137*exp(-abs(moonR-1.)));
  // Two advected scales, sampled along the viewing ray so cloud silhouettes
  // stay put in the reflected sky and during camera motion.
  vec2 p=rayDir.xz/(.077+up)*1.85+vec2(-.008,.003)*time;
  float low=fb(p),billow=fb(p*2.147+vec2(.013*time,3.6));
  float density=low*.681+billow*.319+rain*.095;
  float cover=smoothstep(.334,.655,density)*smoothstep(.001,.098,up);
  float rim=1.-smoothstep(.415,.68,density);
  vec3 cloud=mix(vec3(.276,.354,.462),vec3(.903,.894,.868),.234+.564*rim+.202*billow);
  cloud+=warm*(.158+.74*halo)*rim;
  cloud=mix(cloud,cloud*vec3(.249,.312,.463),night);
  cloud=mix(cloud,cloud*.771,rain);
  sky=mix(sky,cloud,cover);
  sky+=warm*(.1*halo+.641*pow(viewSun,247.)+1.1*smoothstep(.99962,.99991,viewSun))*(1.-night)*(1.-.847*cover);
  sky=mix(sky,horizon*.84,smoothstep(.007,.47,-rayDir.y));
  return mix(sky,vec3(.711,.221,.164),tint*.24);
 }`;
 const material=`
 // A compact GGX distribution, Schlick Fresnel and correlated visibility.
 // Use the same light direction as the shadow pass, including when shafts
 // are disabled. The clear sky also lights the unshadowed upper hemisphere.
 vec3 sunVector(){
  return normalize(strength>0.?lightAxis:vec3(14.1,22.5,-22.2));
 }
 vec3 sunFlux(float lightBoost){
  vec3 tint=mix(vec3(1.,.798,.592),vec3(.736,.848,1.),season.x);
  tint=mix(tint,vec3(1.,.517,.359),season.y*.91);
  tint=mix(tint,vec3(1.,.66,.39),weather.w*.63);
  tint=mix(tint,vec3(.421,.614,.933),weather.z);
  return tint*(1.-.47*weather.x)*(1.-.433*weather.z)*(1.65+.97*lightBoost);
 }
 vec3 skyBounce(float up){
  vec3 top=mix(vec3(.406,.613,.877),vec3(.514,.437,.751),season.y*.85);
  top=mix(top,vec3(.183,.322,.562),weather.z);
  vec3 bottom=mix(vec3(.234,.173,.139),vec3(.074,.117,.146),weather.z);
  return mix(bottom,top,sat(.524+.476*up));
 }
 float pow5(float a){float a2=a*a;return a2*a2*a;}
 vec3 ggx(vec3 nrm,vec3 v,vec3 l,vec3 f0,float rough){
  float nl=sat(dot(nrm,l)),nv=sat(dot(nrm,v));
  vec3 H=normalize(v+l+vec3(.00001));
  float nh=sat(dot(nrm,H)),vh=sat(dot(v,H));
  vec3 F=f0+(1.-f0)*pow5(1.-vh);
  float a=rough*rough,aa=a*a;
  float d=nh*nh*(aa-1.)+1.;
  float vis=.5/max(.001,nv*(nl*(1.-a)+a)+nl*(nv*(1.-a)+a));
  return F*(nl*aa*vis/max(.000012,d*d*PI));
 }
 // Filmic shoulder and a soft toe. The same response across rock, cloth and
 // water avoids hard white clipping on small moving metal highlights.
 vec3 encodeLight(vec3 radiance){
  vec3 x=max(vec3(0.),radiance);
  return sqrt(clamp((x*(2.17*x+.214))/(x*(2.11*x+1.37)+.34),0.,1.));
 }`;
 const surface=`
 vec3 naturalSurface(vec3 V,vec3 N,float shadow){
  if(kind==2)return C*1.34+vec3(.113,.051,.012);
  bool metal=kind==1;
  bool thin=kind==4||kind==5;
  bool cloth=kind==7||kind==8||kind==9||(kind==3&&C.r>C.b*1.425&&C.g<.302);
  float actorMask=step(.5,actor);
  // Use object space on articulated parts so the grain follows the armour.
  float distanceFade=1.-smoothstep(7.,32.,length(P-eye));
  vec2 uv=actor>.5?grainUV:P.xz+P.y*vec2(.654,-.801);
  vec3 detail=vec3(0.);
  if(distanceFade>.001&&simple<.5&&mirror>0.){
   float scale=actor>.5?96.:9.;
   detail=(textureLod(noiseMap,uv*(scale/256.),0.).rgb-.5)*distanceFade;
   detail.xy+=.37*(textureLod(noiseMap,uv*(3.4*scale/256.),0.).xy-.5)*distanceFade;
  }
  vec3 base=C;
  float rough=.667,metallic=.0;
  if(kind==0){
   float hue=dot(C,vec3(.26,.595,.145));
   base=mix(C,vec3(hue),.379)*1.19+vec3(.045,.04,.036);
   // Soft mineral streaks break up large flat stretches of old masonry.
   if(actor<.5){
    vec3 sediment=textureLod(noiseMap,uv*vec2(.622,1.174)/256.,0.).rgb;
    base*=.737+.37*sediment.r+.14*sediment.g+.22*detail.r;
    base*=mix(vec3(1.),vec3(.721,.805,.639),smoothstep(.56,.92,sediment.b)*sat(N.y+.21));
   }
   rough=.81;
  }else if(metal){
   float bronze=smoothstep(.034,.234,C.r-C.b);
   base=mix(C*1.06+vec3(.053,.06,.073),C*vec3(1.16,1.083,.867),bronze);
   rough=.337+.089*bronze+.127*detail.r;metallic=.916;
  }else if(thin){
   if(kind==4){
    base=mix(C*vec3(.922,1.23,1.1),vec3(.411,.593,.684)+.377*C.g,season.x);
    base=mix(base,vec3(.88,.312,.281)*(.39+.69*C.r),season.y*.695);
   }else base*=vec3(.782,.871,.683);
   rough=.568;
  }else if(kind==6){
   float flow=n(P.xz*2.54+vec2(0.,P.y*.28+time*.968));
   base=mix(vec3(.071,.251,.302),vec3(.768,.929,.904),smoothstep(.397,.788,flow));rough=.252;
  }else if(cloth){
   if(wardrobe>.5&&actor>.5&&C.r>C.b*1.39&&C.g<.359){
    vec3 dye=wardrobe<1.5?vec3(.889,.844,.743):wardrobe<2.5?vec3(.051,.594,.537):wardrobe<3.5?vec3(.417,.195,.59):vec3(.953,.648,.217);
    base=dye*clamp(.143+1.35*C.r,.374,1.17);
   }
   base*=1.+.135*detail.y;rough=.826;
  }
  rough=mix(rough,max(.244,rough*.61),weather.x*(.58+.29*N.y));
  vec3 nrm=normalize(N+vec3(detail.x,detail.y,detail.z)*(.042+.087*rough));
  vec3 L=sunVector(),R=reflect(-V,nrm);
  float nl=dot(nrm,L),nv=sat(dot(nrm,V));
  float windowLight=strength>0.?aperture(openings(P))*strength:0.;
  vec3 direct=sunFlux(windowLight)*shadow;
  vec3 albedo=base*base;
  vec3 f0=mix(vec3(.034),albedo,metallic);
  vec3 diffuse=albedo*(1.-metallic);
  vec3 radiance=diffuse*(skyBounce(nrm.y)*(.767+.24*actorMask)+direct*sat(nl));
  // Approximate the broad environment lobe from reflected elevation.
  vec3 horizon=mix(vec3(.728,.568,.369),vec3(.18,.263,.417),weather.z);
  vec3 env=skyBounce(R.y)*.84+horizon*(.32+.51*(1.-rough))*smoothstep(-.45,.18,R.y)*(1.-smoothstep(.18,.781,R.y));
  if(metal){
   // Broad reflections of the horizon and the sun stay stable even when
   // individual specular highlights on a moving pauldron are sub-pixel.
   float skyline=1.-smoothstep(.042,.116+.377*rough,abs(R.y-.086));
   float glint=pow(sat(dot(R,L)),15.);
   env+=horizon*skyline*(1.17-.77*rough)+direct*glint*.65;
   vec3 toward=lamp.xyz-P;
   float d2=dot(toward,toward);
   float pool=abs(lamp.w)*max(0.,9.4/(d2+2.)-.064);
   if(pool>.001){
    vec3 lampDir=toward*inversesqrt(max(d2,.001));
    radiance+=lampColor()*pool*ggx(nrm,V,lampDir,f0,rough+.111);
    env+=lampColor()*pool*pow(sat(dot(R,lampDir)),9.);
   }
  }
  vec3 spec=f0+(1.-f0)*pow5(1.-nv);
  radiance+=env*spec*(1.-.78*rough);
  radiance+=ggx(nrm,V,L,f0,rough)*direct;
  if(thin||cloth)radiance+=albedo*direct*sat(-nl)*(thin?.543:.235);
  if(cloth)radiance+=skyBounce(nrm.y)*base*(.042+.348*pow5(1.-nv));
  if(strength>0.)radiance+=lanternLight(P,nrm)*(.054+.74*albedo);
  return encodeLight(radiance);
 }`;
 const paving=`
 vec3 naturalPaving(vec3 p,vec3 v,vec3 reflection,float metal,float grain,float puddle,vec2 warp,
                    float seam,float patina,float sh,float aa,float h,float b){
  bool wood=groundStyle>.5&&groundStyle<1.5;
  bool pool=groundStyle>1.5&&groundStyle<2.5;
  vec2 q=p.xz-isle.xz;
  vec3 vein=textureLod(noiseMap,q*vec2(.77,1.34)/256.,0.).rgb;
  float pores=grain-.5;
  float wet=sat(smoothstep(.037,.947,puddle)*.759+weather.x*.373+(pool?.329:.0));
  vec3 stone=pool?vec3(.159,.387,.35):vec3(.349,.384,.409);
  if(wood){
   float rings=n(q*vec2(.711,19.41)+vein.r*1.61);
   stone=vec3(.409,.264,.176)*(.726+.478*rings);
  }else{
   float veinLine=1.-smoothstep(.016,.08+aa,abs(vein.r+.14*pores+.151*vein.b-.47));
   stone+=vec3(.093,.079,.072)*veinLine*(.351+.649*grain);
   stone*=.843+.242*vein.g+.18*pores;
  }
  stone*=.838+.314*patina+.33*pores;
  float seamMask=smoothstep(.003,.021+aa*.77,seam+.006*pores);
  float bevel=1.-smoothstep(.0,.033+aa,abs(seam-.032));
  float brass=sat(metal*(.92+.21*vein.b));
  vec3 base=mix(stone*(.998-.184*wet),vec3(.819,.593,.28)*(.804+.327*grain),brass);
  float rough=mix(mix(.794,.269,wet),.376,brass);
  vec3 nrm=normalize(vec3(rough*pores*.32+.061*warp.x,1.,.086*warp.y+.137*(vein.b-.5)*rough));
  vec3 L=sunVector();float grazing=pow5(1.-sat(dot(-v,nrm)));
  float beam=strength>0.?aperture(openings(p))*strength:0.;
  vec3 direct=sunFlux(beam)*sh;
  vec3 linearColor=base*base;
  vec3 spec=mix(vec3(.034),linearColor,brass*.927);
  vec3 radiance=linearColor*(.74*skyBounce(1.)+direct*sat(dot(L,nrm)))*(1.-brass*.65);
  radiance+=ggx(nrm,-v,L,spec,rough)*direct;
  float visibility=(.571+.429*seamMask+.109*bevel)*(1.-.659*max(exp(-3.11*h*h),exp(-2.21*b*b)));
  radiance*=visibility;
  vec3 reflected=reflection*reflection;
  vec3 reflectance=(spec+(1.-spec)*grazing)*(.318+.704*wet+.372*brass);
  radiance+=reflected*reflectance*visibility;
  if(strength>0.){
   radiance+=lanternLight(p,nrm)*(.071+.833*linearColor);
   vec3 toLamp=lamp.xyz-p;
   float path=sat(dot(reflect(v,nrm),normalize(toLamp)));
   radiance+=lampColor()*abs(lamp.w)*pow(path,14.+wet*19.)*(.41+1.22*wet)*min(1.,5./(1.+length(toLamp)));
  }
  return encodeLight(radiance);
 }`;
 return {sky,material,surface,paving};
})();

// The exported Blender meshes are triangle lists with face normals. Weld only
// matching corners of the character parts and cinematic props for natural
// shading. Keep every original position, hard edge and material seam intact.
// The regular VAO points at the original faces until the style is switched.
const NaturalNormals=(()=>{
 let flat,smoothBuffer,normals,active=false;
 function prepare(data,source){
  active=false;flat=source;smoothBuffer=null;
  const view=new DataView(data.buffer,data.byteOffset,data.byteLength);
  const raw=new Int8Array(data.buffer,data.byteOffset,data.byteLength);
  normals=new Int8Array(data.byteLength/20*3);
  for(let i=12,k=0;i<raw.length;i+=20){
   normals[k++]=raw[i];normals[k++]=raw[i+1];normals[k++]=raw[i+2]
  }
  const parts=Object.entries(meshes).filter(([id,m])=>m.parent||/_body$|^(civ_|fg_|film|shoalfish$|leviathan$|crane$)/.test(id));
  const maxSize=Math.max(...parts.map(([,m])=>m.n));
  const head=new Int32Array(1<<Math.ceil(Math.log2(maxSize))),link=new Int32Array(maxSize);
  const key=new Int32Array(maxSize);
  for(const [,m] of parts){
   const mask=(1<<Math.ceil(Math.log2(m.n)))-1;
   head.fill(-1,0,mask+1);
   const offset=m.start*20;
   for(let j=0,a=offset;j<m.n;j++,a+=20){
    // Hash the original float bits. Exact comparisons below also merge ±0.
    const h=Math.imul(view.getInt32(a,true),73739)^Math.imul(view.getInt32(a+4,true),193939)^view.getInt32(a+8,true);
    const k=(h^((h&0x7fffffff)>>>15))&mask;
    key[j]=k;link[j]=head[k];head[k]=j
   }
   for(let j=0,a=offset;j<m.n;j++,a+=20){
    const nx=raw[a+12],ny=raw[a+13],nz=raw[a+14];
    let x=nx,y=ny,z=nz;
    for(let i=head[key[j]];i>=0;i=link[i]){
     if(i===j)continue;
     const b=offset+i*20;
     if(raw[a+19]!==raw[b+19]||view.getFloat32(a,true)!==view.getFloat32(b,true)||
        view.getFloat32(a+4,true)!==view.getFloat32(b+4,true)||view.getFloat32(a+8,true)!==view.getFloat32(b+8,true))continue;
     const u=raw[b+12],v=raw[b+13],w=raw[b+14];
     if(nx*u+ny*v+nz*w<8400)continue;
     x+=u;y+=v;z+=w
    }
    if(x===nx&&y===ny&&z===nz)continue;
    const scale=127/Math.sqrt(x*x+y*y+z*z),k=(m.start+j)*3;
    normals[k]=Math.round(x*scale);normals[k+1]=Math.round(y*scale);normals[k+2]=Math.round(z*scale)
   }
  }
 }
 function select(){
  const useSmooth=artStyle===1;
  if(active===useSmooth)return;
  gpu.bindVertexArray(geo);
  if(useSmooth&&!smoothBuffer){
   smoothBuffer=gpu.createBuffer();gpu.bindBuffer(gpu.ARRAY_BUFFER,smoothBuffer);
   gpu.bufferData(gpu.ARRAY_BUFFER,normals,gpu.STATIC_DRAW);
   normals=null
  }else gpu.bindBuffer(gpu.ARRAY_BUFFER,useSmooth?smoothBuffer:flat);
  gpu.vertexAttribPointer(1,3,gpu.BYTE,true,useSmooth?3:20,useSmooth?0:12);
  gpu.bindVertexArray(null);active=useSmooth
 }
 return {prepare,select};
})();
