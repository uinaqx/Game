shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// World-anchored finishes for the static sets. No secondary UV set or texture
// lookup. Tint alpha codes optional inserts within each Blender material slot.
uniform int finish=0;
uniform int interior=0;
uniform bool polished=true;
varying vec3 piece;
varying vec3 facing;
float fleck(vec2 p) {
	vec3 n=fract(p.xyx*vec3(.1031,.11369,.13787));
	n+=dot(n,n.yzx+31.45);
	return fract((n.x+n.y)*n.z);
}
void vertex() {
	piece=VERTEX;
	facing=NORMAL;
	if(!OUTPUT_IS_SRGB)COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
// Project a reflected sight line onto the set's light boxes. The width of
// the reflected strip grows with surface roughness. No scene texture copy.
float soft(float d) {
	return 1./(1.+d*d);
}
vec3 bay_light(vec3 p, vec3 ray, float rough, float rim, inout vec3 base) {
	vec3 cool=vec3(.50,.84,1.);
	float x=abs(p.x);
	vec3 light=vec3(0.);
	if(polished && rough<.80) {
		float reach=clamp((2.39-p.y)/max(.035,ray.y),0.,7.);
		vec2 hit=p.xz+ray.xz*reach;
		float feather=.039+rough*rough*.36;
		float strip=soft((abs(hit.x)-.881)/feather)*(1.-smoothstep(1.69,2.65,abs(hit.y+.30)));
		float ring=soft((length(hit+vec2(0.,.307))-.28)/feather);
		float exposure=smoothstep(.02,.32,ray.y)*(.44+.56*rim)*(1.-rough);
		light+=cool*(strip*.48+ring*.59)*exposure;
	}
	// Graze the undersides of the coves and let the map cast a warm
	// stripe across the anodized frame. Keep the rear corners in shade.
	float side=smoothstep(1.3,1.8,x);
	float rear=smoothstep(.92,1.68,p.z);
	float cove=soft((p.y-2.16)*7.)*side;
	float rail=soft((p.y-1.79)*11.)*rear;
	float amber=soft((p.y-2.02)*19.)*smoothstep(1.55,1.86,p.x);
	float edge=1.-smoothstep(0.,.27,min(1.957-x,1.89-p.z));
	base*=1.-.21*edge-.15*rear-.12*side;
	light+=cool*(.18*cove+.144*rail)+vec3(.25,.105,.026)*amber;
	// Spill from the chair's two optical probes and the recessed reflector.
	if(p.y>2.28) {
		float radius=length(p.xz+vec2(0.,.307));
		light+=cool*(.34*soft((radius-.32)*17.)+.135*soft((x-.88)*14.));
		base*=.70+.25*soft((radius-.47)*5.);
		light+=cool*soft((radius-.41)*60.)*(.15-.22*p.x);
	} else if(x<.36) {
		vec2 port=vec2(x-.19,p.z+.014);
		light+=vec3(.07,.23,.21)*soft(length(port)*26.)*soft((p.y-1.31)*10.);
	}
	if(abs(p.y-.87)<.008 && rough>.8) {
		// The brass retaining lip bounces a thin warm line onto the mat.
		float pad=length(p.xz-vec2(.578,-.963));
		light+=vec3(.155,.083,.027)*soft((pad-.099)*181.);
		base*=.78+.22*smoothstep(.012,.082,pad);
	}
	if(p.y<.16) {
		// Feet of the two holders and the main pedestal meet the floor.
		float foot=min(length(p.xz-vec2(.53,.225)),length(p.xz-vec2(.578,-.912)));
		float shade=min(foot-.17,length(p.xz)-.34);
		base*=.47+.53*smoothstep(-.01,.16,shade);
		light+=vec3(.12,.058,.017)*soft((x-.811)*27.);
	}
	return light;
}

vec3 home_light(vec3 p, vec3 ray, float rough, float rim, inout vec3 base) {
	vec3 warm=vec3(1.,.57,.24);
	vec3 blue=vec3(.36,.70,1.);
	vec3 light=vec3(0.);
	// Slats cast broad warm bands on the wood around the cold panes.
	float window=smoothstep(.35,1.32,p.z);
	if(abs(p.y-.739)<.007 && abs(p.z+.805)<.139 && rough>.8) {
		// Jacquard border in the cloth, deeper contact under the fruit.
		float stripe=abs(abs(p.z+.805)-.063);
		float weave=abs(fract((p.x+.016)*36.)-.5)+stripe*35.;
		base*=1.+.19*(1.-smoothstep(.045,.113,abs(weave-.39)));
		base*=.58+.42*smoothstep(.071,.139,length(p.xz-vec2(.688,-.814)));
	}
	float shade=smoothstep(.96,1.92,p.y)*window;
	base*=1.-shade*(.32+.11*cos(52.*p.y+3.*p.z));
	light+=window*(blue*.075+warm*.16*soft((p.x+.67)*3.4));
	// The unlit bulb hangs in front of this cooker light, well clear of it.
	if(p.x>1.83) {
		float shelf=soft((p.y-1.48)*5.)*soft((p.z+.82)*1.44);
		light+=warm*.18*shelf;
		base*=.73+.25*shelf;
	}
	if(p.z< -2.5) {
		float clock=soft((p.x-1.46)*4.)*soft((p.y-1.48)*3.);
		light+=warm*.16*clock;
		base*=.78+.22*clock;
	}
	if(polished && rough<.76) {
		vec3 bulb=vec3(-.669,1.575,.633)-p;
		vec3 bright=ray*length(bulb)-bulb;
		float highlight=soft(length(bright)/(.08+rough*.64));
		// Reflected window mullions on the brown glaze and the tea.
		vec2 pane=p.xy+ray.xy*clamp((1.50-p.z)/max(.035,ray.z),0.,6.);
		float bar=abs(fract((pane.x-.35)/.93+.5)-.5);
		float sash=smoothstep(.0,.08,bar)*smoothstep(.0,.08,abs(pane.y-1.81));
		float sky=smoothstep(.0,.32,ray.z)*(1.-smoothstep(.0,.25,max(abs(pane.x)-1.71,abs(pane.y-1.5)-.76)));
		light+=(warm*.62*highlight+blue*.27*sky*sash)*(1.-rough)*(.47+.53*rim);
	}
	return light;
}

void fragment() {
	vec3 base=COLOR.rgb;
	vec3 n=abs(facing);
	vec2 uv=piece.xy;
	if(n.y>max(n.z,n.x))uv=piece.xz;
	else if(n.x>n.z)uv=piece.zy;
	float mm=1000.0*max(length(dFdx(piece)),length(dFdy(piece)));
	float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	float fine=1.-smoothstep(.48,2.5,mm);
	float grain=fleck(floor(uv*927.))-.5;
	float rough=.58;
	float metal=.045;
	float gloss=.34;
	float bounce=.035;
	if(finish==1){
		// Subtle stamped lines and burnishing on the rolled metal.
		float brush=fleck(floor(uv*vec2(34.,1380.)))-.5;
		base*=1.+fine*(.072*grain+.115*brush);
		metal=.59;
		rough=.37+.09*brush*fine;
		gloss=.54;
		bounce=.054;
	}else if(finish==2){
		float weave=sin(uv.x*2876.)*sin(uv.y*2852.);
		float thread=sin(uv.y*1587.+.12*sin(uv.x*84.));
		float crosshatch=fine*weave+thread*(1.-smoothstep(.73,2.85,mm))*.31;
		base*=1.+crosshatch*.096+.18*grain*fine;
		metal=.0;
		rough=.87;
		gloss=.16;
		if(COLOR.a<.5){
			// Staggered pin perforations in the chair inserts, .44 cm pitch.
			vec2 p=uv*221.;
			p.y+=.5*mod(floor(p.x),2.);
			float d=length(fract(p)-.5);
			float close=1.-smoothstep(1.05,2.88,mm);
			base*=1.-.54*close*(1.-smoothstep(.09,.25,d));
			rough=.65;
			gloss=.28;
		}
	}else if(COLOR.a<.33){
		// Quarter-sawn timber. Elongated pores follow the board's grain.
		vec2 wood=uv;
		float bend=sin(wood.y*7.+sin(wood.x*23.))+.42*sin(wood.y*21.+wood.x*24.);
		float bands=sin(wood.x*98.+1.22*bend)+.42*sin(wood.x*264.+bend*2.3);
		float pore=fleck(floor(vec2(wood.x*614.+bend*2.68,wood.y*13.)))-.5;
		float vein=pow(.5+.5*sin(wood.x*548.+bands*1.6),4.);
		base*=1.+.058*bands-.125*vein+.12*pore+.047*fine*grain;
		rough=.571+.114*pore;
		// Local contact falloff for the two place settings. The board and
		// its contents share the same world units, even at a narrow FOV.
		if(abs(piece.y-.732)<.006 && n.y>.9){
			vec2 p=piece.xz;
			float bowl=min(length(p-vec2(.018,-.562)),length(p-vec2(.302,-1.067)));
			float cup=min(length(p-vec2(.299,-.586)),length(p-vec2(-.185,-1.019)));
			base*=.54+.46*smoothstep(.035,.104,bowl);
			base*=.53+.47*smoothstep(.034,.062,cup);
		}
	}else if(COLOR.a<.68){
		// Glazed ceramics and the wet edges on the served bowls.
		rough=.285;
		gloss=.41;
		if(interior==1 && abs(piece.y-.812)<.0006 && facing.y>.98) {
			// Thin meniscus and a broken line of light at each mug's lip.
			vec2 a=piece.xz-vec2(.299,-.586);
			vec2 b=piece.xz-vec2(-.185,-1.019);
			float r=min(length(a),length(b));
			if(r<.044) {
				base*=1.-.57*smoothstep(.032,.044,r);
				rough=.153;
				bounce+=.68*soft((r-.0395)*1130.)+.22*soft((r-.0357)*1600.);
			}
		}
		base*=1.+.046*grain*fine;
	}else{
		base*=1.+.087*grain*fine;
		rough+=.071*grain*fine;
	}
	vec3 spill=vec3(0.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	if(interior==1)spill=home_light(piece,ray,rough,rim,base);
	if(interior==2)spill=bay_light(piece,ray,rough,rim,base);
	ALBEDO=base;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=gloss;
	EMISSION=spill+base*bounce+vec3(.068,.096,.113)*rim*(.52+metal);
}
