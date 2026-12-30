extends SceneTree
## Show major stage transitions repeatedly in the actual Compatibility backend.
## Compare a warmed menu before and after each cold load / full disposal.
var g
func _initialize():go.call_deferred()
func usage()->Array:
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)]
func draw():
	for j in 3:await RenderingServer.frame_post_draw
func go():
	var args:=Array(OS.get_cmdline_user_args())
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	root.add_child(g);g.capture=true;g.set_process(false)
	await draw()
	var history:=[]
	var mode="race" if args.has("race") else "title" if args.has("title") else ("sweep" if args.has("sweep") else "menu")
	g.shelf.prefs.quality=0 if args.has("low") else 1
	for i in 6:
		if mode=="sweep":
			g.run=g.Store.start(55)
			for b in ["failure","f00","habit","fidget","awake","lighter","grief","report","pocket"]:
				g.enter(g.lookup[b])
				await draw()
		elif mode=="race":
			g.practice("roofs")
			g.work()
			g.action("retry")
			g.work_command("jump")
			g.advance(.1)
			await draw()
			g.action("retry")
			g.enter(g.lookup.f00)
		elif mode=="menu":
			g.fresh()
			await draw()
		g.menu()
		if args.has("hide"):g.hud.visible=false
		await draw()
		print("cycle ",i," usage ",usage())
		history.append(usage())
	var healthy:bool=history.back()[1]==0 and history.back()[0]<=history[2][0] and history.back()[2]<=history[2][2]+4 and history.back()[3]<=history[2][3]+524288
	g.purge();g.free()
	await draw()
	print("residency ",mode," stable=",healthy," final ",usage())
	quit(0 if healthy else 1)
