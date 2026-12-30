## Coverage of camera, pilot contact points, closing speeds and clearance.
## godot --headless --path game --script ../tests/skiff_motion.gd
extends SceneTree
const Launch=preload("res://crossing/skiff.gd")
var errors:=0
var counts:=0
var frames:=0

func _initialize()->void:
	check.call_deferred()

func _ok(state:bool,message:String)->void:
	counts+=1
	if state:return
	if errors<11:push_error(message)
	errors+=1

func _part(boat:Launch,aspect:Vector2,cam:Camera3D,hz:float,quiet:bool=false)->void:
	var elapsed:=.0
	var next:=.0
	var dt:=1./hz
	var yaw:=.0
	var old_dir:=-cam.global_transform.basis.z
	var hip_error:=.0
	var hand_error:=.0
	var wake_error:=.0
	var wake_drawn:=false
	var dry_spray:=false
	var legs:=.0
	var arms:=.0
	var stern:=Vector2(1.,.0)
	var visible:=Vector2(.0,1.)
	var driver:=Vector2(.0,1.)
	var tune:=Vector2(0.,1.)
	var speed:=.0
	var max_pitch:=.0
	var clearance:=100.
	var previous_pos:Vector3=boat.view._hull.position
	var mean:=.0
	var broad:=aspect.aspect()>=1.12
	var ui_scale:=minf(aspect.x/1040.,aspect.y/600.) if broad else minf(aspect.x/600.,aspect.y/925.)
	var bsize:=aspect/ui_scale-Vector2(44.,171. if broad else 257.)
	var field:float=aspect.y/ui_scale
	var cutoff:=field-(88. if broad else 158.)-(65. if broad else 72.)-3.
	if bsize.x<936. and bsize.y>=815.:cutoff-=91.
	cutoff/=field
	while elapsed<102. and not boat.done:
		var before:=boat.stage
		boat.control(Vector2.ZERO,Vector2.ZERO,false,false,true)
		boat.tick(dt)
		var v:=boat.view
		var forward:=-cam.global_transform.basis.z
		if boat.stage==before and boat.stage<3:
			yaw=maxf(yaw,forward.angle_to(old_dir)*hz)
		if boat.gunning() and boat.course>656.:
			var p:=boat.cannon.camera_origin+boat.cannon.aim*43.
			_ok((cam.unproject_position(p)/aspect-Vector2(.5,.5)).length()<.004,"Gun boresight")
		old_dir=forward
		var hull:=v._hull
		if v._spray.visible:
			wake_drawn=true
			var waterline:=Vector3(hull.position.x,0.,hull.position.z)
			wake_error=maxf(wake_error,waterline.distance_to(v._spray.position))
			dry_spray=dry_spray or boat.speed<=.0 or boat.reduced
		if before!=0 or boat.stage==0:speed=maxf(speed,(hull.position-previous_pos).length()*hz)
		previous_pos=hull.position
		max_pitch=maxf(max_pitch,absf(hull.rotation.x))
		var pilot:=v._head
		var person:=cam.unproject_position(pilot.global_position)/aspect
		if boat.stage<3:
			driver.x=maxf(driver.x,person.y)
			driver.y=minf(driver.y,person.y)
		var target:=cam.unproject_position(hull.position)/aspect
		if not boat.done and boat.stage<3:
			visible.x=maxf(visible.x,target.x)
			visible.y=minf(visible.y,target.x)
		if boat.next<boat.GAPS.size() and boat.stage<3:
			for j in 2:
				var bottom:=hull.transform*Vector3(2.*float(j)-1.,.22,2.59)
				var screen:=cam.unproject_position(bottom)/aspect
				stern.x=minf(stern.x,screen.y)
				stern.y=maxf(stern.y,screen.y)
				mean+=.5*screen.y*dt
			var g=boat.GAPS[boat.next]
			if absf(g[0]-boat.course)<4.19:
				var opening:float=g[2]-absf(boat.x-g[1])
				clearance=minf(clearance,opening)
			var center:=v.path(g[0],g[1],2.611)
			if not cam.is_position_behind(center):
				var look:=cam.unproject_position(center)/aspect
				tune.x=maxf(tune.x,look.x)
				tune.y=minf(tune.y,look.x)
		# Endpoint transforms match local steering wheel grips exactly.
		for j in 2:
			var limb:Array=v._limbs[j]
			var leg:MeshInstance3D=limb[0]
			var calf:MeshInstance3D=limb[1]
			var upper:MeshInstance3D=limb[2]
			var lower:MeshInstance3D=limb[3]
			var palm:MeshInstance3D=limb[4]
			var boot:MeshInstance3D=limb[5]
			hip_error=maxf(hip_error,(leg.transform*Vector3.UP-calf.transform*Vector3.UP).length())
			hip_error=maxf(hip_error,(calf.position-boot.position-Vector3.UP*.128).length())
			hand_error=maxf(hand_error,(lower.transform*Vector3.UP-palm.position).length())
			hand_error=maxf(hand_error,(upper.transform*Vector3.UP-lower.position).length())
			arms=maxf(arms,absf(upper.transform.basis.y.length()-.33))
			legs=maxf(legs,absf(leg.transform.basis.y.length()-.418))
		frames+=1
		elapsed+=dt
	_ok(boat.done and boat.mistakes==0,"Pilot navigation")
	_ok(yaw<1.6,"Excess camera slew")
	_ok(speed<27.,"Hull discontinuity")
	_ok(max_pitch<.33,"Hull pitch")
	_ok(clearance>=boat.HULL_RADIUS-.002,"Gap clearance")
	_ok(wake_drawn and wake_error<.0001 and not dry_spray,"Spray detached from the moving waterline")
	_ok(hand_error<.00001 and hip_error<.00001,"Joint disconnection")
	_ok(arms<.024 and legs<.018,"Overextended limbs")
	_ok(driver.x<.64 and driver.y>.04,"Pilot outside frame")
	_ok(visible.y>.16 and visible.x<.84,"Offscreen helm")
	if not quiet:
		print("Motion ",aspect," heading speed %.3f rad/s peak %.2f m/s max pitch %.3f, arm %.5f leg %.5f m, drive "%[yaw,speed,max_pitch,arms,legs],visible," head ",driver," stern ",stern," mean %.3f cutoff %.3f | target "%[mean/elapsed,cutoff],tune," clearance ",clearance)

func check()->void:
	var viewport:=SubViewport.new()
	root.add_child(viewport)
	var camera:=Camera3D.new()
	viewport.add_child(camera)
	for dims:Vector2 in [Vector2(844,390),Vector2(1280,720),Vector2(390,844),Vector2(768,768),Vector2(390,530),Vector2(1600,980)]:
		viewport.size=Vector2i(dims)
		var boat:=Launch.new()
		viewport.add_child(boat)
		boat.setup(camera,0,0,1)
		_part(boat,dims,camera,20.)
		boat.free()
	viewport.free()
	print("Motion ",frames," frames · ",counts," checks · ",errors," errors")
	quit(0 if errors==0 else 1)
