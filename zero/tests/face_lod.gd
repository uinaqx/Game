## Optional rendered check under the Compatibility driver. Run with an
## otherwise empty viewport, --resolution 1280x720. The camera moves from
## a close-up to the gameplay distance. The last view should use the
## compact third index buffer automatically, without changing the shader.
extends SceneTree

const Face=preload("res://cast/face.gd")
var failed:=0

func _initialize()->void:start.call_deferred()

func start()->void:
	if DisplayServer.get_name()=="headless":
		print("Run face_lod.gd with a graphics device.")
		quit()
		return
	var camera:=Camera3D.new()
	var face:=Face.new()
	var light:=DirectionalLight3D.new()
	root.add_child(camera)
	root.add_child(face)
	root.add_child(light)
	light.light_energy=1.6
	light.look_at_from_position(Vector3(2,4,-4),Vector3.ZERO)
	camera.fov=59.
	camera.current=true
	root.mesh_lod_threshold=1.
	var folders:=OS.get_cmdline_user_args()
	if not folders.is_empty():DirAccess.make_dir_recursive_absolute(folders[0])
	var batches:=0
	for role in ["bare","doctor","commander","chief"]:
		face.setup(role)
		face.rotation.y=.31
		var counts:=[]
		for d in [.45,1.6,3.75,7.75]:
			camera.look_at_from_position(Vector3(0,.1,-d),Vector3(0,.1,0))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var n:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			counts.append(n)
			batches=maxi(batches,root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			if not folders.is_empty():
				root.get_texture().get_image().save_png(folders[0]+"/lod_"+role+"_"+str(roundi(d*100.))+".png")
		# The security chief also wears his two independent rigid attachments.
		# Account for their exact cost at every distance. The hair and face
		# are the only parts that own the native expression index buffers.
		var gear:=0
		for part in [face.radio,face.shell,face.visor]:
			if is_instance_valid(part) and part.visible:
				gear+=int(part.mesh.surface_get_array_index_len(0)/3.)
		if gear>1500 or counts[0]>4800:failed+=1
		for i in counts.size():counts[i]-=gear
		# Small angular heads now fit the entire close-up in 3,400 triangles.
		# Verify useful reductions rather than rewarding dense tessellation.
		if counts[0]<1800 or counts[0]>3400 or counts[-1]>counts[0]*.36 or counts[-1]<450:failed+=1
		for i in 3:
			if counts[i+1]>=counts[i]:failed+=1
		print("Face LOD ",role," ",counts," gear ",gear)
	if batches>3:failed+=1
	print("Native face LOD draws ",batches," failures ",failed)
	light.free()
	camera.free()
	face.free()
	quit(1 if failed else 0)
