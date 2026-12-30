## Bake the static pieces of the three film sets into local mesh libraries.
## The second awakening reuses exactly the same library as the first.
## godot --headless --path game --script ../pipeline/cab_bake.gd
extends SceneTree

const Sets=preload("res://shots/cab_sets.gd")

func _initialize()->void:
	run.call_deferred()

# The staging builder retains an independent ring for each part so the
# Blender exporter can recover quads. Only the shipped mesh welds equal
# position, normal and tint tuples within each finish.
func _indexed(source:ArrayMesh)->ArrayMesh:
	var result:=ArrayMesh.new()
	for slot in source.get_surface_count():
		var weld:=SurfaceTool.new()
		weld.create_from(source,slot)
		weld.deindex()
		weld.index()
		weld.optimize_indices_for_cache()
		weld.commit(result)
		result.surface_set_material(slot,source.surface_get_material(slot))
		assert(result.surface_get_array_index_len(slot)==source.surface_get_array_index_len(slot))
	return result

func run()->void:
	var total:=0
	var failures:=0
	for group in ["title","home","wake"]:
		var holder:=Node3D.new()
		root.add_child(holder)
		var cache:=MeshLibrary.new()
		var start:=Time.get_ticks_usec()
		var scene:=Sets.new(holder,group,1,false,cache)
		var end:=Time.get_ticks_usec()
		var path:="res://shots/cab_"+str(group)+".res"
		var vertices:=0
		var tris:=0
		for i in cache.get_item_list():
			var mesh:=_indexed(cache.get_item_mesh(i))
			cache.set_item_mesh(i,mesh)
			for j in mesh.get_surface_count():
				vertices+=mesh.surface_get_array_len(j)
				tris+=mesh.surface_get_array_index_len(j)/3
		# A GDScript parse failure in any dependency can otherwise leave a
		# perfectly writable but empty library. Keep the existing file intact.
		if tris==0 or cache.get_item_list().size()!={"title":2,"home":2,"wake":5}[group]:
			push_error("Invalid scenery batch count for "+group)
			failures+=1
			holder.free()
			continue
		if ResourceSaver.save(cache,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			failures+=1
			holder.free()
			continue
		var data:=FileAccess.open(path,FileAccess.READ)
		print(group," trees ",cache.get_item_list().size()," vertices ",vertices," triangles ",tris," raw ",(end-start)/1000.,"ms saved ",data.get_length()," bytes")
		total+=data.get_length()
		holder.free()
		scene=null
	print("Cabin scenery cache: ",total," bytes")
	quit(int(failures>0))
