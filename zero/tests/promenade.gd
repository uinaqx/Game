## Real keyboard travel and F interactions, from the first quay to the
## outbound platform. Save data lives in the in-memory test shelf.
## godot --headless --path game -s ../tests/promenade.gd -- 3
extends SceneTree
const Store=preload("res://story/storage.gd")
const Driver=preload("campaign_keys.gd")
const Link=preload("res://world/link_walk.gd")
const DT:=1./30.
# Coordinates are local to each approach, including the two anchored decks.
const ROUTES:={
	11:[[0.,-6.],[7.2,-6.],[7.2,-12.],[7.2,-18.],[.0,-18.]],
	12:[[0.,-6.34],[5.22,-6.34],[5.22,-11.],[5.22,-17.],[0.,-17.]],
	13:[[.0,-5.5],[-6.25,-5.5],[-6.25,-14.5],[.0,-14.5],[.0,-12.35],[4.41,-12.35],[.0,-12.35]],
	14:[[.0,-1.2],[-6.26,-1.2],[-6.26,-4.86],[-4.55,-5.1],[.0,-5.1]]
}
const NAMES:={11:"f02",12:"f06",13:"gondola",14:"f08"}
var driver:Driver
var g
var failures:=0
var checks:=0
var folder:=""
var branch:=0

func _initialize()->void:run.call_deferred()

func expect(test:bool,why:String)->void:
	checks+=1
	if test:return
	if failures<18:printerr("FAIL ",branch," ",why," in ",g.mode," ",g.beat.get("id",""))
	failures+=1

func shot(name:String)->void:
	if folder=="":return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	expect(im.save_jpg(folder+"/%02d-%s.jpg"%[branch,name],.965)==OK,"capture")

func advance(n:int)->void:
	for i in n:g.advance(DT)

func path()->Link:
	if branch in Link.JOINED:
		return g.fight.approach_deck if g.mode=="fight" and g.fight else null
	return g.passage if g.mode=="passage" else null

func arrival()->bool:
	var road:=path()
	if not road or road.link!=branch:
		expect(false,"approach missing")
		return false
	expect(g.run.at==g.lookup[NAMES[branch]] and g.shelf.slot.link==branch and g.run.link==branch,"destination and checkpoint")
	expect(g.controls.wants_lock(),"camera lock")
	if branch in Link.JOINED:
		var s=g.fight.sim
		expect(road.shared and g.passage==null and road.get_parent()==g.fight and s.space.approach==road,"one world")
		expect(not road.actor and s.approaching and not road.crossed and s.index==Link.JOINED[branch],"one operator")
		expect(s.player.pos.is_equal_approx(road.position+road.pos),"local and world coordinates")
		expect(not s.foes.is_empty(),"guards before walking")
		for f in s.foes:expect(g.fight.actors.has(f.uid),"prebuilt guard "+str(f.uid))
	elif branch==13:
		expect(road.shared and g._boarder and g._boarder.path==road and g._boarder.car.clock==.0,"prebuilt lift")
	return true

func travel(to:Vector2)->bool:
	var road:=path()
	if not road:
		expect(false,"lost approach")
		return false
	for j in 260:
		var at:Vector3=road.pos
		var dir:=to-Vector2(at.x,at.z)
		if dir.length()<.16:
			driver.steer(Vector2.ZERO,false)
			advance(6)
			expect(path()==road and not g.transfer.active and g.run.link==branch,"no early exit")
			return path()==road
		var yaw:float=g.fight.yaw if branch in Link.JOINED else road.yaw
		driver.steer(dir.normalized().rotated(yaw),false)
		g.advance(DT)
		if path()!=road or g.transfer.active or g.run.link!=branch:
			expect(false,"side path unexpectedly ended en route to "+str(to))
			return false
		expect(not road._blocked(road.pos,.32) and road.pos.distance_to(at)<.36,"collision-free footing")
		if branch in Link.JOINED:
			expect((road.position+road.pos).is_equal_approx(g.fight.sim.player.pos),"deck follows player")
	driver.steer(Vector2.ZERO,false)
	expect(false,"blocked approaching "+str(to)+" at "+str(road.pos))
	return false

func wait_for_room(label:String)->void:
	var transfer=g.transfer
	expect(transfer.active,"requested loading for "+label)
	var joined:=label in ["bridge","ashore","track"]
	var prebuilt=null
	var approach=null
	var previous:=.0
	var early:=false
	var leaving:=false
	var handoff:=false
	var landed:=false
	var through:=false
	var stepped:=false
	for j in 4800:
		if not transfer.active:break
		if j==1:
			driver.tap(KEY_F);driver.tap(KEY_J);driver.tap(KEY_SPACE)
		var preview=transfer.forecast_room
		if preview and preview.ready() and transfer.phase<=2:
			if preview.path.ready:approach=preview.path.body
			if preview.room.ready:prebuilt=preview.room.body
		g.advance(DT)
		expect(g.cam.global_transform.is_finite(),"handoff view")
		expect(transfer._progress+.001>=previous,"loader progress")
		previous=transfer._progress
		if joined:
			expect(not transfer.board and not transfer.crossing,"single pre-entry load")
		if transfer.board:
			expect(label=="off" and transfer.board.route==14,"manual disembark")
			if transfer.phase==0 and transfer.age>=.26 and not early:
				await shot(label+"-before")
				early=true
			if transfer.phase==2 and not handoff:
				await shot(label+"-step")
				handoff=true
			if transfer.phase>=3 and not landed:
				await shot(label+"-after")
				landed=true
			if transfer.phase==5 and transfer.tail>.14 and not leaving:
				expect(g.passage.actor.position.z>g.passage.pos.z,"walking out of the lift")
				await shot(label+"-exit")
				leaving=true
		if transfer.crossing:
			through=true
			if transfer.phase>=3:
				expect(g.fight.sim.elapsed==.0 and g.fight.sim.stats.shot==0,"no early fight")
				stepped=true
		if transfer.active and (transfer.phase==1 or transfer.phase==4 or j%7==0):await process_frame
	expect(not transfer.active and transfer.prepared==null and transfer.board==null,"finished loading "+label)
	if joined:
		expect(is_instance_valid(approach) and path()==approach,"use preloaded approach "+label)
		var current=g._boarder.car if branch==13 and g._boarder else g.fight
		expect(is_instance_valid(prebuilt) and current==prebuilt,"use preloaded destination "+label)
	if label=="off":
		expect(early and handoff and landed and leaving,"matched disembark cameras")
		if path():expect(path().actor.position.is_equal_approx(path().pos),"feet on exit bridge")
	if label=="fight":
		expect(through and stepped,"open crossing into freight hall")
		expect(g.controls.keys.has(KEY_W) and g.controls.active.get(KEY_SHIFT)=="run" and g.controls.active.size()==1,"retained sprint")
		if g.fight:
			var where:Vector3=g.fight.sim.player.pos
			advance(5)
			expect(where.distance_to(g.fight.sim.player.pos)>.04,"movement passed through")
			expect(g.fight.sim.stats.roll==0 and g.fight.sim.stats.shot==0,"no held dash or shot")
		driver.steer(Vector2.ZERO,false)
	await shot(label+"-end")

func machine(enabled:bool)->void:
	var road:=path()
	var part:=road.branch
	expect(part.changed==enabled and (int(g.run.plant)&(1<<(branch-11))!=0)==enabled,"saved control")
	expect(g.run.plant==g.shelf.slot.plant and g.shelf.slot.link==branch,"persist switch before leaving")
	match branch:
		11:
			expect(is_equal_approx(part._switch.rotation.z,.81 if enabled else -.55),"pump lever moves")
			expect(is_zero_approx(part._running) if enabled else is_equal_approx(part._running,1.),"pump winds down or restarts")
		12:expect(part._switch.visible!=enabled,"navigation lamp")
		13:expect(part._switch.visible==enabled,"inspection lamp")
		14:
			expect(is_equal_approx(part._animated.rotation.z,-4.4 if enabled else .0),"steam valve")
			if road._air.mat:expect(is_equal_approx(road._air.mat.get_shader_parameter("flow"),.0 if enabled else 1.),"steam flow")

func operate()->void:
	var road:=path()
	var labels:Array=Link.Spur.CONTROLS[branch]
	var prior:int=g.run.plant
	expect(g.prompt()==labels[0] and road.at_panel() and not road.ready_at(),"reachable switch "+str(road.pos))
	await shot("optional")
	driver.tap(KEY_F)
	driver.tap(KEY_F)
	advance(43 if branch==11 else 23)
	expect(path()==road and not g.transfer.active and g.run.link==branch,"side action cannot advance story")
	machine(true)
	expect(g.prompt()==labels[1] and g._field_sent.has("opt"+str(branch)) and g.line_left>.0,"switch feedback")
	expect(g.shelf.restore(JSON.stringify(g.shelf.slot)).get("plant",-1)==g.run.plant,"cloud roundtrip")
	var tier:int=g.shelf.prefs.quality
	for quality in [0 if tier else 3,tier]:
		g.shelf.prefs.quality=quality
		g.apply()
		expect(path()==road and road.quality==quality and road.at_panel(),"keep position after graphics change")
		machine(true)
	driver.tap(KEY_F)
	advance(43 if branch==11 else 22)
	expect(g.run.plant==prior and g.prompt()==labels[0],"reversible")
	machine(false)
	driver.tap(KEY_F)
	advance(43 if branch==11 else 23)
	expect(g.run.plant==(prior|(1<<(branch-11))),"toggle only selected control")
	machine(true)

func cross_joined()->void:
	var road:=path()
	var stage=g.fight
	var s=stage.sim
	var shell=road.shell
	var actors:Dictionary=stage.actors.duplicate()
	var camera=g.cam
	var crossed:=false
	driver.steer(Vector2.UP,true)
	for j in 265:
		var prev:Vector3=s.player.pos
		var eye:Vector3=camera.global_position
		g.advance(DT)
		if g.transfer.active or g.fight!=stage:
			expect(false,"second load on a joined crossing")
			break
		expect(s.player.pos.distance_to(prev)<.40 and camera.global_position.distance_to(eye)<.68,"continuous walking camera")
		expect(g.cam==camera and stage.sim==s and road.shell==shell and stage.approach_deck==road,"same stage")
		if g.run.link<0:
			crossed=true
			break
		if j%25==0:await process_frame
	expect(crossed and road.crossed and not s.approaching and road.reached(s.player.pos),"step on combat floor")
	expect(g.shelf.slot.link<0 and g.mode=="fight" and g.beat.id==NAMES[branch],"release approach checkpoint")
	for uid in actors:expect(stage.actors.get(uid)==actors[uid],"retain roster")
	expect(g.controls.keys.has(KEY_W) and g.controls.active.get(KEY_SHIFT)=="run","sprint across threshold")
	if branch==12:driver.key(KEY_W,false)
	var where:Vector3=s.player.pos
	advance(8)
	expect((where.distance_to(s.player.pos)>.98)==(branch==11),"respect held or released forward input")
	expect(s.stats.roll==0 and s.stats.shot==0 and g.controls.wants_lock(),"shoulder controls")
	expect(not g.transfer.active and stage.sim==s and g.cam==camera and stage.approach_deck==road,"no deferred rebuild")
	driver.steer(Vector2.ZERO,false)
	if branch==12:expect(not s.breached and g.run.hot_from<0,"no forced alarm before lift")
	# The player can step back over the same seam after crossing.
	driver.steer(Vector2.DOWN,true)
	for j in 68:
		g.advance(DT)
		if s.player.pos.z>road.threshold_z+1.1:break
	driver.steer(Vector2.ZERO,false)
	expect(s.player.pos.z>road.threshold_z+1.1 and not g.transfer.active and g.shelf.slot.link<0,"backtrack without replay")
	await shot("crossed")

func board()->void:
	var bridge:=path()
	var lift=g._boarder.car
	var camera=g.cam
	var env=camera.environment
	driver.steer(Vector2.UP,true)
	for j in 115:g.advance(DT)
	expect(g.prompt()=="登上吊台" and not g.transfer.active and g.passage==bridge and lift.clock==.0,"F required at gate")
	expect(bridge.pos.z>=bridge.destination().z+.34 and not lift.works.rider.visible,"no walking through closed lift")
	await shot("board")
	driver.tap(KEY_F)
	driver.steer(Vector2.ZERO,false)
	var walked:=false
	var seated:=false
	for j in 120:
		if g.mode!="passage":break
		driver.tap(KEY_F)
		g.advance(DT)
		expect(not g.transfer.active and g.cam==camera and camera.environment==env,"one scene through boarding")
		expect(bridge.actor.visible!=lift.works.rider.visible and lift.clock==.0,"one actor, no early fire")
		if bridge.actor.visible and bridge.actor.global_position.distance_to(bridge.position+bridge.pos)>.1:walked=true
		if lift.works.rider.visible:seated=true
	expect(g.mode=="work" and g.job_id=="gondola" and g.job==lift and walked and seated,"physical boarding")
	expect(g.run.link<0 and g.shelf.slot.link<0 and lift.first_contact,"arrive unspotted")
	expect(lift.clock==.0 and not g.controls.held().has("run"),"start manually")
	await shot("ride")

func mount_link(i:int)->void:
	branch=i
	print("Arrival ",branch," replay=",g.run.link," hot=",g.run.hot_from)
	if not arrival():return
	expect(not path().at_panel(),"no remote switch")
	var initial:int=g.run.plant
	driver.tap(KEY_F)
	advance(10)
	expect(g.run.plant==initial and g.run.link==i and not g.transfer.active,"remote F has no effect")
	for k in ROUTES[i].size():
		var stop:Array=ROUTES[i][k]
		if not travel(Vector2(stop[0],stop[1])):return
		if k==(5 if i==13 else 2):await operate()
	var choose:int=g.run.plant
	var old:=path()
	var serialized:String=g.shelf.dump()
	g._load_override=false
	g.menu()
	expect(g.shelf.read(serialized),"reload saved service controls")
	g.resume()
	advance(3)
	if not arrival():return
	expect(not is_instance_valid(old) and choose==g.run.plant,"fresh structure from checkpoint")
	machine(true)
	g._load_override=true
	if i in Link.JOINED:
		await cross_joined()
	elif i==13:
		await board()
	else:
		driver.steer(Vector2.UP,true)
		for j in 265:
			g.advance(DT)
			if g.transfer.active:break
			if j%25==0:await process_frame
		await wait_for_room("fight")
		expect(g.mode=="fight" and g.beat.id==NAMES[i] and g.run.link<0,"entered floor")
		expect(g.fight and g.fight.sim.breached and g.run.hot_from==8,"later alert carries")
		expect(g.controls.wants_lock(),"shoulder restored")

func landing()->void:
	g._load_override=false
	g.enter(g.lookup.skiff)
	var pilot=g.job
	pilot.seek_gallery(pilot.END-1.2)
	pilot.x=.0
	for i in 80:
		if pilot.done:break
		g.advance(DT)
	expect(pilot.done and g.prompt()=="上岸","moored")
	branch=12
	g._load_override=true
	driver.tap(KEY_F)
	await wait_for_room("ashore")
	await mount_link(12)

func track()->void:
	branch=13
	g._load_override=false
	g.enter(g.lookup.f07)
	g._load_override=true
	g._transition(g.lookup.gondola)
	await wait_for_room("track")
	await mount_link(13)
	if g.mode!="work":return
	var strikes:=0
	for n in 1250:
		if g.job.done:break
		if n%3==1:
			var cmd:String=g.job.pilot()
			if cmd!="":
				driver.tap(Driver.DOCK[cmd])
				strikes+=1
		g.advance(DT)
	expect(g.job.done and g.job.ready_to_lock() and strikes>7,"real lift stops on yellow")
	expect(g.run.hot_from==8 and g.prompt()=="离开吊台","alarm at exit")
	var berth:Vector3=g.job.works.cabin.global_position
	advance(12)
	expect(g.mode=="work" and not g.transfer.active and g.job.works.cabin.global_position.is_equal_approx(berth) and g.prompt()=="离开吊台","wait for manual exit")
	branch=14
	var lift=g.job
	driver.tap(KEY_F)
	await wait_for_room("off")
	expect(not is_instance_valid(lift) and not g._boarder,"old lift released")
	await mount_link(14)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var tier:=0 if DisplayServer.get_name()=="headless" else 1
	for arg in args:
		if arg.is_valid_int():tier=clampi(int(arg),0,3)
		elif DisplayServer.get_name()!="headless":
			folder=arg
			DirAccess.make_dir_recursive_absolute(folder)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true
	g.sound.enabled=false
	root.add_child(g);g.set_process(false)
	g.shelf.prefs.quality=tier
	g.shelf.prefs.reduced=false
	g.apply()
	driver=Driver.new(g)
	g.controls.pad=false;g.controls.touch=false
	g.run=Store.start(1106)
	g.run.choice=1;g.run.armed=true
	g._load_override=true
	branch=11
	g._transition(g.lookup.f02)
	await wait_for_room("bridge")
	await mount_link(11)
	await landing()
	await track()
	expect(g.run.plant==15,"four actions")
	var older:Dictionary=g.shelf.slot.duplicate(true)
	older.erase("plant")
	expect(g.shelf.restore(JSON.stringify(older)).plant==0,"legacy campaign")
	for value in [-1,16,"0",1.5]:
		older.plant=value
		expect(g.shelf.restore(JSON.stringify(older)).is_empty(),"malformed switch state")
	g.purge();g.free()
	for j in 8:await process_frame
	print("Connected waterfront ",checks," checks ",failures," failures")
	quit(int(failures>0))
