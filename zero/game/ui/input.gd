extends RefCounted
## Retain ownership for each pointer until release. A player may continue to
## steer, change the camera, sprint and jump with independent fingers.
const Arsenal=preload("res://combat/arsenal.gd")
const Kit=preload("res://combat/loadout.gd")
const DIR={KEY_W:Vector2.UP,KEY_S:Vector2.DOWN,KEY_A:Vector2.LEFT,KEY_D:Vector2.RIGHT}
const ARROWS={KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT}
const PAD_DIR={JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN,JOY_BUTTON_DPAD_UP:Vector2.UP}
const KEYS={KEY_J:"attack",KEY_K:"heavy",KEY_L:"guard",KEY_V:"blade_slot",KEY_SHIFT:"run",KEY_SPACE:"dodge",KEY_E:"special",KEY_Q:"ultimate",KEY_R:"reload",KEY_X:"switch",KEY_T:"target",KEY_P:"pause",KEY_C:"shoulder"}
const PAD={JOY_BUTTON_RIGHT_SHOULDER:"attack",JOY_BUTTON_X:"heavy",JOY_BUTTON_LEFT_SHOULDER:"guard",
	JOY_BUTTON_B:"dodge",JOY_BUTTON_Y:"special",JOY_BUTTON_DPAD_UP:"ultimate",JOY_BUTTON_A:"reload",
	JOY_BUTTON_DPAD_LEFT:"switch",JOY_BUTTON_DPAD_RIGHT:"target",JOY_BUTTON_DPAD_DOWN:"cycle",JOY_BUTTON_LEFT_STICK:"shoulder"}
var g
var touch:=false
var pad:=false
var fingers:Dictionary={}
var keys:Dictionary={}
var active:Dictionary={}
var stick:=Vector2.ZERO
var stick_center:=Vector2.ZERO
var stick_id:=-1
var look_id:=-1
var look_delta:=Vector2.ZERO
var pad_id:=-1
var pad_axis:=Vector2.ZERO
var pad_look:=Vector2.ZERO
var tripped:=false
var trigger:=false
var aim:=false
var pointer:=Vector2.INF
var drag:=false
var run_latch:=false
var aim_latch:=false
var _aim_down_at:=-1.
var _aim_down_token:=-1
var _aim_down_was_latched:=false
var _aim_down_fired:=false
var left_click:=false
var orbit:=Vector2.ZERO
var press_px:=Vector2.INF
var _live_pointer:=false
var _fresh_mouse:=false
var _ads_button:=false
var _hidden:=false
var _captured:=false
var _aim_drag:Dictionary={}
var _touch_position:Dictionary={}
# Carry locomotion through two connected floors, never combat buttons.
# Releases during construction and focus changes must still take effect.
var _handover:=false
var _walking_keys:Dictionary={}
var _finger:=-1
var _pad_origin:=Vector2.ZERO
var _finger_xy:=Vector2.ZERO
var _finger_axis:=Vector2.ZERO
var _sprinting:=false

func bridge_walk()->void:
	_handover=true
	_walking_keys.clear()
	for k in DIR:
		if keys.has(k):_walking_keys[k]=true
	if active.has(KEY_SHIFT):_walking_keys[KEY_SHIFT]=true
	_finger=stick_id if touch and stick_id<=-40 else -1
	_pad_origin=stick_center
	_finger_xy=_touch_position.get(_finger,Vector2.ZERO)
	_finger_axis=stick
	_sprinting=run_latch

func transit_event(e:InputEvent)->void:
	if not _handover:return
	if e is InputEventKey:
		var key:int=e.physical_keycode if e.physical_keycode else e.keycode
		if key in DIR or key==KEY_SHIFT:
			if not e.pressed:_walking_keys.erase(key)
			elif not (e.echo or e.alt_pressed or e.meta_pressed):_walking_keys[key]=true
	elif e is InputEventScreenTouch and -e.index-40==_finger:
		if e.canceled or not e.pressed:_finger=-1
	elif e is InputEventScreenDrag and -e.index-40==_finger:
		_finger_xy=e.position
		_finger_axis=((g.hud.to_local_ui(e.position)-_pad_origin)/65.).limit_length()

func stop_walk(keep:=false)->void:
	if not _handover:return
	_handover=false
	if keep and (walking() or g.mode=="fight"):
		for key in _walking_keys:
			if key==KEY_SHIFT:active[KEY_SHIFT]="run"
			else:keys[key]=true
		if _finger!=-1 and touch and not pad:
			stick_id=_finger;stick_center=_pad_origin;stick=_finger_axis
			_touch_position[stick_id]=_finger_xy
			run_latch=_sprinting
	_walking_keys.clear()
	_finger=-1
	_sprinting=false

func armed()->bool:
	return walking() or (g.mode=="fight" and is_instance_valid(g.fight) and g.fight.sim.player.hand!="knife")

func sailing()->bool:
	return g.mode=="work" and g.job_id in ["skiff","overwatch"] and is_instance_valid(g.job) and not g.job.done
func turret()->bool:
	return sailing() and g.job.gunning()
func walking()->bool:
	return g.mode in ["walk","passage"]
func _operation()->bool:
	return g.mode=="fight" and g.fight and g.fight.get("is_operation")==true
func wants_lock()->bool:
	return not touch and not pad and not g._background and not g.transfer.active and (armed() or turret())
func sync_mouse()->void:
	if wants_lock():
		if OS.has_feature("web") and g.shelf.host and g.shelf.host.aimLost:
			_release_cursor()
			g.back()
			return
		_cursor(true)
		_capture(true)
	elif _captured or _hidden or _ads_button:_release_cursor()

func ship_input(dt:float,assist:bool)->void:
	var boat=g.job
	var buttons:=held()
	var axis0:=movement()
	if not turret():
		for k in keys:
			if ARROWS.has(k):axis0+=ARROWS[k]
	if buttons.get("job_port",false):axis0.x=-1.
	if buttons.get("job_starboard",false):axis0.x=1.
	if buttons.get("job_trim",false):axis0.y=1.
	if buttons.get("job_go",false):axis0.y=-1.
	var axes:=pad_look
	if turret():
		for k in keys:
			if ARROWS.has(k):axes+=ARROWS[k]
			if DIR.has(k):axes+=DIR[k]
	var steering:=824.
	if g.job_id=="overwatch":
		axes+=axis0
		steering=boat.box.y*.73
	var aim_delta:=orbit*float([.64,1.,1.46][int(g.shelf.prefs.look)])+axes.limit_length()*dt*steering
	orbit=Vector2.ZERO
	boat.control(axis0,aim_delta,buttons.get("attack",false),buttons.get("aim",false),assist)

func _cursor(hide:bool)->void:
	if hide==_hidden or g.capture or DisplayServer.get_name()=="headless":return
	_hidden=hide
	if not _captured or OS.has_feature("web"):
		Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if hide else Input.MOUSE_MODE_VISIBLE

func _capture(on:bool)->void:
	if _captured==on or g.capture or DisplayServer.get_name()=="headless":return
	_captured=on
	if OS.has_feature("web"):
		if g.shelf.host:g.shelf.host.aimMouse(on)
	else:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _release_cursor()->void:
	if _ads_button:active.erase(-4-MOUSE_BUTTON_RIGHT)
	if left_click:
		active.erase(-4-MOUSE_BUTTON_LEFT)
		left_click=false
	_capture(false)
	_cursor(false)
	_ads_button=false
	_live_pointer=false
	_fresh_mouse=false
	press_px=Vector2.INF
	orbit=Vector2.ZERO

func reset()->void:
	if g and g.get("locker")!=null:g.locker.cancel_holds(g)
	if _handover:
		# Do not drop Windows mouse capture or ask for a second browser
		# gesture between a ramp and the room that it serves.
		_ads_button=false
		_live_pointer=false
		_fresh_mouse=false
		press_px=Vector2.INF
		orbit=Vector2.ZERO
	else:_release_cursor()
	_aim_drag.clear()
	_touch_position.clear()
	fingers.clear()
	keys.clear()
	active.clear()
	stick=Vector2.ZERO
	look_delta=Vector2.ZERO
	stick_id=-1
	look_id=-1
	drag=false
	pointer=Vector2.INF
	run_latch=false
	aim_latch=false
	_aim_down_at=-1.
	_aim_down_token=-1
	_aim_down_was_latched=false
	_aim_down_fired=false
	left_click=false
	trigger=false
	aim=false
	tripped=false
	pad_axis=Vector2.ZERO
	pad_look=Vector2.ZERO
	if g and g.fight and is_instance_valid(g.fight):g.fight.release_inputs()

func movement()->Vector2:
	var net:=stick+pad_axis
	for k in keys:
		if DIR.has(k):net+=DIR[k]
	return net.limit_length()
func view(dt:float)->Vector2:
	var d:=pad_look
	for k in keys:
		if ARROWS.has(k):d+=ARROWS[k]
	if dt>0.:d+=look_delta/(maxf(.006,dt)*434.)
	look_delta=Vector2.ZERO
	return d.limit_length(2.1)*float([.62,1.,1.5][int(g.shelf.prefs.look)])
func held()->Dictionary:
	var out:={}
	for what in active.values():out[what]=true
	if run_latch:out.run=true
	if aim_latch:
		if armed() and not (g.mode=="fight" and is_instance_valid(g.fight) and g.fight.sim.player.hand=="knife"):
			out.aim=true
		else:aim_latch=false
	return out
## Only consume pointer deltas once, even if the HUD reads held() several
## times between physics steps or the host presents a frame twice.
func combat_input()->Dictionary:
	var out:=held()
	if touch and stick_id!=-1:out.touch_move=true
	if (touch and stick.length_squared()>.81) or (pad and pad_axis.length_squared()>.81):out.run=true
	if not armed():return out
	out.free_sight=true
	if _ads_button:out.mouse_ads=true
	if orbit.length_squared()>.000001:
		out.orbit=orbit*float([.63,1.,1.46][int(g.shelf.prefs.look)])
	orbit=Vector2.ZERO
	return out
func pointer_aim()->Vector2:
	return Vector2.INF
func roof()->bool:return g.mode=="work" and g.job_id=="roofs"
func direction(v:Vector2)->void:
	if g.mode=="work":
		g.work_command("left" if v.x<0 else "right" if v.x>0 else "up" if v.y<0 else "down")
	elif g.mode in ["logs","comic_read"]:g.action("next" if v.y>0. or v.x>0. else "prev")
	else:g.hud.navigate(v)
func _lesson()->bool:
	return g.mode=="fight" and g.fight and g.fight.is_range and g.fight.sim.layout.get("tutorial",false)

func _take(token:int,down:bool)->bool:
	if down and _lesson() and g.fight.sim.lesson==7:
		active[token]="take"
		return true
	return g.get("locker")!=null and g.locker.ground(g,false,token,down)

func _begin(action:String,token:int)->void:
	if not action:return
	if action=="take_drop":_take(token,true);return
	if action in ["target","center"]:_live_pointer=false
	if action in ["attack","guard","aim","jump","run","job_port","job_starboard","job_go","job_trim"]:active[token]=action
	g.action(action)
func _key(e:InputEventKey)->void:
	var key:=e.physical_keycode if e.physical_keycode else e.keycode
	if not e.pressed:
		keys.erase(key)
		active.erase(key)
		if key==KEY_F:_take(key,false)
		return
	if e.echo or e.alt_pressed or e.meta_pressed:return
	if key==KEY_F and (walking() or g.mode=="fight"):
		pad=false
		if _take(key,true):return
	if key in [KEY_G,KEY_H] and _operation():
		pad=false
		g.action("command" if key==KEY_G else "smoke")
		return
	if g.mode=="fight" and g.fight and g.fight.get("infiltrating")==true:
		if key==KEY_H:g.action("drag");return
		if key==KEY_CTRL:g.action("crouch");return
		if key==KEY_G:g.action("distract");return
		if key==KEY_F:g.action("breach");return
	elif e.ctrl_pressed and not (walking() or g.mode=="fight"):return
	pad=false
	if key==KEY_ESCAPE:g.back();return
	if key==KEY_M:g.action("mute");return
	if key==KEY_P:g.action("pause");return
	if key==KEY_B and g.mode in ["fight","work","walk"]:g.action("comic");return
	if key==KEY_F and (walking() or g.mode=="fight" or (g.mode=="work" and g.job.done)):
		g.action("breach");return
	if sailing():
		if g.job_id=="overwatch" and key in [KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3]:
			g.work_command("air"+str(1+[KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3].find(key)%3))
			return
		if DIR.has(key) or ARROWS.has(key):
			keys[key]=true;g.manual();return
		if key==KEY_E:g.work_command("swap");return
		if key==KEY_SHIFT and g.job_id=="overwatch":_begin("aim",key);return
		if key in [KEY_J,KEY_SPACE,KEY_ENTER]:
			if turret():_begin("attack",key)
			else:g.work_command("ok")
			return
	if g.mode in ["library","channel"] and key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		g.action("page_next" if key==KEY_PAGEDOWN else "page_prev");return
	var number:int=key-KEY_0 if key in range(KEY_0,KEY_9+1) else (key-KEY_KP_0 if key in range(KEY_KP_0,KEY_KP_9+1) else -1)
	var go:=key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_J]
	if g.mode=="fight" or walking() or roof() or sailing():
		if DIR.has(key) or ARROWS.has(key):
			keys[key]=true
			if roof():g.manual()
			return
		if key==KEY_HOME:_live_pointer=false;g.action("center");return
		if g.mode=="fight" or walking():
			var range_mode:bool=g.mode!="passage" and g.fight.is_range and not _lesson()
			if key==KEY_Z and not range_mode:g.action("cover");return
			if number>=1 and number<=Arsenal.WEAPONS.size():
				if (not range_mode or number!=1) and (g.mode=="passage" or g.fight.sim.weapons_ready):
					var sim=g.passage.arms.sim if g.mode=="passage" else g.fight.sim
					var slots:=Kit.slots(sim)
					if number<=slots.size():g.action(slots[number-1])
				return
			if walking() and key==KEY_ENTER:g.action("breach");return
			if KEYS.has(key):_begin(KEYS[key],key)
			return
		if go:_begin("jump",key);return
		if key==KEY_SHIFT:_begin("run",key);return
	if g.mode=="work":
		if DIR.has(key):direction(DIR[key])
		elif ARROWS.has(key):direction(ARROWS[key])
		elif go:g.work_command("ok")
		elif number>=1:g.work_command(str(number))
		elif key==KEY_H:g.action("hint")
		elif key==KEY_R:g.action("retry")
		elif key==KEY_C:g.action("coach")
		return
	if g.mode=="comic_read":
		if key in [KEY_F,KEY_SPACE]:g.action("skip")
		elif go or key in [KEY_D,KEY_RIGHT,KEY_PAGEDOWN]:g.action("next")
		elif key in [KEY_A,KEY_LEFT,KEY_BACKSPACE,KEY_PAGEUP]:g.action("prev")
		return
	if g.mode=="film":
		if go:g.action("next")
		elif key==KEY_F:g.action("skip")
		elif key==KEY_V:g.action("voice")
		elif key==KEY_TAB:g.action("journal")
		elif key==KEY_A:g.action("auto")
		return
	if g.mode=="logs":
		if key==KEY_A:g.action("auto");return
		if key==KEY_Z:g.action("inspect");return
		if key==KEY_X:g.action("swap");return
		if go and g.archive.expanded:g.action("swap");return
		if key==KEY_V:g.action("voice");return
		if key==KEY_F:g.action("finish_logs");return
	if key==KEY_R and g.mode=="failed":g.action("retry");return
	if key in [KEY_1,KEY_2,KEY_3] and g.mode in ["choice","route"]:
		g.action("pick"+str(number-1));return
	if ARROWS.has(key):direction(ARROWS[key])
	elif DIR.has(key):direction(DIR[key])
	elif go:g.action(g.hud.confirm())

func tap(token:int,px:Vector2,down:bool)->void:
	if not down:
		var aim_drag_dist:float=_aim_drag.get(token,Vector2.ZERO).length()
		if token==_aim_down_token:
			if not _aim_down_was_latched and not _aim_down_fired and (g.clock-_aim_down_at)<.28 and aim_drag_dist<14. and armed():
				aim_latch=true
			_aim_down_token=-1
		if fingers.get(token,"")=="take_drop":_take(token,false)
		_aim_drag.erase(token)
		_touch_position.erase(token)
		active.erase(token)
		fingers.erase(token)
		if token==stick_id:stick_id=-1;stick=Vector2.ZERO
		if token==look_id:look_id=-1
		return
	_touch_position[token]=px
	var v:Vector2=g.hud.to_local_ui(px)
	var action:String=g.hud.hit(v)
	if action!="":
		fingers[token]=action
		if token<=-40 and action in ["attack","aim"] and (armed() or turret()):
			_aim_drag[token]=Vector2.ZERO
		if token<=-40 and action=="aim" and armed() and not turret():
			_aim_down_token=token
			_aim_down_at=g.clock
			_aim_down_was_latched=aim_latch
			_aim_down_fired=false
			if aim_latch:aim_latch=false
		elif action=="attack" and _aim_down_token!=-1:
			_aim_down_fired=true
		elif action in ["dodge","reload","switch","blade_slot","knife","guard","heavy","special","ultimate","pause"]:
			aim_latch=false
		_begin(action,token)
		return
	if g.mode=="fight" or walking() or roof() or sailing():
		# Touch tokens are negative. Only -1 is free. Never hand a second
		# movement finger to the camera, even if it crosses the centre.
		if not turret() and v.x<g.hud.w*.5:
			if stick_id==-1:
				stick_id=token;stick_center=v;stick=Vector2.ZERO
				if roof():g.manual()
		elif look_id==-1:look_id=token
	elif g.mode=="film":g.action("next")

func feed(e:InputEvent)->void:
	# Ignore compatibility mouse events from WebViews while touching the
	# screen. A genuine mouse click after release still works on hybrids.
	if e is InputEventMouse and touch:
		if e is InputEventMouseMotion or e.device==InputEvent.DEVICE_ID_EMULATION:return
		if stick_id!=-1 or look_id!=-1 or not _aim_drag.is_empty():return
	if g.mode=="locker":
		g.locker.feed(g,e)
		return
	if e is InputEventKey:_key(e);return
	if e is InputEventScreenTouch:
		if not touch:_release_cursor()
		touch=true;pad=false
		if e.canceled and _aim_down_token==-e.index-40:_aim_down_token=-1
		tap(-e.index-40,e.position,e.pressed and not e.canceled)
	elif e is InputEventScreenDrag:
		var token:int=-e.index-40
		# Keep a separate origin for every finger. Some WebViews report
		# the second contact's first delta from (0,0) or from another thumb.
		if not _touch_position.has(token):return
		var drag_px:Vector2=e.position-_touch_position[token]
		_touch_position[token]=e.position
		if token==stick_id:
			var pos_ui:Vector2=g.hud.to_local_ui(e.position)
			var offset:Vector2=pos_ui-stick_center
			if offset.length()>92.:
				stick_center+=offset.normalized()*(offset.length()-92.)
				stick_center.x=clampf(stick_center.x,56.,maxf(56.,g.hud.w*.44))
				stick_center.y=clampf(stick_center.y,110.,maxf(110.,g.hud.h-56.))
				offset=pos_ui-stick_center
			stick=(offset/65.).limit_length()
		elif (armed() or turret()) and (token==look_id or _aim_drag.has(token)):
			# A thumb may adjust the sight without ever leaving the trigger.
			# Discard only the first couple of physical pixels of button wobble.
			if _aim_drag.has(token):
				var travel:Vector2=_aim_drag[token]
				_aim_drag[token]=travel+drag_px
				if travel.length()<2.5 and _aim_drag[token].length()<2.5:return
			orbit+=drag_px*(1.21 if token==look_id else 1.)
		elif token==look_id:look_delta+=drag_px/maxf(.48,g.hud.ui_scale)
	elif e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if not e.pressed:return
			if g.mode=="passage" or (g.mode in ["fight","walk"] and g.fight.sim.weapons_ready):
				g.action("wheel_next" if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else "wheel_prev")
			elif g.mode in ["library","channel"]:g.action("page_prev" if e.button_index==MOUSE_BUTTON_WHEEL_UP else "page_next")
			elif g.mode in ["journal","logs","comic_read"]:direction(Vector2.UP if e.button_index==MOUSE_BUTTON_WHEEL_UP else Vector2.DOWN)
			return
		var token:int=-4-e.button_index
		if not e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT:left_click=false
			if e.button_index==MOUSE_BUTTON_RIGHT:
				drag=false
				_ads_button=false
			tap(token,e.position,false)
			return
		pad=false
		touch=false
		if g.mode in ["fight","walk","passage"]:
			var sim=g.passage.arms.sim if g.mode=="passage" else g.fight.sim
			if e.button_index==MOUSE_BUTTON_XBUTTON1 or e.button_index==MOUSE_BUTTON_RIGHT and sim.player.hand=="knife":
				_begin("guard",token)
				return
		if armed() or turret():
			sync_mouse()
			if e.button_index==MOUSE_BUTTON_LEFT:
				left_click=true
				_begin("attack",token)
			elif e.button_index==MOUSE_BUTTON_RIGHT:
				_ads_button=true
				_begin("aim",token)
			return
		pointer=e.position
		var choice:String=g.hud.hit(g.hud.to_local_ui(e.position))
		if e.button_index==MOUSE_BUTTON_LEFT:
			if choice!="":tap(token,e.position,true)
			elif g.mode=="fight":_begin("attack",token)
			elif g.mode=="film":g.action("next")
			elif roof():_begin("jump",token)
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if g.mode=="fight":_begin("aim",token)
			elif roof() or walking():drag=true
			elif g.mode!="film":g.back()
	elif e is InputEventMouseMotion:
		if (armed() or turret()) and e.relative.length_squared()>.00001 and stick_id==-1 and _aim_drag.is_empty():
			touch=false;pad=false
			sync_mouse()
			orbit+=e.relative
			return
		pointer=e.position
		g.hud.hover(g.hud.to_local_ui(e.position))
		if drag or (g.mode=="fight" and e.button_mask&MOUSE_BUTTON_MASK_MIDDLE):
			look_delta+=e.relative/maxf(.45,g.hud.ui_scale)
	elif e is InputEventJoypadButton:
		var b:int=e.button_index
		var token:int=-100-b
		if not e.pressed:
			active.erase(token)
			if b==JOY_BUTTON_A:_take(token,false)
			return
		if not pad:_release_cursor()
		pad=true;pad_id=e.device
		if b==JOY_BUTTON_A and (g.mode=="fight" or walking()) and _take(token,true):return
		if b==JOY_BUTTON_DPAD_DOWN and _operation():g.action("command");return
		if b==JOY_BUTTON_RIGHT_STICK and _operation():g.action("smoke");return
		if g.mode=="fight" and g.fight and g.fight.get("infiltrating")==true:
			if b==JOY_BUTTON_RIGHT_STICK:g.action("crouch");return
			if b==JOY_BUTTON_DPAD_DOWN:g.action("distract");return
			if b==JOY_BUTTON_A and g.prompt()!="":g.action("breach");return
		if b==JOY_BUTTON_DPAD_RIGHT and g.mode=="fight" and g.fight and (not g.fight.is_range or _lesson()) and g.fight.sim.wall.near(g.fight.sim):
			g.action("cover");return
		if b==JOY_BUTTON_A and ((walking() or g.mode=="fight") and g.prompt()!="" or (g.mode=="work" and g.job.done)):
			g.action("breach");return
		if sailing():
			if g.job_id=="overwatch" and b in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT]:
				g.work_command("air"+str(1+[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT].find(b)))
				return
			if PAD_DIR.has(b):active[token]=["job_port","job_starboard","job_go","job_trim"][[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN].find(b)];g.manual();return
			if b==JOY_BUTTON_Y:g.work_command("swap");return
			if b==JOY_BUTTON_RIGHT_SHOULDER and turret():_begin("attack",token);return
			if b==JOY_BUTTON_A:g.work_command("ok");return
		if b==JOY_BUTTON_START:g.action("pause");return
		if b==JOY_BUTTON_RIGHT_STICK and (roof() or (walking() or g.mode=="fight")):g.action("center");return
		if g.mode=="fight" or walking():
			if b==JOY_BUTTON_DPAD_LEFT:
				g.action("cycle")
			elif b==JOY_BUTTON_DPAD_DOWN:g.action("blade_slot")
			elif PAD.has(b):_begin(PAD[b],token)
		elif g.mode=="work":
			if roof() and b==JOY_BUTTON_A:_begin("jump",token)
			elif roof() and b in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:_begin("run",token)
			elif b==JOY_BUTTON_B:g.back()
			elif b==JOY_BUTTON_A:g.work_command("ok")
			elif b==JOY_BUTTON_X:g.action("retry")
			elif b==JOY_BUTTON_Y:g.action("hint")
			elif b==JOY_BUTTON_BACK or b==JOY_BUTTON_RIGHT_SHOULDER:g.action("coach")
			elif PAD_DIR.has(b) and not roof():direction(PAD_DIR[b])
		elif b==JOY_BUTTON_B:g.back()
		elif g.mode=="comic_read" and b in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			g.action("prev" if b==JOY_BUTTON_LEFT_SHOULDER else "next")
		elif g.mode in ["library","channel"] and b in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			g.action("page_prev" if b==JOY_BUTTON_LEFT_SHOULDER else "page_next")
		elif g.mode=="logs" and b==JOY_BUTTON_Y:g.action("inspect")
		elif g.mode=="logs" and b==JOY_BUTTON_RIGHT_SHOULDER:g.action("swap")
		elif b==JOY_BUTTON_X and g.mode in ["film","logs"]:g.action("voice")
		elif b==JOY_BUTTON_Y and g.mode in ["film","comic_read"]:g.action("skip")
		elif b==JOY_BUTTON_A:
			if g.mode in ["film","logs","walk","comic_read"]:g.action("breach" if g.mode=="walk" else "next")
			else:g.action(g.hud.confirm())
		elif PAD_DIR.has(b):direction(PAD_DIR[b])
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value)>.27:pad=true;pad_id=e.device
func axis(v:Vector2)->Vector2:
	var len:=v.length()
	if len<.21:return Vector2.ZERO
	return v.normalized()*clampf((len-.21)/.77,0.,1.)
func poll()->void:
	if pad_id<0:return
	if not Input.get_connected_joypads().has(pad_id):
		_take(-100-JOY_BUTTON_A,false)
		if g.mode=="locker":g.locker.cancel_holds(g)
		pad_axis=Vector2.ZERO;pad_look=Vector2.ZERO;pad_id=-1
		for key in active.keys():
			if key<=-92:active.erase(key)
		pad=false
		return
	if g.mode=="locker":return
	var v:=axis(Vector2(Input.get_joy_axis(pad_id,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad_id,JOY_AXIS_LEFT_Y)))
	pad_look=axis(Vector2(Input.get_joy_axis(pad_id,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad_id,JOY_AXIS_RIGHT_Y)))
	if g.mode=="fight" or walking() or roof() or sailing():
		pad_axis=v
		if (roof() or sailing()) and v.length()>.25:g.manual()
	elif v.length()>.53 and not tripped:
		tripped=true
		if absf(v.x)>absf(v.y):direction(Vector2(signf(v.x),0.))
		else:direction(Vector2(0.,signf(v.y)))
	elif v.length()<.23:tripped=false
	if g.mode!="fight" and not walking() and not turret():return
	var right:=Input.get_joy_axis(pad_id,JOY_AXIS_TRIGGER_RIGHT)>.51
	if not trigger and right:_begin("attack",-92)
	if not right:active.erase(-92)
	trigger=right
	if Input.get_joy_axis(pad_id,JOY_AXIS_TRIGGER_LEFT)>.51:active[-93]="aim"
	else:active.erase(-93)
