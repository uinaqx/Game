## Moving vehicles share the simulation's distance and gun clock.
extends Node3D

# Track centres are on the road. The turret is 2.1 m above this point.
const NET_STOP:=11.0
static func tank_at(site:int,slot:int,clock:float)->Vector3:
	var leg:=10. if site==21 else NET_STOP if slot==0 else 14.
	var target:=-55. if site==21 else -43. if slot==0 else -101.
	# Slot one must be able to reach its post even if the first gun is
	# stopped at its entry point before the convoy starts moving.
	var distance:=48. if site==21 else 44. if slot==0 else 65.
	var t:=clampf(clock/leg,0.,1.)
	# Ease the lead engine into position and alternate short forward and
	# reverse manoeuvres. The motion and its first derivative meet at rest.
	var shift:=-distance*(1.-t)*(1.-t)*(1.+2.*t)
	var u:=maxf(0.,clock-leg)
	shift+=sin(u*.41)*smoothstep(0.,3.,u)*3.75
	return Vector3(35. if site==21 else 36.,0.,target+shift)

const Armor=preload("res://front/motor_armor.gd")
const Fabric=preload("res://front/motor_fabric.gd")
const Coach=preload("res://front/motor_coach.gd")
const Optics=preload("res://front/motor_optics.gdshader")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

class Rig:
	var node:Node3D
	var body:MeshInstance3D
	var wheels:MultiMesh
	var belt:MultiMesh
	var cabin:MeshInstance3D
	var head:MeshInstance3D
	var gun:MeshInstance3D
	var flash:MeshInstance3D
	var hit:MeshInstance3D
	var optics:ShaderMaterial
	var speed:=.0
	var pitch:=.0
	var previous:=INF

var _paint:ShaderMaterial
var _site:int
var _wet:bool
var _detail:bool
var _rescue:Array[Rig]=[]
var _tracks:Array[Rig]=[]
var _armed:int
var _paints:Dictionary[Mesh,Mesh]={}

var _piece:=-1
var _tire:Mesh
var _glass:Mesh
var _contact:Mesh

func setup(stage)->void:
	_piece=-1
	while not prepare(stage):pass

func _clear_pool(stage)->void:
	for child in get_children():child.free()
	_rescue.clear()
	_tracks.clear()
	_paints.clear()
	_site=stage.sim.index
	_paint=stage.scene._paint
	_wet=stage.scene.plan.wet
	_detail=stage.tier>0
	_armed=2 if _site==22 else 1 if _site==21 else 0
	if _site in [20,21]:
		_tire=Coach.new().wheel(_detail)
		_glass=Coach.new().glazing()
		_contact=Fabric.new().road_contact(false,_wet)

func prepare(stage)->bool:
	if _piece==-1:
		_clear_pool(stage)
		_piece=0
		return false
	if _piece<(1 if _site==20 else 2 if _site==21 else 0):
		var unit:=7 if _piece==0 else 12
		var rig:=_new_rig("Evac%02d"%unit,_contact)
		rig.body=_part(rig.node,"Coach",Coach.new().coach(unit,_detail),_paint)
		_part(rig.body,"Glass",_glass,rig.optics).extra_cull_margin=1.2
		rig.cabin=_part(rig.body,"Driver",Coach.new().operator(unit,_detail),_paint)
		rig.cabin.position=Coach.DRIVER
		rig.wheels=_array(rig.node,"Tyres",_tire,4)
		_rescue.append(rig)
		_piece+=1
		return false
	if _armed>0 and _tracks.is_empty():_column()
	sync(stage,.0)
	return true

func _new_rig(label:String,contact:Mesh)->Rig:
	var rig:=Rig.new()
	rig.node=Node3D.new()
	rig.node.name=label
	add_child(rig.node)
	rig.optics=ShaderMaterial.new()
	rig.optics.shader=Optics
	for field in ["mist","sky","fog"]:
		rig.optics.set_shader_parameter(field,_paint.get_shader_parameter(field))
	rig.optics.set_shader_parameter("wet",_wet)
	_part(rig.node,"Road",contact,rig.optics).extra_cull_margin=7.
	return rig

func _part(parent:Node3D,label:String,mesh:Mesh,material:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=material
	node.layers=2|16 if material==_paint else 2
	if material!=_paint:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _array(parent:Node3D,label:String,mesh:Mesh,count:int)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=count
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=mm
	node.material_override=_paint
	node.layers=2|16
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return mm

func sync(stage,dt:float)->void:
	if _detail!=(stage.tier>0):
		setup(stage)
		return
	var sim=stage.sim
	var battle=sim.get("battle")
	var t:float=sim._stage_time
	if _armed>0:_manoeuvre(battle,t,stage.reduced)
	if not _rescue.is_empty():
		var z:float=battle.ambulance_z if battle else (-91.5 if _site==20 else -38.)
		for i in _rescue.size():
			_drive(_rescue[i],z+11.*i,t+.328*i,dt,stage.reduced)

func _drive(rig:Rig,z:float,t:float,dt:float,steady:bool)->void:
	rig.node.position=Vector3(18.5,-3.25,z) if _site==20 else Vector3(-25.,0.,z)
	var delta:=z-rig.previous
	var brake:=.0
	# Restore directly at the checkpoint. Only suspension and brake
	# pressure are filtered, never the distance used by the escort.
	if not is_finite(delta) or absf(delta)>1. or dt<=.0:
		rig.pitch=.0
		rig.speed=.0
	else:
		var velocity:=clampf(delta/dt,-18.,18.)
		var step:=(velocity-rig.speed)*(1.-exp(-dt*11.))
		rig.speed+=step
		rig.pitch=rig.pitch*exp(-dt*6.)-step*.007
		brake=smoothstep(.002,.012,-rig.pitch)
	rig.previous=z
	var load:=smoothstep(.1,2.6,absf(rig.speed))
	var bounce:=.013*sin(3.4*z)+.007*sin(7.91*z)
	rig.body.position.y=.0 if steady else bounce*load
	rig.body.rotation=Vector3.ZERO if steady else Vector3(rig.pitch+.36*bounce*load,.0,.006*load*sin(2.7*z))
	var check:=smoothstep(.51,.97,sin(1.23*t))*(1.-load)
	rig.cabin.rotation=Vector3.ZERO if steady else Vector3(.014*sin(t*2.06),check*(.367 if _site==20 else -.342),-.052*check)
	var spin:=Basis(X,z/Coach.R)
	for j in 4:
		var s:=1. if j%2==0 else -1.
		var axle:=Vector3(Coach.TRACK*s,Coach.R,Coach.FRONT if j<2 else Coach.REAR)
		rig.wheels.set_instance_transform(j,Transform3D(spin if s>0. else spin*Basis(Y,PI),axle))
	rig.optics.set_shader_parameter("state",Vector4(t,rig.speed,maxf(brake,1.-load),.0 if steady else 1.))

func _burn(intact:Mesh,damaged:Mesh)->void:
	_paints[intact]=damaged
	_paints[damaged]=intact

func _column()->void:
	var lower:=Armor.new()
	var hull:=lower.chassis(_detail)
	var wheel:=Armor.new().wheel(_detail)
	var shoe:=Armor.new().shoe(_detail)
	var support_wheel:=Armor.new().wheel(false) if _detail else wheel
	var support_shoe:=Armor.new().shoe(false) if _detail else shoe
	var upper:=Armor.new()
	var turret:=upper.turret(_detail)
	var mount:=Armor.new()
	var barrel:=mount.barrel(_detail)
	_burn(hull,lower.scorched())
	_burn(turret,upper.scorched())
	_burn(barrel,mount.scorched())
	var flash:=Armor.new().flash()
	var damage:=Armor.new().damage()
	var contact:=Fabric.new().road_contact(true,_wet)
	for i in 4:
		var rig:=_new_rig("Tracks%d"%i,contact)
		rig.body=_part(rig.node,"Chassis",hull,_paint)
		var fine:=i<_armed and _detail
		rig.wheels=_array(rig.node,"Bogie",wheel if fine else support_wheel,14)
		rig.belt=_array(rig.node,"Chain",shoe if fine else support_shoe,Armor.LINKS if fine else Armor.SIMPLE_LINKS)
		if i<_armed:
			rig.head=_part(rig.body,"Turret",turret,_paint)
			rig.head.position=Y*Armor.HEIGHT
			rig.gun=_part(rig.head,"Mantlet",barrel,_paint)
			rig.flash=_part(rig.gun,"Flash",flash,rig.optics)
			rig.flash.position=Z*Armor.LENGTH
			rig.flash.extra_cull_margin=2.4
			rig.hit=_part(rig.body,"Engine",damage,_paint)
			rig.hit.visible=false
		else:
			_part(rig.body,"Carrier",Armor.new().recovery(i-_armed),_paint)
		_tracks.append(rig)

func _manoeuvre(battle,t:float,steady:bool)->void:
	var leader:=.0
	var halted:=false
	for i in _tracks.size():
		var rig:=_tracks[i]
		var a:Dictionary=battle.tanks[i] if battle and i<_armed and i<battle.tanks.size() else {}
		var age:float=a.get("age",t)
		var down:bool=a.get("down",false)
		var gear:Vector3
		if i<_armed:
			gear=tank_at(_site,i,age)
			leader=age
			halted=down or a.get("braked",false)
			_aim(rig,gear,a,down,steady)
		else:
			# The column brakes in sequence. Even if the last gun is
			# disabled on entry, the following carriers never pass through it.
			var j:=i-_armed+1
			age=maxf(.0,leader-1.17*j)
			gear=tank_at(_site,_armed-1,age)
			gear.z-=j*(16. if _site==21 else 14.)
		var speed:=(tank_at(_site,mini(i,_armed-1),age+.02).z-tank_at(_site,mini(i,_armed-1),age-.02).z)*25.
		if halted:speed=.0
		rig.node.position=gear
		var motion:=.0 if steady else smoothstep(.1,3.,absf(speed))
		rig.body.position.y=-.061 if down else .012*motion*sin(4.9*gear.z)
		rig.body.rotation.x=.039 if down else .005*motion*sin(3.2*gear.z)
		rig.body.rotation.z=-.063 if down else .006*motion*sin(2.8*gear.z)
		rig.optics.set_shader_parameter("state",Vector4(t,speed,.0,.0 if steady else 1.))
		_roll(rig,gear.z)

func _roll(rig:Rig,travel:float)->void:
	if absf(rig.previous-travel)<.0001:return
	rig.previous=travel
	var spin:=Basis(X,travel/Armor.ROLL)
	var back:=spin*Basis(Y,PI)
	for j in 7:
		var axle:=Vector3(Armor.AXLE,Armor.ROAD,-Armor.END+Armor.RUN*j/6.)
		rig.wheels.set_instance_transform(2*j,Transform3D(spin,axle))
		axle.x=-axle.x
		rig.wheels.set_instance_transform(2*j+1,Transform3D(back,axle))
	var count:=rig.belt.instance_count
	for j in count:
		rig.belt.set_instance_transform(j,Armor.link(travel+j*Armor.LOOP/count))

func _aim(rig:Rig,at:Vector3,actor:Dictionary,down:bool,steady:bool)->void:
	var target:Vector3=actor.get("aim",Vector3.ZERO)
	var line:=target-(at+Y*Armor.HEIGHT)
	if not line.is_finite() or line.length_squared()<.01:line=-X
	var yaw:=atan2(line.x,line.z)
	var raise_gun:=clampf(atan2(-line.y,Vector2(line.x,line.z).length()),-.397,.169)
	var flash:float=.0 if down or steady else actor.get("flash",.0)
	rig.head.rotation=Vector3(.073 if down else .0,yaw,.083 if down else .0)
	rig.gun.rotation.x=.269 if down else raise_gun
	rig.gun.position=-rig.gun.basis.z*(.181*flash)
	if rig.hit.visible!=down:
		rig.hit.visible=down
		for node:MeshInstance3D in [rig.body,rig.head,rig.gun]:node.mesh=_paints[node.mesh]
	rig.flash.visible=flash>.02
	if rig.flash.visible:
		rig.flash.rotation.z=flash*4.38
		rig.flash.scale=Vector3.ONE*(.257+.867*sqrt(flash))
