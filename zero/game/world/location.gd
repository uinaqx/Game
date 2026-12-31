## The harbor, inspection yard and the six sectors on the other side of the lock.
## setup() creates only scene-local lighting. Caller owns the active camera.
extends Node3D
const Exposure=preload("res://world/exposure.gd")
const Layout=preload("res://world/layout.gd")
const Kit=preload("res://world/fabric.gd")
const Fixtures=preload("res://world/fixtures.gd")
const Quay=preload("res://world/quay.gd")
const Hall=preload("res://world/hall.gd")
const Inspection=preload("res://world/inspection.gd")
const Coating=preload("res://world/coating.gdshader")
const Ink=preload("res://world/stencil.gdshader")
const Pavement=preload("res://world/pavement.gdshader")
const Caster=preload("res://world/caster.gd")
const Air=preload("res://world/weather.gd")
const Overcast=preload("res://world/overcast.gdshader")
const GRAIN_PATH:="res://world/weave.png"
const STENCIL_PATH:="res://world/stencil.png"
const _YARD_SUN:=Exposure.YARD_KEY
const _YARD_MOOD:=["221e28","685862","6b616a","cedbd1","939d9d","727674"]
const _YARD_PRACTICALS:=["eac8ab","c6dbd0"]
const _SUN=Exposure.KEYS
# Zenith, reflected sky, haze, key, fill, paving aggregate.
# Each pass has its own adaptation level. Night rain, fluorescent warehouse,
# last light on the dock, pump well, wet colonnade and the radar room.
const _MOODS=[
	["151c21","535957","5b6260","f5ebd8","859096","656962"],
	["1f2522","879786","788170","f2ecd9","888a79","8c8778"],
	["383746","bc8f84","927877","fbc9af","8a858f","746e68"],
	["21221f","847761","8f7360","eed7c1","968778","746f65"],
	["181c24","515a64","626b78","dedfe6","8b91a0","636366"],
	["202826","767e72","64726e","ebece2","839088","7b8079"],
	# Morning haze, cold chain, lift shaft, lower works, clean wing, vault.
	["6a7a82","e1d9c8","c9c2b4","fff2dc","999c93","898579"],
	["3e4b52","b8cbcc","a7baba","e2ecf1","929fa6","9da09d"],
	["2f2929","877669","927869","f1d8ba","9b8c81","81746d"],
	["36433d","92a69d","8c9986","dee8d7","8e9e90","797d73"],
	["484742","b9baaf","a9a99c","fff7e6","a0a299","93938a"],
	["333339","a19a97","948d8b","f2e9de","97949a","8e8b86"]]
# The G/B probe channels are intensities. Assign matching lamp spectra to
# coating, ink and puddles so reflected practicals belong to this room.
const _PRACTICALS=[
	["f8d7b0","bfcec3"],["f8dfb5","c6d9bb"],["f3c1ac","c4c0c4"],
	["efbb95","ced4c0"],["f7decb","bcc5de"],["f8dcb6","aacda5"],
	["f3debf","c3cbc4"],["ebdfd6","c1d7de"],["f7d1b3","dbd6c2"],
	["f2dab7","c1d2b9"],["fce4cd","d0d9ce"],["f5d0bc","cecbd2"]]
const _WATER=[.86,.24,.57,.38,.87,.13,.57,.157,.22,.24,.18,.104]
var _hoist
var _environment:Environment
var _key:DirectionalLight3D
var _paint:ShaderMaterial
var _print:ShaderMaterial
var _ground:ShaderMaterial
var _sky:ShaderMaterial
var _reflection:SubViewport
var _mirror_live:=false
var _lens:Camera3D
var _clock:=0.
var _casters:Caster
var _detail:Node3D
var _inside:=false
var _yard:=false
var _phase:=-1.
var _id:=0
var _wet:=0.
var _weather:Air
var quality:=1
var reduced:=false
var plan:Dictionary={}
# Surveyed cover is the first run in Shell. Impacts only query these triangles.
var fixture_indices:=0
# One location per play session, shared across a cut, combat or retry.
# Keep only immutable mesh data. A fresh clock, materials and all dynamic
# objects are essential even when a shot reuses the same physical deck.
var geography:Dictionary={}

func _make(s:Shader,values:Dictionary)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=s
	for item in values:m.set_shader_parameter(item,values[item])
	return m

static func survey(index:int,arrival:int=-1)->Dictionary:
	var k:=Kit.new()
	k.arrival=arrival
	var layout:=Layout.map(index)
	if arrival>=0:
		layout.arrival=arrival
		layout.fenders=Layout.Rear.survey(layout)
	k.configure(0 if index==13 else index,1)
	Fixtures.new().build(k,layout)
	if index>=0 and index<6:
		k.layer=k.structure
		Layout.Outer.new().build(k,layout)
	var indices:=k.structure.idx.size()
	if index==13:Inspection.new().build(k,layout)
	elif index>=6 and layout.has("patrol"):
		k.layer=k.structure
		Layout.SECTORS[index-6].new().build(k,layout)
		indices=layout.get("surface_limit",indices)
	else:
		if index%6 in [1,3,5]:Hall.new().build(k,layout)
		else:Quay.new().build(k,layout)
	Layout.Rear.build(k,layout)
	return {"kit":k,"id":index,"indices":indices,"arrival":arrival}

static func commit(destination:Dictionary,result:Dictionary)->void:
	var k:Kit=result.kit
	destination.clear()
	destination.fixture_indices=result.indices
	destination.arrival=result.get("arrival",-1)
	destination.meshes=k.bake()
	destination.lamps=k.lamps
	destination.air=[]
	destination.id=result.id

func setup(index:int,tier:int=1)->void:
	prepare_lights(index,tier)
	mount_deck()
	mount_air()
	finish_deck()

func prepare_lights(index:int,tier:int)->void:
	# The inspection yard shares quay fittings, but never its survey or cache.
	_yard=index==13
	_id=0 if _yard else clampi(index,0,11)
	var site:=index if _yard else _id
	plan=Layout.map(site)
	quality=clampi(tier,0,3)
	_inside=_id in [1,3,5,7,8,9,10,11]
	_wet=.81 if _yard else _WATER[_id]
	_light()
	if geography.get("id",-1)!=site:
		commit(geography,survey(site))

func mount_deck()->void:
	var site:=13 if _yard else _id
	fixture_indices=geography.fixture_indices
	Kit.mount(geography.meshes,self,_paint,_print,true)
	if site==6:_hoist=preload("res://world/lockport.gd").sea(self)
	elif site==8:_hoist=preload("res://world/shaft_atrium.gd").rig(self)
	if site==9:preload("res://world/cistern.gd").leaks(self)
	if site==11:preload("res://world/innerlab.gd").shuttle(self)
	_wet_highlights(geography.lamps)
	# Mask 1 belongs to moving subjects. A camera fill can leave the scenery
	# alone while an impact flash (mask 3) reaches both surfaces and clothes.
	for node in get_children():
		if node is MeshInstance3D:node.layers=2|(node.layers & 16)

func mount_air()->void:
	var site:=13 if _yard else _id
	_weather=Air.new()
	_weather.name="Rain" if _id in [0,4] else "Air"
	add_child(_weather)
	_weather.setup(site,geography.lamps,quality,geography.air)

func finish_deck()->void:
	_detail=get_node_or_null("Detail") as Node3D
	set_quality(quality)
	seek(0.)

# The brightest practicals supply a narrow specular lobe on damp aggregate.
# Store world space, so highlights stay registered to their lamp as we move.
func _wet_highlights(lamps:Array)->void:
	var accents:=PackedVector4Array()
	var scores:=PackedFloat32Array()
	accents.resize(8)
	scores.resize(8)
	var start:float=-53. if _yard else plan.bounds.position.y-3. if _id>=6 else -29.
	var span:=(12.-start)*.25
	for lamp in lamps:
		var p:Vector3=lamp[0]
		var radius:float=lamp[2]
		if p.y<.61 or p.y>11.5 or absf(p.x)>15.7 or p.z<start or p.z>start+span*4.:continue
		var slot:=clampi(floori((p.z-start)/span),0,3)*2+int(p.x>0.)
		var weight:=radius/(1.+.066*absf(p.x)+.046*p.y)
		if weight<=scores[slot]:continue
		var tone:Color=Color(lamp[1]) if lamp[1] is String else lamp[1]
		scores[slot]=weight
		accents[slot]=Vector4(p.x,p.y,p.z,radius*(1. if tone.r>tone.b else -1.))
	_ground.set_shader_parameter("practicals",accents)

func environment()->Environment:
	return _environment

func _show_sky()->void:
	var dome:=Sky.new()
	dome.sky_material=_sky
	dome.process_mode=Sky.PROCESS_MODE_REALTIME
	dome.radiance_size=Sky.RADIANCE_SIZE_32
	_environment.sky=dome
	_environment.background_mode=Environment.BG_SKY

func _light()->void:
	var grain:Texture2D=load(GRAIN_PATH)
	var hues:Array=(_YARD_MOOD if _yard else _MOODS[_id]).map(func(v):return Color(v))
	var practicals:Array=_YARD_PRACTICALS if _yard else _PRACTICALS[_id]
	var dir:Vector3=(_YARD_SUN if _yard else _SUN[_id]).normalized()
	_environment=Environment.new()
	_environment.background_mode=Environment.BG_COLOR
	_environment.background_color=hues[1]
	_sky=_make(Overcast,{"upper":hues[0],"air":hues[1],"sun":dir,"key":hues[3]*(.229 if _id<6 else .557),"cloud_atlas":preload("res://world/marine_clouds.png")})
	RenderingServer.frame_pre_draw.connect(_show_sky,CONNECT_ONE_SHOT)
	_environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color=hues[4].lightened(.22)
	_environment.ambient_light_energy=.79 if _inside else .84
	Exposure.air(_environment,hues[2],not _inside,.0045 if _inside else .007)
	_key=DirectionalLight3D.new()
	_key.name="Key"
	_key.light_color=hues[3]
	_key.light_energy=1.03 if _id>5 else .94
	_key.shadow_bias=.031
	_key.shadow_normal_bias=1.37
	_key.shadow_opacity=.84
	add_child(_key)
	_key.look_at(-dir,Vector3.UP)
	var tone:float=.74 if _id<6 else .84
	var scale:=.64 if _inside else .78
	if _id==6:scale=.988
	if _inside and _id>=6:scale=.61
	if _yard:
		tone=.852
		scale=.64
	# Each deck owns a floor map and a stack of lighting probes.
	# The long interior layouts and the inspection yard span 64 metres.
	var interior_map:="res://world/light_%d.png"%_id
	var atlas:=Vector4(54.,640.,128.,1152.) if _yard or _id>=6 else Vector4(30.,480.,96.,864.)
	var lightmap:Texture2D=load("res://world/inspection.png" if _yard or not ResourceLoader.exists(interior_map) else interior_map)
	var gain:=1.173 if _yard else 1.
	var common:={"work_light":Color(practicals[0])*gain,"tube_light":Color(practicals[1])*gain,"atlas":atlas,
		"weave":grain,"wet":_wet,"key_dir":dir,"key_color":hues[3]*scale,"shade_color":hues[4]*tone,
		"mist":hues[2],"falloff":.014 if _yard else (.012 if _inside else .019),"interior":_inside}
	_paint=_make(Coating,common.merged({"horizon_tint":hues[1],"bounce_map":lightmap,"morning":_id>=6}))
	_print=_make(Ink,{"work_light":common.work_light,"tube_light":common.tube_light,
		"stencil":load(STENCIL_PATH),"bounce_map":lightmap,"atlas":atlas,
		"key_dir":dir,"key_color":common.key_color,"shade_color":common.shade_color,
		"mist":hues[2],"falloff":common.falloff})
	_print.render_priority=-2
	_ground=_make(Pavement,common.merged({"reflections":false,"bed_color":hues[5],"deck":_id%6,
		"lightmap":lightmap,"morning":_id>=6}))
	var floor_node:=MeshInstance3D.new()
	if not plan.get("holes",[]).is_empty():
		floor_node.mesh=_deck(plan.holes)
	else:
		var slab:=PlaneMesh.new()
		slab.size=Vector2(32,64. if _id>=6 else atlas.z*.5)
		floor_node.mesh=slab
		floor_node.position=Vector3(0,0,slab.size.y*.5-(54. if _id>=6 else atlas.x))
	floor_node.material_override=_ground
	floor_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_node.name="Slab"
	add_child(floor_node)

# Cut around actual water and open lift shafts. World-space pavement UVs
# keep the material continuous across slabs, including narrow bridges.
static func _deck(holes:Array)->ArrayMesh:
	var xs:=[-16.,16.]
	var zs:=[-54.,10.]
	for hole:Rect2 in holes:
		for x in [hole.position.x,hole.end.x]:
			if not xs.has(x):xs.append(x)
		for z in [hole.position.y,hole.end.y]:
			if not zs.has(z):zs.append(z)
	xs.sort();zs.sort()
	var kit:=Kit.new()
	for a in xs.size()-1:
		for b in zs.size()-1:
			var center:=Vector2((xs[a]+xs[a+1])*.5,(zs[b]+zs[b+1])*.5)
			var cut:=false
			for hole:Rect2 in holes:
				if hole.has_point(center):cut=true;break
			if not cut:
				kit.face(Vector3(center.x,.0,center.y),Vector3.RIGHT*(xs[a+1]-xs[a]),
					Vector3.FORWARD*(zs[b+1]-zs[b]),Color.WHITE)
	return kit.structure.mesh()

func set_quality(tier:int)->void:
	quality=clampi(tier,0,3)
	if not is_instance_valid(_key):return
	_phase=-1.
	_key.shadow_enabled=quality>0
	# Without a shadow map the surface shaders already integrate the sun.
	# Keep it for the cast, while omitting its redundant directional pass.
	_key.light_cull_mask=1 if quality==0 else 3
	_key.directional_shadow_max_distance=[26.,26.,40.,52.][quality]
	_key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	# Short first cascade for shoulder shots, without sacrificing the far
	# shutters once the player has backed up across the entire landing.
	if quality==3:_key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_key.directional_shadow_split_1=.145 if quality==3 else .38
	_key.directional_shadow_split_2=.347
	_key.directional_shadow_split_3=.642
	_key.shadow_normal_bias=1.01 if quality==3 else 1.37
	_sky.set_shader_parameter("quality",quality)
	_key.directional_shadow_blend_splits=true
	if quality==1 and _casters==null:
		_casters=Caster.new()
		_casters.name="Silhouettes"
		# Preserve the surveyed silhouettes, excluding the old quay's van
		# and gantry from the inspection yard.
		_casters.setup(plan.merged({"deck":-1},true) if _yard or _id>=6 else plan)
		add_child(_casters)
	if _casters:_casters.visible=quality==1
	var shell:=get_node_or_null("Shell") as MeshInstance3D
	if shell:shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if quality>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_print.set_shader_parameter("shadows",quality>0)
	for material in [_paint,_ground]:
		material.set_shader_parameter("shadows",quality>0)
		material.set_shader_parameter("budget",quality==0)
		material.set_shader_parameter("fine_light",quality==3)
	if _detail:_detail.visible=quality>0
	if _weather:_weather.set_quality(quality)
	if quality<2 or (_inside and quality<3):
		if _reflection:_reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_mirror_live=false
		_ground.set_shader_parameter("reflections",false)
	elif not _reflection and DisplayServer.get_name()!="headless":
		_reflection=SubViewport.new()
		_reflection.name="Wet floor"
		_reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_reflection.gui_disable_input=true
		_reflection.handle_input_locally=false
		_reflection.positional_shadow_atlas_size=0
		add_child(_reflection)
		_reflection.world_3d=get_viewport().world_3d
		_lens=Camera3D.new()
		_lens.cull_mask=16
		_lens.far=145.
		_lens.environment=_environment
		_reflection.add_child(_lens)
		_lens.current=true
		_ground.set_shader_parameter("glass",_reflection.get_texture())

func tick(dt:float)->void:
	seek(_clock+dt)

func _reflect(cam:Camera3D,phase:float)->void:
	var vp:=cam.get_viewport().get_visible_rect().size
	var aspect:=clampf(vp.aspect(),.32,3.)
	var view:=cam.get_camera_transform()
	# Test the complete rectangular slab against the lower frustum plane.
	# Close-ups looking over the parapet can skip the second scene render.
	var spread:=tan(deg_to_rad(cam.fov*.5))
	if cam.keep_aspect==Camera3D.KEEP_WIDTH:spread/=aspect
	var b:=view.basis
	var lowest:=-b.z.y-spread*(absf(b.y.y)+aspect*absf(b.x.y))
	if view.origin.y>.0 and lowest>.0:return
	var lower:=b.y-b.z*spread
	var deep:=_yard or _id>=6
	var center:=Vector3(.0,.0,-22. if deep else -6.)
	var reach:=absf(lower.x)*16.+absf(lower.z)*(32. if deep else 24.)
	if lower.dot(center-view.origin)+reach< -.01:return
	# Reflect the whole camera basis, including cinematic roll. Flipping
	# the vertical axis restores handedness and pairs with the texture flip.
	const MIRROR:=Vector3(1.,-1.,1.)
	var reflected:=Transform3D(Basis(b.x*MIRROR,-b.y*MIRROR,b.z*MIRROR),view.origin*MIRROR)
	var size:=544 if quality==3 else 320
	var extent:=Vector2i(size,roundi(size/aspect)) if aspect>1. else Vector2i(roundi(aspect*size),size)
	if _mirror_live and _phase==phase and _reflection.size==extent and _lens.fov==cam.fov and _lens.keep_aspect==cam.keep_aspect and _lens.global_transform==reflected:
		return
	if extent!=_reflection.size:_reflection.size=extent
	_lens.fov=cam.fov
	_lens.keep_aspect=cam.keep_aspect
	_lens.global_transform=reflected
	_reflection.render_target_update_mode=SubViewport.UPDATE_ONCE
	if not _mirror_live:
		_mirror_live=true
		_ground.set_shader_parameter("reflections",true)

func seek(t:float)->void:
	if _hoist:_hoist.seek(t,reduced)
	_clock=t
	var phase:=0. if reduced else _clock
	if _reflection and quality>=(3 if _inside else 2) and is_inside_tree():
		var cam:=get_viewport().get_camera_3d()
		if cam:_reflect(cam,phase)
	if _weather:_weather.seek(t,reduced)
	if _paint:
		if phase==_phase:return
		_phase=phase
		_paint.set_shader_parameter("clock",phase)
		if quality>0 and _wet>.74:_ground.set_shader_parameter("clock",phase)
		if _sky and not _inside and quality>=2:_sky.set_shader_parameter("drift",fmod(phase*.00072,1.))

## Optional, deliberately separate from dramatic lighting in shots/field.
## Keep actors readable against bright bulkheads. One broad fill from the
## loading gate in the halls, two localized practicals on the night walkways.
## All three use the actor mask and leave the static light field unchanged.
func combat_key()->void:
	if has_node("PortFill") or has_node("GateBounce"):return
	if not _id in [0,2,4]:
		_environment.ambient_light_energy=Exposure.WALK_ENERGY
		_environment.ambient_light_color=_environment.ambient_light_color.lerp(Exposure.INDOOR if _inside else Exposure.DECK,.5)
		var source:=Vector3(-signf(_SUN[_id].x),.19,.69)
		Exposure.side_light(self,"GateBounce",1,source,Color("e4e8dc") if _id==6 else Color("f5e9dc"),.63 if _id==6 else .52)
		return
	_environment.ambient_light_energy=.814
	_key.light_energy=.644
	if _id==0 and not _yard:_key.light_color=Color("f9d9be")
	for i in 2:
		var lamp:=OmniLight3D.new()
		lamp.name="PortFill" if i==0 else "RearFill"
		lamp.light_cull_mask=1
		# Lift the shoulder facing the entry camera. A weaker warm counter
		# light keeps the face below clipping when the player turns around.
		lamp.light_color=Color("e0e6df") if i==0 else Color("f2d6bc")
		lamp.light_energy=4.25 if i==0 else 2.86
		lamp.light_specular=.41
		lamp.omni_attenuation=.407
		lamp.omni_range=19.2
		lamp.position=Vector3(-5.46,4.7,6.71) if i==0 else Vector3(5.3,4.43,-10.96)
		if _yard:
			# Low, wide fill for both halves of the much longer night shift.
			lamp.position.z=-6.24 if i==0 else -36.58
			lamp.omni_range=25.8
			lamp.light_energy=3.27 if i==0 else 2.91
		add_child(lamp)
