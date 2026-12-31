## The standalone cut must never read or replace the player's running
## campaign. Test the two real exits from the lift scenes (watch and skip).
extends SceneTree
const Layout=preload("layout.gd")
const Driver=preload("campaign_keys.gd")
const Agent=preload("op_driver.gd")
const Air=preload("air_driver19.gd")
const ORDER:=["f20","lift_down","f21","overwatch","f22","lift_up"]
var g
var failures:=0
var tests:=0
var saved:Dictionary
var records:Dictionary
var keep:=[]
var keys:Driver
var detour:=false

func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	tests+=1
	if ok:return
	if failures<12:printerr("FAIL ",msg," ",g.mode," ",g.beat.id)
	failures+=1

func frozen()->void:
	check(g.shelf.slot==saved,"campaign checkpoint changed")
	check(g.shelf.records==records,"practice records leaked")
	check(keep==[g.shelf.watched,g.shelf.seen,g.shelf.badges],"story progress changed")

func play(skip:bool)->void:
	var dt:=1./(24. if skip else 30.)
	var noisy:=detour and skip
	var expected:=0 if noisy else 2
	var at:=-1
	var seen:=[]
	var agent:Agent
	var air:Air
	var taps:=0
	var crossed:=false
	for i in 30*520:
		if g.mode=="result":break
		if at!=g.run.at:
			at=g.run.at
			seen.append(g.beat.id)
			frozen()
			if g.mode=="fight":
				agent=Agent.new()
				agent.save_aid=detour
				agent.raise_alarm=noisy
				agent.start(keys)
				check(agent.problem.is_empty(),agent.problem)
				if g.beat.index==21:check(g.run.rescue.alarm==noisy,"alarm history")
				if g.beat.index==22:check(g.run.rescue.observer==detour and g.fight.sim.battle.observer==detour,"rescue history at pier")
				if g.beat.index==20:
					check(g.fight.sim.player.hand=="sniper" and not g.run.case_kit.is_empty(),"issued pair")
				else:
					check(g.run.case_kit.is_empty() and g.run.rescue.doubles==expected,"restored after night")
			else:g._pilot=null
			if g.mode=="work":air=Air.new(g,false)
		match g.mode:
			"fight":
				var sim=g.fight.sim
				var site:int=sim.index
				if not skip and sim.index==22 and sim.task==2:
					var craft=sim.battle.flight
					if craft.can_hit() and craft.mark<.0 and craft.clock>2.7:
						var eye:Vector3=sim.player.pos+Vector3.UP*1.53
						sim.set_aim_ray(eye,eye.direction_to(craft.center()))
						keys.tap(KEY_G)
				agent.interact(keys)
				if agent.problem!="":
					check(false,agent.problem)
					break
				if agent.exited:
					if site==21:check(agent.hauled==detour and g.run.rescue.observer==detour,"rescue on the road")
					continue
			"film":
				if skip:
					g._jump_dialog()
					continue
				if g.film.waiting:
					taps+=1
					g.action("next")
			"comic_read":
				check(not crossed and g.pages20.source=="overwatch" and g.pages20.dest=="f22","air-to-pier interlude occurs once")
				crossed=true
				frozen()
				if skip:
					keys.tap(KEY_F)
				else:
					var clock:float=g.run.elapsed
					check(g.pages20.index==0 and g.pages20.count()==2,"open on the convoy")
					g.advance(dt)
					keys.tap(KEY_RIGHT)
					check(g.pages20.index==1 and g.run.elapsed==clock,"reach the landing without charging mission time")
					keys.tap(KEY_LEFT)
					check(g.pages20.index==0,"read the convoy again")
					keys.tap(KEY_RIGHT)
					keys.tap(KEY_SPACE)
				check(g.mode=="fight" and g.beat.id=="f22","continue to the wharf")
				if g.mode!="fight":break
				continue
			"work":
				if g.job.done:
					if g._interact_cd<=0.:keys.tap(KEY_F)
					continue
				air.step(dt)
			_:
				check(false,"unexpected state")
				break
		g.advance(dt)
	check(seen==ORDER,str(seen))
	check(crossed,"include the landing in the standalone route")
	if g.mode!="result":
		check(false,"no debrief")
		return
	frozen()
	check(g.summary.coast and g.summary.score==expected and g.summary.observer==detour and g.summary.time>162.,"incomplete report")
	check(g.summary.intercept==("missed" if skip else "signal"),"debrief of the two air paths "+str(g.summary))
	check(g.summary.faults>=0 and g.run.jobs==1 and air.taps>4,"flight")
	check(g.run.radio_log.has("eye_open") and g.run.radio_log.has("eye_reply"),"radio record")
	check(g.run.rescue.has("observer") and air!=null,"carried decisions")
	print("07 / ",seen," ",snappedf(g.summary.time,.01)," s / skips ",skip," / clicks ",taps," / ",g.summary)

func run()->void:
	seed(9268174)
	detour="detour" in OS.get_cmdline_user_args()
	var p:=SubViewport.new()
	p.disable_3d=true
	p.size=Vector2i(1280,720)
	p.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(p)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true;g.skip_view=true
	g.desktop=true
	p.add_child(g)
	g.set_process(false);g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.difficulty=1
	var layer=g.hud.get_parent()
	g.hud.free()
	g.hud=Layout.Monitor.new()
	g.hud.g=g
	g.hud.collect=true
	layer.add_child(g.hud)
	g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.shelf.prefs.auto=false
	g.run=g.Store.start(18625)
	g.run.at=g.lookup.f01
	g.run.armed=true
	g.run.weapon="shotgun"
	g.shelf.campaign(g.run)
	g.shelf.records={"battle20_1":2500.,"overwatch":280.}
	saved=g.shelf.slot.duplicate(true)
	records=g.shelf.records.duplicate(true)
	keep=[g.shelf.watched,g.shelf.seen,g.shelf.badges]
	keys=Driver.new(g)
	g.action("operations")
	g.action("medevac")
	for skipped in [false,true]:
		check(g.screening and g.rescue_story and g.training and not g.convoy and not g.theatre,"mode flags")
		check(g.run.at==g.lookup.f20 and g.run.kills==0 and g.run.elapsed==.0,"fresh route")
		play(skipped)
		if g.mode!="result":break
		for size in [Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390),Vector2i(600,600)]:
			p.size=size
			g.controls.touch=size.x<1000
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			check(g.hud.issues.is_empty(),str(g.hud.issues))
			check(g.hud.confirm()=="return","result focus")
			for item in g.hud.zones:
				check(g.hud.hit(item[1].get_center())==item[0] and Rect2(0,0,g.hud.w,g.hud.h).encloses(item[1]),"layout "+str(size))
		g.controls.touch=false
		if not skipped:g.action("retry")
	g.action("return")
	check(g.mode=="squad" and not g.rescue_story,"return to directory")
	frozen()
	g.back()
	g.action("start")
	check(not g.training and g.beat.id=="f01" and not g.rescue_story,"old slot still playable")
	g.purge()
	g.free()
	p.free()
	await process_frame
	print("Independent story ",tests," checks / ",failures," failures")
	quit(int(failures>0))
