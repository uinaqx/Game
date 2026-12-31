## Bow mount, in the pivot's local space. All moving assemblies share the
## receiver origin so they can slide independently as the gun cycles.
extends "res://crossing/skiff_kit.gd"

const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const GAP=Color("0c1013")
const RUBBER=Color("191b1c")
const BLUE=Color("1c242b")
const GUN=Color("293237")
const COVER=Color("3a4549")
const LIP=Color("556267")
const BOLT=Color("808a88")
const DRAB=Color("575a43")
const OD=Color("404638")
const SHADE=Color("292f28")
const CANVAS=Color("78785b")
const STAMP=Color("e2daba")
const STRIPE=Color("d5a044")
const CASE=Color("d9a65a")
const RIM=Color("f1c978")
const NECK=Color("956431")
const JACKET=Color("c06d42")
const BRASS=1.1
const LENS=1.25
const LINK_PITCH=.071
# These are the actual lips of the flange profiles below. Cannon and FX
# use the same two sockets, including the lateral offset on the launcher.
const BARREL_TIP=Vector3(.0,.0,-1.662)
const ROCKET_TIP=Vector3(.454,.0,-1.178)
const CHUTE=Vector3(.238,.312,.109)
const PINE_LAMP:=Color("88cb98")
var quality:=1

# UV2 gives the close-up shader a distance to the edges of each metal face.
# The kit emits either four unique vertices per face or three per cap.
func _out()->ArrayMesh:
	var corners:=PackedVector2Array()
	corners.resize(_p.size())
	corners.fill(Vector2(.5,.5))
	var i:=0
	while i<_faces.size():
		var v:=_faces[i]
		i+=3
		if i>=_faces.size() or _faces[i]!=v:continue
		i+=3
		if _uv[v].x>=1.95 or _uv[v].y<.2 or _uv[v].y>.95:continue
		corners[v]=Vector2.ZERO
		corners[v+1]=Vector2.RIGHT
		corners[v+2]=Vector2.ONE
		corners[v+3]=Vector2.DOWN
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_p
	data[Mesh.ARRAY_NORMAL]=_n
	data[Mesh.ARRAY_TEX_UV]=_uv
	data[Mesh.ARRAY_TEX_UV2]=corners
	data[Mesh.ARRAY_COLOR]=_c
	data[Mesh.ARRAY_INDEX]=_faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_p=PackedVector3Array()
	_n=PackedVector3Array()
	_c=PackedColorArray()
	_uv=PackedVector2Array()
	_faces=PackedInt32Array()
	return mesh

# Octagonal flanges and cutouts in planes normal to the bore.
func _outline(p:Vector3,w:float,h:float,r:float)->PackedVector3Array:
	var x:=X*(w*.5)
	var y:=Y*(h*.5)
	return PackedVector3Array([p+x+y-Y*r,p+x+y-X*r,p-x+y+X*r,p-x+y-Y*r,
		p-x-y+Y*r,p-x-y+X*r,p+x-y-X*r,p+x-y+Y*r])

func _bridge(a:PackedVector3Array,b:PackedVector3Array,col:Color,gloss:=.43)->void:
	for i in a.size():
		var j:=(i+1)%a.size()
		_quad(a[i],a[j],b[j],b[i],col,gloss)

func _plate(p:Vector3,size:Vector3,r:float,col:Color,edge:=.004,gloss:=.44)->void:
	var z:=Z*(size.z*.5)
	var a:=_outline(p-z,size.x,size.y,r)
	var b:=_outline(p+z-Z*edge,size.x,size.y,r)
	var c:=_outline(p+z,size.x-edge*2.,size.y-edge*2.,r-edge*.5)
	_bridge(a,b,col,gloss)
	if edge>0.:_bridge(b,c,col.lightened(.087),gloss+.16)
	for i in range(1,7):
		_tri(a[0],a[i+1],a[i],col.darkened(.11),gloss)
		_tri(c[0],c[i],c[i+1],col,gloss)

func _fastener(p:Vector3,d:Vector3,r:=.014)->void:
	_cyl(p-d*.002,p+d*.002,r*1.27,BLUE,8,-1.,.2)
	_cyl(p+d*.002,p+d*.007,r,BOLT,6,r*.87,.76)
	_cyl(p+d*.007,p+d*.008,r*.47,GAP,6,-1.,.12)

# Turn a section from connected rings. Use open ends where a joint or
# another ring covers the cut. Each station supplies the following band's
# radius, colour and finish, keeping the bands free of coplanar end caps.
func _turned(center:Vector3,profile:Array,n:int=16)->void:
	var a:=PackedVector3Array()
	for row:Array in profile:
		var b:=PackedVector3Array()
		for i in n:
			var angle:=TAU*i/n
			b.append(center+Vector3(cos(angle)*row[1],sin(angle)*row[1],row[0]))
		if not a.is_empty():_bridge(b,a,row[2],row[3])
		a=b

func _receiver()->void:
	_plate(Y*.007+Z*.041,Vector3(.429,.374,.882),.055,GUN,.015)
	_plate(Y*.008+Z*.485,Vector3(.456,.359,.046),.055,BLUE,.009)
	_plate(Y*.001+Z*.514,Vector3(.418,.336,.033),.046,COVER,.006)
	_chamfer(Vector3(0,.185,.033),Vector3(.452,.052,.901),.039,.012,BLUE,.32)
	_chamfer(Vector3(0,.228,.022),Vector3(.431,.058,.899),.042,.018,COVER,.46)
	# Saddle and ventilated top ribs. Leave clear channels for the cover pins.
	_chamfer(Vector3(0,.263,.05),Vector3(.255,.029,.729),.023,.006,BLUE)
	for i in range(4,12):
		_chamfer(Vector3(0,.283,.381-i*.061),Vector3(.23,.026,.039),.009,.006,COVER,.5)
	for s:float in [-1.,1.]:
		var d:=X*s
		_plate(d*.207+Y*.031,Vector3(.041,.206,.72),.012,BLUE)
		for j in 6:
			_fastener(d*.227+Y*.092+Z*(.303-j*.122),d,.016)
		for j in [-1.,1.]:
			_fastener(d*.151+Y*.119*j+Z*.53,Z,.019)
		_chamfer(d*.166+Y*.26+Z*.326,Vector3(.073,.038,.267),.012,.008,GUN)
		for z in [.243,.416]:_fastener(d*.166+Y*.279+Z*z,Y,.011)
		_cyl(d*.163+Z*.398+Y*.174,d*.23+Z*.398+Y*.174,.035,GUN,10)
		_fastener(d*.231+Z*.398+Y*.174,d,.018)
		# Split trunnion ears and shouldered pins above the rotating pedestal.
		_plate(d*.197-Y*.122-Z*.082,Vector3(.105,.271,.337),.03,OD,.011)
		_cyl(d*.237-Y*.093,d*.284-Y*.093,.082,BLUE,12)
		_cyl(d*.281-Y*.093,d*.299-Y*.093,.059,LIP,8,.051,.66)
		_fastener(d*.299-Y*.093,d,.027)
	# Buffer, backplate and thumb paddle.
	_cyl(Z*.527,Z*.555,.116,BLUE,16,.097)
	_cyl(Z*.553,Z*.576,.084,LIP,12,.078,.63)
	_cyl(Z*.575,Z*.581,.054,GUN,8)
	_plate(Y*.155+Z*.539,Vector3(.234,.117,.076),.019,BLUE,.008)
	_plate(Y*.192+Z*.584,Vector3(.195,.083,.047),.014,COVER,.005)
	for j in 3:_box(Y*(.178+.017*j)+Z*.608,Vector3(.132,.007,.007),GAP)
	_chamfer(Y*.242+Z*.568,Vector3(.086,.026,.067),.011,.005,RUST,.35)
	_box(Y*.256+Z*.568,Vector3(.046,.003,.014),STAMP,.45)
	# Ejection receiver and recessed breech channel. The sliding carriage
	# and brass clear the launcher at full draw.
	_plate(Vector3(.217,.267,.122),Vector3(.074,.083,.271),.015,BLUE)
	_plate(Vector3(.221,.302,.128),Vector3(.047,.022,.242),.008,GAP)
	for side:float in [-1.,1.]:
		_box(Vector3(.219+side*.03,.309,.128),Vector3(.009,.018,.242),LIP,.59)
	if quality>=1:
		# Shallow cap grooves and a knurled fastener catch the flash even
		# on the dark, enclosed part of the reach.
		for j in 4:
			var x:float=(j-1.5)*.043
			_box(Vector3(x,.112,.516),Vector3(.012,.05,.038),GAP,.14)
		for side:float in [-1.,1.]:
			for j in 5:
				var z:float=.272-.058*j
				_chamfer(Vector3(.156*side,.264,z),Vector3(.046,.012,.029),.006,.003,GUN,.35)
			var hinge:=Vector3(.157*side,.292,.403)
			_cyl(hinge,hinge+Z*.029,.013,BLUE,8,-1.,.48)
			_cyl(hinge+Z*.028,hinge+Z*.031,.008,LIP,6,-1.,.66)
		_cyl(Y*.007+Z*.581,Y*.007+Z*.585,.039,COVER,10,-1.,.43)
		for i in 6:
			var v:=Y.rotated(Z,i*TAU/6.)
			_stick(v*.022+Z*.584+Y*.007,v*.037+Z*.584+Y*.007,.003,.003,GAP,.11)

func extractor()->ArrayMesh:
	# One independent piece under the belt. The case exits above this lip.
	var p:=Vector3(.223,.31,.066)
	_plate(p,Vector3(.047,.025,.102),.007,COVER,.004,.62)
	_cyl(p,p+X*.048,.016,BLUE,8,-1.,.52)
	_cyl(p+X*.047,p+X*.076,.025,GUN,10,-1.,.46)
	if quality>0:
		for j in 5:
			_cyl(p+X*(.05+j*.005),p+X*(.052+j*.005),.026,LIP,10,-1.,.62)
	_fastener(p+X*.077,X,.011)
	return _out()

func _handles()->void:
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.32,0.,.485)
		for h in [-.05,.293]:
			_plate(Vector3(s*.26,h,.483),Vector3(.224,.046,.087),.013,GUN,.005)
			_cyl(p+Y*(h-.014),p+Y*(h+.018),.064,GUN,12,.061,.49)
		_cyl(p-Y*.042,p+Y*.283,.052,RUBBER,12,.052,.09)
		for i in 8:
			var at:=p+Y*(i*.035-.022)
			_cyl(at,at+Y*.019,.055,BLUE,12,.053,.16)
		_cyl(p+Y*.308,p+Y*.318,.059,COVER,12,.049,.62)
		_fastener(p+Y*.318,Y,.022)
		_fastener(p-X*(.086*s)+Y*.317,Y,.011)

func _optic()->void:
	# The reflector sits on the rear shoe. The short hood keeps the muzzle
	# above the optic in both gameplay fields of view.
	_plate(Vector3(0,.276,.312),Vector3(.26,.044,.242),.012,BLUE,.005)
	_plate(Vector3(0,.291,.332),Vector3(.238,.038,.212),.01,COVER,.004)
	var p:=Vector3(0,.35,.344)
	var back:=_outline(p-Z*.094,.22,.12,.03)
	var front:=_outline(p+Z*.019,.22,.12,.03)
	var bevel:=_outline(p+Z*.024,.21,.11,.026)
	var opening:=_outline(p+Z*.024,.178,.089,.021)
	var recess:=_outline(p+Z*.017,.17,.081,.018)
	var window:=_outline(p,.17,.081,.018)
	_bridge(back,front,GUN,.44)
	_bridge(front,bevel,LIP,.67)
	_bridge(bevel,opening,COVER,.34)
	_bridge(opening,recess,GAP,.18)
	_bridge(recess,window,BLUE,.31)
	var pane:=_outline(p-Z*.094,.17,.081,.018)
	_bridge(window,pane,GAP,.13)
	_bridge(pane,back,BLUE,.36)
	for i in range(1,7):
		_tri(window[0],window[i],window[i+1],Color("254849"),LENS)
	# Etched red centre, four broken arcs and two horizontal index lines.
	var point:=p+Z*.003
	_cyl(point,point+Z*.001,.005,Color("ff8e62"),10,-1.,.03,1.)
	for i in 20:
		if i%5==0:continue
		var a:=TAU*float(i-.5)/20.
		var b:=a+TAU/20.
		var da:=X*cos(a)+Y*sin(a)
		var db:=X*cos(b)+Y*sin(b)
		_quad(point+da*.021,point+da*.025,point+db*.025,point+db*.021,Color("ff4f30"),.02,.98)
	for s:float in [-1.,1.]:
		_box(point+X*s*.048,Vector3(.025,.004,.002),Color("eb623c"),.07,.91)
		_fastener(Vector3(.093*s,.292,.438),Z,.011)
		_box(Vector3(.076*s,.308,.372),Vector3(.011,.005,.004),GLOW,.15,.48)
		var at:=Vector3(.105*s,.34,.287)
		_cyl(at,at+X*s*.035,.036,BLUE,12,-1.,.33)
		_cyl(at+X*s*.028,at+X*s*.053,.03,COVER,12,.027,.63)
		_fastener(at+X*s*.053,X*s,.017)
		for k in range(-2,3):
			var d:=Y*sin(k*.49)+Z*cos(k*.49)
			_box(at+X*s*.04+d*.029,Vector3(.026,.007,.007),LIP,.53)
	_plate(Vector3(0,.281,.435),Vector3(.177,.043,.042),.01,GUN)
	_print(Vector3(0,.281,.457),X,Y,"XM 1326",.021,STAMP)

func _can()->void:
	# Riveted cradle, pressed steel ammunition tin and recessed feed tray.
	var p:=Vector3(-.524,-.106,0)
	_plate(p-Y*.138,Vector3(.598,.221,.668),.027,SHADE,.01)
	_chamfer(p,Vector3(.55,.621,.64),.037,.021,OD,.34)
	for j in 3:
		var x:=-.684+j*.16
		_plate(Vector3(x,-.082,.32),Vector3(.098,.377,.023),.03,DRAB)
	for s:float in [-1.,1.]:
		var x:=-.524+s*.234
		_chamfer(Vector3(x,-.084,.334),Vector3(.046,.555,.044),.008,.006,SHADE,.28)
		_fastener(Vector3(x,.116,.357),Z,.015)
		_fastener(Vector3(x,-.268,.357),Z,.015)
	_chamfer(Vector3(-.524,.175,0),Vector3(.567,.054,.658),.032,.008,SHADE)
	_chamfer(Vector3(-.524,.202,0),Vector3(.583,.043,.67),.035,.01,DRAB,.31)
	_chamfer(Vector3(-.524,.227,-.034),Vector3(.52,.015,.368),.018,.004,BLUE,.23)
	for s:float in [-1.,1.]:
		var z:=.172*s-.027
		_cyl(Vector3(-.732,.242,z),Vector3(-.246,.242,z),.014,LIP,8,-1.,.58)
	# Crown the guide rails underneath the belt. The darker back of the
	# channel shows through the narrow gaps as the links move past it.
	for i in range(1,7):
		var a:=_belt_path(i)-Y*.045
		var b:=_belt_path(i+1)-Y*.045
		_stick(a,b,.226,.019,BLUE,.3)
		_stick(a+Z*.109,b+Z*.109,.014,.014,COVER,.49)
	# Guide over the first two links and a short shield at the receiver.
	_plate(Vector3(-.771,.277,-.018),Vector3(.126,.176,.412),.028,OD,.009)
	_chamfer(Vector3(-.771,.366,-.018),Vector3(.116,.021,.392),.022,.008,DRAB,.44)
	for z in [-.154,.113]:_fastener(Vector3(-.771,.377,z),Y,.013)
	_plate(Vector3(-.708,.303,-.025),Vector3(.021,.112,.387),.014,GAP,.003,.09)
	_plate(Vector3(-.305,.302,-.025),Vector3(.018,.114,.386),.011,GAP,.003,.09)
	_plate(Vector3(-.216,.294,-.021),Vector3(.176,.148,.405),.026,GUN,.008)
	_chamfer(Vector3(-.217,.368,-.022),Vector3(.151,.024,.384),.016,.007,COVER,.4)
	_cyl(Vector3(-.176,.367,-.207),Vector3(-.176,.367,.165),.022,LIP,10)
	_fastener(Vector3(-.176,.367,.165),Z,.013)
	_fastener(Vector3(-.247,.332,.182),Z,.014)
	# Retaining clip with a pinned hinge and painted inventory number.
	_chamfer(Vector3(-.518,.227,.265),Vector3(.347,.019,.105),.014,.005,SHADE)
	_print(Vector3(-.552,.238,.268),X,-Z,"7602",.056,STAMP)
	for x in [-.727,-.306]:
		_chamfer(Vector3(x,.228,.264),Vector3(.071,.029,.144),.013,.008,OD,.41)
		_cyl(Vector3(x-.041,.222,.332),Vector3(x+.041,.222,.332),.021,LIP,8)
		_plate(Vector3(x,.162,.352),Vector3(.058,.112,.032),.011,COVER)
		_fastener(Vector3(x,.163,.368),Z,.012)
	_plate(Vector3(-.521,.139,.341),Vector3(.278,.068,.026),.012,SHADE)
	_plate(Vector3(-.521,.137,.363),Vector3(.233,.041,.035),.008,DRAB)
	for x in [-.654,-.389]:_fastener(Vector3(x,.139,.355),Z,.009)

func _shield()->void:
	# Offset the inner return to clear the moving tube and its clamps.
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.778,.064,-.367)
		_plate(p,Vector3(.313,.446,.073),.046,OD,.012,.34)
		_plate(p+Z*.038,Vector3(.27,.395,.018),.037,SHADE,.006,.29)
		_plate(p+Z*.049,Vector3(.246,.369,.013),.031,DRAB,.004,.36)
		_chamfer(p+Y*.2,Vector3(.248,.059,.087),.018,.008,OD,.45)
		for j in 2:
			var at:=p+Vector3(s*(.155*j-.076),.151,.056)
			_fastener(at,Z,.017)
		_stick(Vector3(.282*s,-.209,-.092),p+X*.076*s-Y*.174+Z*.074,.054,.062,GUN,.52)
		_stick(p-X*s*.082-Y*.115+Z*.058,p+X*s*.084+Y*.079+Z*.058,.024,.029,OD,.42)
		_fastener(p+X*.084*s+Z*.077+Y*.073,Z,.014)
		_plate(p+X*.12*s+Z*.052,Vector3(.033,.243,.038),.009,SHADE)
		_box(p+X*s*.097+Y*.212+Z*.045,Vector3(.044,.022,.006),CANVAS,.21)
	_plate(Vector3(.256,-.102,-.291),Vector3(.125,.219,.155),.035,BLUE)
	_plate(Vector3(.264,-.145,.089),Vector3(.122,.145,.113),.026,COVER)
	_plate(Vector3(.391,-.208,-.189),Vector3(.297,.081,.731),.022,SHADE)
	_fastener(Vector3(.286,-.202,.177),Z,.022)

func mount_head()->ArrayMesh:
	_receiver()
	_handles()
	_optic()
	_can()
	_shield()
	return _out()

func _belt_path(i:int)->Vector3:
	return Vector3(-.797+LINK_PITCH*i,.308+.024*sin(i*PI/8.),-.026)

func feed()->ArrayMesh:
	# A one-pitch stroke brings a fresh round out of the tin. Both ends
	# disappear inside closed guides before the animation wraps.
	for i in 9:
		var p:=_belt_path(i)
		var finish:=CASE.lightened(.048) if i%3==1 else CASE
		_turned(p,[
			[.171,.011],[.171,.021,finish,BRASS],[.17,.023,NECK,BRASS],
			[.171,.026,RIM,BRASS],[.169,.03,RIM,BRASS],
			[.157,.03,finish,BRASS],[.156,.024,NECK,BRASS],[.148,.024,NECK,BRASS],
			[.144,.029,RIM,BRASS],[-.051,.027,finish,BRASS],[-.071,.019,NECK,BRASS],
			[-.093,.019,RIM,BRASS],[-.094,.017,GAP,.26],[-.134,.016,JACKET,BRASS],
			[-.158,.011,JACKET,BRASS],[-.18,.002,JACKET,BRASS]
		],10)
		_cyl(p+Z*.166,p+Z*.172,.013,NECK,8,-1.,.42)
		_cyl(p+Z*.172,p+Z*.173,.008,BOLT,8,-1.,.74)
		# Bluish stamped links sit proud of the case, with two flanges and
		# a connecting tongue across the valley between adjacent cartridges.
		for z in [.105,-.009]:
			_turned(p+Z*z,[
				[.001,.028],[.0,.034,LIP,.68],[-.024,.034,GUN,.45],[-.027,.029,LIP,.62]
			],10)
			if i<8:_box(p+Vector3(.036,.009,z-.012),Vector3(.034,.019,.017),BLUE,.32)
		_box(p+Vector3(0,.031,.037),Vector3(.016,.005,.096),COVER,.48)
	return _out()

func barrel()->ArrayMesh:
	# Stepped cooling jacket, perforated flutes, front post and slotted brake.
	_turned(Vector3.ZERO,[
		[-.282,.123],[-.431,.123,BLUE,.38],[-.445,.145,LIP,.59],
		[-.507,.145,GUN,.47],[-.522,.118,COVER,.63],[-.866,.118,COVER,.47],
		[-.879,.127,LIP,.73],[-.923,.127,BLUE,.42],[-.95,.082,GUN,.46],
		[-.982,.082,LIP,.66],[-1.053,.077,BLUE,.52],[-1.066,.058,LIP,.66],
		[-1.403,.054,GUN,.58],[-1.416,.073,COVER,.72],[-1.472,.073,BLUE,.57],
		[-1.491,.095,LIP,.62],[-1.638,.095,GUN,.49],[-1.662,.079,COVER,.63],
		[-1.662,.049,BLUE,.24],[-1.58,.049,GAP,.08]
	])
	_cyl(-Z*1.571,-Z*1.581,.049,GAP,16,-1.,.08)
	for j in 8:
		var angle:=TAU*(j+.25)/8.
		var d:=Vector3(cos(angle),sin(angle),0)
		var t:=Z.cross(d)
		for i in 4:
			_prism(d*.116-Z*(.573+.079*i),t*.023,d*.002,Z*.027,GAP,.13)
		for i in 3:
			_prism(d*.094-Z*(1.513+.046*i),t*.022,d*.002,Z*.013,GAP,.11)
	_plate(Vector3(0,.098,-.996),Vector3(.094,.105,.078),.02,BLUE)
	for s:float in [-1.,1.]:
		_stick(Vector3(.031*s,.113,-.996),Vector3(.049*s,.203,-.996),.016,.023,GUN,.48)
	_plate(Vector3(0,.163,-.996),Vector3(.022,.056,.028),.006,COVER)
	_box(Vector3(0,.182,-.977),Vector3(.015,.011,.009),STAMP,.26,.26)
	return _out()

func rocket_tube()->ArrayMesh:
	var p:=X*.454
	# Fibreglass launch canister with twin clamps, warning bands, indexing
	# rail and a recessed exhaust. The sight line runs past its left shoulder.
	_turned(p,[
		[.189,.112],[.271,.112,GAP,.08],[.282,.127,BLUE,.23],[.282,.143,COVER,.48],
		[.27,.151,BOLT,.66],[.27,.176,GUN,.44],[.257,.189,LIP,.61],
		[.22,.189,BLUE,.41],[.212,.18,COVER,.56],[.19,.18,DRAB,.47],
		[.183,.175,CANVAS,.56],[.116,.175,DRAB,.37],[.088,.175,STRIPE,.34],
		[.071,.175,OD,.38],[.062,.175,STRIPE,.34],[-.922,.175,DRAB,.38],
		[-.942,.175,STAMP,.36],[-.955,.175,OD,.38],[-.993,.175,STRIPE,.35],
		[-1.051,.175,SHADE,.34],[-1.066,.192,LIP,.59],[-1.096,.192,GUN,.43],
		[-1.107,.185,BLUE,.41],[-1.153,.185,COVER,.55],[-1.178,.172,GUN,.45],
		[-1.178,.143,LIP,.55],[-1.095,.143,GAP,.12]
	],20)
	_cyl(p+Z*.185,p+Z*.189,.113,GAP,16,-1.,.08)
	_cyl(p-Z*1.094,p-Z*1.098,.145,GAP,16,-1.,.08)
	for i in 8:
		var a:=TAU*(i+.5)/8.
		_fastener(p+Vector3(cos(a)*.164,sin(a)*.164,.271),Z,.011)
	for z:float in [-.088,-.643]:
		_turned(p+Z*z,[
			[.056,.174],[.048,.188,COVER,.59],[.033,.188,BLUE,.35],
			[.028,.186,LIP,.66],[-.028,.186,GUN,.42],[-.033,.188,LIP,.66],
			[-.048,.188,BLUE,.35],[-.056,.174,COVER,.59]
		])
		var at:=p+Z*z+Y*.186
		_chamfer(at,Vector3(.156,.041,.097),.014,.008,GUN)
		for s:float in [-1.,1.]:
			_fastener(at+Y*.021+X*.047*s,Y,.015)
		_chamfer(at+Y*.019,Vector3(.038,.018,.086),.006,.005,LIP,.69)
		_plate(p+Z*z+X*.187,Vector3(.064,.122,.075),.011,SHADE)
		_fastener(p+Z*(z+.038)+X*.184,Z,.021)
	_chamfer(p+Y*.173-Z*.351,Vector3(.112,.022,.334),.018,.008,OD,.42)
	# A protected five-segment charge gauge on the top of the tube. It
	# is visible from the handles and reads the same clock as the HUD.
	var rack:=p+Y*.194-Z*.362
	_chamfer(rack,Vector3(.134,.035,.199),.016,.006,BLUE,.39)
	_box(rack+Y*.018,Vector3(.112,.006,.159),GAP,.32)
	for i in 5:
		_box(rack+Y*.023+Z*(.029*(i-2)),Vector3(.084,.006,.018),PINE_LAMP,.0,1.51+.07*i)
	# Rubber seal with diagonal inspection witness marks on the top ring.
	for i in range(-2,3):
		var radial:=Y.rotated(Z,.189*i)
		var side:=Z.cross(radial)
		_prism(p+radial*.176+Z*.125,side*.011+Z*.012,radial*.0015,Z*.019,STAMP,.54)
	if quality>=1:
		var lo:=p+Vector3(.112,.144,-.057)
		var hi:=lo-Z*.59
		_cyl(lo,hi,.016,RUBBER,8,-1.,.26)
		for end:Vector3 in [lo,hi]:
			_cyl(end-Z*.033,end+Z*.033,.027,COVER,8,-1.,.41)
			_fastener(end+Y*.022,Y,.012)
		# Inner safety catches at the rear of the launcher.
		for n in 6:
			var radial:=Y.rotated(Z,TAU*n/6.)
			var tangent:=Z.cross(radial)
			_prism(p+radial*.103+Z*.221,tangent*.013,radial*.013,Z*.028,COVER,.48)
		_rim(p+Z*.224,Z,.066,.008,GUN,12)
	return _out()
