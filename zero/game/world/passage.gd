extends Node3D
const Exposure=preload("res://world/exposure.gd")
const Cast=preload("res://world/link_runner.gd")
const Gait=preload("res://cast/op_gait.gd")
const Kit=preload("res://world/passage_clinic.gd")
const Parts=preload("res://world/passage_build.gd")
const Air=preload("res://world/passage_air.gd")
const Y=Vector3.UP
const BERTH:=Vector3(.0,-.764,-33.79)
const BODY:=.368
var camera:Camera3D
var actor:Cast
var other:Cast
var pos:=Vector3(.0,.0,.0)
var velocity:=Vector3.ZERO
var yaw:=.0
var pitch:=.0
var facing:=.0
var cycle:=.0
var clock:=.0
var open:=false
var open_t:=.0
var medical:=false
var sun:DirectionalLight3D
var boat:MeshInstance3D
var kit:Kit
var surface:=ShaderMaterial.new()
var panels:Array[MeshInstance3D]=[]
var _cue:Callable
var arms:=preload("res://world/travel_weapon.gd").new()
var _weather:=Air.new()
var _sky:=ShaderMaterial.new()
var _moving_sky:=false
var _inside:Array[MeshInstance3D]=[]
var _air_profile:Environment
var _light_mix:=-1.
var _phase:=.0
var runner_z:=-7.
var _disappear:=false
var low_motion:=false

func _mesh(mesh:Mesh,at:Vector3=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=surface
	node.layers=2
	node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sun.shadow_enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func setup(view:Camera3D,quay:bool,quality:int,reduced:bool,send:Callable,unlocked:bool,weapon:String="rifle",prepared:Parts=null)->void:
	var parts:=prepared if prepared else Parts.new(quay,quality)
	parts.finish(quay,quality)
	kit=parts.kit
	var models:=parts.meshes
	camera=view
	medical=quay
	_cue=send
	low_motion=reduced
	surface.shader=preload("res://world/transit.gdshader")
	surface.set_shader_parameter("wear",preload("res://world/weave.png"))
	surface.set_shader_parameter("outside",quay)
	surface.set_shader_parameter("stencil",preload("res://world/stencil.png"))
	var env:=Environment.new()
	var dir:=Vector3(-.81,.69,-.45).normalized() if medical else Vector3(-.74,1.,.15).normalized()
	surface.set_shader_parameter("key_dir",dir)
	surface.set_shader_parameter("shadows",quality>0)
	var dome:=Sky.new()
	_sky.shader=preload("res://world/overcast.gdshader")
	_sky.set_shader_parameter("upper",Color("66777b" if medical else "253344"))
	_sky.set_shader_parameter("air",Color("dfd8c6" if medical else "839197"))
	_sky.set_shader_parameter("sun",dir)
	_sky.set_shader_parameter("key",Color("fcecd4")*(.42 if medical else .15))
	_sky.set_shader_parameter("quality",quality)
	_moving_sky=quality>=2 and not reduced
	_sky.set_shader_parameter("cloud_atlas",preload("res://world/marine_clouds.png"))
	dome.sky_material=_sky
	dome.process_mode=Sky.PROCESS_MODE_REALTIME
	dome.radiance_size=Sky.RADIANCE_SIZE_32
	env.sky=dome
	env.background_mode=Environment.BG_SKY
	env.background_color=Color("b6b1a2" if medical else "3b393e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Exposure.WALK_COLOR
	env.ambient_light_energy=Exposure.WALK_ENERGY
	Exposure.air(env,Color("cdc8bd" if medical else "737182"),medical,.0051)
	_air_profile=env
	camera.environment=env
	sun=DirectionalLight3D.new()
	Exposure.relay(sun,quality,30.)
	sun.light_color=Color("e7e3d2")
	sun.light_energy=1.08
	add_child(sun)
	sun.look_at(-dir,Vector3.UP)
	Exposure.side_light(self,"LandingFill",1,Vector3(1.,.19,.6),Color("e5e9e4"),.49)
	if medical:
		_inside.append(_mesh(models.medical))
		_inside.append(_mesh(models.duty_station))
		for shell in _inside:shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh(models.landing)
		_mesh(models.launch_walk)
		# The same bascule bridge seen from the start of the RHIB segment.
		_mesh(models.bearings,BERTH+Vector3(0.,0.,-32.))
		var leaf:Mesh=models.lift
		for s:float in [-1.,1.]:
			var bridge:=_mesh(leaf,BERTH+Vector3(s*13.33,1.973,-35.34))
			if s>0.:bridge.rotation.y=PI
		boat=_mesh(models.hull,BERTH+Y*.154)
		open=unlocked
		open_t=float(open)
		if open:pos.z=-13.21
		for i in 2:
			panels.append(_mesh(models.left if i==0 else models.right,Vector3(0.,.0,-11.994)))
		other=Cast.new()
		add_child(other)
		other.setup("commander",quality)
		other.weapon("none")
		other.position=Vector3(2.34,.0,-3.58)
		other.rotation.y=-.97
	else:
		_mesh(models.tower)
		_mesh(models.pump_walks)
		for i in 2:
			panels.append(_mesh(models.left if i==0 else models.right,Vector3(.0,8.81,-26.91)))
		other=Cast.new()
		add_child(other)
		other.setup("chief",quality)
		other.weapon("pistol")
		other.height_at=_tread_height
	_weather.name="PassageWeather"
	add_child(_weather)
	_weather.setup(int(medical),kit.lamps,quality)
	actor=Cast.new()
	actor.height_at=_tread_height
	add_child(actor)
	actor.setup("hero",quality)
	arms.setup(self,weapon,false,quality,not medical)
	advance(.0,Vector2.ZERO,Vector2.ZERO,false)

func goal()->Vector3:
	if not medical:return Vector3(0.,8.8,-26.31)
	return Vector3(.0,.0,-30.32 if open else -11.87)
func ready_at()->bool:
	return pos.distance_to(goal())<2.08
func handle()->bool:
	if not ready_at():return false
	if medical and not open:
		open=true
		_cue.call("door",.79,1.06)
		return false
	return true

func _tread_height(at:Vector3)->float:
	var distance:=-at.z-4.-11.*float(at.z< -13.5)
	var rise:=4.4 if at.z< -13.5 else .0
	# Start raising the toe shortly before each nosing. The uppermost
	# step and the landing are flush. The torso stays on a continuous grade.
	var index:=distance*3.
	var top:=floorf(index)+1.+smoothstep(.54,.985,fposmod(index,1.))
	return rise+clampf(top,.0,24.)*(4.4/24.)

func _slope(z:float)->float:
	return kit.rise(z-.5)-kit.rise(z+.5)

func _fits(at:Vector3,r:float)->bool:
	if medical and absf(at.z+11.994)<.36+r:
		var gap:=minf(1.25,1.31*smoothstep(.0,1.,open_t))
		if absf(at.x)+r>gap or at.y>2.733:return false
	return kit.fits(at,r)

func _move(dt:float,move:Vector2,sprint:bool)->void:
	var world:=move.rotated(-yaw)
	var speed:float=(7.61 if sprint else 5.19)
	var stride:=Vector3(world.x,0.,world.y).limit_length(1.)
	velocity=arms.motion(self,stride*speed,dt,36.)
	var prev:=pos
	# Short, independent sweeps along each axis allow sliding around jambs
	# and keep even fast dodges on the correct side of the rail.
	var parts:=maxi(1,ceili(velocity.length()*dt/.114))
	var step:=velocity*dt/parts
	for j in parts:
		if _fits(pos+Vector3.RIGHT*step.x,BODY):pos.x+=step.x
		if _fits(pos+Vector3.BACK*step.z,BODY):pos.z+=step.z
	var slope:=.0
	if not medical:
		pos.y=kit.rise(pos.z)
		slope=_slope(pos.z)
	if dt>0.:
		velocity=(pos-prev)/dt
		velocity.y=0.
	var local:=Vector2(.0,-velocity.length())
	if velocity.length()>.07:
		var before:=cycle
		cycle=fposmod(cycle+dt*Gait.cadence(local),1.)
		if floori(before*2.)!=floori(cycle*2.):
			var sound:="step" if medical else "ironstep"
			_cue.call(sound if cycle<.5 else sound+"_b",.5,.89 if pos.z< -12. else 1.02)
	actor.on_grade=slope>.001
	actor.position=pos
	arms.present(self,dt,.0,sprint)

func _eye_clear(at:Vector3)->bool:
	# The shoulder can see over the handrail at the end of each exposed
	# landing. These clear volumes stop short of the truss and pipe rack.
	if medical:
		if at.y>1.521 and at.x> -6.811 and at.x< -3.625:
			if at.z> -19.181 and at.z< -15.891:return true
			if at.z< -30.619 and at.z> -37.195:return true
	elif at.y>5.876 and at.y<8.038 and at.x> -9.918 and at.x< -5.412:
		if at.z> -12.627 and at.z< -9.139:return true
	var h:=at.y if medical else at.y-kit.rise(at.z)
	if h<.324 or h>3.49:return false
	return _fits(at,.091)

func refresh_detail(q:int,reduced:bool)->void:
	low_motion=reduced
	Exposure.relay(sun,q,30.)
	surface.set_shader_parameter("shadows",q>0)
	_sky.set_shader_parameter("quality",q)
	_moving_sky=q>=2 and not reduced
	_weather.set_quality(q)
	for node in get_children():
		if node is MeshInstance3D and node!=_weather and node not in _inside:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arms.refresh(self,q)

func _chase(dt:float)->void:
	if not _disappear:
		# When the player investigates a side room the chief glances back
		# from the next landing instead of disappearing offscreen.
		var hold:=-13.59 if pos.z> -3.446 else (-23.747 if pos.z> -14.342 else -32.46)
		var speed:=maxf(5.58,-velocity.z*.96)
		var before:=runner_z
		runner_z=move_toward(runner_z,minf(hold,runner_z),dt*speed)
		var waiting:=before==runner_z and dt>.0
		var turn:=atan2(-.42-pos.x,runner_z-pos.z) if waiting else .0
		other.rotation.y=lerp_angle(other.rotation.y,turn,1.-exp(-dt*9.71))
		other.position=Vector3(-.42+2.473*smoothstep(28.2,32.46,-runner_z),kit.rise(runner_z),runner_z)
		other.on_grade=_slope(runner_z)>.001
		var travel:=Vector2.ZERO if waiting else Vector2(.0,-speed)
		_phase=fposmod(_phase+dt*Gait.cadence(travel),1.)
		other.locomotion(travel,_phase)
		if dt>.0:other.blend_step(dt)
		other.pose("idle" if waiting else "run",fmod(clock*.37,1.) if waiting else _phase)
		if runner_z< -23.772 and not open:
			open=true
			_cue.call("door",.57,.96)
		if runner_z<= -32.46:
			_disappear=true
			other.visible=false
	if open:
		if runner_z< -28.1 and open_t>.0 and open_t<=dt*2.17:_cue.call("latch",.55,.94)
		open_t=move_toward(open_t,float(runner_z>=-28.1),dt*2.17)
	surface.set_shader_parameter("runner_z",runner_z)

# Follow the threshold over four metres, so a runner sees a gentle
# half-second adaptation. Turning back out of the yard reverses the blend.
func _adapt_to_pier()->void:
	var blend:=smoothstep(10.,14.,-pos.z)
	if is_equal_approx(_light_mix,blend):return
	_light_mix=blend
	_air_profile.ambient_light_color=Color("b6c2bd").lerp(Exposure.DECK,blend)
	_air_profile.ambient_light_energy=lerpf(.812,Exposure.WALK_ENERGY,blend)
	sun.light_energy=lerpf(.864,1.054,blend)
	sun.light_color=Color("d7e8df").lerp(Color("fff2dc"),blend)

func advance(dt:float,move:Vector2,look:Vector2,sprint:bool,held:Dictionary={})->void:
	clock+=dt
	_weather.seek(clock,low_motion)
	surface.set_shader_parameter("clock",.0 if low_motion else clock)
	if _moving_sky:_sky.set_shader_parameter("drift",clock*.00076)
	arms.operate(self,dt,move,look,held)
	_move(dt,move,sprint)
	if medical:
		_adapt_to_pier()
		open_t=move_toward(open_t,float(open),dt*1.56)
		other.rotation.y=lerp_angle(other.rotation.y,atan2(other.position.x-pos.x,other.position.z-pos.z),1.-exp(-dt*3.22))
		other.pose("idle",fmod(clock*.39,1.))
		boat.position.y=BERTH.y+.154+sin(clock*1.77)*.054
		boat.rotation.z=sin(clock*1.37)*.021
	else:_chase(dt)
	for i in panels.size():panels[i].position.x=(2.*i-1.)*(.625+1.31*smoothstep(.0,1.,open_t))
	surface.set_shader_parameter("player_pos",pos)
	surface.set_shader_parameter("second_pos",other.position if other.visible else Vector3(99.,99.,99.))
	surface.set_shader_parameter("door",open_t)
	arms.camera_frame(self,dt,_eye_clear)
