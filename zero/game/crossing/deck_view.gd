## The cannon has a world-space pivot and never inherits wave-induced roll.
## All rendering is driven by the simulation, including recoil and ejected brass.
extends Node3D
const K=preload("res://crossing/patrol_kit.gd")
const GunMotion=preload("res://crossing/gun_motion.gd")
const DeckFX=preload("res://crossing/deck_fx.gd")
const HeavyKit=preload("res://crossing/heavy_kit.gd")
const REST:=.236
const Y=Vector3.UP
var _rack:MeshInstance3D
var _control:MeshInstance3D
var _steel:=ShaderMaterial.new()
var _hands:MeshInstance3D
var _tube:MeshInstance3D
var _barrel:MeshInstance3D
var _feed:MeshInstance3D
var _cases:Array[MeshInstance3D]=[]
var _launched:Array[float]=[]
var _eject:Array[Basis]=[]
var _fx:=DeckFX.new()
var _last_shot:=0
var _launch:=false
var _age:=1.
var _mouth:=Vector3.ZERO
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
	_last_shot=g.cannon.shots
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
	var motion:=GunMotion.new()
	_control=site._item(self,gun.mount_head(),Vector3.ZERO,true,_steel)
	_barrel=site._item(_control,gun.barrel(),Vector3.ZERO,true,_steel)
	_tube=site._item(_control,gun.rocket_tube(),Vector3.ZERO,true,_steel)
	_feed=site._item(_control,gun.feed(),Vector3.ZERO,false,_steel)
	_hands=site._item(_control,motion.grips(),Vector3.ZERO,false,_steel)
	var casing:=motion.brass()
	for i in 3:
		var shell:MeshInstance3D=site._item(self,casing,Vector3.ZERO,false,_steel)
		shell.visible=false
		_cases.append(shell)
		_launched.append(-1.)
		_eject.append(Basis.IDENTITY)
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

func _cycle(g,dt:float,live:bool)->void:
	var d=g.cannon
	_age+=dt
	if d.shots!=_last_shot:
		_last_shot=d.shots
		_launch=d.rocket
		_age=.0
		var rounds:int=_last_shot-d.fired_rockets
		if not _launch and not g.reduced and rounds%2:
			var index:=rounds%_cases.size()
			_launched[index]=_time
			_eject[index]=_control.global_basis
	var cycle:=1.-smoothstep(.004,.137 if _launch else .076,_age)
	var recoil:=cycle if live and not g.reduced else .0
	_barrel.position.z=.0 if _launch else .078*recoil
	_tube.position.z=.047*recoil if _launch else .0
	# The end of each stroke coincides with the pitch of the next link.
	var stroke:=smoothstep(.008,.081,_age) if not _launch and live else .0
	_feed.position=Vector3(.071*fmod(stroke,1.),.006*sin(stroke*PI),.0)
	_mouth=(_tube.global_transform*Vector3(.454,.0,-1.206) if _launch
		else _barrel.global_transform*Vector3(.0,.0,-1.662))
	var intensity:=1.-smoothstep(.0,.11 if _launch else .056,_age)
	_steel.set_shader_parameter(&"flash",Vector4(_mouth.x,_mouth.y,_mouth.z,intensity if live and not g.reduced else .0))
	for i in _cases.size():
		var shell:=_cases[i]
		var t:=_time-_launched[i]-.016
		shell.visible=live and not g.reduced and t>=.0 and t<.49
		if not shell.visible:continue
		var v:=Vector3(3.54+.29*i,2.16+.18*i,.67-.36*i)
		var offset:=Vector3(.213,.225,.105)+v*t
		shell.position=d.pivot+_eject[i]*offset-Y*6.6*t*t
		shell.basis=_eject[i]*Basis(Vector3(.81,.56,.17).normalized(),t*(27.+i*5.))

func tick(g,dt:float)->void:
	var d=g.cannon
	_time+=dt
	var live:bool=g.gunning()
	var pivot:Vector3=d.pivot if live else _ref._hull.transform*Vector3(.0,1.782,-2.237)
	_rack.position=pivot-Y*1.37
	_control.position=pivot
	_control.global_basis=Basis.looking_at(d.aim+Y*.016,Y) if live else _ref._hull.basis
	var kick:float=d._aim_kick*(.0 if g.reduced else 1.)
	_control.position+=_control.global_basis.z*kick*2.37
	_cycle(g,dt,live)
	# Pull back along the sight line so the grips read below the feed.
	var rest:Vector3=d.camera_origin-d.aim*(REST*(1.-g.zoom))
	var narrow:=1.-smoothstep(.55,1.24,_cam.get_viewport().get_visible_rect().size.aspect())
	if live:
		if not _was_live:
			_at=_cam.position
			_basis=_cam.basis.orthonormalized()
			_blend=.0 if g.course<648. else 1.
		_blend=minf(1.,_blend+dt*1.845)
		var t:=smoothstep(.0,1.,_blend)
		var eye:Vector3=rest+Y*kick
		_cam.position=_at.lerp(eye,t)
		_cam.basis=_basis.slerp(Basis.looking_at(d.aim,Y),t)
		_cam.fov=lerpf(_cam.fov,57.3+16.*narrow-g.zoom*21.6+kick*12.,t)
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
			tilt=.054*sin(_time*2.31+unit.id)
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
	_fx.draw(g,_cam,_contacts,_mouth,-_control.global_basis.z,_age,_launch,dt)
	_ref._water.set_shader_parameter(&"blast",_fx.reflection)
