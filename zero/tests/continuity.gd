## Same-frame tests for continuous play and the campaign camera. Starting
## states skip the fight itself. All subsequent input goes through Main.
extends SceneTree
const Keys=preload("campaign_keys.gd")
const Store=preload("res://story/storage.gd")
const DT:=1./60.
var g
var keys:Keys
var out:=""
var errors:=0
var count:=0
var tier:=1

func check(ok:bool,name:String)->void:
	count+=1
	if not ok:
		if errors<25:printerr("FAIL ",name," ",g.beat.id," ",g.mode)
		errors+=1
func _initialize()->void:run.call_deferred()
func mouse(button:int,on:bool)->void:
	var press:=InputEventMouseButton.new()
	press.button_index=button
	press.pressed=on
	g._input(press)
func swivel(delta:Vector2)->void:
	var m:=InputEventMouseMotion.new()
	m.relative=delta
	g._input(m)
func ticks(n:int)->void:
	for i in n:g.advance(DT)
func picture(key:String)->void:
	if out=="":return
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image!=null and image.save_jpg(out+"/"+key+".jpg",.956)==OK,"save "+key)
func build(index:int,rest:bool=false)->void:
	g.menu()
	g.run=Store.start(457)
	g.run.armed=index!=0
	g.run.choice=1 if index>4 else -1
	var at:int=g.lookup["f%02d"%index]
	g.run.at=at
	g.run.cleared=rest
	var spawn:Vector3=g.Stage.Map.map(index).spawn
	if rest:g.run.exit_at=[spawn.x,spawn.z]
	g.enter(at)
func last_shot()->void:
	var st=g.fight
	var s=st.sim
	s._reinforcements.clear()
	s.total=s.foes.size()
	for f in s.foes:
		if f.hp>.0:s.harm(f,64000.,64000.,"finisher")
	check(s.free_floor() and s.kills==s.total,"resolved")
func camera(index:int)->void:
	build(index)
	var st=g.fight
	var s=st.sim
	# Look to the side with the shoulder raised and take a step.
	for f in s.foes:f.wait=9.
	swivel(Vector2(55.,-19.))
	keys.key(KEY_S,true)
	mouse(MOUSE_BUTTON_RIGHT,true)
	mouse(MOUSE_BUTTON_LEFT,true)
	ticks(14)
	var start:=int(s.stats.shot)
	check(g.controls.wants_lock() and s.aiming and st.scope>.92 and start>0,"ADS before the last hit")
	var eye:Vector3=g.cam.position-s.player.pos
	var fov:float=g.cam.fov
	var angle:float=st.yaw
	var tilt:float=st.pitch
	var ticks_seen:=0
	var peak:=0
	var clear_us:=0
	last_shot()
	for j in 33:
		var pos:Vector3=s.player.pos
		var old_mode:String=g.mode
		var start_us:=Time.get_ticks_usec()
		g.advance(DT)
		var elapsed:=Time.get_ticks_usec()-start_us
		if old_mode!=g.mode:clear_us=elapsed
		peak=maxi(peak,elapsed)
		if s.player.pos.distance_to(pos)>.01:ticks_seen+=1
		check(s.aiming and st.scope>.9 and g.controls.wants_lock(),"held aim/capture survives last kill")
		check(absf(st.yaw-angle)<.00001 and absf(st.pitch-tilt)<.00001,"pitch and yaw continuity")
		check(absf(g.cam.fov-fov)<1. and (g.cam.position-s.player.pos).distance_to(eye)<.175,"shoulder and FOV continuity")
	print("Clear ",index," continued ticks ",ticks_seen," / 33; logic handover ",clear_us," us; maximum ",peak," us")
	check(ticks_seen==33 and clear_us>0,"no immobile tick at clear")
	check(g.mode=="walk" and s.won and s.stats.shot>=start+3,"continue trigger")
	keys.key(KEY_S,false)
	mouse(MOUSE_BUTTON_RIGHT,false)
	mouse(MOUSE_BUTTON_LEFT,false)
	ticks(40)
	check(s.player.action=="carry" and st.actors[0].loadout=="rifle","hip carry after release")
	check(st.reticle_px().is_finite() and absf(st.scope)<.002,"locked hip reticle remains")
	await picture("calm-%02d"%index)
	var position:Vector3=g.cam.position
	var ground:Vector3=s.player.pos
	var before:=int(s.stats.shot)
	mouse(MOUSE_BUTTON_LEFT,true);mouse(MOUSE_BUTTON_LEFT,false)
	ticks(1)
	check(s.player.action=="shoot" and s.stats.shot==before+1,"first frame shots at rest")
	await picture("raised-%02d"%index)
	ticks(33)
	var height:=1.31+.81*cos(tilt)-2.48*sin(tilt)
	check(position.distance_to(g.cam.position)<.028 and absf(g.cam.position.y-ground.y-height)<.015,"return to pitched shoulder")
	keys.tap(KEY_R)
	ticks(87)
	check(s.player.ammo==24 and s.stats.reload>=1,"reload after clear")
	keys.tap(KEY_2);ticks(20)
	check(s.player.hand=="pistol" and s.player.capacity==12,"switch pistol in room")
	keys.tap(KEY_X);ticks(22)
	check(s.player.hand=="rifle" and s.player.capacity==24,"X restores rifle")
	if index==3:
		for hand in ["sniper","knife","sniper","pistol","rifle"]:
			keys.tap(KEY_V if "knife" in [hand,s.player.hand] else KEY_X);ticks(20)
			check(s.player.hand==hand and st.actors[0].loadout==hand,"equipped after clear "+hand)
			check(g.controls.wants_lock(),"walking retains pointer with "+hand)
	keys.key(KEY_W,true);keys.key(KEY_SHIFT,true);ticks(15)
	check(s.player.vel.length()>6.1 and s.stats.roll==0,"sprint without dodge")
	keys.tap(KEY_SPACE);ticks(12)
	check(s.player.action=="slide" and s.stats.roll==1,"forward slide")
	check(absf(g.cam.position.y-s.player.pos.y-height)<.03 and absf(g.cam.fov-54.7)<.34,"level lens on slide")
	var eye_screen:Vector2=g.cam.unproject_position(st.actors[0].point("eyes"))/g.cam.get_viewport().get_visible_rect().size
	check(eye_screen.y<.9,"slide remains visible "+str(eye_screen))
	await picture("slide-%02d"%index)
	keys.key(KEY_W,false);keys.key(KEY_SHIFT,false);ticks(46)
	keys.key(KEY_A,true);keys.tap(KEY_SPACE);ticks(5)
	check(s.player.action=="dodge" and s.stats.roll==2,"lateral dodge")
	keys.key(KEY_A,false);ticks(48)
	keys.key(KEY_L,true);ticks(2)
	check(s.guarding and s.player.hand=="rifle","L guards without swapping")
	keys.key(KEY_L,false)
	ticks(35)
	check(not s.guarding,"L release clears guard")
	keys.tap(KEY_1);ticks(20)
	check(s.player.hand=="knife" and g.controls.wants_lock(),"no free camera while walking")
func pickup()->void:
	build(0)
	check(not g.controls.wants_lock(),"blade battle is the exception")
	last_shot()
	ticks(30)
	check(g.mode=="walk" and g.controls.wants_lock() and g.fight.actors[0].loadout=="none","unarmed walk")
	swivel(Vector2(41.,-9.));ticks(2)
	var angle:float=g.fight.yaw
	var pitch:float=g.fight.pitch
	ticks(160)
	check(absf(g.fight.yaw-angle)<.0001 and absf(g.fight.pitch-pitch)<.0001,"no idle reorientation")
	var s=g.fight.sim
	s.player.pos=g.fight.entry.crate+Vector3.BACK*1.42
	ticks(3);keys.tap(KEY_F)
	check(g.mode=="locker","rack is a deliberate interaction")
	keys.tap(KEY_1);keys.tap(KEY_2);keys.tap(KEY_ENTER)
	check(s.weapons_ready and s.player.gun=="rifle" and s.player.ammo==24,"armed and loaded at pickup")
	mouse(MOUSE_BUTTON_LEFT,true);ticks(15);mouse(MOUSE_BUTTON_LEFT,false)
	check(s.stats.shot>1 and s.player.ammo<24,"live pickup")
	g.menu();g.resume();ticks(3)
	check(g.controls.wants_lock() and g.fight.sim.player.ammo==24 and g.fight.sim.weapons_ready,"restore pickup")
func travel_slide(s,id:String,ready:String)->void:
	keys.key(KEY_W,true);keys.tap(KEY_SPACE);ticks(9)
	check(s.player.action=="slide","transit slide")
	ticks(6)
	check(s.slide_lag()>1.1 and s.player.action=="slide","slide reaches full extension")
	if id in ["f17","f09","infirmary"]:await picture("glide-"+id)
	keys.key(KEY_W,false)
	ticks(40)
	check(s.player.action==ready,"post-slide "+ready)

func travel()->void:
	for id in ["f01","inspection","f02","f06","gondola","f08","f03","f17","f05","f07","f09","f10","f11","service_stair","infirmary"]:
		g.run=Store.start(4672)
		g.run.choice=1;g.run.armed=true
		g._transition(g.lookup[id])
		# The bridge and the destination now share the combat rig. The
		# remaining links keep their own camera and local coordinates.
		var joined:bool=Store.LINKS.get(id,-1) in g.Link.JOINED
		var ready:bool=(g.mode=="fight" and g.fight.approach_deck!=null and g.fight.sim.approaching) if joined else g.mode=="passage"
		check(ready and g.controls.wants_lock(),"locked travel "+id)
		if not ready:continue
		var p=g.fight if joined else g.passage
		var s=p.sim if joined else p.arms.sim
		ticks(17)
		var height:float=1.31+.81*cos(p.pitch)-2.48*sin(p.pitch) if joined else 2.12
		var floor_y:float=s.player.pos.y if joined else p.to_global(p.pos).y
		check(s.player.action=="carry" and absf(g.cam.fov-52.5)<.09 and absf(g.cam.position.y-floor_y-height)<.07,"low-ready travel")
		swivel(Vector2(58.,-20.));ticks(2)
		var yaw:float=p.yaw
		ticks(98)
		check(absf(yaw-p.yaw)<.0001 and absf(yaw)>.03,"hold travel bearing")
		keys.tap(KEY_2);ticks(19)
		check(s.player.hand=="pistol","transit sidearm")
		keys.tap(KEY_3);ticks(19)
		check(s.player.hand=="rifle","transit primary")
		if joined:
			# Verify relaxed recovery before the first shot alerts the room.
			await travel_slide(s,id,"carry")
			check(s.approaching and g.controls.wants_lock(),"quiet approach")
		mouse(MOUSE_BUTTON_LEFT,true)
		for i in 20:
			ticks(1)
			if g.mode=="comic_read":
				check(id=="f17","stair interlude")
				keys.tap(KEY_F)
				check(g.mode=="fight" and g.fight.sim==s,"resume same stairs")
				mouse(MOUSE_BUTTON_LEFT,true)
		check(s.stats.shot==3 and s.player.hand=="rifle" and s.last_shot.point.is_finite(),"functional rifle in passage")
		if id in ["f17","f09","infirmary"]:await picture("route-"+id)
		mouse(MOUSE_BUTTON_LEFT,false)
		ticks(19)
		if id=="service_stair":
			for hand in ["sniper","shotgun","smg","lmg"]:
				# Emulate entering the same stairs with each secondary.
				var loadout:=preload("res://combat/loadout.gd")
				var kit:=loadout.fresh("rifle",hand)
				kit.magazines.rifle[0]=21
				loadout.restore(s,kit)
				keys.tap(KEY_4);ticks(20)
				check(s.player.hand==hand and p.actor.loadout==hand,"transit switch to "+hand)
				mouse(MOUSE_BUTTON_LEFT,true);mouse(MOUSE_BUTTON_LEFT,false)
				ticks(1)
				check(s.last_shot.weapon==hand and s.player.ammo==s.player.capacity-1,"transit trigger "+hand)
			keys.tap(KEY_3);ticks(20)
			check(s.player.hand=="rifle" and s.player.ammo==21,"transit rifle magazine retained")
		if joined:
			check(s.approaching and s.stats.shot>0 and g.controls.wants_lock(),"opening fire does not cross the threshold")
			# The first slide's cooldown expires while the rifle is up.
			check(s.dodge_cd<=.0,"slide cooldown elapsed")
		await travel_slide(s,"" if joined else id,"aim" if joined else "carry")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	if args.size()>1:tier=int(args[1])
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true
	g.sound.enabled=true
	if out=="":
		var v:=SubViewport.new()
		v.size=Vector2i(1280,720);v.disable_3d=true
		root.add_child(v);v.add_child(g)
	else:root.add_child(g)
	g.set_process(false)
	g.controls.pad=false;g.controls.touch=false
	g.shelf.prefs.reduced=true
	g.shelf.prefs.quality=tier
	g.apply()
	keys=Keys.new(g)
	await pickup()
	for i in [1,3,8]:await camera(i)
	await travel()
	g.menu()
	# Four real quality choices, including the highest graphics tier.
	g.action("settings")
	g.shelf.prefs.quality=2
	g.action("pref_quality")
	check(g.shelf.prefs.quality==3 and g.get_viewport().msaa_3d==Viewport.MSAA_4X,"high preset")
	var raw:String=g.shelf.dump()
	g.action("pref_quality")
	check(g.shelf.prefs.quality==0,"cycle")
	check(g.shelf.read(raw) and g.shelf.prefs.quality==3,"saved fourth tier")
	await picture("ultra")
	g.sound.cut_fx();g.sound.scene("",true)
	await create_timer(.1).timeout
	g.purge();g.free()
	for i in 4:await process_frame
	print("Continuous play ",count," checks ",errors," failures")
	quit(int(errors>0))
