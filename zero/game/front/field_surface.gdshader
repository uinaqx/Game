shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, fog_disabled;

// All survey geometry and its paint use one lighting model. The floor batch
// shares its UVs, wetness and contacts with road stripes and paved shoulders.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform vec4 domain;
uniform vec3 sun_dir;
uniform vec3 sun_color;
uniform vec3 fill;
uniform vec3 mist;
uniform vec3 sky;
uniform vec3 earth;
uniform vec2 slabs;
uniform float fog;
uniform float wet;
uniform float clock;
uniform float flash;
uniform float range_end;
uniform bool reflection;
uniform bool slab;
uniform bool fine;
uniform bool low;
varying vec3 world;
varying vec3 normal_world;
varying vec3 flux;
varying vec3 response;

void vertex(){
	if(!slab && abs(COLOR.a*255.-12.)<.25){
		float a=clock*1.06;
		VERTEX.xy=UV+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-UV);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

// Integrate the inset and raised lip of each expansion joint over one
// pixel. Prevent moiré in a low-angle view down a long paved approach.
float line(vec2 delta,vec2 span,float size){
	vec2 w=clamp((size+span*.5-delta)/span,vec2(0.),min(vec2(1.),vec2(2.*size)/span));
	return max(w.x,w.y);
}

void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-world;
	float d=max(length(eye),.01);
	eye/=d;
	vec3 n=normalize(normal_world);
	vec3 axis=abs(n);
	bool top=axis.y>=max(axis.x,axis.z);
	bool side=axis.x>axis.z;
	int k=slab?1:int(COLOR.a*255.+.5);
	bool paving=slab||(abs(world.y)<.074&&n.y>.97&&k!=3&&k!=14);
	vec2 p=top?world.xz:vec2(side?world.z:world.x,world.y);
	vec2 span=max(fwidth(p),vec2(.005));
	float close=1.-smoothstep(11.,34.,d);
	vec3 base=slab?earth:COLOR.rgb;
	vec3 specks=texture(grain,p*.247).rgb-.5;
	// A non-axis-aligned stain layer interrupts repeating puddles along
	// long service lanes, even on the single-pass battery preset.
	vec2 stain_uv=top?mat2(vec2(.028,.087),vec2(.078,-.03))*p:p.yx*vec2(.088,.31);
	vec3 streak=low&&!paving?specks:texture(grain,stain_uv+vec2(.13,.37)).rgb-.5;
	vec2 map_uv=(world.xz-domain.xy)*domain.zw;
	vec4 probe=texture(atlas,map_uv);
	if(any(greaterThan(abs(map_uv-.5),vec2(.5))))probe=vec4(.0);
	float layer=1.-smoothstep(.02,.91,world.y);
	float ao=1.-probe.r*(paving?.69:.56*layer);
	float sunset=max(dot(-eye,sun_dir),.0);
	vec3 practical=probe.b*vec3(1.,.764,.539)+probe.a*vec3(.621,.81,.922);
	practical*=1.-smoothstep(1.68,5.27,world.y);
	float sunlight=1.;
	float patina=.98+dot(specks,vec3(.14,.21,.16))+.15*streak.b;
	float gloss=.32;
	float reflection_weight=.0;
	vec3 self=vec3(.0);
	vec3 indirect=vec3(.0);
	vec3 direct=vec3(.0);
	if(paving){
		vec2 cell=p/slabs+vec2(.42,.157);
		vec2 joints=abs(fract(cell+.5)-.5)*slabs;
		float cut=line(joints,span,.014);
		float rim=line(abs(joints-.031),span,.008);
		float dark=1.-smoothstep(.0,.102,min(joints.x,joints.y));
		float variation=fract(dot(floor(cell),vec2(.351,.697)))-.5;
		float relief=.51+.52*streak.g+.427*specks.g+.06*specks.b;
		float puddle=smoothstep(.46,.62,relief+.059*dark);
		float film=clamp(wet*(.21+.97*puddle+.221*streak.b),.0,1.);
		vec3 grit=low?specks:texture(grain,p*.727+specks.gb*.029).rgb-.5;
		float wear=.96+dot(specks,vec3(.22,.31,.17))+(low?.09:.32)*grit.r+.186*streak.b;
		if(k==15||k==7){
			float chips=1.-smoothstep(-.43,-.22,grit.r+.78*specks.g+.62*specks.b);
			base=mix(base,earth*.83,chips*.91);
			wear+=.127*specks.r;
		}
		if(k==7){
			float stripe=abs(fract(2.6*(p.x+p.y))-.5);
			float blur=clamp(1.3*(span.x+span.y),.001,.25);
			base*=mix(.128,1.,smoothstep(.25-blur,.25+blur,stripe));
		}
		if(k==1){
			wear+=.31*streak.g+(low?.053:.16)*grit.b+.11*variation;
			wear*=1.-close*(.43*cut+.116*dark-.126*rim);
			wear*=1.-.21*smoothstep(.63,.81,relief);
		}else if(k==8){
			// Staggered brick pavers. Use the unshifted footprint at the
			// course boundary, where the alternating row offset jumps.
			vec2 brick=vec2(.44,.22);
			vec2 course=p/brick;
			course.x+=.5*mod(floor(course.y),2.);
			vec2 edge=abs(fract(course+.5)-.5)*brick;
			float brick_id=fract(dot(floor(course),vec2(.7527,.5173)));
			float bed=line(edge,span,.008);
			float bevel=line(abs(edge-.015),span,.006);
			float visible=1.-smoothstep(.044,.33,max(span.x,span.y));
			wear*=1.+visible*(.18*(brick_id-.5)-.463*bed+.164*bevel);
			base*=mix(vec3(.929,.869,.802),vec3(1.079,1.06,1.005),mix(.5,brick_id,visible));
			film*=.67;
		}
		if(fine){
			vec3 chips=texture(grain,p*1.29+grit.gb*.026).rgb-.5;
			wear+=close*(.39*chips.r+.104*chips.g);
			grit+=chips*.39;
		}
		base*=clamp(wear,.39,1.36)*(1.-.39*film);
		vec2 perturb=(specks.rb+grit.rb)*(.152-.119*film)+streak.gb*.048;
		if(!low&&wet>.5){
			vec2 ripple=texture(grain,p*.31+vec2(.051,-.029)*clock).rb-.5;
			perturb+=ripple*(.07*film*close);
		}
		n=normalize(vec3(perturb.x,1.,perturb.y));
		vec3 ray=reflect(-eye,n);
		float fresnel=pow(1.-clamp(eye.y,.0,1.),3.);
		float sun=max(dot(sun_dir,n),.0);
		float sparkle=pow(max(dot(n,normalize(eye+sun_dir)),.0),24.+138.*film);
		gloss=.145+.53*film;
		reflection_weight=film*(.215+.594*fresnel);
		vec3 image=mix(mist,sky,smoothstep(.01,.81,ray.y))*(.54+.31*fresnel);
		if(reflection){
			vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
			float blur=.87-.59*film;
			uv+=perturb*vec2(.123,.52)*blur+vec2(.0,grit.r*.021);
			vec2 v=vec2(.007,.026)*blur;
			image=texture(mirror,uv).rgb*.51+(texture(mirror,uv-v).rgb+texture(mirror,uv+v).rgb)*.245;
			image=mix(image,mist,.079);
		}else if(wet>.5){
			// Project the reflected ray onto the practical lights. This costs
			// a single bilinear lookup when no mirror render is available.
			vec2 hit=map_uv+ray.xz*(1.96/max(.21,ray.y))*domain.zw;
			vec2 pool=texture(atlas,hit).ba;
			float visible=smoothstep(.0,.18,ray.y);
			image+=(pool.x*vec3(1.,.735,.491)+pool.y*vec3(.57,.77,.922))*.49*visible;
		}
		image+=.279*practical;
		indirect=base*fill*.974+fresnel*mist*.045;
		indirect=mix(indirect,image,reflection_weight)+image*image*(.23*film);
		direct=sun_color*(base*sun+sparkle*(.104+.56*film))*(1.-reflection_weight*.83);
		// Projected shadows cover distant ground after the cascades end.
		float cast=probe.g*(low?1.:smoothstep(range_end*.66,range_end*.94,d));
		sunlight=1.-cast*.82;
		indirect*=1.-.142*probe.g;
	}else if(k==3){
		vec2 border=abs(UV-.5);
		float rim=smoothstep(.37,.53,max(border.x,border.y));
		self=base*(1.096-.195*rim+.087*specks.g);
		gloss=.0;
		ao=1.;
	}else{
		float rough=.063;
		float lip=.0;
		if(k==1){
			vec2 sheets=vec2(2.38,1.19);
			vec2 edge=abs(fract(p/sheets+.5)-.5)*sheets;
			float bore=1.-smoothstep(.012,.029,length(edge-vec2(.24,.18)));
			patina*=1.-close*(.29*line(edge,span,.011)+.52*bore);
			patina+=.23*specks.r+.21*specks.b+.224*streak.g;
			patina*=.8+.2*smoothstep(.0,1.14,world.y+.491*streak.g+.21*specks.g);
			gloss=.089;
			rough=.239;
		}else if(k==2){
			vec3 image=reflect(-eye,n);
			float aperture=smoothstep(-.121,.094,image.y+.061*streak.g);
			vec2 edge=abs(UV-.5);
			float frame=smoothstep(.389,.49,max(edge.x,edge.y));
			base=mix(base*.61,mix(mist,sky,max(.0,image.y)),.089+.313*aperture);
			base*=1.-.22*frame;
			self+=mist*.061*aperture;
			gloss=.839;
			rough=.013;
		}else if(k==4){
			gloss=.064;
			rough=.119;
		}else if(k==5||k==6||k==9){
			float rate=k==5?4.68:(k==6?18.:6.2);
			float phase=fract(rate*(k==5?p.x:p.y));
			float resolved=1.-smoothstep(.19,.69,rate*(k==5?span.x:span.y));
			float raised=smoothstep(.066,.249,phase)-smoothstep(.65,.804,phase);
			float ridge=1.-smoothstep(.0,.093,abs(phase-.211));
			lip=(ridge+smoothstep(.0,.17,abs(phase-.725))-1.)*resolved;
			patina*=mix(k==6?.62:.87,(k==6?.22:.697)+raised*(k==6?.62:.303)+ridge*.189,resolved);
			gloss=k==6?.28:.52;
		}else if(k==7){
			float stripe=abs(fract(2.6*(p.x+p.y))-.5);
			float blur=clamp(1.3*(span.x+span.y),.001,.25);
			patina*=mix(.128,1.,smoothstep(.25-blur,.25+blur,stripe));
		}else if(k==8){
			vec2 tile=vec2(1.35,.715);
			vec2 edge=abs(fract(p/tile+.5)-.5)*tile;
			patina*=1.-.38*close*line(edge,span,.013);
			gloss=.59;
		}else if(k==10){
			gloss=.125;
			self=base*.14;
		}else if(k==11){
			self=base*.31;
			gloss=.12;
		}else if(k==13){
			vec2 v=(UV-vec2(.607,.5))*vec2(2.,1.);
			float angle=clock*1.8;
			float ray=pow(max(.0,dot(normalize(v),vec2(cos(angle),sin(angle)))),28.);
			self=base*.52+vec3(.247,.42,.204)*ray*(1.-smoothstep(.303,.355,length(v)));
			gloss=.41;
		}else if(k==14){
			vec2 sea=p*vec2(.038,.121);
			vec3 wave=texture(grain,sea+vec2(clock*.043,.0)).rgb-.5;
			vec3 chop=texture(grain,sea*vec2(.52,.21)-vec2(.0,clock*.021)).rgb-.5;
			n=normalize(n+vec3(.21*(wave.r+chop.g),0.,.39*(wave.g+chop.b)));
			base=mix(base,mist,.19+.36*wave.g+.31*chop.b);
			self=mix(mist,sky,.51)*(.126+.153*chop.g);
			gloss=.746;
			ao=1.;
		}else if(k==15){
			float chips=1.-smoothstep(-.46,-.28,dot(specks,vec3(.66,1.,.58)));
			base=mix(base,earth,.81*chips);
			gloss=.165;
		}else if(k==16){
			vec2 px=min(UV,1.-UV)/max(fwidth(UV),vec2(.00001));
			float dist=min(px.x,px.y)*max(span.x,span.y);
			float abrasion=smoothstep(.01,.29,dot(specks,vec3(.72,.0,.36))+.38*streak.g);
			float flake=close*abrasion*(1.-smoothstep(.0,.003+.014*abrasion,dist));
			base=mix(base,vec3(.657,.68,.641),flake*.721);
			gloss=.508+.24*flake;
		}else if(k==17){
			gloss=.71;
			patina+=.17*specks.b+.12*streak.b;
			rough=.02;
		}
		if(k==0||k==5||k==9||k==16||k==17){
			float stain=smoothstep(.159,.361,streak.g+.21*specks.g)*(top?.13:.25);
			base=mix(base,vec3(.329,.207,.146),k==17?stain*.16:stain);
			if(!low){
				float brush=texture(grain,p*vec2(.075,1.87)).r-.5;
				patina+=close*brush*(k==17?.48:.23);
			}
		}
		if(fine&&k!=2&&k!=14){
			vec3 crust=texture(grain,p*.831+streak.gb*.018).rgb-.5;
			patina+=close*((k==1?.46:.23)*crust.r+.19*crust.g);
		}
		vec3 tangent=top||!side?vec3(1.,0.,0.):vec3(0.,0.,1.);
		vec3 vertical=top?vec3(0.,0.,1.):vec3(0.,1.,0.);
		n=normalize(n+(k==5?tangent:vertical)*lip*.31+
			(tangent*(specks.r+streak.b)+vertical*specks.b)*rough*close);
		base*=clamp(patina,.088,1.38);
		float edge=pow(1.-clamp(dot(n,eye),0.,1.),3.);
		float up=.5+.5*n.y;
		float diffuse=k==10?.24+.64*abs(dot(sun_dir,n)):max(.0,dot(sun_dir,n));
		gloss=clamp(gloss+.12*specks.g+.12*streak.b+.16*wet*max(n.y,.0),.01,.97);
		float specular=low?.0:pow(max(.0,dot(n,normalize(eye+sun_dir))),11.+174.*gloss*gloss);
		vec3 bounce=earth*.313*(1.-up);
		vec3 image=reflect(-eye,n);
		float sky_edge=smoothstep(-.16,.165,image.y);
		float env=.049+.152*sky_edge+.497*edge;
		if(k==17||k==2){
			float band=abs(image.y-.196-.073*image.x+.017*specks.g);
			env+=.254*(1.-smoothstep(.042,.29,band))+.201*(1.-smoothstep(.019,.074,band));
		}
		indirect=base*(fill*(.586+.66*up)+bounce);
		indirect+=mix(fill,mist,.32)*env*gloss*.81;
		direct=sun_color*(base*diffuse+gloss*specular*(.27+.28*gloss+.57*edge));
		if(k!=14){
			float footing=1.-smoothstep(-.038,.51,world.y+.076*streak.g);
			ao*=1.-.352*footing;
		}
	}
	indirect+=practical*(base*.73+.135+gloss*.194);
	indirect+=base*vec3(.119,.157,.192)*flash;
	indirect*=ao;
	direct*=sunlight*ao;
	if(low){
		indirect+=direct*.89;
		direct=vec3(.0);
	}
	vec3 peak=indirect+direct;
	float gain=1./(1.+.72*max(.0,max(peak.r,max(peak.g,peak.b))-.847));
	float distance_fog=max(.0,d-5.)*fog;
	float veil=1.-exp(-distance_fog*(.68+.67*smoothstep(39.,145.,d)));
	vec3 air=mix(mist,sky,smoothstep(1.,67.,world.y)*.39);
	air+=.105*sun_color*pow(sunset,7.)+vec3(.129,.148,.171)*flash;
	flux=direct*gain*(1.-veil);
	response=(base*.286+.067*gloss)*ao*(1.-veil);
	ALBEDO=vec3(1.);
	EMISSION=mix(indirect*gain+self,air,veil);
}

void light(){
	// The compatibility renderer combines the directional term in linear
	// light. Preserve local, short-lived muzzle and impact illumination.
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=flux*flux*ATTENUATION;
	}else{
		float angle=max(.0,dot(NORMAL,LIGHT));
		float hot=pow(max(.0,dot(NORMAL,normalize(VIEW+LIGHT))),28.);
		DIFFUSE_LIGHT+=(response*angle+hot*.096)*LIGHT_COLOR*min(ATTENUATION,1.)*.558;
	}
}
