## Godot --headless --path game --script ../tests/market_gate18.gd
## Both poses, the two navigation tables, shots, saves and the two-camera
## vehicle gate share one operator-controlled mechanical interlock.
extends SceneTree
const Routes=preload("res://front/routes.gd")
const Operation=preload("res://front/operation.gd")
const Stage=preload("res://combat/stage.gd")
const Space=preload("res://combat/sim_space.gd")
const Radio=preload("res://front/radio.gd")
const DT:=1./60.
const PERSON:=Vector3(8.3,.0,-77.5)
const FAR:=Vector3(8.3,.0,-84.25)
var checks:=0
var failures:=0
var plan:=Routes.plan(16)
var events:Array[String]=[]

class Subtitles:
	var convoy:=false
	var run:={}
	var shelf:={"prefs":{"large":true}}
	var line_left:=.0
	var line_span:=.0
	func _cue(_id:String,_volume:float,_speed:float)->void:pass
	func _say_while_moving(_text:String,span:float)->void:
		line_left=span
		line_span=span

func _initialize()->void:_test.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<=14:printerr("FAIL ",label)

func _event(id:String)->void:events.append(id)

func _sim(save:Dictionary={},two:=false)->Operation:
	var s:=Operation.new()
	s.setup(16,1,{"patrol":save},plan)
	s.partner.take_control(s,two)
	s.event.connect(_event)
	s.player.invulnerable=180.
	s.ally.invulnerable=180.
	for guard in s.foes:guard.wait=180.
	return s

func _advance(s:Operation,n:=1)->void:
	for _i in n:s.tick(DT,Vector2.ZERO,Vector3.INF,{})

func _walk(sp:Space,start:Vector3,goal:Vector3)->bool:
	if not sp.clear(start) or not sp.clear(goal):return false
	for i in 45:
		if start.distance_to(goal)<.005:return true
		var next:=sp.corner(start,goal)
		if not sp.can_run(start,next) or not sp.clear(next) or next.distance_to(start)<.001:return false
		start=next
	return false

func _map()->void:
	var s:=_sim()
	var shut:=s.space
	var opened:=s._open_space
	check(shut.used_bake and opened.used_bake,"both bakes current")
	var stations:Array=[s.player.pos,s.ally.pos]+plan.stations[0]+plan.stations[1]
	for at in stations:
		check(not _walk(shut,at,plan.exit),"closed path "+str(at))
		for chain in plan.stations[1]:check(_walk(shut,at,chain),"reachable chain "+str(at))
		check(_walk(opened,at,plan.exit),"open path "+str(at))
	# Sweep the whole separator and both map boundaries with a longer
	# impulse than a dodge. It cannot sneak through a post corner.
	for i in range(-156,157):
		var a:=Vector3(i*.1,.0,-79.04)
		var b:=a+Vector3.FORWARD*4.5
		if shut.clear(a):check(shut.slide(a,b-a).z> -79.5,"slide through gate at "+str(i))
		check(not shut.can_run(a,b) and not shut.can_cut(a,b) and not shut.can_shoot(a,b),"sealed boundary")
		check(shut.cast(a+Vector3.UP*1.4,b+Vector3.UP*1.4).zone=="cover","bullet stopped")
	check(opened.can_run(PERSON,FAR) and opened.can_shoot(PERSON,FAR),"open threshold")
	check(opened.cast(PERSON+Vector3.UP*1.52,FAR+Vector3.UP*1.52).zone=="miss","clear shot")
	check(opened.cast(PERSON+Vector3.UP*5.35,FAR+Vector3.UP*5.35).zone=="cover","solid lintel")
	check(s.foes.size()==19,"all actors present before reaching street")
	events.clear()
	s.player.pos=plan.stations[1][0]
	_advance(s,3)
	s.use()
	check(s.task==0 and not s.confirmed and events.count("A012")==1,"wrong-order interaction")
	s.player.pos=PERSON
	s.press("dodge")
	for _i in 40:s.tick(DT,Vector2.UP,Vector3.INF,{"run":true})
	check(s.player.pos.z> -79.5,"live dodge")
	for i in range(15,19):
		var f:=s.foes[i]
		s.harm(f,10000.,1000.,"finisher")
		check(f.standby and f.pos==f.post and f.hp==f.max_hp and not s._live(i) and f.warning=="","dormant rear guard")
	check(s.task==0 and s.lift==.0 and s.prompt()=="","attempts do not raise the gate")

func _phone(skip:bool)->void:
	var s:=_sim({},true)
	var g:=Subtitles.new()
	var radio:=Radio.new()
	radio.arrive(g,s)
	s.event.connect(func(key:String):radio.trigger(g,s,key))
	events.clear()
	s.ally.pos=plan.stations[0][1]
	s.partner.control(s,{"interact":true})
	_advance(s,58)
	s.player.pos=plan.stations[0][0]
	s.use()
	_advance(s,44)
	check(s.phone_active() and s.snapshot().is_empty() and s.prompt()=="略过通话","phone in progress")
	check("pharmacy" in events and not "first" in events,"no premature checkpoint")
	if skip:
		s.use()
		check("pharmacy_skip" in events and "f16_first_05" in radio.archive_ids(),"manual skip keeps evidence")
	else:
		# Let the player reach the chains as the conversation plays. No
		# interaction is armed by continuing to listen at the door.
		s.player.pos=plan.stations[1][0]
		var heard:=false
		for _i in 1500:
			g.line_left=maxf(.0,g.line_left-DT)
			radio.tick(g,s,DT)
			if not s.phone_active():break
			heard=heard or radio._current_id=="f16_first_05"
			_advance(s)
		check(heard and not "pharmacy_skip" in events,"natural call acknowledged")
	check(s.heard_pharmacy and events.count("first")==1 and s.task==1,"first checkpoint")
	check(not s.confirmed and not s.raising and s.space.used_bake,"call does not raise gate")
	check(_sim(s.snapshot()).heard_pharmacy,"hearing preserved")
	s.event.disconnect(s.event.get_connections().back().callable)

func _lift()->void:
	var save:={"task":1,"mask":(1<<15)-1,"x":-7.,"z":-107.,"seconds":5.}
	var s:=_sim(save,true)
	events.clear()
	check(s.player.pos==plan.stations[1][0] and s.ally.pos.z> -79.5,"legacy bypass restored to handle")
	s.use()
	_advance(s,250)
	check(s.lever==.0 and s.confirmed and events.count("A013")==1,"no solo lift in split mode")
	s.use()
	check(not s.confirmed and s.lever==.0,"F cancels")
	s.ally.pos=plan.stations[1][1]
	s.partner.control(s,{"interact":true})
	_advance(s,56)
	s.use()
	_advance(s,16)
	check(s.chain_pull>.7 and s.lever>.31 and s.lever<1. and not s.raising,"chains tensioned")
	check(plan.handles[1][0].y>1.17,"shared plan remains immutable")
	s.partner.control(s,{"interact":true})
	_advance(s,8)
	check(not s.partner.waiting and s.lever==.0 and not s.raising,"P2 cancels before latch")
	s.partner.take_control(s,false)
	for i in 180:
		if s.raising:break
		_advance(s)
	check(s.raising and not s.confirmed and s.task==1 and "market_latched" in events,"disconnect auto-assist")
	s.partner.take_control(s,true)
	_advance(s,50)
	check(absf(s.lift-.527)<.01 and not s.space.can_run(PERSON,FAR),"half-open still locked")
	var back:=_sim(s.snapshot())
	check(back.task==1 and not back.raising and back.lift==.0 and back.space.used_bake,"half-open load")
	check(back.player.pos.distance_to(plan.stations[1][0])<1. and back.kills==15,"load before chain")
	_advance(s,44)
	check(s.task==1 and not s.space.can_shoot(PERSON,FAR),"locked through frame 94")
	_advance(s)
	check(s.lift==1. and s.task==2 and s.space.can_run(PERSON,FAR),"limit reached at frame 95")
	check(s.pending==0 and events.count("A014")==1 and events.count("second")==1,"rear group released")
	check(s.snapshot().mask==save.mask and _sim(s.snapshot()).space.can_run(PERSON,FAR),"open save")
	for f in s.foes:
		check(not f.standby and f.pos==f.post,"same actor before and after")
		s.harm(f,12000.,12000.,"finisher")
	_advance(s,90)
	s.player.pos=plan.exit
	_advance(s)
	check(s.complete and s.crossed==1 and not s.use(),"P2 must cross")
	s.ally.pos=FAR
	_advance(s)
	check(s.crossed==3 and s.use() and s.snapshot().crossed==3,"paired exit and progress")
	var restored:=_sim(s.snapshot(),true)
	check(restored.complete and restored.kills==19 and restored.crossed==3,"no respawn")
	s.ally.down=true
	check(not s.use(),"revive before leaving")
	check(s.space.can_run(FAR,PERSON),"can retreat")

func _scene()->void:
	var cam:=Camera3D.new()
	var stage:=Stage.new()
	root.add_child(cam)
	root.add_child(stage)
	var save:={"task":1,"mask":0,"x":5.1,"z":-78.35,"seconds":6.}
	stage.setup(cam,16,1,{"patrol":save},3,0,true,Callable())
	var s:Operation=stage.sim
	s.player.invulnerable=80.;s.ally.invulnerable=80.
	var shell:MeshInstance3D=stage.scene.get_node("MarketShutter")
	check(shell.position.y<.01 and shell.get_aabb().size.y>5.,"closed on first frame")
	var at:=PERSON+Vector3.UP*1.4
	var target:=FAR+Vector3.UP*1.4
	check(stage._limit_eye(at,target).z> -79.6,"camera cannot cross from front")
	check(stage._limit_eye(target,at).z< -79.8,"camera cannot cross from behind")
	s.use()
	for _i in 400:
		_advance(s)
		if s.lift>.42:break
	stage.visual(DT)
	check(shell.position.y>1. and shell.position.y<3.5 and s.task==1,"reduced-motion mechanical lift")
	check(not s.space.can_run(PERSON,FAR),"locked until all hardware clears")
	stage.refresh_detail(1,false)
	shell=stage.scene.get_node("MarketShutter")
	check(shell.position.y>1. and shell.position.y<3.5,"quality switch retains lift phase")
	_advance(s,62)
	stage.visual(DT)
	check(s.task==2 and shell.position.y>4.8 and stage._gate_obstacle==-1,"open presentation")
	check(stage._limit_eye(at,target).is_equal_approx(target),"open camera")
	check(stage.sparks._survey==s.space and not stage.data.shutter,"shot survey rebound")
	check(plan.shutter and stage.scene.geography.plan.shutter,"retry data remains sealed")
	stage.free()
	cam.free()

func _test()->void:
	_map()
	_phone(false)
	_phone(true)
	_lift()
	_scene()
	print("Market gate ",checks," checks, ",failures," failures")
	quit(int(failures>0))
