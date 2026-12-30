## Two rays for a shoulder camera. The reticle selects a surface. A separate
## shot from the weapon can still hit a nearby corner or another actor.
## The same solver drives the preview and the actual round.
extends RefCounted

const Targets=preload("res://combat/sim_targets.gd")
const Sight=preload("res://cast/op_sight.gd")
const Space=preload("res://combat/sim_space.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const RANGE:=40.
var _reach:=RANGE
var targets:=Targets.new()
var yaw:=0.
var pitch:=0.
var goal:=Vector3.ZERO
var _start:=Vector3.ZERO
var _forward:=Vector3.FORWARD
var _right:=Vector3.RIGHT
var _length:=0.
var _intended:=-1
var _straight:Dictionary={}

## Half angles in radians. Motion, a sustained burst and the first round
## after settling have independent effects. A still, aimed tap is exact.
static func cone(hand:String,ads:bool,speed:float,bloom:float)->float:
	var motion:=smoothstep(.1,3.6 if ads else 5.4,speed)
	match hand:
		"pistol":return (.007*motion+.015*bloom) if ads else (.012+.022*motion+.023*bloom)
		"sniper":return (.024*motion+.028*bloom) if ads else (.057+.046*motion+.066*bloom)
		"shotgun":return (.049+.009*motion+.014*bloom) if ads else (.069+.019*motion+.023*bloom)
		"smg":return (.006*motion+.022*bloom) if ads else (.010+.015*motion+.032*bloom)
		"lmg":return (.017*motion+.016*bloom) if ads else (.021+.038*motion+.036*bloom)
	return (.0048*motion+.011*bloom) if ads else (.009+.019*motion+.020*bloom)

## Repeatable sunflower pattern in a disc. No calls to the AI random stream.
## The vertical bias rises gently through a burst and resets between taps.
static func pattern(index:int,bloom:float,spread:float)->Vector2:
	var angle:=index*2.39996323+.47
	var size:=sqrt(fposmod(index*.61803399+.19,1.))
	return (Vector2.from_angle(angle)*size).lerp(Vector2.UP,.24*bloom)*spread

## Resolve the entire shell before any damage changes a pose, removes a
## shield or drops a plate. The centre pellet follows the reticle, the
## remaining eight occupy successive equal-area bands. Rotate between
## shells without consuming AI random numbers. The primary hit is first
## for the single tracer and hit marker, even on a glancing hit.
func shell(space:Space,foes:Array,cone_angle:float,sequence:int)->Array[Dictionary]:
	var hits:Array[Dictionary]=[]
	var best:=-1
	for i in Arsenal.PELLETS:
		var radius:=sqrt(float(i)/float(Arsenal.PELLETS-1))*cone_angle
		var offset:=Vector2.from_angle(sequence*1.913+i*2.39996323)*radius
		var hit:=trace(space,foes,offset)
		var rank:=3 if hit.target>=0 else (2 if hit.uid>=1001 else (1 if hit.zone!="miss" else 0))
		if rank>best:
			hits.push_front(hit)
			best=rank
		else:hits.append(hit)
	return hits

func prepare(space:Space,foes:Array,p:Dictionary,origin:Vector3,ray:Vector3,assist:int,point:Vector3,reach_override:float=.0)->void:
	targets.clear()
	_straight={}
	_intended=assist
	_reach=reach_override if reach_override>.0 else Arsenal.GUNS[p.hand].reach
	if origin.is_finite():
		var seen:=targets.trace(space,foes,origin,origin+ray*(_reach+12.))
		goal=seen.point
		_intended=seen.target
	elif assist>=0:
		goal=targets.pose(foes[assist]).sternum
	else:
		goal=point
	_align(p)

func _align(p:Dictionary)->void:
	# Solve the yaw offset of the shouldered weapon, then pitch around
	# its grip. This keeps the dot and bore together at close distances.
	var delta:Vector3=goal-p.pos
	var flat:=Vector2(delta.x,delta.z).length()
	var mount:float=p.get("mount",1.)
	var bias:=Sight.corner(p.get("lean",.0))
	var rest:=Sight.muzzle(p.hand,0.,mount)+bias
	var offset:=asin(clampf(rest.x/maxf(.25,flat),-.67,.67))
	yaw=atan2(-delta.x,-delta.z)+offset if flat>.025 else p.yaw
	var depth:=flat*cos(offset)
	var height:=delta.y-rest.y
	var distance:=maxf(.42,Vector2(height,depth).length())
	pitch=clampf(atan2(height,depth),-1.32,1.32)
	for _k in 3:
		var tip:=Sight.muzzle(p.hand,pitch,mount)+bias
		var error:=(delta.y-tip.y)*cos(pitch)-(depth+tip.z)*sin(pitch)
		pitch=clampf(pitch+error/distance,-1.32,1.32)
	var muzzle:Vector3=p.pos+(Sight.muzzle(p.hand,pitch,mount)+bias).rotated(Vector3.UP,yaw)
	_right=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	_forward=Vector3(0.,sin(pitch),-cos(pitch)).rotated(Vector3.UP,yaw)
	# Include the length of the barrel in the sweep. A wall or shield
	# touching the player can be closer than the nominal muzzle position.
	_length=.409-Sight.tip(p.hand).z if Sight.is_long(p.hand) else .78
	_start=muzzle-_forward*_length
	# Extend only the front. The bore test still starts at the breech,
	# so putting the suppressor through a corner cannot bypass collision.
	if p.hand=="pistol" and p.get("suppressed",false):_length+=Sight.PISTOL_CAN
	if (goal-_start).dot(_forward)>.05:
		_forward=(goal-_start).normalized()
		var side:=_forward.cross(Vector3.UP)
		if side.length_squared()>.000001:_right=side.normalized()

func trace(space:Space,foes:Array,spread:Vector2=Vector2.ZERO)->Dictionary:
	# Reuse the reticle's zero-spread trace until the next pose sample.
	# Dispersion begins at the muzzle. A burst cannot wiggle the barrel
	# through a corner or shift the flash away from the weapon.
	if _straight.is_empty():
		_straight=targets.trace(space,foes,_start,_start+_forward*_reach)
		var distance:=_start.distance_to(_straight.point)
		_straight.obstructed=distance<_length
		_straight.origin=_start+_forward*clampf(distance-.04,0.,_length)
	var hit:Dictionary
	if spread.is_zero_approx() or _straight.obstructed:
		hit=_straight.duplicate()
	else:
		var tip:=_start+_forward*_length
		var down:=_forward.cross(_right)
		var dir:=(_forward+_right*spread.x+down*spread.y).normalized()
		hit=targets.trace(space,foes,tip,tip+dir*(_reach-_length))
		hit.origin=tip
		hit.obstructed=false
	var depth:=_start.distance_to(hit.point)
	hit.blocked=hit.zone=="cover" and (hit.obstructed or _intended>=0 or depth+.085<_start.distance_to(goal))
	return hit
