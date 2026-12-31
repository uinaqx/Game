## 岬湾公路 · Civil defence road above the breakwater.
## Westbound rescue traffic and the high road have independent decks.
extends "res://front/foreshore_kit.gd"
const SURVEY:=[
	# Edge curbs run past both ends of the walking surface.
	[-20.4,-68.,.8,162.,.67,"concrete","curb"],
	[30.,-68.,.68,162.,.69,"concrete","curb"],
	[-20.08,-43.5,.50,1.06,1.36,"steel","winch"],
	[-20.08,-46.5,.50,1.06,1.36,"steel","winch"],
	[-20.08,-104.5,.50,1.06,1.36,"steel","ramp"],
	[-20.08,-107.5,.50,1.06,1.36,"steel","ramp"],

	# Evacuation stop, triage tent and abandoned coach.
	[-9.,.94,2.24,.22,1.64,"steel","arms"],
	[-5.2,-2.4,5.1,1.12,1.08,"concrete","jersey"],
	[5.4,-6.8,4.6,1.83,1.14,"case","boxes"],
	[16.,-6.8,1.16,10.,2.64,"steel","tent"],
	[24.,-6.8,1.16,10.,2.64,"steel","tent"],
	[-11.2,-16.7,2.6,11.4,3.11,"steel","bus"],
	[-16.2,-12.,4.28,1.,1.11,"concrete","jersey"],
	[12.,-18.4,6.2,1.56,1.12,"case","bags"],
	[-4.2,-22.,5.4,1.6,1.08,"case","bags"],
	[24.8,-23.,4.4,2.1,2.34,"steel","genset"],

	# The old toll canopy. The outer lane is still open on foot.
	[5.8,-29.7,2.46,5.3,2.47,"steel","wreck"],
	[-14.6,-32.,4.3,2.1,2.34,"steel","genset"],
	[16.3,-34.5,2.6,6.4,3.55,"wall","booth"],
	[25.,-34.5,2.6,6.4,3.55,"wall","booth"],
	[-5.6,-38.6,6.4,.96,1.14,"concrete","jersey"],
	[11.,-43.2,5.8,1.68,1.05,"case","bags"],
	[-9.3,-47.6,4.4,1.84,1.11,"case","boxes"],
	[23.8,-49.3,5.1,.96,1.14,"concrete","jersey"],

	# Riven bridge bearings and a drive-through repair shop.
	[-14.8,-55.6,4.9,1.42,1.12,"case","bags"],
	[4.1,-56.8,5.4,.96,1.12,"concrete","jersey"],
	[-7.1,-62.,5.8,4.35,3.12,"concrete","slip"],
	[13.,-65.,1.2,10.8,4.72,"wall","bay"],
	[24.6,-65.,1.2,10.8,4.72,"wall","bay"],
	[18.8,-67.8,3.8,1.5,1.08,"case","boxes"],
	[-16.4,-71.6,2.46,5.3,2.47,"steel","wreck"],
	[5.3,-71.,6.4,1.24,1.08,"case","bags"],
	[-6.9,-78.,4.8,1.,1.12,"concrete","jersey"],
	[20.4,-80.,4.4,2.1,2.34,"steel","genset"],

	# Embankment breach and the bridgehead.
	[8.9,-86.,2.6,11.4,3.11,"steel","bus"],
	[-15.3,-88.2,4.1,1.8,1.14,"case","boxes"],
	[22.3,-93.,6.3,1.78,1.07,"case","bags"],
	[-5.4,-96.,6.2,1.46,1.07,"case","bags"],
	[13.3,-101.,5.8,4.35,3.12,"concrete","slip"],
	[3.9,-104.4,4.85,1.0,1.13,"concrete","jersey"],
	[-10.4,-109.,4.4,2.1,2.34,"steel","genset"],
	[24.5,-109.3,4.52,1.8,1.14,"case","boxes"],

	# Rally point in front of the headland gallery.
	[-15.2,-118.,6.2,1.32,1.09,"case","bags"],
	[6.1,-119.5,2.46,5.3,2.47,"steel","wreck"],
	[-5.7,-124.,4.1,1.6,1.12,"case","boxes"],
	[16.,-126.,1.16,10.,2.64,"steel","tent"],
	[24.,-126.,1.16,10.,2.64,"steel","tent"],
	[-13.2,-131.,2.6,6.4,3.55,"wall","booth"],
	[6.1,-134.,6.5,1.,1.11,"concrete","jersey"],
	[-4.5,-138.,4.7,.98,1.1,"concrete","jersey"],
	[19.,-140.,5.8,1.5,1.11,"case","bags"],
	[.0,-146.92,2.41,2.98,1.94,"steel","command"]
]

static func plan()->Dictionary:
	var blocks:=[]
	for r in SURVEY:
		blocks.append({"rect":Rect2(r[0]-r[2]*.5,r[1]-r[3]*.5,r[2],r[3]),"h":r[4],"type":r[5]})
	return {
		"name":"岬湾公路","operation":true,"site":21,
		"bounds":Rect2(-30.,-148.,60.,160.),"walk_bounds":Rect2(-20.8,-148.,50.8,160.),
		"slab":Rect2(-20.8,-222.,62.,282.),
		"spawn":Vector3(0.,0.,4.),"exit":Vector3(0.,0.,-144.),"gate_x":0.,
		"blocks":blocks,
		"fires":[Vector4(5.8,1.24,-28.,.68),Vector4(-16.5,1.26,-70.,.57),Vector4(6.1,1.2,-117.8,.73),
			Vector4(-39.,.65,-58.,1.4),Vector4(59.,12.,-48.,1.85),Vector4(66.,15.,-142.,2.16),
			Vector4(20.,18.,-188.,2.2),Vector4(-117.,-2.1,-196.,1.82)],
		"fenders":[AABB(Vector3(15.,2.64,-11.8),Vector3(10.,.33,10.)),
			AABB(Vector3(15.,2.64,-131.),Vector3(10.,.33,10.)),
			AABB(Vector3(11.,3.55,-39.),Vector3(18.,.68,9.)),
			AABB(Vector3(11.6,4.72,-71.3),Vector3(14.4,.64,12.6))],
		"groups":[
			[Vector3(8.,0.,-15.3),Vector3(-15.6,0.,-18.2),Vector3(-5.6,0.,-24.),Vector3(17.4,0.,-21.1),Vector3(3.2,0.,-30.5)],
			[Vector3(-5.7,0.,-40.3),Vector3(18.8,0.,-36.5),Vector3(8.5,0.,-45.),Vector3(-12.5,0.,-50.6),Vector3(2.9,0.,-59.)],
			[Vector3(14.8,0.,-63.),Vector3(-11.4,0.,-65.6),Vector3(1.85,0.,-73.3),Vector3(-4.8,0.,-80.1),Vector3(21.8,0.,-76.),Vector3(-17.,0.,-84.1)],
			[Vector3(-9.8,0.,-90.),Vector3(17.,0.,-93.),Vector3(-1.8,0.,-98.3),Vector3(5.4,0.,-106.5),Vector3(-12.7,0.,-112.4)],
			[Vector3(-14.4,0.,-120.2),Vector3(10.8,0.,-116.),Vector3(-3.5,0.,-126.5),Vector3(17.8,0.,-134.),Vector3(4.2,0.,-137.)]
		],"snipers":[12,18],
		# Side teams occupy real sightlines from the loading screen onward.
		# Keep older save bit positions stable by appending these separately.
		"flank_posts":[
			[0,"sentry",Vector3(-1.8,0,-17.)],[0,"smg",Vector3(25.,0,-14.3)],
			[1,"sentry",Vector3(-16.8,0,-37.)],[1,"grenadier",Vector3(16.,0,-48.)],
			[2,"smg",Vector3(18.,0,-57.5)],[2,"sentry",Vector3(9.2,0,-72.8)],
			[3,"gunner",Vector3(-1.9,0,-92.)],[4,"sentry",Vector3(12.4,0,-129.)]
		],
		"stations":[[Vector3(-18.8,0.,-43.5),Vector3(-18.8,0.,-46.5)],
			[Vector3(-18.8,0.,-104.5),Vector3(-18.8,0.,-107.5)]],
		"handles":[[Vector3(-19.68,1.29,-43.5),Vector3(-19.68,1.29,-46.5)],
			[Vector3(-19.68,1.29,-104.5),Vector3(-19.68,1.29,-107.5)]],
		"ground":"666861","sky":"415864","horizon":"d4c6b5","sun":"ffe6cb",
		"sun_dir":Vector3(-.43,.315,-.85).normalized(),"fog":.0052,"wet":true,"weather":"clear"
	}

const Props=preload("res://front/foreshore_props.gd")
const Coast=preload("res://front/foreshore_coast.gd")
const DRAG:=2.65
const LOWER:=2.6
const AXLES:=[-108.,-115.]
var _field:Node3D
var _clock:=0.
var _start:=[-1.,-1.]
var _car:MeshInstance3D
var _lines:MeshInstance3D
var _lever:MeshInstance3D
var _drums:MeshInstance3D
var _leaves:Array[MeshInstance3D]=[]
var _go:Array[MeshInstance3D]=[]
var _sea:Coast

func build(kit:Kit,layout:Dictionary)->void:
	set_kit(kit)
	var props:=Props.new()
	props.set_kit(kit)
	props.highway()
	for i in SURVEY.size():
		var r:Array=SURVEY[i]
		k.rng.seed=7503+i*73
		k.layer=k.structure
		k.push(Vector3(r[0],0.,r[1]))
		match r[6]:
			"winch","ramp":_terminal(r[6]=="winch",i%2==0)
			_:props.cover(r)
		k.pop()
	for i in 2:
		var middle:Vector3=layout.stations[i][0]-Z*1.5
		k.push(Vector3(-20.4,0.,middle.z),PI*.5)
		k.box(Y*1.07,Vector3(1.68,.52,.26),SHALE,F.ENAMEL,.046)
		k.face(Y*1.18+Z*.143,X*1.5,Y*.23,GREEN,F.PAINT)
		k.text("远程控制" if i==0 else "注意升降",Y*1.18+Z*.151,.17,CHALK)
		k.face(Y*.975+Z*.143,X*1.5,Y*.056,BEACON,F.LIT)
		k.box(Y*.79,Vector3(.18,.36,.21),STEEL)
		k.pop()
	_command_post()
	Coast.new().build(kit)
	k.layer=k.structure
	k=null

func _command_post()->void:
	# The van waits beyond the end kerb, rear cargo hatch toward the
	# walkway. The terminal case sticks out just inside reach.
	k.layer=k.background
	var van=preload("res://front/motor_coach.gd").new()
	van.number=11
	van.shell="52625c";van.belt="dfac68";van.ink="233831"
	k.push(Vector3(0.,0.,-150.55))
	van.parked(k,false)
	k.push(Vector3(.0,1.29,2.997))
	for s in SIDES:
		k.box(Vector3(s*.925,.39,.303),Vector3(.093,1.422,.649),CEMENT,F.INOX)
		k.tube(Vector3(s*.87,.315,.34),Vector3(s*.87,1.274,1.35),.044,INK,8)
		k.box(Vector3(s*.925,.813,.697),Vector3(.083,.112,.26),OPEN,F.LIT)
	k.box(Vector3(.0,.349,.058),Vector3(1.871,1.542,.081),INK,F.RUBBER)
	k.box(Vector3(.0,1.184,.73),Vector3(2.072,.123,1.45),GREEN,F.RIB,.044)
	k.box(Vector3(.0,1.117,1.398),Vector3(1.42,.04,.052),LAMP,F.LIT)
	k.box(Vector3(.0,-.28,1.047),Vector3(1.891,.107,2.05),STEEL,F.RIB,.028)
	for s in SIDES:
		k.box(Vector3(s*.633,.017,.37),Vector3(.41,.583,.525),SHALE,F.GRILLE,.052)
		for i in 4:k.box(Vector3(s*.633,.212-.117*i,.641),Vector3(.285,.068,.033),INK,F.RUBBER)
		k.box(Vector3(s*.633,.206,.662),Vector3(.127,.034,.012),OPEN,F.LIT)
	k.orient(Vector3(0.,.023,1.522),Basis(X,-.44))
	k.box(O,Vector3(1.182,.804,.127),SHALE,F.RUBBER,.048)
	k.box(Z*.07,Vector3(1.023,.691,.038),INK,F.GLASS)
	for j in 9:
		k.box(Z*.092+Y*(j-4)*.068,Vector3(.969,.005,.006),"3e6766")
	for i in 3:
		k.box(Vector3(-.4,.251-i*.163,.096),Vector3(.074,.096,.009),CEMENT,F.ENAMEL)
		k.box(Vector3(.41,.225-i*.177,.096),Vector3(.052,.142,.014),CEMENT)
	for i in 6:
		var u:=float(i)*.107
		k.beam(Vector3(sin(i*1.3)*.112,-.308+u,.11),Vector3(sin((i+1.)*1.3)*.112,-.201+u,.11),.038,.01,"6ebc9a",F.LIT)
	k.box(Vector3(-.081,-.094,.116),Vector3(.101,.151,.016),CHALK,F.LIT)
	k.pop()
	k.box(Vector3(.0,-.186,1.841),Vector3(1.178,.113,.566),INK,F.ENAMEL,.029)
	for i in 6:
		var anchor:=Vector3(-.43+i*.17,-.132,1.968)
		k.box(anchor,Vector3(.125,.034,.096),OCHRE if i==5 else CEMENT,F.PAINT)
	k.pop()
	k.pop()
	k.layer=k.structure

func _terminal(winch:bool,first:bool)->void:
	# The hand controls have to survive battery mode's small-tube filter.
	if not rich:k.layer=k.background
	k.push(O,PI*.5)
	k.box(Y*.65,Vector3(1.,1.3,.46),SHALE,F.ENAMEL,.043)
	k.box(Y*1.04,Vector3(1.052,.68,.455),OCHRE,F.ENAMEL,.075)
	k.face(Y*.37+Z*.236,X*.74,Y*.47,STEEL,F.GRILLE)
	k.face(Y*1.08+Z*.235,X*.74,Y*.53,INK,F.RUBBER)
	k.text("01" if first else "02",Vector3(-.249,.941,.247),.093,SALT)
	k.face(Vector3(.121,.949,.246),X*.309,Y*.054,LAMP,F.LIT)
	for s:float in SIDES:
		k.box(Vector3(s*.432,1.077,.244),Vector3(.057,.531,.035),SALT)
		if winch:
			k.tube(Vector3(s*.26,1.,.251),Vector3(s*.26,1.,.322),.061,STEEL,8)
		else:
			k.face(Vector3(.253*s,1.211,.251),X*.089,Y*.123,BEACON,F.LIT)
	if winch:
		for side:float in SIDES:
			k.tube(Vector3(side*.32,.86,-.414),Vector3(side*.32,.86,-.223),.119,INK,8)
	else:
		k.tube(Vector3(0,1.29,.24),Vector3(0,1.29,.328),.144,STEEL,16)
		k.tube(Vector3(0,1.29,.33),Vector3(0,1.29,.4),.102,RED,16,F.ENAMEL)
		k.ring(Vector3(0,1.29,.402),.067,.079,LAMP,16,F.LIT)
	k.halo(Vector3(.123,.958,.303),LAMP,.265)
	k.pop()
	k.layer=k.structure

# A utility pickup is lashed to the two capstans at its axles.
func _pickup()->void:
	k.face(Y*.018,X*1.87,-Z*4.44,"2c2d2a",F.RUBBER)
	k.box(Y*.42,Vector3(1.45,.32,4.41),RUBBER)
	k.box(Y*.82,Vector3(1.8,.65,4.5),"823629",F.ENAMEL,.085)
	k.box(Vector3(0,1.435,.41),Vector3(1.701,.829,1.959),INK,F.GLASS,.068)
	k.box(Vector3(0,1.827,.402),Vector3(1.795,.109,2.086),RED,F.ENAMEL,.054)
	k.box(Vector3(0,1.14,-1.36),Vector3(1.55,.06,1.72),SHALE,F.RIB)
	k.box(Vector3(.0,1.257,-2.177),Vector3(1.67,.382,.104),RED,F.ENAMEL)
	k.box(Vector3(.0,.979,-2.263),Vector3(.782,.137,.046),INK)
	k.face(Vector3(.0,.876,-2.281),-X*.409,Y*.165,CEMENT,F.PAINT)
	k.box(Vector3(.0,1.03,2.289),Vector3(.56,.078,.057),STEEL)
	if rich:
		for i in 3:
			k.push(Vector3(.31-i*.34,1.232,-.93-i*.379),.91*i)
			k.box(O,Vector3(.658,.208,.49),["746b50",CEMENT,INK][i],F.ENAMEL,.027)
			k.box(Y*.102,Vector3(.056,.028,.497),INK)
			k.pop()
	k.box(Vector3(0,.84,2.255),Vector3(1.,.37,.05),INK,F.GRILLE)
	k.box(Vector3(0,.58,2.25),Vector3(1.86,.195,.18),STEEL,F.INOX,.046)
	k.orient(Vector3(0,1.24,1.87),Basis(X,-.21))
	k.box(O,Vector3(1.77,.098,.891),"80382c",F.ENAMEL,.046)
	k.pop()
	for s:float in SIDES:
		k.box(Vector3(.85*s,1.239,-1.345),Vector3(.131,.308,1.789),RED,F.ENAMEL)
		k.face(Vector3(.71*s,.896,2.26),X*.292,Y*.184,CEMENT,F.GLASS)
		k.push(X*.9*s,s*PI*.5)
		for d:float in SIDES:
			k.push(Vector3(d*1.5,.394,.025))
			wheel(.394,.259,"76716a",14)
			k.pop()
		k.box(Vector3(-s*.39,.912,.0),Vector3(1.98,.518,.039),RED,F.ENAMEL)
		k.face(Vector3(-s*.072,1.073,.028),X*.176,Y*.042,INK)
		k.box(Vector3(-s*1.293,1.334,.065),Vector3(.049,.043,.245),INK)
		k.box(Vector3(-s*1.286,1.398,.17),Vector3(.109,.157,.176),SHALE,F.ENAMEL,.028)
		for j in 5:
			k.face(Vector3(-s*(1.61+.121*j),.871,.015),X*.062,Y*.187,INK)
		for depth:float in SIDES:
			k.tube(Vector3(depth*1.5,.842,-.02),Vector3(depth*1.5,.842,.105),.059,STEEL,8)
			k.ring(Vector3(depth*1.5,.842,.113),.083,.12,OCHRE,12)
		k.face(Vector3(-s*.46,.938,.023),X*1.72,Y*.135,CHALK,F.CAUTION)
		for a:float in [-.56,.1,1.366]:
			k.box(Vector3(-s*a,1.45,-.029),Vector3(.096,.73,.061),RED)
		for j in 9:
			var ray:=X.rotated(Z,j*TAU/9.)
			k.tri(Vector3(-s*.79,1.43,-.039),Vector3(-s*.79,1.43,-.039)+ray*rnd(.118,.412),Vector3(-s*.79,1.43,-.039)+ray.rotated(Z,.442)*.186,RUBBER)
		k.pop()

func _leaf()->void:
	# Origin at the top arris. The two wearing faces stop flush at y=0.
	k.box(Vector3(0.,-.13,1.75),Vector3(6.52,.26,3.5),STEEL,F.RIB)
	for s:float in SIDES:
		k.box(Vector3(s*3.17,.072,1.75),Vector3(.22,.304,3.49),OCHRE,F.CAUTION)
		k.face(Vector3(s*2.72,.012,1.75),X*.145,-Z*3.46,SALT,F.PAINT)
		k.box(Vector3(s*1.68,-.383,1.75),Vector3(.325,.325,3.456),INK)
		k.face(Vector3(s*3.29,.081,1.75),-Z*3.5*s,Y*.219,OCHRE,F.CAUTION)
	for j in 5:
		k.box(Vector3(.0,-.269,.306+.726*j),Vector3(6.44,.182,.151),SHALE)
	k.face(Vector3(0.,-.271,1.761),-X*5.971,-Z*3.419,"67563d",F.CAUTION)
	for i in 11:
		k.box(Vector3(.0,.01,.167+i*.317),Vector3(4.883,.017,.059),SHALE,F.GRILLE)
	k.tube(-X*3.46-Y*.12,X*3.46-Y*.12,.12,INK,12)

func animate(root:Node3D,layout:Dictionary,paint:Material,tier:int)->void:
	_field=root
	var machine:=Kit.new()
	machine.tier=tier
	set_kit(machine)
	k.layer=k.background
	_leaves.clear()
	_go.clear()
	_clock=0.
	_start=[-1.,-1.]
	_pickup()
	_car=fixture(root,paint,"TowPickup",Vector3(-25.,0.,-45.))
	for s:float in SIDES:
		k.push(Z*s*1.5)
		k.tube(O,-X,.031,INK,6)
		k.pop()
	_lines=fixture(root,paint,"TautLines",Vector3(-20.393,.844,-45.))
	for s:float in SIDES:
		k.push(Z*s*1.5)
		k.tube(-Z*.31,Z*.31,.146,SHALE,12,F.GRILLE)
		k.box(Y*.146,Vector3(.054,.015,.496),SALT)
		for d:float in SIDES:
			k.tube(Z*d*.249,Z*d*.305,.192,OCHRE,12)
		k.pop()
	_drums=fixture(root,paint,"Capstans",Vector3(-20.485,.883,-45.))
	for s:float in SIDES:
		k.push(Z*s*1.5)
		for d:float in SIDES:
			k.beam(Z*d*.26,Vector3(.109,.29,d*.26),.047,.05,SALT,F.INOX)
		k.tube(Vector3(.109,.29,-.28),Vector3(.109,.29,.28),.048,STRIPE,10,F.ENAMEL)
		k.pop()
	_lever=fixture(root,paint,"DoublePull",Vector3(-19.789,1.,-45.))
	for i in 2:
		_leaf()
		_leaves.append(fixture(root,paint,"Bascule%d"%i,Vector3(-25.,0.,AXLES[i])))
		var p:Vector3=layout.stations[i][0]
		for d:float in SIDES:
			k.box(Vector3(.653,.949,1.5*d-.121),Vector3(.023,.061,.334),OPEN,F.LIT)
		k.box(Vector3(.242,.975,.0),Vector3(.023,.079,1.513),OPEN,F.LIT)
		_go.append(fixture(root,paint,"Cleared%d"%i,Vector3(-20.48,0.,p.z-1.5),false))
	_sea=Coast.new()
	_sea.animate(root,paint,k)
	k=null
	seek(.0)

func react(step:int,complete:bool)->void:
	for i in 2:
		if step<=i and not complete:_start[i]=-1.
		elif _start[i]<0.:_start[i]=_clock

func seek(t:float)->void:
	_clock=t
	if not is_instance_valid(_car):return
	var winch:=t-float(_start[0]) if _start[0]>=.0 else .0
	var ramp:=t-float(_start[1]) if _start[1]>=.0 else .0
	var pull:=smoothstep(.153,DRAG,winch)
	_car.position.x=-25.+3.28*pull
	_lines.scale.x=-_car.position.x-21.355
	_lever.rotation.z=-1.98*smoothstep(.0,.37,winch)
	_drums.rotation.z=-3.28*pull/.146
	for i in 2:
		var u:=smoothstep(.12+i*.14,LOWER-i*.09,ramp)
		_leaves[i].basis=Basis(Y,PI if i==0 else .0)*Basis(X,(u-1.)*1.19)
	_go[0].visible=winch>=DRAG
	_go[1].visible=ramp>=LOWER
	_sea.seek(.0 if _field.get("reduced") else t)
