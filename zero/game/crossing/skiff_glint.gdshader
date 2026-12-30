shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
varying float gain;

void vertex(){
	// Very small camera-facing halos. Their centres stay depth-tested and
	// attached to a luminaire, including under the retracting dayboards.
	vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	float d=length(eye.xyz);
	gain=COLOR.a*(1.-smoothstep(11.,127.,d));
	gain*=smoothstep(.61,3.71,d);
	eye.xy+=UV*UV2;
	eye.z+=.155;
	POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
	float glow=max(0.,1.-length(UV));
	float g=glow*glow;
	// Keep small red navigation lights distinct from the large, diffused
	// fluorescent and sodium lamps lining the channel.
	float red=smoothstep(.49,.698,COLOR.r-COLOR.g);
	vec3 halo=mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.25,.65,.1))),.57*(1.-red));
	ALBEDO=OUTPUT_IS_SRGB?halo:pow(halo,vec3(2.2));
	ALPHA=gain*(.346*g+.559*g*g*g*g);
}
