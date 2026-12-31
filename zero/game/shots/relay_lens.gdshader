shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec2 film;
void vertex(){ film=VERTEX.xy*1000.; }
float grain(vec2 n){
	vec3 p=fract(n.xyx*vec3(.107,.139,.101));
	p+=dot(p,p.yzx+27.499);
	return fract((p.x+p.z)*p.y);
}
float stain(vec2 p){
	vec2 tile=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(tile),grain(tile+vec2(1.,0.)),f.x),mix(grain(tile+vec2(0.,1.)),grain(tile+1.),f.x),f.y);
}
float drop(vec2 p,vec2 r,float spread){
	return 1.-smoothstep(.94,1.04,length(p/r)-spread);
}
void fragment(){
	// Sky stripe and a second internal reflection move with the wrist.
	vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,normalize(NORMAL)),0.)).xyz;
	vec2 p=film;
	float horizon=p.y-.097*p.x+34.*ray.y;
	float sill=1.-smoothstep(1.,3.,abs(horizon-11.));
	vec3 tint=mix(vec3(.025,.069,.123),vec3(.165,.454,.508),smoothstep(-12.,22.,horizon));
	tint+=sill*vec3(.267,.294,.206)+.077*smoothstep(12.,21.,horizon);
	float mud=stain(p*.066);
	float rough=stain(p*.263);
	float fleck=grain(floor(p*2.));
	float edge=.3*(mud-.5)+.25*(rough-.5)+.041*(fleck-.5);
	vec2 q=vec2(p.x+.61*p.y,p.y);
	float blood=drop(q-vec2(23.,7.),vec2(58.,28.),edge);
	blood=max(blood,drop(q-vec2(82.,22.),vec2(27.,17.),edge));
	blood=max(blood,drop(q-vec2(-24.,-9.),vec2(61.,12.),edge));
	blood=max(blood,drop(q-vec2(63.,-14.),vec2(18.,35.),edge));
	blood=max(blood,drop(p-vec2(35.,-28.),vec2(3.1,22.),edge));
	blood=max(blood,drop(p-vec2(-16.,-28.),vec2(1.84,19.),edge));
	vec2 cell=floor(p*.077);
	float seed=grain(cell);
	vec2 speck=fract(p*.077)-vec2(.54,.29+seed*.553);
	blood=max(blood,step(.68,seed)*drop(speck,vec2(.26,.33)*grain(cell*.91),edge));
	float wipe=stain(vec2(p.x*.019,(p.y+.004*p.x*p.x)*.47));
	vec3 rust=mix(vec3(.218,.036,.039),vec3(.631,.082,.043),.515*mud+.235*wipe+.25*rough);
	float thick=mix(.74,1.,smoothstep(.19,.7,wipe));
	tint=mix(tint,rust,blood*thick);
	float dirt=smoothstep(36.,37.5,abs(p.y)+9.*edge+8.*mud-1.9);
	dirt=max(dirt,smoothstep(153.,155.,abs(p.x)+20.*edge+15.*rough));
	tint=mix(tint,vec3(.257,.182,.116)*(.77+.65*rough+.44*fleck),dirt);
	ALBEDO=tint*.46;
	EMISSION=tint*.67;
	METALLIC=.42-.31*blood;
	ROUGHNESS=.29+.2*blood+.26*dirt+.08*rough;
	SPECULAR=.55;
}
