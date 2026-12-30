## godot --headless --path game --script ../pipeline/vault_bake.gd
## Moving leaves, status lights and the optical scanner get separate batches.
extends SceneTree
const Forms=preload("vault_forms.gd")
const Contacts=preload("vault_contact.gd")
const Detail=preload("vault_dress.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const PI2:=PI*.5
const I:=Basis.IDENTITY
const P:=Forms.PAINT
const M:=Forms.STEEL
const C:=Forms.CONCRETE
const H:=Forms.SHADE
const E:=Forms.LAMP
const G:=Forms.GLASS
const T:=Forms.STATUS
const A:=Forms.ALERT
const S:=Forms.SCAN
const F:=Forms.SCREEN
const L:=Forms.SIGN
const DARK:=Color("151f27")
const INK:=Color("0c1419")
const GUN:=Color("2c3b42")
const PALE:=Color("9aafa8")
const ALLOY:=Color("526069")
const STEEL:=Color("81919a")
const BONE:=Color("d9e6da")
const TEAL:=Color("2d686c")
const RUBBER:=Color("101817")
const WHITE:=Color("f3fdf0")
const SKY:=Color("a5e8f2")
const COOL:=Color("79ced2")
const AMBER:=Color("ee9a47")
const BRASS:=Color("c88646")
const BLOOD:=Color("7c282b")

var b:=Detail.new()
var stage:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var triangles:=0

func _initialize()->void:
	rng.seed=12378
	stage.name="Isolation03"
	_walkway()
	b.entry()
	_flush("Walkway")
	for side in [-1,1]:
		_leaf(side)
		b.leaf(side)
		_flush("East" if side>0 else "West")
		_pins(side)
		b.piston(side)
		_flush("PinsE" if side>0 else "PinsW")
	_scanner()
	b.iris()
	_flush("Reader")
	_tunnel()
	b.tunnel()
	_flush("Tunnel")
	_rooms()
	b.sanctuary()
	_flush("Clinic")
	b.microscopy()
	_flush("Outpost")
	_archive()
	_flush("Archive")
	b.desk()
	_flush("Records")
	_cover()
	b.seal()
	_flush("Veil")
	_props()
	const MAP:="res://shots/vault_contact.res"
	if not OS.get_cmdline_user_args().has("preview") or not FileAccess.file_exists(MAP):
		if Contacts.new().bake(stage,MAP)!=OK:
			push_error("Unable to save contact map")
			quit(1)
			return
	var packed:=PackedScene.new()
	if packed.pack(stage)!=OK:
		push_error("Failed to pack vault")
		quit(1)
		return
	if ResourceSaver.save(packed,"res://shots/vault_set.scn",ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Failed to save vault")
		quit(1)
		return
	print("Vault ",triangles," triangles · ",stage.get_child_count()," mesh batches")
	stage.free()
	quit()

func _flush(key:String)->void:
	var obj:=MeshInstance3D.new()
	var radius:=.137
	match key:
		"Backup","Injector":radius=.006
		"Pool","Sparks":radius=0.
		"Reader","Records":radius=.028
		"PinsW","PinsE":radius=.051
		"Clinic","Outpost","Tunnel","Veil":radius=.29
	obj.mesh=b.bake(.0 if OS.get_cmdline_user_args().has("preview") else radius)
	obj.name=key
	stage.add_child(obj)
	obj.owner=stage
	var count:int=obj.mesh.surface_get_array_index_len(0)/3
	print(key," ",count)
	triangles+=count
	b=Detail.new()

func _walkway()->void:
	# Resin floor under the doors. Rails pass through the seal.
	b.tile(Vector3(0.,0.,-1.5),X*12.,-Z*20.,Color("576663"),Forms.FLOOR)
	for i in [-1,1]:
		b.tile(Vector3(1.87*i,.002,4.2),X*.061,-Z*6.9,AMBER,P)
		b.tile(Vector3(1.775*i,.002,4.2),X*.012,-Z*6.9,PALE,P)
		for n in 22:
			b.tile(Vector3((2.34+(.14 if n%4==0 else 0.))*i,.002,.94+.23*n),X*(.8 if n%4==0 else .5),-Z*.027,STEEL,M)
		for j in 2:
			b.tile(Vector3(0,.003,(.29+.135*j)*i),X*4.46,-Z*.066,DARK,M)
			b.tile(Vector3(0,.004,(.32+.135*j)*i),X*4.46,-Z*.015,STEEL,M)
		b.tile(Vector3(4.13*i,.002,4.4),X*.13,-Z*8.,DARK,P)
	for j in 20:
		b.tile(Vector3(-2.22+.23*j,.003,.792),Vector3(.08,0,.21),X*.093,AMBER if j%3 else STEEL,P)
	for side in [-1,1]:
		# Deep fixed bulkhead; a pocket lets the door travel into the wall.
		var x:float=3.838*side
		b.box(Vector3(x,2.52,-.835),Vector3(3.35,5.05,.34),Color("475863"),C)
		b.box(Vector3(x,2.52,.943),Vector3(3.35,5.05,.43),Color("30404b"),C)
		b.box(Vector3(x,2.49,1.162),Vector3(3.32,4.96,.014),GUN,P)
		for n in 4:
			var front:=Vector3((2.59+.837*n)*side,2.41,1.18)
			b.box(front,Vector3(.821,4.81,.042),Color("43545b").darkened(.07*(n%3)),M)
			for k in [0,1]:
				b.box(front+Y*(2.055*k-1.03)+Z*.02,Vector3(.673,1.96,.044),GUN,M)
				b.box(front+Y*(2.055*k-1.03)+Z*.037,Vector3(.63,1.91,.04),Color("39494f"),P)
		for h in [.19,1.12,3.68,4.31]:
			b.box(Vector3(x,h,1.225),Vector3(3.32,.1,.1),DARK,M)
			b.tile(Vector3(x,h+.018,1.279),X*3.32,Y*.017,STEEL,M)
		# Nested blast frame in brushed steel, clipped shoulders and rubber baffles.
		for j in 4:
			var sx:float=(2.029+j*.039)*side
			var z:float=.68+.135*j
			var height:float=3.22+j*.05
			var shade:Color=[DARK,STEEL,GUN,ALLOY][j]
			b.box(Vector3(sx,height*.5,z),Vector3(.086,height,.139),shade,M)
			b.beam(Vector3(sx,height-.024,z),Vector3(sx-.455*side,height+.417,z),.098,.137,shade,M)
			if side==1:b.box(Vector3(0,height+.411,z),Vector3(absf(sx)*2.-.884,.09,.14),shade,M)
			if j==0:b.box(Vector3(2.127*side,1.88,-.575),Vector3(.094,3.76,.14),GUN,M)
			if j in [1,3]:
				for k in 9:b.barrel(Vector3(sx,.118+.369*k,z+.072),Z,.023,.015,INK,M,6)
		# Wrapped threshold reinforcement, removable strut plates and bearings.
		for layer in 3:
			var plate:=Vector3(2.285*side,.637+1.112*layer,1.25)
			b.plate(plate,Vector3(.268,1.087,.137),.045,GUN,M,I,1)
			b.plate(plate+Z*.067,Vector3(.194,.935,.039),.022,ALLOY,M,I,1)
			for dy in [-.413,.413]:
				b.pin(plate+Vector3(0.,dy,.09),.031)
		for j in 7:
			b.beam(Vector3(2.214*side,.281+j*.152,1.347),Vector3(2.356*side,.358+j*.152,1.347),.067,.006,AMBER if j%3 else BRASS,P)
		b.plate(Vector3(2.29*side,2.266,1.34),Vector3(.088,1.787,.094),.02,INK,M,I,1)
		b.tile(Vector3(2.29*side,2.266,1.394),X*.044,Y*1.665,WHITE,T)
		# Pressure return pipes and lower channel bumpers.
		for k in 3:
			var y:=.53+.137*k
			b.rod(Vector3(2.631*side,y,1.38),Vector3(5.08*side,y,1.38),.053,[DARK,GUN,BRASS][k],M,8)
		for c in 5:
			b.box(Vector3((2.756+.59*c)*side,.674,1.376),Vector3(.051,.435,.159),STEEL,M)
		for k in 6:
			b.tile(Vector3(3.42*side,3.43-k*.092,1.253),X*1.38,Y*.063,DARK,M)
		b.box(Vector3((3.27)*side,2.359,1.26),Vector3(.77,.068,.077),INK,M)
		b.tile(Vector3((3.27)*side,2.359,1.306),X*.583,Y*.039,WHITE,E)
		# Back side revealed after the short.
		b.box(Vector3(3.86*side,2.1,-1.037),Vector3(3.265,4.2,.097),PALE,P)
		b.box(Vector3(3.837*side,1.17,-1.112),Vector3(3.26,.32,.09),TEAL,P)
		b.box(Vector3(2.3*side,2.12,-1.133),Vector3(.18,4.18,.18),STEEL,M)
	b.box(Vector3(0,4.43,0),Vector3(4.391,1.33,2.219),ALLOY,M)
	b.box(Vector3(0,4.15,1.208),Vector3(4.257,.623,.22),DARK,M)
	b.box(Vector3(0,4.113,1.327),Vector3(3.664,.428,.047),GUN,P)
	b.tile(Vector3(0,3.983,1.359),X*3.12,Y*.026,AMBER,P)
	b.box(Vector3(0,4.506,1.565),Vector3(3.21,.145,.745),INK,M)
	b.tile(Vector3(0,4.421,1.678),X*2.85,Z*.26,SKY,E)
	for s in [-1,1]:
		b.tile(Vector3(1.43*s,4.167,1.36),X*.34,Y*.056,WHITE,T)
		b.tile(Vector3(1.71*s,4.167,1.36),X*.107,Y*.056,WHITE,T)

func _leaf(side:int)->void:
	var x:=1.082*side
	var yc:=1.86
	const HEIGHT:=3.793
	b.box(Vector3(x,yc,0.),Vector3(2.15,HEIGHT,.82),Color("283740"),M)
	b.box(Vector3(x,yc,.425),Vector3(2.119,3.712,.05),Color("627278"),P)
	b.box(Vector3(x,yc,-.43),Vector3(2.116,3.72,.051),Color("516366"),P)
	for k in 3:
		var anchor:=Vector3((.79+.57*k)*side,yc,.459)
		b.box(anchor,Vector3(.531,3.612,.041),ALLOY,M)
		b.plate(anchor+Z*.021,Vector3(.468,3.51,.035),.039,Color("415158") if k<2 else GUN,P,I,1)
		b.box(anchor-Z*.936,Vector3(.494,3.54,.057),ALLOY,M)
		for j in 5:
			var yy:=.25+j*.824
			b.barrel(Vector3(anchor.x-.176,yy,.51),Z,.023,.019,DARK,M,6)
			b.barrel(Vector3(anchor.x+.176,yy,.51),Z,.023,.019,DARK,M,6)
	b.plate(Vector3(.242*side,yc,.486),Vector3(.409,3.625,.118),.051,Color("5b696c"),M,I,1)
	b.box(Vector3(.059*side,yc,.544),Vector3(.062,3.544,.046),INK,P)
	b.box(Vector3(.019*side,yc,0),Vector3(.038,3.59,.905),DARK,M)
	for k in 6:
		var y:=.273+k*.645
		b.plate(Vector3(1.226*side,y,.498),Vector3(1.493,.114,.092),.023,GUN,M,I,1)
		for xx in [.604,1.72]:
			b.pin(Vector3(xx*side,y,.546),.024)
	for k in 4:
		var y:float=[.508,1.04,2.681,3.245][k]
		b.plate(Vector3(.504*side,y,.559),Vector3(.881,.276,.138),.041,ALLOY,M,I,1)
		b.box(Vector3(.431*side,y,.629),Vector3(.779,.155,.056),DARK,M)
		b.box(Vector3(.471*side,y,.653),Vector3(.412,.132,.044),INK,P)
		for a in [-1,1]:
			b.pin(Vector3(.854*side,y+.071*a,.635),.035)
	# Half-round interlock split across the two sliding panels.
	var pos:=Vector3(0,yc,.585)
	for item in [[.753,.13,.108,DARK,M],[.72,.045,.141,STEEL,M],[.645,.03,.08,AMBER,P],[.596,.584,.089,GUN,M],[.561,.538,.114,Color("536269"),M],[.491,.467,.138,DARK,M],[.435,.386,.147,ALLOY,M],[.223,.038,.163,STEEL,M],[.185,.082,.171,GUN,M],[.115,.095,.198,INK,M],[.09,.061,.203,WHITE,T]]:
		b.half_band(pos,item[0],item[1],item[2],side,item[3],item[4],30)
	for k in 14:
		var angle:float=PI*((.5+k)/14.-.5)+(0. if side>0 else PI)
		var v:=Vector3(cos(angle),sin(angle),0.)
		b.box(pos+v*.358+Z*.083,Vector3(.219,.051,.051),DARK if k%2 else Color("536163"),M,Basis(Z,angle))
		if k%2==1:b.pin(pos+v*.667+Z*.081,.036)
		else:b.box(pos+v*.666+Z*.079,Vector3(.04,.025,.022),AMBER,P,Basis(Z,angle))
	for a in [-1,1]:
		b.box(Vector3(.251*side,yc+a*1.33,.551),Vector3(.056,.625,.027),DARK,M)
		b.tile(Vector3(.251*side,yc+a*1.33,.568),X*.022,Y*.613,WHITE,T)
	for k in 11:
		var sx:float=(1.175+k*.067)*side
		b.tile(Vector3(sx,.687,.529),Vector3(side*.068,.119,0.),Vector3(-side*.032,0.,0.),BRASS if k%2 else AMBER,P)
	for n in 5:
		var px:float=1.53*side
		b.tile(Vector3(px,2.7+n*.065,.52),X*.43,Y*.039,STEEL,P)

func _pins(side:int)->void:
	for k in 4:
		var y:float=[.508,1.04,2.681,3.245][k]
		b.rod(Vector3(.002*side,y,.653),Vector3(.67*side,y,.653),.069,STEEL,Forms.CYLINDER,16 if y>.55 else 28)
		b.rod(Vector3(.028*side,y,.653),Vector3(.094*side,y,.653),.079,BRASS,Forms.BRASS,16 if y>.55 else 28)
		b.barrel(Vector3(.159*side,y,.722),Z,.017,.009,INK,H,8)

func _scanner()->void:
	# Reader coordinates are local. Incident ray from its mirror is +Z.
	b.box(Vector3(0,0,-.079),Vector3(.411,.668,.154),DARK,M)
	b.plate(Vector3(0,0,0),Vector3(.433,.643,.13),.043,STEEL,M)
	b.plate(Vector3(0,0,.038),Vector3(.397,.61,.093),.033,GUN,M)
	b.plate(Vector3(0,0,.094),Vector3(.363,.573,.041),.025,INK,P)
	b.plate(Vector3(0,-.149,.113),Vector3(.336,.203,.009),.012,Color("0a2226"),Forms.READER)
	b.tile(Vector3(0,-.148,.12),X*.279,Y*.003,ALLOY,Forms.PROGRESS)
	for side in [-1,1]:
		for y in [-.269,.269]:
			b.pin(Vector3(.176*side,y,.112),.009)
		b.tile(Vector3(.154*side,.085,.132),X*.007,Y*.241,WHITE,T)
	var center:=Vector3(0,.089,.119)
	for q in [[.138,.01,DARK,M],[.128,.026,STEEL,M],[.122,.03,INK,P],[.105,.04,GUN,M],[.095,.047,INK,P],[.074,.051,Color("164258"),Forms.OPTIC],[.052,.056,Color("0b2733"),Forms.OPTIC],[.034,.059,Color("0c1823"),Forms.OPTIC],[.013,.062,SKY,S]]:
		b.barrel(center+Z*q[1]*.5,Z,q[0],q[1],q[2],q[3],36)
	b.ring(center+Z*.04,Z,.114,.0045,WHITE,T,48)
	b.ring(center+Z*.051,Z,.082,.008,SKY,S,48)
	b.ring(center+Z*.061,Z,.057,.002,PALE,M,48)
	b.oval(center+Vector3(.026,.033,.062),Vector3(.012,.004,.001),BONE,E,15,6,Basis(Z,.59))
	for j in 24:
		var a:float=TAU*j/24.
		b.tile(center+.099*Vector3(cos(a),sin(a),.474),Vector3(cos(a),sin(a),0.)*.007,Vector3(-sin(a),cos(a),0.)*(.01 if j%3 else .018),BONE if j in [0,6,12,18] else ALLOY,S)
	b.box(Vector3(0,.302,.147),Vector3(.418,.059,.266),GUN,M)
	b.tile(Vector3(0,.27,.207),X*.269,Z*.054,SKY,E)

func _tunnel()->void:
	# Rear corridor matters in the reverse shot when the subject recognises her.
	b.box(Vector3(0.,2.48,7.96),Vector3(12.,5.,.27),GUN,C)
	b.box(Vector3(0.,4.978,3.98),Vector3(12.,.227,8.1),DARK,C)
	for i in [-1,1]:
		var s:=float(i)
		b.box(Vector3(5.248*s,2.47,4.72),Vector3(.462,5.,6.61),ALLOY,C)
		b.box(Vector3(1.777*s,1.8,7.79),Vector3(2.574,3.56,.175),DARK,P)
		b.box(Vector3(1.779*s,1.915,7.699),Vector3(2.36,3.135,.143),GUN,P)
		for j in 3:
			var x:=1.5*s-j*.193*s
			b.rod(Vector3(x,4.602,1.18),Vector3(x,4.602,7.96),.069 if j else .099,[BRASS,ALLOY,GUN][j],M,9)
		for j in 4:
			var z:=1.765+1.959*j
			b.box(Vector3(4.798*s,2.29,z),Vector3(.569,4.585,.264),GUN,M)
			b.box(Vector3(4.518*s,2.29,z),Vector3(.082,4.564,.191),Color("687378"),P)
			b.tile(Vector3(4.466*s,1.526,z),Z*.064,Y*1.634,AMBER,E)
			b.box(Vector3(4.644*s,1.03,z+.952),Vector3(.443,.139,1.687),DARK,M)
			b.rod(Vector3(4.356*s,.784,z),Vector3(4.356*s,.784,z+1.62),.08,GUN,M,9)
			if i==1:
				b.box(Vector3(0.,4.469,z),Vector3(9.846,.141,.309),GUN,M)
				b.plate(Vector3(0.,4.387,z),Vector3(2.15,.451,.087),.051,ALLOY,M,Basis(X,PI2),1)
				b.tile(Vector3(0.,4.338,z),X*1.966,Z*.327,WHITE,E)
		# Two grommets outside the reader support a short bundle of service cables.
		if i<0:
			b.box(Vector3(-2.385,1.21,1.425),Vector3(.354,.592,.364),DARK,M)
			for k in 3:
				var x:=-2.43+k*.077
				b.wire([Vector3(x,.687,1.334),Vector3(x,.795,1.491),Vector3(x,.983,1.491),Vector3(x,1.047,1.49)],.016,[INK,DARK,BRASS][k])
	for i in 3:
		b.box(Vector3(0.,3.66,.77*i+5.734),Vector3(3.308,.069,.122),DARK,M)
		b.tile(Vector3(0.,3.616,.77*i+5.734),X*2.01,Z*.074,SKY,E)
	b.tile(Vector3(0.,.615,7.602),X*8.576,Y*.048,AMBER,E)
	b.box(Vector3(0.,.882,7.648),Vector3(3.19,1.764,.093),DARK,M)
	b.tile(Vector3(0.,1.352,7.586),X*1.627,Y*.037,WHITE,A)
	for s in [-1,1]:
		b.box(Vector3(.691*s,1.456,7.42),Vector3(.427,2.912,.169),INK,M)
		b.tile(Vector3(.691*s,1.456,7.327),X*.032,Y*1.423,AMBER,E)

func _rooms()->void:
	b.box(Vector3(0,4.52,-5.819),Vector3(11.4,.204,11.48),Color("657670"),C)
	b.box(Vector3(0,2.201,-11.34),Vector3(11.4,4.427,.179),PALE,P)
	b.box(Vector3(0,3.898,-1.036),Vector3(4.5,.437,.273),TEAL,P)
	b.box(Vector3(0,3.839,-1.212),Vector3(3.51,.145,.24),GUN,M)
	b.tile(Vector3(0,3.827,-1.337),X*2.447,Y*.077,SKY,E)
	# Large glazed rear observation bay framing a trauma rig in silhouette.
	b.plate(Vector3(0,2.314,-11.14),Vector3(4.573,2.445,.231),.177,GUN,M)
	b.plate(Vector3(0,2.314,-11.051),Vector3(4.353,2.276,.125),.119,Color("719995"),G)
	b.plate(Vector3(0,2.419,-10.975),Vector3(3.975,1.639,.113),.123,Color("5a7978"),G)
	for k in 6:
		b.box(Vector3(-1.847+k*.74,1.993,-10.875),Vector3(.315,1.051,.089),Color("41565b"),M)
		b.tile(Vector3(-1.847+k*.74,2.846,-10.819),X*.547,Y*.074,SKY,E)
		for j in 3:
			b.tile(Vector3(-1.847+k*.74,2.123+.113*j,-10.823),X*.208,Y*.014,COOL,F)
	for s in [-1,1]:
		b.box(Vector3(.912*s,2.319,-10.727),Vector3(.053,2.297,.15),STEEL,M)
		b.box(Vector3(4.083*s,2.224,-11.114),Vector3(3.551,4.371,.18),TEAL,P)
		b.box(Vector3(5.651*s,2.213,-6.032),Vector3(.249,4.447,10.54),Color("70828a"),P)
		for j in 8:
			var z:=-1.66-j*1.313
			b.box(Vector3(5.47*s,1.94,z),Vector3(.123,3.87,1.288),PALE.darkened(.067*(j%3)),P)
			b.box(Vector3(5.366*s,1.12,z),Vector3(.112,.381,1.297),TEAL,P)
			b.box(Vector3(5.343*s,.22,z),Vector3(.152,.214,1.299),STEEL,M)
		for j in 4:
			b.box(Vector3(2.274*s,3.927,-2.43-2.628*j),Vector3(4.537,.215,.591),GUN,M)
			b.box(Vector3(1.741*s,3.779,-2.43-2.628*j),Vector3(2.067,.21,.441),BONE,M)
			b.tile(Vector3(1.741*s,3.659,-2.43-2.628*j),X*1.97,Z*.361,WHITE,E)
			b.box(Vector3(4.697*s,3.619,-2.475-2.628*j),Vector3(1.803,.414,.955),PALE,M)
			b.box(Vector3(4.718*s,1.855,-1.653-2.628*j),Vector3(.271,3.655,.211),GUN,M)
			b.tile(Vector3(4.558*s,2.187,-1.653-2.628*j),Z*.124,Y*1.838,SKY,E)
			b.box(Vector3(4.682*s,3.714,-1.653-2.628*j),Vector3(.413,.193,.487),ALLOY,M)
			b.tile(Vector3(4.682*s,3.724,-1.405-2.628*j),X*.317,Y*.093,AMBER,A)
		for j in 2:
			b.rod(Vector3((.48+j*.18)*s,4.074,-1.01),Vector3((.48+j*.18)*s,4.074,-11.03),.056,DARK if j else BRASS,M,8)
		b.box(Vector3(3.668*s,3.851,-6.24),Vector3(.098,.146,10.344),INK,M)
		b.tile(Vector3(3.668*s,3.762,-6.24),X*.033,Z*10.08,WHITE,E)
		b.tile(Vector3(1.099*s,.002,-6.116),X*.047,-Z*10.986,PALE,P)
		b.tile(Vector3(1.185*s,.002,-6.116),X*.098,-Z*10.961,TEAL,P)
		for j in 12:
			b.tile(Vector3(1.486*s,.002,-.901-j*.814),X*.298,-Z*.034,PALE,P)
	# Insulated oxygen racks, lockers and carts.
	for side in [-1,1]:
		for k in 4:
			_locker(Vector3(side*(2.737+k*.77),0.,-10.61),Basis(Y,0.),k==2)
		for k in 2:
			_locker(Vector3(4.68*side,0.,-8.74+k*.797),Basis(Y,-side*PI2),k==1)
		_bottles(Vector3(2.25*side,0.,-9.267),Basis(Y,-.31*side))
		_cart(Vector3(3.842*side,0.,-6.918),Basis(Y,.346*side),false)
		_cart(Vector3(3.128*side,0.,-1.898),Basis(Y,PI-.243*side),true)
	_cart(Vector3(-2.443,0.,-4.669),Basis(Y,.566),false)
	_bench(Vector3(-4.21,0.,-5.73),Basis(Y,PI2))
	_bench(Vector3(-4.065,0.,-3.398),Basis(Y,PI2))
	# Pendant microscope suspended over the left test cradle.
	b.rod(Vector3(-2.841,3.968,-5.641),Vector3(-2.841,2.482,-5.641),.084,STEEL,M,10)
	b.rod(Vector3(-2.841,2.664,-5.641),Vector3(-1.78,2.664,-5.453),.103,PALE,M,10)
	b.rod(Vector3(-1.78,2.664,-5.453),Vector3(-1.468,2.28,-5.858),.077,STEEL,M,10)
	for p in [Vector3(-2.841,2.664,-5.641),Vector3(-1.78,2.664,-5.453),Vector3(-1.468,2.28,-5.858)]:
		b.barrel(p,Z,.124,.304,PALE,P,12)
		b.barrel(p+Z*.152,Z,.084,.029,DARK,P,12)
	var lamp:=Vector3(-1.36,2.003,-5.834)
	var spin:=Basis.from_euler(Vector3(.59,-.126,.441))
	b.origin(lamp,spin)
	b.barrel(O,Z,.404,.163,PALE,P,22)
	b.barrel(.087*Z,Z,.357,.02,ALLOY,M,24)
	for i in 6:
		var pos:Vector3=Vector3(cos(i*TAU/6.),sin(i*TAU/6.),0)*.226+.109*Z
		b.disc(pos,Z,.101,BONE,E,8)
	b.barrel(Z*.156,Z,.045,.201,TEAL,P,8)
	b.reset()
	# Exam chair and screened trolley in the middle distance.
	b.barrel(Vector3(-.75,.082,-7.052),Y,.391,.164,ALLOY,M,12)
	b.barrel(Vector3(-.75,.307,-7.052),Y,.192,.54,STEEL,M,10)
	b.plate(Vector3(-.75,.634,-7.052),Vector3(.78,2.14,.173),.122,PALE,P,Basis(X,-PI2),2)
	b.plate(Vector3(-.75,.757,-6.784),Vector3(.687,1.497,.142),.099,TEAL,P,Basis(X,-PI2),2)
	b.plate(Vector3(-.75,.897,-7.797),Vector3(.692,.677,.144),.096,TEAL,P,Basis(X,-1.17),2)
	for x in [-.984,-.671,-.448]:
		b.barrel(Vector3(x,1.06,-8.819),Y,.111,2.12,PALE,M,10)
		b.barrel(Vector3(x,1.368,-8.819),Y,.12,.267,TEAL,P,10)
		b.barrel(Vector3(x,2.144,-8.819),Y,.077,.119,ALLOY,M,10)

func _locker(at:Vector3,rot:Basis,medical:bool)->void:
	b.origin(at,rot)
	b.box(.106*Y,Vector3(.682,.186,.674),GUN,M)
	b.plate(1.279*Y,Vector3(.741,2.338,.747),.045,PALE if medical else GUN,M,I,1)
	b.box(Y*1.279+Z*.388,Vector3(.663,2.178,.052),DARK,M)
	if medical:
		b.box(Y*1.303+Z*.421,Vector3(.569,2.038,.039),PALE,P)
		b.tile(Y*1.773+Z*.444,X*.384,Y*.093,TEAL,P)
		b.tile(Y*1.773+Z*.448,X*.096,Y*.391,TEAL,P)
		for n in 5:
			b.tile(Y*(.565+n*.126)+Z*.451,X*.445,Y*.042,GUN,P)
	else:
		for k in 12:
			var pos:=Vector3(0.,.348+k*.169,.435)
			b.box(pos,Vector3(.574,.147,.065),ALLOY if k%3==0 else GUN,M)
			b.tile(pos+X*.067+Z*.034,X*.387,Y*.087,INK,H)
			b.tile(pos-X*.231+Z*.036,X*.043,Y*.039,COOL if k%4 else AMBER,E)
			b.tile(pos-X*.159+Z*.036,X*.047,Y*.039,SKY if k%3 else INK,F)
	b.reset()

func _wheels(radius:float)->void:
	for x in [-1,1]:
		for z in [-1,1]:
			var pos:=Vector3(.402*x,.076,.286*z)
			b.barrel(pos,X,radius,.05,INK,P,8)
			b.barrel(pos+X*.025*x,X,radius*.47,.011,ALLOY,M,8)
			b.rod(pos+.045*Y,pos+.858*Y,.023,STEEL,M,6)
	for j in 3:
		b.box(Vector3(0,.244+j*.33,0),Vector3(.874,.052,.635),PALE if j else TEAL,P)

func _cart(at:Vector3,rot:Basis,med:bool)->void:
	b.origin(at,rot)
	_wheels(.077)
	if med:
		b.box(Vector3(0.,.571,0),Vector3(.771,.631,.563),BONE,P)
		for j in 4:
			b.box(Vector3(0.,.348+.149*j,.294),Vector3(.721,.129,.043),TEAL if j==3 else PALE,P)
			b.box(Vector3(0.,.356+.149*j,.321),Vector3(.312,.022,.033),STEEL,M)
		for j in 4:
			b.barrel(Vector3(.162*j-.24,1.013,-.04),Y,.043,.177,AMBER if j==1 else GUN,P,7)
		b.box(Vector3(-.276,1.086,-.231),Vector3(.17,.271,.117),PALE,P)
	else:
		b.box(Vector3(0.,.361,0.),Vector3(.618,.177,.436),GUN,P)
		b.box(Vector3(.133,.678,0.),Vector3(.443,.14,.341),TEAL,P)
		b.plate(Vector3(0.,1.143,-.088),Vector3(.679,.437,.312),.042,PALE,P,I,1)
		b.box(Vector3(-.078,1.143,.08),Vector3(.425,.342,.064),INK,M)
		b.tile(Vector3(-.078,1.143,.115),X*.384,Y*.285,Color("193735"),Forms.TRACE)
		for j in 3:
			b.tile(Vector3(-.133,1.059+j*.086,.121),X*(.31-j*.053),Y*.017,COOL if j else AMBER,E)
			b.barrel(Vector3(.233,1.052+j*.091,.084),Z,.032,.053,TEAL if j else AMBER,P,9)
		b.wire([Vector3(-.312,1.147,.032),Vector3(-.474,.932,.066),Vector3(-.43,.683,.147),Vector3(-.315,.574,.178)],.009,DARK)
	b.reset()

func _bench(at:Vector3,rot:Basis)->void:
	b.origin(at,rot)
	b.box(Vector3(0,.477,0),Vector3(2.183,.858,.882),PALE,P)
	b.box(Vector3(0,.96,0),Vector3(2.23,.108,.916),GUN,M)
	for j in 3:
		b.box(Vector3(.704*(j-1),.456,.441),Vector3(.663,.776,.046),BONE,P)
		b.box(Vector3(.704*(j-1),.753,.482),Vector3(.371,.039,.053),STEEL,M)
		b.box(Vector3(.69*(j-1),1.211,-.332),Vector3(.511,.394,.16),ALLOY,P)
		b.tile(Vector3(.69*(j-1),1.264,-.248),X*.329,Y*.061,INK,H)
	b.reset()

func _bottles(at:Vector3,rot:Basis)->void:
	b.origin(at,rot)
	for k in 3:
		var p:=X*(k-1)*.263+Y*.743
		b.barrel(p,Y,.124,1.467,GUN if k==1 else PALE,M,11)
		b.barrel(p+.756*Y,Y,.057,.136,BRASS,M,8)
		b.barrel(p+.784*Y+Z*.079,Z,.051,.056,DARK,M,9)
		b.disc(p+.784*Y+Z*.109,Z,.034,PALE,P,9)
	b.box(Vector3(.0,.873,.122),Vector3(.81,.123,.042),TEAL,P)
	b.reset()

func _archive()->void:
	# Worktop and wall-mounted write-once storage terminal. The camera views
	# this from the central aisle. Desk's local +Z points into the room.
	b.origin(Vector3(3.428,0,-4.46),Basis(Y,-PI2))
	b.box(Vector3(0,.051,-.27),Vector3(2.562,.102,.771),GUN,P)
	b.box(Vector3(0,.494,-.316),Vector3(2.538,.847,.786),PALE,P)
	b.box(Vector3(0,.892,0.),Vector3(2.61,.115,1.557),DARK,M)
	b.box(Vector3(0,.937,0.),Vector3(2.595,.032,1.541),Color("859da1"),Forms.LINOLEUM)
	b.tile(Vector3(0,.887,.782),X*2.48,Y*.034,AMBER,A)
	for side in [-1,1]:
		b.box(Vector3(1.219*side,1.43,-.696),Vector3(.129,2.84,.177),DARK,M)
		b.box(Vector3(.743*side,.472,.066),Vector3(.877,.635,.103),BONE,P)
		for n in 3:
			b.box(Vector3(.743*side,.273+n*.191,.112),Vector3(.848,.171,.051),PALE,M)
			b.box(Vector3(.743*side,.27+n*.191,.147),Vector3(.238,.029,.046),ALLOY,M)
		b.plate(Vector3(.978*side,1.586,-.34),Vector3(.288,.959,.277),.021,DARK,P,I,1)
		for k in 7:
			var sidepos:=Vector3(.978*side,1.216+.116*k,-.19)
			b.box(sidepos,Vector3(.237,.092,.056),ALLOY if k%3==1 else GUN,M)
			b.tile(sidepos+X*.056+Z*.032,X*.097,Y*.033,INK,H)
			b.tile(sidepos-X*.076+Z*.032,X*.021,Y*.021,COOL if k%4 else AMBER,E)
	b.box(Vector3(.0,1.648,-.598),Vector3(2.418,2.109,.154),GUN,M)
	b.box(Vector3(.0,2.587,-.29),Vector3(2.448,.081,.823),PALE,M)
	b.tile(Vector3(.0,2.539,-.129),X*2.273,Z*.206,SKY,E)
	b.box(Vector3(0,1.095,-.352),Vector3(.18,.266,.19),ALLOY,M)
	b.plate(Vector3(0,1.618,-.252),Vector3(1.555,.974,.162),.049,STEEL,M,I,2)
	b.plate(Vector3(0,1.618,-.206),Vector3(1.533,.953,.164),.043,INK,P,I,2)
	b.box(Vector3(0,1.618,-.124),Vector3(1.413,.834,.017),Color("152a2f"),F)
	b.tile(Vector3(0,1.618,-.113),X*1.376,Y*.797,Color("162e38"),Forms.MONITOR)
	b.tile(Vector3(-.57,1.946,-.103),X*.186,Y*.033,COOL,E)
	b.tile(Vector3(0,1.878,-.102),X*1.325,Y*.008,TEAL,S)
	b.tile(Vector3(.211,1.546,-.1),X*.005,Y*.563,TEAL,S)
	for j in 4:
		b.tile(Vector3(-.221,1.293+.056*j,-.102),X*.861,Y*.003,ALLOY,P)
		b.tile(Vector3(.447,1.465+.09*j,-.101),X*.416,Y*.003,ALLOY,P)
	b.tile(Vector3(-.23,1.575,-.097),X*.818,Y*.1,Color("92412e"),L)
	# In-room pulse trace and signal strips.
	var prev:=Vector3(-.626,1.376,-.092)
	for k in 94:
		var cycle:=k%31
		var step:=.345
		if cycle in [4,5,6]:step=.428
		elif cycle==7:step=.301
		elif cycle==8:step=.829
		elif cycle==9:step=.071
		elif cycle in [10,11]:step=.378
		elif cycle in [13,14]:step=.469
		var pos:=Vector3(-.626+.00839*(k+1),1.302+.196*step,-.092)
		b.beam(prev,pos,.006,.004,COOL,E)
		prev=pos
	for k in 19:
		var h:=.04+.059*absf(sin(6.47*k)+.422*float(k%3))+.024*(k%4)
		b.tile(Vector3(.277+k*.02,1.388+h*.5,-.093),X*.014,Y*h,AMBER if k%3>1 else COOL,E)
	for k in 3:
		b.pin(Vector3(.613-.072*k,1.17,-.111),.009)
	b.tile(Vector3(.566,1.94,-.103),X*.144,Y*.021,AMBER,A)
	b.box(Vector3(0,.976,.182),Vector3(.774,.041,.233),INK,M)
	b.oval(Vector3(.526,.987,.148),Vector3(.054,.037,.089),GUN,P,12,6)
	# Interrupted work after hours: instrument tray, enamel cup, a bent photo,
	# folded files and the handwritten consent sheet.
	b.barrel(Vector3(.748,1.044,.036),Y,.081,.18,BONE,P,18)
	b.barrel(Vector3(.748,1.081,.036),Y,.082,.041,TEAL,P,18)
	b.disc(Vector3(.748,1.137,.036),Y,.066,Color("44291b"),G,14)
	b.hoop(Vector3(.832,1.039,.036),Z,.061,.008,PALE,P,16,4)
	for k in 6:
		b.box(Vector3(.73+k*.012,.964+k*.013,.465),Vector3(.349,.012,.344),BRASS if k in [0,1,5] else BONE,P,Basis(Y,.045*k))
	b.box(Vector3(-.787,.962,.343),Vector3(.42,.021,.568),DARK,M,Basis(Y,-.171))
	for k in 4:
		b.box(Vector3(-.79+.011*k,.981+k*.005,.347-.007*k),Vector3(.394,.004,.543),Color("e8e4cf"),Forms.PAPER,Basis(Y,-.153-.01*k))
	var page:=b.frame
	b.frame=page*Transform3D(Basis(Y,-.183),Vector3(-.757,1.001,.326))
	for j in 2:
		b.tile(Vector3(.0,.0,.009+.039*j),X*(.312-.091*j),-Z*.003,STEEL,P)
	b.tile(Vector3(.0,.002,-.158),X*.327,-Z*.004,TEAL,M)
	b.tile(Vector3(.049,.001,.099),X*.198,-Z*.003,ALLOY,H)
	b.tile(Vector3(-.046,.001,.177),X*.169,-Z*.055,BLOOD,P)
	b.plate(Y*.005-Z*.232,Vector3(.119,.048,.012),.009,STEEL,M,Basis(X,-PI2),1)
	b.tile(Y*.013-Z*.232,X*.061,-Z*.018,INK,P)
	b.frame=page
	for j in 4:
		b.box(Vector3(-1.113+.061*j,1.146,-.039),Vector3(.054,.373,.223),[TEAL,ALLOY,BRASS,PALE][j],P)
		b.tile(Vector3(-1.113+.061*j,1.231,.075),X*.018,Y*.112,BONE,P)
	for k in 3:
		b.box(Vector3(.68+.153*k,1.07,-.028),Vector3(.117,.233,.28),ALLOY if k else TEAL,P)
	# Laminate photographs lean against lower bezel.
	b.box(Vector3(-.589,1.091,-.033),Vector3(.288,.275,.021),Color("dac8a1"),P,Basis(X,-.215))

	b.beam(Vector3(-.588,.959,-.143),Vector3(-.588,1.109,-.052),.085,.01,STEEL,M)
	b.reset()

func _cover()->void:
	# Physical sheets of armour laminated over the false view. Bright fixtures,
	# the second doorway and contact shadows line up even when the mask fails.
	b.box(Vector3(0,1.883,-5.146),Vector3(4.239,3.779,.132),Color("27333b"),M)
	for side in [-1,1]:
		b.box(Vector3(.88*side,1.69,-5.022),Vector3(1.712,3.354,.239),DARK,M)
		b.plate(Vector3(.89*side,1.713,-4.872),Vector3(1.472,3.162,.117),.091,GUN,M,I,1)
		b.plate(Vector3(.89*side,1.713,-4.831),Vector3(1.269,2.956,.111),.064,DARK,M,I,1)
		b.box(Vector3(.112*side,1.727,-4.784),Vector3(.063,3.229,.089),ALLOY,M)
		b.tile(Vector3(.109*side,1.727,-4.735),X*.018,Y*3.037,GUN,M)
		for k in 6:
			var h:=.417+.484*k
			b.plate(Vector3(.89*side,h,-4.811),Vector3(1.08,.337,.114),.051,Color("35464b"),M,I,1)
			for line in 3:
				b.tile(Vector3(.89*side,h+.073*line-.075,-4.751),X*.855,Y*.034,DARK,H)
		b.box(Vector3(1.857*side,1.917,-4.616),Vector3(.342,3.941,.846),DARK,M)
		b.box(Vector3(1.857*side,1.917,-4.169),Vector3(.242,3.837,.084),ALLOY,M)
		b.tile(Vector3(1.857*side,1.892,-4.109),X*.094,Y*2.655,AMBER,E)
		b.box(Vector3(2.181*side,1.949,-2.957),Vector3(.221,3.944,3.765),Color("26363e"),M)
		for k in 3:
			var z:=-1.758-1.176*k
			b.box(Vector3(2.021*side,1.734,z),Vector3(.138,3.372,.986),Color("384449"),M)
			b.tile(Vector3(1.946*side,1.522,z),Z*.884,Y*.138,BRASS,P)
			for n in 6:
				b.tile(Vector3(1.947*side,1.766+.107*n,z),Z*.78,Y*.047,INK,H)
			b.box(Vector3(1.647*side,.46,z),Vector3(.554,.864,.982),GUN,M)
			b.box(Vector3(1.637*side,.822,z),Vector3(.546,.105,1.023),ALLOY,M)
			for j in [-1,1]:
				b.box(Vector3(1.633*side,.462,z+.298*j),Vector3(.582,.912,.072),INK,P)
	b.box(Vector3(0.,3.612,-3.366),Vector3(4.076,.337,4.238),DARK,M)
	for j in 4:
		b.box(Vector3(0.,3.39,-1.607-.852*j),Vector3(4.042,.118,.192),GUN,M)
		b.tile(Vector3(0.,3.32,-1.607-.852*j),X*2.802,Z*.157,Color("ffca89"),E)
	b.box(Vector3(0.,3.128,-4.573),Vector3(2.746,.328,.221),DARK,M)
	b.tile(Vector3(0.,3.122,-4.446),X*1.628,Y*.071,AMBER,A)
	# The warning stripes recede with the dark overlay.
	for i in 26:
		b.tile(Vector3(-1.757+i*.138,.005,-1.086),X*.064,Vector3(.084,0,-.168),AMBER,P)

func _props()->void:
	b.plate(O,Vector3(.067,.041,.013),.012,Color("121d22"),M,I,3)
	b.plate(Z*.006,Vector3(.061,.036,.005),.007,Color("53686b"),M,I,2)
	b.plate(Z*.009,Vector3(.053,.03,.004),.005,Color("20323e"),M,I,2)
	b.barrel(Vector3(0,.004,.014),X,.005,.042,STEEL,M,14)
	b.barrel(Vector3(-.018,.004,.014),X,.0057,.003,BRASS,M,14)
	for side in [-1,1]:
		for j in 3:b.tile(Vector3((.014+j*.003)*side,-.0095,.0116),X*.0016,Y*.0067,BRASS,M)
		b.pin(Vector3(.024*side,.011,.01),.0018)
	b.tile(Vector3(0,-.009,.0116),X*.018,Y*.003,INK,H)
	b.port()
	_flush("Backup")
	b.barrel(O,X,.0062,.015,Color("d98a45"),Forms.BRASS,16)
	for k in 4:
		b.barrel(X*(.006-.00212*k),X,.00632,.00072,DARK,M,16)
	b.barrel(X*.008,X,.0066,.0011,STEEL,M,16)
	b.barrel(-X*.008,X,.0067,.003,ALLOY,M,14)
	_flush("Injector")
	b.oval(Vector3(.01,.0008,.0),Vector3(.233,.001,.11),Color("541d24"),G,19,6,Basis(Y,-.529))
	b.oval(Vector3(-.07,.0012,.086),Vector3(.219,.0015,.146),Color("4e2026"),G,27,6)
	b.oval(Vector3(.019,.0011,.164),Vector3(.21,.001,.16),Color("592429"),G,16,7)
	_flush("Pool")
	# White sparks emerge at the side of the active headset.
	for j in 13:
		var from:=Vector3(rng.randf_range(-.02,.02),rng.randf_range(-.02,.02),.0)
		var to:=from+Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-.53,.0))*.23
		b.beam(from.lerp(to,.716),to,.0018,.002,AMBER if j%3 else WHITE,E)
	_flush("Sparks")
