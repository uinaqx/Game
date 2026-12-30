## A cut of the real campaign with scripted inputs. Each new shot uses an
## ordinary save or an explicit camera / actor mark. No grading, replacement
## music or simulated HUD. No release data or user profile is written.
## godot --path game --resolution 1280x720 --script ../pipeline/yard_reel.gd --write-movie PATH.avi --fixed-fps 30
extends SceneTree
const Keys=preload("../tests/campaign_keys.gd")
const DT:=1./30.
const END:=893
var g
var keys:Keys
var frame:=-1
var mode:=""
var sim
var series:=false
var aim_age:=0
var prev_aim:=-1
var snapshots:=""
var frames_to_save:=[2,54,89,149,182,202,232,263,306,343,374,386,397,409,417,422,429,435,442,456,476,496,514,527,544,567,583,602,633,672,717,742,762,791,835,876]
func _initialize()->void:start.call_deferred()
func start()->void:
	seed(71874)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true
	root.add_child(g);g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	g.shelf.prefs.quality=1 if args.is_empty() else int(args[0])
	if args.size()>1:
		snapshots=args[1]
		DirAccess.make_dir_recursive_absolute(snapshots)
	g.shelf.prefs.difficulty=1
	g.shelf.prefs.music=4;g.shelf.prefs.effects=3;g.shelf.prefs.voice=4
	g.apply()
	g.sound._rng.seed=783
	g.sound.unlock()
	g.controls.touch=false;g.controls.pad=false
	g.run=g.Store.start(1304)
	g.run.choice=0
	keys=Keys.new(g)
	frame=0

func seek_actor(position:Vector3,angle:float,tilt:float)->void:
	var stage=g.fight
	sim=stage.sim
	sim.player.pos=position;sim.player.yaw=angle;sim.player.vel=Vector3.ZERO
	stage.follow=position;stage.yaw=angle;stage.pitch=tilt
	stage._redraw(.0,true)

func look_delta(v:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.relative=v
	g._input(e)

func button(id:int,state:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=g.get_viewport().get_visible_rect().get_center()
	e.button_index=id;e.pressed=state
	g._input(e)

func fight()->void:
	var view:Camera3D=g.cam
	var best:=INF
	var id:=-1
	var aim:=Vector3.ZERO
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp<1. or f.entry>=0:continue
		var pt:Vector3=f.pos+Vector3.UP*1.42
		var delta:=pt-view.global_position
		if -view.global_basis.z.dot(delta)<.5 or sim.space.cast(view.global_position,pt).zone!="miss":continue
		var cost:=delta.length()+4.8*delta.angle_to(-view.global_basis.z)-(7. if i==prev_aim else .0)
		if cost<best:best=cost;id=i;aim=pt
	if prev_aim!=id:aim_age=0
	prev_aim=id
	var shoot:=false
	if id>=0:
		aim_age+=1
		var ray:=view.global_position.direction_to(aim)
		var basis:Basis=view.global_basis
		var local:=basis.transposed()*ray
		var err:=Vector2(atan2(local.x,-local.z),-asin(local.y))
		var step:=atan(tan(deg_to_rad(view.fov)*.5)*2./720.)*1.68
		var shake:=Vector2(.00168*sin(frame*.13),.00112*cos(frame*.22))
		look_delta((err*.297+shake).limit_length(.041)/step)
		shoot=frame>551 and aim_age>6 and err.length()<.047 and sim.player.ammo>0 and frame<720
		if shoot and sim.player.pos.distance_to(sim.foes[id].pos)>18.:shoot=posmod(frame,14)<7
	if shoot!=series:button(MOUSE_BUTTON_LEFT,shoot)
	series=shoot
	if frame==579:button(MOUSE_BUTTON_RIGHT,true)
	if frame==665:button(MOUSE_BUTTON_RIGHT,false)
	if frame==691:keys.key(KEY_W,true)
	if frame==723:
		keys.key(KEY_W,false)
		keys.tap(KEY_R)

func capture(name:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(snapshots+"/"+name+".jpg",.93)
func tick()->void:
	if frame==49:g.enter(g.lookup.fidget)
	if frame==186:g.enter(g.lookup.habit)
	if frame==238:
		g.enter(g.lookup.inspection);sim=g.fight.sim
	if frame==247:keys.tap(KEY_CTRL)
	if frame==249:keys.key(KEY_W,true)
	if frame>=257 and frame<276:look_delta(Vector2(11.*sin((frame-257)*PI/19.),.7))
	if frame==277:keys.tap(KEY_G)
	if frame>=289 and frame<321:look_delta(Vector2(-7.*sin((frame-289)*PI/32.),-.35))
	if frame==304:keys.key(KEY_W,false)
	if frame==367:
		g.enter(g.lookup.inspection)
		keys.tap(KEY_CTRL)
		seek_actor(Vector3(2.87,.0,-3.56),PI*.5,-.085)
		keys.key(KEY_W,true)
	if frame>=371 and frame<=430 and sim.knock<0 and sim.kills==0 and sim.behind()>=0:
		keys.key(KEY_W,false)
		keys.tap(KEY_F)
		print("Silent contact ",frame)
	if frame==447:
		keys.key(KEY_W,false)
		print("Quiet ",sim.stats.quiet," alarms ",sim.alarms)
		seek_actor(Vector3(-9.14,.0,-15.35),-.21,-.143)
		keys.key(KEY_W,true)
	if frame==472:keys.key(KEY_W,false)
	if frame==482:keys.tap(KEY_F)
	if frame>=495 and frame<527:look_delta(Vector2(-26.*sin((frame-495)*PI/40.),-6.2))
	if frame==493:keys.key(KEY_A,true)
	if frame==523:keys.key(KEY_A,false)
	if frame==527:
		print("Reader selected ",sim.power," lamps ",sim.lamp_on()," alerts ",sim.alarms)
		g.practice_fight(13);sim=g.fight.sim
		seek_actor(Vector3(-.17,.0,2.29),.0,-.018)
	if frame>=527 and frame<759:fight()
	if frame==759:
		print("Under fire ",sim.stats.shot," rounds, hits ",sim.stats.shot_hits," kills ",sim.kills," alarm ",sim.alarms)
		button(MOUSE_BUTTON_LEFT,false)
		button(MOUSE_BUTTON_RIGHT,false)
		g.enter(g.lookup.helmet)
	if frame==868:g.menu()
	g.advance(DT)
	if frame%30==0 or mode!=g.sound._mode:
		mode=g.sound._mode
		if g.mode=="fight":print(frame," ",mode," ",sim.player.pos," ",sim.player.action," shots ",sim.stats.shot," hp ",snappedf(sim.player.hp,.1)," ",sim.prompt())
		else:print(frame," ",mode," ",g.mode," ",g.beat.get("id"))
	if snapshots!="" and frame in frames_to_save:capture("%03d"%frame)
func _process(_dt:float)->bool:
	if frame<0:return false
	if frame>=END:
		print("Yard reel complete ",frame)
		g.purge();g.free()
		return true
	tick()
	frame+=1
	return false
