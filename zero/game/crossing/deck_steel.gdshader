shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;

// Moving gun and feed share the same surface. UV.x carries stencil or lamp,
// UV.y is polish up to 1, then cartridge metal (1.1) or sight glass (1.25).
uniform int quality;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform sampler2D print_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 flash; // world position, intensity
uniform vec2 launcher; // selected mode, normalized recharge
varying vec3 part;
varying vec3 wp;
varying vec3 normal_w;
varying vec2 tex;

void vertex(){
	part=VERTEX;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_w=MODEL_NORMAL_MATRIX*NORMAL;
	vec3 a=abs(NORMAL);
	tex=a.y>max(a.x,a.z)?part.xz:vec2(a.z>a.x?part.x:part.z,part.y);
}
float band(float x,float width,float falloff){
	return 1.-smoothstep(width,width+falloff,abs(x));
}
void fragment(){
	vec3 v=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 n=normalize(normal_w);
	if(dot(n,v)<0.)n=-n;
	vec3 refl=reflect(-v,n);
	vec3 pigment=COLOR.rgb;
	float lamp=UV.x;
	float polish=clamp(UV.y,.05,1.);
	bool glass=UV.y>1.18;
	bool casing=UV.y>1.04&&!glass;
	if(lamp>1.48 && lamp<1.9){
		float on=step((lamp-1.51)/.35+.191,launcher.y);
		float charging=1.-step(.998,launcher.y);
		vec3 state=mix(vec3(.44,.98,.67),vec3(1.,.53,.11),charging);
		pigment=mix(vec3(.064,.082,.083),state,on*(.32+.68*launcher.x));
		lamp=on*(.38+.62*launcher.x);
	}else if(lamp>1.95){
		float ink=smoothstep(.16,.74,texture(print_tex,UV-vec2(2.,.0)).r);
		pigment=mix(vec3(.052,.063,.063),pigment,ink);
		lamp=.32*ink;
		polish=.27;
	}

	// Chips are restricted to the rolled edges of broad faces. UV2 is flat
	// on cap triangles and rubber. Keep the narrow line stable under zoom.
	vec2 rate=max(fwidth(UV2),vec2(.0001));
	vec2 inset=min(UV2,1.-UV2)/rate;
	float edge=band(min(inset.x,inset.y),.16,1.24)*(1.-smoothstep(.093,.39,max(rate.x,rate.y)));
	edge*=step(.0002,max(rate.x,rate.y));
	vec3 wear=texture(grit,tex*3.6).rgb;
	vec2 brush=texture(grit,tex*vec2(8.2,33.4)).rg;
	float rub=edge*(.16+.84*smoothstep(.36,.68,wear.g+.21*(brush.y-.5)));
	float steel=smoothstep(.18,.43,polish);
	pigment*=.814+.237*wear.r+.15*brush.x;
	pigment=mix(pigment,vec3(.57,.57,.524),rub*.49*steel);
	polish=min(1.,polish*(.84+.32*wear.b)+.34*rub);

	// Soft contact shadows under the feed, optic and jacket stay attached
	// through recoil. No scene depth fetch or shadow-map texel crawl.
	float height=smoothstep(-.23,.32,part.y);
	float cradle=band(abs(part.x)-.221,.0,.122)*band(part.z,.22,.27);
	float optic=band(part.x,.113,.091)*band(part.z-.326,.082,.131)*band(part.y-.267,.0,.069);
	float feed=band(part.x+.516,.198,.132)*band(part.z+.025,.104,.124)*band(part.y-.232,.0,.068);
	float clamp_ao=band(part.x-.454,.139,.072)*band(part.y-.169,.006,.056);
	clamp_ao*=band(abs(part.z+.366)-.277,.047,.057);
	float ao=(.76+.24*height)*(1.-.35*cradle*(1.-height))*(1.-.49*optic);
	ao*=1.-.53*feed-.32*clamp_ao;
	if(casing)ao=.91+.079*n.y;
	float tunnel=smoothstep(810.,836.,-wp.z);
	float bay=band(mod(-wp.z+2.,16.)-8.,1.95,5.96);
	float gantry=band(mod(-wp.z-846.,80.)-40.,1.1,9.8)*tunnel;
	float sky=.5+.5*n.y;
	float key=max(.0,dot(n,normalize(vec3(.31,.83,-.51))));
	float bounce=max(.0,dot(n,normalize(vec3(-.82,.18,.54))));
	vec3 ivory=vec3(1.,.916,.737);
	vec3 strip=vec3(.789,.883,1.);
	vec3 outside=vec3(.58,.633,.718)*(.51+.63*sky)+.854*ivory*key+.178*ivory*bounce;
	vec3 inside=vec3(.418,.476,.572)*(.54+.66*sky)+strip*(.258+.581*bay)*max(.0,n.y)+ivory*.26*bounce;
	inside+=ivory*gantry*(.046+.471*key);
	vec3 diffuse=mix(outside,inside,tunnel);
	float luma=dot(pigment,vec3(.27,.64,.09));
	if(!casing)pigment=mix(pigment,vec3(luma),.24);
	vec3 c=pigment*diffuse;
	if(quality>=1){
		float score=smoothstep(.53,.83,brush.y+.09*wear.g)*steel;
		c=mix(c,c*vec3(.64,.666,.735),score*.366);
		polish=min(1.,polish+.099*score);
	}
	float rim=pow(1.-clamp(dot(n,v),.0,1.),3.);
	float horizon=band(refl.y-.227,.03,.27);
	float bar=band(abs(refl.x)-.332,.04,.18)*smoothstep(.17,.71,refl.y);
	float broad=max(.0,dot(refl,normalize(vec3(.339,.27,-.91))));
	vec3 light=mix(ivory,strip,tunnel);
	vec3 environment=mix(vec3(.504,.554,.659),strip*(.317+.491*bay),tunnel);
	float arch=band(abs(refl.x)-.87,.024,.22)*band(refl.y-.13,.11,.482);
	float arc_light=band(refl.y-.458+.21*refl.x,.019,.105)*smoothstep(-.5,.21,refl.z);
	environment*=.13+.47*smoothstep(-.16,.78,refl.y)+horizon*.37;
	environment+=light*(bar*(.35+.52*tunnel*bay)+pow(broad,31.)*(1.-tunnel)*.91);
	environment+=strip*(.27+.72*bay)*arch*tunnel;
	environment+=ivory*(.62+.81*gantry)*arc_light;
	if(quality>=2){
		float sharp=band(refl.x-.291-.57*refl.y,.021,.112);
		float roll=band(abs(refl.y)-.66,.017,.076);
		float scratch=smoothstep(.586,.786,wear.g+.22*brush.y);
		environment+=strip*(sharp*.372+roll*.277)*(.74+.39*scratch);
		c+=strip*rub*steel*(.073+.077*rim);
	}
	if(casing){
		// Gold returns broad ribbons of the lighter overhead strip.
		environment+=ivory*band(abs(refl.y)-.46,.079,.199)*.93;
		environment*=mix(vec3(.519),pigment*1.55,.732);
		c*=vec3(1.138,1.043,.819);
	}else if(glass){
		c=mix(vec3(.028,.048,.078),vec3(.129,.244,.287),smoothstep(-.64,.283,refl.y));
		c+=vec3(.178,.034,.013)*band(length((part.xy-vec2(.0,.35))*vec2(.78,1.)),.0,.049);
		float shine=part.y-.362+part.x*.297+.034*refl.y;
		c+=strip*.139*band(shine,.007,.017);
		c*=.53+.47*band(part.x,.04,.059);
	}
	c+=environment*(.397*polish*polish+.437*rim*steel);
	if(quality==3 && !glass){
		vec3 patina=texture(grit,tex*vec2(23.6,5.16)+wear.xy*.057).rgb;
		float gouge=smoothstep(.713,.876,patina.b+.21*brush.x);
		c+=light*(.058+.105*rub)*gouge*steel*polish;
	}
	c+=light*steel*(.13*rub+.047*rim);
	float plate=band(part.y-.28,.109,.049)*band(part.z-.278,.129,.194);
	ao*=1.-.16*plate*band(abs(part.x)-.134,.014,.056);
	c*=ao;
	if(flash.w>.0){
		vec3 delta=flash.xyz-wp;
		float d=dot(delta,delta);
		float incidence=max(.0,dot(n,delta)*inversesqrt(d+.002));
		// The ported brake throws two bands of fire across the face of
		// the steel. Specular spill should travel as each case spins.
		float lit_edge=.7*rim+.3*polish;
		float surf=.43+.61*incidence+.48*lit_edge;
		vec3 heat=vec3(1.,.535,.199);
		c+=heat*flash.w*surf*(.36+.56*pigment)/(.69+d*.61);
		c+=vec3(1.,.744,.338)*flash.w*(.12+.57*polish)*lit_edge/(.76+d*.75);
	}
	c/=1.+.72*max(.0,max(c.r,max(c.g,c.b))-.69);
	c=mix(c,pigment*1.19,clamp(lamp,.0,1.));
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
