## Only CPU geometry and hit tests are prepared in the background.
## Rendering resources and scene graph changes stay on the main thread.
extends RefCounted
const WalkParts=preload("res://world/passage_build.gd")
const Boarding=preload("res://world/boarding.gd")
const Threshold=preload("res://world/threshold.gd")
const Site=preload("res://world/location.gd")
# Keep scripts referenced until their scene is instantiated. Native first
# visits can parse the next job while the current view fades away.
var _script_worker:Thread
var board:Boarding
var _approach:Thread
var prepared:RefCounted
var _fetched:Resource
var active:=false
var short_cut:=false
var crossing:=false
var _sill:Threshold
var _match:Dictionary={}
var age:=.0
var phase:=0
var tail:=.0
var title:=""
var target:=-1
var _job:Callable
var _worker:Thread
var _progress:=.0
var _decks:Dictionary
var _first:=true

static func survey_for(id:int,tier:int)->Dictionary:
	if id>=14:return load("res://front/field_scene.gd").survey(id,tier)
	return Site.survey(id)

static func commit_for(cache:Dictionary,result:Dictionary)->void:
	if int(result.get("id",-1))>=14:load("res://front/field_scene.gd").commit(cache,result)
	else:Site.commit(cache,result)

func begin(label:String,task:Callable,id:int,shared:Dictionary,script_path:String="")->void:
	assert(not active)
	board=null
	prepared=null
	short_cut=false
	crossing=false
	_match.clear()
	title=label
	_job=task
	target=id
	_decks=shared
	if _decks.get("id",-2)==target:target=-1
	if script_path!="" and not OS.has_feature("web") and not ResourceLoader.has_cached(script_path):
		_script_worker=Thread.new()
		if _script_worker.start(_read_script.bind(script_path))!=OK:_script_worker=null
	active=true
	_first=true
	phase=0;age=.0;tail=.0;_progress=.0

# Loading an individual GDScript this way keeps its preloads on a single
# worker and avoids pending threaded subresource requests on window close.
static func _read_script(path:String)->Resource:
	return ResourceLoader.load(path)

func _request_ready()->bool:
	if not _script_worker:return true
	if _script_worker.is_alive():return false
	_fetched=_script_worker.wait_to_finish()
	_script_worker=null
	return true

func stage_walk(medical:bool,tier:int)->void:
	assert(active and phase==0 and not _approach)
	# Callable stores a weak object reference. Keep the owner alive through
	# join, including if the application is closed during the fade.
	var parts:=WalkParts.new(medical,tier)
	prepared=parts
	# Single-threaded hosts split the work over successive curtain frames.
	if not OS.has_feature("web"):
		_approach=Thread.new()
		if _approach.start(parts.prepare)!=OK:_approach=null

func stage_path(g,id:int,arrival:bool)->void:
	# Geometry in this phase is just packed vertex data. It never
	# accesses a viewport. Upload and install it on the game thread.
	if not OS.has_feature("web"):
		_approach=Thread.new()
		var hot:=id in [6,8,9,10,13,14] and int(g.run.get("hot_from",-1))>=6
		if _approach.start(g.Link.survey.bind(id,int(g.shelf.prefs.quality),hot))!=OK:_approach=null
	if arrival:aboard(g,id)

func aboard(g,id:int)->void:
	board=Boarding.new()
	board.begin(g,id)

func through(p)->void:
	crossing=true
	var leaves:Array=[]
	for door in p._leaves:leaves.append(door.mesh)
	_match={"id":p.link,"phase":p.cycle,"material":p.surface,
		"exit":p.destination(),"shell":p.shell.mesh,
		"leaves":leaves,"clock":p.clock}

func close()->void:
	if board:board.close()
	board=null
	if _approach:
		_approach.wait_to_finish()
		_approach=null
	prepared=null
	if is_instance_valid(_sill):_sill.free()
	_sill=null
	_match.clear()
	crossing=false
	if _script_worker:
		_script_worker.wait_to_finish()
		_script_worker=null
	_fetched=null
	if _worker:
		_worker.wait_to_finish()
		_worker=null
	_job=Callable()
	active=false

func step(dt:float,g)->void:
	age+=dt
	if _first:
		_first=false
		return
	match phase:
		0:
			if board:
				if board.route==13 and _request_ready():board.load_car(g)
				var near:bool=board.approach(g,age,dt)
				_progress=minf(.20,age*.34)
				if not near:return
			elif crossing:
				g.passage.line_up(dt,minf(age/.192,1.))
				_match.phase=g.passage.cycle
				_match.clock=g.passage.clock
			elif g.mode=="passage" and g.passage and g.passage.has_method("destination"):
				g.passage.advance(dt,Vector2.ZERO,Vector2.ZERO,false)
			if (g.mode=="walk" and g.beat.index in [0,1,2,3,4,7,8,9]) or (g.mode=="fight" and g.fight.infiltrating and g.fight.sim.won and g.beat.index not in [10,11]):
				g.fight.entry.update(g.fight.sim,g.fight.acquired,smoothstep(.0,.29,age))
			if not board:_progress=minf(.14,age*.91)
			if age<(.192 if crossing else .14):return
			if target>=0 and not OS.has_feature("web"):
				_worker=Thread.new()
				if _worker.start(survey_for.bind(target,int(g.shelf.prefs.quality)))!=OK:_worker=null
			phase=1
		1:
			if _approach:
				if _approach.is_alive():
					_progress=lerpf(_progress,.69,1.-exp(-dt*3.38))
					return
				prepared=_approach.wait_to_finish()
				_approach=null
			if prepared is WalkParts:
				if not prepared.upload_one():
					_progress=maxf(_progress,lerpf(.19,.82,prepared.fraction()))
					return
			if crossing and g._link_work and g._link_work.is_alive():
				_progress=lerpf(_progress,.77,1.-exp(-dt*2.66))
				return
			if not _request_ready():
				_progress=lerpf(_progress,.46,1.-exp(-dt*2.56))
				return
			if _worker:
				if _worker.is_alive():
					_progress=lerpf(_progress,.72,1.-exp(-dt*2.4))
					return
				var part:Dictionary=_worker.wait_to_finish()
				_worker=null
				if part.has("kit"):commit_for(_decks,part)
			phase=2
			_progress=maxf(.39,_progress)
		2:
			# The closed leaves cover the swap on a continuous crossing.
			phase=3
			_job.call()
			prepared=null
			if board:board.arrived(g)
			if crossing:
				_sill=Threshold.new()
				g.add_child(_sill)
				_sill.setup(g,_match)
				_match.clear()
			_fetched=null
			_job=Callable()
			_progress=maxf(_progress,.55)
		3:
			if is_instance_valid(g.job) and g.job is Node and g.job.has_method("build_step"):
				if not g.job.build_step():
					_progress=lerpf(_progress,.91,1.-exp(-dt*2.45))
					return
				g.on_ready_job()
			phase=4
			_progress=.94
		4:
			# The new camera and shaders have already rendered behind the cover.
			_progress=1.
			phase=5
		5:
			tail+=dt
			if board:
				if not board.leave(g,tail,dt):return
				board.close()
				board=null
			if crossing:
				_sill.present(g,tail)
				if tail<Threshold.DURATION:return
				_sill.free()
				_sill=null
			if tail>=.215:
				active=false
				g._frame_ms=-1
				g.controls.reset()
				g.controls.stop_walk(not g._background)
				g.controls.sync_mouse()
				if g._background and g.mode in ["work","fight","walk","film","logs","passage"]:g.push("pause")

func paint(ui)->void:
	if crossing or board:
		if phase<3 and age>(1.1 if board else .47):
			for j in 3:ui.dot(ui.w-79.+j*10.,ui.h-41.,2.66,Color("e7e6db") if j==int(age*6.)%3 else Color("686b63"))
		return
	var alpha:float=smoothstep(.0,.142,age)*(1.-smoothstep(.018,.21,tail))
	if short_cut:
		# Keep a moving foreground in frame for handoffs between two
		# playable areas, with a small three-light cue on longer loads.
		var r:Rect2=ui.frame
		var span:=r.size.y*.501*alpha
		var ink0:=Color("101311")
		if ui.g.shelf.prefs.reduced:
			ui.draw_rect(r,Color(ink0,alpha))
		else:
			for flank:float in [-1.,1.]:
				var edge:=r.position.y+span if flank<.0 else r.end.y-span
				var at:=edge-span if flank<.0 else edge
				ui.draw_rect(Rect2(r.position.x,at,r.size.x,span),ink0)
				ui.line(r.position.x,edge,r.end.x,edge,Color("343836",alpha*.75),1.4)
		if age>.50 and phase<5:
			ui.txt(title,ui.w*.5,ui.h*.46,20,Color("c7cfbf"),0,ui.w-64.,2)
			var cx:float=ui.w*.5
			for j in 3:ui.dot(cx+float(j-1)*11.,ui.h*.54,2.1,Color("e8e5d9") if j==int(age*6.)%3 else Color("545953"))
		return
	var area:Rect2=ui.frame
	var ink:=Color("101210",alpha)
	var bone:=Color("d3d1c4",alpha)
	var red:=Color("ba5548",alpha)
	var quiet:=Color("92948e",alpha)
	var width:=minf(550.,ui.w-112.)
	var x:float=(ui.w-width)*.5
	var y:float=ui.h*.5
	ui.draw_rect(area,ink)
	for i in 57:
		var xx:float=x+width*i/56.
		var mark:float=15. if i%7==0 else 5.
		ui.line(xx,y+33.,xx,y+33.+mark,Color(quiet,.43*alpha),1.)
	var t:=fposmod(age*.86,1.)
	if ui.g.shelf.prefs.reduced:t=_progress
	var span:=width*_progress
	ui.line(x,y+24.,x+width,y+24.,Color(quiet,.38*alpha),1.1)
	ui.line(x,y+24.,x+span,y+24.,bone,2.3)
	ui.line(x+t*width,y+14.,x+t*width,y+36.,red,3.)
	ui.mono("Z  /  02",x,y-64.,18,quiet)
	ui.txt(title,x,y-15.,34,bone,-1,width-132.,0,true)
	ui.mono("LOADING",x+width,y-14.,17,quiet,1)
	for i in 3:
		var dx:float=x+width-44.+float(i)*18.
		ui.draw_rect(Rect2(dx,y-67.,10.,5.),red if int(age*7.)%3==i else Color(quiet,alpha*.4))
