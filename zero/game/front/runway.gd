## Freight apron 14. The airframe, service equipment and gate share one survey.
extends RefCounted

const Kit=preload("res://world/fabric.gd")
const F:=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const INK:="17212b"
const TIRE:="15191d"
const ALLOY:="b2bfc2"
const SHELL:="dedfd3"
const BLUE:="1c4656"
const OCEAN:="215e76"
const RED:="d14530"
const AMBER:="ec992e"
const YELLOW:="f8bd32"
const LAMP:="ffe4b3"
const GO:="4adec5"
const SIGNAL:="ff4329"
const WHITE:="d5efff"

# X, Z, footprint, cover height, impact surface and visible assembly.
# Keeping the long central sightline offset from the two service aisles lets
# a shooter use the right margin of the nose gear, or the left of the carts.
const SURVEY:=[
	[-5.7,  .7,  3.6,  1.86,1.11,"case","bags"],
	[ 7.1, -3.4, 4.0,  2.26,2.37,"steel","pod"],
	[16.3, -7.1, 6.2,  2.4,1.08,"case","pallet"],
	[-19.,-10.,  3.45, 5.3,2.54,"case","net"],
	[-3.9,-14.6, 4.3,  .89,1.07,"concrete","divider"],
	[-10.5,-17., 1.8,  2.1,3.89,"steel","nose"],
	[11., -17.8, 7.4,  1.76,1.14,"steel","belt"],
	[19.1,-24.5, 2.4,  4.,2.12,"steel","pod"],
	[-18.8,-25., 6.3,  2.67,1.17,"steel","lift"],
	[-6., -27.5, 3.2,  4.,2.18,"case","net"],
	[ 5.55,-27., 3.9,  1.85,1.1,"case","bags"],
	[ 8., -38.,  6.8,  2.2,2.23,"steel","power"],
	[19.6,-39.,  2.1,  6.8,1.13,"steel","belt"],
	[-15.,-45.,  2.85, 5.6,4.1,"steel","gear"],
	[-6., -45.,  2.85, 5.6,4.1,"steel","gear"],
	[ 6., -49.,  3.95, 2.56,1.1,"case","pallet"],
	[14.7,-51.,  4.,   2.46,2.35,"steel","pod"],
	[-19.,-56.,  6.4,  1.92,1.13,"steel","belt"],
	[-3.6,-58.9, 4.9,  .86,1.14,"concrete","divider"],
	[19.7,-62.,  3.35, 4.6,2.3,"case","net"],
	[ 7.5,-64.,  5.3,  3.2,2.13,"case","net"],
	[-14.,-67.,  3.9,  2.48,2.27,"steel","pod"],
	[-8., -76.,  7.2,  3.56,2.23,"steel","tug"],
	[ 4.2,-75.4, 4.1,  1.8,1.13,"case","bags"],
	[15.3,-77.8, 6.1,  .97,1.1,"concrete","divider"],
	[-19.7,-83., 2.35, 5.85,1.08,"case","pallet"],
	[-4.6,-87.8, 4.75, 2.7,2.52,"case","net"],
	[10.5,-88.4, 4.,   2.3,2.13,"steel","pod"],
	[-14.,-94.,  5.4,  .89,1.16,"concrete","divider"],
	[ 1., -98.,  6.3,  1.85,1.16,"steel","belt"],
	[17.5,-98.,  5.6,  3.5,2.32,"case","net"]
]

static func plan()->Dictionary:
	var blocks:=[]
	for r in SURVEY:
		blocks.append({"rect":Rect2(r[0]-.5*r[2],r[1]-.5*r[3],r[2],r[3]),"h":r[4],"type":r[5]})
	return {
		"name":"货运机场","operation":true,"site":14,
		"bounds":Rect2(-25.,-110.,50.,122.),"spawn":Vector3(0.,0.,4.),
		"exit":Vector3(7.,0.,-108.),"gate_x":7.,
		"blocks":blocks,
		"groups":[
			[Vector3(-7.3,0.,-16.4),Vector3(9.,0.,-20.),Vector3(-16.,0.,-22.),
				Vector3(-2.7,0.,-25.7),Vector3(16.1,0.,-27.7)],
			[Vector3(13.1,0.,-39.),Vector3(-4.2,0.,-37.2),Vector3(-11.,0.,-48.),
				Vector3(2.23,0.,-56.6),Vector3(17.8,0.,-53.7)],
			[Vector3(-5.,0.,-61.),Vector3(11.94,0.,-64.),Vector3(-16.9,0.,-67.),
				Vector3(5.6,0.,-77.6),Vector3(.1,0.,-88.8)],
			[Vector3(-8.,0.,-90.),Vector3(14.,0.,-91.3),Vector3(6.9,0.,-96.1),
				Vector3(-15.,0.,-96.4)]
		],
		"snipers":[8,14],
		"handles":[
			[Vector3(6.,1.056,-36.433),Vector3(10.,1.056,-36.433)],
			[Vector3(-6.445,1.274,-74.045),Vector3(-9.25,1.492,-74.121)]
		],
		"stations":[
			[Vector3(6.,0.,-35.48),Vector3(10.,0.,-35.48)],
			[Vector3(-6.4,0.,-72.86),Vector3(-9.25,0.,-72.86)]
		],
		"ground":"626c76","sky":"223e66","horizon":"b9afbe",
		"sun":"ffd4ab","sun_dir":Vector3(.63,.46,-.63),"fog":.0057,"wet":true
	}

var _k:Kit
var _detail:bool

func build(k:Kit,layout:Dictionary)->void:
	_k=k
	_detail=k.tier>0
	_aircraft()
	for i in SURVEY.size():
		var entry:Dictionary=layout.blocks[i]
		var footprint:Rect2=entry.rect
		var p:=footprint.get_center()
		var along:=footprint.size.y>footprint.size.x
		var size:=footprint.size
		if along:size=Vector2(size.y,size.x)
		k.push(Vector3(p.x,0.,p.y),PI*.5 if along else 0.)
		match SURVEY[i][6]:
			"gear","nose":_undercarriage(SURVEY[i][6]=="nose")
			"power":_substation()
			"tug":_tug()
			"belt":_conveyor(size,entry.h)
			"divider":_divider(size,entry.h)
			"pod":_pod(size,entry.h,i)
			"bags":_trolley(size,entry.h,i)
			"lift":_lift(size,entry.h)
			_:_pallet(size,entry.h,i)
		k.pop()
	_apron()
	_perimeter()
	_skyline()
	k.layer=k.structure
	_k=null

# Fuselage stations: distance down the stand, centreline height and two radii.
# The belly rises aft, leaving space to walk under the cargo ramp and tail.
const PROFILE:=[
	Vector4(8.33,6.39,.001,.001),Vector4(8.79,6.42,1.04,.94),
	Vector4(9.84,6.52,1.94,1.61),Vector4(10.8,6.68,2.57,2.01),
	Vector4(11.73,6.82,2.98,2.32),Vector4(12.7,7.,3.37,2.84),
	Vector4(14.3,7.26,3.82,3.52),Vector4(16.6,7.49,4.09,4.06),
	Vector4(19.9,7.56,4.28,4.36),Vector4(26.,7.56,4.28,4.36),
	Vector4(39.,7.56,4.28,4.36),Vector4(54.,7.56,4.28,4.36),
	Vector4(61.,7.56,4.28,4.36),Vector4(66.,7.61,4.11,4.14),
	Vector4(70.,7.94,3.72,3.62),Vector4(76.,8.62,2.76,2.68),
	Vector4(81.2,9.33,1.64,1.59),Vector4(85.4,9.72,.71,.73),
	Vector4(86.8,9.75,.44,.41)
]

func _skin(r:Vector4,a:float,lift:float=.0)->Vector3:
	return Vector3(sin(a)*(r.z+lift),r.y+cos(a)*(r.w+lift),-r.x)

func _normal(i:int,a:float)->Vector3:
	var prev:Vector4=PROFILE[maxi(i-1,0)]
	var nxt:Vector4=PROFILE[mini(i+1,PROFILE.size()-1)]
	var t:=Vector3(cos(a)*PROFILE[i].z,-sin(a)*PROFILE[i].w,0.)
	return _k.frame.basis*t.cross(_skin(nxt,a)-_skin(prev,a)).normalized()

func _patch(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:String,kind:int=0)->void:
	var f:=_k.frame
	_k.quad(f*a,f*b,f*c,f*d,f.basis*((b-a).cross(d-a)).normalized(),_k.shade(tint,kind))

func _station(depth:float)->Vector4:
	for j in range(1,PROFILE.size()):
		var r:Vector4=PROFILE[j]
		if depth<=r.x:
			var prev:Vector4=PROFILE[j-1]
			return prev.lerp(r,inverse_lerp(prev.x,r.x,depth))
	return PROFILE[-1]

func _aircraft()->void:
	var k:=_k
	k.push(-X*10.5)
	var angles:=[.0,.23,.43,.66,.88,1.1,1.31,1.53,1.69,1.735,1.81,1.88,2.12,2.36,2.61,2.88,PI]
	for angle:float in angles.slice(1):angles.push_front(-angle)
	for j in range(angles.size()-1):
		var a:float=angles[j]
		var b:float=angles[j+1]
		var angle:=absf((a+b)*.5)
		var color:="e9e9df"
		if angle>1.88:color="8495a1"
		elif angle>1.81:color="f79c39"
		elif angle>1.735:color=RED
		elif angle>1.69:color=SHELL
		elif angle>1.53:color=OCEAN
		for i in PROFILE.size()-1:
			var start:Vector4=PROFILE[i]
			var end:Vector4=PROFILE[i+1]
			var paint:=color
			if i<2:paint="d5dad6"
			elif i>=16:paint=BLUE
			elif i>=14 and angle<1.53:paint=OCEAN
			var f:=k.frame
			var n:=_normal(i,a)
			k.quad(f*_skin(start,a),f*_skin(start,b),f*_skin(end,b),f*_skin(end,a),n,k.shade(paint,F.STEEL))
			k.layer.normals[-3]=_normal(i,b)
			k.layer.normals[-2]=_normal(i+1,b)
			k.layer.normals[-1]=_normal(i+1,a)
		if _detail:
			for depth:float in [9.84,16.6,26.,54.,61.,66.]:
				var r:=_station(depth)
				var r2:=_station(depth+.024)
				_patch(_skin(r,a,.009),_skin(r,b,.009),_skin(r2,b,.009),_skin(r2,a,.009),"798890")
	k.tube(Vector3(0.,9.75,-86.7),Vector3(0.,9.75,-87.),.42,INK,12)
	# Fixed windows in the pressure shell. Each strip follows the taper of
	# the nose and has a separate lower sill and raised stainless gasket.
	for side:float in SIDES:
		_windscreen(side)
		_wing(side)
		_tailplane(side)
		_freight_doors(side)
		for offset:float in [11.3,23.]:
			var inner:=offset<15.
			k.push(Vector3(offset*side,5.37 if inner else 5.21,-29.6 if inner else -35.))
			_turbine(inner)
			k.pop()
	# Twin marker beacons and the radome seam.
	for d:float in [24.,53.]:
		k.cylinder(Vector3(.0,11.97,-d),.19,.16,INK,8)
		k.cylinder(Vector3(.0,12.1,-d),.127,.14,SIGNAL,8,F.LIT)
	k.box(Vector3(0.,3.18,-32.),Vector3(.34,.1,.24),SIGNAL,F.LIT)
	k.halo(Vector3(0.,3.05,-32.),SIGNAL,.83)
	for d:float in [22.6,47.2,58.]:
		k.beam(Vector3(.0,11.85,-d),Vector3(.0,12.47,-d-.27),.087,.49,ALLOY)
	_fin()
	k.pop()

func _windscreen(side:float)->void:
	var k:=_k
	var sill:=[Vector2(.0,10.57),Vector2(.51,10.96),Vector2(.94,12.48),Vector2(1.19,14.46)]
	var brow:=[Vector2(.0,12.35),Vector2(.414,12.66),Vector2(.79,13.52),Vector2(.94,14.82)]
	for j in 3:
		for layer in 2:
			var margin:=.0 if layer==0 else .044
			var lift:=.053+layer*.018
			var steps:=6 if _detail else 3
			for i in steps:
				var vs:=[]
				for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
					var u:=margin+(1.-margin*2.)*(i+uv.x)/steps
					var low:Vector2=sill[j].lerp(sill[j+1],u)
					var high:Vector2=brow[j].lerp(brow[j+1],u)
					var v:=low.lerp(high,margin+(1.-margin*2.)*uv.y)
					# At this incidence a flat chord would sink below the crown.
					vs.append(_skin(_station(v.y),side*v.x,lift+.1))
				if side<0.:vs.reverse()
				_patch(vs[0],vs[1],vs[2],vs[3],INK if layer==0 else "132d42",F.STEEL if layer==0 else F.GLASS)
	for j in 4:
		var a:Vector2=sill[j]
		var b:Vector2=brow[j]
		k.beam(_skin(_station(a.y),side*a.x,.17),_skin(_station(b.y),side*b.x,.17),.077,.086,"8195a2",F.INOX)
	var p:=_skin(_station(10.63),side*.32,.19)
	k.beam(p,p+Vector3(side*.55,-.17,-.4),.056,.049,TIRE)
	k.beam(p+Vector3(side*.23,.0,-.12),p+Vector3(side*.73,-.22,-.57),.036,.06,TIRE)
	# Pitot and service lights below the cockpit.
	var probe:=_skin(_station(14.1),side*1.97)
	k.tube(probe,probe+Vector3(side*.46,-.04,.82),.092,ALLOY,8,F.INOX,true,.025)
	k.box(Vector3(side*2.84,4.87,-14.6),Vector3(.48,.3,.87),BLUE,F.ENAMEL,.058)
	k.box(Vector3(side*2.88,4.88,-14.13),Vector3(.39,.218,.061),LAMP,F.LIT)
	k.halo(Vector3(side*2.91,4.88,-14.06),LAMP,1.42)
	# Flush taxi lights below the front cheatline.
	var p0:=_skin(_station(11.94),side*2.21,.02)
	k.orient(p0,Basis(Y,side*.945)*Basis(X,.449))
	k.box(Vector3.ZERO,Vector3(.911,.299,.144),INK,F.ENAMEL,.046)
	for dx:float in SIDES:
		k.box(Vector3(dx*.203,.0,.103),Vector3(.314,.134,.069),LAMP,F.LIT)
	k.halo(Z*.147,LAMP,.816)
	k.pop()

func _freight_doors(side:float)->void:
	var k:=_k
	k.push(X*(4.279*side),PI*.5*side)
	# Hoist hatch and crew access panels set into the plain side of the hold.
	for spec:Vector3 in [Vector3(21.3,1.21,2.49),Vector3(27.3,6.7,3.56),Vector3(57.7,5.3,3.5)]:
		var d:=spec.x*side
		var w:=spec.y
		var h:=spec.z
		var bot:=6.37
		var top:=bot+h
		for s:float in SIDES:
			for i in 6:
				var y1:=bot+i*h/6.
				var y2:=y1+h/6.
				k.beam(Vector3(d+s*w*.5,y1,_side_z(y1)),Vector3(d+s*w*.5,y2,_side_z(y2)),.032,.034,"485867")
		for y:float in [bot,top]:
			k.box(Vector3(d,y,_side_z(y)),Vector3(w,.046,.05),"536678")
		for j in 3:
			k.box(Vector3(d+(j-1)*w*.32,bot+.13,_side_z(bot+.13)),Vector3(w*.125,.106,.076),ALLOY,F.INOX)
		k.box(Vector3(d,7.08,.003),Vector3(.38,.176,.04),INK)
		k.box(Vector3(d,7.09,.04),Vector3(.33,.047,.035),RED)
		if w>3.:
			k.text("货物编码",Vector3(d,8.26,.025),.29,BLUE,1.51)
		else:
			k.box(Vector3(d,8.15,.012),Vector3(.45,.45,.171),INK,F.GLASS,.067)
	k.text("港北物流",Vector3(35.22*side,8.62,.0),1.38,BLUE,6.9)
	k.text("B07-6691",Vector3(51.53*side,8.,.012),.67,INK,4.45)
	k.pop()

func _side_z(y:float)->float:
	return 4.28*(sqrt(1.-pow((y-7.56)/4.36,2.))-1.)+.02

# Each section is the leading edge point and chord length. The dark
# hinge cut under each wing remains visible from the service road.
func _foil(section:Vector4,ratio:float)->Array:
	var pts:=[]
	for uv:Vector2 in [Vector2(.0,.0),Vector2(.024,.31),Vector2(.18,.56),Vector2(.54,.46),
			Vector2(1.,.025),Vector2(1.,-.037),Vector2(.75,-.194),Vector2(.72,-.16),
			Vector2(.714,-.241),Vector2(.31,-.42),Vector2(.116,-.375),Vector2(.02,-.228)]:
		pts.append(Vector3(section.x,section.y+uv.y*section.w*ratio,section.z-uv.x*section.w))
	return pts

func _wing_panel(a:Vector4,b:Vector4,ratio:float,tip:bool=false)->void:
	var start:=_foil(a,ratio)
	var end:=_foil(b,ratio)
	for j in start.size():
		var n:=(j+1)%start.size()
		var tint:=SHELL if j<4 else "9baeb8"
		if j in [0,1,11]:tint="ccd7df"
		if j in [4,6,7]:tint=INK
		if j==5:tint="768da0"
		if tip:tint=RED if j<6 else "b0382d"
		if b.x>0.:
			_patch(start[j],end[j],end[n],start[n],tint,F.INOX if j==11 else F.STEEL)
		else:
			_patch(start[n],end[n],end[j],start[j],tint,F.INOX if j==11 else F.STEEL)
		if tip:
			var p:=Vector3(b.x,b.y,b.z-.38*b.w)
			_k.tri(p,end[n] if b.x>0. else end[j],end[j] if b.x>0. else end[n],RED)

func _wing(s:float)->void:
	var k:=_k
	var stations:=[
		Vector4(.0,9.98,-28.73,23.23),Vector4(4.*s,9.61,-30.44,21.12),
		Vector4(13.*s,9.16,-34.91,16.22),Vector4(23.*s,8.99,-39.8,11.2),
		Vector4(32.*s,9.51,-44.45,7.43),Vector4(38.41*s,10.02,-47.77,4.72),
		Vector4(39.7*s,10.14,-48.43,4.15)]
	for i in stations.size()-1:
		_wing_panel(stations[i],stations[i+1],.109,i==stations.size()-2)
	for x:float in [6.,10.3,14.7,19.2,23.7,28.1,32.4,36.2]:
		var y:=8.87+maxf(.0,x-23.)*.061
		var z:=-51.1-maxf(.0,x-23.)*.082
		var p:=Vector3(s*x,y,z)
		k.tube(p+Z*5.,p-Z*.2,.28,"73899b",8,F.STEEL,false,.31)
		k.tube(p-Z*.2,p-Z*2.1,.31,SHELL,8,F.STEEL,true,.064)
		if _detail:
			k.beam(p+Z*4.3-Y*.2,p-Z*1.1-Y*.17,.12,.11,BLUE)
			k.beam(p+X*.91+Z*2.9-Y*.2,p+X*.91-Y*.01,.035,.044,INK)
	# Wingtip fences curve out of the end ribs.
	var tip:=Vector3(39.5*s,10.18,-48.6)
	for side:float in SIDES:
		var p:=tip+X*(side*.085)
		_patch(p,p-Z*3.98,p+Vector3(.47*s,2.41,-4.97),p+Vector3(.47*s,2.41,-3.38),OCEAN)
		_patch(p-Z*3.98,p,p+Vector3(.47*s,2.41,-3.38),p+Vector3(.47*s,2.41,-4.97),OCEAN)
	k.beam(tip,tip+Vector3(.47*s,2.41,-3.38),.18,.14,SHELL)
	var lens:=SIGNAL if s<0. else GO
	k.box(tip,Vector3(.41,.27,.42),lens,F.LIT)
	k.halo(tip,lens,1.98)
	var lamp:=Vector3(s*7.1,9.38,-31.72)
	k.box(lamp,Vector3(1.42,.37,.41),INK,F.GLASS)
	for dx:float in SIDES:
		k.box(lamp+X*dx*.354+Z*.231,Vector3(.51,.2,.111),WHITE,F.LIT)
	k.halo(lamp+Z*.3,WHITE,2.21)

func _tailplane(s:float)->void:
	var a:=Vector4(.0,9.9,-71.2,13.45)
	var b:=Vector4(13.8*s,11.47,-79.91,6.1)
	var c:=Vector4(15.9*s,11.76,-81.2,4.73)
	_wing_panel(a,b,.103)
	_wing_panel(b,c,.103,true)
	var light:=Vector3(c.x,c.y,c.z-.13)
	_k.box(light,Vector3(.29,.19,.34),WHITE,F.LIT)
	_k.halo(light,WHITE,.99)

func _fin()->void:
	var k:=_k
	var leading:=Vector3(.0,10.,-64.)
	var peak:=Vector3(.0,24.,-79.)
	for s:float in SIDES:
		var foot:=leading+X*(.66*s)
		var top:=peak+X*(.24*s)
		var b:=Vector3(s*.28,10.,-85.5)
		var c:=Vector3(s*.21,24.,-87.15)
		if s>0.:_patch(foot,b,c,top,BLUE)
		else:_patch(top,c,b,foot,BLUE)
		# Diagonal freight livery and split rudder on the swept fin.
		for stripe in 3:
			var low:=.28+stripe*.126
			var high:=low+(.096 if stripe!=1 else .056)
			var tone:String=[RED,AMBER,SHELL][stripe]
			var a:=foot.lerp(top,low)+X*s*.027
			var q:=b.lerp(c,low+.215)+X*s*.027
			var r:=b.lerp(c,high+.215)+X*s*.027
			var t:=foot.lerp(top,high)+X*s*.027
			if s>0.:_patch(a,q,r,t,tone)
			else:_patch(t,r,q,a,tone)
		k.beam(b+Z*3.,c+Z*1.5,.092,.09,INK)
		k.text("07",Vector3(s*.37,21.74,-82.11),2.24,SHELL,3.65,s*PI*.5)
	_patch(leading-X*.66,leading+X*.66,peak+X*.24,peak-X*.24,ALLOY,F.INOX)
	k.box(Vector3(.0,24.06,-83.14),Vector3(.57,.32,8.23),OCEAN)
	k.box(peak+Y*.41,Vector3(.25,.41,.319),SIGNAL,F.LIT)
	k.halo(peak+Y*.46,SIGNAL,1.84)
	k.beam(Vector3(0.,10.,-85.5),Vector3(0.,24.,-87.15),.51,.23,BLUE)

func _turbine(inner:bool)->void:
	var k:=_k
	var n:=28 if _detail else 18
	# Open inlet, aluminium lip, acoustic liner and recessed fan disc.
	var profile:=[
		[.02,1.97,.19,2.06,"c0ccd1"],[.19,2.06,.12,2.21,"ecede8"],
		[.12,2.21,-.33,2.29,"b6c8ce"],[-.33,2.29,-.57,2.31,INK],
		[-.57,2.31,-1.02,2.35,RED],[-1.02,2.35,-1.17,2.36,AMBER],
		[-1.17,2.36,-3.94,2.36,OCEAN],[-3.94,2.36,-4.,2.36,INK],
		[-4.,2.36,-5.85,2.11,OCEAN],[-5.85,2.11,-6.12,2.02,ALLOY],
		[-6.12,2.02,-6.43,1.78,"505d69"],[-6.43,1.78,-7.7,1.3,"77898f"]]
	for row in profile:
		k.tube(Z*row[0],Z*row[2],row[1],row[4],n,F.INOX,false,row[3])
	# Inverted cylinder for the inside wall, with normals into the intake.
	for i in n:
		var a:=X.rotated(Z,TAU*i/n)
		var b:=X.rotated(Z,TAU*(i+1)/n)
		_patch(a*1.97+Z*.025,b*1.97+Z*.025,b*1.89-Z*.94,a*1.89-Z*.94,"354454",F.INOX)
	k.tube(-Z*.99,-Z*.91,1.95,"0d151d",n)
	k.tube(-Z*.87,-Z*.13,.58,"778994",n,F.INOX,true,.21)
	k.tube(-Z*.154,Z*.02,.214,ALLOY,n,F.INOX,true,.079)
	var count:=26 if _detail else 17
	for i in count:
		var a:=TAU*i/count
		var p:=X.rotated(Z,a)
		var q:=Y.rotated(Z,a)
		k.vane(-Z*.872,p*1.14,p*1.48-q*.31,q*.122,"748699")
		k.vane(-Z*.85,p*1.593-q*.018,p*.611-q*.18,q*.12,"445463")
	k.tube(-Z*7.39,-Z*7.74,1.36,INK,n)
	k.tube(-Z*7.6,-Z*8.17,1.02,"596570",n,F.INOX,true,.86)
	k.tube(-Z*8.17,-Z*8.27,.84,TIRE,n)
	k.tube(-Z*8.18,-Z*8.83,.51,"737f82",n,F.INOX,true,.18)
	k.beam(Vector3(.0,2.,-1.7),Vector3(.0,3.73,-5.32),.97,1.4,ALLOY)
	k.box(Vector3(.0,2.86,-5.72),Vector3(1.06,2.08,3.73),"9caeb8",F.ENAMEL,.151)
	for s:float in SIDES:
		k.text("01" if inner else "02",Vector3(2.37*s,.0,-2.58),.69,SHELL,1.5,s*PI*.5)
		if _detail:
			for j in 5:
				var a:=PI*(.61+j*.107)*s
				var p:=Vector3(sin(a),cos(a),.0)*2.36
				k.beam(p-Z*1.25,p-Z*3.93,.027,.036,BLUE)
				k.box(p-Z*1.9,Vector3(.072,.081,.28),ALLOY)

# Axle runs along local Z. Wheel hubs sit just outside the tire shoulder.
func _wheel(p:Vector3,r:float,w:float,s:float,color:String=ALLOY)->void:
	var k:=_k
	var axis:=Z*s*w*.5
	var n:=(16 if _detail else 10) if r>.45 else (10 if _detail else 6)
	k.tube(p-axis,p+axis,r,TIRE,n,F.RUBBER)
	var q:=p+axis
	k.tube(q,q+Z*(s*.038),r*.56,color,n,F.INOX)
	if not _detail:
		if r>.45:
			k.push(q+Z*(s*.047),.0 if s>0. else PI)
			k.ring(Vector3.ZERO,r*.198,r*.388,INK,10)
			k.pop()
		return
	if r>.45:
		k.tube(q+Z*(s*.04),q+Z*(s*.066),r*.39,INK,n,F.INOX)
		k.tube(q+Z*(s*.066),q+Z*(s*.127),r*.208,color,8,F.INOX)
		for i in 8:
			var v:=q+Z*(s*.075)+X.rotated(Z,i*PI*.25)*(.303*r)
			k.box(v,Vector3(.057,.057,.039),ALLOY,F.INOX)
	else:
		k.box(q+Z*(s*.055),Vector3(r*.56,r*.56,.044),INK)

func _undercarriage(nose:bool)->void:
	var k:=_k
	var r:=.675 if nose else .89
	var off:=.511 if nose else .981
	var span:=.0 if nose else 1.83
	var w:=.514 if nose else .689
	var top:=3.7 if nose else 4.12
	var rows:=[.0] if nose else [-span,.0,span]
	if not nose:
		# Fairing over the retraction bay where it meets the pressure shell.
		var sign_x:=signf(k.frame.origin.x+10.5)
		var p:=Vector3(-.48,4.86,-.71*sign_x)
		k.box(p,Vector3(10.72,2.31,2.92),"889dad",F.STEEL,.49)
		k.tube(p-X*5.15,p-X*8.77,1.29,ALLOY,12,F.STEEL,true,.084)
		k.tube(p+X*5.15,p+X*8.19,1.29,ALLOY,12,F.STEEL,true,.154)
		k.box(Vector3(.0,3.74,.0),Vector3(6.03,.17,2.57),INK,F.GRILLE)
	else:
		k.box(Vector3(.0,3.34,.0),Vector3(3.38,.2,1.89),INK)
	for x:float in rows:
		k.tube(Vector3(x,r,-off),Vector3(x,r,off),r*.32,"465668",8,F.INOX)
		for s:float in SIDES:
			_wheel(Vector3(x,r,off*s),r,w,s)
			var p:=Vector3(x,r,off*.56*s)
			k.box(p,Vector3(r*.74,r*.51,.347),BLUE,F.ENAMEL)
			k.beam(p,Vector3(.0,2.02,.0),.171,.163,ALLOY,F.INOX)
			if x<=-span:
				var chock:=Vector3(x-r*.81,.127,off*s)
				k.box(chock,Vector3(.443,.246,w*1.14),AMBER,F.CAUTION)
	k.box(Y*r,Vector3(span*2.+.61,.54,.77),INK,F.ENAMEL)
	k.tube(Y*r,Y*top,.228 if nose else .35,ALLOY,10,F.INOX)
	k.tube(Y*2.17,Y*top,.296 if nose else .442,BLUE,10,F.ENAMEL)
	for y:float in [1.27,2.14,2.45,top-.24]:
		k.cylinder(Y*y,.332 if nose else .508,.138,"9da6a4",10,F.INOX)
	for s:float in SIDES:
		k.beam(Vector3(.0,1.81,s*.169),Vector3(.94,top,s*.58),.141,.129,"6a818c")
		k.box(Vector3(.0,top-.53,s*(.93 if nose else 1.32)),Vector3(2.07 if nose else 5.47,.97,.1),"a0b3bc")
		if _detail:
			for x in (2 if nose else 5):
				k.box(Vector3(x-(.5 if nose else 2.),top-.53,s*(.899 if nose else 1.28)),Vector3(.069,.974,.116),BLUE)
			k.tube(Vector3(.0,1.17,s*.35),Vector3(-.74,2.35,s*.36),.041,TIRE,6)
			k.tube(Vector3(-.74,2.35,s*.36),Vector3(-.27,top,s*.46),.041,TIRE,6)
	if nose:
		k.push(Vector3(-.46,2.63,.0),-.5*PI)
		k.box(Vector3.ZERO,Vector3(1.03,.61,.143),SHELL,F.ENAMEL)
		k.text("07",Z*.08,.43,INK)
		k.box(Vector3(.0,-.45,.02),Vector3(.89,.311,.34),INK)
		for s:float in SIDES:
			k.box(Vector3(s*.229,-.45,.2),Vector3(.29,.215,.061),WHITE,F.LIT)
		k.halo(Vector3(.0,-.45,.29),WHITE,1.07)
		k.pop()

func _substation()->void:
	var k:=_k
	k.box(Y*.16,Vector3(6.8,.32,2.2),"646b70",F.CAST)
	k.box(Y*1.18,Vector3(6.67,1.82,1.994),BLUE,F.ROLLER)
	k.box(Y*2.133,Vector3(6.8,.169,2.19),"a5b5ba",F.INOX)
	k.box(Vector3(.0,1.994,1.01),Vector3(6.74,.122,.123),AMBER,F.ENAMEL)
	k.box(Vector3(.0,.61,1.012),Vector3(6.55,.427,.046),"172635",F.GRILLE)
	for s:float in SIDES:
		k.push(X*(s*2.))
		k.box(Vector3(.0,1.316,1.041),Vector3(1.81,1.198,.109),INK)
		k.box(Vector3(.0,1.324,1.099),Vector3(1.716,1.136,.069),"bac5c3",F.ENAMEL,.02)
		k.box(Vector3(.0,1.73,1.142),Vector3(1.589,.259,.031),BLUE)
		k.text("应急电源",Vector3(-.231,1.731,1.17),.163,SHELL)
		k.text("A" if s<0. else "B",Vector3(.547,1.723,1.171),.207,LAMP)
		k.layer=k.background
		k.box(Vector3(.0,1.194,1.16),Vector3(.56,.721,.052),INK,F.ENAMEL)
		k.box(Vector3(.0,1.207,1.206),Vector3(.209,.673,.067),"394955")
		k.box(Vector3(.0,1.216,1.25),Vector3(.1,.61,.036),TIRE)
		k.tube(Vector3(-.153,1.207,1.271),Vector3(.153,1.207,1.271),.086,ALLOY,10,F.INOX)
		k.box(Vector3(-.554,1.392,1.163),Vector3(.373,.264,.06),INK)
		k.box(Vector3(-.554,1.402,1.199),Vector3(.311,.191,.012),"6b958a",F.SCAN)
		k.text("24 V",Vector3(-.554,1.153,1.162),.089,INK)
		k.beam(Vector3(-.571,1.332,1.215),Vector3(-.493,1.459,1.215),.016,.019,LAMP,F.LIT)
		for n in 5:
			k.box(Vector3(-.669+n*.057,1.473,1.216),Vector3(.016,.034,.018),INK)
		for dx:float in SIDES:
			k.box(Vector3(.379*dx,1.49,1.149),Vector3(.076,.086,.02),BLUE)
			k.box(Vector3(.379*dx,1.077,1.149),Vector3(.076,.086,.02),RED)
		k.box(Vector3(.53,1.396,1.161),Vector3(.213,.206,.09),INK)
		k.box(Vector3(.53,1.396,1.214),Vector3(.106,.109,.027),"4aa9ce",F.LIT)
		k.box(Vector3(.52,1.044,1.145),Vector3(.321,.153,.029),RED)
		k.text("危险",Vector3(.52,1.044,1.168),.106,SHELL)
		k.box(Vector3(.0,1.92,1.156),Vector3(1.11,.053,.18),INK)
		k.box(Vector3(.0,1.883,1.185),Vector3(.977,.039,.088),WHITE,F.LIT)
		k.halo(Vector3(.0,1.849,1.23),WHITE,.51)
		k.layer=k.structure
		for y:float in [.42,.578]:
			k.tube(Vector3(.07,y,1.086),Vector3(-s*1.38,y,1.086),.067,ALLOY,8,F.INOX)
		if _detail:
			for u:float in SIDES:
				for v:float in SIDES:
					k.box(Vector3(.804*u,1.314+.511*v,1.135),Vector3(.045,.045,.024),INK)
		k.pop()
	k.box(Vector3(.0,1.134,1.021),Vector3(1.47,1.429,.172),OCEAN,F.ENAMEL)
	k.box(Vector3(.0,1.5,1.13),Vector3(1.305,.414,.056),INK)
	k.text("10 kV",Vector3(.0,1.502,1.168),.245,AMBER)
	k.box(Vector3(.0,1.068,1.119),Vector3(1.271,.306,.027),ALLOY,F.GRILLE)
	k.box(Vector3(.0,.73,1.128),Vector3(1.292,.165,.039),YELLOW,F.CAUTION)
	for s:float in SIDES:
		k.box(Vector3(3.35*s,1.33,.0),Vector3(.083,1.178,1.437),INK,F.GRILLE)
		k.box(Vector3(3.318*s,1.,.913),Vector3(.143,1.91,.122),SHELL,F.ENAMEL)
		k.box(Vector3(1.68*s,1.284,-1.013),Vector3(2.983,.879,.056),"3d5563",F.GRILLE)

func _tug()->void:
	var k:=_k
	# The two steering axles flank a low ballast compartment. The open
	# hatch exposes the recorder and a coiled cable at standing height.
	k.box(Y*.603,Vector3(7.17,.647,2.66),INK,F.ENAMEL,.118)
	k.box(Y*1.041,Vector3(7.14,.62,3.43),AMBER,F.ENAMEL,.12)
	k.box(Y*1.341,Vector3(6.97,.094,3.46),INK)
	k.box(Vector3(-1.927,1.64,.0),Vector3(3.133,.587,3.31),"b66522",F.ENAMEL,.095)
	k.box(Vector3(-2.117,1.957,.0),Vector3(2.73,.14,3.31),SHELL,F.ENAMEL)
	k.box(Vector3(-2.328,2.094,.0),Vector3(1.732,.164,2.43),BLUE,F.GRILLE)
	k.box(Vector3(2.619,1.416,.0),Vector3(1.712,.286,3.38),SHELL,F.ENAMEL,.074)
	k.box(Vector3(.971,1.737,-.144),Vector3(2.581,.719,2.982),"172837",F.GLASS)
	k.box(Vector3(.968,2.12,.0),Vector3(2.915,.179,3.47),SHELL,F.ENAMEL,.05)
	for s:float in SIDES:
		k.box(Vector3(.952,2.035,1.638*s),Vector3(2.814,.073,.144),INK)
		for x:float in [-.317,2.239]:
			k.beam(Vector3(x,1.33,1.643*s),Vector3(x-.091,2.141,1.564*s),.093,.106,SHELL)
		k.box(Vector3(-1.853,1.611,s*1.678),Vector3(2.76,.378,.063),INK,F.GRILLE)
		for x:float in [-2.52,2.51]:
			k.box(Vector3(x,.919,1.61*s),Vector3(1.712,.683,.277),TIRE)
			_wheel(Vector3(x,.684,1.484*s),.674,.559,s,"d0923b")
			k.box(Vector3(x,1.31,1.621*s),Vector3(1.839,.108,.325),SHELL)
		k.box(Vector3(-1.117,.927,s*1.708),Vector3(.827,.453,.097),OCEAN)
		k.text("R2",Vector3(-1.117,.927,s*1.763),.354,SHELL,.713,0. if s>0. else PI)
		k.box(Vector3(-3.518,.682,1.178*s),Vector3(.163,.374,.911),AMBER,F.CAUTION)
		k.box(Vector3(3.504,1.057,1.302*s),Vector3(.19,.348,.572),INK)
		k.box(Vector3(3.595,1.059,1.302*s),Vector3(.054,.205,.466),LAMP,F.LIT)
		k.halo(Vector3(3.62,1.059,1.302*s),LAMP,.689)
		k.box(Vector3(3.517,.5,1.056*s),Vector3(.154,.3,1.371),INK)
		k.cylinder(Vector3(2.812,1.636,s*1.338),.127,.164,RED,10)
		k.cylinder(Vector3(2.812,1.75,s*1.338),.122,.163,"ff9131",10,F.LIT)
	k.box(Vector3(3.501,1.064,.0),Vector3(.164,.4,1.613),"364552",F.GRILLE)
	k.box(Vector3(3.438,.534,.0),Vector3(.301,.222,.371),RED)
	k.cylinder(Vector3(3.54,.565,.0),.069,.452,INK,8)
	# Recessed driver's doorway, grab rail and dash camera.
	k.box(Vector3(1.138,1.274,1.548),Vector3(1.614,1.391,.486),INK,F.RUBBER,.062)
	k.layer=k.background
	k.box(Vector3(1.146,.536,1.644),Vector3(1.391,.099,.266),ALLOY,F.GRILLE)
	k.box(Vector3(.861,1.119,1.779),Vector3(.391,.828,.129),"344254",F.RUBBER,.062)
	k.box(Vector3(1.547,1.21,1.807),Vector3(.644,.574,.117),"445569",F.ENAMEL,.027)
	k.box(Vector3(1.555,1.256,1.887),Vector3(.572,.38,.118),TIRE,F.ENAMEL)
	k.box(Vector3(1.53,1.274,1.955),Vector3(.4,.231,.019),"244963",F.SCAN)
	k.box(Vector3(1.773,1.374,1.968),Vector3(.036,.037,.023),"59afd4",F.LIT)
	k.tube(Vector3(1.548,1.468,1.831),Vector3(1.549,1.745,1.808),.036,ALLOY,8)
	k.box(Vector3(1.561,1.713,1.824),Vector3(.423,.213,.185),INK,F.ENAMEL,.031)
	k.tube(Vector3(1.63,1.711,1.907),Vector3(1.63,1.711,1.964),.078,ALLOY,10,F.INOX)
	k.tube(Vector3(1.63,1.711,1.962),Vector3(1.63,1.711,1.992),.062,"192c3b",10,F.GLASS)
	k.text("值班记录",Vector3(1.542,.995,1.881),.117,SHELL)
	k.box(Vector3(1.23,2.016,1.684),Vector3(1.237,.052,.088),LAMP,F.LIT)
	k.halo(Vector3(1.26,1.99,1.791),LAMP,.563)
	for x:float in [.173,2.067,-.543]:
		k.tube(Vector3(x,.879,1.809),Vector3(x,1.865,1.809),.041,ALLOY,8,F.INOX)
		for y:float in [.879,1.865]:
			k.tube(Vector3(x,y,1.686),Vector3(x,y,1.82),.043,ALLOY,8,F.INOX)
	k.box(Vector3(-1.226,1.757,1.719),Vector3(.712,.32,.126),BLUE)
	k.text("PWR",Vector3(-1.224,1.759,1.788),.17,SHELL)
	k.box(Vector3(-1.25,1.492,1.786),Vector3(.374,.064,.159),ALLOY,F.INOX)
	# Rubber door seal, riveted kickplate, seat back and recorder harness.
	k.box(Vector3(1.13,.632,1.821),Vector3(1.69,.133,.087),YELLOW,F.CAUTION)
	k.box(Vector3(.773,1.699,1.798),Vector3(.749,.446,.03),"263d4b",F.GLASS)
	k.box(Vector3(.824,1.6,1.837),Vector3(.329,.184,.136),"48535a",F.RUBBER,.037)
	k.box(Vector3(.836,.837,1.862),Vector3(.479,.13,.164),"536473",F.RUBBER,.034)
	k.beam(Vector3(.991,1.423,1.879),Vector3(.642,.988,1.879),.068,.057,BLUE)
	k.box(Vector3(.677,.999,1.917),Vector3(.117,.091,.034),RED)
	k.box(Vector3(1.544,.87,1.838),Vector3(.514,.053,.073),ALLOY,F.INOX)
	k.tube(Vector3(1.384,1.704,1.849),Vector3(1.225,1.682,1.837),.018,TIRE,6)
	k.tube(Vector3(1.225,1.682,1.837),Vector3(1.225,1.387,1.854),.018,TIRE,6)
	for dx:float in SIDES:
		k.box(Vector3(-1.249+dx*.144,1.493,1.741),Vector3(.043,.119,.103),INK)
		k.box(Vector3(-2.518+dx*.427,1.732,1.72),Vector3(.214,.061,.039),RED,F.LIT)
		k.box(Vector3(-2.518+dx*.427,1.521,1.72),Vector3(.08,.093,.054),ALLOY)
	k.box(Vector3(-2.524,1.631,1.724),Vector3(.49,.42,.039),INK)
	k.text("80 t",Vector3(-2.524,1.631,1.761),.157,SHELL)
	k.box(Vector3(2.316,1.795,1.713),Vector3(.29,.381,.119),BLUE,F.ENAMEL,.037)
	k.box(Vector3(2.316,1.796,1.779),Vector3(.227,.315,.02),"586974",F.GLASS)
	k.layer=k.structure

func _axles(size:Vector2,r:float)->void:
	var k:=_k
	for s:float in SIDES:
		for d:float in SIDES:
			var p:=Vector3(s*(size.x*.5-r*1.9),r,(size.y*.5-r*.64)*d)
			if _detail:_wheel(p,r,r*.84,d)
			else:k.box(p,Vector3(r*1.8,r*2.,r),TIRE,F.RUBBER)

func _divider(size:Vector2,h:float)->void:
	var k:=_k
	k.box(Y*.141,Vector3(size.x,.282,size.y),"8b918e",F.CAST)
	k.box(Y*(h*.5+.14),Vector3(size.x-.078,h-.28,size.y*.68),"a7a7a2",F.CAST,.072 if _detail else .0)
	for s:float in SIDES:
		var p:=Vector3(.0,h-.21,(size.y*.34+.006)*s)
		k.face(p,X*s*(size.x-.141),Y*.243,RED,F.PAINT)
		for i in 4:
			k.face(p+X*size.x*(i-1.5)*.223+Z*.005*s,X*s*size.x*.113,Y*.245,SHELL,F.PAINT)
		k.box(Vector3((size.x*.5-.427)*s,h-.015,.0),Vector3(.201,.089,.247),INK)
		k.box(Vector3((size.x*.5-.427)*s,h+.061,.0),Vector3(.144,.079,.189),LAMP,F.LIT)

func _pallet(size:Vector2,h:float,i:int)->void:
	var k:=_k
	var w:=size.x
	var d:=size.y
	var color:String=["7b8772","947460","7c9395","697b85","996841"][i%5]
	var strap:String=AMBER if i%3==0 else "443c33"
	k.box(Y*.092,Vector3(w,.18,d),"594637",F.ENAMEL)
	k.box(Y*(.083+h*.5),Vector3(w-.073,h-.193,d-.073),color,F.RUBBER,.074 if _detail else .0)
	for s:float in SIDES:
		k.push(Vector3(.0,.0,d*s*.5),0. if s>0. else PI)
		for j in 3:
			k.face(Vector3((j-1)*w*.317,.09,.004),X*w*.257,Y*.109,TIRE)
			k.face(Vector3((j-1)*w*.317,h*.541,-.025),X*.119,Y*(h-.192),strap)
		k.face(Vector3(.0,h*.31,-.02),X*(w-.147),Y*.109,strap)
		k.face(Vector3(.0,h*.769,-.02),X*(w-.147),Y*.109,strap)
		if _detail:
			var count:=int(w/.55)
			for j in count:
				var x:=w*((j+.5)/count-.5)
				for u:float in SIDES:
					var a:=Vector3(x-.24*u,.194,-.012)
					var b:=Vector3(x+.24*u,h-.078,-.012)
					k.face((a+b)*.5,X*.032,b-a,"3b3630")
			for x:float in [-.317,.317]:
				k.box(Vector3(w*x,h*.31,-.012),Vector3(.185,.132,.033),ALLOY,F.INOX)
		k.face(Vector3(w*.174,h*.539,.005),X*.581,Y*.344,SHELL)
		k.text("XM 1326",Vector3(w*.174,h*.55,.012),.094,INK,.534)
		k.pop()
		for j in 2:
			var p:=Vector3(s*(w*.5-.021),h*.541,(j-.5)*d*.6)
			k.face(p,-Z*.148*s,Y*(h-.209),strap)
		k.face(Vector3(.0,h+.004,s*d*.3),X*(w-.131),-Z*.148,strap)
	for j in 3:k.face(Vector3((j-1)*w*.317,h+.009,.0),X*.117,-Z*(d-.108),strap)

func _pod(size:Vector2,h:float,i:int)->void:
	var k:=_k
	var w:=size.x
	var d:=size.y
	var paint:String=OCEAN if i%2==0 else "b35337"
	_axles(size,.198)
	k.box(Y*.37,Vector3(w,.182,d),INK)
	k.box(Y*.512,Vector3(w-.124,.163,d-.196),ALLOY,F.INOX)
	k.box(Y*(h*.5+.287),Vector3(w-.169,h-.574,d-.156),"bac5c6",F.INOX,.137 if _detail else .0)
	for s:float in SIDES:
		k.push(Vector3(.0,.0,s*(d*.5-.063)),.0 if s>0. else PI)
		k.face(Y*(h*.5+.297),X*(w-.444),Y*(h-.744),"59616a",F.ROLLER)
		k.face(Vector3(.0,.768,.008),X*(w-.416),Y*.316,paint)
		k.face(Vector3(.0,h-.238,.011),X*(w-.417),Y*.286,paint)
		for side:float in SIDES:
			k.box(Vector3((w*.5-.156)*side,h*.5+.264,.0),Vector3(.133,h-.448,.137),SHELL,F.INOX)
			k.box(Vector3((w*.5-.517)*side,.78,.034),Vector3(.234,.115,.053),INK)
			k.face(Vector3((w*.5-.541)*side,.773,.07),X*.135,Y*.053,LAMP,F.LIT)
		k.text("KGTU 824391",Vector3(-w*.229,h-.228,.029),.137,SHELL,w*.365)
		k.text("港北物流",Vector3(.0,h*.531+.253,.031),.339,"dae5df")
		k.pop()
		var p:=Vector3(s*(w*.5-.071),h*.548+.234,.0)
		k.face(p,-Z*s*(d-.352),Y*.698,paint)
		k.text("B07",p+X*s*.014,.42,SHELL,d-.539,s*PI*.5)
		if _detail:
			for j in 5:
				k.box(p+Vector3(.0,.477,(j-2)*.292),Vector3(.034,.179,.037),BLUE)
			for j in 2:
				k.box(Vector3(.0,h*.5+.302,(d*.5-.036)*s)+X*(j-.5)*w*.611,Vector3(.075,h-.622,.083),ALLOY,F.INOX)
	k.box(Y*(h-.02),Vector3(w-.117,.069,d-.134),"a5b2b9",F.RIB)

func _trolley(size:Vector2,h:float,i:int)->void:
	var k:=_k
	_axles(size,.185)
	k.box(Y*.354,Vector3(size.x,.202,size.y),BLUE,F.ENAMEL)
	k.box(Y*.571,Vector3(size.x-.092,.328,size.y-.106),"aab9b6",F.RIB)
	for j in 5:
		var color:String=["aa5530","293e51","94785d","396f7d","66544d"][(i+j)%5]
		var x:=(j-2.)*(size.x-.49)/5.
		var height:=.362-.054*((j+i)%3)
		k.box(Vector3(x,h-height*.5-.036*(j%2),-.085),Vector3((size.x-.641)/5.,height,size.y-.344),color,F.RUBBER,.071 if _detail else .0)
		if _detail:
			k.box(Vector3(x,h-.061*(j%2),-.084),Vector3(.045,.043,size.y-.387),TIRE)
			k.box(Vector3(x,h-.097,size.y*.5-.244),Vector3(.214,.046,.062),ALLOY)
	for s:float in SIDES:
		k.box(Vector3((size.x*.5-.067)*s,.741,.0),Vector3(.115,.696,size.y),OCEAN,F.GRILLE)
		k.box(Vector3(.0,.94,s*(size.y*.5-.041)),Vector3(size.x,.063,.071),ALLOY)
		k.box(Vector3(.0,.533,s*(size.y*.5-.038)),Vector3(size.x-.166,.193,.069),AMBER)
		for j in 3:
			k.box(Vector3((j-1)*size.x*.364,.67,s*(size.y*.5-.037)),Vector3(.071,.61,.067),BLUE)
		k.text("A07",Vector3(.0,.511,s*(size.y*.5+.009)),.126,INK,.72,.0 if s>0. else PI)

func _conveyor(size:Vector2,h:float)->void:
	var k:=_k
	_axles(size,.251)
	k.box(Y*.486,Vector3(size.x-.447,.281,size.y-.092),BLUE)
	k.box(Y*.899,Vector3(size.x-.34,.426,size.y-.194),TIRE,F.RUBBER)
	k.box(Y*(h-.149),Vector3(size.x,.154,size.y-.139),ALLOY,F.GRILLE)
	for s:float in SIDES:
		k.box(Vector3(.0,h-.178,s*(size.y*.5-.047)),Vector3(size.x,.356,.093),AMBER,F.ENAMEL)
		k.face(Vector3(.0,h-.16,s*(size.y*.5+.009)),X*s*size.x*.831,Y*.101,INK,F.CAUTION)
		k.tube(Vector3((size.x*.5-.2)*s,.89,size.y*.49),Vector3((size.x*.5-.2)*s,.89,-size.y*.49),.201,INK,8)
		k.text("注意升降",Vector3(1.9,h-.174,s*(size.y*.5+.018)),.159,SHELL,1.1,.0 if s>0. else PI)
	for j in (22 if _detail else 10):
		var u:=float(j)/(21. if _detail else 9.)
		var p:=Vector3((u-.5)*(size.x-.252),h-.084,.0)
		if _detail:
			k.tube(p-Z*(size.y*.47),p+Z*(size.y*.47),.081,"697985",8,F.INOX,false)
		else:k.box(p,Vector3(.11,.097,size.y-.189),BLUE)

func _lift(size:Vector2,h:float)->void:
	var k:=_k
	_axles(size,.371)
	k.box(Y*.68,Vector3(size.x,.548,size.y-.199),INK)
	k.box(Y*(h-.114),Vector3(size.x,.226,size.y),AMBER,F.CAUTION)
	for s:float in SIDES:
		for angle:float in SIDES:
			k.beam(Vector3(2.74*angle,.441,s*1.246),Vector3(-2.74*angle,.978,s*1.251),.106,.161,OCEAN)
		k.box(Vector3(.0,.729,1.337*s),Vector3(.57,.268,.056),SHELL)
		k.text("24 t",Vector3(.0,.731,1.373*s),.173,INK,.46,.0 if s>0. else PI)
	for j in 16:
		k.face(Vector3((j-7.5)*.38,h+.005,.0),X*.184,-Z*2.362,INK,F.GRILLE)

# Surface paint is paper-thin. Edges, stripe and inset symbols have
# separate offsets so intersections survive a long, shallow zoom.
func _line(a:Vector2,b:Vector2,w:float,tint:String,y:float=.016)->void:
	var v:=b-a
	var u:=Vector3(-v.y,.0,v.x).normalized()*w
	_k.face(Vector3((a.x+b.x)*.5,y,(a.y+b.y)*.5),u,Vector3(v.x,.0,v.y),tint,F.PAINT)

func _sweep(p:Vector2,r:float,first:float,last:float,width:float,tint:String,y:float)->void:
	for j in 20:
		var a:=Vector2.from_angle(lerpf(first,last,j/20.))
		var b:=Vector2.from_angle(lerpf(first,last,(j+1)/20.))
		var p1:=p+a*(r-.5*width)
		var p2:=p+b*(r-.5*width)
		var p3:=p+b*(r+.5*width)
		var p4:=p+a*(r+.5*width)
		_patch(Vector3(p1.x,y,p1.y),Vector3(p2.x,y,p2.y),Vector3(p3.x,y,p3.y),Vector3(p4.x,y,p4.y),tint,F.PAINT)

func _arrow(x:float,z:float,s:float=1.)->void:
	var k:=_k
	k.push(Vector3(x,.024,z),.0 if s>0. else PI)
	k.face(Z*.42,X*.274,-Z*2.82,SHELL,F.PAINT)
	k.tri(Vector3(-.842,.0,-.913),Vector3(.842,.0,-.913),-Z*2.378,SHELL,F.PAINT)
	k.pop()

func _apron()->void:
	var k:=_k
	# The yellow nosewheel lead-in peels away from the double white
	# service road. Inside the red bounds are engine ingestion zones.
	for pass_index in 2:
		var w:=.41 if pass_index==0 else .226
		var y:=.01 if pass_index==0 else .021
		var tint:=INK if pass_index==0 else YELLOW
		_sweep(Vector2(-10.5,-13.),11.83,.0,PI*.5,w,tint,y)
		_line(Vector2(-10.5,-1.17),Vector2(-28.,-1.17),w,tint,y)
		_line(Vector2(1.33,-13.),Vector2(1.33,-88.),w,tint,y)
		_sweep(Vector2(16.33,-88.),15.,PI,PI*1.5,w,tint,y)
		_line(Vector2(16.33,-103.),Vector2(28.,-103.),w,tint,y)
		_line(Vector2(-10.5,-1.4),Vector2(-10.5,-72.),w,tint,y)
		_line(Vector2(-28.,8.8),Vector2(27.,8.8),w,tint,y)
	for d:float in [-4.,-7.,-10.,-13.,-17.,-20.]:
		_line(Vector2(-12.38,d),Vector2(-8.62,d),.191,YELLOW,.026)
	for center:Vector2 in [Vector2(.8,-29.),Vector2(12.5,-34.4),Vector2(-21.8,-29.)]:
		_sweep(center,5.,.0,PI,.119,RED,.018)
		for sign_x:float in SIDES:
			var p:=center+Vector2(sign_x*5.,.0)
			_line(p,p-Vector2(.0,6.2),.123,RED,.018)
	# White ladder marks and a gated service route connecting the flood door.
	for x:float in [-3.,3.2,10.8,21.8]:
		_line(Vector2(x,12.),Vector2(x,-110.),.152,SHELL,.015)
		if x>0.:_line(Vector2(x+.341,12.),Vector2(x+.341,-110.),.068,SHELL,.015)
	for i in 24:
		var z:=-i*5.+8.
		for x:float in [.02,7.02]:
			_line(Vector2(x,z),Vector2(x,z-2.38),.117,"c9c8b7",.012)
	for z:float in [-3.,-52.,-84.,-103.]:
		_arrow(5.311,z)
		_arrow(8.963,z,-1.)
	for z:float in [-2.8,-31.77,-69.,-101.]:
		_line(Vector2(-25.,z),Vector2(-3.1,z),.181,RED,.018)
		_line(Vector2(11.25,z),Vector2(25.,z),.181,RED,.018)
	for p:Vector2 in [Vector2(-1.17,.485),Vector2(-6.4,-23.),Vector2(14.4,-47.),Vector2(-8.3,-80.)]:
		k.orient(Vector3(p.x,.033,p.y),Basis(X,-PI*.5))
		k.face(-Z*.006,X*2.788,Y*1.529,INK,F.PAINT)
		k.text("A07",Vector3.ZERO,1.035,YELLOW,2.57)
		k.pop()
	for j in 22:
		var z:=-4. - j*4.61
		for edge:float in SIDES:
			var x:=edge*22.67
			_line(Vector2(x,z),Vector2(x+edge*2.22,z-2.42),.186,YELLOW,.017)
			if _detail:
				k.face(Vector3(edge*23.59,.014,z),X*1.31,-Z*.36,"252f38",F.GRILLE)
	for i in 16:
		var z:=4.-i*7.35
		for x:float in [-3.34,11.46]:
			k.box(Vector3(x,.017,z),Vector3(.283,.041,.383),INK,F.INOX)
			k.box(Vector3(x,.043,z),Vector3(.184,.029,.196),"56bff4",F.LIT)
			if i%2==1:k.halo(Vector3(x,.085,z),"4ea5ef",.392)
	for x:float in [-22.,-15.7,14.4]:
		for j in 9:
			var z:=-7.9-10.16*j
			_line(Vector2(x,z),Vector2(x+5.,z),.137,"e4dbba",.017)
			_line(Vector2(x,z),Vector2(x,z-1.6),.137,"e4dbba",.017)

func _perimeter()->void:
	var k:=_k
	k.layer=k.background
	for s:float in SIDES:
		k.push(Vector3(25.45*s,.0,-49.),-s*PI*.5)
		# Low barriers preserve the view out across the parallel apron.
		k.box(Y*.188,Vector3(122.,.38,.873),"686f74",F.CAST)
		for j in 20:
			var x:=(j-9.5)*6.1
			var solid:=j%5 in [0,1]
			if solid:
				k.box(Vector3(x,.71,.0),Vector3(6.039,.82,.657),"8a9394",F.CAST)
				k.face(Vector3(x,1.,.337),X*5.93,Y*.136,RED if j%2==0 else SHELL,F.PAINT)
			else:
				for y:float in [.692,1.134]:
					k.box(Vector3(x,y,.0),Vector3(6.19,.074,.079),"7f919e",F.INOX)
				for side:float in SIDES:
					k.box(Vector3(x+side*2.797,.729,.0),Vector3(.089,.913,.098),AMBER)
				if _detail:
					k.box(Vector3(x,.729,.0),Vector3(.084,.903,.064),AMBER)
					k.face(Vector3(x,.243,.445),X*1.15,Y*.181,YELLOW,F.CAUTION)
			if j%4==0:
				var p:=Vector3(x-2.64,1.345,.0)
				k.box(p-Y*.181,Vector3(.291,.344,.327),INK)
				k.box(p,Vector3(.21,.169,.296),LAMP,F.LIT)
				k.halo(p+Z*.136,LAMP,.816)
		k.pop()
	# Entry from customs through a baffled, open inspection canopy.
	k.push(Vector3(.0,.0,12.1),PI)
	for s:float in SIDES:
		k.box(Vector3(15.453*s,.863,-.531),Vector3(20.37,1.741,1.166),BLUE,F.RIB)
		k.box(Vector3(15.453*s,1.73,-.531),Vector3(20.42,.123,1.25),ALLOY)
		k.box(Vector3(5.546*s,2.732,-3.94),Vector3(.721,5.464,7.821),OCEAN,F.CAST)
		k.box(Vector3(5.546*s,.748,.03),Vector3(.741,1.496,.143),AMBER,F.CAUTION)
		k.box(Vector3(5.546*s,3.133,.084),Vector3(.311,.581,.311),GO,F.LIT)
		k.halo(Vector3(5.546*s,3.133,.264),GO,.87)
	k.box(Vector3(.0,5.31,-3.773),Vector3(13.6,.747,8.5),BLUE,F.RIB)
	k.text("港北检查站",Vector3(.0,5.32,.491),.53,SHELL)
	for j in 4:
		k.face(Vector3(.0,4.923,-1.17-j*1.71),X*8.3,Z*.23,WHITE,F.LIT)
	k.box(Vector3(.0,.625,-9.947),Vector3(19.,1.25,.584),"899194",F.CAST)
	k.pop()
	_floodgate()
	k.layer=k.structure

func _floodgate()->void:
	var k:=_k
	k.push(Vector3(7.,.0,-110.48))
	for s:float in SIDES:
		var w:=27. if s<0. else 13.
		var x:=(6.1+w*.5)*s
		k.box(Vector3(x,1.463,-.97),Vector3(w,2.937,2.8),"7e888d",F.CAST)
		k.box(Vector3(x,2.961,-.967),Vector3(w+.03,.221,2.958),ALLOY)
		k.box(Vector3(x,1.347,.458),Vector3(w,.219,.061),OCEAN)
		k.box(Vector3(x,3.761,-.367),Vector3(w,.102,.109),BLUE)
		for i in int(w/2.4)+1:
			k.box(Vector3((6.1+i*2.364)*s,3.445,-.367),Vector3(.096,.704,.111),ALLOY)
		k.push(X*(5.76*s))
		k.box(Vector3(.0,4.112,-.95),Vector3(1.517,8.264,2.694),BLUE,F.ENAMEL)
		k.box(Vector3(.0,.731,-.974),Vector3(1.626,1.462,2.771),"979da0",F.CAST)
		k.box(Vector3(.0,4.287,.423),Vector3(.973,5.51,.096),INK,F.GRILLE)
		k.box(Vector3(.0,2.199,.487),Vector3(1.187,1.153,.146),BLUE)
		k.box(Vector3(.0,2.191,.573),Vector3(.789,.71,.067),INK)
		for j in 3:
			var p:=Vector3((j-1)*.163,2.194,.631)
			k.beam(p+Vector3(-.078,.151,.0),p+Vector3(.078,.0,.0),.047,.088,GO,F.LIT)
			k.beam(p+Vector3(-.078,-.15,.0),p+Vector3(.078,.0,.0),.047,.088,GO,F.LIT)
		k.halo(Vector3(.0,2.168,.691),GO,1.04)
		k.box(Vector3(-.581*s,.717,.48),Vector3(.287,1.381,.113),YELLOW,F.CAUTION)
		for u:float in SIDES:
			k.box(Vector3(.536*u,4.78,.476),Vector3(.119,6.648,.177),ALLOY)
		k.box(Vector3(.0,8.294,-.937),Vector3(1.769,.259,3.046),SHELL)
		k.cylinder(Vector3(.0,8.662,-.647),.446,.816,BLUE,10)
		k.cylinder(Vector3(.0,9.158,-.647),.355,.24,AMBER,10)
		k.cylinder(Vector3(.0,9.387,-.647),.154,.36,SIGNAL,8,F.LIT)
		k.halo(Vector3(.0,9.39,-.647),SIGNAL,.939)
		if _detail:
			for j in 9:
				var y:=2.894+j*.427
				k.box(Vector3(.0,y,.506),Vector3(.748,.046,.079),"73848e")
		k.pop()
	k.box(Vector3(.0,6.615,-1.036),Vector3(10.48,2.03,1.439),OCEAN,F.ROLLER)
	k.box(Vector3(.0,7.74,-.918),Vector3(12.419,.236,2.82),ALLOY)
	k.box(Vector3(.0,5.831,-.203),Vector3(10.17,.468,.287),RED)
	for j in 9:
		k.face(Vector3((j-4)*1.147,5.833,-.052),X*.563,Y*.463,SHELL,F.PAINT)
	k.box(Vector3(.0,6.769,.31),Vector3(8.643,1.26,.34),BLUE)
	k.face(Vector3(.0,6.773,.491),X*8.47,Y*1.146,ALLOY)
	k.face(Vector3(.0,6.773,.511),X*8.37,Y*1.073,BLUE)
	k.text("沿   江",Vector3(-1.411,6.768,.529),.691,SHELL)
	k.text("B07",Vector3(2.318,6.768,.529),.767,AMBER)
	for s:float in SIDES:
		var p:=Vector3(s*3.259,5.52,-.327)
		k.box(p,Vector3(2.287,.093,.171),WHITE,F.LIT)
		k.halo(p,WHITE,1.69)
		# A pair of guide lamps continues down the bridge approach.
		k.box(Vector3(5.32*s,.468,-24.),Vector3(.764,.941,47.),"798893",F.CAST)
		k.box(Vector3(5.32*s,1.312,-24.),Vector3(.107,.143,47.),ALLOY)
		for j in 12:
			var z:=-3.-j*3.97
			k.box(Vector3(5.32*s,1.154,z),Vector3(.114,.529,.121),OCEAN)
			k.box(Vector3(5.32*s,1.394,z),Vector3(.121,.107,.367),LAMP,F.LIT)
		k.face(Vector3(4.45*s,.021,-24.),X*.139,-Z*48.,SHELL,F.PAINT)
	for j in 10:
		k.face(Vector3(.0,.021,-2.51-j*5.),X*.167,-Z*2.68,YELLOW,F.PAINT)
	k.pop()

func _skyline()->void:
	var k:=_k
	k.layer=k.background
	_control_tower()
	_stack()
	_bridge()
	for p:Vector3 in [Vector3(27.27,16.8,-30.2),Vector3(-31.,18.4,-24.),
			Vector3(-26.9,18.8,-69.4),Vector3(26.8,17.4,-93.),
			Vector3(-23.,16.7,-119.),Vector3(28.,15.4,7.4)]:
		_floodlight(p)
	for p:Vector3 in [Vector3(-44.,.0,-16.),Vector3(53.,.0,-70.),Vector3(-46.,.0,-91.6)]:
		k.push(p,-PI*.5*signf(p.x))
		_terminal()
		k.pop()
	k.push(Vector3(4.,.0,35.),PI)
	_terminal()
	k.pop()
	_loader()
	# Windswept, layered silhouettes across the municipal airfield.
	for s:float in SIDES:
		k.push(Vector3(88.*s,-.35,-47.),-.5*PI*s)
		k.box(Vector3(.0,.0,.0),Vector3(208.,.83,33.),"596775",F.CAST)
		for i in 12:
			var x:=(i-5.5)*16.63
			var height:=5.63+((3*i+int(s)+5)%7)*1.042
			k.box(Vector3(x,height*.5,-4.),Vector3(16.63,height,19.4),"6a7c8b",F.RIB)
			k.face(Vector3(x,height*.69,5.724),X*15.57,Y*1.51,INK,F.GLASS)
			k.face(Vector3(x,height*.71,5.851),X*14.91,Y*.217,"c4b79c",F.LIT)
			if i%4==2:
				k.box(Vector3(x,height+1.,-4.),Vector3(7.13,2.45,9.37),BLUE,F.GRILLE)
				k.box(Vector3(x,height+4.76,-2.71),Vector3(.272,6.27,.24),INK)
				k.box(Vector3(x,height+7.92,-2.71),Vector3(.321,.354,.328),SIGNAL,F.LIT)
		k.pop()
	for x:float in [-78.,-52.,-34.,46.,64.,88.]:
		var h:=6.+absf(x)*.15
		k.box(Vector3(x,h*.5,-141.),Vector3(20.,h,19.),"697b83",F.CAST)
		k.face(Vector3(x,h*.78,-131.37),X*18.,Y*1.6,BLUE,F.GLASS)
		k.box(Vector3(x,h,-141.),Vector3(20.6,.517,19.6),ALLOY)
		for j in 4:
			k.face(Vector3(x+(j-1.5)*4.6,h*.768,-131.31),X*3.787,Y*.489,LAMP,F.LIT)
		if x in [-52.,64.]:
			for j in 3:
				k.cylinder(Vector3(x+(j-1)*5.1,h*.63,-126.3),2.414,h*1.26,ALLOY,10)
				k.cylinder(Vector3(x+(j-1)*5.1,h*1.21,-126.3),2.45,.584,RED,10)
	k.layer=k.structure

func _control_tower()->void:
	var k:=_k
	k.push(Vector3(41.,.0,-68.))
	k.tube(-Y*.1,Y*22.,5.46,"a3a9ac",10,F.CAST,true,3.44)
	for i in 5:
		k.push(Vector3.ZERO,TAU*i/5.)
		k.beam(Vector3(.0,.0,5.17),Vector3(.0,21.67,3.22),1.41,.87,BLUE)
		k.beam(Vector3(.0,3.67,5.29),Vector3(.0,18.17,4.09),.21,.167,"b0cbd2",F.LIT)
		k.pop()
	k.tube(Y*18.7,Y*22.5,3.621,"9aaab2",12,F.STEEL,true,7.27)
	k.cylinder(Y*22.57,7.94,.53,INK,12)
	k.cylinder(Y*23.16,7.14,.797,OCEAN,12)
	k.tube(Y*23.38,Y*27.,6.386,"203041",12,F.GLASS,true,7.893)
	for i in 12:
		k.push(Vector3.ZERO,TAU*i/12.)
		k.beam(Vector3(.0,23.22,6.43),Vector3(.0,27.11,7.92),.216,.258,ALLOY)
		k.beam(Vector3(.0,22.78,7.637),Vector3(.0,23.817,7.637),.104,.106,SHELL)
		k.push(Vector3.ZERO,PI/12.)
		k.box(Vector3(.0,23.79,7.394),Vector3(4.03,.107,.116),SHELL)
		k.face(Vector3(.0,26.48,7.521),X*3.69,Y*.126,"f8d29d" if i%3==0 else WHITE,F.LIT)
		k.face(Vector3(.0,24.355,6.684),X*2.446,Y*.349,"7d959e" if i%2 else "c19b71",F.LIT)
		if i%3==0:
			k.face(Vector3(.0,25.074,6.95),X*2.927,Y*.554,"a87b51",F.LIT)
			k.face(Vector3(.0,25.269,7.01),X*2.839,Y*.074,LAMP,F.LIT)
		if _detail:
			k.beam(Vector3(.0,23.268,6.181),Vector3(.0,27.1,7.667),.119,.148,INK)
			k.box(Vector3(.0,22.474,7.729),Vector3(3.11,.087,.114),WHITE,F.LIT)
		k.pop()
		k.pop()
	k.cylinder(Y*27.16,8.417,.381,SHELL,12)
	k.cylinder(Y*27.471,7.896,.316,RED,12)
	k.cylinder(Y*27.88,5.712,.638,INK,12)
	k.cylinder(Y*28.53,3.711,.99,BLUE,12)
	k.cylinder(Y*29.896,.406,2.33,ALLOY,10)
	for s:float in SIDES:
		k.cylinder(Vector3(5.376*s,29.645,1.203),.11,4.231,INK,8)
		k.box(Vector3(5.376*s,31.882,1.203),Vector3(.274,.361,.279),SIGNAL,F.LIT)
		k.halo(Vector3(5.376*s,31.89,1.203),SIGNAL,1.33)
		k.halo(Vector3(4.658*s,26.445,5.979),LAMP,1.174)
	k.pop()

func _stack()->void:
	var k:=_k
	k.push(Vector3(24.8,.0,-128.))
	k.box(Vector3(.0,4.6,.0),Vector3(16.,9.2,19.615),"50626a",F.RIB)
	k.box(Vector3(.0,9.333,.0),Vector3(16.477,.435,20.),ALLOY)
	for i in 4:
		var x:=(i-1.5)*3.884
		k.face(Vector3(x,4.4,9.819),X*3.249,Y*6.139,INK,F.GRILLE)
		k.box(Vector3(x,8.094,9.837),Vector3(3.602,.256,.211),LAMP,F.LIT)
	for j in 5:
		k.box(Vector3(-8.069,4.996,(j-2)*4.281),Vector3(.203,8.162,.198),ALLOY)
	for y:float in [2.06,7.656]:
		k.box(Vector3(-8.11,y,.0),Vector3(.144,.133,19.366),ALLOY)
	k.tube(Y*8.,Y*22.,3.12,"9e9d97",12,F.CAST,true,1.896)
	for i in 5:
		k.tube(Y*(22.+i*4.24),Y*(22.+(i+1)*4.24),1.896-i*.113,RED if i%2==0 else SHELL,12,F.ENAMEL,false,1.896-(i+1)*.113)
	for y:float in [22.,34.7,42.45]:
		k.cylinder(Y*y,2.53,.214,INK,12)
		k.cylinder(Y*(y+.964),2.467,.101,ALLOY,12)
		for j in 8:k.box(Y*(y+.5)+X.rotated(Y,TAU*j/8.)*2.37,Vector3(.076,1.,.076),INK)
	k.cylinder(Y*43.21,1.39,.244,INK,12)
	for s:float in SIDES:
		var p:=Vector3(s*1.704,43.621,1.496)
		k.box(p,Vector3(.315,.426,.324),SIGNAL,F.LIT)
		k.halo(p,SIGNAL,1.743)
	k.pop()

func _floodlight(p:Vector3)->void:
	var k:=_k
	var h:=p.y
	k.push(Vector3(p.x,.0,p.z),-signf(p.x)*.787)
	k.tube(Vector3.ZERO,Y*h,.38,"82929b",8,F.INOX,true,.179)
	k.box(Y*1.05,Vector3(1.174,2.101,1.161),BLUE,F.GRILLE)
	k.box(Y*(h-.847),Vector3(5.108,.197,1.037),INK)
	k.box(Y*h,Vector3(4.994,1.494,.461),"354558")
	for j in 5:
		var x:=(j-2)*.981
		for i in 2:
			k.face(Vector3(x,h-.341+i*.717,.24),X*.829,Y*.557,LAMP if j%3==0 else WHITE,F.LIT)
	for s:float in SIDES:
		k.beam(Y*(h-1.9),Vector3(2.35*s,h-.714,.0),.134,.167,BLUE)
		if _detail:
			k.box(Vector3(.0,h-.191,-.384*s),Vector3(4.971,.059,.048),ALLOY)
			k.box(Vector3(2.519*s,h-.214,.0),Vector3(.093,1.289,.816),ALLOY)
	k.box(Y*(h+.916),Vector3(.182,.254,.211),SIGNAL,F.LIT)
	k.halo(Y*h+Z*.41,WHITE,3.653)
	k.pop()

func _terminal()->void:
	var k:=_k
	k.box(Vector3(.0,4.883,-9.762),Vector3(45.,9.8,19.54),"7f9199",F.RIB)
	k.box(Vector3(.0,9.859,-8.614),Vector3(46.,.344,22.237),BLUE)
	k.box(Vector3(.0,7.118,.379),Vector3(45.177,.517,1.489),OCEAN)
	k.box(Vector3(.0,8.624,.079),Vector3(44.888,1.881,.192),INK,F.GLASS)
	k.box(Vector3(.0,10.72,-8.991),Vector3(20.769,1.414,8.238),INK,F.GRILLE)
	k.box(Vector3(.0,11.55,-8.989),Vector3(21.08,.186,8.58),ALLOY)
	for j in 6:
		var x:=(j-2.5)*7.364
		k.push(X*x)
		k.box(Vector3(-3.617,3.347,.211),Vector3(.512,6.72,.473),BLUE)
		k.face(Vector3(.0,2.886,.048),X*6.148,Y*5.75,"475968" if j%2 else "8b9ca3",F.ROLLER)
		k.face(Vector3(.0,6.316,.052),X*5.881,Y*.749,BLUE)
		k.text("0"+str(j+1),Vector3(.0,6.31,.072),.566,SHELL)
		k.face(Vector3(.0,6.884,1.133),X*4.347,Y*.093,LAMP,F.LIT)
		k.face(Vector3(.0,9.156,.197),X*6.957,Y*.155,WHITE,F.LIT)
		if _detail:
			for i in 4:
				var u:=(i-1.5)*1.842
				k.box(Vector3(u,8.582,.103),Vector3(.109,2.338,.329),ALLOY)
				if (j+i)%3==1:k.face(Vector3(u+.926,8.72,.193),X*1.686,Y*1.156,"636a66",F.LIT)
			k.box(Vector3(.0,1.337,.118),Vector3(5.22,.217,.051),YELLOW,F.CAUTION)
		k.pop()
	k.box(Vector3(.0,8.626,.324),Vector3(12.53,1.946,.312),BLUE)
	k.text("港北物流",Vector3(.0,8.627,.5),1.244,SHELL)

# The same two vermilion portals frame the next section of the coast road.
func _bridge()->void:
	var k:=_k
	k.push(Vector3(7.,.0,-162.))
	# A final ridge of port buildings seen between the suspension piers.
	for i in 23:
		var x:=(i-11.)*8.43
		var h:=6.+fposmod(i*7.263,11.46)+7.*cos(i*1.773)
		var p:=Vector3(x,.0,-123.+fposmod(i*2.477,8.69))
		k.box(p+Y*(h*.5-1.),Vector3(9.162,h+2.,11.4),"5e6c7c",F.CAST)
		if h>13.:
			k.box(p+Y*(h+.821),Vector3(4.621,1.677,4.89),INK)
			k.face(p+Vector3(.0,h-2.,5.758),X*7.761,Y*.847,"a79477",F.LIT)
			k.box(p+Y*(h+3.241),Vector3(.204,4.89,.26),BLUE)
			k.box(p+Y*(h+5.764),Vector3(.487,.554,.387),SIGNAL,F.LIT)
	k.box(Vector3(.0,-.549,-48.),Vector3(44.,1.081,132.),"52606a",F.CAST)
	for s:float in SIDES:
		k.box(Vector3(20.74*s,.521,-48.),Vector3(.7,1.19,132.),"7e858d",F.CAST)
		for z:float in [.0,-78.]:
			var p:=Vector3(19.8*s,.0,z)
			k.box(p+Y*16.6,Vector3(3.29,34.83,4.61),"c3432b")
			k.box(p+Y*17.+Z*2.36,Vector3(2.287,33.97,.127),"ed5835")
			k.box(p+Y*33.37,Vector3(3.632,.56,4.797),"cccfc7")
			k.box(p+Y*34.31,Vector3(.471,.643,.557),SIGNAL,F.LIT)
			for h:float in [15.1,26.8]:
				k.box(Vector3(9.98*s,h,z),Vector3(20.,2.66,3.649),"c3432b")
				k.beam(Vector3(18.31*s,h-5.11,z),Vector3(13.25*s,h-.21,z),.907,.896,"ed5835")
		for i in 18:
			var u:=i/18.
			var v:=(i+1)/18.
			var a:=Vector3(19.8*s,7.3+26.7*pow(u*2.-1.,2.),-78.*u)
			var b:=Vector3(19.8*s,7.3+26.7*pow(v*2.-1.,2.),-78.*v)
			k.beam(a,b,.573,.493,"364651")
			k.beam(a,Vector3(a.x,.7,a.z),.143,.143,"364651")
		k.beam(Vector3(19.8*s,34.,.0),Vector3(19.8*s,.39,42.),.581,.491,"364651")
		for i in 9:
			var p:=Vector3(s*8.5,.0,31.-i*11.81)
			k.box(p+Y*3.76,Vector3(.151,7.614,.18),BLUE)
			k.beam(p+Y*7.51,p+Vector3(-2.18*s,8.329,.0),.171,.126,BLUE)
			k.box(p+Vector3(-2.337*s,8.287,.0),Vector3(.73,.19,.397),LAMP,F.LIT)
	k.pop()

func _loader()->void:
	var k:=_k
	# A bridge loader feeds the forward hatch, high enough to keep the
	# passage below clear where the pantograph crosses the boundary.
	k.push(Vector3(-14.76,6.44,-27.3))
	var end:=Vector3(-18.37,-5.38,.0)
	k.beam(Vector3.ZERO,end,3.79,.49,"586673")
	for s:float in SIDES:
		var p:=Vector3(.0,.118,1.846*s)
		k.beam(p,p+end,.209,.391,AMBER)
		k.beam(p+Y,p+Y+end,.087,.092,AMBER)
		for j in 9:
			k.beam(p+end*(j/8.),p+Y+end*(j/8.),.073,.078,AMBER)
		k.beam(p-X*1.988-Y*3.,p-X*5.061-Y*1.597,.178,.28,BLUE)
		k.beam(p-X*8.69-Y*2.638,p-X*1.811-Y*3.063,.196,.211,BLUE)
		k.beam(p-X*1.988-Y*3.,p-X*1.988-Y*.579,.183,.191,BLUE)
		k.box(Vector3(-14.427,-5.376,s*1.068),Vector3(.844,2.259,.617),BLUE)
	if _detail:
		for i in 29:
			var p:=end*((i+.5)/29.)+Y*.247
			k.beam(p-Z*1.716,p+Z*1.716,.14,.106,ALLOY)
	k.pop()
	# Open section of the powered sorting belt. The covers hide both
	# ends of the moving loop, so no parcels appear in mid-air.
	k.push(Vector3(30.,.0,-19.))
	k.box(Y*1.224,Vector3(2.412,.639,33.91),OCEAN,F.GRILLE)
	k.box(Y*1.57,Vector3(2.12,.114,34.),INK)
	for s:float in SIDES:
		k.box(Vector3(.0,1.966,14.72*s),Vector3(3.1,3.89,5.16),BLUE,F.RIB)
		k.box(Vector3(.0,3.958,14.72*s),Vector3(3.336,.167,5.378),ALLOY)
		k.box(Vector3(-1.589,2.91,14.72*s),Vector3(.118,.133,3.682),WHITE,F.LIT)
		k.text("转运区",Vector3(-1.589,2.23,14.72*s),.528,SHELL,3.98,-.5*PI)
		k.box(Vector3(1.145*s,1.701,.0),Vector3(.09,.187,29.),AMBER)
	for i in 7:
		k.box(Vector3(.0,.531,(i-3)*3.68),Vector3(1.941,1.062,.393),INK)
	k.pop()

# The moving mechanisms use their own rigid batches. No per-fan or
# per-lamp nodes are required. The fan blades turn in the surface shader.
var _radar:MeshInstance3D
var _belt:MeshInstance3D
var _switches:MeshInstance3D
var _powered:MeshInstance3D
var _recorder:MeshInstance3D
var _beacons:MeshInstance3D
var _clock:=.0
var _live:=false
var _switched_at:=-2.

func _mount(root:Node3D,paint:Material,kit:Kit,title:String,p:Vector3)->MeshInstance3D:
	var batch:=MeshInstance3D.new()
	batch.name=title
	batch.mesh=kit.background.mesh()
	batch.material_override=paint
	batch.position=p
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.layers=2|16
	root.add_child(batch)
	kit.background=Kit.Sheet.new()
	kit.layer=kit.background
	return batch

func animate(root:Node3D,_layout:Dictionary,paint:Material,tier:int)->void:
	var k:=Kit.new()
	k.layer=k.background
	k.box(Y*.71,Vector3(5.892,1.462,.484),INK,F.GRILLE)
	k.box(Vector3(.0,.71,.263),Vector3(5.634,1.284,.075),ALLOY,F.GRILLE)
	k.box(Vector3(.0,1.43,.0),Vector3(6.027,.131,.61),RED)
	for s:float in SIDES:
		k.box(Vector3(2.871*s,1.61,.0),Vector3(.213,.274,.196),SIGNAL,F.LIT)
		k.beam(Vector3(.0,-.162,-.274),Vector3(s*2.596,1.387,-.253),.126,.16,SHELL)
	_radar=_mount(root,paint,k,"Sweep",Vector3(41.,30.877,-68.))
	# The first and last loads are always inside the belt hoods.
	for i in 9:
		var p:=Vector3(.0,.0,3.38*(i-4.5))
		var h:=.73+.11*(i%2)
		k.box(p+Y*h*.5,Vector3(1.48,h,1.541),"966d4d" if i%2 else "80908f",F.ENAMEL)
		k.box(p+Y*h*.5,Vector3(1.493,h+.015,.131),INK)
		if tier>0:k.box(p+Vector3(-.745,h*.548,.423),Vector3(.052,.291,.37),SHELL)
	_belt=_mount(root,paint,k,"SortingBelt",Vector3(30.,1.63,-19.))
	for s:float in SIDES:
		k.box(Vector3(2.*s,.0,.157),Vector3(.089,.081,.314),ALLOY,F.INOX)
		k.box(Vector3(2.*s,.0,.295),Vector3(.419,.138,.127),RED,F.ENAMEL,.031)
		k.box(Vector3(2.*s,.0,.357),Vector3(.269,.053,.018),SHELL)
	_switches=_mount(root,paint,k,"Disconnects",Vector3(8.,1.207,-36.729))
	for s:float in SIDES:
		k.box(Vector3(8.53+2.*s,1.396,-36.761),Vector3(.116,.115,.019),GO,F.LIT)
		k.box(Vector3(8.+2.*s,1.552,-36.736),Vector3(.169,.041,.027),GO,F.LIT)
	for j in 10:
		for x:float in [3.55,10.384]:
			k.box(Vector3(x,.054,-39.-j*6.82),Vector3(.111,.029,.631),GO,F.LIT)
	_powered=_mount(root,paint,k,"ServiceRoad",Vector3.ZERO)
	k.box(Vector3(-6.465,1.27,-74.031),Vector3(.287,.114,.025),GO,F.LIT)
	k.box(Vector3(-9.25,1.394,-74.196),Vector3(.133,.045,.042),GO,F.LIT)
	_recorder=_mount(root,paint,k,"Playback",Vector3.ZERO)
	for p:Vector3 in [Vector3(-10.5,3.127,-32.),Vector3(-10.5,12.154,-24.),Vector3(-10.5,12.154,-53.),
			Vector3(-10.5,24.51,-79.),Vector3(23.096,43.621,-126.504),Vector3(26.504,43.621,-126.504)]:
		k.box(p,Vector3(.49,.244,.41),"ff9d83",F.LIT)
	_beacons=_mount(root,paint,k,"BeaconFlash",Vector3.ZERO)
	react(0,false)
	seek(.0)

func react(step:int,complete:bool)->void:
	var on:=step>0 or complete
	if on and not _live:_switched_at=_clock
	_live=on
	if _powered:_powered.visible=_live
	if _recorder:_recorder.visible=step>1 or complete
	if _switches and not _live:_switches.rotation.x=.536

func seek(time:float)->void:
	_clock=time
	if not _radar:return
	_radar.rotation.y=time*.77
	_belt.position.z=-19.+fposmod(1.49*time,3.38)
	var t:=smoothstep(.0,.29,time-_switched_at)
	_switches.rotation.x=.536-1.28*t if _live else .536
	var beat:=fposmod(time,2.29)
	_beacons.visible=beat<.115 or (beat>.271 and beat<.364)

