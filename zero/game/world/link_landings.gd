## Moving decks and the first visible bays of the destinations. Everything
## stationary joins the approach mesh, including the outlook over the port.
extends "res://world/link_works.gd"

const FERRY_RUN:=2.88
const LIFT_BAND:=13.
const STERN_BAR:=14.
const BOW_BAR:=15.
const BRASS:=Color("d89b5e")
const SALT:=Color("afa997")
const OIL:=Color("242927")

func build(link:int,tier:int,alerted:bool,path:Array[Vector3],w:float)->void:
	super.build(link,tier,alerted,path,w)
	match link:
		0:_sorting_line()
		1:
			if not joined:_customs_apron()
		2:_winches(path)
		3:_fire_escape(path)
		4:_fire_mains()
		6:_sterilizers()
		8:_hoistway(path)
		9:
			if not joined:_archive()
		10:_pressure_tests()

# Recessed safety bars at opposite ends of the car rise before the car
# departs the landing. Their sleeves, warning strips and treads share one draw.
func carriage(length:float)->ArrayMesh:
	var w:=_span
	var middle:=-Z*length*.5
	var edge:=BRASS if _id==2 else Color("c8bca4")
	_box(middle-Y*.261,Vector3(w*2.,.389,length-.035),INK)
	_box(middle-Y*.043,Vector3(w*2.-.011,.086,length-.027),Color("505b5f") if _id==2 else KELP,PIER_STEEL)
	for s:float in PAIR:
		var side:=s*X
		var a:=side*(w-.116)
		var b:=a-Z*length
		_rail(a-Z*.17,b+Z*.17,-side,edge,3)
		_box(middle+a-Y*.193,Vector3(.209,.433,length-.04),OXIDE)
		_box(middle+a-side*.099+Y*.177,Vector3(.085,.039,length-.21),GLOW_WARM,.24,.89)
		_box(middle+a-side*.301+Y*.006,Vector3(.083,.011,length-.428),edge)
		for j in ceili(length/.517)-1:
			_box(side*(w-.552)-Z*(.54+j*.517)+Y*.008,Vector3(.182,.017,.084),TIN,.654)
		for i in 2:
			var p:=a-Z*(.162+(length-.324)*i)
			_chamfer(p+Y*.535,Vector3(.224,1.08,.271),.031,.045,ASH)
			_box(p+Y*.55-side*.117,Vector3(.021,.957,.116),TIN,BRUSHED)
			_box(p+Y*1.115,Vector3(.191,.084,.232),edge,.271,.822)
			_cyl(p-Y*.227,p+side*.321-Y*.227,.181,GRAPHITE,10)
	for j in 2:
		var end:=-Z*(.123+j*(length-.246))
		var mode:=STERN_BAR if j==0 else BOW_BAR
		var bar:=end+Y*.845
		_box(bar,Vector3(2.*w-.34,.152,.073),OIL,mode)
		_box(bar+Y*.075,Vector3(2.*w-.322,.023,.093),GLOW_WARM,mode,.577)
		_box(end+Y*.011,Vector3(w*2.-.445,.02,.135),OIL)
		for k in 11:
			var q:=X*(k-5.)*(w-.42)*.2
			var slant:=X*.05+Y*.073
			_prism(bar+q,X*.053,slant,Z*.041,BRASS,mode,.24)
			_prism(end+q+Y*.022,X*.052,Z*.06+X*.047,Y*.004,edge)
	_arrow(middle+Y*.014,-Z,.862,LETTER,.213)
	_arrow(middle+Y*.014-Z*.319,-Z,.862,LETTER,.213)
	return finish()

func _winches(path:Array[Vector3])->void:
	# Shoes slide along two parallel sloping beams. Each beam supports one
	# axle for the full length of travel, with its own take-up drum.
	var from:=path[1]
	var to:=path[2]
	var travel:=Y*to.y-Z*FERRY_RUN
	for s:float in PAIR:
		var side:=X*s
		for j in 2:
			var low:=from+side*(_span+.174)-Z*(.162+j*(from.z-to.z-FERRY_RUN-.324))-Y*.228
			var top:=low+travel
			_stick(low,top,.236,.284,INK)
			_stick(low+Y*.169,top+Y*.169,.336,.093,TIN,.646)
			_stick(low-Y*.189,top-Y*.189,.388,.117,RAIL)
			for end:Vector3 in [top,low]:
				_box(end-Y*2.68,Vector3(.264,5.17,.384),STEEL)
				_box(end-Y*.296,Vector3(.482,.313,.471),RAIL)
		var root:=to+side*2.665+Z*.643
		_box(root-Y*2.157,Vector3(1.084,5.144,1.318),OXIDE)
		_cyl(root-side*.513+Y*.939,root+side*.723+Y*.939,.424,GRIME,13)
		for i in 8:
			var drum:=root+Y*.939+side*(.421-i*.121)
			_cyl(drum,drum+side*.056,.444,TIN,12)
		for t:float in PAIR:
			var end:=root+Y*.939+side*t*.471
			_cyl(end,end+side*t*.117,.597,RAIL,14)
			_cyl(end,end+side*t*.156,.304,ASH,10)
			_box(end-Y*.536,Vector3(.11,1.14,.293),STEEL)
		_box(root+Y*1.648,Vector3(1.441,.139,1.153),OXIDE)
		_indicator(root+Y*1.298+Z*.559,Z,BRASS)
		# The landing face, warning bars and mooring fenders remain visible
		# while looking across the unbridged part of the lock.
		var q:=to+side*.834-Y*.683
		_box(q,Vector3(1.637,1.331,.214),STEEL)
		for k in 5:
			var rib:=q+X*(k-2)*.321
			_box(rib+Z*.154,Vector3(.144,1.127,.161),OIL)
			_box(rib+Z*.239,Vector3(.088,.89,.027),RAIL)
		_box(q+Y*.528+Z*.255,Vector3(1.619,.058,.043),BRASS,LIFT_BAND,.764)
		# Split level pump house behind the pressure gate.
		for i in 3:
			var bay:=_stop+side*(2.91+1.713*i)+Y*2.798-Z*.616
			_box(bay,Vector3(1.656,5.942,.219),STEEL)
			_box(bay+Z*.118,Vector3(1.372,5.697,.237),NAVY,GLASS_PANEL)
			for k in 7:
				_box(bay+Y*(k-3)*.779+Z*.25,Vector3(1.511,.074,.101),OIL)
			_box(bay+Y*2.77+Z*.103,Vector3(1.719,.132,.904),RAIL)
			if i==1:
				_box(bay+Z*.378,Vector3(.281,6.123,.412),OXIDE)
				_box(bay+Z*.612,Vector3(.072,4.936,.083),GLOW_WARM,.315,.787)
		for j in 3:
			var q1:=to+side*(_span-.128)-Z*(1.893+j*.233)
			_cyl(q1+Y*.046,q1+Y*3.28,.064,TIN,8)
			_cyl(q1+Y*.59,q1+Y*.813,.081,GRAPHITE,8)
	if not joined:_port_skyline()

func _hoistway(path:Array[Vector3])->void:
	var high:=path[1]
	var low:=path[2]
	for s:float in PAIR:
		var side:=X*s
		for point:Vector3 in [high-Z*.176,low+Z*.176]:
			var post:=Vector3((_span+.126)*s,.0,point.z)
			_box(post,Vector3(.124,12.677,.41),GLOSS)
			_box(post-side*.069,Vector3(.081,12.667,.229),ZINC,BRUSHED)
			_box(post+side*.171,Vector3(.253,12.681,.547),OXIDE)
			for k in 17:
				var p:=post+Y*(.406-k*.255)-side*.064
				_box(p-side*.041+Z*.258,Vector3(.123,.059,.16),PEARL,LIFT_BAND,.53)
			_cyl(post+side*.419-Y*6.,post+side*.419+Y*5.01,.103,GRAPHITE,8)
			_rim(post+side*.412+Y*3.475,X,.517,.069,TIN,14)
			_cyl(post+side*.15+Y*3.475,post+side*.612+Y*3.475,.133,STEEL,8)
			_box(post+side*.799+Y*3.478,Vector3(1.048,.46,.343),DUST)
		for j in 5:
			var rail:=side*2.713+Y*(.367-j*.681)
			_box(rail+Z*(high.z+low.z)*.5,Vector3(.338,.239,5.761),KELP)
			_box(rail+Z*(high.z+low.z)*.5-side*.161,Vector3(.059,.058,5.693),FROST,LIFT_BAND,.271)
		var p:=side*1.831+Z*(-12.98)+Y*(-2.08)
		_box(p,Vector3(.188,1.441,.717),STEEL)
		_box(p+Z*.372+Y*.25,Vector3(.164,.338,.072),FROST,.49,.83)
		_pressure(p-side*.116,-side,.204,.55*s)
		_box(p+Z*.092-Y*.783,Vector3(.207,.055,4.918),GLOW_WARM,.164,.887)
	_grid_light(Vector3(.0,1.26,-12.57),2.347,FROST)
	for s:float in PAIR:
		_cyl(Vector3(.941*s,1.288,-12.57),Vector3(.941*s,5.849,-12.57),.024,INK,6)


func _customs_apron()->void:
	# First bays of the inspection yard. The nearer container and concrete
	# divider sit on opposite sides of the dashed truck lane, as in Layout.
	var foot:=_stop-Z*.397
	var yard:=_stop-Z*5.17
	_slab(-13.,13.,foot.z-43.,foot.z,foot.y,Color("625f56"))
	for s:float in PAIR:
		var side:=X*s
		var a:=foot+side*2.145
		_rail(a,a+side*10.68,-Z,RAIL)
		_box(a+side*5.426-Y*1.927,Vector3(10.913,3.79,.574),INK)
		for j in 10:
			var q:=yard+side*2.071+Z*(4.29-j*3.643)
			_box(q+Y*.013,Vector3(.128,.021,1.71),BRASS)
		for j in 5:
			var light:=foot+side*11.832-Z*(j*6.718+1.)
			_cyl(light,light+Y*5.79,.076,STEEL,7)
			_box(light+Y*5.751,Vector3(.962,.294,.349),INK)
			_box(light+Y*5.697+Z*.193,Vector3(.824,.149,.057),LAMP,.43,.984)
		var start:=foot+side*1.619
		_box(start+Y*.431,Vector3(.257,.862,.273),STEEL)
		_box(start+Y*.892,Vector3(.269,.221,.292),PROBE,READOUT,.781)
		_glow(start+Y*.981,PROBE,.582)
		for j in 3:
			var bay:=yard+side*14.28-Z*(j*12.272+3.4)
			_box(bay+Y*5.373,Vector3(2.46,10.922,11.811),TARP)
			for k in 3:
				var strip:=bay-side*1.249+Y*(2.41+3.129*k)
				_box(strip,Vector3(.11,2.17,11.296),NAVY,GLASS_PANEL)
				_box(strip-Y*1.093,Vector3(.243,.174,11.291),ASH)
				for i in 7:_box(strip+Z*(i-3)*1.536-side*.091,Vector3(.104,2.176,.129),TIN)
	_arrow(yard+Z*2.14+Y*.031,-Z,.917,PEARL)
	for row in [[-5.55,.15,KELP],[3.12,-9.28,OXIDE],[-5.55,-24.45,TARP]]:
		var p:=yard+Vector3(row[0],1.36,row[1])
		_box(p,Vector3(5.55,2.72,2.42),row[2])
		for s:float in PAIR:
			_box(p+X*s*2.663,Vector3(.243,2.72,2.522),ASH)
			_box(p+Y*s*1.263,Vector3(5.55,.179,2.463),TIN)
			_box(p+X*s*2.778,Vector3(.096,2.414,2.132),STEEL)
			for n:float in PAIR:
				var bar:=p+X*s*2.834+Z*n*.846
				_cyl(bar-Y*1.163,bar+Y*1.163,.032,METAL,6)
		for k in 15:_box(p+X*(k-7)*.336+Z*1.211,Vector3(.124,2.381,.079),ASH)
		for k in 4:_box(p+X*(k-1.5)*.648+Z*1.262,Vector3(.381,.143,.033),SALT)
	for mark:Vector2 in [Vector2(3.95,.23),Vector2(-7.82,-12.5),Vector2(3.12,-15.4)]:
		var line:=yard+Vector3(mark.x,.0,mark.y)
		_chamfer(line+Y*.209,Vector3(4.09,.419,1.),.069,.079,CEMENT)
		_chamfer(line+Y*.673,Vector3(4.086,.716,.536),.064,.063,SALT)
		_box(line+Y*.774+Z*.281,Vector3(4.053,.278,.046),INK)
		for j in 9:
			var c:=line+Y*.774+X*(j-4)*.428+Z*.303
			_prism(c,X*.091,X*.078+Y*.138,Z*.012,BRASS)
	for loc:Vector2 in [Vector2(-2.78,-6.24),Vector2(5.43,-13.41),Vector2(-1.45,-18.19)]:
		for s:float in PAIR:_case(yard+Vector3(loc.x+.841*s,.0,loc.y),1.642,1.139,1.57,PINE)
	var booth:=yard+Vector3(-9.14,1.473,-8.85)
	_box(booth,Vector3(3.22,3.05,3.05),STEEL)
	_box(booth+Y*.402+Z*1.54,Vector3(3.042,1.361,.089),GLOSS,GLASS_PANEL)
	_box(booth+Y*1.611,Vector3(3.54,.207,3.42),ASH)
	var span:=yard-Z*20.438+Y*9.601
	_box(span,Vector3(31.8,3.11,2.69),OXIDE)
	_box(span+Y*1.66,Vector3(32.66,.378,3.994),ASH)
	_box(span-Y*1.736,Vector3(31.81,.487,3.684),STEEL)
	for j in 18:
		var q:=span+X*(j-8.5)*1.539+Z*1.359
		_box(q,Vector3(1.433,1.759,.067),NAVY if j!=10 else GLOW_WARM,GLASS_PANEL)
		_stick(q-X*.784+Z*.205-Y*1.344,q+X*.784+Z*.205+Y*1.344,.149,.179,RAIL)
	for s:float in PAIR:
		_box(span+X*s*13.86-Y*4.75,Vector3(2.11,9.66,3.576),TIN)
		_box(span+X*s*5.037-Y*2.108,Vector3(2.681,.201,1.062),GLOW_WARM,.361,.877)
	_lead(span-X*14.383-Z*2.,span+X*14.396-Z*2.,2.438,.053)

# Exposed fire escape. Two real flights hang off the red riser wall.
# The landing opens into the north gallery, below the roof chase.
func _fire_escape(path:Array[Vector3])->void:
	var w:=_span
	var concrete:=Color("7c766c")
	var ochre:=Color("af6449")
	var enamel:=Color("924636")
	for k in [0,2,4]:
		var a:Vector3=path[k] if k>0 else Z*4.89
		var b:=path[k+1]
		_slab(-w,w,b.z,a.z,b.y,STEEL,PIER_STEEL)
		if k<4:_flight(b,path[k+2],w,Color("717572"))
		for s:float in PAIR:
			var side:=X*s
			var edge:=side*(w-.077)
			_rail(a+edge,b+edge,-side,ochre,3)
			_stick(a+edge-Y*.239,b+edge-Y*.239,.213,.431,enamel)
			_stick(a+edge-side*.319+Y*.017,b+edge-side*.319+Y*.017,.052,.019,BRASS)
			_stick(a+edge-side*.093+Y*.148,b+edge-side*.093+Y*.148,.043,.031,GLOW_WARM,.43,.714)
			if k<4:
				var next:=path[k+2]
				_stick(b+edge-Y*.344,next+edge-Y*.344,.229,.461,enamel)
				_cyl(b+edge+Y*1.189,next+edge+Y*1.189,.053,ochre,8)
		_arrow(b+Z*.897+Y*.022,-Z,.776,LETTER,.283)
	# The chase finishes at the high roof behind the player.
	_slab(-8.,8.,4.892,38.,.0,concrete)
	for i in 6:
		var q:=Vector3((i-2.5)*2.34,.0,7.39)
		_box(q+Y*.98,Vector3(2.243,1.948,1.82),TIN)
		_box(q+Y*1.231-Z*.946,Vector3(1.96,.996,.131),OIL)
		for j in 7:_box(q+Y*(.867+j*.122)-Z*1.021,Vector3(1.793,.043,.104),STEEL)
		_cyl(q+Y*1.971,q+Y*2.264,.741,STEEL,11)
	# Windows and recessed concrete spandrels on the wall side.
	# On the shared map the depot owns everything beyond the stair foot.
	# Stop the facade and its last window before the playable track bed.
	var front:=_stop.z+.03 if joined else -24.1155
	_box(Vector3(-4.848,-8.437,(front+7.2355)*.5),Vector3(4.337,22.721,7.2355-front),concrete)
	for j in (6 if joined else 7):
		var root:=Vector3(-2.592,.0,3.329-j*3.931)
		_box(root-Y*8.49,Vector3(.336,23.19,.436),SALT)
		for k in 4:
			var p:=root-Y*(.819+k*3.527)-Z*1.948
			_box(p,Vector3(.211,2.568,3.622),OIL)
			_box(p+X*.121,Vector3(.061,2.401,3.481),GLOSS,GLASS_PANEL)
			for n in [-1,0,1]:
				_box(p+X*.151+Z*n*.897,Vector3(.097,2.491,.072),TIN)
			_box(p+X*.163+Y*.536,Vector3(.082,.079,3.494),TIN)
			_box(p-Y*1.293+X*.13,Vector3(.38,.146,3.584),ASH)
			if (j+k)%3==0:_box(p+X*.186+Y*.977,Vector3(.033,.116,2.67),GLOW_WARM,.32,.645)
		_cyl(root+X*.337-Y*18.93,root+X*.337+Y*2.793,.129,enamel,9)
		for k in 6:
			var flange:=root+X*.337+Y*(1.482-k*2.471)
			_cyl(flange,flange+Y*.133,.169,ASH,9)
	# Corner lanterns and the hanging standpipes share the truss uprights.
	for j in [1,2,3,4,5]:
		var landing:=path[j]
		var outside:=landing+X*2.119
		_box(Vector3(outside.x,-9.1+landing.y*.5,outside.z),Vector3(.232,18.2+landing.y,.253),OXIDE)
		_box(landing-Y*.359,Vector3(4.679,.23,.271),INK)
		_stick(outside-Y*2.49,landing-X*2.17-Y*.442,.146,.163,RAIL)
		var post:=outside+Y*1.491
		_box(post-Y*.679,Vector3(.177,1.778,.164),ASH)
		_box(post,Vector3(.328,.499,.337),OIL)
		_box(post+Y*.016,Vector3(.371,.323,.359),GLOW_WARM,.49,.831)
		_box(post+Y*.294,Vector3(.433,.094,.426),TIN)
		for s:float in PAIR:
			_box(post+Z*.179+X*.141*s,Vector3(.023,.397,.041),INK)
		_glow(post-X*.232,GLOW_WARM,.968)
		if j in [1,3,5]:
			var crossbeam:=landing+Y*4.066
			_box(crossbeam,Vector3(4.55,.216,.221),OXIDE)
			_box(crossbeam-Y*.118,Vector3(4.581,.076,.39),TIN)
			_box(outside+Y*2.027,Vector3(.191,4.07,.201),RAIL)
			_stick(outside+Y*2.761,crossbeam+X*.981,.126,.112,OXIDE)
			_grid_light(crossbeam-Y*.264,2.04,FROST)
			if j<5:
				var valve:=landing-X*2.085+Y*1.821
				_cyl(valve-X*.512,valve,.107,ASH,10)
				_cyl(valve-X*.312,valve-X*.202,.142,TIN,10)
				_wheel(valve,X,.259,OXIDE)
				_tube([valve-X*.419,valve-X*.419-Y*.42,valve-X*.419-Y*.471+Z*.18,valve-X*.419-Y*.471+Z*1.92],X,.071,enamel,7)
	for i in 2:
		var a:=path[1+2*i]+Vector3(2.136,4.087,.0)
		var b:=path[3+2*i]+Vector3(2.136,4.087,.0)
		_lead(a,b,.796,.021)
		_lead(a+Y*.22,b+Y*.22,1.168,.016)
	# On the open side the port continues several floors down to the sea.
	_box(Vector3(6.,-18.71,-13.811),Vector3(132.,.656,119.),SLATE,WATER)
	for j in (3 if joined else 6):
		var tower:=Vector3(14.7+sin(j*2.41)*2.163,-12.857,5.91-j*9.114)
		var top:=4.271+3.311*sin(j*3.64)
		_box(tower,Vector3(9.364,top*2.+7.32,8.897),CEMENT)
		_box(tower+Y*(top+3.826),Vector3(9.817,.264,9.04),ASH)
		for k in 3:
			var wall:=tower+Y*(top+2.116-k*2.874)-X*4.677
			_box(wall,Vector3(.138,1.862,8.124),GLOSS,GLASS_PANEL)
			for i in 6:_box(wall+Z*(i-2.5)*1.428-X*.075,Vector3(.074,1.963,.09),INK)
		_plant_tank(tower+Y*(top+3.958),3.585+j*.674,1.689,TIN if j%2 else KELP)
	_gantry(Vector3(27.34,-3.176,-19.471),9.443,RAIL)
	# The old horizon is 88 m from the stair origin, right across track 3.
	# Leave it out of both the draw mesh and the projectile acceleration tree.
	if not joined:
		_port_skyline()
		_north_gallery()

func _north_gallery()->void:
	var p:=_stop
	_slab(-9.51,9.51,p.z-25.34,p.z,p.y,Color("484a52"),TILES)
	_box(p+Y*8.942-Z*12.6,Vector3(19.41,.236,25.69),Color("455059"))
	_box(p+Y*3.92-Z*25.4,Vector3(19.477,12.74,.316),STEEL)
	for s:float in PAIR:
		var side:=X*s
		_box(p+side*5.628+Y*4.233+Z*.119,Vector3(7.452,8.612,.282),SALT)
		_box(p+side*5.653-Y*6.007+Z*.117,Vector3(7.474,12.203,.284),TARP)
		_box(p+side*5.553+Y*4.211+Z*.301,Vector3(6.848,7.881,.22),NAVY,GLASS_PANEL)
		for j in 5:
			_box(p+side*(2.199+j*1.648)+Y*4.213+Z*.424,Vector3(.084,8.15,.169),TIN)
		for j in 4:
			_box(p+side*5.604+Y*(.499+j*2.224)+Z*.48,Vector3(7.403,.133,.258),STEEL)
		_box(p+side*2.063+Y*2.455+Z*.54,Vector3(.379,4.98,.652),ASH)
		_box(p+side*2.041+Y*2.639+Z*.872,Vector3(.147,3.931,.108),FROST,.41,.89)
		_box(p+side*9.513+Y*4.36-Z*12.613,Vector3(.279,9.21,25.739),GLOSS,GLASS_PANEL)
		for k in 4:
			var q:=p+side*7.323-Z*(4.241+5.914*k)
			_box(q+Y*4.47,Vector3(.918,8.85,1.116),SALT)
			_box(q+Y*3.69-side*.481,Vector3(.087,6.229,.19),LIGHT,.468,.759)
	_box(p+Y*6.875,Vector3(4.497,3.985,.587),TARP)
	_box(p+Y*4.871,Vector3(4.722,.389,2.479),INK)
	_grid_light(p+Y*4.514+Z*.627,2.49,GLOW_WARM)
	_box(p+Y*.566-X*4.4-Z*3.86,Vector3(4.8,1.12,1.2),OAK)
	_case(p+X*4.95-Z*4.79,2.8,1.11,1.3,TARP)
	_box(p+Y*4.476+X*3.5-Z*9.711,Vector3(2.1,8.95,2.25),SALT)
	_box(p+Y*4.387-X*1.59-Z*14.69,Vector3(5.86,8.786,4.746),Color("323945"),GLASS_PANEL)
	# Match the first visible red freight gate and its light lintel in F2.
	var gate:=p+X*.27-Z*13.2
	_box(gate+Y*2.22,Vector3(5.61,4.44,.28),OIL)
	for j in 19:_box(gate+Y*(.144+j*.182)+Z*.192,Vector3(5.3,.139,.057),Color("484345"))
	_box(gate+Y*3.66+Z*.201,Vector3(5.4,.085,.18),FROST,.46,.77)
	for s:float in PAIR:
		_box(gate+X*s*2.817+Y*1.89,Vector3(.271,3.84,.896),Color("732e2b"))
		_box(gate+X*s*4.72+Y*1.16+Z*3.02,Vector3(2.89,2.33,1.7),Color("753733"))
		_box(p+X*s*1.43+Y*.014-Z*5.871,Vector3(.063,.016,11.254),Color("434852"))
	# Rails on the north passenger lift, stopped a storey above the lobby.
	var lift:=p-X*1.59-Z*12.223
	for j in 6:
		var upright:=lift+X*(j-2.5)*1.037
		_box(upright+Y*4.443,Vector3(.126,8.86,.198),STEEL)
		_box(upright+Y*4.443+Z*.105,Vector3(.057,8.849,.043),TIN,.651)
	for k in 4:
		var beam:=lift+Y*(.12+k*2.674)+Z*.066
		_box(beam,Vector3(5.69,.166,.224),ASH)
		_box(beam+Y*.071+Z*.112,Vector3(5.739,.053,.067),BRASS)
	for s:float in PAIR:
		var leaf:=lift+X*.451*s+Z*.194
		_box(leaf+Y*1.328,Vector3(.883,2.661,.093),TIN,BRUSHED)
		_box(leaf+Y*1.734+Z*.053,Vector3(.441,1.071,.086),NAVY,GLASS_PANEL)
		_box(leaf+Y*1.324+X*.51*s+Z*.067,Vector3(.079,2.677,.117),OIL)
		_box(leaf+Y*2.78+Z*.071,Vector3(.879,.079,.068),GLOW_WARM,.216,.768)
		_box(p+X*s*1.74+Y*.008-Z*5.918,Vector3(.051,.016,11.761),BRASS)
	_box(p-X*4.03-Z*3.847+Y*1.134,Vector3(4.34,.087,1.063),SALT)
	for i in 6:
		var stem:=p-X*(2.37+i*.651)-Z*3.829+Y*1.142
		for j in 6:
			var ray:=X*cos(j*2.414+i)+Z*sin(j*2.414+i)
			var tip:=stem+ray*.33+Y*(.267+.211*cos(i+j))
			_tri(stem-Y*.013,tip,stem+Y*.186+ray*.229,KELP if j%2 else PINE)
	var column:=p+X*3.5-Z*9.711
	_box(column+Y*1.891+Z*1.139,Vector3(2.16,3.761,.099),STEEL)
	for k in 6:
		var rib:=column+X*(k-2.5)*.327+Z*1.217
		_box(rib+Y*4.381,Vector3(.169,8.7,.083),TIN)
	_box(column+Y*3.461+Z*1.279,Vector3(1.778,.089,.073),FROST,.42,.862)
	for s:float in PAIR:
		_box(p+Y*4.423-X*1.59+X*s*2.841-Z*12.241,Vector3(.212,8.81,.32),TIN)
		_box(p+Y*4.42-X*1.59+X*s*2.655-Z*12.237,Vector3(.127,8.78,.208),GLOW_WARM,.441,.783)
	for k in 6:
		var lamp:=p+Y*5.42-Z*(1.683+3.881*k)
		_box(lamp,Vector3(5.281,.161,.447),STEEL)
		_box(lamp-Y*.044,Vector3(5.11,.166,.233),LIGHT,.44,.91)
		for s:float in PAIR:_cyl(lamp+X*s*1.979,lamp+X*s*1.979+Y*3.4,.017,ASH,5)


# The cold pipe run opens onto the warmer intake desk of the reading hall.
func _archive()->void:
	var p:=_stop
	var w:=_span
	var walnut:=Color("704c3a")
	var bone:=Color("c0b9a9")
	var frame:=Color("a68961")
	_slab(p.x-w,p.x+w,p.z-1.673,p.z-.309,p.y,STEEL,PIER_STEEL)
	_slab(p.x-12.,p.x+12.,p.z-26.1,p.z-1.673,p.y,Color("827666"),TILES)
	_box(p+Y*5.112-Z*25.871,Vector3(24.29,13.496,.609),TARP)
	_box(p+Y*9.186-Z*13.691,Vector3(24.52,.466,25.393),OIL)
	for s:float in PAIR:
		var side:=X*s
		var jamb:=p+side*(w+.057)-Z*.773
		_box(jamb+Y*1.887,Vector3(.323,3.786,1.761),Color("584e41"))
		_box(jamb+Y*1.869+Z*.923,Vector3(.227,3.612,.118),frame,BRUSHED)
		_box(jamb+Y*2.073+Z*1.012,Vector3(.069,2.853,.089),GLOW_WARM,.487,.818)
		_box(jamb+Y*.088-side*.168-Z*.137,Vector3(.049,.172,1.422),PROBE,READOUT,.55)
		_box(p+side*11.936+Y*4.589-Z*13.94,Vector3(.423,9.214,24.123),walnut)
		for j in 2:
			var bookcase:=p+side*(4.181+j*2.18)-Z*(6.53 if s>0. else 4.829)
			_box(bookcase+Y*2.091,Vector3(2.128,4.183,1.41),walnut)
			for k in 6:
				var row:=bookcase+Y*(.441+k*.603)+Z*.708
				_box(row,Vector3(1.992,.537,.081),OIL)
				for i in 10:
					var file:=row+X*.191*(i-4.5)+Z*.083
					var cover:Color=[KELP,BERRY,SALT,walnut,ASH][(k*7+i*3+j)%5]
					_box(file,Vector3(.178,.465,.124),cover)
					if _tier>0:_box(file+Z*.064+Y*.081,Vector3(.118,.074,.028),bone)
		for j in 4:
			var beam:=p+side*2.241+Y*3.617-Z*(4.+j*4.)
			_box(beam+Y*2.684,Vector3(.168,5.369,.172),frame)
			_box(beam,Vector3(.57,.49,1.938),GLOW_WARM,.33,.768)
			_box(beam-Y*.256,Vector3(.643,.061,2.018),OIL)
	_box(p+Y*3.863-Z*.796,Vector3(4.379,.743,1.813),walnut)
	_box(p+Y*3.59+Z*.122,Vector3(4.143,.062,.074),BRASS,.381)
	_grid_light(p+Y*3.391-Z*.761,2.468,GLOW_WARM)
	var desk:=p-Z*6.974
	_chamfer(desk+Y*.548,Vector3(3.92,1.076,1.3),.143,.032,walnut)
	_chamfer(desk+Y*1.112,Vector3(4.07,.123,1.42),.123,.038,bone)
	for j in 21:_box(desk+Z*.669+X*(j-10)*.167+Y*.541,Vector3(.063,.964,.107),TARP)
	_box(desk+Z*.729+Y*.993,Vector3(3.536,.058,.039),GLOW_WARM,.421,.712)
	_box(desk+Y*1.416-X*.886,Vector3(.796,.497,.153),INK)
	_box(desk+Y*1.437-X*.886+Z*.092,Vector3(.717,.411,.061),KELP,SCREEN,.375)
	for j in 4:_box(desk+Y*(1.213+j*.079)+X*.773,Vector3(.546,.075,.441),bone if j%2 else KELP)
	# Supply lines and stopcocks cover the blind wall at the stair turn.
	for j in 6:
		var line:=Vector3(-11.786,-1.23,-7.523-j*1.388)
		if j==1:continue
		_cyl(line-Y*7.031,line+Y*5.872,.171,TIN if j%2 else KELP,8)
		for k in 5:
			var clamp:=line+Y*(2.611-k*1.814)
			_cyl(clamp-Y*.054,clamp+Y*.054,.231,ASH,9)
		if j in [2,4]:_wheel(line+X*.25-Y*2.273,X,.316,OXIDE)
	for j in 4:
		var lamp:=Vector3(-11.214,-.549,-9.337-1.677*j)
		_box(lamp,Vector3(.451,.139,1.477),DUST)
		_box(lamp-Y*.069,Vector3(.331,.081,1.278),FROST,.327,.738)
		_cyl(lamp,lamp+Y*4.81,.031,ASH,6)
	for i in 7:
		var q:=p+X*(i-3)*2.114-Z*15.161
		_box(q+Y*3.527,Vector3(2.08,7.058,1.371),TARP)
		_box(q+Y*3.668+Z*.711,Vector3(1.981,5.877,.072),NAVY,GLASS_PANEL)
		for s:float in PAIR:
			_box(q+X*s*.851+Y*3.611+Z*.821,Vector3(.149,6.727,.16),frame)
		for j in 4:
			_box(q+Y*(.667+j*1.593)+Z*.822,Vector3(1.779,.062,.133),OIL)
		if i%2:
			_box(q+Y*2.837+Z*.864,Vector3(.118,3.372,.213),GLOW_WARM,.37,.917)
	_box(p+Y*.289-Z*11.663,Vector3(12.21,.576,1.181),walnut)
	_box(p+Y*.541-Z*11.049,Vector3(12.374,.126,.127),frame)
	_box(p+Y*1.016-Z*11.683,Vector3(11.883,.931,.713),KELP)
	for j in 6:
		var edge:=p+X*(j-2.5)*.654-Z*4.431
		_box(edge+Y*.009,Vector3(.026,.014,5.481),frame,.72)
	# The near side of the turn used to be unbroken sheet metal.
	_shutter(Vector3(-11.741,-5.28,-4.79),X,3.409,4.576)
	_box(Vector3(-11.517,-3.327,-9.1),Vector3(.176,1.211,2.039),ASH)
	_mark_turn(Vector3(-11.411,-4.81,-9.1),-Z,X)


# Visible returns, rollers and the fixed optical head above the sorter.
func _sorting_line()->void:
	var belt:=Vector3(.13,.76,-9.119)
	for s:float in PAIR:
		var side:=X*s
		var guide:=belt+side*1.782
		_box(guide+Y*.638,Vector3(.132,1.672,.509),TARP)
		_box(guide+Y*.634+Z*.27,Vector3(.101,1.433,.072),TIN)
		_box(guide+Y*1.246+Z*.306,Vector3(.098,.147,.093),PROBE,.388,.783)
		_box(guide-Y*.319+Z*.312,Vector3(.201,.862,.197),STEEL)
		_box(guide-Y*.761+Z*.309,Vector3(.34,.107,.361),ASH)
		_box(guide+Y*.901+Z*.346,Vector3(.08,.126,.121),INK)
		var rail:=Vector3(s*2.131,3.486,-.174)
		_box(rail,Vector3(.189,.382,9.457),PINE)
		_box(rail-Y*.171-side*.09,Vector3(.102,.114,9.462),INK)
		for i in 4:
			var c:=rail+Z*(3.557-i*2.327)
			_box(c-side*.152,Vector3(.237,.542,.186),ASH)
			_box(c-side*.337+Y*.048,Vector3(.354,.213,.229),TIN)
			_box(c-side*.373-Y*.068,Vector3(.286,.041,.216),GLOW_WARM,.313,.655)
			_cyl(c-side*.272+Y*.083,c-side*.272+Y*1.44,.036,TIN,7)
			if i!=3:_lead(c-side*.277+Y*.261,c-side*.277-Z*2.327+Y*.261,.374,.029)
		# The high-grip skirting follows the wall inside the last turn.
		var a:=Vector3(4.2+s*2.024,2.728,-12.647)
		_box(a,Vector3(.289,.234,6.247),INK)
		_box(a-side*.123+Y*.107,Vector3(.091,.064,6.244),TIN,.644)
		for i in 3:
			var b:=a+Z*(2.061-i*2.136)
			_box(b+Y*.47,Vector3(.386,.943,.189),ASH)
			_box(b-side*.151+Y*.48,Vector3(.154,.853,.146),TIN)
			_box(b-side*.219+Y*.481,Vector3(.049,.615,.071),FROST,.412,.716)
			_box(b+Y*.772,Vector3(.187,.11,2.114),STEEL)
	_box(belt-Y*.031+Z*.287,Vector3(3.749,.183,.134),TIN)
	_box(belt+Y*.044+Z*.364,Vector3(3.745,.051,.041),KELP)
	_box(belt-Y*.365+Z*.27,Vector3(3.621,.514,.119),PINE)
	for j in 5:
		var cell:=belt+X*(j-2)*.663+Z*.344-Y*.348
		_box(cell,Vector3(.566,.397,.076),ASH)
		for k in 5:_box(cell+Z*.049+Y*(k-2)*.053,Vector3(.391,.016,.023),TIN)
	_box(belt+Y*2.191,Vector3(3.852,.273,.511),ASH)
	_box(belt+Y*2.139+Z*.241,Vector3(3.653,.234,.166),TIN)
	_box(belt+Y*2.011+Z*.177,Vector3(3.398,.059,.187),GLOW_WARM,.123,.894)
	for k in 2:
		var t:=belt+Y*2.166+X*(2.*k-1.)*1.486
		_box(t+Y*.978,Vector3(.171,1.899,.218),STEEL)
		_box(t+Y*1.758,Vector3(.341,.166,.297),TIN)
	_glow(belt+Y*1.948+Z*.391,GLOW_WARM,.91)
	# Barricade feet and cable races connect to the suspended end hoist.
	for z:float in [-6.517,-7.513,-8.52]:
		var post:=Vector3(6.184,.637,z)
		_cyl(post-Y*.624,post+Y*.281,.103,OXIDE,9)
		_cyl(post+Y*.061,post+Y*.168,.106,BRASS,9)
		_box(post-Y*.596,Vector3(.288,.091,.312),INK)
		_cyl(post+Y*.28,post+Y*.344,.117,TIN,8)
		_box(post+X*.144+Y*.998,Vector3(.214,.789,.078),STEEL)
	_box(Vector3(6.184,.984,-7.532),Vector3(.139,.11,2.786),OXIDE)

func _fire_mains()->void:
	# Hydrant and the rolled linen fire hose in a recessed landing cabinet.
	var c:=Vector3(5.339,4.369,-13.421)
	_box(c,Vector3(1.412,1.537,.377),BERRY)
	_box(c+Z*.202,Vector3(1.262,1.398,.104),OIL)
	for i in 7:_rim(c+Z*.277,Z,.121+i*.052,.031,SALT,16)
	_cyl(c+Z*.284,c+Z*.354,.109,OXIDE,9)
	for s:float in PAIR:_box(c+X*s*.207+Z*.364,Vector3(.42,.058,.065),RAIL)
	_box(c+Y*.608+Z*.266,Vector3(1.122,.061,.035),GLOW_WARM,.28,.829)
	_box(c+Y*.447-X*.724+Z*.234,Vector3(.114,.253,.116),TIN)
	for j in 3:
		var pipe:=Vector3(6.731+j*.203,3.,-13.382)
		_cyl(pipe-Y*8.,pipe+Y*9.039,.069,RAIL if j!=1 else STEEL,8)
		for k in 7:
			var band:=pipe+Y*(k-3)*2.067
			_cyl(band,band+Y*.072,.087,TIN,8)
	for i in 2:
		var bracket:=Vector3(.0 if i==0 else 5.4,3.*i+5.72,-5.74)
		_box(bracket,Vector3(3.134,.196,.297),TARP)
		for s:float in PAIR:
			_cyl(bracket+X*s*1.296,bracket+X*s*1.296+Y*(11.91-bracket.y),.022,ASH,6)
			_box(bracket+X*s*1.358+Y*.157,Vector3(.243,.198,.232),TIN)
		_grid_light(bracket-Y*.161,2.23,GLOW_WARM)

func _sterilizers()->void:
	# Stainless pressure manifold and instrument taps flank the drain run.
	for s:float in PAIR:
		var side:=s*X
		for z:float in [-1.049,-6.106,-9.057,-13.077]:
			var p:=side*1.926+Z*z
			_box(p+Y*2.038,Vector3(.107,3.797,.263),DUST,BRUSHED)
			_box(p+Y*2.062-side*.059,Vector3(.096,3.486,.166),GLOSS)
			_cyl(p+Y*.262-side*.11,p+Y*3.371-side*.11,.048,ZINC,8,-1.,.873)
			for i in 4:
				var joint:=p+Y*(.359+i*.917)-side*.107
				_cyl(joint,joint+Y*.09,.081,NAVY,9)
				_cyl(joint+Y*.035,joint+Y*.064,.087,METAL,9)
			var pad:=p-side*.097+Y*1.362
			_box(pad,Vector3(.217,.347,.351),INK)
			_box(pad-side*.116,Vector3(.037,.261,.276),KELP,SCREEN,.217)
			_box(pad-side*.141-Y*.091,Vector3(.021,.042,.196),PROBE,.36,.77)
		for z:float in [-2.42,-4.85,-11.766]:
			var joint:=side*1.796+Y*3.257+Z*z
			_stick(joint,joint-side*.314+Y*.309,.131,.149,ASH)
			_box(joint-side*.346+Y*.241,Vector3(.273,.251,.392),TIN,BRUSHED)
			_cyl(joint-side*.334+Y*.111,joint-side*.334+Y*.026,.091,ASH,8,.111)
			_rim(joint-side*.334+Y*.028,Y,.094,.011,FROST,9,false,.616)
	for j in 3:
		var drain:=Z*(-2.42 if j==0 else (-4.85 if j==1 else -11.766))
		for s:float in PAIR:
			var tube:=drain+Z*.281*s
			_box(tube+Y*.011,Vector3(3.523,.022,.159),ASH)
			for i in 22:_box(tube+Y*.022+X*(i-10.5)*.157,Vector3(.068,.015,.153),TIN,BRUSHED)

func _pressure_tests()->void:
	# Clamping teeth around the vault seals and recessed position lights.
	for j in 3:
		var ring:=Vector3(.0,.996,-14.317-j*.96)
		for i in range(-6,7):
			var angle:=i*PI/12.
			var up:=X*sin(angle)+Y*cos(angle)
			var across:=X*cos(angle)-Y*sin(angle)
			var tooth:=ring+up*2.586+Z*.287
			_prism(tooth,across*.101,up*.191,Z*.117,NAVY)
			_prism(tooth+Z*.117,across*.091,up*.153,Z*.046,TIN,BRUSHED)
			_cyl(tooth+Z*.145,tooth+Z*.192,.046,GRAPHITE,7)
			if i%3==0:_prism(tooth-up*.149+Z*.166,across*.059,up*.022,Z*.013,PROBE,READOUT,.751)
	for s:float in PAIR:
		var side:=X*s
		for j in 5:
			var p:=side*2.298+Z*(.861-j*2.713)
			p.y=-.84*clampf((-p.z-4.)/6.4,.0,1.)
			_box(p+Y*.497,Vector3(.128,.288,1.271),INK)
			_box(p+Y*.495-side*.063,Vector3(.037,.236,1.196),GLOSS,SCREEN,.271)
			for i in 7:
				var slot:=p+Y*.426-side*.091+Z*(i-3)*.141
				_box(slot,Vector3(.028,.031,.086),PROBE if i%3 else GLOW_WARM,.41,.683)
			for i in 2:
				var cable:=p+Y*3.479+Z*.139*i
				_lead(cable,cable+side*4.612-Y*.089,.471+i*.316,.023,GRAPHITE)

