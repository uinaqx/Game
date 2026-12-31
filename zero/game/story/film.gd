extends RefCounted
## Editors, the live game and the capture rig all use the same shot clock. The
## visible instant at the door and the two identical wakes have fixed lengths.
const Cabin=preload("res://shots/cabin.gd")
const Cast=preload("res://cast/operator.gd")
const ROLES={"hero":"he","civil":"he","bare":"he","home":"she","doctor":"she","commander":"lin","chief":"du","shao":"shao"}
var _speakers:Dictionary={}
const LineMotion=preload("res://story/line_motion.gd")
var _performance:=LineMotion.new()
var _lip_sheet:Dictionary={}
var _lip_loaded:=false
var _last_face
var g
var stage
var group:=""
var geography:Dictionary={}
var shot:Dictionary={}
var line:Dictionary={}
var elapsed:=0.
var length:=0.
var current:=-1
var time:=0.
var spoken:=false
var waiting:=false
var next_sound:=0
var marks:Array[Vector2]=[]
var fixed:=false
var silent:=false

func purge()->void:
	_speakers.clear()
	_last_face=null
	if is_instance_valid(stage):stage.free()
	stage=null
	group=""
func prepare(where:String)->void:
	if group==where and is_instance_valid(stage):return
	purge()
	g.reset_camera()
	group=where
	match group:
		"title","home","repeat","wake":stage=Cabin.new()
		"relay":stage=load("res://shots/relay.gd").new()
		"inserts":stage=load("res://shots/insert.gd").new()
		"vault":stage=load("res://shots/vault.gd").new()
		_:
			stage=load("res://shots/field.gd").new()
			stage.geography=geography
	if group in ["title","home","repeat","wake","vault","relay"]:geography.clear()
	g.add_child(stage)
	stage.setup(g.cam,int(g.shelf.prefs.quality),bool(g.shelf.prefs.reduced),group)
	if group=="echo" and g.get("_insert") is Dictionary and not g._insert.is_empty():
		stage.borrow_deck(g.fight.scene)
	if group!="title":
		for actor in stage.get_children():
			if actor is Cast and actor.face!=null and ROLES.has(actor.role):
				_speakers[ROLES[actor.role]]=actor.face

# A partial personal dub is valid. Bind only the exact line and identity
# that were current when its recording was added to the project.
func recorded(row:Dictionary)->bool:
	if row.is_empty() or row.get("hold",false) or g.sound.takes.is_empty():return false
	var take=g.sound.takes.get(row.uid)
	if not take is Array or take.size()!=4:return false
	if take[0]!=row.who or take[1]!=row.text or not take[3] is Array:return false
	return typeof(take[2]) in [TYPE_FLOAT,TYPE_INT] and is_finite(take[2]) and take[2]>.0

func _viseme(at:float,voiced:bool)->Vector4:
	if not voiced:return _performance.sample(at)
	if not _lip_loaded:
		_lip_loaded=true
		if FileAccess.file_exists("res://voice/articulation.json"):
			var data=JSON.parse_string(FileAccess.get_file_as_string("res://voice/articulation.json"))
			if data is Dictionary:_lip_sheet=data
	var track=_lip_sheet.get(line.uid)
	if not track is Array or track.size()<8 or track.size()%4!=0:return _performance.sample(at)
	var last:int=track.size()/4-1
	var frame:=at*50.
	if frame<=0. or frame>=last:return Vector4.ZERO
	var offset:=floori(frame)*4
	var value:=Vector4.ZERO
	for i in 4:
		value[i]=lerpf(float(track[offset+i]),float(track[offset+i+4]),frame-floorf(frame))/99.
	return Vector4(value.x,value.y*2.-1.,value.z,value.w)

func begin(data:Dictionary)->void:
	# A chapter jump can reuse the same set without visiting the neutral
	# frame after the previous word. Do not carry a pursed lip to a new cut.
	if is_instance_valid(_last_face):_last_face.articulation=Vector3.ZERO
	_last_face=null
	shot=data
	g.sound.silence()
	g.sound.cut_fx()
	silent=shot.id in ["breathe","cover","scar","pocket","reply","lighter","recognise"]
	g.sound.scene(g.sound.film_scene(shot),silent or shot.id in ["threat","trigger","awake2","clear"])
	prepare(shot.group)
	elapsed=0.
	current=-1
	spoken=false
	line={}
	waiting=false
	next_sound=0
	time=0.
	_schedule()
	if g.sound.has_method("prime_voice"):
		for row in shot.lines:
			if recorded(row):g.sound.prime_voice(row.uid)
	if group=="relay":configure_lift()
	if shot.id=="kit" or group in ["initial","echo","shard","heavy"]:
		# These inserts need an over-the-shoulder grip. If the player had
		# a sidearm out, draw the primary from the sling without changing
		# the player's hand selection or ammunition in the checkpoint.
		var slots:Array=g.run.get("loadout",{}).get("slots",[])
		var held:String=g.run.get("weapon","rifle")
		if slots.size()==4 and held not in [slots[2],slots[3]]:held=slots[2]
		var model:=held if Cast.Motion.Sight.is_long(held) else "rifle"
		if shot.id=="kit":stage.equip_for_shot(model,marks)
		else:stage.issued=model
	sample(0.,true)

func configure_lift()->void:
	var slots:Array=g.run.get("loadout",{}).get("slots",[])
	var held:String=g.run.get("weapon","rifle")
	if slots.size()==4 and held not in [slots[2],slots[3]]:held=slots[2]
	stage.configure(shot.id,held if Cast.Motion.Sight.is_long(held) else "rifle",marks,length)
	# Only the active edit moves with future recordings. Keep route data immutable.
	shot=shot.duplicate(true)
	for i in 3:shot.fx[-3+i][0]=snappedf(length-[1.4,1.06,.44][i],.001)

func _schedule()->void:
	marks.clear()
	fixed=shot.span>0.
	var start:float=shot.lead
	for row in shot.lines:
		var sec:float=row.seconds
		if row.at>=0.:start=row.at
		var rec:Array=g.sound.takes[row.uid] if recorded(row) else []
		# Force a reading window even when voice playback is unavailable.
		if not rec.is_empty():
			sec=maxf(sec,float(rec[2])+(.012 if shot.id=="jam" else .04))
		if not fixed:
			sec=maxf(sec,row.text.length()/8.5)
		if fixed:sec=minf(sec,shot.span-start-.025)
		marks.append(Vector2(start,start+sec))
		start+=sec+.263
	length=shot.span if fixed else start-.263+shot.tail
	length=maxf(length,.12)

func sample(at:float,emit:bool=true)->void:
	elapsed=clampf(at,0.,length)
	var which:=-1
	for i in marks.size():
		if elapsed+.0001>=marks[i].x and elapsed<marks[i].y+.15:which=i
	if which!=current:
		if is_instance_valid(_last_face):_last_face.articulation=Vector3.ZERO
		_last_face=null
		current=which
		line={} if which<0 else shot.lines[which]
		spoken=false
		if which>=0 and not line.get("hold",false) and line.channel=="" and _speakers.has(line.role):
			_performance.set_text(line,marks[which].y-marks[which].x)
		if emit:g.sound.silence()
	time=0. if which<0 else elapsed-marks[which].x
	var actor:=""
	var opening:=0.
	if which>=0:
		var voiced:=recorded(line)
		if voiced and emit and not spoken and time>=-.0001:
			spoken=true
			g.sound.speak(line.uid,[line.who,line.text])
		actor=line.who
		if time>=0. and not line.get("hold",false) and line.channel=="" and _speakers.has(line.role):
			var shape:=_viseme(time,voiced)
			_last_face=_speakers[line.role]
			_last_face.articulation=Vector3(shape.y,shape.z,shape.w)
			opening=shape.x
	var u:=elapsed/length
	stage.frame(shot.id,elapsed,u,actor,clampf(opening,.0,.99))
	while next_sound<shot.fx.size() and elapsed+.0001>=shot.fx[next_sound][0]:
		var fx:Array=shot.fx[next_sound]
		next_sound+=1
		if emit:
			g.sound.play_cue(fx[1],fx[2],fx[3] if fx.size()>3 else 1.)
			if fx[1] in ["emp","finalshot","gasp"]:g.vibe(26)

func update(dt:float)->bool:
	if waiting:return false
	var next_t:=elapsed+dt
	# A deliberate silence needs a click, even when dialogue usually
	# advances on its own. Keep the continuous screening uninterrupted.
	var pause_here:bool=line.get("hold",false) and not g.theatre and not g.capture
	if not fixed and current>=0 and (pause_here or not g.automatic()) and next_t>=marks[current].y-.012:
		next_t=marks[current].y-.012
		waiting=true
	sample(next_t)
	return elapsed>=length-.00001 and not waiting

func advance()->bool:
	if fixed or (shot.id=="kit" and elapsed<shot.lead):
		# Protect rapid physical beats against stray taps. The pause menu
		# offers explicit scene skipping even for the final continuous cut.
		return false
	waiting=false
	if current<0:
		for point in marks:
			if point.x>elapsed:
				sample(point.x)
				return false
	elif current+1<marks.size():
		sample(marks[current+1].x)
		return false
	return true
func again()->void:
	if current<0 or not recorded(line):return
	waiting=false
	spoken=false
	g.sound.silence()
	sample(marks[current].x)
func alert()->Vector2:
	if stage and stage.has_method("threat_point"):return stage.threat_point()
	return g.get_viewport().get_visible_rect().size*.5
