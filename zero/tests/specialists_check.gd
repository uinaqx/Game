## Headless checks of the projectile paths, occupied seats and live patrols.
## godot --headless --path game --script ../tests/specialists_check.gd -- full
extends SceneTree

const Sim=preload("res://combat/engagement.gd")
const Inner=preload("res://combat/infiltration.gd")
const Map=preload("res://world/layout.gd")
const AI=preload("res://combat/sim_ai.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Pilot=preload("pilot.gd")
var checks:=0
var errors:=0
var rounds:Array=[]
var blasts:Array=[]
var elapsed:=.0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	if errors<18:printerr("FAIL ",label)
	errors+=1

func event(name:String,a:Vector3,b:Vector3,color:Color)->void:
	if name=="shot" and color==AI.BULLET:rounds.append([a,b,elapsed])
	if name=="blast":blasts.append([a,b,elapsed])

func lane(kind:String,d:float=11.,blocks:Array=[])->Sim:
	rounds.clear();blasts.clear();elapsed=.0
	var s:=Sim.new()
	var layout:=Map.map(8)
	layout.blocks=blocks
	s.setup(8,1,{},layout)
	s.foes.clear();s._reinforcements.clear()
	s._join(kind,s.player.pos+Vector3.FORWARD*d,0,-1)
	s.total=1;s.target=0;s.alert_gap=.0
	s.foes[0].wait=.0
	s.fx.connect(event)
	return s

func steps(s:Sim,n:int,move:=Vector2.ZERO,held:Dictionary={})->void:
	for t in n:
		elapsed+=Sim.DT
		s.tick(Sim.DT,move,Vector3.INF,held)

func sniper()->void:
	var s:=lane("marksman",28.)
	var f:=s.foes[0]
	steps(s,24)
	check(f.warning=="gun" and f.anticipation>1.2,"scope aims without a coloured warning")
	for _i in 45:
		if f.locked:break
		steps(s,1)
	check(f.locked and f.warning_left>.40,"last sight picture locks early")
	var aim:Vector3=f.aim
	steps(s,35,Vector2.RIGHT)
	check(f.aim==aim and rounds.size()==1 and s.stats.injury==0.,"step out of a scoped lane")

func turret()->void:
	var s:=lane("gunner")
	var f:=s.foes[0]
	var seat:Vector3=f.pos
	steps(s,35)
	check(f.fixed and f.warning=="gun" and rounds.is_empty(),"mounted gun visibly winds up")
	steps(s,102)
	check(f.pos==seat and f.action=="reload" and f.recovery>.74,"stationary with reload opening")
	check(rounds.size()==9 and s.stats.injury>0.,"a real burst")
	if rounds.size()==9:
		var left:=.0
		var right:=.0
		for r in rounds:
			var ray:Vector3=r[0].direction_to(r[1])
			left=minf(left,ray.x);right=maxf(right,ray.x)
		check(left<-.12 and right>.12,"sweep crosses both shoulders")
		check(rounds[-1][2]-rounds[0][2]>.8,"burst has a physical duration")
	steps(s,64)
	check(rounds.size()==9,"no rounds during reload")
	s=lane("gunner")
	f=s.foes[0]
	s.player.pos=f.pos+Vector3.FORWARD*4.
	steps(s,190)
	check(f.attacks==0,"brace leaves rear approach free")
	s.player.pos=f.pos+Vector3.RIGHT*.21
	steps(s,1)
	check(f.pos==seat,"contact cannot push the mount")
	s=lane("gunner")
	f=s.foes[0]
	AI._telegraph(s,f,"shot",11.)
	steps(s,56)
	s.press("guard");steps(s,17,Vector2.ZERO,{"guard":true})
	check(s.stats.parries==1 and rounds.size()==1 and not f.sweep and f.stun>0.,"parry interrupts the entire burst")
	s.harm(f,300.,0.,"strike")
	check(f.hp==0. and s.kills==1,"the crew takes ordinary damage")

func explosives()->void:
	var s:=lane("grenadier")
	var f:=s.foes[0]
	steps(s,24)
	check(f.warning=="red" and f.pattern=="grenade" and f.locked and f.munitions.is_empty(),"visible windup before release")
	var mark:Vector3=f.aim
	steps(s,40,Vector2.RIGHT)
	check(f.munitions.size()==1 and f.aim==mark and f.munitions[0].pos.y>1.6,"throws a fixed ballistic arc")
	steps(s,66,Vector2.RIGHT)
	check(blasts.size()==1 and s.stats.injury==0. and f.ordnance_cd>2.,"isolated grenade is avoidable")
	s=lane("grenadier");f=s.foes[0]
	steps(s,60)
	s.total=2
	s.harm(f,500.,0.,"strike")
	steps(s,80)
	check(blasts.size()==1 and s.stats.injury>0. and f.munitions.is_empty(),"fired grenade outlives the thrower")
	s=lane("warden");f=s.foes[0]
	steps(s,50)
	check(f.pattern=="rocket" and f.munitions.size()==1,"rocket fired before impact")
	if not f.munitions.is_empty():
		var shell:Dictionary=f.munitions[0]
		check(shell.start.distance_to(AI.Special.muzzle(f))<.001 and shell.flight<.35,"tube origin and fast flight")
	steps(s,28)
	check(blasts.size()==1 and s.stats.injury>45.,"direct rocket is dangerous")
	s=lane("warden");f=s.foes[0]
	AI._telegraph(s,f,"grenade",11.)
	steps(s,91)
	check(f.volley==3 and f.munitions.size()==3,"three live grenades")
	steps(s,90)
	check(blasts.size()==3 and f.munitions.is_empty(),"all grenades reach the floor")
	if blasts.size()==3:
		check(blasts[1][0].distance_to(blasts[2][0])>4.,"a spread, not three stacked hits")
		check(blasts[2][2]-blasts[0][2]>.7,"separate fuses")
	var wall:={"rect":Rect2(-3.,-.2,6.,.4),"h":5.,"type":"wall"}
	s=lane("grenadier",11.,[wall]);f=s.foes[0]
	check(not AI._telegraph(s,f,"grenade",11.) and f.warning=="","a tall wall obstructs a throw")
	wall.h=1.16
	s=lane("grenadier",11.,[wall]);f=s.foes[0]
	check(AI._telegraph(s,f,"grenade",11.),"grenades clear low obstacles")
	steps(s,134)
	check(blasts.size()==1 and s.stats.injury>0.,"arc lands on far side of cover")
	s=lane("warden",11.,[wall]);f=s.foes[0]
	AI._telegraph(s,f,"rocket",11.)
	steps(s,90)
	check(blasts.size()==1 and blasts[0][0].z<0. and s.stats.injury==0.,"rocket and blast stop on cover")

func gallery(index:int)->void:
	var s:=Inner.new()
	s.setup(index,1,{},Map.map(index),23)
	var patrol:=s.foes.size()
	var total:=s.total
	s.mobilize()
	s._feed(1.)
	var f:Dictionary=s.foes.back()
	check(s.foes.size()==patrol+1 and f.fixed and f.pos==Plan.PERCHES[index],"occupied gallery %d"%index)
	check(s.foes.size()+s._reinforcements.size()==total,"one reserve slot per gun")
	# The underside is a real solid even though its footprint remains
	# clear for patrols below it. Both directions use the same cast.
	var below:Vector3=f.pos.slide(Vector3.UP)+Vector3.UP*1.34
	var head:Vector3=f.pos+Vector3.UP*1.63
	check(s.space.cast(below,head).zone=="cover" and s.space.cast(head,below).zone=="cover","walkway shields both sides %d"%index)
	if index==7:
		var near:=Vector3(5.97,1.36,-2.9)
		check(s.space.cast(head,near).material=="steel","overhead duct blocks diagonal fire")
	var place:=Vector3.INF
	for z in range(3,-38,-2):
		for x in range(-9,10,2):
			var point:=Vector3(x,.0,z)
			# Both shoulders must clear the opening. A centre ray can
			# graze a jamb even when the true rifle muzzle is blocked.
			var shoulder:=point.direction_to(f.pos).cross(Vector3.UP)*.36
			if not s.space.clear(point) or not s.space.can_shoot(f.pos,point):continue
			if not s.space.can_shoot(f.pos,point+shoulder) or not s.space.can_shoot(f.pos,point-shoulder):continue
			var d:float=f.pos.distance_to(point)
			if d<12. or d>24.:continue
			s.player.pos=point
			if AI.Special.visible(s,f) and AI.Special.can_bear(s,f):
				place=point
				break
		if place.is_finite():break
	check(place.is_finite(),"return fire lane %d"%index)
	if not place.is_finite():return
	s.foes=[f]
	s._reinforcements=["sentry"];s._reinforce_in=50.
	s.kills=0;s.total=2
	s._lock();s._sights()
	check(s.target==0 and s.aim_id==0,"elevated hit volume %d"%index)
	steps(s,99)
	var muzzle:=AI.Special.muzzle(f)
	var bore:=Vector3.FORWARD.rotated(Vector3.RIGHT,f.pitch).rotated(Vector3.UP,f.yaw)
	var aim:=place+Vector3.UP*1.32
	var mark:=Geometry3D.get_closest_point_to_segment(aim,muzzle,muzzle+bore*32.)
	check(f.pattern=="shot" and aim.distance_to(mark)<.02,"sight and bore agree %d"%index)
	steps(s,77)
	check(f.pos==f.perch and f.pitch<-.12 and s.stats.injury>0.,"scoped shot from the upper walk %d"%index)
	s._reinforcements.clear();s.total=1
	s.equip("knife")
	steps(s,11)
	check(f.get("descending",false) and f.pos.y>4.,"moves over upper rail %d"%index)
	steps(s,118)
	check(not f.fixed and not f.descending and f.pos.y==.0 and s.space.clear(f.pos),"safe landing %d"%index)

func closure(index:int)->void:
	var s:=Inner.new()
	s.setup(index,1,{},Map.map(index))
	var opening:=s.foes.size()
	s.player.pos=s.layout.exit
	s.mobilize()
	s._feed(2.)
	s.player.pos=s.layout.spawn
	s._feed(10.)
	check(s._reinforcements.is_empty() and opening==s.foes.size() and s.total==opening,"no late reserve %d"%index)
	for f in s.foes:s.harm(f,10000.,900.,"finisher")
	steps(s,70)
	check(s.won and s.kills==opening,"closed queue cannot block completion %d"%index)

func blade_run(index:int,level:int)->void:
	var p:=Pilot.new()
	p.style=Pilot.Style.KNIFE
	var s:=Inner.new()
	s.setup(index,level,{},Map.map(index),79)
	s.equip("knife")
	s.mobilize()
	var descent:=false
	for k in 30*80:
		p.step(s,1./30.)
		for f in s.foes:
			if f.get("descending",false):descent=true
		if s.won or s.lost:break
	check(descent and s.won and s.kills==s.total and s.stats.shot==0,"all-blade assault %d level %d"%[index,level])

func _initialize()->void:
	sniper()
	turret()
	explosives()
	for index in range(6,12):closure(index)
	for index in Plan.PERCHES:
		gallery(index)
		if "full" in OS.get_cmdline_user_args():
			for level in 3:blade_run(index,level)
	print("Specialists ",checks," checks, ",errors," failures")
	quit(int(errors>0))
