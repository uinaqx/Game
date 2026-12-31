## godot --headless --path game --script ../pipeline/inspection_graph.gd
## Bake only the static corner distances. Dynamic goals, raycasts, steering
## and the search / combat state all remain live on the simulation clock.
extends SceneTree
const Space=preload("res://combat/sim_space.gd")
const Routes=preload("res://front/routes.gd")
const Map=preload("res://world/layout.gd")
func _initialize()->void:
	if "market" in OS.get_cmdline_user_args():
		quit(0 if bake(16) else 1)
		return
	var passed:=true
	var fields:=range(Routes.FIRST,Routes.LAST+1)
	var selection=fields if "front" in OS.get_cmdline_user_args() else range(12)+[13]+fields
	if "coast" in OS.get_cmdline_user_args():selection=range(20,Routes.LAST+1)
	for index in selection:
		if not bake(index):passed=false
	quit(0 if passed else 1)

func bake(index:int)->bool:
	var layout:Dictionary=Routes.plan(index) if index>=14 else Map.map(index)
	if index==16 and not store(index,Routes.opened_market(layout)):return false
	return store(index,layout)

func store(index:int,layout:Dictionary)->bool:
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
