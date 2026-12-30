extends SceneTree
var g
var out:=""
func _initialize()->void:
	run.call_deferred()
func shot(id:String)->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var a:=root.get_texture().get_image()
	a.save_jpg(out+"/"+id+".jpg",.94)
	print("Saved ",id," ",g.mode," ",g.prompt())
func run()->void:
	var argv:=OS.get_cmdline_user_args()
	out=argv[0]
	DirAccess.make_dir_recursive_absolute(out)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true;g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=int(argv[1])
	g.run=g.Store.start(234)
	g.run.choice=0
	var cases=Array(argv).slice(2)
	if "title" in cases:await shot("title")
	for id in ["service_stair","infirmary"]:
		if not id in cases:continue
		g.enter(g.lookup[id])
		var p=g.passage
		for i in 333:
			p.advance(1./40.,Vector2.UP,Vector2.ZERO,false)
			if id=="infirmary" and not p.open and p.ready_at():
				await shot("exit-hospital")
				g.interact()
			if i in [0,57,132,174,206,253]:await shot(id+"-"+str(i))
			if p.ready_at():
				await shot(id+"-prompt")
				break
	for i in 12:
		if not str(i) in cases:continue
		g.enter(g.lookup["f%02d"%i])
		var f=g.fight
		for k in 12:g.advance(1./30.)
		await shot("op-"+str(i))
		if i==0:
			f.sim._reinforce_in=.02
			f.sim._max_active=5
			for k in 11:g.advance(.03333)
			var door=f.sim._ports[f.sim._last_port]
			g.cam.look_at_from_position(door+Vector3(-signf(door.x)*5.4,1.89,3.76),door+Vector3.UP*1.32)
			await shot("guard")
		if i in [5,10]:f.sim._join("chief" if i==5 else "warden",Vector3(.0,0.,-12.),0,-1)
		g.set_mode("walk")
		f.start_walk(true,false)
		f.follow=f.sim.player.pos
		f._redraw(.1,true)
		await shot("walk-"+str(i))
		if i==0:
			f.sim.player.pos=Vector3(.566,.0,-21.29)
			f.follow=f.sim.player.pos
			f.yaw=-.52
			f._redraw(.1,true)
			await shot("case")
	if "loading" in cases:
		g.menu()
		g._load_override=true
		g.fresh()
		for i in 1000:
			g.advance(1./30.)
			if i==4:await shot("loading")
			if not g.transfer.active:break
			await process_frame
		await shot("failure")
	if "roof" in cases:
		g._load_override=false
		g.enter(g.lookup.roofs)
		await shot("roof")
	if "boat" in cases:
		g._load_override=false
		g.enter(g.lookup.skiff)
		var boat=g.job
		for point:float in [0.,54.,326.,363.,457.,605.,662.,706.,778.,852.,911.,1037.,1116.]:
			boat.seek_gallery(point)
			await shot("sea-"+str(int(point)))
			if point in [706.,852.]:
				boat.zoom=1.
				boat.seek_gallery(point)
				await shot("zoom-"+str(int(point)))
				boat.zoom=.0
	if "gun" in cases:
		g._load_override=false
		g.enter(g.lookup.skiff)
		var b=g.job
		var c=b.cannon
		b.tick(.0167)
		b.teach_time=.0
		b.taught.deck=true
		for item in [[684.,3,false],[701.,3,true],[847.,13,true],[905.,14,false]]:
			b.zoom=.0
			b.seek_gallery(item[0])
			if item[2]!=c.rocket:b.input("swap")
			var delta:Vector3=c.camera_origin.direction_to(c.units[item[1]].aim)
			c.bearing=wrapf(atan2(-delta.x,-delta.z)-(c.yaw-c.bearing),-PI,PI)
			c.elevation=asin(delta.y)
			c.drive(b,.0,Vector2.ZERO,false)
			b.view.update(b,.016)
			await shot("aim-"+str(int(item[0])))
			b.input("attack")
			b.tick(.0167)
			await shot("flash-"+str(int(item[0])))
			for j in 23:b.tick(1./60.)
			await shot("hit-"+str(int(item[0])))
			c.cd=.0
			c.bursts.clear()
			c.rocket=false
			c.shells.clear()
	g.free()
	quit()
