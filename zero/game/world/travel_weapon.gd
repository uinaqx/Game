## Shared shoulder rig for the staffed pier, stairs, walkways and the two
## carriers. Surveyed floor movement belongs to the carrier. Everything
## from a press to a spent brass case uses the combat weapon simulation.
extends RefCounted
const Optic=preload("res://ui/optic.gd")
const Sim=preload("res://combat/engagement.gd")
const Sparks=preload("res://combat/impact.gd")
const Audio=preload("res://combat/soundscape.gd")
const Can=preload("res://cast/quiet_attachment.gd")
const Y:=Vector3.UP
const SPACE={"bounds":Rect2(-64.,-80.,128.,128.),"spawn":Vector3.ZERO,"blocks":[],"deck":1}
class RouteSpace extends "res://combat/sim_space.gd":
	var surfaces:Array=[]
	func cache(owner)->void:
		surfaces.clear()
		for child in owner.get_children():
			if child is MeshInstance3D and (child.visible or child.name==&"Control") and child.mesh and not "weather" in child.name.to_lower() and not (owner.has_method("destination") and child==owner._air):
				var tree:=preload("res://world/travel_surface.gd").fetch(child.mesh)
				if tree:surfaces.append([child,tree])
	func slide(at:Vector3,_delta:Vector3)->Vector3:
		# Translation belongs to the graded floor and the lift.
		return at
	func cast(a:Vector3,b:Vector3)->Dictionary:
		var end:=b
		var normal:=Vector3.ZERO
		var struck:=false
		var movable:=false
		for row in surfaces:
			var obj:MeshInstance3D=row[0]
			if not obj.visible:continue
			var view:=obj.global_transform
			var inverse:=view.affine_inverse()
			var hit:Dictionary=row[1].intersect_segment(inverse*a,inverse*end)
			if hit.is_empty():continue
			struck=true
			movable=not view.is_equal_approx(Transform3D.IDENTITY)
			end=view*Vector3(hit.position)
			normal=(view.basis*Vector3(hit.normal)).normalized()
		return {"point":end,"normal":normal,"exact":struck and not movable,
			"zone":"cover" if struck else "miss","material":"steel" if struck else "air"}

class TravelSim extends "res://combat/engagement.gd":
	func _spawn()->void:pass
	func footstep(_left:bool,_gain:float)->void:pass

var sim:=TravelSim.new()
var route:=RouteSpace.new(SPACE,false)
var effect:=Sparks.new()
var audio:=Audio.new()
var can:Can
var scope:=.0
var magnify:=.0
var shoulder:=1.
var mount:=1.
var kick:=Vector2.ZERO
var spring:=Vector2.ZERO
var _lean:=.0
var _damping:=18.9
var _aim_range:=12.
var _sniper_ads:=false
var _held:Dictionary={}
var _stride:=Vector2.ZERO
var _tier:=1
var _d:=0.
var _step:=.0

func setup(owner,weapon:String,quiet:bool,tier:int,inside:=true)->void:
	_tier=tier
	sim.setup(1,1,{},SPACE)
	sim.space=route
	route.cache(owner)
	sim.at_ease=true
	sim.clear_floor=true
	sim.equip(weapon)
	sim.player.suppressed=quiet
	owner.actor.weapon(sim.player.hand)
	if quiet:
		can=Can.new()
		owner.actor.add_child(can)
	owner.add_child(effect)
	effect.setup(tier,owner.low_motion)
	effect.survey({"deck":1 if inside else 0,"bounds":SPACE.bounds,"blocks":[]})
	effect.bind_actor(0,owner.actor)
	sim.fx.connect(effect.fx)
	sim.shot.connect(effect.shot)
	sim.shot.connect(_kick)
	audio.bind(sim,effect,owner.camera,owner._cue)
	_d=2.82

func refresh(owner,tier:int)->void:
	_tier=tier
	route.cache(owner)
	effect.setup(tier,owner.low_motion)

func _kick(hit:Dictionary)->void:
	var response:=Optic.impulse(hit,magnify)
	var impulse:=Vector2(response.x,1.)*float(hit.recoil)
	kick+=impulse*response.y
	spring+=impulse*response.z
	_damping=response.w
	_lean=clampf(_lean+signf(impulse.x)*.0036,-.009,.009)

func press(action:String)->void:
	if action=="shoulder":shoulder=-shoulder;return
	if action=="switch":action="wheel_next"
	if action in ["wheel_next","wheel_prev","blade_slot","cycle","reverse","attack","reload","guard","heavy","dodge","slot1","slot2","slot3","slot4"] or action in Sim.WEAPONS:sim.press(action)

func operate(owner,dt:float,move:Vector2,look:Vector2,held:Dictionary)->void:
	var camera:Camera3D=owner.camera
	var raw:Vector2=held.get("orbit",Vector2.ZERO)
	var angle:=Optic.mouse(camera,magnify)
	var pan:=look*dt*Optic.stick(scope,magnify,camera)*Vector2(2.92,1.98)+raw*angle
	var precision:bool=sim.player.hand=="sniper" and held.get("aim",false)
	if precision and not _sniper_ads:
		var origin:=camera.global_position
		var hit:=route.cast(origin,origin-camera.global_basis.z*Optic.REACH)
		var target:Vector3=hit.point-owner.pos-Y*1.31
		if target.dot(Vector3.FORWARD.rotated(Y,owner.yaw))>.56:
			_aim_range=maxf(1.12,Vector2(target.x,target.z).length())
			owner.yaw=atan2(-target.x,-target.z)
			owner.pitch=clampf(atan2(target.y,_aim_range),-.98,.77)
	elif not precision and magnify<=.0:_aim_range=lerpf(_aim_range,12.,1.-exp(-11.*dt))
	_sniper_ads=precision
	owner.yaw=wrapf(owner.yaw-pan.x,-PI,PI)
	owner.pitch=clampf(owner.pitch-pan.y,-.98,.77)
	mount=lerpf(mount,shoulder,1.-exp(-14.*dt))
	if absf(mount-shoulder)<.002:mount=shoulder
	_held=held.duplicate()
	_held.view_forward=Vector3.FORWARD.rotated(Y,owner.yaw)
	var p:=sim.player
	p.pos=owner.pos
	p.vel=owner.velocity
	p.mount=mount
	var point:Vector2=camera.get_viewport().get_visible_rect().get_center()
	var ray:=camera.project_ray_normal(point).rotated(Y,-pan.x).rotated(camera.global_basis.x,-pan.y)
	sim.set_aim_ray(camera.project_ray_origin(point),ray)
	var world:=move.rotated(-owner.yaw)
	if dt>0.:
		sim.tick(dt,world,p.pos+_held.view_forward*3.,_held)
	# The carrier is not a static obstacle. Apply a dodge in world space,
	# then let the usual step and platform collision resolve it.
	if sim._state=="dodge":owner.velocity=p.vel

func motion(owner,desired:Vector3,dt:float,acceleration:float)->Vector3:
	if sim._state=="dodge":return sim.player.vel
	var weight:=.63 if sim.aiming else .78 if sim._state=="reload" else 1.
	return owner.velocity.move_toward(desired*weight,dt*acceleration)

func present(owner,dt:float,incline:=.0,sprint:=false)->void:
	var p:=sim.player
	var actor=owner.actor
	p.pos=owner.pos
	p.vel=owner.velocity
	p.walk=owner.cycle
	if actor.loadout!=p.hand:actor.weapon(p.hand)
	actor.magazine(p.ammo==0,p.reload_saved)
	actor.shoulder(mount)
	var angle:float=p.yaw if p.action in ["dodge","slide","shoot","aim","slash","heavy"] else owner.yaw
	owner.facing=lerp_angle(owner.facing,angle,1.-exp(-25.*dt))
	if p.action=="shoot":owner.facing=angle
	actor.rotation.y=owner.facing
	var v:Vector3=owner.velocity.rotated(Y,-owner.facing)
	_stride=Vector2(v.x,v.z)
	if p.action in ["dodge","slide"]:_stride=Vector2.ZERO
	actor.locomotion(_stride,owner.cycle,incline*.25,Y*owner.pos.y)
	if dt>.0:actor.blend_step(dt)
	var pose:String=p.action
	if sim._state=="" and not sim.guarding and not sim.aiming:
		# The fixed-step travel sim owns the weapon but cannot translate
		# the actor. Read the distance actually covered on the ramp/deck.
		if sprint and _stride.length_squared()>1.44 and p.hand!="knife" and sim.shot_age>=.18 and not _held.get("attack",false):
			pose="sprint"
		elif sim.shot_age>.43:
			pose="carry" if p.hand!="knife" else "run" if v.length()>.07 else "idle"
		p.action=pose
	var phase:float=owner.cycle if pose in ["run","sprint"] else fposmod(owner.clock*.417,1.) if pose in ["idle","carry"] else p.phase
	if pose=="sprint":p.phase=phase
	actor.pose(pose,phase,p.amount,p.pitch+incline*.15)
	if not can and p.get("suppressed",false) and p.hand=="pistol":
		can=Can.new()
		actor.add_child(can)
	if can:can.present(actor,p.get("suppressed",false),_tier)
	effect.mark(p,sim.foes)
	effect.tick(dt)
	audio.tick(dt,sim.aiming)

func camera_frame(owner,dt:float,clear_point:Callable)->void:
	var cam:Camera3D=owner.camera
	var p:Vector3=owner.pos
	var narrow:=1.-smoothstep(.48,1.27,cam.get_viewport().get_visible_rect().size.aspect())
	var ads:bool=sim.aiming and sim.player.hand!="knife" and not sim.player.action in ["dodge","slide","guard","reload"]
	scope=Optic.shoulder(scope,ads,sim.player.hand,dt)
	var was_scoped:=magnify>.0
	magnify=Optic.zoom(sim,scope,owner.low_motion)
	var stock:=Optic.mount(sim.player.hand,narrow)
	var radius:=lerpf(2.48+narrow*.69,stock.z,scope)
	var high:=lerpf(2.12+.27*narrow,stock.y,scope)-1.31
	var offset:=lerpf(.91*(1.-.47*narrow),stock.x,scope)
	var along:=Vector3.FORWARD.rotated(Y,owner.yaw)
	var right:=Vector3.RIGHT.rotated(Y,owner.yaw)
	var pitch:float=owner.pitch
	var pivot:=p+Y*1.31-along*sim.slide_lag()
	var wanted:=pivot+right*offset*mount-along*(radius*cos(pitch)+high*sin(pitch))+Y*(high*cos(pitch)-radius*sin(pitch))
	if magnify>.0:
		var brow:=p+Y*1.575+right*.145*mount
		wanted=wanted.lerp(brow,smoothstep(.24,.96,magnify))
	var center:=p+Y*1.47
	var step:=(wanted-center)/22.
	var eye:=center
	var slid:=false
	for j in 22:
		var test:=eye+step
		if clear_point.call(test):eye=test
		else:
			slid=true
			var across:=Vector3(eye.x,test.y,test.z)
			var lengthwise:=Vector3(test.x,test.y,eye.z)
			if clear_point.call(across):eye=across
			elif clear_point.call(lengthwise):eye=lengthwise
			else:break
	if slid:
		for j in range(1,22):
			if clear_point.call(center.lerp(eye,j/22.)):continue
			eye=center.lerp(eye,(j-1.)/22.)
			break
		var gap:=(eye-center).slide(Y).length()
		var lifted:=lerpf(eye.y,maxf(eye.y,p.y+2.53),1.-smoothstep(.31,1.58,gap))
		var higher:=Vector3(eye.x,lifted,eye.z)
		if clear_point.call(higher):eye=higher
	_d=center.distance_to(eye) if was_scoped else minf(center.distance_to(eye),_d+dt*6.1)
	eye=center+center.direction_to(eye)*_d
	owner.actor.visible=_d>.37 and magnify<.24
	var toward:=pivot+along*_aim_range+Y*tan(pitch)*_aim_range
	var view:=eye.direction_to(toward)
	if not owner.low_motion:
		var rate:=_damping
		var v:=spring+kick*rate
		spring=(spring-rate*v*dt)*exp(-rate*dt)
		kick=(kick+v*dt)*exp(-rate*dt)
		view=view.rotated(Y,-kick.x).rotated(right,kick.y)
	else:
		kick=Vector2.ZERO
		spring=Vector2.ZERO
		_lean=0.
	_lean*=exp(-15.*dt)
	_step=lerpf(_step,minf(1.,owner.velocity.length()/6.),1.-exp(-dt*10.))
	var ordinary:=clampf(lerpf(52.5,stock.w,scope)+narrow*23.3+_step*(1.-scope)*2.2,36.,89.)
	cam.fov=Optic.fov(ordinary,narrow,magnify)
	cam.look_at_from_position(eye,eye+view,Y)
	if not owner.low_motion:cam.rotate_object_local(Vector3.BACK,_lean)
