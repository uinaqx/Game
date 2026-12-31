extends SceneTree
var g
var out:=""
var captured:=false
var count:=0
var failures:=0
var bounds:=[]
func _initialize():start.call_deferred()
func verify(ok:bool,reason:String)->void:
	count+=1
	if ok:return
	failures+=1
	printerr("FAIL ",reason)
func frame(name:String)->void:
	if not captured:return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"/"+name+".jpg",.945)
func start()->void:
	var args:=OS.get_cmdline_user_args()
	captured=not args.is_empty() and DisplayServer.get_name()!="headless"
	if captured:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.controls.touch=root.size.aspect()<1.22
	g.shelf.prefs.quality=0 if "low" in args else 1
	g.shelf.prefs.large=true
	g.apply()
	g.run.choice=0
	g.enter(g.lookup.cache)
	var used:={}
	for page in 7:
		g.open_file(page)
		var doc=g.entry()
		used[doc.id]=true
		var fields:Array=[doc.excerpt]
		for row in doc.lines:fields.append(row.text)
		for j in fields.size():
			var caption:String=fields[j]
			var parts:PackedStringArray=g.hud._caption_layout(caption,534. if j==0 else 468.,23 if j==0 else 22)
			verify(parts.size() in ([1,2,3,4] if j==0 else [1,2]) and "".join(parts)==caption,doc.id+" transcript complete")
			verify(parts.size()==1 or parts[-1].length()>2,doc.id+" no isolated punctuation")
			for part in range(1,parts.size()):
				verify(parts[part][0] not in "”’，。？！…—",doc.id+" punctuation detached")
		var letters:=0
		for caption in fields:letters+=caption.length()
		verify(g.rec_total>letters/6.5,doc.id+" first-person excerpt reading time")
		if g.sound.takes.is_empty():
			verify(not g.archive._personal and g.sound.reading.is_empty(),doc.id+" subtitle only")
			if doc.id=="raw":
				var open:=.0
				for idx in 14:open=maxf(open,g.archive._performance.sample(.1+idx*.159).x)
				verify(open>.02,"archived guard still speaks visually")
		verify(g.archive.key==doc.id,"document")
		verify(g.run.page==page,"progress")
		var t:=float(g.rec_total)*.83
		g.advance(t)
		var pair:bool=doc.id in ["lock","return"]
		verify(g.archive.index==1,"second view")
		verify(g.cam.global_position.is_finite(),"finite")
		await frame(doc.id+"-b")
		if doc.id=="lock":
			verify(g.film.stage.doctor.visible and not g.film.stage.heavy.visible and g.film.stage.lighter.visible,"true hand")
			verify(not g.film.stage.box.visible and g.film.stage.doctor.stain==0.,"before impact")
		g.action("swap")
		verify(g.archive.index==0,"first view")
		await frame(doc.id+"-a")
		if doc.id=="lock":verify(g.film.stage.heavy.visible and not g.film.stage.doctor.visible and g.film.stage.box.visible,"optic view")
		g.action("inspect")
		verify(g.archive.expanded and g.sound.stopped,"inspect pauses")
		var at:float=g.rec_time
		g.advance(1.45)
		verify(g.rec_time==at,"frozen")
		g.action("next")
		verify(g.archive.index==1 and g.rec_page==page,"frame compare")
		if pair:
			await frame(doc.id+"-large")
			var xf:Transform3D=g.cam.transform
			g.action("swap")
			if doc.id=="return":verify(g.cam.transform.is_equal_approx(xf),"same duct")
			await frame(doc.id+"-other")
		g.push("pause");g.pop()
		verify(g.sound.stopped and g.archive.expanded,"suspension")
		g.back()
		verify(not g.sound.stopped and g.mode=="logs" and not g.archive.expanded,"exit")
		g.push("pause")
		g.action("settings")
		g._set_pref("reduced")
		g._set_pref("reduced")
		g.resume_game()
		verify(g.mode=="logs" and g.archive.key==doc.id,"rebuild")
	verify(used.size()==7,"order")
	g.action("next")
	verify(g.beat.id=="grief","return")
	g.purge()
	g.free()
	if captured:
		for i in 3:await RenderingServer.frame_post_draw
	print("Archive checks ",count," failures ",failures)
	quit(int(failures>0))
