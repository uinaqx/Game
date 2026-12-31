## The control shift occupies the room before contact. Staff never join a
## patrol or a reinforcement queue. Only the player's line of fire sees them.
extends Node3D

const Cast=preload("res://cast/operator.gd")
const Targets=preload("res://combat/sim_targets.gd")
const Props=preload("res://world/people_props.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Reaction=preload("res://combat/reaction.gd")
const Gait=preload("res://cast/op_gait.gd")
const Y=Vector3.UP
const FIRST:=1001
const LEAD:=.64
var civilians:Array[Dictionary]=[]
var recorder:=Vector3.INF
var chief:=Vector3.INF
var _cast:Array[Cast]=[]
var _pursuit:Dictionary={}
var _deck:Props
var _space
var _tier:=0
var _clock:=.0
var _alarm:=-1.
var _tape_left:=.0
var _finished:=false

func setup(stage)->void:
	var id:int=stage.sim.index
	_tier=stage.tier
	if id not in [3,4,5,9,10,11]:
		_finished=true
		return
	_space=stage.sim.space
	_deck=Props.new()
	_deck.configure(id,_tier)
	match id:
		3:
			_deck.gantry(stage)
			var start:=Vector3(-2.34,Props.H,Props.FRONT)
			_pursuit=_role(stage,start,-2.82,"chief",0)
			_route(_pursuit,[Vector3(Props.EAST,Props.H,Props.FRONT),Vector3(Props.EAST,Props.H,-14.19)])
			_pursuit.speed=4.05
		4:recorder=_deck.tape(self,stage.scene)
		5:
			# Opposite edges of the raised harbour chart. Keep off the
			# patrol's centre lane and round the electrical racks outboard.
			_staff(stage,0,-1.38,-2.875,.0,1.184,[[-3.38,-2.18],[-8.21,-2.81],[-8.63,-10.5]])
			_staff(stage,1,1.22,-5.51,PI,1.184,[[2.76,-5.67],[2.79,-8.63],[7.75,-9.5]])
		9:
			_staff(stage,0,-.89,-2.10,PI,1.08,[[-3.94,-3.69],[-4.42,-7.82],[-8.45,-8.12]])
			_staff(stage,1,5.74,-9.61,PI,1.10,[[7.14,-10.26]])
		10:
			_staff(stage,0,-1.16,-2.48,PI,1.135,[[-3.56,-3.32],[-7.65,-5.82],[-10.17,-6.57]])
			_staff(stage,1,9.67,-10.04,.0,1.135,[[10.54,-8.71]])
		11:
			_staff(stage,1,2.51,-1.27,PI,1.17,[[3.33,-5.87],[6.32,-8.79]])
			_staff(stage,0,-2.78,-5.02,PI,1.13,[[-4.33,-6.39],[-9.71,-8.42]])
	_deck.flush(self,stage.scene._paint,stage.scene._print)
	if not civilians.is_empty():_deck=null

func _role(stage,start:Vector3,yaw:float,role:String,slot:int)->Dictionary:
	var chief_role:=role=="chief"
	var row:Dictionary=stage.sim._person(FIRST+slot,role,start,32.,"pistol" if chief_role else "none")
	row.merge({"kind":"staff","armor":.0,"slot":slot,"initial":yaw,"escaped":false,
		"port":-1,"progress":.0,"lag":.0,"release":.0,"age":.0,"speed":4.15+.18*slot})
	row.yaw=yaw
	var unit:=Cast.new()
	unit.name="Overpass" if chief_role else "Staff"+str(slot+1)
	add_child(unit)
	_cast.append(unit)
	_dress(stage,row)
	return row

func _dress(stage,row:Dictionary)->void:
	var unit:=_cast[row.slot]
	unit.setup(row.role,_tier)
	unit.weapon(row.hand)
	if row.role=="doctor":
		# Use the same physical scale as the hit skeleton. The clean-room
		# cap, mask and safety glasses move with the atlas, including a fall.
		unit.scale=Vector3.ONE/unit._character_scale
		unit.face.setup("commander" if row.slot else "bare",_tier)
		Props.protection(unit.face,stage.scene,row.slot)

func _staff(stage,port:int,x:float,z:float,yaw:float,height:float,marks:Array)->void:
	var start:=Vector3(x,0.,z)
	var row:=_role(stage,start,yaw,"doctor",civilians.size())
	row.port=port
	row.staff_pose=Targets.Shape.new()
	row.staff_pose.joints.resize(20)
	row.desk=height
	civilians.append(row)
	var route:=[]
	for point in marks:route.append(Vector3(point[0],0.,point[1]))
	var inside:=Plan.inward(port)
	var foot:Vector3=stage.sim._ports[port]
	route.append(foot)
	route.append(foot-inside*1.36)
	_route(row,route)
	_deck.reader(start+Y*height,yaw,row.slot)

# Fillet the turns in XZ. Sample by travelled distance, so the feet keep
# their cadence through the corner and the runner anticipates the exit.
func _route(row:Dictionary,via:Array)->void:
	var path:=Curve3D.new()
	path.bake_interval=.085
	path.add_point(row.pos)
	for i in via.size()-1:
		var corner:Vector3=via[i]
		var before:Vector3=path.get_point_position(path.point_count-1)-corner
		var after:Vector3=via[i+1]-corner
		var cut:=minf(.88,minf(before.length(),after.length())*.45)
		var a:=before.normalized()*cut
		var b:=after.normalized()*cut
		path.add_point(corner+a,Vector3.ZERO,-a*.58)
		path.add_point(corner+b,-b*.58)
	path.add_point(via[-1])
	row.path=path
	row.length=path.get_baked_length()
	var lead:Vector3=path.sample_baked(.42)-row.pos
	row.bearing=atan2(-lead.x,-lead.z)

func near_recorder(p:Vector3)->bool:
	if not recorder.is_finite():return false
	return Vector2(p.x-recorder.x,p.z-recorder.z).length_squared()<=1.92*1.92

func play_tape(duration:float)->void:
	if not recorder.is_finite():return
	_tape_left=maxf(duration,.0)
	_deck.transport(.0,_tape_left>.0)

func hit(uid:int,damage:float,from:Vector3)->bool:
	var i:=uid-FIRST
	if i<0 or i>=civilians.size() or damage<=.0:return false
	var f:=civilians[i]
	if f.hp<=.0:return false
	if _alarm<.0:_alarm=_clock
	var away:Vector3=(f.pos-from).slide(Y).normalized()
	Reaction.start(f,Y*1.2,away,"body",clampf(damage/32.,.39,1.))
	f.hit=.14
	f.hp=maxf(.0,f.hp-damage)
	if f.hp<=.0:
		f.action="death"
		f.phase=.0
		f.stride=Vector2.ZERO
		f.vel=Vector3.ZERO
		f.fall_axis=Reaction.fall_axis(_space,f,away)
	return true

func _contact(sim)->bool:
	if sim.index>=9:
		return sim.alert and not sim._searching and (not sim.inherited or _clock>.96)
	if sim.shot_age<INF or sim.damage_age<INF or sim.player.action in ["heavy","slash","special"]:return true
	for f in sim.foes:
		if f.action in ["shoot","slash","heavy","charge"] or f.hp<f.max_hp:return true
	return false

func _exit(row:Dictionary)->void:
	row.escaped=true
	row.hp=.0
	_cast[row.slot].visible=false

func present(stage,dt:float)->void:
	if _finished:return
	if recorder.is_finite():
		_tape_left=maxf(.0,_tape_left-dt)
		_deck.transport(dt,_tape_left>.0)
		return
	if stage._landing and stage.sim.won and _clock==.0:
		# Resuming a completed room must never replay an escape.
		for f in civilians:_exit(f)
		if not _pursuit.is_empty():_exit(_pursuit)
		chief=Vector3.INF
		_finished=true
		return
	if stage.tier!=_tier:
		_tier=stage.tier
		for f in civilians:
			if not f.escaped:_dress(stage,f)
		if not _pursuit.is_empty():_dress(stage,_pursuit)
	# Meng waits for the passenger to leave the water lock. His old
	# wall-clock start was hidden behind the closed doors on a slow walk.
	if not _pursuit.is_empty() and stage.approach_deck and stage.sim.player.pos.z>stage.approach_deck.threshold_z-.95 and _clock<=.0:
		_overpass(.0)
		return
	_clock+=dt
	if not _pursuit.is_empty():
		_overpass(dt)
		return
	if _alarm<.0 and _contact(stage.sim):_alarm=_clock
	var done:=true
	for f in civilians:
		if f.escaped:
			if f.release>.0:
				_shutter(stage,f,dt)
				done=false
			continue
		var unit:=_cast[f.slot]
		if f.hp<=.0 and f.death_age>.93 and unit.settled() and f.release<=.0:continue
		done=false
		var shock:float=_clock-_alarm-.096-.212*f.slot if _alarm>=.0 else -1.
		Reaction.decay(f,dt)
		f.hit=maxf(.0,f.hit-dt)
		if f.hp<=.0:
			f.death_age+=dt
			f.phase=minf(1.,f.death_age/.82)
		elif shock>LEAD:
			_run(f,dt,shock-LEAD)
		else:
			f.phase=fposmod(_clock*.39+f.slot*.53,1.)
			f.yaw=lerp_angle(f.initial,f.bearing,smoothstep(.31,LEAD,shock))
		_shutter(stage,f,dt)
		if f.escaped:continue
		# Distant stationary staff can share samples. Route, health,
		# bearing and collision always advance, even behind the player.
		f.age+=dt
		unit.position=f.pos
		unit.rotation.y=f.yaw
		if f.hp>.0 and shock<.0 and dt>.0 and f.hit<=.0:
			var far:=unit.position.distance_squared_to(stage.camera.position)>100.
			if f.age<(.095 if far else .043 if _tier<2 else .023):continue
		_gesture(unit,f,shock)
		unit.flash=.0 if stage.reduced else f.hit
		unit.combat_pose=f
		unit.locomotion(f.stride,f.walk)
		if dt>.0:unit.blend_step(f.age)
		unit.pose(f.action,f.phase,f.amount,f.pitch)
		if f.hp>.0:_contacts(unit,f.staff_pose)
		f.age=.0
	_finished=done

# Reuse each rendered pose as a collision sample. The desk contacts, head
# turn and hands raised in alarm all use IK beyond the generic idle pose.
# Match sim_targets.Shape's joint order directly without a second IK pass.
const LIMBS:=[
	["shoulder_l","elbow_l","wrist_l","hand_l","thigh_l","knee_l","foot_l"],
	["shoulder_r","elbow_r","wrist_r","hand_r","thigh_r","knee_r","foot_r"]]
func _contacts(unit:Cast,shape:Targets.Shape)->void:
	var world:=unit.global_transform
	var b:=unit.bones
	shape.head=world*b.head
	shape.sternum=world*b.chest.origin
	var j:=shape.joints
	j[0]=world*(b.hip*Vector3(.0,.027,.0))
	j[1]=world*(b.chest*Vector3(.0,.021,.004))
	j[2]=shape.head*Vector3(.0,.047,-.034)
	j[3]=shape.head*Vector3(.0,.13,-.034)
	for side in 2:
		var start:=4+8*side
		for n in 7:
			j[start+n]=world*b[LIMBS[side][n]].origin
		j[start+7]=world*(b[LIMBS[side][6]]*Vector3(.0,-.027,-.146))

func _run(f:Dictionary,dt:float,time:float)->void:
	var path:Curve3D=f.path
	var speed:float=f.speed*smoothstep(.0,.32,time)
	f.progress=minf(f.length,f.progress+speed*minf(time,dt))
	var to:Vector3=path.sample_baked(f.progress)
	var ahead:Vector3=path.sample_baked(f.progress+.39)
	var behind:Vector3=path.sample_baked(f.progress-.095)
	var axis:=ahead-behind
	f.yaw=atan2(-axis.x,-axis.z)
	f.vel=(to-f.pos)/dt if dt>.0 else f.vel
	f.pos=to
	f.action="run"
	f.amount=clampf(speed/5.65,.19,1.)
	f.stride=Vector2(.0,-speed)
	f.walk=fposmod(f.walk+Gait.cadence(f.stride)*minf(dt,time),1.)
	f.phase=f.walk

func _shutter(stage,f:Dictionary,dt:float)->void:
	# The reinforcement clock stays independent. Keep the larger aperture
	# whenever a guard enters through a door at the same instant.
	var remain:float=f.length-f.progress
	var lift:=.0
	if f.hp>.0 and remain<3.47:
		if f.release<=.0 and stage.sim.door_times[f.port]<=.0:
			var gap:float=f.pos.distance_to(stage.sim.player.pos)
			stage.sim.cue.emit("release_lock",clampf(.51-gap*.018,.1,.37),.85+.05*f.slot)
		lift=2.6*(1.-smoothstep(1.96,3.47,remain))
		f.release=.38
		f.lag=lift
		f.pos.y=.055*(1.-smoothstep(.82,1.19,remain))
		if remain<=.001:_exit(f)
	elif f.release>.0:
		f.release=maxf(.0,f.release-dt)
		lift=f.lag*smoothstep(.0,.38,f.release)
	if lift<=.0:return
	var door:Node3D=stage.entry.doors[f.port]
	stage.entry._lift(door,maxf(door.position.y,lift))
	stage.entry.signals[f.port].visible=true

func _gesture(unit:Cast,f:Dictionary,shock:float)->void:
	var working:bool=shock<.0 and f.hp>.0
	var reach:=1.-smoothstep(.0,.19,shock)
	var duck:=smoothstep(.0,.18,shock)*(1.-smoothstep(.37,.69,shock))
	if f.hp<=.0:
		reach=.0
		duck=.0
	var t:float=_clock+f.slot*1.73
	f.pitch=-.38*reach
	unit.blink=1.-smoothstep(.0,.085,absf(fposmod(t,3.87)-.71))
	unit.mood="" if f.hp<=.0 else "neutral" if working else "fear"
	unit.head_turn=Vector3(-.08*reach+.246*duck,.154*sin(t*3.32)*reach+.49*duck,.05*sin(t*1.9)*reach)
	unit.chest_turn=Vector3(-.164*reach-.28*duck,.072*sin(t*2.31)*reach,.061*duck)
	for i in 2:
		if reach<=.0 and duck<=.0:
			unit.release_grip(i==0)
			continue
		var s:=i*2.-1.
		var cycle:=t*(5.72 if i else 3.81)
		var contact:=Vector3(s*(.135+.049*sin(t*2.6)),f.desk+.119+.047*maxf(.0,cos(cycle)),-.574+.039*sin(cycle))
		var protect:=Vector3(s*.202,1.48+.13*s,-.281)
		var target:=contact.lerp(protect,1.-reach)
		target=target.lerp(Vector3(.298*s,1.04,-.255),1.-maxf(duck,reach))
		var grip:=Basis.from_euler(Vector3(-.21+duck*1.13,-.21*s,-1.39*s))
		var yaw:=Basis(Y,f.yaw)
		unit.grip(i==0,Transform3D(yaw*grip,f.pos+yaw*target),.14,yaw*Vector3(.48*s,-.78,.33))

func _overpass(dt:float)->void:
	var f:=_pursuit
	var unit:=_cast[0]
	if not f.escaped:
		var look:=smoothstep(.25,.68,_clock)*(1.-smoothstep(.68,.97,_clock))
		unit.head_turn=Vector3(-.21*(1.-smoothstep(.29,.7,_clock)),.82*look,.0)
		unit.chest_turn=Vector3(-.095*look,.39*look,.04*look)
		if _clock>.86:_run(f,dt,_clock-.86)
		else:
			f.phase=_clock
			f.yaw=lerp_angle(f.initial,f.bearing,smoothstep(.54,.89,_clock))
		unit.position=f.pos
		unit.rotation.y=f.yaw
		unit.locomotion(f.stride,f.walk)
		if dt>.0:unit.blend_step(dt)
		unit.pose(f.action,f.phase,f.amount)
		chief=unit.point("hip")
		_deck.hatch(1.-smoothstep(1.88,3.66,f.length-f.progress))
		if f.progress>=f.length:
			_exit(f)
			chief=Vector3.INF
			f.release=.61
	else:
		f.release=maxf(.0,f.release-dt)
		_deck.hatch(smoothstep(.0,.58,f.release))
		_finished=f.release<=.0
