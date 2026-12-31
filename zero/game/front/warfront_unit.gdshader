shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sun;
uniform vec3 key;
uniform vec3 haze;
uniform float fog;
varying vec3 paint;
varying vec2 local;
void vertex(){
	local=vec2(VERTEX.x+VERTEX.z*.67,VERTEX.y*.61+VERTEX.z*.067);
	int part=int(COLOR.a*255.+.5);
	if(part==10){
		// Gun slide in trunnion space. The cradle and caisson stay rigid.
		float c=cos(INSTANCE_CUSTOM.y);
		float s=sin(INSTANCE_CUSTOM.y);
		mat2 pitch=mat2(vec2(c,s),vec2(-s,c));
		VERTEX.yz=pitch*(VERTEX.yz+vec2(-2.58,INSTANCE_CUSTOM.x))+vec2(2.58,0.);
		NORMAL.yz=pitch*NORMAL.yz;
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=MODEL_NORMAL_MATRIX*NORMAL;
	vec3 v=CAMERA_POSITION_WORLD-p;
	float d=length(v);
	v/=max(.1,d);
	if(dot(n,v)<0.)n=-n;
	float sunlit=max(.0,dot(n,sun));
	float shine=pow(max(.0,dot(n,normalize(sun+v))),24.);
	float edge=pow(max(.0,1.-dot(n,v)),3.);
	vec3 base=COLOR.rgb*(vec3(.404,.441,.481)+n.y*.17+sunlit*key*.76);
	base+=key*shine*.41+haze*edge*.132;
	if(part==3)base=COLOR.rgb*1.32;
	if(part==4)base=INSTANCE_CUSTOM.z<.5?vec3(.37,.57,.49):vec3(.71,.37,.25);
	if(p.y<-.78)base*=.77;
	paint=mix(base,haze,1.-exp(-fog*max(.0,d-4.)*.96));
}
void fragment(){
	vec3 grit=texture(grain,local*.176).rgb-.5;
	ALBEDO=paint*(1.+.26*grit.g+.19*grit.b);
}
