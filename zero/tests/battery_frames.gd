## godot --path game --resolution 960x540 --script ../tests/battery_frames.gd -- /tmp/frames [tier]
## Omit the output directory for a deterministic headless geometry check.
extends SceneTree
const Stage=preload("res://combat/stage.gd")
const Flight=preload("res://combat/specialists.gd")
const Plan=preload("res://combat/sim_plan.gd")
const UP:=Vector3.UP
var stage
var s
var battery
var cam:Camera3D
var out:=""
var q:=2

func _initialize()->void:
	run.call_deferred()

func quiet(_id:String,_volume:float,_tone:float)->void:pass

func open(index:int)->void:
	if stage:stage.free()
	stage=Stage.new()
	root.add_child(stage)
	stage.setup(cam,index,1,{},232,q,false,quiet)
	battery=stage.battery_view
	s=stage.sim
	s.player.pos=Vector3(.0,.0,4.)
	for a in stage.actors.values():a.visible=false
	for f in s.foes:f.hp=.0

func add_foe(kind:String,p:Vector3)->Dictionary:
	s._join(kind,p,0,-1)
	var f:Dictionary=s.foes.back()
	f.yaw=PI
	f.seat_yaw=PI
	f.action="aim";f.phase=.68
	stage._pose(f,.0)
	return f

func drop(f:Dictionary)->void:
	f.hp=.0
	stage.actors[f.uid].visible=false
	if f.kind=="gunner":
		for key in ["mount","machine","traverse"]:battery._objects[key+str(f.uid)].visible=false

func frame(file:String,eye:Vector3,point:Vector3,fov:=37.,dt:=.016)->void:
	cam.look_at_from_position(eye,point,UP)
	cam.fov=fov
	for f in s.foes:
		if f.hp>.0:stage._pose(f,.0)
	battery.present(stage,dt)
	stage.sparks.mark(s.player,s.foes)
	stage.sparks.tick(dt)
	if out=="":return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	assert(img.save_jpg(out+"/"+file+".jpg",.951)==OK)
	print("Captured ",file)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	if args.size()>1:q=int(args[1])
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	open(0)
	var place:=Vector3(.0,.0,-3.55)
	var point:=place+UP*1.194
	var eye:=point+Vector3(2.41,.68,2.69)
	var f:=add_foe("marksman",place)
	await frame("01-marksman",eye,point,32.)
	await frame("02-scope",place+Vector3(-1.78,1.738,.923),point+UP*.217,33.)
	assert(stage.actors[f.uid].point("muzzle").distance_to(Flight.muzzle(f))<.1)
	drop(f)
	f=add_foe("gunner",place)
	await frame("03-emplacement",eye,point-UP*.14,36.)
	await frame("04-belt",place+Vector3(-2.45,1.83,1.15),point,34.)
	assert(stage.actors[f.uid].point("muzzle").distance_to(Flight.muzzle(f))<.1)
	f.warning="gold";f.pattern="shot";f.reach=19.;f.wind=.78;f.radius=.44
	f.aim=s.player.pos;f.shoot_dir=Vector3.BACK
	await frame("04-fan",Vector3(2.72,3.82,6.8),Vector3(.0,1.02,.79),49.)
	f.danger=8.5
	Flight.sweep(s,f,.0)
	assert(f.sweep)
	await frame("04-burst",place+Vector3(-2.58,1.61,2.94),point,39.)
	drop(f)
	f=add_foe("grenadier",place)
	f.pattern="grenade"
	assert(Flight.aim(s,f))
	Flight.commit(f)
	f.phase=.638
	await frame("05-throw",eye,point)
	f.phase=.987
	await frame("06-release",eye,point)
	var hand:Vector3=stage.actors[f.uid].point("hand_l")
	var start:Vector3=f.salvo[0].start
	print("Throw release gap ",hand.distance_to(start))
	assert(hand.distance_to(start)<.175)
	drop(f)
	f=add_foe("warden",place)
	f.pattern="rocket"
	assert(Flight.aim(s,f))
	Flight.commit(f)
	f.phase=.89
	await frame("07-launcher",place+Vector3(-2.31,1.772,1.923),point+UP*.14,38.)
	var gap:float=stage.actors[f.uid].point("muzzle").distance_to(Flight.muzzle(f))
	print("Rocket release gap ",gap)
	assert(gap<.075)
	Flight.launch(s,f,f.release+.002)
	Flight.flight(s,f,.102)
	await frame("08-trail",place+Vector3(3.68,2.327,7.42),point+Vector3(.0,.0,4.),49.)
	f.pattern="grenade";f.munitions=[]
	assert(Flight.aim(s,f))
	Flight.commit(f)
	for i in 70:
		Flight.flight(s,f,.02)
		Flight.launch(s,f,.02)
	await frame("09-danger",Vector3(2.1,3.84,9.),Vector3(-.5,.86,3.13),54.)
	assert(battery._fx.vertices>0)
	f.munitions=[]
	f.pattern=""
	s.fx.emit("blast",Vector3(.0,.079,3.),Vector3(.0,2.47,3.),Flight.BLAST)
	assert(battery._blasts.size()==1)
	var cam_pos:=Vector3(2.43,2.13,7.41)
	var impact:=Vector3(.0,1.1,3.)
	await frame("10-spark",cam_pos,impact,48.,.112)
	await frame("11-blast",cam_pos,impact,48.,.34)
	await frame("12-cloud",cam_pos,impact,48.,.64)
	for i in [11,8,10,7]:
		open(i)
		var at:Vector3=Plan.PERCHES[i]
		f=add_foe("marksman",at)
		var edge:=Vector3.BACK if i in [7,10] else -Vector3.RIGHT*signf(at.x)
		point=at+UP
		var ground:=at.slide(UP)+edge*9.
		if i==7:ground=Vector3(1.65,.0,-3.95)
		if i==11:ground=Vector3(2.86,.0,-7.13)
		assert(s.space.clear(ground))
		assert(s.space.clear(at.slide(UP)+edge*1.08))
		f.wait=.0
		f.perch=at
		f.fixed=true
		f.aim=ground
		f.shoot_dir=at.direction_to(ground).slide(UP).normalized()
		Flight.sight(f,ground+UP*1.31)
		await frame("13-overwatch-"+str(i),point+edge*4.41+edge.cross(UP)*1.45-UP*.283,point)
		f.pattern="shot";f.warning="red";f.wind=.72;f.radius=.47;f.reach=17.
		await frame("14-laser-"+str(i),ground+UP*1.72,point,29.)
		f.pattern="";f.warning="";f.descent=.0;f.descending=true;f.edge=edge
		Flight.descend(s,f,.683)
		var where:Vector3=f.pos+edge*6.14+edge.cross(UP)*1.09+UP*1.558
		if i==7:where=Vector3(1.76,5.46,-8.22)
		await frame("15-rappel-"+str(i),where,f.pos+UP*1.54,48.)
		if out=="":
			for quality in [0,3,1]:
				stage.refresh_detail(quality,true)
				stage.visual(.016)
				assert(battery._fx.vertices>0)
				assert(battery._tier==quality)
				assert(stage.actors[f.uid]._gun.mesh==battery._meshes.scope)
	stage.free()
	cam.free()
	print("Specialist views verified at tier ",q)
	quit()
