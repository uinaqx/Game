shader_type spatial;
render_mode cull_disabled;

// Both halves of a coiled lead share an endpoint up to the snap. The
// strand index lives in VERTEX.z so all split ends stay in one draw call.
uniform vec3 tail;
uniform vec3 sag;
uniform float spin;
uniform float thickness = .004;
uniform float separation = 0.;
uniform bool stub;
varying float damaged;

void vertex() {
	float u=UV.x;
	float strand=VERTEX.z;
	vec3 axis=normalize(tail);
	vec3 right=normalize(cross(axis,abs(axis.z)<.985?vec3(0.,0.,-1.):vec3(1.,0.,0.)));
	vec3 side=cross(axis,right);
	float turns=stub?0.:56.548668;
	float angle=turns*u+spin;
	float taper=clamp((min(u,1.-u)-.043)/.125,0.,1.);
	float curve=taper*taper*(3.-2.*taper);
	float slope=48.*taper*(1.-taper)*sign(.5-u);
	float amplitude=stub?0.:.008;
	vec3 radial=right*cos(angle)+side*sin(angle);
	vec3 hoop=side*cos(angle)-right*sin(angle);
	vec3 center=tail*u+4.*sag*u*(1.-u)+amplitude*curve*radial;
	// The analytic derivative keeps the sheath radius circular even on
	// tight turns. The frame turns continuously with each wrap.
	vec3 tangent=normalize(tail+4.*sag*(1.-2.*u)+amplitude*(slope*radial+curve*turns*hoop));
	vec3 across=normalize(cross(tangent,radial));
	vec3 n=cross(across,tangent)*VERTEX.x+across*VERTEX.y;
	float collar=smoothstep(.821,.848,u)*(1.-smoothstep(.904,.93,u));
	float factor=1.+.31*collar+.28*(1.-smoothstep(.06,.086,u));
	float fray=smoothstep(.921,.96,u)*separation;
	if (strand>.5) {
		float which=strand*2.094395+spin;
		vec3 spread=right*cos(which)+side*sin(which);
		center+=spread*(.0023+.0069*UV.y*UV.y)*separation;
		center-=tangent*(.0026*strand*UV.y);
		factor=.239*separation;
	} else {
		factor*=1.-.68*fray;
	}
	damaged=fray;
	VERTEX=center+n*thickness*factor;
	NORMAL=n;
}
void fragment() {
	float band=smoothstep(.837,.853,UV.x)*(1.-smoothstep(.889,.912,UV.x));
	vec3 rubber=vec3(.086,.121,.144);
	vec3 sleeve=mix(rubber,vec3(.365,.385,.371),band);
	ALBEDO=mix(sleeve,vec3(.83,.436,.189),damaged);
	METALLIC=.13+.54*band+.39*damaged;
	SPECULAR=.54;
	ROUGHNESS=.54-.19*band-.24*damaged;
	EMISSION=ALBEDO*(.09+.23*damaged);
}
