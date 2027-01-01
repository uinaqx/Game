## Native mission director and actual controls through a complete crossing.
extends SceneTree
const Driver=preload("air_driver19.gd")
var g
var failures:=0
var checks:=0
var out:=""
var android:=false
var heard:={}
func _initialize():call_deferred("run")
func check(valid:bool,msg:String)->void:
	checks+=1
	if not valid:
		failures+=1
		if failures<12:printerr("FAIL air support ",msg)
func photo(which:String)->void:
	if out=="":return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_jpg(out+"/"+which+".jpg",.967)
	print("frame ",which)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	android="touch" in args
	if args.size()>0 and args[0].is_absolute_path():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.desktop=not android
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=2 if out!="" else 0
	g.controls.touch=android
	g.shelf.prefs.sound=false
	g.apply()
	for level in ([1] if not out.is_empty() else [0,1,2]):
		g.menu()
		g.shelf.prefs.difficulty=level
		g.run=g.Store.start(8632)
		g.run.at=g.lookup.overwatch
		g.run.armed=true
		g.run.choice=1
		g.run.rescue={"doubles":2,"alarm":false,"observer":true}
		g.run.jobs=5
		g.enter(g.lookup.overwatch)
		await process_frame
		var j=g.job
		check(g.mode=="work" and j!=null,"entered")
		var controls:=Driver.new(g,android)
		for slot:int in [2,3,1]:
			if android:
				var id:="air"+str(slot)
				for zone in g.hud.zones:
					if zone[0]!=id:continue
					var e:=InputEventScreenTouch.new()
					e.position=g.hud.origin+zone[1].get_center()*g.hud.ui_scale
					e.index=8
					e.pressed=true
					g._input(e)
					e.pressed=false
					g._input(e)
					break
			else:
				var e:=InputEventKey.new()
				e.physical_keycode=KEY_0+slot
				e.pressed=true
				g._input(e)
				e.pressed=false
				g._input(e)
			check(j.weapon==slot-1,"input selected "+str(slot))
		j.message.connect(func(key):heard[key]=true)
		var dt:float=1./[24.,30.,60.][level]
		var photos:=[]
		var saved:=""
		var first_half:=0
		for tick in int(139./dt):
			if tick==2:
				await photo("01-depot")
				check(j.progress>j.START and not j.thermal and g.controls.wants_lock()!=android,"gimbal")
			controls.step(dt)
			if j.clock>5.35 and not photos.has("road"):
				photos.append("road")
				await photo("02-road")
			g.advance(dt)
			if j.failed:break
			if j.done:break
			if android and tick%45==0:await process_frame
			if j.stage==1 and not "depot" in photos:
				photos.append("depot")
				check(g.shelf.good(g.shelf.slot) and g.run.stage==1,"outer port checkpoint")
			if j.stage==2 and saved=="":
				saved=JSON.stringify(g.shelf.slot)
				first_half=j.score
				check(g.run.stage==2 and g.shelf.slot.stage==2 and g.shelf.good(g.shelf.slot),"bridge checkpoint")
				if android:await process_frame
			for at in [-273,-198,-165,27,74,129,151,198,271,308]:
				if j.progress>at and not at in photos:
					photos.append(at)
					await photo("air-%03d"%at)
			if j.impact>.15 and not "flame" in photos:
				photos.append("flame")
				await photo("03-hit")
		print("input ",level," phone ",android," progress ",j.progress," shots ",j.bursts," score ",j.score," events ",controls.taps," hp ",j.health," time ",j.clock)
		check(j.done and not j.failed and j.score==j.DETAIL.size() and j.mistakes==0,"all contacts and both vans intact")
		check(controls.taps>=5 and not g.coach and not g.helped,"manual")
		if j.done:
			check(not g.run.radio_log.has("eye_open") and not g.run.radio_log.has("eye_sheet"),"no identification order")
			check("eye_clear" in g.run.radio_log and "eye_first" in g.run.radio_log,"cover starts on the move")
			check(g.prompt()=="放下终端，下车","interaction")
			if level==1 and out=="" and not android:
				g.interact()
				check(g.mode=="comic_read" and g.pages20.source=="overwatch" and g.pages20.dest=="f22" and g.run.jobs==6,"air support hands off to the landing")
				check(g.pages20.index==0 and "panel_feed" in g.pages20.current_ids(),"leave the air feed")
				g.action("next")
				check(g.pages20.index==1 and "panel_smoke" in g.pages20.current_ids(),"smoke at the landing")
				g.action("prev")
				check(g.pages20.index==0,"review the previous page")
				g.action("next")
				g.action("next")
				check(g.mode=="fight" and g.fight.sim.index==22 and g.run.jobs==6 and g.run.stage==0,"transfer to wharf")
				check(g.cam.projection==Camera3D.PROJECTION_PERSPECTIVE and not g.run.has("air_run"),"leave gimbal")
				check(g.fight.sim.battle.observer,"choice survives optical view")
		if not saved.is_empty():
			g.menu()
			g.run=g.shelf.restore(saved)
			if not g.run.has("air_run"):printerr("FAIL missing bridge save");quit(1);return
			check(g.run.has("air_run") and g.run.air_run.guns.size()==36,"bridge roster")
			var legacy:=g.run.duplicate(true) as Dictionary
			legacy.stage=1
			legacy.air_run.guns.resize(12)
			var migrated:Dictionary=g.shelf.restore(JSON.stringify(legacy))
			check(migrated.stage==2 and migrated.air_run.guns.size()==36 and g.shelf.good(migrated),"old bridge save")
			var damaged:=g.run.duplicate(true) as Dictionary
			damaged.air_run.hits=3
			damaged.air_run.van7=63.5
			damaged.air_run.van12=88.4
			var bad:=damaged.duplicate(true)
			bad.air_run.guns[0]=315.
			check(g.shelf.restore(JSON.stringify(bad)).is_empty(),"validate bridge gun")
			bad=damaged.duplicate(true)
			bad.air_run.van7=.0
			check(g.shelf.restore(JSON.stringify(bad)).is_empty(),"validate bridge van")
			g.run=g.shelf.restore(JSON.stringify(damaged))
			g.enter(g.run.at)
			check(g.job.mistakes==3 and g.job.health==[63.5,88.4] and g.job.score==first_half,"resume with first leg earned")
			g.job.message.connect(func(key):heard[key]=true)
			check(g.job.stage==2 and g.job.progress==g.job.CHECK,"resume from bridge")
			g.push("pause")
			var prior:Vector2=g.job.cursor
			g.advance(.2)
			check(g.job.cursor==prior and g.job.clock==0.,"paused")
			g.back()
			g.shelf.prefs.quality=3
			g.apply()
			check(g.job.quality==3 and g.job.progress==g.job.CHECK,"quality")
			for i in 2700:
				g.advance(1./30.)
				if g.mode=="failed":break
			check(g.mode=="failed","unattended vans can be lost "+str([g.job.health,g.job.clock,g.job.progress,g.mode]))
			if g.mode=="failed":
				g.action("retry")
				check(g.job.stage==2 and g.job.progress==g.job.CHECK,"rebuild")
				check(g.job.score==first_half and g.job.mistakes==3 and g.job.health==[63.5,88.4],"retry preserves first-leg scores")
	if out=="":
		for key in ["eye_first","eye_clear","eye_cross","eye_return","eye_last","eye_done","eye_hit"]:
			check(heard.has(key),"missing event "+key)
	print("Air support ",checks," checks ",failures," failures")
	g.free()
	await process_frame
	quit(int(failures>0))
