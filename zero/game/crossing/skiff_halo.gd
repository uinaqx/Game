## Small additive maintenance lamps share one draw per moving group.
extends RefCounted
var pts:=PackedVector3Array()
var corners:=PackedVector2Array()
var radius:=PackedVector2Array()
var colors:=PackedColorArray()

func put(p:Vector3,size:Vector2,col:Color)->void:
	for q:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		pts.append(p)
		corners.append(q)
		radius.append(size)
		colors.append(col)

func mesh()->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pts
	a[Mesh.ARRAY_TEX_UV]=corners
	a[Mesh.ARRAY_TEX_UV2]=radius
	a[Mesh.ARRAY_COLOR]=colors
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return out

# A tapered slice of humid air. Source and foot are in the same berth
# frame as the floodlight. UV describes the taper, UV2 carries a seed.
func shaft(top:Vector3,foot:Vector3,axis:Vector3,spread:Vector2,col:Color)->void:
	for q:Vector2 in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(1,1),Vector2(-1,1),Vector2(-1,0)]:
		pts.append(top.lerp(foot,q.y)+axis*q.x*lerpf(spread.x,spread.y,q.y))
		corners.append(q)
		radius.append(Vector2(top.z*.043,foot.x*.149))
		colors.append(col)
