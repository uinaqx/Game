## Seven, lower logistics. The first two sight lines line up with the dry
## warehouse upstairs. Beyond the damaged elbow, follow the curved overhead
## chain around two cold rooms. Each room has a fast lane and a service lane.
extends RefCounted
const K=preload("res://world/fabric.gd")
const F=K.Finish
const Bay=preload("res://world/inner_bay.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const HALL_H:=11.73
const PORT_Z:=[-7.8,-3.19,-35.15,-38.]

static func plan()->Dictionary:
	return {
		"bounds":Rect2(-11.,-46.,22.,52.),"spawn":Vector3(.0,.0,4.),"gate_x":.0,
		"ceiling":HALL_H,"cam_y":3.91,
		"rows":[
			# Recognition marks for the silent close-up. Do not move the elbow.
			[-4.3,-.7,5.7,2.5,2.72,"container"],
			[5.,-1.,3.1,1.55,1.16,"case"],
			[6.,-7.,4.,3.2,3.9,"vent"],
			[-3.4,-7.,2.3,1.4,1.16,"case"],
			# East bend and dispatch belt split around tall crate shelving.
			[-4.95,-16.7,13.7,8.2,8.1,"cold"],
			[6.12,-16.08,1.75,6.66,5.42,"shelf"],
			[5.95,-22.34,4.63,1.31,1.077,"belt"],
			[-6.2,-23.36,3.9,1.31,1.077,"belt"],
			# The next module overhangs the catwalk, narrowing into the west bend.
			[5.1,-29.95,13.4,6.92,8.1,"cold"],
			[-6.1,-29.81,1.75,5.37,5.42,"shelf"],
			[-3.66,-37.76,3.73,1.31,1.077,"belt"],
			[2.15,-38.50,1.75,5.95,5.42,"shelf"],
			[6.84,-40.77,3.13,1.56,1.16,"case"]
		],
		"patrol":[
			[[.5,-3.84],[-8.88,-3.84],[-8.88,-8.29],[-8.88,-3.84]],
			[[1.32,-9.32],[-4.84,-9.32],[-8.73,-10.76],[1.52,-10.76]],
			[[9.27,-6.48],[9.27,-24.1],[-.1,-24.1],[9.27,-24.1]],
			[[-8.1,-35.22],[-8.1,-42.97],[9.34,-42.97],[9.34,-34.89],[4.77,-34.89],[4.77,-42.97],[-8.1,-42.97]]
		],
		"ports":PORT_Z.duplicate(),"holes":[],
		"line":[[1.,1.],[1.,-9.34],[3.08,-11.43],[2.94,-21.77],[.43,-22.16],[-3.55,-25.35],[-3.55,-34.56],[-.4,-36.25],[-.4,-42.4],[-1.43,-45.04]]
	}

const WALL:="919a93"
const PLASTER:="c1c5b7"
const BRUSH:="848e88"
const RACK:="6d776e"
const INK:="222b2a"
const JOINT:="131a19"
const RAIL:="394443"
const BOLT:="c4c8bc"
const IVORY:="e4e3d0"
const SEAL:="823c33"
const CHERRY:="a6493e"
const DRAB:="53695f"
const MOSS:="445843"
const FROST:="d8ebe8"
const PORCELAIN:="fff2d2"
const READY:="c2edcc"
const LENS:="ff7254"
var k:K

func build(kit:K,layout:Dictionary)->void:
	k=kit
	var previous:=k.layer
	var rack_id:=0
	var belt_id:=0
	for row in layout.blocks:
		var c:Vector2=row.rect.get_center()
		var size:Vector2=row.rect.size
		k.layer=k.structure
		k.push(Vector3(c.x,0.,c.y))
		match row.type:
			"cold":_room(size.x,size.y,row.h,c.x<0.)
			"shelf":
				_shelf(size.x,size.y,row.h,rack_id)
				rack_id+=1
			"belt":
				_belt(size.x,size.y,row.h,belt_id)
				belt_id+=1
		k.pop()
	k.layer=k.structure
	_lane()
	_perimeter()
	_gantry()
	k.layer=previous

# Insulated cold stores are deliberately very different on either side.
# A freight lift and extractor bank face arrivals. The second side opens
# onto the glass windows of the specimen wash.
func _room(w:float,d:float,h:float,first:bool)->void:
	var side:=1. if first else -1.
	var tone:=MOSS if first else SEAL
	var clad:="aab3a9" if first else "9da29b"
	# Keep a solid spine between the glazed workrooms. Four thin returns
	# close the box without a second opaque face behind the glass.
	k.box(Y*h*.5,Vector3(w-.15,h,.23),clad,F.TILE)
	for end:float in SIDES:
		k.box(X*(end*(w*.5-.147))+Y*h*.5,Vector3(.146,h,d-.15),clad,F.TILE)
	k.box(Y*.292,Vector3(w-.025,.584,d-.025),INK,F.RUBBER,.056)
	k.box(Y*(h-.164),Vector3(w,.332,d),RAIL,F.ENAMEL)
	k.box(Y*4.675,Vector3(w+.047,.251,d+.047),RAIL)
	for back:bool in [false,true]:
		k.push(Z*(d*.5)*(-1. if back else 1.),PI if back else .0)
		var s:=side*(-1. if back else 1.)
		var length:=w-4.17
		var sort_window:=first==back
		# One upper dispatch loft overlooks the known A07 elbow. Around the
		# corner the sheltered lower windows follow the travelling cases.
		if sort_window:
			var width:=length-.914
			var reveal:=Rect2(-s*1.971-width*.5,1.087,width,2.045)
			Bay.reveal(k,w-.15,.0,h,-.076,reveal,clad,F.TILE)
			Bay.reveal(k,w-.11,.549,3.271,-.069,reveal,tone,F.ENAMEL)
			_sorting(reveal,first)
		else:
			if first:
				var reveal:=Rect2(-2.934,5.144,9.182,2.496)
				Bay.reveal(k,w-.15,.0,h,-.076,reveal,clad,F.TILE)
				_dispatch_loft(reveal)
			else:k.face(Y*h*.5-Z*.077,X*(w-.15),Y*h,clad,F.TILE)
			k.face(Y*1.91-Z*.069,X*(w-.11),Y*2.721,tone,F.ENAMEL)
		k.face(Y*3.358-Z*.061,X*(w-.11),Y*.036,tone)
		k.box(Y*.68-Z*.017,Vector3(w-.17,.12,.094),BRUSH,F.INOX)
		k.box(Y*4.498-Z*.028,Vector3(w-.17,.037,.106),INK)
		# An enamel cart arrow echoes the bend below it. Reserve the A07
		# stencil and the damaged paint for the two story landmarks.
		k.push(X*(s*(w*.5-2.032)))
		if not back:
			k.face(Y*2.121-Z*.057,X*2.822,Y*1.945,"a8b5a4" if first else "b89c86",F.PAINT)
			k.face(Y*2.12-Z*.051,X*2.731,Y*1.837,"97a795" if first else "b69681",F.PAINT)
			for i in 2:
				var tip:=X*s*(.936-i*.828)+Y*2.146-Z*.042
				for up:float in SIDES:
					k.face(tip-X*s*.352+Y*up*.298,X*.704-Y*.596*s*up,Y*.227,INK,F.PAINT)
			k.face(Y*.944-Z*.018,X*2.59,Y*.139,BRUSH,F.GRILLE)
		else:
			k.text("07" if first else "04",Y*2.22-Z*.056,.628,IVORY,1.521)
			k.face(Y*1.662-Z*.058,X*1.495,Y*.044,PLASTER)
			k.text("样本转运" if first else "样本冷藏",Y*1.39-Z*.052,.202,IVORY,1.314)
		for m in [-1.,1.]:
			k.box(X*(m*1.586)+Y*2.41-Z*.033,Vector3(.066,3.926,.124),RAIL)
		k.pop()
		if sort_window:
			_panel(X*(s*(w*.5-3.442))+Y*1.569)
		else:
			k.push(X*(-s*1.19))
			_hatch(4.288,3.817,"B07" if first else "P4")
			k.pop()
			_panel(X*(-s*3.926)+Y*1.618)
			_hose(X*(-s*5.305)+Y*1.842)
		# The overhead truss must never become an invisible obstacle.
		k.box(Vector3(.0,4.908,.027),Vector3(w-.224,.226,.397),BRUSH,F.STEEL)
		k.box(Vector3(.0,4.861,.181),Vector3(w-.179,.104,.205),INK,F.STEEL)
		_tube_light(Vector3(-s*1.273,4.419,.341),3.373,PORCELAIN if first else FROST,.0)
		if back:
			_glazing(Y*6.341+Z*.04,w-.813,2.272,10,not first)
		elif first:
			k.push(X*(-4.814))
			_fanbank(3.892,true)
			k.pop()
		else:_fanbank(w,false)
		# Exposed seam bolts, corner angles and inspection tags.
		for m:float in SIDES:
			var p:=X*((w*.5-.141)*m)
			k.box(p+Y*2.379-Z*.016,Vector3(.23,4.735,.147),RAIL,F.STEEL)
			k.box(p+Y*6.332,Vector3(.24,3.117,.179),BRUSH,F.STEEL)
			k.face(p+Y*.947+Z*.061,X*.178,Y*.654,"b8b7a1",F.CAUTION)
			k.layer=k.fine
			for y in [.262,.468,1.361,2.917,4.126,4.348]:
				_pin(p+Y*y+Z*.066,.027)
			k.layer=k.structure
		k.pop()
	# A different face leads the player round the corner of each room.
	k.push(X*(side*w*.5),side*PI*.5)
	var len:=d-.38
	k.box(Y*.85-Z*.019,Vector3(len,1.396,.116),DRAB if first else RAIL,F.ENAMEL)
	k.face(Y*1.513+Z*.045,X*len,Y*.053,IVORY)
	k.face(Y*1.646-Z*.069,X*len,Y*.067,tone)
	k.face(Y*4.151-Z*.068,X*len,Y*.431,tone,F.GRILLE)
	k.face(Y*3.849-Z*.068,X*len,Y*.046,tone)
	for i in 4:
		var width:=len/4.
		var x:float=(i-1.5)*width
		k.box(Vector3(x,.524,.068),Vector3(width-.053,.327,.075),INK,F.RUBBER)
		k.box(Vector3(x,.573,.104),Vector3(width-.14,.033,.029),BRUSH,F.INOX)
		k.box(Vector3(x,2.652,-.04),Vector3(width-.052,1.729,.116),PLASTER if i!=1 else BRUSH,F.ENAMEL,.015)
		k.face(Vector3(x,2.96,.025),X*(width-.216),Y*.472,RAIL,F.GRILLE)
		k.face(Vector3(x,2.933,.026),X*(width-.25),Y*.028,JOINT)
		k.box(Vector3(x+.376,2.268,.065),Vector3(.056,.291,.085),RAIL)
		k.face(Vector3(x-.568,2.062,.025),X*.216,Y*.121,RAIL)
		k.face(Vector3(x-.619,2.063,.028),X*.041,Y*.077,READY if i%2 else INK,F.LIT if i%2 else F.STEEL)
		k.layer=k.fine
		for sign_x:float in SIDES:
			for y in [1.911,3.371]:_pin(Vector3(x+sign_x*(width*.5-.105),y,.026),.015)
		k.layer=k.structure
	# In the low preset the ceiling is still segmented and insulated.
	_glazing(Y*6.478+Z*.118,len-.391,1.824,6,false)
	for i in 3:
		var y:=5.009+i*.212
		k.tube(Vector3(-d*.5,y,.14),Vector3(d*.5,y,.14),.082,BRUSH if i<2 else tone,8,F.INOX)
		for at in [-.35,.0,.35]:
			k.tube(Vector3(at*d,y,.14),Vector3(at*d+.076,y,.14),.112,INK,8,F.RUBBER)
	k.pop()

func _hatch(w:float,h:float,tag:String)->void:
	k.box(Y*(h*.5)-Z*.028,Vector3(w+.243,h+.282,.167),JOINT)
	k.face(Y*(h*.5)+Z*.071,X*w,Y*h,"7f877f",F.ROLLER)
	for side:float in SIDES:
		var p:=X*(side*(w*.5+.043))
		k.box(p+Y*(h*.5)+Z*.091,Vector3(.181,h,.164),RAIL,F.ENAMEL)
		k.face(p+Y*1.062+Z*.179,X*.125,Y*.679,"bdbfa8",F.CAUTION)
		k.face(p+Y*3.271+Z*.179,X*.092,Y*.182,LENS,F.LIT)
	k.box(Y*(h+.054)+Z*.051,Vector3(w+.514,.34,.219),RAIL,F.ENAMEL,.036)
	k.face(Y*h+Z*.167,X*w*.842,Y*.033,BOLT)
	k.box(Y*.096+Z*.081,Vector3(w,.176,.162),INK)
	k.box(Y*1.341+Z*.094,Vector3(w,.147,.104),RAIL)
	k.box(Y*2.346+Z*.105,Vector3(1.738,.796,.056),INK,F.ENAMEL)
	k.text(tag,Y*2.354+Z*.136,.457,IVORY,1.447)
	for i in 6:
		var at:=Vector3((i-2.5)*w*.1495,1.341,.153)
		k.face(at,X*.246,Y*.083,"c4d1c3",F.GLASS)
	k.face(Y*.39+Z*.074,X*(w-.078),Y*.052,INK)

func _pin(p:Vector3,r:float)->void:
	k.face(p,X*r*2.,Y*r*2.,INK,F.RUBBER)
	k.face(p+Z*.002,X*r*1.63,Y*r*1.63,BRUSH,F.INOX)
	k.face(p+Y*(r*.37)+Z*.003,X*r*1.24,Y*r*.34,BOLT,F.INOX)

func _glazing(origin:Vector3,w:float,h:float,n:int,lit:bool)->void:
	k.push(origin)
	k.box(Vector3.ZERO,Vector3(w+.206,h+.244,.168),RAIL)
	var pitch:=w/n
	for j in n:
		var u:=X*((j-(n-1)*.5)*pitch)
		var tint:="597773" if j%4==0 else "425655"
		var noisy:=lit and (j%5<3)
		k.face(u+Z*.091,X*(pitch-.074),Y*h,"849c91" if noisy else tint,F.GLASS)
		if noisy:
			k.face(u+Z*.094+Y*(h*.244),X*(pitch-.133),Y*.064,"d2e6dc",F.LIT)
			k.face(u+Z*.094-Y*(h*.294),X*(pitch-.088),Y*.351,"70857e",F.FAIR)
		if j%3==1:
			k.layer=k.fine
			for line in 6:
				k.face(u+Y*(h*.356-line*.105)+Z*.108,X*(pitch-.088),Y*.036,"899b93",F.INOX)
			k.layer=k.structure
		k.face(u-Y*h*.325+Z*.109,X*(pitch-.069),Y*.027,PLASTER)
	k.box(-Y*h*.5+Z*.074,Vector3(w+.284,.111,.188),BOLT,F.INOX)
	k.box(Y*h*.369+Z*.096,Vector3(w,.035,.042),RAIL)
	k.pop()

func _panel(at:Vector3)->void:
	k.push(at)
	k.box(Vector3.ZERO,Vector3(.452,.724,.22),INK,F.ENAMEL,.029)
	k.face(Z*.114,X*.38,Y*.654,PLASTER,F.ENAMEL)
	k.face(Z*.117+Y*.126,X*.326,Y*.211,JOINT,F.RUBBER)
	k.face(Z*.119+Y*.126,X*.285,Y*.157,"244941",F.SCAN)
	k.layer=k.fine
	for j in 4:
		k.face(Vector3(-.096+(j%2)*.186,-.021-.059*floorf(j*.5),.118),X*.135,Y*.038,"536455")
	for sx:float in SIDES:
		var x:float=.107*sx
		k.tube(Vector3(x,-.206,.114),Vector3(x,-.206,.13),.062,INK,10,F.RUBBER)
		k.tube(Vector3(x,-.206,.13),Vector3(x,-.206,.151),.044,SEAL if sx>0 else READY,10,F.ENAMEL if sx>0 else F.LIT)
	k.layer=k.structure
	k.tube(Y*.367,Y*2.863,.044,INK,6,F.RUBBER)
	k.pop()

func _hose(at:Vector3)->void:
	k.push(at)
	k.box(Vector3.ZERO,Vector3(1.281,1.447,.178),SEAL,F.ENAMEL,.054)
	k.face(Z*.096,X*1.106,Y*1.291,JOINT,F.RUBBER)
	k.ring(Z*.11,.0,.487,CHERRY,24,F.ENAMEL)
	for i in 5:k.ring(Z*.119,.226+.047*i,.258+.047*i,INK,24,F.RUBBER)
	k.ring(Z*.129,.041,.192,SEAL,18,F.ENAMEL)
	k.tube(Z*.113,Z*.164,.083,BRUSH,10,F.INOX)
	k.tube(X*.49+Y*.321+Z*.129,X*.49-Y*.479+Z*.129,.033,BOLT,8,F.INOX)
	k.face(-Y*.567+Z*.11,X*.329,Y*.048,IVORY)
	k.pop()

func _fanbank(w:float,first:bool)->void:
	k.push(Y*6.37+Z*.033)
	var spacing:=w*.277
	var tint:=DRAB if first else RAIL
	var lamps:="bbc5bf" if first else "dccbbb"
	k.box(Vector3.ZERO,Vector3(w-.823,2.61,.206),RAIL,F.ENAMEL)
	k.face(Z*.109,X*(w-1.051),Y*2.353,tint,F.GRILLE)
	for j in ([1] if first else [0,1,2]):
		k.push(X*((j-1)*spacing)+Z*.114)
		k.ring(Vector3.ZERO,.0,1.19,JOINT,26,F.RUBBER)
		k.ring(Z*.016,1.041,1.182,BRUSH,28,F.INOX)
		k.ring(Z*.025,1.071,1.144,INK,28)
		for i in 8:
			var r:=X.rotated(Z,TAU*i/8.)
			k.vane(Vector3.ZERO,r*.59+Z*.069,r*.798,r.rotated(Z,1.201)*.275,lamps)
			k.vane(Vector3.ZERO,r*.741+Z*.077,r*.371,r.rotated(Z,1.201)*.116,PLASTER)
		k.tube(Z*.065,Z*.104,.184,tint,16,F.ENAMEL)
		k.ring(Z*.11,.104,.124,BRUSH,12)
		for i in 3:k.ring(Z*.113,.373+.242*i,.405+.242*i,RAIL,22)
		for i in 4:
			var axis:=X.rotated(Z,i*PI*.25)
			k.face(Z*.116,axis*2.242,axis.rotated(Z,PI*.5)*.046,INK)
		k.pop()
	k.pop()

func _tube_light(at:Vector3,w:float,tint:String,yaw:float=.0)->void:
	k.push(at,yaw)
	k.box(Vector3.ZERO,Vector3(w,.169,.294),RAIL,F.ENAMEL)
	k.box(Vector3(.0,-.083,.053),Vector3(w-.158,.082,.253),tint,F.LIT)
	k.halo(Y*(-.158),tint,minf(2.08,w*.487))
	k.layer=k.fine
	for sign_x:float in SIDES:
		k.box(X*((w*.5-.085)*sign_x),Vector3(.112,.214,.332),INK)
		k.tube(X*((w*.5-.148)*sign_x),X*((w*.5-.148)*sign_x)+Y*.281,.014,BRUSH,6,F.INOX)
	k.layer=k.structure
	k.pop()


# Full-height shelving has a solid back skin. An apparent slit between
# two boxes never promises a shot the actual collision cannot deliver.
func _shelf(w:float,d:float,h:float,id:int)->void:
	var tiers:=4
	var bays:=4 if d>6. else 3
	var wd:float=(d-.22)/bays
	var step:float=(h-.234)/tiers
	var trim:="785349" if id==0 else "53635c" if id==1 else "76564d"
	k.box(Y*h*.5,Vector3(.122,h-.051,d-.13),INK,F.RIB)
	k.box(Y*.139,Vector3(w,.279,d),RAIL,F.ENAMEL,.041)
	for side:float in SIDES:
		k.push(X*(side*w*.5),PI*.5*side)
		for j in tiers:
			var b:=.131+step*j
			k.box(Vector3(.0,b,-w*.25),Vector3(d-.016,.171,w*.5-.005),trim,F.ENAMEL)
			k.face(Vector3(.0,b+.047,.002),X*(d-.07),Y*.031,BOLT,F.INOX)
			for i in bays:
				var code:=(j*11+i*3+id*5+int(side))%17
				var level:=.867+float((i*13+j*7+id)%5)*.034
				var at:=Vector3((i-(bays-1)*.5)*wd,b+.086,-.112-float(abs(code)%5)*.022)
				k.push(at)
				if j==1 and i==(1 if side<0. else bays-1):
					_specimens(wd-.151,w*.5+at.z-.081,id)
				else:
					_bin(wd-.151,w*.5+at.z-.081,level,absi(code))
				k.pop()
		k.box(Vector3(.0,h-.096,-w*.25),Vector3(d,.192,w*.5),trim,F.ENAMEL)
		for i in bays+1:
			var x:float=(i-bays*.5)*wd
			k.box(Vector3(x,h*.5,-.046),Vector3(.129,h,.135),BRUSH,F.INOX)
			k.box(Vector3(x,.354,-.052),Vector3(.164,.688,.177),INK,F.RUBBER)
			k.face(Vector3(x,.396,.043),X*.132,Y*.361,"c5bc91",F.CAUTION)
			for j in tiers:
				k.face(Vector3(x,j*step+.572,.027),X*.031,Y*.326,INK,F.GRILLE)
		k.pop()
	for sign_z:float in SIDES:
		k.push(Z*(d*.5-.051),PI if sign_z<.0 else .0)
		k.box(Y*(h*.5),Vector3(w-.129,h-.072,.094),RAIL,F.RIB)
		k.box(Y*1.37+Z*.036,Vector3(w-.277,2.157,.066),DRAB if id==1 else "8b493d",F.ENAMEL)
		k.text("0"+str(id+1),Y*1.884+Z*.076,.472,IVORY,1.038)
		k.face(Y*1.417+Z*.075,X*(w-.421),Y*.031,IVORY)
		k.face(Y*.899+Z*.075,X*.676,Y*.165,INK)
		k.text(["B07-6691","XM 1326","K-07"][id],Y*.893+Z*.081,.087,IVORY,.537)
		k.box(Y*.278+Z*.04,Vector3(w-.096,.238,.069),INK,F.RUBBER)
		k.box(Y*2.748+Z*.025,Vector3(w-.044,.144,.176),BRUSH,F.INOX)
		k.face(Y*2.749+Z*.119,X*.641,Y*.047,READY if id==0 else PORCELAIN,F.LIT)
		for j in 2:
			var p:=Y*(3.49+j*1.18)+Z*.067
			for side:float in SIDES:
				var axis:=Vector3((w*.5-.117)*side,.548,.0)
				k.beam(p-axis,p+axis,.058,.046,BRUSH,F.INOX)
		for side:float in SIDES:
			var x:float=side*(w*.5-.107)
			k.box(Vector3(x,h*.5,.036),Vector3(.117,h,.114),INK)
			k.layer=k.fine
			for j in 7:_pin(Vector3(x,.226+.777*j,.096),.025)
			k.layer=k.structure
		k.pop()
	k.box(Y*(h-.049),Vector3(w,.098,d),INK)

func _bin(w:float,d:float,h:float,code:int)->void:
	var paints:=["a69b7d","b3b9ab","607564","73827b","a5957f","6a624f","69827b","b4b3a5"]
	var tint:String=paints[code%paints.size()]
	var cargo:=code%3==0
	# Dry carton inserts and small compressor boxes share the steel drawer.
	var center:=Vector3(.0,h*.5,-d*.5)
	k.box(center,Vector3(w,h,d),tint,F.PAINT if cargo else F.ENAMEL)
	k.face(Y*(h*.861)+Z*.004,X*(w-.055),Y*.041,INK if not cargo else "c6b898")
	k.face(Vector3(w*.202,h*.543,.005),X*.297,Y*.177,IVORY)
	k.face(Vector3(w*.214,h*.565,.008),X*.211,Y*.082,INK,F.GRILLE)
	if cargo:
		k.face(Vector3(-w*.246,h*.5,.003),X*.082,Y*h,RAIL,F.RUBBER)
		k.face(Vector3(w*.35,h*.5,.003),X*.037,Y*h,RAIL,F.RUBBER)
	else:
		k.face(Vector3(-w*.177,h*.326,.002),X*(w*.47),Y*.284,RAIL,F.GRILLE)
		k.face(Y*(h*.949)+Z*.006,X*(w+.011),Y*.07,BRUSH,F.STEEL)
		k.face(Y*(h*.049)+Z*.006,X*(w+.011),Y*.073,INK)
		k.face(Vector3(-w*.173,h*.661,.007),X*.276,Y*.104,JOINT)
		k.face(Vector3(-w*.173,h*.677,.01),X*.218,Y*.047,BOLT,F.INOX)
		k.layer=k.fine
		for side:float in SIDES:
			var x:=side*w*.389
			k.box(Vector3(x,h*.835,.024),Vector3(.068,.145,.044),INK,F.RUBBER)
			k.face(Vector3(x,h*.833,.049),X*.056,Y*.092,BOLT,F.INOX)
			k.face(Vector3(x,h*.852,.052),X*.039,Y*.025,JOINT)
		k.layer=k.structure
	k.layer=k.fine
	k.face(Vector3(w*.192,h*.498,.012),X*.149,Y*.012,INK)
	k.face(Vector3(w*.226,h*.472,.014),X*.228,Y*.009,INK)
	k.face(Vector3(-w*.314,h*.749,.013),X*.128,Y*.04,IVORY)
	k.layer=k.structure

# Cold-chain containers interrupt the rows of cartons at eye level.
# The inspector's seal bridges the latch; only the last seal is broken.
func _specimens(w:float,d:float,id:int)->void:
	var width:=w*.5-.026
	for sign_x:float in SIDES:
		k.push(X*(sign_x*w*.252))
		var open:=id==2 and sign_x>0.
		var mid:=-Z*d*.5
		k.box(mid+Y*.374,Vector3(width,.728,d),PLASTER,F.ENAMEL,.031)
		k.box(mid+Y*.068,Vector3(width+.007,.105,d+.019),RAIL,F.RUBBER)
		k.box(mid+Y*.733,Vector3(width+.011,.042,d+.018),JOINT,F.RUBBER)
		k.box(mid+Y*.829,Vector3(width+.013,.156,d+.026),DRAB if id==0 else SEAL,F.ENAMEL)
		k.face(Y*.501+Z*.006,X*(width-.155),Y*.248,INK,F.RUBBER)
		k.face(Y*.508+Z*.009,X*(width-.218),Y*.151,"627875",F.GLASS)
		k.face(Y*.523+Z*.013,X*(width-.229),Y*.039,"bacfc2",F.FAIR)
		k.face(Y*.252+Z*.005,X*(width-.133),Y*.139,IVORY)
		k.text("B07-6691" if id==0 else "XM 1326",Y*.256+Z*.009,.059,INK,width-.247)
		k.face(Y*.733+Z*.019,X*.169,Y*.163,BRUSH,F.INOX)
		k.face(Y*.739+Z*.021,X*.131,Y*.119,INK)
		k.face(Y*.796+Z*.024,X*.066,Y*.041,LENS if open else READY,F.LIT)
		k.layer=k.fine
		k.face(Y*.756+Z*.028,X*.057,Y*(.062 if open else .254),SEAL if open else "c5c29c",F.PAINT)
		for side:float in SIDES:_pin(Y*.733+Z*.024+X*.066*side,.012)
		k.layer=k.structure
		k.pop()

# Stainless transfer tables. Sealed drive side, brake side, and a separate
# roller bed separated by real dark gaps. Top height matches the low lip.
func _belt(w:float,d:float,h:float,id:int)->void:
	var skin:="87948d" if id==2 else "687970"
	k.box(Y*(h*.39),Vector3(w-.131,h*.67,d-.191),skin,F.ENAMEL,.044)
	k.box(Y*.09,Vector3(w-.032,.181,d-.048),INK,F.RUBBER,.026)
	k.box(Y*(h-.231),Vector3(w-.019,.247,d-.041),RAIL,F.STEEL,.018)
	k.face(Y*(h-.105),X*w,-Z*(d-.191),JOINT)
	var count:=floori((w-.166)/.141)
	var pitch:float=(w-.161)/count
	var radial:float=pitch*.433
	var sensor:=floori(count*.677)
	for j in count:
		if id==0 and j>=sensor and j<sensor+4:continue
		var mid:=Vector3(pitch*(j-(count-1)*.5),h-radial-.011,.0)
		var tint:=BOLT if (j+id)%4!=1 else BRUSH
		# Preserve the roller profile on battery mode. These short cylinders
		# normally become Detail, leaving only a black cavity on low settings.
		k.layer=k.background
		k.tube(mid-Z*(d*.5-.107),mid+Z*(d*.5-.107),radial,tint,8,F.INOX,false)
		k.layer=k.fine
		if j%7==1:k.tube(mid-Z*.212,mid-Z*.167,radial+.003,INK,9,F.RUBBER,false)
		k.layer=k.structure
	if id==0:
		# A recessed reader fills four pitches between the rollers.
		k.push(Vector3((sensor+1.5-(count-1)*.5)*pitch,h,.0))
		k.box(-Y*.059,Vector3(pitch*4.-.009,.11,d-.204),INK,F.RUBBER)
		k.face(Vector3.ZERO,X*.47,-Z*.756,DRAB,F.GLASS)
		for side:float in SIDES:
			k.face(X*(side*.181)+Y*.004,X*.019,-Z*.704,BRUSH,F.INOX)
			k.face(Z*(side*.448),X*.391,-Z*.028,READY,F.LIT)
		k.face(X*.079+Y*.006,X*.011,-Z*.575,LENS,F.LIT)
		k.pop()
	elif id==1:
		# One padded envelope still has the folded waybill under its tape.
		k.push(Vector3(w*.165,h-.009,.014),-.136)
		k.box(Y*.038,Vector3(.806,.076,.529),"947c5e",F.PAINT,.024)
		k.face(Y*.079,X*.787,-Z*.068,"c6b38a",F.ENAMEL)
		k.face(Y*.081+X*.12,X*.318,-Z*.359,IVORY)
		k.orient(Y*.083+X*.119-Z*.098,Basis(X,-PI*.5))
		k.text("K-07",Vector3.ZERO,.066,INK,.238)
		k.pop()
		k.layer=k.fine
		for j in 13:
			k.face(Vector3(.0+j*.019,.084,.086),X*(.007+.004*(j%3)),-Z*.068,INK)
		k.layer=k.structure
		k.pop()
	for sign_z:float in SIDES:
		k.push(Z*(sign_z*d*.5),PI if sign_z<.0 else .0)
		k.box(Vector3(.0,h-.14,-.054),Vector3(w,.268,.116),BRUSH,F.INOX,.023)
		k.face(Y*(h-.167)+Z*.012,X*(w-.132),Y*.098,"b8b090",F.CAUTION)
		k.box(Vector3(.0,h-.114,.014),Vector3(.567,.213,.028),INK)
		k.text("24 V",Y*(h-.108)+Z*.031,.071,IVORY,.279)
		for i in 3:
			var x:=w*.28*(i-1)
			k.box(Vector3(x,.452,-.083),Vector3(w*.262,.466,.056),BRUSH,F.ENAMEL,.021)
			k.face(Vector3(x,.434,-.048),X*(w*.172),Y*.146,RAIL,F.GRILLE)
			k.face(Vector3(x,.591,-.046),X*.221,Y*.038,INK)
			var previous:=k.layer
			k.layer=k.fine
			for sx:float in SIDES:
				for y in [.262,.634]:_pin(Vector3(x+sx*(w*.123-.047),y,-.047),.019)
			k.layer=previous
		for sx:float in SIDES:
			var q:=X*(sx*(w*.5-.094))
			k.box(q+Y*.455-Z*.049,Vector3(.13,.853,.119),RAIL,F.STEEL)
			k.face(q+Y*.355+Z*.016,X*.086,Y*.162,MOSS)
			k.face(q+Y*.533+Z*.016,X*.086,Y*.048,FROST,F.LIT)
		k.layer=k.fine
		for j in count:
			var p:=Vector3(pitch*(j-(count-1)*.5),h-radial*.873,.011)
			_pin(p,.017)
		k.layer=k.structure
		k.pop()
	for sx:float in SIDES:
		k.push(X*(w*.5*sx),sx*PI*.5)
		k.box(Y*(h-.108)-Z*.039,Vector3(d-.068,.202,.078),INK,F.RUBBER)
		k.face(Y*(h-.102)+Z*.006,X*(d-.096),Y*.071,BOLT,F.INOX)
		k.face(Y*.467-Z*.056,X*(d-.391),Y*.474,RAIL,F.GRILLE)
		k.tube(Y*.499-Z*.069,Y*.499+Z*.012,.193,INK,14,F.RUBBER)
		k.tube(Y*.499+Z*.012,Y*.499+Z*.035,.159,BRUSH,14,F.INOX)
		k.tube(Y*.499+Z*.035,Y*.499+Z*.071,.086,SEAL,12,F.ENAMEL)
		k.pop()

# The steel trolleys above the player and the polished cart track on the
# floor follow the same S curve. This marks the passable path when the
# destination is several walls away, even when all hints are hidden.
const TRACK:=[
	Vector3(1.1,.0,7.8),Vector3(1.1,.0,-8.49),Vector3(3.56,.0,-10.95),
	Vector3(3.56,.0,-20.35),Vector3(1.12,.0,-22.79),Vector3(-1.44,.0,-22.79),
	Vector3(-3.53,.0,-24.88),Vector3(-3.53,.0,-34.39),Vector3(-.31,.0,-37.61),
	Vector3(-.31,.0,-43.97)
]
func _lane()->void:
	var orig:=k.layer
	k.layer=k.background
	for i in range(1,TRACK.size()):
		var a:Vector3=TRACK[i-1]
		var b:Vector3=TRACK[i]
		var f:=a.direction_to(b)
		var right:=f.cross(Y)
		var dir:=f*(b-a).length()
		# Miter the two safety lines at each corner. Separate paint and
		# steel from the ground by millimetres rather than depth bias.
		var r0:=right
		var r1:=right
		if i>1:r0=(right+TRACK[i-2].direction_to(a).cross(Y)).normalized()
		if i<TRACK.size()-1:r1=(right+b.direction_to(TRACK[i+1]).cross(Y)).normalized()
		r0/=maxf(.45,r0.dot(right))
		r1/=maxf(.45,r1.dot(right))
		for side:float in SIDES:
			for track in [[-.662,.051,"acaf9e"],[-.536,.078,"4a544c"],[-.471,.028,"8b9085"]]:
				var x:float=side*track[0]
				var t:float=track[1]*.5
				k.quad(a+Y*.012+r0*(x-t),a+Y*.012+r0*(x+t),b+Y*.012+r1*(x+t),
					b+Y*.012+r1*(x-t),Y,k.shade(track[2],F.PAINT))
		if dir.length()<2.1:continue
		var n:=maxi(1,roundi(dir.length()/4.11))
		for j in n:
			var point:=a.lerp(b,(j+.57)/n)+Y*.016
			for side:float in SIDES:
				k.face(point+right*(side*.126),right*.257-f*side*.284,f*.109,IVORY,F.PAINT)
				k.face(point+right*(side*.279)-f*.237,right*.177,f*.034,BRUSH,F.PAINT)
				k.face(point+right*(side*.279)+f*.237,right*.177,f*.031,BRUSH,F.PAINT)
	# Genuine fluted drains and replaceable threshold plates.
	for location in [[-7.51,-7.89,4.32],[-.12,-11.21,4.83],[8.91,-17.91,3.42],[-8.96,-29.78,3.21],
			[2.244,-24.436,5.27],[-.187,-43.491,5.75],[6.55,-35.061,4.678]]:
		var p:=Vector3(location[0],.006,location[1])
		var length:float=location[2]
		k.face(p,X*length,-Z*.273,RAIL,F.RUBBER)
		for side:float in SIDES:k.face(p+Z*(.131*side)+Y*.002,X*length,-Z*.026,BRUSH,F.INOX)
		k.layer=k.fine
		for i in floori(length/.123):
			var mid:=p+X*(i*.123+.081-length*.5)
			k.face(mid+Y*.003,X*.042,-Z*.172,JOINT,F.RUBBER)
			k.face(mid+Y*.004+X*.059,X*.014,-Z*.186,BRUSH,F.INOX)
		k.layer=k.background
	for zone in [[-7.92,-10.74,3.771],[6.123,-11.19,3.641],[-6.566,-25.19,4.31],[6.479,-34.957,3.831],[.0,-45.58,3.273]]:
		var edge:=Vector3(zone[0],.011,zone[1])
		k.face(edge,X*zone[2],-Z*.156,"bec1ac",F.CAUTION)
		k.face(edge+Z*.247,X*zone[2],-Z*.041,PLASTER,F.PAINT)
	k.layer=orig

func _perimeter()->void:
	const LEFT:=11.97
	const BACK:=9.64
	const FRONT:=-47.02
	# Installation doors are supplied by the live stage. Keep splash aprons
	# and guard rails clear of their moving guides.
	for side:float in SIDES:
		k.push(X*(side*LEFT),-side*PI*.5)
		var lo:=minf(side*BACK,side*FRONT)
		var hi:=maxf(side*BACK,side*FRONT)
		var mid:=(lo+hi)*.5
		var depth:=hi-lo
		k.box(Vector3(mid,HALL_H*.5,-.217),Vector3(depth,HALL_H,.413),WALL,F.CAST)
		k.face(Vector3(mid,2.091,-.005),X*depth,Y*3.611,"4c5c53",F.TILE)
		k.face(Vector3(mid,3.986,-.003),X*depth,Y*.039,INK)
		k.face(Vector3(mid,1.431,-.003),X*depth,Y*.195,PLASTER,F.PAINT)
		k.face(Vector3(mid,1.235,-.003),X*depth,Y*.041,PLASTER,F.PAINT)
		var pads:Array[float]=[]
		for id in 2:
			var port:float=PORT_Z[id*2+int(side>0.)]
			pads.append(port*side)
		pads.sort()
		var spans:=[[lo+.18,pads[0]-1.542],[pads[0]+1.542,pads[1]-1.542],[pads[1]+1.542,hi-.146]]
		for span in spans:
			var size:float=span[1]-span[0]
			var x:float=(span[0]+span[1])*.5
			var start:=X*x
			k.box(start+Vector3(.0,.223,.116),Vector3(size,.446,.242),INK)
			k.box(start+Vector3(.0,.629,.19),Vector3(size,.159,.112),BRUSH,F.INOX)
			var reps:=floori((size-.3)/3.71)
			for j in reps:
				var at:=start+X*(j-(reps-1)*.5)*((size-.26)/reps)
				k.box(at+Y*.506+Z*.083,Vector3(.142,.379,.181),RAIL,F.STEEL)
				if j%3==0:
					_glazing(at+Y*2.698+Z*.09,3.119,1.361,4,j%2==0)
				elif j%3==1:
					_service_duct(at)
				else:_bank(at)
		# Recessed, sloped, backlit high windows between deep uprights.
		var pitch:=depth/11.
		for j in 11:
			var x:=lo+(j+.5)*pitch
			var p:=Vector3(x,.0,.0)
			var bright:bool=(j+int(side>0.)*2)%4!=1
			_clerestory(p+Y*7.83,pitch-.452,4.831,j,bright)
			# Upper duct brackets continue across every bay. The uprights
			# stop at the canopy for the two actual doors.
			var jamb:=x-pitch*.5
			if absf(jamb-pads[0])>1.635 and absf(jamb-pads[1])>1.635:
				var pt:=X*jamb
				k.box(pt+Y*2.51+Z*.168,Vector3(.315,5.022,.339),RAIL)
				k.box(pt+Y*.544+Z*.218,Vector3(.494,1.016,.447),MOSS,F.ENAMEL)
				k.face(pt+Y*.673+Z*.453,X*.347,Y*.454,BOLT,F.CAUTION)
			k.box(Vector3(jamb,8.335,.369),Vector3(.341,6.799,.729),RAIL)
			k.face(Vector3(jamb,8.44,.738),X*.082,Y*6.468,BRUSH,F.INOX)
		for j in 2:
			var z:=.353+.381*j
			var y:=4.247+j*.358
			k.tube(Vector3(lo,y,z),Vector3(hi,y,z),.113 if j==0 else .143,
				BRUSH if j==0 else SEAL,10,F.INOX)
			for i in 11:
				var x:=lo+(i+.42)*pitch
				k.box(Vector3(x,y,z*.42),Vector3(.106,.556,z*.837),RAIL)
				k.tube(Vector3(x-.078,y,z),Vector3(x+.084,y,z),.192 if j==0 else .211,RAIL,10,F.RUBBER)
		k.box(Vector3(mid,5.123,.588),Vector3(depth,.203,1.243),RAIL)
		k.face(Vector3(mid,5.131,1.217),X*depth,Y*.041,BOLT,F.INOX)
		k.pop()
	# Receiving wall. The actual player-operated freight shutter is installed
	# at x = 0 by Access, leaving a clear run up to the console.
	for back:bool in [true,false]:
		k.push(Z*(BACK if back else FRONT),PI if back else .0)
		var hoist:=Rect2(-11.298,1.402,6.022,7.519)
		if back and k.arrival==6:
			k.entry_wall(24.59,HALL_H,"879089")
		elif back:
			k.box(Y*(HALL_H*.5)-Z*.229,Vector3(24.59,HALL_H,.414),"879089",F.CAST)
			k.face(Y*2.404-Z*.017,X*23.968,Y*4.788,"536055",F.TILE)
		else:
			Bay.reveal(k,24.59,.0,HALL_H,-.022,hoist,"879089",F.CAST)
			Bay.reveal(k,23.968,.01,4.798,-.017,Rect2(hoist.position,Vector2(hoist.size.x,3.396)),"536055",F.TILE)
			_freight(hoist)
		k.face(Y*4.919-Z*.014,X*23.946,Y*.113,PLASTER)
		if not back or k.arrival!=6:k.face(Y*1.471-Z*.013,X*23.847,Y*.224,"c3c6b8",F.ENAMEL)
		for side:float in SIDES:
			k.box(X*(side*4.684)+Y*5.763+Z*.091,Vector3(.613,11.516,.339),RAIL)
			k.box(X*(side*4.683)+Y*.651+Z*.122,Vector3(.741,1.316,.346),INK)
			if back or side>.0:
				_glazing(X*(side*8.284)+Y*2.651+Z*.07,6.017,1.675,5,side<.0)
				_glazing(X*(side*8.284)+Y*7.254+Z*.081,6.692,3.335,5,side>.0)
			k.box(X*(side*8.3)+Y*.546+Z*.093,Vector3(6.316,.193,.211),INK)
		if back:
			if k.arrival!=6:_hatch(4.495,3.608,"01")
		else:
			k.box(Vector3(-3.351,2.532,.044),Vector3(1.79,.622,.118),INK,F.ENAMEL)
			k.text("装卸井",Vector3(-3.351,2.532,.11),.262,IVORY,1.274)
			_hose(Vector3(3.393,1.877,.123))
		_glazing(Y*7.248+Z*.094,7.953,3.319,7,true)
		k.box(Y*4.531+Z*.63,Vector3(8.887,.244,1.516),INK)
		k.face(Y*4.531+Z*1.397,X*8.775,Y*.084,BRUSH,F.INOX)
		_tube_light(Y*4.315+Z*1.382,3.516,FROST if back else READY)
		k.pop()

func _service_duct(at:Vector3)->void:
	k.push(at)
	k.box(Y*2.713+Z*.052,Vector3(2.955,1.38,.139),INK)
	k.face(Y*2.704+Z*.129,X*2.862,Y*1.183,BRUSH,F.GRILLE)
	k.layer=k.fine
	for j in 6:
		k.face(Vector3((j-2.5)*.403,2.738,.137),X*.041,Y*1.183,INK)
	for side:float in SIDES:
		var p:=X*side*1.429
		k.box(p+Y*1.293+Z*.213,Vector3(.049,1.218,.057),RAIL)
		k.bend(p+Y*1.91+Z*.068,Z,Y,.145,.029,BRUSH,5,6,F.INOX)
	k.layer=k.structure
	k.pop()

func _bank(at:Vector3)->void:
	k.push(at)
	for j in 3:
		var p:=X*(j-1)*.771+Y*1.786+Z*.094
		k.box(p,Vector3(.753,2.052,.237),RAIL,F.ENAMEL)
		k.face(p+Z*.126,X*.669,Y*1.963,RACK,F.ENAMEL)
		k.face(p+Z*.131+Y*.523,X*.529,Y*.274,INK,F.GRILLE)
		k.face(p+Z*.132-Y*.544,X*.561,Y*.255,RAIL,F.GRILLE)
		k.face(p+X*.171+Z*.136+Y*.127,X*.127,Y*.116,READY if j==1 else BOLT,F.LIT if j==1 else F.STEEL)
		k.box(p+Z*.169-X*.222-Y*.046,Vector3(.038,.294,.048),INK)
	k.pop()

func _clerestory(p:Vector3,w:float,h:float,id:int,bright:bool)->void:
	k.push(p)
	var color:="c9d8ce" if id%3==0 else "bdcdc6"
	k.layer=k.background
	k.face(Vector3.ZERO,X*w,Y*h,"3d4f4b",F.GLASS)
	var width:=w*.25
	# Alternating bays of smoked wired glass and frosted glazing.
	for i in 4:
		var x:=width*(i-1.5)
		var cold:=bright and (id+i)%5!=3
		k.face(Vector3(x,.0,.053),X*(width-.071),Y*(h-.173),color if cold else "485c58",F.LIT if cold else F.GLASS)
		if cold:
			k.face(Vector3(x,-h*.303,.071),X*(width-.083),Y*(h*.241),"7b938a",F.FAIR)
	k.box(Vector3(.0,-h*.5+.017,.41),Vector3(w+.321,.134,.82),RAIL)
	for j in 3:k.box(Vector3(.0,(j-1)*h*.214,.146),Vector3(w,.074,.155),INK)
	for j in 5:k.box(Vector3((j-2)*width,.0,.118),Vector3(.086,h,.123),RAIL)
	for side:float in SIDES:
		var end:=Vector3(w*.482*side,h*.5,.113)
		k.beam(Vector3(-w*.481*side,-h*.5,.132),end,.088,.086,RAIL,F.STEEL)
	k.layer=k.structure
	k.pop()

# The overhead monorail follows the marked cart lane. Every span has a real
# hanging yoke at both ends, with variable-depth hangers for the heavy bends.
func _gantry()->void:
	# The roof sheet closes the volume. Only the discrete members cast
	# hard sun shadows, so the openings above the gallery stay luminous.
	k.layer=k.background
	k.box(Vector3(.0,HALL_H+.087,-18.7),Vector3(24.343,.171,56.98),RAIL,F.RIB)
	k.layer=k.structure
	for j in 11:
		var z:=8.628-j*5.311
		k.push(Z*z)
		k.box(Y*10.946,Vector3(23.88,.617,.245),RAIL,F.ENAMEL)
		# These cap strips and corner braces live on the backside of the roof.
		# The main beam alone casts the near-identical hard silhouette.
		k.layer=k.background
		for y in [10.633,11.264]:
			k.box(Y*y,Vector3(23.91,.119,.535),BRUSH,F.INOX)
		for sx:float in SIDES:
			var x:float=11.57*sx
			k.beam(Vector3(x,8.877,.0),Vector3(x-2.162*sx,10.68,.0),.315,.291,RAIL,F.STEEL)
		k.layer=k.fine
		for i in 9:
			k.box(Vector3((i-4)*2.654,10.933,.0),Vector3(.047,.57,.509),INK)
		k.layer=k.structure
		k.pop()
	for sx:float in SIDES:
		var x:=sx*8.23
		k.box(Vector3(x,9.667,-18.865),Vector3(.151,.539,56.124),INK)
		k.box(Vector3(x,9.34,-18.865),Vector3(.458,.134,56.145),BRUSH,F.INOX)
		for i in 2:
			var p:=Vector3(sx*(7.119+.623*i),10.313,.0)
			k.tube(p+Z*9.584,p-Z*46.986,.274 if i else .195,
				SEAL if i else BOLT,10,F.ENAMEL if i else F.INOX,false)
			for j in 11:
				var at:=p+Z*(8.628-j*5.311)
				k.tube(at-Z*.104,at+Z*.104,.309 if i else .237,RAIL,10,F.RUBBER,false)
				k.box(at+Y*.253,Vector3(.123,.541,.115),INK)
	# Laminated rail, continuous red conductor on one face. Give the
	# suspended packs enough clearance above an orbiting shoulder camera.
	var route:=TRACK.duplicate()
	route[route.size()-1]=Vector3(-.31,.0,-46.52)
	for i in range(1,route.size()):
		var a:Vector3=route[i-1]
		var b:Vector3=route[i]
		var side:=a.direction_to(b).cross(Y)
		var delta:=a.direction_to(b)*.093
		k.beam(a+Y*6.485-delta,b+Y*6.485+delta,.268,.418,SEAL,F.ENAMEL)
		for y in [6.216,6.763]:
			k.beam(a+Y*y-delta,b+Y*y+delta,.587,.133,RAIL,F.STEEL)
		for sx:float in SIDES:
			var offset:=side*sx*.278+Y*6.222
			k.beam(a+offset-delta,b+offset+delta,.049,.057,BOLT,F.INOX)
			k.tube(a+offset+Y*.371,b+offset+Y*.371,.042,BRUSH,6,F.INOX,false)
		var n:=maxi(1,ceili(a.distance_to(b)/4.81))
		for j in n:
			var p:=a.lerp(b,float(j)/n)
			k.push(p,atan2(a.x-b.x,a.z-b.z))
			k.box(Y*8.623,Vector3(.211,3.849,.179),RAIL)
			k.box(Y*6.916,Vector3(.708,.177,.364),BRUSH,F.INOX)
			for sx:float in SIDES:
				k.beam(Vector3(sx*1.361,10.766,.0),Vector3(sx*.068,7.895,.0),.084,.117,INK,F.ENAMEL)
			k.layer=k.fine
			for dy in [7.352,9.147]:
				k.box(Y*dy,Vector3(.244,.049,.219),INK)
			k.layer=k.structure
			k.pop()
	for mark in [[1,.83,false],[2,.53,true],[3,.419,false],[7,.41,false],[9,.73,true]]:
		var i:int=mark[0]
		var a:Vector3=route[i-1]
		var b:Vector3=route[i]
		var pos:=a.lerp(b,mark[1])
		k.push(pos,atan2(a.x-b.x,a.z-b.z))
		_carriage(mark[2])
		k.pop()
	# Looped high-voltage service cords. Only the heavy conductors are kept
	# on the low tier. The thinner return wire can disappear without a hole.
	for i in [1,3,7,9]:
		var a:Vector3=route[i-1]
		var b:Vector3=route[i]
		var count:=ceili(a.distance_to(b)/2.9)
		for j in count:
			var p:=a.lerp(b,float(j)/count)+Vector3(.179,6.284,.0)
			var q:=a.lerp(b,float(j+1)/count)+Vector3(.179,6.284,.0)
			k.layer=k.background
			_loop(p,q,.611+.17*(j%3),.025,JOINT)
			k.layer=k.fine
			_loop(p+X*.033,q+X*.033,.938+.063*(j%3),.013,SEAL)
			k.layer=k.structure
	# Intermittent low practicals define the turn even when the rack is
	# foreshortened. A milky transom behind each freight desk lifts the horizon.
	for a in [[-3.761,-3.178,4.84],[-7.938,-10.337,4.86],[8.624,-2.235,4.79],
			[2.843,-9.787,5.18],[3.56,-17.739,4.597],[9.032,-13.362,4.766],
			[4.423,-24.568,4.623],[-6.743,-22.041,4.81],[-3.578,-31.235,4.633],
			[-9.176,-27.562,4.795],[-1.593,-35.131,4.774],[5.764,-36.282,4.592],
			[-6.318,-41.224,4.848],[.048,-43.528,4.329]]:
		var p:=Vector3(a[0],a[2],a[1])
		var turn:=PI*.5 if absf(p.x)>8. or (p.z> -20. and p.z< -13.) or p.z< -29. and p.z> -32. else .0
		var tint:=PORCELAIN if p.x>5. or p.x< -5. else FROST
		_tube_light(p,2.416,tint,turn)
		for side:float in SIDES:
			var end:=p+X.rotated(Y,turn)*side*1.041
			k.tube(end,end+Y*(10.935-p.y),.024,INK,5,F.STEEL,false)
	_duct_bank(5.31,-5.959)
	_service_bridge(-26.273,-6.151,8.114)
	_service_bridge(-12.219,6.441,8.252)

func _loop(a:Vector3,b:Vector3,dip:float,r:float,color:String)->void:
	var last:=a
	for i in 6:
		var t:=(i+1)/6.
		var p:=a.lerp(b,t)-Y*(4.*dip*t*(1.-t))
		k.tube(last,p,r,color,5,F.RUBBER,false)
		last=p

func _carriage(loaded:bool)->void:
	k.box(Y*6.038,Vector3(.96,.252,1.359),INK,F.STEEL,.031)
	k.box(Y*5.799,Vector3(.821,.356,1.236),BRUSH,F.ENAMEL,.044)
	k.box(Y*5.621,Vector3(.968,.078,1.363),RAIL)
	for sx:float in SIDES:
		for sz:float in SIDES:
			var pos:=Vector3(sx*.376,6.251,sz*.463)
			k.box(pos,Vector3(.127,.447,.49),SEAL,F.ENAMEL)
			k.tube(pos-X*sx*.272+Y*.089,pos+X*sx*.139+Y*.089,.128,RAIL,10,F.INOX)
			k.tube(pos+X*sx*.139+Y*.089,pos+X*sx*.168+Y*.089,.072,BOLT,10,F.INOX)
		var front:=Y*5.809+Z*(sx*.621)
		k.face(front,X*.693*sx,Y*.171,"cdbfa6",F.CAUTION)
		k.box(front+Y*.17+Z*sx*.032,Vector3(.184,.053,.063),LENS,F.LIT)
	if not loaded:
		k.box(Y*5.463,Vector3(.404,.308,.417),RAIL,F.RUBBER)
		k.layer=k.background
		k.tube(Y*5.293,Y*5.017,.069,BRUSH,10,F.INOX)
		k.ring(Y*4.861,.112,.168,INK,16,F.STEEL)
		k.push(Y*4.861,PI);k.ring(Vector3.ZERO,.112,.168,INK,16,F.STEEL);k.pop()
		k.layer=k.structure
		return
	# Pale red transit cases, pinned cables and a load frame.
	k.box(Y*4.733,Vector3(1.018,.836,1.51),"854a3b",F.ENAMEL,.057)
	for y in [4.314,5.178]:
		k.box(Y*y,Vector3(1.132,.107,1.592),RAIL)
		k.box(Y*(y+.032),Vector3(1.137,.027,1.599),BRUSH,F.INOX)
	for sx:float in SIDES:
		for sz:float in SIDES:
			var at:=Vector3(sx*.423,4.753,sz*.699)
			k.box(at,Vector3(.112,.879,.174),INK,F.RUBBER)
			k.layer=k.background
			k.tube(at+Y*.467,Vector3(.289*sx,5.626,.462*sz),.047,BRUSH,8,F.INOX,false)
			k.layer=k.structure
		k.face(Vector3(.0,4.738,sx*.759),X*sx*.552,Y*.487,BOLT,F.PAINT)
		k.text("K-07",Vector3(.0,4.764,sx*.767),.134,INK,.438,.0 if sx>0. else PI)

func _duct_bank(x:float,z:float)->void:
	# Continuation of the scarred ventilation unit up into the return duct.
	var p:=Vector3(x+.726,3.816,z-1.149)
	k.box(p+Y*1.383,Vector3(2.318,2.71,1.718),RACK,F.ENAMEL,.071)
	k.box(p+Y*3.049,Vector3(2.459,.846,1.856),BRUSH,F.RIB,.083)
	for j in 4:k.box(p+Y*(j*.68+.267),Vector3(2.401,.092,1.84),RAIL)
	k.box(p+Vector3(2.71,3.111,.0),Vector3(5.536,.793,1.756),RACK,F.RIB)
	for j in 4:
		k.box(p+Vector3(1.431+j*1.224,3.112,.0),Vector3(.105,.881,1.834),RAIL)
	var a:=p+Vector3(-1.173,.09,.361)
	k.tube(a,a+Y*3.827,.109,INK,10,F.RUBBER)
	k.bend(a+Y*3.827+X*.491,-X,Y,.491,.109,INK,8,10,F.RUBBER)
	k.tube(a+Y*4.318+X*.491,a+Y*4.318+X*6.892,.109,INK,10,F.RUBBER)

func _service_bridge(z:float,x:float,w:float)->void:
	k.push(Vector3(x,7.825,z))
	k.box(Vector3.ZERO,Vector3(w,.184,1.522),RAIL)
	k.box(Z*.743,Vector3(w,.514,.145),INK)
	k.face(Z*.818,X*(w-.127),Y*.159,BRUSH,F.GRILLE)
	# The pale skylight stands behind the reserve position. Its framing
	# stays off the firing line from the south side of the elbow.
	if x>.0:
		k.layer=k.background
		k.box(Vector3(.148,2.228,-1.059),Vector3(2.416,2.456,.087),INK,F.ENAMEL)
		k.face(Vector3(.148,2.228,-1.011),X*2.276,Y*2.333,"adb8ac",F.LIT)
		k.face(Vector3(.148,3.287,-1.003),X*2.282,Y*.059,RAIL,F.ENAMEL)
		for sx:float in SIDES:
			k.box(Vector3(.149+sx*1.177,1.719,-1.066),Vector3(.094,3.452,.136),RAIL)
		k.layer=k.structure
	for side:float in SIDES:
		var spans:=[Vector2(-w*.5,w*.5)]
		if x>.0 and side>.0:spans=[Vector2(-w*.5,-1.452),Vector2(w*.098,w*.5)]
		for span:Vector2 in spans:
			var mid:=(span.x+span.y)*.5
			k.box(Vector3(mid,1.011,side*.723),Vector3(span.y-span.x,.062,.058),SEAL,F.ENAMEL)
			k.box(Vector3(mid,.519,side*.723),Vector3(span.y-span.x,.048,.043),SEAL,F.STEEL)
		for j in 6:
			var p:=Vector3((j-2.5)*w*.196,.489,side*.723)
			if x>.0 and side>.0 and j==2:p.x=-1.452
			k.box(p,Vector3(.067,.982,.068),RAIL)
			k.layer=k.fine
			k.tube(p+Y*.406,p+Y*.515,.056,BRUSH,8,F.INOX)
			k.layer=k.structure
	# Elevate the walkway above the moving hoist to preserve clearance.
	for i in 4:
		var ax:float=(i-1.5)*w*.273
		k.tube(Vector3(ax,.071,.0),Vector3(ax,2.982,.0),.049,INK,6,F.INOX)
	k.pop()

# Routing office above the first seal. A diagonal flight drops from a
# higher inspection deck into the light behind the dispatcher consoles.
func _dispatch_loft(r:Rect2)->void:
	k.layer=k.background
	k.push(Vector3(r.get_center().x,r.position.y,-.049))
	var w:=r.size.x
	var h:=r.size.y
	Bay.interior(k,w,h,3.46,"807966",RAIL)
	Bay.sash(k,w,h,6,SEAL,"786758")
	k.face(Vector3(-1.512,1.412,-3.43),X*5.827,Y*1.931,"afaa91",F.LIT)
	k.face(Vector3(-1.512,1.484,-3.42),X*5.827,Y*.123,RAIL)
	for i in 5:k.face(Vector3(-4.+i*1.21,1.441,-3.401),X*.073,Y*2.076,RAIL)
	for x:float in [-2.036,2.121]:
		Bay.strip(k,Vector3(x,h-.14,-1.04),3.013,"e3d7b7")
	k.box(Vector3(-1.84,.413,-.91),Vector3(3.96,.834,1.039),"6d7168",F.RIB)
	k.box(Vector3(-1.84,.85,-.91),Vector3(4.022,.087,1.132),BOLT,F.INOX)
	for i in 3:
		var p:=Vector3(-3.144+i*1.234,1.296,-.887)
		k.box(p-Y*.263,Vector3(.091,.314,.1),INK)
		k.box(p,Vector3(.92,.509,.102),JOINT)
		k.face(p+Z*.057,X*.821,Y*.427,"42665d" if i==1 else DRAB,F.GLASS)
		k.face(p+Z*.061-Y*.163,X*.734,Y*.026,READY,F.LIT)
	for i in 11:
		var p:=Vector3(.721+i*.345,.135+i*.21,-2.37)
		k.box(p,Vector3(.38,.122,1.563),INK,F.GRILLE)
		if i%3==0:k.box(p+Z*.743+Y*.427,Vector3(.043,.974,.042),RAIL)
	for z in [-1.607,-3.09]:
		k.beam(Vector3(.56,.94,z),Vector3(3.453,2.661,z),.073,.082,SEAL)
		k.beam(Vector3(.533,-.112,z),Vector3(4.545,2.329,z),.141,.194,RAIL)
	k.pop()
	k.layer=k.structure

# The dry side stores the sealed transport crates. Behind the second
# window the same insulated packs are in the automated wash enclosure.
func _sorting(r:Rect2,dry:bool)->void:
	k.layer=k.background
	k.push(Vector3(r.get_center().x,r.position.y,-.045))
	var w:=r.size.x
	var h:=r.size.y
	Bay.interior(k,w,h,2.997,"78817b" if dry else "abb7ae",DRAB)
	Bay.sash(k,w,h,5,RAIL,"667169")
	for i in 6:
		var x:=w*((i+.5)/6.-.5)
		k.face(Vector3(x,1.011,-2.973),X*(w/6.-.1),Y*1.722,"899c87" if dry else "8baca3",F.LIT)
		k.face(Vector3(x,1.38,-2.964),X*(w/6.-.1),Y*.095,PLASTER,F.ENAMEL)
		if not dry:
			k.face(Vector3(x,1.067,-2.944),X*.78,Y*1.219,RAIL,F.GRILLE)
			k.tube(Vector3(x,1.01,-2.421),Vector3(x,1.96,-2.421),.229,BRUSH,10,F.INOX,false)
			k.box(Vector3(x,1.024,-2.423),Vector3(.69,.154,.566),PLASTER,F.ENAMEL)
			k.face(Vector3(x,.993,-2.13),X*.461,Y*.042,READY,F.LIT)
	for sx:float in SIDES:
		Bay.strip(k,Vector3(sx*w*.25,h-.105,-.86),w*.379,PORCELAIN if dry else FROST)
		k.box(Vector3(sx*(w*.39),.387,-1.136),Vector3(.168,.75,1.241),INK)
	k.box(Vector3(.0,.567,-1.169),Vector3(w,.216,1.27),RAIL,F.INOX)
	k.face(Vector3(.0,.582,-.531),X*w,Y*.075,SEAL,F.PAINT)
	k.face(Vector3(.0,.654,-.531),X*w,Y*.039,"afbaaf",F.FAIR)
	k.face(Vector3(.0,.676,-1.165),X*w,-Z*1.27,"8a9792",F.FAIR)
	for i in (6 if dry else 3):
		var x:float=-3.19+i*1.033 if dry else [-2.81,1.46,2.614][i]
		Bay.transit_case(k,Vector3(x,.678,-1.09),.0 if i!=2 else .21,dry)
	k.pop()
	k.layer=k.structure

# The outgoing bay already looks into the vertical hoist installation.
func _freight(r:Rect2)->void:
	k.layer=k.background
	k.push(Vector3(r.get_center().x,r.position.y,-.009))
	var h:=r.size.y
	var w:=r.size.x
	Bay.interior(k,w,h,6.771,"655e54",JOINT)
	Bay.sash(k,w,2.634,3,INK,RAIL)
	for i in 4:
		var x:=w*(i/3.-.5)
		k.box(Vector3(x,(h+2.634)*.5,.0),Vector3(.092,h-2.634,.163),INK,F.ENAMEL)
	k.box(Y*h,Vector3(w,.116,.246),INK,F.ENAMEL)
	for i in 3:
		var y:=1.13+i*2.657
		k.face(Vector3(.0,y,-6.713),X*5.467,Y*1.667,"c1b093" if i!=1 else "70675a",F.LIT)
		k.box(Vector3(.0,y-.923,-6.24),Vector3(w,.259,1.051),INK)
		k.face(Vector3(.0,y-.937,-5.709),X*5.733,Y*.127,"bca874",F.CAUTION)
	for s:float in SIDES:
		k.box(Vector3(s*2.52,h*.5,-2.873),Vector3(.379,h,.447),RAIL,F.INOX)
		for x in [.93,1.16]:
			k.tube(Vector3(x*s,1.947,-3.097),Vector3(x*s,h,-3.097),.047,JOINT,6,F.RUBBER,false)
	k.box(Vector3(.0,1.003,-3.097),Vector3(3.96,1.929,2.066),"a7644b",F.RIB)
	k.box(Vector3(.0,2.213,-3.097),Vector3(4.31,.518,2.188),"c9a570",F.FAIR)
	k.face(Vector3(.0,2.192,-1.997),X*3.947,Y*.263,"c8ad72",F.CAUTION)
	k.box(Vector3(.0,3.558,.046),Vector3(w+.096,.249,.321),INK)
	k.pop()
	k.layer=k.structure
