## Geometry, camera, contact pose and rendering read the same canal spline.
## No background clock: pause and replay freeze every moving component.
extends Node3D
const Works=preload("res://crossing/skiff_works.gd")
const Port=preload("res://crossing/skiff_port.gd")
const RHIB=preload("res://crossing/skiff_rhib.gd")
const Enamel=preload("res://crossing/skiff_enamel.gdshader")
const Paint=preload("res://crossing/skiff_paint.gdshader")
const SkyPaint=preload("res://crossing/skiff_sky.gdshader")
const Ripples=preload("res://crossing/skiff_water.gdshader")
const Glints=preload("res://crossing/skiff_halo.gd")
const GlintShader=preload("res://crossing/skiff_glint.gdshader")
const Droplets=preload("res://crossing/skiff_spray.gdshader")
const END:=1106.
const THRESHOLD:=829.
const IDLE:=Vector3(0.,1.169,.327)
# Left / right berth types. Keep the lifting apron clear for the crane
# legs and the watch towers, and avoid adjacent copies of a numbered shed.
const OUTER:=[
	[4,1,6,7,3,2,5,1,4,0,7,3,2,5,6,1,4,2,7,0],
	[2,4,3,0,5,6,1,7,2,3,4,0,6,1,5,2,3,7,1,4]]
const INNER:=[[6,3,2,7,4,5,1,6,0,2,7],[1,4,5,3,1,7,6,4,2,5,0]]
const BEACON:=[Color("77e5c4"),Color("ffab46"),Color("7acbf7"),Color("77e5c4")]

const Waterway=preload("res://crossing/skiff_waterway.gd")
const Station=preload("res://crossing/deck_view.gd")
var ready_to_run:=false
var _batch:=0
var _station:Station
var _kit:Port
var _quay:=[[],[]]
var _ridge:=[[],[]]
var _wall:=[[],[]]
var _ceiling:=[]
var _industry:=[]

class Prop:
	var s:float
	var distance:float
	var node:MeshInstance3D
	var near_mesh:Mesh
	var far_mesh:Mesh

var _rays:=ShaderMaterial.new()
var _glow:=ShaderMaterial.new()
var _finish:=ShaderMaterial.new()
var _paint:=ShaderMaterial.new()
var _channel:=Waterway.new()
var _water:=ShaderMaterial.new()
var _splashes:=ShaderMaterial.new()
var _clouds:=ShaderMaterial.new()
var _baffle:MeshInstance3D
var _sky:MeshInstance3D
var _sea:MeshInstance3D
var _sun:DirectionalLight3D
var _hull:MeshInstance3D
var _wheel:MeshInstance3D
var _operator:MeshInstance3D
var _head:MeshInstance3D
var _spray:MeshInstance3D
var _train:MeshInstance3D
var _fans:Array[MeshInstance3D]=[]
var _spill:=ShaderMaterial.new()
var _intake_hook:MeshInstance3D
var _flood:MeshInstance3D
var _shutter:MeshInstance3D
var _plank:MeshInstance3D
var _leaves:Array[MeshInstance3D]=[]
var _cam:Camera3D
var _quality:=1
var _attitude:=0.
var _limbs:Array=[]
var _hooks:Array[MeshInstance3D]=[]
var _rotors:Array[MeshInstance3D]=[]
var _booms:Array[MeshInstance3D]=[]
var _ships:Array[MeshInstance3D]=[]
var _gulls:Array[MeshInstance3D]=[]
var _focus:=Vector3.ZERO
var _smooth:=0.
var _time:=0.
var _ratio:=.0
var _props:Array[Prop]=[]
var _district:=-1000

static func center(s:float) -> float:
	return 19.*sin(s*.0188)+11.*sin(s*.0094)

static func heading(s:float) -> float:
	return -atan(.3572*cos(s*.0188)+.1034*cos(s*.0094))

static func path(s:float,x:float=.0,h:float=.0) ->Vector3:
	return Vector3(center(s),h,-s)+Vector3(x,0,0).rotated(Vector3.UP,heading(s))

static func frame(s:float,x:float=.0,h:float=.0) ->Transform3D:
	return Transform3D(Basis(Vector3.UP,heading(s)),path(s,x,h))

func _item(parent:Node3D,asset:Mesh,at:Vector3=Vector3.ZERO,shadow:bool=true,material:ShaderMaterial=null)->MeshInstance3D:
	var inst:=MeshInstance3D.new()
	inst.mesh=asset
	inst.material_override=material if material!=null else (_finish if parent==_hull or parent==_operator else _paint)
	inst.position=at
	if shadow and _quality>0:inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	else:inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst

func _place(mesh:Mesh,s:float,x:float,elevation:float=.0,angle:float=.0,dist:float=143.,lod:Mesh=null,shadow:bool=true)->MeshInstance3D:
	var inst:=_item(self,mesh,path(s,x,elevation),shadow)
	inst.rotation.y=heading(s)+angle
	var p:=Prop.new()
	p.s=s
	p.distance=dist
	p.node=inst
	p.near_mesh=mesh
	p.far_mesh=lod
	_props.append(p)
	return inst

func _glints(parent:Node3D,asset:Mesh)->void:
	var halos:=_item(parent,asset,Vector3.ZERO,false,_glow)
	halos.extra_cull_margin=3.46

func _shore(kit:Port)->void:
	var works:=Works.new(_quality)
	var lamps:=Glints.new()
	var bore_lamps:=Glints.new()
	var shafts:=Glints.new()
	var quay:=_quay
	var ridge:=_ridge
	var wall:=_wall
	var ceiling:=_ceiling
	var industry:=_industry
	var crane:=kit.crane()
	var trolley:=kit.trolley()
	var turbine:=kit.turbine()
	var blade:=kit.rotor()
	var tower:=kit.watchtower()
	var radio:=kit.aerial()
	var mast:=kit.floodlight()
	var max_dist:float=[124.,163.,215.,254.][_quality]
	for i in range(-2,53):
		var s:=i*16.
		for j in [-1.,1.]:
			var right:=int(j>0.)
			var a:=PI if right==0 else .0
			if s<312. or s>659.:
				var gantry:=i in [3,13,46] if right else i in [7,17,44,50]
				var variant:int=OUTER[right][posmod(i,20)] if i<20 else INNER[right][i-42]
				if gantry:variant=posmod(i,3)
				var edge:float=14.55*j
				var dockframe:=frame(s,edge)
				dockframe.basis=Basis(Vector3.UP,heading(s)+a)
				for z in [-5.229,5.229]:
					lamps.put(dockframe*Vector3(-.56,2.447,z),Vector2(1.77,1.32),Color("ff9d438b"))
				if variant>=3 and variant<7:
					lamps.put(dockframe*Vector3(3.091,8.023,.876),Vector2(3.831,1.5),Color("ffc8897d"))
				_place(quay[0][variant],s,edge,0.,a,max_dist,quay[1][variant])
				if gantry:
					var dock:=_place(crane,s,edge,.0,a,max_dist+37.)
					_hooks.append(_item(dock,trolley,Vector3(-11.,13.496,.0),false))
					if i==50:_intake_hook=_hooks[-1]
				elif posmod(i*7+right*3,6)==4:
					_place(mast,s,16.191*j,2.78,a,max_dist,null,false)
			elif (right and (i<23 or (i>=30 and i<35))) or (not right and (i<27 or i>35)):
				var k:=posmod(i+right,3)
				var bank:float=j*(21.1+sin(i*.411)*1.814)
				_place(ridge[0][k],s,bank,.0,a,max_dist,ridge[1][k])
			if i%3==1 and s<769. and (s<313. or s>676. or right==0):
				var dist:=45.+sin(i*1.75+j)*3.1+11.*float(s>315. and s<675.)
				_place(industry[posmod(i+2*right,4)],s,j*dist,-.53,a,max_dist+62.,null,false)
			if i%4==3 and s<763. and (s<321. or s>675.):
				var far:=_place(industry[2+posmod(i+right,2)],s,78.*j,-.79,a,max_dist+85.,null,false)
				far.scale=Vector3(1.51,.862+.37*cos(i),2.)
	var bearings:=_place(kit.bearings(),32.,.0)
	var leaf:=kit.lift()
	for side:float in [-1.,1.]:
		_leaves.append(_item(bearings,leaf,Vector3(side*13.33,1.973,-3.34)))
		lamps.put(bearings.transform*Vector3(13.665*side,5.309,.794),Vector2(2.431,1.819),Color("ffd289ac"))
	for k in [[416.,32.],[496.,-36.],[613.,37.]]:
		var s:float=k[0]
		var x:float=k[1]
		var ship:=_place(kit.freighter(_quality>0,_ships.size()),s,x,.0,.0 if x>0. else PI,max_dist+73.)
		_water.set_shader_parameter("berth_"+str(_ships.size()),Vector4(ship.position.x,ship.position.z,cos(ship.rotation.y),sin(ship.rotation.y)))
		_ships.append(ship)
	for i in range(5):
		var s:=302.+77.*i-(31. if i==3 else .0)
		var x:=(-1. if i%2==0 else 1.)*(55.132+5.54*sin(i*.71))
		var fan:=_place(turbine,s,x,.0,-.47*x/52.,max_dist+61.,null,false)
		_rotors.append(_item(fan,blade,Vector3(.0,25.78,2.69),false))
	for k in [[83.,-28.],[241.,28.],[313.,-28.],[624.,25.],[771.,-28.]]:
		var s:float=k[0]
		var x:float=k[1]
		var post:=_place(tower,s,x,.0,0.,max_dist+41.)
		_booms.append(_item(post,radio,Vector3(.0,18.914,.0),false))
	_place(works.sluice(),544.,.0,.0,.0,max_dist+74.)
	for side:float in [-1.,1.]:
		lamps.put(frame(544.)*Vector3(side*13.45,9.38,4.391),Vector2(3.46,2.33),Color("ffe5b68e"))
	_place(kit.causeway(),544.,.0,.0,-heading(544.),288.,null,false)
	if _quality>0:
		var flock:=kit.flock()
		for s in [423.,586.]:_gulls.append(_place(flock,s,.0,10.8,.0,131.,null,false))
		_place(kit.tug(),462.,33.,.0,-.47,132.,null,false)
	for j in range(-3,4):
		var post:=frame(THRESHOLD)*Vector3(j*3.84,14.122,3.124)
		lamps.put(post,Vector2(3.1,2.531),Color("ffd1a3b8"))
	for j in [-1.,1.]:
		for i in 5:
			var mark:=frame(THRESHOLD)*Vector3(j*13.817,1.932+3.216*i,3.556)
			lamps.put(mark,Vector2(2.152,2.763),Color("ffa858b8"))
	_glints(self,lamps.mesh())
	for i in 3:
		var distance:=THRESHOLD+57.+i*80.
		var head:=frame(distance)
		_place(kit.manifold(i),distance,.0,.0,.0,max_dist+35.,null,false)
		for side:float in [-1.,1.]:
			var at:=head*Vector3(8.614*side,12.671,.726)
			bore_lamps.put(at,Vector2(5.64,2.18),Color("fff1cca3"))
			bore_lamps.put(head*Vector3(side*9.845,13.801,1.618),Vector2(1.91,1.813),Color("ff50379b"))
			var foot:=head*Vector3(side*5.2,.3,1.671)
			shafts.shaft(at,foot,head.basis.x,Vector2(1.824,6.831),Color("faefd451"))
			if _quality>=2:
				shafts.shaft(at-head.basis.z*.784,foot-head.basis.z*2.431,head.basis.x,Vector2(1.13,4.922),Color("fff6dc25"))
	var deck:=_place(kit.viaduct(),181.,.0,.0,.0,max_dist+37.)
	_train=_item(deck,kit.convoy(),Vector3(.0,11.776,.0),false)
	var gate:=_place(kit.portal(),THRESHOLD,.0,.0,.0,max_dist+74.)
	_flood=_item(gate,kit.flood_leaf())
	_baffle=_item(self,kit.baffle(),Vector3.ZERO,false)
	var blades:=works.impeller()
	var well:=_place(works.ventilation(),934.,.0,.0,.0,max_dist+43.,null,false)
	var outlet:=works.outfall()
	var spout:=works.discharge()
	for side:float in [-1.,1.]:
		_fans.append(_item(well,blades,Vector3(side*8.457,11.493,-1.354),false))
		for offset:float in [-6.613,6.613]:
			bore_lamps.put(well.transform*Vector3(side*12.611,6.521,offset),Vector2(2.211,4.014),Color("c6f0ff84"))
	for i in range(20):
		var s:=THRESHOLD+9.+i*16.
		if i==6:continue
		# Keep the portal backed by two galleries even in economy mode.
		var range_m:=maxf(max_dist,188.) if i<2 else max_dist
		for j in [-1.,1.]:
			if (i==10 and j<.0) or (i==11 and j>.0):
				var port:=_place(outlet,s,j*14.52,.0,PI if j<0. else .0,range_m+27.,null,false)
				_item(port,spout,Vector3.ZERO,false,_spill)
				for along:float in [-1.,1.]:
					bore_lamps.put(port.transform*Vector3(-1.121,10.039,3.314*along),Vector2(3.921,2.38),Color("ffd5979d"))
					bore_lamps.put(port.transform*Vector3(-1.293,6.2,6.718*along),Vector2(2.046,5.161),Color("ffbc698a"))
				continue
			var k:=posmod(i+int(j<0.),3)
			for z in [-5.373,5.373]:
				var marker:=frame(s)*Vector3(j*13.165,4.712,z)
				var c:=Color("ff97417d") if k==1 else Color("a0ddf378")
				bore_lamps.put(marker,Vector2(1.993,4.69),c)
				bore_lamps.put(frame(s)*Vector3(j*13.165,1.694,z),Vector2(1.342,1.047),Color("ffa04d9f"))
			var arch:=frame(s)
			var lamp:=arch*Vector3(j*14.736,7.401,.0)
			bore_lamps.put(lamp,Vector2(2.89,1.81),Color("ffb4688f"))
			if _quality>0:
				shafts.shaft(lamp,arch*Vector3(j*12.058,1.5,.0),arch.basis.z,Vector2(1.839,3.416),Color("ffe2b535"))
			if i%3==2:
				bore_lamps.put(arch*Vector3(j*5.476,15.974,2.357),Vector2(2.8,2.24),Color("c7e9ffa6"))
			_place(wall[0][k],s,j*14.52,.0,PI if j<0. else .0,range_m+27.,wall[1][k],false)
		_place(ceiling[posmod(i,3)],s,.0,.0,.0,range_m+43.,null,false)
	for j in [-1.,1.]:
		bore_lamps.put(frame(END+33.)*Vector3(j*6.633,6.779,3.771),Vector2(2.89,8.411),Color("ff9d439c"))
		bore_lamps.put(frame(END+33.)*Vector3(j*8.114,2.497,12.876),Vector2(2.52,2.02),Color("ffd397a3"))
		bore_lamps.put(frame(END+33.)*Vector3(j*11.441,11.027,3.516),Vector2(5.918,2.212),Color("83cbf277"))
	bore_lamps.put(frame(END+33.)*Vector3(0.,9.157,3.594),Vector2(3.121,2.521),Color("ffd1a399"))
	_glints(self,bore_lamps.mesh())
	_item(self,shafts.mesh(),Vector3.ZERO,false,_rays)
	var landing:=_place(kit.dock(),END+33.,0.,.0,.0,max_dist+59.,null,false)
	_shutter=_item(landing,kit.shutter(),Vector3.UP*2.036,false)
	_plank=_item(landing,kit.gangplank(),Vector3(-.104,.982,12.213),false)

func _spritz()->ArrayMesh:
	# A single transparent surface for four wake ridges, the spray and mist.
	# UV2 selects the layer and the port or starboard jet.
	var array:=[]
	array.resize(Mesh.ARRAY_MAX)
	var vertices:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var layer:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var along:int=[16,24,32,46][_quality]
	var cross:int=[4,6,6,9][_quality]
	for kind in 2:
		for side in [-1.,1.]:
			for i in along+1:
				for j in cross+1:
					var u:=float(i)/along
					var v:=float(j)/cross
					var k:=vertices.size()
					vertices.append(Vector3(side*(1.+v),.0,u*8.))
					uv.append(Vector2(u,v))
					layer.append(Vector2(kind,side))
					if i>0 and j>0:
						indices.append_array(PackedInt32Array([k-cross-2,k-1,k,k-cross-2,k,k-cross-1]))
	var amount:int=[218,474,738,1182][_quality]
	for i in amount:
		for corner in [Vector3(-1.732,-1.,0.),Vector3(.0,2.,0.),Vector3(1.732,-1.,0.)]:
			indices.append(vertices.size())
			vertices.append(corner)
			uv.append(Vector2(float(i)/amount,fposmod(i*.631,1.)))
			layer.append(Vector2(3 if i%3==0 else 2,-1 if i%2==0 else 1))
	array[Mesh.ARRAY_VERTEX]=vertices
	array[Mesh.ARRAY_TEX_UV]=uv
	array[Mesh.ARRAY_TEX_UV2]=layer
	array[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
	return mesh

func _driver(boat:RHIB)->void:
	_hull=_item(self,boat.hull(),Vector3.ZERO,true,_finish)
	var lamps:=Glints.new()
	for j in [-1.,1.]:
		lamps.put(Vector3(j*1.011,1.461,2.15),Vector2(.271,.247),Color("ff4f329c"))
		lamps.put(Vector3(j*.744,1.492,-.768),Vector2(.31,.208),Color(BEACON[0],.64) if j>0. else Color("ff5738c5"))
	_glints(_hull,lamps.mesh())
	_wheel=_item(_hull,boat.wheel(),RHIB.HANDLE)
	_operator=_item(_hull,boat.torso(),IDLE)
	_head=_item(_operator,boat.head(),Vector3(.0,.644,-.039))
	var body:=[boat.leg(false),boat.leg(true),boat.arm(false),boat.arm(true),boat.glove(),boat.boot()]
	for i in 2:
		var joints:=[]
		for j in body.size():joints.append(_item(_hull,body[j],Vector3.ZERO,false))
		_limbs.append(joints)

func begin(_game,camera:Camera3D,quality:int)->void:
	_glow.shader=GlintShader
	_rays.shader=preload("res://crossing/skiff_shafts.gdshader")
	_rays.set_shader_parameter(&"grit",preload("res://crossing/skiff_grain.png"))
	_cam=camera
	_quality=quality
	_paint.shader=Paint
	_paint.set_shader_parameter(&"economy",quality==0)
	_finish.shader=Enamel
	for mat in [_finish,_paint]:mat.set_shader_parameter(&"print_tex",preload("res://world/stencil.png"))
	_water.shader=Ripples
	_clouds.shader=SkyPaint
	_clouds.set_shader_parameter(&"cloud_atlas",preload("res://world/marine_clouds.png"))
	_splashes.shader=Droplets
	_spill.shader=preload("res://crossing/skiff_spill.gdshader")
	var grain:=preload("res://crossing/skiff_grain.png")
	_spill.set_shader_parameter(&"grit",grain)
	for mat in [_paint,_water,_clouds,_finish,_splashes]:
		mat.set_shader_parameter(&"quality",quality)
		mat.set_shader_parameter(&"grit",grain)
	var haze:float=[.0104,.0083,.00696,.0058][_quality]
	for mat in [_paint,_water]:mat.set_shader_parameter(&"haze_rate",haze)
	var dome:=BoxMesh.new()
	dome.size=Vector3.ONE*576.
	_sky=_item(self,dome,Vector3.ZERO,false,_clouds)
	_sun=DirectionalLight3D.new()
	_sun.rotation_degrees=Vector3(-34.,155.,.0)
	_sun.light_color=Color("ffd7aa")
	_sun.light_energy=1.22
	_sun.shadow_enabled=quality>0
	_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==3 else DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_blend_splits=quality==3
	_sun.directional_shadow_max_distance=[0.,42.,62.,83.][quality]
	_sun.shadow_bias=.12
	_sun.shadow_normal_bias=.421
	add_child(_sun)
	_sea=_item(self,_channel.surface(quality),Vector3.ZERO,false,_water)
	_sea.custom_aabb=AABB(Vector3(-256.,-1.,-320.),Vector3(512.,2.5,416.))
	_kit=Port.new(_quality)

func build_step(game)->bool:
	if ready_to_run:return true
	var i:=_batch
	_batch+=1
	if i<8:
		for lod in 2:_quay[lod].append(_kit.quay(i,lod==0))
		return false
	if i<11:
		for lod in 2:
			_ridge[lod].append(_kit.breakwater(i-8,lod==0))
			_wall[lod].append(_kit.bore(i-8,lod==0))
		_ceiling.append(_kit.roof(i-8))
		return false
	if i==11:
		for j in 4:_industry.append(_kit.tanks(j))
		return false
	if i==12:
		_shore(_kit)
		return false
	_driver(RHIB.new(_quality))
	_spray=_item(self,_spritz(),Vector3.ZERO,false,_splashes)
	_spray.custom_aabb=AABB(Vector3(-8.,-.6,-3.5),Vector3(16.,4.3,14.7))

	_station=Station.new()
	add_child(_station)
	_station.build(self,game)
	ready_to_run=true
	return true

func _move_shore(s:float,t:float)->void:
	var district:=floori(s/4.)
	if district!=_district:
		_district=district
		var horizon:float=[34.,49.,73.,101.][_quality]
		for p in _props:
			var d:=p.s-s
			p.node.visible=d> -34. and d<p.distance
			if p.node.visible and p.far_mesh:
				var target:=p.near_mesh if d<horizon else p.far_mesh
				if p.node.mesh!=target:p.node.mesh=target
		_sky.visible=s<865.
		_baffle.visible=s>627.
		if _baffle.visible:
			_baffle.transform=frame(clampf(4.*district+129.,856.,END+39.))
		_sun.visible=s<855.
	if s>578. and s<868.:
		_flood.position.y=6.601+7.63*smoothstep(741.,810.,s)
	if s>795. and s<972.:
		_fans[0].rotation.z=t*1.71
		_fans[1].rotation.z=1.634-t*1.29
	if s>885. and s<1046.:
		var pressure:=.157*sin(2.58*t)-.418*smoothstep(949.,997.,s)
		_spill.set_shader_parameter(&"clock",t)
		_spill.set_shader_parameter(&"pressure",pressure)
		_water.set_shader_parameter(&"pressure",pressure)
	if s>950.:
		_shutter.position.y=2.036+8.37*smoothstep(1086.,1119.3,s)
		_plank.position.z=12.213+1.148*smoothstep(1114.3,1121.56,s)
	_paint.set_shader_parameter(&"clock",t)
	if s>727.:_rays.set_shader_parameter(&"clock",t)
	if s<74.:
		# Distance locks the opening to the boat. Restarting, pausing or
		# switching render tier mid-transit preserves hinge travel.
		var angle:=1.389*smoothstep(.13,28.4,s)
		_leaves[0].basis=Basis(Vector3.BACK,angle)
		_leaves[1].basis=Basis(Vector3.UP,PI)*_leaves[0].basis
		_water.set_shader_parameter(&"drawbridge",Vector2(cos(angle),sin(angle)))
	if s<861.:
		_clouds.set_shader_parameter(&"clock",t)
		_train.position.x=40.*sin(.217*t-1.367)
		for i in _ships.size():
			var boat:=_ships[i]
			if boat.visible:
				boat.position.y=.071*sin(t*2.11+i)
				boat.rotation.x=.011*sin(t*1.43-.58*i)
		for i in _gulls.size():
			_gulls[i].position.x=22.*sin(t*.134+3.771*i)
			_gulls[i].position.y=10.4+1.471*sin(t*.83+i)
		for i in _rotors.size():_rotors[i].rotation.z=.287*t+.943*i
		for i in _booms.size():_booms[i].rotation.y=1.73*t+i*1.322
		for i in _hooks.size():
			var gantry:=_hooks[i]
			# The final transfer clears the 04 fascia as the floodgate opens.
			if gantry==_intake_hook:
				gantry.position.x=-17.97+13.68*smoothstep(693.,762.,s)
			else:gantry.position.x=-11.49+8.127*sin(.42*t+2.334*i)
			gantry.rotation.z=.043*sin(.66*t+i*.217)

static func _bone(part:MeshInstance3D,a:Vector3,b:Vector3)->void:
	var dir:=b-a
	var axis:=Vector3.RIGHT.cross(dir).normalized()
	part.transform=Transform3D(Basis(dir.normalized().cross(axis),dir,axis),a)

static func _middle(a:Vector3,b:Vector3,pole:Vector3,bone_length:float)->Vector3:
	var direction:=(b-a).normalized()
	var axis:=pole-direction*pole.dot(direction)
	var bend:=sqrt(maxf(.0,bone_length*bone_length-.25*a.distance_squared_to(b)))
	return .5*(a+b)+bend*axis.normalized()

func _pose(t:float,lean:float,landing:float)->void:
	# Four two-link chains keep the boots planted on deck and each gloved
	# palm on a rotating steering grip while the pilot absorbs landings.
	_operator.position=IDLE+Vector3(lean*.059,-landing*.073+.013*sin(t*3.28),.023*landing)
	_operator.rotation=Vector3(-.178-.139*landing,.041*lean,-.131*lean)
	_head.rotation=Vector3(.101+.08*landing,-.223*lean+.033*sin(t*1.77),-.041*lean)
	_wheel.rotation=Vector3(-.36,.0,-.528*lean)
	for j in 2:
		var dir:=float(j*2-1)
		var limbs:Array=_limbs[j]
		var shoulder:Vector3=_operator.transform*Vector3(.219*dir,.457,.0)
		var palm:Vector3=_wheel.transform*Vector3(.213*dir,.04,.0)
		var elbow:=_middle(shoulder,palm,Vector3(.823*dir,-1.,.551),.33)
		var hip:Vector3=_operator.transform*Vector3(.104*dir,.013,.0)
		var foot:=Vector3(.241*dir,.411,.381+dir*.104)
		var ankle:=foot+Vector3.UP*.128
		var knee:=_middle(hip,ankle,Vector3(dir*.262,.0,-1.),.418)
		_bone(limbs[0],hip,knee)
		_bone(limbs[1],ankle,knee)
		_bone(limbs[2],shoulder,elbow)
		_bone(limbs[3],elbow,palm)
		limbs[4].position=palm
		limbs[4].rotation=_wheel.rotation
		limbs[5].position=foot
		limbs[5].rotation.y=-.16*dir

func _drive(game,s:float,x:float,t:float,dt:float) -> void:
	var angle:=heading(s)
	var pos:=path(s,x)
	var speed:float=clampf(game.speed/13.,0.,1.43)
	var steer:float=clampf(game.velocity/9.,-1.,1.)
	var kick:float=game.rise
	var bow:float=.059*speed+.019*sin(t*(2.25+speed))-.139*game.fallen+.251*kick*(.5-game.airtime)
	var heave:=.052*sin(t*2.748)+.078*speed
	_attitude=lerpf(_attitude,steer,1.-exp(-dt*9.47))
	_hull.position=pos+Vector3.UP*(kick+heave)
	_hull.rotation=Vector3(bow,angle-.373*_attitude,sin(t*3.611)*.014-.156*_attitude)
	_pose(t,_attitude,game.fallen*2.126)
	var phase:=.0 if game.reduced else fmod(s*.924,TAU)
	_finish.set_shader_parameter(&"deck",_hull.transform.affine_inverse())
	_finish.set_shader_parameter(&"drive",Vector4(t,phase,smoothstep(812.,841.,s),float(_quality==0)))
	var fwd:=Vector3.FORWARD.rotated(Vector3.UP,angle)
	var right:=Vector3.RIGHT.rotated(Vector3.UP,angle)
	_sea.position=_channel.anchor(pos)
	var trail:=_channel.trail(s,x,_attitude)
	_water.set_shader_parameter(&"trail",trail)
	_water.set_shader_parameter(&"reduced",game.reduced)
	_water.set_shader_parameter(&"flow",Vector4(pos.x,pos.z,speed,kick))
	_water.set_shader_parameter(&"tangent",Vector4(fwd.x,fwd.z,right.x,right.z))
	_water.set_shader_parameter(&"scene",Vector4(t,game.velocity,game.fallen*2.26,_attitude))
	_spray.position=pos
	_spray.rotation.y=angle
	_spray.visible=speed>.04 and (kick<.62 or game.airtime<.68) and not game.reduced
	if _spray.visible:
		_splashes.set_shader_parameter(&"trail",trail)
		_splashes.set_shader_parameter(&"wash",Vector3(kick,game.airtime,smoothstep(812.,841.,s)))
		_splashes.set_shader_parameter(&"mood",Vector4(t,speed,_attitude,game.fallen*2.17))

func _reframe(game,s:float,x:float,dt:float)->void:
	if not is_instance_valid(_cam) or not _cam.is_inside_tree():return
	var ratio:=_cam.get_viewport().get_visible_rect().size.aspect()
	var narrow:=1.-smoothstep(.631,1.297,ratio)
	var broad:=smoothstep(1.36,2.1,ratio)
	var tilt:float=0. if game.reduced else game.rise*.242
	var boost:float=0. if game.reduced else clampf(game.throttle*1.73,0.,1.)
	_smooth=lerpf(_smooth,boost,1.-exp(-dt*5.7))
	var dock:=smoothstep(END-1.,END+14.,s)
	var away:=lerpf(10.98,15.48,narrow)+dock*(1.-.54*narrow)*.47
	var altitude:=lerpf(5.963,7.98,narrow)
	var pos:=path(s-away,x*.812,altitude+tilt)
	var bearing:=.0
	var look:=path(s+7.67,x*.786+bearing,.914+.263*narrow+tilt*.527)
	if dock>.0:look=look.lerp(path(END+33.,.28,1.478),dock*.618)
	if _ratio==.0 or absf(_ratio-ratio)>.022:_focus=look
	_ratio=ratio
	_focus=_focus.lerp(look,1.-exp(-dt*13.))
	_cam.fov=53.9+1.79*broad+13.24*narrow+2.18*_smooth-dock*2.
	_cam.look_at_from_position(pos,_focus,Vector3.UP)
	if not game.reduced:_cam.rotate_object_local(Vector3.BACK,-.013*_attitude)
	_sky.position=pos

func update(game,dt:float)->void:
	var s:float=game.course
	var x:float=game.x
	_time+=dt*(.32 if game.reduced else 1.)
	_move_shore(s,_time)
	_drive(game,s,x,_time,dt)
	_reframe(game,s,x,dt)
	_station.tick(game,dt)
