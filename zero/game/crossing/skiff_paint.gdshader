shader_type spatial;
render_mode cull_disabled, fog_disabled, ambient_light_disabled, diffuse_lambert, specular_disabled;

uniform int quality;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform sampler2D print_tex : filter_linear_mipmap, repeat_disable;
uniform float haze_rate = .006;
uniform float clock = 0.;
uniform vec4 muzzle;
uniform bool economy;
varying vec3 wp;
varying vec3 normal_w;
varying vec2 tex;
varying float face_up;

void vertex(){
	if(UV.y>7.5){
		float beat=clock*4.873+UV.y*18.15;
		VERTEX.y-=UV.x*.284*(.571+sin(beat));
		VERTEX.z+=.81*sin(beat*.34);
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_w=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 a=abs(NORMAL);
	face_up=a.y;
	tex=(a.y>max(a.x,a.z))?VERTEX.xz:vec2(a.z>a.x?VERTEX.x:VERTEX.z,VERTEX.y);
}
void fragment(){
	vec3 view=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 n=normalize(normal_w);
	if(dot(view,n)<0.)n=-n;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	vec3 mirror=reflect(-view,n);
	float dist=length(CAMERA_POSITION_WORLD-wp);
	float s=-wp.z;
	float offset=wp.x-19.*sin(.0188*s)-11.*sin(.0094*s);
	float bend=.3572*cos(.0188*s)+.1034*cos(.0094*s);
	float norm=inversesqrt(1.+bend*bend);
	// The floodwall is almost 20 m farther downstream on one bank.
	// Compute depth along the canal so both sides face the same sky.
	float reach=s+offset*bend*norm*norm;
	float bore=smoothstep(824.,837.,reach);
	float inside=smoothstep(795.,839.,-CAMERA_POSITION_WORLD.z);
	float lamp=UV.x;
	float metal=UV.y>7.5?.05:UV.y;
	vec3 paint=COLOR.rgb;
	vec3 grain=texture(grit,tex*.287).rgb;
	vec2 grime=texture(grit,tex*vec2(.172,.032)).rg;
	float gloss=clamp(metal,.0,.93);
	vec3 sheen=mix(vec3(.767,.802,.851),vec3(.734,.847,.969),bore);
	float detail=1.-smoothstep(27.,quality==3?93.:69.,dist);
	float vertical=1.-smoothstep(.12,.79,face_up);
	if(lamp>1.95){
		float ink=smoothstep(.162,.761,texture(print_tex,UV-vec2(2.,.0)).r);
		paint=mix(vec3(.058,.063,.067),paint,ink);
		lamp=.08+.636*ink;
		gloss=.22;
	}else if(metal>1.5){
		if(metal<2.8){
			// Ribbed shipping panels. The edges catch sunlight more strongly
			// on the side facing the cut. Fade the rib before it aliases.
			float u=fract(4.13*tex.x);
			float seam=smoothstep(.22,.35,u)*(1.-smoothstep(.72,.81,u));
			float lip=smoothstep(.67,.73,u)*(1.-smoothstep(.76,.822,u));
			paint*=mix(1.,.749+.253*seam+.183*lip+.121*grime.y,vertical*detail);
			gloss=.36+.17*lip*detail;
		}else if(metal<3.5){
			bool shop=metal>3.15;
			vec2 grid=tex*vec2(shop?.68:.46,shop?.173:.314);
			vec2 px=abs(fract(grid)-.5);
			float pane=(1.-smoothstep(.422,.486,px.x))*(shop?1.:1.-smoothstep(.267,.317,px.y));
			float room=texture(grit,floor(grid)*.163+vec2(.0,wp.x*.00021)).g;
			float lit=step(shop?.636:.726,room);
			float shade=.41+.49*room+.218*grime.x;
			vec3 tint=mix(vec3(.076,.105,.106),vec3(.375,.389,.384),smoothstep(-.366,.522,mirror.y));
			paint=mix(paint,tint*shade,pane*vertical);
			vec3 office=mix(vec3(.957,.819,.562),vec3(.757,.893,.826),step(.851,room));
			paint=mix(paint,office,pane*vertical*lit*.85);
			lamp+=vertical*pane*lit*(.237+.255*room);
			gloss=.25+.62*pane;
		}else if(metal<4.5){
			// Formwork with panel seams, runoff and a discontinuous salt line.
			vec2 panel=abs(fract(tex*vec2(.335,.522))-.5);
			float seam=smoothstep(.482,.499,max(panel.x,panel.y));
			float damp=smoothstep(.547,.832,grime.r+.116*grain.g);
			float stain=(1.-smoothstep(.0,.449,fract(tex.y*.522)))*damp;
			paint*=1.+.452*(grime.y-.5)+.29*(grain.z-.5)-(.29*seam+.26*stain)*detail;
			float tide=1.-smoothstep(.17,.811,wp.y+.31*(grain.b-.541));
			paint=mix(paint,paint*vec3(.398,.478,.414),tide);
			// A second high-water mark catches the light under the scuppers.
			float salt=1.-smoothstep(.019,.097,abs(wp.y-.54+.177*grain.b+.16*grime.y));
			paint=mix(paint,vec3(.438,.474,.448),salt*damp*.82);
			gloss=.183+.393*tide;
		}else if(metal<5.21){
			float roll=fract(tex.y*4.913);
			paint*=1.-detail*vertical*.41*smoothstep(.63,.81,roll);
			paint+=sheen*.045*detail*vertical*(1.-smoothstep(.0,.18,roll));
			gloss=.46;
		}else if(metal<5.75){
			float stripe=fract(tex.x*1.42-tex.y*.961);
			float caution=smoothstep(.02,.079,stripe)*(1.-smoothstep(.484,.54,stripe));
			paint=mix(vec3(.052,.081,.092),paint,caution);
			gloss=.33;
		}else if(metal>6.25){
			vec2 panel=abs(fract(tex*vec2(.207,.607))-.5);
			float seam=smoothstep(.489,.499,max(panel.x,panel.y));
			float rust=smoothstep(.623,.84,grime.r+.096*grain.g);
			paint=mix(paint,vec3(.423,.221,.107),.32*rust);
			paint*=1.-.27*seam*detail;
			gloss=.411;
		}else{
			float fold=fract(tex.x*2.481);
			float seam=smoothstep(.79,.87,fold)*(1.-smoothstep(.94,.995,fold));
			paint*=1.-detail*vertical*(.073*seam+.171*grime.x);
			gloss=.34;
		}
	}
	// Pale zinc and concrete pick up more sky. Keep warning enamel and
	// reflective bands saturated even in the shadows.
	if(quality>=2){
		// Standing rain, mineral deposits in the rolled panels and small
		// scratches in the plate. The tiny grain fades with projected size.
		vec3 spots=texture(grit,tex*vec2(.931,1.34)+grain.rg*.073).rgb;
		float patchy=smoothstep(.487,.799,grime.g+.24*spots.b);
		float wetness=detail*patchy*(1.-.573*vertical);
		paint*=1.-.214*wetness+.18*(spots.r-.5)*detail;
		gloss=mix(gloss,.794,wetness*.88);
		if(quality==3){
			vec2 track=texture(grit,tex*vec2(3.14,.314)+spots.gb*.037).rg;
			float runoff=smoothstep(.575,.893,track.g+.19*grain.b);
			paint=mix(paint,paint*vec3(.692,.594,.501),vertical*runoff*detail*.73);
			gloss=min(.97,gloss+detail*track.x*.087);
		}
	}
	float red=smoothstep(.17,.42,paint.r-paint.g);
	paint=mix(paint,vec3(dot(paint,vec3(.25,.65,.1))),.181*(1.-red));
	paint*=.847+.195*grain.g+.129*grime.r;
	float height=smoothstep(-.147,1.148,wp.y);
	float occlusion=mix(.351,1.,height);
	float rim=pow(1.-clamp(dot(view,n),.0,1.),3.);
	float up=n.y*.5+.5;
	float lateral=abs(offset)*norm;
	// Approximate the berth frame instead of lighting axis-aligned stripes
	// across the waterway. Both bank lights and tunnel ribs track the curve.
	float station=reach-6.*bore;
	float door=abs(mod(station+8.,16.)-8.);
	float rib=abs(door-5.321);
	float strip=1.-smoothstep(.018,3.78,rib);
	float near_side=smoothstep(11.91,14.32,lateral);
	float bank=near_side*(1.-smoothstep(18.1,28.,lateral));
	float foot=1.-smoothstep(.023,1.24,abs(wp.y-2.72));
	float sodium=strip*(1.-smoothstep(.22,3.11,abs(wp.y-2.391)));
	// Twin ceiling strips light the centre of each covered bay. The
	// narrower pools beneath the service lamps extend onto the pilasters.
	float roof=1.-smoothstep(1.76,7.6,door);
	float lane=1.-smoothstep(.31,6.39,abs(lateral-5.47));
	vec3 striplight=vec3(.824,.901,1.);
	vec3 ivory=vec3(1.,.86,.628);
	float light_above=roof*(.12+.34*lane);
	// The leeward walls are skylit. The opposite bank catches the low
	// broken sunlight, with warm light coming back from roof and crane.
	vec3 hemi=vec3(.408,.448,.537)*(.58+.91*up);
	float skylight=.5+.5*n.x;
	hemi+=ivory*(.039+.139*smoothstep(1.,13.,wp.y)+.157*skylight);
	float bay_id=floor((station+8.)/16.)+step(offset,.0);
	float warm=1.-step(.51,abs(mod(bay_id-52.,3.)-1.));
	vec3 fixture=mix(striplight,ivory,warm);
	vec3 covered=vec3(.224,.261,.321)*(.576+.871*up);
	covered+=fixture*(light_above*(.47+.65*up)+.175*strip);
	covered+=vec3(.096,.122,.138)*(1.-up);
	vec3 indirect=mix(hemi,covered,bore);
	indirect+=ivory*(.68+bore*.144)*sodium*bank;
	// Dark soffits and the gasket beneath the rails articulate the wall
	// even without a shadow map. The quay lights pick up the recessed face.
	float coaming=1.-smoothstep(.014,.63,abs(wp.y-1.142));
	float causeway=smoothstep(306.,314.,s)*(1.-smoothstep(657.,663.,s));
	float deckline=1.-smoothstep(.0,.99,abs(lateral-10.54));
	occlusion*=1.-.36*coaming*vertical*causeway*deckline;
	float lamp_wall=1.-smoothstep(.067,2.758,rib);
	lamp_wall*=1.-smoothstep(1.91,5.97,abs(wp.y-4.7));
	float exposed=1.-smoothstep(.0,2.337,abs(lateral-13.45));
	indirect+=lamp_wall*fixture*(.71+.63*exposed)*bank*bore;
	indirect+=fixture*bore*.33*(1.-smoothstep(.0,1.94,abs(wp.y-15.8)))*lane*roof;

	// Grounding on the apron, the concrete sea wall and under the
	// loading hoods. Both detail levels need these contact shadows.
	occlusion*=1.-.43*foot*bank*vertical;
	occlusion*=1.-.282*bank*(1.-smoothstep(.12,.736,abs(wp.y-2.33)))*step(wp.y,2.55);
	float reveal=1.-smoothstep(.0,2.46,abs(lateral-mix(17.79,15.48,bore)));
	occlusion*=1.-.39*reveal*foot;
	float awning=1.-smoothstep(1.91,4.82,door);
	float elevation=mix(8.032,7.401,bore);
	float bay=awning*(1.-smoothstep(.29,4.14,abs(wp.y-elevation)));
	float beam=1.-smoothstep(.31,1.94,rib);
	occlusion*=1.-.32*beam*bore*step(13.,wp.y);
	indirect+=vec3(.933,.904,.765)*bank*bay*(.31+.171*gloss);
	// Keep the forward edges of a passing hull and silhouettes on the
	// lower firing platforms readable under the overhanging catwalk.
	float channel=(1.-smoothstep(12.2,14.4,lateral))*smoothstep(637.,664.,s);
	channel*=(1.-smoothstep(5.4,7.3,wp.y))*(1.-smoothstep(1112.,1123.,s));
	indirect+=striplight*channel*bore*(.216+.29*up);
	float cast=1.-smoothstep(1.65,6.47,abs(mod(station+8.,32.)-16.));
	float crown=smoothstep(7.4,13.116,wp.y);
	float shade=1.-.16*cast*(1.-crown)*(1.-causeway)*(1.-bore);
	vec3 base=paint*indirect*occlusion*shade;
	float kick=lamp_wall*bank*bore;
	base+=fixture*kick*(.037+.069*rim);
	base+=ivory*sodium*bank*.091;
	base+=striplight*.047*channel*bore*rim;
	base+=channel*height*(.083*rim*striplight+.061*red*ivory);
	float wet=gloss*(.676+.503*grain.r);
	base+=wet*rim*sheen*.179*occlusion;
	if(!economy){
		base+=(paint+.069)*ivory*bank*bay*.283;
		base+=fixture*kick*(paint+.067)*.216;
		base+=ivory*sodium*bank*.078;
		float slant=abs(mirror.y-.361-.116*mirror.x);
		base+=sheen*wet*(1.-smoothstep(.071,.191,slant))*.151;
		float reflection=1.-smoothstep(.088,.57,abs(mirror.y+.22*mirror.z-.32));
		base+=wet*reflection*fixture*(.093+.43*lamp_wall)*bore;
	}
	if(s>523. && s<563.){
		float shadow=1.-smoothstep(2.122,6.641,abs(station-542.));
		base*=1.-.328*shadow*(1.-smoothstep(7.43,11.24,wp.y));
		float fixture_glow=1.-smoothstep(.369,3.827,abs(wp.y-9.385));
		base+=paint*ivory*.413*fixture_glow*bank*shadow;
	}
	if(s>911. && s<961.){
		float atrium=1.-smoothstep(5.286,16.85,abs(station-928.));
		float cut=abs(mod(station+1.5+offset*.153,3.)-1.5);
		float daylight=.587+.396*(1.-smoothstep(.413,1.379,cut));
		base+=(paint+.082)*vec3(.319,.464,.557)*atrium*(daylight+.237*up);
	}
	if(s>981. && s<1031.){
		float pool=abs(station-(offset<.0?992.:1008.));
		float spill=(1.-smoothstep(3.815,11.492,pool))*smoothstep(8.43,13.683,lateral);
		float warmth=1.-smoothstep(.438,9.172,abs(wp.y-8.227));
		base+=ivory*(paint+.109)*spill*(.255+.592*warmth);
	}
	float dock=1.-smoothstep(4.,21.,length(wp-vec3(2.,4.,-1133.)));
	base+=(paint+.071)*vec3(.837,.713,.481)*dock*.548;
	float underDeck=1.-smoothstep(2.,7.,abs(s-181.));
	base*=1.-.31*underDeck;
	float access=1.-smoothstep(6.,11.,abs(s-829.));
	base+=paint*vec3(.36,.301,.164)*access*near_side;
	vec3 sun=normalize(vec3(.339,.223,-.929));
	float lining=1.-smoothstep(.03,.327,abs(mirror.y-.219));
	base+=wet*sheen*lining*rim*(.087+.37*up)*(1.-bore);
	if(quality==3){
		float sparkle=pow(clamp(dot(mirror,sun),.0,1.),78.);
		base+=ivory*wet*sparkle*(.57+.41*grain.x)*(1.-bore);
	}
	float high=pow(max(.0,dot(mirror,sun)),mix(12.,148.,gloss));
	base+=ivory*high*wet*.32*(1.-bore);
	base+=sheen*wet*pow(max(.0,mirror.y),5.)*.149;
	if(wp.y<2.4){
		float caustic=smoothstep(.541,.748,texture(grit,wp.xz*.51+wp.yy*vec2(.11,.61)+vec2(clock*.04,-clock*.053)).b);
		float sway=1.-smoothstep(.01,.166,abs(caustic-.51));
		float bounce=(1.-smoothstep(.124,2.22,wp.y))*(.51+lamp_wall*1.16);
		base+=vec3(.257,.313,.327)*(.34*caustic+.536*sway)*bounce;
	}
	// Shrink the atmospheric veil over illuminated red navigation fixtures.
	// The rest of the scene shares the overcast sky's stone / violet haze.
	lamp=clamp(lamp,.0,1.);
	float signal=red*lamp;
	float fog=1.-exp(-max(0.,dist-6.5)*haze_rate*(.894-.573*signal)*(1.-.388*channel));
	vec3 mist=vec3(.514,.579,.659)+vec3(.227,.173,.087)*pow(max(.0,dot(-view,sun)),4.);
	// Cool distance against warm cranes. The foot of the skyline picks
	// up a low, brighter bank of spray, leaving silhouettes at roof level.
	mist-=vec3(.14,.13,.11)*smoothstep(4.,31.,wp.y);
	fog*=1.-.256*smoothstep(3.,22.,wp.y)*(1.-bore);
	fog=mix(fog,1.,.269*smoothstep(19.,92.,dist)*(1.-smoothstep(.19,8.,wp.y))*(1.-bore)*(1.-channel));
	// Beyond the last visible fixture, the tunnel fills with suspended
	// mist. This fades the moving culling plane as well as distant lamps.
	float lock_haze=smoothstep(77.,124.,min(dist,s-811.));
	fog=mix(fog,1.,lock_haze);
	float fall=.131*smoothstep(3.,16.,wp.y)*smoothstep(827.,847.,reach);
	vec3 air=vec3(.242,.284,.327)-fall;
	mist=mix(mist,air,max(inside,.89*smoothstep(828.,848.,reach)));
	fog=mix(fog,1.,bore*(1.-signal)*.31*smoothstep(10.,67.,dist));
	float lit=(1.-bore)*(1.-fog)*(1.-lamp);
	ALBEDO=paint*lit*occlusion*.562;
	base*=mix(vec3(1.044,1.015,.988),vec3(1.039,1.,1.041),bore);
	if(muzzle.w>.0 && quality>0 && dist<24.){
		vec3 to_gun=muzzle.xyz-wp;
		float d2=dot(to_gun,to_gun);
		float edge=.32+.68*max(0.,dot(n,to_gun)*inversesqrt(.01+d2));
		base+=vec3(1.,.445,.142)*muzzle.w*edge*(.28+paint)/(.63+d2*.114);
	}
	// Preserve the paint colour of pale or yellow finishes under the
	// overlapping work lights on the final apron.
	float peak=max(base.r,max(base.g,base.b));
	base/=1.+.86*max(.0,peak-.706);
	vec3 emission=mix(paint*1.151,COLOR.rgb*1.25,signal);
	EMISSION=mix(mix(base,emission,lamp),mist,fog);
	if(!OUTPUT_IS_SRGB){ALBEDO=pow(ALBEDO,vec3(2.2));EMISSION=pow(EMISSION,vec3(2.2));}
}
void light(){
	float radiance=clamp(dot(NORMAL,LIGHT)*.88+.12,.0,1.);
	DIFFUSE_LIGHT+=LIGHT_COLOR*(.315*radiance*ATTENUATION);
}
