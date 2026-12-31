## Headless geometry, rig and navigation regression. Give an output folder
## after -- to render the same states at gameplay height.
extends SceneTree
const Field=preload("res://front/field_scene.gd")
const Joint=preload("res://front/joint_action.gd")
const Scene=preload("res://front/foreshore.gd")
const Space=preload("res://combat/sim_space.gd")
const VIEWS:=[
	["entry",Vector3(.91,2.12,6.48),Vector3(.0,1.52,-8.),52.5,1.83,0],
	["card",Vector3(2.32,1.87,8.75),Vector3(-4.1,2.42,-27.),42.,1.87,0],
	["coast",Vector3(-4.,4.8,-22.),Vector3(-20.,2.07,-48.),48.,1.93,0],
	["tow",Vector3(-15.34,2.92,-41.64),Vector3(-21.,1.08,-45.),49.,2.,0],
	["sea",Vector3(-18.55,2.29,-28.),Vector3(-58.,.89,-31.),37.,2.34,0],
	["garage",Vector3(19.,1.84,-49.),Vector3(18.,2.31,-66.),56.,5.21,1],
	["cliff",Vector3(10.,1.84,-53.),Vector3(42.,5.63,-65.),58.,5.22,1],
	["tent",Vector3(20.,1.6,3.),Vector3(20.,1.53,-11.),57.,5.23,1],
	["pulled",Vector3(-15.34,2.92,-41.64),Vector3(-21.,1.08,-45.),49.,5.24,1],
	["bridge",Vector3(-15.06,2.953,-99.),Vector3(-23.,1.16,-109.),49.,5.25,1],
	["navy",Vector3(-17.,2.134,-85.),Vector3(-59.,1.,-122.),35.,5.27,1],
	["deployed",Vector3(-15.06,2.953,-99.),Vector3(-23.,1.16,-109.),49.,8.,2],
	["exit",Vector3(.7,1.82,-136.),Vector3(0.,2.83,-151.),52.,8.01,2],
	["crossing",Vector3(-16.,3.27,-101.),Vector3(-25.,1.135,-111.),47.,8.08,2],
	["west",Vector3(-39.,12.,-80.),Vector3(-16.,1.,-113.),48.,8.12,2]
]
var checks:=0
var issues:=0

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	issues+=1
	printerr("FAIL Foreshore ",label)

func _path(space:Space,a:Vector3,b:Vector3)->bool:
	for i in 32:
		var next:=space.corner(a,b)
		if not space.can_run(a,next) or not space.clear(next):return false
		if next.is_equal_approx(b):return true
		if next.is_equal_approx(a):return false
		a=next
	return false

# Walk each leg in fixed ticks. A legal visibility edge still has to
# pass the two-axis slide solver, including the last step onto the panel.
func _leg(space:Space,origin:Vector3,goal:Vector3)->bool:
	var at:=origin
	var next:=space.corner(at,goal)
	for _step in 2400:
		if at.distance_to(goal)<.037:return true
		if at.distance_to(next)<.036:next=space.corner(at,goal)
		var moved:=space.slide(at,(next-at).limit_length(.083))
		if not space.clear(moved) or moved.distance_to(at)<.0001:return false
		at=moved
	return false

func _model(plan:Dictionary,space:Space)->void:
	var faces:=[]
	for tier in [0,2]:
		var kit:=Scene.Kit.new()
		kit.configure(7,tier)
		Scene.new().build(kit,plan)
		_check(kit.frame.is_equal_approx(Transform3D.IDENTITY) and kit.layer==kit.structure,"modelling frame")
		var count:=0
		var collisions:=0
		for layer in kit.components:
			count+=layer.idx.size()/3
			_check(layer.normals.size()==layer.points.size() and layer.colors.size()==layer.uv.size(),"attribute counts")
			for n in range(0,layer.idx.size(),3):
				var center:Vector3=(layer.points[layer.idx[n]]+layer.points[layer.idx[n+1]]+layer.points[layer.idx[n+2]])/3.
				if center.y>.27 and center.y<1.87 and space.clear(center):collisions+=1
		_check(collisions==0,"torso obstructions on tier %d"%tier)
		faces.append(count)
	_check(faces[0]<faces[1],"economy detail")
	print("Static triangles (battery, full) ",faces)

func _survey(plan:Dictionary)->void:
	var space:=Space.new(plan,false)
	_check(not space.clear(Vector3(-25.,0.,-58.)),"convoy lane excluded from AI goals")
	_model(plan,space)
	for seat in 2:
		var at:Vector3=plan.spawn+Vector3.RIGHT*(1.3*seat)
		for step in 2:
			var dest:Vector3=plan.stations[step][seat]
			_check(_leg(space,at,dest),"station %d seat %d"%[step,seat])
			if seat==0:
				var stance:=Joint.stance({"task":step,"space":space,"layout":plan})
				_check(space.clear(stance) and _leg(space,dest,stance),"grip position")
				dest=stance
			at=dest
		_check(_leg(space,at,plan.exit),"extraction seat %d"%seat)
	var points:=[]
	for group in plan.groups:points.append_array(group)
	for row in plan.flank_posts:points.append(row[2])
	_check(plan.groups.size()==5 and points.size()==34,"roster")
	for slot in plan.snipers:
		var p:Vector3=points[slot]
		_check(p.distance_to(plan.spawn)>45. and p.distance_to(plan.spawn)<120.,"range")
		_check(space.cast(plan.spawn+Vector3.UP*1.575,p+Vector3.UP*1.39).zone=="miss","sightline")
	for pair in plan.stations:points.append_array(pair)
	points.append_array([plan.exit,Vector3(-9.,.0,1.6),Vector3(20.,.0,-6.),Vector3(20.,.0,-36.),Vector3(17.,.0,-65.),Vector3(20.,.0,-126.)])
	for p in points:_check(_path(space,plan.spawn,p),"reach "+str(p))
	for station in plan.stations:
		for p:Vector3 in station:
			var height:=p+Vector3.UP*1.58
			_check(space.cast(height,Vector3(-25.,1.55,p.z)).zone=="miss","see escort")
	_check(space.can_run(plan.spawn,plan.exit),"open spine")
	_check(space.cast(Vector3(8.,1.6,-55.),Vector3(35.,1.8,-55.)).zone=="miss","armor crossing")
	_check(not space.can_run(Vector3(-19.,0.,-78.),Vector3(-25.,0.,-78.)),"traffic barrier")

func _rig(field:Field)->void:
	field.seek(1.)
	field.react(1,false)
	field.seek(2.)
	var car:MeshInstance3D=field.get_node("TowPickup")
	_check(car.position.x> -25. and car.position.x< -21.72,"in progress")
	var prior:=car.global_transform
	field.seek(3.74)
	_check(is_equal_approx(car.position.x,-21.72) and field.get_node("Cleared0").visible,"tow completed")
	field.seek(2.)
	_check(car.global_transform.is_equal_approx(prior),"tow scrub")
	field.seek(4.)
	field.react(2,false)
	field.seek(5.)
	var first:Node3D=field.get_node("Bascule0")
	var pos:Vector3=first.to_global(Vector3.BACK*3.5)
	_check(pos.y>1. and pos.z< -108.,"ramps raised")
	field.set_quality(0)
	first=field.get_node("Bascule0")
	_check(first.to_global(Vector3.BACK*3.5).is_equal_approx(pos),"restore pivot")
	field.seek(6.76)
	for i in 2:
		var leaf:Node3D=field.get_node("Bascule%d"%i)
		_check(leaf.to_global(Vector3.BACK*3.5).is_equal_approx(Vector3(-25.,0.,-111.5)),"level joint")
	field.reduced=true
	field.seek(7.)
	_check(field.get_node("Cleared0").visible and field.get_node("Cleared1").visible,"reduced motion")
	field.reduced=false
	field.react(0,false)
	field.seek(.0)
	_check(field.get_node("TowPickup").position.x== -25. and not field.get_node("Cleared1").visible,"retry reset")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var plan:=Scene.plan()
	_survey(plan)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.far=350.
	cam.near=.067
	var field:=Field.new()
	root.add_child(field)
	field.setup(21,2,Scene.new())
	cam.environment=field.environment()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(args[0])
		var front=load("res://front/warfront.gd").new()
		field.add_child(front)
		var armor:={"down":false,"age":12.,"flash":.0,"aim":Vector3(9.,1.,-55.)}
		var battle:={"tanks":[armor],"ambulance_z":-36.}
		var stage:={"data":plan,"scene":field,"sim":{"index":21,"_stage_time":.0,"task":0,"battle":battle},"tier":2,"reduced":false}
		front.setup(stage)
		var pool=load("res://front/motor_pool.gd").new()
		field.add_child(pool)
		pool.setup(stage)
		var clock:=.0
		for row in VIEWS:
			cam.fov=row[3]
			cam.look_at_from_position(row[1],row[2],Vector3.UP)
			stage.sim.task=row[5]
			stage.sim._stage_time=row[4]
			# Independently stage the convoy at the two waits and the crossing.
			battle.ambulance_z=-111.5 if row[0] in ["west","crossing"] else (-99. if row[0] in ["bridge","deployed","navy"] else -36.)
			pool.sync(stage,.0)
			field.react(row[5],false)
			field.seek(row[4])
			front.sync(stage,row[4]-clock)
			clock=row[4]
			if args.size()>1 and row[0] not in args[1].split(","):continue
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var path:=args[0].path_join("%s.jpg"%row[0])
			_check(root.get_texture().get_image().save_jpg(path,.957)==OK,path)
			print(path)
		pool.free()
		front.free()
		field.react(0,false)
		field.seek(.0)
	_rig(field)
	field.free()
	cam.free()
	print("Foreshore ",checks," checks, ",issues," failures")
	quit(int(issues>0))
