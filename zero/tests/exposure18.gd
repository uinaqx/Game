## --headless --path game --script ../tests/exposure18.gd
## Verify the shared lighting parameters independent of GPU or window size.
extends SceneTree
const Exposure=preload("res://world/exposure.gd")
const Link=preload("res://world/link_walk.gd")
const Clinic=preload("res://world/passage.gd")
const Field=preload("res://front/field_scene.gd")
const Actor=preload("res://cast/operator.gd")
const Site=preload("res://world/location.gd")
const Sill=preload("res://world/threshold.gd")
var checks:=0
var failures:=0
var cam:Camera3D

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,subject:String)->void:
	checks+=1
	if ok:return
	failures+=1
	printerr("FAIL ",subject)

func _sound(_s:String,_gain:float,_pitch:float)->void:pass

# The compatibility driver uses smoothstep between the two depth bounds.
# This guards against accidentally reintroducing front-to-back exponential
# haze when changing the field profile or toggling the graphics preset.
func _veil(env:Environment,distance_m:float)->float:
	var depth:=smoothstep(env.fog_depth_begin,env.fog_depth_end,distance_m)
	return pow(depth,env.fog_depth_curve)*env.fog_density*env.fog_light_energy

func _room(id:int)->void:
	var field:=Field.new()
	root.add_child(field)
	field.setup(id,1)
	field.combat_key()
	var env:=field.environment()
	var side:=field.get_node("ApronFill") as DirectionalLight3D
	var direction:=side.basis
	for q in [1,2,3,0]:
		field.set_quality(q)
		cam.rotation.y+=.473
		field.seek(1.33)
		check(env.fog_enabled and env.fog_mode==Environment.FOG_MODE_DEPTH,"depth fog")
		check(_veil(env,5.)==.0 and _veil(env,20.)<.009 and _veil(env,45.)<.075,"clear first bay")
		check(_veil(env,116.)>.16,"weather survives in distance")
		check(side.basis.is_equal_approx(direction) and not side.shadow_enabled,"fixed bounce")
		check((side.light_cull_mask&Exposure.SUBJECTS)==Exposure.SUBJECTS and (side.light_cull_mask&2)==0,"actor-only fill")
		check(field._weather.mat.get_shader_parameter("fine_light")== (q==3),"weather tier")
		check(field._sun.shadow_enabled==(q>0),"shadow map budget")
		check(field._sky.get_shader_parameter("floodlit")== (id<18),"predawn light")
	field.split_view(true)
	check(not field._ground.get_shader_parameter("reflection"),"split reflections")
	field.free()

func _passage(serial:int)->void:
	var path:=Link.new()
	root.add_child(path)
	path.setup(cam,serial,1,false,_sound,"rifle",false)
	var light:Vector3=path.sun.global_basis.z
	if serial==4:light=light.rotated(Vector3.UP,PI)
	if serial==1:check(light.is_equal_approx(Site._YARD_SUN.normalized()),"inspection key")
	elif serial==3:
		var dir:Vector3=Field.Ops.plan(17).sun_dir
		check(light.is_equal_approx(dir.normalized()),"freight key")
	elif serial!=13:
		var dir:Vector3=Site._SUN[Exposure.RECEIVER[serial]]
		check(light.is_equal_approx(dir.normalized()),"connector key "+str(serial))
	for q in [1,3,0,2]:
		path.refresh_detail(q,false)
		check(path.sun.shadow_enabled==(q>0),"walkway shadow")
		check(bool(path.sun.light_cull_mask&2)==(q>0) and path.shell.layers==2,"no double sunlight")
		check(path._air.mat.get_shader_parameter("fine_light")== (q==3),"rain detail")
		check(cam.environment.ambient_light_color.is_equal_approx(Exposure.WALK_COLOR),"ambient match")
	path.free()
	cam.environment=null

func _adaptation()->void:
	var clinic:=Clinic.new()
	root.add_child(clinic)
	clinic.setup(cam,true,1,false,_sound,false,"rifle")
	var start:=clinic.sun.light_energy
	clinic.pos.z=-12.
	clinic._adapt_to_pier()
	var middle:=clinic.sun.light_energy
	clinic.pos.z=-14.
	clinic._adapt_to_pier()
	check(start<middle and middle<clinic.sun.light_energy,"walk through pier")
	clinic.pos.z=-5.
	clinic._adapt_to_pier()
	check(is_equal_approx(start,clinic.sun.light_energy),"reverse at pier")
	clinic.free()
	cam.environment=null
	var door:=Sill.new()
	root.add_child(door)
	var env:=Environment.new()
	door._env=env
	door._arrival_color=Exposure.DECK
	door._arrival_energy=.81
	door.free()
	check(env.ambient_light_color.is_equal_approx(Exposure.DECK) and is_equal_approx(env.ambient_light_energy,.81),"interrupt handoff")

func run()->void:
	cam=Camera3D.new()
	root.add_child(cam)
	for id in range(14,20):_room(id)
	for serial in Link.NAMES:_passage(serial)
	_adaptation()
	var rig:=Actor.new()
	root.add_child(rig)
	for role in ["hero","heavy","guard","doctor"]:
		rig.setup(role,3)
		var dye:Vector3=rig._material.get_shader_parameter("cloth_dye")
		check(rig.face._mat.get_shader_parameter("cloth_dye")==dye,"helmet and jacket")
		check((dye==Vector3.ONE)==(role in ["doctor","hero"]),"uniform dye only")
		check(rig._material.get_shader_parameter("detail")==3.,"close material detail")
	rig.free()
	cam.free()
	print("Exposure18 ",checks," checks, ",failures," issues")
	quit(int(failures>0))
