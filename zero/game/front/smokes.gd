## Field smoke is simulated without nodes. Each throw records its swept path
## once, so both views and all subsequent fixed steps share the same landing.
extends RefCounted

const Space=preload("res://combat/sim_space.gd")
const LIFE:=8.
const RECHARGE:=32.
const STEP:=1./60.
const GRAVITY:=Vector3.DOWN*9.81
const CAN:=.073
const NEAR:=2.55
const THRESHOLD:=.72
const UP:=Vector3.UP
var charges:Array[int]=[1,1]
var cooldown:Array[float]=[.0,.0]
var clouds:Array[Dictionary]=[]
var _wind:=Vector3.ZERO
var _uid:=0

func setup(sim)->void:
	clouds.clear()
	_uid=0
	_wind=Vector3(.21 if sim.index%2==0 else -.22,.0,.046)
	refill(sim)

func refill(_sim)->void:
	charges.fill(1)
	cooldown.fill(.0)

## Keep the impact point consistent with the camera when aiming at nearby
## ground. A level sight throws to middle distance and a raised sight arcs
## farther. A straight-down look drops the can just ahead of the boots.
func _aim(actor:Dictionary,eye:Vector3,ray:Vector3)->Vector3:
	var ahead:=ray.slide(UP).normalized()
	if ahead.is_zero_approx():ahead=Vector3.FORWARD.rotated(UP,actor.yaw)
	var span:=10.+6.5*smoothstep(.0,.47,ray.y)
	if ray.y<-.04:
		var floor_point:=eye+ray*maxf(.0,(eye.y-CAN)/-ray.y)
		var offset:Vector3=(floor_point-actor.pos).slide(UP)
		if offset.dot(ahead)<.5:span=1.25
		elif offset.length()<span:
			span=maxf(1.25,offset.length())
			ahead=offset.normalized()
	return actor.pos+ahead*span+UP*CAN

## Sweep the can's centre against the actual ballistic boxes expanded by
## its radius. A side strike loses momentum, a ceiling sends it down,
## and an upward-facing contact settles it on the floor or a crate.
func _path(space:Space,start:Vector3,target:Vector3)->PackedVector3Array:
	var boxes:Array[AABB]=[]
	for box in space._boxes:boxes.append(box.grow(CAN))
	var bounds:=space.bounds.grow(-CAN)
	var corner:=Vector3(bounds.position.x,.0,bounds.position.y)
	var dx:=bounds.size.x
	var dz:=bounds.size.y
	boxes.append(AABB(corner-UP,Vector3(dx,1.+CAN,dz)))
	for edge in [.0,dx+1.]:
		boxes.append(AABB(corner+Vector3.RIGHT*(edge-1.),Vector3(1.,12.,dz)))
	for edge in [.0,dz+1.]:
		boxes.append(AABB(corner+Vector3.BACK*(edge-1.),Vector3(dx,12.,1.)))
	var span:=.5+.05*(target-start).slide(UP).length()
	var velocity:Vector3=(target-start)/span-GRAVITY*(span*.5)
	var path:=PackedVector3Array([start])
	var at:=start
	for _i in 150:
		var next:=at+(velocity+GRAVITY*(.5*STEP))*STEP
		var normal:=Vector3.ZERO
		for box in boxes:
			var contact=box.intersects_segment(at,next)
			if contact==null:continue
			next=contact
			normal=Space.box_normal(box,next,velocity)
		velocity+=GRAVITY*STEP
		at=next+normal*.002
		path.append(at)
		if normal.y>.9:return path
		if not normal.is_zero_approx():
			velocity=velocity.slide(normal)*.64-normal*velocity.dot(normal)*.18
	return PackedVector3Array()

func throw_at(sim,slot:int,eye:Vector3,ray:Vector3)->bool:
	if slot<0 or slot>1 or charges[slot]<=0 or clouds.size()>=6:return false
	if sim.index<14 or sim.index>19 or sim.lost:return false
	if slot==1 and not sim.partner.local:return false
	var actor:Dictionary=sim.player if slot==0 else sim.ally
	if actor.is_empty() or actor.hp<=.0 or actor.get("down",false):return false
	if not eye.is_finite() or not ray.is_finite() or ray.length_squared()<.00001:return false
	var target:=_aim(actor,eye,ray.normalized())
	var dir:Vector3=(target-actor.pos).slide(UP).normalized()
	var shoulder:Vector3=actor.pos+UP*(1.27 if actor.get("in_cover",false) else 1.5)
	# The left hand and can fit within the standing capsule, even when
	# the operator is pressed against the corner of a container.
	var hand:=shoulder+dir*.185-dir.cross(UP)*.217
	var path:=_path(sim.space,hand,target)
	if path.size()<2:return false
	var vel:Vector3=(path[1]-path[0])/STEP
	_uid+=1
	clouds.append({"uid":_uid,"owner":slot,"origin":hand,"pos":hand,"velocity":vel,
		"landing":path[-1],"flight":true,"age":.0,"duration":(path.size()-1)*STEP,
		"wind":_wind,"radius":.0,"height":.0,"center":hand,"density":.0,"path":path})
	charges[slot]=0
	cooldown[slot]=RECHARGE
	return true

func _sample(space:Space,c:Dictionary)->void:
	var age:float=c.age
	# The source remains on the ground. Only the suspended cloud drifts.
	var source:Vector3=c.landing+UP*.16
	var drift:=space.cast(source,source+c.wind*age)
	c.pos=drift.point+drift.normal*.018-UP*.16
	c.radius=lerpf(.45,4.6,smoothstep(.0,1.3,age))
	c.height=lerpf(.32,1.85,smoothstep(.0,.68,age))
	c.center=c.pos+UP*(.84*c.height)
	c.density=smoothstep(.02,.37,age)*(1.-smoothstep(LIFE-1.4,LIFE,age))

func tick(sim,dt:float)->void:
	if dt<=.0:return
	for slot in 2:
		if charges[slot]>0:continue
		cooldown[slot]=maxf(.0,cooldown[slot]-dt)
		if cooldown[slot]<.00001:
			charges[slot]=1
			cooldown[slot]=.0
	for i in range(clouds.size()-1,-1,-1):
		var c:=clouds[i]
		c.age+=dt
		if c.flight:
			if c.age<c.duration-.000001:
				var frame:float=c.age/STEP
				var index:=floori(frame)
				var path:PackedVector3Array=c.path
				c.pos=path[index].lerp(path[index+1],frame-index)
				c.velocity=(path[index+1]-path[index])/STEP
				c.center=c.pos
				continue
			c.age=maxf(.0,c.age-c.duration)
			c.duration=LIFE
			c.velocity=Vector3.ZERO
			c.flight=false
			c.erase("path")
		if c.age>=LIFE-.000001:clouds.remove_at(i)
		else:_sample(sim.space,c)

## The endpoints are feet. Integrate density along the finite chest-high
## segment, so grazing an edge, looking past a cloud or standing inside it
## all work identically from either side. Hands can still reach in close.
func blocks(a:Vector3,b:Vector3)->bool:
	if clouds.is_empty():return false
	var distance:=a.distance_to(b)
	if distance<=NEAR:return false
	var amount:=.0
	for c in clouds:
		if c.flight or c.density<=.0:continue
		var axes:=Vector3(c.radius,c.height,c.radius)
		var p:Vector3=(a+UP*1.35-c.center)/axes
		var v:Vector3=(b-a)/axes
		var q:=v.length_squared()
		var mid:float=-p.dot(v)/q
		var peak:=1.-(p+v*mid).length_squared()
		if peak<=.0:continue
		var half:=sqrt(peak/q)
		var low:=maxf(-mid,-half)
		var high:=minf(1.-mid,half)
		if low>=high:continue
		amount+=distance*c.density*(peak*(high-low)-q*(high*high*high-low*low*low)/3.)
		if amount>=THRESHOLD:return true
	return false
