shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, fog_disabled, shadows_disabled;

uniform sampler2D stencil : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 fill;
uniform vec3 sun_dir;
uniform vec3 sun_color;
uniform vec3 mist;
uniform float fog;
varying vec3 world;
varying vec3 face;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	float d=length(CAMERA_POSITION_WORLD-world);
	float veil=1.-exp(-fog*max(.0,d-4.)*(.81+.54*smoothstep(49.,161.,d)));
	vec3 tint=COLOR.rgb;
	if(COLOR.a*255.>4.)tint*=.27+fill*.95+sun_color*max(.0,dot(sun_dir,face))*.62;
	ALBEDO=mix(tint,mist,veil);
	ALPHA=smoothstep(.043,.78,texture(stencil,UV,-.38).r);
}
