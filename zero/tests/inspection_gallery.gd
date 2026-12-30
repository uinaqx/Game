## Freeze real HUD poses for aspect-ratio and accessibility comparisons.
extends SceneTree
var g
var out:=""
var modes:=[]
var ref
func _initialize()->void:start.call_deferred()
func shot(s:String)->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"/"+s+".jpg",.943)
	print("Saved ",s)
func yaw_at(point:Vector3,angle:float,tilt:float=-.064)->void:
	var f=g.fight
	f.follow=point;f.sim.player.pos=point
	f.yaw=angle;f.pitch=tilt;f.sim.player.yaw=angle
	f._redraw(0.,true)
func start()->void:
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true;g.sound.enabled=false
	root.add_child(g);g.set_process(false)
	modes=Array(args).slice(2)
	g.shelf.prefs.quality=int(args[1])
	if "desktop" in modes:
		g.desktop=true
		g.shelf.prefs.frame_limit=0
	g.apply()
	g.controls.touch="touch" in modes
	g.controls.pad="pad" in modes
	if "menu" in modes:
		await shot("title")
		g.push("settings")
		await shot("settings")
		g.pop()
		g.push("library")
		g.tab=2
		await shot("library")
		g.pop()
	g.run=g.Store.start(1783)
	g.run.choice=0
	g.enter(g.lookup.inspection)
	var sim=g.fight.sim
	for k in 11:g.advance(1./30.)
	await shot("yard")
	g.action("crouch")
	g.action("distract")
	for k in 13:g.advance(1./30.)
	await shot("crouch")
	for k in 126:g.advance(1./30.)
	await shot("teaching")
	g.guide_timer=.0
	if "menu" in modes:
		g.action("pause");await shot("pause")
		g.action("guide");await shot("guide")
		g.pop();g.pop()
	yaw_at(Vector3(-8.62,.0,-17.26),-.17,-.125)
	await shot("reader")
	g.action("breach")
	for k in 10:g.advance(1./30.)
	await shot("power")
	g.menu()
	g.practice_fight(13)
	sim=g.fight.sim
	yaw_at(Vector3(6.6,.0,-23.16),-1.41,-.20)
	await shot("radio")
	g.action("attack")
	for k in 31:g.advance(1./30.)
	await shot("hot")
	if "search" in modes:
		g.menu();g.practice_fight(13)
		sim=g.fight.sim
		var e:=InputEventKey.new()
		e.keycode=KEY_A;e.physical_keycode=KEY_A;e.pressed=true
		sim.press("attack")
		g._input(e)
		for j in 94:
			if sim._searching:sim.low=true
			g.advance(1./30.)
		e.pressed=false;g._input(e)
		g.controls.touch="touch" in modes
		await shot("search")
		for j in 119:g.advance(1./30.)
		await shot("hidden")
	g.menu()
	g.practice_fight(13)
	sim=g.fight.sim
	sim.restore_reader(1,0,0)
	yaw_at(Vector3(.4,.0,-48.2),.0)
	await shot("gate")
	g._interact_cd=.0
	g.action("breach")
	await shot("results")
	if "others" in modes:
		g.menu();g.run=g.Store.start(92134);g.run.choice=0
		g.enter(g.lookup.f00)
		for k in 8:g.advance(1./30.)
		await shot("knife")
		g.enter(g.lookup.f01)
		for k in 24:g.advance(1./30.)
		await shot("rifle")
		g.enter(g.lookup.skiff)
		g.job.seek_gallery(702.)
		await shot("turret")
		g.enter(g.lookup.roofs)
		await shot("roof")
		g.enter(g.lookup.infirmary)
		await shot("ward")
		g.enter(g.lookup.failure)
		g.film.sample(1.08,false)
		await shot("film")
		g.practice_range()
		await shot("range")
		if "film" in modes:
			g.menu()
			g.run=g.Store.start(713)
			g.run.choice=0
			for at in [["fidget",1.7],["habit",.8],["helmet",2.52],["corner_a",1.1],["awake",2.52],["trigger",.14],["approach",.79]]:
				g.enter(g.lookup[at[0]])
				g.film.sample(at[1],false)
				await shot(at[0])
			g.enter(g.lookup.cache)
			await shot("records")
	g.free()
	quit()
