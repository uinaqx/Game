## The doors are rebuilt around the new spawn in the same local frame.
## A player and a camera cross the sill, with combat held until control
## returns. The two complete sets need never be drawn at the same time.
extends Node3D
const Exposure=preload("res://world/exposure.gd")
const Gait=preload("res://cast/op_gait.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DURATION:=.536
var _parts:Array[Node3D]=[]
var _shot:Transform3D
var _fov:=.0
var _start:=Vector3.ZERO
var _phase:=.0
var _mat:ShaderMaterial
var _env:Environment
var _arrival_color:Color
var _arrival_energy:float
var _previous:=.0
var _landed:=false
var _place:=0
var _time:=.0
var _side:=1.
var _local:Transform3D

func _mesh(data:ArrayMesh)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.material_override=_mat
	piece.layers=2
	piece.mesh=data
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

func setup(g,old:Dictionary)->void:
	_env=g.cam.environment
	if _env:
		_arrival_color=_env.ambient_light_color
		_arrival_energy=_env.ambient_light_energy
	_place=old.id
	var shot:Camera3D=g.cam
	var stage=g.fight
	_shot=shot.global_transform
	_fov=shot.fov
	_start=stage.sim.player.pos
	_phase=old.phase
	_side=old.get("side",1.)
	_time=old.clock
	_mat=old.material
	_mat.set_shader_parameter("threshold",true)
	_mat.set_shader_parameter("access",1.)
	var to:Vector3=old.exit
	_local=Transform3D(Basis(Y,PI if _place==4 else .0),to)
	_mat.set_shader_parameter("sill",Vector4(to.x,to.y,to.z,-1. if _place==4 else 1.))
	_mesh(old.shell).transform=_local.affine_inverse()
	for leaf in old.leaves:_parts.append(_mesh(leaf))
	present(g,.0)

func _restore_exposure()->void:
	if not _env:return
	_env.ambient_light_color=_arrival_color
	_env.ambient_light_energy=_arrival_energy
	_env=null

func _exit_tree()->void:
	_restore_exposure()

func present(g,t:float)->void:
	# Only the shared actor lighting changes. Static geometry retains the
	# landing material and its own probe coordinates through the swap.
	if _env:
		var adapt:=smoothstep(.0,DURATION,t)
		_env.ambient_light_color=Exposure.WALK_COLOR.lerp(_arrival_color,adapt)
		_env.ambient_light_energy=lerpf(Exposure.WALK_ENERGY,_arrival_energy,adapt)
		if t>=DURATION:_restore_exposure()
	var dt:=maxf(.0,t-_previous)
	_previous=t
	var u:=smoothstep(.0,.312,t)
	var travel:=smoothstep(.041,DURATION,t)
	var push:=smoothstep(.16,DURATION,t)
	var origin:=_start+Z*1.17
	position=origin+Z*(3.97*push)+Y*.022
	var to_landing:=_local*global_transform.affine_inverse()
	_mat.set_shader_parameter("to_landing",to_landing)
	if _parts.is_empty():_mat.set_shader_parameter("reveal",smoothstep(.0,.139,t))
	for j in _parts.size():
		_parts[j].position=Vector3((j*2.-1.)*(.625+u*1.36),0.,-.31)
	_mat.set_shader_parameter("clock",_time+t)
	var hero=g.fight.actors[0]
	hero.position=_start+Z*(1.89*(1.-travel))
	hero.rotation.y=lerp_angle(0.,g.fight.sim.player.yaw,push)
	var speed:=minf(5.42,2.742*(1.-travel)+4.51*4.*travel*(1.-travel))
	_phase=fposmod(_phase+dt*Gait.cadence(Vector2(.0,-speed)),1.)
	hero.locomotion(Vector2(.0,-speed),_phase)
	hero.blend_step(dt)
	hero.pose("run" if hero.loadout=="knife" else "carry",_phase,1.)
	_mat.set_shader_parameter("player",to_landing*hero.position)
	if not _landed and t>.226:
		g._cue("ironstep_b" if _place in [1,2,3,4,8,9,11,12,14] else "step_b",.62,.97)
		_landed=true
	var eye:=origin+Vector3(.91*_side,2.12,3.20)
	var look:=origin+Vector3(.0,1.31,-11.28)
	var frame:=Transform3D(Basis.looking_at(look-eye,Y),eye)
	var view:Camera3D=g.cam
	view.global_transform=frame.interpolate_with(_shot,smoothstep(.027,DURATION,t))
	view.fov=lerpf(52.5,_fov,push)
	if t>=DURATION:
		g.fight.sim.player.walk=_phase
		g.fight.visual(.0)
