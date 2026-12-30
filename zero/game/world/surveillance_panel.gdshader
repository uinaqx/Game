shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled,shadows_disabled;

uniform int channel;
uniform int state;
uniform float feedback;
uniform float clock;
uniform bool flight;
varying flat float style;

void vertex(){
	style=floor(COLOR.a*255.+.5);
	if(style>5.5&&style<6.5)VERTEX=INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y;
	if(style>6.5){
		VERTEX.y=.038-MODEL_MATRIX[3].y;
		if(flight)VERTEX.xz=vec2(0.);
	}
}
float line(vec2 p,vec2 a,vec2 b,float w){
	vec2 d=b-a;
	float h=clamp(dot(p-a,d)/dot(d,d),0.,1.);
	float sd=length(p-a-h*d);
	float aa=clamp(length(fwidth(p)),.007,.115);
	return 1.-smoothstep(w-aa*.5,w+aa*.5,sd);
}
float circle(vec2 p,float r,float w){
	return 1.-smoothstep(w,w+.042,abs(length(p)-r));
}
float icon(vec2 p){
	float light=.0;
	if(state==1){
		light=max(line(p,vec2(-.45,.0),vec2(-.113,-.294),.069),line(p,vec2(-.113,-.294),vec2(.474,.347),.069));
		light=max(light,circle(p,.635,.018));
	}else if(state==2){
		light=max(circle(p,.458,.019),line(p,vec2(-.351,-.351),vec2(.351,.351),.041));
	}else if(channel==0){
		// Sealed lamp body on a yoke, with three spreading beams.
		vec2 q=mat2(vec2(.957,.29),vec2(-.29,.957))*p;
		light=max(line(q,vec2(-.537,.18),vec2(-.187,.18),.171),line(q,vec2(-.046,.401),vec2(-.046,-.041),.046));
		light=max(light,line(q,vec2(-.298,-.051),vec2(-.298,-.382),.049));
		light=max(light,line(q,vec2(-.528,-.412),vec2(-.091,-.412),.055));
		for(int i=-1;i<=1;i++){
			float h=float(i);
			light=max(light,line(q,vec2(.148,.18+.119*h),vec2(.773,.18+.371*h),.037));
		}
	}else{
		vec2 q=p-vec2(0.,.183);
		float radius=length(q);
		float waves=max(circle(q,.356,.024),circle(q,.651,.024));
		light=max(waves*smoothstep(.37,.546,abs(q.x)/max(.001,radius)),1.-smoothstep(.112,.157,radius));
		light=max(light,line(p,vec2(.0,.01),vec2(.0,-.492),.053));
		light=max(light,line(p,vec2(-.264,-.522),vec2(.264,-.522),.048));
	}
	return light;
}
void fragment(){
	vec2 p=vec2(UV.x-.5,.5-UV.y)*2.;
	vec3 ink=channel==0?vec3(1.,.705,.299):vec3(.362,.847,.928);
	if(channel==2)ink=vec3(.932,.281,.138);
	if(state==1)ink=vec3(.429,.951,.639);
	if(state==2)ink=vec3(.427,.481,.456);
	float intensity=.0;
	float t=.5+.5*sin(clock*3.081);
	if(style<.5){
		vec2 q=vec2(p.x*1.572,p.y);
		float scan=1.-smoothstep(.0,.139,abs(p.y+fract(clock*.536)*2.36-1.18));
		float side=1.-smoothstep(.0,.041,abs(abs(q.x)-1.241));
		float ticks=step(.5,fract(q.y*5.5))*(1.-smoothstep(.42,.63,abs(q.y)));
		float grille=.736+.264*smoothstep(.071,.47,abs(fract(39.*UV.y)-.5));
		intensity=(.083+.907*icon(q)+side*ticks*.671)*grille;
		intensity+=state==0?.16*scan:feedback*.19;
	}else if(style<1.5){
		intensity=(state==0?.66+.31*t:(state==1?.96:.11));
	}else if(style<2.5){
		float cut=step(.155,fract(UV.x*7.));
		intensity=cut*(state==0?(.22+.71*step(UV.x,fract(clock*.71))):(state==1?.96:.094));
	}else if(style<3.5){
		float r=dot(p,p);
		float fall=max(.0,1.-r);
		intensity=fall*fall*(.168+.164/(1.+p.y*p.y*71.))*(state==0?.64+.36*t:(state==1?1.:.0));
	}else if(style<4.5){
		float r=dot(p,p);
		float fall=max(.0,1.-r);
		intensity=fall*fall*(.114+.078*t)*(state==2?.0:1.);
	}else if(style<5.5){
		float y=abs(p.y);
		if(state==1){
			float stripe=abs(fract((p.x-y*.34+clock*.719)*1.5)-.5);
			intensity=(1.-smoothstep(.089,.178,stripe))*.931*(1.-smoothstep(.87,1.,abs(p.x)));
		}else intensity=1.-smoothstep(.112,.271,y);
	}else if(style<6.5){
		ink=vec3(1.,.719,.361);
		float fall=max(.0,1.-dot(p,p));
		intensity=fall*fall*(.118+.853/(1.+dot(p,p)*41.))*(flight?1.:1.-smoothstep(.33,1.13,clock));
	}else{
		ink=vec3(1.,.801,.548);
		float r=length(p);
		float age=clock/1.13;
		float spacing=r-age*.894;
		float ring=max(1.-smoothstep(.0,.023,abs(spacing)),.671*(1.-smoothstep(.0,.018,abs(spacing+.224))));
		intensity=ring*(1.-age)*.709;
	}
	ALBEDO=OUTPUT_IS_SRGB?ink:pow(ink,vec3(2.2));
	ALPHA=clamp(intensity,.0,1.);
}
