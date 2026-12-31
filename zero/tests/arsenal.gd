## godot --headless --path game --script ../tests/arsenal.gd
## Ordinary 60 Hz controls and posed targets, without patrol steering.
extends SceneTree

const Training=preload("res://combat/range_sim.gd")
const Sim=preload("res://combat/engagement.gd")
const Kit=preload("res://combat/arsenal.gd")
const Sight=preload("res://cast/op_sight.gd")
const EYE:=Vector3(.0,1.73,2.)
const DT:=1./60.
const MAP:={"bounds":Rect2(-16.,-165.,32.,176.),"spawn":Vector3.ZERO,"blocks":[]}

class Lane extends Sim:
	func _spawn()->void:
		_join("sentry",Vector3.FORWARD*5.,0,-1)
		foes[0].action="idle"
		foes[0].hp=5000.
		foes[0].max_hp=5000.
		total=1

	func _enemy_tick(_dt:float)->void:pass

var checks:=0
var failures:=0

func check(value:bool,reason:String)->void:
	checks+=1
	if value:return
	failures+=1
	printerr("FAIL ",reason)

func lane(gun:String,distance:float=5.,stage:int=6)->Lane:
	var sim:=Lane.new()
	sim.setup(stage,1,{},MAP,327)
	sim.foes[0].pos=Vector3.FORWARD*distance
	sim.equip(gun)
	return sim

func frames(s:Lane,n:int,held:Dictionary={},move:Vector2=Vector2.ZERO)->void:
	for i in n:s.tick(DT,move,Vector3.INF,held)

func fire(s:Lane,y:float=1.27)->Dictionary:
	s.set_aim_ray(EYE,s.foes[0].pos+Vector3.UP*y-EYE)
	s.press("attack")
	frames(s,1,{"aim":true})
	return s.last_shot

func slots()->void:
	var s:=lane("sniper",5.,0)
	for hand in Kit.WEAPONS:
		s.press(hand)
		frames(s,1)
		check(s.player.hand=="knife" and s.player.gun=="","locked slot "+hand)
	s.press("cycle");s.press("reverse");s.press("switch")
	s.collect_arms()
	frames(s,1)
	check(s.player.hand=="rifle" and s.stats.switch==0,"pickup clears locked requests")
	for direction in [1,-1]:
		var slot:=2
		for step in Kit.WEAPONS.size():
			slot=posmod(slot+direction,Kit.WEAPONS.size())
			s.press("cycle" if direction>0 else "reverse")
			frames(s,20)
			check(s.player.hand==Kit.WEAPONS[slot],"cycle "+str(slot))
	s.press("cycle");s.press("cycle")
	frames(s,1)
	check(s.player.hand=="shotgun","two detents in one frame")
	s.press("smg");s.reset_input()
	frames(s,20)
	check(s.player.hand=="shotgun","focus loss clears buffered swap")
	for gun in Kit.GUNS:
		s.equip(gun)
		var capacity:int=Kit.MAG_SIZE[gun]
		check(s.player.ammo==capacity and s.player.capacity==capacity,gun+" full magazine")
		s.player.ammo=2
		s.press("reload")
		frames(s,roundi(Kit.GUNS[gun].reload*28.))
		var progress:float=s.player.phase
		s.press("knife");frames(s,20)
		check(s.player.hand=="knife" and s.player.reload==0.,gun+" reload stowed")
		s.press("switch");frames(s,1)
		check(s.player.hand==gun and s.player.ammo==2 and is_equal_approx(s.player.reload_saved,progress),gun+" reload banked")
		frames(s,ceili(Kit.GUNS[gun].reload*34.))
		check(s.player.ammo==capacity and s.player.reload_saved==0. and s.player.reload==0.,gun+" restored magazine")
	check(s.stats.reload==6,"exactly one completion per reload")

func precision()->void:
	for distance in [2.,40.,100.,150.]:
		var s:=lane("sniper",distance)
		var r:=fire(s,1.64)
		check(r.zone=="head" and r.spread==0. and r.damage>200.,"precision at "+str(distance))
		check(s.aim_contact.is_equal_approx(r.point) and s.aim_id==r.target,"preview at "+str(distance))
		var muzzle:=Sight.muzzle("sniper",s.player.pitch).rotated(Vector3.UP,s.player.yaw)
		check(r.origin.distance_to(muzzle)<.002,"physical muzzle at "+str(distance))
	var s:=lane("rifle",150.)
	check(fire(s).zone=="miss","rifle range remains bounded")
	s=lane("sniper",150.)
	s.space._add_box("steel",Vector3(-1.,0.,-104.),Vector3(2.,3.,1.))
	check(fire(s).zone=="cover" and s.stats.shot_hits==0,"distant obstruction")
	s=lane("sniper",150.)
	frames(s,1,{"aim":true,"attack":true})
	check(s.last_shot.zone=="body" and s.last_shot.damage>100. and not s.last_shot.manual,"assisted long shot")
	s=lane("sniper")
	fire(s)
	s.press("sniper")
	frames(s,1)
	check(s._state=="shoot" and s.stats.switch==0,"repeat slot keeps bolt motion")
	s.press("pistol")
	frames(s,1,{"attack":true})
	check(s.last_shot.weapon=="pistol" and s.player.ammo==11,"bolt does not lock sidearm")
	s.press("sniper")
	frames(s,20)
	check(s.player.hand=="sniper" and s.player.ammo==4 and s._trigger_cd>.5,"reselect preserves bolt interval")
	frames(s,40,{"attack":true})
	check(s.stats.shot==2,"cannot swap through bolt")
	frames(s,1,{"attack":true})
	check(s.stats.shot==3 and s.player.ammo==3,"cycle ready at 63 ticks")

func scatter()->void:
	var s:=lane("shotgun",3.)
	var tracers:=[]
	var reports:=[]
	s.fx.connect(func(key,a,b,_tint):tracers.append([key,a,b]))
	s.shot.connect(func(r):reports.append(r))
	var r:=fire(s)
	check(reports.size()==1 and tracers.size()==2 and tracers[0][0]=="shot","one flash and legacy impact")
	check(r.pellets.size()==9 and s.stats.shot==1 and s.player.ammo==5,"one shell, nine pellets")
	check(s.stats.shot_hits==1 and s.stats.hits==1 and s.chain==1,"one accuracy and combo sample")
	var sum:=0.
	var tips:=[]
	for hit in r.pellets:
		sum+=hit.damage
		check(hit.origin==r.origin and hit.target==0 and hit.damage>0.,"shared muzzle with independent damage")
		check(hit.point not in tips,"distinct pellet path")
		tips.append(hit.point)
	check(sum>120. and is_equal_approx(sum,r.damage) and is_equal_approx(sum,s.stats.damage),"aggregate shell damage")
	var replay:=lane("shotgun",3.)
	check(fire(replay)==r,"repeatable shell spread")
	s=lane("shotgun",3.)
	s.foes[0].armor=4.
	r=fire(s)
	check(r.broken and r.armor and is_equal_approx(r.armor_damage,4.) and s.stats["break"]==1,"one plate break")
	s=lane("shotgun",3.)
	s.foes[0].hp=50.
	r=fire(s)
	check(r.killed and is_equal_approx(r.damage,50.) and s.stats.shot_kills==1,"damage capped on first lethal pellet")
	s=lane("shotgun",9.)
	s.space._add_box("steel",Vector3(.12,0.,-5.),Vector3(3.,3.,.1))
	r=fire(s)
	var blocked:=0
	for hit in r.pellets:
		if hit.zone=="cover":
			blocked+=1
			check(hit.damage==0. and hit.material=="steel","independent cover hit")
	check(blocked>0 and blocked<9 and r.target==0 and r.damage>0. and r.damage<sum,"partial cover")
	s=lane("shotgun",6.)
	s.space._add_box("steel",Vector3(-1.,0.,-.58),Vector3(2.,3.,.1))
	r=fire(s)
	for hit in r.pellets:
		check(hit.obstructed and hit.zone=="cover" and hit.damage==0.,"no pellet tunnels through barrel obstruction")
	check(s.stats.blocked==1 and s.stats.shot_hits==0,"one blocked shell")
	s=lane("shotgun",14.)
	var second:=s.foes[0].duplicate()
	second.uid=2;second.pos.x=-.57
	s.foes.append(second);s.total=2
	r=fire(s)
	check(s.foes[0].hp<5000. and second.hp<5000. and s.stats.shot_hits==1,"shell hits two actors")
	check(is_equal_approx(r.damage,10000.-s.foes[0].hp-second.hp),"two-actor damage total")
	s=lane("shotgun",23.)
	r=fire(s)
	var expected:=.0
	for hit in r.pellets:
		if hit.target<0:continue
		var zone:float={"head":1.62*1.5,"body":1.05,"arm":.73*1.05,"leg":.8*1.05}[hit.zone]
		var scale:=1.-.78*smoothstep(5.5,22.,hit.origin.distance_to(hit.point))
		expected+=13.5*1.09*scale*zone
	check(expected>.0 and is_equal_approx(r.damage,expected),"far pellets respect falloff and individual zones")

func handling()->void:
	var cadence:={}
	var speed:={}
	for gun in Kit.GUNS:
		var s:=lane(gun)
		frames(s,60,{"aim":true,"attack":true})
		cadence[gun]=s.stats.shot
		check(s.player.ammo==s.player.capacity-s.stats.shot,gun+" ammunition")
		check(s.last_shot.weapon==gun and s.last_shot.recoil>0.,gun+" shot report")
		s=lane(gun)
		frames(s,12,{"aim":true},Vector2.RIGHT)
		speed[gun]=s.player.vel.length()
		s=lane(gun)
		s.press("special");frames(s,48)
		check(s.stats.special==1 and s.stats.shot==4 and s.player.ammo==s.player.capacity,gun+" piercing special")
		s.player.focus=100.;s.press("ultimate");frames(s,88)
		check(s.stats.ultimate==1 and s.stats.shot==10 and s.player.ammo==s.player.capacity,gun+" finisher")
		s.press("heavy");frames(s,42)
		check(s.stats.heavy==1 and s._state=="",gun+" melee cancel")
	check(cadence=={"pistol":4,"rifle":7,"sniper":1,"shotgun":2,"smg":12,"lmg":9},"distinct cadence "+str(cadence))
	check(speed.smg>speed.rifle and speed.rifle>speed.lmg and speed.lmg>speed.sniper,"aimed movement")
	var far:=lane("smg",32.)
	var near:=lane("smg",6.)
	check(fire(near).damage>fire(far).damage*2.,"smg falloff")
	var supported:=lane("lmg")
	var moving:=lane("lmg")
	supported.player.braced=true
	check(fire(supported).recoil<fire(moving).recoil and supported.spread<moving.spread,"supported belt fire")
	for hand in ["sniper","shotgun","smg","lmg"]:
		var s:=lane(hand,6.)
		s.space._add_box("steel",Vector3(-.5,0.,-.61),Vector3(1.,2.,.1))
		var r:=fire(s)
		check(r.blocked and r.obstructed and r.damage==0.,hand+" barrel collision")
	print("One second held ",cadence)

func training()->void:
	var s:=Training.new()
	s.setup(12,1,{},Training.map())
	s.press("switch")
	for i in 20:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.player.hand=="sniper" and s.player.ammo==5,"first training switch")
	s.press("knife")
	s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.player.hand=="sniper","training rejects knife")
	s.press("shotgun")
	s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	s.press("special")
	var point:Vector3=s.foes[0].panel*Vector3.UP*1.25
	var eye:=Vector3(.54,1.68,5.95)
	s.set_aim_ray(eye,point-eye)
	s.press("attack")
	s.tick(DT,Vector2.ZERO,Vector3.INF,{"aim":true})
	var r:=s.last_shot
	check(r.weapon=="shotgun" and r.target==0 and r.plate and r.killed,"plate falls on shell")
	check(s.lap.shots==1 and s.lap.hits==1 and s.lap.points==5 and r.points==5,"one score per plate")
	var counted:=0
	var damage:=0.
	for hit in r.pellets:
		if hit.target==0:counted+=1
		damage+=hit.damage
	check(counted>1 and s.foes[0].chips.size()==counted,"one chip per actual contact")
	check(is_equal_approx(damage,r.damage) and is_equal_approx(damage,s.stats.damage),"plate damage sum")
	s.press("special");s.press("special")
	check(s.player.ammo==6 and s._trigger_cd==0. and s.lap.shots==0,"new run resets cycling gun")

func player_damage()->void:
	for gun:String in Kit.GUNS:
		for boss:bool in [false,true]:
			for head:bool in [false,true]:
				var s:=lane(gun,3.)
				s.foes[0].boss=boss
				s.player.suppressed=false
				var r:=fire(s,1.64 if head else 1.23)
				var contact:Dictionary=r.pellets[0] if gun=="shotgun" else r
				var zone:="head" if head else "body"
				var base:float=Kit.GUNS[gun].damage*1.09
				var multiplier:float=1.85 if boss else Kit.HEAD_DAMAGE[gun]
				var expected:=base*(multiplier*1.5 if head else 1.05)
				check(contact.zone==zone and is_equal_approx(contact.damage,expected),
					"%s boss=%s %s got %s %.3f expected %.3f"%[gun,boss,zone,contact.zone,contact.damage,expected])
	var masked:=lane("pistol",3.)
	masked.player.suppressed=true
	check(is_equal_approx(fire(masked,1.64).damage,41.*3.45*1.5),"suppressed pistol head damage floor")

func _initialize()->void:
	player_damage()
	slots()
	precision()
	scatter()
	handling()
	training()
	print("Arsenal ",checks," checks, ",failures," failures")
	quit(int(failures>0 or checks<156))
