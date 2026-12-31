## One vehicle column, field platoon and local artillery scene for both seats.
extends Node3D
const Motor=preload("res://front/motor_pool.gd")
const Front=preload("res://front/warfront.gd")
const Platoon=preload("res://front/platoon_view.gd")
var pool:=Motor.new()
var sky
var unit
var _audio
var _lead:MeshInstance3D
var _streaks:=ImmediateMesh.new()
var _material:=StandardMaterial3D.new()
var _initialized:=false
var station
var pursuit
var _piece:=0

func setup(stage)->void:
	while not build(stage):pass

func build(stage)->bool:
	match _piece:
		0:
			name="Rescue"
			add_child(pool)
			_audio=stage.field_audio
		1:
			if not pool.prepare(stage):return false
			if stage.sim.index==20:
				_piece=6
				return true
		2:
			sky=Front.new()
			add_child(sky)
			sky.cue.connect(_cue)
			sky.setup(stage)
			stage.sim.battle.blast.connect(sky.blast)
		3:
			if stage.sim.index==21:
				station=preload("res://front/road_aid_view.gd").new()
				add_child(station)
				station.setup(stage)
			elif stage.sim.index==22:
				pursuit=preload("res://front/intercept_view.gd").new()
				add_child(pursuit)
				pursuit.setup(stage)
		4:
			unit=Platoon.new()
			add_child(unit)
			unit.setup(stage)
		5:
			_leads()
		_:return true
	_piece+=1
	return _piece==6

func _leads()->void:
	_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo=true
	_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	_lead=MeshInstance3D.new()
	_lead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lead.mesh=_streaks
	add_child(_lead)

func _cue(which:String,p:Vector3,amount:float)->void:
	if not _audio or not _audio._view:return
	var dist:float=p.distance_to(_audio._view.global_position)
	_audio._sound(which,amount*(.91 if which=="overflight" else clampf(.51-dist*.0016,.21,.43)),1.)

func _line(a:Vector3,b:Vector3,w:float,hue:Color)->void:
	var width:=a.direction_to(b).cross(Vector3.UP).normalized()
	if width.length_squared()<.01:width=Vector3.RIGHT
	for axis in [width,width.cross(a.direction_to(b))]:
		for i:int in [0,1,2,0,2,3]:
			_streaks.surface_set_color(hue if i<2 else hue.darkened(.48))
			var offset:Vector3=axis*w*(1. if i in [0,3] else -1.)
			_streaks.surface_add_vertex((a if i<2 else b)+offset*(1. if i<2 else .18))

func _artillery(b,steady:bool)->void:
	_streaks.clear_surfaces()
	var tagged:bool=b.flight!=null and b.flight.mark>=.0 and b.flight.clock-b.flight.mark>.34
	var salvo:bool=b.flight!=null and b.flight._last_round and b.flight.exit_at<.0 and not tagged
	if not tagged and not salvo and b.shells.is_empty() and (b.marked<0 or b.incoming>.74):return
	_streaks.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_material)
	if tagged:
		var source:=Vector3(54.,2.6,-124.)
		var tip:Vector3=source.lerp(b.flight.center(),clampf((b.flight.clock-b.flight.mark-.34)/(b.flight.ANSWER-.34),.0,1.))
		_line(tip,tip+tip.direction_to(source)*7.,.164,Color("ffe1a6"))
	if salvo:
		var h=b.flight
		var source:Vector3=h.path(h.LAST_VOLLEY)+Vector3(.0,.6,1.)
		var tip:Vector3=source.lerp(h.SPRAY,clampf((h.clock-h.LAST_VOLLEY)/(11.26-h.LAST_VOLLEY),.0,1.))
		_line(tip,tip+tip.direction_to(source)*5.7,.118,Color("ffca89"))
	for shell in b.shells:
		var u:float=1.-shell.time/shell.span
		var p:Vector3=shell.origin.lerp(shell.at,u)
		_line(p,p+Vector3(shell.origin-p).limit_length(4.6),.064 if steady else .096,Color("ffd4a2"))
	if b.marked>=0 and b.incoming<=.74:
		var at:Vector3=b.tank_center(b.tanks[b.marked])
		var dir:=Vector3(-28.,54.,12.)
		var p:Vector3=at+dir*(b.incoming/.74)
		_line(p,p+dir.normalized()*9.5,.155,Color("ffe6b1"))
	_streaks.surface_end()

func sync(stage,dt:float)->void:
	var sim=stage.sim
	if not _initialized:
		_initialized=true
		if sim.task>0:
			var progress:=float(sim.battle.route_time)
			# The road and checkpoints use seconds since the last hand action.
			if sim.task==2:
				stage.scene._events.clear()
				stage.scene._map.react(0,false)
				stage.scene._map.seek(.0)
				stage.scene._map.react(1,false)
				stage.scene._events.append([.0,1,false])
				stage.scene._map.seek(4.)
				stage.scene._map.react(2,sim.complete)
				stage.scene._events.append([4.,2,sim.complete])
				progress+=4.
			stage.scene.seek(progress)
	pool.sync(stage,dt)
	if station:station.sync(stage,dt)
	if pursuit:
		var flight=sim.battle.flight
		pursuit.fly(flight,stage.reduced)
		var ferry=stage.scene._map._ship
		if ferry and flight.exit_at>=.0:
			ferry.answer(flight.route in ["guns","signal"],flight.clock-flight.exit_at,stage.reduced)
	if sky:
		sky.sync(stage,dt)
		unit.sync(stage,dt)
		_artillery(sim.battle,stage.reduced)
