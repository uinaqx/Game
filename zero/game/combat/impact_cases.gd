## One instanced lathe for all spent brass. Cases leave the receiver in
## weapon space, then tumble in world space independently of recoil or aim.
extends MultiMeshInstance3D
signal contact(at:Vector3,strength:float)

const Surface=preload("res://combat/impact_surface.gd")
const ShaderBrass=preload("res://combat/impact_brass.gdshader")
const LIMITS:=[5,11,18]
const LIFE:=[1.52,2.65,4.1]
const RADIUS:=.007
const HALF_LENGTH:=.026
const FALL:=9.81
const SIZES:={
	"sniper":Vector3(1.17,1.17,1.29),
	"shotgun":Vector3(1.55,1.55,1.37),
	"smg":Vector3(.92,.92,.48),
	"lmg":Vector3(1.05,1.05,1.08)
}
# Axial position, radius, reflectance of each band. The rolled lip surrounds
# an open black neck. The extractor groove sits just ahead of the primer.
const PROFILE:=[
	[-.395,.0,.0],[-.395,.55,.05],[-.5,.55,.12],[-.5,.72,1.],
	[-.405,.72,.74],[-.336,.97,.96],[.364,1.,.91],[.408,.83,.42],
	[.442,.83,.27],[.445,1.,.92],[.493,1.,.76],[.5,.91,1.],
	[.5,.46,.72],[.487,.39,.34],[.5,.37,.96],[.5,.0,.82]]
static var _shared:ArrayMesh

class Casing:
	var pos:Vector3
	var velocity:Vector3
	var frame:Basis
	var axis:Vector3
	var spin:float
	var age:=.0
	var life:=.0
	var struck:=0
	var settled:=false
	var sidearm:=false
	var shell:=false
	var size:=Vector3.ONE
	var gain:=0.

var _cases:Array[Casing]=[]
var _reserve:Array[Casing]=[]
var _level:=1

static func _mesh()->ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tint:=PackedVector2Array()
	var triangles:=PackedInt32Array()
	const SIDES:=8
	for i in range(1,PROFILE.size()):
		var a:Array=PROFILE[i-1]
		var b:Array=PROFILE[i]
		var dz:float=(b[0]-a[0])*HALF_LENGTH*2.
		var dr:float=(b[1]-a[1])*RADIUS
		for j in SIDES+1:
			var ang:=TAU*j/SIDES
			var radial:=Vector3(cos(ang),sin(ang),.0)
			var slope:=(radial*dz-Vector3.BACK*dr).normalized()
			var first:=vertices.size()
			for row in [a,b]:
				vertices.append(radial*RADIUS*row[1]+Vector3.BACK*HALF_LENGTH*row[0]*2.)
				tint.append(Vector2(row[2],.0))
				normals.append(slope)
			if j==SIDES:continue
			if a[1]!=0.:triangles.append_array(PackedInt32Array([first,first+3,first+2]))
			if b[1]!=0.:triangles.append_array(PackedInt32Array([first,first+1,first+3]))
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=tint
	data[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func setup(tier:int)->void:
	_level=tier
	if not multimesh:
		if not _shared:_shared=_mesh()
		var mat:=ShaderMaterial.new()
		mat.shader=ShaderBrass
		material_override=mat
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		multimesh=MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data=true
		extra_cull_margin=1.
		multimesh.mesh=_shared
	if multimesh.instance_count!=LIMITS[tier]:
		multimesh.instance_count=LIMITS[tier]
		while _cases.size()>LIMITS[tier]:_reserve.append(_cases.pop_front())
		for i in _cases.size():_draw(i)
		_count()

func clear()->void:
	_reserve.append_array(_cases)
	_cases.clear()
	_count()

func _count()->void:
	multimesh.visible_instance_count=_cases.size()
	visible=not _cases.is_empty()

func eject(at:Vector3,barrel:Basis,sidearm:bool,gain:float,serial:int,hand:String="rifle")->void:
	var s:Casing
	if _cases.size()>=LIMITS[_level]:
		# Swap out only the oldest. Indices of all other instances stay valid.
		var oldest:=0
		for i in range(1,_cases.size()):
			if _cases[i].age>_cases[oldest].age:oldest=i
		s=_cases[oldest]
		_cases[oldest]=_cases[-1]
		_draw(oldest)
		_cases.pop_back()
	elif not _reserve.is_empty():s=_reserve.pop_back()
	else:s=Casing.new()
	s.struck=0
	s.age=.0
	s.settled=false
	s.pos=at
	s.frame=barrel
	s.sidearm=sidearm or hand=="smg"
	s.shell=hand=="shotgun"
	s.size=SIZES.get(hand,Vector3(1.,1.,.5 if sidearm else 1.))
	s.life=LIFE[_level]
	s.gain=gain*(.75 if s.sidearm else .62 if s.shell else 1.)
	var a:=sin(serial*2.399963)
	var b:=cos(serial*1.469)
	s.velocity=barrel*Vector3(2.05+.395*a,1.09+.37*b,.49-.34*a)
	if s.sidearm:s.velocity*=.83
	elif s.shell:s.velocity*=.78
	s.axis=(barrel*Vector3(.45+a,.91,-.63+b)).normalized()
	s.spin=25.4+b*7.74
	_cases.append(s)
	_draw(_cases.size()-1)
	_count()

func _draw(i:int)->void:
	var s:=_cases[i]
	var scale:=s.size
	scale*=1.-smoothstep(s.life-.19,s.life,s.age)
	multimesh.set_instance_transform(i,Transform3D(s.frame.scaled_local(scale),s.pos))
	multimesh.set_instance_custom_data(i,Color(float(s.sidearm or s.shell),maxf(.0,1.-s.age*11.),smoothstep(.48,1.13,s.age),float(s.shell)))

func _horizontal(basis:Basis,n:Vector3)->Basis:
	var z:=basis.z.slide(n).normalized()
	if z.is_zero_approx():z=basis.y.slide(n).normalized()
	return Basis(n.cross(z),n,z)

func _clearance(s:Casing,n:Vector3)->float:
	# The lip touches first when the cylinder comes down at an angle.
	var lean:=minf(1.,absf(s.frame.z.dot(n)))
	return RADIUS*s.size.x*sqrt(1.-lean*lean)+lean*HALF_LENGTH*s.size.z

func _bounce(s:Casing,at:Vector3,n:Vector3)->void:
	var approach:=-s.velocity.dot(n)
	if approach<=.0:return
	s.pos=at+n*(_clearance(s,n)+.001)
	s.velocity=s.velocity.slide(n)*.59+n*approach*(.32 if s.struck==0 else .245)
	s.spin*=-.51
	if n.y<.64:return
	if s.gain>.0 and s.struck<2 and approach>1.:
		contact.emit(at,s.gain*clampf(approach/6.,.14,1.)*(1. if s.struck==0 else .83))
	s.struck+=1
	if s.struck>=3 or s.velocity.length_squared()<.09:
		s.frame=_horizontal(s.frame,n)
		s.pos=at+n*(RADIUS*s.size.x+.00065)
		s.velocity=Vector3.ZERO
		s.spin=.0
		s.settled=true

func _advance(s:Casing,dt:float,world:Surface)->void:
	s.frame=Basis(s.axis,s.spin*dt)*s.frame
	var from:=s.pos
	s.pos+=(s.velocity-Vector3.UP*(.5*FALL*dt))*dt
	s.velocity.y-=FALL*dt
	var height:=_clearance(s,Vector3.UP) if s.pos.y<.04 else RADIUS*s.size.x
	if s.pos.y<=height and s.velocity.y<0.:
		var ratio:=clampf((from.y-height)/maxf(.0001,from.y-s.pos.y),.0,1.)
		var p:=from.lerp(s.pos,ratio)
		var level:=world.clearance(p)
		if level<.0:
			# Cases sink beyond the quay lip or drop out of sight in a
			# shaft. Do not produce a spurious bounce or ring on open air.
			if s.pos.y<=level:
				s.age=s.life
				s.settled=true
			return
		p.y=.0
		_bounce(s,p,Vector3.UP)
		return
	# The segment sweep also catches the thin lips of stacked cases. Once
	# under the first bounce, sliding slows to a stop in at most two hops.
	var hit:=world.sweep(from,s.pos)
	if not hit.is_empty():_bounce(s,hit.position,hit.normal)

func tick(dt:float,world:Surface)->void:
	if _cases.is_empty() or dt<=.0:return
	var before:=_cases.size()
	for i in range(before-1,-1,-1):
		var s:=_cases[i]
		s.age+=dt
		if s.age>=s.life:
			_reserve.append(s)
			_cases[i]=_cases[-1]
			_cases.pop_back()
			if i<_cases.size():_draw(i)
			continue
		if s.settled and s.age<s.life-.19:continue
		var left:=dt
		while left>.00001 and not s.settled:
			var step:=minf(1./60.,left)
			_advance(s,step,world)
			left-=step
		_draw(i)
	if before!=_cases.size():_count()
