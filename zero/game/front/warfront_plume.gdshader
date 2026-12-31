shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sun;
uniform vec3 haze;
uniform float fog;
uniform float gale;
uniform float clock;
uniform float wind;
uniform int detail;
uniform bool steady;

varying flat vec4 state; // channel, age, random phase, near/far fade
varying flat vec4 light; // projected key, air, fuel
varying flat float material_id;
varying vec2 shape;

float hash(float a){
	return fract(sin(a*53.183)*3179.37);
}

void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	float unit=length(MODEL_MATRIX[0].xyz);
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	float age=(clock-INSTANCE_CUSTOM.x)*INSTANCE_CUSTOM.w;
	float kind=INSTANCE_CUSTOM.y;
	float seed=INSTANCE_CUSTOM.z;
	int role=int(UV2.x+.5);
	float phase=UV2.y;
	float r=hash(phase+seed);
	float s=hash(r+1.57);
	float a=phase*6.283185+seed*32.;
	vec3 dir=vec3(cos(a),0.,sin(a));
	vec3 flow=vec3(gale,0.,-.235);
	float alpha=1.;
	vec2 extent=vec2(1.);
	float t=age;
	float heat=0.;
	float angle=0.;
	vec3 offset=vec3(0.);
	bool spray=kind>5.5;
	bool armor=abs(kind-2.)<.5;
	bool chip=abs(kind-5.)<.5;
	bool gas=abs(kind-3.)<.5;
	// Draw the burning oil and detached cinders together with the
	// plume. Packets begin vertically, then shear into the offshore wind.
	if(role==0){
		t=fract(phase+seed+wind*(.166+.026*seed));
		float turn=8.71*t+6.28*r;
		float settle=smoothstep(.0,.44,t);
		offset.y=t*(14.7+8.75*seed);
		offset+=flow*t*(2.+t*(6.+12.*hash(seed))+1.93*sin(turn*.78));
		offset+=dir*(.28+1.51*t);
		offset.z+=t*2.81*cos(turn);
		extent=vec2(.94+t*(4.24+2.17*r+1.28*seed))*(.93+.13*sin(turn));
		angle=r*6.28+sin(turn)*.43;
		alpha=(1.-smoothstep(.55,1.,t))*smoothstep(.0,.069,t);
		alpha*=smoothstep(.0,.55,age-4.37*t+.39)*(.86+.14*s);
		heat=(1.-settle)*(1.-settle)*.89;
	}else if(role==1){
		t=fract(phase+wind*(1.47+.095*seed));
		offset=dir*(.63*(1.-t))+flow*t*(.51+.45*r);
		offset.y=.119+t*(1.64+r);
		extent=vec2(.51+r*.31,1.06+r*.45)*(1.-.45*t);
		angle=-.22*sin(a)*t;
		alpha=(1.-smoothstep(.36,1.,t))*smoothstep(.0,.15,t)*smoothstep(.0,.15,age);
		heat=.77+.21*r;
	}else if(role==2){
		t=fract(phase+wind*(.42+.4*s));
		offset=dir*(.56+.9*t)+flow*3.67*t*t;
		offset.y=.39+t*(2.42+4.27*r);
		extent=vec2(.013,.067)*(.8+.93*s);
		alpha=steady?0.:(1.-t)*step(t*1.7,age);
		angle=-.55*t+.15*sin(a);
	}else if(role>=9){
		// A low leading lip of grit, then scattered flecks overtaking it.
		// Tiles change phase while the air is still off the road.
		t=fract(wind*(.067+.014*seed)+seed);
		float progress=(t-.24)*2.48-.096*r;
		offset.x=-26.+progress*65.;
		offset.z=-9.*progress+15.*phase-7.5;
		float crest=sin(3.14159*clamp(progress,.0,1.));
		offset.y=.05+(.08+.54*r)*crest;
		alpha=smoothstep(.04,.36,progress)*(1.-smoothstep(.55,1.,progress));
		angle=.087*sin(a);
		if(role==9){
			extent=vec2(5.13+2.35*r,.21+crest*s*.74);
			alpha*=.146;
		}else{
			offset.y+=.91*crest*abs(sin(r*24.+wind*4.72));
			extent=vec2(.085,.016);
			alpha*=.48;
		}
	}else if(kind<.5||age<.0||age>3.25||(chip&&role!=7)){
		alpha=0.;
	}else if(role==3){
		// Dust forced out close to the ground. Drag arrests its spread.
		float q=max(.0,age-r*.107);
		float push=1.-exp(-4.37*q);
		offset=dir*(.26+1.47*r)*push+flow*q*q*.054;
		offset.y=.046+q*(.09+.17*r);
		extent=vec2(.72,.32+.17*s)*(.24+push+.11*q);
		angle=.22*sin(a);
		if(armor)offset.y-=(center.y-.11)/unit;
		alpha=smoothstep(.0,.13,q)*(1.-smoothstep(.24,1.85,q))*.61;
	}else if(role==4){
		// Dirt and spray leave in coherent fingers. Three lobes share
		// launch angle and velocity, but separate as they fall back.
		float family=floor(phase*6.+.01);
		float lane=fract(phase*6.+.01);
		float v=hash(family+seed);
		float axis=family*1.0472+seed*4.+v*.47;
		vec3 direction=vec3(cos(axis),0.,sin(axis));
		float q=max(0.,age-.041*lane);
		float x=(.65+.99*v)*(1.-.43*lane)*(1.-exp(-3.9*q));
		float lift=(spray?3.6:2.16)*(.36+v*.87)*(1.-lane*.71);
		float y=lift*(1.-exp(-3.14*q))-.81*q*q;
		offset=direction*x+flow*q*q*.139;
		offset.y=y;
		extent=vec2(.061+.13*q,.187+.18*q)*(.7+.42*r);
		angle=-.64*dot(direction,right);
		alpha=smoothstep(.01,.1,q)*(1.-smoothstep(.26,spray?1.87:1.14,q))*smoothstep(-.25,.15,y);
		if(spray)extent*=vec2(.57,2.31);
		else heat=.28*(1.-smoothstep(.01,.35,q));
	}else if(role==5){
		// Flame blossoms transition to suspended smoke in place.
		float q=max(0.,age-(armor?.31:.094)*s);
		float swell=1.-exp(-7.8*q);
		offset=dir*(.17+r*.46)*swell+flow*q*q*.15;
		offset.y=.097+q*(.49+.81*s)+.15*swell;
		extent=vec2(.16+swell*(.45+.24*r)+.17*q)*vec2(1.,1.14);
		if(spray){extent.x*=.47;extent.y*=2.18;offset.y*=2.07;}
		else if(!gas){
			// Roll the faster lobes up through the cooler soot cap, with an
			// asymmetric windward edge instead of a circular wall of light.
			float lift=phase*.93+.41*s;
			offset.y+=q*lift*.57;
			offset+=flow*q*swell*(.16+.18*r);
			extent*=vec2(.77+.22*s,.86+.27*r);
		}
		alpha=smoothstep(.0,.047,q)*(1.-smoothstep(.56,gas?.89:2.96,q));
		alpha*=gas?.26:.94;
		// Consecutive near blasts clear the firing lane quickly. Only
		// the tactical smoke system may provide persistent concealment.
		float close=1.-smoothstep(18.,40.,distance(eye,center));
		alpha*=1.-.83*close*smoothstep(.46,1.12,q);
		offset.y+=close*q*q*.34;
		angle=spray?-.28*dot(dir,right):.68*sin(a)+q*(s-.5);
		heat=gas||spray?0.:1.-smoothstep(.113+.074*s,.48+.51*r,q);
	}else if(role==6){
		offset.y=center.y<-.1?.043:(.115-center.y)/unit;
		right=vec3(1.,0.,0.);
		up=vec3(0.,0.,1.);
		extent=vec2(.32+3.3*(1.-exp(-3.62*age)));
		alpha=(1.-smoothstep(.08,.89,age))*smoothstep(.0,.045,age);
		if(steady||gas||center.y>2.33)alpha=0.;
	}else if(role==7){
		float q=max(.0,age-s*.066);
		float span=chip?.9:1.;
		float impulse=1.-exp(-3.32*q);
		vec3 velocity=dir*(.63+2.13*r)+vec3(.0,.17+s*s*(spray?4.7:2.4),.0);
		offset=span*(velocity*impulse-vec3(.0,1.39*q*q,.0));
		vec3 path=velocity*3.32*(1.-impulse)-vec3(.0,2.78*q,.0);
		vec2 axis=vec2(dot(path,right),dot(path,up));
		angle=atan(-axis.x,axis.y+.00001);
		extent=vec2((chip?.015:.003)+.009*r,.011+min(.171,.019*length(axis)));
		alpha=smoothstep(.0,.03,q)*(1.-smoothstep(.36,chip?.72:1.27,q))*step(-.05,offset.y);
		if(steady||gas)alpha=0.;
		heat=(chip||s>.43)?1.:0.;
		if(armor&&s<.43){
			// Torn armour plates rotate independently of the sparks.
			angle+=q*(7.+21.*r);
			extent=vec2(.007+.025*r,.022+.057*s);
			extent.y*=.35+.65*abs(sin(36.*q+9.3*s));
			offset.y+=q*(.11+2.62*hash(r+s));
		}
	}else{
		// A warm envelope, confined to the gas front.
		offset.y=.21+age*.82;
		extent=vec2(1.8+age*1.43);
		alpha=(1.-smoothstep(.02,.53,age))*.51;
		if(steady||gas||spray)alpha=0.;
	}
	center+=offset*unit;
	float d=distance(eye,center);
	alpha*=smoothstep(.84,role<3?3.5:4.9,d);
	if(role>=3&&steady)alpha*=.54;
	if(role>=3&&d<12.)alpha*=.47+.53*smoothstep(4.9,12.,d);
	float c=cos(angle),b=sin(angle);
	mat2 spin=mat2(vec2(c,b),vec2(-b,c));
	vec2 plane=spin*(UV*extent);
	shape=UV;
	state=vec4(float(role),t,r,alpha);
	light=vec4(vec2(dot(sun,right),dot(sun,up))*spin,1.-exp(-max(.0,d-6.)*fog*.69),heat);
	material_id=role==0?.213*hash(seed*.421):kind;
	if(alpha>.002)center+=(right*plane.x+up*plane.y)*unit;
	VERTEX=(VIEW_MATRIX*vec4(center,1.)).xyz;
}

void fragment(){
	int role=int(state.x+.5);
	float t=state.y;
	float r=state.z;
	float hot=light.w;
	float radius=dot(shape,shape);
	float fade=state.w;
	bool spray=material_id>5.5;
	vec3 color=vec3(1.,.62,.16);
	if(role==2||role==7||role==10){
		float tail=1.-smoothstep(.21,1.,radius);
		if(abs(material_id-2.)<.5&&role==7&&hot<.5){
			float plate=max(abs(shape.x+.37*shape.y),abs(shape.y+.29*shape.x))+max(shape.x,.0)*.42;
			tail=1.-smoothstep(.61,.81,plate);
		}
		if(role==10)color=vec3(.52,.419,.284);
		else if(spray)color=vec3(.8,.89,.95);
		else if(role==7&&hot<.5)color=vec3(.091,.08,.074);
		else color+=vec3(.31,.28,.42)*tail;
		fade*=tail;
	}else if(role==8){
		fade*=pow(max(.0,1.-radius),2.);
		color=vec3(1.5,.678,.19);
	}else if(role==6){
		vec2 pressure=texture(grain,shape*.43).gb-.5;
		float edge=abs(radius-.82+.18*pressure.x+.14*pressure.y);
		fade*=(1.-smoothstep(.018,.206,edge))*(.48+.33*pressure.x);
		color=spray?vec3(.89,.95,.98):vec3(.94,.838,.66);
	}else{
		float swirl=t*(role==1?.26:.127);
		vec2 uv=shape*vec2(.21,.176)+vec2(r*4.67,r*7.19-swirl);
		vec3 bank=texture(grain,uv).rgb-.5;
		vec3 curls=texture(grain,uv*2.21+bank.gb*.079+vec2(.0,swirl*.39)).rgb-.5;
		float detail_uv=detail==0?.0:texture(grain,uv*4.55+curls.gb*.11).g-.5;
		float n=bank.g+.52*curls.g+.38*bank.b+.32*detail_uv;
		float body=1.-radius+n*1.38;
		fade*=smoothstep(-.068,.59,body)*(1.-smoothstep(.48,1.,radius));
		float rim=dot(shape,light.xy);
		float depth=clamp(.29+.39*rim+.24*shape.y+.27*radius+.49*n+.41*curls.b,.0,1.);
		vec3 coal=mix(vec3(.061,.058,.07),vec3(.435,.418,.397),depth);
		if(role==0)coal+=haze*(.055+.246*t*t+material_id);
		if(role==9)coal=mix(haze,vec3(.72,.645,.51),.61);
		if(role==3||role==4)coal=mix(coal,vec3(.73,.635,.51),role==3?.62:.26);
		if(spray){
			coal=mix(vec3(.304,.442,.518),vec3(.94,.969,.96),.49+.51*depth);
			fade*=smoothstep(-.13,.61,body+n*.87);
		}
		float temp=hot*(1.19-.61*radius-.22*shape.y+n*.99);
		if(role==5&&!spray){
			// Illuminate the underside of a burst through its own smoke.
			float glow=hot*(1.-smoothstep(-.71,.54,shape.y+radius*.43+n*.46));
			coal+=vec3(.31,.109,.026)*glow;
			temp+=.13*hot*(1.-radius)-.061;
		}
		vec3 fire=mix(vec3(.64,.105,.031),vec3(1.36,.43,.033),smoothstep(.23,.8,temp));
		fire+=vec3(.04,.67,.93)*smoothstep(.73,1.47,temp);
		if(role==1)fade*=smoothstep(.08,.67,temp);
		if(steady)fire*=.78;
		color=mix(coal,fire,smoothstep(.15,.57,temp));
	}
	ALBEDO=mix(color,haze,light.z);
	ALPHA=fade;
}
