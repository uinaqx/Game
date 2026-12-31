## Monorail, restraint system, rider and final receiver.
extends Node3D
const K=preload("res://crossing/gondola_mesh.gd")
const Operator=preload("res://cast/operator.gd")
const Jacket=preload("res://cast/quiet_attachment.gd")
const Exposure=preload("res://world/exposure.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const SPAN:=33.
const SLOPE:=.078
const HEADROOM:=.285
const INK:=Color("111b20")
const SKIN:=Color("36444a")
const PALE:=Color("c2c8c1")
const WHITE:=Color("ebe8da")
const COOL:=Color("d8e3d8")
const LIME:=Color("a4e49f")
const TEAL:=Color("688468")
const AMBER:=Color("eac7a0")
const YELLOW:=Color("daa341")
const OXIDE:=Color("80462b")
const RED:=Color("b12d27")
const DARK:=Color("222e35")
const IRON:=Color("58656a")
const MID:=Color("89938b")
const COAL:=Color("101d22")
const RUBBER:=Color("161a1c")
# Positions measured from the original 06 platform. +Z is the boarding side.
const BELT:=Vector3(-.16,1.26,.236)
const ANCHOR:=Vector3(-.841,2.739,-.173)
const BOOTS:=Vector3(-.18,.335,.12)
const FULCRUM:=Vector3(.562,1.432,.47)
const GRIPS:=[Vector3(.354,1.539,-.048),Vector3(.378,1.58,.426)]

var mat:ShaderMaterial
var car:MeshInstance3D
var drum:MeshInstance3D
var cabin:MeshInstance3D
var rider:Operator
var jacket:Jacket
var into_cage:=1.
var shared_light:=false
var _doors:Array[MeshInstance3D]=[]
var _lamps:Node3D
var _strap:MeshInstance3D
var _lever:MeshInstance3D
var _car_light:OmniLight3D
var _elapsed:=.0
var _moving:=.0
var _shock:=.0
var _glance:=.0
var _quiet:=false
var _direction:=.0
var sling:MeshInstance3D
var lanyard:MeshInstance3D
var carriage:Node3D
var check_optic:MeshInstance3D
var led_a:MeshInstance3D
var led_b:MeshInstance3D
var hydr:MeshInstance3D
var floor_pad:MeshInstance3D
var locked_arc:MeshInstance3D
var mounts:MeshInstance3D
var start_pad:MeshInstance3D
var cables:Array[MeshInstance3D]=[]
var _quality:=1
var _brake_led:MeshInstance3D
var rear:MeshInstance3D
var clamps:Array[MeshInstance3D]=[]
var rollers:Array[MeshInstance3D]=[]



static func post(index:int) -> float:
	return float(index)*SPAN


static func rail(x:float) -> float:
	return 6.-x*SLOPE


var _build_piece:=0
func setup(g) -> void:
	while not build_step(g):pass

func build_step(g)->bool:
	match _build_piece:
		0:
			mat=g.room.mat
			_quality=g.quality
			_monorail()
		1:_winch()
		2:_build_cage()
		3:_passenger(g)
		4:_docks(g.window())
		5:
			if _quality>0:_glints(g.room._steam)
	_build_piece+=1
	return _build_piece>=6


func _glints(air:ShaderMaterial)->void:
	# Keep each glow on the physical lamp as it moves. The landing signals
	# inherit visibility from their original amber and locked light arrays.
	var k:=K.new()
	k.tile(Vector3(.0,2.611,1.206),X*3.169,Y*.701,Color("f0e9c7"),1)
	k.tile(Vector3(.0,1.613,.763),X*2.849,Y*2.045,Color("d9dcd3"),3)
	for s in [-1.,1.]:
		k.tile(Vector3(1.61*s,.302,1.286),X*.641,Y*.572,Color("e0b668"),0)
	k.unit(cabin,air)
	for led in [led_a,led_b]:
		k=K.new()
		var light:=Color("efb443") if led==led_a else Color("a8d596")
		for side in [-1.,1.]:
			k.tile(Vector3(2.684*side,1.484,-.936),X*.837,Y*1.136,light,0)
			k.tile(Vector3(1.297*side,-.112,1.719),X*3.953,Y*1.21,light,1)
		k.unit(led,air)

func _monorail() -> void:
	var k:=K.new(_quality==0)
	# The wheel running surfaces are parallel to the direction of travel.
	var m:=Basis(Z,-atan(SLOPE))
	var pos:=Vector3(post(3)*.5,rail(post(3)*.5),0.)
	k.origin(pos,m)
	var length:=post(3)+28.
	for z in [-.625,.625]:
		k.box(Vector3(0,.03,z),Vector3(length,.38,.145),IRON,K.STEEL)
		for j in [-.15,.22]:
			k.box(Vector3(0,j,z),Vector3(length,.08,.315),DARK,K.STEEL)
		k.box(Vector3(0,-.08,z+.084),Vector3(length,.038,.037),MID,K.STEEL)
	k.box(Vector3(.0,.039,.732),Vector3(length,.054,.037),OXIDE,K.BRASS)
	for i in range(-6,7):
		var p:=Vector3(i*10.,.35,0.)
		k.box(p,Vector3(.3,.28,2.03),DARK,K.STEEL)
		k.box(p+Y*.22,Vector3(.22,.17,1.64),MID)
		if _quality>0:
			var joint:=p+Vector3(.0,-.312,.823)
			k.box(joint,Vector3(.967,.237,.137),SKIN,K.STEEL)
			k.box(joint+Y*.109,Vector3(.939,.058,.149),OXIDE,K.BRASS)
			for j in [-1.,1.]:
				k.tile(joint+X*.332*j+Z*.078,X*.079,Y*.158,PALE,K.STEEL)
		k.box(p+Y*6.-Z*3.,Vector3(5.179,.368,1.895),DARK)
		k.box(p+Y*4.-Z*1.25,Vector3(5.179,.215,1.82),IRON)
		k.beam(p+Y*4.-Z*1.25,p+Y*6.-Z*3.,.153,.201,IRON)
		k.beam(p+Y*6.-Z*3.,p+Y*16.-Z*4.,.359,.451,DARK)
		for side in [-1.,1.]:
			var anchor:Vector3=p+Z*side*.69
			k.beam(anchor,anchor+Y*6.-Z*3.,.23,.22,IRON)
			k.rod(anchor+Y*.35,anchor+Y*4.+X*2.28-Z*1.25,.063,SKIN)
			k.box(anchor+Z*(side*.072),Vector3(.45,.37,.31),COAL)
			k.box(anchor+Z*(side*.29),Vector3(.33,.14,.152),AMBER,K.BULB)
	for i in range(-20,20):
		var p:=Vector3(i*3.,-.16,.8)
		k.box(p,Vector3(.07,.055,.09),PALE)
		k.box(p+Y*.2-Z*.107,Vector3(.1,.21,.12),COAL)
	k.unit(self,mat)


func _winch() -> void:
	var k:=K.new(_quality==0)
	k.plate(Vector3(0,-.401,0),Vector3(2.94,.48,2.19),.08,SKIN,K.STEEL)
	# The drive spans the running wheels. Each wheel sits inside a split
	# brake casting with a visible red piston and a spring-return rod.
	k.box(Vector3(.0,-.15,-.093),Vector3(2.563,.24,.76),DARK,K.STEEL)
	for side in [-1.,1.]:
		var saddle:=Vector3(.519*side,.338,.925)
		k.plate(saddle,Vector3(.462,.786,.358),.067,IRON,K.STEEL)
		k.box(saddle+Z*.19,Vector3(.288,.559,.074),DARK,K.INSET)
		k.barrel(saddle+Z*.227,Y,.079,.521,OXIDE,K.ENAMEL,8)
		k.barrel(saddle+Y*.255+Z*.227,Y,.045,.329,PALE,K.STEEL,8)
		k.box(saddle+Y*.417+Z*.047,Vector3(.341,.091,.512),YELLOW,K.ENAMEL)
		k.box(saddle+X*.662*side+Y*.491,Vector3(.613,.099,.469),YELLOW,K.ENAMEL)
		k.beam(saddle+Y*.393,saddle+Y*.488+X*.468*side,.081,.184,IRON,K.STEEL)
		k.box(saddle+Y*.219+X*.669*side-Z*.321,Vector3(.069,.564,.183),DARK,K.STEEL)
	k.box(Vector3(0,-.62,0),Vector3(2.45,.18,1.92),INK)
	k.box(Vector3(0,-.379,1.114),Vector3(2.874,.198,.055),YELLOW,K.STRIPE)
	k.box(Vector3(0,-.189,1.121),Vector3(2.92,.076,.052),OXIDE)
	k.plate(Vector3(0,-.833,0),Vector3(1.45,.413,1.1),.126,IRON,K.STEEL)
	for side in [-1.,1.]:
		var p:=Vector3(1.205*side,-.3,0)
		k.box(p+Z*.979,Vector3(.572,.557,.201),DARK)
		k.box(p-Y*.328,Vector3(.33,.21,1.83),YELLOW)
		for dir in [-1.,1.]:
			k.barrel(p+Y*.79+Z*.68*dir,Z,.294,.33,RUBBER,K.RUBBER)
			k.barrel(p+Y*.79+Z*.862*dir,Z,.336,.089,COAL,K.STEEL)
			k.beam(p+Y*.89+Z*.946*dir,p-X*.32*side-Y*.12+Z*.946*dir,.15,.145,MID,K.STEEL)
			k.barrel(p+Y*.79+Z*1.061*dir,Z,.252,.128,YELLOW,K.ENAMEL)
			if dir>.0 and _quality>0:
				k.ring(p+Y*.79+Z*1.13,Z,.233,.026,OXIDE,K.BRASS,16)
				k.ring(p+Y*.79+Z*1.133,Z,.161,.034,COAL,K.STEEL,14)
				k.plate(p+Vector3(-.331*side,.281,1.017),Vector3(.313,.429,.077),.049,SKIN,K.STEEL)
				k.barrel(p+Vector3(-.313*side,.263,1.091),Z,.089,.113,INK,K.STEEL,9)
			k.barrel(p+Y*.79+Z*1.14*dir,Z,.097,.098,MID,K.STEEL,8)
			k.rod(p-Y*.21+Z*.648*dir,p-Y*.651+Z*.648*dir,.129,INK)
			k.barrel(p-Y*.614+Z*.648*dir,Y,.153,.118,IRON,K.STEEL,8)
			k.barrel(p-Y*.697+Z*.648*dir,Y,.094,.101,YELLOW,K.ENAMEL,8)
		k.barrel(p-Y*.53+Z*.961,Z,.236,.171,IRON,K.STEEL)
		k.barrel(p-Y*.53+Z*1.083,Z,.178,.097,COAL,K.STEEL)
		k.disc(p-Y*.53+Z*1.137,Z,.102,YELLOW)
		for i in 3:
			k.box(p-X*side*(.52+i*.163)+Z*1.159,Vector3(.049,.166,.062),WHITE,K.STEEL)
		k.box(p-Y*.423-X*.23*side+Z*1.021,Vector3(.33,.105,.287),AMBER,K.BULB)
	car=k.unit(self,mat)
	if _quality>0:
		k=K.new()
		for j in 4:
			var arm:=Y.rotated(Z,j*PI*.5)
			k.disc(arm*.183,Z,.028,INK,K.STEEL,6)
		k.tile(X*.184,X*.12,Y*.062,WHITE,K.ENAMEL)
		var wheel:=k.unit(car,mat)
		wheel.position=Vector3(1.205,.49,1.142)
		rollers.append(wheel)
		rollers.append(K.duplicate_part(wheel,car,Vector3(-1.205,.49,1.142)))
	k=K.new(_quality==0)
	k.barrel(O,X,.296,1.211,IRON,K.STEEL)
	for j in 13:
		var x:float=(j-6)*.084
		k.barrel(X*x,X,.31,.071,OXIDE if j%4==0 else IRON,K.STEEL,12)
	for s in [-1.,1.]:k.barrel(X*.56*s,X,.373,.106,YELLOW,K.BRASS)
	k.box(Y*.29,Vector3(.978,.047,.115),PALE)
	drum=k.unit(car,mat)
	drum.position=Vector3(0,-.73,.884)
	k=K.new(_quality==0)
	k.box(O,Vector3(.42,.113,.083),RED,K.BULB)
	_brake_led=k.unit(car,mat)
	_brake_led.position=Vector3(0,-.408,1.184)
	# Unit length, +Y points to the trolley. This basis stretches between
	# the real moving joints; the actual line radius remains constant.
	k=K.new(_quality==0)
	k.barrel(Y*.5,Y,.047,1.,IRON,K.WIRE,8)
	k.rod(Vector3(.014,0,.037),Vector3(.014,1.,.037),.014,PALE,K.WIRE,5)
	sling=k.unit(self,mat)
	cables.append(sling)
	for i in 3:cables.append(K.duplicate_part(sling,self,O))


func _cage_fittings(k:K)->void:
	# Cable clevises, removable side guards and a ribbed overhead shield.
	var roof:=2.659+HEADROOM
	var cap:=Vector3(.0,roof,-.193)
	k.box(cap+Y*.053,Vector3(2.414,.052,1.364),SKIN,K.TREAD)
	for j in range(-2,3):
		k.box(cap+Vector3(j*.51,.092,.0),Vector3(.051,.062,1.48),MID,K.STEEL)
	for side in [-1.,1.]:
		var anchor:=Vector3(1.504*side,2.588+HEADROOM,.0)
		k.box(anchor+Y*.095,Vector3(.153,.137,1.613),SKIN,K.STEEL)
		for fore in [-1.,1.]:
			var at:Vector3=anchor+Z*1.026*fore
			k.box(at+Y*.074,Vector3(.227,.206,.189),COAL,K.STEEL)
			k.box(at+Y*.163,Vector3(.265,.074,.25),YELLOW,K.ENAMEL)
			k.barrel(at+Y*.201,Y,.067,.136,IRON,K.STEEL,8)
			k.barrel(at+Y*.273,Y,.079,.052,PALE,K.STEEL,7)
			var heel:=Vector3(1.622*side,.491,1.131*fore)
			k.box(heel+Y*.174,Vector3(.195,.094,.124),IRON,K.STEEL)
			k.box(heel+Y*.663,Vector3(.169,.083,.119),YELLOW,K.ENAMEL)
		# Stiffening plates transfer the sling load into the corner posts.
		var lug:=Vector3(1.492*side,2.781,1.242)
		k.plate(lug,Vector3(.287,.354,.139),.041,OXIDE,K.ENAMEL)
		k.barrel(lug+Z*.08,Z,.108,.074,COAL,K.STEEL,12)
		k.barrel(lug+Z*.135,Z,.069,.051,PALE,K.STEEL,6)
		var front:=Vector3(1.586*side,2.622,1.159)
		k.tri(front-Y*.291,front-X*.402*side,front,SKIN,K.STEEL)
		for j in 2:
			k.disc(front-X*side*(.043+.166*j)+Z*.009-Y*.064,Z,.027,PALE,K.STEEL,7)
		var rail:=Vector3(1.213*side,1.241,1.141)
		k.box(rail,Vector3(.128,.169,.067),COAL)
		k.box(rail+Y*.062,Vector3(.127,.052,.079),PALE,K.STEEL)
		k.box(rail-Y*.339,Vector3(.063,.55,.081),DARK,K.STEEL)
		var rear:=Vector3(1.613*side,1.336,.0)
		k.rod(rear-Z*.617,rear+Z*.617,.076,INK,K.RUBBER,7)
		for i in [-1.,1.]:
			k.box(rear+Z*.618*i,Vector3(.176,.157,.064),PALE,K.STEEL)
		var sill:=Vector3(1.61*side,.796,1.156)
		k.box(sill,Vector3(.157,.371,.083),IRON,K.STEEL)
		for j in [-1.,1.]:k.disc(sill+Y*.112*j+Z*.052,Z,.039,PALE,K.STEEL,8)
	# Recessed twin work lights are visible even against a bright dock.
	for i in [-1.,1.]:
		var hood:=Vector3(1.024*i,2.547,1.148)
		k.plate(hood,Vector3(.441,.169,.19),.043,DARK,K.STEEL)
		k.tile(hood+Z*.101,X*.314,Y*.084,WHITE,K.BULB)
		for j in [-1.,1.]:
			k.disc(Vector3(-1.055+i*.362,.991+j*.369,1.227),Z,.028,COAL,K.STEEL,8)
	var panel:=Vector3(1.236,.949,1.119)
	k.plate(panel+Y*.18,Vector3(.563,.274,.192),.048,IRON,K.STEEL)
	k.box(panel+Y*.18+Z*.103,Vector3(.442,.143,.036),INK)
	for n in 3:
		k.disc(panel+Vector3(.127*(n-1),.18,.128),Z,.043,AMBER if n==2 else MID,K.BULB if n==2 else K.STEEL,8)
	# Fuse box and loop of protected conduit down the outside left post.
	k.plate(Vector3(-1.634,1.908,.871),Vector3(.214,.511,.308),.031,DARK)
	k.box(Vector3(-1.741,1.911,.879),Vector3(.038,.333,.186),YELLOW,K.ENAMEL)
	for i in 2:
		var last:=Vector3(-1.72,1.933,.78)
		for j in range(1,7):
			var u:=j/6.
			var p:=Vector3(-1.718,1.935+.447*u-.189*sin(PI*u),.779-u*(1.312-.061*i))
			k.beam(last,p,.038,.041,COAL if i==0 else OXIDE)
			last=p
		k.beam(last,Vector3(-1.643,2.72,-.612),.041,.047,INK)


func _build_cage() -> void:
	var k:=K.new(_quality==0)
	k.plate(Y*.136,Vector3(3.49,.273,2.32),.061,DARK,K.STEEL)
	k.plate(Y*.237,Vector3(3.554,.131,2.369),.052,IRON,K.STEEL)
	k.box(Vector3(0,.181,1.193),Vector3(3.386,.174,.036),YELLOW,K.STRIPE)
	k.box(Vector3(0,.048,1.156),Vector3(3.23,.054,.11),MID,K.STEEL)
	for j in 12:
		k.box(Y*.312+X*(j-5.5)*.254,Vector3(.216,.053,2.191),IRON if j%2 else SKIN,K.TREAD)
	for sign_x in [-1.,1.]:
		for sign_z in [-1.,1.]:
			var p:=Vector3(1.61*sign_x,0,1.05*sign_z)
			k.box(p+Y*(1.35+HEADROOM*.5),Vector3(.135,2.45+HEADROOM,.135),YELLOW,K.ENAMEL)
			k.box(p+Y*.33,Vector3(.321,.451,.265),INK)
			k.box(p+Y*1.45,Vector3(.155,1.055,.165),YELLOW,K.ENAMEL)
			k.box(p+Y*1.58,Vector3(.165,.28,.17),COAL)
			k.box(p+Y*1.66,Vector3(.17,.115,.175),WHITE)
			k.box(p+Y*2.21,Vector3(.157,.278,.151),OXIDE)
			k.box(p+Y*(2.55+HEADROOM)-X*.15*sign_x,Vector3(.516,.242,.285),INK)
			k.box(p+Y*(2.517+HEADROOM)-X*.056*sign_x+Z*.16*sign_z,Vector3(.278,.16,.102),YELLOW,K.BRASS)
			k.barrel(p+Y*(2.493+HEADROOM)+Z*.221*sign_z,Z,.059,.055,PALE,K.STEEL,7)
			k.box(p+Y*.302+Z*.151*sign_z,Vector3(.202,.151,.069),AMBER,K.BULB)
			k.box(p+Y*(2.593+HEADROOM)+Z*.188*sign_z,Vector3(.103,.098,.058),COOL,K.BULB)
		var a:=Vector3(1.613*sign_x,0,0.)
		k.box(a+Y*(2.54+HEADROOM),Vector3(.165,.201,2.187),IRON,K.STEEL)
		k.box(a+Y*.74,Vector3(.098,.822,2.009),DARK,K.MESH)
		k.rod(a+Y*1.362-Z*1.05,a+Y*1.362+Z*1.05,.063,YELLOW,K.PAINT)
		k.rod(a+Y*.77-Z*1.05,a+Y*.77+Z*1.05,.047,IRON,K.STEEL)
		k.box(a+Y*.5+X*.083*sign_x,Vector3(.102,.31,2.123),YELLOW)
		for i in [-1.,1.]:
			k.rod(a+Y*(2.12+HEADROOM)+Z*1.05*i,a+Y*(2.54+HEADROOM)+Z*.63*i,.056,IRON)
			k.box(a+Y*.68+Z*.836*i+X*sign_x*.13,Vector3(.091,.416,.321),COAL)
		var p1:=Vector3(0,2.501+HEADROOM,1.043*sign_x)
		k.box(p1,Vector3(3.31,.233,.162),YELLOW,K.ENAMEL)
		k.box(p1+Y*.115,Vector3(3.361,.053,.224),AMBER,K.BRASS)
		k.box(p1-Y*.118,Vector3(3.16,.057,.188),INK)
		k.box(p1-Y*.178,Vector3(1.591,.066,.168),COOL,K.BULB)
		for i in [-1.,1.]:
			k.rod(p1+X*1.627*i-Y*.48,p1+X*1.17*i,.054,MID)
			k.box(p1-Y*1.979+X*i*.798,Vector3(.09,.936,.136),SKIN)
		for j in 5:
			k.box(p1+Z*.095*sign_x+X*(j-2)*.514,Vector3(.138,.11,.069),OXIDE)
	k.box(Vector3(0,2.659+HEADROOM,-.19),Vector3(3.21,.091,1.709),IRON,K.STEEL)
	for z in [1.075]:
		var p:=Vector3(0,.312,z)
		# The centre folds away under the side rails as the hero steps aboard.
		for i:float in [-1.,1.]:
			var v:=p+X*1.167*i
			k.box(v+Y*.191,Vector3(.849,.365,.066),DARK,K.INSET)
			k.box(v+Y*.027,Vector3(.879,.081,.071),OXIDE)
			for h:float in [.482,.949]:
				var end:=v+Y*h
				k.rod(end-X*.448,end+X*.448,.051 if h>.7 else .036,YELLOW if h>.7 else IRON,K.PAINT,8)
			for j in [0.,1.]:
				var anchor:Vector3=p+X*i*(.844+j*.418)
				k.rod(anchor-Y*.069,anchor+Y*.93,.039,SKIN,K.STEEL)
				k.box(anchor+Y*.946,Vector3(.09,.129,.157),PALE)
	k.plate(Vector3(-1.055,.982,1.111),Vector3(.897,.916,.157),.051,OXIDE)
	k.plate(Vector3(-1.055,.99,1.197),Vector3(.836,.84,.042),.043,YELLOW,K.PAINT)
	k.stencil(Vector3(-1.055,.99,1.226),"06",.565,INK,.713)
	k.box(Vector3(-.064,2.501+HEADROOM,1.158),Vector3(1.561,.298,.041),YELLOW,K.ENAMEL)
	k.stencil(Vector3(-.064,2.50+HEADROOM,1.19),"XM 1326",.203,COAL)
	k.box(Vector3(.844,.915,.21),Vector3(.432,1.23,.598),DARK,K.STEEL)
	k.plate(Vector3(.729,1.431,.284),Vector3(.57,.208,.641),.068,YELLOW,K.STEEL,Basis(Z,.31))
	for j in 4:
		k.barrel(Vector3(.691+j*.068,1.535+j*.019,.345),Y,.039,.104,COOL if j==0 else INK,K.BULB if j==0 else K.RUBBER,8)
	k.origin(Vector3(.932,1.721,.143),Basis(Z,-.21))
	k.box(O,Vector3(.105,.46,.507),INK,K.STEEL)
	k.tile(-X*.054,Z*.424,Y*.363,TEAL,K.WINDOW)
	k.tile(-X*.056+Y*.138,Z*.426,Y*.064,DARK)
	k.tile(-X*.057+Y*.138-Z*.066,Z*.229,Y*.019,COOL,K.BULB)
	for i in 4:
		var row:=Vector3(-.057,.064-.054*i,-.059)
		k.tile(row,Z*.232,Y*.027,INK)
		k.tile(row-X*.002-Z*.017*i,Z*(.211-.033*i),Y*.011,COOL,K.BULB)
		k.tile(row+Z*.19,Z*.07,Y*.027,AMBER if i==1 else LIME,K.BULB)
	k.reset()
	# External contacts are the actual ends of the controls. The wrist IK
	# shares their coordinates and never needs to stretch a forearm.
	k.barrel(FULCRUM,Z,.067,.118,INK,K.RUBBER,9)
	k.barrel(FULCRUM+Z*.065,Z,.044,.021,MID,K.STEEL,8)
	k.rod(Vector3(.68,1.422,.058),GRIPS[0]-.075*Z,.027,INK)
	k.barrel(GRIPS[0],Z,.037,.19,INK,K.RUBBER,9)
	k.disc(GRIPS[0]+Z*.096,Z,.042,WHITE,K.ENAMEL)

	k.box(Vector3(1.229,.684,1.119),Vector3(.598,.611,.153),COAL)
	k.box(Vector3(1.229,.776,1.203),Vector3(.408,.087,.047),LIME,K.BULB)
	for j in 4:k.box(Vector3(1.077+j*.1,.55,1.215),Vector3(.038,.17,.035),IRON,K.STEEL)
	# Tied-down equipment and protected cable service loop.
	k.plate(Vector3(-1.106,.582,-.349),Vector3(.691,.548,1.033),.077,INK,K.RUBBER)
	for x in [-1.348,-.877]:k.box(Vector3(x,.664,-.349),Vector3(.073,.444,1.055),SKIN)
	for z in [-.817,.127]:
		k.rod(Vector3(-1.393,.87,z),Vector3(-.811,.87,z),.041,IRON)
	k.barrel(ANCHOR+Y*.061,Y,.073,.233,MID,K.STEEL,9)
	k.hoop(ANCHOR,Z,.089,.021,OXIDE,K.BRASS,11,4)
	if _quality>0:_cage_fittings(k)
	cabin=k.unit(self,mat)
	k=K.new(_quality==0)
	var end:Vector3=GRIPS[1]-FULCRUM
	k.rod(O,end,.031,INK)
	k.barrel(end,Y,.044,.164,RED,K.ENAMEL,10)
	k.disc(end+Y*.083,Y,.038,AMBER,K.BULB)
	_lever=k.unit(cabin,mat)
	_lever.position=FULCRUM
	k=K.new(_quality==0)
	k.box(Vector3(0,.463,0),Vector3(3.081,.886,.072),SKIN,K.MESH)
	k.box(Y*.134,Vector3(3.161,.257,.113),DARK,K.STEEL)
	k.rod(-X*1.587+Y*.949,X*1.587+Y*.949,.051,YELLOW,K.PAINT,8)
	for side in [-1.,1.]:
		k.rod(X*side*.867,X*side*.867+Y*.967,.039,INK,K.STEEL)
	rear=k.unit(cabin,mat)
	rear.position=Vector3(0,.311,-1.067)


# The walking and riding characters share the campaign rig, equipment and
# hand solver. Controls and the harness are in cabin space so they move with
# both the pendulum and the independent roll of the cage.
func _passenger(g)->void:
	for sign_x:float in [-1.,1.]:
		var rail:=K.new(_quality==0)
		rail.box(Y*.083,Vector3(.731,.142,.052),DARK,K.STEEL)
		rail.box(Y*.137,Vector3(.726,.036,.069),YELLOW,K.STRIPE)
		for h:float in [.482,.949]:
			rail.rod(-X*.366+Y*h,X*.366+Y*h,.041 if h>.7 else .03,YELLOW if h>.7 else IRON,K.PAINT)
		var latch:=-X*.321*sign_x
		rail.box(latch+Y*.496,Vector3(.064,.91,.059),MID,K.STEEL)
		rail.box(latch+Y*.948,Vector3(.094,.122,.095),INK)
		rail.box(latch+Y*.975+Z*.05,Vector3(.048,.046,.019),LIME,K.BULB)
		_doors.append(rail.unit(cabin,mat))
	rider=Operator.new()
	rider.name="ZhouKe"
	cabin.add_child(rider)
	rider.position=BOOTS
	rider.rotation.y=-PI*.5
	rider.setup("hero",_quality)
	jacket=Jacket.new()
	rider.add_child(jacket)
	var k:=K.new(_quality==0)
	var prev:=O
	for i in range(1,8):
		var t:=i/7.
		var pt:=Vector3(-.048*sin(t*PI),t,.119*sin(t*PI))
		k.rod(prev,pt,.017,YELLOW if i>2 else OXIDE,K.RUBBER,6)
		prev=pt
	lanyard=k.unit(cabin,mat)
	k=K.new(_quality==0)
	k.box(Y*.5,Vector3(.036,1.,.014),COAL,K.RUBBER)
	k.box(Y*.37,Vector3(.043,.073,.021),MID,K.STEEL)
	_strap=k.unit(cabin,mat)
	# Practice starts on the car. In story mode the walk already owns the
	# two directionals. Keep the caged work light local to the passenger.
	_lamps=Node3D.new()
	add_child(_lamps)
	Exposure.side_light(_lamps,"PumpKey",1,Exposure.approach(13),Color("eedeca"),.96)
	Exposure.side_light(_lamps,"PumpFill",1,Vector3(1.,.19,.69),Color("e7e6df"),.52)
	if is_instance_valid(g.camera) and not g.camera.environment:
		var env:=Environment.new()
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Exposure.WALK_COLOR
		env.ambient_light_energy=Exposure.WALK_ENERGY
		Exposure.air(env,Color("777573"),false,.0055)
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color("26272d")
		g.camera.environment=env
	_car_light=OmniLight3D.new()
	cabin.add_child(_car_light)
	_car_light.light_cull_mask=1
	_car_light.light_color=Color("ffecd0")
	_car_light.light_energy=.61
	_car_light.light_specular=.32
	_car_light.omni_range=2.65
	_car_light.position=Vector3(.51,2.48,.697)
	_car_light.shadow_enabled=false


## Called by the incoming path. Zero leaves an empty cage so the approach
## actor can enter. It is also safe to call after a quality change or seek.
func boarding(amount:float,hand:String="rifle")->void:
	shared_light=true
	_lamps.visible=false
	into_cage=clampf(amount,.0,1.)
	mat.set_shader_parameter("occupied",smoothstep(.0,.13,into_cage))
	equip(hand)


func equip(hand:String)->void:
	if rider.loadout!=hand:rider.weapon(hand)
	_passenger_pose()


func gate(shut:float)->void:
	for i in 2:
		_doors[i].position=Vector3((1.12-.752*shut)*(2.*i-1.),.312,1.002)
		_doors[i].visible=shut>.001


func control(i:int)->Vector3:
	return GRIPS[0] if i==0 else _lever.transform*(GRIPS[1]-FULCRUM)


func _passenger_pose()->void:
	_lever.rotation.z=-.20*_direction
	var aboard:=into_cage>.0
	gate(smoothstep(.23,.94,into_cage))
	rider.visible=aboard
	lanyard.visible=into_cage>.51
	_strap.visible=into_cage>.44 and rider.loadout!="knife"
	if not aboard:return
	var ready:=smoothstep(.0,.92,into_cage)
	var nod:=.0 if _quiet else .049*cos(.91*_elapsed)
	rider.head_turn=Vector3(-.213+nod+.357*_glance-.092*_shock,.563*_glance-.087+_direction*.08,.059*_moving)*ready
	rider.chest_turn=Vector3(-.131-.151*_shock-.048*_moving,.174+.111*_glance,.023*_direction)*ready
	rider.chain_pull=.79*_shock
	rider.mood="stern" if _shock>.15 else "alert"
	rider.flash=.097*_shock
	rider.blink=clampf(_shock*2.,.0,1.) if _shock>.46 else .0
	rider.locomotion(Vector2.ZERO,.0,.0,cabin.global_position)
	var phase:=.0 if _quiet else fposmod(_elapsed*.333,1.)
	# The left hand releases the rifle first. The right hand eases it down to
	# its short sling before moving up to the lever, without moving the muzzle
	# through the visual centre of the control screen.
	var orientation:=rider.basis
	if into_cage<1.:
		rider.release_grip(true)
		rider.release_grip(false)
		rider.pose("carry",phase)
	var holstered:=Transform3D(Basis.from_euler(Vector3(-1.65,-.24,-.18)),Vector3(.331,1.058,.066))
	if rider.loadout=="knife":
		holstered=Transform3D(Basis(X,PI),Vector3(.222,.987,.046))
	for i in 2:
		var align:=orientation if i==0 else _lever.basis*orientation
		var grip:=Transform3D(align*Basis.from_euler(Vector3(-.12,.0,1.23 if i==0 else .06)),control(i))
		var reach:=1.
		if into_cage<1.:
			var carry:Transform3D=rider.transform*rider.bones["hand_l" if i==0 else "hand_r"]
			if i==1:
				carry=carry.interpolate_with(rider.transform*holstered,smoothstep(.0,.59,into_cage))
			reach=smoothstep(.08,.75,into_cage) if i==0 else smoothstep(.47,.97,into_cage)
			grip=carry.interpolate_with(grip,reach)
			grip.origin.z+=(.075*i-.023)*sin(PI*reach)
		var pole:=Vector3(-.35,-1.,-.49 if i==0 else .49)
		rider.grip(i==0,cabin.global_transform*grip,.92-.44*sin(PI*reach),cabin.global_basis*pole)
	rider.pose("carry",phase)
	# The campaign mesh is skinned to the right wrist. Apply the inverse of
	# that published bone before posing just the equipment on its sling.
	var weapon:Transform3D=rider.bones.weapon
	var carried:=weapon.interpolate_with(holstered,smoothstep(.23,.56,into_cage))
	rider._gun.transform=carried*weapon.affine_inverse()
	jacket.present(rider,true,_quality)
	if jacket._jacket:jacket._jacket.transform=rider._gun.transform
	var top:Vector3=rider.transform*(rider.bones.chest*Vector3(.158,.122,-.168))
	var gun_root:Vector3=rider.transform*(carried*Vector3(.0,.03,.058))
	_span(_strap,gun_root,top)
	_span(lanyard,rider.transform*BELT,ANCHOR)


func _span(mesh:MeshInstance3D,a:Vector3,b:Vector3)->void:
	var axis:=b-a
	var u:=axis.cross(Y if absf(axis.normalized().z)>.98 else Z).normalized()
	mesh.transform=Transform3D(Basis(u,axis,u.cross(axis.normalized())),a)

func _docks(window:float) -> void:
	# The first receiver is empty. Equipment on the mid-span service rails
	# stays below the passing cage.
	var k:=K.new(_quality==0)
	for station in 4:
		k.origin(Vector3(post(station),rail(post(station))-8.46,0.))
		var rise:=0. if station!=3 else -1.07
		for z in [-1.21,1.21]:
			var c:=Vector3(.0,-.984+rise,z)
			k.box(c,Vector3(12.058,.314,.286),DARK,K.STEEL)
			k.box(c+Y*.176,Vector3(12.158,.09,.339),MID,K.STEEL)
			k.box(c-Y*.175,Vector3(12.158,.086,.315),SKIN)
			for j in 13:
				k.box(c+X*float(j-6)+Z*.129,Vector3(.097,.321,.104),INK)
			for i in [-1.,1.]:
				k.box(c+X*(5.967*i)+Y*.154,Vector3(.254,.728,.44),YELLOW)
				k.box(c+X*(6.028*i)+Y*.442,Vector3(.162,.211,.485),INK)
		for j in 12:
			var p:=Vector3(j-5.5,-1.279+rise,0.)
			k.box(p,Vector3(.31,.228,2.89),IRON)
		for i in [-1.,1.]:
			var anchor:Vector3=Vector3(i*4.58,-1.322+rise,.0)
			k.box(anchor-Y*1.296,Vector3(.691,3.,2.66),DARK)
			k.box(anchor-Y*.295,Vector3(.994,.389,2.771),SKIN)
			k.box(anchor-Y*.865-Z*5.,Vector3(.74,1.029,12.57),IRON)
			k.beam(anchor-Y*.151+X*.268*i,anchor-Y*3.97-Z*6.-X*1.82*i,.529,.679,SKIN)
			k.box(anchor-Y*4.69-Z*6.25,Vector3(2.772,2.645,1.27),DARK)
			k.box(anchor-Y*6.22-Z*6.22,Vector3(1.05,11.,1.15),SKIN)
			for sign_x in [-1.,1.]:
				k.barrel(anchor+Vector3(.196*sign_x,-.861,1.39),Z,.068,.069,MID,K.STEEL,7)
		if station in [1,2]:
			# The middle cantilevers are maintenance landings, with no
			# receiver or alignment marks that suggest an extra stop.
			k.box(Vector3(.0,-.831,0.),Vector3(11.96,.161,2.212),DARK,K.TREAD)
			for i in range(-5,6):
				k.box(Vector3(i,-.733,.0),Vector3(.054,.051,2.246),MID,K.STEEL)
			k.box(Vector3(.0,-.292,-1.172),Vector3(11.968,.923,.061),DARK,K.MESH)
			k.box(Vector3(.0,.199,-1.172),Vector3(11.973,.089,.126),YELLOW,K.PAINT)
			if station==1:
				k.plate(Vector3(-3.57,-.268,-.203),Vector3(1.452,.873,.906),.064,MID,K.ENAMEL)
				k.box(Vector3(-3.57,.17,-.203),Vector3(1.573,.091,1.019),COAL,K.RUBBER)
				k.box(Vector3(-3.57,-.31,.253),Vector3(.844,.393,.081),DARK,K.MESH)
			else:
				for x in [3.014,4.861]:
					for side in [-1.,1.]:
						k.beam(Vector3(x+side*.396,-.708,-.75),Vector3(x+side*.396,-.708,.75),.139,.224,SKIN,K.RUBBER)
					k.barrel(Vector3(x,-.337,.0),Z,.377,1.13,IRON,K.WIRE,14)
					for sign_z in [-1.,1.]:
						k.barrel(Vector3(x,-.337,.62*sign_z),Z,.441,.091,OXIDE,K.ENAMEL,14)
						k.barrel(Vector3(x,-.337,.69*sign_z),Z,.184,.117,SKIN,K.STEEL,10)
						k.disc(Vector3(x,-.337,.756*sign_z),Z,.136,COAL,K.RUBBER,10)
		var board:=Vector3(.0,-1.162+rise,1.505)
		var label:String=["检修通道","海水泵","干船坞","注意升降"][station]
		k.box(board,Vector3(3.068,.903,.142),COAL,K.ENAMEL)
		k.stencil(board+Z*.082,label,.56,WHITE,2.594)
		for j in [-1.,1.]:
			k.box(board+X*1.453*j+Z*.079,Vector3(.059,.686,.056),YELLOW)
		k.reset()
	k.unit(self,mat)
	k=K.new(_quality==0)
	k.plate(-Y*.235,Vector3(5.46,.473,3.17),.096,INK,K.STEEL)
	k.box(-Y*.097,Vector3(5.512,.137,3.231),SKIN,K.STEEL)
	k.box(-Y*.374+Z*1.61,Vector3(5.56,.217,.125),YELLOW,K.STRIPE)
	for j in 18:
		k.box(Vector3((j-8.5)*.271,-.029,0),Vector3(.249,.084,3.073),SKIN,K.TREAD)
	for i in [-1.,1.]:
		var p:Vector3=X*i*2.68
		k.plate(p-Y*.143,Vector3(.283,.364,3.443),.049,YELLOW)
		k.box(p+Y*.055,Vector3(.307,.056,3.452),MID,K.STEEL)
		k.rod(p-Z*1.246-Y*.107,p-Z*1.246+Y*1.561,.072,INK)
		k.box(p-Z*1.246+Y*1.47,Vector3(.264,.576,.226),DARK)
		k.box(p-Z*1.253+Y*1.78,Vector3(.302,.08,.284),IRON)
		k.box(p+Vector3(-.217*i,.116,1.207),Vector3(.4,.31,.346),COAL)
		k.rod(p+Z*1.274-Y*.33,p+Z*1.23+Y*.173,.086,YELLOW)
		for j in 4:
			var x:=float(j)*.61+.272
			k.tile(Vector3(x*i,.023,0),X*.119,-Z*2.99,PALE if j==0 else YELLOW)
		for z in [-1.064,1.064]:
			var wh:=Vector3(i*1.937,-.585,z)
			k.barrel(wh,Z,.314,.42,COAL,K.STEEL,12)
			k.barrel(wh+Z*.224,Z,.243,.056,IRON,K.STEEL,12)
			k.barrel(wh+Z*.27,Z,.155,.062,YELLOW,K.BRASS,8)
		k.box(Vector3(i*1.14,-.533,.0),Vector3(1.979,.149,2.116),DARK,K.STEEL)
		k.box(Vector3(i*.801,-.744,.0),Vector3(.529,.411,1.544),IRON)
	k.box(-Y*.654+Z*1.167,Vector3(1.42,.351,.855),DARK,K.STEEL)
	for j in 5:k.box(Vector3((j-2)*.171,-.67,1.604),Vector3(.076,.172,.036),MID,K.STEEL)
	carriage=Node3D.new()
	add_child(carriage)
	floor_pad=k.unit(carriage,mat)
	start_pad=K.duplicate_part(floor_pad,self,Vector3(0.,rail(0)-8.25,0.))

	k=K.new(_quality==0)
	k.box(Vector3(0,-1.913,0),Vector3(3.257,.313,2.873),DARK,K.STEEL)
	for i in [-1.,1.]:
		k.barrel(Vector3(i*.796,-1.631,0),Y,.448,.56,INK,K.STEEL)
		k.barrel(Vector3(i*.796,-1.453,0),Y,.476,.103,YELLOW,K.ENAMEL)
		k.barrel(Vector3(i*.796,-1.808,0),Y,.472,.083,IRON,K.STEEL,12)
		k.box(Vector3(i*.798,-1.926,1.432),Vector3(.744,.136,.063),YELLOW,K.STRIPE)
		k.rod(Vector3(i*1.303,-1.664,.0),Vector3(i*1.366,-1.536,.411),.057,INK,K.RUBBER,7)
		k.rod(Vector3(i*1.366,-1.536,.411),Vector3(i*1.18,-1.572,.26),.057,INK,K.RUBBER,7)
	mounts=k.unit(self,mat)
	k=K.new(_quality==0)
	for i in [-1.,1.]:
		k.barrel(Vector3(i*.796,.5,0),Y,.272,1.,MID,K.STEEL,12)
	hydr=k.unit(self,mat)
	led_a=_lights(Color("ffba22"))
	led_b=_lights(LIME)
	# A plumb line above and two physical yellow edges below. They share
	# a Z plane so the white line cannot move between the marks by parallax.
	k=K.new()
	for side in [-1.,1.]:
		var at:=Vector3((window+.036)*side,.09,1.767)
		k.box(at-Z*.037,Vector3(.149,.734,.046),INK,K.RUBBER)
		k.box(at,Vector3(.072,.69,.039),Color("ffc326"),K.BULB)
		k.box(at+X*side*.24-Y*.303,Vector3(.513,.074,.039),Color("ffbc25"),K.BULB)
		k.box(at+X*side*.09+Y*.313,Vector3(.247,.069,.051),Color("ffbc25"),K.BULB)
		k.tile(at-Z*1.71+Y*.023,X*.17,-Z*3.32,INK,K.RUBBER)
		k.tile(at-Z*1.71+Y*.026,X*.072,-Z*3.29,Color("ffbd1e"),K.BULB)
	k.unit(carriage,mat)
	k=K.new(_quality==0)
	for s in [-1.,1.]:
		for j in 3:
			k.tile(Vector3(s*(1.98-j*.238),-.329,1.696),X*.102,Y*.21+X*.092*s,LIME,K.BULB)
		k.box(Vector3(2.38*s,.06,0.),Vector3(.156,.141,3.23),TEAL,K.BULB)
	locked_arc=k.unit(carriage,mat)
	for side in [-1.,1.]:
		k=K.new(_quality==0)
		k.box(Y*.21,Vector3(.427,.39,1.981),SKIN,K.STEEL)
		k.box(Y*.369,Vector3(.493,.118,2.012),YELLOW,K.STRIPE)
		for dir in [-1.,1.]:
			k.rod(Vector3(.015,.214,.716*dir),Vector3(.62*side,.214,.716*dir),.069,MID,K.STEEL,8)
			k.barrel(Vector3(-.084*side,.249,.965*dir),Z,.116,.175,IRON,K.STEEL,8)
		clamps.append(k.unit(carriage,mat))
	k=K.new(_quality==0)
	k.tile(-Z*.012,X*.109,Y,INK,K.BLACK)
	k.tile(O,X*.052,Y,WHITE,K.BULB)
	k.tri(-X*.199-Y*.366-Z*.009,-Y*.511-Z*.009,X*.199-Y*.366-Z*.009,INK,K.BLACK)
	k.tri(-X*.166-Y*.385,-Y*.483,X*.166-Y*.385,WHITE,K.BULB)
	check_optic=k.unit(self,mat)


func _lights(light:Color) -> MeshInstance3D:
	var k:=K.new(_quality==0)
	for i in [-1.,1.]:
		k.box(Vector3(2.68*i,1.497,-1.127),Vector3(.182,.359,.17),light,K.BULB)
		k.box(Vector3(2.68*i,1.68,-1.127),Vector3(.191,.063,.18),PALE,K.STEEL)
		k.box(Vector3(2.68*i,1.489,-1.127),Vector3(.189,.059,.178),DARK)
		k.box(Vector3(2.461*i,.167,1.414),Vector3(.217,.113,.08),light,K.BULB)
		k.box(Vector3(1.297*i,-.112,1.626),Vector3(2.237,.117,.102),light,K.BULB)
	return k.unit(carriage,mat)


func animate(g) -> void:
	var x:float=g.cart
	var base:=Vector3(x,rail(x),0.)
	var pitch:float=g.swing
	var z_lean:=0. if g.reduced or g.docking else .009*sin(g.clock*2.3)
	var fall:float=g.TETHER+g.lift
	var hook:Vector3=base-Y*g.PIVOT
	var tilt:=Vector3(sin(pitch),-cos(pitch),.0)
	car.position=base
	car.rotation.z=-atan(SLOPE)
	cabin.position=hook+tilt*fall-Y*g.BASE
	cabin.rotation=Vector3(z_lean,.0,pitch*.44)
	mat.set_shader_parameter("tray_pos",cabin.position)
	drum.rotation.x=g.lift/.306
	for wheel in rollers:wheel.rotation.z=-x/.294
	_brake_led.visible=g.brake
	_elapsed=g.clock
	_quiet=g.reduced
	_moving=.0 if g.reduced else clampf(g.swing*4.,-1.,1.)
	_direction=.0 if g.reduced else clampf(g._travel/7.,-1.,1.)
	_shock=(1.-smoothstep(.0,.42,g.clock-g.hit_at))*(.35 if g.reduced else 1.)
	_glance=.0
	if g.volley>=0:
		_glance=smoothstep(.0,.29,g.clock-g.SIGHTS[g.volley])*(1.-smoothstep(-.14,.36,g.clock-g.impact(g.volley)))
	# A short warm reflection as a round passes the rider. Reuse the
	# work lamp, with a steady exposure in reduced-motion mode.
	var flare:=.0
	if not _quiet and g.volley>=0:
		var near:float=g.clock-g.impact(g.volley)
		flare=smoothstep(-.32,.0,near)*(1.-smoothstep(.0,.21,near))
		flare*=1. if _shock>.0 else .29
	_car_light.light_color=Color("ffecd0").lerp(Color("ff8f4e"),flare)
	_car_light.light_energy=.61+.94*flare
	_passenger_pose()
	for i in 4:
		var sx:=1. if i%2 else -1.
		var sz:=1. if i>=2 else -1.
		var top:=car.transform*Vector3(1.188*sx,-.748,.65*sz)
		var anchor:Vector3=cabin.transform*Vector3(1.506*sx,2.591+HEADROOM,1.028*sz)
		_span(cables[i],anchor,top)
	carriage.position=Vector3(g.table.x,g.table.y,0.)
	if hydr.visible:
		mounts.position=Vector3(g.table.x,rail(g.stop())-8.72,.0)
		hydr.position=mounts.position-Y*1.56
		hydr.scale.y=maxf(.07,g.table.y-.527-hydr.position.y)
	var locked:bool=g.ready_to_lock() or g.secured
	led_a.visible=not locked
	led_b.visible=locked
	locked_arc.visible=g.secured
	var catch:=smoothstep(g.DOWN-.1,g.DOWN+.15,g.drop)
	for i in clamps.size():
		clamps[i].position.x=float(2*i-1)*(2.315-.319*catch)
	var final:=smoothstep(g.DOWN+.44,g.RELEASE-.04,g.drop)
	rear.rotation.x=-final*PI*.5
	check_optic.visible=g.docking and not g.lowering
	if check_optic.visible:
		check_optic.position=Vector3(g.lead,.5*(g.table.y+cabin.position.y),1.767)
		check_optic.scale.y=maxf(.3,cabin.position.y-g.table.y-.09)
	start_pad.visible=x<21.
