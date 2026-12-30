## godot --headless --path game --script ../tests/people_check.gd
## A graphical run accepts a frame directory, then comma-separated room IDs.
extends SceneTree
const Stage=preload("res://combat/stage.gd")
const People=preload("res://world/people.gd")
const Targets=preload("res://combat/sim_targets.gd")
var cam:Camera3D
var stage:Stage
var cast:People
var folder:=""
var id:=0
var errors:=0
var tier:=2
func _initialize()->void:run.call_deferred()
func silent(_a:String,_b:float,_c:float)->void:pass
func check(ok:bool,note:String)->void:
	if not ok:
		push_error("%02d "%id+note)
		errors+=1
func sample(dt:float)->void:
	stage.visual(dt)
func frame(tag:String,at:Vector3=Vector3.INF,look:Vector3=Vector3.ZERO,fov:float=42.)->void:
	if folder.is_empty():return
	if at.is_finite():
		cam.fov=fov
		cam.look_at_from_position(at,look,Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%02d-%s.jpg"%[folder,id,tag],.94)

func overpass()->void:
	var last:=cast.chief
	check(last.is_finite(),"no chief on initial frame")
	check(cast.civilians.is_empty(),"chief registered as a noncombatant")
	for t in 310:
		sample(1./60.)
		if t==36:await frame("look",Vector3(.07,4.1,-3.45),cast.chief,37.)
		if t==86:await frame("run")
		if t==137:await frame("corner",Vector3(.45,4.83,-2.32),cast.chief,38.)
		if t==210:await frame("retreat",Vector3(3.15,5.66,-5.74),cast.chief,34.)
		if t==257:await frame("hatch",Vector3(2.94,5.54,-7.64),Vector3(3.14,4.96,-12.44),36.)
		if cast.chief.is_finite():
			check(last.distance_to(cast.chief)<.145,"discontinuous step on upper walkway")
			last=cast.chief
	check(last.z< -13. and not cast.chief.is_finite(),"chief failed to leave before roof sequence")

func tape()->void:
	check(cast.near_recorder(Vector3(3.,.0,.19)),"tape inaccessible from front")
	check(not cast.near_recorder(stage.sim.player.pos),"spawn inside interaction radius")
	await frame("deck",Vector3(3.42,1.68,.21),cast.recorder-Vector3.UP*.13,34.)
	cast.play_tape(2.)
	sample(.25)
	check(cast._deck._playing and cast._deck._reels[0].rotation.z<-.41,"spindles stationary")
	await frame("play",Vector3(3.62,1.44,-.06),cast.recorder-Vector3.UP*.13,37.)
	sample(1.78)
	check(cast._tape_left==.0 and not cast._deck._playing,"tape keeps playing")

func post()->void:
	var sim=stage.sim
	var start:Array[Vector3]=[]
	check(cast.civilians.size()>=2,"missing staff")
	for c in cast.civilians:
		check(sim.space.clear(c.pos),"occupied work position "+str(c.pos))
		start.append(c.pos)
	var a:Dictionary=cast.civilians[0]
	var hand:Vector3=cast._cast[0].point("hand_r")
	for t in 80:
		if t==16:stage.refresh_detail(0,true)
		if t==32:stage.refresh_detail(1,true)
		if t==48:stage.refresh_detail(3,false)
		if t==64:stage.refresh_detail(tier,false)
		sample(1./60.)
	check(hand.distance_to(cast._cast[0].point("hand_r"))>.012,"static hand")
	check(a.pos==start[0],"alarm without contact")
	check(a.staff_pose.joints[15].distance_to(cast._cast[0].point("hand_r"))<.001,"hand contact stale")
	check(a.staff_pose.head.origin.distance_to(cast._cast[0].point("head"))<.001,"head contact stale")
	var target:=Targets.new()
	target.bystanders=cast.civilians
	var chest:Vector3=cast._cast[0].point("chest")
	var facing:=Vector3.FORWARD.rotated(Vector3.UP,a.yaw)
	var origin:=chest+facing*1.3
	var contact:Dictionary=target.trace(sim.space,[],origin,chest)
	check(contact.uid==a.uid and contact.target<0,"hit surface/rig mismatch")
	var wrist:=cast._cast[0].point("wrist_r")
	contact=target.trace(sim.space,[],wrist+facing*.22,wrist)
	check(contact.uid==a.uid and contact.zone=="arm","working hand missed")
	await frame("work",a.pos+facing*1.66+Vector3(1.,1.82,.0),a.pos+Vector3.UP*1.34,42.)
	if id==5:
		var b:Dictionary=cast.civilians[1]
		await frame("inspector",b.pos+Vector3(-1.14,1.77,1.32),b.pos+Vector3.UP*1.4,37.)
	var before:int=sim.foes.size()
	if id==5:sim.shot_age=.0
	else:sim._trigger()
	var opened:={}
	for t in 420:
		sample(1./60.)
		if t==19:await frame("panic",a.pos+facing*1.66+Vector3(1.,1.82,.0),a.pos+Vector3.UP*1.34,42.)
		if t==88:await frame("away")
		for c in cast.civilians:
			if stage.entry.doors[c.port].position.y>2. and not opened.has(c.port):
				var side:=signf(c.pos.x)
				opened[c.port]=true
				var exit:Vector3=sim._ports[c.port]
				await frame("door%d"%c.port,exit+Vector3(-side*4.16,1.87,1.95),exit+Vector3.UP*1.18,49.)
			if c.escaped:continue
			if not sim.space.can_run(start[c.slot],c.pos):
				check(false,"route obstructed at "+str(c.pos))
			start[c.slot]=c.pos
	for c in cast.civilians:
		check(opened.has(c.port),"shutter never opened")
		check(c.escaped and c.hp<=.0,"NPC stayed after evacuation")
		check(stage.entry.doors[c.port].position.y==.0,"shutter did not close")
	check(before==sim.foes.size() and sim.kills==0,"staff entered reinforcement or scoring logic")
	check(not cast.hit(a.uid,65.,sim.player.pos),"hit escaped actor")

func injuries()->void:
	var a:Dictionary=cast.civilians[0]
	var sim=stage.sim
	# An aimed tap must hit a worker without giving the player an assisted
	# target. Follow it with a real knife arc from the open side of the desk.
	sim.aiming=true
	sim.set_aim_ray(cam.position,cast._cast[0].point("chest")-cam.position)
	sim._sights()
	check(sim.aim_id<0,"staff auto-targeted")
	sim._round(9.,false)
	check(sim.last_shot.uid==a.uid and sim.stats.shot_hits==0,"round crossed staff")
	sample(.08)
	check(a.hp==23. and a.hit>.0 and a.hand=="none","staff retaliated or missed first hit")
	sim.player.pos=a.pos+Vector3.BACK*1.24
	sim.player.hand="knife"
	sim.player.yaw=.0
	sim._swing(2.32,.15,28.,18.,"strike")
	for t in 85:sample(1./60.)
	check(a.action=="death" and a.hp<=.0 and not a.escaped,"no fall")
	check(sim.kills==0 and sim.player.hp==sim.player.max_hp,"injury affected kill or player counters")
	await frame("fall",a.pos+Vector3(.9,2.06,1.4),a.pos+Vector3.UP*.19,54.)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:folder=args[0]
	if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var ids:=args[1] if args.size()>1 else "3,4,5,9,10,11,5"
	tier=int(args[2]) if args.size()>2 else 2
	var seen:={}
	for key in ids.split(","):
		id=int(key)
		stage=Stage.new()
		root.add_child(stage)
		stage.setup(cam,id,1,{},572,tier,false,silent)
		cast=stage.people
		sample(.0)
		if seen.has(id):await injuries()
		else:
			await frame("entry")
			if id==3:await overpass()
			elif id==4:await tape()
			else:await post()
		seen[id]=true
		print("room ",id," errors ",errors)
		cam.environment=null
		stage.free()
	cam.free()
	quit(1 if errors else 0)
