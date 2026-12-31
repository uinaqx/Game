## Godot --headless --path game --script ../tests/rear_clearance.gd
## Test the original entrance, the full width behind it, and contact with
## physical stops. Swapping presets must not invalidate a room or its bake.
extends SceneTree
const Layout=preload("res://world/layout.gd")
const Space=preload("res://combat/sim_space.gd")
const Plan=preload("res://combat/sim_plan.gd")
const RangeScene=preload("res://combat/range_scene.gd")
const RangePlan=preload("res://combat/range_plan.gd")
const Site=preload("res://world/location.gd")
var failed:=0
var total:=0
var id:=0

func check(ok:bool,reason:String)->void:
	total+=1
	if ok:return
	failed+=1
	if failed<20:printerr("FAIL ",id," ",reason)

func _initialize()->void:run.call_deferred()

func run()->void:
	for i in 14:
		id=i
		var l:=RangePlan.map() if id==12 else Layout.map(id)
		var s:=Space.new(l)
		var spawn:Vector3=l.spawn
		var back:=s.slide(spawn,Vector3.BACK*30.)
		check(spawn==Vector3(.0,.0,4.2 if id==12 else 4.),"unchanged start")
		check(s.clear(spawn+Vector3.BACK*1.89),"entrance camera")
		check(s.clear(back) and back.z-spawn.z>=(10. if id<6 else 4.5),"full retreat")
		check(s.can_run(back,spawn) and s.slide(back,spawn-back).distance_to(spawn)<.001,"return")
		var shot:=s.cast(back+Vector3.UP*.26,back+Vector3.UP*.26+Vector3.BACK*2.)
		check(shot.zone=="cover" and absf(shot.point.z-back.z-Space.R)<.003,"rear collision and stop coincide")
		if id==12:
			var room:=RangeScene.new()
			root.add_child(room)
			room.setup(id,3)
			check(room.quality==3,"training quality")
			var bake:Texture2D=room._ground.get_shader_parameter("lightmap")
			for mat in [room._paint,room._print,room._ground]:
				var atlas:Vector4=mat.get_shader_parameter("atlas")
				check(atlas.w==bake.get_height(),"training atlas height")
			room.free()
			continue
		check(s.used_bake and s.clear(l.exit),"baked routes and exit")
		check(s.first_hit(spawn,spawn+Vector3.BACK*32.,true).distance_to(back)<.002,"rush ends at visible stop")
		check(not s.clear(back+Vector3.BACK*.02),"no exit through wall")
		for side in [-1.,1.]:
			var edge:=s.slide(back,Vector3.RIGHT*side*35.)
			check(is_equal_approx(absf(edge.x),s.floor_area.end.x) and s.clear(edge),"walk to corner")
			var p:=edge+Vector3.UP*.34
			var contact:=s.cast(p,p+Vector3.RIGHT*side*1.2)
			check(contact.zone=="cover" and absf(absf(contact.point.x)-s.bounds.end.x)<.003,"corner fender")
		if id==6:
			var gap:=Vector3(1.,1.45,back.z)
			check(s.cast(gap,gap+Vector3.BACK*9.).zone=="miss","clear shot over water")
			var spray:=s.cast(gap,gap+Vector3(.0,-3.,10.))
			check(spray.material=="water" and is_equal_approx(spray.point.y,l.water_level),"harbour water impact")
			gap.y=1.13
			check(s.cast(gap,gap+Vector3.BACK*9.).material=="steel","real harbour rail")
		var entries:=Plan.entrances(l)
		for j in entries.size():
			var p:=entries[j]
			check(s.clear(p) and s.can_run(p,p+Plan.inward(j)*2.1),"reinforcement passage")
			var a:=p+Vector3.UP*.211
			for stop:AABB in l.fenders:
				check(stop.intersects_segment(a,a-Plan.inward(j)*1.21)==null,"no fender across shutter")
		var loc:=Site.new()
		root.add_child(loc)
		loc.setup(i,3)
		# Raycast the actual rendered mesh instead of a duplicate collider.
		var wall:=TriangleMesh.new()
		check(wall.create_from_faces(loc.get_node("Horizon").mesh.get_faces()),"visible walls")
		for frac in [-.89,.0,.89]:
			var src:=Vector3(frac*s.bounds.end.x,.23,back.z)
			var face:=wall.intersect_segment(src,src+Vector3.BACK)
			check(not face.is_empty() and absf(face.position.z-s.bounds.end.y)<.01,"solid rear mesh")
		for q in [3,0,1,2,3]:
			loc.set_quality(q)
			loc.seek(1.253)
			check(loc._sky.get_shader_parameter("quality")==q,"cloud quality")
			for mat in [loc._paint,loc._ground,loc._weather.mat]:
				check(mat.get_shader_parameter("fine_light")== (q==3),"quality reset")
			check((loc._key.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)==(q==3),"shadow preset")
		print("Site ",i," retreat ",snappedf(back.z-spawn.z,.01)," m")
		loc.free()
	print("Rear clearance ",total," checks, ",failed," issues")
	quit(int(failed>0))
