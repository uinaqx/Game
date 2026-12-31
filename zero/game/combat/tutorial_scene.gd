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
var _lamps_on:Array[MeshInstance3D]=[]
var _lean_mark:MeshInstance3D
var _swap:Node3D
var _old:Dictionary={}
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
	_swap=Supply.gun("shotgun")
	add_child(_swap)
	_swap.position=Room.MAT+Y*.024
	_swap.rotation.y=-.076
	for hand in ["rifle","smg"]:
		var returned:=Supply.gun(hand)
		add_child(returned)
		returned.position=Room.MAT+Y*.024
		returned.rotation.y=.15
		_old[hand]=returned
	_returned=Supply.gun("shotgun")
	add_child(_returned)
	_returned.rotation.x=PI*.5
	_returned.position=Vector3(.74,1.14,-39.21)
	_lamps()
	_lean_mark=part("LeanStation",lean_station())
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

# The light on the wall and the two floor brackets point to the same
# shoulder position. They turn off when the barrel clears the corner.
static func lean_station()->ArrayMesh:
	var k:=Kit.new()
	k.layer=k.background
	var pad:=Room.LEAN_MARK+Y*.019
	var pin:=Room.LEAN_MARK+Vector3(0.,1.33,-.485)
	for s:float in [-1.,1.]:
		var side:=s*X
		for end:float in [-1.,1.]:
			var corner:=side*.34+Z*.32*end
			k.face(pad+corner-side*.105,X*.255,-Z*.055,Builder.SIGNAL,F.LIT)
			k.face(pad+corner-Z*.11*end,X*.051,-Z*.27,Builder.SIGNAL,F.LIT)
			var edge:=pin+side*.25+Y*.67*end
			k.face(edge-side*.073,X*.186,Y*.042,Builder.SIGNAL,F.LIT)
			k.face(edge-Y*end*.166,X*.04,Y*.374,Builder.SIGNAL,F.LIT)
		var tip:=pin+Y*.81
		k.face(tip+Y*.062+side*.103,X*.208+Y*.116*s,Y*.054,Builder.SIGNAL,F.LIT)
	return k.layer.mesh()

func _lamps()->void:
	for j in 5:
		var k:=Kit.new()
		k.layer=k.background
		for side:float in [-1.,1.]:
			match j:
				0:k.face(Vector3(side*2.4,1.084,-9.5),X*.39,-Z*.76,Builder.SIGNAL,F.LIT)
				1,2:k.face(Vector3((j-1.5)*2.75+side*.27,.233,-9.011),X*.487,Y*.047,Builder.SIGNAL,F.LIT)
				3:k.face(Vector3(side*2.462,2.581,-25.25),X*.40,-Z*.62,Builder.SIGNAL,F.LIT)
				4:k.face(Room.MAT+X*.858*side+Y*.028,X*.044,-Z*.89,Builder.SIGNAL,F.LIT)
		_lamps_on.append(part("Cue%d"%j,k.layer.mesh()))

func present(sim)->void:
	_plates.present(sim.foes,reduced)
	_gate.position.y=2.81*smoothstep(.04,.97,sim.gate_time)
	_swap.visible=sim.lesson<8
	for hand in _old:_old[hand].visible=sim.lesson==8 and sim.returned_gun==hand
	_returned.visible=sim.exit_time>.56
	_lamps_on[0].visible=sim.lesson==2
	_lamps_on[1].visible=sim.lesson==3 and sim.left<sim.STRAFE
	_lamps_on[2].visible=sim.lesson==3 and sim.right<sim.STRAFE
	_lamps_on[3].visible=sim.lesson==6
	_lamps_on[4].visible=sim.lesson==7
	_lean_mark.visible=sim.lesson==6 and not (sim.at_box(Room.PARTITION) and sim.wall.side!=.0)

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
