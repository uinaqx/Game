extends SceneTree
var g
var out:=""
var plans:=[]
var aa:=[]
var tall:=false
var stats={}
func _initialize():run.call_deferred()
func shot(label:String,delay:=2)->void:
	g.hud.queue_redraw()
	for i in delay:await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	picture.save_jpg(out+"/"+label+".jpg",.949)
	stats[label]=[g.hud.w,g.hud.h,g.hud.zones.map(func(z):return [z[0],z[1].position.x,z[1].position.y,z[1].size.x,z[1].size.y])]
	print(label," ",g.mode," ",g.hud.zones.size())
func run()->void:
	aa=Array(OS.get_cmdline_user_args())
	out=aa[0]
	DirAccess.make_dir_recursive_absolute(out)
	tall=root.size.aspect()<1.1
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	root.add_child(g)
	g.capture=true
	g.set_process(false)
	g.shelf.prefs.quality=int(aa[1]) if aa.size()>1 else 1
	g.controls.touch=aa.has("touch") or tall
	g.apply()
	await RenderingServer.frame_post_draw
	if g.shelf.prefs.quality!=1:g._resample()
	g.advance(1.67)
	var subset:=str(aa[2]) if aa.size()>2 else "all"
	if subset in ["all","title","menus"]:
		await shot("menu",3)
		g.fresh()
		g.advance(.56)
		await RenderingServer.frame_post_draw
		g.menu()
		await shot("continue")
		if subset!="title":
			for menu in ["settings","guide","library","journal"]:
				g.action(menu)
				await shot(menu)
				if menu=="library":
					g.shelf.seen=g.cuts.size()-1
					for i in [1,2]:
						g.action("tab"+str(i))
						await shot(menu+str(i))
				g.back()
			g.action("new")
			await shot("confirm")
			g.back()
	if subset in ["all","film"]:
		for cue in ["failure","habit","dinner","jam","awake","congratulate","report","corner_b","wire","iris","threat","trigger","clear","lighter","recognise","proof","cache","grief","pocket","reply","credits"]:
			g.enter(g.lookup[cue])
			var phase:float={"trigger":.073,"threat":.93,"clear":.96,"wire":.61,"failure":.48,"report":.79,"dinner":.18,"reply":.63,"pocket":.59}.get(cue,.52)
			if g.mode=="film":g.age=g.film.length*phase;g.film.sample(g.age,false)
			elif g.mode=="logs":g.open_file(1)
			elif g.mode=="credits":g.age=4.15;g.credit_time=g.age
			await shot(cue)
		g.set_mode("complete")
		await shot("complete")
	if subset in ["all","fight"]:
		for n in [0,1,5,6,10,11]:
			g.enter(g.lookup["f%02d"%n])
			await shot("fight%d"%n)
			for i in 59:g.fight.drive(1./30.,Vector2.UP*.59,Vector2.ZERO,{"attack":true},Vector2.INF)
			g.age=7.;g.guide_timer=0.
			await shot("fight%d-2"%n)
		g.push("pause")
		await shot("pause")
		g.action("guide")
		await shot("controls")
		g.resume_game()
		g.set_mode("failed")
		await shot("failed")
		for q in ["service_stair","watch","infirmary"]:
			g.enter(g.lookup[q])
			await shot(q)
	if subset in ["all","jobs"]:
		for id in g.JOB_ORDER:
			g.practice(id)
			await shot(id+"-brief")
			g.action("launch")
			if id=="roofs":
				for i in 90:g.job.demo_tick(1./30.);g.job.tick(1./30.)
			elif id in ["skiff","gondola"]:
				for i in 178:
					if id=="skiff":g.job.control(Vector2.ZERO,Vector2.ZERO,false,false,true)
					elif i%4==0:g.job.input(g.job.pilot())
					g.job.tick(1./30.)
			else:
				for i in 160:g.job.tick(1./30.)
			g.age=3.6
			await shot(id)
			g.menu()
	var file:=FileAccess.open(out+"/zones.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(stats))
	file.close()
	await process_frame
	g.purge()
	g.free()
	for i in 3:await RenderingServer.frame_post_draw
	quit()
