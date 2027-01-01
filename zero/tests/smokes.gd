## godot --headless --path game --script ../tests/smokes.gd
extends SceneTree
const Smoke=preload("res://front/smokes.gd")
const Routes=preload("res://front/routes.gd")
const Mission=preload("res://front/operation.gd")
const EYE:=Vector3(.82,2.12,2.48)
const UP:=Vector3.UP
const DT:=1./60.

class Lane:
	extends "res://combat/engagement.gd"
	signal radio(speaker:String,line:String)
	var partner:=preload("res://front/partner.gd").new()
	var ally:Dictionary
	var smoke:=Smoke.new()
	var defence:=preload("res://front/opposition.gd").new()
	var rescue_time:=.0
	func _spawn()->void:index=14
	func add(kind:String,d:float)->Dictionary:
		_join(kind,Vector3.FORWARD*d,foes.size(),-1)
		var f:Dictionary=foes.back()
		f.post=f.pos;f.sector_id=0;f.wait=.0
		total+=1
		return f
	func advance(n:int)->void:
		for _i in n:
			elapsed+=DT
			_timers(DT)
			smoke.tick(self,DT)
			for f in foes:
				if not f.munitions.is_empty():Tactics.Special.flight(self,f,DT)
				if not _ending and f.hp>.0:defence.tick(self,f,DT)
			_collide()

var checks:=0
var errors:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if ok:return
	if errors<20:printerr("FAIL ",msg)
	errors+=1

func lane(blocks:Array=[])->Lane:
	var s:=Lane.new()
	s.setup(1,1,{},{"site":14,"operation":true,"spawn":Vector3.ZERO,
			"bounds":Rect2(-18.,-122.,36.,134.),"blocks":blocks})
	s.alert_gap=.0
	s.partner.setup(s)
	s.ally.down=true
	s.smoke.setup(s)
	return s

func throw(s:Lane,ray:Vector3=Vector3.FORWARD)->Dictionary:
	check(s.smoke.throw_at(s,0,EYE,ray),"valid release")
	if s.smoke.clouds.is_empty():return {}
	var c:Dictionary=s.smoke.clouds.back()
	check(c.flight and c.age==.0 and c.duration>.25 and c.velocity.is_finite(),"airborne sample")
	for n in range(1,c.path.size()):
		check(s.space.cast(c.path[n-1],c.path[n]).zone=="miss","no penetration at sample %d"%n)
	return c

func path()->void:
	var s:=lane()
	var c:=throw(s)
	check(c.origin.distance_to(s.player.pos+UP*1.5)<.3,"starts at shoulder, not camera")
	check(c.origin.is_equal_approx(Vector3(-.217,1.5,-.185)),"left hand keeps rifle side clear")
	check(absf(c.landing.z+10.)<.03 and absf(c.landing.y-.075)<.01,"flat sight lands at ten metres")
	s=lane()
	c=throw(s,Vector3.DOWN)
	check(absf(c.landing.z+1.25)<.03,"place close to boots")
	s=lane()
	c=throw(s,Vector3(0.,.8,-1.))
	check(absf(c.landing.z+16.5)<.03,"bounded long lob")
	var wall:={"rect":Rect2(-3.,-4.5,6.,.5),"h":4.,"type":"wall"}
	s=lane([wall])
	c=throw(s)
	check(c.landing.z> -3.94 and c.landing.y<.1,"wall deflection and gravity")
	wall.h=1.16
	s=lane([wall])
	c=throw(s)
	check(c.landing.z< -9.9,"arc clears low cover")
	wall.rect=Rect2(-3.,-11.,6.,4.)
	s=lane([wall])
	c=throw(s)
	check(absf(c.landing.y-1.235)<.01,"settles on a box")
	s=lane()
	s.space._add_box("steel",Vector3(-3.,1.84,-11.),Vector3(6.,.5,12.))
	c=throw(s)
	check(c.landing.z> -8. and c.landing.y<.1,"roof sends can back down")
	s=lane()
	s.player.pos.x=16.
	check(s.smoke.throw_at(s,0,s.player.pos+UP*1.5,Vector3.RIGHT),"side throw")
	check(s.smoke.clouds[0].landing.x<17.94,"stays inside field")
	s=lane([{"rect":Rect2(-1.4,-25.,1.,28.),"h":4.,"type":"wall"}])
	c=throw(s,Vector3(-.67,.0,-.73))
	check(s.space.cast(UP*1.5,c.origin).zone=="miss" and c.origin.x<-.28,"hand clears wall at tightest release angle")
	for point:Vector3 in c.path:
		check(point.x>=-.4+Smoke.CAN-.001,"can remains on the near side of the wall")

func supplies()->void:
	var s:=lane()
	var m:=s.smoke
	check(m.charges==[1,1] and m.cooldown==[.0,.0],"start with one can each")
	for slot in [-1,1,2]:check(not m.throw_at(s,slot,EYE,Vector3.FORWARD),"reject unavailable operator")
	for ray in [Vector3.ZERO,Vector3.INF]:check(not m.throw_at(s,0,EYE,ray),"reject invalid sight")
	s.player.down=true
	check(not m.throw_at(s,0,EYE,Vector3.FORWARD) and m.charges==[1,1],"no throw by casualty")
	s.player.down=false
	s.ally.down=false
	s.partner.take_control(s,true)
	check(m.throw_at(s,0,EYE,Vector3.FORWARD) and m.charges==[0,1],"P1 spends own supply")
	check(not m.throw_at(s,0,EYE,Vector3.FORWARD) and m.clouds.size()==1,"no repeat")
	check(m.throw_at(s,1,EYE,Vector3.FORWARD) and m.charges==[0,0],"P2 independent release")
	check(m.clouds[1].owner==1 and m.clouds[1].uid!=m.clouds[0].uid,"different cans")
	m.tick(s,Smoke.RECHARGE-.1)
	check(m.clouds.is_empty() and m.charges==[0,0] and m.cooldown[0]>.0,"empty before cooldown")
	m.tick(s,.11)
	check(m.charges==[1,1] and m.cooldown==[.0,.0],"automatic resupply")
	check(m.throw_at(s,1,EYE,Vector3.FORWARD),"use next can")
	m.refill(s);m.refill(s)
	check(m.charges==[1,1] and m.clouds.size()==1,"refill caps charges, preserves active throws")
	m.setup(s)
	check(m.charges==[1,1] and m.clouds.is_empty(),"reset")

func volume()->void:
	var s:=lane()
	var c:=throw(s)
	var m:=s.smoke
	var end:=Vector3.FORWARD*86.
	check(not m.blocks(Vector3.ZERO,end),"no smoke in flight")
	m.tick(s,c.duration)
	check(not c.flight and c.pos.distance_to(c.landing)<.001 and c.age<.001,"deployment sample")
	m.tick(s,1.55)
	check(c.radius==4.6 and c.density==1. and c.height==1.85,"full cloud")
	check(m.blocks(Vector3.ZERO,end) and m.blocks(end,Vector3.ZERO),"symmetric obstruction")
	check(not m.blocks(Vector3.ZERO,end*.08),"smoke behind the target")
	var mid:Vector3=c.pos.slide(UP)
	check(not m.blocks(mid,mid+Vector3.RIGHT*2.5) and m.blocks(mid,mid+Vector3.RIGHT*3.2),"point blank visibility")
	check(not m.blocks(mid+UP*4.,mid+UP*4.+Vector3.FORWARD*5.),"sight over the cloud")
	check(not m.blocks(Vector3(5.2,0,0),Vector3(5.2,0,-80.)),"no obstruction outside the plume")
	var before:Vector3=c.pos
	m.tick(s,2.)
	check(c.pos.distance_to(before+c.wind*2.)<.001 and c.landing!=c.pos,"wind does not move the metal")
	m.tick(s,Smoke.LIFE-c.age-.05)
	check(c.density<.1 and not m.blocks(Vector3.ZERO,end),"fade restores sight")
	m.tick(s,.06)
	check(m.clouds.is_empty(),"expires")

func sniper()->void:
	var s:=lane()
	var f:=s.add("marksman",91.)
	s.advance(34)
	throw(s,Vector3.DOWN)
	s.advance(49)
	check(f.locked and f.warning=="gun","locked before smoke blooms")
	s.advance(16)
	check(f.warning=="" and f.sight==.0 and s.stats.injury==.0,"interrupt a locked shot")
	s.advance(112)
	check(f.pos.distance_to(f.post)>2. and f.warning=="" and s.stats.injury==.0,"probe around the screen")
	s.advance(330)
	check(s.stats.injury>.0 or f.warning=="gun","reacquire after dispersion")

func close_guard()->void:
	for kind in ["blade","shield","warden"]:
		var s:=lane()
		throw(s,Vector3.DOWN)
		s.advance(125)
		var f:=s.add(kind,9.)
		var warned:=false
		var hidden_attack:=false
		for _i in 305:
			s.advance(1)
			if f.warning!="":
				warned=true
				if s.smoke.blocks(f.pos,s.player.pos):hidden_attack=true
			if s.stats.injury>.0:break
		check(warned and not hidden_attack and s.stats.injury>.0,kind+" closes into visibility before a warned attack")

func battery()->void:
	var s:=lane()
	var f:=s.add("gunner",32.)
	s.advance(117)
	throw(s,Vector3.DOWN)
	s.advance(45)
	check(f.sweep and f.volley>0,"burst started before deployment")
	var count:int=f.volley
	s.advance(21)
	check(not f.sweep and f.warning=="" and f.volley<9 and f.volley>=count,"cut a sweep short")
	var hp:float=s.player.hp
	var yaw:float=f.yaw
	s.advance(143)
	check(f.pos==f.post and s.player.hp==hp and absf(f.yaw-yaw)>.01,"scan from mount without firing")
	s=lane()
	f=s.add("grenadier",11.)
	throw(s,Vector3.DOWN)
	s.advance(63)
	check(f.munitions.size()==1 and f.warning=="","released grenade stays live")
	s.advance(90)
	check(f.munitions.is_empty() and s.stats.injury>.0,"smoke cannot stop an airborne explosive")

func support()->void:
	var s:=lane()
	s.ally.down=false
	s.ally.pos=Vector3.RIGHT*2.
	var f:=s.add("marksman",24.)
	f.attacks=1
	var fire=s.partner._fire
	check(fire.select(s,.2)==0,"partner spots hostile before smoke")
	throw(s)
	s.smoke.tick(s,2.6)
	var rounds:int=s.ally.ammo
	fire._shoot(s,f,true)
	check(s.ally.ammo==rounds and fire.select(s,.2)<0,"smoke breaks queued shots and partner selection")
	s.smoke.tick(s,7.)
	check(fire.select(s,.2)==0,"partner reacquires")

func rescue()->void:
	var s:=Mission.new()
	s.setup(14,1,{},Routes.plan(14))
	s.partner.take_control(s,true)
	s.ally.pos=s.player.pos+Vector3.LEFT*2.6
	s.incoming(s.foes[0],500.,true)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.position=s.ally.pos+EYE
	cam.look_at(s.ally.pos+Vector3.FORWARD*1.45)
	check(s.player.down and not s.toss_screen(0,cam),"casualty cannot throw")
	check(s.toss_screen(1,cam) and s.smoke.charges==[1,0],"second operator covers rescue")
	for _i in 110:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	s.partner.control(s,{"move":Vector2.RIGHT})
	for _i in 14:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	s.partner.control(s,{"revive":true})
	s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.stats.hero_revives==1 and s.ally.hp==s.ally.max_hp,"revive inside the screen")
	check(s.smoke.blocks(s.player.pos,s.foes[0].pos),"screen still protects revived operator")
	cam.free()

func site(id:int,late:bool=false)->void:
	var s:=Mission.new()
	s.setup(id,1,{},Routes.plan(id))
	s.partner.take_control(s,true)
	var name_:String=s.layout.name
	var fx:Array=[]
	s.cue.connect(func(key,_gain,_pitch):fx.append(key))
	var hits:Array=[]
	var mist:=s.smoke
	s.fx.connect(func(key,a,b,_tint):
		if key=="hit":hits.append([mist.blocks(a.slide(UP),b.slide(UP)),mist.clouds.back().flight if not mist.clouds.is_empty() else false]))
	var sniper_foe:Dictionary={}
	for f in s.foes:
		if f.kind=="marksman" and s.space.can_shoot(f.pos,s.player.pos):
			sniper_foe=f
			break
	check(not sniper_foe.is_empty(),name_+" has an actual sniper lane")
	if sniper_foe.is_empty():return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.position=s.player.pos+EYE
	cam.look_at(cam.position+s.player.pos.direction_to(sniper_foe.pos))
	check(s.toss_screen(0,cam),name_+" P1 throw")
	var delay:=122 if late else 26
	for _i in delay:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	cam.position=s.ally.pos+EYE
	cam.look_at(s.ally.pos+Vector3.FORWARD*1.45)
	check(s.toss_screen(1,cam),name_+" P2 throw")
	for _i in 217-delay:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.smoke.blocks(s.player.pos,sniper_foe.pos),name_+" actual sniper lane obscured")
	check(sniper_foe.warning=="" or sniper_foe.aim_ally,name_+" shot against P1 suspended")
	check(s.smoke.charges==[0,0] and s.smoke.clouds.size()==2,name_+" both screens active")
	check(fx.count("pintab")==2 and fx.count("smokecan")==2,name_+" one pin and release sound each")
	for hit in hits:check(not hit[0],name_+" no damage across obscured sightline")
	if late:
		check(hits.size()>=1 and hits.any(func(hit):return hit[1]) and s.player.hp==s.player.max_hp and s.ally.hp<s.ally.max_hp,"exposed flank takes fire while the can is still in flight")
		cam.free()
		return
	check(s.ally.hp==s.ally.max_hp and s.player.hp==s.player.max_hp,name_+" coordinated opening protected")
	s.player.invulnerable=30.
	s.ally.invulnerable=30.
	for station in 2:
		if id==20 and station==0:
			for group in s.battle.PAIRS:
				for ticket in group:
					s.harm(s.foes[s.posts[ticket].actor],9000.,9000.,"bullet",{"weapon":"sniper","zone":"body"})
				s.tick(DT,Vector2.ZERO,Vector3.INF,{})
			check(s.task==1 and s.smoke.charges==[1,1] and s.smoke.cooldown==[.0,.0],"both screens restored at lookout")
			continue
		if id in [21,22] and station==1:
			for t in s.battle.tanks:
				s.battle.marked=t.slot
				s.battle.incoming=DT
				s.tick(DT,Vector2.ZERO,Vector3.INF,{})
			check(s.battle.clear_armor() and s.task==1,"fire support does not move the team")
		s.player.pos=s.layout.stations[station][0]
		s.ally.pos=s.layout.stations[station][1]
		if station==1:
			if s.phone_active():s.use()
			cam.position=s.player.pos+EYE
			check(s.toss_screen(0,cam),name_+" use the first resupply")
		s.use()
		s.partner.control(s,{"interact":true})
		for _i in 190:
			s.tick(DT,Vector2.ZERO,Vector3.INF,{})
			if s.task>station:break
		check(s.task>station and s.smoke.charges==[1,1] and s.smoke.cooldown==[.0,.0],name_+" refill at station %d"%station)
	cam.free()
	print(name_," smoke releases ",fx.count("pintab"),", stations ",s.task)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	path();supplies();volume();sniper();close_guard()
	battery();support();rescue()
	site(16,true)
	for id in range(Routes.FIRST,Routes.LAST+1):site(id)
	print("Smoke ",checks," checks, ",errors," failures")
	quit(int(errors>0))
