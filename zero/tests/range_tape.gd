extends SceneTree
const Tape=preload("trigger.gd")
func _initialize():run.call_deferred()
func run()->void:
	var view:=SubViewport.new()
	view.size=Vector2i(1920,1080)
	view.disable_3d=true
	root.add_child(view)
	var g=load("res://main.tscn").instantiate()
	g.capture=true
	g.shelf.testing=true
	view.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	g.controls.touch=false
	g.apply()
	var tape:=Tape.new(g)
	for i in Tape.DURATION:tape.play(i)
	var ok:=tape.finish()
	g.purge()
	g.free()
	view.free()
	quit(0 if ok else 1)
