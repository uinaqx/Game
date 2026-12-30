## Moving, hinged steel silhouettes. Rendering and both ballistic rays share
## the same local coordinates. Nothing registers in the gaps at the shoulders.
extends "res://combat/sim_targets.gd"

const Survey=preload("res://combat/range_plan.gd")
const PIVOT:=Vector3(0.,.247,-.039)
const STEM:=AABB(Vector3(-.047,.302,-.092),Vector3(.094,.395,.056))
const AXLE:=AABB(Vector3(-.228,.163,-.123),Vector3(.456,.168,.168))
const BODY_CENTER:=Vector3(0.,1.25,0.)
const HEAD_CENTER:=Vector3(0.,1.693,0.)
const NECK:=1.532
const RIM:=[
	Vector2(-.202,.697),Vector2(.202,.697),Vector2(.302,.804),Vector2(.302,1.371),
	Vector2(.187,1.515),Vector2(.143,1.515),Vector2(.143,1.786),Vector2(.097,1.843),
	Vector2(-.097,1.843),Vector2(-.143,1.786),Vector2(-.143,1.515),Vector2(-.187,1.515),
	Vector2(-.302,1.371),Vector2(-.302,.804)
]
var shut:=false
var contour:=PackedVector2Array(RIM)

static func panel(pos:Vector3,tilt:float)->Transform3D:
	var turn:=Basis(Vector3.RIGHT,tilt)
	return Transform3D(turn,pos+PIVOT-turn*PIVOT)

func pose(f:Dictionary)->Shape:
	var shape:=Shape.new()
	shape.sternum=f.panel*BODY_CENTER
	return shape

func trace(space:Space,foes:Array,origin:Vector3,end:Vector3)->Dictionary:
	var result:=space.cast(origin,end)
	result.target=-1
	result.uid=-1
	result.exact=true
	var ray:=end-origin
	if shut:
		var contact=Survey.SHUTTER.intersects_segment(origin,result.point)
		if contact!=null:
			result.point=contact
			result.normal=Space.box_normal(Survey.SHUTTER,contact,ray)
			# The gate retracts. A world-space bullet scar would hang in
			# the air once practice resumes, so only emit impact sparks.
			result.exact=false
			result.material="steel"
			result.zone="cover"
	var limit:=origin.distance_to(result.point)/maxf(.0001,ray.length())
	for i in foes.size():
		var f:Dictionary=foes[i]
		var frame:Transform3D=f.panel
		var n:=frame.basis.z
		var d:=n.dot(ray)
		if d>=-.00001:continue
		var t:=n.dot(frame.origin-origin)/d
		if t<0. or t>=limit:continue
		var point:=origin+ray*t
		var inv:=frame.inverse()
		var local:=inv*point
		if absf(local.x)>.34:continue
		var live:bool=f.hp>0.
		if not Geometry2D.is_point_in_polygon(Vector2(local.x,local.y),contour):
			if local.y>.79 or local.y<.11:continue
			# A trolley pin or stalk throws sparks but never awards a hit.
			var mount:=AXLE if local.y<.33 else STEM
			var clip=mount.intersects_segment(inv*origin,inv*result.point)
			if clip==null:continue
			point=frame*clip
			n=frame.basis*Space.box_normal(mount,clip,inv.basis*ray)
			t=origin.distance_to(point)/ray.length()
			live=false
		limit=t
		result.target=i if live else -1
		result.uid=f.uid if live else -1
		result.point=point
		result.normal=n
		result.zone=("head" if local.y>=NECK else "body") if live else "cover"
		result.material="armor"
		result.exact=true
		result.plate=true
	return result
