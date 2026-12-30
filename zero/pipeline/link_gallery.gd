extends SceneTree
const Link=preload("res://world/link_walk.gd")
func _initialize():start.call_deferred()
func start():
	var args:=OS.get_cmdline_user_args()
	var folder:String=args[0]
	var tier:=int(args[1])
	DirAccess.make_dir_recursive_absolute(folder)
	var cam:=Camera3D.new()
	root.add_child(cam)
	for i in [0,1,2,4,6,8,9,10]:
		if args.size()>2 and not args.has(str(i)):continue
		var a:=Link.new()
		root.add_child(a)
		var before:=Time.get_ticks_usec()
		a.setup(cam,i,tier,false,Callable(),"rifle",i>=6)
		var built:=Time.get_ticks_usec()-before
		var last:=-2
		var samples:=0
		for tick in 420:
			var axis:=a.piloting()
			a.advance(1./30.,axis,Vector2.ZERO,false)
			var current:=floori(a._s/a._extent*5.43)
			if current!=last:
				last=current
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%02d_%02d.jpg"%[folder,i,samples],.925)
				samples+=1
			if a.ready_at():break
		var tri:=0
		for c in a.get_children():
			if c is MeshInstance3D and c.mesh is ArrayMesh:tri+=c.mesh.surface_get_array_index_len(0)/3
		print(i," time ",built,"us tris ",tri," ",a.pos," ",a.goal()," ",a.clock," ready ",a.ready_at())
		a.free()
	quit()
