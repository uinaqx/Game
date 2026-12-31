shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float heat;
uniform float driver_signal;
uniform float contact;
uniform float blink;
uniform float clock;
uniform bool steady;
uniform int detail;
varying vec3 face;
varying vec3 wp;
varying float ink;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	ink=floor(COLOR.a*255.+.5);
	if(ink>70.5 && ink<71.5 && !steady){
		wp.y+=sin(clock*6.+wp.z*7.)*.037;
		wp.x+=sin(clock*3.+wp.z*4.)*.051;
		VERTEX.y+=sin(clock*6.+wp.z*7.)*.037;
	}
}
void fragment(){
	vec3 n=normalize(face);
	vec3 base=COLOR.rgb;
	vec2 q=wp.xz+wp.y*vec2(.53,.71);
	vec3 film=texture(grain,q*.103).rgb-.5;
	float stone=texture(grain,q*.0245).r-.46;
	float top=clamp(n.y,0.,1.);
	float reflectance=dot(base,vec3(.24,.59,.17));
	float lift=clamp(wp.y*.067+.33,.2,1.);
	float bright=float(ink==3.);
	float deck=float(ink==60.);
	float sky=float(ink==14.);
	float glass=float(ink==2.);
	float metal=float(ink==17.);
	float sheen=glass*.26+deck*.061+metal*.23;
	float crest=0.;
	if(sky>.5){
		float t=steady?0.:clock;
		float sw=wp.z*.46+wp.x*.15;
		vec2 w=wp.xz*vec2(.024,.25)+vec2(.0,t*.112);
		float swell=texture(grain,q*.013+vec2(.074*t,.0)).r;
		float detail2=texture(grain,q*.137+vec2(.0,t*.139)).g;
		float v=texture(grain,w+sin(sw+t*.53)*.08+film.gb*.074).g*.51+swell*.27+detail2*.22;
		crest=smoothstep(.51,.79,v+.089*sin(sw+t*.81)+.093*film.b);
		base=mix(vec3(.091,.232,.261),vec3(.43,.699,.704),crest*.72);
		lift=.75;
	}
	if(ink==70.){
		float cycle=steady?.75:.12+.88*smoothstep(.15,.69,sin(clock*8.4+wp.x*.3));
		bright=cycle;
		base+=vec3(.04,.1,.16)*cycle;
	}
	if(ink==71.)base*=.85+film.g*.29;
	if(ink==72.){
		base=mix(base,vec3(1.,.75,.29),driver_signal);
		bright=driver_signal;
	}
	float pr=1.+stone*(.16+.2*deck)+film.g*(.12+.14*deck);
	if(detail>=2)pr+=.07*(texture(grain,q*.6).g-.46);
	vec3 vis=base*pr;
	vec3 color=vis*vec3(.51,.59,.68)*(.58+.38*top+.2*lift);
	color+=mix(vec3(.91,.84,.71),vec3(.25,.81,1.),glass)*sheen*(.51+.23*film.b+.13*lift);
	color+=bright*base*1.07+contact*.22*vec3(.93,.58,.24);
	color=mix(color,vec3(.96,.517,.21),blink*.92);
	float hot=reflectance*(.29+.14*top)+.054*lift+.036;
	hot+=.11*bright-.09*glass-.05*sky+.115*crest-.028*deck-.06*metal;
	hot+=.035*stone+.033*film.b+contact*(.48+top*.24)+blink*.36;
	if(ink==72.)hot+=.67*driver_signal;
	if(ink==71.)hot=.64;
	hot=clamp(hot,.038,.98);
	vec3 ir=mix(vec3(.018,.044,.064),vec3(.845,.947,.909),pow(hot,.91));
	ir+=vec3(.06,.105,.123)*step(.91,hot);
	EMISSION=mix(color,ir,heat);
	ALBEDO=mix(vis,vec3(.15+.12*top),heat);
	ROUGHNESS=1.;
}
void light(){
	float directional=max(.0,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT+=ATTENUATION*ALBEDO*LIGHT_COLOR*(.07+.145*directional);
}
