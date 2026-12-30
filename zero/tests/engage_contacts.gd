## Run the real operator alongside the fixed-step sim. Verify contact at the
## wrist's peak extension and the anchor used by the muzzle effects.
## godot --headless --path game --script ../tests/engage_contacts.gd
extends SceneTree

const Engagement=preload("res://combat/engagement.gd")
const Layout=preload("res://world/layout.gd")
const Pilot=preload("../tests/pilot.gd")
const Operator=preload("res://cast/operator.gd")
var sim:=Engagement.new()
var rig:=Operator.new()
var events:=[]
var blade:Array[float]=[]
var muzzle:Array[float]=[]
var pose_frames:=0
var lateral:=0
var counterstroke:=0
var failed:=0
var count:=0

func _initialize()->void:
	run.call_deferred()

func check(condition:bool,msg:String)->void:
	count+=1
	if condition:return
	failed+=1
	if failed<8:printerr("FAIL ",msg)

func _effect(kind:String,origin:Vector3,_to:Vector3,color:Color)->void:
	if kind=="shot" and color==Engagement.ALLY and sim.player.hand!="knife":
		events.append(["shot",origin])
	elif kind in ["hit","metal"] and (color==Engagement.ALLY or color==Engagement.GOLD) and sim.player.hand=="knife":
		var i:=sim._attack_target
		if i<0 or i>=sim.foes.size():return
		var point:Vector3=sim.foes[i].pos+Engagement.CHEST
		# Extra opponents can be staggered by the broad sweep. The central
		# lock determines the root motion and is the physical contact sample.
		if point.distance_to(origin)<.22:events.append(["knife",origin+Vector3.UP*.095])

func _sample(dt:float)->void:
	var p:=sim.player
	rig.position=p.pos
	rig.rotation.y=p.yaw
	if rig.loadout!=p.hand:rig.weapon(p.hand)
	rig.locomotion(p.stride,p.walk)
	rig.blend_step(dt)
	rig.pose(p.action,p.phase,p.amount,p.pitch)
	pose_frames+=1
	if p.stride.length()>1. and p.action in ["shoot","reload","guard"]:lateral+=1
	if p.action=="slash" and is_equal_approx(p.amount,.82):counterstroke+=1
	var heel:=rig.point("hand_r")
	check(heel.is_finite() and rig.point("eyes").is_finite(),"non-finite operator anchor")
	for event in events:
		if event[0]=="shot" and p.action=="shoot":
			muzzle.append(rig.point("muzzle").distance_to(event[1]))
		elif event[0]=="knife" and p.action in ["slash","heavy","special","finisher"]:
			var near:=Geometry3D.get_closest_point_to_segment(event[1],heel,rig.point("blade"))
			blade.append(near.distance_to(event[1]))
	events.clear()

func run()->void:
	root.add_child(rig)
	rig.setup("hero",0)
	sim.fx.connect(_effect)
	var cases:=[0,3,5,7,10]
	if "full" in OS.get_cmdline_user_args():cases=range(12)
	var dt:=1./30.
	for i in cases:
		var driver:=Pilot.new()
		driver.style=Pilot.Style.GUN if i>=6 else Pilot.Style.KNIFE
		sim.setup(i,1,{},Layout.map(i),349)
		for _frame in 1800:
			driver.step(sim,dt)
			_sample(dt)
			if sim.won or sim.lost:break
		check(sim.won,"contact scenario "+str(i))
	check(lateral>0 and counterstroke>0,"lower body hand-off or alternate cut missing")
	check(blade.size()>30 and muzzle.size()>32,"not enough contacts")
	if not blade.is_empty() and not muzzle.is_empty():
		blade.sort();muzzle.sort()
		var p90:=blade[floori(blade.size()*.9)]
		var p95:=muzzle[floori(muzzle.size()*.95)]
		check(p90<=.38,"blade separation exceeds shoulder radius")
		check(p95<1.30,"tracer attachment exceeds the muzzle binding radius")
		print("Contact samples ",blade.size()," knife p90 ",snappedf(p90,.001),"m, ",muzzle.size()," shots p95 ",snappedf(p95,.001),"m")
	print("Engagement poses ",pose_frames,", checks ",count," failures ",failed)
	rig.free()
	quit(1 if failed else 0)
