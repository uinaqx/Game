// Enamel, brushed steel, status lamps and polished resin. Only the non-physical
// false bunker has the retreating edge. No post effect samples the framebuffer.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 cue = vec4(0.,0.,0.,1.); // clock, admitted, scanner, practical power
uniform vec4 signal_lights = vec4(0.); // pulse, acuity, false-to-real, exposure
uniform vec4 shadow = vec4(0.,1.,0.,-3.);
uniform float veil = 0.;
uniform float fidelity = 1.;
uniform float injection = 0.;
uniform sampler2D occlusion : filter_linear_mipmap, repeat_disable;
uniform vec4 contact;
uniform float pressing;
uniform vec3 sidearm = vec3(0.);
varying vec3 wp;
varying vec3 local;

float grain(vec2 q) {
	vec3 p=fract(vec3(q.xyx)*vec3(.123,.113,.127));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float soot(vec2 q) {
	vec2 u=floor(q);
	vec2 v=fract(q); v=v*v*(3.-2.*v);
	return mix(mix(grain(u),grain(u+vec2(1.,0.)),v.x),mix(grain(u+vec2(0.,1.)),grain(u+1.),v.x),v.y);
}

void vertex() {
	local=VERTEX;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	// Echo surfaces peel back from the floor and the pressure plate.
	float cut=1.;
	if(veil>.5 && signal_lights.z>.001) {
		cut=(4.2-wp.y+abs(wp.x)*.386+0.13*(wp.z+2.5)+.168*sin(1.34*wp.z+wp.x*3.))*.19-signal_lights.z*1.14;
		// Different rows of the false image de-synchronise at the moving edge.
		float fault=(grain(vec2(floor(wp.y*42.),floor(cue.x*11.)))-.5)*.029;
		cut+=fault;
		if(cut<0.)discard;
	}
	int kind=int(UV.x+.1);
	vec3 base=COLOR.rgb;
	vec3 light=vec3(0.);
	vec2 face=vec2(local.x+.42*local.z,local.y+.81*local.z);
	float rough=.61;
	float steel=.06;
	float spec=.205;
	float surface=fidelity>.5 ? soot(face*5.)-.5 : .0;
	vec2 footprint=fwidth(face);
	float pix=max(footprint.x,footprint.y);
	float coverage=1.-smoothstep(.002,.0075,pix);
	float dust=(grain(floor(face*222.8))-.5)*coverage;
	float gloss=(grain(floor(face*vec2(5.47,318.22)))-.5)*coverage;
	vec3 normal=normalize(NORMAL);
	if(dot(normal,VIEW)<0.)normal=-normal;
	NORMAL=normal;
	vec3 ray=(INV_VIEW_MATRIX * vec4(reflect(-VIEW,normal),0.)).xyz;
	float fresnel=pow(1.-clamp(dot(VIEW,normal),0.,1.),3.);
	float pulse=signal_lights.x;
	float clarity=signal_lights.y;
	float power=cue.w;
	float key=clamp(.23+.34*wp.y,.17,1.);
	float grazing=pow(abs(dot(ray,normalize(vec3(.43,.56,.67)))),14.);
	float shade=mix(.29,1.,smoothstep(.018,.93,COLOR.a));
	float lamp_side=abs(wp.x);
	vec3 view_normal=(INV_VIEW_MATRIX*vec4(normal,0.)).xyz;
	float stripes=pow(max(.0,sin(ray.y*12.55+ray.x*1.5)),12.);
	base*=1.+dust*.048+surface*.125;
	if(kind==1||kind==12||kind==18||kind==25){
		float streak=(1.-smoothstep(.035,.18,abs(ray.y+.317*ray.x-.71+gloss*.042)))*.23;
		float beam=1.-smoothstep(.027,.137,abs(abs(ray.x)+.127*ray.y-.62+gloss*.027));
		vec3 tint=kind==12 ? vec3(1.,.60,.286) : vec3(.624,.828,.944);
		rough=.39+dust*.07+gloss*.1;
		steel=.48;
		spec=.386;
		base*=.94+gloss*.071;
		light+=tint*(.158*fresnel+.213*grazing+.03*stripes+streak+.062*beam);
		light+=vec3(.189,.096,.031)*pow(max(ray.x,0.),11.)*(1.-signal_lights.z);
		if(kind==18){
			// Cylindrical, not planar. The bands follow the rod radius.
			float band=pow(max(.0,.5+.5*sin(ray.y*14.-ray.x*1.6)),7.);
			float oil=soot(face*vec2(96.,21.))-.5;
			float cutline=(1.-smoothstep(.02,.19,abs(ray.z+.266+oil*.032)));
			base*=.86+.29*oil;
			light+=mix(vec3(.49,.73,.89),vec3(1.,.74,.43),step(.2,ray.y))*(band*.186+cutline*.33);
			light+=vec3(.36,.45,.47)*pow(max(0.,1.-abs(ray.z-.14)),21.);
			rough=.218+oil*.11+gloss*.049;
			steel=.71;
		}
		if(kind==25){
			base*=.87+soot(face*vec2(19.7,3.14))*.23;
			light*=.65;
			rough=.58;
		}
	} else if(kind==2) {
		base*=.91+surface*.24+dust*.1;
		rough=.82;
	} else if(kind==3) {
		// Fine joints, reflected overhead lights, painted strip reflections.
		vec2 f=wp.xz+.5;
		vec2 off=abs(fract(f)-.5);
		vec2 aa=min(vec2(.035),fwidth(f));
		vec2 joint=smoothstep(vec2(.493)-aa,vec2(.498)+aa,off);
		float seams=max(joint.x,joint.y);
		float ao=1.-.7*(1.-smoothstep(.0,.4,abs(wp.z)));
		ao*=.27+.73*smoothstep(.0,.26,abs(wp.z-.864)+max(2.21-abs(wp.x),.0));
		ao*=1.-.81*(1.-signal_lights.z)*(1.-smoothstep(.74,1.76,abs(abs(wp.x)-2.22)))*step(wp.z,-1.);
		ao*=1.-.28*exp(-abs(wp.z+1.39)*1.62);
		if(sidearm.z>.001) {
			vec2 run=vec2(-.542,-.841);
			vec2 delta=wp.xz-sidearm.xy-run*.101;
			vec2 axes=vec2(dot(delta,run)/.245,dot(delta,vec2(-run.y,run.x))/.098);
			ao*=1.-.714*exp(-dot(axes,axes)*1.5)*sidearm.z;
		}
		if(wp.z<-.84 && signal_lights.z>.001){
			vec2 uv=vec2(wp.x,wp.z+6.)/11.+.5;
			float bounce=texture(occlusion,uv).r;
			ao*=mix(1.,.111+.889*bounce,signal_lights.z);
			vec2 neck=(wp.xz-contact.xy)/vec2(.302,.39);
			vec2 hand=(wp.xz-contact.zw)/vec2(.107,.236);
			ao*=1.-pressing*max(.784*exp(-dot(neck,neck)),.71*exp(-dot(hand,hand)));
		}
		vec2 da=(wp.xz-shadow.xy)/vec2(.65,.54);
		vec2 db=(wp.xz-shadow.zw)/vec2(.53,mix(.53,1.12,clarity));
		ao*=max(.09,1.-.93*max(exp(-dot(da,da)*1.46),exp(-dot(db,db)*1.46)));
		vec2 tap=floor(f);
		rough=.366+surface*.104+dust*.113;
		spec=.31;
		steel=.105;
		vec2 sky=wp.xz+ray.xz*min(34.,3.7/max(ray.y,.066));
		vec2 p=sky+vec2(surface*.19+gloss*.044,dust*.073+surface*.218);
		float back=1.-smoothstep(.04,.59,abs(fract((p.y+1.13)/2.628)-.5)*2.628);
		float front=1.-smoothstep(.04,.67,abs(fract((p.y-.785)/1.96)-.5)*1.96);
		float lamps=p.y<-.89 ? back*(1.-smoothstep(.68,1.19,abs(abs(p.x)-1.74))) : front*(1.-smoothstep(.61,1.46,abs(p.x)));
		vec2 wall=wp.xy+ray.xy*(-4.72-wp.z)/min(ray.z,-.07);
		float mask=(1.-signal_lights.z)*(1.-smoothstep(.06,.45,abs(abs(wall.x)-1.87)))*(1.-smoothstep(1.21,1.86,abs(wall.y-1.92)));
		light+=mix(vec3(.098,.187,.197),vec3(.52,.738,.758),.64*lamps)*(.21+fresnel*.76)*power;
		light+=vec3(.258,.124,.064)*mask*power;
		float bus=1.-smoothstep(.07,.38,abs(abs(p.x)-1.78));
		float amber=1.-smoothstep(.0,.19,abs(p.x-1.183));
		light+=vec3(.165,.068,.021)*(bus*(1.-signal_lights.z)+.41*amber)*(1.-smoothstep(0.,1.46,abs(wp.z+3.)));
		light+=vec3(.041,.094,.108)*signal_lights.z*power*(1.-smoothstep(.09,1.,abs(wp.x+.018)));
		base*=.58+.119*grain(tap)+surface*.114;
		if(fidelity>.5){
			float polish=soot(wp.xz*vec2(.92,17.3)+.318*surface);
			float scratch=(1.-smoothstep(.0,.19,abs(polish-.52)))*coverage;
			base*=1.+.031*scratch;
			float stripe=(1.-smoothstep(.38,1.313,abs(abs(p.x)-1.718)));
			light+=stripe*power*(.418+fresnel*.68)*vec3(.084,.119,.138)*(1.-.31*polish);
			float chip=(1.-smoothstep(.005,.08,abs(fract((wp.x+wp.z)*2.39+polish*.041)-.5)))*.013;
			light+=chip*coverage*polish;
		}
		base*=ao*(1.-.48*seams);
		light*=ao*(1.-.52*seams);
		key=.83;
	} else if(kind==4) {
		light=base*power*1.235;
		base*=.074;
	} else if(kind==5) {
		rough=.145;
		spec=.67;
		light+=vec3(.57,.79,.86)*(.28*fresnel+.19*grazing+.054*stripes);
	} else if(kind==6) {
		light=mix(vec3(1.,.474,.114),vec3(.331,1.,.778),cue.y)*clamp(power,.14,1.);
		base*=.03;
	} else if(kind==7) {
		light=vec3(1.,.235,.066)*(.56+.325*pulse);
		base*=.095;
	} else if(kind==8) {
		light=base*max(.36,cue.z*1.14);
		base*=.12;
	} else if(kind==9) {
		base*=.62;
		spec=.12;
		rough=.83;
	} else if(kind==10) {
		rough=.24;
		spec=.146;
		base*=1.-.12*max(0.,sin(local.y*835.));
		light=base*.54;
	} else if(kind==11) {
		light=base*.65;
	} else if(kind==13 || kind==14) {
		float edge=1.-smoothstep(.137,.181,abs(local.x));
		vec3 admit=mix(vec3(.984,.472,.11),vec3(.186,.942,.745),cue.y);
		if(kind==13){
			float glass=pow(max(0.,1.-abs(ray.x+ray.y+.179)),13.);
			light+=vec3(.116,.253,.292)*(.218+glass*.236+.22*edge);
			light+=admit*(.119+.084*cue.z)*edge;
			light*=1.-.088*cos(local.y*1341.);
			rough=.193;
			spec=.184;
		} else {
			float x=.5+local.x/.279;
			float loaded=1.-smoothstep(cue.y+.21*cue.z,cue.y+.21*cue.z+.016,x);
			light=admit*(.173+.811*loaded)*(1.-.48*step(.904,fract(23.*x)));
			base*=.07;
		}
	} else if(kind==15) {
		vec2 eye=local.xy-vec2(0.,.089);
		float d=length(eye);
		float ring=smoothstep(.021,.025,d)*(1.-smoothstep(.027,.033,d));
		float blink=exp(-127.*abs(eye.y-.055*cos(cue.x*3.1)));
		float sheen=pow(max(0.,1.-abs(ray.y+.074+2.14*eye.x)),9.);
		light+=vec3(.051,.235,.317)*(.23+.719*ring+sheen);
		light+=vec3(.11,.96,1.)*blink*cue.z;
		spec=.52;
		rough=.1;
	} else if(kind==16){
		vec2 grid=vec2(local.z+local.x,local.y);
		float x=grid.x*15.;
		float y=grid.y*41.+.68*sin(x*3.);
		float tick=smoothstep(.283,.31,fract(x))*(1.-smoothstep(.31,.53,fract(x)));
		float readout=(1.-smoothstep(.039,.25,abs(fract(y+tick*.32)-.5)));
		float phase=fract(.42*cue.x-grid.x*2.5);
		light+=vec3(.173,.761,.687)*readout*(1.-smoothstep(.01,.56,phase))*.862;
		light+=base*.56;
	} else if(kind==17 || kind==20 || kind==19){
		float nap=grain(floor(face*522.));
		base*=.955+(.08*nap-.04)*coverage;
		rough=.821;
		spec=.118;
		if(kind==17)base*=.91+surface*.074;
		if(kind==20){
			vec2 linen=face*371.;
			float w=sin(linen.x)*cos(linen.y);
			base*=1.+coverage*.083*w;
			light+=vec3(.062,.089,.093)*fresnel;
		}
	} else if(kind==21) {
		vec2 uv=vec2(wp.z+4.46,3.428-wp.x)/vec2(2.595,1.541)+.5;
		float desk=texture(occlusion,uv).g;
		shade*=.13+.87*desk;
		base*=.896+.071*surface+.04*dust;
		float reveal=pow(max(.0,1.-abs(ray.x+ray.y*1.91-.867)),12.);
		light+=vec3(.106,.197,.193)*(.593*reveal+.131);
		rough=.493;
		spec=.21;
	} else if(kind==22) {
		vec2 q=vec2(local.z+4.46,local.y);
		vec2 grid=abs(fract(q*vec2(17.,19.))-.5);
		light+=base*(.58+.049*cos(local.y*837.));
		light+=vec3(.019,.043,.049)*smoothstep(.415,.48,max(grid.x,grid.y));
		light+=vec3(.029,.083,.119)*(.33+.67*(1.-smoothstep(.18,.71,length(q-vec2(.0,1.527)))));
		light+=vec3(.071,.121,.137)*pow(max(.0,1.-abs(ray.y+.746*ray.z-.44)),22.);
		spec=.171;
		rough=.24;
	} else if(kind==23){
		float life=1.-smoothstep(.271,.768,injection);
		float level=1.-smoothstep(.9,1.,abs(local.x*87.));
		light=mix(vec3(.201,.877,.682),vec3(.997,.232,.084),life)*(.272+.641*level+.067*pulse);
		base*=.03;
	} else if(kind==24){
		float scale=(.5+.5*sin(local.x*5187.))*(1.-smoothstep(.002,.003,abs(local.y-.004)));
		float trail=1.-smoothstep(.021-.018*injection,.023-.018*injection,local.x);
		light+=vec3(.81,.371,.12)*(.11+.43*trail)*(.927-.3*scale);
		light+=vec3(.27,.418,.483)*pow(max(.0,1.-abs(ray.z-.287)),12.);
		base*=.58+.106*scale;
		rough=.18;
		steel=.23;
	}
	if(veil>.5 && wp.y>.04)light+=vec3(.194,.228,.243)*(1.-smoothstep(.003,.025,cut));
	light+=base*(.055+.08*key);
	if(kind<=2 || kind==12 || kind==18 || kind==25){
		base*=.73+.27*key;
		light*=.74+.26*key;
		light+=base*vec3(.48,.73,.72)*signal_lights.w;
	}
	if(kind<=2||kind==5||kind==12||kind==18||kind==25){
		// Emergency wash comes from the rails. The outside of a gate gets
		// warm spill, its inside a chilled reflection from the examination bay.
		float status=step(.0,wp.z);
		float bay=exp(-abs(lamp_side-2.29)*2.69-abs(wp.z-1.39)*3.94);
		float lock=1.-smoothstep(.08,.46,length(vec2(wp.x,wp.y-1.86)));
		vec3 admit=mix(vec3(.986,.474,.164),vec3(.158,.981,.738),cue.y);
		light+=admit*(bay*.17+lock*.172*status)*power;
		float border=length(vec2(lamp_side-1.75,wp.z+4.24));
		float gate=1.-smoothstep(.062,1.11,border);
		float safety=pow(max(0.,1.-abs(lamp_side-.1)),5.);
		light+=vec3(.486,.198,.054)*(gate*.66+.24*safety*step(wp.z,-3.74))*power*(1.-signal_lights.z);
		vec3 cool=vec3(.078,.251,.349);
		float shower=1.-smoothstep(.0,1.175,abs(abs(wp.x)-1.76));
		float pools=1.-smoothstep(.11,1.051,abs(fract((wp.z+1.112)/2.628)-.5)*2.628);
		light+=cool*(.378+.224*view_normal.y)*shower*pools*power*signal_lights.z;
		float blue=1.-smoothstep(.0,3.73,length(vec2(wp.x-.37,wp.z+10.56)));
		float gold=1.-smoothstep(.0,1.86,length(wp-vec3(2.821,1.368,-7.19)));
		light+=(cool*blue*.64+vec3(.586,.262,.071)*gold)*power*signal_lights.z;
		if(wp.z<0.){
			float lens=1.-smoothstep(.05,.46,length(wp-vec3(3.481,1.29,-4.512)));
			light+=cool*lens*.41;
		}
	}
	if(kind<=2 && wp.z< -1.1 && signal_lights.z>.0){
		float lamp=1.-smoothstep(.103,1.871,length(wp-vec3(-1.36,1.927,-5.734)));
		float table=1.-smoothstep(.0,1.522,length(wp-vec3(3.173,1.943,-4.336)));
		float lab=1.-smoothstep(.04,1.561,length(wp-vec3(-4.124,1.55,-3.414)));
		light+=vec3(.069,.169,.216)*power*signal_lights.z*(.871*lamp+.711*table+.515*lab);
	}
	if(kind!=3){
		base*=shade;
		light*=.19+.81*shade;
	}
	if(!OUTPUT_IS_SRGB){
		base=pow(max(base,vec3(0.)),vec3(2.2));
		light=pow(max(light,vec3(0.)),vec3(1.9));
	}
	ALBEDO=base;
	EMISSION=light;
	METALLIC=steel;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
