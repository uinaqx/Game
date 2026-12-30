// Existing hardware supplies the axes. The reader projects a fine moving
// sheet, and decompression rolls two soft wisps out below the open leaves.
shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
uniform float phase = 0.;
uniform float vapor = 0.;
uniform float amount = .0;
float sample_grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.172,.146,.157));
	q+=dot(q,q.yzx+14.41);
	return fract((q.x+q.z)*q.y);
}
float fog(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	float a=mix(sample_grain(i),sample_grain(i+vec2(1.,0.)),f.x);
	float b=mix(sample_grain(i+vec2(0.,1.)),sample_grain(i+vec2(1.)),f.x);
	return mix(a,b,f.y);
}
void fragment(){
	vec2 uv=UV;
	if(vapor<.5){
		float width=.36+.632*uv.x;
		float d=abs(uv.y-.5)/width;
		float center=1.-smoothstep(.001,max(.027,1.23*fwidth(d)),d);
		float edge=pow(abs(uv.x*2.-1.),4.);
		float streak=(1.-smoothstep(.014,.48,d))*(.063+.126*edge);
		ALBEDO=vec3(.284,.958,1.);
		ALPHA=(streak+center*(.137+.436*edge))*amount;
	}else{
		vec2 q=vec2(uv.x-.5,.948-uv.y);
		float turbulence=fog(q*vec2(5.,4.)-vec2(.92*phase,phase*2.3));
		float face=fog(q*vec2(16.,6.2)+vec2(.51*phase,phase*1.8));
		float x=q.x+.041*(turbulence-.5)+.063*q.y;
		float jet=exp(-abs(x)*4.7)*(1.-smoothstep(.01,.591,q.y+.1*turbulence));
		float mask=smoothstep(.0,.091,uv.x)*(1.-smoothstep(.81,1.,uv.x))*smoothstep(-.044,.047,q.y);
		ALBEDO=mix(vec3(.244,.401,.465),vec3(.677,.731,.74),face);
		ALPHA=jet*mask*amount*(.143+.414*turbulence+.23*face);
	}
}
