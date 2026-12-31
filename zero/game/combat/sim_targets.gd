## Headless, pose-matched hit volumes. Sample the same action curves as the
## operator, once per candidate, without creating meshes or physics bodies.
## All contacts are world-space metres from the origin of the segment.
extends RefCounted

const Motion=preload("res://cast/op_motion.gd")
const Reaction=preload("res://combat/reaction.gd")
const Space=preload("res://combat/sim_space.gd")
const ATLAS:=Vector3(0.,.607,-.016)
const PLATE:=AABB(Vector3(-.2651,-.503,-.162),Vector3(.5302,.919,.1765))
# Gameplay envelope of the helmet, excluding loose antennae and the side mic.
# This local box follows pitch, tilt and recoil instead of growing the old
# capsule. A click by the corner of the face should hit that corner.
const HELM:=AABB(Vector3(-.18,-.049,-.171),Vector3(.36,.339,.331))
const WINDOW:=Rect2(-.12,.208,.24,.082)

class Shape:
	var sternum:Vector3
	var head:Transform3D
	var shield:=false
	var hand:Transform3D
	var large:=false
	var joints:=PackedVector3Array()

var _motion:=Motion.new()
var _bodies:Dictionary={}
var bystanders:Array[Dictionary]=[]
var _depth:=0.
var _zone:=""
var _normal:=Vector3.ZERO

func clear()->void:
	_bodies.clear()

## Two-bone solution in the hip frame, using operator.gd's reach limits.
## Save the segments only. Skin transforms and the visual blend are omitted.
static func _limb(points:PackedVector3Array,world:Transform3D,start:Vector3,end:Vector3,pole:Vector3,a:float,b:float)->Vector3:
	var delta:=end-start
	var distance:=delta.length()
	var dir:=delta/distance if distance>.00001 else Vector3.DOWN
	distance=clampf(distance,absf(a-b)+.002,a+b-.00015)
	var along:=(a*a-b*b+distance*distance)/(2.*distance)
	var bend:=pole-dir*pole.dot(dir)
	if bend.length_squared()<.000001:
		bend=dir.cross(Vector3.UP if absf(dir.y)<.97 else Vector3.RIGHT)
	var middle:=start+dir*along+bend.normalized()*sqrt(maxf(.00001,a*a-along*along))
	var tip:=start+dir*distance
	points.append(world*start)
	points.append(world*middle)
	points.append(world*tip)
	return tip

func pose(f:Dictionary)->Shape:
	if f.has("staff_pose"):return f.staff_pose
	if _bodies.has(f.uid):return _bodies[f.uid]
	var m:=_motion
	var body:=Shape.new()
	body.large=f.role=="heavy"
	body.shield=f.kind=="shield" and f.armor>0.
	m.travel=f.stride
	m.travel_time=f.walk
	m.shield=body.shield
	var hand:String="knife" if f.action in ["heavy","slash","parry"] else f.hand
	var root:=Transform3D(Basis(Vector3.UP,f.yaw),f.pos)
	m.gait.step(root,-1.)
	m.sample(f.action,f.phase,f.amount,f.pitch,hand,f.role)
	Reaction.pose(m,f)
	m.gait.finish(m)
	var hip:=root*Transform3D(m.rotation,m.hip)
	var chest:Basis=m.chest
	var skull:Vector3=chest*ATLAS+m.head_shift
	body.head=hip*Transform3D(m.head,skull)
	body.sternum=hip*(chest*Vector3(0.,.348,-.018))
	var points:=body.joints
	points.append(hip*Vector3(0.,.027,0.))
	points.append(hip*(chest*Vector3(0.,.38,-.014)))
	points.append(hip*(skull+m.head*Vector3(0.,.047,-.034)))
	points.append(hip*(skull+m.head*Vector3(0.,.13,-.034)))
	# Each side contributes shoulder, elbow, wrist, grip, hip, knee,
	# ankle and toe. A raised foot stays hittable throughout a stride.
	for i in 2:
		var sign_x:=float(i*2-1)
		var shoulder:=chest*Vector3(.208*sign_x,.465,0.)
		var grip:Transform3D=m.hands[i]
		var offset:=grip.basis*Vector3(sign_x*.034,0.,.077)
		var wrist:=_limb(points,hip,shoulder,grip.origin+offset,m.poles[i],.308,.264)
		points.append(hip*(wrist-offset))
		if i==0 and body.shield:
			body.hand=hip*Transform3D(grip.basis,wrist-offset)
		var start:=m.pelvis*Vector3(sign_x*.092,0.,0.)
		var ankle:=_limb(points,hip,start,m.feet[i].origin,m.knees[i],.448,.442)
		points.append(hip*(ankle+m.feet[i].basis*Vector3(0.,-.027,-.146)))
	_bodies[f.uid]=body
	return body

## Nearest non-negative entry along a unit ray. The cylinder is finite and
## capped with two hemispheres. Handle origins inside and rays along the axis.
static func capsule(origin:Vector3,dir:Vector3,a:Vector3,b:Vector3,radius:float)->float:
	var ab:=b-a
	var m:=origin-a
	var length_sq:=ab.length_squared()
	var ma:=m.dot(ab)
	var da:=dir.dot(ab)
	var md:=m.dot(dir)
	var sq:=radius*radius
	var point:=a
	if length_sq>.000001:
		if (m-ab*clampf(ma/length_sq,0.,1.)).length_squared()<=sq:return 0.
		var aa:=length_sq-da*da
		var bb:=length_sq*md-ma*da
		var cc:=length_sq*(m.length_squared()-sq)-ma*ma
		var det:=bb*bb-aa*cc
		if aa>.0000001:
			if det<0.:return INF
			var enter:=(-bb-sqrt(det))/aa
			var y:=ma+da*enter
			if y>=0. and y<=length_sq:return enter if enter>=0. else INF
			if y>0.:point=b
		elif ma>0.:point=b
	m=origin-point
	var outer:=m.length_squared()-sq
	if outer<=0.:return 0.
	md=m.dot(dir)
	if md>=0.:return INF
	var h:=md*md-outer
	return -md-sqrt(h) if h>=0. else INF

func _part(origin:Vector3,dir:Vector3,a:Vector3,b:Vector3,r:float,zone:String)->void:
	var t:=capsule(origin,dir,a,b,r)
	if t>=_depth:return
	var point:=origin+dir*t
	var normal:=point-Geometry3D.get_closest_point_to_segment(point,a,b)
	_depth=t
	_normal=normal.normalized() if normal.length_squared()>.000001 else -dir
	_zone=zone

func _plate(origin:Vector3,dir:Vector3,body:Shape)->void:
	# The viewing port is a real hole. A precise shot can pass through it.
	var local:=body.hand.affine_inverse()
	var start:=local*origin
	var delta:=local.basis*dir
	var hit=PLATE.intersects_segment(start,start+delta*_depth)
	if hit==null:return
	if absf(delta.z)>.00001:
		var window:=start+delta*((-.13-start.z)/delta.z)
		if WINDOW.has_point(Vector2(window.x,window.y)):return
	_depth=start.distance_to(hit)
	_normal=body.hand.basis*Space.box_normal(PLATE,hit,delta)
	_zone="shield"

func _intersect(origin:Vector3,dir:Vector3,body:Shape)->void:
	var j:=body.joints
	var thick:=.021 if body.large else 0.
	if body.shield:_plate(origin,dir,body)
	var waist:=j[0].lerp(j[1],.52)
	_part(origin,dir,j[0],waist,.182+thick,"body")
	_part(origin,dir,waist,j[1],.204+thick,"body")
	_part(origin,dir,j[1],j[2],.09+thick,"body")
	var local:=body.head.inverse()
	var start:=local*origin
	var delta:=local.basis*dir
	var head_hit=HELM.intersects_segment(start,start+delta*_depth)
	if head_hit!=null:
		var gap:=start.distance_to(head_hit)
		if gap<_depth:
			_depth=gap
			_normal=body.head.basis*Space.box_normal(HELM,head_hit,delta)
			_zone="head"
	# A supporting arm in front of the vest must not turn a centre-mass hit
	# into a glancing arm hit, or let the player bypass frontal protection.
	if _zone!="":return
	for i in [4,12]:
		_part(origin,dir,j[i],j[i+1],.086+thick,"arm")
		_part(origin,dir,j[i+1],j[i+2],.071+thick*.7,"arm")
		_part(origin,dir,j[i+2],j[i+3],.06+thick*.3,"arm")
		_part(origin,dir,j[i+4],j[i+5],.109+thick,"leg")
		_part(origin,dir,j[i+5],j[i+6],.086+thick*.6,"leg")
		_part(origin,dir,j[i+6],j[i+7],.059+thick*.45,"leg")

## Both the camera ray and the bore ray use this nearest-surface test.
## Swept bounding spheres keep pose sampling out of the common empty ray.
func trace(space:Space,foes:Array,origin:Vector3,end:Vector3)->Dictionary:
	var result:=space.cast(origin,end)
	if not space.rolling.is_empty():space.trace_machines(origin,result)
	var dir:=(end-origin).normalized()
	_depth=origin.distance_to(result.point)
	result.target=-1
	result.uid=-1
	# Staff share the same two rays as armed people and cover. They may
	# stop a bullet, but never become a lock, a special target or a score.
	for i in foes.size()+bystanders.size():
		var staff:=i>=foes.size()
		var f:Dictionary=bystanders[i-foes.size()] if staff else foes[i]
		if f.hp<=0.:continue
		var to:Vector3=f.pos+Vector3.UP*.91-origin
		var along:=to.dot(dir)
		if along< -1.27 or along>_depth+1.27:continue
		if (to-dir*along).length_squared()>1.27*1.27:continue
		_zone=""
		_intersect(origin,dir,pose(f))
		if _zone=="":continue
		if result.has("airframe"):result.erase("airframe")
		if result.has("machine"):
			result.erase("machine")
			result.erase("turret")
		result.target=-1 if staff else i
		result.uid=f.uid
		result.point=origin+dir*_depth
		result.normal=_normal
		result.zone=_zone
		result.material="shield" if _zone=="shield" else "flesh"
	return result
