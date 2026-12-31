## godot --headless --path game --script ../tests/squad_threat.gd [-- full]
## Live split-screen controllers, real collision, and the operation's rescue clock.
extends SceneTree

const Mission=preload("res://front/operation.gd")
const Routes=preload("res://front/routes.gd")
const DT:=1./60.
var checks:=0
var failures:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<16:printerr("FAIL ",why)

func step(s:Mission,frames:int=1,controls:Dictionary={})->void:
	s.partner.control(s,controls)
	for _i in frames:s.tick(DT,Vector2.ZERO,Vector3.INF,{})

func lane(kind:String,distance:float,blocks:Array=[])->Mission:
	var s:=Mission.new()
	var post:=Vector3.FORWARD*distance
	var stations:=[[Vector3(-2.,0.,-38.),Vector3(2.,0.,-38.)],[Vector3(-2.,0.,-69.),Vector3(2.,0.,-69.)]]
	var plan:={"site":14,"bounds":Rect2(-19.,-130.,38.,145.),"groups":[[post]],"snipers":[],
		"spawn":Vector3.ZERO,"blocks":blocks,"exit":Vector3.FORWARD*121.,"stations":stations,"operation":true}
	s.setup(14,1,{},plan)
	s.foes.clear()
	s._place({"kind":kind,"at":post,"sector":0,"slot":0})
	s.foes[0].wait=.0
	s.alert_gap=.0
	s.partner.take_control(s,true)
	s.player.pos=Vector3.RIGHT*8.
	s.ally.pos=Vector3.ZERO
	return s

func down(s:Mission)->void:
	s.incoming(s.foes[0],500.,true)
	check(s.rescue_time>.0 and s.player.down and s.player.hp==1.,"P1 has one rescue window")

func break_lock()->void:
	var s:=lane("marksman",94.)
	var f:=s.foes[0]
	s.player.pos=Vector3.ZERO
	s.ally.pos=Vector3.RIGHT*7.
	for _i in 130:
		step(s)
		if f.locked:break
	check(f.locked and f.warning=="gun" and not f.aim_ally,"P1 originally in scope")
	down(s)
	step(s)
	check(f.aim_ally and f.warning=="" and not f.locked,"down breaks old lock")
	step(s,28)
	check(s.ally.hp==s.ally.max_hp,"P2 never inherits the locked round")
	for _i in 68:
		if f.warning!="":break
		step(s)
	check(f.aim_ally and f.warning=="gun" and f.warning_left>1.45 and s.defence.threatens_partner(s,f),"independent P2 sight acquisition")
	check(not s.Tactics.danger(s,f),"P2 cannot trigger P1 dodge")
	step(s,120)
	check(s.ally.hp<s.ally.max_hp and s.player.hp==1.,"stationary P2 takes sniper damage")

func melee(kind:String,evade:bool)->void:
	var s:=lane(kind,2.16)
	var f:=s.foes[0]
	if evade:down(s)
	for _i in 154:
		step(s)
		if f.warning!="" and f.warning_left<.15:break
	check(f.aim_ally and f.pattern in ["slash","smash"] and s.defence.threatens_partner(s,f),kind+" marks P2")
	var hp:float=s.player.hp
	if evade:step(s,1,{"move":Vector2.LEFT,"dodge":true})
	step(s,18)
	check(s.player.hp==hp and (s.ally.hp==s.ally.max_hp)==evade,kind+" respects P2 dodge")

func wall()->void:
	var block:={"rect":Rect2(-4.,-1.37,8.,.54),"type":"wall","h":1.14}
	var s:=lane("blade",2.2,[block])
	down(s)
	step(s,45)
	check(s.ally.hp==s.ally.max_hp and s.foes[0].warning=="","low obstacle blocks a slash")
	var clear:=true
	for _i in 250:
		step(s)
		clear=clear and s.space.clear(s.foes[0].pos)
		if s.ally.hp<s.ally.max_hp:break
	check(clear and s.ally.hp<s.ally.max_hp,"blade walks around the obstacle")
	block.h=2.8
	s=lane("marksman",71.,[block])
	down(s)
	step(s,136)
	check(s.ally.hp==s.ally.max_hp and s.foes[0].warning=="","no sniping through a wall")

func split()->void:
	var s:=lane("blade",2.2)
	s._place({"kind":"blade","at":s.player.pos+Vector3.FORWARD*2.,"sector":0,"slot":1})
	s.total=2
	step(s,155)
	check(s.foes[0].aim_ally and not s.foes[1].aim_ally,"guards intercept different operators")
	check(s.ally.hp<s.ally.max_hp and s.player.hp<s.player.max_hp,"both sides take real damage")

func handoff()->void:
	var s:=lane("gunner",36.)
	var f:=s.foes[0]
	for _i in 235:
		step(s)
		if f.sweep:break
	check(f.sweep and not f.aim_ally,"active burst on P1")
	s.player.invulnerable=.0
	down(s)
	step(s)
	check(not f.sweep and f.warning=="" and f.aim_ally,"MG ceases fire before changing target")
	s.partner.take_control(s,false)
	step(s,24)
	check(f.aim_ally and s.rescue_time>.0,"unplugging the second pad keeps the casualty off the threat list")
	step(s,100)
	check(s.stats.hero_revives==1 and not s.player.down,"AI reaches P1 and helps")
	s=lane("blade",2.16)
	f=s.foes[0]
	step(s,30)
	check(f.aim_ally and f.warning!="","P2 is threatened")
	s.partner.receive(s,500.,f.pos)
	step(s)
	check(s.ally.down and not f.aim_ally and f.warning=="","P2 casualty cancels the pending attack")

## Bring the second operator up a free approach to a real close guard.
## Sector release, crowd resolution and the normal warning limits all stay on.
func site_close(id:int,level:int)->void:
	var s:=Mission.new()
	s.setup(id,level,{},Routes.plan(id))
	s.partner.take_control(s,true)
	s.player.invulnerable=12.
	var guard:Dictionary={}
	for _i in 255:
		if _i==120:s.ally.pos=s.layout.stations[0][1]
		for f in s.foes:
			if f.kind in ["blade","shield"] and f.warning=="":
				guard=f
				break
		if not guard.is_empty():break
		step(s)
	var label:String=s.layout.name+" / "+str(level)
	check(not guard.is_empty(),label+" releases a close patrol")
	if guard.is_empty():return
	var approach:=Vector3.INF
	for n in 16:
		var at:Vector3=guard.pos+Vector3.BACK.rotated(Vector3.UP,n*TAU/16.)*2.14
		if not s.space.clear(at) or not s.space.can_run(guard.pos,at):continue
		var free:=true
		for f in s.foes:
			if f.pos.distance_to(at)<1.1:free=false
		if free:
			approach=at
			break
	check(approach.is_finite(),label+" free approach to guard")
	if not approach.is_finite():return
	s.ally.pos=approach
	var wound:=false
	var called:=false
	for _i in 360:
		step(s)
		if not guard.get("aim_ally",false) or guard.pattern not in ["slash","smash"]:continue
		if not s.defence.threatens_partner(s,guard):continue
		called=true
		if guard.warning_left>DT:continue
		var before:float=s.ally.hp
		step(s)
		wound=s.ally.hp<before
		break
	print(label,"  ",guard.kind,"  P2 melee ",wound)
	check(called and wound,label+" exposed P2 takes a signalled close strike")
	check(s.space.clear(s.ally.pos) and s.space.clear(guard.pos),label+" close approach stays on the floor")

func site(id:int,level:int)->void:
	var s:=Mission.new()
	# Test the last rescuer in isolation. With rifle sections still alive
	# additional bursts are expected, and they may draw EVERY shot away
	# from P2. Tests in frontline20 cover those simultaneous orders.
	var options:={}
	if id in [21,22]:options.patrol={"section":[0,0,0,0,0,0,0,0,0,0,0,0]}
	s.setup(id,level,options,Routes.plan(id))
	s.partner.take_control(s,true)
	var name_:String=s.layout.name+" / "+str(level)
	if id==20:
		step(s,105)
		check(s.battle.hold_posts() and s.foes.all(func(f):return f.warning.is_empty()),"quiet marksmen wait for alarm")
		s.battle._warning_now(s)
	var spawn:Vector3=s.layout.spawn
	s.ally.pos=spawn
	for side:float in [1.,-1.]:
		var place:=spawn+Vector3.RIGHT*side*3.
		if s.space.clear(place) and s.space.can_run(spawn,place):
			s.player.pos=place
			break
	check(s.player.pos.distance_to(spawn)>2.25,name_+" rescue needs movement")
	down(s)
	var evade:=false
	var split_fire:=false
	var role:=""
	var direction:Vector3=spawn.direction_to(s.player.pos)
	var move:=Vector2(direction.x,direction.z)
	for _i in 250:
		var warnings:=0
		var action:Dictionary={}
		for f in s.foes:
			if f.warning=="":continue
			warnings+=1
			if not f.get("aim_ally",false):split_fire=true
			if not evade and f.warning_left<.14 and s.defence.threatens_partner(s,f):
				action={"move":move,"dodge":true}
				role=f.kind
				evade=true
		if warnings>1:split_fire=true
		step(s,1,action)
		if evade and s.ally.dodge_cd<.44:break
	check(evade and not split_fire and s.stats.partner_rolls==1,name_+" only one lane while rescuing")
	check(s.player.hp==1. and s.ally.hp==s.ally.max_hp,name_+" dodge protects rescuer")
	for _i in 46:
		if s.partner.can_revive(s):break
		var to:Vector3=s.ally.pos.direction_to(s.player.pos)
		step(s,1,{"move":Vector2(to.x,to.z)})
	step(s,1,{"revive":true})
	check(s.stats.hero_revives==1 and s.player.hp>1. and s.rescue_time==.0,name_+" successful rescue")
	check(s.space.clear(s.ally.pos) and s.space.clear(s.player.pos),name_+" both operators on clear ground")
	print(name_,"  ",role,"  ",snappedf(s.elapsed,.01)," s  ",s.stats.hero_revives," revived")

func _initialize()->void:
	break_lock()
	for kind in ["blade","shield","warden"]:
		melee(kind,false)
		melee(kind,true)
	wall()
	split()
	handoff()
	for level in ([0,1,2] if "full" in OS.get_cmdline_user_args() else [1]):
		for id in range(Routes.FIRST,Routes.LAST+1):
			site(id,level)
			site_close(id,level)
	print("Squad threat ",checks," checks, ",failures," failures")
	quit(int(failures>0))
