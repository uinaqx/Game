## Capture the same rigid kit as range_scene.gd for the offline light bake.
extends SceneTree
const Survey=preload("location_probes.gd").Survey
const Builder=preload("res://combat/range_build.gd")
const Plan=preload("res://combat/range_plan.gd")
const Site=preload("res://world/location.gd")

func _initialize()->void:
	var kit:=Survey.new()
	kit.configure(1,2)
	Builder.new().build(kit)
	var lights:=kit.windows
	for lamp in kit.lamps:lights.append(kit.source(lamp[0],lamp[1],lamp[2]))
	var data:={"lamps":lights,"solids":kit.solids,"key":kit.xyz(Site._SUN[1]),"blocks":Plan.COVER}
	var file:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	quit()
