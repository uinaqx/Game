## The simulation owns all positions and shot ages, including in split view.
## Detail changes switch the projection in place without restarting a bound.
extends Node3D
const Actor=preload("res://cast/operator.gd")
const Kit=preload("res://front/platoon_kit.gd")
const Stride=preload("res://front/platoon_stride.gdshader")
const UP:=Vector3.UP
const LIMITS:=[3,5,7,8]
const RANGE:=[11.,16.,20.,23.]
var _uniforms:Dictionary={}
var _rigs:Dictionary={}
var _spare:Array[Actor]=[]
const Contacts=preload("res://combat/impact_scars.gd")
var _contact:Contacts
var _column:MultiMesh
var _streaks:MultiMesh
var _count:=0
var _tier:=-1
var _kit:=Kit.new()

func _batch(label:String,mesh:Mesh,paint:Material,capacity:int,body:bool)->MultiMesh:
	var node:=MultiMeshInstance3D.new()
	node.name=label
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=body
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=capacity
	if body:
		for i in capacity:batch.set_instance_color(i,Color.WHITE)
	batch.visible_instance_count=0
	node.multimesh=batch
	node.material_override=paint
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return batch

func setup(stage)->void:
	if _column==null:
		# The main scar pass already has a full roster of defenders.
		# Share its shoe projection in one separate contact batch.
		_contact=Contacts.new()
		_contact.name="Boots"
		add_child(_contact)
		_contact.setup(load("res://combat/impact_mask.png"),0)
		var paint:=ShaderMaterial.new()
		paint.shader=Stride
		_column=_batch("Sections",_kit.distant(),paint,16,true)
		var glow:=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo=true
		glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		_streaks=_batch("Crossfire",BoxMesh.new(),glow,40,false)
	# Allocate today's detail budget and build the three weapon meshes
	# before combat. A bounding section must never pause the first pan.
	_tier=clampi(stage.tier,0,3)
	if _rigs.is_empty() and _spare.is_empty():
		var troops:Array=stage.sim.battle.platoon.troops
		for i in mini(troops.size(),LIMITS[_tier]):
			var unit:=_borrow(i,troops[i].hand)
			unit.visible=false
		for unit in _rigs.values():_spare.append(unit)
		_rigs.clear()
		_issue(true)
	sync(stage,.0)

func _issue(second:bool)->Mesh:
	var key:=int(second)+2*int(_tier==0)
	if not _uniforms.has(key):_uniforms[key]=_kit.uniform(second,_tier==0)
	return _uniforms[key]

func _borrow(i:int,hand:String)->Actor:
	var unit:Actor
	if _spare.is_empty():
		unit=Actor.new()
		add_child(unit)
		unit.setup("guard",0)
		# Only the helmet is baked into the uniform. Individual rifles
		# share the same lightweight resources used by the sentries.
		unit.face.free()
		unit.face=null
		unit._material.set_shader_parameter("cloth_dye",Vector3.ONE)
	else:
		unit=_spare.pop_back()
		unit._m.gait.reset()
	unit.visible=true
	unit.weapon(hand)
	unit._art.mesh=_issue(i>=6)
	unit._art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _tier>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit._material.set_shader_parameter("detail",float(mini(_tier,2)))
	_rigs[i]=unit
	return unit

func _pose(p,i:int,dt:float,steady:bool)->void:
	var a:Dictionary=p.troops[i]
	var unit:Actor=_rigs.get(i)
	if not unit:
		unit=_borrow(i,a.hand)
		dt=.0
	unit.position=a.pos
	if a.hp<=.0:unit.position.y-=smoothstep(3.8,4.46,a.death_age)*.74
	unit.rotation.y=a.yaw
	unit.combat_pose=a
	unit.head_turn=Vector3(.0,a.scan,.0)
	unit.chest_turn=Vector3.ZERO
	unit.flash=.0 if steady else minf(.2,a.hit)
	unit.stain=1.-a.hp/a.max_hp
	unit.cover_depth=a.low
	unit.locomotion(a.stride,a.walk)
	if a.action=="kneel":
		# Keep the carbine down the outside of the knee. The free hand
		# presses the dressing on the wounded operator or his own chest.
		var pulse:=.032*sin(p.clock*11.)
		var hand:=unit.global_transform*Vector3(-.054,.763+pulse,-.256)
		if a.treat>=0:
			var wound:Dictionary=p.troops[a.treat]
			hand=wound.pos+Vector3(-.195,.855+pulse,-.24).rotated(UP,wound.yaw)
		else:
			unit.head_turn.x=.117
			unit.chest_turn.x=.145
		unit.grip(true,Transform3D(unit.global_basis*Basis.from_euler(Vector3(-.62,-.13,1.29)),hand),.37)
		unit.grip(false,unit.global_transform*Transform3D(Basis.from_euler(Vector3(-.57,.0,-.41)),Vector3(.36,.57,-.27)))
	else:
		unit.release_grip(true)
		unit.release_grip(false)
	if dt>.0:unit.blend_step(dt)
	unit.pose(a.action,a.phase,a.amount,a.pitch)

func _far(index:int,a:Dictionary)->void:
	var speed:=clampf(a.vel.length()/5.8,.0,1.)
	var lift:float=a.pitch+a.kick*.51
	if a.action=="kneel":lift=-.7
	elif a.action=="reload":lift=-.41
	elif a.action=="carry":lift=-.23
	var turn:=Basis(UP,a.yaw)
	# One instanced mesh, with an integer equipment index above the
	# fractional stride. The shader receives the same weapon as the rig.
	var walk:float=a.walk+(2. if a.hand=="lmg" else 1. if a.hand=="smg" else .0)
	var at:Vector3=a.pos
	if a.hp<=.0:
		# The far impostor also falls and stays down if it crosses the
		# detail boundary. Rotate about the hips, keeping feet grounded.
		var t:=smoothstep(.08,.87,a.phase)
		turn=Basis(UP,a.yaw+a.fall_axis*t)
		at+=UP*.26*t-turn.z*.83*t
		turn=turn*Basis(Vector3.RIGHT,t*PI*.5)
		at.y-=smoothstep(3.8,4.46,a.death_age)*.74
		speed=-t
		lift=-1.51*t
	_column.set_instance_transform(index,Transform3D(turn,at))
	_column.set_instance_custom_data(index,Color(walk,speed,a.low,lift))

func _beam(base:Vector3,axis:Basis,size:Vector3,tint:Color)->void:
	if _count>=_streaks.instance_count:return
	_streaks.set_instance_transform(_count,Transform3D(axis.scaled_local(size),base))
	_streaks.set_instance_color(_count,tint)
	_count+=1

func _effects(rounds:Array[Dictionary],steady:bool)->void:
	_count=0
	for shot in rounds:
		var ray:Vector3=shot.point-shot.origin
		var distance:=ray.length()
		if distance<.03:continue
		var axis:=Basis.looking_at(ray,UP)
		var age:float=shot.age
		var power:=.43 if steady else 1.
		var color:=Color(1.,.46,.19) if shot.back else Color(.85,.98,.73)
		var width:=.029 if shot.back else .021
		var start:Vector3=shot.origin
		# A moving section of the actual clipped ray, never a full-length
		# beam reaching into the other side of the shot obstruction.
		var portion:=clampf(age/.117,.0,1.)
		var head:=minf(distance,distance*portion+.57)
		var span:=minf(head,minf(5.,distance*.24))
		_beam(start-ray.normalized()*(span*.5-head),axis,Vector3(width,width,span),Color(color,power*(1.-portion*.82)))
		if age<.073:
			var center:=start-axis.z*.127
			_beam(center,axis,Vector3(.107,.107,.25),Color(1.,.83,.48,power))
			if not steady and _tier>0:
				_beam(center,axis,Vector3(.047,.267,.066),Color(1.,.51,.19,.74))
				_beam(center,axis,Vector3(.231,.038,.053),Color(1.,.6,.25,.69))
		if shot.zone in ["cover","floor","shield"] and age>.071 and not steady:
			_beam(shot.point+shot.normal*.022,axis,Vector3(.071,.154,.052),Color(1.,.68,.23,.78))
	_streaks.visible_instance_count=_count

func sync(stage,dt:float)->void:
	var p=stage.sim.battle.platoon
	var lens:Camera3D=stage.camera
	var eye:=lens.global_position
	var view:=lens.global_basis
	var hero:Vector3=stage.sim.player.pos+UP*1.36
	var split:bool=stage._split
	var tier:int=clampi(stage.tier,0,3)
	var changed:=_tier!=tier
	_tier=tier
	var limit:float=RANGE[tier]
	var width:=tan(deg_to_rad(lens.fov)*.5)*lens.get_viewport().get_visible_rect().size.aspect()
	var chosen:Array[int]=[]
	var costs:=PackedFloat32Array()
	var visible_ids:Array[int]=[]
	for i in p.troops.size():
		var a:Dictionary=p.troops[i]
		if a.hp<=.0 and a.death_age>4.5:continue
		var at:Vector3=a.pos+UP*(1.24-a.low*.47)
		var rel:=at-eye
		var d:=rel.length_squared()
		var z:float=-rel.dot(view.z)
		var side:=absf(rel.dot(view.x))
		if not split:
			if d<.51 or z< -1.25:continue
			if z<2.6 and Geometry3D.get_closest_point_to_segment(at,eye,hero).distance_squared_to(at)<.39:continue
			if stage.sim.aiming and z>.0 and z<12. and side<.47 and absf(rel.dot(view.y))<.79:continue
		else:
			d=minf(d,at.distance_squared_to(stage.sim.ally.pos))
		visible_ids.append(i)
		if _rigs.has(i):d*=.78
		if d>limit*limit:continue
		if not split and side>z*width+.65:continue
		var rank:=costs.bsearch(d)
		costs.insert(rank,d)
		chosen.insert(rank,i)
	if chosen.size()>LIMITS[tier]:chosen.resize(LIMITS[tier])
	for i in _rigs.keys():
		if changed or not chosen.has(i):
			var unit:Actor=_rigs[i]
			unit.visible=false
			_spare.append(unit)
			_rigs.erase(i)
	var distant:=0
	for i in visible_ids:
		if chosen.has(i):_pose(p,i,dt,stage.reduced)
		else:
			_far(distant,p.troops[i])
			distant+=1
	_column.visible_instance_count=distant
	_contact.shade(null,_rigs,0,true)
	for i in visible_ids:
		if _rigs.has(i):continue
		var foot:Vector3=p.troops[i].pos
		if split or foot.distance_squared_to(eye)<1600.:
			_contact._patch(foot,Vector3.RIGHT,.94,.99,.31)
	_contact.multimesh.visible_instance_count=_contact._count
	_contact.visible=_contact._count>0
	_effects(p.fire.rounds,stage.reduced)
