shader_type sky;
uniform sampler2D grit: repeat_enable,filter_linear_mipmap;

void sky(){
	vec3 dir=EYEDIR;
	vec2 uv=dir.xz/max(.12,dir.y+.27);
	float h=smoothstep(.0,.536,dir.y);
	float cloud=texture(grit,uv*.132).g*.717+texture(grit,uv*.413).g*.283;
	vec3 base=mix(vec3(.467,.551,.545),vec3(.102,.174,.201),h);
	vec3 light=normalize(vec3(.51,.21,-1.));
	float sun=clamp(dot(dir,light),0.,1.);
	base+=vec3(.318,.169,.087)*pow(sun,11.)*.78;
	base+=vec3(.39,.219,.161)*pow(sun,54.)*.641;
	base*=1.+(cloud-.5)*(.32+h*.688);
	COLOR=base;
}
