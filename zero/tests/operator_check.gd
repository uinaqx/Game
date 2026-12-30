## Deterministic actor checks. No game state, timer or rendering required.
## godot --headless --path game --script ../tests/operator_check.gd
extends SceneTree
const Op=preload("res://cast/operator.gd")
const FIELD:=["hero","chief","guard","heavy"]
const MOVE:=["idle","run","back","strafe_l","strafe_r","jump","fall","land","aim","shoot","reload","guard","parry","dodge","slash","heavy","special","finisher","hurt","death","hesitate","down"]
const SHOTS:=["kneel","sit","stand","clap","offer","reach","hold_up","cradle","collapse","embraced"]
const KEYS:=["head","eyes","chest","hand_l","hand_r","muzzle","hip","blade","neck","foot_l","foot_r","knee_l","knee_r"]
var actor
var count:=0
var samples:=0
var errors:=0
var worst_slip:=.0
var floor_min:Dictionary={}
var floor_peak:Dictionary={}

func _initialize()->void:
	start.call_deferred()

func check(ok:bool,note:String)->void:
	count+=1
	if not ok:
		errors+=1
		if errors<12:print("FAILED ",note)

func frame(name:String,t:float,a:float=1.,pitch:float=.0)->void:
	actor.pose(name,t,a,pitch,.38)
	samples+=1
	for key in KEYS:
		check(actor.point(key).is_finite(),name+" "+key)
	for entry in actor._rig:
		check(entry.is_finite() and absf(entry.basis.determinant()-1.)<.001,name+" orthogonal")
	for side in ["_l","_r"]:
		var a0:Transform3D=actor.bones["shoulder"+side]
		var a1:Transform3D=actor.bones["elbow"+side]
		var a2:Transform3D=actor.bones["wrist"+side]
		var k:Transform3D=actor.bones["knee"+side]
		var f:Transform3D=actor.bones["foot"+side]
		var scale:float=actor._character_scale
		check(absf(a0.origin.distance_to(a1.origin)-Op.UPPER_ARM*scale)<.0002,"upper arm length")
		check(absf(a1.origin.distance_to(a2.origin)-Op.LOWER_ARM*scale)<.0002,"forearm length")
		check(absf(k.origin.distance_to(f.origin)-Op.SHIN*scale)<.0002,"tibia length")
		var sole:=minf((f*Vector3(0,-Op.ANKLE,-.19)).y,(f*Vector3(0,-Op.ANKLE,.087)).y)
		floor_min[name]=minf(.0+floor_min.get(name,0.),sole)
		floor_peak[name]=maxf(.0+floor_peak.get(name,.0),sole)
	check(actor._skin.size()==Op.INDEX.size()*3,"packed rows")
	check(actor.face!=null and actor.face.transform.is_equal_approx(actor.bones.head),"head alignment")
	check(actor._gun.visible==(actor.loadout!="none"),"weapon presence")
	var led:Vector3=actor.point("blade")-actor.point("hand_r")
	check(absf(led.length()-.271*actor._character_scale)<.00004,"blade anchor")

func roster()->void:
	for level in [0,1,2]:
		for role in Op.BODIES:
			actor.setup(role,level)
			for weapon in (["none","knife","pistol","rifle"] if role in FIELD else ["none"]):
				actor.weapon(weapon)
				actor.shield(role=="heavy" and weapon=="knife")
				var names:Array=MOVE if role in FIELD else []
				if role not in FIELD or weapon=="none":names=names+SHOTS
				for n in names:
					for q in [.0,.17,.35,.64,.81,1.]:
						frame(n,q)
			check(actor.quality==level,"quality")
			if role in FIELD:
				var full:int=load(Op.BODIES[role]).surface_get_array_index_len(0)
				var low:int=load(Op.LOW_BODIES[role]).surface_get_array_index_len(0)
				check(low<full*.5,"mobile triangles")

func contacts()->void:
	actor.setup("hero",2)
	actor.weapon("knife")
	actor.position=Vector3(-2.,.11,.71)
	actor.rotation.y=.9
	var spec:Transform3D=actor.global_transform*Transform3D(Basis.IDENTITY,Vector3(-.18,1.22,-.45))
	actor.grip(true,spec,.91)
	frame("stand",.41)
	check(actor.point("hand_l").distance_to(spec.origin)<.0005,"custom hand in world")
	actor.release_grip(true)
	actor.transform=Transform3D.IDENTITY
	for name in ["slash","heavy","special","finisher"]:
		var x:float={"slash":.34,"heavy":.51,"special":.28,"finisher":.30}[name]
		frame(name,x)
		var apex:Vector3=actor.point("blade")
		check(apex.z<-.71,name+" reaches forward")
		frame("idle",.3)
		actor.blend_step(1./120.)
		frame(name,x)
		check(actor.point("blade").distance_to(apex)<.001,"contact preserved through interpolation")
	for side in [0,1]:
		var prev:=Vector3.INF
		for step in 31:
			var p:=step*.004
			actor.position.z=-p*2.6
			actor.locomotion(Vector2(0,-5.),p+side*.5)
			frame("shoot",.135)
			var sole:Vector3=actor.point("foot_r" if side==1 else "foot_l")
			if prev.is_finite():worst_slip=maxf(worst_slip,sole.distance_to(prev))
			prev=sole
	actor.position=Vector3.ZERO
	actor.locomotion(Vector2.ZERO,.0)
	check(worst_slip<.004,"ground slip")
	actor.setup("heavy",0)
	actor.weapon("knife")
	actor.shield(true)
	for pose in ["guard","idle"]:
		frame(pose,.0)
		var shield_eye:Vector3=actor.global_transform*actor.bones.shield*Vector3(.0,.249,-.13)
		check(absf(shield_eye.y-actor.point("eyes").y)<.052,"shield sightline "+pose)
	actor.setup("doctor",1)
	actor.cutline=.31
	actor.reveal_from=-.2
	actor.stain=.8
	frame("down",1.)
	check(is_equal_approx(actor.face.cutline,.31) and is_equal_approx(actor.face.reveal_from,-.2),"surface wipe")
	var foot:Vector3=actor.point("foot_l")
	var eye:Vector3=actor.point("eyes")
	frame("embraced",1.)
	check(actor.point("foot_l").distance_to(foot)<.001,"embrace locks feet")
	check(actor.point("eyes").y>eye.y+.3,"embrace lifts head")

func continuity()->void:
	for role in ["hero","heavy","doctor"]:
		actor.setup(role,1)
		actor.weapon("none")
		actor.shield(false)
		for i in 121:
			var f:=i/120.
			frame("kneel",.0,f)
			frame("collapse",f)
			frame("embraced",f)
		frame("down",1.)
		var eye:Vector3=actor.point("eyes")
		frame("collapse",1.)
		check(actor.point("eyes").distance_to(eye)<.001,"collapsed endpoint")
		frame("embraced",.0)
		check(actor.point("eyes").distance_to(eye)<.001,"embrace continuity")
	for key in floor_min:
		check(floor_min[key]>-.006,key+" sole through floor")

func transitions()->void:
	actor.free()
	actor=Op.new()
	root.add_child(actor)
	actor.setup("hero",1)
	for item in ["rifle","pistol","knife"]:
		actor.weapon(item)
		for j in 16:
			var velocity:=Vector2.from_angle(j*TAU/16.)*(4.86-.15*float(j))
			for n in ["run","shoot","reload","guard","aim","dodge","idle","jump","fall","land","hold_up"]:
				for i in 8:
					actor.blend_step(1./60.)
					actor.locomotion(velocity,float(i)/8.)
					frame(n,float(i)/7.,1.,.39*sin(j))
	print("Operator checks ",count,", poses ",samples,", slip per .004 cycle %.3f mm"%(worst_slip*1000.),", failures ",errors)

func start()->void:
	actor=Op.new()
	root.add_child(actor)
	roster()
	contacts()
	continuity()
	transitions()
	if "floor" in OS.get_cmdline_user_args():
		for action in floor_min:
			print("%s %.4f %.4f"%[action,floor_min[action],floor_peak[action]])
	quit(1 if errors else 0)
