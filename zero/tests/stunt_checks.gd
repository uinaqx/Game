## Deterministic rig tests for the fixed-step combat timings. Run with
## godot --headless --path game --script ../tests/stunt_checks.gd
extends SceneTree

const Rig=preload("res://cast/operator.gd")
const Sight=preload("res://cast/op_sight.gd")
const FIREARMS:=["rifle","pistol"]
const MOMENTS:={"slash":[.34],"heavy":[.51],"special":[.268,.653],"finisher":[.274,.551,.779]}

var actor:=Rig.new()
var checks:=0
var failures:=0
var grip_error:=.0
var eye_error:=.0
var sight_error:=.0
var cut_error:=.0
var mag_error:=.0
var worst_swing:=.0
var worst_toe_drift:=.0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:printerr("FAIL ",label)

func contact(gun:String)->void:
	var support:=Vector3(.0,.017,-.245) if gun=="rifle" else Vector3(-.019,-.017,-.027)
	var socket:Vector3=actor.bones.weapon*support
	grip_error=maxf(grip_error,actor.point("hand_l").distance_to(socket))

func sights(gun:String)->void:
	actor.weapon(gun)
	var height:=.149 if gun=="rifle" else .089
	for step in 31:
		var pitch:=lerpf(-1.45,1.45,step/30.)
		var bore:=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch)
		var expected:=Sight.muzzle(gun,pitch)
		actor.pose("aim",.54,1.,pitch)
		var local:Vector3=actor.bones.weapon.affine_inverse()*(actor.bones.head*Vector3(.068,.105,-.1505))
		eye_error=maxf(eye_error,Vector2(local.x,local.y-height).length())
		check(local.z>.13,"optic clearance")
		contact(gun)
		for weight in [.65,1.]:
			actor.pose("shoot",.0,weight,pitch)
			sight_error=maxf(sight_error,actor.point("muzzle").distance_to(expected))
			check(bore.distance_to(-actor.bones.weapon.basis.z)<.00005,"bore direction")
			var stock:Vector3=actor.bones.weapon*Sight.BUTT
			for t in [.0,.104,.174,.34,.6,.793,1.]:
				actor.pose("shoot",t,weight,pitch)
				contact(gun)
				var rise:float=(-actor.bones.weapon.basis.z).dot(Vector3.UP.rotated(Vector3.RIGHT,pitch))
				if gun=="rifle":check(stock.distance_to(actor.bones.weapon*Sight.BUTT)<.032,"stock pivot")
				if t==.104:check(actor._m.slide.origin.z>.036,"bolt travel")
				if t==.174:check(rise>(.055 if gun=="rifle" else .17),"muzzle lift")
				if t==.793:check(rise<-.002,"recovery")
				if t==1.:check(actor.point("muzzle").distance_to(expected)<.00005,"reacquire")

func magazines(gun:String)->void:
	actor.weapon(gun)
	var pivot:=Vector3(.0,-.083,-.113) if gun=="rifle" else Vector3(.0,-.071,.01)
	for k in 101:
		var t:=k*.01
		actor.pose("reload",t)
		if t>=.19 and t<=.71:
			var grab:Vector3=actor.bones.magazine*(pivot+Vector3(-.003,-.003,-.007))
			mag_error=maxf(mag_error,actor.point("hand_l").distance_to(grab))
		if t<=.22 or t>=.72:
			check(actor.bones.magazine.origin.distance_to(actor.point("weapon"))<.0001,"seated magazine")
		if k==29 or k==65:
			check(absf(actor._m.mag.origin.x)<.0001 and actor._m.mag.origin.y<-.049,"well extraction")
		if k==47:
			check(actor.point("hand_l").distance_to(actor.point("hip"))<.29,"belt exchange")
		if k==81 and gun=="rifle":check(actor._m.slide.origin.z>.032,"bolt catch")
		if k==86 and gun=="pistol":check(actor._m.slide.origin.z>.035,"rack slide")
		if k==100:
			contact(gun)
			check(actor._m.slide.origin.is_zero_approx(),"slide seated")
	for name in ["aim","shoot","guard","parry","dodge","hurt","charge","hesitate"]:
		for k in 61:
			actor.pose(name,k/60.)
			contact(gun)

func interrupted(gun:String)->void:
	actor.setup("hero",2)
	actor.weapon(gun)
	var pivot:=Vector3(.0,-.083,-.113) if gun=="rifle" else Vector3(.0,-.071,.01)
	var dt:=1./60.
	for empty in [false,true]:
		actor.magazine(empty,.0)
		actor.pose("shoot",.0)
		check(actor._m.slide.origin.z==.0,"fire from battery")
		for t in [.104,.52,1.]:
			actor.pose("shoot",t)
			check((actor._m.slide.origin.z>.035)==(empty or t==.104),"open on final round")
		for k in 101:
			var t:=k*.01
			actor.pose("reload",t)
			if t<=.22:check(actor._m.mag.origin.length()<.0001,"early tactical cancel")
			if t<=.8:
				check((actor._m.slide.origin.z>.035)==empty,"tactical reload skips cycling")
			if t>=.93:check(absf(actor._m.slide.origin.z)<.001,"chamber closed")
		for cancel in ["dodge","guard","hurt"]:
			actor.magazine(empty,.0)
			actor.pose("reload",.391)
			actor.magazine(empty,.391)
			for i in 30:
				actor.blend_step(dt)
				if i<22:actor.pose(cancel,i/22.)
				else:actor.pose("reload",.391+(i-22)*dt)
				var at:Vector3=actor.bones.magazine*(pivot+Vector3(-.003,-.003,-.007))
				check(actor.point("hand_l").distance_to(at)<.001,"banked magazine "+cancel)
				check(actor._m.mag.origin.length()>.06,"no reappearance in well")
			actor.pose("reload",1.)
			check(actor._m.mag.origin.length()<.0001,"resumed reload")
	actor.setup("hero",2)

func moving(gun:String)->void:
	actor.weapon(gun)
	for d in 8:
		var travel:=Vector2.from_angle(TAU*d/8.)*3.91
		for k in 37:
			var phase:=k/36.
			actor.locomotion(travel,phase)
			actor.pose("shoot",phase,1.,.36*sin(d))
			contact(gun)
			if gun=="rifle":
				actor.pose("run",phase)
				contact(gun)
	actor.locomotion(Vector2.ZERO,.0)

func swaps()->void:
	actor.setup("hero",2)
	for pair in [["knife","rifle"],["rifle","knife"],["knife","pistol"],["pistol","rifle"]]:
		actor.weapon(pair[0])
		actor.pose("idle",.0)
		actor.weapon(pair[1])
		var passed:=false
		var previous:=actor.point("hand_r")
		for i in 30:
			actor.blend_step(1./120.)
			actor.pose("idle",.0)
			var hand:=actor.point("hand_r")
			check(hand.distance_to(previous)<.098,"swap continuity")
			if not passed and actor._gun.mesh==load(Rig.WEAPONS[pair[1]]):
				check(hand.y<1.023 and hand.x>.221,"belt hand-off")
				passed=true
			previous=hand
		check(passed,"swap completed")
	actor.weapon("knife")
	actor.pose("idle",.0)
	actor.weapon("pistol")
	actor.blend_step(.021)
	actor.pose("aim",.0)
	actor.blend_step(1./60.)
	actor.pose("shoot",.0,1.,.2)
	check(actor._gun.mesh==load(Rig.WEAPONS.pistol) and actor.point("muzzle").distance_to(Sight.muzzle("pistol",.2))<.0001,"cancel into fire")

func blades()->void:
	actor.setup("hero",2)
	actor.weapon("knife")
	for move in MOMENTS:
		for amount in ([.82,1.] if move=="slash" else [1.]):
			var previous:=Vector3.INF
			var planted:=Vector3.INF
			for i in 301:
				actor.pose(move,i/300.,amount)
				var tip:=actor.point("blade")
				if previous.is_finite():worst_swing=maxf(worst_swing,tip.distance_to(previous))
				previous=tip
				var forearm:=actor.point("wrist_r")-actor.point("elbow_r")
				check(forearm.angle_to(-actor.bones.hand_r.basis.z)<deg_to_rad(78.),"wrist bend "+move)
				var toe:Vector3=actor.bones.foot_r*Vector3(.0,-.084,-.191)
				check(toe.y>-.001 and toe.y<.006,"toe contact")
				if i==0:planted=toe
				worst_toe_drift=maxf(worst_toe_drift,toe.distance_to(planted))
			for t in MOMENTS[move]:
				actor.pose(move,t,amount)
				var target:=Vector3(.209,1.345,-1.08)
				var hit:=Geometry3D.get_closest_point_to_segment(target,actor.point("hand_r"),actor.point("blade"))
				cut_error=maxf(cut_error,hit.distance_to(target))

func cover()->void:
	actor.setup("guard",1)
	actor.weapon("rifle")
	for side in [-1.,.0,1.]:
		for k in 51:
			actor.pose("cover",k/50.,side)
			contact("rifle")
			var plate:Vector3=actor.bones.knee_r*Vector3(.0,.0,-.113)
			check(plate.y>-.003,"knee clearance")
			if k==50:check(absf(actor.point("eyes").y-1.013)<.064,"crouch")
	actor.setup("heavy",1)
	actor.shield(true)
	for w in ["knife","pistol"]:
		actor.weapon(w)
		for action in ["idle","guard","charge"]:
			for t in [.0,.31,.73,1.]:
				actor.pose(action,t)
				var eye:Vector3=actor.bones.shield*Vector3(.0,.249,-.13)
				check(absf(eye.y-actor.point("eyes").y)<.036,"shield sight")
				var inv:Transform3D=actor.bones.shield.affine_inverse()
				var from:Vector3=inv*actor.point("eyes")
				var ray:Vector3=inv.basis*(-actor.bones.head.basis.z)
				var slot:=from+ray*((-.13-from.z)/ray.z)
				check(absf(slot.x)<.09 and absf(slot.y-.249)<.038,"shield viewing slot")
				var tip:Vector3=inv*actor.point("blade" if w=="knife" else "muzzle")
				check(absf(tip.x)>.278 or tip.z>-.058,"equipment behind shield")

func equipment_floor()->void:
	# Equipment uses separate high and low meshes. Sample their actual
	# rest vertices after the magazine and slide have returned to neutral.
	for quality in [0,2]:
		actor.setup("heavy",quality)
		for piece in ["rifle","knife","pistol","shield"]:
			var shield:bool=piece=="shield"
			actor.shield(shield)
			actor.weapon("pistol" if shield else piece)
			var mesh:Mesh=actor._shield.mesh if shield else actor._gun.mesh
			var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for phase in [.0,.4,.55,.7,.79,.88,1.]:
				actor.pose("death",phase)
				var pose:Transform3D=actor.bones.shield if shield else actor.bones.weapon
				var lowest:=2.
				for v in vertices:lowest=minf(lowest,(pose*v).y)
				check(lowest>=-.006,piece+" ground penetration")
				if phase==1.:check(lowest<.026,piece+" suspended above ground")

func run()->void:
	root.add_child(actor)
	actor.setup("hero",2)
	for gun in FIREARMS:
		sights(gun)
		magazines(gun)
		moving(gun)
		interrupted(gun)
	swaps()
	blades()
	cover()
	equipment_floor()
	check(grip_error<.001,"support contact")
	check(eye_error<.0002,"dominant eye sightline")
	check(sight_error<.0001,"shared muzzle")
	check(mag_error<.0005,"hand on magazine")
	check(cut_error<.055,"knife reaches target")
	check(worst_toe_drift<.003,"rear toe remains planted")
	check(worst_swing<.055,"continuous blade arc")
	print("Combat rig ",checks," checks, worst errors in mm — grip %.3f, eye %.3f, muzzle %.3f, magazine %.3f, blade %.2f, peak arc step %.2f. Failures "%[grip_error*1000.,eye_error*1000.,sight_error*1000.,mag_error*1000.,cut_error*1000.,worst_swing*1000.],failures)
	actor.free()
	quit(1 if failures else 0)
