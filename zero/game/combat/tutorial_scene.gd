## A separate induction hall, built on the cold storage location's weather,
## actor fill, material and shadow tiers. All signals are in the room and
## follow the fixed-step exercise state. No navigation or floating hit UI.
extends "res://world/location.gd"
const Room=preload("res://combat/tutorial_plan.gd")
const Builder=preload("res://combat/tutorial_build.gd")
const Carriers=preload("res://combat/range_carriers.gd")
const Supply=preload("res://combat/supply_props.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const F=Kit.Finish
var _plates:Carriers
var _gate:MeshInstance3D
var _runway:MeshInstance3D
var _sweep:MeshInstance3D
var _strip:MeshInstance3D
var _lamps_on:Array[MeshInstance3D]=[]
var _swap:Node3D
var _old:Node3D
var _returned:Node3D

func setup(_index:int,tier:int=1)->void:
	_id=7
	plan=Room.map()
	quality=clampi(tier,0,3)
	_inside=true
	_wet=.138
	_light()
	var bake:Texture2D=load("res://combat/tutorial_light.res")
	for mat in [_paint,_print]:mat.set_shader_parameter("bounce_map",bake)
	_ground.set_shader_parameter("lightmap",bake)
	_ground.set_shader_parameter("bed_color",Color("88877a"))
	var k:=Kit.new()
	k.configure(_id,2)
	fixture_indices=Builder.new().build(k)
	k.flush(self,_paint,_print,true)
	_wet_highlights(k.lamps)
	for node in get_children():
		if node is MeshInstance3D:node.layers=2|(node.layers&16)
	_weather=Air.new()
	add_child(_weather)
	_weather.setup(_id,k.lamps,quality)
	_detail=get_node_or_null("Detail") as Node3D
	_plates=Carriers.new()
	add_child(_plates)
	_plates.setup(2,true)
	_gate=part("Roller",door())
	_gate.position=Vector3(0.,0.,-37.33)
	_gate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_strip=part("Footprint",projection(false))
	_strip.position=Vector3(0.,.016,-6.28)
	_sweep=part("DodgeProjection",projection(true))
	_sweep.position=Vector3(0.,.023,-6.28)
	_swap=Supply.gun("shotgun")
	add_child(_swap)
	_swap.position=Room.MAT+Y*.024
	_swap.rotation.y=-.076
	_old=Supply.gun("rifle")
	add_child(_old)
	_old.position=Room.MAT+Y*.024
	_old.rotation.y=.15
	_returned=Supply.gun("shotgun")
	add_child(_returned)
	_returned.rotation.x=PI*.5
	_returned.position=Vector3(.74,1.14,-39.21)
	_lamps()
	var stripe:=Kit.new()
	stripe.layer=stripe.background
	stripe.face(Vector3(.0,.013,.5),X*.065,-Z,Builder.LAMP,F.LIT)
	_runway=part("WhiteLine",stripe.layer.mesh())
	_runway.position=Vector3(.0,.0,-4.)
	set_quality(quality)
	seek(0.)

func part(title:String,mesh:ArrayMesh)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=title
	node.mesh=mesh
	node.material_override=_paint
	node.layers=2
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

static func door()->ArrayMesh:
	var k:=Kit.new()
	k.layer=k.background
	k.box(Y*1.32,Vector3(2.92,2.64,.155),"52635d",F.ROLLER,.024)
	k.box(Y*.095,Vector3(2.92,.18,.219),Builder.DARK,F.RUBBER)
	k.face(Vector3(0.,.27,.08),X*2.87,Y*.151,Builder.PEARL,F.CAUTION)
	for s in [-1.,1.]:
		k.face(Vector3(s*1.16,1.34,.084),X*.064,Y*2.11,Builder.PEARL,F.PAINT)
		k.box(Vector3(s*.83,1.36,.147),Vector3(.12,.57,.13),Builder.DARK,F.ENAMEL,.019)
	return k.layer.mesh()

static func projection(mover:bool)->ArrayMesh:
	var k:=Kit.new()
	k.layer=k.background
	var red:="e58576"
	if mover:
		k.face(Vector3.ZERO,X*.093,-Z*4.41,red,F.LIT)
		for i in 14:
			var z:=i*.31-2.02
			k.face(Vector3(.0,.19,z),Z*.039,Y*.37,red,F.LIT)
			k.face(Vector3(.0,.19,z),-Z*.039,Y*.37,red,F.LIT)
	else:
		for s in [-1.,1.]:
			k.face(X*(s*1.55),X*.042,-Z*4.4,red,F.LIT)
			for i in 8:
				k.face(Vector3(s*1.42,.002,1.95-i*.54),X*.24,-Z*.063,red,F.LIT)
		for i in 17:k.face(Z*(2.11-i*.26),X*.031,-Z*.17,Builder.LAMP,F.LIT)
	return k.layer.mesh()

func _lamps()->void:
	for j in 7:
		var k:=Kit.new()
		k.layer=k.background
		for side in [-1.,1.]:
			if j<2:
				k.face(Vector3(side*1.29,.024,Room.LAMPS[j]),X*.436,-Z*.106,Builder.SIGNAL,F.LIT)
			elif j==2:
				k.face(Vector3(side*2.4,1.084,-9.5),X*.39,-Z*.76,Builder.SIGNAL,F.LIT)
			elif j in [3,4]:
				k.face(Vector3((j-3.5)*2.75+side*.27,.233,-9.011),X*.487,Y*.047,Builder.SIGNAL,F.LIT)
			elif j==5:
				k.face(Vector3(side*2.462,2.581,-25.25),X*.40,-Z*.62,Builder.SIGNAL,F.LIT)
			else:k.face(Room.MAT+X*.858*side+Y*.028,X*.044,-Z*.89,Builder.SIGNAL,F.LIT)
		_lamps_on.append(part("Cue%d"%j,k.layer.mesh()))

func present(sim)->void:
	_plates.present(sim.foes,reduced)
	_runway.visible=sim.lesson==0
	_runway.scale.z=8.*smoothstep(-.02,.62,sim.elapsed) if not reduced else 8.
	_gate.position.y=2.81*smoothstep(.04,.97,sim.gate_time)
	_strip.visible=sim.lesson==1
	_sweep.visible=_strip.visible
	if _sweep.visible:
		_sweep.position.x=lerpf(1.46,-1.46,fmod(sim.local_time,1.86)/1.86)
	_swap.visible=sim.lesson<8
	_old.visible=sim.lesson==8
	_returned.visible=sim.exit_time>.56
	_lamps_on[0].visible=sim.distance>=4.
	_lamps_on[1].visible=sim.lesson>=1
	_lamps_on[2].visible=sim.lesson==2
	_lamps_on[3].visible=sim.lesson==3 and sim.left<sim.STRAFE
	_lamps_on[4].visible=sim.lesson==3 and sim.right<sim.STRAFE
	_lamps_on[5].visible=sim.lesson==6
	_lamps_on[6].visible=sim.lesson==7

# The last hand movement is matched to the radio at the start of the
# campaign. Only override the off-hand after the trigger is relinquished.
func induction_pose(unit,sim)->void:
	var t:float=sim.exit_time
	if t<=.0:
		unit.release_grip(true)
		unit.release_grip(false)
		unit.head_turn=Vector3.ZERO
		return
	var world:Transform3D=unit.global_transform
	var w:=smoothstep(.04,.38,t)*(1.-smoothstep(.53,.83,t))
	var hook:=Transform3D(Basis.from_euler(Vector3(-.16,.07,.67)),Vector3(.216,1.24,-.467))
	var grip:Transform3D=unit._frame*unit._hip*unit._m.hands[1]
	unit.grip(false,world*grip.interpolate_with(hook,w),1.-.73*smoothstep(.42,.52,t)*w)
	var radio:=Transform3D(Basis.from_euler(Vector3(.78,-.53,-.88)),Vector3(-.177,1.592,-.049))
	var left:Transform3D=unit._frame*unit._hip*unit._m.hands[0]
	var listen:=smoothstep(.53,1.13,t)
	unit.grip(true,world*left.interpolate_with(radio,listen),.86-.42*listen,world.basis*Vector3(-.69,-.67,-.36))
	unit.head_turn=Vector3(-.072,.12,-.043)*listen
