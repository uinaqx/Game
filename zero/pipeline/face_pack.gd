## Intermediate conversion from the named role meshes to compressed, native
## Compatibility ArrayMesh resources. No image or import settings are needed.
extends SceneTree

func _initialize() -> void:
	var entries:=OS.get_cmdline_user_args()
	for i in range(0,entries.size(),2):
		var f:=FileAccess.open(entries[i],FileAccess.READ)
		if not f:
			push_error("Missing "+entries[i])
			quit(1)
			return
		var count:=f.get_32()
		var tris:=f.get_32()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=f.get_buffer(count*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=f.get_buffer(count*12).to_vector3_array()
		a[Mesh.ARRAY_COLOR]=f.get_buffer(count*16).to_color_array()
		a[Mesh.ARRAY_TEX_UV]=f.get_buffer(count*8).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=f.get_buffer(tris*12).to_int32_array()
		var lods:={}
		var variants:=f.get_32()
		for k in variants:
			var edge:=f.get_float()
			var count_lod:=f.get_32()
			lods[edge]=f.get_buffer(count_lod*12).to_int32_array()
		f.close()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
		mesh.custom_aabb=AABB(Vector3(-.25,-.18,-.25),Vector3(.50,.59,.53))
		var result:=ResourceSaver.save(mesh,entries[i+1],ResourceSaver.FLAG_COMPRESS)
		if result!=OK:
			push_error(error_string(result))
			quit(result)
			return
	quit()
