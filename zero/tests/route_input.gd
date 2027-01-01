## Complete both routes with scripted keyboard and mouse input in six jobs, no in-game
## demonstration. Emit normal keyboard button edges, including the two timing panels.
## The combat input agent follows the actual tactile warnings in each arena.
extends SceneTree
const Line=preload("line.gd")
const Pilot=preload("pilot.gd")
const Infiltration=preload("infiltration_driver.gd")
const Operation=preload("op_driver.gd")
const Keys={"up":KEY_UP,"down":KEY_DOWN,"left":KEY_LEFT,"right":KEY_RIGHT,"ok":KEY_SPACE,
	"1":KEY_1,"2":KEY_2,"3":KEY_3,"4":KEY_4,"5":KEY_5,"6":KEY_6}
var g
const Driver=preload("campaign_keys.gd")
var driver:Driver
var checks:=0
var failures:=0
var active:=""
var actions:={}
func _initialize():run.call_deferred()
func check(v:bool,label:String)->void:
	checks+=1
	if v:return
	if failures<10:printerr("FAILED ",active," ",label)
	failures+=1
func press(key:int)->void:
	driver.tap(key)
	actions[active]=int(actions.get(active,0))+1

func hold(code:int,on:bool)->void:
	if (g.controls.keys.has(code) or g.controls.active.has(code))==on:return
	driver.key(code,on)
	if on:actions[active]=int(actions.get(active,0))+1

func boat()->void:
	var b=g.job
	var drift:=0.
	if b.stage in [1,2] and b.next<b.GAPS.size():
		var lane:Vector2=b.corridor(b.next)
		drift=(lane.x+lane.y)*.5-b.x-b.velocity*.12
	hold(KEY_A,drift<-.25)
	hold(KEY_D,drift>.25)
	hold(KEY_S,absf(drift)>3.5)
	var c=b.cannon
	var target:Dictionary={}
	var distance:=73.
	if b.gunning():
		for unit in c.units:
			var gap:float=unit.s-b.course
			if unit.on and unit.hp>0. and gap>8. and gap<distance:
				distance=gap
				target=unit
	if not target.is_empty():
		var dir:Vector3=c.camera_origin.direction_to(target.aim)
		var aim:=InputEventMouseMotion.new()
		aim.relative=Vector2(wrapf(c.yaw-atan2(-dir.x,-dir.z),-PI,PI),c.elevation-asin(dir.y))/.00231
		g._input(aim)
		if c.rocket!=(target.kind>0 and c.cd<=0.):press(KEY_E)
	hold(KEY_J,not target.is_empty())

func read_pages(seen:Dictionary)->void:
	var pages=g.pages20
	var source:String=pages.source
	var count:int=pages.count()
	var at:int=g.run.at
	var target:int=g._next_page_cut
	check(count>0 and not seen.has(source) and pages.index==0,"illustrated arrival "+source)
	check(pages.dest==g.cuts[target].id,"illustrated destination "+source)
	seen[source]=true
	# Traverse every spread by keyboard. Revisiting a panel must leave the
	# transfer and, on the stairs, the live combat scene untouched.
	for page in count:
		check(g.mode=="comic_read" and pages.index==page and g.run.at==at,"turn page "+source)
		if page==1:
			driver.tap(KEY_LEFT)
			check(pages.index==0 and g.mode=="comic_read","previous page "+source)
			driver.tap(KEY_RIGHT)
			check(pages.index==1 and g.mode=="comic_read","return to page "+source)
		driver.tap(KEY_RIGHT)
	check(g.mode!="comic_read" and g.run.at==target,"resume after "+source)

func mainline(branch:int,hz:int)->void:
	driver=Driver.new(g)
	var seen:=[]
	var links:=[]
	var comics:={}
	var entrance
	var tape:=false
	var aligned:=0
	var lowered:=false
	var groups:=[]
	var inspection:Infiltration
	var aerial
	var fights:=0
	var operation:Operation
	var cleared:=[]
	var distant:=0
	var dt:=1./float(hz)
	var n:=0
	var finger
	var delay:=0.
	var at:=-1
	var starts:={}
	var lap:=0.
	var jumped:=0
	var prior:=0
	var page:=-1
	var opened:=0
	g.menu();g.shelf.slot={};g.shelf.seen=-1;g.shelf.watched=false
	g.fresh()
	if not preload("tutorial_driver18.gd").walk(g):
		check(false,"must pass all 8 training exercises")
		return
	for i in hz*2150:
		n+=1
		active=g.beat.id
		if not driver.memory_ok():
			check(false,"room and patrols held through the memory")
			break
		if g.mode=="comic_read":
			read_pages(comics)
			continue
		if g.mode=="fight" and g.run.get("link",-1) in g.Link.JOINED:
			var link:int=g.run.link
			var deck=g.fight.approach_deck
			if not links.has(link):
				links.append(link)
				entrance=g.fight.sim
				check(g.run.at==driver.successor(at) and g.shelf.slot.link==link,"joined checkpoint")
				check(deck and deck.open_end()==(link in Driver.OPEN),"physical exit")
				check(g.passage==null and entrance.approaching and entrance.index==g.Link.JOINED[link],"inhabited approach")
				check(not entrance.foes.is_empty() and deck.get_parent()==g.fight,"defenders before crossing")
			if g.age>18.:check(false,"joined approach timed out");break
			driver.joined_deck()
			g.advance(dt)
			if g.run.link<0:
				driver.steer(Vector2.ZERO,false)
				check(g.mode=="fight" and g.fight.sim==entrance and deck.crossed,"cross without respawn")
				check(g.shelf.slot.link<0 and not entrance.approaching,"arrival checkpoint released")
				entrance=null
			continue
		if g.mode=="passage" and g.run.get("link",-1)>=0:
			if not links.has(g.run.link):
				links.append(g.run.link)
				check(g.run.at==driver.successor(at) and g.shelf.slot.link==g.run.link,"link checkpoint")
				check(g.passage.open_end()==(g.run.link in Driver.OPEN),"physical exit")
				if g.run.link==4:check(g.run.choice==branch and g.shelf.slot.choice==branch,"recorder choice saved")
			if g.age>18.:check(false,"link timed out");break
			if g._boarder and g._boarder.boarding:
				g.advance(dt)
				continue
			if g.prompt()=="" or g.run.link in Driver.OPEN:driver.walk(dt)
			else:
				driver.tap(KEY_F)
				if g.mode!="passage":continue
			g.advance(dt)
			continue
		if at!=g.run.at:
			check(not seen.has(active) and active!="watch","no repeat or choice modal")
			check(g.run.at==driver.successor(at),"physical story order")
			seen.append(active)
			at=g.run.at
			starts[active]=n
			check(g.shelf.good(g.shelf.slot),"valid live save")
			if g.beat.kind=="operation":
				operation=Operation.new()
				operation.start(driver)
				check(operation.problem=="",operation.problem)
			elif active=="inspection":
				g._pilot=null
				inspection=Infiltration.new(driver,branch)
			elif g.mode=="fight":
				# Give the simulation driver ownership of the reticle again.
				g.fight.sim.set_aim_ray()
				g.fight.sim._sights()
				fights+=1
				g._pilot=Pilot.new()
			if g.mode=="work":
				check(not groups.has(active),"one stage per type")
				groups.append(active)
				delay=0.
				if active=="roofs":finger=Line.new(g.controls,g.job,branch==1)
				if active=="overwatch":aerial=preload("air_driver19.gd").new(g,false)
		match g.mode:
			"choice":
				check(false,"unexpected modal choice")
				break
			"work":
				check(not g.coach and not g.helped and not g.shelf.slot.aided,"no assistance")
				if not g.job.done:
					if active=="roofs":
						finger.step(dt)
						jumped=g.job.player.jumps
						lap=g.job.elapsed
						if g.job.checkpoint!=prior:
							check(g.shelf.slot.deck==g.job.checkpoint,"physical deck saved")
							prior=g.job.checkpoint
					elif active=="skiff":boat()
					elif active=="overwatch":aerial.step(dt)
					else:
						delay-=dt
						if delay<=.0001:
							var cmd:String=g.job.pilot()
							if cmd!="":
								check(Keys.has(cmd),"real key for "+cmd)
								if not Keys.has(cmd):break
								if active=="gondola" and g.job.docking:
									if cmd=="ok":
										check(g.job.ready_to_lower(),"aligned before descent")
										lowered=true
									else:aligned+=1
								press(Keys[cmd])
							delay=.125 if active=="gondola" else .42
				else:
					check(g.job.mistakes==0,"clean job")
					if active=="roofs":
						check(g.job.player.jumps==(22 if branch else 24),"two valid routes")
						actions[active]=finger.presses
					elif active=="overwatch":
						check(g.job.score==g.job.DETAIL.size() and aerial.taps>=5,"all marked vehicles")
						actions[active]=aerial.taps
					elif active=="skiff":
						check(g.job.cannon.shots>0 and g.job.cannon.fired_rockets>0,"both turret weapons")
					elif active=="gondola":
						check(aligned>0 and lowered and g.job.adjusted,"manual arrival")
						check(g.run.hot_from==6 and g.shelf.slot.hot_from==6,"alarm retained across lift")
					press(KEY_F)
			"walk","passage":
				if driver.tape_walk(dt,branch):
					if not tape and g.run.choice==0:
						tape=true
						check(branch==0 and g._by_tape() and g._tape_time>0. and g.shelf.slot.choice==0,"recorder in reach")
				elif g._interact_cd<=0.:
					if g.prompt()=="":driver.walk(dt)
					else:press(KEY_F)
			"locker":
				check(g.locker.first and active=="f00","only the first rifle rack has all five models")
				press(KEY_1)
				press(KEY_2)
				press(KEY_ENTER)
				check(g.run.armed and g.mode=="walk","choose and confirm two")
			"complete":break
			"failed":
				check(false,"combat agent lost");break
			"fight":
				if g.beat.kind=="operation":
					var site:int=g.beat.index
					operation.interact(driver)
					if operation.problem!="":
						check(false,operation.problem)
						break
					if operation.exited:
						cleared.append(site)
						distant+=operation.long_hits
						if site in [14,16,18]:
							check(g.mode=="comic_read" and g.pages20.source==active,"team extraction comic")
							if g.mode=="comic_read":read_pages(comics)
							check(g.run.at==driver.successor(at) and g.shelf.slot.patrol.is_empty(),"patrol cleared on arrival")
						continue
				elif active=="inspection":
					inspection.step()
					if inspection.problem!="":
						check(false,inspection.problem)
						break
					if inspection.escape_time>=.0:
						check(g.mode=="comic_read" and g.pages20.source=="inspection","meet teammate after gate")
						if g.mode=="comic_read":read_pages(comics)
						check(g.mode=="fight" and g.beat.id=="f14" and g.run.silent,"arrive at airport")
						continue
			"film","black","logs","credits":pass
			_:
				check(false,"unexpected "+g.mode);break
		# The optional file changes the total reading time. Enforce the
		# actual programmed deadline on each page, with two frames for
		# sampling. A missing handoff cannot hide behind a longer timeout.
		if g.mode=="logs":
			if page!=g.rec_page:
				check(g.rec_page==page+1,"files advanced in order")
				page=g.rec_page
				opened=n
			if n-opened>ceili(g.rec_total*hz)+2:
				check(false,"record did not advance "+g.entry().id)
				break
		elif n-int(starts[g.cuts[at].id])>hz*128:
			if g.mode in ["fight","walk"]:
				var s=g.fight.sim
				print("STUCK ",s.player.pos," target ",s.target," ",s.aim_zone," blocked ",s.aim_blocked," hand ",s.player.hand," seed ",g.run.seed_no)
				for f in s.foes:
					if f.hp>0.:print(f.kind," ",f.pos," ",f.hp," ",f.action)
			check(false,"stuck "+str(g.mode)+" "+str(actions));break
		# Do not carry the previous floor's keys or camera into the first
		# tick of a room entered synchronously by the interaction key.
		if g.run.at!=at:continue
		g.advance(dt)
		if failures>10:break
	check(g.mode=="complete" and g.run.jobs==6,"reached completion")
	check(page==(6 if branch==0 else 5),"all unlocked recordings")
	check(seen.size()==89 and fights==12 and g.cuts.size()==93,"all persistent beats and conventional encounters")
	check(cleared==Operation.SITES and distant>0,"all operation exits and long shots")
	check(links==Driver.LINKS,"thirteen traversed links")
	check(comics.size()==g.pages20.ROUTES.size(),"all illustrated transitions")
	check(driver.resumed and driver.memory==Driver.INSERTS and not seen.has("watch"),"all three inserts without an extra room")
	check(tape==(branch==0),"physical tape choice")
	check(inspection!=null and inspection.escape_time>0. and g.run.silent,"quiet infiltration")
	check(g.run.choice==branch and not g.run.has("perks"),"branch saved")
	check(groups==["roofs","skiff","gondola","bells","mirrors","overwatch"],"six distinct games")
	check(g.run.records.keys().size()==6,"all unassisted job records registered")
	for task in groups:check(actions.get(task,0)>0,"pressed keys "+task)
	check(g.run.clues==127 and g.shelf.watched and g.run.kills>=214 and g.run.kills<=101+Operation.DEFENDERS and g.run.rescue.get("doubles")==2 and not g.has_run(),"all clues, credits")
	check(g.shelf.trial.is_empty() and g.shelf.rooftop_plus==0.,"campaign did not submit a time trial")
	print("Scripted keyboard input ",branch," ",hz," Hz, ",n," frames, jumps ",jumped," race time ",snappedf(lap,.01)," jobs ",groups," commands ",actions)
	actions.clear()
func run():
	seed(9268174)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true;g.skip_view=true
	root.add_child(g)
	g.set_process(false);g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.difficulty=1
	g.controls.touch=false;g.controls.pad=false
	mainline(0,30)
	mainline(1,24)
	g.purge();g.free()
	print("Campaign controls ",checks," checks ",failures," failures")
	quit(int(failures>0))
