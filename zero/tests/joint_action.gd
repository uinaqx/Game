## Headless contact sweep and optional field stills. Pass a directory after --
## with a graphical display to inspect both operators in the actual location.
extends SceneTree
const Joint=preload("res://front/joint_action.gd")
const Actor=preload("res://cast/operator.gd")
const Mission=preload("res://front/operation.gd")
const Routes=preload("res://front/routes.gd")
const Kit=preload("res://front/mate_kit.gd")
const Legacy=preload("res://combat/engagement.gd")
const DT:=1./60.
const UP:=Vector3.UP
var ops:=[Actor.new(),Actor.new()]
var gestures:=[Joint.new(),Joint.new()]
var kit:=Kit.new()
var checks:=0
var fails:=0
var sim:Mission
var camera:=Camera3D.new()

func _initialize()->void:_run.call_deferred()

func _check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		fails+=1
		if fails<15:printerr("FAIL ",note)

func _place(id:int)->void:
	sim=Mission.new()
	# The first sight in the lookout is a paired shot, not a handle.
	# Load its real post-shot checkpoint and the two cleared gun lanes.
	var data:={"task":1,"pair":2,"doubles":2,"mask":195} if id==20 else {"armor":3} if id>=21 else {}
	sim.setup(id,1,{"patrol":data},Routes.plan(id),191)
	sim.partner.take_control(sim,true)
	for seat in 2:
		var a:Dictionary=sim.player if seat==0 else sim.ally
		a.action="carry"
		a.phase=.23
		a.amount=1.
		a.yaw=.0
		a.pitch=.0
		ops[seat].weapon("rifle")

func _sample(seat:int,dt:float=DT)->void:
	var a:Dictionary=sim.player if seat==0 else sim.ally
	var unit:Actor=ops[seat]
	unit.position=a.pos
	unit.rotation.y=a.yaw
	if seat==1:
		unit.head_turn=Vector3(.0,a.scan,.0)
		kit._operate(a)
	unit.locomotion(a.stride,a.walk)
	if dt>.0:unit.blend_step(dt)
	gestures[seat].pose(unit,sim,seat,dt)
	unit.pose(a.action,a.phase,a.amount,a.pitch)
	for suffix in ["_l","_r"]:
		var elbow:=unit.point("elbow"+suffix)
		_check(absf(elbow.distance_to(unit.point("shoulder"+suffix))-Actor.UPPER_ARM)<.0001,"upper arm length")
		_check(absf(elbow.distance_to(unit.point("wrist"+suffix))-Actor.LOWER_ARM)<.0001,"forearm length")

func _panel(task:int)->void:
	sim.task=task
	sim.confirmed=true
	sim.ready=true
	sim.lever=.57
	var facing:=Joint.panel(sim)
	sim.player.pos=Joint.stance(sim)
	sim.player.yaw=atan2(-facing.x,-facing.z)
	sim.player.action="carry"
	sim.partner.to_station(sim,sim.layout.stations[task][1])
	sim.ally.handle=sim.layout.handles[task][1]
	sim.ally.reach=1.
	sim.ally.pos=sim.partner._stance
	sim.ally.yaw=atan2(-sim.partner._panel.x,-sim.partner._panel.z)
	sim.ally.action="transmit"
	_sample(0,.0)
	_sample(1,.0)

func _contacts()->void:
	var rig:Actor=ops[0]
	for id in range(Routes.FIRST,Routes.LAST+1):
		_place(id)
		for task in range(1 if id==20 else 0,2):
			_panel(task)
			var at:Vector3=sim.player.pos
			var target:Vector3=sim.layout.handles[task][0]
			_check(sim.space.clear(at) and sim.space.can_run(at,sim.point()),"approach %d/%d"%[id,task])
			var peak:=.0
			for pose in ["carry","aim","idle"]:
				sim.player.action=pose
				for j in 14:
					sim.lever=j/13.
					_sample(0)
					var gap:=target.distance_to(rig.point("hand_l"))
					peak=maxf(peak,gap)
					_check(rig.point("muzzle").y<rig.point("hand_r").y-.36,"safe muzzle")
			print("P1 ",id,".",task," reach ",snappedf(peak,.0001)," m")
			_check(peak<.005,"handle %d/%d"%[id,task])
			_check(sim.player.pos==at,"no root displacement")
			_check(ops[1].point("hand_l").distance_to(sim.ally.handle)<.022,"mate owns switch")
			sim.player.pos-=Joint.panel(sim)*1.03
			_sample(0,.0)
			_check(rig.point("hand_l").distance_to(target)>.76,"open palm while far")
			sim.player.yaw+=PI
			_sample(0,.0)
			_check(rig.to_local(rig.point("hand_l")).z<-.12,"handle behind")
			sim.confirmed=false
			for j in 12:_sample(0)
			_check(rig._targets.is_empty() and rig.head_turn==Vector3.ZERO and rig.chest_turn==Vector3.ZERO,"cancel")
			sim.player.pos=at
			sim.player.yaw-=PI
			sim.player.action="aim"
			sim.aiming=true
			sim.confirmed=true
			_sample(0,.0)
			_check(rig._targets.is_empty(),"aim takes precedence")
			sim.aiming=false
			_sample(0,.0)
			sim.player.action="shoot"
			_sample(0)
			_check(rig._targets.is_empty() and rig.head_turn==Vector3.ZERO,"fire takes precedence")

func _approach()->void:
	for id in range(Routes.FIRST,Routes.LAST+1):
		_place(id)
		sim.player.invulnerable=120.
		sim.ally.invulnerable=120.
		for task in range(1 if id==20 else 0,2):
			if id==16 and task==1:
				_check(sim.phone_active(),"pharmacist speaking")
				sim.confirm_pharmacy()
			var pair:Array=sim.layout.stations[task]
			sim.ally.pos=pair[1]
			sim.partner.control(sim,{"interact":true})
			for i in 77:sim.tick(DT,Vector2.ZERO,Vector3.INF,{})
			_check(sim.ready and not sim.confirmed,"P2 waiting")
			sim.player.pos=pair[0]
			sim.player.yaw=PI
			sim.use()
			var count:=0
			for i in (166 if id==16 and task==1 else 48):
				sim.at_ease=sim.confirmed
				sim.tick(DT,Vector2.ZERO,Vector3.INF,{})
				_sample(0)
				_sample(1)
				if sim.task!=task or sim.lever<.5:continue
				var handles:Array=sim.layout.handles[task]
				if ops[0].point("hand_l").distance_to(handles[0])<.02 and ops[1].point("hand_l").distance_to(handles[1])<.022:count+=1
			print("Live contact ",id,".",task," frames ",count)
			_check(count>=8 and sim.task==task+1,"P1 steps in %d/%d"%[id,task])
			_check(ops[0]._targets.is_empty() and ops[1]._targets.is_empty(),"both let go")

func _launch(seat:int)->void:
	var a:Dictionary=sim.player if seat==0 else sim.ally
	a.yaw=.0
	a.action="carry"
	a.reach=.0
	_sample(seat,.0)
	_check(sim.smoke.throw_at(sim,seat,a.pos+UP*1.6,Vector3.FORWARD),"throw accepted")

func _smoke()->void:
	for seat in 2:
		_place(14)
		var rig:Actor=ops[seat]
		_launch(seat)
		var can:Dictionary=sim.smoke.clouds.back()
		var travel:=.0
		for i in 31:
			for j in 2:_sample(j)
			if i==0:
				_check(rig.point("hand_l").distance_to(can.origin)<.004,"can leaves left hand")
			if i<8:travel=maxf(travel,can.origin.z-rig.point("hand_l").z)
			_check(ops[1-seat]._targets.is_empty(),"other operator unaffected")
			_check(not rig._targets.has(1),"keep trigger hand")
			sim.smoke.tick(sim,DT)
		_check(travel>.19 and rig._targets.is_empty(),"throw and release "+str(seat))
		can.age=.0
		can.flight=false
		_sample(seat)
		_check(rig._targets.is_empty(),"no second gesture on landing")
	# Retreat during the arm swing. The grenade is independent after
	# release, but the follow-through should stay relative to the chest.
	_place(14)
	_launch(0)
	for i in 12:
		_sample(0)
		var local:Vector3=ops[0].to_local(ops[0].point("hand_l"))
		_check(local.z>-.63 and local.z<-.17,"moving toss")
		sim.player.pos.z+=DT*5.5
		sim.smoke.tick(sim,DT)
	_place(16)
	_launch(1)
	_sample(1)
	_panel(0)
	_check(ops[1].point("hand_l").distance_to(sim.ally.handle)<.022,"switch supersedes toss")
	_check(ops[0].point("hand_l").distance_to(sim.layout.handles[0][0])<.005,"partner cannot interrupt P1")
	sim.player.down=true
	_sample(0)
	_check(ops[0]._targets.is_empty(),"casualty")
	var legacy:=Legacy.new()
	var custom:Transform3D=ops[0].global_transform*Transform3D(Basis.IDENTITY,Vector3(-.2,1.23,-.32))
	ops[0].grip(true,custom)
	gestures[0].pose(ops[0],legacy,0,DT)
	_check(ops[0]._targets[0][0]==custom,"legacy grip preserved")
	ops[0].release_grip(true)

func _run()->void:
	root.add_child(camera)
	for seat in 2:
		root.add_child(ops[seat])
		ops[seat].setup("hero" if seat==0 else "guard",2)
	kit.actor=ops[1]
	kit._dress()
	_contacts()
	_approach()
	_smoke()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":await _stills(args[0])
	for actor in ops:actor.free()
	camera.free()
	print("Field gestures ",checks," checks ",fails," failures")
	quit(int(fails>0))

func _frame(file:String,eye:Vector3,at:Vector3,fov:float)->void:
	camera.look_at_from_position(eye,at,UP)
	camera.fov=fov
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(file)==OK,"save image")

func _stills(folder:String)->void:
	DirAccess.make_dir_recursive_absolute(folder)
	var scene=load("res://front/field_scene.gd").new()
	root.add_child(scene)
	scene.setup(16,1)
	scene.combat_key()
	scene.seek(1.7)
	camera.environment=scene.environment()
	_place(16)
	_panel(0)
	var a:Vector3=sim.player.pos
	var across:=a.lerp(sim.ally.pos,.5)
	await _frame(folder+"/team.png",across+Vector3(-.27,2.31,3.69),across+Vector3(.0,1.08,-.32),43.)
	await _frame(folder+"/hand.png",a+Vector3(-1.63,1.61,-.319),a+Vector3(-.16,1.307,-.307),31.)
	sim.confirmed=false
	sim.ally.reach=.0
	var view=load("res://front/smoke_view.gd").new()
	root.add_child(view)
	var stage:={"sim":sim,"data":sim.layout,"tier":1,"reduced":false,"camera":camera}
	view.setup(stage)
	for seat in 2:
		var unit:Actor=ops[seat]
		var who:Dictionary=sim.player if seat==0 else sim.ally
		who.pos=sim.layout.spawn
		sim.smoke.clouds.clear()
		_launch(seat)
		for i in 6:
			_sample(seat)
			if i==0 or i==5:
				view.present(stage,DT)
				await _frame(folder+"/smoke-%d-%d.png"%[seat,i],who.pos+Vector3(-2.46,1.74,-.98),who.pos+Vector3(-.14,1.365,-.37),32.)
			sim.smoke.tick(sim,DT)
		unit.visible=false
	view.free()
	scene.free()
