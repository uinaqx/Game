## godot --headless --path game --script ../tests/range_check.gd
## No campaign, input driver, display or storage needed.
extends SceneTree
const RangeSim=preload("res://combat/range_sim.gd")
const Faces=preload("res://combat/range_targets.gd")
const EYE:=Vector3(.54,1.68,5.95)
var errors:=0
var count:=0
var completed:Array[int]=[]

func check(ok:bool,description:String)->void:
	count+=1
	if not ok:
		errors+=1
		print("FAIL ",description)

func frames(s:RangeSim,n:int,held:Dictionary={},move:=Vector2.ZERO)->void:
	for i in n:s.tick(s.DT,move,Vector3.INF,held)

func start()->RangeSim:
	var s:=RangeSim.new()
	s.setup(12,1,{"burst":1,"mag":1},s.map())
	return s

func shoot(s:RangeSim,id:int,local:Vector3)->Dictionary:
	var p:Vector3=s.foes[id].panel*local
	s.set_aim_ray(EYE,EYE.direction_to(p))
	s.press("attack")
	frames(s,1,{"aim":true})
	return s.last_shot

func alignment()->void:
	var s:=start()
	check(s.player.hand=="rifle" and s.player.ammo==20 and s.player.capacity==20,"independent rifle loadout")
	check(s.space.clear(s.player.pos) and s.foes.size()==10,"clear firing position and ten plates")
	var t:=Faces.new()
	for foe in s.foes:
		var at:Vector3=foe.pos
		var center:=t.pose(foe)
		for point in [center.sternum,foe.panel*Faces.HEAD_CENTER]:
			var ray:=t.trace(s.space,s.foes,point+Vector3.BACK,point+Vector3.FORWARD)
			check(ray.uid==foe.uid and ray.point.distance_to(point)<.001,"plate registration")
			check(ray.zone==("body" if point==center.sternum else "head"),"zone alignment")
		var off:=at+Vector3(.19,1.71,.0)
		check(t.trace(s.space,s.foes,off+Vector3.BACK,off+Vector3.FORWARD).target<0,"neck clearance")
		var pole:=at+Vector3.UP*.44
		var mount:=t.trace(s.space,s.foes,pole+Vector3.BACK,pole+Vector3.FORWARD)
		check(mount.target<0 and mount.zone=="cover" and mount.material=="armor","stalk stops a round without scoring")
	var hit:=shoot(s,0,Faces.BODY_CENTER)
	check(hit.target==0 and hit.zone=="body" and hit.material=="armor" and hit.plate,"chest from shoulder camera")
	check(is_equal_approx(hit.damage,18.*1.09*1.05) and not hit.killed,"rifle damage")
	var center:Dictionary=s.foes[0]
	check(center.chips.size()==1 and center.chips[0].distance_to(Faces.BODY_CENTER)<.001,"anchored impact")
	frames(s,10)
	check(center.panel.basis.z.y!=0.,"hinge displacement")
	frames(s,25)
	var head:=shoot(s,0,Faces.HEAD_CENTER)
	check(head.zone=="head" and is_equal_approx(head.damage,18.*1.09*s.HEAD_DAMAGE.rifle*1.5),"head damage")
	check(head.killed and center.hp==0. and s.practice.heads==1 and s.practice.shots==2,"practice takedown")
	frames(s,20)
	check((center.panel*Faces.HEAD_CENTER).y<.55 and s.aim_id!=0,"lowered plate inactive")
	frames(s,100)
	check(center.hp==center.max_hp and center.chips.is_empty(),"fresh target")
	check(not s.won and not s.lost and s.practice.hits==2,"free practice continues")
	var wall:=s.space.cast(Vector3(-3.53,.86,4.),Vector3(-3.53,.86,-4.))
	check(wall.zone=="cover" and wall.material=="concrete" and wall.normal==Vector3.BACK,"concrete contact")
	var rear:=s.space.cast(Vector3(.03,1.48,-3.),Vector3(.03,1.48,-30.))
	check(rear.zone=="cover" and absf(rear.point.z+16.98)<.002,"backstop contact")
	frames(s,67,{},Vector2.UP)
	check(s.space.clear(s.player.pos) and s.player.pos.z>=s.layout.bounds.position.y,"firing line stop")
	frames(s,2,{"guard":true})
	check(not s.player.in_cover,"ankle-height firing line is not a barricade")
	s.player.pos=Vector3(-3.74,.0,2.49)
	frames(s,16,{"guard":true})
	check(s.player.in_cover and s.player.cover_weight>.9,"shared cover action")

func magazines()->void:
	var s:=start()
	shoot(s,0,Faces.BODY_CENTER)
	frames(s,20)
	s.press("reload")
	frames(s,33)
	s.press("reverse")
	frames(s,1)
	check(s.player.hand=="pistol" and s.player.gun=="pistol" and s.player.ammo==9,"loaded sidearm")
	var head:=shoot(s,0,Faces.HEAD_CENTER)
	check(head.weapon=="pistol" and head.zone=="head" and head.killed,"pistol headshot")
	frames(s,30)
	s.press("switch")
	frames(s,1)
	check(s.player.hand=="rifle" and s.player.ammo==19 and s.player.reload_saved>.2 and s.player.reload>0.,"banked reload")
	frames(s,64)
	check(s.player.ammo==20 and s.stats.reload==1,"finished reload")
	s.press("dodge")
	s.press("switch")
	frames(s,42)
	for action in ["heal","heavy","ultimate"]:s.press(action)
	frames(s,8)
	check(s.player.hand!="knife" and s.stats.heavy==0 and s.stats.ultimate==0,"guns only")
	s.press("pistol")
	frames(s,1)
	check(s.player.hand=="pistol" and s.player.ammo==8,"preserved sidearm magazine")

func challenge()->void:
	var s:=start()
	s.completed.connect(func(value:int):completed.append(value))
	s.record=12
	var before:Vector3=s.foes[1].pos
	frames(s,65)
	check(s.foes[1].pos.distance_to(before)>1.,"live trolley")
	s.press("special")
	check(s.foes[1].pos.distance_to(before)<.001,"repeatable start")
	var head:=shoot(s,1,Faces.HEAD_CENTER)
	check(head.zone=="head" and head.target==1 and head.get("points",0)==20,"moving headshot double")
	s.press("special")
	check(completed.is_empty() and s.record==12 and s.remaining==0,"cancel has no result")
	s.press("special")
	check(s.lap.points==0 and s.player.ammo==s.player.capacity and s.foes[1].hp>0.,"fresh run")
	frames(s,35)
	var body:=shoot(s,0,Faces.BODY_CENTER)
	check(body.killed and body.get("points",0)==5,"single shot drops timed plate")
	frames(s,36)
	var normal:=shoot(s,2,Faces.HEAD_CENTER)
	check(normal.get("points",0)==10,"stationary headshot")
	frames(s,36)
	var runner:=shoot(s,1,Faces.BODY_CENTER)
	check(runner.get("points",0)==10,"moving body")
	frames(s,s.remaining-1)
	check(completed.is_empty() and s.remaining==1 and s.result_left==0.,"30 seconds, no early finish")
	frames(s,1)
	check(completed==[25] and s.record==25 and s.improved and s.result_left>4.9,"one record per complete run")
	check(s.lap.shots==3 and s.lap.hits==3 and s.lap.heads==1,"separate challenge counters")
	shoot(s,0,Faces.BODY_CENTER)
	check(s.practice.shots==1 and s.lap.shots==3 and not s.won,"practice resumes immediately")
	s.press("special")
	for i in 120:s.tick(.25,Vector2.ZERO,Vector3.INF,{})
	check(completed==[25,0] and s.record==25 and not s.improved,"best survives a slower frame rate")
	frames(s,361,{"attack":true})
	check(completed.size()==2 and s.result_left==0. and s.stats.reload>0,"unlimited free reloads")

func _initialize()->void:
	alignment()
	magazines()
	challenge()
	check(count>=83,"completed all training cases")
	print("Training range ",count," checks, ",errors," issues")
	quit(int(errors>0))
