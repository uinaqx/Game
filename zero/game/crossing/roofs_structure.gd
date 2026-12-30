## Structure below the running surface. Railway crossings use offset piers
## and cantilevers so the railcars pass underneath the maintenance gratings.
extends RefCounted
const K=preload("res://crossing/roofs_mesh.gd")
const Route=preload("res://crossing/roofs_path.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("25262a")
const IRON:=Color("444a47")
const SLATE:=Color("616765")
const EDGE:=Color("9e9d93")
const COPPER:=Color("875f4b")
const OXIDE:=Color("81392f")
const AMBER:=Color("bba173")
const ICE:=Color("b7c6ba")
const CREAM:=Color("dcc7a5")
const TEAL:=Color("8baa98")
const PALE:=Color("c3c4b2")
const BLACK:=Color("1b1d1c")
var quality:int

func _init(detail:int):
	quality=detail

func steel(k:K,p:Route.Surface)->void:
	var moving:=p.type==Route.HOIST
	var fast:=p.id in Route.MERGE
	var c:=p.center
	var w:=p.width
	var d:=p.depth
	var paint:=Color("8d694a") if moving else Color("475d55") if fast else SLATE
	var stripe:=TEAL if fast else AMBER
	var lamps:=ICE if fast else CREAM
	var bottom:=p.top-p.bottom
	var spans:=maxi(3,ceili(d/1.62))
	k.box(c-Y*.104,Vector3(w-.039,.172,d-.031),DARK)
	k.tile(c,X*w,-Z*d,paint,K.CATWALK)
	for side:float in [-1.,1.]:
		var chord:=c+X*(w*.5-.093)*side
		var out:=X*side
		# I-section stringers with a separate web and bolted splice plates.
		k.box(chord-Y*bottom*.53,Vector3(.101,bottom*.892,d),IRON)
		k.box(chord-Y*(bottom-.046),Vector3(.302,.092,d),paint)
		k.box(chord-Y*.095,Vector3(.266,.137,d),paint)
		k.tile(chord-X*.191*side+Y*.014,X*.107,-Z*(d-.196),TEAL if fast else PALE,K.PAINT)
		for j in spans:
			var q:=chord+Z*d*((j+.5)/spans-.5)
			var splice:=q+out*.082-Y*bottom*.537
			k.box(splice,Vector3(.121,bottom*.739,.203),paint)
			k.tile(splice+out*.067,-Z*side*.182,Y*bottom*.676,EDGE,K.RIVETED)
			var marker:=q-X*.23*side+Y*.02
			k.tile(marker,X*.161,-Z*.33,DARK,K.RUBBER)
			k.tile(marker+Y*.004,X*.127,-Z*.212,lamps,K.GLOW)
		var end:=c+Z*side*(d*.5-.064)
		k.box(end-Y*bottom*.552,Vector3(w-.063,bottom*.81,.143),IRON)
		k.box(end-Y*(bottom-.046),Vector3(w+.047,.091,.258),EDGE)
		var bracing:=maxi(1,floori(w/1.14))
		for j in bracing:
			var pad:=end+X*w*((j+.5)/bracing-.5)+Z*side*.106-Y*(bottom-.104)
			k.box(pad,Vector3(.31,.104,.095),DARK)
			k.tile(pad+Z*.056*side,X*side*.219,Y*.043,lamps,K.GLOW)
		if moving:
			_hoist(k,chord,d,side)
	for j in range(1,spans):
		var joint:=c+Z*d*(float(j)/spans-.5)+Y*.008
		k.tile(joint,X*(w-.18),-Z*.093,DARK,K.METAL)
		k.tile(joint+Y*.004,X*(w-.19),-Z*.037,EDGE,K.METAL)
		if quality>0:
			for side:float in [-1.,1.]:
				var lug:=joint+X*side*(w*.5-.458)+Y*.009
				k.tile(lug,X*.144,-Z*.167,SLATE,K.RIVETED)
				k.tile(lug+Y*.008,X*.062,-Z*.057,EDGE,K.METAL)
	if moving:
		k.hoop(c+Y*.016,1.06,.064,K.AMBER)
		k.print_tag(c+Z*.448+Y*.021,X*.653,-Z*.231,"24 t",PALE)
		k.box(c+Y*10.224,Vector3(w+5.631,.328,2.078),IRON)
		for j:float in [-1.,1.]:
			k.box(c+Z*.793*j+Y*10.292,Vector3(w+5.718,.266,.291),OXIDE)
			k.box(c+Y*10.058+Z*.614*j,Vector3(.873,.107,.188),CREAM,K.GLOW)
	else:
		_foundations(k,p)
	if quality>0:
		var q:=c+Z*(d*.5-.871)+Y*.019
		for j:float in [-1.,1.]:
			var at:=q+X*(w*.5-.535)*j
			k.tile(at,X*.133,-Z*.311,stripe,K.PAINT)

func _hoist(k:K,chord:Vector3,d:float,side:float)->void:
	# Trolley datum is common to both crane booms, 10.48 m above each
	# moving deck. Hooks and their sheaves translate with the platform.
	# Splayed falls run to an overhead spreader wider than the carrier.
	# The angle leaves room for the rightward exit jump and the camera.
	var outrigger:=X*side*.351
	var spreader:=chord+X*side*2.846+Y*10.031
	k.box(spreader,Vector3(.358,.304,d-.187),SLATE)
	for tail:float in [-1.,1.]:
		var seat:=chord+Z*(d*.272)*tail
		var hook:=seat+outrigger
		k.box(seat+outrigger*.5-Y*.169,Vector3(.36,.222,.254),IRON)
		k.beam(seat+Z*tail*.562-Y*.272,hook-Y*.263,.137,.128,SLATE)
		k.tile(seat+outrigger*.5-Y*.047,X*.31,-Z*.171,AMBER,K.GAUGE,3.)
		k.box(hook-Y*.154,Vector3(.319,.429,.376),OXIDE)
		k.box(hook+Y*.081,Vector3(.193,.127,.293),AMBER)
		k.tile(hook+Z*.197*tail-Y*.131,X*.266*tail,Y*.246,AMBER,K.GAUGE,2.)
		var block:=spreader+Z*d*.272*tail-Y*.194
		var cable:=hook.direction_to(block)
		k.pipe(hook+cable*.113,block,.025,DARK,K.METAL,5,false)
		k.barrel(hook+cable*.218,cable,.069,.238,EDGE,K.STAINLESS,6,.038)
		k.box(block,Vector3(.356,.369,.419),OXIDE)
		if quality>0:
			k.barrel(block+Y*.05,X,.183,.407,DARK,K.METAL,8)
			k.pipe(hook+cable*.311,hook+cable*.725,.036,AMBER,K.PAINT,6)
			k.barrel(hook+cable*.71,cable,.054,.059,DARK,K.METAL,6)

func _foundations(k:K,p:Route.Surface)->void:
	var c:=p.center
	var w:=p.width
	var d:=p.depth
	var offset:=minf(.463,w*.21)
	var piers:Array[float]=[c.z-d*.305,c.z+d*.305]
	# Offset away from the active railway lines at -71.69 and -176.59.
	if p.id==5:piers=[-67.46]
	if p.id==14:piers=[-173.08]
	if p.id==25:piers=[-75.739,-81.45]
	for side:float in [-1.,1.]:
		var rail:=c+X*side*(w*.5-offset)
		var web:=rail-Y*1.479
		k.box(web,Vector3(.162,.211,d-.073),IRON)
		k.box(web-Y*.109,Vector3(.232,.063,d-.058),SLATE)
		var bays:=maxi(2,ceili(d/1.64))
		for i in bays:
			var z0:=Z*(d-.13)*(float(i)/bays-.5)
			var z1:=Z*(d-.13)*(float(i+1)/bays-.5)
			k.beam(rail+z0-Y*.406,web+(z0+z1)*.5,.107,.145,SLATE)
			k.beam(web+(z0+z1)*.5,rail+z1-Y*.406,.107,.145,IRON)
		for index in piers.size():
			var pin:=Vector3(rail.x,p.top-.429,piers[index])
			var toe:=Vector3(rail.x,Route.BELOW,pin.z)
			var waist:=pin-Y*3.462
			k.beam(toe,pin,.309,.342,IRON)
			k.box(toe+Y*1.081,Vector3(.771,2.163,.833),SLATE,K.CONCRETE)
			k.box(pin-Y*1.07,Vector3(.408,.354,.418),SLATE)
			for sign_z:float in [-1.,1.]:
				var reach:=minf(3.1,absf(pin.z-(c.z+sign_z*d*.491)))
				if reach>.75:k.beam(waist,pin+Z*sign_z*reach-Y*1.033,.136,.159,SLATE)
			if side<0.:continue
			var breadth:=w-2.*offset
			k.box(pin-X*breadth*.5-Y*1.04,Vector3(breadth+.173,.176,.162),SLATE)
			k.box(waist-X*breadth*.5,Vector3(breadth+.317,.336,.311),IRON)
			k.beam(waist,pin-X*breadth-Y*1.055,.148,.128,SLATE)
			k.beam(waist-X*breadth,pin-Y*1.055,.148,.128,SLATE)
			if quality==0:continue
			var tiers:=maxi(3,ceili((waist.y-toe.y)/5.53))
			for j in tiers:
				var level:=waist.lerp(toe,float(j)/tiers)
				var next:=waist.lerp(toe,float(j+1)/tiers)
				k.beam(level-X*breadth*(j%2),next-X*breadth*((j+1)%2),.119,.131,SLATE)
				k.box(level-X*breadth*.5,Vector3(breadth,.151,.249),IRON)

func frontage(k:K,f:K,p:Route.Surface)->void:
	var c:=p.center
	var w:=p.width
	var d:=p.depth
	var h:=c.y-Route.BELOW
	var plant:=p.type==Route.PLANT
	var lamps:=ICE if plant else CREAM
	var cladding:=Color("45584e") if plant else Color("5d625e")
	for sign_z:float in [-1.,1.]:
		var face:=c+Z*sign_z*(d*.5+.052)
		var out:=Z*sign_z
		var across:=X*sign_z
		var lintel:=face-Y*.53+out*.028
		k.box(lintel,Vector3(w+.106,.231,.108),cladding)
		k.box(lintel-Y*.175,Vector3(w+.169,.076,.196),DARK)
		var joints:=maxi(2,ceili(w/2.51))
		for i in joints:
			var at:=lintel+X*w*((i+.5)/joints-.5)+out*.061
			k.tile(at,across*(w/joints-.057),Y*.206,cladding,K.RIVETED)
		for j:float in [-1.,1.]:
			var corner:=face+X*j*(w*.5-.212)
			k.box(corner-Y*(h*.5+.32),Vector3(.295,h-.668,.133),cladding,K.TIN)
			k.box(corner-Y*.617+out*.067,Vector3(.332,.786,.126),IRON)
			k.tile(corner-Y*.611+out*.139,across*.191,Y*.282,AMBER,K.GAUGE,2.)
			if p.width>6.:
				var lamp:=corner-X*j*.694-Y*.787+out*.098
				k.box(lamp,Vector3(.728,.14,.129),DARK)
				k.tile(lamp+out*.075,across*.519,Y*.057,lamps,K.GLOW)
		for row in (4 if quality>0 else 2):
			var lip:=face-Y*h*(row+1)/8.
			k.box(lip,Vector3(w-.358,.132,.244),IRON)
			if row==0 and quality>0:
				f.box(lip+Y*.131,Vector3(w-.652,.041,.311),EDGE)
		if sign_z>0.:
			if plant or p.id==23:_intake(k,f,p,face)
			if quality>0:_balcony(f,p,face,plant)
		if quality>0:
			for j:float in [-1.,1.]:
				var collar:=face-X*j*(w*.5-.598)-Y*.271+out*.068
				f.box(collar,Vector3(.134,.431,.092),SLATE)
				f.tile(collar+out*.05,across*.111,Y*.171,EDGE,K.RIVETED)

func _intake(k:K,f:K,p:Route.Surface,face:Vector3)->void:
	# On the colder stages a continuous recessed grille takes the place
	# of the first row of office windows, below the landing stripe.
	var half:=minf(p.width*.5-1.03,6.92)
	var row:=face-Y*2.412+Z*.091
	var cover:=OXIDE if p.id in [7,17,23] else IRON
	k.box(row,Vector3(half*2.,1.498,.238),cover,K.RIBS)
	k.tile(row+Z*.126,X*(half*2.-.186),Y*1.286,SLATE,K.INTAKE,14.)
	k.box(row+Y*.769+Z*.057,Vector3(half*2.+.189,.135,.342),IRON)
	if quality==0:return
	for dx:float in [-1.,1.]:
		var end:=row+X*dx*(half-.81)+Z*.167
		f.tile(end,X*1.34,Y*1.287,SLATE,K.AIR,p.id+dx)
		f.box(end-X*.702*dx,Vector3(.107,1.462,.083),EDGE)
		f.box(end+Y*.706,Vector3(1.424,.068,.094),DARK)
		f.tile(end+Z*.049+Y*.689,X*1.131,Y*.04,ICE,K.GLOW)
	if half>4.:
		for j in range(-1,2):
			var seam:=row+X*j*half*.424+Z*.173
			f.box(seam,Vector3(.116,1.327,.091),cover)
			f.tile(seam+Z*.047,X*.104,Y*1.254,SLATE,K.RIVETED)

func _balcony(k:K,p:Route.Surface,face:Vector3,plant:bool)->void:
	# Service landings are well below the fall reset and tied into the
	# facade. Steel braces, dry risers and a guarded conduit run meet here.
	var sign_x:=-1. if p.id%2 else 1.
	var span:=minf(4.28,p.width-.96)
	var landing:=face+X*sign_x*(p.width-span-.763)*.5-Y*7.84+Z*.397
	k.box(landing,Vector3(span,.182,.893),IRON)
	k.box(landing+Z*.428-Y*.114,Vector3(span,.142,.112),DARK)
	for j:float in [.444,1.027]:
		k.box(landing+Z*.419+Y*j,Vector3(span,.057,.062),COPPER if plant else EDGE)
	for i in 4:
		var post:=landing+X*(i/3.-.5)*(span-.059)+Z*.414
		k.box(post+Y*.528,Vector3(.063,1.06,.061),IRON)
		if i==0 or i==3:k.beam(post,post-Z*.878-Y*1.097,.088,.108,SLATE)
	var riser:=face-X*sign_x*(p.width*.5-.727)+Z*.118
	var end:=Vector3(riser.x,Route.BELOW,riser.z)
	k.pipe(riser-Y*.73,end,.086,COPPER if plant else EDGE,K.METAL,6,false)
	for j in 4:
		var bracket:=riser-Y*(.871+2.85*j)
		k.box(bracket,Vector3(.291,.122,.293),DARK)
		k.tile(bracket+Z*.151,X*.183,Y*.071,AMBER,K.PAINT)

func access(k:K,p:Route.Surface)->void:
	var c:=p.center
	var h:=p.depth*.5
	for sign_x:float in [-1.,1.]:
		var side:=c+X*sign_x*(p.width*.5-.28)
		var cells:=maxi(1,roundi(p.depth/2.79))
		for i in cells:
			var q:=side+Y*.014+Z*(p.depth-1.61)*((i+.5)/cells-.5)
			var len:=(p.depth-1.61)/cells
			k.tile(q,X*.223,-Z*(len-.013),IRON,K.METAL)
			k.tile(q+Y*.004,X*.131,-Z*(len-.05),DARK,K.INTAKE,ceili(len*18.))
			k.tile(q+Y*.011+Z*(len*.5-.069),X*.192,-Z*.084,EDGE,K.RIVETED)
		var guard:=side+Y*.011-X*sign_x*.352
		for side_z:float in [-1.,1.]:
			var stop:=guard+Z*side_z*(h-.913)
			k.tile(stop,X*.207,-Z*.211,DARK,K.METAL)
			k.tile(stop+Y*.003,X*.163,-Z*.16,SLATE,K.RIVETED)
			k.tile(stop+Y*.007,X*.059,-Z*.055,EDGE,K.METAL)
	if p.width>5.2:
		for side_z:float in [-1.,1.]:
			var edge:=c+Z*side_z*(h-.721)+Y*.021
			var count:=maxi(2,floori(p.width/2.11))
			for j in count:
				var cap:=edge+X*(p.width-1.39)*(float(j)/(count-1)-.5)
				k.tile(cap,X*.197,-Z*.108,SLATE,K.RIVETED)
				k.tile(cap+Y*.006,X*.081,-Z*.047,EDGE,K.METAL)

## Cable glands, a slack loop and a watertight deck socket. Nothing crosses
## an approach marker or requires a new collision surface.
func cables(k:K,p:Route.Surface)->void:
	var path:=PackedVector3Array()
	var c:=p.center
	var coil:=false
	match p.id:
		0:
			path=[Vector3(-3.494,0.,-1.81),Vector3(-3.031,0.,-1.72),Vector3(-2.721,0.,-1.845),Vector3(-2.164,0.,-2.225),Vector3(-1.315,0.,-2.399),Vector3(-.517,0.,-2.479),Vector3(.34,0.,-2.691),Vector3(1.376,0.,-2.761),Vector3(2.446,0.,-2.534),Vector3(3.297,0.,-2.289),Vector3(4.221,0.,-2.164)]
			coil=true
		4:
			path=[Vector3(8.314,0.,-60.001),Vector3(8.264,0.,-59.227),Vector3(8.695,0.,-58.861),Vector3(9.24,0.,-58.794),Vector3(9.586,0.,-58.64),Vector3(10.364,0.,-57.98)]
		7:
			path=[Vector3(-12.385,0.,-94.031),Vector3(-11.937,0.,-95.221),Vector3(-11.426,0.,-95.749),Vector3(-10.41,0.,-96.237),Vector3(-8.21,0.,-96.356),Vector3(-6.061,0.,-96.12),Vector3(-5.34,0.,-96.421),Vector3(-4.81,0.,-96.818),Vector3(-4.111,0.,-97.034)]
		13:
			path=[Vector3(13.,0.,-164.152),Vector3(12.295,0.,-164.649),Vector3(11.532,0.,-164.693),Vector3(10.459,0.,-164.512),Vector3(9.354,0.,-164.743),Vector3(8.593,0.,-165.242),Vector3(7.745,0.,-165.379)]
		17:
			path=[Vector3(4.25,0.,-206.671),Vector3(3.614,0.,-206.723),Vector3(3.094,0.,-206.948),Vector3(2.411,0.,-206.944),Vector3(2.095,0.,-206.652)]
			coil=true
		22:
			path=[Vector3(-3.548,0.,-267.862),Vector3(-2.264,0.,-268.579),Vector3(-.862,0.,-268.918),Vector3(.537,0.,-268.742),Vector3(1.671,0.,-268.803),Vector3(2.466,0.,-269.104),Vector3(3.342,0.,-269.163)]
		23:
			path=[Vector3(3.105,0.,-284.557),Vector3(2.529,0.,-283.937),Vector3(1.708,0.,-283.342),Vector3(.409,0.,-283.099),Vector3(-.837,0.,-283.271),Vector3(-1.921,0.,-283.605),Vector3(-2.491,0.,-284.027)]
		_:return
	for i in path.size():path[i].y=c.y+.037
	if coil:
		var center:=path[-1]+Z*.382
		for i in range(1,19):
			var t:=TAU*i/16.
			var r:=.382-.134*i/18.
			path.append(center+(X*sin(t)-Z*cos(t))*r)
		path.append(center+X*.434-Z*.062)
	var lead:=PackedVector3Array()
	for i in path.size()-1:
		lead.append(path[i])
		if quality>=2:
			lead.append(path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(path.size()-1,i+2)],.5))
	lead.append(path[-1])
	k.conduit(lead,.033,BLACK,K.RUBBER,6)
	var last:=path[-1]
	var collar:=last+Y*.023
	k.rimmed(collar,Vector3(.293,.107,.242),IRON,.027)
	k.tile(collar+Y*.059,X*.201,-Z*.16,AMBER,K.GAUGE,4.)
	for j in range(1,mini(8,path.size()-1),3):
		var dir:=path[j-1].direction_to(path[j])
		var saddle:=path[j]-dir*.109
		k.barrel(saddle,dir,.042,.067,EDGE,K.METAL,6,-1.,false)
		k.tile(saddle-Y*.031,X*.082,-Z*.144,SLATE,K.METAL)
	if quality<2:return
	var second:=PackedVector3Array()
	for j in mini(9,path.size()):
		second.append(path[j]+Z*(.108+sin(j*1.806)*.044)-Y*.014)
	k.conduit(second,.022,COPPER if p.id==4 else IRON,K.RUBBER,5)
	var end:=second[-1]
	k.rimmed(end+Y*.028,Vector3(.144,.079,.184),DARK,.029)
	k.tile(end+Y*.074,X*.086,-Z*.095,EDGE,K.RIVETED)
