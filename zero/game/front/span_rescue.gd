## One crew, cot and passenger in a single skinned draw. All joint poses
## are evaluated from the signal time so a retry can replay the crossing.
extends MeshInstance3D

const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const BOTH:=[-1.,1.]
const SOLID:="243445"
const PANTS:="234060"
const STEEL:="81939b"
const GLOVE:="5be1e4"
const WHITE:="fff9df"
const BLACK:="141e25"
const HAIR:="482f27"
const SKIN:="ecae85"
const BOOT:="151c25"
const WARM:="ff6931"
const HIGH:="fadd49"
const CLOTH:="138d99"
const DISTANCE:=5.30
const STRIDE:=DISTANCE/5.
const RUN:=4.81
const EASE:=.54
const END:=Vector3(-6.51,.0,-105.76)
const ANGLE:=.531
const HIP:=1.631
const WHEEL:=.118
const ANKLE:=.123
const BAR:=1.205

# Joint 0 is the frame. 1 and 2 are the axles. 3-5 form the passenger's
# head and waving arm. Each porter has a neck and six lower limb joints.
const JOINTS:=20
const PORTERS:=6
const SETTLED:=RUN+.82
var _rig:Skeleton3D
var _kit:Kit
var _bones:=PackedInt32Array()
var _weights:=PackedFloat32Array()
var _joint:=0
var _lite:=false
var _green:=-1.
var _last:=-1.

func setup(field:Node3D,paint:Material,tier:int)->void:
	name="BridgeTransfer"
	layers=2|16
	_lite=tier==0
	material_override=paint
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tier>1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig=Skeleton3D.new()
	_rig.name="Crew"
	add_child(_rig)
	var links:=Skin.new()
	for j in JOINTS:
		_rig.add_bone("Part%d"%j)
		links.add_bind(j,Transform3D.IDENTITY)
	skeleton=NodePath("Crew")
	skin=links
	_kit=Kit.new()
	_kit.layer=_kit.background
	_cot()
	_passenger()
	_porter(-1.,PORTERS)
	_porter(1.,PORTERS+7)
	_tag(-1)
	var data:=_kit.background
	var attrs:=[]
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX]=data.points
	attrs[Mesh.ARRAY_NORMAL]=data.normals
	attrs[Mesh.ARRAY_COLOR]=data.colors
	attrs[Mesh.ARRAY_TEX_UV]=data.uv
	attrs[Mesh.ARRAY_INDEX]=data.idx
	attrs[Mesh.ARRAY_BONES]=_bones
	attrs[Mesh.ARRAY_WEIGHTS]=_weights
	var packet:=ArrayMesh.new()
	packet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
	mesh=packet
	custom_aabb=AABB(Vector3(-2.25,-.1,-.56),Vector3(4.5,2.48,1.12))
	_kit=null
	_bones=PackedInt32Array()
	_weights=PackedFloat32Array()
	visible=false
	rotation.y=ANGLE
	field.add_child(self)

func _tag(index:int)->void:
	var first:=_bones.size()
	var end:=_kit.background.points.size()*4
	_bones.resize(end)
	_weights.resize(end)
	for offset in range(first,end,4):
		_bones[offset]=_joint
		_weights[offset]=1.
	_joint=index

func _cot()->void:
	# Fold-down feet, scissor braces and a shallow oxygen tray.
	var k:=_kit
	k.box(Y*.249,Vector3(1.483,.071,.441),STEEL)
	k.box(Vector3(-.371,.349,.0),Vector3(.534,.206,.373),WARM)
	k.box(Vector3(-.371,.445,.0),Vector3(.54,.043,.391),WHITE)
	k.box(Vector3(-.371,.372,.19),Vector3(.189,.156,.014),CLOTH)
	k.face(Vector3(-.371,.372,.199),X*.122,Y*.041,WHITE,F.FAIR)
	k.face(Vector3(-.371,.372,.201),X*.041,Y*.122,WHITE,F.FAIR)
	for s:float in BOTH:
		k.box(Vector3(.0,.196,.278*s),Vector3(1.651,.069,.05),STEEL,F.INOX)
		k.box(Vector3(.0,.816,.306*s),Vector3(2.121,.078,.07),WARM)
		k.beam(Vector3(-.675,.212,s*.259),Vector3(.602,.802,s*.259),.068,.066,STEEL,F.INOX)
		k.beam(Vector3(.675,.212,s*.282),Vector3(-.602,.802,s*.282),.077,.062,HIGH)
		k.box(Vector3(.0,.528,.326*s),Vector3(.143,.123,.041),SOLID)
		k.box(Vector3(-.099,1.049,.36*s),Vector3(1.312,.057,.049),HIGH)
		k.box(Vector3(-.139,.935,.352*s),Vector3(.787,.155,.025),WARM)
		k.box(Vector3(-.139,.953,.368*s),Vector3(.617,.053,.013),WHITE,F.FAIR)
		if not _lite:
			for x:float in [-.729,-.302,.209,.53]:
				k.box(Vector3(x,.941,s*.352),Vector3(.032,.216,.036),STEEL,F.INOX)
			k.tube(Vector3(.037,.362,s*.091),Vector3(.578,.362,s*.091),.093,"acd7cd",8)
			k.tube(Vector3(.576,.362,s*.091),Vector3(.665,.362,s*.091),.054,STEEL,6)
		for d:float in BOTH:
			k.beam(Vector3(.91*s,.817,.294*d),Vector3(BAR*s,.985,.283*d),.053,.049,STEEL,F.INOX)
			k.box(Vector3(.698*s,.17,.263*d),Vector3(.104,.145,.041),SOLID)
		k.box(Vector3(BAR*s,.985,.0),Vector3(.067,.067,.618),BLACK)
		k.box(Vector3(s*.698,.021,.0),Vector3(.294,.004,.798),"292c2b",F.RUBBER)
	k.box(Y*.82,Vector3(2.014,.072,.59),SOLID)
	k.box(Vector3(-.364,.923,.0),Vector3(1.286,.142,.628),"c3dedc")
	k.orient(Vector3(.395,1.123,.0),Basis(Z,.737))
	k.box(-Y*.094,Vector3(1.055,.059,.594),STEEL)
	k.box(O,Vector3(1.026,.139,.627),WHITE)
	k.box(X*.312+Y*.086,Vector3(.419,.158,.601),"deefde")
	k.pop()
	for side in 2:
		_tag(side+1)
		for d:float in BOTH:
			k.tube(Z*.271*d,Z*.352*d,WHEEL,BLACK,8 if _lite else 12,F.RUBBER)
			k.tube(Z*.352*d,Z*.361*d,.073,WHITE,8,F.INOX)
			k.box(Vector3(.0,.0,.362*d),Vector3(.11,.034,.007),SOLID)
	_tag(0)

# A common block scale for all three faces. Features look along local +Z.
func _portrait(tone:String,cap:String)->void:
	var k:=_kit
	var mask:=cap!=""
	k.box(O,Vector3(.31,.293,.284),tone,0,.0 if _lite else .012)
	k.box(Vector3(.0,.102,-.086),Vector3(.333,.147,.163),HAIR)
	for s:float in BOTH:
		k.box(Vector3(s*.163,-.012,-.024),Vector3(.033,.067,.055),tone)
		k.box(Vector3(s*.152,.062,.0),Vector3(.025,.101,.243),HAIR)
		k.box(Vector3(s*.068,.021,.144),Vector3(.069,.046,.009),"fff5e2")
		k.box(Vector3(s*.063,.022,.151),Vector3(.029,.04,.009),BLACK)
		k.box(Vector3(s*.068,.061,.147),Vector3(.076,.013,.012),HAIR)
		if not _lite:k.box(Vector3(.065*s-.007,.031,.158),Vector3(.009,.009,.004),WHITE,F.LIT)
	if mask:
		k.box(Vector3(.0,-.083,.121),Vector3(.293,.146,.101),"d9fcf9")
		k.box(Vector3(.0,-.077,.174),Vector3(.215,.018,.006),"9fc5bf")
		k.box(Y*.156,Vector3(.369,.121,.34),cap,0,.0 if _lite else .015)
		k.box(Y*.214,Vector3(.312,.044,.278),WHITE)
		k.box(Vector3(.0,.113,.101),Vector3(.368,.025,.241),cap)
		k.box(Vector3(.0,.165,.174),Vector3(.089,.052,.016),WARM,F.FAIR)
		for s:float in BOTH:
			k.box(Vector3(s*.165,-.027,.068),Vector3(.012,.026,.171),"eaf8ee")
			k.box(Vector3(s*.182,.162,.0),Vector3(.013,.038,.213),HIGH,F.FAIR)
	else:
		k.box(Vector3(.0,.141,-.009),Vector3(.339,.118,.323),HAIR)
		k.box(Vector3(.0,.112,.0),Vector3(.349,.059,.333),WHITE,F.FAIR)
		k.box(Vector3(.101,.12,.167),Vector3(.054,.066,.014),"d8cbb7")
		k.box(Vector3(.0,-.071,.145),Vector3(.082,.013,.009),"782e22")
		for s:float in BOTH:
			k.box(Vector3(.045*s,-.064,.147),Vector3(.02,.015,.009),"782e22")
		k.box(Vector3(.102,-.029,.149),Vector3(.057,.024,.011),WHITE)

func _passenger()->void:
	var k:=_kit
	k.box(Vector3(-.405,1.076,.0),Vector3(.952,.202,.526),CLOTH)
	k.box(Vector3(-.344,1.174,.0),Vector3(.865,.054,.471),"27a6a2")
	for s:float in BOTH:
		k.box(Vector3(-.917,1.08,s*.117),Vector3(.156,.186,.171),SOLID)
	k.orient(Vector3(.129,1.23,.0),Basis(Z,.718))
	k.box(O,Vector3(.544,.285,.399),"305685")
	k.box(X*.265,Vector3(.066,.257,.319),HIGH)
	k.box(X*.344,Vector3(.142,.147,.164),SKIN)
	k.box(-X*.23,Vector3(.209,.33,.514),CLOTH)
	k.box(-X*.155,Vector3(.057,.333,.517),"77cfc0")
	k.pop()
	for x:float in [-.65,-.17]:
		k.box(Vector3(x,1.116,.0),Vector3(.056,.188,.547),SOLID,F.FAIR)
		k.box(Vector3(x,1.195,.0),Vector3(.07,.035,.218),STEEL)
	k.beam(Vector3(.24,1.336,-.19),Vector3(-.082,1.241,-.19),.113,.125,PANTS)
	k.beam(Vector3(-.082,1.241,-.19),Vector3(-.161,1.27,-.041),.119,.107,SKIN)
	_tag(3)
	_portrait(SKIN,"")
	_tag(4)
	k.box(-X*.146,Vector3(.369,.142,.141),"305685")
	k.box(-X*.239,Vector3(.072,.146,.149),HIGH)
	_tag(5)
	k.box(Y*.109,Vector3(.133,.281,.129),"305685")
	k.box(Y*.235,Vector3(.138,.061,.136),HIGH,F.FAIR)
	k.box(Y*.276,Vector3(.117,.063,.105),WHITE,F.FAIR)
	k.box(Y*.357,Vector3(.141,.138,.091),SKIN,F.FAIR)
	k.box(Vector3(-.084,.352,.006),Vector3(.051,.084,.08),SKIN,F.FAIR)
	if not _lite:
		for j in 4:
			k.box(Vector3(-.051+j*.034,.438,.0),Vector3(.031,.083-.011*absf(j-1.5),.078),SKIN,F.FAIR)
	else:k.box(Y*.437,Vector3(.137,.068,.077),SKIN,F.FAIR)
	_tag(0)

func _porter(s:float,joint:int)->void:
	var k:=_kit
	var coat:=WARM if s<0. else "ed5526"
	var cap:=WHITE if s<0. else "56c9c8"
	k.push(X*s*HIP)
	k.box(Y*.877,Vector3(.282,.17,.392),PANTS)
	k.box(Y*1.178,Vector3(.308,.541,.417),coat,F.FAIR)
	k.box(Y*.959,Vector3(.333,.099,.425),SOLID)
	k.box(Y*1.082,Vector3(.327,.053,.425),HIGH,F.FAIR)
	k.box(Y*1.318,Vector3(.329,.058,.426),WHITE,F.FAIR)
	k.box(Y*1.421,Vector3(.326,.091,.42),SOLID)
	k.box(Y*1.48,Vector3(.163,.118,.195),SOLID)
	k.box(Vector3(s*.224,1.211,.0),Vector3(.166,.381,.351),CLOTH)
	k.box(Vector3(s*.259,1.279,.0),Vector3(.122,.087,.377),WHITE)
	k.face(Vector3(s*.311,1.138,.0),Z*(-.128*s),Y*.049,WHITE,F.FAIR)
	k.face(Vector3(s*.313,1.138,.0),Z*(-.05*s),Y*.128,WHITE,F.FAIR)
	k.box(Vector3(-s*.163,1.18,.0),Vector3(.021,.414,.028),SOLID)
	for d:float in BOTH:
		k.box(Vector3(.036*s,.976,.246*d),Vector3(.157,.139,.09),SOLID)
		var shoulder:=Vector3(-s*.038,1.335,.265*d)
		var elbow:=Vector3(-s*.166,1.078,.305*d)
		var grip:=Vector3(s*(BAR-HIP),.985,.24*d)
		k.beam(shoulder,elbow,.165,.174,coat)
		k.box(shoulder,Vector3(.184,.163,.156),HIGH,F.FAIR)
		k.box(shoulder-Y*.072,Vector3(.175,.047,.167),WHITE,F.FAIR)
		k.box(elbow,Vector3(.152,.153,.128),SOLID)
		k.beam(elbow,grip,.145,.148,coat)
		k.box(grip+X*.063*s+Y*.024,Vector3(.065,.131,.144),WHITE)
		k.box(grip,Vector3(.154,.132,.133),GLOVE,F.FAIR)
		if not _lite:
			k.box(Vector3(.098*s,1.187,.213*d),Vector3(.042,.44,.024),HIGH)
			k.box(Vector3(.054*s,.996,.297*d),Vector3(.097,.032,.014),STEEL)
			k.box(grip-Y*.039+X*s*.047,Vector3(.097,.059,.089),"228b91")
	k.pop()
	_tag(joint)
	_portrait("cb8a67" if s>0. else "e4b48b",cap)
	for leg in 2:
		_tag(joint+leg*3+1)
		k.box(-Y*.184,Vector3(.178,.479,.164),PANTS)
		k.box(-Y*.383,Vector3(.186,.134,.17),SOLID)
		_tag(joint+leg*3+2)
		k.box(-Y*.198,Vector3(.163,.436,.156),PANTS)
		k.box(-Y*.213,Vector3(.168,.046,.167),HIGH,F.FAIR)
		k.box(-Y*.346,Vector3(.176,.124,.161),BOOT)
		_tag(joint+leg*3+3)
		k.box(Vector3(-s*.037,-.029,.0),Vector3(.276,.123,.164),BOOT)
		k.box(Vector3(-s*.037,-.083,.0),Vector3(.282,.052,.17),SOLID)
		k.box(Vector3(-s*.111,.014,.0),Vector3(.089,.051,.157),BOOT)
	_tag(0)

func signal_changed(open:bool,time:float)->void:
	if not open:
		_green=-1.
		_last=-1.
		visible=false
	elif _green<.0:
		_green=time
		seek(time)

# Distance integrates a linear acceleration and deceleration. Phase is
# measured in metres, so the stance foot stays planted during braking.
func _distance(t:float)->float:
	var speed:=DISTANCE/(RUN-EASE)
	if t<EASE:return speed*t*t/(2.*EASE)
	if t>RUN-EASE:return DISTANCE-speed*pow(maxf(.0,RUN-t),2.)/(2.*EASE)
	return speed*(t-EASE*.5)

func _pose(joint:int,p:Vector3,basis:=Basis.IDENTITY)->void:
	_rig.set_bone_pose(joint,Transform3D(basis,p))

func _limb(joint:int,p:Vector3,q:Vector3)->void:
	var axis:=q-p
	_pose(joint,p,Basis(Z,atan2(axis.x,-axis.y)))

func _walk(s:float,joint:int,dist:float,t:float)->void:
	var cycle:=dist/STRIDE+(.523 if s<0. else .023)
	var nod:=sin(cycle*TAU*2.)*.021
	var attention:=smoothstep(.24,1.53,t)-.73*smoothstep(4.61,6.47,t)
	_pose(joint,Vector3(s*(HIP-.033),1.607+nod*.41,.0),
			Basis(Y,-s*(1.35-attention*.549))*Basis(X,.091+nod))
	for leg in 2:
		var start:=joint+leg*3+1
		var foot_phase:=fposmod(cycle+.5*leg,1.)
		var swing:=clampf((foot_phase-.547)/.453,.0,1.)
		var step:=STRIDE*(foot_phase-.2735-smoothstep(.0,1.,swing))
		var lift:=.104*pow(sin(PI*swing),2.)
		# Set the trailing foot down before bringing in the other foot.
		# Briefly unweight each sole; never drag it under the frame.
		var settle:=clampf((t-RUN-(.414 if step<0. else .0))/.398,.0,1.)
		step*=1.-.51*smoothstep(.0,1.,settle)
		lift+=.058*pow(sin(PI*settle),2.)
		var hip:=Vector3(s*HIP,.881,(leg-.5)*.203)
		var ankle:=Vector3(s*HIP+step,ANKLE+lift,hip.z)
		var axis:=hip-ankle
		var bend:=sqrt(maxf(.0,.424*.424-axis.length_squared()*.25))
		var knee:=(hip+ankle)*.5+Vector3(-axis.y,axis.x,.0).normalized()*s*bend
		_limb(start,hip,knee)
		_limb(start+1,knee,ankle)
		_pose(start+2,ankle,Basis(Z,s*lift*sin(TAU*swing)*2.))

func seek(time:float)->void:
	if _green<.0:return
	var t:=maxf(.0,time-_green)
	if get_parent().get("reduced")==true:t=5.92
	if _lite:t=floorf(t*24.)/24.
	if is_equal_approx(_last,t):return
	var walking:=t<SETTLED or _last<SETTLED
	_last=t
	visible=true
	if walking:
		var dist:=_distance(t)
		position=END+transform.basis.x*(DISTANCE-dist)
		for side in 2:
			_pose(side+1,Vector3(.698*(2*side-1),WHEEL+.014,.0),Basis(Z,dist/WHEEL))
		_walk(-1.,PORTERS,dist,t)
		_walk(1.,PORTERS+7,dist,t)
	# Turn toward the bridge, then wave while crossing. A later
	# approach still catches the passenger's shorter returning salute.
	var turn:=smoothstep(.33,1.41,t)
	var phase:=fposmod(maxf(.0,t-8.7),8.1)
	var greet:=(smoothstep(.91,1.79,t)-smoothstep(7.45,8.45,t)
			+smoothstep(.0,.871,phase)-smoothstep(3.34,4.18,phase))
	var swing:=.43*sin(t*5.73)+.057*sin(t*11.61)
	_pose(3,Vector3(.481,1.572,.0),Basis(Y,lerpf(-1.338,-.601,turn))*Basis(X,-.121+.048*cos(3.1*t)))
	var shoulder:=Vector3(.256,1.37,.224)
	var upper:=Basis(Z,lerpf(.651,-.527,greet))
	var palm:=Basis(Z,lerpf(1.642,.29+swing,greet))*Basis(Y,-.48)
	_pose(4,shoulder,upper)
	_pose(5,shoulder+upper*(-X*.296),palm)
