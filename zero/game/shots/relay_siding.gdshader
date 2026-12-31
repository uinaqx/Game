shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform bool dawn=false;
uniform bool distant=false;
uniform bool fine=true;
uniform vec3 contact=vec3(0.,3.,0.);
varying vec3 point;
varying vec3 surface;
void vertex(){
	point=VERTEX;
	surface=NORMAL;
	if(!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
float grain(vec2 q){
	vec3 v=fract(q.xyx*vec3(.1089,.104,.113));
	v+=dot(v,v.yzx+35.824);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	float type=floor(COLOR.a*255.+.5);
	vec3 base=COLOR.rgb;
	vec3 n=normalize(surface);
	if(distant){
		float fog=smoothstep(14.,132.,length(point.xz));
		vec3 tint=dawn ? vec3(.987,.65,.478) : vec3(.49,.427,.533);
		float direct=clamp(dot(n,normalize(vec3(-.82,.29,.3))),0.,1.);
		vec3 color=base*(.566+.51*direct);
		if(type==2. && abs(n.y)<.53){
			vec2 uv=vec2(point.x+point.z,point.y)/vec2(1.15,2.04);
			vec2 tile=fract(uv);
			float light=step(.56,grain(floor(uv)+floor(point.z)));
			float mask=step(.16,tile.x)*step(tile.x,.82)*step(.24,tile.y)*step(tile.y,.62);
			color+=mask*light*(dawn?vec3(.32,.155,.047):mix(vec3(.31,.57,.69),vec3(.83,.53,.226),grain(floor(uv))));
		}
		if(type==3.)color=base*1.27;
		EMISSION=mix(color,tint,(dawn?.15:.035)+fog*(dawn?.606:.59));
		ALBEDO=vec3(0.);
		SPECULAR=0.;
	}else if(type==3.){
		ALBEDO=vec3(0.);
		EMISSION=base*1.36;
	}else{
		vec3 r=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,normalize(NORMAL)),0.)).xyz;
		float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
		vec2 p=point.xy+point.z*vec2(.533,.869);
		float scratch=0.;
		if(fine){
			float coverage=1.-smoothstep(.001,.007,length(fwidth(p)));
			scratch=(grain(floor(p*vec2(31.,1911.)))-.5)*coverage;
			base*=1.+.16*scratch+.074*(grain(floor(p*211.))-.5)*coverage;
		}
		float gloss=type==1. ? 1. : .32;
		float port=1.-smoothstep(.037,.183,abs(r.y+.22*r.x-.024*scratch-.34));
		float lamp=1.-smoothstep(.016,.114,abs(r.x-r.y*.33+.61));
		vec3 amber=dawn?vec3(.75,.47,.135):vec3(.468,.194,.094);
		vec3 sheen=vec3(.174,.29,.39)*(.71*port+.29)*(.33+rim)+amber*lamp;
		float shade=1.;
		if(type==1.)shade=.34+.66*smoothstep(.01,.086,length((point-contact)*vec3(1.,1.44,1.)));
		ALBEDO=base*shade;
		ROUGHNESS=.72-.36*gloss+.07*scratch;
		METALLIC=.14+.39*gloss;
		SPECULAR=.32+.13*gloss;
		EMISSION=(sheen*gloss*.55+base*.107)*shade;
	}
}
