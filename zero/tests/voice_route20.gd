## Live director, cue clock, shared speaker bus and game audio. No microphone
## or external fixture. Use --capture-audio DIR (as user arguments) to
## audition a short in-engine mix privately on a machine without speakers.
extends SceneTree
const Mix=preload("res://sound/mix.gd")
const Lines=preload("res://story/script18.gd")
const DT:=1./30.
var g
var issues:=0
var checks:=0
var seen:={}
var probe:AudioEffectCapture
var folder:=""

func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	issues+=1
	if issues<12:printerr("FAIL ",what," at ",g.mode,"/",g.beat.get("id",""))
func plays(id:String)->void:
	var m=g.sound
	check(m.reading==id and m._speech.playing and not m._speech.stream_paused,"play "+id+" got "+m.reading)
	if m._speech.stream:
		check(m._speech.stream is AudioStreamOggVorbis,"native Ogg stream "+id)
		check(absf(m._speech.stream.get_length()-float(m.takes[id][2]))<.006,"duration "+id)
		check(m._speech.stream.resource_path.ends_with("v"+id+".ogg"),"identity "+id+" "+m._speech.stream.resource_path)
	seen[id]=true
# Optional external regression. Use a fresh application-data directory
# with 22 silent PCM clips, separate from the installed project or saves.
func inspect_supplements()->void:
	var m=g.sound
	var filled:=0
	check(m.takes.size()==436,"all independent takes present")
	for edge:String in g.pages20.ROUTES:
		var target:String=g.pages20.ROUTES[edge].dest
		g.menu()
		g.run=g.Store.start(244)
		g.run.armed=true
		check(g._open_pages(edge,g.lookup[target]),"show "+edge)
		for page in g.pages20.count():
			if page>0:g.action("next")
			for uid in g.pages20.current_ids():
				advance(g._comic_wait+.002)
				if not uid.begins_with("panel_"):continue
				filled+=1
				check(m._speech.stream is AudioStreamWAV and m._speech.playing and m.reading==uid,"patch heard "+uid)
				var row:Dictionary=g.pages20.line(uid)
				check(m.takes[uid][0]==row.who and m.takes[uid][1]==row.text,"patch in correct panel "+uid)
		g.menu()
	check(filled==21,"every new panel line")
	print("Patch rehearsal ",filled," comic cues, all file identities verified")

func advance(sec:float)->void:
	for _i in ceili(sec/DT):
		g.advance(DT)
		g.sound._process(DT)

func loaded()->void:
	for i in 3400:
		if not g.transfer.active:return
		g.advance(DT)
		if i%5==0:await process_frame
	check(false,"load timed out")
func capture(label:String,seconds:float)->void:
	if not probe:return
	probe.clear_buffer()
	var remaining:=seconds
	var start:=Time.get_ticks_msec()
	while remaining>.0:
		await process_frame
		var now:=Time.get_ticks_msec()
		var dt:=minf((now-start)*.001,.08)
		if dt>=.015:
			start=now
			remaining-=dt
			g.advance(dt)
			g.sound._process(dt)
	var channels:=probe.get_buffer(probe.get_frames_available())
	var path:=folder.path_join(label+".f32")
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(channels.to_byte_array())
	f.close()
	print("Captured ",label," ",channels.size()," stereo frames at ",AudioServer.get_mix_rate())


func run()->void:
	var options:=OS.get_cmdline_user_args()
	if options.size()>=2 and options[0]=="--capture-audio":
		folder=options[1]
		DirAccess.make_dir_recursive_absolute(folder)
		probe=AudioEffectCapture.new()
		probe.buffer_length=16.
		AudioServer.add_bus_effect(0,probe)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=true
	g.sound._recording=true
	root.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.sound.unlock()
	g.shelf.prefs.quality=0
	g._load_override=true
	g.fresh()
	await loaded()
	check(g.sound.takes.size()>=414,"embedded recordings")
	check(g.sound._library.size()>=Mix.CUES.size(),"all FX primed before tutorial controls")
	check(g.sound.reading=="","no lines under load screen")
	advance(.1)
	plays("A001")
	check(Lines.text("A001")=="先别急着看靶。","obsolete instruction")
	g.back()
	check(g.sound.stopped and g.sound._speech.stream_paused,"pause spoken line")
	g.action("resume")
	plays("A001")
	advance(Lines.duration("A001")+.01)
	plays("A002")
	advance(Lines.duration("A002")+.01)
	plays("A003")
	g._load_override=false
	g.enter(g.lookup.failure)
	advance(.235)
	plays("failure0")
	g.action("voice")
	plays("failure0")
	await capture("call",7.7)
	g.action("next")
	check(g.sound.reading!="failure0","skip cuts off old voice")
	g.enter(g.lookup.explain)
	var silent:=false
	for i in g.film.shot.lines.size():
		var line:Dictionary=g.film.shot.lines[i]
		g.film.sample(g.film.marks[i].x+.005)
		if line.get("hold",false):
			silent=true
			check(g.sound.reading.is_empty(),"silence holds")
		else:plays(line.uid)
	check(silent,"dramatic pause")
	g.run.armed=true
	g.run.weapon="rifle"
	g.enter(g.lookup.inspection)
	check(g._open_pages("inspection",g.lookup.f14),"illustrated meeting")
	advance(.25)
	plays("f14_opening_01")
	g.action("next")
	advance(.29)
	plays("f14_opening_03")
	g.action("prev")
	advance(.2)
	plays("f14_opening_01")
	g.action("skip")
	check(g.mode=="fight" and g.sound.reading=="","no stale spread audio")
	advance(.4)
	plays("A007")
	check(g.sound.combat_music(),"action level")
	check(g.sound._beds.score_overture.volume_linear>.0,"battle music audible")
	await capture("apron",6.5)
	g.enter(g.lookup.f15)
	advance(.42)
	check(g.field_line.ends_with("小心，前方有敌人。") and g.sound.reading==("bridge_warning" if g.sound.takes.has("bridge_warning") else ""),"only the warning voice matches")
	advance(2.03)
	plays("f15_opening_01")
	g.shelf.prefs.voice=0
	g._volumes()
	check(g.sound._speech.volume_linear==.0 and g.sound._beds.score_suspension.volume_linear>.0,"speech mute independent")
	g.shelf.prefs.voice=4
	g._volumes()
	g.enter(g.lookup.f04)
	g._utter("tape0")
	plays("rec_raw0")
	g.shelf.prefs.captions=true
	g.line_left=.0
	g.sound.silence()
	g._utter("A019")
	check(g.sound.reading=="" and g.field_line==Lines.text("A019"),"static is a caption")
	g.run.choice=0
	g.enter(g.lookup.cache)
	for j in g.unlocked_files().size():
		g.open_file(j)
		var seconds:=.0
		for row in g.entry().lines:
			g._process_logs(.3 if seconds==0. else seconds+.35)
			plays(row.uid)
			seconds=float(row.seconds)
	g.enter(g.lookup.overwatch)
	g._field_queue.clear()
	g.line_left=.0
	g._airborne("eye_sheet")
	plays("eye_sheet")
	g.enter(g.lookup.pocket)
	advance(.3)
	check(g.sound.reading=="" and g.sound._beds.is_empty(),"isolated lighter cue")
	g.enter(g.lookup.reply)
	g.film.sample(g.film.marks[0].x+.01)
	plays("reply0")
	await capture("reply",3.2)
	g.menu()
	check(g.sound.reading=="" and not g.sound._speech.playing,"old clip stopped")
	g.sound.scene("",true)
	g.sound.silence()
	if probe:AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	for i in 20:await process_frame
	if options.has("--verify-supplements"):inspect_supplements()
	g.free()
	for i in 20:await process_frame
	print("Director voice test ",seen.size()," distinct clips, ",checks," checks ",issues," failures")
	quit(int(issues>0))
