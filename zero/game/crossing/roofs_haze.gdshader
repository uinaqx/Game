shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add,fog_disabled;

uniform sampler2D grit: repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform bool reduced;
varying vec3 anchor;
varying float fade;
varying float kind;

void vertex(){
	anchor=VERTEX;
	float d=length(CAMERA_POSITION_WORLD-anchor);
	kind=UV.x;
	vec2 u=UV2-.5;
	float width=UV.y;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 front=INV_VIEW_MATRIX[2].xyz;
	vec3 offset;
	if(kind<.5){
		offset=right*u.x*width+up*u.y*width*.791+front*.132;
		fade=smoothstep(.83,2.27,d)*(1.-smoothstep(23.,72.,d));
	}else if(kind<1.5){
		float f=UV2.y;
		float drift=(sin(clock*.836+anchor.z)*.281+.661)*f*f;
		offset=right*u.x*width*(.56+f)+vec3(1.54*drift,4.81*f,drift);
		fade=smoothstep(2.02,5.,d)*(1.-smoothstep(15.,38.,d));
		if(reduced)fade=.0;
	}else if(kind<2.5){
		float drop=UV2.y;
		offset=right*u.x*width*(.2+drop*1.38)-vec3(0.,2.756*drop,.0);
		offset+=front*.152;
		fade=smoothstep(1.04,3.22,d)*(1.-smoothstep(16.,43.,d));
	}else if(kind<3.5){
		offset=right*u.x*width+up*u.y*width*.574+front*.181;
		fade=smoothstep(5.,17.,d)*(1.-smoothstep(61.,124.,d));
	}else{
		float rise=UV2.y;
		offset=right*u.x*width*(.21+rise)+vec3(6.6*rise*rise,14.3*rise,1.34*rise);
		fade=1.-smoothstep(40.,106.,d);
		if(reduced)fade=0.;
	}
	VERTEX+=offset;
}

void fragment(){
	vec2 u=UV2-.5;
	vec3 c=mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.3,.6,.1))),.22);
	float glow;
	if(kind<.5){
		float r2=dot(u,u);
		glow=.343*exp(-56.*r2)+.134*exp(-17.*r2)+.51*exp(-414.*r2);
		glow+=.126*exp(-4.3*abs(u.x)-226.*abs(u.y));
	}else if(kind<1.5){
		vec2 suv=vec2(UV2.x*.668,UV2.y*.823-clock*.121);
		float grain=texture(grit,suv+.5*anchor.xz).g;
		float eddy=texture(grit,suv*1.63+.23*anchor.xz-vec2(.0,clock*.041)).g;
		float wind=1.-smoothstep(.0,.49,length(u));
		glow=smoothstep(.216,.839,grain*.594+eddy*.526)*wind*.232;
	}else if(kind<2.5){
		float wind=reduced?.0:clock;
		float vapor=texture(grit,UV2*.481+vec2(.0,.176*wind)+anchor.xz).g;
		glow=exp(-17.7*u.x*u.x-1.97*UV2.y)*(.086+.12*vapor);
		glow*=1.-smoothstep(.799,1.,UV2.y);
	}else if(kind<3.5){
		float r2=dot(u,u);
		glow=.269*exp(-31.5*r2)+.282*exp(-118.*r2);
	}else{
		vec2 puff=UV2*vec2(.67,.96)+anchor.xz-vec2(.034,.129)*clock;
		float swirl=texture(grit,puff).g+texture(grit,puff*1.746).b*.52;
		float plume=1.-smoothstep(.093,.519,abs(u.x+.177*(swirl-.74)));
		glow=.289*plume*smoothstep(.27,1.213,swirl)*(1.-smoothstep(.0,.929,UV2.y));
	}
	if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
	ALBEDO=c;
	ALPHA=glow*fade*COLOR.a;
}
