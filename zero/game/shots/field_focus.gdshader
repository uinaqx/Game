shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// A depth-tested gate just behind the subject. It samples the scene once,
// before rain, dust, and any translucent captions. WebGL needs no depth read.
uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float aperture = 1.0;
uniform bool fine = false;

vec3 gather(vec2 q, float lod) {
	vec3 c = textureLod(plate, q, lod).rgb;
	return c*c;
}
void fragment() {
	float radius = clamp(VIEWPORT_SIZE.y*.0047,1.4,6.2)*aperture;
	float lod = max(log2(radius),.15);
	vec2 q = SCREEN_UV;
	// Overlapping bilinear taps retain the centre of each letter or
	// window reflection. A sparse disc produced a doubled edge on GLES.
	vec2 dr = min(vec2(1.48,1.37),radius*vec2(.565,.486))/VIEWPORT_SIZE;
	vec3 c = gather(q,lod)*4.;
	c += gather(q+dr,lod);
	c += gather(q-dr,lod);
	c += gather(q+vec2(-dr.x,dr.y),lod);
	c += gather(q+vec2(dr.x,-dr.y),lod);
	if (fine) {
		c += 2.*gather(q+vec2(dr.x,0.),lod);
		c += 2.*gather(q-vec2(dr.x,0.),lod);
		c += 2.*gather(q+vec2(0.,dr.y),lod);
		c += 2.*gather(q-vec2(0.,dr.y),lod);
		c *= .0625;
	} else {
		c *= .125;
	}
	c = sqrt(max(c,vec3(0.)));
	float l = dot(c,vec3(.21,.71,.08));
	vec3 soft = mix(vec3(l),c,.92);
	ALBEDO = soft*vec3(.91,.935,.956)+vec3(.006,.009,.011);
	ALPHA = 1.;
}
