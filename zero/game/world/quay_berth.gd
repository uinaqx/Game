## Dry dock and its enclosed freight-lift counterpart.
extends "res://world/quay_works.gd"

func build(kit:K,plan:Dictionary)->void:
	_start(kit,plan)
	_drainage()
	_dock()
	k.layer=k.background
	if after:
		_enclosure(true)
		for s in [-1.,1.]:
			k.push(Vector3(s*LIFT_WALL,0.,-6.),-s*PI*.5)
			_lift_wall(s)
			k.pop()
		k.push(Vector3(-15.96,0.,-3.896),PI*.5)
		_lift_car(3.8,true)
		k.pop()
		k.push(Vector3(16.42,0.,-13.81),-PI*.5)
		_lift_car(-4.531,false)
		k.pop()
		k.push(Vector3(15.94,0.,1.914),-PI*.5)
		_lift_car(2.187,true)
		k.pop()
	else:_skyline()
	k.layer=k.structure

func _dock()->void:
	# Open water on the right, a berthed support ship to port. The hanging
	# spreader never enters the playable space.
	if not after:_harbor_water()
	_quay_edges()
	if not after:
		k.push(Vector3(-21.366,0.,-5.14),PI*.5)
		_ship()
		k.pop()
	_crane_house()
	_gantry()
	if k.arrival==11:
		for s:float in [-1.,1.]:
			k.push(Vector3(s*7.71,.0,17.628),PI)
			k.box(Vector3(.0,2.712,-1.52),Vector3(10.9,5.49,3.11),paint,F.RIB)
			_office(Vector3(.0,2.54,.125),8.64,1.81,1.69,4,true,false)
			k.box(Y*5.39,Vector3(11.068,.221,1.043),STEEL)
			k.pop()
		k.box(Vector3(.0,6.71,17.6),Vector3(26.316,2.642,1.29),STEEL,F.RIB)
		k.box(Vector3(.0,5.27,17.12),Vector3(5.317,.201,1.37),INK)
		k.face(Vector3(.0,5.164,17.113),-X*3.61,-Z*.32,LIGHT,F.LIT)
	else:_shed(Vector3(0.,0.,17.628),PI,4,2,-1.)
	k.push(Vector3(-2.43,8.171,16.223),PI)
	_marque(Vector3.ZERO,7.043,1.296,k.swap("80 t","24 t"),lamp)
	k.pop()
	if after:return
	k.layer=k.background
	_pilot()
	_pier_works()
	_bridge(Vector3(39.674,4.839,-9.772),-PI*.446,19.29,44.988)
	k.box(Vector3(25.062,-1.965,-39.227),Vector3(18.427,3.079,15.254),STEEL,F.CAST)
	k.box(Vector3(34.126,-1.965,23.105),Vector3(18.427,3.079,15.254),STEEL,F.CAST)
	_crane(Vector3(24.871,-3.,-39.322),PI-.354,.893)
	_crane(Vector3(-19.6,-3.,-51.438),-.38,1.51)
	_crane(Vector3(34.,-3.,22.025),PI+.756,1.212)
	_tower(Vector3(3.1,-3.,-38.23),9.63)
	# Far-bank breakwater, warehouses, wind turbines and buoy lights.
	k.box(Vector3(55.,-1.184,-10.),Vector3(9.046,4.773,145.),paint,F.CAST)
	for j in 6:
		var z:=23.864*j-48.
		k.push(Vector3(51.,0.,z),-.5*PI)
		k.box(Vector3(.0,2.842,-2.15),Vector3(17.7,6.059,8.94),TIN,F.RIB)
		k.face(Vector3(0,4.481,2.374),X*17.72,Y*.567,stripe)
		k.box(Vector3(.0,6.,-2.443),Vector3(18.09,.44,9.75),STEEL)
		k.face(Vector3(0.,3.363,2.365),X*16.992,Y*1.311,BLACK,F.GLASS)
		for n in 8:
			if (n+j)%4!=1:
				k.face(Vector3((n-3.5)*2.,3.602,2.392),X*1.408,Y*.278,WARM if n%3 else ICE,F.LIT)
		k.face(Vector3(0.,.986,2.364),X*17.366,Y*.124,"9fb2bf",F.LIT)
		if j%2:_tanks(Vector3(1.84,0.,-9.475),2)
		k.pop()
		if j%2==0:
			k.push(Vector3(77.+j,0.,z),-PI*.522)
			k.tube(Vector3.ZERO,Y*28.,1.056,ghost,10,F.STEEL,true,.334)
			for n in 3:
				var v:=X.rotated(Z,2.08*n+j*.516)
				var u:=v.rotated(Z,.5*PI)
				var p:=Y*28.+Z*.4
				k.tri(p+u*.85,p,v*14.73+p,ghost,F.STEEL)
			k.pop()
	for j in 5:
		var origin:=Vector3(18.458+j*3.23,-2.986,-28.8+j*9.747)
		k.cylinder(origin,.655,1.,stripe,8)
		k.cylinder(origin+Y*.731,.181,.572,lamp,8,F.LIT)
	k.layer=k.structure

func _harbor_water()->void:
	k.face(Vector3(0.,-2.86,-5.391),X*263.,-Z*237.,"274960",F.SEA)

func _moor(p:Vector3)->void:
	k.box(p+Y*.534,Vector3(2.206,1.128,1.212),STEEL,F.STEEL,.11)
	for s in [-1.,1.]:
		k.cylinder(p+Y*1.35+X*.591*s,.237,.614,INK)
		k.cylinder(p+Y*1.711+X*.591*s,.392,.106,TIN)
	k.face(p+Vector3(.0,.546,.617),X*1.957,Y*.352,GOLD,F.CAUTION)

# Strip the hull between measured stations. The sheer rises to the stem,
# the plating narrows toward the waterline and the rub strake follows the
# curved bow. Station components hold length, deck elevation and half-beam.
const HULL:=[
	Vector3(-24.,6.271,4.197),Vector3(-22.42,6.046,5.193),
	Vector3(-18.7,5.977,5.352),Vector3(12.636,5.977,5.352),
	Vector3(16.721,6.215,5.079),Vector3(20.278,6.59,3.886),
	Vector3(23.663,7.151,2.152),Vector3(25.734,7.394,.116)]
const NAVY:="293f51"
const VERMILION:="bd532b"

func _seam(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:String,finish:int=0)->void:
	var n:Vector3=k.frame.basis*(b-a).cross(d-a).normalized()
	k.quad(k.frame*a,k.frame*b,k.frame*c,k.frame*d,n,k.shade(tint,finish))

func _shell_point(station:Vector3,row:int,s:float)->Vector3:
	match row:
		0:return Vector3(station.x*.939,-3.222,station.z*s*.746)
		1:return Vector3(station.x*.981,-.513,station.z*s*.943)
		2:return Vector3(station.x,1.023,station.z*s)
		3:return Vector3(station.x,2.789,station.z*s)
		4:return Vector3(station.x,3.082,station.z*s)
		_:return Vector3(station.x,station.y,station.z*s)

func _ship()->void:
	for i in range(1,HULL.size()):
		var a:Vector3=HULL[i-1]
		var b:Vector3=HULL[i]
		for j in 5:
			var color:String=[VERMILION,"813d31",NAVY,BLACK,NAVY][j]
			_seam(_shell_point(a,j,1.),_shell_point(b,j,1.),_shell_point(b,j+1,1.),_shell_point(a,j+1,1.),color)
		_seam(a,b,Vector3(b.x,b.y,-b.z),Vector3(a.x,a.y,-a.z),TIN)
		k.beam(a,b,.284,.238,TIN)
		k.beam(_shell_point(a,3,1.),_shell_point(b,3,1.),.347,.244,INK)
		if i!=3:
			for h in [.587,1.136]:k.beam(a+Y*h,b+Y*h,.059,.059,LIGHT)
			k.beam(a,a+Y*1.136,.062,.062,LIGHT)
	k.beam(HULL[-1],HULL[-1]+Y*1.136,.062,.062,LIGHT)
	_handrail(Vector3(-18.7,5.99,5.343),31.336,1.134,LIGHT)
	k.text("B07-32",Vector3(8.058,4.429,5.373),.831,LIGHT,6.084)
	k.text("HKL",Vector3(-13.072,4.429,5.373),1.287,LIGHT,7.74)
	# Portholes, load line, draft scales and raised deck scuppers.
	for i in 12:
		var x:float=2.638*(i-6)
		k.tube(Vector3(x,1.936,5.341),Vector3(x,1.936,5.572),.342,INK,12)
		k.ring(Vector3(x,1.936,5.58),.207,.292,BLUE_STEEL,12,F.INOX)
		k.layer=k.fine
		k.face(Vector3(x,1.973,5.584),X*.263,Y*.147,"446070",F.GLASS)
		k.face(Vector3(x,5.523,5.361),X*.649,Y*.181,BLACK)
		k.box(Vector3(x,5.682,5.42),Vector3(.761,.089,.221),BLUE_STEEL)
		k.layer=k.structure
	k.layer=k.fine
	for s in [-1.,1.]:
		for n in 9:
			var x:float=-3.173+s*13.476
			k.face(Vector3(x,1.151+.164*n,5.377),X*(.356 if n%3==0 else .189),Y*.067,LIGHT,F.PAINT)
		k.box(Vector3(-2.611+.873*s,3.794,5.52),Vector3(.571,3.374,.504),BLACK,F.RUBBER,.071)
	k.ring(Vector3(.478,4.328,5.37),.339,.396,LIGHT,18,F.PAINT)
	k.face(Vector3(.478,4.329,5.372),X*1.174,Y*.069,LIGHT,F.PAINT)
	k.layer=k.structure
	# Mooring tails lead to the actual rail bollards at x = -12.03.
	for j in [1,2,5,6]:
		var end:=Vector3(5.733*(j-3.5)+.72,.872,9.336)
		var p:=Vector3(end.x*.842,6.095,5.236)
		k.cylinder(p,.237,.512,INK,8)
		k.cylinder(p+Y*.31,.333,.127,STEEL,8)
		_wire(p+Y*.124,end,.45,.101)
	# Accommodation block, bridge wing, external stairs and radar trunk.
	k.box(Vector3(-6.,8.19,-1.036),Vector3(12.,4.48,7.634),ghost,F.TILE)
	k.box(Vector3(-6.,10.528,-1.036),Vector3(15.417,.338,9.296),TIN)
	k.box(Vector3(-6.,12.376,-2.033),Vector3(14.976,3.351,6.273),ghost,F.TILE)
	_office(Vector3(-6.,12.427,3.349),14.155,2.615,2.15,1,true)
	k.box(Vector3(-6.,13.971,-1.036),Vector3(15.999,.433,9.39),stripe)
	k.box(Vector3(-6.,15.516,-1.036),Vector3(7.524,2.669,4.886),STEEL,F.GRILLE)
	k.cylinder(Vector3(-6.,19.412,-1.036),.211,6.57,ghost,8)
	k.cylinder(Vector3(-6.,22.779,-1.036),.322,.388,STOP,8,F.LIT)
	for h in [17.76,20.529]:
		k.box(Vector3(-6.,h,-1.036),Vector3(5.151,.199,.326),TIN,F.INOX)
		k.beam(Vector3(-8.45,h,-1.036),Vector3(-6.,h-1.317,-1.036),.071,.09,TIN)
		k.beam(Vector3(-3.55,h,-1.036),Vector3(-6.,h-1.317,-1.036),.071,.09,TIN)
	for i in 7:
		var x:float=-10.917+1.557*i
		k.face(Vector3(x,9.018,2.793),X*1.126,Y*1.124,"213344",F.GLASS)
		k.face(Vector3(x,9.402,2.814),X*.974,Y*.102,WARM,F.LIT)
	_access_ladder(Vector3(-10.359,5.986,3.684),4.981,TIN)
	_davit()
	for j in 7:
		var x:=2.891+j*2.55
		var z:=-.381 if j<5 else -1.17
		var color:String=["a64e33","435866","305254","a87743","924a31","344e5b","435963"][j]
		k.box(Vector3(x,7.254,z),Vector3(2.471,2.581,8.571),color,F.RIB)
		if j in [1,2,5]:k.box(Vector3(x,9.873,z),Vector3(2.471,2.581,8.571),STEEL,F.RIB)
		k.face(Vector3(x,7.097,z+4.293),X*2.171,Y*1.964,color,F.ROLLER)
		k.layer=k.fine
		for s in [-1.,1.]:
			k.box(Vector3(x+.632*s,7.249,z+4.349),Vector3(.073,2.282,.096),TIN)
		k.box(Vector3(x,6.132,z+4.343),Vector3(2.464,.143,.106),INK)
		k.layer=k.structure

func _davit()->void:
	# Enclosed rescue boat in its cradle, with tapered flotation collar.
	k.push(Vector3(-6.426,6.899,4.622))
	k.tube(-X*1.473,X*1.473,.672,VERMILION,10,F.ENAMEL,false)
	for s in [-1.,1.]:
		k.tube(X*(s*1.473),X*(s*2.324)+Y*.086,.672,VERMILION,10,F.STEEL,true,.213)
		k.beam(Vector3(2.176*s,-.943,-1.195),Vector3(2.096*s,.934,-.54),.142,.168,STEEL)
		k.beam(Vector3(2.096*s,.934,-.54),Vector3(1.856*s,1.429,.371),.138,.147,STEEL)
		k.beam(Vector3(1.856*s,1.429,.371),Vector3(1.734*s,.171,.0),.046,.048,INK)
		k.tube(Vector3(s*.97,0.,0.)-X*.084,Vector3(s*.97,0.,0.)+X*.084,.693,LIGHT,10,F.STEEL,false)
	k.box(Vector3(0.,.447,0.),Vector3(1.416,.888,.934),VERMILION,F.ENAMEL,.113)
	k.face(Vector3(0.,.624,.479),X*1.174,Y*.247,DARK_C,F.GLASS)
	k.face(Vector3(0.,.018,.671),X*2.945,Y*.105,INK)
	k.pop()

func _crane_house()->void:
	k.push(Vector3(.0,.0,-29.076))
	k.box(Vector3(0.,3.49,-3.843),Vector3(25.146,7.017,2.654),paint,F.CAST)
	k.box(Vector3(.0,2.856,-1.337),Vector3(8.826,5.746,2.886),paint,F.RIB)
	k.box(Vector3(.0,5.679,-1.039),Vector3(25.19,1.028,3.416),stripe,F.ENAMEL)
	k.box(Vector3(.0,6.654,-1.47),Vector3(25.431,.771,4.355),STEEL,F.GRILLE)
	k.box(Vector3(.0,7.042,-1.457),Vector3(26.256,.246,4.994),TIN)
	_portal(Vector3(.0,0.,.285),5.67,4.551,"")
	_handrail(Vector3(-12.4,7.163,.923),24.8,1.239,accent)
	for sx in [-1.,1.]:
		k.box(Vector3(8.521*sx,.829,-1.29),Vector3(8.092,1.691,2.771),paint,F.CAST)
		k.box(Vector3(8.521*sx,4.863,-1.29),Vector3(8.092,.822,2.771),INK,F.RIB)
		_office(Vector3(sx*8.221,3.067,.158),6.379,2.757,2.432,3 if sx>0. else 6,sx<0. or after,after)
		_downpipe(Vector3(4.829*sx,.0,.531),6.966,TIN,.124)
		k.box(Vector3(12.124*sx,3.593,-1.236),Vector3(1.183,7.074,3.283),STEEL,F.ENAMEL)
		k.box(Vector3(8.279*sx,4.773,.292),Vector3(6.724,.163,1.738),STEEL)
		k.face(Vector3(8.279*sx,4.761,1.166),X*4.295,Y*.069,lamp,F.LIT)
		k.face(Vector3(11.728*sx,2.869,.427),X*.382,Y*3.377,GOLD,F.CAUTION)
		_moor(Vector3(sx*8.86,0.,1.584))
		_flood(Vector3(sx*10.965,6.656,.941),-.283*sx,lamp,1.286)
	_marque(Vector3(-7.793,5.726,.758),6.222,1.023,k.swap("HKL","A07"),lamp)
	_access_ladder(Vector3(-12.193,0.,1.011),8.491,accent)
	k.pop()

func _gantry()->void:
	for sx in [-1.,1.]:
		k.push(Vector3(sx*12.56,0.,-19.37))
		# Paired travelling legs, flange plates and an inner anti-sway brace.
		for a in [-1.,1.]:
			var heel:=Vector3(sx*1.961,-2.,a*4.78)
			var head:=Vector3(-sx*.43,13.705,a*1.844)
			k.beam(heel,head,1.036,1.275,stripe,F.ENAMEL)
			var edge:Vector3=Vector3(-sx*.487,.0,a*.454)
			k.beam(heel+edge,head+edge,.124,.128,TIN,F.INOX)
			k.layer=k.fine
			for n in [2,4,8,11]:
				var v:=heel.lerp(head,n/13.)
				k.box(v,Vector3(1.817,.167,1.711),STEEL)
				k.box(v+Y*.12,Vector3(1.786,.116,1.686),accent)
			k.layer=k.structure
		k.box(Vector3(1.568*sx,.371,.0),Vector3(1.791,.739,11.513),STEEL,F.ENAMEL)
		k.beam(Vector3(1.177*sx,2.837,-3.773),Vector3(1.177*sx,2.837,3.773),.513,.369,stripe)
		for a in [-1.,1.]:
			k.beam(Vector3(sx*1.117,2.879,a*3.292),Vector3(-sx*.122,12.884,-a*1.81),.187,.186,STEEL)
		k.box(Vector3(-sx*.36,13.17,0.),Vector3(2.22,1.839,6.125),INK)
		_flood(Vector3(-sx*.219,11.543,2.657),-.482*sx,lamp,1.118)
		k.push(Vector3(sx*.827,4.187,4.417),.0)
		k.box(Vector3.ZERO,Vector3(1.266,1.526,.166),INK,F.ENAMEL)
		k.box(Vector3(.0,.113,-.501),Vector3(.717,.186,.873),STEEL)
		k.text("03",Vector3(0.,.157,.093),.638,LIGHT,1.032)
		k.face(Vector3(0.,-.491,.089),X*1.149,Y*.169,accent,F.CAUTION)
		k.pop()
		k.pop()
	k.push(Vector3(.0,.0,-19.363))
	k.box(Vector3(.0,14.859,.0),Vector3(31.3,2.265,3.662),stripe,F.ENAMEL)
	k.box(Vector3(0.,13.637,.298),Vector3(33.021,.334,3.83),STEEL)
	_handrail(Vector3(-14.974,16.031,1.779),29.92,1.232,GOLD)
	k.text(k.swap("80 t","24 t"),Vector3(5.894,14.931,1.852),1.028,LIGHT,4.)
	k.face(Vector3(-7.879,14.94,1.868),X*4.434,Y*.633,GOLD,F.CAUTION)
	k.box(Vector3(-6.125,12.371,.363),Vector3(3.366,2.394,2.631),STEEL,F.ENAMEL)
	_windows(Vector3(-6.125,12.452,1.761),2.95,1.679,3,.55)
	k.box(Vector3(-6.123,11.19,.53),Vector3(3.767,.247,3.162),INK)
	k.face(Vector3(-6.132,11.186,2.116),X*3.218,Y*.086,lamp,F.LIT)
	for s in [-1.,1.]:
		k.push(Vector3(-6.127+1.709*s,12.44,.458),s*PI*.5)
		_windows(Vector3.ZERO,2.101,1.573,2,.27)
		k.pop()
		k.box(Vector3(.0,13.469,.813+s*.874),Vector3(28.735,.175,.249),TIN)
	# Hoist trolley, paired sheaves and four spreader locks. Lowest hardware
	# sits well above the camera volume and is unchanged on the return run.
	k.push(Vector3(2.027,.0,1.109))
	k.box(Vector3(.0,13.074,0.),Vector3(5.316,.634,2.431),INK,F.ENAMEL)
	k.box(Vector3(.0,8.996,.136),Vector3(5.174,.562,1.275),TIN,F.ENAMEL,.086)
	k.face(Vector3(.0,8.97,.785),X*4.798,Y*.397,GOLD,F.CAUTION)
	for s in [-1.,1.]:
		for a in [-1.,1.]:
			k.beam(Vector3(1.881*s,12.991,.469*a),Vector3(1.629*s,9.325,.389*a),.066,.068,INK)
			var base:=Vector3(2.423*s,8.662,.462*a+.148)
			k.box(base,Vector3(.317,.449,.376),BLACK)
			k.tube(base-Y*.227,base-Y*.381,.119,GOLD,8,F.INOX)
		k.box(Vector3(s*1.629,9.384,.136),Vector3(.566,.368,1.043),STEEL)
		k.tube(Vector3(s*1.629,9.477,-.234),Vector3(s*1.629,9.477,.718),.319,STEEL,12)
		k.ring(Vector3(s*1.629,9.477,.725),.129,.251,accent,12)
		k.box(Vector3(2.417*s,9.336,.417),Vector3(.154,.229,.187),lamp,F.LIT)
		k.halo(Vector3(2.417*s,9.339,.505),lamp,.617)
	k.layer=k.fine
	for i in 13:
		k.box(Vector3((i-6)*.394,13.036,1.238),Vector3(.182,.472,.099),TIN)
	k.tube(Vector3(-1.046,12.582,.0),Vector3(1.046,12.582,.0),.266,STEEL,10)
	k.layer=k.structure
	k.pop()
	k.pop()

func _rescue_ring(x:float)->void:
	k.push(Vector3(x,.721,.139))
	var hue:=VERMILION if not after else "668e91"
	k.ring(Vector3.ZERO,.213,.336,hue,16,F.RUBBER)
	k.layer=k.fine
	k.ring(Z*.018,.222,.321,hue,16)
	for i in 4:
		var v:=X.rotated(Z,PI*(i*.5+.25))
		k.face(v*.273+Z*.022,v*.123,v.rotated(Z,PI*.5)*.113,LIGHT)
	k.box(Vector3(.0,.287,-.111),Vector3(.087,.164,.216),INK)
	k.layer=k.structure
	k.pop()

func _pier_works()->void:
	# Separate the bridge and mobile cranes with a lower service quay.
	# Rain-sheltered reefer containers sit on the piling cap below the jib.
	k.push(Vector3(24.518,-.408,-38.87),-.169)
	k.box(Vector3(.0,.0,.0),Vector3(18.782,.442,15.859),INK)
	k.face(Vector3(0.,.046,7.943),X*18.167,Y*.218,"d69845",F.CAUTION)
	for i in 6:
		var x:float=(i-2.5)*2.948
		k.box(Vector3(x,-.981,7.871),Vector3(.63,2.907,.674),INK,F.RUBBER)
		k.box(Vector3(x,1.129,6.135),Vector3(2.841,2.294,2.324),["566a74","ad603e","345765"][i%3],F.RIB)
		k.face(Vector3(x,1.456,7.304),X*2.293,Y*.211,LIGHT)
		if i in [0,2,3]:
			k.box(Vector3(x,3.406,6.135),Vector3(2.841,2.193,2.324),TEAL if i%2 else TIN,F.RIB)
		k.face(Vector3(x,.157,8.216),X*.184,Y*.204,WARM,F.LIT)
	k.layer=k.background
	k.box(Vector3(-1.163,2.011,.0),Vector3(7.661,3.641,6.433),STEEL,F.GRILLE)
	k.push(Vector3(-1.916,4.623,4.419))
	_marque(Vector3.ZERO,5.263,1.129,"HKL",WARM)
	for s in [-1.,1.]:k.box(Vector3(1.922*s,-.672,-.139),Vector3(.134,2.326,.171),STEEL)
	k.pop()
	k.layer=k.background
	k.pop()

func _pilot()->void:
	# A pilot launch before the bridge. Flared stem and raked wheelhouse
	# distinguish it from the freighter along the west face of the wharf.
	k.push(Vector3(25.136,-2.866,-8.156),-PI*.431)
	var stations:=[Vector3(-6.065,1.529,1.292),Vector3(-5.366,1.421,1.796),
		Vector3(2.283,1.459,1.824),Vector3(4.627,1.882,1.281),Vector3(6.986,2.454,.06)]
	for i in range(1,stations.size()):
		var a:Vector3=stations[i-1]
		var b:Vector3=stations[i]
		var c:=Vector3(a.x*.822,-.527,a.z*.83)
		var d:=Vector3(b.x*.822,-.527,b.z*.83)
		_seam(c,d,b,a,VERMILION,F.ENAMEL)
		_seam(a,b,Vector3(b.x,b.y,-b.z),Vector3(a.x,a.y,-a.z),INK)
		k.beam(a,b,.286,.197,BLACK,F.RUBBER)
		k.beam(a+Y*.761,b+Y*.761,.059,.073,LIGHT)
		k.beam(a,a+Y*.761,.057,.056,LIGHT)
	k.box(Vector3(-.586,2.226,.0),Vector3(5.709,1.624,2.924),LIGHT,F.ENAMEL)
	k.box(Vector3(-.577,3.011,.0),Vector3(6.381,.204,3.294),STEEL)
	k.box(Vector3(-.429,3.827,.0),Vector3(4.224,1.708,2.648),DARK_C,F.GLASS)
	k.box(Vector3(-.281,4.674,.0),Vector3(5.416,.232,3.36),VERMILION)
	for s in [-1.,1.]:
		k.push(Vector3(2.007*s-.429,3.784,.0),s*PI*.5)
		k.face(Vector3(.0,.105,.282),X*2.545,Vector3(.0,1.331,.365),INK,F.GLASS)
		for x in [-1.236,.0,1.236]:
			k.beam(Vector3(x,-.722,.099),Vector3(x,.788,.504),.086,.084,LIGHT)
		k.face(Vector3(.0,.388,.379),X*2.317,Y*.085,WARM,F.LIT)
		k.pop()
		# Bulwark over the bow and a navigation light at each bridge wing.
		k.beam(Vector3(2.306,1.409,s*1.714),Vector3(5.82,2.061,s*.754),.129,.361,VERMILION)
		k.box(Vector3(1.686,4.851,1.302*s),Vector3(.303,.2,.217),GREEN if s>0 else STOP,F.LIT)
	k.face(Vector3(-.578,2.529,1.471),X*5.593,Y*.429,VERMILION)
	k.text("HKL",Vector3(.714,2.52,1.485),.289,BONE,.995)
	k.face(Vector3(-1.713,2.52,1.485),X*1.419,Y*.269,INK,F.GRILLE)
	for j in 4:
		var x:float=(j-1.5)*.996-.405
		k.face(Vector3(x,3.863,1.335),X*.926,Y*1.316,"99774e" if j==2 else "374652",F.LIT if j==2 else F.GLASS)
		k.face(Vector3(x,4.257,1.341),X*.906,Y*.117,"ebb668",F.LIT)
		k.box(Vector3(x+.487,3.873,1.347),Vector3(.069,1.439,.076),LIGHT)
	k.tube(Vector3(-1.526,4.618,.0),Vector3(-1.526,8.302,.0),.09,TIN,8)
	k.box(Vector3(-1.526,8.446,.0),Vector3(.211,.277,.207),STOP,F.LIT)
	k.box(Vector3(-1.526,7.291,.0),Vector3(2.724,.146,.328),TIN)
	k.beam(Vector3(-3.313,4.713,.0),Vector3(-1.526,7.613,.0),.049,.049,INK)
	k.beam(Vector3(1.914,4.717,.0),Vector3(-1.526,7.613,.0),.049,.049,INK)
	k.layer=k.fine
	for s in [-1.,1.]:
		k.tube(Vector3(-2.387,4.758,.813*s),Vector3(-2.538,5.479,.813*s),.213,BLACK,8)
		k.tube(Vector3(-2.538,5.479,.813*s),Vector3(-2.689,5.912,.813*s),.176,TIN,8,F.INOX)
	k.cylinder(Vector3(.816,5.282,.0),.169,1.024,LIGHT,8)
	k.cylinder(Vector3(.816,5.905,.0),.572,.278,BONE,12)
	k.beam(Vector3(2.263,4.854,.0),Vector3(1.984,7.614,.0),.043,.043,INK)
	k.ring(Vector3(-2.223,2.373,1.552),.218,.352,VERMILION,16)
	for i in 6:
		var x:float=-5.063+i*1.416
		k.ring(Vector3(x,1.203,1.913),.263,.456,BLACK,12,F.RUBBER)
		k.beam(Vector3(x,1.457,1.793),Vector3(x,2.176,1.793),.062,.054,TIN)
	k.layer=k.background
	k.pop()

func _interlock(x:float)->void:
	k.push(Vector3(x,.845,.034))
	k.box(Vector3.ZERO,Vector3(.456,.659,.236),STEEL,F.ENAMEL)
	k.face(Z*.123,X*.364,Y*.509,INK)
	k.face(Y*.159+Z*.128,X*.268,Y*.053,ICE,F.LIT)
	k.tube(Y*-.069+Z*.114,Y*-.069+Z*.186,.077,"a2422a",8)
	k.layer=k.fine
	k.box(Vector3(.0,-.242,.059),Vector3(.354,.061,.312),TEAL)
	k.box(Vector3(.0,-.438,.0),Vector3(.106,.814,.119),STEEL)
	k.layer=k.structure
	k.pop()

func _quay_edges()->void:
	for sx in [-1.,1.]:
		k.push(Vector3(sx*(width+1.03),0.,-5.86),-sx*PI*.5)
		_handrail(Vector3(-21.374,.0,.0),42.434,1.039,accent)
		for j in 8:
			var x:float=5.733*(j-3.5)
			k.box(Vector3(x,.222,.054),Vector3(1.179,.446,.839),STEEL)
			k.face(Vector3(x,.242,.482),X*1.128,Y*.178,GOLD if not after else LIGHT,F.CAUTION)
			k.cylinder(Vector3(x,.688,.0),.156,.507,TIN,10)
			k.cylinder(Vector3(x,.96,.0),.229,.077,BLACK,10)
			if j%3==1:_lamp(Vector3(x,1.237,.0),.454,lamp)
			elif j%3==2:
				if after:_interlock(x-1.512)
				else:_rescue_ring(x-1.512)
			k.layer=k.fine
			for s in [-1.,1.]:
				k.cylinder(Vector3(x+s*.407,.461,.254),.067,.076,BLUE_STEEL,6,F.INOX)
			k.layer=k.structure
		k.box(Vector3(0.,-1.336,-.481),Vector3(47.,2.694,.847),paint,F.CAST)
		k.box(Vector3(.0,-.124,-2.236),Vector3(46.844,.298,3.382),STEEL,F.GRILLE)
		k.box(Vector3(0.,.073,-3.874),Vector3(46.91,.225,.165),BLACK)
		k.pop()
		for z in [10.,-3.,-15.4]:_pole(Vector3(sx*12.39,.0,z),sx<0,true)

func _lift_wall(s:float)->void:
	# T-section guide rails flank each landing. The two nearest openings
	# look into the transfer control galleries rather than another shutter.
	for i in 8:
		var x:=6.368*(i-3.5)
		k.box(Vector3(x,1.762,.745),Vector3(.712,40.128,1.343),STEEL)
		k.box(Vector3(x,1.761,1.488),Vector3(.81,40.,.181),TIN)
		for j in 6:
			var y:=6.42*(j-2.5)
			k.face(Vector3(x,y+1.041,1.588),X*.249,Y*2.708,ICE,F.LIT)
			if j in [2,3]:k.halo(Vector3(x,y+1.068,1.67),ICE,1.6)
		k.layer=k.fine
		for j in 4:
			var y:=8.*j-6.516
			k.box(Vector3(x,y,1.564),Vector3(1.041,.119,.391),INK)
			k.face(Vector3(x,y,1.765),X*.694,Y*.086,BLUE_STEEL,F.INOX)
		k.layer=k.background
		if i==7:continue
		for j in 3:
			var h:=8.*j-3.
			var at:=Vector3(x+3.174,h,1.265)
			if j==1 and i in [1,5]:
				k.box(at+Vector3(.0,-2.241,-.453),Vector3(5.671,2.371,.919),INK,F.GRILLE)
				_office(at+Vector3(0.,.344,.443),5.423,2.912,1.563,i,true,true)
				k.box(at+Vector3(.0,2.485,-.224),Vector3(5.676,1.113,1.621),STEEL,F.RIB)
				k.face(at+Vector3(.0,2.431,.607),X*4.834,Y*.123,ICE,F.LIT)
			else:
				k.box(at-Z*.519,Vector3(5.579,6.781,1.),DARK_C,F.ROLLER)
				k.face(at-Y*.728,X*5.411,Y*.542,accent)
				k.text("0"+str(i+1),at+Y*1.063,1.36,LIGHT,2.943)
				if i%2==1:k.face(at+Y*2.726,X*4.781,Y*.114,GOLD,F.LIT)
				k.layer=k.fine
				for side in [-1.,1.]:
					k.box(at+X*2.577*side,Vector3(.194,6.541,.329),STEEL)
					k.face(at+Vector3(side*2.577,-1.977,.171),X*.166,Y*1.748,GOLD,F.CAUTION)
				k.box(at+Vector3(0.,-2.918,.076),Vector3(4.751,.173,.193),TIN)
				k.layer=k.background
	for j in 5:
		var h:=8.*j-15.
		k.box(Vector3(.0,h,1.134),Vector3(52.,.632,2.124),STEEL)
		k.face(Vector3(.0,h,2.204),X*51.87,Y*.348,TIN)
		if j%2:_handrail(Vector3(-25.64,h+.307,2.015),51.,1.114,LIGHT)
		if j in [2,3]:
			k.layer=k.fine
			for n in 13:
				var x:float=(n-6)*3.863
				k.beam(Vector3(x,h-.238,2.119),Vector3(x,h-1.641,.886),.152,.159,TIN)
			k.layer=k.background
	var base:=Vector3(-7.446*s,5.811,2.344)
	_notice(base,"A07" if s<0 else "B07",6.113,1.632,TEAL,true)
	for t in [-1.,1.]:
		k.beam(base+X*2.423*t,base+Vector3(2.423*t,3.03,-.293),.106,.114,STEEL)
	# A pair of counterweights run on separate guides beside the cars.
	for i in 2:
		var x:float=8.541*s+i*6.369*s
		k.push(Vector3(x,0.,2.327))
		for t in [-1.,1.]:
			k.box(Vector3(.723*t,.614,.0),Vector3(.112,37.831,.132),INK)
			k.box(Vector3(.724*t,.614,.083),Vector3(.193,37.831,.073),TIN)
		var y:float=4.27+(i-1)*3.172
		k.box(Vector3(0.,y,.23),Vector3(1.425,4.071,.672),STEEL,F.RIB)
		k.face(Vector3(0.,y-.417,.574),X*1.149,Y*2.831,INK,F.GRILLE)
		k.face(Vector3(0.,y+1.525,.576),X*1.133,Y*.383,GOLD,F.CAUTION)
		k.tube(Vector3(0.,y+.94,.0),Vector3(0.,21.87,.0),.081,TIN,6)
		k.layer=k.fine
		for j in 6:
			k.box(Vector3(0.,y-1.619+j*.493,.611),Vector3(1.197,.096,.119),TIN,F.INOX)
		k.layer=k.background
		k.pop()

func _lift_car(y:float,busy:bool)->void:
	k.push(Vector3(.0,y,.0))
	k.box(Vector3.ZERO,Vector3(9.173,.642,3.776),INK)
	k.face(Vector3(.0,.0,1.916),X*8.992,Y*.353,GOLD,F.CAUTION)
	k.box(Vector3(.0,3.429,.0),Vector3(9.174,.244,3.676),STEEL,F.ENAMEL)
	k.box(Vector3(0.,3.63,.0),Vector3(8.028,.215,2.046),INK,F.GRILLE)
	k.face(Vector3(0.,3.419,1.849),X*8.574,Y*.08,ICE,F.LIT)
	for x in [-4.215,4.215]:
		for z in [-1.34,1.34]:
			k.tube(Vector3(x,0,z),Vector3(x,21.-y,z),.046,LIGHT,6)
			k.box(Vector3(x,1.779,z),Vector3(.193,3.396,.16),TIN)
			k.box(Vector3(x,21.037-y,z),Vector3(.484,2.932,.761),STEEL,F.GRILLE)
		k.box(Vector3(x,.816,0.),Vector3(.23,2.11,3.21),STEEL)
		k.face(Vector3(x,1.369,1.612),X*.131,Y*.376,STOP,F.LIT)
		k.halo(Vector3(x,1.58,1.731),STOP,.611)
	k.layer=k.fine
	for j in 8:
		var x:float=(j-3.5)*1.106
		k.beam(Vector3(x-.529,-.261,1.631),Vector3(x+.529,-.932,1.631),.116,.116,TIN)
		k.beam(Vector3(x+.529,-.261,1.631),Vector3(x-.529,-.932,1.631),.116,.116,TIN)
	k.box(Vector3(.0,-.949,1.631),Vector3(9.003,.128,.145),STEEL)
	k.layer=k.background
	if busy:
		for x in [-2.,1.785]:
			k.box(Vector3(x,1.51,.0),Vector3(3.175,2.373,2.827),paint,F.RIB)
			k.face(Vector3(x,1.437,1.424),X*3.173,Y*.68,stripe)
			k.text("A07" if x<0 else "B07",Vector3(x,1.431,1.438),.394,BONE,2.431)
			for s in [-1.,1.]:
				k.box(Vector3(x+1.424*s,1.51,1.429),Vector3(.162,2.346,.14),INK)
				k.face(Vector3(x+1.424*s,2.422,1.509),X*.128,Y*.306,GOLD,F.CAUTION)
			k.face(Vector3(x,2.289,1.426),X*2.406,Y*.318,TIN,F.GRILLE)
	else:
		_handrail(Vector3(-4.224,.326,1.518),8.411,1.029,TIN)
		_handrail(Vector3(-4.224,.326,-1.529),8.411,1.029,TIN)
		k.box(Vector3(-2.719,1.248,-.577),Vector3(1.217,1.864,.908),STEEL,F.RIB)
		k.face(Vector3(-2.719,1.561,-.107),X*.873,Y*.48,INK)
		k.text("B1",Vector3(-2.719,1.568,-.097),.176,ICE,.697,0.,true)
	k.pop()
