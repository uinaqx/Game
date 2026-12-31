## Automatic launchers with independent azimuth and pitch. Each physical
## cradle shares a mesh with its neighbour. The pad is part of the balcony.
## Flight, smoke and sparks sample the simulation clock, including pause and
## reconstruction at a different quality preset.
extends Node3D
const K=preload("res://crossing/gondola_mesh.gd")
const Track=preload("res://crossing/gondola_rig.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const INK:=Color("151b20")
const GRAPHITE:=Color("243139")
const STONE:=Color("515755")
const PALE:=Color("d4ccb4")
const RED:=Color("be3024")
const ORANGE:=Color("f66132")
const LIGHT:=Color("ffce69")
const RUBBER:=Color("0e1518")
const IRON:=Color("707b7a")
const OXIDE:=Color("893231")
const STRIPE:=Color("d4a356")
const BARREL:=Vector3(.0,1.39,.0)
const MUZZLE:=1.112
# Separate the swept volumes of the breeches and the rotating axle caps.
const SEPARATION:=1.816
const FLIGHT=preload("res://crossing/gondola_flight.gdshader")
var pivots:Array[MeshInstance3D]=[]
var tubes:Array[MeshInstance3D]=[]
var stations:Array[int]=[]
var missiles:Array[MeshInstance3D]=[]
var effects:Array[MeshInstance3D]=[]
var low:=false
var mat:ShaderMaterial


func setup(g)->void:
	low=g.quality==0
	mat=g.room.mat
	var steel:=K.new(low)
	for i in g.SIGHTS.size():
		var x:float=g.track_x(g.impact(i))+4.73
		# Reserve space around the uprights between the service balconies.
		var dx:=fposmod(x+13.25,16.5)-8.25
		if absf(dx)<2.52:x+=(2.52 if dx>=.0 else -2.52)-dx
		if i==g.SIGHTS.size()-1:x=90.35
		var foot:=Vector3(x,Track.rail(x)-2.82,-5.72)
		_balcony(steel,foot)
		stations.append(pivots.size())
		var pair:bool=g.salvo(i)
		for j in (2 if pair else 1):
			var pos:=foot+X*((float(j)-.5)*SEPARATION if pair else .0)
			_socket(steel,pos)
			var pivot:=_yoke() if pivots.is_empty() else K.duplicate_part(pivots[0],self,O)
			pivot.name="Azimuth%d_%d"%[i,j]
			pivot.position=pos
			pivots.append(pivot)
			var tube:=_launcher(pivot) if tubes.is_empty() else K.duplicate_part(tubes[0],pivot,O)
			tube.name="RocketPod"
			tube.position=BARREL
			tubes.append(tube)
	steel.unit(self,mat)
	_make_rounds(g.quality,g.reduced)


func _balcony(k:K,p:Vector3)->void:
	k.origin(p)
	# Fixed maintenance cradle. The clear roofline keeps the whole
	# elevation arc visible as the cage passes under the industrial lights.
	k.box(Vector3(.0,-.158,-.672),Vector3(4.074,.315,3.28),GRAPHITE,K.STEEL)
	k.box(Vector3(.0,-.141,.973),Vector3(4.19,.229,.171),STONE,K.ENAMEL)
	k.box(Vector3(.0,-.349,.965),Vector3(3.96,.166,.271),INK,K.WIRE)
	k.box(Vector3(.0,.187,.876),Vector3(3.921,.396,.168),GRAPHITE,K.STEEL)
	k.box(Vector3(.0,.234,.967),Vector3(3.238,.284,.08),INK,K.INSET)
	k.box(Vector3(.0,.41,.958),Vector3(3.90,.078,.193),PALE,K.ENAMEL)
	k.box(Vector3(.0,1.116,-1.773),Vector3(3.74,2.249,.153),INK,K.STEEL)
	k.tile(Vector3(.0,1.43,-1.684),X*3.56,Y*1.451,Color("65706d"),K.MESH)
	for j in 5:
		k.box(Vector3((j-2)*.851,1.43,-1.635),Vector3(.048,1.586,.091),STONE,K.STEEL)
	k.box(Vector3(.0,.49,-1.603),Vector3(3.63,.196,.13),OXIDE,K.ENAMEL)
	k.box(Vector3(.0,2.297,-1.684),Vector3(4.17,.171,.742),GRAPHITE,K.STEEL)
	k.box(Vector3(.0,2.203,-1.452),Vector3(2.478,.074,.199),PALE,K.BULB)
	for side in [-1.,1.]:
		var q:Vector3=X*side*1.98
		k.box(q+Y*.462+Z*.946,Vector3(.171,1.022,.192),GRAPHITE,K.STEEL)
		k.box(q+Y*1.014+Z*.956,Vector3(.157,.171,.171),RED,K.LIGHT)
		k.box(q+Y*1.149+Z*.951,Vector3(.223,.091,.219),INK)
		for h in [.48,.86]:
			k.box(q+Y*h-Z*.42,Vector3(.096,.093,2.794),STONE,K.ENAMEL)
		var rear:=q-Z*2.231
		k.box(rear-Y*1.494,Vector3(.225,7.893,.234),STONE,K.STEEL)
		k.beam(rear-Y*2.775,q+Z*.796-Y*.359,.17,.197,GRAPHITE,K.STEEL)
		k.box(rear-Y*5.007,Vector3(.51,.339,.716),GRAPHITE,K.STEEL)
		k.box(q*.711+Y*.22+Z*1.022,Vector3(.611,.094,.051),RED,K.ENAMEL)
		if low:continue
		for j in 3:
			var c:Vector3=X*side*(.372+.167*j)+Y*.212+Z*1.034
			k.tile(c,X*.073,Y*.138-X*side*.061,PALE)
		k.rod(rear+Z*.133-Y*3.3,rear+Z*.133-Y*.41,.042,RED,K.ENAMEL,6)
	# A narrow access ladder connects each platform to the walkway.
	var ladder:=Vector3(-1.666,.0,-1.496)
	for i in [-1.,1.]:
		k.box(ladder+Vector3(i*.277,-2.759,.0),Vector3(.062,5.027,.069),STONE)
	for i in (6 if low else 12):
		k.box(ladder-Y*(.533+float(i)*(.834 if low else .417)),Vector3(.604,.064,.069),STONE)
	k.reset()


func _socket(k:K,foot:Vector3)->void:
	k.origin(foot)
	k.box(Y*.082,Vector3(1.225,.163,1.148),INK,K.STEEL)
	k.barrel(Y*.22,Y,.563,.15,IRON,K.STEEL,14,.526)
	k.barrel(Y*.368,Y,.421,.241,GRAPHITE,K.STEEL,12,.379)
	k.barrel(Y*.412,Y,.447,.038,STRIPE,K.ENAMEL,12)
	k.barrel(Y*.523,Y,.516,.102,INK,K.RUBBER,16)
	for s:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var pad:=Vector3(.504*s,.185,.49*z)
			k.barrel(pad,Y,.055,.079,PALE,K.STEEL,6)
		k.box(Vector3(s*.479,.103,-1.012),Vector3(.145,.203,1.26),GRAPHITE)
		if not low:
			k.rod(Vector3(.327*s,.321,-.107),Vector3(.482*s,.262,-.659),.036,RUBBER,K.RUBBER)
			k.rod(Vector3(.482*s,.262,-.659),Vector3(.482*s,.264,-1.605),.036,RUBBER,K.RUBBER)
			k.box(Vector3(.48*s,.236,-1.166),Vector3(.158,.114,.078),IRON,K.STEEL)
	k.reset()


func _yoke()->MeshInstance3D:
	var k:=K.new(low)
	k.barrel(Y*.617,Y,.553,.101,STONE,K.STEEL,16)
	k.barrel(Y*.691,Y,.506,.063,IRON,K.STEEL,14)
	k.box(Y*.759,Vector3(1.121,.128,.583),GRAPHITE,K.STEEL)
	for s:float in [-1.,1.]:
		var a:=X*.505*s
		k.plate(a+Y*1.028,Vector3(.131,.719,.418),.043,IRON,K.ENAMEL)
		k.box(a+Y*.983+Z*.21,Vector3(.137,.353,.034),OXIDE,K.ENAMEL)
		k.barrel(a+BARREL,X,.201,.278,INK,K.STEEL,12)
		k.barrel(a+BARREL+X*.154*s,X,.167,.108,OXIDE,K.ENAMEL,12)
		k.disc(a+BARREL+X*.209*s,X*s,.103,IRON,K.STEEL,8)
		k.rod(a+Y*.794+Z*.287,a+Y*1.173+Z*.139,.061,GRAPHITE,K.STEEL)
		if low:continue
		k.disc(a+BARREL+X*.21*s,X*s,.058,INK,K.BLACK,6)
		for i in 6:
			var lug:=Y.rotated(X,i*PI/3.)
			k.disc(a+BARREL+X*.213*s+lug*.127,X*s,.018,PALE,K.STEEL,6)
		for i in 3:k.box(a+Y*(.85+.051*i)-Z*.213,Vector3(.13,.019,.053),INK)
	return k.unit(self,mat)


func _launcher(yoke:MeshInstance3D)->MeshInstance3D:
	# Broad rectangular pod, recessed central bore, paired rangefinders, and
	# a reinforced electrical bus. No handgrips, operator or humanoid rig.
	var k:=K.new(low)
	k.plate(-Z*.076,Vector3(.836,.654,1.574),.103,GRAPHITE,K.STEEL)
	k.plate(-Z*.718,Vector3(.871,.703,.185),.086,OXIDE,K.ENAMEL)
	k.plate(Z*.54,Vector3(.883,.696,.116),.079,PALE,K.ENAMEL)
	k.plate(Z*.632,Vector3(.858,.681,.137),.065,OXIDE,K.ENAMEL)
	k.plate(Z*.711,Vector3(.813,.614,.076),.059,INK,K.RUBBER)
	k.barrel(Z*.775,Z,.263,.192,IRON,K.STEEL,14)
	k.barrel(Z*.912,Z,.242,.147,GRAPHITE,K.STEEL,14)
	k.barrel(Z*.991,Z,.249,.093,OXIDE,K.ENAMEL,14)
	k.lathe(O,Z,[Vector2(.265,1.03),Vector2(.264,1.091),Vector2(.241,MUZZLE),Vector2(.182,MUZZLE)],PALE,K.STEEL,16)
	k.lathe(O,Z,[Vector2(.183,MUZZLE),Vector2(.166,.878)],RUBBER,K.RUBBER,16)
	k.disc(Z*.884,Z,.168,INK,K.BLACK,12)
	k.ring(Z*1.034,Z,.175,.014,RED,K.BULB,16)
	k.barrel(-Z*.818,-Z,.212,.119,INK,K.STEEL,12)
	k.ring(-Z*.881,-Z,.205,.042,IRON,K.STEEL,12)
	k.plate(Y*.388+Z*.292,Vector3(.451,.193,.411),.041,INK,K.ENAMEL)
	k.plate(Y*.494+Z*.294,Vector3(.493,.064,.442),.024,IRON,K.STEEL)
	for s:float in [-1.,1.]:
		var lens:=Vector3(.094*s,.388,.509)
		k.barrel(lens,Z,.08,.079,STONE,K.STEEL,9)
		k.disc(lens+Z*.044,Z,.057,ORANGE if s>0. else RED,K.BULB,10)
		k.disc(lens+Z*.045,Z,.022,LIGHT,K.BULB,7)
		var plate:=X*s*.416
		k.box(plate+Y*.208-Z*.056,Vector3(.042,.08,1.067),STRIPE,K.ENAMEL)
		k.box(plate-Y*.223-Z*.056,Vector3(.045,.048,1.088),IRON,K.STEEL)
		k.box(plate*.827+Z*.75,Vector3(.053,.323,.031),RED,K.LIGHT)
		if low:continue
		for j in 5:
			k.box(X*s*.423-Z*(.31+j*.063),Vector3(.051,.273,.032),INK,K.BLACK,Basis(X,.167))
		for j in 3:
			k.box(X*s*.424+Z*(.254+j*.068),Vector3(.047,.19,.037),PALE,K.PAINT,Basis(X,.37))
		for i in 2:
			k.barrel(Vector3(.291*s,i*.462-.231,.759),Z,.023,.027,PALE,K.STEEL,6)
	return k.unit(yoke,mat)


func _make_rounds(quality:int,reduced:bool)->void:
	var k:=K.new(low)
	k.barrel(-Z*.084,Z,.104,1.14,INK,K.STEEL,10)
	k.barrel(Z*.332,Z,.173,.502,RED,K.ENAMEL,10,.117)
	k.barrel(Z*.655,Z,.118,.177,PALE,K.STEEL,10,.035)
	k.barrel(-Z*.048,Z,.116,.128,RED,K.ENAMEL,10)
	k.barrel(Z*.154,Z,.153,.113,PALE,K.BULB,10)
	k.barrel(-Z*.385,Z,.113,.093,LIGHT,K.BULB,10)
	k.barrel(-Z*.638,Z,.137,.183,ORANGE,K.BULB,10)
	for i in 4:
		var fin:=X.rotated(Z,i*PI*.5)
		k.tri(fin*.095-Z*.558,fin*.366-Z*.673,fin*.095-Z*.202,PALE,K.STEEL)
	var first:=k.unit(self,mat)
	missiles.assign([first,K.duplicate_part(first,self,O)])
	k=K.new()
	var count:int=[9,15,21,29][quality]
	# Particle slots: flight and impact, exhaust, sensor, ignition and hot grit.
	# Particle timing lives in the shader. One draw per salvo member.
	for family in 9:
		var n:int=[count, count, count*2, 7, 6, 4, 1, 5 if low else 10, 6 if low else 12][family]
		for i in n:k.tile(X*(i+.5)/n,X*.002,Y*.002,PALE,family)
	for i in 2:
		var s:=ShaderMaterial.new()
		s.shader=FLIGHT
		s.set_shader_parameter("vapor",preload("res://world/weave.png"))
		s.set_shader_parameter("subtle",reduced)
		var part:=k.unit(self,s) if i==0 else K.duplicate_part(effects[0],self,O)
		part.material_override=s
		part.custom_aabb=AABB(Vector3(-14.,-19.,-12.),Vector3(125.,34.,32.))
		effects.append(part)


func _aim(pivot:MeshInstance3D,tube:MeshInstance3D,goal:Vector3,recoil:float)->void:
	var dir:=goal-(pivot.position+BARREL)
	pivot.rotation.y=atan2(dir.x,dir.z)
	var pitch:=-atan2(dir.y,Vector2(dir.x,dir.z).length())
	var axis:=Basis(X,clampf(pitch-.094*recoil,-.34,.81))
	tube.transform=Transform3D(axis,BARREL-axis.z*(.143*recoil))


func animate(g)->void:
	for j in 2:
		effects[j].hide()
		missiles[j].hide()
	# Submit the shared transparent pipeline with zero alpha during the
	# initial gallery reveal. The first lock can then use it immediately.
	if g.clock<.067 and g.volley<0:
		var standby:ShaderMaterial=effects[0].material_override
		standby.set_shader_parameter("age",-1.)
		standby.set_shader_parameter("hit",false)
		effects[0].show()
	mat.set_shader_parameter("hot",Vector3.ZERO)
	mat.set_shader_parameter("hot_alt",Vector3.ZERO)
	mat.set_shader_parameter("fire_power",.0)
	mat.set_shader_parameter("alt_power",.0)
	mat.set_shader_parameter("damage",float(g.mistakes)/g.max_hp)
	for i in stations.size():
		var active:bool=i==g.volley
		var t:float=g.clock-g.SIGHTS[i]-g.delay(i)
		var near:bool=absf(pivots[stations[i]].position.x-g.line_x)<43. or active
		for j in (2 if g.salvo(i) else 1):
			var y:=stations[i]+j
			var pivot:=pivots[y]
			var tube:=tubes[y]
			pivot.visible=near
			if not near:continue
			var origin:=pivot.position+BARREL
			var idle:=origin+Vector3(-.46,.448,4.59)
			var sight:=Vector3(g.lead,Track.rail(g.lead)-4.49,.0)
			var approach:=smoothstep(-2.4,-.71,t)
			var look:=idle.lerp(sight,approach)
			var kick:=.0
			if active:
				# Aim the optical head at the car before settling onto the
				# predicted detent. The muzzle position at ignition is immutable.
				var at:Vector3=g.target_position(j)
				look=look.lerp(at,smoothstep(-g.delay(i),-.128,t))
				if t>.0 and t<.38 and not g.reduced:
					kick=sin(PI*t/.38)*exp(-t*4.4)
				if t<g.flight(i)+.83:
					var muzzle:=origin+origin.direction_to(look)*MUZZLE
					_round(g,j,t,muzzle,at)
			# Return to a protected idle angle before the next bay locks.
			_aim(pivot,tube,look.lerp(idle,smoothstep(.33,1.24,t)),kick)


func _round(g,j:int,t:float,muzzle:Vector3,at:Vector3)->void:
	var flight:float=g.flight(g.volley)
	var u:=maxf(.0,t/flight)
	var hit:bool=g.hit_at>=g.SIGHTS[g.volley] and absf(g.burst.x-at.x)<.001
	if hit:u=minf(u,1.)
	# Accelerate away from the muzzle. A miss passes the near edge of the
	# platform and continues into the foreground, without homing or popping.
	var rocket:=muzzle.lerp(at,u*(.48+.52*u))
	var end:=t-flight
	var visible_now:=t>=0. and end<(.0 if hit else .45)
	var model:=missiles[j]
	model.visible=visible_now
	if visible_now:
		var aim:=Basis.looking_at(muzzle-at,Y)
		# A miss travels past the front of the cage before receding into
		# the exhaust bloom. Do not cull a full-width rocket at the rail.
		var tail:=1.-.999*smoothstep(.31,.45,end)
		model.transform=Transform3D(aim.scaled(Vector3.ONE*tail),rocket)
	var plume:=effects[j]
	plume.visible=true
	var s:ShaderMaterial=plume.material_override
	s.set_shader_parameter("age",t)
	s.set_shader_parameter("flight",flight)
	s.set_shader_parameter("hit",hit)
	s.set_shader_parameter("muzzle",muzzle)
	s.set_shader_parameter("mark",at)
	var energy:=.0
	if t<.0:energy=.33+.19*smoothstep(-.36,.0,t)
	elif visible_now:energy=.95+2.41*(1.-smoothstep(.0,.16,t))
	elif hit:energy=3.37*(1.-smoothstep(.0,.41,end))
	if g.reduced:energy*=.51
	mat.set_shader_parameter("hot" if j==0 else "hot_alt",rocket)
	mat.set_shader_parameter("fire_power" if j==0 else "alt_power",energy)
