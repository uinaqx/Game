## A stage owns one small acoustic scene. Time advances with the presentation
## clock, so going to the menu cannot leave out-of-scene reload timers running.
extends RefCounted
const Sim=preload("res://combat/engagement.gd")
const FAMILY:=[1,3,2,1,2,3,2,1,3,2]
const MATERIALS:={"skip":"glance","water":"splash","wet":"splash","concrete":"clay","steel":"rail",
	"metal":"rail","glass":"breakglass","soft":"softplate"}
var _send:Callable
var _listener:Dictionary
var _emitter:WeakRef
var _view:Camera3D
var _inside:=false
var _own:=false
var _seated:=false
var _cocked:=false
var _last_phase:=-1.
var _previous:=""
var _aim:=false
var _stroke:=""
var _next:=0
var _index:=0
var _case_index:=0
var _mail:Array[Array]=[]
var _time:=.0

func bind(sim:Sim,sparks,view:Camera3D,audio:Callable)->void:
	_listener=sim.player
	_emitter=weakref(sim)
	_send=audio
	_view=view
	_inside=sparks._world.interior
	sim.fx.connect(_fx)
	sim.shot.connect(_report)
	sim.cue.connect(_cue)
	sim.bolt_resume.connect(_resume_bolt)
	sparks.casing.connect(casing)
	sparks.surface_struck.connect(surface)

func _sound(key:String,gain:float=1.,speed:float=1.)->void:
	if _send.is_valid():_send.call(key,gain,speed)

func _later(delay:float,key:String,gain:float,speed:float)->void:
	if _mail.size()<24:_mail.append([_time+delay,key,gain,speed])

# A re-selected rifle resumes at its stored action phase. Sounds
# before the interruption must not play a second time.
func _resume_bolt(phase:float)->void:
	_stroke=_listener.hand if phase<(.635 if _listener.hand=="sniper" else .24) else ""
	_next=int(phase>=.209)

func _cue(key:String,gain:float,speed:float)->void:
	if key=="reload" or key in Sim.MAG_SIZE:return
	if _own and key in ["break","metal","hit"]:return
	_sound(key,gain,speed)

func _fx(key:String,a:Vector3,b:Vector3,tint:Color)->void:
	if key=="parry" or key=="deflect":
		# Play the original parry immediately. Its physical decay depends
		# on what struck the blade and which room contains the contact.
		_later(.018,"slug_turn" if key=="deflect" else "blade_bind",.97,.934 if _inside else 1.016)
		return
	if key!="shot":return
	_own=tint==Sim.ALLY
	if _own:return
	var ear:Vector3=_listener.pos+Vector3.UP*1.46
	var side:=_view.global_basis.x
	var offset:=side.dot(ear.direction_to(a))
	var bearing:="c" if absf(offset)<.24 else ("l" if offset<.0 else "r")
	var dist:=ear.distance_to(a)
	var gain:=clampf(1.18-dist*.026,.48,1.02)
	var speed:=.963 if _inside else 1.034
	var owner=_emitter.get_ref() if _emitter else null
	if owner and not owner.round_source.is_empty():
		var f:Dictionary=owner.round_source
		if owner.index in [21,22]:
			var model:String="sniper" if f.kind=="marksman" else "lmg" if f.kind=="gunner" else f.hand
			platoon_report(owner,model,true,a,int(f.uid+f.get("attacks",0)+f.get("volley",1)))
			gain*=.76
		match f.kind:
			"marksman":
				speed*=.78
				gain*=1.23
			"shotgun":
				speed*=.88
				gain*=1.18
			"smg":
				speed*=1.12
				gain*=.91
			"gunner":speed*=.89
		speed*=1.+.012*(int(f.get("volley",1))%3-1)
	_sound("inbound_"+bearing,gain,speed)
	# The audible whip follows the actual path, including near misses and
	# interception by cover. A direct hit already has its own hurt sound.
	var flyby:=Geometry3D.get_closest_point_to_segment(ear,a,b)-ear
	var gap:=flyby.length()
	if gap>.24 and gap<2.54 and a.distance_squared_to(b)>4.:
		_later(minf(dist/558.,.05),"passing_l" if flyby.dot(side)<0. else "passing_r",
				1.-gap*.231,1.06-gap*.044)

func _report(hit:Dictionary)->void:
	_own=false
	var handgun:bool=hit.weapon=="pistol"
	var index:int=FAMILY[_index%FAMILY.size()]
	_index+=1
	var strained:bool=not hit.ability and _listener.ammo<3
	var power:=.90 if hit.ability else 1.
	_stroke=""
	_next=0
	if hit.weapon in ["sniper","shotgun","smg","lmg"]:
		var name:String={"smg":"compact"+str(index),"lmg":"lightmg"+str(index)}.get(hit.weapon,hit.weapon)
		_sound(name,power,1.018 if strained else 1.)
		_sound("concourse" if _inside else "seawall",.78 if hit.weapon=="smg" else 1.,.883 if hit.weapon=="sniper" else 1.012)
		if not hit.ability and hit.weapon in ["sniper","shotgun"]:_stroke=hit.weapon
	elif hit.get("suppressed",false):
		_sound("muffled",.96,.979 if index%2 else 1.019)
		if not strained:_later(.046,"closebolt",.245,1.21)
	else:
		_sound(("sidearm" if handgun else "carbine")+str(index),power,1.026 if strained else 1.)
		_sound("concourse" if _inside else "seawall",power,.923 if handgun else 1.018)
	if strained:
		if _listener.ammo==0:_later(.052,"latchback",.97,1.04 if handgun else .91)
		else:_later(.056,"emptyclip",.63,1.03)
	if hit.target<0:return
	var meters:float=hit.origin.distance_to(hit.point)
	var delay:=clampf(meters*.0043,.033,.128)
	var gain:=clampf(1.16-meters*.016,.62,1.)
	var plate:bool=hit.get("plate",false)
	var head:bool=hit.zone=="head"
	var metal:bool=hit.armor or plate
	_later(delay,"hardplate" if metal else "softplate",gain,1.155 if head else (.931 if metal else 1.))
	if hit.broken:
		_later(delay+.026,"perforate",1.,.862)
	elif head:
		_later(delay+.021,"toll",1.,1.156 if plate else 1.032)
	elif hit.killed and not plate:
		_later(delay+.028,"perforate",.68,.96)

func surface(key:String,at:Vector3)->void:
	var dist:float=at.distance_to(_listener.pos)
	var gain:=clampf(1.09-dist*.024,.19,.93)
	_later(clampf(dist*.0043,.023,.138),MATERIALS.get(key,"clay"),gain,1.18 if key=="skip" else 1.)

func casing(at:Vector3,strength:float)->void:
	var gain:=strength*clampf(1.33-at.distance_to(_listener.pos)*.18,.15,1.)
	if strength<.37:
		if gain>.065:_sound("bounce",gain*2.,1.1)
		return
	_case_index+=1
	_sound("case1" if _case_index%2 else "case2",gain,.93 if _inside else 1.04)

func tick(dt:float,aim:bool)->void:
	_time+=dt
	var n:=0
	while n<_mail.size():
		var row:Array=_mail[n]
		if row[0]<=_time:
			_sound(row[1],row[2],row[3])
			_mail.remove_at(n)
		else:n+=1
	var p:=_listener
	if not _stroke.is_empty():
		if p.action!="shoot" or p.hand!=_stroke:_stroke=""
		elif _stroke=="sniper":
			if _next==0 and p.phase>=.209:
				_sound("boltup",.93)
				_next=1
			if _next==1 and p.phase>=.635:
				_sound("boltlock",.97)
				_stroke=""
		elif p.phase>=.24:
			_sound("pump",.96)
			_stroke=""
	var raised:bool=aim and p.hand!="knife"
	if raised and not _aim and p.action not in ["reload","guard","dodge"]:_sound("holdgun")
	_aim=raised
	if p.action=="reload":
		# Phase comes from the exact animation, including the speed card,
		# interrupted reloads and a partially seated mag after switching back.
		var t:float=maxf(p.phase,p.reload_saved)
		if _previous!="reload" or t<_last_phase:
			_last_phase=p.reload_saved
			_seated=p.reload_saved>=.716
			_cocked=false
		var rifle:bool=p.hand!="pistol"
		var speed:float={"lmg":.805,"sniper":.872,"smg":1.092,"shotgun":.934}.get(p.hand,.926 if rifle else 1.062)
		if p.reload_full<1.:speed*=1.11
		if _last_phase<.22 and t>=.22:_sound("unseat",.94,speed)
		if _last_phase<.38 and t>=.38 and p.hand=="lmg":_sound("beltlock",.91,.95)
		if not _seated and t>=.716:
			_sound("insert",1.,speed)
			_seated=true
		if p.ammo==0 and not _cocked and t>=(.855 if rifle else .928):
			_sound("boltlock" if p.hand=="sniper" else "pump" if p.hand=="shotgun" else "closebolt",1.,speed)
			_cocked=true
		_last_phase=t
	_previous=p.action

# Platoon rounds keep a separate set of sample voices. Dense background
# volleys can never take the first transient away from the player's gun.
static func platoon_report(sim,gun:String,enemy:bool,muzzle:Vector3,shot:int)->void:
	var gap:float=sim.player.pos.distance_to(muzzle)
	if gap>106.:return
	var variation:int=FAMILY[posmod(shot+(3 if enemy else 0),FAMILY.size())]
	var kind:String={"smg":"compact","pistol":"sidearm","lmg":"lightmg","sniper":"sniper","shotgun":"shotgun"}.get(gun,"carbine")
	var key:=kind+str(variation) if kind not in ["sniper","shotgun"] else kind
	var level:=lerpf(.58,.135,smoothstep(2.,73.,gap))
	if gap>75.:level*=1.-smoothstep(75.,108.,gap)
	var speed:float=(.903 if enemy else 1.081)+.021*(variation-2)
	sim.cue.emit("line_"+key,level,speed)
