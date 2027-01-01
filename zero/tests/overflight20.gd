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
	check(g._ready_room and g.scene._bodies.size()==36,"loading builds all vehicles")
	check(c.projection==Camera3D.PROJECTION_PERSPECTIVE,"leave prewarm projection")
	check(g.scene.get_node("WhitecapFerry").position==Port.SLIP,"evacuation transport")
	for size:Vector2i in [Vector2i(1280,720),Vector2i(390,844),Vector2i(640,480),Vector2i(2520,1080)]:
		room.size=size
		g.flight.pan=Vector2.ZERO
		g.set_camera(c)
		check(g.box==Vector2(size) and g.flight.sight==g.box*.5,"centre on resize")
		var before:=c.global_transform
		g.flight.aim(g,Vector2(35.,-21.))
		check(before.origin.is_equal_approx(c.global_position) and not before.basis.is_equal_approx(c.basis),"pan without dragging aircraft")
		check(c.unproject_position(g.point(g.cursor,g.flight.height(g))).distance_to(g.box*.5)<.05,"centre ray")
		g.flight.aim(g,Vector2(-5000.,6000.))
		check(g.flight.pan.abs().x<=.5601 and g.flight.pan.abs().y<=.3501 and g.flight.image(g)==g.box*.5,"pan stops")
	room.size=Vector2i(1280,720)
	g.flight.pan=Vector2.ZERO
	g.set_camera(c)
	check(g.speed==g.DRIVE and g.progress==g.START,"truck moving on entry")
	g.input("air2")
	g.input("attack")
	g.tick(.05)
	g.input("air3")
	g.input("attack")
	g.tick(.05)
	g.input("air2")
	g.input("attack")
	for i in 4:g.tick(.25)
	check(g.bursts==6 and g.salvo==0 and absf(g.cooldown[1]-2.917)<.02 and absf(g.cooldown[2]-3.967)<.02,"five rockets plus one missile, independent cooldowns")
	g.input("air1")
	var v:=g.attackers[13]
	check(not g.threatened(13),"outside red brackets")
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
		check(g.shells.is_empty() and v.hp<v.max and not g.threatened(13),"delayed hit")
	var eye:=c.global_position
	var sight:=g.flight.image(g)
	for i in 12:g.tick(.25)
	check(c.global_position.distance_to(eye)>17. and g.flight.image(g).distance_to(sight)<g.box.y*.05,"convoy motion with stationary sight")
	g.reduced=true
	g.tick(.05)
	check(g.flight.bank==.0 and g.scene._steady,"reduced motion")
	g.reduced=false
	g.control(Vector2.ZERO,Vector2.ZERO,false,false,true)
	var centred:=true
	var sampled:=false
	for n in 1010:
		g.tick(.125)
		if c.unproject_position(g.point(g.cursor,g.flight.height(g))).distance_to(g.box*.5)>.08:centred=false
		if not sampled and g.progress>128.:
			sampled=true
			var water:=g.scene.impact_point(g,Vector2(25.,-139.))
			check(water.y<-.1 and water.is_finite(),"water impact")
			check(not Port.on_water(g,g.lane(141.)) and not Port.on_water(g,g.lane(131.32,13.9)),"bridge shelters and eastern truck pier")
			check(Port.on_water(g,Vector2(-42.,-139.)) and Port.on_water(g,Vector2(-54.,-360.)),"channel and ferry slip open")
		if g.done or g.failed:break
	check(centred and sampled,"fixed bore throughout")
	print("Auto ",g.clock," pos ",g.progress," kills ",g.score," health ",g.health," failed ",g.failed)
	check(g.done and not g.failed and g.stage==2 and g.score==36,"guided rehearsal after manual control")
	check(g.clock>116. and g.clock<118.,"double original moving time")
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
