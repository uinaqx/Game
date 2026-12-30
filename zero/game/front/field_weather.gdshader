shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;

uniform bool fine_light;
uniform bool snow;
uniform int site;
uniform vec4 field;
uniform float speed;
uniform float movement=1.;
uniform float clock;
varying flat float kind;
varying flat float phase;
varying flat float seed;
varying float fade;

bool sheltered(vec2 p){
	if(site==18){
		// The greenhouse rig supplies its own indoor irrigation.
		bool house=p.x>=-21.&&p.x<=10.5&&p.y>=-63.&&p.y<=1.;
		bool tunnel=abs(p.x)<=14.&&p.y>=1.&&p.y<=12.;
		return house||tunnel;
	}
	if(site==17){
		bool carriage=abs(p.x-5.4)<2.4&&abs(p.y+56.5)<17.5;
		bool booth=abs(p.x-9.8)<4.3&&abs(p.y+87.8)<1.2;
		bool exit_roof=abs(p.x+4.5)<4.23&&abs(p.y+123.5)<1.5;
		return carriage||booth||exit_roof;
	}
	if(site==14){
		// The two swept wings cover both flanking aisles.
		float lateral=abs(p.x+10.5);
		bool body=lateral<4.06&&abs(p.y+42.)<29.;
		bool wing=lateral<39.&&p.y<(-28.8-.49*lateral)&&p.y>-51.7;
		return body||wing;
	}
	return false;
}

void vertex(){
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 point=VERTEX;
	vec2 span=UV*2.-1.;
	kind=floor(COLOR.a*255.+.5);
	seed=UV2.y;
	float radius=UV2.x;
	float t=clock*movement;
	fade=1.;
	phase=fract(seed+t*speed*(.99+seed*.23));
	if(kind<.5){
		float d=distance(eye,point);
		fade=smoothstep(.34,1.68,d)*(1.-smoothstep(35.,91.,d));
		point+=radius*(right*span.x+up*span.y*.81);
	}else{
		// Keep all positions world-locked inside the visible radius. Only
		// wrap once a streak, particle or ring is completely invisible.
		point.xz-=28.*floor((point.xz-eye.xz)/28.+.5);
		float d=distance(eye.xz,point.xz);
		fade=movement*smoothstep(.83,2.4,d)*(1.-smoothstep(8.7,13.9,d));
		if(kind<2.5&&sheltered(point.xz))fade=0.;
		if(kind<1.5){
			vec3 direction=vec3(-.968*speed,9.1,-.38);
			point+=direction*(1.-phase)+right*span.x*radius-direction*span.y*.015*speed;
			fade*=smoothstep(.0,.27,point.y);
		}else if(kind<2.5){
			phase=min(1.,phase*2.48);
			point.xz+=span*radius*(.16+phase);
			fade*=(1.-phase)*(1.-smoothstep(6.,11.,d));
			vec2 dist=min(point.xz-field.xy,field.zw-point.xz);
			fade*=smoothstep(.0,.18,min(dist.x,dist.y));
		}else{
			float a=t*.478+seed*24.;
			if(snow){
				point.y=6.*fract(seed-t*.205);
				fade*=smoothstep(.0,.29,point.y);
			}
			point+=vec3(.471*cos(a),.149*sin(a*1.341),.293*sin(a));
			point+=(right*span.x+up*span.y)*radius;
		}
	}
	VERTEX=fade>.0?point:VERTEX;
}

void fragment(){
	vec2 p=UV*2.-1.;
	float r=dot(p,p);
	float shape=max(.0,1.-r);
	shape*=shape;
	float opacity=.0;
	if(kind<.5){
		float bar=r+p.y*p.y*37.;
		float core=.213/(1.+24.*r)+.169/(1.+4.8*bar);
		opacity=shape*(core+.041)*.77;
		if(fine_light)opacity+=shape*.06/(1.+73.*bar);
	}else if(kind<1.5){
		opacity=.292*shape*(.61+.61*seed)*speed;
		if(fine_light)opacity*=.61+.58*smoothstep(-.98,.86,p.y);
	}else if(kind<2.5){
		float rim=r-.49+.062*sin(p.x*9.+p.y*4.+seed*21.);
		float ring=1.-smoothstep(.022,.19,abs(rim));
		float crest=sin(p.y*8.+seed*47.+phase*4.);
		opacity=.223*ring*(.49+.51*crest*crest);
		if(fine_light)opacity+=(1.-smoothstep(.017,.076,abs(rim+.249)))*phase*.112;
	}else{
		opacity=shape*(snow?.55:.32);
	}
	ALBEDO=COLOR.rgb;
	ALPHA=opacity*fade;
}
