## Rooftop fabrication. The top of every collidable item comes from the exact
## same dimensions used by the movement solver.
extends RefCounted

const Structure=preload("res://crossing/roofs_structure.gd")
const Plant=preload("res://crossing/roofs_plant.gd")
const Route=preload("res://crossing/roofs_path.gd")
const K=preload("res://crossing/roofs_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const TEAL:=Color("8bc2a4")
const WINDOW:=Color("b9ccc3")
const LIGHT:=Color("e3cfad")
const EDGE:=Color("b3b1a5")
const MID:=Color("767872")
const DECKS:=[Color("46514f"),Color("685b4e"),Color("485952"),Color("4b5350")]
const SIDING:=[Color("416459"),Color("8c8373"),Color("738078"),Color("945142")]
const DARK:=Color("232629")
const PALE:=Color("c5c6b3")
const GRAY:=Color("585b58")
const RUBBER:=Color("191c1d")
const RUST:=Color("984435")
const ENAMEL:=Color("40564e")
const CASING:=Color("65796f")
const ORANGE:=Color("cbb288")
const CONE:=Color("c84a40")

var route:Route
var quality:int
var plant:Plant
var structure:Structure
var placards:Array=[]
var mast_at:Dictionary={}
var lights_at:Dictionary={}
var fixtures:=PackedVector4Array()
var worklights:=PackedVector4Array()
var entrance:=Vector3.ZERO

func _init(layout:Route,detail:int):
	route=layout
	quality=detail
	plant=Plant.new(quality)
	structure=Structure.new(quality)
	fixtures.append(Vector4.ZERO)
	worklights.append(Vector4.ZERO)
	for plate:Route.Surface in route.pieces:
		# The last rightward jump passes the east rim of 21 at head height.
		var side:float=1. if plate.id%3==0 and plate.id!=21 else -1.
		var x:=plate.base_x+side*(plate.width*.5+.25)
		var z:=plate.front+.63
		mast_at[plate.id]=Vector3(x,plate.top,z)
		var lamp:=Vector3(x-side*.45,plate.top+2.84,z)
		var back:=Vector3(plate.base_x-side*(plate.width*.5-.108),plate.top+.097,plate.rear-.479)
		var power:=-1.03 if plate.id in [2,6,12,15,19,22] else 1.18
		var task:=-.334
		if plate.type in [Route.HOIST,Route.TRUSS]:
			lamp.y=plate.top+.18
			power=-.505 if plate.id in Route.MERGE else .517
		for s in route.props:
			if s.id!=plate.id:continue
			if s.type==Route.CABINET:
				back=s.center-Y*.135+Z*(s.depth*.5+.094)
				task=-.712
			if s.type==Route.EXIT:
				lamp=s.center-Y*.89+Z*(s.depth*.5+.39)-X*2.78
				back=lamp+X*5.56
				task=1.14
				power=1.14
		# The final deck's two pool lights belong to the doorway. Keep its
		# pole in the same physical position as those along the route.
		lights_at[plate.id]=Vector3(x-side*.45,plate.top+2.84,z)
		fixtures.append(Vector4(lamp.x,lamp.y,lamp.z,power))
		worklights.append(Vector4(back.x,back.y,back.z,task))

func _sign(k:K,at:Vector3,w:float,h:float,caption:String,body:Color,ink:Color,size:float,range_end:float)->void:
	k.box(at,Vector3(w+.1,h+.1,.13),DARK)
	k.tile(at+Z*.072,X*w,Y*h,body,K.PLATE)
	for dx:float in [-1.,1.]:
		k.tile(at+Z*.079+X*((w-.13)*.5*dx),X*.025,Y*(h-.15),ink,K.PAINT)
	placards.append([at+Z*.081,caption,ink,size,range_end])

func _mast(k:K,f:K,p:Route.Surface)->void:
	if p.type in [Route.TRUSS,Route.HOIST]:return
	var base:Vector3=mast_at[p.id]
	var dir:float=-signf(base.x-p.base_x)
	var out:=X*dir
	var top:=base+Y*2.91
	var head:Vector3=lights_at[p.id]
	var emitter:=LIGHT if fixtures[p.id+1].w>0. else WINDOW
	# A saddle runs back to the parapet, keeping the mast off the deck.
	k.box(base+Y*.118,Vector3(.206,.992,.233),DARK)
	k.box(base-Y*.281+out*.123,Vector3(.46,.291,.378),GRAY)
	k.pipe(base+Y*.593,top,.064,MID,K.STAINLESS,7,false)
	k.box(top+out*.31,Vector3(.766,.084,.114),EDGE)
	k.beam(top-Y*.552,top+out*.576,.057,.059,DARK)
	k.rimmed(head,Vector3(.792,.198,.339),GRAY,.034)
	k.box(head-Y*.101,Vector3(.666,.049,.271),emitter,K.GLOW)
	k.tile(head+Z*.174-Y*.019,X*.62,Y*.077,emitter,K.GLOW)
	k.box(base+Y*1.221,Vector3(.14,.694,.161),ORANGE,K.PAINT)
	for j in 3:
		k.box(base+Y*(1.041+j*.17),Vector3(.148,.081,.17),DARK)
	k.box(top+Y*.108,Vector3(.084,.122,.084),CONE,K.HAZARD)
	if p.id%4==1:
		var high:=base+Y*5.2
		k.beam(top,high,.043,.043,GRAY)
		k.box(high,Vector3(.14,.21,.14),K.RED,K.HAZARD)
	if quality==0:return
	f.box(base+Y*.352+Z*.123,Vector3(.239,.373,.086),GRAY)
	f.tile(base+Y*.357+Z*.169,X*.217,Y*.343,MID,K.RIVETED)
	f.print_tag(base+Y*.414+Z*.175,X*.173,Y*.068,"24 V",PALE)
	f.conduit([base+Y*.51+Z*.146,base+Y*.696+Z*.156,base+Y*.856+Z*.073,base+Y*1.754+Z*.064,base+Y*2.432+Z*.103,head+Z*.074-Y*.074],.018,RUBBER,K.RUBBER,5)
	for j:float in [-1.,1.]:
		f.box(head+X*j*.332-Y*.016+Z*.176,Vector3(.051,.158,.069),EDGE)
	f.box(head+Y*.091+Z*.091,Vector3(.817,.033,.312),DARK)
	f.box(head-Y*.093+Z*.158,Vector3(.74,.023,.107),DARK)

func _edges(k:K,p:Route.Surface,quick:bool)->void:
	var w:=p.width
	var d:=p.depth
	var c:=p.center
	var tint:=TEAL if quick else ORANGE
	for side:float in [-1.,1.]:
		var rim:=c+X*side*(w-.111)*.5
		k.box(rim-Y*.021,Vector3(.134,.15,d+.08),MID)
		k.tile(rim+Y*.061,X*.085,-Z*d,K.WHITE,K.PAINT)
		for tail:float in [-1.,1.]:
			var end:=rim+Z*tail*(d*.5-.49)
			k.tile(end+Y*.074,X*.147,-Z*.83,tint,K.GLOW)
		var face:=c+Z*side*(d*.5+.033)
		k.box(face-Y*.16,Vector3(w,.38,.078),DARK)
		k.box(face+Y*.016,Vector3(w,.066,.144),EDGE)
		k.tile(face-Y*.15+Z*side*.05,X*side*(w-.035),Y*.153,tint,K.GAUGE,ceilf(w*1.764))
		var hem:=face-Z*side*.22
		k.tile(hem+Y*.014,X*(w-.04),-Z*.229,tint,K.GAUGE,ceilf(w*1.764))
		var dash:=face-Z*side*.49
		k.tile(dash+Y*.018,X*(w-.22),-Z*.053,tint,K.PAINT)
		var count:=maxi(1,int(w/3.1))
		for i in count:
			var q:=dash+X*(w*((float(i)+.5)/count-.5))
			k.tile(q-Z*side*.132+Y*.018,X*.42,-Z*.056,K.WHITE,K.PAINT)

func _arrow(k:K,at:Vector3,v:Vector3,scale:float,ink:Color)->void:
	var f:=Vector3(v.x,0.,v.z).normalized()
	var x:=f.cross(Y)
	var pos:=at+Y*.024
	for j in 2:
		var tip:=pos-f*(j*.57*scale)
		for sign_x:float in [-1.,1.]:
			var arm:=tip+(x*sign_x*.73-f*.46)*scale
			k.beam(arm,tip,.217*scale,.016,ink,K.PAINT)
	k.tile(pos-f*1.27*scale,x*.31*scale,f*.63*scale,ink,K.PAINT)

func _direction(k:K,p:Route.Surface)->void:
	if p.id==Route.LAST:
		_arrow(k,p.center+Z*.8,Vector3.FORWARD,1.1,TEAL)
		return
	var q:=route.pieces[Route.next(p.id)]
	var overlap0:=maxf(q.base_x-q.width*.5+.67,p.base_x-p.width*.5+.68)
	var overlap1:=minf(q.base_x+q.width*.5-.67,p.base_x+p.width*.5-.68)
	var x:=clampf(q.base_x*.78+p.base_x*.22,minf(overlap0,overlap1),maxf(overlap0,overlap1))
	x=clampf(x,p.x0+.72,p.x1-.72)
	if p.id==20:x=-4.
	if p.id==7:x=minf(x,-8.)
	var scale:=minf(1.14,minf(p.width*.34,p.depth*.131))
	var anchor:=Vector3(x,p.top,p.front+.96)
	var aim:=Vector3(clampf(q.base_x-anchor.x,-2.13,2.13),0.,-4.33)
	_arrow(k,anchor,aim,scale,K.AMBER)
	if p.id in Route.SPURS:
		var spur:=route.pieces[Route.SPURS[p.id]]
		var here:=Vector3(spur.base_x,p.top,p.front+.94)
		_arrow(k,here,Vector3.FORWARD,.94,TEAL)
		for sign_x:float in [-1.,1.]:
			k.tile(here+X*sign_x*1.09+Z*.66+Y*.018,X*.071,-Z*2.33,TEAL,K.PAINT)

func _hatch(k:K,q:Vector3)->void:
	k.box(q+Y*.024,Vector3(1.23,.053,1.54),RUBBER)
	k.rimmed(q+Y*.067,Vector3(1.115,.045,1.44),MID,.012,K.TIN)
	k.tile(q+Y*.094,X*.948,-Z*1.22,GRAY,K.GRATE)
	k.print_tag(q+Y*.103-Z*.22,X*.74,-Z*.186,"B07-32",K.WHITE)
	for dx:float in [-.39,.39]:
		k.box(q+X*dx+Z*.589+Y*.102,Vector3(.199,.064,.082),DARK)

func _pipes(k:K,p:Route.Surface,dir:float)->void:
	# Adjacent conduits are secured to the outside, below the runner's feet.
	var pos:=p.center+X*(p.width*.5+.325)*dir
	for line in 2:
		var q:=pos-Y*(.64+.39*line)
		k.pipe(q+Z*p.depth*.5,q-Z*p.depth*.5,.158,RUST if line==0 else EDGE,K.METAL,7)
		for band in 3:
			var a:=q+Z*p.depth*(.39-band*.38)
			k.box(a,Vector3(.423,.384,.106),DARK)
			k.box(a+X*(.198*dir),Vector3(.063,.235,.149),ORANGE,K.PAINT)

func _landmarks(k:K,p:Route.Surface)->void:
	var c:=p.center
	var w:=p.width
	var d:=p.depth
	var id:=p.id
	if id in [0,7,13,22]:
		var xt:=c+X*2.018+Z*1.958+Y*.019
		if id==7:xt=c-X*2.77+Z*2.587+Y*.019
		if id==13:xt=c-X*.45+Z*2.438+Y*.019
		if id==22:xt=c-X*.37+Z*3.082+Y*.019
		var label:="01" if id==0 else "08" if id==7 else "P4" if id==13 else "R2"
		var span:=1.11 if id<13 else 1.23
		k.print_tag(xt,X*span,-Z*.727,label,Color("928e81"),true)
		for dx:float in [-1.,1.]:
			k.tile(xt+X*dx*(span*.5+.138),X*.049,-Z*.654,MID,K.PAINT)
		if id==0:
			_hatch(k,c+Vector3(4.,0.,-.84))
			_hatch(k,c+Vector3(-2.91,0.,-3.56))
		if id==7:
			_hatch(k,c+Vector3(-7.1,0.,-4.34))
	if id in [0,4,7,10,17,20,24]:
		var offsets:={0:-2.177,4:3.852,7:1.221,10:-2.88,17:2.429,20:-2.445,24:-3.42}
		var s:=Vector3(offsets[id],c.y,c.z)
		for line in 2:
			var q:=s+X*(line*.5)+Y*.018
			if line==0:
				k.tile(q,X*.063,-Z*(d-1.32),PALE,K.PAINT)
			else:
				for j in 7:
					var r2:=q+Z*(float(j)/7.-.431)*(d-1.4)
					k.tile(r2,X*.069,-Z*(d*.061),K.AMBER,K.PAINT)
	if id in [2,7,12,22]:
		_pipes(k,p,1.)
	if id in [0,4,10,20,23]:
		_pipes(k,p,-1.)
	if id in [4,10,17,23]:
		var a:=c+X*minf(3.12,w*.13)-Z*d*.295+Y*.024
		if id==4:a.x=5.426
		if id==10:a.x=-4.213
		if id==17:a.x=1.32
		k.tile(a,X*1.08,-Z*.16,PALE,K.GAUGE,4.)

func _roof(k:K,f:K,p:Route.Surface)->void:
	var w:=p.width
	var d:=p.depth
	var c:=p.center
	var id:=p.id
	var walls:Color=SIDING[Route.sector(id)%SIDING.size()]
	var cladding:=K.WAREHOUSE if p.type==Route.PLANT or id in [1,3,13,23] else K.FACADE
	var height:=p.top-p.bottom
	var origin:=c-Y*height*.5
	k.tile(origin+Z*.5*d,X*w,Y*height,walls,cladding,id+91.,Vector2.ZERO,Vector2(maxi(2,floori(w/1.84)),8))
	k.tile(origin-Z*.5*d,-X*w,Y*height,walls,cladding,id+14.,Vector2.ZERO,Vector2(maxi(2,floori(w/1.84)),8))
	k.tile(origin+X*.5*w,-Z*d,Y*height,walls,cladding,id+5.,Vector2.ZERO,Vector2(maxi(2,floori(d/1.84)),8))
	k.tile(origin-X*.5*w,Z*d,Y*height,walls,cladding,id+23.,Vector2.ZERO,Vector2(maxi(2,floori(d/1.84)),8))
	k.box(c-Y*.376,Vector3(w+.14,.645,d+.08),walls,K.CONCRETE)
	k.box(c-Y*.136,Vector3(w+.22,.145,d+.107),DARK,K.METAL)
	k.tile(c,X*w,-Z*d,DECKS[Route.sector(id)%4],K.TAR,float(p.type))
	structure.frontage(k,f,p)
	if quality>0:
		structure.access(f,p)
		structure.cables(f,p)
	_landmarks(k,p)
	for sign_x:float in [-1.,1.]:
		var side:=origin+X*(w*.5-.173)*sign_x
		k.box(side,Vector3(.246,height-.16,d+.067),walls,K.TIN)
		var down:=side+X*sign_x*.325+Z*d*.22
		k.pipe(down+Y*(height*.5-.22),down-Y*height*.5,.148,RUST if id%3==0 else GRAY,K.TIN,7)
		for j in 3:
			var ring:=side+Y*(height*.5-3.36*(j+1))
			k.box(ring,Vector3(.84,.145,d+.17),DARK)
		var stripe:=c+X*(w*.5-.47)*sign_x+Y*.014
		k.tile(stripe,X*.051,-Z*(d-1.6),EDGE,K.PAINT)
	if id in [0,4,7,10,13,17,20,22]:
		var numeral:="0"+str(id+1) if id<9 else str(id+1)
		_sign(k,c+Z*(d*.5+.097)-Y*1.04,minf(4.2,w-.5),.89,numeral,Color("30332e"),Color("a2a392"),.5,46.)
		if id!=0:
			for j in 3:
				var plate:=c+Y*.013+X*(w*.5-1.05-j*.53)+Z*(d*.5-.79)
				k.tile(plate,X*.32,-Z*.13,PALE,K.PAINT)
	if p.type==Route.PLANT:
		var xt:=c+Vector3(.0,.016,-.09)
		for dx:float in [-1.,1.]:
			k.tile(xt+Z*dx*.76,X*(w-.22),-Z*.041,DARK,K.PAINT)
			k.tile(xt+Z*dx*.82,X*(w-.22),-Z*.036,EDGE,K.PAINT)

func deck(k:K,p:Route.Surface,fine:K,hardware:K)->void:
	k.fixture=p.id
	fine.fixture=p.id
	if p.type==Route.TRUSS or p.type==Route.HOIST:structure.steel(k,p)
	else:_roof(k,fine,p)
	_edges(k,p,p.id in Route.MERGE)
	_direction(k,p)
	hardware.fixture=p.id
	_mast(hardware,fine,p)

func prop(k:K,s:Route.Surface,fine:K)->void:
	if s.type!=Route.EXIT:
		plant.make(k,fine,s)
		return
	k.fixture=s.id
	fine.fixture=s.id
	var w:=s.width
	var d:=s.depth
	var c:=s.center
	var base:=c-Y*(s.top-s.bottom)
	var at:=base+Z*(d*.5+.084)
	entrance=at
	k.box(c-Y*.064,Vector3(w+.21,.135,d+.4),DARK)
	k.box(at-Y*.011-Z*1.91,Vector3(w,.081,d+.31),GRAY,K.DECK)
	k.box(at+Y*3.076-Z*2.12,Vector3(w,1.11,d),CASING,K.RIBS)
	k.box(at+Y*1.41-Z*4.137,Vector3(w,2.82,.17),DARK,K.CONCRETE)
	k.box(at+Y*2.656+Z*.23,Vector3(3.43,.12,.42),GRAY)
	k.tile(at+Y*1.352-Z*4.015,X*5.32,Y*2.51,CASING,K.TIN)
	k.tile(at+Y*1.562-Z*3.988,X*5.13,Y*.145,RUST,K.PAINT)
	k.tile(at+Y*.986-Z*3.959,X*2.01,Y*.702,ENAMEL,K.PLATE)
	k.print_tag(at+Y*.986-Z*3.924-X*.136,X*1.22,Y*.405,"05",K.WHITE)
	for x:float in [-1.,1.]:
		k.beam(at+Y*(.986+.154*x)-Z*3.897+X*.592,at+Y*.986-Z*3.897+X*.759,.049,.04,ORANGE,K.GLOW)
	for j in 3:
		var bar:=at-Z*(.89+1.43*j)
		k.box(bar+Y*2.427,Vector3(3.34,.115,.218),DARK)
		k.box(bar+Y*2.359,Vector3(1.81,.048,.143),WINDOW,K.GLOW)
		k.tile(bar+Y*.034,X*3.1,-Z*.067,EDGE,K.METAL)
	for dx:float in [-1.,1.]:
		var wing:=at+X*dx*3.166
		k.box(wing+Y*1.346-Z*1.1,Vector3(3.18,2.69,2.26),CASING,K.RIBS)
		k.box(wing+X*dx*1.57+Y*1.36-Z*2.08,Vector3(.24,2.72,d-.06),GRAY)
		k.box(at+X*dx*1.76+Y*.918-Z*1.16,Vector3(.5,.213,2.46),RUST)
		k.box(at+X*dx*1.77+Y*.054-Z*1.25,Vector3(.59,.17,2.79),DARK)
		k.box(at+X*dx*1.53+Y*1.858-Z*1.49,Vector3(.059,.224,.948),TEAL,K.GLOW)
		k.box(at+X*dx*1.54+Z*.162+Y*1.24,Vector3(.119,2.48,.08),TEAL,K.GLOW)
		k.box(at+X*dx*3.13+Y*1.56,Vector3(1.9,1.33,.14),DARK)
		k.tile(at+X*dx*3.13+Y*1.56+Z*.092,X*1.78,Y*1.21,LIGHT,K.SCREEN)
		var flood:=at+X*dx*2.78+Y*2.83+Z*.111
		k.box(flood,Vector3(.945,.18,.187),DARK)
		k.lamp(flood-Y*.014+Z*.095,.768,LIGHT)
		k.box(flood+Y*.099+Z*.077,Vector3(.987,.052,.339),MID)
		var trim:=at+X*dx*3.13+Z*.112
		k.box(trim+Y*1.56,Vector3(.069,1.27,.048),DARK)
		k.box(trim+Y*1.56,Vector3(1.82,.041,.036),DARK)
		k.box(trim+Y*.825,Vector3(2.07,.096,.261),EDGE)
		k.box(trim+Y*.416,Vector3(1.34,.52,.132),GRAY)
		k.tile(trim+Y*.426+Z*.076,X*1.21,Y*.356,DARK,K.INTAKE,7.)
		k.box(at+X*dx*1.9+Y*1.218+Z*.209,Vector3(.149,2.41,.161),RUBBER)
		k.tile(at+X*dx*1.9+Y*1.21+Z*.311,X*.136,Y*2.21,ORANGE,K.GAUGE,6.)
	k.box(at+X*4.355+Y*1.288+Z*.155,Vector3(.231,.397,.106),DARK)
	k.tile(at+X*4.355+Y*1.348+Z*.222,X*.162,Y*.112,TEAL,K.GLOW)
	_sign(k,at+Y*3.04+Z*.19,4.2,.79,"消防梯",Color("2d302e"),PALE,.448,65.)
	k.tile(at+Z*1.22+Y*.018,X*3.15,-Z*.201,K.AMBER,K.GAUGE,10.)

	var canopy:=at+Y*2.589+Z*.484
	k.rimmed(canopy,Vector3(8.979,.119,.978),GRAY,.038)
	k.box(canopy+Z*.466,Vector3(9.013,.138,.117),DARK)
	k.box(canopy+Z*.451-Y*.076,Vector3(3.23,.039,.092),WINDOW,K.GLOW)
	k.box(at+Y*.043+Z*.433,Vector3(3.241,.087,.783),MID)
	for side:float in [-1.,1.]:k.box(at+X*side*3.172+Y*.103+Z*.182,Vector3(3.149,.221,.379),DARK)
	for dx:float in [-1.,1.]:
		var ledge:=at+X*dx*4.144
		k.beam(ledge+Y*3.423+Z*.076,ledge+Y*2.632+Z*.901,.064,.064,EDGE)
		k.box(ledge+Y*.124+Z*.253,Vector3(1.239,.226,.589),DARK)
		var conduit:=at+X*dx*4.573+Z*.139
		k.pipe(conduit+Y*.14,conduit+Y*3.636,.074,GRAY,K.STAINLESS,8)
		k.box(conduit+Y*3.317,Vector3(.266,.482,.239),GRAY)
		k.tile(conduit+Y*3.322+Z*.13,X*.187,Y*.364,MID,K.RIVETED)
		if quality>0:
			for i in 6:
				var blade:=at+X*dx*3.13+Y*(2.127-.083*i)+Z*.146
				fine.tile(blade,X*1.772,Y*.029-Z*.079,EDGE,K.METAL)
			var docs:=at+X*dx*3.816+Y*1.247+Z*.133
			fine.tile(docs,X*.276,Y*.36,PALE,K.PAINT)
			fine.print_tag(docs+Z*.008+Y*.097,X*.22,Y*.054,"当班人员" if dx>0. else "值班记录",PALE)
			for j in 4:fine.tile(docs+Z*.009-Y*.036*j,X*.199,Y*.011,GRAY,K.PAINT)
			var lockbox:=at+X*dx*2.199+Y*1.269+Z*.136
			fine.rimmed(lockbox,Vector3(.331,.484,.159),DARK,.03)
			fine.tile(lockbox+Z*.09+Y*.074,X*.21,Y*.117,TEAL,K.GLOW)
			fine.tile(lockbox+Z*.094-Y*.113,X*.182,Y*.111,GRAY,K.INTAKE,3.)
			fine.pipe(lockbox-Y*.232,lockbox-Y*1.148,.022,GRAY,K.STAINLESS,6,false)
	if quality>0:
		var ceiling:=at+Y*2.297-Z*3.819
		fine.box(ceiling,Vector3(2.349,.187,.154),DARK)
		fine.tile(ceiling+Z*.081,X*2.123,Y*.101,WINDOW,K.GLOW)
		for i in 4:
			var post:=at-X*(1.937+.713*i)+Y*1.339-Z*3.821
			fine.box(post,Vector3(.639,2.371,.397),GRAY)
			fine.tile(post+Z*.211,X*.537,Y*2.249,Color("52656b"),K.RIVETED)
			fine.tile(post+Z*.218+Y*.814,X*.418,Y*.227,DARK,K.INTAKE,5.)
			fine.box(post+Z*.229+X*.154-Y*.176,Vector3(.071,.211,.054),DARK)

func door(side:float)->K:
	var k:=K.new()
	k.fixture=Route.LAST
	var c:=Vector3(.733*side,1.28,.235)
	k.rimmed(c,Vector3(1.446,2.56,.129),CASING,.04)
	k.tile(c+Z*.082,X*1.35,Y*2.40,ENAMEL,K.TIN)
	k.tile(c+Z*.093+Y*.482,X*.985,Y*.47,WINDOW,K.GLASS)
	k.box(c-X*side*.557+Z*.114-Y*.163,Vector3(.043,.417,.076),EDGE)
	k.tile(c+Y*.018+Z*.104,X*1.21,Y*.044,ORANGE,K.PAINT)
	k.print_tag(c+Z*.102-Y*.283,X*.777,Y*.181,"24 V" if side>0. else "PWR",PALE)
	for j in 5:
		k.box(c+Z*.109-Y*(.76+.058*j),Vector3(1.106,.036,.052),DARK)
	return k
