shader_type sky;
#include "res://world/marine_sky.gdshaderinc"
uniform vec3 upper;
uniform vec3 air;
uniform vec3 sun;
uniform vec3 key;
uniform float drift=.0;

void sky(){
	// The light probes only need an analytic ambient term.
	if(AT_CUBEMAP_PASS) COLOR=mix(air,upper,max(0.,EYEDIR.y));
	else {
		float daylight=smoothstep(.27,.55,key.r);
		float rain=1.-smoothstep(.18,.52,air.r);
		COLOR=coastal_sky(EYEDIR,air,upper,normalize(sun),key*1.48,.49+.44*rain,drift,daylight,.0);
	}
}
