shader_type sky;

// The horizon, cloud shadow and aerosol scatter all borrow the palette of
// this operation. Perspective projection makes wind vanish into the distance.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith;
uniform vec3 horizon;
uniform vec3 sun_dir;
uniform vec3 sun_color;
uniform float drift;
uniform float cloud_cover;
uniform float flash;
uniform bool high;
uniform bool floodlit;

void sky(){
	vec3 d=EYEDIR;
	float h=max(0.,d.y);
	float towards=clamp(dot(d,sun_dir),0.,1.);
	float key=pow(towards,3.);
	vec3 air=mix(horizon,zenith,pow(h,.61));
	if(!AT_CUBEMAP_PASS){
		float altitude=.105+h;
		vec2 v=d.xz/altitude;
		vec2 wind=vec2(drift,-drift*.24);
		vec2 p=v*vec2(.155,.237)+wind;
		vec2 shear=v*vec2(.346,.641)-wind*.72;
		vec3 clouds=texture(noise_map,p).rgb;
		float threads=texture(noise_map,shear).b;
		float billow=clouds.g+.41*(threads-.5);
		float rim=0.;
		if(high){
			vec2 uv=p*1.71+vec2(.17,.39)-wind*.34;
			float field=texture(noise_map,uv).g;
			billow=mix(billow,field,.29)+.081*(clouds.b-.5);
			rim=texture(noise_map,uv+sun_dir.xz*.054).g-field;
		}
		float bank=smoothstep(.018,.24,h);
		float density=smoothstep(.57,.77,billow+cloud_cover*.22)*bank;
		float edge=(1.-smoothstep(.0,.094,abs(billow+cloud_cover*.22-.603)))*bank;
		float haze=pow(towards,13.);
		float corona=pow(towards,105.);
		vec3 scatter=sun_color*(.107*key+.184*haze+.435*corona);
		vec3 peaks=mix(horizon,sun_color,.53)*(.84+.46*(billow-.5));
		vec3 base=mix(zenith,horizon,.28)*(.91-.24*cloud_cover);
		vec3 cloud=mix(base,peaks,clamp(.58+.44*rim-.95*(billow-.5)-cloud_cover*.39+.26*key,0.,1.));
		air=mix(air,cloud,density)+scatter*(1.-.78*density);
		air+=sun_color*(.083*edge+rim*.27*bank)*(.29+.43*key+.66*haze);
		// A solar disc and a thin aureole, progressively veiled by cloud.
		float disc=floodlit ? 0. : smoothstep(.99979,.99993,towards);
		float veil=(1.-smoothstep(.26,.98,density))*(1.-.72*cloud_cover);
		air+=(disc*vec3(1.25,1.14,.94)+.31*pow(towards,875.)*sun_color)*veil;
		air+=flash*vec3(.245,.273,.326)*(.42+.79*density);
	}
	COLOR=air;
}
