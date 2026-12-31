## The observation aircraft and its screen-space tracking sight have
## independent drives. Only convoy telemetry moves the aircraft. At every
## zoom the pier, reticle, rounds and vehicle brackets share the same lens.
extends RefCounted
const UP:=Vector3.UP
const ROOF:=3.12
const STANDOFF:=86.
const MARGIN:=Vector2(.048,.084)
var sight:=Vector2.INF
var altitude:=STANDOFF
var bank:=.0
var portrait:=1.
var _size:=Vector2.ZERO
var _last_zoom:=.0
# Pan is measured as a fraction of the image. The aircraft keeps its
# own path, even with the pointer held against a stop at full zoom.
const TRAVEL:=Vector2(.145,.12)
var pan:=Vector2.ZERO
var _neutral:=Basis.IDENTITY

func _orient(g)->void:
	var scale:=tan(deg_to_rad(g.cam.fov)*.5)*2.
	var axis:=Vector3(pan.x*scale*g.box.x/g.box.y,-pan.y*scale,-1.)
	g.cam.basis=_neutral*Basis.looking_at(axis,UP)

func slew(g,dt:float)->void:
	# Preserve the ground point under the reticle as the mount catches
	# up. Only the optics move, never a round already in flight.
	var desired:=Vector2.ZERO
	if not g._auto and sight.is_finite():
		var travel:Vector2=(sight/g.box-Vector2(.5,.5))*2.55
		desired=travel.clamp(-Vector2.ONE,Vector2.ONE)*TRAVEL
		if g.reduced:desired*=.56
	pan=pan.lerp(desired,1.-exp(-dt*10.))
	_orient(g)
	sight=image(g)
	if not g._auto:aim(g,Vector2.ZERO)

func track(g)->void:
	var cam:Camera3D=g.cam
	var view:Vector2=cam.get_viewport().get_visible_rect().size.max(Vector2.ONE)
	portrait=clampf(view.y/view.x,1.,3.)
	var lead:float=smoothstep(.0,2.6,g.t) if g.scanned and g.stage==0 else float(g.scanned)
	# On the approach both vans fit in the frame, including the preceding
	# call. Once identified, lead the road independently of the operator.
	var d:float=g.progress
	var loose:=1.-smoothstep(.0,.82,g.zoom)
	var ahead:=lerpf(-2.05,8.5,lead)*(.32+.68*loose)
	var target:Vector3=g.point(g.lane(d+ahead))
	target.y=lerpf(ROOF,g.PLANE,lead)
	# As the last gun goes silent, drift over the gangway. The tower and
	# waiting transport stay visible until the operator puts the feed down.
	if g.progress>331. and g.attackers[-1].hp<=.0:
		var settle:=smoothstep(331.,353.,g.progress)*smoothstep(.0,1.89,g.clock-g.attackers[-1].destroyed)
		target+=Vector3(-11.7,.0,-5.6)*settle*(.34+.66*loose)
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
	var support:float=lerpf(28.,47.,lead)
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

func height(g)->float:
	return g.PLANE if g.scanned else ROOF

func image(g)->Vector2:
	return g.cam.unproject_position(g.point(g.cursor,height(g)))

func aim(g,delta:Vector2)->void:
	# Screen-space deltas remain pixel-accurate while the aircraft moves.
	# Changing optics preserves the selected ground point while it is visible.
	# The aiming ray cannot meet the horizon at the allowed focal lengths.
	if not sight.is_finite() or not is_equal_approx(g.zoom,_last_zoom) or not _size.is_equal_approx(g.box):
		sight=image(g)
		_last_zoom=g.zoom
		_size=g.box
	sight=(sight+delta).clamp(MARGIN*_size,(Vector2.ONE-MARGIN)*_size)
	var origin:Vector3=g.cam.project_ray_origin(sight)
	var ray:Vector3=g.cam.project_ray_normal(sight)
	var at:=origin+ray*((height(g)-origin.y)/minf(-.001,ray.y))
	g.cursor=Vector2(at.x,at.z)
