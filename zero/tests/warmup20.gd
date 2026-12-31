## Run with Godot's GL renderer for real first-draw and shot timings. On CI
## also drive the same range with a synthetic draw counter, without a GPU.
extends SceneTree
const Warm=preload("res://story/warmup.gd")
var g
var renderer:=DisplayServer.get_name()!="headless" and RenderingServer.is_render_loop_enabled()
var checks:=0
var failed:=0
var reports:=0
var shots:Dictionary={}
var effects:Dictionary={}
var strokes:=0
var max_lamps:=0

func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<15:push_error(label)

func sample(w:Warm)->void:
	var sim=w._sim
	if not sim:return
	check(sim!=g.tutorial and sim.cue.get_connections().is_empty(),"rehearsal routed to mixer")
	var sparks=w._bursts
	check(sparks.casing.get_connections().is_empty() and sparks.surface_struck.get_connections().is_empty(),"audible environment contact")
	for burst in sparks._active:effects[burst.key]=true
	var lamps:=0
	for lamp in sparks._lights:lamps+=int(lamp.visible)
	max_lamps=maxi(max_lamps,lamps)
	if sim.stats.shot>shots.size():
		shots[sim.player.hand]=true
		check(sim.practice.hits==shots.size(),"weapon did not strike plate")
		check(w._plates._marks.visible_instance_count>=shots.size(),"missing instanced impact")
		if sim.player.hand=="pistol":check(w._gun_can.visible and w._gun_can._jacket!=null,"suppressed pistol did not draw")
		if sim.player.hand=="shotgun":check(not sparks._extractions.is_empty(),"pump not pending")
		if sim.player.hand=="sniper":check(not sparks._extractions.is_empty(),"bolt not pending")
	elif sim.stats.shot>0 and sim.player.hand in ["shotgun","sniper"] and w._actor.loadout==sim.player.hand:
		strokes+=1
		check(sparks._extractions.is_empty() and not sparks._cases._cases.is_empty(),"missing extraction")
	if w._debris.visible and w._debris.vertices>0:effects.blast=true
	if sparks._scars._used>0:effects.decal=true
	if sparks._cases.multimesh.visible_instance_count>0:effects.brass=true

# Optional command-line argument after -- : scenes. Reuse the same warm-up
# across a night deck, the airfield and a previously prepared indoor hall.
func revisit(w:Warm)->void:
	g._load_override=false
	for site in ["f02","f14","f01"]:
		g.enter(g.lookup[site])
		if renderer:await RenderingServer.frame_post_draw
		var elapsed:float=g.fight.sim.elapsed
		var slot:String=g.shelf.dump()
		var frames:=0
		for i in 6:
			if w.step(g) if renderer else w._submit(g,i):break
			frames+=1
			check(w._relight and not w._sim and w._bursts._scars._used==1,"missing close contact variant")
			if renderer:await RenderingServer.frame_post_draw
		var expected:=0 if site=="f01" else 3 if g.fight.tier>=2 else 2
		check(frames==expected and w._port==null,"unexpected work on revisit "+site)
		check(elapsed==g.fight.sim.elapsed and slot==g.shelf.dump(),"time or save changed on revisit")
		check(g.fight.sparks._active.is_empty() and not g.fight.sparks._pool.is_empty(),"invalid live effects pool")

func run()->void:
	var level:=clampi(int(OS.get_environment("TEST_QUALITY")),0,3) if OS.has_environment("TEST_QUALITY") else 1
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=level
	g.apply()
	g._load_override=true
	g.fresh()
	for i in 240:
		if g.transfer.phase==4:break
		g.advance(.04)
	check(g.transfer.active and g.transfer.phase==4 and g.tutorial!=null,"missing tutorial curtain")
	if renderer:await RenderingServer.frame_post_draw
	var w:Warm=g.transfer.warmup
	var sim=g.tutorial
	var slot:String=g.shelf.dump()
	var original:Array=[g.run,sim.player,sim.stats,sim.snapshot(),g.cam.global_transform,g.cam.environment,g.clock].duplicate(true)
	sim.shot.connect(func(_shot):reports+=1)
	var parent_count:int=g.get_child_count()
	var target:WeakRef
	var session:WeakRef
	var previous:=.0
	var frames:=0
	var peak_cpu:=0
	var draws:=0
	var started:=Time.get_ticks_usec()
	for i in 64:
		var before:=Time.get_ticks_usec()
		if renderer:g.advance(.04)
		else:
			if i==0:check(w.step(g),"disabled renderer stalled a load")
			if w._submit(g,i):break
		peak_cpu=maxi(peak_cpu,Time.get_ticks_usec()-before)
		if not w._port:break
		if not target:target=weakref(w._port)
		if w._sim and not session:session=weakref(w._sim)
		var pos:=w._position
		check(not w._submit(g,w._frame) and w._position==pos,"advanced twice before a draw")
		check(w.progress()>previous and w.progress()<=1.,"non-monotonic rehearsal progress")
		previous=w.progress()
		check(g.transfer.active and g.transfer.phase==4,"curtain lifted during preflight")
		check(w._port.world_3d!=root.world_3d and root.get_camera_3d()==g.cam,"shared live world or camera")
		sample(w)
		if renderer:
			await RenderingServer.frame_post_draw
			var n:=w._port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			check(n>0,"empty render at step "+str(pos))
			draws+=n
		frames+=1
	check(frames==w._steps and previous==1.,"skipped rehearsal")
	check(target and session and not target.get_ref() and not session.get_ref(),"retained rehearsal scene or simulation")
	check(g.get_child_count()==parent_count and g.get_node_or_null("FirstContact")==null,"left rehearsal nodes")
	check(g.shelf.dump()==slot and original==[g.run,sim.player,sim.stats,sim.snapshot(),g.cam.global_transform,g.cam.environment,g.clock],"modified campaign, time, camera or live combat")
	check(reports==0 and g.fight.sparks._active.is_empty() and g.fight.sparks._cases._cases.is_empty(),"fired on live stage")
	check(shots.size()==Warm.Practice.Arsenal.GUNS.size() and strokes==2,"incomplete weapons or actions")
	for hand in Warm.Practice.Arsenal.GUNS:check(shots.has(hand),"unrehearsed "+hand)
	for key in ["shot","hit","steel","brass","decal","blast","glass","dodge","perfect","parry","deflect","break"]:
		check(effects.has(key),"missing feedback "+key)
	check(max_lamps==mini(2,level),"muzzle lights do not match graphics budget")
	if renderer:check(g.hud._sights._stars.size()==2 and g.hud._sights._optic._coating and g.hud._feathers.size()==2,"HUD masks not resident")
	var elapsed:=Time.get_ticks_usec()-started
	var sparks=g.fight.sparks
	var count:int=sparks.get_child_count()
	check(w._submit(g,999) and w._port==null and sparks.get_child_count()==count,"repeat allocated another pass")
	check(sparks._pool.size()==Warm.Fx.LIMITS[sparks._quality] and sparks._cases._reserve.size()==Warm.Fx.Cases.LIMITS[sparks._cases._level],"incomplete live pools")
	for i in 20:
		if not g.transfer.active:break
		g.advance(.04)
	check(not g.transfer.active and g.mode=="fight","never entered tutorial")
	for i in 2:
		g.fight.drive(1./60.,Vector2.ZERO,Vector2.ZERO,{"free_sight":true,"aim":true},Vector2.INF)
		g.hud.queue_redraw()
		if renderer:await RenderingServer.frame_post_draw
	var before:=Time.get_ticks_usec()
	sim.press("attack")
	g.fight.drive(1./60.,Vector2.ZERO,Vector2.ZERO,{"free_sight":true,"aim":true,"attack":true},Vector2.INF)
	g.hud.queue_redraw()
	var cpu:=Time.get_ticks_usec()-before
	if renderer:await RenderingServer.frame_post_draw
	var shot:=Time.get_ticks_usec()-before
	check(reports==1 and sim.stats.shot==1 and not sparks._active.is_empty() and not sparks._cases._cases.is_empty(),"first real shot lost")
	check(count==sparks.get_child_count(),"first shot grew live pool")
	var live_count:int=sparks._active.size()
	sparks.reserve()
	check(sparks._active.size()==live_count and count==sparks.get_child_count(),"reserve interrupted live shot")
	if "scenes" in OS.get_cmdline_user_args():await revisit(w)
	# Abort mid-flight and make sure this quality can be retried next time.
	w.close()
	w._submit(g,1001)
	target=weakref(w._port)
	w.close()
	check(not target.get_ref() and w._complete==0 and w._retained.is_empty(),"cancelled pass leaked")
	w._submit(g,1002)
	for repeat in 16:
		if w._submit(g,1002):break
	check(not w._port and w._complete==0,"suspended renderer stalled or falsely marked pass complete")
	w._submit(g,1003)
	target=weakref(w._port)
	g.free()
	check(not target.get_ref() and not w._port,"closing game leaked private viewport")
	print("warmup20 ",DisplayServer.get_name()," q=",level," stages=",frames," draws=",draws," preflight_ms=",elapsed*.001," peak_cpu_ms=",peak_cpu*.001," shot_cpu_ms=",cpu*.001," shot_frame_ms=",shot*.001," checks=",checks," failures=",failed)
	quit(1 if failed else 0)
