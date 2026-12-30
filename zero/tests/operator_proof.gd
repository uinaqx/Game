## Studio previews for the cast and both equipment detail levels.
## Requires a graphics display and an output folder argument after --.
extends SceneTree
const Operator=preload("res://cast/operator.gd")
var cam:Camera3D
var cast:=[]
var prefix:="preview"
var choose:=PackedStringArray()
func _initialize(): begin.call_deferred()
func lineup(items:Array, name:String, direction:=0., closer:=false)->void:
	if not choose.is_empty() and name not in choose:return
	for actor in cast:actor.free()
	cast.clear()
	for i in items.size():
		var item:Array=items[i]
		var op:=Operator.new()
		root.add_child(op)
		cast.append(op)
		op.position=Vector3((items.size()-1-i*2)*.651,0,0)
		op.rotation.y=direction
		op.setup(item[0],0 if name=="mobile" else item[5] if item.size()>5 else 2)
		op.weapon(item[1])
		if name=="mobile":op.shield(item[0]=="heavy")
		op.pose(item[2],item[3],item[4] if item.size()>4 else 1.)
	cam.size=2.15 if not closer else 1.057
	cam.look_at_from_position(Vector3(.0,2.05 if not closer else 2.32,-11.),Vector3(.0,.884 if not closer else (.954 if name=="memory" else 1.301),0.),Vector3.UP)
	if name.contains("lie"):
		cam.look_at_from_position(Vector3(0,7.,-5.),Vector3(0,.55,0),Vector3.UP)
	if name in ["shoulder","webbing","grip","sidearm","waist","cuff","patrol","heavy","tailored","stride","seat"]:
		var target:=Vector3(0,1.282,0)
		var eye:=Vector3(3.,.7,5.)
		cam.size=.78
		match name:
			"grip","sidearm":
				var hand:Transform3D=cast[0].bones.hand_r
				target=hand.origin
				eye=hand.basis*Vector3(3.4,.53,-1.17)
				cam.size=.282
			"shoulder":
				cam.size=1.034
				eye=Vector3(2.34,1.38,5.1)
			"webbing":
				eye=Vector3(-1.1,1.58,5.25)
			"waist":
				target=Vector3(.0,.756,.0)
				cam.size=.785
				eye=Vector3(4.,1.2,-4.)
			"seat":
				target=Vector3(.0,.839,.05)
				cam.size=.72
				eye=Vector3(.88,.57,5.)
			"stride":
				target=Vector3(.0,.882,.0)
				cam.size=1.97
				eye=Vector3(.05,.61,5.)
			"cuff":
				target=cast[0].point("wrist_r")
				eye=Vector3(4.,.91,-3.)
				cam.size=.417
			"patrol","heavy","tailored":
				target=Vector3(0.,1.28,-.1)
				cam.size=1.24
				eye=Vector3(3.32,1.05,-4.7)
		cam.look_at_from_position(target+eye,target,Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image().save_png(prefix+"/"+name+".png")
	if result!=OK:
		push_error(error_string(result))
		quit(1)
func begin()->void:
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		print("Run with a graphical display and pass an output directory after --")
		quit(1)
		return
	prefix=args[0]
	for i in range(1,args.size()):
		if not args[i].is_empty():choose.append(args[i])
	DirAccess.make_dir_recursive_absolute(prefix)
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("20323d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c1d3de")
	env.ambient_light_energy=.52
	cam.environment=env
	root.add_child(cam)
	var stage=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(120,120)
	stage.mesh=plane
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("465960")
	stage.material_override=mat
	root.add_child(stage)
	for i in 2:
		var l=DirectionalLight3D.new()
		l.shadow_enabled=i==0
		l.directional_shadow_max_distance=18.
		l.light_color=Color("ffeada") if i==0 else Color("b9daf2")
		l.light_energy=.91 if i==0 else .52
		root.add_child(l)
		l.rotation_degrees=Vector3(-53,-125,6) if i==0 else Vector3(-18,25,35)
	await lineup([["hero","rifle","idle",.13],["guard","rifle","aim",.13],["heavy","rifle","reload",.44]],"combat",.28)
	await lineup([["hero","knife","run",.175],["hero","knife","jump",.50],["chief","pistol","idle",.33]],"back",PI+.37)
	await lineup([["hero","knife","idle",.02],["hero","knife","slash",.34],["chief","rifle","shoot",.16]],"duel",1.1)
	await lineup([["hero","none","sit",.1,.0],["commander","none","clap",.47],["commander","none","offer",.93]],"chair",.69)
	await lineup([["home","none","idle",.63],["doctor","none","hold_up",.93],["civil","none","stand",.13]],"home",-.14)
	await lineup([["hero","none","cradle",.13],["doctor","none","down",.93],["heavy","none","kneel",.13]],"lie",.11)
	await lineup([["hero","rifle","aim",.13]],"rifle",.18,true)
	await lineup([["hero","knife","idle",.39]],"coat",PI-.24,true)
	await lineup([["guard","rifle","run",.74],["heavy","knife","idle",.24],["hero","pistol","aim",.8]],"mobile",.12)
	await lineup([["doctor","none","hold_up",.72]],"doctor",.18,true)
	await lineup([["commander","none","stand",.8]],"commander",.17,true)
	await lineup([["home","none","sit",.87,.58]],"memory",-.294,true)
	await lineup([["hero","rifle","aim",.45]],"shoulder")
	await lineup([["hero","none","idle",.4]],"webbing")
	await lineup([["hero","rifle","aim",.38]],"grip")
	await lineup([["hero","pistol","aim",.35]],"sidearm")
	await lineup([["hero","knife","idle",.12]],"waist")
	await lineup([["hero","knife","run",.24]],"seat")
	await lineup([["hero","rifle","run",.18,1.,1]],"stride")
	await lineup([["doctor","none","hold_up",.85]],"cuff")
	await lineup([["heavy","rifle","idle",.52]],"heavy")
	await lineup([["guard","rifle","idle",.16,1.,1]],"patrol")
	await lineup([["doctor","none","stand",.45]],"tailored")
	print("Operator studio poses recorded")
	quit()
