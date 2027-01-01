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
const Mount=preload("res://crossing/overwatch_mount.gd")
const DISTRICTS:=len(Port.SURVEY)
const PIECES:=DISTRICTS+11
var mount:Mount
var _steady:=false
var _task:={"site":23,"sun_dir":Vector3(-.45,.64,-.54).normalized(),"horizon":"8d908a","sky":"5d737e","fog":.002,"sun":"ffe6c8","fires":[]}
var _proxy
class Stage:
	var data:Dictionary={}
	var tier:=1
	var sim:={"task":0}
	var reduced:=false

# Native look-ahead runs the vertex writers off-thread, without accessing
# the scene or renderer. On cancellation we only wait for the current
# district. Web and synchronous entry share exactly the same batch layout.
class Survey:
	var lock:=Mutex.new()
	var cancelled:=false

	static func piece(index:int,route:Script,detail:bool)->Array:
		if index<DISTRICTS:return [Port.new().landscape(route,index,detail)]
		match index-DISTRICTS:
			0:return [Port.new().water()]
			1,2:return [Port.new().rescue(index-DISTRICTS-1)]
			3,4,5,6,7:
				var kind:=index-DISTRICTS-3
				return [Port.new().vehicle(kind),Port.new().armament(kind)]
			9:return [Port.new().ferry_shell(detail)]
			10:return Mount.sheets()
		return []

	func prepare(route:Script,detail:bool)->Array:
		var sheets:=[]
		for i in PIECES:
			lock.lock()
			var halt:=cancelled
			lock.unlock()
			if halt:break
			sheets.append(piece(i,route,detail))
		return sheets

var _survey:Survey
var _worker:Thread
var _sheets:Array=[]

func _exit_tree()->void:
	if _worker:
		_survey.lock.lock()
		_survey.cancelled=true
		_survey.lock.unlock()
		_worker.wait_to_finish()
		_worker=null
		_survey=null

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
	if g.streaming and not OS.has_feature("web"):
		_survey=Survey.new()
		_worker=Thread.new()
		if _worker.start(_survey.prepare.bind(g.get_script(),not _low),Thread.PRIORITY_LOW)!=OK:
			_worker=null
			_survey=null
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
	_light.directional_shadow_max_distance=230.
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
	if _worker:
		if _worker.is_alive():return false
		_sheets=_worker.wait_to_finish()
		_worker=null
		_survey=null
	if _part>=PIECES:
		_sheets.clear()
		refresh(g)
		return true
	# Consume a single district or rig at a time. Drop the CPU copy as
	# soon as it has been handed to the render server.
	var batch:Array
	if _sheets.is_empty():batch=Survey.piece(_part,g.get_script(),not _low)
	else:
		batch=_sheets[_part]
		_sheets[_part]=null
	var n:=DISTRICTS
	if _part<n:
		var district:=_piece(batch[0].mesh(),_tint)
		district.name="Yard%02d"%_part
	elif _part==n:
		_piece(batch[0].mesh(),_tint).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		var van:=_piece(batch[0].mesh(),m)
		van.name="Medic07" if i==0 else "Medic12"
		_vehicles.append(van)
		_base(Vector2(4.42,8.1))
	elif _part<=n+7:
		_hull.append(batch[0].mesh())
		_turret.append(batch[1].mesh())
	elif _part==n+8:
		for i in g.attackers.size():
			var unit:Dictionary=g.attackers[i]
			var material:=_ink(.75)
			_bodies.append(_piece(_hull[unit.kind],material))
			_guns.append(_piece(_turret[unit.kind],material,_bodies[i]))
			_base(Vector2(6.4,6.4) if unit.kind==1 else Vector2(4.58,7.42))
	elif _part==n+9:
		var ferry:=_piece(batch[0].mesh(),_tint)
		ferry.position=Port.SLIP
		ferry.name="WhitecapFerry"
	elif _part==n+10:
		mount=Mount.new()
		add_child(mount)
		var housing:=_ink(.0)
		housing.set_shader_parameter("aircraft",true)
		mount.setup(housing,batch)
	_part+=1
	return false

func refresh(g)->void:
	_light.shadow_enabled=g.quality>0
	_light.directional_shadow_max_distance=238.*g.flight.portrait
	for mat in _materials:
		mat.set_shader_parameter("detail",g.quality)
		mat.set_shader_parameter("steady",g.reduced)
	_proxy.tier=g.quality
	_proxy.reduced=g.reduced

func blast(p:Vector3,size:float,kind:String)->void:
	if _effects:_effects.blast(p,size,kind)

func impact_point(g,at:Vector2)->Vector3:
	# Sample once on trigger down. Use the hull's sight plane for a vehicle
	# shot, or extend the exact same ray to the concrete or sea for a miss.
	var sight:Vector3=g.point(at,g.flight.height(g))
	for unit in g.attackers:
		if unit.hp>.0 and unit.pos.distance_squared_to(at)<=27.8784:return sight
	var eye:Vector3=g.cam.global_position
	var ray:Vector3=(sight-eye)/(eye.y-sight.y)
	var deck:=sight+ray*(sight.y-.18)
	if Port.on_water(g,Vector2(deck.x,deck.z)):
		return sight+ray*(sight.y-Port.WATERLINE-.06)
	return deck

func fire(g,at:Vector3)->Vector3:
	return mount.fire(g,at)

func _tracer(a:Vector3,b:Vector3,eye:Vector3,base:float,tip:float,c:Color,fade:=.12)->void:
	var side:=(b-a).cross(a-eye).normalized()
	if side.length_squared()<.5:side=X
	for j:int in [0,1,2,0,2,3]:
		var end:=j in [1,2]
		_tracers.surface_set_color(c if end else Color(c,c.a*fade))
		_tracers.surface_add_vertex((b if end else a)+side*(tip if end else base)*(1. if j in [0,1] else -1.))

func _lines(g)->void:
	_tracers.clear_surfaces()
	if g.shells.is_empty() and g.reports.is_empty():return
	_tracers.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_tape)
	var eye:Vector3=g.cam.global_position
	for report in g.reports:
		var u:float=1.-report.left/.53
		var a:Vector3=g.point(report.from,report.height)
		var b:Vector3=g.point(report.to,1.06)
		_tracer(a.lerp(b,maxf(.0,u-.36)),a.lerp(b,u),eye,.073,.153,Color(1.52,.18,.049))
	for shell in g.shells:
		var u:float=clampf(1.-shell.left/shell.span,.0,1.)
		var a:Vector3=shell.from
		var b:Vector3=shell.impact
		var front:=a.lerp(b,u)
		var tail:=a.lerp(b,maxf(.0,u-.37))
		if u<.37:
			# The near end of the short exposure is still on the moving
			# airframe. The nose of the round never tracks the gunner.
			tail=mount.muzzle().lerp(tail,smoothstep(.24,.37,u))
		var width:float=clampf(eye.distance_to(front)*.00177,.017,.247)
		var narrow:float=clampf(eye.distance_to(tail)*.00115,.008,.177)
		if shell.weapon>0:
			width*=1.+shell.weapon*.86
			narrow*=1.+shell.weapon*.86
			_tracer(a,front,eye,narrow,width,Color(.87,.82,.69,.25),.16)
		# A short exposure keeps the adjacent muzzle visually connected to
		# the first frames of each shot under perspective foreshortening.
		_tracer(tail,front,eye,narrow*3.1,width*2.5,Color(1.,.4,.12,.21),.31)
		_tracer(tail,front,eye,narrow,width,Color(1.31,1.07,.57),.53)
		_tracer(front,a.lerp(b,minf(1.,u+.076)),eye,width,width*.39,Color(1.,.98,.88),1.)
	_tracers.surface_end()

func sync(g,dt:float)->void:
	if not _effects:return
	_tint.set_shader_parameter("clock",g.clock)
	var blend:=1. if g.thermal else .0
	if _steady!=g.reduced or not is_equal_approx(_light.directional_shadow_max_distance,238.*g.flight.portrait):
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
		var flash:=.0 if _steady else .58*maxf(.0,sin(g.clock*8.+i*PI))
		truck.material_override.set_shader_parameter("driver_signal",flash)
		_shadows[i].position=truck.position+Y*.044
		_shadows[i].rotation.y=truck.rotation.y
	for i in g.attackers.size():
		var a:Dictionary=g.attackers[i]
		var hull:=_bodies[i]
		var rig:=_guns[i]
		var lost:bool=a.hp<=.0
		hull.position=g.point(a.pos,-.245 if lost else -.086)
		hull.rotation=Vector3(.0,a.facing if a.kind in [0,3,4] else .0,.13 if lost else .0)
		rig.position=Y*(1.36 if a.kind==1 else 1.118)+Z*(.0 if a.kind==1 else 1.033)
		if a.kind==3:
			hull.position.y=Port.WATERLINE+(-1.32 if lost else .0 if _steady else .124*sin(g.clock*2.+i))
			rig.position=Y*1.69-Z*1.96
		elif a.kind==4:rig.position=Y*1.56
		rig.rotation.y=(g.clock*1.9 if not lost and a.kind==2 and not _steady else a.turn)-hull.rotation.y
		if lost:rig.rotation.x=-.6
		hull.material_override.set_shader_parameter("contact",-.4 if lost else .72)
		hull.material_override.set_shader_parameter("blink",.0 if _steady else a.shot*5.)
		_shadows[i+2].visible=a.kind!=3
		_shadows[i+2].position=hull.position+Y*(.23 if lost else .064)
		_shadows[i+2].rotation.y=hull.rotation.y
	mount.pose(g)
	_lines(g)
	_effects.sync(_proxy,dt)
