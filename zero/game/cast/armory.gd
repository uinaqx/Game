## Player equipment. One indexed surface per model, sharing the uniform's
## shader and palette of finishes. Sections are bound to the existing
## weapon, magazine and slide joints before the batch is cached.
extends "res://world/fabric.gd"

const Sight=preload("res://cast/op_sight.gd")
const STEEL:=2
const GLASS:=4
const BRASS:=5
const POLY:=1
const COAT:=12
const VOID:="0d151d"
const BOOT:="1b242a"
const DARK:="303941"
const SLATE:="475663"
const EDGE:="8898a0"
const NICKEL:="bec7c6"
const BONE:="d1c7aa"
const HONEY:="e1a248"
const COPPER:="ae5931"
const SIDES:=[-1.,1.]

var _start:=0
var _n:=16
var _rim:float
var _low:=false

func bake_weapon(kind:String,reduced:bool)->ArrayMesh:
	_low=reduced
	_n=8 if reduced else 16
	_rim=-Sight.tip(kind).z*1000.
	layer=background
	_handle()
	match kind:
		"sniper":_sniper()
		"shotgun":_shotgun()
		"smg":_smg()
		"lmg":_lmg()
	assert(layer.points.size()==_start)
	return layer.mesh()

func _bind(joint:int)->void:
	for i in range(_start,layer.points.size()):layer.uv[i]=Vector2(joint,joint)
	_start=layer.points.size()

func shade(tint,kind:int=0)->Color:
	var paint:=super.shade(tint,kind)
	paint.a=kind/16.
	return paint

# Draft in millimetres from the trigger hand. Side elevations use u along
# the bore and h above the palm. This makes shared edges exact across parts.
func _at(u:float,h:float,x:float=.0)->Vector3:
	return Vector3(x,h,-u)*.001

func _plate(u:float,h:float,length:float,height:float,width:float,tint:String,
		finish:=COAT,chamfer:=.0,x:=.0)->void:
	box(_at(u,h,x),Vector3(width,height,length)*.001,tint,finish,.0 if _low else chamfer*.001)

func _profile(outline:Array,width:float,tint:String,finish:=COAT)->void:
	var boundary:=PackedVector2Array()
	for i in range(0,outline.size(),2):boundary.append(Vector2(outline[i],outline[i+1]))
	if Geometry2D.is_polygon_clockwise(boundary):boundary.reverse()
	var triangles:=Geometry2D.triangulate_polygon(boundary)
	var points:=PackedVector3Array()
	var thickness:=X*width*.0005
	for p in boundary:points.append(_at(p.x,p.y))
	for i in range(0,triangles.size(),3):
		var a:=points[triangles[i]]
		var b:=points[triangles[i+1]]
		var c:=points[triangles[i+2]]
		tri(a+thickness,b+thickness,c+thickness,tint,finish)
		tri(c-thickness,b-thickness,a-thickness,tint,finish)
	for i in points.size():
		var a:=frame*points[i-1]
		var b:=frame*points[i]
		var t:=frame.basis*thickness
		quad(a-t,b-t,b+t,a+t,(b-a).cross(t).normalized(),shade(tint,finish))

func _bar(a:float,b:float,h:float,r:float,tint:String,finish:=COAT,r_end:=-1.)->void:
	tube(_at(a,h),_at(b,h),r*.001,tint,_n,finish,true,r_end*.001)

func _stud(u:float,h:float,x:float,r:=4.,paint:=EDGE)->void:
	if _low:return
	tube(_at(u,h,-x),_at(u,h,x),r*.001,paint,6,STEEL)
	tube(_at(u,h,-x-.3),_at(u,h,x+.3),r*.00047,VOID,6,STEEL)

# An open sleeve with a machined rim, dark inner wall and recessed face.
# The turned inner wall is wound inward, unlike a capped cylinder.
func _hood(a:float,b:float,h:float,r:float,inner:float,tint:String,cap:=true)->void:
	var p:=_at(a,h)
	var q:=_at(b,h)
	tube(p,q,r*.001,tint,_n,COAT,false)
	var last:=X*inner*.001
	for i in _n:
		var next:=last.rotated(Z,TAU/_n)
		quad(frame*(p+last),frame*(p+next),frame*(q+next),frame*(q+last),
			frame.basis*(-last-next).normalized(),shade(VOID,POLY))
		last=next
	push(q,PI)
	ring(Vector3.ZERO,inner*.001,r*.001,tint,_n,STEEL)
	pop()
	if cap:_bar(a-1.,a+.15,h,inner+.3,VOID,POLY)

func _muzzle(start:float,r:float,hole:float)->void:
	_bar(start,_rim-9.,69,r,DARK,STEEL)
	_hood(_rim-9.,_rim,69,r+.5,hole,SLATE)

func _handle()->void:
	# Flared heel and undercut where the web of the hand meets the frame.
	_profile([-7,35,21,25,-3,-67,-13,-79,-42,-79,-41,-65,-21,14],34,BOOT,POLY)
	_profile([-10,17,10,11,-13,-62,-34,-62],36,DARK,POLY)
	_plate(-23,-76,44,10,42,VOID,POLY,3.)
	_profile([6,-24,52,-24,70,20,79,20,59,-33,5,-33],13,DARK)
	_profile([24,26,35,25,42,-4,37,-14,36,-4],9,EDGE,STEEL)
	_stud(-5,17,22)
	if not _low:
		for i in 5:_plate(-9-i*3,-8-i*11,17,3,37,BOOT,POLY)

func _pad(tint:String)->void:
	_plate(-252,33,16,137,49,tint,COAT,5.)
	_plate(-262,33,14,143,52,BOOT,POLY,4.)
	_stud(-252,79,26)
	_stud(-252,-13,26)
	if not _low:
		for i in 8:_plate(-263,-20+15*i,10,5,53,DARK,POLY)

func _rail(a:float,b:float,h:float)->void:
	_plate((a+b)*.5,h,b-a,9,27,DARK,STEEL,2.)
	if _low:return
	for i in floori((b-a)/13.):_plate(a+6+13*i,h+6,8,5,30,SLATE,STEEL)

func _reflex(u:float)->void:
	_plate(u,115,65,16,54,DARK,COAT,5.)
	_plate(u+5,125,46,8,44,SLATE,STEEL)
	for side:float in SIDES:
		_plate(u+8,145,22,43,7,BOOT,COAT,2.,side*21)
		_plate(u+8,145,12,26,2,SLATE,STEEL,.0,side*25)
	_plate(u+8,167,21,7,48,DARK,COAT,2.)
	_plate(u-28,123,8,6,13,"ef6440",GLASS)
	_stud(u+8,138,27)

# Convex, coated objective. Interpolate the sky and horizon across each
# facet and set a small reflected highlight inside the retaining ring.
func _glass(u:float,r:float,reverse:bool)->void:
	var p:=_at(u,149)
	orient(p,Basis(UP,PI if reverse else .0))
	var lens:=shade("286085",GLASS)
	var pole:=Z*r*.00014
	var center:=frame*pole
	var count:=_n*2
	var last:=X*r*.001
	for i in count:
		var next:=last.rotated(Z,TAU/count)
		_tri(center,frame*last,frame*next,frame.basis.z,lens)
		for j in 2:
			var v:=last if j==0 else next
			var level:=(v.y+v.x*.48)*1000./r
			layer.colors[-2+j]=shade("78ddeb" if level>.57 else "3476a7" if level>.16 else "142446" if level>-.48 else "69386b",GLASS)
			layer.normals[-2+j]=frame.basis*(v*11.+Z).normalized()
		last=next
	var gleam:=Vector3(-.43,.38,.115)*r*.001
	tube(gleam,gleam+Z*.0004,r*.000108,"d3faff",8,GLASS)
	pop()

func _optic()->void:
	# Two scope rings clamp a central tube. The bells have different tapers.
	_bar(-89,226,149,19,BOOT)
	_bar(-101,-49,149,31,DARK)
	_bar(-49,-28,149,31,SLATE,COAT,19.)
	_bar(-107,-99,149,32,BOOT,POLY)
	_bar(-110,-106,149,29,EDGE,STEEL)
	_glass(-110.5,26.,false)
	_bar(156,223,149,19,SLATE,COAT,43.)
	_bar(220,264,149,43,DARK)
	_bar(231,237,149,44,HONEY,BRASS)
	_hood(264,299,149,44,39,BOOT)
	_glass(265,38.,true)
	for d:float in [-6.,131.]:
		_plate(d,122,32,28,45,SLATE,STEEL,3.)
		_bar(d-9,d+9,149,27,DARK,STEEL)
		_plate(d,149,18,11,63,DARK,COAT,3.)
		_stud(d,148,33,3.,NICKEL)
	for axis:Vector3 in [UP,X,-X]:
		var base:=_at(59,149)
		tube(base,base+axis*.039,.018,SLATE,_n,STEEL)
		tube(base+axis*.03,base+axis*.05,.023,BOOT,_n,COAT)
		tube(base+axis*.041,base+axis*.044,.0235,HONEY,_n,BRASS)
		if _low:continue
		tube(base+axis*.049,base+axis*.053,.017,SLATE,_n,STEEL)
		orient(base,Basis(Quaternion(UP,axis)))
		for i in 16:
			push(Vector3.ZERO,TAU*i/16.)
			_plate(23,36,2,8,3,EDGE if i%4==0 else DARK,COAT)
			pop()
		pop()
	if _low:return
	for i in 22:
		orient(_at(-71,149),Basis(Z,TAU*i/22.))
		_plate(0,31,32,3,4,BOOT,POLY)
		pop()
		orient(_at(270,149),Basis(Z,TAU*i/22.))
		_plate(12,44,26,2,3,DARK)
		pop()

func _sniper()->void:
	# Twin spars, adjustable comb, short five-round floorplate.
	_pad(DARK)
	_bar(-247,-19,51,17,SLATE,STEEL)
	_plate(-148,48,193,31,41,BONE,COAT,5.)
	_profile([-249,-26,-243,-9,-143,33,-120,30,-209,-25],28,DARK)
	_plate(-149,77,129,28,48,BOOT,POLY,9.)
	_plate(-149,64,135,9,49,"837e6e",COAT,3.)
	_stud(-224,48,23,6.)
	_stud(-80,48,23,6.)
	_plate(67,53,252,63,55,DARK,COAT,8.)
	_plate(58,89,202,18,50,SLATE,STEEL,4.)
	_profile([-57,44,71,44,104,31,177,33,193,8,71,8,57,19,-30,19],60,BONE)
	_plate(118,8,94,24,53,SLATE,COAT,5.)
	_stud(14,33,32,4.)
	_stud(60,32,32,4.)
	_stud(156,21,33,5.)
	_plate(65,69,95,31,4,VOID,POLY,2.,28.)
	_plate(65,69,79,15,5,SLATE,STEEL,2.,28.)
	_plate(106,71,14,14,5,HONEY,BRASS,.0,29.)
	_rail(-38,172,102)
	_optic()
	# Slotted chassis and stowed bipod.
	_bar(146,756,69,16,SLATE,STEEL)
	_plate(329,54,334,61,63,BONE,COAT,9.)
	_plate(325,21,311,15,56,BOOT,POLY,4.)
	_plate(335,87,303,8,31,SLATE,STEEL)
	_profile([476,22,492,22,517,50,517,84,486,84],65,DARK)
	for i in (4 if _low else 9):
		var d:=196+i*(74 if _low else 32)
		_plate(d,64,48 if _low else 23,15,64,BOOT,POLY,3.)
		if not _low:_plate(d,41,19,5,64,"736f61")
	for side:float in SIDES:
		var pin:=_at(469,26,side*44)
		var foot:=_at(676,3,side*51)
		tube(_at(469,26,side*22),pin,.016,DARK,8,STEEL)
		tube(pin,foot,.009,EDGE,8,STEEL)
		tube(pin,pin.lerp(foot,.57),.014,BOOT,8,COAT)
		tube(foot,foot-Z*.029,.016,DARK,8,POLY)
		if not _low:
			_plate(441,41,15,6,2,HONEY,BRASS,.0,side*32)
			for j in 4:_plate(-127+14*j,49,7,11,3,SLATE,COAT,.0,side*20)
	_stud(469,26,47,7.,HONEY)
	_bar(515,550,69,22,BOOT)
	_bar(704,749,69,19,DARK)
	_bar(718,725,69,20,HONEY,BRASS)
	_bar(742,775,69,21,DARK,STEEL,32.)
	_bar(774,892,69,32,SLATE)
	_muzzle(890,32.,11.)
	for i in 3:_bar(776+9*i,780+9*i,69,33,BOOT)
	if not _low:
		for i in 6:
			orient(_at(850,69),Basis(Z,TAU*i/6.))
			_plate(0,32,77,2,9,DARK)
			pop()
	_bind(23)
	_plate(113,-38,78,116,46,DARK,COAT,6.)
	_plate(113,-92,83,12,51,BOOT,POLY,3.)
	for i in 3:_plate(91+i*22,-46,9,62,48,SLATE,COAT,2.)
	_bind(24)
	# A single slide joint both lifts the handle and draws it rearward.
	_bar(-62,34,69,16,EDGE,STEEL)
	_bar(-70,-47,69,18,BOOT)
	_plate(65,69,79,20,6,EDGE,STEEL,2.,30.)
	_plate(65,74,58,4,7,NICKEL,STEEL,.0,30.)
	var stem:=_at(-1,69,17)
	var knob:=Sight.KNOB
	tube(stem,knob,.008,EDGE,10,STEEL)
	tube(knob.lerp(stem,.24),knob+(knob-stem)*.19,.015,BOOT,_n,COAT,true,.02)
	tube(knob,knob+(knob-stem)*.08,.019,HONEY,_n,BRASS)
	_bind(25)

func _shotgun()->void:
	const WALNUT:="a75332"
	const GRAIN:="683528"
	_pad(BOOT)
	_profile([-251,-27,-229,-26,-80,19,-26,22,-4,64,-51,81,-197,70,-247,79],47,WALNUT)
	_profile([-216,57,-213,79,-194,84,-93,82,-74,67,-91,57],49,GRAIN,POLY)
	_stud(-222,25,25,5.)
	_plate(50,53,221,77,63,DARK,COAT,10.)
	_plate(56,87,192,14,51,SLATE,STEEL,4.)
	_profile([-55,26,-42,44,131,44,164,21,148,8,71,8,58,17,-32,17],65,BOOT)
	_plate(110,9,88,23,55,DARK,COAT,4.)
	_plate(90,69,103,32,3,VOID,POLY,1.,32.)
	_stud(-12,49,34,5.)
	_stud(38,34,34,4.)
	# Saddle with brass heads facing down, opening clear of the port.
	_plate(70,55,125,27,12,BOOT,POLY,.0,-36.)
	for i in 5:
		var d:=22+i*24
		cylinder(_at(d,55,-47),.0105,.062,"b53222",8,COAT)
		cylinder(_at(d,27,-47),.011,.017,HONEY,8,BRASS)
	_plate(70,56,127,18,6,GRAIN,POLY,1.,-57.)
	# Open rear aperture and bright foresight at the same eye height.
	_rail(-43,128,98)
	_plate(-18,120,36,34,28,BOOT,COAT,3.)
	_hood(-27,-10,149,18,12,DARK,false)
	ring(_at(-27,149),.012,.018,DARK,_n,STEEL)
	_bar(128,647,69,21,SLATE,STEEL)
	_bar(144,607,22,16,DARK,STEEL)
	_bar(568,617,22,20,BOOT)
	_bar(601,610,22,21,COPPER,BRASS)
	_plate(552,43,22,72,42,DARK,COAT,6.)
	_plate(622,96,68,15,22,DARK,STEEL,2.)
	_profile([595,98,642,98,641,144,626,144],14,DARK)
	_bar(624,642,146,4,"ffc246",GLASS)
	_muzzle(634,24.,17.)
	if not _low:
		for i in 6:_plate(157+54*i,91,8,9,13,DARK)
		_plate(318,96,383,4,15,DARK,STEEL)
		for i in 3:_bar(658+i*9,662+i*9,69,24.5,BOOT,STEEL)
		for i in 4:
			orient(_at(-157+i*7,26+i*6),Basis(X,.29))
			_plate(0,0,65,3,48,GRAIN)
			pop()
	_bind(23)
	_profile([74,26,146,26,149,-44,161,-113,81,-122,73,-35],49,DARK)
	_profile([78,-111,163,-104,165,-118,80,-127],54,BOOT,POLY)
	for i in 3:_plate(91+22*i,-56,12,88,51,SLATE,COAT,3.)
	_plate(108,-42,56,13,53,COPPER,COAT,2.)
	_bind(24)
	# The fore-end and breech block share the same fore-aft travel.
	_plate(88,68,77,23,5,EDGE,STEEL,3.,34.)
	_plate(53,68,12,22,7,BOOT,COAT,.0,35.)
	_plate(179,40,132,8,41,EDGE,STEEL)
	_bar(210,382,22,33,WALNUT)
	_bar(201,216,22,36,BOOT,POLY)
	_bar(381,399,22,35,BOOT,POLY)
	_plate(296,41,170,16,59,WALNUT,COAT,5.)
	for i in (5 if _low else 12):
		_bar(222+i*(33 if _low else 13),228+i*(33 if _low else 13),22,35,GRAIN,POLY)
	_bind(25)

func _smg()->void:
	const TEAL:="39848b"
	const ICE:="81c4c6"
	# Retractable wire frame, short receiver and curved stick magazine.
	_pad(DARK)
	for side:float in SIDES:
		var x:=side*22
		tube(_at(-249,53,x),_at(-37,53,x),.008,EDGE,8,STEEL)
		tube(_at(-246,-15,x),_at(-198,53,x),.007,SLATE,8,STEEL)
	_plate(-153,67,114,25,59,BOOT,POLY,7.)
	_plate(-57,56,38,58,65,SLATE,STEEL,8.)
	_plate(51,54,208,78,57,DARK,COAT,8.)
	_plate(92,91,267,21,46,TEAL,COAT,5.)
	_plate(61,65,91,27,4,VOID,POLY,1.,29.)
	_profile([-46,22,-36,44,61,44,144,19,136,-4,76,-4,65,12,-10,12],59,TEAL)
	_plate(104,-5,61,17,49,BOOT,POLY,3.)
	_stud(8,29,31)
	_stud(-24,60,31,6.)
	_rail(-32,208,103)
	_reflex(13)
	_bar(145,319,69,16,SLATE,STEEL)
	_plate(210,60,141,66,61,DARK,COAT,8.)
	_plate(200,22,124,24,52,BOOT,POLY,6.)
	_plate(245,16,26,44,51,TEAL,COAT,6.)
	_plate(258,95,38,13,41,SLATE,STEEL,4.)
	for i in 4:
		orient(_at(167+i*28,64),Basis(X,.36))
		_plate(0,0,16,36,62,VOID,POLY,3.)
		_plate(-7,1,4,31,63,TEAL)
		pop()
	_bar(283,303,69,25,BOOT)
	_bar(303,311,69,26,ICE,STEEL)
	_muzzle(310,27.,13.)
	if not _low:
		for i in 8:
			orient(_at(350,69),Basis(Z,TAU*i/8.))
			_plate(0,27,48,2,9,BOOT)
			pop()
		for i in 3:_plate(67+17*i,31,9,5,60,ICE,GLASS)
		for i in 6:_plate(147+15*i,24,4,17,53,SLATE)
	_bind(23)
	_profile([81,26,126,26,126,-62,134,-105,153,-159,108,-173,90,-116,81,-71],35,SLATE)
	_profile([90,7,116,7,116,-64,123,-105,140,-161,121,-167,102,-114,90,-69],37,DARK)
	orient(_at(129,-160),Basis(X,.27))
	_plate(0,0,55,21,43,BOOT,POLY,5.)
	_plate(0,14,48,8,39,TEAL)
	pop()
	if not _low:
		for i in 4:_plate(108+i*i,-29-i*29,8,13,38,VOID,POLY,3.)
	_bind(24)
	_plate(61,65,81,19,5,EDGE,STEEL,3.,31.)
	_plate(90,65,12,13,6,VOID,COAT,.0,32.)
	tube(_at(61,70,-21),_at(61,70,-49),.007,EDGE,8,STEEL)
	_plate(65,70,37,15,15,BOOT,POLY,3.,-53.)
	_bind(25)

func _lmg()->void:
	const SAGE:="818967"
	const FERN:="535e45"
	_pad(BOOT)
	_profile([-245,-26,-208,-21,-141,14,-61,20,-46,77,-244,71],48,FERN)
	_plate(-156,75,165,25,54,BOOT,POLY,7.)
	_profile([-222,4,-188,7,-129,43,-206,43],50,DARK)
	_plate(77,53,286,86,76,SLATE,COAT,9.)
	_plate(62,102,254,30,82,FERN,COAT,7.)
	_plate(70,89,247,8,83,SAGE)
	_plate(44,62,93,26,4,VOID,POLY,1.,38.)
	_plate(115,12,105,22,71,BOOT,COAT,3.)
	_plate(172,82,22,43,85,DARK,STEEL,4.)
	_stud(-44,54,40,8.)
	_stud(173,88,45,6.)
	_stud(72,29,40,5.)
	_rail(-48,103,119)
	_plate(16,125,93,15,59,DARK,COAT,4.)
	_bar(-42,76,149,25,BOOT)
	_bar(-44,-30,149,27,SLATE,STEEL)
	_bar(55,84,149,28,SLATE)
	_bar(60,68,149,29,HONEY,BRASS)
	_glass(-44.5,20,false)
	_glass(84.5,22,true)
	cylinder(_at(20,176),.014,.014,DARK,_n,STEEL)
	# Folded carry handle, cooling fins, separate gas tube and front block.
	_plate(286,43,196,64,73,FERN,COAT,8.)
	_plate(269,12,146,17,67,DARK,POLY,6.)
	_bar(181,634,69,22,SLATE,STEEL)
	_bar(361,568,24,13,DARK)
	_bar(359,498,69,31,BOOT)
	_plate(547,52,41,90,54,DARK,COAT,7.)
	_bar(560,583,24,17,EDGE,STEEL)
	_bar(590,632,69,25,BOOT)
	_muzzle(624,32.,13.)
	_plate(232,88,40,42,80,DARK,STEEL,5.)
	_stud(232,95,45,8.,HONEY)
	beam(_at(232,96,-36),_at(255,138,-49),.017,.019,SLATE,STEEL)
	tube(_at(253,138,-49),_at(386,138,-49),.016,BOOT,10,POLY)
	_plate(545,99,30,31,23,DARK,STEEL,4.)
	for i in (5 if _low else 10):
		var d:=368+i*(27 if _low else 13)
		_bar(d,d+7,69,35,SLATE,STEEL)
	for i in 5:_plate(217+i*32,54,21,19,74,BOOT,POLY,4.)
	if not _low:
		for i in 7:_plate(207+i*20,28,8,21,75,SAGE)
		for i in 6:_plate(275+i*17,138,6,34,23,DARK,POLY,.0,-49.)
		for i in 4:_plate(647+i*25,69,14,16,65,VOID,POLY,3.)
		for i in 4:_plate(-103-17*i,35,7,21,49,SAGE)
	_bind(23)
	# Curved belt enters the side port from a box below the cover.
	_plate(118,-65,115,149,129,FERN,COAT,10.,15.)
	_plate(118,1,121,24,138,DARK,COAT,4.,15.)
	_plate(118,-134,121,15,137,BOOT,POLY,4.,15.)
	_plate(122,14,79,16,33,VOID,POLY,1.,72.)
	_plate(118,-74,76,53,132,SAGE,COAT,6.,15.)
	for d:float in [77.,158.]:_plate(d,-65,13,136,135,DARK,POLY,2.,15.)
	if not _low:
		_plate(118,-71,47,7,134,BONE,COAT,.0,15.)
		_plate(112,-83,33,4,134,BONE,COAT,.0,15.)
		_plate(118,-17,36,33,137,SLATE,COAT,4.,15.)
		_stud(119,-17,85,7.)
	# A recessed strap on the support side leaves space for the fingers.
	for y:float in [-121.,-41.]:_plate(120,y,39,12,38,DARK,STEEL,3.,-67.)
	_plate(120,-81,34,89,14,BOOT,POLY,4.,-82.)
	for i in 8:
		var a:=float(i)/7.*2.74
		var link:=_at(125,14.+55.*sin(a*.666),41.+46.*cos(a*.562))
		orient(link,Basis(Z,a*.731))
		_bar(-30,12,0,8,HONEY,BRASS)
		_bar(12,31,0,7,COPPER,BRASS,2.)
		_plate(-4,0,12,17,17,BOOT,STEEL)
		if not _low:_bar(-34,-30,0,8.6,BONE,BRASS)
		pop()
	_bind(24)
	_plate(44,63,77,18,5,EDGE,STEEL,2.,39.)
	tube(_at(35,63,-66),_at(35,63,66),.008,EDGE,9,STEEL)
	_plate(35,63,29,19,14,BOOT,POLY,4.,-61.)
	tube(_at(35,63,51),_at(35,63,71),.014,BOOT,_n,POLY)
	_bind(25)
