shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, shadows_disabled;

uniform sampler2D mask_atlas : repeat_disable, filter_linear_mipmap;
varying vec4 surface;

void vertex(){
	surface=INSTANCE_CUSTOM;
}

void fragment(){
	if(surface.a>2.5){
		// Contact shadows share the quad buffer but need no texture fetches.
		vec2 delta=UV*2.-1.;
		ALBEDO=vec3(.013,.02,.029);
		ALPHA=surface.r*(1.-smoothstep(.13,.97,length(delta)));
	}else{
		// Atlas rows five and six hold coverage and chipped-edge values.
		vec2 coord=(vec2(floor(surface.a+.5),4.)*128.+4.5+UV*119.)/vec2(512.,768.);
		float coverage=texture(mask_atlas,coord).r;
		float edge=texture(mask_atlas,coord+vec2(.0,1./6.)).r;
		vec3 rim=mix(vec3(.82,.87,.88),surface.rgb,.35);
		if(surface.a>.5)rim=surface.a>1.5?vec3(.71,.88,.95):mix(vec3(.73,.71,.65),surface.rgb,.39);
		ALBEDO=mix(vec3(.026,.035,.043),rim,edge);
		ALPHA=coverage*.97;
	}
}
