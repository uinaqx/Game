## The striped jacket, open dressing case and stretcher belong to the
## treatment team at the edge of the carriageway.
extends Node3D
const Operator=preload("res://cast/operator.gd")
const Kit=preload("res://front/platoon_kit.gd")
const Fabric=preload("res://world/fabric.gd")
const Aid=preload("res://front/road_aid.gd")
const UP:=Vector3.UP
var patient:Operator
var medic:Operator
var _time:=.0
var _close:=false
var _first:=true
var _station:MeshInstance3D
var _base:MeshInstance3D
var _pace:=.0
var _low:bool

func _body(actor:Operator)->void:
	actor._art.mesh=Kit.new().observer(_low)
	actor._material.set_shader_parameter("cloth_dye",Vector3.ONE)
	actor._gun.visible=false
	actor.weapon("none")
	actor.stain=.47

func setup(stage)->void:
	name="Triage"
	_low=stage.tier==0
	patient=Operator.new()
	patient.name="Observer"
	add_child(patient)
	patient.setup("guard",0)
	patient.face.free()
	patient.face=null
	_body(patient)
	medic=Operator.new()
	medic.name="Corpsman"
	add_child(medic)
	medic.setup("civil",mini(1,stage.tier))
	medic.weapon("none")
	medic._art.mesh=Kit.new().corpsman(medic._art.mesh,_low)
	medic._material.set_shader_parameter("cloth_dye",Vector3(.84,1.08,.95))
	var k:=Fabric.new()
	k.layer=k.structure
	var f=Fabric.Finish
	k.box(Vector3(-.36,.125,1.41),Vector3(.86,.245,.56),"2a5551",f.ENAMEL,.026)
	k.box(Vector3(-.36,.396,1.647),Vector3(.85,.414,.061),"446b63",f.STEEL,.017)
	for i in 7:
		var x:=-.652+i*.101
		k.box(Vector3(x,.279,1.32),Vector3(.078,.066,.224),"efead4",0,.005)
		k.tube(Vector3(x,.277,1.491),Vector3(x,.387,1.491),.036,"9cd1c5" if i%2==0 else "d2be91",8,f.GLASS)
		k.tube(Vector3(x,.38,1.491),Vector3(x,.405,1.491),.026,"e6ddd2",8)
	for offset in [-.68,-.067]:
		k.box(Vector3(offset,.154,1.12),Vector3(.09,.108,.034),"8b9790",f.INOX,.01)
	k.box(Vector3(-.36,.42,1.61),Vector3(.326,.081,.012),"ffebbc",f.LIT)
	k.box(Vector3(-.36,.42,1.61),Vector3(.084,.317,.013),"ffebbc",f.LIT)
	var at:=Vector3(-1.1,.0,-.18)
	for z in [-.35,.35]:
		k.tube(at+Vector3(-.4,.0,z),at+Vector3(-.4,.68,z),.023,"8fada0",8,f.INOX)
		k.tube(at+Vector3(-.4,.42,z-.16),at+Vector3(-.4,.42,z+.16),.023,"9ca9a3",8)
	k.box(at+Vector3(-.4,.65,0),Vector3(.81,.049,1.14),"377465",0,.02)
	k.box(at+Vector3(-.4,.7,0),Vector3(.72,.063,1.),"ddd9bd",0,.02)
	for z in [-.44,.44]:
		k.box(at+Vector3(-.4,.741,z),Vector3(.73,.032,.076),"d28137",0)
	for x in [-.794,-.006]:
		k.tube(at+Vector3(x,.65,-.733),at+Vector3(x,.65,.733),.037,"93ada6",10,f.STEEL)
	k.tube(at+Vector3(-.668,.67,.47),at+Vector3(-.668,2.,.47),.014,"a0b2ac",8,f.INOX)
	k.tube(at+Vector3(-.668,1.96,.47),at+Vector3(-.448,1.96,.47),.019,"a0b2ac",8)
	k.box(at+Vector3(-.507,1.805,.47),Vector3(.146,.223,.063),"a9d6c0",f.GLASS,.017)
	_station=MeshInstance3D.new()
	_station.mesh=k.layer.mesh()
	_station.material_override=stage.scene._paint
	_station.position=Aid.DOCTOR
	add_child(_station)
	_base=MeshInstance3D.new()
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment(){
	vec2 v=abs(UV-.5);
	float d=length(vec2(v.x,max(0.,v.y-.216)*1.61));
	ALBEDO=vec3(.052,.061,.077);
	ALPHA=.55*(1.-smoothstep(.02,.46,d));
}
"""
	var rect:=PlaneMesh.new()
	rect.size=Vector2(1.42,2.65)
	_base.mesh=rect
	_base.material_override=mat
	_base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_base)
	sync(stage,.0)

func sync(stage,dt:float)->void:
	var a=stage.sim.battle.aid
	_time+=dt
	_pace+=dt
	if _first or _low!=(stage.tier==0):
		if not _first:
			_low=stage.tier==0
			_body(patient)
		_first=false
	var p:Dictionary=a.patient
	var hauling:bool=a.haul.active()
	_close=p.pos.distance_squared_to(stage.sim.player.pos)<841. or stage.sim.partner.local
	if not hauling and not _close and _pace<.137 and dt>.0:return
	var span:=_pace
	_pace=.0
	patient.position=p.pos
	patient.rotation.y=p.yaw
	patient.visible=not a.evacuated
	_base.visible=patient.visible
	_base.position=p.pos+UP*.025
	_base.rotation.y=p.yaw
	if span>.0:patient.blend_step(span)
	patient.head_turn=Vector3(.065*sin(_time*2.8),.0,.0) if not hauling else Vector3.ZERO
	patient.locomotion(p.stride,p.walk)
	if hauling or a.saved:patient.release_grip(true)
	else:
		var reach:Vector3=patient.global_transform*Vector3(-.187,.47+.092*sin(_time*3.),.36)
		patient.grip(true,Transform3D(patient.global_basis,reach),.29)
	patient.pose(p.action,p.phase,p.amount,.0)
	var near:bool=not a.evacuated and (a.saved or p.pos.distance_to(Aid.DOCTOR)<3.1)
	var goal:=Aid.DOCTOR
	if near:
		var target:Vector3=p.pos+Vector3.BACK.rotated(UP,p.yaw)*.38
		var side:Vector3=target.direction_to(Aid.DOCTOR).slide(UP).normalized()
		if side.is_zero_approx():side=Vector3.LEFT
		goal=target+side*.83
	if span==.0 or medic.position.is_zero_approx():medic.position=goal
	else:medic.position=medic.position.move_toward(goal,span*2.6)
	var dir:Vector3=p.pos-medic.position
	medic.rotation.y=atan2(-dir.x,-dir.z)
	medic.head_turn=Vector3(.18 if near else .0,.0,.0)
	if near:
		for left in [true,false]:
			var touch:Vector3=p.pos+Vector3(.13 if left else -.12,.392+.023*sin(_time*11.),.315).rotated(UP,p.yaw)
			medic.grip(left,Transform3D(medic.global_basis,touch),.48)
	else:
		medic.release_grip(true)
		medic.release_grip(false)
	if span>.0:medic.blend_step(span)
	medic.pose("kneel",fposmod(_time*.65,1.),1.,-.3 if near else .0)
