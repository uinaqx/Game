## Fire from the rendered P1 scope and the second operator's pad without
## changing the player's position, weapon, aim vector or enemy positions.
extends SceneTree
const Optic=preload("res://ui/optic.gd")
const Body=preload("res://combat/sim_targets.gd")
const STEP:=1./30.
const PAD:=6
var g
var errors:=0
var checks:=0
var shapes:=Body.new()
var out:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<12:printerr("FAIL ",why)
func photo(id:String)->void:
	if out.is_empty():return
	g.hud.queue_redraw()
	for t in 2:await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	check(picture.save_jpg(out+"/"+id+".jpg",.97)==OK,"save "+id)
func pad_button(index:JoyButton,on:bool)->void:
	var e:=InputEventJoypadButton.new()
	e.device=PAD
	e.button_index=index
	e.pressed=on
	g._input(e)
func pad_axis(index:JoyAxis,amount:float)->void:
	var e:=InputEventJoypadMotion.new()
	e.device=PAD
	e.axis=index
	e.axis_value=amount
	g._input(e)
func mouse(code:MouseButton,on:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=code;e.pressed=on
	e.position=g.cam.get_viewport().get_visible_rect().get_center()
	g._input(e)
func order()->void:
	var e:=InputEventKey.new()
	e.physical_keycode=KEY_G
	for held in [true,false]:
		e.pressed=held
		g._input(e)
func advance(n:int)->void:
	for i in n:g.advance(STEP)
func error_to(cam:Camera3D,foe:Dictionary)->Vector2:
	shapes.clear()
	var target:Vector3=shapes.pose(foe).sternum
	var axis:Vector3=cam.global_basis.transposed()*cam.global_position.direction_to(target)
	return Vector2(atan2(axis.x,-axis.z),-asin(axis.y))
func steer(first:int,second:int=-1)->void:
	var d=g.duo
	var s=g.fight.sim
	var look:=error_to(g.cam,s.foes[first])
	var m:=InputEventMouseMotion.new()
	m.position=g.cam.get_viewport().get_visible_rect().get_center()
	m.relative=(look/Optic.mouse(g.cam,g.fight.magnify)*.86).limit_length(117.)
	g._input(m)
	if second>=0:
		var stick:=error_to(d._other,s.foes[second])
		stick/=Vector2(3.01,2.15)*STEP*Optic.stick(d._ads,d.magnify,d._other)
		var amp:=clampf(stick.length()*.82,.0,1.)
		var turn:=(-.34+sqrt(.34*.34+4.*.66*amp))/(2.*.66)
		var event:=stick.normalized()*(.155+.845*turn) if amp>.014 else Vector2.ZERO
		pad_axis(JOY_AXIS_RIGHT_X,event.x)
		pad_axis(JOY_AXIS_RIGHT_Y,event.y)
	g.advance(STEP)
func trial(duo:bool)->void:
	g.action("operations")
	g.action("op_20")
	if duo:
		pad_button(JOY_BUTTON_BACK,true)
		pad_button(JOY_BUTTON_BACK,false)
	advance(14)
	var s=g.fight.sim
	check(s.index==20 and s.partner.local==duo,"entry")
	check(s.player.hand=="sniper" and s.ally.hand=="sniper","both rifles")
	mouse(MOUSE_BUTTON_RIGHT,true)
	if duo:pad_axis(JOY_AXIS_TRIGGER_LEFT,1.)
	advance(14)
	check(g.fight.magnify>.99,"raised scope")
	if not duo:
		var dim:Vector2=g.cam.get_viewport().get_visible_rect().size
		var first:Vector2=g.cam.unproject_position(s.foes[0].pos+Vector3.UP*1.35)
		check(first.distance_to(dim*.5)<dim.y*.37 and first.distance_to(dim*.5)>3.,"first post framed without snapping")
	for i in 53:steer(0,1 if duo else -1)
	if not duo:
		order()
		for i in 129:
			steer(1)
			if i>42 and s.battle.ready:break
		check(s.battle.assigned==0 and s.battle.ready,"companion acquired")
	var miss:=error_to(g.cam,s.foes[0 if duo else 1])
	var gap:=error_to(g.duo._other,s.foes[1]) if duo else Vector2.ZERO
	print("scopes ",duo," ",miss," ",gap," aimed ",s.aim_id," ",s.ally.aim_id)
	check(maxf(miss.length(),gap.length())<.0021,"separate scope bearings")
	await photo("duo" if duo else "assignment")
	mouse(MOUSE_BUTTON_LEFT,true)
	if duo:pad_axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	g.advance(STEP)
	mouse(MOUSE_BUTTON_LEFT,false)
	if duo:pad_axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	advance(18)
	print("shots ",s.stats.shot," ",s.stats.partner_shots," down ",s.kills," pair ",s.battle.pair," alarm ",s.battle.alarm)
	check(s.stats.shot==1 and s.battle.pair==1 and s.stats.paired_hits==1 and s.kills==2 and not s.battle.alarm,"paired shot")
	check(s.stats.partner_shots==int(duo) and s.ally.ammo==4 and s.player.ammo==4,"one round from each muzzle")
	mouse(MOUSE_BUTTON_RIGHT,false)
	if duo:pad_axis(JOY_AXIS_TRIGGER_LEFT,.0)
	advance(23)
	await photo("cooperate" if duo else "relay")
	g.replay_back()
	g.menu()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_absolute_path():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.desktop=true;g.shelf.testing=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.sound=false
	g.shelf.prefs.quality=0 if out=="" else 3
	g.shelf.prefs.look=1
	g.apply()
	await trial(false)
	await trial(true)
	g.purge();g.free()
	await process_frame
	print("Tandem controls ",checks," checks, ",errors," failures")
	quit(int(errors>0))
