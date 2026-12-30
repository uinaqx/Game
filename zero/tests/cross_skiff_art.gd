## Exercise both level routes and the lamp in isolation. Pass an output
## directory to save the measured views with the desktop renderer.
## -- <folder> <tier> handoff checks the actual transition into F06.
extends SceneTree

const Walk=preload("res://world/link_walk.gd")
var geometry:=TriangleMesh.new()
var cam:=Camera3D.new()
var path:Walk
var folder:=""
var fails:=0
var grade:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,description:String)->void:
	if ok:return
	printerr(description)
	fails+=1

func measure()->void:
	check(geometry.create_from_faces(path.shell.mesh.get_faces()),"Could not probe static geometry")
	var tris:=0
	for mesh:Mesh in [path.shell.mesh,path.branch._animated.mesh,path.branch._switch.mesh]:
		check(mesh.get_surface_count()==1,"Expected a single draw")
		tris+=mesh.surface_get_array_index_len(0)/3
		check(mesh.get_aabb().has_volume(),"Invalid mesh")
	print("CROSS_SKIFF q",path.quality,"  ",tris," triangles")
	check(tris<=(24000 if path.quality==0 else 50000),"Triangle budget")
	check(path.kit.lamps.size()==8,"Lamp probes")
	check(path._walls.size()==2,"Collision islands")

func shot(id:String)->void:
	if folder=="":return
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_jpg(folder+"/q%d-%s.jpg"%[grade,id],.94)==OK,"Could not save frame")

func travel(to:Vector2)->void:
	for i in 200:
		var delta:=to-Vector2(path.pos.x,path.pos.z)
		if delta.length()<.076:break
		path.advance(1./40.,(delta*5.).limit_length(1.),Vector2.ZERO,false)
		var hit:=geometry.intersect_segment(cam.global_position,path.pos+Vector3.UP*1.47)
		check(hit.is_empty(),"Camera blocked near "+str(path.pos)+" "+str(hit))
	for j in 8:path.advance(1./40.,Vector2.ZERO,Vector2.ZERO,false)
	check(to.distance_to(Vector2(path.pos.x,path.pos.z))<.28,"Could not reach "+str(to)+" from "+str(path.pos))

func route(tier:int,s:float)->void:
	path=Walk.new()
	root.add_child(path)
	path.setup(cam,12,tier,false,Callable(),"rifle",false)
	measure()
	for wall:Rect2 in path._walls:
		var p:=wall.get_center()
		check(path._blocked(Vector3(p.x,.0,p.y),.35),"Open machine base")
	check(not path.branch.toggle(path),"Switch reachable from the bow")
	await shot("entry")
	travel(Vector2(.0,3.71))
	if folder!="":
		path.yaw=PI
		path.pitch=-.248
		for i in 22:path.advance(.033,Vector2.ZERO,Vector2.ZERO,false)
		await shot("boat")
		path.yaw=.0
		path.pitch=.0
		for i in 22:path.advance(.033,Vector2.ZERO,Vector2.ZERO,false)
		await shot("berth")
	travel(Vector2(.0,-5.97))
	check(is_equal_approx(path.branch._animated.position.y,3.6),"Shutter jammed")
	await shot("gallery")
	travel(Vector2(5.22*s,-6.34))
	await shot("side")
	travel(Vector2(5.22*s,-11.))
	await shot("side-mid")
	if s>.0:
		check(path.at_panel() and not path.ready_at(),"Signal out of range")
		if folder!="":
			path.yaw=-PI*.5
			for i in 18:path.advance(.03,Vector2.ZERO,Vector2.ZERO,false)
			await shot("lens")
		check(path.branch.toggle(path),"Switch unavailable")
		for i in 18:path.advance(.03,Vector2.ZERO,Vector2.ZERO,false)
		check(not path.branch._switch.visible,"Signal stayed lit")
		await shot("unlit")
		path.refresh_detail(0 if tier>0 else 3,false)
		check(not path.branch._switch.visible and path.at_panel(),"Lamp reset on detail change")
		path.refresh_detail(tier,false)
		check(path.branch.toggle(path),"Could not restart light")
		for i in 18:path.advance(.03,Vector2.ZERO,Vector2.ZERO,false)
		check(path.branch._switch.visible,"Lens did not relight")
		path.yaw=.0
	travel(Vector2(5.22*s,-16.95))
	await shot("crosswalk")
	travel(Vector2(.0,-16.95))
	await shot("crane")
	travel(Vector2(.0,-21.53))
	await shot("arrival")
	check(path.ready_at(),"Quay unavailable")
	if folder!="":
		path.actor.visible=false
		for row in [
			["life-ring",Vector3(-4.418,1.817,-5.776),Vector3(-6.473,1.414,-7.074)],
			["boat-side",Vector3(2.88,1.392,3.559),Vector3(.0,.09,8.3)],
			["aft",Vector3(-.387,1.821,-6.363),Vector3(.0,1.093,3.231)],
			["pump",Vector3(-.443,1.629,-7.893),Vector3(-3.36,1.312,-11.979)],
			["windlass",Vector3(-.411,1.838,-8.752),Vector3(3.625,1.065,-12.383)],
			["bridge",Vector3(.83,2.121,-18.8),Vector3(.0,1.379,-32.35)]]:
			cam.look_at_from_position(row[1],row[2])
			await shot(row[0])
	path.free()

func handoff(tier:int)->void:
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
	g._start_link(g.lookup.f06,12)
	g._load_override=true
	g.Transfer.Site.commit(g.film.geography,g.Transfer.Site.survey(6))
	path=g.passage
	measure()
	for i in 128:
		path.advance(1./30.,Vector2.UP,Vector2.ZERO,true)
		var hit:=geometry.intersect_segment(g.cam.global_position,path.pos+Vector3.UP*1.47)
		check(hit.is_empty(),"Main lane camera blocked")
		if path.auto_exit():break
	check(path.auto_exit() and path.handle(),"Main lane does not reach the dock")
	await shot("run")
	g._leave_link()
	var entered:=false
	for i in 100:
		if not g.transfer.active:break
		if g.transfer.phase==2:await shot("lined-up")
		if g.transfer.phase==5:
			var f:=roundi(g.transfer.tail*30.)
			if f in [0,3,7,12]:
				entered=true
				await shot("handoff-%d"%f)
		g.transfer.step(1./30.,g)
	check(entered and not g.transfer.active and g.mode=="fight" and g.beat.index==6,"Missed F06")
	await shot("dock")
	g.free()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
	var cases:=[0,3] if args.size()<2 else [clampi(int(args[1]),0,3)]
	if "handoff" in args:cam.free()
	else:root.add_child(cam)
	for tier:int in cases:
		grade=tier
		if "handoff" in args:await handoff(tier)
		else:await route(tier,1. if tier>0 else -1.)
	print("CROSS_SKIFF ",fails," failures")
	quit(1 if fails else 0)
