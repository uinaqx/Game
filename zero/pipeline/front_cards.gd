## Produce the six stills in the squad selection screen from in-engine geometry.
## godot --path game --resolution 800x450 --script ../pipeline/front_cards.gd
extends SceneTree
const Site=preload("res://front/field_scene.gd")
const Routes=preload("res://front/routes.gd")
const FRAME:=[
 [Vector3(2.4,2.35,5.6),Vector3(-3.7,3.18,-16.),53.],
 [Vector3(.45,2.1,3.),Vector3(.4,4.16,-25.),53.],
 [Vector3(-1.75,2.17,4.),Vector3(-3.28,1.78,-16.),55.],
 [Vector3(.38,1.86,4.6),Vector3(1.11,2.88,-18.),54.],
 [Vector3(-.89,1.89,3.8),Vector3(.36,2.68,-19.),53.],
 [Vector3(-.06,2.52,5.),Vector3(-3.6,6.73,-45.),39.]]
func _initialize():_run.call_deferred()
func _run():
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if args.size()>0 else "res://front/cards"
	DirAccess.make_dir_recursive_absolute(path)
	root.msaa_3d=Viewport.MSAA_4X
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.near=.078
	cam.far=430.
	cam.current=true
	for i in Routes.IDS.size():
		var world=Site.new()
		root.add_child(world)
		world.setup(14+i,3)
		cam.environment=world.environment()
		cam.look_at_from_position(FRAME[i][0],FRAME[i][1],Vector3.UP)
		cam.fov=FRAME[i][2]
		world.seek(1.623)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		var file=path.path_join(Routes.IDS[i]+".webp")
		if not img or img.save_webp(file,true,.91)!=OK:
			push_error("Could not render "+file)
			quit(1)
			return
		print(file)
		world.free()
	cam.free()
	quit()
