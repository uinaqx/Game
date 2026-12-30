## A repeatable shooting lane. Exercise the same guard button in free space,
## at the concrete barrier and after sidestepping beyond its edge.
extends SceneTree
const Stage=preload("res://combat/stage.gd")
const Faces=preload("res://combat/range_targets.gd")
const DT:=1./60.
const NEAR:=Vector3(-3.74,0.,2.53)
const AIM:=Vector3(-5.41,1.693,-12.3)
const GUARD:={"guard":true}
var g
var stage:Stage
var checks:=0
var failures:=0
var folder:=""
var cam:Camera3D
var hero
var p:Dictionary
var s
var ear:=.0
var step_error:=.0
var last:=Vector3.INF
var events:=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		if failures<18:printerr("FAIL ",reason)
		failures+=1

func frames(n:int,held:Dictionary,move:Vector2=Vector2.ZERO)->void:
	for i in n:
		stage.drive(DT,move,Vector2.ZERO,held,cam.unproject_position(AIM))
		var at:Vector3=hero.point("eyes")
		if last.is_finite():step_error=maxf(step_error,at.distance_to(last))
		last=at
		check(at.is_finite() and cam.global_position.is_finite(),"pose")
		for foot in ["foot_l","foot_r"]:
			var shoe:Transform3D=hero.global_transform*hero.bones[foot]
			var low:=minf((shoe*Vector3(.0,-.084,-.191)).y,(shoe*Vector3(.0,-.084,.088)).y)
			check(low>-.043,"boot "+str([foot,p.action,low]))

func capture(label:String)->void:
	if folder=="":return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(folder+"/"+label+".jpg",.96)==OK,label)

func side(label:String)->void:
	if folder=="":return
	var old:=cam.global_transform
	var lens:=cam.fov
	g.hud.hide()
	cam.look_at_from_position(p.pos+Vector3(2.33,1.17,-.30),p.pos+Vector3.UP*.78,Vector3.UP)
	cam.fov=45.
	await capture(label)
	cam.global_transform=old
	cam.fov=lens
	g.hud.show()

func shot(hit:Dictionary)->void:
	events.append([s.remaining,hit.manual,hit.target])

func run()->void:
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.controls.touch=false
	g.shelf.prefs.quality=2 if folder!="" else 0
	g.apply()
	g.practice_range()
	stage=g.fight
	hero=stage.actors[0]
	s=stage.sim
	s.shot.connect(shot)
	p=s.player
	cam=g.cam
	frames(20,GUARD)
	check(not p.in_cover and s.guarding,"open lane guard")
	frames(19,{"guard":true,"attack":true})
	check(s.stats.shot==0,"no guard fire in the open")
	frames(28,{})
	p.pos=NEAR;stage.follow=NEAR;last=Vector3.INF
	stage.yaw=0.;stage._camera(DT,true)
	frames(40,{})
	await capture("00-standing")
	ear=hero.point("eyes").y
	frames(35,GUARD)
	print("Cover eyes ",ear," to ",hero.point("eyes").y," muzzle ",hero.point("muzzle"))
	check(p.at_lip and p.in_cover and not p.exposed and s.guarding,"crouch")
	check(ear-hero.point("eyes").y>.35 and hero.point("eyes").y<=1.12,"helmet lowered")
	check(s.space.shield_from(AIM,p.pos).is_finite(),"line of fire protected")
	check(not s.space.shield_from(p.pos+Vector3.RIGHT*4.,p.pos).is_finite(),"no magical protection from flank")
	await capture("01-crouch")
	await side("02-knee")
	frames(21,{"guard":true,"aim":true})
	check(p.exposed and not s.guarding and not p.in_cover and stage.scope>.95,"rise for sights")
	await capture("03-sight")
	frames(1,{"guard":true,"aim":true,"attack":true})
	check(s.last_shot.zone=="head" and s.last_shot.target==3 and s.last_shot.manual,"over cover")
	await capture("04-shot")
	frames(9,GUARD)
	check(p.exposed and not p.in_cover,"hold through cycle")
	frames(31,GUARD)
	check(p.in_cover and s.guarding and not p.exposed,"return under cover")
	s.press("reload")
	frames(33,GUARD)
	check(p.reload>0. and p.in_cover and not p.exposed,"reload hidden")
	await capture("05-reload")
	await side("06-belt")
	frames(62,GUARD)
	check(s.stats.reload==1 and p.ammo==p.capacity and p.in_cover,"finish under cover")
	frames(8,{"guard":true,"attack":true})
	check(s.stats.shot>1 and p.exposed,"fire from crouch")
	frames(32,GUARD)
	frames(9,GUARD,Vector2.RIGHT)
	await side("07-step")
	frames(130,GUARD,Vector2.RIGHT)
	check(not p.at_lip and not p.in_cover,"leave barrier")
	g.practice_range()
	stage=g.fight;s=stage.sim
	events.clear()
	s.shot.connect(shot)
	stage.select_target()
	s.press("special")
	stage.recenter()
	for i in 900:
		if i%60==0:stage.select_target()
		stage.drive(1./30.,Vector2.ZERO,Vector2.ZERO,{"attack":true},Vector2.INF)
	check(s.remaining==0 and s.lap.shots>=90,"challenge clock")
	for ev in events:check(ev[1],"assisted shot in timed range")
	check(s.lap.hits<s.lap.shots*.38,"trigger alone cannot win "+str(s.lap))
	print("Standing challenge ",s.lap," peak head displacement ",step_error)
	check(step_error<.238,"motion continuity "+str(step_error))
	g.purge();g.free()
	print("Player cover ",checks," checks ",failures," failures")
	quit(int(failures>0))
