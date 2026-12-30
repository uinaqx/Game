## Walk every bunker entrance via _input and movement. F is the only way
## out. Each transition must retain weapon choice and the existing story.
extends SceneTree
const Storage=preload("res://story/storage.gd")
const Keys=preload("campaign_keys.gd")
const NEXT:=["splinter","gondola","bells","mirrors","down","approach"]
var g
var keys:Keys
var errors:=0
var checks:=0
func _initialize()->void:begin.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if errors<12:printerr("FAIL ",what," in ",g.beat.id)
		errors+=1

func sneak(index:int,hz:int,practice:=false)->void:
	var prev=g.shelf.slot.duplicate(true)
	if practice:g.practice_fight(index)
	else:g.enter(g.lookup["f%02d"%index])
	var sim=g.fight.sim
	var path:Array=sim.layout.line
	var wait_left:=.0
	var step:=0
	var taken:=false
	var used:=false
	var memories:=0
	check(g.sneaking() and sim.fortress and not g.fight.is_yard,"stage")
	check(g.sound._mode==g.sound.ROOM[index],"quiet music")
	keys.tap(KEY_F)
	check(not sim.won,"far F")
	keys.tap(KEY_CTRL)
	if sim.player.hand!="pistol":keys.tap(KEY_2)
	for tick in hz*54:
		if sim.lost or sim.alert or g.mode!="fight":break
		if sim.at_exit():
			check(g.prompt()==sim.TASK[index-6],"exit action")
			keys.steer(Vector2.ZERO,false)
			used=true
			keys.tap(KEY_F)
			break
		if index==10 and not taken and sim.behind()==sim.boss:
			check(g.prompt()=="无声制服","behind")
			keys.tap(KEY_F)
			taken=true
		var dir:=Vector2.ZERO
		wait_left=maxf(.0,wait_left-1./hz)
		while not taken and step<path.size() and wait_left<=.0:
			var dest:=Vector2(path[step][0],path[step][1])
			var delta:=dest-Vector2(sim.player.pos.x,sim.player.pos.z)
			if delta.length()<.23:
				if path[step].size()>2:wait_left=path[step][2]
				step+=1;continue
			dir=delta.normalized().rotated(g.fight.yaw)
			break
		keys.steer(dir,false)
		g.advance(1./hz)
		if g.mode=="film" and not g._insert.is_empty():
			memories+=1
			var where:Vector3=sim.player.pos
			var start:=float(sim.elapsed)
			check(index==7 and where.z<.0 and g.beat.id=="corner_b","wait for player to reach the bend")
			for i in 1000:
				if g.mode!="film":break
				g.advance(.06)
			check(g.mode=="fight" and g.fight.sim==sim and sim.player.pos==where,"return to same patrol")
			check(sim.elapsed==start and (g.run.clues&8)!=0,"patrol clock frozen during the memory")
		if tick==3:check(sim.low and sim.player.suppressed and sim.player.hand=="pistol","Ctrl/2")
	check(memories==int(index==7 and not practice),"one encounter with familiar duct")
	check(sim.won and sim.escaped and used and sim.alarms==0,"stealth exit %s %s age %.2f"%[sim.player.pos,step,sim.elapsed])
	check(sim.kills==int(index==10) and sim.stats.shot==0,"only warden restrained")
	var label:="battle%d_%d"%[index,g.shelf.prefs.difficulty]
	check(g.shelf.records.has(label+"Q") and g.shelf.records.has(label+"N")== (index!=10),"training medals")
	if practice:
		check(g.mode=="result" and g.summary.infiltrated and g.summary.faults==0,"practice debrief")
		check(g.shelf.slot==prev,"training isolated")
	else:
		check(g.beat.id==NEXT[index-6],"next story")
		check(g.run.weapon=="pistol" and g.run.silent and g.shelf.good(g.shelf.slot),"save")
		check(g.run.covert==(1<<(index-5))-1,"mask")
		check(g.shelf.restore(JSON.stringify(g.shelf.slot)).covert==g.run.covert,"restored mask")
	print("f%02d  %d Hz  %.2fs  %s  alarms %d  quiet %d"%[index,hz,sim.elapsed,g.beat.id,sim.alarms,sim.stats.quiet])

func begin()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true
	root.add_child(g);g.set_process(false);g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.controls.touch=false;g.controls.pad=false
	keys=Keys.new(g)
	for level in ([0,1,2] if "full" in OS.get_cmdline_user_args() else [1]):
		g.menu();g.shelf.prefs.difficulty=level
		g.run=Storage.start(1989)
		g.run.silent=true;g.run.choice=1
		for i in range(6,12):sneak(i,[24,30,60][level])
		g.menu();g.resume()
		check(g.beat.id=="approach" and g.run.covert==63,"continue")
		sneak(7,30,true)
	g.free()
	for t in 3:await process_frame
	print("Bunker keyboard ",checks," checks ",errors," failures")
	quit(int(errors>0))
