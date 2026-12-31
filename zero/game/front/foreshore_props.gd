## Demolition line, field hospital and service buildings.
extends "res://front/foreshore_kit.gd"

func highway()->void:
	k.rng.seed=8724
	for x:float in [-18.63,-9.07,8.87,27.32,31.38,38.68]:
		k.face(Vector3(x,.006,-73.),X*.182,-Z*205.,SALT,F.PAINT)
	for x:float in [-.138,.138]:
		k.face(Vector3(x,.006,-73.),X*.115,-Z*205.,"d1a44a",F.PAINT)
	for x:float in [-4.53,4.53,20.15]:
		for j in 24:
			k.face(Vector3(x,.007,12.-j*7.5),X*.155,-Z*3.15,SALT,F.PAINT)
	for z:float in [3.,-29.,-53.,-86.,-115.,-141.]:
		for s:float in SIDES:
			k.push(Vector3(s*2.28,.012,z),PI if s<.0 else .0)
			k.face(Z*.47,X*.38,-Z*2.95,SALT,F.PAINT)
			k.tri(X*-.793-Z,Z*-2.345,X*.793-Z,SALT,F.PAINT)
			k.pop()
	for z:float in [-3.,-20.,-42.,-61.,-86.,-105.,-129.]:
		k.face(Vector3(-16.25,.012,z),X*4.51,-Z*.197,CHALK,F.PAINT)
		k.face(Vector3(-16.25,.012,z+.415),X*4.51,-Z*.184,CHALK,F.PAINT)
	for j in 18:
		k.face(Vector3(-11.65,.01,6.-j*9.),X*.142,-Z*6.1,SALT,F.PAINT)
	for loc:Vector3 in [Vector3(20.,0.,-6.8),Vector3(20.,0.,-126.)]:
		k.push(loc)
		_marquee()
		k.pop()
	_checkpoint()
	_workshop()
	_crown()
	for p:Vector3 in [Vector3(1.7,.0,-12.3),Vector3(-8.3,.0,-28.),Vector3(7.1,.0,-35.),Vector3(-3.,.0,-49.),
		Vector3(22.,.0,-54.),Vector3(-13.,.0,-61.),Vector3(1.3,.0,-82.),Vector3(16.,.0,-95.),Vector3(-7.,.0,-113.),Vector3(.42,.0,-133.)]:
		k.push(p,rnd(-PI,PI))
		_crater(rnd(1.23,2.37))
		k.pop()
	if rich:
		for j in 16:
			var p:=Vector3(rnd(-16.,26.),.016,rnd(-140.,-9.))
			k.push(p,rnd(-1.3,1.3))
			for s:float in SIDES:
				for t:float in [.0,.067,.134]:
					k.face(X*(s*.8+t),X*.055,-Z*rnd(1.23,6.2),"464840",F.RUBBER)
			k.pop()
		for j in 23:
			k.push(Vector3(rnd(-17.,25.),.02,rnd(-141.,.0)),rnd(-PI,PI))
			for a in 7:
				var p:=Vector3(rnd(-1.5,1.5),rnd(.0,.027),rnd(-1.,1.))
				k.push(p,rnd(-PI,PI))
				if a<4:k.face(O,X*.207,-Z*.265,SALT,F.PAINT)
				else:k.box(O,Vector3(.179,.062,.052),SHALE)
				k.pop()
			k.pop()

func _crater(r:float)->void:
	# Irregular apron of asphalt fragments. The rim is shallow enough to
	# step over, and the dark centre is still on the surveyed walking plane.
	var count:=21 if rich else 13
	var last:=X*r
	var lip:=last*.69+Y*.175
	var core:=last*.41+Y*.027
	for i in range(1,count+1):
		var dir:=X.rotated(Y,TAU*i/count)
		var outer:=dir*r*(rnd(.792,1.21) if i<count else 1.)
		var b:=outer*.69+Y*(rnd(.072,.254) if i<count else .175)
		var c:=outer*.41+Y*.027
		k.tri(Y*.026,core,c,"222421",F.RUBBER)
		quad(core,lip,b,c,"383833",F.RUBBER)
		quad(lip,last+Y*.022,outer+Y*.022,b,["514e46","625c51","47453e"][i%3],F.CAST)
		k.tri(last+Y*.023,(outer+last)*rnd(.51,.95)+Y*.023,outer+Y*.023,"424239",F.RUBBER)
		if rich:
			k.orient(outer*rnd(1.,1.39),Basis.from_euler(Vector3(rnd(-.7,.72),rnd(-PI,PI),rnd(-.55,.55))))
			k.box(O,Vector3(rnd(.08,.52),rnd(.07,.26),rnd(.09,.41)),["625d57","494741",SHALE][i%3],F.CAST)
			k.pop()
		last=outer
		lip=b
		core=c

func cover(r:Array)->void:
	var s:=Vector3(r[2],r[4],r[3])
	match r[6]:
		"curb":
			k.box(Y*s.y*.45,Vector3(s.x,s.y*.9,s.z),CEMENT,F.CAST)
			k.box(Y*(s.y-.059),Vector3(s.x*.88,.118,s.z),STEEL)
			k.push(O,(1. if r[0]<0. else -1.)*PI*.5)
			for j in 40:
				var x:float=-78.+j*4.
				k.face(Vector3(x,.351,s.x*.5+.009),X*.34,Y*.46,SHALE)
				k.face(Vector3(x,.451,s.x*.5+.022),X*.17,Y*.123,OCHRE,F.FAIR)
				if j%3==2:k.face(Vector3(x-1.95,.326,s.x*.5+.009),X*2.92,Y*.225,SALT,F.PAINT)
			k.pop()
		"arms":
			k.box(Y*.82,s,PINE,F.RIB,.057)
			k.box(Y*1.62,Vector3(2.34,.13,.332),INK)
			k.face(Vector3(0.,1.62,.173),X*2.17,Y*.075,LAMP,F.LIT)
			k.halo(Vector3(0.,1.57,.25),LAMP,.681)
			k.push(O,PI)
			k.text("应  急",Vector3(0.,1.08,.119),.343,SALT)
			k.pop()
		"tent":_tent_side(signf(r[0]-20.))
		"jersey":_barrier(s)
		"bags":_bags(s)
		"boxes":_boxes(s)
		"genset":_generator(s)
		"bus":
			k.push(O,PI if r[0]>0. else .0)
			_coach(r[0]<.0)
			k.pop()
		"wreck":_wreck(r[1])
		"booth":_booth()
		"bay":_bay_side(signf(r[0]-18.8))
		"slip":_failure(r[0]<.0)

func _barrier(s:Vector3)->void:
	k.box(Y*.204,Vector3(s.x,.408,s.z),CEMENT,F.CAST,.082)
	k.box(Y*s.y*.619,Vector3(s.x-.088,s.y*.758,s.z*.552),CEMENT,F.CAST,.056)
	for d:float in SIDES:
		k.push(O,PI if d<.0 else .0)
		var front:=Z*(s.z*.276+.006)
		k.face(front+Y*(s.y-.244),X*(s.x-.28),Y*.309,OCHRE,F.CAUTION)
		for a:float in SIDES:
			k.face(front+Y*.561+X*(s.x*.5-.331)*a,X*.192,Y*.057,RED,F.FAIR)
			k.face(Vector3(a*s.x*.307,.093,s.z*.5+.007),X*.491,Y*.144,INK)
		k.pop()

func _bags(s:Vector3)->void:
	# Bags overlap by half a course. A continuous revetment carries the load.
	k.box(Y*.45,Vector3(s.x-.155,.89,s.z-.216),"6c6653",F.RIB)
	var n:=roundi(s.x/.924)
	for row in 4:
		var count:=n+row%2
		var span:=s.x/count
		for i in count:
			k.push(Vector3((i+.5-count*.5)*span,(row+.5)*s.y*.25,rnd(-.053,.053)),rnd(-.046,.046))
			k.box(O,Vector3(span+.012,s.y*.273,s.z-.081),["858169","91896a","726d58","a39572"][k.rng.randi()%4],F.RUBBER,.111 if rich or row==3 else .0)
			if rich:
				for d:float in SIDES:
					k.face(Vector3(.0,.0,d*(s.z*.5-.038)),X*d*(span-.232),Y*.016,"504e3f",F.RUBBER)
			k.pop()

func _boxes(s:Vector3)->void:
	k.box(Y*.118,Vector3(s.x,.236,s.z),SHALE,F.RIB)
	var w:=s.x/3.
	var h:=(s.y-.236)*.5
	for j in 3:
		for i in 2:
			k.push(Vector3(w*(j-1),.236+h*(i+.5),.0))
			k.box(O,Vector3(w-.023,h-.016,s.z-.032),PINE if (i+j)%3 else "7e7554",F.ENAMEL,.037)
			k.box(Y*(h*.5-.056),Vector3(w-.01,.066,s.z),INK)
			for d:float in SIDES:
				k.box(X*w*.368*d,Vector3(.069,h,s.z+.018),"868979")
				k.face(Z*s.z*.5*d,X*.337*d,Y*.105,SALT,F.PAINT)
				k.face(Z*(s.z*.5+.005)*d+Y*.032,X*.286*d,Y*.02,INK)
			k.pop()

func _generator(s:Vector3)->void:
	k.box(Y*.248,Vector3(s.x,.496,s.z),SHALE,F.RIB)
	k.box(Y*1.383,Vector3(s.x-.126,s.y-.496,s.z-.139),"ae753a",F.ENAMEL,.057)
	for d:float in SIDES:
		k.push(O,PI if d<.0 else .0)
		var front:=s.z*.5-.055
		for a:float in SIDES:k.box(Vector3(a*(s.x*.5-.101),1.38,front-.053),Vector3(.14,1.916,.17),SHALE)
		k.box(Vector3(-.764,1.406,front),Vector3(1.987,1.55,.103),STEEL,F.GRILLE)
		k.box(Vector3(.992,1.405,front),Vector3(1.304,1.55,.112),PINE,F.ENAMEL)
		k.face(Vector3(.991,1.915,front+.063),X*.974,Y*.315,SHALE)
		k.text("应急电源",Vector3(.991,1.915,front+.071),.185,SALT)
		k.face(Vector3(.992,1.252,front+.063),X*.941,Y*.589,INK,F.GRILLE)
		k.face(Vector3(.625,1.644,front+.066),X*.143,Y*.054,BEACON,F.LIT)
		k.pop()

func _ecg(pos:Vector3,h:float)->void:
	k.face(pos,X*h,Y*h,SALT,F.PAINT)
	k.face(pos+Z*.009,X*h*.931,Y*h*.931,GREEN,F.PAINT)
	var last:=Vector3(-.4,.0,.028)
	for a:Vector2 in [Vector2(-.222,.0),Vector2(-.152,.086),Vector2(-.071,-.217),Vector2(.027,.32),Vector2(.13,-.093),Vector2(.19,.0),Vector2(.4,.0)]:
		var pt:=Vector3(a.x,a.y,.028)
		var n:Vector3=Z.cross(pt-last).normalized()*h*.026
		var offset:=pos+last*h
		quad(offset-n,pos+pt*h-n,pos+pt*h+n,offset+n,CHALK,F.FAIR)
		last=pt

func _marquee()->void:
	var high:=4.27
	for d:float in SIDES:
		k.push(O,PI if d<.0 else .0)
		for j in 5:
			var z:=j*2.-4.
			var a:=Vector3(0.,high,z)
			var b:=Vector3(4.79,2.63,z)
			k.beam(a,b,2.,.155,"758370",F.RUBBER)
			k.beam(a-Z*.97,b-Z*.97,.097,.204,SHALE)
		var top:=Y*high+Z*5.
		var foot:=Y*2.535+Z*5.
		k.tri(foot-X*4.8,foot+X*4.8,top,"657361",F.RUBBER)
		k.tri(foot+X*4.8,foot-X*4.8,top,"4c5647",F.RUBBER)
		k.beam(foot-X*4.76,foot+X*4.76,.199,.21,SHALE)
		_ecg(Vector3(-1.45,3.082,5.04),.868)
		k.text("临时停靠",Vector3(.614,3.088,5.04),.506,CHALK)
		k.box(Vector3(.0,2.445,5.),Vector3(2.691,.071,.185),LAMP,F.LIT)
		k.halo(Vector3(.0,2.45,5.071),LAMP,.84)
		k.pop()
	k.box(Y*(high-.216),Vector3(.147,.216,10.12),STEEL)
	for z:float in [-3.,.0,3.]:
		k.box(Y*3.58+Z*z,Vector3(2.1,.132,.317),CHALK,F.LIT)
		k.beam(Y*3.58+Z*z,Y*4.1+Z*z,.04,.04,INK)
		k.halo(Y*3.43+Z*z,LAMP,1.63)

func _tent_side(d:float)->void:
	k.box(Y*1.314,Vector3(.696,2.628,9.984),"626d58",F.RUBBER)
	k.push(O,d*PI*.5)
	for j in 6:
		k.box(Vector3(j*2.-5.,1.32,.0),Vector3(.084,2.64,.794),SHALE)
		if j==5:break
		k.face(Vector3(j*2.-4.,1.627,.354),X*1.41,Y*.699,INK,F.GLASS)
		k.face(Vector3(j*2.-4.,1.989,.367),X*1.505,Y*.196,"7b8268")
		k.face(Vector3(j*2.-4.,1.587,-.354),-X*1.38,Y*.642,STEEL,F.GLASS)
	_ecg(Vector3(0.,1.636,.414),1.102)
	k.box(Vector3(0.,.403,.0),Vector3(9.99,.806,1.123),PINE,F.RIB)
	# Folded evacuation litters are lashed to the inside of each canvas wall.
	if rich:
		k.push(O,PI)
		for j in 3:
			var front:=Vector3((j-1)*2.478,1.389,.537)
			k.box(front,Vector3(2.112,.541,.109),"a9a079",F.RUBBER,.047)
			for side:float in SIDES:
				k.tube(front-X*1.166+Y*side*.267,front+X*1.166+Y*side*.267,.039,STEEL,6)
				k.box(front+X*side*.567,Vector3(.09,.696,.14),INK)
			k.box(front-Y*.396,Vector3(1.258,.164,.211),STEEL,F.GRILLE)
			k.text("0"+str(j+1),front+Z*.066,.18,INK)
		# Oxygen bottle, regulator and rescue packs stay on the tent wall.
		k.push(Vector3(4.246,1.36,.473))
		k.cylinder(O,.149,.987,STEEL,8,F.INOX)
		k.tube(Y*.423,Y*.578,.15,SALT,8,F.ENAMEL,true,.062)
		k.cylinder(Y*.615,.053,.14,INK,6)
		k.tube(Y*.628,Y*.628+Z*.081,.084,SALT,8)
		k.beam(Vector3(.0,.63,.09),Vector3(.037,.657,.09),.012,.011,RED)
		for e:float in SIDES:k.box(Y*e*.263,Vector3(.35,.062,.36),INK)
		k.pop()
		k.box(Vector3(-4.21,1.312,.524),Vector3(.84,.81,.24),GREEN,F.ENAMEL,.04)
		_ecg(Vector3(-4.21,1.319,.654),.561)
		k.beam(Vector3(-4.82,2.239,.416),Vector3(4.84,2.239,.416),.048,.042,INK)
		for j in 4:
			var lamp:=Vector3(-3.31+j*2.21,2.22,.46)
			k.box(lamp,Vector3(.65,.106,.118),SALT)
			k.face(lamp+Z*.064,X*.53,Y*.083,LAMP,F.LIT)
		k.pop()
	k.pop()

func _booth()->void:
	k.box(Y*1.754,Vector3(2.495,3.509,6.345),CEMENT,F.CAST,.063)
	k.box(Y*1.897,Vector3(2.591,1.344,6.398),INK,F.GLASS,.058)
	k.box(Y*2.97,Vector3(2.637,.47,6.384),GREEN,F.ENAMEL)
	for d:float in SIDES:
		k.push(O,PI*.5*d)
		for j in 5:k.box(Vector3((j-2)*1.55,1.9,1.289),Vector3(.092,1.371,.078),SALT)
		k.face(Vector3(0.,.67,1.257),X*6.03,Y*.365,STRIPE,F.PAINT)
		k.pop()
		k.text("值勤室",Vector3(.0,2.96,3.212*d),.32,SALT,2.,PI if d<0. else .0)
		k.face(Vector3(0.,.709,3.185*d),X*2.324*d,Y*.298,OCHRE,F.CAUTION)

func _checkpoint()->void:
	k.push(Vector3(20.,0.,-34.5))
	k.box(Y*3.85,Vector3(18.,.6,9.),SHALE,F.RIB)
	k.box(Y*4.15,Vector3(18.35,.413,9.342),GREEN,F.ENAMEL)
	k.box(Vector3(0.,4.63,4.364),Vector3(9.8,1.48,.36),INK)
	k.face(Vector3(0.,4.63,4.561),X*9.604,Y*1.247,GREEN,F.PAINT)
	k.text("港北检查站",Vector3(-1.04,4.643,4.578),.961,CHALK)
	chevron(Vector3(3.5,4.66,4.59),.79,.828,CHALK)
	for x:float in [-6.8,.613,7.4]:
		k.box(Vector3(x,3.52,4.29),Vector3(1.84,.76,.31),INK)
		k.face(Vector3(x,3.51,4.471),X*1.588,Y*.557,OCHRE if x!=.613 else OPEN,F.CAUTION if x!=.613 else F.LIT)
		for z:float in SIDES:
			k.box(Vector3(x,3.488,2.32*z),Vector3(2.5,.079,.147),LAMP,F.LIT)
			k.halo(Vector3(x,3.427,2.32*z),LAMP,1.18)
	k.pop()

func _workshop()->void:
	k.push(Vector3(18.8,0.,-65.))
	k.box(Y*4.916,Vector3(14.4,.392,12.6),INK,F.RIB)
	for d:float in SIDES:
		k.push(O,PI if d<.0 else .0)
		k.beam(Vector3(0.,6.312,0.),Vector3(7.251,5.13,0.),12.689,.27,"8d4739",F.RIB)
		k.tri(Vector3(-7.26,5.12,6.29),Vector3(7.26,5.12,6.29),Vector3(0.,6.328,6.29),STRIPE,F.RIB)
		k.box(Vector3(.0,5.107,6.198),Vector3(14.659,.446,.54),STRIPE,F.ENAMEL)
		k.box(Vector3(.0,5.226,6.419),Vector3(7.136,1.296,.304),SALT,F.ENAMEL,.095)
		k.text("检 修 平 台",Vector3(.0,5.28,6.58),.755,INK)
		for x:float in [-5.87,5.87]:
			k.box(Vector3(x,4.28,6.116),Vector3(2.232,.719,.313),GREEN)
			k.text("K-07",Vector3(x,4.26,6.28),.404,CHALK)
			k.beam(Vector3(x,3.5,4.856),Vector3(x*.61,4.735,4.856),.326,.306,STEEL)
		k.box(Vector3(0.,4.365,3.353),Vector3(10.528,.556,.607),OCHRE)
		k.face(Vector3(0.,4.364,3.677),X*10.511,Y*.21,OCHRE,F.CAUTION)
		k.box(Vector3(0.,4.034,3.353),Vector3(5.403,.133,.246),CHALK,F.LIT)
		k.halo(Vector3(0.,3.9,3.356),CHALK,2.294)
		k.pop()
	for x:float in SIDES:
		k.face(X*x*4.113+Y*.014,X*.19,-Z*15.,OCHRE,F.PAINT)
	k.pop()

func _bay_side(d:float)->void:
	k.box(Y*2.36,Vector3(1.2,4.72,10.8),CEMENT,F.CAST)
	for s:float in SIDES:
		k.push(O,s*PI*.5)
		k.face(Vector3(.0,1.427,.612),X*10.791,Y*2.835,GREEN,F.ENAMEL)
		k.face(Vector3(.0,2.712,.625),X*10.775,Y*.135,STRIPE,F.PAINT)
		k.face(Vector3(.0,3.705,.614),X*10.661,Y*1.06,INK,F.GLASS)
		for x:float in [-5.21,-2.6,.0,2.6,5.21]:
			k.box(Vector3(x,2.36,.62),Vector3(.23,4.72,.156),SHALE)
			k.face(Vector3(x,.957,.708),X*.22,Y*1.874,OCHRE,F.CAUTION)
		if d!=s:
			k.box(Vector3(1.3,1.392,.673),Vector3(2.083,2.056,.146),INK,F.GRILLE)
			k.text("维修专用",Vector3(1.3,2.02,.757),.286,CHALK)
			for j in 5:
				k.beam(Vector3(.717+j*.309,.88,.774),Vector3(.717+j*.309,1.61,.774),.082,.042,SALT,F.INOX)
			for j in 2:
				k.box(Vector3(-1.28,.926+j*.531,.712),Vector3(1.83,.436,.171),SHALE,F.RIB)
				k.box(Vector3(-1.28,.976+j*.531,.811),Vector3(.71,.04,.068),SALT)
			k.face(Vector3(-1.28,2.04,.632),X*1.953,Y*.557,INK,F.GRILLE)
			for j in 8:
				var p:=Vector3(-2.06+j*.219,2.071,.646)
				k.box(p,Vector3(.067,.316,.031),STEEL)
				k.box(p-Y*.124,Vector3(.105,.149,.054),STRIPE if j%3 else SALT)
			k.cylinder(Vector3(-4.26,1.21,.717),.151,.69,RED,8)
			k.cylinder(Vector3(-4.26,1.632,.717),.052,.153,INK,8)
			k.box(Vector3(-4.27,1.695,.717),Vector3(.34,.07,.11),INK)
			k.face(Vector3(-4.26,1.23,.872),X*.178,Y*.245,SALT)
			for y:float in [2.98,3.12]:
				k.tube(Vector3(-5.39,y,.791),Vector3(5.39,y,.791),.058,STEEL,6)
			for j in 5:k.box(Vector3(-5.21+j*2.6,3.05,.745),Vector3(.074,.31,.25),INK)
		else:k.text("运维中心",Vector3(1.3,2.,.627),.489,SALT)
		k.pop()

func _coach(first:bool)->void:
	var base:=GREEN if first else "9a542a"
	var stain:="534943"
	k.box(Y*.648,Vector3(2.313,.678,11.19),RUBBER)
	k.box(Y*1.67,Vector3(2.58,2.469,11.327),SALT,F.ENAMEL,.133)
	k.box(Y*1.074,Vector3(2.603,1.038,11.393),base,F.ENAMEL,.086)
	k.box(Y*2.168,Vector3(2.595,1.238,11.366),INK,F.RUBBER,.09)
	k.box(Y*2.934,Vector3(2.509,.199,11.087),CEMENT,F.RIB,.086)
	k.box(Vector3(.0,3.029,-1.174),Vector3(1.68,.154,3.468),STEEL,F.GRILLE,.056)
	for d:float in SIDES:
		k.push(O,PI*.5*d)
		var window:=Vector3(.0,2.18,1.305)
		for j in 9:
			var a:=window+X*(j-4)*1.236
			var scorched:=j in [2,3,7] if d>.0 else j in [0,4,5,6]
			k.face(a,X*1.146,Y*1.064,"25353a" if not scorched else RUBBER,F.GLASS if not scorched else F.RUBBER)
			if scorched:
				for n in 6:
					var p:=a+Z*.008+X*(n*.189-.568)-Y*.533
					k.tri(p,p+X*.179,p+X*rnd(.01,.154)+Y*rnd(.025,.328),"899d99",F.GLASS)
			k.box(a-X*.607,Vector3(.052,1.139,.038),STEEL)
			k.face(Vector3(a.x,1.287,1.309),X*1.215,Y*.268,"607266" if first else stain,F.RIB)
			if rich:
				k.face(Vector3(a.x,1.484,1.318),X*1.181,Y*.054,STRIPE,F.PAINT)
				k.face(Vector3(a.x,.851,1.311),X*1.179,Y*.511,base,F.ENAMEL)
				k.face(Vector3(a.x,1.035,1.317),X*.189,Y*.037,INK)
		for z:float in [-3.457,3.535]:
			k.push(Vector3(d*z,.514,1.321))
			wheel(.514,.321,STEEL,16)
			k.pop()
		if d<.0:
			k.box(Vector3(1.83,1.526,1.335),Vector3(1.396,2.391,.047),RUBBER)
			for a:float in SIDES:k.face(Vector3(1.83+.332*a,1.541,1.366),X*.555,Y*2.197,SHALE,F.GLASS)
		k.text("B07-32",Vector3(-.472,1.317,1.338),.192,CHALK)
		k.pop()
		k.push(O,PI if d<.0 else .0)
		k.box(Vector3(.0,.538,5.617),Vector3(2.601,.291,.237),STEEL,F.INOX,.036)
		k.face(Vector3(.0,2.051,5.701),X*2.376,Y*1.024,"213436",F.GLASS)
		k.face(Vector3(.0,2.696,5.705),X*2.17,Y*.249,INK)
		k.text("东  岸",Vector3(.0,2.686,5.714),.195,LAMP,1.516,.0,true)
		if d>.0:
			for s:float in SIDES:
				k.beam(Vector3(s*.639,1.51,5.715),Vector3(s*.639-.471,1.961,5.747),.024,.032,INK)
				k.beam(Vector3(s*.639-.673,1.961,5.747),Vector3(s*.639+.176,1.961,5.747),.038,.036,INK)
			k.face(Vector3(.0,1.224,5.707),X*1.433,Y*.447,INK,F.GRILLE)
		else:k.face(Vector3(.0,1.19,5.703),X*1.68,Y*.502,STEEL,F.GRILLE)
		for a:float in SIDES:
			k.face(Vector3(a*.97,.942,5.706),X*.429,Y*.276,INK)
			k.face(Vector3(a*.971,.91,5.715),X*.316,Y*.169,RED if d<.0 else LAMP,F.LIT if first and a*d>.0 else F.GLASS)
		k.pop()
	# Fire scaled paint around the breached rear glazing.
	if rich:
		for i in 37:
			var glass:=Vector3((1.58+rnd(.0,.832))*(1. if i%2 else -1.),.027,rnd(-5.,5.))
			k.tri(glass,glass+X*rnd(.035,.157),glass-Z*rnd(.046,.232),"759a9c",F.PAINT)
		for d:float in SIDES:
			k.push(O,d*PI*.5)
			for i in 31:
				var hit:=Vector3(rnd(-5.31,5.12),rnd(.596,1.316),1.325)
				k.ring(hit,.01,.048,CEMENT,6)
				k.face(hit+Z*.005,X*.049,Y*.047,RUBBER)
			k.pop()
	for i in 44:
		var p:=Vector3(rnd(-1.14,1.14),rnd(.662,2.59),5.723)
		k.tri(p,p+X*.079,p+Y*rnd(.034,.298),stain,F.RUBBER)

func _wreck(at_z:float)->void:
	var trim:String=["ad7647","687662","87765d"][0 if at_z> -50. else 1 if at_z> -90. else 2]
	_crater(1.896)
	k.box(Y*.624,Vector3(1.94,.538,5.137),RUBBER)
	k.box(Y*1.06,Vector3(2.381,.55,5.152),"464338",F.ENAMEL,.13)
	k.box(Vector3(0.,1.754,-1.037),Vector3(2.349,1.254,3.131),SHALE,F.RIB,.066)
	k.orient(Vector3(0.,1.854,.948),Basis(Z,-.048))
	k.box(O,Vector3(2.234,1.016,1.138),RUBBER,F.RUBBER,.088)
	k.box(Y*.508,Vector3(2.379,.122,1.305),"554943",F.ENAMEL,.057)
	k.pop()
	k.face(Vector3(0.,1.101,2.594),X*1.497,Y*.411,INK,F.GRILLE)
	k.box(Vector3(0.,.732,2.542),Vector3(2.456,.218,.247),INK)
	k.orient(Vector3(.138,1.584,1.8),Basis.from_euler(Vector3(-.653,-.064,-.071)))
	k.box(O,Vector3(1.541,.087,1.258),"52463e",F.RIB)
	k.pop()
	for d:float in SIDES:
		k.push(O,PI*.5*d)
		for i:float in [-1.703,-.686,1.619]:
			k.push(Vector3(-d*i,.461,1.236))
			wheel(.465,.351,SHALE)
			k.pop()
		for x:float in [-.396,.323,1.,1.745,2.443]:
			k.box(Vector3(x*d,1.791,1.184),Vector3(.076,1.179,.082),INK)
		# Dented wheel arches, scorched doors and broken safety glass.
		k.box(Vector3(-1.01*d,1.27,1.176),Vector3(.98,.52,.08),trim,F.ENAMEL)
		k.box(Vector3(-1.01*d,1.45,1.22),Vector3(.92,.065,.029),INK)
		k.box(Vector3(-.71*d,1.36,1.24),Vector3(.23,.048,.05),STEEL)
		k.box(Vector3(-.38*d,1.85,1.154),Vector3(.13,.97,.13),SHALE)
		k.beam(Vector3(-1.75*d,1.32,1.13),Vector3(-1.42*d,2.31,1.14),.094,.116,trim)
		k.beam(Vector3(-1.51*d,1.71,1.17),Vector3(-1.52*d,1.79,1.36),.054,.065,INK)
		k.box(Vector3(-1.52*d,1.8,1.38),Vector3(.206,.17,.09),STEEL)
		k.face(Vector3(1.08*d,1.85,1.193),X*2.69,Y*.159,trim,F.PAINT)
		k.face(Vector3(1.08*d,1.54,1.193),X*2.69,Y*.064,INK,F.PAINT)
		for axle:float in [-1.703,-.686,1.619]:
			k.box(Vector3(-axle*d,.993,1.21),Vector3(.889,.148,.147),INK)
		if rich:
			for j in 5:
				var edge:=Vector3(-d*(.52+j*.158),2.273,1.127)
				k.tri(edge-X*.098,edge-Y*(.095+.039*(j*7%5)),edge+X*.061,STEEL,F.GLASS)
				var vent:=Vector3(1.369*d+j*.092,2.091,1.184)
				k.face(vent,X*.043,Y*.167,INK)
			for j in 9:
				var hole:=Vector3(d*(.314+fposmod(17.37*j,1.94)),1.51+fposmod(2.45*j,.77),1.211)
				k.face(hole,X*.112,Y*.109,"443b32")
				k.face(hole+Z*.004,X*.061,Y*.063,RUBBER)
		k.pop()
		k.box(Vector3(d*.93,1.091,2.57),Vector3(.36,.29,.105),INK)
		k.face(Vector3(d*.93,1.086,2.629),X*.265,Y*.194,STEEL if d<0. else "977444",F.GLASS)
		k.box(Vector3(d*.89,.947,-2.597),Vector3(.38,.24,.102),"622b1f",F.ENAMEL)
		k.box(Vector3(d*.625,1.793,-2.603),Vector3(1.12,1.04,.053),INK,F.GRILLE)
		k.box(Vector3(d*.626,1.977,-2.637),Vector3(.827,.429,.036),STEEL,F.GLASS)
		k.box(Vector3(d*.222,1.521,-2.649),Vector3(.174,.063,.051),CEMENT)
		k.beam(Vector3(d*.792,1.33,2.46),Vector3(d*.742,1.959,1.29),.122,.083,trim)
	k.box(Vector3(.0,.701,-2.596),Vector3(2.39,.195,.18),INK)
	for j in 7:
		k.box(Vector3(-.646+.216*j,1.097,2.608),Vector3(.044,.337,.052),STEEL)
	k.box(Vector3(-.199,.709,2.685),Vector3(.71,.176,.063),CEMENT)
	k.box(Vector3(.0,2.358,-1.203),Vector3(2.1,.14,2.36),INK,F.GRILLE)
	for j in 3:
		k.box(Vector3(.0,2.434,-.36-j*.82),Vector3(2.32,.093,.093),STEEL)
	k.halo(Vector3(0.,1.62,1.915),STRIPE,1.8)
	for j in 22:
		var a:=X.rotated(Y,j*TAU/22.)
		var b:=X.rotated(Y,(j+1)*TAU/22.)
		var p:=Y*.017+Z*1.671
		k.tri(p,p+a*rnd(2.096,3.264),p+b*2.382,"322d28",F.RUBBER)
		if rich:
			k.push(p+a*rnd(2.098,3.293),rnd(-PI,PI))
			k.box(O,Vector3(.112,.112,rnd(.098,.298)),INK,F.RUBBER)
			k.pop()

func _failure(west:bool)->void:
	k.push(O,PI if not west else .0)
	k.box(Y*.686,Vector3(5.8,1.353,4.35),"7a766b",F.CAST,.149)
	k.orient(Vector3(.0,1.581,.0),Basis.from_euler(Vector3(-.159,.025,-.054)))
	k.box(O,Vector3(5.641,.703,4.17),"a39e8f",F.CAST,.126)
	k.box(Y*.533,Vector3(4.735,.463,3.267),"665d51",F.RIB)
	k.pop()
	k.orient(Vector3(.0,2.547,-.183),Basis.from_euler(Vector3(.113,-.032,.201)))
	k.box(O,Vector3(5.707,.776,3.259),CEMENT,F.CAST,.084)
	k.face(Z*1.638,X*5.361,Y*.281,STRIPE,F.PAINT)
	k.pop()
	for i in 16:
		var p:=Vector3(rnd(-2.41,2.41),2.,rnd(-1.4,1.6))
		k.beam(p,p+Vector3(rnd(-.25,.452),rnd(.813,2.213),rnd(-.62,.62)),.043,.043,"633f31")
	for i in 38:
		var p:=Vector3(rnd(-2.715,2.715),rnd(.41,2.086),rnd(-1.874,1.874))
		k.orient(p,Basis.from_euler(Vector3(rnd(-.794,.69),rnd(-.751,.796),rnd(-.7,.975))))
		k.box(O,Vector3(rnd(.32,1.547),.531,rnd(.547,1.067)),["817869","645e55",CEMENT][i%3],F.CAST)
		k.pop()
	k.pop()

func _crown()->void:
	# A fractured cantilever, still hanging above the retreat lane.
	k.push(Vector3(-10.832,0.,-15.748))
	k.cylinder(Y*4.538,.225,9.076,STEEL,10)
	k.beam(Y*8.835,Vector3(9.513,7.458,.0),.329,.375,STEEL)
	k.beam(Y*7.78,Vector3(9.513,6.403,.0),.329,.186,INK)
	for j in 8:
		var a:=Vector3(j*1.176,8.835-j*.171,.0)
		k.beam(a-Y*1.055,a+X*1.176-Y*.171,.14,.127,STEEL)
	k.orient(Vector3(3.75,7.895,.217),Basis(Z,-.144))
	k.box(O,Vector3(6.47,2.466,.256),SALT,F.ENAMEL,.067)
	k.face(Z*.136,X*6.27,Y*2.281,GREEN,F.ENAMEL)
	k.text("东  岸",Vector3(.824,.215,.15),.985,CHALK)
	k.text("单向放行",Vector3(.806,-.775,.15),.397,CHALK)
	_ecg(Vector3(-1.937,.0,.151),1.594)
	for j in 23:
		var p:=Vector3(rnd(-.81,2.942),rnd(-1.1,1.063),.166)
		k.tri(p,p+X*.147,p+Y*rnd(.029,.158),INK,F.RUBBER)
	k.pop()
	k.orient(Vector3(8.14,6.3,.159),Basis(Z,-.88))
	k.box(O,Vector3(2.458,1.504,.223),GREEN)
	k.text("B07",Z*.12,.817,SALT)
	k.pop()
	k.pop()
	# The intake portal remains open to the evacuation and tracked lanes.
	k.push(Vector3(0.,0.,-152.))
	for x:float in [-16.55,-8.,8.,16.55,25.]:
		k.box(Vector3(x,4.,-7.),Vector3(5.32,8.,14.),CEMENT,F.CAST)
		k.face(Vector3(x,3.,.012),X*5.26,Y*1.83,GREEN if absf(x)==8. else SHALE,F.PAINT)
		k.box(Vector3(x,4.38,.09),Vector3(5.17,.27,.38),STEEL)
		k.box(Vector3(x,4.29,.27),Vector3(1.49,.13,.21),LAMP,F.LIT)
		k.face(Vector3(x,5.116,.04),X*3.62,Y*.81,INK,F.GRILLE)
		for d:float in SIDES:
			k.box(Vector3(x+d*2.46,3.,.112),Vector3(.22,5.82,.224),SHALE)
			k.box(Vector3(x+d*2.46,2.72,.242),Vector3(.19,.37,.091),OCHRE,F.FAIR)
			k.box(Vector3(x+d*2.46,4.84,.22),Vector3(.26,.19,.18),STEEL)
			k.box(Vector3(x+d*2.46,1.54,.22),Vector3(.26,.19,.18),STEEL)
		k.face(Vector3(x,.733,.017),X*5.243,Y*.436,OCHRE,F.CAUTION)
		if absf(x)==8.:
			k.text("B07" if x<.0 else "K-07",Vector3(x,3.,.034),.98,SALT)
		else:
			k.face(Vector3(x,3.,.026),X*4.14,Y*1.27,INK,F.GRILLE)
			for j in 6:k.box(Vector3(x-1.66+j*.67,3.,.066),Vector3(.137,1.47,.233),STEEL)
	k.box(Vector3(4.5,6.9,-12.18),Vector3(48.02,2.2,25.),SHALE,F.CAST)
	k.box(Vector3(4.5,7.951,.385),Vector3(48.3,.496,.96),CEMENT,F.CAST)
	k.text("东  岸",Vector3(0.,6.706,.369),1.258,SALT)
	for x:float in [.0,-12.285,12.285,20.67]:
		k.box(Vector3(x,5.418,.38),Vector3(1.91,.695,.35),INK)
		for d:float in SIDES:
			var p:=Vector3(x,5.231,.576)
			k.beam(p,p+Y*.39+X*.46*d,.072,.119,OPEN,F.LIT)
		for z:float in [-1.,-6.,-11.,-16.]:
			k.box(Vector3(x,5.71,z),Vector3(2.39,.147,.214),CHALK,F.LIT)
			k.halo(Vector3(x,5.62,z),LAMP,.852)
	k.box(Vector3(1.,3.,-22.),Vector3(44.,6.1,.71),INK,F.ROLLER)
	k.pop()
