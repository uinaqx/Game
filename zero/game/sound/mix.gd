extends Node
## One exclusive voice channel, bounded and prioritized Foley pool and
## short crossfades. Beds are decoded lazily after the first gesture.
const CUES := {
	"knuckle":[.72,166,.0,5],"tankshot":[.68,262,.0,5],
	"siren07":[.7,800,.0,5],"overflight":[.7,4900,.0,4],
	"rotorpass": [.663,3400,.0,5],
	"smokecan": [.613,103,.015,3], "pintab": [.487,96,.017,3],
	"sniper": [.795,144,.013,5], "shotgun": [.652,125,.024,5],
	"compact1": [.492,36,.023,4], "compact2": [.491,36,.019,4], "compact3": [.498,36,.021,4],
	"lightmg1": [.646,41,.018,4], "lightmg2": [.641,41,.017,4], "lightmg3": [.649,41,.019,4],
	"boltup": [.605,93,.009,3], "boltlock": [.346,114,.016,3],
	"pump": [.521,102,.015,3], "beltlock": [.471,211,.024,3],
	"blade_bind": [.308, 110, .026, 4],
	"slug_turn": [.352, 95, .029, 4],
	"glance": [.183, 221, .069, 1],
	"gate_rise": [.463, 320, .033, 3],
	"release_lock": [.422, 270, .029, 3],
	"scan_ok": [.414, 327, .008, 3],
	"pickup": [.55, 395, .013, 4],
	"ironstep": [.292, 106, .058, 1],
	"ironstep_b": [.298, 106, .067, 1],
	"pad_press": [.284, 48, .035, 2],
	"pad_deny": [.346, 239, .012, 3],
	"detent": [.299, 51, .046, 2],
	"muffled": [.49, 80, .033, 4],
	"net_up": [.29, 650, .015, 3],
	"net_reply": [.31, 650, .026, 3],
	"presswall": [.36, 240, .054, 2],
	"haul_grip": [.38, 320, .018, 2],
	"haul_slide": [.245, 260, .076, 1],
	"haul_lay": [.43, 320, .026, 2],
	"alarm": [0.28, 630, 0.0, 5],
	"bell": [0.295,520, 0.000, 4],
	"brake": [0.26, 389, 0.034, 2],
	"breath": [0.56, 100, 0.03, 4],
	"burn": [0.52, 200, 0.02, 3],
	"cable": [0.18, 5500, 0.007, 0],
	"can": [0.37, 140, 0.000, 3],
	"card": [0.45, 109, 0.033, 3],
	"charge": [0.32888, 143, 0.000, 5],
	"chime": [0.44,  35, 0.000, 4],
	"chips": [0.43, 136, 0.04, 3],
	"clap": [0.49, 92, 0.0, 4],
	"cloth": [0.42, 130, 0.02, 3],
	"cut": [0.39, 119, 0.048, 1],
	"dodge": [0.41,  78, 0.084, 2],
	"door": [0.6, 300, 0.0, 3],
	"drop": [0.53, 96, 0.009, 3],
	"emp": [0.59, 90, 0.0, 5],
	"endstop": [0.53, 80, 0.05, 4],
	"fail": [0.39, 531, 0.000, 4],
	"fall": [0.53, 96, 0.009, 3],
	"finalshot": [0.94, 200, 0.0, 6],
	"gasp": [0.65, 100, 0.0, 5],
	"gear": [0.31, 112, 0.06, 1],
	"glass": [0.40,  36, 0.009, 3],
	"guard": [0.45,  70, 0.063, 2],
	"heal": [0.39, 182, 0.000, 3],
	"heavy": [0.42, 122, 0.055, 2],
	"hit": [0.445, 61, 0.087, 2],
	"horn": [0.31, 590, 0.007, 3],
	"hurt": [0.55,  84, 0.055, 3],
	"inject": [0.51, 100, 0.0, 4],
	"knife_out": [0.53, 96, 0.009, 3],
	"latch": [0.53, 96, 0.009, 3],
	"light": [0.35,  65, 0.071, 1],
	"lighter": [0.89, 106, 0.0, 6],
	"mail": [0.28, 100, 0.000, 3],
	"metal": [0.27, 120, 0.058, 1],
	"motor": [0.35, 980, 0.035, 2],
	"parry": [0.40454,  84, 0.000, 5],
	"pat": [0.53, 96, 0.009, 3],
	"perfect": [0.55, 143, 0.022, 4],
	"pistol": [0.39, 65, 0.032, 2],
	"place": [0.53, 96, 0.009, 3],
	"pocket": [0.53, 96, 0.009, 3],
	"radio": [0.25, 150, 0.02, 3],
	"red": [0.20230, 146, 0.000, 5],
	"reload": [0.38, 640, 0.0, 2],
	"rifle": [0.33, 72, 0.029, 2],
	"ring1": [0.53, 96, 0.009, 3],
	"ring2": [0.53, 96, 0.009, 3],
	"ring3": [0.53, 96, 0.009, 3],
	"scan": [0.25, 100, 0.0, 4],
	"short": [0.41, 200, 0.02, 3],
	"shut": [0.77, 86, 0.0, 5],
	"slide": [0.53, 96, 0.009, 3],
	"snap": [0.41, 100, 0.02, 3],
	"special": [0.435,133, 0.029, 3],
	"splash": [0.43, 212, 0.078, 2],
	"static": [0.25, 640, 0.035, 3],
	"step": [0.26, 86, 0.119, 1],
	"step_b": [0.25, 90, 0.118, 1],
	"switch": [0.33, 180, 0.038, 2],
	"tick": [0.16, 142, 0.01, 1],
	"tone": [0.37, 42, 0.0, 4],
	"ui": [0.19, 65, 0.03, 1],
	"ultimate": [0.51, 484, 0.000, 4],
	"warn": [0.245,136, 0.004, 4],
	"water": [0.3, 70, 0.012, 3],
	"wet": [0.16,  91, 0.072, 0],
	"wet_b": [0.16,  91, 0.074, 0],
	"wick": [0.22, 65, 0.0, 4],
	"win": [0.48, 495, 0.000, 4],
	"winch": [0.34, 688, 0.033, 2],
	"wind": [0.46, 150, 0.000, 2],
	"wing": [0.42, 108, 0.027, 2],
	# The foreground report and the reflected sound are separate. A long
	# tail can be stolen by the mixer without cutting the next shot in half.
	"sidearm1": [0.689, 33, 0.016, 4],
	"sidearm2": [0.693, 33, 0.016, 4],
	"sidearm3": [0.681, 33, 0.016, 4],
	"carbine1": [0.665, 33, 0.014, 4],
	"carbine2": [0.643, 33, 0.014, 4],
	"carbine3": [0.651, 33, 0.014, 4],
	"concourse": [0.142, 190, 0.046, 1],
	"seawall": [0.153, 190, 0.054, 1],
	"holdgun": [0.143, 345, 0.057, 1],
	"unseat": [0.376, 156, 0.032, 2],
	"insert": [0.383, 170, 0.026, 3],
	"closebolt": [0.42, 165, 0.023, 3],
	"latchback": [0.315, 185, 0.026, 3],
	"emptyclip": [0.27, 97, 0.016, 2],
	"case1": [0.150, 115, 0.071, 0],
	"case2": [0.155, 115, 0.082, 0],
	"bounce": [0.087, 167, 0.085, 0],
	"clay": [0.204, 88, 0.096, 1],
	"hardplate": [0.246, 72, 0.052, 2],
	"softplate": [0.222, 66, 0.097, 2],
	"perforate": [0.279, 113, 0.029, 3],
	"breakglass": [0.217, 148, 0.080, 1],
	"rail": [0.185, 121, 0.091, 1],
	"toll": [0.231, 101, 0.016, 3],
	"inbound_l": [0.28, 95, 0.061, 2],
	"inbound_r": [0.28, 95, 0.061, 2],
	"inbound_c": [0.27, 95, 0.061, 2],
	"passing_l": [0.253, 162, 0.045, 2],
	"passing_r": [0.253, 162, 0.045, 2],
	"deckshot": [0.512, 0, 0., 4],
	"deckstop": [0.465, 50, 0., 3],
	"launch": [0.63, 200, 0.019, 4],
	"blast": [0.6, 94, 0.015, 4],
}
const VOICES:=16
const RETAINED:=["parry","red","charge"]
const ALIAS:={"lmg":"lightmg1","smg":"compact1","death":"fail","click":"tick","shoot":"rifle","jump":"gear","break":"metal"}
# The 12 fight slots have different arrangements. After a fight, tails
# decay into the quieter music of the location while control is retained.
const SKIRMISH:=[ "breach","cargo","cranes","turbines","sightline","duel",
	"beachhead","underground","hoist","conduit","warden","closing" ]
const ROOM:=[ "rain","shed","quay","shaft","gallery","chief",
	"underdock","echo","shaft","locks","heartbeat","vault" ]
const SCENES:={
 "overwatch":{"score_seaglass":.364,"vent":.095,"deep":.105},
 "sweep":{"score_sweep":.363,"night":.132},
 "advance":{"score_advance":.38,"tracks19":.125,"night":.081,"tideline":.208},
 "last_boat":{"score_last_boat":.391,"tracks19":.096,"night":.117,"tideline":.232},
 "wake_water":{"score_wake_water":.33,"vent":.149},
 "cage":{"vent":.174,"night":.106},
 "apron":{"score_overture":.38,"night":.144},
 "causeway":{"score_suspension":.374,"night":.131},
 "arcade":{"score_awning":.379,"night":.127},
 "depot":{"score_switchyard":.37,"vent":.124},
 "sea_wall":{"score_hothouse":.372,"vent":.105},
 "mast":{"score_headland":.385,"night":.137},
 "title":{"title":.36,"night":.106}, "memory":{"score_home":.29},
 "fan":{"score_glass":.236,"vent":.129}, "rain":{"night":.179,"score_tide":.26},
 "hollow":{"vent":.135,"deep":.19}, "loss":{"score_vault":.28,"vent":.067},
 "calm":{"title":.214,"night":.075}, "end":{"loss":.35},
 "shed":{"score_veil":.235,"vent":.104}, "quay":{"score_tide":.32,"night":.175},
 "shaft":{"score_quarry":.195,"vent":.129}, "gallery":{"night":.19,"score_stride":.195},
 "chief":{"score_glass":.172,"night":.156}, "underdock":{"score_glass":.232,"vent":.12},
 "echo":{"score_tide":.237,"vent":.12}, "locks":{"score_cipher":.213,"vent":.113},
 "heartbeat":{"deep":.213,"vent":.17}, "vault":{"score_vault":.195,"vent":.086},
 "breach":{"score_breach":.382,"night":.146}, "cargo":{"score_forge":.374,"vent":.152},
 "cranes":{"action":.384,"night":.158}, "turbines":{"score_rotor":.373,"vent":.145},
 "sightline":{"score_sightline":.371,"night":.146}, "duel":{"score_duel":.396,"vent":.089},
 "beachhead":{"score_breakwater":.372,"vent":.144}, "underground":{"score_pressure":.384,"vent":.127},
 "hoist":{"score_hoist":.371,"vent":.113}, "conduit":{"score_conduit":.378,"vent":.115},
 "warden":{"score_warden":.396,"vent":.091}, "closing":{"score_closing":.398,"vent":.109},
 "veil":{"score_veil":.306,"night":.179}, "suspense":{"score_veil":.315,"deep":.119,"night":.118},
 "alarmyard":{"score_pursuit":.381,"night":.151},
 "roof":{"score_stride":.318,"night":.165},
 "departure":{"score_tide":.24,"night":.18}, "channel":{"score_channel":.342,"night":.134},
 "gunboat":{"score_guns":.392,"night":.118}, "bore":{"score_quarry":.349,"vent":.119},
 "rider":{"score_riser":.366,"vent":.133}, "optical":{"score_cipher":.235,"vent":.125},
 "sequence":{"deep":.123,"vent":.088},"range":{"score_forge":.151,"vent":.093},
 "discharge":{"score_ward":.278,"night":.079},"records":{"score_vault":.193,"vent":.082}
}
# One cue can play continuously across a cut with a different mix. Let
# long conversations breathe and keep the motif off during the final click.
static func film_scene(shot:Dictionary)->String:
	if shot.music=="":return ""
	if shot.group=="chief":return "chief"
	if shot.id=="corner_a":return "shed"
	if shot.id in ["corner_b","kneel","plan"]:return "echo"
	if shot.id in ["down","wire","call"]:return "heartbeat"
	if shot.id in ["approach","iris","open","threat"]:return "vault"
	if shot.id in ["splinter","reload","grip","calm"]:return "underdock"
	if shot.group=="repeat":return "discharge"
	return shot.music
static func job_scene(id:String,stage:int)->String:
	if id=="skiff":return ["departure","channel","channel","gunboat","bore"][clampi(stage,0,4)]
	return {"overwatch":"overwatch","roofs":"roof","gondola":"rider","bells":"sequence","mirrors":"optical","pigeon":"calm"}.get(id,"calm")
func yard_scene(sim,sector:int=13)->void:
	if sector>=6 and sector<=11:
		var quiet:String=ROOM[sector]
		if sim.alert and not sim._searching:scene(SKIRMISH[sector])
		elif sim._searching or sim.net.caller>=0 or sim.suspicion>.35:scene("suspense")
		elif sim.suspicion<.12 or _mode==SKIRMISH[sector]:scene(quiet)
		return
	# Hysteresis avoids restarting a cue on the edge of a pool of light.
	if sim.alert:scene("suspense" if sim._searching else "alarmyard")
	elif sim.suspicion>.16:scene("suspense")
	elif sim.suspicion<.055 or _mode=="alarmyard":scene("veil")

var stopped:=false
class Channel extends AudioStreamPlayer:
	var level: float = 0.0
	var target: float = 0.0
	var kind: String = ""
	var rank: int = 0
	var began: int = 0

var _library := {}
var _recent := {}
var _rng := RandomNumberGenerator.new()
var _pool: Array[Channel] = []
var _beds: Dictionary = {}
var _pending: Array[Channel] = []
var _to_prime := 0
var _unlocked := not OS.has_feature("web")
var _speech:AudioStreamPlayer
var _voice := .78
var takes:Dictionary={}
var pack:=preload("res://sound/voice_pack.gd").new()
var _to_warm:Array=[]
const FIELD_BEDS:=["apron","causeway","arcade","depot","sea_wall","mast","sweep","advance","last_boat","alarmyard","overwatch","rider","roof"]
const AMBIENCE:=["night","vent","tracks19","tideline"]
var reading:=""
var _music := 0.75
var _effects := 0.85
var _mode := "-"
var _duck := 1.0
var _duck_until := 0
var _last_ms := 0
var _recording := Engine.get_write_movie_path()!=""
var _movie_time := 0.
var _quiet := false
var _belt:AudioStreamPlayer
var _belt_age:=.0
var _belt_tail:=.0
var _belt_on:=false
var _belt_start:=0
var _staged:Dictionary={}
var enabled := AudioServer.get_driver_name() != "Dummy" or Engine.get_write_movie_path() != ""


func _ready() -> void:
	set_process_input(not _unlocked and enabled)
	takes=JSON.parse_string(FileAccess.get_file_as_string("res://voice/index.json"))
	if not enabled:
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	# A complete build ships its own clips. A personal pack may fill gaps
	# in a subtitle-only export but must never undo an edit to the script.
	pack.bind_index(takes)
	if not OS.has_feature("web") and takes.size()<414:
		pack.setup()
		pack.merge_into(takes)
	if not OS.has_feature("web"):
		pack.supplement(takes,["user://",OS.get_executable_path().get_base_dir()])
		_to_warm=CUES.keys()
	_speech=AudioStreamPlayer.new()
	_speech.name="Headset"
	_speech.volume_linear=0. if (_quiet or stopped) else _voice
	_speech.finished.connect(_voice_ended)
	add_child(_speech)
	_belt=AudioStreamPlayer.new()
	_belt.name="DeckBelt"
	add_child(_belt)
	_rng.randomize()
	_last_ms = _now()
	for i in VOICES:
		var line := Channel.new()
		add_child(line)
		_pool.append(line)


func _exit_tree()->void:
	pack.close()

func combat_music()->bool:
	return _mode in SKIRMISH or _mode in FIELD_BEDS

# Cache compressed samples behind the initial loading cover. Never start
# playback during warm-up or instantiate a player for each weapon.
func prime_fx()->bool:
	if _to_warm.is_empty():return true
	var deadline:=Time.get_ticks_usec()+1750
	for i in 12:
		var key:String=_to_warm.pop_front()
		if not _library.has(key):_library[key]=load("res://sound/%s.ogg"%key)
		if _to_warm.is_empty():return true
		if Time.get_ticks_usec()>deadline:break
	return false

func prime_voice(id:String)->void:
	if _speech and takes.has(id):pack.prefetch(id)

func _now() -> int:
	return roundi(_movie_time*1000.) if _recording else Time.get_ticks_msec()

func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton
			or event is InputEventScreenTouch or event is InputEventJoypadButton) and event.is_pressed():
		unlock()


func unlock() -> void:
	# Do not start on page load, even in WebViews that allow autoplay.
	_unlocked = true
	set_process_input(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_quiet = true
		_update_levels()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_quiet = false
		_update_levels()


func _voice_ended() -> void:
	reading=""

func silence() -> void:
	reading=""
	if _speech:
		_speech.stop()
		_speech.stream=null

func speak(key:String,line:Array) -> float:
	silence()
	if not takes.has(key) or not _speech or not _unlocked:return 0.
	var row:Array=takes[key]
	if row[0]!=line[0] or row[1]!=line[1]:return 0.
	# The current player retains its stream even when the cue leaves the cache.
	var local:=pack.is_builtin(key)
	_speech.stream=pack.stream(key)
	if not _speech.stream:return .0
	_speech.pitch_scale=1. if local else clampf(_speech.stream.get_length()/maxf(.15,float(row[2])),1.,1.1)
	_speech.volume_linear=0. if (_quiet or stopped) else _voice
	reading=key
	_speech.play()
	_speech.stream_paused=stopped
	return float(row[2])

func resume_take(key:String,offset:float)->void:
	if not takes.has(key) or offset<.0 or offset>=float(takes[key][2])-.03:return
	var row:Array=takes[key]
	if speak(key,[row[0],row[1]])>.0:_speech.seek(offset)

func mouth(seconds:float) -> float:
	if reading=="" or not takes.has(reading):return 0.
	var row:Array=takes[reading]
	if row.size()<4:return 0.
	var values:Array=row[3]
	var point:=maxf(0.,seconds*25.-.4)
	var i:=floori(point)
	if i+1>=values.size():return 0.
	return lerpf(values[i],values[i+1],point-i)/99.

func volumes(music: float, effects: float, voice:float=-1.) -> void:
	if voice>=.0:_voice=clampf(voice,0.,1.)
	elif music==.0 and effects==.0:_voice=.0
	_music = clampf(music, 0.0, 1.0)
	_effects = clampf(effects, 0.0, 1.0)
	_update_levels()


func _update_levels() -> void:
	if _belt:_belt.volume_linear=.0 if _quiet or stopped else CUES.deckshot[0]*_effects
	if _speech:
		_speech.volume_linear=0. if (_quiet or stopped) else _voice
	for line: Channel in _beds.values():
		_mix_bed(line)
	for line in _pool:
		if line.playing:
			line.volume_linear = 0.0 if (_quiet or stopped) else line.level * _effects


func _mix_bed(line: Channel) -> void:
	var gain := _effects if line.kind in AMBIENCE else _music*_duck*(1.3 if combat_music() else 1.)
	line.volume_linear = 0.0 if (_quiet or stopped) else line.level * gain



func hold(state:bool) -> void:
	if state:_stop_belt(false)
	stopped=state
	if _speech:_speech.stream_paused=state
	for line:Channel in _beds.values():line.stream_paused=state
	for line in _pool:
		if state and line.playing:line.stop()
	_update_levels()

# A door or reader can outlast the shutter. Discard gunfire and other
# simulation sounds immediately, but let the mechanical release ring out.
const BRIDGES:=["gate_rise","scan_ok","release_lock","cloth"]
func cut_fx(crossing:bool=false) -> void:
	_stop_belt(false)
	var keep:Dictionary={}
	for ch in _pool:
		if not ch.playing:continue
		if crossing and ch.kind in BRIDGES:
			keep[ch.kind]=ch.began
			continue
		ch.stop()
	_recent=keep

# The next room music stays compressed in RAM until the crossfade.
# Read it while the room is being assembled, never on the last kill.
func prime_room(index:int)->void:
	_staged.clear()
	if not enabled or index<0 or index>=ROOM.size():return
	for mix in [ROOM[index],SKIRMISH[index]]:
		for k in SCENES[mix]:
			if not _beds.has(k):_staged[k]=load("res://sound/%s.ogg"%k)

func prime_belt()->void:
	if not _belt or _belt.stream:return
	var audio:=load("res://sound/deckshot.ogg") as AudioStreamOggVorbis
	audio.loop=true
	_belt.stream=audio
	_library.deckstop=load("res://sound/deckstop.ogg")
	_belt.volume_linear=CUES.deckshot[0]*_effects

func _belt_shot()->void:
	prime_belt()
	if not _belt:return
	if not _belt.playing:
		_belt_age=.0
		_belt_start+=1
		_belt.volume_linear=CUES.deckshot[0]*_effects
		_belt.play()
	_belt_tail=.0
	_belt_on=true

func set_belt_trigger(live:bool)->void:
	_belt_on=live
	if not live and _belt and _belt.playing and _belt_tail<=.0:
		# A complete tap between two video frames still has one attack.
		_belt_tail=maxf(.016,.083-_belt_age)

func _stop_belt(tail:bool)->void:
	_belt_on=false;_belt_tail=.0;_belt_age=.0
	if not _belt or not _belt.playing:return
	_belt.stop()
	if tail:play_cue("deckstop",.93)

func scene(tag:String,hard:bool=false) -> void:
	if _mode==tag and not hard:return
	if _pool.is_empty():
		_mode=tag
		return
	_pending.clear()
	if hard:
		for ch:Channel in _beds.values():
			ch.stop()
			ch.queue_free()
		_beds.clear()
		cut_fx()
	_mode=tag
	for ch:Channel in _beds.values():ch.target=-1.
	var plans:Dictionary=SCENES.get(tag,{})
	for key in plans:_bed(key,float(plans[key]))
	_to_prime=_pending.size() if OS.has_feature("web") else 0
func _bed(key: String, gain: float) -> void:
	if _beds.has(key):
		_beds[key].target = gain
		if not _beds[key].playing:
			_pending.append(_beds[key])
		return
	var stream := (_staged[key] if _staged.has(key) else load("res://sound/%s.ogg" % key)) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var line := Channel.new()
	line.kind = key
	line.target = gain
	line.stream = stream
	line.volume_linear = 0.0
	add_child(line)
	_beds[key] = line
	_pending.append(line)


func _start_layers() -> bool:
	# Warm one stem per frame while the previous score continues playing.
	# Scheduling both new music tracks together keeps percussion locked to melody.
	if _to_prime > 0:
		_to_prime -= 1
		var stream := _pending[_to_prime].stream
		if not AudioServer.is_stream_registered_as_sample(stream):
			AudioServer.register_stream_as_sample(stream)
		return false
	if not _unlocked:
		return false
	for line in _pending:
		line.play()
	_pending.clear()
	return true


func _process(delta: float) -> void:
	# Hit-stops change simulation speed. Envelopes continue in wall-clock time.
	if stopped:return
	if _recording:_movie_time+=delta
	var now := _now()
	var dt := delta if _recording else clampf((now - _last_ms) * 0.001, 0.0, 0.12) if _last_ms else delta
	_last_ms = now
	if _belt and _belt.playing:
		_belt_age+=dt
		if not _belt_on:
			_belt_tail-=dt
			if _belt_tail<=.0:_stop_belt(true)
			else:_belt.volume_linear=.0 if _quiet else CUES.deckshot[0]*_effects*smoothstep(.0,.026,_belt_tail)
	if not _pending.is_empty() and not _start_layers():
		return
	var before := _duck
	var target:=(.90 if combat_music() else .79 if _mode in ["gunboat","bore"] else .64) if now<_duck_until else 1.
	if _speech and _voice>0. and _speech.playing:target=.60 if combat_music() else .44
	_duck = move_toward(_duck,target,dt*(8. if target<_duck else 1.5))
	var retiring := false
	var fading := false
	for key in _beds:
		var line: Channel = _beds[key]
		var old := line.level
		var rate:=.57 if line.target<.0 else .43
		if line.kind in AMBIENCE:rate=.33
		elif combat_music() or _mode=="gunboat":rate=.92
		elif _mode in ["memory","vault","records","loss","fan"]:rate=.31
		line.level = move_toward(old, maxf(0.0, line.target), dt * rate)
		if line.target < 0.0:
			retiring = true
			fading = fading or line.level > 0.0
		if old != line.level or before != _duck:
			_mix_bed(line)
	if retiring and not fading:
		# Return both members of a synchronized pair together, including on a
		# rapid boss retry that reverses an unfinished crossfade.
		for key in _beds.keys():
			var old_line: Channel = _beds[key]
			if old_line.target < 0.0:
				old_line.stop()
				old_line.queue_free()
				_beds.erase(key)


func play_cue(cue: String, intensity: float = 1.0, pitch: float=1.) -> void:
	if _pool.is_empty() or stopped:return
	var line_fire:=cue.begins_with("line_")
	var sample:=cue.trim_prefix("line_") if line_fire else String(ALIAS.get(cue,cue))
	if not line_fire:cue=sample
	if not _unlocked or _quiet or _effects <= 0.0 or intensity <= 0.0 or not CUES.has(sample):
		return
	if cue=="deckshot":
		_belt_shot()
		return
	var spec: Array = [.51,85,.023,1] if line_fire else CUES[sample]
	var now := _now()
	if now - int(_recent.get(cue, -10000)) < int(spec[1]):
		return
	# Limit overlap per sample and prefer stealing the oldest low-priority tail.
	var chosen: Channel
	var count := 0
	var active := 0.0
	for line in _pool:
		if not line.playing:
			chosen = line
			continue
		if cue in ["chime","tone"] and line.kind==cue:
			line.level *= 0.48
			line.volume_linear = line.level * _effects
		var age := now - line.began
		active += line.level * clampf(1.0 - age / 350.0, 0.0, 1.0)
		if line.kind == cue:
			count += 1
		if chosen != null and not chosen.playing:
			continue
		if line.rank > int(spec[3]) or (age < 97 and not cue in RETAINED):
			continue
		if chosen == null or line.rank < chosen.rank or (line.rank == chosen.rank and line.began < chosen.began):
			chosen = line
	if chosen == null or (count >= 3 and cue!="chime"):
		return
	if not _library.has(sample):
		_library[sample] = load("res://sound/%s.ogg" % sample)
	if _library[sample] == null:
		return
	_recent[cue] = now
	var spread: float = spec[2]
	chosen.stop()
	chosen.kind = cue
	chosen.stream = _library[sample]
	chosen.began = now
	chosen.rank = spec[3]
	chosen.pitch_scale = 1.0 if cue in RETAINED else clampf(pitch + _rng.randf_range(-spread, spread),.5,1.7)
	# Leave both retained tells at their exact original relative levels. Even
	# under load they have priority over ordinary impacts, steps and music.
	var masking := 1. if cue in RETAINED else sqrt(1.0 + active * 0.74)
	chosen.level = float(spec[0]) * minf(intensity, 1.12) / masking
	if _speech and _speech.playing and _voice>.0 and not cue in RETAINED:chosen.level*=.72 if combat_music() else .56
	chosen.volume_linear = chosen.level * _effects
	chosen.play()
	if chosen.rank >= 4 or cue in ["hurt","break","chips"]:
		var emphasis := 135 if cue in ["warn", "red", "hurt"] else 310
		if cue=="lighter":emphasis=560
		if cue.begins_with("ultimate") or cue in ["win", "fail"]:
			emphasis = 710
		_duck_until = maxi(_duck_until, now + emphasis)
