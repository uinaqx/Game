## Exercise the same asynchronous transfer and incremental world construction
## as a native run, including flight mode mouse capture and a death on deck.
extends SceneTree
var g
var calls:=0
var failures:=0
var curtains:=0
var slowest:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	calls+=1
	if ok:return
	failures+=1
	if failures<16:push_error(msg)
func settle(label:String,needs_curtain:bool=true)->void:
	if needs_curtain:check(g.transfer.active,label+" no visible loading")
	if not g.transfer.active:return
	curtains+=1
	var stages:=[]
	var steps:=0
	var peak:=0
	var progress:=.0
	var time:=Time.get_ticks_usec()
	while g.transfer.active and steps<2700:
		var phase:int=g.transfer.phase
		if not phase in stages:stages.append(phase)
		if steps==2:
			var before:int=g.run.at
			g.action("retry");g.action("new");g.action("pause");g.action("breach")
			check(before==g.run.at and g.transfer.active,label+" interrupted by input")
		var start:=Time.get_ticks_usec()
		g.advance(1./30.)
		peak=maxi(peak,Time.get_ticks_usec()-start)
		check(g.transfer._progress+.0001>=progress,label+" progress regressed")
		progress=g.transfer._progress
		steps+=1
		if phase==1 and g.transfer._worker and g.transfer._worker.is_alive():await process_frame
		elif steps%3==0:await process_frame
	slowest=maxi(slowest,peak)
	check(not g.transfer.active and stages==[0,1,2,3,4,5],label+" incomplete "+str(stages))
	print(label," ",g.mode," steps=",steps," peak draw work ms=",snappedf(peak*.001,.01)," elapsed ms=",snappedf((Time.get_ticks_usec()-time)*.001,.1))
func key(k:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k;e.physical_keycode=k;e.pressed=pressed
	g._input(e)
func run()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	g.controls.touch=false;g.controls.pad=false
	g._load_override=true
	g.fresh()
	await settle("boot")
	check(g.tutorial!=null and g.beat.id=="tutorial","induction before first call")
	g.enter(g.lookup.failure)
	await settle("call",false)
	check(g.mode=="film" and g.beat.id=="failure","initial movie")
	g.enter(g.lookup.f00)
	await settle("first room",false)
	check(g.mode=="fight" and not g.controls.wants_lock(),"knife first")
	g.action("rifle");g.advance(.05)
	check(g.fight.sim.player.hand=="knife","first room lock")
	g.run.choice=0
	for id in ["f01","inspection","service_stair","roofs","infirmary","skiff","gondola","bells","mirrors","f11"]:
		g.enter(g.lookup[id])
		await settle(id)
		check(g.beat.id==id,"wrong destination "+id)
		if id=="inspection":
			check(g.sneaking() and g.controls.wants_lock() and g.fight.surveillance!=null,"live yard")
			key(KEY_CTRL,true);key(KEY_CTRL,false)
			key(KEY_G,true);key(KEY_G,false)
			g.advance(1./30.)
			check(g.fight.sim.low and g.fight.sim.throwing>0.,"input after yard loading")
		elif id in ["f01","f11"]:
			check(g.controls.wants_lock() and g.mode=="fight","aim lock "+id)
			g.action("pause")
			check(not g.controls.wants_lock() and g.mode=="pause","release for pause")
			g.action("resume")
			check(g.controls.wants_lock(),"resume capture")
		elif id in ["service_stair","infirmary"]:
			check(g.mode=="passage" and g.prompt()=="","approach")
			key(KEY_W,true)
			for i in 225:
				g.advance(1./30.)
				if g.prompt()!="":break
			key(KEY_W,false)
			if id=="infirmary":
				check(g.prompt()=="开门","door prompt")
				g.action("breach")
				g.action("breach")
				check(g.run.pier and g.passage.open and not g.transfer.active,"continued walk through sliding door")
				key(KEY_W,true)
				for i in 237:
					g.advance(1./30.)
					if g.prompt()!="":break
				key(KEY_W,false)
			check(g.prompt()==("登艇" if id=="infirmary" else "进入天台"),"approach second action")
			g.action("breach")
			await settle("F "+id)
			check(g.job_id==("skiff" if id=="infirmary" else "roofs"),"job after "+id)
			continue
		else:
			check(g.mode=="work" and is_instance_valid(g.job) and not g._wait_job,"job ready "+id)
			g.advance(.032)
			if id=="skiff":
				g.job.course=645.98;g.job.speed=11.3;g.job.stage=2;g.job.next=g.job.GAPS.size()
				g.advance(.036)
				check(g.job.gunning() and g.controls.wants_lock() and g.run.stage==3,"deck switch")
				g.job.damage(999)
				g.advance(.03)
				check(g.mode=="failed" and not g.controls.wants_lock(),"death clears lock")
				g.action("retry")
				await settle("skiff retry")
				check(g.job.gunning() and g.job.hp==g.job.max_hp and g.controls.wants_lock(),"direct skiff checkpoint")
				g.action("pause")
				check(g.mode=="pause" and not g.controls.wants_lock(),"turret lock lost on pause")
				g.action("resume")
				check(g.controls.wants_lock(),"turret lock resumed")
	g.menu()
	for id in ["skiff","roofs","gondola","mirrors","bells"]:
		g.practice(id)
		await settle("practice "+id)
		check(g.mode=="brief","practice brief "+id)
		g.action("launch")
		check(g.mode=="work" and is_instance_valid(g.job),"practice starts "+id)
		g.advance(.051)
		g.menu()
	g.practice_range()
	await settle("range")
	check(g.mode=="fight" and g.fight.is_range and g.controls.wants_lock(),"training")
	g.menu()
	g.fresh()
	g.advance(.08);g.advance(.08)
	g.free()
	for frame in 5:await process_frame
	print("Async loading and input ",calls," checks ",failures," failures, ",curtains," loads. Slowest commit ",snappedf(slowest*.001,.1),"ms")
	quit(int(failures>0))
