## Pier-side cold stores, a rail interchange and container cranes. Buildings
## are deliberately not playable unless they also appear in roofs_path.
extends RefCounted
const Route=preload("res://crossing/roofs_path.gd")
const Quarter=preload("res://crossing/roofs_quarter.gd")
const Terminal=preload("res://crossing/roofs_terminal.gd")
const K=preload("res://crossing/roofs_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const DARK:=Color("232627")
const WALL:=Color("565651")
const CREAM:=Color("9ea698")
const SLATE:=Color("484849")
const EDGE:=Color("898982")
const RUST:=Color("a43b29")
const ORANGE:=Color("cfb899")
const AQUA:=Color("98b6a4")
const LIT:=Color("d2d5cc")
const RED:=Color("e6483e")
const CONTAINERS:=[Color("50645e"), Color("a8402d"), Color("435e4b"), Color("a07c4b"), Color("67564d"), Color("adae9a")]
const YARD:=[Color("8e5d4a"),Color("455e59"),Color("8d9789"),Color("53675a"),Color("978b76")]
const TEXT:=["01","02","03","04","05","06","07","08","09"]
const RAIL_Z:=[-71.69,-176.59]
const BOTTOM:=Route.BELOW
var rng:=RandomNumberGenerator.new()
var placards:Array=[]
var quality:int
var route:Route
var quarter:Quarter
var terminal:Terminal

func _init(layout:Route,detail:int):
	quality=detail
	route=layout
	quarter=Quarter.new(detail)
	terminal=Terminal.new(quarter)

func _rng(a:float,b:float)->float:
	return rng.randf_range(a,b)

func _tower(k:K,here:Vector3,w:float,d:float,colour:Color,id:int,close:bool)->void:
	var h:=here.y-BOTTOM
	var ctr:=here-Y*h*.5
	if absf(here.x)<69.:quarter.shade.block(ctr,Vector3(w,h,d))
	var rows:=maxi(2,ceili(h/3.24))
	var nx:=maxi(2,roundi(w/2.16))
	var nz:=maxi(2,roundi(d/2.16))
	var housing:=(id+int(signf(here.x)))%3==0
	var skin:=K.WAREHOUSE if close and not housing else K.FACADE
	for dx:float in [-1.,1.]:
		k.tile(ctr+Z*d*.5*dx,X*w*dx,Y*h,colour,skin,id*9+dx+5,Vector2.ZERO,Vector2(nx,rows))
		k.tile(ctr+X*w*.5*dx,-Z*d*dx,Y*h,colour,skin,id*9-dx,Vector2.ZERO,Vector2(nz,rows))
		if close:
			var end:=ctr+X*(w-.58)*.5*dx
			k.box(end,Vector3(.714,h,.917),WALL,K.RIBS)
			k.box(ctr+Z*d*.424*dx,Vector3(w+.239,h,.58),WALL,K.TIN)
			if id%3==1:
				var r:=end+Z*(d*.5+.18)-X*dx*.26
				k.box(r,Vector3(.534,h,.349),RUST if id%2 else AQUA,K.RIBS)
	k.tile(here,X*w,-Z*d,DARK,K.DECK)
	k.box(here-Y*.28,Vector3(w+.256,.48,d+.285),SLATE)
	if close:quarter.building(k,here,w,d,id,signf(here.x))
	elif quality>0 or id%3==0:quarter.crown(k,here,w,d,id)
	if close or id%4==1:
		var top:=here+Y*.98+X*w*.16
		k.box(top,Vector3(w*.44,1.98,d*.38),WALL,K.RIBS)
		k.box(top+Y,Vector3(w*.46,.16,d*.41),EDGE)
		k.box(here-Y*h*.22,Vector3(w+.294,.28,d+.294),DARK)
		if id%2==0 or close:
			var pole:=top+Y*.73
			var crown:=pole+Y*_rng(4.,12.)
			k.beam(pole,crown,.126,.126,SLATE)
			k.box(crown,Vector3(.253,.371,.253),RED,K.HAZARD)
			for sign_x:float in [-1.,1.]:
				k.beam(crown-Y*1.2,pole+X*sign_x*w*.29-Y*.91,.033,.032,DARK)
				k.box(here+X*w*.422*sign_x+Y*.135,Vector3(.18,.38,.18),RED,K.GLOW)

func _crane(k:K,x:float,z:float,h:float,dir:float,over:bool)->void:
	var base:=Vector3(x,BOTTOM,z)
	var top:=Vector3(x,h,z)
	var boom_length:=absf(x)+10. if over else 25.2
	var tip:=top+X*dir*boom_length
	var tail:=top-X*dir*8.2
	quarter.shade.block((tip+tail)*.5,Vector3(boom_length+8.2,.52,1.94))
	var frame:=RUST if over else Color("9e4334")
	var light:=Color("ae4e3b")
	for sign_x:float in [-1.,1.]:
		var foot:=base+X*2.18*sign_x
		var up:=top+X*1.72*sign_x
		for sign_z:float in [-1.,1.]:
			k.beam(foot+Z*sign_z*2.18,up+Z*sign_z*1.72,.61,.54,frame)
		k.beam(base+X*2.1*sign_x+Z*2.,up+Z*1.7,.34,.34,light)
		var n:=int((top.y-BOTTOM)/(4.8 if quality>0 else 7.1))
		for j in n:
			var one:=base+Y*(float(j)*(h-BOTTOM)/n)
			var two:=base+Y*((j+1.)*(h-BOTTOM)/n)
			var side:=1. if j%2==1 else -1.
			k.pipe(one+X*1.9*sign_x+Z*1.75*side,two+X*1.9*sign_x-Z*1.75*side,.141,frame,K.METAL,3,false)
			if sign_x>0.:
				k.pipe(one+X*1.86*side+Z*1.83,two-X*1.86*side+Z*1.83,.143,frame,K.METAL,3,false)
		var d:=Z*sign_x*.87
		k.beam(tail+d,tip+d,.26,.37,light)
		k.beam(tail+d+Y*1.67,tip+d+Y*1.67,.17,.16,light)
		var segments:=(12 if not over else 16) if quality>0 else 8
		for j in segments:
			var a0:=tail.lerp(tip,float(j)/segments)+d
			var a1:=tail.lerp(tip,float(j+1)/segments)+d
			k.pipe(a0+Y*(1.67 if j%2 else 0.),a1+Y*(0. if j%2 else 1.67),.088,frame,K.METAL,3,false)
		k.beam(top+Y*10.6+d,tip-X*dir*4.6+d+Y*1.71,.084,.088,EDGE)
		k.beam(top+Y*10.6+d,tail+d+Y*1.73,.108,.096,DARK)
	k.box(top-Y*.26,Vector3(4.68,.54,4.3),DARK)
	k.box(top+Y*1.01+X*dir*2.39,Vector3(2.22,2.5,3.82),frame)
	k.box(top+Y*1.62+X*dir*2.66,Vector3(2.32,1.14,3.93),ORANGE,K.GLASS)
	k.box(top+Y*6.01,Vector3(.54,9.65,.54),frame)
	k.box(top+Y*10.9,Vector3(.24,.44,.24),RED,K.HAZARD)
	k.box(tail+Y*.09,Vector3(3.6,2.1,3.),Color("666667"))
	k.box(tip+Y*1.78,Vector3(.24,.38,.24),RED,K.HAZARD)
	for i in 6:
		var lamp:=tail.lerp(tip,(i+.42)/6.)-Y*.273
		k.lamp(lamp,.739,ORANGE)
		if over:quarter.beacon(lamp,true,4.483)
	if quality==0:return
	var cab:=top+Y*1.624+X*dir*2.66
	k.box(cab+Y*.714,Vector3(2.663,.195,4.326),DARK)
	for s:float in [-1.,1.]:
		k.box(cab+X*s*.961+Z*1.961,Vector3(.088,1.119,.081),DARK)
		k.box(cab+Z*s*1.908+Y*.057,Vector3(.071,1.248,.162),SLATE)
		var winch:=tail+X*s*1.039
		k.box(winch,Vector3(.101,2.432,3.276),DARK)
	k.tile(tail+Z*1.531,X*1.728,Y*.868,CREAM,K.GAUGE,5.)
	k.tile(cab+Z*1.976-Y*.144,X*2.278,Y*.069,DARK,K.METAL)
	if over:
		var gate:=Vector3(x,2.369,z)
		k.box(gate,Vector3(4.576,.258,4.618),DARK)
		k.box(gate+Y*1.041,Vector3(4.566,.106,4.551),frame)
		for s:float in [-1.,1.]:
			for q:float in [-1.,1.]:
				k.box(gate+X*s*2.219+Z*q*2.217+Y*.578,Vector3(.083,1.067,.092),EDGE)
		var panel:=gate+Z*2.377-Y*1.662
		k.box(panel,Vector3(3.476,1.994,.186),DARK)
		k.tile(panel+Z*.099,X*3.313,Y*1.871,frame,K.PLATE)
		k.print_tag(panel+Z*.116,X*1.421,Y*.498,"24 t",CREAM)
	else:
		# Distant loading work stays over the stacking lanes.
		var hook:=top+X*dir*12.591
		var cargo:=Vector3(hook.x,-2.736,z)
		k.box(hook-Y*.237,Vector3(2.199,.549,2.419),DARK)
		k.box(cargo+Y*1.416,Vector3(6.362,.308,2.254),RUST)
		for s:float in [-1.,1.]:
			for q:float in [-1.,1.]:
				k.pipe(hook+X*s*.86+Z*q,cargo+X*s*2.814+Z*q+Y*1.53,.061,EDGE,K.METAL,3,false)
			var latch:=cargo+X*s*2.871+Y*1.419
			k.box(latch,Vector3(.417,.427,2.633),ORANGE,K.METAL)
			k.tile(latch+Z*1.328,X*.387,Y*.37,ORANGE,K.GAUGE,2.)
		_container(k,cargo,CONTAINERS[int(absf(z))%6])


func _container(k:K,at:Vector3,colour:Color)->void:
	k.box(at,Vector3(6.05,2.48,2.44),colour,K.RIBS)
	if quality==0:return
	for dy:float in [-1.,1.]:
		k.tile(at+Y*dy*1.17+Z*1.231,X*6.1,Y*.143,colour.lightened(.224),K.METAL)
		k.tile(at+X*dy*2.988+Z*1.231,X*.146,Y*2.468,colour.lightened(.188),K.METAL)
	k.print_tag(at+Z*1.242+X*1.877,X*1.878,Y*.341,"KGTU 824391",CREAM)
	if quality>1:
		var side:=-signf(at.x)
		var wall:=at+X*side*3.033
		k.tile(wall,-Z*side*2.253,Y*2.367,colour,K.RIVETED)
		for dy:float in [-1.,1.]:k.tile(wall+Z*.574*dy+X*.018*side,-Z*side*.094,Y*2.348,EDGE,K.METAL)


func _rail(k:K,z:float)->void:
	var floor_at:=Vector3(0.,-8.56,z)
	quarter.shade.block(floor_at-Y*.39,Vector3(154.,.68,6.23))
	for side:float in [-1.,1.]:terminal.depot(k,floor_at,side)
	k.box(floor_at-Y*.39,Vector3(154.,.68,6.23),WALL,K.TRACK)
	for d:float in [-1.,1.]:
		k.box(floor_at+Z*d*2.88,Vector3(154.,.43,.27),DARK)
		k.box(floor_at+Z*d*.85,Vector3(154.,.18,.14),EDGE)
		k.box(floor_at+Y*4.31+Z*d*2.12,Vector3(154.,.051,.051),SLATE)
	for i in range(-3,4):
		var c:=floor_at+X*i*11.
		k.box(c-Y*8.8,Vector3(1.72,17.41,2.34),WALL)
		k.box(c+Y*2.32+Z*2.91,Vector3(.156,4.85,.128),SLATE)
		k.box(c+Y*4.73,Vector3(.12,.126,6.07),SLATE)
		k.box(c+Z*3.126-Y*.14,Vector3(2.86,.137,.124),ORANGE,K.GLOW)
		if quality>0:
			k.box(c-Y*.694,Vector3(2.887,.456,6.327),SLATE)
			k.beam(c+Z*2.817+Y*3.317,c+Z*1.816+Y*4.724,.116,.088,EDGE)
			k.box(c+Z*2.963+Y*3.992,Vector3(.213,.719,.349),DARK)
			k.tile(c+Z*3.147+Y*4.031,X*.166,Y*.212,RED,K.GLOW)
			var warm:=i%2==0
			quarter.beacon(c+Z*3.181-Y*.14,warm,4.96)


func train()->K:
	var k:=K.new()
	for car in 4:
		var c:=X*(car-1.5)*14.73
		k.box(c+Y*1.91,Vector3(14.32,2.92,2.81),Color("a8b3a4"),K.METAL)
		k.box(c+Y*3.49,Vector3(14.08,.24,2.69),DARK)
		k.box(c+Y*3.81,Vector3(7.58,.43,1.87),Color("666667"),K.RIBS)
		for side:float in [-1.,1.]:
			var wall:=c+Z*1.432*side
			k.tile(wall+Y*2.21,X*14.24*side,Y*1.32,ORANGE,K.SCREEN)
			k.tile(wall+Y*1.26,X*14.29*side,Y*.36,RUST,K.PAINT)
			k.box(c+X*4.31*side+Y*.39,Vector3(2.12,.38,2.17),DARK)
			for i:float in [-1.,1.]:
				var door:=wall+Y*1.91+X*4.18*i+Z*.021*side
				k.tile(door,X*side*1.61,Y*2.56,SLATE,K.RIVETED)
				k.tile(door+Z*.013*side+Y*.377,X*side*1.348,Y*.787,ORANGE,K.GLASS)
				k.tile(door+Z*.019*side,X*side*.059,Y*2.423,DARK,K.METAL)
			k.tile(wall+Z*side*.043+Y*.858,X*side*1.899,Y*.333,EDGE,K.PAINT)
			k.print_tag(wall+Z*side*.053+Y*.853,X*side*.86,Y*.277,"HKL",CREAM)
		for i in 3:
			k.tile(c+Y*4.033+X*(i-1)*2.321,X*1.843,-Z*1.549,SLATE,K.INTAKE,15.)
		if car<3:k.box(c+X*7.357+Y*1.781,Vector3(.453,2.779,2.691),DARK,K.RIBS)
		if car in [0,3]:
			var sign_x:=-1. if car==0 else 1.
			var end:=c+X*7.201*sign_x
			k.tile(end+Y*2.319,-Z*2.596*sign_x,Y*1.538,DARK,K.PLATE)
			k.tile(end+Y*2.429+X*.017*sign_x,-Z*2.378*sign_x,Y*1.03,Color("7f998d"),K.GLASS)
			k.box(end+Y*1.535,Vector3(.179,.139,2.836),RUST)
			k.box(end+Y*.624,Vector3(.261,.41,2.731),DARK)
			k.tile(end+Y*.709+X*.149*sign_x,-Z*1.924*sign_x,Y*.237,ORANGE,K.GAUGE,5.)
	if quality>0:
		for sign_z:float in [-1.,1.]:
			k.box(X*29.29+Y*1.16+Z*.919*sign_z,Vector3(.214,.428,.39),LIT,K.GLOW)
			k.box(-X*29.29+Y*1.16+Z*.919*sign_z,Vector3(.214,.428,.39),K.RED,K.GLOW)
	return k

func horizon()->K:
	var k:=K.new()
	k.shore=true
	rng.seed=71213
	k.tile(Vector3(0.,BOTTOM-.15,-148.),X*780.,-Z*1042.,DARK,K.WATER)
	k.tile(Vector3(0.,BOTTOM,-141.),X*157.,-Z*398.,Color("202927"),K.ROAD)
	for side:float in [-1.,1.]:
		k.tile(Vector3(side*157.,BOTTOM,-148.),X*157.,-Z*623.,DARK,K.DECK)
	k.tile(Vector3(.0,BOTTOM,-501.),X*157.,-Z*83.,DARK,K.DECK)
	for i in range(-5,19):
		for side:float in [-1.,1.]:
			var d:=_rng(82.,145.)
			var q:=Vector3(d*side,_rng(8.,64.),-i*22.4+_rng(-6.,6.))
			_tower(k,q,_rng(12.,26.),_rng(13.,21.),YARD[(i+10)%5],100+i*2+int(side),false)
	for j in range(-3,4):
		var at:=Vector3(j*21.31,_rng(7.,27.),46.+_rng(-3.,3.))
		_tower(k,at,_rng(14.,20.),_rng(11.,14.),WALL,j+35,false)
	for j in range(-7,8):
		var downtown:=Vector3(j*24.32+_rng(-3.,3.),_rng(9.,49.)+18.*sin(j*1.64),-488.+_rng(-14.,14.))
		_tower(k,downtown,_rng(14.,22.),_rng(11.,18.),YARD[(j+10)%5],j+51,false)
		if j%3:continue
		var terrace:=downtown+X*8.4-Z*31.24+Y*36.
		_tower(k,terrace,25.,19.,CREAM,j+72,false)
	terminal.bridge(k)
	terminal.north(k)
	terminal.pumps(k)
	for z in RAIL_Z:_rail(k,z)
	for sign_x:float in [-1.,1.]:
		var road:=Vector3(sign_x*18.5,BOTTOM+.09,-151.)
		k.tile(road,X*.132,-Z*345.,ORANGE,K.PAINT)
		for i in 58:
			k.tile(road+Z*((i-29)*5.8)+X*sign_x*2.44,X*.172,-Z*2.87,CREAM,K.PAINT)
	return k

func frontage(group:int)->K:
	var k:=K.new()
	k.shore=true
	rng.seed=12375+group*887
	var z:float=-float(group)*39.
	for side:float in [-1.,1.]:
		for i in 2:
			var bay:=group*2+i
			# Per-bay seed keeps silhouettes stable if another bay changes.
			rng.seed=12375+bay*887+int(side)*113
			var z0:=z+_rng(-.64,.64)-float(i)*19.
			var near_rail:=absf(z0+71.69)<11. or absf(z0+176.59)<11.
			var id:=group*2+i+9
			var yard:bool=(group%3==0 and side==1.) or (group%3==1 and side==-1.)
			if bay in [2,11] and side==(1. if bay==2 else -1.):
				_gantry(k,side,z0)
			elif (side<0. and bay in [2,13]) or (side>0. and bay==7):
				terminal.silos(k,side,z0)
			elif yard and not near_rail:
				for j in 3:
					var x:float=side*(26.+j*6.33)
					var n:=rng.randi_range(4,9)
					for floor_no in n:
						var p:=Vector3(x,BOTTOM+1.26+floor_no*2.52,z0+2.88*side)
						_container(k,p,CONTAINERS[rng.randi_range(0,5)])
				if bay%2:
					_crane(k,side*43.,z0-1.84,_rng(8.,15.),-side,false)
			elif not near_rail:
				var w:=_rng(12.,22.)
				var q:=Vector3((_rng(23.9,27.)+w*.5)*side,_rng(1.,18.),z0)
				if bay in [10,12] and side>0.:q.y=4.2
				var tall:=_rng(.7,3.3)
				_tower(k,q,w,15.44,YARD[id%5],id,true)
				var facade:=q+Z*7.95-X*side*w*.17-Y*(tall+1.927)
				k.box(facade,Vector3(7.26,1.9,.27),DARK)
				if id%3:
					k.tile(facade+Z*.146,X*6.98,Y*1.66,WALL,K.INTAKE,12.)
				else:
					k.tile(facade+Z*.146,X*6.98,Y*1.66,Color("383a35"),K.PLATE)
					k.tile(facade+Z*.164-Y*.733,X*6.98,Y*.074,CREAM,K.PAINT)
					var title:String=TEXT[(id+group*2+(3 if side>0. else 0))%TEXT.size()]
					if quality==0 and OS.has_feature("web"):
						k.print_tag(facade+Z*.181,X*1.42,Y*.907,title,Color("9e9c91"))
					else:
						placards.append([facade+Z*.193,title,Color("9e9c91"),.8,0.])
			if not near_rail:
				var fog_pos:=Vector3(_rng(57.,66.)*side,_rng(9.,35.),z0)
				_tower(k,fog_pos,_rng(10.,17.),_rng(13.,19.),SLATE,id,false)
			quarter.yard_lights(k,group*2+i,side)
	if group in [0,3,7]:
		var base:=Vector3(19.53 if group%2 else -19.35,BOTTOM,z-22.)
		quarter.chimney(k,base,33.84 if group==0 else 38.21 if group==7 else 34.02)
	quarter.docked(k,group)
	if quality>0 and group in [0,1,2,3,4,5,6,7]:
		quarter.truck(k,1. if group%2 else -1.,z-9.13)
	if group==2:_crane(k,-20.2,-106.9,10.58,1.,true)
	if group==5:_crane(k,19.4,-193.1,11.28,-1.,true)
	return k

# A twin-leg ship-to-shore crane, seen in profile from the start and the
# loading line. The nearest suspended container stays outside the roofs.
func _gantry(k:K,side:float,z:float)->void:
	var out:=-X*side
	var top:=Vector3(32.4*side,7.88,z)
	var tip:=top+out*21.1
	var heel:=top-out*13.4
	var cab:=top+out*7.58-Y*1.615
	var truck:=top+out*13.16
	var cargo:=truck-Y*8.128
	quarter.shade.block((tip+heel)*.5,Vector3(34.5,1.34,3.34))
	quarter.shade.block(cargo,Vector3(6.,2.48,2.44))
	for n:float in [-1.,1.]:
		var rail:=Z*1.414*n
		var p:=top+rail
		k.beam(heel+rail,tip+rail,.382,1.337,RUST)
		k.beam(heel+rail-Y*.736,tip+rail-Y*.736,.529,.133,CREAM)
		k.beam(p+out*2.91,p+out*1.37+Y*13.382,.741,.852,RUST)
		k.beam(p-out*7.86,p+out*1.37+Y*13.382,.479,.613,RUST)
		var apex:=p+out*1.37+Y*13.382
		for offset:float in [-13.,13.,20.8]:
			k.pipe(apex,p+out*offset+Y*.438,.114,DARK,K.METAL,4,false)
		k.box(apex,Vector3(.394,.476,.424),K.RED,K.HAZARD)
		for j:float in [-1.,1.]:
			var toe:=Vector3(top.x+11.*j,BOTTOM+.593,z+n*3.569)
			var up:=p+X*8.01*j
			k.beam(toe,up,1.467,1.169,RUST)
			k.beam(toe+Y*16.67-X*1.55*j,up-X*9.13*j,.814,.963,RUST)
			k.box(toe,Vector3(5.66,1.248,2.261),SLATE)
			k.pipe(truck+X*1.29*j+rail-Y*.71,cargo+Y*1.406+X*2.83*j+Z*.995*n,.049,DARK,K.METAL,3,false)
		k.box(truck+X*n*1.521-Y*.791,Vector3(.619,.681,4.38),SLATE)
		k.box(cargo+X*n*2.788+Y*1.481,Vector3(.408,.458,2.636),ORANGE)
		k.lamp(cab+X*1.11*n+Z*2.242-Y*.856,.538,LIT)
		k.tile(cab+X*n*1.41,-Z*n*4.231,Y*1.334,Color("c5b797"),K.GLASS)
	k.box((heel+tip)*.5,Vector3(34.47,.628,2.63),DARK)
	k.box(heel+Y*.794,Vector3(5.612,3.446,4.771),SLATE,K.RIBS)
	k.box(cab,Vector3(2.789,2.684,4.417),RUST)
	k.tile(cab+Z*2.233,X*2.684,Y*1.346,ORANGE,K.GLASS)
	k.box(cab+Z*2.288,Vector3(.089,1.523,.121),SLATE)
	k.box(cargo+Y*1.433,Vector3(5.683,.337,1.969),RUST)
	_container(k,cargo,Color("9c4837") if side>0. else Color("758e7e"))
	k.tile(tip+Z*1.612-out*2.24,X*4.41,Y*1.286,CREAM,K.GAUGE,5.)
	if quality==0:return
	for i in 8:
		var cap:=heel.lerp(tip,(i+.5)/8.)+Z*1.62
		k.box(cap+Y*1.142,Vector3(.073,1.041,.076),CREAM)
		k.box(cap-Y*.694,Vector3(1.186,.169,.264),ORANGE,K.GLOW)
		if i%2:quarter.beacon(cap-Y*.771+Z*.141,true,5.)
	k.box((heel+tip)*.5+Y*1.593+Z*1.62,Vector3(34.5,.062,.081),CREAM)
