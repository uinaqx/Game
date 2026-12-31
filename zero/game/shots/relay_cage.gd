## The cage stays at the origin. Cab hardware, exterior guides and the port
## have separate transforms so fingers and planted boots never inherit drift.
extends Node3D
const Visor=preload("res://shots/relay_visor.gd")
const Fabric=preload("res://world/fabric.gd")
const Port=preload("res://shots/relay_port.gd")
const Surface=preload("res://shots/relay_siding.gdshader")
const RAIL:=1.101
const DEPTH:=.502
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const LIT:=Fabric.Finish.LIT
const STEEL:=Fabric.Finish.CAST
const DARK:="111a28"
const BLUE:="314654"
const EDGE:="607889"
const TRIM:="af7234"
const AMBER:="ffb651"
const IVORY:="f4ddae"
var _dawn:=false
var _quiet:=false
var _port:Port
var _metal:=ShaderMaterial.new()
var _beam:OmniLight3D
var _rim:OmniLight3D
var _cage:=Fabric.new()
var _hoist:Node3D
var _rain:Node3D

func _lamp(point:Vector3,tint:String,power:float,radius:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.light_color=Color(tint)
	light.light_energy=power
	light.omni_range=radius
	light.position=point
	light.light_specular=.69
	add_child(light)
	return light

func build(cam:Camera3D,day:bool,quality:int,reduced:bool)->void:
	_dawn=day
	_quiet=reduced
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("fab06b") if day else Color("574d72")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e5d5db") if day else Color("948dc6")
	env.ambient_light_energy=.48 if day else .393
	cam.environment=env
	_lamp(Vector3(-.067,2.33,.642),"fff0cd" if day else "aac5ec",1.28 if day else 1.06,3.25)
	_lamp(Vector3(-1.24,1.37,.291),"a2e0ff" if day else "f99466",.98 if day else 1.27,2.48)
	_rim=_lamp(Vector3(.78,1.89,-.791),"ffb252" if day else "6e95ff",2.63,3.72)
	_beam=_lamp(Vector3(-.71,1.54,-.6),"ffe19c" if day else "ffa161",1.7,2.81)
	_lamp(Vector3(.89,1.12,.881),"93c4f5",.44 if day else .39,2.23)
	_port=Port.new()
	add_child(_port)
	_port.build(day,quality)
	_metal.shader=Surface
	_metal.set_shader_parameter("dawn",day)
	_metal.set_shader_parameter("fine",quality>0)
	_cage.layer=_cage.fine
	_cabin()
	_rail()
	_batch("Car")
	_floors()
	_hoist=_batch("Landings")
	if not day and not reduced:
		var rng:=RandomNumberGenerator.new()
		rng.seed=329731
		for i in (530 if quality else 240):
			var p:=Vector3(rng.randf_range(-3.6,3.6),rng.randf_range(-2.,6.),rng.randf_range(-4.3,-1.35))
			var step:=rng.randf_range(.039,.148)
			_cage.face(p,X*.0028,(Y-X*.103)*step,"849aba",LIT)
			_cage.face(p+Y*8.,X*.0028,(Y-X*.103)*step,"849aba",LIT)
		_rain=_batch("Rain")
	_cage=null

func _batch(label:String)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=label
	n.mesh=_cage.layer.mesh()
	n.material_override=_metal
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_cage.layer=Fabric.Sheet.new()
	return n

func _cabin()->void:
	var b:=_cage
	var enamel:="365459" if _dawn else "354057"
	b.box(Vector3(0,-.094,-.203),Vector3(2.86,.18,1.87),DARK)
	for i in range(-6,7):
		b.box(Vector3(i*.211,.0,-.177),Vector3(.205,.012,1.72),BLUE)
		for k in 6:
			b.box(Vector3(i*.211,.006,-.881+.27*k),Vector3(.161,.003,.011),EDGE)
	b.box(Vector3(.0,2.61,-.173),Vector3(2.87,.193,1.89),enamel)
	b.box(Vector3(.0,2.429,-.106),Vector3(2.66,.051,.308),DARK,0,.019)
	for i in [-.098,.0,.098]:b.box(Vector3(.0,2.395,-.106+i),Vector3(1.93,.024,.061),"bcd6e4",LIT)
	b.box(Vector3(.0,.41,-1.068),Vector3(2.71,.818,.105),enamel)
	b.box(Vector3(.0,.794,-.989),Vector3(2.69,.055,.069),EDGE,STEEL)
	for i in 24:b.box(Vector3(-1.15+.1*i,.355,-1.007),Vector3(.057,.55,.02),BLUE)
	for s in [-1.,1.]:
		# Layered uprights, rubber impact guards, clamps and a grated side.
		for dz in [-.996,.551]:
			b.box(Vector3(s*1.278,1.28,dz),Vector3(.177,2.579,.135),enamel,0,.008)
			b.box(Vector3(s*1.193,1.28,dz+.013),Vector3(.053,2.575,.044),BLUE)
			for j in range(5):
				b.box(Vector3(s*1.278,.291+.487*j,dz),Vector3(.204,.058,.157),DARK)
				b.box(Vector3(s*1.278,.306+.487*j,dz+.076),Vector3(.192,.008,.011),EDGE)
		b.box(Vector3(1.299*s,1.206,-.211),Vector3(.082,.09,1.56),BLUE)
		b.box(Vector3(1.299*s,.083,-.211),Vector3(.083,.135,1.56),DARK)
		for j in range(13):
			b.box(Vector3(1.308*s,1.261,-.886+.11*j),Vector3(.011,2.29,.013),BLUE)
			b.box(Vector3(1.308*s,.219+.176*j,-.207),Vector3(.015,.011,1.49),BLUE)
		for dz in [.47,-.96]:
			b.tube(Vector3(1.173*s,.015,dz),Vector3(1.173*s,2.53,dz),.021,EDGE,10,STEEL)
		b.box(Vector3(.959*s,1.58,-1.043),Vector3(.236,1.515,.095),enamel,0,.012)
		b.box(Vector3(.959*s,1.63,-.984),Vector3(.193,1.197,.03),DARK)
		b.box(Vector3(1.02*s,1.61,-.958),Vector3(.015,1.08,.018),AMBER if _dawn else "85cbf1",LIT)
		for i in range(10):
			b.box(Vector3(.901*s,1.115+.106*i,-.952),Vector3(.037,.01,.009),EDGE)
		for k in range(4):
			var x:float=(1.105+.048*k)*s
			b.tube(Vector3(x,-6.,-1.294),Vector3(x,8.,-1.294),.017,DARK,8)
			b.box(Vector3(x-.01,1.,-1.282),Vector3(.004,14.,.025),EDGE,STEEL)
		for i in 3:
			var previous:=Vector3(.79*s,2.436,-.91)
			for k in range(1,13):
				var u:=float(k)/12.
				var p:=Vector3(s*(.79-.847*u),2.436-(.204+.056*i)*4.*u*(1.-u),-.923-.034*i)
				b.beam(previous,p,.017,.018,DARK)
				previous=p
	b.box(Vector3(0.,2.345,-1.05),Vector3(2.68,.24,.141),DARK)
	b.box(Vector3(0.,2.271,-.961),Vector3(2.53,.024,.056),TRIM)
	b.box(Vector3(0.,2.008,-1.25),Vector3(2.6,.026,.057),EDGE)
	# Motor selector. Only the dial colour and route number change.
	_panel(Vector3(.953 if _dawn else -.953,1.59,-.908))

func _panel(p:Vector3)->void:
	var b:=_cage
	b.push(p)
	b.box(Vector3.ZERO,Vector3(.281,.837,.156),DARK,0,.018)
	b.box(Z*.082,Vector3(.253,.801,.026),EDGE,0,.007)
	b.box(Z*.099,Vector3(.243,.77,.014),BLUE)
	b.box(Y*.227+Z*.105,Vector3(.216,.238,.017),DARK)
	var ink:="9eddd7" if _dawn else AMBER
	for i in range(5):
		b.box(Vector3(0.,.251+.012*i*(1. if _dawn else -1.),.116),Vector3(.086-.017*i,.012,.006),ink,LIT)
	b.box(Vector3(0.,.24,.118),Vector3(.015,.079,.01),ink,LIT)
	for i in range(3):
		for s in [-1.,1.]:
			var c:=Vector3(.054*s,.042-.095*i,.108)
			b.tube(c,c+Z*.013,.035,DARK,10)
			b.tube(c+Z*.014,c+Z*.018,.024,AMBER if i==1 and s<0 else EDGE,12,LIT if i==1 and s<0 else STEEL)
	for j in range(5):
		b.box(Vector3(0.,-.31+.014*j,.113),Vector3(.154,.009,.012),DARK)
	b.pop()

func _rail()->void:
	var b:=_cage
	b.push(Vector3(0,RAIL,DEPTH))
	b.box(Y*-.052,Vector3(2.619,.091,.081),"243241",0,.009)
	b.box(Y*-.019,Vector3(2.636,.038,.095),"8a9da6",STEEL,.006)
	b.box(Vector3(0.,-.048,.041),Vector3(2.581,.009,.005),DARK)
	b.box(Vector3(0.,-.052,.044),Vector3(2.581,.002,.002),EDGE,STEEL)
	b.box(Vector3(0.,-.07,.041),Vector3(2.565,.014,.003),TRIM)
	for i in range(-13,14):
		var p:=Vector3(.092*i,-.069,.044)
		b.orient(p,Basis(Z,-.399))
		b.box(Vector3.ZERO,Vector3(.029,.014,.002),IVORY)
		b.pop()
	for i in range(-5,6):
		var p:=Vector3(i*.223+.024,-.018,.048)
		b.tube(p,p+Z*.002,.0061,DARK,8)
		b.tube(p,p+Z*.0025,.0048,EDGE,6,STEEL)
		b.box(p+Z*.003,Vector3(.006,.0013,.001),DARK)
	for s in [-1.,1.]:
		for i in 2:
			var x:float=(.968+.208*i)*s
			b.box(Vector3(x,-.562,0.),Vector3(.057,1.093,.065),BLUE,0,.004)
			b.box(Vector3(x,-.041,0.),Vector3(.086,.105,.112),TRIM,0,.006)
	for j in 2:
		b.box(Vector3(0.,-.627-.319*j,0.),Vector3(2.58,.062,.071),BLUE)
	b.pop()

func _floors()->void:
	var b:=_cage
	for i in range(10):
		b.push(Vector3(0.,4.16*i,-1.835))
		b.box(Vector3.ZERO,Vector3(5.91,.262,.23),DARK)
		b.box(Y*.129,Vector3(5.91,.069,.31),BLUE)
		b.box(Y*-.121,Vector3(5.91,.043,.27),EDGE)
		for k in [-1.,1.]:
			b.box(Vector3(.91*k,-.14,.082),Vector3(1.24,.065,.106),"ffd695",LIT)
			b.beam(Vector3(k*.94,.124,.0),Vector3(k*2.41,1.643,.0),.159,.113,BLUE)
			for j in range(5):b.box(Vector3(k*(.115+.057*j),.022,.129),Vector3(.021,.114,.013),TRIM)
		b.pop()

func glasses()->Visor:
	var g:=Visor.new()
	add_child(g)
	g.build()
	return g

func touch(knuckle:Vector3)->void:
	_metal.set_shader_parameter("contact",knuckle)

func seek(t:float,u:float)->void:
	# A short ease at either sill, then a constant cable speed.
	var coast:=.0 if _quiet else .045
	var ride:=u-.5*coast
	if u<coast:ride=.5*u*u/coast
	if u>1.-coast:ride=1.-coast-.5*(1.-u)*(1.-u)/coast
	ride/=1.-coast
	var h:=6.8+18.53*(ride if _dawn else 1.-ride)
	_port.seek(t,h)
	_hoist.position.y=-h
	if _rain:_rain.position.y=-fposmod(t*5.2,8.)
	var rise:=fposmod(-h+.61,4.16)-.61
	if _quiet:rise=1.43
	_beam.position.y=rise
	var pulse:=1.-smoothstep(.31,1.81,absf(rise-1.414))
	_beam.light_energy=(1.79*pulse)*(.75 if _dawn else 1.)
	_rim.light_energy=2.91-.932*pulse
