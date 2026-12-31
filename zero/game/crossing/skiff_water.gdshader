shader_type spatial;
render_mode unshaded,cull_back,fog_disabled;

uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
uniform sampler2D shore_plan:filter_nearest,repeat_disable;
uniform int quality;
uniform bool reduced;
uniform float pressure;
uniform vec2 drawbridge;  // cos and sin of the heel angle
uniform vec4 flow;      // hull xz, speed, elevation
uniform vec4 tangent;   // forward and right of channel
uniform vec4 scene;     // time, steering, recent impact, signed turn
uniform vec4 muzzle;    // operating bow station, zero in reduced mode
uniform vec4 blast;     // strongest explosion position, intensity
uniform vec4 escort;    // nearest launch xz, cosine and sine of yaw
uniform vec4 berth_0;
uniform vec4 berth_1;
uniform vec4 berth_2;
uniform vec3 trail;     // measured transom offsets at 3, 6 and 9 m astern
uniform float haze_rate=.006;
varying vec3 world;
varying vec4 river;     // station, lateral distance, cos and sin of heading
varying vec3 swell;     // slope, sea exposure

// The normal comes from the same travelling waves that displace the mesh.
// A small second harmonic sharpens the crests and broadens the troughs.
vec3 wave(vec2 p,vec2 k,float t,float amplitude){
	float phase=dot(k,p)+t;
	float s=sin(phase);
	float c=cos(phase);
	return amplitude*vec3(-k*c*(1.+.38*s),s+.19*s*s-.095);
}
void vertex(){
	vec2 rim=max(abs(VERTEX.xz)-vec2(20.,30.),vec2(.0));
	VERTEX.xz+=sign(VERTEX.xz)*rim*rim*rim*vec2(.125,VERTEX.z<0.?.268:.038);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=world.xz;
	float t=scene.x;
	float d=-p.y;
	float x=p.x-19.*sin(.0188*d)-11.*sin(.0094*d);
	float bend=.3572*cos(.0188*d)+.1034*cos(.0094*d);
	float norm=inversesqrt(1.+bend*bend);
	float s=d+x*bend*norm*norm;
	river=vec4(s,x*norm,norm,-bend*norm);
	float sea=smoothstep(289.,342.,s)*(1.-smoothstep(614.,696.,s));
	float shelter=(1.-.39*smoothstep(813.,837.,s))*(reduced?.57:1.);
	vec3 h=wave(p,vec2(.263,-.539),2.44*t,.044+.085*sea);
	h+=wave(p,vec2(.648,.258),-2.61*t,.038+.046*sea);
	h+=wave(p,vec2(-.423,.974),3.21*t,.024+.017*sea);
	if(quality>=1)h+=wave(p,vec2(1.17,-1.28),-4.12*t,.019);
	if(quality>=2)h+=wave(p,vec2(-.74,-2.01),4.58*t,.013);
	if(quality==3)h+=wave(p,vec2(2.17,2.98),-6.02*t,.007);
	float dist=length(p-CAMERA_POSITION_WORLD.xz);
	h*=shelter*(1.-smoothstep(27.,89.,dist));
	// Avoid clipping through the stern and into the forward deck in a swell.
	h.z*=.48+.52*smoothstep(.9,4.2,length(p-flow.xy));
	VERTEX.y=h.z;
	world.y=h.z;
	swell=vec3(h.xy,sea);
}
float line(float d,float radius,float slope){
	return 1.-smoothstep(radius,radius+slope,abs(d));
}
float hash(float a){return fract((a*.1657+.887)*fract(a*.145+.452)*113.71);}
// In the open basin the quay gives way to the actual moored vessels.
// A ray through the moving normal intersects the nearest feeder in its own
// berth coordinates. This grounds the hull without another scene render.
vec3 feeder(vec3 base,vec2 at,vec3 reflected,float chop){
	vec4 mooring=at.y> -455.?berth_0:(at.y> -555.?berth_1:berth_2);
	mat2 local=mat2(vec2(mooring.z,mooring.w),vec2(-mooring.w,mooring.z));
	vec2 q=local*(at-mooring.xy);
	vec2 dir=local*reflected.xz;
	vec2 ext=vec2(6.17,34.1);
	vec2 delta=1./max(abs(dir),vec2(.0001));
	vec2 slab_near=(-ext-q*sign(dir))*delta;
	vec2 slab_far=(ext-q*sign(dir))*delta;
	float entry=max(.0,max(slab_near.x,slab_near.y));
	float exit=min(slab_far.x,slab_far.y);
	vec2 deck=q+entry*dir;
	float taper=smoothstep(22.,35.,abs(deck.y));
	float envelope=6.18-(deck.y<.0?3.8:1.52)*taper;
	float silhouette=1.-smoothstep(envelope-1.22,envelope+1.13,abs(deck.x)+chop*.73);
	float height=reflected.y*entry+chop;
	if(entry<exit && height<9.7){
		float rust=1.-smoothstep(.51,.83,height);
		float boot=smoothstep(.751,.916,height)*(1.-smoothstep(1.18,1.64,height));
		vec3 tint=mix(vec3(.111,.159,.155),vec3(.326,.151,.109),rust);
		tint+=vec3(.268,.297,.281)*boot;
		base=mix(base,tint,.78*silhouette*(1.-smoothstep(6.7,9.7,height)));
	}
	float edge=max(abs(q.x)-ext.x,abs(q.y)-ext.y);
	return base*(.731+.269*smoothstep(.24,5.1,edge+chop));
}

void fragment(){
	float t=scene.x;
	vec2 p=world.xz;
	vec3 view=CAMERA_POSITION_WORLD-world;
	float dist=max(.001,length(view));
	view/=dist;
	float sea=swell.z;
	float s=river.x;
	float x=river.y;
	float bore=smoothstep(817.,834.,s);
	float inside=smoothstep(797.,842.,-CAMERA_POSITION_WORLD.z);
	vec2 noise=texture(grit,p*.0459+t*vec2(-.001,.009)).gb;
	vec2 coord=vec2(dot(vec2(.913,.407),p),dot(vec2(-.407,.913),p));
	vec3 a=texture(grit,p*vec2(.063,.166)+noise.xy*.102+t*vec2(-.0129,.049)).rbg;
	vec3 b=texture(grit,coord*vec2(.048,.229)-noise.yx*.117+t*vec2(-.031,.037)).bgr;
	float turbulence=.35*a.y+.44*b.x+.21*b.y;
	float wind=.71+.42*noise.x+.24*sea;
	float crisp=1.-smoothstep(12.,47.,dist);
	vec2 slope=vec2(a.g+b.x-1.,a.x+b.y-1.)*vec2(.162,.238);
	slope+=vec2(.135,.169)*(noise-.5);
	if(quality>=2){
		vec2 capillary=texture(grit,coord*vec2(.211,.589)+b.xy*.062+t*vec2(.026,-.083)).gb;
		slope+=(capillary-.5)*vec2(.095,.12)*crisp;
		turbulence+=crisp*(capillary.x-.5)*.16;
	}
	if(quality==3){
		vec2 curl=texture(grit,p*vec2(.817,.422)+a.xy*.046+t*vec2(.094,.047)).bg;
		slope+=(curl-.5)*.077*crisp;
	}
	slope*=wind*(.55+.45*crisp)*(reduced?.63:1.);
	vec2 ripple=slope+swell.xy;
	vec3 n=normalize(vec3(ripple.x,1.,ripple.y));
	vec3 refl=reflect(-view,n);
	vec2 local=vec2(dot(tangent.zw,p-flow.xy),-dot(tangent.xy,p-flow.xy));
	float fres=.145+.848*pow(clamp(1.-dot(view,n),.0,1.),3.52);
	vec2 dir=mat2(river.zw,vec2(-river.w,river.z))*refl.xz;
	float lateral=dir.x;
	float bank=sign(lateral);
	float hit=max(.0,(14.35+16.*sea-x*bank)/max(.028,abs(lateral)));
	float y=hit*refl.y+2.16*(b.x-.5)+1.48*(a.x-.5);
	float z=s-hit*dir.y*river.z+1.392*(a.z-.51)+1.327*(b.x-.47);
	float blur=smoothstep(8.,46.,hit);
	float fixture=abs(mod(z+8.-bore*6.,16.)-8.);
	float light=abs(fixture-5.3);
	float chop=(a.x-.5)*.28+(b.y-.5)*.43;
	// Two different shore profiles. The reach between the breakwaters
	// narrows at the actual 5.81 m wide floating service pontoons.
	float jetty=smoothstep(306.,310.,s)*(1.-smoothstep(659.,663.,s));
	float bankEdge=14.36-abs(x)-bore*.73*line(abs(mod(s+2.,16.)-8.)-5.37,.45,.47);
	float pierEdge=abs(abs(x)-13.45)-2.958;
	float edge=mix(bankEdge,pierEdge,jetty);
	float proximity=1.-smoothstep(-.13,1.87,edge+chop);
	float windrow=clamp(.51+1.34*world.y+.87*(turbulence-.5)+.91*ripple.y,.0,1.);
	float sharpness=reduced?.21:1.;
	vec3 color=vec3(.0);
	if(bore<1.){
		float box=floor((z+2.117*(a.y-.479))/6.316);
		float height=6.884+9.83*hash(box);
		float facing=1.-smoothstep(height-2.2,height+2.,y);
		vec3 sky=mix(vec3(.758,.781,.822),vec3(.24,.268,.344),clamp(refl.y*1.417,.0,1.));
		vec3 building=mix(vec3(.169,.208,.223),vec3(.28,.311,.327),step(.78,fract(y*.318)));
		building=mix(building,vec3(.424,.201,.137),step(.724,hash(box+2.27)));
		float bankLight=line(light,.16,.712+blur)*line(y-2.44,.45,2.94)*(1.-.93*blur);
		vec3 sun=normalize(vec3(.339,.223,-.929));
		float spec=clamp(dot(refl,sun),.0,1.);
		float glint=pow(spec,118.)*.45+pow(spec,13.)*.24;
		vec3 sunlight=vec3(1.,.886,.66);
		sky+=glint*sunlight;
		vec3 dock=mix(sky,building,facing*(1.-.66*sea));
		// Project the two red cantilevers and the side pontoons. Keep
		// the wide sky between them. Overhead beams are 14.5 m high.
		if(sea<.96){
			float beam=s-dir.y*14.52*river.z/max(.147,refl.y);
			float span=beam<480.?min(abs(beam-48.),abs(beam-112.)):min(abs(beam-704.),min(abs(beam-736.),abs(beam-800.)));
			float girder=line(span-2.86,.473,1.46)*smoothstep(.13,.36,refl.y);
			dock=mix(dock,vec3(.334,.159,.113),girder*.83);
		}
		if(jetty>.0){
			float path=(10.54-x*bank)/max(.037,abs(lateral));
			float low=line(path*refl.y-.54,.36,.69)*step(.0,path)*jetty*(1.-smoothstep(17.,41.,path));
			dock=mix(dock,vec3(.079,.099,.112)+vec3(.089,.072,.058)*a.x,low);
		}
		vec3 depth=mix(vec3(.027,.096,.116),vec3(.181,.295,.306),windrow);
		color=mix(depth,dock,.084+.776*fres);
		color+=sunlight*bankLight*facing*(.162+.371*noise.x)*(1.-.79*sea);
		if(sea>.18 && abs(x)>9.)color=feeder(color,p+noise.xy*.78,normalize(refl+vec3(b.y-.5,.0,a.x-.5)*.052),2.32*(a.x-.5));
		// Keep the chase horizon legible under the low sun. Compress
		// subpixel peaks where wave normals change across the pixel.
		float silver=pow(spec,324.)*crisp*sharpness;
		color+=sunlight*(.151*glint+.32*silver)*(.5+.51*windrow);
		color+=vec3(.188,.274,.261)*smoothstep(.62,.84,windrow)*sea*crisp;
		float cover=1.-smoothstep(4.,15.,abs(s-175.5));
		color*=1.-.247*cover;
		if(s>470. && s<555.){
			// The raised sluice casts a wide shadow at its two piers.
			float span=s-dir.y*10.49*river.z/max(.124,refl.y);
			float under=line(span-544.,1.871,2.784)*smoothstep(.069,.265,refl.y);
			float lamp=line(mod(x+dir.x*10.49/max(.124,refl.y),4.72)-2.36,.217,.993);
			color=mix(color,vec3(.069,.121,.134)+vec3(.41,.367,.214)*lamp*turbulence,.849*under);
			color*=1.-.422*line(s-541.7,2.637,4.837);
		}
		if(s<39.){
			// Intersect a reflected ray with the two actual moving surfaces.
			// The 35.1 m line is the hinge axis in the bent channel frame.
			float reach=(35.1-s)/max(.14,-dir.y*river.z);
			float off=abs(x+reach*dir.x+chop);
			float h=reach*refl.y+chop;
			float height=1.97+(13.33-off)*drawbridge.y/max(.18,drawbridge.x);
			float face=line(h-height,.36,1.+1.36*refl.y);
			float gear=step(.0,reach)*step(off,13.43)*step(13.33*(1.-drawbridge.x),off);
			color=mix(color,vec3(.048,.108,.129),.817*gear*face);
			float head=line(h-1.66-height,.37,.93)*line(off-13.33+13.06*drawbridge.x,.171,.66);
			color+=vec3(.714,.093,.052)*head*step(.0,reach);
		}
	}
	if(bore>.0){
		// Alternate the actual warm and cool lamps in 16 m bays. Two
		// overhead runs and narrow pier lights split over moving crests.
		float module=floor((z-830.)/16.)+step(bank,.0);
		vec3 lamp=mix(vec3(.718,.871,1.),vec3(1.,.769,.462),line(mod(module,3.)-1.,.02,.08));
		float tunnel=line(light,.072,1.247+blur*.91)*(1.-.926*blur);
		float depth=1.-smoothstep(6.9,9.,y);
		vec3 blackwater=mix(vec3(.034,.058,.081),vec3(.096,.173,.18),windrow);
		blackwater+=lamp*tunnel*depth*(.078+.452*a.y+.261*fres);
		float top=16./max(.164,refl.y);
		float wall=abs(x+lateral*top);
		float bed=line(wall-5.476,.226,1.584);
		float ceiling=s-dir.y*top*river.z;
		float lightbar=line(mod(ceiling+2.,16.)-8.,2.94,3.69);
		blackwater+=vec3(.678,.819,.891)*bed*(.116+.694*turbulence)*smoothstep(.0,.427,refl.y)*(.23+.77*lightbar);
		// Inspection bridges at 886, 966 and 1046 m.
		float gantry=line(mod(s-846.,80.)-40.,1.18,6.36);
		blackwater+=vec3(.083,.091,.086)*gantry*line(abs(x)-5.2,.77,3.25)*windrow;
		float cover=line(mod(s-dir.y*12.7*river.z/max(.164,refl.y)-846.,80.)-40.,.52,2.26);
		float mirror_x=abs(x+lateral*12.7/max(.164,refl.y));
		blackwater+=vec3(.747,.644,.471)*cover*line(mirror_x-8.614,.32,1.69)*turbulence*smoothstep(.19,.39,refl.y);
		if(s>852. && s<958.){
			// Diffuse daylight from the upper gallery and two reflected
			// impeller housings interrupted by the moving wave normals.
			float shaft=line(s-934.,4.217,8.786);
			float beams=line(mod(s+x*.131+1.5,3.)-1.5,.481,.881);
			float opening=line(s-36.*dir.y*river.z-936.,4.886,6.431);
			float lens=length(vec2(abs(x+36.*lateral)-8.451,36.*refl.y-11.431));
			blackwater+=vec3(.196,.294,.356)*shaft*windrow*(.637+.517*beams);
			blackwater+=vec3(.272,.351,.394)*opening*line(lens,.937,3.144)*a.y;
		}
		if(s>987. && s<1025. && abs(x)>4.){
			vec2 delta=vec2(abs(x)-10.551-pressure,abs(s-(x<.0?998.:1014.))-3.314);
			float d=length(delta)+.869*(a.r+b.g-1.)+.393*(noise.x-.5);
			float crown=line(d-1.02,.262,.492)*turbulence;
			float outer_ring=line(d-2.176,.018,.284)*smoothstep(.34,.621,turbulence);
			float foam=line(d,.428,2.114)*(.117+.794*windrow)+.482*crown+.213*outer_ring;
			float ripples=.064*cos(d*8.17-t*9.734)*line(d-2.528,.239,1.683);
			blackwater+=vec3(.627,.774,.762)*(foam+ripples)*(.682+.649*b.y);
		}
		float endcap=smoothstep(1090.,1124.,s);
		float doors=line(abs(x+dir.x*(1136.-s))-6.634+1.316*(a.x-.422),.17,1.31);
		blackwater+=vec3(.671,.516,.293)*doors*endcap;
		color=mix(color,blackwater,bore);
	}
	// Project the nearest barrier into the same bent coordinates used
	// for the bank. Each missing side has an edge well outside the canal.
	if(s>311.&&s<1117.&&abs(x)<14.){
		vec4 gap=texelFetch(shore_plan,ivec2(int(s+.5),0),0);
		if(gap.w>.0){
			float front=gap.x-s-gap.w;
			float side=min(x-gap.y,gap.z-x);
			float frame=max(side,abs(gap.x-s)-gap.w);
			edge=min(edge,frame);
			proximity=max(proximity,1.-smoothstep(.0,1.79,frame+chop));
			float reach=max(.0,front)/max(.22,-dir.y*river.z);
			float across=x+reach*lateral+chop*2.1;
			float v=reach*refl.y+chop*1.8;
			float edgeX=min(across-gap.y,gap.z-across);
			float cover=(1.-smoothstep(-.23,.43,edgeX))*(1.-smoothstep(1.1,2.97,v));
			float hull=smoothstep(-.6,.13,front)*(1.-smoothstep(5.,9.9,front));
			vec3 facet=vec3(.079,.103,.118);
			if(gap.w<1.6){
				vec3 enamel=texelFetch(shore_plan,ivec2(int(gap.x),1),0).rgb;
				vec4 spans=texelFetch(shore_plan,ivec2(int(gap.x),2),0);
				vec2 extent=across-gap.y<gap.z-across?spans.xy:spans.zw;
				float crate=step(.01,extent.y)*line(-edgeX-extent.x,extent.y,.47);
				float stripe=step(.52,fract(edgeX*.53+chop));
				facet+=mix(vec3(.312,.107,.049),vec3(.279,.26,.212),stripe)*line(v-.76,.079,.336);
				facet=mix(facet,enamel*.741,smoothstep(.94,1.57,v)*crate);
				cover*=mix(1.-smoothstep(.93,1.53,v),1.,crate);
				float lens=line(edgeX+.363,.023,.384)*line(v-2.8,.18,1.31);
				color+=vec3(.83,.131,.056)*lens*hull;
			}
			color=mix(color,facet,.827*hull*cover);
		}
	}
	// A narrow wet contact rim, detached strings of foam and eddies.
	float trace=edge+chop+.23*world.y;
	float froth=line(trace-.121,.026,.167)+.48*line(trace-.498,.035,.29);
	float scraps=smoothstep(.383,.742,.6*a.y+.4*b.y+.139*noise.x);
	color*=1.-.632*proximity;
	color+=vec3(.604,.714,.669)*froth*scraps*(.43+.29*sea-.161*bore);

	// Contact shadow, disturbed water and a broken reflection of the two red
	// running lights. The launch's yaw and centre come from the contact mesh.
	if(dot(escort.zw,escort.zw)>.5){
		mat2 axes=mat2(escort.zw,vec2(-escort.w,escort.z));
		vec2 at=axes*(p-escort.xy);
		float hull=max(abs(at.x)-1.39+smoothstep(1.35,3.64,-at.y),abs(at.y)-2.87);
		color*=.39+.61*smoothstep(-.07,1.28,hull+.41*(a.x-.5));
		float tail=abs(at.x)-1.29-.182*max(.0,at.y-1.);
		float crest=1.-smoothstep(.04,.74,abs(tail+.62*(b.y-.5)));
		crest*=smoothstep(-1.,2.,at.y)*(1.-smoothstep(2.24,8.9,at.y));
		color+=vec3(.481,.528,.472)*crest*smoothstep(.34,.676,turbulence);
		vec2 reflected=at+axes*refl.xz*(2.18/max(.16,refl.y));
		vec2 lens=vec2(abs(reflected.x)-1.09,reflected.y*.421);
		float red=1.-smoothstep(.08,.73,dot(lens,lens));
		color+=vec3(.435,.072,.05)*red*a.g;
	}

	// The bow parting wave and each engine wash are evaluated independently.
	if(abs(local.x)<10. && local.y> -6. && local.y<32.){
		float wet=1.-smoothstep(.0,.786,flow.w);
		float yaw=scene.w*.373;
		vec2 bottom=mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)))*local;
		float under=length(bottom/vec2(1.584,3.411));
		color*=1.-(.34+.51*wet)*(1.-smoothstep(.483,1.356,under));
		float stern_area=1.-smoothstep(.0,.72,max(abs(bottom.x)-1.34,abs(bottom.y-2.67)-.48));
		color*=1.-.69*wet*stern_area;
		float calm=wet*(1.-smoothstep(.0,.77,flow.z));
		if(calm>.0){
			vec2 dark=bottom+vec2(.84*(a.x-.5),1.74*(b.x-.5));
			float hull=1.-smoothstep(.0,.62,max(abs(dark.x)-1.05,abs(dark.y-3.47)-.753));
			float lens=1.-smoothstep(.0,.246,abs(abs(dark.x)-.84));
			float red=lens*(1.-smoothstep(.23,1.87,abs(dark.y-4.16)));
			color=mix(color,vec3(.027,.073,.106),hull*calm*.88);
			color+=vec3(.72,.203,.081)*red*calm*a.y;
		}
		float back=clamp(local.y+2.21,0.,28.);
		float stern=bottom.y;
		float age=max(.0,stern-2.67)/3.;
		float arc=mix(.0,trail.x,min(age,1.));
		arc=mix(arc,trail.y,clamp(age-1.,.0,1.));
		arc=mix(arc,trail.z,clamp(age-2.,.0,1.));
		float lane=mix(bottom.x,local.x+2.67*sin(yaw)-arc,smoothstep(.0,.57,age));
		float off=abs(lane);
		float width=.713+1.213*sqrt(back*.56)+back*.044;
		float falloff=exp(-max(.0,back-4.)*.165)*smoothstep(-.3,1.28,back);
		float rail=off-width+.642*(a.g-.49);
		float crest=1.-smoothstep(.091,.334+.091*back,abs(rail));
		float agitation=.51*(b.z-.526)+.71*(a.x-.476);
		float churn=1.-smoothstep(.038,.496+.102*back,abs(off-.445-.051*back+agitation));
		float foam=churn*smoothstep(2.23,2.88,stern)*.94;
		float insideHull=1.-smoothstep(.713,.989,off/width);
		float drift=sin(stern*4.73-t*9.45+b.x*4.98-off*2.4)+.07;
		foam+=.32*insideHull*smoothstep(1.76,4.18,stern)*(.838+.362*drift);
		foam+=1.143*crest+.21*exp(-abs(rail)*2.56);
		float spume=smoothstep(.381,.792,turbulence+.157*a.b);
		float wakeTail=max(wet,smoothstep(4.,7.,back)*.648);
		vec2 jets=texture(grit,vec2(lane*.78+noise.y*.329,stern*.224-t*1.249)).gb;
		float tendril=1.-smoothstep(.018,.193,abs(jets.y-.554+.241*(a.g-.5)));
		foam*=flow.z*falloff*wakeTail*(.019+.678*spume+.452*jets.x+.325*tendril);
		foam+=flow.z*wet*stern_area*(.267+.437*tendril)*smoothstep(2.226,2.811,stern);
		float splash=scene.z*(1.-smoothstep(.324,1.586,abs(length(local*vec2(1.,.663))-(1.-scene.z)*4.9+.62*(a.x-.54))));
		float braid=line(off-1.32-.256*back+chop,.061,.471);
		foam+=braid*spume*flow.z*.725*falloff;
		float trough=line(rail+.68,.05,.67);
		color*=1.-.35*trough*flow.z*falloff;
		foam+=splash*(.61+.36*spume)+.176*wet*(1.-smoothstep(.036,.133,abs(under-1.+(a.g-.519)*.425)));
		color=mix(color,mix(vec3(.916,.957,.948),vec3(.508,.587,.661),bore),clamp(foam,.0,.92));
	}
	// Let the same moving slopes pick up the nearest explosion. Light grazes
	// the camera-facing waves and falls off quickly outside the impact area.
	if(blast.w>.0){
		vec3 delta=blast.xyz-world;
		float range2=dot(delta,delta);
		float spec=clamp(dot(delta,refl)*inversesqrt(range2+.02),.0,1.);
		float reflection=.73*pow(spec,36.)/(1.+.011*range2);
		float spill=.43/(1.+.118*range2);
		color+=vec3(1.,.553,.237)*blast.w*(reflection+spill)*(.54+.88*turbulence);
	}

	// Reflected fire is local to the bow, never a screen-space filter.
	if(muzzle.w>.0 && dist<23. && quality>0){
		vec3 delta=muzzle.xyz-world;
		float d2=dot(delta,delta);
		vec3 toward=delta*inversesqrt(d2+.01);
		float centre=pow(max(.0,dot(refl,toward)),12.);
		float spread=(.22+.83*centre+.11*windrow)/(1.+.135*d2);
		color+=vec3(1.,.485,.137)*spread*muzzle.w*(.56+.68*turbulence);
	}
	float fog=1.-exp(-max(.0,dist-6.5)*haze_rate*(1.+.27*bore));
	float lock_haze=smoothstep(77.,124.,min(dist,-p.y-811.));
	fog=mix(fog,1.,lock_haze);
	vec3 mist=mix(vec3(.653,.676,.726),vec3(.242,.284,.327),max(inside,.89*smoothstep(823.,848.,s)));
	fog=mix(fog,1.,bore*.31*smoothstep(10.,67.,dist));
	color=mix(color,mist,fog);
	color=mix(color,vec3(dot(color,vec3(.247,.665,.088))),.162);
	ALBEDO=OUTPUT_IS_SRGB?color:pow(max(color,vec3(.0)),vec3(2.2));
}
