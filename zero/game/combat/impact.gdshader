shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, skip_vertex_transform, shadows_disabled, fog_disabled;

// Each immutable mesh holds a burst of timed quads. UV2 stores the interval,
// CUSTOM0 the budget, mode, signed corner and spin, CUSTOM1 the trajectory.
uniform sampler2D mask_atlas : repeat_disable, filter_linear_mipmap;
uniform float clock = 0.;
uniform int quality = 1;
uniform bool reduced = false;
uniform bool world_geometry = false;
uniform vec3 shift = vec3(0.,0.,-1.);
uniform vec3 accent = vec3(1.);
uniform float variation = 0.;
uniform bool quiet = false;
uniform bool incoming = false;
uniform bool traced = true;
uniform float flight_time = .115;
uniform bool intercepted = false;
uniform bool sidearm = false;
uniform vec4 gas = vec4(1.,1.,10.9,1.);
uniform vec4 pellet_hits[8];
uniform vec3 socket = vec3(0.);
uniform vec3 bore = vec3(0.,0.,-1.);
uniform vec3 deflect = vec3(0.);
uniform bool on_actor = false;
varying vec4 color;

mat2 rotate_by(float a){
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex(){
	color=COLOR;
	float age=clock-UV2.x;
	float kind=mod(CUSTOM0.x,16.);
	if(world_geometry){
		VERTEX=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	}else if(age<.0 || age>=UV2.y || CUSTOM0.x>=float(16*(1+quality))){
		// Collapse sleeping and disabled corners before rasterisation.
		VERTEX=vec3(.0,.0,-1.);
		color.a=.0;
	}else{
		float t=age/max(.0001,UV2.y);
		float ease=t*(2.-t);
		float fade=1.-smoothstep(.18,1.,t);
		vec3 p=VERTEX;
		vec3 v=CUSTOM1.xyz;
		vec2 cell=CUSTOM0.yz;
		float phi=CUSTOM0.w;
		float weight=CUSTOM1.w;
		vec3 motion=vec3(.0);
		vec3 up=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y);
		if(kind<.5){
			// Expanding eddies detach from the bore at discharge, while
			// upward drift and gravity remain vertical on a pitched gun.
			float roll=sin(variation+phi);
			if(sidearm){
				p*=.71;
				v*=.71;
				cell*=.69;
			}
			v.z*=gas.x;
			cell*=gas.y;
			fade*=min(1.,gas.y);
			p+=v*ease+up*(.066*t*t);
			p.xy+=vec2(.05,.037)*roll*ease;
			phi+=variation+.83*roll*ease;
			cell*=1.+weight*ease;
			fade*=smoothstep(.0,.105,t);
			color.rgb*=.87+.13*cos(phi*2.);
		}else if(kind<1.5){
			// Hard contact at the surface. Only a bone-centred flash needs
			// the near-side bias below. Surface flashes stay at their hit.
			p+=v*ease;
			cell*=1.+weight*ease;
			fade=(1.-t)*(1.-.48*t);
		}else if(kind>14.5){
			// Nine pellets share the muzzle. Each additional ray ends at
			// its own first contact. A miss has a trace but no debris.
			vec4 pellet=pellet_hits[int(p.x)];
			p=pellet.xyz;
			float range_m=length(p);
			bool soft=pellet.w>3.5;
			bool cold=pellet.w>2.5;
			if(weight<.5){
				motion=p;
				float span=min(.92,gas.z/max(.001,range_m))*(1.-.69*t);
				p*=1.-span*(.5-cell.y);
				cell.y=.0;
				cell.x*=1.-.51*t;
				fade*=traced?smoothstep(.48,2.1,range_m):.0;
			}else{
				if(pellet.w<.5)fade=.0;
				vec3 toward=-p/max(.001,range_m);
				if(weight<1.5){
					p+=toward*(soft?.13:.025);
					cell*=1.+.39*t;
					fade*=(1.-t)*(soft?.52:1.);
				}else if(weight<2.5){
					p+=toward*(.039+ease*.112)+up*(ease*.086);
					cell*=1.+1.4*ease;
					color.rgb=cold?vec3(.72,.81,.86):vec3(.84,.78,.67);
					fade*=abs(pellet.w-2.)<.5?1.:.48;
				}else{
					vec3 kick=mix(v,up*2.6,.32);
					p+=kick*age-up*4.905*age*age;
					motion=kick-up*9.81*age;
					cell.y*=1.-.78*t;
					if(cold)color.rgb=vec3(.83,.94,1.);
					if(soft)fade=.0;
				}
			}
		}else if(kind>13.5){
			// The bevel shears off bright filings in two tight fans.
			// Quadratic drag dominates at first, gravity bends the tails
			// once the fragments lose speed. Width has a one-pixel floor.
			float spin=.257*sin(variation+phi);
			v.xy=rotate_by(spin)*v.xy;
			float elapsed=age+.021;
			float loss=1./(1.+6.3*elapsed);
			p=v*elapsed*loss-up*4.905*age*age;
			motion=v*loss*loss-up*9.81*age;
			float min_width=abs((MODELVIEW_MATRIX*vec4(p,1.)).z)/
					max(1.,abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
			if(abs(cell.y)>2.2*abs(cell.x)){
				cell.x=sign(cell.x)*min(.042,max(abs(cell.x),min_width*3.88));
				cell.y-=.76*abs(cell.y);
				cell.y*=1.-.9*t;
				cell.x*=1.-.398*t;
			}
			if(color.r>color.b){
				color.g*=1.-.39*t;
				color.b*=1.-.68*t;
			}
			fade=1.-smoothstep(.37,1.,t);
		}else if(kind>10.5 && kind<11.5){
			// Ten adjacent segments form one tapered piece of swept steel.
			// The thin outer bevel travels with its transparent interior.
			float edge=clamp(p.x+cell.y,-1.,1.);
			float taper=max(.0,1.-edge*edge);
			float w=weight>.5?.074+cell.x:cell.x;
			float bow=(.128-.41*edge*edge)+.297*ease;
			float span=.875+.49*ease;
			p=vec3(edge*span,bow+w*taper,.176*edge-.258*taper);
			cell=vec2(.0);
			fade*=taper*(1.-.18*t);
		}else if(kind>11.5 && kind<12.5){
			// The hot line converges on the edge and a different, cool
			// streak departs along the actual reflection. Keep the kink
			// anchored at impact even after the player has moved on.
			float u=clamp(age/flight_time,.0,1.);
			bool approaching=weight<-.5;
			motion=approaching?-socket:shift;
			float front=approaching?1.:u;
			float tail=approaching?ease*.89:max(.0,(age-.081)/flight_time);
			tail=min(front,tail);
			p=(approaching?socket:vec3(.0))+motion*mix(tail,front,cell.y+.5);
			cell.y=.0;
			cell.x*=clamp(-(MODELVIEW_MATRIX*vec4(p,1.)).z*.229,1.,2.38);
			fade*=approaching?1.-.46*t:1.-smoothstep(.74,1.32,u+(age-u*flight_time)*6.);
		}else if(kind>12.5){
			float u=age/flight_time;
			p=shift*min(u,1.);
			if(weight>.5){
				motion=shift;
				float back=min(.296,max(.0,length(shift)*min(1.,u)));
				p+=shift*((cell.y-.17)*back/max(.001,length(shift)*.34));
				cell.y=.0;
			}
			fade*=1.-smoothstep(.89,1.09,u);
		}else if(kind<3.5 || kind>9.5){
			// Fragments inherit tangential velocity from glancing rounds.
			// Integrate in local coordinates with a world-vertical fall.
			bool hot=kind<2.5;
			float swing=sin(variation+phi);
			v.xy=rotate_by(.65*swing)*v.xy;
			v*=1.+.18*cos(variation+phi);
			v+=deflect*(hot?3.75:1.8);
			if(MODEL_MATRIX[3].y<-.6 && up.z>.99){
				v.z*=1.47;
				cell*=1.41;
			}
			float vy=dot(v,up);
			float height=max(.0,max(.0,MODEL_MATRIX[3].y)+dot(p,up)-.008);
			float impact=(vy+sqrt(vy*vy+19.62*height))*.1019368;
			float flight=min(impact,age);
			float dt=age-flight;
			p+=v*flight-up*(4.905*flight*flight);
			if(dt>.0){
				float hop=(9.81*impact-vy)*.29;
				p+=(v-up*vy)*min(.108,dt)*.31;
				p+=up*max(.0,hop*dt-4.905*dt*dt);
			}
			if(hot){
				motion=v-up*9.81*flight;
				// Streaks trail a moving point. Projected length shortens
				// naturally when they travel toward the camera.
				if(abs(cell.y)>2.2*abs(cell.x))cell.y-=.73*abs(cell.y);
				cell*=vec2(1.-.22*t,1.-.93*t);
				if(color.r>color.b){
					color.g*=1.-.44*t;
					color.b*=1.-.71*t;
				}
			}else{
				phi+=variation+(flight+.37*dt)*weight;
				cell.x*=.64+.36*cos(phi*2.7);
				color.rgb*=.82+.18*cos(phi*1.8);
				if(kind>9.5){
					float gleam=pow(abs(sin(phi*1.43)),6.);
					color.rgb=mix(color.rgb,vec3(.94,.99,1.),gleam);
					fade*=.42+.58*gleam;
				}
			}
		}else if(kind<4.5){
			if(intercepted || !traced)fade=.0;
			// Shutter trace. Keep both ends in world space, suppress head-on
			// paths and truncate the tail on long shots or point-blank hits.
			float distance_hit=max(.0001,length(shift));
			float span=min(.958,gas.z/distance_hit)*(1.-.77*t);
			// Incoming streaks start close to the visible bore and shed
			// their tail towards impact. Both ends stay on the fired ray.
			if(incoming)span=(.98-.83*ease)*smoothstep(.26,1.,distance_hit);
			p+=shift*(1.-span*(.5-cell.y));
			motion=shift;
			cell.y=.0;
			// Preserve the fine core at long range without thickening it
			// when the sight narrows the camera field of view.
			float depth=max(.0,-(MODELVIEW_MATRIX*vec4(p,1.)).z);
			float pixel=2.*depth/max(1.,abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
			cell.x*=clamp(pixel*28.,1.,6.)*(1.-.44*t)*min(1.,gas.y);
			if(incoming){
				// Screen coverage for distant rifle fire in either viewport,
				// preserving a fine, brighter core and a dim amber fringe.
				float width=weight>.2?3.25:1.18;
				cell.x=sign(cell.x)*clamp(pixel*width,.007,.145)*(1.-.24*t);
				color.rgb=weight>.2?vec3(1.,.35,.08):vec3(1.,.88,.57);
				fade*=reduced?1.:1.12;
			}else color.rgb=mix(color.rgb,accent,weight);
			float along=abs((MODELVIEW_MATRIX*vec4(shift/distance_hit,.0)).z);
			float glare=incoming?.17:.47;
			fade*=smoothstep(.47,1.84,distance_hit)*(1.-glare*smoothstep(.978,1.,along));
		}else if(kind<5.5){
			// Ignition sheets run from the exact socket to a ragged point.
			// Only the flame follows the recoiling barrel. The trace doesn't.
			bool lateral=v.z>.3;
			float length_factor=1.+.16*sin(variation+weight*18.);
			if(!lateral)v.xy=rotate_by(.48*sin(variation)+.24*t)*v.xy;
			float curl=.037*sin(variation+weight*27.+t*3.);
			if(cos(variation*1.7+weight*91.)>.0)cell.x=-cell.x;
			float jet=weight*length_factor*(quiet?.094:(sidearm?.63:1.))*(lateral?gas.w:gas.x);
			if(!lateral)v.xy*=gas.y/gas.x;
			motion=normalize(bore+v+vec3(curl,curl*.73,.0));
			p=socket+motion*(cell.y>.0?jet*(1.-.43*t):.0);
			cell=vec2(cell.x*gas.y*(1.-.53*t)*(sidearm?.71:1.),.0);
			fade=(1.-smoothstep(.07,.96,t))*(sidearm && lateral?.0:1.);
			if(incoming){
				cell.x*=1.2;
				p=socket+motion*min(.94*length(shift),length(p-socket)*1.22);
			}
			color.rgb=mix(color.rgb,vec3(1.,.49,.17),.38*t);
		}else if(kind<6.5){
			p+=min(1.,1.5/max(.001,length(shift)))*shift*weight;
			p+=v*ease;
			cell*=1.+1.2*ease;
			phi+=.7*t;
		}else if(kind<7.5){
			// Ground reflection or fleeting footprint.
			vec2 local=rotate_by(phi)*cell*(1.+weight*ease);
			if(MODEL_MATRIX[3].y<-.6){
				local*=1.71;
				fade*=1.57*smoothstep(.0,.084,t);
			}else if(weight>3.)fade=.0;
			p+=transpose(mat3(MODEL_MATRIX))*vec3(local.x,.025-max(.0,MODEL_MATRIX[3].y),local.y);
			cell=vec2(.0);
		}else if(kind<8.5){
			float span=(t-.5)*2.4;
			p=vec3(sin(span)*weight,span*v.y,-cos(span)*weight);
			motion=vec3(cos(span)*weight,v.y,sin(span)*weight);
			fade*=smoothstep(.0,.08,t);
		}else{
			// Small forward-facing core remains readable when the camera
			// looks straight down the barrel and the flames foreshorten.
			p=socket-bore*p.z;
			cell*=(1.-.46*t)*(sidearm?.74:1.)*gas.y;
			if(incoming){
				float depth=max(.0,-(MODELVIEW_MATRIX*vec4(p,1.)).z);
				float px=2.*depth/max(1.,abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
				cell*=clamp(px*62.,1.14,4.1);
				color.rgb*=reduced?1.:1.22;
			}
			fade=1.-smoothstep(.04,1.,t);
		}
		if(quiet){
			if(kind>3.5 && kind<4.5)fade*=.12;
			else if((kind>4.5 && kind<5.5) || kind>8.5){
				cell*=.28;
				fade*=.14;
				color.rgb=vec3(.73,.75,.77);
			}else fade*=.47;
		}
		vec3 center=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
		if(kind>.5 && kind<1.5 && !intercepted){
			float pixel=-2.*center.z/max(1.,abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
			cell*=clamp(pixel*16.,1.,4.);
		}
		if(dot(motion,motion)>.000001){
			vec3 m=mat3(MODELVIEW_MATRIX)*motion;
			vec2 projected=m.xy-center.xy*(m.z/min(-.001,center.z));
			phi=atan(-projected.x+.000001,projected.y+.000001);
			if(kind<2.5){
				cell.y*=clamp(length(projected)/max(.001,length(m)),.21,1.);
				// One screen pixel of coverage for distant hot flecks.
				cell.x*=clamp(-center.z*.129,1.,1.8);
			}
		}
		if(intercepted && on_actor && kind>.5 && kind<1.5 && !reduced){
			// The glint has optical spread. Pull only that veil of light
			// forward, keeping every fleck and the edge depth-tested.
			float boost=1.-smoothstep(.024,.121,age);
			float scale=smoothstep(2.4,5.9,-center.z);
			cell*=1.+scale*(.34+.64*boost);
			if(abs(cell.x)>abs(cell.y)*2.5){
				cell.x*=1.+.18*scale;
				cell.y*=1.+.31*scale;
			}
			center-=center*min(.14,(.53*boost)/max(.01,length(center)));
			fade*=1.+.44*scale;
		}
		if(on_actor && kind<3.5){
			// A moving sleeve can overlap the simulated chest by a few
			// centimetres. Bias the emerging fibres until they clear it.
			float bias=kind>.5 && kind<1.5?.17:.145*(1.-smoothstep(.014,.139,age));
			center-=center*min(.14,bias/max(length(center),.01));
		}
		VERTEX=center+vec3(rotate_by(phi)*cell,.0);
		color.a*=fade*(reduced?.51:1.);
	}
	color.a*=smoothstep(.46,1.37,-VERTEX.z);
}

void fragment(){
	ALBEDO=color.rgb;
	ALPHA=color.a*texture(mask_atlas,UV).r;
}
