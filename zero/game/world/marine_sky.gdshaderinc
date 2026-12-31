// The stereographic projection of a 3D cloud field from marine_clouds.py.
// Coverage and in-scattered light are premultiplied. Trilinear filtering
// works at all angles including the zenith, without a longitude seam.
uniform sampler2D cloud_atlas : filter_linear_mipmap, repeat_disable;
uniform int quality = 1;

vec3 coastal_sky(vec3 ray, vec3 horizon_tint, vec3 zenith_tint,
		vec3 toward_sun, vec3 sun_tint, float cover, float wind,
		float sun_disc, float lightning) {
	float elevation = max(0.,ray.y);
	float day = smoothstep(.23,.91,max(sun_tint.r,sun_tint.b));
	float wet = smoothstep(.24,.99,cover);
	float cosine = clamp(dot(ray,toward_sun),0.,1.);
	float glow = pow(cosine,10.);
	float halo = pow(cosine,74.);
	vec2 light = normalize(toward_sun.xz+vec2(.00001));
	vec2 p = vec2(dot(ray.xz,vec2(-light.y,light.x)), -dot(ray.xz,light))/(1.+elevation);
	// Low decks close in during a storm. Move each deck around the sun,
	// preserving the horizon and avoiding a jump when the clock wraps.
	float axis = (toward_sun.y-.36)*1.18-.56*wet+(1.-day)*(.32-.9*wet);
	vec2 east = vec2(cos(axis),sin(axis));
	p = vec2(dot(p,east),dot(p,vec2(-east.y,east.x)));
	vec2 shift = vec2(sin(wind*6.2831853),cos(wind*6.2831853)-1.);
	vec2 uv = .5+.5*p*(1.+elevation*(.06+.235*wet))+.075*shift*elevation;
	vec3 body = texture(cloud_atlas,uv).rgb;
	float thread = body.b;
	float rim = 0.;
	float plume = 0.;
	if(quality>0) {
		// A second, faster deck moves through gaps in the cumulus.
		vec2 under = .5-.484*p.yx-shift*.123*elevation;
		vec3 cirrus = texture(cloud_atlas,under).rgb;
		thread = mix(thread,cirrus.b,.46);
		plume = cirrus.g;
		body.rg += cirrus.rg*(1.-body.r)*(.29+.37*wet);
		if(quality>=2) {
			// A broad silver edge tracks the low sun.
			float sunward = texture(cloud_atlas,uv-vec2(east.y,east.x)*.0042).r;
			rim = max(0.,body.r-sunward);
			if(quality>=3) {
				// High-frequency erosion is anchored in sky directions.
				// Mip selection naturally fades fine turbulence at the skyline.
				vec2 erosion = p*(.51+.46*elevation)+shift*.089*elevation;
				float n = texture(cloud_atlas,vec2(.5,.5)+erosion*.731).b-.36;
				body.g = max(0.,body.g+body.r*(n*.112));
				rim *= 1.+n*.82;
			}
		}
	}
	float fade = smoothstep(.012,.19,elevation);
	float haze = smoothstep(0.,.53,elevation);
	vec3 high = mix(zenith_tint, vec3(.045,.225,.421),day*.39);
	vec3 sky = mix(horizon_tint,high,pow(elevation,.475));
	// A cool, clean gap between the sun and the warmer cloud edges.
	vec3 ink = mix(high,horizon_tint,.379);
	vec3 white = mix(horizon_tint,sun_tint,.67)+vec3(.085,.081,.079);
	vec3 mist = mix(sky,white,.46);
	sky += (mist-sky)*fade*(thread*.71+plume*.44);
	sky += sun_tint*(.034*cosine+.164*glow+.223*halo);
	float weight = mix(.87,1.,wet)*body.r*fade;
	vec3 shadow = mix(ink*(.82-.22*wet),horizon_tint,.34*(1.-haze));
	vec3 highlight = max(white-shadow,vec3(.119,.104,.095));
	float scatter = max(.0,body.g-.141*body.r)*(2.49-.68*wet);
	float edge = max(0.,body.r*(1.-body.r));
	vec3 light_cloud = highlight*scatter+sun_tint*(.13*edge+.108*rim)*(.47+1.68*glow);
	light_cloud += sun_tint*halo*(.27*body.g+.15*edge);
	sky = sky*(1.-weight)+(shadow*weight+light_cloud*fade);
	float sun_fade = (1.-.922*body.r)*(1.-.57*wet);
	sky += sun_tint*sun_fade*(.33*pow(cosine,755.)+sun_disc*smoothstep(.99977,.9999,cosine)*1.28);
	sky += lightning*vec3(.245,.273,.326)*(.42+.79*body.r);
	return sky/(1.+.82*max(0.,max(sky.r,max(sky.g,sky.b))-.88));
}
