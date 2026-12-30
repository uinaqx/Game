shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, fog_disabled;

// One opaque surface packet. COLOR.a is Fabric.Finish, UV is local to a face
// except on animated fans and the separately batched lettering.
uniform bool fine_light=false;
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform sampler2D bounce_map : filter_linear, repeat_disable;
uniform vec4 atlas = vec4(30.,480.,96.,1248.);
uniform float clock=0.;
uniform bool morning=false;
uniform vec3 key_dir;
uniform vec3 key_color;
uniform vec3 shade_color;
uniform vec3 mist;
uniform vec3 work_light = vec3(.95,.82,.69);
uniform vec3 tube_light = vec3(.74,.81,.79);
uniform vec3 horizon_tint;
uniform float falloff;
uniform float wet;
uniform bool shadows=false;
uniform bool interior=false;
uniform bool budget=false;
varying vec3 ws;
varying vec3 normal_ws;
varying flat vec3 face_axis;
varying vec3 sun_flux;
varying vec3 transient;

void vertex(){
	if(abs(COLOR.a*255.-12.)<.25){
		float a=clock*(abs(VERTEX.z)>12.?1.86:-4.17);
		VERTEX.xy=UV+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-UV);
	}
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	face_axis=abs(normal_ws);
	// Old marine paint loses chroma first on blue sheet and bright trim.
	// Retain signal lenses, planted foliage and the scraped pipe stripe.
	float finish=round(COLOR.a*255.);
	float steel=smoothstep(-.04,.12,COLOR.b-COLOR.r);
	float fade=.18+.45*steel;
	if(finish==3.||finish==10.||finish==13.)fade=.08;
	if(finish==0.&&COLOR.r>.91&&COLOR.g>.66&&COLOR.b<.18)fade=.0;
	COLOR.rgb=mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.28,.61,.11))),fade);
}

// XYZ irradiance cells measure .5 x .625 x .5 m. Hardware bilinear sampling
// handles XZ; interpolate Y explicitly to keep the atlas usable in WebGL.
vec3 irradiance(vec3 p){
	vec2 xz=(p.xz+vec2(16.,atlas.x))*2.;
	vec2 cell=clamp(xz,vec2(.5),vec2(63.5,atlas.z-.5));
	vec2 border=abs(xz-cell);
	float outside=smoothstep(.0,6.,max(max(border.x,border.y),p.y-12.));
	if(outside>=1.)return vec3(.94,0.,0.);
	float level=clamp((p.y-.23)*1.6,.0,18.999);
	vec2 band=floor(level)+vec2(0.,1.);
	vec2 u=(mod(band,5.)*64.+cell.x)/320.;
	vec2 v=(floor(band*.2)*atlas.z+cell.y+atlas.y)/atlas.w;
	vec3 a=texture(bounce_map,vec2(u.x,v.x)).rgb;
	vec3 b=texture(bounce_map,vec2(u.y,v.y)).rgb;
	return mix(mix(a,b,fract(level)),vec3(.94,0.,0.),outside);
}

vec3 coating(int k,vec2 uv,vec3 base,vec3 eye,float depth,out vec3 sun,out vec3 flash){
	vec3 n=normalize(normal_ws);
	bool floor_face=abs(ws.y)<.045&&n.y>.95;
	bool side=face_axis.x>face_axis.z;
	bool horizontal=face_axis.y>max(face_axis.x,face_axis.z);
	vec2 coord=horizontal?ws.xz:vec2(side?ws.z:ws.x,ws.y);
	vec2 footprint=fwidth(coord);
	vec3 grain=texture(weave,coord*.249).rgb;
	if(k==3){
		// Emissive diffusers skip the two light probes and the specular
		// model. Dark jambs remain visible around each frosted light.
		float power=smoothstep(.52,.99,max(base.r,max(base.g,base.b)));
		vec2 jamb=abs(uv-.5);
		float border=smoothstep(.31,.53,max(jamb.x,jamb.y));
		sun=vec3(.0);
		flash=base*.278+.02;
		return base*(.708+.385*power+.143*(grain.g-.51)-(.208-.143*power)*border);
	}
	vec3 streak=budget?grain:texture(weave,coord.yx*vec2(.094,.356)+vec2(.76,.21)).rgb;
	float macro=grain.g-.51;
	float scratches=grain.b-.49;
	float speckle=grain.r-.5;
	float runs=streak.b-.5;
	float detail=1.-smoothstep(7.,28.,depth);
	float grime=.988+.223*macro+.153*speckle+.12*scratches+.111*runs;
	float gloss=.44;
	float self_light=.0;
	float bump=.05;
	float lip=.0;
	if(k==1&&!floor_face){
		// Board edges, recessed form ties and silty staining on poured walls.
		vec2 tile=abs(fract(coord*vec2(.42,.84)+.5)-.5)*vec2(2.381,1.19);
		float seam=min(tile.x,tile.y);
		float tie=length(tile-vec2(.246,.183));
		float aa=clamp(.5*max(footprint.x,footprint.y),.006,.038);
		float joint=(1.-smoothstep(.01-aa,.01+aa,seam))*min(1.,.011/aa);
		float socket=1.-smoothstep(.012,.029,tie);
		grime+=.321*speckle+.231*macro+.19*runs+.129*(streak.g-.54);
		float stain=smoothstep(.58,.84,streak.g+.27*scratches);
		base*=mix(vec3(1.),vec3(.82,.762,.702),stain);
		grime*=1.-detail*(.31*joint+.57*socket);
		grime*=.73+.27*smoothstep(.0,1.19,ws.y+.42*macro+.47*runs);
		gloss=.089;
		bump=.22;
	}else if(k==2){
		// Smoked glass retains a dark interior behind an oblique sky reflection.
		vec3 image=reflect(-eye,n);
		float aperture=smoothstep(-.094,.081,image.y+macro*.031);
		float band=abs(image.y-.137-.069*image.x+.023*scratches);
		float tube=1.-smoothstep(.009,.037,band);
		float edge=1.-smoothstep(.019,.123,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
		base=mix(base*.627,mist,.064+.287*aperture);
		base*=1.-.173*edge;
		// Side-lit salt streaks on the seaward glazing.
		if(!interior)base+=mist*(.033+.089*aperture)*wet*streak.g;
		base+=shade_color*tube*(.213+.247*streak.g);
		grime=.947+.227*runs+.058*speckle;
		gloss=.91;
		self_light=.128;
		bump=.018;
	}else if(k==4){
		gloss=.081;
		grime*=.98+.14*speckle;
		bump=.14;
	}else if(k==5||k==6||k==9){
		// Folded sheet, grille and shutter sections have different profiles.
		float phase=k==5?coord.x*4.68:coord.y*(k==6?18.:6.2);
		float h=fract(phase);
		float resolved=1.-smoothstep(.19,.69,k==5?footprint.x*4.68:footprint.y*(k==6?18.:6.2));
		float raised=smoothstep(.066,.249,h)-smoothstep(.65,.804,h);
		float ridge=1.-smoothstep(.0,.093,abs(h-.211));
		float bevel=ridge-(1.-smoothstep(.0,.17,abs(h-.725)));
		lip=resolved*bevel;
		grime*=mix(k==6?.62:.87,(k==6?.22:.697)+raised*(k==6?.62:.303)+ridge*.189,resolved);
		gloss=k==6?.28:.503;
	}else if(k==7){
		float phase=2.6*(coord.x+coord.y);
		float bar=abs(fract(phase-.25)-.5);
		float aa=clamp(1.34*(footprint.x+footprint.y),.004,.25);
		float hazard=1.-smoothstep(.25-aa,.25+aa,bar);
		grime*=mix(.129,1.,hazard)*(.95+.23*scratches+.29*speckle);
		gloss=.29;
	}else if(k==8){
		vec2 panel=abs(fract(coord*vec2(.74,1.4)+.5)-.5);
		float joint=1.-smoothstep(.0,.018,min(panel.x,panel.y));
		grime*=1.-.38*joint*detail;
		gloss=.59;
		bump=.023;
	}else if(k==10){
		gloss=.183;
		self_light=.135;
	}else if(k==13){
		vec2 p=(uv-vec2(.607,.5))*vec2(2.,1.);
		float q=clock*1.8;
		float beam=max(.0,dot(normalize(p),vec2(cos(q),sin(q))));
		float head=pow(beam,28.)*(1.-smoothstep(.303,.355,length(p)));
		base+=head*vec3(.247,.42,.204);
		self_light=.51+.026*detail*cos(coord.y*268.);
		gloss=.43;
	}else if(k==14){
		float drift=clock*.057;
		vec2 sea=vec2(coord.x*.04,coord.y*.195);
		vec3 wave=texture(weave,sea+vec2(drift,.0)).rgb;
		float chop=texture(weave,sea*vec2(.531,.17)-vec2(.0,drift)).g-.44;
		base=mix(base,mist,.164+.26*wave.b+.374*chop);
		self_light=.12+smoothstep(.51,.89,wave.r+.11*chop)*.23;
		gloss=.79;
		bump=.267;
	}else if(k==15||floor_face&&k==1){
		// Scuffs expose the darker substrate. Keeping the whole batch
		// opaque lets the depth test reject hidden fragments before shading.
		if(k==15){
			float chips=1.-smoothstep(-.52,-.31,speckle*.7+macro+scratches*.63);
			base=mix(base,vec3(.368,.377,.359),chips*.81);
		}
		grime=clamp(.93+.62*macro+.38*speckle+.48*scratches,.42,1.22);
		gloss=.18;
	}else if(k==11){
		self_light=.4;
		gloss=.12;
	}else if(k==16){
		// Abraded enamel along folded edges; footprint controls the narrow
		// exposed rim while two scales of pigment break up the outline.
		vec2 distance_px=min(uv,1.-uv)/max(fwidth(uv),vec2(.00001));
		float pixel=max(footprint.x,footprint.y);
		float edge=min(distance_px.x,distance_px.y)*pixel;
		float abrasion=smoothstep(.49,.81,grain.r*.68+.37*streak.g+.32*scratches+.15*runs);
		float scratch=1.-smoothstep(.0,.003+abrasion*.014,edge);
		float chip=detail*abrasion*scratch*.704;
		base=mix(base,vec3(.586,.62,.603),chip);
		grime+=.19*scratches+.16*runs;
		gloss=.53+.22*chip;
	}else if(k==17){
		gloss=.71;
		grime=.972+.274*scratches+.16*runs;
		bump=.02;
	}

	// Drawn metal and enamel retain directional scuffs and brown runoff
	// on vertical skins. Fixed world scale avoids stretching long rails.
	if(k==0||k==5||k==16||k==17||k==9){
		float brush=scratches;
		if(!budget&&detail>.0){
			brush=texture(weave,coord*vec2(.073,1.83)).r-.5;
		}
		float patina=smoothstep(.56,.84,streak.g+.27*macro+.16*speckle);
		float stain=patina*(horizontal?.13:.33)*(k==17?.16:1.);
		base=mix(base,vec3(.327,.204,.139),stain);
		grime+=detail*brush*(k==17?.55:.26);
		gloss*=1.-stain+.23*brush;
	}
	vec3 field=irradiance(ws+n*.38);
	if(fine_light){
		// Bring the diffuse probe back towards the surface in recesses. The
		// wider tap preserves spill from a real strip light above the object.
		vec3 near_field=irradiance(ws+n*.207);
		field.r*=.78+.22*near_field.r;
		field.gb=mix(field.gb,near_field.gb,.312);
		// A second scale of deposits is strongest in damp concrete pores,
		// sparse on painted steel, absent on glass and illuminated signs.
		if(k!=2&&k!=13&&k!=14&&!floor_face){
			vec3 deposit=texture(weave,coord*vec2(.807,.731)+streak.gb*.018).rgb;
			float tooth=k==1?.41:.193;
			float pit=detail*(.5-deposit.r)*tooth;
			grime*=1.-pit+.21*detail*(deposit.g-.5);
			gloss*=1.-max(.0,pit)-.13*(1.-field.r);
			bump*=1.+.73*detail*(deposit.g-.28);
		}
	}
	float occlusion=clamp(.1+.9*field.r,.19,1.);
	float riser=1.-smoothstep(-.04,.58,ws.y+.116*runs);
	if(!floor_face){
		grime*=1.-riser*.293;
		occlusion*=1.-riser*.268;
	}
	// Fine variance breaks up broad highlights without noisy geometry.
	float relief=detail*(budget?.0:1.);
	vec3 tangent=horizontal||!side?vec3(1.,0.,0.):vec3(0.,0.,1.);
	vec3 vertical=horizontal?vec3(0.,0.,1.):vec3(0.,1.,0.);
	n=normalize(n+relief*bump*(tangent*(speckle+runs)+vertical*scratches)
		+(k==5?tangent:vertical)*lip*.31);
	gloss=clamp(gloss+detail*(.23*macro+.14*runs)+wet*max(n.y,0.)*.12,.01,.96);
	float facing=max(.0,dot(n,eye));
	float edge_view=max(.0,1.-facing);
	float fresnel=edge_view*edge_view*edge_view;
	float up=n.y*.5+.5;
	float light_angle=dot(key_dir,n);
	float direct=k==10?abs(light_angle)*.65+.22:max(.0,light_angle);
	vec3 paint=base*clamp(grime,.095,1.37);
	vec3 ceiling=shade_color*(.455+.838*up);
	vec3 floor_bounce=vec3(.123,.094,.074)*(1.-up);
	vec3 pools=.86*(field.g*work_light+field.b*tube_light);
	if(morning)pools*=interior?.734:.577;
	if(k==2)pools*=.346;
	vec3 ambient=paint*(ceiling+floor_bounce);
	ambient+=pools*(paint*(.65+.436*up)+.092+.146*gloss);
	vec3 image=reflect(-eye,n);
	float horizon=smoothstep(-.18,.19,image.y);
	float reflection=.043+.109*horizon+.539*fresnel;
	if(k==17||k==2){
		// A brushed-metal strip catches the overhead light as the eye moves.
		float reflected_strip=abs(image.y-.194-.072*image.x);
		reflection+=.307*(1.-smoothstep(.04,.326,reflected_strip));
		reflection+=.176*(1.-smoothstep(.012,.078,reflected_strip));
	}
	ambient+=(shade_color*.71+.261*pools)*gloss*reflection;
	// Exposed horizontal edges take a narrow rim from the nearest
	// practical, including on the unshadowed battery preset.
	ambient+=pools*gloss*fresnel*(.077+.326*up);
	if(fine_light){
		// Sample the first metre along the reflected direction. This ties
		// the coloured glint to local fixtures instead of a single sky tint.
		vec3 source=irradiance(ws+n*.27+image*.866);
		vec3 glint=source.g*work_light+source.b*tube_light;
		float metal=(k==17||k==16||k==2)?.29:.109;
		ambient+=glint*gloss*metal*(.27+.73*fresnel)*(.64+.57*up);
		ambient+=paint*floor_bounce*(1.-field.r)*.96;
		ambient*=.977+.088*smoothstep(.26,.87,field.r);
	}
	ambient=(ambient+(wet>.74?.029:.008)*shade_color)*occlusion*(morning?.941:.847)+paint*self_light;
	float shine=.0;
	if(!budget){
		float half_angle=max(.0,dot(n,normalize(eye+key_dir)));
		shine=pow(half_angle,9.+gloss*gloss*167.)*gloss*(.29+.38*gloss+.49*fresnel);
	}
	sun=key_color*(paint*direct+shine)*(.668+.46*occlusion);
	if(floor_face){
		vec2 texel=clamp((ws.xz+vec2(16.,atlas.x))*10.,vec2(.5),vec2(319.5,atlas.z*5.-.5));
		vec3 ground=texture(bounce_map,texel/vec2(320.,atlas.w)).rgb;
		float occluded=morning?ground.b:ground.g;
		ambient*=.83*(.36+.64*ground.r)*(1.-.19*occluded);
		sun*=.769*(.27+.73*ground.r);
		if(!shadows)sun*=1.-.67*occluded;
	}
	if(!shadows){
		ambient+=sun*(.44+.39*occlusion);
		sun=vec3(0.);
	}
	// Compress only the shoulder of sunlit white trim and polished steel.
	vec3 peak=ambient+sun;
	float excess=max(.0,max(peak.r,max(peak.g,peak.b))-.812);
	float gain=1./(1.+(fine_light?.91:.68)*excess);
	sun*=gain;
	flash=paint*.278+gloss*.046;
	return ambient*gain;
}

void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-ws;
	float depth=max(.025,length(eye));
	eye/=depth;
	vec3 sun;
	vec3 flash;
	vec3 ambient=coating(int(COLOR.a*255.+.5),UV,COLOR.rgb,eye,depth,sun,flash);
	float haze=1.-exp(-falloff*max(.0,depth-3.45));
	haze*=mix(.67,1.,smoothstep(9.,47.,depth));
	if(fine_light){
		// Keep the far silhouette while recovering contrast in the first bay.
		haze*=mix(.64,1.,smoothstep(6.,36.,depth));
	}
	sun_flux=sun*(1.-haze);
	transient=flash*(1.-haze);
	ALBEDO=vec3(1.);
	vec3 air=mist;
	if(!interior){
		float far_depth=smoothstep(25.,109.,depth);
		air=mix(mist,horizon_tint,far_depth*.75);
		air*=1.-smoothstep(1.,27.,ws.y)*.26;
		float towards=max(.0,dot(-eye,key_dir));
		air+=key_color*pow(towards,6.)*(morning?.41:.121);
	}
	EMISSION=mix(ambient,air,haze);
}

void light(){
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=sun_flux*sun_flux*ATTENUATION;
	}else{
		float cosine=max(.0,dot(NORMAL,LIGHT));
		float hot=pow(max(.0,dot(NORMAL,normalize(VIEW+LIGHT))),26.);
		DIFFUSE_LIGHT+=(transient*cosine+hot*.085)*LIGHT_COLOR*min(ATTENUATION,1.)*.558;
	}
}
