## Distant silhouettes. One rigid batch per class, including paired engines,
## bridge glazing and identification stripes. Forward is local -Z throughout.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const STEEL:="52616a"
const DARK:="26323c"
const CHINE:="919c99"
const GLASS:="183946"
const LIT:=3
const DECK:=1.51
const BARREL:=Vector3(-5.68,9.57,-19.45)

static func _kit()->Kit:
	var k:=Kit.new()
	k.layer=k.background
	return k

# Connecting unequal cross-sections gives a continuous chines-to-nose
# profile, including its underside when an aircraft passes overhead.
static func _loft(k:Kit,profiles:Array,tint:String,steps:int=8)->void:
	var prev:=PackedVector3Array()
	for row:Vector4 in profiles:
		var ring:=PackedVector3Array()
		for i in steps:
			var a:=i*TAU/steps
			ring.append(Vector3(cos(a)*row.y,row.w+sin(a)*row.z,row.x))
		if not prev.is_empty():
			for i in steps:
				var a:=prev[i-1]
				var b:=prev[i]
				var c:=ring[i]
				var d:=ring[i-1]
				k.quad(a,b,c,d,(b-a).cross(c-b).normalized(),k.shade(tint))
		prev=ring

static func _panel(k:Kit,a:Vector3,b:Vector3,c:Vector3,d:Vector3,thick:Vector3,tint:String)->void:
	var n:=(b-a).cross(c-a).normalized()
	k.quad(a,b,c,d,n,k.shade(tint))
	k.quad(d+thick,c+thick,b+thick,a+thick,-n,k.shade(STEEL))
	for line:Array in [[a,b],[b,c],[c,d],[d,a]]:
		var edge:Vector3=line[1]-line[0]
		k.quad(line[0],line[1],line[1]+thick,line[0]+thick,edge.cross(thick).normalized(),k.shade(CHINE))

static func fighter()->ArrayMesh:
	var k:=_kit()
	_loft(k,[Vector4(-10.4,.015,.024,-.16),Vector4(-7.12,.649,.51,-.07),
		Vector4(-3.8,.94,.86,.0),Vector4(-2.2,1.49,.94,.0),Vector4(2.4,1.78,.87,-.056),
		Vector4(6.9,1.38,.54,.02),Vector4(7.74,.05,.07,.03)],"81919a")
	_loft(k,[Vector4(-6.48,.071,.063,.48),Vector4(-4.87,.57,.75,.72),
		Vector4(-3.45,.62,.63,.79),Vector4(-2.11,.28,.16,.86)],GLASS)
	k.tube(Vector3(.0,-.16,-10.8),Vector3(.0,-.16,-8.),.034,DARK,5)
	for s:float in SIDES:
		# Cranked delta, outboard elevon and all-moving stabilator.
		_panel(k,Vector3(s*.94,.18,-4.04),Vector3(s*7.94,-.06,2.92),
			Vector3(s*7.68,-.07,4.28),Vector3(s,.18,4.62),-Y*.25,"6e8089")
		_panel(k,Vector3(s,.08,4.28),Vector3(s*4.23,-.12,6.21),
			Vector3(s*3.46,-.17,7.63),Vector3(s*.81,.06,7.47),-Y*.17,CHINE)
		var root:=Vector3(s*1.22,.42,3.08)
		_panel(k,root,Vector3(s*2.89,3.01,5.72),Vector3(s*2.94,3.08,6.77),
			Vector3(s*1.42,.38,7.24),X*s*.17,STEEL)
		k.beam(Vector3(s*2.85,2.83,5.57),Vector3(s*2.95,2.89,6.86),.27,.23,"e7ac56")
		k.beam(Vector3(s*1.2,-.13,-3.24),Vector3(s*7.58,-.32,3.16),.17,.092,DARK)
		k.beam(Vector3(s*3.24,-.11,4.26),Vector3(s*7.63,-.31,3.99),.14,.052,DARK)
		k.beam(Vector3(s*4.96,-.26,.41),Vector3(s*4.96,-.32,4.39),.54,.099,"dbd8bc")
		k.box(Vector3(s*1.19,-.38,-.27),Vector3(1.22,.93,5.4),STEEL)
		k.box(Vector3(s*1.19,-.36,-2.99),Vector3(1.09,.73,.13),DARK)
		# Twin exhausts with stepped, recessed nozzles.
		var p:=Vector3(s*.89,-.171,1.65)
		k.tube(p,p+Z*4.94,.86,STEEL,8)
		k.tube(p+Z*4.84,p+Z*5.96,.77,DARK,8,0,true,.588)
		k.tube(p+Z*5.97,p+Z*6.018,.49,"fe8734",8,LIT)
		k.tube(p+Z*6.021,p+Z*6.05,.329,"fff5c2",8,LIT)
		for i in 2:
			var rail:=Vector3(s*(3.47+i*3.87),-.5,1.48+i*1.68)
			k.tube(rail-Z*1.46,rail+Z*1.37,.131,"c2cdcd",5)
			k.tube(rail-Z*1.45,rail-Z*2.06,.135,DARK,5,0,true,.028)
			k.box(rail+Z*1.03,Vector3(.63,.06,.52),STEEL)
			k.box(rail+Z*1.,Vector3(.066,.61,.52),STEEL)
		k.box(Vector3(s*7.89,-.09,3.21),Vector3(.2,.19,.32),"fd6744" if s<0. else "84fde5",LIT)
	return k.background.mesh()

static func corvette()->ArrayMesh:
	var k:=_kit()
	for s:float in SIDES:
		var last:=Vector3.ZERO
		for section:Vector3 in [Vector3(-28.,.05,5.05),Vector3(-17.,4.1,4.3),
				Vector3(-8.,5.24,4.12),Vector3(15.,5.22,3.54),Vector3(25.,4.34,3.54)]:
			var a:=Vector3(s*section.y,section.z,section.x)
			if last!=Vector3.ZERO:
				var b:=last*Vector3(.69,.0,.87)-Y*1.42
				var c:=a*Vector3(.69,.0,.87)-Y*1.42
				k.quad(last,a,c,b,(a-last).cross(c-a).normalized(),k.shade(STEEL))
				k.beam(last,a,.21,.23,CHINE)
				k.beam(b.lerp(last,.32),c.lerp(a,.32),.27,.45,"703e34")
				k.quad(last,a,a*Vector3(.0,1.,1.),last*Vector3(.0,1.,1.),Y,k.shade("687277"))
			last=a
		k.box(Vector3(s*3.72,5.52,3.4),Vector3(.68,.58,13.),DARK)
		for j in 4:
			k.beam(Vector3(s*2.63,6.1,2.43+j),Vector3(s*4.63,7.7,2.43+j),.76,.77,CHINE)
		for i in 6:
			k.box(Vector3(s*3.88,8.12,-9.5+1.02*i),Vector3(.28,.84,.86),GLASS)
		k.beam(Vector3(s*2.55,9.6,-4.2),Vector3(s*.45,17.36,-3.74),.34,.3,STEEL)
		k.box(Vector3(s*4.09,9.32,-8.4),Vector3(.27,.23,.57),"f05448" if s<0. else "64d6ac",LIT)
		# Walkway supports, bow rails and coat of antifouling paint.
		for i in 6:
			var leg:=Vector3(s*(3.01+.226*i),4.57-.056*i,-20.42+1.62*i)
			k.box(leg,Vector3(.091,.89,.087),CHINE)
		k.beam(Vector3(s*3.01,4.98,-20.42),Vector3(s*4.14,4.69,-12.32),.083,.085,CHINE)
		for i in 4:
			var support:=Vector3(s*3.78,7.13,-9.62+i*1.91)
			k.beam(support+X*s*.46,support-Y*.98,.184,.185,STEEL)
		k.beam(Vector3(s*4.09,9.32,-8.4),Vector3(0.,18.17,-4.01),.064,.071,DARK)
		k.beam(Vector3(s*3.97,4.45,23.27),Vector3(0.,16.68,-4.01),.062,.062,STEEL)
		k.box(Vector3(s*4.04,4.49,-12.29),Vector3(.47,.19,.46),DARK)
		k.cylinder(Vector3(s*2.18,9.64,5.11),.56,4.75,DARK,6)
		k.box(Vector3(s*5.09,2.73,-5.21),Vector3(.12,.99,.35),CHINE)
	# Screened aft deck, open safety rails and reserve canisters.
		for j in 9:
			k.box(Vector3(s*4.39,3.98,12.4+j*1.49),Vector3(.098,1.04,.098),CHINE)
		k.box(Vector3(s*4.39,4.44,18.4),Vector3(.092,.096,12.26),CHINE)
		for j in 4:
			k.box(Vector3(s*3.94,5.13,-8.56+2.2*j),Vector3(.15,.47,1.37),GLASS)
		for j in 2:
			var rack:=Vector3(s*4.21,5.26,7.48+1.78*j)
			k.tube(rack-Z*.72,rack+Z*.72,.47,"d3cdbd",6)
			for e:float in SIDES:k.box(rack+Z*.46*e,Vector3(.94,.94,.1),DARK)
		for j in 3:
			k.box(Vector3(s*5.18,2.57,-5.18+j*.77),Vector3(.17,1.09,.34),CHINE)
		k.beam(Vector3(s*4.12,9.18,-4.17),Vector3(.0,15.4,-4.),.074,.072,DARK)
		k.beam(Vector3(s*3.13,9.01,-4.5),Vector3(s*1.92,14.62,-5.46),.15,.13,DARK)
		k.box(Vector3(s*3.97,7.18,-7.),Vector3(.64,.24,6.17),DARK)
		k.box(Vector3(s*3.95,7.41,-7.),Vector3(.67,.15,6.22),CHINE)
	k.box(Vector3(.0,1.08,23.92),Vector3(8.26,4.89,2.18),STEEL)
	k.box(Vector3(.0,3.57,14.98),Vector3(8.,.14,.27),CHINE)
	k.box(Vector3(.0,3.56,18.58),Vector3(.26,.14,7.1),CHINE)
	for i in 2:
		k.box(Vector3(0.,3.61,17.47+2.16*i),Vector3(2.23,.121,.26),CHINE)
	k.cylinder(Vector3(.0,10.07,6.42),.41,1.39,STEEL,6)
	k.box(Vector3(.0,10.8,6.42),Vector3(2.27,.47,.67),CHINE)
	k.tube(Y*5.92-Z*16.53,(Y*5.87-Z*16.53).lerp(BARREL,.54),.41,STEEL,8,0,true,.293)
	k.cylinder(Vector3(.0,9.98,-8.2),1.15,.65,STEEL,8)
	k.tube(Vector3(.0,10.18,-8.2),Vector3(.0,11.61,-8.2),1.05,CHINE,8,0,true,.64)
	k.box(Vector3(.0,7.78,.47),Vector3(4.04,2.92,3.89),"586266")
	k.box(Vector3(.0,9.35,.47),Vector3(4.43,.39,4.29),DARK)
	k.box(Vector3(.0,6.96,7.12),Vector3(6.57,2.51,6.7),DARK)
	k.box(Vector3(.0,8.67,6.1),Vector3(6.02,1.3,6.),"7c8688")
	k.box(Vector3(.0,8.62,8.54),Vector3(6.16,1.28,1.41),DARK)
	k.box(Vector3(.0,9.38,6.31),Vector3(6.13,.38,4.04),DARK)
	k.cylinder(Y*20.8-Z*4.,.34,.48,"ff6349",6,LIT)
	k.box(Vector3(.0,5.25,-.71),Vector3(7.72,3.38,21.32),"788786")
	k.box(Vector3(.0,7.57,-7.),Vector3(7.66,2.88,6.13),CHINE)
	k.box(Vector3(.0,8.15,-10.11),Vector3(7.18,.91,.1),GLASS)
	k.box(Vector3(.0,9.17,-6.51),Vector3(8.44,.37,7.77),STEEL)
	k.box(Vector3(.0,7.3,6.56),Vector3(5.99,2.17,5.08),STEEL)
	k.tube(Y*9.-Z*4.,Y*20.3-Z*4.,.92,CHINE,5,0,true,.16)
	for i in 3:k.box(Y*(12.6+2.7*i)-Z*4.,Vector3(7.-1.86*i,.38,.41),DARK)
	k.cylinder(Y*20.6-Z*4.,.59,1.1,CHINE,6)
	k.cylinder(Y*5.15-Z*16.05,1.74,2.13,CHINE,6)
	k.tube(Y*5.87-Z*16.53,BARREL,.253,DARK,5,0,true,.158)
	return k.background.mesh()

# The bases are seawall caissons, not combat actors. Each turret's pitch
# and recoil share the launch solution with its visible tracer.
const PIVOT:=Vector3(0.,2.58,0.)
const TUBE:=7.64

static func battery()->ArrayMesh:
	var k:=_kit()
	k.tube(-Y*30.,-Y*.39,8.2,"61615b",8,0,true,6.49)
	k.cylinder(-Y*.5,6.78,.94,"9f9a87",8)
	k.cylinder(Y*.43,3.32,.96,DARK,10)
	k.cylinder(Y*.96,3.57,.4,CHINE,10)
	k.box(Y*2.16+Z*.38,Vector3(5.04,2.29,4.23),"4e5c56")
	k.box(Y*3.43+Z*.58,Vector3(5.34,.32,4.38),"748484")
	k.box(Y*3.81+Z*.91,Vector3(1.94,.63,1.33),DARK)
	k.box(Y*3.94+Z*.22,Vector3(1.65,.29,.16),GLASS)
	k.box(PIVOT-Z*1.74,Vector3(2.15,1.86,.55),DARK)
	for side:float in SIDES:
		k.box(Vector3(side*2.54,2.91,.47),Vector3(.12,.59,3.88),CHINE,4)
		k.box(Vector3(side*2.56,1.92,.12),Vector3(.29,.84,1.97),DARK)
		k.box(Vector3(side*2.72,1.97,.12),Vector3(.15,.41,1.64),STEEL)
		k.box(Vector3(side*4.51,.58,1.47),Vector3(.78,1.28,3.19),STEEL)
		k.box(Vector3(side*4.51,1.28,1.47),Vector3(.99,.23,3.27),CHINE)
		k.box(Vector3(side*4.32,.74,-2.69),Vector3(.73,1.59,.73),DARK)
		k.box(Vector3(side*4.32,1.66,-2.69),Vector3(.34,.31,.34),"ffc46d",LIT)
	k.tube(PIVOT-Z*1.32,PIVOT-Z*TUBE,.34,DARK,8,10,true,.205)
	k.tube(PIVOT-Z*1.48,PIVOT-Z*4.22,.43,STEEL,8,10,true,.34)
	k.tube(PIVOT-Z*6.93,PIVOT-Z*(TUBE-.03),.32,CHINE,8,10)
	k.tube(PIVOT-Z*7.21,PIVOT-Z*7.47,.36,DARK,8,10)
	return k.background.mesh()

static func seawall()->ArrayMesh:
	var k:=_kit()
	for i in 2:
		var at:=Vector3(52.,DECK,-69. if i==0 else -137.)
		k.push(at)
		k.box(Y*-3.75,Vector3(6.75,7.5,36.),"827e77")
		for s:float in SIDES:
			k.box(X*s*3.465-Y*3.16,Vector3(.24,5.41,35.96),"60686b")
			k.box(X*s*3.388-Y*.62,Vector3(.34,.61,35.96),"e2c575")
			for j in 6:k.box(Vector3(s*3.59,-2.63,15.-6.*j),Vector3(.79,6.31,.92),"766e66")
			k.box(Z*s*16.8+Y*.36,Vector3(5.29,.72,.88),"635a49")
			k.box(Z*s*16.8+Y*.73,Vector3(5.41,.11,.96),"918b76")
			for j in 4:
				var seat:=Vector3(3.38*s,.23,-15.86+j*9.92)
				k.box(seat,Vector3(.56,.72,4.12),"5d645d")
				k.box(seat+Y*.417,Vector3(.67,.19,4.21),"8a8e81")
				k.box(seat+X*s*.31,Vector3(.071,.31,1.04),"bf6548")
			for j in 2:
				var p:=Vector3(3.78*s,0.,-9.58+j*18.19)
				k.box(p-Y*1.47,Vector3(.49,3.88,.66),DARK)
				k.box(p+Y*.486,Vector3(.62,.16,.81),CHINE)
				k.box(p-Y*.94,Vector3(.52,.46,.7),"dca648")
				k.box(p+Y*.71,Vector3(.38,.35,.4),"ffa153",LIT)
		for j in 3:
			var anchor:=Vector3(-3.89,-1.12,-11.96+j*11.96)
			k.tube(anchor+X*.31,anchor-X*.16,1.04,DARK,10)
			k.tube(anchor-X*.15,anchor-X*.21,.56,STEEL,10)
			for d:float in SIDES:
				k.beam(anchor+X*.44+Y*1.32+Z*d*1.11,anchor-X*.12+Y*.72+Z*d*.54,.11,.12,CHINE)
		for s:float in SIDES:
			k.box(Vector3(-3.72,-1.61,3.24+s*.37),Vector3(.114,3.95,.12),CHINE)
		for j in 9:k.box(Vector3(-3.72,.29-.42*j,3.24),Vector3(.15,.086,.81),"b3a67b")
		k.box(Vector3(.0,-1.7,17.99),Vector3(6.96,1.3,.24),"545e5c")
		k.box(Vector3(.0,-.384,17.99),Vector3(6.92,.63,.31),"a19a88")
		k.box(Vector3(1.84,.61,13.29),Vector3(1.83,1.21,2.18),STEEL)
		k.box(Vector3(1.84,1.26,13.29),Vector3(1.93,.22,2.29),DARK)
		k.pop()
	return k.background.mesh()

static func salvo()->ArrayMesh:
	var k:=Kit.Sheet.new()
	var id:=PackedVector2Array()
	for role in 4:
		var cuts:=20 if role==0 else 1
		for i in cuts+1:
			var u:=float(i)/cuts
			if role in [1,2]:u=2.*u-1.
			var first:=k.points.size()
			for s:float in SIDES:
				k.points.append(Vector3.ZERO)
				id.append(Vector2(role,.0))
				k.uv.append(Vector2(u,s))
			if i>0:
				for j in [-2,-1,0,-1,1,0]:k.idx.append(first+j)
	var attrs:=[]
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX]=k.points
	attrs[Mesh.ARRAY_TEX_UV]=k.uv
	attrs[Mesh.ARRAY_INDEX]=k.idx
	attrs[Mesh.ARRAY_TEX_UV2]=id
	var batch:=ArrayMesh.new()
	batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
	return batch
