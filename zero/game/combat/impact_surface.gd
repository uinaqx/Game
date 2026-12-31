## Presentation-only surface projection. Simulation contacts stay authoritative.
## The single-thread web build has no physics server. Index only the rigid
## cover triangles at the front of Shell, never the scenery, labels or skyline.
extends RefCounted

const Finish=preload("res://world/fabric.gd").Finish
const MAX_FACES:=12288
var _mesh:MeshInstance3D
var _indices:=0
var _source_id:=0
var _boxes:Array[AABB]=[]
var _hulls:TriangleMesh
var _sweep_ids:=PackedInt32Array()
var _types:Array[String]=[]
var _faces:TriangleMesh
var _paint:=PackedColorArray()
var _wet:=false
var _holes:Array[Rect2]=[]
var _water:=-INF
const RAIL:=["berth","spill","lock","pit"]
var _floor:=Rect2()
var _arena:=Rect2()
var interior:=false
var operation:=false

func load_map(layout:Dictionary,site:Node3D,level:int)->void:
	var count:=_indices
	_mesh=null
	_indices=0
	_holes.assign(layout.get("holes",[]))
	_water=layout.get("water_level",-INF)
	_boxes.clear()
	_types.clear()
	_hulls=layout.get("hulls",{}).get("faces")
	_sweep_ids.clear()
	var deck:int=layout.get("deck",1)
	var second:bool=layout.get("second",false)
	operation=layout.get("operation",false)
	interior=not operation and (deck in [1,3,5] or (second and deck!=0))
	_wet=layout.get("wet",false) if operation else not interior
	_arena=layout.get("bounds",Rect2())
	_floor=layout.get("impact_bounds",Rect2(-16.,-30.,32.,48.) if layout.has("deck") and deck>=0 else _arena)
	for block in layout.get("blocks",[]):
		var r:Rect2=block.rect
		_boxes.append(AABB(Vector3(r.position.x,0.,r.position.y),Vector3(r.size.x,block.h,r.size.y)))
		_types.append(block.get("type","wall"))
		if _hulls and block.has("cabin"):continue
		if not _holes.is_empty() and _types.back() in RAIL:continue
		_sweep_ids.append(_boxes.size()-1)
	if site and not operation:
		_mesh=site.get_node_or_null("Shell") as MeshInstance3D
		if _mesh and "fixture_indices" in site:_indices=site.fixture_indices
	var id:=_mesh.mesh.get_instance_id() if _mesh and _mesh.mesh else 0
	if id!=_source_id or count!=_indices:
		_faces=null
		_paint.clear()
		_source_id=id
	quality(level)

func quality(level:int)->void:
	if level==0:
		_faces=null
		_paint.clear()
		return
	if _faces or not is_instance_valid(_mesh) or not _mesh.mesh:return
	if _indices<3 or _indices>MAX_FACES*3:return
	var arrays:=_mesh.mesh.surface_get_arrays(0)
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if _indices>indices.size():return
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
	var points:=PackedVector3Array()
	points.resize(_indices)
	_paint.resize(_indices/3)
	for i in range(0,_indices,3):
		_paint[i/3]=colors[indices[i]] if not colors.is_empty() else Color(.46,.51,.54,.0)
		points[i]=vertices[indices[i]]
		points[i+1]=vertices[indices[i+1]]
		points[i+2]=vertices[indices[i+2]]
	var frame:=_mesh.global_transform
	if not frame.is_equal_approx(Transform3D.IDENTITY):points=frame*points
	_faces=TriangleMesh.new()
	if not _faces.create_from_faces(points):_faces=null

func _cover_near(p:Vector3)->int:
	for i in _boxes.size():
		if _boxes[i].grow(.052).has_point(p):return i
	return -1

func _face_of(box:AABB,p:Vector3)->Vector3:
	var d:Vector3=p-box.get_center()
	var gap:Vector3=((box.size*.5)-d.abs()).abs()
	var axis:=gap.min_axis_index()
	var n:=Vector3.ZERO
	n[axis]=1. if d[axis]>=.0 else -1.
	return n

func _material(type:String,p:Vector3)->String:
	match type:
		"glass","soft":return type
		"booth":return "glass" if p.y>1.16 and p.y<2.42 else "steel"
		"road","pillar","planter","wall","ceiling","concrete":return "concrete"
		_:return "steel"

func _finish(type:String,tint:Color)->String:
	match roundi(tint.a*255.):
		Finish.CAST:return "concrete"
		Finish.GLASS:return "glass"
		Finish.RUBBER,Finish.LEAF:return "soft"
		Finish.CAUTION:return "concrete" if type=="road" else "steel"
		_:return "steel"

# The collision survey has open lift wells and a separate waterline.
# Legacy FX without shot metadata may still report the old deck height.
func has_openings()->bool:return not _holes.is_empty()

func opening(at:Vector3,inset:float=.0)->bool:
	if _holes.is_empty():return false
	var point:=Vector2(at.x,at.z)
	for r in _holes:
		if r.grow(-inset).has_point(point):return true
	return false

func clearance(at:Vector3)->float:
	if not opening(at):return .0
	return _water if is_finite(_water) else -1.7

func aperture(at:Vector3,source:Vector3,report:Dictionary)->Dictionary:
	if _holes.is_empty() or at.y>1.21 or not opening(at,.166):return {}
	if report.get("target",-1)>=0:return {}
	var block:=_cover_near(at)
	var material:String=report.get("material",_types[block] if block>=0 else "floor")
	if material not in RAIL and material not in ["floor","water"]:return {}
	var dir:=source.direction_to(at)
	if dir.y>=-.008:return {}
	var level:=_water+.019 if is_finite(_water) else -1.42
	var strike:=at+dir*maxf(.0,(level-at.y)/dir.y)
	if not opening(strike):
		# Clip to the far side of the opening if the line hits a pier.
		for r in _holes:
			if r.has_point(Vector2(at.x,at.z)):
				var low:=Vector3(r.position.x,level-1.,r.position.y)
				var box:=AABB(low,Vector3(r.size.x,3.65-level,r.size.y))
				var exit=box.intersects_segment(strike,at)
				if exit is Vector3:strike=exit
				break
	# The floating cutter occupies part of the basin. Its gunwale extends
	# past the pilothouse collision box, in front of the simulated water.
	if is_finite(_water) and material in ["berth","floor","water"]:
		var solid:=sweep(source,strike)
		if not solid.is_empty():
			if _faces:return _project(solid,-dir,"cutter")
			return {"key":"steel","point":solid.position,"normal":solid.normal,"paint":Color("738086"),"stain":false}
	if not is_finite(_water) or strike.y>level+.01:return {"point":strike,"key":"void"}
	return {"point":strike,"key":"wet","normal":Vector3.UP,"stain":false,"paint":Color("617078")}

func _project(result:Dictionary,direction:Vector3,material:String)->Dictionary:
	var normal:Vector3=result.normal
	if normal.dot(direction)<.0:normal=-normal
	var paint:=_paint[result.face_index]
	var key:=_finish(material,paint)
	return {"key":key,"normal":normal,"point":result.position,
		"stain":key!="soft" and normal.dot(direction)>.075,"paint":Color(paint,1.)}

## If an oblique round barely catches a survey box, the real bevel may sit
## behind its plane. Trace along the incoming path, then along the face normal.
## Never stick a decal on an unconfirmed point in midair.
func contact(at:Vector3,source:Vector3,report:Dictionary)->Dictionary:
	if not _holes.is_empty():
		var opening_hit:=aperture(at,source,report)
		if not opening_hit.is_empty():return opening_hit
	var material:String=report.get("material","")
	var zone:String=report.get("zone","")
	var block:=_cover_near(at)
	var direction:=at.direction_to(source)
	if direction.is_zero_approx():direction=Vector3.BACK
	if zone=="floor" or material=="floor" or (at.y<.18 and block<0 and zone!="cover"):
		at.y=.005
		var visible:bool=_floor.has_point(Vector2(at.x,at.z)) or report.get("exact",false)
		return {"key":"wet" if _wet else "skip","normal":Vector3.UP,"point":at,"stain":visible,
			"paint":Color("617078") if _wet else Color("8b8b81")}
	if material.is_empty():
		if block>=0:material=_types[block]
		elif _arena.has_area() and (at.y>3. or not _arena.has_point(Vector2(at.x,at.z))):
			material="wall"
		else:return {}
	if material in ["shield","armor","flesh","air"]:return {}
	var normal:Vector3=report.get("normal",Vector3.ZERO)
	if normal.length_squared()<.01 or not normal.is_finite():
		normal=_face_of(_boxes[block],at) if block>=0 else direction
	else:normal=normal.normalized()
	if normal.dot(direction)<.0:normal=-normal
	var key:=_material(material,at)
	var paint:=Color("a5a39b") if key=="concrete" else Color("738086")
	var stain:bool=report.get("exact",false) and key!="soft"
	# Outdoor cover uses the same rectangular faces for art and ballistics.
	# Only leave holes on a verified face. The machinery inside a winch's
	# footprint, for example, may leave air directly behind the collision.
	if operation and not stain and zone=="cover" and block>=0 and material in ["case","steel","concrete","wall","container"]:
		var box:=_boxes[block]
		var gap:=box.size*.5-(at-box.get_center()).abs()
		var face:=normal.abs().max_axis_index()
		stain=absf(gap[face])<.005 and minf(gap[(face+1)%3],gap[(face+2)%3])>.12
	if _faces and block>=0:
		var result:=_faces.intersect_segment(at+direction*.16,at-direction*.66)
		if result.is_empty():result=_faces.intersect_segment(at+normal*.09,at-normal*.57)
		if not result.is_empty():return _project(result,direction,material)
	return {"key":key,"normal":normal,"point":at,"stain":stain,"paint":Color(paint,1.)}

func support_size(at:Vector3,axis:Basis,width:float)->float:
	if not _faces:return width
	for tangent in [axis.x,-axis.x,axis.y,-axis.y]:
		var p:Vector3=at+tangent*width*.35
		var hit:=_faces.intersect_segment(p+axis.z*.016,p-axis.z*.008)
		if hit.is_empty() or hit.normal.dot(axis.z)<.96:return width*.46
	return width

func sweep(from:Vector3,to:Vector3)->Dictionary:
	if _faces:return _faces.intersect_segment(from,to)
	# Cases and ricochets contact the same sloping hood as live fire.
	var best:=_hulls.intersect_segment(from,to) if _hulls else {}
	var dist:=INF if best.is_empty() else from.distance_squared_to(best.position)
	for i in _sweep_ids:
		var box:=_boxes[i]
		if box.has_point(from):continue
		var p=box.intersects_segment(from,to)
		if not p is Vector3:continue
		var d:=from.distance_squared_to(p)
		if d<dist:
			best={"position":p,"normal":_face_of(box,p)}
			dist=d
	return best
