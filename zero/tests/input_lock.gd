## Run with godot --headless --path game --script ../tests/input_lock.gd.
## Headless skips the OS cursor. Check ownership decisions, camera, and shots
## through the same events as a live game. Browser lock is tested in bridge.cjs.
extends SceneTree
const DT:=1./60.
const Kit=preload("res://combat/loadout.gd")
var g
var view:SubViewport
var checks:=0
var errors:=0

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		errors+=1
		print("FAILED ",reason)

func step(count:int=1)->void:
	for i in count:g.advance(DT)

func key(code:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	for down in [true,false]:
		e.pressed=down
		g.controls.feed(e)

func button(code:MouseButton,down:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=code
	e.pressed=down
	e.position=Vector2(28,55)
	g.controls.feed(e)

func move(delta:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.relative=delta
	e.position=Vector2(1279,1)
	g.controls.feed(e)

func weapon(hand:String)->void:
	# Give the previous switch cooldown time to clear.
	step(20)
	var gun:=hand!="knife"
	check(g.fight.sim.player.hand==hand,"selected "+hand)
	check(g.controls.wants_lock()==gun,"mouse ownership with "+hand)
	if gun:
		check(g.fight.sim.manual_aim and g.fight.reticle_px()==view.get_visible_rect().get_center(),"centre ray with "+hand)
	else:
		check(not g.fight.reticle_px().is_finite(),"knife hides sights")

func _initialize()->void:run.call_deferred()

func run()->void:
	view=SubViewport.new()
	view.size=Vector2i(1280,720)
	view.disable_3d=true
	root.add_child(view)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	view.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.sound=false
	g.controls.touch=false
	g.apply()
	check(not g.controls.wants_lock(),"menu leaves pointer free")
	g.practice_fight(1)
	weapon("rifle")
	var stage=g.fight
	var sim=stage.sim
	var centre:=view.get_visible_rect().get_center()
	var yaw:float=stage.yaw
	var pitch:float=stage.pitch
	move(Vector2.ZERO)
	step()
	check(stage.yaw==yaw and stage.pitch==pitch,"absolute pointer position ignored")
	move(Vector2(41,-16))
	step()
	check(stage.yaw<yaw and stage.pitch>pitch,"hip fire turns with relative mouse motion")
	yaw=stage.yaw
	pitch=stage.pitch
	step()
	check(stage.yaw==yaw and stage.pitch==pitch,"relative motion consumed once")
	check(stage.reticle_px()==centre and not sim.aiming,"hip fire sight remains centred")
	button(MOUSE_BUTTON_RIGHT,true)
	step(12)
	check(sim.aiming and stage.scope>.8 and sim.stats.shot==0,"right button only zooms")
	check(stage.yaw==yaw and stage.pitch==pitch and stage.reticle_px()==centre,"ADS preserves bearing")
	button(MOUSE_BUTTON_RIGHT,false)
	step()
	check(not sim.aiming and g.controls.wants_lock(),"releasing ADS retains lock")
	button(MOUSE_BUTTON_LEFT,true)
	button(MOUSE_BUTTON_LEFT,false)
	step()
	check(sim.stats.shot==1 and sim.last_shot.manual,"quick left click fires manually")
	button(MOUSE_BUTTON_RIGHT,true)
	step()
	key(KEY_ESCAPE)
	check(g.mode=="pause" and not g.controls.wants_lock(),"pause releases lock")
	check(g.controls.held().is_empty() and not sim.aiming,"pause clears held actions")
	key(KEY_P)
	step()
	check(g.mode=="fight" and g.controls.wants_lock() and not sim.aiming,"resume reacquires without ADS")
	button(MOUSE_BUTTON_RIGHT,false)
	var slots:=["knife","pistol","rifle","sniper"]
	for i in slots.size():
		key(KEY_1+i)
		weapon(slots[i])
	# The four campaign slots replace the old number-row arsenal. No
	# extra key may equip a weapon that has not been picked up.
	for code in [KEY_5,KEY_6,KEY_7]:
		key(code)
		weapon("sniper")
	for gun in ["shotgun","smg","lmg"]:
		check(Kit.exchange(sim,gun).ok and sim.loadout==["knife","pistol","rifle",gun],"replace held slot "+gun)
		weapon(gun)
	# Mouse wheel and X wrap between the last primary and the sidearm.
	for code in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		button(code,true)
		button(code,false)
		weapon("pistol" if code==MOUSE_BUTTON_WHEEL_DOWN else "lmg")
	button(MOUSE_BUTTON_RIGHT,true)
	step(9)
	check(sim.aiming,"aim before holstering")
	key(KEY_V)
	weapon("knife")
	check(not sim.aiming,"holstering cancels mouse ADS")
	button(MOUSE_BUTTON_RIGHT,false)
	button(MOUSE_BUTTON_RIGHT,true)
	step(2)
	check(sim.guarding and not sim.aiming,"knife uses right button for guard")
	button(MOUSE_BUTTON_RIGHT,false)
	step(24)
	check(not sim.guarding,"releasing right button drops guard")
	key(KEY_V)
	weapon("lmg")
	button(MOUSE_BUTTON_XBUTTON1,true)
	step(2)
	check(sim.guarding and not sim.aiming and sim.player.hand=="lmg","side button guard keeps firearm")
	button(MOUSE_BUTTON_XBUTTON1,false)
	step(24)
	check(not sim.guarding,"release side button guard")
	key(KEY_X)
	weapon("pistol")
	key(KEY_X)
	weapon("rifle")
	var pad:=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_LEFT_STICK
	pad.pressed=true
	g.controls.feed(pad)
	check(not g.controls.wants_lock(),"controller releases mouse ownership")
	pad.pressed=false
	g.controls.feed(pad)
	pad.button_index=JOY_BUTTON_DPAD_LEFT
	for hand in ["lmg","knife","pistol","rifle"]:
		for down in [true,false]:
			pad.pressed=down
			g.controls.feed(pad)
		# The next poll disconnects this synthetic controller on headless hosts.
		check(not g.controls.wants_lock(),"pad releases pointer for "+hand)
		step(20)
		check(sim.player.hand==hand,"pad selects "+hand)
	move(Vector2(1,1))
	check(g.controls.wants_lock(),"mouse reclaims control after controller")
	var touch:=InputEventScreenTouch.new()
	touch.position=centre
	for down in [true,false]:
		touch.pressed=down
		g.controls.feed(touch)
	check(not g.controls.wants_lock(),"touch leaves pointer free")
	move(Vector2(1,1))
	check(g.controls.wants_lock(),"mouse reclaims control after touch")
	# A background transition in the normal (non-recording) game pauses it.
	g.capture=false
	g.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.mode=="pause" and not g.controls.wants_lock(),"focus loss releases lock")
	g.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not g.controls.wants_lock(),"refocus preserves pause")
	g.action("leave")
	g.action("accept")
	check(g.mode=="library" and not g.controls.wants_lock(),"training menu releases lock")
	g.purge()
	g.free()
	view.free()
	print("Input lock ",checks," checks, ",errors," failures")
	quit(int(errors>0))
