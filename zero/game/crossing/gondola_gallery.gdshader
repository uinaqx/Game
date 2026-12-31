// A separate, single-sample light field for the structure. The much smaller
// moving machinery is shaded with gondola_finish and receives dynamic fire.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D grain_tex:repeat_enable,filter_linear_mipmap;
uniform float clock;
uniform float door;
uniform bool economy;
uniform bool detailed;
varying vec3 p;
varying vec3 n;
varying vec2 tex;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=MODEL_NORMAL_MATRIX*NORMAL;
	vec3 a=abs(NORMAL);
	tex=a.y>max(a.x,a.z)?VERTEX.xz:vec2(a.x>a.z?VERTEX.z:VERTEX.x,VERTEX.y);
}

void fragment(){
	float f=UV.x;
	vec3 v=normalize(CAMERA_POSITION_WORLD-p);
	vec3 N=normalize(n);
	if(dot(N,v)<0.) N=-N;
	vec3 pigment=COLOR.rgb;
	// The loading walkway, hoist and gallery use the same warm graphite
	// concrete. Cool glazing is confined to the dry-dock clerestory.
	float neutral=dot(pigment,vec3(.32,.52,.16));
	float slate=smoothstep(.012,.09,pigment.b-pigment.r);
	pigment=mix(pigment,vec3(1.02,1.,.963)*neutral,.36*slate);
	float h=p.y+p.x*.078;
	float z=-p.z;
	float dock=smoothstep(26.,44.,p.x)*(1.-smoothstep(73.,90.,p.x));
	float station=smoothstep(78.,94.,p.x);
	float upper=smoothstep(-12.,7.,h);
	float deep=smoothstep(7.,39.,z);
	vec3 noise=texture(grain_tex,tex*.183).rgb-.5;
	float grain=dot(noise,vec3(.151,.19,.181));
	float metal=.17;
	vec3 emit=vec3(0.);
	if(f>.5 && f<2.5) {
		metal=.85;
	} else if(f>3.5 && f<4.5) {
		emit=pigment*.83;
	} else if(f>4.5 && f<5.5) {
		vec2 form=abs(fract(tex*vec2(.24,.36))-.5);
		float seam=smoothstep(.484,.5,max(form.x,form.y));
		pigment*=1.+grain*.65-.32*seam;
		metal=.03;
	} else if(f>5.5 && f<6.5) {
		emit=pigment*(.37+.25*UV2.y+.13*noise.g);
		metal=.55;
	} else if(f>6.5 && f<7.5) {
		float t=p.x*1.62+p.y*1.05+p.z*.6;
		float w=clamp(fwidth(t),.003,.22);
		pigment=mix(vec3(.069,.09,.1),pigment,smoothstep(.24-w,.24+w,abs(fract(t)-.5)));
	} else if(f>7.5 && f<8.5) {
		pigment*=.39;
	} else if(f>8.5 && f<9.5) {
		pigment*=.67+.39*smoothstep(.28,.46,abs(fract(tex.y*5.1)-.5));
	} else if(f>9.5 && f<12.5) {
		emit=pigment*(f>11.5?.46:.89);
	} else if(f>13.5 && f<16.5) {
		metal=.46;
	} else if(f>16.5 && f<17.5) {
		// Translucent panes above the fitting-out berth.
		float mist=smoothstep(-15.,4.,p.y);
		float sun=1.-smoothstep(.0,27.,abs(p.x-59.));
		vec3 daylight=mix(vec3(.42,.54,.57),vec3(.98,.904,.753),sun);
		emit=(daylight+noise.g*.044)*(.41+.31*mist);
		pigment*=.17;
	} else if(f>17.5 && f<18.5) {
		// Anti-fouling paint, rectangular hull welds and the light reflected
		// from the pale tops of the shipyard blocks beneath the keel.
		vec2 weld=abs(fract(p.xy*vec2(.228,.61))-.5);
		float join=smoothstep(.472,.5,max(weld.x,weld.y));
		pigment=mix(vec3(.72,.249,.139),pigment,smoothstep(-9.67,-9.59,p.y));
		pigment*=.93+noise.g*.24-join*.27;
		metal=.39;
	} else if(f>18.5 && f<19.5) {
		// The far end of a cylindrical intake catches cool spill from above.
		float center=1.-smoothstep(.1,.57,length(UV2-.5));
		emit=pigment*(.051+.19*center)*(.37+.56*UV2.y);
	} else if(f>19.5) {
		vec2 uv=p.xz*vec2(.08,.31);
		float ripple=texture(grain_tex,uv+vec2(.0,.032)*clock).r-.5;
		vec3 probe=reflect(-v,normalize(vec3(ripple*.26,1.,.21*noise.g)));
		float caustic=max(.0,.93-abs(fract((p.x+4.*probe.x)*.0926+.5)-.5)*4.);
		emit=vec3(.275,.458,.437)*caustic*(.25+.67*ripple);
		metal=.53;
	}
	// Light enters across the dock, and downward through the intake slots.
	// The height reference follows the inclined gallery, not the world floor.
	float sky=max(.0,dot(N,vec3(-.47,.81,.35)));
	float rake=max(.0,dot(N,vec3(.63,.66,-.38)));
	float pool=1.-smoothstep(.12,5.4,abs(mod(p.x+.39*h+.12*z+5.4,10.8)-5.4));
	float occlusion=.63+.37*smoothstep(.0,1.44,abs(h+2.22));
	float mouth=1.-smoothstep(2.,6.,abs(h-2.38));
	float dawn=pool*mouth;
	vec3 ambient=mix(vec3(.588,.589,.565),vec3(.66,.696,.671),dock);
	ambient=mix(ambient,vec3(.765,.666,.572),station);
	vec3 patina=vec3(dot(pigment,vec3(.32,.53,.15)));
	pigment=mix(pigment,patina*vec3(1.03,.976,.88),station*.48);
	vec3 key=mix(vec3(.93,.909,.832),vec3(1.,.894,.78),dock+.6*station);
	vec3 field=ambient*(.26+.43*upper+.26*sky);
	field+=key*(.31*sky+.16*rake+.37*dawn)*(.47+.53*upper);
	// Unlit webs and slowly tapering pools behind the service gantries.
	float leg=abs(mod(p.x+5.4,10.8)-5.4);
	float contact=1.-smoothstep(.23,1.21,abs(leg-5.4));
	field*=1.-.37*contact*smoothstep(6.,16.,z);
	field*=.905+.095*smoothstep(.27,2.57,abs(h+1.97));
	float lamp=1.-smoothstep(.0,4.4,length(vec2(leg,h+3.16)));
	field+=vec3(.341,.295,.227)*lamp;
	// Isolate the loading portal with two banks of warm institutional lamps.
	float portal=1.-smoothstep(4.2,10.,abs(p.x-99.));
	float entry=station*portal*mouth;
	float leaf=smoothstep(9.96,11.,z);
	float spill=entry*(.273+door*.211*leaf);
	field+=vec3(.98,.914,.737)*spill;
	vec3 R=reflect(-v,N);
	float edge=1.-max(.0,dot(N,v));
	float sheen=max(.0,1.-abs(R.y-.46*R.x-.36)*3.61);
	float gleam=.032+.117*edge*edge+.092*sheen*sheen;
	if(!economy){
		float rim=max(.0,dot(R,vec3(-.16,.49,.855)));
		float slats=1.-smoothstep(.02,.16,abs(fract(.061*p.x-.042*h+.039*z)-.42));
		float highbay=slats*dock*smoothstep(11.,22.,z);
		field+=vec3(1.,.924,.779)*highbay*(.16+.26*sky);
		gleam+=.12*pow(rim,19.)+.11*highbay;
		if(detailed){
			float streak=texture(grain_tex,tex*vec2(.57,.079)).b-.5;
			pigment*=1.+streak*.27;
			gleam*=1.+noise.r*.74;
		}
	}
	vec3 c=(pigment*(.96+grain)*field+key*gleam*metal)*occlusion;
	c*=.793+.071*station;
	// Preserve the important lamp colours but roll off reflected light
	// from panes and the backlit pump, especially when passing the berth.
	float bulb=step(3.5,f)*(1.-step(4.5,f));
	c+=emit*mix(.72,.96,bulb);
	vec3 hi=max(vec3(0.),c-.56);
	c+=hi/(1.+1.37*hi)-hi;
	c+=vec3(.082,.11,.111)*spill*leaf;
	float chasm=1.-smoothstep(-18.,-4.,h);
	c*=1.-.59*chasm;
	// Fog is reserved for the recesses. Keep the ship dark against the glass.
	float air=.09*smoothstep(3.,14.,z)+.29*deep+.126*chasm;
	vec3 mist=mix(vec3(.221,.244,.242),vec3(.366,.385,.387),dock);
	mist=mix(mist,vec3(.302,.355,.37),station);
	mist*=.49+.51*upper;
	if(f>16.5 && f<17.5) air*=.33;
	c=mix(c,mist,air);
	c+=vec3(.023,.024,.023);
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
	ALBEDO=c;
}
