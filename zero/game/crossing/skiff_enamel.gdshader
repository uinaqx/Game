shader_type spatial;
render_mode cull_disabled, fog_disabled, ambient_light_disabled, diffuse_lambert, specular_disabled;

// The small chase model needs a different reflection scale from the port.
// Deck space keeps the task lights, foot shadows and texture fixed to the
// vessel through roll, gunwale tilt and the helmsman's articulated pose.
uniform int quality;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform sampler2D print_tex : filter_linear_mipmap, repeat_disable;
uniform mat4 deck;
uniform vec4 muzzle;
uniform vec4 drive; // clock, motor phase, depth in lock, economy
varying vec3 wp;
varying vec3 local;
varying vec3 norm;
varying vec2 tex;

void vertex(){
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	if(UV.y>1.5){
		// Only the blades turn. Opposite pitch in each
		// lower unit; one phase accumulates from the existing simulation.
		vec2 shaft=vec2(sign(v.x)*.453,-.158);
		float a=drive.y*sign(v.x);
		mat2 spin=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		v.xy=shaft+spin*(v.xy-shaft);
		n.xy=spin*n.xy;
		VERTEX=v;
	}
	wp=(MODEL_MATRIX*vec4(v,1.)).xyz;
	local=(deck*vec4(wp,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*n);
	vec3 q=abs(NORMAL);
	tex=q.y>max(q.x,q.z)?VERTEX.xz:vec2(q.z>q.x?VERTEX.x:VERTEX.z,VERTEX.y);
}
float mask(float x,float h,float f){
	return 1.-smoothstep(h,h+f,abs(x));
}
void fragment(){
	vec3 view=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 n=normalize(norm);
	if(dot(n,view)<0.) n=-n;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	vec3 r=reflect(-view,n);
	vec3 mirror=mat3(deck)*r;
	float fres=pow(1.-clamp(dot(n,view),.0,1.),3.);
	float gloss=UV.y>1.5?.83:clamp(UV.y,.04,1.);
	vec3 pigment=COLOR.rgb;
	float lamp=UV.x;
	if(lamp>1.95){
		float ink=smoothstep(.16,.75,texture(print_tex,UV-vec2(2.,.0)).r);
		pigment=mix(vec3(.047,.084,.103),pigment,ink);
		lamp=.05+.36*ink;
		gloss=.41;
	}
	vec3 speck=texture(grit,tex*1.93).rgb;
	float puddle=smoothstep(.59,.84,speck.r);
	float polish=clamp(gloss*(.92+.21*speck.b)+.18*puddle,.05,1.);
	pigment*=.918+.146*speck.g+.045*speck.b;
	float bore=drive.z;
	vec3 sky=vec3(.753,.852,.941);
	vec3 warm=vec3(1.,.872,.618);
	float strip=pow(.5+.5*sin(wp.z*.391+1.269),6.);
	float overhead=.5+.5*sin(wp.z*.196+3.61);
	float height=.5+.5*n.y;
	vec3 diffuse=mix(vec3(.541,.622,.727),vec3(.286,.333,.415),bore)*(.73+.761*height);
	diffuse+=bore*(sky*(.26*strip+.16*overhead)+warm*.31*strip);
	// Reflected water under the cowl and a warm return from the quay.
	float accent=clamp(-.71*n.x+.59*n.z+.36*n.y,.0,1.);
	diffuse+=vec3(.185,.278,.337)*(1.-height);
	diffuse+=vec3(.426,.343,.221)*accent*(1.-bore*.46);
	float along=abs(local.x);
	float boot=mask(local.z-.39,.03,.41)*mask(along-.24,.07,.22);
	float floor_ao=1.-mask(local.y-.39,.0,.46)*mask(local.z-.31,.81,.59)*mask(local.x,.0,.95)*(.32+.38*boot);
	float wet=mix(.52,1.,smoothstep(-.16,.35,wp.y));
	float occlusion=floor_ao*wet;
	// Soften the drop into the footwell under the seat and instrument pod.
	float seat=mask(local.z-.641,.292,.42)*mask(local.x,.253,.311);
	float deck_edge=mask(along-.84,.014,.241)*mask(local.z,.78,1.42);
	occlusion*=1.-(.32*seat+.38*deck_edge)*mask(local.y-.47,.014,.386);
	float surround=mask(local.z-2.36,.42,.12)*mask(local.x,.47,.34);
	occlusion*=1.-surround*mask(local.y-.21,.03,.31)*.44;
	// Light from the stern lamps falls on the tube and gear racks. A green
	// instrument spill separates the helmsman from the windscreen.
	vec3 stern=vec3(along,local.yz)-vec3(1.011,1.461,2.083);
	vec3 dash=local-vec3(.02,1.42,-.37);
	float control=1./(1.+dot(dash,dash)*5.);
	float navigation=1./(1.+dot(stern,stern)*7.4);
	diffuse+=vec3(.187,.386,.448)*control;
	diffuse+=vec3(.458,.109,.044)*navigation;
	vec3 base=pigment*diffuse*occlusion;

	float skyline=smoothstep(-.16,.27,r.y);
	vec3 ambient=mix(vec3(.047,.071,.064),vec3(.377,.382,.418),skyline);
	float horizon=mask(r.y-.23,.025,.18);
	float softbox=mask(mirror.y-.39+mirror.x*.42,.017,.15)*smoothstep(.18,.81,mirror.z);
	float harsh=mask(mirror.x+.51,.021,.094)*smoothstep(.12,.71,mirror.z);
	float window=mask(abs(mirror.x)-.86,.045,.23)*mask(mirror.y,.1,.58);
	ambient+=sky*(horizon*.24+softbox*.54+window*.32);
	ambient+=warm*(harsh*.74+pow(max(0.,dot(r,normalize(vec3(.339,.223,-.929)))),68.)*1.74);
	ambient=mix(ambient,vec3(.072,.114,.103)+sky*(.24*window+.51*softbox+.36*strip*skyline)+warm*(.51*strip*window+.24*harsh),bore);
	float reflected_strip=mask(abs(mirror.x)-.83+mirror.y*.324,.036,.193);
	ambient+=sky*reflected_strip*(.471+.323*strip);
	base+=ambient*(.337*polish*polish+.471*fres)*occlusion;
	base+=sky*(.043+.166*polish)*fres;
	base+=vec3(.092,.019,.006)*navigation+vec3(.008,.049,.041)*control;
	if(drive.w<.5){
		float fringe=pow(clamp(-.57*n.x+.68*n.y-.45*n.z,.0,1.),4.);
		base+=vec3(1.,.89,.658)*(.081+.162*fres)*fringe*(1.-bore);
		float bead=smoothstep(.75,.856,texture(grit,tex*4.12+speck.gb*.1).b);
		base+=sky*.123*bead*polish;
	}
	float shade=mask(wp.z+541.7,2.741,4.661);
	base*=1.-.325*shade;
	ALBEDO=pigment*occlusion*(1.-bore)*(1.-lamp)*.423;
	base=mix(base,vec3(dot(base,vec3(.247,.665,.088))),.177)*vec3(1.047,1.021,.967)+vec3(.021,.023,.016)*bore;
	if(quality>=2){
		float scratch=smoothstep(.519,.823,speck.r+.142*speck.b);
		float kick=pow(clamp(dot(n,normalize(vec3(.771,.391,-.764))),.0,1.),4.);
		base+=sky*kick*(.052+.13*scratch)*polish;
		if(quality==3){
			vec2 flake=texture(grit,tex*vec2(6.21,1.27)+speck.xy*.06).gr;
			base*=1.+.141*(flake.y-.5);
			base+=sky*polish*.114*smoothstep(.713,.876,flake.x);
		}
	}
	if(quality>0 && muzzle.w>.0){
		// The bow flashes across the windscreen on the way into the turret.
		vec3 toward=muzzle.xyz-wp;
		float d2=dot(toward,toward);
		float incidence=max(.0,dot(n,toward)*inversesqrt(.01+d2));
		float sheen=.16+.61*incidence+.34*fres*polish;
		base+=vec3(1.,.543,.23)*muzzle.w*sheen*(pigment+.172)/(.46+.27*d2);
	}
	float peak=max(max(base.r,base.g),base.b);
	base/=1.+max(.0,peak-.52)*.78;
	EMISSION=mix(base,pigment*1.24,clamp(lamp,.0,1.));
	if(!OUTPUT_IS_SRGB){
		ALBEDO=pow(max(vec3(.0),ALBEDO),vec3(2.2));
		EMISSION=pow(max(vec3(.0),EMISSION),vec3(2.2));
	}
}
void light(){
	float radiance=clamp(dot(NORMAL,LIGHT)*.88+.12,.0,1.);
	DIFFUSE_LIGHT+=LIGHT_COLOR*(.31*radiance*ATTENUATION);
}
