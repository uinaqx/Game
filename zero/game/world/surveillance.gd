## The three lamps follow the sight checks in Infiltration. Geometry for
## the shafts, receiver surfaces and flares stays resident in one draw per
## lamp. None of the travelling lights needs a shadow map or depth copy.
extends Node3D

const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const Sweep=preload("res://world/surveillance_sweep.gdshader")
const Indicator=preload("res://world/surveillance_panel.gdshader")
const Weave=preload("res://world/weave.png")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK="141a1c"
const SHALE="2e3736"
const IRON="49504e"
const ENAMEL="58665a"
const MIST="828e87"
const TIN="b5b8a7"
const SEAL="242626"
const STRAW="dcaa56"

var _paint:ShaderMaterial
var _heads:Array[Node3D]=[]
var _yokes:Array[Node3D]=[]
var _lamps:Array[ShaderMaterial]=[]
var _switches:Array[Node3D]=[]
var _panels:Array[ShaderMaterial]=[]
var _case:Node3D
var _palm:=Vector3.INF
var _release:=Vector3.ZERO
var _ping:Node3D
var _ping_mat:ShaderMaterial
var _exit:ShaderMaterial
var _last_power:=-1
var _spill:=OmniLight3D.new()

func _instance(parent:Node3D,mesh:Mesh,material:Material)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=material
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _mesh_kit()->Kit:
	var k:=Kit.new()
	k.layer=k.fine
	return k

# The post is outside the lanes. A cantilever carries the pan motor over
# the centre of the surveyed light position, leaving the path below clear.
func _arm(k:Kit,at:Vector3)->void:
	k.push(at,signf(at.x)*PI*.5)
	k.box(Vector3(.0,-2.371,2.375),Vector3(.322,7.13,.341),SHALE,F.STEEL,.018)
	k.box(Vector3(.0,-5.41,2.375),Vector3(.593,1.023,.622),IRON,F.CAST,.031)
	k.face(Vector3(.0,-5.025,2.058),-X*.522,Y*.178,STRAW,F.CAUTION)
	k.box(Vector3(.0,.977,1.116),Vector3(.371,.302,3.029),IRON,F.STEEL,.033)
	k.box(Vector3(.0,1.15,1.09),Vector3(.442,.062,3.077),MIST,F.INOX)
	k.box(Vector3(.0,.812,1.09),Vector3(.438,.059,3.067),SHALE)
	for s:float in [-1.,1.]:
		k.beam(Vector3(s*.12,-.571,2.379),Vector3(s*.12,.871,.461),.113,.131,IRON)
		k.face(Vector3(s*.189,.953,.667),Z*s*-.894,Y*.154,STRAW,F.CAUTION)
	k.tube(Vector3(.223,.885,2.019),Vector3(.223,-5.717,2.019),.044,"99543d",8,F.ENAMEL)
	for j in 5:
		var at_y:=.603-j*1.238
		k.box(Vector3(.081,at_y,2.246),Vector3(.491,.113,.594),IRON,F.STEEL,.017)
	k.cylinder(Y*.794,.32,.172,SHALE,14)
	k.cylinder(Y*.698,.268,.087,MIST,14,F.INOX)
	k.cylinder(Y*.647,.209,.094,DARK,12)
	# A wire guard surrounds the rotating warning beacon.
	k.cylinder(Y*1.237,.211,.125,DARK,10)
	k.cylinder(Y*1.411,.152,.264,"6e2019",10,F.GLASS)
	k.cylinder(Y*1.565,.193,.067,IRON,10)
	for i in 4:
		var pin:=X.rotated(Y,i*PI*.5)*.172
		k.tube(pin+Y*1.248,pin+Y*1.572,.014,SEAL,5)
	k.pop()

func _yoke()->ArrayMesh:
	var k:=_mesh_kit()
	k.box(Y*.542,Vector3(1.137,.154,.383),IRON,F.STEEL,.039)
	for s:float in [-1.,1.]:
		k.box(X*s*.492+Y*.266,Vector3(.134,.702,.328),ENAMEL,F.ENAMEL,.031)
		k.tube(X*s*.37,X*s*.583,.174,DARK,12,F.RUBBER)
		k.tube(X*s*.575,X*s*.631,.128,MIST,10,F.INOX)
		k.tube(X*s*.631,X*s*.651,.069,IRON,6)
	return k.fine.mesh()

func _lamp_head()->ArrayMesh:
	var k:=_mesh_kit()
	k.tube(-Z*.615,-Z*.42,.229,SHALE,16,F.STEEL,true,.351)
	k.tube(-Z*.421,Z*.412,.369,ENAMEL,16,F.ENAMEL)
	for j in range(4):
		var offset:=-.383+.073*j
		k.tube(Z*offset,Z*(offset+.035),.387,IRON,16,F.INOX,false)
	k.tube(Z*.168,Z*.283,.376,STRAW,16,F.ENAMEL,false)
	k.tube(Z*.36,Z*.548,.425,SHALE,16,F.STEEL)
	k.tube(Z*.504,Z*.572,.429,MIST,16,F.INOX,false)
	k.ring(Z*.573,.352,.431,IRON,16,F.INOX)
	k.tube(Z*.545,Z*.575,.357,"243136",16,F.GLASS)
	k.ring(Z*.576,.32,.336,TIN,16,F.INOX)
	for i in 8:
		var at:=Y.rotated(Z,TAU*i/8.)*.392
		k.tube(at+Z*.569,at+Z*.59,.018,TIN,6)
	k.box(-Y*.339-Z*.189,Vector3(.354,.155,.537),SHALE,F.STEEL,.026)
	return k.fine.mesh()

func _illumination(sim,index:int)->void:
	var at:Vector3=sim.TOWERS[index]
	var radius:float=sim.RADII[index]
	var k:=_mesh_kit()
	# In the shaft mesh XY is the normalised aperture and Z is the
	# interpolation parameter from the glass to the obstruction.
	for layer in 2:
		var scale:=1. if layer==0 else .686
		for j in 24:
			var a:=X.rotated(Z,j*TAU/24.)*scale
			var b:=X.rotated(Z,(j+1)*TAU/24.)*scale
			k.quad(a,b,b+Z,a+Z,Z,k.shade(Color.WHITE,layer))
	k.face(Vector3.ZERO,X,Y,TIN,2) # Moving deck footprint
	var lo:=PackedVector4Array()
	var hi:=PackedVector4Array()
	# Nearby faces catch the travelling light. Keep any cover tall enough
	# to hide a crouching player. Each of the three lanes has at most seven.
	for box:AABB in sim.space._boxes:
		if box.end.z<at.z-5.61 or box.position.z>at.z+5.61:continue
		if box.end.x< -13. or box.position.x>13.:continue
		if box.end.y>=.86 and lo.size()<8:
			lo.append(Vector4(box.position.x,box.position.z,box.end.y,0.))
			hi.append(Vector4(box.end.x,box.end.z,0.,0.))
		var center:=box.get_center()
		var h:=box.size*.5
		k.face(center+Y*(h.y+.014),X*box.size.x,-Z*box.size.z,TIN,3)
		for s:float in [-1.,1.]:
			if (at.x-center.x)*s>h.x:
				k.face(center+X*s*(h.x+.012),-Z*s*box.size.z,Y*box.size.y,TIN,3)
			if (at.z-center.z)*s>h.z:
				k.face(center+Z*s*(h.z+.012),X*s*box.size.x,Y*box.size.y,TIN,3)
	for style in range(4,8):k.face(Vector3.ZERO,X,Y,TIN,style)
	var m:=ShaderMaterial.new()
	m.shader=Sweep
	m.set_shader_parameter(&"weave",Weave)
	m.set_shader_parameter(&"source",at)
	m.set_shader_parameter(&"radius",radius)
	m.set_shader_parameter(&"count",lo.size())
	lo.resize(8)
	hi.resize(8)
	m.set_shader_parameter(&"lo",lo)
	m.set_shader_parameter(&"hi",hi)
	var light:=_instance(self,k.fine.mesh(),m)
	light.custom_aabb=AABB(Vector3(-13.5,-.2,at.z-6.),Vector3(27.,8.6,12.))
	_lamps.append(m)

func _display(parent:Node3D,k:Kit,id:int)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=Indicator
	material.set_shader_parameter(&"channel",id)
	_instance(parent,k.fine.mesh(),material)
	return material

func _cabinet(k:Kit,sim,index:int)->void:
	# Two different installations of one sealed reader. The western reader
	# stands on a pallet clamp. The eastern one clips to a container rib.
	var at:Vector3=sim.READERS[index]
	var facing:=.0 if index==0 else -PI*.5
	var tint:=STRAW if index==0 else "629e9a"
	k.push(at,facing)
	if index==0:
		k.box(Vector3(.0,.061,-.04),Vector3(.684,.133,.358),DARK,F.RUBBER,.026)
		k.box(Vector3(.0,.629,-.104),Vector3(.441,1.181,.226),IRON,F.ENAMEL,.019)
		k.box(Vector3(.0,.497,.027),Vector3(.374,.711,.067),ENAMEL,F.ENAMEL,.015)
		k.face(Vector3(.0,.567,.067),X*.269,Y*.298,DARK,F.GRILLE)
		k.face(Vector3(.0,.243,.068),X*.326,Y*.137,STRAW,F.CAUTION)
		k.box(Vector3(.0,1.179,-.298),Vector3(.708,.119,.501),IRON,F.STEEL,.016)
		for s:float in [-1.,1.]:
			k.tube(Vector3(s*.251,.098,.0),Vector3(s*.251,1.113,.0),.034,MIST,8,F.INOX)
	else:
		k.box(Vector3(.0,1.382,-.209),Vector3(.717,1.238,.212),SHALE,F.STEEL,.023)
		for s:float in [-1.,1.]:
			k.box(Vector3(.0,1.412+s*.446,-.179),Vector3(1.372,.115,.218),MIST,F.INOX,.014)
			for x:float in [-.61,.61]:
				k.tube(Vector3(x,1.412+s*.446,-.072),Vector3(x,1.412+s*.446,-.038),.039,IRON,6)
		k.tube(Vector3(-.307,1.89,-.127),Vector3(-.307,2.552,-.127),.022,SHALE,8)
		k.cylinder(Vector3(-.307,2.523,-.127),.036,.093,MIST,8)
		k.tube(Vector3(.167,.031,-.206),Vector3(.167,.99,-.206),.046,"a84f37",8,F.INOX)
	var center:=Y*1.424
	k.box(center,Vector3(.921,1.039,.29),SHALE,F.ENAMEL,.061)
	k.box(center+Z*.128,Vector3(.852,.936,.1),MIST,F.INOX,.031)
	k.box(center+Z*.168,Vector3(.799,.863,.068),IRON,F.ENAMEL,.017)
	k.box(Vector3(.0,1.577,.205),Vector3(.717,.478,.046),DARK,F.RUBBER,.018)
	k.box(Vector3(.0,1.577,.229),Vector3(.66,.422,.013),"101817",F.RUBBER)
	k.box(Vector3(.0,1.945,.069),Vector3(.978,.133,.531),tint,F.ENAMEL,.037)
	k.box(Vector3(.0,1.869,.184),Vector3(.776,.051,.204),DARK,F.RUBBER,.012)
	k.box(Vector3(.0,1.059,.197),Vector3(.644,.091,.069),DARK,F.RUBBER,.009)
	for s:float in [-1.,1.]:
		for j:float in [-1.,1.]:
			var rivet:=center+Vector3(s*.372,j*.394,.202)
			k.tube(rivet,rivet+Z*.014,.018,TIN,6,F.INOX)
		k.box(center+X*s*.454,Vector3(.103,.558,.379),tint,F.ENAMEL,.027)
		k.face(center+X*s*.507,-Z*s*.216,Y*.327,DARK,F.GRILLE)
	# Recessed badge slot and mechanical switch below the readout.
	k.box(Vector3(-.094,1.218,.209),Vector3(.472,.154,.061),SHALE,F.ENAMEL,.012)
	k.box(Vector3(-.094,1.21,.242),Vector3(.391,.049,.017),DARK,F.RUBBER,.005)
	k.text("应急电源" if index==0 else "远程控制",Vector3(-.094,1.266,.243),.048,TIN,.297,0.,true)
	k.tube(Vector3(.243,1.209,.19),Vector3(.243,1.209,.238),.103,DARK,14,F.RUBBER)
	k.ring(Vector3(.243,1.209,.24),.071,.091,MIST,16,F.INOX)
	k.pop()
	var local:=Node3D.new()
	add_child(local)
	local.position=at
	local.rotation.y=facing
	var button:=_mesh_kit()
	button.tube(Z*.207,Z*.284,.069,tint,14,F.ENAMEL)
	button.ring(Z*.286,.034,.042,TIN,12,F.LIT)
	var node:=_instance(local,button.fine.mesh(),_paint)
	node.position=Vector3(.243,1.209,0.)
	_switches.append(node)
	var panel:=_mesh_kit()
	panel.face(Vector3(.0,1.577,.238),X*.643,Y*.409,TIN,0)
	panel.face(Vector3(.0,1.861,.289),X*.688,Y*.038,TIN,1)
	panel.face(Vector3(.0,1.061,.234),X*.58,Y*.053,TIN,2)
	panel.face(Vector3(.0,1.864,.299),X*1.28,Y*.601,TIN,3)
	panel.face(Vector3(.0,.028,.682),X*1.53,-Z*1.413,TIN,4)
	_panels.append(_display(local,panel,index))

func _gate(k:Kit,sim)->void:
	# Arrow lamps on the stationary header light when either reader accepts.
	var p:=Vector3(0.,3.584,sim.layout.bounds.position.y-.14)
	k.box(p,Vector3(3.749,.55,.334),SHALE,F.ENAMEL,.047)
	k.box(p+Z*.154,Vector3(3.582,.417,.095),DARK,F.RUBBER,.018)
	k.text("安全出口",p+Z*.209,.278,TIN,1.38,.0,true)
	var status:=_mesh_kit()
	for s:float in [-1.,1.]:
		status.face(p+Z*.209+X*s*1.259,X*s*.799,Y*.326,TIN,5)
		status.face(p+Z*.229+X*s*1.259,X*1.671,Y*1.141,TIN,3)
	_exit=_display(self,status,2)

func _brass()->void:
	var k:=_mesh_kit()
	k.tube(-Z*.092,Z*.048,.04,"ac692e",12,F.INOX,true,.035)
	k.tube(-Z*.101,-Z*.089,.044,"fdbb5f",12,F.LIT)
	k.tube(-Z*.083,-Z*.077,.042,"724227",12,F.STEEL)
	k.tube(Z*.046,Z*.073,.035,"dc8f3d",12,F.INOX,true,.025)
	k.tube(Z*.069,Z*.096,.025,"e1ab5c",12,F.INOX)
	k.tube(Z*.095,Z*.097,.019,DARK,10)
	k.beam(-Z*.077+Y*.039,Z*.049+Y*.034,.012,.007,"fbd69c",F.LIT)
	_case=_instance(self,k.fine.mesh(),_paint)
	var glint:=_mesh_kit()
	glint.face(Vector3.ZERO,X*.51,Y*.46,TIN,6)
	glint.face(Vector3.ZERO,X*4.7,-Z*4.7,TIN,7)
	_ping=Node3D.new()
	add_child(_ping)
	_ping_mat=_display(_ping,glint,3)

func setup(stage)->void:
	var sim=stage.sim
	_paint=stage.scene._paint
	if sim.fortress:
		_spill.free()
		_brass()
		_present_shell(stage,sim)
		return
	var fixed:=_mesh_kit()
	var fork:=_yoke()
	var head:=_lamp_head()
	for i in sim.TOWERS.size():
		var p:Vector3=sim.TOWERS[i]
		_arm(fixed,p)
		var yoke:=_instance(self,fork,_paint)
		yoke.position=p
		_yokes.append(yoke)
		var lamp:=_instance(self,head,_paint)
		lamp.position=p
		_heads.append(lamp)
		_illumination(sim,i)
	for i in sim.READERS.size():_cabinet(fixed,sim,i)
	_gate(fixed,sim)
	fixed.flush(self,_paint,stage.scene._print)
	_brass()
	# One short-range, unshadowed return lights the operator's clothes when
	# caught in a sweep. Mask 1 leaves the yard's baked lighting untouched.
	_spill.light_cull_mask=1
	_spill.omni_range=4.
	_spill.light_specular=.48
	_spill.visible=false
	add_child(_spill)
	present(stage,0.)

func present(stage,_dt:float)->void:
	var sim=stage.sim
	if sim.fortress:
		_present_shell(stage,sim)
		return
	var active:bool=sim.lamp_on()
	var steady:bool=stage.reduced
	var clock:float=sim.elapsed
	var siren:=0.
	if sim.alert:
		siren=.78 if steady else .51+.45*sin(clock*5.6-sim._siren*3.6)
	var caught:=false
	for i in _lamps.size():
		var m:=_lamps[i]
		var p:Vector3=sim.TOWERS[i]
		var hit:Vector3=sim.lights[i]
		if active or _last_power==-1:
			var dir:=p.direction_to(hit)
			_heads[i].basis=Basis.looking_at(-dir,Y)
			_yokes[i].rotation.y=atan2(dir.x,dir.z)
			m.set_shader_parameter(&"target",hit)
			m.set_shader_parameter(&"clear",sim.light_clear[i])
		var delta:Vector3=sim.player.pos-hit
		var relevant:bool=sim.lit and Vector2(delta.x/1.21,delta.z).length()<=sim.RADII[i]+.18
		if relevant and active and stage.tier>0:
			var chest:Vector3=sim.player.pos+Y*(1.34-.55*sim.tuck)
			_spill.position=chest+chest.direction_to(p)*1.86
			_spill.light_color=Color("c9e8ff").lerp(Color("ffae65"),sim.exposure)
			_spill.light_energy=1.73+.57*sim.exposure
			caught=true
		m.set_shader_parameter(&"warning",sim.exposure if relevant else .0)
		m.set_shader_parameter(&"alarm",siren)
		m.set_shader_parameter(&"enabled",active)
		m.set_shader_parameter(&"clock",.0 if steady else clock)
		m.set_shader_parameter(&"budget",stage.tier==0)
		m.set_shader_parameter(&"height",.86 if sim.tuck>.58 else 1.44)
	_spill.visible=caught
	var age:float=2.3-sim.flash_key
	for i in _panels.size():
		var selected:bool=sim.power==i
		var state:=0 if sim.power<0 else (1 if selected else 2)
		var m:=_panels[i]
		m.set_shader_parameter(&"state",state)
		m.set_shader_parameter(&"clock",.0 if steady else clock)
		m.set_shader_parameter(&"feedback",1.-smoothstep(.02,.78,age) if selected else .0)
		_switches[i].position.z=(-.016-.026*(1.-smoothstep(.012,.21,age))) if selected else .0
	_exit.set_shader_parameter(&"state",1 if sim.power>=0 else 0)
	_exit.set_shader_parameter(&"clock",.0 if steady else clock)
	_last_power=sim.power
	_present_shell(stage,sim)

func _present_shell(stage,sim)->void:
	var air:bool=sim.throwing>0.
	_case.visible=air or sim.ringing>0.
	_ping.visible=_case.visible and sim.throwing<=sim.FLIGHT
	if not _case.visible:
		_palm=Vector3.INF;_release=Vector3.ZERO
		return
	if sim.throwing>sim.FLIGHT and stage.actors.has(0):
		_palm=stage.actors[0].point("hand_l")
		_case.position=_palm
		_case.rotation=Vector3(.3,-.18,.42)
		return
	if _palm.is_finite():
		_release=_palm-sim.arc_start
		_palm=Vector3.INF
	var t:float=sim.FLIGHT-sim.throwing
	var bounce:float=1.13-sim.ringing if not air else .0
	var spin:=t*19.+minf(.66,bounce)*6.3
	_case.position=sim.case_pos+_release*(1.-smoothstep(.0,.155,t))
	if not air:_case.position.y+=.146*absf(sin(bounce*17.3))*exp(-6.5*bounce)
	_case.basis=Basis(Y,spin)*Basis(X,(1.-smoothstep(.02,.27,bounce))*sin(spin*1.4))
	_ping.position=_case.position
	_ping_mat.set_shader_parameter(&"flight",air)
	_ping_mat.set_shader_parameter(&"clock",bounce)
