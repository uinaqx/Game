shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled, depth_draw_never;
// The expanding pressure front distorts only a small, depth-tested area.
// Draw before any transparent layers. Each viewport supplies its own copy.
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float clock;
varying flat vec3 state;
void vertex(){
	float t=(clock-INSTANCE_CUSTOM.x)*INSTANCE_CUSTOM.w;
	vec3 p=MODEL_MATRIX[3].xyz;
	float d=distance(INV_VIEW_MATRIX[3].xyz,p);
	float size_m=length(MODEL_MATRIX[0].xyz);
	float weight=smoothstep(3.4,9.,d)*(1.-smoothstep(50.,104.,d));
	float r=weight>.0&&t>=.0&&t<1.37?size_m:0.;
	vec2 card=UV*2.-1.;
	p.y+=r*(.41+.89*t);
	p+=r*(INV_VIEW_MATRIX[0].xyz*card.x-INV_VIEW_MATRIX[1].xyz*card.y)*(1.38+.63*t);
	state=vec3(t,weight,INSTANCE_CUSTOM.z);
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
}
void fragment(){
	vec2 local=2.*UV-1.;
	float t=state.x;
	float radius=length(local);
	float edge=1.-smoothstep(.49,1.,radius);
	float ring=radius-(.14+.81*(1.-exp(-6.43*t)));
	float wave=sin(ring*47.)*(1.-smoothstep(.0,.24,abs(ring)));
	vec2 flow=texture(grain,local*vec2(.27,.14)+vec2(state.z,.71*t)).gb-.5;
	vec2 v=flow*vec2(9.,14.)+local*wave*4.*(1.-smoothstep(.17,.68,t));
	ALBEDO=texture(frame,SCREEN_UV+v/VIEWPORT_SIZE).rgb;
	ALPHA=state.y*edge*(1.-smoothstep(.17,1.35,t));
}
