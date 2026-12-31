shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// One transparent sheet for sea fog, the light cones and the cold lunar
// aureole. Directions are shared between both windows of the split view.
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform float clock;
varying flat float mode;
varying float depth;
varying vec3 point;

void vertex(){
	mode=floor(COLOR.a*255.+.5);
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	if(mode>49.5 && mode<50.5)VERTEX+=eye;
	point=VERTEX;
	depth=distance(eye,VERTEX);
}

void fragment(){
	vec2 r=UV*2.-1.;
	float d=dot(r,r);
	float light=0.;
	if(mode<15.){
		vec2 p=vec2((point.x+point.z)*.017,point.y*.032);
		p+=vec2(clock*.018,-clock*.0043);
		float v=texture(weave,p).g+.38*(texture(weave,p*2.4+vec2(.0,clock*.03)).b-.5);
		float edge=1.-smoothstep(.0,1.,d);
		light=.132*edge*edge*smoothstep(.18,.77,v);
	}else if(mode<25.){
		// Wide, softly clipped sodium halation around the harbour floods.
		float spread=1.-smoothstep(.0,1.,d);
		light=spread*(.36/(1.+24.*d)+.184/(1.+r.y*r.y*1121.+d*4.));
	}else if(mode<35.){
		float width=.127+.68*UV.y;
		float f=r.x/width;
		float v=texture(weave,point.xy*.08+vec2(.044*clock,.013*clock)).r-.5;
		light=(.122+v*.059)*(1.-smoothstep(.0,1.,f*f))*pow(1.-UV.y,1.4);
		light*=smoothstep(.0,.023,UV.y)*smoothstep(.52,5.,depth);
	}else if(mode<45.){
		float rate=fract(.376*clock);
		float blink=1.-smoothstep(.01,.12,abs(rate-.15));
		light=(1.-smoothstep(.0,1.,d))*(.21+.88*blink)/(1.+37.*d);
	}else if(mode<55.){
		// An inertial point at infinity, with a soft bank of thin cloud.
		vec2 p=r*vec2(.85,1.47)+vec2(clock*.0032,.0);
		float v=texture(weave,p).g;
		float disk=1.-smoothstep(.016,.017,d);
		float crater=texture(weave,p*3.47).b;
		float cloud=1.-.69*smoothstep(.46,.82,v);
		float glow=.276/(1.+23.*d);
		light=(glow*(1.-smoothstep(.0,1.,d))+disk*(.664+.235*crater))*cloud;
	}else{
		float h=1.-UV.y;
		vec2 p=point.xy*.037-vec2(.041,.19)*clock;
		float a=texture(weave,p).g+.53*(texture(weave,p*1.79).b-.5);
		float w=abs(r.x-.42*h)/(.061+.731*h);
		light=.20*smoothstep(.32,.72,a)*smoothstep(.0,.09,h)*(1.-smoothstep(.21,1.,w))*(1.-h);
	}
	ALBEDO=COLOR.rgb;
	ALPHA=light;
}
