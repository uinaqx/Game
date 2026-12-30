shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled,shadows_disabled;

// The lamp, waterlogged concrete and light caught on freight share a
// coherent colour response and a single clock. No screen texture reads.
uniform sampler2D weave : filter_linear_mipmap,repeat_enable;
uniform vec3 source;
uniform vec3 target;
uniform float radius;
uniform float clock;
uniform float warning;
uniform float alarm;
uniform float height;
uniform bool budget;
uniform bool clear;
uniform bool enabled;
uniform int count;
uniform vec4 lo[8];
uniform vec4 hi[8];

varying flat float style;
varying vec3 wp;
varying vec3 outward;
varying float fraction;

void vertex(){
	style=floor(COLOR.a*255.+.5);
	vec3 axis=normalize(target-source);
	vec3 right=normalize(cross(axis,vec3(0.,1.,0.)));
	vec3 up=cross(right,axis);
	vec3 lens=source+axis*.582;
	vec3 p=VERTEX;
	outward=vec3(0.);
	fraction=0.;
	if(style<1.5){
		// At a grazing angle the circular aperture opens onto a much wider
		// horizontal ellipse. The contact centre is the actual surveyed hit.
		float t=p.z;
		vec3 a=(right*p.x+up*p.y)*.305;
		vec3 tangent=vec3(-right.z,0.,right.x);
		float end_width=radius*(clear?1.:clamp(1.-target.y/source.y,.38,1.));
		vec3 b=(right*p.x-tangent*p.y)*vec3(1.21,1.,1.)*end_width;
		vec3 edge_a=(up*p.x-right*p.y)*.305;
		vec3 edge_b=(-tangent*p.x-right*p.y)*vec3(1.21,1.,1.)*end_width;
		outward=normalize(cross(target+b-lens-a,mix(edge_a,edge_b,t)));
		p=mix(lens+a,target+b,t);
		fraction=t;
		if(style>.5&&budget)p=lens;
	}else if(style<2.5){
		p=vec3(target.x,.035,target.z)+vec3(p.x*1.21,0.,p.y)*radius*2.36;
		if(!clear&&target.y>1.19)p=target;
	}else if(style<3.5){
		outward=NORMAL;
	}else if(style<4.5){
		p=lens+(right*p.x+up*p.y)*.64;
	}else{
		vec3 origin=style<5.5?lens+axis*.037:source+vec3(0.,1.414,0.);
		if(style>5.5)origin+=normalize(CAMERA_POSITION_WORLD-origin)*.187;
		float scale=style<5.5?3.53:(style<6.5?.371:2.07);
		p=origin+(INV_VIEW_MATRIX[0].xyz*p.x+INV_VIEW_MATRIX[1].xyz*p.y)*scale;
		if(style>5.5&&alarm<=.0)p=origin;
	}
	if(!enabled&&style<5.5)p=source;
	wp=p;
	VERTEX=p;
}

// Test the same chest-height line that the sight checks use. Only boxes
// tall enough to shade a person and local to the sweep are in the list.
float visible_floor(vec2 pos){
	vec2 delta=source.xz-pos;
	vec2 inv=sign(delta+vec2(.00001))/max(abs(delta),vec2(.0001));
	float result=1.;
	for(int i=0;i<8;i++){
		if(i>=count)break;
		if(lo[i].z<height)continue;
		vec2 near=(lo[i].xy-pos)*inv;
		vec2 far=(hi[i].xy-pos)*inv;
		vec2 enter=min(near,far);
		vec2 leave=max(near,far);
		float top=(lo[i].z-height)/(source.y-height);
		float w=min(min(leave.x,leave.y),top)-max(max(enter.x,enter.y),0.);
		result*=1.-smoothstep(-.012,.009,w);
	}
	return result;
}
void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-wp;
	float d=max(length(eye),.001);
	eye/=d;
	vec3 lamp=mix(vec3(.818,.917,.981),vec3(1.,.535,.236),warning*.78);
	lamp=mix(lamp,vec3(1.,.405,.196),alarm*.42);
	float alpha=.0;
	if(style<1.5){
		float flank=abs(dot(normalize(outward),eye));
		vec2 air=vec2(wp.x+.36*wp.z,wp.y)*.163;
		float mist=texture(weave,air+vec2(.014,.024)*clock).g;
		float stratus=texture(weave,air*vec2(.87,1.86)-vec2(.0,.037)*clock).b;
		float sheet=.672+.47*mist+.25*stratus;
		float glow=.047/(.194+fraction)+.026;
		alpha=glow*sheet*smoothstep(.0,.88,flank)*smoothstep(.27,2.26,d);
		alpha*=style<.5?1.:.54;
		alpha*=1.-.43*smoothstep(.73,1.,fraction);
		if(budget)alpha*=1.33;
	}else if(style<3.5){
		bool floor_patch=style<2.5;
		float reach=(source.y-wp.y)/max(.11,source.y-target.y);
		vec2 mid=mix(source.xz,target.xz,reach);
		vec2 v=(wp.xz-(floor_patch?target.xz:mid))/vec2(1.21,1.);
		float width=radius*(floor_patch?1.:.107+.893*(1.-wp.y/source.y));
		float r=length(v)/max(width,.1);
		if(r>1.18||(!floor_patch&&(reach>1.015||dot(eye,outward)<.026)))discard;
		vec2 coord=wp.xz+vec2(.31,.67)*wp.y;
		vec3 sand=texture(weave,coord*.238).rgb;
		vec3 grit=texture(weave,coord*.632+vec2(.12,.19)).rgb;
		float damp=smoothstep(.427,.63,sand.g+.147*(grit.r-.5));
		float arc=1.-smoothstep(.837,1.089,r);
		float core=1.-smoothstep(.095,.964,r);
		float edge=1.-smoothstep(.0,.106,abs(r-.859));
		float patch=(.176*arc+.166*core+.055*edge)*(.486+.438*grit.g+.31*sand.r+.22*damp);
		if(floor_patch){
			vec3 ray=normalize(source-wp);
			vec3 h=normalize(ray+eye);
			float wet=pow(max(0.,h.y),17.)*damp;
			float glint=pow(max(0.,h.y),64.)*grit.b;
			alpha=(patch+arc*(.204*wet+.26*glint))*visible_floor(wp.xz);
		}else{
			vec2 edge_dist=min(UV,1.-UV);
			float border=smoothstep(.0,.115,min(edge_dist.x,edge_dist.y));
			alpha=patch*max(.0,dot(outward,normalize(source-wp)))*border*.886;
		}
	}else{
		vec2 p=UV*2.-1.;
		float r2=dot(p,p);
		float bloom=max(.0,1.-r2);
		float streak=1./(1.+r2*13.+p.y*p.y*213.);
		if(style<4.5){
			alpha=(1.-smoothstep(.89,1.,r2))*.97;
		}else if(style<5.5){
			float gaze=clamp(.42+dot(eye,normalize(target-source)),.12,1.);
			alpha=bloom*bloom*(.185+.527/(1.+27.*r2)+.24*streak)*gaze;
		}else{
			lamp=vec3(1.,.195,.067);
			alpha=alarm*(style<6.5?smoothstep(.06,.32,bloom):bloom*bloom*(.241+.47*streak));
		}
	}
	alpha*=1.-.65*smoothstep(26.,64.,d);
	ALBEDO=OUTPUT_IS_SRGB?lamp:pow(lamp,vec3(2.2));
	ALPHA=clamp(alpha,.0,1.);
}
