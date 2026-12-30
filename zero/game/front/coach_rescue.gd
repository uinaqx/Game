## Two jammed vestibules flanking the ticket office. A folded gate and
## high sill close each opening. The occupants stay behind the original
## metal hit surface. Only the raised forearm and one head need joints.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const MID:="414853"
const LOW:="17232b"
const IVORY:="efe7cc"
const OCHRE:="f6ad36"
const CLOTH:="c95322"
const JADE:="286666"
const SKIN:="e0a177"
const PALE:="e3b498"
const WIDTH:=2.11
const DEPTH:=1.25
const SILL:=.794
const ARM:=Vector3(-.582,1.413,-.21)
const PATIENT:=Vector3(.359,1.016,-.461)
const FACE:=Vector3(.0,.146,.014)

# Return the bay's outward normal, or zero for a conventional coach.
static func side(id:int,car:int)->float:
	if id==4 and car==1:return 1.
	if id==5:return -1.
	return .0

static func center(length:float)->float:
	return (length-1.)*.3125

# Recess the two existing body panels into the vehicle. Window glass
# and trim still run along the untouched portions of the outer skin.
static func shell(k:Kit,l:float,s:float,body:String)->void:
	k.push(Vector3.ZERO,s*PI*.5)
	for tier in 2:
		var h:=.995 if tier==0 else 1.69
		var y:=1.22 if tier==0 else 2.55
		var depth:=4.125 if tier==0 else 4.146
		var tint:=body if tier==0 else "e2dec9"
		var gap:=center(l)
		k.box(Vector3(.0,y,-DEPTH*.5),Vector3(l,h,depth-DEPTH),tint,F.ENAMEL)
		for sign_x:float in SIDES:
			var w:=(l-WIDTH)*.5-sign_x*gap
			k.box(Vector3(sign_x*(l-w)*.5,y,(depth-DEPTH)*.5),Vector3(w,h,DEPTH),tint,F.ENAMEL)
	k.pop()

static func stripe(k:Kit,y:float,z:float,l:float,h:float,tint:String,opening:float,kind:int=0)->void:
	if opening<=.0:
		k.face(Vector3(.0,y,z),X*l,Y*h,tint,kind)
		return
	for s:float in SIDES:
		var w:=(l-WIDTH)*.5-s*opening
		k.face(Vector3(s*(l-w)*.5,y,z),X*w,Y*h,tint,kind)

# Small facial and uniform parts belong to the occupant at every tier.
static func _piece(k:Kit,p:Vector3,size:Vector3,tint:String,edge:float=.0)->void:
	k._solid(p,size,tint,F.RUBBER,edge if k.tier else .0)

static func _limb(k:Kit,a:Vector3,b:Vector3,w:float,tint:String)->void:
	var v:=(b-a).normalized()
	var x:=v.cross(Z).normalized()
	var y:=v.cross(x)
	k.orient((a+b)*.5,Basis(x,y,v))
	_piece(k,Vector3.ZERO,Vector3(w,w,a.distance_to(b)+.045),tint)
	k.pop()

# Faces look along local +Z. The medic's reflective helmet, the woman's
# tied hair and the injured passenger's dressing break up the silhouettes.
static func _head(k:Kit,kind:int)->void:
	var skin:=SKIN if kind in [0,2] else PALE
	var hair:="2f2728" if kind!=1 else "595550"
	_piece(k,FACE,Vector3(.331,.312,.297),skin,.014)
	_piece(k,Vector3(.0,.221,-.095),Vector3(.368,.261,.172),hair)
	_piece(k,Vector3(.0,.304,.0),Vector3(.373,.081,.321),hair,.012)
	for s:float in SIDES:
		_piece(k,Vector3(.166*s,.118,.0),Vector3(.033,.069,.054),skin)
		_piece(k,Vector3(.161*s,.218,.05),Vector3(.028,.138,.164),hair)
		var p:=Vector3(.068*s,.142,.165)
		var shut:=kind==3
		if not shut:
			k.face(p,X*.068,Y*.038,IVORY)
			k.face(p+Z*.002+X*.005,X*.035,Y*.04,LOW)
		k.face(p+Y*(.0 if shut else .019)+Z*.004,X*.07+Y*(s*.006),Y*.009,LOW)
		k.face(p+Y*.054+Z*.003,X*.081-Y*.017*s,Y*.014,hair)
		if kind==3:
			_piece(k,Vector3(s*.171,.134,-.041),Vector3(.042,.332,.143),hair)
	k.face(Vector3(.0,.039,.166),X*.064,Y*(.026 if kind==0 else .014),"763d31")
	match kind:
		0:
			_piece(k,Vector3(.0,.314,-.181),Vector3(.167,.167,.146),hair,.029)
			_piece(k,Vector3(.0,.252,-.162),Vector3(.143,.048,.137),JADE)
			k.face(Vector3(-.073,.274,.171),X*.143+Y*.051,Y*.064,hair)
		1:
			_piece(k,Vector3(.0,.247,.008),Vector3(.369,.068,.342),IVORY)
			k.face(Vector3(.091,.236,.183),X*.055,Y*.042,"b99d80")
			k.face(Vector3(-.089,.077,.167),X*.079+Y*.021,Y*.024,IVORY)
		2:
			_piece(k,Vector3(.0,.304,.0),Vector3(.408,.154,.396),IVORY,.035)
			_piece(k,Vector3(.0,.243,.047),Vector3(.422,.045,.43),"c3cdd1")
			_piece(k,Vector3(.0,.306,.0),Vector3(.076,.171,.413),CLOTH)
			_piece(k,Vector3(.0,.284,.217),Vector3(.161,.059,.058),MID)
			k.face(Vector3(.0,.284,.249),X*.106,Y*.027,"f1ebcf",F.LIT)
		3:
			k.face(Vector3(-.039,.259,.166),X*.198+Y*.064,Y*.067,hair)
			k.face(Vector3(.079,.079,.167),X*.067-Y*.023,Y*.022,IVORY)

static func _stand(k:Kit,x:float,z:float,coat:String)->void:
	for s:float in SIDES:
		var q:=Vector3(x+s*.119,.0,z+s*.041)
		k.face(q+Y*.001,X*.252,-Z*.463,"1c1d21",F.RUBBER)
		k.face(q+Y*.002+Z*.026,X*.215,-Z*.371,"10151b",F.RUBBER)
		_piece(k,q+Y*.067+Z*.054,Vector3(.194,.126,.32),LOW)
		_piece(k,q+Y*.45,Vector3(.187,.711,.223),MID)
	_piece(k,Vector3(x,1.085,z),Vector3(.432,.607,.304),coat,.018)
	_piece(k,Vector3(x,1.382,z),Vector3(.159,.152,.157),SKIN)
	k.face(Vector3(x,1.063,z+.155),X*.022,Y*.504,LOW)
	k.face(Vector3(x,1.183,z+.156),X*.289,Y*.04,IVORY)

static func _stranded(k:Kit)->void:
	# Two commuters brace together by the broken door of the amber car.
	_stand(k,-.346,-.522,"d89135")
	_piece(k,Vector3(-.346,1.37,-.501),Vector3(.399,.126,.351),JADE,.022)
	_piece(k,Vector3(-.488,1.199,-.345),Vector3(.096,.333,.037),JADE)
	k.push(Vector3(-.346,1.427,-.489),.164)
	_head(k,0)
	k.pop()
	_limb(k,Vector3(-.578,1.297,-.504),ARM,.153,"d89135")
	_stand(k,.24,-.537,"326093")
	k.orient(Vector3(.235,1.389,-.479),Basis(Z,.139)*Basis(X,.117))
	_head(k,1)
	k.pop()
	# A hand on the other shoulder, with the free arm cradled in a sling.
	_limb(k,Vector3(-.166,1.332,-.623),Vector3(.428,1.371,-.712),.139,"d89135")
	_piece(k,Vector3(.462,1.337,-.573),Vector3(.139,.122,.183),SKIN)
	_limb(k,Vector3(.492,1.272,-.536),Vector3(.536,.97,-.398),.154,"326093")
	_limb(k,Vector3(.527,.98,-.38),Vector3(.168,1.076,-.302),.154,IVORY)
	_piece(k,Vector3(.11,1.086,-.281),Vector3(.124,.12,.112),PALE)
	_limb(k,Vector3(.039,1.322,-.515),Vector3(-.026,1.029,-.342),.146,"326093")
	_limb(k,Vector3(-.022,1.024,-.342),Vector3(.166,.882,-.265),.142,"326093")
	_piece(k,Vector3(.217,.836,-.234),Vector3(.132,.132,.139),PALE)
	_limb(k,Vector3(.18,1.094,-.225),Vector3(.392,1.373,-.449),.037,IVORY)

static func _medic(k:Kit)->void:
	# One hand steadies a seated passenger while the other checks her wrist.
	_piece(k,Vector3(.414,.284,-.686),Vector3(.942,.55,.774),MID)
	_piece(k,Vector3(.414,.541,-.686),Vector3(.948,.096,.781),JADE)
	_piece(k,Vector3(.414,.861,-.989),Vector3(.948,.561,.168),JADE)
	for s:float in SIDES:
		var x:=.354+.134*s
		_piece(k,Vector3(x,.657,-.437),Vector3(.207,.159,.498),MID)
		_piece(k,Vector3(x,.367,-.215),Vector3(.202,.592,.196),MID)
		_piece(k,Vector3(x,.073,-.193),Vector3(.213,.139,.284),LOW)
	k.face(Vector3(.386,.591,-.558),X*.636,-Z*.471,"153838",F.RUBBER)
	_piece(k,Vector3(.354,.842,-.581),Vector3(.43,.413,.31),"8d515e",.021)
	_piece(k,Vector3(.35,1.035,-.507),Vector3(.181,.174,.197),PALE)
	_limb(k,Vector3(.59,.959,-.562),Vector3(.648,.747,-.341),.142,"8d515e")
	_limb(k,Vector3(.638,.746,-.336),Vector3(.397,.808,-.294),.127,"8d515e")
	_piece(k,Vector3(.332,.811,-.296),Vector3(.124,.106,.128),PALE)
	_limb(k,Vector3(.151,.976,-.566),Vector3(.066,.723,-.338),.14,"8d515e")
	_limb(k,Vector3(.061,.714,-.335),Vector3(-.073,.899,-.218),.126,"8d515e")
	_piece(k,Vector3(-.112,.935,-.201),Vector3(.126,.118,.127),PALE)
	_stand(k,-.452,-.545,CLOTH)
	for s:float in SIDES:
		k.face(Vector3(-.452+s*.128,1.252,-.386),X*.061,Y*.249,IVORY,F.FAIR)
	k.face(Vector3(-.452,1.023,-.382),X*.435,Y*.078,"e6e599",F.FAIR)
	k.orient(Vector3(-.408,1.398,-.481),Basis(Y,.619)*Basis(X,.396))
	_head(k,2)
	k.pop()
	_limb(k,Vector3(-.21,1.281,-.561),Vector3(-.024,1.172,-.69),.155,CLOTH)
	_limb(k,Vector3(-.024,1.166,-.693),Vector3(.149,1.031,-.62),.142,CLOTH)
	_piece(k,Vector3(.157,1.041,-.566),Vector3(.131,.128,.173),LOW)
	_limb(k,Vector3(-.679,1.274,-.504),Vector3(-.595,.947,-.246),.152,CLOTH)
	_limb(k,Vector3(-.587,.947,-.245),Vector3(-.236,.922,-.179),.149,CLOTH)
	_piece(k,Vector3(-.198,.914,-.186),Vector3(.149,.136,.15),LOW)

static func bay(k:Kit,l:float,s:float)->void:
	k.push(Vector3(center(l),SILL,.0))
	# The aperture is blind. Opposing windows and corridor lights sit on a
	# solid partition behind the cast, even for a steep aim over the gate.
	k.box(Vector3(.0,1.274,-1.207),Vector3(WIDTH,2.59,.111),MID,F.TILE)
	k.face(Vector3(.0,1.292,-1.141),X*1.864,Y*1.697,LOW)
	k.face(Vector3(.0,1.363,-1.135),X*1.739,Y*1.494,"ad7950",F.LIT)
	k.face(Vector3(.0,1.398,-1.129),X*.13,Y*1.566,MID)
	k.face(Vector3(.0,1.912,-1.126),X*1.774,Y*.083,MID)
	k.box(Vector3(.0,-.035,-.584),Vector3(WIDTH,.069,1.29),MID,F.GRILLE)
	k.box(Vector3(.0,2.465,-.584),Vector3(WIDTH,.264,1.29),LOW)
	k.box(Vector3(.0,2.313,-.362),Vector3(1.751,.062,.23),"ffda91",F.LIT)
	k.halo(Vector3(.0,2.263,-.255),"ffda91",1.08)
	k.text("应  急",Vector3(.0,2.455,.069),.158,"c8f2c1",.66,.0,true)
	for d:float in SIDES:
		k.box(Vector3(d*1.002,1.152,-.565),Vector3(.109,2.36,1.29),LOW,F.ROLLER)
		k.box(Vector3(d*.929,1.149,-.037),Vector3(.046,2.298,.106),OCHRE)
		k.box(Vector3(d*.736,2.456,.073),Vector3(.194,.068,.056),"f0642b",F.LIT)
	# Retain the bottom of the jammed protective screen inside the sill.
	k.box(Vector3(.0,.148,.014),Vector3(1.913,.297,.092),MID,F.ROLLER)
	k.box(Vector3(.0,.342,.023),Vector3(1.919,.106,.112),OCHRE,F.CAUTION)
	k.box(Vector3(.0,.552,.015),Vector3(1.92,.049,.054),MID,F.INOX)
	if s>0.:_stranded(k)
	else:_medic(k)
	k.pop()

var _hand:MeshInstance3D
var _head_joint:MeshInstance3D
var _scene:Node3D
var _response:=-1.
var _elapsed:=.0

func _joint(root:Node3D,paint:Material,k:Kit,p:Vector3,name:String)->MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.name=name
	mesh.mesh=k.background.mesh()
	mesh.material_override=paint
	mesh.layers=1|16
	mesh.position=p
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mesh)
	return mesh

# Use the same origins as the stationary kit, even on a cache reload.
func _pivot(layout:Dictionary,id:int,local:Vector3)->Vector3:
	var r:Rect2=layout.blocks[id].rect
	var n:=roundi(r.size.y/17.)
	var s:=side(id,n-1)
	var length:=r.size.y/n
	var base:=Vector3(r.get_center().x+s*2.075,SILL,r.position.y+length*.5)
	return base+Basis(Y,s*PI*.5)*(X*center(length-.36)+local)

func animate(root:Node3D,layout:Dictionary,paint:Material,tier:int)->void:
	_scene=root
	var k:=Kit.new()
	k.layer=k.background
	k.tier=tier
	_piece(k,Y*.132,Vector3(.143,.33,.151),"d89135")
	_piece(k,Y*.283,Vector3(.149,.059,.155),JADE)
	_piece(k,Y*.394,Vector3(.12,.177,.064),SKIN,.012)
	_piece(k,Y*.379+X*.068,Vector3(.046,.079,.06),SKIN)
	_hand=_joint(root,paint,k,_pivot(layout,4,ARM),"SignalHand")
	k=Kit.new()
	k.layer=k.background
	k.tier=tier
	_head(k,3)
	_head_joint=_joint(root,paint,k,_pivot(layout,5,PATIENT),"Passenger")
	seek(.0)

func react(step:int)->void:
	if step<2:_response=-1.
	elif _response<.0:_response=_elapsed

func seek(t:float)->void:
	_elapsed=t
	var steady:bool=_scene.get("reduced")==true
	var waving:=.0
	var breath:=.0
	if not steady:
		breath=sin(t*2.43)
		if _response>=.0:
			var u:=maxf(.0,t-_response)
			var v:=fmod(u,4.8)
			var gesture:=smoothstep(.0,.28,v)*(1.-smoothstep(2.13,2.56,v))
			waving=gesture*(-.045+.355*sin(7.45*v))
	_hand.basis=Basis(Y,PI*.5)*Basis(Z,.031+waving+.031*breath)*Basis(X,.123)
	_head_joint.basis=Basis(Y,-PI*.5-.235)*Basis(Z,.135)*Basis(X,.14+.051*breath)

