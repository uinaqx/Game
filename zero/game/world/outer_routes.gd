## Outer compound / field architecture. These measured volumes extend the
## original equipment survey. Walking, muzzle tests, AI and camera use the
## same widths as the visible scanner, cold store, slip and pressure walls.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const Service=preload("res://world/service.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIGNS:=[-1.,1.]
const RUBBER:="171c1c"
const INK:="23292a"
const GUN:="444c4b"
const TIN:="888f88"
const CHALK:="cccac0"
const STRIP:="fff0d6"
const GLASS:="213339"
const PALE:="d9e2d4"
const OXIDE:="873d38"
const SLATE:="454f57"
const CLOTH:="747766"
const ROUTES:=[
	# The scanner leaves the service path behind the red container.
	[[-3.18,-15.345,8.69,2.05,4.44,"outer"],[8.14,-15.345,1.28,2.05,4.44,"outer"]],
	# A blind bend around an insulated packing cell. The shorter aisle
	# trades a direct view of the second corner for the aisle-side rail.
	[[-.54,-14.035,5.81,2.74,7.76,"outer"],[-2.878,-10.188,1.134,4.944,4.98,"outer"],
		[-.26,-21.835,3.64,1.27,1.12,"outer"]],
	# An eight metre rescue cutter on its keel blocks.
	[[2.39,-12.39,8.44,2.74,2.29,"outer"],[-9.386,-14.05,3.204,1.48,2.83,"outer"],
		[2.724,-18.64,3.304,2.38,2.57,"outer"]],
	# Offsetting the head and return manifolds makes an S-shaped passage.
	[[-4.39,-8.286,11.18,1.354,5.76,"outer"],[4.236,-15.126,11.482,1.516,4.68,"outer"],
		[.64,-11.606,1.38,1.468,1.122,"outer"]],
	# Two exterior windbreaks flank a glazed lift. A split in the
	# parapet leaves a choice of the inside line or the river frontage.
	[[7.021,-5.74,4.91,1.067,8.74,"outer"],[-8.133,-12.014,2.726,1.048,8.74,"outer"],
		[7.021,-17.798,4.91,1.067,8.74,"outer"],[-1.59,-10.699,5.86,4.746,8.786,"outer"],
		[2.834,-15.01,3.533,1.152,2.093,"outer"]],
	# The command table, projection bank and two glazed dispatch booths
	# keep the choreography around the middle of the room unobstructed.
	[[-.156,-4.192,4.94,1.774,1.184,"outer"],[.071,-17.165,4.014,3.37,5.672,"outer"],
		[-7.79,-16.713,4.076,2.157,2.821,"outer"],[7.61,-3.78,4.081,2.164,2.821,"outer"]]
]

static func rows(index:int)->Array:
	return ROUTES[index] if index>=0 and index<ROUTES.size() else []

var m:Kit

func build(k:Kit,plan:Dictionary)->void:
	m=k
	var sector:int=plan.deck
	for n in rows(sector).size():
		var spec:Array=rows(sector)[n]
		var at:=Vector3(spec[0],0.,spec[1])
		var size:=Vector3(spec[2],spec[4],spec[3])
		m.push(at)
		m.layer=m.structure
		match sector:
			0:_scanner(size,n)
			1:_packing(size,n)
			2:_boatyard(size,n)
			3:_pressure(size,n)
			4:_facade(size,n)
			5:_dispatch(size,n)
		m.pop()
	m.layer=m.structure
	match sector:
		0:_canopy()
		1:_conveyor()
		2:_suspend()
		3:_waterline()
		4:_riverside()
		5:_duty_lights()
	m.layer=m.structure

# The unit can be drawn flat on a low-resolution sheet. A hood, slits and
# bezel fit in its own shadow and earn separate geometry on the higher tier.
func _batten(pos:Vector3,span:float,warm:=false,glare:=.78)->void:
	# A recessed batten leaves space for the swept camera and near plane.
	# Preserve the photometric centre in the original light probe grid.
	m.push(pos-Z*.073)
	m.box(-Z*.014,Vector3(span,.128,.147),INK,F.ENAMEL)
	var color:=STRIP if warm else PALE
	m.face(Z*.061,X*(span-.141),Y*.081,color,F.LIT)
	m.face(-Y*.066-Z*.016,X*(span-.137),Z*.121,color,F.LIT)
	m.halo(Z*.22,color,glare)
	var prev:=m.layer
	m.layer=m.fine
	for s:float in SIGNS:
		m.box(X*s*(span*.5-.052)-Z*.014,Vector3(.034,.151,.146),TIN,F.INOX)
		m.box(X*s*(span*.39)+Vector3(.0,.096,-.067),Vector3(.093,.105,.203),GUN)
	m.box(Vector3(.0,.075,.012),Vector3(span+.06,.043,.116),GUN,F.ENAMEL)
	m.layer=prev
	m.pop()

func _direction(at:Vector3,toward:float,count:=2,light:=false)->void:
	var c:="bdddaf" if light else CHALK
	for i in count:
		var p:=at+X*(float(i)-.5*(count-1))*.276
		for s:float in SIGNS:
			var diagonal:=X*toward*.206-Y*s*.196
			m.face(p+Y*s*.092,diagonal,diagonal.rotated(Z,PI*.5)*.385,c,F.LIT if light else F.PAINT)

func _plate(at:Vector3,word:String,w:float,h:float,accent:String=INK,paint:String=CHALK)->void:
	m.push(at)
	m.face(Vector3.ZERO,X*w,Y*h,accent,F.ENAMEL)
	m.text(word,Z*.004,h*.633,paint,w*.824)
	var prev:=m.layer
	m.layer=m.fine
	for s:float in SIGNS:
		for t:float in SIGNS:
			m.face(Vector3(s*(w*.5-.034),t*(h*.5-.033),.006),X*.024,Y*.026,TIN,F.INOX)
	m.layer=prev
	m.pop()

func _base(w:float,h:float,d:float,tint:String,trim:=F.ENAMEL,cap:=.074)->void:
	m.box(Y*(h*.5),Vector3(w-.135,h-.10,d-.12),tint,trim,.028)
	m.box(Y*.115,Vector3(w,.223,d),INK,F.RUBBER,.028)
	m.box(Y*(h-cap*.5),Vector3(w+.004,cap,d+.007),GUN,F.ENAMEL,.017)
	var prev:=m.layer
	m.layer=m.fine
	for s:float in SIGNS:
		m.box(Vector3((w*.5-.047)*s,h*.5,.0),Vector3(.082,h-.094,d-.091),GUN,F.ENAMEL,.017)
		m.box(Vector3(.0,.248,s*(d*.5-.03)),Vector3(w-.069,.056,.054),TIN,F.INOX)
	m.layer=prev

# Countersunk instrument panel with a lock, a squint window and field tags.
func _disk(at:Vector3,r:float,tone:String,count:int,finish:int)->void:
	var last:=at+X*r
	for i in count:
		var radial:=at+X.rotated(Z,TAU*(i+1)/count)*r
		m.tri(at,last,radial,tone,finish)
		last=radial

func _panel(pos:Vector3,span:float,tone:String,serial:String)->void:
	var prev:=m.layer
	m.push(pos)
	m.face(Vector3.ZERO,X*span,Y*1.087,INK)
	m.face(Z*.006,X*(span-.027),Y*1.065,tone,F.ENAMEL)
	m.face(Vector3(.0,.255,.012),X*(span-.196),Y*.256,RUBBER,F.GRILLE)
	_plate(Vector3(.0,-.185,.014),serial,span*.65,.153)
	m.layer=m.fine
	for s:float in SIGNS:
		m.box(Vector3(-span*.481,s*.372,.022),Vector3(.037,.142,.043),TIN,F.INOX,.007)
		m.face(Vector3(-span*.232,s*.254+.064,.019),X*.062,Y*.033,PALE,F.LIT)
	m.box(Vector3(span*.385,-.212,.048),Vector3(.074,.188,.074),INK,F.RUBBER,.018)
	m.box(Vector3(span*.385,-.207,.083),Vector3(.049,.116,.025),TIN,F.INOX,.009)
	m.layer=prev
	m.pop()

# Rain shelter across two inspection lanes. The right opening is clear for
# through traffic. The left path runs between the booth and retaining fence.
func _scanner(size:Vector3,n:int)->void:
	var w:=size.x
	var z:=size.z*.5
	var h:=size.y
	if n==1:
		_base(w,h,size.z,"707069",F.CAST,.16)
		for rot:float in [.0,PI]:
			m.push(Vector3.ZERO,rot)
			m.face(Vector3(.0,2.614,z-.055),X*.89,Y*3.118,OXIDE,F.ENAMEL)
			_plate(Vector3(.0,2.38,z-.048),"02",.79,.64,RUBBER)
			_panel(Vector3(.0,.989,z-.044),.946,"53574e","24 V")
			_batten(Vector3(.0,3.89,z+.035),.955,true,.43)
			m.pop()
		m.push(-X*.594,-PI*.5)
		m.face(Y*2.17,X*1.582,Y*3.827,INK)
		for sx:float in SIGNS:
			m.face(Vector3(sx*.513,2.208,.013),X*.098,Y*3.463,PALE,F.LIT)
		m.pop()
		return
	# Continuous blast partition with separate recessed ticket windows.
	# Its two glass liners remain inside the impact projection depth.
	m.box(Y*.527,Vector3(w-.102,1.051,size.z-.121),"72766c",F.CAST)
	m.box(Y*.113,Vector3(w,.226,size.z),INK,F.RUBBER)
	m.box(Y*3.452,Vector3(w-.102,1.889,size.z-.121),"72766c",F.CAST)
	m.box(Y*(h-.114),Vector3(w,.228,size.z),GUN,F.ENAMEL)
	m.box(Y*1.785,Vector3(w-.143,1.534,1.076),INK,F.RUBBER)
	for s:float in SIGNS:
		m.box(Vector3(s*(w*.5-.212),1.781,.0),Vector3(.339,1.496,size.z-.139),GUN,F.ENAMEL)
	for rot:float in [.0,PI]:
		m.push(Vector3.ZERO,rot)
		var p:=Z*(z-.056)
		m.box(Vector3(.0,2.468,z-.246),Vector3(w-.31,.164,.498),INK)
		m.face(p+Y*2.985,X*(w-.14),Y*.503,OXIDE,F.ENAMEL)
		m.face(p+Y*.81,X*(w-.14),Y*.139,OXIDE,F.PAINT)
		for i in 5:
			var x:float=(i-2.)*1.573
			m.face(Vector3(x,1.771,.551),X*1.516,Y*1.374,"574f42" if i%2 else GLASS,F.GLASS)
			m.face(Vector3(x,2.104,.561),X*1.487,Y*.457,"958162" if i%2 else "596563",F.LIT)
			m.face(Vector3(x,1.395,.562),X*1.474,Y*.351,SLATE,F.RIB)
			if i in [1,3]:
				m.box(Vector3(x,1.162,.762),Vector3(1.516,.081,.478),TIN,F.INOX)
				m.box(Vector3(x,1.326,.727),Vector3(.127,.351,.081),INK)
				m.box(Vector3(x,1.556,.781),Vector3(.843,.469,.074),INK,F.ENAMEL)
				m.face(Vector3(x,1.553,.822),X*.746,Y*.394,"394744",F.GLASS)
				m.face(Vector3(x,1.673,.829),X*.664,Y*.053,"a9c199",F.LIT)
				m.layer=m.fine
				for j in 3:
					m.face(Vector3(x-.086,1.581-.065*j,.831),X*(.435-j*.093),Y*.023,"afbc91",F.LIT)
				m.layer=m.structure
			elif i==2:
				m.face(Vector3(x,1.831,.733),X*.656,Y*.887,"d1c5ad",F.FAIR)
				m.face(Vector3(x,2.147,.739),X*.541,Y*.083,OXIDE,F.PAINT)
				m.face(Vector3(x,1.846,.741),X*.483,Y*.317,INK,F.GRILLE)
				m.face(Vector3(x+.074,1.516,.746),X*.306,Y*.068,OXIDE,F.PAINT)
				m.face(Vector3(x,1.641,.742),X*.481,Y*.036,SLATE)
				m.text("07",Vector3(x,1.838,.744),.267,CHALK,.415)
			m.face(Vector3(x,2.21,z-.051),X*1.49,Y*.297,GLASS,F.GLASS)
			m.face(Vector3(x,1.264,z-.049),X*1.487,Y*.211,GLASS,F.GLASS)
			m.face(Vector3(x,2.33,z-.039),X*1.338,Y*.037,"b2a47d" if i in [1,3] else "817967",F.LIT)
		m.box(Vector3(.0,1.059,z-.027),Vector3(w,.128,.193),INK,F.RUBBER)
		m.face(Vector3(.0,3.817,z-.04),X*(w-.501),Y*.547,GUN,F.GRILLE)
		m.text("HKL",Vector3(-3.316,2.993,z-.047),.314,CHALK,.902)
		_direction(Vector3(2.957,2.991,z-.047),cos(rot),4)
		for s:float in SIGNS:
			m.box(Vector3(4.069*s,2.23,z-.019),Vector3(.208,4.11,.189),INK,F.ENAMEL)
			_batten(Vector3(2.565*s,2.6,z+.072),1.81,true,.391)
		for i in 6:
			var xpos:float=(i-2.5)*1.571
			m.box(Vector3(xpos,1.75,z-.06),Vector3(.065,1.601,.136),TIN,F.INOX)
			m.box(Vector3(xpos,3.79,z-.017),Vector3(.047,.625,.059),INK)
		m.layer=m.fine
		for i in 5:
			var xpos:float=(i-2.)*1.573
			for j in 2+(i%3):
				m.face(Vector3(xpos,2.057-.054*j,z-.081),X*1.5,Y*.032-Z*.018,"847969")
		m.box(Vector3(.0,3.345,z),Vector3(w,.084,.31),GUN,F.INOX,.017)
		m.layer=m.structure
		_panel(Vector3(-3.096,.664,z+.016),.881,"6b6a61","24 V")
		m.pop()
	for s:float in SIGNS:
		m.push(X*s*(w*.5-.052),s*PI*.5)
		m.face(Y*2.346,X*1.71,Y*3.73,GUN,F.ENAMEL)
		m.face(Vector3(.0,2.527,.007),X*1.09,Y*1.071,GLASS,F.GLASS)
		_panel(Vector3(.0,1.205,.011),.98,TIN,"K-07")
		m.pop()

func _canopy()->void:
	m.push(Vector3(.399,0.,-15.345))
	m.box(Y*4.531,Vector3(17.531,.386,3.721),GUN,F.ENAMEL)
	m.box(Y*4.809,Vector3(16.890,.177,3.512),INK,F.RIB)
	for s:float in SIGNS:
		m.push(Vector3(3.861,.0,1.823*s),.0 if s>.0 else PI)
		m.box(Y*4.61,Vector3(6.64,.72,.144),RUBBER)
		m.face(Vector3(0.,4.32,.074),X*6.6,Y*.119,CHALK,F.CAUTION)
		m.text("2.8 M",Vector3(.0,4.717,.075),.277,CHALK,.93)
		for sign_x:float in SIGNS:
			_batten(Vector3(sign_x*2.319,4.584,.129),1.239,false,.619)
		m.pop()
	m.layer=m.fine
	for i in 15:
		var at:=X*((i-7)*1.189)
		m.box(at+Y*4.323,Vector3(.093,.199,3.634),INK)
		m.box(at+Y*4.972,Vector3(.107,.184,3.565),TIN,F.INOX)
	for i in 3:
		var at:=Vector3(3.943,4.26,(i-1)*1.219)
		m.box(at,Vector3(5.95,.109,.209),INK)
		m.face(at-Y*.059,X*5.46,Z*.142,PALE,F.LIT)
	m.layer=m.structure
	m.pop()

# Cargo passes over players on a conveyor coming out of the cold store.
# This first visit has a packing loop branching around it. The basement
# return is longer and takes a completely different route at the same elbow.
func _packing(size:Vector3,n:int)->void:
	var w:=size.x
	var h:=size.y
	var d:=size.z
	if n==2:
		_base(w,h,d,SLATE,F.RIB)
		for rot:float in [.0,PI]:
			m.push(Z*(d*.5-.046)*cos(rot),rot)
			m.face(Y*.67,X*(w-.21),Y*.572,RUBBER,F.RUBBER)
			m.face(Y*.679+Z*.009,X*(w-.256),Y*.406,GUN,F.GRILLE)
			m.face(Y*.316+Z*.012,X*(w-.168),Y*.098,"bead87",F.CAUTION)
			for s:float in SIGNS:
				m.box(Vector3((w*.5-.31)*s,.588,.039),Vector3(.118,.995,.078),TIN)
			m.pop()
		m.layer=m.fine
		for j in 19:
			m.cylinder(Vector3((j-9)*.181,h,.0),.083,.043,INK,6)
			var p:=X*((j-9)*.181)+Y*(h+.016)
			m.tube(p-Z*.528,p+Z*.528,.071,TIN,8,F.INOX)
		return
	if n==1:
		m.push(Vector3.ZERO,PI*.5)
		_base(d,h,w,SLATE,F.TILE)
		for s:float in SIGNS:
			m.push(Z*s*(w*.5-.051),PI if s<.0 else .0)
			m.face(Y*2.39,X*(d-.28),Y*.49,"628174",F.PAINT)
			_direction(Vector3(-.608,2.43,.01),1.,3,true)
			_panel(Vector3(1.681,.983,.012),.946,"636e66","24 V")
			_weighbridge(s)
			m.face(Vector3(.0,3.625,.019),X*(d-.11),Y*1.354,INK)
			for j in 4:
				var dx:=1.157*(j-1.5)
				m.face(Vector3(dx,3.632,.021),X*1.08,Y*1.079,GLASS,F.GLASS)
				m.face(Vector3(dx,4.071,.026),X*.93,Y*.059,PALE,F.LIT)
			_batten(Vector3(-.53,2.781,.063),2.58)
			m.pop()
		m.pop()
		return
	# A solid central spine with open shelves on both sides. Preserve
	# the impact faces at each strap, pallet and the back of each recess.
	m.box(Y*h*.5,Vector3(w-.139,h-.107,d-1.078),"525f5c",F.RIB)
	m.box(Y*.174,Vector3(w,.348,d),INK,F.RUBBER)
	m.box(Y*(h-.369),Vector3(w,.729,d-.181),SLATE,F.TILE)
	m.box(Y*(h-.059),Vector3(w,.121,d),GUN,F.ENAMEL)
	for sx:float in SIGNS:
		m.box(Vector3(sx*(w*.5-.338),h*.5,.0),Vector3(.534,h-.168,d-.152),"819087",F.TILE)
	for s:float in SIGNS:
		m.push(Z*s*(d*.5-.047),PI if s<.0 else .0)
		m.face(Y*3.627-Z*.486,X*(w-.18),Y*6.832,INK,F.RUBBER)
		m.box(Y*3.612-Z*.447,Vector3(4.56,6.55,.071),"435956",F.ENAMEL)
		for i in 3:
			var dy:=1.448+2.143*i
			m.push(Y*dy)
			m.face(-Z*.406,X*4.29,Y*1.888,"222828",F.GRILLE)
			m.box(Vector3(.0,-1.015,-.19),Vector3(w-.168,.114,.546),GUN,F.INOX)
			m.face(Vector3(.0,-.998,.091),X*(w-.202),Y*.061,"a87650",F.ENAMEL)
			m.face(Vector3(.0,-1.076,-.072),X*3.884,Z*.087,"adae94",F.LIT)
			for j in 3:
				var dx:=float(j-1)*1.416
				var salt:=posmod(i*5+j*7+int(s),4)
				var tone:String=["939181","706449","7b8780","847d64"][salt]
				var id:String=["B07","02","XM 1326","K"][salt]
				m.push(X*dx+Z*(.071-salt*.057))
				var boxh:=1.358+.146*float(salt)
				var mid:=-.844+boxh*.5
				# Pressboard crates individually strapped to the lift rack.
				m.box(Vector3(.0,mid,-.258),Vector3(1.29,boxh,.517),tone,F.ENAMEL)
				m.face(Vector3(.0,mid-.081,.003),X*1.281,Y*.032,GUN,F.RUBBER)
				m.face(Vector3(.0,mid+.5*boxh-.113,.004),X*1.293,Y*.046,"bcab8e",F.FAIR)
				for sx:float in SIGNS:
					m.face(Vector3(sx*.455,mid,.006),X*.064,Y*boxh,GUN,F.RUBBER)
				m.box(Vector3(.0,-.823,-.219),Vector3(1.362,.079,.465),"998569",F.FAIR)
				m.layer=m.fine
				for strip:float in SIGNS:
					m.face(Vector3(strip*.455,mid+boxh*.5+.002,-.224),X*.064,-Z*.455,GUN,F.RUBBER)
				m.layer=m.structure
				m.face(Vector3(.0,mid+.193,.014),X*.451,Y*.258,CHALK,F.PAINT)
				m.text(id,Vector3(.0,mid+.193,.019),.154,INK,.386)
				m.layer=m.fine
				m.face(Vector3(.0,mid+.104,.022),X*.398,Y*.043,INK,F.GRILLE)
				for si:float in SIGNS:
					m.box(Vector3(si*.279,-.904,.0),Vector3(.369,.081,.087),INK,F.RUBBER)
				for y in 3:
					m.face(Vector3(-.579,mid+(y-1)*.406,.013),X*.084,Y*.113,OXIDE,F.PAINT)
				m.layer=m.structure
				m.pop()
			m.pop()
		for side:float in SIGNS:
			m.push(X*side*2.525)
			m.box(Y*3.732,Vector3(.318,7.288,.168),"263e3d",F.ENAMEL)
			m.face(Vector3(.0,.841,.091),X*.259,Y*1.193,"c4b598",F.CAUTION)
			m.face(Vector3(.0,4.359,.093),X*.098,Y*4.857,TIN,F.INOX)
			for j in 3:
				_batten(Vector3(.0,2.367+2.124*j,.171),.557,false,.239)
			m.layer=m.fine
			for j in 22:
				m.face(Vector3(.0,1.723+.229*j,.099),X*.053,Y*.118,RUBBER)
			m.layer=m.structure
			m.pop()
		m.box(Y*7.242,Vector3(w-.13,.523,.109),"31524a",F.ENAMEL)
		m.text("B07",Vector3(.0,7.239,.059),.355,PALE,.939)
		m.face(Vector3(.0,.247,.083),X*(w-.169),Y*.131,"ad9161",F.CAUTION)
		m.pop()
	for s:float in SIGNS:
		m.push(X*s*(w*.5-.035),s*PI*.5)
		m.face(Y*3.747,X*(d-.163),Y*6.984,"455547",F.GRILLE)
		for i in 3:
			m.push(Y*(1.667+2.157*i))
			m.box(Vector3.ZERO,Vector3(d-.212,2.037,.065),SLATE,F.TILE,.016)
			m.face(Vector3(.0,.597,.041),X*1.966,Y*.549,INK,F.GRILLE)
			_panel(Vector3(-.387,-.289,.048),.712,"4e5c5a","B07")
			_panel(Vector3(.39,-.289,.048),.712,"4e5c5a","PWR")
			m.pop()
		m.layer=m.fine
		for sx:float in SIGNS:
			var x:=sx*1.014
			m.tube(Vector3(x,.198,.026),Vector3(x,7.243,.026),.045,TIN,8,F.INOX)
			for j in 8:m.box(Vector3(x,.38+.921*j,.04),Vector3(.177,.071,.071),INK)
		m.layer=m.structure
		m.pop()

func _weighbridge(s:float)->void:
	# Two run-in scales share a sheet-metal enclosure. A side-mounted
	# roller and torn receipt mark the station closest to the player.
	m.push(Vector3(-.59,1.287,.021))
	m.box(Vector3.ZERO,Vector3(2.834,1.329,.082),INK,F.ENAMEL)
	m.face(Vector3(.0,.0,.044),X*2.688,Y*1.194,"68766e",F.ENAMEL)
	m.face(Vector3(-.291,.067,.054),X*1.863,Y*.96,GLASS,F.GLASS)
	m.face(Vector3(-.284,.382,.062),X*1.652,Y*.068,"97ab84",F.LIT)
	m.text("B07" if s>0. else "A07",Vector3(-.738,.138,.069),.232,"b4c49e",.579,.0,true)
	for j in 5:
		var wid:=.176+.049*(j%4)
		m.face(Vector3(.148,.227-.097*j,.064),X*wid,Y*.038,"becaa9",F.LIT)
	m.face(Vector3(.948,.072,.058),X*.549,Y*.832,INK,F.RIB)
	m.box(Vector3(.949,.284,.091),Vector3(.617,.158,.064),GUN,F.ENAMEL)
	m.layer=m.fine
	m.face(Vector3(.948,.17,.111),X*.358,Y*.229,"c0c5b7",F.FAIR)
	m.face(Vector3(.949,.164,.115),X*.292,Y*.121,INK,F.GRILLE)
	m.face(Vector3(-.716,-.187,.067),X*.676,Y*.083,"768573",F.LIT)
	for j in 3:
		m.face(Vector3(.782+j*.172,-.209,.065),X*.113,Y*.067,OXIDE if j==0 else TIN,F.ENAMEL)
	for side:float in SIGNS:
		m.box(Vector3(side*1.365,.0,.057),Vector3(.087,1.32,.069),GUN,F.INOX)
	m.layer=m.structure
	m.pop()

func _conveyor()->void:
	var c:=Vector3(-.18,7.91,-14.11)
	m.push(c)
	for s:float in SIGNS:
		# C-channel track, built in the same coordinate frame as the belts.
		m.box(Vector3(-.23,.0,s*.968),Vector3(22.27,.36,.168),"273838",F.ENAMEL)
		m.box(Vector3(-.23,.207,s*.979),Vector3(22.32,.085,.234),TIN,F.INOX)
		m.box(Vector3(-.23,.807,s*.981),Vector3(22.33,.104,.142),"587665",F.ENAMEL)
		for j in 11:
			var a:=Vector3(-10.+2.*j,.0,s*.979)
			m.box(a+Y*.42,Vector3(.097,.868,.062),GUN,F.ENAMEL)
			if j%3==0:m.box(a+Y*1.73,Vector3(.076,3.438,.09),INK)
			if s>.0 and j in [0,2,7,10]:_batten(a+Vector3(.0,-.224,.0),1.274,true,.623)
	m.box(Vector3(-.23,-.136,0.),Vector3(22.27,.089,1.82),GUN,F.GRILLE)
	for x:float in [-8.2,-6.77,4.333,8.135]:
		m.push(Vector3(x,.114,.0))
		m.box(Y*.52,Vector3(1.358,1.002,1.399),CLOTH,F.ENAMEL)
		for s:float in SIGNS:
			m.box(X*s*.36+Y*.532,Vector3(.073,1.049,1.439),INK,F.RUBBER)
			m.text("HKL",Vector3(.0,.608,s*.714),.185,CHALK,.463,0. if s>.0 else PI)
		m.pop()
	m.layer=m.fine
	for j in 53:
		m.box(Vector3(.401*(j-26),-.064,0.),Vector3(.167,.352,1.827),SLATE,F.INOX)
	for j in 16:
		var x:float=(j-7.5)*1.372
		for s:float in SIGNS:
			m.beam(Vector3(x-.38,.174,.98*s),Vector3(x+.47,.811,.98*s),.051,.09,TIN)
	m.pop()

# Eight measured stations define the rescue cutter. Each row is a steel
# section, from keel to sheer. The rubber rubbing strake and presswork are
# modelled separately so its shadow reads against the water.
const LINES:=[
	[-4.12,.812,1.03],[-3.56,1.04,1.],[-2.43,1.18,.98],[-.31,1.216,.98],
	[1.31,1.139,1.006],[2.67,.978,1.089],[3.67,.587,1.192],[4.15,.129,1.23]
]
const STAKES:=[.0,.46,.846,1.,1.,.97,.92,.837]
const HEIGHTS:=[.404,.511,.958,1.338,1.502,1.623,1.771,1.718]
const COATS:=["29282a","6a3732","bcb3a0","a93c35","a29b82","1b2222","737969"]
const DECK:="596465"

func _rib(j:int,t:int,s:float)->Vector3:
	var form:Array=LINES[j]
	return Vector3(float(form[0])-(1.-float(STAKES[t]))*.121*maxf(.0,form[0]),float(HEIGHTS[t])*float(form[2]),s*float(form[1])*float(STAKES[t]))

func _boatyard(size:Vector3,n:int)->void:
	if n==1:
		# Left hand floating-dock traction switching frame.
		_base(size.x,size.y,size.z,"796255",F.ENAMEL)
		for s:float in SIGNS:
			m.push(Z*s*(size.z*.5-.049),.0 if s>.0 else PI)
			m.face(Y*1.04,X*(size.x-.41),Y*1.36,INK,F.GRILLE)
			m.face(Y*2.014,X*(size.x-.21),Y*.141,CHALK,F.PAINT)
			_plate(Vector3(.0,2.367,.014),"P4",1.294,.411)
			m.pop()
		m.push(X*(size.x*.5-.037),PI*.5)
		_panel(Vector3(.0,1.349,.0),1.088,CLOTH,"PWR")
		_batten(Vector3(.0,2.351,.06),1.043,false,.63)
		m.pop()
		return
	if n==2:
		# Motor stand under the suspended spreader. A two-speed winch set
		# under its brake casing and the coiled steel cable.
		_base(size.x,size.y,size.z,"5e564d",F.RIB)
		for s:float in SIGNS:
			m.push(Z*s*(size.z*.5-.051),PI if s<.0 else .0)
			m.face(Y*1.421,X*(size.x-.134),Y*1.939,GUN,F.ENAMEL)
			for j in 2:
				var center:=Vector3(j*1.549-.771,1.235,.021)
				m.face(center,X*1.424,Y*1.228,INK,F.GRILLE)
				m.ring(center+Z*.012,.343,.553,TIN,12,F.INOX)
				m.ring(center+Z*.014,.456,.519,GUN,16)
				_disk(center+Z*.025,.274,TIN,12,F.GRILLE)
				m.layer=m.fine
				for bolt in 12:
					var radial:=X.rotated(Z,TAU*bolt/12.)
					m.tube(center+radial*.476+Z*.016,center+radial*.476+Z*.048,.036,TIN,6,F.INOX,false)
					m.face(center+radial*.476+Z*.049,radial*.058,radial.rotated(Z,PI*.5)*.046,CHALK,F.INOX)
				m.layer=m.structure
			m.face(Y*2.176+Z*.023,X*2.89,Y*.223,"b9a177",F.CAUTION)
			m.pop()
		return
	# Welded transport frame and removable saddle underneath the keel.
	for s:float in SIGNS:
		m.box(Vector3(.0,.132,s*1.24),Vector3(size.x,.251,.251),INK,F.ENAMEL)
		for x:float in [-3.432,-1.681,.42,2.076,3.461]:
			var width:=.73 if x<2.1 else .464
			m.beam(Vector3(x,.188,s*1.237),Vector3(x,.826,s*width),.123,.161,INK,F.ENAMEL)
			m.box(Vector3(x,.77,s*width),Vector3(.239,.234,.201),GUN)
			m.box(Vector3(x,.922,s*width),Vector3(.281,.126,.288),RUBBER,F.RUBBER)
			m.layer=m.fine
			for sx:float in SIGNS:
				var v:=Vector3(x+sx*.147,.117,s*1.341)
				m.face(v,X*s*.127,Y*.161,CHALK,F.PAINT)
				m.tube(v,v+Z*s*.04,.039,TIN,6,F.INOX)
			m.layer=m.structure
		for j in LINES.size()-1:
			for t in HEIGHTS.size()-1:
				var a:=_rib(j,t,s)
				var b:=_rib(j+1,t,s)
				var c:=_rib(j+1,t+1,s)
				var d:=_rib(j,t+1,s)
				var finish:=F.RUBBER if t==5 else F.ENAMEL
				if s>.0:
					m.tri(a,b,c,COATS[t],finish)
					m.tri(a,c,d,COATS[t],finish)
				else:
					m.tri(c,b,a,COATS[t],finish)
					m.tri(d,c,a,COATS[t],finish)
			var lo:=_rib(j,7,s)
			var hi:=_rib(j+1,7,s)
			var bowl:=Vector3(lo.x,lo.y,.0)
			var bow:=Vector3(hi.x,hi.y,.0)
			if s>.0:
				m.tri(lo,hi,bow,DECK,F.GRILLE)
				m.tri(lo,bow,bowl,DECK,F.GRILLE)
			else:
				m.tri(bow,hi,lo,DECK,F.GRILLE)
				m.tri(bowl,bow,lo,DECK,F.GRILLE)
			m.beam(_rib(j,5,s),_rib(j+1,5,s),.146,.124,RUBBER,F.RUBBER)
			m.layer=m.fine
			m.tube(_rib(j,4,s),_rib(j+1,4,s),.026,TIN,8,F.INOX,false)
			m.tube(_rib(j,2,s),_rib(j+1,2,s),.017,SLATE,6,F.INOX,false)
			m.tube(_rib(j,6,s),_rib(j+1,6,s),.052,INK,9,F.RUBBER,false)
			if j>0 and j<6:
				var aa:=_rib(j,6,s)
				var bb:=_rib(j+1,6,s)
				var midpoint:=aa.lerp(bb,.5)+Vector3(.0,-.28,s*.19)
				m.tube(aa,midpoint,.023,INK,6,F.RUBBER,false)
				m.tube(midpoint,bb,.023,INK,6,F.RUBBER,false)
				m.box(aa+Vector3(.0,.036,-s*.095),Vector3(.198,.112,.172),INK,F.ENAMEL,.021)
			m.layer=m.structure
		m.push(Vector3(-1.497,1.173,s*1.182),.0 if s>.0 else PI)
		m.box(Vector3.ZERO,Vector3(1.568,.283,.078),CHALK,F.ENAMEL)
		m.text("HKL",Vector3(-.316,.0,.043),.193,"313c3a",.707)
		m.text("7602",Vector3(.373,.0,.043),.151,"413e35",.601)
		m.pop()
		for sx:float in SIGNS:
			m.box(Vector3(sx*3.985,.514,s*1.219),Vector3(.221,.973,.226),OXIDE,F.ENAMEL)
			m.box(Vector3(sx*3.985,.92,s*1.219),Vector3(.235,.074,.238),CHALK,F.PAINT)
			m.box(Vector3(sx*3.985,1.041,s*1.219),Vector3(.211,.121,.209),STRIP,F.LIT)
	m.box(Vector3(.0,.308,.0),Vector3(8.28,.204,.427),INK,F.GRILLE)
	for x:float in [-3.432,-1.681,.42,2.076,3.461]:
		m.box(Vector3(x,.124,.0),Vector3(.221,.238,2.559),GUN,F.ENAMEL)
	for station in [0,7]:
		var s:=1. if station==0 else -1.
		for row in 7:
			var a:=_rib(station,row,-s)
			var b:=_rib(station,row,s)
			var c:=_rib(station,row+1,s)
			var d:=_rib(station,row+1,-s)
			if row>0:m.tri(a,b,c,COATS[row],F.ENAMEL)
			m.tri(a,c,d,COATS[row],F.ENAMEL)
	# A covered launch has no upright radar. The tied cover peels up over
	# the stowed centre console and follows the stem's upward rake.
	_spray_hood()
	for x:float in [-1.637,.756]:
		m.box(Vector3(x,1.793,.0),Vector3(.489,.416,1.733),RUBBER,F.RUBBER,.076)
		m.box(Vector3(x-.021,2.016,.0),Vector3(.474,.127,1.728),"8c7961",F.FAIR,.045)
	m.layer=m.fine
	for x:float in [-3.207,-.46,1.71]:
		m.box(Vector3(x,1.709,.0),Vector3(.834,.071,1.164),TIN,F.INOX)
		m.box(Vector3(x,1.753,.0),Vector3(.764,.038,1.118),SLATE,F.GRILLE)
		for s:float in SIGNS:m.box(Vector3(x,1.792,s*.448),Vector3(.211,.034,.104),INK,F.RUBBER)
	for s:float in SIGNS:
		m.tube(Vector3(-2.985,1.786,s*.746),Vector3(-2.985,2.164,s*.746),.032,TIN,8,F.INOX)
		m.tube(Vector3(-.121,1.766,s*.81),Vector3(-.121,2.109,s*.81),.032,TIN,8,F.INOX)
		m.tube(Vector3(-2.985,2.164,s*.746),Vector3(-.121,2.109,s*.81),.043,TIN,8,F.INOX)
	m.box(Vector3(-3.837,1.784,.0),Vector3(.44,.422,1.281),"684d3e",F.RIB,.034)
	for s:float in SIGNS:
		m.push(Vector3(.635,1.901,s*1.148),.0 if s>.0 else PI)
		m.box(Vector3(.0,-.043,-.212),Vector3(.129,.381,.307),GUN)
		m.box(Vector3(.0,-.026,-.106),Vector3(.681,.121,.091),INK)
		for i in 16:
			var a:=X.rotated(Z,TAU*i/16.)*.31
			var b:=X.rotated(Z,TAU*(i+1)/16.)*.31
			m.tube(a,b,.069,"d1c6ad" if i%4==0 else "a74b3c",7,F.ENAMEL)
		m.pop()

# Short canvas weather hood over the stowed wheel. Each rib sweeps out to
# the same grab rails as the launch, leaving both lifting points exposed.
func _spray_hood()->void:
	var stations:=[Vector3(-1.876,2.127,.752),Vector3(-1.181,2.271,.79),
		Vector3(-.476,2.226,.803),Vector3(.147,2.125,.803),Vector3(.912,2.098,.767)]
	var ridge:=[.041,.083,.063,.065,.024]
	for j in stations.size()-1:
		for s:float in SIGNS:
			var a:Vector3=stations[j]
			var b:Vector3=stations[j+1]
			a.z*=s
			b.z*=s
			var c:=Vector3(b.x,b.y+float(ridge[j+1]),0.)
			var d:=Vector3(a.x,a.y+float(ridge[j]),0.)
			var lo:=Vector3(a.x,1.775,a.z*1.136)
			var hi:=Vector3(b.x,1.775,b.z*1.136)
			var cloth:="80745a" if j!=1 else "928064"
			var tone:="756044" if j!=2 else "7b6950"
			if s>0.:
				m.tri(a,b,c,cloth,F.FAIR)
				m.tri(a,c,d,cloth,F.FAIR)
				m.tri(lo,hi,b,tone,F.ENAMEL)
				m.tri(lo,b,a,tone,F.ENAMEL)
			else:
				m.tri(c,b,a,cloth,F.FAIR)
				m.tri(d,c,a,cloth,F.FAIR)
				m.tri(b,hi,lo,tone,F.ENAMEL)
				m.tri(a,b,lo,tone,F.ENAMEL)
			m.layer=m.fine
			m.beam(lo,hi,.033,.062,INK,F.RUBBER)
			m.tube(a,b,.025,TIN,6,F.INOX,false)
			if j in [1,3]:
				m.beam(a,d,.093,.031,"40372f",F.RUBBER)
				m.beam(a,lo,.097,.032,"40372f",F.RUBBER)
				m.box(a.lerp(lo,.63)+Z*s*.025,Vector3(.124,.103,.038),TIN,F.INOX)
				m.box(a.lerp(lo,.63)+Z*s*.048,Vector3(.076,.068,.013),GUN,F.RUBBER)
			if j==1:
				m.push(a.lerp(lo,.371)+X*.403+Z*s*.037,.0 if s>.0 else PI)
				m.face(Vector3.ZERO,X*.561,Y*.16,CHALK,F.PAINT)
				m.face(Z*.003,X*.422,Y*.056,OXIDE,F.PAINT)
				m.pop()
			m.layer=m.structure
	for j in [0,4]:
		var q:Vector3=stations[j]
		var end:=1. if j==4 else -1.
		m.push(Vector3(q.x,q.y,.0),end*PI*.5)
		var left:=X*q.z
		var below:=Y*(1.775-q.y)
		m.tri(-left,left,Y*float(ridge[j]),"81745a",F.FAIR)
		m.tri(-left*1.136+below,left*1.136+below,left,"65563d",F.ENAMEL)
		m.tri(-left*1.136+below,left,-left,"65563d",F.ENAMEL)
		m.pop()
	# Rescue locker strapped to the exposed afterdeck.
	m.push(Vector3(-2.557,1.711,.0))
	m.box(Y*.162,Vector3(.793,.319,1.182),"914537",F.ENAMEL,.062)
	m.box(Y*.356,Vector3(.826,.112,1.218),"b15945",F.ENAMEL,.042)
	for s:float in SIGNS:
		m.box(Vector3(.237*s,.218,.0),Vector3(.065,.422,1.241),INK,F.RUBBER)
		m.layer=m.fine
		m.box(Vector3(.237*s,.231,.627*s),Vector3(.127,.146,.048),TIN,F.INOX,.016)
		m.layer=m.structure
	m.face(Y*.416,X*.22,-Z*.488,CHALK,F.PAINT)
	m.face(Y*.417,X*.132,-Z*.314,OXIDE,F.PAINT)
	m.pop()

func _suspend()->void:
	# Park both slings above the camera. Each loop hangs from the two
	# facing locks on the spreader in quay_berth.gd.
	for s:float in SIGNS:
		var center:=Vector3(2.027+2.423*s,8.348,-18.106)
		var low:=center-Y*.914-X*.108*s
		var link:=low+Y*.194
		for t:float in SIGNS:
			var high:=center+Z*t*.462
			var toe:=link+Z*t*.11
			m.beam(high,toe,.103,.044,OXIDE,F.ENAMEL)
			m.beam(toe,low,.103,.044,OXIDE,F.ENAMEL)
			m.layer=m.fine
			for j in 4:
				var a:=high.lerp(toe,j/4.)
				var b:=high.lerp(toe,(j+.169)/4.)
				m.beam(a,b,.114,.047,"b38374")
			m.layer=m.structure
		m.box(low,Vector3(.169,.221,.279),GUN,F.ENAMEL)
		m.tube(low-X*.14,low+X*.14,.071,TIN,7,F.INOX)

# Two counter-flow castings with an open channel in opposite directions.
# The shutters sit above the waterline. The stations on both sides carry
# the same mechanical pressure gauges, intake in red and return in slate.
func _pressure(size:Vector3,n:int)->void:
	var w:=size.x
	var h:=size.y
	var d:=size.z
	if n==2:
		m.box(Y*h*.5,Vector3(w-.044,h-.03,d-.121),"73756a",F.ENAMEL)
		m.box(Y*(h-.053),Vector3(w,.11,d),GUN,F.ENAMEL)
		for s:float in SIGNS:
			m.push(Z*s*(d*.5-.045),PI if s<0. else .0)
			m.face(Y*.589,X*1.01,Y*.58,INK,F.GRILLE)
			m.face(Y*.573+Z*.017,X*.746,Y*.071,OXIDE)
			m.layer=m.fine
			for sx:float in SIGNS:
				m.box(Vector3(sx*.487,.589,.037),Vector3(.051,.609,.079),RUBBER,F.RUBBER,.013)
			m.layer=m.structure
			m.pop()
		return
	var tint:=OXIDE if n==0 else "395e60"
	m.box(Y*(.5*h),Vector3(w-.114,h-.024,d-.222),GUN,F.CAST)
	m.box(Y*.228,Vector3(w,.453,d),INK,F.RUBBER)
	m.box(Y*(h-.116),Vector3(w,.232,d),INK,F.ENAMEL)
	for s:float in SIGNS:
		m.push(Z*s*(d*.5-.108),PI if s<0. else .0)
		m.face(Y*(h*.493),X*(w-.34),Y*(h-.811),"333f3c",F.GRILLE)
		m.face(Y*(h-.783)+Z*.005,X*(w-.39),Y*.694,tint,F.ENAMEL)
		m.face(Y*.716+Z*.004,X*(w-.47),Y*.334,tint,F.ENAMEL)
		var ahead:=s*(1. if n==0 else -1.)
		_direction(Vector3(ahead*(w*.5-1.127),h-.767,.029),ahead,4,true)
		m.text("PWR" if n==0 else "R2",Vector3(-ahead*(w*.5-1.099),h-.786,.018),.373,CHALK,1.28)
		for slot in 3:
			var x:float=3.43*(slot-1)
			if slot==1:
				var pt:=Vector3(x,h*.49,.014)
				m.face(pt,X*3.205,Y*(h-2.23),tint,F.ENAMEL)
				m.face(pt+Z*.006,X*2.976,Y*(h-2.38),GUN,F.GRILLE)
				m.face(pt+Z*.012,X*1.126,Y*(h-2.71),INK,F.TILE)
				m.text("PWR" if n==0 else "R2",pt+Z*.016,.344,CHALK,.89)
				m.layer=m.fine
				for sx:float in SIGNS:
					m.box(pt+X*sx*1.374,Vector3(.076,h-2.163,.108),TIN,F.INOX)
					for j in 6:
						var level:float=(j-2.5)*(h-2.926)/6.
						m.face(pt+Vector3(sx*.802,level,.018),X*.324,Y*.069,"e0dec9" if j<3 else INK,F.LIT if j<3 else F.RUBBER)
				m.layer=m.structure
			else:_flange(Vector3(x,h*.446,.0),tint,s>.0,n==0)
		for j in 4:
			var x:float=3.395*(j-1.5)
			m.face(Vector3(x,.5*h,.051),X*.224,Y*(h-.217),"585e56",F.ENAMEL)
			if j==1 or j==2:
				m.face(Vector3(x,h-.803,.056),X*.113,Y*.516,PALE,F.LIT)
				m.halo(Vector3(x,h-.83,.154),PALE,.69)
			m.layer=m.fine
			for dy:float in [.628,h*.469,h-1.211,h-.45]:
				m.box(Vector3(x,dy,.092),Vector3(.36,.127,.091),GUN,F.ENAMEL)
				m.face(Vector3(x,dy,.142),X*.064,Y*.068,TIN,F.INOX)
			m.layer=m.structure
		m.layer=m.fine
		for i in 3:
			var y:=.568+.135*i
			m.tube(Vector3(-w*.478,y,.059),Vector3(w*.478,y,.059),.049,TIN if i!=1 else INK,7,F.INOX)
		m.layer=m.structure
		m.pop()
	m.push(X*(w*.5-.023)*(1. if n==0 else -1.),PI*.5 if n==0 else -PI*.5)
	m.face(Y*(h*.497),X*(d-.153),Y*(h-.644),tint,F.ENAMEL)
	m.face(Y*(h-.68)+Z*.008,X*(d-.21),Y*.342,INK,F.CAUTION)
	m.face(Y*2.37+Z*.011,X*(d-.241),Y*.422,INK,F.GRILLE)
	_panel(Vector3(.0,1.418,.018),.947,"76776c","0.72 MPa")
	m.pop()

func _flange(pos:Vector3,tint:String,front:bool,high:bool)->void:
	m.push(pos)
	var r:=1.206 if high else 1.004
	_disk(Z*.012,r,INK,12,F.RUBBER)
	m.ring(Z*.022,r*.799,r*.968,tint,12,F.ENAMEL)
	for k in 5:
		var radial:=X.rotated(Z,TAU*k/5.)
		var wing:=radial.rotated(Z,.579)
		# Behind the stationary hub and guard. Use the same live vane
		# phase and reduced-motion clock as the end-wall extractor.
		m.vane(Vector3.ZERO,radial*(r*.414)+Z*.03,wing*(r*.65),wing.rotated(Z,PI*.5)*(r*.243),"747669")
		m.layer=m.fine
		m.vane(Vector3.ZERO,radial*(r*.463)+wing.rotated(Z,PI*.5)*(r*.081)+Z*.034,wing*(r*.542),wing.rotated(Z,PI*.5)*(r*.067),"999789")
		m.layer=m.structure
	# Keep a visible drive hub when the gauge assembly drops out at low detail.
	m.layer=m.structure
	_disk(Z*.041,.238,TIN,10,F.INOX)
	m.ring(Z*.048,.137,.214,GUN,10,F.ENAMEL)
	m.layer=m.fine
	m.ring(Z*.055,r*.584,r*.747,TIN,12,F.INOX)
	m.ring(Z*.059,r*.234,r*.323,tint,10,F.PAINT)
	for j in 4:
		var strut:=X.rotated(Z,PI*j*.25+.285)
		m.face(Z*.063,strut*r*1.683,strut.rotated(Z,PI*.5)*.026,GUN,F.INOX)
	m.ring(Z*.067,r*.514,r*.534,"3f433e",18,F.INOX)
	m.ring(Z*.072,r*.727,r*.748,INK,18,F.RUBBER)
	m.tube(Z*.039,Z*.133,.126,GUN,8,F.INOX)
	_disk(Z*.117,.325,INK,12,F.ENAMEL)
	_disk(Z*.121,.259,CHALK,14,F.PAINT)
	_disk(Z*.129,.052,GUN,8,F.INOX)
	for j in 12:
		var radial:=Vector3(cos(TAU*j/12.),sin(TAU*j/12.),0.)
		var tangent:=radial.rotated(Z,PI*.5)
		m.face(radial*r*.874+Z*.046,radial*.087,tangent*.104,TIN,F.INOX)
		m.face(radial*.207+Z*.133,radial*.062,tangent*.017,INK)
		if j%3==0:
			m.box(radial*r*.65+Z*.036,Vector3(.177,.163,.09),INK,F.ENAMEL)
		if not front:continue
		var v:=radial*r*.876
		m.tube(v+Z*.029,v+Z*.097,.036,INK,6,F.INOX)
	var clock:=(-1.24 if not front else 1.94)+pos.x*.185
	var needle:=X.rotated(Z,clock)
	m.face(Z*.156+needle*.094,needle*.271,needle.rotated(Z,PI*.5)*.029,"a72820",F.PAINT)
	m.text("0.72 MPa",Vector3(.0,-.125,.139),.055,INK,.22)
	m.layer=m.structure
	m.pop()

func _waterline()->void:
	# Crosshead saddle and bent riser couplings at the machine tops.
	for s:float in SIGNS:
		var x:float=-s*1.3
		var y:=7.407 if s>.0 else 6.192
		var z:float=-11.71+s*3.426
		var a:=Vector3(x,y,z)
		var b:=Vector3(x,y,-11.71)
		var c:=Vector3(x,11.774,-11.71)
		var tint:=OXIDE if s>.0 else "3d655d"
		var wh:=5.76 if s>.0 else 4.68
		# Both returns turn on swept elbows. Raised coupling collars leave
		# a gasket shadow, including where a pipe enters the ceiling bank.
		var radius:=.755 if s>.0 else .617
		var foot:=Vector3(x,wh-.095,z)
		m.tube(foot,a-Y*radius,.429,GUN,10,F.INOX,false)
		m.tube(foot,foot+Y*.232,.543,INK,10,F.ENAMEL,false,.447)
		m.bend(a-Y*radius-Z*radius*s,Z*s,Y,radius,.427,tint,4,10,F.ENAMEL)
		m.tube(a-Z*radius*s,b+Z*radius*s,.427,tint,10,F.ENAMEL,false)
		m.bend(b+Y*radius+Z*radius*s,-Y,-Z*s,radius,.427,tint,4,10,F.ENAMEL)
		m.tube(b+Y*radius,c,.427,tint,10,F.ENAMEL,false)
		m.layer=m.fine
		for i in 3:
			var p:Vector3=a.lerp(b,.251+i*.249)
			m.tube(p-Z*.086,p+Z*.086,.472,TIN,10,F.INOX,false)
			m.tube(p-Z*.024,p+Z*.024,.481,INK,10,F.RUBBER,false)
			p=b.lerp(c,.214+i*.356)
			m.tube(p-Y*.096,p+Y*.096,.467,GUN,10,F.ENAMEL,false)
			m.tube(p-Y*.027,p+Y*.027,.469,TIN,10,F.INOX,false)
		m.layer=m.structure

# North tower. Glazed baffles enclose the lift so the river stays visible
# at the bends. A rising ribbon of lamps connects the three landing levels.
func _facade(size:Vector3,n:int)->void:
	var w:=size.x
	var h:=size.y
	var d:=size.z
	if n==3:
		_elevator(size)
		return
	if n==4:
		_base(w,h,d,"514549",F.ENAMEL)
		for s:float in SIGNS:
			m.push(Z*s*(d*.5-.04),.0 if s>.0 else PI)
			m.face(Vector3(.0,1.007,.011),X*3.316,Y*1.517,INK,F.ENAMEL)
			m.face(Vector3(-.527,1.306,.014),X*2.142,Y*.579,"75877e",F.PAINT)
			_direction(Vector3(-.473,1.323,.025),-s,4,true)
			m.face(Vector3(-.497,.675,.024),X*2.196,Y*.476,SLATE,F.GRILLE)
			_panel(Vector3(1.159,1.018,.032),.796,"454742","F2")
			_batten(Vector3(-.483,1.804,.054),2.179,false,.51)
			m.pop()
		return
	var panes:=3 if n!=1 else 2
	var step:float=(w-.274)/float(panes)
	m.box(Vector3(.0,.509,.0),Vector3(w-.05,1.026,d-.033),GUN,F.CAST)
	m.box(Y*.119,Vector3(w,.25,d),INK,F.RUBBER)
	m.box(Y*1.029,Vector3(w,.218,d),TIN,F.INOX)
	m.box(Y*(h-.107),Vector3(w,.237,d),INK,F.ENAMEL)
	m.box(Y*(h*.494),Vector3(w,.297,d),GUN,F.ENAMEL)
	for s:float in SIGNS:
		m.push(Z*s*(d*.5-.079),.0 if s>.0 else PI)
		m.face(Y*.645,X*(w-.35),Y*.077,OXIDE,F.PAINT)
		for y:float in [1.406,4.813]:
			var win_height:=1.063 if y<4. else .743
			for j in panes:
				var x:=step*(j-(panes-1)*.5)
				var p:=Vector3(x,y+win_height*.5,.0)
				# Tint near panes. Upper lights are left open to the skyline.
				m.face(p,X*(step-.074),Y*win_height,"273545",F.GLASS)
				m.face(p-Y*(.5*win_height-.129)+Z*.012,X*(step-.151),Y*.063,"767f80",F.PAINT)
				m.layer=m.fine
				for q in 3:
					m.face(p-Y*.216+Vector3((q-1)*step*.251,.0,.022),X*.184,Y*.043,CHALK,F.PAINT)
				m.face(p+Y*(.5*win_height-.053)+Z*.028,X*(step-.125),Y*.034,"7f8f7c",F.LIT)
				m.layer=m.structure
		# Open fanlights above the ballistic glass. The crown and the
		# outside shutter remain visible past the upper line of the lift.
		for y:float in [2.478,5.551]:
			m.box(Vector3(.0,y,.057),Vector3(w-.233,.102,.096),GUN,F.ENAMEL)
			m.face(Vector3(.0,y+.022,.109),X*(w-.29),Y*.026,TIN,F.INOX)
		m.face(Vector3(.0,4.254,.091),X*(w-.19),Y*.099,"dcdac2",F.LIT)
		m.layer=m.fine
		for i in 3:
			var p:=Vector3(.0,3.817-.181*i,.007)
			m.face(p,X*(w-.246),Y*.081-Z*.126,"6c716e",F.INOX)
		m.layer=m.structure
		for j in panes+1:
			var x:=step*(j-panes*.5)
			m.box(Vector3(x,h*.495,.057),Vector3(.118,h-.191,.104),SLATE,F.ENAMEL)
			m.face(Vector3(x,2.424,.117),X*.064,Y*2.397,TIN,F.INOX)
		m.face(Vector3(.0,1.245,.063),X*w,Y*.239,INK)
		m.face(Vector3(.0,4.567,.066),X*w,Y*.339,INK)
		m.face(Vector3(.0,8.293,.065),X*w,Y*.456,INK)
		m.layer=m.fine
		m.beam(Vector3(-w*.49,2.458,-.063),Vector3(w*.49,4.221,-.063),.102,.141,TIN)
		m.beam(Vector3(w*.49,4.614,-.063),Vector3(-w*.49,8.385,-.063),.102,.141,TIN)
		m.layer=m.structure
		m.pop()
	for s:float in SIGNS:
		m.box(Vector3(s*(w*.5-.097),h*.504,.0),Vector3(.198,h-.089,d-.061),INK,F.ENAMEL,.032)
		m.face(Vector3(s*w*.501,h*.5,.0),-Z*.639*s,Y*(h-.769),"624748",F.ENAMEL)

func _elevator(size:Vector3)->void:
	var w:=size.x
	var h:=size.y
	var d:=size.z
	# A tall landing window cuts through the once solid top of the
	# lift. Both returns and the light trough sit inside its measured size.
	m.box(Y*2.564,Vector3(w-.135,5.13,d-.12),INK,F.ENAMEL)
	m.box(Y*.116,Vector3(w,.222,d),INK,F.RUBBER)
	m.box(Y*6.689,Vector3(w-.117,3.287,d-3.484),SLATE,F.TILE)
	m.box(Y*8.435,Vector3(w-.126,.608,d-.125),INK,F.ENAMEL)
	m.box(Y*(h-.092),Vector3(w,.184,d),GUN,F.ENAMEL)
	for sx:float in SIGNS:
		m.box(Vector3(sx*(w*.5-.184),6.661,.0),Vector3(.326,3.426,d-.122),INK)
		m.box(Vector3(sx*(w*.5-.048),h*.5,.0),Vector3(.085,h-.074,d-.076),GUN,F.ENAMEL)
	for s:float in SIGNS:
		m.push(Z*s*(d*.5-.047),PI if s<0. else .0)
		m.face(Y*2.744+Z*.004,X*5.456,Y*4.681,"575454",F.TILE)
		m.box(Y*2.721,Vector3(5.675,4.985,.101),"46474c",F.ENAMEL)
		m.face(Vector3(.0,1.78,.054),X*3.371,Y*3.358,RUBBER,F.RUBBER)
		# Upper recording office. Daylight blinds, inset desk lamps and
		# the backlit glazing continue the occupied side of the skywalk.
		_listening_room(s)
		for j in 4:
			var x:float=(j-1.5)*1.279
			m.face(Vector3(x,7.79,.036),X*1.212,Y*.624,GLASS,F.GLASS)
			m.face(Vector3(x,7.717,.039),X*1.036,Y*.071,"cfcbb3",F.LIT)
			m.face(Vector3(x,5.603,.041),X*1.245,Y*.606,"604e49",F.ENAMEL)
		for sx:float in SIGNS:
			var x:=sx*.793
			m.box(Vector3(x,1.699,.059),Vector3(1.541,3.122,.089),SLATE,F.INOX)
			m.face(Vector3(x,1.682,.109),X*1.454,Y*2.952,"62615e",F.RIB)
			m.face(Vector3(x,2.171,.116),X*1.427,Y*.769,INK,F.ENAMEL)
			m.face(Vector3(x,2.171,.122),X*1.347,Y*.701,"242f3d",F.GLASS)
			m.face(Vector3(x,1.576,.12),X*1.439,Y*.127,"7a4744",F.ENAMEL)
			m.box(Vector3(sx*1.69,1.703,.056),Vector3(.137,3.422,.15),INK,F.RUBBER)
			m.box(Vector3(sx*2.619,1.936,.008),Vector3(.197,3.692,.166),SLATE,F.ENAMEL)
			m.face(Vector3(sx*2.625,1.923,.101),X*.071,Y*2.871,PALE,F.LIT)
			m.face(Vector3(sx*2.216,2.464,.058),X*.442,Y*2.371,"7d4948",F.ENAMEL)
			m.layer=m.fine
			m.box(Vector3(sx*1.689,1.573,.143),Vector3(.033,2.866,.024),TIN,F.INOX)
			m.box(Vector3(x,.356,.145),Vector3(1.382,.133,.058),GUN,F.INOX,.009)
			for j in 7:
				m.face(Vector3(x+(j-3)*.211,.347,.18),X*.036,Y*.031,INK)
				m.face(Vector3(x+(j-3)*.211,2.23,.133),X*.064,Y*.11,TIN,F.PAINT)
			m.layer=m.structure
		_panel(Vector3(2.192,1.51,.073),.558,"858781","24 V")
		m.face(Vector3(-2.185,1.811,.069),X*.627,Y*.481,RUBBER,F.ENAMEL)
		m.text("B2",Vector3(-2.183,1.81,.075),.252,CHALK,.508)
		m.face(Vector3(.0,3.823,.057),X*5.371,Y*.714,INK)
		m.face(Vector3(.0,4.453,.061),X*5.412,Y*.472,GUN,F.GRILLE)
		m.text("F2",Vector3(.0,3.767,.068),.413,CHALK,1.911)
		_direction(Vector3(1.276*s,3.767,.072),s,3,true)
		_batten(Vector3(.0,3.333,.201),3.558,false,.67)
		m.box(Vector3(.0,5.062,.061),Vector3(w,.187,.256),GUN,F.ENAMEL)
		m.layer=m.fine
		for j in 6:
			var dx:float=(j-2.5)*.902
			m.face(Vector3(dx,4.463,.074),X*.033,Y*.361,INK)
			for sy:float in SIGNS:m.face(Vector3(dx,4.466+.16*sy,.083),X*.014,Y*.022,CHALK,F.INOX)
		m.layer=m.structure
		m.pop()
	for s:float in SIGNS:
		m.push(X*s*(w*.5-.037),PI*.5*s)
		m.face(Vector3(.0,h*.49,.0),X*(d-.216),Y*(h-.346),"4a5555",F.TILE)
		for j in 2:
			var x:float=2.156*(j-.5)
			m.box(Vector3(x,4.381,.012),Vector3(2.038,8.316,.071),INK,F.ENAMEL)
			m.face(Vector3(x,1.885,.056),X*1.866,Y*2.978,"2a3940",F.GLASS)
			m.face(Vector3(x,6.72,.056),X*1.866,Y*3.287,"263446",F.GLASS)
			m.face(Vector3(x,4.938,.069),X*1.833,Y*.076,"e1cebc",F.LIT)
			m.face(Vector3(x,4.126,.061),X*1.855,Y*1.307,"765151",F.ENAMEL)
			m.text("F2" if j==0 else "05",Vector3(x,4.199,.067),.474,CHALK,1.315)
			_direction(Vector3(x,.794,.075),-s,4)
			m.layer=m.fine
			for t in 2:
				for v in 11:
					var y:=.451+v*.288+t*4.855
					m.face(Vector3(x+.827,y,.068),X*.058,Y*.076,"a5a99f",F.PAINT)
			m.layer=m.structure
		for j in 3:
			var x:float=2.145*(j-1)
			m.box(Vector3(x,h*.497,.049),Vector3(.103,h-.19,.144),GUN,F.INOX)
		m.pop()

func _listening_room(side:float)->void:
	m.layer=m.background
	m.face(Vector3(.0,6.662,-1.668),X*5.266,Y*3.177,"756958" if side>0. else "555e5d",F.FAIR)
	m.box(Vector3(.0,5.196,-.919),Vector3(5.284,.241,1.957),SLATE,F.TILE)
	m.box(Vector3(.0,7.816,-.879),Vector3(3.874,.137,.336),GUN)
	m.face(Vector3(.0,7.74,-.872),X*3.754,Z*.323,STRIP,F.LIT)
	m.face(Vector3(.0,7.801,-.704),X*3.618,Y*.088,STRIP,F.LIT)
	m.halo(Vector3(-.3,7.523,-.164),STRIP,.937)
	for i in 5:
		var x:=(i-2.)*1.279
		m.box(Vector3(x,6.671,.031),Vector3(.078,2.979,.143),INK,F.ENAMEL)
	for y:float in [5.916,7.471]:
		m.box(Vector3(.0,y,.057),Vector3(5.256,.073,.136),GUN)
	for s:float in SIGNS:
		m.push(Vector3(s*1.284,6.596,-.0))
		m.face(Vector3(.0,.16,-1.647),X*2.381,Y*1.727,"c5ab86" if side==s else "8f8871",F.LIT)
		m.face(Vector3(.0,.476,-1.622),X*2.411,Y*.061,SLATE)
		m.box(Vector3(.0,-.636,-.542),Vector3(2.562,.112,.743),INK,F.RUBBER)
		m.push(Vector3(.131*s,-.57,-.573),-.226*s)
		m.box(Y*.143,Vector3(.118,.226,.118),GUN)
		m.box(Y*.533,Vector3(1.174,.622,.104),INK)
		m.face(Y*.527+Z*.057,X*.796,Y*.291,GUN,F.GRILLE)
		m.face(Vector3(.471,.327,.063),X*.051,Y*.039,"a7c399",F.LIT)
		m.pop()
		m.layer=m.fine
		for j in (6 if s==side else 2):
			m.face(Vector3(s*.618,.833-.091*j,-.134),X*1.237,Y*.062-Z*.067,"80796b",F.ENAMEL)
		for j in 4:
			var c:=Vector3(s*(.873+j*.077),-.366,-.519)
			m.box(c,Vector3(.069,.436,.279),SLATE if j%2 else OXIDE)
			m.face(c+Z*.143,X*.048,Y*.212,CHALK,F.PAINT)
		m.layer=m.background
		m.pop()
	m.layer=m.structure

func _riverside()->void:
	# The exposed side of the skywalk has occasional trusses hanging off
	# the large existing transverse beams. Keep all cantilevers above the
	# maximum lens height even when the operator is in a close duel.
	m.push(Vector3(.0,8.075,-11.843))
	m.box(Vector3(.0,.281,.0),Vector3(18.831,.257,12.371),"222931",F.GRILLE)
	for x:float in [-8.822,-4.543,-.676,3.41,7.626]:
		m.box(X*x,Vector3(.294,.326,12.74),SLATE,F.ENAMEL)
		for s:float in SIGNS:
			m.face(Vector3(x,-.164,2.72*s),X*.093,-Z*3.681,PALE,F.LIT)
		m.layer=m.fine
		for j in 10:
			m.box(Vector3(x,-.188,(j-4.5)*1.216),Vector3(.513,.169,.105),TIN,F.INOX)
		m.layer=m.structure
	for z:float in [-5.826,.0,5.826]:
		m.box(Vector3(.0,-.153,z),Vector3(18.372,.374,.475),GUN,F.ENAMEL)
		m.face(Vector3(.0,-.147,z+.239),X*18.111,Y*.051,"bfcaba",F.LIT)
		for x:float in [-7.415,4.965]:
			_batten(Vector3(x,-.33,z+.17),1.753,false,.496)
	m.pop()

# Plotting-room furniture. A relief map of the east docks lies under a
# flush glass sheet. The rear plotting board has the same estuary upright.
func _chart(pos:Vector3,scale:float,model:bool)->void:
	m.push(pos)
	m.face(Vector3.ZERO,X*(scale*3.24),Y*scale,"203534",F.GLASS)
	for i in 13:
		m.face(Vector3(scale*((i-6)*.25),.0,.004),X*.007,Y*(scale*.94),"55695e",F.PAINT)
	for i in 4:
		m.face(Vector3(.0,scale*((i-1.5)*.246),.006),X*(3.123*scale),Y*.007,"55695e",F.PAINT)
	for j in 10:
		var s:float=SIGNS[j%2]
		var x:float=(j/2-2)*.603+(.037 if s==1. else -.037)
		var y:float=.254*s+sin(x*4.)*.046
		var p:=Vector3(x*scale,y*scale,.013)
		var w:=scale*(.474 if j!=3 else .171)
		var depth:float=scale*(.233+.074*cos(x*8.))
		var tint:="7e9078" if j!=7 else "ab4b40"
		m.face(p,X*w,Y*depth,tint,F.LIT)
		if j in [3,7]:
			m.ring(p+Z*.006,.15*scale,.165*scale,STRIP,16,F.LIT)
		m.layer=m.fine
		for i in 3:
			if i==2 and j%3==2:break
			var b:=p+X*((i-1)*w*.301)
			if model:
				var h:=.032+.023*float((i+j*3)%4)
				m.box(b+Z*(h*.5),Vector3(w*.235,depth*.617,h),TIN if j!=7 else OXIDE,F.ENAMEL)
			else:
				m.face(b+Z*.004,X*(w*.235),Y*(depth*.617),GLASS,F.GLASS)
		m.layer=m.structure
	# Channel centreline, the breakwater and the two bridge approaches.
	# Both the upright display and the survey model use the same points.
	var run:=[Vector2(-1.526,-.024),Vector2(-1.18,.014),Vector2(-.577,.043),
		Vector2(-.194,-.008),Vector2(.705,.018),Vector2(1.127,-.039),Vector2(1.496,-.036)]
	for i in range(1,run.size()):
		var from:Vector2=run[i-1]*scale
		var to:Vector2=run[i]*scale
		var axis:=Vector3(to.x-from.x,to.y-from.y,.0)
		var center:=Vector3((to.x+from.x)*.5,(to.y+from.y)*.5,.017)
		m.face(center,axis,Z.cross(axis).normalized()*.032,"6b9086",F.LIT)
	for side:float in SIGNS:
		var p:=Vector3(side*.814*scale,.0,.018)
		m.face(p,X*.051,Y*(.51*scale),"8e9786",F.LIT)
		if model:
			m.box(p+Z*.064,Vector3(.074,.681,.032),TIN,F.ENAMEL)
			for t:float in SIGNS:
				m.box(p+Y*.137*t+Z*.059,Vector3(.036,.033,.117),CHALK)
				m.beam(p+Y*.137*t+Z*.115,p+Y*.311*t+Z*.076,.011,.012,TIN)
				m.beam(p+Y*.137*t+Z*.115,p+Z*.076,.011,.012,TIN)
		else:
			m.face(p+Z*.007,X*.019,Y*(.453*scale),INK,F.RUBBER)
	# A ship on the inner berth and small illuminated pilot marks.
	for i in 7:
		var x:=(-1.404+.446*i)*scale
		var y:=.059*cos(i*1.142)*scale
		var p:=Vector3(x,y,.022)
		if i==3:
			m.face(p,X*.221,Y*.062,CHALK,F.LIT)
			m.tri(p+Vector3(.109,-.032,.0),p+X*.163,p+Vector3(.109,.032,.0),CHALK,F.LIT)
			if model:
				m.box(p+Z*.014,Vector3(.221,.065,.027),"bbad98",F.ENAMEL)
				m.box(p+Vector3(-.059,.0,.047),Vector3(.073,.061,.043),CHALK)
		else:m.face(p,X*.027,Y*.027,"edce93",F.LIT)
	m.layer=m.structure
	m.pop()

# Recessed transport switches below the desk. The top and both ends stay
# clear for the readers, sample trays and the operators' hand animations.
func _desk_bank(side:float)->void:
	m.push(Vector3(1.258*side,.616,.031))
	m.box(Vector3.ZERO,Vector3(1.422,.479,.085),GUN,F.ENAMEL)
	m.face(Z*.046,X*1.359,Y*.415,INK,F.RUBBER)
	m.face(Vector3(-.278,.0,.052),X*.722,Y*.318,GLASS,F.GLASS)
	m.face(Vector3(-.27,.107,.058),X*.626,Y*.023,"b2bea4",F.LIT)
	for i in 8:
		var level:=.053+.112*absf(sin(i*.772+side))
		m.face(Vector3(-.532+.073*i,.5*level-.114,.063),X*.037,Y*level,"9da880" if i!=5 else "b65942",F.LIT)
	for i in 3:
		var x:=.204+.159*i
		m.box(Vector3(x,.0,.066),Vector3(.114,.248,.046),SLATE,F.ENAMEL)
		m.face(Vector3(x,.059,.093),X*.076,Y*.052,"a5ad98" if i!=1 else OXIDE,F.LIT)
		m.layer=m.fine
		m.box(Vector3(x,-.061,.093),Vector3(.072,.071,.038),TIN,F.RUBBER,.011)
		m.layer=m.structure
	m.pop()

func _dispatch(size:Vector3,n:int)->void:
	var w:=size.x
	var h:=size.y
	var d:=size.z
	if n==0:
		_base(w,h-.212,d,"4d5a4c")
		m.box(Y*(h-.118),Vector3(w,.215,d),INK,F.RUBBER,.051)
		m.box(Y*(h-.038),Vector3(w-.179,.054,d-.148),SLATE,F.INOX,.016)
		m.orient(Y*(h-.009),Basis(X,-PI*.5))
		_chart(Vector3.ZERO,1.155,true)
		for s:float in SIGNS:
			m.face(Y*.725*s,X*3.73,Y*.022,"b9ccae",F.LIT)
			m.face(X*2.13*s,X*.346,Y*1.273,RUBBER,F.GRILLE)
			for j in 4:
				m.face(Vector3(2.13*s,.412-j*.271,.009),X*.185,Y*.103,TIN if j!=3 else OXIDE,F.ENAMEL)
		m.pop()
		for s:float in SIGNS:
			m.push(Z*(d*.5-.052)*s,PI if s<.0 else .0)
			m.face(Y*.604,X*4.416,Y*.576,INK,F.ENAMEL)
			m.face(Y*.601+Z*.005,X*4.24,Y*.494,GLASS,F.GRILLE)
			_plate(Vector3(.0,.611,.013),"K-07",.713,.316,"8b413b")
			for sx:float in SIGNS:
				_desk_bank(sx)
				m.box(Vector3(sx*.471,.625,.022),Vector3(.062,.656,.071),GUN)
				m.face(Vector3(sx*.471,.775,.067),X*.032,Y*.142,PALE,F.LIT)
			m.pop()
		return
	if n==1:
		_base(w,h,d,"555e50")
		for s:float in SIGNS:
			m.push(Z*s*(d*.5-.055),PI if s<.0 else .0)
			m.face(Y*3.952,X*(w-.157),Y*2.817,INK,F.RUBBER)
			m.face(Y*4.775+Z*.003,X*(w-.53),Y*.486,RUBBER,F.GLASS)
			m.text("19:42",Vector3(.0,4.785,.014),.289,"d6e0ca",1.126,.0,true)
			for sx:float in SIGNS:
				m.face(Vector3(sx*1.198,4.694,.012),X*.788,Y*.039,TIN,F.INOX)
				for i in 5:
					var x:=sx*(.838+.172*i)
					m.face(Vector3(x,4.823,.018),X*.097,Y*.114,"a39d71" if i==2 else "779675",F.LIT)
				var p:=Vector3(sx*1.742,3.901,.016)
				m.box(p,Vector3(.061,1.64,.116),TIN,F.INOX)
				m.layer=m.fine
				for i in 7:
					m.face(p+Vector3(.0,.648-i*.213,.061),X*.041,Y*.117,INK,F.RUBBER)
				m.layer=m.structure
			_chart(Y*3.827+Z*.007,1.038,false)
			for sx:float in SIGNS:
				_direction(Vector3(sx*1.143,2.905,.006),sx,3,true)
				m.box(Vector3(sx*1.836,h*.489,.037),Vector3(.111,h-.374,.166),GUN,F.INOX)
			m.face(Y*1.496,X*3.33,Y*1.849,GUN,F.GRILLE)
			for i in 3:
				_panel(Vector3((i-1)*1.09,1.49,.019),.957,CLOTH,"24 V" if i!=1 else "PWR")
			_batten(Vector3(.0,2.492,.119),2.941,false,.524)
			m.pop()
			m.push(X*s*(w*.5-.058),s*PI*.5)
			m.face(Y*2.67,X*(d-.147),Y*4.111,INK,F.RIB)
			m.face(Y*3.889+Z*.007,X*(d-.19),Y*.629,OXIDE,F.ENAMEL)
			m.text("B07",Vector3(.0,3.901,.011),.454,CHALK,1.267)
			for j in 4:
				var x:=.673*(j-1.5)
				m.face(Vector3(x,1.974,.004),X*.499,Y*2.137,RUBBER,F.GRILLE)
				m.layer=m.fine
				for row in 11:
					var v:=Vector3(x,.995+row*.192,.017)
					m.box(v,Vector3(.417,.138,.041),GUN,F.GRILLE)
					m.face(v-X*.149+Z*.023,X*.076,Y*.039,"8bad72" if j!=2 else "cf6e61",F.LIT)
				m.layer=m.structure
			m.pop()
		return
	# A pair of shift counters face the centre aisle. The deep sill and
	# the shallow glass return leave room for forms, tea and a hand radio.
	m.push(Vector3.ZERO,PI if n==3 else .0)
	_base(w,.957,d,"6a735e")
	m.box(Vector3(.0,1.719,-.246),Vector3(w-.09,1.66,d-.491),GLASS,F.GLASS,.022)
	m.box(Y*(h-.182),Vector3(w,.362,d),GUN,F.ENAMEL,.033)
	for s:float in SIGNS:
		var col:=Vector3(s*(w*.5-.109),1.676,.0)
		m.box(col,Vector3(.201,1.782,d-.092),INK,F.ENAMEL,.017)
		m.box(Vector3(s*(w*.5-.077),1.715,.0),Vector3(.155,1.489,d-.411),GLASS,F.GLASS)
		m.push(X*s*(w*.5+.002),s*PI*.5)
		m.box(Vector3(.0,.662,-.055),Vector3(d-.281,.505,.109),GUN,F.ENAMEL)
		m.face(Y*.662,X*(d-.294),Y*.478,INK,F.GRILLE)
		m.face(Y*2.627,X*(d-.384),Y*.148,OXIDE,F.ENAMEL)
		m.pop()
	m.box(Vector3(.0,.979,d*.5-.197),Vector3(w,.082,.456),TIN,F.INOX,.015)
	for j in 3:
		var x:float=(j-1)*1.181
		m.face(Vector3(x,1.772,d*.5-.488),X*1.131,Y*1.182,"33403b",F.GLASS)
		m.face(Vector3(x,2.24,d*.5-.483),X*1.039,Y*.032,"b2a683",F.LIT)
		m.box(Vector3(x,1.338,d*.5-.44),Vector3(.692,.363,.083),INK,F.ENAMEL)
		m.face(Vector3(x,1.338,d*.5-.395),X*.609,Y*.284,"35504e",F.GLASS)
		m.layer=m.fine
		for row in 5:
			var length:=.271+.183*absf(sin((row+1)*x+row))
			m.face(Vector3(x-.269+length*.5,1.431-row*.048,d*.5-.391),X*length,Y*.013,"afbf9a",F.LIT)
		m.box(Vector3(x,1.135,d*.5-.417),Vector3(.121,.273,.091),INK)
		m.box(Vector3(x,1.043,d*.5-.201),Vector3(.522,.047,.172),INK,F.GRILLE)
		m.layer=m.structure
	_plate(Vector3(-1.406,h-.186,d*.5+.004),"A07" if n==2 else "B07",.87,.261,OXIDE)
	_batten(Vector3(.0,2.467,d*.5-.053),2.271,true,.504)
	m.push(-Z*(d*.5-.025),PI)
	m.face(Y*1.623,X*(w-.381),Y*1.874,INK,F.RIB)
	m.face(Y*1.654+Z*.004,X*(w-.392),Y*.464,"6d7666",F.ENAMEL)
	m.text("A07" if n==2 else "B07",Vector3(.0,1.641,.01),.258,CHALK,.949)
	m.pop()
	m.layer=m.fine
	Service.mug(m,Vector3(-.474,1.022,d*.5-.166))
	Service.files(m,Vector3(.594,1.022,d*.5-.192),.074)
	Service.flask(m,Vector3(1.692,1.022,d*.5-.237))
	m.layer=m.structure
	m.pop()

func _duty_lights()->void:
	m.push(Vector3(-.156,5.687,-4.192))
	m.box(Vector3.ZERO,Vector3(4.167,.169,.761),INK,F.ENAMEL,.027)
	m.face(-Y*.086,X*3.958,Z*.512,PALE,F.LIT)
	for s:float in SIGNS:
		m.box(Vector3(1.758*s,3.181,.0),Vector3(.089,6.307,.098),GUN)
		m.box(Vector3(1.758*s,.167,.0),Vector3(.261,.247,.338),SLATE)
		m.layer=m.fine
		for i in 4:
			m.box(Vector3((.251+i*.473)*s,-.104,.0),Vector3(.038,.114,.778),GUN)
		m.layer=m.structure
	m.pop()
