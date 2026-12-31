## Mounted heavy weapons, aim stability and reduced motion.
## godot --headless --path game -s ../tests/deck20.gd
extends SceneTree
const Boat=preload("res://crossing/skiff.gd")
var checks:=0
var failures:=0
var max_error:=.0
var camera:Camera3D
var viewport:SubViewport

func _initialize()->void:
	_run.call_deferred()

func _ok(value:bool,msg:String)->void:
	checks+=1
	if value:return
	if failures<10:push_error(msg)
	failures+=1

func _centre(b:Boat)->void:
	var shot:Vector3=b.cannon._trace().at
	var miss:=camera.unproject_position(shot)-Vector2(viewport.size)*.5
	max_error=maxf(max_error,miss.length())
	_ok(miss.length()<.075,"The actual hit point drifted away from the reticle")

func _step(b:Boat,dt:float,shoot:bool=false,scope:bool=false)->void:
	b.control(Vector2.ZERO,Vector2(52.*dt,-31.*dt),shoot,scope)
	b.tick(dt)
	_centre(b)

func _at_rate(hz:int,detail:int)->void:
	var dt:=1./hz
	var b:=Boat.new()
	viewport.add_child(b)
	b.setup(camera,0,3,detail)
	var s=b.view._station
	var d=b.cannon
	_centre(b)
	_ok(s._barrel_lip.distance_to(d.muzzle)<.0002,"Machine gun muzzle socket")
	_step(b,dt,true)
	_ok(d.shots==1 and d.mg_age==.0 and d.rocket_age==1.,"First shot did not start its own clock")
	_ok(s._mg_pulse>.5 and s._barrel.position.z>.056 and s._tube.position.z==.0,"First machine gun impulse")
	_ok(s._fx._lit and s._fx._light.get_surface_count()==1,"Batched muzzle light")
	var spill:Vector4=s._steel.get_shader_parameter(&"flash")
	_ok(spill.w>.95 and Vector3(spill.x,spill.y,spill.z).distance_to(s._barrel_lip)<.0002,"Machine gun lighting socket")
	var cam:=camera.global_transform
	var pose:Transform3D=s._barrel.global_transform
	b.view.update(b,.0)
	_ok(cam.is_equal_approx(camera.global_transform) and pose.is_equal_approx(s._barrel.global_transform),"Frozen shot pose")
	var cases:=0
	var cycle:=.0
	for i in ceili(.68*hz):
		_step(b,dt,true,i>hz*.3)
		cycle=maxf(cycle,s._extractor.position.z)
		var visible:=0
		for shell in s._cases:
			if shell.visible:visible+=1
		cases=maxi(visible,cases)
		_ok(absf(s._cant)<.022,"Belt fire roll is bounded")
	_ok(cases>=4 and s._cases.size()==6 and cycle>.04,"Continuous ejection and extractor stroke")
	for i in ceili(.57*hz):_step(b,dt)
	_ok(s._mg_pulse==.0 and s._camera_back==.0 and s._feed.position.is_zero_approx(),"Return to battery")
	for shell in s._cases:_ok(not shell.visible,"Casings expire")
	b.input("swap")
	_step(b,dt)
	_ok(s._tube_lip.distance_to(d.muzzle)<.0002,"Rocket muzzle socket")
	_step(b,dt,true)
	var kick:float=s._rocket_pulse
	_ok(d.fired_rockets==1 and d.cd==d.REARM and d.rocket_age==.0,"Rocket trigger and cooldown")
	spill=s._steel.get_shader_parameter(&"flash")
	_ok(spill.w>1.45 and Vector3(spill.x,spill.y,spill.z).distance_to(s._tube_lip)<.0002,"Launcher lighting socket")
	for surface in [b.view._paint,b.view._water,b.view._finish]:
		_ok(surface.get_shader_parameter(&"muzzle")==spill,"Hull and wake share the muzzle")
	for i in ceili(.045*hz):
		_step(b,dt,true)
		kick=maxf(kick,s._rocket_pulse)
		_ok(s._tube.position.z>.0 and s._barrel.position.z==.0,"Independent launcher stroke")
	_ok(kick>=.52 and d.fired_rockets==1,"Holding during cooldown must not retrigger")
	b.input("swap")
	_step(b,dt,true)
	_ok(d.mg_age==.0 and d.rocket_age>.0 and s._fx._wake_age>.0,"Switching back did not erase the launch")
	for i in ceili(.34*hz):_step(b,dt,false,true)
	_ok(s._rocket_pulse==.0 and s._tube.position.z==.0 and s._cant==.0 and s._zoom_kick==.0,"Rocket recovery at full zoom")
	var charge:Vector2=s._steel.get_shader_parameter(&"launcher")
	_ok(charge.x==.0 and charge.y>.1 and charge.y<.26,"Recharge progresses when stowed")
	b.reduced=true
	var before:int=d.shots
	for i in ceili(.4*hz):
		_step(b,dt,true)
		_ok(s._cant==.0 and s._camera_back==.0 and s._zoom_kick==.0,"Reduced motion suppresses camera impulses")
		_ok(not s._fx._lit and s._feed.position.is_zero_approx() and s._barrel.position.is_zero_approx(),"Reduced motion suppresses cycling and glare")
	_ok(d.shots>=before+4,"Reduced motion does not suppress actual fire")
	d.cd=.0
	b.input("swap")
	_step(b,dt,true)
	_ok(d.fired_rockets==2 and s._tube.position.is_zero_approx() and not s._fx._lit,"Reduced launch")
	_ok(s._steel.get_shader_parameter(&"flash").w==.0,"Reduced mode suppresses receiver flash")
	for surface in [b.view._paint,b.view._water,b.view._finish]:
		_ok(surface.get_shader_parameter(&"muzzle").w==.0,"Reduced mode suppresses light spill")
	for shell in s._cases:_ok(not shell.visible,"Reduced mode suppresses ejected brass")
	b.free()

class Screen:
	func to_local_ui(p:Vector2)->Vector2:
		return p

func _handover()->void:
	var b:=Boat.new()
	viewport.add_child(b)
	b.setup(camera,0,2,1)
	b.seek_gallery(b.BEGIN[3]-1.)
	b.next=b.GAPS.size()
	var screen:=Screen.new()
	var centre:=Vector2(viewport.size)*.5
	var travelling:=0
	var shots:=0
	for i in 45:
		b.control(Vector2.ZERO,Vector2.ZERO,b.gunning(),false)
		b.tick(1./60.)
		if not b.gunning():continue
		var actual:=camera.unproject_position(b.cannon._trace().at)
		var mark:=Boat.Dial._reticle(b,screen,centre)
		_ok(mark.distance_to(actual)<.075,"Reticle during transfer to bow")
		if b.view._station._blend<1. and mark.distance_to(centre)>1.:
			travelling+=1
			shots=b.cannon.shots
	_ok(travelling>10 and shots>2 and b.view._station._blend==1.,"Firing during camera handover")
	b.input("swap")
	_step(b,1./60.,true)
	var age:float=b.cannon.rocket_age
	var pose:=camera.global_transform
	var lip:Vector3=b.view._station._tube_lip
	b.refresh_detail(3)
	_ok(b.cannon.rocket_age==age and camera.global_transform.is_equal_approx(pose),"Pause and change detail after launch")
	_ok(b.view._station._tube_lip.distance_to(lip)<.0002,"Tube pose after detail change")
	b.free()

func _run()->void:
	viewport=SubViewport.new()
	root.add_child(viewport)
	camera=Camera3D.new()
	viewport.add_child(camera)
	viewport.size=Vector2i(1280,720)
	_handover()
	var rates:=[20,30,45,60,120,144]
	for i in rates.size():
		viewport.size=Vector2i(900,1440) if i%2 else Vector2i(1920,1080)
		_at_rate(rates[i],i%4)
	viewport.free()
	print("Deck feedback ",checks," checks, ",failures," failures; maximum aim error %.5f px"%max_error)
	quit(1 if failures else 0)
