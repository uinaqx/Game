## Working equipment in the three sheltered encounters. Origins are the
## surveyed floor centres. All hardware follows the same rigid batches.
extends "res://world/dressing.gd"
const OXIDE:="71362e"
const IRON:="5d655c"
const SEAL:="191f1b"
const AMBER:="d1bb95"
const COOL:="99b48b"

func dress(kit:K,id:int,kind:String,w:float,d:float,h:float)->void:
	k=kit
	after=k.pass2
	deck=k.index
	accent=k.swap("9e6049","658069")
	var prev:=k.layer
	match kind:
		"container":_lockbars(w,d,h,id)
		"vent":_air_handler()
		"case":_fasteners(w,d,h,id)
		"duct":
			_bank(w,d)
			if after:
				# Thick maintenance walkway above the narrow pump pipes.
				# Its upper edge is the actual cover lip used by ballistics.
				k.layer=k.structure
				k.box(Y*(h-.064),Vector3(w-.011,.127,d-.012),STEEL,F.INOX,.023)
				k.box(Y*(h-.102),Vector3(w,.043,d),INK)
				k.layer=k.fine
				for u in 9:
					k.box(Vector3((u-4)*w/9.4,h+.001,.0),Vector3(w/11.,.009,d*.93),IRON,F.GRILLE)
		"pump":_pump(w,d,h,id)
		"panel","rack":_electrical(w,d,h,id,kind=="rack")
		"console":_station(w,d,h,id)
	k.layer=prev

# Four rivet heads and the darker rim of each countersink, on a +Z plane.
func _studs(x:float,y:float,z:float,w:float,h:float,size:float=.029)->void:
	for s in [-.5,.5]:
		for t in [-.5,.5]:
			var p:=Vector3(x+w*s,y+h*t,z)
			k.face(p,X*size*1.46,Y*size*1.46,SEAL)
			k.face(p+Z*.002+Y*.003,X*size,Y*size,TIN,F.INOX)

func _lockbars(w:float,d:float,h:float,id:int)->void:
	k.push(Vector3.ZERO,PI*.5 if d>w else 0.)
	var length:=maxf(w,d)
	var depth:=minf(w,d)
	var label:=BLACK if after and id%3==0 else BONE
	var trim:=k.swap("839190","92a4a7")
	var paint_dark:=k.swap("3a4137","535d59")
	var openings:=k.swap("996243","606f6a")
	for yaw in [0.,PI]:
		k.push(Vector3.ZERO,yaw)
		var z:=depth*.5
		# Hollow ISO corner castings and the relieved side rails.
		for s in [-1.,1.]:
			var x:float=s*(length*.5-.105)
			for y in [.111,h-.111]:
				k.box(Vector3(x,y,z-.091),Vector3(.212,.215,.196),trim,F.ENAMEL)
				k.face(Vector3(x,y,z+.011),X*.111,Y*.081,SEAL)
				k.face(Vector3(x+s*.112,y,z-.09),-Z*s*.094,Y*.081,SEAL)
			k.face(Vector3(x-.072*s,h*.5,z+.002),X*.024,Y*(h-.44),trim)
			k.face(Vector3(x+.029*s,.454,z+.004),X*.071,Y*.27,openings)
		# Bonded customs plate and small lifting marks.
		k.face(Vector3(length*.38,2.214,z-.079),X*.613,Y*.252,paint_dark,F.ENAMEL)
		k.text("A07" if id==0 else "B07",Vector3(length*.38,2.21,z-.071),.153,LIGHT,.498)
		for side in [-1.,1.]:
			var dx:float=length*.358*side
			k.face(Vector3(dx,.396,z-.08),X*.294,Y*.047,label,F.PAINT)
			k.tri(Vector3(dx-.058,.444,z-.077),Vector3(dx+.058,.444,z-.077),Vector3(dx,.521,z-.077),label,F.PAINT)
		k.layer=k.fine
		for y in [.19,h-.066]:
			k.face(Vector3(0,y,z-.009),X*(length-.416),Y*.021,IRON,F.INOX)
		k.face(Vector3(-length*.364,1.954,z-.08),X*.734,Y*.042,label,F.PAINT)
		for q in 4:
			k.face(Vector3(length*.247,.81+.048*q,z-.081),X*(.78-.075*q),Y*.018,label,F.PAINT)
		k.layer=k.structure
		# Real door leaves flush between the corner posts. The outer edges of
		# both cam bars coincide with the collision plane.
		k.push(Vector3(length*.5-.07,0.,0.),PI*.5)
		var half:=depth*.5
		for sign_x in [-1.,1.]:
			var dx:float=sign_x*half*.458
			k.face(Vector3(dx,1.337,.005),X*(half*.884),Y*2.27,paint_dark if not after or id%3!=0 else "718587",F.ENAMEL)
			var bar:float=sign_x*(half-.332)
			k.tube(Vector3(bar,.149,.028),Vector3(bar,h-.15,.028),.025,TIN,6,F.INOX,false)
			for y in [.267,.934,1.769,h-.267]:
				k.box(Vector3(bar,y,.033),Vector3(.109,.095,.078),trim)
			k.layer=k.fine
			for y in [.334,.94,1.698,h-.36]:
				k.box(Vector3(sign_x*(half-.185),y,.022),Vector3(.201,.141,.068),IRON)
				k.face(Vector3(sign_x*(half-.218),y,.058),X*.092,Y*.027,BLACK)
			for y in [.575,1.365,2.207]:
				k.face(Vector3(dx,y,.011),X*(half*.798),Y*.081,STEEL)
				k.face(Vector3(dx,y+.047,.011),X*(half*.798),Y*.017,TIN)
			for y in [.227,1.071,1.663,2.46]:
				k.box(Vector3(sign_x*.37,y,.037),Vector3(.098,.091,.059),IRON)
			k.box(Vector3(sign_x*(half-.479),1.138,.042),Vector3(.361,.061,.039),LIGHT)
			k.face(Vector3(sign_x*(half-.614),1.138,.067),X*.061,Y*.118,openings)
			k.layer=k.structure
		k.face(Vector3(0.,1.266,.009),X*.032,Y*2.113,BLACK)
		k.face(Vector3(-.216,.781,.019),X*.199,Y*.282,LIGHT)
		k.face(Vector3(-.216,.836,.024),X*.148,Y*.13,IRON,F.GRILLE)
		k.face(Vector3(-.214,.713,.024),X*.151,Y*.036,OXIDE)
		k.pop()
		k.pop()
	k.pop()

func _fasteners(w:float,d:float,h:float,index:int)->void:
	var n:=2 if w>2.55 else 1
	var l:=w/n-.085
	var depth:=d-.089
	k.layer=k.fine
	for i in n:
		k.push(X*(-w*.5+w/n*(i+.5)))
		for yaw in [0.,PI]:
			k.push(Vector3(0,0,0),yaw)
			var z:=depth*.5
			# Recessed gasket, over-centre catches, tie-down runners.
			k.face(Vector3(0,h-.19,z+.007),X*(l-.071),Y*.022,SEAL,F.RUBBER)
			for sign_x in [-1.,1.]:
				var dx:float=sign_x*l*.361
				k.box(Vector3(dx,h-.268,z+.023),Vector3(.146,.224,.039),STEEL)
				k.box(Vector3(dx,h-.226,z+.043),Vector3(.104,.049,.019),LIGHT,F.INOX)
				k.face(Vector3(dx,h-.293,z+.048),X*.076,Y*.071,accent)
				k.face(Vector3(dx,h-.298,z+.052),X*.04,Y*.016,BLACK)
				k.box(Vector3(sign_x*(l*.5-.061),h-.094,z-.047),Vector3(.126,.159,.128),IRON)
				k.face(Vector3(sign_x*(l*.5-.06),h-.131,z+.019),X*.064,Y*.043,BLACK)
				k.face(Vector3(sign_x*l*.331,.123,z+.009),X*.244,Y*.079,SEAL)
			k.face(Vector3(0.,h*.453-.093,z+.012),X*l*.437,Y*.016,IRON)
			k.pop()
		for s in [-1.,1.]:
			k.push(X*s*l*.5,s*PI*.5)
			k.face(Vector3(0,h-.189,.004),X*(depth-.121),Y*.023,BLACK)
			for j in [-1.,1.]:
				k.box(Vector3(j*depth*.373,.583,.009),Vector3(.091,.701,.029),IRON)
				k.face(Vector3(j*depth*.373,.509,.026),X*.037,Y*.295,STEEL)
			k.face(Vector3(0.,.388,.005),X*.324,Y*.136,INK,F.ENAMEL)
			k.face(Vector3(-.067,.388,.009),X*.14,Y*.06,LIGHT,F.GRILLE)
			k.face(Vector3(.075,.389,.009),X*.083,Y*.061,accent)
			k.pop()
		# The tops are exposed in the over-shoulder view. Leave space on the
		# right for the paperwork attached by fixtures.gd.
		var x:float=.0 if index!=1 or i==0 else -.19
		for s in [-1.,1.]:
			k.box(Vector3(s*l*.361,h-.011,0),Vector3(.088,.032,depth+.017),BLACK,F.RUBBER)
			for z in [-.281,.281]:
				k.face(Vector3(s*l*.361,h+.007,z*depth),X*.087,-Z*.065,TIN)
		k.face(Vector3(x,h+.009,-depth*.333),X*l*.397,-Z*.191,STEEL,F.ENAMEL)
		for j in 4:k.face(Vector3(x-.228*l+j*l*.09+.087,h+.012,-depth*.333),X*l*.061,-Z*.071,TIN)
		k.pop()
	k.layer=k.structure

func _air_handler()->void:
	# The original yellow band and scrape stay visible from both echo shots.
	k.push(Vector3(-2.,0.,1.6))
	k.layer=k.fine
	for x in [.143,3.849]:
		for y in [.345,1.625,2.994,3.541]:
			k.box(Vector3(x,y,-.141),Vector3(.26,.071,.279),IRON)
			k.face(Vector3(x,y,.001),X*.049,Y*.038,LIGHT)
		k.face(Vector3(x,2.306,-.012),X*.117,Y*1.024,STEEL,F.ENAMEL)
		k.face(Vector3(x,2.646,-.009),X*.066,Y*.158,accent)
	# Raised door bead, bolted fan frame and paired latches.
	for x in [2.268,3.661]:
		k.box(Vector3(x,2.453,.019),Vector3(.025,1.866,.027),TIN,F.INOX)
		k.box(Vector3(x,.876,.028),Vector3(.047,1.087,.047),IRON)
	for y in [1.289,1.038,.522]:
		k.box(Vector3(3.623,y,.051),Vector3(.076,.115,.05),TIN,F.INOX)
	for y in [1.539,3.377]:
		k.box(Vector3(2.965,y,.018),Vector3(1.36,.029,.029),IRON)
	for y in [2.795,2.19,1.926]:
		k.box(Vector3(3.625,y,.032),Vector3(.084,.166,.061),STEEL)
		k.face(Vector3(3.625,y,.065),X*.019,Y*.102,LIGHT)
	k.face(Vector3(2.43,1.701,.029),X*.172,Y*.112,INK,F.ENAMEL)
	k.face(Vector3(2.43,1.701,.034),X*.136,Y*.091,TIN,F.GRILLE)
	_studs(2.958,.871,.047,1.119,.838,.038)
	for i in 12:
		var radial:=X.rotated(Z,i*PI/6.)
		k.face(Vector3(2.965,.886,.039)+radial*.461,X*.028,Y*.027,TIN)
	# Swept duct seam and captive bolts, clear of the scar.
	var pivot:=Vector3(1.3,1.692,-1.349)
	for i in 10:
		var a:=Z.rotated(X,-i*PI/20.)
		var b:=Z.rotated(X,-(i+1)*PI/20.)
		var radius:=.79+.484*.707
		k.face(pivot+(a+b)*radius*.5-X*.344,X*.02,(b-a)*radius,IRON)
	for y in [.262,1.13,1.71]:
		for j in range(-3,4):
			var dir:=Z.rotated(Y,j*PI*.135)
			k.face(Vector3(1.3,y,-.559)+dir*.542,dir.cross(-Y)*.038,Y*.046,INK)
	for y in [.524,1.947,3.31]:
		k.box(Vector3(.565,y,-.594),Vector3(.441,.042,.121),IRON)
		k.face(Vector3(.543,y,-.529),X*.026,Y*.026,LIGHT)
	# The side inspection hatches have real lips and cooling slots.
	for sx in [-1.,1.]:
		k.push(Vector3(2.+1.981*sx,0.,-1.64),sx*PI*.5)
		k.face(Vector3(.413,1.31,.005),X*1.494,Y*.957,IRON,F.ENAMEL)
		k.face(Vector3(.413,1.23,.011),X*1.338,Y*.461,INK,F.RIB)
		for y in [.793,1.887,3.223]:
			k.box(Vector3(.397,y,.006),Vector3(1.689,.046,.044),TIN)
		for z in [-.367,1.166]:
			k.box(Vector3(z,1.357,.015),Vector3(.052,.838,.03),STEEL)
		k.face(Vector3(.77,1.612,.013),X*.426,Y*.141,BONE)
		k.face(Vector3(.777,1.618,.018),X*.36,Y*.092,STEEL,F.GRILLE)
		k.pop()
	k.pop()
	k.layer=k.structure

# The collector banks are serviced from their ends. Two flanged pressure
# vessels sit on a shared plinth with a saddle at either end and a feed below.
func _bank(w:float,d:float)->void:
	var shell:=k.swap("958c7f","a2aca1")
	var band:=k.swap("813732","3a553f")
	var r:=minf(.319,d*.229)
	var len:=w*.5-.12
	k.box(Vector3(0,.177,0),Vector3(w-.045,.35,d-.04),STEEL,F.ENAMEL,.045)
	k.box(Vector3(0,.065,0),Vector3(w-.219,.131,d-.154),SEAL,F.RUBBER)
	k.box(Vector3(0,.326,0),Vector3(w,.086,d),IRON)
	for s in [-1.,1.]:
		var z:float=d*.24*s
		k.tube(Vector3(-len,.687,z),Vector3(len,.687,z),r,shell,16,F.INOX,false)
		for sign_x in [-1.,1.]:
			var x:float=.282*w*sign_x
			k.box(Vector3(x,.526,z),Vector3(.165,.329,2.*r),INK)
			k.tube(Vector3(x-.054,.687,z),Vector3(x+.054,.687,z),r+.031,INK,16,F.STEEL,false)
			k.push(Vector3(sign_x*len,.687,z),sign_x*PI*.5)
			k.tube(-Z*.086,Z*.034,r+.039,IRON,14,F.STEEL,true)
			k.tube(Z*.028,Z*.085,r*.782,INK,14,F.STEEL,true,r*.676)
			k.face(Z*.091,X*.21,Y*.213,STEEL,F.ENAMEL)
			k.layer=k.fine
			k.ring(Z*.094,r*.505,r*.547,band,14)
			for j in 8:
				var radial:=Y.rotated(Z,j*PI*.25)
				k.face(Z*.043+radial*(r*.884),X*.043,Y*.043,LIGHT,F.INOX)
			k.pop()
			k.layer=k.structure
		k.tube(Vector3(-.117,.687,z),Vector3(.117,.687,z),r+.008,band,16,F.STEEL,false)
		k.push(Vector3(0,.0,0.),PI if s<0 else 0.)
		k.face(Vector3(0,.208,d*.5-.011),X*(w-.381),Y*.092,GOLD if not after else TIN,F.CAUTION)
		k.layer=k.fine
		for j in [-1.,1.]:
			var x:float=.282*w*j
			k.tube(Vector3(x-.015,.687,d*.24),Vector3(x+.015,.687,d*.24),r+.033,TIN,16,F.INOX,false)
			k.box(Vector3(x,.553,d*.483),Vector3(.141,.392,.042),STEEL)
			for y in [.437,.698]:k.face(Vector3(x,y,d*.484+.024),X*.047,Y*.047,LIGHT)
		k.face(Vector3(-.223*w,.67,d*.24+r+.002),X*.265,Y*.113,BLACK)
		k.face(Vector3(-.226*w,.68,d*.24+r+.008),X*.214,Y*.056,LIGHT,F.GRILLE)
		k.pop()
		k.layer=k.structure
	for side in [-1.,1.]:
		k.push(Vector3((len+.099)*side,0,0),side*PI*.5)
		k.face(Vector3(.0,.207,.005),X*(d-.282),Y*.079,SEAL,F.GRILLE)
		k.pop()

func _pump(w:float,d:float,h:float,id:int)->void:
	var shell:=k.swap("5e6551","687866")
	var conduit:=k.swap("8d4236","b0b8af")
	var trim:=k.swap("859597","7e9798")
	k.box(Vector3(0,.172,0),Vector3(w-.014,.342,d-.013),INK,F.ENAMEL,.044)
	k.box(Vector3(0,.052,0),Vector3(w-.203,.098,d-.153),SEAL,F.RUBBER)
	k.box(Vector3(0,.336,0),Vector3(w,.073,d),IRON)
	k.push(Vector3(0,0,-.215))
	k.tube(Y*.343,Y*2.924,.783,shell,24,F.STEEL,false)
	for y in [.454,.806,1.91,2.704,2.868]:
		k.cylinder(Y*y,.86,.111,IRON,20,F.INOX)
		k.layer=k.fine
		k.tube(Y*(y-.032),Y*(y+.021),.866,INK,20,F.RUBBER,false)
		k.layer=k.structure
	k.tube(Y*2.906,Y*(h-.046),.776,conduit,20,F.INOX,true,.49)
	k.cylinder(Y*(h-.04),.491,.08,STEEL,16)
	# Motor fins on the upper drum. The back of each pump is visible when
	# shooting back up the lane, including the capped service connection.
	k.layer=k.fine
	for j in 23:
		k.push(Vector3.ZERO,j*TAU/23.)
		k.box(Vector3(0,2.308,.793),Vector3(.041,.636,.058),trim)
		if j%2==1:
			k.face(Vector3(.0,.817,.869),X*.044,Y*.042,LIGHT)
			k.face(Vector3(.0,1.928,.869),X*.044,Y*.042,LIGHT)
			k.face(Vector3(.0,2.891,.869),X*.044,Y*.042,LIGHT)
		k.pop()
	k.layer=k.structure
	k.push(Vector3.ZERO,PI)
	k.box(Vector3(0.,1.324,.788),Vector3(.669,.718,.166),STEEL,F.ENAMEL,.038)
	k.face(Vector3(0.,1.329,.879),X*.566,Y*.574,BLACK,F.ENAMEL)
	k.face(Vector3(0.,1.192,.885),X*.481,Y*.179,IRON,F.GRILLE)
	k.text("P4" if not after else "R2",Vector3(0.,1.485,.885),.088,BONE,.491)
	k.pop()
	k.pop()
	# Face-mounted inspection flange with a pressure dog and service wheel.
	k.tube(Vector3(0,.972,.246),Vector3(0,.972,.914),.343,shell,16,F.INOX,false)
	k.tube(Vector3(0,.972,.849),Vector3(0,.972,.97),.397,IRON,16)
	k.tube(Vector3(0,.972,.971),Vector3(0,.972,1.11),.269,STEEL,16,F.STEEL,true,.115)
	k.push(Vector3(0.,.972,1.118))
	k.ring(Vector3.ZERO,.221,.267,accent,16,F.INOX)
	for j in 3:
		var arm:=X.rotated(Z,j*PI/3.)
		k.face(-Z*.004,arm*.482,arm.rotated(Z,PI*.5)*.036,accent)
	k.layer=k.fine
	k.tube(-Z*.021,Z*.023,.083,TIN,8,F.INOX)
	for j in 10:
		var dir:=X.rotated(Z,TAU*j/10.)
		k.face(dir*.339-Z*.144,X*.05,Y*.045,LIGHT)
	k.layer=k.structure
	k.pop()
	for sx in [-1.,1.]:
		var x:float=.84*sx
		k.tube(Vector3(x,.344,.667),Vector3(x,2.24,.667),.143,conduit,12,F.INOX,false)
		k.bend(Vector3(x,2.24,.318),Z,Y,.349,.143,conduit,6,12,F.INOX)
		k.tube(Vector3(x,2.589,-.251),Vector3(x,2.589,.318),.143,conduit,12,F.INOX,false)
		k.tube(Vector3(x*.794,2.589,-.228),Vector3(x,2.589,-.228),.144,conduit,12,F.INOX)
		for y in [.487,1.579,2.111]:
			k.cylinder(Vector3(x,y,.667),.188,.136,IRON,12)
			k.layer=k.fine
			k.tube(Vector3(x,y-.017,.667),Vector3(x,y+.017,.667),.19,INK,12,F.STEEL,false)
			k.layer=k.structure
		# Foot blocks and sight tube along one flank.
		k.box(Vector3(x,.42,.667),Vector3(.42,.114,.42),STEEL)
		k.box(Vector3(sx*.853,.424,-.216),Vector3(.462,.121,.711),STEEL)
		k.push(Vector3(sx*.795,.0,-.22),sx*PI*.5)
		k.box(Vector3(0.,1.352,0.),Vector3(.427,.818,.101),STEEL,F.ENAMEL)
		k.face(Vector3(.0,1.352,.055),X*.358,Y*.721,BLACK)
		k.face(Vector3(-.047,1.353,.064),X*.068,Y*.644,TEAL,F.GLASS)
		k.face(Vector3(-.047,1.241,.069),X*.048,Y*.391,COOL,F.LIT)
		k.layer=k.fine
		for n in 12:
			k.face(Vector3(.067,1.066+n*.052,.064),X*(.094 if n%3==0 else .049),Y*.013,LIGHT)
		k.layer=k.structure
		k.pop()
		k.push(Vector3(w*.487*sx,0.,0.),sx*PI*.5)
		k.face(Vector3(.0,.217,.031),X*(d-.254),Y*.108,SEAL,F.GRILLE)
		k.pop()
	k.box(Vector3(0,1.95,.645),Vector3(.876,.609,.246),INK,F.ENAMEL,.045)
	k.face(Vector3(0,2.035,.774),X*.737,Y*.313,"152e37",F.GLASS)
	k.text("0.72 MPa",Vector3(.032,2.047,.781),.118,GREEN,.593,0.,true)
	k.text("0.72 MPa",Vector3(-.118,1.787,.781),.073,LIGHT,.394)
	k.face(Vector3(-.317,2.034,.783),X*.026,Y*.254,COOL,F.LIT)
	for j in 3:
		k.face(Vector3(.154+.078*j,1.792,.781),X*.044,Y*.036,AMBER if j==id%3 else TIN,F.LIT if j==id%3 else F.STEEL)
	k.face(Vector3(0,.196,d*.5-.002),X*(w-.267),Y*.118,GOLD if not after else LIGHT,F.CAUTION)
	k.layer=k.fine
	_studs(0.,1.951,.776,.764,.498,.024)
	k.layer=k.structure

func _electrical(w:float,d:float,h:float,id:int,rack:bool)->void:
	var panel:=k.swap("575f50","ada8a1")
	var trim:=k.swap("74818a","7a9090")
	var label:=k.swap(BONE,"27404b")
	var count:=2 if rack else 3
	var pitch:float=(w-.146)/count
	k.box(Vector3(0,h*.5,0),Vector3(w-.094,h-.138,d-.149),panel,F.ENAMEL,.052)
	k.box(Vector3(0,.093,0.),Vector3(w-.149,.184,d-.13),SEAL,F.RUBBER)
	k.box(Vector3(0,.188,0.),Vector3(w,.105,d-.012),INK,F.STEEL,.023)
	k.box(Vector3(0,h-.106,0.),Vector3(w,.192,d-.023),INK,F.STEEL,.024)
	k.box(Vector3(0,h-.032,0.),Vector3(w-.024,.064,d-.044),trim)
	for sx in [-1.,1.]:
		k.push(Vector3(0,0,0),PI if sx<0 else 0.)
		k.face(Vector3(0,h*.5,d*.5-.07),X*(w-.128),Y*(h-.46),SEAL,F.RUBBER)
		k.face(Vector3(0,h-.115,d*.5-.007),X*(w-.216),Y*.033,trim,F.INOX)
		for n in count:
			var x:float=pitch*(n-(count-1)*.5)
			k.push(Vector3(x,0.,d*.5))
			var color:=INK if rack else panel
			k.box(Vector3(0,h*.5,-.048),Vector3(pitch-.022,h-.533,.071),color,F.ENAMEL)
			if rack:_tray(pitch,h,n+id+int(sx))
			else:_disconnect(pitch,id,n,label)
			k.pop()
		k.pop()
		k.push(Vector3(sx*w*.5,.0,.0),sx*PI*.5)
		var split:=d*.159
		var center:float=-split*.713
		var span:float=d-2.*split-.214
		k.face(Vector3(center,1.24,-.04),X*(span+.126),Y*1.344,STEEL,F.ENAMEL)
		k.face(Vector3(center,1.24,-.036),X*span,Y*1.215,BLACK,F.GRILLE)
		k.face(Vector3(center,1.239,-.03),X*span,Y*.063,INK)
		k.text("A07" if rack else "10 kV",Vector3(center,h-.426,-.031),.148,label,span*.846)
		var module:=d*.5-split*.794-.041
		var inset:=split*1.27
		k.face(Vector3(module,1.227,-.038),X*inset,Y*1.748,IRON,F.ENAMEL)
		k.face(Vector3(module,1.571,-.031),X*(inset-.069),Y*.625,STEEL,F.RUBBER)
		k.face(Vector3(module,.548,-.031),X*(inset-.073),Y*.209,BLACK,F.GRILLE)
		k.layer=k.fine
		_studs(center,1.24,-.023,span+.056,1.28,.027)
		for pos in [-1.,1.]:
			var dx:float=pos*(d*.5-.108)
			k.box(Vector3(dx,h*.5,-.025),Vector3(.069,h-.42,.042),IRON)
			k.face(Vector3(dx,h-.431,.001),X*.052,Y*.279,accent)
			k.face(Vector3(dx,.451,.002),X*.052,Y*.237,BLACK)
		k.box(Vector3(module,1.578,-.019),Vector3(.064,.398,.046),TIN,F.INOX)
		for j in 3:
			k.face(Vector3(module-.081+.081*j,1.128,-.023),X*.053,Y*.026,GREEN if j==0 else INK,F.LIT if j==0 else F.STEEL)
		k.face(Vector3(center,.436,-.034),X*.419,Y*.141,LIGHT)
		k.face(Vector3(center-.023,.436,-.029),X*.322,Y*.078,IRON,F.GRILLE)
		k.layer=k.structure
		k.pop()
	for j in [-1.,1.]:
		k.face(Vector3(.0,h+.003,d*.209*j),X*(w*.863),-Z*(d*.334),INK,F.RIB)

func _tray(pitch:float,h:float,seed_no:int)->void:
	k.face(Vector3(0,1.231,-.006),X*(pitch-.129),Y*1.861,SEAL,F.GRILLE)
	k.text("B07-32",Vector3(-.076,h-.349,-.002),.091,LIGHT,.483)
	k.face(Vector3(.319,h-.347,-.004),X*.086,Y*.038,COOL,F.LIT)
	for j in 8:
		var y:=.444+j*.219
		var on:=posmod(j*2+seed_no,7)!=0
		var led:=GREEN if (j+seed_no)%3 else WARM
		k.box(Vector3(0,y,-.01),Vector3(pitch-.146,.148,.035),"344853")
		k.face(Vector3(-.265,y,.012),X*.131,Y*.021,led if on else IRON,F.LIT if on else F.STEEL)
		k.layer=k.fine
		k.face(Vector3(.083,y,.011),X*.347,Y*.087,INK,F.GRILLE)
		for jx in [-1.,1.]:
			k.box(Vector3(jx*.351,y,.014),Vector3(.055,.117,.035),TIN)
			k.face(Vector3(jx*.351,y,.033),X*.039,Y*.072,INK)
		for n in 3:
			var live:bool=on and (n+seed_no+j)%3!=0
			k.face(Vector3(-.268+n*.053,y+.041,.013),X*.029,Y*.019,led if live else BLACK,F.LIT if live else F.STEEL)
		k.layer=k.structure

func _disconnect(pitch:float,id:int,n:int,label:String)->void:
	var center:=n==1
	var width_face:=pitch-.164
	k.face(Vector3(0,.613,-.007),X*width_face,Y*.457,INK,F.GRILLE)
	k.face(Vector3(0,.621,-.004),X*width_face,Y*.033,STEEL)
	k.box(Vector3(0,1.833,-.014),Vector3(width_face,.584,.057),INK)
	k.face(Vector3(.102,1.851,.019),X*.334,Y*.287,"172f37",F.GLASS)
	k.text("PWR" if not center else "24 V",Vector3(.104,1.887,.023),.069,GREEN,.226,0.,true)
	k.face(Vector3(.096,1.773,.024),X*.22,Y*.035,TEAL,F.LIT)
	k.tube(Vector3(-.193,1.901,.02),Vector3(-.193,1.901,.039),.058,WARM if not center else GREEN,10,F.LIT)
	k.tube(Vector3(-.193,1.723,.02),Vector3(-.193,1.723,.043),.066,TIN,10,F.INOX)
	k.box(Vector3(.287,1.167,-.003),Vector3(.141,.437,.029),STEEL)
	k.box(Vector3(.287,1.171,.025),Vector3(.067,.311,.045),TIN,F.INOX)
	if center:
		k.tri(Vector3(-.277,1.124,-.005),Vector3(.082,1.124,-.005),Vector3(-.095,1.426,-.005),GOLD)
		k.tri(Vector3(-.138,1.228,-.001),Vector3(-.078,1.227,-.001),Vector3(-.065,1.368,-.001),BLACK)
		k.tri(Vector3(-.122,1.137,-.001),Vector3(-.046,1.261,-.001),Vector3(-.106,1.256,-.001),BLACK)
		k.text("危险",Vector3(-.091,1.049,-.001),.067,label,.291)
	else:
		k.text("10 kV",Vector3(-.087,1.271,-.004),.111,label,.419)
		k.face(Vector3(-.088,1.118,-.004),X*.39,Y*.087,GOLD,F.CAUTION)
	k.layer=k.fine
	k.face(Vector3(-.193,1.722,.046),Vector3(.015,.074,0.),Vector3(-.054,.018,0.),BLACK)
	k.face(Vector3(-.193,1.723,.051),X*.014,Y*.061,LIGHT)
	for y in [.499,1.139,1.91]:
		k.box(Vector3(-pitch*.5+.041,y,.002),Vector3(.064,.159,.053),IRON)
		k.face(Vector3(-pitch*.5+.042,y,.031),X*.064,Y*.024,TIN)
	_studs(0.,1.831,.018,width_face-.064,.512,.024)
	for j in 5:
		k.face(Vector3(-.064+.064*j,1.614,.019),X*.047,Y*.023,AMBER if j==(n+id)%5 else IRON)
	k.layer=k.structure

func _station(w:float,d:float,h:float,id:int)->void:
	var tint:=k.swap("50604d","958f87")
	var rail:=k.swap("343f31","534b49")
	var trim:=k.swap("83959a","9baead")
	var top:=h-.124
	# Raised rubber kick, service drawer fronts and laminate return.
	k.box(Vector3(0,.121,0),Vector3(w-.176,.241,d-.232),SEAL,F.RUBBER)
	k.box(Vector3(0,.583,0),Vector3(w-.115,.791,d-.122),tint,F.ENAMEL,.051)
	k.box(Vector3(0,.248,0),Vector3(w-.063,.094,d-.093),rail)
	k.box(Vector3(0,top-.067,0),Vector3(w,.134,d),INK,F.STEEL,.031)
	k.face(Vector3(0,top+.001,0),X*(w-.083),-Z*(d-.086),rail,F.STEEL)
	for yaw in [0.,PI]:
		k.push(Vector3.ZERO,yaw)
		var z:=d*.5
		k.face(Vector3(0,top-.046,z+.003),X*(w-.154),Y*.024,TIN)
		k.face(Vector3(0,.583,z-.055),X*(w-.273),Y*.563,INK,F.RUBBER)
		for j in [-1.,0.,1.]:
			var side_x:float=j*w*.303
			var pitch:=w*.294
			k.push(Vector3(side_x,.584,z-.047))
			k.face(Vector3.ZERO,X*pitch,Y*.517,STEEL,F.ENAMEL)
			if j==0 and yaw==0.:
				for row in 2:
					var dy:float=.117-row*.248
					k.box(Vector3(0,dy,.008),Vector3(pitch-.074,.218,.021),rail,F.ENAMEL)
					k.face(Vector3(.0,dy,.022),X*.306,Y*.073,SEAL)
					k.box(Vector3(.0,dy+.029,.037),Vector3(.302,.037,.033),trim,F.INOX)
				k.face(Vector3(.269,.123,.022),X*.082,Y*.036,accent)
			else:
				k.face(Vector3(0,-.022,.007),X*(pitch-.167),Y*.295,INK,F.GRILLE)
				k.face(Vector3(0,-.022,.011),X*.051,Y*.319,STEEL)
				k.face(Vector3(.0,.206,.005),X*(pitch-.121),Y*.029,SEAL)
				k.face(Vector3(-pitch*.239,.206,.009),X*(pitch*.283),Y*.026,COOL if j<0 or after else AMBER,F.LIT)
				k.layer=k.fine
				_studs(0.,-.021,.012,pitch-.097,.392,.021)
				for row in 3:
					k.face(Vector3(.306*pitch+.048*row,.206,.009),X*.024,Y*.024,TIN)
				k.layer=k.structure
			k.pop()
		k.pop()
	for s in [-1.,1.]:
		k.push(X*s*w*.5,s*PI*.5)
		k.face(Vector3(0,.588,-.051),X*.704,Y*.493,rail,F.ENAMEL)
		k.face(Vector3(0,.509,-.047),X*.609,Y*.172,INK,F.GRILLE)
		k.face(Vector3(.0,.69,-.045),X*.36,Y*.086,SEAL)
		k.box(Vector3(0,.71,-.028),Vector3(.347,.028,.027),TIN,F.INOX)
		k.layer=k.fine
		_studs(.0,.59,-.044,.636,.401,.023)
		for j in [-1.,1.]:
			k.box(Vector3(.411*j,.613,-.031),Vector3(.091,.637,.046),STEEL)
			k.face(Vector3(.411*j,.719,-.005),X*.053,Y*.159,accent)
		k.pop()
		k.layer=k.structure
	# Three angled glass consoles fit under the measured waist-height top.
	# Keep the writing surface in front free for the interrupted handover.
	for n in 3:
		var x:float=(n-1)*w*.303
		var span:=w*.285
		k.push(Vector3(x,top,-.19))
		k.box(Vector3(0,.034,-.148),Vector3(span-.05,.067,.256),SEAL)
		k.orient(Vector3(.0,.055,.0),Basis(X,.105))
		k.box(Vector3(0.,0.,0.),Vector3(span,.077,.608),BLACK,F.STEEL,.019)
		k.face(Vector3(0.,.041,0.),X*(span-.084),-Z*.537,"112633",F.RUBBER)
		k.orient(Vector3(0,.046,0),Basis(X,-PI*.5))
		_tablet(span-.101,id*3+n)
		k.pop()
		k.pop()
		if n==2 or id not in [0,1,5]:_keypad()
		k.pop()

func _tablet(span:float,index:int)->void:
	var tint:="8cd2d5" if after else "83c4d3"
	k.face(Vector3(-span*.185,.211,.001),X*(span*.548),Y*.016,tint,F.LIT)
	k.face(Vector3(span*.312,.21,.001),X*(span*.244),Y*.018,TEAL,F.LIT)
	k.layer=k.fine
	for j in 4:
		k.face(Vector3(span*(.149+.086*j),-.142,.003),X*(span*.066),Y*.058,AMBER if j==index%4 else IRON,F.LIT if j==index%4 else F.STEEL)
	if index%3==0:
		for i in 9:
			var level:float=.041+.215*absf(sin(i*.511+index))
			k.face(Vector3(span*(-.393+i*.051),-.157+level*.5,.003),X*(span*.031),Y*level,tint if i!=3 else GOLD,F.LIT)
		k.face(Vector3(-.17*span,-.189,.003),X*(span*.521),Y*.011,TEAL,F.LIT)
	elif index%3==1:
		for j in 5:
			k.face(Vector3(-.166*span,.107-.067*j,.002),X*(span*.528),Y*.012,"618892",F.LIT)
		var last:=Vector3(-.413*span,.0,.005)
		for j in range(1,18):
			var at:=Vector3((-.413+j*.029)*span,-.031+.077*sin(j*1.341+index)+.034*cos(j*1.74),.005)
			k.face((last+at)*.5,at-last,Y*.02,tint,F.LIT)
			last=at
	else:
		var p:=Vector3(-.21*span,-.019,.005)
		for r in [.061,.132]:k.ring(p,r-.009,r,tint,19,F.LIT)
		k.face(p+Z*.004,X*.371,Y*.006,TEAL,F.LIT)
		k.face(p+Z*.004,X*.008,Y*.346,TEAL,F.LIT)
		k.face(p+Vector3(.072,.047,.004),X*.024,Y*.024,GOLD,F.LIT)
	k.layer=k.structure
	k.text("PWR" if index%3==0 else ("R2" if index%3==1 else "P4"),Vector3(span*.27,.086,.004),.091,tint,.218,0.,true)
	k.face(Vector3(span*.261,-.022,.003),X*(span*.256),Y*.026,COOL,F.LIT)
	k.face(Vector3(-span*.212,-.198,.002),X*(span*.494),Y*.015,"61919b",F.LIT)

func _keypad()->void:
	k.layer=k.fine
	k.box(Vector3(-.047,.012,.501),Vector3(.546,.023,.168),SEAL,F.ENAMEL)
	for row in 3:
		for col in 9:
			var tone:=TIN if (row!=2 or col>5) else IRON
			k.face(Vector3(-.261+.054*col,.026,.451+.049*row),X*.042,-Z*.036,tone)
	k.cylinder(Vector3(.302,.015,.504),.067,.034,BLACK,10)
	k.cylinder(Vector3(.302,.038,.504),.05,.019,TIN,10,F.INOX)
	k.face(Vector3(.302,.052,.505),X*.013,-Z*.039,LIGHT)
	k.layer=k.structure
