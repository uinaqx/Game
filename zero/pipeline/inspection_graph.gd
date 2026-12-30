## godot --headless --path game --script ../pipeline/inspection_graph.gd
## Bake only the static corner distances. Dynamic goals, raycasts, steering
## and the search / combat state all remain live on the simulation clock.
extends SceneTree
const Space=preload("res://combat/sim_space.gd")
const Map=preload("res://world/layout.gd")
func _initialize()->void:
	var passed:=true
	for index in (range(14,20) if "front" in OS.get_cmdline_user_args() else [0,1,2,3,4,5,6,7,8,9,10,11,13,14,15,16,17,18,19]):
		if not bake(index):passed=false
	quit(0 if passed else 1)

func bake(index:int)->bool:
	var layout:Dictionary=preload("res://front/routes.gd").plan(index) if index>=14 else Map.map(index)
	var s:=Space.new(layout,false)
	var data:=Resource.new()
	var values:=PackedFloat32Array()
	for row in s.costs:values.append_array(row)
	data.set_meta(&"survey",s.footprint())
	data.set_meta(&"nodes",s.corners)
	data.set_meta(&"dist",values)
	var err:=ResourceSaver.save(data,Space.table_path(layout),ResourceSaver.FLAG_COMPRESS)
	print("Site ",index,": ",s.corners.size()," corners, ",values.size()," distances, status ",err)
	return err==OK
