## Compare staged collision surfaces with Godot's reference triangle builder.
## Exercise instant, single-threaded, threaded and interrupted loads.
extends SceneTree
const Parts=preload("res://world/passage_build.gd")
const Link=preload("res://world/link_walk.gd")
const Hit=preload("res://world/travel_surface.gd")
const Transfer=preload("res://story/transfer.gd")
var checks:=0
var failed:=0
var surfaces:=0
var triangles:=0
var rng:=RandomNumberGenerator.new()
func _initialize():run.call_deferred()

func check(ok:bool,tag:String)->void:
	checks+=1
	if not ok:
		failed+=1
		if failed<9:printerr("FAIL ",tag)

func compare(mesh:ArrayMesh,label:String)->void:
	surfaces+=1
	check(mesh.has_meta(Hit.KEY),label+" staged")
	var generated:=mesh.generate_triangle_mesh()
	var cached:=Hit.fetch(mesh)
	check(cached!=null and generated!=null and cached!=generated,label+" independent tree")
	if not generated or not cached:return
	var faces:=generated.get_faces()
	check(not faces.is_empty() and cached.get_faces()==faces,label+" triangle order")
	triangles+=faces.size()/3
	for n in 20:
		var first:=3*rng.randi_range(0,faces.size()/3-1)
		var a:=faces[first]
		var b:=faces[first+1]
		var c:=faces[first+2]
		var middle:=(a+b+c)/3.
		var delta:=(a-b).cross(a-c).normalized()*.26
		check(cached.intersect_segment(middle+delta,middle-delta)==generated.intersect_segment(middle+delta,middle-delta),label+" ray "+str(n))

func run()->void:
	rng.seed=178100
	for ward in [false,true]:
		for tier in range(4):
			var parts:=Parts.new(ward,tier)
			var expected:=9 if ward else 4
			if tier%2==1:
				var t:=Thread.new()
				check(t.start(parts.prepare)==OK,"start")
				check(t.wait_to_finish()==parts,"thread result")
				check(parts.meshes.is_empty() and parts._built==expected,"no GPU work on worker")
			var count:=0
			var value:=.0
			while count<22:
				count+=1
				var before:=parts.meshes.size()
				var done:=parts.upload_one()
				check(parts.meshes.size()-before in [0,1],"bounded upload")
				check(parts.fraction()>value,"progress")
				value=parts.fraction()
				if done:break
			check(is_equal_approx(value,1.) and parts.meshes.size()==expected,"all surfaces")
			check(count==expected*(1 if tier%2==1 else 2),"native/web frame budget")
			check(parts._trees.all(func(i):return not i) and parts._data.all(func(i):return i==null),"released build arrays")
			check(not parts.kit.decks.is_empty() and not parts.kit.lamps.is_empty(),"collision and fixtures")
			for part:String in parts.meshes:compare(parts.meshes[part],part)
	for id in [0,1,11,2,3,4,12,6,13,14,8,9,10]:
		var t:=Thread.new()
		check(t.start(Link.survey.bind(id,1,false))==OK,"route "+str(id))
		var works=t.wait_to_finish()
		compare(works.finish(),"link "+str(id))
	for ward in [false,true]:
		var transfer:=Transfer.new()
		transfer.begin("walk",Callable(),-1,{})
		transfer.stage_walk(ward,0)
		var ref=weakref(transfer.prepared)
		transfer.close()
		check(not transfer.active and transfer.prepared==null and not transfer._approach and ref.get_ref()==null,"exit during load")
	print("Staged walks ",surfaces," meshes, ",triangles," triangles, ",checks," checks, ",failed," failures")
	quit(int(failed>0))
