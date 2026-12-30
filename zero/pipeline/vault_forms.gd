## Geometry helpers adapted from the earlier game's procedural workbench.
## All assembly is offline. In the game the static set is a compressed scene.
extends RefCounted
enum { PAINT, STEEL, CONCRETE, FLOOR, LAMP, GLASS, STATUS, ALERT, SCAN, SHADE, SCREEN, SIGN, BRASS, READER, PROGRESS, OPTIC, TRACE, SLEEVE, CYLINDER, PAPER, CLOTH, LINOLEUM, MONITOR, BACKLIGHT, INJECTOR, PATINA }
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const N := Vector2.ZERO
const V := Vector2.DOWN
const U := Vector2.RIGHT
const PAIRS := [Vector2(1, 1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]
var frame := Transform3D.IDENTITY
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _color := PackedColorArray()
var _finish := PackedVector2Array()
var _indices := PackedInt32Array()
var _facet_ends:=PackedInt32Array()

func origin(position: Vector3, basis := Basis.IDENTITY) -> void:
	frame = Transform3D(basis, position)

func reset() -> void:
	frame = Transform3D.IDENTITY

func _vertex(p: Vector3, n: Vector3, color: Color, coat: int, _uv: Vector2) -> void:
	_points.append(frame*p)
	_normals.append(frame.basis*n)
	_color.append(color)
	_finish.append(Vector2(coat,0))

func _index(a:int, b:int, c:int) -> void:
	_indices.append(a)
	_indices.append(c)
	_indices.append(b)

func tri(a:Vector3,b:Vector3,c:Vector3,color:Color,coat:=PAINT) -> void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	var i:=_points.size()
	_facet_ends.append(i+3)
	_vertex(a,n,color,coat,N)
	_vertex(b,n,color,coat,U)
	_vertex(c,n,color,coat,V)
	_index(i,i+1,i+2)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,coat:=PAINT,from:=0.,to:=1.) -> void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	var i:=_points.size()
	_facet_ends.append(i+4)
	_vertex(a,n,color,coat,Vector2(from,0))
	_vertex(b,n,color,coat,Vector2(to,0))
	_vertex(c,n,color,coat,Vector2(to,1))
	_vertex(d,n,color,coat,Vector2(from,1))
	_index(i,i+1,i+2)
	_index(i,i+2,i+3)

func tile(p:Vector3,u:Vector3,v:Vector3,color:Color,coat:=PAINT) -> void:
	var h:=u*.5
	var k:=v*.5
	quad(p-h-k,p+h-k,p+h+k,p-h+k,color,coat)

func box(p:Vector3,size:Vector3,color:Color,coat:=PAINT,basis:=Basis.IDENTITY) -> void:
	var x:=basis.x*size.x
	var y:=basis.y*size.y
	var z:=basis.z*size.z
	tile(p+.5*x,-z,y,color,coat)
	tile(p-.5*x,z,y,color,coat)
	tile(p+.5*y,x,-z,color,coat)
	tile(p-.5*y,x,z,color,coat)
	tile(p+.5*z,x,y,color,coat)
	tile(p-.5*z,-x,y,color,coat)

func beam(a:Vector3,b:Vector3,w:float,h:float,color:Color,coat:=PAINT) -> void:
	var axis:Vector3=(b-a).normalized()
	var u:=axis.cross(Y if absf(axis.y)<.95 else Z).normalized()
	box(.5*(a+b),Vector3(w,h,a.distance_to(b)),color,coat,Basis(u,axis.cross(u),axis))

## Rounded rectangle in XY, extruded toward +Z. A narrow bevel catches light.
func plate(p:Vector3,size:Vector3,r:float,color:Color,coat:=PAINT,basis:=Basis.IDENTITY,steps:=3) -> void:
	var inset:=minf(minf(size.z*.23,r*.33),.013)
	var n:=4*(steps+1)
	var lim:=Vector2(size.x,size.y)*.5-Vector2.ONE*r
	var back:=PackedVector3Array()
	var ring:=PackedVector3Array()
	var cap:=PackedVector3Array()
	var z:=basis.z*size.z*.5
	for j in 4:
		var corner:Vector2=PAIRS[j]*lim
		for k in steps+1:
			var radial:=Vector2.from_angle((float(j)+float(k)/float(steps))*PI*.5)
			var start:=p+basis.x*corner.x+basis.y*corner.y
			var ray:=basis.x*radial.x+basis.y*radial.y
			back.append(start+ray*r-z)
			ring.append(start+ray*r+z-basis.z*inset)
			cap.append(start+ray*(r-inset)+z)
	for i in n:
		var j:=(i+1)%n
		quad(back[i],back[j],ring[j],ring[i],color,coat)
		quad(ring[i],ring[j],cap[j],cap[i],color.lightened(.091),coat)
		tri(p+z,cap[i],cap[j],color,coat)
		tri(p-z,back[j],back[i],color,coat)

func cross_axis(axis: Vector3) -> Vector3:
	return (Y if absf(axis.y)<.97 else Z).cross(axis).normalized()

## Profile sections contain (radius, axial distance) from base toward the cap.
func lathe(p:Vector3,axis:Vector3,sections:Array,color:Color,coat:=STEEL,n:=18) -> void:
	var u:=cross_axis(axis)
	var v:=axis.cross(u)
	var spokes:=PackedVector3Array()
	for i in n:
		var a:=TAU*i/n
		spokes.append(u*cos(a)+v*sin(a))
	for k in range(1, sections.size()):
		var a:Vector2=sections[k-1]
		var b:Vector2=sections[k]
		var lower:=p+a.y*axis
		var upper:=p+b.y*axis
		for j in n:
			var r:=spokes[j]
			var s:=spokes[(j+1)%n]
			if a.x<.00001:
				tri(lower,upper+s*b.x,upper+r*b.x,color,coat)
			elif b.x<.00001:
				tri(lower+r*a.x,lower+s*a.x,upper,color,coat)
			else:
				var first:=_points.size()
				quad(lower+r*a.x,lower+s*a.x,upper+s*b.x,upper+r*b.x,color,coat)
				# Cylinders keep a hard shoulder and tangential wall normals.
				if n>=12 and absf(a.y-b.y)>.00001:
					var slope:=(a.x-b.x)/(b.y-a.y)
					var left:=frame.basis*(r+axis*slope).normalized()
					var right:=frame.basis*(s+axis*slope).normalized()
					_normals[first]=left
					_normals[first+1]=right
					_normals[first+2]=right
					_normals[first+3]=left

func sleeve(p:Vector3,axis:Vector3,r:float,length:float,color:Color,coat:=STEEL,n:=14) -> void:
	var h:=length*.5
	lathe(p,axis,[Vector2(r,-h),Vector2(r,h)],color,coat,n)

func barrel(p:Vector3,axis:Vector3,r:float,length:float,color:Color,coat:=STEEL,n:=14,r2:=-1.) -> void:
	var h:=length*.5
	lathe(p,axis,[Vector2(0,-h),Vector2(r,-h),Vector2(r if r2<0. else r2,h),Vector2(0,h)],color,coat,n)

func rod(a:Vector3,b:Vector3,r:float,color:Color,coat:=STEEL,n:=7,r2:=-1.) -> void:
	if a.distance_squared_to(b)<.0000001:return
	barrel((a+b)*.5,a.direction_to(b),r,a.distance_to(b),color,coat,n,r2)

func disc(p:Vector3,axis:Vector3,r:float,color:Color,coat:=PAINT,n:=12) -> void:
	lathe(p,axis,[Vector2(r,0),Vector2(0,0)],color,coat,n)

func hoop(p:Vector3,axis:Vector3,r:float,t:float,color:Color,coat:=STEEL,n:=16,sides:=5) -> void:
	var shape:=[]
	for j in sides+1:
		shape.append(Vector2(r+t*cos(TAU*j/sides),t*sin(TAU*j/sides)))
	lathe(p,axis,shape,color,coat,n)

func ring(p:Vector3,axis:Vector3,r:float,t:float,color:Color,coat:=STEEL,n:=24) -> void:
	lathe(p,axis,[Vector2(r,0.),Vector2(r-t,0.)],color,coat,n)

func oval(p:Vector3,r:Vector3,color:Color,coat:=PAINT,steps:=12,rows:=7,basis:=Basis.IDENTITY) -> void:
	var points:=PackedVector3Array()
	for k in range(1,rows):
		var a:=PI*float(k)/rows
		for j in steps:
			var yaw:=TAU*float(j)/steps
			var q:=Vector3(cos(yaw)*sin(a),-cos(a),sin(yaw)*sin(a))
			points.append(p+basis*(r*q))
	for j in steps:
		var k:=(j+1)%steps
		tri(p-basis.y*r.y,points[j],points[k],color,coat)
		for l in rows-2:
			var u:=(l*steps)+j
			var v:=(l*steps)+k
			quad(points[u],points[u+steps],points[v+steps],points[v],color,coat)
		var end:=(rows-2)*steps
		tri(p+basis.y*r.y,points[end+k],points[end+j],color,coat)

# Local occlusion of bevels, recesses and the enclosures around the equipment.
# Bake each moving component separately. Inset the ray origin toward its own
# triangle so shared corners do not get a dark seam from the adjacent face.
# No new texture, UV atlas or runtime queries. Alpha is the unoccluded fraction.
func _bake_ambient(span:float)->void:
	var faces:=PackedVector3Array()
	faces.resize(_indices.size())
	for i in _indices.size():faces[i]=_points[_indices[i]]
	var hull:=TriangleMesh.new()
	if not hull.create_from_faces(faces):return
	var samples:=16
	var hemisphere:=PackedVector3Array()
	for i in samples:
		var h:=(float(i)+.43)/samples
		var yaw:=i*2.39996
		hemisphere.append(Vector3(cos(yaw)*sqrt(h),sin(yaw)*sqrt(h),sqrt(1.-h)))
	var index:=0
	for next in _facet_ends:
		# Geometry builder emits unique corners for each triangle or quad.
		var mid:=Vector3.ZERO
		for i in range(index,next):mid+=_points[i]
		mid/=float(next-index)
		var n:=_normals[index]
		var u:=cross_axis(n)
		var axes:=Basis(u,n.cross(u),n)
		var kind:=int(_finish[index].x)
		if kind in [PAINT,STEEL,CONCRETE,GLASS,BRASS,CLOTH,SLEEVE,PAPER,LINOLEUM,PATINA] and n.length_squared()>.96:
			for i in range(index,next):
				var p:=_points[i]
				var d:=mid-p
				p+=d.limit_length(span*.071)*.56+n*span*.0017
				var total:=0.
				for ray in hemisphere:
					var hit:Dictionary=hull.intersect_segment(p,p+axes*ray*span)
					if not hit.is_empty():
						total+=1.-smoothstep(span*.06,span,p.distance_to(hit.position))
				_color[i].a=1.-total/float(samples)
		index=next

func bake(span:=0.) -> ArrayMesh:
	if span>0.:_bake_ambient(span)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_points
	arrays[Mesh.ARRAY_NORMAL]=_normals
	arrays[Mesh.ARRAY_COLOR]=_color
	arrays[Mesh.ARRAY_TEX_UV]=_finish
	
	arrays[Mesh.ARRAY_INDEX]=_indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func half_band(p:Vector3, radius:float, width:float, depth:float, side:int, color:Color,coat:=STEEL,n:=25) -> void:
	var plane:=Z*.5*depth
	for k in n:
		var a:=PI*(float(k)/n-.5)+(0. if side==1 else PI)
		var b:=a+PI/n
		var u:=Vector3(cos(a),sin(a),0.)
		var v:=Vector3(cos(b),sin(b),0.)
		var outer_a:=p+u*radius
		var outer_b:=p+v*radius
		var inner_a:=outer_a-u*width
		var inner_b:=outer_b-v*width
		quad(inner_a+plane,outer_a+plane,outer_b+plane,inner_b+plane,color,coat)
		quad(outer_a-plane,outer_b-plane,outer_b+plane,outer_a+plane,color.darkened(.16),coat)
		quad(inner_a+plane,inner_b+plane,inner_b-plane,inner_a-plane,color.darkened(.16),coat)
		if k==0:quad(inner_a-plane,outer_a-plane,outer_a+plane,inner_a+plane,color,coat)
		if k==n-1:quad(inner_b+plane,outer_b+plane,outer_b-plane,inner_b-plane,color,coat)

func wire(points:PackedVector3Array,r:float,color:Color)->void:
	for i in range(1,points.size()):
		rod(points[i-1],points[i],r,color,PAINT,6)

func pin(p:Vector3,r:float,axis:=Z)->void:
	barrel(p,axis,r*1.27,r*.32,Color("121e24"),STEEL,8)
	barrel(p+axis*r*.28,axis,r,r*.47,Color("76878b"),STEEL,6)
	disc(p+axis*r*.521,axis,r*.37,Color("16232a"),SHADE,6)
