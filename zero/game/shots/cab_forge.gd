## Prop-shop geometry for the prologue and the two visits to the command unit.
## The mesh is batched by finish. One surface can contain hundreds of fixtures.
extends RefCounted

enum Interior { NONE, HOME, COMMAND }

const PAINT = 0
const METAL = 1
const SOFT = 2
const LIT = 3
const CLEAR = 4
const INK = 5
const SURFACE=preload("res://shots/cab_surface.gdshader")
const FONT = preload("res://ui/body.otf")
const AXES = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]

class Stock:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var elements:=PackedInt32Array()

	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3,color:Color) -> void:
		var i:=vertices.size()
		vertices.append_array([a,b,c,d])
		normals.append_array([normal,normal,normal,normal])
		colors.append_array([color,color,color,color])
		if (b-a).cross(c-a).dot(normal)<0:
			elements.append_array([i,i+1,i+2,i,i+2,i+3])
		else:
			elements.append_array([i,i+2,i+1,i,i+3,i+2])

	func tri(a:Vector3,b:Vector3,c:Vector3,normal:Vector3,color:Color)->void:
		var i:=vertices.size()
		vertices.append_array([a,b,c])
		normals.append_array([normal,normal,normal])
		colors.append_array([color,color,color])
		if (b-a).cross(c-a).dot(normal)<0:elements.append_array([i,i+1,i+2])
		else:elements.append_array([i,i+2,i+1])

	func shell(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n0:Vector3,n1:Vector3,color:Color)->void:
		curved(a,b,c,d,n0,n1,n1,n0,color)

	func curved(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n0:Vector3,n1:Vector3,n2:Vector3,n3:Vector3,color:Color)->void:
		var i:=vertices.size()
		vertices.append_array([a,b,c,d])
		normals.append_array([n0,n1,n2,n3])
		colors.append_array([color,color,color,color])
		if (b-a).cross(c-a).dot(n0+n1+n2+n3)<0:elements.append_array([i,i+1,i+2,i,i+2,i+3])
		else:elements.append_array([i,i+2,i+1,i,i+3,i+2])

	func finish(mesh:ArrayMesh,mat:Material)->void:
		if elements.is_empty():return
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_INDEX]=elements
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)

var _stock:Array[Stock]=[]
var _parent:Node3D
var _xform:=Transform3D.IDENTITY
var _quality:=1
var _rng:=RandomNumberGenerator.new()
var _powder:Array[Material]=[]

# Room lighting is a view override. Keep the baked mesh materials shared and
# leave handheld pieces, the title set and the authoring library untouched.
var interior:=Interior.NONE
var _room_materials:Dictionary={}

var _store:MeshLibrary
var _capturing:=false
var _cached:=false
var _cursor:=0
# Cuts are gathered only when baking an authoring copy. Surface geometry
# stays batched in the game, while objects remain separate in Blender.
var pieces:Dictionary={}

func part(label_text:String)->void:
	if not _capturing:return
	if not pieces.has(_cursor):pieces[_cursor]=[]
	var mark:=[]
	for bucket in _stock:mark.append(bucket.elements.size())
	pieces[_cursor].append([label_text,mark])


func _init(child_of:Node3D,quality:int=1,stock:MeshLibrary=null,capture:bool=false)->void:
	_store=stock
	_capturing=capture
	_cached=not capture and stock!=null
	_parent=child_of
	_quality=quality
	_rng.seed=80711023
	if _cached:return
	for i in 6:
		_stock.append(Stock.new())
		if i<=SOFT:
			var surface:=ShaderMaterial.new()
			surface.shader=SURFACE
			surface.set_shader_parameter("finish",i)
			_powder.append(surface)
			continue
		var m:=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=[.67,.35,.94,1.,.4,1.][i]
		m.metallic=[.09,.52,.01,.0,.08,.0][i]
		m.metallic_specular=[.36,.61,.15,.0,.41,.0][i]
		if i in [LIT,INK]:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if i in [CLEAR,INK]:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.render_priority=-3 if i==INK else -2
		_powder.append(m)

func has_meshes()->bool:return _cached

func frame(origin:=Vector3.ZERO,basis:=Basis.IDENTITY)->void:
	_xform=Transform3D(basis,origin)

func rand(a:float,b:float)->float:return _rng.randf_range(a,b)
func off(o:Vector3)->Vector3:return _xform*o

## An edge radius adds twelve plane bevels and eight triangular corner fills.
func box(cx:Vector3,s:Vector3,col:Color,edge:=0.,style:=PAINT,r:=Basis.IDENTITY)->void:
	if _cached:return
	var c:=_xform*cx
	var b:=_xform.basis*r
	var dim:=s.abs()*.5
	var e:=clampf(edge,.0,minf(dim.x,minf(dim.y,dim.z))*.95)
	var m:Stock=_stock[style]
	var axes:=[b.x,b.y,b.z]
	var rad:=dim-Vector3.ONE*e
	for i in 3:
		var j:=(i+1)%3
		var k:=(i+2)%3
		var a:Vector3=axes[i]
		var u:Vector3=axes[j]*rad[j]
		var v:Vector3=axes[k]*rad[k]
		for q in [-1.,1.]:
			var n:Vector3=a*q
			var center:=c+n*dim[i]
			m.quad(center-u-v,center+u-v,center+u+v,center-u+v,n,col)
			if e>0:
				for z in [-1.,1.]:
					var n2:Vector3=axes[j]*z
					var edge_center:=c+n*rad[i]+n2*rad[j]
					var p0:=edge_center+n*e
					var p1:=edge_center+n2*e
					m.quad(p0-v,p0+v,p1+v,p1-v,(n+n2).normalized(),col)
	if e<=0.:return
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			for z in [-1.,1.]:
				var n:=Vector3(x,y,z)
				var cp:=c+b*(rad*n)
				m.tri(cp+b.x*x*e,cp+b.y*y*e,cp+b.z*z*e,b*n.normalized(),col)

func patch(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,col:Color,style:=PAINT)->void:
	if _cached:return
	_stock[style].quad(off(a),off(b),off(c),off(d),_xform.basis*n,col)

func strip(a:Vector3,b:Vector3,w:float,h:float,color:Color,style:=PAINT,bevel:=0.)->void:
	if _cached:return
	var v:=b-a
	if v.length_squared()<.0000001:return
	var ax:=v.normalized()
	var side:=ax.cross(Vector3.FORWARD if absf(ax.z)<.95 else Vector3.UP).normalized()
	box((a+b)*.5,Vector3(w,v.length(),h),color,bevel,style,Basis(side,ax,side.cross(ax)))

## Any-axis cylinders and tapered spun components, smooth radial normals.
func pin(a:Vector3,b:Vector3,rad:float,col:Color,style:=METAL,sides:int=10,r2:float=-1.,capped:=true)->void:
	if _cached:return
	var pa:=off(a)
	var pb:=off(b)
	var length:=pa.distance_to(pb)
	if length<.00001:return
	if r2<0.:r2=rad
	var axis:=(pb-pa)/length
	var ux:=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	var uy:=axis.cross(ux)
	var lean:=axis*(rad-r2)/length
	var s:Stock=_stock[style]
	var before:=ux
	var start:=(ux+lean).normalized()
	for i in range(1,sides+1):
		var angle:=TAU*i/sides
		var after:=ux*cos(angle)+uy*sin(angle)
		var end:=(after+lean).normalized()
		s.shell(pa+rad*before,pa+rad*after,pb+r2*after,pb+r2*before,start,end,col)
		if capped:
			s.tri(pa,pa+rad*before,pa+rad*after,-axis,col)
			s.tri(pb,pb+r2*after,pb+r2*before,axis,col)
		before=after
		start=end

## A continuous cable with transported ring normals across bends.
func cable(pts:Array,rad:float,col:Color,style:=SOFT,sides:=6)->void:
	if _cached:return
	if pts.size()<2:return
	var last:=[]
	var u:=Vector3.ZERO
	for i in pts.size():
		var c:=off(pts[i])
		var axis:=(off(pts[mini(i+1,pts.size()-1)])-off(pts[maxi(i-1,0)])).normalized()
		if i==0 or absf(u.dot(axis))>.99:
			u=axis.cross(Vector3.UP if absf(axis.y)<.91 else Vector3.RIGHT).normalized()
		else:u=(u-axis*u.dot(axis)).normalized()
		var v:=axis.cross(u)
		var ns:=[]
		for j in sides:
			var angle:=TAU*j/sides
			ns.append(cos(angle)*u+sin(angle)*v)
		if i>0:
			for j in sides:
				var k:=(j+1)%sides
				var old:=off(pts[i-1])
				_stock[style].curved(old+rad*last[j],old+rad*last[k],c+rad*ns[k],c+rad*ns[j],last[j],last[k],ns[k],ns[j],col)
		last=ns

func line(a:Vector3,b:Vector3,diameter:float,col:Color,style:=LIT)->void:
	if _cached:return
	strip(a,b,diameter,diameter,col,style)

func label(text:String,at:Vector3,px_meters:float,col:Color,ry:=PI,tilt:=0.,font_size:=44)->Label3D:
	var label3d:=Label3D.new()
	_parent.add_child(label3d)
	label3d.font=FONT
	label3d.text=text
	label3d.font_size=font_size
	label3d.pixel_size=px_meters/font_size
	label3d.outline_size=0
	label3d.modulate=col
	label3d.shaded=false
	label3d.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label3d.transform=_xform*Transform3D(Basis(Vector3.UP,ry)*Basis(Vector3.RIGHT,tilt),at)
	return label3d

func build(label_name:String="Construction",owner:Node3D=null,shadows:bool=true)->MeshInstance3D:
	var mesh:Mesh
	if _capturing:part("")
	if _cached:
		assert(_store.get_item_name(_cursor)==label_name)
		mesh=_store.get_item_mesh(_cursor)
	else:
		mesh=ArrayMesh.new()
		for i in _stock.size():
			_stock[i].finish(mesh,_powder[i])
			_stock[i]=Stock.new()
		if _capturing:
			_store.create_item(_cursor)
			_store.set_item_name(_cursor,label_name)
			_store.set_item_mesh(_cursor,mesh)
	_cursor+=1
	var view:=MeshInstance3D.new()
	(owner if owner else _parent).add_child(view)
	view.name=label_name
	view.mesh=mesh
	if interior!=Interior.NONE:
		for slot in mesh.get_surface_count():
			var source:=mesh.surface_get_material(slot) as ShaderMaterial
			if not source or source.shader!=SURFACE:continue
			if not _room_materials.has(source):
				var material:=source.duplicate() as ShaderMaterial
				material.set_shader_parameter("interior",interior)
				material.set_shader_parameter("polished",_quality>0)
				_room_materials[source]=material
			view.set_surface_override_material(slot,_room_materials[source])
	if not shadows:view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view

## Spin an ordered (radius, distance from origin) profile around an axis.
## The order defines inside versus outside. A reversed leg forms a hollow lip.
func turn(origin:Vector3,axis:Vector3,profile:Array,col:Color,style:=PAINT,sides:=20)->void:
	if _cached:return
	var center:=off(origin)
	var up:=_xform.basis*axis.normalized()
	var u:=up.cross(Vector3.UP if absf(up.y)<.96 else Vector3.RIGHT).normalized()
	var v:=up.cross(u)
	var out:Stock=_stock[style]
	var p:=u
	for i in range(1,sides+1):
		var theta:=TAU*i/sides
		var q:=u*cos(theta)+v*sin(theta)
		for j in range(1,profile.size()):
			var a:Vector2=profile[j-1]
			var b:Vector2=profile[j]
			var delta:=(b-a).normalized()
			var na:=p*delta.y-up*delta.x
			var nb:=q*delta.y-up*delta.x
			var o:=center+up*a.y
			var r:=center+up*b.y
			if a.x<=0.:
				out.tri(o,r+p*b.x,r+q*b.x,(na+nb).normalized(),col)
			elif b.x<=0.:
				out.tri(r,o+p*a.x,o+q*a.x,(na+nb).normalized(),col)
			else:
				out.shell(o+p*a.x,o+q*a.x,r+q*b.x,r+p*b.x,na,nb,col)
		p=q

## Rounded in the XY silhouette, bevelled on both faces of the extrusion.
## Rotating -90 degrees about X lays this panel flat on its back.
func pad(cx:Vector3,size:Vector3,col:Color,radius:float,bevel:float,style:=PAINT,rot:=Basis.IDENTITY,steps:=4)->void:
	if _cached:return
	var dim:=size*.5
	var cr:=minf(radius,minf(dim.x,dim.y)*.995)
	var edge:=minf(bevel,minf(cr,dim.z)*.97)
	var out:Stock=_stock[style]
	var basis:=_xform.basis*rot
	var z:=basis.z
	var c:=off(cx)
	var points:=PackedVector3Array()
	var norms:=PackedVector3Array()
	for i in 4:
		var center:=c+basis.x*(dim.x-cr)*(1. if i==0 or i==3 else -1.)+basis.y*(dim.y-cr)*(1. if i<2 else -1.)
		for j in steps+1:
			var a:=(float(i)+float(j)/steps)*PI*.5
			var n:=basis.x*cos(a)+basis.y*sin(a)
			points.append(center+n*cr)
			norms.append(n)
	var h:=z*(dim.z-edge)
	for i in points.size():
		var j:=(i+1)%points.size()
		var a:=points[i]
		var b:=points[j]
		var m:=norms[i]
		var n:=norms[j]
		out.shell(a+h,b+h,b-h,a-h,m,n,col)
		for side in [-1.,1.]:
			var top:Vector3=z*side
			var p:=a-m*edge+top*dim.z
			var q:=b-n*edge+top*dim.z
			out.tri(c+top*dim.z,p,q,top,col)
			if edge>0.:
				out.curved(p,q,b+h*side,a+h*side,top,top,n,m,col)

## Smooth a cable route with clamped end tangents. The first and last points
## stay at the plug centers so the metal collars can be positioned exactly.
func hose(points:Array,radius:float,col:Color,style:=SOFT,sides:=7,steps:=3)->void:
	if _cached:return
	var curve:=[]
	for i in range(points.size()-1):
		var p:Vector3=points[i]
		for j in steps:curve.append(p.cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(points.size()-1,i+2)],float(j)/steps))
	curve.append(points.back())
	cable(curve,radius,col,style,sides)
