## The harbour master's inshore launch. Stations are [Z, half beam, gunwale Y,
## foredeck inset]. A single continuous sheet forms the chine and waterline.
extends RefCounted
const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const RUBBER:="171b1b"
const HULL:="303f41"
const GREEN:="48635e"
const OLD:="9b362b"
const LIGHT:="c9cfbf"
const GALV:="838f8c"
const GRAY:="58605f"
const BLACK:="252e2f"
const GLASS:="1e2b2d"
const STATIONS:=[
	Vector4(-4.56,1.49,.127,.123),Vector4(-4.,1.79,.18,.17),Vector4(-2.67,1.872,.215,.17),
	Vector4(.33,1.867,.263,.17),Vector4(2.43,1.624,.389,.212),Vector4(3.41,1.304,.5,.22),
	Vector4(4.52,.703,.635,.184),Vector4(5.49,.078,.726,.0)
]
const PORT_CLEATS:=[Vector3(-1.26,.585,-3.15),Vector3(-1.506,.618,2.691)]
var k:K

func build(kit:K,where:Vector3,yaw:float)->void:
	k=kit
	var prior:=k.layer
	k.layer=k.structure
	k.push(where,yaw)
	_hull()
	_cabin()
	k.layer=k.background
	_mast()
	_deck()
	_port_access()
	k.pop()
	k.layer=prior

func _four(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:String,finish:int=0)->void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	k.quad(k.frame*a,k.frame*b,k.frame*c,k.frame*d,k.frame.basis*n,k.shade(tone,finish))

func _skin(row:Vector4,i:int,s:float)->Vector3:
	var top:float=row.z
	var station:=row.x
	var w:float=row.y
	match i:
		0:return Vector3(w*.66*s,-1.21,station*.87-.12)
		1:return Vector3(w*.793*s,-.76,station*.934-.038)
		2:return Vector3(w*.937*s,top-.54,station-.09)
		3:return Vector3(w*s,top-.206,station)
		4:return Vector3((w+.037)*s,top-.182,station)
		5:return Vector3((w+.061)*s,top-.058,station)
		6:return Vector3(w*s,top,station)
	return Vector3((w-row.w)*s,top+.012,station)
func _hull()->void:
	var tones:=[OLD,HULL,GREEN,RUBBER,RUBBER,GRAY,LIGHT]
	for j in range(1,STATIONS.size()):
		var a:Vector4=STATIONS[j-1]
		var b:Vector4=STATIONS[j]
		_four(_skin(a,7,-1.),_skin(b,7,-1.),_skin(b,7,1.),_skin(a,7,1.),GRAY,F.ENAMEL)
		for s:float in [-1.,1.]:
			for i in 7:
				var face:=[_skin(a,i,s),_skin(a,i+1,s),_skin(b,i+1,s),_skin(b,i,s)]
				if s<.0:face.reverse()
				_four(face[0],face[1],face[2],face[3],tones[i],F.RUBBER if i in [3,4] else F.ENAMEL)
			var left:=_skin(a,7,s)
			var right:=_skin(b,7,s)
			if j>3 or j==1:
				for h in [.41,.787]:k.beam(left+Y*h,right+Y*h,.047,.042,GALV,F.INOX)
				k.beam(left,left+Y*.788,.056,.061,GALV)
				if j==STATIONS.size()-1:k.beam(right,right+Y*.79,.046,.046,LIGHT)
			if j in [2,3]:
				k.push((_skin(a,2,s)+_skin(b,2,s))*.5+X*s*.059,.5*PI*s)
				k.text("B07-32" if j==3 else "04",Y*.105,.183,LIGHT,1.33)
				k.pop()
	for side in [0,7]:
		var station:Vector4=STATIONS[side]
		var sign_x:=1. if side==0 else -1.
		for i in 7:
			_four(_skin(station,i,sign_x),_skin(station,i+1,sign_x),
				_skin(station,i+1,-sign_x),_skin(station,i,-sign_x),HULL,F.ENAMEL)
	for sign_x:float in [-1.,1.]:
		for n in 3:
			var a:=Vector3(sign_x*1.943,-.428,-3.49+1.887*n)
			k.box(a,Vector3(.263,1.03,.27),RUBBER,F.RUBBER,.113)
			k.beam(a+Y*.469,a-X*.23*sign_x+Y*.88,.034,.034,LIGHT)
			k.box(a+Y*.297,Vector3(.273,.078,.311),GRAY,F.RUBBER)
	for n in 2:
		var c:=Vector3((n-.5)*1.12,-.075,-4.863)
		k.box(c,Vector3(.717,.841,.645),HULL,F.ENAMEL,.104)
		k.box(c+Y*.224,Vector3(.738,.061,.681),LIGHT)
		k.box(c-Y*.613,Vector3(.309,.929,.427),BLACK)

func _cabin()->void:
	k.box(Vector3(.0,.688,-.51),Vector3(2.769,1.01,4.58),LIGHT,F.ENAMEL,.098)
	k.box(Vector3(.0,1.17,-.461),Vector3(2.827,.108,4.674),HULL,F.RUBBER)
	k.box(Vector3(.0,.475,-.398),Vector3(2.783,.235,4.571),GREEN,F.ENAMEL)
	# The pilothouse front is raked at fifteen degrees. Two windshield
	# wipers park along the inside edges, leaving the port lookout clear.
	k.box(Vector3(.0,1.713,-.82),Vector3(2.549,1.28,3.38),GLASS,F.GLASS)
	for s:float in [-1.,1.]:
		k.push(Vector3(s*1.289,1.788,-.82),s*PI*.5)
		for n in 4:k.box(X*(n-1.5)*1.123,Vector3(.096,1.134,.135),LIGHT,F.ENAMEL)
		k.box(Vector3(.0,.518,.0),Vector3(3.499,.135,.131),GALV)
		k.box(Vector3(.0,-.531,.0),Vector3(3.497,.079,.088),GRAY)
		k.pop()
	k.orient(Vector3(.0,1.788,1.041),Basis(X,-.251))
	k.box(Vector3.ZERO,Vector3(2.576,1.22,.104),BLACK)
	for i in 3:
		var c:=X*(i-1)*.837
		k.face(c+Z*.055,X*.767,Y*1.02,GLASS,F.GLASS)
		k.beam(c+Vector3(-.177,-.48,.084),c+Vector3(.239,.237,.084),.041,.038,RUBBER)
		k.beam(c+Vector3(.231,-.073,.09),c+Vector3(.242,.431,.09),.031,.028,GRAY)
	k.pop()
	k.box(Vector3(.0,2.364,-.777),Vector3(2.987,.122,4.182),GREEN,F.ENAMEL,.041)
	k.box(Vector3(.0,2.476,-.739),Vector3(2.853,.168,3.91),LIGHT,F.ENAMEL,.056)
	k.box(Vector3(.0,2.62,-.875),Vector3(1.614,.107,1.89),GRAY,F.RIB)
	k.box(Vector3(.0,.691,2.173),Vector3(2.043,.651,.79),HULL,F.ENAMEL,.12)
	k.face(Vector3(.0,.722,2.572),X*1.796,Y*.377,BLACK,F.GRILLE)
	for i in 2:
		var pt:=Vector3(1.137*(2.*i-1.),2.554,.813)
		k.cylinder(pt,.142,.104,RUBBER,8)
		k.cylinder(pt+Y*.099,.099,.155,"e44032" if i==0 else "80dfa3",10,F.LIT)
	k.push(Vector3(1.45,1.143,-1.518),PI*.5)
	k.ring(Vector3.ZERO,.231,.376,"b43e26",20,F.ENAMEL)
	k.ring(Z*.012,.337,.354,LIGHT,20)
	k.pop()

func _mast()->void:
	for s:float in [-1.,1.]:
		k.beam(Vector3(s*.969,2.55,-1.768),Vector3(.32*s,4.114,-1.995),.134,.187,GALV)
		k.beam(Vector3(s*.32,4.114,-1.995),Vector3(s*.552,2.566,-1.038),.078,.089,GRAY)
	k.box(Vector3(.0,4.178,-2.),Vector3(1.718,.147,.44),HULL)
	k.cylinder(Vector3(.0,4.361,-2.),.185,.314,GALV,10)
	k.push(Vector3(.0,4.579,-2.),-.341)
	k.box(Vector3.ZERO,Vector3(2.436,.18,.231),LIGHT,F.ENAMEL,.039)
	k.face(Z*.119,X*1.388,Y*.037,GRAY)
	k.pop()
	k.cylinder(Vector3(.0,3.016,.4),.33,.739,LIGHT,12)
	k.cylinder(Vector3(.0,3.405,.4),.306,.049,GALV,12)
	k.cylinder(Vector3(.0,3.50,.4),.239,.153,LIGHT,12)
	for s:float in [-1.,1.]:
		k.beam(Vector3(1.18*s,2.491,-2.508),Vector3(1.58*s,5.429,-2.883),.034,.037,RUBBER)
		k.cylinder(Vector3(s*.856,4.371,-2.),.042,.302,RUBBER,6)
		k.cylinder(Vector3(s*.856,4.559,-2.),.056,.096,"eb4735" if s<.0 else "beedb6",6,F.LIT)
	k.layer=k.fine
	for n in 2:
		var p:=Vector3(.7*(2.*n-1.),2.684,1.08)
		k.tube(p-Z*.173,p+Z*.178,.139,GRAY,10)
		k.tube(p+Z*.179,p+Z*.191,.11,LIGHT,10,F.LIT)
	k.layer=k.background

func _deck()->void:
	for sign_x:float in [-1.,1.]:
		for j in 2:
			k.box(Vector3(1.26*sign_x,.41,1.65-4.8*j),Vector3(.354,.316,.428),GALV,F.INOX)
		k.tube(Vector3(1.506*sign_x,.417,2.691),Vector3(1.506*sign_x,.654,2.691),.086,GRAY,8)
		k.cylinder(Vector3(1.506*sign_x,.683,2.691),.143,.061,GALV,8)
	k.cylinder(Vector3(.0,.583,3.41),.286,.189,GALV,10)
	k.cylinder(Vector3(.0,.729,3.41),.185,.176,HULL,10)
	k.cylinder(Vector3(.0,.865,3.41),.314,.068,GALV,10)
	for s:float in [-1.,1.]:
		var at:=Vector3(.38*s,.641,4.63)
		k.box(at,Vector3(.132,.181,.26),HULL,F.ENAMEL)
		k.box(at+Y*.086,Vector3(.26,.056,.093),GALV)
	k.layer=k.fine
	for i in 4:
		k.ring(Vector3(-.287,.971,1.793)+X*.334*i,.058,.079,BLACK,10)
	for j in 2:
		var s:=2.*j-1.
		k.beam(Vector3(1.215*s,.416,-3.14),Vector3(1.63*s,.565,-3.734),.06,.06,LIGHT)
		k.box(Vector3((j-.5)*1.594,.48,-3.727),Vector3(.721,.56,.826),GREEN,F.ENAMEL,.075)
		k.box(Vector3((j-.5)*1.594,.768,-3.727),Vector3(.843,.116,.967),GALV)

# A sliding pilothouse door and a life buoy on the working (port) side.
# The rails and latches stay inside the original cabin and deck envelope.
func _port_access()->void:
	k.layer=k.background
	k.push(Vector3(-1.424,.0,-.82),-PI*.5)
	k.box(Y*1.254,Vector3(1.052,2.037,.061),HULL,F.ENAMEL)
	k.box(Vector3(.0,1.289,.038),Vector3(.937,1.904,.044),"a0ada1",F.ENAMEL)
	k.face(Vector3(.0,1.753,.063),X*.827,Y*.865,RUBBER)
	k.face(Vector3(.0,1.763,.068),X*.748,Y*.773,GLASS,F.GLASS)
	k.face(Vector3(.0,.687,.063),X*.801,Y*.446,GREEN,F.RIB)
	k.face(Vector3(.0,.682,.066),X*.598,Y*.19,BLACK,F.GRILLE)
	k.box(Vector3(-.52,2.263,.034),Vector3(2.206,.064,.081),GALV,F.INOX)
	k.box(Vector3(.0,.312,.046),Vector3(1.164,.081,.189),GRAY,F.GRILLE)
	k.face(Vector3(.0,.313,.143),X*1.058,Y*.069,"dbbd73",F.CAUTION)
	k.text("04",Vector3(1.137,.896,-.031),.293,HULL,.676)
	var ring:=Vector3(-1.371,1.134,.073)
	k.ring(ring,.248,.412,OLD,20,F.ENAMEL)
	for i in 4:
		var spoke:=X.rotated(Z,(i+.5)*PI*.5)
		k.face(ring+Z*.004+spoke*.326,spoke*.154,Z.cross(spoke)*.127,LIGHT)
	k.layer=k.fine
	k.ring(ring+Z*.01,.282,.302,"c97857",20)
	k.ring(ring-Z*.014,.435,.456,"b7a27b",20)
	k.box(ring+Vector3(.0,.347,-.119),Vector3(.111,.161,.22),GRAY)
	k.box(Vector3(.336,1.145,.092),Vector3(.126,.192,.073),HULL)
	k.box(Vector3(.233,1.17,.133),Vector3(.282,.045,.071),LIGHT,F.INOX)
	for h:float in [.423,1.24,2.037]:
		k.box(Vector3(-.478,h,.078),Vector3(.137,.088,.075),GRAY)
	for s:float in [-1.,1.]:
		var rail:=Vector3(.656*s,.687,.016)
		k.box(rail+Y*.507,Vector3(.037,1.131,.045),LIGHT,F.INOX)
		for h:float in [.0,1.043]:
			k.box(rail+Y*h-Z*.094,Vector3(.051,.046,.23),GRAY)
		# Glazed side lights and reflections of the bridge's work lamps.
		k.face(Vector3(s*1.123,1.756,-.144),X*.984,Y*.963,"283536",F.GLASS)
		k.face(Vector3(s*1.123,2.121,-.139),X*.889,Y*.032,LIGHT,F.ENAMEL)
	k.pop()
	for p:Vector3 in PORT_CLEATS:
		if p.z<0.:
			k.tube(p-Y*.054,p+Y*.059,.066,BLACK,8)
			k.box(p+Y*.052,Vector3(.113,.039,.346),GALV)
		k.tube(p-Y*.027,p+Y*.032,.095,"a4987e",8,F.RUBBER,false)
	k.layer=k.background
