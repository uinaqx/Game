## Restore a non-default pairing across a checkpoint, two puzzles, transitions,
## the optional transfer tape and both infiltration and live fire.
extends SceneTree
const S=preload("res://story/storage.gd")
const L=preload("res://combat/loadout.gd")
const Lines=preload("res://story/script18.gd")
const Controls=preload("campaign_keys.gd")
var errors:=0
var count:=0
var g
func _initialize():begin.call_deferred()
func check(ok:bool,note:String)->void:
	count+=1
	if ok:return
	if errors<15:push_error("Inventory / "+note)
	errors+=1

func saved()->void:
	var other:=S.new()
	other.testing=true
	other.cuts=g.cuts
	check(other.read(g.shelf.dump()),"read disk JSON")
	var raw:=JSON.stringify(g.shelf.slot)
	check(raw.length()<16384,"cloud size")
	check(JSON.stringify(other.slot)==raw,"stable disk copy at "+str(g.run.at))
	check(JSON.stringify(other.restore(raw))==raw,"stable cloud copy")
	g.menu()
	g.shelf.slot=other.slot
	g.resume()

func inspect(sim)->void:
	check(sim.loadout==["knife","pistol","smg","shotgun"],"non-default slots retained")
	check(sim.player.hand=="smg" and sim.player.ammo==9,"magazine retained")
	check(sim.player.suppressed,"permanent sidearm")
	check(sim.magazines.shotgun[0]==2,"other magazine")
	sim.press("rifle")
	check(sim._requested!="rifle","cannot select the uncarried rifle")
func begin():
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true;g.skip_view=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	var keys:=Controls.new(g)
	var location:=Vector3(.000925242900848389,.0,-7.0938549041748)
	var ground:={"site":7,"mask":2,"racks":[[],[]],"rows":[[1,"rifle",location.x,location.z,12,.0,.0,.0,false,-2.19020029322488]]}
	var fixed:=JSON.stringify(ground)
	for j in 12:
		var parsed=JSON.parse_string(fixed)
		var fresh:=preload("res://combat/drops.gd").clean(parsed)
		check(JSON.stringify(fresh)==fixed,"ground item survives local JSON round trips")
		fixed=JSON.stringify(fresh)
	g.fresh()
	check(g.tutorial!=null and not g.run.armed,"fresh tutorial")
	keys.key(KEY_SHIFT,true);keys.key(KEY_W,true)
	for i in 2:g.advance(1./30.)
	keys.key(KEY_SHIFT,false);keys.key(KEY_W,false)
	g.back()
	var progress:float=g.tutorial.distance
	check(progress>.0 and progress<g.tutorial.DIST,"capture partial step")
	saved()
	check(g.tutorial and is_equal_approx(progress,g.tutorial.distance),"restore partial exercise")
	g.menu()
	var save:=JSON.stringify(g.shelf.slot)
	g.action("library");g.action("tutorial")
	check(g.tutorial!=null and g.training,"independent induction")
	check(preload("tutorial_driver18.gd").walk(g),"finish practice")
	check(g.mode=="library" and save==JSON.stringify(g.shelf.slot),"return and preserve original")
	g.menu()
	var legacy:=S.start(7)
	legacy.armed=true;legacy.weapon="shotgun";legacy.at=g.lookup.inspection
	for k in ["tutorial","loot","partner_kit","loadout","puzzle","radio_log"]:legacy.erase(k)
	g.shelf.slot=g.shelf.restore(JSON.stringify(legacy))
	g.resume()
	check(g.tutorial==null and g.fight.is_yard and g.fight.sim.player.hand=="shotgun","1.7.1 enters yard")
	check(g.fight.sim.loadout==["knife","pistol","shotgun","rifle"],"old hand becomes slot 3")
	# Start the second leg with the loadout a player could choose at the rack.
	g.run.loadout=L.fresh("smg","shotgun")
	g.run.loadout.magazines.smg[0]=9
	g.run.loadout.magazines.shotgun[0]=2
	g.run.weapon="smg"
	g.run.choice=1
	g.run.clues=127
	for name in ["f01","inspection","f14","f16","service_stair","infirmary","f06","f07","f08","f10","f11"]:
		g.enter(g.lookup[name])
		saved()
		inspect(g.fight.sim if g.fight else g.passage.arms.sim)
		if name=="f14":
			g.run.partner_kit=L.fresh("lmg","sniper")
			L.restore(g.fight.sim,g.run.partner_kit,true)
			g._save_equipment()
		elif name=="f16":
			check(g.fight.sim.ally.loadout==["knife","pistol","lmg","sniper"],"partner uses own kit")
			for mask in 4:
				var sample:Dictionary=g.run.duplicate(true)
				sample.patrol={"task":2,"mask":3,"x":4.1,"z":-78.1,"seconds":22.5,"crossed":mask}
				var parsed:Dictionary=g.shelf.restore(JSON.stringify(sample))
				check(not parsed.is_empty() and parsed.patrol.crossed==mask,"crossed flag "+str(mask))
	g._transition(g.lookup.f07)
	check(g.mode=="fight" and g.run.link==6,"decontamination walk")
	saved()
	inspect(g.fight.sim)
	g.advance(.05)
	g._utter("link6")
	check(g.field_line.ends_with(Lines.text("link6")),"glove clue")
	var deck=g.fight.approach_deck
	g.fight.sim.player.pos=Vector3(.0,.021,deck.threshold_z+1.42)
	g.advance(.034)
	g.interact()
	for tick in 14:g.advance(.034)
	g.fight.sim.player.pos=Vector3(.0,.0,deck.threshold_z-1.)
	g.advance(.034)
	check(deck.crossed and g.run.link<0,"opened on site")
	check(g.field_line.ends_with(Lines.text("link6")) and g.line_left>.0,"uninterrupted field subtitle")
	inspect(g.fight.sim)
	g.enter(g.lookup.bells)
	for i in 150:g.advance(.04)
	for key in ["2","4","3"]:g.work_command(key)
	saved()
	check(g.job.save_code()==3 and not g.job.done,"restore correct prefix")
	for i in 150:g.advance(.04)
	g.work_command("1");g.work_command("4")
	saved()
	check(g.job.done and g.prompt()=="开门","solved panel remains open")
	g.enter(g.lookup.mirrors)
	g.work_command("5");g.work_command("4")
	var mask:int=g.job.save_code()
	saved()
	check(g.job.save_code()==mask and not g.job.done,"restore mirror angles")
	for n in 6:
		if g.job.done:break
		var command:String=g.job.pilot()
		if command!="":g.work_command(command)
		for i in 18:g.advance(.04)
	saved()
	check(g.job.done and g.prompt()=="进入","solved optics stays open")
	g.free()
	for frame in 18:await process_frame
	print("Equipment / travel / resume ",count," checks ",errors," failures")
	quit(int(errors>0))
