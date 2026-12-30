## Repeating service buildings are paired with simplified far meshes.
## Units are metres. The quay faces local -X, the ship points towards -Z.
extends "res://crossing/skiff_kit.gd"

const CRETE:=Color("76838a")
const COPPER:=Color("925c3c")
const TAR:=Color("47565b")
const PADS:=[Color("8a4337"),Color("4c6465"),Color("3d5462"),Color("a79b89"),Color("535a50"),Color("715149"),Color("c98d42")]
const GLINT:=Color("aad5dd")
const RUBBER:=Color("242c30")
const BUNKER:=Color("59676b")

const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CAR_BUMPER:=Color("222c33")
const IRON_FORK:=Color("6b7c80")
const YELLOW_PLATE:=Color("c6822e")

const SIGNAL:=Color("e89233")
const ACCENT:=Color("e66a31")
const PETROL:=Color("265967")
var _quality:=1

func _init(quality:int=1)->void:
	_quality=quality

# Inset doors, bands, hinge leaves and painted cut lines are single faces.
func _face(p:Vector3,u:Vector3,v:Vector3,c:Color,finish:float=.34,lit:float=.0)->void:
	_quad(p-.5*u-.5*v,p+.5*u-.5*v,p+.5*u+.5*v,p-.5*u+.5*v,c,finish,lit)

# Two sails above a worn load line. The same insignia is painted on the
# gantry, the stern and a few leased freight boxes. No extra sign texture.
func _sails(p:Vector3,u:Vector3,h:float,paint:Color)->void:
	var a:=u*h
	var b:=Y*h
	_tri(p-a*.65-b*.206,p-a*.12-b*.206,p+a*.093+b*.501,paint,.19)
	_tri(p-b*.206,p+a*.663-b*.206,p+a*.184+b*.393,GOLD,.24)
	_face(p-b*.349,a*1.36,b*.132+a*.115,paint.darkened(.17))

# Facing vector u runs horizontally along the sheet, Y is up. A shallow
# rolled lip, four fasteners and a dark bottom edge give the repair depth
# at oblique angles without drawing the hidden sides of a box.
func _patch(p:Vector3,u:Vector3,w:float,h:float,paint:Color)->void:
	var n:=u.cross(Y)
	var seam:=minf(.084,h*.07)
	_face(p,u*w,Y*h,paint,6.44)
	_face(p+n*.012-Y*(h*.5-seam*.5),u*w,Y*seam,INK)
	_face(p+n*.012+Y*(h*.5-seam*.5),u*w,Y*seam,paint.lightened(.32))
	for s in [-1.,1.]:
		var end:Vector3=p+n*.018+u*s*(w*.5-seam*1.77)
		for t in [-1.,1.]:
			_face(end+Y*t*(h*.5-seam*2.12),u*seam*1.29,Y*seam*1.29,ZINC,.57)

func _louvre(p:Vector3,u:Vector3,w:float,h:float,paint:Color,count:int=4)->void:
	var n:=u.cross(Y)
	var step:=h/(count+.5)
	_face(p,u*w,Y*h,INK,.17)
	for i in count:
		var slat:=p+Y*(h*.5-step*(i+.655))+n*.045
		_face(slat,u*(w-.12),Y*step*.52-n*.061,paint,.52)

# A short, sagging length of armoured cable. A ribbon is sufficient even
# at the closest point on the river, roughly ten metres from either bank.
func _slack(a:Vector3,b:Vector3,sag:float,diameter:float,paint:Color=BLACK)->void:
	var end:=a
	var half:=Y*diameter*.5
	for i in 6:
		var t:=(i+1)/6.
		var next:=a.lerp(b,t)-Y*(4.*sag*t*(1.-t))
		_quad(end-half,next-half,next+half,end+half,paint,.16)
		end=next

# Oxide blooms broaden under a fixing and taper to uneven streaks.
func _bleed(top:Vector3,u:Vector3,w:float,h:float,base:Color)->void:
	var rust:=base.lerp(COPPER,.57).darkened(.25)
	var toe:=top-Y*h
	_quad(top-u*w*.54, toe-u*w*.16, toe+u*w*.073+Y*h*.36, top+u*w*.443,rust,.17)
	_c[-3]=base.darkened(.11)
	_c[-2]=base.darkened(.16)
	_tri(top+u*w*.474,top+u*w*.505-Y*h*.49,top+u*w*.679,rust,.15)
	_c[-2]=base.darkened(.11)

func _boxcar(p:Vector3,k:int,detail:bool,sz:float=6.13)->void:
	var col:Color=PADS[posmod(k,7)]
	_box(p,Vector3(2.42,2.484,sz),col,2.42)
	if not detail:return
	var front:=p+Z*(sz*.5+.008)
	for off in [-1.,1.]:
		_box(p+Y*off*1.195,Vector3(2.509,.13,sz+.032),col.lightened(.047),.48)
		_box(front+X*off*1.142,Vector3(.112,2.473,.122),col.lightened(.074))
		_box(front+Vector3(off*.557,.0,.041),Vector3(.072,2.362,.072),ZINC,.59)
		_face(front+Vector3(off*.557,-.31,.084),X*.382,Y*.109,INK,.53)
		_face(p+Vector3(-1.224,.0,off*(sz*.5-.1)),Z*.153,Y*2.41,col.lightened(.07))
		for y in [-.854,.836]:
			var lock:=front+Vector3(off*.946,y,.082)
			_face(lock,X*.347,Y*.126,ZINC,.54)
			_face(lock+Z*.013,X*.116,Y*.151,STEEL)
	_face(front+Vector3(-.753,.16,.054),X*.263+Y*.25,Y*.263-X*.25,GOLD)
	_face(front+Vector3(.814,-.739,.082),X*.331,Y*.422,WHITE)
	_face(front+Vector3(.814,-.661,.096),X*.327,Y*.077,RED)
	_face(front+Z*.026,X*.056,Y*2.369,SLATE)
	var plate:=p+Vector3(-1.221,.63,1.415)
	if posmod(k,3)==0:
		_sails(plate-Y*.22,Z,.98,WHITE)
	else:
		_print(plate,Z,Y,"KGTU 824391" if k%2 else "XM 1326",.291)
	_face(p+Vector3(-1.229,-.536,-2.43),Z*.378,Y*.517,WHITE)
	_face(p+Vector3(-1.238,-.603,-2.43),Z*.379,Y*.167,ACCENT)
	if _quality>0:
		for i in 2:
			_face(p+Vector3(-1.233,-.377,1.913+i*.411),Z*.262,Y*.763+Z*.394,col.lightened(.29))

func _pallet(p:Vector3,h:float,col:Color)->void:
	_box(p+Y*.079,Vector3(1.134,.151,1.372),COPPER)
	_box(p+Y*(.153+.5*h),Vector3(1.053,h,1.276),col,.33)
	for sign_z in [-1.,1.]:
		_box(p+Vector3(.0,.169+.5*h,.377*sign_z),Vector3(1.075,h+.026,.073),INK)
		_face(p+Vector3(-.576,.076,sign_z*.33),Z*.397,Y*.1,BLACK)
	_face(p+Vector3(-.541,.116+.733*h,.0),Z*.373,Y*.191,WHITE)
	_face(p+Vector3(-.556,.183+.733*h,.0),Z*.376,Y*.06,ACCENT)

func _forklift(p:Vector3,detail:bool)->void:
	# Parked counterbalance truck. Uprights, overhead guard and low forks
	# identify the unloading shed even around a bend.
	_box(p+Y*.52,Vector3(1.217,.48,2.259),INK,.37)
	_box(p+Vector3(.0,.817,-.633),Vector3(1.272,.781,1.098),SIGNAL,.47)
	_box(p+Vector3(.0,.456,-1.125),Vector3(1.319,.337,.23),CAR_BUMPER,.41)
	_box(p+Vector3(.0,1.999,.008),Vector3(1.261,.142,1.511),SIGNAL,.45)
	_box(p+Vector3(.0,1.42,.504),Vector3(1.048,.958,.108),GLASS,.83)
	_box(p+Vector3(.0,.819,.417),Vector3(1.153,.306,.731),YELLOW_PLATE,.46)
	for s in [-1.,1.]:
		var low:=p+Vector3(.553*s,.715,-.713)
		_stick(low,low+Vector3(.0,1.241,.153),.106,.11,INK)
		_stick(low+Z*1.412,low+Vector3(.0,1.241,1.26),.116,.114,INK)
		_box(p+Vector3(.386*s,1.432,1.164),Vector3(.124,2.599,.159),SLATE,.62)
		_box(p+Vector3(.372*s,.141,1.797),Vector3(.133,.078,1.304),IRON_FORK,.74)
		var hub:=p+Vector3(.508*s,.346,.792)
		if detail and s<.0:
			for j in 2:
				var center:=hub-Z*(j*1.55)
				_cyl(center+X*.052,center-X*.222,.342,RUBBER,9,-1.,.29)
				_cyl(center-X*.224,center-X*.254,.194,METAL,8,-1.,.59)
				_cyl(center-X*.254,center-X*.267,.094,BLACK,6)
		else:_box(hub-Z*.793,Vector3(.249,.602,2.1),INK)
	_box(p+Vector3(.0,2.699,1.154),Vector3(.928,.136,.211),STEEL)
	_box(p+Vector3(.0,2.117,-.54),Vector3(.17,.223,.168),AMBER,.47,.88)
	if detail:
		_box(p+Vector3(.0,1.141,-.279),Vector3(.793,.716,.16),INK)
		_box(p+Vector3(.0,.859,-.012),Vector3(.793,.149,.62),RUBBER)
		_stick(p+Vector3(.0,.893,.43),p+Vector3(.0,1.242,.197),.081,.083,STEEL)
		_box(p+Vector3(.0,1.242,.196),Vector3(.431,.072,.114),BLACK)
		_box(p+Vector3(.0,.612,1.261),Vector3(.959,.823,.114),SLATE)
		_box(p+Vector3(.0,.715,1.332),Vector3(.93,.253,.061),SIGNAL,5.41)
		_face(p+Vector3(-.642,.95,-.631),Z*.937,Y*.213,INK)
		_print(p+Vector3(-.655,.939,-.627),Z,Y,"24 V",.158)
		_cyl(p+Vector3(.0,.48,1.113),p+Vector3(.0,2.661,1.113),.055,ZINC,6,-1.,.79)

func _rescue(p:Vector3)->void:
	_box(p+Y*.641,Vector3(.116,1.276,.128),STEEL)
	_box(p+Y*1.22,Vector3(.131,.94,.913),PETROL)
	_rim(p+Vector3(-.132,1.221,.0),X,.322,.098,ACCENT,12,true)
	_box(p+Y*1.761,Vector3(.178,.061,.946),WHITE)

func _warehouse(p:Vector3,k:int,detail:bool)->void:
	var col:Color=[Color("7b929c"),SLATE,BUNKER,Color("a4b1b0")][posmod(k,4)]
	var height:=8.1+posmod(k*3,5)*1.57
	var stripe:Color=[PETROL,RUST,Color("577063"),STEEL][posmod(k,4)]
	var open:=k==3
	if open:
		# A real recessed bay gives the vehicle, stacked freight and ceiling
		# beams parallax at river level. Its back shutter stays in the far mesh.
		_box(p+Vector3(6.,.5*(height+5.116),.0),Vector3(12.,height-5.116,14.5),col,5.9)
		for s in [-1.,1.]:
			_box(p+Vector3(6.,2.558,.44+s*5.315),Vector3(12.,5.116,3.87-s*.88),TAR,4.)
		_box(p+Vector3(7.617,2.56,.883),Vector3(2.898,5.116,7.183),INK,5.)
		_box(p+Vector3(2.861,.0,.883),Vector3(6.132,.118,7.311),TAR)
		_box(p+Vector3(2.81,4.886,.883),Vector3(.241,.125,5.821),GLOW,.42,.79)
		_forklift(p+Vector3(-1.916,.0,-.683),detail)
		if detail:
			_boxcar(p+Vector3(3.942,1.313,.874),4,true,5.41)
			_pallet(p+Vector3(1.447,.064,2.227),1.1,SAGE)
			_pallet(p+Vector3(1.447,.064,.813),.82,COPPER)
	else:
		_box(p+Vector3(6.,.5*height,0),Vector3(12.,height,14.5),col,4. if k==4 else 5.9)
		_box(p+Vector3(-.066,2.5,.887),Vector3(.177,5.013,6.75),SLATE if k!=5 else RUST,5.)
		_face(p+Vector3(-.163,1.19,.883),Z*6.717,Y*.271,stripe)
		if detail:
			for j in range(-2,3):
				var window:=p+Vector3(-.174,3.321,.884+j*1.161)
				_face(window,Z*.943,Y*.478,INK)
				_face(window-X*.013,Z*.819,Y*.328,GLASS if j%3 else GLINT,.81,.33 if j%3==0 else .0)
	_box(p+Vector3(5.91,height-.076,0),Vector3(12.894,.34,15.074),TAR,.44)
	var glass:=p+Vector3(-.056,height-2.03,.0)
	_box(glass,Vector3(.125,1.499,13.),GLASS,3.23)
	_box(glass-Y*.987,Vector3(.371,.419,14.59),stripe,.34)
	_box(p+Vector3(2.59,height+.94,1.239),Vector3(3.5,1.942,5.52),METAL,2.23)
	if k%2:
		_box(p+Vector3(3.238,height+2.996,2.128),Vector3(.233,5.06,.246),INK)
		_box(p+Vector3(3.238,height+5.482,2.128),Vector3(.271,.215,.25),FIRE,.48,1.)
	# Marquee, clearance stripe and berth number are legible from a bend.
	var plate:=p+Vector3(-.233,5.317,.884)
	_box(plate+Y*.238,Vector3(2.39,.251,7.744),STEEL,.59)
	_box(plate-X*.196-Y*.061,Vector3(.189,.147,3.421),LAMP,.38,.93)
	_face(plate-X*1.205+Y*.24,Z*7.696,Y*.193,SIGNAL,5.48)
	var address:=p+Vector3(-.158,3.881,5.641)
	_box(address,Vector3(.216,2.261,2.441),stripe)
	_print(address-X*.128+Y*.139,Z,Y,"0"+str(k),1.071)
	_face(address-X*.132-Y*.764,Z*1.919,Y*.139,GOLD)
	# The end walls are in full view on the outside of a bend.
	for side in [-1.,1.]:
		var end:=p+Vector3(.0,height-2.012,7.292*side)
		_face(end+X*5.922,X*10.23,Y*1.414,GLASS,3.21)
		_face(end+X*5.922-Y*.983,X*11.94,Y*.407,stripe)
		_face(end+X*.511-Y*(height*.5-2.012),X*.209,Y*height,TAR)
		if detail:
			var fan:=p+Vector3(3.917,4.286,7.307*side)
			_louvre(fan,X*side,3.907,1.713,STEEL)
			_box(fan+Y*1.005,Vector3(4.327,.201,.69),METAL)
			_bleed(fan-X*1.489-Y*.786,X,.37,2.462,col)
			_face(fan+X*2.684-Y*.338,X*.276,Y*7.891,TAR)
	if k==4:
		# Three simple panel seams on the customs shed.
		for stripe_index in 3:
			_box(p+Vector3(-.179,6.73,.897+stripe_index*.48),Vector3(.235,.92,.233),RUST)
	if k==5:
		# The low customs office has a cantilevered, lit control room.
		var booth:=p+Vector3(-.97,3.,-4.614)
		_box(booth,Vector3(2.,5.998,3.963),STEEL,5.96)
		_box(booth+Y*1.164,Vector3(2.02,1.62,4.126),GLASS,3.18)
		_box(booth+Y*2.985,Vector3(2.473,.211,4.371),RUST)
		_louvre(booth-X*1.019-Y*.321,Z,2.743,.912,METAL,3)
	if not detail:return
	for n in range(-2,3):
		_box(glass+Vector3(-.064,.0,n*2.567),Vector3(.191,1.513,.132),TAR)
	for n in [-1.,1.]:
		var mark:=p+Vector3(-.143,height*.5,n*6.91)
		_box(mark,Vector3(.352,height,.38),METAL)
		_box(p+Vector3(-.263,2.56,.881+n*3.448),Vector3(.441,5.122,.287),STEEL)
		_box(p+Vector3(-.347,.232,.881+n*3.448),Vector3(.537,.476,.572),ZINC)
		_box(p+Vector3(-.493,1.653,.881+n*3.448),Vector3(.061,1.858,.291),SIGNAL,5.44)
		_stick(p+Vector3(-.313,6.476,.887+n*3.669),plate+Vector3(-1.061,.294,n*3.668),.112,.108,STEEL)
		var foot:=p+Vector3(-.982,.644,.884+n*3.359)
		_cyl(foot-Y*.641,foot+Y*.687,.112,SIGNAL,6)
		_cyl(foot,foot+Y*.212,.116,BLACK,6)
		if k==4:
			_stick(p+Vector3(-.284,height-.52,n*6.967),p+Vector3(-.284,.5,n*6.967),.134,.133,PETROL)
			_box(p+Vector3(-.32,1.447,n*6.967),Vector3(.273,.707,.294),INK)
	if k==6:
		var silo:=p+Vector3(-.651,.0,-4.847)
		_cyl(silo,silo+Y*(height-1.),.34,SAGE,7)
		for i in 4:_cyl(silo+Y*(1.5+i*2.),silo+Y*(1.67+i*2.),.411,INK,6)
		_rescue(p+Vector3(-2.119,.0,3.937))
	elif k==4:
		var person:=p+Vector3(-.097,1.277,-5.038)
		_box(person,Vector3(.234,2.588,1.612),INK)
		_face(person-X*.129,Z*1.383,Y*2.419,PETROL)
		_face(person-X*.14+Y*.543,Z*.934,Y*.598,GLINT,.77,.51)
		_box(person+Vector3(-.197,.0,.523),Vector3(.091,.328,.077),METAL)
		_box(person+Y*1.484-X*.31,Vector3(.729,.181,1.836),STEEL)
		_box(person+Y*1.371-X*.441,Vector3(.226,.093,.916),AMBER,.46,.87)
		_patch(person+Y*2.161-X*.158,Z,1.589,.637,STEEL)
		_pallet(p+Vector3(-1.692,.0,5.44),1.039,SAGE)
	elif k==3:
		_pallet(p+Vector3(-1.381,.0,2.723),.879,COPPER)
	else:
		_rescue(p+Vector3(-2.671,.0,-4.987))
		_pallet(p+Vector3(-1.531,.0,4.87),1.62,TAR)
		_pallet(p+Vector3(-1.531,.0,3.268),.791,COPPER)

func quay(k:int,detail:bool)->ArrayMesh:
	# Protected apron, striped perimeter, bollards and tyre fenders.
	_box(Vector3(5.81,.901,.0),Vector3(11.772,3.28,16.684),BUNKER,4.0)
	_box(Vector3(5.61,2.613,.0),Vector3(11.924,.258,16.696),CRETE,.63)
	_box(Vector3(-.174,2.423,.0),Vector3(.41,.086,16.68),INK)
	if k<3:
		for side in [-1,1]:
			var z:float=side*3.393
			var count:=1+posmod(k+2*side,3)
			for i in count:
				var p:=Vector3(4.161,3.987+2.537*i,z)
				_boxcar(p,k+side+2*i,detail)
			_boxcar(Vector3(7.313,3.987,z),k+side+3,false)
	elif k<7:
		_warehouse(Vector3(3.517,2.747,.0),k,detail)
	else:
		var pipe:=Vector3(2.594,2.781,.0)
		_cyl(pipe,pipe+Vector3.UP*5.281,1.215,CRETE,9)
		_cyl(pipe+Vector3.UP*5.281,pipe+Vector3.UP*5.905,1.215,SLATE,9,.341)
		_box(pipe+Vector3(5.34,2.2,.0),Vector3(5.,4.421,9.2),SAGE,2.24)
		_cyl(pipe+Vector3(-.232,4.224,7.712),pipe+Vector3(-.232,4.224,-7.712),.47,RUST,6)
		for side in [-1,1]:
			_box(pipe+Vector3(.4,2.44,side*5.),Vector3(2.431,4.91,.22),INK)
	if not detail:
		_box(Vector3(-.317,2.481,.0),Vector3(.199,.386,16.638),GOLD,5.48)
		for index in range(-3,4):
			var face:=Vector3(-.139,1.239,2.141*index)
			_face(face,Z*.493,Y*2.174,RUBBER)
			if index%2:
				for i in 7:
					var a:=Y.rotated(X,i*TAU/7.)
					var b:=Y.rotated(X,(i+1)*TAU/7.)
					var hook:=face-X*.046
					_quad(hook+a*.297,hook+b*.297,hook+b*.664,hook+a*.664,INK)
			else:_box(face+Vector3(.628,1.791,.0),Vector3(.37,.572,.37),INK)
		return _out()
	_face(Vector3(-.438,2.42,.0),Z*16.227,Y*.392,SIGNAL,5.48)
	if k<3:
		_pallet(Vector3(1.613,2.748,.433-1.36*k),.86+.267*k,SAGE if k%2 else COPPER)
		if _quality>0 and k==2:_rescue(Vector3(.907,2.742,1.678))
	if k==7:
		_box(Vector3(1.213,4.433,4.971),Vector3(.341,2.739,1.892),STEEL)
		_print(Vector3(1.023,4.975,4.966),Z,Y,"P4",.711,GLOW)
		_louvre(Vector3(1.017,3.921,4.966),Z,1.513,.967,METAL,3)
	# Mooring repairs differ by berth. Leave the ladder landings clear.
	for side in [-1.,1.]:
		var anchor:=Vector3(-.113,2.236,side*(1.089 if k%2 else 5.339))
		_bleed(anchor,Z,.483,1.347+.713*sin(k+side),BUNKER)
	if k in [0,3,5,7]:
		var start:=Vector3(-.465,2.241,-4.273 if k%3 else .0)
		_slack(start,start+Z*4.26,1.123+.276*sin(k),.083)
		_slack(start,start+Z*4.26,.764,.061,SLATE)
	else:
		var grid:=Vector3(-.131,1.463,-1.113 if k==2 else 3.193)
		_louvre(grid,Z,1.487,.886,STEEL,3)
		_bleed(grid-Y*.422,Z,.428,.913,BUNKER)
	for i in range(-3,4):
		var z:=2.141*i
		_box(Vector3(-.213,1.263,z),Vector3(.426,2.18,.469),RUBBER,.47)
		_box(Vector3(-.378,2.591,z),Vector3(.188,.163,2.127),GOLD if i%2 else INK,.47)
		if i%2:
			_rim(Vector3(-.474,1.065,z),X,.493,.161,INK,10 if _quality>0 else 7)
			for side in [-1.,1.]:
				_stick(Vector3(-.509,1.469,z+.217*side),Vector3(-.424,2.627,z+.354*side),.056,.062,METAL,.61)
				_face(Vector3(-.465,2.327,z+.354*side),Z*.146,Y*.183,INK)
		else:
			var a:=Vector3(.472,2.738,z)
			_sleeve(a,Y*.496,.16,INK)
			_cyl(a+Vector3.UP*.451,a+Vector3.UP*.587,.244,GOLD,6,-1,.42)
	for side in [-1,1]:
		var lamp:=Vector3(-.539,2.447,side*5.229)
		_box(lamp+X*.075,Vector3(.18,.291,.968),INK,.36)
		_box(lamp,Vector3(.083,.14,.793),AMBER,.5,.93)
	# Steel access ladder near one end.
	var x:=7.451 if k%2 else -7.451
	for j in [-1.,1.]:
		_box(Vector3(-.52,1.772,x+.318*j),Vector3(.085,3.391,.093),GOLD,.58)
		_box(Vector3(-.211,3.45,x+.318*j),Vector3(.671,.076,.096),GOLD)
		_box(Vector3(.099,3.122,x+.318*j),Vector3(.085,.706,.097),GOLD)
	for j in 10:
		_box(Vector3(-.52,.211+j*.342,x),Vector3(.073,.064,.671),ZINC,.51)
	return _out()

func crane()->ArrayMesh:
	# Cantilever cranes pivot on four massive wheeled legs. The trolley and
	# rigging move along the runway, independent of the stationary structure.
	for z in [-1.,1.]:
		for bank in [1.69,9.09]:
			var foot:=Vector3(bank,3.02,z*5.009)
			var shoulder:=Vector3(bank,13.942,z*2.833)
			_box(foot,Vector3(1.019,1.353,2.716),INK)
			_stick(foot,shoulder,.854,.821,RED,.49)
			_stick(shoulder-Vector3.UP*2.42,shoulder,.851,.872,WHITE,.39)
			_stick(foot.lerp(shoulder,.457),shoulder+Vector3(-3.731,.38,.0),.304,.349,RED)
			var mount:=foot.lerp(shoulder,.181)
			_box(mount-X*.436,Vector3(1.062,.166,.467),SLATE)
			_cyl(mount-X*.796,mount-X*.796+Y*.414,.153,AMBER,6,-1,.14,.89)
		var p:=Vector3(3.082,14.524,z*2.861)
		var mast:=p+Vector3(.16,13.708,.0)
		var tip:=p-Vector3.RIGHT*32.
		_stick(tip,p+Vector3.RIGHT*15.,.86,1.26,RED,.61)
		_stick(tip+Vector3.UP*.899,p+Vector3(15.,.899,0.),.21,.286,RED,.4)
		# Service walk on the outside, runway flange and busbar below.
		var walk:=tip+Vector3(23.517,.673,.406*z)
		_box(walk,Vector3(46.975,.162,.684),RUST,.46)
		_box(walk+Vector3(.0,1.039,.273*z),Vector3(46.733,.092,.098),GOLD,.35)
		_face(walk+Vector3(.0,.557,.273*z),X*46.711,Y*.064,STEEL)
		_box(tip+Vector3(23.49,-.597,.0),Vector3(46.932,.128,1.014),RUST)
		_face(tip+Vector3(23.49,-.678,.0),X*46.932,Z*.431,INK)
		for i in 13:
			var node:=tip+Vector3.RIGHT*i*3.816
			var edge:Vector3=node+Z*z*.679
			_face(edge+Y*1.167,X*.094,Y*1.091,STEEL)
			if i<12:
				var strip:Vector3=node+Z*z*.462
				_face(strip+Y*.006,X*.159,Y*1.095,RUST)
				var diagonal:=Y*1.039+X*(3.392 if i%2 else -3.392)
				_face(strip+X*1.902-Y*.03,X*.326,diagonal,Color("b56a50"))
				_face(strip+X*1.902-Y*.03-Z*z*.924,X*.304,diagonal,RUST)
				if i%3==1:
					_slack(edge-Y*.479,edge+X*3.816-Y*.479,.738,.089)
				if i%3==0:
					_box(node+Vector3(1.383,-.681,z*.469),Vector3(1.24,.223,.14),INK)
					_face(node+Vector3(1.383,-.682,z*.548),X*1.077,Y*.114,GLOW,.47,.94)
		_box(mast-Vector3.UP*6.61,Vector3(.71,13.221,.778),RED)
		for girder in [-28.,-16.,12.]:
			_stick(mast+Vector3(0,-1.92,.0),p+Vector3(girder,.751,.0),.121,.123,INK)
		_stick(mast,p+Vector3.RIGHT*8.,.51,.693,RED)
		_stick(mast-Vector3.UP*.94,mast,.719,.781,WHITE)
		_box(mast+Vector3.UP*.276,Vector3(.273,.48,.242),FIRE,.71,1.)
		_box(tip,Vector3(1.12,1.913,.896),WHITE)
		_box(tip+Vector3.UP*.6,Vector3(.891,.26,.926),FIRE,.53,1.)
	_box(Vector3(3.122,28.011,.0),Vector3(.811,.81,6.24),RED)
	_box(Vector3(2.627,14.16,.0),Vector3(5.219,.891,6.292),INK)
	_box(Vector3(14.221,16.31,.0),Vector3(5.757,3.051,4.93),WHITE,2.28)
	_box(Vector3(.269,12.09,.0),Vector3(2.359,2.411,2.604),GOLD,.57)
	_box(Vector3(.23,12.33,.0),Vector3(2.368,1.278,2.643),GLASS,.74)
	_box(Vector3(.23,10.818,.0),Vector3(2.771,.299,2.714),INK)
	for side in [-1.,1.]:
		var cab:=Vector3(.226,12.37,1.338*side)
		for i in 3:_face(cab+X*(i-1)*.733,X*.089,Y*1.377,INK)
		_face(cab-X*.39,X*.602,Y*.799,Color("ab8454"),.55,.54)
		_box(cab-Y*1.616,Vector3(1.924,.148,.217),LAMP,.38,.869)
		_box(Vector3(4.586,7.529,3.976*side),Vector3(7.312,.469,.541),RED)
		_face(Vector3(4.586,7.557,4.263*side),X*6.989,Y*.293,SIGNAL,5.4)
		_print(Vector3(14.23,16.426,2.496*side),X*side,Y,"80 t",1.253)
		var cover:=Vector3(-16.42,14.567,3.456*side)
		_box(cover,Vector3(6.914,1.278,.221),RUST,6.33)
		var front:Vector3=cover+Z*.134*side
		_patch(front,X*side,6.761,1.214,TAR)
		_sails(front+Vector3(-2.208,.0,.031*side),X*side,.931,WHITE)
		_louvre(front+Vector3(.279,.0,.031*side),X*side,2.649,.762,IRON_FORK,3)
		for i in 3:
			_face(front+Vector3(1.936+i*.327,.0,.031*side),X*.191,Y*.742+X*.323,GOLD)
		# Cross-brace the two outer gantries. Keep the hoist track clear.
		_stick(Vector3(1.69,8.,4.11*side),Vector3(8.96,13.846,2.81*side),.256,.264,RUST)
	_face(Vector3(.226,10.65,.0),X*1.616,Z*2.196,SLATE)
	for n in 3:
		_face(Vector3(-.982,12.32,(n-1)*.786),Z*.107,Y*1.303,INK)
	_louvre(Vector3(-.974,11.472,.0),Z,1.919,.42,STEEL,2)
	# At low angles the underside of the cantilever fills most of the view.
	for i in 5:
		var beam:=Vector3(-26.612+5.742*i,14.071,.0)
		_face(beam,X*.291,Z*4.843+X*5.345*(1 if i%2 else -1),RUST)
	if _quality>0:
		for i in 8:
			_box(Vector3(3.081,14.032,.0)-X*(i*4.413),Vector3(.137,.211,5.492),RUST)
	return _out()

func trolley()->ArrayMesh:
	_box(Vector3(.0,.0,.0),Vector3(2.846,.59,6.615),RUST,.52)
	_box(Vector3(0.,-.426,.0),Vector3(1.389,.644,5.745),METAL)
	for j in [-1.,1.]:
		var end:=Vector3(.0,.0,3.337*j)
		_face(end,X*2.722,Y*.472,GOLD,5.42)
		for n in [-1.,1.]:
			var p:=Vector3(.494*j,0.,2.49*n)
			_stick(p,p+Vector3(.41*j,-2.415,.0),.041,.041,BLACK)
			_cyl(p+Vector3(.46*j,-.243,.701*n),p+Vector3(.46*j,-.243,.947*n),.331,INK,7)
			_face(p+Vector3(.46*j,-.237,.962*n),X*.314,Y*.281,METAL)
			_stick(p-X*.412*j,p+Vector3(.371*j,-2.429,.0),.031,.032,STEEL)
		_box(Vector3(.0,-2.514,1.844*j),Vector3(2.61,.326,.421),GOLD)
		_box(Vector3(1.021*j,-2.487,.0),Vector3(.199,.24,5.683),YELLOW_PLATE)
	_boxcar(Vector3(0.,-3.931,.0),1,true)
	for i in range(-3,4):
		_face(Vector3(.0,-5.197,i*.846),X*2.312,Z*.156,INK)
	for s in [-1.,1.]:
		_face(Vector3(s*.976,-5.219,.0),X*.151,Z*6.177,STEEL)
	return _out()

# The base of each tapered arm is buried in the three adjoining arms.
# One pentagon and five sides are all that need to be drawn.
func _tetrapod(center:Vector3,rotation:Basis,concrete:Color)->void:
	for d in [Vector3(-1.,1.,1.),Vector3(1.,-1.,1.),Vector3(1.,1.,-1.),Vector3(-1.,-1.,-1.)]:
		var axis:Vector3=rotation*d
		var tip:=center+axis*1.31
		var arm:=axis.normalized()
		var radial:=arm.cross(Y if absf(arm.y)<.94 else Z).normalized()
		var start:=tip+radial*.475
		for i in 5:
			var other:=radial.rotated(arm,TAU*.2)
			_quad(center+radial*.927,center+other*.927,tip+other*.475,tip+radial*.475,concrete,4.)
			if i>0 and i<4:_tri(start,tip+radial*.475,tip+other*.475,concrete,4.)
			radial=other

func breakwater(k:int,detail:bool)->ArrayMesh:
	_box(Vector3(6.876,.673,0.),Vector3(12.693,2.783,18.16),TAR,4.)
	_box(Vector3(6.229,2.118,0.),Vector3(12.916,.248,18.251),CRETE)
	for i in (7 if detail else 3):
		var xyz:=Vector3(.46+sin(k*3.6+i*1.24)*1.057,1.31+cos(i*.91+k*.56)*.312,(i*2.565-7.41) if detail else i*6.09-6.)
		var axis:=Vector3(.7,.9,.51).normalized()
		var m:=Basis(axis,float(i+k)*.893)
		_tetrapod(xyz,m,CRETE.lerp(BUNKER,.225*posmod(i+k,4)))
	_box(Vector3(3.816,2.74,0.),Vector3(.85,1.09,17.224),BUNKER,4.)
	if k==0:_mast(Vector3(6.494,2.18,.0))
	if k==1:
		var a:=Vector3(3.389,3.671,-.422)
		_box(a,Vector3(.226,1.247,3.41),TAR)
		_patch(a-X*.131,Z,2.976,1.209,STEEL)
		# Surveyors' alternating tide marks.
		for i in range(-2,3):
			_face(a-X*.153+Z*i*.526,Z*.263,Y*.794,WHITE if i%2 else RUST)
		for j in [-1.,1.]:
			_box(a+Z*1.534*j,Vector3(.271,1.42,.213),WHITE)
			_box(a+Z*1.534*j+Y*.611,Vector3(.302,.391,.277),FIRE,.42,.71)
	if k==2:
		# Pipe route returns across the top of the revetment.
		var elbow:=Vector3(4.126,3.716,-5.916)
		_sleeve(elbow,Z*12.359,.338,COPPER)
		for j in 4:
			var pipe:=elbow+Z*(j*4.114)
			_box(pipe-Y*.066,Vector3(.786,.931,.21),STEEL)
		_box(elbow+Z*4.134+Y*.31,Vector3(1.621,2.011,1.68),SAGE,6.38)
	if detail:
		var corner:=Vector3(3.348,3.217,4.631-3.827*k)
		_box(corner+Y*1.069,Vector3(.117,.107,6.421),GOLD)
		for i in range(-1,2):
			var post:=corner+Z*3.134*i
			_box(post+Y*.534,Vector3(.128,1.151,.117),METAL)
			if i<1:_slack(post+Y*.714,post+Y*.714+Z*3.134,.367,.091)
		if k==0:_rescue(corner-X*.341-Y*.911)
	return _out()

func _mast(at:Vector3)->void:
	_cyl(at,at+Vector3.UP*10.893,.247,SLATE,6,.124)
	var arm:=at+Vector3.UP*10.525
	_box(arm,Vector3(.592,.303,3.68),SLATE)
	for j in range(-2,3):
		var lamp:=arm+Vector3(.0,.647,.811*j)
		_box(lamp,Vector3(.577,.957,.784),INK)
		_box(lamp+Vector3(-.337,.0,.0),Vector3(.157,.687,.629),LAMP,.37,.86)
		_box(lamp+Vector3(-.37,.419,.0),Vector3(.332,.117,.675),METAL)
	_box(arm+Vector3.UP*1.622,Vector3(.137,.241,.151),FIRE,.23,.94)

func floodlight()->ArrayMesh:
	_mast(Vector3.ZERO)
	return _out()

func tanks(k:int)->ArrayMesh:
	# Silhouettes behind the quays and breakwater.
	_box(Vector3(.0,1.241,.0),Vector3(27.,4.048,55.),BUNKER,4.)
	_box(Vector3(.0,3.216,.0),Vector3(27.311,.536,55.277),TAR)
	for j in range(-2,3):
		var foot:=Vector3(-13.624,2.439,j*11.313)
		_box(foot,Vector3(.582,4.017,1.112),INK)
		_box(foot+Y*1.352,Vector3(.698,.339,1.165),AMBER,.33,.844)
	if k==0:
		for i in range(-1,2):
			var p:=Vector3(.0,.0,i*11.694)
			var h:=Vector3.UP*(19.747+i*4.167)
			_cyl(p,p+h,4.884,CRETE,10)
			_cyl(p+h,p+h+Vector3.UP*2.338,4.99,SLATE,10,1.015)
			_cyl(p+h*.68,p+h*.712,4.98,RUST,10)
			_box(p+h+Vector3.UP*3.897,Vector3(4.37,3.155,4.91),SLATE,2.5)
		_box(Vector3(.0,24.,.0),Vector3(1.52,.68,25.),RUST)
		_box(Vector3(-5.142,11.978,.0),Vector3(1.312,.348,32.54),SLATE)
		_box(Vector3(-5.719,13.04,.0),Vector3(.13,.118,32.54),SIGNAL)
		for n in range(-4,5):_box(Vector3(-5.719,12.489,n*3.95),Vector3(.122,1.089,.122),YELLOW_PLATE)
	elif k==1:
		_box(Vector3(.0,8.,.0),Vector3(17.,16.,22.),SLATE,3.0)
		_box(Vector3(.0,15.73,.0),Vector3(17.634,.669,22.897),RUST)
		_box(Vector3(.0,7.732,.0),Vector3(17.384,.434,22.378),METAL)
		_box(Vector3(-8.614,5.162,.0),Vector3(.421,3.451,12.917),INK)
		for j in [-1.,1.]:
			_louvre(Vector3(-8.842,5.179,3.163*j),Z,5.848,2.926,METAL,5)
		_box(Vector3(1.,17.947,.0),Vector3(9.42,4.,16.),SAGE,2.5)
		# Staggered red and chalk stacks are visible behind both quays.
		for i in 2:
			var a:=Vector3(.13+4.27*i,18.74,i*8.63-4.315)
			var rise:=13.5+3.15*i
			var rim:=a+Y*rise
			_cyl(a,rim,1.617,WHITE,10,1.264)
			for j in 3:
				var band:=rim-Y*(2.089+3.83*j)
				_cyl(band,band+Y*1.912,1.409+.079*j,RED,10,1.365+.079*j)
			_cyl(rim-Y*.179,rim+Y*.313,1.481,INK,10)
			_cyl(rim-Y*4.177,rim-Y*3.834,1.782,STEEL,10)
			_box(rim+Y*.647,Vector3(.395,.738,.39),FIRE,.38,1.)
			_box(a+Y*4.144,Vector3(3.898,.427,3.844),SLATE)
		_box(Vector3(2.276,22.88,.0),Vector3(1.585,.372,8.818),TAR)
	else:
		for i in range(-2,3):
			var p:=Vector3(sin(i*1.827)*8.,.0,i*10.)
			var h:=23.74+18.715*sin(i*11.492+k)*.71+4.511*k
			_box(p+Vector3.UP*.5*h,Vector3(9.333,h,12.371),TAR,3.)
			_box(p+Vector3.UP*(h+1.147),Vector3(5.662,3.201,8.434),SLATE)
			_box(p+Vector3.UP*(h+3.36),Vector3(.373,2.861,.317),ZINC)
			_box(p+Vector3.UP*(h+4.775),Vector3(.42,.447,.481),FIRE,.37,.93)
			_box(p+Y*(h-.12),Vector3(9.751,.62,12.73),STEEL)
			_box(p+Y*5.079,Vector3(9.592,3.233,12.474),SLATE,5.91)
			if i%2:
				_box(p+Vector3(-4.791,h*.5,3.755),Vector3(.337,h,.297),METAL)
				_face(p+Vector3(-4.978,h*.5,3.758),Z*.194,Y*(h-3.7),GLINT,.44,.79)
	return _out()

func freighter(detail:bool,id:int=0)->ArrayMesh:
	# A small feeder ship with a transom deckhouse and box stacks. The bow
	# is tapered twice so the hull can be read from the middle of the bay.
	var parts:=[[-38.,.24],[-33.,3.295],[-22.,6.107],[23.,6.208],[34.,4.659]]
	var decks:=[-1.811,.714,1.376,7.626,7.89,8.029]
	var pennant:String=["28","52","61"][id]
	var paint:Color=[SLATE,Color("754237"),Color("23515e")][id]
	var colors:=[RUST,WHITE,paint,GOLD,INK]
	for i in range(1,parts.size()):
		for j in [-1.,1.]:
			var a:Vector3=Vector3(parts[i-1][1]*j,.0,parts[i-1][0])
			var b:Vector3=Vector3(parts[i][1]*j,.0,parts[i][0])
			for h in range(1,decks.size()):
				var low:Vector3=Vector3.UP*decks[h-1]
				var high:Vector3=Vector3.UP*decks[h]
				_quad(a+low,b+low,b+high,a+high,colors[h-1],6.47 if h==3 else .49)
			_quad(a+Vector3.UP*8.,b+Vector3.UP*8.,Vector3.UP*8.+Vector3.BACK*b.z,Vector3.UP*8.+Vector3.BACK*a.z,INK)
	# Coaming and banded transom terminate the side colours at the stern.
	for h in range(1,decks.size()):
		var mat:Color=colors[h-1]
		var y0:float=decks[h-1]
		var y1:float=decks[h]
		_box(Vector3(.0,(y0+y1)*.5,34.),Vector3(9.323,y1-y0,.391),mat,.51)
	_print(Vector3(.0,5.419,34.212),X,Y,pennant,1.414)
	_sails(Vector3(.0,6.913,34.236),X,1.162,ZINC)
	_box(Vector3(.0,3.296,-37.9),Vector3(.618,9.363,.223),paint,.37)
	for s in [-1.,1.]:
		_stick(Vector3(4.616*s,7.548,34.167),Vector3(4.616*s,3.674,34.167),.147,.151,METAL)
		_stick(Vector3(3.247*s,7.977,-33.),Vector3(.21*s,7.977,-37.991),.094,.097,GOLD)
		_box(Vector3(3.079*s,8.619,-33.29),Vector3(.192,1.16,.216),ZINC)
		_box(Vector3(3.091*s,9.212,-33.29),Vector3(.343,.319,.441),AMBER,.44,.94)
	for n in range(-3,3):
		for j in range(-1,2):
			for level in range(1+posmod(n*7+j+id,3)):
				var box:=Vector3(j*3.117,9.349+level*2.473,n*6.491)
				_boxcar(box,n+level+j+id*3,false)
				if j==-1:
					_face(box+Vector3(-1.245,-1.164,.0),Z*6.147,Y*.168,SLATE)
					_face(box+Vector3(-1.247,-.468,2.469),Z*.524,Y*.641,ZINC)
					if level==2:_sails(box-X*1.251-Z*1.137,Z,1.161,GOLD)
	_box(Vector3(.0,12.878,24.),Vector3(9.229,9.774,7.475),WHITE,3.)
	_box(Vector3(.0,18.366,24.),Vector3(12.229,2.593,7.51),WHITE)
	_box(Vector3(.0,18.842,24.),Vector3(12.472,.972,7.652),GLASS,3.)
	_box(Vector3(-3.25,14.667,28.967),Vector3(1.683,13.035,2.721),INK)
	_box(Vector3(-3.25,19.665,28.967),Vector3(1.747,1.161,2.821),RED)
	_cyl(Vector3(0.,18.9,24.),Vector3(0.,22.692,24.),.227,SLATE,6)
	_box(Vector3(.0,22.81,24.),Vector3(3.167,.414,.536),WHITE)
	_box(Vector3(.0,23.54,24.),Vector3(.317,.951,.36),FIRE,.29,.98)
	# Navigation masts, deck safety rails and bridge glazing.
	var pole:=Vector3(.0,8.013,-29.38)
	_cyl(pole,pole+Vector3.UP*6.94,.183,WHITE,6,.109)
	_box(pole+Vector3.UP*5.27,Vector3(3.13,.181,.189),ZINC)
	_box(pole+Vector3.UP*7.02,Vector3(.283,.317,.31),FIRE,.54,.85)
	for j in [-1.,1.]:
		_stick(pole+Vector3(j*1.822,.0,.541),pole+Vector3.UP*4.216,.078,.084,STEEL)
		_box(Vector3(j*6.185,8.84,.457),Vector3(.074,.09,45.06),ZINC,.52)
		_box(Vector3(j*6.188,18.819,23.981),Vector3(.083,.684,7.506),GLASS,.43)
		_box(Vector3(j*6.169,19.569,26.869),Vector3(.279,.311,.317),FIRE if j<0. else GREEN,.33,.967)
		for i in 4:
			_box(Vector3(j*6.267,18.811,21.226+1.917*i),Vector3(.093,1.054,.117),WHITE)
			if i==1 or i==id:_face(Vector3(j*6.274,18.852,22.191+1.917*i),Z*1.65,Y*.691,GLOW,.37,.62)
		for i in 3:
			var h:=10.681+2.308*i
			_box(Vector3(j*4.711,h,23.961),Vector3(.219,.169,8.819),METAL)
			_box(Vector3(j*4.669,h+.529,22.311),Vector3(.187,.696,1.781),GLASS,.63)
			_box(Vector3(j*4.658,h+.546,24.701),Vector3(.18,.679,1.783),GLASS,.71)
		var hatch:=Vector3(j*1.693,3.424,34.22)
		_box(hatch,Vector3(1.432,.601,.16),INK)
		_box(hatch+Vector3.UP*.663,Vector3(1.652,.093,.123),RUST)
		var ring:=Vector3(j*4.58,8.379,34.13)
		_box(ring,Vector3(.143,.847,.139),WHITE)
		_box(ring+Vector3.UP*.372,Vector3(.254,.287,.244),AMBER,.17,.971)
		_print(Vector3(j*6.29,5.51,17.727),-Z*j,Y,pennant,1.902)
		# Deck edge scuppers and doubler plates survive the lowest LOD.
		for n in 9:
			var drain:=Vector3(j*6.259,7.183,-20.478+5.154*n)
			_face(drain,Z*1.479,Y*.436,INK)
			_face(drain+Y*.291,Z*1.803,Y*.108,METAL)
			_bleed(drain-Y*.193,-Z*j,.681,1.921+.731*cos(n*2.143),paint)
			if n%2==1:
				_face(drain+Y*1.208,Z*.077,Y*.912,ZINC)
				_face(drain-Y*2.96-Z*1.991,Z*.097,Y*5.889,paint.darkened(.37))
		var plate:=Vector3(6.256*j,4.637,-10.991)
		_patch(plate,-Z*j,4.312,2.217,paint.lightened(.137))
		_sails(plate+X*j*.047,-Z*j,1.649,ZINC)
		_louvre(Vector3(6.25*j,5.412,10.715),-Z*j,3.165,1.476,METAL,4)
		_face(Vector3(j*6.262,2.3,.0),Z*43.783,Y*.108,METAL)
		for i in range(-2,3):
			var step:=Vector3(j*6.241,1.627+i*1.134,-19.922)
			_face(step,Z*.81,Y*.117,WHITE)
			_face(step+Y*.511,Z*.361,Y*.092,WHITE)
		if detail:
			# Recessed fairleads along the gunwale, paired ladders and the
			# recovery tender in a pair of davits above the weather deck.
			for i in 13:
				var z:=float(i)*3.685-21.71
				_box(Vector3(j*6.181,8.387,z),Vector3(.073,.881,.068),ZINC)
			for a in [-1.,1.]:
				_box(Vector3(j*6.353,4.478,-2.44+a*.635),Vector3(.125,9.087,.133),ZINC)
			for i in 12:
				_box(Vector3(j*6.354,.352+i*.718,-2.44),Vector3(.096,.104,1.381),METAL)
			# One sealed lifeboat, window band and painted cross on each side.
			var tender:=Vector3(j*5.26,11.924,24.282)
			_cyl(tender+Vector3.BACK*1.674,tender+Vector3.FORWARD*1.519,.798,FIRE,9,.84)
			for end in [-1.,1.]:
				_cyl(tender+Vector3.BACK*end*1.517,tender+Vector3.BACK*end*2.383,.837,FIRE,9,.277)
				var davit:=tender+Vector3(0.,.0,end*1.291)
				_stick(davit+Vector3(-.576*j,-1.352,.0),davit+Vector3(1.15*j,.864,.0),.117,.181,ZINC)
				_stick(davit+Vector3(-.576*j,.864,.0),davit+Vector3(1.15*j,.864,.0),.172,.193,WHITE)
			_box(tender+Vector3(j*.42,.584,.0),Vector3(.341,.339,1.846),GLASS,.89)
			var med:=tender+Vector3(j*.841,.081,.0)
			_box(med,Vector3(.101,.16,.692),WHITE)
			_box(med,Vector3(.101,.692,.16),WHITE)
	_box(Vector3(.0,8.736,34.16),Vector3(9.134,.103,.098),ZINC)
	_box(Vector3(.0,15.767,27.811),Vector3(9.367,.544,.187),STEEL)
	_box(Vector3(.0,18.848,27.991),Vector3(11.962,.821,.157),GLASS,.81)
	for i in 8:
		_box(Vector3(i*1.61-5.633,18.844,28.084),Vector3(.147,1.13,.157),WHITE)
		if i==id or i==4:_face(Vector3(i*1.61-4.824,18.853,28.107),X*1.425,Y*.743,GLOW,.38,.71)
	for i in 3:
		var p:=Vector3(-5.33,8.455,-.518+i*5.039)
		_box(p,Vector3(.414,1.319,.631),SLATE)
		_box(p+Vector3.UP*.629,Vector3(.518,.329,.717),GLOW,.28,.94)
	return _out()

func turbine()->ArrayMesh:
	_cyl(Vector3.DOWN,Vector3.UP*25.7,1.169,WHITE,7,.632)
	_cyl(Vector3(.0,25.78,-2.3),Vector3(.0,25.78,1.2),1.033,CRETE,8,1.36)
	_cyl(Vector3(.0,25.78,1.2),Vector3(.0,25.78,2.542),1.36,WHITE,8,.632)
	_box(Vector3(.0,27.074,.0),Vector3(.341,.286,.433),FIRE,.43,.83)
	return _out()

func rotor()->ArrayMesh:
	for i in 3:
		var dir:=Vector3.UP.rotated(Vector3.BACK,TAU*i/3.)
		var wing:=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/3.)
		_cyl(dir*.673,dir*3.33,.423,WHITE,6,.554)
		var p:=dir*3.3
		var tip:=dir*14.628
		_quad(p+wing*.987,p-wing*.591,tip-wing*.676,tip-wing*.167,WHITE,.48)
		_quad(tip-wing*.167,tip-wing*.676,tip-wing*.721+dir*1.389,tip-wing*.326+dir*1.313,RED,.41)
	return _out()

func viaduct()->ArrayMesh:
	for j in [-1.,1.]:
		var pier:=Vector3(j*16.911,.0,.0)
		_box(pier+Vector3.UP*4.051,Vector3(2.639,15.171,3.433),CRETE,4.)
		_box(pier+Vector3.UP*2.638,Vector3(2.753,.693,3.657),GOLD)
		_box(pier+Vector3.UP*1.267,Vector3(3.206,1.997,3.768),INK)
		for n in [1.,-1.]:
			_stick(pier+Vector3.UP*7.,pier+Vector3(3.16*n,10.766,.0),2.737,1.637,CRETE)
			var anchor:=pier+Vector3(n*.839,4.646,1.82)
			_box(anchor,Vector3(.71,1.735,.308),BLACK)
			_box(anchor+Vector3.BACK*.18,Vector3(.215,1.374,.161),AMBER,.24,.96)
	_box(Vector3(0.,11.169,.0),Vector3(147.,1.157,5.122),BUNKER,4.)
	for side in [-1.,1.]:
		_box(Vector3(.0,11.467,side*2.482),Vector3(147.,1.632,.276),CRETE,4.)
		_box(Vector3(.0,10.729,side*2.561),Vector3(147.,.272,.33),SLATE)
		_box(Vector3(.0,12.862,side*2.489),Vector3(147.,.119,.141),SLATE)
		for j in range(-10,11):
			_box(Vector3(j*4.,12.553,side*2.489),Vector3(.099,.722,.087),SLATE)
			if j%3==0:
				_box(Vector3(j*4.,11.277,side*2.685),Vector3(1.527,.447,.126),INK)
				_box(Vector3(j*4.,11.277,side*2.774),Vector3(1.37,.199,.073),GLOW,.52,.88)
	_box(Vector3(.0,10.701,.761),Vector3(146.,.301,.32),RUST,.56)
	return _out()

func convoy()->ArrayMesh:
	# A freight shuttle traverses the approach viaduct as the boat passes.
	for i in 5:
		var a:=Vector3(i*10.071-19.61,.0,.0)
		_box(a+Vector3.UP*1.17,Vector3(9.93,1.217,3.137),STEEL,.48)
		_box(a+Vector3.UP*.823,Vector3(9.77,.159,3.216),GOLD)
		_box(a+Vector3.UP*.45,Vector3(8.25,.844,2.776),INK)
		if not i:
			_box(a+Vector3.UP*2.992,Vector3(9.419,2.829,3.241),RUST,.67)
			_box(a+Vector3.UP*3.284,Vector3(9.546,1.016,3.264),GLASS,.73)
			_box(a+Vector3.UP*4.593,Vector3(9.97,.305,3.369),WHITE)
			for z in [-1.,1.]:
				var q:=a+Vector3(-4.837,2.039,z*1.147)
				_box(q,Vector3(.24,.339,.606),GLOW,.31,1.)
		else:
			_box(a+Vector3.UP*2.891,Vector3(8.809,2.711,3.034),PADS[(i*5)%7],2.37)
			_box(a+Vector3(2.341,2.91,1.57),Vector3(2.41,.291,.129),WHITE,.33)
	return _out()

func watchtower()->ArrayMesh:
	_cyl(Vector3.ZERO,Vector3.UP*12.82,2.459,CRETE,8,1.783)
	_cyl(Vector3.UP*8.93,Vector3.UP*10.83,2.062,RED,8,1.97)
	_cyl(Vector3.UP*11.61,Vector3.UP*13.06,1.93,STEEL,8,3.894)
	_cyl(Vector3.UP*13.06,Vector3.UP*13.53,3.894,WHITE,8,3.894)
	_cyl(Vector3.UP*13.53,Vector3.UP*15.99,3.179,GLASS,8,3.797,.92,.18)
	_cyl(Vector3.UP*15.99,Vector3.UP*16.269,3.993,INK,8)
	_cyl(Vector3.UP*16.269,Vector3.UP*17.434,2.774,WHITE,8,1.991)
	for i in 8:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,float(i)*TAU*.125)
		_stick(Vector3.UP*13.23+dir*3.172,Vector3.UP*16.117+dir*3.818,.117,.15,WHITE)
		_box(Vector3.UP*16.147+dir*3.924,Vector3(.241,.147,.239),GLOW,.37,.87)
	_cyl(Vector3.UP*16.8,Vector3.UP*19.703,.103,STEEL,7)
	_cyl(Vector3.UP*19.55,Vector3.UP*19.868,.143,FIRE,6,-1.,.65,1.)
	return _out()

func aerial()->ArrayMesh:
	_box(Vector3.ZERO,Vector3(4.672,.611,.669),ZINC,.8)
	_box(Vector3.BACK*.434,Vector3(4.231,.47,.324),SLATE)
	return _out()

func portal()->ArrayMesh:
	# A fixed headhouse receives the lifting barrier behind the 04 fascia.
	var wall:=43.
	for t in [-1.,1.]:
		var p:=Vector3(13.*t,7.011,.0)
		_box(p+Vector3(wall*t*.5,.0,.0),Vector3(wall,25.,4.39),BUNKER,4.)
		_box(p+Vector3(.613*t,.0,2.312),Vector3(1.348,23.,1.827),CRETE,4.)
		_box(p+Vector3(.603*t,3.,3.232),Vector3(1.445,5.,.159),RUST)
		_box(p+Vector3(.614*t,1.375,3.317),Vector3(1.39,.664,.096),WHITE)
		_box(p+Vector3(.614*t,4.756,3.317),Vector3(1.39,.664,.096),WHITE)
		for i in 5:
			_box(Vector3(t*13.817,1.932+3.216*i,3.346),Vector3(.432,1.65,.234),AMBER,.34,.96)
		_box(p+Vector3(9.517*t,13.475,.0),Vector3(7.661,2.319,5.678),CRETE,2.11)
		_box(p+Vector3(9.517*t,14.376,.0),Vector3(7.821,1.036,5.711),GLASS,.85)
		_box(p+Vector3(9.517*t,15.11,.0),Vector3(8.213,.51,6.223),INK)
	_box(Vector3(.0,17.549,.0),Vector3(32.,6.328,4.663),CRETE,4.)
	_box(Vector3(.0,21.46,-.731),Vector3(28.812,3.972,5.123),PETROL,6.38)
	_box(Vector3(.0,23.578,-.717),Vector3(29.344,.578,5.57),INK)
	for s:float in [-1.,1.]:
		var q:=Vector3(s*13.001,22.776,.0)
		_box(q,Vector3(4.813,4.337,6.722),BUNKER,4.)
		_box(q+Y*2.174,Vector3(5.163,.414,7.171),RUST)
		_box(q+Y*2.737,Vector3(.414,.838,.415),FIRE,.371,.93)
		_louvre(q+Z*3.417,X,3.558,2.239,TAR,5)
		for k in 3:
			_box(Vector3(s*(1.718+3.489*k),21.922,1.915),Vector3(3.314,1.639,.161),GLASS,3.217)
	_box(Vector3(.0,16.74,2.581),Vector3(24.627,4.513,.55),SLATE,5.)
	_box(Vector3(.0,16.74,2.859),Vector3(8.671,4.251,.131),TAR)
	_patch(Vector3(.0,16.74,2.954),X,8.43,4.042,SLATE)
	_print(Vector3(0.,16.774,3.017),X,Y,"04",2.637,GLOW)
	for j in [-1.,1.]:
		var gallery:=Vector3(21.927*j,14.261,2.219)
		_box(gallery,Vector3(9.344,4.463,2.246),STEEL)
		_box(gallery+Y*.663,Vector3(9.423,1.701,2.306),GLASS,3.24)
		_box(gallery+Y*2.216,Vector3(9.812,.49,3.033),INK)
		_box(gallery-Y*1.991,Vector3(10.08,.421,3.318),RUST)
		for n in range(-2,3):_box(gallery+Vector3(2.19*n,.626,1.174),Vector3(.144,1.823,.213),METAL)
		_box(gallery+Vector3(.0,-1.992,1.735),Vector3(7.11,.197,.178),GLINT,.42,.92)
		var relief:=Vector3(8.193*j,16.743,2.891)
		_box(relief,Vector3(7.243,3.577,.158),STEEL)
		_louvre(relief+Vector3(.882*j,.247,.108),X,4.842,2.383,METAL,5)
		# Worn fixed guide arrows point to the open water between the piers.
		for s in [-1.,1.]:
			_face(relief+Vector3(-2.502*j,.297+.497*s,.121),X*.596,Y*.997+X*.536*s*j,GOLD)
		_bleed(Vector3(12.571*j,19.176,2.364),X,.683,4.567,CRETE)
		_slack(Vector3(14.949*j,12.294,3.589),Vector3(20.924*j,12.281,3.593),1.819,.132)
		_slack(Vector3(14.949*j,12.237,3.593),Vector3(20.926*j,12.281,3.603),2.276,.097)
		_box(Vector3(8.243*j,15.41,3.013),Vector3(6.991,.423,.105),SIGNAL,5.41)
		for n in 3:
			var pipe:=Vector3((16.36+.767*n)*j,7.213,2.898)
			_cyl(pipe-Y*5.938,pipe+Y*8.329,.322,RUST if n==1 else STEEL,7)
			for y in [-4.441,3.331]:
				_cyl(pipe+Y*y,pipe+Y*(y+.342),.419,METAL,7)
		_box(Vector3(14.967*j,6.958,2.966),Vector3(.76,18.971,1.386),INK)
		_box(Vector3(14.951*j,9.172,3.712),Vector3(.741,4.679,.141),SIGNAL,5.43)
	_box(Vector3(.0,19.494,2.385),Vector3(35.032,.897,2.877),STEEL)
	_box(Vector3(.0,19.572,3.881),Vector3(34.839,.419,.179),SIGNAL,5.47)
	for i in range(-3,4):
		var a:=Vector3(i*3.84,14.207,2.658)
		_box(a,Vector3(2.229,.568,.728),INK)
		_box(a+Vector3(.0,-.119,.384),Vector3(2.022,.313,.089),LAMP,.23,.91)
	return _out()

func flood_leaf()->ArrayMesh:
	# The pressure face rises between the portal's two guide slots. The
	# bottom seal is above all visible shots even at its lowest travel.
	_box(Vector3(.0,4.247,-.662),Vector3(26.09,8.321,1.774),PETROL,6.35)
	_box(Vector3(.0,.443,-.493),Vector3(26.14,.901,2.127),RUBBER,.48)
	_box(Vector3(.0,.783,.612),Vector3(26.09,.361,.184),YELLOW_PLATE,5.43)
	for i in range(-5,6):
		var q:=Vector3(i*2.364,4.513,.439)
		_box(q,Vector3(.241,7.542,.492),STEEL,.52)
		_box(q+Z*.291,Vector3(.375,7.529,.136),IRON_FORK,.46)
		if i<5:
			var slope:=1.378 if i%2 else -1.378
			_stick(q-Y*slope,q+Y*slope+X*2.364,.273,.227,TAR)
		if i%2:
			_box(q-Y*3.218,Vector3(1.538,.514,.881),INK)
			_box(q-Y*3.199+Z*.481,Vector3(1.181,.247,.116),GLOW,.26,.92)
	for h in [2.076,6.924]:
		_box(Vector3(0.,h,.782),Vector3(26.,.486,.551),RUST,6.32)
		_box(Vector3(0.,h+.236,.782),Vector3(26.,.133,.672),METAL)
	if _quality>0:
		for s:float in [-1.,1.]:
			_patch(Vector3(9.117*s,4.379,.892),X,4.493,2.617,TAR)
			_sails(Vector3(9.117*s,4.441,.939),X,1.734,WHITE)
			_bleed(Vector3(5.731*s,6.691,.268),X,.614,2.112,PETROL)
	return _out()

func bearings()->ArrayMesh:
	# The trunnion stays on the fixed pier; only the bridge leaf rotates.
	for side in [-1.,1.]:
		var hub:=Vector3(13.33*side,1.973,-3.34)
		_box(hub+Vector3(.809*side,-1.526,.0),Vector3(2.54,2.371,5.539),BUNKER,4.)
		_box(hub+Vector3(.802*side,-.471,.0),Vector3(2.826,.337,5.831),SLATE)
		_box(hub+Vector3(.791*side,-.493,2.927),Vector3(2.761,.293,.051),SIGNAL,5.41)
		# Fender caissons beneath the two bearings. The channel between
		# them remains wider than the pilot's full lateral travel.
		var face:=hub+Z*3.26
		_box(face+Vector3(.33*side,.184,.0),Vector3(1.68,5.86,1.354),BUNKER,4.)
		_box(face+Vector3(.33*side,2.974,0),Vector3(1.83,.356,1.509),PETROL)
		_box(face+Vector3(.349*side,.819,.736),Vector3(1.203,3.373,.17),INK)
		_face(face+Vector3(.337*side,2.054,.836),X*1.103,Y*.613,SIGNAL,5.47)
		_louvre(face+Vector3(.343*side,.558,.838),X,.872,1.678,METAL,5)
		_box(face+Vector3(.335*side,3.336,.613),Vector3(1.364,.521,.431),INK)
		_box(face+Vector3(.335*side,3.336,.849),Vector3(1.011,.274,.081),GLOW,.32,.91)
		_box(face+Vector3(-.558*side,-.955,0),Vector3(.249,2.473,1.079),RUBBER)
		for end in [-1.,1.]:
			var seat:=hub+Vector3(.0,.0,2.279*end)
			_box(seat-Y*.059,Vector3(1.147,1.091,.436),INK)
			_cyl(seat-Z*.229,seat+Z*.259,.519,STEEL,12)
			_cyl(seat+Z*.26,seat+Z*.312,.317,YELLOW_PLATE,10)
			_cyl(seat+Z*.316,seat+Z*.373,.163,SLATE,7)
	return _out()

func _pump(q:Vector3)->void:
	# Isolation valve with a wall-mounted return and inspection cover.
	_box(q-X*.287,Vector3(.136,3.94,3.743),PETROL,6.)
	var hub:=q-X*.443-Y*.187
	_cyl(hub+X*.118,hub-X*.072,1.298,INK,16)
	_cyl(hub-X*.074,hub-X*.137,1.119,STEEL,16)
	_cyl(hub-X*.139,hub-X*.242,.619,TAR,12)
	_cyl(hub-X*.238,hub-X*.517,.137,METAL,8)
	_rim(hub-X*.51,X,.583,.061,ACCENT,12)
	for i in 4:
		var dir:=Y.rotated(X,TAU*i*.25)
		_stick(hub-X*.513,hub-X*.513+.561*dir,.061,.063,ACCENT)
		_box(hub-X*.149+dir*.983,Vector3(.089,.131,.131),ZINC,.67)
	for s in [-1.,1.]:
		var p:=q+Vector3(-.472,.02,s*1.56)
		_cyl(p-Y*1.83,p+Y*1.747,.133,METAL,7)
		_cyl(p+Y*.631,p+Y*.823,.19,RUST,7)

# The return lines are spliced behind brackets and continue through the
# adjoining galleries. Omit the unseen end caps, including on pipe clamps.
func _sleeve(p:Vector3,axis:Vector3,r:float,paint:Color)->void:
	var radial:=X*r
	var dir:=axis.normalized()
	for i in 6:
		var corner:=radial.rotated(dir,TAU/6.)
		_quad(p+radial,p+corner,p+axis+corner,p+axis+radial,paint,.47)
		radial=corner

func _service_wall(k:int,tint:Color)->void:
	# Each gallery has a different feeder connection. It always starts
	# inside the overhead line and terminates behind the machine cabinet.
	var side:=1. if k==1 else -1.
	var run:=Vector3(.273,11.135,3.624*side)
	var elbow:=run-Y*(1.471+.262*k)
	var finish:=elbow-Z*side*2.573
	_sleeve(elbow,Y*(run.y-elbow.y),.216,RUST)
	_sleeve(elbow,finish-elbow,.216,RUST)
	_sleeve(finish-Y*(finish.y-8.719),Y*(finish.y-8.719),.216,RUST)
	_box(elbow,Vector3(.531,.598,.597),IRON_FORK)
	_box(finish,Vector3(.499,.521,.521),STEEL)
	_slack(Vector3(-.532,10.631,-5.197),Vector3(-.532,10.631,5.197),1.13+.491*k,.139)
	if _quality>0:
		_slack(Vector3(-.512,10.459,-5.197),Vector3(-.512,10.459,5.197),1.297-.167*k,.081,SLATE)
	# Salt-stained spill edges, cable boxes and damp expansion joints.
	var junction:=Vector3(.837,5.313,6.865*side)
	_box(junction,Vector3(.747,1.866,1.387),SAGE,6.42)
	_patch(junction-X*.39,Z,1.181,1.696,STEEL)
	_louvre(junction-X*.417-Y*.289,Z,.912,.733,METAL,3)
	_face(junction-X*.421+Y*.537,Z*.59,Y*.129,GOLD)
	_slack(junction-X*.253-Y*.79,junction-X*.37-Y*1.607-Z*.77*side,.783,.069)
	for s in [-1.,1.]:
		var seam:=Vector3(1.114,8.94,6.253*s)
		_face(seam,Z*.159,Y*11.761,tint.darkened(.54))
		_face(seam+Z*.104,Z*.051,Y*11.761,tint.lightened(.18))
		_bleed(Vector3(1.114,6.073,2.978*s),Z,.614,1.764+.79*s,tint)
		_bleed(Vector3(-.23,2.642,4.226*s),Z,.62,1.81+.416*s,BUNKER)
		var brace:=Vector3(-1.058,9.747,5.373*s)
		_patch(brace,Z,1.322,1.026,SLATE)
		_sleeve(Vector3(.153,11.116,2.925*s),Z*.3,.56,METAL)
		# A triangulated bearing under the projecting pavement.
		_face(Vector3(-.276,2.24,3.969*s),Z*.189,Y*.934+X*.437,STEEL)

func bore(k:int,detail:bool)->ArrayMesh:
	# Each service gallery faces inward. Cool sensor cabinets, rust-red
	# conduit and a shutter station alternate along the watercourse.
	var tint:Color=[BUNKER,CRETE,TAR][k]
	_box(Vector3(2.527,8.841,.0),Vector3(2.75,22.133,18.036),tint,4.)
	_box(Vector3(1.144,1.181,.0),Vector3(2.63,3.31,17.49),BUNKER,4.)
	_box(Vector3(1.111,2.821,.0),Vector3(3.091,.268,18.064),CRETE)
	var band:Color=[RUST,Color("496969"),Color("72513e")][k]
	_box(Vector3(1.144,6.838,.0),Vector3(.166,1.537,17.558),band,6.49)
	_face(Vector3(1.037,6.137,.0),Z*17.054,Y*.117,ZINC)
	for i in 2:
		var p:=Vector3(.153+.643*i,11.116+i*1.28,-8.696)
		_sleeve(p,Z*17.392,.443,SAGE if i==0 else RUST)
	for s in [-1.,1.]:
		var strip:=Vector3(-.461,5.644,5.373*s)
		_box(strip,Vector3(1.116,18.536,1.447),TAR,4.)
		_box(strip-X*.62,Vector3(.311,10.728,.447),INK,.37)
		_box(strip+Vector3(-.797,-.935,0.),Vector3(.094,4.634 if k!=2 else 3.669,.116),AMBER if k==1 else GLINT,.61,.79)
		_box(strip+Vector3(-.797,-3.963,.0),Vector3(.152,.531,.214),AMBER,.44,.83)
		_box(strip+Vector3(-.644,3.141,.0),Vector3(.368,.639,1.436),SIGNAL,5.48)
		_stick(strip+Y*5.01,strip+Vector3(-2.486,8.93,.0),.74,.596,STEEL)
		if detail:
			_box(strip+Vector3(-.616,-4.328,.0),Vector3(.342,.152,1.403),ZINC,.72)
			_box(strip+Vector3(-.68,-4.677,.0),Vector3(.258,.519,1.375),RUBBER)
			_box(strip+Y*4.981+X*.521,Vector3(1.83,.377,2.026),STEEL)
	var q:=Vector3(.711,5.212,.0)
	_box(q,Vector3(.447,4.521,4.182),INK if k==1 else SLATE,5. if k==0 else 4.)
	_box(q+Vector3(-.182,2.394,.0),Vector3(1.33,.241,4.371),METAL)
	_box(q+Vector3(-.373,2.186,.0),Vector3(.527,.117,2.719),AMBER,.34,.92)
	var header:=q+Vector3(-.134,3.241,.0)
	_box(header,Vector3(.357,1.298,5.19),STEEL,6.45)
	if k==0:
		_louvre(header-X*.211,Z,4.873,.971,IRON_FORK,3)
	elif k==1:
		_face(header-X*.221,Z*4.659,Y*.797,GLASS,3.22)
	else:
		_print(header-X*.218,Z,Y,"P4",.727)
		for s in [-1.,1.]:_louvre(header+Vector3(-.222,.0,1.711*s),Z,1.132,.87,METAL,3)
	_face(Vector3(-.446,2.664,.0),Z*9.169,Y*.243,SIGNAL,5.43)
	if k==1:
		_box(q-X*.228+Y*.326,Vector3(.227,1.493,3.73),GLASS,3.22)
		_box(q-X*.212-Y*.692,Vector3(.326,.561,3.727),TEAL)
		for j in range(-1,2):_box(q+Vector3(-.346,.337,1.026*j),Vector3(.136,1.53,.079),METAL)
		_face(q-X*.392-Y*.729,Z*3.226,Y*.118,GLINT,.53,.67)
	elif k==2:
		if detail and _quality>0:_pump(q)
		else:
			var hub:=q-X*.411
			_cyl(q-X*.181,hub,1.231,STEEL,10)
			# A flat handwheel keeps the pump readable on integrated GPUs.
			for i in 10:
				var a:=Y.rotated(X,i*TAU*.1)
				var b:=Y.rotated(X,(i+1)*TAU*.1)
				var axle:=hub-X*.065
				_quad(axle+a*.517,axle+b*.517,axle+b*.69,axle+a*.69,ACCENT)
				if i%2==0:_face(hub-X*.035+a*.976,Z*.143,Y*.143,METAL)
			_face(hub-X*.072,Z*.092,Y*1.102,ACCENT)
			_face(hub-X*.076,Z*1.102,Y*.092,ACCENT)
	if not detail:return _out()
	_service_wall(k,tint)
	for i in range(-3,4):
		_face(Vector3(-.211,3.502,i*2.425),Z*.095,Y*1.091,ZINC)
	_box(Vector3(-.211,4.07,.0),Vector3(.082,.071,17.236),GOLD)
	_box(Vector3(-.211,3.471,.0),Vector3(.061,.062,17.236),STEEL)
	for s in [-1.,1.]:
		var p:=q+Vector3(.0,-.124,1.884*s)
		_box(p,Vector3(.746,4.106,.264),INK)
		_face(p+Vector3(-.388,.0,.0),Z*.148,Y*3.298,GOLD)
		var pipe:=q+Vector3(.0,.0,3.63*s)
		_sleeve(pipe-Y*2.224,Y*8.334,.214,STEEL if k!=2 else RUST)
		for i in 3:_sleeve(pipe+Y*i*1.391,Y*.174,.29,ZINC)
		for j in 2:
			var foot:=Vector3(-.377,1.517,s*(1.774+j*1.238))
			_box(foot,Vector3(.476,2.093,.548),INK)
			_face(foot-X*.249+Y*.641,Z*.363,Y*.114,METAL)
	if k==0:
		_louvre(Vector3(-.218,1.469,.0),Z,2.338,1.307,STEEL,5)
		_face(q-X*.249-Y*.611,Z*3.341,Y*.277,RUST)
		_box(q+Vector3(-.39,-.397,-2.676),Vector3(.472,2.368,.838),RED)
		_box(q+Vector3(-.651,-.268,-2.676),Vector3(.08,1.127,.699),INK)
		_face(q+Vector3(-.705,-.071,-2.676),Z*.466,Y*.119,GLOW,.4,.86)
	elif k==1:
		for j in 2:
			_box(Vector3(-.383,1.432,(j-.5)*.792),Vector3(.113,2.796,.09),SIGNAL)
		for j in 8:
			_box(Vector3(-.419,.161+.337*j,.0),Vector3(.071,.078,.827),ZINC)
	else:
		_box(Vector3(-.191,1.362,.0),Vector3(.163,1.388,2.137),BLACK)
		for j in range(-4,5):
			_face(Vector3(-.303,1.369,.223*j),Z*.087,Y*1.294,METAL)
	return _out()

func roof(k:int)->ArrayMesh:
	_box(Vector3(0.,17.67,.0),Vector3(32.884,1.528,18.749),SLATE,4.)
	# The crossing feeder cables alternate with a belt of fresh-air
	# registers and a paired waste-water return between the roof beams.
	if k==0:
		_face(Vector3(.0,16.864,.0),X*4.873,Z*8.117,INK)
		for i in range(-2,3):
			_face(Vector3(.0,16.654,i*1.496),X*4.671,Z*.916+Y*.352,IRON_FORK,.41)
	elif k==1:
		var anchor:=Vector3(-11.421,15.972,5.179)
		_slack(anchor,anchor+X*22.842,2.716,.179)
		_slack(anchor-Z*.342,anchor-Z*.342+X*22.842,2.183,.122,SLATE)
		_face(Vector3(.0,14.621,5.201),X*.131,Y*2.721,INK)
	else:
		for i in 2:
			var pipe:=Vector3(-1.241+i*1.022,16.418,-5.39)
			_sleeve(pipe,Z*10.78,.407,COPPER if i else IRON_FORK)
			_sleeve(pipe+Z*5.236,Z*.314,.494,STEEL)
	for s in [-1.,1.]:
		_box(Vector3(.0,16.2,s*5.366),Vector3(29.781,1.33,.93),INK)
		var p:=Vector3(5.476*s,16.83,.0)
		_box(p,Vector3(2.152,.619,17.553),BUNKER)
		_box(p+Vector3.DOWN*.51,Vector3(.426,.374,8.197),GLINT if k!=1 else AMBER,.38,.81)
		if k==0:_box(p+Vector3(.0,-.741,4.713),Vector3(1.739,.611,3.214),INK)
		_box(Vector3(.0,15.612,s*5.344),Vector3(28.878,.221,1.212),STEEL)
		_box(Vector3(s*11.572,16.473,.0),Vector3(1.24,.63,17.152),TAR)
		if k==1:
			_box(Vector3(s*10.986,16.046,.0),Vector3(.123,.234,16.482),SIGNAL)
			_box(Vector3(s*11.672,16.038,.0),Vector3(.273,.229,8.398),GLINT,.43,.82)
	return _out()

func _berth_house()->void:
	# Lit control booth, local hand rail and the door to the maintenance
	# walk. Glass is recessed between the pilasters.
	var p:=Vector3(9.563,2.036,5.221)
	_box(p+Y*2.14,Vector3(5.551,4.28,4.407),PETROL,5.937)
	_box(p+Y*4.211,Vector3(6.04,.406,4.927),SLATE)
	_box(p+Y*1.884,Vector3(5.661,.128,4.573),WHITE)
	_box(p+Y*.184,Vector3(5.683,.374,4.661),INK)
	_box(p+Vector3(.0,2.79,2.238),Vector3(5.406,1.694,.168),BLACK)
	for i in 4:
		var w:=p+Vector3((i-1.5)*1.283,2.782,2.357)
		_face(w,X*1.172,Y*1.396,GLASS,.871)
		_face(w+Y*.363+Z*.018,X*1.16,Y*.529,Color("ffcb78") if i==0 else GLINT,.51,.539)
		if i==2:
			_box(w+Vector3(.164,-.35,.052),Vector3(.712,.507,.118),INK)
			_face(w+Vector3(.164,-.35,.117),X*.581,Y*.374,PETROL,.71,.37)
	var fan:=p+Vector3(.736,1.016,2.236)
	_box(fan,Vector3(2.618,1.172,.217),METAL)
	_louvre(fan+Z*.128,X,2.429,.993,STEEL,5)
	var fuse:=p+Vector3(-1.496,1.031,2.263)
	_box(fuse,Vector3(1.258,1.283,.278),SLATE)
	_patch(fuse+Z*.166,X,1.153,1.164,SAGE)
	_face(fuse+Z*.189,X*.293+Y*.293,Y*.293-X*.293,GOLD)
	_face(fuse+Z*.211,X*.07,Y*.244-X*.066,INK)
	_slack(fuse+Z*.122-Y*.596,fan+Z*.071-Y*.554,.319,.069)
	# Window lintel, wiper arm, an exposed downpipe and seam on the roof.
	_box(p+Vector3(.0,3.724,2.378),Vector3(5.393,.124,.519),TAR)
	_stick(p+Vector3(-1.216,2.112,2.429),p+Vector3(-.433,2.863,2.429),.053,.049,INK)
	_stick(p+Vector3(-.433,2.269,2.461),p+Vector3(-.433,3.391,2.461),.047,.059,INK)
	_sleeve(p+Vector3(2.402,.0,2.316),Y*4.027,.104,COPPER)
	_face(p+Vector3(.0,4.294,2.486),X*5.94,Y*.069,METAL)
	_box(p+Vector3(-2.796,1.531,.0),Vector3(.206,2.839,1.603),STEEL)
	_box(p+Vector3(-2.914,1.862,.0),Vector3(.116,.696,1.071),GLINT,.79,.48)
	for s in [-1.,1.]:
		var edge:=p+Vector3(s*2.711,2.19,2.183)
		_box(edge,Vector3(.244,4.211,.326),METAL)
		_box(edge+Y*1.746+Z*.213,Vector3(.579,.148,.196),GLOW,.44,.92)
	_box(p+Vector3(.0,4.866,.0),Vector3(3.359,1.031,2.117),STEEL,2.34)
	_cyl(p+Vector3(1.541,4.373,-.292),p+Vector3(1.541,6.907,-.292),.063,ZINC)
	_box(p+Vector3(1.541,6.917,-.292),Vector3(.172,.263,.157),FIRE,.43,.97)

func shutter()->ArrayMesh:
	# Independent leaf travels behind the fixed fascia. All dimensions
	# are measured from the 2.036 m quay, including the bottom gasket.
	_box(Vector3(0.,3.62,2.111),Vector3(12.216,7.251,.328),IRON_FORK,5.)
	_box(Vector3(.0,3.532,2.282),Vector3(12.226,.437,.074),PETROL)
	_box(Vector3(.0,-.537,2.108),Vector3(3.439,1.116,.317),IRON_FORK,5.)
	_box(Vector3(.0,-1.048,2.149),Vector3(3.44,.139,.32),RUBBER,.51)
	_box(Vector3(.0,.234,2.29),Vector3(12.221,.471,.119),RUBBER,.51)
	_face(Vector3(.0,.517,2.31),X*12.112,Y*.184,SIGNAL,5.41)
	for s:float in [-1.,1.]:
		var pane:=Vector3(s*3.644,1.971,2.302)
		_patch(pane,X,2.427,.866,PETROL)
		_face(pane+Z*.038,X*2.163,Y*.559,INK)
		_face(pane+Z*.057,X*1.877,Y*.378,GLASS,3.23)
		_face(pane+Z*.073,X*.099,Y*.472,STEEL)
		_box(Vector3(5.71*s,3.62,2.31),Vector3(.117,7.214,.142),STEEL)
	return _out()

func gangplank()->ArrayMesh:
	# Roller-mounted nose, matching the narrow boarding plate at the
	# start of the landing walk. It slides across the last metre of water.
	_box(Vector3(.0,.0,.61),Vector3(1.044,.079,1.247),STEEL,6.45)
	for s:float in [-1.,1.]:
		_box(Vector3(.498*s,.063,.61),Vector3(.049,.059,1.267),SIGNAL)
	for k in 6:
		_box(Vector3(.0,.048,.054+.211*k),Vector3(.94,.017,.061),RUBBER)
	_box(Vector3(.0,-.084,1.183),Vector3(1.039,.156,.123),RUBBER)
	return _out()

func _access()->void:
	# The landing scene starts on this low, level pontoon. Both segments
	# keep 3.44 m clear all the way to the inner roller shutter.
	var floor_m:=.93
	_box(Vector3(0.,.154,6.723),Vector3(3.44,1.316,13.446),TAR,4.)
	_box(Vector3(0.,floor_m-.061,6.729),Vector3(3.44,.122,13.458),METAL,.56)
	_box(Vector3(0.,.473,13.532),Vector3(3.43,.739,.171),RUBBER,.51)
	_face(Vector3(.0,.673,13.637),X*3.422,Y*.256,SIGNAL,5.41)
	_box(Vector3(0.,4.838,-.241),Vector3(12.311,8.88,.86),BUNKER,4.)
	_box(Vector3(0.,2.731,.371),Vector3(3.44,3.602,.362),PETROL,5.)
	_box(Vector3(0.,4.712,.675),Vector3(4.39,.439,.932),TAR,6.35)
	_box(Vector3(0.,4.691,1.162),Vector3(3.315,.211,.131),Color("ffdf9c"),.334,.92)
	_box(Vector3(0.,5.835,.459),Vector3(4.329,1.334,.336),PETROL,6.31)
	_louvre(Vector3(0.,5.835,.666),X,3.744,.948,IRON_FORK,4)
	_box(Vector3(0.,1.074,.592),Vector3(3.444,.279,.129),YELLOW_PLATE,5.42)
	_box(Vector3(.0,3.952,.599),Vector3(3.428,.137,.129),PETROL,.45)
	_box(Vector3(0.,7.842,.396),Vector3(11.828,1.318,.413),RUST,6.312)
	for s:float in [-1.,1.]:
		_box(Vector3(s*1.867,2.711,.507),Vector3(.294,3.738,.397),INK)
		_box(Vector3(s*1.867,2.711,.736),Vector3(.158,3.273,.111),LAMP,.37,.886)
		_cyl(Vector3(s*1.31,.927,12.826),Vector3(s*1.31,1.302,12.826),.123,INK,7)
		_cyl(Vector3(s*1.31,1.302,12.826),Vector3(s*1.31,1.412,12.826),.18,RED,7)
		for i in 2:
			var arrow:=Vector3(.0,floor_m+.02,4.126+i*4.127)
			_face(arrow+X*s*.243,X*s*.498+Z*.287,Z*.149,LAMP,.31,.612)
		_louvre(Vector3(s*3.86,4.512,.272),X,2.684,3.901,TAR,9)
		_face(Vector3(s*1.504,floor_m+.016,6.832),X*.114,Z*12.431,SIGNAL)
		_box(Vector3(s*1.883,2.174,8.291),Vector3(.137,.276,10.246),RUBBER)
		_face(Vector3(s*1.797,2.175,8.291),Z*10.234,Y*.226,SIGNAL,5.4)
		_box(Vector3(s*2.029,3.074,8.128),Vector3(.114,.112,10.154),SIGNAL)
		for j in 5:
			var q:=Vector3(2.029*s,2.559,3.12+j*2.492)
			_box(q,Vector3(.123,1.134,.122),STEEL)
			_face(q-X*s*.341-Y*.891,Z*.709,Y*.158,GLOW,.46,.81)
	for i in 3:
		var seam:=Vector3(.0,floor_m+.019,1.768+4.103*i)
		_face(seam,X*3.346,Z*.149,INK)
		for k in range(-9,10):_face(seam+X*k*.176+Y*.011,X*.083,Z*.124,ZINC)

func dock()->ArrayMesh:
	for s:float in [-1.,1.]:
		_box(Vector3(12.116*s,8.141,.0),Vector3(12.211,18.83,3.641),BUNKER,4.)
		_box(Vector3(8.36*s,.694,6.613),Vector3(13.28,2.313,13.226),BUNKER,4.)
		_box(Vector3(8.61*s,1.861,6.743),Vector3(13.78,.35,13.512),CRETE,4.)
		_box(Vector3(8.61*s,1.634,13.438),Vector3(13.78,.52,.325),GOLD,5.41)
	_box(Vector3(0.,13.432,.0),Vector3(12.183,8.366,3.641),BUNKER,4.)
	_access()
	_box(Vector3(.0,13.348,2.583),Vector3(13.478,8.227,.256),TAR,6.45)
	_box(Vector3(.0,9.512,3.047),Vector3(13.367,.521,1.341),INK)
	_box(Vector3(.0,9.522,3.768),Vector3(13.421,.349,.167),YELLOW_PLATE,5.43)
	_box(Vector3(.0,9.162,3.351),Vector3(5.433,.207,.411),GLOW,.26,.94)
	var plate:=Vector3(.0,11.138,2.84)
	_box(plate,Vector3(12.918,2.69,.418),PETROL,6.36)
	_patch(plate+Z*.228,X,9.716,2.439,TAR)
	_print(plate+Vector3(-2.827,.037,.274),X,Y,"04",1.741,GLOW)
	_box(plate+Vector3(-1.024,.01,.267),Vector3(.093,1.947,.054),GOLD)
	_sails(plate+Vector3(.427,.016,.266),X,1.396,ZINC)
	_louvre(plate+Vector3(2.936,.016,.267),X,2.379,1.712,IRON_FORK,6)
	_box(Vector3(.0,12.753,2.778),Vector3(13.691,.548,2.442),STEEL)
	_berth_house()
	_boxcar(Vector3(-9.312,3.304,5.631),0,true,6.12)
	_boxcar(Vector3(-11.909,3.304,5.263),2,true)
	_pallet(Vector3(-7.383,2.037,8.311),1.297,SAGE)
	_pallet(Vector3(-8.816,2.037,9.931),.859,COPPER)
	for i in range(-7,8):
		if i==0:continue
		var q:=Vector3(i*1.999,.934,13.71)
		_box(q,Vector3(.378,1.85,.337),INK,.47)
		_face(q+Z*.181+Y*.661,X*.279,Y*.281,SLATE)
		_face(q+Z*.198+Y*.661,X*.127,Y*.121,METAL)
		if i%3==0:
			_bleed(q+Vector3(.531,.433,-.456),X,.39,.97+.271*cos(i),BUNKER)
		if i%2==0:
			var joint:=q+Vector3(1.032,-.561,-.458)
			_face(joint,X*.073,Y*2.004,TAR)
		if i%2:
			_rim(q+Z*.29,Z,.493,.135,RUBBER,12)
			for x in [-1.,1.]:
				_stick(q+Vector3(x*.219,.393,.289),q+Vector3(x*.35,1.044,-.064),.053,.061,METAL)
		else:
			var a:=q+Vector3(0.,1.343,-1.272)
			_sleeve(a,Y*.438,.161,STEEL)
			_cyl(a+Y*.409,a+Y*.536,.23,GOLD,6,-1.,.41)
	for s:float in [-1.,1.]:
		var a:=Vector3(s*6.634,6.778,2.629)
		_box(a+Z*.036,Vector3(1.26,10.341,1.491),PETROL,6.43)
		_box(a+Z*.836,Vector3(.396,9.581,.221),INK)
		_slack(Vector3(s*6.392,10.855,3.014),Vector3(s*14.727,10.925,3.088),2.512,.092)
		_box(a,Vector3(.327,9.73,.561),ZINC)
		_box(a+Z*.994,Vector3(.222,9.382,.134),AMBER,.51,.98)
		_box(a+Vector3(-.481*s,.0,.789),Vector3(.263,9.499,.354),STEEL)
		for n in 5:
			_box(a+Vector3(-.481*s,n*1.977-4.,.899),Vector3(.741,.364,.551),INK)
			_box(a+Vector3(-.481*s,n*1.977-4.,1.186),Vector3(.341,.161,.071),METAL)
		_box(Vector3(8.112*s,2.091,12.871),Vector3(2.,.252,.531),STEEL)
		_box(Vector3(8.112*s,2.225,12.871),Vector3(1.761,.106,.576),GLOW,.34,.81)
		_box(Vector3(3.881*s,2.045,6.932),Vector3(.189,.023,8.19),YELLOW_PLATE)
		for j in 3:
			var post:=Vector3(s*(4.467+1.676*j),2.644,10.874)
			_cyl(post-Y*.609,post+Y*.638,.122,SIGNAL,7)
			_cyl(post+Y*.211,post+Y*.441,.135,INK,7)
		_box(Vector3(s*6.11,3.221,10.874),Vector3(3.291,.101,.123),SIGNAL)
		_box(Vector3(s*6.11,2.773,10.874),Vector3(3.291,.073,.089),METAL)
		var conduit:=Vector3(11.441*s,9.113,2.582)
		for i in 2:
			var pipe:=conduit+Y*i*.838
			_cyl(pipe-X*4.89,pipe+X*4.89,.271,RUST if i==0 else METAL,9)
			for j in 3:
				var flange:=pipe+X*(j-1)*3.23
				_cyl(flange-X*.119,flange+X*.119,.33,IRON_FORK,9)
				_box(flange-Z*.171,Vector3(.199,1.444,.268),STEEL)
		_box(conduit+Y*2.154,Vector3(9.773,.41,1.623),TAR)
		_box(conduit+Vector3(.0,1.914,.717),Vector3(5.429,.144,.271),GLINT,.42,.96)
		_box(conduit+Vector3(.0,3.309,.729),Vector3(9.733,.114,.133),SIGNAL)
		for i in range(-2,3):
			_box(conduit+Vector3(i*2.199,2.872,.729),Vector3(.124,1.112,.137),METAL)
	var x:=Vector3(-4.939,2.14,13.963)
	for s in [-1.,1.]:
		_box(x+Vector3(.451*s,-.677,.0),Vector3(.063,3.774,.077),GOLD)
		_box(x+Vector3(.451*s,1.211,-.362),Vector3(.063,.077,.814),GOLD)
		_box(x+Vector3(.451*s,.571,-.739),Vector3(.063,1.28,.077),GOLD)
	for j in 8:_box(x+Vector3(.0,.0-j*.318,.0),Vector3(.899,.061,.061),ZINC)
	return _out()

func baffle()->ArrayMesh:
	# The sightline of the long canal occasionally outlasts the visible
	# ceiling sections. Cap it in matching haze so the outdoor sky stays
	# outside the concrete space at every rendering distance.
	_box(Vector3(0.,8.119,.0),Vector3(29.697,17.859,.081),SLATE)
	return _out()

func causeway()->ArrayMesh:
	# The elevated coast road stays beyond the working channel. A pair of
	# A-shaped pylons and cable fans are readable through the sea mist.
	var bridge:=Vector3(157.,16.,.0)
	_box(bridge,Vector3(216.,1.73,8.1),TAR)
	_box(bridge+Y*.912,Vector3(217.,.54,8.471),CRETE)
	# The left abutment joins a concrete shore terminal. The far approach
	# runs out across the bay and beyond the camera frustum.
	var terminal:=Vector3(44.681,9.31,.0)
	_box(terminal,Vector3(16.251,22.713,19.681),BUNKER,4.)
	_box(terminal+Y*12.,Vector3(17.45,5.897,21.25),STEEL,3.)
	_box(terminal+Y*14.931,Vector3(17.971,.62,21.883),INK)
	_box(terminal+Y*6.388,Vector3(16.523,1.137,19.997),RUST)
	_box(terminal+Y*6.391+Z*10.073,Vector3(13.767,.346,.107),AMBER,.29,.951)
	_box(terminal-Y*8.221,Vector3(20.722,3.683,23.18),TAR,4.)
	_box(bridge+X*173.,Vector3(132.,1.571,7.9),STEEL)
	for support in [-1.,1.]:
		var foot:Vector3=bridge+X*support*52.
		_box(foot-Y*15.,Vector3(6.87,4.513,17.323),TAR)
		for lane in [-1.,1.]:
			var tip:Vector3=foot+Y*38.17+Z*lane*1.883
			var leg:Vector3=foot-Y*14.46+Z*lane*6.94
			_stick(leg,tip,2.178,2.357,CRETE)
			_stick(tip-Y*3.,tip,2.1,2.491,WHITE)
			_box(tip+Y*.287,Vector3(.863,1.332,.827),FIRE,.34,.91)
			if lane<.0 and _quality<2:continue
			for side in [-1.,1.]:
				for i in (5 if _quality==0 else 8):
					var anchor:Vector3=foot+X*side*(8.+5.64*i)+Z*lane*3.882+Y
					_stick(tip-Y*(12.3-i*1.393),anchor,.149,.149,STEEL)
	for i in range(-10,11):
		var p:=bridge+Vector3(i*10.1,.721,4.12)
		_box(p,Vector3(2.011,.348,.511),AMBER,.31,.87)
		if abs(i)>7 and i%2==0:_box(p-Y*8.61-Z*4.12,Vector3(2.51,16.841,4.5),CRETE)
	return _out()

func tug()->ArrayMesh:
	# A harbour tender sits in the gap between the feeder and breakwater.
	_chamfer(Vector3(.0,.48,.0),Vector3(4.381,2.119,11.44),1.457,.13,PETROL)
	_chamfer(Vector3(.0,1.516,.0),Vector3(4.634,.49,11.83),1.631,.082,RUBBER)
	_chamfer(Vector3(.0,1.783,.0),Vector3(4.129,.117,11.27),1.357,.038,SIGNAL)
	_box(Vector3(.0,2.571,-.881),Vector3(3.302,1.582,4.67),CRETE)
	_chamfer(Vector3(.0,4.133,-.264),Vector3(3.62,1.582,3.63),.449,.132,WHITE)
	_chamfer(Vector3(.0,4.31,-.264),Vector3(3.684,.769,3.677),.449,.021,GLASS,.91)
	_chamfer(Vector3(.0,5.026,-.264),Vector3(4.085,.243,4.13),.411,.039,ACCENT)
	for s in [-1.,1.]:
		_cyl(Vector3(1.234*s,1.84,2.411),Vector3(1.234*s,4.873,2.411),.384,INK,7)
		_cyl(Vector3(1.234*s,3.941,2.411),Vector3(1.234*s,4.37,2.411),.395,ACCENT,7)
		_box(Vector3(1.66*s,5.172,.822),Vector3(.348,.314,.413),GLOW,.37,.94)
		_box(Vector3(.581*s,4.31,1.612),Vector3(.861,.686,.073),GLOW,.43,.62)
		for i in 4:
			var p:=Vector3(s*2.198,1.158,i*2.312-3.468)
			_rim(p,X,.459,.137,BLACK,8)
	_box(Vector3(.0,6.773,.0),Vector3(.162,3.481,.179),WHITE)
	_box(Vector3(.0,7.417,.0),Vector3(2.169,.273,.415),CRETE)
	_box(Vector3(.0,8.569,.0),Vector3(.314,.341,.298),FIRE,.37,.95)
	_print(Vector3(.0,2.486,1.478),X,Y,"HKL",.566)
	return _out()

func flock()->ArrayMesh:
	# Flexible wing tips share the port shader. The body and roots stay fixed.
	for i in 8:
		var p:=Vector3(i*3.471-12.33,sin(i*2.93)*2.78,cos(i*.748)*7.81)
		var tag:=8.+.311*i
		var paint:=WHITE if i%3 else ZINC
		for side in [-1.,1.]:
			var mid:=p+Vector3(.416*side,.091,.043)
			var tip:=p+Vector3(.91*side,-.081,-.092)
			_quad(p-Z*.119,p+Z*.13,mid+Z*.134,mid-Z*.081,paint,tag)
			_uv[-2].x=-.43
			_uv[-1].x=-.43
			_tri(mid-Z*.081,mid+Z*.134,tip,SLATE,tag,-.43)
			_uv[-1].x=-1.
		_tri(p-X*.09+Z*.16,p+X*.09+Z*.16,p-Z*.32,CRETE,tag)
	return _out()

# A service bridge above each bank of pumps. Keep the underside above the
# firing line. The hoist, inspection lamps and two pipe collars hang under
# the recess, with the braces bolted into the gallery's outer piers.
func manifold(index:int)->ArrayMesh:
	var center:=Y*13.85
	var paint:Color=[RUST,IRON_FORK,Color("a57138")][index]
	var width:=Vector3(27.8,.27,2.412)
	_box(center+Y*.72,width,paint,.52)
	_box(center-Y*.814,width,TAR,.52)
	_box(center-Y*.66+Z*1.219,Vector3(26.338,.245,.097),SIGNAL,5.44)
	_box(center-Z*.73,Vector3(27.73,1.42,.638),TAR,6.4)
	var joint:=center+Z*.971
	for k in range(-6,6):
		var foot:=joint+X*k*2.29
		var slope:=.65 if k%2 else -.65
		_stick(foot-Y*slope,foot+X*2.29+Y*slope,.192,.15,paint,.59)
		_box(foot,Vector3(.13,1.291,.21),METAL,.43)
	_box(joint+Z*.221,Vector3(3.29,1.42,.187),INK,.52)
	_print(joint+Z*.331,X,Y,["B1","B2","P4"][index],1.032,GLOW)
	for side:float in [-1.,1.]:
		var shoe:=Vector3(side*12.91,12.879,.0)
		_box(shoe+Y*1.167,Vector3(2.284,3.214,2.807),SLATE,6.49)
		_patch(shoe+Y*1.76+Z*1.421,X,1.915,1.728,TAR)
		_louvre(shoe+Y*1.75+Z*1.466,X,1.547,1.245,STEEL,5)
		_box(shoe+Z*1.435+Y*.37,Vector3(2.162,.54,.161),SIGNAL,5.44)
		_stick(shoe-Y*.391,shoe-X*side*2.471+Y*.321,.271,.311,paint)
		_stick(shoe-Y*.531,shoe-X*side*1.312-Y*3.299,.451,.391,TAR)
		var lamp:=Vector3(side*8.614,12.886,.0)
		_box(lamp,Vector3(3.216,.226,1.431),INK)
		_box(lamp+Z*.719,Vector3(2.661,.187,.19),GLOW,.73,.98)
		_box(lamp-Y*.149,Vector3(2.721,.117,.694),GLOW,.34,.947)
		_box(lamp+X*side*1.231+Y*.903+Z*1.239,Vector3(.392,.617,.237),INK)
		_box(lamp+X*side*1.231+Y*.917+Z*1.373,Vector3(.217,.443,.142),FIRE,.51,.91)
		if _quality>=1:
			_slack(joint+Z*.297+X*side*1.939,joint+Z*.34+X*side*7.1,.471,.088)
			_sleeve(shoe-X*side*2.121+Y*1.518,X*(-side*7.493),.286,COPPER)
			for k in 4:
				_sleeve(shoe-X*side*(2.312+k*2.199)+Y*1.518,X*(-side*.241),.384,METAL)
			for k in 6:
				var rail:=joint+X*side*(2.421+k*1.551)
				_box(rail+Y*1.369,Vector3(.091,1.09,.105),METAL)
			_box(joint+Y*1.827+X*side*6.32,Vector3(8.176,.114,.116),GOLD)
		if _quality==3:
			var line:=shoe+Z*1.445+Y*2.681
			_slack(line,line-X*side*3.736,.549,.055)
			_slack(line,line-X*side*3.736,.796,.061,METAL)
			_box(line-X*side*4.061,Vector3(1.288,.473,.636),RUST,.37)
			_louvre(line-X*side*4.061+Z*.332,X,1.077,.381,STEEL,3)
	return _out()
