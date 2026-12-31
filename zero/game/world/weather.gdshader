shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
uniform bool fine_light=false;
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform float clock=0.;
uniform float movement=1.;
uniform float flow=1.;
varying flat float style;
varying flat float phase;
varying flat float seed;
varying float fade;

void vertex(){
	style=floor(COLOR.a*255.+.5);
	vec3 camera=INV_VIEW_MATRIX[3].xyz;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 wp=VERTEX;
	vec2 s=UV*2.-1.;
	float r=UV2.x;
	seed=UV2.y;
	float t=clock*movement;
	float d=length(wp-camera);
	COLOR.rgb=mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.3,.6,.1))),.45);
	fade=smoothstep(.38,2.1,d);
	phase=fract(seed+t*(1.054+seed*.247));
	if(style<.5){
		wp+=right*s.x*r+up*s.y*r*.827;
		fade*=1.-smoothstep(24.,57.,d);
	}else if(style<1.5){
		// The origin is the point where each drop meets the deck. Ring cards
		// share that point, speed and seed so their birth matches the impact.
		fade*=movement*(1.-smoothstep(16.,31.,d));
		wp+=vec3(-.968,9.1,-.38)*(1.-phase);
		wp+=right*(s.x*r)+vec3(.017,-.177,.006)*s.y*(.62+seed);
	}else if(style<2.5){
		phase=min(1.,phase*2.36);
		wp+=vec3(s.x,0.,s.y)*r*(.19+.99*phase);
		fade*=movement*(1.-phase)*(1.-smoothstep(8.,17.,d));
	}else if(style<3.5){
		wp+=vec3(.366*cos(seed*10.+t*.538),.688*sin(seed*21.+t*.692),.274*sin(seed+t*.157));
		wp+=(right*s.x+up*s.y)*r;
		fade*=movement*(1.-smoothstep(5.,14.,d));
	}else{
		fade*=flow;
		phase=fract(t*.142+seed);
		wp+=vec3(1.379*phase,phase*4.157,.418*sin(seed*8.34+t*.486));
		wp+=(right*s.x+up*s.y)*r*(.497+1.21*phase);
		fade*=smoothstep(-.08,.16,phase)*(1.-smoothstep(.35,.97,phase));
	}
	// Collapse whole quads before rasterization once their contribution
	// is zero. Per-vertex taper on rain must come after this decision.
	VERTEX=fade>.0?wp:VERTEX;
	// Rain on the descending stairs finishes at its own deck height.
	if(style>.5&&style<1.5)fade*=smoothstep(.0,.29,(1.-phase)*9.1-.177*s.y*(.62+seed));
}

void fragment(){
	vec2 p=UV*2.-1.;
	float sq=dot(p,p);
	float s=max(.0,1.-sq);
	float shape=s*s;
	float intensity=.0;
	if(style<.5){
		float bar=sq+p.y*p.y*37.;
		float core=.234/(1.+23.*sq)+.156/(1.+4.7*bar);
		intensity=shape*(core+.037)*.797;
		if(fine_light){
			// Soft falloff around a narrow luminous tube, without raising
			// the black point of the wall behind the whole sprite.
			intensity=shape*(core*.81+.056/(1.+6.*sq)+.074/(1.+89.*bar));
		}
	}else if(style<1.5){
		intensity=.355*shape*(.64+.58*seed);
		if(fine_light)intensity*=.66+.59*smoothstep(-.93,.84,p.y);
	}else if(style<2.5){
		float ridge=sq-.47+.063*sin(p.x*9.+p.y*4.+seed*24.);
		float ring=1.-smoothstep(.021,.211,abs(ridge));
		float crest=sin(p.y*8.+seed*47.+phase*4.);
		intensity=.231*ring*(.48+.51*crest*crest);
		if(fine_light){
			float wake=1.-smoothstep(.011,.073,abs(ridge+.238));
			intensity+=wake*.139*phase;
		}
	}else if(style<3.5){
		intensity=.32*shape;
	}else{
		vec2 drift=vec2(seed+.36*phase,-.171*phase);
		float vapor=texture(weave,UV*.43+drift).g;
		if(fine_light){
			float eddy=texture(weave,UV*.786-drift.yx+vapor*.048).g;
			vapor=mix(vapor,eddy,.42);
		}
		intensity=.096*shape*smoothstep(.11,.82,vapor);
	}
	ALBEDO=COLOR.rgb;
	ALPHA=intensity*fade;
}
