## Rig and hit geometry must react in step. Also cover wrapped rotations at
## a wall, simultaneous rounds and exact return to the neutral pose.
extends SceneTree
const Actor=preload("res://cast/operator.gd")
const Body=preload("res://combat/sim_targets.gd")
const Stage=preload("res://combat/stage.gd")
const Response=preload("res://combat/reaction.gd")
const Sim=preload("res://combat/engagement.gd")
const Layout=preload("res://world/layout.gd")
var actor:=Actor.new()
var targets:=Body.new()
var count:=0
var failures:=0
var floor_min:=10.
var drift:=.0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	count+=1
	if not ok:
		if failures<10:printerr("FAIL ",why)
		failures+=1

func pose(unit:Dictionary)->void:
	actor.rotation.y=unit.yaw
	actor.position=unit.pos
	actor.shield(unit.kind=="shield" and unit.armor>0.)
	actor.combat_pose=unit
	actor.locomotion(unit.stride,unit.walk)
	actor.pose(unit.action,unit.phase,unit.amount,unit.pitch)
	targets.clear()
	var hull:=targets.pose(unit)
	var reference:Vector3=actor.point("chest")
	var delta:=reference.distance_to(hull.sternum)
	drift=maxf(drift,delta)
	check(delta<.013,"chest offset "+str(delta))
	var head:Transform3D=actor.global_transform*actor.bones.head
	check(hull.joints[3].distance_to(head*Vector3(0.,.13,-.034))<.001,"head in sync")
	for p in [[4,"shoulder_l"],[6,"wrist_l"],[9,"knee_l"],[10,"foot_l"],
			[12,"shoulder_r"],[14,"wrist_r"],[17,"knee_r"],[18,"foot_r"]]:
		check(hull.joints[p[0]].distance_to(actor.point(p[1]))<.005,"hull "+p[1])
	for key in ["foot_l","foot_r"]:
		var foot:Transform3D=actor.global_transform*actor.bones[key]
		var low:=minf((foot*Vector3(0.,-.084,-.191)).y,(foot*Vector3(0.,-.084,.088)).y)
		floor_min=minf(floor_min,low)
		check(low>-.032,"foot clearance "+str(low))

func run()->void:
	root.add_child(actor)
	var s:=Sim.new()
	for idx in [6,8]:
		s.setup(idx,1,{},Layout.map(idx),740)
		for q in [0,2]:
			for unit in s.foes:
				actor.setup(unit.role,q)
				actor.weapon(unit.hand)
				for action in ["idle","guard","hurt","aim"]:
					unit.action=action
					unit.yaw=-2.06
					unit.phase=.171
					unit.impulse_left=.0
					pose(unit)
					var reference:=actor.point("eyes")
					for region in ["head","arm","body","leg","shield"]:
						for side in [-1.,1.]:
							Response.start(unit,Vector3(.23*side,1.12,.17),Vector3(.65*side,.0,-.76),region,.94)
							var peak:=.0
							for k in 11:
								pose(unit)
								peak=maxf(peak,reference.distance_to(actor.point("eyes")))
								Response.decay(unit,.035)
							check(peak>.002,region+" reaction")
							check(actor.point("eyes").distance_to(reference)<.00001,"rest after "+region)
	var plan:=Layout.map(1)
	s.setup(1,1,{},plan,30)
	var f:Dictionary=s.foes[0]
	var wall:Rect2=s.space.solids[0]
	f.pos=Vector3(wall.get_center().x,.0,wall.position.y-.09)
	f.yaw=0.
	var chosen:=Response.fall_axis(s.space,f,Vector3.BACK)
	var axis:=Vector3.BACK.rotated(Vector3.UP,chosen)
	check(absf(chosen)>1.4 and s.space.clear(f.pos+axis*.92) and s.space.clear(f.pos-axis*1.03),"wall-aware fall")
	s.player.pos=f.pos+Vector3.FORWARD*1.3
	s.harm(f,360.,260.,"heavy")
	check(f.hp<=0. and f.action=="death" and absf(f.fall_axis)>1.4,"fatal direction")
	actor.setup(f.role,2)
	actor.weapon(f.hand)
	for i in 55:
		pose(f)
		s._fallen(f,1./60.)
	check(f.phase==1. and f.impulse_left==0.,"settled")
	actor.free()
	print("Hit reactions ",count," checks, chest offset ",snappedf(drift,.0001)," minimum boot height ",snappedf(floor_min,.0001)," failures ",failures)
	quit(int(failures>0))
