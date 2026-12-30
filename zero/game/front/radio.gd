## Conversations run in parallel with the player. Queue each reply once.
## A threat or short command may interrupt at a sentence boundary. The
## transcript is retained for the field channel in the pause menu.
extends RefCounted
const TEXT:="res://front/field_script.json"
var dialogue:Dictionary={}
var history:Array[Array]=[]
var queue:Array[Array]=[]
var _site:=0
var _sent:Dictionary={}
var _alerts:Array[Array]=[]
var _gap:=.0
var _speaking:=""
var _quiet:=.0
var _next:=.32
var _recent:=""
var _heavy:=false
var _resumed:=false

func arrive(_g,sim)->void:
	_site=sim.index
	dialogue=JSON.parse_string(FileAccess.get_file_as_string(TEXT))[str(_site)]
	_resumed=sim.task>0
	# Previously unlocked conversations can be re-read after a reload.
	if _resumed:
		for k in (["opening","first"] if sim.task==1 else ["opening","first","second"]):
			for line:Array in dialogue[k]:history.append(line)
			_sent[k]=true
		_append("rest%d"%sim.task)
		if sim.task==2 and sim.complete:_append("leave")
	else:_append("opening")

func bridge(who:String,what:String)->void:
	queue.push_front([who,what,"bridge"])

# Only the exchanges already unlocked by play are available. Reading
# ahead during a firefight doesn't consume a line or alter its timer.
func transcript()->Array:
	var cut:Array=history.duplicate()
	for item:Array in queue:
		if item[2]!="help":cut.append([item[0],item[1]])
	return cut

func _append(key:String)->void:
	if _sent.has(key) or not dialogue.has(key):return
	_sent[key]=true
	for row:Array in dialogue[key]:
		queue.append([row[0],row[1],key])

func trigger(_g,_sim,key:String)->void:
	if key in ["first","second"]:
		# An earlier request to hold the other end has expired.
		_alerts=_alerts.filter(func(item):return item[2]!="order")
		if _speaking=="order" and _g.line_left>.0:
			_g.line_left=minf(.2,_g.line_left)
			_next=_g.line_left
		# If a task is already done, stop hints about how to find it.
		queue=queue.filter(func(item):return item[2]!="help")
		_append(key)
	elif key=="clear":_append("leave")
	elif key=="escort" and not _sent.has(key):
		_sent[key]=true
		_alerts.push_front(dialogue.escort[0]+[key])
		_gap=.0
	elif key=="heavy_down":
		# A line about incoming fire must not outlive the shooter.
		_heavy=true
		_alerts=_alerts.filter(func(item):return item[2]!="heavy")
		_append(key)

func chatter(who:String,line:String)->void:
	if _recent==line and _quiet>.0:return
	_recent=line;_quiet=3.4
	var tag:="aid" if line.contains("拉我一把") or line.contains("中弹了") else "order"
	if tag=="aid":_alerts=_alerts.filter(func(item):return item[2]!="order")
	if not _alerts.is_empty() and _alerts.back()[2]==tag:_alerts.pop_back()
	_alerts.append([who,line,tag])
	if _alerts.size()>2:_alerts.pop_front()

func tick(g,sim,dt:float)->void:
	_next-=dt
	_quiet=maxf(.0,_quiet-dt)
	_gap=maxf(.0,_gap-dt)
	if _site==19 and not _heavy and sim.boss>=0 and sim._live(sim.boss):
		_heavy=true
		var line:Array=dialogue.heavy[0]
		_alerts.push_front([line[0],line[1],"heavy"])
	if not _resumed and not sim.called and sim.task==0 and queue.is_empty() and sim.elapsed>14. and sim.player.pos.distance_to(sim.point())>6.:
		_append("help")
	# Last exchanges can begin on the way to extraction, not on a menu.
	if sim.task==2 and sim.complete and queue.is_empty():_append("leave")
	# Never call for help after the rescue or report a distant shooter
	# whose sight line the player has already cleared.
	if not _alerts.is_empty() and _alerts[0][2]=="aid":
		if not (sim.ally.down if _alerts[0][0]=="邵宁" else sim.rescue_time>.0):_alerts.pop_front()
	if not _alerts.is_empty() and _alerts[0][2]=="escort" and sim.sortie and sim.sortie.clock>6.:
		_alerts.pop_front()
	if _next>.0 or g.line_left>.0:return
	if _alerts.is_empty() and queue.is_empty():return
	var row:Array
	if not _alerts.is_empty() and (_gap<=.0 or queue.is_empty() or _alerts[0][2]=="aid"):
		row=_alerts.pop_front()
		_gap=4.5
	elif not queue.is_empty():row=queue.pop_front()
	else:return
	var span:=clampf(.84+String(row[1]).length()*.149,1.82,4.62)
	if row[2]=="order":span*=.87
	if g.shelf.prefs.large:span*=1.13
	if row[0] in ["严峥","药师","机组"]:g._cue("radio",.25,.98)
	_speaking=row[2]
	g._say_while_moving(row[0]+"　"+row[1],span)
	history.append([row[0],row[1]])
	if history.size()>64:history.pop_front()
	_next=span+.053
