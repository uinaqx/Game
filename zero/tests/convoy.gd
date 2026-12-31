## Headless play through all nine practice maps in order with the saved
## campaign kept in place. Use real input to visit the field directory.
extends SceneTree
const Keys=preload("campaign_keys.gd")
const Pilot=preload("op_driver.gd")
const Kit=preload("res://combat/loadout.gd")
const DT:=1./30.
var g
var checks:=0
var failures:=0
var keys
func _initialize():run.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)
func draw():
	g.hud.queue_redraw()
	await process_frame
	await process_frame
func radio(s):
	var log=g.field_radio
	var lines:Array=log.transcript()
	for key in ["opening","first","second","leave"]:
		for row in log.dialogue[key]:
			check(lines.has(row),"missing transcript "+str(s.index)+" "+str(key)+" "+row[1])
	check(not log.queue.is_empty() or not log.history.is_empty(),"active audio channel")
	var prior=log.history.duplicate(true)
	var queue=log.queue.duplicate(true)
	var age:float=s._stage_time
	keys.tap(KEY_ESCAPE)
	g.action("channel")
	await draw()
	check(g.mode=="channel" and g.page==ceili(lines.size()/float(6 if g.hud.tall else 8))-1,"transcript last page")
	g.advance(.05)
	check(s._stage_time==age and log.history==prior and log.queue==queue,"no side effects of reading transcript")
	g.back();g.back()
func run():
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.desktop=true
	g.skip_view=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.difficulty=1
	g.run=g.Store.start(7532)
	g.run.at=g.lookup.f01
	g.run.armed=true
	g.run.weapon="shotgun"
	g.shelf.campaign(g.run)
	var saved:Dictionary=g.shelf.slot.duplicate(true)
	keys=Keys.new(g)
	g.action("operations")
	await draw()
	check(g.mode=="squad" and g.hud.confirm()=="op_14","field directory")
	var found:=[]
	for each in g.hud.zones:
		if each[0].begins_with("op_"):found.append(each[0])
		check(g.hud.hit(each[1].get_center())==each[0],"no overlapped buttons "+each[0])
	check(found==["op_14","op_20","op_15","op_16","op_17","op_18","op_21","op_22","op_19"],"all sites selectable")
	g.action("squad_help")
	await draw()
	check(g.mode=="guide" and g.info_page==7,"Windows local controls")
	keys.tap(KEY_ESCAPE)
	g.action("chain")
	check(g.convoy and g.training and not g.screening,"separate trial")
	var total:=.0
	var bodies:=0
	var time:=.0
	var carried:={}
	var support:={}
	for index in [14,20,15,16,17,18,21,22,19]:
		if g.mode!="fight":
			check(false,"expected battle "+str(index))
			break
		var s=g.fight.sim
		check(s.index==index,"entry "+str(index))
		check(Kit.slots(s)==["knife","pistol","rifle","sniper"],"practice pair "+str(index))
		check(Kit.slots(s,true)==["knife","pistol","rifle","sniper" if index==20 else "smg"],"partner pair "+str(index))
		if index==20:
			check(Kit.snapshot(s).hand=="sniper" and Kit.snapshot(s,true).hand=="sniper" and g.run.case_kit.p1==carried and g.run.case_kit.p2==support,"night pair borrowed")
		elif not carried.is_empty():
			check(Kit.snapshot(s)==carried,"P1 inventory at handoff "+str(index))
			check(Kit.snapshot(s,true)==support,"P2 inventory at handoff "+str(index))
		var agent=Pilot.new()
		agent.start(keys)
		check(agent.problem=="",agent.problem)
		var late:=false
		for i in 4000:
			if g.mode!="fight" or s.lost or agent.problem!="":break
			if g.prompt()!="" and s.complete and s._reach() and s.player.hand=="rifle" and g._interact_cd<=.0:
				await radio(s)
				check(s.battle.objective_met(s) if s.battle else s.pending==0 and s.lost_mask==(1<<s.total)-1,"actual objectives met "+str(index))
				check(agent.switches==[0,1] and agent._marked,"two stations and a teammate order "+str(index))
				carried=Kit.snapshot(s)
				support=Kit.snapshot(s,true)
				if index==20:support=s.battle.stow(g.run.case_kit.p2,support)
				bodies+=s.kills
				total+=s._stage_time
				keys.tap(KEY_F)
				late=true
				break
			agent.interact(keys)
			g.advance(DT)
			time+=DT
		check(late and not s.lost and agent.problem.is_empty(),"exit "+str(index)+" "+agent.problem)
		check(s.complete and s.task==2 and (s.total==s.kills or s.battle!=null) and agent.hits>0,"goals "+str(index))
		check(g.shelf.slot==saved,"main save protected")
		print(index," → ",g.beat.id,"  ",s.kills," guards  ",snappedf(time,.01)," s")
		if not late:break
	g._pilot=null
	check(g.mode=="result" and g.summary.convoy,"summary")
	if g.mode=="result":
		check(g.summary.score==bodies and bodies>=113 and bodies<=193 and g.run.rescue.doubles==2 and is_equal_approx(g.summary.time,total),"debited all nine operations")
		check(is_equal_approx(g.shelf.records.battle9_1,total),"personal best")
		g.action("retry")
		check(g.mode=="fight" and g.fight.sim.index==14 and g.fight.sim.task==0 and g.convoy and g.run.kills==0,"full restart")
	g.replay_back()
	await draw()
	check(g.mode=="squad" and not g.convoy and g.shelf.slot==saved,"directory return")
	keys.tap(KEY_ESCAPE)
	g.action("start")
	check(g.mode=="fight" and g.fight.sim.index==1 and g.fight.sim.player.hand=="shotgun","original checkpoint")
	g.purge()
	g.free()
	await process_frame
	print("Nine operations, ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
