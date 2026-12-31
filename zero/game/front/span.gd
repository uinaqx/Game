## Tide Bridge. The central express lane keeps a continuous sightline through
## the toll plaza. The two outside catwalks link the vehicle gaps on each side.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const Transfer=preload("res://front/span_rescue.gd")
const Cars=preload("res://front/span_saloon.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const SIDES:=[-1.,1.]
const INK:="16212a"
const TYRE:="13191d"
const STEEL:="364651"
const ZINC:="72848c"
const PEARL:="cccfc7"
const SALT:="e9e5d8"
const CAST:="969893"
const TOWER:="c3432b"
const FLAME:="ed5835"
const RUST:="762d23"
const BRASS:="fdb620"
const OCHRE:="b66a0c"
const CYAN:="4adec5"
const SIGNAL:="ff6544"
const LAMP:="ffe1a5"
const TEAL:="12636b"
const DEEP:="1c4656"
const GLASS:="19333e"
const SEA:=-7.7
const RESCUE:=Vector3(8.4,0.,-36.)
const GATES:=[-9.,-3.,3.,9.]
const GATE_Z:=-76.
const PIER_Z:=-62.
const FIRST_Z:=16.
const EDGE:=19.8

# Each vehicle and piece of road plant is placed from its collision footprint.
# The last column describes the build, independent of the hit surface type.
const TRAFFIC:=[
	[-12.8,1.5,2.,4.8,1.53,"steel","taxi"],
	[-3.4,-2.5,3.6,.72,1.07,"concrete","divider"],
	[5.8,-4.,4.8,2.,1.53,"steel","estate"],
	[-7.8,-10.,2.36,5.6,2.41,"steel","van"],
	[-9.1,-13.83,4.8,2.,1.53,"steel","wreck"],
	[.1,-12.5,3.6,.72,1.07,"concrete","divider"],
	[12.9,-15.,2.45,7.,2.96,"steel","aid"],
	[-14.5,-20.,.72,9.,1.07,"concrete","divider"],
	[6.,-20.,2.,4.8,1.53,"steel","taxi"],
	[-3.85,-24.6,4.8,2.,1.53,"steel","estate"],
	[14.4,-27.5,.72,5.,1.07,"concrete","divider"],
	[-10.,-32.,2.45,7.,2.96,"steel","power"],
	[RESCUE.x,RESCUE.z,8.6,2.76,3.02,"winch","crane"],
	[-2.8,-37.7,3.6,.72,1.07,"concrete","divider"],
	[-13.4,-42.,4.8,2.,1.53,"steel","wreck"],
	[3.2,-43.8,2.36,5.6,2.41,"steel","van"],
	[12.9,-48.8,3.6,.72,1.07,"concrete","divider"],
	[-5.4,-49.,2.,4.8,1.53,"steel","taxi"],
	[-.1,-53.,3.6,.72,1.07,"concrete","divider"],
	[-13.6,-56.,.72,8.,1.07,"concrete","divider"],
	[8.4,-57.,4.8,2.,1.53,"steel","estate"],
	[-8.9,-61.,4.8,2.,1.53,"steel","estate"],
	[14.3,-65.,2.36,5.6,2.41,"steel","van"],
	[3.6,-65.4,3.6,.72,1.07,"concrete","divider"],
	[-14.8,-69.,.72,8.,1.07,"concrete","divider"],
	[6.1,-84.,2.,4.8,1.53,"steel","taxi"],
	[-12.6,-85.2,4.8,2.,1.53,"steel","estate"],
	[-2.9,-88.,3.6,.72,1.07,"concrete","divider"],
	[12.6,-92.,2.45,7.,2.96,"steel","aid"],
	[-9.1,-94.,2.36,5.6,2.41,"steel","van"],
	[1.6,-96.,4.8,2.,1.53,"steel","wreck"]
]

static func plan()->Dictionary:
	var blocks:=[]
	for r:Array in TRAFFIC:
		var extent:=Vector2(r[2],r[3])
		blocks.append({"rect":Rect2(Vector2(r[0],r[1])-extent*.5,extent),"h":r[4],"type":r[5]})
	var hulls:=Cars.new().survey(TRAFFIC,blocks)
	for x:float in GATES:
		blocks.append({"rect":Rect2(x-1.06,GATE_Z-3.1,2.12,6.2),"h":3.44,"type":"steel"})
	return {
		"name":"潮汐大桥","operation":true,"site":15,
		"bounds":Rect2(-19.,-103.,38.,115.),"slab":Rect2(-19.4,-151.,38.8,211.),
		"spawn":Vector3(0.,0.,4.),"exit":Vector3(-6.,0.,-101.4),"gate_x":-6.,
		"blocks":blocks,"hulls":hulls,
		"groups":[
			[Vector3(-5.8,0.,-12.),Vector3(3.4,0.,-15.),Vector3(11.,0.,-18.5),
			 Vector3(-11.6,0.,-24.),Vector3(2.2,0.,-27.2)],
			[Vector3(-6.7,0.,-39.5),Vector3(10.4,0.,-41.8),Vector3(-11.8,0.,-48.),
			 Vector3(5.7,0.,-51.6),Vector3(-.4,0.,-58.2)],
			[Vector3(10.8,0.,-68.),Vector3(-5.6,0.,-75.1),Vector3(6.,0.,-77.),
			 Vector3(-12.1,0.,-80.2),Vector3(.9,0.,-89.7)]
		],
		"snipers":[9,14],
		"stations":[[Vector3(5.75,0.,-33.32),Vector3(9.,0.,-33.32)],
					[Vector3(-3.,0.,-71.55),Vector3(-9.,0.,-71.55)]],
		"handles":[[Vector3(5.661,1.365,-34.483),Vector3(8.911,1.365,-34.483)],
					[Vector3(-2.747,1.424,-72.783),Vector3(-8.747,1.424,-72.783)]],
		"ground":"4d545b","sky":"223144","horizon":"98766c","sun":"f3d5b9",
		"sun_dir":Vector3(.43,.245,-.87),"fog":.0057,"wet":true,"weather":"clear"
	}

var k:Kit
var detail:=false

func build(kit:Kit,_layout:Dictionary)->void:
	k=kit
	detail=k.tier>0
	_road()
	for r:Array in TRAFFIC:
		k.push(Vector3(r[0],0.,r[1]))
		match r[6]:
			"divider":
				k.push(O,PI*.5 if r[2]<r[3] else .0)
				_divider(maxf(r[2],r[3]))
				k.pop()
			"aid","power":_trailer(r[6]=="power")
			"crane":_crane()
			"van":
				k.push(O,.0 if r[0]<.0 else PI)
				_van()
				k.pop()
			_:
				k.push(O,Cars.angle(r))
				_line(.0,.0,1.796,4.277,"22272a",.038)
				var car:=Cars.new()
				if r!=TRAFFIC[2]:
					car.plate=["XM 1326","B07-6691","K-07","09-14","12-18"][absi(int(r[0]*10.))%5]
				car.draw(k,r[6],detail,r==TRAFFIC[2])
				k.pop()
		k.pop()
	_bridge()
	_toll()
	_landings()
	_harbour()
	k=null

# Panels with a taper at one end, e.g. windscreens and roof hips.
func _panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint,finish:int=0)->void:
	k.quad(k.frame*a,k.frame*b,k.frame*c,k.frame*d,
		k.frame.basis*(b-a).cross(d-a).normalized(),k.shade(tint,finish))

func _line(x:float,z:float,w:float,l:float,tint,y:=.012)->void:
	k.face(Vector3(x,y,z),X*w,-Z*l,tint,F.PAINT)

func _road()->void:
	for s:float in SIDES:
		_line(s*14.98,-48.,.18,132.,SALT)
		_line(s*15.28,-48.,.09,132.,SALT)
		_line(s*16.9,-48.,3.06,132.,"536668",.008)
		_line(s*18.45,-48.,.24,132.,BRASS)
		for i in 28:
			for x:float in [3.,9.]:
				var z:float=8.-i*4.
				if z > -68. or z < -80.:_line(s*x,z,.14,2.,PEARL)
		for x:float in [3.,9.]:
			_line(s*x,-74.,.19,13.,SALT)
			for dz:float in [-1.,1.]:
				for dx:float in [-1.,1.]:
					k.face(Vector3(s*x+dx*.51,.014,GATE_Z+6.1*dz),
						X*.104,-Z*5.74+X*dx*dz*1.04,BRASS,F.PAINT)
		for i in 25:
			k.face(Vector3(16.91*s,.017,5.-i*4.5),X*1.04,X*.3-Z*.305,"b7c6bd",F.PAINT)
		for i in 7:
			_line(s*12.,-63.-i*.7,5.66,.17,PEARL)
		for z:float in [-16.,-48.,-81.]:
			k.face(Vector3(s*15.7,.023,z),X*.33,-Z*1.43,INK,F.GRILLE)
	for x:float in [-12.,-6.,0.,6.,12.]:
		k.push(Vector3(x,0.,0.))
		for z:float in [1.,-28.,-60.,-90.]:
			_line(0.,z,.34,2.8,"cdcbbd",.019)
			for s:float in SIDES:
				k.face(Vector3(.46*s,.018,z-.88),X*.395,-Z*1.09-X*.85*s,"cdcbbd",F.PAINT)
		if absf(x)<10.:
			_line(0.,-68.4,5.12,.34,SALT)
		k.pop()
	# Bridge expansion joints span all five lanes.
	for z:float in [-7.,-34.,-62.,-89.]:
		_line(0.,z,38.,.34,STEEL,.021)
		for d:float in SIDES:_line(0.,z+d*.13,38.,.045,ZINC,.026)
		if detail:
			for j in 132:_line(-18.34+.28*j,z,.147,.124,INK,.027)
	# The van pushed this red estate sideways into the bus lane.
	for s:float in SIDES:
		k.face(Vector3(-8.58+s*.78,.018,-6.68),X*.19,X*2.2-Z*12.8,"30353a",F.RUBBER)
		k.face(Vector3(6.1+s*.77,.021,-14.22),X*.18,X*.39-Z*7.2,"323637",F.RUBBER)
	var rng:=RandomNumberGenerator.new()
	rng.seed=90731
	for p:Vector3 in [Vector3(-9.,0.,-13.),Vector3(-13.,0.,-42.),Vector3(1.,0.,-96.)]:
		for n in (22 if detail else 6):
			var q:=p+Vector3(rng.randf_range(-2.7,2.7),.03,rng.randf_range(-1.8,1.8))
			k.tri(q,q+Vector3(.09,.019,.06),q+Vector3(.071,0.,-.068),
				[ZINC,TYRE,GLASS,RUST][n%4],F.INOX)

func _divider(w:float)->void:
	k.box(Y*.14,Vector3(w,.28,.72),"797d7c",F.CAST)
	k.box(Y*.66,Vector3(w,.8,.39),CAST,F.CAST)
	k.box(Y*1.035,Vector3(w,.07,.435),PEARL)
	for s:float in SIDES:
		k.face(Vector3(0.,.795,.198*s),X*(w-.05)*s,Y*.27,"e4a032",F.CAUTION)
		_panel(Vector3(-s*w*.5,.28,s*.36),Vector3(s*w*.5,.28,s*.36),
			Vector3(s*w*.5,.53,s*.194),Vector3(-s*w*.5,.53,s*.194),CAST,F.CAST)
		k.box(Vector3(w*.43*s,1.096,0.),Vector3(.18,.06,.215),LAMP,F.LIT)
		if detail:
			# Cast sockets and reflectors on the end caps survive the rain.
			k.face(Vector3((w*.5+.002)*s,.781,.0),-Z*.215*s,Y*.117,INK,F.RUBBER)
			k.face(Vector3((w*.5+.004)*s,.781,.0),-Z*.165*s,Y*.063,SIGNAL,F.LIT)
			for x:float in SIDES:
				k.face(Vector3(w*.353*x,.172,.361*s),X*.25*s,Y*.127,STEEL)
				k.face(Vector3(w*.353*x,.159,.363*s),X*.203*s,Y*.097,INK,F.GRILLE)
				k.face(Vector3(w*.438*x,.59,.197*s),X*.058*s,Y*.058,STEEL)

func _axle(z:float,half:float,r:float)->void:
	var sides:=12 if detail else 8
	for s:float in SIDES:
		var out:=X*s
		var p:=Vector3(half*s,r,z)
		k.tube(p-out*(r*.81),p,r,TYRE,sides,F.RUBBER)
		k.tube(p,p+out*.025,r*.61,ZINC,sides,F.INOX)
		if detail:k.tube(p+out*.025,p+out*.048,r*.24,STEEL,6,F.ENAMEL)
		for i in 5:
			var a:=i*TAU/5.
			var d:=(Y*cos(a)+Z*sin(a))
			k.face(p+out*.028+d*r*.425,d*r*.234,out.cross(d)*(r*.245),INK,F.RUBBER)
			if detail:
				k.face(p+out*.051+d*r*.183,d*.042,out.cross(d)*.042,PEARL,F.INOX)
				k.face(p+out*.029+d*r*.581,d*.019,out.cross(d)*(.531*r),PEARL,F.INOX)

func _van()->void:
	_line(0.,0.,2.16,5.03,"202429",.036)
	k.box(Y*.511,Vector3(1.89,.607,5.32),INK)
	k.box(Y*.968,Vector3(2.287,.93,5.54),SALT,F.ENAMEL)
	k.box(Vector3(0.,1.82,-.426),Vector3(2.267,1.14,4.63),PEARL,F.ENAMEL,.081 if detail else .0)
	for z:float in [-1.815,1.823]:_axle(z,1.168,.45)
	k.face(Vector3(0.,1.795,2.214),X*2.29,Y*.842-Z*.694,GLASS,F.GLASS)
	k.box(Vector3(0.,2.233,1.79),Vector3(2.285,.157,.244),SALT)
	k.face(Vector3(0.,.948,2.772),X*1.26,Y*.436,INK,F.GRILLE)
	k.box(Vector3(0.,.545,2.75),Vector3(2.274,.27,.091),INK)
	for s:float in SIDES:
		_panel(Vector3(s*1.141,1.367,1.704+s*.858),Vector3(s*1.141,1.367,1.704-s*.858),
				Vector3(s*1.141,2.216,1.348-s*.501),Vector3(s*1.141,2.216,1.348+s*.501),GLASS,F.GLASS)
		k.face(Vector3(s*1.141,1.805,-.97),-Z*s*3.46,Y*.74,DEEP)
		k.text("港北物流",Vector3(s*1.148,1.803,-.97),.337,PEARL,2.78,s*PI*.5)
		k.face(Vector3(s*1.147,1.158,-.02),-Z*s*5.45,Y*.135,TEAL)
		k.box(Vector3(s*.875,1.053,2.777),Vector3(.393,.197,.046),LAMP,F.LIT)
		k.box(Vector3(s*1.088,.951,-2.752),Vector3(.104,.613,.063),SIGNAL,F.LIT)
		k.face(Vector3(.53*s,1.784,-2.748),-X*.927,Y*.712,GLASS,F.GLASS)
		if detail:
			k.face(Vector3(s*1.151,1.004,.7),-Z*s*.019,Y*.743,STEEL)
			k.beam(Vector3(1.107*s,1.406,2.544),Vector3(1.107*s,2.227,1.88),.087,.095,SALT)
			k.box(Vector3(1.148*s,1.255,.989),Vector3(.036,.061,.161),INK)
			k.box(Vector3(s*1.177,1.496,2.2),Vector3(.119,.24,.165),INK)
			k.box(Vector3(s*.066,1.15,-2.78),Vector3(.033,.088,.022),INK)
			k.beam(Vector3(s*.834,1.425,2.544),Vector3(s*.834-.475,1.464,2.503),.04,.03,INK)
	k.box(Vector3(0.,1.443,-2.763),Vector3(.031,1.871,.026),STEEL)
	k.text("B07-6691",Vector3(0.,.838,-2.79),.14,INK,.595,PI)

func _trailer(power:bool)->void:
	var skin:=ZINC if power else PEARL
	var stripe:=BRASS if power else TOWER
	_line(.0,.0,2.31,6.98,"20262b",.034)
	k.box(Y*.526,Vector3(1.89,.499,6.98),INK,F.RIB)
	for z:float in [-2.5,-1.28,2.4]:_axle(z,1.209,.513)
	k.box(Y*1.805,Vector3(2.37,2.132,6.95),skin,F.RIB if power else F.ENAMEL)
	k.box(Y*2.877,Vector3(2.456,.167,7.033),STEEL)
	for s:float in SIDES:
		k.push(O,PI if s<.0 else .0)
		k.face(Vector3(0.,1.19,3.484),X*2.34,Y*.338,stripe)
		k.face(Vector3(.0,2.017,3.49),X*1.744,Y*.755,INK,F.GRILLE if power else F.GLASS)
		k.text("应急电源" if power else "应  急",Vector3(0.,1.197,3.5),.221,INK if power else SALT)
		k.box(Vector3(0.,.747,3.467),Vector3(2.442,.212,.08),BRASS,F.CAUTION)
		for x:float in SIDES:
			k.box(Vector3(x*.957,2.732,3.483),Vector3(.266,.113,.048),LAMP if power else SIGNAL,F.LIT)
			k.box(Vector3(x*1.165,1.707,3.465),Vector3(.077,2.199,.079),ZINC,F.INOX)
		k.face(Vector3(1.19,1.189,0.),-Z*6.88,Y*.338,stripe)
		for i in 3:
			k.face(Vector3(1.197,2.003,-2.+i*2.1),-Z*1.93,Y*.874,INK if power else GLASS,F.GRILLE if power else F.GLASS)
		k.text("24 V" if power else "应  急",Vector3(1.201,1.192,.0),.216,INK if power else SALT,1.46,PI*.5)
		if detail:
			for j in 4:
				k.box(Vector3(1.201,1.815,-3.1+j*2.1),Vector3(.044,2.083,.05),ZINC,F.INOX)
			for j in 9:
				k.face(Vector3(1.191,.835,-3.+j*.75),-Z*.43,Y*.082,BRASS)
		k.pop()

# A pair of built-up girder towers, with parabolic main cables and suspenders that meet
# their shoes at the same station on either side of the roadway.
func _bridge()->void:
	for z:float in [FIRST_Z,PIER_Z]:
		k.push(Z*z)
		for s:float in SIDES:
			var foot:=Vector3(20.83*s,-1.,0.)
			var top:=Vector3(18.89*s,33.,0.)
			k.box(Vector3(21.11*s,-4.54,0.),Vector3(4.,10.4,7.3),"5b6261",F.CAST)
			k.box(Vector3(21.32*s,1.09,0.),Vector3(4.46,2.18,6.38),CAST,F.CAST)
			k.box(Vector3(21.32*s,2.17,0.),Vector3(4.63,.28,6.5),PEARL)
			k.beam(foot,top,2.99,3.67,TOWER,F.ENAMEL)
			for d:float in SIDES:
				k.beam(foot+Z*(1.85*d),top+Z*(1.85*d),3.3,.26,FLAME,F.ENAMEL)
				k.beam(foot+Z*(2.*d),top+Z*(2.*d),1.68,.067,RUST)
				k.beam(foot+Z*(2.052*d),top+Z*(2.052*d),.43,.067,TOWER)
			for h:float in [6.2,13.3,17.,24.6,28.9,32.6]:
				var at:=foot.lerp(top,(h+1.)/34.)
				k.box(at,Vector3(3.5,.39,4.29),RUST)
				k.box(at+Y*.215,Vector3(3.57,.118,4.4),FLAME)
				if h==6.2 or h==28.9:
					k.box(at+Y*.748,Vector3(3.13,1.,4.19),PEARL)
			k.box(top,Vector3(3.78,.59,4.49),TOWER)
			k.tube(top-X*s*1.64,top+X*s*1.64,.912,STEEL,10)
			k.box(top+Y*1.18,Vector3(3.81,.48,3.68),PEARL)
			k.cylinder(top+Y*1.79,.172,.776,SIGNAL,6,F.LIT)
			k.halo(top+Y*1.9,SIGNAL,.95)
			for h:float in [15.1,26.8]:
				var base:=Vector3(s*19.4,h-1.,0.)
				k.beam(base-Y*5.,base-X*6.*s,.97,1.28,TOWER)
				k.beam(base-Y*5.7,base-X*6.83*s,.14,.154,FLAME)
				if h>20.:continue
				k.beam(base+Y*1.18,Vector3(.0,h+10.57,0.),1.13,1.09,TOWER)
				if detail:
					for d:float in SIDES:
						k.beam(base+Y*1.18+Z*.6*d,Vector3(.0,h+10.57,.6*d),.111,1.26,FLAME)
						k.beam(base+Y*1.18+Z*.662*d,Vector3(.0,h+10.57,.662*d),.042,.67,RUST)
			if detail:
				# Access ladders and anemometer platform on the outside.
				for d:float in SIDES:
					k.beam(foot+X*s*1.67+Z*d*.404,top+X*s*1.67+Z*d*.404,.081,.07,STEEL)
				for j in 50:
					k.box(foot.lerp(top,.09+j*.018)+X*s*1.67,Vector3(.06,.044,.904),ZINC)
		for h:float in [15.1,26.8]:
			k.box(Y*h,Vector3(39.1,2.47,2.52),TOWER)
			for d:float in SIDES:
				k.box(Y*(h+d*1.22),Vector3(39.24,.25,2.894),FLAME)
				k.box(Y*h+Z*d*1.29,Vector3(35.5,1.7,.1),RUST)
				k.box(Y*h+Z*d*1.38,Vector3(35.4,.318,.123),TOWER)
				if detail:
					for j in 19:
						k.box(Vector3(-16.2+j*1.8,h,1.358*d),Vector3(.143,2.26,.183),TOWER)
		k.box(Y*15.1+Z*1.57,Vector3(10.,2.078,.274),DEEP)
		k.text("沿   江",Y*15.1+Z*1.715,1.126,SALT)
		for d:float in SIDES:
			k.face(Vector3(3.28*d,15.1,1.715),X*2.2,Y*.118,SALT)
		k.pop()
	for s:float in SIDES:
		k.push(X*s*EDGE)
		_cables(s)
		k.pop()
		_catwalk(s)

func _cable_point(s:float,z:float)->Vector3:
	var t:float=(z-PIER_Z)/(FIRST_Z-PIER_Z)
	var h:=7.3+25.97*pow(2.*t-1.,2.)
	if t<0. or t>1.:
		var end:=absf(z-(PIER_Z if t<0. else FIRST_Z))/39.
		h=33.27-44.35*end+13.*end*end
	return Vector3(-s*.91*clampf((h-10.)/23.,.0,1.),h,z)

func _cables(s:float)->void:
	var count:=56 if detail else 28
	var start:=PIER_Z-39.
	var p:=_cable_point(s,start)
	for i in count:
		var q:=_cable_point(s,start+156.*(i+1)/count)
		k.tube(p,q,.283,STEEL,8 if detail else 5,F.ENAMEL,false)
		if detail:
			k.tube(p+Y*.89,q+Y*.89,.041,PEARL,4,0,false)
			k.tube(p-Y*.191+X*(-s*.186),q-Y*.191+X*(-s*.186),.072,FLAME,5,0,false)
		p=q
	for j in range(1,28):
		if j==7 or j==21:continue
		var z:=start+156.*j/28.
		var q:=_cable_point(s,z)
		if z>22.:continue
		k.tube(Z*z,q,.094,STEEL,5,0,false)
		k.box(q,Vector3(.716,.77,.714),TOWER)
		k.box(q+Y*.456,Vector3(.22,.15,.247),LAMP,F.LIT)
		k.box(Z*z+Y*.73,Vector3(.56,1.89,.63),TOWER)
		if detail:
			k.box(q+Y*.748,Vector3(.075,.73,.081),ZINC)
			k.box(q-Y*.561,Vector3(.41,.23,.353),ZINC)
			for h:float in [.33,1.33]:
				k.box(Z*z+Y*h,Vector3(.63,.138,.69),RUST)
	k.box(Vector3(s*.84,1.6,-101.),Vector3(3.6,5.2,6.6),CAST,F.CAST)
	k.box(Vector3(s*.84,4.29,-101.),Vector3(3.7,.26,6.75),TOWER)

func _catwalk(s:float)->void:
	k.push(Vector3(s*19.25,0.,-45.5))
	k.box(Vector3(0.,-.867,0.),Vector3(1.36,2.12,120.8),STEEL)
	k.box(Vector3(.0,-1.85,.0),Vector3(1.805,.337,120.913),RUST)
	if detail:
		for n in 60:
			k.beam(Vector3(s*.762,-.108,-60.+2.*n),Vector3(s*.762,-1.76,-58.+2.*n),.151,.177,TOWER)
	k.box(Y*.174,Vector3(.52,.35,119.5),"8b8c85",F.CAST)
	for h:float in [.56,.89,1.178]:
		k.box(Y*h,Vector3(.114,.088,119.2),ZINC if h<1. else TOWER)
	for i in 41:
		var z:float=-59.5+i*2.975
		k.box(Vector3(.0,.774,z),Vector3(.153,.96,.103),STEEL)
		if i%2==0:
			k.box(Vector3(-.078*s,.982,z),Vector3(.08,.12,.184),LAMP,F.LIT)
		if detail:
			k.box(Vector3(.0,.33,z),Vector3(.223,.104,.304),INK)
	for j in 6:
		var z:=55.6-j*21.8+(2.08 if s>0. else .0)
		k.push(Z*z)
		k.tube(O,Y*8.2,.131,ZINC,7,0,false,.083)
		k.box(Y*.745,Vector3(.416,1.49,.404),STEEL)
		k.box(Y*1.206,Vector3(.448,.359,.459),BRASS,F.CAUTION)
		k.beam(Y*8.14,Vector3(-2.98*s,9.15,0.),.119,.119,ZINC)
		k.beam(Y*7.37,Vector3(-2.07*s,8.84,0.),.065,.081,ZINC)
		k.box(Vector3(-3.438*s,9.16,0.),Vector3(1.29,.21,.51),INK)
		k.face(Vector3(-3.438*s,9.04,0.),X*1.14,Z*.41,LAMP,F.LIT)
		k.halo(Vector3(-3.438*s,9.,0.),LAMP,1.1)
		if detail:k.box(Vector3(.0,4.4,0.),Vector3(.283,.134,.28),ZINC)
		if s<0. and (j==1 or j==3):k.tube(Y*8.2,Y*9.46,.052,ZINC,5)
		k.pop()
	k.pop()

# The winch drum and the brake station face the near lane. No ropes cross
# the pavement, even with the recovery sling paid out.
const HEAD:=Vector3(-2.72,9.06,7.33)
const DRUM:=Vector3(-2.689,1.88,0.)
const DROP:=.60
const SPOOL_RADIUS:=.54
const CONTROLS:=[-2.65,.6]

# A pair of reeved falls pays out twice the vertical displacement.
# The coloured inspection marks turn with the cable as both operators pull.
func _drum()->void:
	k.tube(-X,X,.53,STEEL,16,F.INOX)
	var turns:=20 if detail else 10
	for j in turns+1:
		var p:=X*(-.905+j*1.76/turns)
		k.tube(p,p+X*.031,SPOOL_RADIUS,INK,16,0,false)
	for s:float in SIDES:
		var p:=X*s*.95
		var edge:=p+X*s*.144
		k.tube(p,edge,.697,OCHRE,16,F.ENAMEL)
		k.tube(edge,edge+X*s*.058,.227,STEEL,10,F.INOX)
		var radial:=Y*.64
		k.beam(p+radial,edge+radial,.127,.128,PEARL)
		if not detail:continue
		for i in 8:
			var r:=Z.rotated(X,i*TAU/8.)
			k.face(edge+X*s*.003+r*.537,r*.153,X.cross(r)*s*.099,INK,F.GRILLE)
			k.face(edge+X*s*.062+r*.168,r*.044,X.cross(r)*s*.044,PEARL,F.INOX)
	# Inspection paint on the last two turns makes motion visible from either side.
	for z:float in SIDES:
		k.face(Vector3(-.508,.0,.544*z),X*.189*z,Y*.099,PEARL)
		k.face(Vector3(.324,.0,.544*z),X*.271*z,Y*.099,FLAME)

func _engine_panel(s:float)->void:
	# Door, mirror arms, visors and the folded cab step.
	k.face(Vector3(s*3.086,2.036,1.269),X*1.58,Y*.036,STEEL)
	k.face(Vector3(s*3.36,2.418,1.272),X*.049,Y*.835,BRASS)
	k.face(Vector3(s*3.353,2.419,1.274),X*.017,Y*.834,INK)
	for x:float in [2.355,3.847]:
		k.face(Vector3(s*x,1.558,1.33),X*.019,Y*.717,STEEL)
	k.box(Vector3(s*3.124,2.819,1.285),Vector3(1.664,.038,.125),INK)
	k.box(Vector3(s*2.502,1.838,1.349),Vector3(.228,.062,.06),STEEL)
	k.face(Vector3(s*2.498,1.851,1.381),X*.195,Y*.02,PEARL,F.INOX)
	k.beam(Vector3(3.75*s,2.298,1.25),Vector3(3.915*s,2.214,1.322),.052,.033,STEEL)
	k.face(Vector3(3.928*s,2.344,1.39),X*.129,Y*.242,ZINC,F.GLASS)
	k.box(Vector3(2.292*s,.817,1.296),Vector3(.67,.079,.184),STEEL)
	k.face(Vector3(2.293*s,.823,1.392),X*.614,Y*.038,PEARL,F.INOX)
	for i in 6:
		k.face(Vector3(1.773*s,1.707+i*.154,1.199),X*.19,Y*.066,INK,F.GRILLE)
	for x:float in [-3.923,1.944]:
		k.cylinder(Vector3(s*x,.32,1.182),.198,.107,ZINC,8,F.INOX)

func _loom(x:float)->void:
	# Guarded hydraulic return lines end behind the control box.
	for i in 2:
		var a:=Vector3(x-.284+i*.077,1.554,1.249)
		var b:=a+Vector3(.0,.13+i*.029,-.041)
		var c:=b+Vector3(.0,.073,-.285)
		var d:=c+Vector3(.0,-.174,-.273)
		k.tube(a,b,.023,TYRE,6,0,false)
		k.tube(b,c,.023,TYRE,6,0,false)
		k.tube(c,d,.023,TYRE,6,0,false)
		k.tube(a,a+Y*.075,.037,ZINC,6,F.INOX)


func _crane()->void:
	_line(.0,.0,8.4,2.63,"202629",.034)
	k.box(Y*.696,Vector3(8.48,.693,2.256),INK,F.GRILLE)
	k.box(Y*1.05,Vector3(8.5,.296,2.723),BRASS,F.ENAMEL)
	k.push(O,PI*.5)
	for z:float in [-3.27,-1.971,1.361,3.27]:_axle(z,1.374,.569)
	k.pop()
	# Cab and the projecting front guard.
	k.box(Vector3(3.101,1.588,.0),Vector3(2.29,.824,2.644),BRASS,F.ENAMEL,.096 if detail else .0)
	k.box(Vector3(2.948,2.401,.0),Vector3(1.97,.965,2.526),GLASS,F.GLASS)
	k.box(Vector3(2.949,2.933,.0),Vector3(2.28,.186,2.72),BRASS,F.ENAMEL)
	k.face(Vector3(4.248,1.51,0.),-Z*1.66,Y*.66,INK,F.GRILLE)
	k.box(Vector3(4.234,.864,.0),Vector3(.141,.277,2.694),STEEL)
	k.box(Vector3(1.772,2.042,.0),Vector3(.27,1.772,2.392),OCHRE,F.RIB)
	for s:float in SIDES:
		k.push(O,PI if s<.0 else .0)
		var side:=s*3.06
		k.beam(Vector3(3.938*s,2.004,1.237),Vector3(3.898*s,2.854,1.237),.12,.113,BRASS)
		k.face(Vector3(side,1.489,1.326),X*2.,Y*.42,INK)
		k.text("B07",Vector3(side,1.492,1.338),.238,PEARL,.573)
		for m:float in SIDES:
			k.face(Vector3(side+m*.512,1.49,1.333),X*.176,Y*.273+X*.129,BRASS)
			k.face(Vector3(side+m*.722,1.49,1.333),X*.087,Y*.273+X*.129,BRASS)
		if detail:_engine_panel(s)
		k.box(Vector3(2.126*s,2.399,1.237),Vector3(.37,1.,.119),BRASS)
		k.box(Vector3(3.923*s,2.344,1.323),Vector3(.179,.303,.128),INK)
		k.box(Vector3(3.008*s,3.096,.78),Vector3(.595,.158,.382),BRASS,F.LIT)
		k.halo(Vector3(2.992*s,3.13,.78),BRASS,.655)
		k.box(Vector3(4.269*s,1.462,1.036),Vector3(.04,.251,.412),LAMP,F.LIT)
		k.face(Vector3(0.,1.074,1.365),X*8.34,Y*.167,"f9c330",F.CAUTION)
		k.box(Vector3(-4.237*s,1.381,1.031),Vector3(.076,.18,.454),SIGNAL,F.LIT)
		for x:float in [-3.923,1.944]:
			k.cylinder(Vector3(s*x,.743,1.182),.178,1.326,STEEL,6)
			k.cylinder(Vector3(s*x,.088,1.182),.222,.175,INK,6)
			k.cylinder(Vector3(s*x,1.3,1.182),.202,.32,BRASS,6)
		k.pop()
	# Twin flanges, grooved barrel, fairlead and lock.
	for s:float in SIDES:
		var p:=DRUM+X*s*.95
		k.box(p-Y*.292,Vector3(.21,.848,1.197),BRASS)
		k.beam(p-Y*.69+Z*.81,p+Y*.067,.156,.133,STEEL)
		k.box(p+Z*.99-Y*.397,Vector3(.262,.656,.239),BRASS)
	k.tube(Vector3(-3.679,1.809,.982),Vector3(-1.65,1.809,.982),.079,ZINC,8,F.INOX)
	k.tube(DRUM+Y*.508,Vector3(.0,2.537,-.676),.046,INK,5,0,false)
	k.box(Vector3(-2.679,1.398,-1.222),Vector3(2.69,.426,.267),OCHRE)
	k.text("起吊限重",Vector3(-2.769,1.413,-1.362),.246,INK,1.68,PI)
	k.box(Vector3(-.05,1.379,0.),Vector3(2.261,.408,2.292),STEEL)
	k.cylinder(Vector3(0.,1.679,.0),1.134,.314,BRASS,12)
	k.cylinder(Vector3(0.,1.906,0.),.971,.238,INK,12,F.GRILLE)
	var heel:=Vector3(.0,2.443,.053)
	k.tube(heel-X*.824,heel+X*.824,.643,OCHRE,10)
	var arm:=(HEAD-heel).normalized()
	var cross_axis:=arm.cross(Y).normalized()
	var spine:=cross_axis.cross(arm)
	k.beam(heel,heel.lerp(HEAD,.61),.976,.865,BRASS,F.ENAMEL)
	k.beam(heel.lerp(HEAD,.6),HEAD,.666,.562,STEEL)
	k.beam(heel.lerp(HEAD,.573),heel.lerp(HEAD,.625),1.109,.991,OCHRE)
	k.beam(heel.lerp(HEAD,.971),HEAD,.939,.793,BRASS)
	for s:float in SIDES:
		k.beam(heel+cross_axis*.493*s,heel.lerp(HEAD,.57)+cross_axis*.493*s,.121,.267,INK)
		k.tube(heel+spine*.61+cross_axis*.233*s,HEAD+spine*.381+cross_axis*.233*s,.048,INK,6,0,false)
		var joint:=heel+cross_axis*.702*s+Z*.908-Y*.446
		k.tube(joint,joint.lerp(heel.lerp(HEAD,.412)+cross_axis*.537*s,.62),.135,BRASS,8)
		k.tube(joint,heel.lerp(HEAD,.412)+cross_axis*.537*s,.093,PEARL,8,F.INOX)
		k.tube(HEAD+X*s*.177,HEAD+X*s*.177-Y*2.289,.038,STEEL,6,0,false)
	k.tube(HEAD-X*.493,HEAD+X*.493,.452,BRASS,10)
	k.tube(HEAD-X*.51,HEAD+X*.51,.245,INK,10)
	k.box(HEAD+Y*.487,Vector3(.249,.161,.16),SIGNAL,F.LIT)
	k.halo(HEAD+Y*.48,SIGNAL,.484)
	k.layer=k.background # Keep both physical grips on the battery preset.
	for x:float in CONTROLS:
		if detail:_loom(x)
		k.push(Vector3(x,.0,1.247))
		k.box(Y*1.326,Vector3(.842,.496,.212),INK,F.ENAMEL,.046 if detail else .0)
		k.face(Vector3(.0,1.325,.112),X*.78,Y*.41,ZINC,F.ENAMEL)
		k.text("紧急制动" if x>.0 else "24 t",Vector3(-.109,1.457,.129),.105,SALT,.454)
		k.box(Vector3(-.096,1.273,.138),Vector3(.316,.162,.056),TYRE)
		k.beam(Vector3(-.089,1.217,.158),Vector3(-.089,1.363,.27),.037,.039,PEARL)
		k.box(Vector3(-.089,1.365,.27),Vector3(.215,.068,.056),FLAME,F.ENAMEL)
		k.tube(Vector3(.245,1.355,.126),Vector3(.245,1.355,.156),.072,INK,8)
		k.tube(Vector3(.245,1.355,.157),Vector3(.245,1.355,.171),.052,CYAN,8,F.LIT)
		if detail:
			for s:float in SIDES:
				k.box(Vector3(.363*s,1.341,.136),Vector3(.016,.328,.03),BRASS)
				k.box(Vector3(-.089+.112*s,1.365,.27),Vector3(.024,.081,.07),INK)
				k.face(Vector3(.315*s,1.503,.118),X*.025,Y*.025,INK)
				k.face(Vector3(.315*s,1.152,.118),X*.025,Y*.025,INK)
			k.face(Vector3(.221,1.197,.117),X*.14,Y*.043,INK)
			for b in 3:k.face(Vector3(.174+.047*b,1.197,.119),X*.028,Y*.024,BRASS if b==2 else CYAN,F.LIT)
		k.pop()
	k.layer=k.structure

func _sling()->void:
	# Local origin at the fall block. The slings cradle both axles.
	k.box(-Y*.312,Vector3(.615,.721,.457),BRASS,F.CAUTION)
	k.tube(-Y*.319-Z*.237,-Y*.319+Z*.237,.179,STEEL,8)
	k.box(-Y*.812,Vector3(3.7,.149,.329),OCHRE)
	for s:float in SIDES:
		var hook:=Vector3(s*1.546,-.798,0.)
		k.beam(-Y*.431,hook,.064,.081,INK)
		k.box(Vector3(s*1.546,-2.752,0.),Vector3(.301,.117,2.49),STEEL)
		for d:float in SIDES:
			k.beam(hook,hook+Z*d*1.183,.144,.148,OCHRE)
			k.beam(hook+Z*d*1.183,Vector3(s*1.546,-2.752,d*1.183),.098,.101,BRASS)
		if detail:
			k.box(Vector3(.0,-2.561,s*.592),Vector3(3.1,.178,.159),STEEL)
			k.tube(Vector3(-1.53,-2.522,s*.22),Vector3(1.516,-2.522,s*.22),.078,ZINC,6,F.INOX)
	k.push(-Y*2.702,-PI*.5)
	Cars.new().draw(k,"wreck",detail,false)
	k.pop()

func _toll()->void:
	k.push(Z*GATE_Z)
	for i in GATES.size():
		k.push(X*GATES[i])
		_booth(i)
		k.pop()
	# Cantilevered canopy with parallel service beams and a back gutter.
	k.box(Y*6.275,Vector3(34.84,.553,10.48),PEARL,F.RIB)
	for d:float in SIDES:
		k.push(O,.0 if d>0. else PI)
		k.box(Y*6.282+Z*5.27,Vector3(34.96,1.21,.206),TEAL,F.ENAMEL)
		k.box(Y*6.881+Z*5.317,Vector3(35.14,.121,.249),SALT)
		k.box(Y*5.81+Z*5.365,Vector3(35.06,.111,.055),BRASS)
		k.box(Y*6.02+Z*4.08,Vector3(34.26,.29,.267),STEEL)
		k.box(Y*6.299+X*17.395,Vector3(.23,1.18,10.45),DEEP)
		k.text("港北检查站",Y*6.321+Z*5.392,.704,SALT,6.04)
		k.text("单向放行",X*10.2+Y*6.31+Z*5.392,.475,SALT,3.68)
		k.text("通行检查",X*(-10.2)+Y*6.31+Z*5.392,.475,SALT,3.68)
		for i in 5:
			var x:float=-12.+i*6.
			k.box(Vector3(x,4.941,4.478),Vector3(3.79,1.41,.287),ZINC)
			k.box(Vector3(x+.681,4.941,4.584),Vector3(2.33,1.298,.214),INK)
			k.box(Vector3(x-1.14,4.941,4.581),Vector3(1.384,1.281,.211),DEEP)
			k.text("0"+str(i+1 if d>0. else 5-i),Vector3(x-1.138,4.941,4.695),.565,SALT,1.213,.0,true)
			k.box(Vector3(x,5.978,2.863),Vector3(3.452,.14,.551),STEEL)
			k.face(Vector3(x,5.902,2.863),X*3.29,Z*.414,"d9f4ef",F.LIT)
			k.halo(Vector3(x,5.815,2.86),"bdeafa",1.)
			k.face(Vector3(x,4.941,4.326),-X*3.636,Y*1.243,STEEL,F.GRILLE)
			for s:float in SIDES:
				k.box(Vector3(x+s*1.406,5.173,4.362),Vector3(.143,1.623,.195),INK)
			if detail:
				k.face(Vector3(x,4.935,4.311),-X*2.021,Y*.534,DEEP)
				k.text("0"+str(i+1 if d>0. else 5-i),Vector3(x,4.937,4.295),.346,PEARL,.948,PI)
				k.box(Vector3(x-1.68,4.086,4.483),Vector3(.251,.289,.448),PEARL)
				k.box(Vector3(x-1.68,4.086,4.716),Vector3(.19,.194,.038),INK)
				k.box(Vector3(x-1.68,4.086,4.736),Vector3(.079,.08,.022),SIGNAL,F.LIT)
		k.pop()
	if detail:
		for i in 33:k.box(Vector3(i-16.,5.97,0.),Vector3(.044,.153,9.986),ZINC)
		for i in 4:
			k.box(Vector3(-9.+6.*i,6.87,.0),Vector3(1.914,.65,1.793),ZINC,F.GRILLE)
			k.cylinder(Vector3(-9.+6.*i,7.241,.0),.718,.121,STEEL,10)
	k.pop()

func _booth(i:int)->void:
	k.box(Y*.234,Vector3(2.12,.47,6.2),CAST,F.CAST)
	k.box(Y*.918,Vector3(1.918,1.056,4.93),TEAL,F.ENAMEL)
	k.box(Y*2.145,Vector3(1.812,1.482,4.817),GLASS,F.GLASS)
	k.box(Y*3.106,Vector3(2.04,.608,5.182),PEARL,F.ENAMEL)
	k.box(Y*3.362,Vector3(2.135,.179,5.277),DEEP)
	k.box(Y*4.714,Vector3(.666,2.616,3.66),CAST,F.CAST)
	k.box(Y*1.422,Vector3(2.016,.109,4.957),PEARL)
	k.box(Y*2.829,Vector3(2.016,.115,4.96),DEEP)
	for s:float in SIDES:
		k.push(O,.0 if s>0. else PI)
		k.box(Vector3(.927,2.107,2.397),Vector3(.129,1.574,.121),PEARL)
		k.box(Vector3(.927,2.107,-2.397),Vector3(.129,1.574,.121),PEARL)
		k.box(Vector3(.918,2.107,-.217),Vector3(.082,1.558,.069),STEEL)
		k.box(Vector3(.0,1.082,2.747),Vector3(1.36,1.321,.57),STEEL,F.ENAMEL)
		k.face(Vector3(.0,.835,3.034),X*1.182,Y*.566,INK,F.GRILLE)
		k.face(Vector3(.0,1.183,3.036),X*1.362,Y*.081,BRASS,F.CAUTION)
		k.box(Vector3(.0,1.468,3.034),Vector3(1.12,.391,.094),INK,F.RUBBER)
		k.face(Vector3(-.224,1.462,3.084),X*.593,Y*.278,TEAL,F.SCAN)
		k.text("0"+str(i+1),Vector3(-.275,1.467,3.093),.133,SALT,.297,.0,true)
		if i<2 and s>0.:
			k.layer=k.background
			k.tube(Vector3(.421,1.57,3.087),Vector3(.421,1.57,3.113),.047,CYAN,8,F.LIT)
			k.box(Vector3(.253,1.411,3.091),Vector3(.147,.253,.031),ZINC)
			k.box(Vector3(.253,1.411,3.114),Vector3(.046,.161,.031),INK)
			k.box(Vector3(.253,1.424,3.161),Vector3(.093,.046,.112),FLAME)
			k.layer=k.structure
		else:
			k.face(Vector3(.287,1.441,3.088),X*.331,Y*.177,ZINC,F.GRILLE)
		k.text("远程控制" if i<2 else "值勤室",Vector3(.0,3.071,2.596),.205,DEEP,1.624)
		k.box(Vector3(.066,4.976,1.851),Vector3(.56,1.746,.069),ZINC)
		k.face(Vector3(.0,.294,3.105),X*2.12,Y*.155,BRASS,F.CAUTION)
		if detail:
			for j in 6:k.face(Vector3(-.426+.064*j,1.358,3.094),X*.034,Y*.034,CYAN,F.LIT)
			for z:float in [-1.984,.326,1.707]:
				k.box(Vector3(.939,2.116,z),Vector3(.068,1.442,.053),PEARL)
			k.face(Vector3(.964,1.076,0.),-Z*4.867,Y*.164,SALT)
			for j in 3:k.face(Vector3(.967,.774,-1.+j),-Z*.862,Y*.272,DEEP,F.GRILLE)
		k.pop()
	# Raised control arm along each downstream corner.
	var sign_x:=1. if i>1 else -1.
	k.push(Vector3(sign_x*.84,1.718,-2.733))
	k.box(-Y*.64,Vector3(.399,1.57,.594),BRASS)
	k.tube(-Z*.352,Z*.352,.201,INK,8)
	k.orient(O,Basis(Z,-sign_x*.222))
	k.box(Y*1.912,Vector3(.15,3.926,.155),PEARL)
	for j in 6:k.box(Y*(j*.626+.44),Vector3(.158,.257,.159),FLAME)
	k.pop()
	k.pop()

func _landings()->void:
	k.push(Z*13.,PI)
	for s:float in SIDES:
		k.box(Vector3(13.24*s,1.834,-.46),Vector3(14.52,3.71,2.264),"838987",F.CAST)
		k.box(Vector3(13.24*s,3.734,-.46),Vector3(14.61,.32,2.422),PEARL)
		k.box(Vector3(5.929*s,4.142,-.213),Vector3(1.858,8.36,1.596),DEEP,F.RIB)
		k.box(Vector3(6.04*s,8.479,-.12),Vector3(2.408,.707,2.043),STEEL)
		k.box(Vector3(5.822*s,4.723,.617),Vector3(1.292,.927,.112),INK)
		k.text("B07",Vector3(5.822*s,4.728,.684),.382,PEARL,1.081)
		k.box(Vector3(5.436*s,3.209,.627),Vector3(.255,.874,.11),CYAN,F.LIT)
		k.halo(Vector3(5.436*s,3.194,.737),CYAN,.729)
		k.box(Vector3(5.98*s,1.17,.616),Vector3(1.54,.468,.095),BRASS,F.CAUTION)
		for i in 4:
			k.box(Vector3((7.86+i*3.5)*s,1.946,.74),Vector3(.61,3.88,.378),CAST,F.CAST)
		k.box(Vector3(14.71*s,4.76,-.069),Vector3(11.,1.942,.436),ZINC,F.GRILLE)
	k.box(Vector3(.0,6.682,.0),Vector3(10.14,2.166,.909),DEEP,F.RIB)
	k.box(Vector3(.0,5.838,.473),Vector3(10.13,.441,.173),"dedfd3")
	for i in 12:
		k.face(Vector3(-4.612+.834*i,5.837,.565),X*.45,Y*.444+X*.231,"d14530")
	k.box(Vector3(.0,7.376,.537),Vector3(14.,1.206,.379),DEEP)
	k.text("沿   江",Vector3(.0,7.418,.752),.792,SALT,3.88)
	k.box(Vector3(.0,7.99,.0),Vector3(14.3,.13,1.67),PEARL)
	k.box(Vector3(.0,.743,-1.028),Vector3(10.15,1.487,.417),ZINC,F.ROLLER)
	k.box(Vector3(.0,1.49,-1.028),Vector3(10.24,.16,.5),BRASS,F.CAUTION)
	k.pop()
	# The tarmac gives way to the smaller street through the district.
	k.push(Vector3(-6.,.0,-103.))
	for i in 16:
		_line(-11.7+i*2.,-2.384,.907,2.17,"c7c4b9")
	for i in 5:_line(.0,-6.-i*6.,.139,3.,PEARL)
	k.push(Vector3(-8.,0.,-.754))
	_divider(9.706)
	k.pop()
	k.push(Vector3(14.,0.,-.754))
	_divider(21.596)
	k.pop()
	for s:float in SIDES:
		k.box(Vector3(3.092*s,.621,-.759),Vector3(.38,1.258,.41),TEAL)
		k.box(Vector3(3.092*s,1.252,-.759),Vector3(.392,.129,.439),CYAN,F.LIT)
		k.halo(Vector3(3.092*s,1.29,-.76),CYAN,.474)
		k.box(Vector3(4.988*s,3.627,-2.561),Vector3(.269,7.271,.265),STEEL)
		k.beam(Vector3(4.988*s,4.87,-2.561),Vector3(3.318*s,6.57,-2.561),.169,.169,STEEL)
		k.box(Vector3(4.988*s,1.,-2.561),Vector3(.59,2.,.613),BRASS,F.CAUTION)
	k.box(Vector3(.0,6.913,-2.561),Vector3(10.34,.822,.515),STEEL)
	k.box(Vector3(.0,6.893,-2.121),Vector3(6.413,1.922,.218),PEARL)
	k.box(Vector3(.0,6.893,-1.992),Vector3(6.252,1.781,.092),TEAL)
	k.text("北  港",Vector3(-.626,6.933,-1.937),.976,SALT,2.79)
	k.face(Vector3(1.926,6.881,-1.938),X*.184,Y*.993,SALT)
	for s:float in SIDES:k.face(Vector3(1.926+.205*s,7.149,-1.936),X*.225,Y*.534-X*(.453*s),SALT)
	k.pop()
	k.layer=k.background
	k.box(Vector3(.0,-5.45,51.),Vector3(148.,10.87,74.),CAST,F.CAST)
	k.box(Vector3(.0,-5.45,-163.),Vector3(176.,10.85,112.),CAST,F.CAST)
	# A small control tower and hangars on the far runway apron.
	k.box(Vector3(-9.,7.,68.),Vector3(62.,14.,24.),ZINC,F.RIB)
	k.box(Vector3(-9.,13.715,68.),Vector3(63.,1.33,26.),PEARL)
	k.box(Vector3(-9.,9.5,55.828),Vector3(61.,2.6,.27),GLASS,F.GLASS)
	k.box(Vector3(25.,14.,77.),Vector3(5.,28.,6.),PEARL,F.CAST)
	k.box(Vector3(25.,26.,77.),Vector3(11.43,2.,10.1),DEEP)
	k.box(Vector3(25.,29.,77.),Vector3(12.96,4.11,11.),GLASS,F.GLASS)
	k.box(Vector3(25.,31.6,77.),Vector3(14.,1.31,12.),PEARL)
	k.cylinder(Vector3(25.,34.,77.),.139,7.,INK,5)
	k.cylinder(Vector3(25.,37.76,77.),.255,.59,SIGNAL,5,F.LIT)
	for j in 6:
		_house(Vector3(-15.4,.0,-113.9-j*8.11),PI*.5,j)
		_house(Vector3(3.8,.0,-113.9-j*8.11),-PI*.5,7-j)
	for j in 4:_house(Vector3(-8.+j*8.11,.0,-167.),0.,j+1)
	for j in 2:_house(Vector3(13.49+8.11*j,.0,-113.9),.0,2+j)
	# Shaded stalls on first light, linked by narrow strings of pennants.
	for i in 3:
		var z:=-114.56-i*11.
		k.beam(Vector3(-10.,5.3,z),Vector3(-5.8,4.62,z),.043,.04,INK)
		k.beam(Vector3(-5.8,4.62,z),Vector3(-1.,5.3,z),.043,.04,INK)
		for j in 16:
			var p:=Vector3(-10.+j*.542,4.656+absf(j-7.5)*.086,z)
			k.tri(p,p+X*.17-Y*.46+Z*.076,p+X*.36,[SALT,TEAL,BRASS,FLAME][j%4],F.LEAF)
	k.layer=k.structure

func _house(p:Vector3,yaw:float,i:int)->void:
	k.push(p,yaw)
	var levels:int=[3,2,4,3,3,4,2,3][i]
	var h:=levels*3.31
	var color:String=["d6a072","d9cec0","d4c2a4","b4bda5","d48e76"][i%5]
	k.box(Y*h*.5,Vector3(8.07,h,10.),color,F.CAST)
	k.box(Y*h,Vector3(8.31,.312,10.47),PEARL)
	for s:float in SIDES:
		k.face(Vector3(0.,h+.687,s*2.72),X*8.5,Y*(1.517*s)-Z*5.489,"b25335",F.RIB)
		k.box(Vector3(s*3.78,h*.51,5.063),Vector3(.387,h,.273),PEARL,F.CAST)
	if i==0 or i==7:
		var outward:float=-1. if i==0 else 1.
		k.push(X*4.043*outward,outward*PI*.5)
		k.face(Y*1.472,X*9.912,Y*2.968,"ad8465",F.CAST)
		k.box(Y*3.137,Vector3(10.112,.235,.253),PEARL)
		k.face(Y*1.46+Z*.015,X*3.89,Y*2.886,DEEP,F.ROLLER)
		k.face(Y*2.484+Z*.169,X*5.67,Y*.746,TEAL)
		k.text("临时停靠" if i==0 else "北  港",Y*2.481+Z*.183,.431,PEARL,3.92)
		for sign_x:float in SIDES:
			k.box(X*sign_x*4.131+Y*1.522,Vector3(.4,3.002,.39),PEARL,F.CAST)
			for j in range(1,levels):
				var at:=Vector3(2.37*sign_x,3.31*j+1.617,.021)
				k.face(at,X*2.211,Y*2.182,PEARL)
				k.face(at+Z*.014,X*1.871,Y*1.849,GLASS,F.GLASS)
				k.face(at+Z*.021,X*.095,Y*1.896,TEAL)
				k.box(at-Y+Z*.127,Vector3(2.367,.21,.364),TEAL)
		k.pop()
	k.face(Vector3(.0,1.55,5.014),X*6.25,Y*3.12,DEEP,F.ROLLER)
	k.face(Vector3(.0,2.932,5.654),X*6.88,Y*.697-Z*1.476,TOWER if i%3 else TEAL)
	k.face(Vector3(.0,2.483,6.381),X*6.88,Y*.319,TOWER if i%3 else TEAL)
	if detail:
		for j in 6:
			k.face(Vector3(-3.12+1.157*j,2.951,5.66),X*.388,Y*.692-Z*1.471,SALT)
	for floor_id in range(1,levels):
		var y:=3.31*floor_id
		k.box(Vector3(.0,y+.152,5.383),Vector3(7.226,.219,.817),PEARL)
		for j in 3:
			k.face(Vector3(2.23*(j-1),y+1.633,5.016),X*1.42,Y*2.16,GLASS,F.GLASS)
			if detail:
				k.face(Vector3(2.23*(j-1),y+1.633,5.051),X*.087,Y*2.18,PEARL)
				for s:float in SIDES:
					k.face(Vector3(2.23*(j-1)+.812*s,y+1.633,5.097),X*.308,Y*2.16,TEAL,F.GRILLE)
		k.box(Vector3(.0,y+1.292,5.744),Vector3(7.183,.136,.149),TEAL)
		for j in (17 if detail else 9):
			k.face(Vector3(-3.51+(j*.439 if detail else j*.878),y+.747,5.741),X*.067,Y*.987,TEAL)
	k.pop()

func _harbour()->void:
	k.layer=k.background
	# The seaward strips extend under the eaves of the suspended deck.
	for s:float in SIDES:
		k.face(Vector3(175.*s,SEA,-46.),X*332.,-Z*767.,"144451",F.SEA)
		k.box(Vector3(168.*s,-7.,-53.),Vector3(66.,6.,342.),ZINC,F.CAST)
		for z:float in [14.,-107.]:
			var sign_z:float=signf(z)
			k.box(Vector3(46.61*s,.0,z),Vector3(54.447,.599,.821),PEARL)
			k.box(Vector3(46.61*s,-2.705,z),Vector3(54.399,.366,.368),RUST)
			for n in 10:
				var x:float=(21.49+5.46*n)*s
				k.box(Vector3(x,-3.804,z),Vector3(.852,7.851,.854),STEEL)
				k.box(Vector3(x,.708,z),Vector3(.433,.697,.499),BRASS)
				if detail:
					k.box(Vector3(x,1.84,z+1.96*sign_z),Vector3(5.24,3.326,.392),DEEP,F.GRILLE)
					k.box(Vector3(x+2.586,1.82,z+1.96*sign_z),Vector3(.195,3.962,.724),ZINC)
					k.box(Vector3(x+2.586,3.962,z+1.96*sign_z),Vector3(.359,.632,.421),SIGNAL,F.LIT)
		var rng:=RandomNumberGenerator.new()
		rng.seed=7283 if s>0. else 1179
		for row in 2:
			for i in 17:
				var z:float=-204.+i*18.6+rng.randf_range(-2.,3.)
				var x:float=s*(148.+row*56.+rng.randf_range(-5.,12.))
				var h:float=rng.randf_range(12.,49.)+row*14.
				if s>0. and z<-103.:h*=.31
				if s<0. and z>-23. and z<56.:h*=.39
				_highrise(Vector3(x,-6.,z),-PI*.5*s,h,rng.randf_range(10.,17.),i+row)
		k.box(Vector3(s*33.,-.017,-203.),Vector3(138.,1.,66.),STEEL)
		for i in 6:
			_highrise(Vector3(s*(12.5+17.2*i),-.47,-218.-i*2.),.0,
				(21.+45.*absf(sin(i*2.13+1.)))*(.28 if i==0 else .34 if s>0. else 1.),14.8,i+2)
		for i in 3:
			k.push(Vector3(s*110.,SEA,-22.-i*23.),-s*PI*.5)
			k.box(Vector3(.0,.665,-10.),Vector3(28.,3.9,30.),STEEL)
			for u:float in SIDES:
				k.beam(Vector3(u*4.,2.,1.),Vector3(u*4.,17.,-3.),.81,.786,RUST)
				k.beam(Vector3(u*4.,2.,-11.),Vector3(u*4.,17.,-3.),.81,.786,RUST)
				k.beam(Vector3(u*4.,17.,-3.),Vector3(u*4.,27.,-3.),.654,.62,FLAME)
				k.beam(Vector3(u*4.,27.,-3.),Vector3(u*4.,17.,18.),.181,.169,STEEL)
				k.beam(Vector3(u*4.,27.,-3.),Vector3(u*4.,17.,-21.),.197,.17,STEEL)
				k.box(Vector3(u*4.,17.,0.),Vector3(.75,1.6,43.),TOWER)
			k.box(Vector3(.0,27.,-3.),Vector3(8.98,1.,.98),FLAME)
			k.box(Vector3(.0,15.,-9.),Vector3(8.3,3.5,5.2),PEARL)
			k.box(Vector3(.0,16.,15.),Vector3(8.22,1.63,1.82),ZINC)
			if detail:
				for j in 10:
					k.box(Vector3(.0,17.,-19.+j*4.252),Vector3(9.,.38,.613),RUST)
					k.box(Vector3(-5.+(j%4)*4.,4.+floorf(j/4.)*2.7,-5.6),Vector3(3.91,2.6,9.),[TEAL,RUST,PEARL][j%3],F.RIB)
			k.pop()
	_survey_tower(Vector3(-127.,-6.,-88.))
	_ship(Vector3(-58.,SEA,-38.),.26)
	_ship(Vector3(67.,SEA,-78.),3.39)
	k.layer=k.structure

func _highrise(p:Vector3,yaw:float,h:float,w:float,i:int)->void:
	k.push(p,yaw)
	var skin:String=["335462","526977","62646b","40586d","384659"][i%5]
	var facing:String=["597888","4a5e6a","727d86","6c8b98","4e6372"][i%5]
	k.box(Y*h*.5,Vector3(w,h,13.),skin)
	if i%3==0:k.box(Y*(h+1.42),Vector3(w*.731,3.1,9.),facing)
	if i%3==1:k.box(Vector3(w*.19,h*.411,2.),Vector3(w*.799,h*.86,11.),facing)
	var dz:float=7.52 if i%3==1 else 6.526
	if i%3!=1:
		k.face(Vector3(w*.16,h*.514,dz),X*(w*.531),Y*(h*.95),facing,F.GLASS)
	for j in floori(h/3.2):
		if not detail and j%2==1:continue
		k.face(Vector3(.0,1.7+j*3.18,dz+.036),X*(w*.94),Y*.815,INK)
		if detail and (j+2*i)%4<2:
			k.face(Vector3(-.22*w+(j%3)*.23*w,1.7+j*3.18,dz+.061),X*1.814,Y*.514,LAMP,F.LIT)
	if detail:
		for d:float in SIDES:
			k.box(Vector3(w*.375*d,h*.51,dz+.064),Vector3(.291,h,.436),facing)
			k.face(Vector3((w*.5+.016)*d,h*.488,.0),-Z*d*7.329,Y*(h*.936),GLASS,F.GLASS)
	if i%4==0:
		k.box(Vector3(.0,h+4.,0.),Vector3(.241,9.,.236),STEEL)
		k.box(Vector3(.0,h+8.5,0.),Vector3(.412,.522,.437),SIGNAL,F.LIT)
	k.pop()

func _survey_tower(p:Vector3)->void:
	k.push(p)
	k.cylinder(Y*32.,3.4,67.,PEARL,8)
	k.tube(Y*48.,Y*54.,5.,STEEL,10,0,false,12.)
	k.cylinder(Y*56.,11.82,4.,DEEP,10,F.GLASS)
	k.cylinder(Y*58.5,12.31,1.16,TOWER,10)
	k.cylinder(Y*61.,5.36,4.,ZINC,8)
	k.cylinder(Y*72.,.61,22.,TOWER,7)
	k.cylinder(Y*83.4,.562,.721,SIGNAL,6,F.LIT)
	k.pop()

func _ship(p:Vector3,yaw:float)->void:
	k.push(p,yaw)
	k.box(Y*1.211,Vector3(8.11,5.6,33.3),INK)
	k.box(Y*.66,Vector3(8.243,1.34,33.4),RUST)
	k.box(Y*3.994,Vector3(8.31,.297,33.59),PEARL)
	for s:float in SIDES:
		var bow:=Vector3(.0,4.107,23.1)
		var low:=Vector3(.0,-.277,21.01)
		var a:=Vector3(4.062*s,4.107,16.633)
		var b:=Vector3(4.062*s,-.277,16.633)
		if s>0.:
			_panel(a,bow,low,b,STEEL)
			k.tri(a,Vector3(.0,4.107,16.633),bow,ZINC)
		else:
			_panel(bow,a,b,low,STEEL)
			k.tri(a,bow,Vector3(.0,4.107,16.633),ZINC)
		k.beam(a,bow,.214,.37,PEARL)
		k.beam(a-Y*2.824,low.lerp(bow,.37),.145,1.196,RUST)
		k.face(Vector3(s*4.074,3.13,-1.369),Z*(-24.*s),Y*.143,TOWER)
		if detail:
			for m in 9:
				k.box(Vector3(s*4.013,4.672,16.-3.974*m),Vector3(.133,1.197,.148),ZINC)
				k.box(Vector3(s*3.69,5.896,14.89-2.229*m),Vector3(.151,3.411,.113),STEEL)
			k.box(Vector3(s*4.019,5.21,.0),Vector3(.123,.137,32.421),PEARL)
			k.box(Vector3(s*4.083,9.77,-11.969),Vector3(.257,.952,6.513),DEEP)
			for m in 5:
				k.box(Vector3(s*4.213,9.718,-9.317-m*1.324),Vector3(.125,1.374,.16),SALT)
				k.face(Vector3(s*3.68,7.611,-9.27-m*1.208),Z*(-.714*s),Y*.524,GLASS,F.GLASS)
			k.box(Vector3(s*2.517,11.712,-13.742),Vector3(.998,2.817,1.173),TOWER)
			k.box(Vector3(s*2.517,13.167,-13.742),Vector3(1.036,.283,1.21),INK)
		for j in 5:
			k.box(Vector3(1.948*s,5.66,-4.71+j*4.55),Vector3(3.75,3.13,4.49),
				[TEAL,RUST,ZINC,BRASS][(j+int(s)+1)%4],F.GRILLE)
	k.box(Vector3(.0,6.272,-11.672),Vector3(7.33,5.726,6.466),PEARL)
	k.box(Vector3(.0,9.728,-11.9),Vector3(8.29,1.384,7.176),GLASS,F.GLASS)
	k.box(Vector3(.0,10.646,-11.9),Vector3(8.728,.529,7.628),SALT)
	k.box(Vector3(.0,13.361,-11.9),Vector3(.297,6.114,.281),ZINC)
	k.box(Vector3(.0,14.664,-11.9),Vector3(4.71,.234,.46),ZINC)
	k.box(Vector3(.0,16.422,-11.9),Vector3(.28,.347,.271),SIGNAL,F.LIT)
	k.pop()

var _rescue:Transfer
var _load:MeshInstance3D
var _spool:MeshInstance3D
var _jet:MeshInstance3D
var _closed:MeshInstance3D
var _open:MeshInstance3D
var _wind:Array[MeshInstance3D]=[]
var _release:=-1.
var _time:=.0

# Each motion is one rigid batch. All share the field clock so that a
# quality change or retry cannot leave a separate simulation running.
func _part(root:Node3D,paint:Material,label:String,draw:Callable,shadow:=false)->MeshInstance3D:
	k=Kit.new()
	k.layer=k.background
	draw.call()
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=k.background.mesh()
	node.material_override=paint
	node.layers=2|16
	if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	k=null
	return node

func animate(root:Node3D,_layout:Dictionary,paint:Material,tier:int)->void:
	detail=tier>0
	_load=_part(root,paint,"Recovery",_sling,tier>1)
	_spool=_part(root,paint,"Winch",_drum,tier>1)
	_spool.position=RESCUE+DRUM
	_jet=_part(root,paint,"Approach",_aircraft)
	_closed=_part(root,paint,"Closed",_signals.bind(false))
	_open=_part(root,paint,"Through",_signals.bind(true))
	_wind.clear()
	for z:float in [-11.7,-55.3]:
		var windsock:=_part(root,paint,"Windsock",_sock)
		windsock.position=Vector3(-19.25,9.184,z)
		_wind.append(windsock)
	_rescue=Transfer.new()
	_rescue.setup(root,paint,tier)
	_time=.0
	_release=-1.
	react(0,false)
	seek(.0)

func _signals(go:bool)->void:
	k.push(Z*GATE_Z)
	for s:float in SIDES:
		k.push(O,PI if s<0. else .0)
		for i in 5:
			var p:=Vector3(-11.319+6.*i,4.941,4.703)
			if go:
				k.face(p+Y*.05,X*.174,Y*.915,CYAN,F.LIT)
				for d:float in SIDES:
					k.face(p+X*d*.236-Y*.201,X*.226,Y*.505+X*d*.52,CYAN,F.LIT)
			else:
				for d:float in SIDES:k.face(p,X*.232,Y*.869+X*d*.927,SIGNAL,F.LIT)
		k.pop()
	k.pop()

func _sock()->void:
	var p:=X*.38
	for j in 6:
		var q:=p+Vector3(.402,-.018-.031*j,0.)
		k.tube(p,q,.388-.04*j,FLAME if j%2==0 else SALT,8,0,false,.348-.04*j)
		p=q
	k.tube(O,X*.379+Y*.351,.029,STEEL,4,0,false)
	k.tube(O,X*.379-Y*.351,.029,STEEL,4,0,false)

# The approaching twinjet is angled toward the breakwater runway.
func _aircraft()->void:
	k.tube(-Z*8.,Z*7.,1.477,PEARL,10,0,false)
	k.tube(-Z*13.+Y*1.239,-Z*8.,.401,STEEL,8,0,true,1.477)
	k.tube(Z*7.,Z*9.,1.477,PEARL,10,0,false,.983)
	k.tube(Z*9.,Z*10.4,.983,PEARL,10,0,true,.243)
	k.box(Vector3(.0,.646,8.55),Vector3(1.97,.359,.541),GLASS)
	for s:float in SIDES:
		k.box(Vector3(1.414*s,.337,.0),Vector3(.087,.255,14.4),DEEP)
		var root:=Vector3(s,-.642,1.03)
		var tip:=Vector3(11.97*s,.352,-4.25)
		k.beam(root,tip,2.112,.227,PEARL)
		k.beam(root-Z*1.923,tip-Z*.549,1.076,.201,ZINC)
		k.beam(tip,tip+Y*1.1-Z*.379,.974,.17,TEAL)
		k.box(tip+Y*1.14,Vector3(.143,.165,.692),SIGNAL if s>0. else CYAN,F.LIT)
		k.beam(Vector3(s*.48,.653,-10.24),Vector3(s*4.37,1.558,-12.792),1.326,.163,PEARL)
		var engine:=Vector3(4.75*s,-1.523,.27)
		k.tube(engine-Z*1.93,engine+Z*1.43,.636,TEAL,8,0,true,.939)
		k.tube(engine+Z*1.359,engine+Z*1.557,.818,INK,8)
		k.box(engine+Y*1.14-Z*.637,Vector3(.358,.923,1.624),ZINC)
	k.beam(Vector3(.0,1.118,-9.438),Vector3(.0,5.2,-12.7),.298,2.138,TOWER)

func react(step:int,complete:bool)->void:
	if not _load:return
	if step<1 and not complete:_release=-1.
	elif _release<.0:_release=_time
	_open.visible=step>=2 or complete
	_closed.visible=not _open.visible
	_rescue.signal_changed(_open.visible,_time)

func seek(time:float)->void:
	if not _load:return
	_time=time
	_rescue.seek(time)
	var payout:=.0 if _release<.0 else smoothstep(.0,1.24,maxf(.0,time-_release))
	var sway:=sin(time*2.064)*.023+cos(time*1.11)*.013
	_load.position=RESCUE+HEAD+Vector3(sway*1.42,-1.643-DROP*payout,.041*sin(1.99*time))
	_spool.rotation.x=2.*DROP*payout/SPOOL_RADIUS
	_load.rotation=Vector3(-.022*cos(1.927*time),.061*sin(.914*time),sway)
	var t:=fposmod(time+10.42,33.2)
	_jet.position=Vector3(371.-25.*t,25.6+.756*t+.83*pow(maxf(.0,t-14.),2.),-150.+3.9*t)
	_jet.rotation=Vector3(-.042-minf(.39,maxf(.0,t-14.)*.058),-1.416,-.153+.119*sin(t*.613))
	for i in _wind.size():
		var u:=time+i*1.167
		_wind[i].rotation=Vector3(.0,-.41+.157*sin(u*3.314),.17+.157*sin(u*3.193)+.076*cos(u*7.107))
