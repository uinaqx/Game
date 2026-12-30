## godot --headless --path game --script ../tests/rescue.gd
## Use the operation's own fixed clock, defenders, switches and defeat hold.
extends SceneTree

const Mission=preload("res://front/operation.gd")
const Routes=preload("res://front/routes.gd")
const DT:=1./60.
var checks:=0
var failures:=0

func check(ok:bool,reason:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<15:printerr("FAILED ",reason)

func field(site:int=14,coop:bool=true)->Mission:
	var s:=Mission.new()
	s.setup(site,1,{},Routes.plan(site),915)
	s.partner.take_control(s,coop)
	# Isolate each directed damage event from the active enemy patrol.
	s.player.invulnerable=120.
	s.ally.invulnerable=120.
	return s

func advance(s:Mission,n:int)->void:
	for i in n:s.tick(DT,Vector2.ZERO,Vector3.INF,{})

func lethal(s:Mission)->void:
	s.player.invulnerable=.0
	s.incoming(s.foes[0],800.,true)

func casualty()->void:
	var s:=field()
	var origin:Vector3=s.player.pos
	var hand:String=s.player.hand
	lethal(s)
	check(s.rescue_time==12. and s.player.down and s.player.hp==1. and not s._ending,"first lethal hit")
	s.partner.control(s,{"interact":true})
	advance(s,3)
	check(s.rescue_time>11.8 and s.stats.hero_revives==0,"out of reach")
	for i in 321:
		s.press("pistol")
		s.press("dodge")
		s.press("attack")
		s.press("cover")
		s.tick(DT,Vector2.UP,Vector3.FORWARD,{"attack":true,"guard":true,"aim":true})
	check(s.player.hp==1. and s.stats.breath==.0 and s.player.action=="kneel","no breath while down")
	check(s.stats.shot==0 and s.stats.roll==0 and origin==s.player.pos and s.player.hand==hand and not s.wall.active(),"P1 inputs suspended")
	check(not s.use() and s.prompt()=="" and not s.called,"no disabled interaction")
	s.partner.control(s,{"attack":true})
	advance(s,1)
	check(s.stats.partner_shots==1,"P2 may still shoot")
	s.ally.pos=origin+Vector3.RIGHT*1.5
	check(s.partner.can_revive(s),"P2 in reach")
	s.partner.control(s,{"interact":true,"attack":true})
	advance(s,1)
	check(not s.player.down and s.rescue_time==.0 and s.stats.hero_revives==1,"A restores P1")
	check(s.player.hp>s.player.max_hp*.5 and s.player.invulnerable>2. and s.stats.partner_shots==1,"short protection, no shot during rescue")
	s.tick(DT,Vector2.UP,Vector3.INF,{})
	check(s.player.pos.z<origin.z and s.stats.shot==0,"control returned without stale attack")
	lethal(s)
	check(s.rescue_time==.0 and s.player.hp==.0,"no second rescue in one attempt")
	advance(s,52)
	check(s.lost,"normal retry after second fall")
	s.setup(14,1,{},Routes.plan(14),915)
	check(not s.rescue_used and not s.lost and s.roster.size()==19 and s.pending==s.total-s.foes.size(),"clean retry")

func loss()->void:
	var s:=field(14,false)
	lethal(s)
	advance(s,50)
	check(s.lost and s.rescue_time==.0,"solo defeat unchanged")
	s=field()
	lethal(s)
	advance(s,719)
	check(s.rescue_time>.0 and s.rescue_time<.02 and not s.lost,"last tick of twelve seconds")
	advance(s,49)
	check(s.lost and s.rescue_time==.0 and s.player.hp==.0,"timed out")
	for first in [true,false]:
		s=field()
		if first:lethal(s)
		s.ally.invulnerable=.0
		s.partner.receive(s,800.,s.foes[0].pos)
		if not first:lethal(s)
		advance(s,52)
		check(s.lost and s.ally.down and s.rescue_time==.0,"both down, either order")

func controller_loss()->void:
	var s:=field()
	# A thin concrete divider is within arm's reach as the crow flies.
	s.player.pos=Vector3(-3.9,.0,-13.55)
	s.ally.pos=Vector3(-3.9,.0,-15.65)
	lethal(s)
	check(not s.partner.can_revive(s),"blocked by cover")
	s.partner.control(s,{"revive":true})
	advance(s,1)
	check(s.player.down,"no rescue through concrete")
	s.partner.take_control(s,false)
	advance(s,215)
	check(not s.player.down and s.rescue_time==.0 and s.stats.hero_revives==1,"AI reaches casualty after disconnect")
	check(s.space.clear(s.ally.pos) and not s.lost,"recovery on walkable side")

func last_guard()->void:
	var s:=field()
	var save:={"task":2,"mask":(1<<s.total)-2}
	s.setup(14,1,{"patrol":save},Routes.plan(14),915)
	s.partner.take_control(s,true)
	s.ally.invulnerable=120.
	lethal(s)
	s.harm(s.foes[0],9000.,9000.,"support",{"zone":"body","secondary":true,"weapon":"rifle"})
	advance(s,35)
	check(s.kills==s.total and not s.complete and not s.won and s.rescue_time>.0,"rescue precedes victory")
	s.ally.pos=s.player.pos+Vector3.BACK*1.35
	s.partner.control(s,{"revive":true})
	advance(s,21)
	check(s.stats.hero_revives==1 and s.complete and s.won,"victory after last guard and lift")

func mark()->void:
	var s:=field()
	var rifle:=s.foes[0]
	var eye:Vector3=s.player.pos+Vector3.UP*1.67
	s.set_aim_ray(eye,eye.direction_to(rifle.pos+Vector3.UP*1.28))
	s.command()
	check(s.ping_time==5. and s.ping.distance_to(rifle.pos+Vector3.UP*1.28)<.65,"G long camera ray")
	rifle.pos.x+=.27
	advance(s,1)
	check(s.ping.distance_to(rifle.pos+Mission.CHEST)<.01,"live hostile mark")
	var point:=Vector3(1.,.0,-3.)
	s.set_aim_ray(eye,eye.direction_to(point))
	s.command()
	check(s.ping.distance_to(point)<.05 and s.ally.mark<0,"G ground ray, not an AI order")
	var signal_at:=Vector3(-7.5,1.15,-22.1)
	s.command_point(signal_at)
	s.command_point(Vector3.INF)
	check(s.ping==signal_at and s.ping_time==5.,"P2 shared world point")
	advance(s,302)
	check(not s.ping.is_finite() and s.ping_time==.0,"ping expires")
	s.command_point(signal_at)
	s.partner.take_control(s,false)
	advance(s,1)
	check(not s.ping.is_finite(),"disconnect clears marker")

func stations(site:int)->void:
	var s:=field(site)
	for task in 2:
		var station:Array=s.layout.stations[task]
		s.ally.pos=station[1]
		s.partner.control(s,{"interact":true})
		advance(s,73)
		check(s.task==task and s.partner.waiting and s.ready and not s.confirmed,"P2 can wait first %d/%d"%[site,task])
		advance(s,50)
		check(s.partner.on_station(s) and s.ally.pos.distance_to(station[1])<1.,"remote P1 does not cancel")
		s.partner.control(s,{"interact":true})
		advance(s,3)
		check(not s.partner.waiting and not s.ready and s.partner.can_operate(s),"A releases")
		s.partner.control(s,{"interact":true})
		advance(s,57)
		s.player.pos=station[0]
		s.use()
		advance(s,37)
		check(s.task==task+1 and not s.partner.waiting and s.lever==.0,"paired switch %d/%d"%[site,task])

func posts(site:int)->void:
	var s:=field(site)
	s.ally.pos=s._pool[0].at
	var count:=s.foes.size()
	s._until=60.
	s._feed(DT)
	check(s.foes.size()==count+1 and s._extreme<=s.ally.pos.z,"P2 alone wakes patrol")
	var tickets:={}
	for f in s.foes:tickets[f.ticket]=true
	s.ally.pos=s.layout.exit
	for i in s.total:
		if s._pool.is_empty():break
		s.player.pos=s._pool[0].at
		var before:=s.foes.size()
		s._feed(DT)
		if s.foes.size()<=before:break
		var f:Dictionary=s.foes.back()
		check(f.pos.distance_to(s.player.pos)>=12. and f.pos.distance_to(s.ally.pos)>=12. and s.space.clear(f.pos),"safe arrival at %d"%site)
		check(not tickets.has(f.ticket),"unique patrol ticket")
		tickets[f.ticket]=true
	check(s.pending==0 and tickets.size()==s.total,"no lost patrol or camped last post")

func _initialize()->void:
	casualty()
	loss()
	controller_loss()
	last_guard()
	mark()
	for site in range(Routes.FIRST,Routes.LAST+1):
		stations(site)
		posts(site)
	print("rescue checks=",checks," failures=",failures)
	quit(1 if failures else 0)
