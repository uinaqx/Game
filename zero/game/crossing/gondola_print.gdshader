shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D stencil:repeat_disable,filter_linear_mipmap;
varying float z;
void vertex(){
	z=-(MODEL_MATRIX*vec4(VERTEX,1.)).z;
}
void fragment(){
	float coat=texture(stencil,UV2).r;
	vec3 tint=COLOR.rgb;
	// Lettering sits on its actual host surface, not a 2D annotation.
	float falloff=smoothstep(2.,45.,z);
	vec3 far=vec3(.231,.246,.215);
	vec3 c=mix(tint,far,falloff*.77);
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(2.2));
	ALBEDO=c;
	ALPHA=smoothstep(.14,.76,coat)*.833;
}
