## godot --headless --path game --script ../tests/wingman.gd
## The same fixtures as the AI tests, with P2 controls fed at variable rates.
extends "partner.gd"
const Targets=preload("res://combat/sim_targets.gd")
const Mission=preload("res://front/operation.gd")

class Rescue extends Operation:
	var rescue_time:=7.
	var revivals:=0
	func restore_hero()->void:
		rescue_time=.0
		revivals+=1
		player.hp=player.max_hp*.54

func two(blocks:Array=[])->Operation:
	var s:=field({"spawn":Vector3.ZERO,"bounds":Rect2(-24,-105,48,116),"blocks":blocks})
	s.ally.pos=Vector3.ZERO
	s.player.pos=Vector3(7.,0.,2.)
	s.partner.take_control(s,true)
	return s

func drive(s:Operation,held:Dictionary,ticks:int=1)->void:
	s.partner.control(s,held)
	step(s,ticks)

func aim(point:Vector3)->Dictionary:
	var eye:=Vector3(.66,2.13,2.)
	return {"aim":true,"attack":true,"eye":eye,"ray":eye.direction_to(point)}

func place(s:Operation,kind:String,dist:float)->Dictionary:
	s.total+=1
	s._join(kind,Vector3(.0,.0,-dist),s.foes.size(),-1)
	var f:Dictionary=s.foes.back()
	f.yaw=PI
	return f

func input_checks()->void:
	var s:=two()
	place(s,"sentry",9.)
	drive(s,{},120)
	check(s.ally.pos==Vector3.ZERO and s.ally.ammo==24 and s.partner.local,"no autopilot")
	s.partner.command(s)
	check(s.partner.order_text()=="搭档" and s.ally.mark==-1,"ignore AI commands")
	drive(s,{"move":Vector2.UP,"look_yaw":PI*.5},50)
	check(s.ally.pos.x < -3.8 and absf(s.ally.pos.z)<.01,"camera-relative motion")
	drive(s,{},12)
	check(s.ally.vel.length()<.01 and s.ally.action=="carry","brake and lower")
	drive(s,{"dodge":true},0)
	drive(s,{})
	check(s.ally.action=="dodge" and s.stats.partner_rolls==1 and s.ally.invulnerable>.0,"dodge edge")
	var hp:float=s.ally.hp
	s.partner.receive(s,43.,Vector3.ZERO)
	check(s.ally.hp==hp,"evade hit")
	step(s,54)
	check(s.stats.partner_rolls==1 and s.ally.dodge_cd==.0,"no repeat")
	drive(s,{"move":Vector2.UP,"dodge":true})
	check(s.ally.action=="slide","forward slide")
	s=two([{"rect":Rect2(-5,-2.6,10,.6),"type":"wall","h":2.2}])
	drive(s,{"move":Vector2.UP,"run":true,"dodge":true},64)
	check(s.space.clear(s.ally.pos) and s.ally.pos.z> -1.62 and s.ally.pos.z< -1.58,"collision during roll and run")
	s=two()
	s.player.pos=Vector3(0,0,-2.)
	drive(s,{"move":Vector2.UP,"run":true},60)
	check(s.ally.pos.z> -1.22 and s.player.pos==Vector3(0,0,-2.),"do not push through P1")
	s=two()
	s.ally.ammo=7
	drive(s,{"reload":true},0)
	drive(s,{},28)
	check(s.ally.ammo==7 and s.ally.reload>.5 and s.ally.action=="reload","manual reload edge")
	drive(s,{"attack":true},10)
	check(s.ally.ammo==7,"no firing through reload")
	drive(s,{},60)
	check(s.ally.ammo==24 and s.stats.partner_reloads==1,"magazine seated")
	drive(s,{"attack":true},214)
	check(s.ally.ammo==0 and s.stats.partner_shots==24 and s.ally.reload>1.,"automatic reload")
	check(absf(s.ally.yaw)<.01,"no camera drift through sustained fire")
	drive(s,{},82)
	check(s.ally.ammo==24 and s.stats.partner_reloads==2,"unlimited refills")

func replay()->void:
	# Identical controls submitted once per simulated tick or once per
	# rendered frame must produce the same movement, recoil and rounds.
	var slow:=two()
	var fast:=two()
	var input:={"aim":true,"attack":true,"look_yaw":.37,"move":Vector2(.24,-.73)}
	for group in 16:
		drive(slow,input,6)
		for i in 6:drive(fast,input)
	check(slow.stats.partner_shots==fast.stats.partner_shots and slow.stats.partner_shots==11,"fixed weapon cycle")
	check(slow.ally.pos.is_equal_approx(fast.ally.pos) and is_equal_approx(slow.ally.recoil,fast.ally.recoil),"frame-independent movement")
	check(slow.ally.last_shot.point.is_equal_approx(fast.ally.last_shot.point),"frame-independent pattern")
	drive(slow,{"reload":true},18)
	var left:float=slow.ally.reload/slow.ally.reload_full
	slow.partner.take_control(slow,false)
	check(left>.0 and is_equal_approx(left,slow.ally.reload/slow.ally.reload_full),"AI inherits reload progress")
	slow.partner.take_control(slow,true)
	check(is_equal_approx(left,slow.ally.reload/slow.ally.reload_full) and slow.ally.ammo==13,"no free ammo from handoff")
	step(slow,95)
	check(slow.stats.partner_shots==11 and slow.ally.ammo==24,"no stale trigger after handoff")

func ballistics()->void:
	var s:=two()
	var f:=place(s,"sentry",69.)
	var body:=Targets.new().pose(f)
	var input:=aim(body.sternum)
	drive(s,input,0)
	drive(s,{"aim":false,"look_yaw":1.8},1)
	check(s.ally.aim_id==0 and s.ally.aim_zone=="body","69m contact with retained tap")
	check(s.ally.last_shot.get("zone","")=="body" and s.stats.partner_hits==1,"aimed single tap")
	check(is_equal_approx(f.max_hp-f.hp,39.24*1.05),"double P2 rifle damage")
	check(s.ally.recoil==1. and s.ally.hit_confirm==.2 and s.ally.ammo==23,"feedback")
	step(s,25)
	check(s.stats.partner_shots==1 and s.ally.hit_confirm==.0 and s.ally.recoil==.0,"single edge and decay")
	s=two()
	s.player.hand="knife"
	f=place(s,"sentry",36.)
	f.hp=200.;f.max_hp=200.
	body=Targets.new().pose(f)
	drive(s,aim(body.head*Vector3(.0,.105,-.056)))
	check(s.stats.partner_headshots==1 and is_equal_approx(f.max_hp-f.hp,39.24*3.05*1.5),"independent head multiplier")
	check(s.stats.headshots==0 and s.stats.shot==0 and s.stats.damage==.0 and s.player.focus==22.,"no P1 stat credit")
	s=two()
	f=place(s,"shield",16.)
	body=Targets.new().pose(f)
	drive(s,aim(body.hand*Vector3(.0,.0,-.13)))
	check(s.ally.aim_zone=="shield" and f.armor<f.max_armor and is_equal_approx(f.max_hp-f.hp,39.24*1.05*.025),"shield is solid")
	s=two()
	f=place(s,"warden",15.)
	f.hp=16.
	f.armor=.0
	drive(s,aim(Targets.new().pose(f).sternum))
	check(f.hp==.0 and s.stats.support_kills==1 and s.kills==1,"manual boss finish")
	s=two()
	f=place(s,"sentry",79.)
	drive(s,aim(Targets.new().pose(f).sternum))
	check(s.ally.aim_id<0 and s.ally.ammo==23 and f.hp==f.max_hp,"75m limit")
	s=two([{"rect":Rect2(-4,-1.25,8,.6),"h":1.75,"type":"concrete"}])
	f=place(s,"sentry",18.)
	drive(s,aim(Targets.new().pose(f).sternum))
	check(s.ally.aim_blocked and s.ally.aim_zone=="cover" and f.hp==f.max_hp,"camera sees over blocked barrel")
	s=two()
	f=place(s,"sentry",20.)
	s.player.pos=Vector3(0,0,-6.)
	drive(s,aim(Targets.new().pose(f).sternum))
	check(s.ally.aim_blocked and s.ally.aim_zone=="friendly" and s.ally.ammo==24 and f.hp==f.max_hp,"never fire through P1")

func latch()->void:
	var s:=two()
	var goal:=Vector3(.0,.0,-12.)
	s.partner.to_station(s,goal)
	drive(s,{"interact":true},35)
	check(not s.partner.waiting and s.ally.pos==Vector3.ZERO,"no distant latch or automation")
	drive(s,{"move":Vector2.UP},119)
	drive(s,{},12)
	check(s.ally.pos.distance_to(goal)<1.8 and not s.partner.on_station(s),"approach under manual control")
	drive(s,{"interact":true},0)
	drive(s,{},66)
	check(s.partner.waiting and s.partner.on_station(s),"edge survives fast frames")
	drive(s,{"interact":true})
	check(not s.partner.waiting and not s.partner.on_station(s),"toggle release")
	drive(s,{"interact":true},54)
	drive(s,{"move":Vector2.RIGHT},26)
	check(not s.partner.waiting and s.ally.pos.x>1.,"walk away")
	s.ally.pos=goal
	drive(s,{"interact":true},58)
	s.partner.resume(s)
	check(not s.partner.waiting and s.partner.local,"mission release")
	s.partner.receive(s,300.,goal-Vector3.FORWARD)
	drive(s,{"move":Vector2.RIGHT,"attack":true},10)
	check(s.ally.down and s.ally.pos==goal,"injury disables direct control")
	s.player.pos=goal+Vector3.RIGHT*1.16
	check(s.partner.assist(s),"assist co-op")
	step(s,48)
	drive(s,{"move":Vector2.LEFT},20)
	check(not s.ally.down and s.ally.pos.x<-.9 and s.stats.partner_shots==0,"control resumes without stale attack")
	s.player.pos=goal+Vector3.RIGHT*8.
	s.partner.take_control(s,false)
	step(s,120)
	check(not s.partner.local and s.ally.pos.distance_to(s.player.pos)<4.,"disconnect to AI")

func rescue()->void:
	for key in ["interact","revive"]:
		var s:=Rescue.new()
		s.setup(11,1,{},{"spawn":Vector3.ZERO,"bounds":Rect2(-24,-105,48,116),"blocks":[]})
		s.partner.setup(s)
		s.partner.take_control(s,true)
		s.player.hp=1.
		drive(s,{key:true},6)
		check(s.revivals==0 and not s.partner.can_revive(s),"distance check")
		s.ally.pos=s.player.pos+Vector3.RIGHT*1.64
		check(s.partner.can_revive(s),"rescue within reach")
		drive(s,{key:true,"attack":true},0)
		drive(s,{},1)
		check(s.revivals==1 and s.player.hp>1. and s.stats.partner_shots==0,"revive preempts shot")
		step(s,45)
		check(not s.partner.can_revive(s) and s.revivals==1,"single revive")

func layers()->void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	var stage:=_rig(camera)
	var s:=two()
	stage.sim=s
	s.player.pos=Vector3.ZERO
	s.ally.pos=Vector3(0,0,1.34)
	camera.position=Vector3(0,1.35,2.4)
	for q in [0,2,3,1]:
		stage.tier=q
		s.partner.present(stage,.0)
		check(stage.rig.visible and not camera.get_cull_mask_value(12),"clip P1 only")
		check(stage.rig.face.head.layers==2048 and stage.rig._gun.layers==2048 and stage.rig._art.layers==2048,"layer survives quality")
	s.partner.take_control(s,false)
	s.partner.present(stage,.0)
	check(camera.get_cull_mask_value(12) and stage.rig._art.layers==1,"mask restored")
	camera.free()
	stage.free()

func operation()->void:
	var s:=Mission.new()
	s.setup(14,1,{},Routes.plan(14))
	s.partner.take_control(s,true)
	s.player.invulnerable=40.
	s.ally.invulnerable=40.
	s.player.pos=s.layout.stations[0][0]
	s.ally.pos=s.layout.stations[0][1]
	s.use()
	for i in 81:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.task==0 and not s.partner.waiting,"hero cannot complete solo")
	s.partner.control(s,{"interact":true})
	for i in 90:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	check(s.task==1 and not s.partner.waiting and s.partner.local,"actual shared objective")

func run()->void:
	input_checks()
	replay()
	ballistics()
	latch()
	rescue()
	layers()
	operation()
	print("wingman checks=",checks," failures=",failures)
	quit(1 if failures else 0)
