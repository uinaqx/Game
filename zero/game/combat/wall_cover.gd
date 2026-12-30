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
var _wait:=.0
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
			found={"block":i,"normal":n,"line":line,"tangent":t,"half":half,"pos":at,"low":item.h<1.4}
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
	peek=.0;_speed=.0;side=.0;_wait=.0;_leave=.0;_attached=.0;_blocked=false;failed=.0
	var p:Dictionary=sim.player
	p.vel=Vector3.ZERO;p.lean=.0;p.braced=true
	sim.guarding=false;sim.parry_left=.0
	sim.stats.braces+=1
	sim.cue.emit("presswall",.77,.95 if low else 1.04)

func release(sim)->void:
	if not active():return
	block=-1;side=.0;peek=.0;hint=.0;_blocked=false
	var p:Dictionary=sim.player
	p.lean=.0;p.braced=false;p.at_lip=false;p.exposed=false;p.in_cover=false
	p.vel=Vector3.ZERO
	sim.guarding=false;sim._guard_span=.0;sim._peek_hold=.0;sim._shelter_reload=false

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
	_wait=move_toward(_wait,.0,dt)
	if pull and p.ammo>0:_wait=.268
	var loading:bool=sim._state=="reload" or sim._has_press("reload") or p.ammo==0 or p.reload_saved>.0
	var show:bool=p.hand!="knife" and not loading and (sim.aiming or _wait>.0 or sim._state=="shoot")
	# Walk laterally along the surface. Moving inwards while peeking first
	# draws the shooter clear of the edge before resuming the sidestep.
	var request:=move.dot(tangent)
	var retreat:=not low and request*side<-.33
	if retreat:show=false
	_speed=move_toward(_speed,(.0 if peek>.01 and not low else request*(1.72 if sim.aiming else 2.72)),dt*19.)
	if low or peek<.015:
		var next:=clampf(_along+_speed*dt,-_lim+FOOT,_lim-FOOT)
		var goal:=_edge+tangent*next
		if _free(sim,base,goal):_along=next;base=goal
		side=.0 if low or _lim-absf(_along)>WINDOW else (1. if _along>=.0 else -1.)
	var edge:=base if low else _edge+tangent*side*(_lim+SIDE_STEP)
	var safe:bool=low or (side!=.0 and _free(sim,base,edge))
	_blocked=not safe
	if show and not safe:
		hint=.48
		sim._buffer.erase("attack")
		_wait=.0
	var braced:bool=_attached>.053 and p.pos.distance_to(base)<.056
	var rising:bool=show and safe and (peek>.0 or braced)
	var initial:=peek
	peek=move_toward(peek,float(rising),dt*(7.6 if low else 6.55))
	if initial<.86 and peek>=.86:sim.stats.peeks+=1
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
	if pull and rising and peek<.86:sim._buffer.attack=maxf(.154,sim._buffer.get("attack",.0))
	sim.movement=Vector3.ZERO

func pose(sim,dt:float)->void:
	if not active():return
	sim.movement=_drive
	var p:Dictionary=sim.player
	p.pos=_last+_velocity*dt
	p.vel=_velocity
	p.at_lip=low
	p.exposed=peek>.54
	p.in_cover=not p.exposed
	p.cover_weight=move_toward(p.cover_weight,1.-peek if low else .0,dt*8.95)
	if sim._state in ["","switch"] and not p.exposed:
		p.action="guard";p.amount=1.;p.phase=.7
		p.pitch=move_toward(p.pitch,.0,dt*7.)
		var face:Vector3=-normal if low else tangent*(side if side!=.0 else (-1. if _along<.0 else 1.))
		if peek>.02 and p.hand!="knife":face=Vector3.FORWARD.rotated(Vector3.UP,sim._barrel.yaw)
		sim.orient(p,face,19.,dt)
	if p.hp<=0. or (sim._ending and not sim.free_floor()):release(sim)

func can_fire()->bool:
	return not active() or (not _blocked and peek>=.937)
