## Only CPU geometry and hit tests are prepared in the background.
## Rendering resources and scene graph changes stay on the main thread.
extends RefCounted
const WalkParts=preload("res://world/passage_build.gd")
const Boarding=preload("res://world/boarding.gd")
const Threshold=preload("res://world/threshold.gd")
const Site=preload("res://world/location.gd")
# Resolve scripts under the initial loader. A manual Thread.join must
# never be waiting on a resource load that itself waits for the main loop.
const SHOTS:=[
	preload("res://shots/field.gd"),preload("res://shots/relay.gd"),
	preload("res://shots/vault.gd"),preload("res://shots/insert.gd"),
	preload("res://jobs/bells.gd"),preload("res://jobs/mirrors.gd"),preload("res://jobs/pigeon.gd")
]
var warmup:=preload("res://story/warmup.gd").new()
var board:Boarding
var _approach:Thread
var prepared:RefCounted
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
var _world_frame:=-1

# A route pairs an arrival with its actual destination. The chart covers
# diegetic cutaways too, so an intercut or a skipped scene never discards
# the pending build. Only one such pair can be resident.
const Foyer=preload("res://story/foyer.gd")
const AHEAD:={
	"failure":"f00", "f00":"f01","holdfire":"f01","corner_a":"f01",
	"f01":"inspection","fidget":"inspection","habit":"inspection","dinner":"inspection","farewell":"inspection",
	"inspection":"f14","f14":"f20","f20":"f15","lift_down":"f15","f15":"f16","f16":"f02","f02":"f03",
	"f03":"roofs","service_stair":"roofs","roofs":"f17","f17":"f04","f04":"f05",
	"subject":"skiff","explain":"skiff","doubt":"skiff","interfere":"skiff","relief":"skiff","orders":"skiff","kit":"skiff","infirmary":"skiff",
	"skiff":"f06","f06":"f07","splinter":"f07","reload":"f07","grip":"f07","calm":"f07",
	"f07":"gondola","gondola":"f08","f08":"f09","bells":"f09","f09":"f18","mirrors":"f18",
	"f18":"f21","f21":"overwatch","overwatch":"f22","f22":"f19","lift_up":"f19","f19":"f10","f10":"f11","down":"f11","wire":"f11","call":"f11"
}
var forecast_room:Foyer
var _needed:=false
var _road:=false
var _view:Dictionary={}
var _flow:=false
var _last_route:=""

func reset_forecast()->void:
	if forecast_room:forecast_room.close()
	forecast_room=null
	_last_route=""
	_needed=false

func _plan(g,dest:String,way:int)->void:
	var job:String=dest if dest in Foyer.JOBS else ""
	var site:int=-1 if job!="" else int(g.cuts[g.lookup[dest]].index)
	if forecast_room and forecast_room.matches(g,site,way,job):return
	reset_forecast()
	forecast_room=Foyer.new()
	forecast_room.plan(g,site,way,job)
	_last_route=dest

func _step_ahead(g)->void:
	if not forecast_room or forecast_room.ready():return
	# Bound the number of submissions per display update. Desktop workers
	# never upload a resource or parent a node. On Web each upload, actor
	# and job piece uses this same scheduler without touching a thread.
	var deadline:=Time.get_ticks_usec()+(4300 if active or g.mode=="comic_read" else 1600)
	for count in 4:
		forecast_room.step(g)
		if Time.get_ticks_usec()>=deadline or forecast_room.ready():break
		if forecast_room.room.submitted or forecast_room.path.submitted and not forecast_room.path.ready:break

func forecast(g)->void:
	# Web has no geometry worker. Never run a later map's CPU survey on
	# the first controllable frames of the current one.
	if OS.has_feature("web"):return
	if g.mode=="passage" and g.get("_boarder")!=null:return
	if not g.animated() or g.theatre or (g.training and not g.screening and not g.convoy) or g.mode not in ["fight","walk","locker","film","work","passage"]:return
	var dest:String=""
	var way:=-1
	if g.mode=="passage":
		if g.passage is Foyer.Link:
			dest=g.beat.id
			way=g.passage.link
		else:
			dest="skiff" if g.passage.medical else "roofs"
	else:
		if not g._insert.is_empty():return
		dest=AHEAD.get(g.beat.get("id",""),"")
		if g.rescue_story:
			if g.beat.id in ["f20","lift_down"]:dest="f21"
			elif g.beat.id in ["f22","lift_up"]:return
		if g.convoy and g.beat.kind=="operation":
			var next:int=g.Coast.after(g.beat.index)
			dest="f%d"%next if next>=0 else ""
		if dest.is_empty():return
		if dest=="roofs":way=Foyer.STAIRS
		elif dest=="skiff":way=Foyer.PIER
		elif not g.convoy:way=g.Store.LINKS.get(dest,-1)
	if g.screening and g.lookup[dest]>g.replay_until:return
	if g.mode=="passage" and (not forecast_room or not forecast_room._walk_used):
		# A restored live road already has its geometry, including any
		# side switch. Do not build a second copy when preparing its exit.
		way=-1
	if not forecast_room or not forecast_room._walk_used or dest!=_last_route:
		_plan(g,dest,way)
	elif not forecast_room.matches(g,forecast_room.site,forecast_room.route,forecast_room.job):
		_plan(g,dest,-1)
	_step_ahead(g)

func request_pair(g,dest:String,id:int)->void:
	_plan(g,dest,id)
	_needed=true
	_road=true
	_capture(g)
	if forecast_room.united or not forecast_room.ready():
		# A single loading cover precedes the full scene. No second dissolve,
		# camera reset or shader compilation on the shared landing.
		_flow=false
		short_cut=false
		if forecast_room.united:_view.clear()

func _capture(g)->void:
	_view.clear()
	if g.mode=="passage" and is_instance_valid(g.passage):
		var road=g.passage
		_view={"pitch":road.pitch,"shoulder":road.arms.shoulder,"walk":road.cycle,"yaw":wrapf(road.yaw-(PI if road is Foyer.Link and road.link==4 else .0),-PI,PI)}
	elif g.mode in ["fight","walk"] and is_instance_valid(g.fight):
		var stage=g.fight
		_view={"pitch":stage.pitch,"shoulder":stage.shoulder,"walk":stage.sim.player.walk,"yaw":stage.yaw}
	_flow=not g.shelf.prefs.reduced and not _view.is_empty() and not g.duo.active and _needed and not board and not crossing

# A cut can end on the exact same physical floor (the incoming call).
# Borrow it only for a fresh entry, never a reload or a caller in practice.
func handoff_after_cut(g,id:int)->void:
	if not forecast_room or not forecast_room.ready() or forecast_room.site!=id:return
	if not forecast_room.matches(g,id,-1,""):return
	_view.clear()
	_needed=true

func match_target(g,site:int,path:String)->void:
	if not forecast_room:return
	if not forecast_room.matches(g,forecast_room.site,forecast_room.route,forecast_room.job):return
	if site>=0 and site==forecast_room.site and site!=12:
		_needed=true
		target=-1
	elif forecast_room.job!="" and path==g.JOBS[forecast_room.job] and (g.mode=="passage" or g.mode=="fight" and forecast_room.job=="overwatch"):
		_needed=true
	else:return
	_capture(g)

func early_walk(g,med:bool)->bool:
	if not forecast_room or forecast_room._walk_used:return false
	var id:=Foyer.PIER if med else Foyer.STAIRS
	if forecast_room.route!=id or not forecast_room.matches(g,-1,id,"skiff" if med else "roofs"):return false
	_needed=true
	_road=true
	_capture(g)
	return true

func walk_in(g,id:int):
	if not _needed or not _road or not forecast_room or id!=forecast_room.route or not forecast_room.ready():return null
	return forecast_room.take_walk(g)

func pose_walk(road)->void:
	if _view.is_empty() or not _needed:return
	road.pitch=_view.pitch
	road.yaw=_view.yaw
	road.facing=road.yaw
	road.cycle=_view.walk
	road.arms.shoulder=_view.shoulder
	road.arms.mount=_view.shoulder
	road.advance(.0,Vector2.ZERO,Vector2.ZERO,false)

func collect(g,id:int):
	if not forecast_room or not forecast_room.ready() or id!=forecast_room.site or not _needed:return null
	if g.run.cleared or not g.run.get("patrol",{}).is_empty() or g.run.get("reader",-1)>=0:
		reset_forecast()
		return null
	var stage=forecast_room.take_floor(g)
	if not _view.is_empty():
		stage.yaw=_view.yaw
		stage.pitch=_view.pitch
		stage.shoulder=_view.shoulder
		stage.sim.player.mount=stage.shoulder
		stage.sim.player.yaw=stage.yaw
		stage.sim.player.walk=_view.walk
		stage._camera(.0,true)
	reset_forecast()
	return stage

func collect_job(g,id:String):
	if not forecast_room or not forecast_room.ready() or forecast_room.job!=id or not _needed:return null
	var activity=forecast_room.take_job(g)
	if id=="gondola":activity.first_contact=g.run.get("hot_from",-1)<0
	reset_forecast()
	return activity

static func survey_for(id:int,tier:int)->Dictionary:
	if id>=14:return Foyer.Field.survey(id,tier)
	return Site.survey(id)

static func commit_for(cache:Dictionary,result:Dictionary)->void:
	if int(result.get("id",-1))>=14:Foyer.Field.commit(cache,result)
	else:Site.commit(cache,result)

func begin(label:String,task:Callable,id:int,shared:Dictionary,_script_path:String="")->void:
	assert(not active)
	_needed=false
	_road=false
	_flow=false
	_view.clear()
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
	active=true
	_first=true
	phase=0;age=.0;tail=.0;_progress=.0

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

func aboard(g,id:int)->void:
	board=Boarding.new()
	board.begin(g,id)

func through(p)->void:
	crossing=true
	var leaves:Array=[]
	for door in p._leaves:leaves.append(door.mesh)
	_match={"id":p.link,"phase":p.cycle,"material":p.surface,
		"exit":p.destination(),"shell":p.shell.mesh,
		"leaves":leaves,"clock":p.clock,"side":p.arms.shoulder}

func close()->void:
	warmup.close()
	reset_forecast()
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
	var primed:bool=g.sound.prime_fx()
	if _needed and (phase>=1 or board):_step_ahead(g)
	match phase:
		0:
			if board:
				if board.route==13:
					if _needed:board.ready=forecast_room.ready()
					else:board.load_car(g)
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
			if age<(.192 if crossing else .092 if _flow else .14):return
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
			if _needed and not forecast_room.ready():
				if g.mode in ["walk","fight"] and is_instance_valid(g.fight):
					g.fight.scene.tick(dt)
				_progress=lerpf(_progress,.77,1.-exp(-dt*2.66))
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
			_job=Callable()
			_progress=maxf(_progress,.55)
		3:
			if g._drill_build and not g._drill_step():
				_progress=lerpf(_progress,.89,1.-exp(-dt*3.))
				return
			if is_instance_valid(g.job) and g.job is Node and g.job.has_method("build_step"):
				if not g.job.build_step():
					_progress=lerpf(_progress,.91,1.-exp(-dt*2.45))
					return
				g.on_ready_job()
			phase=4
			_world_frame=Engine.get_frames_drawn()
			_progress=.94
		4:
			if DisplayServer.get_name()!="headless" and RenderingServer.is_render_loop_enabled() and Engine.get_frames_drawn()<=_world_frame:return
			if not warmup.step(g) or not primed:
				_progress=lerpf(.94,.99,warmup.progress())
				return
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
			if tail>=(.035 if _flow else .215):
				active=false
				_needed=false
				_view.clear()
				g._frame_ms=-1
				g.controls.reset()
				g.controls.stop_walk(not g._background)
				g.controls.sync_mouse()
				if g._background and g.mode in ["work","fight","walk","film","logs","passage"]:g.push("pause")

func paint(ui)->void:
	if crossing or board or _flow:
		if phase<5 and age>.32:
			ui.line(ui.w-188.,ui.h-41.,ui.w-98.,ui.h-41.,Color("39413f"),3.)
			ui.line(ui.w-188.,ui.h-41.,ui.w-188.+90.*_progress,ui.h-41.,Color("e7e6db"),2.)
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
		if age>.14 and phase<5:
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
