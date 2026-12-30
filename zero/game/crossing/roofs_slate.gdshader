shader_type spatial;
render_mode unshaded,cull_back,fog_disabled;

uniform sampler2D grit: repeat_enable, filter_linear_mipmap;
uniform sampler2D baked: repeat_disable, filter_linear_mipmap;
uniform sampler2D pier_depth: repeat_disable, filter_linear;
uniform vec4 pier_rect;
uniform vec4 pier_ray;
uniform sampler2D printmap: repeat_disable, filter_linear_mipmap;
uniform sampler2D skyglass: repeat_disable, filter_linear;
uniform float clock;
uniform bool mirrored=false;
uniform bool detailed;
uniform bool ultra;
uniform vec4 guard_step;
uniform vec4 step_l;
uniform vec4 step_r;
uniform vec3 obs;
uniform vec3 quarry;
// Vertex alpha indexes a pair of stationary fixtures. Deck zero is unassigned.
// Signed intensity distinguishes a warm lamp from a fluorescent one.
uniform vec4 fixtures[28];
uniform vec4 worklights[28];
varying vec3 w;
varying vec3 n;
varying flat vec4 lamp;
varying flat vec4 fill;

const vec3 sodium=vec3(.981,.821,.652);
const vec3 mercury=vec3(.726,.874,.801);
const vec3 steel=vec3(.691,.721,.713);
const vec3 town=vec3(.174,.247,.245);
const vec3 light_axis=vec3(.91,1.,-1.12);

float hash(vec2 t){
	vec3 p=fract(vec3(t.xyx)*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float sat(float x){return clamp(x,.0,1.);}
float band(float v,float s){return smoothstep(0.,s,v)*smoothstep(0.,s,1.-v);}
float panel(vec2 st,vec2 x,vec2 y,float s){
	vec2 a=smoothstep(x-vec2(s),x,st)*(1.-smoothstep(y,y+vec2(s),st));
	return a.x*a.y;
}
float stripe(float v,float edge,float blur){
	return 1.-smoothstep(edge,edge+blur,abs(fract(v)-.5));
}

float pier_shadow(vec3 N){
	vec3 hit=w+N*.28;
	vec2 uv=(hit.xz+hit.y*pier_ray.xy-pier_rect.xy)*pier_rect.zw;
	float y=pier_ray.z+pier_ray.w*textureLod(pier_depth,uv,0.).r;
	float upper=smoothstep(.2,1.17,y-hit.y);
	if(ultra){
		vec2 shift=vec2(.195,.117)*pier_rect.zw;
		float a=textureLod(pier_depth,uv+shift,0.).r;
		float b=textureLod(pier_depth,uv-shift,0.).r;
		upper=.5*upper+.25*dot(vec2(1.),smoothstep(vec2(.2),vec2(1.17),pier_ray.z+pier_ray.w*vec2(a,b)-hit.y));
	}
	return upper*band(uv.x,.04)*band(uv.y,.04);
}

void vertex(){
	w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=mat3(MODEL_MATRIX)*NORMAL;
	int slot=int(round(COLOR.a*255.));
	if(slot>27){slot=0;}
	lamp=fixtures[slot];
	fill=worklights[slot];
}

// Windows share floor plans, but each bay has its own shade, occupancy,
// sill and back wall. The recess moves against the mullions as the eye moves.
vec3 facade(vec3 wall,vec2 tex,float id,vec3 v,vec3 N,float d,float stain){
	vec2 cell=floor(tex);
	vec2 q=fract(tex);
	float bay=hash(cell+id);
	float level=hash(vec2(id+2.,cell.y));
	float block=hash(vec2(id,2.1));
	float k=clamp(d*.00048,.008,.082);
	float wide=step(.45,block);
	float ledge=mix(.19,.296,wide);
	float bottom=ledge+.041;
	float inside=panel(q,vec2(.107,bottom),vec2(.942,.871),k);
	float belt=1.-smoothstep(.0,.141,q.y);
	float strip=1.-smoothstep(.008,k+.01,abs(q.y-ledge));
	vec3 body=wall*(.67+.348*level)*(.67+.33*band(q.x,.04)*band(q.y,.036));
	body*=1.-.38*belt-.13*smoothstep(.61,.84,stain);
	body+=steel*(.118*strip+.05*smoothstep(.87,.93,q.y));
	vec2 pane=(q-vec2(.107,bottom))/vec2(.835,.871-bottom);
	float across=dot(v,vec3(N.z,.0,-N.x));
	float facing=max(.22,dot(N,v));
	vec2 recess=pane-vec2(across,v.y)*(.241/facing);
	float rear=panel(recess,vec2(.014,.04),vec2(.98,.984),.06);
	float warmth=hash(floor(tex*vec2(.217,.493))+id);
	float lit=smoothstep(.58,.708,bay*.718+level*.282);
	vec3 glow=mix(vec3(.703,.751,.727),vec3(.942,.762,.597),step(.391,warmth));
	float shade=.43+.59*hash(cell-id);
	vec3 glass=mix(vec3(.048,.068,.069),vec3(.179,.242,.226),pane.y*.63+.32*bay);
	glass+=town*(1.-facing)*(.38+.32*stain);
	float under=.64+.4*rear-.26*(1.-smoothstep(.07,.26,recess.y));
	if(detailed && d<68.){
		float blind=step(.32,warmth)*(1.-smoothstep(.065,.125,abs(pane.x-.51+.34*level)));
		float desk=panel(recess,vec2(.13,.028),vec2(.82,.19+.16*bay),.026);
		float cabinet=panel(recess,vec2(.52,.095),vec2(.859,.62),.022)*step(.72,warmth);
		under*=1.-.35*blind-.29*desk-.34*cabinet;
		under+=panel(recess,vec2(.217,.778),vec2(.786,.837),.019)*.61;
		float slats=stripe(pane.y*13.,.14,.107);
		under*=1.-.26*slats*smoothstep(.29,.47,bay)*smoothstep(.64,.71,pane.y);
		// Recessed shades and the opposite skyline move at different speeds.
		vec3 refl=reflect(-v,N);
		float bin=floor((refl.x+refl.z)*19.);
		float high=hash(vec2(bin,id))*.34-.093;
		glass+=mix(town,steel,smoothstep(high,high+.04,refl.y))*(.06+.21*(1.-facing));
	}
	glass=mix(glass,glow*(shade*under*(.73+.32*pane.y)),lit);
	float divider=1.-smoothstep(.012,k+.02,abs(q.x-.54));
	float transom=1.-smoothstep(.013,.017+k,abs(q.y-.713));
	glass*=1.-max(divider*.68,wide*.61*transom);
	glass*=.7+.3*band(pane.x,.055)*band(pane.y,.059);
	body+=glow*.119*lit*exp(-abs(q.y-ledge)*8.)*band(q.x,.31);
	return mix(body,glass,inside);
}

// Cold stores have continuous clerestories, an insulated skin and a
// weathered skirt. The staggered panels follow the actual floor count.
vec3 storehouse(vec3 wall,vec2 tex,float id,float d,float stain){
	vec2 q=fract(tex);
	vec2 cell=floor(tex);
	float k=clamp(d*.00055,.006,.08);
	float seam=band(q.x,k+.026)*band(q.y,k+.021);
	float belt=1.-smoothstep(.049,.093,q.y);
	float drip=1.-smoothstep(.1,.61,abs(q.y-.18));
	float age=hash(cell+id);
	vec3 skin=wall*(.87+.26*age)*(.61+.39*seam-.24*belt-.13*drip*stain);
	skin+=steel*.113*stripe(q.y+.435,.016,k);
	float blank=step(.86,hash(vec2(cell.y,id)))+step(.83,hash(vec2(cell.x,id+14.)));
	if(blank>.5)return skin;
	float inset=panel(q,vec2(.019,.36),vec2(.981,.817),k);
	vec3 glass=mix(vec3(.071,.114,.12),vec3(.198,.287,.276),q.y);
	float lit=smoothstep(.59,.7,hash(vec2(floor(cell.x*.257),cell.y)+id*.33));
	vec3 spill=mix(mercury,sodium,step(.56,hash(vec2(cell.y,43.))));
	glass=mix(glass,spill*(.39+.247*age+.18*q.y),lit);
	float bar=stripe(q.x*2.+.5,.037,k);
	glass*=.49+.51*band((q.y-.36)/.456,.103)-.32*bar;
	return mix(skin,glass,inset);
}

vec3 bulb(vec4 source){
	return mix(mercury,sodium,step(.0,source.w))*abs(source.w);
}

vec3 hardware_light(vec4 source,vec3 N,vec3 R,float spec){
	vec3 to=source.xyz-w;
	float r2=max(.001,dot(to,to));
	vec3 dir=to*inversesqrt(r2);
	float glint=pow(sat(dot(dir,R)),30.)*spec;
	return bulb(source)*(.53*sat(dot(dir,N))+.51*glint)/(1.+.15*r2);
}

vec3 lamp_reflect(vec4 source,vec3 to_eye,vec2 shift,float wet){
	vec3 diff=source.xyz-w;
	vec2 delta=diff.xz;
	vec2 axis=normalize(to_eye.xz+vec2(.00001));
	float along=-dot(delta,axis);
	float across=delta.x*axis.y-delta.y*axis.x;
	float wobble=across+shift.x*.831+shift.y*.32;
	float smear=exp(-.023*along*along-1.773*wobble*wobble)*smoothstep(-1.,1.4,along);
	float cone=1./(1.+.288*dot(delta,delta));
	vec2 bounce=delta+to_eye.xz*(diff.y/max(.146,to_eye.y));
	bounce+=shift*vec2(1.41,3.33);
	float central=exp(-1.23*dot(bounce,bounce));
	return bulb(source)*(.319*cone+(.606*smear+.797*central)*(.217+.793*wet));
}

float shoe(vec4 foot){
	float t=clock-foot.w;
	vec2 pf=w.xz-foot.xz;
	float rim=abs(length(pf)-t*.86);
	return (1.-smoothstep(.008,.041,rim))*(1.-sat(t*1.68))*step(.0,t);
}

float contact(vec3 foot,vec2 shadow){
	vec3 off=foot-w;
	float lift=abs(off.y);
	float pen=exp(-dot(off.xz,off.xz)*4./(.92+lift*.37));
	vec2 diff=off.xz+shadow*clamp(dot(-off.xz,shadow),0.,1.04);
	float cast=exp(-dot(diff,diff)*6.2);
	return (.29*cast+.32*pen+.246*exp(-dot(off.xz,off.xz)*34.))*sat(1.-lift*.44);
}

float silhouette(vec3 foot,vec3 v,float smear){
	vec2 delta=w.xz-foot.xz;
	vec2 axis=normalize(v.xz+vec2(.0001));
	float along=dot(delta,axis);
	float tall=along*v.y/max(.14,length(v.xz))-(foot.y-w.y);
	float wide=abs(delta.x*axis.y-delta.y*axis.x+smear*.291);
	return smoothstep(-.1,.14,tall)*(1.-smoothstep(1.28,1.87,tall))*(1.-smoothstep(.097,.355,wide));
}

float rings(vec2 field){
	vec2 cell=floor(field);
	vec2 spot=fract(field)-.5;
	float r=hash(cell);
	spot+=.397*(vec2(fract(r*27.4),fract(r*13.9))-.5);
	float t=fract(clock*(.78+.28*r)+r*13.79);
	float delta=abs(length(spot)-.302*t);
	return (1.-smoothstep(.003,.033,delta))*(1.-t)*step(.21,r)*r;
}

// Modified bitumen, standing water and a fractured reflection all remain in
// world space. High detail samples the pier camera, other tiers use the skyline.
vec3 tarmac(vec3 albedo,vec3 v,vec3 R,float edge,float d,vec3 grain,float stain,float margin,vec2 screen){
	float leak=texture(grit,w.xz*vec2(.049,.091)+.31).g;
	float streak=texture(grit,w.xz*vec2(.123,.437)).b;
	float wet=smoothstep(.382,.662,1.023-.599*leak-.293*stain-.115*grain.r);
	vec2 floor_uv=(w.xz+vec2(18.,310.))/vec2(36.,320.);
	float hard=texture(baked,floor_uv).r;
	float soft=textureLod(baked,floor_uv,ultra?3.11:2.37).r;
	float ambient=1.-.518*hard-.27*soft;
	vec2 tile=fract(w.xz*vec2(.487,.234));
	float slabs=band(tile.x,.011)*band(tile.y,.009);
	float roll=band(tile.x,.046)*band(tile.y,.029);
	float brine=.619+.353*grain.r+.147*grain.g+.258*stain;
	vec3 base=albedo*vec3(.83,.844,.834)*brine*(.62+.29*slabs+.086*roll)*(.52+.48*margin);
	base+=steel*(.316*grain.r+.13*grain.g)*max(.0,slabs-roll)*.341;
	base*=1.-.352*wet;
	vec2 shift=vec2(grain.b-.5,streak-.5)*.74+vec2(grain.r-.5,grain.g-.5)*.47;
	vec2 uv=R.xz+shift*.063;
	float cloud=texture(grit,uv*.18).g;
	float reflection=smoothstep(.062,.763,R.y+.27*cloud);
	vec3 spill=steel*(.124+.339*reflection+.149*streak);
	if(mirrored){
		vec2 at=vec2(screen.x,1.-screen.y);
		at+=shift*(ultra?vec2(.018,.061):vec2(.038,.117));
		vec3 image=texture(skyglass,at).rgb*.58;
		image+=texture(skyglass,at+vec2(.002,.012)).rgb*.24;
		image+=texture(skyglass,at-vec2(.003,.024)).rgb*.18;
		spill=mix(spill,image,.9);
	}else{
		vec2 projected=vec2(.27+.038*R.y,uv.x*.494+uv.y*.373);
		float banding=texture(grit,projected).b;
		float strip=smoothstep(.576,.83,banding);
		spill*=.641+.484*cloud+.143*banding;
		spill+=mix(mercury,sodium,smoothstep(.421,.769,cloud))*strip*.187;
	}
	if(d<25. && !(mirrored && ultra)){
		float figure=silhouette(obs,v,shift.x)+silhouette(quarry,v,shift.x);
		spill*=1.-.418*sat(figure)*(.55+.61*streak);
	}
	vec3 result=mix(base,spill,(.036+wet*.454+edge*.364)*(.69+.31*margin));
	result+=steel*.098*edge*(.391+.77*streak);
	if(d<36.){
		result+=lamp_reflect(lamp,v,shift,wet);
		result+=lamp_reflect(fill,v,shift,wet);
	}
	if(detailed && d<18.){
		float ripple=rings(w.xz*1.837);
		result+=steel*(.216*ripple+.45*(shoe(step_l)+shoe(step_r)+shoe(guard_step)))*wet;
	}
	return result*ambient;
}

vec3 fan(vec3 paint,vec2 q,float seed,float wear){
	vec2 st=2.*q-1.;
	float r=length(st);
	float a=atan(st.y,st.x+.00001);
	float blade=.5+.5*cos(7.*a+clock*(14.3+seed*.77)-4.66*r);
	float tally=1.-smoothstep(.12,.21,abs(fract((a/6.283185)*7.+clock*(2.276+seed*.123)-.72*r)-.5));
	float hub=1.-smoothstep(.194,.231,r);
	float rib=1.-smoothstep(.021,.081,abs(sin(a*4.))*r);
	float grate=stripe(r*12.,.067,.065);
	vec3 swept=vec3(.067,.068,.072)+vec3(.196,.209,.223)*tally*(.59+.48*blade);
	swept=mix(swept,paint*(.58+.33*r),hub);
	swept+=steel*(.317*grate+.156*rib)*(.69+.361*wear);
	return mix(swept,paint,smoothstep(.909,.968,r));
}

vec3 meter(vec2 q){
	vec2 at=q-.5;
	float r=length(at);
	float angle=atan(at.x+.00001,at.y);
	float num=stripe(angle*3.83,.043,.051)*smoothstep(.278,.307,r)*step(abs(angle),2.291);
	float hand=1.-smoothstep(.017,.03,abs(dot(at,vec2(.845,-.535))));
	hand*=smoothstep(-.086,-.057,at.y)*(1.-smoothstep(.295,.326,r));
	vec3 ivory=vec3(.876,.838,.721)*(.89+.19*q.y);
	ivory*=1.-.925*num;
	ivory=mix(ivory,vec3(.73,.131,.066),smoothstep(1.32,1.38,angle)*step(angle,2.271)*step(.338,r));
	ivory=mix(ivory,vec3(.64,.104,.057),hand);
	return mix(ivory,vec3(.108,.148,.171),max(1.-step(.039,r),smoothstep(.399,.429,r)));
}

void fragment(){
	float material=round(UV.x);
	float id=round(UV.y);
	vec3 color=COLOR.rgb;
	vec3 toward=CAMERA_POSITION_WORLD-w;
	float d=length(toward);
	vec3 v=toward/max(.0001,d);
	vec3 N=normalize(n);
	vec3 R=reflect(-v,N);
	float sun=dot(N,normalize(light_axis));
	float edge=sat(1.-dot(v,N));
	vec2 coords=abs(N.y)>.66?w.xz:vec2(abs(N.x)>.68?w.z:w.x,w.y);
	vec3 grain=texture(grit,coords*.172).rgb;
	float noise=grain.r;
	float patch=texture(grit,coords*.058).g;
	float occ=mix(.61,1.,sat((w.y+19.)*.055));
	float spec=.0;
	bool emitter=(material==5. || material==6.);
	bool floor_mat=(material==1. || material==19.);
	color*=mix(vec3(.419,.539,.562),vec3(1.083,1.045,.928),.431+.512*sun);
	color*=.685+.436*noise+.201*patch;
	if(material==4.){
		color=facade(color,UV2,id,v,N,d,patch);
	}else if(material==28.){
		color=storehouse(color,UV2,id,d,patch);
	}else if(emitter){
		float blink=smoothstep(.54,.86,sin(clock*3.17+.62*w.x));
		color=COLOR.rgb*(material==5.?1.064:.36+.718*blink);
	}else if(material==7. || material==23.){
		vec2 grate=coords*(material==23.?vec2(13.,4.5):vec2(11.7,6.8));
		float line=stripe(grate.x,.131,.046);
		float slat=stripe(grate.y,.053,.024);
		float stepout=smoothstep(8.,22.,d);
		float light=.496*line+.387*slat+.334*stripe(grate.x+.148,.023,.057);
		light=mix(light,.247,stepout);
		color*=.436+light;
		color+=steel*(.09*edge+.031*line);
		if(material==23.){
			float seam=stripe(coords.y*.546,.013,.004);
			color+=steel*seam*.086;
			color*=.79+.481*grain.b;
			color+=mercury*.061;
			spec=.37;
		}
	}else if(material==8.){
		float streak=texture(grit,vec2(coords.x*.24,coords.y*.017)).r;
		float road=abs(w.x);
		vec2 d1=vec2(road-18.86,mod(w.z+4.43,19.5)-9.75);
		float pool=exp(-dot(d1*d1,vec2(.057,.036)));
		float tracks=stripe((road-10.)*.219,.21,.177);
		color+=vec3(.138,.146,.138)*(.34+.733*streak)*(.79+.36*tracks);
		color+=sodium*pool*(.157+.439*streak);
		color+=steel*.11*stripe(road*.231,.015,.013)*step(14.,road)*step(road,21.1);
		float yard=step(14.,road)*step(road,21.98);
		float stop=1.-smoothstep(2.12,2.28,abs(mod(w.z+23.93,58.5)-29.25));
		color+=steel*.21*yard*stop*stripe(road*1.06,.231,.051);
		color+=sodium*.187*stripe(road*.74+w.z*.537,.262,.064)*step(21.8,road)*step(road,22.68);
		color*=1.-.143*yard*(1.-band(fract(w.z*.164),.023));
	}else if(material==9. || material==24.){
		float blinds=stripe(UV2.y*12.,.1,.03)*smoothstep(.41,.44,UV2.y);
		float panel_bar=stripe(UV2.x*5.,.031,.021);
		color=COLOR.rgb*(.75+.31*patch)*(.63+.419*UV2.y)+vec3(.031,.034,.033);
		color*=1.-.43*max(blinds,panel_bar);
		if(material==24.){
			float equipment=panel(UV2,vec2(.131,.015),vec2(.41,.36),.02);
			equipment+=panel(UV2,vec2(.59,.02),vec2(.798,.21),.019);
			color*=1.-.56*equipment;
			color+=steel*grain.b*.11;
		}
	}else if(material==10. || material==20. || material==26.){
		vec3 dir=normalize(vec3(.62,.64,-.87));
		float shine=pow(sat(dot(R,dir)),23.);
		// Rain breaks the polished top edge. Rolled steel shows long scratches
		// only within the near camera's texture footprint.
		float grainline=(grain.b-.5);
		if(detailed)grainline=mix(grainline,texture(grit,coords*vec2(.054,1.713)).r-.5,1.-smoothstep(8.,24.,d));
		color*=.978+.224*grainline;
		color+=steel*(.193*edge*edge+.36*shine)*(.93+.46*grainline);
		spec=.67;
		if(material==20.){
			float streak=texture(grit,vec2(coords.x*.047,coords.y*.191)).b;
			float lobe=pow(sat(dot(normalize(R.xz+vec2(.0001)),vec2(-.44,.898))),22.);
			color*=.857+.217*streak;
			color+=steel*(.091+.304*lobe+.106*grain.b)*(.486+.692*patch);
			spec=1.06;
		}else if(material==26.){
			vec2 screw=abs(UV2-.5)-vec2(.455,.392);
			float radius=length(screw*vec2(2.,1.));
			color*=.56+.44*band(UV2.x,.024)*band(UV2.y,.043);
			color+=steel*.057*stripe(UV2.y+.367,.009,.011);
			color=mix(color,steel*(.12+.687*step(radius,.039)),1.-smoothstep(.047,.062,radius));
		}
	}else if(material==11.){
		color=COLOR.rgb*(.758+.31*noise)+steel*(.088*edge*edge);
		spec=.216;
	}else if(material==12.){
		float fade=1.-smoothstep(8.,42.,d);
		float ribs=stripe(coords.x*4.8,.136,.066);
		color*=.914+fade*(.071-ribs*.223);
		color+=steel*(.044*edge+.097*fade*stripe(coords.x*4.8+.141,.016,.024));
	}else if(material==13.){
		color*=.66+.34*band(UV2.x,.052)*band(UV2.y,.042);
		color+=steel*.093*edge;
	}else if(material==14.){
		float twinkle=texture(grit,vec2(coords.x*.029,coords.y*.28+clock*.032)).r;
		color=mix(vec3(.081,.082,.104),vec3(.507,.501,.531),twinkle*edge);
	}else if(material==15.){
		float shift=fract(UV2.x*id+.48*UV2.y);
		color=mix(vec3(.101,.099,.097),COLOR.rgb,smoothstep(.462,.528,shift));
		color*=.772+.318*noise+.123*grain.b;
		color*=.638+.362*band(UV2.y,.089);
		color=mix(color,steel*.45,.44*smoothstep(.677,.889,patch+noise*.279));
	}else if(material==16.){
		color=fan(color,UV2,id,patch);
	}else if(material==17.){
		color=COLOR.rgb;
		color*=.78+.22*band(UV2.x,.041)*band(UV2.y,.074);
	}else if(material==18.){
		float glyph=texture(printmap,UV2).r;
		color=mix(vec3(.093,.096,.088),COLOR.rgb*.754,glyph);
	}else if(material==3.){
		color=COLOR.rgb*(.796+.294*noise+.086*patch);
		color*=.795+.205*smoothstep(.19,.39,noise+.12*patch);
		spec=.16;
	}else if(material==2.){
		color+=steel*(.098+.147*edge)*patch;
		spec=.32;
	}else if(material==0.){
		float seam=band(fract(coords.x*.37),.019)*band(fract(coords.y*.38),.021);
		color*=.69+.31*seam;
	}else if(floor_mat){
		float margin=band(UV2.y,.057)*band(UV2.x,.056);
		if(material==19.){
			color=vec3(.272,.269,.278);
			margin=1.;
		}
		if(id==1.){
			float grooved=stripe(w.x*.839,.009,.013)*(1.-smoothstep(7.,27.,d));
			color*=vec3(.942,.916,.914)*(1.-.339*grooved);
		}
		color=tarmac(color,v,R,edge,d,grain,patch,margin,SCREEN_UV);
		if(material==19.){
			float glyph=texture(printmap,UV2).r;
			float wear=.387+.61*smoothstep(.17,.471,noise+.164*patch);
			color=mix(color,COLOR.rgb,glyph*wear*.65);
		}
	}else if(material==21.){
		float fins=fract(UV2.y*id);
		float depth=mix(.634,.93,fins)+.45*smoothstep(.661,.941,fins);
		float brace=stripe(UV2.x*8.,.035,.015);
		color*=mix(depth,.82,smoothstep(8.,22.,d))*(.44+.515*band(UV2.y,.144)*band(UV2.x,.111));
		color+=steel*(.092*brace+.066*stripe(fins-.42,.026,.038));
	}else if(material==22.){
		float fold=grain.b-.5;
		color*=.826+.41*patch+.36*fold;
		color+=steel*(.17*edge+.067*pow(sat(dot(R,normalize(vec3(-.637,.76,.44)))),7.));
		spec=.46;
	}else if(material==25.){
		color=meter(UV2);
	}else if(material==27.){
		float tie=stripe(w.x*1.369,.107,.026);
		color*=.827+.18*noise-.304*tie;
	}

	if(N.y>.8&&d<39.&&!emitter){
		vec2 shadow=normalize(w.xz-lamp.xz+vec2(.001));
		color*=1.-min(.867,contact(obs,shadow)+contact(quarry,shadow));
	}
	if(!emitter && material!=8.){
		color*=occ;
		if(!floor_mat && material!=3. && material!=15. && material!=18.){
			float shelf=.78+.22*exp(-abs(.136*w.y));
			if(material!=4. && material!=24. && material!=28.)color*=vec3(.938,.949,.921)*shelf;
			if(d<37. && lamp.w!=.0){
				color+=hardware_light(lamp,N,R,spec);
				color+=hardware_light(fill,N,R,spec);
			}
		}
	}
	if(detailed && !emitter && d<98. && material!=9. && material!=24. && material!=18.){
		float cover=pier_shadow(N)*(1.-smoothstep(77.,98.,d));
		float shade=(floor_mat?.343:(material==4. || material==28.? .159:.289));
		color*=1.-cover*shade*vec3(1.057,.938,.783);
	}
	float haze=1.-exp(-max(0.,d-9.)*.00681);
	vec3 air=mix(vec3(.14,.205,.214),vec3(.456,.537,.526),smoothstep(-28.,19.,w.y));
	// Towards the camera far plane, align both banks and the waterline
	// with the horizon. Gaps between distant towers then stay continuous.
	float horizon=smoothstep(105.,344.,d);
	vec3 background=mix(vec3(.467,.551,.545),vec3(.102,.174,.201),smoothstep(.0,.536,-v.y));
	air=mix(air,background,horizon);
	air+=vec3(.217,.128,.071)*pow(sat(dot(-v,normalize(vec3(.51,.21,-1.)))),11.);
	if(emitter)haze*=.869;
	haze=mix(haze,1.,smoothstep(326.,402.,d));
	color=mix(color,air,haze);
	color=max(vec3(.019,.018,.024),1.043*color-.022);
	if(!OUTPUT_IS_SRGB)color=pow(max(vec3(0.),color),vec3(2.2));
	ALBEDO=color;
}
