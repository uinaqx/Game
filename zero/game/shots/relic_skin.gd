## Matte color finish for the rigid close-up hand pieces. The bare hand
## shares one instance of the contact shader across its palm and joints.
extends RefCounted

const Parts=preload("res://shots/relic_parts.gd")

enum { BODY, PANEL, INDICATOR }
static var _finish:ShaderMaterial
var _contact:ShaderMaterial

const SHADE:="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool contact=false;
uniform mat4 by_shell;
uniform mat4 by_cover;
varying vec3 local_mm;
varying vec3 shell;
varying vec3 cover;

void vertex(){
	local_mm=VERTEX*1000.;
	if(contact){
		vec4 world=MODEL_MATRIX*vec4(VERTEX,1.);
		shell=(by_shell*world).xyz*1000.-vec3(0.,19.4,0.);
		cover=(by_cover*world).xyz*1000.-vec3(20.12,9.4,0.);
	}
}

float distance_to_box(vec3 point,vec3 radius){
	return length(max(abs(point)-radius,vec3(0.)));
}

void fragment(){
	vec3 cell=floor((local_mm+vec3(.053,.12,.37))/5.);
	float index=mod(dot(cell,vec3(11.,19.,7.)),23.);
	float tile=step(16.,index)-step(index,5.);
	float footprint=max(length(dFdx(local_mm)),length(dFdy(local_mm)));
	float clarity=1.-smoothstep(1.5,4.5,footprint);
	float panel=step(.5,UV.x);
	vec3 base=COLOR.rgb*(1.+.035*tile*clarity*(1.-panel));
	vec3 emission=base*.105;
	if(UV.x>1.5)emission+=base*.5;
	if(contact){
		float d=min(distance_to_box(shell,vec3(19.6,19.1,6.6)),distance_to_box(cover,vec3(19.6,9.1,6.7)));
		float shade=exp(-d*.151);
		base*=1.-vec3(.262,.322,.375)*shade;
		emission*=1.-.55*shade;
	}
	if(!OUTPUT_IS_SRGB){
		base=pow(max(base,vec3(0.)),vec3(2.2));
		emission=pow(max(emission,vec3(0.)),vec3(2.2));
	}
	ALBEDO=base;
	EMISSION=emission;
	SPECULAR=.22+.11*panel;
	ROUGHNESS=.83-.15*panel;
}
"""

# Shared edges meet at a flat 45-degree chamfer on the long sides and
# a single triangular corner. The bevel stays visible in macro lighting.
static func block(parts:Parts,position:Vector3,size:Vector3,color:Color,bevel:float,material:int)->void:
	var half:=size*.5
	var width:=minf(bevel,half[half.min_axis_index()]*.9)
	var core:=half-Vector3.ONE*width
	for axis in 3:
		var j:=(axis+1)%3
		var k:=(axis+2)%3
		for side in [-1.,1.]:
			var center:=position
			center[axis]+=half[axis]*float(side)
			var a:=Vector3.ZERO
			a[j]=core[j]
			var b:=Vector3.ZERO
			b[k]=core[k]*float(side)
			parts.quad(center-a-b,center+a-b,center+a+b,center-a+b,color,material)
		for u in [-1.,1.]:
			for v in [-1.,1.]:
				var center:=position
				center[j]+=core[j]*float(u)
				center[k]+=core[k]*float(v)
				var a:=center
				a[j]+=width*float(u)
				var b:=center
				b[k]+=width*float(v)
				var span:=Vector3.ZERO
				span[axis]=core[axis]*float(u)*float(v)
				parts.quad(a+span,a-span,b-span,b+span,color,material)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			for z in [-1.,1.]:
				var direction:=Vector3(x,y,z)
				var center:=position+core*direction
				var a:=center+Vector3(float(x)*width,0,0)
				var b:=center+Vector3(0,float(y)*width,0)
				var c:=center+Vector3(0,0,float(z)*width)
				if (b-a).cross(c-a).dot(direction)>0.:parts.tri(a,b,c,color,material)
				else:parts.tri(a,c,b,color,material)

static func finish()->ShaderMaterial:
	if _finish==null:
		var program:=Shader.new()
		program.code=SHADE
		_finish=ShaderMaterial.new()
		_finish.shader=program
	return _finish

func mount(piece:MeshInstance3D)->void:
	if _contact==null:_contact=finish().duplicate()
	piece.material_override=_contact

func near_prop(lighter:Node3D,cap:Node3D)->void:
	_contact.set_shader_parameter("by_shell",lighter.global_transform.affine_inverse())
	_contact.set_shader_parameter("by_cover",cap.global_transform.affine_inverse())
	_contact.set_shader_parameter("contact",true)
