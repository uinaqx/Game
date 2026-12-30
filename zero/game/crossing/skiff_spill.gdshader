shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
uniform float clock;
uniform float pressure;
varying float distance_m;
varying float height;
varying float rim;

void vertex(){
	// Anchor each stream in its scupper. Flowing striations accelerate
	// along the same parabolic arc used by the mesh.
	if(UV.y<1.5){
		float fall=UV.y;
		float wave=sin(13.*fall-clock*6.8+VERTEX.z*1.472);
		VERTEX.z+=.081*fall*wave;
		VERTEX.x+=fall*pressure;
	}else{
		float crown=sin(clock*8.37+UV.x*31.4159265);
		VERTEX.y+=(UV.y-2.)*(.236*crown-.179);
		VERTEX.x+=pressure;
	}
	vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	distance_m=length(eye.xyz);
	height=VERTEX.y;
	rim=1.-abs(dot(normalize(eye.xyz),normalize(mat3(MODELVIEW_MATRIX)*NORMAL)));
}
void fragment(){
	vec2 flow=vec2(2.*UV.x,UV.y-clock*.832);
	vec2 drift=texture(grit,flow*vec2(1.,.53)).rg;
	vec3 breakup=texture(grit,flow*vec2(3.,1.88)+drift*.117).rgb;
	float strip=.56*drift.y+.39*breakup.x+.192*breakup.z;
	float lace=smoothstep(.451,.838,strip);
	float spray=1.-smoothstep(.217,1.46,height);
	float fringe=1.;
	if(UV.y>1.5){
		fringe=1.-smoothstep(.146,.923,UV.y-2.+.448*(.512-lace));
		spray+=.346*lace;
	}
	float light=smoothstep(.01,.38,UV.y)*(.153+.617*lace+.131*rim)+.451*spray;
	vec3 color=mix(vec3(.123,.241,.253),vec3(.731,.853,.877),min(1.,light));
	float fog=smoothstep(8.,87.,distance_m);
	color=mix(color,vec3(.242,.284,.327),fog);
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	ALPHA=(.431+.319*lace+.176*spray)*(1.-fog)*fringe;
}
