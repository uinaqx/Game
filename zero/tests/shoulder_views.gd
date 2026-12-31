## Replay the camera with normal game input. For visual checks, append a folder.
extends SceneTree
const T=preload("res://combat/range_targets.gd")
const Stage=preload("res://combat/stage.gd")
const Pilot=preload("pilot.gd")
const DT:=1./60.
var g
var d:=""
var nerr:=0
var samples:=0
var frames:=0

func _initialize():run.call_deferred()
func record(ok:bool,why:String)->void:
	samples+=1
	if ok:return
	if nerr<18:printerr("FAIL ",why)
	nerr+=1

func take(label:String)->void:
	if d!="":
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		record(root.get_texture().get_image().save_jpg(d.path_join(label+".jpg"),.97)==OK,"capture")
		frames+=1

func shoot_at(v:Vector3,ads:bool=true)->void:
	var scene=g.fight
	var px:Vector2=g.cam.unproject_position(v)
	scene.drive(DT,Vector2.ZERO,Vector2.ZERO,{"aim":ads,"mouse_ads":ads,"new_pointer":true},px)
	for i in 29:scene.drive(DT,Vector2.ZERO,Vector2.ZERO,{"aim":ads,"mouse_ads":ads},px)

func check_range()->void:
	g.practice_range()
	await take("free")
	var s=g.fight
	var sim=s.sim
	for i in [0,2,3,6]:
		var f=sim.foes[i]
		for part in ["body","head"]:
			var anchor:Vector3=f.panel*(T.BODY_CENTER if part=="body" else T.HEAD_CENTER)
			s.release_inputs()
			if i==3 or i==6:
				s._range_assist=true
				sim.target=i
				s.recenter()
				s._camera(.1,true)
			shoot_at(anchor)
			var screen:Vector2=g.cam.unproject_position(anchor)
			var error:float=screen.distance_to(s.reticle_px())
			var zone:String=sim.aim_zone
			var id:int=sim.aim_id
			record(error<3.5 or (id!=i and zone!="miss"),"aim transition "+str([i,part,error,zone,id]))
			record(s.actors[0].visible,"character visible")
			await take("ads%d-%s"%[i,part])
			var from:Vector3=g.cam.global_position
			s.swap_shoulder()
			var overlap:=.0
			var drift:=.0
			for k in 26:
				s.drive(DT,Vector2.ZERO,Vector2.ZERO,{"aim":true,"mouse_ads":true},screen)
				var px:Vector2=g.cam.unproject_position(anchor)
				drift=maxf(drift,px.distance_to(screen))
				var at:Vector3=s.actors[0].point("eyes")
				var cam:Vector3=g.cam.global_position
				var ray:Vector3=cam.direction_to(anchor)
				var off:float=(at-cam).cross(ray).length()
				if off<.118:overlap+=DT
				if i==0 and part=="body" and k in [1,2,3,6,23]:await take("change%02d"%k)
			var moved:float=from.distance_to(g.cam.global_position)
			record(drift<2.6,"shoulder target drift "+str([i,part,drift]))
			record(moved>.5 and overlap<.122,"shoulder sight "+str([i,part,moved,overlap]))
			print("Target ",i," ",part," ",zone," ",id," delta ",snappedf(error,.01)," drift ",snappedf(drift,.01)," eye ",snappedf(overlap,.001))
	s.release_inputs()
	s.recenter()
	s.visual(.1)
	for q in [0,2]:
		s.refresh_detail(q,false)
		for j in [0,1,2]:
			var x:Vector3=[Vector3(0.,0.,4.2),Vector3(-5.78,0.,2.5),Vector3(9.14,0.,4.)][j]
			sim.player.pos=x
			s.follow=x
			s.scope=1.
			sim.aiming=true
			for rg in 12:
				for p in [-.8,-.48,-.16,.0,.26,.58]:
					s.manual=true
					s.yaw=TAU*rg/12.
					s.pitch=p
					sim.player.yaw=s.yaw
					sim.player.pitch=p
					sim.player.action="aim"
					s._pose(sim.player,.18)
					s._camera(.016,true)
					verify(s,"range")
					if q==2 and rg in [0,8] and p in [-.48,.0,.58]:
						await take("wall%d-%02d-%d"%[j,rg,roundi(p*100.)])
	g.purge()

func verify(s,label:String)->void:
	var eye:Vector3=g.cam.global_position
	var mid:Vector3=s.sim.player.pos+Vector3.UP*1.47
	var r:float=s._sweep(mid,eye)
	record(eye.is_finite() and g.cam.global_basis.is_finite() and absf(g.cam.global_basis.determinant()-1.)<.001,label+" transform")
	record(eye.y>.32 and eye.y<7.08 and r+.018>=eye.distance_to(mid),label+" clip "+str([r,mid,eye]))
	var minimum:=35.
	if s.magnify>.0:
		record(s.sim.player.hand=="sniper" or s.magnify<.001,label+" scope mounted on rifle")
		minimum=Stage.Optic.fov(35.,.0,s.magnify)-.001
	record(g.cam.fov>=minimum and g.cam.fov<=90.,label+" lens "+str([g.cam.fov,s.magnify]))

func real_play(which:int)->void:
	seed(3407+which)
	g.practice_fight(which)
	var pilot:=Pilot.new()
	var s=g.fight
	var high:=0
	var blocked:=0
	var count:=0
	var aiming:=0
	var lead:=0
	var critical:=0
	for t in 1400:
		pilot.step(s.sim,1./30.)
		s.visual(1./30.)
		if s.sim.won or s.sim.lost:break
		g.age=t/30.
		g.guide_timer=0.
		verify(s,"site"+str(which))
		var contact:Vector3=s._target()
		if not contact.is_finite():continue
		count+=1
		var shaft:Vector3=g.cam.global_position.direction_to(contact)
		var at:Vector3=s.actors[0].point("eyes")
		var ray:float=(at-g.cam.global_position).cross(shaft).length()
		if ray<.16:blocked+=1
		if s.scope>.9:aiming+=1
		var pix:Vector2=g.cam.unproject_position(contact)
		if g.cam.is_position_behind(contact) or not g.cam.get_viewport().get_visible_rect().has_point(pix):high+=1
		if s._cam_dist<=.48:critical+=1
		if absf((s.sim.player.pos-contact).length())<2.45:lead+=1
		if t in [1,14,48,83,130,165,243,339] and which in [0,2,6,8,10]:await take("field-%02d-%03d"%[which,t])
	print("Battle ",which," ",count," shots ",aiming," close ",lead," offscreen ",high," eyes ",blocked," tight ",critical," won ",s.sim.won)

func run():
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0:
		d=args[0]
		DirAccess.make_dir_recursive_absolute(d)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.shelf.prefs.sound=false
	g.shelf.prefs.quality=2 if d!="" else 0
	root.add_child(g)
	g.set_process(false)
	g.controls.touch=root.size.aspect()<1.05
	g.apply()
	await process_frame
	if "field" not in args:await check_range()
	if "range" not in args:
		for i in [0,2,6,8,10] if d!="" and "full" not in args else range(12):
			await real_play(i)
	g.purge()
	g.free()
	print("Shoulder cameras ",samples," checks, ",frames," frames, ",nerr," failures")
	quit(int(nerr>0))
