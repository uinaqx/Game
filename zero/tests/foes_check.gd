## godot --headless --path game --script ../tests/foes_check.gd [-- full]
## Isolate one reaction at a time, then exercise groups on each survey.
extends SceneTree
const Sim=preload("res://combat/engagement.gd")
const Layout=preload("res://world/layout.gd")
const AI=preload("res://combat/sim_ai.gd")
const Plan=preload("res://combat/sim_plan.gd")
const DT:=1./60.
var checked:=0
var failures:=0
var rounds:=[]
var impacts:=0

func _check(ok:bool,reason:String)->void:
	checked+=1
	if ok:return
	failures+=1
	if failures<16:printerr("FAIL ",reason)

func _event(key:String,a:Vector3,b:Vector3,color:Color)->void:
	if key=="shot" and color==AI.BULLET:rounds.append([a,b])
	if key=="heavy" and color==AI.BULLET:impacts+=1

func _new(index:int,level:int=1,seed_no:int=572,empty:bool=false)->Sim:
	var sim:=Sim.new()
	var survey:=Layout.map(index)
	if empty:survey.blocks=[]
	sim.setup(index,level,{},survey,seed_no)
	sim.fx.connect(_event)
	return sim

func _one(index:int,hero:Vector3,enemy:Vector3,empty:bool=false)->Sim:
	var s:=_new(index,1,572,empty)
	s.foes.resize(1)
	s.target=0
	s.player.pos=hero
	var f:=s.foes[0]
	f.pos=enemy
	Sim.orient(f,hero-enemy,12.,1.)
	return s

func _advance(s:Sim,n:int,held:Dictionary={},move:Vector2=Vector2.ZERO)->void:
	for _i in n:s.tick(DT,move,Vector3.INF,held)

func _opening()->void:
	var s:=_new(0)
	var f:=s.foes[0]
	_advance(s,14)
	_check(f.action=="hesitate" and f.warning=="","recognition before fire")
	_advance(s,36)
	_check(rounds.size()==1 and s.stats.deliberate==1,"one deliberate miss")
	_check(s.player.hp==s.player.max_hp and f.pitch<-.1,"miss leaves the player intact")
	if rounds.size()==1:
		var tip:Vector3=rounds[0][1]
		_check(tip.y<.05 and tip.distance_to(s.player.pos)>1.7,"dust puff beside the player")

func _pressure()->void:
	var p:=Vector3(0.,0.,4.)
	var q:=Vector3(0.,0.,-3.6)
	var s:=_one(6,p,q,true)
	var f:=s.foes[0]
	f.wait=1.4
	var eye:=p+Vector3.UP*1.46
	s.set_aim_ray(eye,q+Vector3(.94,1.46,0.)-eye)
	_advance(s,2,{"aim":true})
	_check(f.pressure==0.,"looking at a guard alone cannot trigger a dodge")
	_advance(s,1,{"aim":true,"attack":true})
	_check(s.stats.hits==0 and f.pressure>.22 and f.sidestep==0.,"near miss with a reaction delay")
	_advance(s,12)
	_check(f.sidestep>0. and f.vel.length()>3.,"evade a passing shot")
	_advance(s,60)
	_check(f.pressure==0. and f.sidestep==0.,"one shot cannot hold a guard down")
	# The berth to starboard is now open water. Use the portside
	# container, with clear floor on both ends of the sightline.
	s=_one(6,Vector3(-6.71,0.,-4.2),Vector3(-6.71,0.,-11.39))
	f=s.foes[0]
	_advance(s,1,{"aim":true,"attack":true})
	_check(s.stats.blocked==1 and f.pressure==0.,"wall stops a round before it reaches the guard")
	for _tick in 300:
		_advance(s,1)
		if f.warning!="":break
	_check(f.warning!="" and s.space.can_shoot(f.pos,s.player.pos),"regain sight before reserving a warning")
	s=_one(6,Vector3(-6.71,0.,-13.75),Vector3(-6.71,0.,-11.75))
	f=s.foes[0]
	AI._telegraph(s,f,"shot",2.)
	var last:Vector3=f.aim
	s.player.pos=Vector3(-6.71,0.,-4.2)
	_advance(s,2)
	_check(f.locked and f.aim==last,"a lost sight line cannot track through a wall")
	_advance(s,55)
	_check(s.stats.injury==0.,"a target behind a solid stays safe")

func _cover()->void:
	var s:=_one(6,Vector3(-4.,0.,4.5),Vector3(-4.,0.,-1.45))
	var f:=s.foes[0]
	f.wait=.82
	_advance(s,1,{"attack":true,"aim":true})
	_check(f.hp<f.max_hp and f.action=="hurt","a body hit is visible")
	_advance(s,19)
	_check(f.in_cover and f.action=="cover" and f.phase>.92,"take a knee below a low barrier")
	var hp:float=f.hp
	_advance(s,1,{"attack":true,"aim":true})
	_check(f.hp==hp and s.stats.blocked>0,"the low barrier takes the round")
	var rose:=false
	for _tick in 90:
		_advance(s,1)
		if f.action=="cover" and not f.in_cover and f.phase>0. and f.phase<.6:rose=true
		if f.warning!="":break
	_check(rose and f.pattern=="shot" and not f.in_cover,"expose shoulders before returning fire")
	s=_one(6,Vector3(-4.,0.,4.5),Vector3(-1.8,0.,-2.))
	f=s.foes[0]
	f.wait=1.3
	_advance(s,1,{"attack":true,"aim":true})
	var reserved:=false
	for _tick in 90:
		_advance(s,1)
		if f.seek_time>0. and f.shelter.is_finite():reserved=true
		if f.in_cover:break
	_check(reserved and f.in_cover and f.pos.x< -2.35,"run behind real cover")
	s.player.pos=Vector3(-7.,0.,-2.)
	_advance(s,1)
	_check(not f.in_cover,"a side angle removes cover immediately")

func _group()->void:
	var s:=_new(6,1,52,true)
	s.foes.resize(2)
	var rear:=s.foes[0]
	var partner:=s.foes[1]
	rear.pos=Vector3(0.,0.,-6.)
	rear.wait=0.
	partner.pos=Vector3.ZERO
	partner.stun=2.
	s.alert_gap=0.
	_advance(s,14)
	_check(rear.warning=="" and absf(rear.pos.x)>.4,"step out from behind a partner")
	_advance(s,26)
	_check(rear.pattern=="shot" and absf(rear.pos.x)>.95,"fire only from a clear lane")

func _specialists()->void:
	var s:=_one(8,Vector3(0.,0.,4.),Vector3(0.,0.,-3.6),true)
	var f:=s.foes[0]
	for _tick in 125:
		_advance(s,1)
		if f.warning!="" and f.warning_left<.15:break
	_check(f.pattern=="charge" and f.warning=="red" and f.locked,"a shield warns before a rush")
	s.press("dodge")
	var rushed:=false
	var end:=false
	for _tick in 90:
		_advance(s,1,{},Vector2.RIGHT)
		if f.action=="charge" and f.stride.length()>4.:rushed=true
		if rushed and f.rush_left<=0.:
			end=true
			break
	_check(rushed and end and f.action=="guard" and impacts==0,"plant after a missed rush without a second smash")
	_check(s.stats.evades==1 and s.stats.injury==0.,"red dodge remains valid")
	# Force a collision with a stationary partner halfway along the locked
	# lane. The player's centre stays 16 cm outside the indicated edge.
	s=_new(8,1,574,true)
	s.foes.resize(2)
	f=s.foes[0]
	f.pos=Vector3(0.,0.,-8.)
	s.player.pos=Vector3.ZERO
	s.foes[1].pos=Vector3(-2.,0.,-4.)
	s.foes[1].stun=5.
	AI._telegraph(s,f,"charge",8.)
	_advance(s,63)
	s.player.pos.x=f.radius+.16
	s.foes[1].pos.x=-.4
	_advance(s,53)
	_check(s.stats.injury==0.,"a collision cannot move the damage lane")
	s=_one(8,Vector3.ZERO,Vector3(0.,0.,-2.4),true)
	f=s.foes[0]
	AI._telegraph(s,f,"slam",2.4)
	_advance(s,10,{"run":true},Vector2.DOWN)
	_check(f.aim.distance_to(f.pos)<=1.501,"wide strike stays within reach")
	_advance(s,55,{"run":true},Vector2.DOWN)
	_check(Plan.style(f,1.4)=="slash" and f.slam_cd>0.,"wide strikes are spaced")
	for i in [5,10]:
		s=_new(i)
		s.foes.clear()
		s._reinforcements.clear()
		s._join("chief" if i==5 else "warden",s.layout.spots[0],0,-1)
		f=s.foes[0]
		f.hp=.54*f.max_hp
		f.armor=0.
		_advance(s,1)
		_check(f.aggressive,"named second phase")
		if i==5:_check(f.hand=="knife" and Plan.style(f,1.45)=="slash","chief switches to close cuts")
		else:_check(f.armor>0. and Plan.style(f,1.45)=="slam","warden raises a new plate")

func _squads()->void:
	var full:bool="full" in OS.get_cmdline_user_args()
	for seed_no in ([71,572,8192] if full else [71]):
		for index in (range(12) if full else [0,7,8,10]):
			for level in ([0,1,2] if full else [1]):
				var s:=_new(index,level,seed_no)
				s.player.hp=900.
				for _tick in 360:
					_advance(s,2)
					var active:=0
					var red:=0
					for f in s.foes:
						_check(s.space.clear(f.pos) and f.vel.is_finite(),"valid floor and speed")
						if f.warning!="":
							active+=1
							red+=int(f.warning=="red")
					_check(active<=(1 if index==0 else level+1) and red<=1,"overlap budget")
				_check(s.stats.injury>0.,"an idle player is still vulnerable")
	for i in range(6,12):
		var s:=_new(i,1,572)
		s.foes.resize(1)
		s.target=0
		var f:=s.foes[0]
		f.kind="marksman";f.hand="rifle";f.role="guard";f.speed=3.53
		var barrier:Rect2=s.space.low[0]
		var x:=barrier.get_center().x
		s.player.pos=Vector3(x,0.,barrier.end.y+.57)
		f.pos=Vector3(x,0.,barrier.position.y-2.4)
		f.armor=0.;f.max_armor=0.
		Sim.orient(f,s.player.pos-f.pos,12.,1.)
		_check(s.space.clear(f.pos),"valid starting spot")
		for _tick in 270:
			_advance(s,2,{"guard":true})
			if s.stats.injury>0.:break
		_check(s.stats.injury>0.,"find an angle around low cover on deck %d"%i)

func _initialize()->void:
	_opening()
	_pressure()
	_cover()
	_group()
	_specialists()
	_squads()
	print("Opponent behavior ",checked," checks, ",failures," failures")
	quit(int(failures>0))
