## godot --headless --path game --script ../tests/partner.gd
## Optional visual contact sheet: run with graphics and -- /path/to/file.png
extends SceneTree

const Partner=preload("res://front/partner.gd")
const Routes=preload("res://front/routes.gd")
const Engagement=preload("res://combat/engagement.gd")
const DT:=1./60.

class Operation extends Engagement:
	var ally:Dictionary={}
	var partner:=Partner.new()
	signal radio(name:String,line:String)
	func _spawn()->void:pass

class StubStage extends Node3D:
	var sim:Operation
	var tier:=0
	var camera:Camera3D
	var reduced:=false
	var sparks
	var tracer:=0
	var rig
	func bind_actor(uid:int,unit)->void:
		if uid==-17:rig=unit
	func fx(name_:String,_origin:Vector3,_end:Vector3,_color:Color)->void:
		if name_=="shot":tracer+=1

var failures:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(pass_:bool,why:String)->void:
	checks+=1
	if pass_:return
	if failures<12:printerr("FAILED ",why)
	failures+=1

func field(plan:Dictionary={})->Operation:
	if plan.is_empty():
		plan={"spawn":Vector3.ZERO,"bounds":Rect2(-20,-105,40,116),"blocks":[]}
	var s:=Operation.new()
	s.setup(11,1,{},plan)
	s.partner.setup(s)
	return s

func step(s:Operation,n:int)->void:
	for i in n:s.partner.tick(s,DT)

func controls()->void:
	var s:=field()
	var at:Vector3=s.ally.pos
	check(s.partner.is_up() and s.partner.order_text()=="跟随","setup")
	s.partner.command(s)
	s.player.pos.z=-9.
	step(s,120)
	check(s.ally.pos==at and s.partner.order_text()=="坚守","hold")
	s.partner.command(s)
	step(s,145)
	check(s.ally.pos.distance_to(s.player.pos)<4.1,"follow")
	s.aiming=true
	s.aim_contact=Vector3(8.,0.,-20.)
	s.aim_zone="floor"
	s.partner.command(s)
	check(s.partner.order_text()=="前出","point command")
	step(s,220)
	check(s.ally.pos.distance_to(s.aim_contact)<.2 and s.partner.order_text()=="坚守","advance")
	s.partner.receive(s,21.,Vector3.FORWARD)
	check(s.ally.hp<s.ally.max_hp and s.partner.is_up(s),"fire received")
	step(s,25)
	s.partner.receive(s,200.,Vector3.FORWARD)
	check(s.ally.down and not s.partner.assist(s),"down at distance")
	s.player.pos=s.ally.pos+Vector3.RIGHT*1.4
	check(s.partner.prompt(s)!="" and s.partner.assist(s) and s.stats.support_revives==1,"help up")
	step(s,61)
	check(s.partner.is_up(s) and s.ally.hp>.7*s.ally.max_hp and not s.partner.assist(s),"revival")
	s.partner.setup(s)
	check(s.partner.order_text()=="跟随" and s.ally.mark<0 and s.ally.hp==s.ally.max_hp,"retry")

func movement()->void:
	var s:=field()
	s.ally.pos=Vector3(-3.,.0,.0)
	s.aim_contact=Vector3(7.,.0,.0)
	s.aim_zone="floor"
	s.aiming=true
	s.partner.command(s)
	var nearest:=INF
	for i in 188:
		step(s,1)
		nearest=minf(nearest,s.ally.pos.distance_to(s.player.pos))
	check(nearest>.73 and s.ally.pos.distance_to(s.aim_contact)<.22,"advance across hero")
	check(s.player.pos==Vector3.ZERO,"no displacement of hero")
	s=field({"spawn":Vector3.ZERO,"bounds":Rect2(-20,-100,40,112),
		"blocks":[{"rect":Rect2(-5,-11,8,2),"h":2.2,"type":"wall"}]})
	var last:Vector3=s.ally.pos
	var walkable:=true
	for i in 275:
		s.player.vel=Vector3.RIGHT*5. if i<60 else Vector3.FORWARD*5.
		s.player.pos+=s.player.vel*DT
		step(s,1)
		if not s.space.clear(s.ally.pos) or s.ally.pos.distance_to(last)>.126:walkable=false
		last=s.ally.pos
	s.player.vel=Vector3.ZERO
	step(s,120)
	check(walkable and s.ally.pos.distance_to(s.player.pos)<4.2,"follow around obstacle")

func combat()->void:
	var s:=field()
	s._join("sentry",Vector3(.0,.0,-16.),0,-1)
	s.total=1
	var foe:=s.foes[0]
	step(s,120)
	check(s.stats.support_damage==.0 and s.ally.ammo==24,"wait for opening shot")
	foe.attacks=1
	foe.pressure=.0
	step(s,1450)
	check(is_equal_approx(s.stats.support_damage,.92*foe.max_hp) and is_equal_approx(foe.hp,.08*foe.max_hp),"doubled support allowance on an unmarked distant guard")
	check(foe.pressure>.0,"pressure")
	s.manual_aim=true
	s.aim_id=0
	s.partner.command(s)
	check(s.ally.mark==0 and s.partner.order_text()=="压制","focus")
	step(s,430)
	check(foe.hp<=.0 and s.stats.support_kills==1 and s.kills==1,"focus fire")
	check(s.stats.shot==0 and s.stats.damage==0. and s.stats.shot_kills==0 and s.player.focus==22.,"personal counters")
	s=field()
	s._join("anchor",Vector3(.0,.0,-14.),0,-1)
	s.total=1
	s.foes[0].hp=27.
	s.foes[0].armor=.0
	s.aiming=true
	s.aim_id=0
	s.partner.command(s)
	step(s,420)
	check(s.foes[0].hp>=11.9 and s.foes[0].hp<27.,"boss cannot be finished")
	s=field({"spawn":Vector3.ZERO,"bounds":Rect2(-20,-100,40,112),
		"blocks":[{"rect":Rect2(-12,-11,24,2),"h":2.2,"type":"wall"}]})
	s._join("sentry",Vector3(.0,.0,-14.),0,-1)
	s.total=1
	s.foes[0].attacks=1
	step(s,410)
	check(s.ally.ammo==24 and s.stats.support_damage==.0,"line of sight")
	s=field()
	s.ally.pos=Vector3(.0,.0,3.)
	s._join("sentry",Vector3(.0,.0,-16.),0,-1)
	s.foes[0].attacks=1
	s.partner.command(s)
	step(s,115)
	check(s.ally.ammo==24,"hold fire across player's body")
	s=field()
	s._join("sentry",Vector3(2.,.0,-14.),0,-1)
	s._join("marksman",Vector3(.0,.0,-92.),1,-1)
	s.total=2
	s.manual_aim=true
	s.aim_id=1
	s.foes[1].pressure=.0
	s.partner.command(s)
	step(s,150)
	check(s.ally.mark==1 and s.foes[1].pressure>.0 and s.foes[0].hp==s.foes[0].max_hp,"distant sniper pressure")
	s=field({"spawn":Vector3.ZERO,"bounds":Rect2(-20,-100,40,112),
		"blocks":[{"rect":Rect2(-4.,-3.,3.,.76),"h":1.12,"type":"steel"}]})
	s._join("sentry",Vector3(-2.,.0,-16.),0,-1)
	s.foes[0].attacks=1
	var low:=false
	for i in 142:
		step(s,1)
		if s.ally.action=="cover" and s.ally.in_cover:low=true
	check(low and s.stats.support_damage>.0,"duck and return fire")

func stations()->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	var stage:=_rig(cam)
	for i in range(Routes.FIRST,Routes.LAST+1):
		var plan:=Routes.plan(i)
		var s:=field(plan)
		stage.sim=s
		check(s.space.clear(s.ally.pos),"spawn %d"%i)
		for pair in plan.stations:
			s.player.pos=pair[0]
			s.partner.to_station(s,pair[1])
			if pair==plan.stations[1]:
				s.partner.receive(s,301.,Vector3.FORWARD)
				check(s.ally.down,"wounded en route")
			var path_ok:=true
			var ticks:=0
			while ticks<1400 and not s.partner.on_station(s):
				var before:Vector3=s.ally.pos
				step(s,1)
				if not s.space.clear(s.ally.pos) or before.distance_to(s.ally.pos)>.128:path_ok=false
				ticks+=1
			s.partner.present(stage,.0)
			var contact:Vector3=plan.handles[plan.stations.find(pair)][1]
			var gap:float=stage.rig.point("hand_l").distance_to(contact)
			print("station ",i," ",pair[1],"  ",snappedf(ticks*DT,.01),"s  hand error ",snappedf(gap,.0001))
			check(gap<.022,"switch reach %d"%i)
			check(path_ok and s.partner.on_station(s),"cooperation %d"%i)
			s.partner.resume(s)
			check(s.partner.order_text()=="跟随" and not s.partner.on_station(s),"resume")
			step(s,24)
	stage.free()
	cam.free()

func _rig(cam:Camera3D)->StubStage:
	var stage:=StubStage.new()
	root.add_child(stage)
	stage.camera=cam
	stage.sparks=stage
	stage.sim=field()
	return stage

func pose()->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.position=Vector3(0,2,3)
	var stage:=_rig(cam)
	var s:=stage.sim
	for tier in [0,1,2,3,1]:
		stage.tier=tier
		s.partner.present(stage,.0)
		check(stage.rig.face._unmasked,"original face")
		check(stage.rig._art.mesh.resource_path.is_empty(),"independent coat")
		check(stage.rig.point("muzzle").is_finite(),"pose")
	var start:Vector3=s.ally.pos
	cam.position=Vector3(0,1.35,2.4)
	s.ally.pos=Vector3(0,0,1.33)
	s.partner.present(stage,.0)
	check(not stage.rig.visible,"clear the camera boom")
	s.ally.pos=Vector3(0,0,-1.85)
	s.partner.present(stage,.0)
	check(stage.rig.visible,"teammate visible at inspection distance")
	s.aiming=true
	s.partner.present(stage,.0)
	check(not stage.rig.visible,"clear the scope")
	s.aiming=false
	s.ally.pos=start
	s._join("sentry",Vector3(.0,.0,-15.),0,-1)
	s.foes[0].attacks=1
	step(s,104)
	s.partner.present(stage,DT)
	check(stage.tracer>0,"muzzle attached")
	stage.free()
	cam.free()

func preview(file:String)->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.16
	cam.look_at_from_position(Vector3(.0,1.22,-4),Vector3(.0,.94,.0),Vector3.UP)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("33434b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e8eef1")
	env.ambient_light_energy=.72
	cam.environment=env
	for at:Vector3 in [Vector3(3,4,-2),Vector3(-2,1,3)]:
		var lamp:=DirectionalLight3D.new()
		root.add_child(lamp)
		lamp.light_energy=.95 if at.z<0 else .71
		lamp.look_at_from_position(at,Vector3.ZERO,Vector3.UP)
	for i in 4:
		var stage:=_rig(cam)
		var a:=stage.sim.ally
		stage.tier=2 if i!=2 else 0
		a.pos=Vector3(1.4-.93*i,0,0)
		a.yaw=[.08,-1.12,PI-.28,-.8][i]
		a.action=["carry","aim","reload","kneel"][i]
		a.phase=.64
		a.down=i==3
		stage.sim.partner.present(stage,.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(file)==OK,"save inspection")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		await preview(args[0])
	else:
		controls()
		movement()
		combat()
		pose()
		stations()
	print("partner checks=",checks," failures=",failures)
	quit(1 if failures else 0)
