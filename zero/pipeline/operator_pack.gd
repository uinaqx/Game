## Offline conversion only. Read tightly packed float arrays produced by operator_bake.py.
extends SceneTree

func _initialize() -> void:
	var options := OS.get_cmdline_user_args()
	if options.is_empty() or options.size()%2:
		push_error("Expected source/destination pairs from operator_bake.py")
		quit(1)
		return
	for i in range(0, options.size(), 2):
		var f := FileAccess.open(options[i], FileAccess.READ)
		if f==null:
			push_error("Unable to open operator stream "+options[i])
			quit(1)
			return
		var count := f.get_32()
		var indices := f.get_32()
		if count<3 or indices<3 or indices%3 or f.get_length()!=8+48*count+4*indices:
			push_error("Invalid operator vertex or index stream "+options[i])
			quit(1)
			return
		var channels: Array = []
		channels.resize(Mesh.ARRAY_MAX)
		channels[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
		channels[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
		channels[Mesh.ARRAY_TEX_UV] = f.get_buffer(count * 8).to_vector2_array()
		channels[Mesh.ARRAY_COLOR] = f.get_buffer(count * 16).to_color_array()
		channels[Mesh.ARRAY_INDEX] = f.get_buffer(indices * 4).to_int32_array()
		f.close()
		# UV.x carries the right-index marker in its fractional bits and UV.y
		# carries the blend fraction. Keep float UVs along with compact colours.
		var mesh := ArrayMesh.new()
		# Prevent a random scene-local suffix in otherwise identical revisions.
		mesh.resource_scene_unique_id = options[i + 1].get_file().get_basename()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, channels)
		if mesh.get_surface_count()!=1:
			push_error("Failed to create single operator surface "+options[i])
			quit(1)
			return
		# Cover all poses and weapon reaches in the common actor coordinate frame.
		mesh.custom_aabb = AABB(Vector3(-2.7, -0.3, -2.8), Vector3(5.4, 4.9, 5.6))
		var code := ResourceSaver.save(mesh, options[i + 1], ResourceSaver.FLAG_COMPRESS)
		if code != OK:
			push_error(error_string(code))
			quit(1)
			return
		print(options[i + 1].get_file(), "  ", count, " vertices, ", indices / 3, " triangles")
	quit()
