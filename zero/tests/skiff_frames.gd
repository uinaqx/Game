## Native capture and render budget check. Detail 0..3, optional art, reduced.
## godot --path game --resolution 1280x720 --script ../tests/skiff_frames.gd -- 3 /path/to/frames 23,350,710,858,909 art
## godot --path game --resolution 1152x648 --script ../tests/skiff_frames.gd -- 1 /path/to/frames 0,206,601,907
## godot --path game --resolution 1920x1080 --script ../tests/skiff_frames.gd -- 2 /path/to/stills stills
extends SceneTree
const Skiff=preload("res://crossing/skiff.gd")
# These alternate chase angles use the same unmodified simulation.
# Each entry gives the camera offset, target offset and field of view.
const STILL_SHOTS:={
	169:[Vector3(3.55,2.515,7.11),Vector3(.0,1.025,-3.74),45.],
	350:[Vector3(-4.553,1.092,5.319),Vector3(.0,.411,-.641),49.],
	837:[Vector3(3.07,1.696,6.551),Vector3(.0,1.247,-3.287),45.]
}


class Helm extends "res://ui/action.gd":
	var run:Skiff
	func _draw()->void:
		fit()
		run.paint(self,Rect2(0.,0.,w,h))

func _initialize()->void:
	begin.call_deferred()

func begin()->void:
	var args:=OS.get_cmdline_user_args()
	var detail:=clampi(int(args[0]) if args.size()>0 else 1,0,3)
	var dest:=args[1] if args.size()>1 else ""
	var stations:=PackedInt32Array()
	var s:="0,23,46,81,172,212,303,329,348,414,528,615,696,710,774,824,868,909,976,1044,1080,1120"
	if args.size()>2 and args[2]!="":s=args[2]
	var promo:=s=="stills"
	var art:=promo or (args.size()>3 and args[3]=="art")
	if promo:
		root.msaa_3d=Viewport.MSAA_2X
		for v in STILL_SHOTS:stations.append(v)
	else:
		for v in s.split(","):stations.append(clampi(int(v),0,1120))
	if dest!="":DirAccess.make_dir_recursive_absolute(dest)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("111d27")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("c1d3de")
	world.environment.ambient_light_energy=.52
	root.add_child(world)
	var camera:=Camera3D.new()
	root.add_child(camera)
	var boat:=Skiff.new()
	boat.reduced=args.has("reduced")
	root.add_child(boat)
	var board:=Helm.new()
	board.g={"controls":{"touch":root.size.x<970,"pad":false,"fingers":{},"active":{},"run_latch":false},"shelf":{"host":null},"clock":0.}
	board.run=boat
	board.visible=not art
	root.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var start:=Time.get_ticks_usec()
	boat.setup(camera,0,0,detail)
	await process_frame
	var first:=Time.get_ticks_usec()-start
	print("Setup ",first*.001," ms, at ",root.size," quality ",detail)
	var timer:=.0
	var t:=.0
	for distance in stations:
		while boat.course<distance and not boat.done and t<151.:
			boat.control(Vector2.ZERO,Vector2.ZERO,false,false,true)
			boat.tick(1./60.)
			t+=1./60.
		if promo:
			var shot:Array=STILL_SHOTS[distance]
			var yaw:=boat.view.heading(boat.course)
			var frame:=Transform3D(Basis(Vector3.UP,yaw),boat.view._hull.position)
			camera.fov=shot[2]
			camera.look_at_from_position(frame*shot[0],frame*shot[1],Vector3.UP)
			boat.view._sky.position=camera.position
		board.g.clock=t
		board.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("Frame ",distance," at ",snappedf(t,.01),"s  calls=",calls,"  tris=",tris)
		if dest!="":root.get_texture().get_image().save_jpg(dest.path_join("q%d-%04d.jpg"%[detail,distance]),.967)
	quit()
