## A second face of the port, surveyed from above. No floating location
## billboards. Traffic paint bends with the road all the way to the quays.
extends "res://front/motor_fabric.gd"
const SALT:="e4dcc6"
const DARK:="1d292a"
const STONE:="888b85"
const ROAD:="465054"
const EDGE:="b7b2a5"
const BUOY:="c4563b"
const SKIN:="527e74"
const TILE:="608693"
const FILM:=60
const CRANES:="c97b47"
const LIME:="d9b063"
const SURVEY:=[-86.,-41.,4.,49.,94.,139.,184.,229.,274.,319.,364.,409.]
const PAINT:=["814534","74543f","2f5d61","bb8a50","315467","847d62","893f34","284c51"]
const FUELS:=["cac5b4","bebead","7b908e","929ea2"]
var rich:=false

func _road(g,d:float,end:float)->void:
	while d<end-.05:
		var next:=minf(d+2.5,end)
		var a:Vector3=g.point(g.lane(d),0.)
		var b:Vector3=g.point(g.lane(next),0.)
		var p:Vector3=(a+b)*.5
		var w:=a.distance_to(b)
		var angle:=atan2(a.x-b.x,a.z-b.z)
		push(p,angle)
		var bridge_now:=d>=130. and d<165.
		var main:=ROAD if not bridge_now else "596264"
		box(-Y*.213,Vector3(15.74,.421,w+.96),main,FILM)
		for side:float in SIDES:
			for j in 2:
				box(Vector3(side*(6.17+j*.269),.008,.0),Vector3(.104,.014,w+.028),SALT)
			if not bridge_now and fposmod(d,27.)>7. or bridge_now:
				box(X*side*7.35+Y*.225,Vector3(.42,.75,w+.31),EDGE,F.CAST)
				box(X*side*7.35+Y*.612,Vector3(.43,.03,w+.01),INK if int(d/2.5)%2 else LIME)
			if fposmod(d,20.)<1.:
				if not bridge_now:
					box(Vector3(side*8.4,.09,.0),Vector3(.79,.81,.79),INK,F.CAST)
					tube(X*(side*8.4),Vector3(side*8.4,5.7,.0),.084,ZINC,6)
					beam(Vector3(side*8.4,5.7,.0),Vector3(side*7.,6.2,.0),.078,.11,ZINC)
					box(Vector3(side*6.94,6.18,.0),Vector3(.92,.165,.36),CREAM,F.LIT)
				else:
					box(Vector3(side*8.,-.86,.0),Vector3(.95,1.89,.92),GRAY,F.CAST)
		if fposmod(d,5.)<.4:box(Y*.015,Vector3(.146,.022,w*.97),SALT)
		if fposmod(d,30.)<1.:
			_arrow(Vector3(-3.05,.016,.0),.0)
			_arrow(Vector3(3.05,.016,.0),PI)
		box(X*1.23+Y*.006,Vector3(.34,.013,w+.07),"343f45",FILM)
		box(-X*1.23+Y*.006,Vector3(.34,.013,w+.07),"343f45",FILM)
		pop()
		d=next

func _arrow(at:Vector3,rotation:float)->void:
	push(at,rotation)
	box(Z*.3,Vector3(.163,.017,1.79),SALT)
	for side in SIDES:beam(-Z*.84,Vector3(side*.59,.0,-.144),.16,.02,SALT)
	pop()

func _boxes(p:Vector3,n:int,m:int,high:int)->void:
	for i in n:
		for j in m:
			var base:=p+Vector3(i*2.9,.0,j*6.74)
			var levels:=rng.randi_range(1,high)
			for r in levels:
				var col:String=PAINT[rng.randi_range(0,7)]
				var top:=base+Y*(r*2.61)
				box(top+Y*1.29,Vector3(2.57,2.59,6.29),col,F.RIB,.078)
				for side:float in SIDES:
					box(top+Vector3(side*1.27,1.31,3.148),Vector3(.096,2.52,.072),DARK)
				if r==levels-1:
					for side:float in SIDES:
						box(top+Vector3(side*1.237,2.62,.0),Vector3(.084,.124,6.31),DARK)
					box(top+Vector3(.71,2.62,2.27),Vector3(.67,.04,.91),SALT)
					if rich:
						for idx in 9:
							box(top+Vector3(.0,2.6,idx*.566-2.28),Vector3(2.32,.044,.056),Color(col).lightened(.093))

func _shed(at:Vector3,w:float,d:float,h:float,color:String)->void:
	push(at)
	box(Y*h*.5,Vector3(w,h,d),STONE,F.CAST)
	box(Y*h,Vector3(w+.66,.36,d+.63),color,F.RIB)
	for i in floori(w/2.8):
		box(Vector3(-w*.5+i*2.8+.96,h+.25,.0),Vector3(.187,.21,d+.38),Color(color).lightened(.18))
	for j in floori(d/7.):
		for i in 2:
			var p:=Vector3((i-.5)*w*.56,h+.49,j*7.-d*.5+3.8)
			box(p,Vector3(2.46,.62,3.72),DARK,F.GRILLE)
			box(p+Y*.34,Vector3(2.32,.037,3.59),ZINC)
			for u in [-.86,.86]:
				cylinder(p+Vector3(.0,.363,u),.682,.08,CHAR,10)
	for s:float in SIDES:
		for j in floori(w/3.):
			var p:=Vector3(-w*.5+1.86+3.*j,h*.64,s*d*.5)
			box(p,Vector3(2.15,1.45,.21),INK,F.GLASS)
			box(p+Y*.67,Vector3(2.48,.09,.51),SALT)
			box(p+Y*.06,Vector3(.109,1.23,.277),ZINC)
		box(Vector3(s*w*.49,h-.83,.0),Vector3(.47,.61,d+.14),BUOY)
	pop()

# Port detail is cold to the thermal camera. Use the same geometry in
# both channels; no point targets at the edges of the display.
func _parked(at:Vector3,yaw:float,tint:String,utility:bool)->void:
	push(at,yaw)
	box(Y*.47,Vector3(1.84,.72,4.23),tint,F.ENAMEL,.114)
	box(Y*.78,Vector3(1.77,.23,4.08),tint)
	box(Vector3(.0,1.11,.16),Vector3(1.73,.69,2.42),INK,F.GLASS,.11)
	box(Vector3(.0,1.53,.21),Vector3(1.66,.18,1.85),tint,F.ENAMEL,.065)
	if utility:
		box(Vector3(.0,1.13,.863),Vector3(1.78,.86,2.57),tint,F.ENAMEL)
		box(Vector3(.0,1.62,1.117),Vector3(1.52,.08,.123),ZINC)
		box(Vector3(.0,1.63,.17),Vector3(1.52,.08,.123),ZINC)
	for s in SIDES:
		box(Vector3(s*.71,.89,-1.929),Vector3(.32,.107,.16),SALT)
		box(Vector3(s*.67,.858,2.071),Vector3(.38,.175,.114),BUOY)
		for z in [-1.26,1.32]:
			box(Vector3(s*.89,.32,z),Vector3(.187,.55,.66),TIRE)
	pop()

func _work(at:Vector3,right:float)->void:
	push(at)
	# Edge of the repair pit. Loose tyres and a raised tow bar.
	box(Y*.124,Vector3(2.5,.266,4.69),"555856",F.CAST)
	box(Y*.18,Vector3(1.761,.197,3.92),INK)
	box(Y*.533-Z*1.47,Vector3(2.27,.87,1.67),LIME)
	box(Y*1.31-Z*1.36,Vector3(2.12,1.23,1.19),INK,F.GLASS)
	box(Y*1.94-Z*1.41,Vector3(2.19,.125,1.44),LIME)
	for s in SIDES:
		beam(Vector3(s*.91,.53,.21),Vector3(s*.48,1.67,.85),.187,.151,LIME)
		beam(Vector3(s*.48,1.67,.85),Vector3(s*.43,1.85,3.6),.113,.12,LIME)
		for z in [-1.45,1.23]:
			box(Vector3(1.18*s,.44,z),Vector3(.35,.85,.9),TIRE)
	for i in 6:
		var corner:=Vector3(1.96*right,.048,-2.7+i*1.21)
		box(corner,Vector3(.46,.074,.46),TIRE)
		tube(corner,corner+Y*.61,.145,BUOY,6,F.ENAMEL,true,.036)
		cylinder(corner+Y*.35,.093,.114,CREAM,6)
	pop()

func _apron(n:int,d:float)->void:
	for s in SIDES:
		var parking_x:float=40.5*s
		for i in 6:
			var z:=-d-8.45+i*3.1
			var paint:int=(n*7+i*5+(9 if s<0. else 0))%17
			if paint%4==1 or paint%5==0:continue
			var shade0:String=["878581","4c635e","735c56","646064","978768","394454"][paint%6]
			_parked(Vector3(parking_x,-.052,z),PI*.5*s+(.04 if i==3 else .0),shade0,paint%2==0)
		# Worn markings and a guard island. Stay clear of every ambush,
		# including the path followed by vehicles cutting the corner.
		for i in 4:
			var at:=Vector3(s*34.13,-.068,-d+(i-1.5)*9.)
			box(at,Vector3(.138,.037,6.7),SALT)
		if (n+int(s))%3==1:
			_work(Vector3(s*38.,.0,-d-16.2),s)
		else:
			var rack:=Vector3(38.04*s,-.087,-d-16.61)
			box(rack+Y*.101,Vector3(3.76,.202,6.22),STONE,F.CAST)
			box(rack+Y*1.51,Vector3(3.45,2.84,5.62),"667577",F.RIB)
			box(rack+Y*3.02,Vector3(3.66,.259,5.8),SALT)
			box(rack+Y*3.28,Vector3(1.58,.34,1.36),DARK)
			cylinder(rack+Y*3.47,.44,.07,ZINC,9)
		if not rich:continue
		for j in 3:
			var service:=Vector3(36.47*s,-.035,-d+11.+1.927*j)
			cylinder(service,.463,.033,CHAR,9)
			ring(service+Y*.027,.379,.405,ZINC,9)
			for x in [-.2,.0,.2]:
				box(service+Vector3(x,.026,.0),Vector3(.046,.048,.558),STONE)
		if n%2==0:
			# Bent tire tracks beyond the fork, from a lorry cutting in.
			for dx in [-.93,.93]:
				for i in 8:
					var p:=Vector3(25.6*s,-.055,-d+16.)
					var r:float=8.44+dx
					var a:=i*.193
					beam(p+Vector3(s*sin(a),0.,cos(a))*r,p+Vector3(s*sin(a+.193),0.,cos(a+.193))*r,.247,.016,"5c5f60")

func _yards(n:int,d:float)->void:
	var left:=n%2==0
	var p:=-1. if left else 1.
	var tint:String=[TILE,SKIN,"8f674a","7c8379"][n%4]
	box(Vector3(.0,-1.24,-d),Vector3(156.,2.284,45.),"747772",F.CAST)
	for j in 5:
		var x:=(j-2.07)*27.
		box(Vector3(x,-.09,-d),Vector3(.061,.018,44.9),CHAR)
	for j in 9:
		var x:=j*6.71-29.
		for side in SIDES:
			box(Vector3(x,-.079,-d+12.6*side),Vector3(6.32,.016,.16),"ac9b69")
	for side in SIDES:
		var c:float=side*40.5+5.
		for i in 7:
			box(Vector3(c-5.,-.077,-d+3.1*i-10.),Vector3(5.05,.041,.12),CREAM)
		for i in 11:
			box(Vector3(side*43.,-.08,-d+4.*i-20.),Vector3(.26,.052,2.7),LIME)
		if side*p>0. and n%3==1:
			for j in [-1.,1.]:
				var origin:=Vector3(side*54.,-.07,-d+j*9.45)
				cylinder(origin+Y*3.57,7.72,7.14,FUELS[n%4],20)
				cylinder(origin+Y*7.21,7.1,.22,ZINC,24)
				ring(origin+Y*7.34,6.73,7.46,BUOY,24)
				tube(origin+Y*7.2,origin+Y*8.73,.544,INK,10)
				for i in 12:
					var x:=origin+Vector3(7.*cos(i*TAU/12.),.0,7.*sin(i*TAU/12.))
					beam(x+Y*7.12,x+Y*8.33,.066,.066,GRAY)
				ring(origin+Y*8.34,6.92,7.08,GRAY,18)
			for outlet in [-2.,0.,2.]:
				var pipe:=Vector3(side*65.,.0,-d+outlet)
				tube(pipe-Y*.1,pipe+Y*3.,.339,DARK,8)
				tube(pipe+Y*3.,pipe+Y*3.-X*side*12.,.33,SKIN,8)
		elif side*p<0. and n%3!=2:
			_shed(Vector3(side*57.,-.086,-d+5.),22.,27.8,7.5+n%3,tint)
			_boxes(Vector3(side*59.-2.,.0,-d-17.),3,1,2)
		else:
			_boxes(Vector3(side*55.-8.,-.071,-d-14.),4,5,2)
		for j in 9:
			box(Vector3(side*77.7,.36,-d+5.*j-20.),Vector3(.56,.926,4.9),CREAM if j%3==0 else INK)
	for i in 12:
		var r:float=rng.randf_range(-28.,28.)
		var p0:=Vector3(r,-.045,-d+rng.randf_range(-20.,20.))
		if absf(r)>9.:
			cylinder(p0,rng.randf_range(.26,1.3),.02,"52585b",8)
	_apron(n,d)
	if n%2==1:
		_crane(Vector3(69.,0.,-d+4.),PI if left else .0)

func _crane(at:Vector3,yaw:float)->void:
	push(at,yaw)
	for s:float in SIDES:
		for e:float in SIDES:
			var foot:=Vector3(s*4.,0.,e*6.)
			var top:=Vector3(s*2.,12.,e*5.)
			box(foot+Y*.46,Vector3(1.2,1.43,3.),DARK)
			beam(foot,top,.68,.74,CRANES)
			beam(foot+Y*2.1,Vector3(-s*2.,11.,e*5.),.31,.38,CRANES)
			box(top,Vector3(1.61,.86,1.69),CRANES)
	box(Y*12.,Vector3(5.68,1.08,12.18),CRANES)
	box(Y*13.,Vector3(4.84,1.53,5.86),DARK)
	for z:float in [-1.41,1.41]:
		for y in [14.,16.6]:
			box(Vector3(11.,y,z),Vector3(39.,.34,.32),CRANES)
		for i in 14:
			var lower:=Vector3(-8.+i*2.77,14.,z)
			beam(lower,lower+Vector3(.0,2.6,.0),.27,.26,CRANES)
			beam(lower,lower+Vector3(2.7,2.6,.0),.27,.26,CRANES)
		beam(Vector3(-6.,14.,z),Vector3(3.,24.,z),.64,.61,CRANES)
		beam(Vector3(3.,24.,z),Vector3(22.,16.6,z),.16,.13,CHAR)
	box(Vector3(20.,13.44,.0),Vector3(4.7,.73,3.87),GUARD_COLOR)
	tube(Vector3(20.,13.2,.0),Vector3(20.,5.,.0),.098,INK,6)
	box(Vector3(20.,4.35,.0),Vector3(1.06,1.42,5.83),LIME)
	pop()
const GUARD_COLOR:="e9d2a1"

func water()->ArrayMesh:
	box(Vector3(.0,-2.56,-181.),Vector3(592.,.11,780.),"426669",F.SEA)
	return mesh()

func landscape(g,n:int,detail:bool)->ArrayMesh:
	rich=detail
	rng.seed=20941+n*13
	var d:float=SURVEY[n]
	if n==5:
		# A separate high bridge across the tug channel.
		for side:float in SIDES:
			var z:=-113. if side<0. else -165.
			var span:=9. if side<0. else 9.5
			box(Vector3(.0,-1.29,z),Vector3(156.,2.363,span),"717670",F.CAST)
		# The east inspection spur and the west gun platform stand on
		# their own piles. Neither is an extension of the traffic lane.
		for xz:Vector2 in [Vector2(20.,118.),Vector2(-23.,144.)]:
			var center:Vector3=g.point(g.lane(xz.y,xz.x),-.09)
			var sign_x:=signf(xz.x)
			var anchor:=center-X*sign_x*7.
			box(anchor-Y*.68,Vector3(25.,1.36,12.45),STONE,F.CAST)
			for x in [-10.,-2.,9.]:
				for z in [-4.,4.]:
					cylinder(anchor+Vector3(x,-2.,z),.91,4.,ZINC,8,F.CAST)
			for z in [-5.9,5.9]:
				box(anchor+Z*z+Y*.32,Vector3(24.,.74,.43),LIME)
		for span in [122.,138.,155.]:
			var pivot:Vector3=g.point(g.lane(span),.0)
			push(pivot,g.facing(span))
			for s:float in SIDES:
				var pin:=X*8.39*s
				box(pin+Y*2.5,Vector3(1.55,10.,1.96),ZINC,F.CAST)
				box(pin+Y*7.65,Vector3(1.69,.67,2.21),BUOY)
				beam(pin+Y*6.6,X*s*7.+Z*8.,.167,.21,GRAY)
				beam(pin+Y*6.6,X*s*7.-Z*8.,.167,.21,GRAY)
				cylinder(pin+Y*8.12,.23,.35,"ff5d39",8,F.LIT)
			box(-Y*.34,Vector3(18.,.64,5.),DARK,F.STEEL)
			pop()
		for x in [-67.,34.,56.]:
			var hull_at:=Vector3(x,-2.43,-136.)
			push(hull_at,PI*.5)
			hull([[-.1,1.6,-7.,6.,.84],[1.2,2.1,-7.3,6.74,1.01]],INK)
			box(Vector3(.0,1.8,.0),Vector3(3.17,1.42,5.91),SALT)
			box(Vector3(.0,2.2,-.9),Vector3(3.27,.74,3.26),TILE,F.GLASS)
			box(Vector3(.0,2.76,-.9),Vector3(3.39,.17,3.38),CREAM)
			tube(Y*2.73,Y*5.24,.072,GRAY,7)
			box(Y*4.81,Vector3(2.12,.11,.142),SALT)
			for side:float in SIDES:
				for i in 4:
					var p:=Vector3(side*1.92,1.43,-4.57+3.*i)
					cylinder(p,.49,.46,TIRE,10)
					ring(p+Y*.26,.29,.45,BUOY,10)
				box(Vector3(side*1.48,1.31,4.7),Vector3(.622,.348,2.81),LIME)
			pop()
	else:_yards(n,d)
	_road(g,d-22.5,d+22.5)
	return mesh()

func rescue(index:int)->ArrayMesh:
	var van=preload("res://front/motor_coach.gd").new()
	if index==1:
		van.number=12
		van.shell="0a695f"
		van.belt=SALT
		van.ink=SKIN
	van.air_sheet=index==0
	van.parked(self,false)
	# Lifted corner of the sheet. A three-strip binding keeps it legible
	# against the white paint even before the operator zooms in.
	if index==0:
		box(Vector3(0.,2.97,.571),Vector3(2.23,.091,2.46),"293938")
		for j in 10:
			var a:=-1.08+j*.219
			var b:=a+.221
			var y0:=3.12+sin(float(j)*2.14)*.064
			var y1:=3.12+sin(float(j+1)*2.14)*.064
			panel(Vector3(a,y0,-.68),Vector3(a,y0+.041,2.422),Vector3(b,y1+.041,2.422),Vector3(b,y1,-.68),"f2e9d8",71)
			panel(Vector3(a,y0+.041,2.422),Vector3(a*1.012,y0-.123,2.524),Vector3(b*1.012,y1-.123,2.524),Vector3(b,y1+.041,2.422),"d1c4b1",71)
		orient(Vector3(.0,3.27,.83),Basis(X,-PI*.5))
		call_sign(O,1.19,DARK,7)
		pop()
		for s in SIDES:
			box(Vector3(1.092*s,3.152,1.1),Vector3(.052,.077,1.26),BUOY)
	for s:float in SIDES:
		box(Vector3(s*.845,2.06,-2.16),Vector3(.394,.22,.65),LENS,72)
		box(Vector3(s*.66,2.653,-1.64),Vector3(.49,.22,.269),"9afcff",70)
	return mesh()

func _wheels()->void:
	for s:float in SIDES:
		for z:float in [-1.51,1.51]:
			tube(Vector3(s*.762,.394,z),Vector3(s*1.13,.394,z),.47,TIRE,10)
			tube(Vector3(s*1.08,.394,z),Vector3(s*1.14,.394,z),.29,ZINC,9)

func vehicle(kind:int)->ArrayMesh:
	if kind==1:
		cylinder(Y*.67,2.39,1.23,STONE,10,F.CAST)
		ring(Y*1.33,1.658,2.28,DARK,12)
		for j in 8:
			push(O,TAU*j/8.)
			box(Vector3(1.13,1.355,.0),Vector3(.25,.03,.25),AMBER)
			pop()
	else:
		hull([[.34,.86,-2.23,2.07,.21],[1.16,1.,-2.45,2.29,.23]],"6d4933")
		_wheels()
		box(Vector3(.0,1.45,-.6),Vector3(1.86,.78,2.03),DARK,F.GLASS)
		box(Vector3(.0,1.96,-.27),Vector3(1.94,.38,1.62),"a8754d")
		for s:float in SIDES:
			box(Vector3(s*.91,1.38,.0),Vector3(.15,.49,4.21),BUOY)
			box(Vector3(s*.74,.88,-2.41),Vector3(.26,.19,.18),LENS,F.LIT)
			box(Vector3(s*.74,.78,2.294),Vector3(.22,.14,.11),BUOY,F.LIT)
		if kind==2:
			box(Vector3(.0,1.82,1.162),Vector3(1.89,1.61,2.25),DARK)
			for j in 7:box(Vector3(.0,2.61,.291+j*.248),Vector3(1.7,.049,.113),GRAY)
			tube(Vector3(.0,1.65,1.52),Vector3(.0,4.06,1.52),.104,ZINC,7)
	return mesh()

func armament(kind:int)->ArrayMesh:
	if kind==2:
		var at:=Y*2.56
		orient(at,Basis(X,.65))
		cylinder(O,1.764,.213,INK,16)
		cylinder(Y*.125,1.653,.07,SALT,16)
		beam(Y,Vector3(.0,.071,1.51),.104,.101,ZINC)
		beam(Y,Vector3(.0,.071,-1.51),.104,.101,ZINC)
		beam(Y,Vector3(1.52,.071,.0),.104,.101,ZINC)
		cylinder(Y, .25,.26,BUOY,9)
		pop()
	elif kind==1:
		box(Y*.35,Vector3(2.71,.81,2.82),CHAR)
		cylinder(Y*.82,1.09,.28,"b6865d",10)
		for side:float in SIDES:
			box(Vector3(.77*side,.54,-.1),Vector3(1.17,1.14,3.3),DARK)
			for z in [-1.12,.0,1.12]:
				box(Vector3(.77*side,1.15,z),Vector3(1.21,.091,.154),BUOY)
			for x in [-.22,.22]:
				tube(Vector3(.77*side+x,.46,-1.69),Vector3(.77*side+x,.46,-1.77),.195,INK,7)
	else:
		cylinder(O,.79,.59,ZINC,9)
		box(Y*.48,Vector3(1.16,.54,1.28),DARK)
		tube(Y*.46,Y*.46-Z*2.5,.113,INK,9)
		tube(Y*.46-Z*2.43,Y*.46-Z*2.83,.158,GRAY,9)
		box(Vector3(.0,.77,.17),Vector3(.69,.12,.43),BUOY,F.LIT)
	return mesh()
