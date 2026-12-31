## Optional suppressor, using the original pistol's joint palette and
## shader. The muzzle does not travel with the slide or the magazine.
extends Node3D

const Sight=preload("res://cast/op_sight.gd")
const Operator=preload("res://cast/operator.gd")
const Fabric=preload("res://world/fabric.gd")
const EXTENSION:=Sight.PISTOL_CAN
const TIP:=Sight.PISTOL_TIP+Vector3.FORWARD*EXTENSION
const PISTOLS:=[Operator.WEAPONS.pistol,Operator.LOW_WEAPONS.pistol]
const RUBBER:=1
const METAL:=2
const PAINT:=12
const VOID:=Color("0b1015")
const INK:=Color("182127")
const DARK:=Color("263138")
const BODY:=Color("39464c")
const STEEL:=Color("536166")
const RIM:=Color("859094")
const BRASS:=Color("b88351")
const MARK:=Color("c1c5b8")
var _jacket:MeshInstance3D
# Only the mesh is immutable. Each attachment retains its own operator's
# joints, visibility and material, including across split-screen views.
static var _variants:Array[ArrayMesh]=[null,null,null,null]

func present(operator:Operator,enabled:bool,tier:int)->void:
	# During a draw the holstered weapon remains on screen for the first
	# part of the blend. Follow the displayed prop, including interrupted swaps.
	var gun:=operator._gun
	visible=enabled and gun.visible and gun.mesh!=null and gun.mesh.resource_path in PISTOLS
	if not visible:return
	if not _jacket:
		_jacket=MeshInstance3D.new()
		_jacket.name="MuzzleJacket"
		_jacket.cast_shadow=gun.cast_shadow
		_jacket.custom_aabb=gun.custom_aabb.grow(EXTENSION)
		add_child(_jacket)
	if _variants[tier]==null:_variants[tier]=_build(tier)
	if _jacket.material_override!=gun.material_override:_jacket.material_override=gun.material_override
	if _jacket.mesh!=_variants[tier]:_jacket.mesh=_variants[tier]

# Profile distances follow the cast props' millimetre drawing convention.
# A shared pair of vertices per station keeps the curved surfaces smooth.
func _band(sheet:Fabric.Sheet,a:Vector2,b:Vector2,tint:Color,finish:int,n:int,phase:=.0,arc:=TAU)->void:
	var start:=sheet.points.size()
	var slope:=(b-a).normalized()
	var pigment:=Color(tint,finish/16.)
	for j in n+1:
		var angle:=phase+arc*j/n
		var ray:=Vector3(cos(angle),sin(angle),0.)
		var normal:=ray*slope.x+Vector3.BACK*slope.y
		sheet.points.append(Sight.PISTOL_TIP+(ray*a.y+Vector3.FORWARD*a.x)*.001)
		sheet.points.append(Sight.PISTOL_TIP+(ray*b.y+Vector3.FORWARD*b.x)*.001)
		sheet.normals.append(normal)
		sheet.normals.append(normal)
		sheet.colors.append(pigment)
		sheet.colors.append(pigment)
		if j==0:continue
		var i:=start+(j-1)*2
		sheet.idx.append_array(PackedInt32Array([i,i+3,i+1,i,i+2,i+3]))

func _joints(sheet:Fabric.Sheet)->void:
	# Both the pistol and this attachment use the same GPU joint, which
	# includes the blended wrist IK, recoil and root transform for this pose.
	var joint:=Operator.INDEX.find("weapon")
	sheet.uv.resize(sheet.points.size())
	sheet.uv.fill(Vector2(joint,joint))

func _build(tier:int)->ArrayMesh:
	var sheet:=Fabric.Sheet.new()
	var sides:int=[10,16,24,32][tier]
	# Stepped collar, phosphate jacket, bright turned chamfers and a deeply
	# shaded front recess. Each row carries its own surface finish.
	var profile:Array=[
		[-7.,10.45],[-7.,12.5,DARK],[-5.,14.,STEEL,METAL],
		[5.,14.,INK],[6.,16.5,RIM,METAL],[8.,17.5,STEEL],
		[19.,17.5,DARK],[19.,16.,VOID],[21.,16.,INK],
		[21.,19.,DARK],[24.,21.,STEEL],[33.,21.,DARK],
		[34.,20.,INK],[36.,20.,BRASS,METAL],[37.,21.,BODY],
		[147.,21.,BODY],[149.,20.,INK],[151.,20.,VOID],
		[152.,21.,STEEL,METAL],[166.,21.,DARK],[168.,20.,INK],
		[169.,20.,VOID],[170.,20.6,STEEL],[178.,20.6,DARK],
		[181.,18.,STEEL,METAL],[181.,12.,DARK],[182.,11.,RIM,METAL],
		[182.,7.,INK],[180.,5.9,STEEL],[169.,5.9,VOID,RUBBER],
		[169.,.05,VOID,RUBBER]]
	if tier==0:
		profile=[
			[-7.,10.45],[-7.,14.,STEEL],[6.,14.,INK],[8.,17.5,STEEL],
			[19.,17.5,DARK],[24.,21.,STEEL],[34.,21.,DARK],
			[36.,21.,BRASS],[147.,21.,BODY],[151.,21.,INK],
			[178.,21.,DARK],[182.,17.,STEEL],[182.,6.,DARK],[181.,.05,VOID]]
	for j in range(1,profile.size()):
		var a:Array=profile[j-1]
		var b:Array=profile[j]
		_band(sheet,Vector2(a[0],a[1]),Vector2(b[0],b[1]),b[2],b[3] if b.size()>3 else PAINT,sides)
	if tier>0:_trim(sheet,sides,tier)
	_joints(sheet)
	return sheet.mesh()

func _trim(sheet:Fabric.Sheet,sides:int,tier:int)->void:
	# Split the grip and cap into flutes. Keep a clear strip on both sides
	# for the two-tone index and tiny enamel registration marks.
	for j in sides:
		var angle:=TAU*j/sides
		_band(sheet,Vector2(9.,17.78),Vector2(18.,17.78),INK,RUBBER,1,angle,.47*TAU/sides)
		if tier==2:
			_band(sheet,Vector2(154.,21.18),Vector2(164.,21.18),INK,RUBBER,1,angle,.56*TAU/sides)
	for s:float in [0.,PI]:
		var side:=1. if s==0. else -1.
		_band(sheet,Vector2(48.,21.29),Vector2(82.,21.29),DARK,PAINT,4,s-.285,.57)
		for j in 3:
			var at:=52.+j*4.25
			_band(sheet,Vector2(at,21.56),Vector2(at+1.95,21.56),MARK,PAINT,2,s-.151,.302)
		_band(sheet,Vector2(68.,21.57),Vector2(78.,21.57),BRASS,PAINT,1,s-.044,.088)
		for j in 3:
			var angle:=s+side*(.563+.211*j)
			_band(sheet,Vector2(47.,21.25),Vector2(139.,21.25),DARK,PAINT,1,angle-.066,.132)
			if tier==2:_band(sheet,Vector2(47.,21.29),Vector2(139.,21.29),STEEL,METAL,1,angle-.066,.019)
		if tier<2:continue
		for i in 3:
			var mark:=111.+i*8.2
			_band(sheet,Vector2(mark,21.25),Vector2(mark+4.4,21.25),INK,PAINT,1,s-.056,.112)
	if tier==2:
		for j in 6:
			var a:=TAU*j/6.
			_band(sheet,Vector2(181.17,16.5),Vector2(181.17,13.),VOID,RUBBER,2,a-.094,.188)
