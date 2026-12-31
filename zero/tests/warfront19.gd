## godot --headless --path game --script ../tests/warfront19.gd
## On GL append -- output_folder [site] [quality] for world-space stills.
extends SceneTree
const Front=preload("res://front/warfront.gd")
const Field=preload("res://front/field_scene.gd")
const Ops=preload("res://front/routes.gd")
var output:=""
var camera:Camera3D
var failed:=0
var checks:=0
var mode:=""
var cues:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func check(value:bool,label:String)->void:
	checks+=1
	if not value:
		failed+=1
		printerr("FAIL ",label)

func snap(label:String,eye:Vector3,aim:Vector3,fov:float=52.)->void:
	if output.is_empty():return
	camera.fov=fov
	camera.look_at_from_position(eye,aim,Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path:=output.path_join(mode+label+".jpg")
	check(root.get_texture().get_image().save_jpg(path,.969)==OK,label)
	print(path)

func split(scene:Field,front:Front,at:Vector3)->void:
	var port:=SubViewport.new()
	port.size=Vector2i(440,528)
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	port.world_3d=root.world_3d
	var cam:=Camera3D.new()
	port.add_child(cam)
	cam.environment=camera.environment
	cam.far=camera.far
	cam.current=true
	cam.fov=62.
	cam.look_at_from_position(at+Vector3(6.62,2.1,11.4),at+Vector3.UP*2.83,Vector3.UP)
	check(front.get_world_3d()==cam.get_world_3d(),"single shared battle")
	check(front._blasts.layers&cam.cull_mask!=0,"second eye sees the burst")
	if not output.is_empty():
		scene.split_view(true)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path:=output.path_join(mode+"second.jpg")
		check(port.get_texture().get_image().save_jpg(path,.969)==OK,"second eye")
		scene.split_view(false)
	port.free()

func _cue(kind:String,at:Vector3,power:float)->void:
	check(at.is_finite() and power>0. and power<=1.,"bounded cue")
	cues.append(kind)

func test(site:int,tier:int)->void:
	mode="%d-q%d-"%[site,tier]
	var scene:=Field.new()
	root.add_child(scene)
	var plan:=Ops.plan(site)
	if not output.is_empty():
		scene.setup(site,tier)
		camera.environment=scene.environment()
	var sim:={"task":0,"index":site,"battle":{"tanks":[],"ambulance_z":-38.},"_stage_time":.0}
	var stage:={"tier":tier,"reduced":false,"sim":sim,"data":plan,"scene":scene}
	var front:=Front.new()
	scene.add_child(front)
	cues.clear()
	front.cue.connect(_cue)
	front.setup(stage)
	check(cues.is_empty(),"silent staging")
	var nodes:=front.get_child_count()
	front.sync(stage,.03)
	front.sync(stage,2.27)
	check(cues.has("overflight" if site==21 else "tankshot"),"phase announcement")
	var old:=cues.size()
	front.sync(stage,.0)
	check(old==cues.size(),"no double trigger")
	check(front._lines>0,"crossfire")
	check(nodes<=10,"batch budget")
	if not output.is_empty():scene.seek(2.3)
	await snap("entry",Vector3(.38,2.,5.6),Vector3(.0,5.,-46.),61.)
	if site==21:
		await snap("fire",Vector3(1.,1.7,-20.),Vector3(5.8,3.2,-28.))
		stage.sim.task=1
		front.sync(stage,2.75)
		check(cues.count("overflight")==2,"second flight on task")
		check(front._air.visible_instance_count==(3 if tier==0 else 6),"formation capacity")
		if not output.is_empty():
			scene.react(1,false)
			scene.seek(5.05)
		await snap("run",Vector3(-13.,2.31,-36.),Vector3(9.,19.,-95.),61.)
		front.sync(stage,.76)
		check(front._blasts.visible and cues.has("blast"),"air-to-ground strike")
		await snap("ridge",Vector3(-13.,2.31,-43.),Vector3(39.,15.,-106.),51.)
		await snap("flank",Vector3(26.,3.1,-95.),Vector3(43.,7.,-118.),39.)
	else:
		await snap("bay",Vector3(19.,1.91,-47.),Vector3(82.,8.,-61.),52.)
		await snap("gun",Vector3(28.,2.26,-36.),Vector3(92.,7.,-78.),38.)
		front.sync(stage,5.51)
		check(front._blasts.visible and cues.has("blast"),"naval impact")
		if not output.is_empty():
			scene.react(1,false)
			scene.seek(7.81)
		await snap("spray",Vector3(26.8,2.12,-31.),Vector3(82.,7.,-55.),46.)
		sim.task=1
		front.sync(stage,2.93)
		await snap("barrage",Vector3(-5.,2.19,-109.),Vector3(-59.,21.,-69.),61.)
	var at:=Vector3(2.56,.08,-17.)
	front.blast(at,4.3,"strike")
	front.sync(stage,.197)
	check(front._heat.visible==(tier>=2),"quality gating for refraction")
	check(front._flash.visible==(tier>0),"light gate")
	await split(scene,front,at)
	await snap("impact",Vector3(-4.4,1.69,-5.2),at+Vector3.UP*2.8)
	front.sync(stage,.32)
	await snap("fireball",Vector3(-4.4,1.69,-5.2),at+Vector3.UP*2.8)
	front.sync(stage,.75)
	await snap("after",Vector3(-4.4,1.69,-5.2),at+Vector3.UP*2.8)
	stage.sim.battle.tanks=[{"down":true,"age":11.3,"aim":Vector3(4.,1.,-29.)}]
	var wreck:=Front.Motor.tank_at(site,0,11.3)
	if not output.is_empty():
		var motor:=Front.Motor.new()
		scene.add_child(motor)
		motor.setup(stage)
	front.blast(wreck+Vector3.UP*2.1,4.3,"armor")
	front.sync(stage,.0)
	check(front._burn.multimesh.visible_instance_count==front._fires+1,"wreck ignited")
	front.sync(stage,.47)
	await snap("detonation",wreck+Vector3(-14.,2.26,8.4),wreck+Vector3.UP*3.3)
	front.sync(stage,5.86)
	await snap("wreck",wreck+Vector3(-12.,2.24,8.4),wreck+Vector3.UP*4.37)
	if site==22:
		sim.battle.tanks.append({"down":true,"age":13.8})
		front.sync(stage,.0)
		check(front._burn.multimesh.visible_instance_count==front._fires+2,"independent wrecks")
	for i in Front.CAP*5:
		front.blast(at+Vector3.RIGHT*i,4.,["armor","smoke","hit","shell","strike"][i%5])
	check(front._blasts.multimesh.visible_instance_count==Front.CAP,"bounded pool")
	for level in [3,0,1,2]:
		stage.tier=level
		stage.reduced=level%2==0
		front.sync(stage,.05)
		check(front.get_child_count()==nodes,"stable batch count")
		check(front._tier==level and front._steady==stage.reduced,"live options")
		if stage.reduced:
			check(front._lines==0 and front._blasts.visible,"retain tactical impacts")
			check(not front._heat.visible and not front._flash.visible,"reduced flash")
			check(front._gusts.multimesh.visible_instance_count==0,"reduced gusts")
		if level==0:check(front._burn.multimesh.mesh==front._columns[0],"battery geometry")
	stage.reduced=true
	var freeze:=front._wind
	var amount:=cues.size()
	front.sync(stage,14.)
	check(freeze==front._wind and amount==cues.size(),"steady air and sound")
	check(front._burn.multimesh.visible_instance_count>front._fires,"persistent wreck")
	check(not front._heat.visible and not front._flash.visible,"transient cleanup")
	check(not front._blasts.visible,"expired bursts")
	for layer in front.get_children():
		if layer is GeometryInstance3D:
			check(layer.layers&16==0,"excluded from puddle camera")
			check(layer.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shadow pass")
	if site==21:
		cues.clear()
		stage.reduced=false
		stage.sim.task=2
		front.sync(stage,.0)
		# Test exact boundaries as well as an extra draw at the same time.
		for tick in 65:
			front.sync(stage,1.)
			front.sync(stage,.0)
		check(cues.count("overflight")==3,"one flyby cue per period")
	camera.environment=null
	scene.free()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	output=args[0] if args.size() else ""
	var site:=int(args[1]) if args.size()>1 else 0
	var tier:=int(args[2]) if args.size()>2 else 2
	if not output.is_empty():DirAccess.make_dir_recursive_absolute(output)
	camera=Camera3D.new()
	root.add_child(camera)
	camera.current=true
	camera.near=.06
	camera.far=430.
	for i in [21,22]:
		if not site or site==i:await test(i,tier)
	camera.free()
	print("Warfront ",checks," checks, ",failed," failed")
	quit(int(failed>0))
