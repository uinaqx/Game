## godot --headless --path game --script ../tests/river_art.gd
## The moving channel scenery must leave the course, shots and dock clear.
extends SceneTree
const Boat=preload("res://crossing/skiff.gd")
var checks:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func verify(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(message)

func clear_ray(triangles:PackedVector3Array,a:Vector3,b:Vector3)->bool:
	for k in range(0,triangles.size(),3):
		if Geometry3D.segment_intersects_triangle(a,b,triangles[k],triangles[k+1],triangles[k+2])!=null:
			return false
	return true

func surface(node:MeshInstance3D)->PackedVector3Array:
	var faces:=node.global_transform*node.mesh.get_faces()
	for child in node.get_children():
		if child is MeshInstance3D:
			faces.append_array(child.global_transform*child.mesh.get_faces())
	return faces

func check_route(b:Boat)->void:
	var v:=b.view
	var barrier:=PackedVector3Array()
	var indoor:=PackedVector3Array()
	for p in v._props:
		if p.s==544. and absf(p.node.rotation.y-v.heading(544.))<.001:
			barrier.append_array(surface(p.node))
		if p.s in [934.,998.,1014.] and p.node.get_child_count()>0:
			indoor.append_array(surface(p.node))
	verify(not barrier.is_empty() and not indoor.is_empty(),"Channel structures registered")
	for lane:float in [-b.WIDTH,.0,b.WIDTH]:
		var from:=v.path(514.,lane,6.)
		for edge:float in [-1.,1.]:
			var g:Array=b.GAPS[7]
			verify(clear_ray(barrier,from,v.path(g[0],g[1]+g[2]*edge,2.76)),"Visible edges of the 561 m opening")
		verify(clear_ray(barrier,v.path(536.,lane,1.9),v.path(552.,lane,1.9)),"Clear hull along both channel edges")
	var last_height:=.0
	for point:float in [733.,745.,775.,811.,834.]:
		b.seek_gallery(point)
		var low:=v._flood.position.y+v._flood.get_aabb().position.y
		verify(low>=6.59 and low>=last_height,"Intake gate clears the gun lane")
		verify(v._flood.is_visible_in_tree(),"Gate rendered during approach")
		last_height=low
		if point>752. and point<800.:
			var marker:=v.frame(v.THRESHOLD)*Vector3(0.,16.774,3.017)
			verify(clear_ray(surface(v._intake_hook),b.cannon.camera_origin,marker),"04 fascia unobstructed")
		var gate:=surface(v._flood)
		for unit:Dictionary in b.cannon.units:
			if unit.on and unit.s>=829. and unit.s>point and unit.s-point<114.:
				verify(clear_ray(gate,b.cannon.camera_origin,unit.aim),"Sight through the opening floodgate")
	verify(last_height>14.0,"Entrance gate fully housed")
	# Sample deck-gun positions on both sides of the high vent well,
	# including the far shot past the starboard outfalls at the tank.
	for point:float in [879.,914.,943.,971.,998.]:
		b.seek_gallery(point)
		for unit:Dictionary in b.cannon.units:
			if not unit.on or unit.kind==1 or unit.s<=point or unit.s-point>113.:continue
			verify(clear_ray(indoor,b.cannon.camera_origin,unit.aim),"Clear gun sight to %s from %s"%[unit.s,point])
			verify(clear_ray(indoor,b.cannon.pivot,unit.aim),"Clear barrel to %s from %s"%[unit.s,point])

func run()->void:
	var vp:=SubViewport.new()
	root.add_child(vp)
	var cam:=Camera3D.new()
	vp.add_child(cam)
	var b:=Boat.new()
	vp.add_child(b)
	b.setup(cam,0,0,0)
	for q in 4:
		b.done=false
		b.failed=false
		b.refresh_detail(q)
		var v:=b.view
		b.seek_gallery(0.)
		var neutral:=v._leaves[0].basis
		verify(neutral.is_equal_approx(Basis.IDENTITY),"Bridge leaves start together")
		b.seek_gallery(15.)
		var partial:=v._leaves[0].basis
		v.update(b,.0)
		verify(partial==v._leaves[0].basis and partial!=neutral,"Pause freezes the lifting bridge")
		b.seek_gallery(32.)
		for leaf in v._leaves:
			var opened:=leaf.transform*leaf.get_aabb()
			verify(opened.end.x< -8.45 or opened.position.x>8.45,"Bridge leaves clear at full travel")
		check_route(b)
		b.seek_gallery(915.)
		var angle:=v._fans[0].rotation.z
		v.update(b,.05)
		verify(angle!=v._fans[0].rotation.z,"Impellers follow simulation time")
		b.seek_gallery(985.)
		verify(v._spill.get_shader_parameter(&"pressure")==v._water.get_shader_parameter(&"pressure"),"Stream pressure matches the foam contact")
		b.seek_gallery(1086.)
		var stowed:=v._plank.position.z
		var bottom:=v._shutter.position.y
		b.seek_gallery(1104.)
		var middle:=v._shutter.position.y
		b.seek_gallery(1120.)
		var upper:=v._shutter.position.y+v._shutter.get_aabb().position.y
		verify(bottom<middle and middle<upper and upper>=9.236,"04 clears 7.2 m above the loading apron")
		# Play the actual deceleration against the mooring. A gallery jump
		# alone does not perform the pilot's final centring manoeuvre.
		b.done=false
		b.failed=false
		b.seek_gallery(1111.)
		for tick in 240:
			b.tick(1./60.)
			if b.done:break
		var nose:=v._hull.global_transform*Vector3(.0,.764,-3.58)
		var boarding:=v._plank.to_local(nose)
		verify(b.done and v._plank.position.z>stowed+1.1,"Gangplank extended")
		verify(absf(boarding.x)<.45 and absf(boarding.z-1.23)<.11,"Bow aligned with boarding plate")
		verify(v._shutter.is_visible_in_tree() and not v._leaves[0].is_visible_in_tree(),"Hidden upstream structures")
	vp.free()
	print("River art ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
