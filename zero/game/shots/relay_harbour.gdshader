shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
#include "res://world/marine_sky.gdshaderinc"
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
	vec3 low=dawn ? vec3(1.,.71,.46) : vec3(.505,.389,.51);
	vec3 high=dawn ? vec3(.298,.425,.612) : vec3(.095,.123,.239);
	vec3 source=dawn ? vec3(1.,.851,.629) : vec3(.336,.326,.512);
	vec3 haze=coastal_sky(d,low,high,sun,source,dawn?.38:.56,clock*.001,float(dawn),.0);
	vec2 world=d.xz*(level/max(.002,h));
	float swell=mix(.5,noise2(vec2(world.x*.64,world.y*2.27-.44*clock)),1.-smoothstep(.42,1.86,length(fwidth(world))));
	float streak=pow(max(0.,dot(normalize(d.xz),normalize(sun.xz))),78.);
	vec3 sea=mix(dawn?vec3(.24,.345,.40):vec3(.073,.105,.173),low,.235*swell+.24);
	sea+=(dawn?vec3(.85,.55,.24):vec3(.21,.14,.24))*streak*smoothstep(.18,.86,swell);
	vec3 col=mix(sea,haze,smoothstep(-.09,.004,d.y));
	ALBEDO=OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
}
