shader_type spatial;
render_mode cull_disabled,specular_disabled,ambient_light_disabled,fog_disabled;

// Probe the actual working lights over each deck. Wet surfaces reflect the
// same lamp positions; no extra viewport or per-bulb shadow render is needed.
uniform sampler2D wear : filter_linear_mipmap,repeat_enable;
uniform sampler2D stencil : filter_linear_mipmap_anisotropic,repeat_disable;
uniform int sector=0;
// Reuse the final landing during a handoff. The object-to-probe mapping
// keeps the original surface texture, reflections and light positions.
uniform bool threshold=false;
uniform vec3 landing_shift=vec3(0.0);
uniform float ride_view=0.;
uniform float reveal=1.;
uniform mat4 to_landing=mat4(1.0);
uniform vec4 sill=vec4(0.0);
uniform bool warning=false;
uniform bool shadows=false;
uniform bool budget=true;
uniform bool fine=false;
uniform float lift=0.;
uniform vec3 key_dir;
uniform vec3 player;
uniform float clock;
uniform float access;
uniform float plant=0.;
uniform vec3 plant_at=vec3(0.);
uniform vec3 mist;
uniform vec3 ambient;
uniform vec3 fill;
uniform vec4 sources[8];
uniform vec4 beacons[4];
varying vec3 ws;
varying vec3 model;
varying vec3 wn;
varying vec3 bounce;
varying vec3 sun;
varying vec3 transient;
varying vec3 emergency;
varying vec3 direct;

float sq(float a){return a*a;}
float band(float x,float radius,float blur){
	return 1.-smoothstep(radius-blur,radius+blur,abs(x));
}
float wave(){
	return .67+.33*sin(clock*4.5);
}
float near_floor(vec3 d){
	return 1.-smoothstep(.11,.55,abs(d.y));
}
float heel(vec3 d){
	vec2 q=d.xz;
	float contact=1.-smoothstep(.014,.331,dot(q,q));
	q-=vec2(.152,.065);
	float skirt=1.-smoothstep(.018,1.37,dot(q,q)*1.41);
	return 1.-near_floor(d)*(.41*contact+.238*skirt);
}
float body(vec3 d){
	vec2 offset=-key_dir.xz*(1.56/key_dir.y);
	float t=clamp(dot(offset,d.xz)/dot(offset,offset),.0,1.);
	return 1.-.391*near_floor(d)*band(length(d.xz-t*offset),.207,.149+.19*t);
}
float gap(vec2 uv,float line_width){
	vec2 nearest=abs(fract(uv+.5)-.5);
	vec2 px=max(fwidth(uv),vec2(.00016));
	vec2 weight=clamp((.5*px+line_width-nearest)/px,vec2(.0),min(vec2(1.),2.*line_width/px));
	return max(weight.x,weight.y);
}
void vertex(){
	// A single car surface contains both safety bars. Sink each bar into
	// its slot only as the corresponding lip lines up with the landing.
	if(UV.y==14.)VERTEX.y-=.98*(1.-smoothstep(0.,.069,lift));
	if(UV.y==15.)VERTEX.y-=.98*smoothstep(.931,1.,lift);
	model=VERTEX;
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-landing_shift;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(sector==4 && landing_shift.z>0.){ws.xz*=-1.;wn.xz*=-1.;}
	if(threshold){
		ws=(to_landing*vec4(ws,1.)).xyz;
		wn=mat3(to_landing)*wn;
	}
	float up=wn.y*.5+.5;
	bounce=mix(ambient*.427,ambient,up);
	float warm=.0;
	float cold=.0;
	float danger=.0;
	// Inverse-square falloff is evaluated at the infill and frame corners.
	for(int j=0;j<8;j++){
		vec3 d=sources[j].xyz-ws;
		float d2=dot(d,d);
		float l=.0;
		if(d2>.0001){
			l=(.31+.69*max(.0,dot(wn,d*inversesqrt(d2))))/(1.+.331*d2)*abs(sources[j].w);
		}
		if(sources[j].w<.0)cold+=l;
		else warm+=l;
	}
	if(warning){
		for(int j=0;j<4;j++){
			vec3 d=beacons[j].xyz-ws;
			danger+=beacons[j].w/(1.+.62*dot(d,d));
		}
	}
	emergency=vec3(.847,.067,.039)*danger;
	bounce+=warm*vec3(.93,.751,.576)+cold*vec3(.644,.911,.838);
	direct=fill*(.303+.697*max(.0,dot(wn,key_dir)));
}

// Closed panels retain rain streaks and a soft reflection on the side
// facing the lamps. A single sweep is shared by the decon nozzles.
vec3 glazing(vec3 n,vec3 eye,vec3 ray,vec3 grain,float mask){
	float angle=1.-abs(dot(n,eye));
	float streak=.5+.5*sin(ray.z*5.19+ray.x*4.8);
	float sky=smoothstep(-.38,.43,ray.y+.21*streak);
	float strip=band(ray.y-.167-.089*ray.x,.028,.048);
	float streaks=grain.g*.072+grain.r*.046;
	vec3 distant=vec3(.147,.171,.176)+vec3(.389,.444,.422)*sky;
	if(sector==4||sector==3)distant=vec3(.197,.273,.306)+vec3(.581,.476,.426)*sky;
	if(sector<=4 || sector==11 || sector==12){
		// A horizon of staggered roof lights in the wet glass. Express it
		// in reflection space so it tracks the view across adjoining panes.
		float along=ray.x+ray.z+dot(ws.xz,vec2(.018,.019));
		float bay=floor(along*16.);
		float height=.08+.21*fract(sin(bay*11.36)*97.22);
		float skyline=1.-smoothstep(.0,.032,ray.y+height-.166);
		distant*=1.-.424*skyline;
		float lamp=band(fract(along*34.)-.5,.196,.134)*band(fract(ray.y*19.7)-.5,.104,.098);
		distant+=vec3(.188,.127,.073)*skyline*lamp;
	}
	return (distant+strip*vec3(.208,.215,.215)+streaks)*(.697+angle*.254)*mask;
}

// The lamp, piling and hull silhouettes are evaluated in reflection
// space. No screen copy or second camera is needed for the two basins.
vec3 river(vec3 eye,vec2 uv,float dist){
	vec2 time=vec2(.014,.033)*clock;
	vec2 a=texture(wear,uv*vec2(.039,.13)+time).gb-.5;
	vec2 b=texture(wear,uv.yx*vec2(.182,.096)-time*.85+a*.048).gb-.5;
	vec2 quiver=texture(wear,(uv+a)*vec2(.068,.129)+time.yx*vec2(-1.41,.43)).rg-.5;
	vec2 ripple=.41*a+.54*b+.25*quiver;
	float crest=sin(2.389*uv.x+3.183*uv.y+clock*1.38+quiver.x*8.9+a.y*12.2);
	float ruffle=sin(uv.y*8.33-uv.x*2.2-clock*.97+quiver.y*18.2+b.y*12.32);
	float close=1.-smoothstep(5.,47.,dist);
	float wake=crest*.027+ruffle*.012*close;
	vec3 n=normalize(vec3(ripple.x*.827+wake,1.,ripple.y*.966-wake*.62));
	vec3 ray=reflect(-eye,n);
	bool covered=sector==12 && ws.z<3. && ws.z> -18.6;
	vec3 brine=(sector<=3 || sector==11 || sector==12)?vec3(.127,.221,.219):vec3(.075,.148,.148);
	float sun_glint=pow(max(.0,dot(ray,key_dir)),68.);
	float fresnel=pow(1.-clamp(dot(n,eye),.0,1.),3.);
	float variation=.059*close*crest+.032*close*ruffle+.17*b.x+.24*a.y;
	vec3 horizon=mix(mist,ambient,smoothstep(.036,.58,ray.y));
	float v=clamp(ray.y,.071,1.);
	vec2 probe=ws.xz+ray.xz*(2.24/v);
	float column=.0;
	float cover=1.;
	vec3 lamps=vec3(.0);
	if(sector==12){
		// The hull's taper, deck apron, pilings and concrete quay.
		vec2 bay=ws.xz-vec2(0.,8.49);
		float width=mix(.51,1.65,smoothstep(-3.5,-1.3,bay.y));
		float keel=length(vec2(max(.0,abs(bay.x)-width),max(.0,abs(bay.y)-3.03)));
		float outboard=1.-smoothstep(.18,2.43,keel);
		cover-=.66*outboard;
		column=band(abs(probe.x)-11.78,.36,.31)*band(mod(probe.y-4.991+4.477,8.954)-4.477,.53,.49);
		float hull=band(probe.x,width+.11,.25)*band(probe.y-8.49,3.31,.68);
		horizon=mix(horizon,vec3(.019,.051,.061),max(hull,.66*column));
		float ledge=band(ws.x,1.87,.76)*band(ws.z-2.1,2.41,1.18);
		cover*=1.-.53*ledge;
		if(!budget){
			vec2 q=(vec2(abs(probe.x),probe.y)-vec2(3.583,1.383))*vec2(1.96,.63);
			lamps+=vec3(1.,.739,.487)*1.44/sq(1.+dot(q,q));
			vec2 left=ws.xz+ray.xz*(3.47/v);
			q=(left-vec2(sign(left.x)*7.97,left.x<.0?-13.36:-9.86))*vec2(1.,.71);
			lamps+=vec3(.58,.89,.81)*1.32/sq(1.+dot(q,q));
		}
		float foam=band(keel-.169-variation*.85,.053,.147);
		lamps+=vec3(.314,.414,.434)*foam*smoothstep(-.06,.11,variation);
	}else{
		float bank=band(fract((ray.z+.226*ray.x)*8.23+quiver.y*.124)-.5,.063,.139);
		horizon*=.831+.169*bank;
		if(sector==11){
			cover*=mix(.43,1.,smoothstep(-7.9,-2.5,ws.y));
			float quay=band(abs(probe.x)-14.62,1.18,2.34);
			horizon*=1.-.61*quay;
		}
	}
	if(covered){cover*=.59;horizon*=.36;sun_glint=0.;}
	return max(vec3(.0),brine*(.68+variation)+.37*sun_glint+fresnel*horizon*.923)*cover+lamps;
}
vec3 highlights(vec3 ray,float rough){
	if(ray.y<.033)return vec3(.0);
	vec3 reflected=vec3(.0);
	for(int i=0;i<8;i++){
		vec4 lamp=sources[i];
		vec3 delta=lamp.xyz-ws;
		float distance_z=delta.y/max(.041,ray.y);
		vec2 spot=delta.xz-ray.xz*distance_z;
		float blur=.293+rough*.721+distance_z*.058;
		float oval=.229*sq(spot.x)+sq(spot.y);
		float val=sq(blur)/(oval+sq(blur)+.001);
		val*=val*abs(lamp.w)/(1.+max(.0,distance_z)*.109);
		val*=smoothstep(.0,1.,delta.y);
		reflected+=(lamp.w>.0?vec3(1.,.827,.684):vec3(.687,1.,.918))*val;
	}
	return reflected;
}

// Nearest overhead tube in each bank, clipped at both ends of the row.
// Its beam grazes the wall and leaves an unlit return under the service rail.
// A closed form keeps the same result on low power without extra lights.
float tube_pool(vec3 at,vec3 n,float origin,float pitch,float level){
	float bay=clamp(round((origin-at.z)/pitch),0.,2.);
	vec3 ray=vec3(clamp(at.x,-1.,1.),level,origin-bay*pitch)-at;
	float d2=dot(ray,ray);
	float diffuse=max(.0,dot(n,ray)*inversesqrt(.001+d2));
	return (.17+.83*diffuse)/(1.+d2*.089+ray.z*ray.z*.631);
}

// Indirect light and contact shade follow the actual bays and supports.
// These remain visible in the low tier without shadow maps.
vec3 spill(vec3 at,vec3 n){
	vec3 add=vec3(0.);
	float x=abs(at.x);
	float z=at.z;
	if(sector==11){
		// Evening sidelight through the crane rails over the pump well.
		float shaft=band(x-3.80,2.59,1.3)*band(z+12.,5.2,2.1);
		add+=vec3(.207,.117,.058)*shaft*(.37+.63*max(n.y,.0));
	}else if(sector==12){
		float daylight=1.-smoothstep(-24.,-13.,z);
		add+=vec3(.194,.21,.217)*daylight;
		add+=vec3(.398,.567,.537)*tube_pool(at,n,-4.594,7.,3.54);
		vec3 lamp=plant_at-at;
		add+=vec3(1.13,.102,.034)*plant/(1.+2.1*dot(lamp,lamp));
	}else if(sector==13){
		vec3 lamp=plant_at-at;
		float beam=(.24+.76*max(0.,dot(normalize(lamp+vec3(.0001)),n)))/(1.+.117*dot(lamp,lamp));
		add+=vec3(1.44,1.61,1.39)*plant*beam*2.;
		vec3 tint=mix(vec3(.48,.628,.595),vec3(.666,.449,.279),smoothstep(-4.8,-.8,z));
		add+=tint*tube_pool(at,n,1.493,7.478,z< -9.72?4.83:4.03);
	}else if(sector==6){
		float dz=at.z+2.42;
		dz=min(abs(dz),min(abs(z+4.85),abs(z+11.766)));
		float edge=band(x-1.818,.131,.171);
		float sweep=band(z-player.z+.376,.333,.619);
		add+=vec3(.149,.296,.258)*(edge+.228)*band(dz,.272,.53)*(.34+.88*sweep);
		add+=vec3(.073,.185,.147)*sweep*band(z+7.,4.58,1.491);
	}else if(sector==4){
		// Daylight through the stairwell mullions.
		float hit=z+.283*(at.x+2.39);
		float center=mod(hit+12.827,2.791)-1.3955;
		float aperture=band(center,1.214,.107)*(1.-.418*band(abs(center)-.618,.042,.088));
		aperture*=1.-.58*band(center,.062,.093);
		float rung=mod(at.y+.39*(at.x+2.39)-.43,4.187)-2.093;
		aperture*=band(rung,1.76,.187)*(1.-.449*band(rung-.56,.062,.116));
		float facing=clamp(.57*n.y-.82*n.x,.0,1.);
		add+=vec3(.517,.475,.394)*aperture*(.28+facing)*(1.-smoothstep(1.9,7.21,at.x));
	}else if(sector==0){
		float bay=at.z< -8.5?at.x-4.2:at.x;
		float dz=min(abs(z-.74),min(abs(z+6.52),abs(z+11.886)));
		dz=min(dz,abs(z+15.37));
		float floor_pool=band(dz,.914,1.143)*band(bay,1.267,1.02);
		float wall_pool=band(dz,.54,.83)*band(abs(bay)-2.02,.226,1.27)*band(at.y-2.51,1.12,1.18);
		add+=vec3(.411,.325,.234)*(floor_pool*max(.0,n.y)+wall_pool*max(.0,-sign(bay)*n.x));
	}else if(sector==8){
		// Spill from the two ventilation banks, cut by the main braces.
		float brace=mod(z-4.121+1.4095,2.819)-1.4095;
		add+=vec3(.133,.196,.186)*band(brace,.764,.619)*(.46+.54*n.y);
	}else if(sector==9){
		float desk=band(z+16.321,1.46,2.83)*band(at.x+9.58,1.774,.944);
		add+=vec3(.403,.281,.182)*desk;
		add+=vec3(.329,.421,.398)*tube_pool(at,n,1.035,6.986,3.81);
	}else if(sector==10){
		float dz=mod(z-4.296+1.343,2.686)-1.343;
		add+=vec3(.121,.137,.134)*band(dz,.553,.675)*max(.0,n.y);
	}
	return add;
}

void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-landing_shift;
	if(sector==4 && landing_shift.z>0.)eye.xz*=-1.;
	if(sector==13 && landing_shift.z>0. && ride_view>.0 && ws.z>player.z+.54){
		// Cut back only the entry deck in front of the running hoist.
		// The near edge retreats with the dolly. A sightline to the actual
		// cabin clears its outer guards even at either end of the travel.
		float span=max(.1,eye.z-player.z);
		float depth=clamp((ws.z-player.z)/span,.0,1.);
		vec2 line=mix(player.xy+vec2(.0,1.73),eye.xy,depth);
		vec2 width=mix(vec2(2.47,2.37),vec2(2.02,1.87),depth);
		vec2 q=abs(ws.xy-line)/width;
		float blocked=1.-smoothstep(.98,1.68,max(q.x,q.y));
		float pull=smoothstep(.24-.19*blocked,.99-.17*blocked,ride_view);
		float clear=mix(span+1.74,.72,pull);
		if(ws.z-player.z>clear)discard;
	}
	if(threshold){
		// Retain only the approach side of the wall and the moving leaves.
		float depth=(ws.z-sill.z)*sill.w;
		if(depth>6.2 || ws.y<sill.y-.025)discard;
		if(depth<-.477 || abs(ws.x-sill.x)>4.8){
			// Replace far silhouettes before foreground. Each fragment is
			// shaded by one physical deck; the advancing cut has no speckle.
			float span=max(-depth,.48+abs(ws.x-sill.x));
			float switch_at=.088+.754*exp(-.079*max(.0,span-.47));
			if(reveal>=switch_at)discard;
		}
		eye=(to_landing*vec4(eye,1.)).xyz;
	}
	eye-=ws;
	float distance_m=max(.001,length(eye));
	eye/=distance_m;
	vec3 n=normalize(wn);
	if(dot(n,eye)<.0)n=-n;
	vec3 axis=abs(n);
	bool floor_face=axis.y>max(axis.x,axis.z);
	bool side=axis.x>axis.z;
	// Treads and grain move with each platform and each sliding leaf.
	vec2 plane=floor_face?model.xz:(side?model.zy:model.xy);
	vec3 grain=texture(wear,plane*.203).rgb;
	vec3 grain2=texture(wear,plane*vec2(.93,.087)+vec2(.17,.31)).rgb;
	float texture_gain=1.-smoothstep(9.,32.,distance_m);
	vec3 light=vec3(.0);
	vec3 lit=vec3(.0);
	float weight=clamp(UV.x,.0,1.);
	float mode=UV.y;
	int finish=int(floor(mode+.001));
	float polish=finish==0?mode:.36;
	bool ink=UV.x>1.997;
	if(ink && texture(stencil,UV-vec2(2.,.0),-.26).r<.411)discard;
	if(ink){weight=.17;polish=.21;}
	vec3 base=COLOR.rgb;
	vec3 wave_n=grain-.5;
	float grime=dot(wave_n,vec3(.205,.337,.164))+.174*(grain2.b-.5);
	float age=sector==6||sector==10?.231:(sector>=1&&sector<=3?.817:.584);
	base*=1.+grime*age;
	float soot=smoothstep(.7,.98,grain.g+grain2.b*.206);
	base=mix(base,base*vec3(.783,.627,.538),soot*age);
	if(finish==2){
		vec2 cross_ribs=vec2(plane.x+plane.y,plane.y-plane.x);
		float pattern=gap(cross_ribs*6.66,.071);
		base*=.849+.243*pattern*texture_gain;
		if(!budget){
			// Pressed inspection plates carry a double rolled seam and
			// reamed screw heads, with grains fading under the heel.
			vec2 plate=plane*vec2(.565,.811);
			float seam=gap(plate,.006);
			base*=1.-.514*seam;
			base+=.057*gap(plate+.011,.005);
			if(fine){
				vec2 d=abs(fract(plate)-.5)-vec2(.464,.449);
				float pit=length(d/vec2(.565,.811));
				float px=max(.002,fwidth(pit));
				base*=1.-.497*band(pit,.024,px)*texture_gain;
				base+=.109*band(pit,.017,px)*texture_gain;
			}
		}
		polish=.697;
	}else if(finish==4){
		base*=.769+.496*grain2.g;
		polish=.741;
	}else if(finish==8||finish==12){
		vec2 tiling=(plane+vec2(.232,.478))*(finish==12?vec2(1.228,1.173):vec2(.776,.866));
		float seams=gap(tiling,.007);
		base*=1.-seams*.435;
		float glint=gap(tiling-vec2(.006,.006),.009);
		base+=.057*glint;
		polish=finish==12?.627:.263;
	}
	float wet=.0;
	if((sector<=3 || sector==11 || sector==12) && floor_face){
		wet=smoothstep(.487,.642,grain.g+.104*grain2.b);
		base*=1.-.153*wet;
		polish+=wet*.233;
	}
	vec3 u=floor_face||!side?vec3(1.,.0,.0):vec3(.0,.0,1.);
	vec3 v=floor_face?vec3(.0,.0,1.):vec3(.0,1.,.0);
	n=normalize(n+texture_gain*(.074+.037*age)*(wave_n.x*u+wave_n.y*v));
	vec3 ray=reflect(-eye,n);
	float facing=pow(1.-clamp(dot(eye,n),.0,1.),3.);
	vec3 local=bounce+spill(ws,n);
	// Glints on the wet tops of rails use the two existing grain samples.
	// Grazing response remains restricted to metal trim.
	if(!budget && finish==0 && polish>.62){
		float glint=band(ray.y-.213-grain.g*.029,.075,.136);
		local+=mix(ambient,mist,.55)*polish*(.136+.42*glint+.21*facing);
	}
	if(warning)local+=emergency*wave();
	if(!floor_face && (sector==0 || sector==6 || sector==10 || sector==13)){
		// Match vertical skirting to the contact ribbon below, including
		// the 84 cm grade along the last gallery. Lamps still emit.
		float grade=sector==10?-.84*clamp((-ws.z-4.)/6.4,.0,1.):.0;
		local*=.67+.33*smoothstep(.0,.387,abs(ws.y-grade));
	}
	if(floor_face && distance_m<32.){
		// A shadow ribbon joins the catwalk edges and cabinet plinths.
		float across=abs(ws.x);
		float lip=.0;
		if(sector==0){
			across=ws.z< -8.2?abs(ws.x-4.2):across;
			lip=band(across-2.207,.348,.349);
		}
		if(sector==1)lip=band(across-1.866,.236,.251);
		if(sector==2||sector==3||sector==8||sector>=11)lip=band(across-1.814,.224,.25);
		if(sector==4)lip=band(min(across,abs(ws.x-5.4))-1.769,.214,.246);
		if(sector==6)lip=band(across-2.066,.237,.341);
		if(sector==9){
			float rail=ws.x> -2.2?across:(ws.x< -7.38?abs(ws.x+9.58):abs(ws.z+9.1));
			lip=band(rail-1.697,.213,.24);
		}
		if(sector==10)lip=band(across-2.661,.351,.398);
		local*=1.-.417*lip;
		if(sector==1){
			float near_z=band(mod(ws.z+.591,3.46)-1.73,.445,.695);
			float rib=band(mod(ws.z+.545,3.46)-1.73,.067,.168);
			local*=1.-.164*near_z;
			local*=1.-.382*rib;
		}
	}
	light=base*local;
	float rough=1.-clamp(polish,.0,.923);
	if(floor_face && n.y>.5 && polish>(budget?.49:.2)){
		vec3 h=highlights(ray,rough);
		light+=h*(.064+.319*polish)+vec3(.102,.111,.108)*facing;
		if(!budget){
			vec3 sky=mix(ambient,mist,smoothstep(.03,.496,ray.y));
			float grazing=pow(1.-clamp(n.y*eye.y,.0,1.),2.);
			light+=sky*wet*(.046+.374*grazing);
			if(fine && sector==10){
				vec2 hit=ws.xz+ray.xz*3.543/max(ray.y,.025);
				float rib=band(mod(hit.y-4.296+1.343,2.686)-1.343,.09,.194);
				light+=vec3(.126,.113,.097)*rib*band(hit.x,1.402,.124);
			}
		}
	}
	float shine=pow(max(.0,dot(n,normalize(eye+key_dir))),17.+118.*polish);
	lit=direct*base+fill*shine*(.079+.293*polish);
	if(finish==3){
		float line=band(fract(ws.y*24.)-.5,.24,.09);
		float symbol=band(fract(ws.y*13.)-.57,.011,.046);
		float modulate=step(.31,cos(17.*plane.x)+sin(27.*plane.y+clock*.65));
		light+=vec3(.112,.288,.237)*(line+modulate*symbol);
	}else if(finish==6){
		light+=glazing(n,eye,ray,grain,.66);
	}else if(finish==7){
		float run=fract(.143*ws.z+.446*clock);
		light+=COLOR.rgb*(.181+.261*pow(run,4.));
	}else if(finish==9&&warning){
		weight=.773*wave();
	}else if(finish==10){
		weight=.392+.548*band(ws.z-player.z+.479,.692,.929);
	}else if(finish==11){
		base=mix(vec3(.646,.529,.284),vec3(.553,.996,.644),access);
		weight=.94;
	}else if(finish==13){
		float signal=sector==2?lift:band(ws.y+2.96*lift,.371,.294);
		base=mix(vec3(.827,.391,.121),vec3(.612,.989,.824),signal);
		weight=.396+.554*signal;
	}
	if(finish==5){
		light=river(eye,plane,distance_m);
		if(!budget)light+=highlights(ray,.29)*.32;
		lit=vec3(.0);
	}else{
		float shadow=heel(ws-player);
		light*=shadow;
		lit*=shadow;
		if(!shadows)lit*=body(ws-player);
		light=mix(light,base*1.124,weight);
		lit*=1.-weight;
	}
	// The same short highlight shoulder as the airfield. Retain wall
	// colour beneath the ceiling strips without crushing the exit signs.
	vec3 peak=light+lit;
	float gain=1./(1.+.72*max(.0,max(peak.r,max(peak.g,peak.b))-.847));
	light*=gain;
	lit*=gain;
	float density=sector==1?.014:sector==9?.018:.012;
	float fog=1.-exp(-density*max(.0,distance_m-3.04));
	if(!shadows){light+=lit;lit=vec3(.0);}
	ALBEDO=vec3(1.);
	sun=lit*(1.-fog);
	transient=(.258*base+.072*polish)*(1.-weight)*(1.-fog);
	EMISSION=mix(max(vec3(.0),light),mist,fog);
	// Match the deck blast and the milder morning light at the two quays.
	if(sector==11 || sector==12){
		float far_band=1.-smoothstep(sector==11?-25.35:-22.35,sector==11?-18.6:-15.86,ws.z);
		vec3 tone=sector==11?vec3(.831,.757,.728):vec3(.955,.883,.769);
		float subdued=sector==11?.915:1.;
		vec3 scale=mix(vec3(subdued),tone,far_band);
		EMISSION*=scale;
		sun*=sqrt(scale);
	}
	// Matching exposure through the open stairwell, gallery and customs apron.
	if(sector==3 || sector==1){
		float bay=1.-smoothstep((sector==3?-21.36:-18.1)-.86,(sector==3?-21.36:-18.1)+.86,ws.z);
		vec3 trim=sector==3?vec3(.64,.69,.78):vec3(.72,.76,.76);
		vec3 scale=mix(vec3(1.),trim,bay);
		EMISSION*=scale;
		sun*=scale;
	}
}

void light(){
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=sun*sun*ATTENUATION;
	}else{
		float incidence=max(.0,dot(NORMAL,LIGHT));
		float hot=pow(max(.0,dot(NORMAL,normalize(VIEW+LIGHT))),28.);
		DIFFUSE_LIGHT+=(transient*incidence+.092*hot)*LIGHT_COLOR*min(1.,ATTENUATION)*.558;
	}
}
