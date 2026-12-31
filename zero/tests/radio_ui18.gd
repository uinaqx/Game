## Verify the real phone/save event chain, transcript and accessible cue layout.
## godot --headless --path game --script ../tests/radio_ui18.gd
extends SceneTree
const Radio=preload("res://front/radio.gd")
const Lines=preload("res://story/script18.gd")
var g
var n:=0
var fail:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,memo:String):
	n+=1
	if not ok:
		fail+=1
		printerr("FAIL ",memo)
func draw():
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func check_layout(ui)->void:
	var checked:=0
	var multipage:=0
	Radio._read()
	for mode in [[856.,1],[450.,1],[220.,2],[492.,1]]:
		for large in [false,true]:
			for id in Radio._valid:
				var original:=Lines.who(id)+"　"+Lines.text(id)
				var layout:Dictionary=ui._field_layout(original,mode[0],mode[1],large)
				if layout.pages.size()>1:multipage+=1
				var rebuilt:=""
				for lines:PackedStringArray in layout.pages:
					check(lines.size()<=mode[1],"line count "+id)
					var piece:="".join(lines)
					var t:=Lines.duration(id)*piece.length()/float(original.length())*(1.13 if large else 1.)
					check(t>=1.0,"reading time "+id)
					rebuilt+=piece
				check(rebuilt==original,"clipped "+id)
				checked+=1
	print(checked," layouts, ",multipage," split at a phrase boundary")

func run():
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.desktop=true
	g.skip_view=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.large=true
	g.shelf.prefs.quality=0
	g.shelf.prefs.difficulty=1
	check_layout(g.hud)
	g.run=g.Store.start(23)
	g.run.choice=1
	g.run.armed=true
	g.run.radio_log=["f14_second_01","f14_second_03"]
	g.enter(g.lookup.f16)
	var s=g.fight.sim
	check(g.mode=="fight" and s.index==16,"entered market")
	check(g.field_radio.archive_ids().has("f14_second_01"),"old recording persists")
	var r=g.field_radio
	s._finish_station()
	check(s.phone_active() and g.run.patrol.is_empty(),"no checkpoint before call")
	for i in 40:
		g.line_left=maxf(.0,g.line_left-.033)
		r.tick(g,s,.033)
	check(r._current_id=="f16_first_01","correct phone line")
	s._skip_phone()
	check(not s.phone_active() and g.run.patrol.get("task",0)==1,"checkpoint after skip")
	check("f16_first_06" in g.shelf.slot.radio_log and g.line_left<=.0,"all six recorded, no lingering line")
	check(g.shelf.good(g.shelf.slot),"saved patrol valid")
	check(g.shelf.read(g.shelf.dump()),"round trip through JSON")
	g.menu()
	g.resume()
	s=g.fight.sim
	r=g.field_radio
	check(not s.phone_active() and s.task==1,"resumed state")
	for i in 15:
		g.line_left=maxf(.0,g.line_left-.033)
		r.tick(g,s,.033)
	check(r._current_id=="f16_rest1_01","resume short cue")
	g.run.radio_log.append_array(["f17_second_01","f19_second_02"])
	g.enter(g.lookup.f04)
	g.back()
	check(g.mode=="pause","pause available outside team maps")
	g.action("channel")
	check(g.mode=="channel" and "f16_first_06" in g.field_radio.archive_ids(),"old area calls available")
	await draw()
	check(g.hud.pages>=2,"multiple pages")
	g.back()
	g.back()
	g.enter(g.lookup.awake)
	g.back()
	g.action("channel")
	await draw()
	check(g.fight==null and g.mode=="channel","transcript in solo film")
	g.back()
	g.back()
	g.purge()
	g.free()
	await process_frame
	print("Integration checks ",n," failures ",fail)
	quit(1 if fail else 0)
