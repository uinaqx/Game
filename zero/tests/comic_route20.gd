## Exercise the production director, storage, HUD and input path. Fixtures
## park a cleared encounter at its exit. Comics are reached by gameplay
## actions, never by invoking the reader directly. No user save is changed.
## godot --headless --path game --script ../tests/comic_route20.gd
extends SceneTree

const Driver=preload("campaign_keys.gd")
const DT:=1./30.
const CUTS:={
	"inspection":["f14",2], "f14":["f20",2], "f16":["f02",2],
	"roofs":["f17",2], "mirrors":["f18",2], "f18":["f21",1],
	"overwatch":["f22",2], "lift_up":["f19",1]
}
var g
var keys:Driver
var checks:=0
var errors:=0
var tag:=""
var port:SubViewport

func _initialize()->void:_run.call_deferred()

func _check(ok:bool,why:String)->bool:
	checks+=1
	if ok:return true
	if errors<30:printerr("FAIL ",tag," ",why," | ",g.mode," ",g.beat.get("id",""))
	errors+=1
	return false

func _pad(button:int)->void:
	var e:=InputEventJoypadButton.new()
	e.device=82
	e.button_index=button
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func _mouse(button:int,x:float)->void:
	var e:=InputEventMouseButton.new()
	e.position=Vector2(port.size)*Vector2(x,.47)
	e.button_index=button
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func _paint()->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func _start(from:String)->void:
	g._load_override=false
	if g.mode!="menu":g.menu()
	g.advance(.31)
	var slot:Dictionary=g.Store.start(584117)
	slot.at=g.lookup[from]
	slot.armed=true
	if slot.at>g.lookup.watch:slot.choice=1
	slot.elapsed=247.
	g.shelf.campaign(slot)
	g.action("start")
	_check(g.beat.id==from,"campaign entry")
	g.advance(DT)

func _settle()->void:
	if not g.transfer.active:return
	var before:int=g.run.at
	keys.tap(KEY_F)
	keys.tap(KEY_ESCAPE)
	_check(g.transfer.active and g.run.at==before and g.mode!="pause","input blocked behind curtain")
	for i in 4200:
		if not g.transfer.active:return
		g.advance(DT)
		if i%4==0:await process_frame
	_check(false,"loading stalled")

func _walk_stairs()->void:
	if not _check(g.mode=="fight" and g.beat.id=="f17" and g.fight.approach_deck!=null,"loaded stair approach"):return
	var deck=g.fight.approach_deck
	_check(g.fight.sim.approaching and g.shelf.slot.link==3,"checkpoint on stairs")
	var sim=g.fight.sim
	for i in 360:
		if g.mode!="fight":break
		keys.steer(deck.piloting())
		g.advance(DT)
	keys.steer(Vector2.ZERO,false)
	_check(g.mode=="comic_read" and g._mid_stairs and deck.progress()>=.68 and not deck.crossed,"meeting halfway down "+str(deck.progress()))
	_check(g.fight.sim==sim,"same yard simulation")

func _reach(from:String)->void:
	match from:
		"inspection":
			var sim=g.fight.sim
			sim.player.pos=Vector3(-8.5,0.,-17.32)
			keys.tap(KEY_F)
			_check(sim.power==0 and g.shelf.slot.reader==0,"reader used")
			for i in 12:g.advance(DT)
			sim.player.pos=sim.EXIT
		"f14","f16","f18":
			var sim=g.fight.sim
			sim.task=2
			sim.complete=true
			if from=="f16":sim.crossed=3
			sim.player.pos=sim.point()
		"roofs","overwatch":
			g.job.done=true
		"mirrors":
			for _i in 80:
				if g.job.done:break
				var cmd:String=g.job.pilot()
				if not cmd.is_empty():keys.tap(KEY_0+int(cmd))
				g.advance(DT)
			_check(g.job.done,"beam reached sensor")
		"lift_up":
			for i in 900:
				if g.mode!="film":break
				g.advance(DT)
				if g.film.waiting:keys.tap(KEY_ENTER)
			return
	if not _check(g.prompt()!="","exit available"):return
	keys.tap(KEY_F)
	if from=="roofs":
		await _settle()
		_walk_stairs()

func _pause()->void:
	var index:int=g.pages20.index
	var delay:float=g._comic_wait
	var pending:Array=g._comic_lines.duplicate()
	var progress:float=g.run.elapsed
	keys.tap(KEY_ESCAPE)
	_check(g.mode=="pause" and g.sound.stopped,"pause sound and page")
	await _paint()
	_check(g.hud.confirm()=="resume","pause focus")
	for i in 3:g.advance(.1)
	_check(g._comic_wait==delay and g._comic_lines==pending and g.run.elapsed==progress,"pause freezes queues")
	keys.tap(KEY_ESCAPE)
	_check(g.mode=="comic_read" and not g.sound.stopped and g.pages20.index==index,"resume in place")
	await _paint()

func _read(skip:bool)->Array:
	var book=g.pages20
	var from:String=book.source
	var count:int=CUTS[from][1]
	_check(book.index==0 and book.dest==CUTS[from][0] and book.count()==count,"page extent")
	_check(g._comic_lines==book.current_ids(),"speech queued")
	var elapsed:float=g.run.elapsed
	var at:int=g.shelf.slot.at
	var wait:float=g._comic_wait
	g.advance(wait+.025)
	_check(g._comic_lines==book.current_ids().slice(1),"one line started")
	_check(g.run.elapsed==elapsed and g.shelf.slot.at==at,"clock and checkpoint held")
	await _paint()
	_check(g.hud.confirm()=="next" and g.hud.hit(Vector2(g.hud.w*.85,g.hud.h*.5))=="next","HUD ready")
	keys.tap(KEY_LEFT)
	_check(book.index==0 and g.mode=="comic_read","first page clamped")
	if not skip and count==2:
		keys.tap(KEY_RIGHT)
		_check(book.index==1 and g._comic_lines==book.current_ids(),"next resets speech")
		var both:Array=book.consumed.duplicate()
		await _paint()
		_mouse(MOUSE_BUTTON_LEFT,.12)
		_check(g.mode=="comic_read" and book.index==0 and book.consumed==both,"click previous remembers read lines")
		await _paint()
		_mouse(MOUSE_BUTTON_WHEEL_DOWN,.6)
		_check(g.mode=="comic_read" and book.index==1,"wheel next")
		_pad(JOY_BUTTON_LEFT_SHOULDER)
		_check(book.index==0,"pad previous")
		_pad(JOY_BUTTON_RIGHT_SHOULDER)
		_check(book.index==1 and book.consumed==both,"pad next and no duplicate lines")
	if not skip:await _pause()
	var ids:Array=book.consumed.duplicate()
	if g.animated() and from=="f14":
		for i in 4200:
			g.advance(DT)
			if not book.preparing:break
			if i%4==0:await process_frame
		for i in 12:g.advance(DT)
		_check(not book.preparing and g.mode=="comic_read" and not g.transfer.active and g.run.at==at,"ready waits for the reader")
	if skip and from=="overwatch":keys.tap(KEY_SPACE)
	elif skip and from=="mirrors":_pad(JOY_BUTTON_Y)
	elif skip:keys.tap(KEY_F)
	elif count==1:_pad(JOY_BUTTON_A)
	else:keys.tap(KEY_ENTER)
	if book.confirmed:
		_check(book.preparing and g.mode=="comic_read" and not g.transfer.active and g.run.at==at,"early confirmation remains on comic")
		for i in 4200:
			g.advance(DT)
			if not book.confirmed:break
			if i%4==0:await process_frame
	_check(book.count()==0 and g._comic_lines.is_empty() and g._next_page_cut<0,"reader dismissed")
	return ids

func _radio(ids:Array,restored:bool)->void:
	var radio=g.field_radio
	var opening:Array=radio._scene.opening
	var queued:Array=[]
	for row in radio.queue:
		if row[2]=="opening":queued.append(row[3])
	var archived:Array=radio.archive_ids()
	for id in opening:
		if id in ids:
			_check(not queued.has(id),"read line replayed "+id+" restore="+str(restored))
			_check(radio._log.count(id)==1,"one transcript entry "+id)
		else:_check(queued.count(id)==1,"unread line still queued "+id)
		_check(archived.count(id)==1,"unique archive "+id)

func _reload()->bool:
	var serialized:String=g.shelf.dump()
	var at:int=g.shelf.slot.at
	var link:int=g.shelf.slot.link
	keys.tap(KEY_ESCAPE)
	g.action("leave")
	_check(g.mode=="confirm" and g.confirm_for=="home","leave confirmation")
	g.action("accept")
	if not _check(g.mode=="menu" and g.pages20.count()==0,"leave reader safely"):return false
	g.shelf.slot={}
	if not _check(g.shelf.read(serialized),"decode checkpoint"):return false
	g.action("start")
	return _check(g.mode!="comic_read" and g.run.at==at and g.run.link==link,"resume stable checkpoint")

func _interrupt()->void:
	tag="leave during comic"
	_start("inspection")
	await _reach("inspection")
	if not _check(g.mode=="comic_read","interrupted arrival"):return
	keys.tap(KEY_RIGHT)
	_check(g.pages20.index==1,"leave from page two")
	if not await _reload():return
	_check(g.beat.id=="inspection" and g.run.reader==0 and g.run.get("read_panels",[]).is_empty(),"checkpoint before exit")
	for i in 12:g.advance(DT)
	g.fight.sim.player.pos=g.fight.sim.EXIT
	keys.tap(KEY_F)
	if not _check(g.mode=="comic_read" and g.pages20.index==0,"reopen from first page"):return
	var ids:Array=await _read(true)
	_check(g.mode=="fight" and g.beat.id=="f14","can proceed after interrupted reading")
	_radio(ids,false)
	var older:Dictionary=g.shelf.slot.duplicate(true)
	older.erase("read_panels")
	var imported:Dictionary=g.shelf.restore(JSON.stringify(older))
	_check(not imported.is_empty() and imported.read_panels.is_empty(),"pre-comic checkpoint")
	older.read_panels=["f18_opening_01"]
	_check(g.shelf.restore(JSON.stringify(older)).is_empty(),"reject dialogue outside current room")

func _route(from:String,skip:bool)->void:
	tag=from+(" skip" if skip else " full")
	print("Trying ",tag)
	_start(from)
	# Exercise the native streamed transition on full reads, synchronous
	# entry on skips. Varying the route start still uses the real save.
	g._load_override=not skip or from=="overwatch"
	g.advance(DT)
	await _reach(from)
	if not _check(g.mode=="comic_read" and g.pages20.source==from,"arrive in comic"):return
	_check(not g.controls.wants_lock(),"reader releases aiming cursor")
	var before=g.fight
	var ids:Array=await _read(skip)
	if not skip:_check(g.transfer.active==(from!="roofs"),"single curtain, none after stair comic")
	await _settle()
	g._load_override=false
	var dest:String=CUTS[from][0]
	if not _check(g.mode=="fight" and g.beat.id==dest and g.run.at==g.lookup[dest],"destination "+dest):return
	_check(g._page_spoken.is_empty() and g.shelf.slot.at==g.run.at,"checkpoint and lines handed over")
	if from=="roofs":
		_check(g.fight==before and g.run.link==3 and not g._stair_page,"return to same steps")
		_radio(ids,false)
		keys.steer(Vector2.UP)
		for i in 150:
			if not g.fight.sim.approaching:break
			g.advance(DT)
		keys.steer(Vector2.ZERO,false)
		_check(g.mode=="fight" and g.run.link==-1 and g.shelf.slot.link==-1,"walk into yard once")
	elif from=="f16":
		_check(g.run.link==11 and g.fight.approach_deck.link==11,"quay and dock together")
	if g.fight.is_operation:_radio(ids,false)
	_check(g.shelf.slot.get("read_panels",[])==ids,"save includes exactly the read opening lines")
	if (not skip or not ids.is_empty()) and await _reload():
		_check(g.mode=="fight" and g.beat.id==dest,"resume destination")
		if g.fight.is_operation:_radio(ids,true)
	await process_frame

func _run()->void:
	seed(65562)
	port=SubViewport.new()
	port.disable_3d=true
	port.size=Vector2i(1280,720)
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.desktop=true
	port.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.auto=false
	keys=Driver.new(g)
	var cases:=0
	for from:String in CUTS:
		if not OS.get_cmdline_user_args().is_empty() and not from in OS.get_cmdline_user_args():continue
		cases+=1
		await _route(from,false)
		await _route(from,true)
	if OS.get_cmdline_user_args().is_empty() or "inspection" in OS.get_cmdline_user_args():await _interrupt()
	_check(cases>0,"empty test selection")
	g.pages20.clear()
	for i in 1800:
		if g.pages20._pending.is_empty():break
		await process_frame
	g.purge()
	g.free()
	port.free()
	for i in 3:await process_frame
	print("Comic route ",checks," checks, ",errors," failures")
	quit(int(errors>0))
