shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled;

uniform int quality;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform vec4 mood;   // clock, speed, steering, touchdown
uniform vec3 trail;
uniform vec3 wash;   // lift, progress through jump, sheltered canal
varying vec2 profile;
varying vec4 coat;   // kind, density, seed, light

void vertex(){
	float t=mood.x;
	float speed=mood.y;
	float roll=mood.z;
	float slap=mood.w;
	float wet=1.-smoothstep(.0,.62,wash.x);
	float force=clamp(speed*.88+slap,.0,1.56);
	float side=UV2.y;
	float kind=UV2.x;
	float u=UV.x;
	float v=UV.y;
	float z;
	float d;
	float density;
	float seed=side*.31;
	float light;
	vec3 p;
	vec2 billboard=vec2(.0);
	float yaw=.373*roll;
	mat2 angle=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
	if(kind<1.5){
		// Continuous curling crests. The first pair peel off the gunwales
		// while two narrower wakes spring up behind the outboard shafts.
		bool prop=kind>.5;
		float across=v*2.-1.;
		z=prop?2.39+5.39*u:-1.78+8.62*u;
		float fold=1.-across*across;
		float chop=.78+.158*sin(38.*u-15.*t+side)+.113*cos(71.*u-22.*t+v*4.);
		float shape=smoothstep(.0,.178,u)*(1.-smoothstep(.32,1.,u));
		float width=prop?.51+1.34*u:.53+1.18*u+slap*.61;
		d=prop?.393+.086*u:1.29+2.62*u+slap*.72;
		float splash=prop?.283:.412+.479*slap-.131*side*roll;
		d+=shape*.133*sin(z*3.16-t*8.13+side*4.8);
		d+=v*v*.314*shape*force;
		float y=shape*force*wet*chop*splash*(fold+.28*v)-.052*abs(across)+.031;
		p=vec3(side*(d+across*width+chop*.16),y,z);
		p.xz=angle*p.xz;
		profile=vec2(u,v);
		light=.68+.27*fold+.071*chop;
		density=wet*force*shape*(prop?.708:.885);
	}else{
		// The droplets leave on ballistic arcs. Slower, broader billboards
		// break up the crest and the mist between the two motor wakes.
		float a=fract(u*631.17+.193);
		float b=fract(u*1973.31+.44);
		bool mist=kind>2.5;
		bool prop=v>.714;
		seed=fract(u*211.19);
		float age=fract(t*(1.23+1.892*seed)+u*837.244);
		float rise=4.*age*(1.-age);
		float loft=(mist?.843:1.)*(.268+.97*a+.861*slap);
		loft*=1.-.181*side*roll;
		float throw_out=(1.32+2.493*b+1.774*slap)*age;
		float start=prop?2.22:-1.55+v*4.013;
		z=start+age*(2.98+4.06*seed);
		d=prop?.369+.29*throw_out:1.487+.119*start+throw_out-.147*side*roll;
		float scale=prop?.612:1.;
		p=vec3(side*d,-.066+rise*force*loft*scale,z);
		float released=smoothstep(.01,.35,wash.x)*(1.-smoothstep(.31,.68,wash.y));
		if(prop && !mist){
			p.y+=released*max(.0,wash.x-.08-3.82*age*age);
		}
		p.xz=angle*p.xz;
		float rad=mist?.127+.317*a:.008+.029*b;
		float size=rad*(.41+.61*force)*(.39+.71*rise);
		if(quality==0)size*=1.18;
		vec2 along=normalize((MODELVIEW_MATRIX*vec4(side*2.16,loft*(4.-8.*age),4.6,.0)).xy+vec2(.001));
		vec2 across=vec2(-along.y,along.x);
		billboard=size*(across*VERTEX.x+along*VERTEX.y*(mist?1.27:1.88));
		density=rise*min(force,1.)*(mist?.556:.977)*(prop&&!mist?max(wet,released*.86):wet);
		profile=VERTEX.xy;
		light=.79+.32*seed;
	}
	// Once clear of the transom the trailing jets follow the same
	// three path samples as the foam drawn on the surface.
	float behind=max(.0,z-2.67)/3.;
	float bend=mix(.0,trail.x,min(behind,1.));
	bend=mix(bend,trail.y,clamp(behind-1.,.0,1.));
	bend=mix(bend,trail.z,clamp(behind-2.,.0,1.));
	p.x+=(bend+sin(yaw)*max(.0,z-2.67))*smoothstep(.0,.57,behind);
	vec4 eye=MODELVIEW_MATRIX*vec4(p,1.);
	eye.xy+=billboard;
	POSITION=PROJECTION_MATRIX*eye;
	coat=vec4(kind,density,seed,light);
}
void fragment(){
	float strength=coat.y;
	float light=coat.w;
	float t=mood.x;
	if(coat.x<1.5){
		float u=profile.x;
		float v=profile.y;
		vec2 q=vec2(4.13*u-t*3.1,1.26*v+coat.z);
		vec3 w=texture(grit,q*.432).rgb;
		vec2 a=texture(grit,q+w.rg*.123+vec2(.67*t,.14*t)).gb;
		float bubbles=smoothstep(.31,.707,.47*w.b+.38*a.x+.27*a.y);
		float gap=abs(v-.5+.271*(w.r-.5));
		strength*=.97*(1.-smoothstep(.139,.481,gap))*(.18+.82*bubbles);
		if(quality>=2){
			float roll=1.-smoothstep(.037,.296,abs(a.y-.471+.23*(w.x-.5)));
			light+=.32*roll;
			strength*=.813+.427*roll;
		}
		light*=.83+.274*bubbles;
	}else{
		float d=dot(profile,profile);
		if(coat.x<2.5){
			strength*=1.-smoothstep(.016,.92,d);
		}else{
			vec2 q=profile*.287+vec2(coat.z*12.,coat.z*8.16-t*.64);
			vec2 vapor=texture(grit,q).gb;
			strength*=pow(max(0.,1.-d),2.)*smoothstep(.241,.691,vapor.x*.64+vapor.y*.47);
		}
	}
	vec3 haze=mix(vec3(.888,.951,.997),vec3(.512,.641,.773),wash.z);
	ALBEDO=clamp(haze*light,.0,1.);
	ALPHA=min(.941,strength);
}
