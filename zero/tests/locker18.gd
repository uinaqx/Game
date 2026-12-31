## Real director and input events. The optional output folder gets stills
## from the same widgets used in the live campaign.
extends SceneTree
const Director=preload("res://main.gd")
const Kit=preload("res://combat/loadout.gd")
var g:Director
var count:=0
var failures:=0
var output:=""
func check(flag:bool,why:String)->void:
	count+=1
	if flag:return
	failures+=1
	printerr("FAIL ",why)
func _initialize()->void:_test.call_deferred()
func key(id:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=id
	e.pressed=pressed
	g._input(e)
func tap(id:int)->void:
	key(id,true)
	key(id,false)
func joy(id:int,pressed:bool)->void:
	var e:=InputEventJoypadButton.new()
	e.device=11
	e.button_index=id
	e.pressed=pressed
	g._input(e)
func button(id:int)->void:
	joy(id,true)
	joy(id,false)
func step(n:int)->void:
	for i in n:g.advance(1./60.)
func centre(id:String)->Vector2:
	for z in g.hud.zones:
		if z[0]==id:return g.hud.origin+z[1].get_center()*g.hud.ui_scale
	return Vector2.INF
func touch(id:String,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=1
	e.pressed=pressed
	if pressed:
		e.position=centre(id)
		check(e.position.is_finite(),"touch zone "+id)
		if not e.position.is_finite():return
	g._input(e)
func hit(id:String)->void:
	touch(id,true)
	touch(id,false)
func mouse(id:String)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=centre(id)
	check(e.position.is_finite(),"mouse zone "+id)
	if not e.position.is_finite():return
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
func draw(tag:String="")->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	if g.mode=="locker":
		var safe:=Rect2(.0,.0,g.hud.w,g.hud.h)
		for z in g.hud.zones:
			check(safe.encloses(z[1]),"inside "+z[0]+" "+str(safe))
			check(g.hud.hit(z[1].get_center())==z[0],"not overlapped "+z[0])
	if not output.is_empty() and tag!="":
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		check(img.save_png(output.path_join(tag+".png"))==OK,"capture "+tag)
func _test()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	g=Director.new()
	g.shelf.testing=true;g.capture=true;g.desktop=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.sound=false
	g.apply()
	g.run.at=g.lookup.f00
	g.run.cleared=true
	g.enter(g.lookup.f00)
	g.fight.sim.player.pos=g.fight.walk_goal()
	check(g.mode=="walk" and not g.run.armed,"at cleared checkpoint")
	tap(KEY_F)
	check(g.mode=="locker" and g.locker.first,"open first")
	await draw("empty")
	mouse("item3")
	mouse("confirm")
	check(g.mode=="locker" and not g.run.armed,"one gun invalid")
	await draw("single")
	mouse("item3")
	check(g.locker.pair.is_empty(),"click again to deselect")
	for i in 5:
		for j in 5:
			if i==j:continue
			tap(KEY_1+i)
			tap(KEY_1+j)
			check(g.locker.pair==[Kit.PRIMARY[i],Kit.PRIMARY[j]],"ordered selection %d/%d"%[i,j])
			tap(KEY_ESCAPE);tap(KEY_ESCAPE)
			check(g.locker.pair.is_empty() and not g.run.armed,"undo before commit")
	tap(KEY_2)
	tap(KEY_3)
	tap(KEY_X)
	check(g.locker.pair==["shotgun","sniper"],"reverse order")
	await draw("desktop")
	tap(KEY_ESCAPE)
	check(g.locker.pair==["shotgun"],"undo one")
	tap(KEY_ESCAPE);tap(KEY_ESCAPE)
	check(g.mode=="walk" and not g.run.armed,"leave without taking equipment")
	step(25)
	button(JOY_BUTTON_A)
	check(g.mode=="locker","controller opening")
	button(JOY_BUTTON_A)
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_A)
	check(g.locker.pair==["rifle","shotgun"],"controller chooses")
	button(JOY_BUTTON_B)
	button(JOY_BUTTON_B)
	button(JOY_BUTTON_B)
	check(g.mode=="walk" and not g.run.armed,"controller cancellation")
	g.controls.touch=true
	g.controls.pad=false
	root.size=Vector2i(390,844)
	step(24)
	await draw()
	hit("breach")
	await draw("portrait")
	hit("item4")
	hit("item2")
	await draw("portrait_pair")
	root.size=Vector2i(844,390)
	await draw("landscape")
	hit("confirm")
	check(g.mode=="walk" and g.run.armed and Kit.slots(g.fight.sim)==["knife","pistol","lmg","shotgun"],"touch loadout")
	check(g.shelf.slot.loadout.hand=="lmg","order saved")
	check(g.fight.acquired,"rack now used")
	g.locker.open_first(g)
	check(g.mode=="walk","no second issue")
	g.controls.touch=false
	root.size=Vector2i(1280,720)
	for k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7]:
		tap(k)
		step(23)
		check(g.fight.sim.player.hand==Kit.slots(g.fight.sim)[mini(k-KEY_1,3)],"four keys "+str(k))
	g.checkpoint()
	g.enter(g.lookup.f02)
	var s=g.fight.sim
	s.player.pos=g.drops._face+Vector3.BACK*.75
	s.player.yaw=.0
	s.player.invulnerable=80.
	s._held.view_forward=Vector3.FORWARD
	for f in s.foes:f.wait=80.
	check(g.drops.near().get("id","")=="K3","K3 reachable")
	tap(KEY_1)
	step(24)
	tap(KEY_F)
	check(g.mode=="locker" and not g.locker.first,"open rack while holding knife")
	s.magazines.lmg=[2,0.]
	key(KEY_F,true)
	step(8)
	key(KEY_F,false)
	check(s.magazines.lmg[0]==60 and s.player.hand=="knife","knife can refill without exchanging")
	tap(KEY_ESCAPE)
	tap(KEY_4)
	step(24)
	tap(KEY_F)
	check(g.mode=="locker" and not g.locker.first,"open local rack")
	s.player.ammo=1
	await draw("k3")
	tap(KEY_F)
	check(s.player.ammo==s.player.capacity and s.player.hand=="shotgun","short F refills")
	tap(KEY_RIGHT)
	key(KEY_F,true)
	step(12)
	await draw("hold")
	check(s.player.hand=="shotgun","not committed early")
	step(16)
	key(KEY_F,false)
	check(g.mode=="fight" and s.player.hand=="smg" and Kit.slots(s)[2]=="lmg","long F exchanges only slot 4")
	tap(KEY_F)
	s.player.ammo=7
	key(KEY_F,true)
	step(28)
	key(KEY_F,false)
	check(g.mode=="locker" and s.player.hand=="smg" and s.player.ammo==32,"used rack only refills")
	tap(KEY_ESCAPE)
	var h:Vector3=Vector3(.0,.0,1.5)
	s.player.pos=h
	g.drops._spawn(21,"sniper",h+Vector3.FORWARD*.25,3,.0,.0,.0,false,.0)
	g.controls.touch=true
	check(not g.drops.near().is_empty(),"near ground item")
	touch("take_drop",false)
	step(90)
	await draw("drop")
	for dims in [Vector2i(390,844),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=dims
		await draw()
		var point:=centre("take_drop")
		check(point.is_finite(),"available drop on "+str(dims))
		var area:=Rect2()
		for z in g.hud.zones:
			if z[0]=="take_drop":area=z[1]
		for z in g.hud.zones:
			if z[0]!="take_drop":check(not area.intersects(z[1]),"pickup clear of "+z[0])
	touch("take_drop",true)
	step(12)
	await draw("swap_progress")
	touch("take_drop",false)
	check(s.player.hand=="smg","lift to cancel")
	touch("take_drop",true)
	step(29)
	touch("take_drop",false)
	check(s.player.hand=="sniper" and s.player.ammo==3,"ground touch preserves rounds")
	g.controls.touch=false
	g.enter(g.lookup.f14)
	button(JOY_BUTTON_BACK)
	check(g.duo.active,"local P2 joined")
	var op=g.fight.sim
	op.ally.pos=g.drops._face+Vector3.BACK*.4
	op.ally.yaw=.0
	check(g.drops.near(true).get("id","")=="K2","P2 near rack")
	var old:=Kit.slots(op)
	button(JOY_BUTTON_A)
	check(g.mode=="locker" and g.locker.second,"P2 rack owner")
	await draw("p2")
	tap(KEY_2)
	check(g.locker.index==0,"P1 cannot change P2 rack")
	button(JOY_BUTTON_DPAD_RIGHT)
	joy(JOY_BUTTON_A,true)
	step(27)
	joy(JOY_BUTTON_A,false)
	check(g.mode=="fight" and op.ally.hand=="lmg","P2 exchange")
	check(Kit.slots(op)==old and not op.player.hand=="knife","P1 not modified")
	button(JOY_BUTTON_DPAD_LEFT);step(23)
	button(JOY_BUTTON_DPAD_LEFT);step(23)
	await draw("melee")
	check(op.ally.hand=="knife","P2 knife")
	g.menu()
	g.queue_free()
	await process_frame
	print("Locker, keyboard, controller, touch, split ",count," checks, ",failures," errors")
	quit(1 if failures else 0)
