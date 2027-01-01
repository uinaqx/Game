## Native rendezvous, single-thread fallback, warm staging, carry through
## a landing and cancellation. Never writes an actual campaign slot.
extends SceneTree
const Foyer=preload("res://story/foyer.gd")
const Transfer=preload("res://story/transfer.gd")
var g
var checks:=0
var failed:=0
var _key:=""
var _full:=false
func _initialize()->void:run.call_deferred()
func expect(ok:bool,note:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<12:push_error(_key+" / "+note)
func finish()->void:
	for i in 2400:
		if not g.transfer.active:return
		g.advance(1./30.)
		if i%4==0:await process_frame
	expect(false,"transfer never finished")

func warm(dest:String,way:int,single:=false)->void:
	_key=dest
	var n:int=g.lookup[dest]
	if dest in ["f19","f15","overwatch"]:
		g._load_override=false
		var source:String={"f19":"lift_up","f15":"lift_down","overwatch":"f21"}[dest]
		g.enter(g.lookup[source])
		g._load_override=true
	var f=Foyer.new()
	var site:int=g.site_for(g.cuts[n])
	f.plan(g,site,way,dest if site<0 else "",single)
	g.transfer.forecast_room=f
	g.transfer._last_route=dest
	var start:Transform3D=g.cam.global_transform
	var env=g.cam.environment
	var ticks:=0
	var peak:=0
	for i in 2800:
		ticks=i
		var before:=Time.get_ticks_usec()
		g.transfer._step_ahead(g)
		peak=maxi(peak,Time.get_ticks_usec()-before)
		if f.ready():break
		if i%4==0 or f.path.submitted or f.room.submitted:await process_frame
	expect(f.ready() and ticks>3,"cannot prepare")
	if not f.ready():return
	expect(g.cam.global_transform==start and g.cam.environment==env,"staging touched live camera")
	var room=f.room.body
	var uid:int=room.get_instance_id()
	var previous=weakref(f.room.port)
	expect(f.room.port.world_3d!=root.world_3d,"stage world leaked")
	if way>=0:expect(f.path.port.world_3d!=root.world_3d and f.path.port.world_3d!=f.room.port.world_3d,"road world leaked")
	if site>=0:
		expect(room.sim.elapsed==.0 and room.sim.player.hp==room.sim.player.max_hp and room.sim.stats.shot==0,"early hostility")
		expect(room.actors.size()==room.sim.foes.size()+room.sim.staged.size()+1,"actor budget")
		for reserve in room.sim.staged:expect(not room.actors[reserve.uid].visible,"visible reserve")
		for unit in room.actors.values():expect(unit._art.mesh!=null,"missing uniform")
		expect(room.scene.quality==g.shelf.prefs.quality,"wrong quality")
		if site==16:expect(not room.sim.heard_pharmacy and room.sim.lift==.0,"shutter default")
		if site in [7,8]:expect(room.sim.breached,"unprepared hotline")
	else:
		expect(not room.streaming,"unstaged job")
		expect((room.elapsed if dest=="roofs" else room.clock)==.0,"early vehicle clock")
	if way>=0:
		var path_id:int=f.path.body.get_instance_id()
		var road=weakref(f.path.port)
		if way>=20:g.enter(g.lookup["service_stair" if way==20 else "infirmary"])
		else:g._transition(n)
		await finish()
		if way in g.Link.JOINED:
			expect(g.mode=="fight" and g.passage==null and g.run.link==way,"single playable approach")
			expect(g.fight.approach_deck.get_instance_id()==path_id,"walk not reused")
			expect(road.get_ref()==null and previous.get_ref()==null,"lingering staging world")
			expect(room.sim.approaching and room.sim.space.approach==room.approach_deck,"live collision")
			expect(room.sim.player.pos.is_equal_approx(room.approach_deck.position),"entry pose")
			expect(room.approach_deck.get_parent()==room and room.approach_deck.actor==null,"one world and actor")
		else:
			expect(g.mode=="passage" and g.passage.get_instance_id()==path_id,"walk not reused")
			expect(road.get_ref()==null and (previous.get_ref()==null)==(way==13),"wrong reuse boundary")
			expect(g.passage.arms.audio._view==g.cam,"road listener")
			expect(g.passage.arms.sim.player.hand==g.run.weapon,"mixed equipment")
			var w=g.passage
			w.pitch=.11
			w.arms.mount=-1.;w.arms.shoulder=-1.
			if way<20:
				w.yaw=PI if way==4 else .0
				w.pos=w.destination()+Vector3.BACK*(.61 if way!=4 else -.61)
				w._s=w._extent-.61
				w._ride=1.
				w.handle()
				g._leave_link()
				if way==13:
					expect(g._boarder and g._boarder.car==room and g._boarder.boarding,"live shared lift")
					for steps in range(180):
						if g.mode!="passage":break
						expect(not g.transfer.active,"lift should stay in place")
						g.advance(.016)
					expect(g.mode=="work" and g.job==room,"hand-off to original car")
			else:g.enter(n)
	else:
		if dest=="overwatch":
			expect(g.mode=="fight" and g.fight.sim.index==21,"live treatment road")
			g.run.rescue={"doubles":1,"alarm":true,"observer":true}
		elif dest in ["f19","f15"]:expect(g.mode=="film" and not g.film.shot.is_empty(),"live lift")
		else:g.set_mode("work")
		g.enter(n)
	await finish()
	var live=g.fight if site>=0 else g.job
	expect(live.get_instance_id()==uid and live.get_parent()==g,"room reconstructed")
	expect(previous.get_ref()==null and g.transfer.forecast_room==null,"lingering staging world")
	if site>=0:
		expect(live.camera==g.cam and live.field_audio._view==g.cam,"listener or lens stale")
		expect(live.scene.environment()==g.cam.environment,"camera light mismatch")
		expect(live.sim.elapsed==.0 and live.sim.stats.shot==0,"first input late")
		expect(live.sim.player.hand==g.run.weapon,"weapon mismatch")
		if way>=0 and way not in g.Link.JOINED:
			expect(is_equal_approx(live.pitch,.11) and live.shoulder==-1.,"lost shoulder")
			expect(absf(live.yaw)<.01,"folding stairs turn")
		for child in live.scene.get_children():
			if child is SubViewport:expect(child.world_3d==root.world_3d,"old reflection space")
	else:
		expect(g.mode=="work" and is_instance_valid(g.job),"job not live")
		if dest=="skiff":
			expect(live._cam==g.cam and live.view._cam==g.cam and live.view._station._cam==g.cam,"wrong helm")
			expect(is_same(live.taught,g.shelf.taught),"lost helm tutorial state")
			live.course=645.98;live.speed=11.3;live.stage=2;live.next=live.GAPS.size()
			g.advance(.036)
			expect(live.gunning() and g.controls.wants_lock(),"turret lock")
		if dest=="overwatch":
			expect(live.cam==g.cam and live.cam.projection==Camera3D.PROJECTION_PERSPECTIVE and live.cam.global_basis.z.y>.55 and live.cam.global_basis.z.y<.85 and live.clock==.0,"wrong feed or live clock")
			expect(g.controls.wants_lock() and live.message.is_connected(g._airborne),"gimbal input or radio")
			g.advance(.043)
			expect(g.transfer._last_route=="f22","prepare the actual landing")
		if dest=="gondola":expect(live.camera==g.cam,"wrong car")
		if dest=="roofs":expect(live.cam==g.cam and live.scene.camera==g.cam,"wrong rooftop")
	live=null
	g.advance(1./30.)
	g.menu()
	print("Preheated ",dest," tier ",g.shelf.prefs.quality," slices ",ticks," peak slice (ms) ",snappedf(peak*.001,.1)," fallback ",single)

func run()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.controls.pad=false;g.controls.touch=false
	g._load_override=true
	_full=OS.get_cmdline_user_args().has("full")
	for id in g.Store.LINKS:
		var route:int=g.Store.LINKS[id]
		expect(Transfer.AHEAD.values().has(id),"missing route "+id)
	var routes={"f02":11,"f07":6,"f17":3,"f16":-1,"gondola":13,"roofs":20,"skiff":21}
	if _full:routes.merge(g.Store.LINKS);routes.merge({"f14":-1,"f15":-1,"f18":-1,"f19":-1,"f04":-1,"f20":-1,"f21":-1,"f22":-1,"overwatch":-1})
	var level:=0
	for dest in routes:
		g.shelf.prefs.quality=level%4
		g.run=g.Store.start(424)
		g.run.armed=true
		g.run.choice=1
		g.run.hot_from=6 if dest in ["f07","f08"] else -1
		await warm(dest,routes[dest],dest in ["f02","f16","f22"])
		level+=1
	g._load_override=false
	g.enter(g.lookup.f14)
	g._load_override=true
	g.advance(.016)
	expect(g.transfer.forecast_room!=null and g.transfer.forecast_room.site==20,"ordinary campaign forecast")
	var pending=weakref(g.transfer.forecast_room)
	g.menu()
	expect(pending.get_ref()==null,"cancel on menu")
	g.free()
	for j in 2:await process_frame
	print("Stream18 ",checks," checks ",failed," failed")
	quit(int(failed>0))
