## Both the event routing and the real viewport lifecycle. No OS pointer
## locking or physical controller needed. Optional -- gallery-directory [q].
extends SceneTree
const Kit=preload("res://combat/loadout.gd")
var g
var failures:=0
var checks:=0
var saved:=""
var all_sites:=true
const PAD:=7
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",why)
func button(key:JoyButton,press:bool=true):
	var b:=InputEventJoypadButton.new()
	b.button_index=key;b.device=PAD;b.pressed=press
	g._input(b)
func tap(key:JoyButton):
	button(key,true)
	button(key,false)
func axis(id:JoyAxis,value:float):
	var m:=InputEventJoypadMotion.new()
	m.device=PAD;m.axis=id;m.axis_value=value
	g._input(m)
func keypress(code:Key,press:bool=true):
	var e:=InputEventKey.new()
	e.keycode=code;e.pressed=press
	g._input(e)
func frames(n:int=1):
	for i in n:g.advance(1./30.)
func picture(tag:String):
	if not saved:
		await process_frame
		return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img and not img.is_empty() and img.save_jpg(saved+"/"+tag+".jpg",.97)==OK,"frame "+tag)
	print("Picture ",tag)
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and DisplayServer.get_name()!="headless":
		saved=args[0]
		all_sites="all" in args
		DirAccess.make_dir_recursive_absolute(saved)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.desktop=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=int(args[1]) if args.size()>1 else 0
	g.shelf.prefs.difficulty=1
	g.apply()
	var start:=root.get_child_count()
	var parent:Node=g.cam.get_parent()
	var old:int=g.cam.cull_mask
	tap(JOY_BUTTON_BACK)
	check(not g.duo.active,"cannot join on title")
	g.fresh()
	g.run.choice=0
	g.run.weapon="rifle"
	for i in range(14,20):
		if not all_sites and i not in [14,17]:continue
		g.enter(g.lookup["f"+str(i)])
		var sim=g.fight.sim
		var d=g.duo
		var stage=g.fight
		sim.player.invulnerable=80.
		sim.ally.invulnerable=80.
		for f in sim.foes:f.wait=80.
		if i==14:
			check(not d.active and not sim.partner.local,"AI default")
			g.desktop=false
			tap(JOY_BUTTON_BACK)
			check(not d.active,"web AI only")
			g.desktop=true
			tap(JOY_BUTTON_BACK)
		check(d.active and sim.partner.local and root.disable_3d,"cooperative local")
		check(d.device==PAD and g.controls.pad_id==-1 and not g.controls.pad,"controllers independent")
		check(g.cam.get_viewport()==d._views[0] and d._views.size()==2,"left view")
		for j in 2:
			check(d._views[j].find_world_3d()==root.world_3d,"shared world")
			check(d._views[j].get_camera_3d()==[g.cam,d._other][j],"camera ownership")
			check(d._hud[j].seat==j and d._hud[j].visible,"HUD seat")
			check(d._views[j].size==Vector2i(d._surfaces[j].size),"unscaled viewport")
		frames(18)
		await picture("site%d"%i)
		var pos:Vector3=sim.ally.pos
		var hero:Vector3=sim.player.pos
		var start_yaw:float=stage.yaw
		axis(JOY_AXIS_LEFT_Y,-1.)
		axis(JOY_AXIS_RIGHT_X,.63)
		button(JOY_BUTTON_LEFT_SHOULDER)
		frames(8)
		button(JOY_BUTTON_LEFT_SHOULDER,false)
		axis(JOY_AXIS_RIGHT_X,.0)
		axis(JOY_AXIS_LEFT_Y,.0)
		check(pos.distance_to(sim.ally.pos)>.32,"left stick moves partner "+str(i))
		check(absf(start_yaw-d._yaw)>.07,"right stick turns P2")
		check(is_equal_approx(stage.yaw,start_yaw) and hero.distance_to(sim.player.pos)<.08,"no hero movement")
		axis(JOY_AXIS_TRIGGER_LEFT,1.)
		frames(8)
		var ammo:int=sim.ally.ammo
		var hero_ammo:int=sim.player.ammo
		axis(JOY_AXIS_TRIGGER_RIGHT,1.)
		frames(5)
		axis(JOY_AXIS_TRIGGER_RIGHT,.0)
		check(ammo>sim.ally.ammo and sim.stats.partner_shots>0,"second rifle fires")
		check(hero_ammo==sim.player.ammo and not sim.aiming,"first rifle isolated")
		axis(JOY_AXIS_TRIGGER_LEFT,.0)
		tap(JOY_BUTTON_DPAD_DOWN)
		frames(3)
		check(sim.ping_time>.0 and sim.ping.is_finite(),"HUD ping")
		tap(JOY_BUTTON_X)
		frames(7)
		check(sim.ally.reload>.0,"reload")
		tap(JOY_BUTTON_START)
		check(g.mode=="pause" and not d._hud[0].visible,"pad pause")
		axis(JOY_AXIS_TRIGGER_RIGHT,1.)
		axis(JOY_AXIS_LEFT_Y,1.)
		if i==14:await picture("pause")
		tap(JOY_BUTTON_START)
		frames(48)
		check(g.mode=="fight" and sim.ally.ammo==sim.ally.capacity and not d._rt and d._analog==Vector2.ZERO,"reset inputs on resume")
		if i==14:
			keypress(KEY_4);keypress(KEY_4,false)
			frames(24)
			check(sim.player.hand=="sniper" and sim.ally.hand=="rifle","independent weapons")
			var target:Vector3=sim.foes[0].pos+Vector3.UP*1.35
			for k in 15:
				var dir:Vector3=g.cam.global_basis.transposed()*g.cam.global_position.direction_to(target)
				stage.yaw-=atan2(dir.x,-dir.z)*.74
				stage.pitch+=asin(dir.y)*.74
				stage.baseline=stage.yaw
				stage.drive(.033,Vector2.ZERO,Vector2.ZERO,{"aim":true,"free_sight":true},Vector2.INF)
			d.after(g)
			check(stage.magnify>.93 and not g.cam.get_cull_mask_value(13) and stage.actors[0].visible,"scope local mask")
			await picture("scope")
			# Y cycles the actual two-gun loadout. Trade the SMG for the
			# airport sniper at K2 using the second operator's controller.
			tap(JOY_BUTTON_Y)
			frames(14)
			check(sim.ally.hand=="smg" and Kit.slots(sim,true)==["knife","pistol","rifle","smg"],"P2 starting slots")
			sim.ally.pos=g.drops._face+Vector3.BACK*.4
			d._yaw=.0
			frames(3)
			tap(JOY_BUTTON_A)
			check(g.mode=="locker" and g.locker.second,"P2 uses airport rack")
			button(JOY_BUTTON_A)
			frames(17)
			button(JOY_BUTTON_A,false)
			frames(14)
			check(g.mode=="fight" and Kit.slots(sim,true)==["knife","pistol","rifle","sniper"],"K2 replaces P2 slot 4")
			var left:Vector3=g.cam.global_position
			check(sim.ally.hand=="sniper","P2 equip sniper")
			axis(JOY_AXIS_TRIGGER_LEFT,1.)
			d._yaw=.0
			d._pitch=.0
			for k in 16:
				var right:Vector3=d._other.global_basis.transposed()*d._other.global_position.direction_to(target)
				d._yaw-=atan2(right.x,-right.z)*.74
				d._pitch+=asin(right.y)*.74
				frames()
			check(d.magnify>.9 and stage.magnify<.01 and not d._other.get_cull_mask_value(12) and d._other.fov<17.,"independent scope P2")
			check(d.sim.player.aim_origin.is_finite() and d.sim.player.aim_contact.is_finite(),"P2 range available")
			await picture("second")
			axis(JOY_AXIS_TRIGGER_RIGHT,1.)
			frames(3)
			axis(JOY_AXIS_TRIGGER_RIGHT,.0)
			frames(7)
			check(sim.ally.ammo==4 and d.magnify<.06,"P2 sniper bolt")
			await picture("second-bolt")
			frames(25)
			check(d.magnify>.9,"return P2 to optic")
			axis(JOY_AXIS_TRIGGER_LEFT,.0)
			frames(9)
			# Test all other firearm rigs without ever granting extra slots.
			# Place three ground props and use each hold via the pad.
			var source:=19
			for gun in ["shotgun","lmg","smg","knife","pistol","rifle"]:
				if gun in ["shotgun","lmg","smg"]:
					# Space the props beyond pickup radius. A discarded
					# gun remains a real pickup at its previous location.
					sim.ally.pos=pos+Vector3.BACK*(source-19)*2.25
					d._yaw=.0
					frames(3)
					g.drops._issued|=1<<source
					g.drops._spawn(source,gun,sim.ally.pos+Vector3.FORWARD*.32,Kit.Arsenal.MAG_SIZE[gun],.0,.0,.0,false,.0)
					check(g.drops.near(true).get("hand","")==gun,"P2 ground target "+gun)
					source+=1
					button(JOY_BUTTON_A)
					frames(17)
					button(JOY_BUTTON_A,false)
					check(Kit.slots(sim,true)==["knife","pistol","rifle",gun],"P2 replacement "+gun)
				else:tap(JOY_BUTTON_Y)
				frames(12)
				check(sim.ally.hand==gun,"P2 draw "+gun)
				var fired:int=sim.stats.partner_shots
				axis(JOY_AXIS_TRIGGER_RIGHT,1.)
				frames(1)
				axis(JOY_AXIS_TRIGGER_RIGHT,.0)
				if gun=="knife":
					check(sim.ally.action=="slash" and sim.stats.partner_shots==fired,"P2 slash without ammo")
				else:
					check(sim.ally.ammo<sim.ally.capacity and sim.ally.last_shot.weapon==gun and sim.stats.partner_shots==fired+1,"P2 shot "+gun)
				if gun=="shotgun":check(sim.ally.last_shot.pellets.size()==9,"P2 pellets")
				if gun=="pistol":check(sim.ally.last_shot.suppressed,"P2 suppressed sidearm")
				frames(24)
			tap(JOY_BUTTON_DPAD_LEFT)
			frames(18)
			check(sim.ally.hand=="pistol","reverse weapon")
			check(stage.camera.global_position.distance_to(left)<.61 and sim.player.hand=="sniper","first view stable")
			tap(JOY_BUTTON_Y)
			frames(18)

			frames(12)
			g.shelf.prefs.quality=(g.shelf.prefs.quality+1)%4
			g.apply()
			frames(5)
			check(d._views[0].msaa_3d==root.msaa_3d,"quality in both views")
			sim.equip("rifle")
			g.run.weapon="rifle"
			tap(JOY_BUTTON_B);frames(3)
			check(sim.ally.action=="dodge","dodge")
			frames(22)
		var station:Array=sim.layout.stations[0]
		sim.ally.pos=station[1]
		d._yaw=.0
		d._pitch=-.14
		frames(2)
		tap(JOY_BUTTON_A);frames(25)
		check(sim.partner.waiting,"P2 first latch "+str(i))
		sim.player.pos=station[0]
		stage.follow=sim.player.pos
		stage.yaw=.0;stage.pitch=-.13
		stage._redraw(.0,true)
		frames(10)
		if i==14:await picture("station")
		g.interact();frames(35)
		if i==16:
			check(sim.phone_active() and g.prompt()=="略过通话","market phone not yet acknowledged")
			g.interact();frames(1)
		check(sim.task==1 and g.run.patrol.get("task")==1,"mission checkpoint "+str(i))
		if i in [14,17]:
			sim.ally.pos=sim.player.pos+Vector3(.0,.0,1.2)
			check(sim._try_rescue(),"downed")
			frames(4)
			if i==14:await picture("medic")
			tap(JOY_BUTTON_A)
			frames(12)
			check(sim.rescue_time==.0 and sim.player.hp>2. and sim.stats.hero_revives==1,"pad recovery")
		if i==14:
			button(JOY_BUTTON_RIGHT_SHOULDER,true)
			g._pad_change(PAD,false)
			frames(5)
			check(not sim.partner.local and not d.active and d.device<0,"disconnect after shot")
			check(not root.disable_3d and root.get_camera_3d()==g.cam and g.cam.cull_mask==old and g.cam.get_parent()==parent,"restore viewport")
			await picture("solo")
			tap(JOY_BUTTON_BACK)
			frames(2)
			check(d.active and sim.partner.local,"rejoin")
	g.enter(g.lookup.f02)
	check(not g.duo.active and g.cam.get_parent()==parent and not root.disable_3d and root.get_camera_3d()==g.cam,"automatic exit to solo")
	check(root.get_child_count()==start,"no orphan viewport")
	g.menu()
	check(g.duo.device==-1,"menu clears controller pairing")
	g.purge()
	g.free()
	await process_frame
	print("Split play ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
