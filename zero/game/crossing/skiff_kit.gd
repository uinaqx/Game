## Static local meshes use one surface. Materials are batched by vertex
## colour, with self-illumination and surface polish encoded in UV.x/y.
extends RefCounted
const TAR_DECK:=Color("435053")
const WHITE:=Color("cbd1c8")
const GLOW:=Color("ede9ce")
const AMBER:=Color("ced6b9")
const GOLD:=Color("b4a87e")
const FIRE:=Color("e1532f")
const RED:=Color("a74835")
const RUST:=Color("873f32")
const SKY:=Color("b1c6b7")
const SAGE:=Color("50685c")
const TEAL:=Color("596f61")
const STEEL:=Color("4c5855")
const METAL:=Color("888e8a")
const ZINC:=Color("aeb8b9")
const INK:=Color("1a2329")
const BLACK:=Color("0c1117")
const SLATE:=Color("393f3d")
const GLASS:=Color("2d403c")
const GREEN:=Color("9ad5a1")
const LAMP:=Color("fffcd9")

var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _uv:=PackedVector2Array()
var _faces:=PackedInt32Array()

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,polish:float=0.,lamp:float=0.)->void:
	var idx:=_p.size()
	var normal:=(b-a).cross(c-a).normalized()
	if normal.length_squared()<.1:return
	_p.append(a)
	_p.append(b)
	_p.append(c)
	_p.append(d)
	var surface:=Vector2(lamp,polish)
	for i in 4:
		_n.append(normal)
		_c.append(col)
		_uv.append(surface)
	_faces.append(idx)
	_faces.append(idx+2)
	_faces.append(idx+1)
	_faces.append(idx)
	_faces.append(idx+3)
	_faces.append(idx+2)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,polish:float=0.,lamp:float=0.)->void:
	var idx:=_p.size()
	var normal:=(b-a).cross(c-a).normalized()
	if normal.length_squared()<.1:return
	_p.append(a)
	_p.append(b)
	_p.append(c)
	var surface:=Vector2(lamp,polish)
	for i in 3:
		_n.append(normal)
		_c.append(col)
		_uv.append(surface)
	_faces.append(idx)
	_faces.append(idx+2)
	_faces.append(idx+1)

func _prism(p:Vector3,i:Vector3,j:Vector3,k:Vector3,col:Color,polish:float=0.,lamp:float=0.)->void:
	var a:=p-i-j-k
	var b:=p+i-j-k
	var c:=p+i+j-k
	var d:=p-i+j-k
	var e:=p-i-j+k
	var f:=p+i-j+k
	var g:=p+i+j+k
	var h:=p-i+j+k
	_quad(a,d,c,b,col,polish,lamp)
	_quad(e,f,g,h,col,polish,lamp)
	_quad(a,e,h,d,col,polish,lamp)
	_quad(b,c,g,f,col,polish,lamp)
	_quad(c,d,h,g,col,polish,lamp)
	_quad(a,b,f,e,col.darkened(.13),polish,lamp)

func _box(p:Vector3,size:Vector3,col:Color,polish:float=0.,lamp:float=0.)->void:
	_prism(p,Vector3(.5*size.x,0,0),Vector3(0,.5*size.y,0),Vector3(0,0,.5*size.z),col,polish,lamp)

func _stick(a:Vector3,b:Vector3,w:float,thick:float,col:Color,polish:float=0.,lamp:float=0.) -> void:
	var d:=(b-a).normalized()
	var i:=d.cross(Vector3.UP if absf(d.y)<.94 else Vector3.BACK).normalized()
	var j:=d.cross(i)
	_prism((a+b)*.5,i*w*.5,j*thick*.5,(b-a)*.5,col,polish,lamp)

func _cyl(a:Vector3,b:Vector3,r:float,col:Color,n:int=8,top:float=-1.,polish:float=.25,lamp:float=0.)->void:
	var d:=(b-a).normalized()
	var i:=d.cross(Vector3.UP if absf(d.y)<.94 else Vector3.BACK).normalized()
	var j:=d.cross(i)
	var m:=i
	var q:=top if top>=0. else r
	for f in n:
		var angle:=TAU*(f+1)/n
		var v:=i*cos(angle)+j*sin(angle)
		if q>.0001:
			_quad(a+m*r,a+v*r,b+v*q,b+m*q,col,polish,lamp)
			_tri(b,b+m*q,b+v*q,col,polish,lamp)
		else:_tri(a+m*r,a+v*r,b,col,polish,lamp)
		_tri(a,a+v*r,a+m*r,col.darkened(.11),polish,lamp)
		m=v

func _rim(p:Vector3,normal:Vector3,r:float,w:float,col:Color,n:int=18,trim:bool=false,lamp:float=0.) ->void:
	var d:=normal.normalized()
	var i:=d.cross(Vector3.UP if absf(d.y)<.94 else Vector3.BACK).normalized()
	var j:=d.cross(i)
	var m:=i
	for f in n:
		var angle:=TAU*(f+1)/n
		var v:=i*cos(angle)+j*sin(angle)
		var color:=WHITE if trim and (f*8/n)%2==0 else col
		var a:=p+m*r
		var b:=p+v*r
		var dirs:=[m,d,-m,-d,m]
		var ends:=[v,d,-v,-d,v]
		for k in 4:_quad(a+dirs[k]*w,b+ends[k]*w,b+ends[k+1]*w,a+dirs[k+1]*w,color,.39,lamp)
		m=v

# A passage worker can collect the next surface without touching a
# rendering server resource. Normal skiff construction stays immediate.
var stage_surface:=false
var staged:Array=[]

func _out() -> ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_p
	data[Mesh.ARRAY_NORMAL]=_n
	data[Mesh.ARRAY_TEX_UV]=_uv
	data[Mesh.ARRAY_COLOR]=_c
	data[Mesh.ARRAY_INDEX]=_faces
	_p=PackedVector3Array()
	_n=PackedVector3Array()
	_c=PackedColorArray()
	_uv=PackedVector2Array()
	_faces=PackedInt32Array()
	if stage_surface:
		staged=data
		return null
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

## Bevel a box around the vertical axis. Inset roofs produce a raised rim.
func _chamfer(p:Vector3,size:Vector3,bevel:float,cut:float,col:Color,polish:float=.48) -> void:
	var r:=size*.5
	var tint:=col.lightened(.075)
	var pts:=[Vector3(-r.x+bevel,0.,r.z),Vector3(r.x-bevel,0.,r.z),Vector3(r.x,0.,r.z-bevel),Vector3(r.x,0.,-r.z+bevel),Vector3(r.x-bevel,0.,-r.z),Vector3(-r.x+bevel,0.,-r.z),Vector3(-r.x,0.,-r.z+bevel),Vector3(-r.x,0.,r.z-bevel)]
	var top:=Vector3.UP*r.y
	for n in 8:
		var a:Vector3=pts[n]
		var b:Vector3=pts[(n+1)%8]
		var a1:=p+a+top-Vector3.UP*cut
		var b1:=p+b+top-Vector3.UP*cut
		_quad(p+a-top,p+b-top,b1,a1,col,polish)
		var a2:=p+a+top-Vector3(signf(a.x),0.,signf(a.z))*cut*.79
		var b2:=p+b+top-Vector3(signf(b.x),0.,signf(b.z))*cut*.79
		if cut>.0001:_quad(a1,b1,b2,a2,tint,polish)
		_tri(a2,b2,p+top,col,polish)

## Rounded ring pairs. Per-station side and fore-aft radii allow anatomically
## shaped sleeves, knees and collars without unposed tube intersections.
func _rings(center:Vector3,stations:Array,col:Color,n:int=8,polish:float=.26) -> void:
	for level in range(1,stations.size()):
		var l:Array=stations[level-1]
		var h:Array=stations[level]
		var first:Vector3
		var second:Vector3
		var previous:=Vector3.ZERO
		var base:=center+Vector3(0,l[0],l[3])
		var top:=center+Vector3(0,h[0],h[3])
		var cloth:Color=h[4] if h.size()>4 else col
		for j in n+1:
			var angle:=j*TAU/n
			var cs:=cos(angle)
			var sn:=sin(angle)
			var a:=base+Vector3(sn*l[1],0,cs*l[2])
			var b:=top+Vector3(sn*h[1],0,cs*h[2])
			var radial:=Vector3(sn*h[2],.0,cs*h[1]).normalized()
			var axis:=(b-a).normalized()
			var normal:=(radial-axis*axis.dot(radial)).normalized()
			if j>0:
				_quad(first,a,b,second,cloth,polish)
				_n[-4]=previous
				_n[-3]=normal
				_n[-2]=normal
				_n[-1]=previous
				if level==1:_tri(first,base,a,col.darkened(.17),polish)
				if level==stations.size()-1:_tri(second,b,top,cloth,polish)
			first=a
			second=b
			previous=normal

## One set of barrels, posts and illuminated inward chevrons.
func markers(k:int)->ArrayMesh:
	var color:Color=[GREEN,AMBER,SKY,GREEN][k]
	var hull:Color=[TEAL,FIRE,STEEL,TEAL][k]
	for side in [-1.,1.]:
		var p:=Vector3(side*4.74,0.,0.)
		_cyl(p-Vector3.UP*.173,p+Vector3.UP*.19,.74,BLACK,10,.72,.62)
		_cyl(p+Vector3.UP*.19,p+Vector3.UP*.43,.71,hull,10,.645,.52)
		_cyl(p+Vector3.UP*.43,p+Vector3.UP*.53,.645,color,10,.595,.23,.69)
		_cyl(p+Vector3.UP*.53,p+Vector3.UP*.77,.595,INK,10,.31,.52)
		_cyl(p,p+Vector3.UP*3.52,.119,SLATE,6)
		for n in 3:
			var base:=p+Vector3.UP*(.78+.51*n)
			_cyl(base,base+Vector3.UP*.25,.127,WHITE,6,.127,.29,.26)
		var q:=p+Vector3.UP*3.04
		_box(q,Vector3(1.23,1.46,.151),BLACK,.55)
		_box(q+Vector3.BACK*.078,Vector3(1.16,1.39,.041),SLATE,.34)
		var x:=Vector3(side,0.,0.)
		var d0:=q+Vector3.BACK*.152
		for s in [-1.,1.]:
			var b:=d0+Vector3(0,s*.49,.0)
			_stick(d0-x*.355,b+x*.325,.098,.148,color,.3,1.)
			_box(d0+Vector3.UP*s*.713,Vector3(1.177,.046,.051),color,.3,.7)
		if k==3:_box(d0+Vector3.UP*-.97,Vector3(.953,.146,.164),FIRE,.3,.47)
		_cyl(p+Vector3.UP*3.73,p+Vector3.UP*3.861,.17,BLACK,7)
		_cyl(p+Vector3.UP*3.861,p+Vector3.UP*4.09,.152,color,7,.126,.7,1.)
	if k==1:
		# A floating boom above the surface. Pale seal bands and worn tyres.
		_cyl(Vector3(-4.21,.19,0),Vector3(4.21,.19,0),.131,BLACK,6)
		for i in range(-3,4):
			var a:=Vector3(i*1.12-.51,.205,0)
			_cyl(a,a+Vector3.RIGHT*1.02,.386,FIRE,8,-1,.54)
			for u in [.127,.747]:
				_cyl(a+Vector3.RIGHT*u,a+Vector3.RIGHT*(u+.15),.392,LAMP,8,-1,.22,.22)
	return _out()

func transponder()->ArrayMesh:
	# A navigation receiver projects a reticle on each data source.
	for i in 4:
		var ray:=Vector3(sin(PI*.5*i),cos(PI*.5*i),0.)
		for side in [-1.,1.]:
			var normal:Vector3=Vector3(ray.y,-ray.x,0.)*side
			_stick(ray*.857,ray*.389+normal*.468,.06,.084,AMBER,.31,1.)
	_box(Vector3.ZERO,Vector3(.219,.219,.17),LAMP,.22,1.)
	return _out()

func lift()->ArrayMesh:
	# Local +X runs from the fixed trunnion to the centre lock. Rotating
	# the starboard leaf by PI lets both halves share this mesh.
	var green:=Color("265967")
	var ochre:=Color("e39a41")
	_box(Vector3(6.66,.03,0.),Vector3(13.32,.47,3.78),green,6.45)
	_box(Vector3(6.66,.32,.0),Vector3(13.32,.16,3.86),TAR_DECK,.44)
	for i in 6:
		_box(Vector3(1.05+2.17*i,.41,.0),Vector3(1.07,.025,.116),WHITE,.21)
		_box(Vector3(1.05+2.17*i,-.323,.0),Vector3(.16,.261,3.52),INK)
	for s:float in [-1.,1.]:
		var z:=1.823*s
		_box(Vector3(6.66,1.497,z),Vector3(13.32,.087,.098),ochre,.39)
		_box(Vector3(6.66,.912,z),Vector3(13.32,.069,.083),ZINC,.55)
		_box(Vector3(6.66,.038,z),Vector3(13.32,.594,.256),INK,.41)
		_box(Vector3(6.66,.373,z),Vector3(13.32,.091,.277),METAL,.53)
		_box(Vector3(6.66,-.322,z),Vector3(13.32,.141,.301),green,.53)
		_box(Vector3(6.66,-.291,s*.902),Vector3(13.32,.226,.156),SLATE)
		for i in 9:
			var x:=i*1.444+.827
			var pt:=Vector3(x,.0,z+s*.143)
			_quad(pt+Vector3(-.64,-.211,0),pt+Vector3(.071,-.211,0),pt+Vector3(.429,.287,0),pt+Vector3(-.282,.287,0),ochre,.43,.18)
			_box(Vector3(x,1.005,z),Vector3(.085,1.054,.081),green,.41)
			if i%3==1:
				_box(Vector3(x,1.51,z),Vector3(.644,.094,.137),GLOW,.24,.78)
			if i<8:
				var root:=Vector3(x,-.203,z-.527*s)
				_stick(root,root+Vector3(1.444,.0,-1.048*s),.143,.106,STEEL)
		var end:=Vector3(13.063,.738,z)
		_box(end,Vector3(.376,2.143,.361),green,.51)
		_box(end+Vector3(0,.213,.203*s),Vector3(.306,.981,.064),WHITE,.19,.326)
		_box(end+Vector3(0,.921,.203*s),Vector3(.412,.274,.076),FIRE,.29,1.)
		_cyl(end+Vector3(0,1.072,0),end+Vector3(0,1.367,0),.18,FIRE,8,.167,.39,.97)
	_cyl(Vector3(0,0,-2.16),Vector3(0,0,2.16),.419,INK,10)
	return _out()

# Reuse the harbour's painted glyph atlas. UV.x above 2 identifies a baked
# sign face, so even the smallest serial plates stay on the main surface.
const Stencil=preload("res://world/stencil.gd")
func _print(p:Vector3,x:Vector3,y:Vector3,words:String,h:float,ink:Color=WHITE)->void:
	# Identifiers are brushed into metal. Only the intake and pumping bays
	# use large wayfinding codes. Omit repeated ads and staff captions.
	if words in ["引水渠","管制区","泵站","压力监测","海水泵","维修专用","检修通道"]:
		words={"引水渠":"B1","管制区":"B2","泵站":"P4","压力监测":"R2","海水泵":"P4","维修专用":"B2","检修通道":"07"}[words]
	else:
		for i in words.length():
			if words.unicode_at(i)>127:return
	if not Stencil.REGIONS.has(words):
		if words.length()<2:
			push_warning("Missing harbour stencil "+words)
			return
		for i in words.length():
			_print(p+x*((i-.5*(words.length()-1))*.77*h),x,y,words[i],h,ink)
		return
	var rect:Rect2=Stencil.REGIONS[words].grow(1.5)
	var a:=x*(.5*h*rect.size.aspect())
	var b:=y*(.5*h)
	_quad(p-a-b,p+a-b,p+a+b,p-a+b,ink.lerp(Color("afa994"),.36))
	for i in 4:
		var corner:=Vector2(1 if i==1 or i==2 else 0,1 if i<2 else 0)
		_uv[_uv.size()-4+i]=Vector2(2.,.0)+(rect.position+corner*rect.size)/2048.
