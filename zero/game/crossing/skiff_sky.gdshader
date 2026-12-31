shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;

#include "res://world/marine_sky.gdshaderinc"
uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
uniform float clock=0.;
varying vec3 ray;
void vertex(){
	ray=VERTEX;
	POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	POSITION.z=POSITION.w*CLIP_SPACE_FAR*.99999;
}
float block(float x){return fract((x*.1711+.461)*fract(x*.245+.191)*101.37);}
void fragment(){
	vec3 v=normalize(ray);
	vec3 sun=normalize(vec3(.339,.223,-.929));
	float d=length(v-sun);
	float dip=sqrt(max(0.,v.y));
	float band=exp(-abs(v.y-.135)*3.);
	float halo=exp(-d*1.833);
	vec3 col=coastal_sky(v,vec3(.876,.835,.742),vec3(.183,.317,.462),
		sun,vec3(.96,.865,.726),.43,clock*.00092,1.,.0);
	// A broken double ridgeline, with a distant coastal city below it.
	// This is the horizon only. The working docks and towers have parallax.
	float ridge=.048+texture(grit,vec2(v.x*.119,v.z*.08)).b*.086;
	ridge+=.027*cos(v.x*14.71)+.014*sin(v.x*38.31)+.006*sin(v.x*152.53);
	float coast=texture(grit,vec2(v.x*.88,v.z*.55)).r-.5;
	ridge+=.021*coast;
	vec3 mist=vec3(.557,.623,.716)+vec3(.214,.173,.119)*band*halo;
	float hills=1.-smoothstep(ridge-.003,ridge,v.y);
	col=mix(col,mix(mist,vec3(.273,.337,.424),.33+dip*.64),hills*.83);
	float nearer=.042+.019*cos(27.92*v.x)+.013*sin(49.13*v.x)+.003*cos(v.x*111.);
	col=mix(col,mix(mist,vec3(.239,.302,.398),.648),1.-smoothstep(nearer-.003,nearer,v.y));
	float angle=atan(v.x,-v.z);
	float skyline_x=angle*46.+sin(angle*19.)*.66;
	float block_id=floor(skyline_x);
	float noise=block(block_id);
	float slot=fract(skyline_x);
	float height=.012+.036*noise+.063*pow(noise,9.);
	height+=.008*step(abs(slot-.5),.231)*step(.574,noise);
	height+=.014*step(abs(slot-.5),.044)*step(.934,noise);
	float skyline=1.-smoothstep(height-.0011,height+.0011,v.y);
	vec3 city=mix(vec3(.274,.273,.314),vec3(.45,.448,.466),block(block_id+.59));
	city+=vec3(.363,.308,.174)*step(.88,block(block_id*3.+floor(v.y*214.)))*step(.55,fract(slot*4.))*.421;
	col=mix(col,city,.523*skyline);
	float horizon=1.-smoothstep(-.016,.081,v.y);
	col=mix(col,mist,horizon*.76);
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
}
