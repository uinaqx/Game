shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

void flex(inout vec3 point, inout vec3 normal, vec3 pivot, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	mat2 turn = mat2(vec2(c,s),vec2(-s,c));
	point.yz = pivot.yz + turn * (point.yz - pivot.yz);
	normal.yz = turn * normal.yz;
}

void vertex() {
	float phase = fract(INSTANCE_CUSTOM.x) * 6.2831853;
	float pace = max(0.,INSTANCE_CUSTOM.y);
	float fallen = max(0.,-INSTANCE_CUSTOM.y);
	float low = INSTANCE_CUSTOM.z;
	float lift = INSTANCE_CUSTOM.w;
	float shift = sin(phase);
	float depth = .49 * low + pace * (.033 + .061 * shift*shift);
	int part = int(UV.x + .1);
	if (part >= 2 && part < 8) {
		// Heel and hip guide a two-link leg. Keep the stance foot down
		// while the other foot passes back underneath a running rifleman.
		float side = (part % 2 == 0) ? 1. : -1.;
		float step_z = -.402 * pace * side * shift + low * (-.36 * side + .056);
		float rise = .27 * max(.0, -side*cos(phase)) * pace;
		float drop = .835-depth-rise;
		float reach = clamp(length(vec2(step_z,drop)),.04,.88);
		float bend = acos(reach/.884);
		float swing = atan(-step_z,drop);
		vec3 hip = vec3(.0,.919,.0);
		vec3 knee = hip-vec3(.0,.442,.0);
		if (part >= 6) {
			VERTEX.yz += vec2(rise,step_z);
		} else {
			if (part >= 4) flex(VERTEX,NORMAL,knee,-2.*bend);
			flex(VERTEX,NORMAL,hip,swing+bend);
			VERTEX.y -= depth;
		}
	} else {
		if (part==1 || part>=9) {
			if (part>=9) {
				// Full-length muzzle positions mirror op_sight.gd. Keep
				// the sight aligned when exchanging the detail model.
				float family = floor(INSTANCE_CUSTOM.x);
				float scale = (family==1.) ? .654 : ((family==2.) ? 1.255 : 1.);
				VERTEX.z = min(VERTEX.z+.415,0.)*scale + max(VERTEX.z,-.415);
				if (part==10 && family==2.) {
					VERTEX.x = .145+(VERTEX.x-.145)*2.1;
					VERTEX.y -= .025;
				}
				VERTEX.x += .272*fallen;
			}
			flex(VERTEX,NORMAL,vec3(.0,1.36,-.16),lift-.35*pace);
			VERTEX.z += .21*fallen;
		}
		flex(VERTEX,NORMAL,vec3(.0,.92,.0),-.123*pace-.068*low);
		VERTEX.y -= depth;
		VERTEX.x += .035*shift*pace;
	}
	if (!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}

void fragment() {
	ALBEDO = COLOR.rgb*.9;
	EMISSION = COLOR.rgb * (.105 + .27 * smoothstep(.76,.93,COLOR.r));
	ROUGHNESS = .79;
}
