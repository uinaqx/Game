shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 mist;
uniform vec3 sky;
uniform float fog;
uniform vec4 state; // seconds, signed speed, brake pressure, signal amplitude
uniform bool wet;
varying flat float cell;
varying float power;
varying vec3 world;
varying vec3 normal_world;

void vertex() {
	cell=floor(COLOR.a*255.+.5);
	power=1.;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(cell>1.5&&cell<7.5){
		// Screen-facing flares and spray stay aligned independently in
		// each eye. NORMAL stores the half-width and a per-particle seed.
		float r=NORMAL.x/NORMAL.y;
		vec2 span=(UV*2.-1.)*vec2(1.,-1.)*r;
		if(cell>6.5){
			span*=length(MODEL_MATRIX[0].xyz);
			power=NORMAL.z/NORMAL.y;
		}else if(cell>5.5){
			float t=fract(state.x*.82+NORMAL.z/NORMAL.y);
			float speed=clamp(abs(state.y)/5.,0.,1.);
			float a=t*6.+NORMAL.z/NORMAL.y*19.;
			world+=vec3(t*(.45+.33*sin(a)),t*(.63+.14*cos(a)),
				-state.y*t*.67-.13*t);
			span*=vec2(1.6,.98)*(.23+t);
			power=speed*state.w*4.*t*(1.-t);
		}else if(cell>4.5){
			power=state.z;
		}else if(cell>2.5){
			float t=state.x*6.89+(cell-3.)*3.14159;
			power=.17+state.w*.83*smoothstep(-.16,.9,cos(t));
		}
		world+=INV_VIEW_MATRIX[0].xyz*span.x+INV_VIEW_MATRIX[1].xyz*span.y;
		VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
	}
}

void fragment(){
	vec2 p=2.*UV-1.;
	float r=dot(p,p);
	vec3 tint=COLOR.rgb;
	vec3 eye=CAMERA_POSITION_WORLD-world;
	float veil=exp(-fog*max(.0,length(eye)-5.));
	float opacity=.0;
	if(cell<.5){
		// Contact under both axles. No screen texture or extra light.
		float fall=pow(abs(p.x),4.)+pow(abs(p.y),4.);
		opacity=.75*(1.-smoothstep(.096,1.,fall));
	}else if(cell<1.5){
		vec3 n=normalize(normal_world);
		eye=normalize(eye);
		vec3 ray=reflect(-eye,n);
		float edge=1.-max(.0,dot(eye,n));
		float band=1.-smoothstep(.04,.159,abs(ray.y-.16+.037*ray.x));
		tint=mix(tint,mix(mist,sky,max(.0,ray.y)),.59)+.19*band;
		opacity=.282+.325*edge+.116*band;
	}else if(cell>7.5){
		float lengthwise=.5+.5*p.y;
		float crosswise=p.x/(.23+.78*lengthwise);
		float bulb=1.-smoothstep(.0,.135,lengthwise);
		float beam=(1.-smoothstep(.0,1.,lengthwise))*.19+.074*bulb;
		opacity=beam*(1.-smoothstep(.0,1.,abs(crosswise)))*smoothstep(.0,.2,lengthwise);
	}else if(cell>6.5){
		float pulse=1.-smoothstep(.024,.973,r);
		tint+=vec3(.37,.24,.03)*pulse*pulse;
		opacity=pulse*pulse*(1.21-.41*r);
	}else if(cell>5.5){
		tint=mix(tint,mist,1.-veil);
		opacity=(wet?.13:.217)*pow(max(.0,1.-r),2.);
	}else{
		float core=.221/(1.+24.*r)+.52/(1.+29.*r+142.*p.y*p.y);
		opacity=(.085+core)*pow(max(.0,1.-r),2.);
		if(cell>4.5)tint+=vec3(.36,.052,.027);
	}
	ALBEDO=tint;
	ALPHA=opacity*power*veil;
}
