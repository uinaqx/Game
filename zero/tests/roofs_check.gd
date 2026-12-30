## Run from zero with godot --headless --path game --script ../tests/roofs_check.gd
## These tests never install a waypoint. Every jump passes through steer/input.
extends SceneTree
const Roofs=preload("res://crossing/roofs.gd")
const Motor=preload("res://crossing/roofs_motion.gd")
const Route=preload("res://crossing/roofs_path.gd")
const DT:=1./120.
var checks:=0
var faults:=0
var records:=0
var peak_short:=0.
var peak_long:=0.

func check(t:bool,msg:String)->void:
	checks+=1
	if not t:
		if faults<22:printerr("FAIL roofs: ",msg)
		faults+=1

func move(g:Roofs,stick:Vector2,held:bool,run:bool,frames:int,look:Vector2=Vector2.ZERO)->void:
	for i in frames:
		g.steer(stick,look,held,run)
		g.tick(DT)

func _launch_from_start(g:Roofs,hold:int,stick:Vector2)->float:
	g.resume_at(0)
	g.input("ok")
	var peak:=0.
	for j in 137:
		move(g,stick,j<hold,false,1)
		peak=maxf(peak,g.runner_pos.y)
		if j==34:g.input("jump") # No mid-air second launch.
	check(g.grounded and g.player.jumps==1,"one jump, one landing")
	return peak

func _manual(g:Roofs)->void:
	g.resume_at(0)
	for id in ["left","right","up","down","roof_up","job_roof_ok","job_roof_3","roof_left","roof_5","3","hint"]:
		g.input(id)
		g.tick(.05)
	check(g.runner_pos==Vector3.ZERO and not g.started,"no motion from destination controls")
	var r:=Vector2.ZERO
	for i in 32:
		g.resume_at(0)
		var axis:=Vector2.from_angle(i*TAU/32.)
		move(g,axis,false,false,37)
		var actual:=Vector2(g.runner_pos.x,g.runner_pos.z)
		if i==0:r=actual
		check(actual.normalized().dot(axis)>.99998,"32 arbitrary movement directions")
		check(absf(actual.length()-r.length())<.00006,"diagonal speed limit")
	g.resume_at(0)
	move(g,Vector2.UP*.35,false,false,37)
	check(-g.runner_pos.z<r.length()*.56,"analog magnitude")
	g.resume_at(0)
	move(g,Vector2.ZERO,false,false,68,Vector2.RIGHT)
	check(g.runner_pos==Vector3.ZERO,"orbit without walking")
	move(g,Vector2.UP,false,false,37)
	check(g.runner_pos.x>1.17 and absf(g.runner_pos.z)<.04,"camera-relative forward")
	g.input("recenter")
	check(is_zero_approx(g.yaw) and is_zero_approx(g.pitch),"recenter")
	peak_short=_launch_from_start(g,0,Vector2.ZERO)
	check(g.runner_pos==Vector3.ZERO,"jump in place")
	peak_long=_launch_from_start(g,120,Vector2.UP)
	check(peak_short>.8 and peak_long>peak_short+.144 and peak_long<1.51,"independent jump height")
	g.resume_at(0)
	g.input("ok")
	move(g,Vector2.UP,true,false,28)
	check(not g.grounded and g.velocity.z< -4.1,"airborne steering")
	move(g,Vector2.RIGHT,true,true,49)
	check(not g.grounded and g.velocity.x>4.9 and g.runner_pos.x>.78,"turn right in midair")
	g.resume_at(0)
	move(g,Vector2.UP,false,true,130)
	check(-g.runner_pos.z>7.78,"sprint")
	for i in 109:
		if not g.grounded:break
		move(g,Vector2.UP,false,true,1)
	check(not g.grounded and g.player.jumps==0,"walking off a roof does not trigger autojump")
	move(g,Vector2.UP,false,true,7)
	g.input("ok")
	move(g,Vector2.UP,true,true,1)
	check(g.velocity.y>6.8 and g.player.jumps==1,"late takeoff")
	for i in 115:
		if g.grounded:break
		move(g,Vector2.UP,true,true,1)
	check(g.checkpoint==1 and g.grounded,"manual sprint jump landing")
	g.resume_at(0)
	g.input("ok")
	move(g,Vector2.ZERO,true,false,81)
	g.input("ok")
	move(g,Vector2.ZERO,false,false,14)
	check(g.player.jumps==2 and g.velocity.y>5.8,"buffered jump")
	g.resume_at(0)
	move(g,Vector2.LEFT,false,false,136)
	check(g.runner_pos.x>=-3.48 and g.runner_pos.x<=-3.12,"AC housing collision")
	move(g,Vector2(-.6,-.9),false,false,45)
	check(g.runner_pos.z<-.44,"slide along equipment")
	g.resume_at(8,14.2,1)
	var p:=g.runner_pos
	move(g,Vector2.ZERO,false,false,95)
	check(g.grounded and g.checkpoint==8 and absf(g.runner_pos.x-p.x)>.133,"moving platform carry")
	g.resume_at(9,28.5,2)
	move(g,Vector2.LEFT,false,true,59)
	check(not g.grounded and g.player.jumps==0,"side fall")
	for j in 227:
		if g.mistakes>2:break
		move(g,Vector2.ZERO,false,false,1)
	check(g.mistakes==3 and g.player.failed,"one miss")
	move(g,Vector2.ZERO,false,false,54)
	check(g.runner_pos.distance_to(g.route.start(9))<.011 and g.checkpoint==9 and g.mistakes==3,"fall restores same roof")
	move(g,Vector2.ZERO,false,false,51)
	check(g.runner_pos.distance_to(g.route.start(9))<.011,"no drift after recovery")
	g.resume_at(-1)
	g.resume_at(27)
	check(g.checkpoint==9,"bad save cannot force a warp")
	g.resume_at(9)
	move(g,Vector2.LEFT,false,true,59)
	for j in 230:
		if g.player.failed:break
		move(g,Vector2.ZERO,true,false,1)
	check(g.player.failed,"drop while holding jump")
	var before:=g.player.jumps
	move(g,Vector2.ZERO,true,false,108)
	check(g.grounded and g.player.jumps==before,"held button through respawn cannot auto jump")
	move(g,Vector2.ZERO,false,false,1)
	move(g,Vector2.ZERO,true,false,1)
	check(g.player.jumps==before+1 and g.velocity.y>7.,"new press immediately works")
	for k in Route.SPURS:
		var girder:Route.Surface=g.route.pieces[Route.SPURS[k]]
		var roof:Route.Surface=g.route.pieces[k]
		var wide:Route.Surface=g.route.pieces[Route.next(k)]
		for x:float in [wide.x0,wide.center.x,wide.x1]:
			check(g.route.next_goal(k,Vector3(x,roof.top,roof.front))==wide.id,"full regular lane")
		for x:float in [girder.x0,girder.base_x-1.09,girder.base_x-.224,girder.base_x,girder.x1,girder.base_x+1.09]:
			check(g.route.next_goal(k,Vector3(x,roof.top,roof.front))==girder.id,"both beam markings")
			g.resume_at(k)
			g.player.pos=Vector3(x,roof.top,roof.front+.23)
			g.player.velocity=Vector3.FORWARD*Motor.SPRINT
			g.player.steer(Vector2.UP,false,true)
			g.started=true
			var hint:=g.forecast()
			check(not hint.is_empty() and absf(hint.gap-(roof.front-girder.rear))<.001,"beam clearance")
			check(g.player.pos==Vector3(x,roof.top,roof.front+.23) and g.player.velocity==Vector3.FORWARD*Motor.SPRINT,"hint never attracts player")
			if x>=girder.x0 and x<=girder.x1:check(hint.safe,"safe along beam width")
	g.resume_at(0)

func _predict(g:Roofs)->void:
	# Aim in a direction; no take-off point is ever handed to the motor.
	var tallest:=.0
	var ago:=Time.get_ticks_usec()
	var calls:=0
	for example in [
		[0,Vector3.ZERO,Vector2.ZERO,false,false,0,0.],
		[0,Vector3.ZERO,Vector2.ZERO,true,false,0,0.],
		[0,Vector3.ZERO,Vector2.DOWN,true,false,0,0.],
		[0,Vector3(0.,0.,7.7),Vector2.ZERO,true,false,-1,0.],
		[0,Vector3(4.48,0.,-5.21),Vector2.UP,true,false,0,1.02],
		[1,Vector3(.5,-.25,-14.43),Vector2.DOWN,true,true,0,0.],
		[7,Vector3(-10.,.3,-100.87),Vector2.UP,true,true,8,.10],
		[4,Vector3(1.42,-.4,-63.67),Vector2.UP,true,true,25,.04],
		[17,Vector3(-1.024,.30,-211.29),Vector2.UP,true,true,26,.77],
		[24,Vector3(0.,.4,-294.),Vector2.ZERO,true,false,24,.4],
	]:
		var id:int=example[0]
		var dir:Vector2=example[2]
		var full:bool=example[3]
		var sprint:bool=example[4]
		var expected:int=example[5]
		g.resume_at(id,2.7)
		g.player.pos=example[1]
		if sprint:g.player.velocity=Vector3(dir.x,0.,dir.y)*Motor.SPRINT
		g.input("jump")
		move(g,dir,full,sprint,6)
		var expected_point:=Vector3.ZERO
		var steps:=0
		while not g.grounded and not g.player.failed and steps<143:
			var old:=g.player.pos
			var speed:=g.player.velocity
			var p:=g.forecast()
			calls+=1
			check(g.player.pos==old and g.player.velocity==speed,"projection is read only")
			if expected>=0:
				check(p.get("id",-1)==expected and p.safe,"hit correct floor from %d into %d, at step %d"%[id,expected,steps])
				if p.has("point"):
					check(absf(p.point.y-.054-example[6])<.005,"projection height %s, expected %s"%[p.point,example[6]])
					if steps==0:expected_point=p.point-Vector3.UP*.054
			else:check(not p.get("safe",false),"no safe marker over void")
			move(g,dir,full,sprint,1)
			steps+=1
		if expected>=0:
			check(g.grounded and g.player.last_floor==expected,"expected actual landing")
			tallest=maxf(tallest,expected_point.distance_to(g.player.pos))
		else:check(g.player.failed,"manual drop")
	check(tallest<.028,"preview accuracy")
	print("Free jump forecast ",calls," samples, peak landing error ",tallest," metres. Time with checks ",Time.get_ticks_usec()-ago," us")
	g.resume_at(0)

func _run(g:Roofs,k:int,salt:int,spur:bool)->void:
	var prior:=salt*2.691
	var fell:=salt%7
	g.resume_at(k,prior,fell)
	g._coach.fast=spur
	var dt:float=[1./60.,1./30.,1./17.,.094][salt%4]
	var initial:=g.runner_pos
	check(g.checkpoint==k and g.grounded and is_equal_approx(prior,g.elapsed),"resume at %d"%k)
	check(g.mistakes==fell and initial.is_finite(),"saved fall count at %d"%k)
	var mark:=g.progress
	var last:=initial
	var frames:=0
	while not g.done and g.elapsed-prior<66.:
		g.demo_tick(dt)
		g.tick(dt)
		if g.progress<mark-.0001:check(false,"progress went backwards")
		if g.runner_pos.distance_to(last)>.116+dt*12.:check(false,"guided runner teleported at deck %d"%g.checkpoint)
		if g.runner_pos.y>3.1:check(false,"unexpected flight height")
		mark=g.progress
		last=g.runner_pos
		frames+=1
		if frames%19==0:check(not g.instruction().is_empty(),"empty guidance")
		if frames>12000:break
	check(g.done and g.progress==1. and g.checkpoint==24,"reach the duty room from %d"%k)
	check(g.mistakes==fell,"restore / landing from %d, %d misses"%[k,g.mistakes-fell])
	if k==0:
		check(g.player.jumps==(22 if spur else 24),"landings on complete route")
		check(g.elapsed-prior>39. and g.elapsed-prior<50.,"uninterrupted time")
		check(g.captain.mistakes==0,"captain follows the terrain")
	var tm:=g.elapsed
	g.input("ok")
	g.tick(.12)
	check(g.done and g.elapsed==tm and g.runner_pos==last,"immutable finish")
	records+=1

func _initialize()->void:
	var game:=Roofs.new()
	game.setup(null,0)
	check(game.total==1 and game.stage==0,"one continuous pursuit")
	check(game.route.pieces.size()==27 and game.route.moving.size()==2,"route inventory")
	_manual(game)
	_predict(game)
	for k in 27:_run(game,k,k,k%2==1)
	_run(game,0,41,true)
	game.free()
	print("Parkour: 32 radial headings, %.3f / %.3f m tap / hold peaks, %d input replays, 27 resume decks, %d checks, %d failures"%[peak_short,peak_long,records,checks,faults])
	quit(int(faults>0))
