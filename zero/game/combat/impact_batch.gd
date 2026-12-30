## The same small immutable geometry is reused by all combatants and by every
## quality level. Particles do not own a node, a timer, or a physics body.
extends RefCounted

enum {DUST, FLASH, SPARK, CHUNK, TRACE, JET, STEP, GROUND, EDGE, PORT, SPLINTER, SWEEP, RETURN_LINE, SLUG, SHAVING, PELLET}
enum {GLOW, STREAK, SMOKE, CORDITE, FLAME, CHIP, PLUME, DROP, GLINT, CORE, PLUS, LASER, TAIL, BLADE, SOLID, POWDER}
const SHARD:=19
const VAPOUR:=23
const ORANGE := Color("ff932f")
const WARM := Color("ffca72")
const PEARL := Color("fffbe6")
const JADE := Color("90f7dc")
const STEEL := Color("bac9cf")
const ZERO := Vector3.ZERO
const LIGHT := -0.006
const EXTRA_PELLETS:=8

var _v := PackedVector3Array()
var _u := PackedVector2Array()
var _c := PackedColorArray()
var _interval := PackedVector2Array()
var _shape := PackedFloat32Array()
var _move := PackedFloat32Array()
var _index := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var span := 0.

func build(kind:String) -> ArrayMesh:
	_rng.seed = kind.hash()
	match kind:
		"shot": _shot()
		"buckshot":
			_shot()
			_spread()
		"skip","wet","concrete","glass","steel","soft","metal","hit","head","guard","break": _contact(kind)
		"parry","deflect": _intercept(kind=="deflect")
		"dodge","perfect","heal": _step(kind)
		"strike","heavy","special","finisher": _knife(kind)
		_:return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_COLOR] = _c
	data[Mesh.ARRAY_TEX_UV] = _u
	data[Mesh.ARRAY_TEX_UV2] = _interval
	data[Mesh.ARRAY_CUSTOM0] = _shape
	data[Mesh.ARRAY_CUSTOM1] = _move
	data[Mesh.ARRAY_INDEX] = _index
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var geometry := ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, flags)
	geometry.custom_aabb = AABB(Vector3(-4.5,-4.,-4.5),Vector3(9.,8.,9.))
	if kind in ["shot","buckshot"]:
		geometry.custom_aabb = AABB(Vector3(-5.,-6.,-50.), Vector3(10.,12.,55.))
	return geometry

func _rand(lo:float,hi:float) -> float:
	return _rng.randf_range(lo,hi)

static func uv(tile:int, u:float, v:float) -> Vector2:
	return (Vector2(tile%4,tile/4) * 128. + Vector2.ONE * 4.5 + Vector2(u,v) * 119.) / Vector2(512.,768.)

func _quad(tile:int, mode:int, start:float, life:float, p:Vector3, size:Vector2, hue:Color, alpha:float,
		velocity:=Vector3.ZERO, param:=0., spin:=0., detail:=0) -> void:
	span = maxf(span,start+life)
	var i := _v.size()
	_index.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))
	for j in 4:
		var x := float(j%2)
		var y := float(j/2)
		_v.append(p)
		_u.append(uv(tile,x,y))
		_c.append(Color(hue,alpha))
		_interval.append(Vector2(start,life))
		_shape.append(float(mode+16*detail))
		_shape.append((x-.5)*size.x)
		_shape.append((.5-y)*size.y)
		_shape.append(spin)
		_move.append(velocity.x)
		_move.append(velocity.y)
		_move.append(velocity.z)
		_move.append(param)

func _flare(start:float,duration:float,at:Vector3,size:float,col:Color,alpha:float) -> void:
	_quad(GLOW, FLASH, start, duration, at, Vector2.ONE*size, col, alpha, ZERO, .18)

func _shot()->void:
	# Smoke is detached in world space. The last three wisps stay near the
	# bore while the leading vapour cools and curls up in the slipstream.
	for i in 8:
		var residue:=i>=5
		var p:=Vector3(_rand(-.028,.028),_rand(-.021,.035),_rand(-.078,-.027))
		var drift:=Vector3(.067+_rand(-.065,.051),_rand(.12,.26),_rand(-.12,-.034) if residue else _rand(-.58,-.21))
		var w:=_rand(.074,.135) if residue else _rand(.13,.24)
		var shade:=Color("a5b6c1") if i%2 else Color("c6d0d2")
		var t:=.053+i*.008 if residue else .012+i*.006
		_quad(VAPOUR if residue else SMOKE+i%2,DUST,t,_rand(.34,.64),p,Vector2(w,w*.89),
			shade,.21 if residue else .19,drift,1.57,_rand(0.,TAU),i%3)
	_quad(VAPOUR,DUST,.015,.221,Vector3(.0,.0,-.07),Vector2.ONE*.124,Color("d9cbb9"),.32,
		Vector3(.0,.054,-.29),1.86,.25,1)
	# A narrow shutter trace and its faint scatter. The head always stops at
	# the original hit. Camera-facing shots are strongly attenuated in shader.
	_quad(TAIL,TRACE,.0,.053,ZERO,Vector2(.12,1.),Color("ffb968"),.34,ZERO,.35,0.,1)
	_quad(TAIL,TRACE,.0,.044,ZERO,Vector2(.046,1.),PEARL,.98,ZERO,.14)
	for i in 5:
		var v:=Vector3(_rand(-1.54,1.41),_rand(-.74,1.08),_rand(-5.82,-3.))
		_quad(STREAK,SPARK,-.007,_rand(.039,.095),v*.014,Vector2(.0072,_rand(.041,.138)),
			ORANGE if i%2 else WARM,.94,v,.0,_rand(.0,TAU),1+i%2)
	# Outer scatter, lateral vents, ragged primary lobe and white core.
	_quad(GLOW,PORT,-.002,.077,Vector3(.0,.0,-.066),Vector2.ONE*.65,Color("ff872e"),.48)
	for i in 2:
		var v:=Vector3(-1. if i==0 else 1.,.37 if i==0 else -.28,.74)
		_quad(FLAME,JET,.0,.041,ZERO,Vector2(.086,1.),ORANGE,.89,v,.133,.0,1)
		_quad(PLUME,JET,.0,.034,ZERO,Vector2(.044,1.),PEARL,.97,v,.095,.0,2)
	for i in 4:
		var a:=i*TAU/4.+.47
		_quad(PLUME,JET,.0,.043,ZERO,Vector2(.069,1.),Color("ffb046"),.85,
			Vector3(cos(a)*.56,sin(a)*.56,.0),_rand(.127,.213),0.,1+i%2)
	_quad(FLAME,JET,.0,.056,ZERO,Vector2(.191,1.),Color("ff7c26"),.93,ZERO,.313)
	_quad(PLUME,JET,.0,.049,ZERO,Vector2(.128,1.),Color("ffce67"),1.,ZERO,.252)
	_quad(FLAME,JET,.0,.041,ZERO,Vector2(.084,1.),Color("fffbe7"),1.,ZERO,.184)
	_quad(CORE,PORT,-.001,.049,Vector3(.0,.0,-.035),Vector2.ONE*.106,Color("fff7d7"),.99)
	_quad(GLINT,PORT,.0,.032,Vector3(.0,.0,-.035),Vector2(.316,.028),Color("ffe4a4"),.64,ZERO,.0,.0,1)

# Four quads per secondary pellet in the same mesh as the discharge.
# Position and surface class come from the shot, never a second dispersion.
func _spread()->void:
	for i in EXTRA_PELLETS:
		var slot:=Vector3(i,0.,0.)
		_quad(TAIL,PELLET,.0,_rand(.03,.049),slot,Vector2(.025,1.),WARM,.69,ZERO,0.)
		_quad(CORE,PELLET,-.003,.071,slot,Vector2.ONE*.079,PEARL,.91,ZERO,1.)
		_quad(POWDER,PELLET,-.004,_rand(.18,.28),slot,Vector2.ONE*.145,STEEL,.57,ZERO,2.,_rand(.0,TAU))
		var v:=Vector3(_rand(-1.8,1.8),_rand(.2,2.3),_rand(1.1,2.7))
		_quad(STREAK,PELLET,-.009,_rand(.12,.187),slot,Vector2(.016,.108),WARM,.96,v,3.,0.,1)

func _powder(key:String,count:int,scale:float)->void:
	var masonry:=key in ["concrete","skip"]
	var wet:=key=="wet"
	var cloth:=key in ["hit","head","soft"]
	for i in count:
		var v:=Vector3(_rand(-.22,.22),_rand(-.19,.24),_rand(.097,.36))*scale
		if masonry or wet:v.y+=.073
		var size:=_rand(.106,.31)*scale
		var hue:=Color("b8c4c9") if i%2 else Color("65737b")
		if masonry:hue=Color("cfc9ba") if i%3 else Color("867e71")
		if wet:hue=Color("bccfd8")
		if cloth:hue=Color("aab3b3") if i%3 else Color("434f58")
		var tile:=POWDER if masonry or cloth else CORDITE if i%2 else SMOKE
		var alpha:=.61 if masonry else .29 if cloth or wet else .28
		_quad(tile,DUST,-.016+i*.004,_rand(.32,.68) if masonry else _rand(.18,.41),v*.074,
			Vector2(size,size*.93),hue,alpha,v,1.18,_rand(.0,TAU),i%3)

func _chips(key:String,count:int,scale:float)->void:
	var glass:=key=="glass"
	var cloth:=key in ["hit","head","soft"]
	var masonry:=key in ["concrete","skip"]
	var wet:=key=="wet"
	for i in count:
		var v:=Vector3(_rand(-1.88,1.88),_rand(-1.64,2.58),_rand(.52,3.02))*scale
		if wet:v=Vector3(_rand(-1.28,1.39),_rand(-.69,1.8),_rand(.78,3.24))
		var size:=_rand(.008,.024)*scale
		var hue:=Color("35424b").lerp(Color("a8b2ba"),_rand(.0,1.))
		var stretch:=_rand(1.,2.24)
		var alpha:=.96
		var tile:=CHIP
		if glass:
			tile=SHARD
			hue=Color("d5f4ff") if i%3 else Color("658593")
			alpha=.78
			stretch*=1.61
		elif wet:
			tile=DROP
			hue=Color("bdd5e0")
			alpha=.85
			size*=.79
		elif masonry:
			hue=Color("585751").lerp(Color("dbd4bf"),_rand(.0,1.))
			size*=1.28
		elif cloth:
			hue=Color("583332") if i%3==0 and key!="soft" else Color("283541") if i%3==1 else Color("798891")
			size*=.67
		elif key=="break":
			tile=SHARD
			size*=1.47
		var life:=_rand(.12,.29) if cloth else _rand(.21,.58)
		_quad(tile,SPLINTER if glass else CHUNK,-.011,life,v*.015,Vector2(size,size*stretch),
			hue,alpha,v,_rand(-29.,32.),_rand(.0,TAU),i%3)

func _sparks(count:int,scale:float,high:bool=false,cool:bool=false)->void:
	for i in count:
		var up:=high and i%4!=0
		var v:=Vector3(_rand(-4.81,4.81),_rand(.61,5.15) if up else _rand(-3.1,4.27),_rand(.57,4.3))*scale
		var w:=_rand(.011,.024)*scale
		var h:=_rand(.056,.227)*scale
		var hue:=WARM if i%3 else PEARL
		if cool:hue=Color("e3f7ff")
		var seed_value:=_rand(.0,TAU)
		var life:=_rand(.093,.26)
		var start:=_rand(-.011,.003)
		var origin:=v*.017
		if i%3==0:
			_quad(GLOW,SPARK,start,life,origin,Vector2.ONE*w*3.1,STEEL if cool else ORANGE,.41,v,.0,seed_value,2)
		_quad(STREAK,SPARK,start,life,origin,Vector2(w,h),hue,.99,v,.0,seed_value,i%3)
		if i%3==0:
			_quad(CORE,SPARK,start,life,origin,Vector2.ONE*w*.89,PEARL,1.,v,.0,seed_value,1)

func _contact(key:String)->void:
	var broken:=key=="break"
	var soft:=key in ["hit","soft"]
	var hard:=key in ["steel","metal","guard"]
	var head:=key=="head"
	var glass:=key=="glass"
	var masonry:=key in ["concrete","skip"]
	var wet:=key=="wet"
	var span_size:=1.06 if broken or wet else .78 if soft or head else .94
	var pos:=Vector3(.0,.0,.035)
	_powder(key,9 if masonry or wet else 5 if soft or head or broken else 3,span_size)
	_chips(key,15 if broken or masonry or glass else 21 if wet else 9 if soft or head else 5,span_size)
	if soft:
		if key=="hit":
			_flare(LIGHT,.054,pos,.218,Color("dbc4a9"),.59)
			_quad(CORE,FLASH,LIGHT,.039,pos,Vector2.ONE*.059,PEARL,.87)
		return
	if wet:
		# A small crown on wet concrete, two concentric ripples on open sea.
		_quad(VAPOUR,GROUND,.0,.226,ZERO,Vector2(.29,.23),Color("d0e3e9"),.48,ZERO,2.28,.31)
		_quad(VAPOUR,GROUND,.048,.371,ZERO,Vector2(.21,.2),Color("e6f8f2"),.58,ZERO,3.17,1.7,1)
		for i in 8:
			var v:=Vector3(_rand(-1.01,1.21),_rand(-1.03,.83),_rand(1.17,2.31))
			_quad(STREAK,SPARK,-.006,.177,v*.011,Vector2(.021,.146),Color("e2f7fc"),.91,v,.0,_rand(.0,TAU),i%3)
	if masonry or wet:
		# A grazing concrete strike can throw a few incandescent grains.
		_flare(LIGHT,.072,pos,.407,Color("ffc68b"),.56)
		_sparks(4 if not wet else 3,.55,false,wet)
		_quad(CORE,FLASH,LIGHT,.041,pos,Vector2.ONE*.079,PEARL,.93)
		return
	var shade:=Color("b5d3ff") if glass or head else ORANGE
	_flare(LIGHT,.096,pos,.61*span_size,shade,.81 if hard or broken else .64)
	if broken:_sparks(17,.96)
	elif head or glass:_sparks(8,.66,false,true)
	else:_sparks(16 if key=="steel" else 10,.94 if key=="steel" else .78)
	_quad(CORE,FLASH,LIGHT,.065,pos,Vector2.ONE*.146*span_size,PEARL,.97)
	if not hard:
		_quad(GLINT,FLASH,.0,.071,pos,Vector2(.54,.048),PEARL,.88,ZERO,.02,-.39)

# A single static draw per intercept. Incoming and returning glints, moving
# hot metal and contact flecks share the ordinary burst pool and mask atlas.
func _intercept(ballistic:bool)->void:
	var frost:=Color("cddffc")
	var silver:=Color("f7fbff")
	var nickel:=Color("adc8e6")
	var hot:=Color("ffc77d")
	_powder("steel",2,.81)
	_chips("glass",6,.97)
	# Nearly edge-parallel sprays. The bevel drives longer sparks off the
	# blade, the transverse flecks distinguish an incoming shot from steel.
	for i in (23 if ballistic else 24):
		var over:=1. if i%2 else -1.
		var skitter:=_rand(9.2,19.3)*over
		var v:=Vector3(skitter,_rand(-2.12,2.58),_rand(-1.89,3.48))
		if i%4 in [0,3]:v=Vector3(_rand(-3.51,4.28),skitter*.83,_rand(-3.71,2.27))
		if i%5==4:v*=.54
		var h:=_rand(.395,.67) if i%3!=2 else _rand(.151,.376)
		var w:=_rand(.028,.045)
		var t:=_rand(-.011,.004) if i<14 else _rand(.0,.038)
		var life:=_rand(.158,.315)
		var tone:=hot if i%3!=1 else silver
		var jitter:=_rand(.0,TAU)
		# Every quality tier keeps a full fan, only fine glints drop out.
		var detail:=0 if i<11 else 1 if i<18 else 2
		_quad(STREAK,SHAVING,t,life,v*.016,Vector2(w,h),tone,.995,v,.0,jitter,detail)
		if i in [0,1,3,5,9,14]:
			_quad(GLOW,SHAVING,t,life,v*.016,Vector2.ONE*.078,ORANGE,.52,v,.0,jitter,maxi(1,detail))
	if ballistic:
		# The tracer end and the slug advance together. The round reaches
		# a wall on the same tick that its surface response is released.
		_quad(TAIL,RETURN_LINE,.0,.079,ZERO,Vector2(.061,1.),Color("ffa764"),.92,ZERO,-1.)
		_quad(TAIL,RETURN_LINE,.0,.217,ZERO,Vector2(.045,1.),silver,1.)
		_quad(TAIL,RETURN_LINE,.0,.217,ZERO,Vector2(.128,1.),Color("ffe190"),.63,ZERO,.0,.0,1)
		_quad(GLOW,SLUG,.0,.166,ZERO,Vector2.ONE*.191,hot,.92,ZERO,.0,.0,1)
		_quad(CORE,SLUG,.0,.166,ZERO,Vector2.ONE*.083,silver,.99)
		_quad(STREAK,SLUG,.0,.166,ZERO,Vector2(.037,.34),PEARL,.99,ZERO,1.)
	else:
		# Adjacent stations share their angular endpoints in shader space.
		# The tapered surface follows the edge and sweeps across its normal.
		for i in 10:
			var t:=-.9+i*.2
			var anchor:=Vector3(t,.0,.0)
			_quad(BLADE,SWEEP,-.008,.212,anchor,Vector2(.159,.2),nickel,.858)
			_quad(SOLID,SWEEP,-.008,.212,anchor,Vector2(.022,.2),silver,.98,ZERO,1.)
	_flare(-.003,.124,ZERO,1.03 if ballistic else 1.25,nickel,.9)
	_quad(CORE,FLASH,-.003,.055,ZERO,Vector2.ONE*.174,silver,.98)
	_quad(GLINT,FLASH,.0,.116,ZERO,Vector2(1.4,.104),silver,.99,ZERO,.59,.23)
	_quad(GLINT,FLASH,.0,.093,ZERO,Vector2(.82,.069),frost,.88,ZERO,.36,-1.34,1)
	_quad(GLOW,GROUND,.0,.132,ZERO,Vector2(1.39,1.21),frost,.146,ZERO,.0,.0,1)

func _step(kind:String) -> void:
	if kind=="heal":
		_quad(GLOW,GROUND,.0,.51,ZERO,Vector2(1.12,1.12),JADE,.30,ZERO,.09)
		_quad(PLUS,FLASH,.0,.51,Vector3(.26,1.50,.0),Vector2.ONE*.23,JADE,.93,Vector3(.06,.25,0.),-.42)
		return
	var perfect := kind=="perfect"
	for i in 7:
		var p := Vector3(_rand(-.20,.20),.072,_rand(-.14,.14))
		var w := _rand(.18,.41)
		_quad(SMOKE+i%2,STEP,.019*i,_rand(.236,.41),p,Vector2(w,w*.63),STEEL,
			.29 if not perfect else .42,Vector3(_rand(-.20,.20),_rand(.021,.11),.13),float(i)*.133,_rand(0.,TAU),i%3)
	for i in 12:
		var ray := Vector3(_rand(-1.4,1.4),_rand(.32,2.18),_rand(-.22,1.16))
		_quad(DROP,CHUNK,.002,_rand(.163,.37),Vector3(0.,.053,0.),Vector2(.022,.05),STEEL,.84,ray,17.,0.,i%3)
	if perfect:
		_quad(GLINT,FLASH,.018,.18,Vector3(.0,.72,.04),Vector2(.75,.10),JADE,.92,ZERO,.25,.69)
		_quad(GLOW,GROUND,.018,.26,ZERO,Vector2(1.05,.72),JADE,.24,ZERO,.16)

func _knife(kind:String) -> void:
	# A compact fallback for rigs without a blade locator.
	var force := 1.33 if kind=="finisher" else 1.18 if kind=="heavy" else 1.
	var lean := -.17 if kind=="heavy" else .11
	_quad(TAIL,EDGE,-.03,.165,ZERO,Vector2(.16,.77)*force,STEEL,.87,Vector3(0,lean,0),.79)
	_quad(TAIL,EDGE,-.03,.144,ZERO,Vector2(.046,.66)*force,PEARL,.96,Vector3(0,lean,0),.83)
