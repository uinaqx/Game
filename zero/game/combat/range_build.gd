## A fabricated stretch of the North Port checkpoint inside a live-fire hall.
## Structural pieces share Fabric with the campaign and the offline probe bake.
extends RefCounted

const Plan=preload("res://combat/range_plan.gd")
const Kit=preload("res://world/fabric.gd")
const Service=preload("res://world/service.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:="152327"
const FRAME:="26383e"
const EDGE:="64747a"
const WHITE:="e5e4d5"
const PAINT:="d49238"
const ORANGE:="be522d"
const AMBER:="ffb562"
const ICE:="c6eaf7"
const GREEN:="72dbc4"
var k:Kit

func build(kit:Kit)->int:
	k=kit
	_deck()
	var count:=k.structure.idx.size()
	_lane()
	k.push(Plan.VAN,-PI*.5)
	Service.transport(k,Vector3.ZERO)
	k.pop()
	_shop(-1)
	_shop(1)
	_dock()
	_gallery()
	_hall()
	return count

func _deck()->void:
	for i in Plan.COVER.size():
		var row:Array=Plan.COVER[i]
		var w:float=row[2]
		var d:float=row[3]
		var h:float=row[4]
		k.push(Vector3(row[0],0.,row[1]))
		if i<2:
			_barricade(w,h,d,i==0)
		elif i<4:
			k.box(Y*(h*.5),Vector3(w,h,d),FRAME,F.ENAMEL,.021)
			for sign_x in [1.,-1.]:
				k.push(X*sign_x*w*.5,PI*.5*sign_x)
				k.face(Vector3(0.,1.74,.003),X*(d-.22),Y*1.08,"102634",F.GLASS)
				k.face(Vector3(0.,.622,.003),X*(d-.22),Y*.906,DARK,F.GRILLE)
				k.face(Vector3(0.,1.126,.004),X*(d-.22),Y*.06,PAINT)
				for a in [-1.,1.]:
					k.box(Vector3(a*d*.401,.647,.025),Vector3(.085,1.212,.054),EDGE)
				k.pop()
			k.box(Vector3(0.,h-.07,0.),Vector3(w+.034,.13,d+.036),"52636b",F.ENAMEL,.019)
			k.text("01" if i==2 else "03",Vector3(0.,1.623,d*.5+.006),.141,ICE,.226)
			k.face(Vector3(0.,1.326,d*.5+.006),X*.21,Y*.026,AMBER,F.LIT)
		elif i<6:
			k.box(Y*(h*.5),Vector3(w,h,d),FRAME,F.RIB)
			k.push(X*w*.5*(-1. if i==5 else 1.),PI*.5 if i==4 else -PI*.5)
			for j in 4:
				var x:=(j-1.5)*2.97
				k.face(Vector3(x,1.82,.002),X*2.79,Y*2.95,"293e48",F.RUBBER)
				k.face(Vector3(x,2.71,.005),X*2.81,Y*.51,DARK,F.GRILLE)
				k.face(Vector3(x,1.25,.008),X*2.81,Y*.129,"a06134",F.ENAMEL)
				k.face(Vector3(x,3.134,.007),X*2.18,Y*.036,ICE,F.LIT)
				k.halo(Vector3(x,3.11,.07),ICE,.964)
			k.pop()
		else:
			k.box(Y*h*.5,Vector3(w,h,d),FRAME,F.ENAMEL,.021)
			k.face(Vector3(0.,h-.063,d*.5+.004),X*(w-.098),Y*.065,ORANGE,F.PAINT)
			k.face(Vector3(0.,h+.006,0.),X*(w-.18),-Z*(d-.1),PAINT,F.CAUTION)
			if i==7:_rear_bench()
			for j in range(-5,6):
				k.box(Vector3(j*1.86,h*.42,d*.5+.01),Vector3(.134,h*.82,.039),EDGE)
				k.face(Vector3(j*1.86,h*.566,d*.5+.033),X*.085,Y*.047,"ef9459",F.LIT)
		k.pop()

func _rear_bench()->void:
	k.push(Y*1.048,PI)
	for side in [-1.,1.]:
		var x:float=side*5.12
		k.box(Vector3(x,0.,.026),Vector3(3.54,.076,.774),FRAME,F.ENAMEL,.022)
		k.box(Vector3(x,.038,.031),Vector3(3.48,.026,.741),"2d383a",F.RUBBER)
		k.box(Vector3(x,.246,-.124),Vector3(.954,.479,.126),DARK,F.ENAMEL,.025)
		k.face(Vector3(x,.246,-.058),X*.878,Y*.405,"243f47",F.GLASS)
		for j in 5:
			var w:=.572+.181*cos(j*4.5)
			k.face(Vector3(x-.35+w*.5,.116+.061*j,-.051),X*w,Y*.017,GREEN if j<3 else PAINT,F.LIT)
		k.box(Vector3(x-.846,.201,.06),Vector3(.478,.296,.353),"68705a",F.ENAMEL,.028)
		k.face(Vector3(x-.846,.201,.24),X*.27,Y*.126,DARK)
		k.text("07",Vector3(x-.846,.201,.245),.096,WHITE)
		Service.files(k,Vector3(x+.911,.052,.087),-.134)
		Service.mug(k,Vector3(x+1.415,.052,.159))
	k.pop()

func _barricade(w:float,h:float,d:float,cast:bool)->void:
	var tint:="a09d90" if cast else "48636a"
	k.box(Y*h*.5,Vector3(w,h,d),tint,F.CAST if cast else F.ENAMEL,.037)
	for sign_z in [-1.,1.]:
		k.push(Vector3(0.,0.,sign_z*d*.5),PI if sign_z<0. else 0.)
		k.face(Vector3(0.,.08,.004),X*(w-.114),Y*.094,DARK,F.RUBBER)
		k.face(Vector3(0.,h-.211,.004),X*(w-.106),Y*.098,PAINT,F.PAINT)
		for side in [-1.,1.]:
			var x:float=side*(w*.5-.314)
			k.box(Vector3(x,.49,.009),Vector3(.27,.914,.045),FRAME,F.ENAMEL,.013)
			for j in 3:
				k.face(Vector3(x,.261+j*.155,.033),X*.204,Y*.032,DARK)
			k.box(Vector3(x,.81,.023),Vector3(.301,.127,.046),"526168",F.ENAMEL,.009)
			k.face(Vector3(x,.824,.048),X*.15,Y*.042,WHITE)
			for y in [.184,.917]:
				k.tube(Vector3(x,y,.029),Vector3(x,y,.04),.023,EDGE,6,F.INOX)
		if not cast:
			k.face(Vector3(.0,.469,.006),X*1.51,Y*.478,"223436",F.GRILLE)
			for x in [-.667,0.,.667]:k.face(Vector3(x,.468,.011),X*.073,Y*.501,tint)
		else:
			k.face(Vector3(-.737,.491,.006),X*.42,Y*.1,FRAME)
			k.text("B07-6691",Vector3(-.737,.493,.011),.047,WHITE,.383)
		k.text("01" if cast else "03",Vector3(.947,.537,.012),.238,"17232c" if cast else WHITE,.364)
		k.pop()
	for sign_x in [-1.,1.]:
		k.push(Vector3(sign_x*w*.5,0.,0.),sign_x*.5*PI)
		k.face(Vector3(0.,h-.208,.004),X*(d-.1),Y*.095,PAINT,F.PAINT)
		k.box(Vector3(0.,.56,.004),Vector3(.316,.103,.029),DARK,F.RUBBER,.012)
		k.box(Vector3(0.,.578,.032),Vector3(.284,.036,.045),EDGE,F.INOX,.011)
		k.pop()
		k.box(Vector3(sign_x*(w*.5-.314),h-.018,0.),Vector3(.275,.051,d+.036),FRAME,F.ENAMEL,.014)
		k.face(Vector3(sign_x*(w*.5-.314),h+.011,0.),X*.198,-Z*(d-.046),PAINT,F.CAUTION)
	k.face(Vector3(0.,h+.006,d*.337),X*(w-1.16),-Z*.036,"bbc0b7",F.PAINT)

func _lane()->void:
	# The steel stop marks the boundary of the playable firing deck.
	for side in [-1.,1.]:
		var x:float=side*2.43
		k.face(Vector3(x,.007,6.27),X*.064,-Z*8.3,"c6b580",F.PAINT)
		k.face(Vector3(side*8.71,.007,5.35),X*.154,-Z*10.68,"b4935c",F.CAUTION)
		k.face(Vector3(side*6.84,.009,-11.08),X*.077,-Z*18.4,WHITE,F.PAINT)
		k.face(Vector3(side*3.68,.009,-9.),X*.106,-Z*14.76,"988056",F.PAINT)
		for j in 6:
			var z:float=2.34+j*1.25
			k.face(Vector3(x-side*.12,.009,z),X*.32,-Z*.039,WHITE,F.PAINT)
			k.face(Vector3(side*.161,.01,-2.95-j*2.57),X*.082,-Z*1.27,"c2b8a1",F.PAINT)
		for n in 5:
			k.face(Vector3(side*(4.11+n*.537),.011,-7.88),X*.336,-Z*1.61,"a8a697",F.PAINT)
	k.face(Vector3(0.,.011,-.066),X*18.9,-Z*.086,ORANGE,F.PAINT)
	k.face(Vector3(0.,.009,2.33),X*10.79,-Z*.041,"c1b384",F.PAINT)
	for row in Plan.STATIONS:
		k.push(Vector3(row[0],row[1],row[2]))
		if row[1]>0. and row[1]<2.:
			var h:float=row[1]
			k.box(Y*(-h*.5),Plan.riser(row),"45545b",F.ENAMEL,.031)
			k.face(Vector3(0.,-.419,.56),X*1.62,Y*.481,DARK,F.RUBBER)
			k.face(Vector3(0.,-.421,.562),X*1.524,Y*.359,FRAME,F.GRILLE)
			for sx in [-1.,1.]:
				k.box(Vector3(sx*.562,-.396,0.),Vector3(.075,.77,1.147),DARK,F.RUBBER)
				k.face(Vector3(sx*.562,-.17,.576),X*.059,Y*.099,PAINT)
		if row[2]<Plan.END:
			k.face(Vector3(0.,-.417,.568),X*.73,Y*.32,"152629")
			if row[3]==0.:
				k.text("09",Vector3(0.,-.417,.575),.233,ICE,.46,0.,true)
			else:
				k.text("1",Vector3(-.103,-.417,.575),.233,ICE,.185,0.,true)
				k.text("0",Vector3(.103,-.417,.575),.233,ICE,.185,0.,true)
		var w:float=.82+row[3]*2.
		k.box(Y*.083,Vector3(w,.166,.44),"203239",F.ENAMEL,.018)
		k.box(Y*.159,Vector3(w-.102,.024,.224),DARK,F.RUBBER)
		for side in [-1.,1.]:
			k.box(Vector3(0.,.175,side*.144),Vector3(w-.185,.035,.041),EDGE,F.INOX)
			k.box(Vector3((w*.5-.046)*side,.107,0.),Vector3(.091,.21,.382),FRAME,F.ENAMEL,.012)
		k.face(Vector3(0.,.102,.221),X*(w-.241),Y*.037,PAINT if row[3]>0. else EDGE)
		k.pop()

func _pane(p:Vector3,w:float,h:float,n:int,on:bool=false)->void:
	k.push(p)
	k.box(Vector3.ZERO,Vector3(w+.152,h+.162,.095),DARK)
	k.face(Z*.053,X*w,Y*h,"183340",F.GLASS)
	if on:
		k.face(Vector3(-w*.5+w*.5/n,0.,.056),X*(w/n-.034),Y*h,"bd8253",F.LIT)
	for i in range(1,n):
		k.face(Vector3(-w*.5+w*i/n,0.,.059),X*.057,Y*h,FRAME)
	k.box(Vector3(0.,-h*.5-.092,.08),Vector3(w+.207,.075,.271),"738084")
	k.face(Vector3(0.,h*.208,.062),X*w,Y*.048,DARK)
	k.pop()

func _shutter(x:float,w:float)->void:
	k.push(X*x)
	k.face(Vector3(0.,1.28,.009),X*w,Y*2.56,DARK,F.ROLLER)
	for side in [-1.,1.]:
		k.box(Vector3(side*(w*.5+.056),1.325,.052),Vector3(.114,2.65,.12),EDGE,F.INOX)
	k.box(Vector3(0.,2.589,.177),Vector3(w+.181,.174,.346),FRAME,F.ENAMEL)
	k.box(Vector3(0.,.126,.028),Vector3(w,.252,.046),"1e2d33",F.RUBBER)
	k.face(Vector3(0.,.144,.056),X*(w-.144),Y*.081,"ad915a",F.CAUTION)
	k.pop()

func _light(x:float,y:float,z:float,w:float,col:String,r:float)->void:
	k.box(Vector3(x,y,z),Vector3(w+.171,.167,.174),DARK,F.ENAMEL)
	k.face(Vector3(x,y,z+.091),X*w,Y*.065,col,F.LIT)
	k.face(Vector3(x,y-.085,z),X*w,Z*.081,col,F.LIT)
	k.halo(Vector3(x,y-.049,z+.137),col,r)

func _shop(side:int)->void:
	var left:=side<0
	var survey:Array=Plan.SHOPS[0 if left else 1]
	var x:float=survey[0]
	var z:float=survey[1]
	var w:float=survey[2]
	var d:float=survey[3]
	var accent:="9a492f" if left else "2b5c62"
	var plaster:="89877e" if left else "69797c"
	k.push(Vector3(x+side*w*.5,0.,z))
	k.box(Vector3(0.,1.7,-d*.5),Vector3(w,3.4,d),plaster,F.CAST)
	k.box(Vector3(0.,3.329,-d*.5),Vector3(w+.22,.155,d+.18),FRAME)
	k.box(Vector3(0.,5.031,-d*.5-.7),Vector3(w-.32,3.24,d-1.62),plaster,F.TILE)
	k.box(Vector3(0.,6.763,-d*.5-.7),Vector3(w+.025,.244,d-1.22),FRAME)
	if left:
		_shutter(.527,2.56)
		_loading()
	else:_kiosk()
	k.box(Vector3(0.,2.913,.131),Vector3(w-.082,.628,.27),accent,F.ENAMEL,.029)
	k.text("港北物流" if left else "检疫通道",Vector3(-side*.476,2.912,.272),.289,"ece8d7",1.944)
	k.text("B1" if left else "B2",Vector3(side*1.654,2.92,.272),.328,WHITE,.61)
	_light(-side*.551,2.428,.151,1.55,AMBER if left else ICE,1.155)
	for j in 2:
		var px:float=side*(1.36+j*.278)
		k.tube(Vector3(px,.0,.12),Vector3(px,2.543,.12),.067,EDGE,9)
		for y in [.266,1.344,2.182]:
			k.cylinder(Vector3(px,y,.12),.082,.075,"435358",9)
	k.box(Vector3(side*1.593,1.508,.225),Vector3(.665,.82,.211),FRAME,F.ENAMEL,.017)
	k.face(Vector3(side*1.593,1.58,.337),X*.47,Y*.315,"203640",F.GRILLE)
	k.text("PWR",Vector3(side*1.593,1.294,.337),.063,WHITE)
	_pane(Vector3(0.,4.995,-1.506),w-.961,1.471,4 if left else 6,left)
	if left:
		for j in 5:
			k.box(Vector3(0.,5.18+.122*j,-1.362),Vector3(4.041,.052,.201),FRAME)
		k.box(Vector3(-1.661,4.081,-1.007),Vector3(.964,.736,.521),EDGE,F.ENAMEL,.026)
		k.face(Vector3(-1.661,4.081,-.742),X*.837,Y*.609,FRAME,F.GRILLE)
	else:
		k.box(Vector3(1.316,5.014,-1.422),Vector3(1.036,2.661,.283),"2d6266",F.ENAMEL)
		k.text("B2",Vector3(1.316,5.311,-1.272),.326,WHITE,.743)
		k.face(Vector3(1.316,4.51,-1.277),X*.593,Y*.416,DARK,F.GRILLE)
		Service.surveillance(k,Vector3(-1.742,3.666,-.414),-.448)
	k.push(Vector3(-side*w*.5,0.,-d*.5),-side*PI*.5)
	for j in [-1,0,1]:
		var center:float=j*3.04
		_pane(Vector3(center,5.029,-.156),2.51,1.438,3,j==1 and not left)
		if j!=0:_pane(Vector3(center,1.718,.04),2.381,1.22,3)
		elif left:_shutter(0.,2.27)
		else:
			k.face(Vector3(0.,1.377,.006),X*2.679,Y*2.269,FRAME,F.GRILLE)
			for panel in range(-1,2):
				k.box(Vector3(panel*.81,1.371,.13),Vector3(.749,1.701,.229),"4c6160",F.ENAMEL,.018)
				k.face(Vector3(panel*.81,1.644,.247),X*.571,Y*.47,DARK,F.GRILLE)
				k.face(Vector3(panel*.81,1.032,.249),X*.247,Y*.054,PAINT)
		k.face(Vector3(center,3.012,.013),X*2.729,Y*.329,accent,F.ENAMEL)
		_light(center,2.593,.356 if j==0 else .111,.813,ICE if left else AMBER,.839)
	for u in [-1.,1.]:
		var offset:float=u*1.508
		k.tube(Vector3(offset,.168,.095),Vector3(offset,3.49,.095),.066,"6b7778",8)
		for y in [.53,1.939,2.683,3.292]:
			k.cylinder(Vector3(offset,y,.095),.082,.069,DARK,8)
	k.box(Vector3(.0,.144,.19),Vector3(d,.288,.38),"696e6c",F.CAST,.021)
	k.box(Vector3(-side*.21,3.62,-.012),Vector3(d-.72,.174,.76),FRAME)
	for j in range(-5,6):
		k.beam(Vector3(j*.88,3.71,.262),Vector3(j*.88,4.29,.262),.041,.043,EDGE)
	for y in [3.955,4.29]:
		k.box(Vector3(0.,y,.262),Vector3(8.86,.049,.048),EDGE)
	k.pop()
	k.pop()
	for n in 3:
		var p:=Vector3(x+side*(.44+n*1.74),0.,z+.721)
		k.cylinder(p+Y*.375,.093,.75,FRAME,10)
		k.cylinder(p+Y*.617,.094,.12,PAINT,10)
		k.cylinder(p+Y*.068,.16,.136,DARK,10)

func _loading()->void:
	# Hoist, folding steel canopy and utility pipes at the shutter.
	k.push(Vector3(.527,0.,0.))
	k.box(Vector3(0.,2.539,.573),Vector3(2.957,.129,1.049),FRAME,F.RIB)
	k.face(Vector3(0.,2.54,1.101),X*2.861,Y*.094,"b7874b",F.CAUTION)
	for side in [-1.,1.]:
		k.beam(Vector3(side*1.416,1.993,.05),Vector3(side*1.416,2.528,.978),.051,.075,EDGE)
		k.box(Vector3(side*1.416,1.422,.107),Vector3(.143,1.999,.084),DARK)
		k.face(Vector3(side*1.416,.892,.153),X*.14,Y*.867,PAINT,F.CAUTION)
	k.box(Vector3(.0,2.373,.62),Vector3(.331,.222,.241),"495458",F.ENAMEL,.028)
	k.tube(Vector3(.0,2.361,.62),Vector3(.0,1.994,.62),.014,DARK,6)
	k.ring(Vector3(0.,1.964,.62),.041,.059,EDGE,12)
	k.pop()

func _kiosk()->void:
	# Glass double doors and a beacon in the recess at the screening gate.
	k.push(X*(-.527))
	k.face(Vector3(0.,1.27,.009),X*2.671,Y*2.54,DARK)
	for side in [-1.,1.]:
		var x:float=side*.602
		k.box(Vector3(x,1.162,.031),Vector3(1.159,2.289,.127),"526969",F.ENAMEL,.034)
		k.face(Vector3(x,1.354,.101),X*.985,Y*1.707,"1e303a",F.GLASS)
		k.face(Vector3(x,1.312,.109),X*.978,Y*.169,"427b7e",F.ENAMEL)
		k.text("自动门",Vector3(x,1.31,.114),.073,WHITE,.353)
		k.tube(Vector3(side*.197,.78,.177),Vector3(side*.197,1.224,.177),.022,"b8c2bf",8,F.INOX)
		k.box(Vector3(side*1.334,1.262,.131),Vector3(.142,2.52,.234),FRAME,F.ENAMEL,.011)
		k.face(Vector3(side*1.334,1.777,.251),X*.045,Y*.969,"8bd0ca",F.LIT)
	k.box(Vector3(1.698,1.228,.136),Vector3(.418,.734,.216),FRAME,F.ENAMEL,.035)
	k.face(Vector3(1.698,1.314,.247),X*.301,Y*.25,DARK,F.GLASS)
	k.face(Vector3(1.698,1.008,.252),X*.267,Y*.047,GREEN,F.LIT)
	k.pop()

func _dock()->void:
	k.push(Z*Plan.DOCK)
	k.box(Vector3(0.,3.23,-.066),Vector3(15.751,.36,.35),FRAME)
	for j in [-1,0,1]:
		if j==0:
			k.face(Vector3(0.,1.299,.011),X*4.362,Y*2.596,"1d2e35",F.RUBBER)
			for side in [-1.,1.]:
				var dx:float=side*1.051
				k.box(Vector3(dx,1.305,.038),Vector3(2.071,2.592,.073),"22373d",F.RIB)
				k.face(Vector3(dx,1.871,.082),X*1.677,Y*.386,DARK,F.GRILLE)
				k.face(Vector3(dx,.799,.082),X*1.942,Y*.087,"77776a",F.PAINT)
		elif j>0:_shutter(j*4.62,4.24)
		else:
			for side in [-1.,1.]:
				var x:float=-4.62+side*2.197
				k.box(Vector3(x,1.325,.051),Vector3(.152,2.65,.1),FRAME,F.INOX)
				k.face(Vector3(x,1.318,.108),X*.12,Y*2.492,AMBER,F.CAUTION)
				k.box(Vector3(-4.62+side*1.426,2.797,.042),Vector3(.94,.439,.086),DARK)
			k.text("09",Vector3(-6.046,2.797,.091),.271,ICE,.58,0.,true)
			k.text("1",Vector3(-3.312,2.797,.091),.271,ICE,.223,0.,true)
			k.text("0",Vector3(-3.074,2.797,.091),.271,ICE,.223,0.,true)
			k.box(Vector3(-4.62,2.617,.059),Vector3(4.251,.113,.118),DARK)
			k.face(Vector3(-4.62,2.617,.123),X*4.173,Y*.046,GREEN,F.LIT)
		_light(j*4.62,2.848,.108,1.45,AMBER if j!=0 else ICE,.961)
	for side in [-1.,1.]:
		k.push(X*side*7.251)
		k.box(Vector3(0.,1.651,.131),Vector3(.493,3.302,.262),"748287",F.STEEL)
		k.face(Vector3(0.,.737,.27),X*.45,Y*.81,PAINT,F.CAUTION)
		k.pop()
		for j in 2:
			k.box(Vector3(side*(4.707+j*2.041),3.789,-.152),Vector3(.089,.796,.087),EDGE)
		k.box(Vector3(side*5.726,4.162,-.152),Vector3(2.099,.059,.061),PAINT)
		k.box(Vector3(side*5.726,3.734,-.152),Vector3(2.099,.059,.061),EDGE)
	k.box(Vector3(0.,5.115,-5.96),Vector3(15.6,3.41,6.12),"354950",F.RIB)
	k.face(Vector3(0.,4.83,-2.889),X*12.7,Y*2.553,"132127",F.GRILLE)
	k.box(Vector3(0.,6.983,-4.461),Vector3(15.86,.327,5.29),DARK)
	k.box(Vector3(0.,6.376,-2.641),Vector3(15.6,1.031,.551),"345660",F.ENAMEL)
	k.text("港北检查站",Vector3(.0,6.379,-2.351),.465,"d7e2da",3.71)
	for side in [-1.,1.]:
		k.face(Vector3(side*4.814,6.374,-2.355),X*4.686,Y*.084,"ccb16b",F.PAINT)
		_light(side*3.683,5.677,-2.466,1.776,ICE,1.)
		k.text("07" if side<0. else "08",Vector3(side*6.948,4.815,-2.877),.639,WHITE,.924)
		for x in [2.461,6.141]:
			k.box(Vector3(side*x,4.746,-2.819),Vector3(.094,2.697,.137),FRAME)
	for side in [-1.,1.]:
		var x:float=-7.256+side*.428
		k.tube(Vector3(x,.211,.69),Vector3(x,4.075,.69),.043,EDGE,8)
		for y in [.573,2.771,3.423]:
			k.tube(Vector3(x,y,.128),Vector3(x,y,.69),.033,FRAME,8)
	for j in 12:
		k.tube(Vector3(-7.695,.331+.314*j,.69),Vector3(-6.812,.331+.314*j,.69),.023,EDGE,7)
	k.pop()

func _gallery()->void:
	for box in Plan.GALLERY:
		var steel:bool=box[0]=="steel"
		k.box(box[1],box[2],"40545a" if steel else "243844",F.RIB if steel else F.CAST)
	# Pool lights and repeated strip markings give the distance between
	# the two return springs a readable scale through the optic.
	for i in 7:
		var z:float=-21.2-i*5.81
		var x:float=-5.63-.69*i
		k.box(Vector3(x,3.323,z),Vector3(3.462,.157,.184),DARK)
		k.face(Vector3(x,3.319,z+.095),X*3.18,Y*.052,ICE,F.LIT)
		k.face(Vector3(x,3.24,z),X*3.18,Z*.132,ICE,F.LIT)
		for side in [-1.,1.]:
			var edge:float=-7.44+side*4.71
			k.box(Vector3(edge,.113,z),Vector3(.293,.226,5.82),FRAME)
			k.face(Vector3(edge,.231,z),X*.154,-Z*4.65,PAINT,F.PAINT)
			k.face(Vector3(edge,.113,z+2.913),X*.25,Y*.119,AMBER,F.LIT)
	k.face(Vector3(-7.44,1.704,Plan.BACKSTOP+.008),X*9.73,Y*3.35,"132129",F.RUBBER)
	for i in 12:
		k.box(Vector3(-11.91+.815*i,1.704,Plan.BACKSTOP+.051),Vector3(.051,3.342,.081),FRAME)

func shutter()->ArrayMesh:
	var sheet:=Kit.new()
	sheet.layer=sheet.structure
	var p:=Plan.SHUTTER.get_center()
	var face:=Plan.SHUTTER.size
	sheet.box(p,face,DARK,F.ROLLER)
	sheet.face(p+Z*.063,X*3.965,Y*.187,PAINT,F.CAUTION)
	return sheet.structure.mesh()

func _hall()->void:
	k.layer=k.background
	k.box(Vector3(0.,Plan.ROOF+.115,-5.6),Vector3(Plan.SIDE*2.,.23,41.),"1d2e36",F.GRILLE)
	for side in [-1.,1.]:
		k.box(Vector3(side*(Plan.SIDE+.2),Plan.ROOF*.5,-5.6),Vector3(.4,Plan.ROOF,41.),"516167",F.CAST)
	k.box(Vector3(0.,5.15,Plan.REAR+.2),Vector3(24.76,10.3,.4),"38464b",F.CAST)
	k.layer=k.structure
	for i in 7:
		var z:=10.47-5.67*i
		k.box(Vector3(0.,9.557,z),Vector3(24.761,.557,.247),FRAME)
		k.box(Vector3(0.,9.266,z),Vector3(24.76,.071,.413),EDGE)
		for side in [-1.,1.]:
			k.box(Vector3(side*11.845,4.706,z),Vector3(.429,9.411,.585),FRAME)
			k.beam(Vector3(side*11.767,7.059,z),Vector3(side*9.118,9.473,z),.294,.296,FRAME)
			for j in 4:
				var x:float=side*(.442+j*2.26)
				k.beam(Vector3(x,9.225,z),Vector3(x+side,8.493,z),.102,.107,EDGE)
				k.beam(Vector3(x+side,8.493,z),Vector3(x+side*2.26,9.225,z),.102,.107,EDGE)
			k.box(Vector3(side*4.81,8.449,z),Vector3(9.69,.105,.197),"3e535a")
			k.box(Vector3(side*3.288,8.351,z),Vector3(3.135,.146,.434),DARK)
			k.face(Vector3(side*3.288,8.274,z),X*2.91,Z*.324,ICE,F.LIT)
			k.halo(Vector3(side*3.288,8.194,z),ICE,1.22)
			if i<6:
				k.push(Vector3(side*Plan.SIDE,0.,z-2.835),-side*PI*.5)
				_pane(Vector3(0.,5.861,.06),4.78,2.269,5,(i+int(side))%4==0)
				k.pop()
	for side in [-1.,1.]:
		for j in 3:
			var x:float=side*(6.72+j*.422)
			k.tube(Vector3(x,8.93,12.13),Vector3(x,8.93,-24.12),.145,ORANGE if j==1 else EDGE,10)
		k.box(Vector3(side*10.882,4.317,-5.269),Vector3(2.534,.166,37.46),FRAME)
		for z in [3.783,-2.,-8.1,-14.377,-20.24]:
			k.box(Vector3(side*10.468,7.482,z),Vector3(.307,.112,3.763),DARK)
			k.face(Vector3(side*10.468,7.421,z),X*.162,Z*3.576,AMBER,F.LIT)
			k.halo(Vector3(side*10.468,7.378,z),AMBER,1.241)
	k.push(Z*Plan.REAR,PI)
	_shutter(0.,4.313)
	k.text("安全出口",Vector3(0.,3.012,.051),.344,GREEN,1.844,0.,true)
	for side in [-1.,1.]:
		_light(side*4.47,3.839,.197,2.937,ICE,1.347)
		_pane(Vector3(side*6.424,2.059,.08),5.452,1.359,5)
		Service.extinguish(k,Vector3(side*2.693,.0,.158))
		_pane(Vector3(side*4.891,6.32,.037),8.322,2.981,7,side>0.)
		k.box(Vector3(side*4.68,4.461,.273),Vector3(9.591,.216,1.226),FRAME)
		k.box(Vector3(side*9.753,4.419,.266),Vector3(.443,8.836,.538),FRAME)
		for j in 4:
			k.face(Vector3(side*9.75,.71+j*.9,.541),X*.384,Y*.208,PAINT,F.CAUTION)
		Service.surveillance(k,Vector3(side*2.723,3.037,.168),-side*.441)
	k.text("B07",Vector3(0.,8.669,.009),.833,WHITE,2.442)
	k.pop()
