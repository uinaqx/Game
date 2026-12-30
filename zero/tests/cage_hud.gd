## godot --headless --path game --script ../tests/cage_hud.gd
## For rendered frames append -- <output directory> [touch|pad] [large] [reduced]
extends SceneTree
const Instruments=preload("res://crossing/gondola_panel.gd")

class Insets extends RefCounted:
	var left:=.0
	var right:=.0
	var top:=.04
	var bottom:=.05

class Monitor extends "res://ui/screen.gd":
	var labels:={}
	var errors:=[]
	var red_edges:=0
	var needle_x:=-INF
	func _draw()->void:
		labels.clear()
		errors.clear()
		red_edges=0
		needle_x=-INF
		super._draw()
	func note(s:String,x:float,y:float,px:int,side:int,bound:float,font:Font)->void:
		if s.is_empty():return
		var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if bound>0. and width>bound+.2:
			px=maxi(9,floori(px*bound/width))
			width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var r:=Rect2(x-width*(1.+side)*.5,y-px*.46,width,px*.92)
		if not Rect2(.0,.0,w,h).grow(1.).encloses(r):errors.append("outside "+s)
		if px<15:errors.append("tiny "+s)
		for prior in labels:
			if labels[prior].intersection(r).get_area()>1.:errors.append(s+" intersects "+prior)
		labels[s]=r
	func txt(s:String,x:float,y:float,px:int=20,c:Color=PAPER,side:int=-1,bound:float=.0,outline:int=0,display:bool=false)->void:
		super.txt(s,x,y,px,c,side,bound,outline,display)
		note(s,x,y,px,side,bound,Serif if display else Sans)
	func mono(s:String,x:float,y:float,px:=15,c:Color=WHITE,side:=-1,bound:=0.)->void:
		super.mono(s,x,y,px,c,side,bound)
		note(s,x,y,px,side,bound,Mono)
	func box(r:Rect2,c:Color,radius:float=0.)->void:
		super.box(r,c,radius)
		if g.mode=="work" and r.size.x>50. and r.size.y>23. and c.a>.5:
			errors.append("opaque panel "+str(r))

	func line(x:float,y:float,xx:float,yy:float,c:Color,width:float=1.)->void:
		super.line(x,y,xx,yy,c,width)
		if c==Instruments.BLADE and x==xx:needle_x=x
	func blend(r:Rect2,a:Color,b:Color,vertical:bool=true)->void:
		super.blend(r,a,b,vertical)
		if not vertical and r.size.y>=h and a.r>a.g:red_edges+=1

var game
var ui:Monitor
var view:Viewport
var args:=Array(OS.get_cmdline_user_args())
var output:=""
var errors:=0
var cases:=0
var checks:=0

func _initialize()->void:_run.call_deferred()

func verify(valid:bool,label:String)->void:
	checks+=1
	if valid:return
	errors+=1
	if errors<19:push_error(str(view.get_visible_rect().size)+" "+label)

func frame(label:String)->void:
	if output!="":
		await check_view(label)
		return
	var safe:=Insets.new()
	game.shelf.host=safe
	for size in [Vector2i(320,568),Vector2i(390,844),Vector2i(500,500),Vector2i(768,1024),Vector2i(844,390),Vector2i(1040,600),Vector2i(1280,720),Vector2i(2048,872)]:
		view.size=size
		safe.left=.072 if size.aspect()>1.4 else .0
		safe.right=.028 if size.aspect()>1.4 else .0
		for device in ["touch","pad","keys"]:
			game.controls.touch=device=="touch"
			game.controls.pad=device=="pad"
			game.shelf.prefs.large=device!="keys"
			game.job.reduced=device=="touch"
			await check_view(label)

func check_view(label:String)->void:
	var job=game.job
	game.job_clock=job.clock
	job.tick(.0)
	ui.queue_redraw()
	if output=="":
		await process_frame
		await process_frame
	else:await RenderingServer.frame_post_draw
	cases+=1
	for message in ui.errors:verify(false,label+" "+message)
	var ids:=[]
	for zone in ui.zones:
		var id:String=zone[0]
		var r:Rect2=zone[1]
		ids.append(id)
		verify(Rect2(.0,.0,ui.w,ui.h).grow(.1).encloses(r),label+" outside zone "+id)
		verify(ui.hit(r.get_center())==id,label+" blocked zone "+id)
		if id.begins_with("job_"):verify(minf(r.size.x,r.size.y)>=64.,label+" tiny "+id)
	verify("pause" in ids,label+" no pause")
	if game.mode=="work":
		verify(("job_lower" in ids)==job.ready_to_lower(),label+" manual lowering")
		verify("耐久" in ui.labels and "%d / %d"%[job.hp,job.max_hp] in ui.labels,label+" durability")
		verify(("糟了，他们看见我了！" in ui.labels)==job.spotted(),label+" discovery")
		verify(("火箭弹" in ui.labels)==job.in_flight,label+" stale or missing warning")
		if job.done:verify("breach" in ids,label+" no exit")
		if not job.done and (ui.mobile and not ui.pad or game.coach or game.guide_timer>0.):
			for key in ["hint","retry","coach"]:verify(key in ids,label+" no "+key)
		if label=="hint":verify(job.instruction() in ui.labels,"missing requested hint")
		if label=="coach":verify("示范中，操作即可接手" in ui.labels,"missing coach indicator")
		if label=="denied":verify("白线在外" in ui.labels,"no manual denial feedback")
		if label=="hit":
			verify("吊台中弹" in ui.labels,"missing damage text")
			verify(ui.red_edges==(0 if job.reduced else 2),"reduced flash")
		if label=="clear":
			var clear:=Rect2(ui.w*.5-98.,ui.h-205.,196.,135.)
			for text in ui.labels:verify(not clear.intersects(ui.labels[text]),"unnecessary evasion text "+text)
		if job.docking and not job.lowering:
			var mark:="黄线 ±19 cm"
			verify(mark in ui.labels and is_finite(ui.needle_x),label+" missing scale")
			if mark in ui.labels:
				var center:float=ui.labels[mark].get_center().x
				verify(signf(ui.needle_x-center)==signf(-job.side_delta),label+" wrong needle direction")
			verify(("可下放" in ui.labels)==job.ready_to_lower(),label+" premature descent cue")
			verify(("A" in ui.labels)==ui.pad,label+" gamepad prompt")
			verify(("空格" in ui.labels)==(not ui.pad and not ui.mobile),label+" key prompt")
	if output!="":
		verify(view.get_texture().get_image().save_jpg(output+"/"+label+".jpg",.97)==OK,"save "+label)
		print(label," ",ui.labels.keys())

func capture()->void:
	game.controls.touch="touch" in args
	game.controls.pad="pad" in args
	await frame("brief")
	game.action("launch")
	game.training=false
	var job=game.job
	for row in [["start",.62],["spotted",2.08],["locked",2.99],["hit",4.95],["move",6.45],["flight",7.34],["clear",8.87],["double",14.76],["approach",23.45],["dock",24.4]]:
		while job.clock<row[1] and not job.failed:
			if job.clock>5.:job.input(job.pilot(false))
			job.tick(1./45.)
		game.guide_timer=maxf(.0,5.9-job.clock)
		await frame(row[0])
		if output!="":continue
		if row[0]=="spotted":
			job.first_contact=false
			await frame("inherited")
			job.first_contact=true
		if row[0]=="double":
			game.coach=true
			await frame("coach")
			game.coach=false
		if row[0]=="dock":
			game.action("hint")
			await frame("hint")
			game.guide_timer=.0
	job.input("ok")
	await frame("denied")
	for i in 14:
		if absf(job.order-job.table.x)<=job.window():break
		job.input(job.pilot())
		job.tick(.1)
	await frame("settle")
	job.tick(1.5)
	await frame("ready")
	if output=="":
		var saved:float=job.side_delta
		for d:float in [-.19001,-.19,-.18999,.18999,.19,.19001]:
			job.side_delta=d
			var legal:bool=absf(d)<=job.window()
			verify(job.ready_to_lower()==legal,"physical tolerance "+str(d))
			verify((Instruments._reading(absf(d),job.window()).to_float()<=19.)==legal,"visible tolerance "+str(d))
			await check_view("edge "+str(d))
		job.side_delta=saved
	job.input("ok")
	job.tick(.72)
	await frame("lower")
	job.tick(2.)
	await frame("done")

func _run()->void:
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	if output=="":
		view=SubViewport.new()
		view.disable_3d=true
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		view.size=Vector2i(1280,720)
		root.add_child(view)
	else:view=root
	game=load("res://main.tscn").instantiate()
	game.capture=true
	game.shelf.testing=true
	view.add_child(game)
	game.set_process(false)
	game.sound.set_process(false)
	game.shelf.prefs.sound=false
	game.shelf.prefs.vibration=false
	game.shelf.prefs.large="large" in args
	game.shelf.prefs.reduced="reduced" in args
	game.shelf.prefs.quality=1 if output!="" else 0
	game.apply()
	var canvas=game.hud.get_parent()
	game.hud.free()
	ui=Monitor.new()
	ui.g=game
	game.hud=ui
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.practice("gondola")
	await capture()
	game.purge()
	game.free()
	if view!=root:view.free()
	print("Cage HUD  ",cases," frames, ",checks," checks, ",errors," failures")
	quit(int(errors>0))
