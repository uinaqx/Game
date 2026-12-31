## The interior ring. A supervised reading hall between the public intake
## hatch, the longitudinal compact stacks and the antechamber of the vault.
## The white handrail caps the low collision envelope at 1.14 m.
extends RefCounted

const Bay=preload("res://world/inner_bay.gd")
const K=preload("res://world/fabric.gd")
const F=K.Finish
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const SHAFT:=Rect2(-3.87,-26.03,8.44,13.2)
const SPLIT:=Vector3(.35,.0,-19.43)
const WARDEN_MARK:=Vector3(3.2,.0,-35.6)
const BOUNDS:=Rect2(-12.,-41.,24.,47.)
const PORTS:=[-6.57,-8.71,-31.54,-36.77]
const ROOF:=13.4
const IRON_COLOR:="77756d"
const ARCHIVE:="565a50"
const ASH:="303630"
const WOOD:="86624d"
const SPINE:="282623"
const CLAY:="b4a89b"
const SILVER:="b7bbb1"
const STONE:="d2cec1"
const TERRA:="853a32"
const RED:="b94a37"
const JADE:="3f6056"
const BLACK:="161d1e"
const STEEL:="676e6b"
const GLOW:="fff3cf"
const PEARL:="edf3e8"
const TURF:="8cbe93"

static func plan()->Dictionary:
	return {
		"bounds":BOUNDS,"spawn":Vector3(.0,.0,4.),"gate_x":WARDEN_MARK.x,
		"rows":[
			# Reception desk and acoustic lobby screens. There is room to
			# sidestep and to see who is crossing the first doorway.
			[.0,-1.4,3.92,1.3,1.14,"index"],
			[-6.49,-.21,3.1,4.3,4.96,"private"],
			[6.23,-2.10,1.9,8.1,3.11,"stack"],
			[9.74,-2.66,2.04,1.11,1.16,"planter"],
			# Moveable cabinets leave a parallel blind aisle at the west.
			[-7.53,-14.60,1.4,10.45,3.20,"stack"],
			[-5.72,-8.07,3.5,.85,1.14,"trolley"],
			[SPLIT.x,SPLIT.z,SHAFT.size.x,SHAFT.size.y,1.14,"pit"],
			[8.64,-18.87,2.98,12.22,5.5,"private"],
			[8.89,-11.04,3.4,1.14,1.14,"index"],
			[2.28,-9.04,2.69,1.06,1.08,"planter"],
			# Egress turns among fire shutters. The centre of the kneeling
			# performance has four metres of free floor on all sides.
			[-8.76,-27.73,6.48,1.01,5.5,"bulkhead"],
			[7.6,-30.53,8.80,1.10,5.5,"bulkhead"],
			[-.77,-28.67,2.23,1.04,1.14,"trolley"],
			[-1.38,-32.72,1.37,1.93,2.85,"stack"],
			[-5.54,-38.09,3.91,.95,1.14,"trolley"],
			[8.62,-33.72,2.27,.97,1.08,"planter"],
			[-9.74,-35.21,2.71,2.57,4.25,"private"]
		],
		"patrol":[
			[[1.37,-4.6],[4.32,-4.60],[4.32,-10.64],[-2.82,-10.64],[-2.82,-4.6]],
			[[-10.15,-24.67],[-10.15,-11.48],[-10.15,-21.93],[-5.46,-21.93],[-5.46,-11.54],[-5.46,-21.93],[-10.15,-21.93]],
			[[5.68,-12.7],[5.68,-27.36],[10.87,-27.36],[10.87,-13.3],[10.87,-27.36],[5.68,-27.36]],
			[[5.03,-32.28],[1.2,-30.92],[-5.53,-30.92],[-5.53,-35.6],[8.93,-35.6],[8.93,-38.95],[5.03,-38.95]]
		],
		"ports":PORTS,"holes":[SHAFT.grow(-.105)],"ceiling":ROOF,
		"line":[[-3.36,2.],[-3.36,-4.48],[-3.27,-10.23],[-5.47,-11.23],[-5.47,-21.44],[-5.47,-26.65],[-3.46,-26.65],[-3.46,-34.84],[1.4,-35.6],[6.9,-35.6]]
	}

const FILE_COLORS:=["484a43","c7bdac","743b34","71604e","485854","a59173","777f72","d1c8b4"]
const GILT:="ab946c"
const TRIM:="866f51"
const PANEL:="877e6f"
const COOLED:="d3e4df"
const SLATE:="393d3e"
const BLIND:="847f6f"
const RUST:="633027"
const WASH:="c6c2b5"
const CLERK:="b3aaa0"
const PLATE:=["01","02","03","04","05","06","07","08"]

var k:K

func build(kit:K,layout:Dictionary)->void:
	k=kit
	for i in layout.blocks.size():
		var row:Dictionary=layout.blocks[i]
		var r:Rect2=row.rect
		var c:=r.get_center()
		var w:=r.size.x
		var d:=r.size.y
		var h:float=row.h
		k.layer=k.structure
		k.push(Vector3(c.x,.0,c.y))
		match row.type:
			"stack":_compactor(w,d,h,i)
			"private":_glass_meeting_room(w,d,h,i)
			"index":_intake(w,d,i)
			"trolley":_evidence_cart(w,d,i)
			"bulkhead":_fire_shutter(w,d,h,i)
			"pit":_void_edge(w,d)
		k.pop()
	_envelope()
	_inlay()
	_worklights()
	k.layer=k.structure

func _base(w:float,d:float)->void:
	# A raised rubber kick plate and the small gap beneath the cabinet.
	k.box(Y*.069,Vector3(w-.042,.138,d-.046),BLACK,F.RUBBER)
	k.box(Y*.155,Vector3(w-.014,.035,d-.018),SILVER,F.INOX)
	for side:float in [-1.,1.]:
		k.face(Vector3(.0,.006,side*d*.5),X*(w+.062),-Z*.118,ASH,F.CAST)

func _circle(center:Vector3,r:float,col:String,kind:int=F.STEEL,segments:int=16)->void:
	var last:=center+X*r
	for i in segments:
		var next:=center+X.rotated(Z,(i+1)*TAU/segments)*r
		k.tri(center,last,next,col,kind)
		last=next

# The secure wing uses the iris mark from a mechanical film shutter. The
# thin pieces are planar, always in one mesh, so the small mark is cheap.
func _shutter_mark(p:Vector3,r:float,col:String)->void:
	k.ring(p,r*.842,r,col,24,F.INOX)
	for i in 6:
		var axis:=X.rotated(Z,TAU*i/6.)
		var a:=p+axis*r*.804
		var b:=p+axis.rotated(Z,.943)*r*.804
		var c:=p+axis.rotated(Z,1.59)*r*.338
		k.tri(a,b,c,col,F.FAIR)
	k.ring(p,r*.156,r*.216,col,16,F.FAIR)

func _compactor(w:float,d:float,h:float,n:int)->void:
	_base(w,d)
	var span:=ceili(d/1.408)
	var pitch:=d/span
	var top:=h-.087
	# The ends carry rotary handles, caution labels and a pressure rail.
	k.box(Y*(h*.48),Vector3(w-.18,h*.889,d-.246),SPINE,F.RUBBER)
	k.box(Y*(h-.053),Vector3(w,.103,d),STEEL,F.ENAMEL,.026)
	for sx:float in [-1.,1.]:
		k.push(Vector3(sx*w*.5,.0,.0),sx*PI*.5)
		for i in span:
			var label:=i+n
			var open:=label%5 in [1,3]
			var x:=pitch*(i+.5)-d*.5
			k.push(X*x)
			var spread:=pitch-.068
			var letter:="A" if n<3 else "B" if n<8 else "R"
			var bright:=JADE if n<3 else ARCHIVE if n<8 else RUST
			# A folded punch panel sits flush against the back liner. Use
			# its visible face and return lips only.
			k.face(Vector3(.0,(top+.14)*.5,-.039),X*(pitch-.023),Y*(top-.14),bright,F.ENAMEL)
			for side:float in [-1.,1.]:
				k.face(Vector3(side*(pitch-.023)*.5,(top+.14)*.5,-.069),-Z*side*.061,Y*(top-.14),STEEL,F.INOX)
			k.box(Vector3(-pitch*.5+.032,top*.5,-.034),Vector3(.039,top,.045),STEEL,F.INOX)
			k.face(Vector3(.0,top-.075,-.026),X*spread,Y*.074,CLAY,F.ENAMEL)
			if open:
				_folios(spread,top-.18,label)
			else:
				k.box(Vector3(.0,1.451,-.014),Vector3(spread*.481,.076,.022),STEEL,F.ENAMEL)
				k.face(Vector3(.0,1.463,-.001),X*spread*.385,Y*.025,BLACK,F.RUBBER)
				k.face(Vector3(.0,top-.483,-.013),X*.51,Y*.493,CLAY,F.ENAMEL)
				k.text(PLATE[label%8],Vector3(.0,top-.478,-.009),.213,SPINE,.41)
				k.face(Vector3(.0,top-.761,-.012),X*.51,Y*.035,RED,F.ENAMEL)
				k.layer=k.fine
				for m in 5:
					k.face(Vector3(.0,.282+.047*m,-.03),X*spread*.6,Y*.021,BLACK,F.RUBBER)
				k.text(letter,Vector3(.0,top-1.016,-.031),.155,CLAY,.191)
				k.layer=k.structure
			k.pop()
		k.pop()
	for sz:float in [-1.,1.]:
		k.push(Vector3(.0,.0,sz*d*.5),.0 if sz>0. else PI)
		k.box(Vector3(.0,top*.5+.046,-.074),Vector3(w-.08,top-.111,.126),TERRA if n>8 else WOOD,F.ENAMEL,.026)
		k.face(Vector3(.0,top*.5,-.005),X*(w-.25),Y*(top-.4),ASH,F.RIB)
		k.box(Vector3(.0,top-.643,.0),Vector3(.53,.499,.013),STONE,F.ENAMEL)
		k.text("R2" if n>8 else ("A" if n==2 else "B"),Vector3(.0,top-.65,.01),.244,BLACK,.428)
		var hub:=Vector3(.0,1.056,.006)
		_circle(hub,.232,SPINE)
		k.ring(hub+.008*Z,.163,.198,SILVER,24,F.INOX)
		k.layer=k.fine
		_circle(hub+Z*.016,.079,TRIM,F.INOX)
		for i in 3:
			var ray:=X.rotated(Z,i*TAU/3.+.523)
			k.face(hub+Z*.013+ray*.105,ray*.158,ray.rotated(Z,PI*.5)*.042,SILVER,F.INOX)
		k.tube(hub+Y*.177,hub+Y*.177+.091*Z,.022,ASH,7,F.RUBBER)
		_record_tab(hub+Y*.523,.28)
		k.layer=k.structure
		k.pop()
	for off:float in [-.303,.303]:
		var x:=off*w
		k.face(Vector3(x,.013,.0),X*.083,-Z*(d+.691),STEEL,F.INOX)
		k.face(Vector3(x,.019,.0),X*.019,-Z*(d+.694),BLACK,F.GRILLE)

func _record_tab(at:Vector3,width:float)->void:
	k.face(at,X*width,Y*.091,STONE)
	for j in 5:
		k.face(at+X*width*(-.351+.164*j)+Z*.002,X*width*(.038+.028*(j%4)),Y*.059,SPINE)

func _folios(w:float,h:float,n:int)->void:
	# Deep pockets are visible between box files. The pages, signed tabs
	# and missing volumes form a sparse Detail batch, not duplicated props.
	var sections:=6
	var unit:=(h-.19)/sections
	for j in sections:
		var y:=.209+unit*j
		var shade:float=1.-.275*float((j+n)%3)
		k.face(Vector3(.0,y+unit*.46,-.032),X*w,Y*unit,BLACK,F.RUBBER)
		k.face(Vector3(.0,y,-.021),X*w,Y*.038,STEEL,F.INOX)
		var left:=-w*.496
		var count:=5+(n+j)%4
		for m in count:
			var id:=n*5+j*13+m*7
			var width:=w/count
			var x:=left+width*(m+.5)
			if id%11==0:continue
			var tall:=unit*(.688+.213*float((id%7))/6.)
			var pos:=Vector3(x,y+.019+tall*.5,-.013+.003*(m%3))
			var tint:=Color(FILE_COLORS[(id+j)%FILE_COLORS.size()]).darkened(.069*shade)
			k.face(pos,X*(width-.009),Y*tall,tint,F.ENAMEL)
			if (id+j)%3==0:
				k.face(pos+Y*tall*.15+Z*.004,X*width*.72,Y*tall*.29,STONE)
			k.layer=k.fine
			if id%4==1:
				k.face(pos-Y*tall*.27+Z*.009,X*width*.81,Y*tall*.145,RED)
			if id%4==0:_record_tab(pos+Y*.049+Z*.008,width*.81)
			else:k.face(pos-Y*.034+Z*.008,X*width*.63,Y*.015,SPINE)
			k.layer=k.structure

func _intake(w:float,d:float,index:int)->void:
	_base(w,d)
	var trim:=ARCHIVE if index==0 else WOOD
	k.box(Vector3(.0,.596,.0),Vector3(w-.086,.898,d-.11),trim,F.ENAMEL,.048)
	k.box(Y*1.072,Vector3(w,.126,d),STONE,F.INOX,.03)
	k.box(Y*1.011,Vector3(w-.042,.042,d-.04),BLACK,F.RUBBER)
	for side:float in [-1.,1.]:
		k.push(Z*(d*.5)*side,.0 if side>0. else PI)
		k.face(Vector3(.0,.61,-.042),X*(w-.196),Y*.738,SPINE,F.RIB)
		k.face(Vector3(.0,.949,-.039),X*(w-.191),Y*.029,GLOW,F.LIT)
		k.box(Vector3(.0,.605,-.024),Vector3(w*.4,.489,.028),JADE,F.ENAMEL,.011)
		_shutter_mark(Vector3(-w*.106,.603,-.008),.19,GILT)
		k.text("检疫登记" if index==0 else "封签",Vector3(.216,.599,-.007),.134,PEARL,.623)
		for i in 2:
			var x:=w*(-.426+.852*i)
			k.box(Vector3(x,.63,-.022),Vector3(.393,.691,.025),ARCHIVE,F.STEEL)
			k.face(Vector3(x,.64,-.006),X*.279,Y*.42,BLACK,F.GRILLE)
		k.pop()
	# Close detail stays below the shooting line. The folder was abandoned
	# half open under the lamp, with the identity tabs beside the register.
	k.layer=k.fine
	k.push(Vector3(-.231,1.136,.028),-.193 if index==0 else .391)
	k.box(Y*.008,Vector3(.71,.014,.461),WOOD,F.ENAMEL,.005)
	k.box(Y*.017,Vector3(.056,.017,.468),SPINE,F.RUBBER)
	for side:float in [-1.,1.]:
		k.push(X*side*.179,.063*side)
		k.face(Y*.018,X*.282,-Z*.389,STONE,F.FAIR)
		k.face(Vector3(.0,.021,-.161),X*.214,-Z*.021,SPINE)
		for j in 8:
			k.face(Vector3(-.01,.021,-.103+j*.031),X*(.161-.022*(j%3)),-Z*.008,ASH)
		if side>0.:
			k.orient(Vector3(.068,.023,.083),Basis(X,-PI*.5))
			k.ring(Vector3.ZERO,.052,.058,TERRA,20,F.PAINT)
			k.face(Vector3.ZERO,X*.079,Y*.021,TERRA,F.PAINT)
			k.pop()
		k.pop()
	k.tube(Vector3(-.33,.03,-.117),Vector3(-.289,.03,.141),.012,SLATE,7,F.ENAMEL)
	k.tube(Vector3(-.289,.03,.141),Vector3(-.285,.03,.164),.012,TRIM,7,F.INOX,true,.002)
	k.pop()
	k.push(Vector3(.598,1.136,-.019),-.411)
	for i in 3:
		k.push(Vector3(i*.024,i*.004,.041*i),i*.151)
		k.box(Y*.003,Vector3(.119,.005,.187),CLAY if i!=2 else SPINE,F.ENAMEL)
		k.face(Vector3(.0,.006,.056),X*.119,-Z*.036,TERRA,F.ENAMEL)
		k.face(Vector3(-.023,.006,-.039),X*.045,-Z*.05,STONE,F.FAIR)
		for j in 3:k.face(Vector3(.026,.006,-.058+.017*j),X*.03,-Z*.006,STONE)
		k.pop()
	k.pop()
	k.layer=k.structure

func _evidence_cart(w:float,d:float,n:int)->void:
	# Low transport trolleys feature sealed evidence carriers, strapping
	# and a rolled handle whose height matches the collision survey.
	for side:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var hub:=Vector3(side*(w*.5-.153),.109,z*(d*.5-.109))
			k.tube(hub-Z*.042,hub+Z*.044,.105,BLACK,8,F.RUBBER)
			k.tube(hub-Z*.054,hub+Z*.054,.041,SILVER,6,F.INOX)
	k.box(Y*.244,Vector3(w,.116,d),ASH,F.ENAMEL,.024)
	var bins:=maxi(2,floori(w/.84))
	var width:=(w-.13)/bins
	for j in bins:
		k.push(X*(j-(bins-1)*.5)*width)
		var tint:=ARCHIVE if (j+n)%3 else PANEL
		k.box(Y*.676,Vector3(width-.039,.725,d-.107),tint,F.ENAMEL,.046)
		k.box(Y*1.033,Vector3(width-.032,.108,d-.077),ASH,F.RUBBER,.021)
		k.box(Y*1.108,Vector3(width-.053,.058,d-.101),tint,F.ENAMEL,.017)
		for side:float in [-1.,1.]:
			var x:=side*width*.318
			k.box(Vector3(x,.72,.0),Vector3(.064,.843,d-.061),BLACK,F.RUBBER)
			for z:float in [-1.,1.]:
				k.box(Vector3(x,.76,z*(d*.5-.029)),Vector3(.091,.123,.033),STEEL,F.INOX)
				k.box(Vector3(x,.758,z*(d*.5-.015)),Vector3(.057,.078,.009),BLACK)
			k.push(Vector3(.0,.0,side*(d*.5-.047)),.0 if side>0. else PI)
			k.face(Y*.853,X*width*.417,Y*.153,CLAY)
			_record_tab(Y*.849+Z*.002,width*.362)
			k.box(Y*.614,Vector3(.288,.103,.063),SPINE,F.RUBBER)
			k.face(Y*.609+Z*.034,X*.197,Y*.026,SILVER,F.INOX)
			k.face(Y*.438,X*width*.411,Y*.072,TERRA,F.ENAMEL)
			k.pop()
		k.pop()

func _glass_meeting_room(w:float,d:float,h:float,n:int)->void:
	_base(w,d)
	var rose:=n==7
	var trim:=TERRA if rose else JADE
	var mat:=WOOD if rose else ARCHIVE
	if rose:
		k.box(Vector3(w*.5-.243,.5*h-.087,.0),Vector3(.168,h-.208,d-.322),BLACK,F.TILE)
	else:k.box(Y*(.5*h-.087),Vector3(w-.32,h-.208,d-.322),BLACK,F.TILE)
	k.box(Y*(h-.104),Vector3(w,.206,d),trim,F.ENAMEL,.049)
	k.box(Y*.513,Vector3(w-.037,.784,d-.037),CLAY,F.CAST)
	for axis in 4:
		var a:=axis*PI*.5
		var span:=d if axis%2 else w
		var depth:=w if axis%2 else d
		k.push(Z.rotated(Y,a)*(depth*.5),a)
		var bays:=maxi(2,roundi(span/1.318))
		var pitch:=span/bays
		var head:=minf(h-.294,3.512)
		var window:=head-.881
		var recessed:=rose and axis==3
		if recessed:_intake_window(span)
		for i in bays:
			var x:float=pitch*(i+.5)-span*.5
			var dark:bool=(i+axis+n)%5==1
			var shade:bool=(i+3*axis+n)%7==0
			var color:="1d302d" if dark else "445047" if rose else "394a47"
			var pane:=Vector3(x,.841+window*.5,-.121)
			if not recessed:k.face(pane,X*pitch,Y*window,color,F.GLASS)
			k.box(Vector3(x-pitch*.5+.032,h*.5,-.065),Vector3(.069,h-.153,.122),SLATE,F.INOX)
			k.face(Vector3(x,.378,-.004),X*(pitch-.092),Y*.511,mat,F.RIB)
			k.face(Vector3(x,1.29,-.089),X*(pitch-.101),Y*.081,CLERK,F.FAIR)
			k.face(Vector3(x,1.228,-.088),X*(pitch-.102),Y*.019,STONE,F.ENAMEL)
			if rose and axis==3 and i==3:
				k.push(Vector3(x,1.927,-.052))
				k.box(Vector3.ZERO,Vector3(pitch-.139,.791,.062),SLATE,F.ENAMEL,.018)
				k.face(Z*.035,X*(pitch-.221),Y*.619,"1e3329",F.SCAN)
				k.face(Vector3(-.368,.216,.041),X*.111,Y*.029,STONE,F.LIT)
				for j in 5:
					k.face(Vector3(-.347,.114-.052*j,.041),X*(.107+.031*(j%3)),Y*.013,CLERK)
				k.layer=k.fine
				for r in [.088,.146,.201]:
					k.ring(Vector3(.113,.0,.046),r-.005,r,"87a791",24,F.INOX)
				k.face(Vector3(.112,.0,.047),X*.465,Y*.011,JADE,F.INOX)
				k.face(Vector3(.112,.0,.047),X*.011,Y*.443,JADE,F.INOX)
				k.layer=k.structure
				k.pop()
			elif shade:
				var drop:=window*(.426+.263*((i+n)%3))
				k.box(Vector3(x,head-.053,-.032),Vector3(pitch-.095,.113,.064),STEEL,F.ENAMEL)
				k.layer=k.fine
				var pull:=Vector3(x+.35*pitch,head-drop,-.021)
				k.box(pull-Y*.112,Vector3(.012,.223,.016),CLAY)
				k.box(pull-Y*.26,Vector3(.048,.087,.035),TRIM,F.INOX,.009)
				k.layer=k.structure
				k.face(Vector3(x,head-drop*.5,-.046),X*(pitch-.101),Y*drop,BLIND,F.ROLLER)
				k.face(Vector3(x,head-drop,-.044),X*(pitch-.099),Y*.038,SILVER)
			else:
				var ref:=Vector3(x,2.62+.114*((i+n)%3),-.108)
				k.face(ref,X*(pitch-.148),Y*.026,"78827a",F.FAIR)
				k.layer=k.fine
				for j in 2:
					k.face(ref-Y*(.068+j*.093),X*(pitch-.196),Y*.01,"7a8478",F.ENAMEL)
				k.layer=k.structure
			# A flush panel over the glazing bridges the low soffit to the
			# service mezzanine. These are removable soundproofing slats.
			if h>3.87:
				k.face(Vector3(x,(h+head)*.5,-.048),X*(pitch-.108),Y*(h-head-.039),CLAY,F.TILE)
				k.face(Vector3(x,head+.329,-.043),X*(pitch-.148),Y*.393,ASH,F.GRILLE)
		k.box(Vector3(.0,.831,-.043),Vector3(span-.02,.107,.084),STEEL,F.INOX)
		k.box(Vector3(.0,head,-.047),Vector3(span-.02,.094,.087),mat,F.ENAMEL)
		k.face(Vector3(.0,head-.041,-.001),X*(span-.126),Y*.035,GLOW if not rose else PEARL,F.LIT)
		if axis%2==0:
			# Opaque, magnetically interlocked panel in front of smoked glass.
			var width:=minf(span-.325,1.683)
			k.box(Vector3(.0,1.38,.0),Vector3(width,2.676,.062),trim,F.ENAMEL,.02)
			k.face(Vector3(.0,1.52,.035),X*(width*.697),Y*1.81,ASH,F.GLASS)
			k.face(Vector3(.0,1.64,.037),X*(width*.697),Y*.354,STEEL,F.RIB)
			k.face(Vector3(.0,1.49,.038),X*(width*.697),Y*.041,CLAY,F.ENAMEL)
			k.box(Vector3(.0,1.38,.046),Vector3(.068,2.676,.038),SILVER,F.INOX)
			k.layer=k.fine
			for sx:float in [-1.,1.]:
				var x0:=sx*.126
				k.box(Vector3(x0,1.16,.078),Vector3(.042,.593,.067),ASH,F.INOX)
				for y in [.937,1.371]:
					k.box(Vector3(x0,y,.045),Vector3(.057,.026,.103),SILVER)
			k.box(Vector3(width*.418,1.49,.042),Vector3(.105,.271,.053),BLACK,F.RUBBER)
			k.face(Vector3(width*.418,1.545,.071),X*.068,Y*.028,RED,F.LIT)
			k.layer=k.structure
			var tab:=Vector3(.0,head-.407,-.007)
			k.box(tab,Vector3(1.073,.332,.035),ASH,F.ENAMEL,.01)
			k.text("P4" if n==1 else "C" if n==7 else "D",tab+.023*Z,.218,STONE,.89)
		k.pop()

func _fire_shutter(w:float,d:float,h:float,n:int)->void:
	_base(w,d)
	k.box(Y*(h*.5),Vector3(w-.04,h,d-.17),IRON_COLOR,F.CAST)
	var sign_x:=1. if n%2==0 else -1.
	for side:float in [-1.,1.]:
		k.push(Z*side*d*.5,.0 if side>0. else PI)
		var width:=w*.42
		var left:=w*.215*side*sign_x
		var right:=-left
		k.box(Vector3(.0,h-.164,-.04),Vector3(w,.31,.062),BLACK,F.STEEL)
		k.box(Vector3(.0,2.68,-.032),Vector3(w,.373,.087),TERRA,F.ENAMEL)
		k.face(Vector3(.0,2.911,.0),X*(w-.062),Y*.075,STONE,F.PAINT)
		k.face(Vector3(.0,.43,-.034),X*w,Y*.638,STEEL,F.GRILLE)
		k.face(Vector3(left,1.542,-.037),X*width,Y*1.761,ASH,F.RIB)
		k.face(Vector3(left,1.617,-.029),X*width,Y*.604,BLACK,F.GLASS)
		k.face(Vector3(.0,3.275,-.061),X*w,Y*.381,STEEL,F.GRILLE)
		var edge:=Vector3(left,1.494,-.011)
		_shutter_mark(edge,.282,SILVER)
		var cols:=maxi(3,floori(width/.599))
		for j in cols:
			var x:=right+width*((j+.5)/cols-.5)
			k.face(Vector3(x,1.521,-.024),X*(width/cols-.027),Y*1.862,STEEL,F.ENAMEL)
			k.face(Vector3(x,1.363,-.019),X*(width/cols*.169),Y*.262,ASH)
			k.face(Vector3(x,2.181,-.013),X*(width/cols*.68),Y*.246,BLACK,F.GRILLE)
			k.face(Vector3(x-.066,1.768,-.011),X*.113,Y*.034,RED if j%2 else TURF,F.LIT)
			k.layer=k.fine
			_record_tab(Vector3(x,2.004,-.012),.22)
			k.layer=k.structure
		k.text("B" if sign_x>0. else "C",Vector3(left,2.68,.017),.209,PEARL,.481)
		k.box(Vector3(right,2.71,.0),Vector3(1.442,.148,.063),BLACK,F.RUBBER)
		k.face(Vector3(right,2.713,.038),X*1.36,Y*.078,PEARL,F.LIT)
		k.halo(Vector3(right,2.713,.081),PEARL,.74)
		for sx:float in [-1.,1.]:
			k.box(Vector3(sx*(w*.5-.129),h*.5,-.029),Vector3(.258,h,.122),TERRA,F.ENAMEL,.021)
			k.face(Vector3(sx*(w*.5-.129),1.193,.034),X*.152,Y*1.734,STONE,F.CAUTION)
		for i in 3:
			var x:float=w*(i-1)*.333
			k.face(Vector3(x,4.25,-.012),X*(w*.318),Y*1.376,ARCHIVE,F.TILE)
			k.box(Vector3(x,4.21,-.022),Vector3(w*.318,.062,.122),CLAY,F.STEEL)
		k.pop()
	for sx:float in [-1.,1.]:
		k.face(Vector3(sx*w*.5,h*.5,0.),-Z*d*sx,Y*h,TERRA,F.ENAMEL)
		k.face(Vector3(sx*(w*.5+.005),1.149,.0),-Z*.53*sx,Y*1.83,CLAY,F.CAUTION)

func _void_edge(w:float,d:float)->void:
	# The plinth turns down into the aperture in the floor mesh. A sealed
	# perimeter protects a deep service pit. No bridge exists at this level.
	for axis in 4:
		var angle:=axis*PI*.5
		var span:=d if axis%2 else w
		var depth:=w if axis%2 else d
		k.push(Z.rotated(Y,angle)*(depth*.5),angle)
		k.box(Vector3(.0,.414,-.076),Vector3(span,.816,.148),ASH,F.INOX)
		k.box(Vector3(.0,.147,-.081),Vector3(span,.291,.169),SLATE,F.ENAMEL)
		k.face(Vector3(.0,.548,.0),X*(span-.088),Y*.474,ARCHIVE,F.TILE)
		k.face(Vector3(.0,.211,.009),X*(span-.113),Y*.049,GLOW,F.LIT)
		k.box(Vector3(.0,.811,-.071),Vector3(span,.056,.174),WASH,F.INOX,.011)
		k.box(Vector3(.0,1.058,-.078),Vector3(span,.141,.162),JADE,F.GLASS)
		k.tube(Vector3(-span*.5,1.104,-.067),Vector3(span*.5,1.104,-.067),.038,SILVER,8,F.INOX)
		var bays:=roundi(span/1.42)
		for i in bays+1:
			var x:float=(float(i)/bays-.5)*(span-.113)
			k.box(Vector3(x,.721,-.072),Vector3(.079,.773,.158),STEEL,F.INOX)
			k.face(Vector3(x,.638,.012),X*.057,Y*.244,SILVER,F.INOX)
			k.layer=k.fine
			for y in [.295,.743]:_circle(Vector3(x,y,.012),.013,SILVER,F.INOX,6)
			k.layer=k.structure
		# Recessed levels expose only the major structural bands. Warm
		# reading windows below are an aid to judging the actual depth.
		k.layer=k.background
		k.face(Vector3(.0,-8.,-.013),-X*span,Y*16.,SLATE,F.CAST)
		for level in 3:
			var y:float=-4.22-level*4.12
			k.box(Vector3(.0,y,-.171),Vector3(span,.284,.603),STONE,F.CAST)
			k.face(Vector3(.0,y+.47,-.34),-X*span,Y*.14,GLOW if level%2 else COOLED,F.LIT)
			for i in bays:
				var x:float=(float(i+.5)/bays-.5)*span
				k.face(Vector3(x,y+1.781,-.17),-X*(span/bays-.104),Y*2.393,JADE if i%3 else BLACK,F.GLASS)
				k.face(Vector3(x,y+1.741,-.261),-X*.038,Y*2.34,STEEL)
				k.face(Vector3(x,y+2.791,-.199),-X*(span/bays-.208),Y*.038,PEARL,F.LIT)
		k.pop()
		k.layer=k.structure
	k.push(Vector3(.0,-.23,.0))
	for sign_x:float in [-1.,1.]:
		k.push(Vector3(sign_x*2.66,.0,.0),.0 if sign_x<0. else PI)
		var p:=Vector3(.0,.0,-4.)
		for i in 23:
			var at:=p+Vector3(.0,-.176*i,.358*i)
			k.box(at,Vector3(1.682,.147,.384),STEEL,F.GRILLE)
			k.box(at+Vector3(.0,.066,.157),Vector3(1.692,.032,.046),CLAY,F.INOX)
			if i%4==0 or i==22:
				k.box(at+Vector3(-.781,.441,.0),Vector3(.039,.889,.04),STEEL)
				k.face(at+Vector3(.35,.075,.063),X*.397,-Z*.047,GLOW,F.LIT)
		k.beam(p+Vector3(-.781,.854,.0),p+Vector3(-.781,-3.001,7.88),.058,.063,TRIM,F.INOX)
		for x in [-.64,.64]:k.beam(p+Vector3(x,-.108,.0),p+Vector3(x,-3.973,7.88),.122,.181,ASH,F.CAST)
		# The flights serve the maintenance landings below the sealed rim.
		for end:float in [-1.,1.]:
			var y:=.0 if end<.0 else -3.874
			var z:float=-5.358 if end<.0 else 5.231
			k.push(Vector3(.0,y,z))
			k.box(Vector3(.0,-.037,.0),Vector3(1.971,.223,2.491),SLATE,F.GRILLE)
			k.box(Vector3(.0,-.188,end*.762),Vector3(2.048,.241,.18),ASH,F.CAST)
			k.box(Vector3(.696,-.207,.0),Vector3(.117,.327,2.42),BLACK,F.INOX)
			k.face(Vector3(.0,.079,-end*.856),X*1.743,-Z*.133,CLAY,F.CAUTION)
			k.box(Vector3(-.814,.501,end*.926),Vector3(.059,.859,.051),STEEL)
			k.box(Vector3(-.814,.883,-end*.13),Vector3(.071,.077,2.287),TRIM,F.INOX)
			k.layer=k.fine
			for x:float in [-.758,.758]:
				k.beam(Vector3(x,-.162,.079),Vector3(x,-1.09,end*1.261),.126,.116,STEEL)
			k.layer=k.structure
			k.pop()
		k.pop()
	k.pop()
	k.layer=k.background
	k.face(Vector3(.0,-13.1,.0),X*w,-Z*d,BLACK,F.RUBBER)
	k.layer=k.structure
	_lens()

func _lens()->void:
	# A suspended sculpture of three graduated metal lenses.
	# Their compound parallax frames the far fire door from both galleries.
	var center:=Vector3(.0,4.27,.0)
	for i in 3:
		var yaw:=.18+i*1.099
		var r:=2.07-.47*i
		var face:=Basis.from_euler(Vector3(-.132*i,yaw,.28*i))
		k.orient(center,face)
		var hue:String=[GILT,SILVER,TERRA][i]
		for sign_z:float in [-1.,1.]:
			k.push(Vector3(.0,.0,sign_z*.053),.0 if sign_z>0. else PI)
			k.ring(Vector3.ZERO,r-.083,r,hue,48,F.INOX)
			k.ring(Vector3(.0,.0,.002),r-.099,r-.084,GLOW,48,F.LIT)
			k.pop()
		k.tube(Vector3(.0,.0,-.053),Vector3(.0,.0,.053),r,hue,48,F.INOX,false)
		for j in 24:
			var arm:=X.rotated(Z,j*TAU/24.)
			var point:=arm*(r-.116)
			var long_mark:=j%6==0
			k.face(point+Z*.036,arm*(.171 if long_mark else .078),arm.rotated(Z,PI*.5)*.024,STONE,F.INOX)
		if i>0:
			for sign_y:float in [-1.,1.]:
				var hinge:=Y*(r-.056)*sign_y
				k.tube(hinge,face.inverse()*hinge,.036,SILVER,7,F.INOX)
				k.tube(hinge-Z*.113,hinge+Z*.113,.086,TRIM,10,F.INOX)
		k.pop()
	for x in [-.07,.07]:
		k.tube(Vector3(x,6.25,.0),Vector3(x,11.92,.0),.019,STEEL,5,F.INOX)
	k.box(Vector3(.0,11.964,.0),Vector3(.762,.227,3.391),SLATE,F.INOX)
	for z:float in [-1.24,1.45]:
		k.box(Vector3(.0,12.197,z),Vector3(.483,.479,.27),STEEL,F.INOX)
	k.box(Vector3(.0,6.319,.0),Vector3(.331,.168,.175),TRIM,F.INOX)
	k.tube(center-Y*2.017,center+Y*2.017,.031,TRIM,6,F.INOX)
	k.tube(center-Y*.62,center+Y*.62,.093,TERRA,12,F.INOX)
	for sign_y:float in [-1.,1.]:
		k.tube(center+Y*.09*sign_y,center+Y*.51*sign_y,.36,GILT,24,F.INOX,true,.073)
	k.halo(center,GLOW,.68)

func _envelope()->void:
	# The stepped wings are higher than the lobby on one side and lower by
	# the fire shutters on the other. Faster combat moves through open space
	# beneath them. Each landing is recessed behind its own fascia.
	for sign_x:float in [-1.,1.]:
		k.push(Vector3(12.902*sign_x,.0,-16.331),-PI*.5*sign_x)
		_sidewall(sign_x)
		k.pop()
	_endwall(false)
	_endwall(true)
	_canopy()
	_ledges()

func _sidewall(side:float)->void:
	# Local +Z looks into the room, local X points north on the left wall.
	var w:=51.46
	k.layer=k.background
	# Fuse cabinets and white grille under the sky-lit offices.
	var count:=16
	var size:=w/count
	if side<.0:
		Bay.reveal(k,w,-.2,13.9,-.023,Rect2(-2.*size,.888,5.*size,2.528),PANEL,F.CAST)
		_archive_annex(size)
	else:k.box(Vector3(.0,6.85,-.367),Vector3(w,14.1,.31),PANEL,F.CAST)
	for i in count:
		var x:=size*(i+.5)-w*.5
		var z:float=(k.frame*(X*x)).z
		var port:bool=false
		for j in 2:
			var id:=2*j+int(side>0.)
			if absf(PORTS[id]-z)<size*.5+1.41:port=true
		k.push(Vector3(x,.0,.0))
		var wing:=i+(3 if side<.0 else 0)
		var plinth:=ASH if wing%4 else TERRA
		var annex:=side<.0 and i>=6 and i<=10
		if annex:
			k.face(Y*4.419,X*(size-.036),Y*2.002,CLAY,F.CAST)
			k.face(Vector3(.0,3.674,.042),X*(size-.019),Y*.417,WOOD,F.RIB)
			k.face(Vector3(.0,3.49,.048),X*(size-.047),Y*.061,GILT,F.FAIR)
		else:
			k.face(Y*2.71,X*(size-.036),Y*5.42,CLAY if not port else STEEL,F.CAST)
			k.face(Vector3(.0,2.914,.004),X*(size-.012),Y*.147,TERRA,F.PAINT)
		k.face(Vector3(.0,.431,.009),X*(size-.012),Y*.857,plinth,F.TILE)
		if not port and not annex:
			if wing%4==1:
				_notice_case(size,wing)
			else:
				k.face(Vector3(.0,1.904,.024),X*(size-.239),Y*1.851,SPINE,F.RIB)
				for sign_x:float in [-1.,1.]:
					var p:=Vector3(sign_x*.739,1.892,.032)
					var lamp:=wing%7 in [1,2] and sign_x>0.
					k.face(p,X*1.427,Y*1.693,JADE if not lamp else PANEL,F.GLASS)
					k.face(p-Y*.493+Z*.006,X*1.419,Y*.096,CLAY,F.PAINT)
					if lamp:k.face(p+Y*.728+Z*.008,X*.984,Y*.061,PEARL,F.LIT)
			k.face(Vector3(.0,3.466,.013),X*(size-.261),Y*.659,SLATE,F.GRILLE)
			k.box(Vector3(-size*.5,2.65,.045),Vector3(.086,5.3,.176),ASH,F.INOX)
			k.box(Vector3(.0,.142,.118),Vector3(size-.024,.174,.211),SILVER,F.INOX)
			k.face(Vector3(.0,.246,.117),X*(size-.094),Y*.035,PEARL if wing%3==1 else STEEL,F.LIT if wing%3==1 else F.INOX)
			if wing%3==0:
				var strip:=Vector3(-size*.41,2.01,.123)
				k.box(strip,Vector3(.155,1.466,.167),BLACK,F.INOX,.018)
				k.face(strip+Z*.089,X*.062,Y*1.31,GLOW,F.LIT)
				k.halo(strip+Z*.165,GLOW,.631)
		k.face(Vector3(.0,4.386,.019),X*(size-.033),Y*1.006,ARCHIVE,F.RIB)
		k.box(Vector3(.0,4.849,.113),Vector3(size-.012,.068,.233),CLERK,F.INOX)
		if z< -6.6 and z> -30.3:
			for level in 2:_office_bank(size,wing,level)
		k.pop()
	k.layer=k.structure

func _notice_case(width:float,id:int)->void:
	var w:=width*.7
	k.push(Vector3(.0,1.862,.063))
	k.box(Vector3.ZERO,Vector3(w+.096,1.517,.084),STEEL,F.INOX,.021)
	k.face(Z*.047,X*w,Y*1.443,BLACK,F.RIB)
	var cols:=4
	for i in cols:
		var x:float=w*(i*.25-.379)
		for j in 2:
			var t:=id+j+i*2
			if t%9==0:continue
			var p:=Vector3(x,j*.654-.324,.054+.002*float(t%3))
			k.orient(p,Basis(Z,((t%5)-2)*.032))
			k.face(Vector3.ZERO,X*.45,Y*.555,WASH if i!=1 else CLAY,F.ENAMEL)
			k.face(Vector3(-.114,.182,.003),X*.134,Y*.048,RED if t%2==0 else STEEL)
			k.layer=k.fine
			for line in 6:
				k.face(Vector3(-.018,.084-line*.048,.006),X*(.311-.023*((line+t)%4)),Y*.013,SLATE)
			k.layer=k.background
			k.pop()
	k.box(Vector3(.0,.71,.018),Vector3(w+.094,.119,.11),SLATE)
	k.face(Vector3(.0,.649,.089),X*(w-.071),Y*.041,GLOW,F.LIT)
	k.pop()

func _office_bank(w:float,n:int,level:int)->void:
	var origin:=Vector3(.0,5.546+3.708*level,.0)
	k.push(origin)
	k.box(Y*.112,Vector3(w,.223,.213),ASH,F.CAST)
	var light:=((n+level*3)%6) in [0,1,2,5]
	var glow:=GLOW if (level+n)%4 else COOLED
	k.face(Vector3(.0,1.781,.0),X*w,Y*3.222,"747671" if light else "303b38",F.GLASS)
	k.box(Vector3(-w*.5,1.763,.087),Vector3(.193,3.513,.221),STEEL,F.ENAMEL)
	if light:
		k.face(Vector3(.0,2.891,.046),X*(w-.81),Y*.107,glow,F.LIT)
		k.face(Vector3(.0,2.758,.048),X*(w-.81),Y*.029,CLERK)
		k.face(Vector3(.0,.529,.055),X*(w-.282),Y*.302,ARCHIVE,F.RIB)
		var x:float=.488 if n%3 else -.536
		k.layer=k.fine
		k.box(Vector3(x,1.01,.058),Vector3(1.196,.109,.174),SPINE)
		k.face(Vector3(x,1.318,.131),X*.589,Y*.381,SLATE,F.GRILLE)
		k.face(Vector3(x,1.311,.134),X*.471,Y*.221,"6f9281",F.LIT)
		k.face(Vector3(x,1.092,.124),X*.043,Y*.131,SILVER)
		k.layer=k.background
		if n%4!=2:
			var h:=.408+(n%3)*.327
			k.box(Vector3(-w*.241,3.3-.5*h,.087),Vector3(w*.45,h,.061),CLERK,F.ROLLER)
	else:
		k.face(Vector3(.0,1.34,.052),X*(w-.351),Y*2.02,SLATE,F.ROLLER)
	k.face(Vector3(.0,.388,.174),X*(w-.133),Y*.127,WOOD if n%2 else TRIM,F.ENAMEL)
	k.face(Vector3(.0,1.793,.173),X*.041,Y*3.194,ASH,F.INOX)
	k.face(Vector3(.0,3.379,.037),X*w,Y*.127,STEEL,F.GRILLE)
	k.pop()

func _emergency_reel()->void:
	# Recessed emergency hose with winding grooves, pressure dial and
	# breakable seal. No hazard paint floating over a playable surface.
	k.box(Vector3(.0,1.457,-.033),Vector3(1.298,2.257,.163),TERRA,F.ENAMEL,.042)
	k.face(Vector3(.0,1.493,.054),X*1.113,Y*1.797,ASH,F.GRILLE)
	k.face(Vector3(.0,2.239,.061),X*1.084,Y*.182,RED,F.ENAMEL)
	k.face(Vector3(.0,2.239,.064),X*.653,Y*.027,CLAY,F.PAINT)
	var pivot:=Y*1.561+Z*.069
	_circle(pivot,.464,RED,F.ENAMEL,28)
	k.ring(pivot+Z*.008,.147,.387,CLERK,28,F.RUBBER)
	_circle(pivot+Z*.012,.094,SPINE,F.INOX)
	k.box(Vector3(-.013,.841,.101),Vector3(.933,.109,.094),STEEL,F.INOX)
	k.box(Vector3(.348,1.011,.089),Vector3(.105,.361,.079),IRON_COLOR,F.INOX)
	k.face(Vector3(.0,.472,.054),X*1.087,Y*.129,RED,F.ENAMEL)
	k.layer=k.fine
	for j in 5:k.ring(pivot+Z*.018,.156+j*.047,.168+j*.047,ASH,32,F.GRILLE)
	for j in 4:
		var axis:=X.rotated(Z,PI*.5*j+.607)
		k.face(pivot+axis*.273+Z*.021,axis*.322,Y.rotated(Z,PI*.5*j+.607)*.044,TERRA,F.ENAMEL)
	k.tube(pivot+Z*.034,pivot+Z*.071,.054,STEEL,8,F.INOX)
	k.tube(Vector3(-.39,.841,.119),Vector3(-.123,.841,.119),.089,SLATE,8,F.RUBBER,true,.058)
	k.tube(Vector3(.291,.841,.119),Vector3(.449,.841,.119),.092,TRIM,8,F.INOX)
	var dial:=Vector3(-.294,.962,.152)
	_circle(dial,.096,SPINE,F.RUBBER)
	_circle(dial+Z*.009,.079,STONE)
	k.beam(dial+Z*.014,dial+Vector3(.053,.044,.014),.011,.013,TERRA)
	for sign_x:float in [-1.,1.]:
		for y:float in [.527,2.405]:
			_circle(Vector3(sign_x*.582,y,.053),.027,SILVER,F.INOX,8)
	k.box(Vector3(.529,1.187,.099),Vector3(.073,.422,.089),STEEL,F.INOX,.015)
	k.box(Vector3(.529,1.102,.146),Vector3(.117,.107,.014),RED,F.ENAMEL)
	k.layer=k.background

func _endwall(intake:bool)->void:
	var z:=9.303 if intake else -42.035
	var center:=0. if intake else WARDEN_MARK.x
	k.layer=k.background
	k.push(Vector3(.0,.0,z),PI if intake else .0)
	if intake and k.arrival==9:
		k.entry_wall(26.52,13.5,IRON_COLOR,1.73,3.58)
		k.pop()
		k.layer=k.structure
		return
	k.box(Vector3(.0,6.644,-.207),Vector3(26.52,13.723,.352),IRON_COLOR,F.CAST)
	k.box(Vector3(.0,2.683,-.061),Vector3(26.129,5.473,.134),TERRA if intake else WASH,F.ENAMEL)
	for i in 13:
		var x:=1.981*(i-6)
		var accent:=ASH if intake else ARCHIVE
		k.face(Vector3(x,2.536,.017),X*1.927,Y*5.016,accent if i%4 else STEEL,F.RIB)
		k.box(Vector3(x-.99,2.633,.039),Vector3(.068,5.271,.121),SILVER,F.INOX)
		k.face(Vector3(x,1.136,.027),X*1.86,Y*.076,STONE,F.PAINT)
		if (i==10 and not intake) or (i==3 and intake):
			k.push(X*x+Z*.137)
			_emergency_reel()
			k.pop()
		elif absf(x-center)>3.74:
			k.box(Vector3(x,1.613,.069),Vector3(1.729,2.812,.093),CLAY if i%3 else STEEL,F.ENAMEL)
			k.face(Vector3(x,1.94,.121),X*1.49,Y*1.541,JADE,F.GLASS)
			k.face(Vector3(x,1.39,.124),X*1.49,Y*.102,TERRA,F.ENAMEL)
			k.face(Vector3(x,2.813,.122),X*1.52,Y*.078,COOLED if i%2 else STEEL,F.LIT if i%2 else F.INOX)
			k.face(Vector3(x,.798,.123),X*1.227,Y*.428,SPINE,F.GRILLE)
	k.face(Vector3(.0,3.694,.113),X*25.811,Y*.813,TERRA if not intake else ARCHIVE,F.PAINT)
	k.push(X*center)
	k.push(Y*.248)
	k.box(Vector3(.0,3.738,.172),Vector3(6.173,.787,.108),BLACK,F.ENAMEL)
	if intake:
		k.text("F2",Vector3(.0,3.735,.234),.492,COOLED,1.365,.0,true)
	else:
		# The amber iris is the same device stamped on the restricted
		# folders. The gate carries its own bay number on the shutter.
		k.face(Vector3(.0,3.731,.229),X*2.362,Y*.611,JADE,F.ENAMEL)
		k.text("密室前厅",Vector3(.0,3.735,.234),.341,CLAY,1.847,.0,true)
	for j in 3:
		k.box(Vector3(1.51+j*.212,3.735,.226),Vector3(.126,.326,.027),TRIM,F.INOX)
	_shutter_mark(Vector3(-1.747,3.74,.235),.291,GILT)
	k.pop()
	for sx:float in [-1.,1.]:
		var x:=sx*2.569
		k.box(Vector3(x,1.57,.071),Vector3(.367,3.21,.174),BLACK,F.ENAMEL,.022)
		k.face(Vector3(x,1.882,.165),X*.171,Y*1.923,GLOW,F.LIT)
		k.halo(Vector3(x,2.04,.325),GLOW,1.183)
	k.face(Vector3(.0,4.479,.047),X*5.73,Y*.083,GLOW,F.LIT)
	if intake:
		k.face(Vector3(.0,1.557,.052),X*4.199,Y*3.022,SPINE,F.ENAMEL)
		for sx:float in [-1.,1.]:
			k.box(Vector3(sx*.959,1.577,.121),Vector3(1.897,2.815,.073),STEEL,F.ROLLER)
			k.face(Vector3(sx*.959,1.57,.165),X*1.715,Y*.833,JADE,F.GLASS)
			k.face(Vector3(sx*.959,.781,.165),X*1.706,Y*.043,STONE,F.LIT)
	k.pop()
	k.pop()
	k.layer=k.structure

func _canopy()->void:
	# The upper space is visible between two deeply projecting ceilings.
	# Use a soft-light batch for the roof panels to preserve sun strips.
	k.layer=k.background
	k.face(Vector3(.0,ROOF,-16.412),X*26.19,Z*51.69,SPINE,F.TILE)
	for side in 2:
		var z:float=-.04 if side==0 else -35.808
		var d:float=19.101 if side==0 else 12.98
		k.box(Vector3(.0,5.635,z),Vector3(26.12,.455,d),SLATE,F.TILE)
		for i in 9:
			var x:=2.856*(i-4)
			k.face(Vector3(x,5.393,z),X*2.771,Z*(d-.123),ARCHIVE if i%3 else ASH,F.GRILLE)
			k.box(Vector3(x-1.404,5.164,z),Vector3(.109,.457,d-.068),STEEL,F.STEEL)
		for i in (5 if side==0 else 3):
			var beam_z:=z+d*(.398 if side==0 else .322)-i*3.909
			k.box(Vector3(.0,5.074,beam_z),Vector3(25.811,.361,.191),ASH,F.INOX)
		var edge:=z+(-.5 if side==0 else .5)*d
		k.push(Vector3(.0,.0,edge),PI if side==0 else .0)
		if side==1:
			Bay.reveal(k,25.84,5.576,13.148,-.103,Rect2(-9.025,5.893,18.05,3.158),PANEL,F.CAST)
			_reading_gallery()
		else:k.face(Vector3(.0,9.362,-.316),X*25.84,Y*7.572,PANEL,F.CAST)
		k.box(Vector3(.0,5.571,.016),Vector3(25.73,.433,.276),WOOD,F.ENAMEL)
		for j in 7:
			k.push(X*(j-3)*3.61)
			if side==0 or j in [0,6]:_office_bank(3.621,j+side,0)
			_office_bank(3.621,j+side,1)
			k.pop()
		k.pop()
	k.layer=k.structure
	# The inspection gantries act as light baffles above the art piece.
	for j in 8:
		var z:=-9.91-j*2.69
		k.box(Vector3(.0,12.694,z),Vector3(25.968,.51,.146),SLATE,F.STEEL)
		k.box(Vector3(.0,12.426,z),Vector3(25.968,.063,.259),IRON_COLOR,F.INOX)
		if j>0:
			k.layer=k.background
			for sx:float in [-1.,1.]:
				var x:=sx*3.72
				k.face(Vector3(x,12.993,z+1.338),X*6.97,Z*2.319,CLAY,F.TILE)
				k.face(Vector3(x,12.974,z+1.338),X*6.481,Z*2.085,PEARL,F.LIT)
			k.layer=k.structure

func _ledges()->void:
	for level in 2:
		var y:float=5.431+3.726*level
		for side in 4:
			var yaw:=PI*.5*side
			var w:=17.425 if side%2 else 21.764
			var depth:=11.662 if side%2 else 9.184
			if side==3:depth=11.24
			k.push(Vector3(.0,y,-19.46)-Z.rotated(Y,yaw)*depth,yaw)
			var span:=2.505 if side%2 else 1.577
			k.box(Vector3(.0,.031,span*.169),Vector3(w,.332,span),ARCHIVE,F.CAST)
			k.box(Vector3(.0,.193,span*.685),Vector3(w,.419,.127),WOOD,F.ENAMEL)
			k.face(Vector3(.0,-.008,span*.714),X*(w-.17),Y*.047,GLOW if not level else PEARL,F.LIT)
			var count:=roundi(w/1.53)
			# The rope attachment is centred in the fourth bay from the
			# east. Its lowered guard clears both the sight and the rope.
			var rappelling:=level==0 and side==0
			var gap:=count-4
			for j in count:
				var x:=w*((j+.5)/count-.5)
				var zz:=span*.646
				var stanchion:=Vector3(x-w/count*.5,.668,zz)
				k.face(stanchion+Z*.036,X*.058,Y*.978,SLATE,F.INOX)
				for sx:float in [-1.,1.]:
					k.face(stanchion+X*sx*.029,-Z*sx*.072,Y*.978,SLATE,F.INOX)
				if rappelling and j==gap:
					k.face(Vector3(x,.234,span*.731),X*(w/count-.134),Y*.161,"aa9572",F.CAUTION)
					k.box(Vector3(x,.44,zz),Vector3(w/count,.085,.101),TRIM,F.INOX)
					continue
				k.face(Vector3(x,.632,zz),X*(w/count-.091),Y*.424,JADE if (j+level)%5 else STEEL,F.GLASS)
				k.face(Vector3(x,1.071,zz),X*(w/count-.091),Y*.068,CLAY,F.INOX)
			if rappelling:
				var a:=w*gap/count
				var b:=w*(count-gap-1)/count
				k.box(Vector3((a-w)*.5,1.161,span*.646),Vector3(a,.077,.099),SILVER,F.INOX)
				k.box(Vector3((w-b)*.5,1.161,span*.646),Vector3(b,.077,.099),SILVER,F.INOX)
			else:k.box(Vector3(.0,1.161,span*.646),Vector3(w,.077,.099),SILVER,F.INOX)
			k.pop()
	k.layer=k.structure

func _inlay()->void:
	# A continuous double-radius wayfinding line. The wider line breaks
	# at the centre of each open aisle rather than crossing combat cover.
	k.layer=k.background
	for sx:float in [-1.,1.]:
		var x:=.35+sx*4.782
		var color:=TERRA if sx<0. else JADE
		k.face(Vector3(x,.008,-19.43),X*.105,-Z*14.2,color,F.PAINT)
		k.face(Vector3(x+sx*.103,.009,-19.43),X*.034,-Z*14.2,CLERK,F.INOX)
		for j in 11:
			var z:=-12.8-j*1.283
			k.face(Vector3(x+sx*.398,.008,z),X*.128,-Z*.027,STONE,F.PAINT)
		k.face(Vector3(.35,.009,-19.43+sx*7.051),X*9.503,-Z*.074,ASH,F.ENAMEL)
	for sign_x:float in [-1.,1.]:
		k.face(Vector3(sign_x*11.89,.011,-16.32),X*.173,-Z*51.2,SLATE,F.GRILLE)
		k.face(Vector3(sign_x*11.663,.011,-16.32),X*.054,-Z*51.2,STEEL,F.INOX)
		k.face(Vector3(sign_x*2.478,.007,-3.93),X*.054,-Z*15.98,JADE,F.INOX)
	for i in PORTS.size():
		var z:float=PORTS[i]
		var x:float=-11.34 if i%2==0 else 11.34
		k.face(Vector3(x,.008,z),X*1.02,-Z*2.484,CLAY,F.CAUTION)
	k.push(Vector3(WARDEN_MARK.x,.0,-39.893))
	for sign_x:float in [-1.,1.]:
		k.face(Vector3(1.955*sign_x,.011,.0),X*.084,-Z*3.124,TERRA,F.ENAMEL)
		k.face(Vector3(1.742*sign_x,.009,.71),X*.284,-Z*.037,STONE,F.PAINT)
	k.face(Vector3(.0,.011,1.573),X*3.984,-Z*.084,TERRA,F.ENAMEL)
	k.face(Vector3(.0,.01,-1.),X*3.762,-Z*.603,ASH,F.GRILLE)
	k.pop()
	k.layer=k.structure

func _worklights()->void:
	# Hanging library task lights in the lobby, thin brass and opal glass
	# in the observation gallery. Every emitter has a physical fitting.
	for z:float in [2.32,-3.49,-8.131,-32.22,-37.753]:
		for sx:float in [-1.,1.]:
			var x:=sx*(3.39 if z> -20. else 5.3)
			var tint:=COOLED if z> -4.12 else GLOW
			k.push(Vector3(x,4.061,z))
			for i in [-1.,1.]:k.box(Vector3(i*1.105,.714,.0),Vector3(.046,1.359,.046),BLACK)
			k.box(Y*.103,Vector3(2.962,.178,.504),ASH,F.ENAMEL,.022)
			k.face(Vector3(.0,.014,.0),X*2.821,Z*.403,tint,F.LIT)
			k.face(Vector3(.0,.083,.257),X*2.806,Y*.051,tint,F.LIT)
			k.halo(Vector3(.0,-.027,.0),tint,.963)
			k.pop()
	# A separate destination plate hangs below each lamp. The view
	# from the entrance to the sculpture remains open between them.
	for sx:float in [-1.,1.]:
		k.push(Vector3(sx*3.39,3.541,-8.131))
		k.box(Vector3.ZERO,Vector3(2.484,.651,.147),BLACK,F.ENAMEL,.035)
		for j in [-1.,1.]:
			k.box(Vector3(j*.893,.431,.0),Vector3(.189,.317,.076),SILVER,F.INOX)
		for sz:float in [-1.,1.]:
			k.push(Z*sz*.08,.0 if sz>0. else PI)
			var dir:=sx*sz
			var plate:=Vector3(-dir*.756,.0,.0)
			k.face(plate,X*.765,Y*.598,TERRA if sx<.0 else JADE,F.ENAMEL)
			k.text("B" if sx<.0 else "C",plate+Z*.004,.327,PEARL,.445,.0,true)
			k.face(Vector3(.372*dir,.0,.0),X*1.11,Y*.042,CLERK,F.LIT)
			var tip:=Vector3(.913*dir,.0,.003)
			for above in [-1.,1.]:
				k.beam(tip,tip-X*.239*dir+Y*.205*above,.037,.042,CLERK,F.LIT)
			k.pop()
		k.pop()
	# Deep crossbeams support the two tall banners overlooking the atrium.
	for sx:float in [-1.,1.]:
		var x:=sx*6.753
		var z0:float=-25.629 if sx<.0 else -14.26
		k.push(Vector3(x,6.79,z0))
		k.tube(Vector3(-1.272,2.188,.0),Vector3(1.272,2.188,.0),.059,STEEL,8,F.INOX)
		var anchor_x:=sx*(3.48 if sx>0. else 3.902)
		k.box(Vector3(anchor_x*.5,2.188,.0),Vector3(absf(anchor_x),.116,.138),SLATE,F.INOX)
		k.beam(Vector3(anchor_x,2.527,.0),Vector3(anchor_x*.614,2.168,.0),.095,.105,STEEL)
		for j in [-1.,1.]:
			k.box(Vector3(.915*j,2.124,.0),Vector3(.19,.212,.13),TRIM,F.INOX)
		for side in [-1.,1.]:
			k.push(Z*side*.011,PI if side<0. else .0)
			k.face(Vector3.ZERO,X*2.292,Y*4.24,TERRA if sx<0. else JADE,F.ENAMEL)
			k.face(Vector3(.0,-1.821,.006),X*2.292,Y*.101,CLAY,F.ENAMEL)
			k.text("B" if sx<0 else "C",Vector3(.0,-.768,.008),1.064,STONE,1.323)
			_shutter_mark(Vector3(.0,.724,.009),.702,GILT)
			k.pop()
		k.pop()
	k.layer=k.structure

# Five bays of the west service lane look into a records annex. The
# compact shelves are parked on different rails, so the reading lamps
# at the back come into view one by one as the player moves north.
func _archive_annex(pitch:float)->void:
	var w:=pitch*5.
	var h:=2.528
	k.push(Vector3(pitch*.5,.888,.021))
	Bay.interior(k,w,h,6.148,"837a6e",ARCHIVE)
	Bay.sash(k,w,h,10,WOOD,JADE)
	for j in 5:
		var x:=pitch*(j-2.)
		k.face(Vector3(x,1.254,-6.13),X*(pitch-.191),Y*2.227,"b4a991" if j%3!=1 else "8a907f",F.LIT)
		k.face(Vector3(x,1.977,-6.117),X*(pitch-.192),Y*.137,SLATE,F.ENAMEL)
		k.face(Vector3(x,1.287,-6.108),X*.104,Y*2.216,SLATE,F.ENAMEL)
		Bay.strip(k,Vector3(x,h-.128,-2.263),pitch*.711,"dbd1ba")
		k.push(Vector3(x+(.595 if j%2 else -.75),.0,-2.94-(j%3)*.548))
		k.box(Y*1.024,Vector3(1.183,2.056,3.281),WOOD if j%2 else ARCHIVE,F.ENAMEL)
		k.face(Y*1.123+Z*1.644,X*1.04,Y*1.693,SPINE,F.RIB)
		k.face(Y*1.698+Z*1.659,X*.673,Y*.217,CLAY,F.FAIR)
		k.face(Y*1.47+Z*1.659,X*.681,Y*.062,TERRA)
		k.layer=k.fine
		for s:float in [-1.,1.]:
			k.push(X*.598*s,PI*.5*s)
			k.face(Y*1.078,X*3.138,Y*1.796,BLACK,F.RUBBER)
			for level in 4:
				var y:=.226+.433*level
				k.face(Y*y+Z*.005,X*3.171,Y*.038,SILVER,F.INOX)
				for m in 6:
					var i:=level*7+m*3+j
					if i%13==4:continue
					var at:=Vector3(.5*(m-2.5),y+.187,.011)
					k.face(at,X*.463,Y*.304,FILE_COLORS[i%8],F.FAIR)
					if i%3==0:k.face(at+Z*.003,X*.166,Y*.062,STONE,F.FAIR)
			k.pop()
		k.layer=k.background
		k.pop()
		if j%2==0:
			var v:=Vector3(x+.793,.636,-1.86)
			k.box(v,Vector3(1.383,.128,.683),WOOD,F.ENAMEL)
			k.box(v-Y*.324,Vector3(.939,.609,.452),ASH)
			k.box(v+Y*.353,Vector3(.072,.621,.068),TRIM,F.INOX)
			k.box(v+Y*.619,Vector3(.634,.163,.297),JADE,F.ENAMEL)
			k.face(v+Y*.556+Z*.151,X*.612,Y*.051,GLOW,F.LIT)
	k.pop()

# Across the well, the first sealed cases have reached intake. The room
# is visible only through the long inside wall of the eastern office.
func _intake_window(w:float)->void:
	var old:=k.layer
	k.layer=k.background
	k.push(Vector3(.0,.862,-.129))
	Bay.interior(k,w,2.679,1.982,"6b796e",SPINE)
	for j in 6:
		var x:=w*((j+.5)/6.-.5)
		k.face(Vector3(x,1.386,-1.969),X*(w/6.-.083),Y*2.193,"898d80" if j%3 else "a7ac98",F.LIT)
		k.face(Vector3(x,1.713,-1.956),X*(w/6.-.084),Y*.111,ASH)
		if j%2==0:
			Bay.strip(k,Vector3(x+.634,2.537,-.951),2.381,"c5d5c8")
		k.box(Vector3(x,.371,-.742),Vector3(w/6.-.015,.735,.986),ARCHIVE,F.ENAMEL)
		k.face(Vector3(x,.536,-.244),X*(w/6.-.188),Y*.263,STEEL,F.GRILLE)
		if j in [1,4]:
			Bay.transit_case(k,Vector3(x,.749,-.768),.127*(j-2),j==1)
		elif j!=3:
			var pos:=Vector3(x-.113,1.303,-.918)
			k.box(pos-Y*.319,Vector3(.073,.528,.097),SLATE)
			k.box(pos,Vector3(1.138,.661,.099),BLACK,F.ENAMEL)
			k.face(pos+Z*.053,X*1.027,Y*.548,"365346",F.SCAN)
			for i in 3:
				k.face(pos+Vector3(-.24,.129-i*.093,.056),X*.324,Y*.028,TURF,F.FAIR)
	k.face(Vector3(.0,.748,-.761),X*w,-Z*1.16,CLAY,F.INOX)
	k.face(Vector3(.0,.712,-.187),X*w,Y*.079,TRIM,F.FAIR)
	k.pop()
	k.layer=old

# Reception overlooks the upper mezzanine. A broad pale return behind the
# right side of the railing keeps a raised sentry distinct from the wood.
func _reading_gallery()->void:
	k.push(Vector3(.0,5.893,-.087))
	var w:=18.05
	Bay.interior(k,w,3.158,4.282,ARCHIVE,SPINE)
	Bay.sash(k,w,3.158,8,TRIM,WOOD)
	for i in 8:
		var x:=w*((i+.5)/8.-.5)
		k.face(Vector3(x,1.566,-4.259),X*2.176,Y*2.938,"b8aa90" if i in [0,1,5,6,7] else "857e72",F.LIT)
		if i%2==0:
			if i==6:
				Bay.strip(k,Vector3(7.834,2.968,-1.048),1.821,"e1d1ac")
				k.face(Vector3(5.811,3.146,-2.351),X*2.735,Z*3.528,"927e65",F.LIT)
			else:Bay.strip(k,Vector3(x+1.126,2.968,-1.048),3.361,"e1d1ac")
		if i==6:continue
		k.box(Vector3(x,.654,-2.853),Vector3(1.944,1.303,1.178),ASH,F.TILE)
		k.face(Vector3(x,1.182,-2.256),X*1.823,Y*.124,GILT,F.FAIR)
		k.face(Vector3(x,.729,-2.251),X*1.736,Y*.638,ARCHIVE,F.RIB)
		k.layer=k.fine
		for j in 4:
			var h:=.454+(j+i)%3*.119
			var p:=Vector3(x-.724+j*.39,1.318+h*.5,-2.713)
			k.box(p,Vector3(.357,h,.616),FILE_COLORS[(i+j)%8],F.ENAMEL)
			k.face(p+Z*.314,X*.17,Y*.061,CLAY,F.FAIR)
		k.layer=k.background
	k.pop()
