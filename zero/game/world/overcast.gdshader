shader_type sky;
uniform bool fine_light=false;
uniform vec3 upper;
uniform vec3 air;
uniform vec3 sun;
uniform vec3 key;
uniform sampler2D weather : filter_linear_mipmap,repeat_enable;
uniform float drift=.0;

void sky(){
	vec3 d=EYEDIR;
	float h=max(d.y,.0);
	vec3 skylight=mix(air,upper,pow(h,.61));
	// Both camera passes retain the full cloud field. Direct lighting
	// comes from probes, so the unused radiance cubemap needs no noise.
	if(!AT_CUBEMAP_PASS){
		vec2 path=d.xz/(.19+h);
		vec2 wind=vec2(drift,-drift*.29);
		float toward=max(.0,dot(d,sun));
		// Two depths share the material noise tile. Foreshortening compresses
		// the low cloud bank into a thin band over the far buildings.
		float bank=texture(weather,path*vec2(.113,.231)+vec2(.41,.16)+wind).g;
		float wisps=texture(weather,path*vec2(.357,.65)-wind*.6).b;
		float vapor=.74*bank+.26*wisps;
		if(fine_light){
			// Offset the upper bank along the direction of the key so the
			// lower, wind-sheared layer casts a soft shadow into it.
			vec2 upper_uv=path*vec2(.212,.371)-wind*.39+vec2(.34,.17);
			float body=texture(weather,upper_uv).g;
			float rim=texture(weather,upper_uv+sun.xz*.041).g-body;
			vapor=mix(vapor,body,.32)+.13*(wisps-.5);
			skylight+=key*rim*.344*smoothstep(.0,.18,h)*(.25+.75*toward);
		}
		float cloud=smoothstep(.28,.72,vapor)*smoothstep(.0,.24,h);
		float silver=1.-smoothstep(.0,.146,abs(vapor-.558));
		skylight*=1.+.383*(cloud-.34);
		skylight+=key*(.093*toward*toward*toward+.376*pow(toward,19.)+.58*pow(toward,91.))
			*(1.05-.55*cloud+.21*silver);
	}
	if(fine_light)skylight/=1.+.87*max(.0,max(skylight.r,max(skylight.g,skylight.b))-.86);
	COLOR=skylight;
}
