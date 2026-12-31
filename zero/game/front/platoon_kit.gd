## The helmet, pack and low-poly uniform share the operator
## palette of 27 joints. Keep the original cast resources immutable.
extends RefCounted
const Fabric=preload("res://world/fabric.gd")
const Actor=preload("res://cast/operator.gd")
const STRIPE:="fff5d7"
const CLOTH:="356960"
const DARK:="183534"
const TRIM:="689288"
const IRON:="19232b"
const LENS:="426e78"
var _kit:Fabric
var _simple:=false

func _panel(joint:int,at:Vector3,size:Vector3,tint:String,finish:int=0,bevel:float=.0,roll:float=.0)->void:
	var sheet:=_kit.layer
	var first:=sheet.points.size()
	_kit.orient(at*.001,Basis(Vector3.BACK,roll))
	_kit.box(Vector3.ZERO,size*.001,tint,finish*16,.0 if _simple else bevel*.001)
	_kit.pop()
	var tag:=Vector2(joint,joint)
	for i in range(first,sheet.points.size()):sheet.uv[i]=tag

func _helmet(second:bool)->void:
	# Split ballistic goggles with anti-glare eyebrows, ear defenders
	# and a striped cloth band sitting above the headset.
	_panel(2,Vector3(0,699,-24),Vector3(322,275,287),"c88f6c",3,15.)
	_panel(2,Vector3(0,673,76),Vector3(341,206,119),"212826",8,12.)
	_panel(2,Vector3(0,622,-33),Vector3(332,117,292),DARK,8,13.)
	_panel(2,Vector3(0,620,-171),Vector3(248,107,39),"2b4c47",8,11.)
	_panel(2,Vector3(0,710,-22),Vector3(349,64,303),IRON,1,8.)
	_panel(2,Vector3(0,710,-173),Vector3(332,90,44),"101c23",1,12.)
	_panel(2,Vector3(0,806,-10),Vector3(377,110,354),DARK,11,17.)
	_panel(2,Vector3(0,846,-8),Vector3(363,111,325),CLOTH,11,25.)
	_panel(2,Vector3(0,898,-6),Vector3(297,28,266),"48796b",11,11.)
	_panel(2,Vector3(0,764,-16),Vector3(394,21,386),IRON,1,6.)
	_panel(2,Vector3(0,790,-9),Vector3(380,28,362),STRIPE,7,4.)
	_panel(2,Vector3(0,800,-196),Vector3(68,68,19),DARK,11,7.)
	_panel(2,Vector3(0,803,-207),Vector3(45,30,12),"648781",2,3.)
	for s in [-1,1]:
		_panel(2,Vector3(s*81,709,-195),Vector3(137,64,16),LENS,5,7.)
		_panel(2,Vector3(s*81,727,-204),Vector3(124,9,3),"9fc3bd",5,1.)
		_panel(2,Vector3(s*184,686,13),Vector3(45,139,107),DARK,1,9.)
		_panel(2,Vector3(s*205,687,13),Vector3(16,86,86),CLOTH,11,6.)
		_panel(2,Vector3(s*210,688,12),Vector3(10,26,59),IRON,1,3.)
		_panel(2,Vector3(s*43,795,174),Vector3(37,81,7),DARK,1,2.)
		_panel(2,Vector3(s*43,795,179),Vector3(28,68,5),STRIPE,7,1.,.21)
		if not _simple:
			for j in 3:
				_panel(2,Vector3(s*81,596+j*15,-193),Vector3(46,6,4),DARK)
				_panel(2,Vector3(s*182,859,-51+j*47),Vector3(5,18,26),DARK,1,1.)
	if second:
		_panel(2,Vector3(0,883,157),Vector3(103,26,6),TRIM,7,1.)

func _insignia(second:bool)->void:
	for s in [-1,1]:
		var j:=3 if s<0 else 9
		# Arm rings are attached to the upper arm, never the chest.
		_panel(j,Vector3(225*s,321,0),Vector3(175,95,191),STRIPE,7,7.)
		_panel(j,Vector3(225*s,289,0),Vector3(179,8,195),TRIM,0,2.)
		_panel(j,Vector3(225*s,440,96),Vector3(130,78,15),DARK,0,3.)
		for sign_x in [-1,1]:
			_panel(j,Vector3(225*s+23*sign_x,440,107),Vector3(22,60,8),STRIPE,7,2.,.28)
		_panel(1,Vector3(96*s,433,223),Vector3(30,111,23),CLOTH,10,4.)
	_panel(1,Vector3(0,315,234),Vector3(264,258,82),DARK,10,12.)
	_panel(1,Vector3(0,293,270),Vector3(244,191,37),CLOTH,10,7.)
	_panel(1,Vector3(0,369,287),Vector3(262,96,26),IRON,10,4.)
	for s in [-1,1]:
		_panel(1,Vector3(s*29,370,304),Vector3(34,76,9),STRIPE,7,2.,.3)
		_panel(1,Vector3(s*82,246,294),Vector3(29,103,16),DARK,10,2.)
		_panel(1,Vector3(s*83,245,304),Vector3(37,29,9),IRON,11,3.)
	_panel(1,Vector3(0,264,294),Vector3(76,55,10),DARK,1,3.)
	for n in (2 if second else 1):
		_panel(1,Vector3(0,255+19*n,301),Vector3(52,10,5),TRIM,7)
	_panel(1,Vector3(-143,363,235),Vector3(48,153,66),IRON,11,6.)
	_panel(1,Vector3(-149,513,254),Vector3(11,194,14),IRON,1,2.,.095)

func _append(mesh:Mesh,cloth:bool)->void:
	var sheet:=_kit.layer
	var data:=mesh.surface_get_arrays(0)
	var groups:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var count:=sheet.points.size()
	for i in groups.size():groups[i]+=count
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	if cloth:
		for i in colors.size():
			var c:=colors[i]
			if c.r>c.g*1.42 and roundi(c.a*16.)!=3:c=Color(Color(STRIPE),c.a)
			elif c.g>c.b*1.015 and c.r>c.b*.83:c*=Color(.49,.93,1.02)
			colors[i]=c
	sheet.points.append_array(data[Mesh.ARRAY_VERTEX])
	sheet.normals.append_array(data[Mesh.ARRAY_NORMAL])
	sheet.uv.append_array(data[Mesh.ARRAY_TEX_UV])
	sheet.colors.append_array(colors)
	sheet.idx.append_array(groups)

# Keep the original medic's face. Shoulder bands and the instrument pouch
# must follow the arm and torso as the dressing animation reaches forward.
func corpsman(mesh:Mesh,simple:bool)->ArrayMesh:
	_kit=Fabric.new()
	_kit.layer=_kit.fine
	_simple=simple
	_append(mesh,false)
	for s in [-1,1]:
		var arm:=3 if s<0 else 9
		_panel(arm,Vector3(228*s,319,0),Vector3(184,121,201),"167968",11,5.)
		_panel(arm,Vector3(228*s,367,0),Vector3(187,12,204),STRIPE,7)
		_panel(arm,Vector3(322*s,310,0),Vector3(8,18,74),STRIPE,7)
		_panel(arm,Vector3(322*s,310,0),Vector3(9,74,18),STRIPE,7)
	_panel(1,Vector3(0,267,159),Vector3(269,312,114),DARK,11,7.)
	_panel(1,Vector3(0,263,218),Vector3(226,252,22),"167968",11,5.)
	_panel(1,Vector3(0,287,232),Vector3(116,31,11),STRIPE,7)
	_panel(1,Vector3(0,287,232),Vector3(31,116,12),STRIPE,7)
	_panel(1,Vector3(0,179,233),Vector3(213,17,15),STRIPE,7)
	return _kit.layer.mesh()

func observer(simple:bool)->ArrayMesh:
	_kit=Fabric.new()
	_kit.layer=_kit.fine
	_simple=simple
	_append(load(Actor.LOW_BODIES.guard),true)
	_helmet(true)
	# The signalman's lower back has to lie flat against the pavement.
	# Use a small handset on the chest in place of the rifle and backpack.
	for s in [-1,1]:
		var arm:=3 if s<0 else 9
		_panel(arm,Vector3(227*s,332,0),Vector3(173,104,190),STRIPE,7,5.)
		_panel(arm,Vector3(229*s,308,0),Vector3(176,15,195),"d88548",7,2.)
	_panel(1,Vector3(83,344,-197),Vector3(105,147,38),DARK,11,6.)
	_panel(1,Vector3(81,373,-218),Vector3(79,50,13),LENS,2,2.)
	_panel(1,Vector3(123,463,-183),Vector3(8,121,8),IRON,11,2.)
	for i in 3:_panel(1,Vector3(81,297+13*i,-218),Vector3(68,4,9),TRIM,7)
	return _kit.layer.mesh()

func uniform(second:bool,simple:bool)->ArrayMesh:
	_kit=Fabric.new()
	_kit.layer=_kit.fine
	_simple=simple
	_append(load(Actor.LOW_BODIES.guard),true)
	_helmet(second)
	_insignia(second)
	return _kit.layer.mesh()

# A single instanced draw for the middle and long distance. UVs separate
# head, torso, weapon, thighs, shins and boots for the march shader.
func distant()->ArrayMesh:
	_kit=Fabric.new()
	_kit.layer=_kit.fine
	_simple=true
	_panel(0,Vector3(0,1163,0),Vector3(394,581,297),DARK)
	_panel(0,Vector3(0,1253,-128),Vector3(341,337,99),CLOTH)
	_panel(0,Vector3(0,1245,180),Vector3(312,348,158),CLOTH)
	_panel(0,Vector3(0,1300,259),Vector3(299,132,34),IRON)
	_panel(0,Vector3(0,937,0),Vector3(402,85,322),IRON)
	_panel(8,Vector3(0,1608,-35),Vector3(344,284,315),DARK)
	_panel(8,Vector3(0,1641,-193),Vector3(356,87,37),IRON)
	_panel(8,Vector3(0,1756,-19),Vector3(392,132,366),CLOTH)
	_panel(8,Vector3(0,1717,-19),Vector3(397,38,371),STRIPE)
	# Helmet rim, comms, lenses and plate carrier match the close rig.
	_panel(8,Vector3(0,1751,-26),Vector3(413,36,389),DARK)
	_panel(8,Vector3(0,1663,-213),Vector3(312,37,25),LENS)
	_panel(8,Vector3(0,1578,-184),Vector3(258,95,51),"2b4c47")
	_panel(0,Vector3(0,1209,-185),Vector3(259,170,67),DARK)
	_panel(0,Vector3(0,1187,258),Vector3(231,103,39),DARK)
	_panel(0,Vector3(0,1153,282),Vector3(75,24,12),TRIM)
	_panel(0,Vector3(-135,1337,232),Vector3(48,117,48),IRON)
	_panel(0,Vector3(-145,1469,238),Vector3(15,185,17),IRON)
	# Group nine is the receiver. Only the handguard, magazine and
	# barrel change scale. The stock remains against the shoulder.
	_panel(9,Vector3(145,1438,-300),Vector3(92,94,352),IRON)
	_panel(9,Vector3(145,1454,-556),Vector3(81,102,256),"263038")
	_panel(9,Vector3(145,1454,-826),Vector3(36,36,304),IRON)
	_panel(9,Vector3(145,1454,-979),Vector3(63,61,74),"29363c")
	_panel(9,Vector3(145,1525,-422),Vector3(64,71,132),IRON)
	_panel(9,Vector3(145,1525,-486),Vector3(48,45,8),LENS)
	_panel(10,Vector3(145,1332,-502),Vector3(76,172,104),IRON)
	_panel(10,Vector3(145,1266,-502),Vector3(82,26,108),"40534e")
	for side in 2:
		var s:=float(2*side-1)
		_panel(8,Vector3(s*194,1633,-27),Vector3(53,131,97),DARK)
		_panel(0,Vector3(s*39,1300,277),Vector3(43,104,8),STRIPE,0,.0,.31)
		_panel(0,Vector3(s*103,1073,-182),Vector3(117,125,67),CLOTH)
		_panel(0,Vector3(s*107,1089,-221),Vector3(87,21,14),DARK)
		_panel(0,Vector3(s*98,1189,273),Vector3(38,46,17),TRIM)
		_panel(0,Vector3(s*230,1298,-82),Vector3(161,286,173),CLOTH)
		_panel(0,Vector3(s*230,1284,-82),Vector3(167,86,179),STRIPE)
		_panel(0,Vector3(s*230,1243,-82),Vector3(169,19,182),TRIM)
		_kit.orient(Vector3(s*.185,1.252,-.319),Basis(Vector3.RIGHT,.49)*Basis(Vector3.UP,.74 if side==0 else .14))
		_panel(1,Vector3.ZERO,Vector3(124,127,461),DARK)
		_kit.pop()
		_panel(2+side,Vector3(s*110,696,0),Vector3(201,470,217),CLOTH)
		_panel(2+side,Vector3(s*202,712,0),Vector3(56,166,189),DARK)
		_panel(2+side,Vector3(s*216,754,0),Vector3(44,58,159),CLOTH)
		_panel(4+side,Vector3(s*110,294,0),Vector3(171,451,175),DARK)
		_panel(4+side,Vector3(s*110,451,-79),Vector3(176,162,99),IRON)
		_panel(6+side,Vector3(s*110,82,-46),Vector3(166,163,286),IRON)
	return _kit.layer.mesh()
