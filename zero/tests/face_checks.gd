## Validate ownership, material parameters and the filter transition for all
## roles. Run with godot --headless --path game --script ../tests/face_checks.gd
extends SceneTree

const Face=preload("res://cast/face.gd")
var errors:=0
var count:=0

func check(condition:bool,note:String) -> void:
	count+=1
	if not condition:
		errors+=1
		printerr("FAIL ",note)

# Native block anatomy. Distinct eye, brow and mouth islands have to
# survive resource compression; the Python test also checks each LOD.
func anatomy(name:String,surface:Array)->void:
	var vertices:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var classes:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV]
	var region:={}
	var planes:={}
	var counts:={}
	var lip_seams:={}
	for i in vertices.size():
		var tag:=roundi(classes[i].x)
		var side:=roundi(classes[i].y)
		var key:=Vector2i(tag,side)
		var p:=vertices[i]
		region[key]=AABB(p,Vector3.ZERO) if not region.has(key) else region[key].expand(p)
		counts[key]=counts.get(key,0)+1
		if tag==12:lip_seams[roundi(p.x*10000.)]=true
		if tag==0 and is_equal_approx(p.z,-.146):planes[p]=true
	var shape:AABB=region[Vector2i.ZERO]
	check(shape.size.x>=.325 and shape.size.x<=.366 and shape.size.y>.291 and absf(shape.size.z-.284)<.0001,name+" square head")
	check(planes.size()==4,name+" flat front corners")
	for s in [-1,1]:
		var eye:AABB=region[Vector2i(11,s)]
		var brow:AABB=region[Vector2i(14,s)]
		check(eye.size.x>.064 and eye.size.y>.047 and eye.size.z>.005,name+" rectangular eye case")
		check(eye.get_center().distance_to(Vector3(.068*s,.105,-.1478))<.0001,name+" optical axis")
		check(absf(eye.position.z+.1505)<.0001,name+" alignment depth")
		check(brow.get_center().y>eye.end.y and brow.size.x>.066,name+" articulated brow")
		check(counts[Vector2i(13,s)]>=24,name+" upper lash")
	var mouth:AABB=region[Vector2i(12,0)]
	check(mouth.size.x>.075 and mouth.size.z>.004 and mouth.end.y<.025,name+" speaking surface")
	check(lip_seams.size()==11,name+" ten lip bands")
	check(counts[Vector2i(2,0)]>=140 and counts[Vector2i(3,0)]>=72,name+" stepped hair")

func _initialize() -> void:run.call_deferred()

func run() -> void:
	var cast:=["hero","bare","doctor","home","guard","heavy","commander","chief","civil"]
	var geometry:={}
	for part in Face.MESHES:
		var shape:ArrayMesh=load(Face.MESHES[part])
		check(shape.get_surface_count()==1,"batch count "+str(part))
		var surface:=shape.surface_get_arrays(0)
		var verts:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
		var norms:PackedVector3Array=surface[Mesh.ARRAY_NORMAL]
		var ix:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
		check(not verts.is_empty() and verts.size()==norms.size(),part)
		var invalid:=0
		for v in verts.size():
			if not verts[v].is_finite() or not norms[v].is_normalized() or not shape.custom_aabb.has_point(verts[v]):invalid+=1
		check(invalid==0,part+" invalid points "+str(invalid))
		check(ix.size()%3==0 and not ix.is_empty(),part+" index buffer")
		geometry[part]=int(ix.size()/3.)
		if part in ["hero","doctor","chief","commander"]:anatomy(part,surface)
		if part in ["guard","heavy"]:check(ix.size()<=6400,"patrol head density")
	var a:=Face.new()
	var b:=Face.new()
	root.add_child(a)
	root.add_child(b)
	b.setup("bare")
	for role in cast:
		a.setup(role)
		check(a.head!=null and a.get_child_count()<=3,role+" batch size")
		check(a.head.material_override!=b.head.material_override,role+" actor instance")
		if role in ["hero","bare"]:
			check(a.head.mesh==b.head.mesh,role+" shared identity")
			check(a.visor.visible==(role=="hero"),role+" initial visor")
			a.goggles(false)
			check(not a.visor.visible,role+" remove visor")
			a.goggles(true)
			check(a.visor.visible and not b.visor.visible,role+" isolated visor")
		if role in ["heavy","guard","chief"]:
			check(a.radio!=null and a.radio.visible,"comms "+str(role))
			a.earpiece(false)
			check(not a.radio.visible,"detached "+str(role))
		for q in range(3):
			var mat:ShaderMaterial=a.head.material_override
			a.cutline=.711-.19*q
			a.reveal_from=.13+.1*q
			a.flash=.28*q
			a.tears=.41*q
			for key in ["cutline","reveal_from","flash","tears"]:
				check(is_equal_approx(mat.get_shader_parameter(key),a.get(key)),role+" "+key)
			for mood in Face.MOODS:
				a.act(mood,q*.311,q*.5,q*.5,Vector2(.8,.9))
				if role not in ["heavy","guard"]:
					var expr:Vector4=mat.get_shader_parameter("expression")
					var eyes:Vector2=mat.get_shader_parameter("gaze")
					var grip:Vector4=mat.get_shader_parameter("control")
					check(expr.is_finite() and grip.is_finite() and eyes.length()<=5.001,role+" face "+mood)
					check(is_equal_approx(expr.x,1. if mood=="closed" else q*.5) and is_equal_approx(expr.y,q*.5),role+" motion "+mood)
	a.setup("bare",0)
	a.act("fear",.63,.67,.28,Vector2(.18,-.34))
	var waking:Vector4=a._mat.get_shader_parameter("expression")
	var gaze:Vector2=a._mat.get_shader_parameter("gaze")
	a.act("smile",2.66,.15,.49,Vector2(-1.,0.))
	a.act("fear",.63,.67,.28,Vector2(.18,-.34))
	check(waking==a._mat.get_shader_parameter("expression"),"repeat wake expression is deterministic")
	check(gaze==a._mat.get_shader_parameter("gaze"),"repeat wake gaze is deterministic")
	a.act("numb",.54,0.,0.,Vector2(.1,0.))
	var fixed:Vector2=a._mat.get_shader_parameter("gaze")
	a.act("numb",1.,0.,0.,Vector2(.1,0.))
	check(fixed==a._mat.get_shader_parameter("gaze"),"fixed stare retains the authored gaze")
	var attachment:=Node3D.new()
	a.add_child(attachment)
	a.setup("doctor",0)
	check(is_instance_valid(attachment) and attachment.get_parent()==a,"recast preserves external shot props")
	check(a.flash==0. and a.tears==0. and a.cutline==2. and a.reveal_from==-2.,"recast clears damage, tears and filter mask")
	check(a.head.lod_bias<1.,"power-saving mode LOD threshold")
	a.free()
	b.free()
	print("Named cast ",cast.size()," models, triangles ",geometry)
	print("Face checks ",count," failures ",errors)
	quit(1 if errors else 0)
