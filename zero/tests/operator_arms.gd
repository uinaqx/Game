## Inspect the shipped joint-space meshes, including both weapon detail levels.
## godot --headless --path game --script ../tests/operator_arms.gd
extends SceneTree

const Operator = preload("res://cast/operator.gd")
const BODY = 23
const MAGAZINE = 24
const SLIDE = 25
const SHIELD = 26
var checks := 0
var errors := 0

func check(condition:bool, note:String) -> void:
	checks += 1
	if not condition:
		errors += 1
		if errors <= 10:
			push_error(note)

func aperture(vertices:PackedVector3Array, indices:PackedInt32Array, x:float, y:float) -> bool:
	var start := Vector3(x,y,-.3)
	var end := Vector3(x,y,.1)
	for k in range(0,indices.size(),3):
		var hit = Geometry3D.segment_intersects_triangle(start,end,
			vertices[indices[k]],vertices[indices[k+1]],vertices[indices[k+2]])
		if hit != null:
			return false
	return true

func inspect(mesh:Mesh, item:String) -> int:
	check(mesh.get_surface_count()==1,item+" needs one surface")
	var arrays := mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var pairs:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pieces := {}
	for i in vertices.size():
		var pair := pairs[i]
		var joint := roundi(pair.x)
		check(pair.is_equal_approx(Vector2(joint,joint)),item+" rigid binding")
		if not pieces.has(joint):
			pieces[joint] = AABB(vertices[i],Vector3.ZERO)
		pieces[joint] = pieces[joint].expand(vertices[i])
	for k in range(0,indices.size(),3):
		var a := pairs[indices[k]]
		check(a==pairs[indices[k+1]] and a==pairs[indices[k+2]],item+" torn triangle")
	if item=="shield":
		check(pieces.keys()==[SHIELD],"shield hand")
		for x in [-.112,.0,.112]:
			for y in [.214,.249,.284]:
				check(aperture(vertices,indices,x,y),"blocked sightline")
		for point in [Vector2(.14,.249),Vector2(.032,.16),Vector2(-.067,.33)]:
			check(not aperture(vertices,indices,point.x,point.y),"missing sight frame")
		return indices.size()/3
	if item=="knife":
		check(pieces.keys()==[BODY],"blade hand")
		check(vertices.has(Vector3(0,.271,0)),"missing blade tip socket")
		return indices.size()/3
	var complete := pieces.has(BODY) and pieces.has(MAGAZINE) and pieces.has(SLIDE) and pieces.size()==3
	check(complete,item+" moving parts")
	if not complete:
		return indices.size()/3
	var rifle := item=="rifle"
	var magazine:AABB = pieces[MAGAZINE]
	var slide:AABB = pieces[SLIDE]
	var mag_center := Vector3(0,-.083,-.113) if rifle else Vector3(0,-.071,.01)
	check(magazine.has_point(mag_center),item+" magazine grip")
	check(magazine.end.y>.01,item+" full length magazine")
	if rifle:
		check(slide.has_point(Vector3(.033,.067,-.048)),"rifle charging handle")
	else:
		check(slide.size.z>.19 and slide.end.y>.086,"pistol slide and sights")
	# Average the front rings. The centre of the aperture is the muzzle
	# socket, not a vertex. The slide must leave this socket stationary.
	var front:float = pieces[BODY].position.z
	var ring := Vector3.ZERO
	var count := 0
	for i in vertices.size():
		if pairs[i].x==BODY and absf(vertices[i].z-front)<.0003:
			ring += vertices[i]
			count += 1
	var socket := Vector3(0,.069,-.601) if rifle else Vector3(0,.066,-.168)
	check(count>=6 and (ring/count).distance_to(socket)<.0003,item+" muzzle ring")
	return indices.size()/3

func _initialize() -> void:
	for item in ["rifle","pistol","knife"]:
		var full := inspect(load(Operator.WEAPONS[item]),item)
		var low := inspect(load(Operator.LOW_WEAPONS[item]),item)
		check(low<full*.4,item+" mobile reduction")
		print(item," triangles ",full," / ",low)
	print("shield triangles ",inspect(load(Operator.BARRIER),"shield"))
	print("Equipment mesh checks ",checks,", failures ",errors)
	quit(1 if errors else 0)
