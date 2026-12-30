shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;

uniform int quality;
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
	vec2 cloud=v.xz/(.184+max(.01,v.y));
	// Two scales of coastal stratus. The low sun diffuses through the
	// moving cover. Even the opening in the cloud has a restrained peak.
	vec2 weather=texture(grit,cloud*vec2(.071,.124)+vec2(clock*.00047,.0)).gb;
	vec2 wisp=texture(grit,cloud*vec2(.239,.425)+weather*.067+vec2(clock*.001,.0)).rb;
	float cover=.56*weather.r+.24*weather.g+.20*wisp.r;
	if(quality>=2){
		vec2 roll=texture(grit,cloud*vec2(.373,.782)+wisp*.079+vec2(clock*.0016,.0)).rb;
		cover+=.197*(roll.x-.5);
		if(quality==3)cover+=.072*(texture(grit,cloud*vec2(.863,1.74)+roll*.091).g-.5);
	}
	float veil=smoothstep(.29,.69,cover);
	float band=exp(-abs(v.y-.135)*3.);
	vec3 col=mix(vec3(.866,.849,.808),vec3(.237,.362,.513),dip);
	vec3 overcast=mix(vec3(.587,.633,.692),vec3(.135,.183,.289),dip);
	col=mix(col,overcast,.18+.71*veil);
	float halo=exp(-d*1.833);
	col+=vec3(.249,.221,.153)*band*halo;
	col+=vec3(.312,.278,.187)*exp(-d*5.67)*(.94-.54*veil);
	float rim=1.-smoothstep(.019,.112,abs(cover-.427));
	col+=vec3(.11,.11,.12)*(wisp.y-.51)*band;
	col+=vec3(.172,.152,.131)*rim*halo;
	col=mix(col,vec3(1.,.966,.856),(.81-.69*veil)*(1.-smoothstep(.018,.049,d)));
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
