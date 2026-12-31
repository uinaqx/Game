## godot --headless --path game --script ../tests/optic.gd
## With a renderer, append -- <output folder> to inspect the live HUD.
extends SceneTree
const Optic=preload("res://ui/optic.gd")
const Plates=preload("res://combat/range_targets.gd")
const Passage=preload("res://world/passage.gd")
const Link=preload("res://world/link_walk.gd")
const Sight=preload("res://cast/op_sight.gd")
const DT:=1./60.
const HELD:={"aim":true,"mouse_ads":true,"free_sight":true}
var view:Viewport
var g
var stage
var cam:Camera3D
var folder:=""
var checks:=0
var failed:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,title:String)->void:
	checks+=1
	if ok:return
	if failed<25:printerr("FAIL ",title)
	failed+=1

func photograph(label:String)->void:
	if folder.is_empty():return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(view.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"saved "+label)

func step(held:Dictionary=HELD,pointer:=Vector2.INF)->void:
	stage.drive(DT,Vector2.ZERO,Vector2.ZERO,held,pointer)

func center()->Vector2:
	return view.get_visible_rect().get_center()

func _aim(id:int,head:bool,hold:=true)->Vector3:
	var sim=stage.sim
	var anchor:Vector3=sim.foes[id].panel*(Plates.HEAD_CENTER if head else Plates.BODY_CENTER)
	stage.release_inputs()
	stage._camera(DT,true)
	var delta:Vector3=anchor-sim.player.pos-Vector3.UP*1.31
	stage.yaw=stage._angle(delta)
	stage._aim_range=Vector2(delta.x,delta.z).length()
	stage.pitch=atan2(delta.y,stage._aim_range)
	stage._camera(DT,true)
	var initial:=cam.fov
	var previous:=initial
	for k in 17:
		step(HELD if hold else {"aim":true})
		check(cam.fov<=previous+.001,"progressive FOV")
		check(stage.reticle_px().distance_to(center())<.05,"centred bore")
		check(cam.unproject_position(anchor).distance_to(center())<1.,"bearing "+str([id,k,cam.unproject_position(anchor),center()]))
		if k==2:check(stage.magnify==0. and stage.scope>.0,"stock seats first")
		previous=cam.fov
	check(stage.magnify==1. and not stage.actors[0].visible,"no operator in lens")
	var power:=tan(deg_to_rad(initial)*.5)/tan(deg_to_rad(cam.fov)*.5)
	check(absf(power-6.)<.001,"optical power "+str(power))
	check(sim.aim_id==id and sim.aim_zone==("head" if head else "body"),"zero "+str([id,sim.aim_id,sim.aim_zone,sim.aim_contact]))
	check(is_finite(Optic.distance(sim)) and Optic.distance(sim)>.0,"range "+str(id))
	return anchor

func _range()->void:
	var sim=stage.sim
	sim.equip("sniper")
	for k in 19:step({})
	var initial:=cam.fov
	var raw:=Optic.mouse(cam,.0)
	var target:=_aim(0,true,false)
	stage.swap_shoulder()
	for k in 34:
		step()
		check(cam.unproject_position(target).distance_to(center())<.35,"no reticle drift when changing shoulders")
	check(stage._shoulder_weight<-.9,"left shoulder")
	check(Optic.stick(1.,1.,cam)<.14,"fine stick motion")
	var prior:float=stage.yaw
	step({"aim":true,"free_sight":true,"mouse_ads":true,"orbit":Vector2(8.,0.)})
	check(absf(stage.yaw-prior+8.*Optic.mouse(cam,1.))<.00001,"raw orbit rate")
	check(absf(raw/Optic.mouse(cam,1.)-9.)<.002,"projected mouse gain")
	for k in 18:step({})
	check(stage.actors[0].visible and stage.magnify==0. and is_equal_approx(initial,cam.fov),"hip restored")
	stage.swap_shoulder()
	for k in 32:step({})
	sim.player.pos=Vector3(-1.,.0,4.2)
	stage.follow=sim.player.pos
	# A pointer held off-centre must resolve the surface past the normal
	# 36 m camera pivot limit before the scope starts moving.
	var anchor:Vector3=sim.foes[8].panel*Plates.HEAD_CENTER
	stage._aim_range=12.
	stage.pitch=.02
	stage.yaw=.105
	stage._camera(DT,true)
	var pixel:=cam.unproject_position(anchor)
	check(pixel.distance_to(center())>10.,"off-centre acquisition")
	for k in 17:
		step({"mouse_ads":true,"aim":true},pixel)
		check(cam.unproject_position(anchor).distance_to(center())<1.,"distant pointer remains on bearing")
	check(sim.aim_id==8 and stage._aim_range>38.,"far sight beyond old pivot limit")
	target=_aim(8,true)
	await photograph("01-gallery")
	var measured:=Optic.distance(sim)
	var prior_fov:=cam.fov
	var trigger:=HELD.duplicate()
	trigger.attack=true
	step(trigger)
	check(sim.last_shot.get("target",-1)==8 and sim.last_shot.get("zone","")=="head","aimed shot at gallery")
	check(sim.last_shot.get("point",Vector3.INF).distance_to(target)<.04,"first round matches reticle")
	check(absf(measured-sim.last_shot.origin.distance_to(sim.last_shot.point))<.02,"scope and shot report agree")
	check(stage._impact_axis.y>.0,"sniper lift")
	await photograph("02-shot")
	var open_frames:=0
	for k in 66:
		step()
		if k in [29,62]:await photograph("03-bolt%02d"%k)
		if k==29:
			var actor=stage.actors[0]
			var bolt:Transform3D=actor.global_transform*actor.bones.slide
			var seated:Transform3D=actor.global_transform*actor.bones.weapon
			var knob:Vector3=bolt*Sight.KNOB
			check((seated.affine_inverse()*bolt).origin.z>.075,"bolt drawn back")
			check(view.get_visible_rect().grow(-12.).has_point(cam.unproject_position(knob)),"lever in view")
			check(actor.point("hand_r").distance_to(knob)<.025,"right hand operates bolt")
		if k in range(15,45):
			check(stage.magnify<.01 and stage.actors[0].visible and cam.fov>prior_fov*2.,"bolt visible")
			open_frames+=1
	check(open_frames==30 and stage.magnify==1. and not stage.actors[0].visible,"back on glass")
	check(cam.unproject_position(target).distance_to(center())<.3,"returns to zero")
	stage.reduced=true
	step(trigger)
	for k in 66:
		step()
		check(stage._impact_axis.is_zero_approx() and stage.magnify==1.,"reduced motion")
	stage.reduced=false
	sim.press("reload")
	for k in 15:step()
	check(sim.player.reload>.0 and stage.magnify==.0 and stage.actors[0].visible,"reload clears glass")
	sim.equip("rifle")
	for k in 25:step()
	check(stage.magnify==.0 and stage.actors[0].visible and cam.fov>35.,"switch returns to stock")
	stage.release_inputs()
	stage._camera(DT,true)

func _profiles()->void:
	var rates:=[]
	for hand:String in ["rifle","shotgun","sniper","smg","lmg"]:
		stage._impact_axis=Vector2.ZERO
		stage._impact_speed=Vector2.ZERO
		stage._recoil({"seq":4,"recoil":1.,"ability":false,"weapon":hand})
		stage._settle(.046)
		var peak:float=stage._impact_axis.y
		check(peak>.004 and peak<.04,"bounded recoil "+hand)
		check(stage._damping not in rates,"independent damping "+hand)
		rates.append(stage._damping)
		stage._settle(1.1)
		check(stage._impact_axis.length()<.00001,"return spring "+hand)

func _clearance()->void:
	var actor=stage.actors[0]
	var sim=stage.sim
	var p:Dictionary=sim.player
	var helmet:=preload("res://combat/sim_targets.gd").HELM
	for hand:String in ["sniper","shotgun","smg","lmg"]:
		sim.equip(hand)
		for side:float in [-1.,1.]:
			p.mount=side
			stage.shoulder=side
			for pos:Vector3 in [Vector3(0.,.0,4.2),Vector3(-5.78,.0,2.50),Vector3(9.14,.0,4.)]:
				p.pos=pos
				for angle:float in [.0,PI*.5,PI,-PI*.5]:
					p.yaw=angle
					stage.yaw=angle
					for elevation:float in [-.86,-.44,.0,.61]:
						stage.pitch=elevation
						p.pitch=elevation
						for raised in [false,true]:
							sim.aiming=raised
							p.action="aim" if raised else "carry"
							stage._pose(p,.27)
							stage._camera(DT,true)
							var eye:=cam.global_position
							var mid:=pos+Vector3.UP*1.47
							check(stage._sweep(mid,eye)+.016>=eye.distance_to(mid),"clear shoulder boom")
							if hand=="sniper" and raised:
								check(not actor.visible,"no scope self-clipping against wall")
							elif actor.visible:
								var local:Transform3D=(actor.global_transform*actor.bones.head).affine_inverse()
								var clip=helmet.intersects_segment(local*eye,local*(eye-cam.global_basis.z*2.))
								check(clip==null,"self-clipping "+str([hand,side,pos,angle,elevation,raised]))
							if pos.x==0. and (not raised or hand!="sniper"):
								check(actor.visible,"shoulder portrait in open space")

func _travel()->void:
	var lane:=Passage.new()
	view.add_child(lane)
	lane.setup(cam,true,0,false,func(_key,_gain,_tone):pass,true,"knife")
	var arms:=lane.arms
	arms.press("reverse")
	for k in 25:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(arms.sim.player.hand=="lmg","reverse wraps seven weapons")
	arms.press("switch")
	for k in 25:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(arms.sim.player.hand=="pistol","X skips blade on transit")
	arms.press("wheel_prev")
	for k in 25:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(arms.sim.player.hand=="lmg","reverse wheel skips blade on transit")
	arms.press("cycle")
	for k in 25:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(arms.sim.player.hand=="knife","controller still wraps seven weapons")
	for hand in ["lmg","knife"]:
		arms.press("blade_slot")
		for k in 25:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
		check(arms.sim.player.hand==hand,"V toggles previous transit gun and blade")
	arms.press("sniper")
	for k in 26:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	var hip:=cam.fov
	for k in 20:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false,HELD)
	check(arms.magnify==1. and not lane.actor.visible and cam.fov<hip*.25,"transit scope")
	# Allow the renderer to finish initializing the environment before the
	# temporary passage is disposed. Headless runs need no graphics fence.
	if folder!="":await RenderingServer.frame_post_draw
	for k in 16:lane.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(arms.magnify==.0 and lane.actor.visible,"transit release")
	lane.free()
	var link:=Link.new()
	view.add_child(link)
	link.setup(cam,0,0,false,func(_key,_gain,_tone):pass,"sniper",false)
	link.pos=link.destination()+Vector3.BACK*1.25
	for k in 19:link.advance(DT,Vector2.ZERO,Vector2.ZERO,false,HELD)
	check(link.handle() and link.arms.magnify==1. and not link.actor.visible,"crossing while scoped")
	for k in 12:
		link.line_up(DT,(k+1)/12.)
		check(link.arms.magnify==.0 and link.arms.scope==.0,"no scope at threshold")
		if link.actor.visible:check(cam.global_position.distance_to(link.pos+Vector3.UP*1.47)>.85,"camera clear at threshold")
	check(link.actor.visible and is_equal_approx(cam.fov,52.5),"doorway restores operator")
	if folder!="":await RenderingServer.frame_post_draw
	link.free()
	cam.environment=null

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		view=root
	else:
		view=SubViewport.new()
		view.size=Vector2i(1280,720)
		view.disable_3d=true
		root.add_child(view)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.shelf.prefs.sound=false
	g.shelf.prefs.quality=2 if folder!="" else 0
	view.add_child(g)
	g.set_process(false)
	g.controls.touch=view.size.aspect()<1.
	g.apply()
	await process_frame
	for size in ([view.size] if folder!="" else [Vector2i(1280,720),Vector2i(390,844)]):
		view.size=size
		g.controls.touch=view.size.aspect()<1.
		g.practice_range()
		g.guide_timer=.0
		g.age=13.
		stage=g.fight
		cam=g.cam
		await _range()
		_profiles()
		_clearance()
		g.purge()
		if folder!="":g.hud.hide()
		await _travel()
	g.free()
	await process_frame
	if view!=root:view.free()
	print("Sniper optics ",checks," checks, ",failed," failures")
	quit(int(failed>0))
