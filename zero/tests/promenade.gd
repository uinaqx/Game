## Real movement and interactive switches, including the two edges of the
## monorail. All travel beyond the initial chapter mark is real input.
extends SceneTree
const Store=preload("res://story/storage.gd")
const Driver=preload("campaign_keys.gd")
const DT:=1./30.
const ROUTES:={
	11:[[0.,-6.],[7.2,-6.],[7.2,-12.],[7.2,-18.],[.0,-18.]],
	12:[[0.,-6.34],[5.22,-6.34],[5.22,-11.],[5.22,-17.],[0.,-17.]],
	13:[[.0,-12.35],[4.41,-12.35],[.0,-12.35]],
	14:[[.0,-1.2],[-6.26,-1.2],[-6.26,-4.86],[-4.55,-5.1],[.0,-5.1]]
}
const NAMES:={11:"f02",12:"f06",13:"gondola",14:"f08"}
var driver:Driver
var g
var failures:=0
var checks:=0
var folder:=""
var branch:=0
var hands:=0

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

func travel(to:Vector2)->void:
	for j in 260:
		var at:Vector3=g.passage.pos
		var dir:=to-Vector2(at.x,at.z)
		if dir.length()<.152:
			driver.steer(Vector2.ZERO,false)
			advance(6)
			return
		driver.steer(dir.normalized(),false)
		g.advance(DT)
		expect(not g.passage._blocked(g.passage.pos,.32),"collision-free footing")
	expect(false,"blocked approaching "+str(to)+" at "+str(g.passage.pos))

func wait_for_room(label:String,moving:=false,release:=false)->void:
	var transfer=g.transfer
	var early:=false
	var leaving:=false
	var previous:=0.
	var approached:=false
	var next_state:=false
	var through:=false
	var held_ticks:=0
	for j in 2000:
		if not transfer.active:break
		if j==1:
			driver.tap(KEY_F);driver.tap(KEY_J);driver.tap(KEY_SPACE)
			if release:driver.key(KEY_W,false)
		g.advance(DT)
		expect(g.cam.global_transform.is_finite(),"handoff view")
		expect(transfer._progress+.001>=previous,"loader progress")
		previous=transfer._progress
		if transfer.board:
			if transfer.phase==0 and transfer.age>=.26 and not early:
				await shot(label+"-before")
				early=true
			if transfer.phase==2 and not approached:
				await shot(label+"-step")
				approached=true
			if transfer.phase>=3 and not next_state:
				await shot(label+"-after")
				next_state=true
			if transfer.phase==5 and transfer.tail>.14 and not leaving:
				await shot(label+"-exit")
				leaving=true
			if transfer.phase>=3 and g.job:expect(g.job.clock==.0,"ambush started during handoff")
		if transfer.crossing:
			through=true
			if transfer.phase>=3:
				expect(g.fight.sim.elapsed==.0 and g.fight.sim.stats.shot==0,"no early fight")
		if transfer.active and transfer.phase==1:
			held_ticks+=1
			await process_frame
		elif j%7==0:await process_frame
	expect(not transfer.active and transfer.prepared==null and transfer.board==null,"finished loading")
	if label in ["ashore","ride","off"]:
		expect(early and approached and next_state and leaving,"matched cameras "+label)
	if moving:
		expect(through,"continuous step across open end")
		expect(g.controls.keys.has(KEY_W)!=release,"held key or release respected")
		expect(g.controls.active.get(KEY_SHIFT)=="run" and g.controls.active.size()==1,"sprint without accidental combat")
		var where:Vector3=g.fight.sim.player.pos
		advance(5)
		expect((where.distance_to(g.fight.sim.player.pos)>.04)!=release,"movement passed through")
		expect(g.fight.sim.stats.roll==0 and g.fight.sim.stats.shot==0,"no held dash or shot")
		driver.steer(Vector2.ZERO,false)
	await shot(label+"-end")

func mount_link(i:int)->void:
	branch=i
	print("Arrival ",branch," replay=",g.run.link," hot=",g.run.hot_from)
	expect(g.mode=="passage" and g.run.link==i and g.passage.link==i,"arrival")
	expect(g.run.at==g.lookup[NAMES[i]],"destination")
	expect(g.controls.wants_lock(),"camera lock")
	var bit:=1<<(i-11)
	var walked:=false
	for k in ROUTES[i].size():
		var stop:Array=ROUTES[i][k]
		travel(Vector2(stop[0],stop[1]))
		if k!=int(1 if i==13 else 2):continue
		var before:String=g.prompt()
		expect(before!="" and g.passage.at_panel() and not g.passage.ready_at(),"reachable switch "+str(g.passage.pos))
		await shot("optional")
		driver.tap(KEY_F)
		advance(23)
		expect(g.mode=="passage" and g.run.link==i,"side action can't board the cage")
		expect(g.passage.branch.changed and (int(g.shelf.slot.plant)&bit)!=0 and g.prompt()!=before,"saved control")
		expect(g.line_left>.0,"local speech")
		expect(g.shelf.restore(JSON.stringify(g.shelf.slot)).plant==g.run.plant,"cloud roundtrip")
		g.passage.refresh_detail(0 if g.passage.quality>0 else 3,false)
		expect(g.passage.branch.changed and g.passage.at_panel(),"state after graphics change")
		g.passage.refresh_detail(int(g.shelf.prefs.quality),false)
		driver.tap(KEY_F);advance(21)
		expect((int(g.run.plant)&bit)==0 and g.prompt()==before,"reversible")
		driver.tap(KEY_F);advance(23)
		walked=true
	expect(walked,"side action")
	var choose=g.run.plant
	g._load_override=false
	g.menu();g.resume();advance(3)
	expect(g.passage.branch.changed and choose==g.shelf.slot.plant and g.run.link==i,"saved side action")
	g._load_override=true
	driver.steer(Vector2.UP,true)
	for j in 265:
		g.advance(DT)
		if g.transfer.active:break
		if g.prompt()!="" and i==13:
			await shot("board")
			driver.tap(KEY_F)
			break
		if j%25==0:await process_frame
	expect(g.transfer.active,"handoff requested")
	if i==13:
		await wait_for_room("ride")
		expect(g.mode=="work" and g.job_id=="gondola" and g.job.first_contact,"arrive unspotted")
		expect(g.job.clock==0. and not g.controls.held().has("run"),"start manually")
		driver.steer(Vector2.ZERO,false)
	else:
		await wait_for_room("fight",true,i==12)
		expect(g.mode=="fight" and g.beat.id==NAMES[i] and g.run.link<0,"entered floor")
		if i==14:expect(g.fight.sim.breached and g.run.hot_from==8,"later alert carries")
		if i==12:expect(not g.fight.sim.breached and g.run.hot_from<0,"no forced alarm before lift")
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
	g._load_override=false
	g.enter(g.lookup.f07)
	g._load_override=true
	g._transition(g.lookup.gondola)
	await wait_for_room("track")
	await mount_link(13)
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
	branch=14
	driver.tap(KEY_F)
	await wait_for_room("off")
	await mount_link(14)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var tier:=0
	if args.size()>0 and DisplayServer.get_name()!="headless":
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		tier=int(args[1]) if args.size()>1 else 1
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true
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
