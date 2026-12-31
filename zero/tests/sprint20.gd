## godot --headless --path game --script ../tests/sprint20.gd
## Check the rendered grip, the underlying gait, and both control paths.
extends SceneTree
const Rig=preload("res://cast/operator.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const Stage=preload("res://combat/stage.gd")
const Passage=preload("res://world/passage.gd")
const DT:=1./60.
const RUN:={"run":true,"free_sight":true}
const ADS:={"run":true,"aim":true,"free_sight":true}
var checks:=0
var failed:=0
var gap:=.0

func _initialize()->void:run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<12:printerr("FAIL ",note)

func grips(rig:Rig)->void:
	var b:=rig.bones
	var anchor:Vector3=rig._m.SUPPORT if rig.loadout=="pistol" else rig._m._under_rail().origin
	var error:float=(b.weapon*anchor).distance_to(b.hand_l.origin)
	gap=maxf(gap,error)
	check(error<.0002 and b.weapon.is_equal_approx(b.hand_r),"two hands on "+rig.loadout)

func poses()->void:
	var a:=Rig.new()
	root.add_child(a)
	a.setup("hero",2)
	for gun in Arsenal.GUNS:
		a.weapon(gun)
		var lo:=INF
		var hi:=-INF
		for direction in 8:
			var velocity:=Vector2.UP.rotated(direction*PI/4.)*6.9
			for i in 88:
				var t:=i/88.
				a.locomotion(velocity,t)
				a.pose("sprint",t)
				grips(a)
				var b:=a.bones
				var left:Transform3D=b.foot_l
				var right:Transform3D=b.foot_r
				var hip:Transform3D=b.hip
				var wrist:Vector3=b.hand_r.origin
				if direction==0:
					lo=minf(lo,wrist.x)
					hi=maxf(hi,wrist.x)
					check(b.neck.origin.z<hip.origin.z-.17,"forward lean")
					check(wrist.y>hip.origin.y+.18 and wrist.y<b.neck.origin.y-.10,"weapon across chest")
					check(b.muzzle.origin.y<b.neck.origin.y-.15,"no raised muzzle")
				a.pose("carry",t)
				check(hip.is_equal_approx(b.hip) and left.is_equal_approx(b.foot_l) and right.is_equal_approx(b.foot_r),"original leg motion")
		check(hi-lo>.15,"stride drives hands "+gun)
		for side in [-1.,1.]:
			a.shoulder(side)
			a.locomotion(Vector2.UP*6.9,.63)
			a.pose("sprint",.63)
			a.blend_step(DT)
			a.pose("shoot",.0,1.,.19)
			grips(a)
			var bore:Vector3=-a.bones.weapon.basis.z
			check(bore.dot(Vector3.FORWARD.rotated(Vector3.RIGHT,.19))>.9999,"first shot raises bore "+gun)
			check(a._blend_start.is_empty(),"no sprint recoil delay")
			a.pose("sprint",.63)
			a.blend_step(DT)
			a.pose("aim",.7)
			check(not a._blend_start.is_empty(),"blend into ADS")
			for tick in 4:
				a.blend_step(DT)
				a.pose("aim",.7)
				grips(a)
			check(a._blend_start.is_empty(),"ADS raised within five ticks")
	a.free()

func stage_input(cam:Camera3D)->void:
	var stage:=Stage.new()
	root.add_child(stage)
	stage.setup(cam,2,1,{},291,0,true,Callable())
	var s=stage.sim
	var rig:Rig=stage.actors[0]
	for f in s.foes:f.wait=10.
	s.equip("rifle")
	for i in 18:stage.drive(DT,Vector2.UP,Vector2.ZERO,RUN,Vector2.INF)
	var p:Dictionary=s.player
	check(s.manual_aim and p.action=="sprint" and rig._action=="sprint","sprint with locked camera")
	check(p.vel.length()>6.7 and p.stride.length()>6.7 and rig._m.gait.moving,"travel and foot clock")
	check(is_equal_approx(p.walk,p.phase) and rig.point("muzzle").y<1.32,"low carry")
	var held_fov:=cam.fov
	var rounds:int=p.ammo
	s.press("attack")
	stage.drive(DT,Vector2.UP,Vector2.ZERO,RUN,Vector2.INF)
	check(p.action=="shoot" and rig._action=="shoot" and p.ammo==rounds-1,"no trigger latency")
	check(rig.point("muzzle").y>1.32 and s.stats.shot==1,"raised under fire")
	# The normal speed-dependent FOV is still settling at frame 18.
	check(is_zero_approx(stage.scope) and absf(held_fov-cam.fov)<.25,"no optical zoom on hip shot")
	for i in 22:stage.drive(DT,Vector2.UP,Vector2.ZERO,RUN,Vector2.INF)
	check(p.action=="sprint","resume with Shift down")
	for i in 8:stage.drive(DT,Vector2.UP,Vector2.ZERO,ADS,Vector2.INF)
	check(p.action=="aim" and s.aiming and rig.point("muzzle").y>1.32,"ADS wins over sprint")
	s.press("reload")
	stage.drive(DT,Vector2.UP,Vector2.ZERO,RUN,Vector2.INF)
	check(p.action=="reload","do not interrupt reload")
	s.press("dodge")
	stage.drive(DT,Vector2.UP,Vector2.ZERO,RUN,Vector2.INF)
	check(p.action=="slide","slide wins over sprint")
	stage.free()

func passage_input(cam:Camera3D)->void:
	var lane:=Passage.new()
	root.add_child(lane)
	lane.setup(cam,true,0,false,func(_key,_gain,_tone):pass,false,"rifle")
	for frame in 22:lane.advance(DT,Vector2.UP,Vector2.ZERO,true)
	check(lane.actor._action=="sprint" and lane.arms.sim.player.action=="sprint" and lane.actor._m.gait.moving,"corridor sprint")
	lane.arms.press("attack")
	lane.advance(DT,Vector2.UP,Vector2.ZERO,true,RUN)
	check(lane.actor._action=="shoot" and lane.arms.sim.stats.shot==1,"first corridor shot")
	for frame in 22:lane.advance(DT,Vector2.UP,Vector2.ZERO,true,RUN)
	check(lane.actor._action=="sprint","resume on deck")
	for frame in 22:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(lane.actor._action=="carry" and not lane.actor._m.gait.moving,"settle at rest")
	lane.free()

func run()->void:
	poses()
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	stage_input(cam)
	passage_input(cam)
	cam.free()
	print("Sprint20 ",checks," checks, worst grip error %.4f mm, failures "%(gap*1000.),failed)
	quit(1 if failed else 0)
