## Run with godot --headless --path game --script ../tests/tutorial18.gd
extends SceneTree
const Course=preload("res://combat/tutorial.gd")
const Room=preload("res://combat/tutorial_plan.gd")
const InputDriver=preload("tutorial_driver18.gd")
const Store=preload("res://story/storage.gd")
const Director=preload("res://main.gd")
var errors:=0
var checks:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",label)

func _initialize()->void:
	_run.call_deferred()

func _course(step:int=0,rest:Dictionary={}):
	var s:=Course.new()
	s.setup(12,1,{"tutorial":rest.merged({"step":step})},s.map(),4299)
	return s

func ticks(s,n:int,held:Dictionary={},move:=Vector2.ZERO)->void:
	InputDriver._tick(s,n,move,held)

func _run()->void:
	check(Course.clean("bad").step==0 and Course.clean({"step":9}).step==0,"reject unrecognised progress")
	check(Course.clean({"step":3,"left":INF,"right":-2.}).left==.0,"nonfinite distances")
	var s=_course()
	check(s.loadout==["knife","pistol","rifle","smg"] and s.player.hand=="rifle","default drill loadout")
	check(s.talk=="A001" and s.weapons_ready,"v2 intro active")
	ticks(s,58,{},Vector2.UP)
	check(s.distance==.0,"walk alone cannot certify sprint")
	# Sample each spoken cue just after its authored start. The shorter
	# first sentence no longer includes instructions about a white lane.
	ticks(s,ceili(s.talk_time/s.DT)+1)
	check(s.talk=="A002" and s.lesson==0,"dialogue does not auto-pass")
	ticks(s,ceili(s.talk_time/s.DT)+1)
	check(s.talk=="A003" and s.lesson==0,"third line in sequence")
	s.retry()
	for i in 9:
		check(InputDriver.act(s),"sequential exercise "+str(i+1))
		check(not s.lost and not s.won and s.kills==0,"no score "+str(i+1))
		var saved:Dictionary=Course.clean(s.snapshot())
		var reload=_course(saved.step,saved)
		check(reload.lesson==saved.step and reload.space.clear(reload.player.pos),"restore "+str(i+1))
		if i<7:check(InputDriver.act(reload),"replay from checkpoint "+str(i+1))
	check(s.finished and s.player.hand=="knife","holster and finish")
	for axis:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(-.707,.707),Vector2(.707,-.707)]:
		s=_course()
		ticks(s,28,{"run":true},axis)
		check(s.lesson==1,"free sprint in "+str(axis))
		s.press("dodge")
		ticks(s,2,{},axis)
		check(s.lesson==2,"any dodge including slide in "+str(axis))
	s=_course()
	ticks(s,35,{"run":true})
	check(s.lesson==0,"standing shift is not a sprint")
	s.press("dodge")
	ticks(s,4)
	check(s.lesson==0,"space before a sprint does not skip movement")
	s=_course()
	ticks(s,35,{},Vector2.RIGHT)
	ticks(s,10,{"run":true},Vector2.UP)
	s.press("dodge")
	ticks(s,3,{"run":true},Vector2.UP)
	check(s.lesson==2 and s.player.action=="slide","early sprint-to-slide away from old lane")
	s=_course(1)
	s.press("dodge")
	ticks(s,58)
	check(s.lesson==2,"space without a direction is sufficient")
	s=_course(0,{"distance":5.26})
	check(s.lesson==1,"legacy eight-metre save credited")
	s=_course(2)
	s.press("cover")
	ticks(s,20)
	check(not s.wall.active() and s.lesson==2,"missed Z")
	s=_course(3)
	ticks(s,47,{},Vector2.LEFT)
	check(s.left==s.STRAFE and s.right==0. and s.lesson==3,"only one direction")
	s.retry()
	check(s.left==s.STRAFE and s.wall.active(),"retain completed direction on retry")
	s.press("cover")
	ticks(s,44,{},Vector2.RIGHT)
	check(s.right==0. and s.lesson==3,"free strafing does not count")
	s=_course(4)
	s.press("sniper")
	ticks(s,23)
	check(s.player.hand=="rifle" and s.lesson==4,"cannot freely spawn guns")
	s.press("slot4")
	ticks(s,23)
	var saved:=Course.clean(s.snapshot())
	s=_course(4,saved)
	check(s.switched and s.player.hand=="smg" and InputDriver.act(s),"recover after first switch")
	s=_course(5)
	var start:=Vector3(s.player.pos)+Vector3(.41,1.69,.94)
	var white:Vector3=Room.PLATES[0]+Vector3.UP*1.25
	s.set_aim_ray(start,start.direction_to(white))
	s.press("attack")
	ticks(s,12)
	check(s.lesson==5 and s.foes[0].hp>0.,"hip fire does not pass ADS")
	s.set_aim_ray(start,Vector3.RIGHT)
	s.press("attack")
	ticks(s,12,{"aim":true})
	check(s.lesson==5 and s.red_plate==-1,"miss cannot pass or mark the drill cue")
	var pulses:=[]
	s.cue.connect(func(what,_gain,_pitch):pulses.append(what))
	s.set_aim_ray(start,start.direction_to(white))
	ticks(s,27,{"aim":true})
	check(s.talk=="drill_red" and s.red_plate==5 and pulses.count("red")==1,"first red cue")
	ticks(s,20)
	ticks(s,24,{"aim":true})
	check(pulses.count("red")==1 and s.foes[0].hp>0.,"no repeated warning on aim")
	s=_course(6)
	s.player.pos=Vector3(3.40,.0,-24.)
	InputDriver._target(s,1)
	check(s.lesson==6 and not s.marked,"standing in the open cannot complete peek")
	s.player.pos=Vector3(.0,.0,-24.19)
	s.press("cover")
	ticks(s,22,{"aim":true,"attack":true})
	check(s.player.ammo==s.player.capacity-1 and s.wall.active() and s.wall.peek==.0,"blind fire rejected")
	s.retry()
	check(InputDriver._go(s,1.59,-24.27),"reach teaching wall")
	s.press("cover")
	ticks(s,41,{},Vector2.RIGHT)
	ticks(s,21,{"aim":true})
	check(s.wall.active() and s.wall.side>0. and s.wall.can_fire(),"lean past right edge")
	var eye:=Vector3(s.player.pos)+Vector3(.52,1.7,1.18)
	var plate:Vector3=Room.PLATES[1]+Vector3.UP*1.25
	s.set_aim_ray(eye,eye.direction_to(plate))
	s.press("attack")
	ticks(s,19,{"aim":true})
	check(s.marked and s.lesson==6 and s.wall.peek>.9,"must actually get back into cover")
	ticks(s,24)
	check(s.lesson==7 and s.player.in_cover and s.wall.peek==.0,"peek cycle completed")
	s=_course(7)
	ticks(s,40,{"take":true})
	check(s.lesson==7 and s.pickup==.0,"out of reach")
	s.player.pos=Room.MAT+Vector3.BACK*.88
	ticks(s,20,{"take":true})
	ticks(s,1)
	ticks(s,16,{"take":true})
	check(s.lesson==7 and s.pickup<.29,"release cancels pickup")
	s.press("slot2")
	ticks(s,53,{"take":true})
	check(s.lesson==7 and s.player.hand=="pistol","pistol remains equipped")
	s.press("slot3")
	ticks(s,25)
	ticks(s,27,{"take":true})
	check(s.lesson==8 and s.talk=="A004" and s.player.hand=="shotgun" and s.loadout==["knife","pistol","shotgun","smg"],"pickup exchanges only primary one")
	s=_course(7)
	s.player.pos=Room.MAT+Vector3.BACK*.88
	ticks(s,20,{"take":true})
	s.press("slot4")
	ticks(s,40,{"take":true})
	check(s.lesson==7 and s.player.hand=="smg" and s.pickup==.0,"changing hands during a hold cancels the exchange")
	ticks(s,1)
	check(s.can_exchange(),"both primaries can be offered")
	ticks(s,27,{"take":true})
	check(s.lesson==8 and s.returned_gun=="smg" and s.loadout==["knife","pistol","rifle","shotgun"],"pickup exchanges primary two without touching fixed slots")
	s=_course(8,s.snapshot())
	check(s.player.hand=="shotgun" and s.loadout==["knife","pistol","rifle","shotgun"],"second primary survives a tutorial restart")
	s=_course(6)
	s.player.pos=Room.LEAN_MARK
	s.press("cover")
	ticks(s,19)
	check(s.at_box(Room.PARTITION) and s.wall.side>0.,"illuminated teaching mark really reaches the correct wall corner")
	_director()
	print("Tutorial18 ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

func _director()->void:
	var g:=load("res://main.tscn").instantiate() as Director
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.fresh()
	var s=g.tutorial
	check(s!=null and g.fight.is_tutorial and not g.run.armed,"new story begins in training")
	var key:=InputEventKey.new()
	key.pressed=true
	for letter in [KEY_W,KEY_SHIFT]:
		key.physical_keycode=letter
		g.controls.feed(key)
	for i in 45:g.advance(1./30.)
	key.pressed=false
	for letter in [KEY_W,KEY_SHIFT]:
		key.physical_keycode=letter
		g.controls.feed(key)
	check(s.lesson==1 and g.run.tutorial.step==1 and g.shelf.slot.tutorial.step==1,"actual Shift + W with story save")
	g.action("pause")
	g.action("retry")
	check(g.tutorial==s and g.tutorial.lesson==1 and g.mode=="fight","pause retry preserves lesson")
	for step in [1,2,3]:check(InputDriver.act(s),"approach switch lesson "+str(step))
	_key(g,KEY_4)
	check(s.switched and s.player.hand=="smg","4 selects the second primary")
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	g.controls.feed(wheel)
	for i in 12:g.advance(1./30.)
	check(s.lesson==5 and s.player.hand=="rifle","wheel back to first primary")
	_key(g,KEY_V)
	check(s.player.hand=="knife","V draws the blade in training")
	_key(g,KEY_3)
	check(s.player.hand=="rifle","3 returns to first primary")
	check(InputDriver.act(s),"advance to lean point")
	g.fight.scene.present(s)
	check(g.fight.scene._lean_mark.visible,"lean marker lights on arrival")
	check(InputDriver.act(s),"lean and shoot")
	g.fight.scene.present(s)
	check(not g.fight.scene._lean_mark.visible,"lean marker stays off after the exercise")
	if s.wall.active():s.press("cover")
	check(InputDriver._go(s,3.84,-24.21) and InputDriver._go(s,3.24,-29.47),"reach shotgun")
	_key(g,KEY_F,16)
	check(s.lesson==8 and s.player.hand=="shotgun","hold F to replace equipped primary")
	check(InputDriver.walk(g),"campaign training driver")
	check(g.mode=="film" and g.beat.id=="failure" and g.tutorial==null and g.run.tutorial.is_empty(),"one transition to first call")
	check(g.run.loadout.is_empty() and not g.run.armed and g.run.kills==0,"training gear and score discarded")
	g.free()

func _key(g:Director,code:Key,frames:=12)->void:
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.pressed=true
	g.controls.feed(key)
	for i in frames:g.advance(1./30.)
	key.pressed=false
	g.controls.feed(key)
