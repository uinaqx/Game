shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

// The swell runs toward the wall. Its shorter return wave produces a
// discontinuous foam band among the concrete armour units.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform vec3 sky;
uniform vec3 mist;
uniform vec3 sun;
uniform vec3 sun_dir;
uniform float fog;
uniform vec4 port;
uniform vec4 starboard;
uniform bool economy;
varying vec3 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float breaker=.14*sin(dot(world.xz,vec2(.489,-.175))-clock*1.652);
	breaker+=.077*sin(dot(world.xz,vec2(.212,.561))-clock*1.032);
	VERTEX.y+=breaker;
	world.y+=breaker;
}

float wake(vec2 p, vec4 craft, float distortion){
	vec2 heading=craft.zw;
	vec2 delta=p-craft.xy;
	vec2 q=vec2(abs(dot(delta,heading.yx*vec2(1.,-1.))),dot(delta,heading));
	float run=max(.0,q.y-6.);
	float keel=abs(q.x-4.89-run*.27+distortion);
	float fan=1.-smoothstep(.48,2.22+.068*run,keel);
	float bow=smoothstep(-11.5,-7.81,q.y);
	return fan*bow*(1.-smoothstep(9.,34.,q.y));
}

void fragment(){
	vec2 p=world.xz;
	vec3 v=CAMERA_POSITION_WORLD-world;
	float d=max(.001,length(v));
	v/=d;
	vec2 wind=vec2(.082,-.034)*clock;
	// A grazing ray covers several metres between scanlines. Keep broad
	// chop visible even where the projected texture footprint is very long.
	float lod=clamp(log2(d*.103),.0,4.06);
	vec3 grit=textureLod(grain,p*vec2(.129,.083)-wind,lod).rgb-.5;
	vec3 swell=textureLod(grain,p*vec2(.045,.024)-wind*.692+grit.rb*.073,lod*.71).rgb-.5;
	vec2 ripples=grit.rb+swell.bg;
	if(!economy){
		ripples+=texture(grain,p*vec2(.339,.623)+wind*.963).rg-.5;
	}
	vec2 slope=vec2(.316,.379)*ripples;
	slope.x+=.095*cos(dot(p,vec2(.489,-.175))-clock*1.652);
	vec3 normal=normalize(vec3(slope.x,1.,slope.y));
	vec3 ray=reflect(-v,normal);
	float bank=1.-smoothstep(1.,5.6,abs(p.x+32.63));
	float pillar=1.-smoothstep(3.,11.,abs(p.y+60.));
	float foot=1.-smoothstep(8.,13.,length(p-vec2(-45.,-144.)));
	float shade=1.-.32*pillar-.17*foot-.24*bank;
	vec3 water=vec3(.131,.26,.267)+grit.b*.059+swell.b*.164;
	vec3 reflected=mix(mist,sky,smoothstep(.02,.63,ray.y));
	float edge=pow(1.-clamp(dot(normal,v),.0,1.),4.);
	water=mix(water,reflected*.777,.134+.581*edge);
	water*=shade;
	float spark=pow(max(.0,dot(ray,sun_dir)),76.);
	water+=sun*spark*.661;
	float surf=max(bank,foot)*(.395+.147*sin(.856*p.x+.347*p.y+grit.r*3.45-clock*2.312));
	float trail=max(wake(p,port,ripples.x*2.),wake(p,starboard,ripples.x*2.));
	float froth=smoothstep(.326,.623,1.019*grit.r+.883*swell.b+max(surf,trail*.688));
	water=mix(water,vec3(.879,.907,.865)+grit.b*.18,froth*.848);
	float haze=1.-exp(-max(.0,d-5.)*fog*(.68+.67*smoothstep(39.,145.,d)));
	ALBEDO=mix(water,mist+sun*.052*pow(max(.0,dot(-v,sun_dir)),6.),haze);
}
