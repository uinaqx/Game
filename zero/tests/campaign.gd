extends SceneTree
const Pilot=preload("pilot.gd")
const Infiltration=preload("infiltration_driver.gd")
const Operation=preload("op_driver.gd")
const Storage=preload("res://story/storage.gd")
const DT:=1./30.
var g
const Keys=preload("campaign_keys.gd")
var input:Keys
var errors:=0
var checks:=0
var args:Array
func _initialize()->void:begin.call_deferred()
func test(ok:bool,detail:String="")->void:
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",detail," at ",g.mode," ",g.run.at," ",g.beat.id)
func begin()->void:
	args=Array(OS.get_cmdline_user_args())
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.skip_view=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	for route in 2:
		if args.has("one") and route>0:break
		run(route)
	if not args.has("one"):first_contact()
	g.free()
	print("End-to-end checks ",checks," failures ",errors)
	quit(0 if errors==0 else 1)

# Both full runs complete all extraction objectives. Also start a fresh lift without
# an inherited alert to check that the first sighting is recorded at f08.
func first_contact()->void:
	g.menu()
	g.run=Storage.start(765)
	g.run.choice=1
	g.run.armed=true
	g.run.covert=3
	g.enter(g.lookup.gondola)
	test(g.mode=="work" and g.job.first_contact and g.run.hot_from==-1,"quiet arrival at lift")
	for n in 95:
		if g.job.exposed:break
		g.advance(DT)
	test(g.job.exposed and g.run.hot_from==8 and g.shelf.slot.hot_from==8,"first contact saved on the lift")
	check_save()
	reload_checkpoint()
	test(g.run.hot_from==8 and not g.job.first_contact,"alarm survives the lift checkpoint")

func check_save()->void:
	test(g.shelf.good(g.shelf.slot),"shelf")
	var copy:=Storage.new();copy.cuts=g.cuts;copy.testing=true
	test(copy.read(g.shelf.dump()),"json")
	var raw:=JSON.stringify(g.shelf.slot)
	if JSON.stringify(copy.slot)!=raw:
		for k in g.shelf.slot:
			if JSON.stringify(copy.slot.get(k))!=JSON.stringify(g.shelf.slot[k]):
				print("SLOT DIFF ",k," ",JSON.stringify(g.shelf.slot[k])," -> ",JSON.stringify(copy.slot.get(k)))
	test(JSON.stringify(copy.slot)==raw,"json equality")
	test(JSON.stringify(g.shelf.restore(raw))==raw,"cloud equality")
func reload_checkpoint()->void:
	var spot:Dictionary=g.shelf.slot.duplicate(true)
	var mode:String=g.mode
	g.menu();g.action("start")
	# Loading an A/B checkpoint unlocks its dedicated recap. No prior line
	# may disappear, and neither a kill nor a weapon may change on reload.
	var after:Dictionary=g.shelf.slot.duplicate(true)
	if not spot.patrol.is_empty() and after.radio_log!=spot.radio_log:
		var original:Array=spot.radio_log
		var extras:Array=after.radio_log.filter(func(id):return id not in original)
		test(original.all(func(id):return id in after.radio_log),"transcript carried")
		var rest:="f%d_rest%d_"%[int(g.beat.index),int(spot.patrol.task)]
		test(extras.all(func(id):return id.begins_with(rest) or id.begins_with("f%d_leave_"%int(g.beat.index))),"only actual recap dialogue is new")
		after.radio_log=original
	for key in spot:
		if after[key]!=spot[key]:print("CHECKPOINT DIFF ",key," ",spot[key]," -> ",after[key])
	test(after==spot and g.mode==mode and g.run.at==spot.at,"continue")

func check_station(controller:Operation)->void:
	var s=g.fight.sim
	var state:Dictionary=s.snapshot()
	var saved:Dictionary=g.shelf.slot.get("patrol",{})
	test(g.run.version==6 and g.run.get("patrol")==saved,"patrol checkpoint")
	test(saved.has_all(["task","mask","seconds","x","z"]),"patrol fields")
	if not saved.has_all(["task","mask","seconds","x","z"]):return
	# The event is emitted on a fixed tick. Another tick in the same
	# displayed frame can legitimately add a kill or switch weapons.
	var mask:=int(saved.mask)
	test(saved.task==state.task and (state.mask&mask)==mask,"station and defender mask")
	test(absf(float(saved.get("seconds",-1.))-state.seconds)<.05,"station clock")
	test(controller.switches.size()==s.task,"paired station confirmed with F")
	check_save()
	if not args.has("restore"):return
	var hand:String=g.shelf.slot.weapon
	var kills:=0
	for i in s.total:
		if mask&(1<<i):kills+=1
	reload_checkpoint()
	var resumed=g.fight.sim
	test(resumed!=s and resumed.task==state.task and resumed.prior_kills==kills,"resumed patrol")
	test(resumed.kills==kills and resumed.lost_mask==mask and resumed.player.hand==hand,"defenders and weapon restored")
	test(is_equal_approx(resumed.snapshot().seconds,saved.seconds),"clock restored")
	test(resumed.player.pos.distance_to(Vector3(saved.x,.0,saved.z))<.01,"position restored")
	test(resumed.player.pos.distance_to(resumed.layout.relay[0] if s.index==20 and state.task==1 else resumed.layout.stations[state.task-1][0])<2.3,"resumed at station")
	g._pilot=controller

func run(route:int)->void:
	input=Keys.new(g)
	g.menu()
	g.shelf.slot={}
	g.shelf.seen=-1
	g.shelf.badges=0
	g.shelf.watched=false
	seed(9268174+route)
	g.action("new")
	test(g.mode=="fight" and g.tutorial!=null and not g.run.armed,"training first")
	if not preload("tutorial_driver18.gd").walk(g):
		test(false,"training did not reach exit")
		return
	test(g.tutorial==null and g.beat.id=="failure" and g.run.tutorial.is_empty(),"training to first call")
	test(g.lookup.f17==g.lookup.roofs+1 and g.lookup.f04==g.lookup.f17+1,"freight yard follows roofs")
	test(g.lookup.f18==g.lookup.mirrors+1 and g.lookup.f10==g.lookup.f19+1,"garden and radar precede f10")
	var env:={}
	var activities:={}
	var passages:=[]
	var links:=[]
	var comics:={}
	var far:={}
	var exits:=[]
	var foe_count:=0
	var fights:=0
	var inspection:Infiltration
	var field:Operation
	var fields:=[]
	var field_kills:=0
	var station:=0
	var distant:=0
	var reader_checked:=false
	var replies:=0
	var last_at:=-1
	var time:=0.
	var pickup:=false
	var pier:=false
	var boat_stage:=-1
	var aligned:=0
	var lower:=false
	var tape:=false
	var previous_clip:=""
	for tick in 68000:
		var mode:String=g.mode
		var id:String=g.beat.id
		if not input.memory_ok():
			test(false,"in-room scene changed the simulation or save")
			break
		if not g._insert.is_empty() and previous_clip!=id:
			previous_clip=id
			replies+=g.beat.lines.size()
			test(g.film.stage!=null and g.film.length>0.,"live insert "+id)
		if mode=="comic_read":
			comics[g.pages20.source]=true
			g.advance(.36)
			input.tap(KEY_RIGHT)
			continue
		if mode=="fight" and g.run.get("link",-1) in g.Link.JOINED:
			var route_id:int=g.run.link
			if not links.has(route_id):
				links.append(route_id)
				test(g.run.at==input.successor(last_at) and g.shelf.slot.link==route_id,"joined checkpoint")
				if args.has("restore"):reload_checkpoint()
				test(g.fight.sim.approaching and g.passage==null and g.fight.sim.index==g.Link.JOINED[route_id],"playable floor on arrival")
				test(g.fight.sim.foes.size()>0 and g.fight.approach_deck.get_parent()==g.fight,"inhabited destination")
			if g.age>20.:
				print("STUCK JOIN ",route_id," ",g.fight.sim.player.pos," ",g.fight.approach_deck.pos)
				test(false,"joined arrival timeout")
				break
			input.steer(Vector2.UP)
			g.advance(DT);time+=DT
			if g.run.link<0:
				input.steer(Vector2.ZERO,false)
				test(g.mode=="fight" and g.shelf.slot.link<0 and g.fight.approach_deck.crossed,"no second transition")
			continue
		if mode=="passage" and g.run.get("link",-1)>=0:
			if g.run.link in [6,8,9,10,13,14]:test(g.passage.danger and g.run.hot_from==6,"visible lockdown on passage")
			if not links.has(g.run.link):
				links.append(g.run.link)
				test(g.run.at==input.successor(last_at) and g.shelf.slot.link==g.run.link,"arrival checkpoint")
				test(g.passage.open_end()==(g.run.link in Keys.OPEN),"correct threshold")
				if g.run.link==4:test(g.run.choice==route and g.shelf.slot.choice==route,"saved recorder decision")
				if g.run.link==3:test(id=="f17","roof descent leads to freight yard")
				if args.has("restore"):reload_checkpoint()
			if g.age>18.:
				print("STUCK LINK ",g.run.link," ",g.passage.pos," ",g.passage.goal())
				test(false,"link timeout")
				break
			if g._boarder and g._boarder.boarding:
				g.advance(DT);time+=DT
				continue
			if g.prompt()=="" or g.run.link in Keys.OPEN:
				input.walk(DT)
			else:
				input.tap(KEY_F)
				if g.mode!="passage":continue
			g.advance(DT);time+=DT
			continue
		if g.run.at!=last_at:
			print("BEAT ",route," ",g.run.at," ",id," ",mode," ",snappedf(time,.1))
			test(g.run.at==input.successor(last_at) and id!="watch","continuous story")
			last_at=g.run.at
			if args.has("restore") and g.beat.kind!="end":reload_checkpoint()
			check_save()
			match mode:
				"fight":
					if g.beat.kind=="operation":
						field=Operation.new()
						station=0
						field.start(input)
						test(field.problem=="",field.problem)
					elif id=="inspection":
						test(g.beat.kind=="inspection" and g.fight.is_yard and g.fight.sim.index==13,"inspection stage")
						test(g.run.at==g.lookup.farewell+1 and g.run.at+1==g.lookup.f14,"yard placement")
						g._pilot=null
						inspection=Infiltration.new(input,route)
						input.tap(KEY_F)
						test(g.fight.sim.power==-1 and g.run.reader==-1 and g.prompt()=="","reader cannot be used remotely")
					else:
						if g.beat.index>6:
							test(g.run.hot_from==6 and g.fight.sim.inherited and g.fight.sim.alert,"continuous alarm")
							test(g.shelf.slot.hot_from==6 and not g.fight.sim._searching,"locked checkpoint")
						# Return from the live mouse camera to the assisted test driver.
						g.fight.sim.set_aim_ray()
						g.fight.sim._sights()
						g._pilot=Pilot.new()
						fights+=1
						foe_count+=g.fight.sim.total
					if id=="f01":test(g.run.armed and g.fight.sim.player.hand=="rifle","equipped pickup")
				"film":
					replies+=g.beat.lines.size()
					test(g.film.stage!=null and g.film.length>0.,"shot")
				"logs":
					test(g.unlocked_files().size()==(7 if route==0 else 6),"choice archive")
				"work":
					test(not activities.has(id),"no repeating game")
					activities[id]=0
				"passage":passages.append(id)
		env[mode]=env.get(mode,0)+1
		match mode:
			"choice":
				test(false,"recorder must stay in the room")
				break
			"work":
				if id=="skiff" and boat_stage!=g.job.stage:
					boat_stage=g.job.stage
					test(g.shelf.slot.stage==boat_stage,"boat checkpoint")
					print("SKIFF ",boat_stage," hp=",g.job.hp," mistakes=",g.job.mistakes)
					if route==1 and boat_stage==3:
						reload_checkpoint()
						test(g.job.stage==boat_stage,"boat continue")
				if g.job.done:
					if id=="gondola":
						test(aligned>0 and lower and g.job.adjusted and g.job.mistakes==0,"manual docking")
						test(g.run.hot_from==6 and g.shelf.slot.hot_from==6,"earlier alarm retained")
					test(g.prompt()!="","job exit available")
					input.tap(KEY_F)
					test(g.run.at==last_at+1 or (g.mode=="comic_read" and g._next_page_cut==last_at+1),"job exit")
				else:
					activities[id]+=1
					if id=="gondola" and g.job.docking:
						test(not g.coach and g.helped,"coach gives back control")
						if tick%4==0:
							var cmd:String=g.job.pilot()
							if cmd!="":
								test(Keys.DOCK.has(cmd),"manual dock command")
								if cmd=="ok":
									test(g.job.ready_to_lower(),"aligned before descent")
									lower=true
								else:aligned+=1
								input.tap(Keys.DOCK[cmd])
					elif not g.coach:
						input.tap(KEY_C);g.action("accept")
						test(g.coach and g.helped,"coach")
			"walk","passage":
				if g.age>32.:
					if mode=="walk":print("WALK STUCK ",g.fight.sim.player.pos," -> ",g.fight.walk_goal())
					else:print("STUCK ",g.passage.pos," -> ",g.passage.goal())
					test(false,"walk timeout")
					break
				if mode=="walk" and g.age==0.:
					test(g.shelf.slot.cleared and g.shelf.slot.has("exit_at"),"walk checkpoint")
					check_save()
					if route==1 and id in ["f05","f10"]:reload_checkpoint()
				if input.tape_walk(DT,route):
					if not tape and g.run.choice==0:
						tape=true
						test(route==0 and g._by_tape() and g._tape_time>0. and g.shelf.slot.choice==0,"listen beside the case")
						check_save()
				elif g._interact_cd<=0.:
					if g.prompt()!="":
						if mode=="walk":
							test(g.fight.sim.player.pos.distance_to(g.fight.walk_goal())<=g.fight.interact_range,"near gate")
						else:
							test(g.passage.pos.distance_to(g.passage.goal())<2.08,"near passage")
					if g.prompt()=="":
						var gate:String="crate" if not pickup else ("pier" if id=="infirmary" and pier else id)
						if not far.has(gate):
							far[gate]=true
							input.tap(KEY_F)
							test(g.run.at==last_at and g.mode==mode and g.run.armed==pickup and g.run.pier==pier,"F ignored from afar")
						input.walk(DT)
					elif id=="f00" and not pickup:
						test(g.prompt()=="选两把主武器","pickup prompt")
						input.tap(KEY_F)
						test(g.mode=="locker" and not g.run.armed,"mandatory choice")
						input.tap(KEY_1)
						input.tap(KEY_2)
						input.tap(KEY_ENTER)
						test(g.run.loadout.slots==["knife","pistol","rifle","sniper"],"two chosen primaries")
						pickup=true
						test(g.mode=="walk" and g.run.armed and g.fight.acquired and g.shelf.slot.armed,"picked rifle")
						check_save()
						if route==1:reload_checkpoint()
					elif id=="infirmary" and not pier:
						test(g.prompt()=="开门","infirmary door")
						input.tap(KEY_F)
						pier=true
						test(g.mode=="passage" and g.passage.open and g.shelf.slot.pier,"pier unlocked")
						check_save()
						if route==1:reload_checkpoint()
					else:
						if id=="infirmary":test(g.prompt()=="登艇","boarding")
						if id=="service_stair":test(g.prompt()=="进入天台" and g.passage.pos.y>7.,"stair ascent")
						if mode=="walk":exits.append(id)
						input.tap(KEY_F)
						test(g.run.at==input.successor(last_at),"F gate")
			"failed":
				if g.job:print("DEFEAT ",id," ",g.job.stage," ",g.job.mistakes)
				else:print("DEFEAT ",id," seed=",g.run.seed_no," kills=",g.fight.sim.kills)
				test(false,"defeat")
				break
			"credits":
				test(last_at==92 and g.cuts.size()==93,"all 93 beats")
				test(fights==12 and exits.size()==12 and foe_count==89,"all fights and gates")
				test(fields==Operation.SITES and field_kills>=113 and field_kills<=Operation.DEFENDERS and g.run.rescue.get("doubles")==2 and distant>0,"nine outdoor extractions and long shots")
				test(links==Keys.LINKS,"thirteen traversed links")
				test(comics.size()==g.pages20.ROUTES.size(),"all story spreads "+str(comics.keys()))
				test(input.resumed and input.memory==Keys.INSERTS,"three cuts in the same f07")
				test(tape==(route==0) and not env.has("choice"),"recorder belongs to f04")
				test(inspection!=null and inspection.escape_time>0. and reader_checked and g.run.silent,"quiet inspection")
				test(passages==["service_stair","infirmary"] and pickup and pier and far.size()>=10,"walking gates")
				test(far.has_all(["crate","f00","service_stair","infirmary","pier"]),"pickup and door distance checks")
				test(activities.keys()==["roofs","skiff","gondola","bells","mirrors","overwatch"] and boat_stage==4,"jobs")
				test(g.run.choice==route and not g.run.has("perks"),"choice without perks")
				test(g.run.clues==127,"all evidence")
				test(g.run.jobs==6,"operation count")
				test(g.shelf.watched and not g.has_run(),"complete save")
				test(g.run.kills==foe_count+field_kills,"stats %d/%d"%[g.run.kills,foe_count+field_kills])
				test(g.run.lost==0,"pilot")
				test(replies>=70,"dialogue")
				for act in activities:activities[act]=snappedf(activities[act]*DT,.01)
				for screen in env:env[screen]=snappedf(env[screen]*DT,.01)
				print("COMPLETE ",JSON.stringify({"choice":route,"fights":fights,"fields":fields,"lines":replies,"elapsed":time,"ops":activities,"screens":env,"kills":g.run.kills,"far":far.size()}))
				var slot:Dictionary=g.shelf.slot.duplicate(true)
				for j in 440:
					if g.mode=="complete":break
					g.advance(DT)
				test(g.mode=="complete","end card")
				g.action("again")
				test(g.training and g.screening,"screening")
				g.action("skip");g.action("accept")
				test(g.shelf.slot==slot,"screening does not overwrite")
				g.menu()
				g.practice("pigeon")
				g.action("launch")
				g.action("coach");g.action("accept")
				for j in 4800:
					if g.mode=="result":break
					g.advance(DT)
				test(g.mode=="result","bonus")
				test(g.shelf.slot==slot,"practice does not overwrite")
				return
			"fight":
				if g.beat.kind=="operation":
					if station!=g.fight.sim.task and not g.fight.sim.phone_active():
						test(g.fight.sim.task==station+1,"station order")
						station=g.fight.sim.task
						check_station(field)
					var site=g.fight.sim
					field.interact(input)
					if field.problem!="":
						test(false,field.problem)
						break
					if field.exited:
						fields.append(site.index)
						field_kills+=site.kills
						distant+=field.long_hits
						if site.index in [14,16,18]:
							var origin:String="f%d"%site.index
							test(g.mode=="comic_read" and g.pages20.source==origin,"comic after team extraction")
							comics[origin]=true
							while g.mode=="comic_read":input.tap(KEY_RIGHT)
							test(g.run.at==input.successor(last_at) and g.shelf.slot.patrol.is_empty(),"patrol cleared on arrival")
						if site.index==16:test(g.mode=="fight" and g.run.link==11 and g.beat.id=="f02","old city to dock catwalk")
						continue
				elif id=="inspection":
					inspection.step()
					if inspection.problem!="":
						test(false,inspection.problem)
						break
					if not reader_checked and inspection.reader_time>=0.:
						reader_checked=true
						test(g.shelf.slot.reader==route and g.shelf.slot.incidents==0 and g.shelf.slot.bypassed==0,"reader checkpoint")
						test(g.fight.sim.lamp_on()==(route==1),"reader effect")
						check_save()
					if inspection.escape_time>=0.:
						test(g.mode=="comic_read" and g.pages20.source=="inspection","meet on the apron")
						comics["inspection"]=true
						while g.mode=="comic_read":input.tap(KEY_RIGHT)
						test(g.mode=="fight" and g.fight.is_operation and g.beat.id=="f14" and g.run.silent,"exit to airport")
			"film","logs","black":pass
			_:
				test(false,"unexpected mode")
				break
		if g.age>150.:
			if mode=="fight":
				var s=g.fight.sim
				print("STUCK ",s.player.pos," target ",s.target," aim ",s.aim_zone," ",s.aim_blocked," ",s.player.hand," seed ",g.run.seed_no)
				for f in s.foes:
					if f.hp>0.:print(f.kind," ",f.pos," ",f.hp," ",f.action)
			test(false,"stage timeout")
			break
		# A gate key may enter the next room synchronously. Install its own
		# input source before that room consumes a single movement sample.
		if g.run.at!=last_at:continue
		var delta:=DT
		if mode in ["film","black","logs"] and not args.has("exact"):delta=.119
		g.advance(delta)
		time+=delta
		if errors>15:break
	test(false,"termination")
