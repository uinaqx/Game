## Match every animated threshold using the actual transfer state machine,
## streaming survey, player input, HUD and a real campaign checkpoint.
extends SceneTree
const Keys=preload("campaign_keys.gd")
const Store=preload("res://story/storage.gd")
var g
var keys:Keys
var tests:=0
var errors:=0
var shots:=""
var steps:=0
var id:=""
var seen:={}
var reduced:=false
var moved:=0.
var total:=0
var cage:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	tests+=1
	if ok:return
	if errors<14:printerr("FAIL ",id," ",msg)
	errors+=1
func snapshot(cut:String)->void:
	if shots=="" or seen.has(cut) or reduced:return
	seen[cut]=true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(not pic.is_empty(),"empty shot")
	if cut=="match":
		var lo:=1.
		var hi:=0.
		for i in range(9,92,2):
			for j in range(9,92,2):
				var value:=pic.get_pixel(i*pic.get_width()/100,j*pic.get_height()/100).get_luminance()
				lo=minf(lo,value);hi=maxf(hi,value)
		check(hi-lo>.29,"lens covered by foreground")
	pic.save_jpg(shots+"/"+id+"-"+cut+".jpg",.953)
func settle(door:bool)->void:
	var trans=g.transfer
	var frames:=0
	var x:=-1.
	var last:Vector3
	while trans.active and frames<1600:
		check(not g.controls.wants_lock(),"aim active before control")
		check(trans._progress+.0001>=x,"reverse progress")
		x=trans._progress
		if frames==1 and door:
			keys.tap(KEY_F);keys.tap(KEY_J);keys.tap(KEY_P)
			check(g.mode=="passage" and trans.active,"second interaction")
		g.advance(1./30.)
		frames+=1
		if door:
			check(g.cam.global_transform.is_finite(),"camera state")
			if trans.phase==1:await snapshot("closed")
			if trans.phase==2:await snapshot("aligned")
			if trans.phase>=3 and cage:
				check(g.job and g.job.clock==0.,"lift moved while boarding")
				if trans.phase==5 and trans.tail>=.034:await snapshot("rider")
			elif trans.phase>=3:
				var sim=g.fight.sim
				check(sim.elapsed==.0 and sim.stats.shot==0 and sim.player.hp==sim.player.max_hp,"world clock advanced behind door")
				if trans.phase==3:await snapshot("match")
				if trans.phase==5 and not reduced:
					var unit=g.fight.actors[0]
					if trans.tail==.0:last=unit.global_position
					else:check(last.distance_to(unit.global_position)<.45,"entrance step")
					moved+=last.distance_to(unit.global_position)
					last=unit.global_position
					if trans.tail>=.075:await snapshot("opening")
					if trans.tail>=.16:await snapshot("part")
					if trans.tail>=.236:await snapshot("stride")
					if trans.tail>=.313:await snapshot("inside")
					if trans.tail>=.39:await snapshot("clear")
					if trans.tail>=.49:await snapshot("settled")
		if frames%4==0 or trans.phase==1:await process_frame
	steps+=frames
	check(frames<1600 and not trans.active and trans._sill==null,"transition completion")
func walk(source:int)->void:
	seen.clear()
	cage=source==13
	moved=.0
	g.shelf.prefs.reduced=reduced
	g.shelf.prefs.quality=0 if reduced else 1
	g.run=Store.start(5341);g.run.choice=1;g.run.armed=true
	g.run.hot_from=6 if source in [6,8,9,10,13,14] else -1
	g._transition(g.lookup[id])
	await settle(false)
	if source in g.Link.JOINED:
		var deck=g.fight.approach_deck
		var stage=g.fight
		var controller=g.fight.sim
		var coat=g.fight.actors[0]
		var prior:Vector3=controller.player.pos
		check(g.mode=="fight" and not g.passage and deck.link==source,"fully loaded shared arrival")
		check(g.run.link==source and g.shelf.slot.link==source,"approach checkpoint")
		check(controller.space.used_bake and not controller.foes.is_empty() and controller.stats.shot==0,"preloaded route and defenders")
		for i in range(340):
			if g.mode=="comic_read":
				check(source==3,"only stairs have a mid-walk comic")
				keys.tap(KEY_F)
			keys.joined_deck()
			g.advance(1./30.)
			check(stage==g.fight and controller==g.fight.sim and not g.transfer.active,"cross without a curtain")
			var distance:float=controller.player.pos.distance_to(prior)
			check(distance<.48 and g.cam.global_transform.is_finite(),"continuous ground and view")
			prior=controller.player.pos
			moved+=distance
			if g.mode=="fight" and deck.progress()>.76:await snapshot("approach")
			if deck.crossed:break
			if i%5==0:await process_frame
		keys.steer(Vector2.ZERO,false)
		check(deck.crossed and g.run.link<0 and g.shelf.slot.link<0 and g.mode=="fight","walked into same room")
		check(g.fight.actors[0]==coat and coat.position.distance_to(prior)<.002 and moved>=deck._extent-(1.3 if source in [0,4,9] else .1),"same operator and feet")
		check(g.controls.wants_lock() and controller.player.hand=="rifle","original weapon and view")
		check(not g.fight.infiltrating or controller.breached==(g.run.hot_from>=6),"alarm on threshold")
		await snapshot("match")
		total+=1
		print("Walked straight into ",id," reduced ",reduced," meters ",moved)
		return
	check(g.mode=="passage" and g.passage.link==source,"loaded passage")
	check(g.run.link==source and g.shelf.slot.link==source,"approach checkpoint")
	keys.tap(KEY_F)
	for i in range(450):
		if g.prompt()!="":break
		keys.walk(1./30.)
		g.advance(1./30.)
		if i%5==0:await process_frame
	keys.steer(Vector2.ZERO,false)
	check(not g.transfer.active and g.prompt()!="","ready at door")
	await snapshot("approach")
	keys.tap(KEY_F)
	if cage:
		var lifted=g._boarder.car
		check(not g.transfer.active and g._boarder.boarding,"board without a second load")
		for frame in 160:
			if g.mode!="passage":break
			if frame==1:
				keys.tap(KEY_F)
				keys.tap(KEY_J)
				check(g._boarder.boarding,"cannot double board")
			check(not g.transfer.active and lifted.clock==.0 and g.cam.global_transform.is_finite(),"continuous ride camera")
			g.advance(1./30.)
		check(lifted==g.job,"same car after boarding")
		await snapshot("rider")
		check(g.run.link<0 and g.shelf.slot.link<0 and g.mode=="work" and g.beat.id=="gondola","boarding checkpoint")
		check(not g.job.streaming and g.job.clock==.0 and not g.job.first_contact,"lift ready after boarding")
		g.advance(1./30.)
		check(g.job.clock>.0,"lift motion")
		await snapshot("play")
		total+=1
		return
	check(g.transfer.active and g.transfer.crossing==(not reduced),"transition mode")
	await settle(true)
	check(g.run.link<0 and g.shelf.slot.link<0 and g.fight.sim.space.used_bake,"room checkpoint")
	check(g.mode=="fight" and g.beat.id==id,"arrived")
	check((g.fight.infiltrating and g.fight.sim.breached)==(g.run.hot_from>=6),"guard state")
	check(g.fight.actors[0].position.distance_to(g.fight.sim.player.pos)<.002,"actor meets simulation")
	if not reduced:check(moved>1.75 and moved<2.1,"travel distance")
	check(g.fight.sim.player.hand=="rifle" and g.controls.wants_lock(),"input returned with equipped weapon")
	g.advance(1./30.)
	await snapshot("play")
	print("Crossed ",id," reduced ",reduced," meters ",moved," locked ",(g.fight.infiltrating and g.fight.sim.breached))
	total+=1
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[0]!="full" and DisplayServer.get_name()!="headless":
		shots=args[0]
		DirAccess.make_dir_recursive_absolute(shots)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.sound.enabled=false
	root.add_child(g);g.set_process(false)
	g._load_override=true;g.controls.touch=false;g.controls.pad=false
	keys=Keys.new(g)
	for mini_mode in ([false,true] if shots=="" else [false]):
		reduced=mini_mode
		for where in Store.LINKS:
			if args.size()>1 and where not in args:continue
			id=where
			await walk(Store.LINKS[id])
	g.free()
	for j in 3:await process_frame
	print("Thresholds ",total," visits ",steps," frames ",tests," checks, ",errors," failures")
	quit(int(errors>0))
