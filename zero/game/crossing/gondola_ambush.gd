## Static galleries, hinged shoulder launchers and a pool of two projectiles.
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
const CLOTH:=Color("243139")
const STONE:=Color("515755")
const PALE:=Color("d4ccb4")
const RED:=Color("be3024")
const ORANGE:=Color("f66132")
const LIGHT:=Color("ffce69")
const BARREL:=Vector3(.277,1.533,.045)
const MUZZLE:=1.24
const FLIGHT=preload("res://crossing/gondola_flight.gdshader")
var men:Array[MeshInstance3D]=[]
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
		stations.append(men.size())
		var pair:bool=g.salvo(i)
		for j in (2 if pair else 1):
			var pos:=foot+X*(float(2*j-1)*.77 if pair else .0)
			var man:=_operator() if men.is_empty() else K.duplicate_part(men[0],self,O)
			men.append(man)
			man.position=pos
			var tube:=_launcher(man) if tubes.is_empty() else K.duplicate_part(tubes[0],man,O)
			tube.position=BARREL
			tubes.append(tube)
	steel.unit(self,mat)
	_make_rounds(g.quality,g.reduced)


func _balcony(k:K,p:Vector3)->void:
	k.origin(p)
	# Open lookout. The low toe-board keeps the gunner's stance and the
	# descending projectile clear of the parapet. A pale windbreak behind
	# the heads gives the visor and tube the same contrast in all three bays.
	k.box(Vector3(.0,-.158,-.672),Vector3(4.074,.315,3.28),CLOTH,K.STEEL)
	k.box(Vector3(.0,-.141,.973),Vector3(4.19,.229,.171),STONE,K.ENAMEL)
	k.box(Vector3(.0,-.349,.965),Vector3(3.96,.166,.271),INK,K.WIRE)
	k.box(Vector3(.0,.187,.876),Vector3(3.921,.396,.168),CLOTH,K.STEEL)
	k.box(Vector3(.0,.234,.967),Vector3(3.238,.284,.08),INK,K.INSET)
	k.box(Vector3(.0,.41,.958),Vector3(3.90,.078,.193),PALE,K.ENAMEL)
	k.box(Vector3(.0,1.116,-1.773),Vector3(3.74,2.249,.153),INK,K.STEEL)
	k.tile(Vector3(.0,1.43,-1.684),X*3.56,Y*1.451,Color("899290"),K.WINDOW)
	k.box(Vector3(.0,2.297,-1.684),Vector3(4.17,.171,.742),CLOTH,K.STEEL)
	k.box(Vector3(.0,2.203,-1.452),Vector3(2.478,.074,.199),PALE,K.BULB)
	for side in [-1.,1.]:
		var q:Vector3=X*side*1.85
		k.box(q+Y*.462+Z*.946,Vector3(.171,1.022,.192),CLOTH,K.STEEL)
		k.box(q+Y*1.014+Z*.956,Vector3(.157,.171,.171),RED,K.LIGHT)
		k.box(q+Y*1.149+Z*.951,Vector3(.223,.091,.219),INK)
		for h in [.53,1.05]:
			k.box(q+Y*h-Z*.42,Vector3(.096,.093,2.794),STONE,K.ENAMEL)
		var rear:=q-Z*2.231
		k.box(rear-Y*1.494,Vector3(.225,7.893,.234),STONE,K.STEEL)
		k.beam(rear-Y*2.775,q+Z*.796-Y*.359,.17,.197,CLOTH,K.STEEL)
		k.box(rear-Y*5.007,Vector3(.51,.339,.716),CLOTH,K.STEEL)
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


func _operator()->MeshInstance3D:
	var k:=K.new(low)
	for d in [-1.,1.]:
		var hip:=Vector3(.158*d,.884,-.14)
		var knee:=Vector3(.239*d,.485,.088+.211*d)
		var ankle:=Vector3(.259*d,.125,-.205+.234*d)
		k.beam(hip,knee,.185,.237,CLOTH,K.RUBBER)
		k.beam(knee,ankle,.164,.177,CLOTH,K.RUBBER)
		k.box(ankle+Z*.063-Y*.051,Vector3(.188,.151,.298),INK,K.RUBBER)
		k.box(knee+Z*.073,Vector3(.19,.192,.171),STONE)
	k.plate(Vector3(.0,1.17,-.068),Vector3(.553,.683,.408),.085,INK,K.RUBBER,Basis(X,.207))
	k.plate(Vector3(.0,1.267,.104),Vector3(.492,.383,.174),.045,CLOTH,K.STEEL,Basis(X,.207))
	k.box(Vector3(.0,.902,-.101),Vector3(.543,.169,.403),STONE,K.RUBBER)
	k.origin(Vector3(-.075,.0,.0))
	k.box(Vector3(.0,1.603,.067),Vector3(.327,.322,.32),CLOTH,K.RUBBER)
	k.plate(Vector3(.0,1.754,.064),Vector3(.401,.336,.397),.054,INK,K.ENAMEL)
	k.box(Vector3(.0,1.782,.095),Vector3(.446,.087,.404),STONE,K.ENAMEL)
	k.box(Vector3(.0,1.696,.0),Vector3(.462,.193,.175),CLOTH,K.RUBBER)
	k.box(Vector3(.0,1.593,.208),Vector3(.261,.097,.132),INK,K.RUBBER)
	k.plate(Vector3(.0,1.669,.22),Vector3(.419,.156,.127),.05,INK,K.STEEL)
	k.box(Vector3(.0,1.672,.286),Vector3(.347,.06,.034),ORANGE,K.BULB)
	k.reset()
	k.plate(Vector3(-.291,1.374,.03),Vector3(.166,.211,.244),.046,RED)
	k.plate(Vector3(.291,1.374,.03),Vector3(.166,.211,.244),.046,RED)
	for s in [-1.,1.]:
		k.box(Vector3(s*.294,1.313,.049),Vector3(.163,.076,.253),PALE,K.PAINT)
		k.box(Vector3(s*.187,1.351,.193),Vector3(.076,.284,.051),STONE,K.RUBBER,Basis(X,.207))
		k.box(Vector3(s*.119,1.063,.199),Vector3(.172,.22,.109),CLOTH,K.RUBBER)
		k.box(Vector3(s*.119,1.101,.261),Vector3(.173,.069,.039),STONE,K.RUBBER)
	k.box(Vector3(.0,.917,.16),Vector3(.111,.096,.053),PALE,K.STEEL)
	k.rod(Vector3(-.189,1.114,-.169),Vector3(-.28,1.886,-.19),.014,INK,K.RUBBER,5)
	for side in [-1.,1.]:
		var elbow:=Vector3(.28*side,1.121,.212)
		var hand:=Vector3(.217+.052*side,1.285,.31-.109*side)
		k.rod(Vector3(.291*side,1.35,.033),elbow,.118,CLOTH,K.RUBBER,7)
		k.rod(elbow,hand,.099,STONE,K.RUBBER,7)
		k.oval(hand,Vector3(.089,.094,.139),INK,K.RUBBER,8,4)
	return k.unit(self,mat)


func _launcher(man:MeshInstance3D)->MeshInstance3D:
	var k:=K.new(low)
	k.barrel(Z*.173,Z,.124,1.913,CLOTH,K.STEEL,10)
	k.barrel(Z*.861,Z,.152,.488,INK,K.STEEL,10)
	k.barrel(-Z*.714,Z,.202,.42,STONE,K.STEEL,10,.142)
	k.barrel(Z*.253,Z,.156,.484,STONE,K.ENAMEL,10)
	k.box(Z*.434+Y*.143,Vector3(.237,.086,.441),INK,K.STEEL)
	k.box(-Z*.376-Y*.129,Vector3(.247,.124,.417),INK,K.RUBBER)
	k.barrel(-Z*.647,Z,.182,.093,PALE,K.PAINT,10)
	k.barrel(Z*.809,Z,.166,.207,RED,K.ENAMEL,10)
	for o in [-.59,.541,.982]:
		k.barrel(Z*o,Z,.174,.083,RED,K.ENAMEL,10)
	k.barrel(Z*1.145,Z,.185,.184,STONE,K.STEEL,10)
	k.disc(Z*MUZZLE,Z,.15,INK,K.BLACK)
	k.ring(Z*(MUZZLE+.004),Z,.126,.028,ORANGE,K.BULB,12)
	k.box(Y*.163+Z*.643,Vector3(.182,.125,.143),INK)
	k.box(Y*.169+Z*.723,Vector3(.121,.064,.039),LIGHT,K.BULB)
	k.box(Z*.16-Y*.196,Vector3(.072,.176,.095),INK,K.RUBBER)
	return k.unit(man,mat)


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
	# Particle slots: trail, smoke, sparks, impact flash, plume, muzzle, optic.
	# Particle timing lives in the shader. One draw per salvo member.
	for family in 7:
		var n:int=[count, count, count*2, 7, 6, 3, 1][family]
		for i in n:k.tile(X*(i+.5)/n,X*.002,Y*.002,PALE,family)
	for i in 2:
		var s:=ShaderMaterial.new()
		s.shader=FLIGHT
		s.set_shader_parameter("vapor",preload("res://world/weave.png"))
		s.set_shader_parameter("subtle",reduced)
		var part:=k.unit(self,s)
		part.custom_aabb=AABB(Vector3(-14.,-19.,-12.),Vector3(125.,34.,32.))
		effects.append(part)


func _aim(man:MeshInstance3D,tube:MeshInstance3D,target:Vector3,recoil:float)->void:
	var aim:=target-man.position
	man.rotation.y=atan2(aim.x,aim.z)
	var from:=man.transform*BARREL
	aim=target-from
	tube.transform=Transform3D(man.basis.transposed()*Basis.looking_at(-aim,Y)*Basis(X,-recoil*.233),BARREL-Z*.11*recoil)


func animate(g)->void:
	for j in 2:
		effects[j].hide()
		missiles[j].hide()
	mat.set_shader_parameter("hot",Vector3.ZERO)
	mat.set_shader_parameter("hot_alt",Vector3.ZERO)
	mat.set_shader_parameter("fire_power",.0)
	mat.set_shader_parameter("alt_power",.0)
	mat.set_shader_parameter("damage",float(g.mistakes)/g.max_hp)
	for i in stations.size():
		var active:bool=i==g.volley
		var visible_here:bool=absf(men[stations[i]].position.x-g.line_x)<27. or active
		var t:float=g.clock-g.SIGHTS[i]-g.delay(i)
		for j in (2 if g.salvo(i) else 1):
			var y:=stations[i]+j
			var man:=men[y]
			var tube:=tubes[y]
			man.visible=visible_here
			if not visible_here:continue
			var at:Vector3=g.target_position(j) if active else Vector3(g.cart,Track.rail(g.cart)-4.56,0.)
			var recoil:=0.
			if 0.<t and t<.47 and not g.reduced:recoil=sin(PI*t/.47)*exp(-t*6.)
			# A spent tube tips back as the shooter turns away to reload.
			# The muzzle used for the shot remains at the launch transform.
			var rest:=smoothstep(.41,1.54,t)
			if active and t<g.flight(i)+.83:
				_aim(man,tube,at,.0)
				var muzzle:Vector3=tube.global_transform*(Z*MUZZLE)
				_round(g,j,t,muzzle,at)
				if rest==.0 and recoil==.0:continue
			var safe:=man.position+Vector3(-1.07 if j==0 else 1.07,2.88,.0)
			_aim(man,tube,at.lerp(safe,rest),recoil)


func _round(g,j:int,t:float,muzzle:Vector3,at:Vector3)->void:
	var flight:float=g.flight(g.volley)
	var u:=maxf(.0,t/flight)
	var hit:bool=g.hit_at>=g.SIGHTS[g.volley] and absf(g.burst.x-at.x)<.001
	if hit:u=minf(u,1.)
	# Accelerate away from the muzzle. A miss passes the near edge of the
	# platform and continues into the foreground, without homing or popping.
	var rocket:=muzzle.lerp(at,u*(.48+.52*u))
	var end:=t-flight
	var visible_now:=t>=0. and end<(.0 if hit else .34)
	var model:=missiles[j]
	model.visible=visible_now
	if visible_now:model.transform=Transform3D(Basis.looking_at(muzzle-at,Y),rocket)
	var plume:=effects[j]
	plume.visible=true
	var s:ShaderMaterial=plume.material_override
	s.set_shader_parameter("age",t)
	s.set_shader_parameter("flight",flight)
	s.set_shader_parameter("hit",hit)
	s.set_shader_parameter("muzzle",muzzle)
	s.set_shader_parameter("mark",at)
	var energy:=.0
	if t<.0:energy=.57
	elif visible_now:energy=.93+2.25*(1.-smoothstep(.0,.18,t))
	elif hit:energy=4.67*(1.-smoothstep(.0,.53,end))
	if g.reduced:energy*=.51
	mat.set_shader_parameter("hot" if j==0 else "hot_alt",rocket)
	mat.set_shader_parameter("fire_power" if j==0 else "alt_power",energy)
