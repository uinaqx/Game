## Sample the actual officer and prop transforms at 60 Hz. No renderer,
## physics step or animation history is needed, including when seeking.
## godot --headless --path game --script ../tests/cab_arms.gd
extends SceneTree

const Cabin=preload("res://shots/cabin.gd")
const FPS:=60
var camera:Camera3D
var stage:Cabin
var failed:=0
var frames:=0
var max_wrist:=.0
var max_bend:=.0
var last:Dictionary={}
var key:=""
var sec:=.0
var matched:Dictionary={}

func _initialize()->void:run.call_deferred()

func check(ok:bool,why:String)->void:
	if ok:return
	if failed<12:print("FAIL ",key," ",sec," ",why)
	failed+=1

func sample_arm(side:String)->void:
	var actor:=stage.other
	var a:Vector3=actor.point("shoulder_"+side)
	var b:Vector3=actor.point("elbow_"+side)
	var c:Vector3=actor.point("wrist_"+side)
	var palm:=stage._anchor(actor,"hand_"+side)
	var fore:=(c-b).normalized()
	var wrist:=rad_to_deg(fore.angle_to(-palm.basis.z))
	var bend:=rad_to_deg(fore.angle_to((b-a).normalized()))
	max_wrist=maxf(wrist,max_wrist)
	max_bend=maxf(max_bend,bend)
	check(absf(a.distance_to(b)-actor.UPPER_ARM)<.0001 and absf(c.distance_to(b)-actor.LOWER_ARM)<.0001,"arm length "+side)
	check(wrist<39. and absf(fore.dot(palm.basis.y))<.54,"wrist "+side)
	check(bend>11. and bend<142.,"elbow "+side)
	if last.has(side):
		var prev:Array=last[side]
		var axis:Basis=prev[2]
		check(b.distance_to(prev[0])<.066,"elbow jumped "+side)
		check(c.distance_to(prev[1])<.048,"wrist jumped "+side)
		check(palm.basis.get_rotation_quaternion().angle_to(axis.get_rotation_quaternion())<.181,"wrist snapped "+side)
	last[side]=[b,c,palm.basis]
	# Test the sleeve centreline against both faces, even outside the
	# cropped frame, so a changed angle cannot conceal an intersection.
	for who in [stage.other,stage.hero]:
		var head:Transform3D=stage._anchor(who,"head").affine_inverse()
		for j in range(1,10):
			var p:=head*(a.lerp(b,j*.2) if j<5 else b.lerp(c,(j-5)*.2))
			var gap:=p-Vector3(0.,.137,0.)
			var margin:=gap.abs()-Vector3(.151,.129,.144)
			check(margin.clamp(Vector3.ZERO,Vector3.ONE).length()>.065,"sleeve inside "+who.role+" face")

func sample(id:String,span:float,repeat:bool)->void:
	key=id
	var waking:=id in ["awake","awake2"]
	for i in roundi(span*FPS)+1:
		sec=float(i)/FPS
		stage.frame(key,sec,sec/span,"",.0)
		frames+=1
		for side in ["l","r"]:sample_arm(side)
		var shell:=stage._helmet.global_transform
		var hand:=stage._anchor(stage.other,"hand_l")
		var guide:=[camera.global_transform,camera.fov,shell,stage._anchor(stage.hero,"eyes"),hand,stage._anchor(stage.other,"hand_r")]
		if waking or sec<=1.44:
			var index:=i if waking else i+1000
			if repeat:
				for k in guide.size():
					if k==1:check(is_equal_approx(guide[k],matched[index][k]),"paired FOV")
					else:check(guide[k].is_equal_approx(matched[index][k]),"paired action "+str(k))
			else:matched[index]=guide
		if waking:
			if i==roundi(span*FPS):last.at_cut=guide
			continue
		if i==0:
			for k in guide.size():
				if k==1:check(is_equal_approx(guide[k],last.at_cut[k]),"lens jumped")
				else:check(guide[k].is_equal_approx(last.at_cut[k]),"cut discontinuity "+str(k))
		if sec<=1.44:
			var rail:=shell*Cabin.SHELL_HANDLE
			check((hand*Cabin.RAIL_OFFSET).distance_to(rail)<.0001,"hand missed rail")
			check((hand.basis.y+shell.basis.z).length()<.001,"palm twisted on rail")
			if sec<.45:check(stage.other.point("hand_r").distance_to(shell*Cabin.SHELL_RIM)<.0001,"missed front latch")
			# Until the far ear is outside the hairline, the shell must
			# travel along the head axis or already be above the crown.
			var local:=stage._anchor(stage.hero,"head").affine_inverse()*shell
			var ear:=local*Vector3(-.189,-.099,-.049)
			if local.origin.x>.025 and ear.x<.165:check(ear.y>.303,"ear crossed hair")
		else:
			check(shell.is_equal_approx(Cabin.TRAY),"tray drift")
		if repeat and sec>3.19:
			var grip:=stage._anchor(stage.other,"hand_r")
			var cup:=stage._glass.global_transform
			check(cup.basis.y.is_equal_approx(Vector3.UP),"rim tilted")
			check((grip*(-Cabin.CUP_OFFSET)).distance_to(cup.origin)<.0001,"cup slipped")
			check(stage._glass.get_child(0).global_position.y>.872,"through cup stand")

func run()->void:
	camera=Camera3D.new()
	root.add_child(camera)
	camera.current=true
	for repeat in [false,true]:
		stage=Cabin.new()
		root.add_child(stage)
		stage.setup(camera,3,false,"repeat" if repeat else "wake")
		last.clear()
		sample("awake2" if repeat else "awake",3.15,repeat)
		sample("water" if repeat else "helmet",5.1 if repeat else 3.65,repeat)
		stage.free()
	print("Cabin arms: ",frames," frames, peak wrist %.1f°, elbow %.1f°, "%[max_wrist,max_bend],failed," failures")
	quit(int(failed>0))
