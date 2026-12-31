## Two observers in one simulation. Neither viewport owns a world, a copy
## of the stream, or an input handler. The window keeps the shared menus.
extends RefCounted

const Optic=preload("res://ui/optic.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const UP:=Vector3.UP
# The reticle reads a borrowed view of the second operator. Never swap
# the actor on the mission object or affect the first player's shot.
var sim:Dictionary={}
var magnify:=.0
const HELP:="阿宁　左杆移动　右杆转向　LT 瞄准　RT 开火　Y 换枪　X 换弹　A 操作　B 闪避"
var active:=false
var device:=-1
var _layer:CanvasLayer
var _views:Array[SubViewport]=[]
var _surfaces:Array[TextureRect]=[]
var _hud:Array[Control]=[]
var _other:Camera3D
var _old_mask:=0
var _disabled:=false
var _vertical:=true
var _analog:=Vector2.ZERO
var _turn:=Vector2.ZERO
var _lt:=false
var _rt:=false
var _held:Dictionary={}
var _edge:Dictionary={}
var _yaw:=.0
var _pitch:=-.016
var _ads:=.0
var _side:=1.
var _shoulder:=1.
var _arm:=4.
var _help:=.0
var _seen:=false

func reset()->void:
	_held.clear()
	_edge.clear()
	_analog=Vector2.ZERO
	_turn=Vector2.ZERO
	_lt=false
	_rt=false

func _can_start(g)->bool:
	return g.desktop and is_instance_valid(g.fight) and g.fight.is_operation and (g.mode=="fight" or g.mode=="pause" and not g.overlay.is_empty() and g.overlay[0].mode=="fight") and not g.fight.sim.lost

func toggle(g,index:int=-1)->void:
	if active:
		detach(g,true)
		g.toast("阿宁交给电脑控制")
		return
	if not _can_start(g):return
	if index<0:
		var pads:=Input.get_connected_joypads()
		if pads.is_empty():
			g.toast("接上手柄，再按 F2 开启本机双人")
			return
		index=pads[0]
	device=index
	join(g)

func join(g)->void:
	if device<0 or active or not _can_start(g):return
	active=true
	reset()
	g.controls.reset()
	g.controls.pad_id=-1
	g.controls.pad=false
	g.controls.touch=false
	g.hud.reset()
	var stage=g.fight
	g.fight.sim.partner.take_control(g.fight.sim,true)
	_help=6.4 if not _seen else .0
	_seen=true
	_ads=.0
	_pitch=-.023
	_yaw=stage.yaw
	_shoulder=1.
	_side=1.
	_arm=4.
	var win:Viewport=g.get_viewport()
	_old_mask=g.cam.cull_mask
	_disabled=win.disable_3d
	_layer=CanvasLayer.new()
	_layer.layer=0
	_layer.name="Fireteam"
	g.add_child(_layer)
	for seat in 2:
		var port:=SubViewport.new()
		port.name="Zhou" if seat==0 else "Shao"
		port.gui_disable_input=true
		port.handle_input_locally=false
		port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		_layer.add_child(port)
		port.world_3d=win.world_3d
		_views.append(port)
		var surface:=TextureRect.new()
		surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
		surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		surface.texture=port.get_texture()
		_layer.add_child(surface)
		_surfaces.append(surface)
		if seat==0:
			g.cam.reparent(port,false)
			g.cam.current=true
		else:
			_other=Camera3D.new()
			_other.environment=g.cam.environment
			_other.near=g.cam.near
			_other.far=g.cam.far
			_other.cull_mask=_old_mask
			port.add_child(_other)
			_other.current=true
		var canvas:=CanvasLayer.new()
		port.add_child(canvas)
		var status=load("res://front/split_hud.gd").new()
		status.g=g
		status.seat=seat
		status.lens=g.cam if seat==0 else _other
		canvas.add_child(status)
		status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_hud.append(status)
	# Both halves cover the display. Don't also render the arena underneath.
	win.disable_3d=true
	resize(g)
	stage.split_view(true)
	_camera(g,.0)
	sync(g)

func detach(g,forget:bool=false)->void:
	if forget:device=-1
	if g.get("locker")!=null:g.locker.ground(g,true,-100-JOY_BUTTON_A,false)
	reset()
	if not active:return
	active=false
	sim.clear()
	magnify=.0
	var win:Viewport=g.get_viewport()
	win.disable_3d=_disabled
	g.cam.reparent(g,false)
	g.cam.current=true
	g.cam.cull_mask=_old_mask
	for h in _hud:h.g=null
	_hud.clear()
	_surfaces.clear()
	_views.clear()
	_other=null
	_layer.free()
	_layer=null
	if is_instance_valid(g.fight) and g.fight.is_operation:
		g.fight.sim.partner.take_control(g.fight.sim,false)
		g.fight.split_view(false)
	g.hud.reset()

func connection(g,id:int,connected:bool)->void:
	if connected or id!=device:return
	if g.mode=="locker" and g.locker.second:g.locker.handle(g,"back")
	if g.get("locker")!=null:g.locker.cancel_holds(g)
	detach(g,true)
	g.toast("手柄已断开，阿宁交给电脑控制")

func resize(g)->void:
	if not active:return
	var win:Viewport=g.get_viewport()
	var pixels:=Vector2i(win.get_visible_rect().size)
	_vertical=pixels.x>=pixels.y*1.36
	var half:=pixels
	if _vertical:half.x=pixels.x>>1
	else:half.y=pixels.y>>1
	var cut:=Vector2i(half.x,0) if _vertical else Vector2i(0,half.y)
	for i in 2:
		var size:Vector2i=(half if i==0 else pixels-cut).maxi(2)
		var port:=_views[i]
		port.size=size
		port.scaling_3d_scale=win.scaling_3d_scale
		port.msaa_3d=win.msaa_3d
		_surfaces[i].position=Vector2(cut*i)
		_surfaces[i].size=Vector2(size)

func sync(g)->void:
	for h in _hud:
		h.visible=g.mode=="fight" and not g.transfer.active
		if h.visible:h.queue_redraw()

func event(g,e:InputEvent)->bool:
	if not g.desktop:return false
	if g.mode=="locker" and active and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		if e.device==device and g.locker.second:g.locker.pad_input(g,e)
		return true
	if e is InputEventKey and (e.keycode==KEY_F2 or e.physical_keycode==KEY_F2) and e.pressed and not e.echo:
		if _can_start(g):toggle(g)
		elif device>=0 and not active:
			detach(g,true)
			g.toast("下次行动由电脑控制阿宁")
		return true
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):return false
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_BACK and e.pressed:
		if _can_start(g) and (device<0 or e.device==device):
			toggle(g,e.device)
			return true
		if e.device==device:
			detach(g,true)
			return true
	if not active:return e.device==device and device>=0
	if e.device!=device:return true
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_START and e.pressed:
		if g.mode in ["fight","pause"]:g.action("pause")
		return true
	if g.mode!="fight":return true
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A and g.get("locker")!=null:
		if g.locker.ground(g,true,-100-JOY_BUTTON_A,e.pressed):return true
	if e is InputEventJoypadMotion:
		match e.axis:
			JOY_AXIS_LEFT_X:_analog.x=e.axis_value
			JOY_AXIS_LEFT_Y:_analog.y=e.axis_value
			JOY_AXIS_RIGHT_X:_turn.x=e.axis_value
			JOY_AXIS_RIGHT_Y:_turn.y=e.axis_value
			JOY_AXIS_TRIGGER_LEFT:_lt=e.axis_value>.34
			JOY_AXIS_TRIGGER_RIGHT:
				if not _rt and e.axis_value>.34:_edge.fire=true
				_rt=e.axis_value>.34
	else:
		if e.pressed and not _held.has(e.button_index):
			match e.button_index:
				JOY_BUTTON_A:_edge.interact=true
				JOY_BUTTON_B:_edge.dodge=true
				JOY_BUTTON_X:_edge.reload=true
				JOY_BUTTON_Y:_edge.cycle=true
				JOY_BUTTON_DPAD_LEFT:_edge.previous=true
				JOY_BUTTON_RIGHT_SHOULDER:_edge.fire=true
				JOY_BUTTON_DPAD_DOWN:_edge.ping=true
				JOY_BUTTON_DPAD_UP:_edge.smoke=true
				JOY_BUTTON_RIGHT_STICK:_side=-_side
		if e.pressed:_held[e.button_index]=true
		else:_held.erase(e.button_index)
	return true

static func _stick(raw:Vector2,dead:float)->Vector2:
	return raw.normalized()*clampf((raw.length()-dead)/(1.-dead),.0,1.)

func before(g,dt:float)->void:
	var mission=g.fight.sim
	_help=maxf(.0,_help-dt)
	var stick:=_stick(_turn,.155)
	var direction:=_stick(_analog,.18)
	var precision:bool=_lt and mission.ally.hand!="knife" and not mission.ally.down and not mission.partner.waiting and mission.ally.reload<=.0 and mission.ally.action not in ["dodge","slide"] and mission.ally.get("switch_time",.0)<=.0
	_ads=Optic.shoulder(_ads,precision,mission.ally.hand,dt)
	_shoulder=move_toward(_shoulder,_side,dt*9.)
	var scale:float=[.7,1.,1.4][int(g.shelf.prefs.look)]
	scale*=Optic.stick(_ads,magnify,_other)*(.34+.66*stick.length())
	_yaw=wrapf(_yaw-stick.x*scale*dt*3.01,-PI,PI)
	_pitch=clampf(_pitch-stick.y*scale*dt*2.15,-1.03,.86)
	_camera(g,dt)
	var ray:Vector3=-_other.global_basis.z
	mission.partner.control(mission,{"move":direction,"look_yaw":_yaw,"look_pitch":_pitch,
		"eye":_other.global_position,"ray":ray,"aim":precision,"mount":_shoulder,
		"cycle":_edge.has("cycle"),"previous":_edge.has("previous"),
		"attack":_rt or _held.has(JOY_BUTTON_RIGHT_SHOULDER) or _edge.has("fire"),
		"run":_held.has(JOY_BUTTON_LEFT_SHOULDER) or _held.has(JOY_BUTTON_LEFT_STICK),
		"interact":_edge.has("interact"),"dodge":_edge.has("dodge"),"reload":_edge.has("reload")})
	if _edge.has("smoke"):mission.toss_screen(1,_other)
	if _edge.has("ping") and not mission.ally.down:
		var place:Vector3=mission.ally.aim_contact
		if not place.is_finite() or mission.ally.aim_zone=="miss":
			var floor_hit=Plane(UP,.0).intersects_ray(_other.global_position,ray)
			place=floor_hit if floor_hit is Vector3 and floor_hit.distance_to(mission.ally.pos)<55. else _other.global_position+ray*28.
		if not mission.battle or not mission.battle.command(mission,1,_other.global_position,ray):mission.command_point(place)
	_edge.clear()

func after(g)->void:
	_camera(g,.0)
	sync(g)

func _camera(g,dt:float)->void:
	var stage=g.fight
	var a:Dictionary=stage.sim.ally
	sim.player=a
	sim._state=a.action
	sim.aim_contact=a.aim_contact
	sim.aim_zone=a.aim_zone
	sim.aim_blocked=a.aim_blocked
	sim.spread=a.spread
	magnify=.0 if a.down or stage.sim.partner.waiting or a.get("switch_time",.0)>.0 else Optic.zoom(sim,_ads,stage.reduced)
	var glass:=smoothstep(.24,.96,magnify)
	var p:Vector3=a.pos
	var body:=p+UP*(.94 if a.down else 1.45)
	var forward:=Vector3.FORWARD.rotated(UP,_yaw)
	var across:=Vector3.RIGHT.rotated(UP,_yaw)
	var narrow:=1.-smoothstep(.49,1.29,Vector2(_views[1].size).aspect())
	var stock:=Optic.mount(a.hand,narrow)
	var back:=lerpf(2.49+.65*narrow,stock.z,_ads)
	var offset:=lerpf(.86-.21*narrow,.61,_ads)*_shoulder
	var high:=lerpf(.72+.14*narrow,stock.y-1.45,_ads)
	var delta:=across*offset+UP*high-forward*back
	var desired:=body+delta.rotated(across,_pitch)
	if glass>.0:desired=desired.lerp(p+UP*1.575+across*.145*_shoulder,glass)
	var safe:Vector3=stage._limit_eye(body,desired,_yaw,_ads)
	var clearance:=body.distance_to(safe)
	_arm=minf(clearance,_arm+dt*(11. if a.hand=="sniper" else 7.))
	var eye:=body+body.direction_to(safe)*_arm
	var target:=body+forward.rotated(across,_pitch)*18.
	var recoil:=.0 if stage.reduced or a.hand=="knife" else float(a.recoil)*float(Arsenal.GUNS[a.hand].kick)*lerpf(.0075,.0014,magnify)
	var view:=eye.direction_to(target).rotated(across,recoil)
	_other.look_at_from_position(eye,eye+view,UP)
	_other.fov=Optic.fov(lerpf(52.5,stock.w,_ads)+23.3*narrow,narrow,magnify)
	_other.set_cull_mask_value(12,_arm>.44 and magnify<.24)
	var hero:Vector3=stage.sim.player.pos+UP*1.31
	var near_point:=Geometry3D.get_closest_point_to_segment(hero,eye,body)
	_other.set_cull_mask_value(13,near_point.distance_to(hero)>.56)

func paint(ui)->void:
	var g=ui.g
	var mid:Vector2=ui.frame.get_center()
	if _vertical:ui.line(mid.x,.0,mid.x,ui.h,Color("10181b"),3.)
	else:ui.line(.0,mid.y,ui.w,mid.y,Color("10181b"),3.)
	if _help>.0 and _help<6.25 and g.line_left<=.0:
		ui.txt(HELP,ui.w*.5,ui.h-32.,18,ui.WHITE,0,ui.w-44.,4)
