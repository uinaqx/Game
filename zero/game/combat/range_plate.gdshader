shader_type spatial;
render_mode unshaded, fog_disabled;
uniform bool guided_drill=false;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 xy;
varying vec3 normal_ws;
varying vec3 state;
varying float distance_m;

void vertex(){
	xy=VERTEX.xy;
	normal_ws=MODEL_NORMAL_MATRIX*NORMAL;
	state=INSTANCE_CUSTOM.rgb;
	distance_m=distance(CAMERA_POSITION_WORLD,(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
}

// Printed scoring rings keep their widths in metres. Fade their finest
// edges at distance so the same plates read on a phone and a desktop.
float stripe(float d,float width,float aa){
	return 1.-smoothstep(max(.0,width-aa),width+aa,abs(d));
}

void fragment(){
	int kind=int(COLOR.a*255.+.5);
	vec3 paint=COLOR.rgb;
	vec3 n=normalize(normal_ws);
	float fade=1.-exp(-.008*max(.0,distance_m-6.));
	if(kind==1){
		float aa=max(.0001,.57*length(fwidth(xy)));
		vec3 grit=texture(grain,xy*.93).rgb-.5;
		vec3 chalk=vec3(.946,.93,.861);
		vec3 orange=guided_drill?vec3(.401,.626,.726):vec3(.988,.404,.169);
		vec3 ink=vec3(.067,.121,.153);
		vec3 base=mix(chalk,orange,state.r);
		vec3 spot=mix(orange,chalk,state.r);
		// Head and sternum use the centres from range_targets.gd.
		vec2 p=vec2(abs(xy.x),xy.y-1.25);
		bool head=xy.y>=1.532;
		if(head)p.y-=.443;
		float scale=head?.091:.203;
		float r=length(p);
		float edge=min(min(.302-p.x,xy.y-.697),.655*(1.749-xy.y-1.25*p.x));
		edge=min(edge,.68*(xy.y-.481-1.07*p.x));
		if(head)edge=min(min(.143-p.x,1.843-xy.y),.628*(1.963-xy.y-1.239*p.x));
		paint=mix(base,ink,stripe(edge-.022,.005,aa));
		float interior=1.-smoothstep(scale-aa,scale+aa,r);
		paint=mix(paint,ink,interior);
		float rings=stripe(r-scale*.866,.005,aa);
		if(!head){
			rings+=stripe(r-.131,.004,aa)+stripe(r-.079,.004,aa);
			// Four tick marks around the centre, plus two lower registration marks.
			float tick=max(p.x,abs(p.y));
			rings+=stripe(min(p.x,abs(p.y)),.006,aa)*smoothstep(.073,.092,tick)*interior;
			float registration=stripe(abs(p.x-.195)-.021,.006,aa)*stripe(xy.y-.804,.018,aa);
			paint=mix(paint,ink,registration);
			float stamp=stripe(xy.y-.824,.017,aa)*stripe(p.x,.087,aa);
			float serial=.86+.129*sin(746.*p.x)*sin(263.*p.x);
			paint=mix(paint,ink,stamp*serial);
			float lower=stripe(xy.y-.761,.003,aa)*stripe(p.x,.069,aa);
			paint=mix(paint,ink,.77*lower);
		}
		paint=mix(paint,chalk,clamp(rings,0.,1.)*min(1.,.008/aa));
		paint=mix(paint,spot,1.-smoothstep(scale*.39-aa,scale*.39+aa,r));
		// Exposed steel around the die-cut perimeter and a little worn ink.
		float wear=clamp(1.95*grit.r+1.8*grit.g-.31,.0,1.);
		float rim=1.-smoothstep(.002,.011+wear*.011,edge);
		paint=mix(paint,vec3(.36,.429,.446),rim*min(.96,.004/aa));
		paint*=.953+.188*grit.r+.096*grit.g+.054*grit.b;
		paint*=.81+.19*smoothstep(.68,1.24,xy.y);
		paint*=.37+.63*clamp(n.z,0.,1.);
		paint=mix(paint,vec3(1.,.72,.36),.39*state.g*state.b);
	}else if(kind==2){
		paint=mix(vec3(.171,.239,.218),vec3(.643,.886,.824),state.b);
	}else if(kind==0){
		float lobe=max(.0,dot(n,normalize(vec3(-.53,1.2,.26))));
		float gloss=max(.0,dot(n,normalize(vec3(-.24,.61,.86))));
		paint=paint*(.545+.702*lobe)+vec3(.142,.169,.183)*pow(gloss,21.);
	}
	ALBEDO=mix(paint,vec3(.367,.462,.552),fade);
}
