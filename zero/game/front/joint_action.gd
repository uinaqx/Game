## World-space hand targets for the two field operators. Call before sampling
## the actor. The controller owns movement, aim, task state and can physics.
extends RefCounted

const UP:=Vector3.UP
const FWD:=Vector3.FORWARD
const SAFE:=["stand","idle","aim","carry","sprint","run","back","strafe_l","strafe_r","transmit"]
var _left:Array=[]
var _right:Array=[]
var _head:=Vector3.ZERO
var _chest:=Vector3.ZERO
var _handle:=Vector3.INF
enum Grip { BAR, RECEIVER, PANEL }
var _grip:=Grip.BAR
var _press:=.0
var _weight:=.0
var _cast_id:=-1
var _release:=Vector3.ZERO

# All twelve cabinets are axis-aligned. The handhold itself can be offset
# laterally (notably the second bridge control). Face the cabinet squarely.
static func panel(sim)->Vector3:
	if sim.task>=2:return FWD.rotated(UP,sim.player.yaw)
	var gap:Vector3=sim.layout.handles[sim.task][0]-sim.layout.stations[sim.task][0]
	return Vector3.RIGHT*signf(gap.x) if absf(gap.x)>absf(gap.z) else Vector3.BACK*signf(gap.z)

static func stance(sim)->Vector3:
	if sim.task>=2:return sim.player.pos
	var grip:Vector3=sim.layout.handles[sim.task][0]
	var point:Vector3=sim.layout.stations[sim.task][0]
	var normal:=panel(sim)
	var reach:=.565-.09*absf(grip.y-1.35)
	var feet:=grip.slide(UP)-normal*reach+normal.cross(UP)*.178
	for i in 8:
		var step:=feet.lerp(point,i/8.)
		if sim.space.clear(step) and sim.space.can_run(point,step):return step
	return point

func _clear(unit)->void:
	if _left.is_empty() and _right.is_empty():return
	# A teammate may already have installed a fresh pair of targets this
	# frame. Release only the exact entries we supplied on the last frame.
	if not _left.is_empty() and is_same(_left,unit._targets.get(0)):unit.release_grip(true)
	if not _right.is_empty() and is_same(_right,unit._targets.get(1)):unit.release_grip(false)
	if _chest!=Vector3.ZERO and unit.chest_turn==_chest:unit.chest_turn=Vector3.ZERO
	if _head!=Vector3.ZERO and unit.head_turn==_head:unit.head_turn=Vector3.ZERO
	_left=[]
	_right=[]
	_chest=Vector3.ZERO
	_head=Vector3.ZERO

# Recover onto the unscripted grip, not last frame's overridden wrist.
func _home(unit,side:int)->Transform3D:
	return unit._frame*unit._hip*unit._m.hands[side]

func _station(unit,world:Transform3D)->void:
	var w:=smoothstep(.0,1.,_weight)
	var at:=world.affine_inverse()*_handle
	var reach:=Vector3(-.208,1.365,-.108)
	var distance:=reach.distance_to(at)
	var low:=clampf(1.58-at.y,.0,.6)
	var drive:=sin(PI*_press)
	_head=Vector3(-low*.69,.138,-.057*drive)*w
	_chest=Vector3(-.268*low-.057*drive,-.085,.04*drive)*w
	unit.chest_turn=_chest
	unit.head_turn=_head
	# While stepping into position, signal with an open palm. A handle
	# behind the body must never wrench a wrist through the backpack.
	var face:=smoothstep(.02,.23,-at.z)
	var close:=(1.-smoothstep(.586,.754,distance))*face
	var toward:=(at-reach).limit_length(.393)
	var gesture:=Vector3(-.306,1.452,-.196).lerp(reach+toward,face)
	# The market telephone is vertical. The other first stations use
	# crossbars or a wheel. Keep the fingers open for a panel press.
	var angles:=Vector3(-.17+.11*drive,.12,1.12+.27*close-.24*_press)
	var closure:=.8+.1*drive
	if _grip==Grip.RECEIVER:
		angles=angles.lerp(Vector3(-.065,-.43,.12+.087*drive),close)
		closure=.95
	elif _grip==Grip.PANEL:
		angles=angles.lerp(Vector3(.16*drive,-.03,.61),close)
		closure=.28+.17*drive
	var palm:=Transform3D(Basis.from_euler(angles),gesture.lerp(at,close))
	var gun:=Transform3D(Basis.from_euler(Vector3(-1.22,-.39,-.22)),Vector3(.276,1.155,-.19))
	var curl:=lerpf(.17,closure,close)
	unit.grip(true,world*_home(unit,0).interpolate_with(palm,w),lerpf(unit._m.curls[0],curl,w),world.basis*Vector3(-.89,-.88,.06))
	unit.grip(false,world*_home(unit,1).interpolate_with(gun,w),.94)
	_left=unit._targets[0]
	_right=unit._targets[1]

func _toss(unit,world:Transform3D,can:Dictionary)->void:
	# Start at the simulated release point. The palm follows the initial
	# tangent, opens, rolls over and returns to the moving fore-end.
	var age:float=can.age
	var pulse:=1.-smoothstep(.132,.45,age)
	var swing:=1.-pow(1.-clampf(age/.137,.0,1.),2.)
	var local:=world.affine_inverse()
	# The release is an instant in world space. Afterwards the arm
	# travels with the actor, even during a backward sprint.
	if _cast_id!=can.uid:
		_cast_id=can.uid
		var origin:Vector3=local*can.origin
		_release=origin.slide(UP).limit_length(.302)+UP*origin.y
	var hand:=_release
	var velocity:Vector3=can.velocity
	if can.has("path") and can.path.size()>1:velocity=can.path[1]-can.path[0]
	var direction:Vector3=local.basis*velocity.normalized()
	var forward:=Vector3(clampf(direction.x,-.57,.42),clampf(direction.y,-.38,.55),minf(-.42,direction.z)).normalized()
	# A free camera can point behind the operator. Continue the gesture
	# over the throwing shoulder even when the can has already left view.
	if hand.z>.0:hand=Vector3(-.287,hand.y,-.13)
	hand+=forward*(.396*swing)+UP*(.047*sin(PI*swing)-.169*smoothstep(.135,.36,age))
	var arc:=Transform3D(Basis.from_euler(Vector3(.69-.82*swing,-.11,.47+.89*swing)),hand)
	var curl:=lerpf(unit._m.curls[0],.085+.57*(1.-smoothstep(.0,.069,age)),pulse)
	unit.grip(true,world*_home(unit,0).interpolate_with(arc,pulse),curl,world.basis*Vector3(-.34,-1.,.212))
	_left=unit._targets[0]

func pose(unit,sim,seat:int,dt:float)->void:
	_clear(unit)
	unit.chain_pull=sim.chain_pull if sim.index==16 and "chain_pull" in sim else .0
	var smoke=sim.get("smoke")
	if smoke==null or sim.index<14 or sim.index>22:
		_weight=.0
		_cast_id=-1
		return
	var a:Dictionary=sim.player if seat==0 else sim.ally
	if sim.lost or a.is_empty() or a.hp<=.0 or a.get("down",false) or not unit._targets.is_empty() \
			or (a.action not in SAFE and a.action not in ["guard","cover"]):
		_weight=.0
		_cast_id=-1
		return
	var world:Transform3D=unit._world()
	var active:bool=seat==0 and sim.confirmed and sim.task<2 and not sim.aiming and a.action in SAFE
	if active:
		_handle=sim.layout.handles[sim.task][0]
		_grip=Grip.BAR
		if sim.index==16 and sim.task==0:_grip=Grip.RECEIVER
		elif sim.index!=16 and sim.task==1:_grip=Grip.PANEL
		_press=clampf(sim.lever,.0,1.) if sim.ready else .0
	else:
		for can:Dictionary in smoke.clouds:
			if can.owner==seat and can.flight and can.age<.45:
				_weight=.0
				_toss(unit,world,can)
				return
	_cast_id=-1
	if seat!=0:return
	if sim.aiming:_weight=.0
	elif dt<=.0:_weight=float(active)
	else:_weight=move_toward(_weight,float(active),dt*(5.75 if active else 7.5))
	if _weight>.0 and _handle.is_finite():_station(unit,world)
