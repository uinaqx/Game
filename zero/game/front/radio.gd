## Field exchanges run alongside the action. Only cue IDs are persisted.
## Group assignments live here, wording and duration live in the shared script.
extends RefCounted
const Lines=preload("res://story/script18.gd")
const TEXT:="res://front/field_script.json"
static var _groups:Dictionary={}
static var _valid:Dictionary={}
static var _air:Dictionary={}
var dialogue:Dictionary={}
var history:Array[Array]=[]
var queue:Array[Array]=[]
var _log:Array[String]=[]
var _site:=0
var _scene:Dictionary={}
var _sent:Dictionary={}
var _alerts:Array[Array]=[]
var _gap:=.0
var _speaking:=""
var _current_id:=""
var _quiet:=.0
var _next:=.32
var _recent:=""
var _heavy:=false
var _resumed:=false
var _on_phone:=false

static func _read()->void:
	if not _groups.is_empty():return
	_groups=JSON.parse_string(FileAccess.get_file_as_string(TEXT))
	_groups.merge(JSON.parse_string(FileAccess.get_file_as_string("res://front/coast_channels.json")))
	# The aircraft is an independent segment between two field scenes.
	# Only a line actually played during it is allowed in the transcript.
	var feed:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/coast_lines.json"))
	for id in feed:
		if id.begins_with("eye_"):_air[id]=true
	for site in _groups:
		for group in _groups[site].values():
			for id in group:_valid[id]=true

static func valid_id(id:String)->bool:
	_read()
	return _valid.has(id) or _air.has(id)

func _remember(id:String)->void:
	if id in _log:return
	_log.append(id)
	history.append([Lines.who(id),Lines.text(id)])

func restore(ids:Array)->void:
	for id in ids:
		if id is String and valid_id(id):_remember(id)

func arrive(g,sim,carry:Array[String]=[])->void:
	_read()
	_site=sim.index
	_scene=_groups[str(_site)]
	restore(g.run.get("radio_log",[]))
	for key in _scene:
		dialogue[key]=[]
		for id in _scene[key]:dialogue[key].append([Lines.who(id),Lines.text(id)])
	if _site==20 and sim.task==0 and sim.get("battle") and sim.battle.pair==1:
		_resumed=true
		_sent.opening=true
		_sent.help=true
		_append("exposed" if sim.battle.alarm else "resume")
		return
	_resumed=sim.task>0
	# Old checkpoints have no transcript. Do not retroactively unlock
	# the optional bridge, late-arrival or rescue cues.
	if _resumed:
		for k in (["opening","first"] if sim.task==1 else ["opening","first","second"]):
			if _site==22 and k=="first":
				# A pre-emptive strike can change this entire exchange.
				# Never invent the other route in a checkpoint transcript.
				_sent[k]=true
				continue
			for id in _scene[k]:_remember(id)
			_sent[k]=true
		_append("rest%d"%sim.task)
		if sim.task==2 and sim.complete:_append("leave")
	else:
		for id in carry:
			if id in _log:queue.append(_row(id,"handoff"))
		if _site==19 and g.run.get("rescue",{}).has("observer") and not g.convoy:_append("glass")
		if g.convoy:_append("bridge")
		_append("opening")

# Continue unfinished evidence and goodbye lines in the next playable
# space. An expired hint must not follow a player crossing the threshold.
func handoff(g,limit:int=8)->Array[String]:
	var tail:Array[String]=[]
	if limit<=0:return tail
	if _speaking in ["second","leave"] and g.line_left>g.line_span*.35:
		tail.append(_current_id)
	for row in queue:
		if row[2] in ["second","leave"]:tail.append(row[3])
	if tail.size()<=limit:return tail
	# The instruction to carry the card explains the separation. When the
	# lift opens early, prioritize that complete exchange over a final joke.
	if _site==19 and "f19_second_02" in tail:
		var end:=tail.find("f19_second_04")+1
		if end>0:return tail.slice(maxi(0,end-limit),end)
	return tail.slice(-limit)

# A fast exit still lets the player read the rest of an unlocked exchange.
# The live pharmacy call is different: its key sentence opens the gate.
func archive_ids()->Array[String]:
	var ids:=_log.duplicate()
	for row in queue:
		if row[2]=="help" or (_on_phone and row[2]=="first"):continue
		if row[3] not in ids:ids.append(row[3])
	return ids

func transcript()->Array:
	var cut:Array=history.duplicate()
	for row in queue:
		if row[2]=="help" or (_on_phone and row[2]=="first"):continue
		if row[3] not in _log:cut.append([row[0],row[1]])
	return cut

func _row(id:String,key:String)->Array:
	return [Lines.who(id),Lines.text(id),key,id]

func _append(key:String)->void:
	if _sent.has(key) or not _scene.has(key):return
	_sent[key]=true
	for id in _scene[key]:queue.append(_row(id,key))

func _urgent(key:String)->void:
	if _sent.has(key) or not _scene.has(key):return
	_sent[key]=true
	_alerts.push_front(_row(_scene[key][0],key))
	_gap=.0

func _phone(g,sim,skip:bool)->void:
	if _site!=16:return
	if skip:
		if not _on_phone:return
		_on_phone=false
		if _speaking=="first":
			g.line_left=.0
			_next=.0
		for id in _scene.first:_remember(id)
		queue=queue.filter(func(r):return r[2]!="first")
		sim.confirm_pharmacy()
		return
	if _sent.has("first"):return
	# Do not make the player wait through a conversation about the shop
	# while they are already speaking to the pharmacist. Preserve it in the log.
	for row in queue:
		if row[2]!="help":_remember(row[3])
	queue.clear()
	_alerts=_alerts.filter(func(r):return r[2]=="aid")
	_on_phone=true
	_append("first")

func trigger(g,sim,key:String)->void:
	# The approach brief remains available as text to a player who took
	# the shot early. Never read an expired direction over a second post.
	if _site==20 and key in ["alarm","double","relay","first"]:
		for r in queue:
			if r[2]=="opening":_remember(r[3])
	match key:
		"rotor","tagged","repel","grazed":
			if key!="rotor":_alerts=_alerts.filter(func(r):return r[2]!="rotor")
			if key in ["repel","grazed"]:
				_alerts=_alerts.filter(func(r):return r[2]!="tagged")
			_urgent(key)
		"man","hauling","rescued","later","search","observer","east","stop":
			if key in ["rescued","later","hauling"]:
				queue=queue.filter(func(r):return r[2]!="man")
			if key=="east":
				_urgent(key)
				return
			_append(key)
		"lock","alarm","under","tank","rush","relay":
			if key in ["alarm","relay"]:
				queue=queue.filter(func(r):return r[2] not in ["help","stop"] and r[3]!="f20_opening_04")
			if key=="alarm":
				_alerts=_alerts.filter(func(r):return r[2] not in ["lock","relay"])
				_gap=.0
			if not _sent.has(key) and _scene.has(key):
				_sent[key]=true
				for id in _scene[key]:_alerts.append(_row(id,key))
		"safe","late","double","broken","clear_lane","rear":
			if key=="double":
				queue=queue.filter(func(r):return r[2]!="help" and r[3]!="f20_opening_04")
			if _site==22 and key=="broken":
				queue=queue.filter(func(r):return r[2] not in ["clear_lane","rear","first","remaining"])
			_append(key)
		"pharmacy","pharmacy_skip":_phone(g,sim,key=="pharmacy_skip")
		"prep1","prep2","A012","A013","A014","escort":
			if key=="prep1":
				queue=queue.filter(func(r):return r[2]!="help")
				_alerts=_alerts.filter(func(r):return r[2]!="A012")
			if key=="A014":_alerts=_alerts.filter(func(r):return r[2]!="A013")
			_urgent(key)
		"first","second":
			# Discard stale directives but never shorten an on-screen sentence.
			var prep:="prep1" if key=="first" else "prep2"
			_alerts=_alerts.filter(func(r):return r[2] not in ["order",prep,"A012","A013"])
			queue=queue.filter(func(r):return r[2]!="help")
			if _site==22 and key=="first" and sim.get("battle"):
				if sim.battle.clear_armor():_append("unarmed")
				elif sim.battle.tanks[0].down:_append("remaining")
				else:_append(key)
			elif _site==20 and key=="first":
				queue=queue.filter(func(r):return r[2] not in ["stop","resume"] and r[3]!="f20_opening_04")
				_append(key)
			else:_append(key)
			if _site==19 and key=="first" and not g.convoy and g.run.get("rescue",{}).has("observer"):
				_append("promise")
		"clear":_append("leave")
		"heavy_down":
			_heavy=true
			_alerts=_alerts.filter(func(r):return r[2]!="heavy")
			_append(key)

func chatter(_speaker:String,id:String)->void:
	if not valid_id(id) or not id.begins_with("fXX_"):return
	if _recent==id and _quiet>.0:return
	_recent=id
	_quiet=3.4
	# Translations are free to change every word in the plea. The tag,
	# not a substring of the subtitle, identifies the rescue condition.
	var tag:="aid" if id in _groups.XX.aid else "order"
	if tag=="aid":
		_alerts=_alerts.filter(func(r):return r[2] not in ["order","aid"])
		_alerts.push_front(_row(id,tag))
	else:
		_alerts=_alerts.filter(func(r):return r[2]!="order")
		_alerts.append(_row(id,tag))

func _current_alert(sim,row:Array)->bool:
	match row[2]:
		"lock":return sim.get("battle")!=null and sim.battle.ready and not sim.partner.local
		"under":return sim.get("battle")!=null and sim.battle.blocked(sim)
		"rush":return sim.task==1
		"east":return not sim.complete
		"tank":return sim.get("battle") and sim.battle.marked>=0
		"relay":return sim.get("battle")!=null and sim.battle.pair==1 and not sim.battle.alarm and sim.battle.assigned<0
		"aid":return sim.rescue_time>.0 if row[3]=="fXX_aid_01" else sim.ally.down
		"escort":return sim.sortie!=null and sim.sortie.clock<=6.
		"heavy":return sim.boss>=0 and sim._live(sim.boss)
	return true

func tick(g,sim,dt:float)->void:
	_next-=dt
	_quiet=maxf(.0,_quiet-dt)
	_gap=maxf(.0,_gap-dt)
	if _site==20 and sim.get("battle")!=null and not _sent.has("help") and sim.battle.pair==0 and not sim.battle.alarm and not sim.partner.local and sim.battle.assigned<0 and sim.elapsed>10. and queue.is_empty():_append("help")
	if _site==20 and not _resumed and sim.get("battle") and sim.battle.pair==1 and not sim.battle.alarm and sim.player.pos.z> -24. and sim.player.pos.z< -5.:
		_append("stop")
	if _site==19 and not _heavy and sim.boss>=0 and sim._live(sim.boss):
		_heavy=true
		_urgent("heavy")
	if _site!=20 and not _resumed and not sim.called and sim.task==0 and not _sent.has("prep1") and queue.is_empty() and sim.elapsed>14. and sim.player.pos.distance_to(sim.point())>6.:
		_append("help")
	if sim.task==2 and sim.complete and queue.is_empty():_append("leave")
	if _next>.0 or g.line_left>.0:return
	if _on_phone and _current_id=="f16_first_05":
		_on_phone=false
		sim.confirm_pharmacy()
	while not _alerts.is_empty() and not _current_alert(sim,_alerts[0]):_alerts.pop_front()
	var row:Array
	if not _alerts.is_empty() and (_alerts[0][2]=="aid" or (not _on_phone and (_gap<=.0 or queue.is_empty()))):
		row=_alerts.pop_front()
		_gap=4.5
	else:
		while not queue.is_empty():
			var item:Array=queue.pop_front()
			if _site==20 and sim.get("battle"):
				if item[2]=="help" and (sim.partner.local or sim.battle.assigned>=0 or sim.battle.pair>0 or sim.battle.alarm):continue
				if item[2]=="stop" and (sim.battle.alarm or sim.player.pos.z< -30.):continue
				if item[3]=="f20_opening_04" and (sim.battle.pair>0 or sim.battle.alarm):continue
			if _site==21 and item[2]=="man" and sim.get("battle") and (sim.battle.aid.rear or sim.battle.aid.saved or sim.battle.aid.requested):continue
			if _site==22 and sim.get("battle"):
				if item[2]=="observer" and item[3].ends_with("01") and sim.battle.clear_armor():
					# The replies are only meaningful if Lu actually got on air.
					queue=queue.filter(func(r):return r[2]!="observer")
					continue
				if item[2] in ["remaining","first","clear_lane","rear"] and sim.battle.clear_armor():continue
			row=item
			break
		if row.is_empty():return
	_current_id=row[3]
	var span:=Lines.duration(_current_id)
	if g.shelf.prefs.large:span*=1.13
	if row[0] in ["严峥","药师","机组","舰桥","七号车","十二号车","郑班长","小陆","医护员"]:g._cue("radio",.25,.98)
	_speaking=row[2]
	g._say_while_moving(row[0]+"　"+row[1],span)
	if g.has_method("_speak_field"):g._speak_field(_current_id)
	_remember(_current_id)
	_next=span+.053

# The player can turn back or skip part of a spread. Keep only lines they
# actually saw in the transcript and leave unread dialogue on the radio.
func skip_read(ids:Array[String])->void:
	if ids.is_empty():return
	for row in queue:
		if row[2]=="opening" and row[3] in ids:_remember(row[3])
	queue=queue.filter(func(row):return row[2]!="opening" or row[3] not in ids)
