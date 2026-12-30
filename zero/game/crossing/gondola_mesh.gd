## Joint-batched geometry for the pump gallery, adapted from the original
## workbench builder. UV.x stores the finish, UV2 stores local face coordinates.
extends RefCounted
enum { PAINT, BRASS, STEEL, RUBBER, BULB, CONCRETE, WINDOW, STRIPE, BLACK, MESH, FAR, SIGNAL, LIGHT, INSET, ENAMEL, WIRE, TREAD, GLAZE, PLATING, INTAKE, BASIN }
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
var _tex := PackedVector2Array()
var _indices := PackedInt32Array()

func origin(position: Vector3, basis := Basis.IDENTITY) -> void:
	frame = Transform3D(basis, position)

func reset() -> void:
	frame = Transform3D.IDENTITY

func _vertex(p: Vector3, n: Vector3, color: Color, coat: int, uv: Vector2) -> void:
	_points.append(frame*p)
	_normals.append(frame.basis*n)
	_color.append(color)
	_finish.append(Vector2(coat,0))
	_tex.append(uv)

func _index(a:int, b:int, c:int) -> void:
	_indices.append(a)
	_indices.append(c)
	_indices.append(b)

func tri(a:Vector3,b:Vector3,c:Vector3,color:Color,coat:=PAINT) -> void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	if _fast and (frame.basis*n).z<-.99999:return
	var i:=_points.size()
	_vertex(a,n,color,coat,N)
	_vertex(b,n,color,coat,U)
	_vertex(c,n,color,coat,V)
	_index(i,i+1,i+2)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,coat:=PAINT,from:=0.,to:=1.) -> void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	if _fast and (frame.basis*n).z<-.99999:return
	var i:=_points.size()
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
	if _fast:steps=1
	var inset:=minf(minf(size.z*.23,r*.33),.024)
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
		quad(ring[i],ring[j],cap[j],cap[i],color.lightened(.22),coat)
		tri(p+z,cap[i],cap[j],color,coat)
		tri(p-z,back[j],back[i],color,coat)

func cross_axis(axis: Vector3) -> Vector3:
	return (Y if absf(axis.y)<.97 else Z).cross(axis).normalized()

## Profile sections contain (radius, axial distance) from base toward the cap.
func lathe(p:Vector3,axis:Vector3,sections:Array,color:Color,coat:=BRASS,n:=18) -> void:
	if _fast and n>7:n=maxi(6,roundi(n*.67))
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
				quad(lower+r*a.x,lower+s*a.x,upper+s*b.x,upper+r*b.x,color,coat)

func barrel(p:Vector3,axis:Vector3,r:float,length:float,color:Color,coat:=BRASS,n:=14,r2:=-1.) -> void:
	var h:=length*.5
	lathe(p,axis,[Vector2(0,-h),Vector2(r,-h),Vector2(r if r2<0. else r2,h),Vector2(0,h)],color,coat,n)

func rod(a:Vector3,b:Vector3,r:float,color:Color,coat:=BRASS,n:=7,r2:=-1.) -> void:
	if a.distance_squared_to(b)<.0000001:return
	barrel((a+b)*.5,a.direction_to(b),r,a.distance_to(b),color,coat,n,r2)

func disc(p:Vector3,axis:Vector3,r:float,color:Color,coat:=PAINT,n:=12) -> void:
	lathe(p,axis,[Vector2(r,0),Vector2(0,0)],color,coat,n)

func hoop(p:Vector3,axis:Vector3,r:float,t:float,color:Color,coat:=BRASS,n:=16,sides:=5) -> void:
	var shape:=[]
	for j in sides+1:
		shape.append(Vector2(r+t*cos(TAU*j/sides),t*sin(TAU*j/sides)))
	lathe(p,axis,shape,color,coat,n)

func ring(p:Vector3,axis:Vector3,r:float,t:float,color:Color,coat:=BRASS,n:=24) -> void:
	lathe(p,axis,[Vector2(r,0.),Vector2(r-t,0.)],color,coat,n)

func oval(p:Vector3,r:Vector3,color:Color,coat:=PAINT,steps:=12,rows:=7,basis:=Basis.IDENTITY) -> void:
	var points:=PackedVector3Array()
	if _fast:
		steps=maxi(6,steps-3)
		rows=maxi(4,rows-2)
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

func bake() -> ArrayMesh:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_points
	arrays[Mesh.ARRAY_NORMAL]=_normals
	arrays[Mesh.ARRAY_COLOR]=_color
	arrays[Mesh.ARRAY_TEX_UV]=_finish
	arrays[Mesh.ARRAY_TEX_UV2]=_tex
	arrays[Mesh.ARRAY_INDEX]=_indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result


const Labels=preload("res://world/stencil.gd")
var markings:RefCounted
var _fast:=false
static var _ink:ShaderMaterial


func _init(fast:=false) -> void:
	_fast=fast


func stencil(p:Vector3,words:String,height:float,color:Color,max_width:float=0.) -> void:
	if not Labels.REGIONS.has(words):
		# Individual numerals use the same atlas as the other naval markings.
		if words.length()<2:
			push_warning("No stencil glyph for "+words)
			return
		var unit_w:=height*.749
		for i in words.length():
			var ofs:=X*unit_w*(i-(words.length()-1)*.5)
			stencil(p+ofs,words[i],height,color)
		return
	if not markings:markings=get_script().new()
	var bounds:Rect2=Labels.REGIONS[words].grow(1.5)
	var width:=height*bounds.size.aspect()
	if max_width>0. and width>max_width:
		height*=maxf(.83,max_width/width)
		width=max_width
	markings.frame=frame
	var at:int=markings._points.size()
	markings.tile(p,X*width,Y*height,color)
	for i in 4:
		var uv:Vector2=markings._tex[at+i]
		uv.y=1.-uv.y
		markings._tex[at+i]=(bounds.position+uv*bounds.size)/2048.


func unit(parent:Node3D,paint:ShaderMaterial) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=bake()
	part.material_override=paint
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	if markings:
		if not _ink:
			_ink=ShaderMaterial.new()
			_ink.shader=preload("res://crossing/gondola_print.gdshader")
			_ink.set_shader_parameter("stencil",preload("res://world/stencil.png"))
		markings.unit(part,_ink)
	return part


static func duplicate_part(source:MeshInstance3D, parent:Node3D, pos:Vector3, basis:=Basis.IDENTITY) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=source.mesh
	part.material_override=source.material_override
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.transform=Transform3D(basis,pos)
	parent.add_child(part)
	return part


static func make_paint(quality:int) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://crossing/gondola_finish.gdshader")
	# Reuse the same concrete / wetness / milling map as the combat scenes.
	mat.set_shader_parameter("grain_tex",preload("res://world/weave.png"))
	mat.set_shader_parameter("economy",quality==0)
	mat.set_shader_parameter("detailed",quality>=3)
	return mat
