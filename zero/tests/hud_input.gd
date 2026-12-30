extends SceneTree
const Faces=preload("res://combat/range_targets.gd")
const DT:=1./60.
var g
var view:Viewport
var checks:=0
var errors:=0
var folder:=""
func inspect(ok:bool,key:String)->void:
	checks+=1
	if not ok:
		errors+=1
		print("FAILED ",key)
func redraw(mark:String="")->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	if mark!="" and folder!="":
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(folder+"/"+mark+".png")
func px(id:String)->Vector2:
	for z in g.hud.zones:
		if z[0]==id:return g.hud.origin+g.hud.ui_scale*z[1].get_center()
	inspect(false,id+" absent")
	return Vector2.ZERO
func key(code:Key)->void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	for on in [true,false]:
		ev.pressed=on
		g.controls.feed(ev)
func stick()->void:
	var ev:=InputEventJoypadButton.new()
	ev.device=0
	ev.button_index=JOY_BUTTON_LEFT_STICK
	for on in [true,false]:
		ev.pressed=on
		g.controls.feed(ev)
func finger(id:int,p:Vector2,down:bool)->void:
	var ev:=InputEventScreenTouch.new()
	ev.index=id
	ev.position=p
	ev.pressed=down
	g.controls.feed(ev)
func move(id:int,p:Vector2,delta:Vector2)->void:
	var ev:=InputEventScreenDrag.new()
	ev.index=id
	ev.position=p+delta
	# Include a deliberately bad first-drag delta from an embedded view.
	ev.relative=delta if id==0 else p+delta
	g.controls.feed(ev)
func mouse(delta:Vector2)->void:
	var ev:=InputEventMouseMotion.new()
	ev.position=view.get_visible_rect().get_center()
	ev.relative=delta
	g.controls.feed(ev)
func click(p:Vector2,button:MouseButton,on:bool)->void:
	var ev:=InputEventMouseButton.new()
	ev.button_index=button
	ev.position=p
	ev.pressed=on
	g.controls.feed(ev)
func step(n:int=1)->void:
	for i in n:g.advance(DT)
func _initialize()->void:run.call_deferred()
func run()->void:
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		view=root
	else:
		view=SubViewport.new()
		view.size=Vector2i(1280,720)
		view.disable_3d=true
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	view.add_child(g)
	g.set_process(false)
	g.controls.touch=false
	g.shelf.prefs.quality=1 if folder!="" else 0
	g.apply()
	g.practice_range()
	var st=g.fight
	var sim=st.sim
	step(4)
	await redraw("free")
	var initial:float=st.shoulder
	var eye:Vector3=g.cam.global_position
	key(KEY_C)
	inspect(st.shoulder==-initial,"C swaps side")
	step(28)
	inspect(g.cam.global_position.distance_to(eye)>.1,"position follows swap")
	await redraw("shoulder")
	stick()
	inspect(st.shoulder==initial,"LS swaps back")
	step(28)
	g.controls.pad=false
	g.controls.touch=false
	var target:Vector3=sim.foes[0].panel*Faces.HEAD_CENTER
	# Captured mouse motion only supplies a displacement. Steer the camera
	# toward the projected target, then click far from the sight.
	var centre:=view.get_visible_rect().get_center()
	for i in 12:
		var error:Vector2=g.cam.unproject_position(target)-centre
		mouse(error*(252./view.get_visible_rect().size.y))
		step()
	step()
	var projected:Vector2=g.cam.unproject_position(target)
	print("target ",projected," reticle ",st.reticle_px()," zone=",sim.aim_zone)
	inspect(st.reticle_px().distance_to(centre)<.01,"fixed centre reticle")
	inspect(projected.distance_to(centre)<2.,"relative input can centre a head")
	inspect(sim.manual_aim and sim.aim_zone=="head","head preview")
	await redraw("aim")
	click(Vector2(19,38),MOUSE_BUTTON_LEFT,true)
	step()
	click(Vector2(19,38),MOUSE_BUTTON_LEFT,false)
	inspect(sim.stats.shot>0 and sim.last_shot.zone=="head","shot uses centre ray")
	await redraw("hit")
	if folder=="":view.size=Vector2i(844,390)
	g.controls.pad=false
	g.controls.touch=true
	await redraw()
	var shoulder:=px("shoulder")
	finger(0,shoulder,true)
	finger(0,shoulder,false)
	inspect(st.shoulder==-initial,"thumb swaps")
	var aim:=px("aim")
	var fire:=px("attack")
	finger(0,aim,true)
	finger(1,fire,true)
	step(20)
	inspect(sim.aiming,"touch ADS")
	inspect(sim.stats.shot>=2,"touch held fires")
	var yaw:float=st.yaw
	var pitch:float=st.pitch
	move(1,fire,Vector2(22.,-3.))
	step()
	inspect(st.yaw<yaw-.0001 and absf(st.yaw-yaw)<.18,"trigger drag")
	inspect(st.pitch>pitch and st.pitch-pitch<.05,"multi-touch uses this finger's origin")
	yaw=st.yaw
	move(0,aim,Vector2(-18.,4.))
	step()
	inspect(absf(st.yaw-yaw)>.0001,"aim drag")
	await redraw("thumb")
	finger(1,fire,false)
	finger(0,aim,false)
	step(4)
	inspect(not sim.aiming and not g.controls.held().has("attack"),"finger release")
	var prev:int=sim.target
	var next:=px("target")
	finger(0,next,true)
	finger(0,next,false)
	inspect(prev!=sim.target,"thumb target cycling")
	var pause:=px("pause")
	finger(0,pause,true)
	finger(0,pause,false)
	inspect(g.mode=="pause","pause accessible")
	g.purge()
	g.free()
	if view!=root:view.free()
	print("HUD inputs ",checks," checks, ",errors," failures")
	quit(int(errors>0))
