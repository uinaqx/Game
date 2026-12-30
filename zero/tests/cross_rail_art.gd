## godot --headless --path game --script ../tests/cross_rail_art.gd
## Run with a display and append -- <folder> <quality> for shoulder views.
extends SceneTree
const Link=preload("res://world/link_walk.gd")
const Rail=preload("res://world/cross_rail.gd")
var path:Link
var cam:Camera3D
var errors:=0
var folder:=""
var tier:=0

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,message:String)->void:
	if ok:return
	printerr("FAIL ",message)
	errors+=1

func _step_to(x:float,z:float)->void:
	var goal:=Vector3(x,0.,z)
	for tick in 140:
		var delta:=goal-path.pos
		if delta.length()<.13:return
		path.advance(1./30.,Vector2(delta.x,delta.z).normalized(),Vector2.ZERO,false)
		_check(cam.global_transform.is_finite(),"invalid shoulder camera")
	_check(false,"walk stopped at %s before %s"%[path.pos,goal])

func _budget()->void:
	var count:=0
	for node in [path.shell,path.branch._animated,path.branch._switch]:
		var mesh:Mesh=node.mesh
		_check(mesh.get_surface_count()==1 and mesh.get_aabb().has_volume(),"empty or split draw surface")
		count+=mesh.surface_get_array_index_len(0)/3
	print("Rail q",path.quality,"  ",count," triangles  ",path.kit.lamps.size()," lamps")
	_check(count>12000 and count<=(24000 if path.quality==0 else 50000),"rail art budget")
	_check(path.kit.lamps.size()>=6,"missing light groups")
	_check(path.branch._animated.position==Rail.LAMP_AT,"off-centre impeller")

func _shot(id:String,point:Vector2,yaw:float=.0,pitch:float=.0)->void:
	path.pos=Vector3(point.x,0.,point.y)
	path.velocity=Vector3.ZERO
	path.yaw=yaw
	path.pitch=pitch
	for frame in 16:path.advance(.0333,Vector2.ZERO,Vector2.ZERO,false)
	await process_frame
	await RenderingServer.frame_post_draw
	var shot:=root.get_texture().get_image()
	_check(shot.save_jpg(folder+"/q%d-%s.jpg"%[path.quality,id],.94)==OK,"screenshot")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>=2 and DisplayServer.get_name()!="headless":
		folder=args[0]
		tier=clampi(int(args[1]),0,3)
		DirAccess.make_dir_recursive_absolute(folder)
	cam=Camera3D.new()
	root.add_child(cam)
	path=Link.new()
	root.add_child(path)
	path.setup(cam,13,tier,false,Callable(),"rifle",false)
	_budget()
	_check(path._blocked(Vector3(-3.25,0.,-10.),.35),"open well is walkable")
	_check(path._blocked(Vector3(5.43,0.,-12.36),.35),"walk through light cabinet")
	_check(not path._blocked(Vector3(4.52,0.,-12.35),.35),"blocked switch")
	_step_to(0.,-5.5)
	_step_to(-6.25,-5.5)
	_step_to(-6.25,-14.5)
	_step_to(.0,-14.5)
	_step_to(.0,-12.35)
	_step_to(4.41,-12.35)
	_check(path.at_panel() and path.branch.toggle(path),"light switch")
	for i in 16:path.advance(.0333,Vector2.ZERO,Vector2.ZERO,false)
	_check(path.branch._switch.visible and path.branch.changed,"pilot lamp off")
	_check(not path.ready_at(),"panel boards cage")
	path.refresh_detail(0 if tier else 3,false)
	_budget()
	_check(path.branch._switch.visible and path.at_panel(),"switch lost on detail change")
	path.refresh_detail(tier,false)
	_step_to(.0,-12.35)
	_step_to(.0,-19.41)
	_check(path.ready_at() and not path.auto_exit(),"boarding must require use")
	if folder!="":
		path.branch.restore(path,false)
		await _shot("entry",Vector2.ZERO)
		await _shot("bend",Vector2(-.37,-5.39),1.34,-.14)
		await _shot("walk",Vector2(-6.25,-8.24),-.14,-.16)
		await _shot("well",Vector2(-6.22,-10.),-1.58,-.52)
		await _shot("approach",Vector2(.0,-11.9))
		await _shot("switch",Vector2(4.14,-12.36),-1.56,-.13)
		await _shot("off",Vector2(4.26,-12.72))
		path.branch.restore(path,true)
		await _shot("on",Vector2(4.26,-12.72))
		await _shot("cage",Vector2(.0,-18.91))
		await _shot("track",Vector2(.73,-17.95),-.977,.04)
		await _shot("back",Vector2(.0,-10.66),PI)
	path.free()
	quit(1 if errors else 0)
