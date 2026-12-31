## Replacing a preload as the player quits or changes chapter cannot join
## any engine resource load on the presentation thread.
extends SceneTree
var g
var checks:=0
var failures:=0
func verify(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<8:printerr("FAIL ",note)

func _initialize()->void:run.call_deferred()
func run()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.run=g.Store.start(9173)
	g.run.armed=true
	g.shelf.prefs.quality=0
	g._load_override=true
	var first:int=g.get_child_count()
	for i in 3:
		for site in ["roofs","f17","f21","overwatch","f22","skiff","f06","gondola","inspection","f14","f03"]:
			var key:int=g.Store.LINKS.get(site,-1)
			if site=="roofs":key=g.Transfer.Foyer.STAIRS
			if site=="skiff":key=g.Transfer.Foyer.PIER
			g.transfer._plan(g,site,key)
			var ticket=weakref(g.transfer.forecast_room)
			if site in g.Transfer.Foyer.JOBS:
				verify(g.transfer.forecast_room._room_worker==null,"no script-loading thread "+site)
			for n in [0,1,5][i]:
				g.transfer._step_ahead(g)
				await process_frame
			g.transfer.reset_forecast()
			verify(ticket.get_ref()==null and g.get_child_count()==first,"cancelled "+site)
	g.free()
	for i in 4:await process_frame
	print("Cancellation ",checks," checks ",failures," failures")
	quit(int(failures>0))
