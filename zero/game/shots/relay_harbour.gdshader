shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
uniform bool dawn=false;
uniform float clock=0.0;
uniform float level=14.0;
varying vec3 sight;
void vertex(){
	sight=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
float hash(vec2 v){
	vec3 q=fract(v.xyx*vec3(.109,.131,.103));
	q+=dot(q,q.yzx+53.191);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 v){
	vec2 cell=floor(v);
	vec2 f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),mix(hash(cell+vec2(0,1)),hash(cell+vec2(1)),f.x),f.y);
}
void fragment(){
	vec3 d=normalize(sight);
	float h=abs(d.y);
	vec3 sun=normalize(vec3(-.037,.112,-1.));
	float radius=length(d-sun);
	vec3 low=dawn ? vec3(1.,.71,.46) : vec3(.505,.389,.51);
	vec3 high=dawn ? vec3(.298,.425,.612) : vec3(.095,.123,.239);
	vec3 haze=mix(low,high,smoothstep(-.09,.57,h));
	float glow=1./(1.+19.*radius*radius);
	if(dawn)haze+=vec3(.138,.185,.188)*glow;
	vec2 p=d.xy*vec2(4.,21.)+d.zz*vec2(2.,.84)+vec2(.004*clock,0.);
	float cloud=noise2(p)*.73+noise2(p*3.1)*.22+noise2(p*9.5)*.05;
	haze=mix(haze,haze*vec3(.56,.54,.67),smoothstep(.43,.97,cloud)*.71);
	if(dawn){
		haze+=vec3(1.,.843,.58)*(1.-smoothstep(.031,.033,radius));
		haze+=vec3(.49,.417,.33)/(1.+525.*radius*radius);
	}
	vec2 world=d.xz*(level/max(.002,h));
	float swell=noise2(vec2(world.x*.64,world.y*2.27-.44*clock));
	float streak=pow(max(0.,dot(normalize(d.xz),normalize(sun.xz))),78.);
	vec3 sea=mix(dawn?vec3(.24,.345,.40):vec3(.073,.105,.173),low,.235*swell+.24);
	sea+=(dawn?vec3(.85,.55,.24):vec3(.21,.14,.24))*streak*smoothstep(.18,.86,swell);
	vec3 col=mix(sea,haze,smoothstep(-.09,.004,d.y));
	ALBEDO=OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
}
