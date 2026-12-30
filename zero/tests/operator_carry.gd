## Run the same actor as the third-person stage, without combat or a camera.
## godot --headless --path game --script ../tests/operator_carry.gd
extends SceneTree

const Cast=preload("res://cast/operator.gd")
const Sight=preload("res://cast/op_sight.gd")
const Gait=preload("res://cast/op_gait.gd")
var actor:=Cast.new()
var checks:=0
var errors:=0
var grip_error:=.0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if ok:return
	if errors<10:printerr("FAIL ",actor.loadout," ",actor._action," ",actor._progress," ",note)
	errors+=1

func grips()->void:
	if actor.loadout not in ["rifle","pistol"]:return
	var support:=Vector3(.0,.017,-.245) if actor.loadout=="rifle" else Vector3(-.019,-.017,-.027)
	var target:Vector3=actor.bones.weapon*support
	var gap:=target.distance_to(actor.bones.hand_l.origin)
	grip_error=maxf(grip_error,gap)
	check(gap<.0002,"support hand left the grip")
	check(actor.bones.hand_r.is_equal_approx(actor.bones.weapon),"trigger hand")

func low()->void:
	grips()
	check(actor.bones.weapon.basis.z.y>.2,"muzzle down")
	check(actor.bones.hand_r.origin.y<actor.bones.hip.origin.y+.351,"below shoulder")

func carry()->void:
	for velocity:Vector2 in [Vector2.ZERO,Vector2.UP*1.35,Vector2.UP*4.8,Vector2.UP*8.08,
			Vector2.RIGHT*4.3,Vector2(-3.,-3.),Vector2.DOWN*3.84]:
		for i in 32:
			var t:=i/32.
			actor.locomotion(velocity,t)
			actor.pose("carry",t,1.,cos(t*TAU))
			low()
			# The upper-body layer must leave the measured gait untouched.
			var left:Transform3D=actor.bones.foot_l
			var right:Transform3D=actor.bones.foot_r
			actor.pose("idle" if velocity.is_zero_approx() else "run",t)
			check(left.is_equal_approx(actor.bones.foot_l) and right.is_equal_approx(actor.bones.foot_r),"stride")
	actor.locomotion(Vector2.ZERO,.0)
	for shoulder in [-1.,1.]:
		actor.shoulder(shoulder)
		for pitch in [-1.2,.0,1.2]:
			actor.pose("carry",.12,1.,pitch)
			actor.blend_step(1./120.)
			actor.pose("shoot",.0,1.,pitch)
			grips()
			var muzzle:=Sight.muzzle(actor.loadout,pitch,shoulder)
			check(actor.point("muzzle").distance_to(muzzle)<.0002,"instant bore alignment")
			for frame in 10:
				actor.blend_step(1./60.)
				actor.pose("carry",.15+frame*.01,1.,pitch)
				grips()
				if frame==0:check(actor.point("muzzle").distance_to(muzzle)<.11,"lower gradually")
			low()

func interrupt_reload()->void:
	actor.magazine(true,.48)
	actor.pose("reload",.48)
	for i in 39:
		actor.blend_step(1./60.)
		if i==38:actor.pose("reload",.48)
		else:actor.pose("slide",i/37.)
		var grip:Transform3D=actor.bones.magazine*Transform3D(Basis.IDENTITY,actor._m._mag_pivot())*actor._m._mag_grip()
		check(grip.origin.distance_to(actor.point("hand_l"))<.0002,"interrupted reload keeps the detached magazine")
	actor.magazine(false,.0)

func slide()->void:
	var last:=Vector3.INF
	for i in 121:
		var t:=i/120.
		actor.pose("slide",t)
		grips()
		var hip:=actor.point("hip")
		if last.is_finite():check(hip.distance_to(last)<.032,"smooth drop")
		last=hip
		if t>=.34 and t<=.61:
			check(hip.y<.14 and actor.point("head").z>hip.z+.125,"reclining glide")
			check(actor.point("foot_l").z<hip.z-.82 and actor.point("foot_r").z<hip.z-.38,"feet first")
			check(actor.point("knee_r").y>actor.point("knee_l").y+.05,"bent trailing knee")
			check(-actor.bones.head.basis.z.dot(Vector3.FORWARD)>.98,"facing ahead")
		for side in ["_l","_r"]:
			var f:Transform3D=actor.bones["foot"+side]
			var sole:=minf((f*Vector3(0,-.084,.088)).y,(f*Vector3(0,-.084,-.19)).y)
			check(sole>-.0002 and (sole<.004 or (side=="_l" and t<.31)),"boot contact")
			var knee:=actor.point("knee"+side)
			var near:=Geometry3D.get_closest_point_to_segment(knee,actor.point("elbow"+side),actor.point("wrist"+side))
			check(near.distance_to(knee)>.135,"forearm and knee clearance")
	check(last.y>.9,"recovery")
	actor.pose("dodge",.5)
	check(actor.point("hip").y>.56 and actor.point("foot_r").z>.25,"lateral dodge remains a step")

func transition()->void:
	var v:=Vector2.UP*7.2
	var t:=.0
	var dt:=1./60.
	actor.locomotion(v,t)
	actor.pose("carry",t)
	for i in 72:
		t=fposmod(t+Gait.cadence(v)*dt,1.)
		actor.position.z+=v.y*dt
		actor.locomotion(v,t)
		actor.blend_step(dt)
		if i>=12 and i<50:actor.pose("slide",(i-12)/37.)
		else:actor.pose("carry",t)
		grips()
		if i>=62:check(actor._m.gait.moving,"resumed running")
	actor.position=Vector3.ZERO
	actor.locomotion(Vector2.ZERO,.0)

func run()->void:
	root.add_child(actor)
	for tier in [0,2]:
		actor.setup("hero",tier)
		for weapon in ["rifle","pistol","knife","none"]:
			actor.weapon(weapon)
			if weapon in ["rifle","pistol"]:
				carry()
				interrupt_reload()
			slide()
			transition()
	print("Carry and slide ",checks," checks, peak support error %.4f mm, failures "%(grip_error*1000.),errors)
	quit(int(errors>0))
