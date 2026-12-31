## An amphibious chassis shared by the gun, command post and recovery tug.
## All point along +Z. The gun has its own vertical trunnion and recoil slide.
extends "res://front/motor_fabric.gd"
const SLATE:="47504a"
const MOSS:="717362"
const SAND:="9d9777"
const OIL:="292d2b"
const DARK:="383a35"
const RED:="bd472b"
const YELLOW:="ef9846"
const HEIGHT:=2.1
const ROLL:=.397
const ROAD:=.491
const AXLE:=1.307
const END:=2.565
const OUTER:=.442
const RUN:=END*2.
const LOOP:=2.*RUN+TAU*OUTER
const LENGTH:=3.948
const LINKS:=56
const SIMPLE_LINKS:=38

func chassis(detail:bool)->ArrayMesh:
	# A low, boat-shaped forebody with the return run under the sponsons.
	hull([[.295,.924,-2.7,2.31,.21],[.982,1.217,-2.984,3.171,.178],
		[1.218,1.352,-3.048,3.091,.214],[1.534,1.139,-2.885,2.217,.215]],SLATE)
	hull([[1.507,1.182,-2.88,2.31,.228],[1.606,1.116,-2.816,2.189,.26]],MOSS)
	box(Vector3(0.,.836,3.004),Vector3(2.426,.198,.138),DARK,F.ENAMEL,.035)
	box(Vector3(0.,1.158,3.102),Vector3(1.83,.083,.068),MOSS,F.ENAMEL)
	box(Vector3(0.,1.273,-3.036),Vector3(1.699,.284,.087),INK,F.GRILLE)
	for s:float in SIDES:
		# Skirts stop above the hubcaps. A box beam covers each return belt.
		box(Vector3(s*1.386,1.071,-.021),Vector3(.63,.177,6.194),DARK,F.RUBBER)
		box(Vector3(s*1.362,1.18,-.021),Vector3(.637,.148,6.149),MOSS,F.ENAMEL,.036)
		for j in 7:
			var z:=-END+RUN*j/6.
			var shade:=MOSS if j in [0,1,4,6] else SLATE
			var p:=Vector3(s*1.623,.971,z)
			box(p,Vector3(.134,.518,.821),shade,F.ENAMEL,.039 if detail else .0)
			box(p+Y*.156+X*s*.072,Vector3(.042,.054,.568),SAND)
			face(p-Y*.193+X*s*.069,-Z*s*.769,Y*.034,DARK,F.RUBBER)
			if j==5:
				face(p+X*s*.08,-Z*s*.312,Y*.376,RED,F.ENAMEL)
				face(p+X*s*.088,-Z*s*.084,Y*.38,CREAM,F.PAINT)
			if detail:
				for d:float in SIDES:
					box(p+X*s*.08+Y*.045+Z*d*.319,Vector3(.04,.121,.059),DARK)
					face(p+X*s*.105+Y*.045+Z*d*.319,-Z*s*.037,Y*.037,ZINC,F.INOX)
			if j<6:
				var rack:=Vector3(s*1.386,1.334,z+.397)
				box(rack,Vector3(.446,.203,.796),shade,F.ENAMEL,.043 if detail else .0)
				if detail:
					box(rack+Y*.111,Vector3(.357,.035,.689),MOSS)
					for d:float in SIDES:
						box(rack+Y*.059+Z*d*.223,Vector3(.442,.138,.043),DARK,F.RUBBER)
		# Driving light, blackout hood and projecting tow shackle.
		var head:=Vector3(s*1.198,1.302,2.733)
		box(head,Vector3(.488,.294,.355),DARK,F.ENAMEL,.047)
		box(head+Z*.184,Vector3(.367,.141,.064),INK,F.RUBBER)
		box(head+Z*.221,Vector3(.268,.061,.023),AMBER,F.LIT)
		box(head+Z*.19+Y*.117,Vector3(.432,.054,.177),MOSS)
		for d:float in SIDES:
			var hitch:=Vector3(.85*s,.879,3.147*d)
			box(hitch,Vector3(.192,.183,.243),SLATE,F.ENAMEL)
			tube(hitch-X*.132,hitch+X*.132,.059,ZINC,8)
		# Exhaust, cooling grates and caged tail light.
		box(Vector3(.578*s,1.606,-2.112),Vector3(.914,.073,1.219),INK,F.GRILLE)
		for j in (8 if detail else 4):
			box(Vector3(.578*s,1.649,-2.631+j*(.146 if detail else .335)),
				Vector3(.871,.024,.06),SLATE)
		box(Vector3(s*1.34,1.199,-3.088),Vector3(.437,.209,.138),OIL)
		box(Vector3(s*1.34,1.207,-3.16),Vector3(.248,.074,.017),"c43a24",F.LIT)
		tube(Vector3(.95*s,1.472,-2.914),Vector3(.95*s,1.511,-3.186),.124,DARK,10)
		tube(Vector3(.95*s,1.512,-3.157),Vector3(.95*s,1.517,-3.199),.099,TIRE,10,F.RUBBER)
		if detail:
			beam(Vector3(.566*s,1.317,2.945),Vector3(.566*s,1.562,2.219),.105,.073,SLATE)
			beam(Vector3(.626*s,1.699,1.939),Vector3(.626*s,1.701,2.138),.518,.062,SLATE)
			box(Vector3(.626*s,1.648,2.024),Vector3(.383,.102,.125),INK,F.GLASS)
			for j in 5:
				box(Vector3(.864*s,1.195-j*.055,-3.087),Vector3(.28,.029,.024),SAND)
	orient(Vector3(0.,1.399,2.635),Basis(X,-1.223))
	# A single chevron crosses the sloping glacis.
	linework([Vector3(-.473,.163,.027),Vector3(0.,-.076,.027),Vector3(.473,.163,.027)],.104,CREAM,F.PAINT)
	pop()
	return mesh()

func turret(detail:bool)->ArrayMesh:
	# Rear bustle, sloping cheeks and dark band around the turret ring.
	cylinder(-Y*.429,.927,.164,OIL,20)
	hull([[-.384,.913,-1.52,1.05,.391],[-.24,1.189,-1.674,1.267,.417],
		[.045,1.197,-1.673,1.226,.484],[.351,.901,-1.251,.819,.349]],MOSS)
	hull([[.344,.908,-1.224,.817,.347],[.393,.838,-1.173,.77,.306]],SLATE)
	box(Vector3(.0,-.041,-1.694),Vector3(1.73,.447,.267),DARK,F.GRILLE,.035)
	for s:float in SIDES:
		box(Vector3(.839*s,-.029,-1.811),Vector3(.053,.471,.139),MOSS)
		# Permanently attached, angled smoke-tube bank.
		for i in 3:
			var a:=Vector3(s*1.104,.008,.258+.204*i)
			var b:=a+Vector3(.176*s,.321,.135)
			tube(a,b,.081,DARK,8)
			tube(b,b+(b-a)*.047,.072,ZINC,8)
			tube(b+(b-a)*.047,b+(b-a)*.071,.052,TIRE,8,F.RUBBER)
		push(Vector3(s*1.203,-.088,-.524),s*PI*.5)
		face(O,X*1.049,Y*.247,RED,F.ENAMEL)
		for d:float in [-.228,.034,.302]:
			linework([X*(d-.064)-Y*.11+Z*.009,X*(d+.059)+Y*.11+Z*.009],.078,CREAM,F.PAINT)
		pop()
		if detail:
			for j in 4:
				box(Vector3(s*(.13+j*.186),-.042,-1.829),Vector3(.105,.418,.042),SLATE)
			var p:=Vector3(.55*s,.441,-.911)
			cylinder(p,.068,.138,DARK,8)
			tube(p,p+Vector3(s*.083,.927 if s>0. else .714,-.192),.014,TIRE,5,F.RUBBER)
	# Rangefinder and commander's observation cupola.
	box(Vector3(.536,.351,.082),Vector3(.462,.371,.492),DARK,F.ENAMEL,.044)
	box(Vector3(.536,.407,.332),Vector3(.371,.202,.044),TIRE,F.RUBBER)
	box(Vector3(.536,.434,.362),Vector3(.281,.071,.016),"ff6531",F.LIT)
	cylinder(Vector3(-.363,.409,-.294),.421,.168,DARK,14)
	cylinder(Vector3(-.363,.52,-.294),.407,.087,MOSS,14)
	if detail:
		for i in 9:
			push(Vector3(-.363,.457,-.294),TAU*i/9.)
			box(Z*.402,Vector3(.173,.077,.061),INK,F.GLASS)
			pop()
		box(Vector3(-.41,.588,-.277),Vector3(.172,.054,.042),DARK)
		box(Vector3(.364,.299,1.008),Vector3(.516,.07,.233),SLATE,F.ENAMEL)
	return mesh()

func barrel(detail:bool)->ArrayMesh:
	# Gun slide. The mantlet pivots together with the tube.
	box(Vector3(.0,.0,1.17),Vector3(.756,.587,.427),DARK,F.ENAMEL,.102)
	tube(Z*1.275,Z*1.546,.296,SLATE,12,F.ENAMEL,true,.242)
	tube(Z*1.546,Z*2.212,.211,OIL,12,F.RUBBER,true,.151)
	tube(Z*2.192,Z*(LENGTH-.22),.153,MOSS,12,F.ENAMEL,true,.113)
	tube(Z*2.191,Z*2.474,.178,SLATE,12)
	tube(Z*3.325,Z*3.46,.134,CREAM,12,F.ENAMEL)
	tube(Z*3.44,Z*3.569,.136,RED,12,F.ENAMEL)
	tube(Z*3.661,Z*LENGTH,.17,DARK,12)
	tube(Z*LENGTH,Z*(LENGTH+.008),.104,TIRE,12,F.RUBBER)
	if detail:
		for i in 6:
			var z:=1.568+.105*i
			tube(Z*z,Z*(z+.045),.218-i*.009,GRAY,12)
		for s:float in SIDES:
			for i in 2:
				box(Vector3(.162*s,.0,3.719+i*.112),Vector3(.026,.076,.056),TIRE,F.RUBBER)
	return mesh()

func flash()->ArrayMesh:
	# Overlapping incandescent gases and short-lived particles, aligned
	# to the moving barrel. The vehicle rig owns the recoil and duration.
	halo_quad(Z*.384,1.73,"ff8524",7,.24)
	halo_quad(Z*.247,.754,"ffcd58",7,.79)
	for i in 8:
		var d:=X.rotated(Z,TAU*i/8.)
		halo_quad(Z*(.292+.172*cos(i*3.247))+d*.234,.377,"ffb72d",7,.47)
		halo_quad(Z*(.489+.365*sin(i*2.35))+d*(.754+.169*cos(i)),.039,"ffbc37",7,.97)
	for i in 6:
		halo_quad(Z*(.068+.172*i),.415-.043*i,"fffccd",7,.964)
	return mesh()

func recovery(mode:int)->ArrayMesh:
	# Cab-over carriers follow the gun. The rear compartment is adapted
	# for a radio mast, an A-frame crane or a seated recovery crew.
	hull([[1.568,.994,-.144,1.951,.176],[2.113,.973,-.144,1.721,.163],
		[2.453,.847,-.09,1.197,.132]],MOSS)
	box(Vector3(.0,2.426,.648),Vector3(1.809,.106,1.334),SLATE,F.ENAMEL,.05)
	for s:float in SIDES:
		orient(Vector3(.445*s,2.279,1.473),Basis(X,-1.))
		box(O,Vector3(.669,.376,.078),OIL)
		box(Z*.049,Vector3(.594,.296,.059),INK,F.GLASS)
		pop()
		box(Vector3(.977*s,1.897,.713),Vector3(.095,.381,1.385),SLATE,F.ENAMEL)
		box(Vector3(1.03*s,1.897,.714),Vector3(.031,.105,1.311),SAND)
	if mode==1:
		box(Vector3(.0,1.785,-1.577),Vector3(2.05,.418,2.478),SLATE,F.RIB,.09)
		cylinder(Vector3(0.,2.088,-1.445),.458,.271,DARK)
		cylinder(Vector3(0.,2.833,-1.445),.093,1.421,SLATE)
		box(Vector3(0.,3.497,-1.445),Vector3(1.315,.397,.183),MOSS,F.ENAMEL,.059)
		for i in 7:box(Vector3(-.495+i*.161,3.5,-1.334),Vector3(.047,.313,.041),SAND)
	elif mode==2:
		for s:float in SIDES:
			beam(Vector3(.848*s,1.665,-1.625),Vector3(.135*s,2.791,-2.655),.196,.169,SAND)
			beam(Vector3(.728*s,1.713,-.474),Vector3(.135*s,2.791,-2.655),.068,.065,DARK)
		tube(Vector3(-.306,2.791,-2.655),Vector3(.306,2.791,-2.655),.152,YELLOW,10)
		tube(Vector3(0.,2.737,-2.699),Vector3(0.,1.954,-2.784),.035,INK,6)
		box(Vector3(0.,1.946,-2.786),Vector3(.24,.251,.169),DARK,F.CAUTION)
	else:
		box(Vector3(0.,1.933,-1.409),Vector3(2.176,.762,2.418),DARK,F.ENAMEL,.137)
		for j in 4:
			var z:=-2.298+.578*j
			box(Vector3(0.,1.958,z),Vector3(2.209,.767,.524),SLATE,F.ENAMEL,.067)
			box(Vector3(0.,2.114,z),Vector3(2.221,.095,.356),OIL,F.GLASS)
			box(Vector3(0.,1.876,z),Vector3(2.223,.058,.526),SAND)
	return mesh()

func damage()->ArrayMesh:
	# Ruptured rear deck. The battlefield owns the smoke column.
	box(Vector3(.259,1.666,-1.856),Vector3(1.957,.176,1.473),OIL,F.RUBBER,.074)
	for i in 7:
		orient(Vector3(.08+.799*sin(i*2.11),1.779,-1.985+.396*cos(i*1.76)),
			Basis(X,.2+.45*cos(i*4.))*Basis(Y,.34*i))
		box(O,Vector3(.589,.293,.484),TIRE,F.RUBBER,.084)
		box(Z*.253,Vector3(.212,.037,.018),"d04921",F.LIT)
		pop()
	return mesh()

func wheel(detail:bool)->ArrayMesh:
	var n:=14 if detail else 9
	tube(-X*.207,X*.207,ROLL,TIRE,n,F.RUBBER)
	disc(X*.226,.331,SLATE,n)
	disc(X*.231,.272,DARK,n)
	if detail:
		tube(X*.233,X*.274,.157,MOSS,n)
		for i in 6:disc(X*.239+Y.rotated(X,i*TAU/6.)*.217,.039,TIRE,6,F.RUBBER)
	else:disc(X*.239,.157,MOSS,n)
	var h:=.277 if detail else .245
	disc(X*h,.085,OIL,8)
	face(Vector3(h,-.116,.0),-Z*.039,Y*.069,SAND)
	return mesh()

func shoe(detail:bool)->ArrayMesh:
	# Opposite links share one transform. Their ridges face +Y at the top.
	var pitch:=LOOP/(LINKS if detail else SIMPLE_LINKS)
	for s:float in SIDES:
		push(X*s*AXLE)
		box(O,Vector3(.571,.088,pitch*.975),OIL,F.RUBBER)
		face(Y*.049,X*.563,-Z*pitch*.31,GRAY)
		if detail:
			box(s*X*.292,Vector3(.056,.091,pitch*.798),SLATE)
			face(Y*.053,X*.354,-Z*pitch*.48,DARK)
		else:face(s*X*.291,-Z*s*pitch*.783,Y*.083,SLATE)
		pop()
	return mesh()

# Arc length maps continuously from the upper return run around both
# sprockets. Advancing a metre lays exactly a metre of belt on the road.
static func link(distance:float)->Transform3D:
	var d:=fposmod(distance,LOOP)
	var centre:=Vector3(0.,ROAD,0.)
	if d<RUN:return Transform3D(Basis.IDENTITY,centre+Y*OUTER+Z*(d-END))
	d-=RUN
	var turn:=PI*OUTER
	if d<turn:
		var arc:=Basis(X,d/OUTER)
		return Transform3D(arc,centre+Z*END+arc.y*OUTER)
	d-=turn
	if d<RUN:return Transform3D(Basis(X,PI),centre-Y*OUTER+Z*(END-d))
	var back:=Basis(X,PI+(d-RUN)/OUTER)
	return Transform3D(back,centre-Z*END+back.y*OUTER)

# One alternate paint pass per assembly, shared by both guns. A disabled
# vehicle loses its running lights and the orange observation slit.
func scorched()->ArrayMesh:
	var dark:=shade("292424",F.RUBBER)
	for i in background.colors.size():
		var c:=background.colors[i]
		var body:=clampf((c.r+c.g+c.b)*.137,.044,.191)
		background.colors[i]=dark if roundi(c.a*255.)==F.LIT else Color(body*1.14,body*1.03,body,dark.a)
	return mesh()
