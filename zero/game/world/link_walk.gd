## Continuous, player-controlled links. Only physical moving decks carry
## their occupants along the surveyed route between stationary landings.
extends Node3D
const Exposure=preload("res://world/exposure.gd")
const Cast=preload("res://world/link_runner.gd")
var arms:=preload("res://world/travel_weapon.gd").new()
const Gait=preload("res://cast/op_gait.gd")
const Works=preload("res://world/link_landings.gd")
const Spur=preload("res://world/branch_line.gd")
var branch:Spur
const Air=preload("res://world/link_weather.gd")
const Y:=Vector3.UP
const NAMES:={0:"货检侧廊",1:"雨棚步桥",2:"船坞水闸",3:"屋顶消防梯",4:"北楼梯井",6:"除污气闸",8:"泄压竖井",9:"检修层",10:"隔离外廊",11:"船台横桥",12:"引航浮桥",13:"检修挂轨",14:"出站栈桥"}
const ACTIONS:={0:"进入转运仓",1:"下桥进场",2:"进入高架泵站",3:"下到车辆段",4:"推开值勤室的门",6:"离开气闸",8:"下到泵站",9:"进入内环",10:"进入前厅",11:"走进干船坞",12:"进入潮闸码头",13:"登上吊台",14:"离开栈桥"}
const SPANS:={0:2.23,1:1.84,2:1.83,3:1.89,4:1.84,6:2.10,8:1.965,9:1.73,10:2.71,11:1.84,12:1.72,13:1.87,14:1.83}
const OPEN_ENDS:=[1,3,9,11,12,14]
# Main walking area is the union of the landing strips, inset from walls.
# A two-flight stair crosses back over the length of the previous flight.
const ROUTES:={
	0:[Vector3.ZERO,Vector3(0,0,-7.2),Vector3(4.2,0,-7.2),Vector3(4.2,0,-15.8)],
	1:[Vector3.ZERO,Vector3(0,0,-3.2),Vector3(0,1.34,-11.8),Vector3(0,1.34,-18.1)],
	2:[Vector3.ZERO,Vector3(0,0,-3.7),Vector3(0,1.68,-10.42),Vector3(0,1.68,-16.24)],
	3:[Vector3.ZERO,Vector3(0,0,-2.3),Vector3(0,-2.59,-7.48),Vector3(0,-2.59,-10.86),
		Vector3(0,-5.18,-16.04),Vector3(0,-5.18,-21.36)],
	4:[Vector3.ZERO,Vector3(0,0,-2.8),Vector3(0,3.,-8.8),Vector3(0,3.,-11.),
		Vector3(5.4,3.,-11.),Vector3(5.4,3.,-8.8),Vector3(5.4,6.,-2.8),Vector3(5.4,6.,1.45)],
	6:[Vector3.ZERO,Vector3(0,0,-14.1)],
	8:[Vector3.ZERO,Vector3(0,0,-3.38),Vector3(0,-2.96,-9.30),Vector3(0,-2.96,-15.78)],
	9:[Vector3.ZERO,Vector3(0,0,-2.5),Vector3(0,-2.22,-6.94),Vector3(0,-2.22,-9.1),
		Vector3(-2.2,-2.22,-9.1),Vector3(-7.38,-4.81,-9.1),Vector3(-9.58,-4.81,-9.1),Vector3(-9.58,-4.81,-15.3)],
	10:[Vector3.ZERO,Vector3(0,0,-4.),Vector3(0,-.84,-10.4),Vector3(0,-.84,-17.2)],
	11:[Vector3.ZERO,Vector3(0,0,-25.)],
	12:[Vector3.ZERO,Vector3(0,0,-22.)],
	13:[Vector3.ZERO,Vector3(0,0,-20.)],
	14:[Vector3.ZERO,Vector3(0,0,-15.8)]
}
var camera:Camera3D
var actor:Cast
var pos:=Vector3.ZERO
var velocity:=Vector3.ZERO
var yaw:=.0
var pitch:=.0
var facing:=.0
var cycle:=.0
var clock:=.0
var medical:=false
var open:=false
var open_t:=.0
var low_motion:=false
var link:=-1
var danger:=false
var quality:=0
var sun:DirectionalLight3D
var _clouds:ShaderMaterial
var surface:=ShaderMaterial.new()
var _cue:Callable
var _air:Air
var _path:Array[Vector3]=[]
var _directions:Array[Vector3]=[]
var _station:=PackedFloat32Array()
var _slopes:=PackedFloat32Array()
var _half:=2.
var _inset:=.0
var _extent:=.0
var _s:=.0
var _walls:Array[Rect2]=[]
var _lifts:Array[MeshInstance3D]=[]
var _bulkhead:=-1.
var _unsealed:=.0
var _exiting:=false
var _retract:=.0
var _was_active:=false
var _machine:Array[MeshInstance3D]=[]
var _leaves:Array[MeshInstance3D]=[]
var _deck:MeshInstance3D
var _travel:=Vector3.ZERO
var _ride:=.0
var _direction:=0
var _armed:=true
var kit:=Works.new()
var shell:MeshInstance3D
# A site plus its access deck is one room, one simulation and one camera.
# The approach is retained even behind a player looking or walking back.
const JOINED:={0:1,1:13,2:3,3:17,4:5,6:7,8:9,9:10,10:11,11:2,12:6,14:8}
var shared:=false
var threshold_z:=.0
var crossed:=false
var stage_entry:=false
var _sill_open:=false

static func supports(index:int)->bool:return NAMES.has(index)
static func label_for(index:int)->String:return NAMES.get(index,"通道")

static func _route(id:int,united:bool)->Array[Vector3]:
	var path:Array[Vector3]=[]
	path.assign(ROUTES[id])
	# Extend the top landing beyond the lower return and shaft wall.
	if united and id==4:path[-1]=Vector3(5.4,6.,6.25)
	return path

static func survey(id:int,tier:int,hot:bool,as_part:bool=false)->RefCounted:
	var result:Works=Spur.WAYS[id].new() if id in Spur.WAYS else Works.new()
	var path:=_route(id,as_part)
	result.joined=as_part
	result.build(id,clampi(tier,0,3),hot,path,SPANS[id])
	# Direct, synchronous builds can use Godot's native mesh cache.
	if OS.get_thread_caller_id()!=OS.get_main_thread_id():result.prepare_hits()
	return result

func setup(view:Camera3D,from_index:int,tier:int,reduced:bool,send:Callable,weapon:String,alarm:bool,prepared:RefCounted=null)->void:
	camera=view
	link=from_index
	assert(supports(link))
	quality=clampi(tier,0,3)
	danger=alarm
	_cue=send
	low_motion=reduced
	shared=prepared!=null and prepared.get("joined")==true
	_path=_route(link,shared)
	_half=SPANS[link]
	# Allow for the nozzle banks and the sloped lab window frames.
	_inset={6:.339,10:.356}.get(link,.0)
	_station.append(.0)
	for j in _path.size()-1:
		var diff:=_path[j+1]-_path[j]
		var length:=Vector2(diff.x,diff.z).length()
		_directions.append(Vector3(diff.x,.0,diff.z)/length)
		_slopes.append(diff.y/length)
		_extent+=length
		_station.append(_extent)
	if link==0:_bulkhead=3.96
	if link==6:_bulkhead=6.71
	if link in Spur.WAYS:branch=Spur.new(link)
	_lights()
	if prepared and prepared.get("_id")==link and prepared.get("_tier")==quality and prepared.get("_alarm")==danger:
		kit=prepared
	else:kit=survey(link,quality,danger)
	_walls.assign(kit.walls)
	shell=_solid(kit.finish())
	if branch:branch.assemble(self)
	if not open_end() and link!=13:
		for side:float in [-1.,1.]:
			var part:=_solid(kit.leaf(side,true))
			_leaves.append(part)
			place_leaf(part,destination(),side,.0)
	if link in [2,8]:
		# The inclined ferry traverses open water. The pressure lift runs
		# vertically on the two pairs of columns in the ventilator shaft.
		_travel=Vector3(.0,_path[2].y,-Works.FERRY_RUN if link==2 else .0)
		_deck=_solid(kit.carriage(_station[2]-_station[1]+_travel.z))
		_deck.position=_path[1]
	if _bulkhead>.0:
		for side:float in [-1.,1.]:
			var part:=_solid(kit.leaf(side,false))
			_lifts.append(part)
			part.position=Vector3(side*.625,.0,-_bulkhead)
	_tune()
	if link==8:
		var rotor:=kit.blower()
		for side:float in [-1.,1.]:
			var turn:=_solid(rotor)
			_machine.append(turn)
			turn.position=Vector3(side*3.14,.515,-10.871)
	if link==4:
		var lift:=_solid(kit.counterweight())
		_machine.append(lift)
	if link==10:
		var piece:=kit.manipulator()
		for i in 2:
			var arm:=_solid(piece)
			arm.position=Vector3(4.91*(2.*i-1.),.0,3.057-[2.,5.][i]*2.713)
			_machine.append(arm)
	_air=Air.new()
	add_child(_air)
	_air.setup(link,kit.lamps,quality)
	if shared and link in JOINED:
		sun.visible=false
		get_node("LandingFill").visible=false
		# This node owns the deck, its animated switch and its triangle BVH.
		# The combat stage is the sole owner of the character and weapon.
		# No separate impact tree on a shared stage.
		arms.effect.free()
		arms.effect=null
		arms.route.cache(self)
		return
	actor=Cast.new()
	actor.height_at=_footing
	add_child(actor)
	actor.setup("hero",quality)
	arms.setup(self,weapon,link>=6 and link!=11,quality,link not in [1,2,3,11,12])
	advance(0.,Vector2.ZERO,Vector2.ZERO,false)

func refresh_detail(tier:int,reduced:bool)->void:
	low_motion=reduced
	tier=clampi(tier,0,3)
	if tier==quality:
		if actor:arms.effect.setup(tier,reduced)
		return
	var rebuild:=(tier==0)!=(quality==0)
	quality=tier
	# Only the low-power preset has different silhouettes. Keep the same
	# nodes, world transforms, rider and gate progress while swapping meshes.
	if rebuild:
		kit=branch.make() if branch else Works.new()
		kit.joined=shared
		kit.build(link,quality,danger,_path,_half)
		_walls.assign(kit.walls)
		shell.mesh=kit.finish()
		if branch:branch.assemble(self)
		for index in _leaves.size():_leaves[index].mesh=kit.leaf(index*2.-1.,true)
		for index in _lifts.size():_lifts[index].mesh=kit.leaf(index*2.-1.,false)
		if _deck:_deck.mesh=kit.carriage(_station[2]-_station[1]+_travel.z)
		if not _machine.is_empty():
			var model:Mesh
			match link:
				4:model=kit.counterweight()
				8:model=kit.blower()
				10:model=kit.manipulator()
			for part in _machine:part.mesh=model
	_tune()
	Exposure.relay(sun,quality,25.)
	if _clouds:
		_clouds.set_shader_parameter("quality",quality)
		if quality<2:_clouds.set_shader_parameter("drift",.0)
	surface.set_shader_parameter("shadows",quality>0)
	_air.set_quality(quality)
	if actor:arms.refresh(self,quality)
	else:arms.route.cache(self)
	for node in get_children():
		if node is MeshInstance3D and node!=_air:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if quality==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func place_leaf(node:MeshInstance3D,gate:Vector3,side:float,t:float)->void:
	var flip:float=-1. if link==4 else 1.
	node.rotation.y=PI if flip<.0 else .0
	node.position=gate+Vector3(side*flip*(.625+t*1.31),.0,-.31*flip)

func _solid(mesh:Mesh)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=surface
	node.layers=2
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if quality==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	return node

func _lights()->void:
	var outdoor:=link in [1,2,3,11,12]
	# Align each approach with the key on the other side. Link 4 doubles
	# back, so the projected ray turns with the local frame at its exit.
	var dir:=Exposure.approach(link)
	surface.shader=preload("res://world/link_works.gdshader")
	surface.set_shader_parameter("wear",preload("res://world/weave.png"))
	surface.set_shader_parameter("stencil",preload("res://world/stencil.png"))
	surface.set_shader_parameter("sector",link)
	surface.set_shader_parameter("warning",danger)
	surface.set_shader_parameter("shadows",quality>0)
	surface.set_shader_parameter("key_dir",dir)
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Exposure.WALK_COLOR
	env.ambient_light_energy=Exposure.WALK_ENERGY
	Exposure.air(env,Color("917e78" if outdoor else "777573"),outdoor,.0055)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("26272d")
	if outdoor:
		var sky:=Sky.new()
		var sky_mat:=ShaderMaterial.new()
		sky_mat.shader=preload("res://world/overcast.gdshader")
		_clouds=sky_mat
		_clouds.set_shader_parameter("quality",quality)
		var dawn:=link==12
		var upper:=Color("6a7a82" if dawn else "182339" if link==3 else "231f2b" if link==1 else "383746")
		var horizon:=Color("e1d9c8" if dawn else "96b4ca" if link==3 else "685862" if link==1 else "bc8f84")
		for pair in [["upper",upper],["air",horizon],["sun",dir],["key",Color("dfd7ca" if dawn else "d59989")*.35],["cloud_atlas",preload("res://world/marine_clouds.png")]]:
			sky_mat.set_shader_parameter(pair[0],pair[1])
		sky.sky_material=sky_mat
		sky.process_mode=Sky.PROCESS_MODE_REALTIME
		sky.radiance_size=Sky.RADIANCE_SIZE_32
		env.sky=sky
		env.background_mode=Environment.BG_SKY
	camera.environment=env
	sun=DirectionalLight3D.new()
	Exposure.relay(sun,quality,25.)
	sun.light_energy=1.025 if outdoor else .96
	sun.light_color=Color("ccdaee" if link==3 else "eedeca")
	add_child(sun)
	sun.look_at(-dir,Y)
	Exposure.side_light(self,"LandingFill",1,Vector3(-signf(dir.x),.19,-.69 if link==4 else .69),
			Color("e7e6df"),.59 if outdoor else .52)

func _tune()->void:
	# Colour of reflected daylight, general ambient and the directional key.
	var palette:Array={
		0:["625c56","68655f","8f816d"],1:["6b616a","848d8e","7a7c74"],
		2:["8d706c","7b7467","ad7562"],3:["75879e","737b86","80889f"],8:["33443d","5b706b","76685e"],
		4:["625b5c","706766","927864"],6:["7b827e","7c8b87","69776a"],
		11:["856f71","817e86","a58574"],12:["808c8c","737c7e","a89a87"],13:["483e39","757e79","8f775d"],14:["64554e","7d756c","9e826c"],
		9:["403c37","666e64","8c806b"],10:["636971","747276","656365"]}[link]
	for j in 3:
		var c:=Color(palette[j])
		surface.set_shader_parameter(["mist","ambient","fill"][j],Vector3(c.r,c.g,c.b))
	surface.set_shader_parameter("budget",quality<=0)
	surface.set_shader_parameter("fine",quality==3)
	var points:=PackedVector4Array()
	var beacons:=PackedVector4Array()
	# Balance evenly spaced ceiling probes against side-mounted lamps.
	var white:=[]
	for row in kit.lamps:
		var at:Vector3=row[0]
		if row[1]==Works.ALERT and beacons.size()<4:
			beacons.append(Vector4(at.x,at.y,at.z,1.44))
		else:white.append(row)
	for k in mini(8,white.size()):
		var m:=roundi(k*(white.size()-1.)/maxf(1.,minf(7.,white.size()-1.)))
		var row:Array=white[m]
		var at:Vector3=row[0]
		var cool:bool=row[1] in [Works.FROST,Works.PROBE]
		var gain:=clampf(float(row[2])*(.778 if link in [6,10] else 1.212),.46,1.8)
		points.append(Vector4(at.x,at.y,at.z,-gain if cool else gain))
	points.resize(8);beacons.resize(4)
	surface.set_shader_parameter("sources",points)
	surface.set_shader_parameter("beacons",beacons)

func _sample(planar:Vector3)->float:
	# Nearest projection is used only by grade, turn signs and camera.
	var best:=INF
	var coord:=.0
	for j in _directions.size():
		var a:=_path[j]
		var dir:=_directions[j]
		var q:=clampf(planar.dot(dir)-a.dot(dir),.0,_station[j+1]-_station[j])
		var nearest:=a+q*dir
		var error:=Vector2(nearest.x-planar.x,nearest.z-planar.z).length_squared()
		if error>=best:continue
		best=error
		coord=_station[j]+q
	return coord

func _at(t:float)->Vector3:
	for i in _directions.size():
		if t<_station[i+1]:
			return _path[i]+(_directions[i]+Y*_slopes[i])*maxf(.0,t-_station[i])
	return _path.back()

func _footing(point:Vector3)->float:
	var t:=_sample(point)
	if _deck:return _deck_floor(t)
	for j in _directions.size():
		if t>=_station[j+1]:continue
		var a:=_path[j]
		var rate:=_slopes[j]
		var q:=t-_station[j]
		if absf(rate)<.3:return a.y+rate*q
		var rise:=_path[j+1].y-a.y
		var count:=roundi(absf(rise)/.185)
		var r:=q*count/(_station[j+1]-_station[j])
		var step:=floorf(r)
		var top:=step+.5
		# Lift before the nosing. At the far end the steps meet a flat
		# landing, so the first and last risers have only half the rise.
		if rise>.0:top+=minf(1.,count-top)*smoothstep(.48,.972,r-step)
		else:top-=minf(1.,top)*(1.-smoothstep(.028,.52,r-step))
		return a.y+rise*top/count
	return destination().y

func _fits(at:Vector3,r:float)->bool:
	var flat:=Vector2(at.x,at.z)
	for wall in _walls:
		if wall.grow(r).has_point(flat):return false
	if branch and branch.room(flat,r):return true
	var last:=_directions.size()-1
	for j in _directions.size():
		var p:=at-_path[j]
		var dir:=_directions[j]
		var t:=dir.dot(p)
		var low:float= (-4.39 if branch else -1.31) if j==0 else -_half
		var high:float=(2.8 if shared else .0) if j==last else _half
		if t<low+r or t>_station[j+1]-_station[j]+high-r:continue
		if absf(p.dot(dir.cross(Y)))<=_half-r-_inset:return true
	return false

func _blocked(at:Vector3,r:float)->bool:
	# Camera sightlines can extend across the gap, walking feet cannot.
	if _deck and r>.2:
		if _ride>.0 and -at.z< -_deck.position.z+r:return true
		if _ride<1. and -at.z>_station[2]+_travel.z*(1.-smoothstep(.0,1.,_ride))-r:return true
	if _bulkhead>.0 and absf(at.z+_bulkhead)<r+.33 and at.x<2.61:
		if absf(at.x)>1.22*smoothstep(.0,1.,_unsealed)-r:return true
	return not _fits(at,r)

func _deck_floor(t:float)->float:
	if t<=_station[1]:return .0
	if t>=_station[2]:return _travel.y
	return _deck.position.y

func _ride_deck(dt:float)->float:
	# Board fully before leaving either landing. Do not dispatch again
	# until the rider steps off. This lets a player stop or turn around.
	if dt<=.0:return .0
	var aboard:=_s-_station[1] if _ride==.0 else _station[2]-_s
	if _direction==0:
		if aboard<-.18:_armed=true
		if not _armed or aboard<.88:return .0
		_direction=1 if _ride==.0 else -1
		_armed=false
		_play("cable" if link==2 else "gate_rise",.84,.84)
		_play("release_lock",.57,.79)
	var last:=_deck.position
	_ride=clampf(_ride+_direction*dt/(1.48 if link==2 else 1.77),.0,1.)
	var fraction:=smoothstep(.0,1.,_ride)
	_deck.position=_path[1]+_travel*fraction
	surface.set_shader_parameter("lift",fraction)
	# Apply the same displacement to the rider and the deck, independent
	# of walking animation and speed. Footfalls measure only local steps.
	var carry:=_deck.position-last
	pos+=carry
	if _ride==.0 or _ride==1.:
		_direction=0
		_play("metal",.51,.75)
	return carry.length()/dt

func _move(dt:float,move:Vector2,sprint:bool)->void:
	var input:=move.rotated(-yaw).limit_length(1.)
	var step:=Vector3(input.x,.0,input.y)
	var carry:=_ride_deck(dt) if _deck else .0
	var incline:=.0 if _deck else absf(_at(_s+1.).y-_at(_s-1.).y)*.5
	var pace:float=(7.58 if sprint else 5.17)*(1.-incline*.47)
	if carry>.0:pace=minf(pace,8.37-carry)
	velocity=arms.motion(self,step*pace,dt,39.)
	var delta:=velocity*dt
	var prev:=pos
	var slices:=maxi(1,ceili(delta.length()/.16))
	delta/=slices
	for j in slices:
		if not _blocked(pos+Vector3.RIGHT*delta.x,.35):pos.x+=delta.x
		if not _blocked(pos+Vector3.BACK*delta.z,.35):pos.z+=delta.z
	_s=_sample(pos)
	pos.y=_deck_floor(_s) if _deck else _at(_s).y
	if dt>.0:velocity=Vector3(pos.x-prev.x,0.,pos.z-prev.z)/dt
	var speed:=velocity.length()
	if speed>.07:
		var before:=cycle
		cycle=fposmod(cycle+dt*Gait.cadence(Vector2(.0,-speed)),1.)
		if floori(before*2.)!=floori(cycle*2.):
			var key:="ironstep" if link in [1,2,3,4,8,9,11,12,13,14] or incline>.05 else "step"
			_play(key if cycle<.5 else key+"_b",.63 if sprint else .52,1.017 if cycle<.5 else .957)
	actor.on_grade=incline>.001
	actor.position=pos-Y*incline*.123
	arms.present(self,dt,incline,sprint)

func _play(key:String,gain:float,tone:float)->void:
	if _cue.is_valid():_cue.call(key,gain,tone)

func _gates(dt:float)->void:
	if _bulkhead>.0:
		if not _was_active and absf(pos.z+_bulkhead)<3.6:
			_was_active=true
			_play("release_lock",.7,.93 if link==0 else 1.06)
		if _was_active:
			if _unsealed==.0:_play("gate_rise",.43,1.21)
			_unsealed=move_toward(_unsealed,1.,dt*2.61)
			for i in _lifts.size():
				_lifts[i].position.x=(2.*i-1.)*(.625+smoothstep(.0,1.,_unsealed)*1.31)
	if not open and pos.distance_to(destination())<3.4:
		open=true
		if link==13:_play("cable",.62,.71)
		elif not open_end():_play("scan_ok",.55,1.028)
	if open:open_t=move_toward(open_t,1.,dt*2.5)
	if _exiting:
		_retract=move_toward(_retract,1.,dt*3.7)
		for i in _leaves.size():
			place_leaf(_leaves[i],destination(),2.*i-1.,smoothstep(.0,1.,_retract))

func destination()->Vector3:return _path.back()

func _ahead()->Vector3:
	for k in range(1,_path.size()-1):
		if _directions[k].dot(_directions[k-1])>.88:continue
		if _station[k]<_s-.2:continue
		if pos.distance_to(_path[k])<1.19:continue
		if _s>_station[k]-2.1 and (pos-_path[k]).dot(_directions[k])>.78:continue
		return _path[k]
	return destination()

func goal()->Vector3:return _ahead()
func progress()->float:return clampf(_s/_extent,.0,1.)
func open_end()->bool:return link in OPEN_ENDS
func auto_exit()->bool:return not _exiting and open_end() and _s>=_extent-.72
func at_panel()->bool:return not _exiting and branch!=null and branch.within(pos)
func ready_at()->bool:return not _exiting and (auto_exit() or pos.distance_to(destination())<=1.91)
func can_unseal()->bool:
	return shared and link!=2 and not _leaves.is_empty() and ready_at()

func unseal()->void:
	if _sill_open:return
	_sill_open=true
	_exiting=true
	_play("release_lock",.81,.94)
	_play("gate_rise",.44,1.15)

func prompt()->String:
	if at_panel():return branch.prompt(pos)
	return ACTIONS[link] if ready_at() else ""
# During a physical doorway handoff, centre the feet and keep the two
# leaves shut until the environment on the other side exists.
func line_up(dt:float,progress:float)->void:
	# The doorway takes over the camera even if the trigger is still held.
	# Clear the scope and reveal the operator once the eye leaves the stock.
	arms.magnify=.0
	arms.scope=.0
	var retained:=_exiting
	_exiting=false
	clock+=dt
	_gates(dt)
	_exiting=retained
	var flip:float=-1. if link==4 else 1.
	var target:=destination()+Vector3.BACK*.72*flip
	var input:=target-pos
	if input.length()>.012:
		pos=pos.move_toward(target,dt*7.2)
		var forward:=Vector3.FORWARD*flip
		facing=lerp_angle(facing,atan2(-forward.x,-forward.z),minf(dt*26.,1.))
		cycle=fposmod(cycle+dt*1.76,1.)
	actor.on_grade=false
	actor.position=pos
	actor.rotation.y=facing
	actor.locomotion(Vector2(0.,-3.38),cycle,.0,Y*pos.y)
	actor.blend_step(dt)
	actor.pose("run" if actor.loadout=="knife" else "carry",cycle,1.,.0)
	surface.set_shader_parameter("player",pos)
	surface.set_shader_parameter("clock",clock)
	var axis:=Basis(Y,PI if link==4 else .0)
	var eye:=destination()+axis*Vector3(.91*arms.shoulder,2.12,3.20)
	var aim:=destination()+axis*Vector3(.0,1.31,-11.28)
	var weight:=smoothstep(.0,1.,progress)
	camera.global_transform=camera.global_transform.interpolate_with(Transform3D(Basis.looking_at(aim-eye,Y),eye),weight)
	camera.fov=lerpf(camera.fov,52.5,weight)
	if camera.global_position.distance_to(pos+Y*1.47)>.87:actor.visible=true
func handle()->bool:
	if not ready_at():return false
	_exiting=true
	return true
func piloting()->Vector2:
	if _exiting or ready_at():return Vector2.ZERO
	var dir:=_ahead()-pos
	return Vector2(dir.x,dir.z).normalized().rotated(yaw)

func _eye_clear(test:Vector3)->bool:
	# The chain on the parked cradle blocks feet, but a standing shoulder
	# camera fits above it and below the steel canopy. Keep the console solid.
	if shared and link==14 and test.z>=1.47 and test.z<=2.82 and absf(test.x)<1.15 and test.y>1.82 and test.y<2.28:return true
	# The entry walls and floor continue behind the start pose, which
	# leaves room for the camera while walking backwards to that threshold.
	var check:=test
	if not branch and test.z>.0 and absf(test.x)<_half-.16:check.z=minf(.83,test.z)
	return not _blocked(check,.16) and test.y>_at(_sample(test)).y+.41

func advance(dt:float,move:Vector2,look:Vector2,sprint:bool,held:Dictionary={})->void:
	dt=clampf(dt,.0,.2)
	arms.operate(self,dt,move,look,held)
	clock+=dt
	_gates(dt)
	_move(dt,move,sprint)
	if branch:branch.tick(self,dt)
	arms.camera_frame(self,dt,_eye_clear)
	_air.seek(clock,low_motion)
	if _clouds and quality>=2:_clouds.set_shader_parameter("drift",.0 if low_motion else fmod(clock*.00066,1.))
	surface.set_shader_parameter("player",pos)
	surface.set_shader_parameter("clock",.0 if low_motion else clock)
	surface.set_shader_parameter("access",open_t)
	_machinery()

func _machinery()->void:
	if link==8:
		for side in 2:
			_machine[side].rotation.y=PI*.5
			_machine[side].rotation.z=0. if low_motion else fmod(clock*(1.34-2.8*side),TAU)
	elif link==4:
		var h:=5.771 if low_motion else 3.18+3.91*cos(clock*.497)
		_machine[0].position=Vector3(2.7,h,-2.97)
	elif link==10:
		for j in 2:
			var sign_x:=1. if j==0 else -1.
			_machine[j].rotation.y=sign_x*PI*.5+(.0 if low_motion else .434*sin(clock*1.316+2.117*j))

# In shared sites all coordinates used by combat, traces and save points
# are absolute. The service deck still models machinery in its local frame.
func anchor(at:Vector3)->void:
	if link==4:rotation.y=PI
	position=at-basis*destination()
	surface.set_shader_parameter("landing_shift",position)
	threshold_z=at.z
	stage_entry=true

func first_step(stage)->void:
	var seam:float=stage.data.bounds.end.y
	anchor(Vector3(.0,.021,seam))
	stage.sim.space.approach=self
	stage.sim.approaching=true
	stage.sim.player.pos=position
	stage.sim.player.vel=Vector3.ZERO
	stage.sim.player.action="carry" if stage.sim.player.hand!="knife" else "idle"
	stage.follow=position
	var unit=stage.actors[0]
	unit.height_at=footprint
	if stage.is_operation:
		stage.sim.ally.pos=Vector3(-1.68,.0,9.12)
		stage.sim.ally.yaw=PI
		stage.sim.ally.action="carry"
	stage.pitch=-.145 if link==3 else -.016
	stage.yaw=PI if link==4 else .0
	# Clear the old room's aim solution before the first visible shot.
	stage.sim.player.yaw=stage.yaw
	stage.sim.set_aim_ray()
	stage.sim._sights()
	stage._redraw(.0,true)

func _local(at:Vector3)->Vector3:
	return (at-position)*basis

func footprint(at:Vector3)->float:
	if at.z<threshold_z-.32:return .0
	return _footing(_local(at))+position.y

func grade(at:Vector3)->float:
	if link not in [1,3,4,9,10] or at.z<threshold_z:return .0
	var s:=_sample(_local(at))
	return (_at(s+1.).y-_at(s-1.).y)*.5

func reached(at:Vector3)->bool:
	return at.z<=threshold_z-.85

func near_panel(at:Vector3)->bool:
	return branch!=null and branch.within(_local(at))

func inside(at:Vector3,radius:float)->bool:
	var local_at:=_local(at)
	if not _leaves.is_empty() and at.z<threshold_z+.79 and at.z>threshold_z-(1.81 if link==2 else .89):
		if _retract<.77 or absf(at.x)>1.15-radius:return false
	return not _blocked(local_at,radius)

func _passable(at:Vector3,area:Rect2,solids:Array[Rect2])->bool:
	if at.z>area.end.y:return inside(at,.39)
	if not area.has_point(Vector2(at.x,at.z)):return false
	if not _leaves.is_empty() and at.z>threshold_z-(1.81 if link==2 else .89) and not inside(at,.39):return false
	for wall in solids:
		if wall.has_point(Vector2(at.x,at.z)):return false
	return true

func advance_foot(at:Vector3,delta:Vector3,area:Rect2,solids:Array[Rect2]=[])->Vector3:
	var p:=at
	var count:=maxi(1,ceili(maxf(absf(delta.x),absf(delta.z))/.115))
	var step:=delta/count
	for _j in count:
		var l:=p+Vector3.RIGHT*step.x
		if _passable(l,area,solids):p=l
		var q:=p+Vector3.BACK*step.z
		if _passable(q,area,solids):p=q
	if p.z<=area.end.y:p.y=.0
	else:
		var t:=_sample(_local(p))
		p.y=position.y+(_deck_floor(t) if _deck else _at(t).y)
	return p

func sweep_eye(center:Vector3,end:Vector3)->Vector3:
	var safe:=_probe_eye(center,end)
	if link==9:
		# At the inner corner of the service stair the direction of
		# travel changes abruptly. Use distance along the landing here
		# so starting a strafe cannot pull the boom in by a whole step.
		var u:=_local(center)
		var bend:=smoothstep(5.2,8.55,-u.z)*(1.-smoothstep(9.45,12.7,-u.z))
		var reach:=lerpf(3.4,1.04,bend)
		return center+(safe-center).limit_length(reach)
	if link not in [0,4] or center.z<threshold_z-2.1:return safe
	# At a right-angle bend a shoulder boom can be parallel to a wall
	# one step before touching it. Preview a short stretch of travel so
	# it eases in before the corner, while the current sweep stays hard.
	var length:=center.distance_to(safe)
	var motion:Vector3=basis*velocity
	if motion.length_squared()<.25:return safe
	for j in range(1,7):
		var t:=j*.042
		if t*7.>=length:break
		var step:=motion*t
		if not inside(center+step,.22) and center.z+step.z>threshold_z:break
		var next:=_probe_eye(center+step,end+step)
		length=minf(length,(center+step).distance_to(next)+t*7.)
	return center+center.direction_to(safe)*length

func _probe_eye(center:Vector3,end:Vector3)->Vector3:
	var ray:=end-center
	var extent:=ray.length()
	if extent<.001:return end
	var best:=end
	var cap:=threshold_z-(2.21 if link==2 else .93 if not _leaves.is_empty() else .3)
	if maxf(end.z,center.z)<cap:return end
	# Only geometry on the entry deck can constrain the boom outside the
	# surveyed combat rectangle. Slide near walls before shortening it.
	for i in range(1,19):
		var point:=center+ray*(i/18.)
		if point.z<cap:continue
		if not _leaves.is_empty() and point.z<threshold_z+.72:
			if absf(point.x)>.99 or point.y>2.84 or _retract<.69 and point.z<threshold_z-.185 and center.z>threshold_z-.18:
				best=center.lerp(end,(i-1.)/18.)
				break
			continue
		if point.z<threshold_z:continue
		var local_at:=_local(point)
		var floor_y:=_at(_sample(local_at)).y
		var top:=floor_y+(3.38 if link in [1,2] else 5.28)
		if not _eye_clear(local_at) or local_at.y>top:
			best=center.lerp(end,(i-1.)/18.)
			break
	return best

func pre_step(p:Dictionary,dt:float)->void:
	pos=_local(p.pos)
	_s=_sample(pos)
	if p.pos.z<threshold_z-3.:return
	if _deck:
		var before:=pos
		_ride_deck(dt)
		p.pos+=pos-before
	if link==2 and not _sill_open and _ride==1. and pos.z<=destination().z+2.79:
		unseal()
	_gates(dt)

func frame(p:Dictionary,dt:float)->void:
	pos=_local(p.pos)
	velocity=p.vel*basis
	_machinery()
	_s=_sample(pos)
	cycle=p.walk
	clock+=dt
	if branch:branch.tick(self,dt)
	_air.seek(clock,low_motion)
	surface.set_shader_parameter("player",pos)
	surface.set_shader_parameter("clock",.0 if low_motion else clock)
	surface.set_shader_parameter("access",open_t)
