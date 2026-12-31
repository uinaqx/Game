## Link 13 and the pump gallery share one live camera, not two load events.
## All walking, gun traces and decals are local to the path. The landing
## translation is applied only for presentation, never to weapon simulation.
extends RefCounted

const Lift=preload("res://crossing/gondola.gd")
const Link=preload("res://world/link_walk.gd")
const Gait=preload("res://cast/op_gait.gd")
const PAD:=Vector3(.0,.525,1.269)
const STOW:=.68
const PAN:=.93

var boarding:=false
var path:Link
var car:Lift
var _anchor:Vector3
var _entry:Transform3D
var _end:Transform3D
var _feet:Vector3
var _elapsed:=.0
var _steps:=.0
var _yaw:=.0
var _enter:=.0
var _fov:=52.5
var _ride_fov:=45.
var _riding:=false
var _hand:="rifle"
var _closing:=false
var _last_time:=.0
var _ratio:=.0
var _limit:Rect2

func attach(g)->void:
	path=g.passage
	var camera:Camera3D=g.cam
	var env:=camera.environment
	var view:=camera.global_transform
	var angle:=camera.fov
	car=g.transfer.collect_job(g,"gondola")
	if not car:
		car=Lift.new()
		car.difficulty=int(g.shelf.prefs.difficulty)
		car.reduced=bool(g.shelf.prefs.reduced)
		g.add_child(car)
		car.setup(camera,0,0,int(g.shelf.prefs.quality))
	car.first_contact=int(g.run.get("hot_from",-1))<0
	car.cue.connect(g._cue)
	_end=camera.global_transform
	_ride_fov=camera.fov
	camera.environment=env
	camera.global_transform=view
	camera.fov=angle
	_ratio=camera.get_viewport().get_visible_rect().size.aspect()
	_hand=path.arms.sim.player.hand
	# A shared combat deck is normally open at its far end. This one ends
	# at a moving cabin, so crossing the lip requires the boarding action.
	_limit=Rect2(-2.2,path.destination().z-2.94,4.4,2.94)
	_guard_lip()
	path.advance(.0,Vector2.ZERO,Vector2.ZERO,false)
	path.anchor(PAD)
	_anchor=path.position
	camera.global_position+=_anchor
	car.works.boarding(.0,_hand)
	car.works.gate(1.)

func _guard_lip()->void:
	if _limit not in path._walls:path._walls.append(_limit)

func before(g)->void:
	# Keep spherical audio, muzzle sockets, aim rays and collision in the
	# same coordinates used by this deck before it was anchored.
	g.cam.global_position-=_anchor
	path.position=Vector3.ZERO

func follow(g)->void:
	path.position=_anchor
	g.cam.global_position+=_anchor

func start(g)->void:
	if boarding or _riding:return
	boarding=true
	g.controls.reset()
	_entry=g.cam.global_transform
	_fov=g.cam.fov
	_feet=path.actor.global_position
	_hand=path.arms.sim.player.hand
	_yaw=path.facing
	_enter=clampf(_feet.distance_to(car.works.rider.global_position)*.25,.58,.93)
	path.arms.scope=.0
	path.arms.magnify=.0
	path.actor.visible=true
	path.actor.shoulder(1.)
	g._cue("release_lock",.57,.87)
	g._cue("winch",.79,.85)

func _walk(g,dt:float,t:float)->void:
	var to:=car.works.rider.global_position
	var at:=_feet.lerp(to,t)
	at.x=lerpf(_feet.x,to.x,smoothstep(.0,.54,t))
	var actor=path.actor
	var speed:=minf(5.4,at.distance_to(actor.global_position)/maxf(.0001,dt))
	var axis:=Vector2(.0,-speed)
	path.cycle=fposmod(path.cycle+dt*Gait.cadence(axis),1.)
	actor.global_position=at
	actor.rotation.y=lerp_angle(_yaw,-PI*.5,smoothstep(.32,.99,t))
	actor.locomotion(axis,path.cycle,.0,_anchor)
	actor.blend_step(dt)
	actor.pose("run" if _hand=="knife" else "carry",path.cycle,speed/5.4)
	_steps+=dt*speed
	if _steps>.76:
		_steps-=.76
		g._cue("ironstep",.57,.94)
	path.surface.set_shader_parameter("player",actor.position)

func travel(g,dt:float)->bool:
	_elapsed+=dt
	var camera:Camera3D=g.cam
	var ratio:=camera.get_viewport().get_visible_rect().size.aspect()
	if not is_equal_approx(ratio,_ratio):refresh(g)
	var step:=smoothstep(.0,_enter,_elapsed)
	var stow:=smoothstep(_enter,_enter+STOW,_elapsed)
	var pull:=smoothstep(_enter+STOW*.57,_enter+STOW+PAN,_elapsed)
	path.clock+=dt
	path.branch.tick(path,dt)
	path.arms.effect.tick(dt)
	path.surface.set_shader_parameter("clock",path.clock)
	if _elapsed<_enter:
		car.works.gate(1.-smoothstep(.0,.31,_elapsed))
		_walk(g,dt,step)
	else:
		if not _closing:
			_closing=true
			path.actor.hide()
			g._cue("metal",.62,.91)
		car.works.boarding(maxf(.001,stow),_hand)
		path.surface.set_shader_parameter("player",car.works.cabin.global_position-_anchor)
		if pull>.0:path._air.hide()
	path.surface.set_shader_parameter("ride_view",pull)
	var narrow:=1.-smoothstep(.6,1.44,camera.get_viewport().get_visible_rect().size.aspect())
	var eye:=Vector3(1.06,2.543,4.81+.92*narrow)
	var close:=Transform3D(Basis.looking_at(Vector3(.0,1.73,.0)-eye),eye)
	camera.global_transform=_entry.interpolate_with(close,step).interpolate_with(_end,pull)
	camera.fov=lerpf(lerpf(_fov,52.5+narrow*18.,step),_ride_fov,pull)
	return pull>=1.

func finish(g)->void:
	boarding=false
	_riding=true
	g.passage=null
	g.job=car
	g.job_id="gondola"
	g._cue("latch",.67,.91)
	track(g)

func retry(g)->void:
	car.rewind(int(g.run.get("hot_from",-1))<0)
	_last_time=.0
	track(g)

func track(_g)->void:
	path.surface.set_shader_parameter("player",car.works.cabin.global_position-_anchor)
	path.surface.set_shader_parameter("ride_view",1.)
	var dt:=maxf(.0,car.clock-_last_time)
	_last_time=car.clock
	path.clock+=dt
	path.surface.set_shader_parameter("clock",.0 if path.low_motion else path.clock)
	path.branch.tick(path,dt)

func refresh(g)->void:
	if not is_instance_valid(car):return
	_ratio=g.cam.get_viewport().get_visible_rect().size.aspect()
	if _riding:
		path.refresh_detail(int(g.shelf.prefs.quality),bool(g.shelf.prefs.reduced))
		track(g)
		return
	var camera:Camera3D=g.cam
	var view:=camera.global_transform
	var angle:=camera.fov
	car.reduced=bool(g.shelf.prefs.reduced)
	car.refresh_detail(int(g.shelf.prefs.quality))
	car.tick(.0)
	_guard_lip()
	if not _closing:car.works.gate(1.-smoothstep(.0,.31,_elapsed))
	_end=camera.global_transform
	_ride_fov=camera.fov
	camera.global_transform=view
	camera.fov=angle

func close()->void:
	if is_instance_valid(path) and _riding:path.free()
	if is_instance_valid(car) and not _riding:car.free()
	path=null
	car=null
