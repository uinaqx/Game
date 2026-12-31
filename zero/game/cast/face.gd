## Angular heads with articulated eyes and mouth, modeled in pipeline/face.py. The local origin lies at
## the atlas. +Y up, forward -Z, anatomical right +X. The eye line is .105 m.
extends Node3D

const Paint=preload("res://cast/face.gdshader")
const MESHES={
	"hero":"res://cast/face_hero.res",
	"doctor":"res://cast/face_doctor.res",
	"commander":"res://cast/face_commander.res",
	"chief":"res://cast/face_chief.res",
	"heavy":"res://cast/face_heavy.res",
	"guard":"res://cast/face_guard.res",
	"visor":"res://cast/face_visor.res",
	"helmet":"res://cast/face_helmet.res",
	"earpiece":"res://cast/face_earpiece.res"
}
# Lip-corner pull, brow rise, inner-brow rise, eye aperture, left/right
# asymmetry and muscle tension. The speaking channel is separate from mood.
const MOODS={
	"neutral":[0.,0.,0.,0.,.04,.0],
	"hope":[.36,.33,.29,.16,.25,.1],
	"fear":[-.53,.62,.82,.83,.06,.52],
	"sad":[-.51,-.15,.89,-.26,.12,.31],
	"anguish":[-.87,-.58,1.14,-.51,.25,1.],
	"stern":[-.21,-.19,-.77,-.37,-.09,.64],
	"numb":[-.14,.05,.04,.06,.09,.1],
	"smile":[.92,.13,.14,-.29,.21,.12],
	"closed":[-.02,-.2,.08,-.2,.0,.0],
	"alert":[-.08,.39,.08,.43,-.18,.19],
}
# Pigments are applied to the authored thread and moulded shell only.
# They never tint weapons, optics, skin or the environment.
static func dye(id:String)->Vector3:
	match id:
		"guard":return Vector3(1.032,1.111,.903)
		"heavy":return Vector3(1.043,1.109,1.158)
	return Vector3.ONE

var role:="bare"
var quality:=1
var head:MeshInstance3D
var visor:MeshInstance3D
var shell:MeshInstance3D
var radio:MeshInstance3D
var _mat:ShaderMaterial
var _unmasked:=false
# Match the body shader's hip-relative clipping planes during the vault
# reveal. Propagation is explicit from operator.gd, with no per-frame timer.
var cutline:=2.:
	set(value):
		if value==cutline:return
		cutline=value
		if _mat:_mat.set_shader_parameter("cutline",value)
var reveal_from:=-2.:
	set(value):
		if value==reveal_from:return
		reveal_from=value
		if _mat:_mat.set_shader_parameter("reveal_from",value)
var flash:=0.:
	set(value):
		if value==flash:return
		flash=value
		if _mat:_mat.set_shader_parameter("flash",clampf(value,0.,1.))
# Authored progress on the close-up grief cue. Zero in ordinary play.
var tears:=0.:
	set(value):
		if tears==value:return
		tears=value
		if _mat:_mat.set_shader_parameter("tears",clampf(value,0.,1.))
var _mood:=""
var _features:=Vector4.ZERO
var _gaze:=Vector2.ZERO
var articulation:=Vector3.ZERO:
	set(value):
		if articulation.is_equal_approx(value):return
		articulation=value
		if _mat:_mat.set_shader_parameter("articulation",value)

func _part(kind:String) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=kind.capitalize()
	part.mesh=load(MESHES[kind])
	# Eye-detail LOD is screen-space, so the same setup remains crisp in
	# low-FOV dialogue close-ups while the combat camera sheds invisible work.
	part.lod_bias=.73 if quality==0 else 1.
	part.material_override=_mat
	add_child(part)
	return part

func setup(who:String,level:int=1) -> void:
	for old in [head,visor,shell,radio]:
		if is_instance_valid(old):old.free()
	head=null
	visor=null
	shell=null
	radio=null
	role=who
	quality=clampi(level,0,2)
	flash=0.
	tears=0.
	cutline=2.
	reveal_from=-2.
	var tag:="hero" if role=="bare" else ("doctor" if role=="home" else role)
	if not MESHES.has(tag):tag="hero"
	_mat=ShaderMaterial.new()
	_mat.shader=Paint
	articulation=Vector3.ZERO
	var variant:=Vector3(float(tag=="doctor"),float(tag=="commander"),float(tag=="chief"))
	_mat.set_shader_parameter("person",variant)
	_mat.set_shader_parameter("detail",float(clampi(level,0,3)))
	_mat.set_shader_parameter("cloth_dye",dye(tag))
	_mat.set_shader_parameter("tears",clampf(tears,0.,1.))
	_mat.set_shader_parameter("cutline",cutline)
	_mat.set_shader_parameter("reveal_from",reveal_from)
	_mat.set_shader_parameter("flash",clampf(flash,0.,1.))
	head=_part(tag)
	_unmasked=tag not in ["guard","heavy"]
	if tag=="hero":
		visor=_part("visor")
		visor.visible=role=="hero"
	if tag=="chief":shell=_part("helmet")
	if tag in ["guard","heavy","chief"]:radio=_part("earpiece")
	_mood=""
	_features=Vector4.ZERO
	_gaze=Vector2.ZERO
	act("neutral",0.)

func goggles(on:bool) -> void:
	if is_instance_valid(visor):visor.visible=on

func earpiece(on:bool) -> void:
	if is_instance_valid(radio):radio.visible=on

func act(mood:String,t:float,mouth:float=0.,blink:float=0.,look:Vector2=Vector2.ZERO) -> void:
	if not _unmasked:return
	var v:Array=MOODS.get(mood,MOODS.neutral)
	var speaking:=clampf(mouth,0.,1.)
	var lid:=1. if mood=="closed" else clampf(blink,0.,1.)
	var tighten:float=v[5]
	var quiver:=sin(t*17.8+.52)*tighten*tighten*.056
	var features:=Vector4(lid,speaking,float(v[0])+quiver,float(v[1]))
	if features!=_features or mood!=_mood:
		_features=features
		_mat.set_shader_parameter("expression",features)
	if mood!=_mood:
		_mat.set_shader_parameter("control",Vector4(v[2],v[3],v[4],tighten))
		_mood=mood
	# Restrained refixations share the authored three-unit breath phase.
	# Both wake-ups reproduce the same beats. Combat aim, the last fixed
	# stare and the aperture of the iris scanner retain their exact marks.
	var target:=look
	if mood in ["smile","hope","sad","fear"]:
		var cycle:=fposmod(t,3.)
		var settle:=smoothstep(.54,.64,cycle)-smoothstep(1.12,1.26,cycle)
		var back:=smoothstep(2.09,2.19,cycle)-smoothstep(2.47,2.61,cycle)
		target+=(1.-lid)*Vector2(.043*settle-.028*back,.021*back-.016*settle)
	var gaze:=target.limit_length(1.)*Vector2(5.,3.5)
	if gaze!=_gaze:
		_gaze=gaze
		_mat.set_shader_parameter("gaze",gaze)
