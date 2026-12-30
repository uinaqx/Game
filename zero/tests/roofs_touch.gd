## Feed screen events through the title, training menu, sprint latch, joystick
## and jump control for the entire race. No warps, emulated key events or
## adjustments to the runner or the course. The right thumb can orbit while
## the left thumb corrects the direction of travel in camera space.
extends SceneTree
const Line = preload("line.gd")
class Fingers extends Line:
	var pressed:Dictionary={}
	func key(code:int,on:bool)->void:
		pressed[code]=on

var g
var screen:SubViewport
var fails:=0
var checks:=0
var seen:=0
var touches:=0
var pans:=0
var runs:=0
var frames:=0
var label:=""
var capture:=false
var folder:=""
func _initialize()->void:start.call_deferred()
func verify(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	if fails<15:printerr("FAILED ",label," ",why)
	fails+=1
func settle(file:="")->void:
	g.hud.queue_redraw()
	for i in 2:await process_frame
	if capture:
		await RenderingServer.frame_post_draw
		if file!="":screen.get_texture().get_image().save_jpg(folder+"/"+file+".jpg",.948)
func button(key:String)->Vector2:
	for zone in g.hud.zones:
		if zone[0]==key:return g.hud.origin+zone[1].get_center()*g.hud.ui_scale
	verify(false,"button not found "+key)
	return Vector2.ZERO
func touch(index:int,at:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.pressed=down
	e.position=at
	g._input(e)
	touches+=1
func swipe(index:int,from:Vector2,to:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=index
	e.position=to
	e.relative=to-from
	g._input(e)
func tap(id:String)->void:
	var center:=button(id)
	touch(2,center,true)
	touch(2,center,false)
func advance(dt:float)->void:
	frames+=1
	g.advance(dt)
func race(size:Vector2i,hz:int,spur:bool)->void:
	label="%dx%d %d Hz %s"%[size.x,size.y,hz,str(spur)]
	var prefix:="touch_%d_%d_"%[size.x,hz]
	g.menu()
	screen.size=size
	g.controls.touch=true
	g.controls.pad=false
	await settle()
	tap("library")
	await settle()
	tap("train_roofs")
	await settle()
	tap("launch")
	await settle()
	verify(g.mode=="work" and g.job_id=="roofs" and not g.coach,"manual start")
	if g.mode!="work":return
	var a=g.job
	var d:=1./float(hz)
	var scale:float=g.hud.ui_scale
	var left:Vector2=g.hud.origin+Vector2(125.,g.hud.h-(237. if g.hud.tall else 194.))*scale
	var look:Vector2=g.hud.origin+Vector2(.67*g.hud.w,.365*g.hud.h)*scale
	var jump:=button("jump")
	var tmp:=left
	for i in 5:
		var spot:Vector2=g.hud.origin+Vector2((.16+i*.17)*g.hud.w,g.hud.h*.432)*scale
		touch(8,spot,true);touch(8,spot,false)
		advance(d)
	verify(a.runner_pos==Vector3.ZERO and a.elapsed==0.,"taps on scenery move nothing")
	touch(0,left,true)
	tap("sprint")
	verify(g.controls.run_latch,"one tap sprint")
	touch(1,look,true)
	# Keep one finger on movement, one on camera and use a third for jumping.
	var input:=Fingers.new(g.controls,a,spur)
	var jumping:=false
	var orbit:=look
	var peak:=.0
	var jumps:=0
	var air_drags:=0
	var arrived:={}
	for tick in hz*72:
		if g.mode!="work":break
		if a.done:
			advance(d);continue
		input.step(d)
		var p:Dictionary=input.pressed
		var x:=float(p[KEY_D])-float(p[KEY_A])
		var z:=-float(p[KEY_W])
		var pan:=sin(1.807*a.elapsed)*.203
		var at:=look+Vector2(pan/.00638249,0.)*scale
		swipe(1,orbit,at)
		orbit=at
		pans+=1
		peak=maxf(peak,absf(a.yaw))
		var dir:=Vector2(x,z).normalized().rotated(a.yaw)
		var stick:=left+dir*66.*scale
		swipe(0,tmp,stick)
		tmp=stick
		if jumping!=bool(p[KEY_SPACE]):
			jumping=not jumping
			if jumping:jumps+=1
			touch(3,jump,jumping)
		advance(d)
		if not a.grounded and jumping and absf(dir.x)>.04:air_drags+=1
		if a.mistakes>0 or g.coach:break
		if a.grounded:arrived[a.checkpoint]=true
		if capture and tick in [int(hz*1.46),hz*10,hz*24]:await settle(prefix+str(tick))
	for j in [0,1,3]:touch(j,Vector2.ZERO,false)
	var pose:String=" deck %d at %s jumps %d"%[a.checkpoint,str(a.runner_pos),jumps]
	verify(g.mode=="result" and a.done and not g.helped and not g.coach and a.mistakes==0,"unassisted finish"+pose)
	verify(peak>.164 and air_drags>80,"continuous look and air steering"+pose)
	verify(a.player.jumps==jumps and jumps==(22 if spur else 24),"a tap for every launch"+pose)
	verify(arrived.has(8) and arrived.has(16) and arrived.has(25)==spur and arrived.has(26)==spur,"touch each hoist and take requested route"+pose)
	if g.mode=="result":
		verify(g.summary.lap.splits.size()==5 and g.summary.lap.route==(3 if spur else 0),"race card")
		verify(g.job.race.eligible(a.elapsed)==spur,"S+ route validated")
		await settle(prefix+"finish")
		verify(not g.controls.run_latch and g.controls.active.is_empty() and g.controls.fingers.is_empty(),"release all fingers")
		seen+=1
	runs+=1
	print(label," ",pose," time ",snappedf(a.elapsed,.01)," yaw ",snappedf(peak,.01))
func start()->void:
	var args:=OS.get_cmdline_user_args()
	capture=not args.is_empty() and DisplayServer.get_name()!="headless"
	if capture:
		folder=args[0];DirAccess.make_dir_recursive_absolute(folder)
	screen=SubViewport.new()
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	screen.disable_3d=not capture
	screen.size=Vector2i(320,568)
	root.add_child(screen)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true
	screen.add_child(g);g.set_process(false)
	g.shelf.prefs.quality=1 if capture else 0
	g.shelf.prefs.sound=false
	g.apply()
	var cases:=[[390,844,30,false],[844,390,45,true],[320,568,20,true],[667,375,24,false],[768,1024,60,true],[580,580,30,false]]
	if capture:cases=cases.slice(0,2)
	for row in cases:await race(Vector2i(row[0],row[1]),row[2],row[3])
	g.menu()
	verify(g.shelf.slot.is_empty(),"practice leaves the main slot empty")
	g.purge();g.free()
	screen.free()
	if capture:
		for i in 3:await RenderingServer.frame_post_draw
	print("Touch-only roofs ",seen," / ",runs," finished, ",touches," contacts, ",pans," camera drags, ",frames," frames, ",checks," checks, ",fails," failures")
	quit(int(fails>0))
