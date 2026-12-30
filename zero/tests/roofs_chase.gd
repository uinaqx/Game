## Replay the two keyboard lines, a pursuit with pauses, and deck recovery.
extends SceneTree
const Roofs=preload("res://crossing/roofs.gd")
const Controls=preload("roofs_controls.gd")
const Line=preload("line.gd")
const Keys=preload("res://ui/input.gd")
var fails:=0

func check(ok:bool,reason:String)->void:
	if ok:return
	if fails<10:printerr(reason)
	fails+=1

func run(fast:bool,auto:bool)->void:
	var g:=Roofs.new()
	g.setup(null,0)
	var c:=Keys.new()
	c.g=Controls.Receiver.new()
	c.g.job=g
	var line:=Line.new(c,g,fast)
	var dt:=1./30.
	var low:=INF
	var high:=0.
	var total:=0.
	var n:=0
	var prev:=-1
	var misses:=0
	if auto and fast:
		g._coach.fast=true
		g._coach.pace=8.08
	for j in 3000:
		if g.done:break
		if auto:
			if not fast and g.checkpoint!=prev and g.checkpoint in [1,4,7,10,13,17,20,23]:
				g.steer(Vector2.ZERO,Vector2.ZERO,false,false)
				for k in 90:g.tick(dt)
				check(g.captain.grounded and g._guard_waiting and not g.captain.won,"Waiting at deck "+str(g.checkpoint))
			g.demo_tick(dt)
			g.tick(dt)
		else:
			line.step(dt)
			var held:=c.held()
			g.steer(c.movement(),c.view(dt),held.get("jump",false),held.get("run",false))
			g.tick(dt)
		var lead:=g.player.pos.z-g.captain.pos.z
		if g.captain.mistakes>misses:
			print("Fall ",g.captain.pos, " from deck ",g.captain.last_floor)
			misses+=1
		if not g.captain.won:
			low=minf(low,lead)
			high=maxf(high,lead)
			n+=1
			total+=lead
		if prev!=g.checkpoint and "verbose" in OS.get_cmdline_user_args():print(g.checkpoint," lead %.2f"%lead," at ",g.captain.pos)
		prev=g.checkpoint
	check(g.done and g.mistakes==0,"Player replay failed")
	check(g.captain.won and g.captain.mistakes==0,"Guard did not clear the route")
	check(low>1.5 and high<18.,"Guard pacing")
	check(g.captain.jumps==22 and g._captain_out>0.4,"Guard jumps and exit")
	print("Chase, shortcuts ",fast,", auto ",auto,", lead %.2f / %.2f / %.2f m, exit %.2f s"%[low,total/n,high,g._captain_out])
	c.reset()
	g.free()

func recovery()->void:
	var g:=Roofs.new()
	g.setup(null,0,0,3)
	check(g.quality==3 and g.captain.last_floor==0,"Story start")
	g.steer(Vector2.UP,Vector2.ZERO,false,true)
	for i in 200:
		g.tick(1./30.)
		if g.mistakes>0 and not g.player.failed:break
	check(g.mistakes==1 and g.captain.last_floor==0 and g.captain.pos.z< -6.,"Fall recovery")
	g.resume_at(24,53.,1)
	check(not g.captain.won and g.captain.pos.z<g.runner_pos.z,"Last deck recovery")
	for j in 70:
		g.demo_tick(1./30.)
		g.tick(1./30.)
	check(g.done and g.captain.won and g._door>.99,"Final entry replay")
	g.free()
	g=Roofs.new()
	g.setup(null,0)
	g.time_trial({},false)
	check(g.captain.last_floor==1 and g.captain.pos==g.route.start(1),"Time trial start")
	g.tick(.1)
	check(g.clock==0. and g.elapsed==0.,"Time trial clock")
	g.free()

func _initialize()->void:
	verify.call_deferred()

func verify()->void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	var g:=Roofs.new()
	root.add_child(g)
	g.streaming=true
	g.setup(camera,0,0,3)
	while not g.build_step():pass
	check(g.target.visible and g.target.role=="chief" and g.target.loadout=="pistol","Story outfit")
	check(g.scene._exit_sign.text.begins_with("消防梯"),"Story exit sign")
	check(g.target._art.get_layer_mask_value(15),"High-detail reflection")
	g.time_trial({},false)
	g.refresh_detail(0)
	check(g.scene._exit_sign.text=="05" and not g.target._art.get_layer_mask_value(15),"Trial exit and low detail")
	g.free()
	camera.free()
	recovery()
	run(false,false)
	run(true,false)
	run(false,true)
	run(true,true)
	quit(int(fails>0))
