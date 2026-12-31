## All dimensions and pivots are in operator space. Each complete accessory,
## including the curved feed belt, fits in a single indexed draw.
extends "res://world/fabric.gd"
const Y:=Vector3.UP
const O:=Vector3.ZERO
const S:=Vector3.ONE
const AXIS:=Vector3(0.,.069,0.)
const CAN:=Vector3(.082,.19,.0)
const STEEL:=2
const CLOTH:=9
const ENAMEL:=12
const RUBBER:=1
const LENS:=4
const SOOT:="12191d"
const BLACK:="242c32"
const GRAY:="434d53"
const EDGE:="859194"
const DUNE:="908769"
const BRONZE:="af7741"
const GOLD:="efbf69"
const BEACON:="ff5732"
const SCARLET:="a43d2b"
const MOSS:="535d40"
const SAGE:="93946a"
const SNOW:="d2ceae"
const CLAY:="867252"
const DARK:="36382c"
const SHADES:=[SAGE,DARK,CLAY,"645d44",MOSS,"b3a378","756c52"]
const SIDES:=[-1.,1.]
var _segments:int
var _bevel:float
var _vertex:=0

func bake_part(key:String,q:int)->ArrayMesh:
	tier=clampi(q,0,3)
	_segments=[7,10,13,16][tier]
	_bevel=.006 if tier>0 else .0
	layer=background
	match key:
		"cloak":_cloak()
		"scope":_scope()
		"machine":_machine()
		"mount":_mount()
		"traverse":
			box(Z*.5,Vector3(.143,.088,1.),GRAY,ENAMEL,_bevel)
			box(Y*.047+Z*.5,Vector3(.085,.022,.92),DUNE,STEEL)
			box(Y*.061+Z*.5,Vector3(.026,.007,.88),DARK)
		"bomb":_bomb()
		"belt":_belt()
		"bandolier":_bandolier()
		"rig":_compact()
		"rocket":_rocket()
		"tube":_launcher()
		"apron":_apron()
		"deck":
			_deck()
			_davit()
		"davit":_davit()
	_joint(0)
	return layer.mesh()

func shade(tint,kind:int=0)->Color:
	var col:=super.shade(tint,kind)
	col.a=kind/16.
	return col

func _joint(id:int)->void:
	for i in range(_vertex,layer.points.size()):layer.uv[i]=Vector2(id,id)
	_vertex=layer.points.size()

# Distance along the negative Z bore is positive.
func _collar(a:float,b:float,r:float,hue:String,finish:=ENAMEL,r2:float=-1.)->void:
	tube(-Z*a,-Z*b,r,hue,_segments,finish,true,r2)

func _grip()->void:
	orient(Vector3(.0,-.026,.018),Basis(X,-.27))
	box(O,Vector3(.032,.122,.049),BLACK,RUBBER,_bevel)
	pop()
	beam(Vector3(.0,-.032,.0),Vector3(.0,-.032,-.06),.011,.009,SOOT)
	beam(Vector3(.0,-.032,-.059),Vector3(.0,.031,-.08),.009,.009,SOOT)
	beam(Vector3(.0,-.009,-.044),Vector3(.0,.038,-.029),.008,.009,EDGE,STEEL)

func _scope()->void:
	_grip()
	# Open thumbhole stock, cheek rest, short magazine and continuous
	# fore-end. The high ocular bell lines up with the dominant eye.
	push(AXIS)
	box(Vector3(.0,-.009,-.064),Vector3(.064,.082,.312),GRAY,ENAMEL,_bevel)
	box(Vector3(.0,.031,-.044),Vector3(.056,.024,.292),BLACK,ENAMEL)
	box(Vector3(.0,-.036,.259),Vector3(.045,.158,.027),BLACK,RUBBER,_bevel)
	box(Vector3(.0,-.003,.171),Vector3(.048,.054,.172),CLAY,CLOTH,_bevel)
	box(Vector3(.0,.024,.167),Vector3(.052,.019,.126),DARK,RUBBER,_bevel)
	beam(Vector3(.0,-.039,.017),Vector3(.0,-.079,.244),.026,.018,DARK)
	box(Vector3(.0,-.079,-.112),Vector3(.051,.073,.081),BLACK,ENAMEL,_bevel)
	box(Vector3(.0,-.118,-.112),Vector3(.058,.011,.084),CLAY)
	box(Vector3(.0,.0,-.349),Vector3(.058,.066,.361),DUNE,ENAMEL,_bevel)
	box(Vector3(.0,-.032,-.354),Vector3(.055,.015,.332),DARK,RUBBER)
	_collar(.523,.788,.016,BLACK,STEEL)
	_collar(.535,.577,.024,DARK)
	_collar(.726,.761,.02,EDGE,STEEL)
	_collar(.758,.789,.029,SOOT)
	_collar(.783,.939,.034,DUNE)
	_collar(.934,.956,.034,BLACK)
	_collar(.956,.96,.027,GRAY,STEEL)
	_collar(.96,.961,.017,SOOT)
	for i in 3:_collar(.802+.014*i,.81+.014*i,.035,DARK)
	for s:float in SIDES:
		for i in (8 if tier>0 else 4):
			var dz:=.035 if tier>0 else .071
			box(Vector3(.029*s,.003,-.229-i*dz),Vector3(.003,.017,dz*.63),DARK,RUBBER)
		var elbow:=Vector3(s*.049,-.045,-.492)
		var shoe:=Vector3(s*.051,-.083,-.678)
		tube(elbow,shoe,.01,BLACK,7,STEEL)
		tube(shoe,shoe-Z*.028,.016,SOOT,7,RUBBER)
		tube(Vector3(.0,-.026,-.494),elbow,.014,GRAY,8,ENAMEL)
		if tier>0:
			for i in 6:
				box(Vector3(s*.033,.0,-.069-.016*i),Vector3(.003,.031,.007),BLACK)
			for i in 2:tube(Vector3(.027*s,.002,.032-.224*i),Vector3(.035*s,.002,.032-.224*i),.006,EDGE,7,STEEL)
	tube(Vector3(.029,.0,.014),Vector3(.074,-.027,.026),.008,EDGE,7,STEEL)
	tube(Vector3(.067,-.024,.024),Vector3(.085,-.036,.031),.012,SOOT,8)
	push(Y*.094)
	_collar(-.086,.217,.021,BLACK)
	_collar(-.114,-.056,.032,GRAY)
	_collar(-.117,-.104,.033,SOOT,RUBBER)
	_collar(.151,.235,.022,GRAY,ENAMEL,.044)
	_collar(.231,.295,.044,DARK)
	_collar(.29,.299,.045,BLACK)
	_collar(.299,.3,.036,"72382b",LENS)
	_collar(.3,.301,.021,BEACON,LENS)
	for at:float in [-.012,.115]:
		_collar(at,at+.017,.027,DUNE,ENAMEL)
		box(Vector3(.0,-.039,-at-.008),Vector3(.042,.046,.025),GRAY,STEEL)
	for v:Vector3 in [Y,X,-X]:
		tube(-Z*.067,-Z*.067+v*.041,.017,SOOT,9,STEEL)
		tube(-Z*.067+v*.038,-Z*.067+v*.049,.019,GRAY,9,ENAMEL)
	pop()
	pop()
	_joint(23)

# Three rows of overlapping cut scrim. Each strip bends around the edge of
# its hood or cape. Short front rows leave the visor and trigger unobstructed.
func _scrim(at:Vector3,rx:float,rz:float,n:int,height:float,front:float)->void:
	for i in n:
		var a:float=(i+rng.randf_range(-.23,.23))*TAU/n
		var axis:=Vector3(cos(a),.0,sin(a))
		var tangent:=axis.cross(Y)
		var span:=lerpf(height,front,smoothstep(.21,.81,-axis.z))*rng.randf_range(.68,1.11)
		var squircle:=pow(pow(absf(axis.x),6.)+pow(absf(axis.z),6.),-1./6.)
		var crown:=at+axis*Vector3(rx,.0,rz)*squircle
		var mid:=crown+axis*.018-Y*span*.28
		var foot:=mid+axis*rng.randf_range(.004,.031)-Y*span*.72+tangent*rng.randf_range(-.031,.032)
		var w:=tangent*rng.randf_range(2.5,4.3)*rx/n
		var tint:String=SHADES[rng.randi_range(0,SHADES.size()-1)]
		var tone:=shade(tint,CLOTH)
		quad(frame*(crown-w),frame*(crown+w),frame*(mid+w),frame*(mid-w),frame.basis*axis,tone)
		quad(frame*(mid-w),frame*(mid+w),frame*(foot+w*.52),frame*(foot-w*.74),frame.basis*axis,tone)
		if tier>0:
			var tip:=foot-Y*span*.18+tangent*.012
			tri(foot-w*.74,foot+w*.52,tip,tint,CLOTH)

func _cloak()->void:
	rng.seed=15115
	var n:=15 if tier==0 else 27
	push(Vector3(.0,.607,-.016))
	# The back of the hood lies on the nape; the brow is cut clear.
	box(Y*.265,Vector3(.415,.104,.392),MOSS,CLOTH,.029)
	box(Y*.307,Vector3(.352,.038,.321),CLAY,CLOTH,.014)
	for i in 4:
		var x:=(i-1.5)*.086
		box(Vector3(x,.326,.0),Vector3(.027,.009,.339),DARK,CLOTH)
		box(Vector3(.0,.331,x),Vector3(.376,.006,.031),MOSS,CLOTH)
	if tier>0:
		for i in 7:
			var spot:=Vector3(.125*cos(3.81*i),.335,.102*sin(i*1.7))
			push(spot,i*2.453)
			box(O,Vector3(.059,.009,.103),SHADES[i],CLOTH,.006)
			pop()
	box(Y*.272,Vector3(.428,.03,.403),DARK,RUBBER,.011)
	_scrim(Y*.304,.203,.182,n,.079,.046)
	_scrim(Y*.25,.207,.192,n,.194,.044)
	if tier>0:_scrim(Y*.19+Z*.077,.194,.127,n,.175,.017)
	for s:float in SIDES:
		box(Vector3(.187*s,.207,-.175),Vector3(.046,.064,.077),DARK,RUBBER,_bevel)
		box(Vector3(.187*s,.207,-.216),Vector3(.023,.023,.008),SCARLET,LENS)
	pop()
	_joint(2)
	# Dense upper shoulder cape is carried by the torso. Two independent
	# shoulder flaps below it follow the sleeves on the raising arm.
	push(Y*.5+Z*.029)
	box(Y*.003,Vector3(.447,.117,.339),MOSS,CLOTH,.036)
	_scrim(Y*.034,.237,.171,n,.151,.096)
	_scrim(-Y*.049+Z*.059,.237,.185,n,.199,.063)
	if tier>0:_scrim(-Y*.17+Z*.173,.212,.099,n,.186,.047)
	pop()
	_joint(1)
	for side in 2:
		var x:float=SIDES[side]*.208
		_scrim(Vector3(x,.526,.0),.117,.119,13,.147,.109)
		_joint(3+6*side)

func _bomb()->void:
	tube(-Y*.061,Y*.039,.046,MOSS,_segments,ENAMEL,true,.05)
	tube(Y*.039,Y*.059,.05,DARK,_segments,ENAMEL,true,.032)
	cylinder(Y*.064,.024,.025,EDGE,9,STEEL)
	cylinder(Y*.027,.051,.015,BEACON,_segments,LENS)
	cylinder(-Y*.044,.048,.009,BLACK,_segments,ENAMEL)
	box(Vector3(.018,.079,.0),Vector3(.073,.012,.021),GRAY,STEEL)
	beam(Vector3(.051,.079,.0),Vector3(.061,-.034,.0),.019,.009,GRAY,STEEL)
	if tier>0:
		ring(Vector3(-.027,.084,.0),.016,.021,EDGE,10,STEEL)
		for i in 8:
			push(O,TAU*i/8.)
			box(Vector3(.0,-.005,.048),Vector3(.01,.063,.006),DARK,RUBBER)
			pop()

func _belt()->void:
	for i in 3:
		orient(Vector3(-.122+.111*i,.285+.068*i,-.192),Basis(Z,.496))
		box(-Z*.003,Vector3(.109,.183,.043),DARK,CLOTH,_bevel)
		push(-Z*.034)
		_bomb()
		pop()
		box(Vector3(.0,-.016,-.08),Vector3(.094,.035,.013),CLAY,CLOTH)
		pop()
	_joint(1)

# Spare pump rounds sit above the chest pouches, and repeat around
# the back. The sling stays on the chest joint, clear of the left hand.
func _bandolier()->void:
	for side:float in SIDES:
		orient(Vector3(.0,.345,.232 if side>0. else -.226),Basis(Z,-.32*side))
		box(O,Vector3(.314,.089,.019),DARK,CLOTH,_bevel)
		for i in 7:
			var x:=(i-3)*.04
			var base:=X*x+Z*.016*side
			var ends:=.043+.005*float(i%2)
			tube(base-Y*ends,base+Y*ends,.016,"883531",6,ENAMEL)
			tube(base+Y*(ends-.012),base+Y*(ends+.002),.017,BRONZE,6,STEEL)
			box(base+Z*.01*side,Vector3(.036,.039,.018),BLACK,RUBBER)
			if tier>0:box(base+Z*.02*side,Vector3(.031,.007,.004),CLAY,CLOTH)
		pop()
	_joint(1)
	for n in 2:
		var at:=Vector3(SIDES[n]*.227,.447,.0)
		box(at,Vector3(.194,.139,.208),"78463e",ENAMEL,.014)
		box(at+Y*.047,Vector3(.199,.021,.211),DUNE,CLOTH,_bevel)
		_joint(3+6*n)

# A narrow harness, four stick magazines and a compact utility pack.
# One mesh follows the same palette and joint table at all settings.
func _compact()->void:
	for side:float in SIDES:
		var x:=side*.122
		box(Vector3(x,.418,-.189),Vector3(.051,.21,.017),"465a57",CLOTH,_bevel)
		box(Vector3(x,.452,-.201),Vector3(.048,.044,.017),BLACK,RUBBER,_bevel)
		box(Vector3(x,.45,-.211),Vector3(.033,.013,.009),EDGE,STEEL)
	box(Vector3(.0,.247,-.221),Vector3(.283,.146,.016),SOOT,CLOTH,_bevel)
	for i in 4:
		var at:=Vector3((i-1.5)*.065,.253,-.235)
		box(at,Vector3(.053,.193,.036),BLACK,STEEL,_bevel)
		box(at+Y*.085,Vector3(.059,.019,.039),"b9c8bc",CLOTH)
		box(at-Y*.02-Z*.012,Vector3(.061,.127,.032),"446058",CLOTH,_bevel)
		if tier>0:box(at-Y*.016-Z*.029,Vector3(.025,.079,.009),DARK,RUBBER)
	box(Vector3(.0,.386,.229),Vector3(.206,.138,.079),"455655",CLOTH,.009)
	box(Vector3(.0,.397,.276),Vector3(.176,.053,.019),BLACK,RUBBER,_bevel)
	for x:float in SIDES:
		box(Vector3(.042*x,.397,.288),Vector3(.062,.019,.008),"c1d3c8",CLOTH)
	_joint(1)
	for n in 2:
		var at:=Vector3(SIDES[n]*.228,.448,.0)
		box(at,Vector3(.194,.111,.206),"365052",CLOTH,.012)
		for y:float in SIDES:
			box(at+Y*y*.026,Vector3(.2,.019,.211),"aecabd",CLOTH,_bevel)
		_joint(3+6*n)

func _launcher()->void:
	_grip()
	push(CAN)
	box(Vector3(-.066,-.105,-.133),Vector3(.084,.095,.332),GRAY,ENAMEL,_bevel)
	box(Vector3(-.081,-.15,-.242),Vector3(.057,.056,.133),BLACK,RUBBER)
	box(Vector3(-.034,-.089,.199),Vector3(.106,.052,.169),SOOT,RUBBER,_bevel)
	_collar(-.647,.484,.081,MOSS)
	_collar(-.74,-.619,.119,DARK,ENAMEL,.077)
	_collar(-.761,-.739,.12,BLACK)
	_collar(-.764,-.76,.098,SOOT)
	for d:float in [-.594,-.334,.16,.36,.485]:
		_collar(d,d+.032,.09,BLACK)
		if tier>0:_collar(d+.003,d+.009,.091,EDGE,STEEL)
	_collar(.233,.308,.082,SCARLET)
	_collar(.269,.277,.083,SNOW)
	_collar(.492,.527,.089,GRAY,STEEL,.103)
	_collar(.522,.557,.104,BLACK)
	_collar(.557,.56,.087,GRAY)
	_collar(.56,.563,.077,SOOT)
	for i in 8:
		push(O,TAU*i/8.)
		box(Vector3(.0,.08,.031),Vector3(.031,.012,.309),DARK,RUBBER)
		if tier>0:box(Vector3(.0,.083,-.414),Vector3(.008,.009,.061),DUNE)
		pop()
	box(Vector3(.074,.083,-.221),Vector3(.058,.053,.151),GRAY,ENAMEL,_bevel)
	push(X*.08+Y*.103)
	_collar(.117,.345,.029,BLACK)
	_collar(.346,.347,.023,BEACON,LENS)
	pop()
	pop()
	_joint(23)

func _rocket()->void:
	_collar(-.353,-.076,.046,MOSS)
	_collar(-.083,.042,.067,SCARLET)
	_collar(.042,.081,.067,DUNE)
	_collar(.081,.213,.067,GRAY,STEEL,.011)
	_collar(-.372,-.343,.049,BRONZE)
	for i in 4:
		push(O,i*PI*.5)
		tri(Vector3(.0,.034,.209),Vector3(.0,.099,.351),Vector3(.0,.031,.351),EDGE,STEEL)
		box(Vector3(.0,.066,.344),Vector3(.01,.062,.017),GRAY,ENAMEL)
		pop()

# Pintle vertical axis and folding feet. The feed cover, armoured screens
# and cartridge box above it all traverse with the receiver.
func _mount()->void:
	cylinder(Y*.76,.063,1.16,GRAY,_segments,STEEL)
	cylinder(Y*.84,.082,.677,MOSS,_segments,ENAMEL)
	for h:float in [.229,.493,.92,1.194,1.294]:
		cylinder(Y*h,.098,.051,BLACK,_segments,STEEL)
		if tier>0:cylinder(Y*(h+.013),.099,.009,EDGE,_segments,STEEL)
	cylinder(Y*1.275,.158,.069,GRAY,_segments,STEEL)
	for i in 3:
		push(O,TAU*i/3.)
		var foot:=Vector3(.0,.051,-.592)
		var knee:=Y*.694
		tube(knee,foot,.038,GRAY,8,STEEL)
		tube(knee.lerp(foot,.51),foot,.045,BLACK,8,ENAMEL)
		beam(Y*.241,knee.lerp(foot,.63),.039,.037,DUNE,STEEL)
		box(foot,Vector3(.153,.096,.19),BLACK,RUBBER,_bevel)
		box(foot+Y*.027,Vector3(.157,.019,.165),CLAY,STEEL)
		if tier>0:tube(foot-X*.057,foot+X*.057,.027,EDGE,8,STEEL)
		pop()

func _apron()->void:
	for s:float in SIDES:
		orient(Vector3(.138*s,.486,-.096),Basis(Z,-s*.263))
		box(O,Vector3(.102,.126,.129),GRAY,ENAMEL,.021)
		box(-Z*.065,Vector3(.087,.042,.014),BRONZE,ENAMEL)
		pop()
	_joint(1)

func _machine()->void:
	_grip()
	push(AXIS)
	box(-Z*.175,Vector3(.127,.139,.512),GRAY,ENAMEL,_bevel)
	box(Vector3(.0,.074,-.103),Vector3(.134,.051,.365),DARK,ENAMEL,_bevel)
	box(Vector3(.0,-.009,.157),Vector3(.044,.054,.183),GRAY,ENAMEL)
	box(Vector3(.0,-.043,.247),Vector3(.056,.141,.035),BLACK,RUBBER,_bevel)
	box(Vector3(.0,-.052,-.233),Vector3(.063,.052,.167),BLACK,RUBBER)
	_collar(.409,1.046,.034,GRAY,STEEL)
	_collar(.408,.839,.057,BLACK)
	_collar(.839,.883,.054,GRAY)
	_collar(.994,1.055,.041,BLACK)
	_collar(1.054,1.11,.042,GRAY,STEEL,.057)
	_collar(1.106,1.151,.057,BLACK)
	_collar(1.15,1.159,.046,EDGE,STEEL)
	_collar(1.157,1.161,.036,SOOT)
	for i in (6 if tier==0 else 13):
		var d:=.448+i*(.062 if tier==0 else .029)
		_collar(d,d+.012,.063,GRAY,STEEL)
	box(Y*.129-Z*.115,Vector3(.057,.081,.047),BLACK,ENAMEL)
	box(Y*.129-Z*.141,Vector3(.027,.023,.009),GOLD,LENS)
	box(Y*.086-Z*.811,Vector3(.024,.083,.039),GRAY)
	for s:float in SIDES:
		# The notched two-piece shield leaves the head and torso readable.
		orient(Vector3(.243*s,-.036,-.402),Basis(Y,.31*s)*Basis(X,.21))
		box(O,Vector3(.315,.406,.054),BLACK,ENAMEL,.019)
		box(-Z*.025,Vector3(.296,.378,.029),MOSS,ENAMEL,.014)
		box(Vector3(.071*s,.222,.0),Vector3(.168,.096,.054),GRAY,ENAMEL,.014)
		box(Vector3(.071*s,.177,-.035),Vector3(.138,.021,.011),DUNE)
		box(Vector3(.0,-.092,-.042),Vector3(.283,.056,.008),DARK,RUBBER)
		for i in 3:
			orient(Vector3(.089*s-.043*s*i,-.091,-.047),Basis(Z,-s*.53))
			box(O,Vector3(.024,.054,.008),GOLD)
			pop()
		if tier>0:
			for r:float in SIDES:
				for h:float in [-.155,.132]:
					var a:=Vector3(.118*r,h,-.036)
					tube(a,a-Z*.017,.012,EDGE,6,STEEL)
			for i in 3:
				box(Vector3(s*.082,.063-i*.036,-.041),Vector3(.078,.016,.007),BLACK,RUBBER)
		pop()
		tube(Vector3(.04*s,.0,-.343),Vector3(.217*s,.0,-.343),.036,GRAY,8,STEEL)
		beam(Vector3(.085*s,-.128,.021),Vector3(.059*s,-.031,-.187),.043,.038,BLACK)
		if tier>0:
			for i in 5:
				var p:=Vector3(.066*s,.036,-.081*i)
				tube(p,p+X*s*.013,.008,EDGE,6,STEEL)
	# Side magazine and linked rounds emerging from its lid.
	push(Vector3(.248,-.132,-.119))
	box(O,Vector3(.192,.268,.23),MOSS,ENAMEL,_bevel)
	box(Y*.121,Vector3(.206,.044,.241),DARK,ENAMEL,_bevel)
	box(Y*.147,Vector3(.096,.027,.165),SOOT)
	for r:float in SIDES:
		box(Z*.084*r,Vector3(.196,.263,.021),DUNE)
		box(Vector3(.093*r,.072,.0),Vector3(.027,.095,.052),BLACK)
		if tier>0:box(Vector3(.098*r,.07,.0),Vector3(.028,.024,.031),EDGE)
	pop()
	var n:=7 if tier==0 else 12
	for i in n:
		var a:=float(i)/float(n-1)*PI*.73
		var centre:=Vector3(.058+.195*sin(a*.78),.029+.091*sin(a*1.407),-.107)
		orient(centre,Basis(Z,.71*cos(a*1.407)))
		_collar(-.063,.028,.012,BRONZE,STEEL)
		_collar(.025,.061,.012,GOLD,STEEL,.003)
		box(O,Vector3(.04,.026,.025),BLACK,ENAMEL)
		pop()
	pop()

func _deck()->void:
	# Clamp-on balcony, bolted under the existing side gallery. Positive
	# local Z points out over the hall. The open front permits rope egress.
	box(Vector3(.0,-.089,-.213),Vector3(2.384,.177,1.446),GRAY,ENAMEL)
	box(Vector3(.0,-.195,.443),Vector3(2.421,.278,.128),BLACK,ENAMEL)
	box(Vector3(.0,-.133,.512),Vector3(2.272,.104,.012),DUNE,ENAMEL)
	box(Vector3(.0,-.232,.512),Vector3(1.31,.024,.012),SNOW,LENS)
	for s:float in SIDES:
		push(X*s*1.143)
		beam(Vector3(.0,-.16,.367),Vector3(.0,-.86,-.814),.113,.148,GRAY)
		box(Vector3(.0,-.46,-.833),Vector3(.137,.831,.119),BLACK)
		for z:float in [.414,-.817]:
			box(Vector3(.0,.468,z),Vector3(.068,.997,.068),GRAY,STEEL)
			box(Vector3(.0,.824,z),Vector3(.076,.108,.076),SCARLET)
		for y:float in [.444,.945]:
			box(Vector3(.0,y,-.191),Vector3(.061,.062,1.36),EDGE,STEEL)
			box(Vector3(-s*.19,y,.413),Vector3(.404,.062,.061),EDGE,STEEL)
		box(Vector3(-s*.381,.466,.416),Vector3(.062,.988,.062),GRAY,STEEL)
		box(Vector3(-s*.194,.621,.415),Vector3(.359,.212,.034),DARK,ENAMEL)
		box(Vector3(-s*.194,.663,.434),Vector3(.337,.051,.01),SNOW)
		pop()
		for i in 3:
			orient(Vector3(s*(.797+i*.096),-.133,.525),Basis(Z,s*.445))
			box(O,Vector3(.046,.123,.008),BLACK)
			pop()


func _davit()->void:
	# The open front has a rescue davit with the rope paid out over
	# the outboard side of the sheave. Pin it to the existing walkway.
	var base:=Vector3(-.941,.0,-.177)
	var top:=base+Y*2.612
	var eye:=Vector3(.0,2.601,.426)
	box(base+Y*.057,Vector3(.267,.115,.251),BLACK,STEEL)
	tube(base,top,.056,GRAY,9,STEEL)
	tube(base,base+Y*.81,.071,CLAY,9,ENAMEL)
	beam(top,eye,.119,.102,GRAY,STEEL)
	beam(top-Y*.49,top.lerp(eye,.51),.058,.047,EDGE,STEEL)
	for h:float in [.797,2.089,2.561]:
		cylinder(base+Y*h,.088,.062,BLACK,9,STEEL)
	tube(eye-X*.063,eye+X*.063,.104,BLACK,12,STEEL)
	for s:float in SIDES:
		tube(eye+X*.056*s,eye+X*.077*s,.097,DUNE,12,ENAMEL)
		tube(eye+X*.076*s,eye+X*.085*s,.046,EDGE,8,STEEL)
	box(eye+Y*.117,Vector3(.159,.049,.211),SCARLET,ENAMEL)
