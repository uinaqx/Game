## Service rooms around the four crossings. A switch changes the actual
## machine, its sound and its light. The main walk remains open throughout.
extends RefCounted
const Dry=preload("res://world/cross_dry.gd")
const Moor=preload("res://world/cross_skiff.gd")
const Rail=preload("res://world/cross_rail.gd")
const Deck=preload("res://world/cross_terminal.gd")
const WAYS:={11:Dry,12:Moor,13:Rail,14:Deck}
const MIX:={11:"quay",12:"underdock",13:"shaft",14:"hoist"}
const CONTROLS:={
	11:["拉下水泵制动杆","松开制动杆"],
	12:["关掉引航灯","打开引航灯"],
	13:["接通检修灯","关掉检修灯"],
	14:["关闭蒸汽阀","打开蒸汽阀"]
}
var walks:Array[Rect2]=[]
var panel:=Vector3.INF
var serial:=0
var changed:=false
var _animated:MeshInstance3D
var _switch:MeshInstance3D
var _mix:=.0
var _rotor:=.0
var _running:=1.
var _lifted:=false
var _last_click:=-1.

func _init(id:int)->void:
	serial=id
	match serial:
		11:
			panel=Dry.LEVER_AT
			var w:=Dry.GALLERY_HALF
			var x:=Dry.GALLERY_X
			var a:=Dry.NEAR_Z
			var b:=Dry.FAR_Z
			walks.assign([Rect2(.0,a-w,x+w,2.*w),Rect2(x-w,b-w,2.*w,a-b+2.*w),Rect2(.0,b-w,x+w,2.*w)])
		12:
			panel=Moor.SIGNAL
			walks.append(Moor.GALLERY)
		13:
			panel=Rail.PANEL_AT
			walks.assign(Rail.SIDE_WALKS)
		14:
			panel=Deck.PANEL_AT
			walks.assign(Deck.SIDE_WALKS)

func make():
	return WAYS[serial].new()

func room(point:Vector2,r:float)->bool:
	for walk in walks:
		if walk.grow(-r).has_point(point):return true
	return false

func _piece(path,old:MeshInstance3D,mesh:ArrayMesh,origin:Vector3)->MeshInstance3D:
	if not is_instance_valid(old):
		old=path._solid(mesh)
	else:old.mesh=mesh
	old.position=origin
	return old

func assemble(path)->void:
	var kit=path.kit
	var target:=Vector3.ZERO
	match serial:
		11:
			_animated=_piece(path,_animated,kit.pump_rotor(),Dry.PUMP_AT)
			_switch=_piece(path,_switch,kit.pump_lever(),panel)
			target=Dry.PUMP_AT+Vector3.UP*.74
		12:
			_animated=_piece(path,_animated,kit.shutter(),Vector3(.0,2.05,Moor.SHUTTER_Z))
			_switch=_piece(path,_switch,kit.signal_lamp(),panel)
			target=panel-Vector3.RIGHT*.45
		13:
			_animated=_piece(path,_animated,kit.impeller(),Rail.LAMP_AT)
			_switch=_piece(path,_switch,kit.panel_light(),panel)
			target=Rail.LAMP_AT+Vector3.BACK*2.
		14:
			_animated=_piece(path,_animated,kit.valve(),panel)
			target=Deck.VENT_AT
	_animated.name="Machinery"
	if _switch:_switch.name="Control"
	path.surface.set_shader_parameter("plant_at",target)
	tick(path,.0)

func restore(path,enabled:bool)->void:
	changed=enabled
	_mix=float(changed)
	_running=1.-_mix
	tick(path,.0)

func within(pos:Vector3)->bool:
	return (pos-panel).slide(Vector3.UP).length_squared()<=2.16

func prompt(pos:Vector3)->String:
	return CONTROLS[serial][int(changed)] if within(pos) else ""

func toggle(path)->bool:
	if not within(path.pos) or path.clock-_last_click<.29:return false
	_last_click=path.clock
	changed=not changed
	path._play("switch",.84,.91 if changed else 1.09)
	match serial:
		11:path._play("brake" if changed else "motor",.8,.92)
		12:path._play("tick" if changed else "tone",.51,1.11)
		13:path._play("motor" if changed else "metal",.76,.92)
		14:path._play("brake" if changed else "release_lock",.7,.77)
	return true

func tick(path,dt:float)->void:
	var old:=_mix
	_mix=move_toward(_mix,float(changed),dt*(1.8 if serial==14 else 3.7))
	var t:=smoothstep(.0,1.,_mix)
	var brightness:=t
	match serial:
		11:
			_running=move_toward(_running,1.-t,dt*.92)
			_switch.rotation.z=lerpf(-.55,.81,t)
			if dt>.0 and old<.9 and _mix>=.9:path._play("metal",.81,.68)
			if not path.low_motion:_rotor=fposmod(_rotor+dt*(2.82*_running),TAU)
			_animated.rotation.y=_rotor
		12:
			if not _lifted and path.clock>=.12:
				_lifted=true
				path._play("gate_rise",.76,.78)
			_animated.position.y=2.05+1.55*smoothstep(.05,1.53,path.clock)
			brightness=1.-t
			_switch.visible=_mix<.38
		13:
			if not path.low_motion:_rotor=fposmod(_rotor+dt*(.76+t*.44),TAU)
			_animated.rotation.z=_rotor
			_switch.visible=_mix>.15
		14:
			_animated.rotation.z=-4.4*t
			if path._air and path._air.mat:path._air.mat.set_shader_parameter("flow",1.-t)
	path.surface.set_shader_parameter("plant",brightness)
