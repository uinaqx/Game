## One additive batch. Absolute positions and phases survive scrubbing and
## quality changes, and are cached with the rest of the surveyed location.
extends MeshInstance3D
const Air=preload("res://world/weather.gdshader")
const Fabric=preload("res://world/fabric.gd")
enum FX { HALO, RAIN, RING, FLAKE, STEAM }
var mat:ShaderMaterial
var _rand:=RandomNumberGenerator.new()
var _patterns:Array
var _reduced:=false
var _phase:=-1.

# Each bucket adds cards to the preceding tier. A drop and its splash use
# the same position hash, so either both survive a quality change or neither.
var _buckets:Array[Fabric.Sheet]=[]

func _card(p:Vector3,type:int,tint:Color,r:float,initial:float=-1.)->void:
	var weight:=0.
	if type!=FX.HALO and type!=FX.STEAM:weight=float(hash(p)&65535)/65535.
	var bucket:=_buckets[0 if weight<=.32 else (1 if weight<=.74 else 2)]
	tint.a=type/255.
	bucket.points.append(p)
	bucket.colors.append(tint)
	bucket.uv.append(Vector2(r,initial if initial>=0. else _rand.randf()))

func setup(id:int,lamps:Array,detail:int,patterns:Array=[])->void:
	if patterns.is_empty():
		_buckets=[Fabric.Sheet.new(),Fabric.Sheet.new(),Fabric.Sheet.new()]
		_scatter(id,lamps)
		_bake(patterns)
		_buckets.clear()
	_patterns=patterns
	mat=ShaderMaterial.new()
	mat.shader=Air
	mat.set_shader_parameter("weave",load("res://world/weave.png"))
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin=18.
	set_quality(detail)

func _scatter(id:int,lamps:Array)->void:
	var deck:=id%6
	_rand.seed=239447+id
	for lamp in lamps:
		_card(lamp[0],FX.HALO,Color(lamp[1]) if lamp[1] is String else lamp[1],lamp[2])

	if (deck in [0,4] and id<6) or id==13:
		var far_z:=-54. if id==13 else -30.88
		var near_z:=10. if id==13 else 14.159
		for i in 1432:
			var point:=Vector3(_rand.randf_range(-12.56,12.56),.032,_rand.randf_range(far_z,near_z))
			var c:=Color("99bbc9").lerp(Color("cfecfb"),_rand.randf())
			var phase:=_rand.randf()
			_card(point,FX.RAIN,c,_rand.randf_range(.006,.012),phase)
			if i%4==0:_card(point,FX.RING,Color("c6dde1"),_rand.randf_range(.083,.192),phase)
	else:
		for i in 132:
			var point:=Vector3(_rand.randf_range(-8.,8.),_rand.randf_range(.5,5.),_rand.randf_range(-24.,7.))
			_card(point,FX.FLAKE,Color("f3d2a9") if id<6 else Color("b3dae3"),_rand.randf_range(.009,.026))
	if deck==0 or deck==2 or deck==3:
		var p:Vector3=[Vector3(-6.,7.21,-29.02),Vector3.ZERO,Vector3(24.,6.62,-40.),Vector3(-11.34,.364,-4.43)][deck]
		for j in 10:
			_card(p,FX.STEAM,Color("bedaef"),1.89 if deck==2 else 1.215,j*.1)

func _bake(patterns:Array)->void:
	# Expand each quad once. A lighter tier uploads only its own prefix,
	# including vertices, instead of carrying a copy of every unused card.
	var quad:=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var cards:=Fabric.Sheet.new()
	var seeds:=PackedVector2Array()
	for bucket in _buckets:
		for j in bucket.points.size():
			var first:=cards.points.size()
			for vertex in 4:
				cards.points.append(bucket.points[j])
				cards.colors.append(bucket.colors[j])
				seeds.append(bucket.uv[j])
			cards.uv.append_array(quad)
			cards.idx.append(first)
			cards.idx.append(first+1)
			cards.idx.append(first+2)
			cards.idx.append(first)
			cards.idx.append(first+2)
			cards.idx.append(first+3)
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=cards.points
		arrays[Mesh.ARRAY_INDEX]=cards.idx
		arrays[Mesh.ARRAY_COLOR]=cards.colors
		arrays[Mesh.ARRAY_TEX_UV]=cards.uv
		arrays[Mesh.ARRAY_TEX_UV2]=seeds
		var batch:=ArrayMesh.new()
		batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		patterns.append(batch)

func set_quality(detail:int)->void:
	mesh=_patterns[mini(detail,2)]
	mat.set_shader_parameter("fine_light",detail==3)

func seek(t:float,reduced:bool)->void:
	if reduced!=_reduced:
		_reduced=reduced
		mat.set_shader_parameter("movement",0. if reduced else 1.)
	if not reduced and _phase!=t:
		_phase=t
		mat.set_shader_parameter("clock",t)
