shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;

uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
varying vec3 point;
varying vec3 axis;

void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	vec3 ray=normalize(point-CAMERA_POSITION_WORLD);
	vec3 image=reflect(ray,axis);
	vec2 uv=vec2(abs(axis.x)>.5?point.z:point.x,point.y);
	vec3 dust=texture(weave,uv*vec2(.398,.213)).rgb;
	vec2 rim=min(UV,1.-UV);
	float edge=1.-smoothstep(.0,.077,min(rim.x,rim.y));
	float slope=1.-abs(dot(axis,ray));
	float graze=slope*slope*slope;
	// Reflection of the strip lights at the underside of each gallery.
	// Intersect a plane once, without reading the screen or the wet mirror.
	vec2 hit=point.xz+image.xz*((4.338-point.y)/max(.015,image.y));
	float row=abs(fract((hit.y+17.)/6.15)-.5)*6.15;
	float offset=abs(abs(hit.x)-13.44)+abs(dust.b-.5)*.132;
	float lamp=(1.-smoothstep(.076,.335,offset))*(1.-smoothstep(1.43,1.92,row));
	lamp*=step(point.y,4.338)*smoothstep(.05,.255,image.y);
	float smear=1.-smoothstep(.008,.275,abs(image.y-.215+(dust.g-.5)*.134));
	float haze=.14+.21*graze+.091*dust.r+.233*edge;
	vec3 sky=COLOR.rgb*(.67+.36*image.y+.48*smear+.22*dust.g);
	ALBEDO=mix(sky,vec3(.94,.92,.78),lamp);
	ALPHA=haze+.24*lamp;
}
