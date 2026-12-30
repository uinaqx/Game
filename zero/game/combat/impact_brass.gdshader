shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying float heat;
varying float cool;
varying vec2 hull;
void vertex(){
	// Straight-walled cases retain the open neck and extractor groove.
	if(INSTANCE_CUSTOM.x>.5 && VERTEX.z<-.019){
		VERTEX.xy*=1.352;
	}
	heat=INSTANCE_CUSTOM.y;
	cool=INSTANCE_CUSTOM.z;
	hull=vec2(INSTANCE_CUSTOM.w,VERTEX.z);
}

void fragment(){
	float edge=pow(1.-max(.0,dot(VIEW,normalize(NORMAL))),2.);
	vec3 brass=vec3(.93,.68,.31)*UV.x;
	// Ribbed red polymer above the rolled brass base of a spent shell.
	float plastic=step(.5,hull.x)*(1.-step(.012,hull.y));
	brass=mix(brass,vec3(.78,.053,.028)*UV.x*(.91+.09*cos(2100.*hull.y)),plastic);
	ALBEDO=brass;
	ROUGHNESS=.295+plastic*.26;
	METALLIC=.63*(1.-plastic);
	SPECULAR=.64;
	float stripe=pow(max(.0,dot(normalize(NORMAL),normalize(vec3(-.41,.38,.83)))),20.);
	EMISSION=brass*(.43+.28*edge+heat*.22+stripe*.68)*(1.-cool*.52);
}
