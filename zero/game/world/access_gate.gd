## Roller doors, guide channels and readers. All dimensions in metres.
extends "res://world/fabric.gd"
const F=Finish
const BODY="454a44"
const TRIM="76796d"
const SEAL="151914"
const ALLOY="96978b"
const IVORY="e8e5d4"
const LED="d3f0bd"
const DECK_TONE=["66453e","716744","8a493f","843a37","636b5a","763735"]
const EXIT_TONE=["375b48","4b5d38","3e5647","405044","677463","415852"]
const PLATE=["575e55","77776b","574e46","5a5b50","87897c","686e68"]
const BAND_HEIGHT=.926
var width:float
var main:bool
var accent:String
var color:String
var deck:int
var code:String

func init(id:int,half:float,is_exit:bool,label:String)->void:
	width=half
	main=is_exit
	deck=id%6
	accent=EXIT_TONE[deck] if main else DECK_TONE[deck]
	color=PLATE[deck]
	code=label

func _solid(p:Vector3,size:Vector3,tint,kind:int,bevel:float)->void:
	# Shallow pressings over solid backing need just a face and four
	# chamfered returns. Keep full solids for exposed and angled pieces.
	if size.z>.145 or bevel==0. or frame!=Transform3D.IDENTITY:
		super._solid(p,size,tint,kind,bevel)
		return
	var col:=shade(tint,kind)
	var u:=X*size.x*.5
	var v:=UP*size.y*.5
	var a:=p-Z*size.z*.5
	var b:=p+Z*size.z*.5
	var i:=u-X*bevel
	var j:=v-UP*bevel
	_face(b,i,j,Z,col)
	quad(a-u-v,a+u-v,b+i-j,b-i-j,(Z*bevel-UP*size.z).normalized(),col)
	quad(a+u+v,a-u+v,b-i+j,b+i+j,(Z*bevel+UP*size.z).normalized(),col)
	quad(a+u-v,a+u+v,b+i+j,b+i-j,(Z*bevel+X*size.z).normalized(),col)
	quad(a-u+v,a-u-v,b-i-j,b-i+j,(Z*bevel-X*size.z).normalized(),col)

func _bolt(point:Vector3,r:float=.018)->void:
	var a:=point+Z*.008
	var x:=X*.866*r
	var y:=UP*.5*r
	var col:=shade(ALLOY,F.INOX)
	_face(a,x,y,Z,col)
	_tri(a-x+y,a+x+y,a+2.*y,Z,col)
	_tri(a+x-y,a-x-y,a-2.*y,Z,col)

func _guide(side:float)->void:
	# Upright with a double lip, a sliding track and replaceable kick plates.
	var x:float=side*(width+.159)
	var rail:float=side*(width-.043)
	box(Vector3(x,1.413,-.013),Vector3(.319,2.821,1.052),BODY,F.ENAMEL,.029)
	box(Vector3(rail,1.402,.159),Vector3(.11,2.804,.668),SEAL,F.RUBBER)
	box(Vector3(rail,1.401,.499),Vector3(.073,2.791,.041),TRIM,F.INOX,.008)
	box(Vector3(x,1.828,.51),Vector3(.283,1.817,.061),color,F.ENAMEL,.021)
	box(Vector3(x,.455,.063),Vector3(.369,.893,.967),accent,F.ENAMEL,.031)
	box(Vector3(x,.121,.082),Vector3(.39,.236,.983),"262925",F.RUBBER,.026)
	box(Vector3(x,.855,.098),Vector3(.363,.073,.942),TRIM,F.INOX,.013)
	box(Vector3(x,.535,.549),Vector3(.254,.311,.031),SEAL,F.RUBBER,.012)
	box(Vector3(x,.55,.57),Vector3(.219,.213,.021),"c8b98f" if !main else "a6b490",F.CAUTION)
	for y:float in [.295,.758,1.761,2.635]:
		_bolt(Vector3(x+.086*side,y,.547))
		_bolt(Vector3(x-.086*side,y,.547))
	# An inset gasket and lens. The side warning lens comes on with the lift.
	box(Vector3(x,2.201,.555),Vector3(.184,.717,.078),SEAL,F.RUBBER,.031)
	box(Vector3(x,2.201,.598),Vector3(.096,.591,.031),LED if main else "562723",F.LIT,.014)
	for y:float in [1.946,2.46]:
		box(Vector3(x,y,.611),Vector3(.153,.024,.028),ALLOY,F.INOX)
	if main and side>0.:
		_reader(x)
	else:
		box(Vector3(x,1.343,.545),Vector3(.21,.537,.031),BODY,F.ENAMEL,.012)
		box(Vector3(x,1.343,.565),Vector3(.143,.409,.023),SEAL,F.GRILLE)
	# At a grazing angle a single guide plate used to look paper thin.
	var outside:=side*(width+.324)
	box(Vector3(outside,1.812,-.012),Vector3(.053,1.655,.835),color,F.RIB,.017)
	for z:float in [-.423,.375]:
		box(Vector3(outside,1.808,z),Vector3(.079,1.793,.065),TRIM,F.ENAMEL,.011)

func _reader(x:float)->void:
	push(Vector3(x,1.344,.558))
	box(Vector3.ZERO,Vector3(.33,.532,.16),SEAL,F.RUBBER,.039)
	box(Vector3(0,.008,.073),Vector3(.278,.464,.064),"43483e",F.ENAMEL,.02)
	box(Vector3(0,.097,.108),Vector3(.24,.168,.023),"232923",F.RUBBER,.009)
	box(Vector3(0,.102,.121),Vector3(.192,.113,.01),"739265",F.LIT)
	for s:float in [-1.,1.]:
		beam(Vector3(0,.132,.129),Vector3(s*.045,.08,.129),.008,.017,LED,F.LIT)
	for i in 3:
		for j in 3:
			box(Vector3((i-1)*.062,-.032-j*.056,.112),Vector3(.044,.036,.019),ALLOY,F.INOX,.005)
	box(Vector3(0,-.209,.111),Vector3(.172,.016,.012),SEAL,F.RUBBER)
	box(Vector3(.0,.271,.073),Vector3(.357,.034,.218),color,F.ENAMEL,.013)
	pop()

func _drum()->void:
	# A rolled cowl over the shaft, with separate bearing caps, service
	# hatches and cooling slots on each end. Lights sit under the lip.
	box(Vector3(.0,3.01,-.066),Vector3(2.*width+.716,.513,1.196),BODY,F.ENAMEL,.043)
	box(Vector3(.0,3.026,.527),Vector3(2.*width+.723,.503,.221),color,F.ENAMEL,.072)
	box(Vector3(.0,3.252,.073),Vector3(2.*width+.818,.083,1.24),TRIM,F.ENAMEL,.026)
	box(Vector3(.0,2.812,.481),Vector3(2.*width+.602,.091,.338),SEAL,F.RUBBER,.021)
	var mid:=.615 if main else .415
	box(Vector3(.0,3.031,.636),Vector3(mid*2.+.059,.321,.057),SEAL,F.RUBBER,.02)
	box(Vector3(.0,3.031,.671),Vector3(mid*2.,.283,.025),accent,F.ENAMEL,.011)
	if main:
		for i in 3:
			var x:=.307*(i-1)
			for sign_x:float in [-1.,1.]:
				beam(Vector3(x,3.097,.691),Vector3(x+sign_x*.105,2.985,.691),.017,.042,"bfd3ad",F.LIT)
	else:
		# The recessed header remains readable while the slats are stowed.
		for side:float in [-1.,1.]:
			for dx:float in [.277,.34]:
				box(Vector3(side*dx,3.031,.687),Vector3(.029,.129,.012),IVORY,F.PAINT)
	for side:float in [-1.,1.]:
		var outer:=side*(width+.195)
		var edge:=side*(width+.375)
		box(Vector3(outer,3.01,.612),Vector3(.299,.473,.114),accent,F.ENAMEL,.028)
		for y:float in [2.887,3.149]:
			for dx:float in [-.084,.084]:_bolt(Vector3(outer+dx,y,.669))
		var vent:float=(width+mid)*.5
		box(Vector3(side*vent,3.026,.638),Vector3(width-mid-.189,.25,.032),SEAL,F.GRILLE)
		for dx:float in [mid+.041,width-.064]:box(Vector3(side*dx,3.021,.631),Vector3(.033,.343,.066),TRIM,F.INOX)
		tube(Vector3(edge,3.009,.214),Vector3(edge+side*.079,3.009,.214),.21,SEAL,12,F.RUBBER)
		tube(Vector3(edge+side*.078,3.009,.214),Vector3(edge+side*.121,3.009,.214),.153,TRIM,12,F.INOX)
		tube(Vector3(edge+side*.121,3.009,.214),Vector3(edge+side*.133,3.009,.214),.077,BODY,6,F.ENAMEL)
		var length:=width*.551
		var x:=width*.439*side
		box(Vector3(x,2.778,.543),Vector3(length+.119,.101,.184),BODY,F.ENAMEL,.023)
		box(Vector3(x,2.735,.576),Vector3(length,.056,.118),"fff2d4",F.LIT,.016)

func frame_parts()->void:
	# Keep a recessed opaque cab behind the threshold, so a wall, vehicle
	# or catwalk on the far side never cuts into an arriving reinforcement.
	box(Vector3(0,1.419,-.22),Vector3(2.*width+.411,2.83,.676),"0d110d",F.RUBBER)
	for side:float in [-1.,1.]:
		_guide(side)
		box(Vector3(side*(width-.251),1.471,.13),Vector3(.073,2.449,.014),"363c30",F.RUBBER)
		box(Vector3(side*(width-.251),2.04,.141),Vector3(.04,.581,.011),"807f65",F.LIT)
		box(Vector3(side*(width-.197),.104,.456),Vector3(.154,.15,.582),BODY,F.ENAMEL,.023)
		# Insulated lines leave the motor and return into the service box.
		if deck in [2,3]:
			var x:=side*(width+.367)
			for i in 2:
				var z:float=-.113+.173*i
				tube(Vector3(x,1.08,z),Vector3(x,2.879,z),.046,SEAL,8,F.RUBBER)
				for h:float in [1.154,1.985,2.78]:
					tube(Vector3(x,h,z),Vector3(x,h+.067,z),.055,TRIM,8,F.INOX)
			box(Vector3(x,1.009,-.025),Vector3(.14,.227,.426),accent,F.ENAMEL,.022)
	box(Vector3(0,1.125,.124),Vector3(.024,2.25,.011),"1e241c",F.RUBBER)
	_drum()
	box(Vector3(0,.028,.474),Vector3(2.*width,.056,.669),BODY,F.ENAMEL,.018)
	box(Vector3(0,.056,.526),Vector3(2.*width-.189,.012,.329),SEAL,F.RIB)
	box(Vector3(0,.054,.763),Vector3(2.*width,.011,.051),ALLOY,F.INOX)
	if main:
		for i in 3:
			var r:=1.3+i*1.22
			for a:float in [-1.,1.]:
				beam(Vector3(0,.027,r),Vector3(.42*a,.027,r+.34),.09,.018,"ddd3b3",F.PAINT)

func number_plate()->void:
	text(code,Vector3(0,3.029,.693),.175,IVORY,.41)

func signals()->void:
	for side:float in [-1.,1.]:
		var x:=side*(width+.159)
		box(Vector3(x,2.201,.614),Vector3(.087,.463,.006),"ff7063",F.LIT)

func curtain(band:int)->void:
	# One batch per articulated section. Only the section entering the
	# housing shortens. The others travel at a constant pitch in the guides.
	layer=fine
	var half:=width-.082
	var span:=half*2.
	box(Vector3(0,.463,.232),Vector3(span,.926,.108),SEAL,F.RUBBER)
	for row in 4:
		var y:=BAND_HEIGHT*(row+.5)/4.
		var stripe:bool=band==1
		var finish:String=accent if stripe else color
		box(Vector3(0,y,.284),Vector3(span,.22,.063),finish,F.ENAMEL,.013)
		box(Vector3(0,y-.086,.316),Vector3(span,.023,.013),finish,F.STEEL)
		for side:float in [-1.,1.]:
			box(Vector3(side*(half-.076),y,.322),Vector3(.122,.211,.033),BODY,F.ENAMEL,.009)
			_bolt(Vector3(side*(half-.081),y,.34),.014)
	if band==0:
		box(Vector3(0,.143,.326),Vector3(span,.171,.118),BODY,F.ENAMEL,.023)
		box(Vector3(0,.12,.384),Vector3(span-.166,.049,.018),SEAL,F.RUBBER)
		box(Vector3(0,.061,.319),Vector3(span,.073,.098),SEAL,F.RUBBER,.012)
		for side:float in [-1.,1.]:
			var x:=width*.521*side
			box(Vector3(x,.394,.332),Vector3(.363,.183,.039),SEAL,F.RUBBER,.015)
			for dx:float in [-.123,.123]:
				box(Vector3(x+dx,.394,.366),Vector3(.048,.088,.061),TRIM,F.ENAMEL)
			tube(Vector3(x-.127,.396,.403),Vector3(x+.127,.396,.403),.019,ALLOY,8,F.INOX)
	elif band==1:
		if main:
			text(code,Vector3(0,.471,.334),.511,IVORY,span*.49)
		else:
			# Keep the number on the stationary header. The centre of the
			# apron carries a locking bar with two recessed latches.
			box(Vector3(0,.459,.331),Vector3(span*.53,.14,.044),SEAL,F.RUBBER,.016)
			box(Vector3(0,.459,.356),Vector3(span*.505,.088,.023),"b6aa88",F.CAUTION)
			for s:float in [-1.,1.]:
				box(Vector3(s*span*.239,.46,.353),Vector3(.09,.211,.07),BODY,F.ENAMEL,.013)
				_bolt(Vector3(s*span*.239,.46,.39))
		for side:float in [-1.,1.]:
			for i in 3:
				box(Vector3(side*(half-.224),.31+.14*i,.326),Vector3(.059,.082,.016),IVORY,F.PAINT)
	elif deck in [2,3]:
		# The dock and pump station use pressure-rated inspection ports.
		for side:float in [-1.,1.]:
			var port:=Vector3(side*half*.417,.394,.315)
			tube(port,port+Z*.064,.224,BODY,20,F.ENAMEL)
			tube(port+Z*.064,port+Z*.072,.192,ALLOY,20,F.INOX)
			tube(port+Z*.072,port+Z*.076,.154,SEAL,20,F.RUBBER)
			tube(port+Z*.076,port+Z*.078,.138,"1a211e",20,F.GLASS)
			for i in 8:
				_bolt(port+X.rotated(Z,i*PI*.25)*.174+Z*.072,.012)
		for side:float in [-1.,1.]:
			box(Vector3(side*half*.791,.408,.327),Vector3(.095,.576,.025),accent,F.ENAMEL,.008)
	elif deck in [4,5]:
		# Inspection slot in the clean wings. Narrow, uninterrupted glass
		# above the waist seal, stainless surround and two wire dividers.
		var aperture:=span*.665
		box(Vector3(0,.416,.332),Vector3(aperture+.105,.294,.078),TRIM,F.INOX,.036)
		box(Vector3(0,.416,.364),Vector3(aperture,.216,.033),SEAL,F.RUBBER,.015)
		box(Vector3(0,.416,.381),Vector3(aperture-.046,.166,.018),"142220",F.GLASS,.008)
		box(Vector3(0,.471,.392),Vector3(aperture-.077,.008,.004),"7a887c",F.INOX)
		for side:float in [-1.,1.]:
			box(Vector3(side*aperture*.279,.416,.39),Vector3(.031,.196,.028),BODY,F.ENAMEL)
			box(Vector3(side*aperture*.51,.417,.371),Vector3(.031,.211,.023),ALLOY,F.INOX)
	else:
		# Recessed inspection windows share the head slat. A milled centre
		# bar, wire guard and a glint in the top corner keep the glass dark.
		var w:=half*.586
		for side:float in [-1.,1.]:
			var x:=side*half*.446
			box(Vector3(x,.364,.332),Vector3(w+.084,.343,.067),SEAL,F.RUBBER,.031)
			box(Vector3(x,.364,.364),Vector3(w,.249,.021),"181e19",F.GLASS,.01)
			box(Vector3(x,.459,.376),Vector3(w*.918,.012,.006),"6d7368",F.INOX)
			for i in 3:
				box(Vector3(x+(i-1)*w*.236,.364,.384),Vector3(.023,.29,.027),BODY,F.ENAMEL)
