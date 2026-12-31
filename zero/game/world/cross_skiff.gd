## The narrow steel walkway passes through No. 04 into the service gallery.
## Both sides of each island are accessible before the final bridge.
extends "res://world/link_landings.gd"

const GALLERY:=Rect2(-6.4,-18.6,12.8,14.0)
const ISLANDS:=[Rect2(-4.04,-14.85,2.20,6.85),Rect2(1.84,-15.45,2.20,6.25)]
const SHUTTER_Z:=-2.6
const SIGNAL:=Vector3(6.39,1.51,-11.)
const RHIB=preload("res://crossing/skiff_rhib.gd")
const PORT=preload("res://world/lockport.gd")
const CUTTER=preload("res://world/lockport_cutter.gd")
const BLUE:=Color("265967")
const OCHRE:=Color("ca954c")
const MAROON:=Color("643128")
const CLAY:=Color("a44632")
const STONE:=Color("72776e")
const DECK:=Color("5f6864")
const QUAY:=Color("5f594f")
const TIDE:=PORT.SEA
const LANDING:=4.47
const KEEL:=Vector3(.0,TIDE,8.85)

func build(link:int,tier:int,alerted:bool,path:Array[Vector3],w:float)->void:
	_tier=tier
	_id=link
	_span=w
	_alarm=alerted
	_stop=path.back()
	walls.assign(ISLANDS)
	_sheet(Y*TIDE-Z*13.,X*81.,-Z*103.,NAVY,WATER)
	_walkway()
	_arrival()
	_launch()
	_sill()
	_gallery()
	_pumps(ISLANDS[0])
	_hauler(ISLANDS[1])
	_signal_post()
	_lifesaving_station()
	if not joined:_basin()

# Half-spans, for thin paint and facing plates on the large welded parts.
func _sheet(p:Vector3,u:Vector3,v:Vector3,tone:Color,finish_mode:float=.27,light:float=.0)->void:
	_quad(p-u-v,p+u-v,p+u+v,p-u+v,tone,finish_mode,light)

func _caution(p:Vector3,width:float,h:float,count:int,tone:Color=OCHRE,normal:Vector3=Z,reverse:bool=false)->void:
	var along:=Y.cross(normal)
	_sheet(p,along*width*.5,Y*h*.5,GRAPHITE)
	var pitch:=width/count
	var lift:=along*minf(h*.46,pitch*.225)*(-1. if reverse else 1.)+Y*h*.5
	for i in count:
		_sheet(p+normal*.003+along*pitch*(i-.5*(count-1)),along*.267*pitch,lift,tone)

func _walkway()->void:
	var w:=_span
	_slab(-w,w,GALLERY.end.y,LANDING,.0,DECK,PIER_STEEL)
	# Break the deck at the drains so the lights have vertices to fall on.
	for j in 4:
		var z:=GALLERY.end.y-3.5*j
		_slab(-w,w,z-3.5,z,.0,DECK,PIER_STEEL)
		for s:float in PAIR:
			var far_edge:=GALLERY.end.x*s
			_slab(w*s,far_edge,z-3.5,z,.0,STEEL,PIER_STEEL)
			for k in 2:
				var n:=13 if _tier>0 else 7
				var drain:=Vector3((5.86-k*1.53)*s,.008,z-1.75)
				_sheet(drain,X*.069,-Z*1.742,INK)
				for i in n:
					_sheet(drain+Z*(i/float(n-1)-.5)*3.228+Y*.004,X*.059,-Z*.017,GLOSS,.67)
	_slab(-w,w,_stop.z,GALLERY.position.y,.0,DECK,PIER_STEEL)
	for s:float in PAIR:
		var side:=X*s
		for i in 11:
			var mid:=side*1.454+Y*.009+Z*(3.15-i*2.4)
			_sheet(mid,X*.046,-Z*1.169,OCHRE if i in [0,1,2,9,10] else SALT)
			if _tier>0:
				_sheet(mid-side*.083,X*.008,-Z*1.169,INK)
				for k in 2:
					_sheet(mid+side*.154+Z*k*.88,X*.048,-Z*.127,METAL,.69)
		for z:float in [-6.06,-16.99]:
			for i in 6:
				_sheet(side*(1.962+i*.636)+Y*.011+Z*z,X*.157,-Z*.037,OCHRE)
		# A sliding gangway encased by a pair of fixed steel guides.
		var root:=side*(w-.071)+Z*GALLERY.position.y
		var end:=side*(w-.071)+_stop
		_rail(root,end,-side,STEEL)
		_stick(root+Y*1.207,end+Y*1.207,.075,.079,OCHRE)
		_stick(root-Y*.237,end-Y*.237,.269,.333,INK)
		_stick(root-Y*.174,end-Y*.174,.289,.096,CLAY)
		_box(root+Y*.104,Vector3(.171,.239,.26),NAVY)
		_box(root+Y*.126+Z*.134,Vector3(.112,.128,.022),LIGHT,.42,.83)
	for z:float in [-1.497,-6.37,-16.777,-20.92]:
		for s:float in PAIR:
			_sheet(Y*.015+Z*z+X*s*.196,X*.2+Z*s*.154,-Z*.066,LETTER,.345,.063)
	for z:float in [SHUTTER_Z,-18.61,_stop.z+.21,LANDING-.239]:
		var tread:=Z*z+Y*.014
		_sheet(tread,X*(w-.095),-Z*.092,GRAPHITE)
		for i in 17:_sheet(tread+Y*.004+X*(i-8.)*.181,X*.052,-Z*.064,METAL,.63)

# The pier here sits 1.106 m below the two loading aprons. They retain
# the red container and blue watch office visible on the final river run.
func _arrival()->void:
	for s:float in PAIR:
		var side:=X*s
		var apron:=side*7.623-Z*.812
		_box(apron-Y*.16,Vector3(11.806,2.211,5.07),GLOSS)
		_box(apron+Y*1.011,Vector3(11.806,.19,5.093),STONE)
		var rail:=side*1.911-Z*.558
		_box(rail+Y*1.212,Vector3(.149,.241,4.552),INK)
		_box(rail+Y*2.111,Vector3(.094,.113,4.322),OCHRE)
		for i in 4:
			var post:=rail+Z*(1.57-i*1.337)
			_box(post+Y*1.643,Vector3(.089,1.132,.116),ASH)
			_box(post-side*.131+Y*.526,Vector3(.092,1.056,.33),STEEL)
			_box(post-side*.192+Y*.714,Vector3(.037,.103,.276),LIGHT,.31,.77)
		var edge:=side*(_span-.057)+Z*3.054
		_box(edge-Y*.224,Vector3(.18,.392,2.969),INK)
		_box(edge+Y*.123,Vector3(.071,.178,2.81),ASH)
		_box(edge+Y*.92,Vector3(.071,.086,2.697),OCHRE)
		_box(edge+Y*.573,Vector3(.05,.045,2.698),TIN)
		for z:float in [1.749,4.36]:
			_box(side*(_span-.057)+Z*z+Y*.519,Vector3(.108,1.038,.119),STEEL)
		_caution(side*7.591+Y*.786+Z*1.741,11.694,.293,26)
		# Bow lines terminate in the eyelets on the fourth inflatable seam.
		var cleat:=side*1.561+Z*4.224
		_box(cleat+Y*.061,Vector3(.284,.128,.279),NAVY)
		_cyl(cleat+Y*.117,cleat+Y*.317,.108,INK)
		_cyl(cleat+Y*.316,cleat+Y*.401,.178,CLAY)
		for j in 5:
			var foot:=side*(2.734+j*2.219)+Z*1.783
			_box(foot+Y*.09,Vector3(.362,1.765,.288),GRAPHITE)
			_box(foot+Y*.392+Z*.147,Vector3(.173,.091,.044),METAL)
			if j%2==0:
				_rim(foot+Z*.237-Y*.102,Z,.437,.128,INK,12)
				_stick(foot+Z*.229+Y*.274,foot+Y*.861,.082,.066,GLOSS)
		var marker:=side*3.583+Z*1.383+Y*1.146
		_box(marker,Vector3(1.012,.13,.455),ASH)
		_box(marker+Y*.087,Vector3(.923,.076,.329),GLOW_WARM,.35,.879)
		_glow(marker+Y*.194,GLOW_WARM,.807)
		# Tapering portals keep the waterway visible over the outboards.
		_box(side*13.67+Y*2.729+Z*22.13,Vector3(.97,8.654,50.32),GLOSS)
		_box(side*12.976+Y*.443+Z*22.634,Vector3(.519,1.071,49.047),ASH)
		for j in 4:
			var pier:=side*11.785+Z*(4.991+j*8.954)
			_box(pier+Y*5.028,Vector3(1.34,12.583,1.632),STONE)
			_box(pier+Y*.521,Vector3(1.572,1.648,2.153),NAVY)
			_stick(pier+Y*5.792,pier-side*3.768+Y*9.761,.644,.683,BLUE)
			_box(pier+Y*3.721-side*.748,Vector3(.126,2.861,.239),FROST,.18,.767)
			_box(pier+Y*5.451,Vector3(1.524,.573,1.778),CLAY)
			if _tier>0:
				_box(pier+Y*1.68,Vector3(1.671,.247,1.854),TIN)
				_cyl(pier+side*.834+Y*.249,pier+side*.834+Y*9.67,.221,MAROON)
		for j in 3:
			var block:=side*(7.16+6.71*j)+Z*(56.94+j*3.411)
			_box(block+Y*3.2,Vector3(7.21,9.118,6.811),STONE)
			_box(block+Y*4.69,Vector3(7.266,1.378,6.982),BLUE)
			_box(block+Y*7.83,Vector3(7.417,.447,7.022),STEEL)
	_box(Y*10.379+Z*15.367,Vector3(30.,1.04,38.021),ASH)
	_outfall()
	for j in 4:
		var beam:=Z*(4.991+j*8.954)+Y*9.371
		_box(beam,Vector3(27.55,1.19,.858),BLUE)
		_box(beam-Y*.544,Vector3(27.55,.144,1.12),NAVY)
		_box(beam-Y*.642,Vector3(3.575,.131,.531),FROST,.28,.921)
	if _tier>0:
		for s:float in PAIR:
			_cyl(X*5.674*s+Y*8.749-Z*1.157,X*5.674*s+Y*8.749+Z*28.337,.193,CLAY,9)
	_freight(Vector3(-6.875,1.106,-.497),5.621,2.568,CLAY)
	_watch(Vector3(7.125,1.106,-.454),5.098,3.783)
	_case(Vector3(-3.329,1.106,.579),1.143,1.106,1.492,KELP)
	_case(Vector3(-4.953,1.106,1.251),1.493,.618,.904,OAK)
	_box(Z*LANDING-Y*.431,Vector3(3.427,.789,.154),NAVY)
	_caution(Z*(LANDING+.082)-Y*.155,3.361,.211,11)
	# A few spent cases under the cleat recall the incoming fire.
	for i in (9 if _tier>0 else 4):
		var casing:=Vector3(.98+.19*sin(7.61*i),.014,2.069+i*.199)
		var run:=Vector3(.031*cos(i*2.274),.0,.031*sin(i*2.274))
		_cyl(casing-run,casing+run,.012,BRASS,5)
		if _tier>0:
			_cyl(casing+run,casing+run*1.146,.013,TIN,5)
			_cyl(casing-run,casing-run*1.173,.008,INK,5)
	# A short boarding plate reaches the stem of the boat.
	var gang:=Z*5.017
	_box(gang-Y*.032,Vector3(.947,.083,1.244),TIN,PIER_STEEL)
	for n in 7:
		_box(gang+Y*.014+Z*(n-3.)*.174,Vector3(.918,.032,.044),ASH)
	for s:float in PAIR:
		_box(gang+X*s*.469+Y*.034,Vector3(.043,.099,1.228),OCHRE)

# Follow the same 13 stations as the launch on the river. The parked boat
# has a cracked windscreen, deflated port collar and a folded gun on its rack.
func _launch()->void:
	var keel:=KEEL
	var rubber:=Color("344148")
	_chamfer(keel+Y*.16,Vector3(2.163,.418,4.599),.271,.058,INK)
	_box(keel+Y*.37+Z*.237,Vector3(2.029,.096,3.68),STEEL,PIER_STEEL)
	_chamfer(keel+Y*.459-Z*2.267,Vector3(1.649,.31,1.921),.279,.057,NAVY)
	for s:float in PAIR:
		var side:=X*s
		var prev:=Vector3.ZERO
		var radius:=.0
		for j in RHIB.STATIONS.size():
			var row:Array=RHIB.STATIONS[j]
			var hit:=s<.0 and j in [3,4,5]
			var next:=keel+Vector3(s*row[1],row[2]-.109*int(hit),row[0])
			var r:float=row[3]*(.724 if hit else 1.)
			if j>0:
				_skin_panel(prev,next,radius,r,rubber if not hit else INK)
				if j in [3,4,8,10]:
					var a:=prev.lerp(next,.369)
					var b:=prev.lerp(next,.701)
					_skin_panel(a,b,lerpf(radius,r,.369)+.014,lerpf(radius,r,.701)+.014,OCHRE)
					_skin_panel(b,prev.lerp(next,.787),lerpf(radius,r,.701)+.014,lerpf(radius,r,.787)+.014,SALT)
				if j in [4,5,6,7,8,9,10]:
					_stick(prev+side*radius,next+side*r,.067,.094,INK)
					var hole:=next+Y*r
					_box(hole,Vector3(.137,.071,.184),BLACK)
					_stick(hole,prev+Y*radius,.032,.038,SALT)
					if j==4:
						_lead(side*1.561+Z*4.224+Y*.22,hole,.091,.031,PLY)
						_box(hole+Y*.038,Vector3(.088,.034,.167),METAL)
				if j<11:
					_quad(prev,next,next-Y*.573,prev-Y*.573,INK)
					_quad(prev,next,Vector3(.0,next.y-.192,next.z),Vector3(.0,prev.y-.192,prev.z),NAVY)
				if hit:
					for k in 3:
						var tear:=prev.lerp(next,.51)+Y*(radius+r)*.477+Z*(k-1.)*.087
						_sheet(tear,X*.103,-Z*.039+X*.024,ASH if k==1 else SHADE)
			prev=next
			radius=r
		_cyl(prev,prev+Z*.112,radius,INK,9,.021)
		var motor:=keel+side*.453+Z*2.369
		_chamfer(motor+Y*.612,Vector3(.592,.794,.741),.108,.108,rubber)
		_box(motor+Y*.814,Vector3(.602,.069,.751),INK)
		_box(motor+Y*.693-Z*.381,Vector3(.427,.047,.032),STONE)
		var rail:=keel+side*1.021+Y*1.479+Z*1.982
		_stick(rail,rail-Y*.836-Z*.236,.076,.076,STEEL)
		_stick(rail,rail-Y*.839+Z*.294,.053,.053,TIN)
		_box(rail,Vector3(.213,.179,.213),INK)
		_box(rail+Y*.038,Vector3(.22,.066,.224),RED,.67,.398)
		_cyl(rail,rail+Y*(1.283 if s<.0 else .361)+Z*.155,.022,GRAPHITE,6)
		_box(keel+side*.78+Y*.622+Z*1.409,Vector3(.706,.451,.794),rubber)
		_box(keel+side*.78+Y*.859+Z*1.409,Vector3(.716,.083,.808),INK)
		var stay:=keel+side*.75+Y*1.863-Z*1.007
		_stick(stay,stay-Y*.487-Z*.384,.053,.061,ASH)
		_stick(stay,stay-Y*1.141,.053,.061,TIN)
		_box(stay-Y*.394,Vector3(.137,.086,.237),GREEN if s>0. else CLAY,.44,.691)
		if _tier>0:
			_box(motor+Y*.957,Vector3(.463,.122,.418),INK)
			_box(motor+Y*.988,Vector3(.278,.078,.441),TIN)
			for j in 4:
				var slot:=motor+Y*(.403+j*.061)-Z*.377
				_sheet(slot,X*.226,Y*.019,INK)
			_box(rail+Y*.167,Vector3(.219,.058,.24),ASH)
			_lead(rail-Y*.116,rail-Y*.577+Z*.301,.129,.018)
	var dash:=keel+Y*.91-Z*.984
	_chamfer(dash,Vector3(1.374,1.039,.687),.127,.041,STEEL)
	_box(dash+Y*.486,Vector3(1.509,.123,.721),INK)
	var glass:=dash+Y*.754-Z*.072
	_prism(glass,X*.723,Y*.214+Z*.051,Z*.016,NAVY,GLASS_PANEL)
	_box(glass+Y*.224+Z*.05,Vector3(1.576,.046,.052),INK)
	var chip:=glass-Z*.028-X*.342
	_sheet(chip,X*.041,Y*.044+Z*.009,SHADE)
	for i in 7:
		var d:=Vector3(.154*cos(i*.899),.132*sin(i*.899),.031*sin(i*.899))
		_tri(chip-X*.012,chip+X*.011,chip+d,ZINC)
		_stick(chip+d,chip+d*1.49+X*.037,.006,.008,SALT)
	# Pivoted toward starboard to leave the boarding plate clear.
	var stand:=keel-Z*2.238
	_cyl(stand+Y*.573,stand+Y*1.387,.128,STEEL,9)
	_cyl(stand+Y*1.374,stand+Y*1.596,.203,BLACK,10)
	var pivot:=stand+Y*1.681
	var bore:=(X*.92-Z*.63-Y*.24).normalized()
	var cross:=bore.cross(Y).normalized()
	_stick(pivot-bore*.434,pivot+bore*.596,.304,.308,INK)
	_stick(pivot-bore*.407+Y*.171,pivot+bore*.416+Y*.171,.214,.046,STEEL)
	_cyl(pivot+bore*.516,pivot+bore*1.661,.053,BLACK,7)
	_cyl(pivot+bore*1.582,pivot+bore*1.694,.084,ASH,7)
	_cyl(pivot+bore*1.683,pivot+bore*1.701,.06,BLACK,7)
	_stick(pivot-cross*.107,pivot-cross*.354,.241,.107,TIN)
	_stick(pivot-cross*.354-bore*.272,pivot-cross*.354+bore*.24,.279,.341,KELP)
	if _tier>0:
		# Keep the exposed cartridge belt seated on the bent feed tray.
		var tray:=pivot-cross*.284+Y*.124
		_stick(tray-cross*.209,tray+cross*.109,.261,.066,NAVY)
		for i in 6:
			var shell:=pivot-cross*(.126+i*.064)+Y*.119
			_cyl(shell-bore*.098,shell+bore*.145,.026,BRASS,6)
			_cyl(shell+bore*.145,shell+bore*.197,.026,PLY,6,.006)
		for i in 2:
			var brace:=pivot+bore*(i*.91-.25)+cross*.346
			_stick(brace,brace-cross*.288,.067,.086,GRAPHITE)
		_box(keel+Y*.723+Z*1.169,Vector3(.81,.198,.644),NAVY)
		_box(keel+Y*.812+Z*1.169,Vector3(.838,.064,.661),BLUE)
		_rim(dash+Y*.469+Z*.677,Z,.173,.027,GRAPHITE,13)
		_cyl(dash+Y*.281+Z*.326,dash+Y*.469+Z*.677,.042,TIN,6)
		for j in 3:
			var dial:=dash+Y*.469+Z*.686
			_stick(dial,dial+X*cos(TAU*j/3.)*.173+Y*sin(TAU*j/3.)*.173,.037,.017,ASH)
		_cyl(pivot-bore*.39+cross*.346,pivot+bore*1.168+cross*.346,.153,KELP,10)
		_cyl(pivot+bore*1.14+cross*.346,pivot+bore*1.218+cross*.346,.166,INK,10)
		for i in 4:
			var wrap:=pivot+bore*(.26*i-.14)+cross*.346
			_cyl(wrap,wrap+bore*.057,.159,BLACK,10)

func _sill()->void:
	var root:=Z*SHUTTER_Z
	var lintel:=root+Y*3.886
	_box(root+Y*6.684,Vector3(27.65,6.122,1.368),STONE)
	_box(lintel+Z*.636,Vector3(4.538,.513,.842),NAVY)
	_box(lintel+Z*1.08,Vector3(3.198,.127,.101),GLOW_WARM,.39,.871)
	_box(lintel+Y*.774+Z*.756,Vector3(11.91,.327,.196),MAROON)
	_box(lintel-Y*.269+Z*1.854,Vector3(2.366,.087,.195),GLOW_WARM,.34,.815)
	_glow(lintel+Z*1.24,GLOW_WARM,1.164)
	_box(lintel+Y*3.026+Z*1.168,Vector3(3.274,1.177,.23),BLUE)
	_box(lintel+Y*3.026+Z*1.299,Vector3(3.057,.976,.057),INK)
	var badge:=lintel+Y*3.014+Z*1.342
	_print(badge-X*.669,X,Y,"04",.67,PEARL)
	_box(badge,Vector3(.038,.681,.014),OCHRE)
	_tri(badge+X*.322-Y*.217,badge+X*.711-Y*.217,badge+X*.861+Y*.324,SALT)
	_tri(badge+X*.804-Y*.217,badge+X*1.211-Y*.217,badge+X*.9+Y*.273,SALT)
	_sheet(badge+X*.767-Y*.294,X*.459,Y*.027,SALT)
	_box(lintel+Y*2.05,Vector3(13.668,.634,2.553),NAVY)
	_caution(lintel+Y*2.049+Z*1.282,12.918,.312,29)
	_box(lintel-Z*.957+Y*.219,Vector3(5.117,.931,.779),BLUE)
	_print(lintel-Z*1.361+Y*.198,-X,Y,"04",.435,LETTER)
	for s:float in PAIR:
		var side:=X*s
		_box(root+side*(6.346+_span)+Y*1.353,Vector3(12.079,4.679,3.944),STONE)
		var pillar:=root+side*1.876
		_box(pillar+Y*1.876+Z*.622,Vector3(.327,3.759,.673),BLUE)
		_box(pillar+Y*1.974+Z*.982,Vector3(.286,3.634,.088),NAVY)
		_box(pillar+Y*2.144+Z*1.049,Vector3(.097,2.847,.058),GLOW_WARM,.49,.919)
		_box(pillar+Y*1.987-Z*.976,Vector3(.313,4.026,2.001),ASH)
		_box(pillar+Y*1.86-Z*1.996,Vector3(.281,3.88,.169),BLUE)
		_box(pillar+Y*1.91-Z*2.097,Vector3(.066,2.84,.062),TIN)
		_box(pillar+Y*.527,Vector3(.317,1.084,3.952),INK)
		for j in 5:
			var hinge:=pillar+Y*(.563+j*.702)+Z*1.071
			_box(hinge,Vector3(.246,.107,.095),ASH)
			_box(hinge+Z*.052,Vector3(.112,.066,.032),TIN)
		var rail:=root+side*1.703+Y*1.177
		_box(rail,Vector3(.046,.247,3.942),BLUE)
		_box(rail-side*.024,Vector3(.022,.04,3.941),OCHRE)
		for i in 5:
			_box(rail+Y*1.127+Z*(i-2.)*.772,Vector3(.055,2.041,.081),GLOSS)
		var post:=root+side*6.268+Z*2.617+Y*4.168
		_box(post,Vector3(.934,8.726,1.552),BLUE)
		_box(post+Z*.8,Vector3(.415,8.126,.256),INK)
		_box(post+Z*.945,Vector3(.146,7.647,.092),GLOW_WARM,.36,.814)
		var plate:=root+side*3.876+Y*2.379+Z*1.997
		_box(plate,Vector3(2.564,1.92,.117),NAVY)
		for j in 8:_box(plate+Y*(j-3.5)*.219+Z*.072,Vector3(2.393,.076,.123),STEEL)
		if _tier>0:
			for k in 3:
				var cable:=root+side*1.664+Y*(3.049+k*.093)
				_cyl(cable+Z*1.025,cable-Z*1.993,.029,MAROON if k==0 else TIN,7)
			for j in 4:
				var shoe:=root+side*1.681+Y*3.145+Z*(.992-j*.994)
				_box(shoe,Vector3(.089,.324,.058),NAVY)
				_box(shoe+Y*.301,Vector3(.051,.402,.063),TIN)
			_lead(post+Y*2.851,root+side*12.774+Y*8.778+Z*4.268,1.392,.047)
			_lead(post+Y*3.25,root+side*12.774+Y*8.778+Z*4.268,.927,.034)
	_box(root+Y*3.786,Vector3(3.474,.357,3.974),INK)
	_box(root+Y*3.589-Z*1.483,Vector3(1.514,.116,.288),FROST,.34,.851)

# The origin rides on the lower edge of the moving slats.
func shutter()->ArrayMesh:
	_box(Y*1.102,Vector3(3.646,2.172,.104),NAVY)
	for j in 13:
		var rib:=Y*(.181+j*.158)
		_box(rib,Vector3(3.632,.139,.133),BLUE.lightened(.029*(j%3)))
		_box(rib+Y*.059,Vector3(3.632,.021,.156),GLOSS,.65)
	_box(Y*.098,Vector3(3.667,.189,.188),INK)
	_caution(Y*.132+Z*.102,3.491,.139,14,SALT)
	_caution(Y*.132-Z*.106,3.491,.139,14,SALT,-Z)
	return finish()

func _gallery()->void:
	# Five haunched ribs carry the service mains across the side channels.
	# The outer bays are open over water, behind continuous guard rails.
	_box(Vector3(.0,4.92,-11.54),Vector3(17.18,.68,14.55),GLOSS)
	for s:float in PAIR:
		var side:=X*s
		var bay:=side*6.367-Z*11.6
		_box(bay-Y*.363,Vector3(.243,.659,14.),ASH)
		_box(bay+side*2.321+Y*1.95,Vector3(.397,6.017,14.741),GLOSS)
		_box(bay+side*2.123+Y*.15,Vector3(.102,1.314,14.76),NAVY)
		_box(bay+side*1.972-Y*.39,Vector3(.152,.213,14.94),KELP)
		_box(bay+Y*.138,Vector3(.067,.189,14.031),INK)
		_box(bay+Y*.521,Vector3(.051,.049,14.031),TIN)
		_box(bay+Y*.982,Vector3(.088,.094,14.031),OCHRE)
		for j in 9:
			var rail:=bay+Z*(j-4)*1.744
			_box(rail+Y*.538,Vector3(.071,1.089,.101),STEEL)
		for j in 3:
			var a:=side*(_span+.061+1.528*j)+Z*GALLERY.position.y
			_box(a+side*.78+Y*.985,Vector3(1.568,.092,.093),OCHRE)
			_box(a+side*.78+Y*.464,Vector3(1.568,.055,.06),TIN)
			_box(a+Y*.508,Vector3(.094,1.028,.093),ASH)
		var mains:=bay-side*1.634+Y*3.579
		for k in 2:
			var run:=mains-side*k*.713
			_cyl(run-Z*7.36,run+Z*7.069,.289 if k==0 else .193,CLAY if k==0 else STEEL,11)
		var aft:=bay+Z*7.273-side*1.751
		_box(aft+Y*1.923,Vector3(5.663,3.876,.099),GLOSS)
		_box(aft+Y*1.08-Z*.113,Vector3(5.72,.246,.124),BLUE)
		_box(aft+Y*2.324-Z*.122,Vector3(3.748,1.437,.159),GRAPHITE)
		for n in 6:
			_box(aft+Y*(1.764+n*.231)-Z*.22,Vector3(3.612,.063,.096),STEEL)
		_box(aft+Y*3.196-Z*.208,Vector3(2.641,.084,.273),FROST,.43,.644)
		for j in 5:
			var post:=bay+side*.338+Z*(j-2)*3.499
			_box(post+Y*1.892,Vector3(.51,5.36,.367),BLUE)
			_box(post+Y*1.269-side*.229,Vector3(.117,3.671,.316),NAVY)
			_box(post+Y*1.074,Vector3(.57,.259,.459),TIN)
			_stick(post+Y*2.196,post+Y*4.347-side*2.609,.303,.278,STEEL)
			var flange:=mains+Z*(j-2)*3.499
			_cyl(flange-Z*.048,flange+Z*.048,.344,ASH,10)
			_box(flange-side*.337-Y*.329,Vector3(1.478,.106,.174),NAVY)
			if _tier>0:
				for r:float in PAIR:
					_box(flange-side*(.351+r*.678)+Y*.284,Vector3(.059,1.236,.079),TIN)
				var run:=flange-side*.713
				_cyl(run-Z*.073,run+Z*.073,.238,SALT,10)
			if j==4:continue
			var alcove:=post+side*1.609+Z*1.736
			_box(alcove+Y*1.379,Vector3(.168,2.819,2.991),ASH)
			_box(alcove-side*.092+Y*1.393,Vector3(.104,2.535,2.713),NAVY)
			for i in 5:
				_box(alcove-side*.207+Z*(i-2.)*.513+Y*1.349,Vector3(.207,2.539,.099),GLOSS)
			var sill:=alcove-side*.382+Y*2.728
			_box(sill,Vector3(.363,.156,2.769),INK)
			if (j==1 and s<.0) or (j==2 and s>.0):
				_box(sill-side*.077-Y*.082,Vector3(.234,.05,2.152),GLOW_WARM,.32,.83)
				_glow(sill-side*.257-Y*.19,GLOW_WARM,1.072)
			if _tier>0:
				var conduit:=post+side*.874
				_cyl(conduit-Y*1.164,conduit+Y*4.613,.176,MAROON,9)
				for i in 4:
					var band:=conduit+Y*(.144+i*1.183)
					_cyl(band,band+Y*.146,.224,TIN,9)
				_lead(post+Y*3.023,post+Z*3.499+Y*3.023,.687,.024)
		var forward:=mains-Z*7.337
		_box(forward-Y*.038,Vector3(.841,.764,.093),MAROON)
		_box(forward+Y*.104,Vector3(.274,1.354,.271),ASH)
		var gasket:=bay-side*3.537+Y*4.047
		_cyl(gasket-Z*7.014,gasket+Z*7.031,.114,MAROON)
		if _tier>0:
			_cyl(gasket-Z*7.014-side*.244,gasket+Z*7.031-side*.244,.077,STEEL)
	for i in 5:
		var truss:=Y*4.282-Z*(4.594+i*3.5)
		_box(truss,Vector3(14.189,.421,.278),BLUE)
		_box(truss-Y*.218,Vector3(13.966,.088,.391),NAVY)
		for s:float in PAIR:
			var clip:=truss+X*s*1.976
			_box(clip-Y*.14,Vector3(.146,.392,.431),TIN)
			if _tier>0 and i<4:
				_lead(clip-Y*.18,clip-Z*3.5-Y*.18,.418,.026)
		if i%2==0:
			for s:float in PAIR:
				_box(truss+X*s*.964-Y*.411,Vector3(.071,.426,.147),INK)
			_grid_light(truss-Y*.639,2.25,FROST)
	_box(Y*4.187+Z*GALLERY.position.y,Vector3(13.14,.372,.421),BLUE)
	_caution(Y*4.198+Z*(GALLERY.position.y-.224),11.814,.214,36,OCHRE,-Z)

func _baseplate(zone:Rect2)->Vector3:
	var v:=zone.get_center()
	var p:=Vector3(v.x,.0,v.y)
	var d:=zone.size.y
	_box(p+Y*.138,Vector3(zone.size.x,.276,d),INK)
	_box(p+Y*.254,Vector3(2.126,.084,d-.04),STEEL)
	_box(p+Y*.218,Vector3(2.17,.047,d-.019),OCHRE)
	for s:float in PAIR:
		var tip:=p+Z*(d*.5-.123)*s
		_box(tip+Y*.345,Vector3(2.07,.176,.231),ASH)
		_box(tip+Y*.323+Z*s*.119,Vector3(.783,.081,.021),SALT)
		for k:float in PAIR:
			var stud:=tip+X*k*.873
			_box(stud+Y*.451,Vector3(.156,.065,.151),TIN)
			if _tier>0:_cyl(stud+Y*.478,stud+Y*.52,.054,GRAPHITE,6)
		if _tier>0:
			for i in 10:
				_box(p+Y*.105+X*s*1.104+Z*(i-4.5)*.594,Vector3(.018,.102,.089),TIN)
	return p+Y*.301

# Pressure reservoirs and the distribution manifold on the port island.
func _pumps(zone:Rect2)->void:
	var p:=_baseplate(zone)
	for j in 2:
		var at:=p-Z*(2.29*j-.763)
		var h:=2.327-j*.43
		var lid:=at+Y*h
		_cyl(at,lid,.83,BLUE,17)
		_cyl(lid,lid+Y*.216,.827,GLOSS,17,.68)
		_cyl(lid+Y*.199,lid+Y*.342,.677,TIN,17,.237)
		_cyl(lid+Y*.332,lid+Y*.548,.189,NAVY,9)
		_cyl(lid+Y*.548,Vector3(at.x,4.637,at.z),.111,CLAY,9)
		for t:float in [.12,.84]:
			var ring:=at+Y*h*t
			_cyl(ring,ring+Y*.087,.868,TIN,15)
		var dial:=at+Y*(h-.693)+X*.852
		_pressure(dial,X,.187,1.674*j-.458)
		var handle:=dial-Y*.469
		_cyl(handle-X*.179,handle+X*.121,.109,NAVY)
		_wheel(handle+X*.146,X,.198,CLAY)
		_box(at-X*.831+Y*h*.526,Vector3(.078,h*.523,.297),NAVY)
		_box(at-X*.881+Y*h*.526,Vector3(.041,h*.477,.186),KELP)
		_sheet(at-X*.904+Y*h*.447,Z*.061,Y*h*.138,PROBE,.46,.307)
		if _tier>0:
			for k in 8:
				var rad:=Vector3(cos(k*.7854),.0,sin(k*.7854))
				var pin:=at+Y*h*.84+rad*.878
				_cyl(pin-rad*.034,pin+rad*.026,.041,GRAPHITE,6)
			for k in 7:_sheet(at-X*.908+Y*h*(.335+.062*k),Z*.066,Y*.014,LETTER)
			for t:float in PAIR:
				var pick:=at+Y*.126+X*t*.726+Z*.561
				_cyl(pick,pick+Y*(h-.226),.052,METAL)
				_cyl(pick+Y*(h-.347),pick+Y*(h-.178),.088,INK)
			var plug:=lid+X*.496+Z*.534
			_cyl(plug-Y*.394,plug+Y*.05,.092,NAVY,8)
			if j==0:
				_lead(plug,plug-Z*2.29-Y*.43,.671,.024)
	var front:=p+Z*2.587
	_box(front+Y*.602,Vector3(1.554,1.178,1.135),NAVY)
	_box(front+Y*1.27,Vector3(1.686,.186,1.263),BLUE)
	_caution(front+Y*1.259+Z*.64,1.544,.147,8)
	for i in 7:_box(front+Y*(.169+i*.136)+Z*.598,Vector3(1.338,.057,.104),STEEL)
	for s:float in PAIR:
		var line:=front+Y*1.371+X*s*.466
		_tube([line,line+Y*.474,line+Y*.646-Z*.11,line+Y*.706-Z*.253,line+Y*.706-Z*1.428],X,.162,MAROON if s<0 else STEEL,9)
		_cyl(line+Y*.079,line+Y*.174,.211,ZINC,9)
		var tail:=p+X*s*.421-Z*2.847
		_cyl(tail,tail+Y*1.258,.304,INK,9)
		_cyl(tail+Y*.213,tail+Y*.985,.329,KELP,9)
		_cyl(tail+Y*1.174,tail+Y*1.261,.352,TIN,9)
	if _tier>0:
		_pressure(front+Y*1.79+Z*.136,Z,.213,-.68)
		_cyl(front+Y*1.254,front+Y*1.792,.044,TIN)
		_box(front+Y*.711,Vector3(1.594,.071,1.161),SALT)
		for s:float in PAIR:
			var weld:=p+X*.912*s
			_cyl(weld+Z*2.614+Y*.177,weld-Z*2.797+Y*.177,.104,OXIDE,9)

# Twin windlasses on exposed bearings. The take-up cable disappears
# through a slot in the deck, clear of the crosswalk at the island ends.
func _hauler(zone:Rect2)->void:
	var p:=_baseplate(zone)
	for i in 2:
		var base:=p+Z*(1.529-i*2.731)
		var axle:=base+Y*(.861+i*.194)
		var r:=.639+i*.114
		_cyl(axle-X*.784,axle+X*.784,r*.76,INK,14)
		var turns:=16 if _tier>0 else 8
		var pitch:=1.289/turns
		for k in turns:
			var point:=axle+X*(pitch*k-.645)
			_cyl(point,point+X*pitch*.841,r*.794,GLOSS if k%3 else TIN,12)
		for s:float in PAIR:
			var side:=X*s
			var hub:=axle+side*.706
			_cyl(hub-side*.057,hub+side*.048,r,CLAY,16)
			_cyl(hub+side*.046,hub+side*.066,r*.829,MAROON,16)
			_cyl(hub+side*.051,hub+side*.238,r*.364,INK,12)
			_cyl(hub+side*.226,hub+side*.333,r*.26,TIN,10)
			_cyl(hub+side*.303,hub+side*.351,r*.14,GRAPHITE,8)
			for dir:float in PAIR:
				var foot:=base+side*.891+Z*dir*.629
				_stick(foot,hub+side*.188,.149,.214,CLAY)
				_box(foot+Y*.058,Vector3(.324,.164,.372),NAVY)
			if _tier>0:
				_rim(hub+side*.073,X,r*.9,.025,BRASS,19)
				for j in 8:
					var spoke:=Y*cos(j*.7854)+Z*sin(j*.7854)
					var ring:=hub+side*.087
					_stick(ring+spoke*r*.303,ring+spoke*r*.852,.068,.078,CLAY)
					_cyl(ring+spoke*r*.69,ring+spoke*r*.69+side*.079,.031,GRAPHITE,6)
		var slot:=base-Z*(r+.253)
		_box(slot,Vector3(1.216,.071,.232),BLACK)
		_stick(slot,axle-Z*r*.758,.057,.055,BLACK)
		_box(slot+Y*.12-Z*.151,Vector3(1.411,.227,.174),MAROON)
		_caution(slot+Y*.122-Z*.247,1.252,.139,8,OCHRE,-Z)
	var guard:=p+Z*.174
	_box(guard+Y*.79,Vector3(1.996,1.596,.473),MAROON)
	_box(guard+Y*1.666,Vector3(2.05,.194,.547),CLAY)
	_caution(guard+Y*1.682+Z*.279,1.94,.133,9,SALT)
	var panel:=p+Z*2.585
	_box(panel+Y*.491,Vector3(1.664,1.,.459),CLAY)
	_box(panel+Y*.61+Z*.251,Vector3(1.391,.512,.075),INK)
	_box(panel+Y*1.018,Vector3(1.72,.111,.545),NAVY)
	for i in 6:
		var knob:=panel+Y*.606+Z*.302+X*(i-2.5)*.198
		_box(knob,Vector3(.124,.279,.058),GLOSS)
		_sheet(knob+Y*.071+Z*.032,X*.041,Y*.037,BRASS if i==3 else SALT,.32,.295)
	if _tier>0:
		for s:float in PAIR:
			_lead(guard+Y*1.666+X*.866*s,panel+Y*.928+X*.761*s,.446,.034)
			var pole:=guard+X*.902*s
			_cyl(pole+Y*1.717,pole+Y*4.313,.061,TIN,7)
			_cyl(pole+Y*1.716,pole+Y*2.041,.113,ASH,7)

# The unpowered ruby lens, safety cage and switch remain when the
# illuminated cover is hidden. Both lens meshes share a local pivot.
func _signal_post()->void:
	var p:=SIGNAL
	_box(p+X*.261-Y*.184,Vector3(.153,2.813,.731),BLUE)
	_box(p+X*.162,Vector3(.076,1.473,.589),INK)
	_box(p+X*.035-Y*.169,Vector3(.358,.076,.487),ASH)
	_cyl(p-Y*.146,p+Y*.137,.133,BERRY,12)
	for s:float in PAIR:
		_cyl(p+Y*s*.131,p+Y*s*.182,.181,INK,12)
		_cyl(p+Y*s*.157,p+Y*s*.18,.19,OCHRE,12)
		_box(p-X*.112+Z*s*.13,Vector3(.021,.281,.019),TIN)
	var button:=p-Y*.369+X*.081
	_box(button,Vector3(.143,.309,.314),MAROON)
	_box(button-X*.081,Vector3(.047,.223,.167),ASH)
	_stick(button-X*.087-Y*.036,button-X*.176+Y*.031,.061,.086,ZINC)
	_box(p+X*.079+Y*.38,Vector3(.387,.095,.615),BLUE)
	_cyl(p+X*.251+Y*.089,p+X*.251+Y*3.071,.093,INK)
	_box(p+Y*.261,Vector3(.161,.164,.236),NAVY)
	_print(p-X*.083+Y*.258,Z,Y,"04",.103,SALT)

func signal_lamp()->ArrayMesh:
	_cyl(-Y*.132,Y*.132,.144,ALERT,16,-1.,.473,.941)
	for i in 4:
		var line:=Y*(i-1.5)*.058
		_cyl(line-Y*.012,line+Y*.012,.15,Color("ffb091"),16,-1.,.79,.961)
	return finish()

func _lifesaving_station()->void:
	var p:=Vector3(-6.412,1.629,-7.211)
	_box(p-X*.273-Z*.479,Vector3(.119,.487,1.173),ASH)
	_box(p-X*.192,Vector3(.217,1.398,.744),BLUE)
	_box(p+Y*.494,Vector3(.211,.159,.247),INK)
	_rim(p,X,.397,.104,CLAY,24,true)
	for s:float in PAIR:
		_box(p-X*.081+Z*s*.303-Y*.211,Vector3(.179,.117,.114),STEEL)
	if _tier==0:return
	for i in 8:
		var angle:=TAU*i/8.
		var a:=Z*cos(angle)+Y*sin(angle)
		var b:=Z*cos(angle+.7854)+Y*sin(angle+.7854)
		_stick(p+a*.504,p+a*.572,.042,.034,SALT)
		_stick(p+a*.572,p+b*.572,.021,.021,OAK)
	var bag:=p-X*.038+Z*.981-Y*.036
	_chamfer(bag,Vector3(.296,.566,.651),.044,.031,KELP)
	_box(bag+Y*.159,Vector3(.328,.138,.678),PINE)
	for s:float in PAIR:
		var strap:=bag+Z*s*.184
		_box(strap,Vector3(.351,.578,.071),INK)
		_box(strap+X*.186+Y*.037,Vector3(.036,.092,.094),TIN)
		_box(strap-Y*.268-X*.046,Vector3(.318,.053,.145),GLOSS)
	_box(bag-X*.093-Y*.312,Vector3(.266,.107,.839),ASH)
	_box(bag-X*.233-Z*.451-Y*.081,Vector3(.115,.538,1.616),GLOSS)

func _watch(p:Vector3,w:float,d:float)->void:
	_box(p+Y*.714,Vector3(w,1.429,d),BLUE)
	_box(p+Y*2.117,Vector3(w-.031,1.369,d-.031),NAVY,GLASS_PANEL)
	_box(p+Y*2.834,Vector3(w+.232,.147,d+.292),ASH)
	_box(p+Y*2.958,Vector3(w+.571,.154,d+.607),BLUE)
	_box(p+Y*1.407,Vector3(w+.116,.119,d+.153),TIN)
	_box(p+Y*2.731+Z*(d*.5+.134),Vector3(w*.741,.081,.104),FROST,.32,.775)
	for s:float in PAIR:
		for j in 5:
			var jamb:=p+Y*2.097+X*(j-2)*w*.243+Z*s*d*.493
			_box(jamb,Vector3(.098,1.346,.121),ASH)
		for j in 3:
			_box(p+Y*2.036+X*s*w*.498+Z*(j-1)*d*.248,Vector3(.14,1.278,.094),STEEL)
		var plate:=p+Y*.808+X*s*(w*.5+.012)
		_box(plate,Vector3(.084,.733,d*.772),INK)
		for j in 4:_sheet(plate+Y*(j-1.5)*.152+X*s*.049,Z*d*.354,Y*.021,GLOSS)
	var front:=p+Y*.752+Z*(d*.5+.033)
	_box(front,Vector3(w*.81,.921,.094),NAVY)
	for i in 5:_sheet(front+Y*(i-2)*.159+Z*.054,X*w*.374,Y*.026,TIN)

func _freight(p:Vector3,w:float,d:float,tone:Color)->void:
	var top:=2.72
	var mid:=p+Y*1.36
	_box(mid,Vector3(w,top,d),tone)
	var front:=mid+Z*(d*.5)
	for s:float in PAIR:
		var side:=mid+X*s*w*.5
		_box(mid+Y*s*1.267,Vector3(w+.127,.124,d+.152),tone.darkened(.312))
		_box(side,Vector3(.111,2.699,d+.159),ASH)
		var n:=ceili(d/.337)
		for j in n:
			var rib:=side+X*s*.063+Z*d*((j+.5)/n-.5)
			_sheet(rib,Z*.078,Y*1.186,tone.lightened(.094))
			_sheet(rib-Z*.075,Z*.024,Y*1.186,tone.darkened(.27))
		var bar:=front+X*s*w*.281+Z*.068
		_box(bar,Vector3(.062,2.468,.063),TIN,.627)
		for j:float in PAIR:
			_box(bar+Y*j*.851,Vector3(.108,.133,.093),GRAPHITE)
	_sheet(front+Z*.013,Y*1.233,X*.021,INK)
	_print(front+Z*.032+Y*.613,X,Y,"B07-32",.188,SALT)
	for i in 4:
		_sheet(front+Z*.017+Y*(i*.526-.926),X*w*.482,Y*.041,tone.darkened(.272))

# Match the destination's survey in the camera's local frame. The landing
# is 1.17 m behind the actual start on the quay (threshold.gd).
func _basin()->void:
	var port:=_stop-Z*5.17
	var lip:=port.z
	_slab(-16.,16.,lip+2.,_stop.z,.0,QUAY)
	_slab(-16.,4.6,lip-12.4,lip+2.,.0,QUAY)
	_slab(-16.,16.,lip-15.,lip-12.4,.0,QUAY)
	_slab(-16.,-4.8,lip-33.6,lip-15.,.0,QUAY)
	_slab(4.,16.,lip-33.6,lip-15.,.0,QUAY)
	_slab(-16.,16.,lip-44.1,lip-33.6,.0,QUAY)
	for i in 12:
		_sheet(port+Z*(4.31-i*1.657)+Y*.014,X*.053,-Z*.461,SALT)
	for z:float in [2.43,-2.17,-13.474]:
		var drain:=port+Z*z-Y*.026
		_box(drain,Vector3(12.467,.088,.179),INK)
		if _tier>0:
			for j in 54:
				_sheet(drain+X*(j-26.5)*.226+Y*.048,X*.022,-Z*.073,TIN)
	var lip_face:=_stop-Y*.669
	_box(lip_face,Vector3(31.98,1.323,.201),ASH)
	for s:float in PAIR:
		var side:=X*s
		var entry:=_stop+side*10.731
		_box(entry+Y*3.584,Vector3(9.418,7.576,2.488),STONE)
		_box(entry+Y*5.617+Z*1.248,Vector3(9.393,1.531,.174),KELP)
		_box(entry+Y*3.764+Z*1.291,Vector3(5.418,1.263,.168),NAVY,GLASS_PANEL)
		_box(entry+Y*2.863+Z*1.315,Vector3(3.616,.093,.228),FROST,.42,.733)
		_box(_stop+side*6.39+Y*3.875+Z*1.286,Vector3(.641,8.151,.349),BLUE)
		var border:=_stop+side*3.885
		_box(border+Y*.936,Vector3(4.349,.074,.079),TIN)
		_box(border+Y*.447,Vector3(4.349,.054,.077),ASH)
		for j in 4:_box(border+X*(j-1.5)*1.41+Y*.46,Vector3(.067,.949,.073),ASH)
		for i in 9:
			var at:=port+side*15.667+Z*(3.166-i*5.57)
			if s>.0 and i in [1,2]:continue
			_box(at+Y*3.143,Vector3(2.311,7.441,5.599),STONE)
			_box(at+Y*4.64-side*1.183,Vector3(.177,1.612,5.529),NAVY,GLASS_PANEL)
			_box(at+Y*5.741-side*1.248,Vector3(.399,.312,5.585),ASH)
			_box(at+Y*7.077,Vector3(2.618,.322,5.621),TIN)
			if _tier>0:
				for j in 4:
					_box(at+Y*4.643-side*1.319+Z*(j-1.5)*1.386,Vector3(.079,1.81,.108),TIN)
				_box(at+Y*2.34-side*1.172,Vector3(.386,.153,5.643),CLAY)
				_box(at+Y*2.311-side*1.387+Z*1.887,Vector3(.153,4.651,.291),KELP)
	_box(_stop+Y*8.079,Vector3(31.052,1.631,2.956),ASH)
	_box(_stop+Y*8.833,Vector3(31.652,.211,3.049),GLOSS)
	# The two catenaries and the lamp between them stay aligned while
	# the threshold camera blends from this view into the working berth.
	var lamp:=port+Vector3(-4.23,6.245,-13.109)
	for s:float in PAIR:
		var support:=port+Vector3(14.915*s,7.363,-13.109)
		_box(support,Vector3(.301,2.413,.279),ASH)
		_box(support+Y*1.09,Vector3(.41,.167,1.691),INK)
		var anchor:=port+Vector3(-14.915,8.544,-13.109+s*.582)
		_lead(anchor,anchor+X*29.83,1.421+s*.192,.028,INK)
		for sign_x:float in PAIR:
			var at:=lamp+X*sign_x*.727
			var sag:=(1.421+s*.192)*(1.-(at.x/14.915)**2)
			_stick(at,Vector3(at.x,8.56-sag,at.z+.582*s),.041,.041,GRAPHITE)
	_box(lamp+Y*.113,Vector3(1.831,.321,.272),INK)
	_box(lamp+Z*.142,Vector3(1.634,.103,.041),LIGHT,.44,.916)
	var booth:=port+Vector3(-10.73,.0,-1.07)
	_box(booth+Y*1.433,Vector3(6.216,2.866,3.568),STONE)
	_box(booth+Y*4.019,Vector3(6.082,2.251,3.448),KELP)
	for h:float in [2.823,5.17]:_box(booth+Y*h,Vector3(6.44,.188,3.8),ASH)
	_box(booth+Y*4.012+X*3.064,Vector3(.083,1.367,3.264),NAVY,GLASS_PANEL)
	_box(booth+Y*4.012+Z*1.731,Vector3(5.943,1.376,.083),NAVY,GLASS_PANEL)
	_box(booth+Y*1.471+X*3.116,Vector3(.083,1.317,2.615),INK)
	_box(booth+Y*1.46+Z*1.793,Vector3(4.322,1.312,.093),INK)
	if _tier>0:
		for i in 4:_box(booth+Y*4.01+X*3.119+Z*(i-1.5)*1.062,Vector3(.059,1.315,.077),TIN)
		for i in 12:_sheet(booth+Y*(.971+i*.093)+X*3.169,Z*1.231,Y*.013,GLOSS)
	_freight(port+Vector3(-6.71,.0,-8.),2.54,5.1,Color("414039"))
	_freight(port+Vector3(7.66,.0,-19.44),5.44,2.57,GLOSS)
	_case(port+Vector3(3.72,.0,-6.27),1.31,1.116,3.63,STONE)
	_case(port+Vector3(-8.38,.0,-19.56),1.66,1.128,2.64,STEEL)
	for data in [[-4.,.2,3.4],[-2.7,-14.,3.73]]:
		var curb:=port+Vector3(data[0],.229,data[1])
		var w:float=data[2]
		_chamfer(curb,Vector3(w,.458,.8),.059,.037,GLOSS)
		_chamfer(curb+Y*.431,Vector3(w-.103,.737,.557),.059,.032,STONE)
		_caution(curb+Y*.466+Z*.289,w-.168,.246,9,SALT,Z,true)
		_sheet(curb-Y*.098+Z*.402,X*(w*.5-.067),Y*.084,ASH)
		_print(curb+Y*.229+Z*.292+X*(w*.5-.26),X,Y,"01",.096,SALT)
	_quay_fittings(port)
	_cutter(port+PORT.CUTTER_AT)
	_crane(port+Vector3(-.4,.0,-24.284))
	var far:=port-Z*44.02
	_box(far+Y*6.713-Z*1.276,Vector3(32.649,16.751,2.601),STONE)
	_box(far+Y*15.346,Vector3(32.811,.652,3.311),ASH)
	_box(far+Y*6.616-X*5.977+Z*.244,Vector3(13.117,12.881,.486),MAROON)
	for j in 8:
		_box(far+Y*(.764+j*1.638)-X*5.977+Z*.481,Vector3(12.969,.294,.163),CLAY)
	_rim(far+Y*6.763-X*5.975+Z*.748,Z,3.441,.263,TIN,22)
	_rim(far+Y*6.763-X*5.975+Z*.832,Z,2.221,.174,MAROON,16)
	_box(far+Y*1.88+X*5.6+Z*.163,Vector3(4.622,3.789,.567),KELP)
	_print(far+Y*1.859+X*5.6+Z*.469,X,Y,"B1",.684,LETTER)
	_box(far+Y*3.891+X*5.6+Z*.47,Vector3(3.896,.102,.123),PROBE,.48,.947)
	_box(far+Y*6.706-X*5.977+Z*.92,Vector3(2.641,1.024,.222),MAROON)
	_print(far+Y*6.706-X*5.977+Z*1.039,X,Y,"063",.588,SALT)
	for i in 4:
		var tank:=port+Vector3(46.68,.0,-32.63+i*12.434)
		_cyl(tank-Y*1.07,tank+Y*11.98,4.417,STONE,12)
		_cyl(tank+Y*11.177,tank+Y*11.727,4.428,CLAY,12)
	for i in 2:
		var stack:=port+Vector3(39.28,.0,-21.111-i*3.679)
		for j in 6:
			_cyl(stack+Y*(j*3.94-1.),stack+Y*((j+1)*3.94-1.),.889-.06*j,CLAY if j%2 else SALT,8,.829-.06*j)

# The deck follows the same sheer and beam as the working patrol launch.
func _cutter(p:Vector3)->void:
	var start:=_p.size()
	for j in range(1,CUTTER.STATIONS.size()):
		var a:Vector4=CUTTER.STATIONS[j-1]
		var b:Vector4=CUTTER.STATIONS[j]
		for s:float in PAIR:
			var left:=Vector3(a.y*s,a.z,a.x)
			var right:=Vector3(b.y*s,b.z,b.x)
			var low:=Vector3(left.x*.772,-.824,left.z*.933)
			var low2:=Vector3(right.x*.772,-.824,right.z*.933)
			_quad(left,right,low2,low,INK)
			_quad(low,low2,low2-Y*.364,low-Y*.364,MAROON)
			_quad(left,right,Vector3(.0,right.y,right.z),Vector3(.0,left.y,left.z),GLOSS)
			_stick(left,right,.063,.083,SALT)
			_stick(left-Y*.137,right-Y*.137,.138,.146,GRAPHITE)
			if j>3:
				_stick(left,left+Y*.778,.056,.056,TIN)
				_stick(left+Y*.771,right+Y*.771,.043,.052,TIN)
	_box(Y*.686-Z*.51,Vector3(2.779,1.01,4.58),STONE)
	_box(Y*1.171-Z*.471,Vector3(2.819,.114,4.699),NAVY)
	_box(Y*1.714-Z*.729,Vector3(2.57,1.271,3.541),NAVY,.67)
	_box(Y*.691+Z*2.173,Vector3(2.043,.651,.79),ASH)
	_sheet(Y*.722+Z*2.572,X*.898,Y*.189,INK)
	_box(Y*2.353-Z*.761,Vector3(2.972,.16,4.17),KELP)
	_box(Y*2.476-Z*.732,Vector3(2.863,.141,3.896),SALT)
	for s:float in PAIR:
		var post:=X*s*.957+Y*2.545-Z*1.767
		_stick(post,X*s*.311+Y*4.119-Z*2.,.113,.113,TIN)
		_stick(X*1.18*s+Y*2.49-Z*2.51,X*1.58*s+Y*5.429-Z*2.883,.037,.037,INK)
		for j in 4:_box(X*s*1.29+Y*1.732+Z*(1.028-j*1.164),Vector3(.096,1.188,.126),SALT)
		_box(X*s*1.138+Y*2.623+Z*.81,Vector3(.206,.152,.206),CLAY if s<0. else GREEN,.42,.862)
	for j in 4:
		_box(X*(j-1.5)*.839+Y*1.732+Z*1.057,Vector3(.061,1.18,.126),INK)
		if j<3:
			var wiper:=X*(j-1.)*.839+Z*1.119
			_stick(wiper+Y*1.236-X*.221,wiper+Y*2.076+X*.231,.049,.053,INK)
	_box(Y*4.183-Z*2.,Vector3(1.697,.143,.446),NAVY)
	_box(Y*4.573-Z*2.,Vector3(2.41,.169,.212),SALT)
	_box(Y*4.372-Z*2.,Vector3(.319,.292,.377),TIN)
	if _tier>0:
		for i in 3:
			var fender:=Vector3(-1.936,-.416,-3.49+i*1.881)
			_cyl(fender-Y*.47,fender+Y*.482,.139,BLACK,8)
			_stick(fender+Y*.46,fender+X*.241+Y*.865,.044,.046,TIN)
	_to_world(start,p,Z.rotated(Y,PORT.CUTTER_YAW))
	for i in 2:
		var knot:=p-PORT.CUTTER_AT+Vector3(4.827,.0,.237 if i else -10.85)
		_cyl(knot,knot+Y*.375,.17,INK)
		_cyl(knot+Y*.347,knot+Y*.429,.239,CLAY)
		_lead(knot+Y*.267,p+CUTTER.PORT_CLEATS[i].rotated(Y,PORT.CUTTER_YAW),.198,.032,SALT)

func _crane(p:Vector3)->void:
	_box(p+Y*8.294,Vector3(28.883,1.326,2.677),CLAY)
	_box(p+Y*7.642,Vector3(28.956,.19,2.857),MAROON)
	_box(p+Y*8.993,Vector3(28.916,.206,2.871),ASH)
	_box(p+Y*8.292+Z*1.417,Vector3(4.859,.991,.229),MAROON)
	_print(p+Y*8.281+Z*1.536,X,Y,"80 t",.772,LETTER)
	for s:float in PAIR:
		for dir:float in PAIR:
			var foot:=p+X*s*3.789+Z*dir*3.142
			var top:=p+Vector3(3.526*s,7.552,1.074*dir)
			_box(foot,Vector3(.818,1.428,.921),MAROON)
			_stick(foot,top,.434,.631,CLAY)
		_box(p+X*s*9.73+Y*7.474+Z*1.322,Vector3(2.492,.101,.237),GLOW_WARM,.32,.867)
		var cable:=p-X*.616+X*s*1.464+Y*7.411
		var eye:=p-X*.616+X*s*.67+Y*4.237
		_stick(cable,eye,.087,.084,INK)
		_cyl(eye-Z*.394,eye+Z*.413,.35,ASH,9)
		_cyl(eye+Z*.413,eye+Z*.489,.217,TIN,8)
		_stick(cable+X*s*.155,eye+X*s*.171,.047,.049,INK)
	var block:=p-X*.616+Y*3.883
	_box(block,Vector3(2.063,.422,.743),CLAY)
	_caution(block+Z*.389,1.931,.237,7)
	_cyl(block-Y*.133,block-Y*.66,.126,ASH,9)
	var hook:=block-Y*.559
	for j in 7:
		var bend:=Vector3(-.329*sin(j*.627),-.852+.3*cos(j*.627),.0)+block
		if j>0:_stick(hook,bend,.221,.196,CLAY)
		hook=bend
	_box(p+X*7.329+Y*8.147+Z*1.987,Vector3(3.088,.976,1.433),MAROON)
	_box(p+X*7.329+Y*8.891+Z*1.987,Vector3(3.086,.822,1.426),NAVY,GLASS_PANEL)
	_print(p+X*7.329+Y*7.976+Z*2.713,X,Y,"03",.431,SALT)
	if _tier>0:
		for j in 17:_box(p+Y*8.233+Z*1.365+X*(j-8)*1.734,Vector3(.097,1.326,.13),MAROON)
		_box(p+Y*10.133,Vector3(28.714,.087,.096),SALT)
		for j in 17:_box(p+Y*9.574+X*(j-8)*1.721,Vector3(.047,1.174,.071),SALT)

# A shared radial cross-section at each station keeps the inflatable collar
# continuous through the sharp turn of the bow. Split only its paint edging.
func _skin_panel(a:Vector3,b:Vector3,r0:float,r1:float,tone:Color)->void:
	var n:=16 if _tier>0 else 8
	var radial:=X
	for i in n:
		var t:=TAU*(i+1.)/n
		var next:=X*cos(t)+Y*sin(t)
		var color:=tone.darkened(maxf(.0,-next.y*.26))
		_quad(a+radial*r0,a+next*r0,b+next*r1,b+radial*r1,color,.59)
		radial=next

func _outfall()->void:
	# The tide channel stays open between a pair of windowed control
	# houses. A cable catwalk and red pier tips mark the last visible turn.
	var header:=Y*7.341+Z*52.39
	_box(header,Vector3(27.891,.671,2.388),INK)
	_box(header+Y*.422,Vector3(28.275,.221,2.391),GLOSS)
	_box(header+Y*1.338+Z*1.074,Vector3(27.764,.107,.189),OCHRE)
	for s:float in PAIR:
		var side:=X*s
		var post:=side*4.861+Z*52.338
		_box(post+Y*3.411,Vector3(1.411,8.942,1.271),NAVY)
		_box(post-Z*.674+Y*3.004,Vector3(.349,5.607,.119),CLAY)
		_box(post-Z*.821+Y*1.617,Vector3(.541,.087,.214),GLOW_WARM,.43,.821)
		var cabin:=side*7.184+Z*53.463
		_box(cabin+Y*4.278,Vector3(6.651,2.21,.283),INK,GLASS_PANEL)
		_box(cabin+Y*3.024,Vector3(6.833,.286,.447),NAVY)
		_box(cabin-Z*.416+Y*5.54,Vector3(7.177,.28,1.164),GLOSS)
		for j in 5:
			var mullion:=cabin+X*(j-2)*1.114
			_box(mullion+Y*4.28-Z*.18,Vector3(.127,2.404,.136),TIN)
			_box(mullion+Y*7.914,Vector3(.081,1.871,.092),ASH)
		var buoy:=side*6.122+Z*(24.19-6.291*s)
		_cyl(buoy-Y*1.048,buoy-Y*.647,.568,MAROON,8,.472)
		_cyl(buoy-Y*.679,buoy+Y*.547,.17,NAVY,7)
		_cyl(buoy+Y*.442,buoy+Y*.713,.232,RED if s>0. else GREEN,8,-1.,.36,.79)
		_box(side*12.724+Y*1.217+Z*23.156,Vector3(.38,.339,42.177),MAROON)
		if _tier==0:continue
		var stack:=cabin+side*2.113+Z*4.797
		for n in 4:
			_cyl(stack+Y*(7.52+1.441*n),stack+Y*(8.96+1.441*n),.677,SALT if n%2 else CLAY,9,.648)
		_box(cabin+Y*2.651-Z*.288,Vector3(2.983,.133,.127),FROST,.17,.712)
		for j in 7:
			var guide:=side*12.597+Z*(4.913+j*5.521)
			_box(guide-Y*.096,Vector3(.386,1.842,.412),INK)
			_box(guide+Y*.828,Vector3(.478,.163,.532),GLOSS)
			_box(guide+Y*.917,Vector3(.381,.138,.414),GLOW_WARM,.32,.788)
			_cyl(guide+Y*2.644,guide+Y*5.058,.238,STEEL)
			for h:float in [2.742,4.937]:
				_box(guide+side*.227+Y*h,Vector3(.781,.179,.522),NAVY)
			_rim(guide+Y*.094-side*.268,side,.572,.123,INK,11)
		for j in 3:
			var pickup:=side*11.196+Z*(5.684+j*8.954)
			_lead(pickup+Y*4.923,pickup+Y*4.923+Z*8.954,1.424,.052)
			_box(pickup+Y*2.111,Vector3(.621,.367,1.636),STEEL)
			_box(pickup+Y*2.095-side*.344,Vector3(.127,.144,1.301),FROST,.26,.753)
	if _tier>0:
		for j in 13:
			var joist:=header+X*(j-6)*2.142
			_stick(joist-Y*.281-Z*1.199,joist+Y*.342+X*1.447-Z*1.199,.107,.121,BRASS)
		_lead(header+Vector3(-8.,-.319,.0),header+Vector3(8.,-.319,.0),1.936,.039)

func _quay_fittings(port:Vector3)->void:
	var fan:=port+Vector3(4.595,.0,-5.211)
	_box(fan,Vector3(.208,.09,14.421),ASH)
	_sheet(fan-X*.272+Y*.012,X*.049,-Z*7.125,SALT)
	for i in 7:
		var fender:=fan+Z*(i-3)*2.064
		_box(fender-Y*.263,Vector3(.278,1.148,.218),INK)
		_box(fender+Y*.311,Vector3(.279,.071,.259),TIN)
	for z:float in [2.12,-3.943,-8.26]:
		var pad:=port+Vector3(1.54,.016,z)
		_sheet(pad,X*.124,-Z*.284,INK)
		_sheet(pad+Y*.004,X*.048,-Z*.165,GLOW_WARM,.42,.719)
	if _tier==0:return
	for s:float in PAIR:
		var side:=X*s
		var mains:=port+side*14.141+Y*4.147-Z*(12.711 if s<0. else 23.5)
		for n in 2:
			var pipe:=mains+Y*n*.513
			var elbow:=pipe+Z*(3.447-n*.571)
			_cyl(pipe-Z*4.271,pipe+Z*3.781,.187,KELP if n==0 else MAROON,8)
			_cyl(elbow-Y*3.814,elbow,.149,KELP if n==0 else MAROON,8)
			for j in 4:
				_box(pipe+Z*(j-1.5)*1.864,Vector3(.436,.457,.213),GLOSS)
		# The approach keeps half a bridge-width clear on either side.
		var rest:=_stop+side*1.948
		_box(rest+Y*.24,Vector3(.269,.498,.491),NAVY)
		_box(rest+Y*.52,Vector3(.293,.071,.579),CLAY)
		_box(rest+Y*.626,Vector3(.197,.159,.372),LIGHT,.43,.659)
		var crane_track:=port+side*14.471+Y*6.299-Z*26.598
		_box(crane_track,Vector3(.491,.448,21.876),MAROON)
		_box(crane_track+Y*.226,Vector3(.396,.136,21.899),GLOSS)
		for j in 5:
			var foot:=crane_track+Z*(j-2)*5.235
			_stick(foot,foot+side*.517-Y*1.237,.154,.206,ASH)
			_box(foot-Y*.267,Vector3(.873,.183,.361),INK)
		for k in 11:
			var pier:=port+side*15.328-Z*(k*4.026+1.887)
			if s>0. and k<3:continue
			_box(pier+Y*7.843,Vector3(1.921,2.387,4.021),GLOSS)
			_box(pier+Y*9.056,Vector3(2.487,.221,4.041),STONE)
			_box(pier+Y*7.015-side*.983,Vector3(.212,.189,3.999),ASH)
			_box(pier+Y*7.699-side*.996,Vector3(.171,.737,3.924),BLUE)
			for j in 5:
				_sheet(pier+Y*7.696-side*1.091+Z*(j-2.)*.693,Z*.033,Y*.365,TIN)
		for i in 3:
			var drain:=port+side*(3.974+.263*i)-Z*4.754
			_sheet(drain+Y*.013,X*.043,-Z*8.163,GLOSS)
	for i in 14:
		var rim:=port+Vector3(-4.496+i*.631,.0,-15.034)
		_box(rim+Y*.036,Vector3(.819,.099,.213),ASH)
		if i%3==0:
			_box(rim+Y*.212,Vector3(.211,.372,.221),INK)
			_box(rim+Y*.401,Vector3(.234,.036,.271),SALT)
	for x:float in [-.719,.731]:
		for j in 20:
			var groove:=port+Vector3(x+.019*sin(j*1.34),.011,4.689-.966*j)
			_sheet(groove,X*.084,-Z*.479,Color("524e43").lightened(.021*(j%3)))
			_sheet(groove+X*.125,X*.026,-Z*.479,Color("544e43"))
	var gantry:=port+Vector3(-.4,8.219,-24.284)
	for s:float in PAIR:
		var block:=gantry+X*3.61*s
		_box(block-Y*.425,Vector3(.917,.747,3.041),MAROON)
		_box(block-Y*.951,Vector3(.336,.484,2.449),INK)
		_box(block-Y*.774+Z*1.214,Vector3(1.521,.072,.514),LIGHT,.43,.786)
		var winch:=gantry+Vector3(-.616+s*1.125,.521,.0)
		_cyl(winch-Z*.865,winch+Z*.966,.337,ASH,10)
	_box(gantry+Y*1.191-X*.616,Vector3(2.773,.619,2.884),GLOSS)
