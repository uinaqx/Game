## Uses the same environment, light response, air and shadow tiers as the
## evening warehouse. The independent layout supplies its own probe volume.
extends "res://world/location.gd"
const Survey=preload("res://combat/range_plan.gd")
const Builder=preload("res://combat/range_build.gd")
const Carriers=preload("res://combat/range_carriers.gd")
var _rack:Carriers
var _shutter:MeshInstance3D

func setup(_index:int,tier:int=1)->void:
	_id=1
	plan=Survey.map()
	quality=clampi(tier,0,3)
	_inside=true
	_wet=.33
	_light()
	var bake:Texture2D=load("res://combat/range_light.png")
	# Practice keeps an extra bank of unused probe rows below its first
	# volume. Scale UVs by this image, not by the warehouse texture.
	var atlas:=Vector4(30.,480.,96.,bake.get_height())
	for mat in [_paint,_print,_ground]:mat.set_shader_parameter("atlas",atlas)
	for mat in [_paint,_print]:mat.set_shader_parameter("bounce_map",bake)
	_ground.set_shader_parameter("lightmap",bake)
	_ground.set_shader_parameter("bed_color",Color("677174"))
	var k:=Kit.new()
	k.configure(_id,maxi(quality,1))
	var builder:=Builder.new()
	fixture_indices=builder.build(k)
	k.flush(self,_paint,_print,true)
	_shutter=MeshInstance3D.new()
	_shutter.name="Gallery"
	_shutter.mesh=builder.shutter()
	_shutter.material_override=_paint
	_shutter.visible=false
	add_child(_shutter)
	_wet_highlights(k.lamps)
	for node in get_children():
		if node is MeshInstance3D:node.layers=2|(node.layers&16)
	_weather=Air.new()
	_weather.name="Air"
	add_child(_weather)
	_weather.setup(_id,k.lamps,quality)
	_detail=get_node_or_null("Detail") as Node3D
	_rack=Carriers.new()
	_rack.name="Targets"
	add_child(_rack)
	_rack.setup(Survey.STATIONS.size())
	set_quality(quality)
	seek(0.)

func present(sim)->void:
	_shutter.visible=sim.remaining>0
	_rack.present(sim.foes,reduced)
