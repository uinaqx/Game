extends Node3D
## 零点二秒 · director of the playable cut. The route is data, not nested scenes.
## Only campaign can ever write a checkpoint. Training / screening are new runs.
const Coast=preload("res://front/routes.gd")
const Radio=preload("res://front/radio.gd")
var field_radio=Radio.new()
var duo:=preload("res://front/split.gd").new()
const Passage=preload("res://world/passage.gd")
const Transfer=preload("res://story/transfer.gd")
const INTERACT:=["推开侧门","走上步桥","穿过水闸","登上检修梯","去值勤室","按住队长","查看左手","启动吊台","接入门锁","接通电源","检查通讯器","扫描门禁"]
const Link=preload("res://world/link_walk.gd")
var passage
var _link_next:=-1
var _link_work:Thread
var _link_age:=.0
var transfer:=Transfer.new()
var first_tip:=""
var _needs_start:=false
var _interact_cd:=0.
var _wait_job:=false
var _job_closing:=false
var _load_override:=false
const Store=preload("res://story/storage.gd")
const Film=preload("res://story/film.gd")
const Evidence=preload("res://story/archive.gd")
const InputRig=preload("res://ui/input.gd")
const Mixer=preload("res://sound/mix.gd")
# Compile common combat scripts with the shell. They refer to the expensive
# mesh and texture catalogues by path until their first stage exists.
const Stage=preload("res://combat/stage.gd")
const Sim=preload("res://combat/engagement.gd")
const Display=preload("res://ui/screen.gd")
const PrintFX=preload("res://ui/carbon.gdshader")
const JOBS={
	"roofs":"res://crossing/roofs.gd",
	"skiff":"res://crossing/skiff.gd",
	"gondola":"res://crossing/gondola.gd",
	"bells":"res://jobs/bells.gd",
	"mirrors":"res://jobs/mirrors.gd",
	"pigeon":"res://jobs/pigeon.gd"
}
const JOB_ORDER=["roofs","skiff","gondola","bells","mirrors","pigeon"]
const ICONS={"roofs":"roof","skiff":"boat","gondola":"crane","bells":"signal","mirrors":"mirror","pigeon":"pigeon"}
const CLUE_IDS=["habit","holdfire","reload","corner_b","wire","iris","pocket"]
const PORTALS=[["failure","港北检查站"],["inspection","潜行 · 查验场"],["f14","货运机场"],["f15","潮汐大桥"],["f16","旧城早市"],["f02","干船坞"],["service_stair","北楼楼梯"],["roofs","屋顶追击"],["f17","北楼车辆段"],["pin","守备队长"],["awake","移动指挥舱"],["infirmary","医务室"],["skiff","水路突入"],["splinter","左手"],["gondola","泵房"],["bells","气密门"],["mirrors","光路门锁"],["f18","海堤温室"],["f19","海岬雷达站"],["down","内环走廊"],["approach","最后一道门"],["recognise","防卫脉冲"],["cache","实验室记录"],["awake2","再一次"]]
const DIFF=["剧情","标准","强攻"]
const TIERS=["省电","平衡","精细","最高"]
const FRAME_LIMITS=[30,45,60]
var desktop:=OS.has_feature("zero_desktop")
var _background:=false
var _resume_sound:=false
const HUDLESS=["awake","awake2","strike","trigger","clear","lighter","take","needle","breathe","cover","scar","pocket","reply"]
const PIGEON={"kind":"job","id":"pigeon","title":"飞鸽传信","place":"独立小游戏","goal":"只在这里飞一趟。送白豆穿过城门，落在收件窗口。","controls":"先调整高度，再振翅穿过风圈。靠近窗口时按投递。"}
const RANGE={"kind":"fight","id":"range","title":"射击训练","place":"射击训练","index":12,"task":"六把枪自由切换，左后方有两块远靶","hint":"静止举枪时第一发最稳。","exit":false}
var controls=InputRig.new()
var shelf=Store.new()
var sound=Mixer.new()
var film=Film.new()
var archive=Evidence.new()
var cam:Camera3D
var hud
var comic:ColorRect
var book:Dictionary
var cuts:Array
var lookup:Dictionary={}
var run:Dictionary
var beat:Dictionary={}
var mode:=""
var job
var job_id:=""
var fight
var overlay:Array=[]
var training:=false
var squad_last:=14
var _from_squad:=false
var convoy:=false
var _trip_time:=.0
var _trip_kills:=0
var _trip_lifts:=0
var screening:=false
var theatre:=false
var theatre_auto:=true
var replay_until:=-1
var page:=0
var tab:=0
var prev_page:=0
var prev_tab:=0
var range_home:=false
var info_page:=0
var restore_slot:Dictionary={}
var message:=""
var clock:=0.
var age:=0.
var message_time:=0.
var coach:=false
var helped:=false
var demo_cd:=.0
var post_time:=.0
var _insert:Dictionary={}
var _tape_time:=.0
var _chief_seen:=false
var field_line:=""
var line_span:=.0
var line_left:=.0
var _aside_played:=false
var job_clock:=0.
var saved_at:=-10.
var guide_timer:=0.
var last_stage:=0
var last_checkpoint:=0
var rec_page:=0
var rec_time:=0.
var rec_row:=-1
var rec_total:=0.
var credit_time:=0.
var new_best:=false
var summary:={}
var confirm_for:=""
var _ready_game:=false
var _env:Environment
var _frame_ms:=-1
var _vibration_cd:=0.
var _pilot
var capture:=false
var skip_view:=false
var muted:=false
func _ready()->void:
	book=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	cuts=book.cuts
	for i in cuts.size():lookup[cuts[i].id]=i
	shelf.open(cuts)
	run=Store.start(23)
	cam=Camera3D.new()
	add_child(cam)
	cam.current=true
	_env=Environment.new()
	_env.background_mode=Environment.BG_COLOR
	_env.background_color=Color("111d27")
	_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color=Color("c1d3de")
	_env.ambient_light_energy=.52
	var sky:=WorldEnvironment.new()
	sky.environment=_env
	add_child(sky)
	add_child(sound)
	var layer:=CanvasLayer.new()
	add_child(layer)
	comic=ColorRect.new()
	comic.name="Newsprint"
	comic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	comic.visible=false
	layer.add_child(comic)
	comic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud=Display.new()
	hud.g=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.g=self
	Input.joy_connection_changed.connect(_pad_change)
	controls.touch=DisplayServer.is_touchscreen_available() or (shelf.host!=null and bool(shelf.host.touch))
	film.g=self
	archive.g=self
	get_viewport().size_changed.connect(_resize)
	apply()
	menu()
	_ready_game=true
	if shelf.host:_first_frame()
	elif desktop and not capture and not shelf.testing and "--resolution" not in OS.get_cmdline_args() and "--windowed" not in OS.get_cmdline_args():
		_window_mode.call_deferred()

func _window_mode()->void:
	if DisplayServer.get_name()=="headless":return
	var win:=get_window()
	var wanted:=Window.MODE_FULLSCREEN if shelf.prefs.get("fullscreen",false) else Window.MODE_WINDOWED
	if win.mode!=wanted:win.mode=wanted

func _exit_tree()->void:
	_finish_link_work(false)
	controls.stop_walk()
	transfer.close()

func _first_frame()->void:
	await RenderingServer.frame_post_draw
	if is_inside_tree() and shelf.host:shelf.host.ready()

func _frame_budget()->void:
	if not desktop or capture:return
	var cap:int=FRAME_LIMITS[shelf.prefs.frame_limit]
	if mode in ["menu","pause","settings","guide","journal","library","channel","confirm","squad"]:
		cap=mini(cap,30)
	# Windows uses a sleeping wait instead of spinning up to the deadline.
	OS.low_processor_usage_mode=_background or cap==30 or shelf.prefs.quality==0
	Engine.max_fps=5 if _background else cap

func _notification(what:int)->void:
	if not _ready_game:return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		controls.stop_walk()
		_frame_ms=-1
		controls.reset()
		if mode in ["work","fight","walk","film","logs","passage"] and not transfer.active and not capture:push("pause")
		if desktop and not _background:
			_background=true
			_resume_sound=not sound.stopped
			if _resume_sound:sound.hold(true)
			_frame_budget()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_frame_ms=-1
		if desktop and _background:
			_background=false
			if _resume_sound:sound.hold(false)
			_frame_budget()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:back()
func _pad_change(id:int,connected:bool)->void:
	if _ready_game:duo.connection(self,id,connected)

func _input(e:InputEvent)->void:
	if not _ready_game:return
	if transfer.active:
		if not _background:controls.transit_event(e)
		return
	if desktop:
		if _background:return
		if e is InputEventKey and e.pressed and not e.echo and (e.keycode==KEY_F11 or (e.alt_pressed and e.keycode==KEY_ENTER)):
			action("fullscreen")
			return
	if (e is InputEventScreenTouch or e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.pressed:sound.unlock()
	if desktop and duo.event(self,e):return
	controls.feed(e)
func _resize()->void:
	if not cam or not hud:return
	controls.reset()
	hud.reset()
	var vp:=get_viewport()
	var size:=vp.get_visible_rect().size
	var q:int=shelf.prefs.quality
	# At phone widths the old scale could turn a distant target into a
	# handful of pixels. Keep a 320 px short edge within the same area cap.
	var target:float=maxf([.68,.91,1.,1.][q],320./maxf(1.,minf(size.x,size.y)))
	var limit:float=[880.,1320.,2050.,3840.][q]
	vp.scaling_3d_scale=clampf(minf(target,limit/maxf(size.x,size.y)),.34,1.)
	vp.msaa_3d=Viewport.MSAA_4X if q>=3 else Viewport.MSAA_2X if q==2 else Viewport.MSAA_DISABLED
	duo.resize(self)
	# Match the extra cascades to a larger atlas on native high-end GPUs.
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless":
		RenderingServer.directional_shadow_atlas_set_size(4096 if q==3 else 2048,true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if q==3 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if film.stage and is_instance_valid(film.stage) and mode=="film":film.sample(film.elapsed,false)
	if mode=="logs" or (not overlay.is_empty() and overlay[0].mode=="logs"):
		archive.sample(rec_time,true)

func _volumes()->void:
	var opt=shelf.prefs
	var k:=1. if opt.sound and not muted else 0.
	sound.volumes(.215*opt.music*k,.234*opt.effects*k,.212*opt.voice*k)

func apply()->void:
	_frame_budget()
	_volumes()
	var opt=shelf.prefs
	if fight and is_instance_valid(fight):
		fight.refresh_detail(int(opt.quality),bool(opt.reduced))
	if is_instance_valid(passage):passage.refresh_detail(int(opt.quality),bool(opt.reduced))
	if job and not transfer.active:
		job.reduced=opt.reduced
		if job.has_method("refresh_detail"):job.refresh_detail(int(opt.quality))
	_resize()
func reset_camera()->void:
	cam.environment=null
	cam.attributes=null
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=59.
	cam.cull_mask=(1<<20)-1
	cam.near=.065
	cam.far=430.
	cam.h_offset=0.
	cam.v_offset=0.
	cam.transform=Transform3D.IDENTITY
	cam.current=true
func purge(keep_film:=false)->void:
	duo.detach(self)
	_insert.clear()
	_tape_time=.0;line_left=.0;_chief_seen=false;_aside_played=false
	_finish_link_work(false)
	_link_next=-1
	_link_age=.0
	controls.reset()
	if is_instance_valid(passage):passage.free()
	passage=null
	_wait_job=false
	_needs_start=false
	_job_closing=false
	guide_timer=0.
	first_tip=""
	if is_instance_valid(fight):fight.free()
	fight=null
	if is_instance_valid(job) and job is Node:job.free()
	job=null
	job_id=""
	coach=false
	if not keep_film:
		film.purge()
		reset_camera()
	sound.silence()
func _ink()->void:
	# The screen copy is only made when the bonus is actually in use.
	# Leave all readable UI and the plot-critical comparisons in natural colour.
	var scene:String=mode if overlay.is_empty() else overlay[0].mode
	comic.visible=shelf.watched and shelf.prefs.comic and (
		scene in ["walk","fight"] or (scene=="work" and job_id in ["roofs","gondola","skiff"]))
	if comic.visible and not comic.material:
		var paint:=ShaderMaterial.new()
		paint.shader=PrintFX
		comic.material=paint

func set_mode(name_:String,live_controls:=false)->void:
	mode=name_
	if duo.active:
		duo.reset()
		duo.sync(self)
	_frame_budget()
	_frame_ms=-1
	_ink()
	age=0.
	post_time=0.
	if not live_controls:controls.reset()
	hud.reset()
func push(name_:String)->void:
	if name_==mode:return
	if overlay.is_empty():
		if mode in ["fight","film","logs","work","walk","passage"]:sound.hold(true)
	overlay.push_back({"mode":mode,"age":age,"page":page,"tab":tab,"post":post_time})
	set_mode(name_)
	page=0
	if name_=="guide":
		info_page=7 if duo.active else 6 if is_instance_valid(fight) and fight.is_operation else 4 if is_instance_valid(fight) and fight.infiltrating else 3 if is_instance_valid(fight) and fight.sim.player.hand!="knife" else 0
func pop()->void:
	if overlay.is_empty():return
	var past:Dictionary=overlay.pop_back()
	set_mode(past.mode)
	age=past.age
	page=past.page
	tab=past.tab
	post_time=past.post
	if overlay.is_empty():sound.hold(mode=="logs" and archive.expanded)
func resume_game()->void:
	while not overlay.is_empty():pop()
func toast(msg:String)->void:
	message=msg;message_time=2.45
func vibe(length:int)->void:
	if shelf.prefs.vibration and shelf.host and _vibration_cd<=0.:
		shelf.host.vibrate(length)
		_vibration_cd=.12
func _cue(key:String,level:float=1.,pitch:float=1.)->void:
	sound.play_cue(key,level,pitch)
	if key in ["hurt","parry","perfect"]:vibe(22)
	elif key.begins_with("carbine"):vibe(8)
	elif key.begins_with("sidearm"):vibe(13)
func checkpoint()->void:
	if training or screening:return
	run.aided=helped if beat.kind=="job" else false
	shelf.campaign(run)
	saved_at=clock
func fresh()->void:
	theatre=false
	training=false;screening=false
	run=Store.start(randi_range(5,2100000000))
	enter(0)
func menu()->void:
	_from_squad=false
	convoy=false
	_trip_time=.0;_trip_kills=0;_trip_lifts=0
	duo.device=-1
	theatre=false
	purge()
	overlay.clear()
	sound.hold(false)
	message_time=0.
	film.prepare("title")
	film.stage.frame("title",0.,0.,"",0.)
	training=false
	screening=false
	page=0
	tab=0
	sound.scene("title",true)
	set_mode("menu")
func has_run()->bool:
	return not shelf.slot.is_empty() and shelf.slot.at<cuts.size()-1
func resume()->void:
	if not has_run():fresh();return
	theatre=false
	training=false;screening=false
	run=shelf.slot.duplicate(true)
	if run.get("link",-1)>=0:
		_transition(run.at,true)
	else:enter(run.at)
func _authorized(n:int)->bool:
	return n<cuts.size() and n>=0 and n<=shelf.seen
func automatic()->bool:
	return theatre_auto if theatre else bool(shelf.prefs.auto)
func _replay(n:int,continuous:bool=false)->void:
	if not _authorized(n):return
	theatre=continuous and shelf.watched
	theatre_auto=true
	if mode=="library":prev_page=page;prev_tab=tab
	else:prev_page=0;prev_tab=1
	training=true
	screening=true
	run=Store.start(23)
	run.choice=0 if theatre else maxi(0,int(shelf.slot.get("choice",0)))
	run.clues=shelf.badges
	run.at=n
	replay_until=shelf.seen
	enter(n)
func practice(id:String)->void:
	if not JOBS.has(id):return
	theatre=false
	prev_page=page;prev_tab=0
	training=true
	screening=false
	run=Store.start(23)
	if id=="pigeon":
		overlay.clear()
		purge()
		beat=PIGEON
		sound.hold(false)
		_start_brief()
	else:enter(lookup[id])
func practice_fight(n:int,sequence:bool=false)->void:
	if n<0 or n==12 or n>Coast.LAST:return
	_from_squad=mode=="squad"
	convoy=sequence and n==Coast.FIRST
	_trip_time=.0;_trip_kills=0;_trip_lifts=0
	if _from_squad:squad_last=n
	theatre=false
	prev_page=page;prev_tab=2
	training=true;screening=false
	run=Store.start(randi_range(8,16999999))
	enter(lookup["inspection" if n==13 else "f%02d"%n])
func practice_range(from_title:=true)->void:
	if _load("射击训练",_range_now.bind(from_title)):return
	_range_now(from_title)

func _range_now(from_title:bool)->void:
	film.geography.clear()
	range_home=from_title
	if not from_title and mode=="library":
		prev_page=page
		prev_tab=tab
	theatre=false
	training=true
	screening=false
	overlay.clear()
	purge()
	message_time=0.
	run=Store.start(23)
	beat=RANGE
	sound.hold(false)
	_start_fight()
func _range_score(score:int)->void:
	if score>shelf.range_best:
		shelf.range_best=score
		shelf.save()
func training_back()->void:
	if _from_squad:
		menu()
		push("squad")
		return
	if beat.get("id","")=="range" and range_home:
		menu()
		return
	menu()
	push("library")
	page=prev_page
	tab=prev_tab
func replay_back()->void:
	var target:Callable=training_back if training else menu
	if not _load("零点二秒",target):target.call()

func animated()->bool:
	return _load_override or (not shelf.testing and not capture)

func _load(label:String,task:Callable,site:int=-1,script_path:String="")->bool:
	if not animated():return false
	if transfer.active:return true
	if (task.get_method()=="_enter_linked" and passage is Link and passage.link!=13) or (task.get_method()=="_start_link" and mode in ["walk","fight"]):
		controls.bridge_walk()
	controls.reset()
	_frame_ms=-1
	sound.silence()
	sound.cut_fx(mode in ["fight","walk","passage","work"])
	var local:bool=passage is Link or task.get_method()=="_start_link"
	if mode=="fight" and is_instance_valid(fight) and fight.is_operation and fight.sim.complete and task.get_method()=="_enter_now" and not (convoy and site in [17,18]):
		local=true
	transfer.begin(label,task,site,film.geography,script_path)
	transfer.short_cut=local
	if passage is Link and task.get_method()=="_enter_linked" and not shelf.prefs.reduced:
		if passage.link==13:transfer.aboard(self,13)
		else:transfer.through(passage)
	if mode in ["walk","passage","fight","work"] and not training:
		if passage is Link:
			if passage.link==13:_cue("winch",.86,.8)
			elif not passage.open_end():_cue("release_lock",.79)
		elif mode=="fight" and fight.sim.won and fight.sim.index in [6,10]:_cue("cloth",.58)
		elif mode=="fight" and fight.sim.won and fight.sim.index in [7,8,9,11]:_cue("scan_ok",.87,.98)
		elif mode=="work" and job_id in ["mirrors","bells"]:_cue("scan_ok",.68)
		elif mode=="walk" and beat.index in [5,6,10]:_cue("cloth",.68)
		else:_cue("gate_rise",.69)
	hud.queue_redraw()
	return true

func teach(id:String,text:String,span:float=4.)->void:
	if shelf.taught.has(id) or theatre:return
	first_tip=text
	guide_timer=span
	shelf.taught[id]=true
	if training:shelf.save()

func _entry_label(b:Dictionary)->String:
	return b.get("place",b.get("title",["港北","指挥舱","水路","密室","指挥舱"][int(b.chapter)]))

func site_for(b:Dictionary)->int:
	if b.kind in ["fight","inspection","operation"]:return b.index
	if b.kind!="shot":return -1
	if b.group=="echo":return 1 if b.id=="corner_a" else 7
	return {"initial":0,"chief":5,"shard":6,"heavy":10}.get(b.group,-1)

func _script_for(b:Dictionary)->String:
	if b.kind=="job":return JOBS[b.id]
	if b.kind=="shot":
		if b.group in ["initial","shard","chief","heavy","echo"]:return "res://shots/field.gd"
		if b.group=="vault":return "res://shots/vault.gd"
		if b.group=="inserts":return "res://shots/insert.gd"
	return ""

# Arrival walks share a checkpoint with their destination. Direct training
# and an older checkpoint at a fight still enter the playable room itself.
func _transition(n:int,restoring:bool=false)->void:
	if n==lookup.watch:
		if run.choice<0:run.choice=1
		n=lookup.f05
	if n==lookup.corner_b and not theatre and (not training or screening):n=lookup.f07
	if theatre or (training and not screening) or n<0 or n>=cuts.size() or (screening and n>replay_until):
		enter(n)
		return
	var source:int=Store.LINKS.get(cuts[n].id,-1)
	if source<0 or (restoring and run.get("link",-1)!=source):
		enter(n)
		return
	if not _load(Link.label_for(source),_start_link.bind(n,source)):
		_start_link(n,source)
		return
	var arrive:bool=not restoring and not shelf.prefs.reduced and mode=="work" and job and job.done and (
		(source==12 and job_id=="skiff") or (source==14 and job_id=="gondola"))
	transfer.stage_path(self,source,arrive)

func _start_link(n:int,source:int)->void:
	purge()
	overlay.clear()
	sound.hold(false)
	message_time=.0
	beat=cuts[n]
	run.at=n;run.link=source;run.patrol={};run.cleared=false;run.erase("exit_at")
	run.reader=-1;run.hides=[];run.bypassed=0;run.incidents=0
	run.stage=0;run.deck=0;run.lap=.0;run.falls=0;run.page=0;run.heard=0;run.aided=false
	helped=false
	set_mode("passage")
	passage=Link.new()
	add_child(passage)
	var lock:bool=source in [6,8,9,10,13,14] and run.get("hot_from",-1)>=6
	passage.setup(cam,source,int(shelf.prefs.quality),bool(shelf.prefs.reduced),_cue,run.weapon,lock,transfer.prepared)
	if passage.branch:
		passage.branch.restore(passage,(int(run.get("plant",0))&(1<<(source-11)))!=0)
	var room:String=Link.Spur.MIX[source] if passage.branch else Mixer.ROOM[source]
	sound.scene("suspense" if lock else room)
	_link_next=site_for(beat)
	_interact_cd=.0
	checkpoint()

func _stream_link(dt:float)->void:
	_link_age+=dt
	if not _aside_played and passage.progress()>.169 and not (training and not screening):
		_aside_played=true
		# The conversation runs over the walk. Keep the cursor and movement.
		var lines:Dictionary={
			1:"刚才那一枪……他是故意往上抬的？",
			2:"上面有人！脚步声，往泵站去了。",
			3:"孟川，站住！你为什么要杀她？",
			4:"我要听他亲口说。" if run.choice!=0 else "我跟孟川的手势……我想起来了。",
			6:"先别催。我左手还在流血。",
			8:"他们知道我在哪儿了。得先找个地方落脚。",
			9:"等等。隔着这堵墙，我好像听见她了。",
			10:"许棠？你再叫我一声。",
			11:"绕过那条船，就是泵站。",
			12:"艇就停这儿。你先撤，我自己上去。",
			13:"下面的楼梯断了。我坐吊台过去。" if not passage.danger else "有人在封楼梯。吊台还在，走那边。",
			14:"桥那头有人。小心上面。"
		}
		if passage.link in lines:_say_while_moving(lines[passage.link],3.1)
	if _link_next<0 or OS.has_feature("web") or not animated():return
	if _link_work:
		if not _link_work.is_alive():_finish_link_work(true)
		return
	if _link_age<.32 or film.geography.get("id",-1)==_link_next:return
	_link_work=Thread.new()
	if _link_work.start(Transfer.survey_for.bind(_link_next,int(shelf.prefs.quality)))!=OK:
		_link_work=null;_link_next=-1

func _finish_link_work(keep:bool)->void:
	if not _link_work:return
	var result:Dictionary=_link_work.wait_to_finish()
	_link_work=null;_link_next=-1
	if keep and result.has("kit"):
		Transfer.commit_for(film.geography,result)

func _enter_linked(n:int)->void:
	_finish_link_work(true)
	run.link=-1
	_enter_now(n)

func _leave_link()->void:
	var n:int=run.at
	# Match the new room to the closed doors on the last landing.
	if not _load(_entry_label(beat),_enter_linked.bind(n),-1 if _link_work else site_for(beat),_script_for(beat)):_enter_linked(n)

func enter(n:int)->void:
	# Old checkpoints at the recorder or the three cutaway beats keep
	# their story offsets, but enter the playable space first.
	if n==lookup.watch:
		if run.choice<0:run.choice=1
		n=lookup.f05
	if not training and n>=lookup.corner_b and n<=lookup.plan:n=lookup.f07
	if theatre:
		# Stay on the real shot clock. No simulated battles, walks
		# or achievements in the optional post-credits screening.
		while n>=0 and n<cuts.size() and cuts[n].kind not in ["shot","black","logs","end"]:n+=1
	if n<0 or n>=cuts.size():menu();return
	if screening and n>replay_until:training_back();return
	var dest:Dictionary=cuts[n]
	var site:=site_for(dest)
	var cold:bool=site>=0 and film.geography.get("id",-1)!=site
	var prepare_walk:bool=dest.kind=="passage" and not transfer.active
	var deliberate:=mode in ["menu","library","walk","passage","work","failed","choice","result","fight"]
	if not theatre and (deliberate or dest.kind in ["job","passage"] or cold) and _load(_entry_label(dest),_enter_now.bind(n),site,_script_for(dest)):
		if prepare_walk:transfer.stage_walk(dest.id=="infirmary",int(shelf.prefs.quality))
		return
	_enter_now(n)

func _enter_now(n:int)->void:
	var preserve:bool=n==run.at
	if not preserve:
		run.reader=-1;run.hides=[];run.bypassed=0;run.incidents=0
		run.stage=0;run.deck=0;run.aided=false;run.cleared=false;run.erase("exit_at");run.lap=0.;run.falls=0;run.page=0;run.heard=0
	if not preserve:run.patrol={}
	run.at=n;run.link=-1
	beat=cuts[n]
	overlay.clear()
	sound.hold(false)
	message_time=0.
	var cin:bool=beat.kind=="shot"
	var logs:bool=beat.kind=="logs"
	purge(cin or (logs and film.group=="vault"))
	if not cin and not logs:sound.cut_fx(transfer.active)
	# Store the beat before entering combat, never the transient enemy state.
	match beat.kind:
		"shot":
			set_mode("film")
			film.begin(beat)
		"black":
			set_mode("black")
			sound.scene("",true)
			for fx in beat.fx:if fx[0]==0.:_cue(fx[1],fx[2])
		"fight","inspection","operation":
			_start_fight()
		"passage":
			set_mode("passage")
			passage=Passage.new()
			add_child(passage)
			var medical:bool=beat.id=="infirmary"
			passage.setup(cam,medical,int(shelf.prefs.quality),bool(shelf.prefs.reduced),_cue,run.get("pier",false),run.weapon,transfer.prepared)
			sound.scene("departure" if medical and run.pier else "discharge" if medical else "roof")
		"choice":
			set_mode("choice")
			sound.scene("rain")
		"job":_start_brief()
		"logs":
			set_mode("logs")
			sound.scene("records")
			open_file(run.page)
		"end":
			set_mode("credits")
			credit_time=0.
			sound.scene("",true)
	checkpoint()

func _start_fight()->void:
	set_mode("fight")
	if beat.index<Coast.FIRST:sound.prime_room(beat.index)
	fight=Stage.new()
	add_child(fight)
	fight.geography=film.geography
	var op:bool=beat.kind=="operation"
	var state:Dictionary={"weapon":run.weapon,"patrol":run.get("patrol",{})} if op else {}
	fight.setup(cam,beat.index,shelf.prefs.difficulty,state,run.seed_no,shelf.prefs.quality,shelf.prefs.reduced,_cue)
	if op:
		run.armed=true
		field_radio=Radio.new()
		var sim=fight.sim
		sim.event.connect(_field_event)
		sim.radio.connect(field_radio.chatter)
		field_radio.arrive(self,sim)
		if convoy and sim.task==0:
			if sim.index==17:field_radio.bridge("周恪","我从天台追下来了。阿宁，你看见孟川了吗？")
			if sim.index==18:field_radio.bridge("周恪","他们让我换了副眼镜，又把我送回来了。阿宁，听得见吗？")
		sound.scene(Coast.SCORE[sim.index-14] if not sim.won else Coast.REST[sim.index-14])
		duo.join(self)
		teach("command","搭档",6.)
		return
	if fight.is_range:
		fight.sim.record=shelf.range_best
		fight.sim.completed.connect(_range_score)
		sound.scene("range")
		teach("range","",5.)
		return
	if beat.index>0:
		run.armed=true
		fight.sim.equip(run.weapon)
		fight.visual(0.)
	if fight.is_yard:
		fight.sim.restore_reader(run.reader,run.incidents,run.bypassed,run.get("hides",[]))
		if run.reader>=0:fight.sim.carried_time=run.lap
		fight.follow=fight.sim.player.pos
		fight._redraw(.0,true)
		teach("yard","潜行",7.)
		sound.scene("veil")
		return
	if run.cleared:
		var point:Vector3=Vector3.INF
		if run.has("exit_at"):point=Vector3(run.exit_at[0],.0,run.exit_at[1])
		fight.start_walk(true,run.armed,point)
		set_mode("walk")
		sound.scene(Mixer.ROOM[int(beat.index)])
		return
	if fight.infiltrating:
		if int(run.get("hot_from",-1))>=6 and int(run.hot_from)<=int(beat.index):
			fight.sim.mobilize()
			fight.visual(.0)
			sound.scene(Mixer.SKIRMISH[beat.index])
			return
		teach("bunker","潜入",7.)
		sound.scene(Mixer.ROOM[int(beat.index)])
		return
	sound.scene(Mixer.SKIRMISH[int(beat.index)])
	if beat.index==0:teach("blade","刀",5.3)
	else:teach("guns","枪",5.4)
func _start_brief()->void:
	film.geography.clear()
	job_id=beat.id
	helped=bool(run.get("aided",false))
	set_mode("brief")
	_needs_start=not training or screening
	sound.scene(Mixer.job_scene(job_id,int(run.stage)))
	if job_id in ["roofs","skiff","gondola"] or _needs_start:_create_game()

func _create_game()->void:
	controls.reset()
	if job and is_instance_valid(job) and job is Node:job.free()
	if job_id=="gondola" and transfer.board and transfer.board.route==13 and transfer.board.ready:
		job=transfer.board.collect()
		job.cue.connect(_cue)
		reset_camera()
		job.visible=true
		job._view(.0)
		on_ready_job()
		return
	job=load(JOBS[job_id]).new()
	job.reduced=shelf.prefs.reduced
	job.cue.connect(_cue)
	if job is Node:
		reset_camera()
		add_child(job)
		job.streaming=transfer.active
		if job_id in ["skiff","gondola"]:job.difficulty=shelf.prefs.difficulty
		if job_id=="skiff":
			sound.prime_belt()
			job.taught=shelf.taught
		if job_id=="gondola":job.first_contact=run.get("hot_from",-1)<0
		job.setup(cam,0,int(run.stage),int(shelf.prefs.quality))
		if job.streaming:
			_wait_job=true
			return
	else:job.setup(0,0,0)
	on_ready_job()

func on_ready_job()->void:
	if not job or not (_wait_job or not transfer.active or _needs_start):return
	_wait_job=false
	if job_id=="roofs":
		if training and not screening:job.time_trial(shelf.trial,shelf.show_pace)
		elif run.deck>0 or run.lap>0.:job.resume_at(run.deck,run.lap,run.falls)
	last_stage=job.stage
	last_checkpoint=job.checkpoint if job_id=="roofs" else 0
	if _needs_start:work()

func work()->void:
	_needs_start=false
	if not job:_create_game()
	set_mode("work")
	coach=false;demo_cd=0.
	job_clock=run.lap
	first_tip="";guide_timer=0.
	if job_id!="skiff":teach("intro_"+job_id,beat.controls,5.9)
	sound.scene(Mixer.job_scene(job_id,int(run.stage)))

func _retry_job()->void:
	_needs_start=true
	_job_closing=false
	_create_game()

func manual()->void:
	if coach:
		coach=false
		if job_id=="roofs":job.steer(Vector2.ZERO,Vector2.ZERO,false,false)
func work_command(cmd:String)->void:
	if mode!="work" or not job or job.done:return
	manual()
	job.input(cmd)
	if job_id=="skiff" and cmd=="swap":sound.set_belt_trigger(false)
func _finish_job()->void:
	var duration:float=job.elapsed if job_id=="roofs" else job_clock
	var points:=int(job.get("score") if "score" in job else 0)
	var misses:int=job.mistakes
	summary={"time":duration,"score":points,"faults":misses,"aided":helped}
	new_best=false
	if not helped:
		if job_id=="roofs":
			if job.race:
				summary.lap=job.race.result()
				summary.prior=job.race.best
				new_best=shelf.record_trial(summary.lap,misses)
		else:new_best=shelf.record(job_id,duration)
		run.records[job_id]=duration
	if training and not screening:
		set_mode("result")
		sound.scene("calm")
		return
	run.jobs+=1
	_next()
func _next()->void:
	if not _insert.is_empty():
		var idx:int=lookup[beat.id]+1
		if idx<=lookup.plan:
			beat=cuts[idx]
			age=.0
			film.begin(beat)
		else:_resume_floor()
		return
	if beat.kind=="shot":
		var k:=CLUE_IDS.find(beat.id)
		if k>=0:run.clues|=1<<k
	_transition(run.at+1)
func _jump_dialog()->void:
	if mode!="film":return
	if not _insert.is_empty():
		_resume_floor()
		return
	var n:int=run.at
	# Skip this continuous scene only. Never jump a battle or puzzle.
	while n<cuts.size() and cuts[n].kind in ["shot","black"] and cuts[n].chapter==beat.chapter:
		var k:=CLUE_IDS.find(cuts[n].id)
		if k>=0:run.clues|=1<<k
		n+=1
	_transition(n)
# The seven-marked bend is one place in the level, not another mission.
# The shot borrows the already resident room. Neither patrols, bullets,
# weather nor the player's pose tick while the short memory is on screen.
func _recognise_turn()->void:
	_insert={"mode":mode,"age":age,"post":post_time,"clock":fight.scene._clock,
		"eye":cam.global_transform,"fov":cam.fov,"near":cam.near,"far":cam.far,
		"nodes":[]}
	for child in fight.get_children():
		if child is Node3D and child!=fight.scene and child.visible:
			_insert.nodes.append(child)
			child.hide()
	beat=cuts[lookup.corner_b]
	set_mode("film")
	film.begin(beat)

func _resume_floor()->void:
	var held:=_insert
	_insert={}
	film.purge()
	reset_camera()
	cam.global_transform=held.eye
	cam.fov=held.fov
	cam.near=held.near
	cam.far=held.far
	cam.environment=fight.scene.environment()
	fight.scene.seek(held.clock)
	for node in held.nodes:
		if is_instance_valid(node):node.show()
	beat=cuts[run.at]
	run.clues|=1<<CLUE_IDS.find("corner_b")
	set_mode(held.mode)
	age=held.age;post_time=held.post
	sound.silence()
	if mode=="fight":sound.yard_scene(fight.sim,7)
	else:sound.scene(Mixer.ROOM[7])
	checkpoint()

func _say_while_moving(text:String,span:float)->void:
	field_line=text
	line_span=span
	line_left=span

func _by_tape()->bool:
	return mode in ["walk","fight"] and is_instance_valid(fight) and fight.sim.index==4 and is_instance_valid(fight.people) and fight.people.near_recorder(fight.sim.player.pos)

func _asides(dt:float)->void:
	var sim=fight.sim
	if sim.index==3 and not _chief_seen and fight.people.chief.is_finite() and sim.elapsed>=.69:
		_chief_seen=true
		_say_while_moving("孟川！就是他杀了许棠，别让他跑了！",4.45)
	if _tape_time>.0:
		var previous:=_tape_time
		_tape_time=maxf(.0,_tape_time-dt)
		if previous>4.62 and _tape_time<=4.62:
			_cue("radio",.32,.84)
			_say_while_moving("孟川　「"+str(book.records[6].lines[0].text)+"」",4.15)
		if _tape_time==.0:_cue("tick",.51,.74)
	if sim.index!=7 or training and not screening or sim.lost or sim.player.hp<=0. or sim.escaped:return
	if (int(run.clues)&(1<<CLUE_IDS.find("corner_b")))!=0:return
	var pos:Vector3=sim.player.pos
	# Right side sees the scrape first. The bypass along the left hand
	# conveyor crosses the same sightline once the first stack is behind.
	if (pos.distance_squared_to(Vector3(5.31,.0,-5.208))<24. or pos.z<=-4.82) and not sim.haul.active() and sim.knock<0:
		_recognise_turn()

func _field_event(event:String)->void:
	var sim=fight.sim
	if event in ["first","second","clear"]:
		run.patrol=sim.snapshot()
		run.weapon=sim.player.hand
		checkpoint()
	if event=="clear":sound.scene(Coast.REST[sim.index-14])
	field_radio.trigger(self,sim,event)

func _field_depart()->void:
	var sim=fight.sim
	var cost:float=sim._stage_time
	run.kills+=sim.kills;run.hits+=sim.stats.hits
	run.perfects+=sim.perfects;run.best=maxi(int(run.best),sim.best)
	run.weapon=sim.player.hand
	new_best=shelf.record("battle%d_%d"%[sim.index,shelf.prefs.difficulty],cost,training)
	if training and not screening:
		var lifts:int=sim.stats.support_revives+sim.stats.hero_revives
		if _from_squad:squad_last=sim.index
		if convoy and sim.index<Coast.LAST:
			_trip_time+=cost;_trip_kills+=sim.kills;_trip_lifts+=lifts
			_cue("release_lock",.61)
			enter(lookup["f%d"%(sim.index+1)])
			return
		summary={"time":_trip_time+cost,"score":_trip_kills+sim.kills,"faults":_trip_lifts+lifts,"aided":false,"paired":true,"convoy":convoy}
		if convoy:
			new_best=shelf.record("battleSet_%d"%shelf.prefs.difficulty,summary.time,true)
			_trip_time=.0;_trip_kills=0;_trip_lifts=0
		set_mode("result")
		sound.scene("calm")
		return
	_cue("gate_rise",.64)
	_next()

func _process_stage(dt:float)->void:
	var sim=fight.sim
	if mode=="walk":
		var held:=controls.combat_input()
		fight.approach(dt,controls.movement(),controls.view(dt),held.get("run",false),held)
		if run.armed:run.weapon=sim.player.hand
		_asides(dt)
		return
	if _pilot and (fight.is_operation or not sim.won) and not sim.lost:
		_pilot.step(sim,dt)
		if not skip_view:fight.visual(dt)
	else:
		if duo.active:duo.before(self,dt)
		fight.drive(dt,controls.movement(),controls.view(dt),controls.combat_input(),controls.pointer_aim())
		if duo.active:duo.after(self)
	if fight.is_operation and not sim.lost:
		field_radio.tick(self,sim,dt)
		return
	# Store positive contact at once. Exiting to the title, a retry or a
	# cloud save cannot put the next floor back on its quiet patrol.
	if fight.infiltrating and sim.breached and run.get("hot_from",-1)<0:
		run.hot_from=sim.index
		run.weapon=sim.player.hand
		guide_timer=.0;first_tip=""
		checkpoint()
	if fight.infiltrating and not sim.won and not sim.lost:
		sound.yard_scene(sim,sim.index)
	if not fight.is_range and not sim.won:
		_asides(dt)
		if mode=="film":return
	if fight.is_range or (not sim.won and not sim.lost):return
	post_time+=dt
	if sim.lost and post_time<.22:return
	if sim.lost:
		run.lost+=1;checkpoint()
		set_mode("failed")
		sound.scene("fan")
		_cue("fail",.57)
		return
	run.kills+=int(sim.kills)
	run.hits+=int(sim.stats.hits)
	run.perfects+=int(sim.perfects)
	run.best=maxi(int(run.best),sim.best)
	var record_key:="battle%d_%d"%[sim.index,shelf.prefs.difficulty]
	var duration:float=sim.elapsed+(sim.carried_time if fight.is_yard else .0)
	var immediate:bool=training or screening or fight.is_yard or (fight.infiltrating and sim.escaped)
	new_best=shelf.record(record_key,duration,immediate)
	if fight.infiltrating:
		if fight.is_yard:run.silent=sim.alarms==0
		elif sim.alarms==0:run.covert=int(run.get("covert",0))|(1<<(sim.index-6))
		if sim.alarms==0:
			shelf.record(record_key+"Q",duration,immediate)
			if sim.kills==0:shelf.record(record_key+"N",duration,immediate)
		run.weapon=sim.player.hand
		if training and not screening:
			summary={"time":duration,"score":int(sim.stats.quiet),"faults":sim.alarms,"aided":false,
				"contact":sim.kills,"infiltrated":sim.escaped,"bodies":sim.stats.bodies,
				"reports":sim.stats.reports,"drags":sim.stats.drags,"pistol":sim.stats.masked}
			set_mode("result")
			sound.scene("calm")
			return
		if fight.is_yard or sim.escaped:
			_next()
			return
	if training and not screening:
		summary={"time":sim.elapsed,"score":sim.perfects,"faults":int(sim.best),"aided":false}
		set_mode("result")
		sound.scene("fan")
		return
	run.cleared=true
	if sim.index>0:run.weapon=sim.player.hand
	run.armed=sim.index>0
	fight.start_walk(false,run.armed)
	var saved:Vector3=sim.player.pos
	if fight.remain_target.is_finite():saved=fight.remain_target
	run.exit_at=[saved.x,saved.z]
	# No teardown, release of mouse capture or discarded input at clear.
	set_mode("walk",true)
	first_tip="";guide_timer=0.
	teach("walk","移动",4.)
	sound.scene(Mixer.ROOM[int(beat.index)])
	checkpoint()

func sneaking()->bool:
	return mode=="fight" and is_instance_valid(fight) and fight.infiltrating
func prompt()->String:
	if mode=="fight" and fight and fight.is_operation:return fight.sim.prompt()
	if _by_tape() and _tape_time<=.0:return "再听一遍" if run.choice==0 else "听录音"
	if sneaking():return fight.sim.prompt()
	if mode=="passage" and passage is Link and passage.at_panel():return passage.prompt()
	if mode=="passage" and passage.ready_at():
		if passage is Link:return passage.prompt()
		if passage.medical:return "登艇" if passage.open else "开门"
		return "进入天台"
	if mode=="walk" and fight.close_enough():
		if beat.index==0 and not run.armed:return "拿起枪械"
		return INTERACT[beat.index]
	if mode=="work" and job.done and not (training and not screening):
		return {"roofs":"下消防梯","skiff":"上岸","gondola":"离开吊台","mirrors":"进入","bells":"开门"}.get(job_id,"进入")
	return ""

func interact()->void:
	if _interact_cd>0. or prompt()=="":return
	_interact_cd=.29
	if mode=="fight" and fight.is_operation:
		if fight.sim.use():_field_depart()
		return
	if _by_tape() and _tape_time<=.0:
		_tape_time=5.4
		run.choice=0
		fight.people.play_tape(_tape_time)
		_cue("tick",.68,.94)
		_cue("static",.52,.92)
		checkpoint()
		return
	if sneaking():
		var sim=fight.sim
		var old:int=sim.power
		sim.use()
		if old!=sim.power:
			run.reader=sim.power;run.incidents=sim.alarms;run.bypassed=sim.stealth_count;run.hides=sim.stash()
			run.weapon=sim.player.hand
			run.lap=sim.elapsed
			checkpoint()
		if sim.won:
			_cue("scan_ok" if sim.fortress and sim.index in [7,8,9,11] else "door",.87,.98)
			_process_stage(.25)
		return
	if mode=="passage":
		run.weapon=passage.arms.sim.player.hand
		if passage is Link:
			if passage.at_panel():
				if passage.branch.toggle(passage):
					var bit:=1<<(int(passage.link)-11)
					var before:int=run.get("plant",0)
					run.plant=before|bit if passage.branch.changed else before&~bit
					if passage.branch.changed:
						var lines:={
							11:"嘘……水泵停了。听，船底下有脚步声。",
							12:"这灯照得我跟靶子似的。",
							13:"原来是风扇。我还以为有人跟着我。",
							14:"这下听清了。楼上有人换弹匣。"
						}
						_say_while_moving(lines[passage.link],3.16)
					checkpoint()
				return
			if passage.handle():_leave_link()
			return
		if not passage.handle():
			run.pier=true
			sound.scene("departure")
			checkpoint()
			return
	elif mode=="walk" and beat.index==0 and not run.armed:
		run.armed=true;run.weapon="rifle"
		fight.acquired=true
		fight.sim.collect_arms()
		_cue("pickup",.94)
		checkpoint()
		return
	elif mode=="work":
		if _job_closing:return
		_job_closing=true
		_cue("door",.84)
		_finish_job()
		return
	if mode=="walk" and run.armed:run.weapon=fight.sim.player.hand
	_cue("door" if mode!="walk" or beat.index not in [5,6,10] else "cloth",.82)
	_next()

func _process_work(dt:float)->void:
	if job.done:
		if post_time==.0 and job_id=="skiff":sound.scene("underdock")
		post_time+=dt
		if post_time>.5 and training and not screening:_finish_job()
		return
	job_clock+=dt
	if job_id=="skiff":
		controls.ship_input(dt,coach)
	elif job_id=="roofs":
		if coach:job.demo_tick(dt)
		else:
			var held:Dictionary=controls.held()
			job.steer(controls.movement(),controls.view(dt),bool(held.get("jump",false)),bool(held.get("run",false)))
	elif coach:
		demo_cd-=dt
		if demo_cd<=0.:
			var cmd:String=job.pilot(false) if job_id=="gondola" else job.pilot()
			if not cmd.is_empty():job.input(cmd)
			demo_cd=.117 if job_id in ["skiff","gondola","pigeon"] else .38
	job.tick(dt)
	if job_id=="skiff":sound.set_belt_trigger(job.gunning() and job.cannon.continuous)
	if job_id=="gondola":
		if job.exposed and run.get("hot_from",-1)<0:
			run.hot_from=8
			checkpoint()
		if coach and job.docking:
			coach=false
			toast("到你了。把白线移进黄线，再下降。")
	if job_id in ["skiff","gondola"] and job.failed:
		run.lost+=1
		set_mode("failed")
		sound.scene("fan")
		_cue("fail",.57)
		return
	if job_id=="roofs" and not job.done and (job.checkpoint!=last_checkpoint or job.mistakes!=run.falls):
		run.deck=job.checkpoint
		run.falls=job.mistakes
		run.lap=job.elapsed
		last_checkpoint=job.checkpoint
		checkpoint()
	if job_id=="skiff" and job.stage!=last_stage and not job.done:
		sound.scene(Mixer.job_scene(job_id,job.stage))
		if job.stage==3:
			# A held rudder must not throw the aiming camera to one side.
			controls.keys.clear()
			controls.sync_mouse()
		last_stage=job.stage;run.stage=job.stage;run.lap=job_clock
		checkpoint()
func unlocked_files()->Array:
	return [0,1,6,2,3,4,5] if run.choice==0 else [0,1,2,3,4,5]
func entry()->Dictionary:
	return book.records[unlocked_files()[rec_page]]
func open_file(page_no:int)->void:
	rec_page=clampi(page_no,0,unlocked_files().size()-1)
	run.page=rec_page
	run.heard|=1<<rec_page
	sound.silence()
	rec_row=-1;rec_time=.0;rec_total=.26
	for row in entry().lines:rec_total+=float(row.seconds)+.35
	rec_total+=.57
	archive.reset(entry(),rec_total)
	_cue("tick",.49)
	checkpoint()
func _process_logs(dt:float)->void:
	if archive.expanded:return
	rec_time+=dt
	archive.sample(rec_time)
	var at:=.26
	var n:=0
	for row in entry().lines:
		if rec_time>=at and rec_time<at+float(row.seconds)+.32:
			if rec_row!=n:
				rec_row=n
				if film.recorded(row):sound.speak(row.uid,[row.who,row.text])
			return
		n+=1
		at+=float(row.seconds)+.35
	if rec_time>=rec_total and automatic():
		if rec_page+1<unlocked_files().size():open_file(rec_page+1)
		else:_next()
func _record_move(delta:int)->void:
	if rec_page+delta<0:return
	if rec_page+delta<unlocked_files().size():open_file(rec_page+delta)
	else:_next()

func _process(dt:float)->void:
	if not _ready_game or _background:return
	var now:=Time.get_ticks_msec()
	var tick:=minf(.1,dt)
	# WebAudio continues independently of slow frames. Advance an ongoing
	# spoken sentence against wall time, only up to this line's next boundary.
	# Never fast-forward a cut on first draw or catch up after an interruption.
	if _frame_ms>=0 and not capture and now-_frame_ms>112:
		var real_dt:=minf((now-_frame_ms)*.001,.42)
		if mode=="film" and film.current>=0 and not film.waiting and not film.fixed:
			var until:float=film.marks[film.current].y-film.elapsed
			tick=maxf(tick,minf(real_dt,until))
		elif mode=="logs" and rec_row>=0 and not archive.expanded:
			tick=maxf(tick,real_dt)
	_frame_ms=now
	advance(tick)
func advance(dt:float)->void:
	if transfer.active:
		transfer.step(dt,self)
		hud.queue_redraw()
		return
	_interact_cd=maxf(.0,_interact_cd-dt)
	clock+=dt;age+=dt
	if mode in ["fight","walk","passage"]:line_left=maxf(.0,line_left-dt)
	message_time=maxf(0.,message_time-dt)
	guide_timer=maxf(.0,guide_timer-dt)
	_vibration_cd=maxf(.0,_vibration_cd-dt)
	controls.poll()
	controls.sync_mouse()
	if shelf.host:_cloud()
	if not training and mode in ["film","work","fight","walk","logs","passage","choice","black"]:run.elapsed+=dt
	match mode:
		"menu":
			if film.stage:film.stage.frame("title",age,fmod(age*.08,1.),"",0.)
		"film":
			if film.update(dt):_next()
		"black":
			for fx in beat.fx:
				if age-dt<fx[0] and age>=fx[0]:_cue(fx[1],fx[2])
			if age>=beat.span:_next()
		"fight","walk":_process_stage(dt)
		"passage":
			var road:=controls.combat_input()
			passage.advance(dt,controls.movement(),controls.view(dt),road.get("run",false),road)
			run.weapon=passage.arms.sim.player.hand
			if passage is Link:
				_stream_link(dt)
				if passage.auto_exit() and passage.handle():_leave_link()
		"work":_process_work(dt)
		"logs":_process_logs(dt)
		"credits":
			credit_time+=dt
			if credit_time>=1.2 and credit_time-dt<1.2:sound.scene("end")
			if credit_time>=14.2:set_mode("complete")
	hud.queue_redraw()

func _cloud()->void:
	var state:String=shelf.host.cloudState
	if state.is_empty() or state=="wait":return
	shelf.host.cloudState=""
	match state:
		"saved":toast("已备份主线进度")
		"loaded":
			restore_slot=shelf.restore(shelf.host.cloudValue)
			shelf.host.cloudValue=""
			if restore_slot.is_empty():toast("这份进度与当前版本不兼容")
			elif mode=="settings" and "menu"==overlay[0].mode:ask("cloud")
			else:toast("要读取备份，请回标题画面打开设置")
		"cool","limit":toast("请求太频繁，请稍后重试")
		"none":toast("这里还没有备份")
		_:toast("云端暂时不可用，本地进度未变")
func ask(target:String)->void:
	confirm_for=target;push("confirm")
func back()->void:
	if transfer.active:return
	if not overlay.is_empty():pop();return
	if mode=="logs" and archive.expanded:
		archive.zoom()
		sound.hold(false)
		hud.reset()
		return
	if mode in ["fight","walk","work","film","logs","passage","choice","brief","failed"]:push("pause")
	elif mode=="credits" and age>=1.:set_mode("complete")
	elif mode in ["result","complete"]:replay_back()
func _resample()->void:
	if not film.stage or not is_instance_valid(film.stage):return
	var id:String=film.group
	film.purge()
	film.prepare(id)
	if id=="title":film.stage.frame("title",clock,fmod(clock*.08,1.),"",0.)
	elif not overlay.is_empty() and overlay[0].mode=="logs":archive.sample(rec_time,true)
	else:film.sample(film.elapsed,false)
func _set_pref(field:String,delta:int=1)->void:
	if not shelf.prefs.has(field):return
	if field=="auto":
		film.waiting=false
		if theatre:
			theatre_auto=not theatre_auto
			return
	if typeof(shelf.prefs[field])==TYPE_BOOL:shelf.prefs[field]=not shelf.prefs[field]
	else:shelf.prefs[field]=posmod(int(shelf.prefs[field])+delta,5 if field in ["music","effects","voice"] else 4 if field=="quality" else 3)
	# Volume and preference changes must not release held jumps, steering
	# pointers or a guard just because the player muted the game.
	if field in ["sound","voice","music","effects"]:
		_volumes()
	elif field=="comic":_ink()
	elif field=="fullscreen":_window_mode()
	elif field=="frame_limit":_frame_budget()
	elif field in ["quality","reduced"]:
		apply()
		_resample()
	shelf.save()
func _skip()->void:
	resume_game()
	if mode=="film":_jump_dialog()
	elif mode=="logs":_next()
func _do_confirm()->void:
	match confirm_for:
		"reset":
			resume_game();fresh()
		"cloud":
			if not restore_slot.is_empty():
				shelf.slot=restore_slot.duplicate(true)
				shelf.campaign(shelf.slot)
				shelf.save()
				restore_slot={}
				resume_game()
				toast("已读取备份")
		"home":resume_game();replay_back()
		"skip":_skip()
		"coach":
			resume_game()
			coach=true;helped=true;demo_cd=.0
			if job_id=="roofs" and job.race:job.race.enabled=false
			checkpoint()
			controls.reset()
func action(id:String)->void:
	if id=="" or transfer.active:return
	match id:
		"quit_game":
			if desktop and mode=="menu":get_tree().quit()
			return
		"comic":
			if shelf.watched:
				_set_pref("comic")
				toast("已开启漫画画面" if shelf.prefs.comic else "已还原现场光影")
			return
		"mute":
			_set_pref("sound");return
		"fullscreen":
			if shelf.host:shelf.host.expand()
			elif desktop:
				shelf.prefs.fullscreen=get_window().mode!=Window.MODE_FULLSCREEN
				_window_mode()
				shelf.save()
			else:
				var win:=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			return
		"back":back();return
		"pause":
			if mode=="pause":pop()
			elif mode!="black":back()
			return
		"local":
			if desktop and mode=="pause":duo.toggle(self)
			return
		"channel":
			if mode=="pause" and fight and fight.is_operation:
				push("channel")
				page=maxi(0,ceili(field_radio.transcript().size()/float(6 if hud.tall else 8))-1)
			return
		"journal":
			if mode!="journal":push("journal")
			else:pop()
			return
		"settings":push("settings");return
		"pace":
			if mode in ["brief","work","pause"] and job_id=="roofs" and job and job.race:
				shelf.show_pace=not shelf.show_pace
				job.race.showing=shelf.show_pace
				shelf.save()
			return
		"guide":push("guide");return
		"voice":
			if sound.takes.is_empty():return
			if mode=="film":film.again()
			elif mode=="logs" and not archive.expanded:open_file(rec_page)
			return
		"auto":
			_set_pref("auto")
			return
		"theatre":
			if shelf.watched and mode in ["complete","library","menu"]:_replay(0,true)
			return
		"resume":resume_game();return
		"return":replay_back();return
		"leave":ask("home");return
		"accept":
			if mode=="confirm":_do_confirm()
			return
		"skip","finish_logs":
			if mode=="logs" and archive.expanded:return
			if mode in ["film","logs"] or (not overlay.is_empty() and overlay[0].mode in ["film","logs"]):ask("skip")
			return
		"squad_help":
			if mode=="squad":
				push("guide")
				info_page=7 if desktop else 6
			return
		"smoke":
			if mode=="fight" and fight and fight.is_operation:fight.sim.toss_screen(0,cam)
			return
		"command":
			if mode=="fight" and fight and fight.is_operation:fight.sim.command()
			return
		"breach":interact();return
		"drag":
			if sneaking():fight.sim.take_body()
			return
		"crouch":
			if sneaking() and not fight.sim.haul.active() and (not fight.sim.alert or fight.sim._searching):
				fight.sim.wall.release(fight.sim)
				fight.sim.low=not fight.sim.low
			return
		"distract":
			if sneaking():fight.sim.toss(-cam.global_basis.z)
			return
		"retry":
			if mode=="pause":resume_game()
			if mode in ["fight","failed","result"] and fight:
				if fight.is_range:
					practice_range(range_home)
					return
				if fight.is_operation and mode=="result":
					run.patrol={}
					if convoy:
						run=Store.start(randi_range(8,16999999))
						enter(lookup.f14)
						return
				if fight.infiltrating and training and not screening:run.hot_from=-1
				if fight.is_yard and training and not screening:
					run.reader=-1;run.hides=[];run.incidents=0;run.bypassed=0;run.lap=.0
				var id_old:int=run.at
				enter(id_old)
			elif mode in ["result","work","failed"] and job:
				if mode=="result" or (job_id=="roofs" and training and not screening):
					run.lap=0.;run.deck=0;run.stage=0;run.falls=0;helped=false
				if not _load(beat.title,_retry_job):_retry_job()
			return
		"page_next":
			page=mini(hud.pages-1,page+1);return
		"page_prev":page=maxi(0,page-1);return
	if mode=="menu":
		match id:
			"start":
				_cue("ui")
				if has_run():resume()
				elif not shelf.slot.is_empty():ask("reset")
				else:fresh()
			"new":
				if not shelf.slot.is_empty():ask("reset")
				else:fresh()
			"operations":push("squad")
			"library":push("library");tab=0
			"range":practice_range()
			"chapters":push("library");tab=1
			"view":_replay(lookup["approach"])
	elif mode=="settings":
		if id.begins_with("pref_"):
			_set_pref(id.trim_prefix("pref_"),1)
			if shelf.prefs.sound:_cue("ui",.68)
		elif id in ["restore","backup"]:shelf.backup(id=="restore")
	elif mode=="squad":
		if id=="chain":practice_fight(Coast.FIRST,true)
		elif id.begins_with("op_"):practice_fight(int(id.trim_prefix("op_")))
	elif mode=="library":
		if id=="range":practice_range(false)
		elif id.begins_with("tab"):
			tab=int(id.right(1));page=0;hud.reset()
		elif id.begins_with("train_"):practice(id.trim_prefix("train_"))
		elif id.begins_with("op_"):practice_fight(int(id.trim_prefix("op_")))
		elif id.begins_with("jump_"):_replay(int(id.trim_prefix("jump_")))
	elif mode=="journal":
		if id.begins_with("clue_"):page=int(id.trim_prefix("clue_"))
	elif mode=="guide":
		if id.begins_with("guide_"):info_page=clampi(int(id.right(1)),0,7 if desktop else 6)
	elif mode=="choice" and id in ["pick0","pick1"]:
		run.choice=int(id.right(1));_next()
	elif mode=="brief" and id=="launch":work()
	elif mode=="film" and id=="next":
		if age>.19 and film.advance():_next()
	elif mode=="logs":
		if id=="swap":
			archive.switch()
			_cue("tick",.39)
		elif id=="inspect":
			archive.zoom()
			sound.hold(archive.expanded)
			hud.reset()
		elif archive.expanded:
			if id=="next" or id=="prev":archive.switch()
		elif id=="prev":_record_move(-1)
		elif id=="next":_record_move(1)
		elif id.begins_with("doc_"):open_file(int(id.trim_prefix("doc_")))
	elif mode=="passage":
		if id=="center":
			var goal:Vector3=passage.goal()-passage.pos
			passage.yaw=atan2(-goal.x,-goal.z);passage.pitch=.0
		else:passage.arms.press(id)
	elif mode in ["fight","walk"]:
		if id=="center":fight.recenter()
		elif id=="shoulder":fight.swap_shoulder()
		elif id=="target":fight.select_target()
		elif id!="aim":
			if id=="switch" and not fight.is_range:id="cycle"
			fight.sim.press(id)
	elif mode=="work":
		if id=="coach":
			if coach:manual()
			else:ask("coach")
		elif id=="hint":work_command("hint");first_tip="hint";guide_timer=6.
		elif job_id=="skiff" and id in ["attack","aim","swap"]:work_command(id)
		elif id in ["jump","run","center"] and job_id=="roofs":work_command(id)
		elif id=="sprint":
			controls.run_latch=not controls.run_latch
			if controls.run_latch:work_command("run")
			else:manual()
		elif id.begins_with("job_"):work_command(id.trim_prefix("job_"))
	
	elif mode=="credits" and id=="end" and age>.5:set_mode("complete")
	elif mode=="complete":
		if id=="view":_replay(lookup["approach"])
		elif id=="again":_replay(lookup["awake2"])
