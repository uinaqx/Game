## Flight path, line-of-sight and squad safety. Verify the actual 3D rig
## against the aim ray used on every shot, irrespective of render rate.
extends SceneTree
const Mission=preload("res://front/operation.gd")
const Route=preload("res://front/routes.gd")
const Escort=preload("res://front/escort.gd")
const Stage=preload("res://combat/stage.gd")
const Special=preload("res://combat/specialists.gd")
var checks:=0
var failures:=0
var show:=""
var g
var frame:=0
var count_audio:=0
var contacts:=[]
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if ok:return
	failures+=1
	if failures<17:printerr("FAIL ",msg)
func note(cue:String,_a:float,_b:float):
	if cue=="rotorpass":count_audio+=1
func report(key:String,a:Vector3,b:Vector3,_color:Color):
	if key=="flyby":contacts.append([a,b])
func scene():
	var s:=Mission.new()
	s.setup(19,1,{"weapon":"rifle"},Route.plan(19))
	s.foes.clear()
	s.roster.clear()
	s._pool.clear()
	s.total=4;s.pending=0
	s.kills=0;s.lost_mask=0
	s.ally.pos=Vector3(-6.,.0,-38.)
	s.player.pos=Vector3(-7.35,.0,-39.84)
	for role in ["gunner","marksman","warden","sentry"]:
		s._join(role,[Vector3(-.28,.0,-77.4),Vector3(-8.8,.0,-78.),Vector3(1.5,.0,-105.5),Vector3(10.4,.0,-101.)][s.foes.size()],s.foes.size(),-1)
		s.foes.back().ticket=s.foes.size()-1
	s.cue.connect(note)
	s.fx.connect(report)
	return s
func pass_once(hz:int):
	var s=scene()
	var run=s.sortie
	contacts.clear()
	count_audio=0
	run.tick(s,3.)
	check(run.clock<.0,"stay on ground before switch")
	s.task=1
	run.tick(s,.5)
	check(run.clock<.0,"give the squad time to look up")
	s.player.pos=Vector3(-3.,.0,-40.)
	var prior:float=s.stats.damage
	var anchor:float=s.player.hp
	var mate:float=s.ally.hp
	for i in hz*15:
		run.tick(s,1./hz)
		check(run.clock<=12.02,"short pass")
	check(run.fired==8 and run.count==8 and run.impact>0,"eight salvos "+str(hz)+" "+str(run.count)+" hits "+str(run.impact))
	check(contacts.size()==8 and count_audio==1,"one rotor and eight pulses")
	check(s.stats.damage==prior and s.stats.support_damage>.0,"support credit")
	check(s.player.hp==anchor and s.ally.hp==mate,"no friendly fire")
	for i in contacts.size():
		var shot:Array=contacts[i]
		var base:=Escort.location(5.+i*.25)
		check(absf(base.distance_to(shot[0])-Escort.BORE)<.003 and base.direction_to(shot[1]).dot(base.direction_to(shot[0]))>.999,"ray and muzzle "+str(i))
		check(s.space.cast(shot[0],shot[1]).zone=="miss","not through cover")
	check(s.foes[2].hp>0,"commander survives")
	check(run.clock>12. and not run.target.is_finite(),"leaves frame")
func cover():
	var s=scene()
	var point:=Vector3(.0,1.25,-77.4)
	var loc:=Escort.location(5.75)
	check(not s.sortie.line(s,loc,Vector3(9.,1.,-86.)),"switchgear blocks fire")
	check(s.sortie.line(s,loc,point),"clear")
	s.ally.pos=point.slide(Vector3.UP)
	check(not s.sortie.line(s,loc,point),"protect buddy")
	s.ally.pos=Vector3(11.,0.,-39.)
	s.player.pos=point.slide(Vector3.UP)
	check(not s.sortie.line(s,loc,point),"protect hero")
	s.player.pos=Vector3(7.,0.,-34.)
	s.smoke.clouds.append({"center":point,"flight":false,"age":2.,"density":1.,"radius":3.2,"height":2.})
	check(not s.sortie.line(s,loc,point),"smoke")
	s.smoke.clouds.clear()
	s.partner.take_control(s,true)
	s.ally.pos=Vector3(1.5,0.,-105.5)
	var shell={"pos":s.ally.pos+Vector3.UP*.1,"target":s.ally.pos+Vector3.UP*.1,"power":25.,"radius":2.56}
	var old:float=s.ally.hp
	check(s.blast_reaches(shell),"P2 grenade radius")
	s.splash(shell)
	check(s.ally.hp<old and s.player.hp==s.player.max_hp,"P2 takes local damage")
	old=s.ally.hp
	s.ally.invulnerable=.0
	shell.target.z+=3.
	s.splash(shell)
	check(not s.blast_reaches(shell) and s.ally.hp==old,"outside blast")
	s.ally.pos=Vector3(9.,.0,-83.4)
	shell.radius=7.
	shell.target=Vector3(9.,.15,-88.1)
	check(not s.blast_reaches(shell),"cabinet blocks blast")
func photo(label:String):
	if not show:return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	check(pic.save_jpg(show+"/"+label+".jpg",.975)==OK,"shot "+label)
func live():
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.near=.065;cam.far=430.;cam.current=true
	var stage:=Stage.new()
	root.add_child(stage)
	stage.setup(cam,19,1,{"weapon":"sniper"},15,2,false,note)
	var s=stage.sim
	var air=stage.escort
	check(not air.visible,"parked")
	s.task=1
	s.player.pos=Vector3(-3.,.0,-41.25)
	stage.follow=s.player.pos
	stage.yaw=-.25
	stage.pitch=.1
	s.ally.pos=Vector3(-5.,.0,-43.)
	s.foes.clear()
	s._join("warden",Vector3(1.5,.0,-105.5),0,-1)
	s.foes[0].ticket=18
	s.total=1
	for i in 8:
		s.sortie.tick(s,5. if i==0 else .25)
		stage._redraw(1./30.,true)
		check(air.visible,"rendered")
		var origin:=Escort.location(5.+.25*i)
		check(origin.direction_to(s.sortie.target).dot(origin.direction_to(air.muzzle()))>.9999,"art and live bore "+str(i))
		if i in [0,3,6]:
			await photo("run-%d"%i)
			if show:
				cam.fov=24.5
				cam.look_at(origin.lerp(s.sortie.target,.21),Vector3.UP)
				await photo("close-%d"%i)
	s.sortie.tick(s,5.28)
	stage._redraw(.016,true)
	check(not air.visible and not air._flash.visible,"exit")
	stage.free();cam.free()
func run():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		show=args[0]
		DirAccess.make_dir_recursive_absolute(show)
	for hz in [20,24,30,60]:pass_once(hz)
	cover()
	await live()
	print("Air support ",checks," checks, ",failures," failures")
	quit(int(failures>0))
