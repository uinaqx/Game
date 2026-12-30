shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;

uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
uniform float clock;
varying float distance_m;

void vertex(){
	distance_m=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}

void fragment(){
	float progress=UV.y;
	vec2 uv=UV2+UV*vec2(.17,.31)+clock*vec2(.008,.016);
	vec2 drift=texture(grit,uv).rb;
	float center=UV.x+(drift.x-.5)*.298*progress;
	float falloff=1.-smoothstep(.024,.957,abs(center));
	float shaft=falloff*(1.-smoothstep(.0,.99,progress));
	shaft*=smoothstep(.0,.046,progress)*(.614+.48*drift.y);
	shaft*=smoothstep(4.,14.,distance_m)*(1.-smoothstep(33.,98.,distance_m));
	ALBEDO=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ALPHA=COLOR.a*shaft;
}
