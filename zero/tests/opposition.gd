## godot --headless --path game --script ../tests/opposition.gd
extends SceneTree
const Routes=preload("res://front/routes.gd")
const AI=preload("res://combat/sim_ai.gd")
const DT:=1./60.

class Field:
	extends "res://combat/engagement.gd"
	signal radio(who:String,line:String)
	var partner:=preload("res://front/partner.gd").new()
	var ally:Dictionary
	var defence:=preload("res://front/opposition.gd").new()
	var rounds:Array=[]
	var hit_from:=Vector3.INF
	func _spawn()->void:
		index=layout.site
		partner.setup(self)
		ally.pos=player.pos+Vector3.RIGHT*4.
		ally.down=true
	func add(kind:String,at:Vector3)->Dictionary:
		_join(kind,at,foes.size(),-1)
		total+=1
		var f:Dictionary=foes.back()
		f.wait=.0
		f.post=at
		f.sector_id=0
		return f
	func trace(key:String,a:Vector3,b:Vector3,col:Color)->void:
		if key=="shot" and col==Tactics.BULLET:rounds.append([a,b])
		if key=="hit" and a.distance_to(ally.pos)<2.:hit_from=b
	func _enemy_tick(dt:float)->void:
		partner.tick(self,dt)
		defend(dt)
	func defend(dt:float)->void:
		for f in foes:
			if not f.munitions.is_empty():Tactics.Special.flight(self,f,dt)
			if f.hp>0. and not _ending:defence.tick(self,f,dt)
	# Leave both targets stationary for isolated sight and pose tests.
	func step(count:int=1)->void:
		for _n in count:
			elapsed+=DT
			_timers(DT)
			defend(DT)
			_collide()

var checks:=0
var fail:=0
func check(ok:bool,description:String)->void:
	checks+=1
	if ok:return
	if fail<16:printerr("FAIL ",description)
	fail+=1

func field(blocks:Array=[],difficulty:int=1,map:Dictionary={})->Field:
	var s:=Field.new()
	if map.is_empty():
		map={"bounds":Rect2(-21.,-134.,42.,150.),"site":14,"operation":true,
			"spawn":Vector3.ZERO,"blocks":blocks}
	s.setup(14,difficulty,{},map,74)
	s.alert_gap=.0
	s.fx.connect(s.trace)
	return s

func sniper(d:float,level:int)->void:
	var s:=field([],level)
	var f:=s.add("marksman",Vector3.FORWARD*d)
	s.step(24)
	check(f.warning=="gun" and f.reach>=d and AI.danger(s,f),"scope reaches %d m"%d)
	check(f.anticipation>1.4 and f.pos==f.post,"silent aim before release")
	for _i in 150:
		if f.locked:break
		s.step()
	check(f.locked and f.warning_left>.43,"locked interval")
	s.step(34)
	check(s.rounds.size()==1 and s.stats.injury>0.,"one hit at %d m"%d)
	if not s.rounds.is_empty():
		var trace:Array=s.rounds[0]
		check(trace[0].distance_to(trace[1])>d-2. and absf(trace[1].y-1.32)<.01,"long tracer terminates at the torso")

func obstruction()->void:
	var wall:={"rect":Rect2(-2.,-34.,4.,2.),"h":3.,"type":"wall"}
	var s:=field([wall])
	var f:=s.add("marksman",Vector3.FORWARD*91.)
	s.step(120)
	check(s.rounds.is_empty() and f.warning=="","no warning through wall")
	s=field()
	f=s.add("marksman",Vector3.FORWARD*91.)
	s.step(100)
	check(f.locked and f.warning=="gun","aim locked before stepping away")
	var place:Vector3=f.aim
	s.player.pos.x+=1.2
	s.step(36)
	check(f.aim==place and s.stats.injury==.0 and s.rounds.size()==1,"step out of long sight line")
	wall.rect=Rect2(-2.,-1.25,4.,.65)
	wall.h=1.12
	s=field([wall])
	f=s.add("marksman",Vector3.FORWARD*89.)
	s.step(96)
	s.player.in_cover=true
	s.step(48)
	check(s.stats.injury==.0 and s.stats.absorbed==1,"take cover at lock")
	s=field()
	f=s.add("marksman",Vector3.FORWARD*91.)
	s.step(98)
	var other:=s.add("gunner",Vector3.FORWARD*34.)
	s.step(37)
	check(s.stats.injury==.0 and other.hp==other.max_hp,"friendly crosses locked lane")
	check(not s.rounds.is_empty() and s.rounds[0][1].z<other.pos.z,"trace stops before friendly")

func teammate()->void:
	var wall:={"rect":Rect2(-1.,-36.,2.,4.),"h":3.,"type":"wall"}
	var s:=field([wall])
	s.ally.down=false
	var f:=s.add("marksman",Vector3.FORWARD*86.)
	s.step(60)
	check(f.aim_ally and f.warning=="gun" and not AI.danger(s,f),"partner attack cannot trigger player dodge")
	s.step(80)
	check(s.ally.hp<s.ally.max_hp and s.hit_from==f.pos and s.stats.injury==.0,"partner under actual fire")
	s.ally.down=true
	s.player.pos=Vector3.LEFT*6.
	s.step(300)
	check(not f.aim_ally and s.stats.injury>0.,"downed partner ceases to draw fire")
	s=field()
	s.ally.down=false
	s.player.pos.x=-6.
	f=s.add("marksman",Vector3.FORWARD*86.)
	s.step(52)
	s.player.pos.x=-8.
	s.ally.pos.x=-5.
	s.step(8)
	check(not f.aim_ally and f.aim==s.player.pos,"no target switch during warning")
	var lip:={"rect":Rect2(3.,-1.23,2.,.65),"h":1.12,"type":"case"}
	s=field([wall,lip])
	s.ally.down=false
	s.ally.in_cover=true
	f=s.add("marksman",Vector3.FORWARD*86.)
	s.step(146)
	check(f.aim_ally and s.rounds.size()==1 and s.ally.hp==s.ally.max_hp and s.stats.absorbed==0,"partner's cover absorbs the shot")
	check(not s.rounds.is_empty() and s.rounds[0][1].y<1.13,"partner tracer ends on the lip")
	# Let both controllers run on the live engagement clock. The player
	# stays behind cover while the two riflemen exchange fire.
	wall.rect=Rect2(-.75,-14.,1.5,2.)
	s=field([wall])
	s.ally.down=false
	s.partner.command(s)
	f=s.add("marksman",Vector3.FORWARD*28.)
	for _i in 182:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.ally.hp<s.ally.max_hp and f.hp<f.max_hp and s.stats.support_damage>.0,"live return fire")
	check(s.stats.injury==.0 and s.stats.shot==0 and s.player.hp==s.player.max_hp,"live exchange doesn't borrow player state")

func machine()->void:
	var s:=field()
	var f:=s.add("gunner",Vector3.FORWARD*47.)
	s.step(239)
	check(f.fixed and f.pos==f.post and f.action=="reload","stationary machine gun with reload opening")
	check(s.rounds.size()==9 and s.stats.injury>0.,"nine-round sweep across long lane")
	s.player.pos=f.pos+Vector3.FORWARD*12.
	s.step(411)
	check(not f.fixed and f.hand=="pistol","outflanked operator leaves mount")
	check(s.space.clear(f.pos),"operator exits into playable area")

func maneuver()->void:
	var s:=field()
	var left:=s.add("sentry",Vector3(-3.,.0,-25.))
	var right:=s.add("sentry",Vector3(5.,.0,-25.))
	s.step(60)
	check(left.pos.x<left.post.x-1. and left.bound_time>.0,"rifleman moves around flank")
	check(right.pos==right.post and right.attacks==1 and right.volley>=1 and not s.rounds.is_empty(),"second rifle covers the movement")
	var wall:={"rect":Rect2(-5.,-24.,10.,3.),"h":3.,"type":"wall"}
	s=field([wall])
	s.equip("knife")
	var f:=s.add("marksman",Vector3.FORWARD*48.)
	var clear:=true
	for _i in 1300:
		s.step()
		clear=clear and s.space.clear(f.pos)
		if f.pos.distance_to(s.player.pos)<2.3:break
	check(clear and f.pos.distance_to(s.player.pos)<2.3,"knife-only approach around full cover")
	# A small obstacle masks the line at the original post. A slight move
	# on either shoulder is enough to acquire a shot from the same depth.
	var pillar:={"rect":Rect2(-.6,-58.,1.2,1.),"h":3.,"type":"wall"}
	s=field([pillar])
	f=s.add("marksman",Vector3.FORWARD*64.)
	s.step(360)
	check(s.stats.injury>.0 and f.pos.z< -60. and absf(f.pos.x)>1.,"reacquire a long lane laterally")

func team()->void:
	var s:=field()
	s.ally.down=false
	s.player.hp=500.
	var units:=[s.add("marksman",Vector3(-7.,.0,-88.)),s.add("sentry",Vector3(5.,.0,-25.)),
		s.add("sentry",Vector3(-4.,.0,-19.)),s.add("gunner",Vector3(8.,.0,-34.)),
		s.add("grenadier",Vector3(10.,.0,-12.))]
	var limit:=true
	for _i in 600:
		s.step()
		var active:=0
		var red:=0
		for f in units:
			if f.warning!="":active+=1
			if f.warning=="red":red+=1
		limit=limit and active<=2 and red<=1
	check(limit,"one red and at most two simultaneous tells")
	check(s.stats.injury>.0 and s.ally.hp<s.ally.max_hp,"both teammates under fire")
	check(units[0].pos==units[0].post and units[1].pos.distance_to(units[1].post)>5.,"flanker moves under overwatch")

func lanes()->void:
	for i in range(Routes.FIRST,Routes.LAST+1):
		var map:=Routes.plan(i)
		var s:=field([],1,map)
		var spots:Array=[]
		for group in map.groups:spots.append_array(group)
		var found:=false
		for idx in map.snipers:
			var spot:Vector3=spots[idx]
			var d:float=spot.distance_to(s.player.pos)
			if d<45. or d>120. or not s.space.can_shoot(spot,s.player.pos):continue
			var f:=s.add("marksman",spot)
			s.step(146)
			found=f.pos==spot and s.stats.injury>.0 and s.rounds.size()==1
			break
		check(found,"live opening sniper lane on %s"%map.name)

func _initialize()->void:
	for i in 3:sniper([45.,86.,118.][i],i)
	obstruction()
	teammate()
	machine()
	maneuver()
	team()
	lanes()
	print("Field opposition ",checks," checks, ",fail," failures")
	quit(int(fail>0))
