## Surface attachment is independent of guard/parry. A high edge requires an
## actual step around the corner. Fire, AI visibility and recoil use that
## displaced position. Releasing the trigger slides back behind the same lip.
extends RefCounted
const REACH:=1.19
const GAP:=.566
const FOOT:=.31
const SIDE_STEP:=.446
const WINDOW:=.66
var block:=-1
var normal:=Vector3.ZERO
var tangent:=Vector3.ZERO
var low:=false
var side:=.0
var peek:=.0
var base:=Vector3.ZERO
var hint:=.0
var failed:=.0
var _blocked:=false
var _lim:=.0
var _along:=.0
var _edge:=Vector3.ZERO
# 'side' describes a physical lip, never the direction of travel.
var facing:=1.
var _yaw:=.0
var _aim_latched:=false
var _trigger_latched:=false
var _rising:=false
# A chambering animation interrupted by a dodge, a hit or a weapon swap
# belongs to the gun, not to the current action. Saved as remaining seconds.
var cycles:Dictionary={}
var _resumed:=false
const RETRACT_RATE:=8.85
const TURN_RATE:=33.6
const Arsenal=preload("res://combat/arsenal.gd")
var _speed:=.0
var _last:=Vector3.ZERO
var _drive:=Vector3.ZERO
var _velocity:=Vector3.ZERO
var _attached:=.0
var _leave:=.0
var _probe:={}
var _age:=.0
var _probed_at:=Vector3.INF

func active()->bool:return block>=0
func near(sim)->bool:
	if active():return true
	if absf(sim.elapsed-_age)>.096 or sim.player.pos.distance_squared_to(_probed_at)>.09:
		_probe=best(sim)
		_probed_at=sim.player.pos;_age=sim.elapsed
	return not _probe.is_empty()

static func _free(sim,start:Vector3,end:Vector3)->bool:
	if not sim.space.clear(end) or not sim.space.can_run(start,end):return false
	for enemy in sim.foes:
		if enemy.hp<=.0 or enemy.entry>=0:continue
		if enemy.pos.distance_squared_to(end)<.70:return false
	return true

# A low hood and a high passenger compartment share one continuous
# footprint. Evaluate height at the player's attachment point on the
# surface, rather than at the centre of the whole car.
static func _low_at(item:Dictionary,at:Vector3,n:Vector3)->bool:
	if not item.has("cabin"):return item.h<1.4
	var hood:Rect2=item.hood
	var point:=at-n*GAP
	return hood.grow(.001).has_point(Vector2(point.x,point.z))

static func best(sim)->Dictionary:
	var point:Vector3=sim.player.pos
	var look:Vector3=sim.forward(sim.player)
	var found:={}
	var score:=INF
	for i in sim.layout.blocks.size():
		var item:Dictionary=sim.layout.blocks[i]
		if item.h<.81:continue
		var rect:Rect2=item.rect
		if not rect.grow(REACH+.1).has_point(Vector2(point.x,point.z)):continue
		var mid:=rect.get_center()
		var center:=Vector3(mid.x,.0,mid.y)
		var delta:=point-center
		for n:Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
			var t:Vector3=Vector3.UP.cross(n)
			var depth:float=(rect.size.x if n.x!=.0 else rect.size.y)*.5
			var half:float=(rect.size.y if n.x!=.0 else rect.size.x)*.5
			var gap:=delta.dot(n)-depth
			var offset:=delta.dot(t)
			if gap<.365 or gap>REACH or absf(offset)>half+.4 or half<.33:continue
			var line:=center+n*(depth+GAP)
			var at:=clampf(offset,-half+FOOT,half-FOOT)
			var target:=line+t*at
			var value:=point.distance_to(target)+.38*look.dot(n)
			if value>=score or not _free(sim,point,target):continue
			score=value
			found={"block":i,"normal":n,"line":line,"tangent":t,"half":half,"pos":at,"low":_low_at(item,target,n)}
	return found

func toggle(sim)->void:
	if active():release(sim);return
	if (sim._ending and not sim.free_floor()) or sim.player.hp<=0. or not sim.weapons_ready or sim.layout.get("range",false):return
	if sim._state not in ["","reload","shoot"]:return
	var spot:=best(sim)
	if spot.is_empty():failed=1.;return
	block=spot.block;normal=spot.normal;tangent=spot.tangent;low=spot.low
	_edge=spot.line;_along=spot.pos;_lim=spot.half
	base=_edge+tangent*_along
	peek=.0;_speed=.0;side=.0;_rising=false;_leave=.0;_attached=.0;_blocked=false;failed=.0
	var p:Dictionary=sim.player
	p.vel=Vector3.ZERO;p.lean=.0;p.braced=true
	_yaw=p.yaw
	var look:float=sim.forward(p).dot(tangent)
	facing=signf(look) if absf(look)>.2 else signf(p.mount)
	if is_zero_approx(facing):facing=1.
	_aim_latched=false;_trigger_latched=false
	sim.guarding=false;sim.parry_left=.0
	sim.stats.braces+=1
	sim.cue.emit("presswall",.77,.95 if low else 1.04)

func release(sim)->void:
	if not active():return
	block=-1;side=.0;peek=.0;hint=.0;_blocked=false
	_rising=false;_aim_latched=false;_trigger_latched=false
	var p:Dictionary=sim.player
	p.lean=.0;p.braced=false;p.at_lip=false;p.exposed=false;p.in_cover=false
	p.vel=Vector3.ZERO
	sim.guarding=false;sim._guard_span=.0;sim._peek_hold=.0;sim._shelter_reload=false

func after_shot(sim)->void:
	if not active():return
	var p:Dictionary=sim.player
	if p.hand in ["sniper","shotgun"]:
		cycles[p.hand]=sim._time_full
		_resumed=false
		lock_sights(sim)
	elif p.ammo<=0:lock_sights(sim)

func lock_sights(sim)->void:
	_rising=false
	_aim_latched=sim.aiming
	_trigger_latched=sim._held.get("attack",false)
	sim._buffer.erase("attack")

func sights_open()->bool:
	return not active() or (_rising and not _aim_latched)

# Called after switches and dodges but before an attack can be accepted.
# Resume the clock only, without a new shot, recoil event or magazine debit.
func resume_cycle(sim)->bool:
	var p:Dictionary=sim.player
	if not cycles.has(p.hand) or sim._state!="":return false
	if active():
		lock_sights(sim)
		if peek>.0:return true
	var full:float=Arsenal.GUNS[p.hand].cycle
	# Re-shoulder just past recoil rather than replaying the kick.
	var left:=clampf(cycles[p.hand],.0,full)
	sim._state="shoot";p.action="shoot"
	sim._time_full=full;sim._time_left=left
	sim._trigger_cd=left
	sim._kick_clock=full-left
	_resumed=true
	sim._bore=sim.forward(p)
	sim._buffer.erase("attack")
	sim.bolt_resume.emit(1.-left/full)
	return true

func step_cycle(sim)->void:
	var p:Dictionary=sim.player
	if sim._state!="shoot" or not cycles.has(p.hand):return
	if _resumed:p.phase=maxf(p.phase,.19)
	if sim._time_left<=.0:cycles.erase(p.hand)
	else:cycles[p.hand]=sim._time_left

func tick(sim,dt:float)->void:
	failed=move_toward(failed,.0,dt)
	if not active():return
	var p:Dictionary=sim.player
	var move:Vector3=sim.movement
	var pull:bool=sim._has_press("attack") or sim._held.get("attack",false)
	_leave=_leave+dt if move.dot(normal)>.64 else .0
	if _leave>.08 or p.stun>.0 or sim._state in ["hurt","heavy","dodge","finisher","slash","special"] or (p.hand=="knife" and pull):
		release(sim);return
	for event in ["dodge","heavy","guard","special","ultimate"]:
		if sim._has_press(event):
			release(sim);return
	_last=p.pos;_drive=move
	_attached+=dt
	hint=move_toward(hint,.0,dt)
	# Once a manual shot has broken, a held button cannot expose the
	# operator again at the end of its bolt stroke or empty reload.
	var cycling:=cycles.has(p.hand)
	var loading:bool=sim._state=="reload" or p.ammo==0 or p.reload_saved>.0 or (sim._has_press("reload") and p.ammo<p.capacity)
	if loading or cycling:
		lock_sights(sim)
		if sim._has_press("reload") and sim._state!="reload":sim._buffer.reload=.24
	else:
		# A deliberate trigger press after cycling also permits ADS again.
		# A held trigger, including one held during the bolt stroke, does not.
		var fresh:bool=sim._has_press("attack") or (pull and not _trigger_latched)
		if not sim.aiming or fresh:_aim_latched=false
		if not sim._held.get("attack",false) or fresh:_trigger_latched=false
	var show:bool=p.hand!="knife" and not (loading or cycling) and (
		(sim.aiming and not _aim_latched) or (pull and not _trigger_latched))
	# Keep shoulder choice independent of the nearest corner. Stop the old
	# tangent velocity on reversal so the first new step is in the new direction.
	var request:=move.dot(tangent)
	if absf(request)>.2:
		facing=signf(request)
		if request*_speed<.0:_speed=.0
	elif absf(request)<.12:request=.0
	var retreat:=not low and request*side<-.2
	if retreat:
		show=false
		sim._buffer.erase("attack")
	_speed=move_toward(_speed,(.0 if peek>.01 and not low else request*(1.72 if show else 2.72)),dt*25.)
	if low or peek<.015:
		var next:=clampf(_along+_speed*dt,-_lim+FOOT,_lim-FOOT)
		var goal:=_edge+tangent*next
		if _free(sim,base,goal):
			var is_low:=_low_at(sim.layout.blocks[block],goal,normal)
			# Do not rotate a raised rifle through a pillar while a shot
			# is held. Lower first, then continue smoothly down the panel.
			if is_low==low or peek<.015:
				_along=next;base=goal;low=is_low
			else:show=false
		side=.0 if low or _lim-absf(_along)>WINDOW else (1. if _along>=.0 else -1.)
	var edge:=base if low else _edge+tangent*side*(_lim+SIDE_STEP)
	var safe:bool=low or (side!=.0 and _free(sim,base,edge))
	_blocked=not safe
	if show and not safe:
		hint=.48
		sim._buffer.erase("attack")
	var braced:bool=_attached>.053 and p.pos.distance_to(base)<.056
	var rising:bool=show and safe and (peek>.0 or braced)
	var initial:=peek
	_rising=rising
	peek=move_toward(peek,float(rising),dt*((7.6 if low else 6.55) if rising else RETRACT_RATE))
	if initial<.86 and peek>=.86:
		sim.stats.peeks+=1
		if not low and absf(request)<.2:facing=side
	var blend:=smoothstep(.0,1.,peek)
	var target:=base.lerp(edge,blend)
	if initial==.0 and peek==.0:target=_last.move_toward(base,dt*6.9)
	p.pos=sim.space.slide(_last,target-_last)
	if p.pos.distance_squared_to(target)>.006:
		release(sim);return
	p.lean=side*blend
	_velocity=(p.pos-_last)/dt
	p.vel=tangent*(_speed if low or peek<=.0 else .0)
	# Keep the original tap until gun and shoulder have cleared the wall.
	# Movement and weapon timing continue while the player raises the gun.
	if pull and show and safe and peek<.937:sim._buffer.attack=maxf(.154,sim._buffer.get("attack",.0))
	sim.movement=Vector3.ZERO

func pose(sim,dt:float)->void:
	if not active():return
	sim.movement=_drive
	var p:Dictionary=sim.player
	p.pos=_last+_velocity*dt
	p.vel=_velocity
	p.at_lip=low
	p.cover_weight=move_toward(p.cover_weight,1.-peek if low else .0,dt*9.2)
	p.exposed=p.cover_weight<.82 if low else absf(p.lean)>.26
	p.in_cover=not p.exposed
	# _drive also evaluates free movement and the reticle. Start each turn
	# from the previous WALL orientation so the camera cannot fight the hips.
	var face:=tangent*facing
	# Lift above a low parapet or sidestep past a tall corner before the
	# fore-end turns into the lane. The camera still follows live mouse input.
	var turning_out:=_rising and peek>(.50 if low else .36)
	if p.hand!="knife" and (turning_out or peek>.71 or sim._kick_clock==.0):
		face=Vector3.FORWARD.rotated(Vector3.UP,sim._barrel.yaw)
	var goal:=atan2(-face.x,-face.z)
	# Turn through the open side of the wall on a full reversal.
	if absf(angle_difference(_yaw,goal))>PI-.01:
		_yaw=rotate_toward(_yaw,atan2(-normal.x,-normal.z),TURN_RATE*dt)
	else:_yaw=rotate_toward(_yaw,goal,TURN_RATE*dt)
	if sim._kick_clock==.0 or (_rising and peek>.93):_yaw=goal
	p.yaw=_yaw
	if not _rising:
		p.pitch=move_toward(p.pitch,.0,dt*9.)
		if sim._state in ["","switch"]:
			p.action="guard";p.amount=1.;p.phase=.7
	if p.hp<=0. or (sim._ending and not sim.free_floor()):release(sim)

func can_fire()->bool:
	return not active() or (_rising and not _blocked and not _trigger_latched and peek>=.937)

func muzzle_clear(sim)->bool:
	if not active():return true
	# The camera can see a target just past a wall while the receiver is
	# still facing concrete. Use the prepared bore sweep before spending ammo.
	if not sim.aim_muzzle_blocked:return true
	hint=.28
	sim._buffer.erase("attack")
	return false
