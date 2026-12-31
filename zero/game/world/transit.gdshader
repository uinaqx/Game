shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, fog_disabled;

// The tower, ward, pier and launch share vertex paint. UV.x is the fraction
// of emitted light or a stencil coordinate. UV.y also selects the sea (2),
// ECG sweep (5..6), steel grating (8), instruments (9) and wet marks (10).
uniform sampler2D stencil : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float runner_z;
uniform bool outside;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform vec3 key_dir;
uniform bool shadows;
uniform vec3 player_pos;
uniform vec3 second_pos;
uniform float door;

varying vec3 ws;
varying vec3 wn;
varying vec3 sunlight;
varying vec3 transient;

void vertex(){
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float sq(float a){return a*a;}
float band(float x,float radius,float feather){
	return 1.-smoothstep(radius-feather,radius+feather,abs(x));
}
float footprint(vec2 point,vec2 span,float blur){
	vec2 d=abs(point)-span;
	return 1.-smoothstep(-blur,blur,max(d.x,d.y));
}
// Box-filter a narrow seam against the world-space pixel width. The
// far boards remain legible without subpixel geometry flickering on steps.
float seam_coverage(vec2 gap,vec2 pixel,float radius){
	vec2 size=max(pixel,vec2(.0001));
	vec2 rate=clamp((vec2(radius)+.5*size-gap)/size,vec2(.0),min(vec2(1.),vec2(2.*radius)/size));
	return max(rate.x,rate.y);
}
float stair_level(float z){
	return clamp((-z-4.)*.55,0.,4.4)+clamp((-z-15.)*.55,0.,4.4);
}

// Two scales of soft occlusion stay attached to the feet even when
// directional shadow maps are disabled or a roof hides the source.
float contact(vec3 delta){
	float floor_mask=band(delta.y,.34,.26);
	float core=1.-smoothstep(.008,.185,dot(delta.xz,delta.xz));
	vec2 half_shadow=delta.xz-vec2(.17,.081);
	float shade=1.-smoothstep(.005,1.,sq(half_shadow.x*1.18)+sq(half_shadow.y*1.51));
	return 1.-floor_mask*(.42*core+.24*shade);
}

// Low preset only. A diffuse silhouette reaches away from the sun along
// the projection of a standing body, with a softer boundary near the head.
float projected_shadow(vec3 delta){
	vec2 extent=-key_dir.xz*(1.55/key_dir.y);
	float t=clamp(dot(delta.xz,extent)/dot(extent,extent),.0,1.);
	float width=.164+.081*smoothstep(.29,.67,t)-.074*smoothstep(.811,1.,t);
	float shape=band(length(delta.xz-extent*t),width,.142+.154*t);
	return 1.-.61*shape*band(delta.y,.243,.139);
}

// The apparent reflection on the linoleum follows the ceiling fixtures,
// intersecting their plane instead of drawing a light patch below each one.
float ward_reflection(vec3 ray,float rough){
	vec2 hit=ws.xz+ray.xz*(3.62/max(.06,ray.y));
	float bay=clamp(round((2.7-hit.y)/3.17),0.,4.);
	float blur=.14+rough*.22+.09*(1./max(.17,ray.y));
	float miss=hit.y-2.7+3.17*bay;
	float sheen=band(hit.x,1.08,blur)*band(miss,.143+blur*.46,blur);
	return sheen*band(miss,1.42,.27)*smoothstep(.12,.41,ray.y);
}

// Fluorescents run across the side room. Project the mullions from the
// launch window across the polished floor and beneath the supply cabinet.
vec3 workroom(vec3 paint,vec3 n,vec3 ray,float polish,vec3 grain){
	float row=clamp(round((-ws.z-2.601)/3.494),0.,2.);
	vec3 tube=vec3(-8.18,3.598,-2.601-3.494*row)-ws;
	tube.x-=clamp(tube.x,-1.18,1.18);
	float pool=(.32+.89*max(.0,dot(n,normalize(tube))))/(1.+.109*dot(tube,tube));
	vec3 fill=vec3(.284,.343,.368)+vec3(.817,.991,.947)*pool;
	float depth=ws.z+11.96;
	float pane=band(ws.x+8.262+.513*depth,3.061,.204+.13*depth);
	float aperture=band(ws.y+.54*depth-2.031,1.16,.193+.109*depth);
	float post=mod(ws.x+8.282+.513*depth+.799,1.597)-.799;
	float window=pane*aperture*(1.-.63*band(post,.078,.044+.048*depth));
	fill+=vec3(.861,.811,.696)*(.223+.712*max(.0,dot(n,vec3(.418,.532,-.737))))*window;
	fill+=vec3(.366,.384,.34)*band(depth,.73,1.423);
	fill+=vec3(.316,.565,.659)*band(ws.z+5.928,1.17,.552)*band(ws.y-1.507,.411,.31)*band(ws.x+7.803,.353,.571);
	float x=min(ws.x+11.396,-5.072-ws.x);
	float wall=max(x,1.063*band(abs(ws.z+6.05)-3.55,1.458,.215));
	float ao=.674+.326*smoothstep(.0,.68,min(wall,depth));
	vec3 reflected=vec3(.0);
	if(abs(polish-.505)<.004 && n.y>.92){
		float grout=seam_coverage(abs(fract(ws.xz+vec2(.5,.497))-.5),fwidth(ws.xz),.0043);
		ao*=1.-.477*grout;
		ao*=1.-.72*footprint(ws.xz+vec2(7.542,5.928),vec2(.868,1.459),.412);
		ao*=1.-.611*footprint(ws.xz+vec2(10.885,5.001),vec2(.536,3.471),.301);
		ao*=1.-.616*footprint(ws.xz+vec2(8.266,.613),vec2(3.199,.526),.32);
		ao*=1.-.455*footprint(ws.xz+vec2(5.685,6.663),vec2(.367,.289),.241);
		vec2 hit=ws.xz+ray.xz*3.597/max(.14,ray.y);
		float miss=hit.y+2.601+3.494*clamp(round((-hit.y-2.601)/3.494),.0,2.);
		float sheen=band(miss,.267,.323)*band(hit.x+8.18,1.375,.339);
		reflected+=vec3(.797,.886,.84)*sheen*(.087+grain.g*.27);
		vec2 glass=ws.xy+ray.xy*depth/max(.061,-ray.z);
		float sky=footprint(glass-vec2(-8.282,2.064),vec2(3.067,1.073),.451);
		reflected+=vec3(.878,.868,.807)*sky*step(ray.z,.0)*(.055+.167*grain.y);
	}
	return ao*(paint*fill+reflected);
}

vec3 ward(vec3 base,vec3 n,vec3 ray,float gloss,float polish,vec3 grain){
	float x=abs(ws.x);
	float z=ws.z;
	if(ws.x< -5.02)return workroom(base,n,ray,polish,grain);
	float dx=x-3.548;
	float bay=clamp(round((1.05-z)/3.55),0.,3.);
	float dz=z-1.05+3.55*bay;
	float cross_aisle=step(ws.x,.0)*mod(bay,2.);
	float entry=cross_aisle*band(dz,1.412,.439);
	float row=clamp(round((2.7-z)/3.17),0.,4.);
	float tube_z=z-2.7+3.17*row;
	vec3 tube=vec3(-ws.x,3.63-ws.y,-tube_z);
	tube.x-=clamp(tube.x,-.91,.91);
	float face=max(.0,dot(n,normalize(tube)));
	// Indirect fluorescent light and the smaller spot on the ceiling.
	float fixture=(.31+.85*face)/(1.+.156*dot(tube,tube));
	float cone=band(tube_z,1.24,.95)*band(x,1.44,1.16);
	vec3 fill=vec3(.285,.321,.337)+vec3(.123,.115,.089)*(.5+.5*n.y);
	fill+=vec3(.815,.93,.915)*(fixture*(.86+.41*cone)+.063*cone);
	vec3 to_window=vec3(sign(ws.x)*(4.76-x),2.64-ws.y,-dz);
	float spread=1./(1.+.43*dot(to_window,to_window));
	float side_light=.45+.55*max(.0,dot(n,normalize(to_window)));
	fill+=vec3(.819,.871,.847)*spread*side_light;
	fill+=vec3(.481,.64,.613)*entry*band(x-4.754,1.341,1.733)*(.52+.43*n.y);
	fill+=vec3(.289,.32,.377)*band(ws.x,1.163,.378)*band(z+11.774,.679,.723)*band(ws.y-3.448,.386,.382);

	// Project daylight from the port windows, allowing for diffusion in
	// the frosted glass. Strips between panes cast wider shadows at distance.
	float room=ws.x+4.765;
	float height=ws.y+.66*room;
	float hit_z=z-.431*room;
	float frame=hit_z-1.05+3.55*clamp(round((1.05-hit_z)/3.55),0.,3.);
	float blur=.093+.055*room;
	float window=band(height-2.64,.59,blur)*band(frame,1.253,blur);
	window*=1.-.29*band(abs(frame)-.402,.043,blur*.61);
	window*=1.-.817*mod(clamp(round((1.05-hit_z)/3.55),0.,3.),2.);
	float direction=max(.0,dot(n,vec3(-.786,.52,-.335)));
	fill+=vec3(1.,.947,.819)*window*(.126+.719*direction);
	float spill=door*band(z+12.,1.15,1.04)*band(ws.x-.22*(z+12.),1.114,.803);
	fill+=vec3(.42,.405,.36)*spill;

	float ao=.69+.31*smoothstep(.0,.68,min(4.86-x+entry,z+11.97));
	float floor_face=smoothstep(.84,.97,n.y)*band(ws.y,.048,.019);
	vec3 sheen=vec3(.831,.908,.909)*gloss*(.033+.16*band(ray.y-.29,.086,.077))*side_light;
	if(floor_face>.0){
		if(abs(polish-.505)<.004){
			vec2 gap=abs(fract(ws.xz+vec2(.5,.497))-.5);
			float seam=seam_coverage(gap,fwidth(ws.xz),.0043);
			ao*=1.-.428*seam;
		}
		float wax=.49+.51*smoothstep(.23,.76,grain.y);
		float image=ward_reflection(ray,grain.x);
		sheen+=vec3(.8,.861,.857)*image*.221*wax*floor_face;
		float bed=footprint(vec2(dx,dz),vec2(.614,1.1),.38);
		float wheel=length(abs(vec2(dx,dz))-vec2(.458,.863));
		vec2 stand=vec2(dx+.937,dz+.475);
		vec2 feet=abs(mat2(vec2(.796,-.605),vec2(.605,.796))*stand);
		float caster=length(vec2(max(feet.x,feet.y)-.257,min(feet.x,feet.y)));
		float shade=.46*bed+.166*footprint(vec2(dx-.12,dz),vec2(.935,1.277),.41);
		shade+=.23*band(wheel,.162,.112)+.33*band(length(stand),.221,.193)+.28*band(caster,.056,.064);
		// Equipment between the beds and windows, then the two oxygen
		// cylinders and the medicine cart beside the sliding doors.
		shade+=.427*footprint(vec2(dx-.82,dz-.78),vec2(.273,.208),.18);
		shade+=.179*band(dz+1.502,.179,.231)*smoothstep(2.925,4.292,x)*step(.0,ws.x);
		shade*=1.-cross_aisle;
		shade+=.541*footprint(ws.xz-vec2(.0,4.449),vec2(4.131,.472),.356);
		shade+=.517*footprint(vec2(x-2.365,z+11.631),vec2(.392,.239),.19);
		ao*=1.-floor_face*min(.84,shade);
	}
	if(z< -11.676 && n.z>.9){
		float cabinet=footprint(ws.xy-vec2(-2.348,1.857),vec2(.413,.495),.082);
		float chart=footprint(ws.xy-vec2(2.339,1.621),vec2(.374,.353),.071);
		float dial=band(length(ws.xy-vec2(2.587,2.581)),.384,.073);
		ao*=1.-.285*(cabinet+chart+dial)-.29*band(x-1.337,.231,.128);
	}
	ao*=.73+.27*smoothstep(.0,.39,ws.y+floor_face);
	ao*=.77+.23*smoothstep(.0,.425,3.98-ws.y);
	vec3 c=(base*fill+sheen)*ao;
	// Window glass is milky at the edges with a gradient away from the sill.
	if(abs(polish-.6)<.007 && x>4.5){
		float pane=band(dz,1.14,.16)*band(ws.y-2.64,.459,.09);
		c=vec3(.816,.863,.833)*(.763+.148*pane+.121*(ws.y-2.21)+.112*(grain.g-.5));
		c+=vec3(.084,.068,.048)*step(ws.x,.0);
	}
	return c;
}

// Nearest track fixture and paired low handrail lights. The two runs
// have their own origins, so pools follow each change in stair pitch.
vec3 tower(vec3 paint,vec3 n,vec3 ray,float gloss,float h,out float aperture){
	float leg=step(13.5,-ws.z);
	float station=clamp(round((-ws.z-4.-11.*leg)*.25),0.,2.);
	float dz=ws.z+4.+11.*leg+4.*station;
	float rise=ws.y-leg*4.4-2.2*station;
	float x=abs(ws.x);
	float access=band(dz,1.21,.82);
	float center=band(x,1.31,1.32);
	vec3 lamp=vec3(-ws.x,4.85-rise,-dz);
	lamp.x-=clamp(lamp.x,-.99,.99);
	float diffuse=max(.0,dot(normalize(lamp),n));
	float tube=(.47+.86*diffuse)/(1.+.094*dot(lamp,lamp));
	// Ease into the next luminaire without a hard boundary at half pitch.
	float between=step(station,1.5)*step(dz,.0)+step(.5,station)*step(.0,dz);
	tube=mix(tube,.157+.053*n.y,(1.-access)*min(1.,between));
	vec3 safety=vec3(sign(ws.x)*(2.162-x),1.365-rise,-dz);
	float hand=(.39+.69*max(.0,dot(n,normalize(safety))))/(1.+2.59*dot(safety,safety));
	hand*=access;
	float level=smoothstep(-2.4,9.,ws.y);
	vec3 cool=vec3(.684,.771,.814);
	vec3 warm=vec3(1.,.815,.611);
	vec3 fill=cool*(.278+.143*level+.123*n.y);
	fill+=vec3(.126,.105,.099)*max(.0,-n.y);
	fill+=vec3(.992,.947,.83)*(tube*(.528+.823*access*center)+.054*center);
	fill+=warm*hand*1.39;
	// Over the two companion flights, light the nearest overhanging
	// inspection strip. Between floors it falls on a different side.
	vec3 outer=vec3((1.-leg*2.)*8.043-ws.x,3.774-rise,-dz);
	outer.x-=clamp(outer.x,-.55,.55);
	float bar=(.31+.771*max(.0,dot(n,normalize(outer))))/(1.+.127*dot(outer,outer));
	fill+=bar*vec3(.695,.913,.952);
	float edge=band(abs(ws.x)-7.621,2.126,.363);
	fill+=warm*.202*edge*band(h,.15,.607);
	if(ws.z> -3.83){
		vec3 booth=vec3(ws.x>.0?3.954:-5.562,2.27,ws.x>.0?-2.61:1.055)-ws;
		booth.x-=clamp(booth.x,-.98,.98);
		float local=(.244+.862*max(.0,dot(n,normalize(booth))))/(1.+.849*dot(booth,booth));
		fill+=warm*(1.16*local+.131);
		float track=band(x-5.82,1.582,1.429)*band(abs(ws.z-.33)-1.92,1.12,1.077);
		fill+=vec3(.524,.703,.788)*(.093+track*.266);
	}
	float gate=band(ws.z+26.97,1.44,2.79);
	vec3 gate_light=vec3(-ws.x,12.122-ws.y,-26.328-ws.z);
	fill+=gate*vec3(.748,.844,.751)*(.38+.56*max(.0,dot(n,normalize(gate_light))))/(1.+.268*dot(gate_light,gate_light));
	// The two sloping strips skim the tread edges. The warm edge remains
	// visible under the cooler overhead fixtures, even without shadow maps.
	float flight=band(ws.z+8.+11.*leg,3.988,.146);
	float strip=flight/(1.+9.61*(sq(x-1.964)+sq(h-.174)));
	fill+=warm*(.321+.133*n.y)*strip;
	float collar=band(x-2.857,.332,.243)*band(ws.y-10.723,.732,.336);
	fill*=1.-.191*gate*collar;
	fill+=warm*gate*band(x-2.93,.214,.268)*band(ws.y-11.476,.087,.517)*.346;
	float rail=band(x,1.927,.466);
	float ao=mix(1.,.63+.37*rail,band(h,.16,.39)*band(x,2.24,.27));
	// Recessed corner between each riser and the tread above it.
	float phase=fract((-ws.z-4.-11.*leg)*3.);
	float run=flight*band(h,.164,.116);
	float tread=mix(.68+.32*smoothstep(.0,.177,h),1.-.359*smoothstep(.5,1.,phase),max(.0,n.y));
	ao*=mix(1.,tread,run);
	ao*=.71+.29*smoothstep(-2.51,.05,h);
	ao*=mix(1.,.617+.383*smoothstep(-.17,.643,ws.z+26.653),band(x,4.76,.31));
	if(ws.z> -3.766 && abs(ws.y)<.124){
		ao*=1.-.643*footprint(ws.xz+vec2(5.562,-1.211),vec2(1.404,.557),.436);
		ao*=1.-.646*footprint(ws.xz-vec2(3.954,-2.45),vec2(1.394,.557),.416);
		ao*=1.-.624*footprint(ws.xz+vec2(5.674,2.667),vec2(3.317,.537),.466);
	}
	float rust=band(x,2.363,.764)*band(ws.z+13.462,11.291,1.453);
	fill+=vec3(.325,.146,.054)*rust*band(h,.33,.593);
	// Sky visible through the open steel lattice, with an analytical
	// projection of the uprights on the preset without shadow maps.
	float projection=ws.z+.203*(ws.x+2.481);
	float web=projection+4.+11.*leg;
	web-=4.*clamp(round(web*.25),-2.,0.);
	aperture=shadows?1.:1.-.79*band(web,.318,.134);
	float hot=band(ray.y-.285,.108,.094);
	vec3 glint=gloss*(cool*(.048+.131*hot)+warm*(.29*hand+.103*access*center));
	// A shallow film on the steel catches both the high cool sky and
	// the amber handrail lights. The reflected strips break at the risers.
	float wet=smoothstep(.171,.621,gloss)*smoothstep(.87,.981,n.y)*band(h,.227,.121);
	float repeat_z=mod(ws.z+ray.z*1.336+2.,4.)-2.;
	float mirror=band(abs(ws.x+ray.x*1.336)-2.129,.31,.231)*band(repeat_z,.335,.257);
	glint+=wet*(cool*.117+warm*.377*mirror);
	return ao*(paint*fill+glint+.032*warm*hand);
}

float pier_shadow(){
	// Projection from the sun-facing rail onto the wooden deck.
	float across=ws.x+2.913;
	float z=ws.z-.5556*across;
	float post=mod(z+12.416+1.0545,2.109)-1.0545;
	float rail=band(across-1.237,.064,.061)+band(across-.642,.054,.048);
	rail+=band(across-.161,.089,.044)+band(post,.063,.041)*band(across-.597,.61,.051);
	rail*=band(z+20.857,8.441,.176);
	rail*=1.-max(band(z+20.871,2.016,.076),band(z+28.17,1.023,.086));
	float buoy_z=min(abs(z+16.634),abs(z+25.07));
	float buoy=length(vec2((across-.104)*.852-.692,buoy_z));
	rail+=band(buoy-.365,.091,.071);
	float side=footprint(vec2(ws.x-2.228-.457,ws.z+26.2-.252),vec2(.619,.682),.098);
	return 1.-.66*clamp(rail+side,.0,1.);
}

vec3 jetty(vec3 base,vec3 n,vec3 ray,float gloss,vec3 grain,float facing,out float aperture){
	float x=abs(ws.x);
	float z=ws.z;
	float edge=band(z+21.4,9.24,.166);
	float planks=edge*band(x,3.04,.018)*band(ws.y,.048,.018);
	float ao=1.;
	aperture=1.;
	float wet=smoothstep(.381,.701,grain.g+.21*(grain.b-.5));
	if(planks>.0){
		if(!shadows)aperture=pier_shadow();
		float post_z=mod(z+12.416+2.109,4.218)-2.109;
		float post=length(vec2(x-2.913,post_z));
		float bollard=length(vec2(x-1.565,z+30.158));
		float box=footprint(vec2(ws.x-2.228,z+26.2),vec2(.502,.758),.313);
		ao*=1.-planks*(.47*box+.39*band(bollard,.299,.19)+.34*band(post,.29,.246));
		ao*=1.-planks*.27*smoothstep(2.41,2.917,x);
		// Water-darkened end grain and pale abrasion along each board.
		vec2 uv=vec2(ws.x*.093,z*1.69);
		vec3 timber=texture(wear,uv).rgb;
		float grain_line=.63*(timber.b-.5)+.32*(timber.g-.5)+.21*(timber.r-.5);
		// Butt joints align with each pair of boards and its fasteners.
		float index=clamp(round((-12.333-z)/.422),.0,43.);
		float joint_x=1.874*sin(index*7.6);
		vec2 gap=abs(vec2(ws.x-joint_x,mod(z+12.333,.422)-.211));
		vec2 pixel=fwidth(ws.xz);
		float seam=seam_coverage(gap,pixel,.0054);
		float lip=seam_coverage(gap,pixel,.0149);
		ao*=1.-planks*.694*seam;
		base*=mix(vec3(1.),vec3(.89,.963,1.)*(.963+grain_line+.124*lip-.249*wet),planks);
		gloss+=planks*(.119+.327*wet);
		aperture*=1.-planks*.701*seam;
	}
	if(ws.x< -3. && ws.x> -6.48 && z< -18.739 && z> -36.366 && abs(ws.y)<.043){
		vec3 timber=texture(wear,ws.xz*vec2(.137,1.993)).rgb;
		base*=.777+.211*timber.g+.183*timber.r-.296*wet;
		gloss+=.126+.335*wet;
		ao*=1.-.665*footprint(ws.xz+vec2(5.701,25.113),vec2(.556,.746),.267);
		ao*=1.-.612*band(length(ws.xz+vec2(5.62,22.154)),.467,.216);
		ao*=.676+.324*smoothstep(.03,.373,min(ws.x+6.366,-3.479-ws.x));
	}
	float sky=.5+.5*n.y;
	vec3 overcast=vec3(.55,.603,.619);
	vec3 sand=vec3(.39,.346,.301);
	vec3 bounced=mix(sand,overcast,sky);
	float sheltered=band(z+12.,1.42,1.53)*band(x,5.18,1.32);
	bounced*=1.-.309*sheltered;
	aperture*=1.-.57*sheltered;
	// The bottom of the quay and the inflatable hull meet the same waterline.
	float waterline=1.-smoothstep(-.76,.19,ws.y+.127*(grain.b-.5));
	base*=1.-.48*waterline;
	float strip=band(ray.y-.155,.069,.108);
	float mirror=smoothstep(-.086,.251,ray.y)*(.051+.26*facing);
	vec3 gleam=gloss*vec3(.769,.817,.817)*(mirror+.173*strip+.046);
	return (base*bounced+gleam)*ao;
}

// Approximate quay reflection by intersecting the disturbed reflection ray
// with the warehouse wall. No framebuffer copies or reflection viewport.
vec3 basin(vec3 eye,float distance_m){
	vec2 p=ws.xz;
	float near_water=1.-smoothstep(13.,39.,distance_m);
	vec2 tide=clock*vec2(.011,.025);
	vec2 long_wave=texture(wear,p*vec2(.014,.056)+tide*.53).gb-.5;
	vec2 chop=texture(wear,p.yx*vec2(.134,.044)-tide.yx+long_wave*.026,-.83).gb-.5;
	vec2 cap=texture(wear,p*vec2(.089,.41)+tide*1.8+long_wave*.04,-1.21).gb-.5;
	// Two crossing wave trains meet the reflected swell off the quay.
	// Phase follows the slow currents. Fade fine crests before they alias.
	vec2 phase=p.x*vec2(-4.2,3.6)+p.y*vec2(10.2,19.1)+clock*vec2(1.27,-1.87);
	vec2 wave=sin(phase+long_wave*11.+chop*7.)*(.27+.73*near_water);
	vec2 slope=long_wave*vec2(.173,.314)+chop*vec2(.311,.463)+cap*near_water*vec2(.231,.471);
	slope+=vec2(.086*wave.x-.029*wave.y,.104*wave.y+.067*wave.x);
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	vec3 ray=reflect(-eye,n);
	float side=step(.0,ray.x)*2.-1.;
	float wall=(side*10.-ws.x)/(side*max(.021,abs(ray.x)));
	float y=ray.y*wall-.76;
	float z=ws.z+ray.z*wall;
	float skyline=5.+1.51*cos(z*.696);
	float shade=band(z+29.5,19.,3.)*(1.-smoothstep(skyline-1.13,skyline+1.13,y))*smoothstep(.0,1.,wall);
	float pier=max(abs(p.x)-3.,abs(p.y+21.36)-9.34);
	float finger=max(abs(p.x+4.937)-1.491,abs(p.y+27.512)-8.729);
	pier=min(pier,finger);
	float boat=length(vec2(p.x,max(.0,abs(p.y+33.877)-1.47)))-1.517;
	float post_z=p.y+10.-5.*clamp(round((p.y+10.)*.2),-7.,.0);
	float piling=length(vec2(abs(p.x)-8.097,post_z))-.522;
	float rim=min(min(pier,boat),piling);
	float contact_shadow=1.-smoothstep(-.3,1.41,rim+.21*chop.y);
	contact_shadow=max(contact_shadow,smoothstep(8.,10.4,abs(p.x))*band(p.y+28.,18.,2.));
	vec3 water=vec3(.123,.208,.212)+vec3(.063,.092,.098)*(long_wave.y+chop.y+.36*wave.x);
	vec3 reflection=mix(vec3(.798,.781,.713),vec3(.403,.502,.529),smoothstep(.0,.67,ray.y));
	// Pale sky above the roofs, dark pilings and bright bands from the pipes.
	float pipe=band(y-1.817,.16,.147)+band(y-2.865,.14,.129)+band(y-3.913,.14,.138);
	float post=band(mod(z+2.5,5.)-2.5,.18,.17);
	vec3 quay=vec3(.229,.247,.227)+vec3(.209,.197,.171)*pipe-.083*post;
	reflection=mix(reflection,quay,shade*.869);
	// The pier supports meet the water before the warehouse wall.
	float rack=(side*8.097-ws.x)/(side*max(.021,abs(ray.x)));
	float rack_z=ws.z+ray.z*rack;
	float rack_y=ray.y*rack;
	float radius=mix(.524,.153,smoothstep(.987,1.231,rack_y));
	float upright=band(mod(rack_z+2.5,5.)-2.5,radius,.133)*band(rack_z+27.5,18.,.28);
	upright*=band(rack_y-2.139,2.695,.252)*smoothstep(.0,.39,rack);
	reflection=mix(reflection,vec3(.124,.162,.159),upright*.87);
	// Echo the two dark bridge leaves and red lock lights in the basin.
	float crossing=(-67.31-ws.z)/min(-.086,ray.z);
	float shadow=band(ray.y*crossing-1.976,.499,.477);
	shadow*=band(ws.x+ray.x*crossing,13.321,.239)*step(.0,crossing)*step(ray.z,.0);
	reflection=mix(reflection,vec3(.135,.197,.204),.786*shadow);
	float edge=pow(1.-clamp(dot(eye,n),.0,1.),3.);
	vec3 c=mix(water,reflection,.143+.727*edge);
	float sun=pow(max(.0,dot(ray,key_dir)),93.);
	c+=vec3(.791,.698,.529)*sun;
	c+=vec3(.17,.189,.173)*smoothstep(.038,.294,slope.y)*(.18+.82*near_water);
	c*=1.-.51*contact_shadow;
	// Broken scallops of reflected light against the tube and the pilings.
	float foam=band(rim+.12*long_wave.x,.153,.135)*smoothstep(.027,.267,cap.y+chop.y);
	c+=vec3(.347,.393,.373)*foam;
	return c;
}

void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-ws;
	float distance_m=max(.01,length(eye));
	eye/=distance_m;
	vec3 n=normalize(wn);
	if(dot(n,eye)<.0)n=-n;
	vec3 axis=abs(n);
	bool flat_face=axis.y>max(axis.x,axis.z);
	bool side=axis.x>axis.z;
	vec2 uv=flat_face?ws.xz:vec2(side?ws.z:ws.x,ws.y);
	vec3 grain=texture(wear,uv*.237).rgb;
	vec3 streak=texture(wear,uv*vec2(.837,.133)+vec2(.36,.13)).rgb;
	float detail=1.-smoothstep(9.,27.,distance_m);
	float polish=UV.y;
	bool inside=outside && ws.z> -12.11 && ws.x> -11.607 && ws.x<5.13 && ws.y<4.44 && ws.y>=-.172;
	bool ink=UV.x>1.997;
	if(ink && texture(stencil,UV-vec2(2.,.0),-.341).r<.426)discard;
	bool track=!outside && abs(polish-10.)<.004;
	if(track && (ws.z<runner_z || fract((ws.z+.3*abs(fract(ws.x*5.)))*31.)>.77))discard;
	bool water=polish>1.85 && polish<2.15;
	float h=outside?ws.y:ws.y-stair_level(ws.z);
	vec3 light=vec3(.0);
	vec3 sun=vec3(.0);
	if(water){
		light=basin(eye,distance_m);
	}else{
		vec3 grit=grain-.5;
		float dirt=.248*grit.g+.279*grit.r+.143*grit.b+.15*(streak.b-.5);
		float patina=smoothstep(.67,.948,streak.g+.326*grit.b);
		vec3 paint=COLOR.rgb;
		paint=mix(paint,vec3(dot(paint,vec3(.263,.6,.137))),.107);
		paint*=.99+dirt*(inside?.496:1.);
		if(!inside)paint=mix(paint,vec3(.237,.169,.136),patina*.24);
		float gloss=clamp(.135+.709*polish+.135*grit.g+.091*grit.b,.043,.96);
		if(!outside && abs(polish-8.)<.003 && flat_face){
			vec2 hatch=vec2(ws.x+ws.z,ws.x-ws.z)*7.63;
			vec2 pixel=fwidth(hatch);
			vec2 gap=abs(fract(hatch)-.5);
			float grid=seam_coverage(gap,pixel,.106);
			paint*=.681+.261*grid;
			gloss=.176+.246*grid+.174*grain.g;
		}
		if(track)gloss=.214;
		vec3 u=flat_face||!side?vec3(1.,0.,0.):vec3(0.,0.,1.);
		vec3 v=flat_face?vec3(0.,0.,1.):vec3(0.,1.,0.);
		n=normalize(n+detail*(inside?.051:.117)*(u*grit.r+v*grit.b));
		vec3 ray=reflect(-eye,n);
		float facing=pow(1.-clamp(dot(n,eye),.0,1.),3.);
		float aperture=1.;
		if(inside){
			light=ward(paint,n,ray,gloss,polish,grain);
		}else{
			if(outside){
				light=jetty(paint,n,ray,gloss,grain,facing,aperture);
			}else{
				light=tower(paint,n,ray,gloss,h,aperture);
			}
			float diffuse=max(.0,dot(n,key_dir));
			float shine=pow(max(.0,dot(normalize(eye+key_dir),n)),23.+144.*gloss);
			vec3 key=outside?vec3(.929,.833,.689):vec3(.288,.318,.353);
			sun=key*(paint*diffuse+shine*(.056+gloss*.73))*aperture;
			if(!shadows && abs(h)<.39){
				sun*=projected_shadow(ws-player_pos)*projected_shadow(ws-second_pos);
			}
		}
		float shadow=contact(ws-player_pos)*contact(ws-second_pos);
		light*=shadow;
		sun*=shadow;
		float emission=ink?.518:clamp(UV.x,.0,1.);
		if(abs(polish-9.)<.004){
			vec2 display=vec2(side?ws.z:ws.x,ws.y);
			vec2 grid=abs(fract(display*18.)-.5);
			float reticle=seam_coverage(grid,fwidth(display)*18.,.037);
			float x=fract(display.x*2.127-.33*clock);
			float glow=.314+.686*exp(-3.874*x);
			float line=.023*sin(x*13.)+.112*band(x-.31,.019,.042)-.048*band(x-.39,.021,.028);
			float trace=band(display.y-(outside?1.551:1.472)-line,.004,.005+fwidth(display.y));
			float level=band(display.y-(outside?1.378:1.309),.026,.009)*step(.27,fract(display.x*28.627));
			light=vec3(.026,.103,.124)+vec3(.241,.891,.736)*(.128*reticle+.973*trace*glow)+vec3(.923,.612,.263)*level*.737;
			sun=vec3(.0);
		}else if(inside && polish>=4.99 && polish<=6.01){
			float bay=round((1.05-ws.z)/3.55)+4.*step(.0,ws.x);
			float t=fract(clock*(.441+.011*bay)+.193*bay-(polish-5.));
			light=COLOR.rgb*(.284+.886*exp(-t*4.29));
			sun=vec3(.0);
		}else{
			light=mix(light,COLOR.rgb*1.124,emission);
			sun*=1.-emission;
		}
	}
	float density=outside?(inside?.004:.014):.013;
	float haze=1.-exp(-density*max(.0,distance_m-4.));
	vec3 air=outside?vec3(.797,.793,.741):vec3(.409,.401,.464);
	air=mix(air,outside?vec3(.742,.721,.665):vec3(.534,.461,.484),smoothstep(34.,93.,distance_m));
	if(!shadows){
		light+=sun;
		sun=vec3(.0);
	}
	vec3 peak=light+sun;
	float gain=1./(1.+.72*max(.0,max(peak.r,max(peak.g,peak.b))-.847));
	light*=gain;
	sunlight=sun*gain*(1.-haze);
	transient=(.258*COLOR.rgb+.054)*(1.-clamp(UV.x,.0,1.))*(1.-haze);
	ALBEDO=vec3(1.);
	EMISSION=mix(light,air,haze);
}

void light(){
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=sunlight*sunlight*ATTENUATION;
	}else{
		float incidence=max(.0,dot(NORMAL,LIGHT));
		float hot=pow(max(.0,dot(NORMAL,normalize(VIEW+LIGHT))),28.);
		DIFFUSE_LIGHT+=(transient*incidence+.092*hot)*LIGHT_COLOR*min(1.,ATTENUATION)*.558;
	}
}
