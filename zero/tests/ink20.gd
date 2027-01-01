## Run with godot --headless --path game --script ../tests/ink20.gd.
## Give a screenshot directory after -- in a rendered run to inspect pages.
extends SceneTree
const Reader=preload("res://story/interlude.gd")
const Layout=preload("layout.gd")
const Controls=preload("res://ui/input.gd")
const Radio=preload("res://front/radio.gd")

class Director extends Node:
	var mode:="comic_read"
	var clock:=.0
	var capture:=true
	var controls=Controls.new()
	var shelf:={"host":Layout.Dummy.new(),"prefs":{"large":false,"reduced":false}}
	var pages20=Reader.new()
	var last:=""
	var hud
	func action(id:String)->void:
		last=id
		if id in ["next","prev"] and pages20.turn(self,1 if id=="next" else -1):last="end"

class Page extends Layout.Monitor:
	func _draw()->void:
		fit()
		words.clear()
		issues.clear()
		g.pages20.paint(self)

var g
var port:SubViewport
var errors:=0
var checks:=0
var displays:=0
var folder:=""
var _snap:=false

func _initialize()->void:_run.call_deferred()

func check(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	if errors<16:printerr("FAIL ",port.size," ",why)
	errors+=1

func _draw(label:String)->void:
	g.clock+=.25
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	displays+=1
	var hud=g.hud
	check(hud.issues.is_empty(),label+" glyphs/overlap "+str(hud.issues))
	var safe:=Rect2(.0,.0,hud.w,hud.h).grow(.5)
	for row in hud.zones:
		var r:Rect2=row[1]
		check(safe.encloses(r) and g.hud.hit(r.get_center())==row[0],label+" "+row[0])
	check(hud.confirm()=="next",label+" default")
	check(hud.hit(Vector2(hud.w-.09*hud.w,hud.h*.55))=="next",label+" right")
	if g.pages20.index>0:
		check(hud.hit(Vector2(hud.w*.1,hud.h*.52))=="prev",label+" left")
		if not hud.tall:
			var x:=minf(hud.w-49.,hud.frame.get_center().x+minf(hud.frame.size.x,hud.frame.size.y*16./9.)*.5-33.)
			check(hud.hit(Vector2(x-238.,hud.h-47.))=="prev",label+" arrow")
	if _snap and folder!="":
		var pic:=port.get_texture().get_image()
		check(pic.save_png(folder.path_join(label+".png"))==OK,"screenshot "+label)

func _tap(id:String)->void:
	for row in g.hud.zones:
		if row[0]!=id:continue
		var at:Vector2=g.hud.origin+g.hud.ui_scale*row[1].get_center()
		var e
		if g.controls.touch:
			e=InputEventScreenTouch.new()
		else:
			e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
		e.position=at
		e.pressed=true
		g.controls.feed(e)
		e.pressed=false
		g.controls.feed(e)
		return
	check(false,"button missing "+id)

func _routes()->void:
	var watched:={}
	var old_ids:={}
	var script:={}
	var seq=Reader.ROUTES
	var reader=g.pages20
	check(not reader.begin(g,"title","f20"),"practice")
	check(not reader.begin(g,"f14","f15"),"wrong destination")
	for from:String in seq:
		var row:Dictionary=seq[from]
		reader.prefetch(from)
		for n in 2800:
			reader.prefetch(from)
			if reader._pending.is_empty():break
			await process_frame
		check(reader._pending.is_empty() and reader._bad.is_empty(),"fetch "+from)
		check(reader.begin(g,from,row.dest),"begin "+from)
		check(reader.source==from and reader.dest==row.dest and reader.index==0,"cut IDs")
		check(not reader.turn(g,-1) and reader.index==0,"clamp")
		for i in reader.count():
			var key:String=row.pages[i]
			check(not watched.has(key),"duplicate "+key)
			watched[key]=true
			check(reader.index==i and reader._key()==key,"index "+key)
			await _draw(key+"-wide")
			var art:Texture2D=reader._images.get(key)
			check(art!=null and art.get_width()>1200 and absf(art.get_size().aspect()-16./9.)<.015,"art "+key)
			for id in reader.current_ids():
				var entry:Dictionary=Reader.line(id)
				check(not entry.text.is_empty() and entry.seconds>1. and not entry.who.is_empty(),"script "+id)
				if id.begins_with("panel_"):
					script[id]=true
					check(not reader.consumed.has(id),"private "+id)
				else:
					old_ids[id]=true
					check(reader.consumed.has(id) and Radio.valid_id(id),"handoff "+id)
			if i==0:
				var read:Array=reader.consumed.duplicate()
				_tap("skip")
				check(g.last=="skip" and reader.consumed==read,"skip")
				if from=="inspection":check(read==["f14_opening_01","f14_opening_02"],"partial")
			if i>0:
				var consumed:Array=reader.consumed.duplicate()
				_tap("prev")
				check(reader.index==i-1 and reader.consumed==consumed,"back")
				await _draw(key+"-back")
				_tap("next")
				check(reader.index==i and reader.consumed==consumed,"no duplicate lines")
				await _draw(key+"-again")
			_tap("next")
			check(g.last==("end" if i==row.pages.size()-1 else "next"),"continue "+key)
		reader.clear()
		check(reader.count()==0 and reader.current_ids().is_empty() and reader.consumed.is_empty() and reader._images.is_empty(),"release")
	check(watched.size()==14 and watched.size()==Reader.LEAVES.size(),"all pages")
	check(old_ids.size()==11 and script.size()==Reader.EXTRAS.size(),"transcript coverage")

func _fast_skip()->void:
	var reader=g.pages20
	for from in ["inspection","f14","mirrors"]:
		reader.prefetch(from)
		check(reader.begin(g,from,Reader.ROUTES[from].dest),"rapid skip")
		reader.clear()
	# No active game or rendering loop should be required to release a
	# queued page after returning to the title.
	for i in 3600:
		if reader._pending.is_empty():break
		await process_frame
	check(reader._pending.is_empty() and reader._images.is_empty(),"idle release")
	reader._bad["rally"]=true
	check(reader.begin(g,"f18","f21"),"fallback")
	await _draw("text-only")
	check(not reader.current_ids().is_empty() and reader.turn(g,1),"fallback text")
	reader.clear()
	reader._bad.clear()

func _view(size:Vector2i,mobile:bool,pad:bool,large:bool)->void:
	port.size=size
	g.controls.touch=mobile
	g.controls.pad=pad
	g.shelf.prefs.large=large
	g.shelf.prefs.reduced=large
	g.shelf.host.top=.044 if mobile else .0
	g.shelf.host.bottom=.048 if mobile else .0
	g.shelf.host.left=.053 if mobile and size.aspect()>1.4 else .0
	g.shelf.host.right=g.shelf.host.left
	var reader=g.pages20
	for from in Reader.ROUTES:
		reader.begin(g,from,Reader.ROUTES[from].dest)
		for k in 1600:
			reader._poll()
			if reader._pending.is_empty():break
			await process_frame
		for key in Reader.ROUTES[from].pages:
			reader.preparing=true
			reader.confirmed=reader.index==1
			reader.fraction=.64
			g.controls.pad=pad
			await _draw(key+"-%dx%d"%[size.x,size.y])
			if reader.index>0:
				_tap("prev")
				check(g.last=="prev" and reader.index==0,"touch previous")
				await _draw(key+"-prev")
			_tap("next")
		reader.clear()

func _run()->void:
	var args:=Array(OS.get_cmdline_user_args())
	if not args.is_empty() and DisplayServer.get_name()!="headless":folder=args[0]
	port=SubViewport.new()
	port.disable_3d=true
	port.gui_disable_input=true
	port.size=Vector2i(1280,720)
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	g=Director.new()
	port.add_child(g)
	g.controls.g=g
	g.hud=Page.new()
	g.hud.collect=true
	g.hud.g=g
	g.add_child(g.hud)
	g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _fast_skip()
	_snap=true
	await _routes()
	await _view(Vector2i(390,844),true,false,true)
	await _view(Vector2i(844,390),true,false,false)
	await _view(Vector2i(1024,768),false,true,true)
	_snap=false
	await _view(Vector2i(360,568),true,false,true)
	await _view(Vector2i(1706,700),false,true,true)
	await _view(Vector2i(800,800),true,false,false)
	g.pages20.clear()
	g.controls.g=null
	g.hud.g=null
	port.free()
	print("Interlude ",checks," checks, ",displays," frames, ",errors," failures")
	quit(0 if errors==0 else 1)
