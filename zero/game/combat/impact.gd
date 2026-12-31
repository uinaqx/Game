## World-space feedback. Stage supplies survey and shot metadata when available.
## Bind each rig once, queue simulation events, then mark and tick after posing.
## Explicit time also permits frame-accurate review or a hard cinematic seek.
extends Node3D
signal casing(at:Vector3,strength:float)
signal surface_struck(surface:String,at:Vector3)

const Sight=preload("res://cast/op_sight.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const Space=preload("res://combat/sim_space.gd")
const Deflection=preload("res://combat/impact_deflect.gd")
const Batch=preload("res://combat/impact_batch.gd")
const Marks=preload("res://combat/impact_marks.gd")
const Surface=preload("res://combat/impact_surface.gd")
const Scars=preload("res://combat/impact_scars.gd")
const Cases=preload("res://combat/impact_cases.gd")
const FX_SHADER=preload("res://combat/impact.gdshader")
var _mask:Texture2D
# Reserve two of the original draw slots for instanced brass and marks.
const LIMITS:=[8,16,22]
const ORDER:={
	"shot":2,"skip":2,"wet":2,"steel":1,"concrete":1,"glass":1,"soft":1,
	"metal":1,"hit":1,"head":2,"guard":2,"parry":4,"deflect":4,"break":3,
	"dodge":1,"perfect":3,"heal":2,"strike":0,"heavy":1,"special":2,"finisher":3
}
const CONTACTS:=["metal","steel","glass","concrete","skip","wet","soft"]
const BODY:=["hit","metal","head","parry","deflect","break","guard"]
const PARTNER_TINT:=Color("70b2ae")
# Jet length, breadth, shutter trace length and side vent strength.
const GAS:={
	"sniper":Vector4(1.49,1.07,46.,1.68),
	"shotgun":Vector4(1.16,1.58,7.6,.0),
	"smg":Vector4(.69,.76,6.8,.52),
	"lmg":Vector4(1.17,1.1,18.,1.26)
}
const PORT:={
	"pistol":Vector3(.018,.063,-.038),"rifle":Vector3(.029,.067,-.083),
	"sniper":Vector3(.033,.069,-.065),"shotgun":Vector3(.035,.069,-.09),
	"smg":Vector3(.033,.069,-.061),"lmg":Vector3(.041,.063,-.044)
}

class Burst extends MeshInstance3D:
	var mat:ShaderMaterial
	var age:float
	var life:float
	var rank:int
	var key:String
	var rig:Node3D
	var quiet:=false
	var landing:Dictionary={}
	var arrival:=.0

class Flash extends OmniLight3D:
	var age:=1.
	var gain:=0.
	var duration:=.066

static var _templates:Dictionary={}
static var _buckshot:ArrayMesh
var _extractions:Array[Dictionary]=[]
var _active:Array[Burst]=[]
var _pool:Array[Burst]=[]
var _lights:Array[Flash]=[]
var _events:Array=[]
var _landings:Array=[]
var _intercepts:=false
var _survey:Space
var _actors:Dictionary={}
var _guide:Marks
var _cases:Cases
var _scars:Scars
var _world:=Surface.new()
var _hero:Dictionary={}
var _foes:Array=[]
var _quality:=1
var _reduced:=false
var _serial:=0

func _material(world:bool)->ShaderMaterial:
	if not _mask:_mask=load("res://combat/impact_mask.png")
	var mat:=ShaderMaterial.new()
	mat.shader=FX_SHADER
	mat.set_shader_parameter("mask_atlas",_mask)
	mat.set_shader_parameter("world_geometry",world)
	mat.render_priority=4 if world else 3
	return mat

func setup(quality:int=1,reduced:bool=false)->void:
	_quality=clampi(quality,0,2)
	_reduced=reduced
	if _templates.is_empty():
		for key in ORDER:
			var batch:=Batch.new()
			var geometry:=batch.build(key)
			_templates[key]=[geometry,batch.span]
		_buckshot=Batch.new().build("buckshot")
	if not _guide:
		_guide=Marks.new()
		_guide.name="Warnings"
		_guide.setup(_material(true))
		add_child(_guide)
		_cases=Cases.new()
		_cases.name="Brass"
		_cases.contact.connect(casing.emit)
		add_child(_cases)
		_scars=Scars.new()
		_scars.name="Perforations"
		add_child(_scars)
	_world.quality(_quality)
	_cases.setup(0 if _reduced else _quality)
	_scars.setup(_mask,_quality)
	while _active.size()>LIMITS[_quality]:_retire(_pick(5))
	for pulse in _active:_mode(pulse)
	# No shadow maps or per-shot allocations. The low and reduced profiles
	# rely entirely on the texture core, independent of scene lighting.
	while _lights.size()<_quality and not _reduced:
		var lamp:=Flash.new()
		lamp.shadow_enabled=false
		lamp.light_specular=.72
		lamp.light_bake_mode=Light3D.BAKE_DISABLED
		lamp.light_cull_mask=3
		lamp.omni_attenuation=1.25
		lamp.visible=false
		add_child(lamp)
		_lights.append(lamp)
	for i in _lights.size():
		if i>=_quality or _reduced:_lights[i].visible=false

func bind_survey(survey:Space)->void:
	_survey=survey

func survey(layout:Dictionary,scene:Node3D=null)->void:
	_world.load_map(layout,scene,_quality)

func _mode(pulse:Burst)->void:
	pulse.mat.set_shader_parameter("quality",0 if _reduced else _quality)
	pulse.mat.set_shader_parameter("reduced",_reduced)

func bind_actor(uid:int,actor:Node3D)->void:
	if not actor:_actors.erase(uid)
	else:_actors[uid]=actor

func mark(player:Dictionary,foes:Array)->void:
	_hero=player
	_foes=foes

func fx(kind:String,a:Vector3,b:Vector3,tint:Color=Color.WHITE)->void:
	if not ORDER.has(kind) or not a.is_finite() or not b.is_finite():return
	if _events.size()<64:
		_events.append([kind,a,b,tint,{"partner":true} if kind=="shot" and tint==PARTNER_TINT else {}])
		if kind in ["parry","deflect"]:_intercepts=true

## Freeze only the current round before simulation advances again. The
## shooter's hand, animation and burst index can change before tick().
func incoming(a:Vector3,b:Vector3,tint:Color,source:Dictionary)->void:
	if _events.size()>=64 or not a.is_finite() or not b.is_finite():return
	var weapon:String=source.hand
	if source.kind=="marksman":weapon="sniper"
	elif source.kind=="gunner":weapon="lmg"
	var report:={"shooter":source.uid,"weapon":weapon,"trace":source.get("trace",true)}
	if weapon=="shotgun" and source.has("pellets"):report.pellets=source.pellets
	_events.append(["shot",a,b,tint,report])

## Called once per player round, immediately after its legacy fx signals.
## Annotate only that round. Several rounds can be queued before one redraw.
func shot(report:Dictionary)->void:
	var at:Vector3=report.get("origin",Vector3.INF)
	for i in range(_events.size()-1,-1,-1):
		var event:Array=_events[i]
		if event[0]!="shot":continue
		if event[1]!=at:return
		if not event[4].is_empty() and not (event[4].size()==1 and event[4].get("partner",false) and report.get("partner",false)):return
		event[4]=report
		for j in range(i+1,_events.size()):
			var impact:Array=_events[j]
			if impact[0] in ["hit","metal","break"] and impact[1]==event[2]:
				impact[4]=report
		return

func _pick(rank:int)->int:
	var oldest:=-1.
	var pick:=-1
	for i in _active.size():
		var p:=_active[i]
		# Recycle old smoke before a new shot or an active counter.
		var priority:=0 if p.key=="shot" and p.age>.15 else p.rank
		var t:=p.age/p.life
		if p.key in ["skip","wet"] and p.age>.25:priority=0
		if priority<rank or (priority==rank and t>oldest):
			oldest=t
			pick=i
			rank=priority
	return pick

func _retire(i:int)->void:
	var p:=_active[i]
	_active.remove_at(i)
	p.visible=false
	p.rig=null
	if not p.landing.is_empty():p.landing={}
	_pool.append(p)

func _new_burst()->Burst:
	var pulse:=Burst.new()
	pulse.visible=false
	pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.mat=_material(false)
	pulse.material_override=pulse.mat
	add_child(pulse)
	return pulse

## Allocate while the curtain is up. Do not fire the live gun, issue
## requests to the mixer, or drain an already active burst on a retry.
func reserve()->void:
	while _pool.size()+_active.size()<LIMITS[_quality]:
		_pool.append(_new_burst())
	while _cases._reserve.size()+_cases._cases.size()<Cases.LIMITS[_cases._level]:
		_cases._reserve.append(Cases.Casing.new())

func _acquire(key:String)->Burst:
	var rank:int=ORDER[key]
	if _active.size()>=LIMITS[_quality]:
		var i:=_pick(rank)
		if i<0:return null
		_retire(i)
	var pulse:Burst=_new_burst() if _pool.is_empty() else _pool.pop_back()
	var pair:Array=_templates[key]
	pulse.quiet=false
	pulse.mat.set_shader_parameter("quiet",false)
	pulse.mat.set_shader_parameter("incoming",false)
	pulse.mat.set_shader_parameter("traced",true)
	pulse.mat.set_shader_parameter("gas",Vector4(1.,1.,10.9,1.))
	pulse.key=key
	pulse.age=0.
	pulse.life=pair[1]
	if _quality==0 or _reduced:pulse.life=minf(.56,pulse.life)
	pulse.rank=rank
	pulse.mesh=pair[0]
	pulse.custom_aabb=pulse.mesh.custom_aabb
	_mode(pulse)
	pulse.visible=true
	_active.append(pulse)
	return pulse

func _nearest(a:Vector3,player:bool)->Node3D:
	if player:return _actors.get(0) if is_instance_valid(_actors.get(0)) else null
	var best:=2.6
	var rig:Node3D
	for foe in _foes:
		var candidate=_actors.get(foe.uid)
		if not is_instance_valid(candidate):continue
		var origin:Vector3=foe.pos
		var d:=a.distance_squared_to(origin+Vector3.UP*1.17)
		if d<best:
			rig=candidate
			best=d
	return rig

func _shine(at:Vector3,hue:Color,gain:float,duration:float,reach:float,priority:bool=false)->void:
	if _quality==0 or _reduced:return
	var best:Flash=_lights[0]
	for i in _quality:
		var lamp:=_lights[i]
		if not lamp.visible:
			best=lamp
			break
		if lamp.light_energy<best.light_energy:best=lamp
	if not priority and best.visible and best.light_energy>gain and best.age<.031:return
	best.position=at
	best.light_color=hue
	best.light_energy=gain
	best.omni_range=reach
	best.gain=gain
	best.duration=duration
	best.age=.0
	best.visible=true

static func _axis(n:Vector3)->Basis:
	if n.is_zero_approx():return Basis.IDENTITY
	var up:=Vector3.UP if absf(n.y)<.99 else Vector3.FORWARD
	var right:=up.cross(n).normalized()
	return Basis(right,n.cross(right),n)

static func _weapon(rig:Node3D)->Transform3D:
	if rig and "bones" in rig and rig.bones.has("weapon"):
		return rig.global_transform*rig.bones.weapon
	return Transform3D.IDENTITY

func _round_actor(at:Vector3,report:Dictionary)->Node3D:
	if not report.has("shooter"):return _nearest(at,false)
	var rig=_actors.get(report.shooter)
	return rig if is_instance_valid(rig) else null

func _same_side(a:Vector3,mouth:Vector3)->bool:
	if not mouth.is_finite() or mouth.distance_squared_to(a)>=1.85:return false
	return not _survey or a.is_equal_approx(mouth) or _survey.cast(a,mouth).zone=="miss"

func _fire(pulse:Burst,a:Vector3,b:Vector3,player:bool,report:Dictionary)->void:
	pulse.quiet=report.get("suppressed",false)
	if pulse.quiet:pulse.mat.set_shader_parameter("quiet",true)
	if _world.has_openings():
		var opening:=_world.aperture(b,a,report)
		if not opening.is_empty():b=opening.point
	var rig:Node3D
	var airborne:bool=report.get("airborne",false)
	var hostile:=report.has("shooter")
	if hostile:
		rig=_round_actor(a,report)
		pulse.mat.set_shader_parameter("incoming",true)
		pulse.mat.set_shader_parameter("traced",report.trace)
	elif airborne:rig=null
	elif report.get("partner",false):
		if is_instance_valid(_actors.get(-17)):rig=_actors[-17]
	else:rig=_nearest(a,player)
	var hand:String=report.get("weapon",rig.loadout if rig and "loadout" in rig else "rifle")
	var pistol:=hand=="pistol"
	var gun:=_weapon(rig)
	var has_gun:=gun!=Transform3D.IDENTITY
	var axis:=gun.basis.orthonormalized() if has_gun else _axis(b.direction_to(a))
	if rig and rig.has_method("point") and not report.get("obstructed",false):
		var anchor:Vector3=rig.point("muzzle")
		if pulse.quiet:anchor-=axis.z*Sight.PISTOL_CAN
		if anchor.is_finite() and anchor.distance_squared_to(a)<1.85 and (not hostile or _same_side(a,anchor)):
			# Keep the gas moving forward when a target is inside the barrel.
			if (b-anchor).dot(b-a)>=.0:
				a=anchor
				pulse.rig=rig
	# The displayed socket can differ slightly from the physics pose on
	# the firing tick. A corner newly crossed by that offset still blocks
	# the effect. Never extend a tracer past its authoritative impact.
	if hostile and _survey and not report.get("intercepted",false):
		b=_survey.cast(a,b).point
	pulse.transform=Transform3D(axis,a)
	var ray:=axis.transposed()*(b-a)
	pulse.custom_aabb=AABB(Vector3.ONE*-1.2,Vector3.ONE*2.4).expand(ray).grow(.1)
	pulse.mat.set_shader_parameter("shift",ray)
	pulse.mat.set_shader_parameter("sidearm",pistol)
	pulse.mat.set_shader_parameter("socket",Vector3.ZERO)
	pulse.mat.set_shader_parameter("bore",Vector3.FORWARD)
	var gas:Vector4=GAS.get(hand,Vector4(1.,1.,10.9,1.))
	if GAS.has(hand):pulse.mat.set_shader_parameter("gas",gas)
	if hand=="shotgun" and report.has("pellets") and not report.get("obstructed",false):_spread(pulse,report.pellets)
	var reach:=2.55 if pistol else 3.25
	var gain:=(1.45 if pistol else 2.2)*(.86 if _world.interior else 1.)
	var power:=(gas.x+gas.y)*.5
	if not pulse.quiet:
		_shine(a-axis.z*.074+axis.x*.051+axis.y*.045,Color("ffae60"),gain*power,.066*power,reach*sqrt(power))
	if airborne:return
	var slot:Vector3=PORT.get(hand,PORT.rifle)
	var tip:=Sight.tip(hand) if PORT.has(hand) else Sight.RIFLE_TIP
	var port:Vector3=gun*slot if has_gun else pulse.transform*(slot-tip)
	var operated:bool=player or report.get("partner",false) and report.get("manual",false)
	var volume:=1. if operated else .0
	if not operated and _quality>0 and a.distance_squared_to(_hero.get("pos",Vector3.INF))<30.:
		volume=.43
	if operated and has_gun and hand in ["sniper","shotgun"] and not report.get("ability",false):
		# Manual actions extract on the return stroke. Sample the receiver
		# after posing again, even if pressure has recycled the muzzle burst.
		if _extractions.size()<Cases.LIMITS[0]:
			_extractions.append({"rig":rig,"hand":hand,"left":.4*Arsenal.GUNS[hand].pose,"seed":_serial})
	elif operated or (_quality>0 and not _reduced):_cases.eject(port,axis,pistol,volume,_serial,hand)

func _extract(dt:float)->void:
	for i in range(_extractions.size()-1,-1,-1):
		var job:=_extractions[i]
		job.left-=dt
		if job.left>.0:continue
		var rig=job.rig
		var ready:bool=is_instance_valid(rig) and (_actors.get(0)==rig or _actors.get(-17)==rig)
		if ready and "loadout" in rig:ready=rig.loadout==job.hand
		if ready and _actors.get(0)==rig:
			# A manual action under cover can wait for the shoulder to clear.
			ready=_hero.get("action","shoot")=="shoot" and _hero.get("hand",job.hand)==job.hand
			if ready and _hero.get("phase",1.)<.4:continue
		_extractions.remove_at(i)
		if not ready:continue
		var gun:=_weapon(rig)
		if gun!=Transform3D.IDENTITY:
			_cases.eject(gun*PORT[job.hand],gun.basis.orthonormalized(),false,1.,job.seed,job.hand)

func _spread(pulse:Burst,pellets:Array)->void:
	pulse.mesh=_buckshot
	var ends:=PackedVector4Array()
	ends.resize(Batch.EXTRA_PELLETS)
	var local:=pulse.transform.inverse()
	var bounds:=pulse.custom_aabb
	for i in range(1,mini(pellets.size(),Batch.EXTRA_PELLETS+1)):
		var pellet:Dictionary=pellets[i]
		var point:Vector3=pellet.point
		if not point.is_finite():continue
		# The first ray already owns the primary contact, sound and light.
		# Secondary rays carry a lighter material-specific reaction.
		if _survey and not pellet.has("origin"):
			var check:=_survey.cast(pulse.position,point)
			if check.zone!="miss" and point.distance_squared_to(check.point)>.0001:
				pellet=check
				point=check.point
		var from:Vector3=pellet.get("origin",pulse.position)
		var surface:=.0
		if pellet.get("plate",false) or pellet.get("armor",false) or pellet.get("material","") in ["shield","armor"]:surface=1.
		elif pellet.zone=="flesh" or pellet.get("material","")=="flesh":surface=4.
		elif pellet.zone!="miss":
			var hit:=_world.contact(point,from,pellet)
			if not hit.is_empty():
				point=hit.point
				match hit.key:
					"steel":surface=1.
					"concrete","skip":surface=2.
					"glass","wet":surface=3.
					"soft":surface=4.
				if hit.get("stain",false):
					_scars.place(hit,from.direction_to(point),_serial+i,_world,.57)
		var p:Vector3=local*point
		ends[i-1]=Vector4(p.x,p.y,p.z,surface)
		bounds=bounds.expand(p)
	pulse.custom_aabb=bounds.grow(.8)
	pulse.mat.set_shader_parameter("pellet_hits",ends)

func _follow(p:Burst)->void:
	if p.age>.077 or not is_instance_valid(p.rig):
		p.rig=null
		return
	var anchor:Vector3=p.rig.point("muzzle")
	var gun:=_weapon(p.rig)
	if p.quiet and gun!=Transform3D.IDENTITY:anchor-=gun.basis.z.normalized()*Sight.PISTOL_CAN
	if not anchor.is_finite() or p.position.distance_squared_to(anchor)>.25:
		p.rig=null
		return
	var local:=p.basis.transposed()
	p.mat.set_shader_parameter("socket",local*(anchor-p.position))
	if gun!=Transform3D.IDENTITY:p.mat.set_shader_parameter("bore",local*(-gun.basis.z.normalized()))

# The simulation publishes a shot before it resolves guard. Once the rig
# has been posed we can end the incoming tracer exactly on the knife.
func _match_intercepts()->void:
	var actor:Node3D=_actors.get(0) if is_instance_valid(_actors.get(0)) else null
	for i in _events.size():
		var event:Array=_events[i]
		if event[0] not in ["parry","deflect"]:continue
		var ballistic:bool=event[0]=="deflect"
		var estimate:Vector3=event[1]
		var source:Vector3=event[2]
		var incoming:Array=[]
		if ballistic and i>0:
			var prev:Array=_events[i-1]
			if prev[0]=="shot" and prev[3].g<.7 and not prev[4].get("partner",false) and prev[2].distance_squared_to(estimate)<2.56:
				incoming=prev
				source=incoming[1]
				var shooter:=_round_actor(source,incoming[4])
				if shooter and shooter.has_method("point"):
					var socket:Vector3=shooter.point("muzzle")
					if _same_side(source,socket):source=socket
		var opponent:=_nearest(source,false) if not ballistic else null
		var frame:=Deflection.intercept(estimate,source,actor,opponent,ballistic)
		var report:Dictionary=event[4]
		report.frame=frame
		event[1]=frame.origin
		if ballistic:
			if not incoming.is_empty():
				incoming[2]=frame.origin
				incoming[4].intercepted=true
			report.path=Deflection.reflect(frame,source,actor,_survey,_world)

func _intercept(pulse:Burst,report:Dictionary)->void:
	var frame:Transform3D=report.frame
	pulse.transform=frame
	var mat:=pulse.mat
	mat.set_shader_parameter("sidearm",false)
	if report.has("path"):
		var path:Dictionary=report.path
		var dst:=frame.inverse()*Vector3(path.point)
		var src:=frame.inverse()*Vector3(path.incoming)
		mat.set_shader_parameter("shift",dst)
		mat.set_shader_parameter("socket",src)
		mat.set_shader_parameter("flight_time",path.duration)
		pulse.custom_aabb=pulse.custom_aabb.expand(dst).expand(src).grow(.17)
		pulse.landing=path.landing
		pulse.arrival=path.duration
	else:mat.set_shader_parameter("shift",Vector3.ZERO)
	var flash:=frame.origin-frame.basis.z*.12
	_shine(flash,Color("d3e4ff"),1.59,.113,1.93,true)

func _emit(key:String,a:Vector3,b:Vector3,tint:Color,report:Dictionary)->void:
	var player:=tint.g>.7
	# The aggregate result may include a secondary plate breaking elsewhere.
	if key in ["hit","metal"] and report.has("pellets") and not report.pellets.is_empty():
		report=report.pellets[0]
	if key in ["strike","heavy","special","finisher"]:
		var rig:=_nearest(a,player)
		if rig and rig.has_method("point"):return
	var hit:={}
	# A hinged range target owns its own attached marks, even at head height.
	var plate:bool=key=="metal" and report.get("plate",false)
	if plate:key="steel"
	elif key=="metal" and report.get("broken",false):return
	elif key in ["hit","metal"] and report.get("zone","")=="head":key="head"
	if key=="break":b=report.get("origin",b)
	if key in CONTACTS and not plate:
		hit=report.hit if report.has("hit") else _world.contact(a,b,report)
		if not hit.is_empty():
			if hit.key=="void":return
			a=hit.point
			if key=="metal":key=hit.key
			else:hit.key=key
		# Reuse the same material determination as the chipped surface.
		# Armour, flesh and the range plates are resolved by the shot itself.
		if report.get("target",0)<0 and report.get("offset",.0)<.205:surface_struck.emit(key,a)
	_serial=(_serial+1)%233
	if hit.get("stain",false):_scars.place(hit,b.direction_to(a),_serial,_world)
	var offset:float=report.get("offset",.0)
	if offset>.0 and offset>=float(_templates[key][1]):return
	var pulse:=_acquire(key)
	if not pulse:return
	pulse.age=offset
	pulse.mat.set_shader_parameter("clock",offset)
	pulse.mat.set_shader_parameter("variation",_serial*2.399963)
	pulse.mat.set_shader_parameter("accent",Vector3(tint.r,tint.g,tint.b))
	pulse.mat.set_shader_parameter("deflect",Vector3.ZERO)
	pulse.mat.set_shader_parameter("on_actor",key in BODY)
	pulse.mat.set_shader_parameter("intercepted",key in ["parry","deflect"] or report.get("intercepted",false))
	if key in ["parry","deflect"]:
		_intercept(pulse,report)
		return
	if key=="shot":
		_fire(pulse,a,b,player,report)
		return
	var dir:=a.direction_to(b)
	var axis:=_axis(-dir)
	if key in BODY or key in CONTACTS:
		var n:Vector3=hit.get("normal",report.get("normal",dir))
		if not n.is_finite() or n.length_squared()<.1:n=dir
		axis=_axis(n.normalized())
		var glance:=axis.transposed()*(-dir.slide(axis.z))
		pulse.mat.set_shader_parameter("deflect",glance)
	pulse.transform=Transform3D(axis,a)
	pulse.mat.set_shader_parameter("sidearm",false)
	pulse.mat.set_shader_parameter("shift",axis.transposed()*(b-a))
	if offset>.04:return
	match key:
		"metal","steel","guard":_shine(a+axis.z*.13,Color("ffb275"),1.1,.055,1.6)
		"skip","wet":_shine(a+Vector3.UP*.12,Color("ffba6b"),.52,.061,1.31)
		"break":_shine(a,Color("ffca80"),1.16,.096,2.3)

func tick(dt:float)->void:
	if not _guide:setup()
	dt=maxf(dt,.0)
	if dt>.0:
		_cases.tick(dt,_world)
		if not _extractions.is_empty():_extract(dt)
		for i in range(_active.size()-1,-1,-1):
			var p:=_active[i]
			p.age+=dt
			if not p.landing.is_empty() and p.age>=p.arrival:
				_landings.append([p.landing,p.position,p.age-p.arrival])
				p.landing={}
			if p.age>=p.life:_retire(i)
			else:
				if p.rig:_follow(p)
				p.mat.set_shader_parameter("clock",p.age)
		for lamp in _lights:
			if not lamp.visible:continue
			lamp.age+=dt
			if lamp.age>=lamp.duration:lamp.visible=false
			else:lamp.light_energy=lamp.gain*pow(1.-lamp.age/lamp.duration,2.14)
	# Resolve secondary impacts outside the traversal. An occupied pool
	# may evict any lower-priority burst when debris enters the queue.
	for event in _landings:
		var hit:Dictionary=event[0]
		_emit(hit.key,hit.point,event[1],Color("d4e9ff"),{"hit":hit,"target":-1,"offset":event[2]})
	_landings.clear()
	if _intercepts:_match_intercepts()
	_intercepts=false
	for ev in _events:_emit(ev[0],ev[1],ev[2],ev[3],ev[4])
	_events.clear()
	_scars.shade(_cases,_actors if not _hero.is_empty() else {},_quality,_world.operation)
	var cam:=field_camera
	if cam==null and is_inside_tree():cam=get_viewport().get_camera_3d()
	_guide.refresh(dt,cam,_hero,_foes,_actors,_quality,_reduced)

var field_camera:Camera3D

func clear()->void:
	while not _active.is_empty():_retire(_active.size()-1)
	for lamp in _lights:lamp.visible=false
	_serial=0
	_hero={}
	_foes=[]
	_events.clear()
	_landings.clear()
	_extractions.clear()
	_intercepts=false
	_actors.clear()
	if _guide:_guide.clear()
	if _cases:_cases.clear()
	if _scars:_scars.clear()
