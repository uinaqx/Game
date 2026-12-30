## Solid objects that correspond exactly to the encounter survey.
extends RefCounted
const Service=preload("res://world/service.gd")
const QuayProps=preload("res://world/quay_props.gd")
const HallProps=preload("res://world/hall_props.gd")
const K=preload("res://world/fabric.gd")
const F=K.Finish
const TYPES:=["vent","road","case","container","booth","winch","pillar","planter","console","panel","rack","duct","pump"]
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const EDGE:="83877f"
const SILVER:="b1b9b4"
const WHITE:="dee2da"
const BLACK:="181d19"
const DARK:="303732"
const GOLD:="b09b6e"
const RED:="984337"
const ICE:="d6dcd7"
const WARM:="e8ceaa"
const GREEN:="96c191"
var k:K
var deck:=0
var after:=false
var inspection:=false

func build(kit:K,plan:Dictionary)->void:
	k=kit
	deck=plan.deck
	after=k.pass2
	inspection=plan.get("stealth",false)
	var fittings:RefCounted=HallProps.new() if deck%2 else QuayProps.new()
	for i in plan.blocks.size():
		var row:Dictionary=plan.blocks[i]
		if row.type not in TYPES:continue
		var r:Rect2=row.rect
		var c:=r.get_center()
		var w:=r.size.x
		var d:=r.size.y
		var h:float=row.h
		k.push(Vector3(c.x,0.,c.y))
		_foot(w,d)
		match row.type:
			"vent":_elbow()
			"road":_barrier(w,d,h)
			"case":_boxes(w,d,h,i)
			"container":
				k.push(Vector3.ZERO,PI*.5 if d>w else 0.)
				_container(maxf(w,d),minf(w,d),h,i)
				k.pop()
			"booth":_booth(w,d,h)
			"winch":_winch(w,d,h)
			"pillar":_column(w,d,h)
			"planter":_grow(w,d,h)
		_desks(i,row.type,w,d,h)
		fittings.dress(k,i,row.type,w,d,h)
		k.pop()

func _desks(i:int,kind:String,w:float,d:float,h:float)->void:
	# Keep the handover props visible on the battery preset.
	k.layer=k.background if deck%2 else k.fine
	if kind=="console":
		var z:=d*.321
		var top:=h-.124
		if i==1 or i==5:
			Service.files(k,Vector3(.341,top,.291),-.163)
			Service.mug(k,Vector3(-.252,top,z))
			if i==1:Service.flask(k,Vector3(-.692,top,z+.014))
		elif i==0:
			Service.files(k,Vector3(-.798,top,.29),.169)
			Service.mug(k,Vector3(-.296,top,z))
	elif kind=="booth":
		k.box(Vector3(-.214,1.155,d*.5+.011),Vector3(2.173,.084,.226),EDGE)
		Service.mug(k,Vector3(-1.083,1.201,d*.5+.038))
		Service.clipboard(k,Vector3(.985,1.521,d*.5-.027),k.swap("值班记录","检疫登记"))
	elif kind=="case" and i in [1,3,6]:
		Service.files(k,Vector3(w*.255,h-.002,.075),-.08)
	elif kind=="rack" and i==2:
		k.push(Vector3(.5*w,.0,.0),.5*PI)
		k.box(Vector3(.663,1.36,-.044),Vector3(.391,.408,.063),DARK)
		Service.clipboard(k,Vector3(.663,1.36,.001),"值班记录" if not after else "当班人员")
		k.pop()
	k.layer=k.structure

func _foot(w:float,d:float)->void:
	# Flush survey brackets, not UI. Paint remains below combat telegraphs.
	for a in [-1,1]:
		for b in [-1,1]:
			var x:float=a*(w*.5+.076)
			var z:float=b*(d*.5+.076)
			k.face(Vector3(x,.012,z-b*.17),X*.058,-Z*.41,"abaca2",F.CAST)
			k.face(Vector3(x-a*.17,.012,z),X*.29,-Z*.058,"abaca2",F.CAST)

func _screws(cx:float,cy:float,z:float,w:float,h:float,tint:String=EDGE)->void:
	if k.tier==0:return
	var prior:=k.layer;k.layer=k.fine
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			var x:float=cx+a*w*.5
			var y:float=cy+b*h*.5
			k.face(Vector3(x,y,z),X*.029,Y*.032,tint)
	k.layer=prior

func _fan(p:Vector3,r:float)->void:
	k.push(p)
	k.ring(Vector3.ZERO,0.,r*1.08,BLACK,24,F.RUBBER)
	k.ring(Z*.006,r*.95,r*1.04,EDGE)
	k.ring(Z*.009,r*.90,r*.96,DARK)
	for i in 7:
		k.orient(Vector3.ZERO,Basis(Z,TAU*i/7.))
		k.vane(Vector3.ZERO,Vector3(.085,.505,.036)*r,Vector3(.32,.046,0.)*r,Vector3(.12,.53,0.)*r,"516368")
		k.pop()
	k.tube(Z*.02,Z*.04,r*.22,EDGE,10)
	for i in [3,5,7]:
		var outer:float=r*.12*i
		k.ring(Z*.051,outer-.013,outer,BLACK,20)
	for i in 3:
		var direct:=X.rotated(Z,i*PI/3.)
		k.face(Z*.054,direct*1.82*r,direct.rotated(Z,PI*.5)*.017,BLACK)
	k.pop()

func _elbow()->void:
	# Shot continuity. The forward face is z=-5.4 and the lower duct has a
	# diagonal dent through the original yellow paint, even after reskinning.
	k.push(Vector3(-2.,0.,1.6))
	var upper:=k.swap("644c3d","d4d6cd")
	var main:=k.swap("585f4d","99a8a5")
	var tube:=k.swap("91927e","9eaaa7")
	k.box(Vector3(2.,1.93,-2.14),Vector3(3.96,3.84,2.085),main,F.RIB,.035)
	k.box(Vector3(2.,.124,-1.59),Vector3(4.,.245,3.18),DARK,F.STEEL,.041)
	k.box(Vector3(2.,3.76,-1.59),Vector3(4.,.28,3.18),DARK,F.STEEL,.034)
	k.box(Vector3(2.,3.55,-.69),Vector3(3.87,.18,1.27),EDGE)
	for x in [.135,3.86]:
		k.box(Vector3(x,1.95,-.14),Vector3(.247,3.66,.245),main,F.STEEL,.026)
		k.box(Vector3(x,.38,-.145),Vector3(.26,.39,.265),BLACK,F.RUBBER)
		k.face(Vector3(x,.89,-.01),X*.24,Y*.54,GOLD,F.CAUTION)
	k.box(Vector3(2.967,1.837,-.605),Vector3(1.46,3.28,1.172),main,F.TILE,.048)
	k.box(Vector3(2.967,2.457,-.041),Vector3(1.432,1.94,.114),upper,F.ENAMEL,.022)
	k.text("07",Vector3(2.97,2.34,.021),.716,k.swap("eeead8","173e47"),1.21)
	k.text(k.swap("风阀","样本冷藏"),Vector3(2.95,1.722,.021),.117,k.swap(WHITE,DARK),.89)
	k.face(Vector3(2.96,2.966,.021),X*1.04,Y*.022,k.swap(WHITE,DARK))
	k.text("PWR",Vector3(2.614,3.121,.024),.10,k.swap(WHITE,DARK),.34)
	for z in range(3):
		k.box(Vector3(3.206+z*.101,3.13,.021),Vector3(.065,.064,.022),WARM if z==0 else DARK,F.LIT if z==0 else F.STEEL)
	_screws(2.96,2.446,.025,1.266,1.743)
	k.box(Vector3(2.967,.88,-.015),Vector3(1.33,1.06,.052),DARK)
	_fan(Vector3(2.965,.886,.023),.47)
	k.box(Vector3(1.226,1.335,-1.042),Vector3(1.975,2.14,.29),"27383e",F.GRILLE)
	k.box(Vector3(1.235,2.95,-1.06),Vector3(1.96,1.045,.26),BLACK)
	for x in [.395,2.076]:
		k.tube(Vector3(x,.26,-.59),Vector3(x,3.49,-.59),.062,k.swap("a75735","638b83"),8)
		for y in [.47,1.92,3.31]:
			k.tube(Vector3(x,y,-.59),Vector3(x,y+.08,-.59),.089,EDGE,8)
	for x in [.58,.679]:
		k.tube(Vector3(x,.26,-.63),Vector3(x,3.5,-.63),.031,"969c8c",7)
	# Horizontal to vertical sweep with lip join rings.
	var axis:=Vector3(1.3,1.692,-1.349)
	k.bend(axis,Z,Y,.79,.484,tube,10,24,F.INOX)
	for i in 10:
		var a:=i*PI/20.
		var b:=(i+1)*PI/20.
		var u:=axis+Z.rotated(X,-a)*.79
		var v:=axis+Z.rotated(X,-b)*.79
		if i in [0,3,7]:
			k.tube(u,u.lerp(v,.16),.499,EDGE,20,F.STEEL,false)
	k.tube(Vector3(1.3,.168,-.559),axis+Z*.79,.484,tube,24,F.INOX,false)
	for y in [.208,.444,1.092,1.668]:
		k.tube(Vector3(1.3,y,-.559),Vector3(1.3,y+.083,-.559),.536,DARK,20)
		k.tube(Vector3(1.3,y+.011,-.559),Vector3(1.3,y+.073,-.559),.54,SILVER,20)
	for i in 11:
		var x:=.55+.143*i
		k.box(Vector3(x,3.321,-.686),Vector3(.06,.18,.33),BLACK)
	k.box(Vector3(1.23,3.227,-.424),Vector3(1.74,.107,.21),DARK)
	k.halo(Vector3(1.23,3.151,-.252),ICE if after else WARM,1.041)
	k.face(Vector3(1.23,3.201,-.311),X*1.55,Y*.047,ICE if after else WARM,F.LIT)
	# Deliberate scratch on the paint. Eight facets follow the duct curvature.
	for i in 18:
		var a:float=-1.385+i*.154
		var b:float=a+.154
		var u:=Vector3(1.30,0,-.559)+Z.rotated(Y,a)*.49
		var v:=Vector3(1.30,0,-.559)+Z.rotated(Y,b)*.49
		var line:=Vector3(1.30,0,-.559)
		var n:=(u+v-line*2.).normalized()
		var panel:=(u+v)*.5
		k.face(panel+Y*1.422,v-u,Y*.343,"efb029")
		k.face(panel+Y*1.246,v-u,Y*.019,DARK)
		k.face(panel+Y*1.602,v-u,Y*.019,DARK)
		if i>2 and i<16:
			var top:float=1.22+(i-2)*.032+sin(i*3.73)*.018
			var end:float=1.22+(i-1)*.032+sin((i+1)*3.73)*.018
			var size:float=.041+.042*maxf(0.,sin(i*2.75))
			var size2:float=.041+.042*maxf(0.,sin((i+1)*2.75))
			var cut1:=u+Y*top+(u-line)*.006
			var cut2:=v+Y*end+(v-line)*.006
			k.quad(k.frame*(cut1-Y*size*.55),k.frame*(cut2-Y*size2*.55),
				k.frame*(cut2+Y*size2*.45),k.frame*(cut1+Y*size*.45),n,k.shade(DARK,F.RUBBER))
			cut1+=(u-line)*.005;cut2+=(v-line)*.005
			k.quad(k.frame*(cut1-Y*size*.36),k.frame*(cut2-Y*size2*.36),
				k.frame*(cut2+Y*size2*.06),k.frame*(cut1+Y*size*.06),n,k.shade(SILVER))
			if i in [6,7,8,9]:
				k.face(panel+Y*(top-.065)+n*.006,v-u+Y*.011,Y*.013,DARK,F.RUBBER)
	# Rear access and side mesh.
	for sign_x in [-1.,1.]:
		k.push(Vector3(2.+1.993*sign_x,0.,-1.64),sign_x*PI*.5)
		k.face(Vector3(.39,2.55,0),X*1.57,Y*1.21,DARK,F.GRILLE)
		k.face(Vector3(.39,.49,0),X*1.57,Y*.188,GOLD,F.CAUTION)
		k.pop()
	k.pop()

func _barrier(w:float,d:float,h:float)->void:
	var cast:=k.swap("99988c","a9b0aa")
	k.box(Vector3(0,.145,0),Vector3(w-.02,.29,d),cast,F.CAST,.045)
	k.box(Vector3(0,.59,0),Vector3(w-.072,h-.19,d*.53),cast,F.CAST,.057)
	for sign_z in [-1.,1.]:
		k.push(Vector3.ZERO,PI if sign_z<0 else 0.)
		k.face(Vector3(0,.257,d*.376),X*(w-.17),Vector3(0,.173,-.206),cast,F.CAST)
		k.face(Vector3(0,.715,d*.265+.004),X*(w-.17),Y*.251,k.swap("b0a58a","b2b39e"),F.CAUTION)
		for x in [-1.,1.]:
			k.box(Vector3(x*(w*.5-.255),.902,d*.242),Vector3(.24,.068,.061),k.swap("b64338","a8bcaf"),F.LIT)
		k.pop()
	for x in [-1.,1.]:
		k.box(Vector3(x*(w*.5-.5),.046,0.),Vector3(.37,.094,d+.004),DARK,F.RUBBER)
	k.face(Vector3(0,h+.008,0),X*(w-.29),-Z*(d*.3),k.swap("999681","787f6f"))

func _boxes(w:float,d:float,h:float,seed_no:int)->void:
	var count:=2 if w>2.55 else 1
	var step:=w/count
	for i in count:
		k.push(Vector3(-w*.5+step*(i+.5),0.,0.))
		var tint:=k.swap("565940" if seed_no%3 else "74664d","777e6a" if i%2 else "89887f")
		var l:=step-.085
		var depth:=d-.089
		k.box(Vector3(0,h*.49,0),Vector3(l,h-.123,depth),tint,F.STEEL,.068)
		k.box(Vector3(0,.104 if deck==1 else .117,0.),Vector3(l+.023,.208 if deck==1 else .18,depth+.011),DARK,F.RUBBER,.024)
		k.box(Vector3(0,h-.091,0),Vector3(l+.021,.178,depth+.021),tint,F.STEEL,.036)
		for side in [0.,PI]:
			k.push(Vector3.ZERO,side)
			k.face(Vector3(0,h*.554,depth*.5+.007),X*(l*.48),Y*.37,DARK)
			var serial:="B07-6691" if (seed_no+i)%2 else "XM 1326"
			if inspection:serial=["B07-32","XM 1326","09-14","K-07","A07","B07-6691","12-18"][(seed_no+i)%7]
			k.text(serial,Vector3(0,h*.554,depth*.5+.011),.094,"aea998",l*.39)
			k.pop()
		for sign_x in [-1.,1.]:
			var x:float=sign_x*l*.361
			k.box(Vector3(x,h*.49,0),Vector3(.081,h,depth+.057),BLACK,F.RUBBER,.016)
			k.box(Vector3(x,h-.295,depth*.5+.019),Vector3(.115,.172,.048),EDGE,F.STEEL,.018)
			k.box(Vector3(x,h-.31,depth*.5+.048),Vector3(.08,.044,.023),k.swap(GOLD,GREEN))
			k.box(Vector3(sign_x*(l*.5-.012),h*.55,0.),Vector3(.043,.19,.5),BLACK,F.RUBBER)
			k.box(Vector3(sign_x*(l*.5+.012),h*.596,0.),Vector3(.043,.052,.374),EDGE)
		k.face(Vector3(0,h+.006,0),X*l*.39,-Z*.11,k.swap(GOLD,SILVER))
		k.pop()

func _container(w:float,d:float,h:float,id:int)->void:
	var tint:=k.swap("773935" if id%3 else "505442","676c59" if id%3 else "b6b3a5")
	var rail:=k.swap("493631" if id%3 else "343930","454a3f" if id%3 else "77776c")
	if inspection:
		tint=["60694f","814239","555f62","9a8467","775044","355751","657279"][id%7]
		rail=Color(tint).darkened(.31).to_html(false)
	if deck==1:
		tint=k.swap("813d38" if id%3 else "535d47","5a6870" if id%3 else "bfc3b8")
		rail=k.swap("503531" if id%3 else "343d2f","3d4947" if id%3 else "78807b")
	k.box(Vector3(0,h*.5,0),Vector3(w-.16,h-.13,d-.18),tint,F.RIB)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			k.box(Vector3(sx*(w*.5-.091),h*.5,sz*(d*.5-.088)),Vector3(.182,h,.176),rail)
		for y in [.123,h-.123]:
			k.box(Vector3(0.,y,sx*(d*.5-.09)),Vector3(w,.175,.153),rail)
			k.box(Vector3(sx*(w*.5-.09),y,0.),Vector3(.14,.18,d),rail)
	for a in [0.,PI]:
		k.push(Vector3.ZERO,a)
		var label:=DARK if deck==1 and after and id%3==0 else k.swap(WHITE,"d8f3ef")
		if inspection:
			_manifest(w,d,h,id)
		else:
			k.text(k.swap("HKL","B07-32"),Vector3(-w*.186,1.427,d*.5-.083),.279,label,w*.297)
			k.text("KGTU 824391",Vector3(-w*.307,h-.47,d*.5-.083),.14,label,w*.32)
			k.face(Vector3(-w*.186,1.179,d*.5-.083),X*(w*.182),Y*.028,k.swap("b7ab8a",DARK))
		k.push(Vector3(w*.5-.073,0,0),PI*.5)
		k.face(Vector3(0,h*.5,.00),X*(d-.29),Y*(h-.37),rail)
		for x in [-.37,.37]:
			k.box(Vector3(x,h*.5,.011),Vector3(.046,h-.22,.044),SILVER)
			k.box(Vector3(x,h*.5-.3,.042),Vector3(.186,.058,.052),EDGE)
		k.face(Vector3(0,h-.62,.013),X*.316,Y*.315,BLACK)
		k.text("24 t",Vector3(0,h-.62,.018),.119,WHITE,.3)
		k.pop()
		k.pop()

# This pier collects freight from several vendors. Use different seals,
# document pockets and livery, all inside the original corner castings.
func _manifest(w:float,d:float,h:float,id:int)->void:
	var side:=d*.5-.021
	var code:String=["KGTU 824391","B07-32","12-18","XM 1326","K-07","A07","09-14"][id%7]
	k.text(code,Vector3(-w*.296,h-.477,side),.123,"c1bfaa",w*.322)
	var slip:=Vector3(w*.329,1.433,side)
	k.face(slip,X*.523,Y*.712,DARK,F.ENAMEL)
	k.face(slip+Z*.008,X*.45,Y*.621,"bdb7a0",F.PAINT)
	k.face(slip+Y*.197+Z*.012,X*.399,Y*.093,RED)
	k.face(slip-Y*.087+Z*.012,X*.321,Y*.243,EDGE,F.GRILLE)
	var center:=Vector3(-.83,1.316,side)
	if id==2 or id==11:
		for i in 2:
			k.face(center+Y*(i*.19-.12),X*(1.29-.24*i),Y*.098,EDGE,F.PAINT)
	elif id%3==0:
		k.text("HKL",center,.268,"b9b69d",.971)
		k.face(center-Y*.211,X*.769,Y*.031,GOLD)
	elif id%3==1:
		for i in 3:k.face(center+X*i*.381,X*.218,Y*.91+X*.42,"b9ad8a",F.PAINT)
	else:
		k.face(center,X*.378+Y*.378,Y*.378-X*.378,GOLD,F.PAINT)
		k.face(center+Z*.007+Y*.036,X*.051,Y*.212,DARK)
		k.face(center+Z*.007-Y*.127,X*.052,Y*.043,DARK)

func _booth(w:float,d:float,h:float)->void:
	var paint:=k.swap("5d634f","b2b19f")
	var accent:=k.swap("843530","445741")
	k.box(Vector3(0,.55,0),Vector3(w-.125,1.1,d-.125),paint,F.TILE,.042)
	k.box(Vector3(0,.135,0),Vector3(w-.08,.266,d-.08),BLACK,F.RUBBER)
	k.box(Vector3(0,1.734,0),Vector3(w-.228,1.44,d-.23),"142126",F.GLASS)
	k.box(Vector3(0,h-.343,0),Vector3(w-.127,.57,d-.14),paint,F.RIB)
	k.box(Vector3(0,h-.076,0),Vector3(w,.152,d),EDGE,F.STEEL,.029)
	for side in [0.,PI*.5,PI,PI*1.5]:
		var width:=w if side in [0.,PI] else d
		var z:float=(d if side in [0.,PI] else w)*.5
		k.push(Vector3.ZERO,side)
		k.face(Vector3(0,.846,z-.06),X*(width-.21),Y*.263,accent)
		k.face(Vector3(0,1.112,z-.048),X*(width-.095),Y*.131,DARK)
		for dx in [-.5,-.205,.19,.5]:
			var xpos:float=(width-.284)*dx
			k.box(Vector3(xpos,1.756,z-.123),Vector3(.11,1.48,.124),DARK)
		k.face(Vector3(0,2.144,z-.085),X*(width-.35),Y*.123,BLACK)
		k.halo(Vector3(0,2.332,z+.068),WARM if not after else ICE,1.63)
		k.face(Vector3(0,2.356,z-.082),X*(width-.35),Y*.043,WARM if not after else ICE,F.LIT)
		k.box(Vector3(0,2.619,z-.079),Vector3(width-.39,.358,.11),DARK,F.GRILLE,.022)
		k.pop()
	for side in [0.,PI]:
		k.push(Vector3(0,.0,0),side)
		k.box(Vector3(-.91,.76,d*.5-.036),Vector3(.517,.485,.096),BLACK,F.STEEL,.029)
		k.face(Vector3(-.91,.82,d*.5+.018),X*.31,Y*.17,"326474",F.LIT)
		k.face(Vector3(-.91,.638,d*.5+.018),X*.243,Y*.032,WARM,F.LIT)
		k.text(k.swap("01","B1"),Vector3(.821,.851,d*.5-.053),.166,"aba893",.5)
		k.pop()

func _winch(w:float,d:float,h:float)->void:
	var tint:=k.swap("8d4138","615d4e")
	k.box(Vector3(0,.204,0),Vector3(w,.408,d),DARK,F.STEEL,.068)
	k.box(Vector3(0,.474,0),Vector3(w-.116,.158,d-.185),tint,F.STEEL,.032)
	for sx in [-1.,1.]:
		var axis:float=sx*(w*.5-.55)
		k.tube(Vector3(axis-.097,1.407,0),Vector3(axis+.097,1.407,0),.99,tint,20)
		k.tube(Vector3(axis-.112,1.407,0),Vector3(axis+.112,1.407,0),.834,EDGE,20)
		k.box(Vector3(axis+sx*.269,.961,0),Vector3(.237,.985,d*.702),DARK,F.STEEL,.081)
		k.tube(Vector3(axis-.36,1.407,0),Vector3(axis+.36,1.407,0),.523,DARK,14)
		k.tube(Vector3(axis-.441,1.407,0),Vector3(axis+.441,1.407,0),.319,EDGE,16)
		k.tube(Vector3(axis-.463,1.407,0),Vector3(axis+.463,1.407,0),.147,tint,10)
		for sz in [-1.,1.]:
			var pos:=Vector3(axis+sx*.269,.56,d*.42*sz)
			k.beam(pos,Vector3(axis+sx*.269,1.45,0),.218,.16,EDGE)
			k.cylinder(Vector3(axis+sx*.284,.536,d*.4*sz),.095,.086,SILVER,6)
	var len:=w-1.21
	k.tube(Vector3(-len*.5,1.407,0),Vector3(len*.5,1.407,0),.774,BLACK,18)
	k.layer=k.fine
	for i in 18:
		var x:float=(i-8.5)*len/18.
		k.tube(Vector3(x-.041,1.407,0),Vector3(x+.041,1.407,0),.791,"52636b",14,F.STEEL,false)
	k.layer=k.structure
	k.tube(Vector3(-.56,1.364,.677),Vector3(-.86,.46,d*.415),.048,BLACK,8)
	for side in [0.,PI]:
		k.push(Vector3.ZERO,side)
		k.face(Vector3(0,.26,d*.5+.003),X*(w-.37),Y*.158,GOLD,F.CAUTION)
		k.box(Vector3(.19,.234,d*.5-.011),Vector3(.641,.267,.054),DARK)
		k.text("80 t",Vector3(.19,.239,d*.5+.019),.137,WHITE,.47)
		k.pop()

func _column(w:float,d:float,h:float)->void:
	var tint:=k.swap("787a7c","bdb8a9")
	var accent:=k.swap("703c40","67423f")
	k.box(Vector3(0,h*.5,0),Vector3(w-.156,h,d-.156),tint,F.CAST,.101)
	for y in [.477,2.866,4.49,h-.31]:
		k.box(Vector3(0,y,0),Vector3(w,.286,d),DARK,F.STEEL,.071)
	for i in 4:
		k.push(Vector3(0,0,0),i*PI*.5)
		var z:float=.5*(d if i%2==0 else w)
		k.box(Vector3(0,1.721,z-.126),Vector3(1.411,1.967,.16),accent,F.STEEL,.015)
		if i==0:k.text(k.swap("F2","B2"),Vector3(0,1.716,z-.04),.39,"c9c7b2",1.)
		k.halo(Vector3(0,2.529,z+.052),ICE if after else WARM,.875)
		k.face(Vector3(0,2.51,z-.04),X*1.052,Y*.061,ICE if after else WARM,F.LIT)
		k.face(Vector3(0,.473,z+.005),X*1.54,Y*.115,GOLD if not after else SILVER,F.CAUTION)
		k.pop()

func _grow(w:float,d:float,h:float)->void:
	k.box(Vector3(0,.456,0),Vector3(w-.088,.912,d-.055),k.swap("747a77","809399"),F.CAST,.065)
	k.box(Vector3(0,.86,0),Vector3(w,.077,d),EDGE,F.STEEL,.014)
	k.box(Vector3(0,.92,0),Vector3(w-.132,.045,d-.138),BLACK,F.RUBBER)
	k.face(Vector3(0,.311,d*.5-.023),X*(w-.36),Y*.032,WARM if not after else ICE,F.LIT)
	for i in 30:
		if i==7:k.layer=k.fine
		var base:=Vector3(k.rng.randf_range(-w*.438,w*.438),.898,k.rng.randf_range(-d*.326,d*.326))
		for j in 6:
			var spread:=Vector3.RIGHT.rotated(Y,k.rng.randf()*TAU)
			var top:=base+spread*k.rng.randf_range(.114,.248)+Y*k.rng.randf_range(.177,.339)
			var side:=spread.rotated(Y,PI*.5)*.057
			var mid:=base.lerp(top,.46)+Y*.057
			var color:=Color("24433e").lerp(Color("779363"),k.rng.randf())
			k.tri(base,mid-side,top,color,F.LEAF)
			k.tri(base,top,mid+side,color.lightened(.064),F.LEAF)
	k.layer=k.structure
