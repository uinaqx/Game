## Verify the shipped garment topology, bind channels and quality routing.
## godot --headless --path game --script ../tests/operator_finish.gd
extends SceneTree

const Op = preload("res://cast/operator.gd")
var failures := 0
var checks := 0

func require(ok:bool, note:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures<10:push_error(note)

func inspect(mesh:ArrayMesh, name:String, low:bool) -> int:
	require(mesh.get_surface_count()==1,name+" single draw")
	var arrays := mesh.surface_get_arrays(0)
	var pos:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norm:PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bind:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var pigment:PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var faces:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var triangles := faces.size()/3
	var material := {}
	var left_sole := Vector2(INF,-INF)
	var right_sole := left_sole
	var markers := 0
	var hinge := {3:0,9:0,15:0,18:0}
	var valid := true
	var intact := true
	var floor_y := -(Op.THIGH+Op.SHIN+Op.ANKLE)
	require(pos.size()==norm.size() and norm.size()==bind.size() and bind.size()==pigment.size(),name+" vertex streams")
	require(triangles>0 and triangles<=(10500 if low else 39000),name+" triangle budget")
	for i in pos.size():
		var p := pos[i]
		var pair := bind[i]
		var a := int(pair.x)
		var b := int(pair.y)
		var t := pair.y-b
		var flag := pair.x-a
		var id := roundi(pigment[i].a*16.)
		material[id] = true
		valid = valid and p.is_finite() and norm[i].is_normalized() and pair.is_finite()
		valid = valid and a>=0 and a<=22 and b>=0 and b<=22 and id>=0 and id<16
		valid = valid and p.y>=floor_y-.0001 and p.y<.72 and absf(p.x)<.42
		if flag!=.0:
			# Only an isolated right index island can move onto a trigger.
			valid = valid and is_equal_approx(flag,.25) and a in [11,12] and b in [12,13]
			markers+=1
		if hinge.has(a) and b==a+1 and t>.025 and t<.975:
			hinge[a]+=1
		if absf(p.y-floor_y)<.0001:
			valid = valid and a==b and a in [17,20]
			if a==17:left_sole=Vector2(minf(p.z,left_sole.x),maxf(p.z,left_sole.y))
			if a==20:right_sole=Vector2(minf(p.z,right_sole.x),maxf(p.z,right_sole.y))
	for k in range(0,faces.size(),3):
		var a := faces[k]
		var b := faces[k+1]
		var c := faces[k+2]
		intact = intact and pigment[a].a==pigment[b].a and pigment[b].a==pigment[c].a
		intact = intact and fposmod(bind[a].x,1.)==fposmod(bind[b].x,1.) and fposmod(bind[b].x,1.)==fposmod(bind[c].x,1.)
		intact = intact and (pos[b]-pos[a]).cross(pos[c]-pos[a]).length_squared()>0.
	require(valid,name+" invalid body joint, normal, marker or coordinate")
	require(intact,name+" broken face, trigger or material boundary")
	require(markers>=32 and material.size()>=4,name+" finger and finishes")
	for n in hinge:
		require(hinge[n]>=20,name+" insufficient blended hinge "+str(n))
	for sole in [left_sole,right_sole]:
		require(sole.distance_to(Vector2(-.190,.088))<.0002,name+" sole outside the contact solver")
	print(name,"  ",triangles," triangles  ",material.size()," finishes")
	return triangles

func _initialize() -> void:
	start.call_deferred()

func start() -> void:
	var actor:=Op.new()
	root.add_child(actor)
	for role in Op.BODIES:
		if role=="bare":continue
		var full:=inspect(load(Op.BODIES[role]),role,false)
		if Op.LOW_BODIES.has(role):
			var simple:=inspect(load(Op.LOW_BODIES[role]),role+"_low",true)
			require(simple<full*.4,role+" low tier reduction")
		for tier in 3:
			actor.setup(role,tier)
			var light:bool=Op.LOW_BODIES.has(role) and (tier==0 or (tier==1 and role in ["guard","heavy"]))
			require(actor._art.mesh==(load(Op.LOW_BODIES[role]) if light else load(Op.BODIES[role])),role+" quality mesh")
			require(actor._material.get_shader_parameter("detail")==float(tier),role+" shader detail")
	actor.setup("hero",2)
	for w in ["rifle","pistol","knife","none"]:
		actor.weapon(w)
		actor.pose("aim",.5)
		var trigger:float=actor._material.get_shader_parameter("trigger")
		require(trigger>.80 if w in ["rifle","pistol"] else trigger==.0,w+" index grip")
	actor.free()
	print("Wardrobe checks ",checks,", failures ",failures)
	quit(1 if failures else 0)
