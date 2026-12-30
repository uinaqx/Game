## Evacuation cutaway seen through the parked ambulance's open side door.
## All coordinates are within the vehicle footprint, measured in metres.
## Only the doctor's head moves. The occupants share the scenery batch.
extends RefCounted

const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const O:=Vector3.ZERO
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const NECK:=Vector3(6.65,0.,-80.6)+Vector3(.29,1.701,.562)
const DARK:="152932"
const NAVY:="244356"
const TEAL:="008e93"
const BLUE:="3b9db4"
const IVORY:="f5f6e9"
const BRASS:="dc9c49"
const CYAN:="89edda"
const HAIR:="322527"
const SKIN:="e7a478"
const MASK:="93dade"
const GLOVE:="57aee7"
var k:Kit
var full:=false

func _piece(p:Vector3,size:Vector3,tint:String,edge:float=0.)->void:
	k.box(p,size,tint,F.FAIR,edge if full else 0.)

func _panel(p:Vector3,w:float,h:float,tint:String,roll:float=0.,kind:int=F.FAIR)->void:
	k.face(p,X.rotated(Z,roll)*w,Y.rotated(Z,roll)*h,tint,kind)

func _hose(points:Array,r:float,tint:String)->void:
	for i in range(1,points.size()):
		var overlap:Vector3=(points[i]-points[i-1]).normalized()*(r*.32)
		k.tube(points[i-1]-overlap,points[i]+overlap,r,tint,6 if full else 4,F.FAIR,false)

func cabin(kit:Kit,shell:String,band:String)->void:
	k=kit
	full=k.tier>0
	# Retain the outer skin over the cab, offside wall and plug. The sill
	# doubles as the stretcher step with no protrusion into the play space.
	k.box(Vector3(0.,.579,0.),Vector3(5.71,.201,2.31),shell,F.ENAMEL)
	k.box(Vector3(-1.964,.997,0.),Vector3(1.78,.796,2.31),shell,F.ENAMEL)
	k.box(Vector3(-1.143,1.849,0.),Vector3(.138,1.003,2.3),shell,F.ENAMEL)
	k.box(Vector3(.854,1.502,-1.074),Vector3(3.965,1.768,.161),shell,F.ENAMEL)
	k.box(Vector3(2.766,1.516,0.),Vector3(.162,1.729,2.299),shell,F.ENAMEL)
	k.box(Vector3(2.116,1.531,1.02),Vector3(1.443,1.746,.265),shell,F.ENAMEL)
	k.box(Vector3(.834,2.337,0.),Vector3(4.018,.162,2.302),shell,F.ENAMEL)
	k.box(Vector3(.79,1.53,-.974),Vector3(3.687,1.568,.043),DARK,F.RIB)
	k.box(Vector3(.164,.669,.031),Vector3(2.476,.092,2.15),DARK,F.RUBBER)
	k.box(Vector3(-1.071,1.46,.04),Vector3(.041,1.631,2.06),"385563",F.RIB)
	k.box(Vector3(2.038,.651,.014),Vector3(1.37,.12,2.186),NAVY,F.RUBBER)
	for spec in [Vector2(-1.96,1.625),Vector2(2.143,1.257)]:
		_panel(Vector3(spec.x,1.168,1.159),spec.y,.242,band,0.,F.ENAMEL)
		_panel(Vector3(spec.x,.951,1.159),spec.y,.068,band,0.,F.ENAMEL)
	k.layer=k.background
	for x:float in [-1.059,1.412]:
		k.box(Vector3(x,1.443,1.087),Vector3(.092,1.672,.138),DARK,F.RUBBER)
		k.box(Vector3(x,1.44,1.157),Vector3(.035,1.607,.021),IVORY,F.INOX)
		if full:
			k.box(Vector3(x,1.416,1.168),Vector3(.041,.536,.02),BRASS)
	k.box(Vector3(.182,.649,1.094),Vector3(2.533,.134,.147),NAVY,F.GRILLE)
	k.box(Vector3(.178,2.226,1.034),Vector3(2.476,.098,.227),DARK)
	_panel(Vector3(.17,2.228,1.15),2.14,.04,"fff0c2",0.,F.LIT)
	_panel(Vector3(.168,.666,1.171),2.197,.048,BRASS)
	k.text("应  急",Vector3(2.089,1.384,1.162),.142,"ac341c")
	_infusion()
	_bench()
	_bottle()
	_patient()
	_physician()
	k.layer=k.structure
	k=null

func _infusion()->void:
	# An IV bag hangs from the roof rail. Its line follows the chair frame.
	_piece(Vector3(-.88,2.196,.713),Vector3(.024,.141,.021),DARK)
	_piece(Vector3(-.88,2.039,.713),Vector3(.157,.23,.061),"cde9df",.012)
	_piece(Vector3(-.88,2.072,.713),Vector3(.166,.018,.069),BLUE)
	_piece(Vector3(-.88,1.905,.713),Vector3(.065,.043,.05),IVORY)
	_panel(Vector3(-.88,2.013,.747),.114,.071,"e8f7ef")
	_panel(Vector3(-.884,2.024,.75),.079,.016,NAVY)
	_hose([Vector3(-.88,1.891,.713),Vector3(-.941,1.73,.82),Vector3(-.961,1.505,.899),
		Vector3(-.933,1.342,.997),Vector3(-.846,1.252,1.02)],.007,"8ac4bc")
	if full:
		for j in 4:_panel(Vector3(-.88,2.104+j*.011,.745),.016+j*.012,.004,NAVY)
		_piece(Vector3(-.935,1.744,.815),Vector3(.022,.043,.029),BLUE)
		k.box(Vector3(-1.041,1.503,-.206),Vector3(.022,.105,1.366),DARK,F.INOX)

func _bench()->void:
	k.box(Vector3(.72,.979,-.673),Vector3(3.566,.452,.633),NAVY,F.RUBBER)
	for i in 3:
		var x:float=[-.695,-.037,.975][i]
		var cloth:String=["4a6a7a","736053","436c65"][i]
		var face:String=["d99f7f","b57e5b","dd9c77"][i]
		var hair:String=["27262b","785945","272628"][i]
		k.push(Vector3(x,1.174,-.639))
		k.box(Y*.291-Z*.229,Vector3(.518,.667,.126),NAVY,F.RUBBER)
		k.box(Y*.267,Vector3(.393,.536,.284),cloth,F.RUBBER)
		for s:float in [-1.,1.]:
			k.box(X*.112*s+Y*.048+Z*.24,Vector3(.181,.18,.439),NAVY,F.RUBBER)
			k.beam(X*.225*s+Y*.426,X*.21*s+Y*.123+Z*.195,.116,.128,cloth)
			if full:
				k.box(X*.224*s+Y*.111+Z*.228,Vector3(.112,.117,.131),face)
				k.box(X*.112*s-Y*.169+Z*.385,Vector3(.159,.41,.142),NAVY,F.RUBBER)
		k.beam(Vector3(-.184,.495,.152),Vector3(.136,.032,.155),.053,.019,DARK)
		var yaw:float=[.17,-.355,-.42][i]
		var lean:float=[.14,-.176,.118][i]
		k.orient(Vector3(0.,.659,.033),Basis(Y,yaw)*Basis(Z,lean)*Basis(X,.126))
		k.box(O,Vector3(.314,.287,.269),face)
		k.box(Y*.12,Vector3(.336,.103,.288),hair)
		k.box(-Z*.097,Vector3(.334,.223,.099),hair)
		if i!=1:k.box(Y*.068,Vector3(.344,.064,.298),IVORY)
		for s:float in [-1.,1.]:
			_panel(Vector3(s*.065,.009,.139),.053,.012,hair,-.05*s,F.RUBBER)
			if full:_panel(Vector3(s*.064,.034,.139),.063,.013,HAIR,.11*s,F.RUBBER)
		_panel(Vector3(0.,-.075,.139),.06,.011,"652f2b")
		if i==1:_panel(Vector3(.099,-.026,.14),.062,.019,IVORY,.37)
		k.pop()
		k.pop()

func _bottle()->void:
	k.push(Vector3(1.027,.716,.803))
	var n:=16 if full else 9
	_piece(Vector3(.0,.064,-.003),Vector3(.378,.112,.367),DARK,.012)
	k.cylinder(Y*.378,.174,.742,"117769",n,F.ENAMEL)
	k.tube(Y*.748,Y*.814,.174,IVORY,n,F.FAIR,false,.077)
	k.cylinder(Y*.832,.076,.064,BRASS,8,F.INOX)
	for h:float in [.098,.624]:
		k.cylinder(Y*h,.178,.084,DARK,n,F.RUBBER)
		_panel(Y*h+Z*.18,.087,.056,"9caea7",0.,F.INOX)
	_panel(Vector3(0.,.387,.174),.228,.22,IVORY)
	k.ring(Vector3(-.023,.397,.178),.039,.067,"185957",12,F.FAIR)
	k.text("2",Vector3(.074,.34,.181),.063,"185957")
	# The main feed, bottle neck and offset regulator form one assembly.
	k.tube(Vector3(-.19,.883,0.),Vector3(.181,.883,0.),.046,BRASS,7,F.INOX)
	k.cylinder(Vector3(.138,.949,0.),.039,.135,BRASS,7)
	k.tube(Vector3(.138,1.002,0.),Vector3(.138,1.071,0.),.074,"c93925",9,F.FAIR)
	var gauge:=Vector3(-.028,.999,.127)
	k.tube(Y*.872,gauge,.026,BRASS,7)
	k.tube(gauge-Z*.069,gauge+Z*.013,.118,NAVY,n,F.RUBBER)
	k.tube(gauge+Z*.012,gauge+Z*.026,.095,IVORY,n,F.FAIR)
	k.ring(gauge+Z*.028,.068,.08,TEAL,n,F.FAIR)
	k.beam(gauge+Z*.031,gauge+Vector3(.047,.048,.033),.012,.012,"ce3419")
	if full:
		for i in 8:
			var u:=Y.rotated(Z,i*.547-1.94)
			_panel(gauge+u*.073+Z*.03,.006,.014,DARK,i*.547-1.94)
		k.tube(gauge+Z*.035,gauge+Z*.04,.013,NAVY,8)
		k.tube(Vector3(-.173,.693,0.),Vector3(-.173,.899,0.),.023,IVORY,7)
	k.pop()

func _patient()->void:
	# Forward evacuation chair. A foil blanket and a reservoir mask mark
	# the one casualty on continuous oxygen, ahead of the three on the bench.
	k.push(Vector3(-.59,0.,.527))
	k.box(Y*1.321-Z*.168,Vector3(.686,.812,.139),NAVY,F.RUBBER)
	k.box(Y*.883,Vector3(.638,.34,.562),DARK,F.RUBBER)
	_piece(Y*1.514-Z*.074,Vector3(.506,.438,.172),"c6d8d7",.036)
	_piece(Y*1.216+Z*.062,Vector3(.523,.446,.359),"d07b3e",.027)
	_piece(Y*1.057+Z*.327,Vector3(.501,.282,.391),"dc8b3e",.027)
	_piece(Y*.865+Z*.416,Vector3(.483,.277,.203),"bc6836",.019)
	for side:float in [-1.,1.]:
		_piece(Vector3(.291*side,1.091,.202),Vector3(.076,.076,.559),NAVY)
		k.beam(Vector3(.292*side,1.083,.41),Vector3(.292*side,.742,.41),.043,.049,IVORY)
		k.beam(Vector3(.036*side,1.326,.27),Vector3(.207*side,1.41,.236),.112,.051,"f2ae56",F.FAIR)
	# Bandage, black curls and a turned cheek just above the blanket.
	k.orient(Vector3(.012,1.542,.144),Basis(Y,.265)*Basis(Z,.109)*Basis(X,-.09))
	_piece(O,Vector3(.332,.294,.286),"d79775",.014)
	_piece(-Z*.099,Vector3(.356,.278,.142),HAIR,.009)
	_piece(Y*.113,Vector3(.361,.126,.321),HAIR,.011)
	_piece(Y*.067,Vector3(.368,.065,.329),IVORY,.005)
	for side:float in [-1.,1.]:
		_piece(X*.171*side,Vector3(.042,.063,.068),"c58062")
		_panel(Vector3(.069*side,.022,.147),.073,.014,HAIR,.119*side)
		_panel(Vector3(.069*side,-.008,.147),.058,.012,"4c302a",-.066*side)
		k.beam(X*.172*side,Vector3(.073*side,-.064,.184),.013,.019,"74aaab",F.FAIR)
		if full:_panel(Vector3(.111*side,-.031,.146),.05,.013,"b46a56",-.143*side)
	_piece(Vector3(0.,-.077,.156),Vector3(.162,.124,.069),MASK,.016)
	k.tube(Vector3(0.,-.076,.188),Vector3(0.,-.076,.226),.048,"14626d",8)
	k.tube(Vector3(0.,-.076,.226),Vector3(0.,-.076,.249),.025,IVORY,7,F.FAIR)
	var socket:Vector3=k.frame*Vector3(0.,-.076,.241)
	k.pop()
	# A wrapped left arm rests across the knees, with the IV taped to
	# the wrist. Two folds of the rescue blanket overlap the canvas straps.
	k.beam(Vector3(-.219,1.351,.073),Vector3(-.272,1.213,.415),.095,.117,"ba6535",F.FAIR)
	k.beam(Vector3(-.266,1.218,.398),Vector3(-.052,1.217,.487),.103,.093,IVORY,F.FAIR)
	k.beam(Vector3(-.053,1.217,.487),Vector3(.066,1.213,.501),.081,.072,"bc8069",F.FAIR)
	_piece(Vector3(-.219,1.265,.42),Vector3(.067,.031,.061),BLUE)
	_panel(Vector3(.029,1.337,.255),.277,.041,"764c34",-.15)
	_panel(Vector3(.093,1.324,.259),.063,.066,IVORY,-.15)
	if full:
		for i in 6:_panel(Vector3(-.171+i*.066,.914,.521),.012,.09,"f7b665",.25)
		for i in 3:_panel(Vector3(.057,1.226-i*.015,.544),.036,.009,"925945",-.06)
		for i in 2:_panel(Vector3(.017,1.106+i*.025,.527),.389,.009,"f1b76e",-.033)
		k.beam(Vector3(-.16,1.217,.445),Vector3(-.149,1.217,.448),.106,.103,"bed2d2",F.FAIR)
	k.pop()
	_hose([k.frame.affine_inverse()*socket,Vector3(-.452,1.287,1.053),Vector3(-.325,1.226,1.092),
		Vector3(-.09,1.252,1.109),Vector3(.151,1.206,1.098),Vector3(.389,1.173,1.067),
		Vector3(.584,1.209,1.009),Vector3(.729,1.36,.964),Vector3(.851,1.592,.807)],.014,CYAN)

func _physician()->void:
	# Kneeling beside the chair with a hand on the regulator and the
	# second hand supporting the feed tube. No rig or actor physics.
	k.push(Vector3(.288,0.,.523))
	k.face(Vector3(0.,.718,.016),X*.643,-Z*.701,"0d1e22",F.RUBBER)
	for s:float in [-1.,1.]:
		var knee:=Vector3(.142*s,.814,.143-.063*s)
		k.beam(Vector3(.109*s,1.181,.0),knee,.174,.19,NAVY,F.FAIR)
		_piece(knee-Z*.152,Vector3(.183,.19,.448),DARK,.014)
		_piece(knee+Z*.072,Vector3(.196,.166,.102),"33536b",.019)
		_panel(knee+Z*.126,.141,.021,"728c94")
		_panel(knee+Z*.126+Y*.053,.13,.012,DARK)
	_piece(Y*1.171,Vector3(.421,.226,.267),"266572",.021)
	_piece(Y*1.425,Vector3(.438,.481,.294),IVORY,.024)
	_piece(Y*1.619,Vector3(.486,.119,.285),IVORY,.018)
	_piece(Y*1.697+Z*.024,Vector3(.174,.133,.129),SKIN)
	_panel(Vector3(0.,1.484,.151),.157,.349,TEAL)
	_panel(Vector3(0.,1.335,.161),.095,.053,DARK)
	for s:float in [-1.,1.]:
		_panel(Vector3(s*.084,1.559,.159),.082,.255,"b6d4d0",-.417*s)
		_hose([Vector3(s*.081,1.677,.046),Vector3(s*.128,1.609,.165),
			Vector3(s*.092,1.476,.17),Vector3(.01,1.428,.175)],.011,DARK)
		if full:
			_panel(Vector3(s*.133,1.304,.153),.126,.113,"cddbd6")
			_panel(Vector3(s*.133,1.346,.155),.127,.032,IVORY)
	_panel(Vector3(-.15,1.533,.179),.103,.077,"36728e")
	_panel(Vector3(-.15,1.533,.181),.016,.061,IVORY)
	_panel(Vector3(-.15,1.533,.182),.056,.016,IVORY)
	_panel(Vector3(.151,1.49,.171),.096,.068,NAVY)
	_panel(Vector3(.151,1.51,.176),.079,.012,CYAN)
	_panel(Vector3(.151,1.484,.176),.064,.009,IVORY)
	k.tube(Vector3(.012,1.417,.175),Vector3(.012,1.417,.193),.034,DARK,8)
	k.tube(Vector3(.012,1.417,.194),Vector3(.012,1.417,.20),.023,"bdcece",8)
	k.pop()
	# Glove cuffs and closed fingers are visible from the plug position.
	var left:=Vector3(-.083,1.253,1.064)
	var right:=Vector3(.81,1.599,.854)
	for joints in [[Vector3(.064,1.59,.542),Vector3(-.075,1.326,.68),left],
				[Vector3(.514,1.595,.542),Vector3(.651,1.363,.631),right]]:
		var a:Vector3=joints[0]
		var b:Vector3=joints[1]
		var c:Vector3=joints[2]
		k.beam(a,b,.139,.147,IVORY,F.FAIR)
		_piece(a,Vector3(.126,.128,.169),IVORY,.015)
		_piece(b,Vector3(.126,.109,.123),"ccdedb",.015)
		k.beam(b,b.lerp(c,.768),.121,.124,IVORY,F.FAIR)
		k.beam(b.lerp(c,.713),c,.107,.092,BLUE,F.FAIR)
		_piece(c,Vector3(.117,.099,.096),GLOVE,.017)
		_piece(c+Vector3(.046,.045,.012),Vector3(.048,.042,.072),GLOVE,.007)
		if full:
			for j in 3:
				_piece(c+Vector3(-.031+j*.031,-.014,.045),Vector3(.029,.063,.027),"74bfee",.006)

func portrait(tier:int)->ArrayMesh:
	k=Kit.new()
	k.layer=k.background
	full=tier>0
	_piece(Y*.126,Vector3(.342,.307,.303),SKIN,.012)
	_piece(Y*.137-Z*.118,Vector3(.356,.283,.113),HAIR,.011)
	_piece(Y*.242,Vector3(.356,.115,.318),HAIR,.017)
	_piece(Y*.296,Vector3(.382,.113,.352),TEAL,.018)
	_piece(Y*.347-Z*.012,Vector3(.342,.046,.296),"43b5b1",.008)
	_piece(Y*.247,Vector3(.387,.031,.359),"5ccec2")
	# Folded paper mask, bridge wire and fabric cap.
	_piece(Y*.042+Z*.162,Vector3(.296,.137,.05),MASK,.011)
	_panel(Vector3(0.,.095,.19),.268,.014,IVORY)
	_panel(Vector3(0.,.003,.19),.271,.012,"52969d")
	_panel(Vector3(0.,.273,.182),.087,.043,IVORY)
	for s:float in [-1.,1.]:
		_piece(Vector3(s*.172,.099,-.014),Vector3(.031,.081,.059),"c77858")
		_piece(Vector3(s*.167,.19,.046),Vector3(.025,.104,.155),"4c312d")
		_panel(Vector3(.069*s,.142,.154),.068,.041,IVORY)
		_panel(Vector3(.069*s,.135,.157),.034,.033,"3e2a25")
		_panel(Vector3(.069*s,.163,.159),.069,.007,HAIR)
		_panel(Vector3(.069*s,.191,.158),.079,.014,HAIR,.128*s)
		_panel(Vector3(.064*s,.145,.16),.01,.01,IVORY)
		k.beam(Vector3(.14*s,.067,.172),Vector3(.184*s,.103,-.002),.013,.012,IVORY,F.FAIR)
		if full:
			_panel(Vector3(s*.117,.116,.159),.039,.011,"cc7961")
			_panel(Vector3(s*.117,.277,.18),.034,.012,"0b6671")
			k.beam(Vector3(.14*s,-.006,.168),Vector3(.184*s,.068,-.01),.012,.011,IVORY,F.FAIR)
			_piece(Vector3(s*.141,.225,.151),Vector3(.042,.051,.036),"41292b",.004)
	if full:
		for j in 3:_panel(Vector3(0.,.019+j*.021,.189),.233,.006,"6cbfc1")
	_panel(Vector3(0.,.273,.185),.018,.037,TEAL)
	_panel(Vector3(0.,.273,.186),.041,.012,TEAL)
	return k.background.mesh()

static func watch(head:MeshInstance3D,time:float,power:float)->void:
	# Evaluate from absolute time so replay, reduced motion and quality
	# changes can jump directly to the inspection pose.
	var elapsed:=maxf(0.,time-power) if power>=0. else 0.
	var inspect:=smoothstep(.41,1.17,elapsed)
	var nod:=smoothstep(1.13,1.51,elapsed)-smoothstep(1.57,2.02,elapsed)
	var yaw:=lerpf(-.29,.971,inspect)+sin(time*1.23)*.041
	var pitch:=lerpf(.198,.228,inspect)+nod*.14+sin(time*1.64)*.015
	head.basis=Basis(Y,yaw)*Basis(X,pitch)*Basis(Z,-.032)
