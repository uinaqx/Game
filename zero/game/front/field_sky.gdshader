shader_type sky;
#include "res://world/marine_sky.gdshaderinc"
uniform vec3 zenith;
uniform vec3 horizon;
uniform vec3 sun_dir;
uniform vec3 sun_color;
uniform float drift;
uniform float cloud_cover;
uniform float flash;
uniform bool floodlit;

void sky(){
	if(AT_CUBEMAP_PASS) COLOR=mix(horizon,zenith,max(0.,EYEDIR.y));
	else COLOR=coastal_sky(EYEDIR,horizon,zenith,sun_dir,sun_color,cloud_cover,drift,floodlit?0.:1.,flash);
}
