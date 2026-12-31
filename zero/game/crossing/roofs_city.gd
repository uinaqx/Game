## Dynamic section of the north pier. Geometry batches are culled in strips.
extends Node3D

const Route=preload("res://crossing/roofs_path.gd")
const Machine=preload("res://crossing/roofs_equipment.gd")
const Docks=preload("res://crossing/roofs_docks.gd")
const K=preload("res://crossing/roofs_mesh.gd")
const Finish=preload("res://crossing/roofs_slate.gdshader")
const Shower=preload("res://crossing/roofs_rain.gdshader")
const Haze=preload("res://crossing/roofs_haze.gdshader")
const SkyPaint=preload("res://crossing/roofs_sky.gdshader")
const Landing=preload("res://crossing/roofs_landing.gdshader")
const Fonts=preload("res://ui/body.otf")

var camera:Camera3D
var course:Route
var _quality:=1
var _prior:Environment
var _current:Environment
var _slate:ShaderMaterial
var _rain:ShaderMaterial
var _trains:Array[MeshInstance3D]=[]
var _hoists:Array[MeshInstance3D]=[]
var _doors:Array[MeshInstance3D]=[]
var _exit_sign:Label3D
var _entrance:=Vector3.ZERO
var _streaks:MeshInstance3D
var _rests:=PackedFloat32Array()
var _haze:ShaderMaterial
var _window:SubViewport
var _lens:Camera3D
var _reflection_paint:ShaderMaterial
var _stamp:=false
var _last_t:=-1.
var _reflection_height:=.0
const LENS_MASK:=1<<14
var _landing:MeshInstance3D
var _landing_mat:ShaderMaterial
var triangles:=0
var batches:=0

func _grit()->Texture2D:
	if ResourceLoader.exists("res://world/weave.png"):return load("res://world/weave.png")
	var r:=RandomNumberGenerator.new()
	r.seed=41706
	var bytes:=PackedByteArray()
	bytes.resize(128*128)
	for j in bytes.size():bytes[j]=r.randi()%256
	var image:=Image.create_from_data(128,128,false,Image.FORMAT_L8,bytes)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _contact_image()->Texture2D:
	# Project each footprint into an atlas on the underlying roof. The two
	# mip levels in the material give a contact core and a softer cast shadow.
	var density:=10 if _quality>=3 else (6 if _quality>0 else 4)
	var map:=Image.create_empty(36*density,320*density,false,Image.FORMAT_L8)
	map.fill(Color.BLACK)
	for body in course.props:
		var roof:=course.pieces[body.id]
		var limit:=Rect2i(roundi((roof.x0+18.)*density),roundi((roof.front+310.)*density),roundi(roof.width*density),roundi(roof.depth*density))
		var footprint:=Rect2i(roundi((body.x0+18.)*density),roundi((body.front+310.)*density),roundi(body.width*density),roundi(body.depth*density))
		var reach:=ceili((body.top-body.bottom)*density*1.12)
		for j in range(reach,-1,-1):
			var shadow:=Rect2i(footprint.position+Vector2i(-roundi(j*.8125),j),footprint.size)
			var strength:=1.-.697*float(j)/reach
			var clip:=limit.intersection(shadow.grow(1))
			if not clip.has_area():continue
			var shade:=Color(strength,strength,strength)
			if body.round_shape:
				var radius:=shadow.size.x*.5+1.
				var center:=shadow.get_center()
				for y in range(clip.position.y,clip.end.y):
					var height:=y-center.y
					var span:=roundi(sqrt(maxf(0.,radius*radius-height*height)))
					var line:=Rect2i(center.x-span,y,span*2,1).intersection(clip)
					if line.has_area():map.fill_rect(line,shade)
			else:
				map.fill_rect(clip,shade)
	map.generate_mipmaps()
	return ImageTexture.create_from_image(map)

func _glow(kit:Machine,city:Docks,texture:Texture2D)->void:
	var k:=K.new()
	for s in course.pieces:
		if s.type in [Route.HOIST,Route.TRUSS]:continue
		var q:Vector3=kit.lights_at[s.id]
		var warm:=kit.fixtures[s.id+1].w>0.
		var colour:=Color("e8c7a7cb") if warm else Color("cbdbd6bc")
		k.sprite(q+Vector3(.0,-.02,.173),colour,0,4.31)
		k.sprite(q+Vector3(.0,-.02,.173),Color("ead6bdd3") if warm else Color("dcece5de"),0,1.64)
		if _quality>0:k.sprite(q-Vector3.UP*.12,colour,2,2.11)
	for s in course.props:
		if s.type==Route.CABINET and _quality>0:
			k.sprite(s.center+Vector3.UP*.14,Color("c0c1bac1"),1,3.94)
			k.sprite(s.center+Vector3(0.,-.136,s.depth*.5+.096),Color("a1c1aede"),0,1.14)
		if s.type==Route.EXIT:
			for dx:float in [-1.,1.]:
				var q:=s.center+Vector3(2.78*dx,-.88,s.depth*.5+.216)
				k.sprite(q,Color("e8c8aec4"),0,3.43)
				k.sprite(q,Color("ead5bdc4"),2,2.43)
	if _quality>0:
		for span in city.quarter.halos:k.sprite(span[0],span[1],3,span[2])
		for vent in city.quarter.steam:k.sprite(vent,Color("c0cfc8b9"),4,9.3)
	_haze=ShaderMaterial.new()
	_haze.shader=Haze
	_haze.set_shader_parameter("grit",texture)
	_haze.render_priority=-2
	var node:=_model(k,"Lamps")
	node.material_override=_haze
	node.custom_aabb=AABB(Vector3(-38,-8,-349),Vector3(76.,64.,390.))

func step(p:Vector3,t:float,guard:bool=false)->void:
	if guard:
		_slate.set_shader_parameter("guard_step",Vector4(p.x,p.y,p.z,t))
		return
	_stamp=not _stamp
	_slate.set_shader_parameter("step_l" if _stamp else "step_r",Vector4(p.x,p.y,p.z,t))

func _mirror_start()->void:
	if _quality<2 or DisplayServer.get_name()=="headless":return
	# Capture the skyline, machinery, cranes and rolling stock. Wet
	# surfaces stay out of their own render target.
	_window=SubViewport.new()
	_window.name="Wet tarmac"
	_window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_window.gui_disable_input=true
	_window.handle_input_locally=false
	_window.positional_shadow_atlas_size=0
	add_child(_window)
	_window.world_3d=get_viewport().world_3d
	_lens=Camera3D.new()
	_lens.cull_mask=LENS_MASK
	_lens.environment=_current
	_lens.far=168.
	_window.add_child(_lens)
	_lens.current=true
	_slate.set_shader_parameter("skyglass",_window.get_texture())
	_slate.set_shader_parameter("mirrored",true)

func _reflect(t:float,level:float)->void:
	if not _lens:return
	var aspect:=clampf(camera.get_viewport().get_visible_rect().size.aspect(),.33,3.)
	var size:=512 if _quality>=3 else 320
	var extent:=Vector2i(size,roundi(size/aspect)) if aspect>1. else Vector2i(roundi(size*aspect),size)
	if _window.size!=extent:_window.size=extent
	_lens.keep_aspect=camera.keep_aspect
	_lens.fov=camera.fov
	if t<_last_t:_reflection_height=level
	else:_reflection_height=lerpf(_reflection_height,level,clampf((t-_last_t)*8.,0.,1.))
	_last_t=t
	var flip:=Vector3(1.,-1.,1.)
	var eye:=camera.global_position*flip+Vector3.UP*(2.*_reflection_height)
	_lens.look_at_from_position(eye,eye-camera.global_basis.z*flip,-camera.global_basis.y*flip)
	_window.render_target_update_mode=SubViewport.UPDATE_ONCE

func reflect_actor(avatar:Node3D)->void:
	# Include the moving rig in the wet-deck pass at the highest tier.
	for mesh in avatar.find_children("*","MeshInstance3D",true,false):
		mesh.set_layer_mask_value(15,_quality>=3)

func _mirror_mesh(node:MeshInstance3D)->void:
	if not _reflection_paint:return
	node.material_override=_reflection_paint
	node.layers=1|LENS_MASK

func _model(k:K,id:String,span:float=0.)->MeshInstance3D:
	var mi:=MeshInstance3D.new()
	mi.name=id
	mi.mesh=k.mesh()
	mi.material_override=_slate
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end=span
	batches+=1
	triangles+=k.ix.size()/3
	add_child(mi)
	return mi

func _sign(data:Array,backing:MeshInstance3D=null)->void:
	var stair:bool=data[1]=="消防梯"
	if not stair and not String(data[1]).is_valid_int():return
	var label:=Label3D.new()
	label.font=Fonts if stair else preload("res://ui/mono.ttf")
	if stair:_exit_sign=label
	label.font_size=57
	label.text=data[1]
	label.modulate=data[2]
	label.pixel_size=float(data[3])/57.
	label.outline_size=0
	label.shaded=true
	label.double_sided=false
	label.position=data[0]
	if backing:
		# The text and the supporting frontage must leave the view together.
		# Their pivots differ by up to half the length of a visibility strip.
		var bounds:=backing.get_aabb()
		bounds.position-=label.position
		label.custom_aabb=bounds
		label.visibility_range_end=backing.visibility_range_end
	else:
		label.visibility_range_end=data[4]
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)

func label_exit(story:bool)->void:
	if _exit_sign:
		_exit_sign.text="消防梯   05" if story else "05"
		_exit_sign.font=Fonts if story else preload("res://ui/mono.ttf")

func _spray()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=20478
	var k:=K.new()
	for i in (884 if _quality>1 else 486):
		var loc:=Vector3(rng.randf_range(-12.,12.),rng.randf_range(-8.,8.),rng.randf_range(-12.,12.))
		k.sprite(loc,Color.WHITE)
	_rain=ShaderMaterial.new()
	_rain.shader=Shower
	_streaks=_model(k,"Drizzle")
	_streaks.material_override=_rain
	_streaks.custom_aabb=AABB(Vector3(-76,-60,-388),Vector3(152,170,483))

func _sun(direction:Vector3,colour:Color,energy:float)->DirectionalLight3D:
	var lamp:=DirectionalLight3D.new()
	lamp.light_energy=energy
	lamp.light_color=colour
	lamp.light_specular=.73
	lamp.shadow_enabled=false
	add_child(lamp)
	lamp.look_at_from_position(direction,Vector3.ZERO,Vector3.UP)
	return lamp

func _sky()->void:
	var sky:=Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	var mat:=ShaderMaterial.new()
	mat.shader=SkyPaint
	mat.set_shader_parameter("cloud_atlas",preload("res://world/marine_clouds.png"))
	mat.set_shader_parameter("quality",_quality)
	sky.sky_material=mat
	_current.sky=sky
	_current.background_mode=Environment.BG_SKY

var _kit:Machine
var _port:Docks
var _texture:Texture2D
var _piece:=-2

func setup(cam:Camera3D,map:Route,quality:int)->void:
	begin(cam,map,quality)
	while not build_step():pass

func begin(cam:Camera3D,map:Route,quality:int)->void:
	camera=cam
	course=map
	_quality=quality
	_prior=camera.environment
	var texture:=_grit()
	_current=Environment.new()
	_current.background_mode=Environment.BG_COLOR
	_current.background_color=Color("687e7b")
	# A rapid retry can free the course before the first draw. Create the
	# radiance target only if this course will actually reach the renderer.
	RenderingServer.frame_pre_draw.connect(_sky,CONNECT_ONE_SHOT)
	_current.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_current.ambient_light_color=Color("acbab8")
	_current.ambient_light_energy=.76
	_current.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=_current
	_sun(Vector3(-.31,.75,1.),Color("dcebe3"),1.84)
	_sun(Vector3(.91,1.,-1.12),Color("f1d3b6"),3.25)
	var disc:=PlaneMesh.new()
	disc.size=Vector2(.901,.901)
	_landing=MeshInstance3D.new()
	_landing.mesh=disc
	_landing_mat=ShaderMaterial.new()
	_landing_mat.shader=Landing
	_landing.material_override=_landing_mat
	_landing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_landing.visible=false
	add_child(_landing)
	_slate=ShaderMaterial.new()
	_slate.shader=Finish
	_slate.set_shader_parameter("grit",texture)
	_slate.set_shader_parameter("detailed",quality>0)
	_slate.set_shader_parameter("ultra",quality>=3)
	_slate.set_shader_parameter("guard_step",Vector4(0.,0.,0.,-3.))
	_slate.set_shader_parameter("baked",_contact_image())
	_slate.set_shader_parameter("step_l",Vector4(0.,0.,0.,-3.))
	_slate.set_shader_parameter("step_r",Vector4(0.,0.,0.,-3.))
	if ResourceLoader.exists("res://world/stencil.png"):
		_slate.set_shader_parameter("printmap",load("res://world/stencil.png"))
	var city:=Docks.new(course,quality)
	var kit:=Machine.new(course,quality)
	_slate.set_shader_parameter("fixtures",kit.fixtures)
	_slate.set_shader_parameter("worklights",kit.worklights)
	if _quality>=2:
		_reflection_paint=_slate.duplicate()
		_mirror_start()
	_kit=kit
	_port=city
	_texture=texture

func build_step()->bool:
	var city:=_port
	var kit:=_kit
	var quality:=_quality
	var texture:=_texture
	var i:=_piece
	_piece+=1
	if i==-2:
		_mirror_mesh(_model(city.horizon(),"Bay"))
		return false
	if i<9:
		if quality==0 and i==-1:return false
		var start:=city.placards.size()
		var frontage:=_model(city.frontage(i),"Quay"+str(i+1),123. if quality else 87.)
		_mirror_mesh(frontage)
		for j in range(start,city.placards.size()):_sign(city.placards[j],frontage)
		return false
	if i<18:
		var id:=i-9
		if id==0 and quality>0:
			for p in course.pieces:
				if p.type==Route.HOIST:continue
				var h:=p.top-p.bottom
				city.quarter.shade.block(p.center-Vector3.UP*h*.5,Vector3(p.width,h,p.depth))
			city.quarter.shade.bake(_slate)
			if _reflection_paint:
				for field in ["pier_depth","pier_rect","pier_ray"]:
					_reflection_paint.set_shader_parameter(field,_slate.get_shader_parameter(field))
		var chunk:=K.new()
		var fine:=K.new()
		# Hardware has no wet-deck shader reads so the same faces can be
		# seen in the reflection pass without recursive texture sampling.
		var hardware:=K.new() if _quality>=2 else chunk
		for p in route_plates(id):
			if p.type==Route.HOIST:
				var lift:=K.new()
				kit.deck(lift,p,fine,hardware)
				# A quality change can rebuild the mesh during travel.
				_rests.append(p.center.x)
				_hoists.append(_model(lift,"Cradle"+str(p.id),93.))
			else:kit.deck(chunk,p,fine,hardware)
		for prop in course.props:
			if prop.id/3==id:kit.prop(hardware,prop,fine)
		if fine.p.size()>0:_model(fine,"Fittings"+str(id),43. if quality>=2 else 37.)
		var north:=_model(chunk,"North"+str(id),98. if quality else 81.)
		if _quality>=2 and hardware.p.size()>0:
			var fittings:=_model(hardware,"Plant"+str(id),north.visibility_range_end)
			var bounds:=north.get_aabb().merge(fittings.get_aabb())
			north.custom_aabb=bounds
			fittings.custom_aabb=bounds
			_mirror_mesh(fittings)
		return false
	_entrance=kit.entrance
	for side:float in [-1.,1.]:
		var door:=_model(kit.door(side),"Gate"+str(_doors.size()),64.)
		door.position=_entrance
		_doors.append(door)
	_glow(kit,city,texture)
	for label in kit.placards:_sign(label)
	if quality>0:
		_spray()
		var train:=city.train()
		for z in Docks.RAIL_Z:
			var car:=_model(train,"Shuttle"+str(_trains.size()),96.)
			_mirror_mesh(car)
			if not _trains.is_empty():car.rotation.y=PI
			_trains.append(car)
			car.position=Vector3(0.,-8.46,z)

	_kit=null
	_port=null
	return true

func route_plates(chunk:int)->Array[Route.Surface]:
	var plates:Array[Route.Surface]=[]
	for p in course.pieces:
		if p.id==25 and chunk==1 or p.id==26 and chunk==6 or p.id<=24 and p.id/3==chunk:
			plates.append(p)
	return plates

func indicate(prediction:Dictionary)->void:
	# A world-space, depth-tested forecast. Body and machinery can occlude it.
	_landing.visible=not prediction.is_empty()
	if _landing.visible:
		_landing.position=prediction.point
		_landing_mat.set_shader_parameter("safe",prediction.safe)

func entry(open:float)->void:
	var spread:=1.41*smoothstep(0.,1.,open)
	for i in _doors.size():_doors[i].position.x=_entrance.x+(2*i-1)*spread

func update(t:float,here:Vector3,guard:Vector3,at:int,reduced:bool)->void:
	_haze.set_shader_parameter("reduced",reduced)
	_haze.set_shader_parameter("clock",t)
	_slate.set_shader_parameter("obs",here)
	if _reflection_paint:
		_reflection_paint.set_shader_parameter("clock",t)
		_reflection_paint.set_shader_parameter("obs",here)
		_reflection_paint.set_shader_parameter("quarry",guard)
		_reflect(t,course.pieces[at].top)
	_slate.set_shader_parameter("quarry",guard)
	_slate.set_shader_parameter("clock",t)
	for i in _hoists.size():
		var p:=course.moving[i]
		_hoists[i].position.x=p.center.x-_rests[i]
	for i in _trains.size():
		var travel:=fposmod((t+float(i)*2.4)*14.+74.,197.)-96.
		_trains[i].position.x=travel if i==0 else -travel
	if _streaks:
		_streaks.visible=not reduced
		if _streaks.visible:
			_rain.set_shader_parameter("eye",camera.global_position)
			_rain.set_shader_parameter("clock",t)

func _exit_tree()->void:
	if is_instance_valid(camera) and camera.environment==_current:camera.environment=_prior
