## Full input layer, reprising a stage, visual changes mid-jump, pausing,
## focus loss, save isolation, chapter limits, a return from backup.
extends SceneTree
const Store=preload("res://story/storage.gd")
const DT=1./60.
var g
var faults:=0
var count:=0
var device:SubViewport
var current:=""
var presses:=0
var capture:=false
func _initialize()->void:start.call_deferred()
func verify(ok:bool,note:String)->void:
	count+=1
	if not ok:
		if faults<24:printerr("FAILED ",current," ",note," mode=",g.mode)
		faults+=1
func settle():
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	if capture:await RenderingServer.frame_post_draw
func key(n:int,down:=true)->void:
	var e=InputEventKey.new()
	e.physical_keycode=n
	e.pressed=down
	g.controls.feed(e)
	if down:presses+=1
func press(n:int)->void:
	key(n);key(n,false)
func mouse(at:Vector2,b:int,down:bool)->void:
	var e=InputEventMouseButton.new()
	e.button_index=b;e.pressed=down;e.position=at
	g.controls.feed(e)
	if down:presses+=1
func finger(at:Vector2,id:int,down:bool)->void:
	var e=InputEventScreenTouch.new()
	e.index=id;e.pressed=down;e.position=at
	g.controls.feed(e)
	if down:presses+=1
func swipe(from:Vector2,to:Vector2,id:int)->void:
	var e=InputEventScreenDrag.new()
	e.index=id;e.position=to;e.relative=to-from
	g.controls.feed(e)
func button(name0:String)->Vector2:
	for z in g.hud.zones:
		if z[0]==name0:return g.hud.origin+z[1].get_center()*g.hud.ui_scale
	verify(false,"missing "+name0)
	return Vector2.ONE
func joy(b:int)->void:
	var e=InputEventJoypadButton.new()
	e.button_index=b
	for on in [true,false]:
		e.pressed=on
		g.controls.feed(e)
	presses+=1
func time(n:int)->void:
	for i in n:g.advance(DT)
func start()->void:
	capture=DisplayServer.get_name()!="headless"
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	device=SubViewport.new()
	device.size=Vector2i(880,495)
	device.disable_3d=not capture
	device.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(device)
	device.add_child(g)
	g.set_process(false)
	g.controls.touch=false
	g.shelf.prefs.quality=0
	g.apply()
	await settle()
	current="navigation"
	press(KEY_ENTER)
	verify(g.tutorial!=null and g.mode=="fight","interactive training")
	if not preload("tutorial_driver18.gd").walk(g):
		verify(false,"induction")
		quit(1)
		return
	verify(g.mode=="film" and g.beat.id=="failure","start")
	time(31)
	press(KEY_A)
	verify(not g.shelf.prefs.auto,"stop auto")
	time(295)
	verify(g.film.waiting,"manual wait")
	var t:float=g.film.elapsed
	time(14)
	verify(t==g.film.elapsed,"hold")
	press(KEY_SPACE)
	verify(g.film.current==1 and not g.film.waiting,"manual move")
	press(KEY_A)
	press(KEY_ESCAPE)
	verify(g.mode=="pause" and g.sound.stopped,"pause")
	await settle()
	var at:=button("settings")
	mouse(at,MOUSE_BUTTON_LEFT,true);mouse(at,MOUSE_BUTTON_LEFT,false)
	verify(g.mode=="settings","settings")
	g.action("pref_large")
	g.action("pref_quality")
	press(KEY_ESCAPE);press(KEY_ESCAPE)
	verify(g.shelf.prefs.large and g.shelf.prefs.quality==1 and g.mode=="film" and not g.sound.stopped,"overlay unwind")
	press(KEY_F);await settle()
	press(KEY_ENTER)
	verify(g.mode=="film","skip cancel default")
	press(KEY_F);await settle()
	press(KEY_RIGHT);press(KEY_ENTER)
	verify(g.mode=="fight" and g.run.at==1,"skip on confirm")
	if g.mode!="fight":g.enter(1)
	current="combat"
	var p:Vector3=g.fight.sim.player.pos
	key(KEY_W)
	time(8)
	press(KEY_M)
	time(10)
	verify(not g.shelf.prefs.sound and g.controls.movement()==Vector2.UP,"mute retains input")
	verify(p.distance_to(g.fight.sim.player.pos)>.48,"camera movement")
	press(KEY_M);key(KEY_W,false)
	press(KEY_TAB)
	verify(g.mode=="fight" and not g.run.has("perks"),"no loadout overlay")
	press(KEY_TAB)
	joy(JOY_BUTTON_LEFT_SHOULDER)
	time(1)
	verify(g.fight.sim.parry_left>0.,"pad guard")
	var slot:Dictionary=g.shelf.slot.duplicate(true)
	g.menu()
	g.practice_fight(10)
	verify(g.training and not g.screening,"training")
	time(6)
	var sim=g.fight.sim
	key(KEY_J);time(13);key(KEY_J,false)
	verify(sim.player.ammo<sim.player.capacity,"rifle")
	press(KEY_X);time(20)
	verify(sim.player.hand=="sniper" and sim.player.ammo==5,"X selects sniper")
	press(KEY_7);time(20)
	verify(sim.player.hand=="sniper" and sim.player.ammo==5,"slot 7 cannot bypass the two primaries")
	press(KEY_X);time(20)
	verify(sim.player.hand=="pistol" and sim.player.ammo==12,"X wraps to sidearm")
	press(KEY_V);time(12)
	verify(sim.player.hand=="knife","V draws knife")
	var hp:float=sim.player.hp
	g.push("pause")
	g.action("settings")
	for i in 3:
		g.action("pref_quality");await settle()
		verify(g.fight.tier==g.shelf.prefs.quality and g.fight.scene.quality==g.shelf.prefs.quality,"battle tier")
		verify(sim.player.hp==hp and sim.player.hand=="knife","keep weapon and life")
	g.resume_game()
	g.menu()
	g.controls.touch=false
	g.controls.pad=false
	current="roofs"
	g.practice("roofs")
	g.action("launch")
	await settle()
	var a=g.job
	mouse(Vector2(751,206),MOUSE_BUTTON_LEFT,true)
	time(15)
	mouse(Vector2(751,206),MOUSE_BUTTON_LEFT,false)
	verify(not a.grounded and a.runner_pos.y>1. and absf(a.runner_pos.x)+absf(a.runner_pos.z)<.0001,"mouse jumps in place")
	time(62)
	verify(a.grounded and a.runner_pos.length()<.0001,"no automatic movement")
	finger(Vector2(512,255),2,true);finger(Vector2(512,255),2,false)
	time(24)
	verify(a.runner_pos.length()<.0001,"tap in world never picks a landing")
	g.action("retry")
	a=g.job
	for dims in [Vector2i(390,844),Vector2i(844,390),Vector2i(600,600),Vector2i(320,568)]:
		device.size=dims
		await settle()
		var y:float=g.hud.h-(237. if g.hud.tall else 194.)
		var center:Vector2=Vector2(125.,y)*g.hud.ui_scale
		finger(center,0,true)
		swipe(center,center+Vector2(14.,-67.)*g.hud.ui_scale,0)
		var sprint:=button("sprint")
		var up:=button("jump")
		finger(sprint,1,true);finger(sprint,1,false)
		time(14)
		finger(up,2,true)
		time(11)
		verify(a.runner_pos.x>.26 and a.velocity.z< -7.3 and not a.grounded,"sprint diagonally "+str(dims))
		var right:Vector2=Vector2(g.hud.w*.68,g.hud.h*.37)*g.hud.ui_scale
		finger(right,3,true)
		swipe(right,right+Vector2(25.,-7.),3)
		swipe(center,center+Vector2(-66.,-9.)*g.hud.ui_scale,0)
		time(10)
		verify(a.velocity.x<0 and a.yaw<0. and a.runner_pos.y>1.2,"air steering and camera")
		var loc:Vector3=a.runner_pos
		var momentum:Vector3=a.velocity
		var mark:float=a.elapsed
		g.capture=false
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		g.capture=true
		verify(g.mode=="pause" and g.controls.fingers.is_empty() and not g.controls.run_latch,"blur")
		time(12)
		g.action("settings")
		g.action("pref_quality");await settle()
		verify(g.job==a and a.quality==g.shelf.prefs.quality,"redraw live course")
		verify(a.runner_pos==loc and a.velocity==momentum and a.elapsed==mark,"position time velocity intact")
		g.resume_game()
		time(14)
		verify(a.elapsed>mark and not g.coach,"resume after focus")
		g.action("retry")
		a=g.job
		verify(a.grounded and a.runner_pos==Vector3.ZERO and a.elapsed==0.,"fresh timed retry")
	g.menu()
	current="dock"
	for code in ["skiff","gondola"]:
		g.practice(code)
		g.action("launch")
		press(KEY_SPACE if code=="skiff" else KEY_D)
		time(102)
		var at_before:float=g.job.course if code=="skiff" else g.job.cart
		var before:float=g.job_clock
		g.back();g.action("settings")
		for i in 3:
			g.action("pref_quality");await settle()
			var q:int=g.job.view._quality if code=="skiff" else g.job.quality
			verify(q==g.shelf.prefs.quality,"detail "+code)
		g.resume_game()
		var same:float=g.job.course if code=="skiff" else g.job.cart
		verify(at_before==same and g.job_clock==before,"exact position "+code)
		time(15)
		g.menu()
	verify(g.shelf.slot==slot,"no practice overwrites")
	current="chapter limits"
	g._replay(g.lookup.cache)
	verify(g.mode=="menu","hidden before progress")
	g._replay(0)
	g.enter(3)
	verify(g.mode=="library" and g.tab==1,"cannot preview unseen")
	g.menu()
	g.shelf.seen=g.cuts.size()-1
	g._replay(g.lookup.trigger)
	var o:float=g.film.elapsed
	time(11);press(KEY_ENTER)
	verify(g.film.elapsed>o and g.film.elapsed<.2 and g.film.next_sound==1,"fixed shot before .2")
	time(1)
	verify(absf(g.film.elapsed-.2)<.0003 and g.film.next_sound==2,".2 s shot")
	time(127)
	verify(g.beat.id=="clear","emp shot")
	g.menu()
	g._replay(g.lookup.cache)
	g.action("inspect")
	g.action("swap")
	press(KEY_ESCAPE)
	verify(g.mode=="logs" and not g.archive.expanded,"close viewer")
	g.menu()
	verify(g.shelf.slot==slot,"no replays overwrite")
	current="cloud"
	var cloud:=JSON.stringify(slot)
	var old:Dictionary=g.shelf.slot.duplicate(true)
	g.restore_slot=g.shelf.restore(cloud)
	verify(JSON.stringify(g.restore_slot)==cloud,"restore format")
	g.ask("cloud");g.back()
	verify(g.shelf.slot==old,"cancel")
	g.shelf.slot={}
	g.ask("cloud");g.action("accept")
	verify(JSON.stringify(g.shelf.slot)==cloud,"commit")
	for code in ["{}","{\"version\":2}","null","[]",JSON.stringify(slot.merged({"deck":90},true)),JSON.stringify(slot.merged({"weapon":"xyz"},true)),JSON.stringify(slot.merged({"elapsed":-2.},true))]:
		verify(g.shelf.restore(code).is_empty(),"bad save")
	var legacy:=slot.merged({"version":2,"at":3,"perks":{"mag":1}},true)
	for key_name in ["cleared","armed","weapon","pier"]:legacy.erase(key_name)
	var migrated:Dictionary=g.shelf.restore(JSON.stringify(legacy))
	verify(not migrated.is_empty() and migrated.version==6 and not migrated.has("perks") and migrated.at==g.lookup.holdfire and migrated.armed,"legacy draft resumes at next scene")
	legacy.choice=1
	for pair in [[14,"service_stair"],[36,"infirmary"],[37,"skiff"],[72,"cache"],[86,"credits"]]:
		legacy.at=pair[0]
		legacy.stage=4 if pair[1]=="skiff" else 0
		legacy.lap=45. if pair[1]=="skiff" else 0.
		var saved:=Store.new()
		saved.testing=true
		saved.cuts=g.cuts
		verify(saved.read(JSON.stringify({"story":"0.2","seen":legacy.at,"run":legacy})),"legacy local save")
		verify(saved.seen==g.lookup[pair[1]] and saved.slot.at==saved.seen and saved.slot.choice==1,"legacy stage "+pair[1])
		if pair[1]=="skiff":verify(saved.slot.stage==2 and saved.slot.lap==0.,"legacy boat restarts in steering section")
	g.shelf.slot=old
	g.resume()
	verify(g.mode=="fight","continue still works")
	g.purge()
	g.free()
	device.free()
	if capture:
		for i in 3:await RenderingServer.frame_post_draw
	print("Flow ",count," checks ",presses," input presses ",faults," failures")
	quit(1 if faults else 0)
