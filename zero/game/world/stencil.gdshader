shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, ambient_light_disabled, fog_disabled;

// Ink is a separate, depth-tested batch. Retain partial texel coverage at
// oblique angles so small ideographs and thin serial numbers stay legible.
uniform sampler2D stencil : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bounce_map : filter_linear, repeat_disable;
uniform vec3 shade_color;
uniform vec3 key_color;
uniform vec3 key_dir;
uniform vec3 mist;
uniform vec3 work_light = vec3(.95,.82,.69);
uniform vec3 tube_light = vec3(.74,.81,.79);
uniform float falloff;
uniform vec4 atlas = vec4(30.,480.,96.,1248.);
uniform bool shadows;
varying vec3 world;
varying vec3 face;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	float coverage=texture(stencil,UV,-.37).r;
	ALPHA=smoothstep(.051,.827,coverage);
	vec3 tint=COLOR.rgb;
	float depth=length(CAMERA_POSITION_WORLD-world);
	float haze=1.-exp(-falloff*max(.0,depth-3.45));
	haze*=mix(.67,1.,smoothstep(9.,47.,depth));
	vec3 ambient=tint*.87;
	vec3 sun=vec3(0.);
	if(COLOR.a*255.>4.){
		vec3 p=world+face*.34;
		vec2 uv=clamp((p.xz+vec2(16.,atlas.x))*2.,vec2(.5),vec2(63.5,atlas.z-.5));
		float floor_id=clamp(floor((p.y-.23)*1.6+.5),.0,19.);
		uv+=vec2(mod(floor_id,5.)*64.,floor(floor_id*.2)*atlas.z+atlas.y);
		vec3 probe=texture(bounce_map,uv/vec2(320.,atlas.w)).rgb;
		vec3 lamps=.86*(probe.g*work_light+probe.b*tube_light);
		// Opaque codes fade with the face, including the satin ink on the doors.
		ambient=tint*(.303+(.729*shade_color+.46*lamps)*probe.r);
		ALPHA*=.917;
		sun=key_color*tint*max(0.,dot(key_dir,face));
		if(!shadows){
			ambient+=sun*.76;
			sun=vec3(0.);
		}
	}
	ALBEDO=sun*(1.-haze);
	EMISSION=mix(ambient,mist,haze);
}

void light(){
	if(LIGHT_IS_DIRECTIONAL)DIFFUSE_LIGHT+=vec3(ATTENUATION);
}
