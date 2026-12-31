## Survey camera, vehicle rigs and the artillery trail. Keep a single
## 3-D scene and change the exposure of its materials when switching optics.
extends Node3D
const Port=preload("res://crossing/overwatch_port.gd")
const Filter=preload("res://crossing/overwatch_ink.gdshader")
const Plumes=preload("res://front/warfront.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var _part:=0
var _materials:Array[ShaderMaterial]=[]
var _bodies:Array[MeshInstance3D]=[]
var _guns:Array[MeshInstance3D]=[]
var _vehicles:Array[MeshInstance3D]=[]
var _shadows:Array[MeshInstance3D]=[]
var _low:bool
var _heat:=1.
var _hull:=[]
var _turret:=[]
var _tint:ShaderMaterial
var _smudge:ShaderMaterial
var _footprint:PlaneMesh
var _light:DirectionalLight3D
var _effects:Plumes
var _tracers:=ImmediateMesh.new()
var _tape:StandardMaterial3D
var _steady:=false
var _task:={"site":23,"sun_dir":Vector3(-.45,.64,-.54).normalized(),"horizon":"8d908a","sky":"5d737e","fog":.002,"sun":"ffe6c8","fires":[]}
var _proxy
class Stage:
	var data:Dictionary={}
	var tier:=1
	var sim:={"task":0}
	var reduced:=false

func _ink(hot:float)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Filter
	m.set_shader_parameter("grain",load("res://world/weave.png"))
	m.set_shader_parameter("heat",_heat)
	m.set_shader_parameter("contact",hot)
	m.set_shader_parameter("steady",_steady)
	_materials.append(m)
	return m

func _piece(mesh:Mesh,medium:Material,parent:Node=null)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=medium
	if parent:parent.add_child(part)
	else:add_child(part)
	return part

func _base(s:Vector2)->void:
	var shadow:=_piece(_footprint,_smudge)
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.scale=Vector3(s.x,1.,s.y)
	_shadows.append(shadow)

func setup(g)->void:
	name="CoastalCamera"
	_low=g.quality==0
	_steady=g.reduced
	_heat=1. if g.thermal else .0
	_tint=_ink(.0)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("18353b")
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_exposure=1.
	g.cam.environment=env
	_light=DirectionalLight3D.new()
	_light.light_color=Color("ffe4c4")
	_light.light_energy=1.08
	_light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	_light.directional_shadow_max_distance=244.
	_light.shadow_normal_bias=.81
	_light.shadow_bias=.022
	_light.shadow_opacity=.89
	add_child(_light)
	_light.look_at(-_task.sun_dir,Y)
	_smudge=ShaderMaterial.new()
	_smudge.shader=Shader.new()
	_smudge.shader.code="""
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
	vec2 p=abs(UV-.5)*2.;
	float d=length(max(p-vec2(.33,.45),vec2(0.))*vec2(1.43,1.75));
	ALBEDO=vec3(.024,.037,.045);
	ALPHA=.59*(1.-smoothstep(.08,.91,d));
}
"""
	_footprint=PlaneMesh.new()
	_footprint.size=Vector2.ONE
	_tape=StandardMaterial3D.new()
	_tape.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_tape.vertex_color_use_as_albedo=true
	_tape.cull_mode=BaseMaterial3D.CULL_DISABLED
	_tape.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_tape.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var part:=_piece(_tracers,_tape)
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build(g)->bool:
	var n:=Port.SURVEY.size()
	if _part<n:
		var district:=_piece(Port.new().landscape(g,_part,not _low),_tint)
		district.name="Yard%02d"%_part
	elif _part==n:
		_piece(Port.new().water(),_tint).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_proxy=Stage.new()
		_proxy.data=_task
		_proxy.tier=g.quality
		_proxy.reduced=g.reduced
		_effects=Plumes.new()
		add_child(_effects)
		_effects.setup(_proxy)
	elif _part<=n+2:
		var i:=_part-n-1
		var m:=_ink(.48)
		var van:=_piece(Port.new().rescue(i),m)
		van.name="Medic07" if i==0 else "Medic12"
		_vehicles.append(van)
		_base(Vector2(4.42,8.1))
	elif _part<=n+5:
		var idx:=_part-n-3
		_hull.append(Port.new().vehicle(idx))
		_turret.append(Port.new().armament(idx))
	elif _part==n+6:
		for i in g.attackers.size():
			var unit:Dictionary=g.attackers[i]
			var material:=_ink(.75)
			_bodies.append(_piece(_hull[unit.kind],material))
			_guns.append(_piece(_turret[unit.kind],material,_bodies[i]))
			_base(Vector2(6.4,6.4) if unit.kind==1 else Vector2(4.58,7.42))
	else:
		refresh(g)
		return true
	_part+=1
	return false

func refresh(g)->void:
	_light.shadow_enabled=g.quality>0
	for mat in _materials:
		mat.set_shader_parameter("detail",g.quality)
		mat.set_shader_parameter("steady",g.reduced)
	_proxy.tier=g.quality
	_proxy.reduced=g.reduced

func blast(p:Vector3,size:float,kind:String)->void:
	if _effects:_effects.blast(p,size,kind)

func _tracer(a:Vector3,b:Vector3,width:float,color:Color)->void:
	var dx:=a.direction_to(b).cross(Vector3(.0,137.,69.).normalized()).normalized()*width
	for j:int in [0,1,2,0,2,3]:
		var tip:=j in [1,2]
		_tracers.surface_set_color(color if tip else Color(color,.067))
		_tracers.surface_add_vertex((b if tip else a)+dx*(1. if j in [0,1] else -1.))

func _lines(g)->void:
	_tracers.clear_surfaces()
	if g.shells.is_empty() and g.reports.is_empty():return
	_tracers.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_tape)
	for report in g.reports:
		var u:float=1.-report.left/.53
		var a:Vector3=g.point(report.from,2.34)
		var b:Vector3=g.point(report.to,1.06)
		_tracer(a.lerp(b,maxf(.0,u-.36)),a.lerp(b,u),.116,Color(1.52,.18,.049))
	for shell in g.shells:
		var u:float=1.-shell.left/g.DELAY
		var a:Vector3=g.point(shell.from,31.)
		var b:Vector3=g.point(shell.to,.05)
		_tracer(a.lerp(b,maxf(.0,u-.28)),a.lerp(b,u),.146,Color(1.7,1.58,.87))
	_tracers.surface_end()

func sync(g,dt:float)->void:
	if not _effects:return
	var blend:=1. if g.thermal else .0
	if _steady!=g.reduced:
		_steady=g.reduced
		refresh(g)
	if not is_equal_approx(blend,_heat):
		_heat=move_toward(_heat,blend,dt*9. if dt>0. and not _steady else 1.)
		for mat in _materials:mat.set_shader_parameter("heat",_heat)
	for i in 2:
		var truck:=_vehicles[i]
		truck.position=g.point(g.vans[i],.024)
		truck.rotation.y=g.facing(g.progress-i*g.LEAD)
		truck.material_override.set_shader_parameter("clock",g.clock)
		var flash:float=g._driver_signal if i==0 else .0
		truck.material_override.set_shader_parameter("driver_signal",flash)
		_shadows[i].position=truck.position+Y*.044
		_shadows[i].rotation.y=truck.rotation.y
	for i in g.attackers.size():
		var a:Dictionary=g.attackers[i]
		var hull:=_bodies[i]
		var rig:=_guns[i]
		var lost:bool=a.hp<=.0
		hull.position=g.point(a.pos,-.245 if lost else -.086)
		hull.rotation=Vector3(.0,a.facing if a.kind==0 else .0,.13 if lost else .0)
		rig.position=Y*(1.36 if a.kind==1 else 1.118)+Z*(.0 if a.kind==1 else 1.033)
		rig.rotation.y=(g.clock*1.9 if not lost and a.kind==2 and not _steady else a.turn)-hull.rotation.y
		if lost:rig.rotation.x=-.6
		hull.material_override.set_shader_parameter("contact",-.4 if lost else .72)
		hull.material_override.set_shader_parameter("blink",.0 if _steady else a.shot*5.)
		_shadows[i+2].position=hull.position+Y*(.23 if lost else .064)
		_shadows[i+2].rotation.y=hull.rotation.y
	_lines(g)
	_effects.sync(_proxy,dt)
