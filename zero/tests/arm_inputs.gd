## Headless regression for number keys, free selection and the mission-only
## command. Use real weapon timers and HUD geometry with a minimal director.
extends SceneTree
const Arsenal=preload("res://combat/arsenal.gd")
const Kit=preload("res://combat/loadout.gd")
const Practice=preload("res://combat/range_sim.gd")
const Travel=preload("res://world/travel_weapon.gd")

class Rig extends RefCounted:
	var sim
	var is_range:=false
	var is_operation:=false
	var infiltrating:=false
	var shoulder:=1.
	var scope:=0.
	var magnify:=0.
	func reticle_px()->Vector2:return Vector2.INF

class Monitor extends "res://ui/action.gd":
	var words:=[]
	var caption:=Rect2()
	func _draw()->void:
		words.clear()
		caption=Rect2()
		fit()
		_fight()
		if g.line_left>0.:_field_words()
	func txt(text:String,x:float,y:float,px:int=20,col:Color=PAPER,align:int=-1,limit:float=0.,outline:int=0,display:bool=false)->void:
		super.txt(text,x,y,px,col,align,limit,outline,display)
		words.append(text)
		if display and g.line_left>0. and text in g.field_line:
			var r:=Rect2(x-limit*.5,y-px*.5,limit,px)
			caption=r if not caption.has_area() else caption.merge(r)
	func mono(s:String,x:float,y:float,px:=15,c:Color=WHITE,side:=-1,bound:=0.)->void:
		super.mono(s,x,y,px,c,side,bound)
		words.append(s)

var controls:=preload("res://ui/input.gd").new()
var hud:=Monitor.new()
var fight:=Rig.new()
var passage
var cam:Camera3D
var clock:=0.
var mode:="fight"
var job_id:=""
var guide_timer:=0.
var first_tip:=""
var field_line:="孟川！就是他杀了许棠，别让他跑了！"
var line_left:=0.
var line_span:=3.
var capture:=true
var shelf:={"host":null,"prefs":{"large":true,"reduced":false}}
var _events:=[]
var _port:=SubViewport.new()
var _checks:=0
var _failed:=0

func _check(ok:bool,reason:String)->void:
	_checks+=1
	if not ok:
		_failed+=1
		printerr("FAIL ",reason," at ",_port.size)

func action(id:String)->void:
	_events.append(id)
	if mode=="passage":passage.arms.press(id)
	else:fight.sim.press("wheel_next" if id=="switch" and not fight.is_range else id)

func prompt()->String:return "打开控制面板" if fight.is_operation else ""
func sneaking()->bool:return fight.infiltrating
func _press(e:InputEvent)->void:
	for down in [true,false]:
		e.pressed=down
		controls.feed(e)

func _key(code:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	_press(e)
func _pad(code:int)->void:
	var e:=InputEventJoypadButton.new()
	e.button_index=code
	_press(e)
func _wheel(code:MouseButton)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=code
	_press(e)
func _zone(id:String)->Rect2:
	for row in hud.zones:
		if row[0]==id:return row[1]
	return Rect2()
func _tap(id:String)->void:
	var r:=_zone(id)
	_check(r.has_area(),"touch "+id)
	if not r.has_area():return
	var e:=InputEventScreenTouch.new()
	e.position=hud.origin+r.get_center()*hud.ui_scale
	_press(e)
	_check(controls.fingers.is_empty() and controls.held().is_empty(),"no stuck "+id)

func _expect(hand:String)->void:
	var sim=passage.arms.sim if mode=="passage" else fight.sim
	for i in 2:sim.tick(.17,Vector2.ZERO,Vector3.INF,{})
	clock+=.34
	_check(sim.player.hand==hand,mode+" expected "+hand+" got "+sim.player.hand)

func _redraw()->void:
	hud.queue_redraw()
	await process_frame
	await process_frame
	var safe:=Rect2(0.,0.,hud.w,hud.h)
	for row in hud.zones:
		var r:Rect2=row[1]
		_check(safe.encloses(r) and hud.hit(r.get_center())==row[0],"usable "+row[0])
		if row[0]=="breach":
			for other in hud.zones:
				if other[0]!="breach":_check(not r.intersects(other[1]),"interaction overlaps "+other[0])
		if row[0] in Arsenal.WEAPONS or row[0]=="blade_slot":
			_check(minf(r.size.x,r.size.y)>=58.,"touch size "+row[0])
			for other in hud.zones:
				if other[0] not in Arsenal.WEAPONS and other[0]!="blade_slot":
					_check(not r.intersects(other[1]),row[0]+" overlaps "+other[0])

func _initialize()->void:_run.call_deferred()
func _run()->void:
	_port.size=Vector2i(1280,720)
	_port.disable_3d=true
	_port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(_port)
	cam=Camera3D.new()
	_port.add_child(cam)
	controls.g=self
	hud.g=self
	_port.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fight.sim=Travel.TravelSim.new()
	fight.sim.setup(0,1,{},Travel.SPACE)
	fight.sim.clear_floor=true
	_key(KEY_7)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_key(KEY_X)
	_expect("knife")
	await _redraw()
	_check(not _zone("switch").has_area(),"locked before pickup")
	fight.sim.collect_arms()
	await _redraw()
	_check(hud.words.has("7"),"pickup shows rack")
	for i in Arsenal.WEAPONS.size():
		_key(KEY_1+i)
		_expect(Arsenal.WEAPONS[i])
		await _redraw()
		_check(hud.words.has(hud.WEAPONS[Arsenal.WEAPONS[i]]),"weapon identity")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_expect("pistol")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_expect("lmg")
	_key(KEY_V)
	_expect("knife")
	_key(KEY_V)
	_expect("lmg")
	_key(KEY_KP_3)
	_expect("rifle")
	_key(KEY_X)
	_expect("sniper")
	_pad(JOY_BUTTON_DPAD_LEFT)
	_expect("shotgun")
	_key(KEY_G)
	_check(not "command" in _events,"command scoped to mission")
	fight.infiltrating=true
	_key(KEY_G)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_check(_events.count("distract")==2,"stealth distractions unchanged")
	fight.infiltrating=false
	fight.is_operation=true
	_key(KEY_G)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_key(KEY_F)
	_check(_events.count("command")==2 and _events.back()=="breach","command and interaction distinct")
	_check(not hud._threatens_player({"pattern":"charge","warning":"red","munitions":[],"aim_ally":true}),"ally warning")
	_check(hud._threatens_player({"pattern":"slash","warning":"gold","munitions":[]}),"player warning")
	controls.touch=true
	shelf.host={"left":.071,"right":.019,"top":.03,"bottom":.06}
	for size in [Vector2i(320,568),Vector2i(360,800),Vector2i(500,500),Vector2i(640,360),Vector2i(844,390),Vector2i(1280,720)]:
		_port.size=size
		await _redraw()
		_tap("command")
		_check(_events.back()=="command","touch command")
		_tap("breach")
		_check(_events.back()=="breach","touch interaction")
		_tap("switch")
		_expect("smg")
		await _redraw()
		for id in Arsenal.WEAPONS:_check(_zone("blade_slot" if id=="knife" else id).has_area(),id+" on right rack")
		_tap("shotgun")
		_expect("shotgun")
		await _redraw()
	clock+=3.
	await _redraw()
	_check(_zone("lmg").has_area(),"still visible after a pause")
	_key(KEY_4)
	_expect("sniper")
	fight.magnify=.89
	line_left=2.
	for size in [Vector2i(360,800),Vector2i(500,500),Vector2i(640,360),Vector2i(844,390),Vector2i(1280,720)]:
		_port.size=size
		for touch in [true,false]:
			controls.touch=touch
			await _redraw()
			var prompt_area:=_zone("breach")
			_check(hud._optic_box.has_area() and not hud._optic_box.intersects(prompt_area),"scope and interaction")
			_check(hud.caption.has_area() and not hud._optic_box.intersects(hud.caption),"scope and dialogue")
			_check(not prompt_area.intersects(hud.caption),"dialogue and interaction")
			for row in hud.zones:
				_check(not hud.caption.intersects(row[1]),"dialogue and "+row[0])
	line_left=0.
	fight.magnify=0.
	controls.touch=true
	fight.is_operation=false
	fight.is_range=true
	fight.sim=Practice.new()
	fight.sim.setup(6,1,{},Practice.map())
	_key(KEY_X)
	_expect("sniper")
	await _redraw()
	_check(not _zone("blade_slot").has_area() and not _zone("command").has_area(),"guns only")
	_check(hud.words.has("检查站左侧有远距离靶"),"precision lane hint")
	_tap("pistol")
	_expect("pistol")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_expect("lmg")
	_key(KEY_1)
	_expect("lmg")
	_pad(JOY_BUTTON_DPAD_LEFT)
	_expect("pistol")
	mode="passage"
	passage={"arms":Travel.new()}
	passage.arms.sim.setup(1,1,{},Travel.SPACE)
	passage.arms.sim.clear_floor=true
	_key(KEY_1)
	_expect("knife")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_expect("pistol")
	_key(KEY_X)
	_expect("rifle")
	_key(KEY_V)
	_expect("knife")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_expect("rifle")
	_key(KEY_KP_4)
	_expect("sniper")
	# A real transit inventory can contain any pair. Both wheel directions
	# skip the knife, V returns to the previous firearm, and D-pad left
	# still reaches all four slots where D-pad down has a mission action.
	_check(Kit.restore(passage.arms.sim,Kit.fresh("shotgun","lmg","lmg")),"transit loadout")
	for hand in ["pistol","shotgun","lmg"]:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
		_expect(hand)
	for hand in ["shotgun","pistol","lmg"]:
		_wheel(MOUSE_BUTTON_WHEEL_UP)
		_expect(hand)
	_key(KEY_X)
	_expect("pistol")
	_key(KEY_3)
	_expect("shotgun")
	_pad(JOY_BUTTON_DPAD_DOWN)
	_expect("knife")
	_key(KEY_V)
	_expect("shotgun")
	_key(KEY_4)
	_expect("lmg")
	_pad(JOY_BUTTON_DPAD_LEFT)
	_expect("knife")
	_key(KEY_V)
	_expect("lmg")
	passage.arms.effect.free()
	_port.free()
	print("Weapon controls ",_checks," checks, ",_failed," errors")
	quit(int(_failed>0))
