## -- numbers checks both meshes without a viewport.
## -- 3 /absolute/path [entry ship pump ...] captures the playable views.
## -- 3 /absolute/path handoff samples the real transition into f02.
extends SceneTree
const Dry=preload("res://world/cross_dry.gd")
const Walk=preload("res://world/link_walk.gd")
var destination:=""

func _initialize()->void:_run.call_deferred()

func _inspect(tier:int)->void:
	var k:=Dry.new()
	var path:Array[Vector3]=[]
	path.assign(Walk.ROUTES[11])
	k.build(11,tier,false,path,Walk.SPANS[11])
	var mesh:=k.finish()
	var rotor:=k.pump_rotor()
	var lever:=k.pump_lever()
	var total:=mesh.surface_get_array_index_len(0)/3
	var moving:=(rotor.surface_get_array_index_len(0)+lever.surface_get_array_index_len(0))/3
	print("tier=",tier," fixed=",total," moving=",moving," total=",total+moving)
	assert(total+moving<=(24000 if tier==0 else 50000))
	assert(mesh.get_surface_count()==1 and rotor.get_surface_count()==1 and lever.get_surface_count()==1)
	assert(rotor.get_aabb().size.x<3.076 and rotor.get_aabb().size.z<3.076)
	assert(k.walls[0].has_point(Vector2(Dry.LEVER_AT.x,Dry.LEVER_AT.z)))
	var deck:=[]
	var data:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	for i in range(0,faces.size(),3):
		var a:=vertices[faces[i]]
		var b:=vertices[faces[i+1]]
		var c:=vertices[faces[i+2]]
		assert(a.is_finite() and b.is_finite() and c.is_finite())
		if absf(a.y)+absf(b.y)+absf(c.y)>.0001:continue
		if (a-b).cross(c-b).y>.2:deck.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)]))
	for rail in [[Vector2(.0,.0),Vector2(.0,-24.7)],[Vector2(0,-6),Vector2(7.2,-6)],
			[Vector2(7.2,-6),Vector2(7.2,-18)],[Vector2(7.2,-18),Vector2(.0,-18)]]:
		for j in 59:
			var mark:Vector2=rail[0].lerp(rail[1],(j+.27)/59.)+Vector2(.0163,.023)
			var solid:=false
			for tri in deck:
				if Geometry2D.is_point_in_polygon(mark,tri):
					solid=true
					break
			assert(solid,"missing plate at "+str(mark))
	var pit:=Vector2(Dry.PUMP_AT.x,Dry.PUMP_AT.z)
	for tri in deck:assert(not Geometry2D.is_point_in_polygon(pit,tri))

func _run()->void:
	var argv:=OS.get_cmdline_user_args()
	if argv.size()<1 or argv[0]=="numbers":
		_inspect(0)
		_inspect(3)
		quit()
		return
	var tier:=int(argv[0])
	assert(argv.size()>1 and argv[1].is_absolute_path())
	destination=argv[1]
	DirAccess.make_dir_recursive_absolute(destination)
	if "handoff" in argv:
		await _handoff(tier)
		quit()
		return
	var c:=Camera3D.new()
	root.add_child(c)
	var walk:=Walk.new()
	root.add_child(walk)
	walk.setup(c,11,tier,true,Callable(),"rifle",false)
	print("bridge triangles ",walk.shell.mesh.surface_get_array_index_len(0)/3)
	var frames:={
		"entry":Vector3.ZERO,"anchor":Vector3(.0,.65,-6.),"quay":Vector3(.0,-.47,-13.643),"bridge":Vector3(0,0,-6),"ship":Vector3(0,.61,-11),
		"down":Vector3(.9,-1.45,-11),"pump":Vector3(7.2,1.57,-12),
		"lever":Vector3(6.5,-1.34,-10.9),"turn":Vector3(0,-1.487,-6),
		"east":Vector3(7.2,0,-9),"gallery":Vector3(7.2,1.36,-18),
		"reverse":Vector3(0,PI,-14),"near":Vector3(0,0,-19),"end":Vector3(0,0,-24.28)}
	for key in frames:
		if argv.size()>2 and not key in argv:continue
		var p:Vector3=frames[key]
		walk.pos=Vector3(p.x,0.,p.z)
		walk.yaw=p.y
		walk.pitch={"ship":.24,"pump":-.78,"down":-.73,"quay":.087,"lever":-.173}.get(key,.0)
		for i in 12:walk.advance(.04,Vector2.ZERO,Vector2.ZERO,false)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(destination+"/%d-%s.jpg"%[tier,key],.965)
	walk.free()
	c.free()
	quit()

func _still(g,id:String)->void:
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(destination+"/%d-%s.jpg"%[int(g.shelf.prefs.quality),id],.965)

# Freeze the gameplay clock, not the geometry. Precompute the target
# survey so the screenshots don't depend on worker completion time.
func _handoff(tier:int)->void:
	var g=load("res://main.tscn").instantiate()
	g.capture=true
	g.shelf.testing=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=tier
	g.shelf.prefs.reduced=false
	g.run=g.Store.start(234)
	g.run.choice=0
	g._start_link(g.lookup.f02,11)
	g._load_override=true
	g.Transfer.Site.commit(g.film.geography,g.Transfer.Site.survey(2))
	var p=g.passage
	for i in 128:
		p.advance(1./25.,Vector2.UP,Vector2.ZERO,false)
		if p.auto_exit():break
	var started:bool=p.handle()
	assert(started)
	await _still(g,"walk")
	g._leave_link()
	var n:=0
	for i in 120:
		if not g.transfer.active:break
		if g.transfer.phase==2:await _still(g,"line")
		if g.transfer.phase==5:
			if n in [0,2,7]:await _still(g,"cross-%d"%n)
			n+=1
		g.transfer.step(1./24.,g)
	assert(not g.transfer.active and g.mode=="fight")
	await _still(g,"landed")
	g.free()

