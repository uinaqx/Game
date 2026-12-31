## Visual layer for the specialist rows. Stage samples this after posing
## the actors and before the effects pass looks up their muzzle sockets.
extends RefCounted
const Plan=preload("res://combat/sim_plan.gd")
const Kit=preload("res://combat/battery_kit.gd")
const Effects=preload("res://combat/battery_fx.gd")
const Cast=preload("res://cast/operator.gd")
const Flight=preload("res://combat/specialists.gd")
const Sight=preload("res://cast/op_sight.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const TRUNNION:=Vector3(.145,.0,-.414)
var _fx:Effects
var _objects:Dictionary={}
var _meshes:Dictionary={}
var _free_rounds:Array[MeshInstance3D]=[]
var _blasts:Array[Dictionary]=[]
var _material:ShaderMaterial
var _tier:=-1
var _round_count:=0

func _mesh(key:String)->ArrayMesh:
	if not _meshes.has(key):_meshes[key]=Kit.new().bake_part(key,_tier)
	return _meshes[key]

# Called once per staged operator. Reserve meshes share a cache with
# live poses and can never leave a tripod floating at the staging point.
func warm(stage,row:Dictionary)->void:
	if _tier!=clampi(stage.tier,0,3):_profile(stage)
	match row.get("kind",""):
		"marksman":
			_mesh("cloak")
			_mesh("scope")
		"gunner":
			for piece in ["apron","mount","machine","traverse"]:_mesh(piece)
		"grenadier":
			_mesh("belt")
			_mesh("bomb")
		"warden":
			for piece in ["bomb","rocket","tube"]:_mesh(piece)
		"smg":_mesh("rig")
		"shotgun":_mesh("bandolier")

func _rigid(key:String)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.name=key.capitalize()
	obj.mesh=_mesh(key)
	obj.material_override=_material
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return obj

func _profile(stage)->void:
	_tier=clampi(stage.tier,0,3)
	_meshes.clear()
	_material=ShaderMaterial.new()
	_material.shader=Cast.Surface
	_material.set_shader_parameter("detail",float(_tier))
	_material.set_shader_parameter("cutline",3.)
	var identity:=PackedVector4Array()
	identity.resize(Cast.INDEX.size()*3)
	identity[0]=Vector4(1.,.0,.0,.0)
	identity[1]=Vector4(.0,1.,.0,.0)
	identity[2]=Vector4(.0,.0,1.,.0)
	_material.set_shader_parameter("joints",identity)
	for obj in _objects.values():
		if is_instance_valid(obj):obj.free()
	_objects.clear()
	for obj in _free_rounds:obj.free()
	_free_rounds.clear()
	if Plan.PERCHES.has(stage.sim.index):
		var spot:Vector3=Plan.PERCHES[stage.sim.index]
		var side:bool=stage.sim.index in [8,11]
		var deck:=_object(stage,"deck" if side else "davit",-1)
		deck.position=spot
		if side:deck.rotation.y=-signf(spot.x)*PI*.5

func _object(parent:Node3D,key:String,id:int)->MeshInstance3D:
	var slot:=key+str(id)
	if is_instance_valid(_objects.get(slot)):return _objects[slot]
	var part:=_rigid(key)
	parent.add_child(part)
	_objects[slot]=part
	return part

func _garment(unit:Cast,key:String,id:int)->void:
	var part:=_object(unit,key,id)
	if part.material_override==unit._material:return
	part.material_override=unit._material
	part.custom_aabb=unit._art.custom_aabb

func _station(stage,unit:Cast,f:Dictionary)->void:
	var mount:=_object(stage,"mount",f.uid)
	var gun:=_object(stage,"machine",f.uid)
	var arm:=_object(stage,"traverse",f.uid)
	var base:float=f.get("seat_yaw",f.yaw)
	mount.position=f.pos+TRUNNION.rotated(Y,base)
	mount.rotation.y=base
	if f.hp>.0 or gun.position==Vector3.ZERO:
		var trigger:Transform3D=unit.global_transform*unit.bones.weapon
		if f.action in ["reload","death","down","slash","heavy","parry","hurt"]:
			var axis:=Basis(Y,f.yaw)*Basis(X,f.pitch)
			trigger=Transform3D(axis,f.pos+TRUNNION.rotated(Y,f.yaw)+Y*1.384-axis*Kit.AXIS)
		gun.transform=trigger
		if unit.loadout=="rifle":
			unit.bones.muzzle=unit.bones.weapon.translated_local(Sight.RIFLE_TIP-Z*.56)
	elif f.hp<=.0:
		gun.rotation.x=lerpf(gun.rotation.x,-.152,smoothstep(.0,.41,f.death_age))
	var base_pin:=mount.position+Y*1.284
	var carriage:=gun.transform*Vector3(.0,-.052,.0)
	var offset:=carriage-base_pin
	arm.visible=offset.length_squared()>.003
	if arm.visible:
		var axis:=Basis.looking_at(-offset,Z if absf(offset.normalized().y)>.965 else Y)
		arm.transform=Transform3D(axis.scaled_local(Vector3(1.,1.,offset.length())),base_pin)
	if unit.loadout=="rifle":unit._gun.visible=false

func _actor(stage,unit:Cast,f:Dictionary)->void:
	if f.kind=="marksman":
		_garment(unit,"cloak",f.uid)
		if unit.loadout=="rifle" and unit._swap_from=="":
			unit._gun.mesh=_mesh("scope")
			unit.bones.muzzle=unit.bones.weapon.translated_local(Sight.RIFLE_TIP-Z*.36)
			unit.bones.optic=unit.bones.weapon.translated_local(Vector3(.0,.163,-.301))
		if f.get("descending",false) and f.hp>.0:
			_fx.egress(unit.point("hand_l"),unit.point("hip")+Y*.106,f.perch,f.edge)
	elif f.kind=="gunner":
		_garment(unit,"apron",f.uid)
		if f.get("fixed",false):_station(stage,unit,f)
	elif f.kind=="grenadier":_garment(unit,"belt",f.uid)
	elif f.kind=="shotgun":_garment(unit,"bandolier",f.uid)
	elif f.kind=="smg":_garment(unit,"rig",f.uid)
	var rocket:bool=f.pattern=="rocket" and f.hp>.0 and f.action in ["aim","shoot"]
	if rocket:
		unit._gun.visible=true
		unit._gun.mesh=_mesh("tube")
		unit.bones.muzzle=unit.bones.weapon.translated_local(Sight.RIFLE_TIP+Flight.LAUNCH)
	elif _meshes.has("tube") and unit._gun.mesh==_meshes.tube:unit.weapon(unit.loadout)
	if f.hp>.0 and f.pattern in ["rocket","grenade"] and f.action=="aim" and f.phase<1.:
		var palm:Transform3D=unit.global_transform*unit.bones.hand_l
		var flash:=unit.point("muzzle") if rocket else palm.origin
		if not rocket and f.phase>.136:
			_round(stage,"bomb",palm)
		_fx.charge(f,flash)

func _round(stage,key:String,pose:Transform3D)->void:
	if _round_count==_free_rounds.size():
		var part:=_rigid(key)
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(part)
		_free_rounds.append(part)
	var obj:=_free_rounds[_round_count]
	obj.mesh=_mesh(key)
	obj.transform=pose
	obj.visible=true
	_round_count+=1

func _flight(stage,shell:Dictionary)->void:
	var rocket:bool=shell.kind=="rocket"
	var t:=clampf(1.-(shell.left-(.0 if rocket else .32))/shell.flight,.0,1.)
	var axis:=Basis(X,t*TAU*1.5)*Basis(Y,shell.uid*.145)
	if rocket:axis=Basis.looking_at(shell.dir,Z if absf(shell.dir.y)>.96 else Y)
	_round(stage,"rocket" if rocket else "bomb",Transform3D(axis,shell.pos))
	_fx.flight(shell,t)

func blast(at:Vector3,edge:Vector3,tint:Color)->void:
	if _blasts.size()>=8:_blasts.pop_front()
	_blasts.append({"at":at,"radius":at.distance_to(edge),"tint":tint,"age":.0})

func present(stage,dt:float)->void:
	if _tier!=clampi(stage.tier,0,3):_profile(stage)
	if not _fx:
		_fx=Effects.new()
		_fx.name="Ordnance"
		stage.add_child(_fx)
		_fx.setup(stage.sparks._guide.material_override)
	_fx.refresh(dt,stage.camera,{},[],{},_tier,stage.reduced)
	_round_count=0
	for f in stage.sim.foes:
		var unit:Cast=stage.actors.get(f.uid)
		if unit and unit.visible:_actor(stage,unit,f)
		# Flight persists through death, hiding a body and cancelling a tell.
		for shell in f.get("munitions",[]):_flight(stage,shell)
	for i in range(_round_count,_free_rounds.size()):_free_rounds[i].visible=false
	for i in range(_blasts.size()-1,-1,-1):
		var hit:Dictionary=_blasts[i]
		if hit.age<=.0:stage.sparks._shine(hit.at+Y*.46,hit.tint,4.84,.213,hit.radius*2.2,true)
		_fx.blast(hit.at,hit.radius,hit.tint,hit.age)
		hit.age+=dt
		if hit.age>1.05:_blasts.remove_at(i)
	_fx.finish()
