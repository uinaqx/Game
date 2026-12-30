## Run with --headless --path game --script ../tests/link_walk_check.gd.
## Pass -- full to sweep additional frame rates and control schemes.
extends SceneTree
const Link=preload("res://world/link_walk.gd")
const TARGETS:={0:Vector3(4.2,0,-15.8),1:Vector3(0,1.34,-18.1),2:Vector3(0,1.68,-16.24),
	3:Vector3(0,-5.18,-21.36),4:Vector3(5.4,6,1.45),
	6:Vector3(0,0,-14.1),8:Vector3(0,-2.96,-15.78),9:Vector3(-9.58,-4.81,-15.3),10:Vector3(0,-.84,-17.2),
	11:Vector3(0,0,-25),12:Vector3(0,0,-22),13:Vector3(0,0,-20),14:Vector3(0,0,-15.8)}
const AXES:=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
var sounds:Array[String]=[]
var errors:=0
var checks:=0
var runs:=0
var subject:=""
var cam:Camera3D

func _initialize()->void:run.call_deferred()

func test(passed:bool,message:String)->void:
	checks+=1
	if passed:return
	if errors<15:printerr("FAIL ",subject," ",message)
	errors+=1

func cue(key:String,gain:float,tone:float)->void:
	test(gain>.0 and tone>.0,"invalid cue")
	sounds.append(key)

func steer(axis:Vector2)->Vector2:
	# Same threshold as tests/campaign_keys.gd. A keyboard turn only has
	# eight choices of angle and can round towards a handrail.
	var keys:=Vector2.ZERO
	for dir:Vector2 in AXES:
		if axis.dot(dir)>.38:keys+=dir
	return keys.normalized()

func geometry(path:Link)->void:
	var count:=0
	var faces:=0
	for child in path.get_children():
		if child is MeshInstance3D and child!=path._air:
			count+=1
			var mesh:Mesh=child.mesh
			test(mesh!=null and mesh.get_surface_count()==1,"missing batched surface")
			var box:=mesh.get_aabb()
			test(box.has_volume() and box.position.is_finite() and box.size.is_finite(),"invalid mesh bounds")
			faces+=mesh.surface_get_array_index_len(0)/3
	var moving:int={0:2,2:1,4:1,6:2,8:3,10:2,11:2,12:2,13:2,14:1}.get(path.link,0)
	test(count==1+path._leaves.size()+moving,"unbatched scene")
	test(faces>3000 and faces<(36000 if path.quality==0 else 64000),"unexpected geometry budget "+str(faces))
	test(path.kit.lamps.size()>2,"dark scene")
	for source in path.kit.lamps:test(source[0].is_finite() and source[2]>.0,"lamp coordinates")
	if path.link==9:
		test(path._fits(Vector3(-9.58,-4.81,-11.38),.43),"fan banks obstruct the lower landing")
	if path.link==10:
		test(not path._fits(Vector3(-1.83,-.84,-14.3),.28),"walk through pressure seal")
	if path.link in [0,6]:
		test(path._blocked(Vector3(0,0,-path._bulkhead),.33),"closed hatch leaks")

func free_look(path:Link)->void:
	# Exercise bidirectional controls and look without ever asking for a
	# waypoint. Being still must not move the character towards the exit.
	var start:=path.pos
	for j in 18:path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
	test(path.pos.is_equal_approx(start),"autopilot moved an idle actor")
	for j in 27:path.advance(1./30.,Vector2.RIGHT,Vector2.ZERO,true)
	test(path.pos.x>.68 and path.pos.x<path._half and absf(path.pos.z)<.04,"lateral movement")
	for j in 27:path.advance(1./30.,Vector2.LEFT,Vector2.ZERO,true)
	test(path.pos.x<-.68 and path.pos.x> -path._half,"reverse movement")
	for j in 32:
		path.advance(1./30.,Vector2.ZERO,Vector2.RIGHT,false)
		test(cam.transform.is_finite() and path._eye_clear(cam.position),"camera failed during look")
		test(cam.position.distance_to(path.pos+Vector3.UP*1.562)>.747,"view inside head")
	test(absf(path.yaw)>1.85,"look locked to route")
	for j in 4:path.advance(1./30.,Vector2.ZERO,Vector2.DOWN,false)
	for j in 20:path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
	var fixed:=Vector2(path.yaw,path.pitch)
	var eye:=cam.transform
	var stop:=path.pos
	test(absf(fixed.y)>.18,"vertical look ignored")
	# Far beyond the former auto-centering delay. Check the rendered view
	# as well as the stored angles, with no movement or recoil in flight.
	for j in 120:
		path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
		test(Vector2(path.yaw,path.pitch).is_equal_approx(fixed),"look input decayed")
		test(cam.transform.is_equal_approx(eye) and path.pos.is_equal_approx(stop),"stationary camera drift")
	for j in 4:path.advance(1./30.,Vector2.ZERO,Vector2.UP,false)
	for j in 32:path.advance(1./30.,Vector2.ZERO,Vector2.LEFT,false)
	for j in 30:
		if absf(path.pos.x)<.16:break
		path.advance(1./30.,Vector2.RIGHT,Vector2.ZERO,false)
	for j in 32:path.advance(1./30.,Vector2.DOWN,Vector2.ZERO,false)
	if path.branch:
		var back:=1.554 if path.link==14 else 4.04
		test(absf(path.pos.z-back)<.183,"guard chain or quayside blocks retreat "+str(path.pos))
		test(not path._fits(path.pos+Vector3.BACK*.23,.35),"solid rear boundary")
	else:test(path.pos.z>.36 and path.pos.z<1.3,"entry clamp")

func check_boot(path:Link)->void:
	# Independently reconstruct the top of the step under each heel
	# and toe. Ramps have no risers and follow the segment directly.
	for bone:String in ["foot_l","foot_r"]:
		var foot:Transform3D=path.actor.global_transform*path.actor.bones[bone]
		for z:float in [-.19,.088]:
			var contact:=foot*Vector3(.0,-.084,z)
			var pos:=path._sample(contact)
			var floor_y:=path._at(pos).y
			if path.link in [3,4,9]:
				for j in path._directions.size():
					if absf(path._slopes[j])<.35:continue
					if pos<path._station[j] or pos>=path._station[j+1]:continue
					var rise:=path._path[j+1].y-path._path[j].y
					var count:=roundi(absf(rise)/.185)
					var ratio:=inverse_lerp(path._station[j],path._station[j+1],pos)
					floor_y=path._path[j].y+rise*(floorf(ratio*count)+.5)/count
					break
			test(contact.y>=floor_y-.06,"boot inside tread")

func return_trip(path:Link)->void:
	# Walk back aboard at the far landing and let go of the controls.
	# Local footsteps must stop, and the car must carry the actor home.
	for i in 140:
		path.advance(1./30.,Vector2.DOWN,Vector2.ZERO,false)
		if path._direction<0:break
	test(path._direction<0,"return lift never dispatched")
	for i in 6:path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
	var on_deck:=path.pos-path._deck.position
	var before:=path.pos
	var steps:=sounds.count("ironstep")
	var low_triangles:int=path.shell.mesh.surface_get_array_index_len(0)
	path.refresh_detail(3,false)
	test(path.quality==3 and path.surface.get_shader_parameter("fine"),"highest detail unavailable")
	test(path.shell.mesh.surface_get_array_index_len(0)>low_triangles,"no extra detail")
	test(path._air.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"weather casting shadows")
	for i in 66:
		path.advance(1./30.,Vector2.ZERO,Vector2.ZERO,false)
		test((path.pos-path._deck.position).is_equal_approx(on_deck),"rider slipped")
		test(not path._blocked(path.pos,.32),"rider out of bounds")
		if i==21:path.refresh_detail(0,true)
	test(path._ride==.0 and path._direction==0 and absf(path.pos.y)<.01,"lift did not return")
	test(path.shell.mesh.surface_get_array_index_len(0)==low_triangles,"low power mesh not restored")
	test(before.distance_to(path.pos)>1.37 and sounds.count("ironstep")==steps,"idle ride")
	for i in 60:
		path.advance(1./30.,Vector2.DOWN,Vector2.ZERO,false)
		if path._s<1.:break
	test(path._s<1.,"cannot disembark at origin")

func exercise(i:int,hz:int,tier:int,sprint:bool,keyboard:bool,arrows:bool)->float:
	var dt:=1./hz
	var path:=Link.new()
	var weapon: String=["rifle","pistol","knife"][(i+tier)%3]
	var alarm:=i>=6 and tier!=1
	subject="%d/%d %s %s"%[i,hz,weapon,"sprint" if sprint else "walk"]
	sounds.clear()
	root.add_child(path)
	path.setup(cam,i,tier,tier==1,cue,weapon,alarm)
	test(path.danger==alarm and path.surface.get_shader_parameter("warning")==alarm,"inherited alarm")
	test(path.pos.is_equal_approx(Vector3.ZERO) and absf(path.yaw)<.01,"entry pose")
	test(path.actor.loadout==weapon,"weapon lost")
	test(path.destination().is_equal_approx(TARGETS[i]),"wrong floor")
	test(path.quality==tier,"wrong tier")
	test(path.open_end()==(i in [1,3,9,11,12,14]) and (i in [1,3,9,11,12,13,14])==path._leaves.is_empty(),"wrong type of exit")
	test(not path.ready_at() and not path.handle() and path.prompt()=="","remote exit")
	if tier in [0,3]:geometry(path)
	if tier==0:free_look(path)
	var start:=path.clock
	var distance:=.0
	var best_dist:=.0
	var riding:=.0
	var excursion:=.0
	var initial:=Vector2(path.yaw,path.pitch)
	for frame in 11*hz:
		var aim:=path.piloting()
		var look:=Vector2.ZERO
		if arrows and not aim.is_zero_approx():
			# Turn with the left/right arrow keys before resuming W. At
			# 20 Hz allow half a key frame on either side of the target.
			var turn:=atan2(aim.x,-aim.y)
			if absf(turn)>.081:look.x=signf(turn)
			aim=Vector2.UP if absf(turn)<.34 else Vector2.ZERO
		var before:=path.pos
		path.advance(dt,steer(aim) if keyboard else aim,look,sprint)
		excursion=maxf(excursion,absf(path.yaw))
		if not arrows:test(Vector2(path.yaw,path.pitch).is_equal_approx(initial),"route changed view angle")
		var step:=path.pos-before
		distance+=step.length()
		best_dist=maxf(best_dist,step.length())
		test(path.pos.is_finite() and path.goal().is_finite() and cam.transform.is_finite(),"invalid transform")
		test(step.length()<=dt*8.55 and absf(step.y)<dt*3.9,"teleport or stair discontinuity")
		test(not path._blocked(path.pos,.32),"crossed a wall")
		test(path.progress()>=.0 and path.progress()<=1.,"route progress")
		if path._direction!=0:
			riding+=dt
			test(absf(path._deck.position.y-path.pos.y)<.001,"floor detached from lift")
			test(path._blocked(path._path[1],.32) and path._blocked(path._path[2],.32),"unlocked edge")
		test(cam.position.y>path._at(path._sample(cam.position)).y+.373,"camera under floor")
		if path.actor.on_grade:check_boot(path)
		if path.ready_at():break
	if arrows and i in [0,4,9]:test(excursion>1.13,"turn without camera input")
	test(best_dist>3.3*dt and distance>10.,"incomplete route")
	var elapsed:=path.clock-start
	test(path.ready_at() and elapsed<=8.75,"stuck near "+str(path.pos))
	test(path.prompt()!="" and path.goal().is_equal_approx(TARGETS[i]),"exit prompt")
	test(sounds.count("scan_ok")==int(not path.open_end() and i!=13) and path.open,"scan only at a closed gate")
	if i==13:test(sounds.count("cable")==1,"boarding cable")
	test(sounds.count("step")+sounds.count("ironstep")>=2,"missing footsteps")
	if i in [0,6]:
		test(sounds.count("gate_rise")==1 and sounds.count("release_lock")==1,"bulkhead count")
		test(not path._blocked(Vector3(0,0,-path._bulkhead),.33),"hatch never opened")
	if i in [2,8]:
		test(path._ride==1. and riding>1.2 and sounds.count("release_lock")==1,"ride missing")
		if tier==0:
			return_trip(path)
			for frame in 11*hz:
				path.advance(dt,path.piloting(),Vector2.ZERO,sprint)
				if path.ready_at():break
			test(path.ready_at() and path._ride==1.,"lift failed on third boarding")
	if path.open_end():
		test(not path.auto_exit() and path.progress()>.86,"premature handoff")
		for j in hz:
			path.advance(dt,Vector2.UP,Vector2.ZERO,sprint)
			if path.auto_exit():break
		test(path.auto_exit() and path.progress()>.94,"walk-through handoff missing")
	var closed:=path._leaves[0].position if not path._leaves.is_empty() else Vector3.ZERO
	test(path.handle() and not path.handle() and path.prompt()=="","F was not consumed once")
	test(not path.auto_exit(),"repeated automatic exit")
	path.advance(.14,Vector2.ZERO,Vector2.ZERO,false)
	if not path._leaves.is_empty():test(path._leaves[0].position.distance_to(closed)>.43,"no opening motion")
	path.free()
	runs+=1
	return elapsed

func run()->void:
	cam=Camera3D.new()
	root.add_child(cam)
	var full:=OS.get_cmdline_user_args().has("full")
	for i:int in TARGETS:
		test(Link.supports(i) and not Link.label_for(i).is_empty(),"missing link")
		var jog:=exercise(i,30,0,false,true,false)
		var sprint:=exercise(i,60,1,true,false,false)
		test(jog>sprint,"sprint has no effect")
		if full:
			exercise(i,24,2,true,true,false)
			exercise(i,20,3,true,false,true)
			exercise(i,90,1,false,false,false)
	print("LINK_WALK ",runs," walks, ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
