## Directional focus on grids, mixed-width rows and destructive confirmations.
extends SceneTree
var g
var frame:SubViewport
var failures:=0
var checks:=0
var which:=""
func _initialize()->void:begin.call_deferred()
func test(ok:bool,key:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<21:printerr("FAILED ",which," ",key," focus=",g.hud.focused," mode=",g.mode)
func paint()->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func tap(code:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.pressed=down
		g._input(e)
func focus(name0:String)->void:test(g.hud.confirm()==name0,name0)
func connected(label:String)->void:
	var todo:=[g.hud.confirm()]
	var reached:={}
	while not todo.is_empty():
		var key:String=todo.pop_back()
		if reached.has(key):continue
		reached[key]=true
		for code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
			g.hud.focused=key
			tap(code)
			if not reached.has(g.hud.focused):todo.append(g.hud.focused)
	for zone in g.hud.zones:
		test(reached.has(zone[0]),"unreachable "+label+" "+zone[0])
	g.hud.focused=""
	g.hud.using_keys=false
func grid(dims:Vector2i,active:bool,pad:bool)->void:
	which=str(dims)+" "+str(active)+" "+str(pad)
	frame.size=dims
	g.menu()
	g.shelf.watched=true;g.shelf.seen=g.cuts.size()-1
	g.shelf.slot=g.Store.start(44)
	g.shelf.slot.at=0 if active else g.shelf.seen
	var keep:Dictionary=g.shelf.slot.duplicate(true)
	g.controls.touch=false;g.controls.pad=pad
	await paint()
	connected("title")
	focus("start")
	tap(KEY_DOWN);focus("library")
	tap(KEY_RIGHT);focus("guide")
	tap(KEY_LEFT);focus("library")
	tap(KEY_DOWN);focus("chapters")
	tap(KEY_RIGHT);focus("new" if active else "view")
	tap(KEY_LEFT);focus("chapters")
	tap(KEY_ENTER);await paint()
	test(g.mode=="library" and g.tab==1,"chapters page")
	if g.mode!="library":return
	connected("chapters")
	focus("theatre")
	tap(KEY_ENTER);await paint()
	test(g.mode=="film" and g.theatre and g.automatic(),"screening started")
	if not g.theatre:return
	tap(KEY_F);await paint()
	focus("back")
	tap(KEY_RIGHT);focus("accept")
	tap(KEY_LEFT);focus("back")
	tap(KEY_ENTER);await paint()
	test(g.mode=="film" and g.theatre,"cancel skip")
	test(g.shelf.slot==keep,"no changes to slot")
	g.menu();await paint()
	tap(KEY_DOWN);tap(KEY_ENTER);await paint()
	connected("practice")
	focus("tutorial")
	tap(KEY_DOWN);focus("train_roofs")
	test(g.mode=="library" and g.tab==0,"practice access")
	g.menu();await paint()
	g.push("settings");await paint()
	connected("settings");g.pop();await paint()
	g.ask("reset");await paint()
	focus("back")
	tap(KEY_ENTER)
	test(g.mode=="menu" and g.shelf.slot==keep,"cancel restart")
func begin():
	frame=SubViewport.new()
	frame.size=Vector2i(1280,720)
	frame.disable_3d=true
	frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(frame)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true
	frame.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.sound=false
	g.apply()
	for size in [Vector2i(752,423),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(390,844),Vector2i(320,568),Vector2i(844,390),Vector2i(1024,768),Vector2i(480,480),Vector2i(3440,1440)]:
		for active in [false,true]:await grid(size,active,not active)
	g.purge();g.free()
	frame.free()
	print("Navigation ",checks," checks ",failures," failures")
	quit(int(failures>0))
