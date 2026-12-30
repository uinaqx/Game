## Both access panels use the same stamped metal and countersunk fasteners.
## Build each stationary part once per layout. Labels stay on the UI canvas
## for crisp CJK glyphs after a device rotation.
extends RefCounted

const BLACK := Color("04090c")
const RUBBER := Color("0c1318")
const IRON := Color("304047")
const WHITE := Color("e8ece7")
const STEEL := Color("92a6ab")
const AMBER := Color("ffbc60")
const MINT := Color("87ded0")
const RED := Color("ff6a58")

var _points:=PackedVector2Array()
var _colors:=PackedColorArray()
var _faces:=PackedInt32Array()

func mesh()->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_points
	data[Mesh.ARRAY_COLOR]=_colors
	data[Mesh.ARRAY_INDEX]=_faces
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return shape

func vertex(p:Vector2,c:Color)->void:
	_points.append(p)
	_colors.append(c)

func tri(i:int,j:int,k:int)->void:
	_faces.append(i)
	_faces.append(j)
	_faces.append(k)

func quad(i:int,j:int)->void:
	tri(i,i+1,j+1)
	tri(i,j+1,j)

func polygon(points:PackedVector2Array,color:Color)->void:
	var base:=_points.size()
	for i in points.size():
		vertex(points[i],color)
		if i>1:tri(base,base+i-1,base+i)

func blend(r:Rect2,a:Color,b:Color,horizontal:=false)->void:
	if r.size.x<=0. or r.size.y<=0.:return
	var base:=_points.size()
	vertex(r.position,a)
	vertex(Vector2(r.end.x,r.position.y),b if horizontal else a)
	vertex(Vector2(r.position.x,r.end.y),a if horizontal else b)
	vertex(r.end,b)
	quad(base,base+2)

func rect(r:Rect2,color:Color)->void:
	blend(r,color,color)

static func hull(r:Rect2,corner:float)->PackedVector2Array:
	var d:=clampf(corner,.005,minf(r.size.x,r.size.y)*.49)
	var a:=r.position
	var b:=r.end
	return PackedVector2Array([
		a+Vector2(d,0),Vector2(b.x-d,a.y),Vector2(b.x,a.y+d),b-Vector2(0,d),
		b-Vector2(d,0),Vector2(a.x+d,b.y),Vector2(a.x,b.y-d),a+Vector2(0,d)])

func plate(r:Rect2,bevel:float,a:Color,b:Color)->void:
	if r.size.x<=0. or r.size.y<=0.:return
	var v:=hull(r,bevel)
	var base:=_points.size()
	for i in v.size():
		vertex(v[i],a.lerp(b,(v[i].y-r.position.y)/r.size.y))
		if i>1:tri(base,base+i-1,base+i)

func rim(r:Rect2,cut:float,thick:float,top:Color,base:Color)->void:
	if r.size.x<=2.*thick or r.size.y<=2.*thick:return
	var outer:=hull(r,cut)
	var inner:=hull(r.grow(-thick),maxf(0.,cut-thick*.5))
	var light:=Vector2(-.44,-.898)
	for i in 8:
		var next:=(i+1)%8
		var normal:=(outer[next]-outer[i]).normalized().orthogonal()
		var col:=base.lerp(top,.5+.5*light.dot(normal))
		var k:=_points.size()
		vertex(outer[i],col)
		vertex(inner[i],col)
		vertex(outer[next],col)
		vertex(inner[next],col)
		quad(k,k+2)

func line(a:Vector2,b:Vector2,col:Color,width:=1.)->void:
	var normal:=(b-a).normalized().orthogonal()
	_strip(a,normal,col,width,false)
	_strip(b,normal,col,width,true)

func _strip(p:Vector2,d:Vector2,col:Color,width:float,join:bool)->void:
	var k:=_points.size()
	var half:=maxf(.064,width*.5-.48)
	var edge:=Color(col,0.)
	vertex(p-d*(half+.97),edge)
	vertex(p-d*half,col)
	vertex(p+d*half,col)
	vertex(p+d*(half+.97),edge)
	if join:
		for j in 3:quad(k+j-4,k+j)

func arc(p:Vector2,r:float,a:float,b:float,col:Color,width:float,count:int=36)->void:
	for i in count+1:
		var d:=Vector2.from_angle(lerpf(a,b,float(i)/count))
		_strip(p+d*r,d,col,width,i>0)

func disk(p:Vector2,r:float,hue:Color,feather:float=.9,segments:int=0)->void:
	if r<=0.:return
	var count:=segments if segments>0 else clampi(roundi(r*1.27),12,56)
	var c:=_points.size()
	var ed:=Color(hue,0.)
	var soft:=minf(feather,r)
	vertex(p,hue)
	for i in count+1:
		var d:=Vector2.from_angle(i*TAU/count)
		var k:=_points.size()
		vertex(p+d*(r-.5*soft),hue)
		vertex(p+d*(r+.5*soft),ed)
		if i:
			tri(c,k-2,k)
			quad(k-2,k)

func bloom(p:Vector2,r:float,col:Color)->void:
	var k:=_points.size()
	vertex(p,col)
	for i in 25:
		vertex(p+Vector2.from_angle(i*TAU/24.)*r,Color(col,0.))
		if i:tri(k,k+i,k+i+1)

func screw(p:Vector2,r:float,rotation:=.22)->void:
	# Recess, lip catching the light, hex drive.
	disk(p+Vector2(0,.20*r),r*1.12,Color("81949c"))
	disk(p,r*1.12,Color("080d10"))
	disk(p,r*.86,Color("435056"))
	arc(p,r*.77,-2.62,-.27,Color("92a4a4"),r*.19,12)
	disk(p+Vector2(0,r*.08),r*.43,Color("859391"),.4,6)
	disk(p,r*.43,Color("151c20"),.35,6)
	var u:=Vector2.from_angle(rotation)*r
	line(p+u*.48,p+u*.74,Color("0e1618"),r*.23)

func bore(p:Vector2,r:float)->void:
	disk(p+Vector2(0,r*.34),r,Color("627177"))
	disk(p,r,Color("081114"))
	disk(p+Vector2(0,r*.28),r*.63,Color("182627"))

func satin(r:Rect2,limit:int=220,grain:=1.)->void:
	# Shallow horizontal wear, always identical after a resize.
	var rng:=RandomNumberGenerator.new()
	rng.seed=810
	for i in limit:
		var x:=rng.randf()
		var p:=r.position+r.size*Vector2(x,rng.randf())
		var len:=minf((1.-x)*r.size.x,rng.randf_range(1.,37.)*grain)
		rect(Rect2(p,Vector2(len,1.)),Color(WHITE if i%3 else BLACK,rng.randf_range(.018,.061)))

func stamp(r:Rect2,col:Color,step:=13.)->void:
	var d:=minf(r.size.y*.67,step*.58)
	var n:=maxi(0,int((r.size.x-d)/step))
	for i in n:
		var x:=r.position.x+i*step
		var y:=r.position.y
		var w:=step*.48
		polygon([Vector2(x,y+r.size.y),Vector2(x+d,y),Vector2(x+w+d,y),Vector2(x+w,y+r.size.y)],col)

func casing(r:Rect2)->void:
	# Thick steel casting around a removable faceplate.
	plate(r,14.,Color("27363c"),BLACK)
	plate(r.grow(-2.),12.,Color("879799"),Color("243337"))
	rim(r.grow(-2.),12.,3.,Color("94a4a4"),Color("10181d"))
	plate(r.grow(-6.),9.,Color("4c5a60"),Color("2c383e"))
	rim(r.grow(-7.),9.,1.3,Color("97a1a1"),Color("1b2328"))
	plate(r.grow(-10.),7.,Color("435259"),Color("212b32"))
	satin(r.grow(-11.),clampi(roundi(r.get_area()*.00067),120,620),1.4)
	var top:=r.position.y+17.
	var bottom:=r.end.y-17.
	for x in [r.position.x+17.,r.end.x-17.]:
		screw(Vector2(x,top),5.8,x)
		screw(Vector2(x,bottom),5.8,x+.6)

func recess(r:Rect2,top:=Color("0b181c"),bottom:=Color("0e2227"))->void:
	plate(r,6.,Color("020608"),Color("65757b"))
	rim(r,6.,2.,BLACK,Color("62767b"))
	plate(r.grow(-2.4),4.,BLACK,BLACK)
	plate(r.grow(-5.),2.,top,bottom)
	blend(Rect2(r.position+Vector2(5.,5.),Vector2(r.size.x-10.,7.)),Color("01060981"),Color("01060900"))

func edge_ticks(r:Rect2,width:int=35)->void:
	var n:=maxi(1,floori(r.size.x/float(width)))
	for i in n+1:
		var len:=4. if i%5 else 9.
		var x:=r.position.x+i*r.size.x/n
		rect(Rect2(x,r.position.y,1.44,len),Color("83969c95"))
		rect(Rect2(x,r.end.y-len,1.44,len),Color("83969c95"))

func beam(col:Color)->void:
	var stops:=[-2.7,-1.6,-.85,-.57,-.30,-.19,0.,.19,.30,.57,.85,1.6,2.7]
	var alpha:=[0.,.066,.16,.42,.97,1.,1.,1.,.97,.42,.16,.066,0.]
	for i in stops.size():
		var c:=Color(col,alpha[i])
		if i in [5,6,7]:
			c=col.lerp(Color("fffef6"),1. if i==6 else .46)
		vertex(Vector2(0,stops[i]),c)
		vertex(Vector2(1,stops[i]),c)
		if i:quad(2*i-2,2*i)
