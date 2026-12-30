## Two real decks share a handrail and a viewpoint during the splice.
## The carriage is assembled behind its door, one bay per frame. The
## rockets start only after the player can see the full run.
extends RefCounted
const Gait=preload("res://cast/op_gait.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
var route:=0
var ready:=false
var carriage
var _start:Transform3D
var _end:Transform3D
var _start_fov:=52.5
var _end_fov:=52.5
var _feet:=Vector3.ZERO
var _mark:=Vector3.ZERO
var _phase:=.0
var _stride:=0
var _narrow:=.0
var _length:=.0
var _in_time:=.0
var _out_time:=.0
var _tread:=false
var _step:=.0

func begin(g,serial:int)->void:
	route=serial
	_start=g.cam.global_transform
	_start_fov=g.cam.fov
	var ratio:float=g.cam.get_viewport().get_visible_rect().size.aspect()
	_narrow=1.-smoothstep(.6,1.44,ratio)
	if serial==13:
		_feet=g.passage.pos
		_phase=g.passage.cycle
		_mark=g.passage.destination()
		# Settle on the centreline before stepping through the trunnions.
		_in_time=clampf(_feet.distance_to(_mark-Z*1.04)*.214,.557,.712)
		_out_time=.608
	elif serial==14:
		_in_time=.392
		_out_time=.486
	else:
		_in_time=.462
		_out_time=.678

func load_car(g)->void:
	if route!=13 or ready:return
	if not is_instance_valid(carriage):
		carriage=load(g.JOBS.gondola).new()
		carriage.visible=false
		carriage.streaming=true
		carriage.reduced=false
		carriage.difficulty=g.shelf.prefs.difficulty
		carriage.first_contact=g.run.get("hot_from",-1)<0
		g.add_child(carriage)
		carriage.setup(g.cam,0,0,int(g.shelf.prefs.quality))
		return
	var camera:Camera3D=g.cam
	var shot:=camera.global_transform
	var angle:=camera.fov
	ready=carriage.build_step()
	camera.global_transform=shot
	camera.fov=angle

func collect():
	var result=carriage
	carriage=null
	return result

func close()->void:
	if is_instance_valid(carriage):carriage.free()
	carriage=null

func _aim(eye:Vector3,target:Vector3)->Transform3D:
	return Transform3D(Basis.looking_at(target-eye,Y),eye)

func _stage(g,feet:Vector3,angle:float,pace:float,dt:float)->void:
	var path=g.passage
	var actor=path.actor
	actor.position=feet
	actor.rotation.y=angle
	var axis:=Vector2(.0,-pace)
	_phase=fposmod(_phase+dt*Gait.cadence(axis),1.)
	actor.locomotion(axis,_phase)
	actor.blend_step(dt)
	actor.pose("run" if actor.loadout=="knife" else "carry",_phase,clampf(pace/5.,.0,1.))
	path.clock+=dt
	path.surface.set_shader_parameter("player",feet)
	path.surface.set_shader_parameter("clock",path.clock)
	path.branch.tick(path,dt)
	path._air.seek(path.clock,false)
	path.arms.effect.tick(dt)
	_step+=dt*pace
	if _step>.924:
		_step-=.924
		_stride+=1
		g._cue("ironstep" if _stride%2 else "ironstep_b",.59,1.02 if _stride%2 else .94)

func _cage(origin:Vector3)->Transform3D:
	return _aim(origin+Vector3(1.06,2.018,4.81+.92*_narrow),origin+Y*1.205)

func approach(g,t:float,dt:float)->bool:
	var u:=smoothstep(.0,_in_time,t)
	var camera:Camera3D=g.cam
	var aimed:=_start
	var fov:=52.5+_narrow*18.
	if route==13:
		var before:Vector3=g.passage.actor.position
		var at:=_feet.lerp(_mark-Z*1.11,u)
		at.x=_feet.x*(1.-smoothstep(.0,_in_time*.48,t))
		var lean:=smoothstep(.41,.79,u)
		var yaw:=lerp_angle(g.passage.facing,-PI*.5,lean)
		_stage(g,at,yaw,minf(6.42,at.distance_to(before)/dt),dt)
		aimed=_cage(_mark-Z*1.269)
		if u>.81 and not _tread:g._cue("metal",.79,.92);_tread=true
		if t<_in_time or not ready:
			camera.global_transform=_start.interpolate_with(aimed,u)
			camera.fov=lerpf(_start_fov,fov,u)
			return false
	elif route==14:
		var cabin:Vector3=g.job.works.cabin.position+Y*.335
		aimed=_aim(cabin+Vector3(2.61,2.72,6.77+_narrow*2.),cabin+Vector3(.0,1.02,-1.49))
	else:
		var harbor=g.job.view
		var to:Transform3D=harbor.frame(g.job.course)
		aimed=to*_aim(Vector3(1.23,4.17,.68),Vector3(.0,1.87,-9.02))
	camera.global_transform=_start.interpolate_with(aimed,u)
	camera.fov=lerpf(_start_fov,fov,u)
	return t>=_in_time

func arrived(g)->void:
	_end=g.cam.global_transform
	_end_fov=g.cam.fov
	_start_fov=52.5+_narrow*18.
	_step=.0
	if route==13:
		_start=_cage(Y*.525)
		g._cue("release_lock",.57,.87)
	elif route==14:
		_length=1.48
		_start=_aim(Vector3(1.39,2.08,1.71),Vector3(.0,1.28,.834))
	else:
		_length=3.68
		_start=_aim(Vector3(1.23,3.24,7.712),Vector3(.0,.94,-.17))
	if route!=13:
		_feet=g.passage.pos
		_phase=g.passage.cycle
		_stage(g,_feet+Z*_length,.0,.0,.0)
	g.cam.global_transform=_start
	g.cam.fov=_start_fov

func leave(g,t:float,dt:float)->bool:
	var u:=smoothstep(.0,_out_time,t)
	var camera:Camera3D=g.cam
	if route!=13:
		var x:=minf(1.,t/_out_time)
		var travel:=x+x*x-x*x*x
		var speed:=(1.+x*2.-x*x*3.)*_length/_out_time
		_stage(g,_feet+Z*(_length*(1.-travel)),.0,speed,dt)
		g.passage.cycle=_phase
	camera.global_transform=_start.interpolate_with(_end,u)
	camera.fov=lerpf(_start_fov,_end_fov,u)
	return t>=_out_time
