## From the cot aisle either door reaches the ward's workroom. The end
## window looks onto the same launch as the open door and pier.
extends "res://world/passage_decks.gd"
const COAST:=Color("296368")
const INSET:=Color("a8b9ac")
const LIGHT_BLUE:=Color("abdae1")

func _cross(p:Vector3,u:Vector3,v:Vector3,tone:Color)->void:
	_face(p,u,v*.32,tone)
	_face(p+u.cross(v).normalized()*.002,u*.32,v,tone)

func _workroom_entry(z:float)->void:
	_deck(-8.7,-.3,z-1.372,z+1.372)
	var p:=Vector3(-5.,0.,z)
	_box(p+Y*3.593,Vector3(.232,1.173,2.96),PLASTER)
	_box(p+Y*3.053,Vector3(.531,.223,3.201),PINE)
	_box(p+Y*2.935,Vector3(.315,.082,2.819),TIN,.67)
	_box(p+Y*2.892,Vector3(.251,.026,1.854),FROST,.21,.91)
	_halo(p+Y*2.831,FROST,1.103)
	for s:float in RUNS:
		var a:=p+Z*1.451*s
		_box(a+Y*1.484,Vector3(.477,2.97,.133),COAST)
		_box(a+Y*.492,Vector3(.496,.924,.147),TIN,.51)
		_box(a+Y*2.358+X*.239,Vector3(.071,.77,.126),DARK_BLUE)
		_box(a+Y*2.358+X*.277,Vector3(.027,.66,.073),GREENLIT,.03,.69)
		var strip:=p+Z*1.316*s+X*1.529
		_box(strip+Y*.004,Vector3(3.035,.009,.083),PINE)
		_box(strip+Y*.004-Z*.081*s,Vector3(3.035,.009,.022),LIGHT)
	# A small double-sided sign projects where it can be seen at a grazing
	# angle down the ward, without closing either of the wide portals.
	var sign:=p+Vector3(.779,2.746,-1.407)
	_box(sign,Vector3(1.259,.518,.11),COAST)
	_box(sign-X*.673,Vector3(.179,.447,.175),PINE)
	for s:float in RUNS:
		var face:=sign+Z*.059*s
		_cross(face-X*.4*s,X*.309*s,Y*.309,PEARL)
		_print(face+X*.188*s,X*s,Y,"02" if z> -5. else "01",.267)
		_face(face-Y*.211,X*1.16,Y*.027,FROST,.21,.68)

func _sideboard()->void:
	# Stainless worktop, sink with return tap and two over-counter presses.
	var p:=Vector3(-10.885,0.,-5.001)
	_reserve(p,.997,6.975)
	_box(p+Y*.483,Vector3(.917,.962,6.76),PINE)
	_box(p+Y*.988,Vector3(.991,.091,6.88),COAT,.56)
	_box(p+Y*1.175-X*.403,Vector3(.11,.399,6.976),LINEN)
	for i in 8:
		var a:=p+Z*.827*(i-3.5)
		_box(a+X*.461+Y*.551,Vector3(.076,.767,.809),INSET if i%2 else LINEN)
		_box(a+X*.523+Y*.811,Vector3(.065,.029,.356),TIN,.68)
		if i in [2,3]:continue
		_box(a+Y*2.465-X*.123,Vector3(.672,1.28,.828),ASH)
		_box(a+Y*2.463+X*.215,Vector3(.048,1.232,.773),LINEN)
		_box(a+Y*2.085+X*.246-Z*.301,Vector3(.061,.237,.027),METAL,.674)
		_box(a+Y*1.819+X*.165,Vector3(.123,.052,.738),FROST,.25,.77)
		if i%2==0:_halo(a+Y*1.765+X*.23,FROST,.638)
		for j in 3:
			var at:=a+Y*1.032+Z*(j-1)*.21
			if (j+i)%4==0:continue
			var h:=.314 if j%2 else .193
			_cyl(at,at+Y*h,.082,PLY if i%3 else INSET,8)
			_cyl(at+Y*h,at+Y*(h+.056),.071,PEARL,8)
			_cyl(at+Y*.063,at+Y*.173,.085,LINEN,8)
	var basin:=p-Z*.848+Y*1.047
	_chamfer(basin,Vector3(.783,.137,1.369),.123,.054,METAL,.729)
	_box(basin+Y*.066,Vector3(.641,.023,1.213),ASH,.744)
	_cyl(basin+Y*.077,basin+Y*.085,.086,TIN)
	var tap:=basin-X*.362
	_tube([tap,tap+Y*.374,tap+X*.031+Y*.411,tap+X*.292+Y*.411,tap+X*.337+Y*.361,tap+X*.337+Y*.273],Z,.029,ZINC,8)
	for s:float in RUNS:
		var handle:=tap+Z*s*.246
		_cyl(handle,handle+Y*.176,.04,STEEL)
		_box(handle+Y*.184,Vector3(.089,.057,.195),LACQUER if s>.0 else PETROL)
	var shelf:=p+Y*2.513-Z*.823-X*.181
	_box(shelf,Vector3(.445,1.271,1.545),COAST)
	_cross(shelf+X*.224,-Z*.579,Y*.579,PEARL)

func _berth_chart()->void:
	# Framed quay plan. Follow the amber line past the smaller launch
	# finger to the berth marked with the same number as the doors.
	var plate:=Vector3(-5.139,2.137,-6.061)
	_box(plate,Vector3(.078,1.621,3.239),PINE)
	var board:=plate-X*.044
	_face(board,Z*3.108,Y*1.487,INSET)
	var map:=board-X*.009-Z*.422
	_face(map,Z*2.174,Y*1.366,COAST)
	for i in 12:_face(map-X*.003+Z*.17*(i-5.5),Z*.007,Y*1.336,SURGICAL)
	for j in 7:_face(map-X*.003+Y*.178*(j-3),Z*2.162,Y*.007,SURGICAL)
	var plan:=map-X*.007
	for s:float in RUNS:
		_face(plan+Y*.533*s,Z*2.117,Y*.184,INSET)
		for i in 4:_face(plan+Y*.41*s+Z*.487*(i-1.5),Z*.293,Y*.145,INSET)
	_face(plan+Z*.817,Z*.479,Y*.706,LINEN)
	_face(plan+Z*.173,Z*.833,Y*.095,LINEN)
	_face(plan-Z*.094+Y*.212,Z*.669,Y*.084,LINEN)
	for i in 2:_face(plan+Y*.111+Z*(i*.223-.182),Z*.041,Y*.184,LINEN)
	for i in 10:_face(plan-X*.008+Z*(.559-.156*i)-Y*.11,Z*.116,Y*.027,OCHRE)
	_rim(plan-X*.017-Z*.487-Y*.109,X,.097,.021,OCHRE,12)
	var label:=board-X*.018+Z*1.095
	_face(label+Y*.362,Z*.736,Y*.496,COAST)
	_print(label+Y*.371-X*.007,Z,Y,"01",.316)
	for i in 7:
		var sheet:=label+Y*(.027-.086*i)
		_face(sheet,Z*.692,Y*.064,LINEN)
		_face(sheet-X*.007-Z*.068,Z*.511,Y*.011,COAT)
		_face(sheet-X*.007+Z*.261,Z*.062,Y*.052,RAIL if i==1 else JADE)

func _nurse_island()->void:
	var p:=Vector3(-7.542,.0,-5.928)
	_reserve(p,1.802,2.987)
	_chamfer(p+Y*.486,Vector3(1.612,.962,2.817),.123,.061,JADE)
	_chamfer(p+Y*1.012,Vector3(1.778,.119,2.972),.144,.042,LINEN,.612)
	_box(p+Y*.132,Vector3(1.631,.233,2.837),PINE)
	for s:float in RUNS:
		for j in 3:
			var q:=p+X*s*.815+Z*(j-1)*.866
			_box(q+Y*.571,Vector3(.044,.661,.842),COAT)
			_box(q+Y*.817+X*s*.043,Vector3(.066,.056,.394),TIN,.71)
		var g:=p+Z*.557*s+Y*1.507
		_box(g-Y*.411,Vector3(.684,.064,.514),ASH)
		_box(g-Y*.212,Vector3(.109,.512,.106),TIN)
		_box(g,Vector3(.111,.64,1.043),INK)
		_face(g-X*.058,Z*.965,Y*.552,DARK_BLUE,INSTRUMENT,.283)
		_box(g+X*.074,Vector3(.103,.514,.789),GRAPHITE)
		_box(g+X*.129+Y*.134,Vector3(.02,.027,.508),COAT)
		_box(g+X*.129-Y*.138-Z*.281,Vector3(.023,.039,.055),GREENLIT,.21,.61)
	_halo(p+Y*1.474-X*.169,LIGHT_BLUE,.65)
	var keyboard:=p-X*.519+Y*1.105+Z*.026
	_box(keyboard,Vector3(.344,.052,.817),STEEL)
	for i in 5:
		for j in 11:_box(keyboard+Vector3((i-2)*.066,.034,(j-5)*.069),Vector3(.055,.024,.059),GRAPHITE)
	# A signed chart, a thermos and the same enamel mug as the booth.
	var pad:=p+Vector3(.494,1.091,.757)
	_box(pad,Vector3(.589,.053,.824),PLY)
	_box(pad+Y*.035,Vector3(.529,.027,.74),LINEN)
	_box(pad+Y*.053-Z*.324,Vector3(.213,.042,.084),METAL,.679)
	for i in 8:
		_face(pad+Y*.053+Z*(i-4)*.066,X*(.379 if i%3 else .227),-Z*.009,COAT)
	_box(pad+Y*.069+X*.22,Vector3(.029,.039,.401),DARK_BLUE)
	var mug:=p+Vector3(.503,1.072,-.073)
	_cyl(mug,mug+Y*.161,.082,PEARL,12)
	_cyl(mug+Y*.031,mug+Y*.073,.083,PETROL,12)
	_cyl(mug+Y*.161,mug+Y*.168,.072,PLY,12)
	_rim(mug+Y*.083-X*.082,Z,.058,.011,LINEN,10)
	_cyl(mug-Z*.277,mug-Z*.277+Y*.35,.088,COAST,10)
	_cyl(mug-Z*.277+Y*.331,mug-Z*.277+Y*.411,.089,TIN,10)
	_trolley(Vector3(-5.685,0.,-6.663))
	_reserve(Vector3(-5.685,0.,-6.663),.797,.558)

func _supply_wall()->void:
	var rear:=Vector3(-8.266,0.,-.126)
	_box(rear+Y*2.079,Vector3(6.688,4.207,.252),PLASTER)
	_box(rear+Y*.698-Z*.159,Vector3(6.663,1.397,.078),PINE)
	_reserve(rear-Z*.38,6.78,1.059)
	for j in 6:
		var q:=rear+X*(j-2.5)*.981-Z*.567
		_box(q+Y*1.359,Vector3(.957,2.718,.679),JADE)
		_box(q+Y*1.436-Z*.353,Vector3(.901,2.446,.065),INSET if j%3 else SURGICAL)
		_box(q+Y*1.38-Z*.404+X*.274,Vector3(.096,.471,.057),ASH)
		_box(q+Y*2.061-Z*.393,Vector3(.501,.222,.031),PINE)
		_print(q+Y*2.049-Z*.413,-X,Y,"0"+str(j+1),.126)
		for i in 6:_box(q+Y*(.418+i*.053)-Z*.399,Vector3(.494,.016,.022),ASH)
		if j%2:_case(q+Y*2.721,.824,.384,.587,TARP)
	for x:float in [-10.902,-10.363]:
		var q:=Vector3(x,.0,-10.834)
		_oxygen(q)
		_reserve(q,.457,.457)
	# A timber-backed kit bench against the rear of the original ward.
	_reserve(Vector3(.0,0.,4.451),8.538,1.007)
	for j in 4:
		var at:=Vector3(2.066*(j-1.5),0.,4.473)
		_box(at+Y*.574,Vector3(2.001,1.149,.869),COAT)
		_box(at+Y*1.189,Vector3(2.032,.085,.946),LINEN)
		_box(at+Y*2.276+Z*.405,Vector3(1.999,1.932,.161),ASH)
		for s:float in RUNS:
			var a:=at+X*s*.447
			_box(a+Y*.621-Z*.439,Vector3(.874,.784,.06),INSET)
			_box(a+Y*.881-Z*.488,Vector3(.364,.043,.058),STEEL)
			_box(a+Y*2.386+Z*.269,Vector3(.714,1.508,.175),PINE)
			_box(a+Y*2.75+Z*.169,Vector3(.367,.051,.031),LINEN)
			_box(a+Y*2.16+Z*.171,Vector3(.435,.435,.044),COAT)
		_case(at+Y*1.233,1.126,.371,.533,JADE if j%2 else ASH)

func _ward_porthole()->void:
	# The large outward-facing window has a deep sill and external hood.
	# Leave the actual panes open so the entire waterway remains visible.
	var p:=Vector3(-8.282,0.,-11.981)
	_box(p+Y*.476,Vector3(6.617,.995,.232),PINE)
	_box(p+Y*.974,Vector3(6.631,.093,.529),METAL,.53)
	_box(p+Y*3.732,Vector3(6.618,1.027,.248),PLASTER)
	_box(p+Y*3.191,Vector3(6.627,.115,.397),STEEL)
	_box(p+Y*3.674-Z*.544,Vector3(6.81,.132,1.423),PINE)
	for j in 5:
		var mullion:=p+X*(j-2)*1.597
		_box(mullion+Y*2.069,Vector3(.093,2.281,.192),STEEL)
		_box(mullion+Y*2.069+Z*.093,Vector3(.039,2.27,.037),COAT,.453)
		_stick(mullion+Y*3.629-Z*1.177,mullion+Y*3.006,.063,.065,STEEL)
	for j in 3:_box(p+Y*(3.034-.093*j)-Z*.082,Vector3(6.351,.044,.14),TIN)
	_box(p+Y*1.151,Vector3(6.416,.042,.098),METAL)
	_box(Vector3(-11.502,2.11,-6.042),Vector3(.237,4.237,12.094),PLASTER)
	_box(Vector3(-8.259,4.086,-6.05),Vector3(6.517,.277,12.063),COAT)
	for i in 11:_box(Vector3(-8.259,3.946,-.225-i*1.166),Vector3(6.517,.027,.037),METAL)
	for i in 3:
		var yoke:=Vector3(-8.18,3.717,-2.601-3.494*i)
		_track_light(yoke,2.552)
		_halo(yoke-Y*.231,FROST,1.669)

func duty_station()->ArrayMesh:
	_deck(-2.223,2.217,-13.184,4.89)
	_deck(-4.689,4.689,2.377,4.89)
	_deck(-11.332,-5.204,-11.676,-.355)
	_reserve(Vector3(2.337,0.,-3.571),.518,.625)
	_box(Vector3(-8.236,-.137,-6.014),Vector3(6.471,.275,12.017),Color("96a49d"),.505)
	_box(Vector3(-8.288,-.748,-6.12),Vector3(6.53,1.111,12.229),STEEL)
	_ward_porthole()
	_sideboard()
	_nurse_island()
	_berth_chart()
	_supply_wall()
	for z:float in [-2.5,-9.6]:_workroom_entry(z)
	for i in 5:_halo(Vector3(.0,3.523,2.7-3.17*i),FROST,1.271)
	# Match the marine pennant on the RHIB chart and the gantry berth.
	_berth(Vector3(.0,3.416,-11.691),1.)
	return _out()

func _berth(center:Vector3,scale:float)->void:
	_box(center,Vector3(2.394,.598,.089)*scale,COAST)
	var face:=center+Z*.049*scale
	var p:=face-X*.658*scale
	var u:=X*scale
	var v:=Y*scale
	_quad(p-u*.381,p+u*.397,p+u*.278-v*.136,p-u*.238-v*.136,PEARL,.18,.31)
	_quad(p-u*.187,p+u*.156,p+u*.061+v*.163,p-u*.154+v*.163,PEARL,.17,.37)
	_face(p-v*.187,u*.791,v*.031,LIGHT_BLUE,.36,.64)
	_print(face+u*.137,X,Y,"01",.361*scale)
	_arrow(face+u*.831,u*.438,v*.445,FROST,.478)
	_halo(center+Z*.166*scale,LIGHT_BLUE,scale*.741)

func _finger(left:float,right:float,far:float,near:float)->void:
	var w:=right-left
	var d:=near-far
	var c:=Vector3((left+right)*.5,.0,(far+near)*.5)
	_box(c-Y*.226,Vector3(w,.344,d),STEEL)
	var count:=ceili(d/.333)
	for j in count:
		var a:=c-Z*((j+.5)/count-.5)*d
		_box(a-Y*.048,Vector3(w,.096,d/count-.006),Color("886e53").darkened(.027*((j*5)%7)),.347)
		for s:float in RUNS:
			_box(a+X*s*(w*.5-.204)+Y*.003,Vector3(.041,.008,.041),ASH)
	for s:float in RUNS:
		var side:=c+X*s*(w*.5-.113)
		_box(side-Y*.246,Vector3(.204,.394,d),ASH)
		_box(side+Y*.006,Vector3(.077,.013,d),GOLD,.19)
		for j in ceili(d/3.):
			var pile:=side+Z*(((j+.5)/ceili(d/3.))-.5)*d
			_cyl(pile-Y*2.428,pile-Y*.146,.186,PLY)

func _davit()->void:
	var leg:=Vector3(-5.62,.0,-22.154)
	_reserve(leg,.944,.948)
	_cyl(leg,leg+Y*.445,.447,STEEL,10)
	_cyl(leg+Y*.397,leg+Y*.61,.414,OCHRE,10,.291)
	_cyl(leg+Y*.517,leg+Y*3.857,.222,LACQUER,10)
	var pin:=leg+Y*3.647
	var end:=pin+X*1.976+Y*.772-Z*1.981
	_stick(pin,end,.316,.391,LACQUER)
	_stick(pin-Y*.937,pin.lerp(end,.579)-Y*.137,.155,.176,ASH)
	_stick(pin+Y*.34,end+Y*.368,.059,.066,GRIME)
	for i in 4:
		var paint:=pin.lerp(end,i*.219)
		_stick(paint,paint+(end-pin)*.086,.325,.414,LINEN)
	_cyl(end-X*.212,end+X*.23,.293,GRAPHITE,12)
	_cyl(end+X*.229,end+X*.306,.221,OCHRE,10)
	var cable:=end-X*.092
	_cyl(cable,cable-Y*1.036,.026,GRIME,6)
	_box(cable-Y*1.129,Vector3(.261,.261,.261),OCHRE)
	_rim(cable-Y*1.395,Z,.163,.034,TIN)
	var reel:=leg+Y*1.28
	_cyl(reel,reel+X*.31,.29,ASH)
	_cyl(reel+X*.311,reel+X*.381,.328,RAIL)
	_cyl(reel+X*.38,reel+X*.416,.211,GRAPHITE)
	_lead(reel+X*.29-Y*.166,leg+X*.198+Y*.712,.458,.034,GRAPHITE)

func launch_walk()->ArrayMesh:
	_deck(-2.748,2.807,-30.637,-11.658)
	_reserve(Vector3(2.228,0.,-26.2),.965,1.442)
	for s:float in RUNS:
		_reserve(Vector3(1.42*s,.0,-30.29),.519,.447)
		for n in 5:_halo(Vector3(2.915*s,1.284,-12.531-4.17*n),BULB,.718)
		# A low quay wall joins the bearings to the original warehouses.
		_box(Vector3(19.16*s,-1.413,-63.54),Vector3(9.742,4.783,23.11),TIN)
		_box(Vector3(14.328*s,.893,-63.54),Vector3(.266,.217,23.177),STEEL)
		_halo(Vector3(13.665*s,4.547,-64.986),BULB,2.16)
		for j in 2:
			var beam:=Vector3(s*(8.842-.133*j),-.6+.2*j,-16.24-25.96*j)
			for k in 3:_box(beam+Y*(2.439+1.612*k),Vector3(.568,.406,.681),LINEN)
			_halo(beam+Y*9.194,FIRE,1.046)
	_berth(Vector3(.0,5.954,-15.973),1.638)
	for s:float in RUNS:_box(Vector3(s*1.656,6.575,-16.147),Vector3(.049,1.156,.048),GRIME)
	# Two crossovers separated by an open slip. Extend the west finger as
	# far as the bow to give an unobstructed side view of the launch.
	_deck(-6.253,-3.601,-36.06,-18.998)
	_deck(-6.253,-1.212,-22.711,-18.998)
	_deck(-6.253,-1.212,-29.093,-27.384)
	_finger(-6.428,-3.446,-36.241,-18.783)
	_finger(-3.446,-3.,-22.956,-18.783)
	_finger(-3.446,-3.,-29.211,-27.126)
	_rail(Vector3(-6.337,.0,-18.839),Vector3(-6.337,.0,-36.156),METAL,true)
	_rail(Vector3(-6.338,.0,-18.839),Vector3(-2.92,.0,-18.839),STEEL)
	_rail(Vector3(-6.338,.0,-36.151),Vector3(-3.522,.0,-36.151),METAL,true)
	_rail(Vector3(-3.526,.0,-29.203),Vector3(-3.526,.0,-36.151),METAL)
	_rail(Vector3(-3.526,.0,-22.961),Vector3(-3.526,.0,-27.121),METAL)
	for z:float in [-22.946,-27.148,-29.224]:
		_rail(Vector3(-3.518,.0,z),Vector3(-2.915,.0,z),STEEL)
	for zz:float in [-32.621,-35.23]:
		var p:=Vector3(-3.484,-.184,zz)
		_rim(p+X*.299,X,.397,.141,GRAPHITE,16)
		for s:float in RUNS:_cyl(p+Y*.744,p+Z*s*.238+X*.277+Y*.184,.032,PLY,6)
	var buoy:=Vector3(-6.197,.642,-30.379)
	_rim(buoy,X,.433,.093,LACQUER,24,true)
	_box(buoy+Y*.466,Vector3(.267,.099,.472),ASH)
	_lead(buoy+Z*.417,buoy-Z*.417,.551,.021,LINEN)
	_davit()
	var cargo:=Vector3(-5.701,0.,-25.113)
	_case(cargo,1.01,.679,1.393,TARP)
	_dock_reel(cargo+Y*.699,1.041)
	_reserve(cargo,1.085,1.496)
	for s:float in RUNS:
		_box(Vector3(s*1.919,.007,-29.411),Vector3(.062,.013,1.186),GOLD)
		_halo(Vector3(2.862*s,1.259,-29.224),BULB,1.238)
		_arrow(Vector3(-4.737,.018,-28.123+s*.247),Z*.456,X*.572,PEARL)
	_edge_stripe(Vector3(.0,.016,-30.299),X*2.072,-Z*.177,9)
	return _out()
