## godot --headless --path game --script ../tests/cross_terminal_art.gd
## With a display, append -- <folder> <tier> to save shoulder views.
extends SceneTree

const Link=preload("res://world/link_walk.gd")
const Deck=preload("res://world/cross_terminal.gd")
var path:Link
var eye:Camera3D
var failures:=0
var folder:=""

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,why:String)->void:
	if ok:return
	failures+=1
	printerr("FAIL ",why)

func _budget()->void:
	var total:=0
	for part in [path.shell,path.branch._animated]:
		var mesh:Mesh=part.mesh
		_check(mesh.get_surface_count()==1 and mesh.get_aabb().has_volume(),"missing or split mesh")
		total+=mesh.surface_get_array_index_len(0)/3
	print("Terminal q",path.quality,"  ",total," triangles  ",path.kit.lamps.size()," lights")
	_check(total<=(24000 if path.quality==0 else 50000),"terminal triangle budget")
	_check(path.kit.lamps.size()>=6,"missing inspection lights")
	_check(path.branch._animated.position==Deck.PANEL_AT,"valve left the mounting shaft")
	_check(path._leaves.is_empty(),"the inspection leaves must be retracted")

func _walk(x:float,z:float)->void:
	var target:=Vector3(x,.0,z)
	for step in 180:
		var d:=target-path.pos
		if d.length()<.119:return
		path.advance(1./30.,Vector2(d.x,d.z).normalized(),Vector2.ZERO,false)
		_check(eye.global_transform.is_finite() and absf(path.pos.y)<.001,"camera or footing")
	_check(false,"stopped at %s before %s"%[path.pos,target])

func _backpedal()->void:
	for i in 23:path.advance(1./30.,Vector2.DOWN,Vector2.ZERO,false)
	_check(path.pos.z>1.33 and path.pos.z<1.57,"stopped before or behind the chain")
	for yaw:float in [.0,PI*.5,PI,-PI*.5]:
		path.yaw=yaw
		for pitch:float in [-.84,-.16,.0,.61]:
			path.pitch=pitch
			for i in 6:path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
			_check(eye.position.z<Deck.TROLLEY-1.16 and eye.global_transform.is_finite(),"camera in trolley")
			var line:=path.arms.route.cast(path.pos+Vector3.UP*1.47,eye.position)
			_check(line.zone=="miss","head occluded by "+str(line.point))
	path.pitch=.0
	path.yaw=PI
	var ammo:int=path.arms.sim.player.ammo
	for i in 21:path.advance(1./60.,Vector2.ZERO,Vector2.ZERO,false,{"aim":true,"attack":true})
	_check(path.arms.sim.player.ammo<ammo,"cannot fire after reversing")
	path.yaw=.0

func _shot(id:String,x:float,z:float,yaw:=.0,pitch:=.0)->void:
	path.pos=Vector3(x,.0,z)
	path.velocity=Vector3.ZERO
	path.yaw=yaw
	path.pitch=pitch
	for i in 16:path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_jpg(folder+"/q%d-%s.jpg"%[path.quality,id],.953)==OK,"save view")

func _run()->void:
	var a:=OS.get_cmdline_user_args()
	var quality:=0
	if a.size()>=2 and DisplayServer.get_name()!="headless":
		folder=a[0]
		quality=clampi(int(a[1]),0,3)
		DirAccess.make_dir_recursive_absolute(folder)
	path=Link.new()
	eye=Camera3D.new()
	root.add_child(eye)
	root.add_child(path)
	path.setup(eye,14,quality,false,Callable(),"rifle",false)
	_budget()
	_check(path._blocked(Vector3(-2.94,.0,-3.25),.35),"open well accepts feet")
	_check(path._blocked(Deck.PANEL_AT,.35),"cabinet accepts feet")
	_check(path._blocked(Vector3(.844,.0,2.48),.35),"lift console accepts feet")
	_check(not path.at_panel() and not path.ready_at(),"false interaction on arrival")
	_backpedal()
	_walk(.0,-1.21)
	_walk(-6.63,-1.21)
	_walk(-6.63,-4.769)
	_check(path.at_panel() and path.branch.toggle(path),"valve unreachable")
	for k in 21:path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
	_check(path.branch.changed and absf(path.branch._animated.rotation.z)>.45,"handwheel did not turn")
	_check(not path.ready_at(),"side panel leads into freight hall")
	path.refresh_detail(0 if quality else 3,false)
	_budget()
	_check(path.at_panel() and path.branch.changed,"lost valve on quality switch")
	path.refresh_detail(quality,false)
	_walk(-4.489,-5.151)
	_walk(.0,-5.151)
	_walk(.0,-15.336)
	_check(path.ready_at() and path.auto_exit(),"main walkway must continue without use")
	if folder!="":
		path.branch.restore(path,false)
		await _shot("entry",.0,.0)
		await _shot("approach",-.21,-1.22,1.128,-.063)
		await _shot("station",-6.61,-2.867,.16,-.132)
		await _shot("valve",-6.704,-4.609,.199,-.114)
		path.branch.restore(path,true)
		await _shot("closed",-6.704,-4.609,.199,-.114)
		await _shot("well",-5.783,-3.152,-1.443,-.75)
		await _shot("gate",.0,-4.96)
		await _shot("hoist",-.408,-2.937,PI,.533)
		await _shot("rear",-.42,-4.5,PI,.041)
		await _shot("lock",.0,-9.59)
		await _shot("reverse",.0,-12.466,PI)
		await _shot("exit",.0,-15.17)
	path.free()
	eye.free()
	quit(1 if failures else 0)
