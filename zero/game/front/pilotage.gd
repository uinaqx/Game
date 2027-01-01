## The pilot station. The glass watch room splits the two sight pictures.
## Even the diagonal from one parapet to the opposite red post stays clear.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const O:=Vector3.ZERO
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const ROAD_X:=18.5
const ROAD_Y:=-3.25
const HINGE:=Vector3(15.22,ROAD_Y+1.2,-102.)
const RELAY:=[Vector3(-4.85,0.,-40.1),Vector3(4.85,0.,-40.1)]
const SIGHTS:=[Vector3(-2.1,0.,0.),Vector3(2.1,0.,0.)]
const WINCH:=[Vector3(8.3,0.,-97.),Vector3(11.1,0.,-97.)]
const RED_POSTS:=[Vector3(-10.,0.,-73.),Vector3(10.,0.,-73.)]
const BLUE_POSTS:=[Vector3(-4.,0.,-110.),Vector3(4.,0.,-110.)]

# x, z, width, depth, height, impact material, assembly.
const DECK:=[
	[-2.1,-1.32,2.46,.62,.87,"concrete","sill"],
	[ 2.1,-1.32,2.46,.62,.87,"concrete","sill"],
	[-6.8, .94,2.46,4.24,3.72,"steel","vent"],
	[ 6.8, .94,2.46,4.24,3.72,"steel","vent"],
	[-10.8,-8.8,4.12,1.36,1.13,"steel","reel"],
	[7.85,-12.1,4.7,1.76,1.12,"steel","duct"],
	[-7.2,-19.,3.2,4.5,2.73,"steel","vent"],
	[9.83,-23.,4.9,2.9,2.78,"steel","pump"],
	[-10.1,-28.2,4.9,2.9,2.78,"steel","pump"],
	[9.73,-34.9,4.12,1.36,1.13,"steel","reel"],
	[0.,-40.3,7.,4.6,4.63,"steel","watch"],
	[-10.7,-42.7,3.2,4.5,2.73,"steel","vent"],
	[-4.85,-41.4,2.46,.62,.87,"concrete","sill"],
	[ 4.85,-41.4,2.46,.62,.87,"concrete","sill"],
	[11.08,-49.3,3.2,4.5,2.73,"steel","vent"],
	[-11.36,-54.4,3.62,1.76,1.12,"steel","duct"],
	[.0,-57.4,3.36,1.36,1.13,"steel","reel"],
	[11.87,-64.,3.25,1.76,1.12,"steel","duct"],
	[-10.,-75.5,4.56,1.86,3.39,"steel","red"],
	[ 10.,-75.5,4.56,1.86,3.39,"steel","red"],
	[-8.,-82.4,4.1,1.36,1.13,"steel","reel"],
	[ .0,-84.,3.2,1.76,1.12,"steel","duct"],
	[9.14,-85.7,4.9,2.9,2.78,"steel","pump"],
	[-9.91,-92.7,3.2,4.5,2.73,"steel","vent"],
	[9.7,-99.1,5.54,1.92,1.63,"steel","winch"],
	[-8.63,-102.4,4.1,1.76,1.12,"steel","duct"],
	[ -4.,-112.5,4.56,1.86,3.39,"steel","blue"],
	[  4.,-112.5,4.56,1.86,3.39,"steel","blue"],
	[10.,-116.6,4.12,1.36,1.13,"steel","reel"]
]

static func plan()->Dictionary:
	var blocks:=[]
	var canopies:=[]
	for r:Array in DECK:
		var span:=Vector2(r[2],r[3])
		blocks.append({"rect":Rect2(Vector2(r[0],r[1])-span*.5,span),"h":r[4],"type":r[5]})
		if r[6] in ["red","blue"]:
			canopies.append(AABB(Vector3(r[0]-2.37,2.97,r[1]+.93),Vector3(4.74,.42,2.92)))
	return {
		"name":"引航楼","operation":true,"site":20,
		"bounds":Rect2(-14.,-124.,28.,134.),"slab":Rect2(-14.34,-125.,28.68,136.),
		"spawn":Vector3(0.,0.,4.),"exit":Vector3(1.,0.,-122.),"gate_x":1.,
		"blocks":blocks,"fenders":canopies,"relay":RELAY,
		# Leave the observation walk empty. Old saves use bits 6/7 for the
		# blue pair, then 8..13 for the team defending the winch.
		"tickets":[0,1,6,7,8,9,10,11,12,13],
		"groups":[RED_POSTS,
			BLUE_POSTS,
			[Vector3(7.3,0.,-78.),Vector3(-8.95,0.,-79.7),Vector3(-7.8,0.,-89.),
			Vector3(9.8,0.,-92.4),Vector3(8.3,0.,-106.),Vector3(-9.,0.,-116.)]],
		"snipers":[0,1,6,7],
		"stations":[SIGHTS,WINCH],
		"handles":[[Vector3(-2.1,.855,-1.01),Vector3(2.1,.855,-1.01)],
			[Vector3(8.3,1.29,-97.97),Vector3(11.1,1.29,-97.97)]],
		"ground":"4c5062","sky":"151232","horizon":"70577e","sun":"9bade2",
		"sun_dir":Vector3(-.53,.334,-.83),"fog":.00475,"wet":true,"weather":"clear"
	}

const NIGHT:="161824"
const TAR:="242737"
const TIN:="3c495a"
const GREY:="7d8997"
const INOX:="c6c7bb"
const BONE:="eee3c7"
const OCEAN:="1d4055"
const JADE:="286779"
const BRICK:="822d23"
const RUST:="a44928"
const RED:="dc4224"
const GOLD:="ec9d26"
const PEARL:="fff1cc"
const SODIUM:="ffbd62"
const WHITE:="bcf3ff"
const MINT:="50e9bf"
const STOP:="ff301f"
const SKY_BLUE:="27beff"
const TIDE:=-12.5
const GUARD:="5c616f"
var k:Kit
var detail:bool

func build(kit:Kit,layout:Dictionary)->void:
	k=kit
	detail=k.tier>0
	for i in DECK.size():
		var b:Dictionary=layout.blocks[i]
		var rect:Rect2=b.rect
		var p:=rect.get_center()
		k.push(Vector3(p.x,0.,p.y))
		match DECK[i][6]:
			"sill":_parapet(i<2)
			"red","blue":_post(DECK[i][6]=="red",p.x<0.)
			"watch":_watch()
			"vent":_vent(rect.size,b.h)
			"pump":_pump()
			"reel":_reel(rect.size.x)
			"duct":_duct(rect.size.x)
			"winch":_winch()
		k.pop()
	_roof()
	_lift()
	k.layer=k.background
	_lane()
	_waterfront()
	_skyline()
	assert(k.frame==Transform3D.IDENTITY)
	k.layer=k.structure
	k=null

func _plate(p:Vector3,w:float,h:float,word:String,paint=OCEAN,letters=BONE,lit:=false)->void:
	k.box(p,Vector3(w,h,.05),paint,F.ENAMEL)
	k.text(word,p+Z*.031,.6*h,letters,w*.86,0.,lit)
	if not detail:return
	for side:float in SIDES:
		k.face(p+Vector3(side*(w*.5-.036),0.,.027),X*.018,Y*.021,INOX)

func _lamp(p:Vector3,w:float,tint,radius:float)->void:
	k.box(p,Vector3(w+.11,.187,.161),TAR,F.ENAMEL)
	k.box(p+Z*.086,Vector3(w,.103,.045),tint,F.LIT)
	k.halo(p+Z*.135,tint,radius)
	if detail:
		k.box(p+Vector3(.0,.098,.064),Vector3(w+.145,.023,.215),TIN)
		for s:float in SIDES:k.box(p+Vector3(w*.399*s,.0,.118),Vector3(.021,.17,.024),GREY)

# Rust creeps down from flange joints, with dry edges around the rivets.
func _weep(p:Vector3,length:float)->void:
	if not detail:return
	for j in 5:
		var at:=p+X*k.rng.randf_range(-.063,.063)
		var w:=k.rng.randf_range(.003,.022)
		k.tri(at-X*w-Y*length*k.rng.randf_range(.11,1.),at+X*w,at-X*w,"78452f" if j%2 else "906048")
	k.tube(p,p+Z*.017,.027,GREY,6)

func _parapet(first:bool)->void:
	var trim:=GOLD if first else SKY_BLUE
	k.box(Y*.346,Vector3(2.38,.693,.558),"939289",F.CAST,.041)
	k.box(Y*.067,Vector3(2.46,.134,.62),TIN,F.STEEL,.021)
	k.box(Y*.717,Vector3(2.46,.084,.61),TAR)
	k.box(Y*.776,Vector3(2.43,.07,.58),JADE,F.ENAMEL,.018)
	k.box(Vector3(.0,.804,.005),Vector3(1.13,.121,.413),NIGHT,F.RUBBER,.041)
	k.box(Vector3(.0,.575,.281),Vector3(2.29,.091,.014),trim,F.PAINT)
	# Always keep the hand targets visible on the battery preset.
	if not detail:k.layer=k.background
	k.tube(Vector3(-.213,.837,.31),Vector3(.213,.837,.31),.032,INOX,10 if detail else 6,F.INOX)
	for side:float in SIDES:
		k.box(Vector3(side*1.016,.424,.0),Vector3(.13,.795,.59),TIN,F.ENAMEL)
		k.box(Vector3(side*.195,.782,.284),Vector3(.061,.15,.073),INOX,F.INOX)
		k.box(Vector3(side*.946,.803,.0),Vector3(.451,.128,.517),TIN,F.STEEL,.031)
		k.box(Vector3(side*.946,.817,.261),Vector3(.239,.047,.008),SODIUM if first else WHITE,F.LIT)
		if not detail:continue
		k.box(Vector3(side*.715,.322,.284),Vector3(.367,.23,.008),"c7c0ac",F.PAINT)
		for j in 3:k.face(Vector3(side*.715,.365-.042*j,.29),X*(.143+.034*j),Y*.016,TAR)
		_weep(Vector3(side*1.016,.588,.301),.36)
		for j in 5:k.face(Vector3((.51+j*.042)*side,.869,.055),X*.013,-Z*(.226 if j%2 else .12),INOX)
	if not detail:k.layer=k.structure
	_plate(Vector3(.0,.322,.286),.732,.243,"检 修 平 台",OCEAN,PEARL)
	k.halo(Vector3(.0,.76,.6),SODIUM if first else WHITE,.49)

# Cantilevered steel hoods keep the shooter silhouetted against the lit
# rear wall without putting a post, window pane or wire in front of them.
func _post(first:bool,left:bool)->void:
	var enamel:=RED if first else JADE
	var light:=STOP if first else SKY_BLUE
	var number:=("01" if left else "02") if first else ("03" if left else "04")
	k.box(Vector3(.0,1.48,-.043),Vector3(4.5,2.96,1.744),OCEAN,F.RIB,.047)
	k.box(Y*.21,Vector3(4.56,.42,1.86),TIN,F.CAST)
	k.box(Vector3(.0,1.617,.837),Vector3(3.74,2.289,.127),TAR)
	k.face(Vector3(.0,1.614,.905),X*3.57,Y*2.126,"edc28d" if first else "b5cbd6",F.FAIR)
	for s:float in SIDES:
		k.box(Vector3(s*1.165,1.59,.901),Vector3(.069,2.24,.053),TIN)
		k.box(Vector3(s*2.078,1.654,.894),Vector3(.282,2.63,.071),enamel,F.ENAMEL)
		k.box(Vector3(s*2.092,1.763,.938),Vector3(.089,1.574,.039),light,F.LIT)
		k.box(Vector3(s*2.124,1.54,-.92),Vector3(.151,3.034,.04),TIN)
		k.box(Vector3(s*2.268,.831,.0),Vector3(.03,.153,1.729),enamel)
		if detail:
			for j in 7:k.box(Vector3(s*1.495,.812+.258*j,.917),Vector3(.48,.027,.019),GREY)
			_weep(Vector3(s*1.165,1.932,.93),.543)
	k.box(Vector3(.0,3.18,1.45),Vector3(4.74,.42,4.8),TIN,F.STEEL,.042)
	k.box(Vector3(.0,3.312,1.45),Vector3(4.74,.071,4.805),enamel,F.ENAMEL)
	k.box(Vector3(.0,3.118,3.864),Vector3(4.417,.117,.036),light,F.LIT)
	k.box(Vector3(.0,3.578,2.566),Vector3(2.82,.406,.828),TAR,F.GRILLE)
	k.box(Vector3(.0,3.804,2.566),Vector3(2.97,.083,.933),INOX)
	k.box(Vector3(.0,3.601,2.982),Vector3(2.562,.253,.036),light,F.LIT)
	k.halo(Vector3(.0,3.61,3.946),light,1.75)
	k.cylinder(Vector3(.0,3.944,2.566),.267,.23,NIGHT,12)
	k.cylinder(Vector3(.0,4.191,2.566),.206,.351,light,12,F.LIT)
	k.cylinder(Vector3(.0,4.388,2.566),.239,.061,TIN,12)
	k.text(number,Vector3(.0,1.255,-.928),.79,INOX,1.58,PI)
	k.box(Vector3(.0,2.935,2.172),Vector3(3.11,.08,.229),PEARL,F.LIT)
	k.halo(Vector3(.0,2.809,1.677),PEARL,1.73)
	for s:float in SIDES:
		var p:=Vector3(s*1.835,3.611,3.342)
		k.box(p,Vector3(.913,.77,.224),enamel,F.ENAMEL)
		k.text(number,p+Z*.117,.453,PEARL,.737,0.,true)
		k.box(Vector3(s*2.112,2.92,2.279),Vector3(.219,.153,2.946),GREY)
		if detail:
			k.box(Vector3(s*2.112,2.824,2.279),Vector3(.331,.04,2.946),TAR)
			k.box(Vector3(s*1.914,3.411,.36),Vector3(.44,.102,.451),GREY)
			k.tube(Vector3(s*1.914,3.411,.36),Vector3(s*1.914,5.42,.36),.023,GREY,6)
	_plate(Vector3(.0,2.486,.928),1.68,.362,"值勤室",TAR,PEARL)

func _watch()->void:
	k.box(Y*2.156,Vector3(6.89,4.3,4.47),OCEAN,F.ENAMEL,.117)
	k.box(Y*.32,Vector3(7.,.64,4.6),GUARD,F.CAST,.036)
	k.box(Y*4.453,Vector3(7.,.354,4.6),TIN,F.ENAMEL,.051)
	for i in 4:
		k.push(O,i*PI*.5)
		var edge:=2.237 if i%2==0 else 3.446
		var width:=6.6 if i%2==0 else 4.211
		k.box(Vector3(.0,2.668,edge),Vector3(width,1.656,.035),NIGHT)
		for pane in 5:
			var x:=width*(pane-2)/5.
			var tone:="755847" if (i+pane)%7==0 else "223148"
			k.face(Vector3(x,2.674,edge+.022),X*(width*.2-.051),Y*1.583,tone,F.GLASS)
			if detail:
				k.face(Vector3(x,3.224,edge+.024),X*(width*.2-.248),Y*.043,"ab946b",F.FAIR)
				k.face(Vector3(x-.103,2.47,edge+.026),X*.022,Y*.896,TAR)
		k.box(Vector3(.0,1.83,edge+.021),Vector3(width+.113,.122,.065),INOX)
		k.box(Vector3(.0,1.607,edge+.021),Vector3(width+.096,.146,.053),GOLD)
		k.box(Vector3(.0,4.317,edge+.027),Vector3(width+.173,.063,.047),GOLD)
		if i%2==0:
			_plate(Vector3(0.,3.885,edge+.023),2.97,.582,"监控中心",OCEAN,PEARL,true)
			for s:float in SIDES:
				var p:=Vector3(s*2.18,3.885,edge+.028)
				k.face(p-Y*.199,X*.135,Y*.404+X*s*.44,SODIUM,F.LIT)
				k.face(p+Y*.199,-X*.135,-Y*.404+X*s*.44,SODIUM,F.LIT)
				k.halo(p+Z*.16,SODIUM,1.14)
				k.box(Vector3(s*2.881,1.221,edge+.046),Vector3(.09,1.12,.03),SODIUM,F.LIT)
				k.halo(Vector3(s*2.881,1.194,edge+.087),SODIUM,1.33)
		else:
			_plate(Vector3(-.174,1.179,edge+.029),1.127,.349,"检 修 平 台")
			if detail:
				for j in 4:k.box(Vector3(-1.66+.093*j,1.109,edge+.033),Vector3(.033,.839,.037),INOX)
				k.box(Vector3(1.536,1.106,edge+.019),Vector3(.704,.735,.057),TIN,F.GRILLE)
		k.pop()
	k.box(Y*4.717,Vector3(2.89,.196,1.533),TAR,F.GRILLE)
	k.box(Y*4.957,Vector3(2.307,.322,1.174),GREY,F.ENAMEL)
	k.cylinder(Y*5.433,.22,.667,TIN)
	for s:float in SIDES:
		k.tube(Vector3(s*1.068,5.12,.0),Vector3(s*.13,5.72,.0),.049,INOX,8)

func _vent(size:Vector2,h:float)->void:
	var w:=size.x
	var d:=size.y
	k.box(Y*(h*.5),Vector3(w-.161,h-.129,d-.149),OCEAN,F.STEEL,.06)
	k.box(Y*.16,Vector3(w,.32,d),GUARD,F.CAST)
	k.box(Y*(h-.081),Vector3(w,.162,d),GREY,F.ENAMEL)
	k.box(Y*(h-.243),Vector3(w-.094,.146,d-.094),GOLD)
	for i in 4:
		k.push(O,i*PI*.5)
		var front:=i%2==0
		var width:=w if front else d
		var z:=(d if front else w)*.5-.067
		k.box(Vector3(.0,h*.53,z),Vector3(width-.531,h-.967,.037),TAR,F.GRILLE)
		k.box(Vector3(.0,h*.531,z+.03),Vector3(.132,h-.946,.037),JADE)
		if detail:
			var rows:=roundi(h*2.25)
			for row in rows:
				var y:=.628+(h-1.144)*row/(rows-1.)
				k.box(Vector3(.0,y,z+.024),Vector3(width-.544,.041,.047),GREY)
			for s:float in SIDES:
				k.box(Vector3(s*(width*.5-.196),h*.5,z+.016),Vector3(.083,h-.57,.064),JADE,F.ENAMEL)
				_weep(Vector3(s*(width*.5-.196),h-.436,z+.05),.637)
		if front:
			_plate(Vector3(-.395,1.49,z+.052),.786,.4,"风阀",TAR,PEARL)
		elif h>3.:
			k.box(Vector3(.0,2.148,z+.045),Vector3(2.292,1.382,.061),OCEAN,F.ENAMEL)
			k.text("北  港",Vector3(.0,2.254,z+.084),.509,BONE,1.83)
			k.text("检 修 平 台",Vector3(.0,1.824,z+.084),.166,INOX)
			_lamp(Vector3(.0,3.014,z+.06),1.121,SODIUM,1.831)
		k.pop()

func _pump()->void:
	k.box(Y*.119,Vector3(4.9,.238,2.9),GUARD,F.CAST)
	k.box(Y*1.452,Vector3(4.73,2.384,2.73),TIN,F.RIB)
	k.box(Y*2.671,Vector3(4.9,.218,2.9),JADE)
	for s:float in SIDES:
		k.push(O,PI if s>0. else .0)
		for j in 2:
			var p:=Vector3(-1.184+2.368*j,1.431,1.38)
			k.box(p,Vector3(2.117,2.214,.041),OCEAN,F.ENAMEL)
			k.box(p+Y*.418+Z*.027,Vector3(1.915,.63,.031),NIGHT,F.GRILLE)
			k.box(p-Y*.716+Z*.027,Vector3(2.113,.145,.031),GOLD,F.CAUTION)
			_plate(p+Z*.04-Y*.172,1.09,.329,"海水泵" if j else "应急电源")
			if detail:
				k.box(p+Vector3(.854,-.266,.054),Vector3(.059,.297,.044),INOX)
				_weep(p+Vector3(-.861,.016,.042),.416)
		k.box(Vector3(2.371,1.419,.0),Vector3(.088,1.949,2.149),TAR,F.GRILLE)
		if detail:
			for j in 6:k.box(Vector3(2.425,.6+.324*j,.0),Vector3(.058,.068,2.171),GREY)
		k.pop()
	_lamp(Vector3(.0,2.604,1.484),1.295,SODIUM,1.59)

func _duct(w:float)->void:
	k.box(Y*.503,Vector3(w-.12,.967,1.619),GREY,F.INOX,.057)
	k.box(Y*.1,Vector3(w,.2,1.76),TAR)
	k.box(Y*1.027,Vector3(w,.186,1.76),TIN,F.ENAMEL,.036)
	for s:float in SIDES:
		for x:float in [.129,.419]:
			k.box(Vector3(w*x*s,.611,.0),Vector3(.125,.881,1.703),JADE,F.ENAMEL)
			_weep(Vector3(w*x*s,.814,.856),.432)
		k.box(Vector3((w*.5-.05)*s,.607,.0),Vector3(.053,.633,1.25),TAR,F.GRILLE)
	k.box(Vector3(.0,.577,.812),Vector3(w-.128,.124,.015),GOLD,F.PAINT)
	_plate(Vector3(.0,.61,.826),.663,.293,"管廊",TAR,PEARL)

func _reel(w:float)->void:
	k.box(Y*.111,Vector3(w,.222,1.36),TAR)
	k.box(Y*.151,Vector3(w+.005,.091,1.364),GOLD,F.CAUTION)
	for i in 3:
		var p:=Vector3(w*(i-1)/3.,.647,.0)
		k.tube(p-X*w*.134,p+X*w*.134,.391,NIGHT,12,F.RUBBER)
		if detail:
			for j in 12:
				var a:=p+X*((j-6)*w*.022)
				k.tube(a,a+X*.054,.402,TAR,12,F.RUBBER,false)
		for s:float in SIDES:
			var axis:=p+X*s*w*.134
			k.tube(axis,axis+s*X*.057,.483,RED if i==1 else JADE,14,F.ENAMEL)
			k.beam(axis+s*X*.038,axis+s*X*.038-Y*.447+Z*.569,.112,.104,GREY)
			k.beam(axis+s*X*.038,axis+s*X*.038-Y*.447-Z*.569,.112,.104,GREY)
			k.tube(axis,axis+s*X*.125,.089,INOX,10,F.INOX)

# The latching handles stay fixed while the two motor drums wind the cable.
# Their centres are also the world-space targets of the two operators.
func _winch()->void:
	k.box(Y*.103,Vector3(5.54,.206,1.92),TIN,F.CAST,.027)
	k.box(Vector3(0.,.308,.0),Vector3(5.39,.272,1.823),TAR,F.STEEL,.053)
	k.box(Vector3(0.,.318,.918),Vector3(5.261,.133,.023),GOLD,F.CAUTION)
	k.box(Vector3(0.,.815,-.64),Vector3(5.18,.947,.516),JADE,F.GRILLE)
	for s:float in SIDES:
		k.push(X*1.4*s)
		for sign_x:float in SIDES:
			var p:=Vector3(.823*sign_x,.978,-.121)
			k.box(p-Y*.058,Vector3(.171,1.047,1.231),JADE,F.ENAMEL,.031)
			k.tube(p-X*.144,p+X*.144,.281,TIN,16,F.STEEL)
			k.tube(p-X*.164,p+X*.164,.184,INOX,12,F.INOX)
			k.box(p+Vector3(.0,.495,.0),Vector3(.21,.121,1.267),GOLD,F.PAINT)
			if detail:
				k.beam(p+Vector3(-.036,.138,.35),p+Vector3(-.036,-.438,.79),.094,.16,TIN)
				for j in 4:
					var bolt:=p+Vector3(.0,.194-.228*j,.616)
					k.tube(bolt,bolt+Z*.031,.038,INOX,6,F.INOX)
		k.box(Vector3(0.,.929,.661),Vector3(1.276,1.128,.352),OCEAN,F.ENAMEL,.05)
		k.box(Vector3(0.,1.439,.672),Vector3(1.339,.137,.391),GOLD,F.ENAMEL,.023)
		if not detail:k.layer=k.background
		k.box(Vector3(0.,1.231,.846),Vector3(.618,.426,.036),NIGHT)
		for sign_x:float in SIDES:
			var p:=Vector3(.201*sign_x,1.157,.877)
			k.box(p,Vector3(.112,.186,.042),INOX,F.INOX)
			k.tube(p,p+Vector3(0.,.133,.253),.031,INOX,9,F.INOX)
		var grip:=Vector3(0.,1.29,1.13)
		k.tube(grip-X*.259,grip+X*.259,.048,RED,12,F.ENAMEL)
		k.tube(grip-X*.141,grip+X*.141,.051,TAR,12,F.RUBBER)
		k.box(Vector3(.46,1.184,.854),Vector3(.192,.254,.056),TAR)
		if not detail:k.layer=k.structure
		_plate(Vector3(0.,.801,.842),.816,.239,"01" if s<.0 else "02",TAR,BONE)
		if detail:
			k.face(Vector3(.0,.584,.84),X*.912,Y*.086,GREY,F.GRILLE)
			for i in 2:
				var a:=Vector3(-.452,1.262-.153*i,.853)
				k.tube(a,a+Z*.051,.067,INOX,10)
				k.tube(a+Z*.051,a+Z*.074,.049,MINT if i else RED,10,F.ENAMEL)
		k.pop()
	k.box(Vector3(0.,.978,.24),Vector3(.662,1.22,1.286),JADE,F.ENAMEL,.035)
	k.box(Vector3(0.,.834,.897),Vector3(.563,.707,.046),NIGHT,F.GRILLE)
	k.box(Vector3(0.,1.378,.921),Vector3(1.226,.373,.078),TIN)
	_plate(Vector3(.0,1.376,.97),1.149,.334,"单向放行",BRICK,PEARL,true)
	_lamp(Vector3(0.,1.587,.893),.896,PEARL,1.32)

func _drums()->void:
	for s:float in SIDES:
		k.push(X*1.4*s)
		k.tube(-X*.844,X*.844,.349,TAR,16,F.RUBBER)
		for sign_x:float in SIDES:
			var x:=.657*sign_x
			k.tube(X*x-X*.058,X*x+X*.058,.516,RED,16,F.ENAMEL)
			for i in 4:
				var radial:=Y.rotated(X,PI*.5*i)
				k.box(X*x+radial*.516,Vector3(.094,.067,.069),GOLD)
		if detail:
			for j in 14:
				var p:=X*(-.593+.085*j)
				k.tube(p,p+X*.064,.375,GUARD,14,F.INOX,false)
		k.pop()

func _mark(p:Vector3,w:float,length:float,tint,finish:=F.PAINT)->void:
	k.face(p+Y*.012,X*w,-Z*length,tint,finish)

func _arrow(p:Vector3,dir:float,size:float,tint=GOLD)->void:
	k.push(p,dir)
	_mark(Z*(size*.1),.136*size,.814*size,tint)
	for s:float in SIDES:
		k.face(Vector3(.157*s*size,.014,-.301*size),X*(size*.153),
			(Z*(-.379)-X*s*.32)*size,tint,F.PAINT)
	k.pop()

func _bay(p:Vector3,tint)->void:
	k.push(p)
	for s:float in SIDES:
		_mark(X*s*1.214,.075,1.734,tint)
		_mark(Vector3(s*.905,.0,.851),.609,.094,tint)
		_mark(Vector3(s*.905,.0,-.827),.609,.094,tint)
	_mark(Vector3(.0,.0,1.059),2.425,.136,tint,F.CAUTION)
	k.pop()

func _roof()->void:
	k.box(Vector3(.0,-.531,-57.),Vector3(28.68,1.054,136.),TIN,F.CAST)
	for p:Vector3 in SIGHTS:_bay(p,GOLD)
	for p:Vector3 in RELAY:_bay(p,BONE)
	for p:Vector3 in WINCH:_bay(p,GOLD)
	for s:float in SIDES:
		for z:float in [2.41,-11.,-22.,-30.3]:
			if z>0.:_arrow(Vector3(s*2.1,.0,z),0.,1.19)
			else:_arrow(Vector3(s*1.98,.0,z),-s*.39 if z< -26. else .0,1.77)
		_mark(Vector3(s*3.926,.0,-10.77),.128,41.21,BONE)
		_mark(Vector3(s*2.99,.0,-66.1),.117,45.63,BONE)
		_mark(Vector3(s*7.016,.0,-51.4),.136,70.,GOLD)
		for j in 11:
			var z:=3.18-j*11.98
			_mark(Vector3(s*12.74,.0,z),.179,9.51,GOLD)
			_mark(Vector3(s*12.37,.0,z),.107,2.08,INOX)
		for j in 9:
			var z:=4.5-j*15.221
			var x:=s*5.032
			k.box(Vector3(x,.032,z),Vector3(.432,.042,4.23),TIN,F.INOX)
			k.face(Vector3(x,.056,z),X*.33,-Z*4.09,NIGHT)
			if detail:
				for i in 18:k.face(Vector3(x,.059,z-1.95+i*.229),X*.358,-Z*.113,GUARD,F.INOX)
		_rails(s)
		# Each crane has a protected walkway to the glass office.
		for z:float in [-34.16,-68.33,-96.1,-120.17]:
			_mark(Vector3(s*9.611,.0,z),5.49,.196,GOLD,F.CAUTION)
	for i in 13:_mark(Vector3(.0,.0,6.32-i*3.276),.097,1.56,INOX)
	for i in 5:_arrow(Vector3(.0,.0,-44.31-i*8.17),.0,2.02,BONE)
	_mark(Vector3(2.69,.0,-89.74),9.3,.13,GOLD)
	_mark(Vector3(7.271,.0,-92.79),.14,6.07,GOLD)
	_arrow(Vector3(4.582,.0,-91.),-PI*.5,1.984)
	for z:float in [-98.6,-104.1,-115.4,-119.8]:
		_arrow(Vector3(1.,.0,z),.0,1.86,BONE)
	for z:float in [8.86,-3.59,-15.31,-32.2,-46.93,-67.1,-93.78,-108.4]:
		k.box(Vector3(.0,.008,z),Vector3(28.4,.016,.273),TIN,F.STEEL)
		for s:float in SIDES:
			k.face(Vector3(.0,.018,z+s*.112),X*28.2,-Z*.037,INOX,F.INOX)
		if not detail:continue
		for i in 29:k.face(Vector3(i-14.,.02,z),X*.063,-Z*.071,NIGHT)
	# The steel awning frames the first view. It ends behind the scope.
	for s:float in SIDES:
		for z:float in [-.58,2.351]:
			var p:=Vector3(s*5.581,3.976,z)
			k.box(p,Vector3(2.584,.623,.39),OCEAN,F.ENAMEL)
			k.box(p+Y*.241,Vector3(2.669,.098,.558),GREY,F.ENAMEL)
			k.box(p-Y*.294,Vector3(2.669,.123,.528),TIN)
			k.beam(Vector3(s*5.645,2.435,z),Vector3(s*4.468,3.699,z),.246,.23,JADE)
			k.box(Vector3(s*4.898,3.57,z),Vector3(1.176,.141,.303),NIGHT)
			k.box(Vector3(s*4.898,3.492,z),Vector3(1.102,.067,.218),SODIUM,F.LIT)
			k.halo(Vector3(s*4.898,3.418,z),SODIUM,2.111)
		k.box(Vector3(s*5.581,4.321,.894),Vector3(2.67,.131,3.53),TIN)
		_plate(Vector3(s*5.581,3.971,2.559),2.417,.479,"检 修 平 台",TAR,PEARL,true)
	# Rear facade remains legible on a reverse shot.
	k.box(Vector3(.0,1.945,11.933),Vector3(28.6,6.841,3.),OCEAN,F.RIB)
	for s:float in SIDES:
		k.box(Vector3(s*7.621,2.618,10.339),Vector3(12.26,1.973,.201),NIGHT)
		for j in 9:k.box(Vector3(s*(2.3+1.337*j),2.618,10.231),Vector3(1.24,1.774,.029),GUARD if j!=4 else "9b7445",F.GLASS)
	k.push(Z*10.374,PI)
	_plate(Y*4.308,5.853,1.137,"港北检查站",OCEAN,BONE,true)
	k.box(Y*1.263,Vector3(2.445,2.526,.087),TIN,F.ROLLER)
	k.pop()

func _rails(side:float)->void:
	k.push(Vector3(14.159*side,.0,-57.))
	k.box(Y*.102,Vector3(.179,.204,134.821),TIN)
	for y:float in [.508,1.124]:
		k.box(Y*y,Vector3(.069,.067,134.821),GOLD if y>1. else GREY)
	for j in 46:
		var z:=67.36-j*2.994
		k.box(Vector3(.0,.56,z),Vector3(.083,1.118,.083),GREY)
		if j%3==0:
			k.box(Vector3(.0,.148,z),Vector3(.251,.294,.656),JADE)
			k.box(Vector3(-.131*side,.154,z),Vector3(.016,.09,.482),WHITE,F.LIT)
			k.halo(Vector3(-.195*side,.224,z),WHITE,.774)
		if j%6==1 and not (side>0. and z< -77.):_pole(z)
	for x:float in [.12,.331]:
		k.box(Vector3(x*side,-.464,.0),Vector3(.144,.17,134.73),RED if x<.3 else TIN)
	k.pop()

func _pole(z:float)->void:
	k.push(Z*z)
	k.box(Y*.713,Vector3(.321,1.426,.29),OCEAN,F.ENAMEL)
	k.tube(Y*1.426,Y*5.419,.094,GREY,8,0,true,.059)
	k.beam(Y*4.666,Vector3(.0,5.434,.563),.063,.071,TIN)
	k.box(Vector3(.0,5.424,.365),Vector3(.295,.187,.976),TAR)
	k.box(Vector3(.0,5.32,.394),Vector3(.261,.046,.843),SODIUM,F.LIT)
	k.box(Vector3(.0,5.44,.854),Vector3(.199,.071,.027),SODIUM,F.LIT)
	k.halo(Vector3(.0,5.27,.811),SODIUM,2.68)
	if detail:
		k.box(Y*2.132,Vector3(.248,.451,.192),JADE,F.ENAMEL)
		for j in 4:k.box(Y*(.462+.187*j),Vector3(.329,.097,.301),GOLD)
	k.pop()

func _lift()->void:
	k.push(Vector3(1.,.0,-124.649))
	k.box(Vector3(.0,.57,-2.393),Vector3(9.824,13.77,5.477),OCEAN,F.RIB)
	k.box(Vector3(.0,5.702,-1.973),Vector3(10.213,.519,5.419),JADE)
	k.box(Vector3(.0,7.454,-2.03),Vector3(10.179,.186,6.),GREY,F.INOX)
	k.box(Vector3(.0,6.429,.469),Vector3(8.511,1.07,.273),NIGHT)
	k.box(Vector3(.0,1.719,.373),Vector3(4.422,3.438,.229),NIGHT)
	for i in 6:
		k.box(Vector3(1.32*i-3.3,6.429,.601),Vector3(1.257,.953,.054),TIN if i!=1 else "a0795c",F.GLASS)
	for s:float in SIDES:
		k.box(Vector3(.943*s,1.586,.519),Vector3(1.864,3.172,.111),GUARD,F.INOX)
		k.box(Vector3(2.071*s,1.738,.531),Vector3(.257,3.476,.178),TIN,F.ENAMEL)
		k.box(Vector3(2.071*s,2.143,.626),Vector3(.079,1.879,.046),MINT,F.LIT)
		k.box(Vector3(3.455*s,1.926,.367),Vector3(2.012,3.611,.126),JADE,F.ENAMEL)
		k.box(Vector3(3.455*s,1.233,.441),Vector3(1.751,1.743,.039),TAR,F.GRILLE)
		k.halo(Vector3(2.071*s,2.143,.72),MINT,1.173)
		_plate(Vector3(3.445*s,2.711,.452),1.664,.393,"注意升降" if s<0. else "远离边缘",GOLD,NIGHT)
		k.face(Vector3(s*.367,1.346,.585),X*.175,Y*.728-X*.72*s,SODIUM,F.LIT)
		k.box(Vector3(.957*s,.473,.581),Vector3(1.813,.181,.019),GOLD,F.CAUTION)
		k.box(Vector3(3.716*s,4.702,.359),Vector3(1.709,.712,.157),TAR,F.GRILLE)
		k.box(Vector3(4.603*s,3.337,.426),Vector3(.23,6.673,.213),GREY)
		if detail:
			k.box(Vector3(2.348*s,1.239,.46),Vector3(.198,.56,.127),NIGHT)
			for j in 3:
				var p:=Vector3(2.348*s,1.146+j*.128,.517)
				k.tube(p,p+Z*.014,.046,MINT if j==2 else INOX,12,F.LIT)
	_lamp(Vector3(.0,3.445,.563),2.497,SODIUM,2.263)
	_plate(Vector3(.0,4.582,.394),4.842,1.228,"专用梯",OCEAN,PEARL,true)
	k.pop()
	for s:float in SIDES:
		k.box(Vector3(s*9.491+1.,.449,-124.399),Vector3(9.161,.898,.539),GUARD,F.CAST)
		k.box(Vector3(s*9.491+1.,1.047,-124.399),Vector3(9.161,.18,.229),GOLD)

func _lane()->void:
	k.push(Vector3(ROAD_X,ROAD_Y,.0))
	k.box(Vector3(.0,-.452,-66.),Vector3(8.191,.904,238.),"4b4953",F.CAST)
	for s:float in SIDES:
		k.box(Vector3(s*3.842,.346,-66.),Vector3(.433,.692,238.),GUARD,F.CAST)
		k.box(Vector3(s*3.842,.694,-66.),Vector3(.455,.043,238.),GOLD)
		_mark(Vector3(s*2.861,.0,-66.),.139,237.,BONE)
		_mark(Vector3(s*3.32,.0,-66.),.506,237.,GOLD,F.CAUTION)
		for i in 18:
			var z:=47.-13.126*i
			k.box(Vector3(3.841*s,.744,z),Vector3(.288,.091,1.091),SODIUM,F.LIT)
			k.halo(Vector3(3.841*s,.873,z),SODIUM,.928)
	for j in 12:_arrow(Vector3(.0,.0,39.-18.68*j),.0,3.931,BONE)
	_mark(Vector3(.0,.0,-97.7),5.76,.417,BONE)
	_mark(Vector3(.0,.0,-101.937),5.76,.194,GOLD,F.CAUTION)
	for j in 11:
		var z:=31.5-19.6*j
		k.box(Vector3(.0,-5.14,z),Vector3(2.221,9.46,3.216),TIN,F.CAST)
		k.box(Vector3(.0,-1.519,z),Vector3(7.825,1.268,2.738),TIN,F.CAST)
	# Elevated traffic light stays visible from the winches even though
	# the raised boom and the rescue lane are below the players' parapet.
	k.push(Z*HINGE.z)
	for s:float in SIDES:
		k.box(Vector3(3.809*s,3.561,-2.121),Vector3(.39,6.891,.41),JADE,F.ENAMEL)
		k.box(Vector3(3.809*s,1.662,-2.121),Vector3(.53,1.721,.536),GOLD,F.CAUTION)
		k.box(Vector3(3.809*s,4.36,-1.914),Vector3(.071,3.311,.032),SODIUM,F.LIT)
		k.beam(Vector3(3.809*s,5.293,-2.121),Vector3(2.433*s,6.832,-2.121),.203,.239,TIN)
		k.box(Vector3(3.202*s,1.042,.0),Vector3(.555,2.068,.569),JADE,F.ENAMEL,.038)
		k.box(Vector3(3.202*s,.47,.0),Vector3(.561,.37,.58),GOLD,F.CAUTION)
		k.box(Vector3(3.202*s,1.809,.304),Vector3(.471,.362,.071),TAR,F.RUBBER)
	k.box(Vector3(.0,6.934,-2.121),Vector3(8.419,.661,.644),OCEAN,F.ENAMEL)
	k.box(Vector3(.0,6.911,-2.117),Vector3(3.889,1.617,.727),NIGHT,F.GRILLE,.043)
	k.box(Vector3(.0,7.743,-2.138),Vector3(3.987,.092,.889),INOX)
	k.box(Vector3(.0,6.071,-2.122),Vector3(2.674,.057,.418),SODIUM,F.LIT)
	k.halo(Vector3(.0,5.931,-1.622),SODIUM,2.16)
	_plate(Vector3(.655,6.939,-1.72),2.119,.617,"单向放行",OCEAN,PEARL,true)
	k.pop()
	# The far end turns into a dark underpass past the playable boundary.
	k.box(Vector3(.0,7.521,-180.),Vector3(24.,4.2,14.),TIN,F.RIB)
	for s:float in SIDES:
		k.box(Vector3(6.308*s,2.847,-180.),Vector3(4.1,5.873,14.),TIN,F.CAST)
		k.box(Vector3(4.182*s,2.617,-172.874),Vector3(.172,5.237,.237),SODIUM,F.LIT)
	k.box(Vector3(.0,3.32,-184.9),Vector3(9.,7.,.17),NIGHT)
	k.pop()
	k.tube(HINGE-Z*.478,HINGE+Z*.475,.179,GREY,12,F.INOX)
	k.tube(HINGE+Z*.469,HINGE+Z*.498,.122,GOLD,8,F.ENAMEL)
	if detail:
		# The winch feeds the gate reducer through a covered cable trough.
		k.box(Vector3(13.473,.086,-99.134),Vector3(2.013,.154,.549),TIN,F.GRILLE)
		k.box(Vector3(14.463,-1.049,-99.134),Vector3(.178,2.206,.549),TIN)
		k.box(Vector3(14.81,-2.168,-100.422),Vector3(.792,.186,2.832),TIN)
		k.box(Vector3(14.86,-2.218,-101.703),Vector3(.517,.352,.417),GOLD,F.ENAMEL)

func _bar()->void:
	k.box(Vector3(3.24,.0,.372),Vector3(6.581,.232,.162),BONE,F.FAIR,.017)
	for i in 8:
		var p:=Vector3(i*.808+.254,.0,.372)
		k.box(p,Vector3(.404,.239,.168),RED,F.FAIR)
		k.box(p+Y*.129,Vector3(.188,.022,.135),STOP,F.LIT)
	k.box(Vector3(-.423,.0,.372),Vector3(.736,.494,.188),JADE)
	k.box(Vector3(6.462,.0,.372),Vector3(.257,.291,.197),NIGHT)

func _signals(open:bool)->void:
	var led:=MINT if open else STOP
	k.push(Vector3(ROAD_X,ROAD_Y,HINGE.z))
	var p:=Vector3(-1.131,6.906,-1.736)
	for s:float in SIDES:
		if open:k.face(p+X*(s*.233)-Y*.168,X*.242,Y*.518+X*s*.46,led,F.LIT)
		else:k.face(p,X*.24,Y*.978+X*s*.94,led,F.LIT)
		k.box(Vector3(3.202*s,1.812,.351),Vector3(.366,.201,.047),led,F.LIT)
	if open:k.face(p+Y*.094,X*.158,Y*.932,led,F.LIT)
	k.pop()
	for s:float in SIDES:
		k.box(Vector3(10.16+s*1.4,1.181,-98.214),Vector3(.103,.115,.023),led,F.LIT)

# Rail-mounted ship-to-shore cranes. Both rails support the same receiving
# truss, and the moving spreader hangs directly under the near trolley.
func _gantry(p:Vector3,yaw:float,livery:String,number:String,live:=false)->void:
	k.push(p,yaw)
	for s:float in SIDES:
		var x:=s*8.7
		k.box(Vector3(x,-9.554,.0),Vector3(1.387,1.754,17.62),TAR)
		if p.y>0.:k.box(Vector3(x,-10.2-p.y*.5,.0),Vector3(1.814,p.y+.761,18.01),TIN,F.CAST)
		for t:float in SIDES:
			var leg:=Vector3(x,-8.768,t*7.239)
			var top:=Vector3(6.31*s,14.79,2.861*t)
			k.box(leg,Vector3(2.144,1.533,3.812),livery,F.ENAMEL)
			k.box(leg+Y*.682,Vector3(2.186,.348,3.873),GOLD,F.CAUTION)
			k.beam(leg,top,1.322,1.333,livery)
			k.beam(leg.lerp(top,.365),leg.lerp(top,.44),1.341,1.352,BONE)
			k.beam(leg.lerp(top,.443),leg.lerp(top,.458),1.341,1.352,BONE)
			k.beam(leg.lerp(top,.49),Vector3(-6.321*s,14.79,2.861*t),.385,.456,livery)
			if detail:k.beam(leg.lerp(top,.319),Vector3(6.321*s,14.79,-2.861*t),.351,.457,TIN)
		k.box(Vector3(7.55*s,2.833,.0),Vector3(1.374,1.17,11.471),livery,F.ENAMEL)
		k.box(Vector3(.0,2.833,s*5.08),Vector3(16.643,1.169,1.122),livery)
		k.box(Vector3(.0,3.46,s*5.08),Vector3(16.817,.198,1.37),INOX)
		k.box(Vector3(6.31*s,14.163,.0),Vector3(1.671,.738,8.419),TIN)
		k.box(Vector3(7.6*s,2.258,4.995),Vector3(1.4,.169,1.212),SODIUM,F.LIT)
		k.halo(Vector3(7.6*s,2.121,5.587),SODIUM,2.47)
		# Top chord, trolley rail and alternating Warren diagonals.
		var z:float=3.058*s
		k.box(Vector3(9.39,14.838,z),Vector3(62.222,.747,.571),livery)
		k.box(Vector3(9.39,14.468,z),Vector3(62.271,.178,.729),INOX)
		k.box(Vector3(9.39,17.073,z),Vector3(62.222,.345,.411),livery)
		var prev:=Vector3(-21.721,14.838,z)
		for j in 24:
			var next:=Vector3(-21.721+2.5926*(j+1),17.073 if j%2==0 else 14.838,z)
			k.beam(prev,next,.18,.208,livery)
			prev=next
		if detail:
			k.box(Vector3(9.39,18.217,z),Vector3(62.22,.083,.08),GREY)
			for i in 15:k.box(Vector3(4.39*i-21.42,17.67,z),Vector3(.069,1.092,.069),INOX)
		var peak:=Vector3(5.26,32.346,z)
		k.beam(Vector3(-5.94,16.941,z),peak,.63,.705,livery)
		k.beam(Vector3(7.12,16.961,z),peak,.883,.946,livery)
		k.beam(Vector3(6.023,25.781,z),Vector3(.496,25.781,z),.381,.383,BONE)
		k.box(peak,Vector3(2.199,1.261,.933),BONE)
		k.box(peak+Y*.79,Vector3(.441,.413,.468),STOP,F.LIT)
		for end:float in [-20.41,22.65,40.22]:
			var to:=Vector3(end,17.19,z)
			k.beam(peak,to,.114,.119,TAR)
			k.beam(to,peak.lerp(to,.884),.192,.179,INOX)
			if detail:k.beam(peak-Y*.47,to-Y*.527,.095,.095,TIN)
		for light:float in [-18.47,4.173,21.87,40.33]:
			var at:=Vector3(light,14.417,z)
			k.box(at,Vector3(1.478,.429,.611),TIN)
			k.box(at-Y*.227,Vector3(1.336,.188,.621),PEARL,F.LIT)
			k.halo(at-Y*.342,PEARL,2.36)
	k.box(Vector3(5.26,32.28,.0),Vector3(1.27,1.176,6.638),livery)
	for i in 9:k.box(Vector3(-20.34+7.49*i,14.831,.0),Vector3(.321,.309,6.033),livery)
	k.box(Vector3(-12.347,18.996,.0),Vector3(10.856,3.52,7.82),INOX,F.RIB)
	k.box(Vector3(-12.347,20.881,.0),Vector3(11.045,.304,8.124),livery)
	k.box(Vector3(-17.922,18.944,.0),Vector3(.358,1.495,6.617),TIN,F.GRILLE)
	for s:float in SIDES:
		k.push(Vector3(-12.347,19.114,s*3.921),PI if s<.0 else .0)
		_plate(Vector3(-1.608,.0,.0),6.238,1.919,"港北物流",livery,BONE)
		_plate(Vector3(3.218,.0,.0),2.877,1.919,number,TAR,BONE,true)
		k.pop()
	var cab:=Vector3(8.93,12.461,2.536)
	k.box(cab,Vector3(3.913,3.673,4.109),livery,F.ENAMEL)
	k.box(cab+Y*.16,Vector3(3.958,2.115,4.147),NIGHT,F.GLASS)
	k.box(cab-Y*1.354,Vector3(4.259,.194,4.52),GOLD)
	for j in 4:k.box(cab+Vector3(-1.43+.948*j,.166,2.076),Vector3(.81,1.729,.04),"c88844" if j%3!=0 else "946c48",F.FAIR)
	if live:
		var x:=TROLLEY.x-p.x
		k.box(Vector3(x,14.185,.0),Vector3(4.215,.689,6.679),GOLD,F.ENAMEL)
		k.box(Vector3(x,13.62,.0),Vector3(3.48,.477,5.914),TAR,F.GRILLE)
		for s:float in SIDES:
			k.box(Vector3(x,13.506,2.958*s),Vector3(2.615,.136,.168),SODIUM,F.LIT)
			k.halo(Vector3(x,13.346,3.049*s),SODIUM,1.419)
	k.pop()

func _waterfront()->void:
	k.face(Vector3(.0,TIDE,-56.),X*466.,-Z*421.,"182339",F.SEA)
	k.box(Vector3(-33.,-11.661,-51.),Vector3(26.961,3.395,265.),TIN,F.CAST)
	k.box(Vector3(43.8,-11.661,-62.),Vector3(31.7,3.395,299.),TIN,F.CAST)
	for s:float in SIDES:
		k.box(Vector3(11.9*s,-1.383,-57.),Vector3(1.145,1.177,135.6),OCEAN)
		for j in 10:
			var z:=8.-14.4*j
			k.box(Vector3(11.9*s,-7.36,z),Vector3(1.989,11.392,2.785),TIN,F.CAST)
			k.box(Vector3(11.9*s,-1.984,z),Vector3(3.941,1.228,4.008),GUARD,F.CAST)
		for j in 18:
			var z:=43.-13.4*j
			var x:=31. if s<0. else 48.
			k.box(Vector3(x*s,-9.838,z),Vector3(22.7,.262,.537),NIGHT)
	_gantry(Vector3(-33.,.0,-54.),.0,RED,"07",true)
	_gantry(Vector3(43.8,3.213,-91.),PI,JADE,"08")
	_gantry(Vector3(-33.,.0,-148.),.0,RUST,"09")
	# A freighter lies against the sea side of the left-hand crane.
	k.push(Vector3(-59.7,TIDE,-54.))
	k.box(Vector3(.0,2.542,.0),Vector3(21.456,5.521,116.67),BRICK)
	k.box(Vector3(.0,5.421,.0),Vector3(21.523,2.686,116.826),OCEAN)
	k.box(Vector3(.0,6.811,.0),Vector3(21.689,.289,116.912),GUARD)
	# Deterministic stacks, packed in bays with empty hatch covers between.
	const TINTS:=[JADE,BRICK,TIN,"ac6732","857a50",RUST,"38757c"]
	for row in 7:
		for col in 6:
			var cap:=1+(row*4+col*3+row*col)%5
			for stack in cap:
				var p:=Vector3((col-2.5)*2.643,8.334+stack*2.75,31.5-row*13.32)
				var tone:String=TINTS[(row*17+col+stack*4)%TINTS.size()]
				k.box(p,Vector3(2.542,2.688,12.44),tone,F.RIB)
				if detail and col==5:
					k.box(p+X*1.285,Vector3(.034,.817,1.968),INOX,F.ENAMEL)
	k.box(Vector3(.0,12.616,48.),Vector3(12.394,11.326,12.),INOX,F.RIB)
	k.box(Vector3(.0,19.146,48.),Vector3(18.784,3.154,11.71),GREY)
	k.box(Vector3(.0,19.477,48.),Vector3(18.847,1.562,11.732),NIGHT,F.GLASS)
	k.cylinder(Vector3(.0,23.211,48.),.209,7.91,INOX,8)
	for s:float in SIDES:
		k.box(Vector3(9.33*s,20.716,48.),Vector3(.582,.428,.568),MINT if s<0. else STOP,F.LIT)
	k.pop()

func _city_block(x:float,z:float,w:float,h:float,lit:bool)->void:
	k.push(Vector3(x,.0,z))
	var shade:=TAR if k.rng.randi()%3!=0 else NIGHT
	k.box(Y*((h+TIDE)*.5),Vector3(w,h-TIDE,w),shade)
	k.box(Y*h,Vector3(.64*w,1.221,.58*w),TAR)
	if h>25.:
		k.box(Y*(h+3.181),Vector3(.258,6.238,.258),TIN)
		k.box(Y*(h+6.452),Vector3(.637,.563,.636),STOP,F.LIT)
		k.box(Y*(h-1.1),Vector3(w+.067,.363,w+.067),SODIUM if lit else WHITE,F.LIT)
	if detail or lit:
		k.push(O,PI if z>11. else 0.)
		var hue:="f8be7f" if lit else "98adcf"
		for i in floori(h/2.62):
			var y:=h-2.981-i*2.62
			var n:=k.rng.randi_range(1,3)
			var row:=k.rng.randi()%3==0
			for j in n:
				var offset:=k.rng.randf_range(-w*.341,w*.341)
				var along:=w*.58 if row else k.rng.randf_range(.66,2.131)
				k.face(Vector3(.0 if row else offset,y,w*.5+.02),X*along,Y*.767,hue,F.LIT)
				if detail:
					k.face(Vector3(-w*.5-.02,y,-offset),Z*along,Y*.631,hue,F.LIT)
					k.face(Vector3(w*.5+.02,y,offset),-Z*along,Y*.632,hue,F.LIT)
				if row:break
		k.pop()
	k.pop()

func _tower()->void:
	k.push(Vector3(33.,.0,-164.))
	k.box(Y*.2,Vector3(16.51,25.,14.935),OCEAN,F.CAST)
	k.box(Y*13.611,Vector3(17.272,2.052,16.691),TIN,F.RIB)
	k.box(Y*12.78,Vector3(17.317,.307,16.762),SODIUM,F.LIT)
	k.cylinder(Y*20.18,4.773,12.318,INOX,12,F.CAST)
	k.cylinder(Y*20.701,4.821,1.229,RED,12)
	k.tube(Y*25.,Y*28.42,4.79,TIN,12,0,false,9.178)
	k.cylinder(Y*28.551,9.237,.425,INOX,12)
	k.cylinder(Y*28.831,9.052,.204,SODIUM,12,F.LIT)
	k.tube(Y*28.989,Y*32.217,7.81,NIGHT,12,F.GLASS,false,9.515)
	k.cylinder(Y*32.589,10.023,.865,TIN,12,F.ENAMEL)
	k.cylinder(Y*33.085,9.81,.134,INOX,12)
	k.cylinder(Y*33.848,4.381,1.716,OCEAN,12,F.RIB)
	k.cylinder(Y*38.472,.312,9.218,INOX,8)
	k.cylinder(Y*43.204,.421,.794,STOP,8,F.LIT)
	for j in 12:
		k.push(O,TAU*j/12.)
		k.beam(Vector3(.0,29.,7.899),Vector3(.0,32.186,9.531),.217,.242,INOX)
		if j%4!=1:
			k.push(O,PI/12.)
			k.face(Vector3(.0,30.944,8.778),X*4.185,Y*1.376+Z*.719,"dd8e48",F.LIT)
			k.pop()
		k.pop()
	k.pop()

func _skyline()->void:
	# Keep the horizon identical across tiers even when skipping small windows.
	var skyline:=RandomNumberGenerator.new()
	skyline.seed=811301
	for i in 29:
		var x:=i*13.34-188.
		_city_block(x,-193.-skyline.randf_range(.0,12.),skyline.randf_range(7.5,13.),skyline.randf_range(8.,36.),i%3!=0)
		if i%2==0:_city_block(x,67.,12.17,skyline.randf_range(6.,25.),i%4==0)
	for s:float in SIDES:
		for j in 18:
			var z:=44.-13.1*j
			var depth:=skyline.randf_range(104.,121.)
			_city_block(s*depth,z,12.4,skyline.randf_range(11.,49.),j%3==0)
	_tower()
	# Twin stacks rise from the bunker tanks opposite the turning basin.
	k.box(Vector3(73.,-11.85,-54.),Vector3(22.,4.,193.),TIN,F.CAST)
	for j in 8:
		var z:=11.-19.157*j
		var p:=Vector3(71.,.0,z)
		k.cylinder(p-Y*4.216,8.107,11.354,INOX,16,F.CAST)
		k.cylinder(p+Y*.075,8.145,.971,BRICK,16)
		k.tube(p+Y*1.461,p+Y*2.37,8.11,GREY,16,0,true,2.168)
		k.box(p+Vector3(-8.411,.0,0.),Vector3(.741,.573,1.876),SODIUM,F.LIT)
		k.halo(p+Vector3(-8.912,.0,0.),SODIUM,1.832)
	for x:float in [65.,79.]:
		var p:=Vector3(x,.0,-78.)
		k.tube(p-Y*10.,p+Y*33.,2.261,GUARD,12,F.CAST,true,1.161)
		for y:float in [29.,25.,21.]:k.cylinder(p+Y*y,1.558,2.01,RED,12)
		k.cylinder(p+Y*32.37,1.713,.51,TAR,12)
		k.cylinder(p+Y*32.73,1.75,.152,STOP,12,F.LIT)
		if detail:k.box(p-X*2.04+Y*12.,Vector3(.281,38.,1.741),JADE,F.GRILLE)

const TROLLEY:=Vector3(-17.8,13.427,-54.)
var _field:Node3D
var _time:=.0
var _release:=-1.
var _arm:MeshInstance3D
var _drum:MeshInstance3D
var _stop:MeshInstance3D
var _go:MeshInstance3D
var _sweep:MeshInstance3D
var _ropes:MeshInstance3D
var _load:MeshInstance3D
var _air:ShaderMaterial

func _part(root:Node3D,paint:Material,title:String,position:Vector3,draw:Callable)->MeshInstance3D:
	k=Kit.new()
	k.layer=k.background
	draw.call()
	var node:=MeshInstance3D.new()
	node.name=title
	node.position=position
	node.mesh=k.background.mesh()
	node.material_override=paint
	node.layers=2|16
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	k=null
	return node

func _radar()->void:
	k.box(Y*.176,Vector3(3.271,.36,.247),INOX,F.ENAMEL)
	k.box(Vector3(.0,.166,.127),Vector3(3.031,.227,.016),TAR,F.GRILLE)
	k.box(Y*.076,Vector3(.844,.364,.53),OCEAN)
	for s:float in SIDES:
		k.box(Vector3(1.494*s,.184,.0),Vector3(.133,.364,.26),RED)
		k.box(Vector3(1.583*s,.166,.0),Vector3(.092,.12,.265),SODIUM,F.LIT)

func _lines()->void:
	for s:float in SIDES:
		for t:float in SIDES:
			var p:=Vector3(s*1.019,.0,t*2.458)
			k.box(p-Y*.5,Vector3(.047,1.,.051),TAR)
			if detail:k.box(p+X*.157-Y*.5,Vector3(.033,1.,.034),GREY)

func _spreader()->void:
	k.box(-Y*.277,Vector3(2.394,.547,5.962),GOLD,F.ENAMEL)
	k.box(-Y*.292,Vector3(2.412,.217,5.968),TAR)
	k.box(-Y*1.969,Vector3(2.416,2.808,6.033),RED,F.RIB)
	for s:float in SIDES:
		k.box(Vector3(.0,-1.935,s*3.019),Vector3(2.247,2.613,.114),BRICK,F.RIB)
		for t:float in SIDES:
			k.box(Vector3(1.198*t,-1.936,3.001*s),Vector3(.139,2.859,.153),RUST)
			k.box(Vector3(.871*t,-.238,s*3.002),Vector3(.37,.11,.053),SODIUM,F.LIT)
			if detail:k.box(Vector3(.366*t,-1.973,3.091*s),Vector3(.057,2.586,.066),GREY)
		k.box(Vector3(.0,-3.346,s*3.019),Vector3(2.461,.127,.151),RUST)
		if detail:
			k.box(Vector3(1.223*s,-1.57,.0),Vector3(.074,1.234,2.394),INOX,F.ENAMEL)
			k.box(Vector3(1.269*s,-1.57,.0),Vector3(.027,.188,2.113),JADE)

func animate(root:Node3D,_layout:Dictionary,paint:Material,tier:int)->void:
	_field=root
	detail=tier>0
	_drum=_part(root,paint,"CableDrums",Vector3(9.7,.978,-99.221),_drums)
	_arm=_part(root,paint,"Barrier",HINGE,_bar)
	_go=_part(root,paint,"Proceed",O,_signals.bind(true))
	_stop=_part(root,paint,"Halt",O,_signals.bind(false))
	_sweep=_part(root,paint,"PilotRadar",Vector3(0.,5.745,-40.3),_radar)
	_ropes=_part(root,paint,"RunningRopes",TROLLEY,_lines)
	_load=_part(root,paint,"Spreader",TROLLEY,_spreader)
	_air=ShaderMaterial.new()
	_air.shader=preload("res://front/pilotage_air.gdshader")
	_air.set_shader_parameter("weave",preload("res://world/weave.png"))
	var haze:=_part(root,_air,"HarbourFog",O,_mist)
	haze.layers=2
	haze.extra_cull_margin=130.
	_release=-1.
	_time=.0
	react(0,false)
	seek(.0)

func react(step:int,complete:bool)->void:
	if not _arm:return
	if step<2 and not complete:_release=-1.
	elif _release<.0:_release=_time
	seek(_time)

func seek(time:float)->void:
	_time=time
	if not _arm:return
	var lift:=smoothstep(.0,1.9,time-_release) if _release>=.0 else .0
	_arm.rotation.z=lift*1.51
	_drum.rotation.x=-lift*TAU*1.71
	_go.visible=lift>.91
	_stop.visible=not _go.visible
	# The boom always follows the rescue driver's clock. Everything
	# overhead can be held steady independently for reduced motion.
	var ambience:=.0 if _field.get("reduced") else time
	_sweep.rotation.y=ambience*1.167
	_air.set_shader_parameter("clock",ambience)
	var payout:=5.97+1.625*sin(ambience*.329)
	_ropes.scale.y=payout
	_load.position=TROLLEY-Y*payout

func _mist()->void:
	k.face(Vector3(24.5,52.,-159.),X*46.,Y*46.,"dfedff",50)
	for crane in [[Vector3(-33.,.0,-54.),.0],[Vector3(43.8,3.213,-91.),PI],[Vector3(-33.,.0,-148.),.0]]:
		k.push(crane[0],crane[1])
		var side:=signf(cos(crane[1]))
		k.face(Vector3(5.26,33.061,3.415*side),X*4.17,Y*3.874,STOP,40)
		for x:float in [-18.47,4.173,21.87,40.33]:
			var p:=Vector3(x,14.176,3.539*side)
			k.face(p,X*8.919,Y*7.213,SODIUM,20)
			if detail:k.face(p-Y*6.321,X*10.425,Y*12.642,SODIUM,30)
		k.pop()
	for p:Vector3 in RED_POSTS+BLUE_POSTS:
		var tint:=STOP if p.z> -80. else SKY_BLUE
		k.face(p+Vector3(.0,3.588,1.436),X*5.12,Y*3.415,tint,20)
	if not detail:return
	for s:float in SIDES:
		for j in 7:
			var z:=7.364-17.964*j
			if s>0. and z< -77.:continue
			var p:=Vector3(14.159*s,5.258,z+.944)
			k.face(p,X*4.286,Y*3.207,SODIUM,20)
			k.face(p-Y*2.726,X*3.927,Y*5.451,SODIUM,30)
		for j in 5:
			var z:=3.437-35.414*j
			k.face(Vector3(37.*s,-2.217,z),Z*64.,Y*29.,"b59ac5",10)
			k.face(Vector3(92.*s,1.721,z-19.),Z*64.,Y*41.,"f2947c",10)
	for j in 6:
		var x:=39.*j-98.
		k.face(Vector3(x,2.,-141.),X*69.,Y*27.,"bb88a5",10)
		k.face(Vector3(x,7.54,-189.),X*87.,Y*58.,"eda578",10)
	for x:float in [65.,79.]:
		k.face(Vector3(x,32.739,-76.157),X*9.3,Y*5.3,STOP,40)
		k.face(Vector3(x,54.28,-78.),X*35.6,Y*42.5,"b6a0aa",60)
