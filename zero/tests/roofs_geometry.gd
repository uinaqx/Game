## Mesh and camera check for the north-pier chase.
## godot --headless --path game --script ../tests/roofs_geometry.gd
extends SceneTree
const Game=preload("res://crossing/roofs.gd")
const Route=preload("res://crossing/roofs_path.gd")
const City=preload("res://crossing/roofs_city.gd")
const K=preload("res://crossing/roofs_mesh.gd")
var faults:=0
var checks:=0
var rays:=0
var surfaces:Array=[]
var camera:Camera3D
var stage:SubViewport
var city:City

func _check(pass_check:bool,msg:String)->void:
	checks+=1
	if pass_check:return
	faults+=1
	if faults<21:printerr("FAIL roof structure ",msg)

func _initialize()->void:
	_run.call_deferred()

func _inventory(route:Route,q:int)->void:
	var seen:={}
	var slots:={}
	var vertices:=0
	var invalid:=0
	for node in city.get_children():
		_check(not node is CollisionObject3D,"cosmetic node created a physics body")
		if not node is MeshInstance3D or not node.mesh is ArrayMesh:continue
		if node.name=="Drizzle" or node.name=="Lamps":continue
		var mesh:ArrayMesh=node.mesh
		_check(mesh.get_surface_count()==1,"batch split "+str(node.name))
		var a:=mesh.surface_get_arrays(0)
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var color:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var coords:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		vertices+=coords.size()
		for j in coords.size():
			if not coords[j].is_finite() or not normals[j].is_finite() or normals[j].length_squared()<.98:invalid+=1
			var slot:=roundi(color[j].a*255.)-1
			if slot<0 or slot>=route.pieces.size():continue
			slots[slot]=true
			if int(uv[j].x) not in [K.TAR,K.CATWALK]:continue
			var p:=route.pieces[slot]
			var point:Vector3=coords[j]+node.position
			_check(absf(point.y-p.top)<.001 and absf(p.clearance(point))<.002,"surface departed physical deck %d"%slot)
			seen[slot]=seen.get(slot,0)+1
		if q==2:
			var tri:=mesh.generate_triangle_mesh()
			if tri:surfaces.append([node,tri,mesh.get_aabb()])
	_check(invalid==0 and vertices>0,"finite arrays, invalid vertices %d"%invalid)
	_check(slots.size()==route.pieces.size(),"deck light assignments")
	for p in route.pieces:_check(seen.get(p.id,0)==4,"deck %d corners"%p.id)

func _lift_phase(route:Route)->void:
	for t:float in [7.19,.0,.54,18.726,2.313]:
		route.update(t)
		city.update(t,Vector3.ZERO,Vector3.ZERO,0,false)
		for p in route.moving:
			var lift:MeshInstance3D=city.get_node("Cradle"+str(p.id))
			var a:=lift.mesh.surface_get_arrays(0)
			var coords:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
			var corners:=0
			for j in coords.size():
				if int(uv[j].x)!=K.CATWALK:continue
				corners+=1
				var at:=coords[j]+lift.position
				_check(absf(p.clearance(at))<.002 and absf(p.top-at.y)<.001,"hoist out of phase at %f"%t)
			_check(corners==4,"missing hoist")

func _probe(a:Vector3,b:Vector3,id:int)->void:
	rays+=1
	for item in surfaces:
		var node:MeshInstance3D=item[0]
		var tri:TriangleMesh=item[1]
		var bounds:AABB=item[2]
		var start:=a-node.position
		var end:=b-node.position
		if not bounds.intersects_segment(start,end) is Vector3:continue
		var hit:=tri.intersect_segment(start,end)
		if not hit.is_empty():
			_check(false,"camera %s hit %s on deck %d toward %s at %s"%[a,node.name,id,b,hit.position+node.position])

func _chase(g:Game,fast:bool)->void:
	# The same input pilot and boom as in play. Raycast the rendered meshes,
	# including the trim that is deliberately outside movement collision.
	g.resume_at(0)
	g._coach.fast=fast
	var dt:=1./30.
	for j in 1600:
		if g.done:break
		g.demo_tick(dt)
		g.tick(dt)
		city.entry(g._door)
		city.update(g.clock,g.player.pos,g.captain.pos,g.player.last_floor,false)
		g.cam=camera
		g._camera(dt,j==0)
		g.cam=null
		for h:float in [.991,1.605]:
			_probe(camera.position,g.player.pos+Vector3.UP*h,g.player.last_floor)
	_check(g.done and g.mistakes==0,"replay failed")

func _run()->void:
	var g:=Game.new()
	g.setup(null,0)
	stage=SubViewport.new()
	stage.size=Vector2i(1280,720)
	root.add_child(stage)
	camera=Camera3D.new()
	stage.add_child(camera)
	var env:=Environment.new()
	camera.environment=env
	var last:=0
	for q in 3:
		g.route.update(7.19)
		var n:=g.route.bodies.size()
		city=City.new()
		stage.add_child(city)
		city.setup(camera,g.route,q)
		_check(g.route.bodies.size()==n and g.route.time==7.19,"visual construction altered route")
		_check(city.triangles>last and city.triangles<[86000,135000,157000][q],"geometry tier %d count %d"%[q,city.triangles])
		_check(city.batches<50,"static batching")
		last=city.triangles
		print("Rooftop tier ",q," · ",city.triangles," triangles · ",city.batches," batches")
		_inventory(g.route,q)
		_lift_phase(g.route)
		if q==2:
			for resolution in [Vector2i(1280,720),Vector2i(390,844)]:
				stage.size=resolution
				_chase(g,false)
				_chase(g,true)
		surfaces.clear()
		city.free()
		_check(camera.environment==env,"environment was not restored")
	stage.free()
	g.free()
	print("Roof structure · %d checks · %d camera rays · %d failures"%[checks,rays,faults])
	quit(int(faults>0))
