## godot --headless --path game --script ../tests/gantry_art.gd
## Verify the staged gallery, the two simultaneous rounds and the exit
## machinery when rendering is changed in the middle of a crossing.
extends SceneTree

const Crossing=preload("res://crossing/gondola.gd")
var checks:=0
var failures:=0


func _initialize()->void:
	_run.call_deferred()


func check(condition:bool,why:String)->void:
	checks+=1
	if condition:return
	failures+=1
	push_error(why)


func _until(g:Crossing,time:float)->void:
	while g.clock<time-.00001 and not (g.done or g.failed):
		g.input(g.pilot())
		g.tick(minf(.117,time-g.clock))


func _run()->void:
	var vp:=SubViewport.new()
	vp.size=Vector2i(1280,720)
	root.add_child(vp)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	var g:=Crossing.new()
	vp.add_child(g)
	g.streaming=true
	g.setup(camera,0,0,1)
	while not g.build_step():pass
	_until(g,15.42)
	var clock:=g.clock
	var cabin:=g.works.cabin.global_transform
	var first:=g.fire.missiles[0].global_transform
	var second:=g.fire.missiles[1].global_transform
	var loaded:=0
	for q in 4:
		g.refresh_detail(q)
		check(g.clock==clock and g.works.cabin.global_transform.is_equal_approx(cabin),"The hoist jumped during the rebuild")
		check(g.room._hall.get_shader_parameter(&"economy")== (q==0),"Wrong static material")
		check(g.room.mat.get_shader_parameter(&"detailed")== (q==3),"Wrong moving material")
		check((g.room._steam==null)==(q==0),"Missing or unexpected air layer")
		check(g.room.fans.size()==g.room.PUMPS.size(),"Missing intake")
		for i in g.room.fans.size():
			var at:=g.room.fans[i].position
			var center:Vector3=g.room.PUMPS[i]
			check(absf(at.x-center.x)<.001 and absf(at.y-center.y)<.001,"Rotor off its axle")
		for j in 2:
			var round_mesh:=g.fire.missiles[j]
			var plume:=g.fire.effects[j]
			check(round_mesh.visible and plume.visible,"Hidden round during salvo")
			check(round_mesh.global_transform.is_equal_approx(first if j==0 else second),"Round moved during rebuild")
			var emission:=plume.material_override as ShaderMaterial
			var tip:Vector3=emission.get_shader_parameter(&"muzzle")
			var mark:Vector3=emission.get_shader_parameter(&"mark")
			check(mark.is_equal_approx(g.target_position(j)),"Plume does not aim at the locked mark")
			check((mark-tip).normalized().dot(round_mesh.basis.z)>.999,"Projectile facing away from the target")
			var hot:Vector3=g.room.mat.get_shader_parameter(&"hot" if j==0 else &"hot_alt")
			check(hot.is_equal_approx(round_mesh.position),"Detached fire reflection")
		var count:=(g.fire.effects[0].mesh as ArrayMesh).surface_get_array_len(0)
		check(count>loaded,"Particle count did not change with quality")
		loaded=count
		print("Gallery tier ",q,"  plume vertices ",count)
	g.reduced=true
	g.refresh_detail(3)
	var blades:=g.room.fans[0].transform
	_until(g,16.8)
	check(blades.is_equal_approx(g.room.fans[0].transform),"Reduced effects should pause the intake")
	check(is_zero_approx(g.room._hall.get_shader_parameter(&"clock")),"Reduced effects should pause the basin")
	_until(g,35.)
	check(g.done and g.room.clearance.visible and g.room.bridge.visible,"Rebuild broke the exit")
	check(is_equal_approx(g.room._hall.get_shader_parameter(&"door"),1.),"Missing vestibule light")
	vp.free()
	print("Gantry art ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
