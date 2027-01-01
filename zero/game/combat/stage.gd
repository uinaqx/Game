extends Node3D
## Shoulder rig. A shot sees the camera of the last displayed frame, including
## prior recoil and obstruction correction. The fixed-step simulation owns
## coverage, target poses, precision, and a second ray from the actual weapon.
const Optic=preload("res://ui/optic.gd")
const Map=preload("res://world/layout.gd")
const Jacket=preload("res://cast/quiet_attachment.gd")
var jacket:Jacket
const Surveillance=preload("res://world/surveillance.gd")
const Yard=preload("res://combat/infiltration.gd")
const Scene=preload("res://world/location.gd")
const Cast=preload("res://cast/operator.gd")
const Sim=preload("res://combat/engagement.gd")
const Sparks=preload("res://combat/impact.gd")
const Gait=preload("res://cast/op_gait.gd")
const RangeSim=preload("res://combat/range_sim.gd")
const RangeScene=preload("res://combat/range_scene.gd")
const FieldAudio=preload("res://combat/soundscape.gd")
const Access=preload("res://world/access.gd")
const People=preload("res://world/people.gd")
var people:People
var battery_view:=preload("res://combat/battery_view.gd").new()
var entry:Access
var acquired:=false
var remain_target:=Vector3.INF
var interact_range:=1.82
const Y:=Vector3.UP
var data:Dictionary
var camera:Camera3D
var sim
var scene
var geography:Dictionary={}
var sparks
var field_audio:=FieldAudio.new()
var actors:Dictionary={}
var approach_deck
var tier:=1
var reduced:=false
var yaw:=0.
var baseline:=0.
var pitch:=.0
var kick:=0.
var pull:=0.
var scope:=0.
var magnify:=.0
var shoulder:=1.
var is_operation:=false
var mist
var escort
var theatre_fx
var _interact_pose
var _split:=false
var is_range:=false
var is_tutorial:=false
var is_yard:=false
var infiltrating:=false
var surveillance:Surveillance
var _pose_age:Dictionary={}
var _pose_action:Dictionary={}
var _lens:=Transform3D.IDENTITY
var _side_tan:=1.
var _side_pad:=3.
var aim_px:=Vector2.INF
var swing:=0.
var near_miss:=0.
var turn_free:=0.
var manual:=false
var follow:=Vector3.ZERO
var direction:=Vector3.FORWARD
var focus:=Vector3.ZERO
var _obstacles:Array[AABB]=[]
var _gate_obstacle:=-1
var _landing:=false
var _cam_dist:=5.8
var _sway:=0.
var _aim_range:=12.
var _shoulder_weight:=1.
var _strafe:=.0
var _centred:=false
var _keep_free:=false
var _range_assist:=false
var _impact_axis:=Vector2.ZERO
var _impact_speed:=Vector2.ZERO
var _damping:=18.9
var _jolt:=.0
var _injury:=.0
var _bank:=.0
var _last_damage:=-1.
var _move_speed:=0.
var _pivot_height:=1.31
var _pair_weight:=.0
var _is_dragging:=false
var _quiet_lock:=false
var _last_armor:Dictionary={}
var _last_hand:Dictionary={}
var _at_rest:Dictionary={}
var _secs:=0.

# A freshly opened room and the director's isolated preview use the same
# construction order. No simulation clock, sound or HUD runs during staging.
var _assembly:=0
var _cast_cursor:=-1
var _district_phase:=0

func setup(cam:Camera3D,idx:int,difficulty:int,perks:Dictionary,seed_no:int,quality:int,steady:bool,audio:Callable)->void:
	begin_setup(cam,idx,quality,steady,perks)
	while not setup_step(idx,difficulty,perks,seed_no,audio):pass

func begin_setup(cam:Camera3D,idx:int,quality:int,steady:bool,perks:Dictionary)->void:
	camera=cam
	tier=quality
	reduced=steady
	is_operation=idx>=14 and idx<=preload("res://front/routes.gd").LAST
	is_range=idx==12
	is_tutorial=is_range and perks.has("tutorial")
	is_yard=idx==13
	infiltrating=is_yard or (idx>=6 and idx<=11)
	if is_operation:
		data=geography.plan if geography.get("id",-1)==idx else preload("res://front/routes.gd").plan(idx)
		scene=preload("res://front/field_scene.gd").new()
	else:
		data=preload("res://combat/tutorial.gd").map() if is_tutorial else RangeSim.map() if is_range else Map.map(idx)
		if geography.get("arrival",-1)>=0 and not is_range and geography.get("id",-1)==idx:
			data.arrival=geography.arrival
			data.fenders=Map.Rear.survey(data)
		scene=preload("res://combat/tutorial_scene.gd").new() if is_tutorial else RangeScene.new() if is_range else Scene.new()
	add_child(scene)
	scene.reduced=reduced
	if not is_range:scene.geography=geography

func setup_step(idx:int,difficulty:int,perks:Dictionary,seed_no:int,audio:Callable)->bool:
	match _assembly:
		0:
			if is_range:
				scene.setup(idx,tier)
			else:
				match _district_phase:
					0:scene.prepare_lights(idx,tier)
					1:scene.mount_deck()
					2:scene.mount_air()
					3:scene.finish_deck()
				_district_phase+=1
				if _district_phase<4:return false
			if scene.has_method("combat_key"):scene.combat_key()
			camera.environment=scene.environment()
			if data.get("shutter",false):
				_obstacles.append(data.fenders[0].grow(.19))
			for b in data.blocks:
				if b.get("movable",false):_gate_obstacle=_obstacles.size()
				var r:Rect2=b.rect
				var top:float=b.get("lip",b.h)
				_obstacles.append(AABB(Vector3(r.position.x,-.1,r.position.y),Vector3(r.size.x,top+.1,r.size.y)).grow(.19))
				if b.has("cabin"):
					r=b.cabin
					_obstacles.append(AABB(Vector3(r.position.x,top,r.position.y),Vector3(r.size.x,b.h-top,r.size.y)).grow(.19))
		1:
			sparks=Sparks.new()
			add_child(sparks)
			sparks.setup(tier,reduced)
		2:
			sparks.survey(data,scene)
		3:
			sim=preload("res://front/operation.gd").new() if is_operation else load("res://combat/tutorial.gd").new() if is_tutorial else RangeSim.new() if is_range else Yard.new() if infiltrating else Sim.new()
			sim.fx.connect(_fx)
			sim.shot.connect(sparks.shot)
			sim.shot.connect(_recoil)
			sim.setup(idx,difficulty,perks,data,seed_no)
		4:
			if theatre_fx:
				if theatre_fx.build(self):_assembly+=1
				return false
			if is_operation:
				_interact_pose=preload("res://front/joint_action.gd").new()
				mist=preload("res://front/smoke_view.gd").new()
				add_child(mist)
				mist.setup(self)
				if sim.sortie:
					escort=preload("res://front/escort.gd").new()
					add_child(escort)
					escort.setup(self)
			sparks.bind_survey(sim.space)
			if is_operation and sim.battle:
				theatre_fx=preload("res://front/coast_view.gd").new()
				add_child(theatre_fx)
				return false
			if infiltrating:
				# The side jamb protrudes a little beyond the stage boundary.
				for port in sim._ports:
					var mid:=Vector3(signf(port.x)*(data.bounds.end.x+.492),1.65,port.z)
					var span:=Vector3(1.4,3.35,3.08)
					_obstacles.append(AABB(mid-span*.5,span).grow(.13))
		5:
			if not is_range and not is_operation:
				if not entry:
					entry=Access.new()
					add_child(entry)
				if not entry.setup_step(scene,sim):return false
				people=People.new()
				add_child(people)
				people.setup(self)
				sim.bystanders=people.civilians
				sim.hit_bystander=people.hit
		6:
			if infiltrating:
				surveillance=Surveillance.new()
				add_child(surveillance)
				surveillance.setup(self)
		7:
			if not preload("res://combat/drops.gd").prepare(self):return false
			field_audio.bind(sim,sparks,camera,audio)
			direction=Vector3.FORWARD
			follow=sim.player.pos
		8:
			# Bind reserve uniforms too. Their first visible frame will be an
			# actual step through a door, not the construction of a mesh.
			if _cast_cursor<0:
				_cast_cursor=0
				_pose(sim.player,.0)
				return false
			if not is_range and _cast_cursor<sim.foes.size()+sim.staged.size():
				var reserve:bool=_cast_cursor>=sim.foes.size()
				var actor:Dictionary=sim.staged[_cast_cursor-sim.foes.size()] if reserve else sim.foes[_cast_cursor]
				_pose(actor,.0)
				battery_view.warm(self,actor)
				if reserve:actors[actor.uid].visible=false
				_cast_cursor+=1
				return false
		9:
			_redraw(.0,true,true)
			_assembly+=1
			return true
		_:return true
	_assembly+=1
	return false

# The preview viewport has a private World3D and its own camera. Reflectors
# and positional audio must follow the live one after the root changes.
func take_camera(live:Camera3D,send:Callable)->void:
	camera=live
	field_audio._view=live
	field_audio._send=send
	camera.environment=scene.environment()
	_camera(.0,true)
	scene.tick(.0)

func _fx(k:String,a:Vector3,b:Vector3,tint:Color)->void:
	if k=="blast":battery_view.blast(a,b,tint);return
	if k=="flyby":
		sparks.fx("shot",a,b,tint)
		sparks.shot({"origin":a,"weapon":"lmg","airborne":true})
		battery_view.blast(b,b+Vector3.UP*.88,tint)
		return
	if k=="shot" and not sim.round_source.is_empty():
		sparks.incoming(a,b,tint,sim.round_source)
	else:sparks.fx(k,a,b,tint)
	if k=="metal" and a.y<.24 and b.distance_to(sim.player.pos)>2.6:near_miss=.58
	if reduced:return
	match k:
		"parry","deflect":
			swing=.19
		"perfect","special":swing=.19
		"finisher":swing=.32;pull=.56
		"heavy":kick=.085

# Only the visual rig can skip a sample. Collision, AI, footsteps, root
# transforms and warning cues always advance at their usual rates. The
# padded frustum includes a stretched arm and a rifle near a screen edge.
func _rig_interval(row:Dictionary)->float:
	if row.hp<=0. or row.hit>0. or row.impulse_left>0. or row.entry>=0 or row.wind>0. or row.warning!="" or row.stun>0.:return .0
	if row.action not in ["idle","guard","run","cover","aim"]:return .0
	var rel:Vector3=row.pos+Y-_lens.origin
	var far:=rel.length_squared()
	if far<36.:return .0
	var z:float=-rel.dot(_lens.basis.z)
	if z< -2. or absf(rel.dot(_lens.basis.x))>maxf(.0,z)*_side_tan+_side_pad:
		return .10
	if tier>1 or far<(625. if tier==0 else 1024.) or scope>.05 or sim.aiming or sim.aim_id==row.uid-1:return .0
	return 1./24. if tier==0 else 1./30.

func _hero_layer(piece:Node,mask:int)->void:
	if piece is MeshInstance3D:piece.layers=mask
	for child in piece.get_children():_hero_layer(child,mask)

func split_view(enabled:bool)->void:
	_split=enabled
	_hero_layer(actors[0],4096 if enabled else 1)
	sparks.field_camera=camera if enabled else null
	scene.split_view(enabled)
	_redraw(.0,true)

func _pose(row:Dictionary,dt:float)->void:
	var uid:int=row.uid
	var unit=actors.get(uid)
	if unit==null:
		unit=preload("res://world/link_runner.gd").new() if uid==0 else Cast.new()
		add_child(unit)
		unit.setup(row.role,tier)
		actors[uid]=unit
		sparks.bind_actor(uid,unit)
	var stays:bool=infiltrating
	var gone:bool=row.get("archived",false) or (not stays and row.hp<=0. and row.death_age>4.5 and row.action!="down")
	unit.visible=not gone and (row.hp<=0. or row.get("entry",-1)<0 or row.get("entry_t",0.)>.137)
	if gone:return
	var shield:bool=row.get("kind","")=="shield" and row.get("armor",0.)>0.
	if shield!=_last_armor.get(uid,false):
		unit.shield(shield)
		_last_armor[uid]=shield
	var hand:String="none" if row.action in ["drag","dragged"] else row.hand
	if row.action in ["slash","heavy","parry"]:hand="knife"
	if uid==0 and _landing and not acquired:hand="none"
	if _last_hand.get(uid)!=hand:
		unit.weapon(hand)
		if _split and uid==0:_hero_layer(unit,4096)
		_last_hand[uid]=hand
	unit.position=row.pos
	if row.get("entry",-1)>=0 and row.hp>0.:
		unit.position-=Sim.Plan.inward(row.entry)*.615*(1.-smoothstep(.125,.45,row.entry_t))
	if not stays and row.hp<=0. and row.death_age>3.8 and row.action!="down":unit.position.y-=smoothstep(3.8,4.46,row.death_age)*.74
	unit.rotation.y=row.yaw
	# Finished falls can keep their local pose. Continue moving the whole
	# actor through the final fade and reset this flag on a respawn / LOD.
	var still:bool=uid>0 and row.hp<=0. and row.action!="dragged" and row.phase>=1. and row.death_age>.84 and row.impulse_left<=0.
	if still and _at_rest.get(uid,"")==row.action:return
	_at_rest.erase(uid)
	if uid>0:
		var age:float=_pose_age.get(uid,.0)
		if dt>0. and _pose_action.get(uid)==row.action and age+dt+.00001<_rig_interval(row):
			_pose_age[uid]=age+dt
			return
		if dt>0.:dt+=age
		_pose_age[uid]=.0
		_pose_action[uid]=row.action
	unit.flash=clampf(float(row.hit)*1.48,0.,.19) if not reduced else 0.
	if uid==0:
		unit.rapid_fire=sim._state in ["special","finisher"]
		unit.magazine(row.ammo==0,row.reload_saved)
		unit.cover_depth=row.cover_weight
		unit.corner_weight=row.lean
		unit.brace_normal=sim.wall.normal.rotated(Y,-row.yaw) if row.braced else Vector3.ZERO
		unit.brace_fold=not row.exposed
		unit.shoulder(row.mount)
		if infiltrating:unit.shell_cast=(1.-sim.casting/.46 if sim.casting>0. and sim._state=="" and sim.knock<0 else -1.)
	else:unit.combat_pose=row
	if uid==0 and approach_deck:
		var slope:float=approach_deck.grade(row.pos)
		unit.on_grade=absf(slope)>.01
		unit.position.y-=absf(slope)*.106
		unit.locomotion(row.stride,row.walk,absf(slope)*.25,Y*float(row.pos.y))
	else:unit.locomotion(row.stride,row.walk)
	if dt>0. and unit.has_method("blend_step"):unit.blend_step(dt)
	if _interact_pose and uid==0:_interact_pose.pose(unit,sim,0,dt)
	if is_tutorial and uid==0:scene.induction_pose(unit,sim)
	unit.pose(row.action,row.phase,row.amount,row.pitch)
	if uid==0 and (infiltrating or row.get("suppressed",false)):
		if not jacket:
			jacket=Jacket.new()
			unit.add_child(jacket)
		jacket.present(unit,sim.player.suppressed,tier)
		if _split and jacket.visible and jacket._jacket:jacket._jacket.layers=4096
	if still and unit.settled():_at_rest[uid]=row.action

func _face(angle:float)->Vector3:
	return Vector3.FORWARD.rotated(Y,angle)
func _angle(v:Vector3)->float:
	return atan2(-v.x,-v.z)
func _recoil(hit:Dictionary)->void:
	if reduced:return
	var power:float=hit.recoil*(.64 if hit.ability else 1.)
	var response:=Optic.impulse(hit,magnify)
	var side:=response.x
	_damping=response.w
	# Angular displacement and its derivative are integrated independently.
	# A tap lifts, then returns. During a sustained burst the residual rises.
	_impact_axis+=Vector2(side,1.)*power*response.y
	_impact_speed+=Vector2(side,1.)*power*response.z
	_jolt=minf(.043,_jolt+.024*power)
	_bank=clampf(_bank+signf(side)*.0036*power,-.009,.009)

func _settle(dt:float)->void:
	if reduced:
		_impact_axis=Vector2.ZERO
		_impact_speed=Vector2.ZERO
		_jolt=0.
		_injury=0.
		_bank=0.
		swing=0.
		near_miss=0.
		pull=0.
		kick=0.
		return
	# Exact critically damped response. No instability on slow mobile frames.
	var rate:=_damping
	var v:=_impact_speed+_impact_axis*rate
	_impact_speed=(_impact_speed-rate*v*dt)*exp(-rate*dt)
	_impact_axis=(_impact_axis+v*dt)*exp(-rate*dt)
	_jolt*=exp(-28.*dt)
	_bank*=exp(-15.*dt)
	_injury*=exp(-9.*dt)
	kick=move_toward(kick,0.,dt*.79)
	swing=move_toward(swing,0.,dt)
	pull=move_toward(pull,0.,dt)
	near_miss=move_toward(near_miss,0.,dt)

# Sweep a padded point through the measured collision volumes, rather than
# letting the near plane cross a wall when the camera changes shoulders.
func _sweep(origin:Vector3,end:Vector3)->float:
	var result:=origin.distance_to(end)
	for box in _obstacles:
		var hit=box.intersects_segment(origin,end)
		if hit is Vector3:
			result=minf(result,maxf(.0,hit.distance_to(origin)-.015))
	return result

# Keep the component parallel to a tall surface. Retracting the entire boom
# to the point of contact would place the eye inside the character as soon
# as they walk past the end of a container.
func _slide_eye(origin:Vector3,requested:Vector3,limit:float)->Vector3:
	var ray:=origin.direction_to(requested)
	var safe_end:=origin+ray*limit
	var probe:=origin+ray*(limit+.016)
	for box in _obstacles:
		if not box.grow(.002).has_point(probe):continue
		var end:=box.end
		var best:=INF
		var axis:=-1
		for i in 3:
			var gap:=minf(absf(probe[i]-box.position[i]),absf(probe[i]-end[i]))
			if gap<best:
				best=gap
				axis=i
		if axis<0:break
		var slide:=requested
		slide[axis]=safe_end[axis]
		var reach:=_sweep(origin,slide)
		if reach>limit:return origin+origin.direction_to(slide)*reach
		break
	return safe_end

func _limit_eye(origin:Vector3,request:Vector3,angle:float=yaw,zoom:float=scope)->Vector3:
	if approach_deck and maxf(origin.z,request.z)>approach_deck.threshold_z-2.1:
		var probe:Vector3=approach_deck.sweep_eye(origin,request)
		return origin+origin.direction_to(probe)*_sweep(origin,probe)
	var r:Rect2=data.bounds
	var x_limit:=float(r.end.x)+(-.36 if is_tutorial else .92 if is_range else .15)
	request.x=clampf(request.x,-x_limit,x_limit)
	var cap:=float(data.get("cam_y",7.04))
	request.y=clampf(request.y,.51,cap)
	if is_tutorial:request.z=clampf(request.z,r.position.y+.2,r.end.y-.2)
	else:request.z=clampf(request.z,r.position.y+(.19 if infiltrating else -.50) if not is_range else -26.57,14.43 if is_range else r.end.y-.22)
	var ray:=request-origin
	var d:=ray.length()
	if d<.01:return origin
	var allowed:=_sweep(origin,request)
	var lost:=d-allowed
	if lost<.001:return request
	if allowed<1.75:
		var slide:=_slide_eye(origin,request,allowed)
		var blend:=(1.-smoothstep(1.13,1.75,allowed))*smoothstep(.001,.19,lost)
		request=(origin+ray*(allowed/d)).lerp(slide,blend)
		allowed=_sweep(origin,request)
		# If only the lateral component is gone, rise enough to see over
		# the head. Don't push through the wall to regain that offset.
		var across:=absf((request-origin).dot(Vector3.RIGHT.rotated(Y,angle)))
		var crown:=(1.-smoothstep(.21,.473,across))*blend*zoom
		if crown>.001:
			var above:=request+Y*(.635*crown)
			above.y=minf(above.y,cap)
			var span:=_sweep(origin,above)
			if span>allowed-.01:
				request=above
				allowed=span
	var bad:=(1.-smoothstep(.49,1.61,allowed))*smoothstep(.001,.23,lost)*(1.-zoom)
	if bad>.001:
		var high:=request+Y*minf(3.66*bad,cap-request.y)
		var top:=_sweep(origin,high)
		if top>allowed+.04:
			request=high
			allowed=top
	return origin+origin.direction_to(request)*allowed

func _target()->Vector3:
	if sim.target>=0 and sim.target<sim.foes.size():
		var f:Dictionary=sim.foes[sim.target]
		if f.hp>0.:
			if is_range:return f.panel*Vector3(0.,1.25,0.)
			var low:float=float(f.phase) if f.action=="cover" else .0
			return f.pos+Y*(1.28-.38*low)
	return Vector3.INF

func _camera(dt:float,snap:bool)->void:
	var p:Vector3=sim.player.pos
	var aspect:float=camera.get_viewport().get_visible_rect().size.aspect()
	var narrow:float=1.-smoothstep(.48,1.27,aspect)
	var gun:bool=_landing or sim.player.hand!="knife"
	var covert:bool=infiltrating and (not sim.alert or sim._searching)
	var aid:bool=not sim.approaching and not covert and turn_free<=.0 and not manual and not _landing and not gun
	var sight:Vector3=_target()
	if is_range and not _range_assist and not sim.aiming and not manual:
		sight=p+Vector3(.23,1.25,-6.65)
	if not sight.is_finite() or _landing or covert:sight=p+_face(yaw)*7.+Y*1.31
	var to:Vector3=sight-p
	var dist:=Vector2(to.x,to.z).length()
	var mix0:=1. if snap else 1.-exp(-10.*dt)
	var action:String=sim.player.action
	var pair:bool=action in ["drag","restrain"]
	_pair_weight=move_toward(_pair_weight,1. if action=="drag" and is_operation else .0,1. if snap else dt*3.4)
	var engagement:bool=pair or action in ["dodge","slide","slash","heavy","parry","finisher","death"]
	var ads:bool=gun and sim.player.hand!="knife" and sim.aiming and sim.wall.sights_open() and not engagement and not action in ["reload","guard"]
	var hand:String=sim.player.hand
	scope=float(ads) if snap else Optic.shoulder(scope,ads,hand,dt)
	var was_scoped:=magnify>.0
	magnify=Optic.zoom(sim,scope,reduced)
	var glass:=smoothstep(.24,.96,magnify)
	if snap:_shoulder_weight=shoulder
	var across:float=1.-_shoulder_weight*_shoulder_weight
	# Rotate toward the chosen foe only while assistance is active. Never
	# turn on defeat or when another guard crosses a live manual reticle.
	if aid and dist>.06:
		var desired:=_angle(to)
		var difference:=wrapf(desired-yaw,-PI,PI)
		var amount:=minf(absf(difference)*(1.-exp(-10.6*dt)),(4.22+narrow*.92)*dt)
		yaw+=difference if snap else signf(difference)*amount
		# Orbit on the same boom as the rifle. Approaching a defender
		# changes only yaw, never pitch, eye height or the focal length.
		_aim_range=lerpf(_aim_range,12.,mix0)
	baseline=yaw
	var face:=_face(yaw)
	var right:=Vector3.RIGHT.rotated(Y,yaw)
	direction=face
	var motion:Vector3=sim.player.vel
	_move_speed=lerpf(_move_speed,minf(1.,motion.length()/6.),mix0)
	_strafe=lerpf(_strafe,clampf(motion.dot(right)/5.,-1.,1.),mix0)
	if sim.damage_age<_last_damage and not reduced and sim.damage_from.is_finite():
		_injury=clampf((sim.damage_from-p).normalized().dot(right),-1.,1.)
	_last_damage=sim.damage_age
	_settle(dt)
	_sway+=dt
	var brace:float=1. if reduced else .0
	var walk:float=sin(sim.player.walk*TAU)
	var w:float=(1.-brace)*_move_speed*(1.-scope)
	var lag:=29.+scope*21.
	if snap:follow=p
	else:follow=follow.lerp(p,1.-exp(-dt*lag))
	# A tight shoulder lens should never drift on top of the head when
	# reversing or changing direction. Preserve just a hint of inertia.
	var behind:Vector3=(follow-p).limit_length(.065)
	var offset:=.91
	var normal_height:=2.12
	var distance:=2.48
	var stock:=Optic.mount(hand,narrow)
	# Keep the forward sight and shoulder readable next to the square
	# helmet. Pivot, gun and bore ray stay at their original locations.
	offset=lerpf(offset*(1.-narrow*.47),stock.x,scope)
	var back:=lerpf(distance+narrow*.69,stock.z,scope)
	back+=pull+across*scope*.37+minf(.48,near_miss)*.49+_jolt
	var height:=lerpf(normal_height+.27*narrow,stock.y,scope)
	height-=.32*sim.player.cover_weight*(1.-scope)
	height+=across*(.17+.321*scope)+absf(_injury)*.021
	back+=_pair_weight*(1.06+.34*narrow)
	height+=_pair_weight*.18
	var pivot:=p+Y*_pivot_height
	var target:=pivot+face*_aim_range+Y*tan(pitch)*_aim_range
	var high:=height-_pivot_height
	var stride_delta:=Y*(walk*walk-.5)*.013*w+right*walk*.014*w
	var lateral:=right*(_shoulder_weight*offset-.05*_strafe*(1.-scope)+.11*float(sim.player.lean))
	var eye:=pivot+behind+lateral+stride_delta
	# Orbit about the shoulder even when observing an elevated plate.
	eye+=-face*(back*cos(pitch)+high*sin(pitch))+Y*(high*cos(pitch)-back*sin(pitch))
	var lag_axis:=face*float(sim.slide_lag())
	eye-=lag_axis
	target-=lag_axis
	var middle:=p+Y*1.47
	# Switch from the swept boom to the brow as the rim closes. Keep the
	# measured point fixed during both the approach and the bolt stroke.
	if glass>.0:
		var brow:=p+Y*1.575+right*(.145*_shoulder_weight+.11*float(sim.player.lean))
		eye=eye.lerp(brow,glass)
	var intended:=middle.distance_to(eye)
	var safe:=_limit_eye(middle,eye)
	var length:=middle.distance_to(safe)
	_cam_dist=length if snap or was_scoped else minf(length,_cam_dist+dt*6.1)
	eye=middle+middle.direction_to(safe)*_cam_dist
	var compressed:=(1.-smoothstep(.68,1.88,_cam_dist))*smoothstep(.01,.21,intended-_cam_dist)
	var show:=_cam_dist>.37 and magnify<.24
	actors[0].visible=show or _split
	if _split:camera.set_cull_mask_value(13,show)
	var swing_abs:=maxf(kick*.44,.089*swing)
	if not reduced:
		target+=(right*sin(_sway*71.)+Y*cos(_sway*89.))*swing_abs
	target+=behind*(.36-.27*scope)*(1.-glass)
	if _pair_weight>.0:
		# Let both hands and the rescued operator remain in the lower
		# third, then glide back to the original line on release.
		target-=Y*(_pair_weight*(.179*_aim_range))
	focus=target
	var view:Vector3=eye.direction_to(target)
	if view.length_squared()<.0001:view=face
	var optic:=view.rotated(Y,-_impact_axis.x-.012*_injury)
	var local_right:=optic.cross(Y).normalized()
	if local_right.length_squared()<.01:local_right=right
	optic=optic.rotated(local_right,_impact_axis.y)
	var ordinary:=clampf(lerpf(52.5,stock.w,scope)
			+narrow*23.3+compressed*6.5+_move_speed*(1.-scope)*(.0 if is_tutorial else 2.2)+pull*3.,36.,89.)
	camera.fov=Optic.fov(ordinary,narrow,magnify)
	camera.look_at_from_position(eye,eye+optic,Y)
	if not reduced:
		camera.rotate_object_local(Vector3.BACK,_bank+.007*_injury-.0085*_strafe*(1.-scope))
	turn_free=move_toward(turn_free,0.,dt)

func _redraw(dt:float,snap:bool=false,built:bool=false)->void:
	if approach_deck:approach_deck.frame(sim.player,dt)
	field_audio.tick(dt,sim.aiming)
	if _gate_obstacle>=0:
		if sim.raising or sim.task>=2:
			sparks._scars.discard_panel(_obstacles[_gate_obstacle].grow(-.15))
		if sim.task>=2:
			# One transition, before either camera sweeps or any new effects.
			_obstacles.remove_at(_gate_obstacle)
			_gate_obstacle=-1
			data=sim.layout
			sparks.survey(data,scene)
			sparks.bind_survey(sim.space)
	if not built:_pose(sim.player,dt)
	_camera(dt,snap)
	if is_range:scene.present(sim)
	else:
		_lens=camera.global_transform
		_side_tan=tan(deg_to_rad(camera.fov)*.5)*camera.get_viewport().get_visible_rect().size.aspect()
		_side_pad=2.06*sqrt(1.+_side_tan*_side_tan)
		if not built:
			for row in sim.foes:_pose(row,dt)
		battery_view.present(self,dt)
	if is_operation:
		sim.partner.present(self,dt)
		mist.present(self,dt)
		if escort:escort.present(self,sim.sortie.clock,sim.sortie.target)
		scene.react(sim.task,sim.complete)
		if theatre_fx:theatre_fx.sync(self,dt)
		if sim.index==16:scene._map.drive_gate(sim.heard_pharmacy,sim.lift,sim.chain_pull)
	scene.tick(dt)
	if entry:entry.update(sim,acquired)
	if people:people.present(self,dt)
	if surveillance:surveillance.present(self,dt)
	sparks.mark(sim.player,sim.foes)
	sparks.tick(dt)
func visual(dt:float)->void:
	_redraw(dt)
func refresh_detail(q:int,steady:bool)->void:
	reduced=steady
	scene.reduced=steady
	scene.set_quality(q)
	if approach_deck:approach_deck.refresh_detail(q,steady)
	sparks.setup(q,steady)
	if tier==q:return
	sparks.survey(data,scene)
	tier=q
	_last_hand.clear()
	_last_armor.clear()
	_at_rest.clear()
	_pose_age.clear()
	_pose_action.clear()
	for unit in actors.values():unit.setup(unit.role,tier)
	_redraw(.0)
func rotate_view(look:Vector2,dt:float)->void:
	if look.length_squared()>.00001:
		var screen:Vector2=look*dt*Optic.stick(scope,magnify,camera)
		yaw=wrapf(yaw-screen.x*2.92,-PI,PI)
		pitch=clampf(pitch-screen.y*1.98,-.98,.77)
		turn_free=2.2

func recenter()->void:
	turn_free=0.
	pitch=0.
	_is_dragging=false
	_keep_free=false
	_centred=false
	manual=false
	aim_px=Vector2.INF
	sim.set_aim_ray()
	var point:=_target()
	if is_range and (not _range_assist or sim.remaining>0):point=sim.player.pos+Vector3(.23,1.25,-6.65)
	if point.is_finite():
		var d:Vector3=point-sim.player.pos
		yaw=_angle(d)
		_aim_range=maxf(1.42,Vector2(d.x,d.z).length())
		pitch=atan2(d.y-_pivot_height,_aim_range)
	else:yaw=0.
func select_target()->void:
	if is_range and sim.remaining>0:return
	sim.press("target")
	_range_assist=true
	_quiet_lock=true
	turn_free=0.
	_centred=false
	_keep_free=false
	manual=false
	sim.set_aim_ray()
func swap_shoulder()->void:
	shoulder=-shoulder
func reticle_px()->Vector2:
	if sim.player.hand=="knife":return Vector2.INF
	if sim.manual_aim and aim_px.is_finite():return aim_px
	var at:Vector3=sim.aim_contact
	if at.is_finite() and not camera.is_position_behind(at):return camera.unproject_position(at)
	return camera.get_viewport().get_visible_rect().get_center()

# Preserve whatever world point was under the cursor when entering shoulder
# view. This is a one-time projection of a surface, not target tracking.
func _take_bearing(point:Vector2)->void:
	var begin:=camera.project_ray_origin(point)
	var normal:=camera.project_ray_normal(point)
	var shape=sim._barrel.targets
	shape.clear()
	var sniper:bool=sim.player.hand=="sniper"
	var reach:=Optic.REACH if sniper else 48.
	var hit:Dictionary=shape.trace(sim.space,sim.foes,begin,begin+normal*reach)
	var to:Vector3=hit.point-sim.player.pos-Y*_pivot_height
	if to.dot(direction)<.56:to=begin+normal*14.-sim.player.pos-Y*_pivot_height
	var length:=Vector2(to.x,to.z).length()
	if length>.05:
		yaw=_angle(to)
		pitch=clampf(atan2(to.y,length),-.98,.77)
		_aim_range=clampf(length,1.12,reach if sniper else 36.)

func _aim(pointer:Vector2)->Vector3:
	if not pointer.is_finite():return Vector3.INF
	var start:=camera.project_ray_origin(pointer)
	var ray:=camera.project_ray_normal(pointer)
	var best:=INF
	var picked:=Vector3.INF
	for foe in sim.foes:
		if foe.hp<=0.:continue
		var pt:Vector3=foe.pos+Y*1.03
		if camera.is_position_behind(pt):continue
		var screen:=camera.unproject_position(pt)
		var high:=camera.unproject_position(pt+Y*.8)
		var radius:=maxf(46.,screen.distance_to(high)*1.1)
		var dist:=screen.distance_to(pointer)/radius
		if dist<1.28 and dist<best:
			best=dist;picked=foe.pos
	if picked.is_finite():return picked
	if sim.aiming:
		var at=Plane(Y,1.1).intersects_ray(start,ray)
		if at is Vector3:return at-Y*1.1
	return Vector3.INF
func drive(dt:float,move:Vector2,look:Vector2,held:Dictionary,pointer:Vector2)->void:
	var gun:bool=_landing or sim.player.hand!="knife"
	sim.at_ease=_landing or (sim.approaching and sim.stats.shot==0) or (is_operation and (sim.free_floor() or sim.confirmed)) or (infiltrating and (not sim.alert or sim._searching))
	var rect:=camera.get_viewport().get_visible_rect()
	var pivot:=rect.get_center()
	var precision:bool=sim.player.hand=="sniper" and held.get("aim",false)
	var mouse_ads:bool=held.get("mouse_ads",false) or precision
	# Knife auto-facing must not pan the view while the left thumb steers.
	if not gun and held.get("touch_move",false):turn_free=2.2
	var raw:Vector2=held.get("orbit",Vector2.ZERO)
	var moved:=raw.length_squared()>.00001 or look.length_squared()>.00001
	if precision or moved or held.get("new_pointer",false):_quiet_lock=false
	if _quiet_lock:pointer=Vector2.INF
	if not gun:
		_centred=false
		_range_assist=false
		_keep_free=false
		_is_dragging=false
	var timed:bool=is_range and sim.remaining>0
	if timed:
		_quiet_lock=false
		_range_assist=false
	var no_assist:bool=timed or held.get("free_sight",false)
	var locked:bool=held.get("free_sight",false)
	if locked:
		_quiet_lock=false
		pointer=Vector2.INF
	var centre_enter:=gun and mouse_ads and not _is_dragging and (not locked or precision)
	var from_pad:=gun and not mouse_ads and not pointer.is_finite()
	if gun and (moved or centre_enter):
		_keep_free=true
		_range_assist=false
	if centre_enter and not _quiet_lock:_take_bearing(pointer if pointer.is_finite() else pivot)
	if gun and not _quiet_lock and (mouse_ads or moved or locked):turn_free=2.2
	if from_pad and not no_assist and not held.get("aim",false) and not held.get("attack",false) and turn_free<=0. and not is_range:_keep_free=false
	_is_dragging=gun and mouse_ads
	_centred=gun and not _quiet_lock and (mouse_ads or (not pointer.is_finite() and (_keep_free or no_assist)))
	manual=gun and (_centred or pointer.is_finite())
	if gun and locked and not precision and magnify<=.0:_aim_range=lerpf(_aim_range,12.,1.-exp(-11.*dt))
	# A stick or thumb at rest must eventually give control back to the
	# assisted camera. Setting this timer while _keep_free was true latched
	# manual mode forever, even after releasing both aim and fire.
	if manual and (mouse_ads or moved or pointer.is_finite() or held.get("aim",false) or held.get("attack",false)):
		turn_free=2.2
	var before_pitch:=pitch
	rotate_view(look,dt)
	if raw.length_squared()>.000001:
		var angle:=Optic.mouse(camera,magnify)
		yaw=wrapf(yaw-raw.x*angle,-PI,PI)
		pitch=clampf(pitch-raw.y*angle,-.98,.77)
		turn_free=2.2
	if manual:
		# Clicks, including a complete down/up in one display frame, hit the
		# rendered pixel. The centre takes over as the zoom begins.
		var pixel:Vector2=pivot if _centred and not centre_enter else pointer
		if not pixel.is_finite():pixel=pivot
		aim_px=pivot if _centred else pixel
		var origin:=camera.project_ray_origin(pixel)
		var ray:=camera.project_ray_normal(pixel)
		if _centred and moved:
			var dx:=wrapf(yaw-baseline,-PI,PI)
			var dy:=pitch-before_pitch
			if not centre_enter:ray=ray.rotated(Y,dx).rotated(camera.global_basis.x,dy)
		sim.set_aim_ray(origin,ray)
	else:
		aim_px=Vector2.INF
		sim.set_aim_ray()
	var travel_yaw:=yaw
	if not gun:
		var horizontal:Vector3=-camera.global_basis.z
		if horizontal.length_squared()-horizontal.y*horizontal.y>.06:
			travel_yaw=_angle(horizontal)
	# A corner changes the foot and lean, never the selected camera shoulder.
	_shoulder_weight=lerpf(_shoulder_weight,shoulder,1.-exp(-14.*dt))
	if absf(_shoulder_weight-shoulder)<.002:_shoulder_weight=shoulder
	sim.player.mount=_shoulder_weight
	var world:=move.rotated(-travel_yaw)
	var keys:=held.duplicate()
	keys.view_forward=_face(travel_yaw)
	if _landing and not sim.weapons_ready:
		keys.erase("aim")
		keys.erase("attack")
		keys.erase("guard")
	var target_point:=Vector3.INF if gun else _aim(pointer)
	if _landing and sim.player.hand=="knife":target_point=sim.player.pos+keys.view_forward*2.
	sim.tick(dt,world,target_point,keys)
	if _landing:_stop_at_props()
	_redraw(dt)
func release_inputs()->void:
	_is_dragging=false
	_keep_free=false
	_quiet_lock=false
	_range_assist=false
	manual=false
	_centred=false
	turn_free=0.
	aim_px=Vector2.INF
	sim.reset_input()
func walk_goal()->Vector3:
	if sim.index==0 and not acquired:return entry.crate
	if remain_target.is_finite():return remain_target
	return data.exit

func close_enough()->bool:
	var from:Vector3=sim.player.pos
	var to:=walk_goal()
	return from.distance_to(to)<=interact_range and sim.space.can_cut(from,to)

func start_walk(reload_from_save:bool,armed:bool,spot:Vector3=Vector3.INF)->void:
	_landing=true
	acquired=armed
	sim.clear_floor=true
	sim.at_ease=true
	var p=sim.player
	# Restoring a checkpoint is the only time we construct a resting pose.
	# A live clear keeps the same ADS, swivel, gait and trigger.
	if sim.index==0 and not armed and sim._state!="dodge":
		sim._state=""
		sim._time_left=.0
		p.action="idle"
		sim._buffer.clear()
	if reload_from_save:
		sim.won=true;sim._ending=true
		if sim.index in [5,10] and sim.boss<0:
			var which:="chief" if sim.index==5 else "warden"
			sim._join(which,Vector3(0.,.0,-14.21),0,-1)
		for f in sim.foes:
			f.hp=.0;f.death_age=6.;f.phase=1.
			f.action="down" if f.kind in ["chief","warden"] else "death"
		p.pos=spot if spot.is_finite() and sim.space.clear(spot) else sim.space.slide(data.exit,Vector3(.0,.0,3.47))
		follow=p.pos
	if sim.index in [5,10] and sim.boss>=0:
		var boss:Dictionary=sim.foes[sim.boss]
		if spot.is_finite() and reload_from_save and sim.space.clear(spot):boss.pos=spot
		remain_target=boss.pos
		if reload_from_save:p.pos=sim.space.slide(boss.pos,Vector3(.0,0.,2.19))
	if acquired and sim.index==0:sim.collect_arms()
	if reload_from_save:
		if p.hand!="knife":p.action="carry"
		var path:=walk_goal()-Vector3(p.pos)
		yaw=_angle(path) if path.length()>1.5 else .0
		_redraw(.0,true)

func approach(dt:float,move:Vector2,look:Vector2,run:bool=false,held:Dictionary={})->bool:
	if not _landing:start_walk(false,sim.weapons_ready)
	var keys:=held.duplicate()
	keys.run=run
	keys.free_sight=true
	drive(dt,move,look,keys,Vector2.INF)
	return close_enough()

func _stop_at_props()->void:
	var p=sim.player
	if sim.index==0:
		var delta:Vector3=p.pos-entry.crate
		if absf(delta.z)<.71 and absf(delta.x)<1.1:
			if .71-absf(delta.z)<1.1-absf(delta.x):p.pos.z=entry.crate.z+(.711 if delta.z>=0 else -.711)
			else:p.pos.x=entry.crate.x+(1.101 if delta.x>=0 else -1.101)
	if sim.index in [7,8,9,11] and p.pos.z<data.exit.z-.08 and absf(p.pos.x-data.exit.x)<.74:p.pos.z=data.exit.z-.08
