## Single outdoor combat location. Only immutable batches and projection maps
## travel through the loading cache. A retry always gets a fresh map rig.
extends Node3D
const Exposure=preload("res://world/exposure.gd")
const Ops=preload("res://front/routes.gd")
const Kit=preload("res://world/fabric.gd")
const Bake=preload("res://front/field_light.gd")
const SkyShader=preload("res://front/field_sky.gdshader")
const Ink=preload("res://front/field_ink.gdshader")
const Surface=preload("res://front/field_surface.gdshader")
const Air=preload("res://front/field_weather.gd")
const AMBIENT:=.758
const PANELS:=[Vector2(5.2,5.2),Vector2(5.9,3.4),Vector2(2.24,1.73),Vector2(3.67,4.15),Vector2(2.67,2.64),Vector2(4.87,3.55),Vector2(2.42,3.86),Vector2(4.,5.8),Vector2(3.8,3.8)]
var plan:Dictionary
var quality:=1
var geography:Dictionary={}
var reduced:=false
var fixture_indices:=0
var _map:RefCounted
var _source:Script
var _index:int
var _mounted:Array[Node]=[]
var _events:Array=[]
var _steady:=false
var _clock:=.0
var _phase:=-1.
var _step:=-1
var _complete:=false
var _weather:Air
var _climate:String
var _env:Environment
var _sun:DirectionalLight3D
var _sky:ShaderMaterial
var _paint:ShaderMaterial
var _ink:ShaderMaterial
var _ground:ShaderMaterial
var _proxy:MeshInstance3D
var _shell:MeshInstance3D
var _detail:MeshInstance3D
var _lens:Camera3D
var _mirror:SubViewport
var _mirroring:=false
var _split:=false

func split_view(on:bool)->void:
	# A planar reflection belongs to one eye only. Share the local wet
	# material instead of drawing two more worlds behind the two operators.
	_split=on
	if on:
		_mirroring=false
		if _mirror:_mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_ground.set_shader_parameter("reflection",false)

static func geometry(index:int,tier:int=1,custom=null,arrival:int=-1)->Dictionary:
	var model=custom if custom else Ops.builder(index)
	var data:Dictionary=model.plan() if custom else Ops.plan(index)
	var kit:=Kit.new()
	kit.arrival=arrival
	if arrival>=0:data.arrival=arrival
	kit.configure(index-Ops.FIRST,tier)
	model.build(kit,data)
	return {"id":index,"kit":kit,"plan":data,"tier":tier}

static func survey(index:int,tier:int=1,custom=null,arrival:int=-1)->Dictionary:
	var result:=geometry(index,tier,custom,arrival)
	result.light=Bake.new().bake(result.plan,result.kit.lamps)
	return result

static func commit(destination:Dictionary,result:Dictionary)->void:
	var kit:Kit=result.kit
	destination.clear()
	destination.id=result.id
	destination.tier=result.tier
	destination.plan=result.plan
	destination.meshes=kit.bake()
	destination.lamps=kit.lamps
	destination.atlas=ImageTexture.create_from_image(result.light.image)
	destination.domain=result.light.domain
	destination.air=[]

func setup(index:int,tier:int=1,custom=null)->void:
	prepare_lights(index,tier,custom)
	mount_deck()
	mount_air()
	finish_deck()

func prepare_lights(index:int,tier:int,custom=null)->void:
	quality=clampi(tier,0,3)
	_index=index
	if custom:_source=custom.get_script()
	if custom or geography.get("id",-1)!=index or (geography.get("tier",1)==0)!=(quality==0):
		commit(geography,survey(index,quality,custom))
	plan=geography.plan
	_map=custom if custom else Ops.builder(index)
	_climate=plan.get("weather","rain" if plan.wet else "clear")
	_lighting(index-Ops.FIRST)

func finish_deck()->void:
	set_quality(quality)
	react(0,false)
	seek(.0)

func mount_deck()->void:
	var start:=get_child_count()
	Kit.mount(geography.meshes,self,_paint,_ink,true)
	_shell=get_node_or_null("Shell")
	_detail=get_node_or_null("Detail")
	fixture_indices=plan.get("surface_limit",0)
	if _map.has_method("animate"):_map.animate(self,plan,_paint,quality)
	# A world-space bounce lights the cast alone. Flashes can reach the field.
	for i in range(start,get_child_count()):
		var child:=get_child(i)
		_mounted.append(child)
		if child is MeshInstance3D:child.layers=2|(child.layers&16)

func mount_air()->void:
	_weather=Air.new()
	_weather.name="Weather"
	add_child(_weather)
	_mounted.append(_weather)
	_weather.start(_index,_climate,plan.get("slab",plan.bounds.grow(48.)),geography.lamps,quality,geography.air)

func _rebuild()->void:
	# Switching across battery mode changes tessellation and authored props.
	# Keep the same environment, floor, mirror and actor nodes throughout.
	var custom:RefCounted=_source.new() if _source else null
	commit(geography,survey(_index,quality,custom,int(plan.get("arrival",-1))))
	for child in _mounted:
		if is_instance_valid(child):child.free()
	_mounted.clear()
	_map=custom if custom else Ops.builder(_index)
	plan=geography.plan
	for surface in [_paint,_ground]:
		surface.set_shader_parameter("atlas",geography.atlas)
		surface.set_shader_parameter("domain",geography.domain)
	mount_deck()
	mount_air()
	_restore_controls()

func _material(shader:Shader,values:Dictionary)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=shader
	for key in values:m.set_shader_parameter(key,values[key])
	return m

func _lighting(site:int)->void:
	var grain:Texture2D=load("res://world/weave.png")
	var upper:=Color(plan.sky)
	var horizon:=Color(plan.horizon)
	var sun:=Color(plan.sun)
	var direction:Vector3=plan.sun_dir.normalized()
	var storm:=_climate=="storm"
	var haze:=horizon.lerp(upper,.234)
	var fill:=Color("8c99a8").lerp(upper,.24).lerp(horizon,.102)
	# The airport, causeway and stalls form one pre-dawn run. Register
	# floodlights to the survey direction instead of a second rising sun.
	var night:=site<4 or site==6
	var practical:=site==2
	if practical:fill=Color("827e79")
	var cloud:float={"storm":.98,"rain":.72,"drizzle":.65,"dust":.4,"snow":.78}.get(_climate,.24)
	_env=Environment.new()
	_env.background_mode=Environment.BG_COLOR
	_env.background_color=horizon
	_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color=Exposure.DECK.lerp(fill.lightened(.19),.35)
	_env.ambient_light_energy=AMBIENT
	Exposure.air(_env,haze,true,plan.fog)
	_sky=_material(SkyShader,{"cloud_atlas":preload("res://world/marine_clouds.png"),"zenith":upper,"horizon":horizon,
		"sun_dir":direction,"sun_color":sun*(.29 if night else .87),"cloud_cover":cloud,"floodlit":night})
	RenderingServer.frame_pre_draw.connect(_show_sky,CONNECT_ONE_SHOT)
	_sun=DirectionalLight3D.new()
	_sun.name="Sun"
	_sun.light_color=sun
	_sun.light_energy=1.04 if storm else 1.16
	_sun.shadow_bias=.035
	_sun.shadow_opacity=.84
	add_child(_sun)
	_sun.look_at(-direction,Vector3.UP)
	var common:={"sun_dir":direction,"sun_color":sun*(.55 if practical else .655 if night else .803),
		"fill":fill*(.758 if night else .856),"mist":haze,"fog":float(plan.fog)}
	_ink=_material(Ink,common.merged({"stencil":load("res://world/stencil.png")}))
	_ink.render_priority=-2
	common.merge({"grain":grain,"atlas":geography.atlas,"domain":geography.domain,
		"earth":Color(plan.ground),"sky":upper,"wet":.938 if plan.wet else .256 if practical else .072,"slabs":PANELS[site]})
	_paint=_material(Surface,common)
	_ground=_material(Surface,common.merged({"slab":true}))
	var area:Rect2=plan.get("slab",plan.bounds.grow(48.))
	var center:=area.get_center()
	var plane:=PlaneMesh.new()
	plane.size=area.size
	var ground:=MeshInstance3D.new()
	ground.name="Slab"
	ground.layers=2
	ground.position=Vector3(center.x,0.,center.y)
	ground.mesh=plane
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.material_override=_ground
	add_child(ground)

func _show_sky()->void:
	var dome:=Sky.new()
	dome.sky_material=_sky
	dome.process_mode=Sky.PROCESS_MODE_REALTIME
	dome.radiance_size=Sky.RADIANCE_SIZE_32
	_env.sky=dome
	_env.background_mode=Environment.BG_SKY

func environment()->Environment:
	return _env

func combat_key()->void:
	if has_node("ApronFill"):return
	# Most of the sun positions backlight the squad. A soft sidelight on
	# actor layer 1 keeps the gear, visor and rifle legible in silhouette.
	var warm:=_climate=="storm" or _index==16
	var reflected:=Color("ffead2") if warm else Color("dfedef")
	var side:=Vector3(-signf(plan.sun_dir.x),.12,.64)
	Exposure.side_light(self,"ApronFill",Exposure.SUBJECTS,side,reflected,.76 if warm else .684)

func _caster()->MeshInstance3D:
	var hull:=Kit.new()
	hull.layer=hull.background
	for b in plan.blocks:
		if b.get("movable",false):continue # Dynamic shadow only.
		var r:Rect2=b.rect
		var p:=r.get_center()
		hull.box(Vector3(p.x,b.h*.5,p.y),Vector3(r.size.x,b.h,r.size.y),Color.WHITE)
	var mask:=MeshInstance3D.new()
	mask.name="Proxy"
	mask.layers=2
	mask.mesh=hull.background.mesh()
	mask.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mask)
	return mask

func set_quality(tier:int)->void:
	quality=clampi(tier,0,3)
	_phase=-1.
	if not _sun:return
	if (geography.tier==0)!=(quality==0):_rebuild()
	_sun.shadow_enabled=quality>0
	_sun.light_cull_mask=(1 if quality==0 else 3)|2048|4096
	_sun.directional_shadow_max_distance=[25.,36.,56.,84.][quality]
	_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	if quality==2:_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if quality==3:_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_split_1=.119 if quality==3 else .323
	_sun.directional_shadow_split_2=.287
	_sun.directional_shadow_split_3=.575
	_sun.shadow_normal_bias=1.14 if quality==3 else 1.36
	_sun.directional_shadow_blend_splits=true
	if _shell:
		_shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if quality>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if quality==1 and not _proxy and not plan.blocks.is_empty():_proxy=_caster()
	if _proxy:_proxy.visible=quality==1
	if _detail:_detail.visible=quality>0
	for surface in [_paint,_ground]:
		surface.set_shader_parameter("range_end",_sun.directional_shadow_max_distance)
		surface.set_shader_parameter("low",quality==0)
		surface.set_shader_parameter("fine",quality==3)
	_sky.set_shader_parameter("quality",quality)
	_weather.set_quality(quality)
	if quality<2 or not plan.wet:
		_mirroring=false
		if _mirror:_mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_ground.set_shader_parameter("reflection",false)
	elif not _mirror and DisplayServer.get_name()!="headless":
		_mirror=SubViewport.new()
		_mirror.name="Puddles"
		_mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_mirror.gui_disable_input=true
		_mirror.handle_input_locally=false
		_mirror.positional_shadow_atlas_size=0
		add_child(_mirror)
		_mirror.world_3d=get_viewport().world_3d
		_lens=Camera3D.new()
		_lens.cull_mask=16
		_lens.far=250.
		_lens.environment=_env
		_mirror.add_child(_lens)
		_lens.current=true
		_ground.set_shader_parameter("mirror",_mirror.get_texture())
	if _step>=0:seek(_clock)

func _reflect(cam:Camera3D,phase:float)->void:
	var aspect:=clampf(cam.get_viewport().get_visible_rect().size.aspect(),.32,3.)
	var view:=cam.get_camera_transform()
	var b:=view.basis
	var spread:=tan(deg_to_rad(cam.fov*.5))
	if cam.keep_aspect==Camera3D.KEEP_WIDTH:spread/=aspect
	if -b.z.y-spread*(absf(b.y.y)+aspect*absf(b.x.y))>.0:return
	const FLIP:=Vector3(1.,-1.,1.)
	var reflected:=Transform3D(Basis(b.x*FLIP,-b.y*FLIP,b.z*FLIP),view.origin*FLIP)
	var side:=464 if quality==3 else 288
	var size:=Vector2i(side,roundi(side/aspect)) if aspect>1. else Vector2i(roundi(side*aspect),side)
	if _mirroring and phase==_phase and _mirror.size==size and _lens.global_transform==reflected and _lens.fov==cam.fov and _lens.keep_aspect==cam.keep_aspect:return
	if size!=_mirror.size:_mirror.size=size
	_lens.fov=cam.fov
	_lens.keep_aspect=cam.keep_aspect
	_lens.global_transform=reflected
	_mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	if not _mirroring:
		_mirroring=true
		_ground.set_shader_parameter("reflection",true)

func tick(dt:float)->void:
	seek(_clock+dt)

func react(step:int,complete:bool)->void:
	if step==_step and complete==_complete:return
	if step==0 and not complete:_events.clear()
	_step=step
	_complete=complete
	if not _map.has_method("react"):return
	_events.append([_clock,step,complete])
	if reduced and _index<20:_restore_controls()
	else:_map.react(step,complete)
	_phase=-1.

func _restore_controls()->void:
	if not _map.has_method("react") or _step<0:return
	# Replay only switch times, so rebuilding never restarts a door or a
	# braking antenna. With motion reduced, present the settled state.
	_map.react(0,false)
	if reduced and _index<20:
		if _map.has_method("seek"):_map.seek(.0)
		_map.react(_step,_complete)
	elif _map.has_method("seek"):
		for record in _events:
			_map.seek(record[0])
			_map.react(record[1],record[2])
	else:_map.react(_step,_complete)

func seek(t:float)->void:
	_clock=t
	if reduced!=_steady:
		_steady=reduced
		_restore_controls()
		_phase=-1.
	# Evacuations move vehicles on the same clock as the simulation.
	# Reduced motion still shows a truck clearing the road and the ferry
	# leaving port. The wind, camera drift and rain stay stationary.
	var convoy:=_index>=20
	var phase:=.0 if reduced else t
	if quality>=2 and not _split and _mirror and is_inside_tree():
		var cam:=get_viewport().get_camera_3d()
		if cam:_reflect(cam,phase)
	if reduced and convoy and _map.has_method("seek"):_map.seek(t)
	if phase==_phase:return
	_phase=phase
	if not (reduced and convoy) and _map.has_method("seek"):_map.seek(3.23 if reduced and _step>0 else phase)
	_weather.seek(t,reduced)
	_paint.set_shader_parameter("clock",phase)
	if plan.wet and quality>0:_ground.set_shader_parameter("clock",phase)
	if quality>=2:_sky.set_shader_parameter("drift",fmod(phase*.00071,1.))
	if _climate=="storm":
		var u:=fmod(phase,19.8)
		var power:=.46*(1.-smoothstep(.0,.121,absf(u-7.45)))+1.-smoothstep(.0,.188,absf(u-7.78))
		_sky.set_shader_parameter("flash",power)
		_paint.set_shader_parameter("flash",power)
		_ground.set_shader_parameter("flash",power)
		_env.ambient_light_energy=AMBIENT+.122*power
