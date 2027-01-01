## A second face of the port, surveyed from above. No floating location
## billboards. Traffic paint bends with the road all the way to the quays.
extends "res://front/motor_fabric.gd"
const SALT:="e4dcc6"
const DARK:="1d292a"
const LIP_COLOR:="a5a396"
const STONE:="888b85"
const ROAD:="465054"
const EDGE:="b7b2a5"
const BUOY:="c4563b"
const SKIN:="527e74"
const TILE:="608693"
const FILM:=60
const SLAB:=61
const CRANES:="c97b47"
const LIME:="d9b063"
const SURVEY:=[-86.,-41.,4.,49.,94.,139.,184.,229.,274.,319.,364.,409.,-131.,-176.,-221.,-266.,-311.,-356.,-401.,-446.,-491.]
const SLIP:=Vector3(-44.24,-.111,-388.42)
const FERRY=preload("res://front/whitecap_ferry.gd")
const WHARF_MIN:=-33.
const WHARF_START:=341.5
const WATERLINE:=-2.507
const PAINT:=["814534","74543f","2f5d61","bb8a50","315467","847d62","893f34","284c51"]
const FUELS:=["cac5b4","bebead","7b908e","929ea2"]
var rich:=false

func _edge(g,d:float,x:float,y:=.0)->Vector3:
	return g.point(g.lane(d),y)+X.rotated(Y,g.facing(d))*x

func _road(g,d:float,end:float)->void:
	# Shared endpoints across bends and across batches. There are no
	# overlapping ribbons fighting for depth, even at a low viewing angle.
	while d<end-.05:
		var next:=minf(d+2.5,end)
		var a:=_edge(g,d,-7.87)
		var b:=_edge(g,d,7.87)
		var c:=_edge(g,next,7.87)
		var e:=_edge(g,next,-7.87)
		var water:=(d>=116.5 and d<161.5) or (d>=-288.5 and d< -108.5)
		var concrete:=ROAD if not water else "596264"
		quad(a,b,c,e,Y,shade(concrete,FILM))
		layer.uv[-4]=Vector2(-7.87,d)
		layer.uv[-3]=Vector2(7.87,d)
		layer.uv[-2]=Vector2(7.87,next)
		layer.uv[-1]=Vector2(-7.87,next)
		if water:panel(a-Y*.52,e-Y*.52,c-Y*.52,b-Y*.52,CHAR)
		for side:float in SIDES:
			var low:=_edge(g,d,side*7.87)
			var high:=_edge(g,next,side*7.87)
			panel(low,low-Y*.52,high-Y*.52,high,CHAR,F.CAST)
			if fposmod(d+2.,27.)>7. or water:
				var p0:=_edge(g,d,side*7.35)
				var p1:=_edge(g,next,side*7.35)
				beam(p0+Y*.225,p1+Y*.225,.42,.75,EDGE,F.CAST)
				beam(p0+Y*.618,p1+Y*.618,.436,.036,INK if int(d/2.5)%2 else LIME)
				if water:
					beam(p0+Y*.64,p0+Y*1.09,.082,.084,GRAY)
					beam(p0+Y*1.04,p1+Y*1.04,.092,.079,LIME)
			if fposmod(d+1.,20.)<2.5:
				var pole:=_edge(g,d,side*8.4)
				if not water:
					box(pole+Y*.09,Vector3(.79,.81,.79),INK,F.CAST)
					tube(pole,pole+Y*5.7,.084,ZINC,6)
					beam(pole+Y*5.7,pole-X*side*1.4+Y*6.2,.078,.11,ZINC)
					box(pole-X*side*1.46+Y*6.18,Vector3(.92,.165,.36),CREAM,F.LIT)
				else:box(pole-Y*.86,Vector3(.95,1.89,.92),GRAY,F.CAST)
		if fposmod(d+1.,30.)<2.5:
			push(g.point(g.lane(d),.032),g.facing(d))
			_arrow(-X*3.05,.0)
			_arrow(X*3.05,PI)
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
	if rich:
		box(Vector3(.0,.591,-2.137),Vector3(1.281,.25,.109),CHAR,F.GRILLE)
		for s in SIDES:
			for z in [-.857,.179,1.21]:
				box(Vector3(s*.88,1.175,z),Vector3(.094,.634,.109),tint)
			box(Vector3(s*.99,1.13,-.951),Vector3(.26,.152,.214),DARK)
			box(Vector3(s*.877,1.408,-.244),Vector3(.11,.07,1.617),tint)
			box(Vector3(s*.746,.824,2.1),Vector3(.222,.139,.117),BUOY)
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
		if s<.0 and n>=10:continue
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
			orient(service+Y*.027,Basis(X,-PI*.5))
			ring(O,.379,.405,ZINC,9)
			pop()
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
	# The terminal pier is narrower. Its western shore has a full-depth
	# slip for the same evacuation ferry visible in the ground operation.
	var west:=WHARF_MIN if n>=10 else -78.
	box(Vector3((west+78.)*.5,-1.24,-d),Vector3(78.-west,2.284,45.),"747772",SLAB)
	for j in 5:
		var x:=(j-2.07)*27.
		if x<west:continue
		box(Vector3(x,-.09,-d),Vector3(.061,.018,44.9),CHAR)
	for j in 9:
		var x:=j*6.71-29.
		for side in SIDES:
			box(Vector3(x,-.079,-d+12.6*side),Vector3(6.32,.016,.16),"ac9b69")
	for side in SIDES:
		if side<0. and n>=10:continue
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
				orient(origin+Y*7.34,Basis(X,-PI*.5))
				ring(O,6.73,7.46,BUOY,24)
				pop()
				tube(origin+Y*7.2,origin+Y*8.73,.544,INK,10)
				for i in 12:
					var x:=origin+Vector3(7.*cos(i*TAU/12.),.0,7.*sin(i*TAU/12.))
					beam(x+Y*7.12,x+Y*8.33,.066,.066,GRAY)
				orient(origin+Y*8.34,Basis(X,-PI*.5))
				ring(O,6.92,7.08,GRAY,18)
				pop()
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
	# Utility spurs and assembly points mark the convoy's progression.
	for side:float in SIDES:
		_quayside(side,d,n)
	if n in [1,3,7,9]:
		_crane(Vector3(69.,0.,-d+4.),.0)
	elif n==2:
		_checkpoint(d)
	elif n==4:
		_hangar(d)
	elif n==6:
		_substation(d)
	elif n==8:
		_loading_bay(d)
	elif n==10:
		_light_station(d)
	elif n==11:
		_terminal(d)

func _quayside(side:float,d:float,n:int)->void:
	var x_cap:=WHARF_MIN+.3 if side<.0 and n>=10 else side*77.7
	push(Vector3(x_cap,.0,-d),side*PI*.5)
	for i in 6:
		var x:=(float(i)-2.5)*7.5
		if side<.0 and n==11 and absf(x-d-SLIP.z-FERRY.DOOR.z)<3.84:continue
		box(Vector3(x,-1.42,.413),Vector3(.64,2.78,.44),INK,F.RUBBER)
		box(Vector3(x,-.404,.69),Vector3(.73,.19,.122),LIME)
		if i%2==0:
			box(Vector3(x,.194,-1.08),Vector3(1.48,.59,1.38),DARK,F.CAST)
			tube(Vector3(x,.37,-1.08),Vector3(x,.79,-1.08),.376,CHAR,7)
			box(Vector3(x,.827,-1.08),Vector3(1.52,.22,.72),LIME)
	if rich or n in [4,6,10]:
		for i in 12:
			var x:=(float(i)-5.5)*3.75
			if side<.0 and n==11 and absf(x-d-SLIP.z-FERRY.DOOR.z)<4.49:continue
			box(Vector3(x,.98,-.046),Vector3(.111,.47,.109),DARK)
			box(Vector3(x,1.22,-.046),Vector3(3.7,.084,.086),GRAY)
			box(Vector3(x,-.055,-3.6),Vector3(2.05,.037,.21),SALT)
	pop()

func _checkpoint(d:float)->void:
	# Occupied freight entrance. An open lane reveals the first ambush.
	var gate:=Vector3(20.3,-.03,-d+6.)
	for side:float in SIDES:
		push(gate+X*(side*8.83))
		box(Y*.21,Vector3(1.66,.57,13.4),STONE,F.CAST,.12)
		box(Y*1.36,Vector3(1.52,2.43,3.26),SKIN)
		box(Y*1.89,Vector3(1.59,.91,3.33),INK,F.GLASS)
		for s in SIDES:box(X*.79*s+Y*1.91,Vector3(.092,.95,.164),CREAM)
		box(Y*2.62,Vector3(1.95,.29,3.92),SALT)
		for s:float in SIDES:
			var pin:=Vector3(.0,2.46,s*4.28)
			box(pin,Vector3(.36,4.99,.496),DARK)
			box(pin-Y*1.61,Vector3(.76,1.39,.864),LIME)
			box(pin+Y*2.53,Vector3(1.26,.39,11.),GRAY)
			for i in 3:
				var p:=Vector3(s*.23,.623+float(i)*1.378,4.28*s)
				box(p,Vector3(.16,.39,.527),BUOY)
		box(Y*5.69+X*side*.11,Vector3(2.96,.285,11.82),SKIN)
		for i in 5:box(Vector3(.0,5.86,i*2.3-4.6),Vector3(2.8,.13,.16),ZINC)
		pop()
	for x in [-12.7,29.9]:
		push(Vector3(x,.0,-d))
		for i in 4:
			box(Vector3(.0,.34,i*2.52-3.8),Vector3(.76,.86,2.46),STONE,F.CAST,.061)
			box(Vector3(.0,.84,i*2.52-3.8),Vector3(.66,.17,2.46),LIME if i%2==1 else CHAR)
		pop()

func _hangar(d:float)->void:
	# Covered cargo sort line against the southern bridge approach.
	push(Vector3(24.6,.0,-d+4.1))
	box(Y*.31,Vector3(9.94,.75,23.),"626b67",F.CAST)
	for s:float in SIDES:
		for i in 5:
			var at:=Vector3(4.32*s,.0,i*5.17-10.34)
			box(at+Y*2.26,Vector3(.31,4.77,.29),DARK)
			box(at+Y*.67,Vector3(.42,1.34,.39),LIME)
			beam(at+Y*4.67,at-X*s*4.32+Y*5.93,.26,.23,CHAR)
			if i<4 and s<.0:
				var tint:String=[BUOY,TILE,SKIN,"a07551"][i]
				box(at+Vector3(3.18,1.69,2.56),Vector3(5.72,2.04,4.28),tint,F.RIB)
		var normal:=Vector3(s*.302,1.,.0)
		var p:=Vector3(s*2.47,5.41,.0)
		face(p,X*5.17-Y*(s*1.553),-Z*22.7,ZINC,F.RIB)
		for k in 5:
			var lip:=p+Z*(4.55*k-9.1)+normal*.075
			beam(lip-X*2.58+Y*s*.77,lip+X*2.58-Y*s*.77,.106,.1,DARK)
	pop()
	_work(Vector3(29.7,.0,-d+12.),1.)

func _substation(d:float)->void:
	# Fenced transformer bank near the jamming truck.
	push(Vector3(-26.3,-.06,-d+2.4))
	for s:float in SIDES:
		var edge:=Vector3(6.*s,.0,.0)
		box(edge+Y*.433,Vector3(.62,.98,25.31),STONE,F.CAST)
		for i in 5:
			var foot:=edge+Z*(6.1*i-12.2)
			box(foot+Y*2.28,Vector3(.22,4.61,.27),DARK)
			box(foot+Y*4.18,Vector3(1.76,.23,.143),LIME)
			if i<4:
				beam(foot+Y*4.64,foot+Y*4.64+Z*6.1,.087,.078,CHAR)
				beam(foot+Y*2.8,foot+Y*2.8+Z*6.1,.061,.09,CHAR)
		for i in 3:
			var p:=Vector3(2.79*s,1.312,(i-1)*6.8)
			box(p,Vector3(3.71,2.53,4.64),SKIN,F.RIB)
			box(p+Y*1.258,Vector3(3.97,.2,4.92),INK)
			for r in 3:
				var head:=p+Y*1.413+Z*((r-1)*1.32)
				cylinder(head,.31,.25,GRAY,8)
				tube(head,head+Y*.84,.162,TILE,7)
				cylinder(head+Y*.7,.224,.144,SALT,8)
				beam(head+Y*.81,head+Y*1.583-X*s*2.79,.082,.077,DARK)
	pop()

func _loading_bay(d:float)->void:
	# Intermodal transfer. All cranes swing seaward, clear of the road.
	for x in [22.,28.]:
		var p:=Vector3(x,-.06,-d-8.4)
		box(p+Y*.12,Vector3(4.36,.21,11.44),GRAY,F.CAST)
		_boxes(p-Z*2.55,1,2,1)
		for s in SIDES:box(p+X*s*1.963+Y*.29,Vector3(.17,.31,11.42),LIME)
	_work(Vector3(21.,.0,-d+1.41),1.)

func _light_station(d:float)->void:
	# Same headland and actual tower model as the handoff to Whitecap.
	# Only the outer shell is needed from this altitude.
	var harbour:=preload("res://front/whitecap.gd").new()
	harbour.k=self
	harbour.rich=rich
	push(Vector3(-19.24,-.08,-d+9.58))
	harbour._lighthouse()
	for s in SIDES:
		for z in [-7.,7.]:
			cylinder(Vector3(s*6.67,.47,z),.388,1.,CHAR,7)
			cylinder(Vector3(s*6.67,.94,z),.427,.16,BUOY,7)
		box(Vector3(s*6.67,.826,.0),Vector3(.088,.092,14.52),ZINC)
	pop()
	# Capstans and moorings on either side of the evacuees' ramp.
	for side:float in SIDES:
		var shore:=Vector3(WHARF_MIN+1.51,.0,SLIP.z+20.*side)
		var ship:=SLIP+Vector3(6.2,1.43,23.*side)
		var middle:=(shore+ship)*.5-Y*.21
		cylinder(shore+Y*.419,.437,.87,ZINC,10)
		cylinder(shore+Y*.936,.572,.216,LIME,10)
		for delta in [-.13,.13]:
			beam(shore+Y*.67+Z*delta,middle+Z*delta,.127,.107,SALT)
			beam(middle+Z*delta,ship+Z*delta,.127,.107,SALT)
	for i in 6:
		var post:=Vector3(-10.44,.0,-d+14.-i*3.73)
		box(post+Y*.46,Vector3(1.27,1.01,3.69),STONE,F.CAST,.041)
		box(post+Y*1.08,Vector3(.98,.29,3.71),LIME if i%2==0 else INK)
	for i in 11:
		var rim:=Vector3(-35.-i*4.,.0,-WHARF_START+1.093)
		box(rim+Y*.21,Vector3(3.966,.65,1.35),STONE,F.CAST)
		box(rim+Y*.59,Vector3(3.74,.133,.841),INK if i%2 else LIME)
	for i in 9:
		var p:=Vector3(-12.214-i*2.167,-.04,-d-7.39)
		box(p,Vector3(.815,.017,4.618),SALT)
	# Whitecap uses a shore-facing ramp on the vessel's starboard side.
	for s:float in SIDES:
		for i in 6:
			var p:=Vector3(-27.+2.72*i,.0,SLIP.z+FERRY.DOOR.z+s*3.53)
			box(p,Vector3(1.18,.05,.21),SALT)
	_slip_stores(Vector3(-23.1,-.06,-d-14.5))

func _slip_stores(p:Vector3)->void:
	_boxes(p,2,1,2)
	_work(p+X*8.3,1.)
	for i in 3:
		var post:=p-X*5.39+Z*(i*3.69-3.69)
		box(post+Y*.143,Vector3(1.97,.36,2.16),CHAR,F.RIB)
		cylinder(post+Y*.65,.828,.724,BUOY if i%2 else SKIN,10)
		cylinder(post+Y*1.014,.846,.128,SALT,10)
		cylinder(post+Y*1.26,.543,.428,INK,9)

func ferry_shell(detail:bool)->Sheet:
	# The Whitecap hull builder writes some of its panels directly in
	# local coordinates. Translate the resulting batch as a unit.
	var ferry:=FERRY.new()
	ferry.k=self
	ferry.rich=detail
	ferry._keel()
	ferry._house()
	ferry._outfit()
	push(ferry.DOOR)
	ferry._gate()
	pop()
	return background

func _terminal(d:float)->void:
	# A real terminus rather than asphalt ending in open water.
	for s:float in SIDES:
		push(Vector3(12.9*s-5.2,.0,-d+6.9))
		box(Y*1.5,Vector3(9.1,3.,16.),SLAB_COLOR,F.RIB)
		box(Y*2.12,Vector3(9.32,1.31,16.42),DARK,F.GLASS)
		box(Y*3.11,Vector3(10.23,.335,17.21),SKIN)
		for j in 5:
			box(Vector3(-4.66*s,1.92,3.85*j-7.7),Vector3(.23,3.97,.22),ZINC)
		pop()
	box(Vector3(-5.2,4.77,-d+5.),Vector3(41.,.733,3.894),SKIN,F.RIB)
	for side:float in SIDES:
		var foot:=Vector3(-5.2+side*8.53,.0,-d+5.)
		box(foot+Y*2.36,Vector3(.371,4.681,2.179),SLAB_COLOR,F.CAST)
		box(foot+Y*4.81,Vector3(2.117,1.06,4.04),GRAY)
		for x in [1.3,4.8]:
			box(foot-X*side*x+Y*4.16+Z*1.86,Vector3(.62,.61,.29),DARK)
			box(foot-X*side*x+Y*4.17+Z*2.03,Vector3(.452,.447,.079),SKIN,F.LIT)
		for z in [-6.,-2.,2.,6.]:
			var island:Vector3=foot+Z*(z+2.1)
			box(island+Y*.35,Vector3(.77,.88,3.99),STONE,F.CAST)
			box(island+Y*.86,Vector3(.68,.153,3.9),LIME)
	for i in 11:
		var p:=Vector3(-18.+i*3.,.497,-d-20.)
		box(p,Vector3(2.94,1.22,.645),LIME if i%2==0 else DARK)

const SLAB_COLOR:="7c8a8a"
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

# The two maintenance platforms share their footprint with water impacts.
static func platform(g,sign_x:float)->Rect2:
	var near:=sign_x>.0
	var x:float=g.route(118.)+16.893 if near else g.route(144.)-19.893
	return Rect2(x-8.47,-135.08 if near else -150.23,16.94,18.58 if near else 12.46)

static func on_water(g,p:Vector2)->bool:
	if p.y<-WHARF_START and p.x<WHARF_MIN:
		var f:=p-Vector2(SLIP.x,SLIP.z)
		if absf(f.x)<7.63 and f.y>=-26. and f.y<24.:return false
		if f.x>7. and absf(f.y-FERRY.DOOR.z)<3.39:return false
		return true
	if absf(p.x)>78.:return true
	if p.y<-431.5 or p.y>513.5:return true
	if p.y>108.5 and p.y<288.5:return absf(p.x-g.route(-p.y))>8.29
	if absf(p.y+139.)>22.5 or absf(p.x-g.route(-p.y))<8.29:return false
	return not platform(g,signf(p.x-g.route(-p.y))).has_point(p)

func water()->Sheet:
	face(Vector3(.0,WATERLINE,-181.),X*2400.,-Z*2400.,"426669",F.SEA)
	return background

# The outer causeway has four open spans. Keep buoy and trestle positions
# away from the fast boats, and let the sea continue under the road.
func _causeway(g,n:int,d:float)->void:
	for i in 3:
		var z:=d+15.*(i-1)
		push(g.point(g.lane(z),.0),g.facing(z))
		box(-Y*.8,Vector3(18.,.74,2.76),STONE,F.CAST)
		for side:float in SIDES:
			var p:=X*7.8*side
			cylinder(p-Y*2.,1.23,3.7,STONE,10,F.CAST)
			if i==1 and n in [12,15]:
				box(p+Y*6.,Vector3(1.45,14.,2.),STONE,F.CAST)
				box(p+Y*12.7,Vector3(1.68,.82,2.22),BUOY)
				cylinder(p+Y*13.22,.33,.47,LIME,7,F.LIT)
				for end:float in SIDES:
					for step in 4:
						beam(p+Y*(9.+step),p+Z*end*(6.+5.*step)+Y*.55,.114,.114,ZINC)
		pop()
	for side:float in SIDES:
		var p:=Vector3(side*55.,WATERLINE,-d+side*6.)
		cylinder(p,.95,1.47,DARK,10)
		cylinder(p+Y*.76,.82,.58,BUOY,10)
		cylinder(p+Y*1.84,.15,1.82,SALT,7)
		cylinder(p+Y*2.9,.31,.43,BUOY,8,F.LIT)
		if (n%2==0)==(side>.0):
			var pad:=Vector3(side*78.,-.44,-d)
			box(pad,Vector3(24.,.88,30.),STONE,F.CAST)
			for x in [-9.,9.]:
				for z in [-13.,.0,13.]:cylinder(pad+Vector3(x,-2.,z),1.54,4.8,ZINC,8)
			_crane(pad+X*side*3.,PI if side>.0 else .0)
			_boxes(pad+Vector3(-6.,.46,-10.),3,1,2)

func _rail_yard(n:int,d:float)->void:
	box(Vector3(.0,-1.24,-d),Vector3(156.,2.284,45.),STONE,SLAB)
	for side:float in SIDES:
		var base:=Vector3(side*41.,-.09,-d)
		for j in 18:
			box(base+Z*(j*2.5-21.25),Vector3(4.3,.18,.42),DARK)
		for rail:float in SIDES:
			box(base+X*rail*1.34+Y*.21,Vector3(.16,.21,45.),ZINC)
		if side<.0 or n%2==0:
			for i in 3:
				var p:=base+Z*(i*15.-15.)
				box(p+Y*.82,Vector3(3.86,.6,14.8),CHAR)
				box(p+Y*2.67,Vector3(3.47,3.12,14.),PAINT[(n+i)%8],F.RIB)
				for z in [-6.8,6.8]:box(p+Vector3(.0,4.28,z),Vector3(3.53,.16,.23),ZINC)
		if n%2==0:
			_shed(Vector3(side*61.,-.09,-d),22.,34.,8.,SKIN)
		else:
			_boxes(Vector3(side*59.-6.,-.09,-d-15.),4,4,2)
		for i in 9:
			box(base-X*side*7.+Z*(i*5.-20.),Vector3(.26,.03,3.72),LIME)
		if n==16 or n==18:
			for x in [34.,48.]:
				box(Vector3(x*side,5.,-d),Vector3(.74,10.,1.1),CRANES,F.CAST)
			box(base+Y*10.,Vector3(19.,1.17,1.41),CRANES,F.CAST)

func landscape(g,n:int,detail:bool)->Sheet:
	rich=detail
	rng.seed=20941+n*13
	var d:float=SURVEY[n]
	if n==5:
		# Leave a single continuous water surface beneath the bridge.
		for bank:float in SIDES:
			push(Vector3(.0,.0,-139.+22.52*bank))
			for i in 26:
				var pier:=Vector3((i-12.5)*6.,-.94,-.288*bank)
				box(pier,Vector3(.428,2.81,.661),DARK,F.RUBBER)
				box(pier+Y*.713,Vector3(.444,.267,.736),ZINC)
				if absf(pier.x)>17. and i%2==0:
					box(pier+Y*1.44+Z*bank*.82,Vector3(1.13,.71,1.18),SLAB_COLOR)
					cylinder(pier+Y*1.98+Z*bank*.82,.232,.47,CHAR,8)
					cylinder(pier+Y*2.26+Z*bank*.82,.368,.13,LIME,8)
			pop()
		# The east inspection spur and the west gun platform stand on
		# their own piles. Neither is an extension of the traffic lane.
		for sign_x:float in SIDES:
			var deck:=platform(g,sign_x)
			var anchor:Vector3=g.point(deck.get_center(),-.09)
			var length:float=deck.size.y
			box(anchor-Y*.68,Vector3(16.94,1.36,length),STONE,F.CAST)
			for x in [-6.,-1.89,6.]:
				for z in [-4.,4.]:
					cylinder(anchor+Vector3(x,-2.13,z),.91,4.,ZINC,8,F.CAST)
			for z:float in [-1.,1.]:
				if sign_x>.0 and z>.0:continue
				box(anchor+Z*z*(length*.5-.2)+Y*.32,Vector3(16.86,.74,.43),LIME)
			for i in 5:
				var cast:=anchor+X*sign_x*7.984+Z*float(i-2)*2.7
				cylinder(cast+Y*.421,.269,1.25,INK,8)
				cylinder(cast+Y*1.077,.31,.172,LIME,8)
			for s:float in SIDES:
				if sign_x>.0 and s>.0:continue
				box(anchor+X*sign_x*4.72+Z*s*4.29+Y*.293,Vector3(2.34,.706,1.46),CHAR)
				box(anchor+X*sign_x*4.72+Z*s*4.29+Y*.625,Vector3(2.39,.126,1.52),SKIN)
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
			box(-Y*.46,Vector3(18.,.64,5.),DARK,F.STEEL)
			for s:float in SIDES:
				var p:=X*8.39*s
				box(p+Y*6.542,Vector3(1.681,.43,2.09),SALT)
				for y in [2.1,4.8,6.85]:
					box(p+Y*y,Vector3(1.576,.124,2.051),GRAY)
				if rich:
					for i in 4:
						var low:=X*7.911*s+Z*(i-1.5)*.927
						beam(p+Y*6.53,low+Y*.7+Z*(7.58 if i>1 else -7.58),.087,.086,INK)
				box(p-Y*1.52,Vector3(2.66,2.14,3.84),STONE,F.CAST,.17)
			pop()
		for x in [-61.,35.,69.]:
			var hull_at:=Vector3(x,-2.43,-138.+sin(float(x)*.4)*7.8)
			push(hull_at,PI*.5+sin(float(x))*.118)
			hull([[-.1,1.6,-7.,6.,.84],[1.2,2.1,-7.3,6.74,1.01]],INK)
			box(Vector3(.0,1.8,.0),Vector3(3.17,1.42,5.91),SALT)
			box(Vector3(.0,2.2,-.9),Vector3(3.27,.74,3.26),TILE,F.GLASS)
			box(Vector3(.0,2.76,-.9),Vector3(3.39,.17,3.38),CREAM)
			tube(Y*2.73,Y*5.24,.072,GRAY,7)
			box(Y*4.81,Vector3(2.12,.11,.142),SALT)
			# Towing bitts, paired funnels, capstan and crew rails.
			for s in SIDES:
				cylinder(Vector3(s*1.08,2.157,2.02),.292,1.747,BUOY,9)
				cylinder(Vector3(s*1.08,3.,2.02),.314,.209,INK,9)
				cylinder(Vector3(s*1.39,1.625,-4.72),.2,.553,INK,8)
				for z in [-5.,-4.,-3.,3.,4.,5.]:
					box(Vector3(s*1.76,1.883,z),Vector3(.083,.919,.078),GRAY)
				box(Vector3(s*1.76,2.33,.0),Vector3(.091,.113,10.1),SALT)
			cylinder(Vector3(.0,1.738,-4.719),.54,.716,TILE,12)
			cylinder(Vector3(.0,2.128,-4.719),.65,.116,LIME,12)
			box(Vector3(.0,2.47,-2.518),Vector3(.177,.53,.28),CHAR)
			box(Vector3(.0,2.46,-2.53),Vector3(3.13,.113,.161),INK)
			for side:float in SIDES:
				for i in 4:
					var p:=Vector3(side*1.92,1.43,-4.57+3.*i)
					cylinder(p,.49,.46,TIRE,10)
					orient(p+Y*.26,Basis(X,-PI*.5))
					ring(O,.29,.45,BUOY,10)
					pop()
				box(Vector3(side*1.48,1.31,4.7),Vector3(.622,.348,2.81),LIME)
			pop()
	elif n>=16:_rail_yard(n,d)
	elif n>=12:_causeway(g,n,d)
	else:_yards(n,d)
	_road(g,d-22.5,d+22.5)
	return background

func rescue(index:int)->Sheet:
	var van=preload("res://front/motor_coach.gd").new()
	if index==1:
		van.number=12
		van.shell="0a695f"
		van.belt=SALT
		van.ink=SKIN
	van.air_sheet=index==0
	van.parked(self,true)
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
	return background

func _wheels()->void:
	for s:float in SIDES:
		for z:float in [-1.51,1.51]:
			tube(Vector3(s*.762,.394,z),Vector3(s*1.13,.394,z),.47,TIRE,10)
			tube(Vector3(s*1.08,.394,z),Vector3(s*1.14,.394,z),.29,ZINC,9)

func vehicle(kind:int)->Sheet:
	if kind==3:
		hull([[-.6,1.02,-3.83,3.7,.96],[1.16,1.69,-5.1,4.16,1.48]],DARK)
		hull([[1.14,1.72,-5.1,4.16,1.48],[1.4,1.65,-4.95,4.02,1.43]],BUOY)
		box(Y*1.45,Vector3(2.78,.24,6.82),STONE)
		box(Y*1.94+Z*1.1,Vector3(2.26,1.,2.38),SKIN)
		box(Y*2.62+Z*1.1,Vector3(2.14,.56,2.21),INK,F.GLASS)
		box(Y*3.+Z*1.1,Vector3(2.35,.22,2.42),SALT)
		tube(Y*3.+Z,Y*4.51+Z,.07,ZINC,6)
		box(Y*4.25+Z,Vector3(1.09,.14,.16),BUOY)
		for side:float in SIDES:
			box(Vector3(side*.84,1.07,4.17),Vector3(.61,1.18,1.17),CHAR)
			for z in [-2.,.0,2.]:
				cylinder(Vector3(side*1.57,1.48,z),.237,.72,INK,8)
			if rich:beam(Vector3(side*1.33,1.83,-3.),Vector3(side*1.33,1.83,3.),.086,.085,GRAY)
	elif kind==4:
		hull([[.36,1.5,-3.27,3.14,.48],[1.58,1.79,-2.66,2.92,.57]],SKIN)
		for side:float in SIDES:
			box(X*side*1.67+Y*.66,Vector3(.82,1.39,6.12),DARK)
			for j in 12:box(Vector3(side*1.67,1.4,j*.5-2.75),Vector3(.93,.12,.41),ZINC)
	elif kind==1:
		cylinder(Y*.67,2.39,1.23,STONE,10,F.CAST)
		orient(Y*1.33,Basis(X,-PI*.5))
		ring(O,1.658,2.28,DARK,12)
		pop()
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
		for side:float in SIDES:
			var pin:=X*.97*side
			box(pin+Y*1.328-Z*1.432,Vector3(.166,.788,.117),CHAR)
			box(pin+Y*1.34-Z*.442,Vector3(.151,.771,.122),INK)
			box(pin+Y*1.588-Z*1.012,Vector3(.081,.092,1.04),LIP_COLOR,F.INOX)
			box(pin+Y*1.219+Z*.693,Vector3(.131,.119,1.854),CHAR)
			for z:float in [-1.51,1.51]:
				beam(pin+Y*.739+Z*z+X*.107*side,pin+Y*.887+Z*(z+.53)+X*.107*side,.178,.114,DARK)
				tube(pin+Y*.412+Z*z+X*.166*side,pin+Y*.412+Z*z+X*.212*side,.204,CHAR,8)
			beam(pin+Y*.893-Z*.063,pin+Y*.873+Z*1.92,.082,.174,INK)
			for j in 4:box(pin+Y*.764+Z*(.24+j*.423),Vector3(.09,.316,.084),GRAY)
		box(Vector3(.0,1.198,-1.84),Vector3(1.46,.095,.802),CHAR,F.GRILLE)
		for j in 5:box(Vector3(.0,1.266,-1.597-j*.109),Vector3(1.1,.08,.055),ZINC)
		box(Vector3(.0,1.971,-.957),Vector3(1.371,.39,.339),INK)
		box(Vector3(.0,2.202,-.957),Vector3(.88,.089,.224),LIP_COLOR)
		box(Vector3(.0,.693,-2.343),Vector3(1.48,.278,.221),DARK,F.GRILLE)
		box(Vector3(.0,.493,-2.417),Vector3(2.171,.191,.314),INK)
		tube(Vector3(.61,2.09,.39),Vector3(.61,3.187,.521),.036,GRAY,6)
		if kind==2:
			box(Vector3(.0,1.82,1.162),Vector3(1.89,1.61,2.25),DARK)
			for j in 7:box(Vector3(.0,2.61,.291+j*.248),Vector3(1.7,.049,.113),GRAY)
			tube(Vector3(.0,1.65,1.52),Vector3(.0,4.06,1.52),.104,ZINC,7)
	return background

func armament(kind:int)->Sheet:
	if kind==4:
		cylinder(Y*.35,1.52,1.,SKIN,8)
		tube(Y*.57,Y*.73-Z*5.2,.189,INK,9)
		tube(Y*.73-Z*4.9,Y*.76-Z*5.6,.24,ZINC,9)
		cylinder(Y*.94+X*.65,.47,.24,BUOY,10)
		box(Z*1.12+Y*.57,Vector3(2.41,.81,.92),STONE)
	elif kind==2:
		var at:=Y*2.56
		orient(at,Basis(X,.65))
		cylinder(O,1.764,.213,INK,24)
		# Shallow parabolic dish with a raised lip, bright rim and ribs.
		for i in 24:
			var axis:=X.rotated(Y,i*TAU/24.)
			var next:=X.rotated(Y,(i+1)*TAU/24.)
			for j in 3:
				var q:=j/3.
				var r:=(j+1)/3.
				var a:=Y*(.128+q*q*.24)
				var b:=Y*(.128+r*r*.24)
				if j==0:tri(a,b+axis*(1.671*r),b+next*(1.671*r),SALT)
				else:panel(a+axis*(1.671*q),b+axis*(1.671*r),b+next*(1.671*r),a+next*(1.671*q),SALT)
			beam(Y*.361+axis*1.69,Y*.361+next*1.69,.088,.089,BUOY)
			if i%4==0:beam(Y*.11,axis*1.722-Y*.095,.111,.124,CHAR)
		beam(Y,Vector3(.0,.071,1.51),.104,.101,ZINC)
		beam(Y,Vector3(.0,.071,-1.51),.104,.101,ZINC)
		beam(Y,Vector3(1.52,.071,.0),.104,.101,ZINC)
		cylinder(Y, .25,.26,BUOY,9)
		pop()
	elif kind==1:
		box(Y*.35,Vector3(2.71,.81,2.82),CHAR)
		cylinder(Y*.82,1.09,.28,"b6865d",10)
		for i in 8:
			push(O,i*TAU/8.)
			box(Vector3(.0,.37,1.41),Vector3(.48,.67,.41),DARK)
			box(Vector3(.0,.721,1.41),Vector3(.47,.092,.41),ZINC)
			pop()
		for side:float in SIDES:
			box(Vector3(.77*side,.54,-.1),Vector3(1.17,1.14,3.3),DARK)
			for z in [-1.12,.0,1.12]:
				box(Vector3(.77*side,1.15,z),Vector3(1.21,.091,.154),BUOY)
			for z:float in [-1.12,-.34,.36,1.12]:
				box(Vector3(1.38*side,.599,z),Vector3(.095,1.174,.133),GRAY)
			for j in 7:
				box(Vector3(.76*side,1.136,-.83+j*.241),Vector3(.93,.068,.079),GRAY)
			for x in [-.22,.22]:
				tube(Vector3(.77*side+x,.46,-1.69),Vector3(.77*side+x,.46,-1.77),.195,INK,7)
	else:
		cylinder(O,.79,.59,ZINC,9)
		box(Y*.48,Vector3(1.16,.54,1.28),DARK)
		tube(Y*.46,Y*.46-Z*2.5,.113,INK,9)
		tube(Y*.46-Z*2.43,Y*.46-Z*2.83,.158,GRAY,9)
		box(Vector3(.0,.77,.17),Vector3(.69,.12,.43),BUOY,F.LIT)
	return background
