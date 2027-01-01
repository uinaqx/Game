## godot --headless --path game --script ../tests/voice_cache20.gd
## Exercise real OGG streams, sequential prefetch, skips and partial builds.
extends SceneTree

const Loader=preload("res://sound/voice_pack.gd")
const Mixer=preload("res://sound/mix.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<12:printerr("FAIL ",label)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var pack:=Loader.new()
	var sheet:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Loader.SHEET))
	var index:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voice/index.json"))
	# Paths may exist even when absent from this build's index.
	var partial:={"A001":index.A001,"../A002":index.A002,"A003":index.A003.slice(0,3)+[[]]}
	pack.bind_index(partial)
	pack.scan([])
	for id in ["A002","A003","../A002","a001","tape0","silence","res://voice/vA001.ogg"]:
		pack.prefetch(id)
		check(pack.stream(id)==null and not pack.is_builtin(id) and pack.find_take(id).is_empty(),"reject "+id)
	check(pack._bank.is_empty(),"nothing queued for unknown lines")
	pack.prefetch("A001")
	pack.prefetch("A001")
	check(pack._bank.size()==1 and pack.is_builtin("A001"),"one request")
	var tutorial:=pack.stream("A001")
	check(tutorial!=null and absf(tutorial.get_length()-1.265)<.001,"use edited file")
	check(pack.find_take("A001")[1]=="先别急着看靶。" and pack._bank.size()==1,"edited text, missing successor")
	pack.bind_index(index)
	check(pack._bank.is_empty(),"rebind")
	var count:=0
	for id:String in sheet:
		if count==0:pack.prefetch(id)
		var clip:=pack.stream(id)
		check(clip is AudioStreamOggVorbis and absf(clip.get_length()-index[id][2])<.002,"stream "+id)
		check(pack.stream(id)==clip,"retained "+id)
		var next:String=sheet[id][4]
		if not next.is_empty():check(pack._bank.has(next),"prefetch "+next)
		check(pack._bank.size()<=Loader.BANK_LIMIT,"bounded "+id)
		count+=1
	check(not pack._bank.has("A001"),"evict stale takes")
	check(tutorial==pack.stream("A001"),"live player keeps clip")
	for id:String in sheet:
		pack.prefetch(id)
		check(pack._bank.size()<=Loader.BANK_LIMIT,"skip "+id)
	pack.close()
	check(pack._bank.is_empty() and not pack.is_builtin("A001") and not pack.stream("A001"),"close in flight")
	pack.bind_index(index)
	pack.prefetch("chief-seen")
	check(pack.stream("chief-seen") is AudioStreamOggVorbis,"hyphenated ID after reopen")
	pack.close()
	# Force the real mixer in a headless build. Do not keep clips alive
	# via a separate test cache while the player is exercising skip/pause.
	tutorial=null
	var mix:=Mixer.new()
	mix.enabled=true
	root.add_child(mix)
	mix.set_process(false)
	mix.unlock()
	for uid:String in ["A001","A002","failure0","f14_opening_01","chief-seen","rec_raw0","reply0"]:
		var row:Array=index[uid]
		mix.prime_voice(uid)
		check(mix.pack._bank.has(uid),"mixer queues "+uid)
		var played:=mix.speak(uid,[row[0],row[1]])
		check(played==row[2] and mix.reading==uid and mix._speech.playing,"starts "+uid)
		check(absf(mix._speech.stream.get_length()-played)<.002 and mix._speech.pitch_scale==1.,"original timing "+uid)
		mix.hold(true)
		check(mix._speech.stream_paused,"pause "+uid)
		mix.hold(false)
		mix.silence()
		mix.resume_take(uid,played*.25)
		check(mix.reading==uid and mix._speech.playing,"resume "+uid)
		check(mix.speak(uid,[row[0],"未知台词"])==.0 and not mix._speech.playing,"wrong words "+uid)
		check(mix.speak(uid,["角色不符",row[1]])==.0 and mix.reading.is_empty(),"wrong role "+uid)
	mix.silence()
	var owner=mix.pack
	mix.free()
	check(owner._bank.is_empty(),"mixer closes bank")
	# Let the audio device consume its outstanding stop commands.
	for i in 15:await process_frame
	print("Built-in OGG cache ",count," recordings, ",checks," checks, ",failures," failures")
	quit(int(failures>0))
