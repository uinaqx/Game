## Private interchange for cab_studio.py. Godot groups the static film sets
## by finish, Blender exposes the named components before batching.
extends SceneTree

const Sets=preload("res://shots/cab_sets.gd")
const Builder=preload("res://shots/cab_forge.gd")
const Groups=["title","home","wake"]

func _initialize()->void:run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["dump","install"]:
		printerr("Use pipeline/cab_studio.py --make or --apply")
		quit(1)
		return
	if args[0]=="dump":
		var buffer:Dictionary={}
		for tag in Groups:buffer[tag]=_extract(tag)
		var file:=FileAccess.open(args[1],FileAccess.WRITE)
		file.store_string(JSON.stringify(buffer))
		file.close()
		print("Exported all three sets")
	else:
		var buffer:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		var libraries:Dictionary={}
		for tag in Groups:libraries[tag]=_rebuild(tag,buffer[tag])
		for tag in Groups:
			var path:="res://shots/cab_"+str(tag)+".res"
			var err:=ResourceSaver.save(libraries[tag],path,ResourceSaver.FLAG_COMPRESS)
			if err!=OK:
				printerr("Error saving ",path," ",err)
				quit(1)
				return
			print("Installed ",tag," scenery")
	quit()

func _v(p:Vector3)->Array:return [p.x,p.y,p.z]

func _extract(tag:String)->Dictionary:
	var host:=Node3D.new()
	root.add_child(host)
	var stock:=MeshLibrary.new()
	var stage:=Sets.new(host,tag,1,false,stock)
	var layers:=[]
	for i in stock.get_item_list():
		var mesh:ArrayMesh=stock.get_item_mesh(i)
		var marks:Array=stage._f.pieces[i]
		var items:=[]
		var surface:=0
		for style in marks[-1][1].size():
			if marks[-1][1][style]==0:continue
			var data:=mesh.surface_get_arrays(surface)
			var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var c:PackedColorArray=data[Mesh.ARRAY_COLOR]
			var k:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			items.append([style,Marshalls.raw_to_base64(v.to_byte_array()),Marshalls.raw_to_base64(n.to_byte_array()),Marshalls.raw_to_base64(c.to_byte_array()),Marshalls.raw_to_base64(k.to_byte_array())])
			surface+=1
		layers.append({"batch":stock.get_item_name(i),"index":i,"surfaces":items,"parts":marks})
	var lights:=[]
	var panels:=[]
	for obj in host.get_children():
		if obj is MeshInstance3D and str(obj.name) in ["Recording","Route"]:
			var quad:QuadMesh=obj.mesh
			panels.append([str(obj.name),_v(obj.position),_v(obj.basis.x*quad.size.x*.5),_v(obj.basis.y*quad.size.y*.5)])
		if obj is Light3D:
			var l:Light3D=obj
			var spot:=l as SpotLight3D
			lights.append(["SPOT" if spot else "POINT",_v(l.position),_v(-l.basis.z),_v(Vector3(l.light_color.r,l.light_color.g,l.light_color.b)),l.light_energy,spot.spot_angle if spot else .0])
	var c:=stage.env.background_color
	var tint:=stage.env.ambient_light_color
	host.free()
	return {"layers":layers,"lights":lights,"panels":panels,"sky":[c.r,c.g,c.b],"fill":[tint.r,tint.g,tint.b],"energy":stage.env.ambient_light_energy}

func _rebuild(tag:String,groups:Array)->MeshLibrary:
	var lib:=MeshLibrary.new()
	var styles:=Builder.new(null)
	var original:MeshLibrary=load("res://shots/cab_"+tag+".res")
	assert(groups.size()==original.get_item_list().size())
	for group in groups:
		var i:=int(group.index)
		assert(original.get_item_name(i)==group.batch)
		var mesh:=ArrayMesh.new()
		for row in group.surfaces:
			var v:=Marshalls.base64_to_raw(row[1]).to_vector3_array()
			var n:=Marshalls.base64_to_raw(row[2]).to_vector3_array()
			var c:=Marshalls.base64_to_raw(row[3]).to_color_array()
			var k:=Marshalls.base64_to_raw(row[4]).to_int32_array()
			assert(v.size()==n.size() and v.size()==c.size() and k.size()%3==0)
			var data:=[]
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX]=v
			data[Mesh.ARRAY_NORMAL]=n
			data[Mesh.ARRAY_COLOR]=c
			data[Mesh.ARRAY_INDEX]=k
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh.surface_set_material(mesh.get_surface_count()-1,styles._powder[int(row[0])])
		assert(mesh.get_surface_count()>0)
		lib.create_item(i)
		lib.set_item_name(i,group.batch)
		lib.set_item_mesh(i,mesh)
	return lib
