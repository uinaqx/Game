## Exercise the actual airframe, sight ray, cannon and convoy. No shell is
## allowed to follow the cursor once launched. Panning is optical only.
extends SceneTree
const Eye=preload("res://crossing/overwatch.gd")
const Port=preload("res://crossing/overwatch_port.gd")
var checks:=0
var errors:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,key:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL airframe ", key)

func run()->void:
	var room:=SubViewport.new()
	room.size=Vector2i(176,99)
	room.own_world_3d=true
	room.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(room)
	var c:=Camera3D.new()
	c.projection=Camera3D.PROJECTION_ORTHOGONAL
	room.add_child(c)
	var g:=Eye.new()
	g.streaming=true
	room.add_child(g)
	g.setup(c,0,0,2)
	var peak:=0
	for i in 2400:
		var start:=Time.get_ticks_usec()
		var ready:=g.build_step()
		peak=maxi(peak,Time.get_ticks_usec()-start)
		if ready:break
		if i%4==0:await process_frame
	print("Airframe streaming peak per step (ms) ",snappedf(peak*.001,.01))
	check(g._ready_room and g.scene._bodies.size()==12,"loading builds all vehicles")
	check(c.projection==Camera3D.PROJECTION_PERSPECTIVE,"leave prewarm projection")
	check(g.scene.get_node("WhitecapFerry").position==Port.SLIP,"evacuation transport")
	for size:Vector2i in [Vector2i(1280,720),Vector2i(390,844),Vector2i(640,480),Vector2i(2520,1080)]:
		room.size=size
		g.set_camera(c)
		check(g.box==Vector2(size) and g.flight.sight.is_finite(),"handoff "+str(size))
		var degree:=rad_to_deg((-c.global_basis.z).angle_to(Vector3.DOWN))
		check(degree>37. and degree<52.,"oblique "+str(size))
		var outside:=Vector2(-20000.,20000.)
		g.flight.aim(g,outside)
		var pixels:Vector2=g.flight.image(g)
		check(pixels.x>0. and pixels.y<g.box.y and pixels.distance_to(g.flight.sight)<.04,"clipped inside "+str(size))
		var desired:=g.box*Vector2(.55,.42)
		var before:=c.global_transform
		g.flight.aim(g,desired-pixels)
		g._view(.0)
		check(g.flight.image(g).distance_to(desired)<.04,"pixel motion "+str(size))
		check(before.origin.is_equal_approx(c.global_position),"operator cannot drag aircraft "+str(size))
		for direction:Vector2 in [Vector2.RIGHT,Vector2.ZERO,Vector2.LEFT,Vector2.ZERO,Vector2.UP,Vector2.ZERO,Vector2.DOWN,Vector2.ZERO]:
			var dot:=g.box*(Vector2(.5,.5)+direction*.34)
			g.flight.aim(g,dot-g.flight.image(g))
			var fixed:Vector2=g.cursor
			for tick in 30:
				g.flight.slew(g,g.STEP)
				check(g.flight.pan.abs().x<=.14501 and g.flight.pan.abs().y<=.12001,"pan stops")
			check(g.flight.pan.dot(direction)>.059 or direction==Vector2.ZERO,"pan direction "+str(direction))
			check(before.origin.is_equal_approx(c.global_position) and fixed.distance_to(g.cursor)<.012,"stable ground aim")
			if direction!=Vector2.ZERO:
				check((dot-g.flight.image(g)).dot(direction)>g.box.dot(direction.abs())*.04,"world scrolls towards reticle")
			else:check(g.flight.pan.length()<.036,"recentre")
		g.flight.aim(g,c.unproject_position(g.point(g.vans[0],g.flight.ROOF))-g.flight.image(g))
		check(g.vans[0].distance_to(g.cursor)<.008,"roof sight "+str(size))
		g.near=true
		g.tick(.25)
		check(g.zoom==1. and g.cursor.distance_to(g.vans[0])<.8 and not g.scanned,"thermal does not identify "+str(size))
		g.near=false
		g.tick(.25)
	room.size=Vector2i(1440,810)
	g.set_camera(c)
	g.input("swap")
	g.control(Vector2.ZERO,c.unproject_position(g.point(g.vans[0],g.flight.ROOF))-g.flight.image(g),false,true,false)
	for i in 5:g.tick(.25)
	check(g.scanned and not g.thermal,"recognise white sheet")
	g.control(Vector2.ZERO,Vector2.ZERO,false,false,false)
	for i in 11:g.tick(.25)
	var car:=c.unproject_position(g.point(g.vans[0]))
	g.control(Vector2.ZERO,car-g.flight.image(g),true,false,false)
	g.tick(g.STEP)
	check(g.shells.is_empty() and g.bursts==0,"inhibit fire over convoy")
	g.control(Vector2.ZERO,Vector2.ZERO,false,false,false)
	g.tick(.16)
	var v:=g.attackers[0]
	var p:=c.unproject_position(g.point(v.pos))
	g.control(Vector2.ZERO,p-g.flight.image(g),true,false,false)
	g.tick(g.STEP)
	check(g.shells.size()==1 and g.scene.mount.flash.visible,"single volley")
	if not g.shells.is_empty():
		var shot:=g.shells[0]
		var launch:Vector3=shot.from
		var mark:Vector3=shot.impact
		var at:=c.unproject_position(launch)/g.box
		check(c.global_position.distance_to(launch)<7. and at.x<.3 and at.y>.58,"near muzzle in left foreground")
		check(g.point(v.pos).distance_to(mark)<.5 and mark.distance_to(launch)>75.,"round terminates at ground target")
		g.control(Vector2.ZERO,Vector2(284.,82.),false,false,false)
		g.tick(.132)
		check(shot.from==launch and shot.impact==mark and not g.scene.mount.flash.visible,"unsteered after release")
		g.tick(.21)
		check(g.shells.is_empty() and v.hp<v.max,"delayed hit")
	var eye:=c.global_position
	var sight:=g.flight.image(g)
	for i in 12:g.tick(.25)
	check(c.global_position.distance_to(eye)>17. and g.flight.image(g).distance_to(sight)<g.box.y*.05,"convoy motion with stationary sight")
	g.reduced=true
	g.tick(.05)
	check(g.flight.bank==.0 and g.scene._steady,"reduced motion")
	g.reduced=false
	g.control(Vector2.ZERO,Vector2.ZERO,false,false,true)
	var framed:=true
	var sampled:=false
	for n in 520:
		g.tick(.125)
		for van in g.vans:
			var screen:=c.unproject_position(g.point(van))/g.box
			if not Rect2(.04,.06,.92,.88).has_point(screen):framed=false
		if not sampled and g.progress>128.:
			sampled=true
			var water:=g.scene.impact_point(g,Vector2(25.,-139.))
			check(water.y<-.1 and water.is_finite(),"water impact")
			check(not Port.on_water(g,g.lane(141.)) and not Port.on_water(g,g.lane(131.32,13.9)),"bridge shelters and eastern truck pier")
			check(Port.on_water(g,Vector2(-42.,-139.)) and Port.on_water(g,Vector2(-54.,-360.)),"channel and ferry slip open")
		if g.done or g.failed:break
	check(framed and sampled,"retain both vans through all bends")
	check(g.done and not g.failed and g.stage==1 and g.score==12,"guided rehearsal after manual control")
	var ferry:=c.unproject_position(Port.SLIP)/g.box
	check(Rect2(.02,.02,.96,.96).has_point(ferry),"arrive at visible ferry")
	var cancelled:=Eye.new()
	room.add_child(cancelled)
	cancelled.streaming=true
	cancelled.setup(c,0,0,2)
	var held:WeakRef=weakref(cancelled.scene)
	cancelled.free()
	check(held.get_ref()==null,"cancel look-ahead during staging")
	room.free()
	await process_frame
	print("Overflight ",checks," checks ",errors," failures")
	quit(int(errors>0))
