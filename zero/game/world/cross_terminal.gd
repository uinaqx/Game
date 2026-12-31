## Station 03. The inspection cradle, folding bridge and quarantine bay are
## measured from the centre of the trolley. -Z leads into the freight hall.
extends "res://world/link_landings.gd"

const SIDE_WALKS:=[
	Rect2(-7.57,-2.29,7.57,2.16),
	Rect2(-7.57,-7.,3.56,6.87),
	Rect2(-7.57,-7.,7.57,2.8)
]
const PANEL_AT:=Vector3(-6.47,1.23,-5.75)
const VENT_AT:=Vector3(-5.30,1.36,-6.32)
const TROLLEY:=3.07
const SHUTTER:=-7.96
const RAMP_A:=TROLLEY-1.487
const RAMP_B:=SHUTTER+1.036
const LOCK:=SHUTTER-5.28
const ATRIUM:=LOCK-9.97

const PAINT:=Color("daa341")
const OCHRE:=Color("c5a465")
const CLEAR:=Color("a4e49f")
const PUMP:=Color("387672")
const STANCHION:=Color("37454c")
const ALLOY:=Color("748184")
const SEAL:=Color("253237")
const LACED:=Color("bdc2b3")
const PISTON:=Color("8e4232")
const CAST:=Color("637069")
const FLOOR:=Color("544d48")

func build(link:int,tier:int,alerted:bool,path:Array[Vector3],w:float)->void:
	_id=link
	_tier=tier
	_alarm=alerted
	_span=w
	_stop=path.back()
	_decking()
	_shelter()
	_receiving()
	_hoist()
	_transfer()
	_hull()
	_shaft()
	_throat()
	if joined:
		# A short steel lip meets the live hall, not the old painted vista.
		_slab(-2.128,2.128,_stop.z-.16,LOCK,.0,FLOOR)
		for s:float in PAIR:
			var a:=Vector3(2.035*s,.0,LOCK)
			_rail(a,Vector3(a.x,.0,_stop.z),-X*s,ALLOY,2)
			_stick(a+Y*.012,Vector3(a.x,.012,_stop.z),.079,.016,PAINT)
	else:
		_advance()
		_hall()

# Flat details share the lighting, depth and draw surface of the plate below.
func _face(p:Vector3,u:Vector3,v:Vector3,c:Color,material:float=.32,power:float=.0)->void:
	var a:=u*.5
	var b:=v*.5
	_quad(p-a-b,p+a-b,p+a+b,p-a+b,c,material,power)

func _warning(p:Vector3,width:float,up:Vector3,n:Vector3,count:int,c:Color=PAINT)->void:
	_face(p,X*width,up,INK)
	var pitch:=width/(count+.48)
	for j in count:
		_face(p+n*.004+X*pitch*(j-.5*(count-1)),X*pitch*.51,up+X*pitch*.47,c)

func _guard(points:Array[Vector2],closed:bool=false)->void:
	# The post at each corner supports both rail runs.
	var n:=points.size()
	for i in (n if closed else n-1):
		var a:=Vector3(points[i].x,.0,points[i].y)
		var b:=Vector3(points[(i+1)%n].x,.0,points[(i+1)%n].y)
		var steps:=ceili(a.distance_to(b)/1.78)
		_stick(a-Y*.221,b-Y*.221,.147,.342,SEAL)
		_stick(a+Y*.067,b+Y*.067,.098,.124,PAINT)
		_stick(a+Y*.453,b+Y*.453,.075,.078,ALLOY)
		_stick(a+Y*.938,b+Y*.938,.096,.083,LACED,.63)
		for j in steps+(1 if not closed and i==n-2 else 0):
			var p:=a.lerp(b,float(j)/steps)
			_box(p+Y*.437,Vector3(.104,1.074,.104),STANCHION)
			_box(p+Y*.748,Vector3(.135,.128,.135),CLEAR,.41,.69)
			if _tier==0:continue
			_box(p+Y*.158,Vector3(.126,.223,.126),GLOSS)
			_box(p+Y*.665,Vector3(.149,.046,.149),INK)
			_box(p+Y*.836,Vector3(.149,.05,.149),ALLOY)
			_box(p+Y*.927,Vector3(.126,.084,.126),BRASS)

func _decking()->void:
	# A sliding tread assembly in the middle, with two stationary outrigger
	# channels linking the lifting table to the retractable bridge.
	var depth:=RAMP_A-RAMP_B
	var mid:=Z*(RAMP_B+RAMP_A)*.5
	var w:=_span
	_box(mid-Y*.152,Vector3(w*2.,.247,depth),INK)
	for j in 21:
		var p:=Z*(RAMP_A-(j+.5)*depth/21.)
		_box(p-Y*.033,Vector3(2.167,.066,depth/21.-.021),ALLOY if j%3==1 else GLOSS,PIER_STEEL)
		if j%3==0:_face(p+Y*.004,X*.556,-Z*.078,PAINT)
		for s:float in PAIR:
			var side:=X*s
			_face(p+side*1.471,X*.544,-Z*(depth/21.-.018),STANCHION,PIER_STEEL)
			if j%3==1:_face(p+side*1.355+Y*.006,X*.199,-Z*.053,LACED)
			if _tier==0:continue
			var q:=p+side*.964
			_face(q+Y*.002,X*.128,-Z*.181,SEAL)
			_face(q+Y*.004,X*.07,-Z*.069,METAL,BRUSHED)
			_face(q+Y*.005,X*.045,-Z*.011,INK)
			for i in 3:_face(p+side*1.614+Y*.003+Z*(i-1)*.084,X*.162,-Z*.042,INK)
	for s:float in PAIR:
		var side:=X*s
		_box(mid+side*1.13-Y*.054,Vector3(.122,.113,depth),PAINT)
		_box(mid+side*1.214-Y*.071,Vector3(.036,.144,depth),ZINC,BRUSHED)
		for i in 5:
			var tip:=Vector3(s*1.13,.008,RAMP_B+(.039+i*.223)*depth)
			_face(tip,X*.129,-Z*.148,CLEAR,.52,.61)
		_box(mid+side*1.137-Y*.259,Vector3(.29,.326,depth),STANCHION)
		for j in 6:
			var p:=side*1.149+Z*(RAMP_A-.123-j*(depth-.246)*.2)-Y*.419
			_stick(p,p+side*.528+Y*.303,.069,.092,ALLOY)
	for z:float in [-1.907,-5.299]:
		_arrow(Z*z+Y*.008,-Z,.584,LETTER,.166)
		_arrow(Z*(z+.241)+Y*.008,-Z,.584,LETTER,.166)
	_slab(-7.57,-w,-2.29,-.13,.0,CAST,PIER_STEEL)
	_slab(-7.57,-4.01,-4.2,-2.29,.0,STEEL,PIER_STEEL)
	_slab(-7.57,-w,-7.,-4.2,.0,CAST,PIER_STEEL)
	_guard([Vector2(w-.06,RAMP_A),Vector2(w-.06,RAMP_B)])
	_guard([Vector2(-w+.06,RAMP_A),Vector2(-w+.06,-.19),Vector2(-7.51,-.19),Vector2(-7.51,-6.94),Vector2(-7.29,-6.94)])
	_guard([Vector2(-w+.06,-2.23),Vector2(-w+.06,-4.26),Vector2(-4.07,-4.26),Vector2(-4.07,-2.23)],true)
	# Dedicated service route around the open rectangular shaft.
	for z:float in [-1.21,-5.26]:
		var center:=Vector3(-4.229,.007,z)
		_face(center,X*4.8,-Z*.042,LACED)
		for s:float in PAIR:
			_face(center+Z*s*.784,X*4.19,-Z*.077,OCHRE)
			_face(center+X*1.667+Z*.135*s,X*.077,-Z*.264,LACED)
	_face(Vector3(-6.609,.007,-3.23),X*.052,-Z*4.093,LACED)
	_face(Vector3(-7.187,.007,-3.31),X*.077,-Z*4.238,OCHRE)
	_box(Vector3(-6.609,-.278,-3.236),Vector3(.467,.417,6.642),SEAL)
	for z:float in [-1.21,-5.26]:
		_box(Vector3(-4.438,-.396,z),Vector3(5.981,.405,.381),GLOSS)
		_box(Vector3(-4.438,-.566,z),Vector3(6.033,.125,.479),SEAL)

# The decentrally mounted grip, index line and rim move as a single casting
# about local Z. The packing gland and pressure gauge stay on the cabinet.
func valve()->ArrayMesh:
	var shade:=Color("e04a2e")
	_rim(Vector3.ZERO,Z,.333,.033,shade,27,false,.197)
	_cyl(-Z*.148,Z*.059,.079,PISTON,13,.073)
	_cyl(Z*.058,Z*.088,.048,METAL,6,-1.,BRUSHED)
	for i in 5:
		var v:=Y.rotated(Z,TAU*i/5.)
		_stick(v*.057-Z*.028,v*.326,.041,.046,shade,.36,.146)
		if _tier>0:
			_stick(v*.081,v*.287+Z*.017,.012,.014,Color("ff8761"))
	var grip:=Vector3(.312,.099,.0)
	_cyl(grip-Z*.046,grip+Z*.083,.044,ZINC,9)
	_cyl(grip+Z*.067,grip+Z*.207,.043,INK,9,.055)
	_cyl(grip+Z*.207,grip+Z*.219,.041,BRASS,8)
	_box(Y*.331,Vector3(.095,.068,.086),LETTER)
	return finish()

func _shelter()->void:
	walls.append(Rect2(-7.4,-7.32,1.81,1.73))
	walls.append(Rect2(-5.68,-7.47,1.92,1.20))
	# The relief valve and take-off share a manifold with the port-side ram.
	var p:=PANEL_AT
	var c:=p-Z*.786
	_chamfer(c+Y*.294,Vector3(1.731,3.072,1.023),.052,.073,SEAL)
	_box(c-Y*1.13,Vector3(1.837,.209,1.143),INK)
	_box(c+Y*.291+Z*.491,Vector3(1.574,2.741,.121),PUMP)
	_box(p-Z*.227+Y*.476,Vector3(1.381,1.951,.081),INK)
	var pipe:=p-Z*.167
	_cyl(pipe-Y*.764,pipe+Y*.432,.108,PISTON,12)
	_cyl(pipe-X*.317,pipe+X*.317,.151,PISTON,12)
	_cyl(pipe-Z*.014,p-Z*.096,.174,GLOSS,10,.095)
	for side:float in PAIR:
		var q:=pipe+X*.255*side
		_cyl(q-X*.033,q+X*.033,.172,SEAL,11)
		var edge:=p+X*.746*side-Z*.215
		_box(edge+Y*.302,Vector3(.074,2.677,.156),ALLOY,BRUSHED)
		_box(edge+Y*.579,Vector3(.111,.107,.202),PAINT)
		var contact:=p+X*.489*side+Y*.696-Z*.159
		_box(contact,Vector3(.254,.289,.086),GLOSS)
		_face(contact+Z*.047,X*.173,Y*.127,BRASS if side<.0 else SEAL,.45,.61 if side<.0 else .0)
		if _tier>0:
			for j in 7:
				var head:=edge+Z*.086+Y*(.313+(j-3)*.413)
				_cyl(head,head+Z*.035,.026,INK,6)
			for j in 4:
				var pin:=p+X*side*.583+Y*(.352*j-.404)-Z*.182
				_box(pin,Vector3(.072,.051,.079),ALLOY)
	_pressure(p+Y*.684-Z*.073,Z,.228,1.175)
	_box(p+Y*1.176-Z*.174,Vector3(.97,.274,.08),LACED)
	_print(p+Y*1.176-Z*.129,X,Y,"0.72 MPa",.131,INK)
	_box(p-Y*.744-Z*.108,Vector3(1.323,.451,.286),STANCHION)
	_warning(p-Y*.661+Z*.041,1.144,Y*.118,Z,8)
	for j in 8:_face(p-Y*.825+X*(j-3.5)*.14+Z*.041,X*.071,Y*.127,INK)
	_box(c+Y*1.806+Z*.237,Vector3(1.987,.213,1.643),INK)
	_box(p+Y*1.626+Z*.066,Vector3(1.391,.174,.268),GLOSS)
	_box(p+Y*1.574+Z*.082,Vector3(1.242,.099,.256),GLOW_WARM,.24,.94)
	_glow(p+Y*1.48+Z*.226,GLOW_WARM,1.16)
	# Offset the exhaust outboard of the lifting cylinder so the steam
	# plume is visible against the darker wall from the gangway.
	var q:=VENT_AT
	_tube([pipe-Y*.601,pipe-Y*.758+X*.172,Vector3(q.x-.254,.472,q.z),q-Y*.729,q-Y*.146],Z,.097,PISTON,10)
	_cyl(q-Y*.756,q-Y*.332,.143,SEAL,11)
	_cyl(q-Y*.524,q-Y*.106,.113,ZINC,11,-1.,BRUSHED)
	_cyl(q-Y*.233,q-Y*.011,.138,PISTON,12)
	_cyl(q-Y*.065,q,.169,ALLOY,11)
	_cyl(q,q+Y*.005,.119,BLACK,12)
	_rim(q,Y,.144,.028,GRAPHITE,14)
	for y:float in [.723,.576,.328,.211]:
		_cyl(q-Y*y,q-Y*(y-.037),.157,BRASS,12)
	if _tier>0:
		var port:=Vector3(-5.154,1.622,-6.901)
		_box(port-Z*.043,Vector3(.202,.168,.184),SEAL)
		_cyl(port,port+Z*.124,.061,BRASS,8)
		_lead(c+Y*1.55+X*.417,port+Z*.116,.38,.032)
		for s:float in PAIR:
			var stud:=q+X*s*.15-Y*.773
			_cyl(stud,stud+Y*.32,.027,DUST,7)
			_cyl(stud+Y*.231,stud+Y*.263,.043,BRASS,6)

func _receiving()->void:
	var p:=Z*TROLLEY
	# After disembarking, a guard chain closes across the two front posts.
	# The lower guard stays flat beneath the lip of the ramp.
	walls.append(Rect2(-_span,TROLLEY-1.166,2.*_span,2.366))
	var tie:=p-Z*1.141+Y*1.287
	for i in 20:
		var t:=float(i)*.05
		var a:=tie+X*3.164*(t-.5)-Y*.793*t*(1.-t)
		t+=.05
		var b:=tie+X*3.164*(t-.5)-Y*.793*t*(1.-t)
		_stick(a,b,.036,.053,PAINT if i%2==0 else SEAL)
		if _tier:
			_box(b,Vector3(.067,.071,.054),ALLOY)
	for s:float in PAIR:
		var clip:=tie+X*s*1.576
		_box(clip,Vector3(.158,.177,.181),SEAL)
		_face(clip-Z*.102,-X*.093,Y*.048,PAINT,.44,.53)
	# Slotted cradle 06. The rear guard has already hinged down to bridge
	# the joint. The controls are still on the rider's right.
	_chamfer(p-Y*.619,Vector3(5.56,.467,3.359),.066,.039,SEAL)
	_chamfer(p-Y*.169,Vector3(3.554,.338,2.369),.052,.024,STANCHION)
	_box(p-Y*.027-Z*1.38,Vector3(3.272,.048,.477),GLOSS,PIER_STEEL)
	_box(p-Z*1.426-Y*.034,Vector3(2.*_span,.074,.123),PAINT)
	_box(p-Z*1.054-Y*.037,Vector3(3.217,.085,.117),OCHRE)
	for j in 12:
		_face(p+X*(j-5.5)*.254+Y*.003,X*.217,-Z*2.19,CAST if j%2 else GLOSS,PIER_STEEL)
	_box(p+Y*2.603-Z*.163,Vector3(3.214,.094,1.907),STANCHION)
	for s:float in PAIR:
		var side:=X*s
		var a:=p+side*1.61
		_box(a+Y*.359,Vector3(.091,.697,2.088),SEAL)
		_box(a+Y*.21+side*.079,Vector3(.087,.234,2.026),PAINT)
		_cyl(a-Z*1.05+Y*1.027,a+Z*1.05+Y*1.027,.062,PAINT,9)
		_cyl(a-Z*1.05+Y*.583,a+Z*1.05+Y*.583,.038,ALLOY,8)
		_box(a+Y*2.494,Vector3(.165,.201,2.187),GLOSS)
		for t:float in PAIR:
			var post:=a+Z*1.05*t
			_box(post+Y*1.224,Vector3(.135,2.698,.135),PAINT)
			_box(post+Y*.116,Vector3(.321,.457,.265),INK)
			_box(post+Y*1.115,Vector3(.155,1.055,.165),SEAL)
			_box(post+Y*1.245,Vector3(.165,.28,.17),LETTER)
			_box(post+Y*1.875,Vector3(.157,.278,.151),PISTON)
			_box(post+Y*2.496-side*.15,Vector3(.516,.242,.285),INK)
			_box(post+Y*2.476-side*.053+Z*.159*t,Vector3(.278,.161,.101),PAINT)
			_stick(post+Y*2.029,post-side*.443+Y*2.469,.09,.093,ALLOY)
			_stick(post+Y*2.012,post-Z*t*.444+Y*2.467,.087,.097,ALLOY)
			if _tier>0:
				_cyl(post+Y*2.463+Z*.203*t,post+Y*2.463+Z*.26*t,.063,DUST,8)
				for h:float in [.336,.929]:
					_box(post+Y*h,Vector3(.193,.104,.211),ALLOY)
		var beam:=p+Y*2.451+Z*1.043*s
		_box(beam,Vector3(3.31,.233,.162),PAINT)
		_box(beam+Y*.115,Vector3(3.361,.053,.224),BRASS)
		_box(beam-Y*.118,Vector3(3.16,.057,.188),INK)
		_box(beam-Y*.178,Vector3(1.591,.066,.168),FROST,.28,.951)
		_box(p+side*2.684-Y*.463,Vector3(.283,.364,3.443),PAINT)
		_box(p+side*2.364-Y*.354,Vector3(.156,.141,3.239),CLEAR,.44,.81)
		var stop:=p+side*2.68-Z*.936
		_cyl(stop-Y*.557,stop+Y*1.201,.072,INK,7)
		_box(stop+Y*1.171,Vector3(.264,.576,.226),SEAL)
		_box(stop+Y*1.251-Z*.123,Vector3(.206,.307,.057),CLEAR,.37,.84)
		_box(p+side*1.986-Y*.147,Vector3(.426,.366,1.987),STANCHION)
		_box(p+side*1.986+Y*.039,Vector3(.511,.125,2.021),PAINT)
	var face:=p+Z*1.071
	_box(face+Y*.164,Vector3(3.124,.373,.115),STANCHION)
	_cyl(face-X*1.587+Y*.926,face+X*1.587+Y*.926,.052,PAINT,8)
	for i in 5:_box(face+X*(i-2)*.52+Y*.63,Vector3(.046,.599,.065),ALLOY)
	var plate:=face-X*1.055+Y*.654
	_box(plate,Vector3(.897,.916,.157),PISTON)
	_box(plate-Z*.085,Vector3(.838,.844,.043),PAINT)
	_print(plate-Z*.111,-X,Y,"06",.459,BLACK)
	_box(face+Y*2.451-Z*2.223,Vector3(1.561,.298,.044),PAINT)
	_print(face+Y*2.451-Z*2.251,-X,Y,"XM 1326",.183,BLACK)
	var desk:=p+Vector3(.844,.58,.21)
	_box(p+Vector3(.862,.136,-.056),Vector3(.689,.277,1.223),SEAL)
	_box(p+Vector3(.862,.284,-.323),Vector3(.693,.041,.667),GLOSS)
	_stick(desk-Z*.321+Y*.439,desk-Z*.74-Y*.316,.219,.211,INK)
	_warning(p+Vector3(.852,.162,-.671),.537,Y*.115,-Z,4)
	_box(desk,Vector3(.432,1.23,.598),SEAL)
	_box(desk+Y*.52-X*.084,Vector3(.603,.212,.651),PAINT)
	_box(desk+Y*.831+X*.111,Vector3(.128,.468,.504),INK)
	_face(desk+Y*.831+X*.043,Z*.434,Y*.383,GLASS,SCREEN)
	_face(desk+Y*1.018-Z*.257,-X*.097,Y*.035,CLEAR,.55,.78)
	_cyl(desk-X*.263+Y*.554+Z*.159,desk-X*.379+Y*.731+Z*.161,.039,INK,7)
	_box(desk-X*.381+Y*.724+Z*.159,Vector3(.136,.157,.132),RED)
	_chamfer(p+Vector3(-1.106,.252,-.349),Vector3(.691,.548,1.033),.077,.026,INK)
	for x:float in [-1.352,-.868]:
		_box(p+Vector3(x,.283,-.349),Vector3(.077,.532,1.069),GLOSS)
	_glow(p+Y*2.225-Z*1.091,FROST,1.14)

func _hoist()->void:
	# Four ropes descend from the bogie on a 7.8 percent rail.
	var cable:=Vector3(.0,8.24,TROLLEY)
	var slope:=X+Y*.078
	for s:float in PAIR:
		var start:=cable+Z*s*.625
		for y:float in [-.21,.21]:
			_stick(start-slope*31.+Y*y,start+slope*18.+Y*y,.369,.091,SEAL)
		_stick(start-slope*31.,start+slope*18.,.145,.381,GLOSS)
		_stick(start-slope*31.+Z*.079,start+slope*18.+Z*.079,.039,.057,BRASS)
		for x:float in PAIR:
			var bottom:=Vector3(x*1.506,2.547,TROLLEY+s*1.028)
			var top:=cable+slope*1.188*x+Z*.65*s-Y*.748
			_cyl(bottom,top,.052,DUST,7)
			_cyl(bottom,bottom+Y*.229,.092,GRAPHITE,8)
			_cyl(top-Y*.112,top+Y*.173,.126,PAINT,8)
			var wheel:=top+Y*1.235
			_cyl(wheel-Z*.267,wheel+Z*.267,.307,SEAL,13)
			_cyl(wheel+Z*.237*s,wheel+Z*.363*s,.232,PAINT,13)
			_stick(wheel+Z*.327*s,wheel+Z*.172*s-Y*.867,.126,.152,STANCHION)
			if _tier>0:
				_cyl(bottom-Z*.061,top-Z*.065,.017,ALLOY,5)
				_cyl(wheel+Z*.361*s,wheel+Z*.397*s,.146,INK,10)
				_cyl(wheel+Z*.392*s,wheel+Z*.412*s,.077,DUST,8)
		_stick(cable+Z*s*1.096-Y*.423-slope*1.439,cable+Z*s*1.096-Y*.423+slope*1.439,.051,.229,PAINT)
	_stick(cable-Y*.409-slope*1.481,cable-Y*.409+slope*1.481,2.179,.494,STANCHION)
	_stick(cable-Y*.653-slope*1.226,cable-Y*.653+slope*1.226,1.94,.163,INK)
	_cyl(cable-Y*.788-X*1.317,cable-Y*.788+X*1.317,.311,ALLOY,13)
	if _tier>0:
		for i in 12:
			var v:=cable-Y*.784+X*(i-5.5)*.201
			_cyl(v-X*.048,v+X*.048,.331,PISTON if i%4==0 else SEAL,12)
	for i in range(-3,3):
		var p:=cable+slope*(i*7.98-4.48)+Y*.469
		_box(p,Vector3(.358,.384,2.344),SEAL)
		for s:float in PAIR:
			var upper:=Vector3(p.x,13.24,p.z+3.23*s)
			_stick(p+Z*.722*s,upper,.245,.262,GLOSS)
			_box(p+Z*.817*s,Vector3(.531,.408,.371),INK)
			_box(p+Z*1.049*s,Vector3(.281,.127,.103),GLOW_WARM,.58,.89)
			if _tier>0:
				_stick(p+Z*.722*s,upper+X*2.628,.098,.134,METAL)
				_box(upper,Vector3(5.716,.357,1.187),STANCHION)
	# Contact shoes and cross rails remain fixed under the table.
	var base:=Z*TROLLEY-Y*1.387
	for s:float in PAIR:
		var p:=base+Z*1.21*s
		_box(p,Vector3(12.058,.314,.286),SEAL)
		_box(p+Y*.176,Vector3(12.158,.09,.339),ALLOY)
		_box(p-Y*.175,Vector3(12.158,.086,.315),STANCHION)
		_box(p+X*5.97*s+Y*.14,Vector3(.247,.726,.436),PAINT)
		var arm:=base+X*s*4.58
		_box(arm-Y*.98,Vector3(.617,2.637,2.66),SEAL)
		_box(arm-Y*1.583-Z*4.761,Vector3(.745,.794,12.28),GLOSS)
		_stick(arm-Y*.957,arm+X*s*1.77-Z*6.-Y*4.32,.512,.658,STANCHION)
		_box(arm-Z*6.012-Y*6.614,Vector3(1.197,10.736,1.413),STANCHION)
		var r:=base+X*s*.796
		_cyl(r-Y*.356,r+Y*.117,.447,INK,11)
		_cyl(r+Y*.113,r+Y*.241,.469,PAINT,11)
		_cyl(r+Y*.231,r+Y*.612,.287,METAL,10,-1.,BRUSHED)
	for j in 12:_box(base+X*(j-5.5)-Y*.26,Vector3(.309,.18,2.94),GLOSS)

func _transfer()->void:
	# Retracted blast shutter with exposed runners and ram sleeves. No leaf
	# crosses the open aperture. The left service cabinet contains the vent.
	var mouth:=Z*SHUTTER
	_slab(-3.682,3.682,SHUTTER,RAMP_B,.0,CAST,PIER_STEEL)
	_warning(mouth+Z*.916+Y*.005,7.166,-Z*.177,Y,29,OCHRE)
	_box(mouth+Y*9.46-Z*.41,Vector3(7.411,7.612,.817),STANCHION)
	_box(mouth+Y*6.138+Z*1.001,Vector3(9.978,.884,.327),INK)
	_box(mouth+Y*5.739+Z*.42,Vector3(7.378,.427,.391),SEAL)
	_warning(mouth+Y*5.77+Z*.624,7.368,Y*.273,Z,27)
	_box(mouth+Y*9.42+Z*1.06,Vector3(8.923,5.678,.403),Color("7a3027"))
	_warning(mouth+Y*6.833+Z*1.271,8.893,Y*.548,Z,18)
	_box(mouth+Y*8.78+Z*1.393,Vector3(7.28,.132,.283),ALLOY)
	_box(mouth+Y*8.899+Z*1.447,Vector3(5.1,.139,.286),FROST,.35,.857)
	for i in 3:
		var p:=mouth+Vector3((i-1)*2.843,6.101,1.259)
		_box(p,Vector3(2.046,.275,.324),SEAL)
		_box(p+Z*.136,Vector3(1.991,.168,.112),FROST,.19,.888)
		_face(p+Y*4.126,X*2.645,Y*1.182,PUMP,BRUSHED)
	for s:float in PAIR:
		var side:=X*s
		_box(mouth+side*4.316+Y*2.851-Z*3.033,Vector3(1.591,5.906,6.066),PUMP)
		var b:=mouth+side*4.316+Y*2.85
		_box(b,Vector3(1.308,6.667,1.441),INK)
		_box(b+Z*.781,Vector3(.891,6.398,.437),GLOSS)
		_box(b+Z*1.032,Vector3(.361,5.468,.107),PUMP)
		_box(b+Z*1.127,Vector3(.166,2.752,.132),FROST,.4,.77)
		_box(b+Y*2.633+Z*1.018,Vector3(1.137,.583,.411),SEAL)
		_box(b+Y*2.639+Z*1.214,Vector3(.936,.302,.181),CLEAR,.43,.916)
		var ram:=b+side*.983+Z*.659+Y*.194
		_cyl(ram-Y*3.389,ram+Y*3.389,.246,ZINC,13,-1.,BRUSHED)
		_cyl(ram-Y*2.828,ram+Y*.919,.362,PISTON,13)
		for t:float in PAIR:
			var sleeve:=ram-Y*.954+Y*1.71*t
			_cyl(sleeve-Y*.123,sleeve+Y*.123,.387,SEAL,11)
		for n in range(-2,3):
			var pin:=b-side*.52+Y*(n*1.112-.048)+Z*.922
			_box(pin,Vector3(.276,.277,.633),STANCHION)
			_cyl(pin+Z*.311,pin+Z*.389,.076,LACED,7)
			if _tier:
				_cyl(pin+Z*.387,pin+Z*.419,.053,INK,6)
				_box(pin-side*.181,Vector3(.155,.218,.264),PISTON)
		_box(b+side*.487+Y*3.327+Z*.712,Vector3(2.122,.49,.716),INK)
		_warning(b+side*.719+Y*3.33+Z*1.076,1.32,Y*.286,Z,5)
		_box(b+side*.079+Y*4.827+Z*.963,Vector3(.284,2.428,.511),GLOSS)
		if _tier>0:
			var tube:=b+side*.11+Y*4.922+Z*1.278
			_cyl(tube-Y*.847,tube+Y*.847,.057,PISTON,8)
			for j in 6:
				var louver:=b+Y*(4.302+j*.21)+Z*.679
				_box(louver,Vector3(1.041,.123,.285),INK)
				_face(louver+Z*.152,X*.913,Y*.056,ALLOY)
	# Starboard service station mirrors the left shelter across the bridge.
	var q:=mouth+Vector3(6.47,1.55,1.156)
	_box(q,Vector3(1.649,3.044,1.277),SEAL)
	_box(q+Z*.614,Vector3(1.493,2.819,.184),GLOSS)
	_box(q+Z*.74+Y*.525,Vector3(1.189,1.133,.123),BLACK)
	_face(q+Z*.813+Y*.547,X*.927,Y*.844,PUMP,BRUSHED)
	_box(q+Z*.711-Y*.783,Vector3(1.248,.517,.331),STANCHION)
	_warning(q+Z*.891-Y*.778,.908,Y*.201,Z,5)
	_box(q+Y*1.616,Vector3(2.051,.218,1.786),INK)
	_box(q+Y*1.448+Z*.812,Vector3(1.349,.104,.118),GLOW_WARM,.45,.818)
	_box(q-Y*1.754,Vector3(3.114,.426,2.588),SEAL)
	_stick(q-Y*1.93+Z*.739,q-Y*4.153-Z*1.862,.311,.238,GLOSS)
	if _tier>0:
		for i in 8:_face(q+Y*(.218+i*.087)+Z*.821,X*.889,Y*.042,INK)
		var port:=mouth+Vector3(4.625,1.187,1.055)
		_box(port-Z*.038,Vector3(.197,.173,.193),SEAL)
		_cyl(port,port+Z*.132,.064,BRASS,8)
		_lead(q-X*.782-Y*.468,port+Z*.117,.421,.034)
	_glow(q+Y*1.321+Z*.787,GLOW_WARM,.836)

func _hull()->void:
	# The pump hall wraps around and below the station. A tall bank of
	# windows silhouettes the suspended cage when seen from the inner lock.
	var back:=TROLLEY+9.
	var length:=back-SHUTTER
	var centre:=Z*(SHUTTER+back)*.5
	_face(centre+Y*13.238,X*50.,Z*(length+.32),SEAL)
	_face(centre-Y*10.76,X*50.,-Z*(length+.32),BLACK,WATER)
	for s:float in PAIR:
		var side:=X*s
		_face(centre+side*25.+Y*1.24,Z*length*s,Y*24.08,SEAL)
		var wall:=side*14.322+Z*SHUTTER
		_face(wall+Y*1.24,X*21.356,Y*24.09,STANCHION)
		_face(wall+Y*2.39+Z*.024,X*21.356,Y*1.287,PUMP)
		_face(wall+Y*2.724+Z*.037,X*21.356,Y*.098,LACED)
		for h:float in [.396,7.892]:
			_box(wall+Y*h+Z*.255,Vector3(19.533,.516,.523),INK)
			_face(wall+Y*(h+.148)+Z*.528,X*19.52,Y*.059,GLOSS)
		for j in 3:
			var post:=wall+side*(j-1)*6.662+Z*.431
			_box(post+Y*1.44,Vector3(.691,24.417,.931),SEAL)
			_box(post+Y*2.84+Z*.478,Vector3(.319,3.906,.126),INK)
			_face(post+Y*2.84+Z*.553,X*.135,Y*3.517,FROST,.45,.674)
			for h:float in [-6.5,10.03]:
				var q:=post+Y*h+side*3.287
				_face(q,X*5.651,Y*3.254,Color("8e9d9b"),GLASS_PANEL,.24)
				for k in 4:_face(q+Y*(k-1.5)*.71+Z*.102,X*5.896,Y*.109,SEAL)
				_face(q+Z*.108,X*.165,Y*3.319,INK)
		var edge:=centre+side*24.667
		for j in 4:
			var r:=edge+Z*(j-1.5)*4.372+Y*3.558
			_face(r,Z*3.566*s,Y*7.175,Color("798885"),GLASS_PANEL,.218)
			for i in 4:_face(r+Y*1.445*(i-1.5)-side*.057,Z*3.659*s,Y*.128,INK)
			_box(r-side*.213,Vector3(.241,7.496,.14),SEAL)
			_box(r-Z*2.184,Vector3(.879,21.,.463),STANCHION)
		_box(edge-Y*1.258,Vector3(1.413,.526,length),PISTON)
	_face(Vector3(.0,1.24,back),-X*50.,Y*24.08,Color("394544"))
	for i in range(-5,6):
		var p:=Vector3(4.44*i,.0,back-.217)
		_box(p+Y*1.32,Vector3(.547,23.65,.746),SEAL)
		var q:=p+X*2.22+Y*3.11
		_face(q,-X*3.48,Y*5.723,Color("8fa8a3"),GLASS_PANEL,.388)
		for j in 5:_face(q+Y*(j-2)*1.141-Z*.121,-X*3.797,Y*.141,SEAL)
		_face(q-Z*.127,-X*.125,Y*5.864,INK)
		if _tier>0:
			_face(q+Y*5.418,-X*3.666,Y*2.867,Color("678789"),GLASS_PANEL,.226)
			for j in 4:_face(q+Y*(4.384+j*.697)-Z*.129,-X*3.763,Y*.098,SEAL)
			_box(p+Y*2.274-Z*.391,Vector3(.307,8.396,.162),GLOSS)
			_box(p+Y*2.474-Z*.49,Vector3(.137,1.209,.064),GLOW_WARM,.47,.89)
	for h:float in [.0,6.53]:
		var a:=Vector3(.0,h,back-1.122)
		_box(a,Vector3(49.981,.489,2.19),PISTON)
		_face(a+Y*.064-Z*1.111,-X*49.981,Y*.087,OCHRE)
		_box(a+Y*1.307-Z*1.027,Vector3(49.981,.089,.081),GLOSS)
		_face(a+Y*.833-Z*1.043,-X*49.981,Y*.067,ALLOY)
		for j in 25:
			var post:=a+X*(j-12)*2.001-Z*1.028
			_box(post+Y*.791,Vector3(.085,1.127,.097),SEAL)
			if j%4==0:
				_box(post-Y*.351,Vector3(1.827,.23,.328),INK)
				_box(post-Y*.381-Z*.118,Vector3(1.631,.121,.162),GLOW_WARM,.36,.829)
				_stick(post-Y*.378,post+Z*1.836-Y*2.716,.154,.2,GLOSS)
	# Vent headers loop back to the pump gallery over the service walk.
	for s:float in PAIR:
		var side:=X*s
		var point:=side*8.136+Z*(SHUTTER+.839)
		_cyl(point-Y*8.346,point+Y*6.042,.231,PISTON,11)
		_cyl(point+Y*6.042,point+Y*6.042+side*8.71,.231,PISTON,11)
		_box(point+Y*6.042,Vector3(.612,.598,.594),INK)
		for i in 5:
			var p:=point+Y*(5.409-2.278*i)
			_cyl(p-Y*.111,p+Y*.111,.291,STANCHION,11)
			_box(p-Z*.449,Vector3(.291,.164,.828),GLOSS)
			if _tier>0:
				_cyl(p-Y*.042,p+Y*.042,.313,ALLOY,12)
				_box(p-X*.413*s,Vector3(.986,.091,.109),ALLOY)
		if _tier>0:
			_cyl(point-side*.536-Y*7.683,point-side*.536+Y*6.279,.086,ALLOY,8)
			_cyl(point-side*.536+Y*6.279,point+side*8.79+Y*6.279,.086,ALLOY,8)
	# The receiver and the hall are separated by a full foundation.
	_face(Z*SHUTTER-Y*5.475,X*7.68,Y*10.979,SEAL)
	_box(Vector3(.0,-.712,SHUTTER+.511),Vector3(8.16,1.127,1.044),STANCHION)
	_face(Vector3(.0,-.381,SHUTTER+1.044),X*7.94,Y*.103,FROST,.43,.74)

func _shaft()->void:
	# Two lower service decks and a pipe chase cross the open well below
	# the gangway. Vertical risers can be followed to their manifolds.
	for y:float in [-4.73,-8.319]:
		var a:=Vector3(.0,y,-3.235)
		_box(a,Vector3(48.684,.299,1.666),GLOSS,PIER_STEEL)
		_box(a-Z*.84,Vector3(48.739,.373,.122),PISTON)
		_face(a+Z*.839,X*48.684,Y*.138,BRASS)
		for j in 13:
			var p:=a+X*(j-6)*3.747+Z*.767
			_box(p+Y*.523,Vector3(.096,1.137,.092),STANCHION)
			_box(p+Y*.851,Vector3(.136,.226,.133),CLEAR,.37,.59)
			if j%2==1:
				_box(p+Y*.451-Z*.719,Vector3(2.241,.639,.757),SEAL)
				_face(p+Y*.585-Z*.333,X*1.983,Y*.092,FROST,.38,.79)
		_box(a+Y*1.06+Z*.766,Vector3(48.73,.079,.096),OCHRE)
	for s:float in PAIR:
		var side:=X*s
		for i in 3:
			var p:=side*(10.18+i*4.78)+Z*.488
			_cyl(p-Y*11.,p+Y*2.21,1.517,STANCHION if i==1 else PUMP,16)
			_cyl(p+Y*2.211,p+Y*2.898,1.516,GLOSS,16,1.04)
			_cyl(p+Y*2.897,p+Y*3.211,1.039,SEAL,13)
			for j in 5:
				var band:=p+Y*(2.14-j*2.487)
				_cyl(band-Y*.081,band+Y*.082,1.592,INK if j!=1 else OCHRE,16)
			_cyl(p+Y*3.196,p+Y*9.573,.429,PISTON,11)
			_cyl(p+Y*9.48-Z*7.99,p+Y*9.48,.462,PISTON,11)
			_box(p+Y*9.469,Vector3(1.146,1.227,1.239),SEAL)
			_box(p+Y*1.236-side*1.513,Vector3(.136,.926,1.028),SEAL)
			_print(p+Y*1.236-side*1.592,Z*s,Y,["03","04","05"][i],.443,LETTER)
			if _tier>0:
				for j in 4:
					var flange:=p+Y*(3.529+j*1.855)
					_cyl(flange-Y*.104,flange+Y*.105,.553,SEAL,12)
					_cyl(flange-Y*.026,flange+Y*.027,.564,ALLOY,12)
				for j in 2:
					var tube:=p-side*1.582+Z*(j*1.937-.9685)
					_cyl(tube-Y*9.,tube+Y*1.911,.128,ALLOY,9)
					_cyl(tube+Y*1.914,tube+Y*1.914+side*.661,.129,ALLOY,9)
		for j in 2:
			var line:=side*(3.329+j*3.421)-Y*(6.441+.346*j)
			_cyl(line-Z*7.932,line+Z*9.14,.429,PISTON if j==0 else CAST,12)
			for i in 5:
				var end:=line+Z*(i-2)*3.257
				_cyl(end,end+Z*.213,.546,SEAL,10)
		_box(side*8.336-Y*3.848-Z*1.743,Vector3(.631,11.298,.695),SEAL)
		_box(side*8.336-Y*.608,Vector3(1.083,.398,14.399),GLOSS)
		_stick(side*8.333-Y*.679-Z*1.743,side*12.339-Y*4.672-Z*1.743,.397,.397,STANCHION)

func _throat()->void:
	# Four inspection frames share the geometry, spacing and lamp colours
	# visible through the glass looking back from the weighbridge.
	var mid:=Z*(SHUTTER+LOCK)*.5
	_box(mid-Y*.141,Vector3(7.375,.262,5.28),SEAL)
	_box(mid+Y*5.782,Vector3(7.377,.234,5.28),STANCHION)
	for s:float in PAIR:
		var side:=X*s
		_box(mid+side*3.591+Y*2.811,Vector3(.168,5.673,5.298),Color("577466"))
		_box(mid+side*2.982+Y*.392+Z*.431,Vector3(1.18,.798,6.195),SEAL)
		_box(mid+side*2.966+Y*.817+Z*.431,Vector3(1.273,.085,6.198),GLOSS)
		_box(mid+side*2.331+Y*.53+Z*.424,Vector3(.073,.118,6.183),OCHRE)
		_box(mid+side*1.898+Y*.158+Z*.438,Vector3(.139,.312,6.197),GLOSS)
		_box(mid+side*1.898+Y*.311+Z*.438,Vector3(.156,.061,6.194),ALLOY,BRUSHED)
		_box(mid+side*1.901+Y*.475+Z*3.107,Vector3(.194,.961,.276),SEAL)
		_box(mid+side*1.901+Y*.793+Z*3.227,Vector3(.137,.328,.085),CLEAR,.44,.936)
		_face(mid+side*2.216+Y*.003,X*.144,-Z*5.263,OCHRE)
		_face(mid+side*1.603+Y*.004,X*.083,-Z*5.263,GOLD)
		for j in 3:
			var p:=mid+Z*(1.457-j*1.488)+side*3.449
			_face(p+Y*2.568,Z*1.186*s,Y*3.216,STANCHION)
			_face(p+Y*2.735-side*.031,Z*.991*s,Y*1.975,GLASS,GLASS_PANEL)
			_face(p+Y*2.207-side*.043,Z*.966*s,Y*.096,LACED)
			_box(p+Y*1.289-side*.096,Vector3(.172,.519,.921),INK)
			for k in 4:
				_face(p+Y*(1.118+k*.109)-side*.187,Z*.764*s,Y*.056,GLOSS)
			if _tier>0:
				_box(p+Y*4.68-side*.098,Vector3(.279,.552,.983),GLOSS)
				_face(p+Y*4.68-side*.247,Z*.768*s,Y*.39,INK)
				for k in 6:_face(p+Y*4.68-side*.254+Z*(k-2.5)*.128,Z*.071*s,Y*.364,ALLOY)
				_box(p+Y*1.06-side*.817,Vector3(.563,.396,.761),GLOSS)
				_box(p+Y*1.08-side*1.068,Vector3(.092,.21,.588),INK)
				_box(p+Y*1.114-side*1.122,Vector3(.024,.104,.379),FROST,.32,.66)
	# Subdivide the floor at the lighting stations so even the low preset
	# has local reflected colour and pool falloff to either side.
	for j in 5:
		for i in 4:
			var q:=Vector3((i-1.5)*1.84,.0,SHUTTER-(j+.5)*1.056)
			_face(q,X*1.831,-Z*1.048,Color("79847e"),TILES)
	for j in 4:
		var p:=Z*(SHUTTER-.44-j*1.488)
		_box(p+Y*5.49,Vector3(7.286,.383,.449),SEAL)
		_box(p+Y*5.251,Vector3(3.07,.098,.277),FROST,.39,.958)
		_face(p+Y*.007,X*5.632,-Z*.242,ALLOY,BRUSHED)
		_face(p+Y*.009,X*3.581,-Z*.189,STANCHION)
		_face(p+Y*.011,X*1.97,-Z*.072,Color("a3aaa5"),BRUSHED)
		for s:float in PAIR:
			var side:=X*s
			var b:=p+side*3.331
			_box(b+Y*2.796,Vector3(.345,5.596,.334),INK)
			_box(b+Y*3.101-Z*.028,Vector3(.379,2.744,.637),STANCHION)
			_box(b+Y*3.101-Z*.028-side*.192,Vector3(.128,2.392,.447),FROST,.39,.832)
			_box(b+Y*3.013-Z*.026-side*.181,Vector3(.188,.104,.533),SEAL)
			_face(p+side*1.209+Y*.015,X*.347,-Z*.139,CLEAR,.3,.933)
			_box(p+side*1.899+Y*.494,Vector3(.181,.57,.208),SEAL)
			_box(p+side*1.899+Y*.782,Vector3(.189,.079,.221),LACED)
			if _tier>0:
				for t:float in PAIR:
					var joint:=b+Y*(3.124+t*1.321)-side*.17
					_box(joint,Vector3(.171,.201,.468),GLOSS)
					_cyl(joint+Z*.223,joint+Z*.267,.057,ZINC,7)
				for k in 4:
					_face(p+side*(.21+k*.178)+Y*.015,X*.089,-Z*.074,INK)
			if j==int(1.+s):_glow(b+Y*2.764-side*.333,FROST,1.17)
	for s:float in PAIR:
		_box(mid+X*1.898*s+Y*.697+Z*.331,Vector3(.103,.082,5.604),ALLOY,BRUSHED)
	_arrow(mid+Y*.014-Z*.176,-Z,.611,LETTER,.11)
	_arrow(mid+Y*.014+Z*.138,-Z,.611,LETTER,.11)
	var end:=Z*LOCK
	_box(end+Y*5.351,Vector3(7.38,.954,.781),STANCHION)
	_box(end+Y*4.916+Z*.071,Vector3(5.119,.143,.818),SEAL)
	_box(end+Y*4.858+Z*.215,Vector3(2.897,.095,.356),FROST,.31,.906)
	_face(end+Y*.009,X*4.232,-Z*.648,INK)
	_warning(end+Y*.012,4.215,-Z*.236,Y,18,OCHRE)
	for s:float in PAIR:
		var side:=X*s
		var p:=end+side*2.335
		_box(p+side*.612+Y*2.437,Vector3(1.475,4.874,.364),TEAL)
		_box(p+Y*2.437+Z*.185,Vector3(.409,4.874,.448),INK)
		_box(p+Y*2.434+Z*.418,Vector3(.26,4.396,.104),GLOSS)
		_face(p+Y*2.438+Z*.476,X*.103,Y*4.112,CLEAR,.17,.938)
		_box(p+Y*4.172+Z*.414,Vector3(.437,.302,.184),STANCHION)
		_face(p+Y*4.171+Z*.512,X*.257,Y*.111,PROBE,.24,.938)
		_box(p+Y*1.481+Z*.396,Vector3(.359,.637,.233),INK)
		_face(p+Y*1.539+Z*.516,X*.228,Y*.281,PUMP,SCREEN)
		_face(p+Y*1.337+Z*.516,X*.184,Y*.048,CLEAR,.41,.902)
		_glow(p+Y*2.199+Z*.508,PROBE,.852)
		if _tier>0:
			for j in 7:_face(p+Y*(j*.165+3.341)+side*.599+Z*.186,X*.633,Y*.099,SEAL)
			for j in 3:
				_box(p+Y*.091+side*.475+Z*.127*j,Vector3(.435,.182,.067),GLOSS)

func _advance()->void:
	# The first two cargo pairs and the short weigh plates are the same
	# size and distance from the doorway as their playable counterparts.
	_box(Vector3(.0,-.186,(LOCK+ATRIUM-6.)*.5),Vector3(31.827,.348,LOCK-ATRIUM+6.),SEAL)
	var run:=LOCK-ATRIUM+6.
	for j in 8:
		for i in 6:
			var p:=Vector3((i-2.5)*5.297,.0,LOCK-(j+.5)*run*.125)
			_face(p,X*5.271,-Z*(run*.125-.018),FLOOR)
	for s:float in PAIR:
		var a:=Z*LOCK+X*1.601*s
		_face(a+Y*.006-Z*4.039,X*.091,-Z*6.396,OCHRE)
		for d:float in [1.419,6.635]:
			_face(a+Y*.007-Z*d-X*.253*s,X*.39,-Z*.116,OCHRE)
		var tread:=Vector3(s*1.11,.006,ATRIUM-.73)
		_face(tread,X*.796,-Z*6.578,INK)
		for j in 5:
			var q:=tread+Z*(j-2)*1.308
			_face(q+Y*.002,X*.715,-Z*1.257,STEEL,PIER_STEEL)
			_face(q+Y*.004,X*.462,-Z*1.218,Color("555748"))
			if _tier:
				for sx:float in PAIR:
					for sz:float in PAIR:
						_face(q+X*sx*.284+Z*sz*.518+Y*.007,X*.043,-Z*.061,ZINC)
		var edge:=tread+X*s*.491
		_face(edge,X*.068,-Z*6.561,RUST)
		for z:float in [-2.883,.0,2.883]:_face(edge+Z*z+Y*.002,X*.068,-Z*.798,LETTER)
	for i in 2:
		var x:float=[-4.13,4.5][i]
		var z:float=ATRIUM+[1.56,.16][i]
		var w:float=[3.05,4.36][i]*.5
		var h:float=[1.17,1.16][i]
		var d:float=[1.56,1.68][i]-.089
		var root:=Vector3(x,.002,z)
		_face(root,X*(2.*w+.211),-Z*(d+.203),Color("383532"))
		for t:float in PAIR:
			var corner:=root+X*t*w
			_face(corner+Z*(d*.5+.129),X*.291,-Z*.043,LACED)
		for j in 2:
			var p:=Vector3(x+w*(j-.5),.0,z)
			_face(p+Y*.003,X*(w-.021),-Z*(d+.051),SEAL)
			var color:=SAGE if i==0 else RUST
			_case(p,w-.085,h,d,Color("827b6e") if i==1 else Color("6a6d5d"))
			var label:=p+Y*h*.554+Z*(d*.5+.079)
			_face(label,X*w*.477,Y*.374,color)
			_print(label+Z*.004,X,Y,[["K-07","B07-32"],["09-14","12-18"]][i][j],.102,LETTER)
			_face(label+Y*.445,X*w*.563,Y*.082,color)
			if _tier>0:
				for n in 3:_face(label+X*(w*.146+n*.039)+Z*.006,X*.022,Y*.164,LETTER)
				_face(p+Y*(h+.036),X*.79,-Z*.136,color)
	_box(Vector3(.0,4.991,LOCK-1.227),Vector3(31.899,.334,2.124),SEAL)
	_box(Vector3(.0,4.803,LOCK-1.734),Vector3(2.154,.114,.396),GLOW_WARM,.47,.836)
	_glow(Vector3(.0,4.743,LOCK-1.734),GLOW_WARM,1.06)

func _well_fence(a:Vector3,b:Vector3)->void:
	var length:=a.distance_to(b)
	var along:=(b-a)/length
	var n:=along.cross(Y)
	if n.z<.0 or a.x*n.x>.0:n=-n
	var count:=roundi(length/1.78)
	var pitch:=length/count
	_stick(a+Y*.164,b+Y*.164,.182,.304,SEAL)
	_stick(a+Y*.965,b+Y*.965,.145,.171,PISTON)
	_face((a+b)*.5+Y*.931+n*.078,along*length,Y*.039,LACED)
	_face((a+b)*.5+Y*.826+n*.011,along*length,Y*.081,SEAL)
	for i in count:
		var c:=a+along*(i+.5)*pitch
		_face(c+Y*.561,along*(pitch-.101),Y*.53,STANCHION)
		_face(c+Y*.558+n*.011,along*(pitch*.718),Y*.244,INK)
		if i%3==1:
			for j in 5:
				var v:=c+Y*.563+n*.024+along*((j-2)*pitch*.133)
				_face(v,along*(pitch*.064),Y*.154-along*.087,LACED)
		else:
			_face(c+Y*.556+n*.018,along*(pitch*.432),Y*.091,CLEAR,.37,.502)
		_box(a+along*i*pitch+Y*.571,Vector3(.114,.942,.134),CAST)
		_face(a+along*i*pitch+Y*.545+n*.079,along*.071,Y*.177,ZINC)
		if _tier>0:
			_stick(c-along*.43*pitch+Y*.774,c+along*.43*pitch+Y*.774,.043,.066,INK)
			_box(a+along*i*pitch+Y*.941,Vector3(.187,.193,.195),OXIDE)

func _hall()->void:
	# Model the view through the open leaves at full scale so the rails,
	# bridge cranes and suspended load keep their parallax on approach.
	var o:=Z*ATRIUM
	_box(o-Z*24.96-Y*.221,Vector3(31.83,.42,37.92),FLOOR)
	_face(o+Y*22.4-Z*17.337,X*31.96,Z*54.722,INK)
	_face(o+Y*11.2-Z*44.32,X*31.95,Y*22.441,Color("6d6a62"))
	for s:float in PAIR:
		var side:=X*s
		_face(o+side*15.91+Y*11.2-Z*17.337,Z*54.722*s,Y*22.441,Color("706d65"))
		_face(o+side*8.971+Y*2.447+Z*9.97,X*13.681,Y*4.912,CAST)
		_face(o+side*1.43-Y*.006-Z*17.51,X*.129,-Z*23.603,PISTON)
		_face(o+side*1.16-Y*.006-Z*17.51,X*.197,-Z*23.533,INK)
		_face(o+side*1.16-Y*.004-Z*17.51,X*.075,-Z*23.533,ALLOY)
		for z:float in [-5.69,-15.87,-18.15,-29.32]:
			_face(o+side*5.19+Y*.003+Z*z,X*7.04,-Z*.145,LACED)
		for row in [[-6.,-15.5],[-18.5,-29.]]:
			var a:Vector3=o+side*1.65+Z*row[0]
			var b:Vector3=o+side*1.65+Z*row[1]
			_well_fence(a,a+side*7.15)
			_well_fence(b,a)
			_well_fence(b+side*7.15,b)
			_well_fence(a+side*7.15,b+side*7.15)
			_face((a+b)*.5+side*3.575-Y*.002,X*7.15,b-a,BLACK)
		_box(o+side*15.214+Y*5.071-Z*17.02,Vector3(1.392,.389,54.348),SEAL)
		_box(o+side*15.287+Y*10.183-Z*17.02,Vector3(1.251,.578,54.313),PISTON)
		_box(o+side*14.687+Y*6.229-Z*17.02,Vector3(.087,.085,54.311),PISTON)
		_box(o+side*14.68+Y*13.145-Z*17.02,Vector3(.591,1.071,54.328),SEAL)
		var glaze:=Color("618486") if s>0. else Color("96775b")
		for j in 7:
			var pier:=o+side*15.51+Z*(6.125-j*7.911)
			_box(pier+Y*7.336,Vector3(.578,14.658,.675),GLOSS)
			_face(pier+Y*7.421-Z*3.944,Z*6.895*s,Y*3.165,glaze,GLASS_PANEL,.166)
			_face(pier+Y*2.369-Z*3.944,Z*5.889*s,Y*2.591,glaze,GLASS_PANEL,.192)
			_face(pier+Y*7.682-Z*3.944-side*.054,Z*7.731*s,Y*.148,SEAL)
			_box(pier+Y*4.788-Z*3.944-side*.511,Vector3(.408,.156,2.487),GLOW_WARM,.35,.817)
			var jamb:=pier-side*.417
			_face(jamb+Y*3.317,Z*.423*s,Y*2.927,INK)
			_face(jamb+Y*3.538,Z*.163*s,Y*1.701,CLEAR,.39,.651)
			_box(jamb+Y*5.166-Z*4.01-side*.586,Vector3(.184,.106,7.984),RUST)
			_face(jamb+Y*8.837-Z*3.974,Z*7.463*s,Y*.134,LACED)
			_face(jamb+Y*8.167-Z*3.974,Z*7.463*s,Y*.072,STANCHION)
			for k in 3:
				var bar:=pier-Z*(2.+k*1.89)-side*.075
				_face(bar+Y*7.421,Z*.127*s,Y*3.176,INK)
				_face(bar+Y*2.369,Z*.115*s,Y*2.656,STANCHION)
				_face(bar+Y*5.734-side*.808,Z*.095*s,Y*1.085,SEAL)
			if _tier>0:
				_box(pier+Y*4.821-Z*3.944-side*.539,Vector3(.558,.213,2.752),SEAL)
				_box(pier+Y*4.684-Z*3.944-side*.539,Vector3(.42,.081,2.621),GLOW_WARM,.33,.871)
				_stick(pier+Y*3.328,pier+Y*4.968-side*1.317,.24,.245,SEAL)
				_stick(pier+Y*11.814,pier+Y*13.112-side*1.546,.346,.393,STANCHION)
		for z:float in [-10.75,-23.75]:
			var girder:=o+Y*14.47+Z*(z+3.317*s)
			_box(girder,Vector3(28.05,1.27,.713),PISTON)
			_box(girder+Y*.598,Vector3(28.32,.141,.977),OXIDE)
			_box(girder-Y*.598,Vector3(28.32,.141,.977),OXIDE)
			_face(girder+Z*.364-Y*.264,X*27.71,Y*.088,LACED)
			_print(girder+X*7.623+Y*.077+Z*.367,X,Y,"24 t" if z> -20. else "80 t",.532,LETTER)
			for x:float in [-8.54,-2.05,4.43,10.48]:
				_box(girder+X*x-Y*.819,Vector3(1.117,.207,.526),GLOW_WARM,.43,.831)
			if _tier:
				for k in 13:_box(girder+Z*.367+X*(k-6)*2.263,Vector3(.077,1.071,.113),Color("af4b38"))
	for z:float in [-4.87,-13.07,-21.42,-28.17]:
		_arrow(o+Z*z+Y*.009,-Z,.524,LACED)
		_arrow(o+Z*(z-.52)+Y*.009,-Z,.524,LACED)
	_case(o+Vector3(.82,.0,-16.82),1.48,1.15,1.44,PINE)
	_case(o+Vector3(11.53,.0,-9.48),2.05,1.14,2.11,SAGE)
	_case(o+Vector3(-2.97,.0,-32.58),4.11,1.14,1.21,OAK)
	for block in [[-9.56,5.83,.18,2.25,7.79],[10.15,2.44,-1.42,3.66,2.59],[-11.19,2.62,-13.23,2.35,3.56],
		[11.19,3.7,-22.5,2.27,5.33],[6.16,2.67,-32.6,5.76,2.72],[.16,6.52,-37.91,2.24,3.98]]:
		var p:=o+Vector3(block[0],block[1]*.5,block[2])
		_box(p,Vector3(block[3],block[1],block[4]),SEAL)
		_face(p+Z*block[4]*.506,X*(block[3]-.27),Y*(block[1]-.428),CAST)
		_face(p+Z*block[4]*.514,X*(block[3]-.52),Y*(block[1]-.756),STANCHION)
		_face(p+Z*block[4]*.519,X*(block[3]-.897),Y*.171,LACED)
		var inside:=-X*signf(p.x)
		var inner:Vector3=p+inside*(block[3]*.501)
		_face(inner,Z*(signf(p.x)*(block[4]-.427)),Y*(block[1]-.591),GLOSS)
		_face(inner+inside*.017,Z*(signf(p.x)*(block[4]-.569)),Y*(block[1]-.763),STANCHION)
		_face(inner+inside*.031,Z*(signf(p.x)*(block[4]-.641)),Y*.151,PISTON)
		for i in 3:
			var stripe:Vector3=inner+Z*(i-1)*block[4]*.231+inside*.057
			_face(stripe+Y*.543,Z*.139*signf(p.x),Y*.48,LACED)
		if _tier>0:
			for k in 7:_face(p+Z*block[4]*.517+Y*(k-3)*block[1]*.109,X*(block[3]-.66),Y*.095,INK)
	# First pickup is at the bottom of its stroke upon entering the hall.
	var load_at:=o+Vector3(-5.225,5.96,-10.75)
	_box(load_at,Vector3(2.71,2.76,6.15),Color("864334"))
	_box(load_at+Y*1.552,Vector3(2.81,.354,6.533),SEAL)
	_box(load_at-Y*1.423,Vector3(2.546,.143,6.133),STANCHION)
	_print(load_at+X*1.361,-Z,Y,"24 t",.437,LETTER)
	for s:float in PAIR:
		_box(load_at+X*1.264*s,Vector3(.181,2.757,6.318),OXIDE)
		_box(load_at+X*.662*s+Z*3.099,Vector3(.079,2.737,.094),ALLOY)
		for t:float in PAIR:
			var cord:=load_at+Vector3(1.177*s,1.597,2.866*t)
			_stick(cord,o+Vector3(-5.225+2.508*s,12.271,-10.75+3.296*t),.076,.082,INK)
			_box(cord,Vector3(.422,.812,.435),PISTON)
	if _tier>0:
		for i in 14:_box(load_at+Z*(i-6.5)*.409+X*1.361,Vector3(.067,2.657,.096),PISTON)
		for i in 5:_box(load_at+Z*(i-2)*1.12-Y*1.491,Vector3(2.39,.177,.163),SEAL)
	var back:=o-Z*44.32
	_box(back+Vector3(-4.55,1.819,.413),Vector3(5.52,3.638,.837),SEAL)
	for s:float in PAIR:
		var post:=back+X*(-4.55+2.63*s)+Y*1.817+Z*.894
		_box(post,Vector3(.431,3.624,.496),INK)
		_face(post+Z*.251,X*.186,Y*2.653,CLEAR,.41,.61)
		_face(back+Vector3(-4.55+s*1.236,1.818,.854),X*2.386,Y*3.423,GLOSS)
		_face(back+Vector3(-4.55+s*1.236,2.176,.879),X*1.737,Y*1.36,INK)
		_face(back+Vector3(-4.55+s*1.236,2.176,.891),X*1.551,Y*1.13,GLASS,GLASS_PANEL)
		_face(back+Vector3(-4.55+s*1.236,.644,.877),X*1.947,Y*.183,PISTON)
	_box(back+Vector3(.68,4.283,1.048),Vector3(2.028,1.837,.521),OXIDE)
	_print(back+Vector3(.68,4.283,1.32),X,Y,"08",.733,LETTER)
	_box(back+Y*5.079-X*6.04+Z*1.212,Vector3(17.73,.405,2.421),STANCHION)
	_face(back+Vector3(-5.92,7.526,.379),X*12.64,Y*2.606,GLASS,GLASS_PANEL)
	for j in 7:_face(back+Vector3(-5.92+(j-3)*1.948,7.526,.407),X*.128,Y*2.606,INK)
	_box(back+Vector3(-4.55,4.16,.444),Vector3(7.372,.963,.652),SAGE)
	_print(back+Vector3(-6.979,4.161,.777),X,Y,"B2",.594,PROBE)
	_face(back+Vector3(7.73,3.45,.399),X*9.78,Y*6.899,SEAL)
	_print(back+Vector3(7.73,5.15,.409),X,Y,"04",1.29,LACED)
	for s:float in PAIR:
		var jamb:=back+X*(7.73+s*4.917)+Y*3.47+Z*.623
		_box(jamb,Vector3(.354,6.925,.641),GLOSS)
		_face(jamb+Z*.346,X*.137,Y*4.37,LACED,.31,.521)
		_box(back+X*13.33*s+Y*7.379+Z*.351,Vector3(.869,14.778,.694),STANCHION)
	_box(back+Y*10.645+Z*.893,Vector3(31.77,.414,1.768),SEAL)
	for i in 10:
		var p:=back+X*(i-4.5)*3.157+Y*11.229+Z*1.701
		_face(p,X*.137,Y*1.101,SEAL)
	_face(back+Y*11.77+Z*1.699,X*31.49,Y*.129,GLOSS)
	if _tier>0:
		for i in 8:
			_face(back+Vector3(7.719,1.18+i*.453,.431),X*9.724,Y*.083,INK)
		for i in 8:
			var q:=back+X*(i-3.5)*4.128+Y*10.488+Z*1.03
			_stick(q+Z*.596,q-Y*1.818-Z*.709,.172,.185,STANCHION)
	_face(back+Y*15.604+Z*.038,X*30.83,Y*.476,PISTON)
	for k in 3:
		_face(back+Vector3(.0,13.061+.418*k,.602),X*31.759,Y*.183,PISTON if k==1 else GLOSS)
	for j in 5:
		var fan:=back+Vector3((j-2)*6.11,17.979,.218)
		_cyl(fan,fan+Z*.114,1.562,INK,11)
		_face(fan-Y*1.987,X*4.39,Y*.181,LACED,.44,.581)
		for k in 5:
			var d:=Y.rotated(Z,TAU*k/5.)
			_face(fan+d*.853+Z*.134,d*1.164,d.cross(Z)*.474+Y*.12,CAST)
