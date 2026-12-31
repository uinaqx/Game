## A small mesh writer for the six surveyed locations.
## Geometry is assembled into a few rigid batches, never one node per fastener.
extends RefCounted
const Marks=preload("res://world/stencil.gd")
enum Finish { STEEL, CAST, GLASS, LIT, RUBBER, RIB, GRILLE, CAUTION, TILE, ROLLER, LEAF, FAIR, SPIN, SCAN, SEA, PAINT, ENAMEL, INOX }
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const WHITE:=Color.WHITE

class Sheet:
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()

	func mesh()->ArrayMesh:
		var attrs:=[]
		attrs.resize(Mesh.ARRAY_MAX)
		attrs[Mesh.ARRAY_VERTEX]=points
		attrs[Mesh.ARRAY_NORMAL]=normals
		attrs[Mesh.ARRAY_COLOR]=colors
		attrs[Mesh.ARRAY_TEX_UV]=uv
		attrs[Mesh.ARRAY_INDEX]=idx
		var batch:=ArrayMesh.new()
		batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
		return batch

var arrival:=-1
var pass2:=false
var index:=0
var tier:=1
var rng:=RandomNumberGenerator.new()
var frame:=Transform3D.IDENTITY
var _stack:Array[Transform3D]=[]
var structure:=Sheet.new()
var marks:=Sheet.new()
var fine:=Sheet.new()
var background:=Sheet.new()
var components:=[structure,marks,fine,background]
var layer:=structure
var tints:={}
var lamps:Array=[]
var _curves:={}
# Keep small bevels, cabinet seams and cable runs in the optional Detail
# batch. Their shadows already contribute to the stationary light probes.
var _fine_face:=.056
var _fine_span:=3.24
var _fine_tube:=.119

func configure(id:int, quality:int)->void:
	index=id%6
	pass2=id>=6
	_fine_face=.256 if id==7 else .204 if id==11 else .081 if id in [8,9] else .056
	_fine_span=14. if id in [7,11] else 3.24
	_fine_tube=.182 if id in [7,11] else .119
	tier=quality
	rng.seed=62839+index

func swap(first:String,second:String)->String:
	return second if pass2 else first

func push(origin:Vector3,yaw:float=0.)->void:
	_stack.append(frame)
	frame=frame*Transform3D(Basis(UP,yaw),origin)

func orient(origin:Vector3,rotate:Basis)->void:
	_stack.append(frame)
	frame=frame*Transform3D(rotate,origin)

func pop()->void:
	frame=_stack.pop_back()

func shade(tint,kind:int=0)->Color:
	var out:Color
	if tint is Color:out=tint
	elif tint in tints:out=tints[tint]
	else:
		out=Color(tint)
		tints[tint]=out
	out.a=kind/255.
	return out

# Input vertices run anticlockwise as viewed from outside.
func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,tone:Color)->void:
	var i:=layer.points.size()
	layer.points.append(a);layer.points.append(b);layer.points.append(c);layer.points.append(d)
	layer.normals.append(n);layer.normals.append(n);layer.normals.append(n);layer.normals.append(n)
	layer.colors.append(tone);layer.colors.append(tone);layer.colors.append(tone);layer.colors.append(tone)
	layer.uv.append(Vector2(0,1));layer.uv.append(Vector2(1,1));layer.uv.append(Vector2(1,0));layer.uv.append(Vector2(0,0))
	layer.idx.append(i);layer.idx.append(i+2);layer.idx.append(i+1)
	layer.idx.append(i);layer.idx.append(i+3);layer.idx.append(i+2)

func _face(p:Vector3,u:Vector3,v:Vector3,n:Vector3,col:Color)->void:
	var a:=p-u-v
	var b:=p+u-v
	var c:=p+u+v
	var d:=p-u+v
	quad(a,b,c,d,n,col)

# A real aperture for an incoming shared deck. Leave the center clear
# in every detail tier, including the concrete, jambs and trim.
func entry_wall(width:float,height:float,tint,half:float=1.34,lintel:float=3.14)->void:
	var panel:=width*.5-half
	for side:float in [-1.,1.]:
		var x:=side*(half+panel*.5)
		box(Vector3(x,height*.5,-.21),Vector3(panel,height,.42),tint,Finish.CAST)
		box(Vector3(x,.22,.045),Vector3(panel,.44,.09),"384140",Finish.RUBBER)
		face(Vector3(x,1.47,.012),X*panel,UP*.155,"acb1a2",Finish.ENAMEL)
		box(Vector3(side*(half+.08),lintel*.5,.042),Vector3(.16,lintel,.29),"414d50",Finish.INOX)
		face(Vector3(side*(half+.08),lintel-.53,.195),X*.063,UP*.67,"d5dfd7",Finish.LIT)
	box(Vector3(.0,(height+lintel)*.5,-.21),Vector3(half*2.,height-lintel,.42),tint,Finish.CAST)
	box(UP*(lintel+.127)+Z*.04,Vector3(half*2.+.34,.254,.29),"394749",Finish.STEEL)
	face(UP*(lintel+.129)+Z*.19,X*1.06,UP*.073,"d5dfd7",Finish.LIT)

func face(p:Vector3,u:Vector3,v:Vector3,tint,kind:int=0)->void:
	_face(frame*p,frame.basis*u*.5,frame.basis*v*.5,
			frame.basis*(u.cross(v).normalized()),shade(tint,kind))

func text(word:String,p:Vector3,height:float,tint,max_width:float=0.,yaw:float=0.,glow:bool=false)->void:
	assert(Marks.REGIONS.has(word),word)
	var r:Rect2=Marks.REGIONS[word]
	var w:=height*(r.size.x+2.)/(r.size.y+2.)
	if max_width>0. and max_width<w:
		height=height*maxf(.87,max_width/w)
		w=max_width
	var center:=frame*p
	var u:=frame.basis*X.rotated(UP,yaw)*(.5*w)
	var v:=frame.basis.y*(.5*height)
	var n:=frame.basis*Z.rotated(UP,yaw)
	var prev:=layer
	layer=marks
	_face(center,u,v,n,shade(tint,Finish.LIT if glow else Finish.FAIR))
	var start:=layer.uv.size()-4
	var span:Rect2=r.grow(1.5)
	for j in 4:
		layer.uv[start+j]=(span.position+layer.uv[start+j]*span.size)/2048.
	layer=prev

func box(p:Vector3,s:Vector3,tint,kind:int=0,bevel:float=0.)->void:
	# Tiny trim pieces can be switched off without changing the level plan.
	if layer==structure and kind!=Finish.LIT and s.length_squared()<_fine_span and maxf(s.x*s.y,maxf(s.x*s.z,s.y*s.z))<_fine_face:
		layer=fine
		_solid(p,s,tint,kind,bevel)
		layer=structure
	else:_solid(p,s,tint,kind,bevel)

func _solid(p:Vector3,s:Vector3,tint,kind:int,bevel:float)->void:
	var col:=shade(tint,kind)
	var c:=frame*p
	var r:=s*.5
	var m:=frame.basis
	var x:=m.x*r.x
	var y:=m.y*r.y
	var z:=m.z*r.z
	if bevel<=.0001:
		_face(c+z,x,y,m.z,col)
		_face(c-z,-x,y,-m.z,col)
		_face(c+x,-z,y,m.x,col)
		_face(c-x,z,y,-m.x,col)
		_face(c+y,x,-z,m.y,col)
		_face(c-y,x,z,-m.y,col)
		return
	var e:=minf(bevel,minf(r.x,minf(r.y,r.z))*.96)
	var i:=m.x*(r.x-e)
	var j:=m.y*(r.y-e)
	var k:=m.z*(r.z-e)
	_face(c+z,i,j,m.z,col)
	_face(c-z,-i,j,-m.z,col)
	_face(c+x,-k,j,m.x,col)
	_face(c-x,k,j,-m.x,col)
	_face(c+y,i,-k,m.y,col)
	_face(c-y,i,k,-m.y,col)
	var rail:=[i,j,k]
	# Flat bevels and triangular end caps. Two adjacent planes share a ridge.
	for a in 3:
		var b:=(a+1)%3
		var d:=(a+2)%3
		for sign_b in [-1.,1.]:
			for sign_d in [-1.,1.]:
				var bn:Vector3=m[b]*sign_b
				var dn:Vector3=m[d]*sign_d
				var corner:Vector3=c+rail[b]*sign_b+rail[d]*sign_d
				var side:Vector3=rail[a]*sign_b*sign_d
				var edge1:=corner+bn*e
				var edge2:=corner+dn*e
				quad(edge1-side,edge2-side,edge2+side,edge1+side,(bn+dn)*.70710678,col)
	for sx in [-1.,1.]:
		for sy in [-1.,1.]:
			for sz in [-1.,1.]:
				var cap:Vector3=c+i*sx+j*sy+k*sz
				_tri(cap+m.x*sx*e,cap+m.y*sy*e,cap+m.z*sz*e,
						(m.x*sx+m.y*sy+m.z*sz)*.577350269,col,sx*sy*sz<0.)

func _tri(a:Vector3,b:Vector3,c:Vector3,n:Vector3,tone:Color,flip:bool=false)->void:
	var i:=layer.points.size()
	layer.points.append(a);layer.points.append(b);layer.points.append(c)
	layer.normals.append(n);layer.normals.append(n);layer.normals.append(n)
	layer.colors.append(tone);layer.colors.append(tone);layer.colors.append(tone)
	layer.uv.append(Vector2(0,1));layer.uv.append(Vector2(1,1));layer.uv.append(Vector2(.5,0))
	layer.idx.append(i);layer.idx.append(i+1 if flip else i+2);layer.idx.append(i+2 if flip else i+1)

func tri(a:Vector3,b:Vector3,c:Vector3,tint,kind:int=0)->void:
	_tri(frame*a,frame*b,frame*c,frame.basis*(b-a).cross(c-a).normalized(),shade(tint,kind))

func beam(a:Vector3,b:Vector3,width:float,thick:float,tint,kind:int=0)->void:
	var along:=b-a
	var length:=along.length()
	if length<.0001:return
	along/=length
	var u:=along.cross(UP if absf(along.y)<.97 else Z).normalized()
	var v:=along.cross(u)
	orient((a+b)*.5,Basis(u,v,along))
	box(Vector3.ZERO,Vector3(width,thick,length),tint,kind)
	pop()

func tube(a:Vector3,b:Vector3,radius:float,tint,steps:int=12,kind:int=0,caps:bool=true,tip:float=-1.)->void:
	if radius<=0.:return
	var prev:=layer
	if layer==structure and kind!=Finish.LIT and radius<_fine_tube and a.distance_squared_to(b)<_fine_span+.71:layer=fine
	var p:=frame*a
	var q:=frame*b
	var axis:Vector3=q-p
	var length:=axis.length()
	if length<.00001:
		layer=prev
		return
	axis/=length
	var v:=axis.cross(UP if absf(axis.y)<.98 else Z).normalized()
	var u:=v.cross(axis)
	var col:=shade(tint,kind)
	if tip<0.:tip=radius
	if not _curves.has(steps):
		var angles:=PackedVector2Array()
		for k in steps+1:
			angles.append(Vector2.from_angle(k*TAU/steps))
		_curves[steps]=angles
	var ring:PackedVector2Array=_curves[steps]
	var last:=u
	var taper:=axis*((radius-tip)/length)
	for i in steps:
		var next:Vector3=u*ring[i+1].x+v*ring[i+1].y
		var n:=((last+next)*.5+taper).normalized()
		quad(p+last*radius,p+next*radius,q+next*tip,q+last*tip,n,col)
		# Curved shells share a smooth radial field. End caps and the facets
		# on hex fasteners remain hard, with no increase in the mesh count.
		if steps>=8 and radius>.046:
			var n0:=(last+taper).normalized()
			var n1:=(next+taper).normalized()
			layer.normals[-4]=n0
			layer.normals[-3]=n1
			layer.normals[-2]=n1
			layer.normals[-1]=n0
		if caps:
			_tri(q,q+last*tip,q+next*tip,axis,col)
			_tri(p,p+next*radius,p+last*radius,-axis,col)
		last=next
	layer=prev

func cylinder(p:Vector3,radius:float,length:float,tint,steps:int=12,kind:int=0)->void:
	tube(p-UP*(length*.5),p+UP*(length*.5),radius,tint,steps,kind)

func ring(p:Vector3,inner:float,outer:float,tint,steps:int=24,kind:int=0)->void:
	var last:=Vector3.RIGHT
	var tone:=shade(tint,kind)
	var center:=frame*p
	var n:=frame.basis.z
	for i in steps:
		var next:=frame.basis*Vector3.RIGHT.rotated(Z,(i+1)*TAU/steps)
		if i==0:last=frame.basis.x
		quad(center+last*inner,center+last*outer,center+next*outer,center+next*inner,n,tone)
		last=next

func bake()->Dictionary:
	var batches:={}
	for i in components.size():
		var batch:Sheet=components[i]
		if not batch.points.is_empty():
			batches[[&"Shell",&"Print",&"Detail",&"Horizon"][i]]=batch.mesh()
	return batches

static func mount(batches:Dictionary,parent:Node3D,mat:Material,mark_mat:Material,reflect:bool=false)->void:
	for key in batches:
		var node:=MeshInstance3D.new()
		node.name=key
		node.mesh=batches[key]
		node.material_override=mark_mat if key==&"Print" else mat
		if reflect and key!=&"Detail":node.layers=1|16
		if key!=&"Shell":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		parent.add_child(node)

func flush(parent:Node3D,mat:Material,mark_mat:Material,reflect:bool=false)->void:
	mount(bake(),parent,mat,mark_mat,reflect)

# One continuous rolled sheet around a quarter-turn. The tangent at the
# entrance follows the second axis, at the exit it follows minus the first.
func bend(center:Vector3,front:Vector3,side:Vector3,r:float,pipe:float,tint,arc:int=8,fins:int=12,kind:int=0)->void:
	var col:=shade(tint,kind)
	var t:=frame*center
	var f:=frame.basis*front.normalized()
	var s:=frame.basis*side.normalized()
	var pole:=f.cross(s)
	var prev_dir:=f
	var prev:=PackedVector3Array()
	for j in fins+1:
		var phi:=TAU*j/fins
		prev.append(t+f*(r+pipe*cos(phi))+pole*(pipe*sin(phi)))
	for i in arc:
		var a:float=PI*.5*(i+1)/arc
		var dir:=f*cos(a)+s*sin(a)
		var current:=PackedVector3Array()
		for j in fins+1:
			var phi:=TAU*j/fins
			current.append(t+dir*(r+pipe*cos(phi))+pole*(pipe*sin(phi)))
			if j>0:
				var angle:=TAU*(j-1)/fins
				var n:=prev_dir*cos(angle)+pole*sin(angle)
				quad(prev[j-1],current[j-1],current[j],prev[j],n,col)
				layer.normals[-3]=dir*cos(angle)+pole*sin(angle)
				layer.normals[-2]=dir*cos(phi)+pole*sin(phi)
				layer.normals[-1]=prev_dir*cos(phi)+pole*sin(phi)
		prev=current
		prev_dir=dir


func halo(p:Vector3,tint,radius:float=.83)->void:
	lamps.append([frame*p,tint,radius])

func vane(center:Vector3,relative:Vector3,u:Vector3,v:Vector3,tint)->void:
	var pivot:=frame*center
	face(center+relative,u,v,tint,Finish.SPIN)
	for i in 4:layer.uv[layer.uv.size()-i-1]=Vector2(pivot.x,pivot.y)
