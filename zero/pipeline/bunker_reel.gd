## A cut of the real campaign with scripted inputs. Each new shot uses an
## ordinary save or an explicit camera / actor mark. No grading, replacement
## music or simulated HUD. No release data or user profile is written.
## godot --path game --resolution 1280x720 --script ../pipeline/bunker_reel.gd --write-movie PATH.avi --fixed-fps 30
extends SceneTree
const Keys=preload("../tests/campaign_keys.gd")
const DT:=1./30.
const END:=918
var g
var keys:Keys
var frame:=-1
var mode:=""
var sim
var series:=false
var aim_age:=0
var prev_aim:=-1
var snapshots:=""
var frames_to_save:=[5,39,73,109,132,149,174,201,230,269,289,312,344,379,417,435,449,475,497,535,576,611,631,647,661,683,704,752,782,820,838,865,885,905]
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
	g.shelf.taught.bunker=true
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

func mark(n:int,where:Vector3,angle:float,tilt:float=-.09)->void:
	g.practice_fight(n)
	sim=g.fight.sim
	seek_actor(where,angle,tilt)
	series=false;prev_aim=-1;aim_age=0

func guide(id:int,at:Vector3,limit:float,damp:float=.3)->float:
	var view:Camera3D=g.cam
	var ray:=view.global_position.direction_to(at)
	var basis:Basis=view.global_basis
	var local:=basis.transposed()*ray
	var err:=Vector2(atan2(local.x,-local.z),-asin(local.y))
	var step:=atan(tan(deg_to_rad(view.fov)*.5)*2./720.)*1.68
	if prev_aim!=id:aim_age=0
	prev_aim=id
	aim_age+=1
	look_delta((err*damp).limit_length(limit)/step)
	return err.length()

func engage()->void:
	var view:Camera3D=g.cam
	var best:=INF
	var id:=-1
	var aim:=Vector3.ZERO
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp<1. or f.entry>=0:continue
		var pt:Vector3=f.pos+Vector3.UP*1.49
		var delta:=pt-view.global_position
		if -view.global_basis.z.dot(delta)<.5 or sim.space.cast(view.global_position,pt).zone!="miss":continue
		var cost:=delta.length()+5.4*delta.angle_to(-view.global_basis.z)-(8. if i==prev_aim else .0)
		if cost<best:best=cost;id=i;aim=pt
	var shoot:=false
	if id>=0:
		var err:=guide(id,aim,.064)
		shoot=aim_age>4 and err<.062 and sim.player.ammo>0
	if shoot!=series:button(MOUSE_BUTTON_LEFT,shoot)
	series=shoot

func capture(name:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(snapshots+"/"+name+".jpg",.955)

func tick()->void:
	# The first cut begins at spawn. Normal foot movement and Z approach.
	if frame==0:
		mark(7,Vector3(.0,.0,4.),.0)
		keys.key(KEY_A,true);keys.key(KEY_W,true)
	if frame==4:keys.tap(KEY_2)
	if frame==16:keys.key(KEY_A,false)
	if frame==22:keys.key(KEY_W,false);keys.tap(KEY_Z)
	if frame==30:keys.key(KEY_D,true)
	if frame==40:keys.key(KEY_D,false)
	if frame==55:button(MOUSE_BUTTON_RIGHT,true)
	if frame>=58 and frame<99:
		var f:Dictionary=sim.foes[1]
		if f.hp>0.:
			var skull:Vector3=sim._barrel.targets.pose(f).head.origin
			var err:=guide(1,skull+Vector3.UP*.098+f.vel*.074,.047,.446)
			if err<.026 and frame>78 and sim.stats.shot==0:keys.tap(KEY_J)
	if frame==99 and sim.stats.shot==0:keys.tap(KEY_J)
	if frame==108:button(MOUSE_BUTTON_RIGHT,false)
	if frame==133:
		print("Peek ",sim.stats.peeks," suppressed ",sim.stats.masked," hit ",sim.last_shot.get("zone","none")," alarms ",sim.alarms)
		# Coming up the aisle behind a moving guard. Turn the operator and
		# move backwards with the live pair of rigs, then lower him.
		mark(7,Vector3(3.46,.0,-3.91),PI*.5,-.128)
		keys.tap(KEY_CTRL);keys.key(KEY_W,true)
	if frame>134 and frame<205 and sim.behind()>=0 and sim.stats.quiet==0 and sim.knock<0:
		keys.key(KEY_W,false);keys.tap(KEY_F)
		print("Grab ",frame)
	if frame==211:
		keys.key(KEY_W,false);keys.tap(KEY_F)
		print("Haul ",sim.haul.active())
	if frame==232:keys.key(KEY_S,true)
	if frame>=243 and frame<278:look_delta(Vector2(10.*sin((frame-243)*PI/35.),-2.55))
	if frame==267:keys.key(KEY_D,true)
	if frame==292:keys.key(KEY_S,false);keys.key(KEY_D,false)
	if frame==297:keys.tap(KEY_F)
	if frame==322:
		print("Dragged ",sim.stats.drags," displaced ",sim.foes[0].pos," alarms ",sim.alarms)
		# Review a second encounter. Start after a restraint with a patrol
		# about to round the corner. Normal perception and radio timings.
		mark(7,Vector3(-1.82,.0,1.3),-.202,-.116)
		keys.tap(KEY_2);keys.tap(KEY_Z)
		var f:Dictionary=sim.foes[0]
		f.pos=Vector3(1.39,.0,-4.06);f.yaw=.12;f.dwell=1.02
		sim.player.pos=Vector3(1.47,.0,-2.96)
		# Use the same restraint and pose clock as play for the initial state.
		sim.wall.release(sim);sim.use()
		for j in 42:sim.tick(1./60.,Vector2.ZERO,Vector3.INF,{})
		var patrol:Dictionary=sim.foes[1]
		patrol.pos=Vector3(1.42,.0,-9.26);patrol.yaw=PI;patrol.dwell=.64
		seek_actor(Vector3(-1.82,.0,1.29),-.25,-.079)
		keys.tap(KEY_Z)
	if frame==409:keys.tap(KEY_CTRL)
	if frame>412 and frame<477:
		var target:Vector3=sim.foes[1].pos+Vector3.UP*.94
		guide(1,target,.018,.125)
	if frame==479:keys.tap(KEY_G)
	if frame==498:
		print("Reported ",sim.stats.reports," search ",sim._searching," contact ",sim._contact)
		mark(9,Vector3(-4.01,.0,2.95),.0,-.129)
		keys.key(KEY_W,true)
	if frame==509:keys.key(KEY_W,false);keys.tap(KEY_Z)
	if frame==534:button(MOUSE_BUTTON_RIGHT,true)
	if frame>=539 and frame<611:engage()
	if frame==611:
		button(MOUSE_BUTTON_LEFT,false);button(MOUSE_BUTTON_RIGHT,false)
		keys.tap(KEY_R);series=false
	if frame==653:button(MOUSE_BUTTON_RIGHT,true)
	if frame>=657 and frame<717:engage()
	if frame==717:
		button(MOUSE_BUTTON_LEFT,false);button(MOUSE_BUTTON_RIGHT,false)
	if frame==739:
		print("Loud ",sim.stats.shot," absorbed ",sim.stats.absorbed," kills ",sim.kills," flank ",sim.stats.flanks)
		mark(11,Vector3(-7.98,.0,-19.14),-.965,-.145)
		keys.tap(KEY_CTRL)
	if frame>=745 and frame<868:
		var p:Vector3=sim.player.pos
		var next:Vector3=Vector3(-8.28,.0,-21.71) if p.z> -21.51 else sim.exit_point()
		keys.steer(Vector2(next.x-p.x,next.z-p.z).normalized().rotated(g.fight.yaw),false)
		if sim.at_exit():keys.steer(Vector2.ZERO,false)
	if frame==868:
		keys.steer(Vector2.ZERO,false)
		print("Exit ",sim.at_exit()," alarms ",sim.alarms," at ",sim.player.pos)
		keys.tap(KEY_F)
	if frame==899:g.menu()
	g.advance(DT)
	if frame%30==0 or mode!=g.sound._mode:
		mode=g.sound._mode
		if g.mode=="fight":print(frame," ",mode," ",sim.player.pos," ",sim.player.action," shots ",sim.stats.shot," hp ",snappedf(sim.player.hp,.1)," ",sim.prompt())
		else:print(frame," ",mode," ",g.mode," ",g.beat.get("id"))
	if snapshots!="" and frame in frames_to_save:capture("%03d"%frame)
func _process(_dt:float)->bool:
	if frame<0:return false
	if frame>=END:
		print("Bunker reel complete ",frame)
		g.purge();g.free()
		return true
	tick()
	frame+=1
	return false
