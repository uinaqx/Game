shader_type sky;
#include "res://world/marine_sky.gdshaderinc"
void sky(){
	vec3 horizon=vec3(.467,.551,.545);
	vec3 upper=vec3(.102,.174,.201);
	if(AT_CUBEMAP_PASS) COLOR=mix(horizon,upper,max(0.,EYEDIR.y));
	else COLOR=coastal_sky(EYEDIR,horizon,upper,normalize(vec3(.51,.21,-1.)),
			vec3(.723,.49,.36),.72,.0,.0,.0);
}
