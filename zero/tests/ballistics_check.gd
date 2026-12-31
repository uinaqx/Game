## godot --headless --path game --script ../tests/ballistics_check.gd [-- full]
## The target range pauses only the AI. Shots use ordinary input, the real
## weapon clocks and camera projection, and fully sampled operator poses.
extends SceneTree
const Sim=preload("res://combat/engagement.gd")
const Layout=preload("res://world/layout.gd")
const Rig=preload("res://cast/operator.gd")
const Targets=preload("res://combat/sim_targets.gd")
const Space=preload("res://combat/sim_space.gd")
const Pilot=preload("../tests/pilot.gd")
const EYE:=Vector3(.73,2.01,2.8)
const HIGH:={"rect":Rect2(-.55,-.95,.90,.50),"h":2.13,"type":"panel"}
const LOW:={"rect":Rect2(-1.75,-6.93,3.5,.85),"h":1.17,"type":"case"}
const CHEST:=Vector3(0,1.27,-8.)
const HEAD:=Vector3(0,1.62,-7.84)
const DT:=1./60.

class Lane extends Sim:
	func _enemy_tick(_dt:float)->void:
		pass

## The normal campaign pilot supplies movement, weapon selection and edges.
## Only replace the pointer input, using a shoulder view and approximate
## heights. This exercise plays with live enemies and no pose access.
class Pointer extends Sim:
	var high:=false
	func tick(delta:float,move:Vector2,aim:Vector3,held:Dictionary)->void:
		if _live(target) and player.hand!="knife":
			var f:=foes[target]
			var front:Vector3=(f.pos-player.pos).normalized()
			var side:=front.cross(Vector3.UP)
			var eye:Vector3=player.pos+Vector3.UP*1.92+side*.66-front*2.65
			var shoulder:Vector3=player.pos+Vector3.UP*1.43
			var obstacle:=space.cast(shoulder,eye)
			if obstacle.zone!="miss":eye=obstacle.point.lerp(shoulder,.08)
			var desired:Vector3=f.pos
			var low:bool=f.action in ["charge","guard","slash","heavy","cover"]
			if high:desired.y=1.30 if low else 1.58
			else:desired.y=1.02 if low else 1.25
			if f.action=="cover":desired.y=lerpf(1.26,.775,f.phase)
			else:desired+=f.vel/70.
			# If the rifle, but not the centre of the actor, is caught on a
			# corner, take a step to clear it. Only ordinary input changes.
			if aim_blocked and move.length()<.05 and f.pos.distance_to(player.pos)>2.:
				var step:Vector3=space.corner(player.pos,f.pos)-player.pos
				var away:=step.normalized()-side*.55
				if not space.can_run(player.pos,player.pos+away*.25):away=step.normalized()
				move=Vector2(away.x,away.z).limit_length()
			set_aim_ray(eye,desired-eye)
		else:set_aim_ray()
		super.tick(delta,move,aim,held)

var camera:=Camera3D.new()
var target_rig:=Rig.new()
var shooter:=Rig.new()
var checks:=0
var failed:=0
var full:=false
var samples:=0
var fired:=0
var muzzle_error:=0.
var landing_error:=0.
var hits:Dictionary={}

func _initialize()->void:
	run.call_deferred()

func ok(condition:bool,label:String)->void:
	checks+=1
	if condition:return
	failed+=1
	if failed<24:printerr("FAIL ",label)

func lane(blocks:Array=[],gun:String="rifle",mods:Dictionary={})->Lane:
	var scene:=Layout.map(6)
	scene.erase("deck")
	scene.blocks=blocks
	var s:=Lane.new()
	s.setup(6,1,mods,scene,307)
	s.player.pos=Vector3.ZERO
	if gun=="pistol":
		s.equip(gun)
	s.foes.resize(1)
	var f:=s.foes[0]
	f.pos=Vector3(0.,0.,-8.)
	f.yaw=PI;f.hp=20000.;f.max_hp=f.hp
	f.kind="sentry";f.role="guard";f.action="idle"
	f.armor=0.;f.max_armor=0.;f.resist=0.
	s.target=0
	return s

func step(s:Lane,n:int,held:Dictionary={},move:Vector2=Vector2.ZERO)->void:
	for _i in n:s.tick(DT,move,Vector3.INF,held)

func point_at(s:Lane,point:Vector3,eye:Vector3=EYE)->void:
	# Aim with an off-centre pointer. The production stage also feeds the two
	# world-space vectors obtained from the final, collision-adjusted camera.
	camera.look_at_from_position(eye,CHEST,Vector3.UP)
	var pixel:=camera.unproject_position(point)
	s.set_aim_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))

func fire(s:Lane,point:Vector3,eye:Vector3=EYE,ads:bool=true)->Dictionary:
	point_at(s,point,eye)
	var log:=[]
	s.fx.connect(func(key,a,b,_tint):log.append([key,a,b]))
	s.shot.connect(func(row):log.append(["report",row]))
	s.press("attack")
	step(s,1,{"aim":ads})
	fired+=1
	var r:=s.last_shot
	ok(s.manual_aim and not r.is_empty() and r.manual,"fresh manual shot")
	ok(log[0][0]=="shot" and log[0][1]==r.origin and log[0][2]==r.point,"one coherent tracer")
	ok(log[-1][0]=="report" and log[-1][1]==r,"report follows contacts")
	ok(s.shot_age==0. and s.player.phase==0.,"slide restarts on firing tick")
	if r.zone!="miss":
		ok(log[1][0] in ["metal","hit"] and log[1][1]==r.point and log[1][2]==r.origin,"surface at tracer tip")
		ok(r.normal.is_normalized(),"normalized impact")
	if r.spread==0.:
		ok(s.aim_id==r.target and s.aim_zone==r.zone and s.aim_contact.is_equal_approx(r.point),"settled preview matches shot")
	hits[r.zone]=int(hits.get(r.zone,0))+1
	return r

func geometry()->void:
	var s:=lane([LOW])
	var space:=s.space
	var seen:=space.cast(Vector3(0.,1.6,0.),HEAD)
	ok(seen.zone=="miss" and seen.point==HEAD,"low obstacle has finite height")
	seen=space.cast(Vector3(0.,2.,-6.5),Vector3(0.,0.,-6.5))
	ok(seen.zone=="cover" and seen.normal==Vector3.UP and is_equal_approx(seen.point.y,1.17),"cover top")
	seen=space.cast(Vector3(0.,.8,0.),Vector3(0.,.8,-8.))
	ok(seen.zone=="cover" and seen.normal==Vector3.BACK and is_equal_approx(seen.point.z,-6.08),"cover front")
	seen=space.cast(Vector3(0.,1.,0.),Vector3(1.,-1.,1.))
	ok(seen.zone=="floor" and seen.point.is_equal_approx(Vector3(.5,0,.5)),"floor intercept")
	for i in 12:
		var map:=Layout.map(i)
		space=Space.new(map)
		for block in map.blocks:
			var center:Vector2=block.rect.get_center()
			var start:=Vector3(center.x,block.h+.2,center.y)
			var face:=space.cast(start,start-Vector3.UP*2.)
			if block.type=="pit":
				ok(face.zone=="miss","open well "+str(i))
			elif block.type in ["berth","spill","lock"] and is_finite(map.get("water_level",-INF)):
				ok(face.zone=="miss" or (face.zone=="floor" and face.material=="water" and is_equal_approx(face.point.y,map.water_level)),"berth ray "+str(i))
				var deep:=space.cast(start,start-Vector3.UP*10.)
				ok(deep.zone=="floor" and deep.material=="water" and is_equal_approx(deep.point.y,map.water_level),"deep water "+str(i))
			else:
				ok(face.material==block.type and face.normal==Vector3.UP and absf(face.point.y-block.h)<.001,"survey "+str(i)+" "+block.type)
	var c:=Targets.capsule(Vector3(0.,2.,0.),Vector3.DOWN,Vector3.ZERO,Vector3.UP,.2)
	ok(absf(c-.8)<.0001,"parallel cap")
	ok(Targets.capsule(Vector3.UP*.5,Vector3.RIGHT,Vector3.ZERO,Vector3.UP,.2)==0.,"inside volume")
	ok(Targets.capsule(Vector3(1.,1.,0.),Vector3.RIGHT,Vector3.ZERO,Vector3.UP,.2)==INF,"facing away")

func obstruction()->void:
	var s:=lane([HIGH])
	var r:=fire(s,HEAD)
	ok(r.zone=="cover" and r.material=="panel" and r.obstructed and r.blocked and s.aim_blocked,"barrel between shooter and corner")
	ok(r.origin.z>r.point.z and absf(r.point.z+.45)<.001 and s.stats.hits==0,"contact on near side")
	s=lane([HIGH]);s.player.pos.x=.91
	r=fire(s,HEAD)
	ok(r.zone=="head" and not r.blocked,"sidestep clears muzzle")
	s=lane([LOW])
	r=fire(s,Vector3(.14,.32,-8.))
	ok(r.zone=="cover" and r.material=="case" and not r.obstructed,"low shot strikes case")
	s=lane([LOW])
	r=fire(s,HEAD)
	ok(r.zone=="head","standing above cover")
	s=lane([LOW])
	var f:=s.foes[0]
	f.action="cover";f.phase=1.;f.amount=0.;f.in_cover=true
	r=fire(s,f.pos+Vector3.UP*.76)
	ok(r.zone=="cover" and f.hp==f.max_hp,"crouched target is protected")
	s=lane()
	r=fire(s,Vector3(1.3,1.71,-8.))
	ok(r.zone=="miss" and r.material=="air" and r.damage==0. and s.stats.shot_hits==0 and s.player.ammo==s.player.capacity-1,"true manual miss")
	s=lane()
	r=fire(s,Vector3(-1.,0.,-4.6))
	ok(r.zone=="floor" and r.normal==Vector3.UP and r.point.distance_to(Vector3(-1.,0.,-4.6))<.001,"precise floor kick")
	s=lane()
	var near:Dictionary=s.foes[0].duplicate()
	near.uid=2;near.pos=Vector3(.26,0.,-4.)
	s.foes.append(near)
	r=fire(s,CHEST)
	ok(r.target==1 and r.uid==2 and s.foes[0].hp==s.foes[0].max_hp,"nearest actor blocks locked foe")
	s=lane()
	s.foes.clear();s.target=-1
	r=fire(s,HEAD)
	ok(r.zone=="miss" and r.target==-1 and s.player.ammo==s.player.capacity-1,"no live lock needed")

func body()->void:
	var s:=lane()
	var r:=fire(s,CHEST)
	ok(r.zone=="body" and is_equal_approx(r.damage,18.*1.09*1.05) and not r.armor,"rifle chest")
	s=lane()
	r=fire(s,HEAD)
	ok(r.zone=="head" and is_equal_approx(r.damage,18.*1.09*3.05*1.5) and r.staggered and s.foes[0].stun>.28,"head hit reaction")
	s=lane([],"pistol")
	s.foes[0].hp=90.
	r=fire(s,HEAD)
	ok(r.killed and r.damage==90. and s.kills==1 and s.foes[0].action=="death" and s.stats.shot_kills==1,"one decisive pistol headshot")
	s=lane()
	s.foes[0].armor=50.
	r=fire(s,CHEST)
	ok(r.zone=="body" and r.material=="armor" and r.armor and r.damage<3. and is_equal_approx(r.armor_damage,6.8),"intact vest")
	s=lane()
	s.foes[0].armor=50.
	r=fire(s,HEAD)
	ok(r.zone=="head" and not r.armor and s.foes[0].armor==50.,"head is outside vest")
	s=lane()
	s.foes[0].armor=50.;s.foes[0].yaw=0.
	r=fire(s,CHEST)
	ok(not r.armor and r.damage>18.,"rear bypass")
	s=lane()
	s.foes[0].armor=50.
	r=fire(s,Vector3(.145,.27,-8.))
	ok(r.zone=="leg" and r.damage<17. and r.staggered and not r.armor,"leg hit bypass and stagger")
	s=lane()
	s.foes[0].warning="red"
	r=fire(s,Vector3(.145,.27,-8.))
	ok(r.zone=="leg" and not r.staggered and s.foes[0].warning=="red","red attack resists ordinary interrupt")
	s=lane()
	var shield:=s.foes[0]
	shield.role="heavy";shield.kind="shield";shield.hand="pistol";shield.armor=90.
	r=fire(s,CHEST)
	ok(r.zone=="shield" and r.armor and r.damage<1. and r.point.z> -7.6,"raised shield absorbs round")
	s=lane()
	shield=s.foes[0]
	shield.role="heavy";shield.kind="shield";shield.hand="pistol";shield.armor=5.
	r=fire(s,CHEST)
	ok(r.broken and r.staggered and shield.armor==0. and s.stats["break"]==1,"one shield break")
	step(s,25)
	s.press("attack");step(s,1,{"aim":true})
	ok(not s.last_shot.armor and not s.last_shot.broken and s.stats["break"]==1,"broken shield stays gone")
	s=lane()
	shield=s.foes[0]
	shield.role="heavy";shield.kind="shield";shield.hand="pistol";shield.armor=90.;shield.action="aim"
	r=fire(s,CHEST)
	ok(r.zone=="body" and not r.armor,"exposed when firing around shield")
	s=lane()
	shield=s.foes[0]
	shield.role="heavy";shield.kind="shield";shield.hand="pistol";shield.armor=90.
	r=fire(s,Vector3(.015,1.626,-7.85),Vector3(.03,1.65,2.8))
	ok(r.zone=="head" and not r.armor,"precision through shield port")

func square_helmets()->void:
	# Trace a small patch in each corner and just outside the planes of a
	# rotated helmet. This catches an old capsule or a world-aligned box.
	var targets:=Targets.new()
	var shape:=Targets.Shape.new()
	shape.joints.resize(20)
	shape.joints.fill(Vector3(28.,0.,0.))
	for yaw in [-2.46,-.57,.0,1.72,3.14]:
		for pitch in [-.51,.0,.48]:
			shape.head=Transform3D(Basis.from_euler(Vector3(pitch,yaw,.13)),Vector3(.42,1.617,-1.84))
			var dir:Vector3=-shape.head.basis.z
			for x in [-.193,-.153,.0,.153,.193]:
				for y in [-.012,.109,.247,.302]:
					targets._depth=3.
					targets._zone=""
					var origin:=shape.head*Vector3(x,y,.64)
					targets._intersect(origin,dir,shape)
					var hit:bool=absf(x)<.18 and y<.29
					ok((targets._zone=="head")==hit,"rotated helmet corner")
					if hit:
						ok(absf(targets._depth-.48)<.0001,"helmet depth")
						ok(targets._normal.dot(-dir)>.999,"helmet normal")

func poses()->void:
	target_rig.setup("guard",0)
	target_rig.weapon("rifle")
	shooter.setup("hero",0)
	for action in ["idle","aim","run","strafe_l","cover","guard","hurt"]:
		for phase in [.14,.47,.81]:
			var s:=lane()
			var f:=s.foes[0]
			f.action=action;f.phase=phase;f.amount=1.;f.walk=phase
			if action=="run":f.stride=Vector2(0.,-5.45)
			if action=="strafe_l":f.stride=Vector2(-2.2,0.)
			target_rig.position=f.pos
			target_rig.rotation.y=f.yaw
			target_rig.weapon("rifle")
			target_rig.locomotion(f.stride,f.walk)
			target_rig.pose(action,phase,f.amount,f.pitch)
			var eyes:=target_rig.point("eyes")
			var r:=fire(s,eyes)
			ok(r.zone=="head","rig head "+action+" "+str(phase)+" saw "+str(r.zone))
			if action=="idle":
				s=lane()
				var elbow:=target_rig.point("elbow_r")
				r=fire(s,elbow)
				ok(r.zone=="arm" and is_equal_approx(r.damage,18.*1.09*.73*1.05),"right arm at animated elbow")
	for hand in ["rifle","pistol"]:
		shooter.weapon(hand)
		for x in [-3.4,-.5,.5,3.4]:
			for height in [.22,1.4,3.9]:
				var s:=lane([],hand)
				var focus:=Vector3(x,height,-7.)
				var wall:={"rect":Rect2(-5.,-8.,10.,1.),"h":5.,"type":"panel"}
				s.space=Space.new({"bounds":s.layout.bounds,"blocks":[wall]})
				var r:=fire(s,focus)
				shooter.position=s.player.pos
				shooter.rotation.y=s.player.yaw
				shooter.pose("shoot",s.player.phase,1.,s.player.pitch)
				var delta:=shooter.point("muzzle").distance_to(r.origin)
				muzzle_error=maxf(muzzle_error,delta)
				landing_error=maxf(landing_error,r.point.distance_to(focus))
				ok(delta<.08,"gun axis "+str(delta))
				ok(r.point.distance_to(focus)<.002,"reticle projection")
				samples+=1
		var burst:=lane([],hand)
		point_at(burst,CHEST)
		step(burst,28 if hand=="rifle" else 33,{"attack":true})
		shooter.rotation.y=burst.player.yaw
		shooter.pose("shoot",burst.player.phase,burst.player.amount,burst.player.pitch)
		ok(burst.last_shot.spread>.012 and burst.player.amount<.8,"hip fire is a looser stance")
		ok(shooter.point("muzzle").distance_to(burst.last_shot.origin)<.005,"burst spread starts at the physical muzzle")

func timing()->void:
	var s:=lane()
	point_at(s,CHEST)
	var events:=[]
	s.shot.connect(func(r):events.append(r))
	step(s,29,{"aim":true,"attack":true})
	ok(events.size()==4 and events[0].spread==0. and events[3].spread>.004,"repeated rifle shots open the group")
	ok(s.player.ammo==s.player.capacity-4 and s.bloom>.5,"four rounds and rising recoil")
	step(s,80,{"aim":true})
	ok(s.spread==0. and s.bloom==0.,"tap recovery")
	step(s,16,{"aim":true},Vector2.RIGHT)
	var moving:=s.spread
	step(s,16,{},Vector2.RIGHT)
	ok(moving>.002 and s.spread>moving*3.,"moving hip spread exceeds aimed movement")
	s=lane([],"pistol")
	step(s,46,{"attack":true})
	ok(s.stats.shot==3,"held pistol rhythm")
	s=lane([],"pistol")
	for _i in 4:
		s.press("attack");step(s,13)
	ok(s.stats.shot==4 and s.player.ammo==s.player.capacity-4,"paced trigger can outshoot a hold")
	s=lane()
	s.player.ammo=5
	s.press("reload");step(s,6)
	s.press("attack");step(s,1)
	ok(s.stats.shot==1 and s.player.ammo==4 and s.player.reload==0.,"early tactical reload cancel")
	step(s,12)
	s.press("reload");step(s,34)
	s.press("dodge");step(s,2)
	ok(s.player.action=="dodge" and s.player.reload==0. and s.player.reload_saved>.35,"ejection retained through dodge")
	step(s,22,{"attack":true})
	ok(s.stats.shot==1 and s.player.reload>0. and s.player.ammo==4,"no firing with detached magazine")
	step(s,56)
	ok(s.player.ammo==s.player.capacity and s.stats.reload==1,"one magazine seated")
	s=lane()
	s.player.ammo=3
	s.press("reload");step(s,81)
	s.incoming(s.foes[0],10.,true)
	step(s,2)
	ok(s.stats.reload==1 and s.player.ammo==s.player.capacity,"a hit on the last frame cannot discard a seated magazine")
	s=lane()
	s.incoming(s.foes[0],15.,false)
	ok(s.damage_age==0. and s.damage_from==s.foes[0].pos,"damage origin")
	step(s,15)
	ok(absf(s.damage_age-.25)<.001,"damage age")
	point_at(s,CHEST);s.press("attack");s.reset_input();step(s,1)
	ok(not s.manual_aim and s.last_shot.is_empty(),"focus loss clears aiming ray and edge")
	s=lane()
	point_at(s,HEAD);s.press("attack")
	s.tick(DT*.5,Vector2.ZERO,Vector3.INF,{"aim":true})
	s.set_aim_ray()
	s.tick(DT*.5,Vector2.ZERO,Vector3.INF,{})
	ok(s.last_shot.manual and s.last_shot.zone=="head" and s.last_shot.spread==0.,"sub-tick tap retains its sight line")
	s=lane([],"rifle",{"burst":1})
	point_at(s,Vector3(2.,2.,-7.))
	step(s,28,{"attack":true})
	s.set_aim_ray()
	step(s,7)
	ok(s.stats.shot==4 and s.stats.hits==0 and s.last_shot.manual,"legacy burst does not add a free shot")
	ok(not s.manual_aim,"assistance returns after the last pending round")

func replay()->void:
	var baseline:=[]
	for fps in [60,12,15,24,30,48,90,120,144]:
		var s:=lane()
		var log:=[]
		s.shot.connect(func(r):log.append([r.seq,r.zone,r.origin,r.point,r.damage,r.recoil]))
		for second in 8:
			point_at(s,CHEST if second%2 else HEAD)
			if second==3:s.press("reload")
			for _n in fps:
				var move:Vector2=[Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.ZERO][second%4]
				s.tick(1./fps,move,Vector3.INF,{"attack":true,"aim":second%3==0})
		var data:=[s.stats,s.player.ammo,s.player.pos,s.bloom,log]
		if baseline.is_empty():baseline=data
		else:ok(data==baseline,"manual replay drift at %d Hz"%fps)
	print("Manual cadence ",baseline[4].size()," reports, identical inputs at 12-144 Hz")

func stress()->void:
	var rng:=RandomNumberGenerator.new();rng.seed=16327
	var n:=40000 if full else 2000
	for i in n:
		var a:=Vector3(rng.randf_range(-.4,.4),rng.randf(),rng.randf_range(-.4,.4))
		var b:=a+Vector3(rng.randf()-.5,rng.randf()-.5,rng.randf()-.5)
		var r:=rng.randf_range(.045,.26)
		var start:=Vector3(rng.randf()-.5,rng.randf(),rng.randf_range(2.,24.))
		var end:=Vector3(rng.randf()-.5,rng.randf(),-1.)
		var dir:=(end-start).normalized()
		var distance:=Targets.capsule(start,dir,a,b,r)
		var nearest:=Geometry3D.get_closest_points_between_segments(start,end,a,b)
		var sep:=nearest[0].distance_to(nearest[1])
		if absf(sep-r)>.001:
			ok((distance<start.distance_to(end))==(sep<r),"capsule membership "+str(i))
		if distance<INF:
			var p:=start+dir*distance
			var surface:=Geometry3D.get_closest_point_to_segment(p,a,b)
			ok(absf(p.distance_to(surface)-r)<.0016,"capsule arrival "+str(i))
	var s:=lane()
	var count:=12000 if full else 600
	var before:=Time.get_ticks_usec()
	for i in count:
		var pt:=Vector3(.28*sin(.0213*i),1.05+.78*sin(.0161*i),-8.)
		s.set_aim_ray(EYE,pt-EYE)
		step(s,1,{"aim":true,"attack":true})
	ok(s.stats.shot>count/18 and s.stats.shot_hits>0 and s.stats.reload>0,"sustained input")
	print("Capsule comparisons ",n,", manual firing ",count," ticks, ",s.stats.shot," rounds, mean ",(Time.get_ticks_usec()-before)/count," us/tick")

func playthroughs()->void:
	for level in [1,2]:
		for high in [false,true]:
			var wins:=0
			var attempts:=0
			var contacts:=0
			var critical:=0
			for i in range(2,12):
				var s:=Pointer.new()
				s.setup(i,level,{},Layout.map(i),113+i*5)
				s.high=high
				var bot:=Pilot.new()
				bot.style=Pilot.Style.GUN
				for _frame in 2250:
					bot.step(s,1./30.)
					if s.won or s.lost:break
				ok(s.won and s.kills==s.total,"manual encounter %d level %d high %s"%[i,level,high])
				wins+=int(s.won)
				attempts+=s.stats.shot
				contacts+=s.stats.shot_hits
				critical+=s.stats.headshots
			ok(contacts>0 and contacts<attempts and (not high or critical>0),"live hits and misses")
			print("Manual encounters ",wins,"/10, level ",level,", high ",high,", ",contacts,"/",attempts," hits, ",critical," head")

func run()->void:
	full="full" in OS.get_cmdline_user_args()
	root.add_child(camera)
	root.add_child(target_rig)
	root.add_child(shooter)
	camera.current=true
	geometry()
	square_helmets()
	obstruction()
	body()
	poses()
	timing()
	replay()
	stress()
	if full:playthroughs()
	target_rig.free();shooter.free();camera.free()
	print("Aimed cases ",fired," ",hits," muzzle samples ",samples," max deviation ",muzzle_error," m, projection ",landing_error," m")
	print("Ballistics checks ",checks," failures ",failed)
	quit(1 if failed else 0)
