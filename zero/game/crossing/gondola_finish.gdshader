shader_type spatial;
// The moving assembly, turrets and rounds share a local fill light, contact
// shadows and up to two dynamic flash sources in one opaque pass.
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D grain_tex:repeat_enable,filter_linear_mipmap;
uniform float clock;
uniform vec3 tray_pos;
uniform float occupied=1.;
uniform bool economy;
uniform bool detailed;
uniform float fire_power;
uniform float alt_power;
uniform float damage;
uniform vec3 hot;
uniform vec3 hot_alt;
varying vec3 p;
varying vec3 s;

void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	s=VERTEX;
}

void fragment() {
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec3 v=normalize(CAMERA_POSITION_WORLD-p);
	if(dot(n,v)<0.)n=-n;
	vec3 r=reflect(-v,n);
	float f=UV.x;
	float h=p.y+.078*p.x;
	vec3 tram=p-tray_pos;
	float z=max(-p.z,0.);
	float near_obj=1.-smoothstep(2.,6.,z);
	float x0=abs(mod(p.x+5.4,10.8)-5.4);
	float lamp=1.-smoothstep(.1,6.,x0);
	float overhead=(1.-smoothstep(.3,5.,abs(mod(p.x+3.+p.y*.33+10.8,21.6)-10.8)));
	float back=(.27+.63*smoothstep(-.8,1.,n.y*.84+n.x*.43+n.z*.37));
	float hemi=.42+.58*max(n.y,.0);
	float rim=1.-clamp(dot(n,v),.0,1.);
	float strip=pow(max(.0,1.-abs(r.y*.91+r.x*.25-.48)*1.66),5.);
	float edge=pow(rim,3.);
	vec3 steel=vec3(.748,.766,.753);
	vec3 sodium=vec3(.963,.789,.578);
	vec3 an=abs(n);
	vec2 tex=an.y>max(an.x,an.z)?s.xz:vec2(an.x>an.z?s.z:s.x,s.y);
	vec3 speck=texture(grain_tex,tex*.207).rgb;
	float dirt=speck.g;
	float patch=speck.b;
	float grain=(speck.r-.5)*.307+(dirt-.5)*.178+(patch-.5)*.149;
	// Isotropic in screen space, including on long and narrow handrails.
	vec2 uv_rate=max(fwidth(UV2),vec2(.001));
	vec2 inset=min(UV2,1.-UV2)/uv_rate;
	float margin=1.-smoothstep(.0,1.21,min(inset.x,inset.y));
	float roll=.81+.26*back;
	vec3 c=COLOR.rgb;
	vec3 glow=vec3(.0);
	float polished=.14;
	float roughness=.0;
	if(f<.5){
		roughness=.87;
		polished=.21;
	} else if(f<2.5){
		roughness=.68;
		polished=f<1.5?.68:.93;
		float brush=patch;
		if(!economy)brush=texture(grain_tex,tex*vec2(.085,1.48)).r;
		c*=1.+(dirt-.5)*.19+(brush-.5)*.37;
		polished*=.86+.27*brush;
	} else if(f<3.5){
		roughness=1.;
		polished=.04;
	} else if(f<4.5){
		glow=c*(.97+.024*sin(clock*3.3));
		c*=.31;
	} else if(f<6.5){
		float down=smoothstep(.19,.99,UV2.y);
		glow=c*(.31+.29*down+.14*patch);
		c*=.22;
		polished=.25;
	} else if(f<7.5){
		// Painted high-visibility tape retains rubbed edges on the brake side.
		float band=fract(s.x*2.1+s.y*1.36+s.z*1.8);
		float width=min(.154,.002+fwidth(s.x*2.1+s.y*1.36+s.z*1.8)*.63);
		float edge_mask=smoothstep(.0,width,band)-smoothstep(.486,.486+width,band);
		c=mix(vec3(.058,.073,.077),c,edge_mask);
		c*=1.-.33*smoothstep(.65,.87,patch);
		roughness=1.;
	} else if(f<8.5){
		polished=.02;
		c*=.38;
	} else if(f<9.5){
		float rib=smoothstep(.34,.48,max(abs(fract(s.x*5.6)-.5),abs(fract(s.y*5.6)-.5)));
		c*=.5+rib*.78;
		polished=.12;
	} else if(f<10.5){
		glow=c;
		c*=.015;
		polished=.0;
	} else if(f<11.5){
		glow=c*(1.+.05*sin(clock*7.));
		c*=.21;
	} else if(f<12.5){
		glow=c*(.40+.23*sin(clock*4.6));
		roughness=.31;
	} else if(f<13.5){
		roughness=.9;
		c*=.45+.52*smoothstep(.0,.46,1.-abs(UV2.y*2.-1.));
	} else if(f<14.5){
		// Enamel is rubbed thin at the edges. Islands of bare steel show
		// through on the cage corners, brake housings and deck fittings.
		float chip=margin*smoothstep(.43,.637,patch+.128*dirt);
		c=mix(c,vec3(.523,.568,.533),chip*.77);
		c*=.865+.21*dirt;
		roughness=.697;
		polished=.38+.484*chip;
	} else if(f<15.5){
		float strand=fract(s.y*27.+s.x*7.03+s.z*3.01);
		c*=.693+.471*smoothstep(.086,.719,strand);
		polished=.781;
		roughness=.438;
	} else if(f<16.5){
		// Raised, alternating lozenges on the loading bed.
		vec2 mm=s.xz*7.21;
		float flip=mod(floor(mm.x)+floor(mm.y),2.);
		vec2 q=fract(mm)-.5;
		q=vec2(q.x+(flip*2.-1.)*q.y,q.y-(flip*2.-1.)*q.x);
		float span=max(fwidth(mm.x),fwidth(mm.y));
		float ridge=1.-smoothstep(.57,.78,abs(q.x)*1.48+abs(q.y)*4.27);
		ridge=mix(ridge,.15,smoothstep(.29,.71,span));
		c*=.79+.55*ridge;
		roughness=.718;
		polished=.271+.221*ridge;
		// Shadows beneath the tied-down tool chest and hose reels.
		vec2 crate=max(abs(p.xz-vec2(29.43,-.203))-vec2(.67,.52),vec2(.0));
		vec2 drum=max(vec2(abs(abs(p.x-69.938)-.923),abs(p.z))-vec2(.29,.65),vec2(.0));
		float touch=min(dot(crate,crate),dot(drum,drum));
		c*=.53+.47*smoothstep(.0,.24,touch);
	}
	c*=1.+grain*roughness;
	float high=smoothstep(-12.,4.5,h);
	float key=clamp(dot(n,normalize(vec3(-.58,.91,-.21))),0.,1.);
	float bounce=clamp(dot(n,normalize(vec3(.37,.61,.49))),0.,1.);
	float reflected=pow(max(.0,dot(r,normalize(vec3(-.31,.3,.94)))),24.);
	vec3 indirect=vec3(.14,.16,.18)*(.72+.44*hemi);
	indirect+=steel*(.44*key+.23*bounce+.32*back+.51*overhead+.12*hemi)*(.49+.51*high);
	float berth=smoothstep(27.,45.,p.x)*(1.-smoothstep(74.,89.,p.x));
	vec3 sky=mix(vec3(.76,.861,.92),vec3(.978,.883,.777),berth);
	indirect+=near_obj*(.27*sky+sodium*(.079+.18*key));
	float joints=max(.0,1.-abs(mod(p.x+.75*h,10.)-5.)*.32);
	indirect+=sky*near_obj*joints*(.13+.171*hemi);
	float sodium_well=.0;
	float shadow=1.;
	float local_hot=0.;
	if(!economy) {
		vec3 fixtures=vec3(mod(p.x+5.4,10.8)-5.4,h-10.72,p.z+5.);
		indirect+=sky*(.887/(1.+.04*dot(fixtures,fixtures)));
		vec3 amber=vec3(abs(tram.x)-1.61,tram.y-.34,tram.z-1.22);
		sodium_well=.57/(1.+dot(amber,amber)*6.2);
		indirect+=sodium*sodium_well*(.91+.4*hemi);
		// Hanger and shield leave occlusion directly below the car, including
		// the loading bed when the winch is lowering into a receiver.
		vec2 projected=abs(tram.xz+vec2(.18,.09)*tram.y)-vec2(1.56,1.021);
		float headroom=max(.0,-tram.y);
		float contact=max(projected.x,projected.y);
		shadow*=1.-(1.-smoothstep(-.04,.153+.33*headroom,contact))*step(.018,headroom)*(.71-.46*smoothstep(.1,2.87,headroom));
		// Fluorescent inside the cage. White spilling over the operator.
		vec3 work=tram-vec3(.03,2.312,.48);
		local_hot=(.42+.59*hemi)/(1.+dot(work,work)*1.33);
		indirect+=steel*local_hot;
		// Travelling shadow of the hangers over the wheel and roof.
		float web=1.-smoothstep(.18,1.44,abs(mod(p.x+.5+.31*p.z+.21*(h-6.),10.)-5.));
		shadow*=1.-web*.28*smoothstep(1.,4.,h);
	} else {
		sodium_well=(.47*lamp+.06)*smoothstep(-8.,-1.,h)*(1.-smoothstep(.7,6.,h));
		indirect+=sodium*sodium_well*.71;
	}
	indirect*=.541+.219*high+.058*near_obj;
	float glean=strip*.092+edge*.157+reflected*.173;
	if(!economy){
		float window=1.-smoothstep(.061,.157,abs(r.y-.231-.273*r.x));
		glean+=window*(.081+.116*near_obj);
		if(f>1.5 && f<2.5)glean+=margin*.042;
		if(f>13.5 && f<14.5)glean+=margin*.124;
		// Work light inside the moving cabin, shadows beneath the boots,
		// control box and roof. The mask follows the actual hoist in world space.
		float cage=step(.0,tram.y)*step(tram.y,2.977)*step(abs(tram.x),1.72)*step(abs(tram.z),1.19);
		float deck=1.-smoothstep(.0,.461,abs(tram.y-.338));
		float rider=1.-smoothstep(.259,.628,length(tram.xz-vec2(-.18,.12)));
		float console=1.-smoothstep(.22,.594,length(tram.xz-vec2(.823,.214)));
		shadow*=1.-deck*cage*(.421*rider*occupied+.521*console);
		float canopy=1.-smoothstep(.0,.46,abs(2.8-tram.y));
		shadow*=1.-.269*cage*canopy;
		indirect+=cage*vec3(.912,.88,.757)*.491*local_hot;
		indirect+=cage*sodium*.149*(1.-hemi);
		if(f>2.5 && f<3.5)indirect*=.787;
		vec3 sump=vec3(mod(p.x+5.06,10.8)-5.4,h+7.03,p.z+10.);
		float lower_pool=1./(1.+dot(sump,sump)*.36);
		indirect+=steel*.471*lower_pool;
		glean+=.112*lower_pool;
	}
	vec3 light=(c*indirect*roll+(steel+.51*sodium*sodium_well)*polished*(glean+.028*back))*shadow;
	// Normalize by the brightest channel in painted highlights. This
	// preserves the hue of the ochre casing rather than clipping to yellow.
	float highest=max(max(light.r,light.g),light.b);
	float excess=max(.0,highest-.502);
	light*=(highest-excess+excess/(1.+2.16*excess))/max(.0001,highest);
	if(!economy)light+=.139*sodium*sodium_well+.022*steel*local_hot;
	light+=glow*.87;
	// The descending plumb line and yellow alignment rails are unlit.
	// Preserve their chroma even where they pass over the steel landing.
	float abyss=1.-smoothstep(-16.,-2.,h);
	// The bed is graphite. Its diffuse finish preserves the contrast of
	// the registration edges as the camera turns across the metal floor.
	if(f>15.5 && f<16.5 && h< -1.8) light*=.77;
	light*=1.-.36*abyss;
	if(f>3.5 && f<4.5)light=mix(light,c/.31,.69);
	light=mix(light,vec3(.142,.149,.142),.35*smoothstep(3.,15.,z));
	// Lighting is expressed in lift-local units. Keep the metal stanchions
	// dark, with saturated paint and wiring lights separating from the room.
	float metal=step(.5,f)*(1.-step(2.5,f));
	float cabin=1.-smoothstep(1.34,2.49,max(abs(tram.z),abs(tram.x)*.77));
	light*=1.-.168*metal-.081*(1.-cabin);
	light*=mix(vec3(1.,1.,1.),vec3(1.018,.973,.825),cabin*.52);
	// Soot from the impacts builds up on the moving crash bars.
	float car_mask=step(abs(tram.x),1.814)*step(abs(tram.z),1.34)*step(.0,tram.y)*step(tram.y,3.07);
	light*=1.-damage*car_mask*smoothstep(.36,.81,patch+.21*grain)*.76;
	if(detailed){
		// Cool fill from the clerestory, with pools of light on the
		// wheel housings and wet, machined edges of the crash barriers.
		float slats=smoothstep(.04,.74,sin(p.x*2.4-p.y*1.71+.37*p.z));
		float damp=smoothstep(.18,.82,dirt+.09*patch);
		float rim_low=smoothstep(.42,1.,rim)*(.42+.58*slats);
		float bar=max(.0,dot(normalize(vec3(-.71,.53,.39)),r));
		light+=vec3(.173,.234,.267)*(.33+.57*near_obj)*polished*(rim_low+.43*damp*pow(bar,18.));
		light+=vec3(.11,.145,.158)*damp*slats*key*(1.-near_obj)*high;
		light*=vec3(.987,.991,1.011);
	}
	if(fire_power>.0 || alt_power>.0){
		vec3 delta=hot-p;
		vec3 other=hot_alt-p;
		float energy=fire_power/(1.+dot(delta,delta)*.57);
		float second=alt_power/(1.+dot(other,other)*.57);
		if(second>energy){
			energy=second;
			delta=other;
		}
		vec3 aim=normalize(delta+vec3(.0001));
		float diffuse=max(.0,dot(n,aim));
		float spec=pow(max(.0,dot(r,aim)),9.);
		vec3 flare=vec3(1.,.264,.072)*energy*(.133+.46*diffuse+.47*spec*polished);
		flare+=vec3(1.,.64,.48)*.156*energy*energy;
		light+=flare/(1.+flare.r*.391);
	}
	light+=vec3(.014,.016,.015);
	if(!OUTPUT_IS_SRGB)light=pow(max(light,vec3(.0)),vec3(2.2));
	ALBEDO=light;
}
