## godot --path game --resolution 960x540 --script ../tests/foes_frames.gd -- /path/to/frames
## Run the actual deck and controller. The closer angles follow one actor
## for easier inspection of the hands, line of sight, and contact with cover.
extends SceneTree
const Stage=preload("res://combat/stage.gd")
const UP:=Vector3.UP
const DT:=1./60.
var cam:Camera3D
var stage
var out:String
var s
func _initialize()->void: run.call_deferred()
func silent(_event:String,_volume:float,_pitch:float)->void:pass
func load_stage(i:int,index:int=-1)->void:
	if stage:stage.free()
	stage=Stage.new()
	root.add_child(stage)
	stage.setup(cam,i,1,{},572,1,false,silent)
	s=stage.sim
	if index>=0:
		for n in s.foes.size():
			if n==index:continue
			var q=s.foes[n]
			q.hp=0.;q.action="death";q.death_age=5.
		s.target=index
func capture(file:String,eye:Vector3=Vector3.INF,at:Vector3=Vector3.ZERO,fov:float=39.)->void:
	if eye.is_finite():
		cam.look_at_from_position(eye,at,UP)
		cam.fov=fov
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image().save_jpg(out+"/"+file+".jpg",.954)
	assert(result==OK)
	print(file," ",s.elapsed," ",s.foes[s.target].action)
func advance(n:int,held:Dictionary={})->void:
	for _i in n:
		s.tick(DT,Vector2.ZERO,Vector3.INF,held)
		stage.visual(DT)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Provide a capture directory after --")
		quit(1)
		return
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	load_stage(0)
	advance(15)
	await capture("01-hesitate",Vector3(-1.73,1.42,-1.34),Vector3(.12,1.22,-3.6),33.)
	while s.stats.deliberate==0 and s.elapsed<1.:advance(1)
	await capture("02-miss")
	load_stage(6,0)
	var f:Dictionary=s.foes[0]
	f.pos=Vector3(-4.,0.,-1.15)
	f.wait=.8
	f.yaw=PI
	s.player.pos=Vector3(-4.,0.,4.5)
	stage.recenter()
	advance(1,{"attack":true})
	advance(4)
	await capture("03-recoil",Vector3(-2.35,1.64,1.82),Vector3(-4.,1.22,-1.),34.)
	for _i in 60:
		advance(1)
		if f.in_cover and f.phase>.95:break
	assert(f.in_cover)
	await capture("04-crouch")
	await capture("05-cover",Vector3(-1.55,1.42,.58),Vector3(-4.,.87,-1.19),31.)
	for _i in 60:
		advance(1)
		if f.action=="cover" and f.phase<.5:break
	await capture("06-peek",Vector3(-1.55,1.42,.58),Vector3(-4.,1.02,-1.19),31.)
	for _i in 45:
		advance(1)
		if f.warning!="" and f.wind>.31:break
	assert(f.warning!="")
	await capture("07-aim")
	await capture("08-peek",Vector3(-1.55,1.42,.58),Vector3(-4.,1.26,-1.19),31.)
	load_stage(8,0)
	for _i in 180:
		advance(1)
		if s.foes[0].pattern=="charge" and s.foes[0].locked:break
	await capture("09-wind")
	for _i in 75:
		advance(1)
		if s.foes[0].action=="charge" and s.foes[0].phase>.41:break
	assert(s.foes[0].action=="charge")
	var guy:Vector3=s.foes[0].pos
	await capture("10-rush",guy+Vector3(-2.83,1.21,2.37),guy+UP*1.02,37.)
	advance(5)
	await capture("11-closing")
	load_stage(7)
	advance(58)
	await capture("12-reinforcements")
	load_stage(6,0)
	f=s.foes[0]
	f.pos=Vector3(-1.82,0.,-2.)
	f.wait=1.35
	s.player.pos=Vector3(-4.,0.,4.5)
	stage.recenter()
	advance(1,{"attack":true,"aim":true})
	for _i in 45:
		advance(1)
		if f.seek_time>0. and f.vel.length()>3.:break
	await capture("13-step",Vector3(-.5,1.67,1.42),Vector3(-2.33,1.09,-1.83),37.)
	for _i in 60:
		advance(1)
		if f.in_cover and f.phase>.99:break
	await capture("14-tuck",Vector3(-.5,1.67,1.42),Vector3(-2.33,1.09,-1.83),37.)
	cam.free()
	stage.free()
	quit()
