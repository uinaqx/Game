## Run the unmodified nine-stage sequence, with a combat pilot for P1 and
## pad events for P2. Neither player teleports or gets extra health.
## Run with -- 24, -- 30 or -- 60 to vary the input sampling cadence.
extends SceneTree
const Keys=preload("campaign_keys.gd")
const Pilot=preload("op_driver.gd")
const PAD:=2
var hero
var g
var keys
var seen:=0
var presses:=0
var entered:=0
var steps:=0
var moving:=0
var _hz:=30
func _initialize():_go.call_deferred()
func button(index:JoyButton,pressed:=true):
	var event:=InputEventJoypadButton.new()
	event.button_index=index;event.device=PAD;event.pressed=pressed
	g._input(event)
func tap(index:JoyButton):
	button(index)
	button(index,false)
func stick(id:JoyAxis,value:float):
	var m:=InputEventJoypadMotion.new()
	m.device=PAD;m.axis=id;m.axis_value=value
	g._input(m)
func _wing(s,dt):
	var a:Dictionary=s.ally
	var dir:=Vector2.ZERO
	var leader:Vector3=s.player.pos
	var here:Vector3=a.pos
	var goal:Vector3=leader
	if s.rescue_time>.0:goal=leader
	elif s.task<2:goal=s.layout.stations[s.task][1]
	elif s.complete:goal=s.layout.exit
	if s.partner.can_revive(s):tap(JOY_BUTTON_A)
	elif s.partner.can_operate(s):
		tap(JOY_BUTTON_A);presses+=1
	elif not a.down and not s.partner.waiting and goal.distance_to(here)>.5:
		var point:Vector3=s.space.corner(here,goal)
		var off:Vector3=(point-here).rotated(Vector3.UP,-g.duo._yaw)
		var vel:=Vector2(off.x,off.z)
		dir=vel.normalized()*clampf(vel.length()*1.65,.29,1.)
		moving+=1
	stick(JOY_AXIS_LEFT_X,dir.x)
	stick(JOY_AXIS_LEFT_Y,dir.y)
	button(JOY_BUTTON_LEFT_SHOULDER,leader.distance_to(here)>6. and goal.distance_to(here)>4.)
	if steps==10:tap(JOY_BUTTON_DPAD_DOWN)
	if steps==20:tap(JOY_BUTTON_Y)
	if steps==31:tap(JOY_BUTTON_Y)
	if steps==42:tap(JOY_BUTTON_Y)
	if steps%30==1:stick(JOY_AXIS_TRIGGER_RIGHT,1.)
	if steps%30==8:stick(JOY_AXIS_TRIGGER_RIGHT,.0)
	g.duo.before(g,dt)
func _go():
	var args:=OS.get_cmdline_user_args()
	_hz=int(args[0]) if args.size()>0 else 30
	if _hz not in [24,30,60]:
		quit(2);return
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.desktop=true;g.skip_view=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.difficulty=1
	g.shelf.prefs.quality=0
	g.run=g.Store.start(7532)
	g.run.at=g.lookup.f01
	g.run.armed=true;g.run.weapon="shotgun"
	g.shelf.campaign(g.run)
	var saved=g.shelf.slot.duplicate(true)
	keys=Keys.new(g)
	g.action("operations");g.action("chain")
	tap(JOY_BUTTON_BACK)
	var err:=""
	for n in Pilot.SITES:
		if g.mode!="fight" or g.fight.sim.index!=n or not g.duo.active:
			err="duo not preserved at entry "+str(n);break
		var s=g.fight.sim
		entered+=1
		steps=0
		hero=Pilot.new()
		hero.start(keys)
		hero._marked=true
		var p2path:=.0
		var previous:Vector3=s.ally.pos
		for tick in _hz*125:
			if s.lost or not g.duo.active:
				err="lost or no duo after "+str(tick);break
			if not hero.problem.is_empty():
				err=hero.problem;break
			if s.complete and s._reach() and s.player.hand=="rifle" and g._interact_cd<=.0:
				print("paired ",n," clears ",s.kills," / ",s.total," tasks ",s.task," P2 walked ",snappedf(p2path,.01)," shots ",s.stats.partner_shots," switches ",s.stats.partner_switches," time ",snappedf(s._stage_time,.01),"s")
				if (not s.battle and s.kills!=s.total) or (s.battle and not s.battle.objective_met(s)) or s.task!=2 or p2path<90. or s.stats.partner_shots<=0 or s.stats.partner_switches!=3:
					err="incomplete exercise";break
				seen+=s.kills
				keys.tap(KEY_F)
				break
			hero.interact(keys)
			_wing(s,1./_hz)
			g.advance(1./_hz)
			g.duo.after(g)
			steps+=1
			p2path+=previous.distance_to(s.ally.pos)
			previous=s.ally.pos
		if not err.is_empty():
			print("AT ",n,"  ",s.task,"  ",s.kills," p1 ",s.player.pos,"  p2 ",s.ally.pos," hp ",s.player.hp," / ",s.ally.hp,"  down ",s.ally.down," waiting ",s.partner.waiting," confirmed ",s.confirmed," ready ",s.ready," goal ",s.point())
			break
		if g.shelf.slot!=saved:err="main checkpoint changed";break
	if err.is_empty() and (g.mode!="result" or not g.summary.convoy or g.summary.score!=seen or seen<113 or seen>177 or entered!=9 or presses<17):
		err="result missing"
	if err.is_empty():
		g.action("retry")
		if not g.duo.active or g.fight.sim.index!=14:err="P2 not preserved for retry"
		g.replay_back()
		if g.mode!="squad" or g.duo.active or g.shelf.slot!=saved:err="return to directory"
	print("Duo chain ",_hz," Hz, ",entered," sites, ",presses," pad station taps, ",moving," P2 motion frames, ",seen," guards. ",err if err else "OK")
	g._pilot=null
	g.purge();g.free()
	await process_frame
	quit(1 if err else 0)
