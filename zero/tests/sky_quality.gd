## Usage: godot --headless --path game -s ../tests/sky_quality.gd
## Also works with --main-pack to check the exported texture and include.
## Omit --headless to measure clock wrap and rotation in the actual renderer.
extends SceneTree

const Atlas=preload("res://world/marine_clouds.png")
const Forecast=preload("res://world/marine_sky.gdshaderinc")
const Probes:=[
	preload("res://world/overcast.gdshader"),
	preload("res://front/field_sky.gdshader"),
	preload("res://crossing/roofs_sky.gdshader"),
	preload("res://shots/relay_harbour.gdshader"),
	preload("res://crossing/skiff_sky.gdshader")
]
var tested:=0
var errors:=0

func expect(ok:bool,label:String)->void:
	tested+=1
	if not ok:
		push_error("Sky: "+label)
		errors+=1

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var display:=DisplayServer.get_name()!="headless"
	expect(Atlas.get_width()>=1536 and Atlas.get_width()==Atlas.get_height(),"angular resolution")
	expect(Forecast.code.contains("coastal_sky"),"shader library")
	for effect in Probes:
		if display:
			var uniforms:Array=effect.get_shader_uniform_list().map(func(u):return u.name)
			expect("quality" in uniforms and "cloud_atlas" in uniforms,"compiled "+effect.resource_path)
		var material:=ShaderMaterial.new()
		material.shader=effect
		material.set_shader_parameter("cloud_atlas",Atlas)
		for tier in range(4):
			material.set_shader_parameter("quality",tier)
			expect(material.get_shader_parameter("quality")==tier,effect.resource_path+" tier "+str(tier))
		expect(material.get_shader_parameter("cloud_atlas")==Atlas,"shared texture")
	if display:await _render_test()
	print("Marine sky ",tested," checks, ",errors," errors")
	quit(int(errors>0))

func _capture(cam:Camera3D,material:ShaderMaterial,angle:float,drift:float)->Image:
	material.set_shader_parameter("drift",drift)
	cam.rotation=Vector3(.437,angle,0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

# Mean peak-channel change in 8-bit units. Sampling every seventh pixel
# keeps the readback test cheap while still measuring scattered glints.
func _delta(a:Image,b:Image)->float:
	var total:=.0
	var count:=0
	for j in range(0,a.get_height(),7):
		for i in range(0,a.get_width(),7):
			var d:=a.get_pixel(i,j)-b.get_pixel(i,j)
			total+=maxf(absf(d.r),maxf(absf(d.g),absf(d.b)))
			count+=1
	return 255.*total/float(count)

func _render_test()->void:
	var mat:=ShaderMaterial.new()
	mat.shader=Probes[1]
	mat.set_shader_parameter("cloud_atlas",Atlas)
	mat.set_shader_parameter("sun_dir",Vector3(-.493,.354,-.792).normalized())
	mat.set_shader_parameter("sun_color",Color(.967,.861,.848))
	mat.set_shader_parameter("cloud_cover",.35)
	mat.set_shader_parameter("horizon",Color(.792,.813,.859))
	mat.set_shader_parameter("zenith",Color(.137,.394,.584))
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var dome:=Sky.new()
	dome.sky_material=mat
	dome.radiance_size=Sky.RADIANCE_SIZE_32
	var env:=Environment.new()
	env.sky=dome
	env.background_mode=Environment.BG_SKY
	cam.environment=env
	for q in range(4):
		mat.set_shader_parameter("quality",q)
		var first:=await _capture(cam,mat,.33,.0)
		var drift:=_delta(first,await _capture(cam,mat,.33,1.))
		var wrap:=_delta(first,await _capture(cam,mat,.33-TAU,.0))
		var frame:=_delta(first,await _capture(cam,mat,.33,.00071/60.))
		var span:=_delta(first,await _capture(cam,mat,.33,.05))
		expect(drift<.08,"wind loop "+str(q))
		expect(wrap<.08,"360 degree yaw "+str(q))
		expect(frame<.23,"cloud shimmer "+str(q))
		# Explicitly advance the wind even on tiers that park it in-game.
		expect(span>2.,"clouds visible against the sky "+str(q))
	cam.free()
