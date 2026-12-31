## Old Town. From the bridge landing, past the dispensary, under the
## fish hall's sawtooth roof and out into the little dry dock square.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]

# Every piece of street furniture with a footprint lives here. The clear
# sightline from the bridge grazes the fruit cart and two fish counters.
const STREET:=[
	["fruit",-4.6,-1.3,3.0,1.63,1.12,"case"],
	["van",7.3,-2.8,2.18,5.2,2.22,"steel"],
	["cafe",-8.,-7.1,1.0,4.2,3.9,"wall"],
	["bar",-14.8,-14.5,2.4,10.,1.07,"case"],
	["bench",-8.3,-14.9,1.6,3.6,1.12,"case"],
	["cafe",-8.,-22.5,1.,4.6,3.9,"wall"],
	["news",6.4,-12.,6.1,3.,3.65,"wall"],
	["tree",7.3,-18.9,.58,.58,4.6,"wall"],
	["cart",.5,-18.,3.1,1.45,1.1,"steel"],
	["shop",13.,-29.,6.,16.,4.1,"wall"],
	["bins",-3.8,-24.1,2.65,2.1,1.8,"case"],
	["fruit",5.,-27.9,3.25,1.7,1.14,"case"],
	["tree",-7.5,-31.2,.58,.58,4.6,"wall"],
	["car",-.9,-34.,1.94,4.4,1.51,"steel"],
	["pharmacy",-8.25,-42.,7.7,4.,4.2,"wall"],
	["bins",8.3,-40.9,2.8,1.86,1.92,"case"],
	["cart",3.4,-45.4,3.,1.4,1.13,"steel"],

	["stall",-10.8,-53.,4.,7.,3.82,"wall"],
	["fish",-2.4,-51.,4.9,1.7,1.12,"steel"],
	["stall",7.7,-52.2,6.4,5.4,3.82,"wall"],
	["fruit",12.1,-60.,3.24,1.64,1.13,"case"],
	["bins",-.92,-58.2,3.1,1.86,1.86,"case"],
	["fish",-8.3,-62.,5.,1.65,1.1,"steel"],
	["fish",4.6,-64.6,5.2,1.7,1.1,"steel"],
	["stall",-4.45,-70.3,7.5,4.8,3.82,"wall"],
	["cart",10.2,-70.,2.98,1.38,1.13,"steel"],
	["bins",-12.2,-74.3,2.2,2.9,1.87,"case"],
	["fish",-.8,-77.8,5.1,1.65,1.1,"steel"],
	["gate",5.1,-81.5,1.2,4.,5.8,"steel"],
	["gate",11.5,-81.5,1.2,4.,5.8,"steel"],
	["stall",-8.3,-83.2,6.2,4.,3.82,"wall"],

	["cart",-2.1,-88.,3.05,1.47,1.12,"steel"],
	["van",6.1,-92.,2.18,5.2,2.22,"steel"],
	["car",-10.1,-93.5,1.94,4.4,1.51,"steel"],
	["flower",-.45,-96.4,4.4,1.94,1.13,"concrete"],
	["bins",11.5,-99.,2.8,2.1,1.95,"case"],
	["news",-5.7,-104.5,6.7,3.2,3.65,"wall"],
	["cart",6.2,-106.2,3.,1.5,1.13,"steel"],
]

# Keep both fixed returns and the shutter flush with the post faces. The
# last volume is the only one that disappears after the chain lift.
const FENCE_Z:=-79.70
const SHUTTER:=Rect2(5.64,-79.83,5.32,.26)
const HEADER:=AABB(Vector3(5.70,4.92,-83.65),Vector3(5.2,.94,4.58))
const WINGS:=[Rect2(-16.,-79.83,20.62,.26),Rect2(11.98,-79.83,4.02,.26)]
const RETURNS:=[Rect2(-16.,-81.18,.24,1.54),Rect2(15.76,-81.18,.24,1.54)]

static func plan()->Dictionary:
	var blocks:=[]
	for row in STREET:
		var size:=Vector2(row[3],row[4])
		blocks.append({"rect":Rect2(Vector2(row[1],row[2])-size*.5,size),"h":row[5],"type":row[6]})
	for r in WINGS+RETURNS:
		blocks.append({"rect":r,"h":5.42,"type":"concrete"})
	blocks.append({"rect":SHUTTER,"h":5.09,"type":"steel","movable":true})
	return {
		"shutter":true,"fenders":[HEADER],
		"name":"旧城早市","operation":true,"site":16,
		"bounds":Rect2(-16.,-116.,32.,128.),"spawn":Vector3(0.,0.,4.),
		"exit":Vector3(-6.,0.,-114.6),"gate_x":-6.,
		"blocks":blocks,
		"groups":[
			[Vector3(-3.,0.,-14.),Vector3(6.,0.,-16.),Vector3(-10.4,0.,-18.7),Vector3(11.9,0.,-18.9),Vector3(1.,0.,-22.7)],
			[Vector3(-4.,0.,-32.2),Vector3(6.,0.,-34.4),Vector3(-13.8,0.,-42.),Vector3(10.5,0.,-44.),Vector3(-1.6,0.,-47.6)],
			[Vector3(-6.8,0.,-55.),Vector3(8.4,0.,-58.),Vector3(-10.,0.,-66.),Vector3(5.1,0.,-68.),Vector3(2.35,0.,-74.6)],
			[Vector3(-6.2,0.,-89.),Vector3(9.4,0.,-94.),Vector3(-1.4,0.,-100.),Vector3(-11.2,0.,-102.)]
		],
		"snipers":[14],
		"stations":[
			[Vector3(-9.8,0.,-38.85),Vector3(-6.25,0.,-38.85)],
			[Vector3(5.1,0.,-78.35),Vector3(11.5,0.,-78.35)]
		],
		"handles":[
			[Vector3(-9.965,1.37,-39.657),Vector3(-6.25,1.317,-39.563)],
			[Vector3(5.1,1.178,-79.117),Vector3(11.5,1.178,-79.117)]
		],
		"slab":Rect2(-53.,-138.,106.,284.),"ground":"9a8778","sky":"2d3342","horizon":"a48276",
		"sun":"f6dac1","sun_dir":Vector3(.54,.66,-.56),"fog":.0058,"wet":false
	}

var k:Kit

func build(kit:Kit,_layout:Dictionary)->void:
	k=kit
	rich=k.tier>0
	var prev:=k.layer
	k.layer=k.structure
	_street()
	_blocks()
	_hall()
	_separation()
	_port()
	_curb()
	k.layer=prev

var rich:bool
const COAL:="262d32"
const INK:="323f44"
const SEA:="217273"
const MINT:="77aa95"
const JADE:="234e50"
const RED:="b23c26"
const LEMON:="eea333"
const MILK:="eee1be"
const TILE:="c9b39b"
const IRON:="586161"
const STRIPE:="fff0ca"
const WOOD:="935731"
const LAMP:="ffd393"
const DUTY:="89eccb"
const CANVAS:=[RED,"1d7779","ee9e3e","924537","357362",COAL]
const LIME:="75a042"
const LEAF_COL:=["f99752","f2c174","d6d469","f08b68"]

# Streets are laid in bands of red pavers. Long pale kerbs pick out
# the old tram alignment under the restored shopfronts.
func _street()->void:
	for s:float in BOTH:
		k.face(Vector3(s*11.55,.018,-52.),X*8.9,-Z*128.,"ac7460",F.TILE)
		k.face(Vector3(s*7.,.022,-52.),X*.27,-Z*128.,"cfb79c",F.CAST)
		k.face(Vector3(s*6.74,.018,-52.),X*.13,-Z*128.,"66564b",F.GRILLE)
		for j in 16:
			k.face(Vector3(s*6.45,.019,7.-8*j),X*.48,-Z*.85,INK,F.GRILLE)
			k.face(Vector3(s*6.13,.021,4.-8*j),X*.09,-Z*7.26,"e0ba64",F.PAINT)
	# Broad faded zebra crossings just off the ramp and outside the hall.
	for z:float in [-5.,-86.5]:
		for j in 12:
			k.face(Vector3(j*1.04-5.72,.025,z),X*.52,-Z*2.18,"e1d0ae",F.PAINT)
	# House fronts have their own bays and cornice heights. Setbacks
	# break up the canyon and let a few shafts reach the left pavement.
	_house(-1.,12.,-5.,4,1)
	_house(-1.,-5.,-24.8,3,2,7.5)
	_house(-1.,-24.8,-38.,5,3)
	_house(-1.,-38.,-49.,2,4)
	_house(1.,12.,-2.,3,5)
	_house(1.,-2.,-21.,4,6)
	_house(1.,-21.,-37.,3,7,10.)
	_house(1.,-37.,-49.,4,8)
	_house(-1.,-85.,-100.,4,9)
	_house(-1.,-100.,-116.,3,10)
	_house(1.,-85.,-96.,2,11)
	_house(1.,-96.,-109.,4,12)
	_house(1.,-109.,-116.,2,13)
	for s:float in BOTH:
		# The long sides of the hall have an attached loft at the back.
		k.push(Vector3(s*16.,0.,-67.),-s*PI*.5)
		k.box(Y*4.1-Z*3.,Vector3(36.,8.2,6.),"b66b4e",F.CAST)
		k.face(Y*2.4+Z*.013,X*36.,Y*4.8,"91a599",F.TILE)
		k.face(Y*.42+Z*.025,X*36.,Y*.84,JADE,F.TILE)
		for i in 6:
			k.push(X*(i*6.-15.))
			_store(5.85,i+2 if s>0. else i+4)
			k.face(Y*5.87+Z*.03,X*5.35,Y*1.36,INK,F.GRILLE)
			k.pop()
		k.pop()
	# Laundry and wires converge on the old square.
	for j in 3:
		for z:float in [-4.,-28.,-45.,-98.]:
			_wire(Vector3(-16.,9.8+j*.32,z),Vector3(16.,8.4+j*.24,z-6.),1.75+j*.17,.039)
	for line in LINES:
		_wire(line[0],line[1],line[2],.038)

const LINES:=[
	[Vector3(-7.3,7.25,-16.),Vector3(16.,8.5,-17.9),1.4],
	[Vector3(-16.,9.2,-35.5),Vector3(10.,7.3,-29.4),1.36],
	[Vector3(-16.,7.25,-106.),Vector3(16.,7.2,-102.),1.83]
]

const STUCCO:=[ "d3ac82","e2ce98","e3ac8c","c88768","a8baad","dfa980","dfd6b9","a6c2b6","c58466","e4b979","d3d2b7","d98664","cfa587","cab38c" ]

func _house(side:float,a:float,b:float,floors:int,id:int,front:float=16.)->void:
	var w:=a-b
	var deep:=16.-front
	var top:=4.+floors*2.95
	var trim:String=[SEA,"9b4930",JADE,"6f4232"][id%4]
	var bays:=maxi(2,roundi(w/3.46))
	var pitch:=w/bays
	k.push(Vector3(side*front,0.,(a+b)*.5),-side*PI*.5)
	k.box(Vector3(0.,2.,-4.-deep),Vector3(w-.014,4.,8.),"a98469",F.CAST)
	k.box(Vector3(0.,(top+4.)*.5,-(deep+8.)*.5),Vector3(w-.016,top-4.,deep+8.),STUCCO[id],F.CAST)
	k.box(Y*4.07-Z*deep*.5,Vector3(w,.35,deep+1.),MILK,F.CAST)
	k.box(Y*(top-.07),Vector3(w+.16,.37,1.05),MILK,F.CAST)
	k.box(Y*(top-.36),Vector3(w,.11,.75),trim)
	# Pitched barrel tile roofs and occasional roof gardens.
	k.orient(Y*(top+1.1)-Z*(deep+9.)*.25,Basis(X,.36))
	k.box(Vector3.ZERO,Vector3(w+.17,.25,(deep+10.7)*.53),"aa4b32",F.RIB)
	k.pop()
	if id%3==0:
		k.cylinder(Vector3(w*.23,top+2.,-3.),1.12,2.9,"999b8a",10,F.INOX)
		k.beam(Y*top-X*2.,Y*(top+3.7)-X*2.,.067,.067,COAL)
		k.box(Y*(top+3.55)-X*2.,Vector3(1.47,.06,.06),COAL)
	# Inset retail occupies the ground floor.
	if id!=2:
		var count:=maxi(1,roundi(w/6.6))
		for i in count:
			k.push(X*((i-(count-1)*.5)*w/count))
			_store(w/count,id+i)
			k.pop()
	else:_cafe()
	for j in floors:
		for i in bays:
			var u:=i*17+j*5+id
			var at:=Vector3((i-(bays-1)*.5)*pitch,5.61+j*2.95,.016)
			k.push(at)
			_window(trim,u,j<2)
			k.pop()
		if j%2==0:
			var x:float=(bays*.5-1.)*pitch*(1. if (id+j/2)%2==0 else -1.)
			k.push(Vector3(x,4.33+j*2.95,.016))
			_balcony(pitch*1.89,trim,id+j)
			k.pop()
	# Deep flanks exposed at the two corners.
	if deep>0.:
		for s:float in BOTH:
			k.push(X*s*w*.5-Z*deep*.5,s*PI*.5)
			for j in floors:
				for i in 2:
					k.push(Vector3((i-.5)*deep*.5,5.61+j*2.95,.02))
					_window(trim,i+j+id,true)
					k.pop()
			k.pop()
	k.box(Vector3(-w*.5+.17,top*.5,.135),Vector3(.115,top,.12),trim,F.ENAMEL)
	k.pop()

func _window(trim:String,id:int,near:bool)->void:
	k.face(Vector3.ZERO,X*1.98,Y*2.06,trim)
	k.face(Z*.017,X*1.73,Y*1.82,"3d575d" if id%5 else "7c8b83",F.GLASS)
	k.face(Z*.032,X*.085,Y*1.92,MILK)
	k.face(Y*.55+Z*.036,X*1.78,Y*.07,MILK)
	if near or rich:
		k.box(Y*-1.+Z*.12,Vector3(2.17,.15,.34),MILK,F.CAST)
		if id%4==1:
			k.face(X*.44+Z*.03,X*.75,Y*1.71,"ded0b7",F.GRILLE)
		if id%5<2:
			for s:float in BOTH:
				k.box(X*(s*1.17)+Z*.063,Vector3(.38,1.96,.13),trim,F.GRILLE)
		elif id%5==3:
			k.box(X*.56-Y*.72+Z*.31,Vector3(.86,.54,.55),"c2baa5",F.ENAMEL)
			k.face(X*.62-Y*.72+Z*.59,X*.56,Y*.42,IRON,F.GRILLE)
			if rich:k.ring(X*.62-Y*.72+Z*.6,.143,.17,MILK,10)

func _balcony(w:float,trim:String,id:int)->void:
	k.box(Z*.69,Vector3(w,.17,1.47),MILK,F.CAST)
	k.box(Z*1.38+Y*.99,Vector3(w,.103,.11),trim)
	k.box(Z*1.36+Y*.28,Vector3(w,.29,.12),trim)
	for i in (19 if rich else 9):
		k.face(Vector3(w*(float(i)/(18 if rich else 8)-.5),.68,1.39),X*.066,Y*.84,trim)
	for s:float in BOTH:
		k.box(X*s*(w*.5-.036)+Z*.68+Y*.57,Vector3(.088,1.,1.36),trim,F.GRILLE)
	if id%3!=0:
		var p:=X*(w*.3*(1. if id%2 else -1.))+Z*.88
		k.box(p+Y*.34,Vector3(1.37,.64,.47),"ac5131")
		for i in 5:
			k.box(p+X*(i-2)*.27+Y*(.81+.13*((i+id)%3)),Vector3(.35,.57,.38),"568043" if i%2 else "879a34",F.LEAF)
	if id%2:
		_awning(Y*2.49,w,1.62,CANVAS[id%6],false)

# Shop types alternate between lowered steel blinds and dark glass with
# projecting signboards. The emblems are cut out of painted tin.
func _store(w:float,id:int)->void:
	var color:String=CANVAS[id%6]
	k.face(Y*1.87+Z*.024,X*(w-.32),Y*3.76,INK)
	k.face(Y*1.56+Z*.043,X*(w-.61),Y*3.03,"536263" if id%3 else "ad9a81",F.ROLLER if id%3 else F.GLASS)
	k.face(Y*.29+Z*.054,X*(w-.61),Y*.53,JADE,F.TILE)
	for j in 3:
		k.box(Vector3((j-1)*(w*.5-.24),1.65,.087),Vector3(.116,3.3,.15),IRON,F.INOX)
	k.box(Y*3.5+Z*.191,Vector3(w-.28,.85,.38),color,F.ENAMEL)
	k.face(Y*3.85+Z*.4,X*(w-.48),Y*.054,MILK)
	if id%3==0:
		for j in 4:
			k.face(Vector3((j-1.5)*w*.217,1.35,.069),X*.059,Y*2.68,MILK)
		k.face(Y*1.42+Z*.076,X*(w-.61),Y*.123,color)
	if id%3!=2:
		_awning(Y*3.27,w-.26,1.73,color,id%2==1)
	elif rich:
		k.face(Y*1.04+Z*.056,X*(w-.61),Y*.091,IRON)
	if id%2:
		k.push(Vector3(w*.5-.41,3.52,.95),-PI*.5)
		k.box(Vector3.ZERO,Vector3(1.45,1.43,.23),color,F.ENAMEL)
		for s in 2:
			k.push(Vector3.ZERO,s*PI)
			_badge(Z*.126,id%3)
			k.pop()
		k.pop()

func _badge(p:Vector3,icon:int)->void:
	k.ring(p,.54,.59,MILK,16)
	match icon:
		0: # Cup
			k.face(p-Y*.07,X*.51,Y*.32,MILK)
			k.ring(p+X*.25-Y*.023,.1,.142,MILK,10)
			k.face(p-Y*.305,X*.62,Y*.039,MILK)
			for i in 2:k.face(p+Y*.25+X*(i-.5)*.14,X*.056,Y*.16+X*.045,MILK)
		1: # Fish
			k.tri(p-X*.35-Y*.18,p+X*.054,p-X*.35+Y*.18,MILK)
			k.face(p+X*.11,X*.32-Y*.183,X*.32+Y*.183,MILK)
			k.face(p+X*.23+Z*.008,X*.05,Y*.05,INK)
		2:
			# Two citrus leaves on a fruit.
			k.ring(p-Y*.068,.013,.292,MILK,12)
			k.face(p+X*.139+Y*.284,X*.112-Y*.08,X*.186+Y*.144,MILK)
			k.face(p-X*.141+Y*.288,X*.205-Y*.117,X*.102+Y*.092,MILK)

func _awning(at:Vector3,w:float,d:float,color:String,striped:bool)->void:
	var tip:=Z*d-Y*(d*.293)
	k.push(at)
	k.orient(tip*.5,Basis(X,.285))
	k.box(Vector3.ZERO,Vector3(w,.062,d*1.044),color,F.FAIR)
	if striped:
		var n:=roundi(w/.74)
		for j in n:
			var p:=X*(j-(n-1)*.5)*w/n
			k.face(p+Y*.035,X*(w*.46/n),-Z*d*1.044,MILK)
			k.face(p-Y*.035,X*(w*.46/n),Z*d*1.044,MILK)
	k.pop()
	k.box(tip-Y*.098,Vector3(w,.222,.057),color,F.FAIR)
	k.face(tip-Y*.165+Z*.032,X*w,Y*.024,MILK)
	for s:float in BOTH:
		var p:=X*s*(w*.5-.11)
		k.beam(p-Y*(d*.48),p+tip,.055,.08,IRON)
	k.pop()

func _wire(a:Vector3,b:Vector3,sag:float,size:float)->void:
	var last:=a
	for i in 6:
		var t:=(i+1.)/6.
		var p:=a.lerp(b,t)-Y*(4.*t*(1.-t)*sag)
		k.beam(last,p,size,size,COAL)
		last=p

func _laundry(a:Vector3,b:Vector3,sag:float)->void:
	for i in 9:
		var t:=.035+i*.98/a.distance_to(b)
		var c:String=[RED,"efc577",MILK,"587f9b","367877","ee9a81"][i%6]
		var p:=a.lerp(b,t)-Y*(4.*t*(1.-t)*sag)
		k.orient(p,Basis(Y,atan2(a.z-b.z,b.x-a.x))*Basis(Z,-.166+i*.018)*Basis(X,sin(i)*.24))
		if i%3==0:
			k.box(-Y*.65,Vector3(.79,1.35,.038),c,F.FAIR)
			k.face(-Y*1.16+Z*.029,X*.79,Y*.117,STRIPE)
		else:
			k.box(-Y*.41,Vector3(.54,.82,.073),c,F.FAIR)
			k.box(-Y*.17,Vector3(.86,.27,.088),c,F.FAIR)
		k.pop()

func _cafe()->void:
	k.face(Y*1.82-Z*8.48,X*19.8,Y*3.64,"365756",F.TILE)
	k.face(Y*3.888-Z*4.25,X*19.8,Z*8.48,"81543a",F.RIB)
	k.face(Y*.034-Z*4.25,X*19.8,-Z*8.48,"ddbd86",F.TILE)
	k.box(Y*3.61,Vector3(19.82,.62,.45),JADE)
	for i in 5:
		var x:=(i-2)*3.93
		k.box(Vector3(x,3.78,-4.24),Vector3(.18,.25,8.46),WOOD)
		_awning(X*x+Y*3.53,3.85,1.73,"d26937",true)
		_pendant(Vector3(x,3.7,-3.77),1.03,LEMON)
		k.push(Vector3(x,1.9,-8.45))
		if i==0 or i==4:
			k.face(Vector3.ZERO,X*3.58,Y*2.45,WOOD,F.ENAMEL)
			k.face(Z*.022,X*3.29,Y*2.23,"455c63",F.GLASS)
			k.face(Z*.038,X*.12,Y*2.44,MILK)
		else:
			k.face(Vector3.ZERO,X*3.48,Y*2.58,COAL)
			for j in 3:
				k.box(Vector3(0.,.95-j*.61,.19),Vector3(3.52,.107,.36),WOOD)
			for j in (21 if rich else 7):
				var p:=Vector3((j%7-3)*.43,1.05-(j/7)*.61,.21)
				var h:=.22+.067*((i+j)%4)
				k.box(p+Y*h*.5,Vector3(.23,h,.23),CANVAS[(i+j)%6])
				k.face(p+Y*h*.55+Z*.12,X*.21,Y*.095,MILK)
		k.pop()
	k.push(X*-7.48+Y*3.59+Z*1.34,-PI*.5)
	k.box(Vector3.ZERO,Vector3(1.68,1.67,.25),JADE,F.ENAMEL)
	for i in 2:
		k.push(Vector3.ZERO,PI*i)
		_badge(Z*.14,0)
		k.pop()
	k.pop()

func _pendant(p:Vector3,d:float,c:String)->void:
	k.beam(p,p-Y*d,.038,.038,COAL)
	var foot:=p-Y*d
	k.tube(foot,foot-Y*.24,.11,c,10 if rich else 6,F.ENAMEL,false,.365)
	k.cylinder(foot-Y*.25,.33,.057,LAMP,10 if rich else 6,F.LIT)
	k.halo(foot-Y*.28,LAMP,.52)

func _blocks()->void:
	for row in STREET:
		var at:=Vector3(row[1],0.,row[2])
		var w:float=row[3]
		var d:float=row[4]
		var h:float=row[5]
		k.push(at)
		match row[0]:
			"tree":_tree(Vector3.ZERO,1.07)
			"cafe":
				k.box(Y*h*.5,Vector3(w,h,d),"e4b077",F.CAST)
				k.box(Y*1.52,Vector3(w+.03,2.96,d+.034),JADE,F.ENAMEL)
				k.face(X*.532+Y*1.79,-Z*(d-.36),Y*2.08,WOOD)
				k.face(X*.544+Y*1.8,-Z*(d-.53),Y*1.89,"455755",F.GLASS)
				k.face(X*.555+Y*1.73,-Z*.12,Y*2.,MILK)
				for s:float in BOTH:
					k.push(Z*s*d*.5,PI if s<0. else 0.)
					k.face(Y*1.82+Z*.03,X*.81,Y*1.47,WOOD)
					k.face(Y*1.82+Z*.04,X*.69,Y*1.32,"213931")
					k.push(Y*1.84+Z*.05)
					k.orient(Vector3.ZERO,Basis.IDENTITY.scaled(Vector3.ONE*.48))
					_badge(Vector3.ZERO,0)
					k.pop()
					k.pop()
					k.pop()
			"bar","bench":
				k.box(Y*(h-.095)*.5,Vector3(w-.12,h-.095,d-.15),"8f462b",F.RIB)
				k.box(Y*(h-.061),Vector3(w,.122,d),WOOD)
				k.face(X*(w*.5-.035)+Y*.84,-Z*(d-.17),Y*.08,"ebb962")
				if row[0]=="bar":
					for j in 4:
						k.push(Vector3(.35,h,(j-1.5)*2.3))
						k.cylinder(Y*.136,.128,.25,MILK,8)
						if rich:
							k.box(Y*.15-Z*.46,Vector3(.37,.3,.37),IRON,F.INOX)
							k.cylinder(Y*.354-Z*.46,.115,.117,COAL,8)
						k.pop()
				else:
					for s:float in BOTH:
						k.box(X*s*.62+Y*.61,Vector3(.26,.38,d-.18),"9b7b53")
						k.box(X*s*.65+Y*.56,Vector3(.25,.14,d-.17),"be5d35")
			"shop":
				k.box(Y*2.+X*.034,Vector3(w-.068,4.,d-.01),STUCCO[7],F.CAST)
				for s:float in BOTH:
					k.push(Z*s*d*.5,PI if s<0. else 0.)
					_store(w,4)
					k.pop()
			"pharmacy":_pharmacy()
			"gate":_post(w,d,h)
			"news","stall":_kiosk(w,d,h,row[0]=="news",int(absf(at.z)))
			"van","car":_vehicle(w,d,h,row[0]=="van",at.z<-80.)
			"flower":
				k.box(Y*.44,Vector3(w,.88,d),"bfac90",F.TILE)
				for j in 9:
					var p:=Vector3((j-4)*.46,.954,.095*sin(j))
					k.box(p-Y*.067,Vector3(.456,.31,1.64),LIME if j%3 else "417135",F.LEAF)
					if rich:
						for n in 9:
							var center:=p+Vector3(.135*sin(n),.121,(n-4)*.173)
							k.box(center,Vector3(.204,.167,.133),"6f9c34" if (j+n)%3 else LEAF_COL[(j+n)%4],F.LEAF)
			"bins":_stack(w,d,h)
			"fruit","cart","fish":_counter(w,d,h,row[0],int(absf(at.x)+absf(at.z)))
		k.pop()

func _pharmacy()->void:
	k.box(Y*2.04-Z*.14,Vector3(7.67,4.08,3.72),"efe3cb",F.TILE)
	k.box(Y*.37,Vector3(7.7,.74,4.),SEA,F.TILE)
	k.box(Y*3.53,Vector3(7.85,.93,4.21),"1d7163",F.ENAMEL)
	k.box(Y*4.08,Vector3(8.2,.2,4.6),MILK)
	k.push(Z*2.)
	for s:float in BOTH:
		k.box(X*s*3.68+Y*1.87,Vector3(.33,2.62,.1),SEA)
	k.face(Vector3(0.,1.73,-.253),X*6.78,Y*2.35,INK)
	# A row of boxed remedies remains visible below the half shutter.
	for j in 14:
		var p:=Vector3((j-6.5)*.44,.89,-.19)
		var h:=.264+(j%3)*.106
		k.box(p+Y*h*.5,Vector3(.37,h,.106),MILK)
		k.face(p+Y*h*.48+Z*.061,X*.37,Y*.093,RED if j%4 else SEA)
	k.box(Y*.821,Vector3(6.92,.164,.47),MILK,F.INOX)
	k.box(Y*2.297-Z*.14,Vector3(6.98,1.63,.089),"82baa9",F.ROLLER)
	k.box(Y*1.48-Z*.105,Vector3(6.98,.1,.112),JADE)
	k.face(Y*2.65-Z*.078,X*6.93,Y*.126,SEA)
	k.box(Y*3.07+Z*.29,Vector3(7.91,.079,1.),JADE)
	k.face(Y*3.035+Z*.31,X*6.6,Z*.23,DUTY,F.LIT)
	for i in 3:
		k.push(Vector3((i-1)*2.65,3.55,.12))
		k.face(Vector3.ZERO,X*.68,Y*.226,DUTY,F.LIT)
		k.face(Z*.004,X*.226,Y*.68,DUTY,F.LIT)
		k.pop()
	k.push(Vector3(3.57,4.34,.62))
	k.box(Vector3.ZERO,Vector3(1.56,1.56,.246),JADE)
	k.face(Z*.133,X*1.21,Y*.399,DUTY,F.LIT)
	k.face(Z*.135,X*.399,Y*1.21,DUTY,F.LIT)
	k.halo(Z*.17,DUTY,.66)
	k.pop()
	# Red emergency handset, cradles, numeric keypad and coiled cord.
	k.layer=k.background
	k.push(Vector3(-1.55,1.37,.055))
	k.box(Vector3.ZERO,Vector3(.64,.91,.24),"c44427",F.ENAMEL,.037)
	k.box(X*.095+Z*.126,Vector3(.322,.642,.038),INK)
	k.face(Vector3(.099,.198,.151),X*.253,Y*.132,"8dab96",F.GLASS)
	for i in 12:
		k.box(Vector3(.095+(i%3-1)*.088,.019-i/3*.083,.159),Vector3(.065,.052,.025),MILK)
	k.box(Vector3(-.165,0.,.232),Vector3(.115,.546,.112),COAL,F.RUBBER,.034)
	for s:float in BOTH:
		k.box(Vector3(-.165,s*.22,.19),Vector3(.187,.149,.201),COAL,F.RUBBER,.042)
	_wire(Vector3(-.19,-.263,.177),Vector3(.14,-.454,.192),.41,.026)
	_status(X*.18+Y*.382+Z*.138)
	k.pop()
	k.push(Vector3(2.,1.38,.046))
	k.box(Vector3.ZERO,Vector3(.763,1.01,.245),SEA,F.ENAMEL)
	k.box(Z*.141,Vector3(.634,.856,.099),MILK,F.ENAMEL)
	k.face(Y*.219+Z*.195,X*.413,Y*.172,IRON,F.GRILLE)
	k.box(-Y*.098+Z*.236,Vector3(.261,.327,.16),INK)
	k.box(-Y*.063+Z*.34,Vector3(.328,.11,.103),RED)
	_status(X*.214-Y*.341+Z*.212)
	k.layer=k.structure
	k.pop()
	k.pop()
	for i in [1,2,3]:
		k.push(Vector3.ZERO,i*PI*.5)
		var d:=1.74 if i==2 else 3.84
		var w:=6.35 if i==2 else 2.68
		k.push(Z*d)
		k.box(Y*1.94,Vector3(w,1.82,.1),JADE)
		k.face(Y*1.945+Z*.065,X*(w-.17),Y*1.61,"749e8e",F.ROLLER)
		k.face(Y*1.29+Z*.077,X*(w-.18),Y*.082,MILK)
		k.face(Y*2.849+Z*.081,X*w,Y*.114,SEA)
		k.pop()
		k.pop()

func _status(p:Vector3)->void:
	k.box(p,Vector3(.118,.118,.047),COAL)
	k.tube(p+Z*.026,p+Z*.049,.041,DUTY,8,F.LIT)

func _post(w:float,d:float,h:float)->void:
	k.box(Y*h*.5,Vector3(w-.023,h,d-.06),JADE,F.RIB)
	k.box(Y*.34,Vector3(w,.68,d),IRON,F.CAST)
	k.push(Z*d*.5)
	k.layer=k.background
	k.box(Y*1.43,Vector3(.703,1.382,.164),COAL,F.ENAMEL)
	k.box(Y*1.412+Z*.081,Vector3(.585,1.2,.087),SEA,F.ENAMEL)
	k.face(Y*.904+Z*.128,X*.543,Y*.104,LEMON,F.CAUTION)
	k.box(Y*1.477+Z*.178,Vector3(.329,.51,.162),INK)
	# A dark lens until the pharmacy relay actually makes contact.
	k.box(Y*1.878+Z*.145,Vector3(.19,.125,.075),COAL)
	k.tube(Y*1.878+Z*.18,Y*1.878+Z*.20,.055,"642e21",8,F.ENAMEL)
	k.box(Y*3.66+Z*.19,Vector3(.715,.54,.42),IRON,F.ENAMEL,.04)
	k.tube(Y*3.66+Z*.395,Y*3.66+Z*.456,.208,COAL,12,F.INOX)
	k.tube(Y*3.66+Z*.44,Y*3.66+Z*.48,.091,IRON,6,F.INOX)
	for s:float in BOTH:
		k.beam(Vector3(s*.179,3.54,.362),Vector3(s*.179,2.01,.33),.027,.029,COAL)
		k.box(Vector3(s*.33,1.34,.236),Vector3(.059,.902,.108),INK,F.INOX)
	k.face(Y*2.45+Z*.016,X*.784,Y*.146,LEMON,F.CAUTION)
	k.layer=k.structure
	k.pop()

func _kiosk(w:float,d:float,h:float,news:bool,id:int)->void:
	var c:String=[RED,SEA,"cc773a",JADE][id%4]
	k.box(Y*h*.5,Vector3(w-.14,h-.09,d-.14),"cbac87",F.TILE)
	k.box(Y*.43,Vector3(w,.86,d),c,F.TILE)
	k.box(Y*(h-.194),Vector3(w+.55,.365,d+.53),c,F.ENAMEL)
	k.box(Y*h,Vector3(w+.69,.072,d+.67),MILK,F.CAST)
	for i in 4:
		var width:=d if i%2 else w
		k.push(Vector3.ZERO,i*PI*.5)
		k.push(Z*(w if i%2 else d)*.5)
		k.face(Y*2.-Z*.063,X*(width-.33),Y*2.83,INK)
		k.face(Y*2.-Z*.054,X*(width-.48),Y*2.62,"535d5d" if i%2 else "928973",F.ROLLER)
		k.box(Y*.885,Vector3(width-.072,.13,.18),IRON,F.INOX)
		k.box(Y*3.231,Vector3(width-.073,.2,.172),JADE)
		k.face(Y*1.06-Z*.042,X*(width-.5),Y*.087,c)
		if i%2==0:
			if news:
				_awning(Y*3.35,width+.15,1.43,c,true)
				for j in 5:
					var p:=Vector3((j-2)*.66,1.656,-.035)
					k.face(p,X*.613,Y*.958,MILK)
					k.face(p+Y*.237+Z*.004,X*.521,Y*.289,CANVAS[j])
					k.face(p-Y*.158+Z*.005,X*.521,Y*.322,IRON,F.GRILLE)
			elif rich:
				k.face(Y*2.35-Z*.041,X*1.43,Y*.65,c)
				k.text("%02d"%([52,53,70,83].find(id)+1),Y*2.35-Z*.033,.456,MILK)
		if rich:
			k.box(X*(width*.5-.1)+Y*1.92,Vector3(.162,3.24,.118),c)
		k.pop()
		k.pop()


func _wheel(p:Vector3,s:float,r:float)->void:
	k.tube(p-X*(s*r*.52),p,r,"252325",10 if rich else 6,F.RUBBER)
	k.tube(p,p+X*(s*.042),r*.62,"acaa96",8 if rich else 5,F.INOX)
	if rich:k.tube(p+X*(s*.04),p+X*(s*.08),r*.245,IRON,6,F.INOX)

# Narrow delivery vans and a compact five-door. Windows are folded
# trapezoids, their rakes continue into the two rear quarter panels.
func _vehicle(w:float,d:float,h:float,van:bool,reverse:bool)->void:
	var paint:String=(MILK if van else "752e25") if !reverse else ("427a75" if van else "a5afb2")
	var waist:=1.08 if van else .92
	var cab:=d*.5-(.64 if van else 1.1)
	var rake:=.36 if van else .56
	var back:=-d*.5+(.17 if van else .5)
	var bottom:=Vector3(0.,waist,cab)
	var wind:=Vector3(0.,h-waist,-rake)
	k.push(Vector3.ZERO,PI if reverse else 0.)
	k.box(Y*.326,Vector3(w-.14,.238,d-.24),COAL)
	k.box(Y*(.157+waist*.5),Vector3(w-.09,waist-.314,d-.097),paint,F.ENAMEL,.085 if rich else 0.)
	k.box(Y*(h-.051)+Z*(cab-rake+back)*.5,Vector3(w-.127,.102,cab-back-rake+.12),paint,F.ENAMEL)
	k.face(bottom+wind*.5,X*(w-.16),wind,INK,F.GLASS)
	k.face(Vector3(0.,(h+waist)*.5,back),-X*(w-.116),Y*(h-waist),paint if van else INK,F.RIB if van else F.GLASS)
	for s:float in BOTH:
		k.push(X*s*(w*.5-.065))
		k.face(Vector3(0.,(h+waist)*.5,(back+cab-rake)*.5),-Z*s*(cab-rake-back),Y*(h-waist-.057),paint if van else INK,F.ENAMEL if van else F.GLASS)
		var low:=Vector3(0.,waist,cab-rake)
		if s>0.:k.tri(low,bottom+wind,bottom,INK,F.GLASS)
		else:k.tri(low,bottom,bottom+wind,INK,F.GLASS)
		k.beam(bottom,bottom+wind,.11,.116,paint)
		if van:
			k.face(Vector3(s*.006,(h+waist)*.5,cab-rake-.54),-Z*s*1.02,Y*(h-waist-.126),INK,F.GLASS)
			k.face(Vector3(s*.008,1.43,-.97),-Z*s*2.45,Y*.183,"e29136",F.PAINT)
			k.face(Vector3(s*.008,1.27,-.97),-Z*s*2.45,Y*.074,RED,F.PAINT)
		for z:float in [back+.054,cab-rake-1.12]:
			k.box(Vector3(0.,(h+waist)*.5,z),Vector3(.084,h-waist,.125),paint)
		for sign_z:float in BOTH:
			var p:=Vector3(s*.069,.357,sign_z*d*.326)
			_wheel(p,s,.357)
		k.box(Vector3(s*.092,waist+.098,cab-.22),Vector3(.23,.145,.16),COAL)
		k.box(Vector3(.0,waist-.11,cab-rake-.86),Vector3(.133,.059,.225),IRON,F.INOX)
		k.pop()
		k.push(Z*s*d*.5,0. if s>0 else PI)
		k.box(Y*.423-Z*.074,Vector3(w-.04,.225,.188),INK,F.RUBBER)
		k.box(Y*.524+Z*.034,Vector3(.515,.187,.044),"326d87",F.ENAMEL)
		if s>0.:
			k.face(Y*.783-Z*.03,X*(w-.981),Y*.244,COAL,F.GRILLE)
		for edge:float in BOTH:
			k.box(Vector3(edge*(w*.5-.324),.787,-.084),Vector3(.4,.201,.157),MILK if s>0 else RED,F.ENAMEL)
			if rich:k.face(Vector3(edge*(w*.5-.45),.786,.008),X*.083,Y*.196,LEMON)
		k.pop()
	if van:
		for s:float in BOTH:
			k.box(Vector3(w*.245*s,1.627,back-.015),Vector3(w*.363,.722,.104),INK,F.GLASS)
		k.box(Vector3(0.,1.586,back-.066),Vector3(.064,h-waist,.101),IRON)
		k.box(Vector3(0.,1.029,back-.061),Vector3(.371,.101,.14),COAL)
	k.pop()

func _stack(w:float,d:float,h:float)->void:
	for j in 3:
		var c:String=[IRON,"987249",SEA][j]
		var p:=Y*((j+.5)*h/3.)
		k.box(p,Vector3(w-.112,h/3.-.012,d-.096),c,F.GRILLE)
		k.box(p+Y*(h/6.-.05),Vector3(w,.092,d),c,F.ENAMEL)
		for s:float in BOTH:
			k.face(p+Z*s*(d*.5-.035),X*s*.33,Y*.13,COAL)
			k.face(p+X*s*(w*.5-.042),-Z*s*.33,Y*.13,COAL)
	for s:float in BOTH:
		k.box(Vector3(w*.294*s,h*.5,0.),Vector3(.065,h+.014,d+.02),MILK,F.RUBBER)
	if rich:
		for j in 2:
			k.face(Vector3(w*.42*(1. if j%2 else -1.),h*.74,d*.5-.029),X*.123,Y*.248,LEMON)
			k.face(Vector3(0.,h*.5+j*.067,d*.5-.036),X*(w-.12),Y*.028,MILK)

func _counter(w:float,d:float,h:float,mode:String,id:int)->void:
	var fish:=mode=="fish"
	var cart:=mode=="cart"
	var color:String=JADE if fish else (RED if id%2 else SEA)
	k.box(Y*.567,Vector3(w-.182,.743,d-.096),color,F.RIB if cart else F.TILE)
	k.box(Y*.903,Vector3(w,.107,d),IRON if fish else WOOD,F.INOX if fish else F.ENAMEL)
	if !cart:
		for s:float in BOTH:
			k.face(Vector3(0.,.757,s*(d*.5-.034)),X*s*(w-.211),Y*.082,MILK)
			for i in 3:
				k.box(Vector3(w*(i-1)*.461,.591,s*(d*.5-.042)),Vector3(.083,.571,.104),IRON if fish else WOOD)
			k.face(Vector3(0.,.497,s*(d*.5-.033)),X*s*.57,Y*.248,JADE)
			k.face(Vector3(0.,.509,s*(d*.5-.028)),X*s*.384,Y*.053,MILK)
	k.box(Y*.235,Vector3(w-.083,.135,d),INK)
	if cart:
		for s:float in BOTH:
			for t:float in BOTH:
				_wheel(Vector3(s*(w*.5-.068),.242,t*(d*.5-.226)),s,.242)
			k.beam(Vector3(w*.5-.56,.49,s*d*.34),Vector3(w*.5,1.061,s*d*.34),.087,.084,IRON)
		k.box(Vector3(w*.5-.038,1.038,0.),Vector3(.087,.087,d*.82),COAL,F.RUBBER)
		k.box(Y*.998,Vector3(w-.127,.137,d-.19),"b89463",F.RIB)
		for s:float in BOTH:
			k.box(Vector3(w*s*.29,.7,0.),Vector3(.067,.82,d-.043),MILK,F.RUBBER)
			k.face(Vector3(0.,.598,s*(d*.5-.036)),X*s*.55,Y*.41,MILK)
			k.face(Vector3(0.,.693,s*(d*.5-.024)),X*s*.46,Y*.126,color)
		return
	var cols:=5 if fish else 4
	var span:=(w-.09)/cols
	for j in cols:
		k.push(X*(j-(cols-1)*.5)*span)
		var c:String=[LEMON,"dc5028","9dac33","f8b931","69a33f"][(j+id)%5]
		k.box(Y*.963,Vector3(span-.031,.152,d-.086),"8eb5b2" if fish else "b3814a",F.TILE if fish else F.GRILLE)
		k.box(Y*1.011,Vector3(span-.112,.066,d-.18),MILK if fish else "7a4c21")
		if !rich and !fish:
			k.layer=k.background
			for i in 9:
				var at:=Vector3((i%3-1)*.212,1.076+.029*sin(i),(i/3-1)*.35)
				k.box(at,Vector3(.186,.168,.291),Color(c).lightened(.105*absf(sin(i+j))),F.LEAF)
			k.layer=k.structure
		if rich:
			for i in (4 if fish else 12):
				if fish:
					var p:=Vector3(.04*sin(i),1.094,(i-1.5)*.335)
					k.push(p,.18+.17*sin(i+j))
					var skin:=IRON if (i+j)%3 else "bc7354"
					k.tube(-X*.327,X*.08,.109,skin,6,F.INOX,true,.071)
					k.tube(X*.08,X*.24,.072,skin,6,F.INOX,false,.024)
					k.tube(X*.24,X*.344,.025,skin,4,F.INOX,true,.114)
					k.box(Vector3(-.237,.109,.024),Vector3(.042,.026,.035),COAL)
					k.pop()
				else:
					var p:=Vector3((i%3-1)*.213,1.073+.017*cos(i),(i/3-1.5)*.322)
					var ripeness:=Color(c).lightened(.084+.085*sin(i+j))
					k.tube(p-Y*.059,p+Y*.043,.082,ripeness,5,F.LEAF,false,.102)
					k.tube(p+Y*.043,p+Y*.098,.102,ripeness,5,F.LEAF,false,.032)
					k.face(p+Y*.096,X*.069,-Z*.063,JADE,F.LEAF)
					if i%3==0:k.face(p+Y*.138,X*.112+Y*.066,-Z*.083,"4e7642",F.LEAF)
		k.face(Y*.96+Z*(d*.5-.031),X*.157,Y*.105,MILK)
		k.pop()
	if fish:return
	# Street umbrellas are clipped to the counter, away from the gun line.
	var pole:=Vector3(w*.39,0.,0.)
	k.beam(pole+Y,pole+Y*3.48,.062,.067,MILK)
	k.push(pole+Y*3.42)
	for j in 12:
		var a:=Z.rotated(Y,j*PI/6.)*2.04-Y*.711
		var b:=Z.rotated(Y,(j+1)*PI/6.)*2.04-Y*.711
		var c:String=RED if id%2 else SEA
		if j%2:c=MILK
		k.tri(Vector3.ZERO,a,b,c,F.FAIR)
		k.tri(Vector3.ZERO,b,a,c,F.FAIR)
		k.face((a+b)*.5-Y*.094,b-a,Y*.191,c,F.FAIR)
		if rich:k.beam(-Y*.042,a-Y*.031,.036,.036,IRON)
	k.pop()

# The cast iron hall has staggered light wells. The south-facing
# sheets stop short of each truss, leaving sharp shafts of sunlight.
func _hall()->void:
	for j in 7:
		k.push(Z*(-49.-j*6.))
		k.box(Y*6.94,Vector3(32.7,.18,.26),JADE)
		for s:float in BOTH:
			var heel:=Vector3(s*16.,6.91,0.)
			var crest:=Y*11.47
			k.beam(heel,crest,.33,.22,JADE)
			k.beam(heel-X*s*3.07,heel-Y*2.9,.17,.17,SEA)
			k.box(X*s*16.+Y*3.58,Vector3(.29,7.16,.34),JADE)
			if j<6:
				# Offset the roof gaps between the two slopes.
				var length:=4.25 if s>0. else 5.9
				var center:=(heel+crest)*.5+Y*.163-Z*3.
				k.orient(center,Basis(Z,-.278*s))
				k.box(Vector3.ZERO,Vector3(16.85,.128,length),"85877c",F.RIB)
				if rich:
					for i in 5:
						k.box(X*(i-2)*3.36-Y*.126,Vector3(.16,.19,6.),SEA)
				k.pop()
			if rich or j%2==0:
				for i in 5:
					var p:=heel.lerp(crest,i*.2)
					var q:=heel.lerp(crest,(i+1)*.2)
					var r:=Vector3(q.x,6.94,0.)
					k.beam(p,r,.106,.091,SEA)
					k.beam(q,r,.119,.114,JADE)
			if j<6:
				_pendant(Vector3(6.2*s,6.91,0.),2.11 if j!=5 else .86,RED)
				k.box(Vector3(s*9.4,6.79,-3.),Vector3(.129,.163,6.),SEA)
		if j in [0,6]:
			k.push(Vector3.ZERO,PI if j==6 else 0.)
			_pediment()
			k.pop()
		k.pop()
	k.push(Vector3(8.3,0.,-79.5))
	k.box(Vector3(0.,5.49,-1.99),Vector3(8.,.62,4.48),JADE,F.RIB)
	k.box(Y*5.47+Z*.25,Vector3(7.91,.77,.55),SEA,F.ENAMEL)
	k.face(Y*5.792+Z*.54,X*7.83,Y*.053,MILK)
	for s:float in BOTH:
		k.box(Vector3(s*2.56,2.58,-.014),Vector3(.121,5.16,.206),INK,F.INOX)
		k.box(Vector3(s*2.19,5.47,.542),Vector3(1.5,.067,.076),LAMP,F.LIT)
		k.halo(Vector3(s*2.19,5.32,.631),LAMP,.54)
		k.face(Vector3(0.,.042,-1.06+s*.64),X*5.21,-Z*.134,LEMON,F.CAUTION)
	k.pop()

func _pediment()->void:
	k.box(Y*6.53,Vector3(32.16,.686,.84),RED,F.ENAMEL)
	k.face(Y*6.78+Z*.43,X*31.71,Y*.077,MILK)
	for s:float in BOTH:
		var heel:=Vector3(s*16.27,6.92,.19)
		var crest:=Vector3(0.,11.6,.19)
		k.beam(heel,crest,.49,.34,RED)
		k.beam(heel+Y*.23,crest+Y*.23,.64,.071,MILK)
		k.beam(Vector3(s*14.4,6.27,.18),Vector3(s*16.,4.56,.18),.21,.29,RED)
		for i in 10:
			var x:=(i+.5)*1.49
			var height:=4.34-x*.285
			k.face(Vector3(s*x,7.01+height*.5,.22),X*1.417,Y*height,"699992",F.GLASS)
			k.box(Vector3(s*(x+.713),7.01+height*.5,.24),Vector3(.077,height,.087),JADE)
	# The clock has stopped at the morning's evacuation.
	var p:=Y*8.51+Z*.36
	k.tube(p,p+Z*.346,1.89,JADE,24,F.ENAMEL)
	k.tube(p+Z*.346,p+Z*.41,1.62,MILK,24)
	k.push(p+Z*.424)
	for i in 12:
		k.orient(Vector3.ZERO,Basis(Z,PI*i/6.))
		k.face(Y*1.317,X*.092,Y*.29,INK)
		k.pop()
	k.beam(Y*-.055,Y*.39-X*.82,.081,.165,JADE)
	k.beam(Y*-.076,Y*1.02+X*.55,.066,.096,COAL)
	k.pop()

# The public hall ends at the two outer walls. Separate pieces turn back
# around the stalls so that the barrier still reads from the square.
func _separation()->void:
	for r:Rect2 in WINGS+RETURNS:
		var p:=r.get_center()
		k.push(Vector3(p.x,0.,p.y),PI*.5 if r.size.y>r.size.x else .0)
		var width:=maxf(r.size.x,r.size.y)
		k.box(Y*.625,Vector3(width,1.25,.26),"8c8780",F.CAST)
		k.box(Y*1.27,Vector3(width,.12,.30),"a29f95",F.CAST)
		k.box(Y*1.343,Vector3(width,.052,.145),JADE,F.INOX)
		# Folded steel kick plates behind the mesh catch rounds just
		# above the concrete plinth. Leave the upper diamonds open.
		k.box(Y*1.515,Vector3(width,.388,.238),"526060",F.RIB)
		k.box(Y*1.734,Vector3(width,.068,.267),IRON,F.INOX)
		k.box(Y*5.32,Vector3(width,.20,.228),JADE,F.ENAMEL)
		var spans:=ceili(width/2.17)
		for i in spans+1:
			var x:=(float(i)/spans-.5)*width
			k.box(Vector3(x,3.05,.0),Vector3(.109,4.68,.155),JADE,F.INOX)
			k.box(Vector3(x,1.519,.0),Vector3(.113,.38,.261),INK,F.INOX)
			k.box(Vector3(x,.57,.0),Vector3(.175,1.14,.293),IRON,F.CAST)
			if rich:
				for y:float in [1.53,4.98]:
					k.box(Vector3(x,y,.0),Vector3(.16,.13,.186),IRON,F.INOX)
		# Clip every diagonal to its frame. Real steel wire, no transparent
		# sorting or screen-aligned fence texture on the low graphics tier.
		var step:=.235 if rich else .355
		var rise:=3.95
		for side:float in BOTH:
			for j in ceili((width+rise)/step):
				var x0:=j*step-width*.5-rise
				var lo:=maxf(.0,-width*.5-x0)
				var hi:=minf(rise,width*.5-x0)
				if hi-lo<.02:continue
				var a:=Vector3((x0+lo)*side,1.32+lo,.015*side)
				var b:=Vector3((x0+hi)*side,1.32+hi,.015*side)
				k.beam(a,b,.021,.022,"566967",F.INOX)
		k.pop()
	k.box(Vector3(8.3,.032,FENCE_Z),Vector3(5.21,.044,.402),IRON,F.INOX)
	k.box(Vector3(8.3,.058,FENCE_Z),Vector3(5.21,.018,.145),INK,F.GRILLE)

var _blind:MeshInstance3D
var _seal:MeshInstance3D
var _locks:MeshInstance3D
var _chains:MeshInstance3D
var _bar:MeshInstance3D
var _strip:MeshInstance3D
var _drying:Array[MeshInstance3D]=[]
var _sunbeams:ShaderMaterial

func _part(root:Node3D,label:String,draw:Kit,paint:Material)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=label
	piece.mesh=draw.background.mesh()
	piece.material_override=paint
	piece.layers=2|16
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(piece)
	return piece

func animate(root:Node3D,_data:Dictionary,paint:Material,tier:int)->void:
	var rig:=Kit.new()
	rig.layer=rig.background
	rig.box(Y*2.545,Vector3(5.22,5.09,.254),"994336",F.ROLLER)
	_blind=_part(root,"MarketShutter",rig,paint)
	_blind.position=Vector3(8.3,.0,FENCE_Z)
	# The rubber foot and its fasteners translate without stretching.
	rig=Kit.new()
	rig.layer=rig.background
	rig.box(Y*.058,Vector3(5.24,.116,.29),COAL,F.RUBBER)
	rig.box(Y*.183,Vector3(5.19,.145,.31),IRON,F.INOX)
	for side:float in BOTH:
		rig.face(Y*.19+Z*.158*side,X*side*5.12,Y*.099,LEMON,F.CAUTION)
	for i in 12:
		rig.box(Vector3(.448*(i-5.5),.172,.162),Vector3(.048,.048,.033),INK,F.INOX)
	_seal=_part(root,"DropSeal",rig,paint)
	rig=Kit.new()
	rig.layer=rig.background
	# A mechanical stop remains across the threshold until its limit pin
	# withdraws, even once there is a glimpse of daylight under the curtain.
	rig.box(Y*1.01,Vector3(5.21,.142,.12),INK,F.ENAMEL)
	for side:float in BOTH:
		rig.face(Y*1.01+Z*.063*side,X*side*5.19,Y*.103,LEMON,F.CAUTION)
	_bar=_part(root,"SafetyRail",rig,paint)
	_bar.position=Vector3(8.3,.0,FENCE_Z-.224)
	rig=Kit.new()
	rig.layer=rig.background
	for x:float in [5.1,11.5]:
		rig.box(Vector3(x,1.178,-79.177),Vector3(.5,.116,.12),LEMON,F.ENAMEL,.027)
		for side:float in BOTH:
			var p:=Vector3(x+.179*side,1.212,-79.176)
			rig.beam(p,p+Y*1.32,.024,.024,INK,F.INOX)
			for i in (15 if tier>0 else 10):
				var pitch:=.080 if tier>0 else .12
				var r:=p+Y*(.057+i*pitch)
				var axis:=X if i%2==0 else Z
				for edge:float in BOTH:
					rig.box(r+Y*pitch*.45*edge,Vector3(.068,.018,.055),IRON,F.INOX)
					rig.box(r+axis*.024*edge,Vector3(.017,pitch,.018),IRON,F.INOX)
	_chains=_part(root,"PullChains",rig,paint)
	rig=Kit.new()
	rig.layer=rig.background
	for x:float in [5.1,11.5]:
		rig.tube(Vector3(x,1.878,-79.297),Vector3(x,1.878,-79.282),.052,DUTY,10,F.LIT)
		rig.box(Vector3(x,2.638,-79.457),Vector3(.32,.05,.068),DUTY,F.LIT)
	_locks=_part(root,"PoweredInterlocks",rig,paint)
	rig=Kit.new()
	rig.layer=rig.background
	for j in 9:
		rig.box(Vector3((j-4)*.526,.073,.0),Vector3(.47,.009,.034),"f4dcab",F.LIT)
	_strip=_part(root,"SillLamps",rig,paint)
	_strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strip.position=Vector3(8.3,.0,FENCE_Z)
	drive_gate(false,.0,.0)
	var original:=k
	for line in LINES:
		k=Kit.new()
		k.layer=k.background
		_laundry(line[0],line[1],line[2])
		var clothes:=MeshInstance3D.new()
		clothes.mesh=k.background.mesh()
		clothes.material_override=paint
		clothes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(clothes)
		_drying.append(clothes)
	k=original
	if tier>0:_skylight(root)

func drive_gate(powered:bool,rise:float,tension:float)->void:
	if not _blind:return
	var f:=smoothstep(.0,1.,rise)
	_blind.position.y=f*4.92
	_blind.scale.y=(5.09-_blind.position.y)/5.09
	_seal.position=_blind.position
	_bar.scale.x=1.-smoothstep(.834,1.,rise)*.998
	_bar.position.x=5.698+2.605*_bar.scale.x
	_bar.visible=rise<1.
	_locks.visible=powered
	_strip.visible=rise>.025
	_strip.scale.x=maxf(.004,f)
	_chains.position.y=-.108*tension

func react(step:int,complete:bool)->void:
	# Galleries and already-completed checkpoint loads have no lift clock.
	drive_gate(step>0 or complete,1. if step>1 or complete else .0,.0)

func seek(time:float)->void:
	if not _blind:return
	if _sunbeams:_sunbeams.set_shader_parameter("drift",time)
	for j in _drying.size():
		var a:Vector3=LINES[j][0]
		var b:Vector3=LINES[j][1]
		var sag:float=LINES[j][2]
		var delta:=b-a
		var mid:=.035+3.92/delta.length()
		var hinge:=a+delta*mid-Y*(4.*mid*(1.-mid)*sag)
		var tangent:=(delta-Y*(4.*(1.-2.*mid)*sag)).normalized()
		var angle:=.178*sin(time*1.53+j*3.)+.075*sin(3.36*time+j)
		var turn:=Basis(tangent,angle)
		_drying[j].transform=Transform3D(turn,hinge-turn*hinge)


func _tree(p:Vector3,factor:float)->void:
	k.push(p)
	var trunk:=Vector3(.06,3.33*factor,.05)
	k.tube(Vector3.ZERO,trunk,.31,"664334",7,F.RUBBER,false,.204)
	k.tube(Vector3.ZERO,Y*.94,.312,"e1ceb6",7,F.CAST,false,.295)
	for i in (8 if rich else 6):
		var side:=X.rotated(Y,2.4*i+.43)
		var cap:=trunk+factor*(Y*(1.59+.57*(i%4))+side*(2.28-i*.21))
		var joint:=trunk+side*.95+Y*(.56*factor)
		k.tube(trunk,joint,.16,"684536",5,F.RUBBER,false,.125)
		if rich:k.tube(joint,cap,.123,"503529",5,F.RUBBER,false,.048)
		var color:String=["466d39","8b9f3e","5f862d","749544"][i%4]
		_crown(cap,1.62*factor,color,i)
		if rich:
			_crown(cap+side*1.28*factor-Y*.178,.88*factor,color,i+1)
			_crown(cap+Y*.76*factor,.99*factor,"9dab46" if i%2 else "7c9e35",i-1)
	k.pop()

func _crown(p:Vector3,r:float,c:String,id:int)->void:
	var n:=8 if rich else 5
	for i in n:
		var a:=(i+.0)*TAU/n
		var b:=(i+1.)*TAU/n
		var q:=Vector3(cos(a),sin(a*2.+id)*.18,sin(a))*r
		var t:=Vector3(cos(b),sin(b*2.+id)*.18,sin(b))*r
		k.tri(p+q,p+Y*r*.73,p+t,c,F.LEAF)
		k.tri(p+t,p-Y*r*.69,p+q,"436536",F.LEAF)
		if rich:
			var at:=p+(q+t)*.47
			for j in 2:
				var v:=Vector3(.11,-.34,j*.65-.23)*r
				var u:=Vector3(.24,.08,.14)*r
				k.tri(at-u,at+u,at+v,c,F.LEAF)
				k.tri(at+u,at-u,at+v,c,F.LEAF)

func _port()->void:
	for p:Vector3 in [Vector3(-16.,0.,-1.),Vector3(16.,0.,-6.),Vector3(16.,0.,-42.),
			Vector3(-16.,0.,-47.5),Vector3(-16.,0.,-92.),Vector3(16.,0.,-103.),
			Vector3(5.,0.,-116.7),Vector3(-12.2,0.,-117.)]:
		_tree(p,.92)
	# Rear barrier at the bridge landing. Farther back the towers and
	# saddles follow the same spacing as on the span.
	k.box(Vector3(0.,.24,12.31),Vector3(32.,.48,.63),TILE,F.CAST)
	for j in 16:
		k.box(Vector3(j*2.-15.,.84,12.25),Vector3(.091,.96,.09),JADE)
	k.box(Vector3(0.,1.265,12.25),Vector3(32.,.103,.145),SEA)
	k.box(Vector3(0.,.774,12.245),Vector3(32.,.079,.077),JADE)
	k.layer=k.background
	k.box(Vector3(0.,6.05,29.),Vector3(35.,1.06,8.6),SEA,F.ENAMEL)
	k.box(Vector3(0.,5.66,28.95),Vector3(35.42,.279,8.94),MILK)
	for j in 7:
		var x:=(j-3)*5.2
		k.box(Vector3(x,2.84,28.),Vector3(.6,5.49,3.32),MILK,F.CAST)
		k.box(Vector3(x,1.73,26.47),Vector3(1.32,3.38,2.32),SEA)
		k.box(Vector3(x,2.1,26.4),Vector3(1.38,1.29,2.38),JADE,F.GLASS)
	for z:float in [49.,127.]:
		for s:float in BOTH:
			k.box(Vector3(s*19.8,17.,z),Vector3(2.55,34.,3.05),RED,F.RIB)
			k.box(Vector3(s*19.8,31.,z),Vector3(2.61,1.91,3.14),MILK)
		for y:float in [17.,26.]:
			k.box(Vector3(0.,y,z),Vector3(38.,2.04,2.8),RED)
	for s:float in BOTH:
		var last:=Vector3(s*19.8,34.,49.)
		for i in 12:
			var t:=(i+1.)/12.
			var p:=Vector3(s*19.8,34.-t*(1.-t)*108.,49.+t*78.)
			k.beam(last,p,.38,.38,RED)
			if rich:k.beam(p,p*Vector3(1.,0.,1.),.086,.086,MILK)
			last=p
		k.beam(Vector3(s*19.8,34.,49.),Vector3(s*16.,1.,14.),.43,.43,RED)
		k.box(Vector3(18.*s,.67,84.),Vector3(1.21,1.31,127.),TILE,F.CAST)
	k.layer=k.structure
	# A public pedestrian wicket under the crane rail, separate from the
	# vehicle gate inside the hall. Keep both leaves folded past the posts.
	for s:float in BOTH:
		var width:=19.55 if s>0. else 7.55
		k.push(Vector3(-6.+s*2.45,0.,-116.27))
		var center:=X*s*width*.5
		k.box(center+Y*.58,Vector3(width,1.16,.49),TILE,F.CAST)
		k.box(center+Y*1.177,Vector3(width,.13,.58),JADE)
		for j in roundi(width/.38):
			k.box(X*s*(.34+j*.38)+Y*2.04,Vector3(.075,1.86,.075),JADE)
		k.box(center+Y*2.81,Vector3(width,.128,.14),JADE)
		k.box(Y*2.1,Vector3(.65,4.2,.64),JADE,F.RIB)
		k.box(Y*.62,Vector3(.81,1.24,.81),TILE,F.CAST)
		k.box(Y*3.39+Z*.355,Vector3(.49,.167,.11),LAMP,F.LIT)
		k.box(Y*1.44-Z*1.47,Vector3(.245,2.88,2.45),SEA,F.RIB)
		k.box(Y*1.02-Z*1.47,Vector3(.268,.21,2.48),LEMON,F.CAUTION)
		k.pop()
	k.push(Vector3(-6.,0.,-116.25))
	k.box(Y*4.17,Vector3(5.96,.97,1.18),SEA,F.ENAMEL)
	k.text("船坞平台",Y*4.178+Z*.608,.452,MILK,3.8)
	k.box(Y*4.7,Vector3(6.33,.16,1.45),MILK,F.CAST)
	k.face(Y*.032,X*4.28,-Z*.18,LEMON,F.CAUTION)
	for s:float in BOTH:
		k.box(Vector3(3.63*s,.39,-10.),Vector3(.59,.78,18.),TILE,F.CAST)
		k.face(Vector3(3.16*s,.035,-10.),X*.119,-Z*17.,LEMON,F.PAINT)
	k.pop()
	k.layer=k.background
	k.face(Vector3(0.,-.35,-190.),X*260.,-Z*104.,"25575c",F.SEA)
	_dock()
	for s:float in BOTH:
		k.push(Vector3(s*19.4,0.,-132.),s*.24)
		for j in 2:
			var d:=j*11.03
			for n:float in BOTH:k.beam(Vector3(n*4.,0.,-d),Vector3(n*2.16,11.,-d),.71,1.18,RED)
			k.box(Vector3(0.,10.9,-d),Vector3(7.94,1.26,1.46),RED)
		k.box(Vector3(0.,11.41,-5.5),Vector3(4.87,1.26,13.8),RED)
		k.box(Vector3(0.,13.91,-4.75),Vector3(4.0,3.85,6.65),LEMON,F.RIB)
		k.box(Vector3(-1.16*s,13.41,-1.12),Vector3(2.39,2.93,2.43),MILK)
		k.box(Vector3(-1.16*s,13.73,-1.05),Vector3(2.45,1.28,2.54),INK,F.GLASS)
		var peak:=Vector3(-s*17.6,26.,-13.5)
		for j:float in BOTH:
			k.beam(Vector3(1.83*s,14.2,-5.6+j*1.1),peak+Z*j,.52,.51,RED)
			k.beam(Vector3(3.8*s,19.,-4.+j),peak+Z*j,.103,.096,COAL)
		k.beam(Vector3(0.,15.2,-5.6),Vector3(3.8*s,19.,-4.),.518,.52,RED)
		k.beam(peak,peak-Y*13.,.089,.089,COAL)
		k.box(peak-Y*13.,Vector3(1.27,1.38,1.1),LEMON,F.CAUTION)
		k.pop()
	# Hazy skyline on the far bank.
	for i in 16:
		var h:=12.+float((i*23)%29)
		var p:=Vector3((i-7.5)*11.7,h*.5-1.,-217.-(i%3)*9.)
		k.box(p,Vector3(10.58,h,9.23),"667a7d",F.CAST)
		k.face(p+Z*4.66,X*8.76,Y*(h-1.65),"405966",F.GRILLE)
		if rich:
			for level in floori(h/3.1):
				k.face(Vector3(p.x,1.14+level*3.05,p.z+4.69),X*8.92,Y*.74,"a4aba9")
		if rich:k.box(p+Y*h*.5,Vector3(5.1,3.4,6.4),"546369")
	k.layer=k.structure

func _dock()->void:
	# A little pilot launch lies across the end of the jetty.
	k.push(Vector3(-3.8,0.,-144.),.19)
	k.box(Y*.36,Vector3(17.84,1.83,5.54),INK,F.ENAMEL)
	k.box(Y*1.18,Vector3(18.21,.216,5.79),LEMON,F.ENAMEL)
	k.box(Y*1.49,Vector3(18.26,.413,5.81),JADE,F.RIB)
	k.box(Y*2.87+X*1.67,Vector3(9.17,2.35,4.43),MILK,F.ENAMEL)
	k.box(Y*4.69+X*.78,Vector3(5.38,1.88,3.91),RED)
	k.box(Y*4.739+X*.78,Vector3(5.43,1.04,3.96),INK,F.GLASS)
	k.box(Y*5.661+X*.78,Vector3(5.94,.211,4.29),MILK,F.ENAMEL)
	k.box(Y*4.38+X*4.55,Vector3(1.25,3.65,2.4),INK)
	k.box(Y*5.61+X*4.55,Vector3(1.29,.589,2.44),RED)
	k.box(Y*7.,Vector3(.147,3.81,.12),MILK)
	k.box(Y*8.44,Vector3(1.7,.117,.133),MILK)
	for j in 6:
		k.face(Vector3(-1.89+j*1.46,2.89,2.235),X*1.18,Y*.95,INK,F.GLASS)
		k.ring(Vector3((j-2.5)*3.05,1.16,2.94),.29,.51,COAL,10,F.RUBBER)
	if rich:
		for j in 13:
			k.box(Vector3((j-6)*1.47,2.19,2.79),Vector3(.079,1.1,.079),MILK)
		k.box(Vector3(0.,2.71,2.79),Vector3(17.91,.076,.076),MILK)
		for s:float in BOTH:
			k.beam(Vector3(0.,8.61,0.),Vector3(s*5.,2.,0.),.043,.043,COAL)
	k.pop()
	for s:float in BOTH:
		for i in 4:
			k.push(Vector3(-6.+s*3.68,0.,-119.4-i*5.73))
			k.cylinder(Y*1.033,.161,.714,LEMON,8)
			k.cylinder(Y*1.317,.213,.162,INK,8)
			k.pop()
		k.box(Vector3(s*18.,1.14,-200.),Vector3(117.,2.7,9.2),IRON,F.CAST)

# Litter collects at the curb and behind parked vehicles. Painted paper
# corners, leaf shadows and cast iron drain covers sit flush with the road.
func _curb()->void:
	k.layer=k.background
	for p:Vector3 in [Vector3(3.12,0.,1.12),Vector3(-3.83,0.,-27.44),Vector3(.6,0.,-46.8),Vector3(-4.7,0.,-85.9),Vector3(4.8,0.,-98.4)]:
		k.push(p)
		k.cylinder(Y*.027,.55,.02,"574d45",14,F.GRILLE)
		k.cylinder(Y*.044,.44,.013,"685f51",14,F.GRILLE)
		for j in 6:k.face(X*(j-2.5)*.119+Y*.055,X*.038,-Z*.479,INK)
		k.pop()
	if rich:
		for p:Vector3 in [Vector3(-3.9,0.,-1.),Vector3(6.1,0.,-17.1),Vector3(-7.7,0.,-30.7),Vector3(13.3,0.,-42.7),Vector3(-10.,0.,-95.),Vector3(5.7,0.,-113.)]:
			for j in 104:
				var seed:=j*23.413+p.x
				var q:=p+Vector3(sin(seed*27.)*4.9,.041+.004*cos(seed),cos(seed*3.)*5.)
				var c:String=["b7924f","8f8933","ae823b","79462e"][j%4]
				var u:=X.rotated(Y,seed)*(.032+.024*absf(sin(seed)))
				var v:=Z.rotated(Y,seed)*.074
				k.tri(q-u-v,q-u+v,q+u,c,F.LEAF)
				k.tri(q+u+v,q+u-v,q-u,c,F.LEAF)
		for p:Vector3 in [Vector3(2.5,0.,-4.18),Vector3(-9.2,0.,-37.),Vector3(9.37,0.,-73.),Vector3(-4.3,0.,-101.)]:
			for i in 3:
				k.push(p+Vector3(sin(i*17.)*1.21,.049+i*.002,cos(i*17.)*.574),i+1.37)
				k.face(Vector3.ZERO,X*.369,-Z*.511,"e2d4b6")
				k.face(Y*.001-Z*.11,X*.278,-Z*.16,IRON)
				k.face(Y*.001+Z*.093,X*.291,-Z*.149,"927b62")
				k.pop()
	k.layer=k.structure

# A soft ribbon of illuminated dust follows each slot of the east roof.
# Two depth slices share a draw and fade at the eye and at the pavement.
func _skylight(root:Node3D)->void:
	var shaft:=Kit.new()
	var ray:=Vector3(.54,.66,-.56)/.66
	for i in 5:
		for s:float in BOTH:
			var z:=-55.-6.*i+.42*s
			var a:=Vector3(1.65,10.81,z)
			var b:=Vector3(14.6,7.08,z)
			var tip:=a-ray*(a.y-.21)
			var base:=b-ray*(b.y-.21)
			shaft.quad(tip,base,b,a,Vector3.BACK,Color.WHITE)
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float drift;
varying vec3 pos;
void vertex() {
	pos=VERTEX;
}
void fragment() {
	float near_eye=length(CAMERA_POSITION_WORLD-pos);
	float width=smoothstep(.0,.078,UV.x)*smoothstep(.0,.078,1.-UV.x);
	float fade=(1.-smoothstep(.43,1.,UV.y))*smoothstep(.0,.076,UV.y);
	float distance_fade=smoothstep(.82,4.,near_eye)*(1.-smoothstep(18.,53.,near_eye));
	float light=.82+.21*sin(91.*UV.x+.24*sin(drift))+.084*sin(239.*UV.x);
	float brace=smoothstep(.014,.112,abs(fract(UV.x*4.+.52)-.5));
	ALBEDO=vec3(1.,.782,.469);
	ALPHA=.083*distance_fade*fade*width*light*brace;
}
"""
	_sunbeams=ShaderMaterial.new()
	_sunbeams.shader=shader
	var node:=MeshInstance3D.new()
	node.name="Skylights"
	node.mesh=shaft.structure.mesh()
	node.material_override=_sunbeams
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
