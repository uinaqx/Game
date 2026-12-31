## Match the geometry passed to tutorial_scene.gd. Same field layout as
## the six underground maps, i.e. a 64 m deep floor and 20 probe layers.
extends SceneTree
const Survey=preload("location_probes.gd").Survey
const Builder=preload("res://combat/tutorial_build.gd")
const Room=preload("res://combat/tutorial_plan.gd")
const Site=preload("res://world/location.gd")

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args[0]=="save":
		var fields:=Image.create_from_data(320,1152,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes(args[1]))
		var texture:=ImageTexture.create_from_image(fields)
		quit(ResourceSaver.save(texture,"res://combat/tutorial_light.res",ResourceSaver.FLAG_COMPRESS))
		return
	var kit:=Survey.new()
	kit.configure(7,2)
	Builder.new().build(kit)
	var lights:=kit.windows
	for lamp in kit.lamps:lights.append(kit.source(lamp[0],lamp[1],lamp[2]))
	var data:={"lamps":lights,"solids":kit.solids,"key":kit.xyz(Site._SUN[7]),"blocks":Room.COVER}
	var file:=FileAccess.open(args[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	quit()
