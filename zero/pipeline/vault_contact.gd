## Two monochrome light probes packed into a single small floor/worktop map.
## Read only by the horizontal surfaces. No runtime query or extra draw pass.
extends RefCounted

const N:=256
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SAMPLE_COUNT:=18

func _trace(stage:Node3D,chunks:Array)->TriangleMesh:
	var triangles:=PackedVector3Array()
	for key in chunks:
		var batch:=stage.get_node(key) as MeshInstance3D
		triangles.append_array(batch.mesh.get_faces())
	var hull:=TriangleMesh.new()
	hull.create_from_faces(triangles)
	return hull

func _reduce(hull:TriangleMesh,p:Vector3,span:float,fan:PackedVector3Array)->float:
	var open:=.0
	for dir in fan:
		var hit:Dictionary=hull.intersect_segment(p,p+dir*span)
		if not hit.is_empty():
			var delta:=p.distance_to(hit.position)
			open+=1.-smoothstep(span*.04,span,delta)
	return 1.-open/float(fan.size())

func bake(stage:Node3D,path:String)->Error:
	var bay:=_trace(stage,["Clinic","Archive","Outpost"])
	var desk:=_trace(stage,["Archive","Records"])
	var light:=Image.create_empty(N,N,false,Image.FORMAT_RG8)
	var fan:=PackedVector3Array()
	for i in SAMPLE_COUNT:
		var w:=(i+.48)/SAMPLE_COUNT
		var a:=2.39996*i
		fan.append(Vector3(sqrt(w)*cos(a),sqrt(1.-w),sqrt(w)*sin(a)))
	for i in N:
		for j in N:
			var uv:=(Vector2(j+.5,i+.5)/N)-Vector2(.5,.5)
			# Room is symmetric about X=0, floor spans [-11.5,-0.5] m.
			var p:=Vector3(uv.x*11.,.006,uv.y*11.-6.)
			var a:=1.
			if absf(p.x)>1.3 or p.z< -4.71:a=_reduce(bay,p,1.41,fan)
			# The terminal is rotated ninety degrees clockwise. A shorter
			# probe resolves the pen, spring clip, mouse cable and the print.
			var q:=Vector3(3.428-uv.y*1.541,.9539,-4.46+uv.x*2.595)
			var b:=_reduce(desk,q,.149,fan)
			light.set_pixel(j,i,Color(a,b,0.))
	light.generate_mipmaps()
	return ResourceSaver.save(ImageTexture.create_from_image(light),path,ResourceSaver.FLAG_COMPRESS)
