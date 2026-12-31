## Shared outdoor battle. All trajectories are world space and only advance
## with the stage. A second seat sees the same salvos from another angle.
extends Node3D

signal cue(kind:String,at:Vector3,power:float)

const Units=preload("res://front/warfront_units.gd")
const Heat=preload("res://front/warfront_heat.gdshader")
const Lit=preload("res://front/warfront_unit.gdshader")
const Strip=preload("res://front/warfront_salvo.gdshader")
const Motor=preload("res://front/motor_pool.gd")
const Pyro=preload("res://front/warfront_plume.gdshader")
const KINDS:={"shell":1,"armor":2,"smoke":3,"strike":4,"hit":5,"water":6}
const CAP:=16
const FIELD:=AABB(Vector3(-450.,-20.,-430.),Vector3(900.,310.,810.))
const Y:=Vector3.UP
var _clock:=.0
var _wind:=.0
var _site:int
var _task:int
var _tier:=-1
var _steady:=false
var _pyro:ShaderMaterial
var _burn:MultiMeshInstance3D
var _blasts:MultiMeshInstance3D
var _heat:MultiMeshInstance3D
var _gusts:MultiMeshInstance3D
var _heater:ShaderMaterial
var _thermal_end:=-1.
var _flash:OmniLight3D
var _flash_at:=-1.
var _pending:=PackedFloat32Array()
var _seed:=0
var _fires:=0
var _ignited:=PackedFloat32Array([-1.,-1.])
var _air:MultiMesh
var _fleet:MultiMesh
var _battery:MultiMesh
var _muzzles:=PackedVector3Array()
var _targets:=PackedVector3Array()
var _pitch:=PackedFloat32Array()
var _salvos:MultiMesh
var _lines:=0
var _epoch:=.0
var _phase:=.0
var _prev:=.0
var _cycle:=0
var _started:=false
var _columns:Array[ArrayMesh]=[]
var _bursts:Array[ArrayMesh]=[]

static func _paint(shader:Shader,args:Dictionary)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=shader
	for arg in args:m.set_shader_parameter(arg,args[arg])
	return m

func _batch(label:String,model:Mesh,material:ShaderMaterial,count:int)->MultiMeshInstance3D:
	var n:=MultiMeshInstance3D.new()
	n.name=label
	n.layers=2
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override=material
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.use_colors=material.shader==Lit
	mm.mesh=model
	mm.instance_count=count
	if mm.use_colors:
		for i in count:mm.set_instance_color(i,Color.WHITE)
	mm.visible_instance_count=0
	mm.custom_aabb=FIELD
	n.multimesh=mm
	add_child(n)
	return n

# Pair each billboard with its channel and phase. One emitter, including
# all its sparks, needs just one transform and four numbers at runtime.
static func _cards(first:int,counts:Array)->ArrayMesh:
	var pos:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var id:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for channel in counts.size():
		# Keep the pressure ring behind the rising fireball.
		var j:int=[3,0,1,2,4,5][channel] if first==3 else channel
		for i in counts[j]:
			var start:=pos.size()
			for corner in 4:
				pos.append(Vector3.ZERO)
				uv.append(Vector2(1. if corner in [1,2] else -1.,1. if corner>1 else -1.))
				id.append(Vector2(first+j,float(i)/counts[j]))
			for offset in [0,1,2,0,2,3]:indices.append(start+offset)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=id
	arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func setup(stage)->void:
	var plan:Dictionary=stage.data
	_site=plan.site
	_task=stage.sim.task
	var haze:=Color(plan.horizon).lerp(Color(plan.sky),.23)
	_pyro=_paint(Pyro,{"grain":load("res://world/weave.png"),"sun":plan.sun_dir,
		"haze":haze,"fog":plan.fog,"gale":1.26 if _site==22 else .9})
	_pyro.render_priority=2
	for level in 3:
		_columns.append(_cards(0,[[9,3,0],[15,5,5],[22,7,13]][level]))
		_bursts.append(_cards(3,[[5,6,4,1,9,1],[8,12,6,1,21,1],[11,18,8,1,38,1]][level]))
	var locations:Array=plan.get("fires",[])
	_fires=locations.size()
	_burn=_batch("Fires",_columns[0],_pyro,_fires+2)
	_blasts=_batch("Bursts",_bursts[0],_pyro,CAP)
	_heater=_paint(Heat,{"grain":load("res://world/weave.png")})
	_heater.render_priority=-6
	_heat=_batch("Convection",QuadMesh.new(),_heater,CAP)
	_flash=OmniLight3D.new()
	_flash.name="Ignition"
	_flash.light_cull_mask=3
	_flash.light_color=Color("ff9f56")
	_flash.shadow_enabled=false
	_flash.visible=false
	add_child(_flash)
	_gusts=_batch("Gusts",_cards(9,[7,9]),_pyro,6)
	for i in 6:
		var p:=Vector3(.0,.0,2.-26.*i)
		_gusts.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		_gusts.multimesh.set_instance_custom_data(i,Color(.0,.0,fract_seed(i),.0))
	for i in _fires:
		var f:Vector4=locations[i]
		_ignite(i,Vector3(f.x,f.y,f.z),f.w,-30.)
	_pending.resize(CAP)
	_pending.fill(-1.)
	if _site!=23:_deploy(plan,haze)
	sync(stage,.0)

func _ignite(slot:int,p:Vector3,scale_m:float,start:float,source:int=-1)->void:
	_burn.multimesh.set_instance_transform(slot,Transform3D(Basis.from_scale(Vector3.ONE*scale_m),p))
	_burn.multimesh.set_instance_custom_data(slot,Color(start,.0,fract_seed(slot if source<0 else source),1.))

static func fract_seed(slot:int)->float:
	return fposmod(.273+float(slot)*.618034,1.)

func _wrecks(tanks:Array)->void:
	var count:=_fires
	for i in mini(tanks.size(),2):
		var tank:Dictionary=tanks[i]
		if not tank.down:
			_ignited[i]=-1.
			continue
		if _ignited[i]<0.:_ignited[i]=_clock
		var engine:=Motor.tank_at(_site,i,tank.age)+Vector3(.45,1.36,-1.9)
		_ignite(count,engine,1.03,_ignited[i],_fires+i)
		count+=1
	_burn.multimesh.visible_instance_count=count

func blast(p:Vector3,size:float,kind:String)->void:
	_burst(p,size,KINDS.get(kind,1),_clock)

func _burst(p:Vector3,size:float,kind:int,start:float)->void:
	var r:=clampf(size,.42,16.)
	var speed:=clampf(1.82/sqrt(r),.63,1.57)
	if kind==2:speed*=.79
	if kind==5:speed=2.43
	if kind==3:speed=1.73
	var end:=start+(1. if kind==5 else 3.25)/speed
	if _clock>=end:return
	# Reuse the first hole to keep the prefix drawn by both passes short.
	# If all slots are live retire the event closest to expiry.
	var slot:=0
	for j in CAP:
		if _pending[j]<=_clock:
			slot=j
			break
		if _pending[j]<_pending[slot]:slot=j
	_pending[slot]=end
	_seed=(_seed+1)%4096
	var mm:=_blasts.multimesh
	var pose:=Transform3D(Basis.from_scale(Vector3.ONE*r),p)
	var event:=Color(start,kind,fract_seed(_seed),speed)
	mm.set_instance_transform(slot,pose)
	mm.set_instance_custom_data(slot,event)
	var hot:=kind in [1,2,4] and r>1. and absf(p.x)<64. and p.y<10.
	if hot:
		_thermal_end=maxf(_thermal_end,start+1.37/speed)
		_flash.position=p+Y*minf(r*.37,2.4)
		_flash.omni_range=clampf(r*2.04,4.,15.)
		_flash_at=start
	_heat.multimesh.set_instance_transform(slot,pose)
	_heat.multimesh.set_instance_custom_data(slot,event if hot else Color(-9.,.0,.0,1.))
	mm.visible_instance_count=maxi(mm.visible_instance_count,slot+1)
	_blasts.visible=true

func _settings(stage)->void:
	_tier=stage.tier
	_steady=stage.reduced
	var level:=mini(2,_tier)
	_burn.multimesh.mesh=_columns[level]
	_blasts.multimesh.mesh=_bursts[level]
	_pyro.set_shader_parameter("steady",_steady)
	_pyro.set_shader_parameter("detail",level)
	_gusts.multimesh.visible_instance_count=6 if level>0 and not _steady else 0

func sync(stage,dt:float)->void:
	if _tier!=stage.tier or _steady!=stage.reduced:_settings(stage)
	_clock+=dt
	if not _steady:_wind+=dt
	if _site!=23:_frontline(stage.sim.task,dt)
	var battle=stage.sim.get("battle")
	if battle:_wrecks(battle.tanks)
	else:_burn.multimesh.visible_instance_count=_fires
	_pyro.set_shader_parameter("clock",_clock)
	_pyro.set_shader_parameter("wind",_wind)
	var last:=_blasts.multimesh.visible_instance_count
	while last>0 and _pending[last-1]<=_clock:last-=1
	_blasts.multimesh.visible_instance_count=last
	_blasts.visible=last>0
	_heat.visible=_tier>=2 and not _steady and last>0 and _clock<_thermal_end
	if _heat.visible:
		_heat.multimesh.visible_instance_count=last
		_heater.set_shader_parameter("clock",_clock)
	_flash.visible=_tier>0 and not _steady and _clock-_flash_at<.53
	if _flash.visible:_flash.light_energy=4.8*pow(1.-smoothstep(.015,.53,_clock-_flash_at),2.)

func _deploy(plan:Dictionary,haze:Color)->void:
	var paint:=_paint(Lit,{"grain":load("res://world/weave.png"),"sun":plan.sun_dir,"key":Color(plan.sun),"haze":haze,"fog":plan.fog})
	var ribbon:=_paint(Strip,{"grain":load("res://world/weave.png"),"haze":haze,"fog":plan.fog})
	_salvos=_batch("Salvos",Units.salvo(),ribbon,56).multimesh
	_battery=_batch("Batteries",Units.battery(),paint,4).multimesh
	_place_batteries()
	if _site==21:
		_air=_batch("Sweep",Units.fighter(),paint,6).multimesh
	else:
		_fleet=_batch("Patrol",Units.corvette(),paint,3).multimesh
		var wall:=_batch("Tidewall",Units.seawall(),paint,1).multimesh
		wall.set_instance_transform(0,Transform3D.IDENTITY)
		wall.visible_instance_count=1

func _frontline(task:int,dt:float)->void:
	if _task!=task:
		_task=task
		_epoch=_clock-dt
		_phase=.0
		_cycle=0
		_started=false
	var period:=31.7 if _site==21 else 24.6
	var elapsed:=_clock-_epoch
	var cycle:=floori(elapsed/period)
	# Keep the previous sample, not a reconstructed time. Subtracting
	# dt around the cycle boundary can replay a launch one frame later.
	_prev=_phase
	_phase=elapsed-cycle*period
	if dt>.0 and (not _started or cycle!=_cycle):
		_prev=-1.
		_started=true
	_cycle=cycle
	_lines=0
	_barrage(period)
	if _site==21:
		_air.visible_instance_count=0
		if not _steady:_sortie()
	else:_coast()
	_salvos.visible_instance_count=_lines

func _crossed(at:float)->bool:
	return _prev<at and _phase>=at

func _line(a:Vector3,b:Vector3,arc:float,width:float,style:int,t:float)->void:
	if _lines>=_salvos.instance_count:return
	var pose:=Transform3D(Basis.from_scale(Vector3(maxf(.001,arc),width,style)),a)
	var delta:=b-a
	_salvos.set_instance_transform(_lines,pose)
	_salvos.set_instance_custom_data(_lines,Color(delta.x,delta.y,delta.z,t))
	_lines+=1

# Salvos are integral functions of time. Even a long frame produces
# exactly one impact with the right elapsed age, never a second launch.
func _round(at:float,span:float,a:Vector3,b:Vector3,arc:float,style:int,radius:float,loud:bool)->void:
	var t:=(_phase-at)/span
	if t<0.:return
	if _crossed(at) and loud:cue.emit("launch" if style==3 else "tankshot",a,.68)
	if t<(1.94 if style==3 else 1.56):
		_line(a,b,arc,.294 if style==3 else .176,style,t)
	if _crossed(at+span):
		_burst(b,radius,6 if b.y<-.1 else 4,_clock-(_phase-at-span))
		if loud:cue.emit("blast",b,.79)

# Shoreside exchanges stay entirely beyond both ends of the infantry
# front. There are no untargetable silhouettes among the playable troops.
const HIGHWAY_BANKS:=[Vector3(-119.,2.,36.),Vector3(37.,17.,-202.),Vector3(-92.,2.,39.),Vector3(55.,22.,-206.)]
const FERRY_BANKS:=[Vector3(86.,2.,33.),Vector3(-73.,17.,-184.),Vector3(108.,2.,31.),Vector3(-49.,16.,-184.)]
const ELEVATION:=[23.,21.,32.,28.]

func _place_batteries()->void:
	var banks:=HIGHWAY_BANKS if _site==21 else FERRY_BANKS
	for i in banks.size():
		var p:Vector3=banks[i]
		var target:Vector3=banks[i^1]+Vector3(-4.+2.*i,.52,3.88)
		var direction:=target-p-Units.PIVOT
		var yaw:=Basis.looking_at(Vector3(direction.x,.0,direction.z),Y)
		var angle:=atan2(direction.y+4.*ELEVATION[i],Vector2(direction.x,direction.z).length())
		_muzzles.append(p+Units.PIVOT-yaw*Basis(Vector3.RIGHT,angle).z*Units.TUBE)
		_targets.append(target)
		_pitch.append(angle)
		_battery.set_instance_transform(i,Transform3D(yaw,p))
	_battery.visible_instance_count=banks.size()

func _barrage(period:float)->void:
	# Staggered exchanges give the opening shot a visible front and rear
	# plane. Use the same phase test as the jets to prevent duplicate bursts.
	for i in _muzzles.size():
		var kick:=.0
		if not _steady:
			var interval:=period/3.
			var beat:=floorf(_phase/interval)
			var offset:=i*1.42+.14
			var at:=beat*interval+offset
			var t:=_phase-at
			if t>=0.:
				var span:=2.11+.08*i
				_round(at,span,_muzzles[i],_targets[i],ELEVATION[i],4,3.47,false)
				kick=.63*(1.-smoothstep(.0,.55,t))
				for j in (1 if _tier==0 else 2):
					var fire:=t-.34*(j+1)
					if fire<0. or fire>span*.73:continue
					var end:=_targets[i]+Vector3(1.24*j,.48,-2.25*j)
					_line(_muzzles[i],end,ELEVATION[i],.178,1+i%2,fire/(span*.73))
					kick=maxf(kick,.43*(1.-smoothstep(.0,.32,fire)))
		_battery.set_instance_custom_data(i,Color(kick,_pitch[i],i%2,.0))

# A sweeping first element followed by a higher escort. At the two
# call points the axis moves with the road instead of chasing a camera.
func _jet(slot:int,t:float)->Transform3D:
	var wing:=slot%3
	var cover:=slot>=3
	var rank:=0. if wing==0 else 1. if wing==1 else -1.
	var u:=t-(2.13 if cover else .0)-.382*absf(rank)-.093*rank
	var aft:=.0 if _task==0 else -34. if _task==1 else -78.
	var side:=-1. if cover else 1.
	var climb:=maxf(.0,u+.1)
	var p:=Vector3(side*71.*u,19.6+1.56*u*u+climb*climb*12.96,-55.+aft-31.*u)
	p+=Vector3(.0,2.76*absf(rank),rank*20.)
	var lift:=3.12*u+25.92*climb
	if cover:
		# The returning element clears the ridge before dropping into the bay.
		var crest:=clampf((-u-.26)/1.35,.0,1.)
		p+=Vector3(.0,11.+30.*smoothstep(.0,1.,crest),-54.)
		lift-=30.*6.*crest*(1.-crest)/1.35
	if _cycle%2==1:p+=Vector3(.0,6.,-21.)
	var direction:=Vector3(side*71.,lift,-31.).normalized()
	var bank:=side*(.16+.18*rank-.91*smoothstep(-.8,1.18,u))
	return Transform3D(Basis.looking_at(direction,Y)*Basis(Vector3.BACK,bank),p)

func _sortie()->void:
	if _crossed(.0):cue.emit("overflight",_jet(0,.0).origin,1.)
	var t:=_phase-2.35
	if t<6.9:
		var wings:=3 if _tier==0 else 6
		for i in wings:
			var pose:=_jet(i,t)
			_air.set_instance_transform(i,pose)
			if t>4.92 or absf(pose.origin.x)>245.:continue
			var wake:=_jet(i,t-.89)
			var sag:=(wake.origin.y+pose.origin.y)*.5-_jet(i,t-.445).origin.y
			if _tier==0:
				_line(wake.origin,pose*Vector3(.0,.0,7.6),sag,.218,5,1.)
			else:
				for s in [-1.,1.]:
					var tip:=Vector3(s*7.83,-.13,3.78)
					_line(wake*tip,pose*tip,sag,.137,5,1.)
		_air.visible_instance_count=wings
	if _prev<4.5:
		for j in 4:
			var at:=1.77+j*.237
			var launch:=_jet(j%3,at-2.35)*Vector3(3.41,-.63,.34)
			var z:=-81.-j*14.-minf(48.,_task*34.)
			var strike:=Vector3(54.+j*2.31,14.7 if z>-154. else 18.8,z)
			_round(at,1.01-j*.051,launch,strike,1.77,3,6.4+j*.8,j%2==0)
	# A counter-battery salvo between the passes.
	for i in 3:
		var target:=Vector3(56.-i*1.95,13.3,-66.-i*36.)
		_round(11.73+i*1.23,1.98,Vector3(-112.,4.19,-135.),target,26.,4,6.9,i!=1)
	for i in 2:
		var gun:=Vector3(52.,6.,-127.)+Basis(Y,PI*-.382)*Vector3(.0,2.192,11.83)
		_round(21.47+i*.63,1.97,gun,Vector3(-54.-i*19.,-3.32,-85.),16.,4,5.8,i==0)

const PATROL:=[Vector3(103.,-2.15,-66.),Vector3(173.,-2.15,13.),Vector3(-159.,-2.15,7.)]
const BEARINGS:=[-.14,.53,-.92]

func _ship(i:int,t:float)->Transform3D:
	var a:=t*.84+2.38*i
	var basis:=Basis(Y,BEARINGS[i])*Basis(Vector3.BACK,.031*sin(a))
	var pos:Vector3=PATROL[i]+Y*.19*sin(a*.79)+basis.z*6.7*cos(.091*t+i)
	return Transform3D(basis,pos)

func _coast()->void:
	for i in PATROL.size():_fleet.set_instance_transform(i,_ship(i,_wind))
	_fleet.visible_instance_count=PATROL.size()
	if _steady:return
	# Opposing coastal batteries walk their fire past the harbour mouth.
	# The landing ship's route lies inside the two crossing arcs.
	for wave in 3:
		var index:=(wave+mini(1,_task))%3
		var boat:int=[0,2,1][index]
		var launch:=1.85+wave*7.97
		if _phase<launch or _prev>launch+7.91:continue
		for j in 4:
			var at:=launch+.34*j
			var pose:=_ship(boat,_wind+at-_phase)
			var rocket:=index!=0 or j==3
			var source:=pose*(Vector3(3.34,6.85,3.+j) if rocket else Units.BARREL)
			var target:=Vector3(-47.+j*9.,9.8,-174.)
			if index==1:target=Vector3(73.+j*13.,-2.1,-124.+j*4.)
			if index==2:target=Vector3(-129.+j*11.,-2.1,-127.)
			var rise:=46. if rocket else 27.
			_round(at,2.06+j*.062,source,target,rise+j*4.5,3 if rocket else 4,6.6,j%2==0)
		for j in 3:
			var at:=launch+3.79+j*.41
			var launch_p:=_muzzles[1+2*(wave%2)]
			var target:=Vector3(68.+j*7.86,-2.1,-53.-wave*26.+j*3.)
			if _task>0 and wave==0:target=Vector3(-83.-j*11.,-2.1,-60.+j*4.4)
			_round(at,1.67,launch_p,target,15.+j*2.68,4,5.2+j*.59,j==0)
