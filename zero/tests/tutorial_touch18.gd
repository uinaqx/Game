## Drive the real HUD + button events in a compact viewport. The stick and
## aiming axes use the same adapter as touch drag or an analog controller.
extends SceneTree
const Director=preload("res://main.gd")
const Driver=preload("tutorial_driver18.gd")
const LessonHUD=preload("res://ui/tutorial_hud.gd")
const Room=preload("res://combat/tutorial_plan.gd")
var g:Director
var s
var errors:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(result:bool,what:String)->void:
	checks+=1
	if result:return
	print("FAIL ",what," step=",s.lesson," pos=",s.player.pos)
	errors+=1

func run()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.fresh()
	s=g.tutorial
	g.controls.touch=true
	await drawn()
	check_slots(["rifle","smg","pistol","blade_slot"])
	var input=g.controls
	var yaw:float=g.fight.yaw
	var pitch:float=g.fight.pitch
	var center:=Vector2(132.,g.hud.h-140.)
	var mid:=Vector2(g.hud.w*.55,g.hud.h*.48)
	check(LessonHUD._tip(s,true,false).contains("疾跑"),"touch lesson names sprint")
	point(1,center,true)
	move(1,center+Vector2(0.,-40.))
	check(not input.combat_input().get("run",false),"partial tilt walks")
	var stray:=InputEventMouseMotion.new()
	stray.relative=Vector2(90.,-80.)
	input.feed(stray)
	point(5,center+Vector2(83.,-14.),true)
	move(5,mid)
	check(input.stick_id==-41 and input.look_id==-1,"second left finger cannot hijack either axis")
	point(5,mid,false)
	await tap("sprint")
	check(input.run_latch and input.combat_input().run,"tap enables sprint without full tilt")
	ticks(54)
	check(s.lesson==1 and input.touch,"touch sprint stays in touch mode")
	check(absf(g.fight.yaw-yaw)+absf(g.fight.pitch-pitch)<.0001,"walking and compatibility pointer leave camera fixed")
	point(3,mid,true)
	move(3,mid+Vector2(34.,-7.))
	ticks(1)
	check(absf(g.fight.yaw-yaw)>.001 and input.stick_id==-41,"independent look during sprint")
	point(3,mid,false)
	await tap("sprint")
	check(not input.run_latch,"sprint can be toggled off")
	move(1,center+Vector2.LEFT*70.)
	check(input.combat_input().get("run",false),"full tilt still sprints")
	check(LessonHUD._tip(s,true,false).contains("闪避"),"separate dodge lesson")
	await tap("dodge")
	ticks(15)
	point(1,center,false)
	check(input.movement().is_zero_approx(),"stick release clears movement")
	check(s.lesson==2,"touch dodge")
	check(Driver._go(s,0.,-8.42),"reach barrier")
	ticks(6)
	await tap("cover")
	ticks(17)
	check(s.lesson==3,"touch cover")
	g.controls.stick=Vector2.LEFT
	ticks(21)
	g.controls.stick=Vector2.RIGHT
	ticks(21)
	g.controls.stick=Vector2.ZERO
	check(s.lesson==4,"touch move")
	await tap("switch")
	ticks(14)
	check(s.switched,"touch switch to SMG")
	await tap("rifle")
	ticks(14)
	check(s.lesson==5,"touch switch back")
	await tap("cover")
	ticks(10)
	check(Driver._go(s,3.51,-8.48),"reach gun line")
	ticks(12)
	await aim(0)
	check(s.lesson==6,"touch ADS white")
	check(Driver._go(s,1.78,-19.3),"reach gap")
	check(Driver._go(s,1.69,-24.21),"reach wall")
	ticks(6)
	await tap("cover")
	g.controls.stick=Vector2.RIGHT
	ticks(16)
	g.controls.stick=Vector2.ZERO
	await aim(1)
	check(s.lesson==7,"touch ADS blue")
	await tap("cover")
	check(Driver._go(s,3.83,-24.),"pass wall edge")
	check(Driver._go(s,3.24,-29.44),"approach mat")
	ticks(9)
	await tap("take_drop",18)
	check(s.lesson==8,"hold down")
	await drawn()
	check_slots(["shotgun","smg","pistol","blade_slot"])
	check(not g.hud._arms.cells.has("rifle"),"old primary removed from weapon bar")
	print("Tutorial touch and ADS ",checks," checks, ",errors," failures")
	g.free()
	quit(0 if errors==0 else 1)

func ticks(n:int)->void:
	for i in n:g.advance(1./30.)

func check_slots(ids:Array)->void:
	var cells:Dictionary=g.hud._arms.cells
	for id in ids:
		var key:String="knife" if id=="blade_slot" else id
		var area:Rect2=cells.get(key,Rect2())
		check(area.has_area() and g.hud.hit(area.get_center())==id,"persistent touch slot "+id)
	if cells.size()!=4:
		check(false,"exactly four training slots")
		return
	var a:Rect2=cells[ids[0]]
	var b:Rect2=cells[ids[1]]
	check(a.get_center().x>g.hud.w*.5 and a.end.y<=b.position.y and a.position.x==b.position.x,"stacked right-hand primaries")
	check(b.end.y<=cells.pistol.position.y and cells.pistol.position.y==cells.knife.position.y,"fixed equipment shares the bottom row")

func point(id:int,position:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=g.hud.origin+position*g.hud.ui_scale
	e.pressed=down
	g.controls.feed(e)

func move(id:int,position:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=g.hud.origin+position*g.hud.ui_scale
	g.controls.feed(e)

func event(id:String,finger:int,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=finger
	e.pressed=down
	if down:
		var point:=Vector2.INF
		for rec in g.hud.zones:
			if rec[0]==id:point=rec[1].get_center()
		check(point.is_finite() and g.hud.hit(point)==id,"button "+id)
		if not point.is_finite():return
		e.position=g.hud.origin+point*g.hud.ui_scale
	g.controls.feed(e)

func drawn()->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func tap(id:String,n:=2)->void:
	await drawn()
	event(id,2,true)
	ticks(n)
	event(id,2,false)

func aim(i:int)->void:
	await drawn()
	event("aim",2,true)
	ticks(17)
	var target:Vector3=Room.PLATES[i]+Vector3.UP*1.25
	for j in 16:
		var dir:Vector3=g.cam.global_basis.inverse()*(target-g.cam.global_position)
		var offset:=Vector2(atan2(dir.x,-dir.z),atan2(-dir.y,-dir.z))
		g.controls.pad_look=(offset*Vector2(8.,11.)).limit_length()
		ticks(1)
	g.controls.pad_look=Vector2.ZERO
	check(s.aim_id==i and s.aim_contact.distance_to(target)<.075,"real bore ray on plate "+str(i))
	event("attack",3,true)
	ticks(2)
	event("attack",3,false)
	ticks(3)
	check(s.marked or i==0,"attack while leaning")
	event("aim",2,false)
	ticks(14)
