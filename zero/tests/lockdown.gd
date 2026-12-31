## Persistent alarm. Exercise the real input queue and save slot across
## sight loss, death, a chapter break, a door, old saves and practice.
extends SceneTree
const Store=preload("res://story/storage.gd")
const Keys=preload("campaign_keys.gd")
const DT:=1./30.
var g
var controls:Keys
var tests:=0
var errors:=0
var mode:=""
var root_index:=6
func _initialize()->void:start.call_deferred()
func expect(ok:bool,desc:String)->void:
	tests+=1
	if ok:return
	errors+=1
	if errors<25:printerr("FAIL %s [%s / %s] %s"%[mode,g.mode,g.beat.id,desc])
func tick(n:int)->void:
	for j in n:g.advance(DT)
func begin(index:int)->void:
	g.menu();g._pilot=null
	g.run=Store.start(8784)
	g.run.choice=0;g.run.armed=true;g.run.weapon="rifle"
	g.enter(g.lookup["f%02d"%index])
	expect(not g.fight.sim.alert and g.run.hot_from==-1 and g.shelf.slot.hot_from==-1,"starts cool")
func fire()->void:
	controls.tap(KEY_J)
	tick(3)
	expect(g.fight.sim.stats.shot>=1 and g.fight.sim.alert and g.fight.sim.breached,"loud weapon starts combat")
	expect(g.fight.sim.notice_left>2.75 and not g.fight.sim.inherited,"notification on contact")
	expect(g.shelf.slot.hot_from==g.beat.index and g.shelf.good(g.shelf.slot),"saved before leaving room")
func restored()->void:
	var raw:String=g.shelf.dump()
	var copy:Dictionary=g.shelf.restore(JSON.stringify(g.shelf.slot))
	expect(copy.keys().size()==g.shelf.slot.size(),"cloud fields")
	for key in g.shelf.slot:
		if key in ["elapsed","lap"]:
			expect(is_equal_approx(copy.get(key,-1.),g.shelf.slot[key]),"cloud time "+key)
		else:expect(copy.get(key)==g.shelf.slot[key],"cloud serialization "+key)
	g.menu()
	g.shelf.slot={}
	expect(g.shelf.read(raw),"local read")
	g.resume()
	expect(g.shelf.good(g.run) and g.run.hot_from==root_index,"checkpoint arrived")
func held(i:int)->void:
	var sim=g.fight.sim
	expect(g.mode=="fight" and sim.index==i and sim.alert and sim.inherited and sim.breached,"arrives under alert")
	expect(sim.notice_left>2. and sim.alarms==1 and sim._reserve and not sim._searching,"all responders ready")
	expect(g.sound._mode==g.sound.SKIRMISH[i] and g.run.hot_from==root_index,"score and first alarm intact")
	expect(sim._reinforcements.size()+sim.foes.size()==sim.total,"no duplicate reinforcements")
	expect(sim.foes.any(func(f):return f.reserve_guard),"defends rear gate")
	var p:Vector3=sim.player.pos
	sim.player.pos=sim.exit_point()
	expect(not sim.at_exit(),"exit cannot skip defenders")
	sim.player.pos=p
	sim.mobilize()
	expect(sim.alarms==1,"idempotent alarm")
func first_contact()->void:
	mode="inspection"
	g.run=Store.start(19);g.run.armed=true;g.run.choice=1
	g.enter(g.lookup.inspection)
	controls.tap(KEY_J);tick(4)
	expect(g.fight.sim.alert and not g.fight.sim.breached and g.run.hot_from==-1,"unconnected yard")
	g.enter(g.lookup.f06)
	expect(not g.fight.sim.alert and not g.fight.sim.inherited,"not carried to dock")
	mode="search"
	var s=g.fight.sim
	s._investigate_body(Vector3(-6.,0.,-12.))
	tick(3)
	expect(s.alert and s._searching and not s.breached and g.shelf.slot.hot_from==-1,"body report alone")
	restored_quiet()
	mode="break cover"
	fire()
	root_index=6
	var sim=g.fight.sim
	# Hide behind a locked partition for longer than the old contact timeout.
	# Stops here isolate the exact line-of-sight timeout from moving patrols.
	sim._unseen=sim.SEARCH_TIME+3.
	sim._noise_age=sim.SEARCH_TIME+3.
	for f in sim.foes:f.stun=3.;f.saw=false
	tick(32)
	expect(sim.breached and sim.alert and not sim._searching and sim.alerts_cleared==0,"loss of sight never restores the route")
	restored()
	held(6)
	mode="death"
	for j in 1950:
		g.advance(DT)
		if g.mode=="failed":break
	expect(g.mode=="failed" and g.shelf.slot.hot_from==6,"death keeps alert")
	g.action("retry")
	held(6)
	g.action("pause");g.action("retry")
	held(6)
	expect(g.run.lost==1,"single death counted")
func restored_quiet()->void:
	g.menu();g.resume()
	expect(not g.fight.sim.alert and g.run.hot_from==-1,"quiet checkpoint")
func spotted(index:int)->void:
	# No shot and no scripted call to _trigger. Walk into the lead guard's
	# view; the sighting itself must be saved on the first combat frame.
	mode="visual %d"%index
	root_index=index
	begin(index)
	var sim=g.fight.sim
	var guard:Dictionary=sim.foes[0]
	var trail:Array=sim.paths[0]
	var p:Vector3=guard.pos.move_toward(trail[1],1.97)
	expect(sim.space.clear(p) and sim.is_visible(guard,p,false),"unobstructed approach")
	sim.player.pos=p
	for j in 90:
		tick(1)
		if sim.breached:break
	expect(sim.breached and sim.alert and not sim.inherited and sim.notice_left>3.,"seen without opening fire")
	expect(sim.stats.shot==0 and sim.kills==0,"no weapon used")
	expect(g.run.hot_from==index and g.shelf.slot.hot_from==index,"sighting saved at once")
	expect(g.sound._mode==g.sound.SKIRMISH[index],"immediate combat music")
	restored()
	held(index)
	if index<11:
		g.enter(g.lookup["f%02d"%(index+1)])
		held(index+1)
func passage(source:int,index:int)->void:
	var to:String="f%02d"%index
	g._transition(g.lookup[to])
	expect(g.mode=="fight" and g.fight.approach_deck.danger and g.run.link==source,"lit alarm route")
	restored()
	var deck=g.fight.approach_deck
	var room=g.fight
	expect(g.mode=="fight" and deck.danger and deck.link==source,"resumed managed crossing")
	controls.tap(KEY_F);tick(2)
	expect(not deck.crossed and not deck._sill_open,"no remote use")
	for t in 400:
		if deck.crossed:break
		controls.joined_deck()
		g.advance(DT)
	controls.steer(Vector2.ZERO,false)
	expect(g.mode=="fight" and room==g.fight and deck.crossed,"same room through entry")
	expect(g.run.link==-1 and g.run.hot_from==root_index,"link reset")
	held(index)
func test_midrun(index:int)->void:
	mode="floor %d"%index
	root_index=index
	begin(index)
	fire()
	restored()
	held(index)
	if index==6:
		g.enter(g.lookup.splinter)
		g._jump_dialog()
		expect(g.mode=="fight" and g.fight.approach_deck.link==6 and g.fight.approach_deck.danger,"skipping movie preserves alarm")
		passage(6,7)
	if index==8:passage(8,9)
	if index==9:passage(9,10)
	if index==10:passage(10,11)
	for i in range(index+1,12):
		g.enter(g.lookup["f%02d"%i])
		held(i)
	if index==7:
		for id:String in ["gondola","bells","mirrors"]:
			g.enter(g.lookup[id])
			expect(g.mode=="work" and g.run.hot_from==7,"alarm during panel")
			restored()
			expect(g.beat.id==id and g.run.hot_from==7,"alarm after restoring panel")
func isolate()->void:
	mode="training"
	var old:Dictionary=g.shelf.slot.duplicate(true)
	g.practice_fight(8)
	expect(not g.fight.sim.alert and g.run.hot_from==-1,"practice independent")
	controls.tap(KEY_J);tick(3)
	expect(g.fight.sim.breached and g.shelf.slot==old,"practice does not overwrite campaign")
	g.action("retry")
	expect(not g.fight.sim.alert and g.shelf.slot==old,"training reset")
	g.menu();g.resume();held(11)
	mode="migration"
	var before:=old.duplicate(true)
	before.erase("link");before.erase("hot_from")
	var upgraded:Dictionary=g.shelf.restore(JSON.stringify(before))
	expect(not upgraded.is_empty() and upgraded.hot_from==-1 and upgraded.link==-1,"v4 from 1.3")
	before.link=0
	expect(g.shelf.restore(JSON.stringify(before)).is_empty(),"wrong destination")
	before.link=-1
	for bad in [0,1,3,5,7.5,12,13,999,"6",null]:
		before.hot_from=bad
		expect(g.shelf.restore(JSON.stringify(before)).is_empty(),"corrupt alarm")
	g.fresh()
	expect(g.run.hot_from==-1 and g.run.link==-1,"fresh run")
func start()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.skip_view=true
	root.add_child(g)
	g.set_process(false);g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.difficulty=1
	g.controls.touch=false;g.controls.pad=false
	controls=Keys.new(g)
	first_contact()
	for i in ([6,7,8,9,10,11] if "full" in OS.get_cmdline_user_args() else [7]):spotted(i)
	for i in ([6,7,8,9,10,11] if "full" in OS.get_cmdline_user_args() else [6,7,9,10]):test_midrun(i)
	isolate()
	g.free()
	for j in 3:await process_frame
	print("Lockdown ",tests," checks, ",errors," failures")
	quit(int(errors!=0))
