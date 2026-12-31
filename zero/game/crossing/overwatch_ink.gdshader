shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float heat;
uniform float driver_signal;
uniform float contact;
uniform float blink;
uniform float clock;
uniform bool steady;
uniform bool aircraft=false;
uniform int detail;
varying vec3 face;
varying vec3 wp;
// The material tag is discrete. Perspective-correct interpolation of rounded
// floats used to turn adjacent water pixels into pavement as the plane moved.
varying flat float ink;

void vertex(){
	ink=floor(COLOR.a*255.+.5);
	if(ink==71. && !steady){
		VERTEX.y+=sin(clock*6.+VERTEX.z*4.3)*.031;
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float stripe(float d,float width,float footprint){
	return 1.-smoothstep(width-footprint,width+footprint,abs(d));
}

// A wide, wind-ruffled salt channel. Sample much longer than a pixel and
// keep specular highlights under the optical sensor's white point. No hard
// high-frequency threshold, screen-space reflection or second sea plane.
vec3 channel(vec2 pos,float t,float footprint,out float crest) {
	float u=t*.061;
	vec2 p=pos*vec2(.0052,.024);
	float swell=textureLod(grain,p*.42-vec2(.21,.019)*u,2.).r-.45;
	float line=sin(.128*pos.y+.059*pos.x+swell*1.51+u*3.8);
	vec2 wind=vec2(-.29,.21)*u;
	float lod=clamp(log2(max(1.,footprint*22.)),1.6,5.7);
	float aa=1.-smoothstep(.21,1.3,footprint);
	float rip=textureLod(grain,p+wind+vec2(swell*.24,line*.041),lod).g-.5;
	float flick=detail==0 ? .0 : textureLod(grain,p*vec2(2.3,3.6)+wind*.61+vec2(line*.008,swell*.26),lod+.73).b-.5;
	float wave=rip*.54+flick*.28*aa+.076*line;
	float dock=abs(abs(pos.y+139.)-22.5);
	// The south quay cuts in at the ferry slip. The old outer seawall
	// must stop here or the wake appears as a stripe in the open water.
	float left=pos.y< -341.5 ? -33. : -78.;
	float rim=min(abs(pos.x-left),abs(pos.x-78.));
	float border=min(max(dock,abs(pos.x)-78.),max(rim,22.5-abs(pos.y+139.)));
	border=min(border,max(abs(pos.y+341.5),max(-78.-pos.x,pos.x+33.)));
	border=max(border,-431.5-pos.y);
	float surge=(1.-smoothstep(.0,1.84,border))*(.45+.21*line+.44*rip);
	// Foam under the two stationary rescue launches, disturbed and
	// broken by the same current as the channel surface.
	if(pos.y> -157. && pos.y< -121.) {
		float x=pos.x<0.? -61. : (pos.x<52. ? 35. : 69.);
		vec2 at=pos-vec2(x,-138.+sin(x*.4)*7.8);
		float edge=length(at/vec2(7.5,2.44));
		surge+=max(.0,.59+rip+.21*line)*(1.-smoothstep(.02,.31,abs(edge-1.04)));
	}
	float glint=smoothstep(.025,.25,wave)*.34+.21*smoothstep(.03,.23,flick+wave)*aa;
	crest=clamp(.17+swell*.29+wave*.65+glint*.34+surge*.31,.0,.88);
	vec3 deep=mix(vec3(.041,.147,.171),vec3(.19,.288,.303),.4+swell+.18*line);
	vec3 water=deep+vec3(.062,.131,.156)*wave;
	water+=vec3(.22,.27,.28)*glint+vec3(.24,.31,.3)*surge;
	return water;
}

void fragment(){
	vec3 n=normalize(face);
	vec3 base=COLOR.rgb;
	vec3 view=CAMERA_POSITION_WORLD-wp;
	float d=length(view);
	float time=steady?.0:clock;
	float footprint=max(.01,max(fwidth(wp.x),fwidth(wp.z)));
	vec2 q=wp.xz+wp.y*vec2(.53,.71);
	if(aircraft || contact!=.0)q=UV*.37;
	vec3 film=texture(grain,q*.074).rgb-.5;
	float stone=texture(grain,q*.0184).r-.46;
	float top=clamp(n.y,0.,1.);
	float lift=clamp(wp.y*.067+.33,.2,1.);
	float bright=float(ink==3.);
	float deck=float(ink==60.);
	float sky=float(ink==14.);
	float glass=float(ink==2.);
	float metal=float(ink==17.);
	float sheen=glass*.34+deck*.051+metal*.154;
	float crest=.0;
	float pavement=float(ink==61.);
	float cloud=textureLod(grain,wp.xz*.00112+vec2(-.0016,.00043)*time,1.).r;
	float sunlight=mix(.82,1.12,smoothstep(.28,.7,cloud));
	float haze=smoothstep(4.,118.,-wp.z+CAMERA_POSITION_WORLD.z-84.)*.24;
	if(sky>.5){
		base=channel(wp.xz,time,footprint,crest);
		lift=.82;
		stone=0.;
		film=vec3(.0);
	}
	if(pavement>.5){
		vec2 slab=vec2(5.83,7.78);
		vec2 joints=abs(fract(wp.xz/slab+.5)-.5)*slab;
		float gap=min(joints.x,joints.y);
		float tile=fract(dot(floor(wp.xz/slab),vec2(.3167,.733)))-.5;
		float groove=stripe(gap,.032,footprint*.71);
		vec2 wet_uv=wp.xz*vec2(.028,.052)+.13*vec2(stone,film.r);
		float slick=smoothstep(.433,.789,texture(grain,wet_uv).r+stone*.57);
		base*=.99-.294*groove+.071*tile+.2*stone+.091*film.b;
		base=mix(base,vec3(.294,.36,.39),slick*.47);
		sheen+=slick*.094;
	}
	if(deck>.5){
		// UV is measured across the road, then along the route in metres.
		float x=abs(UV.x);
		float y=UV.y;
		float px=max(.02,fwidth(UV.x)*.63);
		float py=max(.01,fwidth(y)*.57);
		float seam=stripe(abs(fract(y*.05+.5)-.5)*20.,.073,py);
		float lane=abs(x-3.23);
		float tyre=smoothstep(.0,.59,abs(lane-1.11));
		float cut=stripe(x-6.28,.089,px)+stripe(x-6.68,.041,px);
		float dash=stripe(abs(fract(y*.2+.5)-.5)*5.,1.25,py);
		float centre=stripe(x,.094,px)*dash;
		float grit=clamp(.786+stone*.42+film.b*.4,.26,.92);
		base*=.83+tyre*.19+.235*stone+.107*film.r-.38*seam;
		base+=vec3(.09,.073,.06)*smoothstep(6.5,7.03,x);
		base=mix(base,vec3(.84,.817,.704),clamp(cut+centre,.0,1.)*grit);
	}
	if(ink==70.){
		float cycle=steady?.75:.12+.88*smoothstep(.15,.69,sin(clock*8.4+wp.x*.3));
		bright=cycle;
		base+=vec3(.04,.1,.16)*cycle;
	}
	if(ink==71.)base*=.93+film.g*.18;
	if(ink==72.){
		base=mix(base,vec3(1.,.75,.29),driver_signal);
		bright=driver_signal;
	}
	float pr=1.+stone*(.157+.08*deck)+film.g*(.076+.047*deck);
	if(detail>=2 && sky<.5)pr+=.062*(texture(grain,q*.39).g-.46);
	vec3 vis=base*pr;
	float reflectance=dot(vis,vec3(.24,.59,.17));
	vec3 color=vis*vec3(.56,.61,.66)*(.57+.34*top+.19*lift)*sunlight;
	color+=mix(vec3(.91,.85,.75),vec3(.39,.66,.81),glass)*sheen*(.39+.23*film.b+.13*lift);
	color+=bright*base*.96+max(.0,contact)*.149*vec3(.98,.61,.36);
	if(contact<.0)color*=.35;
	color=mix(color,vec3(.96,.517,.21),blink*.92);
	float hot=reflectance*(.28+.12*top)+.045*lift+.026;
	hot+=.162*bright-.074*glass-.046*sky+.054*crest-.028*deck-.06*metal;
	hot+=.032*stone+.03*film.b+contact*(.48+top*.28)+blink*.36;
	if(ink==72.)hot+=.67*driver_signal;
	if(ink==71.)hot=.64;
	hot=clamp(hot,.038,.98);
	vec3 ir=mix(vec3(.018,.044,.064),vec3(.845,.947,.909),pow(hot,.91));
	ir+=vec3(.06,.105,.123)*step(.91,hot);
	if(aircraft){
		vec3 eye=view/max(.001,d);
		float edge=pow(1.-clamp(dot(n,eye),.0,1.),3.);
		color=vis*(.51+.37*top)+vec3(.19,.213,.222)*edge+vec3(.87,.51,.29)*blink;
		ir=color.bgr*.78+vec3(.013,.015,.022);
		haze=.0;
	}
	color=mix(color,vec3(.423,.495,.527),haze);
	EMISSION=mix(color,ir,heat);
	ALBEDO=mix(vis,vec3(.121+.14*top),heat)*(1.-haze)*(.96-.46*sky);
	ROUGHNESS=1.;
}
void light(){
	float directional=max(.0,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT+=ATTENUATION*ALBEDO*LIGHT_COLOR*(.053+.181*directional);
}
