## Orthographic contact sheets, eight evenly spaced instants per stride.
## godot --path game --resolution 1920x324 --script ../tests/stride_gallery.gd -- FOLDER
## godot --path game --resolution 1024x576 --script ../tests/stride_gallery.gd -- FOLDER clip
extends SceneTree
const Rig=preload("res://cast/operator.gd")
const Run=preload("res://cast/op_run.gd")
const Gait=preload("res://cast/op_gait.gd")
const COUNT:=8
const PITCH:=1.458
var camera:Camera3D
var cast:Array=[]
var folder:String
var bad:=0

class Guide extends Node2D:
	var limbs:Array=[]
	func _draw()->void:
		for limb in limbs:
			var curve:PackedVector2Array=limb[0]
			var dots:PackedVector2Array=limb[1]
			var shade:Color=limb[2]
			draw_polyline(curve,Color("151b22"),3.65,true)
			draw_polyline(curve,shade,1.6,true)
			for point in curve:
				draw_circle(point,3.85,shade,false,1.1,true)
			for dot in dots:
				draw_circle(dot,1.65,Color.WHITE,true,-1.,true)

func _initialize()->void:
	studio.call_deferred()

func _light(rotation:Vector3,tint:Color,energy:float,shadows:bool)->void:
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=rotation
	light.light_energy=energy
	light.light_color=tint
	light.shadow_enabled=shadows
	light.directional_shadow_max_distance=22.
	root.add_child(light)

func sheet(tag:String,eye:float,velocity:Vector2,kind:String,action:String="run",role:String="hero")->void:
	for j in COUNT:
		var a:Rig=cast[j]
		if a.role!=role:a.setup(role,2)
		a.rotation.y=eye
		a.weapon(kind)
		var phase:=float(j)/COUNT
		a.locomotion(velocity,phase)
		a.pose(action,phase)
	await RenderingServer.frame_post_draw
	await _save(tag)

func _save(tag:String)->void:
	await RenderingServer.frame_post_draw
	var err:=root.get_texture().get_image().save_png(folder+"/"+tag+".png")
	if err!=OK:
		printerr(error_string(err))
		bad+=1

func reference()->void:
	# Compare measured vectors against actual solved markers. Anchor at
	# each solved hip/shoulder and apply this rig's fixed segment lengths.
	var guide:=Guide.new()
	for j in COUNT:
		var a:Rig=cast[j]
		for side in 2:
			var suffix:="_l" if side==0 else "_r"
			var s:=float(side*2-1)
			var row:Array=Run.SAMPLES[(11*j+44*side)%88]
			for k in 2:
				var keys:=["shoulder","elbow","wrist"] if k==0 else ["thigh","knee","foot"]
				var start:=a.point(keys[0]+suffix)
				var to_world:=a.global_basis.scaled_local(Vector3(s,1,1))
				var middle:Vector3=start+to_world*row[4+2*k]*(Rig.UPPER_ARM if k==0 else Rig.THIGH)
				var end:Vector3=middle+to_world*row[5+2*k]*(Rig.LOWER_ARM if k==0 else Rig.SHIN)
				var curve:=PackedVector2Array()
				var dots:=PackedVector2Array()
				for point in [start,middle,end]:curve.append(camera.unproject_position(point))
				for key in keys:dots.append(camera.unproject_position(a.point(key+suffix)))
				guide.limbs.append([curve,dots,Color("7ff4f7") if side==0 else Color("ffba5a")])
	root.add_child(guide)
	await _save("reference")
	guide.free()

func clip(sprint:bool)->void:
	# A real tracking shot. Move the body and the camera over fixed
	# half-metre marks. Only the presentation rate changes for slow motion.
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=2.21
	var floor_mark:=BoxMesh.new()
	floor_mark.size=Vector3(.012,.002,1.2)
	var ink:=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color=Color("bfcbc8")
	ink.metallic_specular=.0
	floor_mark.material=ink
	for i in range(-30,31):
		var tick:=MeshInstance3D.new()
		tick.mesh=floor_mark
		tick.position=Vector3(i*.5,.001,.0)
		tick.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(tick)
	var a:=Rig.new()
	root.add_child(a)
	a.setup("hero",2)
	a.weapon("knife" if sprint else "none")
	a.rotation.y=-PI*.5
	var speed:=8.08 if sprint else Run.SPEED
	var velocity:=Vector2.UP*speed
	var hz:=Gait.cadence(velocity)
	for i in 132:
		var t:=float(i)/60.
		var phase:=fposmod(t*hz,1.)
		a.position.x=speed*(t-1.1)
		camera.position.x=a.position.x
		a.locomotion(velocity,phase)
		if i>0:a.blend_step(1./60.)
		a.pose("run",phase)
		await _save("step-%03d"%i)

func studio()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Use a display and pass an output directory after --")
		quit(1)
		return
	folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=PITCH*COUNT+.664
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("9da9ad")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cee1f3")
	env.ambient_light_energy=.61
	camera.environment=env
	root.add_child(camera)
	camera.look_at_from_position(Vector3(.0,1.52,12.),Vector3(.0,.886,.0),Vector3.UP)
	var stage:=MeshInstance3D.new()
	var floor_plane:=PlaneMesh.new()
	floor_plane.size=Vector2(30.,9.)
	stage.position.z=1.5
	stage.mesh=floor_plane
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("455461")
	mat.metallic_specular=.0
	stage.material_override=mat
	root.add_child(stage)
	_light(Vector3(-46,28,.0),Color("fff2e6"),1.22,true)
	_light(Vector3(-14,156,.0),Color("c3e5ff"),1.01,false)
	if "clip" in args:
		await clip("sprint" in args)
		quit(1 if bad else 0)
		return
	for i in COUNT:
		var a:=Rig.new()
		root.add_child(a)
		a.position.x=(float(i)-(COUNT-1)*.5)*PITCH
		a.setup("hero",2)
		cast.append(a)
	await sheet("capture",-.5*PI,Vector2.UP*Run.SPEED,"none")
	await reference()
	await sheet("sprint",-.5*PI,Vector2.UP*8.08,"knife")
	await sheet("rear",-.196,Vector2.UP*8.08,"knife")
	await sheet("front",PI-.23,Vector2.UP*5.62,"knife")
	await sheet("armed",-.5*PI,Vector2.UP*5.62,"rifle")
	await sheet("walk",-.5*PI,Vector2.UP*1.35,"none","run","civil")
	await sheet("shuffle",.0,Vector2.RIGHT*4.33,"rifle","aim")
	await sheet("back",-.5*PI,Vector2.DOWN*3.84,"pistol")
	await sheet("runner",.42,Vector2.UP*6.3,"pistol","run","chief")
	print("Stride gallery ",folder," failures ",bad)
	quit(1 if bad else 0)
