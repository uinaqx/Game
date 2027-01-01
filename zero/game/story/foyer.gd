## One route ahead. CPU surveys never touch the scene tree. The live camera
## cannot see either rehearsal room, even if split-screen is enabled.
extends RefCounted
const Stage=preload("res://combat/stage.gd")
const Link=preload("res://world/link_walk.gd")
const Passage=preload("res://world/passage.gd")
const Parts=preload("res://world/passage_build.gd")
const Site=preload("res://world/location.gd")
const Routes=preload("res://front/routes.gd")
const BATCH:=[&"Shell",&"Print",&"Detail",&"Horizon"]
const Field=preload("res://front/field_scene.gd")
const JOBS:=["roofs","skiff","gondola","overwatch"]
const ACTIVITIES:={
	"roofs":preload("res://crossing/roofs.gd"),
	"skiff":preload("res://crossing/skiff.gd"),
	"gondola":preload("res://crossing/gondola.gd"),
	"overwatch":preload("res://crossing/overwatch.gd")
}
const STAIRS:=20
const PIER:=21

# Each port performs one tiny draw with the actual selected material,
# shadow, light and costume settings. No viewport texture readback.
class Preview:
	var port:SubViewport
	var camera:Camera3D
	var body
	var submitted:=false
	var submitted_frame:=-1
	var ready:=false

	func open(g,obj)->void:
		port=SubViewport.new()
		port.render_target_update_mode=SubViewport.UPDATE_DISABLED
		port.gui_disable_input=true
		port.handle_input_locally=false
		port.world_3d=World3D.new()
		port.process_mode=Node.PROCESS_MODE_DISABLED
		var screen:Vector2=g.cam.get_viewport().get_visible_rect().size
		port.size=Vector2i((screen*(176./maxf(1.,maxf(screen.x,screen.y)))).max(Vector2(24.,24.)))
		g.add_child(port)
		camera=Camera3D.new()
		port.add_child(camera)
		camera.near=.065
		camera.far=430.
		camera.fov=59.
		camera.current=true
		body=obj
		port.add_child(body)

	func submit()->void:
		if submitted:
			ready=DisplayServer.get_name()=="headless" or not RenderingServer.is_render_loop_enabled() or Engine.get_frames_drawn()>submitted_frame
			return
		submitted_frame=Engine.get_frames_drawn()
		port.render_target_update_mode=SubViewport.UPDATE_ONCE
		submitted=true

	func take(g):
		assert(ready and is_instance_valid(body))
		var node=body
		var env:=camera.environment
		var view:=camera.global_transform
		var fov:=camera.fov
		var near:=camera.near
		var far:=camera.far
		# Reflection views cache an explicit world. Move them while their
		# original scenario is still owned by the preview port. Releasing
		# the last reference before the renderer detaches can orphan its RID.
		for mirror in node.find_children("*","SubViewport",true,false):
			mirror.world_3d=g.get_viewport().world_3d
		node.reparent(g,false)
		g.cam.environment=env
		g.cam.near=near
		g.cam.far=far
		g.cam.projection=camera.projection
		g.cam.keep_aspect=camera.keep_aspect
		g.cam.size=camera.size
		g.cam.fov=fov
		g.cam.global_transform=view
		close()
		return node

	func close()->void:
		if is_instance_valid(port):port.free()
		body=null
		camera=null
		port=null
		submitted=false
		ready=false

var route:=-1
var site:=-1
var job:=""
var tier:=0
var low_motion:=false
var level:=1
var seed_no:=0
var alert:=false
var path:=Preview.new()
var room:=Preview.new()
var _entry:RefCounted
var _walk_worker:Thread
var _room_worker:Thread
var _parts:Dictionary={}
var _cache:Dictionary={}
var _web:=false
var _batch:=0
var _light:Field.Bake
var _rigged:=false
var _armed:=false
var _path_ready:=false
var _room_ready:=false
var _job_script:Script
var _walk_used:=false
var united:=false

static func _hot(g,way:int)->bool:
	return way in [6,8,9,10,13,14] and int(g.run.get("hot_from",-1))>=6

func matches(g,id:int,way:int,activity:String)->bool:
	return site==id and route==way and job==activity and tier==int(g.shelf.prefs.quality) and low_motion==bool(g.shelf.prefs.reduced) and level==int(g.shelf.prefs.difficulty) and seed_no==int(g.run.seed_no) and (_walk_used or alert==_hot(g,way))

func plan(g,id:int,way:int,activity:String,single_threaded:bool=false)->void:
	site=id
	route=way
	united=Link.JOINED.get(way,-9)==id or (way==13 and activity=="gondola")
	job=activity
	tier=g.shelf.prefs.quality
	low_motion=g.shelf.prefs.reduced
	level=g.shelf.prefs.difficulty
	seed_no=g.run.seed_no
	alert=_hot(g,way)
	_web=OS.has_feature("web") or single_threaded
	if way>=0:
		var build:Callable
		if way>=STAIRS:
			_entry=Parts.new(way==PIER,tier)
			build=_entry.prepare
		else:build=Link.survey.bind(way,tier,alert,united)
		if not _web:
			_walk_worker=Thread.new()
			if _walk_worker.start(build,Thread.PRIORITY_LOW)!=OK:_walk_worker=null
	else:_path_ready=true
	if site>=0:
		# In particular the two A07 shots can already own this location.
		# Copy the table only, never the mutable actors, lights or timers.
		if site<14 and g.film.geography.get("id",-1)==site and int(g.film.geography.get("arrival",-1))==(way if united else -1):
			_cache=g.film.geography.duplicate()
		elif not _web:
			_room_worker=Thread.new()
			if _room_worker.start(_survey.bind(site,tier,way if united else -1),Thread.PRIORITY_LOW)!=OK:_room_worker=null
	elif job!="":
		_job_script=ACTIVITIES[job]

static func _survey(id:int,quality:int,arrival:int=-1)->Dictionary:
	if id<Routes.FIRST:return Site.survey(id,arrival)
	return Field.survey(id,quality,null,arrival)

func _upload()->bool:
	if _cache.has("id"):return true
	if _parts.is_empty():
		if _room_worker:
			if _room_worker.is_alive():return false
			_parts=_room_worker.wait_to_finish()
			_room_worker=null
		elif site>=Routes.FIRST:
			_parts=Field.geometry(site,tier,null,route if united else -1)
			_light=Field.Bake.new()
			_light.begin(_parts.plan)
		else:_parts=_survey(site,tier,route if united else -1)
		_cache={"air":[],"meshes":{},"lamps":_parts.kit.lamps}
		return false
	if _light:
		if not _light.step(_parts.plan,_parts.kit.lamps,5):return false
		_parts.light=_light.finish()
		_light=null
		return false
	# Match Site.commit and Field.commit, one material batch per slice.
	if _batch<BATCH.size():
		var sheet=_parts.kit.components[_batch]
		if not sheet.points.is_empty():_cache.meshes[BATCH[_batch]]=sheet.mesh()
		_batch+=1
		return false
	if site>=Routes.FIRST:
		_cache.tier=tier
		_cache.plan=_parts.plan
		_cache.atlas=ImageTexture.create_from_image(_parts.light.image)
		_cache.domain=_parts.light.domain
	else:_cache.fixture_indices=_parts.indices
	_cache.id=site
	_cache.arrival=route if united else -1
	_parts.clear()
	return false

func _build_walk(g)->void:
	if path.submitted:
		path.submit()
		_path_ready=path.ready
		return
	if _walk_worker:
		if _walk_worker.is_alive():return
		_entry=_walk_worker.wait_to_finish()
		_walk_worker=null
	elif not _entry:
		_entry=Link.survey(route,tier,alert,united)
		return
	if _entry is Parts and not _entry.upload_one():return
	if route>=STAIRS:
		path.open(g,Passage.new())
		path.body.setup(path.camera,route==PIER,tier,low_motion,Callable(),false,g.run.weapon,_entry)
	else:
		path.open(g,Link.new())
		path.body.setup(path.camera,route,tier,low_motion,Callable(),g.run.weapon,alert,_entry)
	if united and route!=13:
		var f:Vector3=path.body.destination()
		path.camera.look_at_from_position(f+Vector3(1.,2.,6.3),f+Vector3.UP*1.33)
	_entry=null
	path.submit()

func _build_floor(g)->void:
	if not _upload():return
	if not room.body:
		room.open(g,Stage.new())
		room.body.geography=_cache
		room.body.begin_setup(room.camera,site,tier,low_motion,{})
		return
	if not _rigged:
		var state:Dictionary={"weapon":g.run.weapon} if site>=Routes.FIRST else {}
		_rigged=room.body.setup_step(site,level,state,seed_no,Callable())
		return
	var sim=room.body.sim
	if not _armed:
		if site>0:sim.equip(g.run.weapon)
		# A carried alarm changes the entry poses but does not get to fire
		# the combat music, play a warning or advance AI before arrival.
		if site>=6 and site<=11 and g.run.get("hot_from",-1)>=6 and g.run.hot_from<=site:
			sim.mobilize()
		room.body.visual(.0)
		_armed=true
	room.submit()

func _build_job(g)->void:
	if not room.body:
		room.open(g,_job_script.new())
		var activity=room.body
		activity.streaming=true
		activity.reduced=low_motion
		if job in ["skiff","gondola","overwatch"]:activity.difficulty=level
		if job=="gondola":activity.first_contact=g.run.get("hot_from",-1)<0
		activity.setup(room.camera,0,0,tier)
		return
	if room.body.build_step():room.submit()

func step(g)->void:
	if not _path_ready and (not _walk_worker or not _walk_worker.is_alive()):
		_build_walk(g)
		return
	if _room_ready:return
	if room.submitted:
		room.submit()
		_room_ready=room.ready
	elif site>=0:_build_floor(g)
	elif job!="":_build_job(g)
	else:_room_ready=true

func progress()->float:
	if ready():return 1.
	if not _path_ready:return .1
	if _rigged:return .94
	if room.body:return .62
	if _cache.has("id"):return .54
	if _parts.is_empty():return .14
	return .21+.32*_batch/BATCH.size()

func ready()->bool:
	return _path_ready and _room_ready

func take_walk(g):
	if not path.ready:return null
	var road=path.take(g)
	_walk_used=true
	road.camera=g.cam
	road._cue=g._cue
	road.arms.audio._view=g.cam
	road.arms.audio._send=g._cue
	if not united or route==13:road.arms.sim.equip(g.run.weapon)
	return road

func take_floor(g):
	var stage=room.take(g)
	var shared:Dictionary=g.film.geography
	shared.clear()
	shared.merge(_cache)
	stage.geography=shared
	stage.scene.geography=shared
	stage.take_camera(g.cam,g._cue)
	return stage

func take_job(g):
	var activity=room.take(g)
	if job=="roofs":
		activity.cam=g.cam
		activity.scene.camera=g.cam
		activity._update_view(.0,true)
	elif job=="skiff":
		activity._cam=g.cam
		activity.view._cam=g.cam
		activity.view._station._cam=g.cam
		activity.view.update(activity,.0)
	elif job=="overwatch":activity.set_camera(g.cam)
	elif job=="gondola":
		activity.camera=g.cam
		activity._view(.0)
	return activity

func close()->void:
	if _walk_worker:
		_walk_worker.wait_to_finish()
		_walk_worker=null
	if _room_worker:
		_room_worker.wait_to_finish()
		_room_worker=null
	_entry=null
	_light=null
	_parts.clear()
	_cache={}
	path.close()
	room.close()
