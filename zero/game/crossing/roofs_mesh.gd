## One material and one indexed surface per visibility strip. Opaque vertex
## alpha identifies the practical lights on that deck (zero for the port).
extends RefCounted
enum { CONCRETE, TAR, TIN, PAINT, FACADE, GLOW, HAZARD, GRATE, ROAD, GLASS, METAL, RUBBER, RIBS, DECK, WATER, GAUGE, AIR, PLATE, LABEL, INK, STAINLESS, INTAKE, CANVAS, CATWALK, SCREEN, LENS, RIVETED, TRACK, WAREHOUSE }
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const STEEL:=Color("505756")
const DIM:=Color("292e30")
const MID:=Color("717575")
const WHITE:=Color("c3c4b7")
const AMBER:=Color("d6bb87")
const COOL:=Color("c1cfc5")
const RED:=Color("cd453e")
static var glyphs:Dictionary={}
var fixture:=-1
# Only fixed pier and skyline meshes set this. The play camera, including
# the camera reflected below the pavement, stays inside these bounds.
var shore:=false
const VIEW_MIN:=Vector3(-25.,-15.,-322.)
const VIEW_MAX:=Vector3(25.,15.,21.)
var p:=PackedVector3Array()
var n:=PackedVector3Array()
var c:=PackedColorArray()
var uv:=PackedVector2Array()
var uv2:=PackedVector2Array()
var ix:=PackedInt32Array()

func _v(a:Vector3,normal:Vector3,tint:Color,m:Vector2,tex:Vector2)->void:
	p.append(a)
	n.append(normal)
	if fixture>=0:tint.a=float(fixture+1)/255.
	c.append(tint)
	uv.append(m)
	uv2.append(tex)

func triangle(a:Vector3,b:Vector3,d:Vector3,tint:Color,material:int=PAINT)->void:
	var i:=p.size()
	var normal:=(b-a).cross(d-a).normalized()
	var m:=Vector2(material,0.)
	_v(a,normal,tint,m,Vector2.ZERO)
	_v(b,normal,tint,m,Vector2.RIGHT)
	_v(d,normal,tint,m,Vector2.DOWN)
	ix.append(i)
	ix.append(i+2)
	ix.append(i+1)

func quad(a:Vector3,b:Vector3,d:Vector3,e:Vector3,tint:Color,material:int=CONCRETE,id:float=0.,origin:Vector2=Vector2.ZERO,extent:Vector2=Vector2.ONE)->void:
	var i:=p.size()
	var normal:=(b-a).cross(d-a).normalized()
	var m:=Vector2(material,id)
	_v(a,normal,tint,m,origin)
	_v(b,normal,tint,m,origin+Vector2.RIGHT*extent.x)
	_v(d,normal,tint,m,origin+extent)
	_v(e,normal,tint,m,origin+Vector2.DOWN*extent.y)
	_face(i,i+1,i+2,i+3)

func tile(center:Vector3,u:Vector3,v:Vector3,color:Color,material:int=CONCRETE,id:float=0.,origin:Vector2=Vector2.ZERO,extent:Vector2=Vector2.ONE)->void:
	var x:=u*.5
	var y:=v*.5
	quad(center-x-y,center+x-y,center+x+y,center-x+y,color,material,id,origin,extent)

func box(center:Vector3,size:Vector3,color:Color=STEEL,material:int=METAL,basis:=Basis.IDENTITY,id:float=0.)->void:
	var x:=basis.x*size.x
	var y:=basis.y*size.y
	var z:=basis.z*size.z
	if shore and basis==Basis.IDENTITY:
		var lo:=center-size*.5
		var hi:=center+size*.5
		if hi.x<VIEW_MAX.x:tile(center+x*.5,-z,y,color,material,id)
		if lo.x>VIEW_MIN.x:tile(center-x*.5,z,y,color,material,id)
		if hi.z<VIEW_MAX.z:tile(center+z*.5,x,y,color,material,id)
		if lo.z>VIEW_MIN.z:tile(center-z*.5,-x,y,color,material,id)
		if hi.y<VIEW_MAX.y:tile(center+y*.5,x,-z,color,material,id)
		if lo.y>VIEW_MIN.y:tile(center-y*.5,x,z,color,material,id)
		return
	tile(center+x*.5,-z,y,color,material,id)
	tile(center-x*.5,z,y,color,material,id)
	tile(center+z*.5,x,y,color,material,id)
	tile(center-z*.5,-x,y,color,material,id)
	tile(center+y*.5,x,-z,color,material,id)
	tile(center-y*.5,x,z,color,material,id)

func beam(a:Vector3,b:Vector3,w:float,h:float,color:Color=STEEL,mat:int=METAL)->void:
	var d:=b-a
	var axis:=d.normalized()
	var x:=axis.cross(Y if absf(axis.y)<.96 else Z).normalized()
	box((a+b)*.5,Vector3(w,h,d.length()),color,mat,Basis(x,axis.cross(x),axis))

func _face(i:int,j:int,k:int,l:int)->void:
	ix.append(i)
	ix.append(k)
	ix.append(j)
	ix.append(i)
	ix.append(l)
	ix.append(k)

## Share side vertices around a rolled joint. Closed caps retain hard normals.
func barrel(center:Vector3,axis:Vector3,r:float,len:float,color:Color,material:int=METAL,steps:int=10,r2:float=-1.,caps:bool=true)->void:
	var x:=axis.cross(Y if absf(axis.y)<.96 else Z).normalized()
	var y:=axis.cross(x)
	var top:=center+axis*len*.5
	var bot:=center-axis*len*.5
	var r3:=r if r2<0. else r2
	var slope:=(r-r3)/len
	var m:=Vector2(material,0.)
	var base:=p.size()
	for j in steps:
		var angle:=TAU*j/steps
		var b:=x*cos(angle)+y*sin(angle)
		var normal:=(b+axis*slope).normalized()
		_v(bot+b*r,normal,color,m,Vector2(float(j)/steps,0.))
		_v(top+b*r3,normal,color,m,Vector2(float(j)/steps,1.))
		var v0:=base+2*j
		var v1:=base+2*((j+1)%steps)
		_face(v0,v1,v1+1,v0+1)
	if caps:
		var a:=x
		for j in range(1,steps+1):
			var angle:=TAU*j/steps
			var b:=x*cos(angle)+y*sin(angle)
			triangle(top,top+a*r3,top+b*r3,color,material)
			triangle(bot,bot+b*r,bot+a*r,color,material)
			a=b

func pipe(a:Vector3,b:Vector3,r:float,color:Color=STEEL,mat:int=METAL,steps:int=7,caps:bool=true)->void:
	barrel((a+b)*.5,a.direction_to(b),r,a.distance_to(b),color,mat,steps,-1.,caps)

## Parallel-transported cross section, continuous through a bend. Ends meet
## glands, ferrules or brackets on machinery, so no interior faces are needed.
func conduit(points:PackedVector3Array,r:float,color:Color=DIM,mat:int=RUBBER,sides:int=6)->void:
	if points.size()<2:return
	var x:=Vector3.ZERO
	var m:=Vector2(mat,0.)
	for i in points.size():
		var dir:=points[maxi(i-1,0)].direction_to(points[mini(i+1,points.size()-1)])
		if i==0:x=dir.cross(Y if absf(dir.y)<.92 else Z).normalized()
		else:x=x.slide(dir).normalized()
		var y:=dir.cross(x)
		var base:=p.size()
		for j in sides:
			var a:=TAU*j/sides
			var normal:=x*cos(a)+y*sin(a)
			_v(points[i]+normal*r,normal,color,m,Vector2(float(j)/sides,i))
			if i:
				var l:=base+j
				var b:=base+((j+1)%sides)
				_face(l-sides,b-sides,b,l)

## Flat metal strips can bend in two axes without generating box end caps.
func strip(points:PackedVector3Array,width:Vector3,tint:Color,material:int=METAL)->void:
	for i in range(1,points.size()):
		quad(points[i-1]-width*.5,points[i-1]+width*.5,points[i]+width*.5,points[i]-width*.5,tint,material)

## All four corners share the exact same seed for wrapping rain and steam.
func sprite(center:Vector3,color:Color,kind:int=0,width:float=0.)->void:
	var start:=p.size()
	for q:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		_v(center,Z,color,Vector2(kind,width),q)
	_face(start,start+1,start+2,start+3)

func hoop(center:Vector3,r:float,w:float,color:Color=AMBER,material:int=PAINT,steps:int=28)->void:
	var a:=X
	for j in range(1,steps+1):
		var t:=TAU*float(j)/float(steps)
		var b:=X*cos(t)-Z*sin(t)
		quad(center+a*r,center+b*r,center+b*(r-w),center+a*(r-w),color,material)
		a=b

func dial(at:Vector3,u:Vector3,v:Vector3,material:int,steps:int=18)->void:
	var normal:=u.cross(v).normalized()
	var base:=p.size()
	var pair:=Vector2(material,0.)
	_v(at,normal,WHITE,pair,Vector2(.5,.5))
	for i in steps:
		var a:=TAU*i/steps
		var q:=Vector2(cos(a),sin(a))
		_v(at+u*q.x+v*q.y,normal,WHITE,pair,Vector2(.5,.5)+q*.5)
		ix.append(base)
		ix.append(base+1+((i+1)%steps))
		ix.append(base+i+1)

func lamp(center:Vector3,w:float,color:Color=AMBER)->void:
	box(center,Vector3(w,.10,.10),color,GLOW)

## Clipped box with a light-catching chamfer along the upper face.
func rimmed(at:Vector3,size:Vector3,color:Color,lip:float,material:int=METAL)->void:
	var height:=size.y
	var top:=at+Y*height*.5
	var r:=minf(lip,minf(height,minf(size.x,size.z))*.21)
	var core:=at-Y*r*.5
	var height_axis:=Y*(height-r)
	tile(core+X*size.x*.5,-Z*size.z,height_axis,color,material)
	tile(core-X*size.x*.5,Z*size.z,height_axis,color,material)
	tile(core+Z*size.z*.5,X*size.x,height_axis,color,material)
	tile(core-Z*size.z*.5,-X*size.x,height_axis,color,material)
	tile(at-Y*height*.5,X*size.x,Z*size.z,color,material)
	var cover:=color.lightened(.19)
	var x:=X*size.x*.5
	var z:=Z*size.z*.5
	var a:=x-X*r
	var b:=z-Z*r
	tile(top,a*2.,-b*2.,color,material)
	quad(top-x+z-Y*r,top+x+z-Y*r,top+a+b,top-a+b,cover,material)
	quad(top+x-z-Y*r,top-x-z-Y*r,top-a-b,top+a-b,cover,material)
	quad(top+x+z-Y*r,top+x-z-Y*r,top+a-b,top+a+b,cover,material)
	quad(top-x-z-Y*r,top-x+z-Y*r,top-a+b,top-a-b,cover,material)

func print_tag(center:Vector3,u:Vector3,v:Vector3,text:String,ink:Color=WHITE,ground:bool=false)->void:
	if glyphs.is_empty():
		if not ResourceLoader.exists("res://world/stencil.gd"):return
		glyphs=load("res://world/stencil.gd").REGIONS
	if not glyphs.has(text):return
	var region:Rect2=glyphs[text].grow(1.5)
	var start:=Vector2(region.position.x,region.end.y)/2048.
	tile(center,u,v,ink,INK if ground else LABEL,0.,start,region.size*Vector2(1.,-1.)/2048.)

func mesh()->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=p
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_INDEX]=ix
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
