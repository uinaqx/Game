shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D artwork:source_color, filter_linear_mipmap, repeat_disable;
uniform float panel=0.;
uniform float sec=0.;
varying vec3 mount;
void vertex(){
	mount=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=UV;
	vec2 q=uv*vec2(1024.,576.);
	float falloff=clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 art=texture(artwork,vec2(uv.x,(uv.y+panel)*.5)).rgb;
	if(panel<.5) {
		// The strip in the lower bezel travels in step with this pickup.
		float bar=fract(sec*.26)*607.+53.;
		float delta=bar-q.x;
		float in_view=step(42.,q.x)*step(q.x,664.)*step(182.,q.y)*step(q.y,490.);
		float trail=exp(-abs(delta)*.053);
		float line=1.-smoothstep(.61,2.,abs(delta));
		art+=in_view*(vec3(.17,.49,.43)*line+trail*(vec3(.016,.071,.055)+art*.49));
	}else{
		float t=fract(sec*.84);
		float dist=length(q-vec2(808.,264.));
		float ripple=1.-smoothstep(1.,3.,abs(dist-23.-t*39.));
		art+=vec3(.78,.29,.13)*(ripple*(1.-t)*.81+exp(-dist*.049)*.32);
	}
	// Both displays catch the same two ceiling strips. Keep the highlights
	// subdued in the centre, where the route and traces must stay legible.
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	vec2 hit=mount.xz+ray.xz*clamp((2.39-mount.y)/max(.05,ray.y),0.,6.);
	float edge=abs(abs(hit.x)-.881);
	float lamps=(1.-smoothstep(.031,.14,edge))*(1.-smoothstep(1.8,2.42,abs(hit.y+.30)));
	float perimeter=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
	float glass=1.-smoothstep(.01,.145,perimeter);
	float glare=smoothstep(.09,.26,ray.y)*(.027+.056*glass)*lamps;
	glare+=glass*(.022+.019*(1.-uv.y))+.018*(1.-smoothstep(.0,.008,perimeter));
	float pitch=1.-smoothstep(.41,1.68,fwidth(q.y));
	art*=.97+.042*pitch*sin(q.y*2.42);
	ALBEDO=art*(.61+.413*falloff)+vec3(.61,.89,1.)*(glare+.058*pow(1.-falloff,2.));
}
