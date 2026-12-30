## Human-scale fittings. A dented enamel mug and interrupted handover recur
## in the two surveys, despite changes to the vehicle livery and dispatch gear.
extends RefCounted
const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GRAPHITE:="19252b"
const TIN:="737f83"
const CREAM:="e2dfcc"
const WARM:="e2c6a2"
const COLD:="cdd6d8"
const DARK:="22333c"
const OIL:="151c21"
const RED:="923a32"

static func _wheel(k:K,p:Vector3,s:float,r:float,tyre:bool)->void:
	k.push(p,s*PI*.5)
	var prev:=k.layer
	if tyre:
		# Recess and rolled arch above the tyre. No wheel well below the
		# sill, where the road can be seen behind the contact patch.
		for i in 10:
			var a:=PI*(i-.5)/9.
			var radial:=Vector3(cos(a),sin(a),0.)
			var tangent:=Y.rotated(Z,a)
			k.face(radial*(r+.057),radial*.164,tangent*.199,OIL,F.RUBBER)
			k.face(radial*(r+.143)+Z*.009,radial*.027,tangent*.203,DARK)
	k.tube(-Z*.203,Z*.042,r,OIL,16,F.RUBBER)
	k.tube(Z*.041,Z*.083,r*.634,TIN,12,F.INOX)
	k.ring(Z*.085,r*.314,r*.545,GRAPHITE,14)
	k.layer=k.fine
	k.tube(Z*.079,Z*.109,r*.277,DARK,10)
	k.ring(Z*.114,.0,r*.162,TIN,10,F.INOX)
	k.ring(Z*.046,r*.756,r*.797,"273337",16,F.RUBBER)
	for i in 8:
		var a:=TAU*i*.125
		var radial:=X.rotated(Z,a)
		k.face(radial*r*.414+Z*.087,radial*r*.193,Y.rotated(Z,a)*r*.127,TIN,F.INOX)
	k.layer=prev
	k.pop()

static func transport(k:K,origin:Vector3=Vector3(-11.998,0.,-5.919))->void:
	# The same K-07 service van is parked outside the shoulder in both
	# surveys. Make the rolled roof, sloping nose and glass one closed cab.
	k.push(origin)
	var body:=k.swap("536877","c3cfcc")
	var paint:=k.swap("d18a42","22707a")
	var text:=k.swap("d2d8d1","233a46")
	var bay:=k.swap("HKL","B07-32")
	var lamp:=k.swap(WARM,COLD)
	var prev:=k.layer
	k.box(Vector3(0.,.358,0.),Vector3(1.874,.31,4.841),OIL,F.RUBBER)
	k.box(Vector3(0.,.798,-.084),Vector3(1.97,.892,5.104),body,F.ENAMEL,.121)
	k.box(Vector3(0.,1.719,-.861),Vector3(1.989,1.521,3.666),body,F.ENAMEL,.139)
	# Stations along the coachwork give the hood and windshield different
	# rake angles. Each row is half-width, height above road and fore/aft.
	var profile:=[Vector3(.934,.493,2.64),Vector3(.957,.71,2.744),
		Vector3(.957,1.122,2.697),Vector3(.927,1.277,2.599),
		Vector3(.941,1.382,2.388),Vector3(.916,1.456,2.291),
		Vector3(.876,2.175,1.689),Vector3(.889,2.28,1.509),
		Vector3(.926,2.427,1.131),Vector3(.939,2.493,.693),
		Vector3(.918,2.49,-2.483),Vector3(.915,2.377,-2.674)]
	for i in range(1,profile.size()):
		var a:Vector3=profile[i-1]
		var b:Vector3=profile[i]
		var c:=Vector3(-b.x,b.y,b.z)
		var d:=Vector3(-a.x,a.y,a.z)
		var n:Vector3=k.frame.basis*(a-d).cross(b-a).normalized()
		k.quad(k.frame*d,k.frame*a,k.frame*b,k.frame*c,n,k.shade(OIL if i==6 else body))
		if i<10:
			var sill:=Vector3(.973,1.184,.56)
			k.tri(a,sill,b,body)
			k.tri(d,c,Vector3(-sill.x,sill.y,sill.z),body)
	k.face(Vector3(0.,1.818,2.013),X*1.711,Vector3(0.,.681,-.571),"192c39",F.GLASS)
	k.face(Vector3(0.,2.105,1.779),X*1.69,Vector3(0.,.093,-.078),"384855",F.GLASS)
	k.box(Vector3(.0,.508,2.581),Vector3(1.999,.331,.448),GRAPHITE,F.RUBBER,.082)
	k.box(Vector3(.0,.531,-2.552),Vector3(1.984,.344,.44),GRAPHITE,F.RUBBER,.069)
	k.box(Vector3(.0,.93,2.711),Vector3(1.125,.43,.094),OIL,F.RUBBER,.035)
	k.face(Vector3(.0,.903,2.763),X*.967,Y*.319,"607077",F.GRILLE)
	k.face(Vector3(.0,.433,2.808),X*1.273,Y*.128,OIL,F.GRILLE)
	for end in [0.,PI]:
		k.push(Vector3.ZERO,end)
		var z:=2.819 if end==0. else 2.788
		k.box(Vector3(0.,.565,z),Vector3(.555,.186,.039),"1e3747")
		k.text("K-07",Vector3(.0,.565,z+.022),.124,CREAM,.475)
		k.pop()
	k.box(Vector3(0.,2.333,1.39),Vector3(1.318,.148,.329),OIL)
	k.box(Vector3(0.,2.443,1.384),Vector3(1.213,.079,.298),DARK)
	k.box(Vector3(0.,2.497,-.991),Vector3(1.577,.102,2.968),GRAPHITE,F.GRILLE)
	for side in [-1.,1.]:
		var s:float=side
		k.face(Vector3(s*.475,1.453,-2.703),-X*.913,Y*1.693,body,F.ENAMEL)
		k.face(Vector3(s*.46,1.718,-2.712),-X*.791,Y*.793,GRAPHITE,F.GLASS)
		k.face(Vector3(s*.475,1.122,-2.717),-X*.913,Y*.186,paint)
		k.box(Vector3(s*.856,.913,-2.692),Vector3(.141,.416,.109),RED,F.LIT)
		k.face(Vector3(s*.856,.987,-2.753),-X*.128,Y*.079,CREAM)
		k.beam(Vector3(s*.942,1.364,2.401),Vector3(s*.89,2.227,1.629),.081,.077,body)
		k.box(Vector3(s*.746,.992,2.669),Vector3(.392,.28,.167),GRAPHITE,F.RUBBER,.039)
		k.face(Vector3(s*.723,1.017,2.756),X*.264,Y*.122,lamp,F.LIT)
		k.halo(Vector3(s*.724,.997,2.813),lamp,.89)
		k.face(Vector3(s*.886,.993,2.757),X*.049,Y*.148,"e87c30",F.LIT)
		k.box(Vector3(s*.462,2.443,1.39),Vector3(.237,.111,.318),lamp,F.LIT)
		k.halo(Vector3(s*.503,2.501,1.482),lamp,.711)
		k.push(Vector3(s*.996,0.,0.),s*PI*.5)
		k.face(Vector3(.81*s,1.741,.005),X*3.341,Y*.97,body,F.ENAMEL)
		k.face(Vector3(.095*s,1.112,.011),X*4.956,Y*.194,paint)
		k.face(Vector3(.632*s,1.309,.012),X*3.819,Y*.041,paint)
		k.text(bay,Vector3(.824*s,1.811,.012),.31,text,2.449)
		k.text("K-07",Vector3(-1.412*s,1.108,.018),.106,CREAM,.41)
		k.face(Vector3(-1.293*s,1.794,-.016),X*.733,Y*.718,GRAPHITE,F.GLASS)
		var b:=Vector3(-1.654*s,1.445,-.016)
		if s>0.:k.tri(b,b+Y*.706,b-X*.553,GRAPHITE,F.GLASS)
		else:k.tri(b,b+X*.553,b+Y*.706,GRAPHITE,F.GLASS)
		k.box(Vector3(-1.917*s,1.661,.109),Vector3(.227,.312,.236),DARK,F.RUBBER,.038)
		k.box(Vector3(-1.947*s,1.533,.028),Vector3(.28,.071,.289),DARK)
		k.box(Vector3(-1.14*s,1.361,.023),Vector3(.243,.064,.058),DARK)
		k.box(Vector3(.071*s,.369,.013),Vector3(2.411,.111,.113),OIL)
		k.layer=k.fine
		for mark in [-.858,-.715,-.093,2.472]:
			k.face(Vector3(mark*s,1.647,.017),X*.022,Y*1.48,DARK,F.RUBBER)
		k.face(Vector3(1.531*s,1.485,.017),X*1.629,Y*.014,TIN)
		k.face(Vector3(-.093*s,1.405,.021),X*.055,Y*.231,OIL)
		k.box(Vector3(1.423*s,.751,.018),Vector3(2.157,.055,.041),GRAPHITE)
		k.face(Vector3(1.741*s,2.17,.017),X*.842,Y*.131,GRAPHITE,F.GRILLE)
		k.face(Vector3(1.435*s,.456,.018),X*.488,Y*.069,TIN)
		k.face(Vector3(.141*s,.429,.081),X*1.93,Y*.047,TIN,F.INOX)
		k.pop()
		for y in [.82,1.286,2.154]:
			k.box(Vector3(s*.704,y,-2.718),Vector3(.206,.068,.063),GRAPHITE)
		for x in [.674,.827]:
			k.face(Vector3(s*x,.543,2.816),X*.081,Y*.042,"bbc3c2",F.INOX)
		k.face(Vector3(s*.751,.884,2.757),X*.282,Y*.026,TIN)
		k.box(Vector3(s*.766,2.582,-.912),Vector3(.048,.058,3.276),TIN,F.INOX)
		k.layer=prev
		for front in [-1.,1.]:
			_wheel(k,Vector3(s*1.007,.424,front*1.774),s,.429,true)
	# Rain wipers, front badge, rooftop rack, aerial, rear latches and steps.
	k.layer=k.fine
	k.ring(Vector3(0.,.94,2.771),.063,.093,TIN,12,F.INOX)
	k.face(Vector3(0.,.94,2.777),X*.112+Y*.068,Y*.027,CREAM)
	k.box(Vector3(0.,.322,-2.731),Vector3(1.371,.083,.291),TIN,F.INOX)
	for s in [-1.,1.]:
		k.box(Vector3(s*.104,1.171,-2.728),Vector3(.057,.23,.053),DARK)
		k.beam(Vector3(.414*s-.219,1.493,2.301),Vector3(.414*s+.211,1.611,2.187),.025,.022,DARK)
		k.beam(Vector3(.414*s-.074,1.559,2.228),Vector3(.414*s+.35,1.659,2.146),.028,.027,OIL)
	for i in 4:k.box(Vector3(0.,2.608,-2.143+i*.824),Vector3(1.836,.044,.054),TIN)
	k.tube(Vector3(-.449,2.459,.937),Vector3(-.449,3.071,.701),.017,DARK,6)
	k.layer=prev
	k.pop()

static func forklift(k:K,p:Vector3,yaw:float)->void:
	# Electric counterbalanced truck behind the security fence. Paired
	# channels carry a lowered carriage and the pallet in the outboard bay.
	var prev:=k.layer
	var body:=k.swap("c28739","44737a")
	k.push(p,yaw)
	k.box(Vector3(0.,.468,0.),Vector3(1.569,.492,2.461),GRAPHITE,F.STEEL,.111)
	k.box(Vector3(0.,.853,-.426),Vector3(1.647,.736,1.829),body,F.ENAMEL,.137)
	k.box(Vector3(0.,1.193,-.886),Vector3(1.593,.507,.871),body,F.ENAMEL,.106)
	k.box(Vector3(0.,.932,.806),Vector3(1.191,.356,.22),DARK)
	k.box(Vector3(0.,2.422,-.014),Vector3(1.69,.157,1.949),GRAPHITE)
	k.box(Vector3(-.527,2.591,-.773),Vector3(.143,.208,.159),k.swap(WARM,COLD),F.LIT)
	k.face(Vector3(0.,.93,-1.348),-X*1.142,Y*.292,GRAPHITE,F.GRILLE)
	k.face(Vector3(0.,2.418,.968),X*1.278,Y*.082,CREAM,F.LIT)
	for side in [-1.,1.]:
		var s:float=side
		_wheel(k,Vector3(s*.779,.426,.811),s,.426,false)
		_wheel(k,Vector3(s*.779,.339,-.906),s,.339,false)
		k.beam(Vector3(.706*s,.688,.912),Vector3(.706*s,2.417,.814),.088,.099,DARK)
		k.beam(Vector3(.706*s,1.198,-.606),Vector3(.706*s,2.417,-.888),.138,.112,DARK)
		k.box(Vector3(s*.563,1.793,1.327),Vector3(.152,3.287,.247),DARK)
		k.box(Vector3(s*.324,.632,1.52),Vector3(.137,.921,.137),TIN)
		k.box(Vector3(s*.324,.188,2.146),Vector3(.162,.102,1.248),TIN,F.INOX)
		k.push(Vector3(s*.831,.942,-.494),PI*.5*s)
		k.text("063",Vector3.ZERO,.27,CREAM,.678)
		k.pop()
	k.box(Vector3(.0,3.397,1.331),Vector3(1.279,.179,.246),DARK)
	k.box(Vector3(.0,1.258,1.51),Vector3(1.46,.127,.136),body)
	k.box(Vector3(.0,.511,1.51),Vector3(1.46,.127,.136),body)
	k.layer=k.fine
	for s in [-1.,1.]:
		k.tube(Vector3(.364*s,.347,1.329),Vector3(.364*s,3.199,1.329),.074,TIN,9,F.INOX)
		k.tube(Vector3(.229*s,.477,1.364),Vector3(.229*s,3.297,1.364),.03,OIL,6,F.RUBBER)
		k.face(Vector3(s*.559,2.672,1.456),X*.138,Y*.705,body,F.CAUTION)
		k.box(Vector3(s*.412,.285,2.147),Vector3(.451,.112,1.054),"90734e")
	k.box(Vector3(0.,.78,2.147),Vector3(1.187,.902,1.077),"7c6950",F.RIB,.077)
	for x in [-.397,.397]:
		k.box(Vector3(x,.767,2.147),Vector3(.054,.971,1.098),DARK)
	k.box(Vector3(-.089,1.23,-.129),Vector3(.567,.197,.622),OIL,F.RUBBER,.071)
	k.box(Vector3(-.089,1.538,-.372),Vector3(.57,.651,.157),DARK,F.RUBBER,.057)
	k.beam(Vector3(-.094,1.063,.776),Vector3(-.094,1.591,.407),.091,.091,OIL)
	k.orient(Vector3(-.094,1.591,.407),Basis(X,-.92))
	k.ring(Vector3.ZERO,.133,.173,OIL,12)
	k.pop()
	k.layer=prev
	k.pop()

static func flask(k:K,at:Vector3)->void:
	k.push(at)
	var pore:=k.swap("628585","5a8489")
	k.cylinder(Y*.118,.058,.225,pore,10)
	k.cylinder(Y*.019,.059,.033,TIN,10)
	k.cylinder(Y*.241,.049,.032,"b7bdb0",10)
	k.cylinder(Y*.281,.057,.056,GRAPHITE,10)
	k.pop()

static func mug(k:K,at:Vector3)->void:
	k.push(at,.274)
	k.cylinder(Y*.071,.071,.14,CREAM,14)
	k.cylinder(Y*.039,.0715,.028,"2d787d",14)
	k.cylinder(Y*.145,.073,.013,DARK,14)
	k.cylinder(Y*.154,.064,.006,"68462c",14)
	k.box(Vector3(.093,.112,0),Vector3(.061,.016,.016),CREAM)
	k.box(Vector3(.095,.042,0),Vector3(.061,.018,.017),CREAM)
	k.box(Vector3(.124,.077,0),Vector3(.018,.071,.016),CREAM)
	k.pop()

static func files(k:K,at:Vector3,turn:float)->void:
	k.push(at,turn)
	k.box(Y*.016,Vector3(.336,.047,.449),k.swap("95724e","418186"),K.Finish.STEEL,.011)
	k.box(Y*.045,Vector3(.293,.019,.397),CREAM)
	k.box(Vector3(0,.057,-.169),Vector3(.122,.021,.081),TIN)
	k.face(Vector3(0.,.057,-.096),X*.223,-Z*.026,"536869")
	k.face(Vector3(-.053,.057,.018),X*.119,-Z*.141,"789499",K.Finish.GRILLE)
	k.box(Vector3(.113,.071,.018),Vector3(.017,.017,.183),DARK)
	k.pop()

static func clipboard(k:K,p:Vector3,word:String)->void:
	# The booth docket's title lives in the permanent lettering atlas.
	# Retain its underlying paper when disabling fine desk accessories.
	var prev:=k.layer
	if k.index==0 and prev==k.fine:k.layer=k.background
	k.box(p,Vector3(.425,.553,.039),k.swap("936842","486973"),F.STEEL,.013)
	k.face(p+Z*.024,X*.355,Y*.495,CREAM)
	k.text(word,p+Vector3(0,.132,.03),.055,DARK,.294)
	k.face(p+Vector3(.0,.037,.029),X*.287,Y*.022,"42606c")
	k.face(p+Vector3(-.071,-.091,.029),X*.134,Y*.181,"8b8a72",F.GRILLE)
	k.face(p+Vector3(.087,-.054,.029),X*.116,Y*.117,k.swap("a85132","627c87"))
	k.box(p+Vector3(.0,.237,.029),Vector3(.186,.082,.047),TIN)
	k.layer=prev

static func extinguish(k:K,p:Vector3)->void:
	k.push(p)
	k.box(Y*.071,Vector3(.876,.145,.484),DARK,F.STEEL,.028)
	for side in [-1.,1.]:
		var at:=Vector3(.188*side,.557,.0)
		k.cylinder(at,.148,.736,RED,10)
		k.tube(at+Y*.345,at+Y*.448,.151,RED,10,F.STEEL,true,.07)
		k.cylinder(at+Y*.476,.046,.112,TIN,8)
		k.box(at+Y*.559,Vector3(.191,.046,.037),DARK)
		k.face(at+Z*.153,X*.153,Y*.331,CREAM)
		k.face(at+Y*.094+Z*.16,X*.117,Y*.034,RED)
		k.tube(at+Vector3(-.071,.524,0.),at+Vector3(-.15,.372,.0),.022,GRAPHITE,6)
		k.tube(at+Vector3(-.15,.372,.0),at+Vector3(-.15,-.173,.0),.022,GRAPHITE,6)
	k.pop()

static func surveillance(k:K,p:Vector3,traverse:float)->void:
	k.push(p)
	k.box(Y*.013,Vector3(.228,.292,.131),TIN)
	k.box(Vector3(0.,.029,.27),Vector3(.084,.082,.54),DARK)
	k.orient(Vector3(0.,.043,.477),Basis(Y,traverse)*Basis(X,.37))
	k.box(Vector3(.0,.031,.183),Vector3(.258,.184,.461),CREAM,F.STEEL,.022)
	k.box(Vector3(.0,.127,.231),Vector3(.334,.066,.558),TIN)
	k.tube(Z*.31,Z*.461,.096,GRAPHITE,8)
	k.tube(Z*.461,Z*.475,.061,DARK,12,F.GLASS)
	k.face(Vector3(-.094,.081,.429),X*.033,Y*.032,RED,F.LIT)
	k.pop()
	k.pop()
