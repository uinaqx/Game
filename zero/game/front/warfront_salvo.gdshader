shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled, depth_draw_never;

// One analytically curved strip plus source flash, incandescent head and
// core. Endpoint, arc and phase stay identical for both split cameras.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 haze;
uniform float fog;
varying flat vec3 tint;
varying flat float kind;
varying flat float part;
varying float alpha;
varying vec2 strand;

void vertex(){
	vec3 start=MODEL_MATRIX[3].xyz;
	vec3 path=INSTANCE_CUSTOM.xyz;
	float age=INSTANCE_CUSTOM.w;
	float head=clamp(age,.0,1.);
	float arc=length(MODEL_MATRIX[0].xyz);
	float width=length(MODEL_MATRIX[1].xyz);
	int type=int(length(MODEL_MATRIX[2].xyz)+.5);
	kind=float(type);
	bool round=type<3;
	bool cruise=type==3;
	bool jet=type==5;
	if(jet)arc=-arc;
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	part=UV2.x;
	bool line=part<.5;
	float u=head;
	float side=UV.y;
	float length_m=length(path);
	float radius=width;
	vec2 offset=vec2(.0);
	alpha=1.;
	tint=type==2?vec3(.43,1.06,.98):vec3(1.34,.51,.134);
	if(line){
		float reach=round?.215:jet?1.:cruise?.93:.56;
		u=mix(clamp(age-reach,.0,1.),head,UV.x);
		if(round){
			alpha=.36+.64*UV.x;
			radius*=.49+.61*UV.x;
		}else{
			float decay=clamp((age-u)/reach,.0,1.);
			alpha=(1.-decay)*(.77-.37*decay);
			radius*=.66+decay*2.74;
			if(jet)alpha*=.83;
		}
	}else if(part<1.5){
		radius*=round?1.7:jet?2.7:9.7;
		offset=UV*radius;
		alpha=jet?.58:.83*(1.-smoothstep(.98,1.02,age));
	}else if(part<2.5){
		u=.0;
		radius*=round?4.1:11.5;
		offset=UV*radius;
		alpha=jet?.0:1.-smoothstep(.02,round?.31:.13,age);
	}else{
		u=clamp(age-(1.-UV.x)*min(.16,6./max(length_m,1.)),.0,1.);
		radius*=.26+.59*UV.x;
		alpha=jet?.0:UV.x*(1.-smoothstep(1.,1.04,age));
	}
	vec3 p=start+path*u;
	p.y+=4.*arc*u*(1.-u);
	vec3 tangent=path+vec3(.0,4.*arc*(1.-2.*u),.0);
	vec3 across=cross(tangent,eye-p);
	vec3 center=p;
	if(line||part>2.5){
		if(line&&!round&&!jet){
			// Persistent exhaust detaches and blows off the spent trail.
			float lag=age-u;
			center+=vec3(1.85,.57,-.61)*lag*lag;
			center.y+=.29*sin(u*21.+start.x)*lag;
		}
		center+=side*radius*across/max(length(across),.001);
		strand=vec2(u*length_m*.053,side);
	}else{
		center+=right*offset.x+up*offset.y;
		strand=UV;
	}
	float d=distance(eye,p);
	tint=mix(tint,haze,1.-exp(-d*fog*.34));
	if(alpha<.001)center=p;
	VERTEX=(VIEW_MATRIX*vec4(center,1.)).xyz;
}

void fragment(){
	vec3 shade=tint;
	float a=alpha;
	if(part<.5||part>2.5){
		float profile=max(.0,1.-strand.y*strand.y);
		if(part<.5&&kind>2.5){
			vec2 uv=vec2(strand.x,strand.y*.223);
			vec3 roll=texture(grain,uv).rgb-.5;
			float smoke=profile+.76*roll.g+.34*roll.b;
			a*=profile*smoothstep(.0,.7,smoke);
			shade=mix(vec3(.66,.654,.66),vec3(1.,.986,.919),clamp(smoke,.0,1.));
		}else{
			a*=profile;
			shade+=vec3(.15,.36,.39)*profile*profile;
		}
	}else{
		float r=dot(strand,strand);
		float core=1.-smoothstep(.0,.068,r);
		float glow=pow(max(.0,1.-r),3.);
		float star=1.-smoothstep(.0,.042,abs(strand.y));
		shade+=vec3(.34,.62,.79)*core;
		a*=min(1.,core+.73*glow+.67*star*(1.-r));
	}
	ALBEDO=shade;
	ALPHA=max(.0,a);
}
