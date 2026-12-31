## The gun and its loose magazine are one rigid prop in the world, but
## share their indexed mesh and finish with the combatant's equipment.
extends RefCounted

const Cast=preload("res://cast/operator.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const Kit=preload("res://world/fabric.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:="151e23"
const STEEL:="536368"
const RIM:="99a59f"
const RED:="a94b37"
const SAND:="e5d5ad"
const MINT:="a3eacc"
const DIGITS:=[63,6,91,79,102,109,125,7,127,111]
static var _finish:ShaderMaterial
static var _frames:Dictionary={}
static var _rifle:ArrayMesh
static var _cradle:ArrayMesh

# The actor shader uses bone indices in UVs. The props are at rest and
# the same identity skin is shared across every locker and dropped gun.
static func _material()->ShaderMaterial:
	if _finish:return _finish
	_finish=ShaderMaterial.new()
	_finish.shader=Cast.Surface
	_finish.set_shader_parameter("detail",1.)
	var joints:=PackedVector4Array()
	for i in Cast.INDEX.size():
		joints.append(Vector4(1,0,0,0))
		joints.append(Vector4(0,1,0,0))
		joints.append(Vector4(0,0,1,0))
	_finish.set_shader_parameter("joints",joints)
	return _finish

static func _mesh(hand:String)->ArrayMesh:
	if hand=="rifle":
		if not _rifle:_rifle=load(Cast.LOW_WEAPONS.rifle)
		return _rifle
	assert(hand in Arsenal.GUNS and hand!="pistol")
	var models:Dictionary=Cast._equipment[1]
	if not models.has(hand):models[hand]=Cast.Armory.new().bake_weapon(hand,true)
	return models[hand]

# Cache one mesh per assembly slice. Reuse the operator's cache when an
# enemy has already been posed with this weapon during an earlier room.
static func prime()->bool:
	if not _rifle:
		_mesh("rifle")
		_material()
		return false
	for hand in ["smg","shotgun","sniper","lmg"]:
		if not Cast._equipment[1].has(hand):
			_mesh(hand)
			return false
	return true

static func _part(mesh:ArrayMesh,label:String)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.name=label
	part.material_override=_material()
	part.visibility_range_end=33.
	part.visibility_range_end_margin=3.
	return part

static func _weapon(hand:String,axis:Basis)->MeshInstance3D:
	var model:=_part(_mesh(hand),hand.capitalize())
	model.transform=Transform3D(axis,-(axis*model.mesh.get_aabb().get_center()))
	return model

## Centred over the footpoint, on the floor. Training uses the same prop.
static func gun(hand:String)->Node3D:
	var anchor:=Node3D.new()
	anchor.name="GroundWeapon"
	var model:=_weapon(hand,Basis(Y,-PI*.5)*Basis(Z,-PI*.5))
	model.position+=Y*(model.mesh.get_aabb().size.x*.5+.018)
	anchor.add_child(model)
	return anchor

# A separate resting cradle keeps a liberated light gun distinct from
# the stationary belt feed, which is bolted to the original emplacement.
static func cradle()->Node3D:
	if not _cradle:
		var k:=Kit.new()
		k.layer=k.background
		k.box(Y*.098,Vector3(.93,.178,.38),DARK,32,.022)
		k.box(Y*.19,Vector3(.95,.039,.39),STEEL,32,.008)
		for side:float in [-1.,1.]:
			k.box(X*(.337*side)+Y*.114,Vector3(.044,.212,.406),RIM,32,.007)
			k.box(X*(.337*side)+Y*.22,Vector3(.076,.035,.339),DARK,16)
		k.box(Vector3(0,.117,.193),Vector3(.365,.051,.009),SAND,112)
		_cradle=k.layer.mesh()
	var body:=_part(_cradle,"SideCradle")
	var model:=gun("lmg")
	body.add_child(model)
	model.position=Y*.22
	return body

# Locker coordinates are measured from the front face of the existing
# cover. Keep the complete assembly within its .39 m body clearance.
static func _serial(k:Kit,n:int)->void:
	var at:=Vector3(.406,.918,.264)
	k.box(at,Vector3(.29,.13,.01),DARK,16)
	k.beam(at+Vector3(-.106,-.044,.01),at+Vector3(-.106,.044,.01),.011,.01,SAND,112)
	for side:float in [-1.,1.]:
		k.beam(at+Vector3(-.104,0,.01),at+Vector3(-.055,.043*side,.01),.01,.01,SAND,112)
	for i in 2:
		var mask:int=DIGITS[(n/10)%10 if i==0 else n%10]
		for bit in 7:
			if not mask&(1<<bit):continue
			var h:bool=bit in [0,3,6]
			var center:=Vector3(-.003+i*.088,.0,.011)
			center.x+=.027*([0.,1.,1.,0.,-1.,-1.,0.][bit])
			center.y=.022*([2.,1.,-1.,-2.,-1.,1.,0.][bit])
			k.box(at+center,Vector3(.05,.01,.009) if h else Vector3(.01,.039,.009),SAND,112)

static func _frame(n:int)->ArrayMesh:
	var k:=Kit.new()
	k.layer=k.background
	k.box(Vector3(0,.55,.107),Vector3(1.595,.956,.211),"38454a",32,.04)
	k.box(Vector3(0,.549,.188),Vector3(1.512,.854,.112),"76827b",16,.018)
	for j in 15:
		k.box(Vector3((j-7.)*.092,.55,.245),Vector3(.006,.64,.004),"526259",16)
	k.box(Vector3(.0,.946,.25),Vector3(1.397,.132,.016),DARK,16)
	# Lower cassette rack, pressure catches and side rails.
	k.box(Vector3(0,.099,.156),Vector3(1.593,.198,.308),STEEL,32,.022)
	k.box(Vector3(0,.117,.307),Vector3(1.314,.122,.024),DARK,16,.012)
	for i in 4:
		k.box(Vector3(-.51+i*.157,.108,.331),Vector3(.13,.08,.04),"747755",192,.007)
		k.box(Vector3(-.51+i*.157,.122,.354),Vector3(.065,.009,.006),SAND,16)
	for side:float in [-1.,1.]:
		k.box(Vector3(side*.749,.55,.198),Vector3(.092,.976,.214),STEEL,32,.014)
		k.box(Vector3(side*.756,.54,.306),Vector3(.052,.7,.012),RIM,32,.005)
		for y:float in [.112,.972]:
			k.box(Vector3(side*.714,y,.267),Vector3(.113,.109,.108),DARK,16,.015)
			k.tube(Vector3(side*.714,y,.322),Vector3(side*.714,y,.337),.026,RIM,6,32)
		for y:float in [.213,.577]:
			k.box(Vector3(side*.239,y+.085,.253),Vector3(.062,.184,.019),"73654a",16)
			k.box(Vector3(side*.239,y,.274),Vector3(.098,.035,.144),RIM,32,.006)
			k.box(Vector3(side*.239,y+.012,.341),Vector3(.086,.056,.023),RED,192,.007)
	k.box(Vector3(.325,.107,.317),Vector3(.439,.07,.042),RIM,32,.009)
	k.box(Vector3(.325,.107,.34),Vector3(.311,.035,.009),DARK,16)
	for i in 4:
		k.box(Vector3(.207+i*.077,.11,.345),Vector3(.047,.016,.008),MINT,112)
	for x:float in [-.63,-.216]:
		k.box(Vector3(x,.938,.256),Vector3(.203,.041,.026),RED,192)
	k.box(Vector3(-.419,.938,.256),Vector3(.171,.041,.027),MINT,112)
	for side:float in [-1.,1.]:
		k.beam(Vector3(-.003,.984,.256),Vector3(side*.102,.925,.256),.022,.016,MINT,112)
		k.beam(Vector3(-.003,.929,.256),Vector3(side*.102,.87,.256),.022,.016,MINT,112)
	_serial(k,n)
	return k.layer.mesh()

static func locker(n:int,options:Array)->Node3D:
	if not _frames.has(n):_frames[n]=_frame(n)
	var frame:=_part(_frames[n],"Locker%02d"%n)
	frame.visibility_range_end=61.
	for i in 2:
		var gun0:=_weapon(options[i],Basis(Y,-PI*.5))
		gun0.name="Slot%d"%i
		gun0.position+=Vector3(.0,.39+i*.359,.294)
		frame.add_child(gun0)
	return frame

static func return_gun(rack:Node3D,slot:int,hand:String)->void:
	var weapon:=rack.get_node("Slot%d"%slot) as MeshInstance3D
	weapon.mesh=_mesh(hand)
	weapon.position=Vector3(.0,.39+slot*.359,.294)-weapon.basis*weapon.mesh.get_aabb().get_center()
