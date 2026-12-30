shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform bool safe;

void fragment() {
	float r=length((UV-.5)*2.);
	float w=clamp(fwidth(r),.014,.106);
	float ring=abs(r-.716);
	float core=1.-smoothstep(.043,.043+w,ring);
	float backing=1.-smoothstep(.096,.096+w,ring);
	float spot=1.-smoothstep(.07,.07+w,r);
	vec3 ink=vec3(.035,.086,.105);
	vec3 light=safe?vec3(.533,.89,.811):vec3(1.,.741,.376);
	vec3 pigment=mix(ink,light,max(core,spot));
	if(!OUTPUT_IS_SRGB)pigment=pow(pigment,vec3(2.2));
	ALBEDO=pigment;
	ALPHA=.925*max(spot,backing);
}
