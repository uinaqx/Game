## Long-wheelbase evacuation truck. Local -Z is the direction of travel.
extends "res://front/motor_fabric.gd"
const GREEN:="07554e"
const SEA:="159787"
const PEARL:="e1ebe1"
const CYAN:="72ffe3"
const FRONT:=-1.91
const REAR:=1.79
const R:=.411
const TRACK:=.932
var shell:=PEARL
var belt:=GREEN
var ink:=CREAM
var number:=7
var _parked:=false
var air_sheet:=false

func _livery(unit:int)->void:
	number=unit
	if unit==12:
		shell=GREEN
		belt=PEARL
		ink=GREEN

func coach(unit:int,detail:bool)->ArrayMesh:
	_livery(unit)
	_craft(detail)
	return mesh()

func _craft(detail:bool)->void:
	_frame(detail)
	_cabin(detail)
	_box_body(detail)
	_lift(detail)

# The same vehicle can be baked into a field after the crew disembarks.
# Share the writer's layer and frame so it adds no draw call of its own.
func parked(kit,detail:bool,unit:=-1)->void:
	if unit>=0:_livery(unit)
	_parked=true
	layer=kit.layer
	frame=kit.frame
	_craft(detail)
	_windows(F.GLASS)
	for s:float in SIDES:
		for z:float in [FRONT,REAR]:
			push(Vector3(s*TRACK,R,z),.0 if s>0. else PI)
			_tyre(detail)
			pop()

func shade(tint,kind:int=0)->Color:
	if _parked and kind==F.LIT:return super.shade(super.shade(tint).darkened(.39),F.GLASS)
	return super.shade(tint,kind)

func _frame(detail:bool)->void:
	box(Vector3(0.,.567,0.),Vector3(1.62,.278,5.67),INK,F.RUBBER)
	for z:float in [FRONT,REAR]:
		tube(Vector3(-.91,R,z),Vector3(.91,R,z),.091,CHAR,8)
		tube(Vector3(-.14,R,z),Vector3(.14,R,z),.149,GRAY,8)
		for s:float in SIDES:
			# Form the rolled lip above each tyre from concentric arches.
			var x:=1.046 if z==FRONT else 1.122
			push(Vector3(s*x,R,z),s*PI*.5)
			var steps:=12 if detail else 8
			for i in steps:
				var v:=X.rotated(Z,PI*i/steps)
				var w:=X.rotated(Z,PI*(i+1)/steps)
				panel(v*.441,w*.441,w*.441-Z*.32,v*.441-Z*.32,TIRE,F.RUBBER)
				panel(v*.441,v*.526,w*.526,w*.441,CHAR,F.RUBBER)
				# Sheet metal around the curved arch closes the gap to the sill.
				var a:=v*.505-Z*.032
				var b:=w*.505-Z*.032
				panel(a,Vector3(a.x,.5,a.z),Vector3(b.x,.5,b.z),b,shell,F.ENAMEL)
				panel(v*.526,v*.526-Z*.07,w*.526-Z*.07,w*.526,GRAY)
				if detail:panel(v*.521+Z*.004,v*.532+Z*.004,w*.532+Z*.004,w*.521+Z*.004,ZINC)
			pop()
			box(Vector3(s*.944,.316,z+.482),Vector3(.3,.316,.038),TIRE,F.RUBBER)
			if not detail:continue
			# Leaf pack, spring clips and diagonal damper below the sidestep.
			var p:=Vector3(.676*s,.382,z)
			for d:float in SIDES:
				beam(p,p+Vector3(0.,.118,d*.69),.11,.036,GRAY)
				beam(p-Y*.041,p+Vector3(0.,.037,d*.458),.097,.028,CHAR)
				box(p+Z*d*.13,Vector3(.136,.14,.032),ZINC)
			tube(p+Z*.092,p+Z*.39+Y*.273,.046,AMBER,8)
	for s:float in SIDES:
		box(Vector3(.561*s,.393,.11),Vector3(.131,.157,3.55),INK)
		box(Vector3(.968*s,.376,-.475),Vector3(.308,.105,1.345),GRAY,F.INOX,.025)
		box(Vector3(.968*s,.435,-.475),Vector3(.272,.028,1.314),TIRE,F.GRILLE)
		if detail:
			for z:float in [-.96,-.02]:box(Vector3(.86*s,.37,z),Vector3(.24,.134,.058),GRAY)
			box(Vector3(.773*s,.368,.652),Vector3(.332,.244,.72),CHAR,F.STEEL,.04)
			for z:float in [.42,.89]:box(Vector3(.773*s,.366,z),Vector3(.34,.249,.065),ZINC,F.INOX)
	if detail:
		tube(Vector3(-.43,.282,.78),Vector3(-.43,.282,2.914),.044,GRAY,8,F.INOX)
		tube(Vector3(-.43,.282,1.83),Vector3(-.43,.282,2.571),.093,GRAY,10,F.INOX)
		tube(Vector3(-.43,.282,2.909),Vector3(-.43,.282,2.929),.037,TIRE,8,F.RUBBER)

func _cabin(detail:bool)->void:
	# A short sloping bonnet leaves the windscreen clear to the dashboard.
	hull([[.883,1.024,-2.97,-.66,.155],[1.241,1.025,-2.97,-.66,.158],
		[1.387,.985,-2.901,-.66,.145],[1.516,.971,-2.332,-.66,.077]],shell)
	box(Vector3(0.,.654,-2.698),Vector3(2.017,.451,.546),shell,F.ENAMEL,.062)
	box(Vector3(0.,.66,-1.038),Vector3(2.04,.451,.767),shell,F.ENAMEL)
	box(Vector3(.0,.592,-2.943),Vector3(2.086,.341,.178),CHAR,F.RUBBER,.048)
	box(Vector3(.0,.568,-3.034),Vector3(1.168,.203,.023),TIRE,F.GRILLE)
	box(Vector3(.0,.653,-3.067),Vector3(.452,.132,.045),CREAM)
	if detail:
		push(Vector3(.0,.653,-3.096),PI)
		call_sign(O,.098,GREEN,number)
		for s:float in SIDES:face(X*.148*s,X*.068,Y*.028,GREEN)
		pop()
	box(Vector3(.0,1.025,-2.974),Vector3(1.096,.407,.06),INK,F.GRILLE,.027)
	for j in 3:box(Vector3(.0,.926+.099*j,-3.012),Vector3(1.04,.021,.023),ZINC,F.INOX)
	box(Vector3(0.,1.026,-3.032),Vector3(.119,.188,.033),SEA,F.ENAMEL)
	# Rear wall, floor and cockpit headliner.
	box(Vector3(0.,1.51,-1.422),Vector3(1.836,.025,1.397),INK,F.RUBBER)
	box(Vector3(0.,1.897,-.733),Vector3(1.959,.955,.123),CHAR)
	box(Vector3(0.,1.487,-2.11),Vector3(1.898,.19,.512),INK,F.RUBBER,.056)
	hull([[2.285,.919,-1.98,-.649,.135],[2.425,.881,-1.937,-.649,.135],
		[2.47,.828,-1.79,-.65,.081]],shell)
	hull([[2.435,.85,-1.526,-.529,.134],[2.731,.89,-.832,-.511,.081]],shell)
	for s:float in SIDES:
		var side:=s*PI*.5
		beam(Vector3(s*.927,1.477,-2.412),Vector3(s*.848,2.324,-1.898),.112,.114,shell,F.ENAMEL)
		beam(Vector3(s*.947,1.434,-.818),Vector3(s*.87,2.322,-.818),.137,.139,shell,F.ENAMEL)
		beam(Vector3(s*.94,1.415,-2.056),Vector3(s*.867,2.32,-1.844),.043,.039,INK)
		# Separate lamp cells, side repeaters and the mirror on its folding arm.
		box(Vector3(s*.752,1.064,-2.958),Vector3(.42,.308,.112),GRAY,F.ENAMEL,.052)
		box(Vector3(s*.726,1.093,-3.018),Vector3(.297,.152,.036),LENS,F.LIT,.015)
		box(Vector3(s*.763,.978,-3.023),Vector3(.304,.037,.024),AMBER,F.LIT)
		box(Vector3(s*.903,1.093,-3.01),Vector3(.053,.139,.031),AMBER,F.LIT)
		box(Vector3(s*.788,.589,-3.047),Vector3(.177,.076,.041),"ffd792",F.LIT)
		box(Vector3(s*1.033,1.069,-2.572),Vector3(.032,.069,.166),AMBER,F.LIT)
		beam(Vector3(s*.945,1.54,-2.104),Vector3(s*1.19,1.665,-2.14),.067,.065,CHAR)
		push(Vector3(s*1.207,1.771,-2.135),-.21*s)
		box(O,Vector3(.173,.327,.119),INK,F.RUBBER,.036)
		box(Z*.063,Vector3(.137,.269,.017),ZINC,F.GLASS)
		box(-Z*.061-Y*.071,Vector3(.13,.033,.021),AMBER,F.LIT)
		pop()
		push(Vector3(s*1.028,1.231,-1.812),side)
		var span:=X*.967
		var rim:=Y*.166-Z*.034
		face(-Y*.081+Z*.011,X*1.934,Y*.169,belt,F.ENAMEL)
		panel(-span+Z*.011,span+Z*.011,span+rim,-span+rim,belt,F.ENAMEL)
		face(-Y*.197+Z*.005,X*1.938,Y*.039,SEA,F.FAIR)
		box(X*(-.708*s)+Y*.094+Z*.009,Vector3(.245,.063,.045),INK,F.RUBBER)
		if detail:
			linework([X*(-.932*s)+Y*.201+Z*.018,X*(-.932*s)-Y*.59+Z*.018],.011,INK)
			box(X*(-.708*s)+Y*.087+Z*.042,Vector3(.198,.025,.023),ZINC,F.INOX)
		pop()
		# Fore and aft seats, with cropped bolsters and a padded headrest.
		box(Vector3(.479*s,1.684,-.968),Vector3(.57,.692,.193),INK,F.RUBBER,.073)
		box(Vector3(.479*s,2.04,-.947),Vector3(.358,.26,.166),GRAY,F.RUBBER,.051)
		if detail:
			beam(Vector3(.811*s,1.998,-.898),Vector3(.227*s,1.404,-1.233),.047,.039,TIRE,F.RUBBER)
			beam(Vector3(s*.599,1.518,-2.419),Vector3(s*.512-.324,1.62,-2.381),.027,.026,TIRE)
			beam(Vector3(s*.503-.298,1.608,-2.389),Vector3(s*.503+.288,1.637,-2.367),.022,.022,TIRE)
	if not _parked:_driver(detail)
	box(Vector3(0.,2.315,-1.832),Vector3(1.61,.083,.273),INK,F.RUBBER,.024)
	box(Vector3(0.,2.121,-1.914),Vector3(.278,.084,.062),INK,F.RUBBER,.017)
	box(Vector3(0.,2.211,-1.91),Vector3(.039,.152,.044),CHAR)
	if detail:
		box(Vector3(.05,1.638,-2.026),Vector3(.282,.165,.087),GRAY,F.ENAMEL)
		box(Vector3(.052,1.64,-1.979),Vector3(.236,.119,.021),SEA,F.LIT)

const DRIVER:=Vector3(-.475,1.945,-1.414)
func operator(unit:int,detail:bool)->ArrayMesh:
	# 07 checks the near mirror. Short hair, a radio headset and a double
	# stripe on the collar distinguish her from the relief driver.
	var hair:="382527" if unit==7 else "252222"
	var skin:="e4a37d" if unit==7 else "bb845f"
	box(O,Vector3(.302,.293,.281),skin,F.RUBBER,.019)
	box(Vector3(.0,.033,.071),Vector3(.353,.291,.163),hair,F.RUBBER,.024)
	box(Vector3(.0,.143,.0),Vector3(.355,.081,.322),hair,F.RUBBER,.015)
	for s:float in SIDES:
		box(Vector3(s*.152,.048,-.059),Vector3(.034,.143,.139),hair,F.RUBBER,.011)
		if unit==7:
			box(Vector3(s*.156,-.072,.071),Vector3(.04,.157,.122),hair,F.RUBBER,.018)
		var eye:=Vector3(s*.064,.014,-.147)
		face(eye,-X*.066,Y*.038,CREAM,F.FAIR)
		face(eye-Z*.002,-X*.031,Y*.04,hair,F.RUBBER)
		face(eye+Y*.021-Z*.004,-X*.072+Y*s*.004,Y*.009,TIRE)
		face(eye+Y*.06-Z*.004,-X*.078+Y*s*.015,Y*.014,hair)
		box(Vector3(s*.169,-.01,-.013),Vector3(.034,.082,.056),skin,F.RUBBER,.011)
		if detail:face(eye-Y*.048-Z*.003,-X*.051,Y*.012,"d17c64")
	if unit==7:
		# Swept fringe under a narrow headset band.
		face(Vector3(.028,.113,-.161),-X*.195+Y*.066,Y*.053,hair,F.RUBBER)
		face(Vector3(-.092,.112,-.164),-X*.086-Y*.059,Y*.051,hair,F.RUBBER)
		face(Vector3(.0,-.079,-.148),-X*.062,Y*.012,"783e37")
	else:
		box(Vector3(.0,.147,.0),Vector3(.37,.108,.331),GREEN,F.RUBBER,.016)
		box(Vector3(.0,.104,-.165),Vector3(.351,.017,.135),SEA)
		box(Vector3(.0,-.073,-.104),Vector3(.297,.161,.132),PEARL,F.RUBBER,.016)
	box(Vector3(.0,.184,.015),Vector3(.373,.027,.066),GREEN,F.RUBBER)
	for s:float in SIDES:
		box(Vector3(.175*s,.082,.015),Vector3(.024,.211,.066),GREEN,F.RUBBER)
		box(Vector3(.179*s,-.003,.015),Vector3(.071,.121,.114),INK,F.RUBBER,.017)
		box(Vector3(.212*s,-.003,.015),Vector3(.014,.074,.079),SEA)
	if detail:
		beam(Vector3(.184,-.026,.013),Vector3(.138,-.061,-.193),.013,.012,CHAR)
		beam(Vector3(.138,-.061,-.193),Vector3(.072,-.078,-.204),.013,.012,CHAR)
		box(Vector3(.069,-.078,-.204),Vector3(.049,.029,.038),TIRE,F.RUBBER,.008)
	return mesh()

func _driver(detail:bool)->void:
	# Seated, both cuffs and palms meet the steering rim.
	push(Vector3(-.475,0.,-1.414))
	tube(Vector3(.0,1.404,.066),Vector3(.0,1.78,.032),.228,GREEN,9,F.RUBBER,true,.195)
	box(Vector3(0.,1.802,.024),Vector3(.137,.142,.123),"9a664a")
	for s:float in SIDES:
		tube(Vector3(s*.17,1.748,.033),Vector3(s*.255,1.533,-.128),.087,SEA,8,F.RUBBER)
		tube(Vector3(s*.255,1.533,-.128),Vector3(s*.178,1.662,-.327),.078,GREEN,8,F.RUBBER)
		box(Vector3(s*.178,1.68,-.337),Vector3(.085,.114,.088),CREAM,F.RUBBER,.025)
		if detail:
			beam(Vector3(.066*s,1.72,-.138),Vector3(.104*s,1.753,-.115),.023,.02,CREAM)
			beam(Vector3(s*.136,1.754,-.112),Vector3(s*.123,1.481,-.104),.072,.037,AMBER,F.FAIR)
	orient(Vector3(0.,1.639,-.348),Basis(X,-.566))
	ring(O,.17,.198,INK,16)
	pop()
	orient(Vector3(0.,1.639,-.348),Basis(X,-.566)*Basis(Y,PI))
	ring(O,.17,.198,INK,16)
	pop()
	orient(Vector3(0.,1.639,-.348),Basis(X,-.566))
	tube(-Z*.225,Z*.026,.068,CHAR,10)
	box(O,Vector3(.381,.041,.04),TIRE)
	pop()
	pop()

func _box_body(detail:bool)->void:
	hull([[.89,1.107,-.7,2.94,.052],[2.698,1.107,-.7,2.94,.052],
		[2.778,1.025,-.636,2.88,.093]],shell)
	box(Vector3(.0,.671,.323),Vector3(2.205,.452,2.047),shell,F.ENAMEL)
	box(Vector3(.0,.671,2.604),Vector3(2.205,.452,.655),shell,F.ENAMEL)
	for s:float in SIDES:
		# Side compartment doors leave the wheel arch clear.
		push(Vector3(1.107*s,0.,1.12),s*PI*.5)
		face(Y*1.346+Z*.009,X*3.521,Y*.526,belt,F.ENAMEL)
		face(Y*1.027+Z*.01,X*3.534,Y*.048,SEA,F.FAIR)
		face(Y*2.417+Z*.009,X*3.52,Y*.053,SEA,F.FAIR)
		_pulse(Y*1.36+Z*.018,2.87)
		call_sign(X*(-s*1.138)+Y*2.021+Z*.016,.491,belt,number)
		for x:float in [.982,-.111]:
			push(X*s*x+Y*2.023)
			box(O,Vector3(.884,.519,.045),INK,F.RUBBER,.022)
			box(Z*.021,Vector3(.829,.463,.026),"355565",F.GLASS)
			if detail:
				box(Z*.041,Vector3(.828,.021,.011),GRAY,F.INOX)
				box(Z*.041+Y*.123,Vector3(.822,.023,.014),ZINC)
			pop()
		for a:float in [-1.53,1.53]:
			box(X*a+Y*2.564,Vector3(.269,.129,.058),CHAR,F.ENAMEL)
			box(X*a+Y*2.564+Z*.032,Vector3(.22,.088,.031),CYAN,F.LIT)
		for z:float in [-.416,.998,2.616]:
			box(X*s*(1.12-z)+Y*.653,Vector3(.116,.049,.032),AMBER,F.LIT)
		if detail:
			for x:float in [-1.682,-.622,.366,1.536]:
				face(X*s*x+Y*1.673+Z*.024,Y*1.375,-X*.015,CHAR)
			for z:float in [-.19,.766]:
				push(X*s*(1.12-z)+Y*.729)
				box(O,Vector3(.831,.391,.023),GRAY,F.INOX)
				box(Z*.017,Vector3(.791,.349,.023),shell,F.ENAMEL)
				box(Z*.038+Y*.092,Vector3(.154,.058,.019),INK,F.RUBBER)
				pop()
			box(X*s*.475+Y*1.658+Z*.042,Vector3(.155,.054,.055),INK,F.RUBBER)
			for i in 5:box(X*s*(-1.123)+Y*(1.66+i*.019)+Z*.008,Vector3(.339,.014,.02),CHAR)
			for x:float in [-.586,1.482]:
				for y:float in [1.193,2.138]:box(X*s*x+Y*y+Z*.04,Vector3(.062,.163,.069),ZINC,F.INOX)
		pop()
		# Rear split doors, hinge pins, narrow window and vertical light stack.
		push(Vector3(s*.471,0.,2.941))
		box(Y*1.634,Vector3(.93,1.994,.041),CHAR)
		box(Y*1.634+Z*.024,Vector3(.897,1.948,.034),shell,F.ENAMEL)
		box(Y*2.047+Z*.044,Vector3(.671,.612,.027),INK,F.RUBBER)
		box(Y*2.047+Z*.061,Vector3(.618,.559,.023),"2a4d5a",F.GLASS)
		box(Y*1.346+Z*.044,Vector3(.897,.526,.018),belt,F.ENAMEL)
		box(Y*1.027+Z*.045,Vector3(.897,.048,.018),SEA,F.FAIR)
		if s>0.:call_sign(Y*1.337+Z*.06,.342,ink,number)
		else:_pulse(Y*1.341+Z*.061,.796)
		box(X*(-s*.325)+Y*.913+Z*.067,Vector3(.152,.061,.064),INK,F.RUBBER)
		box(X*s*.536+Y*1.39,Vector3(.123,1.104,.078),CHAR,F.RUBBER)
		for j in 4:
			box(X*s*.536+Y*(1.017+j*.244)+Z*.049,Vector3(.1,.198,.035),
				["f65c2a","9a2828","d9d5c7","90271c"][j],F.LIT)
		if detail:
			for y:float in [.865,1.655,2.38]:
				box(X*s*.449+Y*y+Z*.092,Vector3(.129,.073,.031),GRAY,F.INOX)
				cylinder(X*s*.431+Y*y+Z*.099,.028,.119,ZINC,7,F.INOX)
			box(Y*.765+Z*.051,Vector3(.79,.059,.015),AMBER,F.FAIR)
		pop()
	# The pilot-station crew first sees the convoy from the deck above.
	if not air_sheet:
		if number==7:
			# The same bedsheet returns on the optical feed.
			for i in 9:
				var a:=-1.055+i*.2346
				var b:=a+.235
				var va:=3.038+.032*sin(i*1.3)
				var vb:=3.038+.032*sin((i+1)*1.3)
				panel(Vector3(a,va,-.593),Vector3(a,va+.044,2.396),Vector3(b,vb+.044,2.396),Vector3(b,vb,-.593),"fdf6e6",F.FAIR)
			for s in SIDES:
				beam(Vector3(s*.972,3.11,2.39),Vector3(s*1.142,2.56,2.63),.027,.027,"bd6239")
		orient(Vector3(.0,3.134 if number==7 else 2.789,1.298 if number==7 else 1.713),Basis(X,-PI*.5))
		call_sign(O,1.017,belt,number)
		pop()
	# Dual emergency light bar and air handling unit.
	for z:float in [-1.661,2.664]:
		var y:=2.491 if z<0. else 2.821
		box(Vector3(.0,y,z),Vector3(1.75,.086,.294),INK,F.RUBBER,.027)
		for s:float in SIDES:
			box(Vector3(.607*s,y+.078,z),Vector3(.513,.136,.271),"0b9b9e",F.GLASS,.04)
			box(Vector3(.607*s,y+.082,z),Vector3(.508,.061,.284),CYAN,F.LIT,.021)
		box(Vector3(.0,y+.075,z),Vector3(.61,.098,.252),LENS,F.ENAMEL)
	box(Vector3(.0,2.823,.415),Vector3(1.214,.171,1.061),shell,F.ENAMEL,.075)
	box(Vector3(.0,2.859,.914),Vector3(1.024,.087,.095),GRAY,F.GRILLE)
	if detail:
		for s:float in SIDES:
			cylinder(Vector3(.305*s,2.911,.395),.214,.019,CHAR,16,F.GRILLE)
			for i in 6:box(Vector3(.305*s,2.927,.249+.056*i),Vector3(.316,.009,.013),ZINC)
			box(Vector3(.979*s,2.784,1.041),Vector3(.064,.054,3.137),ZINC,F.INOX)
		tube(Vector3(.834,2.733,-.43),Vector3(.836,3.239,-.211),.012,TIRE,6)

func _pulse(p:Vector3,span:float)->void:
	push(p)
	var h:=minf(.214,span*.155)
	var d:=minf(.349,span*.299)
	linework([-X*span*.5,-X*d,-X*.75*d+Y*.29*h,-X*.528*d-Y*.08*h,
		-X*.306*d-Y*.08*h,-X*.075*d+Y*h,X*.153*d-Y*.826*h,
		X*.394*d+Y*.134*h,X*.576*d,X*.794*d,X*d+Y*.266*h,X*1.22*d,X*span*.5],h*.166,ink,F.FAIR)
	pop()

func _lift(detail:bool)->void:
	# Stowed, two-piece tail lift. Clevises and struts sit below the doors.
	box(Vector3(0.,.464,2.978),Vector3(2.202,.216,.263),CHAR,F.RUBBER,.033)
	box(Vector3(0.,.566,3.042),Vector3(1.62,.052,.274),ZINC,F.INOX)
	box(Vector3(0.,.37,3.055),Vector3(1.557,.052,.225),GRAY,F.GRILLE)
	for s:float in SIDES:
		box(Vector3(s*.944,.476,3.116),Vector3(.215,.068,.042),"ee5530",F.LIT)
		if detail:
			for y:float in [.392,.531]:
				tube(Vector3(s*.61,y,3.107),Vector3(s*.77,y,3.107),.047,ZINC,8,F.INOX)
			beam(Vector3(s*.684,.539,2.816),Vector3(s*.684,.352,3.149),.067,.044,GRAY)
			beam(Vector3(s*.718,.549,3.109),Vector3(s*.718,.35,2.917),.047,.039,AMBER)
			for i in 6:box(Vector3(s*(.064+i*.13),.597,3.031),Vector3(.04,.013,.25),CHAR)

func wheel(detail:bool)->ArrayMesh:
	_tyre(detail)
	return mesh()

func _tyre(detail:bool)->void:
	# Tread and rotor nested on the local X axis, polished face towards +X.
	var n:=20 if detail else 12
	tube(-X*.129,X*.129,R,TIRE,n,F.RUBBER)
	tube(X*.126,X*.16,R,TIRE,n,F.RUBBER,true,.364)
	disc(X*.165,.313,CHAR,n,F.RUBBER)
	disc(X*.169,.264,ZINC,n,F.INOX)
	disc(X*.172,.201,GRAY,n,F.INOX)
	tube(X*.172,X*.204,.135,ZINC,n,F.INOX,true,.103)
	disc(X*.207,.084,CHAR,8,F.ENAMEL)
	for i in 6:
		var v:=Y.rotated(X,i*TAU/6.)
		disc(X*.177+v*.161,.029,TIRE,6,F.RUBBER)
		if detail:disc(X*.209+v*.091,.013,CREAM,6,F.INOX)
	if detail:
		for i in 20:
			orient(O,Basis(X,(i+.5)*TAU/20.))
			face(Y*R,X*.239,-Z*.046,INK,F.RUBBER)
			face(Y*.345+X*.164,-Z*.019,Y*.039,INK,F.RUBBER)
			pop()
	face(X*.177+Y*.342,-Z*.013,Y*.041,AMBER)

func _windows(kind:int)->void:
	panel(Vector3(.923,1.484,-2.428),Vector3(-.923,1.484,-2.428),
		Vector3(-.849,2.302,-1.931),Vector3(.849,2.302,-1.931),"26435a",kind)
	for s:float in SIDES:
		var a:=Vector3(.953*s,1.491,-1.603)
		var b:=Vector3(.871*s,2.318,-1.352)
		panel(a+Z*.784*s,a-Z*.784*s,b-Z*.546*s,b+Z*.546*s,"274254",kind)

func glazing()->ArrayMesh:
	_windows(1)
	for s:float in SIDES:
		for z:float in [-1.661,2.664]:
			var y:=2.608 if z<0. else 2.934
			halo_quad(Vector3(.626*s,y,z),.816,CYAN,3 if s>0. else 4)
		halo_quad(Vector3(.727*s,1.084,-3.098),.596,LENS,2)
		halo_quad(Vector3(1.007*s,1.278,3.041),.479,"ff351d",5)
		halo_quad(Vector3(1.007*s,1.749,3.041),.41,"ff351d",5)
	return mesh()
