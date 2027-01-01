## Flight follows the road. The operator slews the optic around the aircraft,
## with the same central ray shared by the crosshair, mount and projectile.
extends RefCounted
const UP:=Vector3.UP
const Port=preload("res://crossing/overwatch_port.gd")
var _plane:=1.66
const STANDOFF:=86.
const TRAVEL:=Vector2(.56,.35)
var sight:=Vector2.ZERO
var altitude:=STANDOFF
var bank:=.0
var portrait:=1.
var pan:=Vector2.ZERO
var _neutral:=Basis.IDENTITY

func _orient(g)->void:
	g.cam.basis=_neutral*Basis.looking_at(Vector3(pan.x,-pan.y,-1.),UP)

func track(g)->void:
	var cam:Camera3D=g.cam
	var view:Vector2=cam.get_viewport().get_visible_rect().size.max(Vector2.ONE)
	portrait=clampf(view.y/view.x,1.,3.)
	var d:float=g.progress
	var target:Vector3=g.point(g.lane(d+8.5))
	# As the last gun goes silent, drift over the gangway. The tower and
	# waiting transport stay visible until the operator puts the feed down.
	if g.progress>331. and g.attackers[-1].hp<=.0:
		var settle:=smoothstep(331.,353.,g.progress)*smoothstep(.0,1.89,g.clock-g.attackers[-1].destroyed)
		target+=Vector3(-11.7,.0,-5.6)*settle
	# The aircraft cuts the corners of the winding road and banks into
	# bends. A stabilised optic holds the convoy inside the safe aperture.
	var clock:float=g.clock
	var steady:bool=g.reduced
	var drift:=.0 if steady else sin(.189*clock)*8.6
	var boom:=88.+(.0 if steady else 4.2*cos(.143*clock))
	altitude=STANDOFF+(.0 if steady else sin(.293*clock)*2.2)
	var offset_x:float=10.+drift+.59*g.route(d-12.)-.49*g.route(d+6.)
	var aim:Vector3=target
	if not steady:
		aim+=Vector3(sin(clock*63.4),.0,cos(clock*69.1))*g._shook*.16
	bank=.0 if steady else .019*sin(.196*clock)+.0018*(g.route(d+14.)-g.route(d-14.))
	var eye:=target+Vector3(offset_x,altitude,boom)*portrait
	var support:=42.
	g.field=lerpf(82.,support,smoothstep(.0,1.,g.zoom))*portrait
	g.box=view
	var fov:=rad_to_deg(2.*atan(g.field*.5/eye.distance_to(target)))
	var far_plane:=maxf(440.,310.*portrait)
	if cam.projection!=Camera3D.PROJECTION_PERSPECTIVE:
		cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.set_perspective(fov,1.38,far_plane)
	cam.look_at_from_position(eye,aim,UP)
	if absf(bank)>.00001:cam.rotate_object_local(Vector3.BACK,bank)
	_neutral=cam.basis
	_orient(g)

func height(_g)->float:
	return _plane

func image(g)->Vector2:
	return g.box*.5

func aim(g,delta:Vector2)->void:
	sight=image(g)
	if not delta.is_zero_approx():
		var local:Vector3=_neutral.inverse()*g.cam.project_ray_normal(sight+delta)
		pan=(Vector2(local.x,-local.y)/maxf(.01,-local.z)).clamp(-TRAVEL,TRAVEL)
		_orient(g)
	var origin:Vector3=g.cam.global_position
	var ray:Vector3=-g.cam.global_basis.z
	_plane=g.PLANE
	var at:=origin+ray*((_plane-origin.y)/minf(-.001,ray.y))
	if Port.on_water(g,Vector2(at.x,at.z)):
		_plane=Port.WATERLINE+1.9
		at=origin+ray*((_plane-origin.y)/minf(-.001,ray.y))
	g.cursor=Vector2(at.x,at.z)
