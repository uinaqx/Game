## The cannon has a world-space pivot and never inherits wave-induced roll.
## All rendering is driven by the simulation, including recoil and ejected brass.
extends Node3D
const K=preload("res://crossing/patrol_kit.gd")
const GunMotion=preload("res://crossing/gun_motion.gd")
const DeckFX=preload("res://crossing/deck_fx.gd")
const HeavyKit=preload("res://crossing/heavy_kit.gd")
const REST:=.236
const CASE_LIFE:=.458
const CASE_COUNT:=6
const Y=Vector3.UP
var _rack:MeshInstance3D
var _control:MeshInstance3D
var _steel:=ShaderMaterial.new()
var _hands:MeshInstance3D
var _tube:MeshInstance3D
var _barrel:MeshInstance3D
var _feed:MeshInstance3D
var _extractor:MeshInstance3D
var _cases:Array[MeshInstance3D]=[]
var _launched:Array[float]=[]
var _eject:Array[Transform3D]=[]
var _fx:=DeckFX.new()
var _last_shot:=0
var _mouth:=Vector3.ZERO
var _barrel_lip:=Vector3.ZERO
var _tube_lip:=Vector3.ZERO
var _mg_pulse:=.0
var _rocket_pulse:=.0
var _cant:=.0
var _zoom_kick:=.0
var _camera_back:=.0
var _wreck:ArrayMesh
var _contacts:Array[MeshInstance3D]=[]
var _cam:Camera3D
var _ref:Node3D
var _kit:=K.new()
var _time:=.0
var _was_live:=false
var _blend:=.0
var _at:=Vector3.ZERO
var _basis:=Basis.IDENTITY
var _from:=Vector3.ZERO

func build(site,g)->void:
	_last_shot=g.cannon.shots-g.cannon.fired_rockets
	_ref=site
	_cam=site._cam
	var strip:=_kit.quay_strip()
	for j in range(26,54):
		for side:float in [-1.,1.]:
			site._place(strip,j*12.35,side*13.45,.0,.0,120.,null,false)
	for i in g.GAPS.size():
		var r:Array=g.GAPS[i]
		var edges:=Vector2(r[1]-r[2],r[1]+r[2])
		var widths:=Vector2(maxf(.6,10.84+edges.x),maxf(.6,10.84-edges.y))
		site._channel.mark(r[0],edges.x,edges.y,1.365)
		site._channel.cargo(r[0],K.CONTAINERS[i%K.CONTAINERS.size()],K.cargo_span(widths.x),K.cargo_span(widths.y))
		for s:float in [-1.,1.]:
			var edge:=edges[int(s>0.)]
			var wide:=widths[int(s>0.)]
			site._place(_kit.blocker(wide,s,i),r[0],edge+s*wide*.5,.0,.0,124.)
	for side:float in [-1.,1.]:
		var obstacle:=_kit.quay_strip()
		for i in 2:site._place(obstacle,314.+i*12.,side*13.45,.0,.0,130.,null,false)
	_rack=site._item(self,_kit.mount())
	_steel.shader=preload("res://crossing/deck_steel.gdshader")
	_steel.set_shader_parameter(&"quality",site._quality)
	_steel.set_shader_parameter(&"grit",preload("res://crossing/skiff_grain.png"))
	_steel.set_shader_parameter(&"print_tex",preload("res://world/stencil.png"))
	var gun:=HeavyKit.new()
	gun.quality=site._quality
	var motion:=GunMotion.new()
	_control=site._item(self,gun.mount_head(),Vector3.ZERO,true,_steel)
	_barrel=site._item(_control,gun.barrel(),Vector3.ZERO,true,_steel)
	_tube=site._item(_control,gun.rocket_tube(),Vector3.ZERO,true,_steel)
	_feed=site._item(_control,gun.feed(),Vector3.ZERO,false,_steel)
	_extractor=site._item(_control,gun.extractor(),Vector3.ZERO,false,_steel)
	_hands=site._item(_control,motion.grips(),Vector3.ZERO,false,_steel)
	var casing:=motion.brass()
	for i in CASE_COUNT:
		var shell:MeshInstance3D=site._item(self,casing,Vector3.ZERO,false,_steel)
		shell.visible=false
		_cases.append(shell)
		_launched.append(-1.)
		_eject.append(Transform3D.IDENTITY)
	add_child(_fx)
	_fx.build()
	_wreck=_kit.tank(true)
	var actors:=[_kit.rifleman(),_kit.launch(),_kit.tank()]
	var solid:=[_kit.outcrop("guard"),null,_kit.outcrop("tank")]
	for u in g.cannon.units:
		var inst:=site._item(self,actors[u.kind]) as MeshInstance3D
		inst.visible=false
		_contacts.append(inst)
		if u.kind!=1:
			var center:float=u.x+signf(u.x)*(.38 if u.kind==2 else .995)
			site._place(solid[u.kind],u.s,center,.0,.0,125.,null,false)
			site._channel.mark(u.s,center+3.1 if center<0. else -30.,center-3.1 if center>0. else 30.,3.82 if u.kind==2 else 1.96)
	site._channel.bind(site._water)

# Sample analytic springs on the shot clock (no camera noise integrator).
# A quick impulse followed by a smaller reverse stroke reads as weight on
# the mount. Separate envelopes survive switching weapons and pausing.
static func _stroke(age:float,peak:float,home:float,relax:float)->float:
	var punch:=smoothstep(.0,peak,age)*(1.-smoothstep(peak,home,age))
	var rebound:=smoothstep(home*.68,home,age)*(1.-smoothstep(home,relax,age))
	return punch-.19*rebound

func _recoil(g,live:bool,pivot:Vector3)->void:
	var d=g.cannon
	var active:bool=live and not g.reduced
	var rapid:float=d.mg_age
	var heavy:float=d.rocket_age
	var rounds:int=d.shots-d.fired_rockets
	var direction:=(1. if rounds%2 else -1.)*(.71+.29*sin(rounds*2.334+.729))
	var sign_rocket:=(-1. if d.fired_rockets%2 else 1.)*(.86+.14*cos(d.fired_rockets*2.651))
	_mg_pulse=_stroke(rapid+.011,.019,.068,.093) if active else .0
	_rocket_pulse=_stroke(heavy+.017,.033,.14,.268) if active else .0
	var shake:=1.-.49*float(g.zoom)
	var jolt:=_mg_pulse*(1.+.16*direction)
	var shock:=_rocket_pulse
	# The receiver moves on its buffer. Parent the optics, handles and
	# hands to the same moving frame so their joints do not separate.
	var axis:Basis=d.bore if live else _ref._hull.basis
	var lift:float=(.053*jolt+.082*shock)*(1.-.28*g.zoom)
	var sway:=.008*direction*jolt-.013*shock
	var roll:=.011*direction*jolt-.033*shock
	_control.global_basis=axis*Basis.from_euler(Vector3(lift,sway,roll))
	_control.position=pivot+axis*Vector3(.008*direction*jolt,-.024*jolt-.03*shock,.084*jolt+.128*shock)
	_barrel.position.z=.109*_mg_pulse
	_tube.position.z=.112*shock
	# Roll about the exact sight line and push back along it. No camera
	# pitch/yaw or off-axis displacement ever enters the aiming solution.
	var tremor:=.0
	if active:
		tremor=.0039*sin(98.*rapid)*exp(-29.*rapid)*direction*(1.-smoothstep(.061,.094,rapid))
		tremor+=.0076*sin(68.*heavy)*exp(-14.*heavy)*sign_rocket*(1.-smoothstep(.183,.268,heavy))
	_cant=shake*(.0105*jolt*direction+.024*shock*sign_rocket+tremor)
	_zoom_kick=shake*(.98*jolt+2.37*shock)
	_camera_back=shake*(.045*jolt+.14*shock)

func _cycle(g,live:bool)->void:
	var d=g.cannon
	var rounds:int=d.shots-d.fired_rockets
	if rounds!=_last_shot:
		if not g.reduced and live:
			# Keep a single transform for each spent case. It inherits the
			# moving deck, never the player's later changes of aim.
			for number in range(maxi(_last_shot+1,rounds-1),rounds+1):
				var index:=number%CASE_COUNT
				_launched[index]=_time-float(rounds-number)*d.MG_TIME
				_eject[index]=Transform3D(_control.basis,_control.transform*HeavyKit.CHUTE-d.pivot)
		_last_shot=rounds
	# The extractor opens first, followed by the belt advancing one link.
	var travel:=smoothstep(.005,.026,d.mg_age)*(1.-smoothstep(.035,.082,d.mg_age))
	var draw_back:=.0 if g.reduced or not live else travel
	var stroke:=smoothstep(.022,.087,d.mg_age) if live and not g.reduced else .0
	_extractor.position=Vector3(.008*draw_back,.012*draw_back,.119*draw_back)
	_feed.position=Vector3(HeavyKit.LINK_PITCH*fmod(stroke,1.),.016*sin(stroke*PI),-.009*draw_back)
	_barrel_lip=_barrel.global_transform*HeavyKit.BARREL_TIP
	_tube_lip=_tube.global_transform*HeavyKit.ROCKET_TIP
	var mg_light:=1.-smoothstep(.005,.069,d.mg_age)
	var rocket_light:=1.-smoothstep(.016,.155,d.rocket_age)
	_mouth=_tube_lip if rocket_light>mg_light else _barrel_lip
	var intensity:=maxf(mg_light,1.5*rocket_light) if live and not g.reduced else .0
	var source:=Vector4(_mouth.x,_mouth.y,_mouth.z,intensity)
	_steel.set_shader_parameter(&"flash",source)
	_steel.set_shader_parameter(&"launcher",Vector2(float(d.rocket),1.-d.cd/d.REARM))
	_ref._water.set_shader_parameter(&"muzzle",source)
	_ref._paint.set_shader_parameter(&"muzzle",source)
	_ref._finish.set_shader_parameter(&"muzzle",source)
	for i in CASE_COUNT:
		var shell:=_cases[i]
		if not live or g.reduced:_launched[i]=-1.
		var t:=_time-_launched[i]-.011
		shell.visible=t>=.0 and t<CASE_LIFE
		if not shell.visible:continue
		# Lift over the launch tube before falling clear of the clamp.
		var v:=Vector3(3.81+.33*(i%3),2.76+.21*(i%4),.43-.19*i)
		shell.position=d.pivot+_eject[i]*(v*t)-Y*6.6*t*t
		shell.basis=_eject[i].basis*Basis(Vector3(.81,.56,.17).normalized(),t*(27.+i*5.))

func tick(g,dt:float)->void:
	var d=g.cannon
	_time+=dt
	var live:bool=g.gunning()
	var pivot:Vector3=d.pivot if live else _ref._hull.transform*Vector3(.0,1.782,-2.237)
	_rack.position=pivot-Y*1.37
	_recoil(g,live,pivot)
	_cycle(g,live)
	# Pull back along the sight line so the grips read below the feed.
	var rest:Vector3=d.camera_origin-d.aim*(REST+.032*g.zoom)
	var narrow:=1.-smoothstep(.55,1.24,_cam.get_viewport().get_visible_rect().size.aspect())
	if live:
		if not _was_live:
			_at=_cam.position
			_basis=_cam.basis.orthonormalized()
			# A checkpoint already starts at the gun. Only blend from a
			# chase pose if we actually drove here with this camera.
			_blend=.0 if _time>dt and g.course<648. else 1.
		_blend=minf(1.,_blend+dt*1.845)
		var t:=smoothstep(.0,1.,_blend)
		var eye:Vector3=rest-d.aim*_camera_back
		_cam.position=_at.lerp(eye,t)
		var basis_now:=Basis.looking_at(d.aim,Y)*Basis(Vector3.BACK,_cant)
		_cam.basis=_basis.slerp(basis_now,t)
		_cam.fov=lerpf(_cam.fov,57.3+16.*narrow-g.zoom*21.6+_zoom_kick,t)
		_ref._sky.position=eye
	elif _was_live:
		_from=rest
		_basis=Basis.looking_at(d.aim,Y)
		_blend=.0
	if not live and g.course>1109. and not _from.is_zero_approx():
		_blend=minf(1.,_blend+dt*1.247)
		var t:=smoothstep(.0,1.,_blend)
		_cam.position=_from.lerp(_cam.position,t)
		_cam.basis=_basis.slerp(_cam.basis.orthonormalized(),t)
	_hands.visible=live and _blend>.91
	_was_live=live
	var escort:=Vector4.ZERO
	var nearest:=INF
	for unit in d.units:
		var actor:=_contacts[unit.id]
		actor.visible=unit.on and g.course>540. and unit.s>g.course-14. and (unit.dead<4. or unit.kind==2)
		if not actor.visible:continue
		var p:Vector3=unit.pos
		var tilt:=.0
		if unit.kind==1:
			tilt=DeckFX.roll(g.clock,unit.id)
			var dist:=p.distance_squared_to(_cam.position)
			if unit.hp>.0 and dist<nearest:
				nearest=dist
				escort=Vector4(p.x,p.z,cos(unit.rot),sin(unit.rot))
		if unit.hp<=0.:
			if unit.kind==0:
				tilt=-smoothstep(.0,.47,unit.dead)*1.524
				p.y+=smoothstep(.0,.47,unit.dead)*.162
			elif unit.kind==2:
				if actor.mesh!=_wreck:actor.mesh=_wreck
			elif unit.kind==1:
				tilt+=.913*smoothstep(.0,3.,unit.dead)
				p.y-=1.42*unit.dead
		actor.position=p
		actor.rotation=Vector3(0.,unit.rot,tilt)
		if unit.kind==0:
			actor.scale=Vector3.ONE*1.19
	_ref._water.set_shader_parameter(&"escort",escort)
	_fx.draw(g,_cam,_contacts,_barrel_lip,_tube_lip,-_control.global_basis.z,dt)
	_ref._water.set_shader_parameter(&"blast",_fx.reflection)
