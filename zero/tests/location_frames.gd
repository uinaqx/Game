extends SceneTree
const Place=preload("res://world/location.gd")
const FRAMES={
	"entry":[Vector3(.3,3.9,8.8),Vector3(-.35,1.06,-7.6),59.],
	"new":[Vector3(-.2,1.95,3.97),Vector3(.4,1.77,-11.),57.],
	"low":[Vector3(-2.9,1.95,-3.55),Vector3(-2.1,1.79,-10.),61.],
	"scar":[Vector3(3.7,1.65,-2.15),Vector3(5.85,1.83,-5.38),46.],
	"reverse":[Vector3(-.8,3.1,-24.),Vector3(-1.7,1.,-7.42),55.],
	"cross":[Vector3(.4,2.1,-10.),Vector3(6.,1.74,-12.7),62.],
	"left":[Vector3(-.61,2.24,-10.1),Vector3(-6.,1.65,-12.7),62.],
	"detail":[Vector3(2.65,1.63,-3.45),Vector3(5.1,1.75,-7.),53.],
	"hero":[Vector3(1.1,1.39,-8.23),Vector3(-1.25,1.42,-11.12),41.],
	"long":[Vector3(-.4,2.,-12.),Vector3(-.9,1.68,-23.),48.],
	"down":[Vector3(1.,8.,-2.5),Vector3(-.4,.3,-11.9),62.],
}
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var out:=args[0] if args.size()>0 else ""
	var indices:=args[1] if args.size()>1 else "0,1,2,3,4,5,6,7,8,9,10,11"
	var views:=args[2] if args.size()>2 else "entry,low,reverse,cross"
	var q:=int(args[3]) if args.size()>3 else 1
	if out!="":DirAccess.make_dir_recursive_absolute(out)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.current=true
	camera.near=.085
	camera.far=260.
	for key in indices.split(","):
		var id:=int(key)
		var loc:=Place.new()
		root.add_child(loc)
		var time:=Time.get_ticks_usec()
		loc.setup(id,q)
		var build:=Time.get_ticks_usec()-time
		camera.environment=loc.environment()
		var tri:=0
		for mesh in loc.get_children():
			if mesh is MeshInstance3D and mesh.mesh is ArrayMesh:
				tri+=mesh.mesh.surface_get_array_index_len(0)/3
		print("Built ",id," in ", "%.2f"%(build/1000.),"ms, base ",tri," tris")
		for tag in views.split(","):
			var setup:Array=FRAMES[tag]
			camera.fov=setup[2]
			camera.look_at_from_position(setup[0],setup[1],Vector3.UP)
			loc.seek(1.124)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			print("Frame ",id," ",tag," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			if out!="":root.get_texture().get_image().save_jpg("%s/%02d-%s.jpg"%[out,id,tag],.95)
		camera.environment=null
		loc.free()
	camera.free()
	quit()
