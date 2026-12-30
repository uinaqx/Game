## Fixed inspection cameras for the terminal, independent of the player rig.
## Use roofs_frames.gd for the normal playable camera and chase.
## godot --path game --resolution 1280x720 --script ../tests/roofs_detail.gd -- DIR 2
## Append view names to capture only those angles, e.g. "gauge girder".
extends SceneTree
const City=preload("res://crossing/roofs_city.gd")
const Route=preload("res://crossing/roofs_path.gd")
const VIEWS:=[
	["plant",0,Vector3(1.56,1.396,1.657),Vector3(-.89,1.,-6.041)],
	["box",0,Vector3(2.721,1.745,-5.27),Vector3(4.47,.608,-7.7)],
	["dryer",0,Vector3(-1.176,1.686,-.513),Vector3(-4.57,1.192,-3.108)],
	["lamp",0,Vector3(4.87,1.957,-8.636),Vector3(6.749,2.33,-10.95)],
	["girder",4,Vector3(-2.22,-1.263,-65.28),Vector3(1.861,-1.,-72.61)],
	["quay",6,Vector3(-5.45,3.064,-75.74),Vector3(24.698,3.5,-96.122)],
	["crane",7,Vector3(-5.459,1.626,-102.69),Vector3(-10.,4.62,-107.36)],
	["street",8,Vector3(-8.59,4.481,-104.91),Vector3(5.31,-10.651,-98.751)],
	["gauge",13,Vector3(6.975,2.234,-161.291),Vector3(6.22,2.279,-163.942)],
	["shell",22,Vector3(-3.432,1.78,-261.081),Vector3(-4.32,.655,-266.042)],
	["fan",22,Vector3(2.81,3.484,-264.037),Vector3(5.256,2.118,-265.018)],
	["exit",24,Vector3(-2.33,1.83,-296.674),Vector3(-1.57,1.912,-303.386)]
]

func _initialize()->void:
	_shoot.call_deferred()

func _shoot()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Pass an output directory and use a graphical renderer.")
		quit(1)
		return
	var output:=ProjectSettings.globalize_path(args[0])
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		printerr("Unable to create ",output)
		quit(1)
		return
	var tier:=clampi(int(args[1]),0,2) if args.size()>1 else 2
	var city:=City.new()
	var route:=Route.new()
	var eye:=Camera3D.new()
	root.add_child(eye)
	root.add_child(city)
	eye.current=true
	eye.far=410.
	eye.near=.063
	eye.fov=48.
	city.setup(eye,route,tier)
	var count:=0
	var errors:=0
	for i in VIEWS.size():
		var view:Array=VIEWS[i]
		if args.size()>2 and not args.has(view[0]):continue
		eye.look_at_from_position(view[2],view[3],Vector3.UP)
		city.entry(1. if view[0]=="exit" else .0)
		route.update(14.67+i*.337)
		# No actors are present at these inspection stations.
		var offstage:=Vector3(.0,Route.BELOW,100.)
		city.update(route.time,offstage,offstage,view[1],false)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path:=output.path_join(view[0]+".jpg")
		var status:=root.get_texture().get_image().save_jpg(path,.965)
		if status==OK:
			print("Terminal tier ",tier," · ",path)
			count+=1
		else:
			printerr("Unable to write ",path)
			errors+=1
	city.free()
	eye.free()
	quit(int(errors>0 or count==0))
