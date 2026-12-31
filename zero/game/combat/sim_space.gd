## Each site uses its own metre-scale survey. Navigation and threat
## selection use XZ footprints. Firing uses the three-dimensional surfaces.
extends RefCounted

const R:=.39
const SKIN:=.001
const INF_COST:=1.e6
const GRAPH_FILE:="res://combat/inspection_graph.res"
var used_bake:=false
var approach
var joined_entry:=-1
var bounds:Rect2
var floor_area:Rect2
var blocks:Array[Rect2]=[]
var solids:Array[Rect2]=[]
var high:Array[Rect2]=[]
var low:Array[Rect2]=[]
var _low_heights:=PackedFloat32Array()
var _boxes:Array[AABB]=[]
# A scene may supply a static accelerator for irregular cover.
var _hulls:TriangleMesh
var _hull_surfaces:=PackedStringArray()
# Hull and turret are sampled on the simulation clock. They live outside
# the navigation survey and must not occlude a cast *to* the turret.
var rolling:Array[AABB]=[]
var airborne:=false
var flight_frame:=Transform3D.IDENTITY
const CABIN:=[AABB(Vector3(-1.18,.9,-3.4),Vector3(2.36,2.33,5.89)),
	AABB(Vector3(-.76,1.11,2.45),Vector3(1.52,1.63,1.37)),
	AABB(Vector3(-2.58,1.,-1.91),Vector3(5.16,.71,2.23))]
var _surface:Array[String]=[]
var _holes:Array[Rect2]=[]
var _water:=-INF
var corners:=PackedVector3Array()
var costs:Array[PackedFloat32Array]=[]
var _to_end:=PackedFloat32Array()

func _init(layout:Dictionary,allow_baked:bool=true) -> void:
	joined_entry=layout.get("arrival",-1)
	bounds=layout.bounds
	floor_area=layout.get("walk_bounds",bounds).grow(-R-SKIN)
	_holes.assign(layout.get("holes",[]))
	_water=layout.get("water_level",-INF)
	if is_finite(_water):
		# A berth may contain several navigation rows and a solid boat.
		# Only the perimeter has a coping, not every subdivision.
		for hole in _holes:_rim("coping",hole,.087,_water-.012)
		# Match the open strip of lockport.sea beyond the seaward rail.
		# No second coping, and no imaginary deck at y=0 over this water.
		if layout.get("sector",false):_holes.append(Rect2(-75.,10.,150.,48.))
	if layout.has("hulls") and layout.hulls.has("faces"):
		_hulls=layout.hulls.faces
		_hull_surfaces=layout.hulls.materials
	for item in layout.blocks:
		var box:Rect2=item.rect
		blocks.append(box)
		solids.append(box.grow(R))
		var h:=float(item.h)
		var kind:=str(item.get("type","wall"))
		var solid:=AABB(Vector3(box.position.x,0.,box.position.y),Vector3(box.size.x,h,box.size.y))
		if _hulls and item.has("cabin"):
			# Navigation uses the bumper outline, the two cover heights
			# inform AI, and the shot itself meets the inclined surface.
			high.append(item.cabin)
			low.append(item.hood)
			_low_heights.append(item.lip)
			continue
		if kind=="road":
			# Low concrete dividers have a wide foot and a narrower breast.
			_add_box(kind,solid.position,Vector3(solid.size.x,.29,solid.size.z))
			solid.position+=Vector3(.036,0.,solid.size.z*.235)
			solid.size=Vector3(solid.size.x-.072,h,solid.size.z*.53)
		if kind=="pit":
			# Keep the whole footprint for movement, melee and cover. A
			# projectile sees only the four guard walls around the shaft.
			if not _open(box.get_center()):_holes.append(box)
			_rim(kind,box,h,-3.7)
		elif not (is_finite(_water) and kind in ["berth","spill","lock"] and _open(box.get_center())):
			_add_box(kind,solid.position,solid.size)
		if float(item.h)>=1.4:high.append(box)
		else:
			low.append(box)
			_low_heights.append(h)
	if layout.get("stealth",false):
		_add_box("wall",Vector3(-14.,.0,-53.),Vector3(.64,7.,65.))
		_add_box("wall",Vector3(13.5,.0,-53.),Vector3(.71,4.,65.))
		_add_box("wall",Vector3(-14.,.0,-51.65),Vector3(28.,7.1,1.15))
		if joined_entry==1:
			for x:float in [-14.,1.85]:_add_box("wall",Vector3(x,.0,11.62),Vector3(12.15,12.58,7.59))
			_add_box("wall",Vector3(-1.85,4.7,11.62),Vector3(3.7,7.88,7.59))
		else:_add_box("wall",Vector3(-14.,.0,11.62),Vector3(28.,12.58,.7))
	elif layout.get("sector",false):
		var h:=float(layout.get("ceiling",12.))
		var z:=bounds.position.y-.96
		var depth:=float(layout.get("wall_z",bounds.end.y+3.5))-z
		var x:=bounds.end.x+.80
		var top:=h if h>0. else 9.
		for edge in [-x-.5,x]:_add_box("wall",Vector3(edge,.0,z),Vector3(.5,top,depth))
		_add_box("wall",Vector3(-x,.0,z-.5),Vector3(x*2.,top,.5))
		if is_finite(_water):
			# The lock opens onto the harbour. Only the piers and railing
			# intercept a shot from the extended landing.
			for edge in [-x,6.]:_add_box("wall",Vector3(edge,.0,z+depth),Vector3(x-6.,top,.5))
			for y in [.49,1.1]:
				if joined_entry==12:
					for rail_x:float in [-6.037,1.864]:_add_box("steel",Vector3(rail_x,y,9.427),Vector3(4.173,.06,.068))
				else:_add_box("steel",Vector3(-6.037,y,9.427),Vector3(12.074,.06,.068))
			for j in 7:
				if j!=3 or joined_entry!=12:_add_box("steel",Vector3(j*2.-6.033,.0,9.427),Vector3(.066,1.13,.068))
		elif joined_entry>=0:
			var gap:=2.13 if joined_entry==14 else 1.73 if joined_entry==9 else 1.34
			var header:=4.89 if joined_entry==14 else 3.58 if joined_entry==9 else 3.14
			for edge:float in [-x,gap]:_add_box("wall",Vector3(edge,.0,z+depth),Vector3(x-gap,top,.5))
			_add_box("wall",Vector3(-gap,header,z+depth),Vector3(2.*gap,top-header,.5))
		else:_add_box("wall",Vector3(-x,.0,z+depth),Vector3(x*2.,top,.5))
		if h>0.:_add_box("ceiling",Vector3(-x,h,z),Vector3(2.*x,.5,depth))
	elif layout.has("deck"):_architecture(layout.deck,layout.get("second",false))
	for box:AABB in layout.get("fenders",[]):_add_box("concrete",box.position,box.size)
	if allow_baked:
		var path:=table_path(layout)
		if path!="" and ResourceLoader.exists(path):used_bake=_read_table(path)
	if not used_bake:_graph()

func footprint()->PackedFloat32Array:
	var out:=PackedFloat32Array([floor_area.position.x,floor_area.position.y,floor_area.end.x,floor_area.end.y])
	for r in solids:
		out.append(r.position.x);out.append(r.position.y)
		out.append(r.end.x);out.append(r.end.y)
	return out
static func table_path(layout:Dictionary)->String:
	if layout.get("shutter",false):return "res://front/routes_16_closed.res"
	if layout.get("operation",false):return "res://front/routes_%02d.res"%int(layout.site)
	if layout.get("stealth",false):return GRAPH_FILE
	if not layout.has("deck") or not layout.has("second"):return ""
	var id:=int(layout.deck)+(6 if layout.second else 0)
	if id<0 or id>=12:return ""
	return "res://combat/garrison_%02d.res"%id

func _read_table(path:String)->bool:
	# A modified layout must never inherit paths through a moved obstacle.
	var table:=load(path) as Resource
	if not table or table.get_meta(&"survey",null)!=footprint():return false
	var points:PackedVector3Array=table.get_meta(&"nodes",PackedVector3Array())
	var values:PackedFloat32Array=table.get_meta(&"dist",PackedFloat32Array())
	var count:=points.size()
	if count==0 or count*count!=values.size():return false
	corners=points
	_to_end.resize(count)
	for i in count:costs.append(values.slice(i*count,(i+1)*count))
	return true

func _add_box(material:String,at:Vector3,size:Vector3)->void:
	_boxes.append(AABB(at,size))
	_surface.append(material)

func _open(p:Vector2)->bool:
	for hole in _holes:
		if hole.has_point(p):return true
	return false

func _rim(material:String,hole:Rect2,top:float,base:float)->void:
	var width:=minf(.165,.25*minf(hole.size.x,hole.size.y))
	for x:float in [hole.position.x,hole.end.x-width]:
		_add_box(material,Vector3(x,base,hole.position.y),Vector3(width,top-base,hole.size.y))
	for z:float in [hole.position.y,hole.end.y-width]:
		_add_box(material,Vector3(hole.position.x+width,base,z),Vector3(hole.size.x-width*2.,top-base,width))

## Main walls from hall.gd / quay.gd. They stand beyond movement bounds.
## A miss across the open water stays a miss, even at the navigation edge.
func _architecture(deck:int,second:bool)->void:
	var w:=bounds.end.x
	if deck in [1,3,5]:
		var h:=10.32 if deck==5 else (13.17 if deck==3 else 11.73)
		w+=2.77
		_add_box("wall",Vector3(-w-.5,0.,-29.),Vector3(.5,h,46.))
		_add_box("wall",Vector3(w,0.,-29.),Vector3(.5,h,46.))
		_add_box("wall",Vector3(-w,0.,-29.42),Vector3(2.*w,h,.5))
		if joined_entry in [0,2,4]:
			for edge:float in [-w,1.23]:_add_box("wall",Vector3(edge,0.,17.82),Vector3(w-1.23,h,.5))
			_add_box("wall",Vector3(-1.23,3.1,17.82),Vector3(2.46,h-3.1,.5))
		else:_add_box("wall",Vector3(-w,0.,17.82),Vector3(2.*w,h,.5))
		_add_box("ceiling",Vector3(-w,h,-29.5),Vector3(2.*w,.5,47.))
	elif deck==0:
		_add_box("wall",Vector3(-14.,0.,-30.),Vector3(28.,7.2,1.76))
		_add_box("wall",Vector3(-14.44,0.,-29.),Vector3(.5,12.,47.))
		_add_box("wall",Vector3(-22.,0.,17.59),Vector3(35.5,8.5,.5))
	elif deck==2:
		_add_box("wall",Vector3(-12.5,0.,-30.),Vector3(25.,7.,.95))
		if joined_entry==11:
			for edge:float in [-12.,2.22]:_add_box("wall",Vector3(edge,0.,17.68),Vector3(9.78,5.5,3.1))
			_add_box("wall",Vector3(-2.22,5.23,17.68),Vector3(4.44,3.,.5))
		else:_add_box("wall",Vector3(-12.,0.,17.68),Vector3(24.,12.,.5))
	elif deck==4:
		_add_box("wall",Vector3(-12.,0.,-29.57),Vector3(23.,15.7,.5))
		_add_box("wall",Vector3(-12.,0.,17.16),Vector3(23.,15.7,.5))
		_add_box("wall",Vector3(-12.04,0.,-29.),Vector3(.5,26.,46.))
		_add_box("glass",Vector3(10.31,.24,-28.65),Vector3(.06,.864,45.3))
	if second and deck in [2,4]:
		var side:=19.18 if deck==2 else 14.78
		var top:=23.27 if deck==2 else 13.252
		_add_box("wall",Vector3(-side-.5,0.,-33.),Vector3(.5,top,54.))
		_add_box("wall",Vector3(side,0.,-33.),Vector3(.5,top,54.))
		_add_box("ceiling",Vector3(-side,top,-34.),Vector3(2.*side,1.,56.))

## The nearest plane of the struck box, including stable corner ties.
static func box_normal(box:AABB,point:Vector3,dir:Vector3)->Vector3:
	var d:=point-box.get_center()
	var margin:=box.size*.5-d.abs()
	var axis:=margin.min_axis_index()
	var normal:=Vector3.ZERO
	normal[axis]=signf(d[axis])
	if normal.is_zero_approx() or normal.dot(dir)>0.:return -dir.normalized()
	return normal

## Returns a point ON the surface for tracers, sparks and persistent marks.
## A clear segment ends at b with zone="miss" and no contact normal.
func cast(a:Vector3,b:Vector3)->Dictionary:
	var d:=b-a
	var point:=b
	var normal:=Vector3.ZERO
	var material:="air"
	var zone:="miss"
	var best:=d.length_squared()
	if a.y>0. and b.y<=0.:
		var floor_point:=a+d*(a.y/-d.y)
		if absf(floor_point.x)<=maxf(16.,bounds.end.x) and floor_point.z>=bounds.position.y-4. and floor_point.z<=(approach.threshold_z if approach else maxf(18.,bounds.end.y)) and not _open(flat(floor_point)):
			point=floor_point
			normal=Vector3.UP
			best=a.distance_squared_to(point)
			material="floor"
			zone="floor"
	if a.y>_water and b.y<=_water and zone=="miss":
		var sea_point:=a+d*((a.y-_water)/-d.y)
		if _open(flat(sea_point)):
			point=sea_point
			normal=Vector3.UP
			best=a.distance_squared_to(point)
			material="water"
			zone="floor"
	for i in _boxes.size():
		var box:=_boxes[i]
		var contact=box.intersects_segment(a,point)
		if contact==null:continue
		var dist:=a.distance_squared_to(contact)
		if dist>best:continue
		point=contact
		normal=box_normal(box,point,d)
		best=dist
		material=_surface[i]
		zone="cover"
	if _hulls:
		var profile:=_hulls.intersect_segment(a,point)
		if not profile.is_empty():
			if approach and maxf(a.z,profile.position.z)>approach.threshold_z-2.8:
				var near:Dictionary=approach.arms.route.cast(a,profile.position)
				if near.zone!="miss":return near
			return {"point":profile.position,"normal":profile.normal,"zone":"cover",
				"material":_hull_surfaces[profile.face_index],"exact":true}
	if approach and maxf(a.z,point.z)>approach.threshold_z-2.8:
		var physical:Dictionary=approach.arms.route.cast(a,point)
		if physical.zone!="miss":return physical
	return {"point":point,"normal":normal,"zone":zone,"material":material}

func trace_machines(origin:Vector3,nearest:Dictionary)->void:
	var dir:Vector3=nearest.point-origin
	for i in rolling.size():
		var box:=rolling[i]
		var contact=box.intersects_segment(origin,nearest.point)
		if contact==null:continue
		nearest.point=contact
		nearest.normal=box_normal(box,contact,dir)
		nearest.zone="cover"
		nearest.material="steel"
		nearest.machine=i/2
		nearest.turret=i%2==1
	if not airborne:return
	var local:=flight_frame.inverse()
	var start:=local*origin
	for box in CABIN:
		var p=box.intersects_segment(start,local*nearest.point)
		if p==null:continue
		nearest.point=flight_frame*p
		nearest.normal=flight_frame.basis*box_normal(box,p,local.basis*dir)
		nearest.zone="cover"
		nearest.material="steel"
		nearest.erase("machine")
		nearest.erase("turret")
		nearest.airframe=true

static func flat(at:Vector3) -> Vector2:
	return Vector2(at.x,at.z)

## Earliest intersection fraction of a horizontal segment. INF means clear.
## Compute in 2D instead of per-frame physics queries so a headless replay and
## a phone have precisely the same ballistic tests.
static func entry(a:Vector3,b:Vector3,rect:Rect2) -> float:
	var d:=b-a
	var lo:=0.
	var hi:=1.
	if absf(d.x)<.00001:
		if a.x<rect.position.x or a.x>rect.end.x:return INF
	else:
		var x0:=(rect.position.x-a.x)/d.x
		var x1:=(rect.end.x-a.x)/d.x
		lo=maxf(lo,minf(x0,x1));hi=minf(hi,maxf(x0,x1))
		if lo>hi:return INF
	if absf(d.z)<.00001:
		if a.z<rect.position.y or a.z>rect.end.y:return INF
	else:
		var z0:=(rect.position.y-a.z)/d.z
		var z1:=(rect.end.y-a.z)/d.z
		lo=maxf(lo,minf(z0,z1));hi=minf(hi,maxf(z0,z1))
		if lo>hi:return INF
	return lo

func can_run(a:Vector3,b:Vector3) -> bool:
	for rect in solids:
		if entry(a,b,rect)<=1.:return false
	return true

func can_cut(a:Vector3,b:Vector3) -> bool:
	for rect in blocks:
		if entry(a,b,rect)<=1.:return false
	return true

func can_shoot(a:Vector3,b:Vector3) -> bool:
	if approach and maxf(a.z,b.z)>approach.threshold_z-.85:
		var height:=Vector3.UP*1.37
		if cast(a+height,b+height).zone!="miss":return false
	for rect in high:
		if entry(a,b,rect)<=1.:return false
	return true

func first_hit(a:Vector3,b:Vector3,rush:bool=false) -> Vector3:
	var t:=1.
	for rect in (solids if rush else high):
		t=minf(t,entry(a,b,rect))
	var point:=a.lerp(b,maxf(t-.0004,0.))
	if rush:
		# Clip at the outer wall along the original heading, not diagonally.
		var v:=point-a
		var scale:=1.
		if absf(v.x)>.0001:
			var x:=floor_area.position.x if v.x<0. else floor_area.end.x
			scale=minf(scale,(x-a.x)/v.x)
		if absf(v.z)>.0001:
			var z:=floor_area.position.y if v.z<0. else floor_area.end.y
			scale=minf(scale,(z-a.z)/v.z)
		point=a+v*clampf(scale,0.,1.)
	return point

func low_near(at:Vector3) -> bool:
	for rect in low:
		if rect.grow(1.4).has_point(flat(at)):return true
	return false

## Only waist-high obstacles shelter the torso. The training curb
## is a boundary marker and does not stop incoming fire.
func crouchable(at:Vector3)->bool:
	var p:=flat(at)
	for i in low.size():
		if _low_heights[i]>=.81 and low[i].grow(1.4).has_point(p):return true
	return false

## Returns the actual lip where the tracer ends, or INF if it reaches its mark.
func shield_from(shooter:Vector3,at:Vector3) -> Vector3:
	var hit:=INF
	for i in low.size():
		if _low_heights[i]<.81:continue
		var rect:=low[i]
		if not rect.grow(1.4).has_point(flat(at)):continue
		hit=minf(hit,entry(shooter,at,rect))
	return shooter.lerp(at,hit) if hit<=1. else Vector3.INF

func clear(at:Vector3) -> bool:
	var p:=flat(at)
	if not floor_area.grow(.0001).has_point(p):return false
	for rect in solids:
		if rect.has_point(p):return false
	return true

## The room graph is immutable. Only the player's feet may leave its
## perimeter for the attached stairs. Patrols retain their authored beats.
func walker(at:Vector3,delta:Vector3)->Vector3:
	if approach and maxf(at.z,at.z+delta.z)>approach.threshold_z-1.89:
		return approach.advance_foot(at,delta,floor_area,solids)
	return slide(at,delta)

## Axis separation prevents corner pinning. Ordinary simulation steps move at
## most 0.32 m; bounded subdivisions also handle an exceptional shove.
func slide(at:Vector3,delta:Vector3) -> Vector3:
	var count:=maxi(1,ceili(maxf(absf(delta.x),absf(delta.z))/.35))
	var p:=flat(at)
	var v:=flat(delta)/float(count)
	for _n in count:
		p.x=clampf(p.x+v.x,floor_area.position.x,floor_area.end.x)
		for rect in solids:
			if rect.has_point(p):
				p.x=rect.position.x-SKIN if v.x>0. else rect.end.x+SKIN
		p.y=clampf(p.y+v.y,floor_area.position.y,floor_area.end.y)
		for rect in solids:
			if rect.has_point(p):
				p.y=rect.position.y-SKIN if v.y>0. else rect.end.y+SKIN
	return Vector3(p.x,0.,p.y)

## A compact visibility graph built once at the start of each engagement.
## Every corner already includes shoulder clearance. The all-pairs matrix
## means a newly exposed route has no repeated A* allocation in web builds.
func _graph() -> void:
	for rect in solids:
		var r:=rect.grow(.105)
		for x in [r.position.x,r.end.x]:
			for z in [r.position.y,r.end.y]:
				var p:=Vector3(x,0,z)
				if clear(p):corners.append(p)
	var n:=corners.size()
	_to_end.resize(n)
	for i in n:
		var row:=PackedFloat32Array()
		row.resize(n);row.fill(INF_COST);row[i]=0.
		for j in i:
			if can_run(corners[i],corners[j]):
				row[j]=corners[i].distance_to(corners[j])
				costs[j][i]=row[j]
		costs.append(row)
	for k in n:
		var via:=costs[k]
		for i in n:
			var row:=costs[i]
			var first:=row[k]
			if first>=INF_COST:continue
			for j in n:
				var test:=first+via[j]
				if test<row[j]:row[j]=test

func corner(a:Vector3,b:Vector3) -> Vector3:
	if can_run(a,b):return b
	for j in corners.size():
		_to_end[j]=corners[j].distance_to(b) if can_run(corners[j],b) else INF_COST
	var best:=INF_COST
	var next:=b
	for i in corners.size():
		var c:=corners[i]
		var d:=a.distance_to(c)
		if d+c.distance_to(b)>=best or d<.015 or not can_run(a,c):continue
		var row:=costs[i]
		for j in corners.size():
			var cost:=d+row[j]+_to_end[j]
			if cost<best:
				best=cost
				next=c
	return next
