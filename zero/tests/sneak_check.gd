## Infiltration, contacts, checkpoint migration and actual input bindings.
extends SceneTree
const Yard=preload("res://combat/infiltration.gd")
const Map=preload("res://world/layout.gd")
const Space=preload("res://combat/sim_space.gd")
const Storage=preload("res://story/storage.gd")
const Keys=preload("campaign_keys.gd")
var errors:=0
var checks:=0
var g
var keys:Keys

func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if errors<15:push_error(what)
	errors+=1

func make(difficulty:int=1)->Yard:
	var yard:=Yard.new()
	yard.setup(13,difficulty,{},Map.map(13),711)
	yard.equip("rifle")
	return yard
func play(s:Yard,n:int)->void:
	for i in n:s.tick(1./60.,Vector2.ZERO,Vector3.INF,{})
func check_sight()->void:
	var s:=make()
	var guard:Dictionary=s.foes[0]
	guard.pos=Vector3(4.,0.,3.);guard.yaw=0.
	# Chest-high concrete barrier spans this lane.
	check(s.is_visible(guard,Vector3(4.,0.,-.97),false),"standing in the open")
	check(not s.is_visible(guard,Vector3(4.,0.,-.97),true),"crouching behind low barrier")
	check(not s.is_visible(guard,Vector3(4.,0.,4.9),false),"behind sentry")
	guard.pos=Vector3(-5.,0.,3.5)
	check(not s.is_visible(guard,Vector3(-5.,0.,-3.),false),"standing behind container")
	var covered:=0
	var unblocked:=0
	for i in 200:
		s.elapsed=i*.043
		s._sweep_lights()
		for j in s.TOWERS.size():
			var p:Vector3=s.lights[j]
			if s.light_clear[j]:
				if not s.space.clear(Vector3(p.x,.0,p.z)):continue
				s.player.pos=Vector3(p.x,.0,p.z)
				s._detect(.0)
				check(s.lit,"unblocked shaft")
				unblocked+=1
			elif p.y>=1.2:
				s.player.pos=Vector3(p.x,.0,p.z)
				s._detect(.0)
				check(not s.lit,"sweep through high cover")
				covered+=1
	check(covered>10 and unblocked>90,"synchronized visibility sample")
	s.power=0
	s._detect(.0)
	check(not s.lit and not s.lamp_on(),"blackout")
	print("Sweep samples ",unblocked," clear, ",covered," obstructed")
func rules()->void:
	for level in 3:
		var s:=make(level)
		check(s.foes.size()==5 and not s.alert and s.lamp_on(),"patrol boot")
		s.player.pos=s.EXIT
		s.use()
		check(not s.won and s.prompt()=="","cannot exit before reader")
		var f:Dictionary=s.foes[0]
		s.player.pos=f.pos-s.forward(f)*1.54
		check(s.behind()==0 and s.prompt()=="无声制服","close from behind")
		s.use()
		play(s,14)
		check(s.player.action=="restrain" and f.action=="restrained","paired contact")
		play(s,26)
		check(s.stats.quiet==1 and s.kills==1 and not s.alert and s.stealth_count==1 and f.hp<=0.,"quiet restraint")
		s._trigger()
		var backup:=["grenadier"] if level<2 else ["grenadier","marksman"]
		check(s._reinforcements==backup,"customs dispatch by difficulty "+str(level))
		s.player.pos=Vector3(6.72,0.,-23.18)
		s.use()
		check(s.power==1 and s._reinforcements.is_empty() and s.lamp_on(),"radio cancels backlog")
		s.player.pos=Vector3(-8.5,0.,-17.32)
		s.use()
		check(s.power==1,"exclusive reader")
		s.player.pos=s.EXIT
		s.use()
		check(s.won and s.foes.size()>s.kills,"escape before clearing yard")
		s=make(level)
		var r:Dictionary=s.foes[0]
		s.player.pos=r.pos+s.forward(r)*2.21
		for j in 19:s._detect(Yard.PERCEPTION)
		check(s.alert and s.alarms==1,"alarm from clear sight")
		s.player.pos=s.EXIT+Vector3(-10.7,0.,.6)
		for j in 86:s._detect(Yard.PERCEPTION)
		check(not s.alert and s.alerts_cleared==1 and s.suspicion<.01,"lose contact")
		s=make(level)
		s.player.pos=Vector3(-8.5,0.,-17.32)
		s.use()
		check(s.power==0 and not s.lamp_on(),"left cuts lamps")
		s._trigger()
		check(s._reinforcements.size()>0,"radio stays up")
		for side in 2:
			s=make(level)
			s.restore_reader(side,2,9)
			check(s.stats.alarms==2 and s.stats.quiet==2 and s.kills==2 and s.foes[0].hp<=0. and s.foes[3].hp<=0.,"restore patrol")
			check(s.space.clear(s.player.pos) and s.low and s.power==side and s.lamp_on()==(side==1),"safe checkpoint")
			play(s,161)
			check(not s.alert and s.player.hp==s.player.max_hp,"resume grace")
		s=make(level)
		s.player.pos=Vector3(-4.5,0.,3.5)
		s.toss(Vector3.FORWARD)
		check(s.arc_end.z>1.33,"no toss through container wall")
		play(s,38)
		check(s.stats.lures==1 and s.ringing>0.,"impact once")
		s.toss(Vector3.FORWARD)
		check(s.throwing<=0.,"lure cooldown")
func evasion()->void:
	var sheet:=Map.map(13)
	var packed:=Space.new(sheet)
	var live:=Space.new(sheet,false)
	check(packed.used_bake and not live.used_bake and packed.corners==live.corners,"precomputed turn points")
	check(packed.costs==live.costs,"all route distances are identical")
	var moved:Dictionary=sheet.duplicate(true)
	moved.blocks[0].rect.position.x+=.1
	check(not Space.new(moved).used_bake,"changed collision survey invalidates table")
	for diff in 3:
		var s:=make(diff)
		s.low=true;s.player.pos=s.foes[0].pos-s.forward(s.foes[0])*2.38
		s.tick(1./30.,Vector2.LEFT,Vector3.INF,{})
		check(not s.foes[0].heard and s.foes[0].listen<=.0,"crouch on first movement")
		s=make(diff)
		s.press("attack")
		var last:=Vector3.INF
		for j in 501:
			if s._searching:
				if not last.is_finite():last=s._contact
				s.low=true
			s.tick(1./60.,Vector2.LEFT if j<185 else Vector2.ZERO,Vector3.INF,{})
			if s.lost or s.alerts_cleared>0:break
		check(last.is_finite() and last.distance_to(s.player.pos)>5.,"searched an old position")
		check(not s.lost and s.alerts_cleared==1 and s.alarms==1 and not s.alert,"lost pursuers in live simulation")
		check(s.power==-1 and not s.won,"objective still required")
		s.press("attack")
		play(s,5)
		check(s.alert and s.alarms==2,"re-alert after evasion")

func migration()->void:
	var store:=Storage.new()
	store.testing=true
	store.open(g.cuts)
	for i in 80:
		# v3 positions shift by inspection, four exterior ground missions,
		# the first lift, rail depot, greenhouse, road, flight, ferry, second
		# lift and radar station. The two lifts remain replayable.
		var k:=i+6*int(i>=9)+int(i>=13)+6*int(i>=48)
		var old:=Storage.start(491)
		old.at=i;old.version=3;old.choice=1;old.weapon="pistol";old.kills=14
		for field in ["reader","incidents","bypassed","silent"]:old.erase(field)
		if i==33:old.stage=3;old.pier=true
		if i==12:old.deck=2
		var local:=JSON.stringify({"story":"0.2","revision":3,"run":old,"seen":i,"watched":i==79,"best":{"battle0_1":20.}})
		check(store.read(local),"1.1 migration "+str(i))
		check(store.seen==k and store.slot.at==k and store.slot.weapon=="pistol" and store.slot.kills==14,"1.1 beat "+str(i))
		var recovered:=store.restore(JSON.stringify(old))
		check(recovered.get("at")==k and recovered.get("version")==6,"cloud beat "+str(i))
		check(store.read(store.dump()) and store.seen==k and store.slot.at==k,"no second shift "+str(i))
		if i==33:check(store.slot.stage==3 and store.slot.pier and g.cuts[k].id=="skiff","retain boat")
		if i==79:check(store.watched and g.cuts[k].id=="credits","keep unlocked ending")
	var current:=Storage.start(13)
	current.at=9;current.reader=1;current.bypassed=5;current.incidents=1;current.lap=23.25
	check(store.restore(JSON.stringify(current)).bypassed==5,"route snapshot")
	for key in {"reader":2,"incidents":-1,"bypassed":32,"at":10}:
		var wrong=current.duplicate(true)
		wrong[key]={"reader":2,"incidents":-1,"bypassed":32,"at":10}[key]
		check(store.restore(JSON.stringify(wrong)).is_empty(),"reject "+key)
func gamepad(button:int)->void:
	var ev:=InputEventJoypadButton.new()
	ev.button_index=button
	for edge:bool in [true,false]:
		ev.pressed=edge
		g.controls.feed(ev)
func input()->void:
	g.controls.touch=false;g.controls.pad=false
	g.practice_fight(13)
	var s=g.fight.sim
	keys.tap(KEY_F)
	check(s.power==-1 and not s.alert,"F in the open")
	keys.tap(KEY_CTRL)
	keys.tap(KEY_G)
	check(s.low and s.throwing>0. and s.casting>0.,"keyboard")
	for i in 25:
		g.advance(1./30.)
		if i==2:check(g.fight.actors[0].shell_cast>0.,"hand cast")
	check(s.stats.lures==1 and s.case_timer>0. and s.foes.any(func(f):return f.listen>0.),"patrol diverted")
	keys.tap(KEY_CTRL)
	keys.tap(KEY_J)
	g.advance(.054)
	check(not s.low and s.alert and s.alarms==1 and g.sound._mode=="alarmyard","firing alert")
	g.practice_fight(13)
	s=g.fight.sim
	gamepad(JOY_BUTTON_RIGHT_STICK)
	gamepad(JOY_BUTTON_DPAD_DOWN)
	check(s.low and s.throwing>0.,"gamepad")
	s.player.pos=Vector3(-8.5,0.,-17.32)
	gamepad(JOY_BUTTON_A)
	check(s.power==0,"A on reader")
	g.advance(.18);g.advance(.18)
	s.player.pos=s.EXIT
	gamepad(JOY_BUTTON_A)
	check(g.shelf.records.has("battle13_1N") and g.shelf.records.has("battle13_1Q"),"both silent records")
	check(g.mode=="result" and g.summary.faults==0 and not g.shelf.slot.has("at"),"practice isolation")
	g.action("retry")
	check(g.fight.sim.power==-1 and g.fight.sim.elapsed<.02 and g.run.lap==.0,"full retry in practice")
	g.menu()
	g.run=Storage.start(982)
	g.enter(g.lookup.inspection)
	for i in 13:g.advance(1./30.)
	s=g.fight.sim;s.player.pos=Vector3(-8.5,0.,-17.32)
	g.action("breach")
	var elapsed:float=g.run.lap
	check(elapsed>.4 and g.shelf.slot.reader==0,"timed reader save")
	g.menu();g.resume()
	s=g.fight.sim
	check(s.power==0 and s.low and g.run.lap==elapsed and g.shelf.slot.reader==0,"resume at reader")
	for i in 16:g.advance(1./30.)
	s.player.pos=s.EXIT
	g.action("breach")
	check(g.mode=="comic_read" and g.pages20.source=="inspection" and g.pages20.dest=="f14","north gate opens the runway interlude")
	check(g.pages20.index==0 and g.pages20.count()==2 and "f14_opening_01" in g.pages20.current_ids(),"meet the partner")
	keys.tap(KEY_LEFT)
	check(g.mode=="comic_read" and g.pages20.index==0,"first page cannot go backwards")
	keys.tap(KEY_RIGHT)
	check(g.pages20.index==1 and "f14_opening_05" in g.pages20.current_ids(),"second page reaches the apron")
	keys.tap(KEY_LEFT)
	keys.tap(KEY_RIGHT)
	keys.tap(KEY_SPACE)
	check(g.beat.id=="f14" and g.run.silent and g.run.reader==-1 and g.run.lap==.0,"north gate continues campaign")
	for i in range(1,6):
		var uid:="f14_opening_%02d"%i
		check(g.run.radio_log.count(uid)==1 and not g.field_radio.queue.any(func(row):return row[3]==uid),"record once, no replay "+uid)
func run()->void:
	check_sight()
	rules()
	evasion()
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	keys=Keys.new(g)
	migration()
	input()
	g.free()
	for i in 3:await process_frame
	print("Infiltration ",checks," checks, ",errors," failures")
	quit(int(errors>0))
