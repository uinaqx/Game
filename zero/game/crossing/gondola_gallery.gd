## Direct route through the tailrace, dry dock and hydraulic shaft.
## Static pieces share instanced meshes; only turbines and signals move.
extends Node3D

const K=preload("res://crossing/gondola_mesh.gd")
const Track=preload("res://crossing/gondola_rig.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const DARK:=Color("172329")
const STEEL:=Color("3e5055")
const WHITE:=Color("c4c4b7")
const IRON:=Color("657474")
const MID:=Color("81918e")
const WASH:=Color("9caaa5")
const RECESS:=Color("151c1e")
const PIPE:=Color("445454")
const BLACK:=Color("0f1210")
const TEAL:=Color("387672")
const CYAN:=Color("d5e3dd")
const LIME:=Color("b6e6a9")
const RUST:=Color("994938")
const RED:=Color("7a2c24")
const YELLOW:=Color("be8141")
const AMBER:=Color("e8cd9b")
const BLOOD:=Color("f7463a")

var mat:ShaderMaterial
var _hall:ShaderMaterial
var fans:Array[MeshInstance3D]=[]
var lift_door:MeshInstance3D
var bridge:MeshInstance3D
var threshold:=Vector3.ZERO
var clearance:MeshInstance3D
var locked:MeshInstance3D
var _fidelity:=1
var _low:=false
var _lite:=false
var _steam:ShaderMaterial
var _rotors:MeshInstance3D
const VALVES:=[9.21,29.33,84.34]
const PUMPS:=[Vector3(3.6,1.01,-16.2),Vector3(26.5,.71,-18.9)]
const POSTS:=[-10.3,10.27,32.7,80.36,112.2]


var _build_index:=0
func setup(g) -> void:
	prepare(g)
	while not build_step():pass

func prepare(g)->void:
	_fidelity=g.quality
	_lite=g.quality==0
	_low=g.reduced
	mat=K.make_paint(g.quality)
	_hall=ShaderMaterial.new()
	_hall.shader=preload("res://crossing/gondola_gallery.gdshader")
	_hall.set_shader_parameter("grain_tex",preload("res://world/weave.png"))
	_hall.set_shader_parameter("economy",_lite)
	_hall.set_shader_parameter("detailed",_fidelity>=3)

func build_step()->bool:
	var actions:=[_throat,_pumps,_motor_hall,_dock,_pipes,_walkway,_lower_service,_deck,_lift,_signals]
	actions[_build_index].call()
	_build_index+=1
	return _build_index>=actions.size()


func _throat() -> void:
	var k:=K.new(_lite)
	k.tile(Vector3(60.,.0,-66.),X*472.,Y*177.,Color("171e19"),K.FAR)
	k.tile(Vector3(15.,-20.5,-42.),X*371.,-Z*126.,BLACK,K.BASIN)
	k.tile(Vector3(53.,35.,-36.),X*357.,Z*117.,STEEL,K.CONCRETE)
	# Close both ends, including the oblique view across the throat on
	# ultrawide displays. The gangway and the pipes terminate in these walls.
	for axis in [-1.,1.]:
		var finish:=Vector3(121.8 if axis>0 else -14.19,.0,-6.)
		k.origin(finish,Basis(Y,-axis*PI*.5))
		k.box(-Z*1.5,Vector3(52.,94.,3.),STEEL,K.CONCRETE)
		var baseline:=Track.rail(finish.x)-7.921
		for i in range(-3,4):
			var strut:=X*i*5.53
			k.box(strut,Vector3(.813,83.,.936),DARK)
			k.box(strut+Z*.53,Vector3(1.33,82.,.187),IRON,K.STEEL)
			k.box(strut+Y*baseline+Z*.48,Vector3(5.523,.394,.656),TEAL)
			if i%2:
				k.box(strut+Y*(baseline+3.425)+Z*.716,Vector3(.692,2.437,.473),DARK)
				k.box(strut+Y*(baseline+3.425)+Z*.982,Vector3(.151,1.721,.183),AMBER,K.BULB)
				k.box(strut+Y*(baseline-5.89)+Z*.675,Vector3(.721,.754,.711),RUST)
				k.box(strut+Y*(baseline-5.89)+Z*1.059,Vector3(.443,.181,.087),BLOOD,K.LIGHT)
			if (not _lite) and i!=0:
				k.barrel(strut+X*1.743+Z*.606,Y,.646,67.,DARK,K.STEEL,7)
				k.box(strut+X*1.743+Y*(baseline-2.08)+Z*.633,Vector3(1.447,.553,1.498),IRON,K.STEEL)
		k.reset()
	# Sliding doors of the dry dock flank an exposed hull under repair.
	for i in range(-1,12):
		var x:=float(i)*10.8
		var c:=Vector3(x,Track.rail(x)-4.,-23.)
		k.origin(c)
		if i<3 or i>7:
			k.box(Vector3(0.,0.,-.47),Vector3(10.8,64.,.936),MID if i%2 else IRON,K.CONCRETE)
			k.box(Vector3(0.,-9.312,.24),Vector3(10.8,1.087,.572),DARK)
			k.box(Vector3(0.,8.423,.12),Vector3(10.8,.382,.347),STEEL)
			k.box(Vector3(0.,7.233,.02),Vector3(10.8,.547,.172),TEAL)
			k.box(Vector3(0.,-12.,.21),Vector3(10.8,.531,.74),TEAL)
			for j in 7:
				k.box(Vector3(-4.349+1.439*j,11.,.149),Vector3(1.7,3.21,.318),DARK)
				k.tile(Vector3(-4.349+1.439*j,11.,.314),X*1.219,Y*2.883,CYAN if (j+i)%3 else WASH,K.WINDOW)
		else:
			k.box(Vector3(.0,19.6,-3.),Vector3(10.8,17.8,6.),DARK,K.CONCRETE)
			k.box(Vector3(.0,10.392,.0),Vector3(10.8,.723,1.917),STEEL,K.STEEL)
			k.box(Vector3(.0,10.961,.63),Vector3(10.8,.193,1.119),YELLOW)
			k.box(Vector3(4.622,16.,.472),Vector3(.763,10.711,1.412),BLACK)
			for j in 3:
				k.box(Vector3((j-1)*2.631,9.881,-3.),Vector3(.413,2.9,4.192),IRON,K.STEEL)
				k.box(Vector3((j-1)*2.631,9.06,-2.334),Vector3(.261,.328,2.224),CYAN,K.BULB)
		if i<3 or i>6:
			k.box(Vector3(5.342,.0,.859),Vector3(.975,63.,1.84),DARK,K.CONCRETE)
			k.box(Vector3(5.361,.0,1.844),Vector3(1.437,63.,.287),STEEL,K.CONCRETE)
			for j in [-1.,1.]:
				k.box(Vector3(5.342+.637*j,0,2.022),Vector3(.183,63.,.265),DARK)
		k.reset()
	k.unit(self,_hall)
	k=K.new(_lite)
	# Roof-rack trusses and tension cables. Slight catenaries are visible
	# whenever the camera passes a low suspended section.
	for i in range(-1,12):
		var x:=float(i)*10.8
		var c:=Vector3(x,Track.rail(x)+5.24,-.68)
		k.box(c-Z*11.,Vector3(.511,1.023,25.33),DARK)
		k.box(c-Z*11.-Y*.478,Vector3(.925,.187,25.39),MID,K.STEEL)
		k.beam(c+Z*.974,c-Y*3.-Z*3.43,.348,.406,IRON)
		k.box(c-Z*6.,Vector3(1.767,.578,2.038),BLACK)
		k.box(c-Z*6.-Y*.51,Vector3(1.52,.238,1.642),CYAN,K.BULB)
		if i%2==0:
			for j in (1 if _lite else 4):
				var a:=c-Z*9.326+Y*(j*.142)-Z*j*.194
				var prev:=a
				for knot in range(1,10):
					var t:=float(knot)/9.
					var next:=a+X*t*21.6-Y*(.49+j*.472)*sin(PI*t)-Y*t*1.681
					k.beam(prev,next,.072,.072,DARK)
					prev=next
	k.unit(self,_hall)


func _pumps() -> void:
	var k:=K.new(_lite)
	# Pump casings are anchored into the concrete wall; colored isolation
	# bands and flanges remain visible through gaps in the side galleries.
	k.box(-Z*2.49,Vector3(9.921,10.92,5.01),TEAL,K.CONCRETE)
	k.box(-Z*.854-Y*4.41,Vector3(9.621,3.93,4.133),DARK,K.CONCRETE)
	k.barrel(Z*.438,Z,4.098,1.49,MID,K.STEEL,28)

	# Dark radial webs between the blades give the intake a real throat.
	k.tile(Z*1.313,X*6.76,Y*6.76,Color("94c6c3"),K.INTAKE)
	k.lathe(O,Z,[Vector2(3.38,1.31),Vector2(3.42,2.22),Vector2(3.67,2.23)],DARK,K.STEEL,32)
	for i in range(-4,5):
		var l:=sqrt(11.31-i*i*.49)
		k.box(Vector3(.0,i*.7,1.34),Vector3(l*2.,.087,.064),STEEL)
	k.ring(Z*1.372,Z,4.78,1.38,DARK,K.STEEL,32)
	k.ring(Z*1.398,Z,4.281,.334,RUST,K.ENAMEL,28)
	for n in (0 if _lite else 25):
		var along:=X.rotated(Z,n*TAU/25.)
		k.barrel(along*4.123+Z*1.44,Z,.115,.173,STEEL,K.STEEL,6)
	for r in [-1.,1.]:
		k.box(Vector3(r*3.91,-3.722,.981),Vector3(.633,1.46,1.034),YELLOW)
		k.box(Vector3(r*3.91,3.809,.921),Vector3(.637,1.36,.904),IRON,K.STEEL)
		k.box(Vector3(r*3.911,3.817,1.397),Vector3(.282,1.132,.073),AMBER,K.BULB)
		k.rod(Vector3(r*2.011,3.512,-.321),Vector3(r*2.011,22.,-.321),.658,STEEL,K.STEEL,11)
		for y in [5.,8.,17.]:
			k.barrel(Vector3(r*2.011,y,-.321),Y,.798,.374,RUST,K.STEEL,11)
	k.ring(Z*2.216,Z,3.771,.203,MID,K.STEEL,33)
	k.ring(Z*2.261,Z,3.488,.084,RUST,K.STEEL,32)
	k.ring(Z*2.308,Z,1.047,.084,BLACK,K.STEEL,21)
	k.ring(Z*2.344,Z,1.157,.072,IRON,K.STEEL,24)
	k.ring(Z*2.267,Z,3.679,.059,OXIDE_PIPE,K.BRASS,28)
	if not _lite:
		for i in 8:
			var a:=X.rotated(Z,TAU*i/8.)
			k.disc(a*1.098+Z*2.352,Z,.071,WASH,K.STEEL,6)
		for side in [-1.,1.]:
			var pad:=Vector3(4.168*side,-1.842,1.428)
			k.box(pad,Vector3(.61,1.59,.347),RECESS)
			k.box(pad+Z*.216,Vector3(.451,1.322,.142),STEEL,K.STEEL)
			k.tile(pad+Z*.296+Y*.331,X*.334,Y*.401,YELLOW,K.STRIPE)
			k.tile(pad+Z*.296-Y*.293,X*.268,Y*.093,CYAN,K.BULB)
			k.beam(pad-Y*.712,pad-Y*3.137+X*side*.328,.106,.119,IRON)
		k.box(Y*4.287+Z*1.19,Vector3(3.719,.166,.477),BLACK)
		k.box(Y*4.164+Z*1.424,Vector3(2.943,.074,.238),CYAN,K.BULB)
	for n in 6:
		var a:=Y.rotated(Z,n*TAU/6.+.32)
		k.beam(a*.96+Z*2.316,a*3.735+Z*2.31,.128,.098,IRON,K.STEEL)
	if not _lite:
		for u in [1.86,2.63]:k.ring(Z*2.232,Z,u,.066,DARK,K.STEEL,32)
	var casing:=k.unit(self,_hall)
	k=K.new(_lite)
	for i in 9:
		var u:=X.rotated(Z,i*TAU/9.)
		var v:=Y.rotated(Z,i*TAU/9.)
		# The blade twists away from the hub and cups at the leading edge.
		var a:=u*.724-v*.229
		var b:=u*.756+v*.269+Z*.133
		for blade in 3:
			var t:=(blade+1)/3.
			var edge:=u*(.73+t*2.521)
			var c:=edge-v*(.213+.446*t*t)-Z*.142*t
			var d:=edge-u*.191*t+v*(.217+.655*t)+Z*(.192+.116*t)
			k.quad(a,c,d,b,IRON if blade==2 else STEEL,K.STEEL)
			k.quad(a,c,c+v*.117+Z*.031,a+v*.117+Z*.031,MID,K.STEEL)
			a=c
			b=d
		if i%3==0:k.quad(a,a.lerp(b,.711),a.lerp(b,.711)-u*.137,a-u*.137,YELLOW)
	k.barrel(O,Z,.91,.589,IRON,K.STEEL,18)
	k.barrel(Z*.399,Z,.65,.351,BLACK,K.STEEL,14)
	k.barrel(Z*.594,Z,.394,.14,RUST,K.STEEL,8)
	k.ring(Z*.668,Z,.387,.078,OXIDE_PIPE,K.BRASS,16)
	k.disc(Z*.679,Z,.213,DARK,K.STEEL,8)
	_rotors=k.unit(self,_hall)
	for i in PUMPS.size():
		var p:Vector3=PUMPS[i]
		if i==0:casing.position=p
		else:K.duplicate_part(casing,self,p)
		var fan:=_rotors if i==0 else K.duplicate_part(_rotors,self,p)
		fan.position=p+Z*1.764
		fans.append(fan)


# The intake drums are to either side of the motor hall. Two curved
# headers join vertical pumps to the return galleries below the catwalk.
func _motor_hall()->void:
	var k:=K.new(_lite)
	k.origin(Vector3(15.,-.682,-18.))
	k.box(Y*6.61-Z*2.14,Vector3(12.974,5.16,4.249),DARK,K.CONCRETE)
	k.box(Y*4.44+Z*.29,Vector3(13.87,.56,1.39),STEEL)
	k.box(Y*4.94+Z*.17,Vector3(12.43,.437,.44),TEAL)
	for i in 8:
		var bay:=Vector3((i-3.5)*1.48,6.6,.157)
		k.tile(bay,X*1.33,Y*2.55,CYAN if i%3 else MID,K.WINDOW)
		k.box(bay+Y*.39+Z*.061,Vector3(1.37,.097,.134),STEEL)
	var green:=Color("397e77")
	for i in [-1.,1.]:
		var base:=Vector3(2.821*i,-4.8,.0)
		k.box(base-Y*2.811,Vector3(4.81,6.01,3.671),DARK,K.CONCRETE)
		k.lathe(base,Y,[Vector2(1.825,.0),Vector2(1.841,.73),Vector2(1.211,1.63),Vector2(1.211,5.3),Vector2(1.563,5.78),Vector2(1.563,6.41),Vector2(.0,6.45)],green,K.ENAMEL,18)
		for y in [.428,1.601,5.545,6.197]:
			k.barrel(base+Y*y,Y,1.897 if y<1. else 1.582,.312,IRON,K.STEEL,14)
		for j in 9:
			var fin:=Z.rotated(Y,j*PI/10.-PI*.4)*1.2
			k.box(base+fin+Y*3.57,Vector3(.116,3.625,.293),TEAL,K.STEEL,Basis(Y,j*PI/10.-PI*.4))
		k.barrel(base+Y*7.068,Y,.799,1.424,DARK,K.STEEL,14)
		k.box(base+Y*7.844,Vector3(3.51,.384,2.41),IRON)
		var root:=base+Y*1.325+Z*.762
		var elbow:=root+Z*1.472-Y*1.511
		k.barrel(root+Z*.743,Z,.879,1.542,green,K.ENAMEL,14)
		k.barrel(root+Z*.77,Z,1.012,.235,WASH,K.STEEL,14)
		# Sweep the cast bend through a quarter circle with shared tangents.
		for j in 6:
			var first:=Y.rotated(X,j*PI/12.)
			var second:=Y.rotated(X,(j+1)*PI/12.)
			for t in 12:
				var v:=TAU*t/12.
				var w:=TAU*(t+1)/12.
				var a:=elbow+X*cos(v)*.879
				var b:=elbow+X*cos(w)*.879
				var r:=1.511+.879*sin(v)
				var u:=1.511+.879*sin(w)
				k.quad(a+first*r,b+first*u,b+second*u,a+second*r,green,K.ENAMEL)
		k.barrel(elbow+Z*1.511-Y*6.02,Y,.879,12.1,green,K.ENAMEL,12)
		for h in [.27,4.56,8.19]:
			k.barrel(elbow+Z*1.511-Y*h,Y,1.063,.42,IRON,K.STEEL,12)
	k.reset()
	# Projecting station board attached to the left intake pier.
	k.origin(Vector3(-9.71,2.433,-11.64))
	k.box(-Z*1.89,Vector3(5.829,32.,3.741),STEEL,K.CONCRETE)
	k.box(Z*.164,Vector3(5.42,7.489,.412),DARK,K.ENAMEL)
	k.box(Y*1.23+Z*.396,Vector3(5.17,4.53,.153),TEAL,K.ENAMEL)
	k.stencil(Y*1.22+Z*.491,"07",2.912,WHITE,4.42)
	k.stencil(-Y*2.062+Z*.401,"泵站",1.287,WHITE)
	k.box(Y*3.748+Z*.55,Vector3(5.46,.23,1.562),BLACK)
	k.box(Y*3.572+Z*.972,Vector3(3.83,.171,.487),CYAN,K.BULB)
	k.reset()
	k.unit(self,_hall)


func _dock() -> void:
	var k:=K.new(_lite)
	# An out-of-service submarine in a parallel dry berth. Its bridge,
	# flood ports and upper rail are backlit by the tall shutter windows.
	var p:=Vector3(54.,-6.6,-36.)
	k.origin(p,Basis(Y,.216))
	for i in 12:
		var x:=float(i-6)*8.84
		var cold:=Color("c9cec3") if i%3 else Color("939e8e")
		k.tile(Vector3(x,8.,-17.),X*8.932,Y*75.,cold,K.GLAZE)
		k.box(Vector3(x+4.14,1.,-16.),Vector3(.48,55.,.92),STEEL)
		k.box(Vector3(x,1.,-16.15),Vector3(.19,55.,.33),STEEL)
		k.box(Vector3(x,6.7,-16.1),Vector3(8.889,.137,.271),STEEL)
		if i%3==1:
			k.beam(Vector3(x-4.35,-3.13,-15.23),Vector3(x+4.35,9.03,-15.23),.319,.307,IRON)
		for h in [-8.,-3.,1.,9.,17.]:
			k.box(Vector3(x,h,-15.51),Vector3(8.884,.22,.49),MID,K.STEEL)
	for i in range(-4,5):
		var q:=X*float(i)*11.+Y*11.76-Z*8.
		k.box(q+Y*1.34,Vector3(11.,.456,.522),DARK,K.STEEL)
		k.box(q-Y*1.34,Vector3(11.,.456,.522),RUST,K.STEEL)
		for j in 4:
			k.beam(q+X*(j*2.75-5.5)-Y*(1.34 if j%2 else -1.34),q+X*(j*2.75-2.75)+Y*(1.34 if j%2 else -1.34),.182,.182,STEEL)
		if i%2==0:k.box(q-Y*3.73,Vector3(.439,8.1,.485),BLACK)
	var stern:=Vector3(-23.,0.,0.)
	k.lathe(stern,X,[Vector2(.0,.0),Vector2(.741,1.2),Vector2(1.682,4.27),Vector2(3.72,13.),Vector2(4.06,21.),Vector2(4.12,43.),Vector2(3.88,53.),Vector2(3.29,56.),Vector2(2.,58.3),Vector2(.0,59.)],Color("2e4349"),K.PLATING,24)
	k.box(Vector3(6.,4.,0.),Vector3(36.,.54,3.6),DARK)
	k.box(Vector3(6.,4.221,1.724),Vector3(35.94,.173,.319),IRON,K.STEEL)
	k.box(Vector3(6.,3.972,1.891),Vector3(35.887,.099,.119),OXIDE_PIPE)
	for v in [[-7.1,3.904],[.25,4.091],[14.47,4.146],[23.1,4.088]]:
		var r:float=v[1]
		k.lathe(X*v[0],X,[Vector2(r-.061,-.139),Vector2(r,.0),Vector2(r,.171),Vector2(r-.061,.227)],STEEL,K.STEEL,20)
	for d in [-5.78,1.862,21.372]:
		var hatch:=Vector3(d,.291,4.102)
		k.barrel(hatch,Z,.732,.189,DARK,K.STEEL,14)
		k.ring(hatch+Z*.107,Z,.666,.089,IRON,K.STEEL,16)
		k.disc(hatch+Z*.118,Z,.334,BLACK,K.STEEL,10)
	k.box(Vector3(8.,-7.85,0.),Vector3(65.,3.,9.),DARK)
	for j in 7:
		var x:=float(j)*5.86-9.
		k.box(Vector3(x,-5.191,.02),Vector3(1.99,2.68,6.416),STEEL,K.CONCRETE)
		k.box(Vector3(x,-4.587,.0),Vector3(2.219,.46,8.55),RUST)
		for side in [-1.,1.]:
			k.beam(Vector3(x,-4.898,4.383*side),Vector3(x,-2.269,3.131*side),.91,1.46,DARK)
		k.box(Vector3(x,-4.518,4.304),Vector3(.367,.193,.341),AMBER,K.BULB)
	for i in range(-4,11):
		var d:=float(i)*2.54
		k.tile(Vector3(d,2.,3.716),X*1.517,Y*.482,IRON,K.STEEL)
		k.tile(Vector3(d,2.,3.741),X*1.356,Y*.308,BLACK,K.BLACK)
		if i%4==0:
			k.box(Vector3(d,4.49,1.578),Vector3(.442,.491,.462),DARK)
			k.box(Vector3(d,4.749,1.594),Vector3(.283,.243,.369),AMBER,K.BULB)
		k.box(Vector3(d,4.887,1.4),Vector3(.072,1.274,.072),BLACK)
	k.box(Vector3(7.,5.511,1.4),Vector3(36.16,.081,.069),DARK)
	k.plate(Vector3(6.91,6.836,-.081),Vector3(8.,5.435,1.89),.884,BLACK,K.RUBBER)
	k.box(Vector3(6.84,8.05,.888),Vector3(7.818,.684,.076),BLACK)
	for i in 7:
		k.box(Vector3(4.17+.896*i,8.057,.931),Vector3(.64,.32,.071),WASH,K.WINDOW)
		k.box(Vector3(5.4+.4*i,10.641,.132),Vector3(.093,2.53+.61*(i%2),.122),BLACK)
	k.box(Vector3(5.89,12.426,.042),Vector3(1.842,.278,.441),STEEL)
	k.stencil(Vector3(6.81,6.026,.911),"37",1.748,WHITE)
	k.box(Vector3(4.812,7.034,.0),Vector3(2.85,.33,8.16),DARK)
	var fin:=Vector3(-18.143,.0,.0)
	k.quad(fin-X*2.4,fin+X*1.435,fin+Y*4.89-X*1.091,fin+Y*4.89-X*2.73,DARK)
	k.quad(fin-X*2.4,fin+X*.822,fin-Y*3.226-X*1.091,fin-Y*3.226-X*2.73,DARK)
	k.barrel(stern-X*.19,X,.31,1.07,IRON,K.STEEL,12)
	for j in 5:
		var axis:=Y.rotated(X,j*TAU/5.)
		k.quad(stern-X*.41,stern+axis*1.859-X*.647-Z*.36,stern+axis*2.13+X*.33,stern+axis*.593+X*.166,OXIDE_PIPE,K.BRASS)
	# Hull draft marks, inspection pennant and stepped periscope cluster.
	for j in 7:
		var y:=.813-.292*j
		var edge:=sqrt(4.102*4.102-y*y)
		k.tile(Vector3(12.045,y,edge+.061),X*(.48 if j%2 else .938),Y*.104,WHITE)
	k.barrel(Vector3(8.774,11.264,.0),Y,.171,3.9,DARK,K.STEEL,10)
	k.box(Vector3(9.048,13.232,.0),Vector3(.722,.324,.371),BLACK)
	k.barrel(Vector3(7.221,11.893,.0),Y,.136,4.966,STEEL,K.STEEL,9)
	k.tri(Vector3(7.19,14.244,.0),Vector3(7.19,13.511,.0),Vector3(5.41,13.73,.0),RUST)
	k.box(Vector3(-19.261,.0,.0),Vector3(3.136,.61,8.341),STEEL,K.STEEL)
	k.box(Vector3(2.308,12.834,5.665),Vector3(58.,.996,2.473),RUST,K.STEEL)
	k.box(Vector3(2.308,13.393,5.673),Vector3(58.,.218,3.081),OXIDE_PIPE)
	k.box(Vector3(4.11,12.867,6.945),Vector3(10.518,1.373,.188),DARK)
	k.stencil(Vector3(4.11,12.868,7.052),"干船坞",1.138,WHITE)
	k.box(Vector3(2.308,12.269,5.661),Vector3(58.,.174,2.986),STEEL,K.STEEL)
	for i in range(-3,4):
		var light:=Vector3(i*7.907,11.98,6.715)
		k.box(light,Vector3(2.706,.437,1.137),BLACK)
		k.box(light-Y*.229+Z*.213,Vector3(2.311,.271,.882),CYAN,K.BULB)
		k.box(light+Y*1.924,Vector3(.121,1.073,.135),IRON)
	k.box(Vector3(2.308,14.374,6.715),Vector3(58.,.104,.11),YELLOW)
	# Maintenance scaffold stands clear of the pressure hull.
	for d in [-11.381,16.619,28.651]:
		var foot:=Vector3(d,-6.777,5.13)
		for side in [-1.,1.]:
			k.box(foot+Vector3(1.982*side,5.882,.0),Vector3(.241,11.876,.391),STEEL,K.STEEL)
			k.box(foot+Vector3(1.982*side,.781,.0),Vector3(.736,1.434,.913),DARK)
		for story in 3:
			var level:=foot+Y*(1.356+story*3.964)
			k.box(level,Vector3(4.777,.276,2.681),IRON,K.STEEL)
			k.box(level+Z*1.348,Vector3(4.792,.244,.154),OXIDE_PIPE,K.STRIPE)
			k.box(level+Z*1.226+Y*1.171,Vector3(4.763,.091,.144),YELLOW)
			for side in [-1.,1.]:
				k.box(level+Vector3(1.883*side,.583,1.217),Vector3(.098,1.189,.113),YELLOW)
			if story<2:
				k.beam(level+X*1.948,level-X*1.948+Y*3.956,.144,.136,IRON)
				k.beam(level-X*1.948,level+X*1.948+Y*3.956,.144,.136,IRON)
			k.box(level+Y*1.148+Z*1.313,Vector3(.793,.121,.266),AMBER,K.BULB)
	for i in [2,9]:
		var q:=Vector3(float(i)*3.664-16.,15.5,5.59)
		k.box(q-Y*3.295,Vector3(2.312,.482,1.986),DARK)
		k.box(q-Y*6.734+X*.264,Vector3(.061,6.33,.067),STEEL)
		k.box(q-Y*5.,Vector3(.126,10.,.17),STEEL)
		k.barrel(q-Y*9.819,Z,.453,.233,DARK)
		k.box(q-Y*9.888,Vector3(1.45,.882,.696),YELLOW,K.STRIPE)
		k.rod(q-Y*10.317,q-Y*10.913,.114,MID,K.STEEL,7)
		k.hoop(q-Y*11.159,Z,.32,.084,DARK,K.STEEL,11,4)
	k.reset()
	# The continuous dock sill supports the keel from the foundation up.
	k.origin(Vector3(54.,-13.52,-22.8))
	k.box(-Y*4.287-Z*5.662,Vector3(55.23,8.222,12.1),DARK,K.CONCRETE)
	k.box(Z*.53-Y*.16,Vector3(55.23,.583,1.22),STEEL,K.ENAMEL)
	k.box(Z*1.22,Vector3(55.23,.171,.209),YELLOW)
	k.box(Y*1.346+Z*.87,Vector3(55.23,.107,.095),MID,K.STEEL)
	for i in range(-12,13):
		var pier:=Vector3(i*2.268,.701,.91)
		k.box(pier,Vector3(.087,1.35,.083),MID)
		if i%4!=0:continue
		k.box(pier-Y*4.877,Vector3(.688,7.08,.672),STEEL,K.CONCRETE)
		k.box(pier-Y*1.456,Vector3(2.791,.39,.779),BLACK)
		k.box(pier-Y*1.527+Z*.387,Vector3(2.311,.216,.218),AMBER,K.WINDOW)
	k.reset()
	k.unit(self,_hall)


func _pipes() -> void:
	var k:=K.new(_lite)
	# High diameter coolant risers with crusted flange rings and valves.
	var p:=Vector3.ZERO
	for j in 3:
		var r:=.47+j*.235
		var color:Color=[RUST,STEEL,TEAL][j]
		var offset:=X*(j-1.)*1.817
		k.barrel(offset,Y,r,47.,color,K.STEEL,11)
		for n in range(-3,4,2 if _lite else 1):
			var q:=offset+Y*(float(n)*5.31+j*.72)
			k.barrel(q,Y,r+.091,.361,DARK,K.STEEL,11)
			if not _lite:k.barrel(q+Y*.22,Y,r+.104,.135,MID,K.STEEL,11)
		k.box(offset+Y*1.166+Z*r,Vector3(.658,.314,.088),PALE_PIPE)
	var risers:=k.unit(self,_hall)
	for i in [0,1,2,3]:
		var x:float=[-12.906,34.34,83.5,109.338][i]
		p=Vector3(x,Track.rail(x)-4.11,-12.5)
		if i==0:risers.position=p
		else:K.duplicate_part(risers,self,p)
	k=K.new(_lite)
	# Drop the pressure mains below the open berth. A high continuous
	# conduit would cut through the silhouette of the pressure hull.
	for ends in [Vector2(-14.,35.7),Vector2(82.,121.)]:
		for i in 2:
			var a:=Vector3(ends.x,Track.rail(ends.x)-10.-i*1.13,-9.)
			var b:=Vector3(ends.y,Track.rail(ends.y)-10.-i*1.13,-9.)
			k.rod(a,b,.491,RUST if i==1 else STEEL,K.STEEL,10)
			var joint:=b if ends.y<50. else a
			k.box(joint-Z*1.493,Vector3(1.684,1.31,4.383),DARK,K.STEEL)
			k.barrel(joint+Z*.672,Z,.429,.127,IRON,K.STEEL,12)
			k.disc(joint+Z*.748,Z,.261,RUST,K.ENAMEL,12)
			for j in (4 if _lite else 8):
				var pin:=a.lerp(b,float(j)/(4. if _lite else 8.))
				k.barrel(pin,X,.581,.43,IRON,K.STEEL,10)
				if not _lite:k.barrel(pin-X*.08,X,.592,.163,DARK,K.STEEL,10)
	# Vent take-offs below the side catwalk. Each relief valve lines up
	# with its own small steam plume in high and standard fidelity.
	for x in VALVES:
		var p0:=Vector3(x,Track.rail(x)-10.,-8.643)
		k.barrel(p0+Z*.427,Z,.174,.937,IRON,K.STEEL,7)
		k.barrel(p0+Z*.788,Z,.283,.17,RUST,K.STEEL,9)
		k.barrel(p0+Z*.901,Z,.201,.164,DARK,K.STEEL,9)
		k.barrel(p0+Z*.57+Y*.28,Y,.081,.564,OXIDE_PIPE,K.STEEL,7)
		k.barrel(p0+Z*.57+Y*.521,Y,.112,.079,YELLOW,K.BRASS,8)
		if not _lite:
			k.hoop(p0+Z*1.007,Z,.365,.056,RED,K.PAINT,11,4)
			for i in 3:
				k.rod(p0+Z,.34*X.rotated(Z,float(i)*TAU/3.)+Z+p0,.029,RED,K.PAINT,5)
	# The pipework terminates at an isolation cabinet bolted into the
	# return wall. A guard and shutoff wheel remain visible from the ladder.
	var end_wall:=Vector3(120.413,Track.rail(120.413)-10.57,-9.026)
	k.box(end_wall,Vector3(2.849,3.577,1.871),STEEL,K.STEEL)
	k.box(end_wall+Z*.966,Vector3(2.638,3.383,.242),IRON,K.ENAMEL)
	k.box(end_wall+Z*1.073,Vector3(2.22,2.817,.182),DARK,K.STEEL)
	k.tile(end_wall+Y*1.192+Z*1.184,X*2.197,Y*.347,YELLOW,K.STRIPE)
	k.barrel(end_wall+Z*1.216,Z,.726,.361,IRON,K.STEEL,14)
	k.barrel(end_wall+Z*1.429,Z,.343,.257,STEEL,K.STEEL,9)
	k.hoop(end_wall+Z*1.638,Z,.605,.079,RED,K.ENAMEL,14,4)
	for j in 3:
		var hub:=end_wall+Z*1.638
		k.beam(hub,hub+Y.rotated(Z,j*TAU/3.)*.63,.066,.066,RED,K.PAINT)
	for i in 2:
		var flange:=end_wall+Vector3(-1.479,.677-1.131*i,.0)
		k.barrel(flange,X,.672,.273,DARK,K.STEEL,12)
		k.barrel(flange-X*.352,X,.586,.142,OXIDE_PIPE,K.STEEL,12)
	for j in 2:
		var a:=Vector3(-18.,Track.rail(-18.)+1.33+j*.73,-6.4)
		var b:=Vector3(121.,Track.rail(121.)+1.33+j*.73,-6.4)
		k.rod(a,b,.291,STEEL if j!=2 else OXIDE_PIPE,K.STEEL,7)
		for i in 15:
			var c:=a.lerp(b,float(i)/15.)
			k.box(c,Vector3(.167,.732,.76),COAL_PIPE)
	if not _lite:
		for x in [2.4,20.9,85.24,104.2]:
			var start:=Vector3(x,Track.rail(x)-8.34,-6.804)
			var end:=Vector3(x+4.67,Track.rail(x+4.67)-8.34,-6.804)
			for i in 2:
				var last:=start
				for j in range(1,7):
					var t:=j/6.
					var next:=start.lerp(end,t)-Y*(.612+.19*i)*sin(PI*t)
					k.beam(last,next,.053,.056,BLACK if i==0 else OXIDE_PIPE)
					last=next
			k.box(start,Vector3(.273,.327,.371),STEEL)
			k.box(end,Vector3(.273,.327,.371),STEEL)
	for x in [5.82,105.81]:
		var badge:=Vector3(x,Track.rail(x)-10.01,-8.482)
		k.box(badge,Vector3(2.479,.683,.121),DARK,K.STEEL)
		k.stencil(badge+Z*.071,"0.72 MPa",.341,WASH)
		for i in [-1.,1.]:
			k.tile(badge+Vector3(.976*i,.0,.076),X*.131,Y*.387,OXIDE_PIPE)
	k.unit(self,_hall)

const PALE_PIPE:=Color("c3b99d")
const OXIDE_PIPE:=Color("793d33")
const COAL_PIPE:=Color("1c211b")



func _walkway() -> void:
	var k:=K.new(_lite)
	k.box(Vector3(0,-.23,.0),Vector3(10.92,.473,2.55),DARK,K.STEEL)
	k.box(Vector3(0,.01,1.294),Vector3(10.92,.167,.123),WASH,K.STEEL)
	k.box(Vector3(0,-.31,1.294),Vector3(10.92,.229,.11),RUST)
	k.box(Vector3(0,1.274,1.218),Vector3(10.91,.095,.103),YELLOW)
	k.box(Vector3(0,.627,1.218),Vector3(10.92,.067,.066),MID)
	for j in 7:
		var x:=1.8*float(j-3)
		k.box(Vector3(x,.649,1.215),Vector3(.073,1.293,.079),YELLOW)
		if j%2==1:
			k.box(Vector3(x,-.661,.91),Vector3(.269,.363,1.604),DARK)
			k.box(Vector3(x,-.682,1.652),Vector3(.147,.166,.465),AMBER,K.BULB)
	for u in [-1.,1.]:
		k.beam(Vector3(4.022*u,-.421,1.178),Vector3(3.938*u,-1.588,-1.36),.159,.124,DARK)
	var deck:=k.unit(self,_hall)
	deck.rotation.z=-atan(Track.SLOPE)
	for i in range(-1,12):
		var x:=float(i)*10.8
		var p:=Vector3(x,Track.rail(x)-8.02,-8.21)
		if i in [4,5,6,9]:continue
		if i==-1:deck.position=p
		else:K.duplicate_part(deck,self,p,deck.basis)
		if i<4 or i>=8:K.duplicate_part(deck,self,p+Y*8.863-Z*7.881,deck.basis)
	# Lightweight crossing through the open berth. Suspended from the roof
	# with pairs of tension rods, linked to the service stair at either end.
	k=K.new(_lite)
	k.origin(Vector3(54.,Track.rail(54.)-8.02,-8.21),deck.basis)
	k.box(-Y*.128,Vector3(32.69,.231,1.894),DARK,K.STEEL)
	k.box(-Y*.231+Z*.87,Vector3(32.69,.124,.33),IRON,K.STEEL)
	for side in [-1.,1.]:
		k.box(Y*1.067+Z*.871*side,Vector3(32.69,.067,.062),MID)
		for j in range(-7,8):
			k.box(Vector3(2.314*j,.515,.871*side),Vector3(.061,1.076,.064),STEEL)
		for x in [-10.8,.0,10.8]:
			k.box(Vector3(x,6.507,.878*side),Vector3(.124,13.481,.131),DARK,K.STEEL)
			k.box(Vector3(x,-.302,.878*side),Vector3(.93,.341,.442),IRON,K.STEEL)
	k.reset()
	k.unit(self,_hall)


func _lower_service()->void:
	# The catch basin has its own maintenance route below the track.
	# Its parapet also receives the ends of the three scanner struts.
	var k:=K.new(_lite)
	var bank:=Basis(Z,-atan(Track.SLOPE))
	k.origin(Vector3(54.,Track.rail(54.)-14.842,-11.38),bank)
	k.box(-Y*.296,Vector3(136.,.58,3.471),DARK,K.STEEL)
	k.box(Z*1.732-Y*.095,Vector3(136.,.168,.221),IRON,K.STEEL)
	k.box(Z*1.726+Y*1.137,Vector3(136.,.096,.116),OXIDE_PIPE)
	k.box(Z*1.726+Y*.527,Vector3(136.,.065,.096),IRON)
	k.box(-Z*2.193-Y*6.035,Vector3(136.,10.846,2.19),DARK,K.CONCRETE)
	for i in range(-6,7):
		var p:=Vector3(i*10.8,.0,.0)
		for j in range(-2,2):
			k.box(p+Vector3(j*2.681,.567,1.727),Vector3(.086,1.14,.091),IRON)
		var brace:=p+Z*1.228-Y*.569
		k.box(brace-Y*5.471,Vector3(.72,11.114,.828),BLACK,K.STEEL)
		k.beam(brace,brace+Vector3(4.296,-5.399,-3.612),.38,.436,STEEL)
		k.box(p+Vector3(.0,1.677,1.339),Vector3(.184,3.374,.177),STEEL)
		k.box(p+Vector3(.0,3.067,1.149),Vector3(.417,.336,1.132),BLACK)
		k.box(p+Vector3(.0,2.993,1.77),Vector3(.291,.291,.197),CYAN,K.SIGNAL)
		k.box(p+Vector3(.0,-.631,1.759),Vector3(1.161,.224,.211),AMBER,K.LIGHT)
		if not _lite and i%2==0 and i!=4:
			# Upright ladder reaches the back of the adjacent catwalk.
			for side in [-1.,1.]:
				k.box(p+Vector3(3.219+side*.429,3.452,1.693),Vector3(.089,6.967,.109),YELLOW)
			k.box(p+Vector3(3.219,6.737,1.998),Vector3(1.108,.186,1.407),STEEL)
			for j in 13:
				k.box(p+Vector3(3.219,.337+.501*j,1.69),Vector3(.831,.066,.093),WASH,K.STEEL)
			k.box(p+Vector3(-3.639,1.128,.411),Vector3(1.326,2.224,.956),STEEL)
			k.box(p+Vector3(-3.633,1.297,.911),Vector3(1.189,1.498,.133),TEAL,K.MESH)
	k.reset()
	k.unit(self,_hall)


func _deck() -> void:
	# service columns frame each stopping point
	var k:=K.new(_lite)
	k.box(Y*.747,Vector3(1.341,42.741,1.543),STEEL,K.CONCRETE)
	for side in [-1.,1.]:
		k.box(X*side*.72,Vector3(.258,42.114,1.857),DARK)
		k.box(X*side*.768+Z*.962,Vector3(.224,42.125,.095),IRON)
	for i in range(-3,4):
		var q:=Y*i*5.3
		k.box(q+Z*.871,Vector3(1.981,.713,.275),STEEL)
		for s in [-1.,1.]:
			k.box(q+X*.537*s+Z*1.078,Vector3(.291,.184,.252),WASH,K.STEEL)
	k.box(-Y*3.595+Z*.874,Vector3(1.277,1.933,.225),BLACK)
	k.box(-Y*3.512+Z*1.034,Vector3(.982,1.484,.163),TEAL,K.MESH)
	k.box(-Y*2.188+Z*1.133,Vector3(1.406,.29,.48),DARK)
	k.box(-Y*2.219+Z*1.394,Vector3(.981,.134,.094),AMBER,K.BULB)
	k.box(-Y*5.354+Z*1.221,Vector3(1.797,.432,.323),YELLOW,K.STRIPE)
	k.box(-Y*4.792+Z*1.113,Vector3(1.347,.153,.436),STEEL,K.STEEL)
	k.box(-Y*7.164+Z*.839,Vector3(1.691,.333,.427),STEEL,K.STEEL)
	k.box(-Y*7.401+Z*.874,Vector3(1.763,.134,.472),OXIDE_PIPE,K.ENAMEL)
	if not _lite:
		for side in [-1.,1.]:
			k.box(Vector3(.614*side,-3.571,1.051),Vector3(.131,2.187,.239),MID,K.STEEL)
			k.barrel(Vector3(.612*side,-4.37,1.196),Z,.058,.072,DARK,K.STEEL,6)
			k.barrel(Vector3(.612*side,-2.838,1.196),Z,.058,.072,DARK,K.STEEL,6)
			k.box(Vector3(.529*side,-1.751,.887),Vector3(.189,.462,.237),DARK)
			k.box(Vector3(.517*side,-1.467,.899),Vector3(.081,1.63,.089),IRON,K.STEEL)
		k.box(-Y*5.639+Z*1.129,Vector3(1.533,.116,.217),BLACK)
	var posts:=k.unit(self,_hall)
	for x in POSTS:
		var c:=Vector3(x,Track.rail(x)-2.1,-5.902)
		if x==POSTS[0]:posts.position=c
		else:K.duplicate_part(posts,self,c)
	k=K.new(_lite)
	# Two service piers face the lower basin. Their handrails, fascia and
	# decking follow the same pitch, including in the tall phone framing.
	for extent in [Vector2(-14.19,35.71),Vector2(77.93,121.8)]:
		var x:float=(extent.x+extent.y)*.5
		var slope:=Basis(Z,-atan(Track.SLOPE))
		var span:float=(extent.y-extent.x)/slope.x.x
		k.origin(Vector3(x,Track.rail(x)-10.59,4.264),slope)
		k.box(Vector3(.0,-1.431,-.46),Vector3(span,.407,1.244),DARK)
		k.box(Vector3(.0,-1.224,.0),Vector3(span,.065,.317),MID,K.STEEL)
		k.box(Vector3(.0,-.092,.0),Vector3(span,.127,.131),IRON,K.STEEL)
		var steps:=ceili(span/2.48)
		for i in steps+1:
			var a:=X*span*(float(i)/steps-.5)
			k.box(a-Y*.646,Vector3(.102,1.188,.115),STEEL)
			if i%4==0 or i==steps:
				k.box(a-Y*7.63-Z*.441,Vector3(.643,12.411,.89),DARK,K.STEEL)
				k.box(a-Y*1.289+Z*.189,Vector3(.837,.297,.132),YELLOW,K.STRIPE)
				k.box(a-Y*2.06-Z*.419,Vector3(.893,.281,1.047),STEEL,K.STEEL)
			if i==0 or i==steps:
				k.box(a-Y*.091-Z*.511,Vector3(.119,.127,1.072),IRON,K.STEEL)
				k.box(a-Y*.631-Z*1.011,Vector3(.105,1.17,.123),STEEL)
		k.reset()
	k.unit(self,_hall)


func _lift() -> void:
	# The last span faces a hydraulic shock-isolated blast barrier.
	var k:=K.new(_lite)
	for n in [8,9,10]:
		var x:float=n*10.8
		k.origin(Vector3(x,Track.rail(x)-4.331,-16.91))
		k.box(-Z*2.,Vector3(10.78,31.7,4.),STEEL,K.CONCRETE)
		k.box(Y*3.76,Vector3(10.78,.564,.5),DARK)
		k.box(-Y*3.429,Vector3(10.78,.576,.532),DARK)
		k.box(-Y*1.437,Vector3(10.766,1.288,.235),TEAL)
		k.box(-Y*1.102+Z*.139,Vector3(10.734,.102,.059),WASH)
		k.box(Vector3(4.991,.0,.539),Vector3(.59,24.,1.3),DARK)
		for i in 3:
			k.box(Vector3((i-1)*3.644,6.922,.056),Vector3(3.276,3.118,.622),DARK)
			k.box(Vector3((i-1)*3.644,6.876,.396),Vector3(2.914,2.631,.174),WASH,K.WINDOW)
			for j in 4:
				k.box(Vector3((i-1)*3.644,5.814+j*.704,.51),Vector3(3.221,.118,.082),DARK)
		k.reset()
	var p:=Vector3(Track.post(3),Track.rail(Track.post(3))-5.388,-10.23)
	threshold=p-Y*2.85+Z*1.036
	k.origin(p)
	# A recessed security tunnel has depth behind the rising partition.
	k.box(Y*5.743-Z*2.,Vector3(11.117,5.719,4.),STEEL,K.CONCRETE)
	k.box(-Y*5.742-Z*2.,Vector3(11.117,5.695,4.),STEEL,K.CONCRETE)
	k.box(-Y*2.962-Z*2.634,Vector3(7.9,.215,8.67),IRON,K.STEEL)
	k.box(-Y*2.88+Z*1.73,Vector3(7.003,.301,.197),YELLOW,K.STRIPE)
	k.box(-Z*5.467,Vector3(7.91,6.38,.237),STEEL,K.CONCRETE)
	for n in [-1.,1.]:
		var half:=Vector3(n*1.079,-.253,-5.28)
		k.box(half,Vector3(2.094,4.79,.152),Color("454e44"),K.INSET)
		var glass:Vector3=half-X*.059*n-Y*.257+Z*.088
		k.box(glass,Vector3(1.968,2.772,.122),DARK,K.STEEL)
		k.tile(glass+Z*.072,X*1.868,Y*2.63,Color("635e54"),K.WINDOW)
		for y in [1.161,1.249]:
			k.tile(glass-Y*y+Z*.087,X*1.868,Y*.035,WHITE,K.PAINT)
		k.box(half+Y*1.687+Z*.098,Vector3(1.84,1.011,.136),STEEL,K.MESH)
		k.box(half-Y*1.981+Z*.098,Vector3(1.84,.474,.136),DARK,K.MESH)
		k.box(half-X*.995*n+Z*.118,Vector3(.073,4.706,.093),DARK)
		k.box(half+X*1.288*n+Z*.24,Vector3(.32,4.919,.722),INK_LIFT)
		k.box(half+X*1.287*n+Z*.621,Vector3(.098,4.152,.061),LIME,K.BULB)
		k.box(half+X*1.468*n+Z*.671,Vector3(.136,.83,.23),TEAL,K.MESH)
		k.box(half+X*.042*n+Y*2.629+Z*.114,Vector3(.911,.13,.208),CYAN,K.BULB)
		var reader:Vector3=half+X*1.693*n-Y*1.169+Z*.437
		k.box(reader,Vector3(.41,.598,.17),INK_LIFT)
		k.tile(reader+Y*.057+Z*.127,X*.203,Y*.187,TEAL,K.WINDOW)
		k.tile(reader-Y*.163+Z*.127,X*.256,Y*.057,LIME,K.BULB)
	k.box(Vector3(.0,2.314,-5.001),Vector3(5.017,.234,.621),IRON,K.STEEL)
	k.box(Vector3(.0,-2.65,-4.791),Vector3(6.331,.392,.706),DARK,K.STEEL)
	k.box(Vector3(.0,-2.62,-4.417),Vector3(6.331,.175,.106),AMBER,K.STRIPE)
	for j in 4:
		var d:=-Z*(1.488*j+.44)
		k.box(d+Y*2.64,Vector3(7.29,.383,.449),DARK,K.STEEL)
		k.box(d+Y*2.41,Vector3(3.07,.098,.277),CYAN,K.BULB)
		k.box(d-Y*2.828,Vector3(5.632,.053,.266),MID,K.STEEL)
		k.box(d-Y*2.813,Vector3(2.79,.071,.16),COOL_LIFT,K.WINDOW)
		for a in [-1.,1.]:
			k.box(d+X*3.331*a-Y*.06,Vector3(.214,5.898,.317),DARK)
			k.box(d+X*3.331*a-Z*.029+Y*.311,Vector3(.351,2.744,.656),STEEL,K.STEEL)
			k.box(d+X*3.201*a-Z*.029+Y*.311,Vector3(.211,2.392,.456),COOL_LIFT,K.BULB)
			k.box(d+X*3.179*a-Z*.027+Y*.217,Vector3(.257,.096,.516),DARK)
			k.box(d+X*2.29*a-Y*2.821,Vector3(.148,.093,1.69),YELLOW)
			k.box(d+X*1.209*a-Y*2.821,Vector3(.348,.091,.139),LIME,K.BULB)
	for i in [-1.,1.]:
		var a:Vector3=X*4.316*i
		k.box(a,Vector3(1.309,6.663,1.441),DARK)
		k.box(a+Z*.782,Vector3(.889,6.392,.436),IRON)
		k.box(a+Z*1.038,Vector3(.356,5.462,.098),TEAL,K.MESH)
		k.box(a+Z*1.126,Vector3(.176,2.77,.137),CYAN,K.BULB)
		k.box(a-Z*2.937,Vector3(1.598,5.991,5.99),TEAL,K.CONCRETE)
		k.box(a+Y*2.64+Z*1.004,Vector3(1.142,.568,.402),DARK,K.STEEL)
		# Twin hydraulic guides and fixed safety catches bracket the door.
		var shaft:Vector3=a+Vector3(.983*i,.194,.661)
		k.barrel(shaft,Y,.246,6.774,MID,K.STEEL,10)
		k.barrel(shaft-Y*.954,Y,.362,3.747,OXIDE_PIPE,K.ENAMEL,10)
		for n in [-1.,1.]:
			k.barrel(shaft-Y*.954+Y*1.71*n,Y,.384,.247,DARK,K.STEEL,9)
		for n in range(-2,3):
			var latch:=a+Vector3(-.523*i,n*1.112-.048,.922)
			k.box(latch,Vector3(.276,.277,.633),STEEL,K.STEEL)
			k.barrel(latch+Z*.339,Z,.074,.086,PALE_PIPE,K.STEEL,7)
		k.box(a+Vector3(.497*i,3.331,.712),Vector3(2.122,.49,.716),BLACK)
		k.box(a+Vector3(.731*i,3.334,1.091),Vector3(1.315,.288,.077),YELLOW,K.STRIPE)
		k.box(a+Vector3(.098*i,4.831,.963),Vector3(.287,2.416,.513),STEEL,K.STEEL)
		k.box(a+Vector3(.113*i,4.922,1.281),Vector3(.084,1.662,.088),OXIDE_PIPE)
		# Recessed equipment cabinet on the service walk outside the opening.
		var local:=Vector3(6.47*i,-1.298,1.156)
		k.box(local,Vector3(1.649,3.044,1.277),DARK,K.STEEL)
		k.box(local+Z*.61,Vector3(1.493,2.819,.184),IRON,K.ENAMEL)
		k.box(local+Z*.744+Y*.523,Vector3(1.189,1.133,.123),BLACK)
		k.tile(local+Z*.817+Y*.547,X*.927,Y*.844,TEAL,K.MESH)
		k.box(local+Z*.711-Y*.783,Vector3(1.248,.517,.331),STEEL,K.STEEL)
		k.tile(local+Z*.894-Y*.778,X*.908,Y*.201,YELLOW,K.STRIPE)
		k.box(local+Y*1.618,Vector3(2.051,.218,1.786),BLACK)
		k.box(local+Y*1.448+Z*.812,Vector3(1.349,.104,.118),AMBER,K.BULB)
		for h in 6:
			k.box(a+Y*(4.02+h*.192)-Z*.056,Vector3(1.042,.179,.498),DARK,K.STEEL)
	k.box(Y*3.306+Z*1.045,Vector3(9.976,.82,.298),BLACK)
	k.box(Y*6.42+Z*1.045,Vector3(8.898,5.46,.369),RED,K.ENAMEL)
	k.box(Y*5.918+Z*1.284,Vector3(7.287,.078,.193),MID,K.STEEL)
	k.box(Y*6.079+Z*1.509,Vector3(5.161,.134,.199),COOL_LIFT,K.BULB)
	k.box(Y*3.971+Z*1.297,Vector3(8.91,.563,.168),YELLOW,K.STRIPE)
	k.stencil(Y*4.991+Z*1.269,"装卸井",1.291,WHITE)
	k.box(Y*6.246+Z*1.147,Vector3(8.894,.273,.876),BLACK)
	k.box(Y*6.668+Z*1.147,Vector3(8.829,.236,.917),IRON,K.STEEL)
	k.box(Y*7.581+Z*1.227,Vector3(8.853,1.533,.361),TEAL,K.MESH)
	for i in 3:
		k.box(Vector3((i-1)*2.842,3.224,1.258),Vector3(1.991,.202,.313),COOL_LIFT,K.BULB)
	k.reset()
	k.unit(self,_hall)
	k=K.new(_lite)
	k.box(O,Vector3(7.37,5.65,.442),DARK)
	for j in 9:
		k.box(Y*(j-4)*.607+Z*.246,Vector3(7.289,.516,.136),IRON)
	k.box(Y*.386+Z*.358,Vector3(7.39,.72,.127),RUST)
	k.box(Z*.421,Vector3(5.669,2.541,.122),RUST,K.ENAMEL)
	k.stencil(Z*.492,"07",1.956,WHITE)
	for side in [-1.,1.]:
		var brace:=Vector3(3.18*side,.0,.366)
		k.box(brace,Vector3(.273,5.242,.211),STEEL,K.STEEL)
		for i in range(-2,3):
			k.box(brace+Y*(.926*i)+Z*.124,Vector3(.438,.228,.161),DARK)
			k.disc(brace+Y*(.926*i)+Z*.212,Z,.064,PALE_PIPE,K.STEEL,7)
		k.tile(Vector3(1.883*side,-1.412,.343),X*2.513,Y*.134,OXIDE_PIPE,K.ENAMEL)
	k.box(Z*.505-Y*2.419,Vector3(7.37,.427,.197),YELLOW,K.STRIPE)
	lift_door=k.unit(self,_hall)
	lift_door.position=p+Z*.321
	for light in [BLOOD,LIME]:
		k=K.new(_lite)
		for a in [-1.,1.]:
			k.box(Vector3(4.316*a,2.649,1.227),Vector3(.942,.319,.207),light,K.BULB)
		var sign_lamp:=k.unit(self,_hall)
		sign_lamp.position=p
		if light==BLOOD:locked=sign_lamp
		else:clearance=sign_lamp
	# The gangway folds out of the vestibule onto the last cradle. Geometry
	# is normalised in Z so the guardrails always reach the actual landing.
	k=K.new(_lite)
	k.box(Vector3(0.,-.147,.5),Vector3(2.348,.251,1.),DARK,K.STEEL)
	for i in 21:
		var q:=Z*((i+.5)/21.)
		k.box(q,Vector3(2.167,.073,.0421),MID if i%3==1 else IRON,K.TREAD)
		if i%3==0:k.box(q+Y*.047,Vector3(.556,.033,.01),YELLOW)
	for sign_x in [-1.,1.]:
		var v:=Vector3(sign_x*1.13,.0,.0)
		k.box(v+Z*.5,Vector3(.124,.123,1.),YELLOW)
		k.box(v+Y*.453+Z*.5,Vector3(.084,.078,1.),IRON,K.STEEL)
		k.box(v+Y*.938+Z*.5,Vector3(.093,.079,1.),PALE_PIPE)
		for j in 5:
			var joint:=v+Z*(.039+j*.223)
			k.box(joint+Y*.439,Vector3(.098,1.032,.013),STEEL)
			k.box(joint+Y*.749,Vector3(.129,.147,.024),LIME,K.BULB)
	bridge=k.unit(self,_hall)

const COOL_LIFT:=Color("d2dacf")
const INK_LIFT:=Color("172329")


func _signals() -> void:
	# Low-level pools of light on metal and concrete, not screen-space bloom.
	if _lite:return
	_steam=ShaderMaterial.new()
	_steam.shader=preload("res://crossing/gondola_air.gdshader")
	_steam.set_shader_parameter("vapor",preload("res://world/weave.png"))
	var k:=K.new(_lite)
	for x in POSTS:
		var p:=Vector3(x,Track.rail(x)-4.318,-4.407)
		k.tile(p,X*4.4,Y*2.797,Color("dec0a2"),0)
		k.tile(p-Y*1.734,X*2.233,Y*4.367,Color("cfb393"),1)
	for i in range(-1,12):
		var x:=float(i)*10.8
		var p:=Vector3(x,Track.rail(x)-8.71,-6.213)
		if i in [4,5,6,9]:continue
		for s in [-1.,0.,1.]:
			k.tile(p+X*3.6*s-Y*3.6*s*Track.SLOPE,X*2.989,Y*1.71,Color("dfbc9a"),0)
		k.tile(p+Y*8.23-Z*3.45,X*8.21,Y*14.,Color("c0c6ba"),1)
	for fan in PUMPS:
		var head:Vector3=fan+Y*4.107+Z*2.411
		k.tile(head,X*4.839,Y*1.363,Color("d4dcd0"),1)
		k.tile(head-Y*4.087-X*.477,X*7.269,Y*8.236+X*.951,Color("b1b6a6"),3)
	for i in range(-1,11):
		var x:=float(i)*10.8
		var p:=Vector3(x,Track.rail(x)-15.435,-9.381)
		k.tile(p,X*4.176,Y*2.913,Color("c1a989"),1)
		k.tile(p+Y*3.606,X*5.713,Y*5.743,Color("aeb7a8"),1)
	# Tall windows throw alternating cool and warm shafts over the keel.
	for i in 2:
		var p:=Vector3(44.62+i*22.971,-3.14,-25.61)
		k.tile(p,X*11.6,Y*18.39+X*7.273,Color("d6c6b2"),4)
	var airlock:=threshold+Y*6.064+Z*.4
	k.tile(airlock,X*11.78,Y*4.11,Color("ced9c8"),1)
	k.tile(airlock-Y*2.964,X*8.81,Y*6.085,Color("959e8f"),3)
	for x in VALVES:
		var p:=Vector3(x,Track.rail(x)-7.43,-8.034)
		k.tile(p,X*2.171,Y*4.05,Color("c6c5b5"),2)
	k.unit(self,_steam)


func animate(g) -> void:
	mat.set_shader_parameter("clock",0. if _low else g.clock)
	_hall.set_shader_parameter("clock",0. if _low else g.clock)
	_hall.set_shader_parameter("door",smoothstep(g.DOWN,g.RELEASE-.04,g.drop))
	if not _low:
		if _steam:_steam.set_shader_parameter("clock",g.clock)
		for i in fans.size():
			fans[i].rotation.z=g.clock*(.373+.033*i)+i*.57
	var unlocked:bool=g.secured and g.drop>=g.DOWN
	var extend:float=smoothstep(g.DOWN,g.RELEASE-.04,g.drop) if unlocked else .0
	lift_door.position.y=threshold.y+2.85+5.782*extend
	locked.visible=extend<.08
	clearance.visible=not locked.visible
	bridge.visible=extend>.01
	if bridge.visible:
		var end:=Vector3(g.cart,g.table.y,-1.487)
		var travel:=end-threshold
		var across:=Y.cross(travel).normalized()
		bridge.transform=Transform3D(Basis(across,travel.normalized().cross(across),travel*extend),threshold)
