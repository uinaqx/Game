## Capture the live chase and deck encounter without a forced camera.
## godot --path game --resolution 1280x720 --write-movie /tmp/boat.avi --fixed-fps 30 --script ../pipeline/river_reel.gd
extends SceneTree
const DT:=1./30.
const END:=458
var g
var b
var c
var frame:=-1
var last:=-1
var hold_fire:=0
var aim_age:=0
func _initialize()->void:
	start.call_deferred()
func start()->void:
	seed(71775)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=1;g.shelf.prefs.difficulty=1
	g.shelf.prefs.music=0;g.shelf.prefs.effects=4
	g.apply()
	g.sound._rng.seed=123
	g.sound.unlock()
	g.controls.touch=false;g.controls.pad=false
	g.run=g.Store.start(1337);g.run.choice=0
	g.shelf.taught={"deck":true,"helm":true}
	g.enter(g.lookup.skiff)
	b=g.job;c=b.cannon
	b.seek_gallery(601.)
	b.next=9
	b.x=3.65
	b.view._ratio=.0
	b.view.update(b,.0)
	frame=0
func key(k:int,down:bool)->void:
	if (g.controls.keys.has(k) or g.controls.active.has(k))==down:return
	var e:=InputEventKey.new()
	e.keycode=k;e.physical_keycode=k;e.pressed=down
	g._input(e)
func step()->void:
	if b.stage<3:
		var gap:=.0
		if b.next<b.GAPS.size():gap=b.GAPS[b.next][1]-b.x-b.velocity*.111
		key(KEY_A,gap<-.27)
		key(KEY_D,gap>.27)
	elif b.gunning():
		var order:=[0,1,2,3,4,5,6,7,8] if b.course<820. else [9,10,11,12,13,14,15,16]
		var id:=-1
		for i in order:
			var u:Dictionary=c.units[i]
			if u.on and u.hp>0. and u.s-b.course>10. and u.s-b.course<64.:
				id=i
				break
		if id!=last:
			if id!=-1:print("target ",id," f=",frame," d=",b.course)
			last=id
			aim_age=0
		var shoot:=false
		if id>=0:
			aim_age+=1
			var u:Dictionary=c.units[id]
			var dir:Vector3=c.camera_origin.direction_to(u.aim)
			var err:=Vector2(wrapf(c.yaw-atan2(-dir.x,-dir.z),-PI,PI),c.elevation-asin(dir.y))
			var motion:=InputEventMouseMotion.new()
			var drift:=Vector2(.0016*sin(.195*frame),.0012*sin(.273*frame))
			motion.relative=(err*clampf(float(aim_age)*.059,.15,.64)+drift).limit_length(.048)/.00231
			g._input(motion)
			var want:bool=u.kind==2
			if want!=c.rocket and frame>=hold_fire:
				key(KEY_E,true);key(KEY_E,false)
			shoot=err.length()<(.027 if want else .045) and aim_age>4 and frame>=hold_fire
			if b.course<654.:shoot=false
			if shoot and c.rocket and c.cd<=0.:hold_fire=frame+22
		key(KEY_J,shoot)
	g.advance(DT)
func _process(_dt:float)->bool:
	if frame<0:return false
	if frame>=END:
		print("Finished river reel ",frame," frames, kills ",b.score," rockets ",c.fired_rockets," rounds ",c.shots," collisions ",b.mistakes)
		g.purge();g.free()
		return true
	if frame==301:
		key(KEY_J,false)
		b.seek_gallery(841.2)
		c.bursts.clear();c.traces.clear();c.shells.clear()
		c.rocket=false
		hold_fire=frame+6
	step()
	if frame%90==0:print(frame," ",b.course," shots ",c.shots," hp ",b.hp)
	frame+=1
	return false
