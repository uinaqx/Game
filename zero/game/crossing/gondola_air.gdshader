shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float clock;
uniform sampler2D vapor:repeat_enable,filter_linear_mipmap;
varying float phase;
void vertex(){
	phase=VERTEX.x*.48;
}
void fragment() {
	vec2 q=UV2*2.-1.;
	float gain=max(.0,1.-dot(q,q));
	float l=pow(gain,3.)*.21;
	if(UV.x>2.5){
		// Backlit spray in the air volume below a louvre or a work lamp.
		// The ceiling is the narrow end. Geometry clips it against pipes,
		// the traveling cage and the ship under repair.
		float depth=1.-UV2.y;
		float width=.219+.716*depth;
		vec2 wave=texture(vapor,vec2(q.x*.31+phase*.014+clock*.009,depth*.33-clock*.019)).gb;
		float cut=1.-smoothstep(.04,width,abs(q.x)+(wave.y-.5)*.106);
		float flare=step(3.5,UV.x);
		float fog=(.059+.011*flare)*(.744+.28*wave.x);
		l=fog*cut*smoothstep(.0,.122,depth)*(1.-smoothstep(.142,.989,depth));
	}else if(UV.x>1.5) {
		float h=clamp(UV2.y,.0,1.);
		float t=clock*.221;
		float drift=sin(t*4.+h*4.2+phase)*h*.29;
		vec2 wave=texture(vapor,UV2*vec2(.44,.7)+vec2(phase,-t)).rg;
		float flow=abs(q.x+drift+(wave.r-.55)*.66*h);
		float spread=1.-smoothstep(.0,.055+h*.91,flow);
		float plume=spread*(1.-smoothstep(.03,.98,h))*smoothstep(.0,.07,h);
		l=plume*clamp(wave.g*.79-.042,.0,.599)*(.72+.22*sin(phase+clock*1.33));
	}else if(UV.x>.5)l*=.29;
	else l+=.19*pow(gain,24.);
	vec3 tint=COLOR.rgb;
	if(!OUTPUT_IS_SRGB)tint=pow(tint,vec3(2.2));
	ALBEDO=tint;
	ALPHA=l*.86;
}
