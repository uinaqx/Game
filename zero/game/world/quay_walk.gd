## North tower skywalk and the interior observation gallery.
extends "res://world/quay_works.gd"

func build(kit:K,plan:Dictionary)->void:
	_start(kit,plan)
	_drainage()
	_west()
	_atrium(false)
	_atrium(true)
	_cantilevers()
	_parapet()
	k.layer=k.background
	if after:
		_enclosure(false)
		k.push(Vector3(GLASS_WALL,0.,-6.),-PI*.5)
		_observation()
		k.pop()
	else:
		_transit()
		_estuary()
		_skyline()
	k.layer=k.structure

func _west()->void:
	# Recessed shopfronts below the concrete slab. The same west service
	# doors open onto a sterile corridor in the second survey.
	k.push(Vector3(-11.519,0.,-6.),PI*.5)
	k.box(Vector3(0.,8.786,-6.604),Vector3(46.269,35.714,8.194),DARK_C,F.TILE)
	for level in 6:
		var y:=level*4.496
		k.box(Vector3(0.,y+.386,-.991),Vector3(46.,.809,2.84),STEEL,F.TILE)
		k.face(Vector3(0.,y+.657,.446),X*45.75,Y*.092,stripe)
		for i in 6:
			var x:float=7.45*(i-2.5)
			if i%4==0 and level==0:
				k.box(Vector3(x,2.28,-.942),Vector3(7.316,4.529,2.788),paint,F.RIB)
				_portal(Vector3(x,.0,.547),2.583,3.545,"05")
			elif level==0 or level==1 and i%2==1:
				var live:=i in [1,3,4] if level==0 else i==5
				_office(Vector3(x,y+2.617,.273),6.885,3.429,2.374,i+level*5,live,after)
				k.box(Vector3(x,y+.792,.483),Vector3(7.197,.118,.566),TIN,F.INOX)
			else:
				k.box(Vector3(x,y+2.687,-.267),Vector3(7.154,3.756,.474),INK)
				_windows(Vector3(x,y+2.671,.027),6.992,3.528,4,.087,"1b3041")
				k.face(Vector3(x,y+3.831,.122),X*6.69,Y*.069,"87a6ad",F.LIT if (i+level)%3==0 else F.GLASS)
			k.box(Vector3(x+3.724,y+2.293,.424),Vector3(.379,4.53,.546),TIN,F.ENAMEL)
			if level==0:
				k.face(Vector3(x+3.724,1.97,.704),X*.126,Y*3.131,INK)
				k.face(Vector3(x+3.724,2.428,.709),X*.087,Y*1.717,lamp if i%3==1 else ICE,F.LIT)
				k.layer=k.fine
				for q in 3:
					k.box(Vector3(x+3.724,.358+.287*q,.671),Vector3(.44,.087,.147),INK)
				k.layer=k.structure
		k.box(Vector3(0.,y+4.496,.754),Vector3(46.7,.239,1.474),paint,F.CAST)
		if level<2:
			k.box(Vector3(.0,y+4.356,1.249),Vector3(46.449,.237,.426),STEEL)
			k.face(Vector3(.0,y+4.358,1.469),X*46.22,Y*.051,"93968e",F.LIT)
	for i in [1,3]:
		var x:float=7.45*(i-2.5)
		var word:="05" if i==1 else "06"
		_marque(Vector3(x,3.662,.727),4.24,.883,word,lamp)
		k.halo(Vector3(x,3.41,.912),lamp,1.21)
	for x in [-21.814,-7.828,7.132,21.89]:
		_downpipe(Vector3(x,.0,.936),8.951,BLUE_STEEL,.073)
	k.pop()

func _atrium(rear:bool)->void:
	var z:=17.281 if rear else -29.194
	k.push(Vector3(0.,0.,z),PI if rear else 0.)
	k.box(Vector3(-.663,7.018,-5.371),Vector3(22.899,17.367,4.254),paint,F.CAST)
	k.box(Vector3(-.445,2.395,-1.606),Vector3(22.369,4.879,3.486),STEEL,F.TILE)
	k.box(Vector3(0.,4.955,.287),Vector3(21.715,.688,.853),stripe,F.ENAMEL)
	k.box(Vector3(0.,5.364,-.994),Vector3(21.718,.163,4.517),INK)
	k.face(Vector3(0.,5.364,1.271),X*20.737,Y*.061,ICE if after else "ac9a97",F.LIT)
	for floor_id in 2:
		var y:=7.618+4.396*floor_id
		for side in [-1.,1.]:
			var x:float=4.989*side-.32
			_office(Vector3(x,y,.016),9.562,3.879,2.96,floor_id+int(rear),side>0. if rear else side<0.,after)
			k.layer=k.fine
			for j in [-1.,1.]:
				k.beam(Vector3(x+j*4.586,y-1.871,.165),Vector3(x+j*3.016,y+1.847,.415),.113,.116,BLUE_STEEL)
			k.layer=k.structure
		k.box(Vector3(-.332,y+2.159,-.693),Vector3(21.749,.528,4.181),STEEL,F.RIB)
		k.face(Vector3(-.331,y+2.137,1.409),X*20.343,Y*.116,accent,F.ENAMEL)
	for x in [-10.411,-.337,9.746]:
		k.box(Vector3(x,9.938,.21),Vector3(.494,8.994,.876),TIN,F.ENAMEL)
		k.face(Vector3(x,9.911,.655),X*.195,Y*8.912,INK)
	_portal(Vector3(.0,.0,.399),4.886,4.034,"")
	for sx in [-1.,1.]:
		var x:float=sx*6.758
		if sx>0.:
			_shutter(Vector3(x,.0,.19),3.665,4.035,"")
		else:
			k.box(Vector3(x,2.078,.284),Vector3(4.473,3.855,.421),INK,F.ENAMEL)
			k.face(Vector3(x,1.947,.501),X*4.052,Y*3.198,"525953",F.GRILLE)
			_lamp(Vector3(x,3.887,.671),2.285,lamp)
		k.box(Vector3(sx*4.118,2.516,.535),Vector3(.693,5.071,.967),INK)
		k.face(Vector3(sx*4.118,2.755,1.029),X*.166,Y*3.814,lamp,F.LIT)
		k.face(Vector3(sx*4.118,.513,1.029),X*.462,Y*.357,accent,F.CAUTION)
		k.halo(Vector3(sx*4.118,2.214,1.218),lamp,1.197)
	k.box(Vector3(.0,15.056,-.487),Vector3(22.499,1.399,3.204),paint,F.CAST)
	k.box(Vector3(1.763,17.443,-1.),Vector3(10.483,3.846,6.285),STEEL,F.GRILLE)
	k.pop()

func _cantilevers()->void:
	# A pair of inclined stays and a folded edge beam carry each overhead
	# run. The lowest rods sit above the battle and cinematic sight lines.
	for z in [-5.7,-17.8,-12.]:
		var main:bool=z!=-12.
		var cx:float=-3.495 if main else -.995
		var span:=16.464 if main else 12.473
		k.push(Vector3(cx,9.105,z))
		k.box(Vector3.ZERO,Vector3(span,.577,2.714),STEEL,F.ENAMEL)
		k.box(Vector3(0.,.299,.0),Vector3(span+.228,.25,3.036),paint)
		for s in [-1.,1.]:
			k.box(Vector3(.0,-.354,1.314*s),Vector3(span+.128,.162,.149),TIN,F.INOX)
			k.face(Vector3(.0,.061,1.369*s),X*span*s,Y*.063,accent,F.LIT)
		if main:
			_lamp(Vector3(-.487-cx,-.463,.498),3.517,lamp)
			_lamp(Vector3(-7.53-cx,-.463,.498),2.838,lamp)
			k.beam(Vector3(-10.715-cx,-1.331,0.),Vector3(-8.152-cx,-.081,.0),.233,.219,TIN)
		else:
			_lamp(Vector3(.89-cx,-.363,.873),3.517,ICE)
		var column_x:float=(3.5 if main else -5.7)-cx
		var sweep:float=-1. if main else 1.
		k.layer=k.fine
		for s in [-1.,1.]:
			var a:=Vector3(column_x+sweep,-1.182,s*.855)
			k.beam(a,Vector3(column_x+sweep*3.017,-.351,s*.855),.162,.21,TIN)
		for n in 10:
			var x:float=span*((n+.5)*.1-.5)
			k.box(Vector3(x,-.343,.0),Vector3(.073,.119,2.564),INK)
		k.layer=k.structure
		k.pop()
	k.push(Vector3(-5.926,0.,0.),PI*.5)
	k.box(Vector3(11.581,9.521,.0),Vector3(14.629,.263,1.9),stripe)
	k.box(Vector3(11.581,9.368,.882),Vector3(14.782,.18,.16),INK)
	k.pop()

func _parapet()->void:
	k.push(Vector3(10.315,0.,-6.001),-PI*.5)
	_handrail(Vector3(-22.929,.0,.0),45.44,1.231,TIN)
	k.box(Vector3(0.,-2.574,-.144),Vector3(46.511,5.217,.64),paint)
	for i in 16:
		var x:float=(i-7.5)*2.832
		k.face(Vector3(x,.672,-.055),X*2.758,Y*.864,"284154",F.GLASS)
		k.face(Vector3(x,.168,.047),X*2.753,Y*.077,"718e9c",F.ENAMEL)
		if i%2==1:
			k.box(Vector3(x,1.527,.1),Vector3(.289,3.231,.32),STEEL)
			k.halo(Vector3(x,2.39,.419),lamp,1.026)
			k.face(Vector3(x,2.375,.274),X*.119,Y*1.222,lamp,F.LIT)
			k.layer=k.fine
			k.box(Vector3(x,.154,.068),Vector3(.489,.271,.546),INK)
			k.box(Vector3(x,3.049,.139),Vector3(.37,.126,.424),TIN)
			for s in [-1.,1.]:
				k.face(Vector3(x+.175*s,.138,.347),X*.057,Y*.071,TIN)
			k.layer=k.structure
	k.pop()

func _transit()->void:
	# A compact automated shuttle hangs from two bogies under a box girder.
	# The stations are outside the play space, leaving the view below open.
	k.push(Vector3(20.82,0.,-5.617),-PI*.5)
	k.box(Vector3(.0,6.593,.0),Vector3(112.,.828,2.411),STEEL,F.ENAMEL)
	k.box(Vector3(.0,6.998,.0),Vector3(112.,.152,2.526),TIN)
	k.face(Vector3(.0,6.622,1.209),X*112.,Y*.201,INK)
	k.face(Vector3(.0,6.263,1.212),X*112.,Y*.087,"86afa9",F.LIT)
	for i in 6:
		var x:=19.46*(i-2.5)
		k.box(Vector3(x,-7.29,-2.877),Vector3(1.243,29.218,1.722),STEEL,F.CAST)
		k.beam(Vector3(x,4.41,-2.73),Vector3(x,6.622,.0),.743,.559,BLUE_STEEL)
		k.box(Vector3(x,6.804,-1.566),Vector3(1.178,.539,3.927),STEEL)
		k.box(Vector3(x,8.588,-1.448),Vector3(.173,3.264,.194),TIN)
		if i<5:_wire(Vector3(x,10.127,-1.448),Vector3(x+19.46,10.127,-1.448),1.519,.047)
		k.box(Vector3(x,10.246,-1.448),Vector3(.22,.245,.233),STOP,F.LIT)
	k.push(Vector3(-13.572,3.835,.0))
	k.box(Vector3(.0,.0,.0),Vector3(11.716,2.935,2.622),"839394",F.ENAMEL,.266)
	k.box(Vector3(.0,-1.318,.0),Vector3(11.729,.629,2.523),INK,F.ENAMEL,.196)
	k.box(Vector3(.0,.156,.0),Vector3(11.953,1.497,2.673),DARK_C,F.GLASS,.174)
	k.face(Vector3(.0,-.798,1.317),X*11.198,Y*.276,TEAL)
	k.face(Vector3(.0,-.966,1.318),X*11.198,Y*.058,WARM,F.LIT)
	for s in [-1.,1.]:
		k.box(Vector3(3.518*s,1.741,.0),Vector3(2.615,.788,1.326),STEEL,F.GRILLE)
		k.box(Vector3(3.513*s,2.143,.0),Vector3(1.713,.768,.652),BLACK)
		k.box(Vector3(3.513*s,2.137,.503),Vector3(.647,.724,.498),BLUE_STEEL,F.INOX)
		k.face(Vector3(3.513*s,2.133,.755),X*.398,Y*.258,STEEL,F.GRILLE)
		k.box(Vector3(3.521*s,1.741,.691),Vector3(1.998,.142,.142),TIN,F.INOX)
		k.box(Vector3(3.714*s,-.199,1.364),Vector3(1.574,2.394,.117),TIN,F.ENAMEL)
		k.face(Vector3(3.714*s,.093,1.428),X*1.327,Y*1.416,DARK_C,F.GLASS)
		k.face(Vector3(3.714*s,-.202,1.439),X*.064,Y*2.339,INK)
		k.face(Vector3(3.714*s,1.137,1.336),X*.876,Y*.084,ICE,F.LIT)
		_driving_end(s)
		k.face(Vector3(s*4.915,1.073,1.317),X*.941,Y*.218,STEEL,F.GRILLE)
		k.face(Vector3(s*4.915,.179,1.344),X*.943,Y*.973,BLACK,F.GLASS)
		k.face(Vector3(s*4.915,.579,1.347),X*.809,Y*.064,"deb07b",F.LIT)
		k.face(Vector3(s*3.714,-.856,1.429),X*1.263,Y*.063,TEAL)
		k.layer=k.fine
		for door in [-1.,1.]:
			k.face(Vector3(s*3.714+.22*door,-.677,1.437),X*.132,Y*.038,BLACK)
		k.box(Vector3(s*3.714,-1.448,1.306),Vector3(1.742,.098,.339),TIN,F.INOX)
		k.layer=k.background
	for i in 4:
		var x:float=(i-1.5)*1.318
		k.face(Vector3(x,.119,1.342),X*1.217,Y*1.276,"405762",F.GLASS)
		k.face(Vector3(x,.683,1.348),X*1.176,Y*.087,"c9bb9d",F.LIT)
		k.face(Vector3(x,.163,1.349),X*1.033,Y*.729,"8b7560" if i%2 else "394d52",F.LIT if i%2 else F.GLASS)
	k.text("R2",Vector3(-4.937,-.793,1.329),.208,BONE,.741)
	k.layer=k.fine
	for i in 8:
		var x:float=(i-3.5)*.675
		k.box(Vector3(x,-1.659,1.133),Vector3(.532,.095,.213),TIN)
	k.layer=k.background
	k.pop()
	k.pop()

func _estuary()->void:
	# A slot between the high rises exposes the bridge and its channel.
	k.face(Vector3(35.,-15.76,-8.),X*128.,-Z*161.,"1d384a",F.SEA)
	_bridge(Vector3(46.78,-3.445,-8.127),-PI*.442,27.276,43.285)
	for i in 4:
		var site:Vector3=[Vector3(31.6,16.781,-35.647),Vector3(37.321,34.229,25.188),
			Vector3(66.273,11.719,-16.982),Vector3(63.957,22.471,2.996)][i]
		var h:=site.y
		k.push(Vector3(site.x,.0,site.z),-.5*PI)
		k.box(Vector3(0,h*.5-12.,-2.),Vector3(14.771,h+24.,12.8),STEEL,F.TILE)
		for level in int((h+14.)/3.514):
			var y:=h-2.339-level*3.514
			_windows(Vector3(0.,y,4.532),13.727,2.412,7,.12,"192f41")
			k.layer=k.fine
			for s in [-1.,1.]:
				k.box(Vector3(s*5.717,y,4.736),Vector3(.461,3.51,.746),TIN)
				k.push(Vector3(s*7.401,y,-2.013),s*PI*.5)
				k.face(Vector3.ZERO,X*11.472,Y*2.179,INK,F.GLASS)
				for n in 5:
					var x:float=(n-2)*2.182
					var live:=posmod(n*23+level*17+i,7)==2
					k.face(Vector3(x,.071,.031),X*1.925,Y*1.746,"d29d6e" if live else "263443",F.LIT if live else F.GLASS)
				k.pop()
			k.layer=k.background
		k.box(Vector3(0,h,-2.),Vector3(15.873,.367,13.774),stripe,F.CAST)
		k.box(Vector3(0,h+1.,-2.),Vector3(7.876,2.516,8.),TIN,F.RIB)
		k.cylinder(Vector3(-3.,h+4.,-4.),.089,8.,TIN,8)
		k.box(Vector3(-3.,h+8.2,-4.),Vector3(.316,.403,.325),STOP,F.LIT)
		if i in [0,2]:
			_marque(Vector3(0.,h-2.176,5.122),9.811,2.481,"7602" if i==0 else "HKL",WARM)
		k.pop()

func _observation()->void:
	for j in range(4):
		var h:=j*4.91-3.842
		k.box(Vector3(0.,h,.348),Vector3(51.06,.635,.846),STEEL)
		k.face(Vector3(.0,h,.781),X*50.672,Y*.154,TEAL)
		for i in 7:
			var x:=7.031*(i-3)
			k.box(Vector3(x+3.487,h+2.377,.48),Vector3(.431,4.693,.941),paint,F.CAST)
			if (i+j)%4==0:
				var word:String=["B2","B1","01","02"][j]
				k.box(Vector3(x,h+2.388,.349),Vector3(6.44,3.89,.526),"254650",F.TILE)
				_marque(Vector3(x,h+2.529,.738),4.737,1.048,word,ICE,TEAL)
				if j==1:_shower(Vector3(x,h+.33,.901))
			elif j==1 and i in [1,4]:
				_specimens(Vector3(x,h+.403,-.436))
			elif j in [0,1]:
				_office(Vector3(x,h+2.334,.377),6.262,3.472,2.554,i+j,i%3!=1,true)
			else:_windows(Vector3(x,h+2.383,.275),6.262,3.472,4,.118,"355169")
			k.face(Vector3(x,h+4.281,.497),X*5.897,Y*.127,ICE,F.LIT)
			if j==1:k.halo(Vector3(x,h+4.117,.697),ICE,1.157)

func _driving_end(sign_of_travel:float)->void:
	k.push(Vector3(5.837*sign_of_travel,0.,0.),PI*.5*sign_of_travel)
	var tint:=WARM if sign_of_travel>0. else STOP
	k.box(Vector3(.0,-.779,.276),Vector3(2.56,1.029,1.305),BLUE_STEEL,F.ENAMEL,.231)
	k.box(Vector3(.0,-1.261,.206),Vector3(2.446,.591,.994),INK,F.RUBBER,.201)
	k.face(Vector3(.0,.274,.559),X*2.391,Vector3(.0,1.618,-.784),DARK_C,F.GLASS)
	k.face(Vector3(.0,.694,.369),X*2.178,Vector3(.0,.417,-.201),BLACK)
	k.box(Vector3(.0,.716,.337),Vector3(.848,.346,.279),BLACK)
	k.text("R2",Vector3(.0,.732,.488),.252,ICE,.673,.0,true)
	k.face(Vector3(.0,-.471,.938),X*2.079,Y*.112,TEAL)
	k.face(Vector3(.0,-.936,.94),X*1.328,Y*.147,INK,F.GRILLE)
	for s in [-1.,1.]:
		var p:=Vector3(s*1.218,.0,.0)
		k.beam(p+Vector3(.0,-.534,.919),p+Vector3(.0,1.079,.169),.088,.113,BLUE_STEEL)
		var a:=p+Vector3(.0,-.48,.913)
		var b:=p+Vector3(.0,1.107,.168)
		var c:=p+Vector3(.0,-.48,.017)
		if s>0.:k.tri(a,c,b,STEEL,F.GLASS)
		else:k.tri(a,b,c,STEEL,F.GLASS)
		k.box(Vector3(.774*s,-.661,.942),Vector3(.476,.108,.074),tint,F.LIT)
		k.layer=k.fine
		k.box(Vector3(.761*s,.916,.0),Vector3(.863,.671,.328),BLUE_STEEL,F.ENAMEL,.079)
		k.beam(Vector3(.09*s,-.413,.971),Vector3(.778*s,-.097,.789),.041,.046,BLACK)
		k.layer=k.background
	k.pop()

func _shower(p:Vector3)->void:
	# Stainless eyewash bowls on a common supply. The shower down-pull
	# and flexible feed distinguish the emergency bay from a glass office.
	k.push(p)
	for s in [-1.,1.]:
		k.push(Vector3(2.241*s,.0,0.))
		k.box(Vector3(0.,1.321,.0),Vector3(1.171,2.671,.207),STEEL,F.ENAMEL)
		k.box(Vector3(0.,.063,.276),Vector3(1.282,.163,1.112),TIN,F.GRILLE)
		k.tube(Vector3(.0,.058,.376),Vector3(.0,2.448,.376),.061,BLUE_STEEL,8,F.INOX)
		k.tube(Vector3(.0,2.448,.376),Vector3(0.,2.448,.854),.061,BLUE_STEEL,8,F.INOX)
		k.tube(Vector3(0.,2.437,.854),Vector3(0.,2.255,.854),.049,TIN,10,F.INOX,true,.266)
		k.tube(Vector3(0.,.99,.717),Vector3(0.,1.15,.717),.159,TIN,12,F.INOX,true,.394)
		k.tube(Vector3(.0,1.153,.717),Vector3(.0,1.181,.717),.353,TEAL,12)
		k.layer=k.fine
		k.tube(Vector3(.335,2.421,.514),Vector3(.335,1.664,.514),.019,LIGHT,6)
		k.ring(Vector3(.334,1.542,.514),.093,.126,GOLD,10)
		for t in [-1.,1.]:
			k.tube(Vector3(.263*t,1.143,.719),Vector3(.172*t,1.281,.719),.042,TIN,7)
		k.layer=k.background
		k.pop()
	k.pop()

func _specimens(p:Vector3)->void:
	k.push(p)
	# Numbered transfer canisters with hard lines disappearing into the
	# upper cabinet, visible through gaps along the gallery railing.
	k.box(Y*.214,Vector3(5.342,.434,1.266),INK,F.RIB)
	k.box(Y*2.742,Vector3(5.337,.412,1.282),STEEL,F.GRILLE)
	for i in 4:
		k.push(X*(1.163*(i-1.5)))
		k.cylinder(Y*1.492,.442,2.066,"517078",12,F.INOX)
		for y in [.609,2.419]:
			k.cylinder(Y*y,.482,.246,STEEL,10)
			k.cylinder(Y*y,.49,.071,TIN,10,F.INOX)
		k.face(Vector3(0.,1.469,.444),X*.32,Y*1.181,"253f48",F.GLASS)
		k.face(Vector3(0.,1.596,.454),X*.111,Y*.793,"7ac4c7",F.LIT)
		k.text("0"+str(i+1),Vector3(0.,.986,.464),.166,LIGHT,.284)
		k.layer=k.fine
		for s in [-1.,1.]:
			k.tube(Vector3(.428*s,.672,.227),Vector3(.428*s,2.493,.227),.029,TIN,6,F.INOX)
		k.layer=k.background
		k.pop()
	k.pop()
