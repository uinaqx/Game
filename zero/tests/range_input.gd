## Follow the two training entrances through pause, retry and exit. The real
## director and storage validator keep the test profile entirely in memory.
## Append -- touch for headless thumb input, or -- /path/to/frames [touch]
## on a graphical host for live HUD captures.
extends SceneTree
const Director=preload("res://main.gd")
const Store=preload("res://story/storage.gd")
var game:Director
var out:=""
var count:=0
var errors:=0

func check(ok:bool,reason:String)->void:
	count+=1
	if not ok:
		errors+=1
		print("FAIL ",reason)

func key(code:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	game.controls.feed(e)
	e.pressed=false
	game.controls.feed(e)

func touch(id:String,finger:int,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=finger
	e.pressed=pressed
	if pressed:
		var pos:=Vector2.INF
		for zone in game.hud.zones:
			if zone[0]==id:pos=zone[1].get_center()
		check(pos.is_finite() and game.hud.hit(pos)==id,"touch "+id)
		if not pos.is_finite():return
		e.position=game.hud.origin+pos*game.hud.ui_scale
	game.controls.feed(e)

func capture(name:String)->void:
	if out=="":
		if game.controls.touch:
			game.hud.queue_redraw()
			await process_frame
			await process_frame
		return
	game.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_jpg(out.path_join(name+".jpg"),.96)==OK,"captured "+name)

func _initialize()->void:
	start.call_deferred()

func start()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	game=Director.new()
	game.shelf.testing=true
	game.shelf.prefs.sound=false
	game.capture=true
	root.add_child(game)
	game.set_process(false)
	game.controls.touch=args.has("touch")
	game.shelf.slot=Store.start(874)
	var checkpoint:Dictionary=game.shelf.slot.duplicate(true)
	await process_frame
	await capture("title")
	var tap_ui:bool=game.controls.touch
	if tap_ui:
		touch("range",2,true)
		touch("range",2,false)
	else:game.action("range")
	game.advance(.05)
	check(game.training and game.mode=="fight" and game.fight.is_range,"title entrance")
	var stage=game.fight
	var sim=stage.sim
	check(stage.actors.size()==1 and stage.scene.has_node("Targets"),"one player, no enemy rigs")
	var gate=stage.scene.get_node("Gallery")
	check(not gate.visible,"gallery open on entry")
	check(stage.scene.fixture_indices>0 and stage.scene.fixture_indices<12288*3,"rigid impact projection budget")
	for q in [0,2,1]:
		stage.refresh_detail(q,q==0)
		game.advance(.033)
		check(stage.tier==q and stage.scene.quality==q and stage.scene.reduced==(q==0),"detail swap")
		check(stage.scene.get_node("Detail").visible==(q>0),"optional geometry")
		check(stage.actors.size()==1 and sim.foes.size()==10,"carriers survive detail swap")
	await capture("free")
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.position=game.cam.unproject_position(sim.foes[0].pos+Vector3.UP*1.25)
	e.pressed=true
	if tap_ui:touch("aim",0,true)
	else:game.controls.feed(e)
	for i in 4:game.advance(.1)
	await capture("aim")
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=game.cam.unproject_position(sim.foes[0].pos+Vector3.UP*1.25)
	if tap_ui:touch("attack",1,true)
	else:game.controls.feed(e)
	game.advance(1./60.)
	check(sim.last_shot.get("target",-1)==0 and sim.last_shot.weapon=="rifle","aimed first shot")
	await capture("rifle")
	e.pressed=false
	if tap_ui:touch("attack",1,false)
	else:game.controls.feed(e)
	game.advance(.16)
	await capture("feedback")
	e.button_index=MOUSE_BUTTON_RIGHT
	if tap_ui:touch("aim",0,false)
	else:game.controls.feed(e)
	for hand in ["sniper","shotgun","smg","lmg","pistol"]:
		if tap_ui:
			touch("switch",1,true)
			touch("switch",1,false)
		else:key(KEY_X)
		for i in 20:game.advance(1./60.)
		check(sim.player.hand==hand,"practice switch to "+hand)
		if tap_ui:await capture(hand+"-switch")
	key(KEY_1)
	game.advance(.05)
	check(sim.player.hand=="pistol","practice ignores legacy knife hotkey")
	key(KEY_V)
	for i in 20:game.advance(1./60.)
	check(sim.player.hand=="pistol","firearms range ignores dedicated knife hotkey")
	await capture("pistol")
	if tap_ui:
		touch("special",1,true)
		touch("special",1,false)
	else:key(KEY_E)
	game.advance(.05)
	var left:int=sim.remaining
	check(left>0 and left<sim.RUN_TICKS,"challenge hotkey")
	check(sim.foes.size()==8 and sim.total==8,"challenge uses only close plates")
	check(gate.visible,"timed gallery shutter down")
	await capture("challenge")
	key(KEY_ESCAPE)
	game.advance(.2)
	check(game.mode=="pause" and sim.remaining==left,"timer stops on pause")
	game.action("resume")
	game.action("gear")
	check(game.mode=="fight","campaign perks stay closed")
	sim.set_aim_ray(Vector3(.56,1.61,6.09),Vector3(.56,1.61,6.09).direction_to(sim.foes[0].pos+Vector3.UP*1.69))
	key(KEY_J)
	sim.tick(1./60.,Vector2.ZERO,Vector3.INF,{"aim":true})
	stage.visual(1./60.)
	await capture("score")
	check(sim.lap.points==10,"timed aimed shot")
	# Contact shadows and casings share the batch. Only _used counts holes.
	var marks=stage.sparks._scars
	check(marks._used==0 and not sim.foes[0].chips.is_empty(),"moving marks stay on the target")
	for i in 120:sim.tick(.25,Vector2.ZERO,Vector3.INF,{})
	game.advance(.05)
	check(game.mode=="fight" and sim.remaining==0 and game.shelf.range_best==10,"complete and return to free practice")
	check(sim.foes.size()==10 and sim.total==10,"distant plates return after timed run")
	check(not gate.visible,"gallery shutter opens on completion")
	check(game.shelf.slot==checkpoint,"challenge preserves checkpoint")
	await capture("result")
	var wall:=Vector3(-3.74,.54,1.665)
	sim.set_aim_ray(game.cam.position,game.cam.position.direction_to(wall))
	sim.tick(1./60.,Vector2.ZERO,Vector3.INF,{"aim":true,"attack":true})
	stage.visual(1./60.)
	check(sim.last_shot.material=="concrete" and sim.last_shot.zone=="cover","cover impacts use the rigid survey")
	check(marks._used==1,"surface-aligned mark on the barricade")
	var restored:=Store.new()
	restored.testing=true
	restored.open(game.cuts)
	check(restored.read(game.shelf.dump()) and restored.range_best==10 and restored.slot==checkpoint,"record roundtrip")
	key(KEY_ESCAPE)
	game.action("retry")
	game.advance(.05)
	check(game.fight!=stage and game.fight.sim.record==10 and game.fight.sim.practice.shots==0,"practice restart")
	key(KEY_ESCAPE)
	game.action("leave")
	game.action("accept")
	check(game.mode=="menu","return to title")
	game.action("library")
	game.tab=2
	game.action("range")
	game.advance(.05)
	check(game.mode=="fight" and game.fight.is_range and not game.range_home,"training library entrance")
	key(KEY_ESCAPE)
	game.action("leave")
	game.action("accept")
	check(game.mode=="library" and game.tab==2 and game.shelf.slot==checkpoint,"return to training list")
	game.free()
	print("Range integration ",count," checks, ",errors," issues")
	quit(int(errors>0))
