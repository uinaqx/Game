## Stress test with the GL backend. Alternate all four presets and
## compare a return to the menu with the same previous scene and tier.
## Pass -- coast to restrict to 1.9 or -- nine for all nine fields.
## Test the cold cycle too. Shared LOD resources may be populated on the
## first use of a higher preset. Compare two full sweeps after all four
## presets have been seen and check every return for orphaned nodes.
## godot --path game --resolution 608x342 --script ../tests/team_residency.gd
extends SceneTree
var g
var okay:=true
var cycles:=[]
func _initialize():go.call_deferred()
func usage()->Array:
	return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)]
func draw():
	for j in 2:await RenderingServer.frame_post_draw
func join():
	for press in [true,false]:
		var evt=InputEventJoypadButton.new()
		evt.device=7;evt.button_index=JOY_BUTTON_BACK;evt.pressed=press
		g._input(evt)
func go():
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.desktop=true
	root.add_child(g);g.set_process(false)
	g.shelf.prefs.quality=1
	g.apply()
	g.menu();await draw()
	var cam=g.cam
	var origin:Node=cam.get_parent()
	var normal_mask:int=cam.cull_mask
	var base=usage()
	print("BASE ",base)
	var cmd:=OS.get_cmdline_user_args()
	var sites:Array=range(14,20)
	if "coast" in cmd:sites=[20,21,22]
	if "nine" in cmd:sites=preload("res://front/routes.gd").ORDER
	var rounds:=12
	for n in rounds:
		var peak:=0
		for i:int in sites:
			g.shelf.prefs.quality=[0,2,3,1][(i+n)%4]
			g.apply()
			g.practice_fight(i)
			if g.mode!="fight" or g.duo.active:
				print("BAD load ",i," ",g.mode)
				okay=false
			for j in 2:g.advance(1./30.)
			await draw()
			var start:=usage()
			join()
			if not g.duo.active or not root.disable_3d:print("FAIL: duo mode ",i);okay=false
			for j in 3:g.advance(1./30.)
			await draw()
			var pair:=usage()
			peak=maxi(peak,pair[3]+pair[4])
			if i%2==0:g._pad_change(7,false)
			else:join()
			if g.duo.active or root.disable_3d or cam.get_parent()!=origin or cam.cull_mask!=normal_mask:print("FAIL: view state ",i," ",g.duo.active," ",root.disable_3d," ",cam.get_parent()==origin," ",cam.cull_mask," / ",normal_mask);okay=false
			for j in 2:g.advance(1./30.)
			join()
			await draw()
			print("round ",n," field ",i," q",g.shelf.prefs.quality," one ",start," pair ",pair)
			g.menu()
			if root.disable_3d or cam.get_parent()!=origin or cam.cull_mask!=normal_mask:print("FAIL: view state ",i," ",g.duo.active," ",root.disable_3d," ",cam.get_parent()==origin," ",cam.cull_mask," / ",normal_mask);okay=false
			await draw()
		g.shelf.prefs.quality=1
		g.apply()
		await draw()
		var stop:=usage()
		if n>=4 and cycles[n-4][3]==stop[3] and cycles[n-4][4]!=stop[4]:print("BUFFER change ",n," ",stop[4]-cycles[n-4][4])
		print("ROUND ",n," RETURN ",stop," MAX ",peak)
		cycles.append(stop)
	for c in cycles:
		if c[1]>0:okay=false
	# Compare returns following the same last-rendered geometry tier.
	for n in range(4,rounds):
		for i in [0,2,3,4]:
			var delta:int=cycles[n][i]-cycles[n-4][i]
			# Track nodes and resources from the very first return.
			# The two caches are compared across all warmed tiers.
			if n<8 and i>=3:continue
			if delta>int([0,0,4,524288,524288][i]):
				print("FAIL: drift ",n," metric ",i," ",delta)
				okay=false
	g.purge();g.free();await draw()
	print("LONG_SQUAD ",rounds*sites.size()," scenes, ",rounds*sites.size()*2," view pairs. Stable ",okay," exit ",usage())
	quit(0 if okay else 1)
