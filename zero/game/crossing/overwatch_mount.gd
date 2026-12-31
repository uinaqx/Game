## Camera-adjacent aircraft cannon. The yoke follows the airframe, the
## barrel follows the sight. Scale both with the focal length so switching
## optics never puts the breech in front of the convoy.
extends Node3D
const K=preload("res://front/motor_fabric.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const TIP:=1.35
const INK:="101719"
const STEEL:="3c4645"
const LIP:="869084"
const TOW:="ad7742"
const DARK:="20282b"
const GREEN:="689989"
var tube:MeshInstance3D
var saddle:MeshInstance3D
var flash:MeshInstance3D
var metal:ShaderMaterial
var _until:=-1.
var _emitter:StandardMaterial3D

func _mesh(body:Mesh,paint:Material)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=body
	part.material_override=paint
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

static func _yoke()->K.Sheet:
	var k:=K.new()
	# A cropped section of aircraft skin and the shock-absorbing cradle.
	k.box(Vector3(-.81,-.32,.08),Vector3(1.59,.7,.67),DARK,K.F.STEEL,.092)
	k.box(Vector3(-.2,-.11,.02),Vector3(.61,.425,.62),STEEL,K.F.ENAMEL,.055)
	k.box(Vector3(-.151,.103,.03),Vector3(.505,.069,.36),INK,K.F.RUBBER,.026)
	for i in 7:k.box(Vector3(-.334+.054*i,.14,.03),Vector3(.021,.025,.297),STEEL)
	for side:float in K.SIDES:
		var pin:=Vector3(side*.233,-.103,-.03)
		k.tube(pin-X*.083,pin+X*.072,.217,DARK,16)
		k.tube(pin-X*.101,pin+X*.091,.171,LIP,16)
		k.tube(pin-X*.105,pin+X*.101,.124,INK,12)
		k.tube(pin-X*.111,pin+X*.11,.091,STEEL,6)
	k.beam(Vector3(-.4,.045,.257),Vector3(.28,-.182,.257),.061,.058,TOW)
	for i in 6:
		var x:=-.351+i*.088
		k.box(Vector3(x,.037-(x+.4)*.331,.288),Vector3(.026,.049,.025),DARK)
	# Braided hose and two crimp collars.
	for s:float in K.SIDES:
		var p:=Vector3(.261,-.236,.22+s*.064)
		for i in 11:
			var a:=(i+1.)/11.
			var q:=Vector3(.261+.16*sin(a*2.2),-.236-.11*a-.58*a*a,.22+s*.064+.16*a)
			k.tube(p,q,.031,INK,7,0,false)
			if i in [0,3,7]:k.tube(p,q,.037,LIP,7)
			p=q
	return k.background

static func _barrel()->K.Sheet:
	var k:=K.new()
	k.box(Vector3(.0,.012,-.294),Vector3(.324,.325,.593),DARK,K.F.STEEL,.053)
	# Rectangular lock, exposed chamber and sheet-metal ribs.
	k.box(Vector3(.0,.186,-.247),Vector3(.228,.093,.314),STEEL,K.F.STEEL,.027)
	k.box(Vector3(.0,.221,-.247),Vector3(.211,.051,.129),INK)
	k.box(Vector3(.0,.25,-.232),Vector3(.148,.018,.068),GREEN,K.F.LIT)
	for side:float in K.SIDES:
		k.box(Vector3(side*.163,.051,-.236),Vector3(.041,.098,.292),INK)
		for i in 4:
			k.tube(Vector3(.165*side,.098,-.159-i*.085),Vector3(.19*side,.098,-.159-i*.085),.021,LIP,6)
		k.box(Vector3(side*.145,-.096,-.474),Vector3(.068,.092,.308),LIP,K.F.STEEL,.027)
	for row in [[-.392,-.647,.185,STEEL],[-.61,-.78,.161,INK],[-.65,-1.22,.105,DARK],[-.7,-.88,.139,STEEL],[-1.17,-1.34,.125,INK]]:
		k.tube(Z*float(row[0]),Z*float(row[1]),row[2],row[3],16)
	for collar in [[.453,.042,.191,LIP],[.562,.061,.192,TOW],[.736,.027,.164,LIP],[.86,.046,.143,DARK],[1.043,.039,.116,STEEL],[1.172,.032,.129,LIP],[1.303,.043,.13,STEEL]]:
		k.tube(-Z*float(collar[0]),-Z*(float(collar[0])+float(collar[1])),collar[2],collar[3],16)
	for i in 10:
		k.orient(Vector3.ZERO,Basis(Z,i*TAU/10.))
		k.box(Y*.118-Z*.963,Vector3(.041,.033,.376),STEEL)
		k.box(Y*.122-Z*1.244,Vector3(.057,.013,.042),LIP)
		k.pop()
	return k.background

static func _fireball()->K.Sheet:
	var k:=K.new()
	# The emitter is additive. Warm feathers are folded around a white core.
	for i in 9:
		k.orient(Vector3.ZERO,Basis(Z,i*TAU/9.))
		var long:=.551+.201*sin(i*2.17)
		k.tri(-X*.103,-Z*long+Y*(.187+.134*cos(i*2.61)),X*.099,"ff7c29",255)
		k.tri(-Y*.063,-Z*(long*.67)+Y*.058,Y*.067,"ffedbb",255)
		k.pop()
	return k.background

static func sheets()->Array:
	return [_yoke(),_barrel(),_fireball()]

func setup(paint:ShaderMaterial,parts:Array)->void:
	name="AircraftCannon"
	metal=paint
	saddle=_mesh(parts[0].mesh(),paint)
	tube=_mesh(parts[1].mesh(),paint)
	_emitter=StandardMaterial3D.new()
	_emitter.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_emitter.vertex_color_use_as_albedo=true
	_emitter.cull_mode=BaseMaterial3D.CULL_DISABLED
	_emitter.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_emitter.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	flash=_mesh(parts[2].mesh(),_emitter)
	flash.visible=false

func muzzle()->Vector3:
	return tube.global_transform*(-Z*TIP)

func pose(g,aim:=Vector3.INF)->Vector3:
	var cam:Camera3D=g.cam
	var cell:=4.68*tan(deg_to_rad(cam.fov)*.5)
	var edge:Vector2=g.box*Vector2(.085,.847)
	var body:Vector3=cam.project_position(edge,4.68)
	if not aim.is_finite():aim=g.point(g.cursor,g.flight.height(g))
	var bore:=body.direction_to(aim)
	# A fixed physical pivot just below the left edge and the same world
	# space muzzle on the release tick and on screen.
	var spread:=minf(1.,g.box.aspect())
	var size:=cell*.51*spread
	var frame:=Basis.looking_at(bore,cam.global_basis.y)
	var f:=clampf((_until-g.clock)/.113,.0,1.)
	var stab:=.0 if g.reduced else .127*f*f
	var base:=Transform3D(frame.scaled(Vector3.ONE*size),body-bore*stab*size)
	saddle.global_transform=Transform3D(cam.global_basis.scaled(Vector3.ONE*size),body)
	tube.global_transform=base
	var end:=muzzle()
	flash.visible=f>.25
	if flash.visible:
		var pulse:=f*(.46 if g.reduced else 1.)
		flash.global_transform=Transform3D(frame.rotated(bore,float(g.bursts)*2.45).scaled(Vector3.ONE*size*(.56+.94*pulse)),end)
		_emitter.albedo_color=Color(1.,.89,.71,pulse)
	metal.set_shader_parameter("blink",f*(.1 if g.reduced else .35))
	return end

func fire(g,at:Vector3)->Vector3:
	_until=g.clock+.113
	return pose(g,at)
