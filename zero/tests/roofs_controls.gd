## Exercise the shipping input parser without the demo. The runner only receives
## keyboard events, discrete button edges and the resulting held-key state.
## Add -- full for twelve input rates on the two main routes and
## six input rates on each of the two single-shortcut routes.
extends SceneTree
const Roofs=preload("res://crossing/roofs.gd")
const Route=preload("res://crossing/roofs_path.gd")
const Controller=preload("res://ui/input.gd")

const Line=preload("line.gd")
const Save=preload("res://story/storage.gd")

class Zones:
	var w:=1200.
	var ui_scale:=1.
	func to_local_ui(p:Vector2)->Vector2:return p
	func hit(p:Vector2)->String:
		if p.y>425.:
			if p.x>1050.:return "jump"
			if p.x>861.:return "run"
		return ""

class Receiver:
	var mode:="work"
	var job_id:="roofs"
	var hud:=Zones.new()
	var shelf:={"prefs":{"look":1}}
	var job
	var fight
	func action(id:String)->void:job.input(id)
	func manual()->void:pass

var fails:=0
var attempts:=0
var presses:=0
var shortest:=999.
var longest:=0.
var late:=0

func expect(passable:bool,reason:String)->void:
	if passable:return
	if fails<16:printerr("Roof controls: ",reason)
	fails+=1

func frame(g:Roofs,c:Controller,dt:float)->void:
	var held:=c.held()
	g.steer(c.movement(),c.view(dt),held.get("jump",false),held.get("run",false))
	g.tick(dt)

func controls(g:Roofs)->Controller:
	var input:=Controller.new()
	input.g=Receiver.new()
	input.g.job=g
	return input

func replay(fps:int,fast:bool)->void:
	var g:=Roofs.new()
	g.setup(null,0)
	var c:=controls(g)
	var dt:=1./float(fps)
	var t:=.0
	var route:=Line.new(c,g,fast)
	var prev:=0
	var since:=.0
	while not g.done and t<115.:
		t+=dt
		var id:=g.player.last_floor
		route.step(dt)
		frame(g,c,dt)
		if g.mistakes>0:break
		if id!=prev:
			since=t
			prev=id
		if t-since>5.:break
	expect(g.done and g.mistakes==0,"digital at %d Hz, beam %s, deck %d"%[fps,fast,g.checkpoint])
	expect(g.player.jumps==(22 if fast else 24),"jump count at %d Hz"%fps)
	shortest=minf(shortest,t)
	longest=maxf(longest,t)
	attempts+=1
	presses+=route.presses
	late+=route.late
	c.reset()
	g.free()

func finger(c:Controller,id:int,pos:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.pressed=down
	e.position=pos
	e.index=id
	c.feed(e)

func drag(c:Controller,id:int,from:Vector2,to:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.relative=to-from
	e.position=to
	c.feed(e)

func pad(c:Controller,id:int,down:bool)->void:
	var e:=InputEventJoypadButton.new()
	e.button_index=id
	e.pressed=down
	c.feed(e)

func click(c:Controller,at:Vector2,on:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=at
	e.pressed=on
	c.feed(e)

func independent()->void:
	var g:=Roofs.new()
	g.setup(null,0)
	var c:=controls(g)
	var input:=Line.new(c,g,false)
	var tests:=0
	# Compare full trajectories, including air reversals, under widely
	# different pointer positions on the same canvas. No aim lock or snap.
	for lateral in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_NONE]:
		var ref:=[]
		for pixel in [Vector2(6,9),Vector2(1160,54),Vector2(157,531),Vector2(600,338),Vector2(995,210)]:
			g.resume_at(0)
			c.reset()
			var frames:=[]
			if lateral!=KEY_NONE:input.key(lateral,true)
			for n in 66:
				if n==5:click(c,pixel,true)
				if n==13 and lateral!=KEY_NONE:
					input.key(lateral,false)
					input.key(KEY_W if lateral==KEY_S else KEY_S,true)
				if n==18:click(c,pixel,false)
				if n==24 and lateral!=KEY_NONE:
					input.key(KEY_W,false)
					input.key(KEY_S,false)
				frame(g,c,1./60.)
				frames.append(g.runner_pos)
			if ref.is_empty():ref=frames
			expect(g.grounded and g.player.jumps==1 and ref==frames,"pointer cannot steer an arc")
			if lateral==KEY_NONE:expect(g.runner_pos==Vector3.ZERO,"no coordinates influence standing hop")
			tests+=1
	c.reset()
	for i in 32:
		g.resume_at(0)
		var from:=Vector2(217,328)
		var axis:=Vector2.from_angle(TAU*float(i)/32.)
		finger(c,0,from,true)
		drag(c,0,from,from+axis*71.)
		pad(c,JOY_BUTTON_A,true)
		for j in 14:frame(g,c,1./60.)
		var heading:=Vector2(g.runner_pos.x,g.runner_pos.z).normalized()
		expect(not g.grounded and axis.dot(heading)>.99999,"free jump heading %d"%i)
		pad(c,JOY_BUTTON_A,false)
		finger(c,0,from,false)
		c.reset()
	print("Mouse arcs ",tests," at 5 screen positions. 32 analog jump headings.")
	g.free()

func mixed(complete:bool)->void:
	# The two turns are independent choices. A record with only one
	# girder should carry the correct bit after a reload, but never S+.
	var played:=0
	var rates:=[15,20,24,30,45,60] if complete else [30]
	for hz in rates:
		for single in [1,2]:
			var g:=Roofs.new()
			g.setup(null,0)
			g.time_trial({},false)
			var c:=controls(g)
			var dt:=1./float(hz)
			var driver:=Line.new(c,g,false)
			var landed:={}
			for n in int(hz)*64:
				var id:=g.player.last_floor
				if g.grounded:landed[id]=true
				driver.fast=(id==4 and single==1) or (id==17 and single==2)
				driver.step(dt)
				frame(g,c,dt)
				if g.done or g.mistakes>0:break
			expect(g.done and g.mistakes==0 and g.player.jumps==23,"mixed route %d at %d Hz"%[single,hz])
			expect(landed.has(25)==(single==1) and landed.has(26)==(single==2),"both directions of mixed choice")
			expect(g.race.beams()==1 and not g.race.eligible(g.elapsed),"one beam is not S+")
			var save:=Save.new()
			save.testing=true
			var rec:=g.race.result()
			expect(save.record_trial(rec,g.mistakes) and rec.get("route",0)==single,"new one-beam best")
			var loaded:=Save.new()
			loaded.testing=true
			expect(loaded.read(save.dump()) and loaded.trial.get("route",0)==single and loaded.rooftop_plus==0.,"save and restore one beam")
			if g.done and hz==30:print("Single beam ",single," time ",g.race.clock(g.elapsed)," jumps ",g.player.jumps)
			played+=1
			c.reset()
			g.free()
	print("Mixed routes ",played," keyboard runs")

func simultaneous()->void:
	var g:=Roofs.new()
	g.setup(null,0)
	var c:=controls(g)
	finger(c,0,Vector2(222,408),true)
	drag(c,0,Vector2(222,408),Vector2(210,336))
	finger(c,1,Vector2(923,492),true)
	finger(c,2,Vector2(734,380),true)
	drag(c,2,Vector2(734,380),Vector2(773,385))
	for j in 11:frame(g,c,1./30.)
	finger(c,3,Vector2(1091,481),true)
	for j in 7:frame(g,c,1./30.)
	expect(g.velocity.z< -6.9 and not g.grounded and g.runner_pos.y>.84,"simultaneous touch sprint steering jump")
	expect(g.yaw<-.07 and g.pitch>.0,"look swipe during sprint")
	finger(c,3,Vector2.ZERO,false)
	expect(c.held().has("run") and not c.held().has("jump"),"independent touches")
	for j in 3:finger(c,j,Vector2.ZERO,false)
	expect(c.held().is_empty() and c.stick.is_zero_approx(),"all fingers lifted")
	c.reset()
	g.resume_at(0)
	pad(c,JOY_BUTTON_A,true)
	pad(c,JOY_BUTTON_RIGHT_SHOULDER,true)
	for j in 8:frame(g,c,1./30.)
	expect(g.runner_pos.y>1.1 and c.held().has("run"),"controller jump and sprint")
	pad(c,JOY_BUTTON_RIGHT_SHOULDER,false)
	pad(c,JOY_BUTTON_A,false)
	expect(c.held().is_empty(),"controller release")
	c.reset()
	g.free()

func _initialize()->void:
	var rates:=[10,12,15,18,20,24,27,30,45,60,90,120] if "full" in OS.get_cmdline_user_args() else [15,30,60]
	for rate in rates:
		replay(rate,false)
		replay(rate,true)
	independent()
	mixed("full" in OS.get_cmdline_user_args())
	simultaneous()
	print("Parkour controls: %d keyboard-only runs (wide and double), %d key presses, %d late jumps, %.2f to %.2f s, 4 simultaneous fingers and pad buttons, %d failures"%[attempts,presses,late,shortest,longest,fails])
	quit(int(fails>0))
