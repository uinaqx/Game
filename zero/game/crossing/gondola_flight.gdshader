shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D vapor:repeat_enable,filter_linear_mipmap;
uniform vec3 muzzle;
uniform vec3 mark;
uniform bool hit;
uniform bool subtle;
uniform float age;
uniform float flight;
varying vec3 shade;
varying vec2 noise_uv;
varying float alpha;
varying float family;

float hash(float v){
	return fract(sin(v*417.761)*1723.623);
}

void vertex(){
	float kind=UV.x;
	family=kind;
	float n=VERTEX.x-.002*(UV2.x-.5);
	float h=hash(32.05*n+kind);
	float j=hash(n*80.1);
	float k=hash(n*13.207+3.71);
	float a=h*6.2831853;
	vec3 axis=normalize(vec3(cos(a),sin(a),j*2.0-1.0));
	vec2 q=UV2-.5;
	vec3 p=muzzle;
	vec2 size=vec2(0.);
	vec2 dir=vec2(1.,0.);
	noise_uv=vec2(h,j);
	float t=max(.0,age-flight);
	float progress=max(.0,age/flight);
	if(hit)progress=min(progress,1.);
	vec3 rocket=mix(muzzle,mark,progress*(.48+.52*progress));
	shade=vec3(1.);
	alpha=.0;
	if(kind<.5 && age>=.0){
		// Airborne particles keep their release position while drifting.
		float travel=min(n,1.);
		float sec=age-travel*flight;
		float dt=max(.0,sec);
		p=mix(muzzle,mark,travel*(.48+.52*travel));
		p+=vec3(.02,.49,.05)*dt+axis*(.07+.34*dt);
		size=vec2(.49+.45*k+dt*(.87+j));
		shade=mix(vec3(1.,.67,.35),vec3(.71,.69,.63),smoothstep(.0,.34,dt));
		alpha=step(.0,sec)*(.70-.25*j)*(1.-smoothstep(.02,.91,dt));
		noise_uv+=vec2(dt*.17,dt*.08);
	}else if(kind<1.5 && kind>.5 && hit){
		p=mark+axis*(.08+sqrt(t)*(1.2+1.9*k))+vec3(.0,t*1.67,.07);
		size=vec2(.61+2.54*sqrt(t)+.62*j);
		shade=mix(vec3(.98,.47,.12),vec3(.119,.12,.123)+.155*j,smoothstep(.0,.39,t));
		alpha=.89*(1.-smoothstep(.16,.83,t));
		noise_uv+=vec2(t*.26,t*.15);
	}else if(kind<2.5 && kind>1.5 && hit){
		vec3 velocity=axis*(3.+j*16.);
		velocity.y+=3.;
		p=mark+velocity*t-vec3(.0,10.*t*t,.0);
		dir=normalize((VIEW_MATRIX*vec4(velocity-vec3(.0,20.*t,.0),.0)).xy+vec2(.0001));
		size=vec2(.18+.78*k,.021+.073*h);
		shade=mix(vec3(1.,.24,.053),vec3(1.,.98,.59),k);
		alpha=1.-smoothstep(.02,.26+.52*k,t);
	}else if(kind<3.5 && kind>2.5 && hit){
		p=mark+axis*(.23+sqrt(t)*1.88)+vec3(.0,.38*t,.23);
		size=vec2((2.33+2.71*k)*(.52+.73*smoothstep(.0,.11,t)));
		shade=mix(vec3(1.,.322,.035),vec3(1.,.982,.818),n*(1.-smoothstep(.02,.32,t)));
		alpha=1.-smoothstep(.015,.29+j*.27,t);
	}else if(kind<4.5 && kind>3.5 && age>=.0 && !hit){
		vec3 v=normalize(mark-muzzle);
		p=rocket-v*(.66+n*.98)+axis*n*.096;
		dir=normalize((VIEW_MATRIX*vec4(v,.0)).xy+vec2(.0001));
		size=vec2(1.09+.12*j,.34+.14*h);
		shade=mix(vec3(1.,.141,.0),vec3(1.,1.,.81),1.-n);
		alpha=1.-smoothstep(.08,.34,t);
	}else if(kind<5.5 && kind>4.5 && age>=.0){
		p=muzzle+axis*.16;
		size=vec2((1.48+1.94*j)*(.55+.54*smoothstep(.0,.167,age)));
		shade=mix(vec3(1.,.34,.01),vec3(1.,.96,.77),n);
		alpha=1.-smoothstep(.02,.21,age);
	}else if(kind>5.5){
		p=rocket+vec3(.0,.0,.139);
		if(age>.0 && !hit)p-=normalize(mark-muzzle)*.58;
		size=vec2(age<.0?1.24:hit?5.8:1.68);
		shade=age<.0?vec3(1.,.033,.0):vec3(1.,.44,.067);
		alpha=age<.0?.84:1.-smoothstep(.04,.26,t);
	}
	if(subtle){
		if(kind>1.5)size*=.7;
		alpha*=.77;
	}
	vec3 pos=(VIEW_MATRIX*vec4(p,1.)).xyz;
	pos.xy+=mat2(dir,vec2(-dir.y,dir.x))*(q*size);
	POSITION=PROJECTION_MATRIX*vec4(pos,1.);
}
void fragment(){
	vec2 q=UV2*2.-1.;
	float d=dot(q,q);
	float light=1.-smoothstep(.0,1.,d);
	float a=alpha;
	vec3 c=shade;
	if(family<1.5 || (family>2.5 && family<3.5)){
		vec3 fog=texture(vapor,noise_uv+q*.35).rgb;
		float w=.38*fog.r+.47*fog.b+.15*fog.g;
		a*=smoothstep(.04,.84,light+(w-.61)*1.16);
		c*=.49+.91*w;
		if(family>2.5)c+=vec3(1.,.72,.31)*light;
	}else if(family>5.5){
		a*=pow(light,3.);
		c+=vec3(.92,.79,.67)*pow(light,13.);
	}else{
		a*=light;
		if(family>3.5)c+=.31*light;
	}
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(2.2));
	ALBEDO=c;
	ALPHA=clamp(a,.0,1.);
}
