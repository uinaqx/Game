shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, fog_disabled;

uniform bool fine_light=false;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform vec4 atlas = vec4(30.,480.,96.,1248.);
uniform sampler2D glass : filter_linear, repeat_disable;
uniform vec3 key_dir;
uniform vec3 key_color;
uniform vec3 shade_color;
uniform vec3 mist;
uniform vec3 work_light = vec3(.95,.82,.69);
uniform vec3 tube_light = vec3(.74,.81,.79);
uniform float falloff;
uniform vec3 bed_color;
uniform bool reflections=false;
uniform bool shadows=false;
uniform bool interior=false;
uniform bool budget=false;
uniform bool morning=false;
uniform float wet=1.;
uniform vec4 practicals[8];
uniform float clock=0.;
uniform int deck=0;
varying vec3 ws;
varying vec3 sun_flux;
varying vec3 transient;

void vertex(){
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

vec3 lamps(vec2 p){
	vec2 cell=clamp(p*2.,vec2(.5),vec2(63.5,atlas.z-.5));
	cell.y+=atlas.y;
	vec2 pair=texture(lightmap,cell/vec2(320.,atlas.w)).gb;
	return .85*(work_light*pair.x+tube_light*pair.y);
}

// A small set of real lamps contributes even on the standard preset.
// The footprint is stretched along the viewing direction, then broken by
// the asphalt normal. No screen-space streak remains when turning away.
vec3 highlights(vec3 ray){
	vec2 light=vec2(.0);
	vec2 across=normalize(vec2(-ray.z,ray.x)+vec2(.00001));
	// The first two slots are the fixtures at the far gate.
	for(int i=0;i<8;i++){
		if(budget&&i>=2)break;
		vec4 lamp=practicals[i];
		if(lamp.w==.0)continue;
		vec3 to=lamp.xyz-ws;
		float projection=dot(to,ray);
		if(projection<=.0)continue;
		float lateral=dot(across,to.xz);
		float rise=to.y-projection*ray.y;
		float width=.13+.205*abs(lamp.w)+.03*projection;
		vec2 miss=vec2(lateral,rise*.368);
		float lobe=max(.0,1.-dot(miss,miss)*.347/(width*width));
		float intensity=lobe*lobe*min(1.,projection*.37)/(1.+.007*projection*projection);
		light+=intensity*max(vec2(lamp.w,-lamp.w),vec2(.0));
	}
	return work_light*light.x+tube_light*light.y;
}

// Integral of a narrow joint over the pixel footprint. Keep distant seams
// steady at shallow camera angles without widening them into dark bands.
float cut(vec2 offset,vec2 span,float width){
	vec2 weight=clamp((vec2(width)+span*.5-offset)/span,vec2(.0),min(vec2(1.),vec2(2.*width)/span));
	return max(weight.x,weight.y);
}

void fragment(){
	vec2 base=ws.xz;
	vec3 grain=texture(weave,base*.238).rgb;
	vec3 stains=budget?grain:texture(weave,base.yx*.093+vec2(.45,.82)).rgb;
	vec3 grit=budget?grain:texture(weave,base*.631+vec2(.12,.19)).rgb;
	vec2 site=base+vec2(16.,atlas.x);
	vec2 texel=clamp(site*10.,vec2(.5),vec2(319.5,atlas.z*5.-.5));
	vec3 matte=texture(lightmap,texel/vec2(320.,atlas.w)).rgb;
	vec3 eye=CAMERA_POSITION_WORLD-ws;
	float d=max(.02,length(eye));
	eye/=d;
	float grazing=1.-clamp(eye.y,0.,1.);
	float fresnel=grazing*grazing*grazing;
	float detail=1.-smoothstep(8.,26.,d);

	vec2 joint_size=interior?vec2(1.778,2.34):vec2(3.54,4.1);
	if(deck==2)joint_size=vec2(2.42,4.778);
	if(deck==4)joint_size=vec2(1.82,3.029);
	if(deck==5)joint_size=vec2(1.325,1.325);
	vec2 cell=base/joint_size+.235;
	vec2 joint=abs(fract(cell+.5)-.5)*joint_size;
	float seam=min(joint.x,joint.y);
	vec2 span=max(vec2(.012),fwidth(base));
	float groove=cut(joint,span,.0138);
	float lip=cut(abs(joint-.029),span,.008);
	float patched=1.-smoothstep(.0,.093,seam);
	float line=1.-detail*(.38*groove+.096*patched-.102*lip);
	// Replacement slabs vary subtly in cement and compaction. Match the
	// slab index to the expansion joints rather than the noise tile.
	vec2 slab=floor(cell);
	float batch=fract(dot(slab,vec2(.351,.697)));
	vec3 substrate=bed_color*mix(vec3(.946,.932,.921),vec3(1.057,1.059,1.061),batch);
	if(deck==5||deck==3){
		// Flush access panels on the equipment floor, screwed through
		// each corner. Faint brushed variation follows panel orientation.
		float flip=mod(slab.x+slab.y,2.);
		float radius=length(joint-vec2(.067));
		float socket=1.-smoothstep(.017,.032,radius);
		float bolt=1.-smoothstep(.006,.018,radius);
		line*=1.-detail*(.627*socket-.421*bolt);
		float etch=mix(grain.b,stains.b,flip)-.5;
		substrate*=.934+.081*etch+.034*flip;
	}else if(deck==2){
		float rail=1.-smoothstep(.148,.357,abs(abs(base.x)-1.098));
		float rust=smoothstep(.302,.699,grain.g+.296*(stains.g-.52));
		substrate=mix(substrate,vec3(.49,.269,.152),.52*rust*rail);
	}
	// Reusing the same sample on battery should not double its contrast.
	float aggregate=budget?.978+dot(grain-.5,vec3(.331,.247,.166)):
		.966+.291*(grain.r-.5)+.28*(grit.r-.5)+.338*(grain.g-.5)+.211*(stains.b-.5);
	float track=0.;
	if(deck<3){
		float path=base.x+.024*(stains.g-.47)+.087*sin(base.y*.257);
		float tire=abs(abs(path)-.923);
		if(tire<.208){
			track=1.-smoothstep(.083,.208,tire);
			float ribs=cos(tire*108.-2.4*grain.g)*(1.-smoothstep(.019,.044,span.x));
			float block=.57+.43*cos(37.*base.y+23.*tire)*(1.-smoothstep(.046,.111,span.y));
			track*=.74+.13*ribs*detail+.59*(stains.b-.5);
			aggregate*=1.-.337*track*(.62+.39*block*detail);
		}
		if(deck==0){
			// A second wheel sweep arcs out from the loading bay.
			float lane=abs(base.x+7.6+.059*(base.y+5.)*(base.y+5.));
			float turn=1.-smoothstep(.051,.206,abs(lane-.82));
			float streak=1.-smoothstep(1.,9.,abs(base.y+3.4));
			aggregate*=1.-turn*streak*(.105+.18*grain.b);
		}
	}

	// Dry peaks, oil-dark aggregate and broad regions of standing water.
	float relief=budget?.16+.573*grain.g+.124*grain.b:.48*stains.g+.453*grain.g+.092*grit.g;
	float pool=smoothstep(.454,.616,relief+.052*patched-.034*track);
	float film=clamp(wet*(.19+1.06*pool+.166*stains.b),.015,1.);
	vec3 concrete=substrate*line*aggregate*(1.-.378*film);
	if(deck==0||deck==1||deck==2){
		float patch=smoothstep(.637,.789,relief);
		concrete*=1.-patch*(.196+.116*stains.b);
	}
	float contact=matte.r;
	if(fine_light){
		// A soft contact skirt catches the edge of each baked footprint.
		// Keep near-wet peaks duller than the water lying in the recesses.
		vec2 step_uv=vec2(1.67)/vec2(320.,atlas.w);
		vec2 point_uv=texel/vec2(320.,atlas.w);
		float surround=texture(lightmap,point_uv+step_uv).r+texture(lightmap,point_uv-step_uv).r;
		step_uv.y=-step_uv.y;
		surround+=texture(lightmap,point_uv+step_uv).r+texture(lightmap,point_uv-step_uv).r;
		contact*=.731+.269*clamp(surround*.25,0.,1.);
		float grain_mix=texture(weave,base*1.19+grit.bg*.027).r-.5;
		concrete*=1.+detail*(.397*grain_mix+.173*(stains.g-.5));
		film*=.79+.19*pool-.055*track;
	}
	vec2 slope=(.58*(grain.rb-.5)+.57*(grit.rb-.5))*(.306-.209*film);
	slope+=.024*(stains.gb-.5);
	if(!budget&&wet>.74){
		vec2 drift=vec2(clock*.017,-clock*.038);
		vec2 shimmer=texture(weave,base*.267+drift).rb-.5;
		slope+=.067*shimmer*film*detail;
	}
	if(fine_light){
		// Dry aggregate scatters light. Water films smooth the high
		// frequencies while retaining longer undulations in the substrate.
		slope*=mix(1.26,.694,film);
		slope+=vec2(stains.r-.5,grain.g-.5)*.034;
	}
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	vec3 ray=reflect(-eye,n);
	vec3 half_ray=normalize(eye+key_dir);
	float glint=pow(max(.0,dot(n,half_ray)),19.+146.*film);
	float facing=max(dot(n,key_dir),.0);
	vec3 pools=lamps(site);
	if(morning)pools*=interior?.803:.684;
	float shoulder=1.-smoothstep(6.3,13.,abs(ws.x))*.31;
	vec3 indirect=concrete*shade_color*(interior?.764:.87)*shoulder;
	indirect+=pools*(.155+concrete*.333)*(.82+.347*grain.b);
	vec3 sun=key_color*(concrete*(.918*shoulder*facing)+glint*(.086+.459*film));

	vec3 reflected=mix(mist,shade_color,.33)*(.306+.394*max(.0,ray.y));
	if(reflections){
		vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
		float blur=1.-.694*film;
		if(fine_light)blur*=.91+.43*(1.-pool);
		uv+=slope*vec2(.108,.49)*blur;
		uv.y+=(grit.r-.5)*.024;
		vec2 span=vec2(.006,.024)*blur;
		reflected=texture(glass,uv).rgb*.38;
		reflected+=texture(glass,uv+span).rgb*.23;
		reflected+=texture(glass,uv-span).rgb*.23;
		reflected+=texture(glass,uv+vec2(-span.x,1.83*span.y)).rgb*.08;
		reflected+=texture(glass,uv+vec2(span.x,-1.83*span.y)).rgb*.08;
		// Cloudy rainwater still scatters the sky under dark overhangs.
		if(wet>.74)reflected=mix(reflected,shade_color,.177)+.113*pools;
	}else{
		reflected+=pools*.343;
		// The ceiling sits much lower on the service decks. Wet stone near
		// the quay catches a broader patch of open sky between the roofs.
		float open_sky=smoothstep(.069,.326,ray.y-.143*abs(ray.x));
		reflected+=mix(mist,shade_color,.52)*film*(.234+.537*fresnel);
		if(!interior)reflected+=mist*film*(.237*open_sky-.102);
	}
	if(!budget||wet>.74){
		vec3 bright=highlights(ray);
		indirect+=bright*(.386+.362*fresnel)*film*(.94+.57*(grit.b-.5));
	}
	float mirror=(.22+.624*fresnel)*film;
	if(fine_light){
		// Fresnel approaches a mirror only at grazing angles. Diffuse
		// reflection remains dominant on dusty slabs and service panels.
		mirror*=.74+.24*pool+.06*fresnel;
		reflected*=.81+.16*film;
		float peak=max(indirect.r,max(indirect.g,indirect.b));
		indirect/=1.+.93*max(.0,peak-.63);
	}
	indirect=mix(indirect,reflected,mirror);
	indirect+=reflected*reflected*film*(.237+.301*fresnel);
	indirect+=shade_color*(.045+.051*film)*fresnel;
	float cast_mask=morning?matte.b:matte.g;
	indirect*=contact*(morning?.958:.923)*(1.-.19*cast_mask);
	sun*=contact*(1.-mirror*.8);
	float haze=1.-exp(-falloff*.68*max(.0,d-4.));
	if(fine_light)haze*=mix(.64,1.,smoothstep(6.,36.,d));
	if(!shadows){
		indirect+=sun*(.88-.72*cast_mask);
		sun=vec3(0.);
	}
	sun_flux=sun*(1.-haze);
	transient=(.258*concrete+.072*film)*contact*(1.-haze);
	EMISSION=mix(indirect,mist,haze);
	ALBEDO=vec3(1.);
}

void light(){
	// Godot compatibility adds DIFFUSE_LIGHT in linear light. The painted
	// terms above use the same display-space palette as the environment.
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=sun_flux*sun_flux*ATTENUATION;
	}else{
		float cosine=max(.0,dot(NORMAL,LIGHT));
		float flash=pow(max(.0,dot(NORMAL,normalize(VIEW+LIGHT))),32.);
		DIFFUSE_LIGHT+=(transient*cosine+flash*.147)*LIGHT_COLOR*min(ATTENUATION,1.)*.558;
	}
}
