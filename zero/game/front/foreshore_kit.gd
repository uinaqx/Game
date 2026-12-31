## Shared local modelling frame for the coast and the highway works.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const SIDES:=[-1.,1.]
const INK:="1c2526"
const RUBBER:="191b1c"
const SHALE:="374342"
const STEEL:="667575"
const CEMENT:="96988d"
const SALT:="d3d5c6"
const OCHRE:="e4a32e"
const RED:="bf3723"
const STRIPE:="df612d"
const PINE:="486052"
const GREEN:="20625c"
const CHALK:="edebce"
const LAMP:="ffe1a6"
const BEACON:="ff421a"
const OPEN:="60f6bb"
const SEA:=-3.4
var k:Kit
var rich:=false

func set_kit(kit:Kit)->void:
	k=kit
	rich=k.tier>0

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint,finish:int=0)->void:
	var f:=k.frame
	k.quad(f*a,f*b,f*c,f*d,f.basis*(b-a).cross(d-a).normalized(),k.shade(tint,finish))

func rnd(a:float,b:float)->float:
	return k.rng.randf_range(a,b)

# Aircraft, winch and lifeboat tires have local axle +Z.
func wheel(r:float,depth:float,hub:String,count:int=12)->void:
	k.tube(-Z*depth,Z*-.03,r,RUBBER,count,F.RUBBER)
	k.tube(-Z*.04,O,r*.91,"292929",count,F.RUBBER,true,r*.74)
	k.tube(-Z*.04,Z*.014,r*.58,hub,count,F.INOX)
	k.tube(Z*.01,Z*.052,r*.24,INK,8)
	if rich:
		k.ring(Z*.016,r*.462,r*.525,STEEL,count)
		for i in 6:
			var v:=X.rotated(Z,TAU*i/6.)
			k.face(v*r*.35+Z*.017,v*r*.088,Z.cross(v)*r*.094,INK)

func chevron(p:Vector3,w:float,h:float,tint)->void:
	var a:=p-X*w*.5-Y*h*.5
	var b:=p+X*w*.5
	var c:=p-X*w*.5+Y*h*.5
	var d:=X*w*.465
	quad(a,a+d,b,b-d,tint,F.PAINT)
	quad(b-d,b,c+d,c,tint,F.PAINT)

func fixture(root:Node3D,paint:Material,label:String,pos:Vector3,shadow:bool=true)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=k.background.mesh()
	node.material_override=paint
	node.layers=2|16
	node.position=pos
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	k.background=Kit.Sheet.new()
	k.layer=k.background
	return node

# Port modules face the water (+Z). These stay in the static background
# sheet, including the yard lights and the silhouettes above the roofs.
static func dockyard(kit:Kit,pos:Vector3,yaw:float,cranes:bool)->void:
	const TONES:=["675f56","5d6864","818178","746d61","525c5c"]
	const CARGO:=["873c2c","445956","697e77","a56c40","3a535f","8c988c"]
	kit.push(pos,yaw)
	kit.box(Vector3(.0,-3.72,-23.),Vector3(134.,7.44,47.),SHALE,F.CAST)
	kit.box(Vector3(.0,-.36,.56),Vector3(134.,.74,1.41),CEMENT,F.CAST)
	# Stacked roofs and occasional lit offices break up the ridge line.
	for i in 11:
		var x:=-60.+i*12.
		var h:=9.+float((i*i*7+5*i+3)%21)
		if i==3 or i==7:h+=8.
		var w:=9.+i%4
		var y:=h*.5
		kit.push(Vector3(x,.0,-34.-5.14*(i%3)),.075*sin(i*31.))
		kit.box(Y*y,Vector3(w,h,12.),TONES[i%5],F.CAST)
		kit.box(Y*h,Vector3(w+.26,.56,12.31),STEEL)
		kit.box(Y*(h+1.09),Vector3(w*.52,2.,6.09),TONES[(i+2)%5],F.RIB)
		kit.box(Vector3(w*.35,h-1.,5.74),Vector3(1.35,3.6,.86),SALT)
		if i%3==1:
			kit.box(Y*(h+3.25),Vector3(.22,7.,.22),SHALE)
			kit.box(Y*(h+6.76),Vector3(.39,.49,.42),BEACON,F.LIT)
		for floor_id in floori((h-2.)/3.):
			var v:=h-1.79-floor_id*3.
			kit.face(Vector3(-w*.083,v,6.02),X*w*.65,Y*1.38,INK,F.GLASS)
			if kit.tier>0:
				for j in 3:
					var on:=(i*7+floor_id*3+j*5)%13==1
					kit.face(Vector3(w*(-.32+.23*j),v,6.08),X*w*.17,Y*1.23,LAMP if on else SHALE,F.LIT if on else F.GLASS)
		kit.pop()
	for i in 5:
		var x:=-51.5+i*25.7
		var h:=5.16+(i%3)*.83
		kit.push(Vector3(x,.0,-17.12))
		kit.box(Y*h*.5,Vector3(24.57,h,13.64),TONES[i],F.RIB)
		for side:float in SIDES:
			var base:=Vector3(.0,h,side*7.04)
			kit.beam(base,Y*(h+1.64),25.,.35,STEEL)
		kit.face(Vector3(.0,h-.81,6.862),X*22.36,Y*1.21,INK,F.GLASS)
		for j in 3:
			var door:=Vector3(-7.31+j*7.31,1.72,6.99)
			kit.box(door,Vector3(4.36,3.41,.37),SHALE,F.ROLLER)
			kit.box(door+Y*1.91,Vector3(1.43,.23,.61),LAMP,F.LIT)
		kit.pop()
	for i in 14:
		var x:=-62.+9.5*i
		kit.box(Vector3(x,-1.9,1.38),Vector3(.91,4.66,.81),INK)
		kit.box(Vector3(x,.52,1.38),Vector3(1.13,.33,.99),OCHRE)
		for j in (i*7+2)%4:
			var cargo:=Vector3(x,1.35+2.71*j,-4.55+(i%2)*1.11)
			kit.box(cargo,Vector3(9.26,2.68,2.83),CARGO[(i*3+j)%6],F.RIB)
			if kit.tier>0:kit.face(cargo+Vector3(3.19,.58,1.44),X*1.32,Y*.61,SALT)
	for i in 2:
		kit.push(Vector3(42.5-i*83.,0.,-23.))
		for j in 2:
			var h:=23.42+4.68*j
			var base:=X*j*4.47
			kit.tube(base,base+Y*h,1.22,STEEL,8,F.CAST,true,.84)
			for stripe in 3:
				kit.cylinder(base+Y*(h-1.5-3.42*stripe),.963,1.65,"914939",8)
			kit.cylinder(base+Y*(h+.31),.91,.76,INK,8)
		kit.pop()
	if cranes:
		_crane(kit,-26.,-.36,false)
		_crane(kit,20.,.38,true)
	kit.pop()

static func _crane(kit:Kit,x:float,yaw:float,raised:bool)->void:
	const FRAME:="a04d39"
	kit.push(Vector3(x,.0,-3.14),yaw)
	# H-frame gantry on two rails, crossed stays, separate hoist and cabin.
	for side:float in SIDES:
		var p:=X*side*4.83
		for end:float in SIDES:
			var leg:=p+Z*end*4.67
			kit.box(leg+Y*.82,Vector3(2.18,1.82,3.16),SHALE)
			kit.beam(leg+Y,p+Y*12.51+Z*end*1.35,1.46,1.08,FRAME)
		kit.beam(p+Y*12.51,Y*24.81+X*side*1.3,.63,.73,FRAME)
	kit.box(Y*12.51,Vector3(9.66,1.07,.96),STEEL)
	kit.box(Y*13.39,Vector3(12.17,1.08,6.12),FRAME)
	kit.box(Y*15.36-Z*2.3,Vector3(7.52,3.21,5.47),STEEL,F.RIB)
	kit.box(Y*15.13+Z*2.12,Vector3(3.32,2.45,2.32),SALT)
	kit.box(Y*15.43+Z*2.22,Vector3(3.47,1.22,2.41),INK,F.GLASS)
	kit.box(Y*25.23,Vector3(4.04,.48,1.42),FRAME)
	kit.box(Y*25.69,Vector3(.42,.54,.38),BEACON,F.LIT)
	var root:=Vector3(.0,16.71,1.13)
	var tip:=root+(Vector3(0.,17.71,19.53) if raised else Vector3(.0,5.69,25.74))
	for side:float in SIDES:
		var a:=root+X*side*1.19
		var b:=tip+X*side*1.19
		var heel:=Vector3(1.19*side,17.07,-12.1)
		var crown:=Vector3(1.19*side,25.24,.0)
		kit.beam(a,b,.49,.41,FRAME)
		kit.beam(a,heel,.88,1.14,FRAME)
		kit.beam(heel,crown,.19,.168,INK)
		kit.beam(crown,a.lerp(b,.81),.14,.152,INK)
		kit.beam(crown,a.lerp(b,.41),.124,.116,INK)
		kit.beam(a+Y*1.35,b+Y*1.35,.25,.25,SALT)
		if kit.tier>0:
			for i in 9:
				var p:=a.lerp(b,i/9.)
				var q:=a.lerp(b,(i+1.)/9.)
				kit.beam(p+Y*(i%2)*1.35,q+Y*((i+1)%2)*1.35,.21,.21,FRAME)
	for i in 5:
		var p:=root.lerp(tip,i*.25)
		kit.box(p,Vector3(2.85,.43,.43),STEEL)
	kit.box(Vector3(.0,16.42,-10.94),Vector3(5.03,3.,3.47),SHALE,F.CAST)
	kit.box(tip+Y*1.54,Vector3(.47,.33,.39),LAMP,F.LIT)
	var hook:=tip-Y*(7.85 if raised else 11.33)
	for side:float in SIDES:kit.beam(tip+X*side,hook+X*side*.57,.106,.111,INK)
	kit.box(hook,Vector3(3.17,.85,1.33),OCHRE,F.CAUTION)
	kit.pop()
