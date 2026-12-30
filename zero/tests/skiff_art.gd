## godot --headless --path game --script ../tests/skiff_art.gd
## The waterline, sky, pilot and spray must follow the same paused voyage.
extends SceneTree
const Boat=preload("res://crossing/skiff.gd")
var errors:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(condition:bool,why:String)->void:
	checks+=1
	if condition:return
	errors+=1
	push_error(why)

func run()->void:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	root.add_child(viewport)
	var cam:=Camera3D.new()
	viewport.add_child(cam)
	var boat:=Boat.new()
	viewport.add_child(boat)
	boat.streaming=true
	boat.setup(cam,0,1,0)
	while not boat.build_step():pass
	boat.control(Vector2.RIGHT,Vector2.ZERO,false,false)
	for i in 31:boat.tick(1./60.)
	var position:=boat.course
	var camera:=cam.global_transform
	var hull:=boat.view._hull.transform
	var clock:=boat.view._time
	var trail:Vector3=boat.view._water.get_shader_parameter(&"trail")
	check(trail.length()>1.,"Turning leaves a curved wake")
	var density:=0
	var spray:=0
	for level in 4:
		boat.refresh_detail(level)
		var v:=boat.view
		check(v._quality==level,"Four water quality tiers")
		check(cam.global_transform.is_equal_approx(camera),"Camera remains stable when changing quality")
		check(v._hull.transform.is_equal_approx(hull),"Preserve steering angle and heel")
		check(position==boat.course and clock==v._time,"Graphics changes cannot advance the clock")
		check(v._water.get_shader_parameter(&"trail")==trail,"Previous turns survive a quality change")
		check(v._splashes.get_shader_parameter(&"trail")==trail,"Spray and foam follow the same turn")
		var sea:=v._sea.mesh as PlaneMesh
		var tris:=(sea.subdivide_width+1)*(sea.subdivide_depth+1)*2
		var jets:=(v._spray.mesh as ArrayMesh).surface_get_array_len(0)
		check(tris>density and jets>spray,"Each tier refines both water and spray")
		check(v._sun.shadow_enabled==(level>0),"Disable shadow maps for economy")
		check((v._sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)==(level==3),"Use two cascades only at maximum detail")
		for material:ShaderMaterial in [v._clouds,v._water,v._paint,v._finish,v._splashes,v._station._steel]:
			check(material.get_shader_parameter(&"quality")==level,"Material must use the selected quality")
		density=tris
		spray=jets
		print("Sea tier ",level,"  water tris ",tris,"  spray vertices ",jets)
		for i in boat.GAPS.size():
			var gap:Array=boat.GAPS[i]
			var sample:=v._channel._layout.get_pixel(roundi(gap[0]),0)
			check(is_equal_approx(sample.r,gap[0]) and is_equal_approx(sample.g,gap[1]-gap[2]) and is_equal_approx(sample.b,gap[1]+gap[2]),"Reflected barrier ends match the collision gap")
			var paint:=v._channel._layout.get_pixel(roundi(gap[0]),1)
			var widths:=v._channel._layout.get_pixel(roundi(gap[0]),2)
			check(paint.is_equal_approx(v._station.K.CONTAINERS[i%5]),"Match reflected container paint")
			check((widths.g>0.)==(10.84+sample.g>4.1) and (widths.a>0.)==(10.84-sample.b>4.1),"No container reflections under bollards")
		for unit:Dictionary in boat.cannon.units:
			if unit.kind==1:continue
			var station:=v._channel._layout.get_pixel(roundi(unit.s),0)
			check(is_equal_approx(station.r,unit.s),"Guard or armor platform registered in water")
	boat.reduced=true
	boat.tick(1./30.)
	check(not boat.view._spray.visible and boat.view._water.get_shader_parameter(&"reduced"),"Reduced effects suppress droplets and soften ripples")
	boat.refresh_detail(0)
	for d in [646.,681.,710.,740.,824.,918.]:
		boat.seek_gallery(d)
		var v:=boat.view
		var end:float=-v._baffle.position.z
		var extent:=.0
		for prop in v._props:
			if prop.node.visible and prop.s>=838. and prop.far_mesh!=null:
				extent=maxf(extent,prop.s+8.)
		check(v._baffle.visible and extent>=end,"Economy tunnel walls reach the fog plane")
	check(boat.gunning(),"Reach mounted station")
	if boat.gunning():
		boat.input("attack")
		boat.tick(.016)
		var gun:=boat.view._station
		var flash:Vector4=gun._steel.get_shader_parameter(&"flash")
		check(not gun._fx._lit,"No additive tracers over the reticle in reduced mode")
		check(boat.cannon.shots>0 and flash.w==.0 and gun._fx.reflection==Vector4.ZERO,"Reduced mode preserves shots and suppresses muzzle flash and blast light")
	viewport.free()
	print("Sea art ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
