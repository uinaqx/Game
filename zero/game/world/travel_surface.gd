## An immutable mesh may have several moving instances (e.g. the two
## bridge leaves). All ray queries use the child's current local transform.
## Build the CPU acceleration tree directly from this surface's vertices
## and index order. No readback, rendering device or live nodes on a worker.
extends RefCounted
const KEY:=&"_travel_hits"
static func build(points:PackedVector3Array,indices:PackedInt32Array)->TriangleMesh:
	if points.is_empty() or indices.is_empty():return null
	var faces:=PackedVector3Array()
	faces.resize(indices.size())
	for i in indices.size():faces[i]=points[indices[i]]
	var tree:=TriangleMesh.new()
	if not tree.create_from_faces(faces):return null
	return tree

static func attach(mesh:ArrayMesh,tree:TriangleMesh)->void:
	if tree:mesh.set_meta(KEY,tree)

static func fetch(mesh:Mesh)->TriangleMesh:
	if mesh.has_meta(KEY):return mesh.get_meta(KEY)
	return mesh.generate_triangle_mesh()
