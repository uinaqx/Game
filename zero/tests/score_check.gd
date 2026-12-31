## Exercise real streams, pause handling and tail release with a dummy sink.
extends SceneTree
const Mix=preload("res://sound/mix.gd")
var issues:=0
var checks:=0
var sound:Mix

func _initialize()->void:run.call_deferred()
func check(ok:bool,where:String)->void:
	checks+=1
	if ok:return
	if issues<16:push_error(where)
	issues+=1
func tick(frames:int)->void:
	for j in frames:sound._process(1./30.)
func run()->void:
	sound=Mix.new()
	sound.enabled=true
	sound._recording=true
	root.add_child(sound)
	sound.set_process(false)
	sound.unlock()
	var track_set:={}
	var combat_set:={}
	for state in Mix.SCENES:
		for key in Mix.SCENES[state]:
			track_set[key]=true
			if state in Mix.SKIRMISH and not key in ["vent","night"]:combat_set[key]=true
			check(float(Mix.SCENES[state][key])<=.4,"headroom "+state+" "+key)
		sound.scene(state)
		tick(45)
		check(sound._beds.size()==Mix.SCENES[state].size() and sound._pending.is_empty(),"tails "+state)
		for key in sound._beds:
			var line=sound._beds[key]
			check(line.target>0. and line.stream.loop and line.playing,"active loop "+key)
			check(line.volume_linear>0. and line.level<=.401,"volume "+key)
			if key.begins_with("score_"):check(line.stream.get_length()>(12. if key=="score_wake_water" else 25.),"truncated "+key)
		await process_frame
	check(combat_set.size()==12 and Mix.SKIRMISH.size()==12 and Mix.ROOM.size()==12,"12 distinct encounter scores")
	var ops=preload("res://front/routes.gd")
	for sound_tag in ops.SCORE:
		check(Mix.SCENES.has(sound_tag),"mission "+sound_tag)
		for key in Mix.SCENES[sound_tag]:
			if key.begins_with("score_"):
				check(not combat_set.has(key),"repeated battle theme "+key)
				combat_set[key]=true
	check(combat_set.size()==12+ops.SCORE.size(),"every battle has its own theme")
	var route:Array=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json")).cuts
	for row in route:
		if row.kind=="job":check(Mix.job_scene(row.id,0) in Mix.SCENES,"unscored job "+row.id)
		if row.kind!="shot":continue
		var key:=Mix.film_scene(row)
		check(key in Mix.SCENES or key=="","missing "+row.id)
		if row.id in ["jam","strike","trigger","clear","lighter","recognise","needle","breathe","cover","scar","pocket","reply"]:check(key=="","silence "+row.id)
	for stage in 5:check(Mix.job_scene("skiff",stage) in Mix.SCENES,"skiff")
	var s:={"alert":false,"suspicion":0.,"_searching":false}
	sound.yard_scene(s)
	tick(41)
	var loop=sound._beds.score_veil
	s.suspicion=.21;sound.yard_scene(s);tick(2)
	check(sound._mode=="suspense" and sound._beds.score_veil==loop,"no loop restart on suspicion")
	s.suspicion=.087;sound.yard_scene(s);tick(6)
	check(sound._mode=="suspense","hysteresis")
	s.suspicion=.01;sound.yard_scene(s)
	check(sound._mode=="veil","return to patrol")
	s.alert=true;sound.yard_scene(s)
	tick(1)
	check(loop.level>0. and loop.target<0.,"crossfade")
	tick(32)
	check(sound._mode=="alarmyard" and not sound._beds.has("score_veil"),"combat after alert")
	s._searching=true;sound.yard_scene(s)
	tick(25)
	check(sound._mode=="suspense" and sound._beds.has("score_veil"),"lost contact suspense")
	s.alert=false;s._searching=false;sound.yard_scene(s)
	tick(41)
	check(sound._mode=="veil" and sound._beds.size()==2,"return after hiding")
	sound.volumes(0.,1.,1.)
	check(sound._beds.night.volume_linear>0. and sound._beds.score_veil.volume_linear<.00005,"independent music mute")
	sound.volumes(1.,0.,1.)
	check(sound._beds.night.volume_linear<.00005 and sound._beds.score_veil.volume_linear>.18,"independent ambience mute")
	sound.hold(true)
	check(sound._beds.score_veil.stream_paused and sound._beds.score_veil.volume_linear<.00005,"pause")
	sound.hold(false)
	check(not sound._beds.score_veil.stream_paused and sound._beds.score_veil.volume_linear>.2,"unpause")
	if sound.takes.is_empty():
		check(sound.speak("test",["",""])==.0 and sound.reading.is_empty(),"no voice track")
		tick(6)
		check(sound._duck>.95,"no duck on subtitle")
	else:
		var first:String=sound.takes.keys()[0]
		var row:Array=sound.takes[first]
		check(sound.speak(first,[row[0],row[1]])>.0,"voice")
		tick(6)
		check(sound._duck<.55,"dialogue duck")
	sound.silence();tick(40)
	check(sound._duck>.98,"duck release")
	for k in 36:
		sound.scene(Mix.SKIRMISH[k%12]);tick(1)
		sound.scene("rain");tick(1)
	tick(65)
	check(sound._beds.size()==2,"rapid transitions")
	sound.scene("",true)
	check(sound._beds.is_empty() and sound._pending.is_empty(),"hard silence")
	sound.free()
	# Let the audio server retire stopped Vorbis playbacks before teardown.
	for frame in 30:await process_frame
	print("Music ",checks," checks ",issues," failures, ",track_set.size()," stems, ",Mix.SCENES.size()," mixes")
	quit(int(issues>0))
