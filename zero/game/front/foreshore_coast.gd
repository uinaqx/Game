## Beyond the curbs. Two naval transports, the viaduct failure and the
## landward line of pillboxes are part of one continuous coastal section.
extends "res://front/foreshore_kit.gd"

const Surf=preload("res://front/foreshore_surf.gdshader")
var _surf:ShaderMaterial

func build(kit:Kit)->void:
	set_kit(kit)
	k.rng.seed=221043
	k.layer=k.structure
	_deck()
	_wharf()
	k.layer=k.background
	_viaduct()
	_severed_span()
	_headland()
	_outposts()
	_harbour()
	dockyard(k,Vector3(-66.,1.1,-222.),.052,true)
	dockyard(k,Vector3(-173.,1.3,13.),PI*.5,false)
	k=null

func _deck()->void:
	k.box(Vector3(9.9,-1.343,-81.),Vector3(61.4,2.681,278.),CEMENT,F.CAST)
	for ends:Vector2 in [Vector2(-108.,58.),Vector2(-222.,-115.)]:
		var mid:=(ends.x+ends.y)*.5
		var span:=ends.y-ends.x
		k.box(Vector3(-25.74,-.476,mid),Vector3(9.88,.952,span),CEMENT,F.CAST)
		k.face(Vector3(-25.74,.006,mid),X*9.88,-Z*span,"63675f",F.CAST)
		for x:float in [-28.,-22.]:
			k.face(Vector3(x,.012,mid),X*.183,-Z*span,SALT,F.PAINT)
		k.box(Vector3(-30.278,.259,mid),Vector3(.643,.518,span),CEMENT,F.CAST)
		k.box(Vector3(-30.36,.63,mid),Vector3(.143,.236,span),STEEL)
		k.box(Vector3(-28.391,-1.347,mid),Vector3(.875,1.372,span),SHALE,F.CAST)
		k.box(Vector3(-23.129,-1.347,mid),Vector3(.875,1.372,span),SHALE,F.CAST)
		for z in range(ceili(ends.x)+4,floori(ends.y),8):
			k.face(Vector3(-29.93,.267,z),-Z*.764,Y*.27,SALT,F.CAUTION)
			k.face(Vector3(-25.,.016,z),X*.147,-Z*3.,SALT,F.PAINT)
			k.box(Vector3(-25.787,-2.883,z),Vector3(5.129,3.77,1.582),STEEL,F.CAST)
	for z:float in [-108.,-115.]:
		var d:=signf(z+111.5)
		k.face(Vector3(-25.,.021,z+d*.542),X*7.88,-Z*.684,OCHRE,F.CAUTION)
		for s:float in SIDES:
			k.box(Vector3(-25.+s*3.59,.23,z+d*.24),Vector3(.391,.76,1.142),SHALE)
			k.box(Vector3(-25.+s*3.59,.524,z+d*.24),Vector3(.415,.085,1.164),LAMP,F.LIT)
			k.box(Vector3(-25.+s*3.59,-1.507,z),Vector3(.474,3.,1.212),CEMENT,F.CAST)
	if not rich:k.layer=k.background
	for j in 19:
		var x:float=-30.36 if j%2==0 else 40.235
		var z:float=9.-j*9.2
		if j in [7,8,12]:continue
		var d:=-signf(x)
		k.push(Vector3(x,0.,z))
		k.tube(O,Y*7.33,.131,STEEL,8,F.INOX,true,.064)
		k.beam(Y*6.989,Y*7.737+X*d*1.07,.13,.112,STEEL)
		k.beam(Y*7.737+X*d*1.07,Y*7.756+X*d*2.09,.113,.119,STEEL)
		k.box(Vector3(d*2.198,7.744,.0),Vector3(1.055,.186,.481),SHALE)
		k.box(Vector3(d*2.198,7.633,.0),Vector3(.966,.065,.363),LAMP,F.LIT)
		k.halo(Vector3(d*2.198,7.593,.0),LAMP,.754)
		k.pop()
	for z:float in [-36.,-95.,-142.]:
		k.push(Vector3(-30.3,0.,z))
		k.cylinder(Y*2.5,.081,5.,STEEL,8)
		k.box(Y*3.983+X*.576,Vector3(2.042,1.534,.126),SALT,F.ENAMEL)
		k.face(Vector3(.576,3.983,.075),X*1.942,Y*1.433,GREEN,F.ENAMEL)
		k.text("应  急",Vector3(.576,4.23,.083),.447,SALT)
		for x:float in [.0,.52,1.04]:chevron(Vector3(x,3.695,.09),.378,.429,CHALK)
		k.pop()

func _wharf()->void:
	k.layer=k.background
	k.rng.seed=29555
	for j in range(0,62,1 if rich else 2):
		var p:=Vector3(rnd(-34.,-31.3),SEA+rnd(-.05,.44),12.-j*2.971)
		if absf(p.z+111.5)<7.:continue
		k.orient(p,Basis.from_euler(Vector3(rnd(-.4,.49),rnd(-PI,PI),rnd(-.67,.64))))
		for d:float in SIDES:
			k.tube(O,Vector3(d*1.215,.275,.0),.539,CEMENT,5,F.CAST,true,.386)
		k.tube(-Z*1.144,Z*1.224,.497,STEEL,5,F.CAST,true,.395)
		k.pop()

func _viaduct()->void:
	# Bridge runs west-east. The spur tips into the bay at the snapped pier.
	for row in [[-183.,-68.,12.48,12.48],[-68.,-37.,12.48,-1.85],[16.,45.,11.96,12.48],[45.,98.,12.48,12.48]]:
		var a:=Vector3(row[0],row[2],-60.)
		var b:=Vector3(row[1],row[3],-60.)
		k.beam(a,b,9.45,.961,CEMENT,F.CAST)
		for d:float in SIDES:
			var offset:=Z*d*4.516
			k.beam(a+offset+Y*.692,b+offset+Y*.692,.454,.613,CEMENT,F.CAST)
			k.beam(a+offset-Y*.835,b+offset-Y*.835,.76,1.109,SHALE,F.RIB)
			k.beam(a+offset-Y*.772-Z*d*.42,b+offset-Y*.772-Z*d*.42,.165,.384,STRIPE)
	for i in range(30 if rich else 0):
		var p:=Vector3(-70.-3.53*i,13.49,-55.481)
		k.box(p+Y*.533,Vector3(.126,1.217,.116),STEEL)
		k.box(p+Y*1.02-X*1.766,Vector3(3.562,.093,.133),SALT)
		if i%5==0:
			k.cylinder(p+Y*2.312,.094,5.737,STEEL,6)
			k.beam(p+Y*5.036,p+Y*5.58-Z*1.864,.154,.123,INK)
			k.box(p+Y*5.58-Z*2.07,Vector3(.3,.136,.682),LAMP,F.LIT)
	# Splice plates and the remaining handrail travel with the broken span.
	var slope:=-atan(14.33/31.)
	k.orient(Vector3(-68.,12.48,-60.),Basis(Z,slope))
	for j in 9:
		var p:=X*(.975+3.819*j)+Z*4.542
		k.box(p-Y*.844,Vector3(.691,1.007,.832),STEEL)
		k.beam(p+Y*.847,p+Y*1.917+X*(.053*j),.121,.114,INK)
		k.beam(p+Y*1.897+X*(.053*j),p+Y*1.897+X*(3.872+.053*j),.141,.109,STEEL)
		if j in [1,3,6]:
			k.orient(p-Z*3.357+Y*1.172,Basis(Y,-j*.293))
			k.box(O,Vector3(3.387,.753,1.657),SHALE,F.ENAMEL,.12)
			k.box(Y*.63,Vector3(1.958,.661,1.618),INK,F.GLASS,.12)
			k.box(Y*.976,Vector3(1.951,.104,1.632),STEEL)
			for d:float in SIDES:
				for a:float in SIDES:k.tube(Vector3(d,-.361,.714*a),Vector3(d,-.361,.881*a),.315,RUBBER,8)
			k.pop()
	k.pop()
	for x:float in [-152.,-126.,-95.,-70.,17.6,43.5]:
		var low:=-5. if x<.0 else (7. if x<25. else .0)
		k.box(Vector3(x,11.104,-60.),Vector3(3.476,1.093,9.36),CEMENT,F.CAST)
		for d:float in SIDES:
			var z:=-60.+d*2.717
			k.box(Vector3(x,(11.+low)*.5,z),Vector3(2.461,11.-low,1.96),CEMENT,F.CAST)
			k.beam(Vector3(x,7.,z),Vector3(x,10.636,z+d*1.25),2.398,1.216,STEEL,F.CAST)
	# Pier cap transfers load to the two masonry walls of the workshop.
	k.box(Vector3(18.8,6.671,-60.35),Vector3(13.71,.93,6.607),SHALE,F.CAST)
	for x:float in [13.,24.6]:
		k.box(Vector3(x,5.609,-60.37),Vector3(1.419,1.755,2.027),STEEL,F.CAST)
		k.beam(Vector3(x,5.4,-59.643),Vector3(x,6.32,-57.48),.874,.622,STEEL,F.CAST)
	k.push(Vector3(16.,12.,-60.))
	for j in 26:
		var a:=Vector3(.15,rnd(-.61,.35),rnd(-4.3,4.3))
		var b:=a+Vector3(rnd(-3.97,-.88),rnd(-2.169,.472),rnd(-.35,.32))
		k.beam(a,b,.066,.056,"604b3a")
		if j%3==0:k.beam(a,b.lerp(a,.614),.587,.598,CEMENT,F.CAST)
	k.pop()
	# The median section lies on the sheared bearing at -7, clear of both lanes.
	k.push(Vector3(-7.1,0.,-62.))
	k.orient(Vector3(.0,3.718,.0),Basis.from_euler(Vector3(-.09,-.19,-.12)))
	k.box(Y*.115,Vector3(8.669,1.156,6.317),CEMENT,F.CAST)
	for side:float in SIDES:
		for j in 12:
			var p:=Vector3(4.225*side,.447,-2.71+j*.508)
			k.beam(p,p+Vector3(rnd(.517,1.848)*side,rnd(-.726,.578),.0),.047,.043,"764935")
			if j%3==0:k.box(p,Vector3(.632,.461,.547),STEEL,F.CAST)
	for d:float in SIDES:
		k.box(Vector3(.0,.935,d*3.),Vector3(8.623,.536,.414),STEEL,F.CAST)
		k.box(Vector3(.0,-.774,d*2.),Vector3(8.551,.644,1.013),SHALE,F.RIB)
	k.pop()
	k.pop()
	for j in 19:
		var p:=Vector3(-39.+rnd(-2.8,3.),-.68,-58.+rnd(-3.,2.13))
		k.orient(p,Basis.from_euler(Vector3(rnd(-.94,.72),rnd(-PI,PI),rnd(-.86,.99))))
		k.box(O,Vector3(rnd(1.,3.),1.705,2.418),SHALE,F.CAST)
		k.pop()

# Two sheared expansion joints. Cables and bent railings stay attached to
# the deck, above both running lanes. No additional ground obstructions.
func _severed_span()->void:
	var saved:=k.rng.state
	k.rng.seed=3941
	for d:float in SIDES:
		var a:=Vector3(16.,12.,-60.+d*3.91)
		k.push(a)
		k.beam(Vector3(-.72,.91,.0),Vector3(4.56,1.21,.0),.27,.34,STEEL)
		k.beam(Vector3(-.72,.91,.0),Vector3(-2.,.05,.0),.29,.32,STEEL)
		k.beam(Vector3(-2.,.05,.0),Vector3(-2.91,-1.43,.0),.27,.32,CEMENT)
		k.beam(Vector3(1.55,.42,.0),Vector3(1.55,2.89,.0),.14,.16,INK)
		k.beam(Vector3(1.55,2.85,.0),Vector3(-1.18,2.15,.0),.12,.14,STEEL)
		k.beam(Vector3(-1.18,2.15,.0),Vector3(-2.93,.28,.0),.125,.13,STEEL)
		for j in 4:
			k.box(Vector3(.52+j*1.37,1.32,.0),Vector3(.36,.22,.36),SALT)
		k.pop()
		var elbow:=Vector3(10.68,9.27,-60.+3.52*d)
		k.beam(a-Y*.96,elbow,.67,.34,SHALE)
		for h:float in SIDES:
			k.beam(a-Y*(.96+h*.36),elbow-Y*h*.36,.92,.11,"775344")
		for j in (5 if rich else 2):
			var root:=a+Vector3(rnd(-.11,.45),rnd(-.8,.0),-d*rnd(.1,1.4))
			var tail:=root+Vector3(rnd(-6.4,-1.9),rnd(-7.22,-2.44),rnd(-1.04,1.14))
			var last:=root
			for r in 6:
				var u:=(r+1.)/6.
				var b:=root.lerp(tail,u)+Vector3(-1.31,-.72,.67)*sin(u*PI)
				k.beam(last,b,.068,.069,INK if j%2 else "6d4a3a")
				last=b
	# Transmission lines rusted into the surviving western span.
	for d:float in SIDES:
		var last:=Vector3(-69.,11.26,-60.+d*4.51)
		for i in 17:
			var t:=(i+1.)/17.
			var p:=Vector3(-69.+26.*t,11.26-12.08*t-5.26*sin(t*PI),-60.+d*4.51)
			k.beam(last,p,.083,.079,INK)
			last=p
	for x:float in [-152.,-126.,-95.,-70.]:
		for d:float in SIDES:
			k.box(Vector3(x,-2.82,-60.+d*2.72),Vector3(3.06,2.1,2.45),SHALE,F.CAST)
			k.box(Vector3(x,-1.92,-60.+d*2.72),Vector3(3.07,.32,2.47),"92673e")
			k.box(Vector3(x,9.62,-60.+d*4.32),Vector3(.78,.81,.53),STEEL)
			k.box(Vector3(x,9.63,-60.+d*4.61),Vector3(.37,.42,.16),LAMP,F.LIT)
	k.rng.state=saved

const ROCKS:=["605b50","504c47","6d695f","5c5a52","494943","4f4a3d","737164"]
const MOSS:=["4f5744","5e6349","484d38","696e4e"]

func _bluff(p:Vector3,size:Vector3,stone:bool=false)->void:
	# Eroded strata, with separate noise on the ledges and fissures. The
	# ring closes on its stored point to avoid bright cracks in a long shot.
	var count:=9 if rich else 6
	var slope:=Vector3(rnd(-.18,.21),.0,rnd(-.25,.22))
	var base:=[]
	var top:=[]
	var band:=[]
	for i in count:
		var v:=Vector3(cos(i*TAU/count)*size.x,.0,-sin(i*TAU/count)*size.z)*rnd(.788,1.191)
		base.append(p+v)
		band.append(p+v*.842+Y*size.y*rnd(.51,.78))
		top.append(p+size*slope+v*rnd(.474,.776)+Y*size.y*rnd(.812,1.))
	for i in count:
		var j:=(i+1)%count
		var tint:String=ROCKS[k.rng.randi()%ROCKS.size()]
		var red:=Color(tint).darkened(.12)
		var cap:String=ROCKS[i%7] if stone else MOSS[i%4]
		k.tri(base[i],base[j],band[i],red,F.RUBBER)
		k.tri(base[j],band[j],band[i],tint,F.RUBBER)
		k.tri(band[i],band[j],top[j],tint,F.RUBBER)
		k.tri(top[j],top[i],band[i],red,F.RUBBER)
		k.tri(top[i],top[j],p+Y*size.y+slope*size,cap,F.RUBBER)

func _pine(p:Vector3,h:float)->void:
	var tilt:=Vector3(.186,1.,-.062)
	k.tube(p-Y*8.,p+tilt*h,.062*h,"493e34",5,F.RUBBER,false,.026*h)
	for i in 4:
		var center:=p+tilt*h*(.311+i*.173)
		var r:=h*(.324-.038*i)
		for j in 6:
			var a:=X.rotated(Y,TAU*j/6.+.72*i)*(1.15 if j%2 else .928)
			var b:=a.normalized().rotated(Y,TAU/6.)*(1.15 if (j+1)%2 else .928)
			var tip:=center+tilt*h*.369
			k.tri(center+a*r,center+b*r,tip,["2f4234","384934","314034","384532","4a5536","444c35"][(j+i)%6],F.LEAF)
			k.tri(center+b*r,center+a*r,center-Y*.089*h,"26382f",F.LEAF)

func _headland()->void:
	for j in 14:
		_bluff(Vector3(88.,-3.,68.-j*23.),Vector3(rnd(20.,28.),rnd(29.,54.),rnd(23.,41.)))
	for j in 31:
		var z:=36.-j*8.57
		_bluff(Vector3(62.,-5.,z),Vector3(rnd(9.,13.),rnd(19.,28.),rnd(9.,18.)))
		if rich or j%2==1:_pine(Vector3(rnd(51.,59.),rnd(9.,14.),z),rnd(4.719,9.812))
	for j in 48:
		var z:=26.-j*4.86
		var shelf:=(z< -52. and z> -89.) or (z< -111. and z> -162.)
		if shelf:continue
		_bluff(Vector3(47.,-2.,z),Vector3(rnd(3.61,5.19),rnd(6.34,14.792),rnd(4.1,8.226)),j%3==0)
	# The silhouette behind the exit continues the upper road cut.
	for j in 11:
		_bluff(Vector3(-11.+j*3.9,-.45,rnd(-213.,-197.)),Vector3(rnd(7.,12.),rnd(19.,28.),rnd(11.,18.)))
	for j in 11:
		_bluff(Vector3(-15.+4.047*j,7.62,rnd(-171.,-165.)),Vector3(4.72,rnd(4.859,11.367),7.86))
		if rich and j%2:_pine(Vector3(-14.+j*4.068,10.,-163.),rnd(3.88,7.83))
	for j in 23:
		_bluff(Vector3(rnd(-215.,-171.),-6.,121.-j*18.),Vector3(rnd(23.,43.),rnd(9.,28.),rnd(26.,47.)))
	for j in 9:
		_bluff(Vector3(-98.+j*19.,-6.,-254.),Vector3(rnd(22.,31.),rnd(17.,47.),rnd(22.,35.)))
	_beacon()

func _beacon()->void:
	k.push(Vector3(-45.,0.,-144.))
	_bluff(-Y*6.,Vector3(13.,8.53,12.))
	k.cylinder(Y*1.169,5.617,4.021,CEMENT,12,F.CAST)
	k.tube(Y*2.75,Y*6.,3.492,SALT,16,F.CAST,true,2.74)
	k.tube(Y*6.,Y*11.,2.74,RED,16,F.ENAMEL,true,2.267)
	k.tube(Y*11.,Y*15.,2.267,SALT,16,F.CAST,true,1.883)
	k.tube(Y*15.,Y*16.,1.89,INK,16,F.ENAMEL,true,2.618)
	k.cylinder(Y*16.091,2.68,.244,STEEL,16)
	k.cylinder(Y*17.073,1.383,1.768,LAMP,12,F.LIT)
	k.tube(Y*17.929,Y*18.656,1.985,RED,16,F.ENAMEL,true,.333)
	k.cylinder(Y*19.332,.056,1.385,STEEL,6)
	for j in 12:
		var a:=X.rotated(Y,TAU*j/12.)
		var b:=X.rotated(Y,TAU*(j+1)/12.)
		k.beam(Y*16.1+a*1.394,Y*17.97+a*1.394,.138,.117,INK)
		k.beam(Y*16.1+a*2.59,Y*17.054+a*2.59,.064,.067,STEEL)
		k.beam(Y*17.043+a*2.59,Y*17.043+b*2.59,.07,.076,INK)
	k.pop()

func _outposts()->void:
	for span:Vector2 in [Vector2(-86.,-55.),Vector2(-159.,-115.)]:
		var mid:=(span.x+span.y)*.5
		var w:=span.y-span.x
		k.box(Vector3(48.,2.,mid),Vector3(13.,8.,w),CEMENT,F.CAST)
		for i in 6:
			var z:=span.x+(i+.5)*w/6.
			k.box(Vector3(41.318,2.956,z),Vector3(.635,5.926,1.17),SHALE,F.CAST)
			k.box(Vector3(41.985,6.432,z),Vector3(.773,.866,w/6.-.297),"7c7559",F.RIB)
	for p:Vector3 in [Vector3(54.,8.149,-21.),Vector3(55.,9.88,-48.),Vector3(54.,10.512,-76.),Vector3(52.,6.,-127.),Vector3(54.,11.77,-151.),Vector3(10.,15.994,-178.)]:
		k.push(p,PI*-.382)
		k.box(-Y*3.76,Vector3(11.,10.42,9.19),STEEL,F.CAST)
		k.box(Y*1.883,Vector3(10.593,1.296,8.631),INK,F.GRILLE)
		k.box(Y*2.978,Vector3(11.726,1.076,9.512),CEMENT,F.CAST)
		k.box(Y*3.576,Vector3(9.11,.586,8.214),PINE,F.RIB)
		k.tube(Y*1.943+Z*3.,Y*2.18+Z*11.763,.258,SHALE,8,F.STEEL,true,.164)
		k.tube(Y*2.171+Z*11.258,Y*2.192+Z*11.83,.221,INK,8)
		k.cylinder(Y*5.884,.117,7.702,STEEL,6)
		k.cylinder(Y*9.751,.207,.198,BEACON,6,F.LIT)
		for i in 3:
			k.box(Y*(8.762-i*.606),Vector3(3.347-i*.656,.098,.098),SHALE)
		k.pop()

func _harbour()->void:
	for p:Vector3 in [Vector3(-111.,.17,-9.),Vector3(-136.233,-1.2,-125.58)]:
		k.push(Vector3(p.x,SEA,p.z),p.y)
		_frigate()
		k.pop()
	k.push(Vector3(-117.,SEA,-196.),-.56)
	k.orient(Y*.497,Basis(Z,.223))
	k.box(O,Vector3(11.584,3.514,32.734),SHALE,F.RIB)
	k.box(Y*2.33+Z*8.239,Vector3(7.62,4.235,8.121),STEEL)
	k.box(Y*4.53+Z*8.239,Vector3(8.47,.635,8.37),INK,F.GLASS)
	k.cylinder(Y*6.25+Z*8.239,.206,6.331,STEEL,6)
	k.pop()
	k.pop()

func _frigate()->void:
	# Flared bow, narrow waterline and cambered flight deck.
	var rows:=[Vector3(34.,4.92,3.61),Vector3(20.,6.15,3.63),Vector3(-6.,6.64,4.31),
		Vector3(-21.,5.57,4.676),Vector3(-31.,3.47,5.357),Vector3(-39.,.034,6.221)]
	for i in rows.size()-1:
		var a:Vector3=rows[i]
		var b:Vector3=rows[i+1]
		for d:float in SIDES:
			var p:=Vector3(a.y,a.z,d*a.x)
			var q:=Vector3(b.y,b.z,d*b.x)
			k.push(O,PI if d<.0 else .0)
			var low:=Vector3(p.x*.751,-.31,p.z)
			var fore:=Vector3(q.x*.751,-.31,q.z)
			if d>.0:quad(low,fore,q,p,"596467")
			else:quad(fore,low,p,q,"596467")
			k.beam(p,p.lerp(q,.997),.171,.211,SHALE)
			k.pop()
		quad(Vector3(-a.y,a.z,a.x),Vector3(a.y,a.z,a.x),Vector3(b.y,b.z,b.x),Vector3(-b.y,b.z,b.x),STEEL)
	quad(Vector3(-3.69,-.215,34.),Vector3(3.69,-.215,34.),Vector3(4.92,3.61,34.),Vector3(-4.92,3.61,34.),SHALE)
	k.box(Y*5.628+Z*5.028,Vector3(9.38,3.164,26.675),STEEL,F.RIB)
	for d:float in SIDES:
		k.box(Vector3(4.614*d,6.427,6.229),Vector3(.504,.85,10.274),SHALE,F.GRILLE)
		k.box(Vector3(4.869*d,5.696,-2.176),Vector3(.743,.607,11.347),SALT)
		for j in 4:
			k.tube(Vector3(3.714*d,7.254,3.182+j*1.112),Vector3(5.98*d,8.937,3.182+j*1.112),.462,INK,8)
	for i in 3:
		k.box(Vector3(.0,7.967+i*1.384,-4.278),Vector3(9.174-i*1.221,1.469,9.728-i*.816),["727e7d",INK,"858f8b"][i],F.GLASS if i==1 else F.STEEL)
	k.tube(Y*10.6-Z*5.,Y*20.37-Z*3.,1.715,SHALE,6,F.STEEL,true,.383)
	k.cylinder(Y*15.-Z*3.,.124,16.68,INK,6)
	for i in 4:
		k.box(Vector3(.0,15.823+i*1.561,-3.),Vector3(8.-i*1.165,.176,.601),INK)
		k.cylinder(Vector3(4.-i*.57,16.23+i*1.561,-3.),.134,.962,SALT,6)
	k.cylinder(Y*23.324-Z*3.,.211,.157,BEACON,6,F.LIT)
	k.tube(Y*7.2+Z*10.612,Y*12.728+Z*11.174,2.076,SHALE,6,F.STEEL,true,1.774)
	k.tube(Y*12.413+Z*11.162,Y*13.429+Z*11.328,1.881,INK,6)
	k.cylinder(Y*5.334-Z*19.,2.171,1.417,SHALE,12)
	k.tube(Y*5.752-Z*19.,Y*7.112-Z*19.,2.174,STEEL,8,F.STEEL,true,1.262)
	k.tube(Y*6.446-Z*19.,Y*7.59-Z*26.,.267,SHALE,8)
	for d:float in SIDES:
		k.push(O,d*PI*.5)
		for j in range(12 if rich else 0):
			var p:=Vector3(-14.+2.621*j,5.913,4.927)
			k.box(p,Vector3(2.077,.269,.087),INK,F.GRILLE)
			k.box(p+Y*.586,Vector3(.756,.292,.097),SALT,F.PAINT)
		k.pop()
		for j in range(10 if rich else 0):
			var p:=Vector3((5.769-j*.077)*d,3.817,5.468+j*3.)
			k.beam(p,p+Y*1.29,.077,.092,INK)
			k.beam(p+Y*1.29,p+Y*1.289+Z*3.-X*.077*d,.063,.063,STEEL)
	k.text("063",Vector3(6.083,2.428,-11.931),1.584,SALT,4.,1.628)

var _boats:Array[MeshInstance3D]=[]
var _flags:Array[MeshInstance3D]=[]
const COURSE:=[Vector2(-68.,.0),Vector2(-79.,-114.)]

func _landing_craft()->void:
	k.box(Y*.56,Vector3(10.25,1.61,19.15),RUBBER,F.RUBBER,.719)
	k.box(Y*1.494,Vector3(9.234,.42,18.064),STEEL,F.RIB,.207)
	k.orient(Vector3(.0,2.146,-8.461),Basis(X,-.276))
	k.box(O,Vector3(6.21,1.983,.441),PINE,F.GRILLE)
	k.face(-Z*.229,-X*5.989,Y*.35,OCHRE,F.CAUTION)
	k.pop()
	for d:float in SIDES:
		k.box(Vector3(3.884*d,2.91,-2.336),Vector3(1.678,2.473,11.96),SHALE,F.RIB)
		k.box(Vector3(3.595*d,4.687,-5.355),Vector3(2.29,1.679,3.864),STEEL)
		k.box(Vector3(3.595*d,5.168,-5.404),Vector3(2.419,.677,4.171),INK,F.GLASS)
		k.box(Vector3(3.595*d,5.592,-5.404),Vector3(2.629,.167,4.371),STEEL)
		k.push(Vector3(4.743*d,.0,-1.874),d*PI*.5)
		k.face(Y*2.106,X*11.701,Y*.428,STEEL,F.PAINT)
		for j in 5:
			k.box(X*(j*1.673-2.966)+Y*3.034,Vector3(1.118,.771,.087),INK,F.GRILLE)
			k.face(X*(j*1.673-2.966)+Y*2.289+Z*.056,X*.72,Y*.074,SALT)
		for j in 3:
			k.box(Vector3(d*(2.27+j*1.018),5.111,.064),Vector3(.147,.862,.135),SALT)
		k.pop()
		k.box(Vector3(3.595*d,5.803,-5.404),Vector3(1.514,.121,.833),LAMP,F.LIT)
		k.cylinder(Vector3(3.617*d,6.947,-3.9),.046,3.058,INK,6)
		k.box(Vector3(2.693*d,2.682,6.16),Vector3(3.217,1.918,4.166),SHALE,F.GRILLE)
		k.push(Vector3(2.637*d,4.592,6.31))
		k.tube(-Z*.947,Z*.947,2.272,STEEL,20,F.INOX,false)
		k.tube(Z*.941,-Z*.94,2.076,SHALE,20,F.RUBBER,false)
		k.tube(-Z*.936,Z*.936,.511,INK,10)
		for s:float in SIDES:
			k.push(Z*s*.948,PI if s<.0 else .0)
			k.ring(O,2.076,2.272,SALT,20)
			for a in 5:
				var v:=X.rotated(Z,TAU*a/5.)
				k.beam(v*.391-Z*.194,v*2.15-Z*.236,.16,.12,INK)
			k.pop()
		for j in 7:
			var v:=X.rotated(Z,TAU*j/7.)
			k.vane(O,v*1.243,v*1.468,Z.cross(v)*.361,SHALE)
			k.vane(O,v*1.243,-v*1.468,Z.cross(v)*.353,SHALE)
		k.pop()
		for i in 15:
			var p:=Vector3((4.763+rnd(.0,.49))*d,.15,rnd(-8.,8.62))
			var q:=p+Vector3(d*rnd(.52,1.759),rnd(.277,.919),rnd(1.53,4.71))
			k.tri(p,q,p+Z*3.93,"b5c5bf",F.SEA)
			k.tri(p,p+Z*3.93,q,"d2dbce",F.SEA)
		for j in 5:
			var a:=Vector3(d*(3.+j*.301),.187,7.)
			var b:=a+Vector3(d*rnd(2.,5.),-.185,rnd(12.,28.))
			k.tri(a,b-X*1.893,b,"c0d4cd",F.SEA)
	k.box(Vector3(.0,2.507,.0),Vector3(4.27,1.812,8.27),PINE,F.RIB,.195)
	k.box(Vector3(.0,3.648,-.618),Vector3(2.816,.79,3.887),SHALE)
	k.tube(Vector3(.0,3.9,-1.311),Vector3(.0,4.28,-6.476),.134,INK,8)

func _swell(root:Node3D,paint:ShaderMaterial)->void:
	_surf=ShaderMaterial.new()
	_surf.shader=Surf
	for key in ["grain","sky","mist","fog","sun_dir"]:_surf.set_shader_parameter(key,paint.get_shader_parameter(key))
	_surf.set_shader_parameter("sun",paint.get_shader_parameter("sun_color"))
	_surf.set_shader_parameter("economy",not rich)
	var patch:=PlaneMesh.new()
	patch.size=Vector2(310.,454.)
	patch.subdivide_width=46 if rich else 26
	patch.subdivide_depth=73 if rich else 38
	var sea:=MeshInstance3D.new()
	sea.mesh=patch
	sea.material_override=_surf
	sea.layers=2|16
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.name="Breakers"
	sea.position=Vector3(-167.,SEA,-75.)
	root.add_child(sea)

func animate(root:Node3D,paint:Material,kit:Kit)->void:
	set_kit(kit)
	k.rng.seed=82131
	_swell(root,paint)
	_landing_craft()
	var first:=fixture(root,paint,"SurfRunner0",O,false)
	_boats.append(first)
	var second:=MeshInstance3D.new()
	second.name="SurfRunner1"
	second.mesh=first.mesh
	second.layers=first.layers
	second.material_override=paint
	second.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(second)
	_boats.append(second)
	for i in 2:
		for j in 7:
			var p:=Vector3(.34+j*.298,-j*j*.005,.0)
			var q:=Vector3(.638+j*.298,-(j+1)*(j+1)*.005,.0)
			k.tube(p,q,.311-j*.026,STRIPE if j%2==0 else SALT,8,F.LEAF,false,.285-j*.026)
		for d:float in SIDES:k.beam(O,Vector3(.342,d*.313,.0),.031,.031,INK)
		_flags.append(fixture(root,paint,"WindCone%d"%i,Vector3(-30.3,5.,-36.-i*59.),false))
	k=null

func seek(t:float)->void:
	_surf.set_shader_parameter("clock",t)
	for i in _boats.size():
		var a:=t*.137+(.45 if i==0 else 1.37)
		var c:Vector2=COURSE[i]
		var p:=Vector3(c.x+cos(a)*19.,SEA+.11+.127*sin(t*2.73+i),c.y-sin(a)*32.)
		_boats[i].position=p
		_boats[i].rotation=Vector3(.022*sin(t*3.13+i),atan2(sin(a)*19.,cos(a)*32.),.038*sin(t*2.4)+.042)
		var fwd:Vector3=_boats[i].basis.z
		_surf.set_shader_parameter("port" if i==0 else "starboard",Vector4(p.x,p.z,fwd.x,fwd.z))
		_flags[i].rotation=Vector3(.121*sin(t*4.6),.32+.17*sin(t*2.21+i),.14*sin(t*5.+i)+.054*sin(t*7.))
