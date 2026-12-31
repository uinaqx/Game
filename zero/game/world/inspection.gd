## The bonded freight pier. X is across the scales, north is -Z. Local
## facades look out along +Z. Only the painted survey and drain covers
## enter the walkable rectangle below the high-level services.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const Service=preload("res://world/service.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:="171e20"
const TAR:="28302e"
const IRON:="404847"
const STEEL:="626c69"
const TIN:="a1aca6"
const CAST:="84887d"
const CYAN:="3a5d5b"
const OLIVE:="63674c"
const GLASS:="273534"
const IVORY:="cfcbb7"
const RUST:="873e30"
const OXIDE:="aa5739"
const STRAW:="c49c52"
const WHITE:="c6dbd0"
const WARM:="eac8ab"
const RED:="dc5537"

var k:Kit

func build(kit:Kit,_layout:Dictionary)->void:
	k=kit
	_apron()
	_transfer()
	_gallery()
	_approaches()
	_service_spine()
	_scale_station()
	k.layer=k.background
	_harbour()
	k.layer=k.structure

# Fittings use the site's probe lights and existing opaque finishes.
# Large sources share a single halo rather than a row of additive cards.
func _lamp(at:Vector3,w:float,hue:String,reach:float=.84)->void:
	k.box(at,Vector3(w+.134,.206,.297),TAR)
	k.face(at+Z*.154,X*w,Y*.123,hue,F.LIT)
	k.face(at-Y*.108,X*w,-Z*.195,hue,F.LIT)
	k.halo(at+Vector3(.0,-.121,.169),hue,reach)

func _flood(at:Vector3,warm:bool)->void:
	k.push(at)
	k.beam(-Y*.739,Z*.683,.131,.143,STEEL)
	k.box(Z*.387,Vector3(.163,.149,.932),IRON)
	var hue:=WARM if warm else WHITE
	k.orient(Z*.797,Basis(X,.69))
	k.box(Vector3.ZERO,Vector3(1.257,.779,.321),TAR)
	for s in [-1.,1.]:
		k.face(Vector3(.301*s,.0,.167),X*.547,Y*.62,hue,F.LIT)
	k.halo(Z*.219,hue,1.153)
	k.pop()
	k.pop()

func _wire(a:Vector3,b:Vector3,sag:float,diameter:float=.048)->void:
	var prev:=a
	var up:=Y*diameter
	var edge:=(b-a).cross(Y).normalized()*diameter
	var count:=8 if sag>1. else 5
	for j in count:
		var t:=(j+1.)/count
		var cur:=a.lerp(b,t)-Y*sag*(4.*t*(1.-t))
		var c:=(prev+cur)*.5
		k.face(c,cur-prev,up,INK,F.RUBBER)
		k.face(c,prev-cur,up,INK,F.RUBBER)
		k.face(c,cur-prev,edge,INK,F.RUBBER)
		prev=cur

func _rail(at:Vector3,w:float,n:int,tint:String=STRAW)->void:
	k.box(at+Y*1.094,Vector3(w,.069,.079),tint,F.ENAMEL)
	k.box(at+Y*.58,Vector3(w,.053,.048),STEEL)
	for j in n+1:
		var post:=at+X*(w*(float(j)/n-.5))
		k.box(post+Y*.547,Vector3(.076,1.119,.085),STEEL)
		k.face(post+Y*.19+Z*.051,X*.081,Y*.322,tint)

func _panes(at:Vector3,w:float,h:float,n:int,lit:int)->void:
	# Staggered blinds, smoked glazing and the occasional light left on.
	k.face(at,X*w,Y*h,INK,F.RUBBER)
	for j in n:
		var c:=at+Vector3(w*((j+.5)/n-.5),.0,.019)
		var active:=j==lit or j==lit+1
		var tint:="be9968" if active else GLASS
		var kind:=F.LIT if active else F.GLASS
		k.face(c,X*(w/n-.109),Y*(h-.119),tint,kind)
		var blind:=h*(.21+.063*posmod(j+lit,4))
		k.face(c+Y*(h-blind)*.5+Z*.021,X*(w/n-.097),Y*blind,"75694e" if active else IRON,F.GRILLE)
		if active:
			k.face(c-Y*h*.292+Z*.027,X*(w/n-.113),Y*h*.314,"79593d",F.LIT)
	# High windows only expose the nosing and underside of their sills.
	var sill:=at-Y*h*.5
	if (k.frame*sill).y<3.1:
		k.box(sill,Vector3(w+.152,.112,.388),TIN,F.INOX)
	else:
		k.face(sill+Z*.194,X*(w+.152),Y*.112,TIN,F.INOX)
		k.face(sill-Y*.056,X*(w+.152),Z*.388,STEEL)

func _louvers(at:Vector3,w:float,h:float,n:int)->void:
	k.face(at,X*w,Y*h,INK,F.GRILLE)
	var spacing:=h/(n+.381)
	for i in n:
		k.face(at+Y*(h*.5-(i+.651)*spacing)+Z*.076,X*(w-.122),Y*spacing*.506-Z*.117,STEEL)
	k.box(at+Y*(h*.5+.013),Vector3(w+.131,.092,.312),TIN)

func _apron()->void:
	# Flush load-cell channels and isolated guide marks. The span between
	# the rails stays on wet pavement so it picks up the moving searchlight.
	var paint:="ac9563"
	for side in [-1.,1.]:
		var x:float=side*2.071
		k.face(Vector3(x,.011,-38.728),X*.221,-Z*14.771,TAR,F.RUBBER)
		k.face(Vector3(x,.018,-38.728),X*.112,-Z*14.723,STEEL,F.INOX)
		k.face(Vector3(x*1.159,.009,-38.728),X*.067,-Z*14.759,paint,F.PAINT)
		for i in 9:
			k.face(Vector3(x,.021,-32.172-1.644*i),X*.28,-Z*.091,INK)
		for i in 10:
			var z:=4.29-3.643*i
			k.face(Vector3(x,.009,z),X*.128,-Z*1.71,paint,F.PAINT)
		for z in [-7.35,-23.364,-34.297,-46.11]:
			k.face(Vector3(8.784*side,.007,z),X*5.627,-Z*.092,IVORY,F.PAINT)
			k.face(Vector3(5.996*side,.008,z+.358),X*.104,-Z*.797,IVORY,F.PAINT)
		for z in [-3.33,-15.47,-28.882,-42.234]:
			var drain:=Vector3(side*11.417,.011,z)
			k.face(drain,X*.333,-Z*3.917,INK,F.RUBBER)
			for j in 26:
				k.face(drain+Vector3(.0,.007,1.861-j*.149),X*.319,-Z*.051,STEEL,F.INOX)
		for z in [-14.,-41.]:
			for i in 5:
				k.face(Vector3(side*12.643,.009,z+.961-i*.491),X*.974,Z*-.141+X*.184,paint,F.PAINT)
	for mark in [Vector2(.0,2.136),Vector2(1.173,-14.629),Vector2(2.163,-28.04)]:
		var tip:=Vector3(mark.x,.008,mark.y)
		k.face(tip,X*.152,-Z*1.541,IVORY,F.PAINT)
		for s in [-1.,1.]:
			k.face(tip+Vector3(s*.191,.003,-.541),X*.186,-Z*.523-X*.407*s,IVORY,F.PAINT)
	for z in [-31.32,-46.166]:
		k.face(Vector3(.0,.014,z),X*4.395,-Z*.148,IRON,F.INOX)
		k.face(Vector3(.0,.016,z+.231),X*4.392,-Z*.163,paint,F.PAINT)
	k.layer=k.fine
	for p in [Vector3(3.19,.013,2.436),Vector3(-9.31,.013,-12.77),Vector3(6.941,.013,-26.322),Vector3(-4.721,.013,-43.11)]:
		k.orient(p,Basis(X,-PI*.5))
		k.ring(Vector3.ZERO,.383,.449,TAR,16)
		k.ring(Z*.003,.358,.39,STEEL,16)
		k.face(Z*.007,X*.43,Y*.457,IRON,F.GRILLE)
		for i in 6:k.face(Z*.004+Y.rotated(Z,i*TAU/6.)*.411,X*.038,Y*.038,TIN)
		k.pop()
	k.layer=k.structure

# The last bays of the covered footbridge are visible behind the
# shutter. Its half gates close on the far side of the fixed bumper.
func _bridge_end()->void:
	k.push(Vector3(.0,.0,1.078))
	k.face(Vector3(.0,.009,-8.013),X*3.68,-Z*16.026,STEEL)
	k.face(Vector3(.0,4.145,-2.8),X*5.292,Z*5.6,TAR,F.RIB)
	k.face(Vector3(.0,4.213,.011),X*5.292,Y*.163,IRON)
	for j in 19:
		k.face(Vector3(.0,.019,-.829-j*.542),X*3.637,-Z*.053,IRON)
	for j in 15:
		k.face(Vector3(.0,4.087,-.392-j*.344),X*5.31,Y*.121,STEEL)
	k.box(Vector3(.0,3.798,-2.801),Vector3(2.624,.178,.511),INK)
	k.face(Vector3(.0,3.708,-2.801),X*2.473,Z*.414,WARM,F.LIT)
	for j in 4:
		var z:float=-.892-j*3.52
		k.box(Vector3(.0,4.059,z),Vector3(4.696,.201,.316),OXIDE)
		for s:float in [-1.,1.]:
			var post:=Vector3(s*2.128,.0,z)
			k.box(post+Y*2.067,Vector3(.189,4.153,.173),RUST)
			k.face(post+Y*2.083+Z*.109,X*.357,Y*4.183,OXIDE)
			k.face(post+Y*3.519-X*s*.534+Z*.103,X*.169,Y*1.105-X*s*1.069,OXIDE)
			if j==3:continue
			var center:=post+Y*2.005-Z*1.76
			for rise:float in [-1.,1.]:
				k.face(center,-Z*3.52+Y*rise*3.371,-Y*s*.144,TIN)
			for h:float in [.619,1.087,3.77]:
				k.face(center+Y*(h-2.005),Z*3.52,Y*s*(.181 if h>3. else .09),OXIDE if h>3. else STEEL)
	for s:float in [-1.,1.]:
		k.face(Vector3(1.49*s,.025,-6.234),X*.069,-Z*12.461,IVORY,F.PAINT)
		k.face(Vector3(1.681*s,.15,-6.234),Z*12.461,Y*s*.056,"bc9b68",F.LIT)
		var near:=X*1.746*s
		k.box(near+Y*.728,Vector3(.219,1.462,.218),IRON)
		k.box(near+Y*1.456,Vector3(.283,.171,.297),STEEL)
		k.face(near+Y*1.467+Z*.153,X*.156,Y*.068,"9b4b34",F.LIT)
		var bar:=X*.817*s
		k.box(bar+Y*1.137,Vector3(1.631,.224,.094),RUST,F.ENAMEL)
		k.face(bar+Y*1.137+Z*.049,X*1.472,Y*.111,IVORY,F.PAINT)
		k.face(bar+Y*.547,X*1.618,Y*.137,STEEL)
		for i in 5:
			k.face(X*(.071+.343*i)*s+Y*.823,X*.068,Y*.721,STEEL)
	# Warm window band of the sorting warehouse at the bottom of the ramp.
	k.face(Vector3(.0,3.211,-15.61),X*16.,Y*9.637,IRON,F.RIB)
	_panes(Vector3(.0,3.817,-15.579),13.66,1.745,9,3)
	k.face(Vector3(.0,1.224,-15.556),X*3.823,Y*3.318,TAR,F.ROLLER)
	k.face(Vector3(.0,2.712,-15.541),X*2.842,Y*.121,WHITE,F.LIT)
	k.pop()

func _transfer()->void:
	k.push(Vector3(.0,.0,11.659),PI)
	if k.arrival!=1:_bridge_end()
	k.box(Vector3(.0,8.718,-3.811),Vector3(40.,8.002,7.55),STEEL,F.RIB)
	k.box(Vector3(.0,12.583,.0),Vector3(41.,.49,2.14),TAR)
	k.face(Vector3(.0,5.378,.033),X*7.211,Y*1.641,IRON,F.ROLLER)
	k.face(Vector3(.0,4.678,.053),X*7.182,Y*.213,RUST,F.ENAMEL)
	k.text("07",Vector3(2.471,5.376,.069),.857,IVORY)
	for s in [-1.,1.]:
		k.box(Vector3(s*11.39,2.32,-3.811),Vector3(17.22,4.84,7.55),STEEL,F.RIB)
		k.face(Vector3(s*18.063,4.851,2.137),Z*s*4.427,Y*9.768,IRON,F.RIB)
		k.face(Vector3(s*3.191,2.311,.037),X*.822,Y*4.65,IRON,F.RIB)
		k.box(Vector3(s*2.128,2.136,.656),Vector3(.333,4.277,1.12),IRON)
		k.face(Vector3(s*2.128,2.063,1.224),X*.186,Y*4.124,OXIDE)
		k.face(Vector3(s*2.128,1.018,1.239),X*.223,Y*.731,STRAW,F.CAUTION)
		k.face(Vector3(s*3.03,2.408,.066),X*.383,Y*3.342,INK,F.GRILLE)
		k.box(Vector3(s*3.797,3.023,.147),Vector3(.416,6.322,.462),TAR)
		k.face(Vector3(s*3.797,1.443,.39),X*.372,Y*2.077,STRAW,F.CAUTION)
		k.box(Vector3(4.807*s,1.373,.315),Vector3(.781,1.976,.58),OLIVE,F.ENAMEL)
		_panel(Vector3(4.807*s,1.374,.62),.692,1.832,IRON)
		k.face(Vector3(4.807*s,1.765,.639),X*.456,Y*.234,STRAW,F.CAUTION)
		k.tube(Vector3(4.804*s,2.331,.289),Vector3(4.804*s,7.201,.289),.113,OXIDE,7,F.INOX,false)
		k.box(Vector3(8.911*s,7.18,.324),Vector3(17.842,.251,.743),STEEL)
		k.tube(Vector3(4.822*s,6.916,.453),Vector3(15.781*s,6.916,.453),.093,TAR,6)
		k.beam(Vector3(s*3.55,7.218,.369),Vector3(s*3.55,6.427,1.186),.141,.161,TIN)
		_panes(Vector3(8.997*s,8.935,.029),14.442,2.528,8,4)
		_louvers(Vector3(8.332*s,3.722,.02),4.329,2.268,5)
		_parcel(Vector3(7.47*s,.0,.81),1.692,1.339,OLIVE if s>.0 else IRON)
		_parcel(Vector3(9.241*s,.0,.81),1.497,.837,RUST)
	k.box(Vector3(.0,6.372,.466),Vector3(9.227,.326,1.667),IRON)
	_lamp(Vector3(.0,6.126,.85),3.718,WARM)
	k.pop()
	k.push(Vector3(.0,.0,-6.846))
	k.box(Vector3(.0,9.263,.0),Vector3(31.982,1.766,1.83),OLIVE,F.RIB)
	k.box(Vector3(.0,10.161,.0),Vector3(32.,.152,2.107),TAR)
	for s in [-1.,1.]:
		k.box(Vector3(.0,8.451,.894*s),Vector3(31.882,.31,.271),IRON)
		k.tube(Vector3(-16.113,8.052,1.287*s),Vector3(16.113,8.052,1.287*s),.194,RUST if s<0. else STEEL,8,F.STEEL,false)
		for i in range(-3,4):
			var at:=Vector3(i*4.432,8.948,s*1.001)
			k.box(at,Vector3(.198,2.253,.196),IRON)
			k.box(at+Vector3(.0,-1.183,.138*s),Vector3(.291,.147,.831),TAR)
			if i<3:
				k.beam(at+Y*1.093,at+X*4.433-Y*.489,.113,.164,STEEL)
		_lamp(Vector3(5.11*s,8.203,1.242),2.129,WHITE,.813)
	_wire(Vector3(-14.769,9.889,2.461),Vector3(14.71,9.336,3.725),1.931,.061)
	_wire(Vector3(-14.769,9.688,2.51),Vector3(14.71,9.156,3.697),2.221)
	k.pop()

func _gallery()->void:
	# The inspection office spans the truck weighbridge. Recessed light
	# through the lattice also makes this a landmark when looking back.
	k.push(Vector3(.0,.0,-20.438))
	k.box(Vector3(.0,7.865,.0),Vector3(31.812,.487,3.684),IRON)
	k.box(Vector3(.0,9.601,.0),Vector3(32.,3.112,2.691),RUST,F.RIB)
	k.box(Vector3(.0,11.261,.0),Vector3(32.667,.378,3.994),TAR)
	_watch_window()
	for a in [0.,PI]:
		k.push(Vector3.ZERO,a)
		if a==.0:
			for s:float in [-1.,1.]:
				_panes(Vector3(8.118*s,9.729,1.37),11.566,1.785,8,-3)
		else:_panes(Vector3(.0,9.729,1.37),27.806,1.785,18,5)
		for i in 12:
			if a==.0 and i in [5,6]:continue
			var x:=i*2.325-13.946
			var start:=Vector3(x,8.126,1.673)
			var end:=start+X*2.323
			k.beam(start+Y*(2.917 if i%2 else .0),end+Y*(.0 if i%2 else 2.917),.209,.184,OXIDE)
			k.box(start+Y*1.489,Vector3(.106,3.,.153),RUST)
			k.face(start+Y*.257+Z*.118,X*.394,Y*.55,IRON,F.ENAMEL)
		k.box(Vector3(.0,8.131,1.621),Vector3(29.759,.367,.387),RUST)
		k.box(Vector3(.0,10.989,1.631),Vector3(29.653,.191,.363),RUST)
		k.face(Vector3(.0,10.958,1.837),X*27.931,Y*.062,TIN,F.INOX)
		for j in range(-2,3):
			var clamp:=Vector3(j*5.611,7.986,1.978)
			k.face(clamp+Z*.092,X*.172,Y*.491,TAR)
			k.face(clamp+Y*.146+Z*.111,X*.073,Y*.061,TIN)
		k.tube(Vector3(-15.,7.942,1.927),Vector3(15.,7.942,1.927),.105,TIN,7,F.INOX,false)
		k.face(Vector3(.0,7.858,3.546 if a==.0 else 1.855),X*4.27,Y*.417,STRAW,F.CAUTION)
		_lamp(Vector3(-4.432,7.441,1.64),2.68,WARM,1.223)
		_lamp(Vector3(6.822,7.441,1.64),2.422,WHITE,1.113)
		k.pop()
	for i in range(-4,5):
		k.box(Vector3(3.169*i,7.526,.0),Vector3(.141,.237,3.639),TAR)
	_wire(Vector3(-14.776,10.841,-2.841),Vector3(14.836,10.683,-2.83),2.615,.065)
	k.pop()
	for s in [-1.,1.]:
		k.push(Vector3(15.411*s,.0,-20.417),-s*PI*.5)
		k.box(Vector3(.0,6.04,-1.173),Vector3(5.927,12.083,4.964),CAST,F.CAST)
		k.box(Vector3(.0,12.168,-1.225),Vector3(6.267,.427,5.671),IRON)
		for end in [-1.,1.]:
			k.box(Vector3(end*2.737,4.011,1.367),Vector3(.416,8.046,.551),STEEL)
		k.face(Vector3(.0,2.352,1.336),X*4.722,Y*4.726,IRON,F.ROLLER)
		k.face(Vector3(.0,.877,1.351),X*4.722,Y*.296,RUST,F.ENAMEL)
		_louvers(Vector3(.0,6.187,1.342),4.133,1.83,5)
		_lamp(Vector3(.0,4.752,1.623),2.87,WARM)
		k.pop()


# Project the weighmaster's desk out over the lanes. The raked panes
# look down at the scales and the desk cuts into the warm backlight.
func _watch_window()->void:
	k.box(Vector3(.0,7.876,2.651),Vector3(4.848,.494,1.763),TAR)
	k.box(Vector3(.0,8.382,2.352),Vector3(4.532,.573,1.924),CYAN,F.ENAMEL)
	k.box(Vector3(.0,11.092,2.708),Vector3(5.082,.344,2.334),IRON)
	k.box(Vector3(.0,10.842,2.373),Vector3(4.552,.318,2.599),TAR)
	var rake:=Y*2.161+Z*.373
	var center:=Vector3(.0,9.647,3.442)
	for s:float in [-1.,1.]:
		k.face(center+X*s*1.913-Z*.642,X*.722-Z*1.286*s,rake,GLASS,F.GLASS)
		k.face(Vector3(s*2.271,9.63,2.214),-Z*s*1.828,Y*2.337,IRON,F.RIB)
		k.face(center+X*s*1.02,X*1.075,rake,"93734f",F.LIT)
		k.face(center+X*s*1.011+rake*.318+Z*.021,X*1.076,rake*.362,"735e46",F.GRILLE)
		for x:float in [.527,1.542]:
			var mid:=center+X*x*s+Z*.061
			k.beam(mid-rake*.5,mid+rake*.5,.098,.154,TAR)
		k.beam(Vector3(s*2.278,8.534,2.764),Vector3(s*2.278,10.783,3.126),.179,.174,STEEL)
		k.face(Vector3(s*1.947,8.493,3.337),X*.254,Y*.082,TIN)
	k.face(center,X*1.076,rake,"b58b56",F.LIT)
	k.face(center+Y*.877+Z*.194,X*1.033,Y*.217,"59493c",F.GRILLE)
	k.box(Vector3(.0,8.638,3.275),Vector3(3.224,.334,.341),TAR)
	k.face(Vector3(.0,10.962,3.885),X*4.847,Y*.078,TIN,F.INOX)
	k.face(Vector3(.0,10.723,3.701),X*3.244,Y*.116,STEEL)
	# Equipment silhouettes behind the outer glazing bars.
	k.face(Vector3(-.087,9.222,3.532),X*.819,Y*.494,INK)
	k.face(Vector3(-.087,8.916,3.529),X*.089,Y*.338,INK)
	k.face(Vector3(.916,9.101,3.549),X*.071,Y*.799-X*.187,TAR)
	k.face(Vector3(.0,8.792,3.518),X*3.224,Y*.116,TAR)
	k.face(Vector3(.833,9.467,3.569),X*.443,Y*.173,IRON)
	k.face(Vector3(.833,9.382,3.579),X*.383,Y*.046,WARM,F.LIT)
	for j in 4:
		k.face(Vector3(-1.363+j*.147,9.084,3.429),X*.128,Y*.475+X*(.122 if j==3 else .0),TAR if j%2 else RUST)

func _approaches()->void:
	# Gatehouses step back at the two reinforcement alleys on each side.
	for side in [-1.,1.]:
		var turn:float=-side*PI*.5
		k.push(Vector3(side*16.537,.0,-1.632),turn)
		_shed(side<.0)
		k.pop()
		for z in [-14.,-41.]:
			k.push(Vector3(side*16.381,.0,z),turn)
			_alley(side*z<0.)
			k.pop()
		k.push(Vector3(15.589*side,.0,-48.357),turn)
		k.box(Vector3(.0,3.874,-2.274),Vector3(9.179,7.809,5.889),CAST,F.CAST)
		k.box(Vector3(.0,7.952,-2.116),Vector3(9.756,.333,6.679),TAR)
		_panes(Vector3(.0,5.768,.699),8.193,1.779,5,1 if side>0. else 4)
		_louvers(Vector3(.0,2.684,.694),4.471,1.461,5)
		_flood(Vector3(.0,4.722,.821),side>0.)
		k.pop()
	k.push(Vector3(-15.991,.0,-30.858),PI*.5)
	_boiler()
	k.pop()
	k.push(Vector3(15.053,.0,-30.837),-PI*.5)
	k.box(Vector3(.0,.174,.0),Vector3(15.094,.377,.781),CAST,F.CAST)
	_rail(Y*.331,15.101,8)
	for s in [-1.,1.]:
		var post:=Vector3(5.554*s,.0,.291)
		k.box(post+Y*2.127,Vector3(.173,4.227,.162),TAR)
		_flood(post+Y*4.175,s<.0)
		k.box(post+Y*.524,Vector3(.451,1.082,.411),STRAW,F.CAUTION)
	k.pop()
	Service.forklift(k,Vector3(-14.763,.0,-3.832),.137)

func _shed(west:bool)->void:
	var paint:=OLIVE if west else CYAN
	k.box(Vector3(.0,5.895,-5.427),Vector3(18.936,11.855,10.796),paint,F.RIB)
	k.box(Vector3(.0,2.974,-.111),Vector3(18.971,5.949,.523),CAST,F.CAST)
	k.box(Vector3(.0,11.962,-4.869),Vector3(19.622,.317,12.314),IRON)
	k.box(Vector3(.0,8.197,.161),Vector3(19.07,.521,.481),RUST)
	_panes(Vector3(.0,9.555,.058),18.534,2.041,14,3 if west else 10)
	for j in range(-1,2):
		var at:=X*6.214*j
		k.box(at+Vector3(-2.871,5.928,.179),Vector3(.383,11.844,.593),STEEL)
		k.box(at+Vector3(-2.871,.594,.301),Vector3(.651,1.192,.731),IRON)
		k.face(at+Vector3(-2.871,.76,.682),X*.531,Y*.63,STRAW,F.CAUTION)
		if j==(1 if west else 0):
			_louvers(at+Vector3(.187,4.123,.21),4.338,1.478,4)
			_panes(at+Vector3(.187,1.961,.201),4.338,1.831,4,1)
			k.face(at+Vector3(.197,.521,.217),X*4.527,Y*.169,paint)
		else:
			k.face(at+Vector3(.141,2.702,.184),X*5.381,Y*5.379,TAR,F.ROLLER)
			k.face(at+Vector3(.141,1.193,.195),X*5.365,Y*.252,paint)
			k.text("07" if west else "08",at+Vector3(1.835,4.361,.205),.679,IVORY)
			for i in range(-2,3):
				var slit:=at+Vector3(.146+i*.921,2.153,.201)
				k.face(slit,X*.841,Y*.458,INK)
				k.face(slit+Z*.011,X*.742,Y*.369,GLASS,F.GLASS)
		k.box(at+Vector3(.063,5.851,.893),Vector3(5.982,.219,1.942),IRON)
		if j!=0:_lamp(at+Vector3(.116,5.641,1.663),2.457,WARM if west else WHITE)
		for s in [-1.,1.]:
			k.beam(at+Vector3(s*2.526,6.899,.064),at+Vector3(s*2.526,5.923,1.717),.118,.116,TAR)
	k.tube(Vector3(8.832,.0,.47),Vector3(8.832,11.946,.47),.133,TIN,7,F.INOX,false)

func _alley(cold:bool)->void:
	# Light catches the long return walls beyond the boundary. Keep the
	# middle five metres unobstructed all the way out to the inset door.
	k.box(Vector3(.0,5.746,-3.236),Vector3(6.293,1.794,9.672),IRON,F.RIB)
	k.box(Vector3(.0,2.503,-7.692),Vector3(6.133,5.286,.643),TAR,F.ROLLER)
	k.face(Vector3(.0,1.211,-7.335),X*5.744,Y*.224,RUST)
	for s in [-1.,1.]:
		k.box(Vector3(2.954*s,2.394,-3.661),Vector3(.637,5.011,10.243),CAST,F.CAST)
		k.box(Vector3(2.828*s,2.516,1.614),Vector3(.473,5.223,.377),STEEL)
		k.face(Vector3(2.828*s,1.438,1.818),X*.394,Y*1.248,STRAW,F.CAUTION)
		k.face(Vector3(2.828*s,3.886,1.818),X*.128,Y*.701,WHITE,F.LIT)
	k.box(Vector3(.0,4.889,1.442),Vector3(6.314,.342,1.428),TAR)
	_lamp(Vector3(.0,4.596,-.647),2.287,WHITE if cold else WARM)
	_louvers(Vector3(.0,5.789,1.663),4.521,.965,3)

func _boiler()->void:
	k.box(Vector3(.0,4.364,-3.721),Vector3(15.22,8.837,7.406),STEEL,F.CAST)
	k.box(Vector3(.0,8.736,-2.316),Vector3(15.371,.339,10.081),TAR)
	k.box(Vector3(.0,4.969,.957),Vector3(14.944,.333,2.171),IRON)
	_rail(Vector3(3.747,5.126,1.918),7.109,4)
	_panes(Vector3(-3.593,6.721,.026),6.593,1.96,4,0)
	_louvers(Vector3(-4.414,2.066,.047),4.439,2.13,6)
	_lamp(Vector3(4.478,4.651,1.991),3.771,WHITE,1.056)
	for j in 3:
		var p:=Vector3(1.241+j*2.239,.0,.851)
		k.tube(p,p+Y*7.026,.372,RUST if j==1 else IRON,10,F.ENAMEL,false)
		k.bend(p+Y*7.026-Z*.934,Z,Y,.934,.372,RUST if j==1 else IRON,4,8)
		for h in [.439,3.413,6.589]:
			k.tube(p+Y*h,p+Y*(h+.246),.468,STEEL,8)
		k.tube(p+Y*1.74,p+Y*1.74+Z*.861,.14,TIN,8)
		k.ring(p+Y*1.74+Z*.878,.428,.487,OXIDE,16)
		for i in 3:
			var d:=Y.rotated(Z,i*PI/3.)
			k.face(p+Y*1.74+Z*.882,d*.931,d.cross(Z)*-.038,OXIDE)
	for i in 14:
		var stair:=Vector3(-6.931+i*.478,.189+i*.359,1.274)
		k.box(stair,Vector3(.513,.148,1.579),STEEL,F.ENAMEL)
		k.face(stair+Z*.807,X*.481,Y*.133,STRAW,F.PAINT)
		if i%3==0:k.box(stair+Y*.571+Z*.749,Vector3(.088,1.279,.088),TIN)
	k.beam(Vector3(-7.063,1.238,2.025),Vector3(-.491,6.176,2.025),.089,.087,STRAW)
	k.beam(Vector3(-7.063,-.117,2.025),Vector3(-.491,4.821,2.025),.128,.318,IRON)

func _scale_station()->void:
	# Flank the operable shutter. Keep its central opening, guide tracks,
	# controls and indicator lighting entirely separate from this shell.
	k.push(Vector3(.0,.0,-51.791))
	_threshold()
	k.box(Vector3(.0,7.584,1.312),Vector3(30.544,.389,2.941),RUST)
	_rail(Vector3(.0,7.778,2.716),30.126,12)
	for s in [-1.,1.]:
		var at:Vector3=X*9.228*s
		# Split the old headhouse into two lookouts. The railed crossover
		# above K frames the lift, mast and stacks of the next berth.
		var tower:Vector3=X*10.492*s
		k.box(tower+Vector3(.0,9.615,-2.392),Vector3(9.407,4.253,7.363),STEEL,F.RIB)
		k.box(tower+Vector3(.0,11.857,-1.927),Vector3(10.738,.457,9.071),TAR)
		k.face(tower+Vector3(.0,8.194,1.321),X*9.406,Y*.316,CYAN,F.ENAMEL)
		_panes(tower+Vector3(.0,9.647,1.359),8.642,2.317,6,4 if s<0. else 0)
		k.push(tower+Vector3(-s*4.74,9.647,-1.94),-s*PI*.5)
		_panes(Vector3.ZERO,5.953,2.317,4,0 if s>0. else 3)
		k.pop()
		k.box(at+Vector3(.0,5.671,-2.732),Vector3(12.948,3.779,5.547),CAST,F.CAST)
		k.box(at+Vector3(.0,.103,-2.732),Vector3(12.948,.272,5.547),CAST,F.CAST)
		k.face(at+Vector3(.0,.577,.036),X*12.948,Y*.903,CAST,F.CAST)
		for j:float in [-1.,1.]:
			k.box(at+Vector3(j*5.538,2.012,-2.732),Vector3(1.872,3.614,5.547),CAST,F.CAST)
		k.box(Vector3(3.179*s,3.723,.456),Vector3(.777,7.582,1.261),IRON)
		k.face(Vector3(3.179*s,2.034,1.109),X*.521,Y*2.168,STRAW,F.CAUTION)
		k.box(at+Vector3(.0,3.926,.321),Vector3(10.671,.237,1.356),IRON)
		k.box(at+Vector3(.0,.497,.433),Vector3(10.367,.991,.928),IRON,F.CAST)
		k.face(at+Vector3(.0,.788,.904),X*9.983,Y*.181,RUST,F.ENAMEL)
		_office(at,s<.0)
		if s<.0:
			for x in [-2.13,.0,2.13]:_fan(at+Vector3(x,5.411,.157))
		else:_meter(at+Vector3(.0,5.481,.107))
		_flood(Vector3(4.666*s,4.804,.127),s<0.)
		_lamp(at+Vector3(.0,3.664,.711),2.962,WARM)
	k.pop()

func _harbour()->void:
	_tug()
	_dry_dock()
	_gantry(Vector3(-24.1,-.4,-48.113),.31,33.4)
	_gantry(Vector3(33.,-.4,-17.),-1.962,31.)
	# Extend the quay under the recesses and leave open water on the east.
	k.box(Vector3(.0,-1.256,-22.),Vector3(31.998,2.491,72.),IRON,F.CAST)
	k.face(Vector3(-21.992,-.012,-22.),X*12.01,-Z*70.,CAST,F.CAST)
	for z in [.0,-14.,-41.,-50.]:
		k.face(Vector3(21.99,-.016,z),X*12.,-Z*(23. if z==.0 else 8.),CAST,F.CAST)
	k.face(Vector3(32.,-2.099,-17.25),X*67.,-Z*75.5,"223d40",F.SEA)
	for s in [-1.,1.]:
		for i in 9:
			var p:=Vector3(s*(41.+sin(i*6.631)*6.),.0,9.-11.214*i)
			var h:=15.75+10.244*cos(2.321*i+s)
			# Only the inward elevations of the distant sheds face the quay.
			var wall:=p+Y*h*.5
			k.face(wall-X*6.385*s,Z*10.421*s,Y*h,TAR,F.RIB)
			if i>0:k.face(wall+Z*5.21,X*12.771,Y*h,TAR,F.RIB)
			if i<6:k.face(wall-Z*5.21,-X*12.771,Y*h,TAR,F.RIB)
			if i>1 and h>10.:
				k.face(p+Vector3(.0,h-2.347,5.232),X*10.941,Y*1.923,INK,F.GLASS)
				k.face(p+Vector3(1.824*(i%5-2),h-2.287,5.263),X*1.54,Y*1.321,"b09267",F.LIT)
			if s>0. and i in [3,4,5]:
				k.push(p-X*6.419,-PI*.5)
				for j in 2:
					_panes(Vector3(.0,2.919+4.776*j,.0),9.819,1.448,6,(i+2*j)%6)
				k.pop()


# The steel crossing continues 29.47 m to the dry dock. Only its north
# end, port bow and pump platform show through the two dispatch offices.
func _dry_dock()->void:
	k.push(Vector3(.0,.0,-50.681))
	k.face(Vector3(.0,-2.099,-35.319),X*61.,-Z*62.,"223d40",F.SEA)
	k.face(Vector3(.0,.0,-17.41),X*3.68,-Z*24.12,STEEL,F.RIB)
	k.box(Vector3(9.91,-1.309,-35.646),Vector3(27.485,2.605,12.422),IRON,F.CAST)
	k.box(Vector3(-3.425,-1.275,-23.443),Vector3(4.035,2.529,12.048),TAR,F.CAST)
	for s:float in [-1.,1.]:
		var site:=Vector3(1.761*s,.0,-17.41)
		k.face(site+Y*1.076,Z*24.12,Y*.09*s,STRAW,F.ENAMEL)
		for j in 7:
			k.face(site+Vector3(.0,.553,-11.74+j*3.86),X*.139,Y*1.113,STEEL)
	k.box(Vector3(9.21,-.742,-15.739),Vector3(15.3,1.466,13.917),IRON,F.CAST)
	k.push(Vector3(9.23,.0,-8.78))
	_rail(Vector3.ZERO,14.984,5)
	k.box(Vector3(1.345,1.782,-8.214),Vector3(5.416,3.656,4.772),CYAN,F.RIB)
	_panes(Vector3(1.345,2.331,-5.792),4.883,1.488,4,1)
	k.box(Vector3(1.345,3.614,-7.886),Vector3(5.821,.241,5.76),TAR)
	k.pop()
	# Raked stem, sheer stripe and flared shoulders seen end-on.
	k.push(Vector3(-11.5,.0,-8.642))
	var levels:=[.0,.259,.54,.572,1.]
	var plating:=[OXIDE,"2c465a",INK,"2c465a"]
	for s:float in [-1.,1.]:
		var foot:=Vector3(.0,-2.191,-4.122)
		var top:=Y*7.391
		for end:Vector3 in [Vector3(3.884,6.59,-5.456),Vector3(5.35,5.977,-13.094),Vector3(5.35,5.977,-49.)]:
			var rim:=Vector3(end.x*s,end.y,end.z)
			var keel:=Vector3(rim.x*.838,-2.191,rim.z-1.821)
			# Draft marks follow the rake and flare of the stem.
			if top.x==.0:
				for j in 11:
					var level:=.317+j*.022
					var mark:=foot.lerp(top,level)
					var along:=keel.lerp(rim,level)-mark
					k.face(mark+along*.082+Z*.076,along*s*(.097 if j%5==0 else .053),Y*.072,IVORY,F.PAINT)
			for j in 4:
				var a:=foot.lerp(top,levels[j])
				var b:=keel.lerp(rim,levels[j])
				var c:=keel.lerp(rim,levels[j+1])
				var d:=foot.lerp(top,levels[j+1])
				var n:=k.frame.basis*((b-a).cross(d-a).normalized()*s)
				var hue:=k.shade(plating[j],F.ENAMEL)
				if s>0.:k.quad(k.frame*a,k.frame*b,k.frame*c,k.frame*d,n,hue)
				else:k.quad(k.frame*b,k.frame*a,k.frame*d,k.frame*c,n,hue)
			k.face((top+rim)*.5,(rim-top)*s,Y*.251,TIN)
			foot=keel;top=rim
	k.box(Vector3(.0,9.57,-26.917),Vector3(8.173,7.272,13.754),IVORY,F.TILE)
	k.box(Vector3(.0,14.083,-24.719),Vector3(10.329,2.113,10.947),IRON)
	_panes(Vector3(.0,14.166,-19.213),9.842,1.748,6,2)
	k.box(Vector3(.0,15.343,-24.719),Vector3(11.04,.452,11.769),OXIDE)
	k.box(Vector3(.0,16.193,-24.719),Vector3(4.873,1.724,5.281),STEEL,F.GRILLE)
	var mast:=Vector3(.0,16.87,-24.73)
	k.tube(mast,mast+Y*9.118,.312,IVORY,8,F.STEEL,false,.157)
	for y:float in [3.124,6.384]:
		k.box(mast+Y*y,Vector3(5.754,.235,.412),TIN)
		for s:float in [-1.,1.]:
			k.face(mast+Y*(y-.717)+X*1.254*s,X*.16,Y*1.425+X*2.461*s,STEEL)
	k.box(mast+Y*9.175,Vector3(.417,.513,.424),RED,F.LIT)
	for s:float in [-1.,1.]:
		k.face(mast+X*2.52*s+Y*4.244,X*.084,Y*8.847-X*5.043*s,TAR)
	k.pop()
	_gantry(Vector3(1.41,-.4,-22.37),-.073,42.)
	k.face(Vector3(.0,2.377,-42.),X*64.,Y*9.437,IRON,F.RIB)
	k.face(Vector3(.0,4.047,-41.794),X*63.975,Y*2.615,GLASS,F.GLASS)
	for i in 23:
		var q:=Vector3(i*2.636-29.,3.49,-41.677)
		k.face(q+Y*.621,X*.169,Y*2.571,TIN)
		if i%5 in [1,2]:
			k.face(q+X*1.313,X*2.124,Y*1.117,"9b8057",F.LIT)
	# Only the tops of the striped stacks clear the lock roof.
	for i in 2:
		var p:=Vector3(9.638+i*6.373,5.898,-41.116-i*3.691)
		for j in 5:
			var a:=p+Y*j*6.78
			k.tube(a,a+Y*6.78,2.038-.145*j,IVORY if j%2 else "c94b34",8,F.STEEL,false,1.893-.145*j)
		k.tube(p+Y*33.9,p+Y*34.429,1.514,INK,8,F.STEEL,false)
		k.face(p+Y*34.562,X*.25,Y*.289,RED,F.LIT)
	k.pop()

func _lifebuoy(p:Vector3,r:float)->void:
	k.ring(p,r*.571,r,"c04f2d",16,F.ENAMEL)
	for i in 4:
		var spoke:=Y.rotated(Z,PI*(i*.5+.25))
		k.face(p+spoke*r*.784+Z*.008,spoke*r*.391,Z.cross(spoke)*r*.295,IVORY,F.ENAMEL)

func _tug()->void:
	# Low working deck, flared stem and a raised bridge. The quay faces
	# the port side of the boat. Its waterline is below the street.
	k.push(Vector3(20.541,-2.101,-30.661),-PI*.5)
	var hull:=[Vector3(-6.021,.176,1.449),Vector3(-4.476,.0,2.179),Vector3(3.259,.0,2.341),Vector3(5.537,.262,1.497),Vector3(6.849,.817,.119)]
	for j in range(1,hull.size()):
		var a:Vector3=hull[j-1]
		var b:Vector3=hull[j]
		var bands:=[-.484,1.242,1.617,2.077,2.414]
		var color:=[CYAN,RUST,INK,OLIVE]
		for i in 4:
			var lo:float=bands[i]
			var hi:float=bands[i+1]
			var off:=Z*(.09 if i==2 else .0)
			var u:=a+Y*lo+off
			var v:=b+Y*lo+off
			var n:=k.frame.basis*(v-u).cross(Y).normalized()
			k.quad(k.frame*u,k.frame*v,k.frame*(b+Y*hi+off),k.frame*(a+Y*hi+off),n,k.shade(color[i],F.ENAMEL))
		k.beam(a+Y*2.409,b+Y*2.409,.184,.131,STRAW)
		k.beam(a+Y*1.608,b+Y*1.608,.267,.214,TAR)
		k.beam(a+Y*2.049,b+Y*2.049,.267,.116,TAR)
		k.beam(a+Y*3.121,b+Y*3.121,.079,.084,TIN)
		k.beam(b+Y*2.414,b+Y*3.117,.061,.059,TIN)
		k.quad(k.frame*(a+Y*2.376),k.frame*(b+Y*2.376),k.frame*(b+Y*2.376-Z*b.z*2.),k.frame*(a+Y*2.376-Z*a.z*2.),Y,k.shade(IRON))
	k.box(Vector3(-.773,2.738,.0),Vector3(6.646,.984,3.794),CYAN,F.RIB)
	k.box(Vector3(-.758,3.291,.0),Vector3(6.967,.196,4.079),IVORY)
	for i in 5:
		var fender:=Vector3(-4.081+1.746*i,1.846,2.473+.043*i)
		k.ring(fender,.319,.581,INK,12,F.RUBBER)
		k.ring(fender+Z*.029,.443,.514,TAR,12,F.RUBBER)
		for side in [-1.,1.]:
			k.beam(fender+Vector3(side*.237,.467,.0),fender+Vector3(side*.342,1.171,-.284),.055,.047,STEEL)
	# Twin exhausts, access steps and the wheelhouse.
	for s in [-1.,1.]:
		var pipe:=Vector3(-2.888,3.284,1.183*s)
		k.tube(pipe,pipe+Y*2.78,.436,TAR,8)
		k.tube(pipe+Y*1.313,pipe+Y*2.121,.446,RUST,8,F.ENAMEL,false)
		k.tube(pipe+Y*2.57,pipe+Y*2.796,.492,INK,8)
		k.tube(pipe+Y*2.761,pipe+Y*3.061,.274,IRON,7)
	k.box(Vector3(.791,4.529,.0),Vector3(4.35,2.471,3.732),IVORY,F.ENAMEL)
	k.box(Vector3(.791,5.861,.0),Vector3(4.879,.264,4.089),RUST)
	k.box(Vector3(.791,4.974,.0),Vector3(4.439,1.289,3.77),INK)
	_panes(Vector3(.784,4.983,1.901),4.377,1.22,4,1)
	for s in [-1.,1.]:
		k.push(Vector3(.791+2.231*s,4.983,.0),s*PI*.5)
		_panes(Vector3.ZERO,3.629,1.221,3,1)
		k.pop()
	_lifebuoy(Vector3(-.614,3.876,1.912),.455)
	k.text("063",Vector3(1.947,3.843,1.901),.444,TAR)
	var mast:=Vector3(.311,5.991,.0)
	k.tube(mast,mast+Y*3.629,.134,STEEL,7,F.INOX,false,.074)
	k.box(mast+Y*2.311,Vector3(2.737,.112,.135),TAR)
	k.box(mast+Y*3.686,Vector3(1.993,.146,.377),IVORY)
	k.cylinder(mast+Y*3.943,.126,.317,RED,7,F.LIT)
	for s in [-1.,1.]:
		k.beam(mast+X*1.384*s,mast+Y*2.265,.078,.078,IRON)
		k.box(mast+Vector3(s*1.192,2.497,.0),Vector3(.272,.267,.26),WHITE,F.LIT)
		var cleat:=Vector3(s*6.218,2.751,4.829)
		k.cylinder(cleat-Y*.299,.161,.701,TAR,7)
		k.cylinder(cleat+Y*.099,.254,.152,STRAW,7)
		_wire(cleat,Vector3(4.282*s,3.206,1.737),.417,.062)
	k.pop()

func _gantry(p:Vector3,yaw:float,span:float)->void:
	k.push(p,yaw)
	var h:=span*.433
	for s in [-1.,1.]:
		for z in [-2.171,2.171]:
			var foot:=Vector3(s*span*.144,.0,z)
			var head:=Vector3(s*span*.092,h,z*.817)
			k.beam(foot,head,.877,.882,RUST)
			k.beam(foot.lerp(head,.703),head,.881,.889,IVORY)
			k.beam(foot.lerp(head,.418),Vector3(-head.x,h,head.z),.351,.279,OXIDE)
			k.box(foot,Vector3(1.672,2.431,1.719),TAR)
	var root:=Y*h
	k.box(root,Vector3(span,1.601,4.937),RUST,F.RIB)
	k.box(root+Y*.884,Vector3(span*1.018,.211,5.064),OXIDE)
	k.box(root-Y*.738,Vector3(span*.989,.272,5.132),IRON)
	var width:=span/13.
	for j in 13:
		var rib:=root+Vector3((j-6.)*width,.0,2.531)
		k.face(rib,X*.24,Y*1.32+X*(width-.2)*(1. if j%2 else -1.),OXIDE)
		k.face(rib-X*(width*.5),X*.176,Y*1.39,IRON)
		if j%3==1:
			k.box(rib-Y*.763,Vector3(1.466,.247,.453),TAR)
			k.face(rib-Y*.769+Z*.247,X*1.297,Y*.14,WARM,F.LIT)
			k.face(rib-Y*.899,X*1.267,-Z*.429,WARM,F.LIT)
	k.box(root+Vector3(-span*.321,2.599,.0),Vector3(6.317,3.414,4.391),OLIVE,F.RIB)
	_panes(root+Vector3(-span*.321,2.919,2.211),6.184,1.177,5,1)
	for s in [-1.,1.]:
		var tip:Vector3=root+X*span*s*.483
		k.box(tip,Vector3(1.521,1.83,5.067),IVORY)
		k.box(tip+Y*1.116,Vector3(.563,.387,.54),RED,F.LIT)
		var crown:=root+Vector3(-1.832,h*.591,s*1.956)
		k.beam(root+Z*s*1.956,crown,.638,.544,RUST)
		k.beam(root+Vector3(-span*.197,.0,s*1.956),crown,.468,.311,RUST)
		for x in [-.362,.241,.446]:
			k.beam(root+Vector3(x*span,.721,s*1.973),crown-Y*.317,.124,.126,INK)
		k.box(crown,Vector3(.617,.631,.681),RED,F.LIT)
	var trolley:=root+X*span*.276-Y*.93
	k.box(trolley,Vector3(2.434,.972,4.413),TAR)
	for end in [-1.,1.]:
		k.beam(trolley+X*end,trolley-Y*5.714+X*end*.231,.067,.077,INK)
	k.box(trolley-Y*5.806,Vector3(.886,.747,.866),STRAW,F.CAUTION)
	k.ring(trolley-Y*6.505,.276,.418,INK,10)
	k.pop()


func _threshold()->void:
	# Datum is 1.111 m behind the moving K shutter. The stationary reveal
	# ends just inside its guides so no hard edge shows through the slats.
	k.box(Vector3(.0,3.734,-1.796),Vector3(6.288,7.668,4.379),TAR,F.CAST)
	k.box(Vector3(.0,5.373,.748),Vector3(5.722,4.257,.647),CYAN,F.RIB)
	k.box(Vector3(.0,3.712,.613),Vector3(5.489,.261,1.469),IRON)
	k.face(Vector3(.0,3.538,1.173),X*3.904,Y*.103,WHITE,F.LIT)
	var signboard:=Vector3(.0,5.441,1.139)
	k.box(signboard,Vector3(4.837,2.207,.12),TAR,F.ENAMEL)
	k.face(signboard+Z*.069,X*4.673,Y*2.038,IRON,F.ENAMEL)
	k.text("K",signboard+Vector3(-1.347,.018,.087),1.371,IVORY)
	k.face(signboard+Vector3(-.399,.01,.087),X*.042,Y*1.687,STRAW)
	# A single two-sail freight mark echoes the river cranes.
	var o:=signboard+Vector3(.927,.0,.091)
	k.tri(o-X*.916-Y*.271,o-X*.12-Y*.271,o+X*.114+Y*.752,IVORY,F.PAINT)
	k.tri(o-Y*.271,o+X*.857-Y*.271,o+X*.253+Y*.524,STRAW,F.PAINT)
	k.face(o-Y*.521,X*1.748,Y*.164+X*.121,TIN,F.PAINT)
	k.box(signboard+Vector3(.0,1.234,.214),Vector3(4.992,.174,.622),IRON,F.ENAMEL)
	k.face(signboard+Vector3(.0,1.142,.361),X*2.711,Z*.158,WHITE,F.LIT)
	for s in [-1.,1.]:
		k.box(Vector3(2.431*s,1.645,.623),Vector3(.744,3.313,.849),STEEL,F.ENAMEL)
		k.box(Vector3(2.579*s,4.949,1.069),Vector3(.151,3.493,.233),TIN)
		for h in [4.452,6.418]:
			k.face(Vector3(s*2.187,h,1.241),X*.094,Y*.088,TIN)
		for y in [.349,1.064,2.673]:
			k.face(Vector3(2.431*s,y,1.056),X*.511,Y*.059,INK)
		k.beam(Vector3(s*3.219,6.191,.98),Vector3(s*3.219,7.516,2.558),.281,.247,STEEL)
		k.tube(Vector3(3.879*s,.0,.413),Vector3(3.879*s,7.462,.413),.117,OXIDE,7,F.ENAMEL,false)
		for y in [.748,2.273,3.389,5.687]:
			k.tube(Vector3(3.879*s,y,.413),Vector3(3.879*s,y+.123,.413),.152,TIN,7,F.INOX,false)
		_wire(Vector3(3.973*s,7.31,1.035),Vector3(13.104*s,7.328,1.018),.788 if s<.0 else .463)
		_wire(Vector3(3.973*s,7.309,1.112),Vector3(13.104*s,7.328,1.121),.483 if s<.0 else .885)

func _office(at:Vector3,occupied:bool)->void:
	# Real returns and a ledge behind the counter. Lit transoms leave the
	# desk and the stacked dispatch folders readable below the blinds.
	k.push(at)
	# The middle sash opens on a deep dispatch room. A second set of
	# uprights at the back gives a sightline across the new basin.
	k.face(Vector3(.0,.786,-5.448),X*9.283,Y*1.128,IRON)
	for x in [-3.237,.623,3.237]:
		k.face(Vector3(x,2.428,-5.415),X*.142,Y*2.742,STEEL)
	k.face(Vector3(.0,3.741,-3.611),X*2.783,Z*.326,"c0bba9",F.LIT)
	k.box(Vector3(.0,1.064,.227),Vector3(10.271,.151,1.946),STEEL)
	for i in range(-3,4):
		var x:=i*1.383
		var glow:=i<=-2 if occupied else i==2
		var tone:="d2ad77" if glow else "637871"
		var pane:=Vector3(x,2.657,.121)
		if abs(i)>=2:
			k.face(pane-Y*.254,X*1.389,Y*2.563,tone,F.LIT if glow else F.GLASS)
		var drop:=.255+.219*posmod(i+int(occupied),4)
		k.face(Vector3(x,3.672-drop*.5,.157),X*1.324,Y*drop,"806b4e" if glow else IRON,F.GRILLE)
		var jamb:=Vector3(x-.691,2.43,.865)
		k.box(jamb,Vector3(.071,2.622,.144),TAR)
		if i==-3 or i==3:
			k.box(Vector3(x,1.693,.633),Vector3(1.219,1.235,.416),IRON,F.TILE)
			for j in 3:k.face(Vector3(x,1.44+j*.351,.859),X*.429,Y*.05,TIN)
	k.box(Vector3(4.838,2.43,.865),Vector3(.071,2.622,.144),TAR)
	k.box(Vector3(.0,2.631,.881),Vector3(9.691,.087,.121),IRON)
	for s in [-1.,1.]:
		k.box(Vector3(4.957*s,2.279,.544),Vector3(.182,3.053,1.04),STEEL)
		var screen:=Vector3(s*1.382,1.741,.617)
		k.box(screen-Y*.362-Z*.105,Vector3(.169,.524,.14),INK)
		k.box(screen-Y*.582-Z*.074,Vector3(.417,.052,.312),TAR)
		k.box(screen,Vector3(.981,.592,.119),TAR)
		k.face(screen+Z*.069,X*.841,Y*.46,"517067",F.SCAN if occupied else F.GLASS)
		k.face(screen+Z*.08-Y*.283,X*.061,Y*.024,WARM,F.LIT)
	var prior:=k.layer
	k.layer=k.fine
	if occupied:_dispatch()
	else:_tides()
	Service.files(k,Vector3(.861,1.142,.865),.166)
	if occupied:Service.mug(k,Vector3(.172,1.142,.685))
	else:Service.flask(k,Vector3(-.332,1.142,.767))
	for j in 7:
		var file:=Vector3(-3.823+j*.146,1.382,.611)
		k.box(file,Vector3(.124,.483,.349),OLIVE if j%3 else RUST)
		k.face(file+Z*.188+Y*.097,X*.081,Y*.161,IVORY)
	k.layer=prior
	k.pop()

# A safety coat folded over a pulled-out chair, and a desk radio
# beside the unfinished weigh bill. All sit behind the fixed counter.
func _dispatch()->void:
	k.push(Vector3(.194,.238,-1.479),-.418)
	k.box(Y*.342,Vector3(.133,.689,.133),STEEL)
	k.box(Y*.698,Vector3(.628,.126,.579),INK,F.RUBBER)
	k.box(Vector3(.0,1.056,-.241),Vector3(.627,.772,.147),IRON,F.RUBBER)
	k.orient(Vector3(.058,1.207,-.089),Basis(X,-.18))
	k.box(Vector3.ZERO,Vector3(.455,.516,.099),"c36533",F.FAIR)
	k.face(Vector3(-.106,.026,.054),X*.062,Y*.451,IVORY,F.FAIR)
	k.face(Vector3(.138,.026,.054),X*.062,Y*.451,IVORY,F.FAIR)
	k.face(Vector3(.0,-.091,.057),X*.451,Y*.072,IVORY,F.FAIR)
	k.face(Vector3(.0,.006,.061),X*.018,Y*.511,INK)
	k.pop()
	k.box(Vector3(.058,1.436,-.233),Vector3(.455,.068,.239),"c36533",F.FAIR)
	k.pop()
	k.push(Vector3(-.391,1.141,.628),.127)
	k.box(Y*.118,Vector3(.42,.227,.281),TAR,F.RUBBER)
	k.face(Vector3(-.076,.12,.146),X*.212,Y*.184,INK,F.GRILLE)
	k.face(Vector3(.116,.173,.146),X*.109,Y*.048,"cc8354",F.LIT)
	k.box(Vector3(.158,.456,-.091),Vector3(.018,.489,.019),TAR)
	for i in 2:
		var dial:=Vector3(.081+.066*i,.078,.137)
		k.tube(dial,dial+Z*.058,.024,TIN,6,F.INOX)
	k.pop()

func _tides()->void:
	# A tide trace and overlapped duty slips clipped to the east window.
	k.push(Vector3(2.812,2.02,.198),-.055)
	k.face(Vector3.ZERO,X*1.074,Y*.832,"89583b")
	k.face(Z*.014,X*1.014,Y*.778,"acab91",F.FAIR)
	for i in 5:
		k.face(Vector3(.0,.283-.098*i,.026),X*.946,Y*.013,STEEL)
	var a:=Vector3(-.462,.0,.031)
	for j in 12:
		var b:=Vector3(-.462+.077*(j+1),.086+.134*sin(.776*j),.031)
		k.face((a+b)*.5,b-a,Y*.022,CYAN)
		a=b
	for i in 3:
		var p:=Vector3(-.32+i*.306,-.315,.039)
		k.face(p,X*.249,Y*.368+X*(i-1)*.067,IVORY,F.FAIR)
		k.face(p+Y*.121+Z*.013,X*.173,Y*.053,OXIDE if i==1 else CYAN)
		k.face(p-Y*.042+Z*.013,X*.176,Y*.164,"9c9d91",F.GRILLE)
	k.pop()

func _fan(at:Vector3)->void:
	# Rotor UVs are pivots in world XY, so only the north-facing machines
	# use the moving finish. No animation nodes or local clocks are needed.
	k.box(at,Vector3(2.013,2.024,.174),STEEL,F.ENAMEL)
	k.ring(at+Z*.095,.831,.981,TAR,18)
	k.face(at+Z*.108,X*1.74,Y*1.74,INK,F.GRILLE)
	k.ring(at+Z*.131,.802,.894,IRON,18)
	for j in 6:
		var rad:=Y.rotated(Z,TAU*j/6.)
		var tangent:=rad.cross(Z)
		k.vane(at,rad*.47+Z*.147,tangent*.251,rad*.601+tangent*.144,STEEL)
	k.tube(at+Z*.121,at+Z*.233,.196,TIN,10)
	for i in 3:
		var edge:=X.rotated(Z,PI*i/3.)
		k.face(at+Z*.251,edge*1.689,Z.cross(edge)*.042,TAR)

func _meter(at:Vector3)->void:
	# The load cell dial is mechanical, with a brass telltale at the limit.
	k.box(at,Vector3(7.224,2.033,.338),CYAN,F.ENAMEL)
	_louvers(at+Vector3(1.322,.0,.201),4.232,1.593,5)
	var gauge:=at+Vector3(-2.073,.0,.264)
	k.tube(gauge-Z*.132,gauge+Z*.052,.881,TAR,16)
	k.tube(gauge+Z*.053,gauge+Z*.071,.739,"b7ac84",16,F.FAIR)
	k.ring(gauge+Z*.086,.728,.771,TIN,20)
	for i in range(-5,6):
		var rad:=Y.rotated(Z,i*.386)
		k.face(gauge+Z*.094+rad*.561,rad*.213,Z.cross(rad)*.05,INK)
	k.face(gauge+Z*.102+Vector3(-.173,.137,.0),X*.096,Y*.516-X*.653,RUST)
	k.text("80 t",gauge+Z*.111-Y*.371,.207,TAR)


func _parcel(p:Vector3,w:float,h:float,paint:String)->void:
	# Customs samples on fork pallets outside the surveyed cover.
	k.push(p)
	k.box(Y*.087,Vector3(w+.133,.173,1.208),"68513a",F.ENAMEL)
	k.box(Y*(.168+h*.5),Vector3(w,h,1.109),paint,F.RIB)
	for s in [-1.,1.]:
		k.face(Vector3(s*w*.256,.083,.611),X*.312,Y*.103,INK)
		k.box(Vector3(s*w*.331,.177+h*.5,.0),Vector3(.074,h+.032,1.148),TAR,F.RUBBER)
	k.face(Vector3(.0,.172+h*.5,.567),X*.409,Y*.286,IVORY)
	k.face(Vector3(.0,.221+h*.5,.574),X*.409,Y*.077,RUST)
	k.pop()

func _panel(p:Vector3,w:float,h:float,paint:String)->void:
	k.face(p,X*w,Y*h,paint,F.ENAMEL)
	k.face(p+Z*.013-Y*(h*.5-.031),X*w,Y*.058,TAR)
	k.face(p+Z*.014+Y*(h*.5-.032),X*w,Y*.042,STEEL)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			k.face(p+Vector3(s*(w*.5-.106),t*(h*.5-.118),.018),X*.059,Y*.061,TIN,F.INOX)

func _service_spine()->void:
	for side in [-1.,1.]:
		k.push(Vector3(13.991*side,.0,-20.43),-PI*.5*side)
		# Conduit clamps and shutter motors on each bridge abutment.
		for s in [-1.,1.]:
			var conduit:=Vector3(s*2.418,.0,.059)
			k.tube(conduit,conduit+Y*7.164,.079,OXIDE,6,F.INOX,false)
			for j in 4:
				var clamp:=conduit+Y*(.623+1.817*j)
				k.face(clamp+Z*.084,X*.257,Y*.118,TIN,F.INOX)
			k.box(Vector3(s*2.787,1.567,.303),Vector3(.442,1.094,.119),RUST,F.ENAMEL)
			k.face(Vector3(s*2.787,1.567,.371),X*.299,Y*.923,STRAW,F.CAUTION)
		for j in range(-1,2):
			var slit:=Vector3(j*1.04,2.281,-.216)
			k.face(slit,X*.868,Y*.396,INK)
			k.face(slit+Z*.012,X*.706,Y*.231,GLASS,F.GLASS)
		k.text("B1" if side<.0 else "B2",Vector3(-1.138,3.783,-.213),.511,IVORY)
		k.pop()
		# The hard returns facing the mooring berth have a pair of
		# hydraulic risers, with inspection bands and a wall drain.
		k.push(Vector3(16.211*side,.0,-23.456),PI)
		for i in 2:
			var pipe:=Vector3(.569*i,.0,.198)
			k.tube(pipe,pipe+Y*11.97,.194,OXIDE if i else TIN,8,F.ENAMEL,false)
			for j in 4:
				var band:=pipe+Y*(1.481+2.682*j)
				k.tube(band,band+Y*.149,.263,TAR,7,F.STEEL,false)
		_panel(Vector3(-1.393,3.387,.08),1.731,4.529,IRON)
		_louvers(Vector3(-1.397,2.891,.137),1.425,2.727,7)
		k.pop()
		# A crane runway extends above the warehouse. Keep the electrical
		# trays tucked behind the truss, well clear of the searching lamps.
		var post:=Vector3(side*13.996,.0,-11.472)
		k.box(post+Y*4.662,Vector3(.572,9.369,.631),IRON)
		k.box(post+Y*.564,Vector3(.813,1.141,.832),CAST,F.CAST)
		for y in [1.21,5.992,8.893]:
			k.box(post+Y*y,Vector3(.695,.331,.729),OXIDE,F.ENAMEL)
		k.box(post+Vector3(.0,8.073,-4.362),Vector3(.477,.441,11.357),IRON)
		k.beam(post+Y*5.921,post+Vector3(.0,8.013,-2.911),.211,.247,STEEL)
		_wire(post+Y*7.977,post+Vector3(.0,7.911,-6.251),.642,.071)
		k.push(Vector3(side*18.451,.0,-37.674))
		_panel(Vector3(.0,2.539,.044),2.239,3.967,STEEL)
		k.face(Vector3(.0,3.168,.062),X*1.774,Y*1.002,GLASS,F.GLASS)
		k.face(Vector3(.0,3.537,.075),X*1.755,Y*.193,TAR,F.GRILLE)
		k.face(Vector3(.0,1.576,.073),X*1.615,Y*.376,TAR,F.GRILLE)
		k.box(Vector3(.716,2.327,.129),Vector3(.091,.366,.142),TIN)
		k.pop()
	# The east bank has the tug's shore power cabinet and flotation ring.
	k.push(Vector3(14.337,.0,-30.837),-PI*.5)
	k.box(Vector3(-4.393,1.089,.0),Vector3(1.196,2.184,.619),OLIVE,F.ENAMEL)
	_panel(Vector3(-4.393,1.097,.324),1.041,1.831,IRON)
	_louvers(Vector3(-4.393,.684,.381),.867,.612,3)
	k.face(Vector3(-4.393,1.561,.386),X*.368+Y*.369,Y*.368-X*.369,STRAW)
	k.face(Vector3(-4.393,1.562,.401),X*.079,Y*.282-X*.114,TAR)
	var bracket:=Vector3(3.616,.0,.0)
	k.box(bracket+Y*.839,Vector3(.193,1.731,.16),STEEL)
	k.box(bracket+Y*1.464,Vector3(1.206,1.302,.163),CYAN)
	_lifebuoy(bracket+Vector3(.0,1.444,.108),.531)
	k.pop()
	for i in 3:
		_parcel(Vector3(-14.398,.0,1.828+1.458*i),1.401,.963+.248*i,OLIVE if i%2 else RUST)
	k.push(Vector3(14.76,.0,-4.716),-PI*.5)
	_parcel(Vector3(.0,.0,.0),2.043,.981,"7d6553")
	_parcel(Vector3(.181,1.171,.0),1.238,.677,OLIVE)
	_parcel(Vector3(2.177,.0,.0),1.611,1.361,IRON)
	k.pop()
	k.push(Vector3(13.927,.0,-46.329),-PI*.5)
	_parcel(Vector3(.0,.0,.0),1.988,1.132,OLIVE)
	k.pop()
	k.layer=k.fine
	Service.extinguish(k,Vector3(-13.986,.0,-45.916))
	Service.extinguish(k,Vector3(15.241,.0,1.624))
	k.layer=k.structure

