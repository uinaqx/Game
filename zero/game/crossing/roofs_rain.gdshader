shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float clock;
uniform vec3 eye;
varying float visibility;

void vertex(){
	vec3 seed=VERTEX;
	float gust=1.24+seed.y*.043;
	vec3 center=seed+vec3(gust,-12.9-seed.x*.34,.76)*clock;
	vec3 volume=vec3(23.,15.,23.);
	center=mod(center-eye+volume*.5,volume)-volume*.5;
	float depth=length(center);
	float shine=fract(seed.x*4.308+seed.z*.53);
	visibility=smoothstep(2.,3.92,depth)*(1.-smoothstep(7.,11.48,depth))*(.154+.294*shine);
	vec3 corner=INV_VIEW_MATRIX[0].xyz*(UV2.x-.5)*(.004+.00148*depth);
	VERTEX=eye+center+corner+vec3(.024,-.163,.017)*(UV2.y-.5)*gust;
}
void fragment(){
	ALBEDO=vec3(.744,.718,.72);
	ALPHA=visibility*(.174+.826*UV2.y);
}
