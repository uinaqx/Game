## North depot. Facing down the line, the uncoupling point is on the left.
## The open gangway on track 3 is at grade, including its two pairs of side doors.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const Rescue=preload("res://front/coach_rescue.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const TRACKS:=[-13.4,-6.2,.0,5.4,13.]
const RAIL:="6b7274"
const IRON:="37434d"
const DARK:="1b222c"
const INK:="101722"
const SALT:="e2dec9"
const ROOF:="6a7d85"
const BRASS:="f4ad39"
const OXIDE:="c4442d"
const LAKE:="19636a"
const GREEN:="75d4ae"
const LAMP:="ffdb8d"
const ICE:="caeafa"
const OFFICE:=Vector3(9.8,0,-88.2)

static func _block(x:float,z:float,w:float,d:float,h:float,material:String)->Dictionary:
	return {"rect":Rect2(x-w*.5,z-d*.5,w,d),"h":h,"type":material}

static func plan()->Dictionary:
	var blocks:=[
		_block(-6.2,-23.1,4.2,34.,3.95,"wall"),
		_block(-6.2,-41.4,4.2,2.6,1.14,"steel"),
		_block(-6.2,-51.2,4.2,17.,3.95,"wall"),
		_block(13.,-15.6,4.2,34.,3.95,"wall"),
		_block(-13.4,-90.5,4.2,33.,3.95,"wall"),
		_block(13.,-110.,4.2,17.,3.95,"wall"),
		_block(9.8,-93.25,7.6,8.5,4.35,"wall"),
		_block(9.8,-88.6,7.6,.8,1.08,"steel")
	]
	for side:float in SIDES:
		for z:float in [-43.3,-56.5,-69.7]:
			blocks.append(_block(5.4+side*2.07,z,.86,8.6,3.56,"wall"))
	blocks.append_array([
		_block(4.5,1.5,3.1,1.1,1.04,"concrete"),
		_block(-3.7,.0,3.,1.4,1.1,"case"),
		_block(-14.,-11.,3.45,4.2,2.2,"container"),
		_block(5.5,-10.,3.1,1.8,1.1,"steel"),
		_block(-11.7,-22.,1.8,1.3,2.2,"winch"),
		_block(2.9,-22.,2.45,1.3,1.12,"case"),
		_block(6.65,-28.,2.,4.2,2.1,"container"),
		_block(-14.2,-35.,3.3,1.35,1.12,"concrete"),
		_block(-1.8,-33.,2.8,1.36,1.08,"steel"),
		_block(12.75,-45.,3.4,1.2,1.07,"case"),
		_block(-14.1,-51.,3.,4.2,2.1,"container"),
		_block(-1.4,-52.6,2.7,1.35,1.17,"concrete"),
		_block(12.6,-58.,3.4,4.2,2.1,"container"),
		_block(-9.2,-66.,3.51,1.85,1.13,"steel"),
		_block(13.8,-73.,2.2,1.45,1.12,"steel"),
		_block(-2.7,-72.,2.45,4.,2.1,"container"),
		_block(6.5,-80.,3.6,1.27,1.1,"concrete"),
		_block(-6.9,-86.,2.2,1.7,1.13,"case"),
		_block(.5,-96.,3.,2.,2.2,"winch"),
		_block(-6.2,-105.,3.5,1.6,1.15,"concrete"),
		_block(-13.5,-114.,2.4,1.4,1.08,"case"),
		_block(4.,-110.,2.7,2.4,2.32,"container"),
		_block(.0,-117.,3.,1.3,1.05,"steel"),
		_block(-14.,-2.,1.8,1.3,2.2,"winch")
	])
	return {
		"name":"北楼车辆段","operation":true,"site":17,
		"bounds":Rect2(-19.,-125.,38.,137.),"spawn":Vector3(0,0,4),
		"exit":Vector3(-4.5,0,-123.5),"gate_x":-4.5,"blocks":blocks,
		"groups":[
			[Vector3(-1.95,0,-18),Vector3(7.5,0,-15),Vector3(-12.4,0,-26),Vector3(2,0,-27)],
			[Vector3(-10,0,-48),Vector3(1.4,0,-45),Vector3(11,0,-47),Vector3(5.6,0,-58),Vector3(.7,0,-68)],
			[Vector3(8,0,-77),Vector3(4,0,-83),Vector3(-3,0,-90),Vector3(16.6,0,-94),Vector3(-10,0,-91)],
			[Vector3(3,0,-100.5),Vector3(-8,0,-109),Vector3(8,0,-107),Vector3(0,0,-111)]],
		"snipers":[8,12],
		"stations":[[Vector3(-3.19,0,-41.4),Vector3(-3.1,0,-44.25)],
			[Vector3(8.437,0,-87.3),Vector3(11.531,0,-87.3)]],
		"handles":[[Vector3(-3.984,1.632,-41.39),Vector3(-3.822,1.225,-44.25)],
			[Vector3(8.437,1.279,-88.255),Vector3(11.531,1.467,-88.218)]],
		"ground":"49505a","sky":"182339","horizon":"96b4ca","sun":"c9daff",
		"sun_dir":preload("res://world/exposure.gd").RAIL_KEY,"fog":.0071,"wet":true,"weather":"storm"
	}

func build(k:Kit,layout:Dictionary)->void:
	_track_bed(k)
	for id in [0,2,3,4,5]:
		var r:Rect2=layout.blocks[id].rect
		var amount:=roundi(r.size.y/17.)
		for car in amount:
			var length:=r.size.y/amount
			k.push(Vector3(r.get_center().x,0.,r.end.y-(car+.5)*length))
			_coach(k,length,id,car)
			k.pop()
	_uncouple(k)
	_open_train(k)
	_booking(k)
	for id in range(14,layout.blocks.size()):
		_cover(k,layout.blocks[id],id)
	_yard(k)
	_exit(k)
	_departure(k)
	_skyline(k)
	_evacuation(k)

func _stripe(k:Kit,x:float,z:float,w:float,d:float,tint,y:float=.009,kind:int=F.PAINT)->void:
	k.face(Vector3(x,y,z),X*w,-Z*d,tint,kind)

func _track_bed(k:Kit)->void:
	# Embedded rails let the wide fire lanes and platform all stay at grade.
	for x:float in TRACKS:
		_stripe(k,x,-54.,2.94,131.8,"323638",.005,F.CAST)
		for j in 143:
			var z:=11.3-j*.92
			if x==5.4 and z<-38.9 and z>-74.1:continue
			_stripe(k,x,z,2.56,.285,"555251" if j%3==1 else "615b56",.011,F.CAST)
			if k.tier:
				for s:float in SIDES:
					_stripe(k,x+s*.868,z,.355,.185,"28282a",.014,F.STEEL)
		for s:float in SIDES:
			var edge:=x+s*.875
			_stripe(k,edge,-53.9,.252,132.1,"171b1e",.017,F.RUBBER)
			_stripe(k,edge+s*.02,-53.9,.151,132.1,"986a4d",.02,F.STEEL)
			k.box(Vector3(edge,.022,-53.9),Vector3(.104,.032,132.1),"a6b2b4",F.INOX)
	# Turnout blades. The tips curve slowly out of the through line.
	for turn:Vector3 in [Vector3(.0,5.4,4.),Vector3(-6.2,-13.4,-9.),Vector3(13.,5.4,-53.),Vector3(0.,-6.2,-84.)]:
		for s:float in SIDES:
			var p:=Vector3(turn.x+s*.875,.042,turn.z)
			if turn.x==13.:p.z+=18.
			for i in 5:
				var next:=Vector3(lerpf(turn.x,turn.y,smoothstep(0.,1.,(i+1)*.2))+s*.875,.042,p.z-5.1)
				var u:=(next-p).cross(Y).normalized()
				k.face((p+next)*.5,u*.209,next-p,IRON)
				k.face((p+next)*.5+Y*.004,u*.102,next-p,"8a9698",F.INOX)
				p=next
	for s:float in SIDES:
		_stripe(k,s*17.85,-56.,.11,136.,SALT)
		_stripe(k,s*17.32,-56.,.18,136.,BRASS)
		for j in 33:
			_stripe(k,s*17.6,9.-4.*j,.34,1.85,BRASS,.01)
	for x:float in [-10.1,-3.53,2.45,9.3]:
		_stripe(k,x,-55.,.084,132.,"d49538")
		for j in 22:
			_stripe(k,x+.24,8.-6.*j,.08,2.7,"cec6a6")
	for z:float in [4.,-36.,-63.,-84.,-120.]:
		_stripe(k,.0,z,36.,3.4,"646569",.046,F.TILE)
		for s:float in SIDES:
			_stripe(k,.0,z+s*1.54,36.,.112,"eeb640",.049)
		for j in 36:
			_stripe(k,j-17.5,z,.43,2.1,"adae9e",.05)
	# Hastily dropped waybills collected against the obstacles.
	for p:Vector3 in [Vector3(2,0,-2),Vector3(-3,0,-31),Vector3(8,0,-46),Vector3(-5,0,-57),Vector3(9,0,-86),Vector3(11,0,-99),Vector3(-5,0,-119)]:
		for j in 8:
			k.push(p+Vector3(k.rng.randf_range(-1.,1.),.054+j*.001,k.rng.randf_range(-1.3,1.3)),k.rng.randf_range(0.,PI))
			k.face(Vector3.ZERO,X*.216,-Z*.302,SALT if j%4 else "ce9668")
			if k.tier:
				k.face(-Z*.086+Y*.002,X*.135,-Z*.042,ROOF)
				k.face(Z*.044+Y*.002,X*.121,-Z*.086,"8a9290",F.GRILLE)
			k.pop()

# Fluted roof, clerestory and underframe. Each half-length has its own bogie.
func _coach(k:Kit,length:float,id:int,car:int)->void:
	var body:=OXIDE if id in [0,2] else LAKE if id==3 else "ab6528" if id==4 else "25576b"
	var l:=length-.36
	var lead:=car==0 and id!=2
	k.box(Y*.505,Vector3(3.62,.716,l-.53),DARK,F.GRILLE)
	var rescue:=Rescue.side(id,car)
	if rescue!=.0:Rescue.shell(k,l,rescue,body)
	else:
		k.box(Y*1.22,Vector3(4.125,.995,l),body,F.ENAMEL)
		k.box(Y*2.55,Vector3(4.146,1.69,l),SALT,F.ENAMEL)
	k.box(Y*3.505,Vector3(4.18,.33,l+.065),body,F.ENAMEL)
	k.box(Y*3.758,Vector3(3.62,.323,l-.03),ROOF,F.RIB)
	k.box(Y*3.972,Vector3(2.14,.236,6.57),IRON,F.GRILLE)
	for s:float in SIDES:
		k.face(Vector3(1.936*s,3.786,0.),Vector3(.31*s,-.271,0.),-Z*l*s,ROOF)
		k.box(Vector3(1.982*s,.717,.0),Vector3(.227,.193,l+.03),IRON)
		k.push(X*(2.075*s),PI*.5*s)
		_coach_side(k,l,body,id,car,s)
		k.pop()
		for t:float in SIDES:
			var p:=Vector3(s*1.843,.36,t*(l*.5-2.63))
			if k.tier:
				for dir:float in SIDES:
					var axle:=p+Z*(dir*.788)
					k.tube(axle-X*s*.194,axle+X*s*.147,.333,INK,10,F.RUBBER)
					k.tube(axle+X*s*.144,axle+X*s*.206,.157,RAIL,8)
			k.box(p+X*s*.162,Vector3(.124,.25,2.51),IRON)
			k.box(p+X*s*.212+Y*.066,Vector3(.106,.281,.83),DARK,F.GRILLE)
		k.push(Z*(l*.5*s),PI if s<0. else .0)
		if (lead and s>0.) or (s<0. and id in [2,5]):
			_driver(k,body,id,car)
		else:
			k.box(Y*2.135+Z*.04,Vector3(2.17,2.837,.244),DARK,F.ROLLER)
			k.box(Y*2.08+Z*.145,Vector3(1.65,2.533,.067),IRON,F.RIB)
			k.face(Y*2.41+Z*.184,X*1.277,Y*1.018,INK,F.GLASS)
			k.box(Y*.738+Z*.109,Vector3(3.81,.175,.159),BRASS,F.CAUTION)
			for t:float in SIDES:
				k.box(Vector3(1.624*t,1.421,.036),Vector3(.266,.154,.087),"e64129",F.LIT)
		k.pop()

func _coach_side(k:Kit,l:float,body:String,id:int,car:int,s:float)->void:
	var opening:=Rescue.center(l) if Rescue.side(id,car)==s else .0
	Rescue.stripe(k,2.403,.009,l-.16,1.46,DARK,opening,F.RUBBER)
	Rescue.stripe(k,1.556,.01,l,.116,"e9ae53",opening)
	Rescue.stripe(k,.959,.013,l-.32,.080,SALT,opening)
	k.face(Y*3.311+Z*.021,X*(l-.04),Y*.056,DARK)
	for j in 8:
		if j in [1,6]:continue
		var p:=Vector3((j-3.5)*(l-1.)*.125,2.423,.017)
		var lit:=(id+j+car)%5!=1
		var glass:String=["f5be6d","cb8f51","e6a455","e7bf83"][(j+id+car)%4] if lit else "30424b"
		k.face(p,X*1.627,Y*1.062,glass,F.LIT if lit else F.GLASS)
		k.face(p+Y*.282+Z*.003,X*1.632,Y*.056,IRON)
		if k.tier or j%3==1:
			k.face(p-X*.24+Z*.006,X*.048,Y*1.065,IRON)
			if lit:
				k.face(p+Y*.445+Z*.004,X*1.35,Y*.054,"ffe6ae",F.LIT)
				k.face(p-Y*.44+X*.375+Z*.007,X*.323,Y*.188,"765343")
				if j%2:
					k.face(p-Y*.367-X*.471+Z*.007,X*.48,Y*.324,"604534")
		if l>16. and j==3 and k.tier:
			k.halo(p+Z*.083,LAMP,1.21)
	for t:float in SIDES:
		if opening>.0 and t>0.:
			Rescue.bay(k,l,s)
			continue
		var door:=Vector3(t*(l-1.)*.3125,2.119,.029)
		k.face(door,X*2.02,Y*2.576,INK)
		for u:float in SIDES:
			var leaf:=door+X*.488*u+Z*.008
			k.face(leaf,X*.925,Y*2.473,body,F.ENAMEL)
			k.face(leaf+Y*.281+Z*.005,X*.626,Y*1.212,DARK)
			k.face(leaf+Y*.281+Z*.01,X*.512,Y*1.088,"31464e",F.GLASS)
			if k.tier:
				k.face(leaf-X*.345*u-Y*.546+Z*.013,X*.068,Y*.417,"aebec1",F.INOX)
		k.box(door-Y*1.316,Vector3(2.12,.078,.13),RAIL,F.INOX)
		k.face(door+Y*1.37+Z*.005,X*.213,Y*.091,BRASS,F.LIT)
	k.text("0%d"%(id+car+1),Vector3(1.04,1.257,.021),.34,SALT)
	k.text("沿   江" if id<3 else "北  港",Vector3(-1.17,1.253,.022),.214,SALT)
	if k.tier:
		for j in [-3,-1,1,3]:
			k.face(Vector3(1.952*j,1.28,.012),X*.019,Y*.998,"6b4b41")
		# Two scraped panels and a broken light on the carriage in the crash lane.
		if id==4 and car==0 and s>0.:
			for j in 8:
				k.face(Vector3(1.24+j*.391,1.055+j*.047,.067),X*1.641-Y*.187,Y*.054,"604d46")

func _driver(k:Kit,body:String,id:int,car:int)->void:
	# A deep inset around the black windscreens, with a coloured apron,
	# stepped anti-climber and two different diameter optical clusters.
	k.box(Vector3(0.,2.57,.045),Vector3(3.98,1.82,.174),INK,F.RUBBER,.073)
	k.box(Vector3(0.,1.28,.062),Vector3(4.13,.786,.162),body,F.ENAMEL,.069)
	k.box(Vector3(0.,.87,.073),Vector3(3.96,.151,.155),SALT)
	k.box(Vector3(0.,.573,.025),Vector3(3.256,.478,.348),IRON,F.ROLLER,.066)
	k.box(Vector3(0.,.444,.1),Vector3(1.402,.413,.35),INK)
	k.box(Vector3(0.,.497,.249),Vector3(.792,.283,.218),RAIL,F.CAUTION)
	k.text("北  港" if id==0 else "下   行",Vector3(.0,3.215,.143),.231,LAMP,1.08,.0,true)
	k.text("7602" if id==0 else "063",Vector3(.0,1.25,.153),.219,SALT)
	for s:float in SIDES:
		var win:=Vector3(s*.941,2.426,.143)
		k.face(win,X*1.757,Y*1.224,"385569",F.GLASS)
		k.face(win+Y*.494+Z*.004,X*1.678,Y*.078,"d4be84",F.LIT)
		if id!=4 or s<0.:
			k.beam(win+Vector3(.512*s,-.623,.036),win+Vector3(-.211*s,.053,.036),.038,.038,DARK)
			k.beam(win+Vector3(-.671*s,-.018,.038),win+Vector3(.241*s,.126,.038),.049,.041,INK)
		var p:=Vector3(s*1.541,1.362,.156)
		k.box(p,Vector3(.811,.435,.114),DARK,F.RUBBER,.048)
		var lamp:=p+X*s*.097
		k.tube(lamp,lamp+Z*.071,.173,"889699",8,F.INOX)
		k.tube(lamp+Z*.069,lamp+Z*.082,.136,LAMP if id!=4 else "fd5837",10,F.LIT)
		k.tube(p-X*s*.227,p-X*s*.227+Z*.071,.071,"f05534",8,F.LIT)
		if id!=4:k.halo(lamp+Z*.121,LAMP,1.35)
		if k.tier:
			k.box(Vector3(s*1.801,.683,.137),Vector3(.254,.092,.064),BRASS)
			k.face(Vector3(s*1.477,3.23,.14),X*.453,Y*.079,body,F.LIT)
			k.beam(win-X*s*.82+Y*.605+Z*.011,win-X*s*.38+Y*.206+Z*.011,.021,.016,ROOF)
			if id==4:
				for i in 4:
					var end:=Vector3(.62*cos(1.5*i),.531*sin(1.5*i),.018)
					k.beam(win+Z*.02,win+end,.013,.014,"ced5d3")
	if car==0:
		k.box(Vector3(.0,3.731,.042),Vector3(2.873,.187,.12),ROOF,F.GRILLE)

func _uncouple(k:Kit)->void:
	# A pair of buffer shanks flank the drawhook. A slotted rod on the
	# near buffer transmits the operator's pull to the centre of the knuckle.
	k.push(Vector3(-4.1,.0,-41.4),PI*.5)
	k.box(Vector3(.0,.239,-2.094),Vector3(2.869,.447,4.024),DARK,F.GRILLE)
	k.box(Vector3(.0,.496,-2.091),Vector3(2.809,.083,4.191),RAIL,F.RIB)
	for d:float in [-.446,-3.754]:
		for s:float in SIDES:
			var p:=Vector3(s*1.43,.821,d)
			k.tube(p,p-X*s*.977,.264,IRON,10)
			k.tube(p-X*s*.977,p-X*s*1.391,.198,"acb4b5",10,F.INOX)
			k.box(p-X*s*1.332,Vector3(.145,.519,.491),DARK)
			k.box(p-X*s*.455,Vector3(.102,.566,.575),BRASS)
		k.box(Vector3(.0,.426,d),Vector3(1.807,.118,.871),IRON)
	k.box(Vector3(-.871,.886,-2.09),Vector3(1.287,.438,1.082),IRON)
	k.box(Vector3(-.18,.868,-2.09),Vector3(.345,.562,1.194),RAIL)
	k.box(Vector3(.973,.876,-2.09),Vector3(.961,.464,1.111),IRON)
	for y:float in [.63,.778]:
		var a:=Vector3(-1.426,y,-1.11)
		var b:=Vector3(1.426,y,-1.11)
		k.beam(a,(a+b)*.5-Y*.327,.09,.099,"b94333")
		k.beam(b,(a+b)*.5-Y*.327,.09,.099,"b94333")
	k.box(Vector3(.0,.764,-.14),Vector3(1.963,.443,.181),BRASS,F.CAUTION)
	k.box(Vector3(.0,.78,-.053),Vector3(1.272,.393,.066),DARK)
	k.text("紧急制动",Vector3(.0,.781,-.013),.145,SALT)
	k.box(Vector3(.0,1.033,-.096),Vector3(1.852,.109,.178),BRASS)
	k.tube(Vector3(-.802,.804,-.036),Vector3(-.802,.804,.014),.064,GREEN,8,F.LIT)
	k.tube(Vector3(-.386,1.075,-2.386),Vector3(-.386,1.075,-.014),.059,"b6b49e",8,F.INOX)
	k.tube(Vector3(-.386,1.076,-.046),Vector3(-.386,1.076,.034),.116,RAIL,8)
	k.halo(Vector3(.0,1.236,.009),LAMP,.675)

	# Emergency air release with an analogue pressure dial.
	k.push(X*2.85)
	k.box(Vector3(.0,1.218,.064),Vector3(1.146,1.464,.16),"57342d",F.ENAMEL,.043)
	k.face(Vector3(.0,1.218,.149),X*1.013,Y*1.329,"33434a")
	k.text("卸压阀",Vector3(.0,1.75,.154),.166,SALT)
	k.text("0.72 MPa",Vector3(.0,.691,.156),.082,ICE)
	var dial:=Vector3(-.18,1.435,.155)
	k.tube(dial,dial+Z*.043,.18,INK,16)
	k.tube(dial+Z*.043,dial+Z*.051,.15,SALT,16,F.FAIR)
	k.beam(dial+Z*.065,dial+Vector3(.081,.083,.065),.021,.013,"c53317")
	k.ring(dial+Z*.052,.119,.128,RAIL,12)
	k.tube(Vector3(.243,1.429,.152),Vector3(.243,1.429,.19),.051,GREEN,10,F.LIT)
	var hub:=Vector3(.0,1.006,.254)
	k.tube(hub-Z*.132,hub,.127,"b5bdb2",12,F.INOX)
	for j in 12:
		var a:=X.rotated(Z,j*PI/6.)
		var b:=X.rotated(Z,(j+1)*PI/6.)
		k.beam(hub+a*.219,hub+b*.219,.047,.047,"e14c25")
		if j%4==0:k.beam(hub,hub+a*.221,.042,.043,BRASS)
	k.tube(hub,hub+Z*.038,.063,DARK,8)
	k.tube(Vector3(-.495,.823,.124),Vector3(-1.359,.823,.124),.077,"b47742",8)
	k.tube(Vector3(-1.347,.823,.124),Vector3(-1.347,.353,-.758),.078,"7e524a",8)
	k.box(Vector3(0.,2.032,.099),Vector3(1.265,.146,.238),DARK)
	k.box(Vector3(0.,1.973,.195),Vector3(.938,.071,.105),LAMP,F.LIT)
	k.halo(Vector3(.0,1.966,.237),LAMP,1.212)
	k.pop()
	k.pop()

func _open_train(k:Kit)->void:
	k.push(Vector3(5.4,.0,-56.5))
	# A low-floor articulated tram. Level boarding is possible from the
	# side of either vestibule and directly through the torn end gaiters.
	k.box(Y*.043,Vector3(4.87,.054,35.),"878581",F.TILE)
	k.box(Y*3.359,Vector3(4.91,.383,35.),"ced0bf",F.ENAMEL)
	k.box(Y*3.618,Vector3(4.268,.193,34.59),ROOF,F.RIB)
	k.box(Y*3.116,Vector3(.735,.115,34.749),"485259",F.GRILLE)
	for j in 11:
		var p:=Vector3(.0,3.044,(j-5)*3.194)
		k.box(p,Vector3(.48,.069,2.831),LAMP if j!=3 else IRON,F.LIT if j!=3 else F.GRILLE)
		if j%2==0:k.halo(p-Y*.099,LAMP,1.272)
	for s:float in SIDES:
		var side:=X*s
		_stripe(k,1.337*s,.0,.066,35.,BRASS,.074)
		_stripe(k,.993*s,.0,.051,35.,DARK,.074)
		k.box(side*2.343+Y*3.284,Vector3(.339,.54,35.),OXIDE,F.ENAMEL)
		k.box(side*1.991+Y*3.044,Vector3(.479,.318,34.963),"968f80",F.GRILLE)
		k.box(side*1.233+Y*2.795,Vector3(.062,.062,34.908),BRASS)
		var p:=Z*17.458*s
		k.box(p+Y*3.046,Vector3(4.993,.664,.189),DARK,F.ROLLER)
		k.box(p+Y*2.799,Vector3(4.997,.101,.212),BRASS,F.CAUTION)
		k.box(p+Y*.061,Vector3(4.913,.056,.166),RAIL,F.INOX)
		k.push(p,PI if s<0. else .0)
		k.face(Vector3(.0,3.176,.106),X*2.8,Y*.446,INK)
		k.text("临时停靠",Vector3(.0,3.174,.112),.268,LAMP,1.94,.0,true)
		for t:float in SIDES:
			k.box(Vector3(2.104*t,1.443,.014),Vector3(.729,2.796,.178),DARK,F.ROLLER)
			k.box(Vector3(1.754*t,1.468,.083),Vector3(.106,2.826,.089),BRASS)
			k.box(Vector3(2.131*t,2.526,.107),Vector3(.29,.145,.068),"ff6645",F.LIT)
		k.pop()
		for j in 3:
			k.push(Z*(j-1)*13.2+X*(2.491*s),s*.5*PI)
			_saloon(k,j,s)
			k.pop()
		# Sliding door lips and grip poles stay inside the panel footprints.
		for j in SIDES:
			var c:=s*2.382
			_stripe(k,c,j*6.6,.226,4.556,"fbc14d",.078,F.CAUTION)
			k.box(Vector3(c,2.915,j*6.6),Vector3(.212,.313,4.596),DARK)
			k.box(Vector3(c,2.737,j*6.6),Vector3(.076,.051,3.771),ICE,F.LIT)
			k.halo(Vector3(c,2.685,j*6.6),ICE,.9)
	for z:float in [-6.6,6.6]:
		_stripe(k,.0,z,3.298,3.91,"455258",.076,F.RUBBER)
		for s:float in SIDES:
			k.box(Vector3(.0,2.936,z+s*1.825),Vector3(4.88,.334,.171),IRON,F.ROLLER)
			_stripe(k,.0,z+s*1.718,3.413,.091,"c8bd96",.08)
	k.pop()

func _saloon(k:Kit,j:int,s:float)->void:
	k.box(Vector3(.0,1.576,-.112),Vector3(8.593,3.142,.224),"e1d5b7",F.ENAMEL)
	k.face(Vector3(.0,.731,.004),X*8.58,Y*1.338,LAKE,F.ENAMEL)
	k.face(Vector3(.0,1.306,.009),X*8.58,Y*.109,BRASS)
	k.face(Vector3(.0,2.104,.013),X*8.4,Y*1.257,DARK)
	k.text("0%d"%(2-j+1),Vector3(-2.226,.856,.014),.46,SALT)
	k.text("沿   江",Vector3(.483,.856,.014),.244,SALT)
	k.box(Vector3(.0,.365,-.446),Vector3(8.262,.448,.764),IRON,F.GRILLE)
	k.box(Vector3(.0,2.541,-.411),Vector3(8.269,.112,.783),"98a198",F.INOX)
	k.box(Vector3(.0,2.764,-.629),Vector3(8.236,.056,.053),RAIL,F.INOX)
	for i in 4:
		var x:=(i-1.5)*2.014
		var color:="f1c685" if (i+j)%4 else "c39457"
		k.face(Vector3(x,2.103,.017),X*1.819,Y*1.076,color,F.LIT)
		k.face(Vector3(x,2.352,.022),X*1.826,Y*.063,INK)
		k.face(Vector3(x,1.856,-.231),-X*1.838,Y*1.245,IRON)
		k.face(Vector3(x,1.856,-.235),-X*1.701,Y*1.114,"354558",F.GLASS)
		k.face(Vector3(x,2.161,-.239),-X*1.763,Y*.041,"a8a692",F.INOX)
		k.box(Vector3(x,.86,-.352),Vector3(1.972,.613,.184),"195d69" if i!=j else "bf5c36",F.RUBBER)
		k.box(Vector3(x,.597,-.532),Vector3(1.959,.155,.642),"367987" if i!=j else "ce6a41",F.RUBBER)
		if k.tier:
			for gap in [-.316,.316]:
				k.face(Vector3(x+gap,.887,-.447),-X*.023,Y*.571,DARK)
				k.face(Vector3(x+gap,.678,-.624),X*.023,-Z*.44,DARK)
			k.box(Vector3(x,1.134,-.459),Vector3(1.924,.059,.064),RAIL,F.INOX)
			if (i+j)%3==2:
				k.box(Vector3(x,2.769,-.423),Vector3(.685,.318,.477),"795343",F.RUBBER,.046)
				k.box(Vector3(x,2.939,-.412),Vector3(.271,.064,.051),DARK)
		# Straps suspend triangular hand rings clear of the sightline.
		var q:=Vector3(x,2.796,-1.257)
		k.box(q-Y*.087,Vector3(.075,.194,.035),"6a5240")
		k.beam(q-Y*.16,q-Y*.32-X*.118,.038,.038,BRASS)
		k.beam(q-Y*.16,q-Y*.32+X*.118,.038,.038,BRASS)
		k.box(q-Y*.314,Vector3(.241,.044,.044),BRASS)
		k.box(q+Y*.166,Vector3(.041,.342,.051),RAIL)
	for t:float in SIDES:
		k.box(Vector3(t*4.224,1.587,-.432),Vector3(.122,3.076,.853),OXIDE,F.ENAMEL)
		k.box(Vector3(t*4.117,1.581,-.755),Vector3(.066,2.859,.066),BRASS)
		k.face(Vector3(t*4.151,1.817,.005),X*.187,Y*2.285,OXIDE)
	if (j==0 and s<0.) or (j==1 and s>0.):
		k.push(Vector3(1.108,.674,-.572),.09)
		k.box(Vector3(.0,.26,.0),Vector3(.722,.52,.331),"ad703a",F.ENAMEL,.051)
		k.box(Y*.537,Vector3(.257,.084,.049),DARK)
		for t:float in SIDES:k.box(X*t*.207+Y*.263,Vector3(.041,.503,.356),DARK)
		k.pop()

func _booking(k:Kit)->void:
	k.push(OFFICE)
	# Deep eaves and a glazed upper band turn the ticket kiosk into a
	# landmark even from the opposite end of the open carriage.
	k.box(Vector3(.0,1.702,-5.05),Vector3(7.58,3.411,8.48),"b2ad95",F.TILE)
	k.box(Vector3(.0,.456,-5.05),Vector3(7.6,.903,8.51),LAKE,F.TILE)
	k.box(Vector3(.0,3.727,-4.105),Vector3(8.6,.78,11.422),LAKE,F.ENAMEL,.109)
	k.box(Vector3(.0,4.135,-4.105),Vector3(8.78,.12,11.457),"bb6d31",F.ENAMEL)
	k.box(Vector3(.0,4.221,-5.145),Vector3(7.7,.17,8.8),ROOF,F.RIB)
	k.box(Vector3(.0,3.305,-4.105),Vector3(8.571,.127,11.38),DARK)
	k.box(Vector3(.0,3.219,.423),Vector3(6.865,.063,.25),LAMP,F.LIT)
	k.box(Vector3(.0,.501,-.405),Vector3(7.6,1.002,.773),IRON,F.RIB)
	k.box(Vector3(.0,1.024,-.4),Vector3(7.576,.103,.794),"bcb08c",F.INOX)
	k.box(Vector3(.0,.882,-.016),Vector3(7.54,.111,.041),BRASS)
	k.face(Vector3(.0,2.056,-.789),X*7.343,Y*1.884,DARK)
	k.text("值勤室",Vector3(-1.312,3.732,1.619),.447,SALT,2.76,.0,true)
	k.text("当班人员",Vector3(1.675,3.728,1.619),.313,LAMP,2.76,.0,true)
	# A platform clock is hung from the fascia between the two booths.
	var clock:=Vector3(.0,2.71,.461)
	k.box(clock+Y*.338,Vector3(.18,.514,.15),IRON)
	k.tube(clock-Z*.199,clock+Z*.085,.441,DARK,20)
	k.tube(clock+Z*.083,clock+Z*.104,.38,"f4dfb9",24,F.LIT)
	for h in 12:
		var d:=Y.rotated(Z,h*PI/6.)
		k.face(clock+Z*.111+d*.307,d.cross(Z)*.025,d*.09,DARK)
	k.beam(clock+Z*.116,clock+Z*.116+X*.194-Y*.087,.041,.041,INK)
	k.beam(clock+Z*.122,clock+Z*.122-X*.067-Y*.248,.03,.032,INK)
	for s:float in SIDES:
		k.push(Vector3(s*1.8,.0,.0))
		for j in 3:
			var pane:=Vector3((j-1)*1.151,2.023,-.775)
			k.face(pane,X*1.074,Y*1.758,"b77b45" if j!=1 else "553f3a",F.LIT if j!=1 else F.GLASS)
			k.face(pane+Z*.012+Y*.519,X*1.079,Y*.057,IRON)
			k.face(pane+Z*.006+Y*.658,X*.978,Y*.044,LAMP,F.LIT)
			if j!=1:
				k.face(pane+Z*.014-Y*.539,X*1.075,Y*.697,"695345",F.GRILLE)
				if k.tier:
					for n in 6:
						k.face(pane+Vector3(-.407+.158*n,-.057,.022),X*.118,Y*(.253+.041*(n%3)),"45494b")
		k.box(Vector3(.0,2.004,-.713),Vector3(.864,1.532,.111),DARK,F.RIB)
		k.text("01" if s<0. else "02",Vector3(.0,2.51,-.646),.287,LAMP,.64,.0,true)
		_terminal(k,s>0.)
		k.halo(Vector3(.0,3.092,.422),LAMP,1.633)
		k.pop()
		k.push(Vector3(3.797*s,.0,-5.05),PI*.5*s)
		k.face(Y*2.127,X*8.14,Y*1.963,IRON)
		for j in 7:
			var pane:=Vector3((j-3)*1.144,2.127,.008)
			k.face(pane,X*1.075,Y*1.814,"c89056" if j in [0,1,4] else "3e5156",F.LIT if j in [0,1,4] else F.GLASS)
			k.face(pane+Y*.458+Z*.008,X*1.098,Y*.042,IRON)
		k.box(Y*1.106,Vector3(8.285,.113,.149),ROOF)
		k.text("运维中心",Vector3(.0,3.703,.522),.385,SALT)
		k.pop()
		# Lockers on the back wall face the emergency road.
		k.push(Vector3(s*1.862,0.,-9.319),PI)
		k.box(Y*1.466,Vector3(3.386,2.915,.084),IRON)
		k.face(Y*1.45+Z*.049,X*3.195,Y*2.72,ROOF,F.ROLLER)
		k.face(Y*1.448+Z*.056,X*1.412,Y*.394,"93352a")
		k.text("非请勿入",Y*1.45+Z*.069,.207,SALT)
		k.pop()
	k.pop()

func _terminal(k:Kit,aux:bool)->void:
	k.push(Vector3(.0,1.071,-.34))
	k.box(Vector3(.0,.328,-.115),Vector3(1.103,.657,.31),"16232b",F.RUBBER,.029)
	k.face(Vector3(.0,.338,.047),X*.951,Y*.492,"243f49",F.SCAN)
	k.text("应急电源" if aux else "值班记录",Vector3(-.12,.472,.057),.122,ICE,.593,.0,true)
	for j in 4:
		var w:=.444-j*.043
		k.face(Vector3(-.39+.5*w,.351-j*.061,.056),X*w,Y*.016,GREEN if j==0 else "90b5bb",F.LIT)
	k.box(Vector3(.0,.047,.156),Vector3(1.136,.112,.35),IRON,F.ENAMEL,.024)
	k.box(Vector3(.437,.134,.285),Vector3(.173,.065,.171),DARK)
	k.cylinder(Vector3(.437,.179,.285),.063,.058,GREEN,10,F.LIT)
	if aux:
		for s:float in SIDES:
			k.box(Vector3(s*.251-.069,.125,.192),Vector3(.09,.097,.149),IRON)
			k.beam(Vector3(s*.251-.069,.144,.188),Vector3(s*.251-.069,.401,.319),.038,.038,BRASS)
		k.box(Vector3(-.069,.396,.322),Vector3(.644,.07,.091),"cc4926",F.RUBBER,.018)
	else:
		for j in 3:
			for i in (10 if k.tier else 3):
				var w:=.692/(10. if k.tier else 3.)
				k.box(Vector3(-.459+w*(i+.5),.113,.232-j*.079),Vector3(w-.011,.035,.065),"899791")
		k.box(Vector3(.887,.139,-.014),Vector3(.434,.27,.457),"b4b0a4",F.ENAMEL,.038)
		k.face(Vector3(.887,.175,.219),X*.326,Y*.061,INK)
		k.face(Vector3(.887,.128,.281),X*.244,Z*.118-Y*.091,SALT)
	k.pop()

# Distinct low cover profiles. The footprint and top always follow the
# survey, including the wheels of the baggage carts.
func _cover(k:Kit,item:Dictionary,id:int)->void:
	var r:Rect2=item.rect
	var w:=r.size.x
	var d:=r.size.y
	var h:float=item.h
	var p:=r.get_center()
	k.push(Vector3(p.x,.0,p.y))
	match item.type:
		"steel":
			k.box(Y*.286,Vector3(w,.201,d),DARK)
			k.box(Y*(h+.35)*.5,Vector3(w-.097,h-.354,d-.08),LAKE if id%2 else OXIDE,F.ENAMEL)
			for s:float in SIDES:
				k.box(Z*(d*.5-.027)*s+Y*(h-.137),Vector3(w,.092,.06),SALT)
				k.push(Z*(d*.5+.01)*s,PI if s<0. else .0)
				k.text("转运区",Y*(h-.346),.176,SALT)
				k.pop()
				for t:float in SIDES:
					var q:=X*(w*.5-.206)*t+Z*(d*.5-.151)*s
					if k.tier:k.tube(q+Y*.184-Z*.145,q+Y*.184+Z*.145,.163,INK,10,F.RUBBER)
					else:k.box(q+Y*.163,Vector3(.276,.29,.258),INK)
					k.box(q+Y*((h+.299)*.5),Vector3(.076,h-.299,.323),RAIL,F.INOX)
		"case":
			var half:=w*.5
			for s:float in SIDES:
				k.push(X*w*.25*s)
				k.box(Y*(h-.137)*.5,Vector3(half-.044,h-.135,d),"546156" if id%2 else "78614c",F.RIB,.039 if k.tier else .0)
				k.box(Y*(h-.085),Vector3(half-.031,.166,d),IRON,F.ENAMEL)
				for t:float in SIDES:
					k.box(X*half*.316*t+Y*h*.5,Vector3(.076,h,d+.026),BRASS if id%3==0 else DARK)
					k.box(Z*d*.5*t+Y*h*.56,Vector3(.35,.159,.039),DARK)
					k.box(Z*(d*.5+.034)*t+Y*h*.584,Vector3(.233,.058,.052),"99a7a1",F.INOX)
					if k.tier:k.text("K-07",Z*(d*.5+.012)*t+Y*h*.318,.091,SALT,.394,PI if t<0. else .0)
				k.pop()
		"concrete":
			k.box(Y*.132,Vector3(w,.261,d),"98958b",F.CAST)
			k.box(Y*h*.599,Vector3(w-.055,h*.765,d*.718),"b5aea0",F.CAST,.04 if k.tier else .0)
			k.box(Y*(h-.087),Vector3(w,.173,d*.815),BRASS,F.CAUTION)
			for s:float in SIDES:
				k.box(Y*.574+X*s*w*.353,Vector3(.196,.613,d*.735),"b73c24")
				k.box(Y*.593+X*s*w*.353,Vector3(.205,.105,d*.742),SALT)
		"container":
			var body:String=["824233","516565","b8742d","336175"][id%4]
			k.box(Y*h*.5,Vector3(w-.127,h-.068,d-.152),body,F.RIB)
			for s:float in SIDES:
				k.push(Z*s*(d*.5-.044),PI if s<0. else .0)
				k.face(Y*h*.5,X*(w-.213),Y*(h-.272),body,F.ENAMEL)
				k.face(Y*h*.5+Z*.005,X*.036,Y*(h-.196),INK)
				for t:float in SIDES:
					k.box(X*(w*.5-.075)*t+Y*h*.5,Vector3(.148,h,.143),IRON)
					k.box(X*w*.329*t+Y*h*.5,Vector3(.058,h-.08,.067),"98a09b",F.INOX)
					k.box(Y*(.064 if t<0. else h-.064),Vector3(w,.122,.094),IRON)
					if k.tier:
						for y:float in [.321,.791]:
							k.box(X*w*.329*t+Y*y*h,Vector3(.134,.083,.129),IRON)
				k.text("B07-32",Vector3(w*.161,h-.366,.012),.13,SALT,w*.236)
				k.pop()
				k.push(X*s*(w*.5-.052),PI*.5*s)
				k.text("港北物流",Y*(h*.578),.355,SALT,d*.669)
				k.box(Y*.2,Vector3(d,.088,.065),BRASS)
				k.pop()
		"winch":
			k.box(Y*.312,Vector3(w,.623,d),"8c8d86",F.CAST)
			k.box(Y*1.365,Vector3(w-.161,1.518,d-.13),ROOF,F.ENAMEL,.061)
			k.box(Y*2.12,Vector3(w,.142,d),IRON)
			k.box(Y*.787,Vector3(w-.112,.198,d-.109),BRASS,F.CAUTION)
			for s:float in SIDES:
				k.push(Z*s*(d*.5-.055),PI if s<0. else .0)
				k.face(Y*1.364,X*(w-.361),Y*.709,DARK,F.GRILLE)
				k.text("10 kV",Y*1.894,.191,SALT)
				k.pop()
	k.pop()

# Cross-spans at 23 metre centres. The return wire sags between supports
# but the lower contact wire stays level for the raised pantographs.
func _yard(k:Kit)->void:
	for i in 6:
		var z:=10.-23.*i
		k.push(Z*z)
		_bridge(k,i)
		for x:float in TRACKS:
			var p:=Vector3(x,5.78,.0)
			k.box(p+Y*.779,Vector3(.091,1.559,.093),IRON)
			k.box(p+Y*1.273,Vector3(.275,.411,.278),"915b3e",F.GRILLE)
			k.beam(p+Y*.634,p-X*.991,.061,.067,IRON)
			k.box(p,Vector3(2.009,.07,.087),IRON)
			if k.tier:
				for h:float in [1.113,1.239,1.382]:
					k.cylinder(p+Y*h,.203,.067,"adb2ad",6)
			if i==5:continue
			k.beam(p,p-Z*23.,.04,.042,INK)
			var prev:=p+Y*.968
			for j in 4:
				var along:=(j+1)*.25
				var end:=p-Z*23.*along+Y*(.968-2.7*along*(1.-along))
				k.beam(prev,end,.047,.048,DARK)
				if k.tier and j<3:k.beam(end,p-Z*23.*along,.026,.027,IRON)
				prev=end
		k.pop()
	for s:float in SIDES:
		k.push(Vector3(-s*19.277,.0,-56.5),PI*.5*s)
		k.box(Y*.345,Vector3(137.,.671,.508),"858684",F.CAST)
		k.box(Y*1.498,Vector3(137.,.104,.112),OXIDE)
		k.box(Y*1.063,Vector3(137.,.059,.078),RAIL)
		for i in 35:
			var q:=Vector3(-68.+4.*i,.773,.0)
			k.box(q,Vector3(.155,1.574,.212),IRON)
			if i%4==0:
				k.box(q+Y*.62,Vector3(.311,.438,.294),DARK)
				k.face(q+Vector3(.0,.655,.152),X*.168,Y*.156,LAMP,F.LIT)
		for j in 6:
			var q:=X*(j-2.5)*23.
			k.push(q)
			_lamppost(k,j)
			k.pop()
		k.pop()
	for z:float in [-19.,-58.,-96.]:
		k.push(Vector3(-23.2,.0,z))
		_siding(k,LAKE if z==-19. else "815449")
		k.pop()
	for z:float in [-.5,-79.,-115.]:
		k.push(Vector3(23.34,.0,z),PI)
		_siding(k,"a64331" if z==-.5 else "355968")
		k.pop()
	# Drop a pair of current collectors directly under the contact wires.
	for p:Vector3 in [Vector3(-6.2,4.06,-15.),Vector3(13.,4.06,-23.2),Vector3(-6.2,4.06,-52.7),Vector3(-13.4,4.06,-82.4)]:
		for s:float in SIDES:
			var q:=p+X*s*.636
			k.beam(q-Z*.778,q+Z*.578+Y*.839,.096,.097,OXIDE)
			k.beam(q+Z*.578+Y*.839,q+Y*1.628,.092,.093,OXIDE)
			k.box(q+Y*.839+Z*.578,Vector3(.211,.189,.214),IRON)
		k.box(p+Y*1.664,Vector3(2.268,.086,.249),DARK)
		k.box(p+Y*1.729,Vector3(1.941,.041,.093),"ab8450",F.INOX)

func _bridge(k:Kit,i:int)->void:
	for h:float in [7.329,8.573]:
		k.box(Y*h,Vector3(42.,.199,.429),IRON)
		if k.tier:k.box(Y*(h+.089),Vector3(42.1,.074,.564),RAIL)
	for j in 28:
		var a:=Vector3(-21.+1.5*j,7.329 if j%2==0 else 8.573,.0)
		var b:=a+Vector3(1.5,1.244 if j%2==0 else -1.244,.0)
		if k.tier:k.beam(a,b,.142,.136,ROOF)
		else:
			k.face((a+b)*.5,b-a,Y*.16,RAIL)
			k.face((a+b)*.5,a-b,Y*.16,RAIL)
	for s:float in SIDES:
		var foot:=X*20.616*s
		for t:float in SIDES:
			var toe:=foot+Z*2.164*t
			k.box(toe+Y*.577,Vector3(1.09,1.16,1.081),"898a81",F.CAST)
			k.beam(toe+Y*.999,foot+Y*8.946,.412,.446,OXIDE)
		k.beam(foot+Y*4.366,foot+Y*7.331-X*s*3.081,.301,.316,OXIDE)
		k.box(foot+Y*3.677,Vector3(.373,.299,3.12),IRON)
		k.box(foot+Y*8.686,Vector3(.648,.734,.847),BRASS)
		var p:=Vector3(11.4*s,8.46,.0)
		k.box(p,Vector3(2.86,.752,.711),DARK)
		k.box(p+Z*.372,Vector3(2.593,.429,.074),ICE,F.LIT)
		if k.tier:
			for j in 4:
				k.box(p+X*(j-1.5)*.633+Z*.421,Vector3(.059,.503,.067),DARK)
	# Suspended signal heads and porcelain route numbers.
	for j in 2:
		var id:=(i+2*j+1)%5
		var p:=Vector3(TRACKS[id]+1.826,6.048,.0)
		k.box(p,Vector3(.71,2.496,.429),DARK,F.RUBBER,.096 if k.tier else .0)
		for n in 3:
			var lens:=p+Vector3(.0,.394-n*.549,.236)
			var light:=(n==0 and (i+j)%3!=2) or (n==1 and (i+j)%3==2)
			var tint:=("ff4a2b" if n==0 else "ffb134") if light else INK
			if k.tier:
				k.tube(lens-Z*.059,lens+Z*.156,.243,IRON,10)
				k.tube(lens+Z*.156,lens+Z*.167,.188,tint,10,F.LIT if light else F.RUBBER)
				k.box(lens+Vector3(.0,.244,.177),Vector3(.54,.061,.564),DARK)
			else:k.face(lens,X*.354,Y*.371,tint,F.LIT if light else F.RUBBER)
			if light:k.halo(lens+Z*.22,tint,.688)
		k.box(p+Vector3(.858,.022,.0),Vector3(1.169,1.047,.115),BRASS)
		k.text("0%d"%(id+1),p+Vector3(.861,.022,.067),.562,INK,.911)
		k.text("0%d"%(id+1),p+Vector3(.861,.022,-.067),.562,INK,.911,PI)

func _lamppost(k:Kit,j:int)->void:
	k.box(Y*3.929,Vector3(.186,7.85,.176),IRON)
	k.box(Y*.955,Vector3(.344,1.799,.393),BRASS,F.CAUTION)
	k.beam(Y*7.31,Y*8.385+Z*2.866,.148,.169,IRON)
	k.beam(Y*6.715,Y*8.209+Z*2.419,.075,.08,RAIL)
	k.box(Y*8.307+Z*2.88,Vector3(.701,.213,1.145),DARK)
	k.box(Y*8.189+Z*2.88,Vector3(.607,.086,1.01),LAMP if j%3 else ICE,F.LIT)
	if k.tier:k.halo(Y*8.121+Z*2.88,LAMP if j%3 else ICE,1.375)

func _siding(k:Kit,body:String)->void:
	k.layer=k.background
	k.box(Y*.688,Vector3(3.331,1.014,34.845),DARK)
	for s:float in SIDES:
		k.push(Z*s*8.773)
		k.box(Y*2.192,Vector3(3.983,2.843,17.207),body,F.ENAMEL)
		k.box(Y*3.639,Vector3(3.483,.32,17.133),RAIL,F.RIB)
		k.push(X*2.,PI*.5)
		k.face(Y*2.398,X*17.083,Y*1.29,INK)
		k.face(Y*1.543,X*17.194,Y*.123,SALT)
		for j in 9:
			var p:=Vector3((j-4)*1.821,2.389,.008)
			if j in [1,7]:
				k.face(p-Y*.264,X*1.658,Y*2.55,"9d9d90")
				k.face(p+Z*.013,X*1.256,Y*1.038,"425965",F.GLASS)
			else:
				var lit:=(j+int(s))%3!=1
				k.face(p,X*1.514,Y*.988,"b99064" if lit else "1f3541",F.LIT if lit else F.GLASS)
				if k.tier:k.face(p+Y*.23+Z*.009,X*1.516,Y*.064,IRON)
		k.pop()
		k.pop()
	k.layer=k.structure

func _exit(k:Kit)->void:
	k.push(Vector3(-4.5,.0,-125.12))
	# Cross over the buffer stops and through a raised roller door. The
	# recess continues beyond the transition point into the north building.
	for s:float in SIDES:
		var x:=s*3.491
		k.box(Vector3(x,2.28,-3.599),Vector3(.631,4.58,7.21),"c8c7bd",F.TILE)
		k.box(Vector3(x,2.159,.076),Vector3(.678,4.34,.211),LAKE,F.ENAMEL)
		k.box(Vector3(x,1.23,.202),Vector3(.166,2.354,.092),BRASS,F.CAUTION)
		k.box(Vector3(x,3.111,.207),Vector3(.156,1.221,.096),ICE,F.LIT)
		k.halo(Vector3(x,3.108,.296),ICE,1.573)
		k.box(Vector3(s*2.499,1.244,-6.894),Vector3(1.244,2.493,.172),LAKE,F.ENAMEL)
		k.box(Vector3(s*2.499,1.72,-6.776),Vector3(.881,.67,.094),"7fadb5",F.GLASS)
		_stripe(k,2.681*s,-3.117,.11,9.15,"eac25a",.021)
		var width:=21.+4.5*s
		k.push(X*(3.818+width*.5)*s)
		k.box(Vector3(.0,3.247,-4.851),Vector3(width,6.496,9.702),"827f76",F.CAST)
		k.box(Vector3(.0,.899,.025),Vector3(width,1.798,.074),"405865",F.TILE)
		for j in 3:
			var q:=Vector3((2.74+j*5.35-width*.5)*s,2.446,.137)
			k.box(q,Vector3(4.827,4.932,.264),IRON)
			k.face(q+Z*.144,X*4.308,Y*4.338,"64717a",F.ROLLER)
			k.face(q+Y*1.349+Z*.163,X*4.309,Y*.139,BRASS,F.CAUTION)
			k.text("0%d"%(j+1+(3 if s>0. else 0)),q+Z*.168,.784,SALT)
			k.box(q+Y*2.362+Z*.194,Vector3(2.39,.097,.115),LAMP,F.LIT)
			if k.tier:
				k.box(q+X*s*2.608,Vector3(.326,5.179,.534),OXIDE)
				k.face(q-Y*.988+Z*.181,X*1.844,Y*.427,IRON)
				k.text("检修中",q-Y*.988+Z*.188,.231,BRASS)
		k.pop()
	k.box(Vector3(.0,4.966,-4.977),Vector3(7.639,2.16,9.812),IRON)
	k.box(Vector3(.0,4.133,.064),Vector3(6.484,1.381,.187),ROOF,F.ROLLER)
	k.box(Vector3(.0,3.467,.075),Vector3(6.515,.173,.23),BRASS,F.CAUTION)
	k.box(Vector3(.0,4.448,.309),Vector3(7.654,1.364,.357),LAKE,F.ENAMEL)
	k.text("北楼连廊",Vector3(.0,4.419,.497),.674,SALT,3.458,.0,true)
	for s:float in SIDES:
		k.beam(Vector3(2.54*s,4.403,.508),Vector3(2.857*s,4.724,.508),.039,.091,ICE,F.LIT)
		k.beam(Vector3(2.857*s,4.724,.508),Vector3(3.174*s,4.403,.508),.039,.091,ICE,F.LIT)
		k.box(Vector3(2.857*s,4.341,.508),Vector3(.093,.582,.046),ICE,F.LIT)
	k.box(Vector3(.0,5.298,1.226),Vector3(8.466,.352,3.719),IRON)
	k.box(Vector3(.0,5.352,3.093),Vector3(8.432,.119,.112),BRASS)
	k.box(Vector3(.0,5.096,2.911),Vector3(6.156,.114,.158),LAMP,F.LIT)
	k.box(Vector3(.0,1.976,-7.137),Vector3(6.663,4.03,.259),"a1a798",F.TILE)
	k.box(Vector3(.0,1.968,-6.978),Vector3(3.23,3.935,.148),DARK)
	k.face(Vector3(.0,1.855,-6.889),X*2.994,Y*3.623,"7facae",F.GLASS)
	k.text("安全出口",Vector3(.0,3.245,-6.865),.284,GREEN,2.525,.0,true)
	k.box(Vector3(.0,3.778,-4.274),Vector3(4.379,.221,2.464),ICE,F.LIT)
	k.halo(Vector3(.0,3.486,-3.999),ICE,2.247)
	k.box(Vector3(.0,1.73,-6.861),Vector3(.118,2.822,.111),DARK)
	k.pop()
	_facade(k,Vector3(1.3,6.,-131.1),.0,14,4)

func _departure(k:Kit)->void:
	k.push(Z*12.,PI)
	for s:float in SIDES:
		k.box(Vector3(s*11.1,.733,-.354),Vector3(15.852,1.493,.651),"8c8a80",F.CAST)
		k.box(Vector3(s*11.1,1.469,-.354),Vector3(15.868,.127,.676),BRASS,F.CAUTION)
		k.box(Vector3(s*11.1,2.173,-.354),Vector3(15.868,.08,.119),IRON)
		for i in 7:k.box(Vector3(s*(3.297+2.544*i),1.804,-.354),Vector3(.079,.81,.084),IRON)
	if k.arrival==3:
		# Only one stair occupies the well, right up to the track bed.
		for s:float in SIDES:
			k.box(Vector3(2.5*s,.641,-.354),Vector3(1.23,1.31,.64),IRON)
			k.face(Vector3(2.5*s,1.19,-.027),X*.93,Y*.147,BRASS,F.CAUTION)
		k.pop()
		return
	for i in 18:
		k.box(Vector3(.0,.086+i*.194,-.172-i*.344),Vector3(6.241,.18,.35),ROOF,F.RIB)
		if k.tier or i%4==0:
			k.box(Vector3(.0,.162+i*.194,-i*.344),Vector3(6.267,.063,.042),BRASS)
	k.box(Vector3(.0,3.37,-7.781),Vector3(6.291,.203,3.174),IRON)
	for s:float in SIDES:
		k.beam(Vector3(s*3.063,.0,.0),Vector3(s*3.063,3.394,-6.157),.223,.301,IRON)
		for h:float in [.598,1.18]:
			k.beam(Vector3(s*3.078,h,.0),Vector3(s*3.078,3.468+h,-6.137),.083,.084,BRASS)
		for j in 7:
			k.box(Vector3(s*3.081,.574+j*.579,-j*1.021),Vector3(.064,1.18,.091),RAIL)
		k.box(Vector3(s*3.062,3.079,-6.277),Vector3(.234,6.163,.225),IRON)
	k.box(Vector3(.0,5.944,-6.269),Vector3(6.312,.881,.211),LAKE)
	k.text("专用梯",Vector3(.0,5.954,-6.135),.453,SALT)
	k.box(Vector3(.0,5.463,-6.199),Vector3(4.42,.122,.245),LAMP,F.LIT)
	k.box(Vector3(.0,2.299,-13.802),Vector3(44.,4.625,10.),"6d7776",F.CAST)
	k.pop()
	_facade(k,Vector3(.0,3.383,26.6),PI,10,6)

func _facade(k:Kit,origin:Vector3,yaw:float,bays:int,floors:int)->void:
	k.push(origin,yaw)
	k.layer=k.background
	var w:=3.52*bays
	var h:=3.67*floors
	k.box(Vector3(.0,h*.5,-4.9),Vector3(w,h,9.8),"536068",F.CAST)
	k.box(Vector3(.0,h,-4.861),Vector3(w+.72,.663,10.22),IRON)
	for j in floors:
		var y:=1.816+j*3.67
		k.face(Vector3(.0,y,.035),X*(w-.32),Y*2.734,DARK)
		for i in bays:
			var pane:=Vector3((i+.5)*3.52-w*.5,y,.061)
			var lit:=(i*7+j*13)%11<4
			k.face(pane,X*3.292,Y*2.314,"c99350" if lit else "344350",F.LIT if lit else F.GLASS)
			if k.tier:
				k.face(pane+Z*.023,X*.126,Y*2.318,IRON)
				k.face(pane+Y*.641+Z*.052,X*3.284,Y*.086,DARK)
		k.box(Vector3(.0,y-1.252,.175),Vector3(w,.254,.475),ROOF)
	for i in range(0,bays+1,2):
		k.box(Vector3(i*3.52-w*.5,h*.5,.216),Vector3(.337,h+.17,.631),IRON)
	k.layer=k.structure
	k.pop()

func _skyline(k:Kit)->void:
	# A ladder of maintenance sheds and flats recedes into the storm.
	for s:float in SIDES:
		for i in 4:
			var z:=6.-44.*i+5.*s
			var h:=(i*5+int(s)+1)%4+2
			_facade(k,Vector3(-s*(29.+i%2*6.),.0,z),s*PI*.5,12,h)
	k.layer=k.background
	for s:float in SIDES:
		for j in 14:
			var p:=Vector3(s*k.rng.randf_range(47.,72.),.0,37.-15.4*j)
			var h:=k.rng.randf_range(19.,54.)
			var d:=k.rng.randf_range(9.,18.)
			k.box(p+Y*h*.5,Vector3(13.,h,d),"415060" if j%2 else "57616c",F.CAST)
			k.box(p+Y*(h+.744),Vector3(7.,1.74,d*.745),IRON)
			k.push(p,-s*PI*.5)
			for i in range(3,int(h)-1,4):
				var q:=Vector3(.0,i,6.55)
				k.face(q,X*d*.967,Y*1.91,IRON,F.GLASS)
				if (j+i)%3!=0:
					k.face(q+Z*.053+X*k.rng.randf_range(-d*.28,d*.28),X*2.864,Y*1.231,"b59163",F.LIT)
			k.pop()
		for j in 4:
			var p:=Vector3(s*(18.+j*13.2),.0,-157.-j*3.8)
			var h:=22.+float((j*11+int(s)*5+24)%19)
			k.box(p+Y*h*.5,Vector3(12.6,h,19.),"415363",F.RIB)
			for i in range(7,int(h),4):
				k.face(p+Vector3(.0,i,9.62),X*12.,Y*1.774,DARK,F.GLASS)
			k.box(p+Y*h,Vector3(5.6,3.724,6.32),IRON)
	# Striped ventilator stacks over the repair hall.
	for j in 3:
		var base:=Vector3(-34.-j*4.6,10.,-93.+j*7.6)
		var rise:=24.+j*3.
		k.tube(base,base+Y*rise,2.022,"8b8c8a",10,F.CAST,false,1.366)
		for i in 3:
			var band:=base+Y*(rise-i*3.1)
			k.tube(band-Y*1.62,band,1.445+i*.092,OXIDE,10,F.ENAMEL,false)
		k.cylinder(base+Y*rise,1.714,.272,IRON,10)
		k.box(base+Y*(rise+.326),Vector3(.391,.371,.398),"ff442a",F.LIT)
	# High glazed signal box cantilevered over the sidings opposite the crash.
	var box:=Vector3(29.,15.381,-55.)
	k.box(box+Y*2.422,Vector3(10.283,5.411,19.),DARK,F.GLASS)
	k.box(box+Y*5.273,Vector3(11.415,.667,20.1),ROOF)
	k.box(box-Y*.378,Vector3(10.563,1.412,19.26),"813627")
	for s:float in SIDES:
		k.box(box+Z*s*6.729-Y*7.613,Vector3(3.847,15.379,2.127),IRON)
		k.beam(box+Z*s*6.729-Y*6.083,box+Z*s*6.729-X*4.823,.698,.781,IRON)
	for i in 11:
		k.face(box+Vector3(-5.163,2.83,(i-5)*1.686),Z*1.55,Y*3.677,"d39e70" if i%4 else "342f31",F.LIT)
	k.box(box+Vector3(-5.212,3.898,.0),Vector3(.134,.161,18.871),IRON)
	k.box(box+Y*10.11,Vector3(.234,13.,.225),DARK)
	k.box(box+Y*16.739,Vector3(.336,.386,.335),"ff3927",F.LIT)
	k.layer=k.structure

var _rescue:=Rescue.new()
var _lever:MeshInstance3D
var _drawbar:MeshInstance3D
var _strike:MeshInstance3D
var _papers:MeshInstance3D
var _position:=.0
var _target:=.0
var _last:=.0

func _rig(root:Node3D,k:Kit,paint:Material,label:String,p:Vector3)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=k.background.mesh()
	node.material_override=paint
	node.position=p
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers=1|16
	root.add_child(node)
	return node

func animate(root:Node3D,layout:Dictionary,paint:Material,tier:int)->void:
	_rescue.animate(root,layout,paint,tier)
	var k:=Kit.new()
	k.layer=k.background
	k.beam(Vector3.ZERO,Vector3(.343,.504,.078),.093,.098,BRASS)
	k.box(Vector3(.376,.556,.078),Vector3(.413,.123,.142),"c63221",F.RUBBER,.026)
	k.box(Vector3(.376,.552,.078),Vector3(.296,.13,.148),"ff6734",F.ENAMEL)
	_lever=_rig(root,k,paint,"Release",Vector3(-4.062,1.076,-41.014))
	_lever.rotation.y=PI*.5
	k=Kit.new()
	k.layer=k.background
	k.box(Vector3(.0,.0,-.241),Vector3(.746,.417,.909),"838886",F.ENAMEL,.043)
	k.box(Vector3(.0,.0,.077),Vector3(.978,.438,.391),BRASS,F.CAUTION)
	_drawbar=_rig(root,k,paint,"Jaw",Vector3(-6.19,.873,-41.557))
	k=Kit.new()
	k.layer=k.background
	# Lighting in field_scene.gd supplies two short sky pulses. A nearby
	# branch is displaced in depth so the fork also reads from the exit.
	var tip:=Vector3(-6.,19.,-142.)
	k.rng.seed=1743
	for i in 18:
		var next:=tip+Vector3(k.rng.randf_range(-4.,4.9),k.rng.randf_range(1.32,4.21),.0)
		k.beam(tip,next,.303,.349,"fafaff",F.LIT)
		if i%4==1:
			var a:=next
			for j in 5:
				var b:=a+Vector3(k.rng.randf_range(-4.8,1.6),k.rng.randf_range(-2.5,.4),-1.)
				k.beam(a,b,.16,.161,"dcfaff",F.LIT)
				a=b
		tip=next
	_strike=_rig(root,k,paint,"Flash",Vector3.ZERO)
	_strike.visible=false
	k=Kit.new()
	k.layer=k.background
	for i in 9:
		var q:=Vector3(k.rng.randf_range(-1.77,2.79),k.rng.randf_range(.0,.594),k.rng.randf_range(-3.6,2.2))
		var right:=X.rotated(Y,i*.711)
		var up:=right.cross(Y).rotated(right,.39*i)
		k.face(q,right*.24,up*.324,SALT)
		k.face(q,-right*.24,up*.324,"c1b6a1")
	_papers=_rig(root,k,paint,"Waybills",Vector3.ZERO)
	_position=.0
	_target=.0
	_last=.0
	seek(.0)

func react(step:int,complete:bool)->void:
	_rescue.react(step)
	_target=1. if step>=1 or complete else .0
	if _last<=.0 or _target==.0:
		_position=_target
		_set_release()

func _set_release()->void:
	var u:=smoothstep(.0,1.,_position)
	_lever.rotation=Vector3(.0,PI*.5,-1.561*u)
	_drawbar.position.z=-41.557-.54*u

func seek(time:float)->void:
	_rescue.seek(time)
	if _position!=_target:
		_position=move_toward(_position,_target,absf(time-_last)*2.43)
		_set_release()
	_last=time
	var pulse:=fmod(time,19.8)
	_strike.visible=absf(pulse-7.45)<.061 or absf(pulse-7.78)<.099
	var u:=fmod(time*.134+.128,1.)
	var a:=sin(PI*u)
	_papers.position=Vector3(lerpf(2.,16.,u),a*(.92+.285*sin(36.*u))-.24,-84.-u*3.276)
	_papers.rotation=Vector3(a*.287*cos(29.*u),.931*u,a*.171*sin(17.*u))

func _evacuation(k:Kit)->void:
	# The impact shoved the amber car into its stops. Its emergency
	# shutter is buckled, one wiper is gone and the pilot hangs by a pin.
	k.push(Vector3(-13.4,.0,-74.))
	for i in 5:
		var tint:=OXIDE if i%2 else "712c1f"
		k.beam(Vector3(-1.91,.281+i*.122,.054),Vector3(-.148,.176+i*.192,.083),.16,.118,tint)
		k.beam(Vector3(-.131,.163+i*.189,.083),Vector3(.906,.237+i*.086,.049),.158,.118,IRON)
	k.beam(Vector3(.832,.231,.063),Vector3(1.791,.887,.071),.157,.194,BRASS,F.CAUTION)
	k.face(Vector3(-1.286,1.257,.088),X*1.144+Y*.294,Y*.428,DARK,F.GRILLE)
	k.tube(Vector3(1.196,.396,.021),Vector3(1.595,1.647,.042),.071,"9f4c31",6)
	for i in 7:
		var a:=(i-3)*.127
		k.face(Vector3(.53+a,1.71+a*.32,.056),X*.066+Y*.302,-X*.437+Y*.052,"67473a")
	# Skids and fallen glass remain flat so both flanking routes stay clear.
	for s:float in SIDES:
		_stripe(k,s*1.032,2.12,.096,4.127,"683c2a",.043)
		k.face(Vector3(s*1.017,.044,1.628),X*.047,X*.221*s-Z*3.194,"272328")
	for i in (67 if k.tier else 21):
		var p:=Vector3(k.rng.randf_range(-2.697,2.956),.059,k.rng.randf_range(.175,3.141))
		var d:=X.rotated(Y,k.rng.randf_range(-PI,PI))
		k.tri(p,p+d*k.rng.randf_range(.057,.247),p+d.cross(Y)*-.114,"85adb5" if i%3 else RAIL,F.INOX)
	k.pop()
	# Emergency luggage was left open on a seat in the first car.
	k.push(Vector3(3.598,.688,-42.286),PI*.5+.027)
	k.box(Y*.101,Vector3(.924,.199,.43),"872e24",F.RUBBER,.033)
	k.box(Y*.198,Vector3(.811,.048,.359),INK)
	k.box(Y*.079+Z*.221,Vector3(.248,.082,.033),IRON)
	k.orient(Vector3(.0,.421,-.143),Basis(X,-.067))
	k.box(Vector3.ZERO,Vector3(.953,.471,.088),"c54b29",F.RUBBER,.039)
	k.face(Z*.049,X*.835,Y*.351,"a33824")
	k.face(Z*.054,X*.064,Y*.25,SALT,F.FAIR)
	k.face(Z*.056,X*.253,Y*.066,SALT,F.FAIR)
	k.pop()
	for i in 4:
		k.cylinder(Vector3((i-1.5)*.171,.231,.044),.067,.145,SALT,8)
		k.cylinder(Vector3((i-1.5)*.171,.319,.044),.073,.039,LAKE,8)
	k.pop()
	# Loose tickets near the vestibule and a map ribbon over each doorway.
	for i in 12:
		k.push(Vector3(k.rng.randf_range(3.969,5.662),.083+i*.001,-42.283-i*.387),i*.591)
		k.face(Vector3.ZERO,X*.136,-Z*.232,"bfd7cd")
		k.face(Z*.073+Y*.002,X*.133,-Z*.047,OXIDE)
		k.pop()
	for z:float in [-49.9,-63.1]:
		for s:float in SIDES:
			k.push(Vector3(5.4,2.923,z+2.01*s),PI if s<0. else .0)
			k.box(Vector3.ZERO,Vector3(3.415,.359,.063),DARK)
			k.text("安全出口",Vector3(.959,.0,.037),.162,GREEN,1.123,.0,true)
			k.face(Vector3(-.606,.0,.036),X*1.746,Y*.04,"bb7134",F.LIT)
			for j in 7:
				k.face(Vector3(-1.433+.267*j,.0,.043),X*.099,Y*.119,ICE if j<4 else BRASS,F.LIT)
			k.pop()
	# Broken glazing and a hi-vis vest slung over the opposite seat.
	k.push(Vector3(7.652,1.852,-42.286),-PI*.5)
	var shards:=[Vector2(.73,.121),Vector2(.386,.206),Vector2(.07,.504),Vector2(-.161,.175),
			Vector2(-.639,.321),Vector2(-.485,-.07),Vector2(-.12,-.539),Vector2(.246,-.273)]
	for j in shards.size():
		var v:Vector2=shards[j]
		var d:=Vector3(v.x,v.y,.0)
		var mid:=d*.527+Y*.019-X*.054
		var edge:=d*.71+Y*.039
		k.beam(Vector3.ZERO,mid,.009,.009,"778588")
		k.beam(mid,edge,.008,.011,"899692")
		k.beam(edge,d,.01,.008,"939f9e")
		k.beam(mid,mid+d.rotated(Z,.862)*.399,.006,.006,"737a7c")
		if j%3==0:k.beam(edge,edge+d.rotated(Z,-.67)*.183,.005,.006,"788487")
	k.pop()
	k.push(Vector3(7.467,.675,-44.244),-PI*.5)
	k.face(Vector3(.0,.248,.099),X*.536,Y*.51-Z*.119,"c25822",F.ENAMEL)
	k.face(Vector3(.0,.147,.133),X*.538,Y*.064-Z*.015,"ecdf9e",F.INOX)
	k.face(Vector3(.0,.076,.148),X*.538,Y*.039-Z*.011,"ecdf9e",F.INOX)
	k.face(Vector3(.0,.008,.326),X*.535,-Z*.339,"da6324")
	k.face(Vector3(.0,-.088,.491),X*.536,Y*.203,"c15819")
	for s:float in SIDES:
		k.face(Vector3(.151*s,.318,.091),X*.049,Y*.318-Z*.073,"dbd9a9",F.INOX)
	k.pop()
