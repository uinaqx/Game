## Cape station. Local coordinates run from the greenhouse lock toward the
## cliff elevator. The azimuth motors coast to a stop when bus A is isolated.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK="1b2d33"
const GRAPHITE="334750"
const SALT="d7dfd8"
const STEEL="637a7c"
const ORANGE="da5024"
const AMBER="eda536"
const BLUE="296170"
const LENS="81ddc9"

# Footprints are authored about their centres, also the local model origins.
# The long viewing slot runs down x=0 to the sniper at the end of the apron.
const SITE=[
	[-7.7,1.2,5.6,3.6,3.85,"wall","lock"],
	[7.7,1.2,5.6,3.6,3.85,"wall","lock"],
	[-2.9,-5.,3.9,.94,1.14,"concrete","baffle"],
	[6.8,-11.9,3.2,7.3,2.42,"steel","carrier"],
	[-10.6,-14.8,2.55,6.2,2.64,"container","freight","07"],
	[-.25,-19.,5.2,.98,1.06,"concrete","baffle"],
	[10.7,-22.,3.5,1.35,1.13,"case","stores"],
	[-6.65,-26.4,3.3,2.15,2.12,"steel","starter"],
	[5.1,-31.,2.55,6.2,2.64,"container","freight","06"],
	[-1.15,-35.,3.6,1.35,1.13,"case","stores"],
	[-9.,-45.,8.,8.4,5.65,"concrete","array"],
	[9.7,-44.,5.2,.98,1.06,"concrete","baffle"],
	[3.05,-49.,2.5,2.1,2.08,"steel","starter"],
	[-6.,-54.2,4.,1.35,1.13,"case","stores"],
	[10.2,-60.3,4.7,5.6,4.25,"concrete","relay"],
	[-10.45,-64.5,2.55,6.2,2.64,"container","freight","04"],
	[-.65,-65.,4.7,.98,1.12,"concrete","baffle"],
	[4.3,-71.,2.95,2.1,2.08,"steel","starter"],
	[-5.5,-74.,4.,.98,1.12,"concrete","baffle"],
	[10.6,-76.,3.6,1.35,1.13,"case","stores"],
	[9.,-86.,6.4,3.4,3.55,"wall","switchgear"],
	[-10.9,-82.,3.9,1.35,1.13,"case","stores"],
	[-.9,-82.5,4.6,2.1,2.25,"steel","starter"],
	[-8.,-93.,7.3,3.2,2.42,"steel","carrier"],
	[2.,-94.3,3.9,.98,1.12,"concrete","baffle"],
	[10.2,-96.,2.55,6.2,2.64,"container","freight","08"],
	[-2.65,-101.,3.6,1.35,1.13,"case","stores"],
	[5.45,-104.,2.45,2.1,2.08,"steel","starter"],
	[10.,-111.,3.9,.98,1.12,"concrete","baffle"],
	[-11.,-108.,2.95,2.1,2.08,"steel","starter"],
	[-4.1,-113.,3.6,.98,1.12,"concrete","baffle"],
	[-9.25,-119.25,13.5,9.5,8.65,"wall","vault"],
	[10.75,-119.25,10.5,9.5,8.65,"wall","vault"]
]

static func plan()->Dictionary:
	var blocks:=[]
	for m in SITE:
		blocks.append({"rect":Rect2(m[0]-m[2]*.5,m[1]-m[3]*.5,m[2],m[3]),"h":m[4],"type":m[5]})
	return {
		"name":"海岬雷达站","operation":true,"site":19,
		"bounds":Rect2(-16.,-124.,32.,136.),"slab":Rect2(-16.6,-124.6,33.2,137.2),
		"spawn":Vector3(0,0,4),"exit":Vector3(1.5,0,-122.8),"gate_x":1.5,
		"blocks":blocks,
		"groups":[
			[Vector3(-5.8,0,-15),Vector3(3.7,0,-17.2),Vector3(9.3,0,-24),Vector3(-8.2,0,-29.2),Vector3(-1.5,0,-32.6)],
			[Vector3(6.7,0,-46.4),Vector3(-3.1,0,-47.2),Vector3(-8.8,0,-57),Vector3(12.9,0,-54.8),Vector3(14.66,0,-65.7)],
			[Vector3(.28,0,-77.4),Vector3(-9.,0,-78.),Vector3(9.6,0,-80.4),Vector3(-5.,0,-85.6),Vector3(3.4,0,-88.4)],
			[Vector3(-10.7,0,-96.6),Vector3(10.4,0,-101.),Vector3(-6.5,0,-104.),Vector3(1.5,0,-105.5)]
		],
		"snipers":[9,10],
		"stations":[[Vector3(-7.35,0,-39.84),Vector3(-10.65,0,-39.84)],
			[Vector3(7.76,0,-83.37),Vector3(10.56,0,-83.37)]],
		"handles":[[Vector3(-7.467,1.292,-40.608),Vector3(-10.767,1.292,-40.608)],
			[Vector3(7.858,1.026,-84.21),Vector3(10.658,1.026,-84.21)]],
		"ground":"656866","sky":"2b4049","horizon":"c8aca0","sun":"ffdfc7",
		"sun_dir":Vector3(.236,.347,-.908),"fog":.0049,"wet":true,"weather":"clear"
	}

const PIVOTS=[Vector3(-9.,13.63,-45.8),Vector3(6.4,22.4,-145.)]
const RADII=[9.22,13.55]
const SOCK=Vector3(17.35,7.8,-23.5)
var _dishes:Array[MeshInstance3D]=[]
var _sock:MeshInstance3D
var _switches:MeshInstance3D
var _isolators:MeshInstance3D
var _clock:=0.
var _cut:=-1.

func _machine(root:Node3D,k:Kit,paint:Material,p:Vector3,label:String)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=k.background.mesh()
	node.position=p
	node.material_override=paint
	node.layers=1|16
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(node)
	return node

func animate(root:Node3D,layout:Dictionary,paint:Material,tier:int)->void:
	_dishes.clear()
	_clock=0.
	_cut=-1.
	for i in PIVOTS.size():
		var k:=Kit.new()
		k.layer=k.background
		k.tier=tier
		_reflector(k,RADII[i],-.24 if i==0 else -.39)
		_dishes.append(_machine(root,k,paint,PIVOTS[i],"Azimuth%d"%i))
	var fabric:=Kit.new()
	fabric.layer=fabric.background
	for j in 6:
		var a:=Vector3(.62+j*.46,-.02*j*j,0.)
		var b:=Vector3(1.08+j*.46,-.02*(j+1)*(j+1),0.)
		fabric.tube(a,b,.45-j*.044,ORANGE if j%2==0 else SALT,10,F.LEAF,false,.45-(j+1)*.044)
	for j in 4:
		fabric.beam(Vector3.ZERO,Vector3(.62,cos(j*PI*.5)*.45,sin(j*PI*.5)*.45),.029,.029,INK)
	var handles:=Kit.new()
	handles.layer=handles.background
	for beam in layout.handles[0]:
		var x:float=beam.x
		for s:float in [-1.,1.]:
			handles.beam(Vector3(x+s*.183,0.,.0),Vector3(x+s*.183,.374,.126),.069,.079,SALT,F.INOX)
		handles.tube(Vector3(x-.276,.374,.126),Vector3(x+.274,.374,.126),.076,ORANGE,10,F.ENAMEL)
	_isolators=_machine(root,handles,paint,Vector3(.0,.918,-40.81),"IsolatorHandles")
	_sock=_machine(root,fabric,paint,SOCK,"Windsock")
	# The lamp lenses are recessed behind a shutter until both ties close.
	var light:=Kit.new()
	light.layer=light.background
	for s:float in [-1.,1.]:
		light.box(Vector3(1.5+s*3.87,2.4,-114.43),Vector3(.095,3.86,.052),LENS,F.LIT)
	light.box(Vector3(1.5,2.92,-123.87),Vector3(2.6,.085,.064),LENS,F.LIT)
	_switches=_machine(root,light,paint,Vector3.ZERO,"HoistPermissive")
	_switches.visible=false
	seek(0.)

func react(step:int,complete:bool)->void:
	if step==0 and not complete:_cut=-1.
	elif _cut<0.:_cut=_clock
	if is_instance_valid(_switches):_switches.visible=step>=2 or complete

func seek(time:float)->void:
	_clock=time
	# Exponential coast preserves both angle and angular speed at the cut.
	var shaft:=time
	if _cut>=0.:shaft=_cut+1.05*(1.-exp(-maxf(0.,time-_cut)/1.05))
	for i in _dishes.size():
		_dishes[i].rotation.y=.64-shaft*.24 if i==0 else -1.18+shaft*.162
	if is_instance_valid(_isolators):
		_isolators.rotation.x=0. if _cut<0. else 2.48*smoothstep(.0,.31,time-_cut)
	if is_instance_valid(_sock):
		_sock.rotation=Vector3(.16*sin(time*4.),-.37+.17*sin(time*1.7),.08*sin(time*7.6)+.12*sin(time*2.2))

func _quad(k:Kit,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint,finish:int=0)->void:
	k.quad(k.frame*a,k.frame*b,k.frame*c,k.frame*d,k.frame.basis*(b-a).cross(d-a).normalized(),k.shade(tint,finish))

# Reflector axis is local +Z. z = r²/(4f). The outer hoop lies .32R
# forward of the vertex, and three suspended spars converge at the focus.
func _reflector(k:Kit,r:float,tilt:float)->void:
	var n:=36 if k.tier else 24
	var rings:=7 if k.tier else 4
	k.cylinder(-Y*r*.276,r*.218,r*.134,INK,16)
	k.cylinder(-Y*r*.224,r*.244,r*.055,ORANGE,16)
	for s:float in [-1.,1.]:
		k.beam(Vector3(s*.141,-.24,0.)*r,Vector3(s*.176,.0,0.)*r,r*.149,r*.078,STEEL,F.ENAMEL)
		k.tube(X*r*.117*s,X*r*.222*s,r*.082,SALT,12)
		k.tube(X*r*.222*s,X*r*.24*s,r*.053,ORANGE,8)
	k.orient(Vector3.ZERO,Basis(X,tilt))
	k.tube(-Z*.118*r,Z*.21*r,r*.145,GRAPHITE,n/2,F.STEEL,true,.205*r)
	k.tube(Z*.035*r,Z*.084*r,r*.203,STEEL,n/2,F.RIB)
	k.push(Z*.19*r)
	for i in n:
		var u:=X.rotated(Z,TAU*i/n)
		var v:=X.rotated(Z,TAU*(i+1)/n)
		var color:String=["dfe5e2","e4e3d9","cbd8dc","ebebe3"][i%4]
		var a:=Vector3.ZERO
		var b:=a
		for j in range(1,rings+1):
			var f:=float(j)/rings
			var c:=(v+Z*.32*f)*f*r
			var d:=(u+Z*.32*f)*f*r
			var pale:String=color if j<rings or i%12 not in [0,1] else ORANGE
			if j==1:
				k.tri(a,d,c,pale,F.ENAMEL)
				k.tri(a,c,d,STEEL)
			else:
				_quad(k,a,d,c,b,pale,F.ENAMEL)
				_quad(k,b,c,d,a,"849798")
			if k.tier:
				# Narrow standing seams follow the double curvature.
				var lip:=Z*.014
				var side:=Z.cross(u)*.041
				if j>1:_quad(k,a+lip,d+lip,d+side+lip,a+side+lip,"a2b4b4")
				_quad(k,d+lip,c+lip,c*.996+lip,d*.996+lip,"a6b4b1")
			a=d
			b=c
		_quad(k,a,b,b-Z*.19,a-Z*.19,ORANGE if i%6<2 else SALT,F.ENAMEL)
		if i%(3 if k.tier else 2)==0:
			var anchor:=u*.18*r-Z*.131*r
			var mid:=u*.62*r+Z*.018*r
			k.beam(anchor,mid,.144,.175,SALT)
			k.beam(mid,a-Z*.145,.138,.153,SALT)
			k.beam(anchor,u*r*.42+Z*.047*r,.105,.098,GRAPHITE)
			k.beam(mid,u*r*.42+Z*.047*r,.106,.098,GRAPHITE)
			k.beam(mid,u.rotated(Z,TAU/12.)*.62*r+Z*.018*r,.118,.113,SALT)
			if k.tier:
				k.beam(mid,u*r*.79+Z*.196*r,.084,.083,GRAPHITE)
				k.beam(mid,u*r*.62+Z*.116*r,.097,.095,SALT)
				k.beam(u*.175*r-Z*.126*r,a-Z*.133,.056,.056,STEEL)
		if i%(n/3)==n/12:
			var tip:=Z*.783*r+u*.037*r
			k.beam(u*.858*r+Z*.229*r,tip,.155,.163,GRAPHITE)
			k.beam(v*.857*r+Z*.23*r,tip,.092,.098,ORANGE)
			k.beam(u*.811*r+Z*.205*r,u*.889*r+Z*.25*r,.266,.225,SALT)
	k.tube(Z*.0,Z*.082*r,.105*r,GRAPHITE,12)
	k.ring(Z*(.082*r+.01),r*.055,r*.087,SALT,12)
	k.tube(Z*.677*r,Z*.76*r,r*.067,INK,12,F.INOX,true,.041*r)
	k.tube(Z*.747*r,Z*.812*r,r*.053,ORANGE,12)
	k.tube(Z*.812*r,Z*.865*r,r*.039,SALT,12,F.STEEL,true,.023*r)
	k.pop()
	k.pop()

func _plinth(k:Kit,pivot:Vector3,r:float,deck:float)->void:
	var top:=pivot.y-r*.33
	var h:=top-deck
	k.push(Vector3(pivot.x,deck,pivot.z))
	k.tube(Vector3.ZERO,Y*(h-.77),r*.335,"878884",16,F.CAST,false,r*.209)
	k.tube(Y*(h*.31),Y*(h*.5),r*.308,ORANGE,16,F.ENAMEL,false,r*.281)
	for i in 8:
		k.push(Vector3.ZERO,TAU*i/8)
		k.beam(Z*r*.358,Y*(h-.44)+Z*.223*r,.29,.41,"b3b1a1",F.CAST)
		k.pop()
	k.cylinder(Y*(h-1.06),r*.369,.26,INK,16)
	k.cylinder(Y*(h-.85),r*.38,.18,SALT,16)
	k.cylinder(Y*(h-.4),r*.278,.79,GRAPHITE,16,F.GRILLE)
	k.cylinder(Y*(h-.13),r*.282,.095,ORANGE,16)
	for i in 16:
		var p:=X.rotated(Y,TAU*i/16)*r*.369+Y*(h-.79)
		var q:=p.rotated(Y,TAU/16)
		k.beam(p,p+Y,.069,.069,SALT)
		k.beam(p+Y,q+Y,.068,.086,AMBER)
		if k.tier:k.beam(p+Y*.47,q+Y*.47,.052,.043,GRAPHITE)
	k.pop()

# Five pairs of equilateral fans form the shell. Reproject their midpoints
# after each split so the seams meet even at the pentagonal vertices.
func _facet(k:Kit,a:Vector3,b:Vector3,c:Vector3,lod:int,r:float)->void:
	if lod>0:
		var u:=(a+b).normalized()
		var v:=(b+c).normalized()
		var w:=(c+a).normalized()
		_facet(k,a,u,w,lod-1,r)
		_facet(k,b,v,u,lod-1,r)
		_facet(k,c,w,v,lod-1,r)
		_facet(k,u,v,w,lod-1,r)
		return
	var centre:=(a+b+c)/3.
	if centre.y<-.545:return
	var tone:String=["d3d9d5","e9ece9","cad3d3","dbe2e1","e4e7db","dae0e2"][k.rng.randi_range(0,5)]
	k.tri(a*r,b*r,c*r,"8c9f9f")
	if centre.y<-.34 and centre.x>.12:tone="9ba9af"
	k.tri(a.lerp(centre,.071)*(r+.018),b.lerp(centre,.071)*(r+.018),c.lerp(centre,.071)*(r+.018),tone,F.ENAMEL)

func _radome(k:Kit)->void:
	k.push(Vector3(25.74,0.,-61.3))
	k.cylinder(Y*4.28,9.19,8.56,GRAPHITE,32,F.GRILLE)
	k.tube(Y*5.24,Y*8.23,9.22,BLUE,32,F.STEEL,false,10.92)
	k.cylinder(Y*8.26,10.95,.45,ORANGE,32)
	k.cylinder(Y*8.62,10.84,.34,INK,32)
	k.cylinder(Y*8.82,11.34,.92,SALT,32,F.CAST)
	k.cylinder(Y*9.26,11.42,.27,INK,32)
	k.push(Y*13.78)
	for i in 5:
		var a:=Vector3(2,1,0).normalized().rotated(Y,i*TAU/5.)
		var b:=a.rotated(Y,TAU/5.)
		var u:=Vector3(2,-1,0).normalized().rotated(Y,(i+.5)*TAU/5.)
		var v:=u.rotated(Y,-TAU/5.)
		var depth:=3 if k.tier else 2
		_facet(k,Y,a,b,depth,11.85)
		_facet(k,b,a,u,depth,11.85)
		_facet(k,v,u,a,depth,11.85)
		_facet(k,u,v,-Y,depth,11.85)
	k.pop()
	# The bluff foot sits well below the cut edge of the play apron.
	k.tube(-Y*31.,-Y*.27,15.,INK,12,F.CAST,false,9.8)
	k.cylinder(-Y*.24,10.66,.48,STEEL,24,F.CAST)
	k.pop()

func _mast(k:Kit,p:Vector3,height:float)->void:
	k.push(p)
	var steps:=maxi(5,int(height/2.6))
	for j in steps:
		var base:=Y*j*height/steps
		var top:=Y*(j+1)*height/steps
		var color:=ORANGE if j%4<2 else SALT
		for i in 3:
			var a:=X.rotated(Y,i*TAU/3.)*(.31+.059*(steps-j))
			var b:=X.rotated(Y,i*TAU/3.)*(.31+.059*(steps-j-1))
			k.beam(base+a,top+b,.125,.125,color)
			k.beam(base+a,top+b.rotated(Y,TAU/3.),.074,.074,color)
			if k.tier:k.beam(base+a,base+a.rotated(Y,TAU/3.),.067,.067,color)
		if j==steps-2 or j==steps-4:
			var s:=1. if j==steps-2 else -1.
			k.box(base+X*.64*s,Vector3(1.37,.19,.21),INK)
			k.tube(base+X*1.02*s,base+X*1.02*s+Z*.48,.71,"c9d2d3",10)
			k.tube(base+X*1.02*s+Z*.46,base+X*1.02*s+Z*.55,.65,BLUE,10)
	k.cylinder(Y*(height+1.2),.086,2.73,INK,6)
	k.cylinder(Y*(height+2.53),.145,.24,"ff4325",8,F.LIT)
	k.halo(Y*(height+2.55),"ff4e24",.71)
	k.pop()

func _rail(k:Kit,width:float,high:float=1.24)->void:
	k.box(Y*.16,Vector3(width,.32,.35),"878b85",F.CAST)
	var count:=ceili(width/3.5)
	for i in count+1:
		k.box(Vector3(-width*.5+i*width/count,high*.5,0),Vector3(.119,high,.14),GRAPHITE)
	k.box(Y*high,Vector3(width,.102,.12),AMBER)
	k.box(Y*(high*.61),Vector3(width,.065,.065),STEEL)

func _line(k:Kit,a:Vector3,b:Vector3,sag:float,width:float,tint)->void:
	var p:=a
	var count:=clampi(int(a.distance_to(b)*.82),4,13)
	for i in range(1,count+1):
		var t:=float(i)/count
		var q:=a.lerp(b,t)-Y*4.*t*(1.-t)*sag
		k.beam(p,q,width,width,tint)
		p=q

func _baffle(k:Kit,w:float,h:float,d:float)->void:
	k.box(Y*.105,Vector3(w,.21,d),"747972",F.CAST,.018 if k.tier else 0.)
	k.box(Y*(h*.5+.087),Vector3(w-.032,h-.174,d*.735),"aaa898",F.CAST,.045 if k.tier else 0.)
	for side:float in [0.,PI]:
		k.push(Vector3.ZERO,side)
		var edge:=d*.368
		k.face(Vector3(0.,h-.186,edge+.004),X*(w-.10),Y*.27,ORANGE,F.PAINT)
		for i in [-1.,1.]:
			k.face(Vector3(i*(w*.5-.335),h-.186,edge+.009),X*.37,Y*.27,SALT,F.PAINT)
			k.box(Vector3(i*(w*.5-.806),.102,d*.501),Vector3(.32,.16,.012),INK,F.RUBBER)
			if k.tier:
				k.tube(Vector3(i*(w*.5-.285),.512,edge),Vector3(i*(w*.5-.285),.512,edge+.013),.038,GRAPHITE,6)
				k.face(Vector3(i*(w*.5-.552),h-.186,edge+.007),X*.076,Y*.27,SALT,F.PAINT)
		k.pop()
	for x:float in [-1.,1.]:
		k.face(Vector3(x*(w*.5-.014),h-.186,0.),-Z*x*d*.733,Y*.27,ORANGE,F.PAINT)

func _stores(k:Kit,w:float,h:float,d:float,tone:String)->void:
	k.box(Y*.087,Vector3(w,.174,d),INK,F.RUBBER)
	for s:float in [-1.,1.]:
		k.push(Vector3(w*.25*s,0,0))
		var size:=w*.5-.026
		k.box(Y*.642,Vector3(size,h-.174,d-.03),tone,F.ENAMEL,.072 if k.tier else 0.)
		k.box(Y*.98,Vector3(size+.009,.04,d),INK)
		for x:float in [-1.,1.]:
			k.box(Vector3(size*.32*x,h*.5+.08,0.),Vector3(.114,h-.161,d),GRAPHITE)
			k.box(Vector3(size*.32*x,h-.19,d*.5),Vector3(.159,.191,.044),STEEL)
			if k.tier:
				k.box(Vector3(size*.32*x,h-.19,d*.5+.012),Vector3(.09,.108,.035),INK)
				k.box(Vector3(size*.32*x,h-.19,-d*.5),Vector3(.152,.177,.044),STEEL)
		k.face(Vector3(0.,.611,d*.499),X*.706,Y*.317,INK)
		k.text("XM 1326",Vector3(0.,.611,d*.5),.121,SALT,.619)
		k.pop()

func _starter(k:Kit,w:float,h:float,d:float)->void:
	k.box(Y*.126,Vector3(w,.252,d),INK,F.RUBBER)
	k.box(Y*(h*.5+.094),Vector3(w-.056,h-.218,d-.12),"727f72",F.ENAMEL,.037 if k.tier else 0.)
	k.box(Y*(h-.086),Vector3(w,.172,d),GRAPHITE)
	for side:float in [0.,PI]:
		k.push(Vector3.ZERO,side)
		for x:float in [-1.,1.]:
			k.box(Vector3(x*(w*.5-.11),h*.5,0.),Vector3(.184,h,d),GRAPHITE)
			k.box(Vector3(x*(w*.5-.11),h-.43,0.),Vector3(.188,.308,d+.006),AMBER,F.CAUTION)
		k.box(Vector3(-w*.159,h*.582,d*.5-.033),Vector3(w*.429,h*.509,.047),INK,F.GRILLE)
		k.box(Vector3(w*.223,h*.553,d*.5-.047),Vector3(w*.229,h*.56,.043),GRAPHITE)
		k.face(Vector3(w*.223,h*.65,d*.5-.021),X*.41,Y*.24,"649995",F.GLASS)
		k.text("PWR",Vector3(w*.223,h*.46,d*.5-.017),.136,SALT)
		if k.tier:
			for j in 4:
				k.box(Vector3(w*.223+.093*(j-1.5),h*.533,d*.5-.007),Vector3(.058,.062,.041),ORANGE if j==3 else STEEL)
			for j in 2:
				k.box(Vector3(-w*.159,h*(.47+j*.184),d*.5-.012),Vector3(w*.428,.03,.035),STEEL)
		k.pop()
	for side:float in [-1.,1.]:
		k.face(Vector3(w*.501*side,.762,0.),-Z*side*d*.52,Y*.51,INK,F.GRILLE)

func _freight(k:Kit,w:float,h:float,d:float,tone:String,code:String)->void:
	k.box(Y*h*.5,Vector3(w-.103,h-.088,d-.107),tone,F.RIB)
	for sign_x:float in [-1.,1.]:
		k.push(Vector3.ZERO,0. if sign_x>0. else PI)
		k.box(Vector3(0,h*.5,d*.5-.059),Vector3(w-.07,h-.094,.102),tone,F.ENAMEL)
		k.box(Vector3(0,h*.5,d*.5-.008),Vector3(.079,h,.033),INK)
		for sign_i:float in [-1.,1.]:
			k.box(Vector3(w*.48*sign_i,h*.5,d*.5-.059),Vector3(.112,h,.121),GRAPHITE)
			k.box(Vector3(w*.5*sign_i-.054*sign_i,(h-.125 if sign_x>0 else .125),0.),Vector3(.11,.176,d),GRAPHITE)
			k.box(Vector3(w*.315*sign_i,h*.5,d*.5),Vector3(.051,h-.24,.057),STEEL)
			k.box(Vector3(w*.25*sign_i,.87,d*.5+.031),Vector3(.395,.057,.062),SALT)
			if k.tier:
				k.box(Vector3(w*.136*sign_i,h*.5,d*.5),Vector3(.051,h-.24,.057),STEEL)
				for j in 3:
					k.box(Vector3(w*.481*sign_i,.478+j*.791,d*.5),Vector3(.186,.09,.072),STEEL)
		k.text("KGTU 824391",Vector3(w*.241,2.06,d*.5+.031),.126,SALT,.884)
		k.text(code,Vector3(w*.5-.046,h*.484,1.64),.781,SALT,1.44,PI*.5)
		k.face(Vector3(w*.5-.046,h*.488,.596),-Z*.322,Y*1.87,ORANGE,F.PAINT)
		k.pop()

# Two eight-wheel security carriers, with a split glacis, recessed windows,
# recovery points and roof hatches. Both hulls are within their cover boxes.
func _carrier(k:Kit,tone:String)->void:
	var trim:="4c5d58"
	var tire_steps:=12 if k.tier else 8
	k.box(Y*.656,Vector3(2.41,.7,6.77),INK,F.RUBBER)
	k.box(Y*1.26,Vector3(2.78,.679,7.14),tone,F.ENAMEL,.141)
	k.box(Y*1.822-Z*.387,Vector3(2.662,1.05,5.86),tone,F.ENAMEL,.178)
	k.orient(Vector3(0.,1.864,2.766),Basis(X,.684))
	k.box(Vector3.ZERO,Vector3(2.63,.45,1.831),tone,F.ENAMEL,.112)
	k.pop()
	k.box(Vector3(0.,1.016,3.477),Vector3(2.843,.296,.311),INK,F.ENAMEL)
	k.box(Vector3(0.,1.34,3.571),Vector3(1.305,.275,.037),INK,F.GRILLE)
	k.text("B07",Vector3(.05,1.029,3.639),.158,SALT)
	k.box(Vector3(0.,2.369,-1.244),Vector3(2.2,.07,2.21),trim)
	k.box(Vector3(0.,1.524,-3.456),Vector3(1.339,1.447,.25),trim,F.GRILLE)
	for s:float in [-1.,1.]:
		k.orient(Vector3(.626*s,1.864,2.766),Basis(X,.684))
		k.box(Y*.225+Z*-.218,Vector3(1.116,.079,.706),INK)
		k.box(Y*.267+Z*-.22,Vector3(1.016,.03,.573),"3a666b",F.GLASS)
		k.box(Y*.281+Z*.267,Vector3(.962,.045,.067),trim)
		k.pop()
		k.box(Vector3(1.013*s,1.37,3.535),Vector3(.523,.26,.173),INK)
		for j in 2:
			k.box(Vector3(s*(.898+j*.238),1.37,3.624),Vector3(.193,.125,.019),"c0dcd8" if j==0 else AMBER,F.GLASS)
		k.box(Vector3(s*1.387,1.306,0.),Vector3(.421,.281,7.061),trim,F.ENAMEL,.042 if k.tier else 0.)
		k.box(Vector3(s*1.478,.94,3.329),Vector3(.158,.532,.203),INK,F.RUBBER)
		k.cylinder(Vector3(s*.57,2.38,.753),.474,.087,trim,10)
		k.box(Vector3(s*.57,2.335,-3.045),Vector3(.821,.082,.357),INK,F.GRILLE)
		for j in 4:
			var p:=Vector3(1.264*s,.606,-2.577+j*1.71)
			k.tube(p-X*.136*s,p+X*.321*s,.615,"20292a",tire_steps,F.RUBBER)
			k.tube(p+X*.318*s,p+X*.337*s,.362,trim,tire_steps)
			if k.tier:
				k.tube(p+X*.333*s,p+X*.359*s,.221,INK,8)
				for n in 10:
					var ang:=n*TAU/10
					k.orient(p+X*.125*s+Y.rotated(X,ang)*.595,Basis(X,ang))
					k.box(Vector3.ZERO,Vector3(.388,.056,.172),INK,F.RUBBER)
					k.pop()
			k.box(Vector3(s*1.354,1.788,-2.464+j*1.541),Vector3(.161,.632,1.415),tone,F.ENAMEL,.061 if k.tier else 0.)
			if j==3:
				k.box(Vector3(s*1.431,1.929,2.145),Vector3(.042,.28,.849),INK,F.GLASS)
			else:
				k.box(Vector3(s*1.426,1.93,-2.464+j*1.541),Vector3(.045,.12,.464),trim,F.GRILLE)
			if j==1:k.text("06",Vector3(s*1.44,1.68,-.954),.292,SALT,.514,s*PI*.5)
		k.box(Vector3(s*1.17,1.82,-3.323),Vector3(.297,.136,.064),ORANGE,F.GLASS)
		k.box(Vector3(s*.817,.929,3.58),Vector3(.23,.15,.15),AMBER)
		if k.tier:
			for j in 5:
				k.box(Vector3(s*1.6,1.303,j*1.4-2.8),Vector3(.025,.061,.191),SALT)
			k.tube(Vector3(s*.944,1.5,-3.265),Vector3(s*.944,2.154,-3.265),.067,INK,6)

func _washer(k:Kit,p:Vector3,r:float,color:String,f:int=0)->void:
	k.tube(p,p+Z*.029,r,color,12 if k.tier else 8,f)

func _isolation(k:Kit,number:String)->void:
	k.box(Y*1.19-Z*.166,Vector3(1.137,1.78,.257),INK,F.ENAMEL,.052)
	k.box(Y*1.19-Z*.048,Vector3(1.068,1.691,.12),STEEL,F.ENAMEL,.029)
	k.face(Y*1.774+Z*.016,X*.957,Y*.369,INK)
	k.text(number,Vector3(-.279,1.786,.022),.203,SALT)
	k.face(Vector3(.155,1.774,.02),X*.405,Y*.234,"497e72",F.SCAN)
	k.box(Vector3(-.117,1.119,.023),Vector3(.603,.754,.057),GRAPHITE,F.ENAMEL)
	for s:float in [-1.,1.]:
		var x:=-.117+s*.183
		k.box(Vector3(x,1.145,.055),Vector3(.104,.618,.047),INK)
		k.box(Vector3(x,1.379,.099),Vector3(.136,.167,.111),AMBER)
		k.tube(Vector3(x-.076,.918,.09),Vector3(x+.076,.918,.09),.081,GRAPHITE,8)
	_washer(k,Vector3(.298,1.393,.027),.117,INK)
	_washer(k,Vector3(.298,1.393,.057),.068,LENS,F.LIT)
	k.text("10 kV",Vector3(.311,1.131,.028),.094,SALT)
	k.face(Y*.54+Z*.019,X*.846,Y*.113,AMBER,F.CAUTION)
	for s:float in [-1.,1.]:
		k.box(Vector3(.272*s,.315,-.159),Vector3(.169,.17,.187),INK)
		k.cylinder(Vector3(.272*s,.156,-.142),.061,.312,ORANGE if s>0 else GRAPHITE,8)
		if k.tier:
			for y:float in [.404,1.988]:
				_washer(k,Vector3(.474*s,y,.013),.023,SALT)

func _motor_control(k:Kit,number:String)->void:
	k.box(Y*1.15-Z*.17,Vector3(1.28,1.938,.296),BLUE,F.ENAMEL,.047)
	k.box(Y*1.24-Z*.028,Vector3(1.111,1.541,.055),SALT,F.ENAMEL)
	k.box(Y*1.643+Z*.016,Vector3(.936,.562,.045),INK,F.ENAMEL)
	k.text("24 V",Vector3(-.215,1.791,.042),.088,SALT)
	_washer(k,Vector3(.318,1.763,.05),.063,LENS,F.LIT)
	for i in 9:
		k.face(Vector3(-.342+i*.085,1.539,.043),X*.053,Y*.099,"93c4ac" if i<6 else STEEL)
	k.box(Y*1.01+Z*.032,Vector3(.962,.48,.095),GRAPHITE,F.ENAMEL)
	for s:float in [-1.,1.]:
		var p:=Y*1.026+X*s*.258+Z*.091
		_washer(k,p,.186,INK)
		k.tube(p+Z*.022,p+Z*.1,.108,AMBER if s>0 else "527b79",12,F.ENAMEL)
	k.face(Y*.627+Z*.006,X*.952,Y*.168,BLUE)
	k.text(number,Y*.627+Z*.012,.139,SALT)
	for x:float in [-.37,.37]:
		k.box(Vector3(x,.093,-.16),Vector3(.165,.186,.195),INK,F.RUBBER)
		if k.tier:
			for y:float in [.514,1.96]:
				_washer(k,Vector3(x*1.34,y,.0),.022,STEEL)

func _booth(k:Kit,w:float,h:float,d:float,antenna:bool)->void:
	var front:=d*.5
	var panel:=1.65 if antenna else 1.4
	k.box(Vector3(0.,h*.5,-.219),Vector3(w-.062,h-.022,d-.438),"909389" if antenna else "788583",F.CAST)
	k.box(Y*.175-Z*.21,Vector3(w,.35,d-.42),GRAPHITE)
	k.box(Y*(h-.163),Vector3(w,.326,d),INK)
	k.box(Y*(h-.05),Vector3(w+.02,.105,d+.018),ORANGE if antenna else AMBER)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*(w*.5-.217),h*.5,front-.361),Vector3(.434,h,.722),GRAPHITE)
		k.box(Vector3(s*(w*.5-.218),1.627,front-.12),Vector3(.411,.4,.246),AMBER,F.CAUTION)
		k.push(Vector3(s*(w*.5-.029),0.,-.22),s*PI*.5)
		k.face(Y*1.6,X*(d-.98),Y*1.973,BLUE,F.GRILLE)
		if antenna:
			k.box(Y*3.965,Vector3(d-.85,1.533,.087),GRAPHITE)
			for j in 4:
				k.face(Vector3((j-1.5)*1.784,3.973,.047),X*1.711,Y*1.318,"284a55",F.GLASS)
		k.pop()
	# The cabinets sit in a service recess inside the front collision plane.
	k.push(Z*front)
	k.box(Y*1.335-Z*.39,Vector3(w-1.,2.618,.114),GRAPHITE,F.RIB)
	k.box(Y*2.404-Z*.228,Vector3(w-.88,.225,.44),INK)
	k.box(Y*2.331-Z*.026,Vector3(2.927,.068,.07),"f4d6a6",F.LIT)
	k.halo(Y*2.328+Z*.063,"ffcd8a",.61)
	k.box(Y*2.863-Z*.284,Vector3(w-.866,.525,.324),BLUE)
	k.text("远程控制" if antenna else "应急电源",Vector3(0,2.863,-.117),.351,SALT)
	k.box(Y*1.293-Z*.19,Vector3(.887,1.921,.224),INK,F.GRILLE)
	k.text("危险" if antenna else "下   行",Vector3(0,1.847,-.071),.198,AMBER)
	for s:float in [-1.,1.]:
		k.push(X*s*panel-Z*.101)
		if antenna:_isolation(k,"01" if s>0. else "02")
		else:_motor_control(k,"B1" if s<0. else "B2")
		k.pop()
		var p:=Vector3(s*(panel+.93),0,-.173)
		k.cylinder(p+Y*1.18,.081,2.36,ORANGE if antenna else AMBER,8)
		for y:float in [.23,.38,1.885,2.029]:
			k.cylinder(p+Y*y,.095,.08,INK,8)
		_line(k,p+Y*1.215,p-X*s*.45+Y*1.583,.344,.066,INK)
		_line(k,X*s*(panel-.34)+Y*.417-Z*.16,X*s*.347+Y*1.324-Z*.157,.624,.053,ORANGE)
	if antenna:
		k.box(Y*4.231-Z*.27,Vector3(w-.656,1.956,.307),BLUE,F.ENAMEL)
		k.text("R2",Vector3(-2.183,4.187,-.109),1.29,SALT)
		for i in 3:
			k.face(Vector3(.191+i*1.163,4.231,-.111),X*1.031,Y*1.427,INK,F.GRILLE)
		for s:float in [-1.,1.]:
			k.box(Vector3(s*2.9,3.25,-.035),Vector3(.327,.109,.069),"ff603b",F.LIT)
	k.pop()

func _glazed(k:Kit,w:float,h:float,d:float,num:String)->void:
	k.box(Y*(h*.5),Vector3(w-.093,h-.032,d-.093),"a6aa9e",F.CAST)
	k.box(Y*.453,Vector3(w,.906,d),BLUE,F.ENAMEL)
	k.box(Y*(h-.209),Vector3(w,.418,d),INK,F.RIB)
	k.box(Y*(h-.102),Vector3(w+.1,.121,d+.107),ORANGE)
	k.box(Y*(h-.575),Vector3(w-.044,.355,d-.042),SALT)
	for i in 4:
		var width:=w if i%2==0 else d
		k.push(Vector3.ZERO,PI*.5*i)
		k.push(Z*(d if i%2==0 else w)*.5)
		k.face(Y*2.167-Z*.037,X*(width-.31),Y*1.373,INK)
		for j in 3:
			k.face(Vector3((j-1)*(width-.36)/3.,2.167,-.023),X*((width-.363)/3.-.084),Y*1.219,"3c6465",F.GLASS)
		k.box(Y*1.463-Z*.042,Vector3(width-.291,.08,.095),GRAPHITE)
		k.text(num,Vector3(width*.26,.429,.005),.417,SALT)
		k.pop()
		k.pop()

func _stripe(k:Kit,x:float,z:float,w:float,d:float,tint:String,finish:int=F.PAINT,y:float=.019)->void:
	k.face(Vector3(x,y,z),X*w,-Z*d,tint,finish)

func _lift_side(k:Kit,wide:bool)->void:
	# Local +Z here points into the cage. A guide rail, a slack return
	# and the taut lift ropes occupy separate slots in the concrete wall.
	k.box(Y*2.866-Z*.112,Vector3(9.36,5.716,.241),INK,F.RIB)
	k.box(Y*.523-Z*.022,Vector3(9.362,.905,.107),BLUE)
	for x:float in [-4.29,-1.39,1.39,4.29]:
		k.box(Vector3(x,2.806,.03),Vector3(.36,5.607,.199),STEEL,F.ENAMEL)
		k.box(Vector3(x,2.806,.143),Vector3(.173,5.607,.061),GRAPHITE)
		for s:float in [-1.,1.]:
			k.cylinder(Vector3(x+s*.354,2.82,.057),.049,5.64,"a3a498",6,F.INOX)
		k.box(Vector3(x,.594,.187),Vector3(.366,.564,.107),ORANGE)
		k.box(Vector3(x,4.86,.181),Vector3(.329,.439,.142),ORANGE)
	for j in 3:
		k.push(X*((j-1)*2.819))
		for y:float in [1.55,3.78]:
			k.beam(Vector3(-.903,y-.976,.039),Vector3(.903,y+.976,.039),.154,.131,STEEL)
			k.beam(Vector3(.903,y-.976,.057),Vector3(-.903,y+.976,.057),.161,.121,STEEL)
		k.box(Vector3(0.,1.048,.179),Vector3(2.799,.107,.119),AMBER)
		k.box(Vector3(0.,3.615,.106),Vector3(1.419,.084,.13),"d8f4f9",F.LIT)
		if j==1:k.halo(Vector3(0.,3.61,.191),"a2dbf5",.772)
		k.pop()
	k.text("80 t" if wide else "注意升降",Vector3(0.,.596,.047),.493,SALT)

func _elevator(k:Kit)->void:
	k.push(Vector3(1.5,0.,-119.25))
	k.box(Vector3(0.,5.693,0.),Vector3(8.,.471,9.5),INK,F.RIB)
	k.box(Vector3(0.,2.831,-5.011),Vector3(8.26,5.662,.53),GRAPHITE,F.ROLLER)
	for s:float in [-1.,1.]:
		k.push(X*4.*s,-s*PI*.5)
		_lift_side(k,s<0.)
		k.pop()
		k.box(Vector3(2.327*s,2.64,-4.708),Vector3(2.81,5.284,.104),BLUE,F.RIB)
		k.box(Vector3(2.323*s,.653,-4.619),Vector3(2.772,1.306,.126),INK,F.ENAMEL)
		k.text("B2",Vector3(2.241*s,2.264,-4.64),1.014,"d2decf")
		k.box(Vector3(3.485*s,2.824,-4.581),Vector3(.105,4.505,.114),"cef0f2",F.LIT)
		k.halo(Vector3(3.477*s,2.8,-4.501),"bbe4ec",.607)
		k.box(Vector3(.889*s,2.653,-4.668),Vector3(.159,5.29,.202),AMBER,F.CAUTION)
	k.push(-Z*4.682)
	_motor_control(k,"下   行")
	k.pop()
	k.box(Vector3(0.,3.478,-4.592),Vector3(3.223,.969,.217),INK,F.ENAMEL)
	k.text("下   行",Vector3(0.,3.494,-4.479),.747,SALT)
	for j in 5:
		k.box(Vector3(0.,5.257,-3.693+1.897*j),Vector3(7.642,.441,.488),STEEL)
		for s:float in [-1.,1.]:
			k.box(Vector3(2.548*s,5.001,-3.693+1.897*j),Vector3(1.41,.086,.198),"eaf5eb",F.LIT)
	for j in 4:
		for i in 4:
			_stripe(k,(i-1.5)*1.965,(j-1.5)*2.334,1.951,2.319,"354650",F.STEEL,.022)
	for s:float in [-1.,1.]:
		_stripe(k,s*3.417,0.,.255,9.381,AMBER,F.CAUTION,.031)
		_stripe(k,s*2.657,.019,.093,7.514,SALT,F.PAINT,.031)
		for j in 2:
			k.push(Vector3(s*.681,0.,.284+1.432*j),s*-.635)
			_stripe(k,0.,0.,1.726,.32,AMBER,F.PAINT,.033)
			k.pop()
	_stripe(k,0.,4.495,7.255,.322,AMBER,F.CAUTION,.031)
	k.pop()

func _vault(k:Kit)->void:
	_elevator(k)
	k.push(Vector3(1.5,.0,-114.5))
	for s:float in [-1.,1.]:
		var w:=13.5 if s<0 else 10.5
		k.push(X*s*(4.+w*.5))
		k.box(Vector3(0.,4.295,-4.81),Vector3(w,8.59,9.38),"898982",F.CAST)
		k.box(Vector3(0.,.46,-.087),Vector3(w,.92,.218),GRAPHITE,F.CAST)
		k.box(Vector3(0.,3.24,-.117),Vector3(w-.649,4.251,.172),INK,F.GRILLE)
		k.box(Vector3(-s*w*.186,3.233,-.035),Vector3(w*.541,4.189,.103),BLUE,F.CAST)
		k.text("B2" if s<0 else "P4",Vector3(-s*w*.193,3.256,.021),2.662,"c5c9be")
		for j in 3:
			var p:=Vector3(s*(w*.138+j*.92),.0,-.126)
			k.box(p+Y*3.232,Vector3(.376,4.325,.304),STEEL)
			k.box(p+Y*5.428,Vector3(.443,.26,.399),AMBER)
		k.box(Vector3(0.,6.53,-.281),Vector3(w,1.66,.682),GRAPHITE,F.GLASS)
		var n:=roundi(w/1.81)
		for j in n+1:
			k.box(Vector3(-w*.5+j*w/n,6.524,.034),Vector3(.138,1.723,.221),STEEL)
		k.box(Vector3(0.,7.461,-.234),Vector3(w,.261,.955),ORANGE)
		k.box(Vector3(0.,8.01,-.192),Vector3(w,.926,1.241),GRAPHITE,F.RIB)
		k.box(Vector3(0.,8.544,-4.682),Vector3(w,.213,9.629),SALT,F.CAST)
		k.push(Vector3(0.,8.635,-.467))
		_rail(k,w)
		k.pop()
		k.pop()
		k.box(Vector3(4.498*s,2.83,-.191),Vector3(.915,5.66,.607),INK)
		k.box(Vector3(4.439*s,2.71,.12),Vector3(.496,5.372,.103),AMBER,F.CAUTION)
		k.box(Vector3(s*3.87,2.4,-.027),Vector3(.216,4.309,.114),GRAPHITE)
		k.box(Vector3(s*4.483,5.276,.217),Vector3(.452,.186,.077),"f7b055",F.LIT)
		k.halo(Vector3(s*4.476,5.263,.261),"ffae55",.841)
	k.box(Vector3(0.,7.103,-4.572),Vector3(9.587,3.051,9.689),GRAPHITE,F.CAST)
	k.box(Vector3(0.,6.796,.357),Vector3(9.861,1.995,.659),BLUE,F.ENAMEL)
	k.text("地下入口",Vector3(0.,6.778,.698),1.142,SALT)
	k.box(Vector3(0.,5.791,.348),Vector3(9.922,.237,.705),AMBER,F.CAUTION)
	k.box(Vector3(0.,8.113,.422),Vector3(9.913,.493,.836),INK,F.GRILLE)
	k.box(Vector3(0.,8.556,-4.339),Vector3(10.131,.247,10.663),SALT)
	for s:float in [-1.,1.]:
		for j in 2:
			k.beam(Vector3(s*3.246-.501,6.783+j*.53,.709),Vector3(s*3.246,6.434+j*.53,.709),.071,.178,AMBER)
			k.beam(Vector3(s*3.246+.501,6.783+j*.53,.709),Vector3(s*3.246,6.434+j*.53,.709),.071,.178,AMBER)
	k.layer=k.background
	# Overslung cable sheaves and paired lift drums crest the bunker.
	for s:float in [-1.,1.]:
		k.push(Vector3(s*2.682,8.71,-3.09))
		for i in [-1.,1.]:
			k.beam(X*i*1.64,Y*2.257,.418,.375,GRAPHITE)
			k.tube(X*i*.13+Y*2.21,X*i*.216+Y*2.21,1.475,ORANGE,16)
			k.tube(X*i*.216+Y*2.21,X*i*.312+Y*2.21,1.208,STEEL,16)
			k.tube(X*i*.315+Y*2.21,X*i*.52+Y*2.21,.413,GRAPHITE,8)
			k.cylinder(Z*1.462*i+Y*1.056,.097,2.249,INK,6)
		k.pop()
	k.box(Vector3(-9.112,10.583,-6.181),Vector3(9.182,3.866,5.743),GRAPHITE,F.RIB)
	k.box(Vector3(-9.112,11.118,-6.072),Vector3(9.425,1.768,5.991),BLUE,F.GLASS)
	k.box(Vector3(-9.112,12.361,-6.194),Vector3(9.944,.54,6.755),SALT,F.CAST)
	k.text("监控中心",Vector3(-9.151,9.473,-3.291),.653,SALT)
	_mast(k,Vector3(-10.946,12.567,-6.208),14.3)
	_mast(k,Vector3(9.711,8.59,-7.02),9.44)
	_line(k,Vector3(-10.946,21.667,-6.208),Vector3(9.711,14.66,-7.02),3.266,.072,INK)
	k.pop()
	k.layer=k.structure

func _road(k:Kit)->void:
	# Narrow runway-style distance ticks lead up to the first cable pit.
	# The flanking lanes have their own paint and kerb lamps.
	for s:float in [-1.,1.]:
		_stripe(k,3.684*s,-52.,.122,125.4,"e2d8b9")
		_stripe(k,15.236*s,-51.08,.154,126.,AMBER)
		_stripe(k,14.99*s,-51.08,.051,126.,AMBER)
		for j in 11:
			_stripe(k,3.398*s,8.412-j*12.,.407,.185,"e2d8b9")
			_stripe(k,14.491*s,8.492-j*12.,.744,.139,"d9ceb0")
		for j in 20:
			_stripe(k,.165*s,8.31-j*6.11,.082,3.32,"dba452")
		for j in 9:
			k.push(Vector3(5.157*s,-.0,8.4-j*.71),.847*s)
			_stripe(k,0.,0.,1.804,.281,"ddcfae")
			k.pop()
	for j in 2:
		_stripe(k,0.,1.51+j*.382,7.142,.177,"e1d6b5")
	for i in 15:
		_stripe(k,-6.76+i*.959,-114.068,.456,.624,"e1d4b7")
	for bay in [Vector3(-9.,.0,-40.67),Vector3(9.,.0,-84.17)]:
		k.push(bay)
		for s:float in [-1.,1.]:
			_stripe(k,2.734*s,1.008,.128,1.995,AMBER)
			_stripe(k,2.139*s,1.95,1.181,.131,AMBER)
			var x:=1.657 if bay.x<0. else 1.391
			_stripe(k,x*s,.219,.951,.26,AMBER,F.CAUTION)
		_stripe(k,0.,.072,5.392,.131,AMBER)
		k.pop()
	if k.tier:
		for s:float in [-1.,1.]:
			for j in 13:
				var x:=s*13.619
				var z:=9.423-j*10.21
				_stripe(k,x,z,.471,1.36,GRAPHITE)
				for i in 9:
					_stripe(k,x,z-.539+i*.135,.388,.067,"152a2c",F.STEEL,.026)
		# Curved tire scuffs where the lift service tractors turn.
		for i in 5:
			k.push(Vector3(-7.635,0.,-102.176))
			for side:float in [-1.,1.]:
				var r:=6.7+i*.171+side*.729
				var a:=X*r+Y*(.008+i*.002)
				for j in 12:
					var b:=X.rotated(Y,(j+1)*.081)*r+Y*(.008+i*.002)
					_quad(k,a*.985,a,b,b*.985,"525652",F.PAINT)
					a=b
			k.pop()

func _lock(k:Kit)->void:
	k.push(Vector3(0.,0.,12.075),PI)
	k.box(Vector3(0.,2.13,-1.91),Vector3(12.112,4.26,3.75),"a2aa9e",F.CAST)
	k.box(Vector3(0.,3.85,-1.51),Vector3(13.072,.563,4.192),BLUE,F.ENAMEL)
	k.box(Vector3(0.,2.009,-.019),Vector3(6.219,3.493,.092),INK)
	k.box(Vector3(0.,1.781,.021),Vector3(5.398,3.551,.11),STEEL,F.ROLLER)
	k.box(Vector3(0.,1.731,.086),Vector3(5.396,.331,.043),AMBER,F.CAUTION)
	k.box(Vector3(0.,3.178,.108),Vector3(3.276,.811,.051),BLUE)
	k.text("气密检验",Vector3(0.,3.19,.139),.563,SALT)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*3.014,1.791,.081),Vector3(.355,3.576,.31),GRAPHITE)
		k.box(Vector3(s*3.019,2.755,.257),Vector3(.223,.853,.071),"b1e4dc",F.LIT)
		k.halo(Vector3(s*3.019,2.755,.301),"bbf4db",.711)
		k.face(Vector3(4.613*s,2.13,-.019),X*2.248,Y*1.163,INK,F.GLASS)
		k.text("检疫通道",Vector3(4.651*s,1.111,-.011),.382,BLUE)
		k.push(Vector3(s*11.032,0.,-.223))
		_rail(k,10.041)
		k.pop()
	k.layer=k.background
	# The glazed service passage falls away toward the greenhouse landing.
	k.box(Vector3(0.,-.343,-15.72),Vector3(11.8,.622,25.98),GRAPHITE,F.CAST)
	k.box(Vector3(.0,-13.411,-15.849),Vector3(8.917,26.051,24.793),INK,F.CAST)
	for side:float in [-1.,1.]:
		k.box(Vector3(5.373*side,1.541,-15.852),Vector3(.241,3.122,24.694),"346d68",F.GLASS)
		k.orient(Vector3(2.711*side,4.196,-15.851),Basis(Z,-side*.402))
		k.box(Vector3.ZERO,Vector3(5.918,.111,24.681),"5c9992",F.GLASS)
		k.pop()
		for i in 8:
			var z:=-3.667-i*3.41
			k.box(Vector3(5.373*side,1.54,z),Vector3(.312,3.118,.139),SALT)
			k.beam(Vector3(5.486*side,3.059,z),Vector3(0.,5.43,z),.142,.17,SALT)
	k.layer=k.structure
	k.pop()
	# A weighing gantry over the service lock leaves all three approaches
	# open at ground level. A striped fascia marks its clearance.
	k.push(Vector3(0.,1.443,1.2))
	k.box(Y*4.391,Vector3(17.89,.946,3.218),INK,F.RIB)
	k.box(Y*4.226,Vector3(18.121,.369,3.345),STEEL,F.ENAMEL)
	k.box(Y*4.138,Vector3(18.11,.144,3.387),AMBER,F.CAUTION)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*6.352,3.719,0.),Vector3(2.314,2.611,2.767),BLUE,F.GRILLE)
		k.box(Vector3(s*3.258,3.881,.571),Vector3(1.673,.141,.534),GRAPHITE)
		k.box(Vector3(s*3.258,3.799,.571),Vector3(1.556,.045,.408),"e1ebda",F.LIT)
		k.halo(Vector3(s*3.258,3.776,.571),"c7def3",.427)
		k.beam(Vector3(s*4.94,2.421,1.359),Vector3(s*3.89,3.941,1.359),.34,.218,GRAPHITE)
		k.box(Vector3(s*5.,.2,1.758),Vector3(.223,3.254,.091),GRAPHITE)
		k.box(Vector3(s*5.001,.003,1.813),Vector3(.211,.491,.042),AMBER,F.CAUTION)
	k.text("东岸研究所",Vector3(.0,4.55,1.622),.448,SALT)
	k.pop()

# The headland is built as fractured basalt columns with an off-centre
# cap. Neighbouring columns overlap to break up the long skyline.
func _rock(k:Kit,p:Vector3,r:Vector3,near:bool)->void:
	var n:=7 if not near or k.tier==0 else 10
	var low:=[]
	var lip:=[]
	var shoulder:=[]
	var phase:=k.rng.randf_range(-.6,.6)
	var apex:=p+Vector3(-.051,.97,.071)*r
	for i in n:
		var a:=phase+i*TAU/n
		var axis:=Vector3(cos(a),0.,-sin(a))
		low.append(p+(axis*k.rng.randf_range(.82,1.16)-Y*.05)*r)
		shoulder.append(p+(axis*k.rng.randf_range(.53,.86)+Y*k.rng.randf_range(.42,.69))*r)
		lip.append(p+(axis*k.rng.randf_range(.24,.53)+Y*k.rng.randf_range(.72,1.0))*r)
	var colors:=["393f43","555653","535350","615e56","73695e","485054"] if near else ["526269","48575e","56646c","5b6669"]
	for i in n:
		var j:=(i+1)%n
		var color:String=colors[k.rng.randi_range(0,colors.size()-1)]
		_quad(k,low[i],low[j],shoulder[j],shoulder[i],color)
		k.tri(shoulder[i],shoulder[j],lip[j],color)
		k.tri(shoulder[i],lip[j],lip[i],colors[k.rng.randi_range(0,colors.size()-1)])
		k.tri(lip[i],lip[j],apex,"747044" if near else color)
		if near and k.tier and i%2:
			_pine(k,lip[i]-Y*1.42,k.rng.randf_range(2.94,6.18))

func _pine(k:Kit,p:Vector3,h:float)->void:
	var crown:=p+Y*h+X*.081*h
	k.tube(p,crown,.076*h,"2d3c37",6,F.LEAF,false,.033*h)
	for j in 3:
		var low:=p.lerp(crown,.26+.195*j)
		k.tube(low,p.lerp(crown,.694+.16*j),(.212-.039*j)*h,"29433d" if j!=1 else "314b41",6,F.LEAF,false,.032)

func _cape(k:Kit)->void:
	k.layer=k.background
	k.face(Vector3(0.,-22.,-52.),X*612.,-Z*680.,"255363",F.SEA)
	k.box(Vector3(0.,-6.318,-56.),Vector3(33.04,12.502,136.88),STEEL,F.CAST)
	k.box(Vector3(0.,-18.,-56.),Vector3(29.,22.,131.),INK,F.CAST)
	k.box(Vector3(1.5,-8.765,-138.),Vector3(34.,17.5,31.),GRAPHITE,F.CAST)
	k.box(Vector3(1.5,-17.25,-139.),Vector3(27.,16.,22.),INK,F.CAST)
	for i in 31:
		var ang:=TAU*i/31
		var p:=Vector3(0,-24,-55)+Vector3(.91*cos(ang),.0,-1.29*sin(ang))*k.rng.randf_range(113.,172.)
		var h:=k.rng.randf_range(25.,58.)*(1. if p.x<0 else .681)
		_rock(k,p,Vector3(k.rng.randf_range(21.,48.),h,k.rng.randf_range(16.,42.)),false)
	for i in 19:
		var p:=Vector3(k.rng.randf_range(-55.,-33.),-23.,15.-i*9.)
		var h:=k.rng.randf_range(26.,49.)
		if p.z< -46. and p.z> -87.:h*=.5
		_rock(k,p,Vector3(k.rng.randf_range(13.,25.),h,k.rng.randf_range(12.,21.)),true)
	for i in 7:
		_rock(k,Vector3(-39.+i*11.,-24.,-146.-k.rng.randf_range(0.,14.)),Vector3(21.,k.rng.randf_range(23.,37.),22.),true)
	for i in 8:
		_rock(k,Vector3(k.rng.randf_range(42.,94.),-24.,28.-i*23.),Vector3(12.,k.rng.randf_range(13.,31.),17.),false)
	if k.tier:
		for i in 191:
			var p:=Vector3(k.rng.randf_range(23.,154.),-21.91,k.rng.randf_range(-213.,90.))
			k.face(p,X*k.rng.randf_range(2.,9.)+Z*.75,-Z*k.rng.randf_range(.131,.37),"a6c7c3",F.LEAF)
		for i in 29:
			_rock(k,Vector3(k.rng.randf_range(-26.,-22.),-18.,11.-i*5.),Vector3(8.5,k.rng.randf_range(12.,21.),7.),true)
	k.layer=k.structure

func _perimeter(k:Kit)->void:
	for s:float in [-1.,1.]:
		k.push(Vector3(16.236*s,0.,-51.24),s*PI*.5)
		_rail(k,126.5)
		for i in 9:
			var x:=-60.+i*15.
			k.box(Vector3(x,.632,0.),Vector3(.477,1.263,.412),GRAPHITE)
			k.box(Vector3(x,1.257,0.),Vector3(.489,.29,.423),ORANGE if i%2 else AMBER)
			k.box(Vector3(x,1.444,0.),Vector3(.391,.087,.309),"ffe0a9",F.LIT)
			if k.tier:k.halo(Vector3(x,1.444,.0),"efb567",.268)
		if k.tier:
			for i in 43:
				k.box(Vector3(-63.+i*3.,.603,0.),Vector3(.028,.993,.296),GRAPHITE)
		k.pop()
	k.cylinder(Vector3(SOCK.x,3.91,SOCK.z),.081,7.82,SALT,8)
	for j in 4:
		k.cylinder(Vector3(SOCK.x,1.267+j*1.6,SOCK.z),.088,.782,ORANGE,8)
	k.layer=k.background
	_mast(k,Vector3(-18.34,-1.,-54.61),18.34)
	_mast(k,Vector3(18.65,-1.,-79.12),15.34)
	k.box(Vector3(-17.59,-1.28,-54.61),Vector3(4.3,2.557,3.9),GRAPHITE,F.CAST)
	k.box(Vector3(17.89,-2.05,-79.12),Vector3(5.3,4.048,4.6),GRAPHITE,F.CAST)
	_mast(k,Vector3(-18.27,-4.1,-91.62),12.1)
	k.box(Vector3(-17.43,-2.28,-91.62),Vector3(3.42,4.47,3.3),GRAPHITE,F.CAST)
	_line(k,Vector3(-18.34,10.58,-54.61),Vector3(-18.27,7.6,-91.62),4.05,.057,INK)
	k.layer=k.structure

# Station tender, tied down on an outrigger pad. The cockpit and chin use
# their own bulkhead profiles instead of scaling the troop cabin panels.
func _helicopter(k:Kit,airborne:bool=false)->void:
	var hull:="357793" if airborne else "425953"
	var trim:="d1dfdc" if airborne else "738175"
	var stripe_color:="65edda" if airborne else ORANGE
	var glass:="143348" if airborne else "274956"
	var frames:=[]
	for section in [[-3.91,2.388,.541,.538],[-2.54,2.,1.19,1.11],[.947,2.,1.22,1.13],[2.435,1.921,1.038,.96],[3.707,1.592,.76,.475],[4.031,1.52,.476,.227]]:
		var cross:=[]
		for v in [Vector2(-.628,1.),Vector2(.628,1.),Vector2(1.,.614),Vector2(1.,-.584),Vector2(.581,-1.),Vector2(-.581,-1.),Vector2(-1.,-.584),Vector2(-1.,.614)]:
			cross.append(Vector3(section[2]*v.x,section[1]+section[3]*v.y,section[0]))
		frames.append(cross)
	for j in frames.size()-1:
		var a:Array=frames[j]
		var b:Array=frames[j+1]
		for i in 8:
			var q:=(i+1)%8
			var clear:bool=j==3 and i in [0,1,2,6,7]
			var color:=glass if clear else (INK if i in [3,4,5] else hull)
			_quad(k,a[i],b[i],b[q],a[q],color,F.GLASS if clear else F.ENAMEL)
			if clear:
				k.beam(a[i],b[i],.078,.076,INK)
				k.beam(a[i],a[q],.084,.08,INK)
				k.beam(b[i],b[q],.089,.081,INK)
	k.beam(Vector3(0.,2.921,2.435),Vector3(.0,2.124,3.707),.091,.084,INK)
	k.box(Vector3(0.,1.514,4.004),Vector3(.938,.412,.132),INK,F.ENAMEL,.066)
	k.cylinder(Vector3(.0,1.128,3.38),.286,.387,STEEL,10)
	k.tube(Vector3(.0,1.12,3.491),Vector3(.0,1.12,3.671),.137,INK,8,F.GLASS)
	k.box(Vector3(.0,2.208,-3.914),Vector3(1.01,.492,.104),hull)
	for s:float in [-1.,1.]:
		k.push(X*s*1.218,s*PI*.5)
		k.box(Vector3(.378,1.966,.018),Vector3(2.816,1.619,.086),hull,F.ENAMEL,.038)
		k.box(Vector3(.377,2.66,.069),Vector3(3.083,.125,.124),INK)
		for j in 2:
			k.box(Vector3(.28+j*1.331-.565,2.249,.069),Vector3(1.116,.706,.059),INK,F.ENAMEL,.071)
			k.face(Vector3(.28+j*1.331-.565,2.249,.101),X*.928,Y*.567,glass,F.GLASS)
		k.box(Vector3(.345,1.554,.068),Vector3(2.773,.26,.036),stripe_color,F.LIT if airborne else F.STEEL)
		if not airborne:k.text("06",Vector3(.057,1.56,.101),.25,SALT)
		k.pop()
		var a:=Vector3(s*1.23,2.671,1.043)
		var b:=Vector3(s*1.064,2.515,2.302)
		var c:=Vector3(s*1.066,1.905,2.293)
		var d:=Vector3(s*1.237,1.766,1.041)
		if s>0.:_quad(k,a,b,c,d,glass,F.GLASS)
		else:_quad(k,d,c,b,a,glass,F.GLASS)
		k.beam(a,b,.074,.09,INK)
		k.beam(a,d,.055,.06,INK)
		k.beam(c,d,.067,.084,INK)
		k.box(Vector3(.631*s,3.118,-.919),Vector3(1.071,.887,3.349),trim,F.ENAMEL,.171)
		k.tube(Vector3(.621*s,3.11,.68),Vector3(.621*s,3.11,.882),.363,INK,10,F.GRILLE)
		k.tube(Vector3(.626*s,3.174,-2.429),Vector3(.677*s,3.232,-2.981),.365,GRAPHITE,10)
		k.tube(Vector3(.677*s,3.232,-2.982),Vector3(.697*s,3.232,-3.005),.268,INK,10)
		for z:float in [-1.89,2.12]:
			var axle:=Vector3(s*1.109,.928,z) if airborne else Vector3(s*1.479,.318,z)
			k.beam(Vector3(s*.842,1.378,z),axle,.114,.118,STEEL)
			k.beam(Vector3(s*.76,1.041,z-.417),axle,.069,.076,INK)
			k.tube(axle-X*s*.119,axle+X*s*.119,.321,INK,10,F.RUBBER)
			k.tube(axle+X*s*.116,axle+X*s*.126,.176,STEEL,8)
			if k.tier and not airborne:
				k.box(Vector3(axle.x,.101,z+.299),Vector3(.342,.202,.104),AMBER)
				k.beam(Vector3(s*1.11,1.341,z),Vector3(s*2.723,.034,z-.36),.044,.044,ORANGE)
		if airborne:
			k.box(Vector3(s*.979,1.16,-.172),Vector3(.248,.311,2.377),hull,F.ENAMEL,.064)
			continue
		k.beam(Vector3(s*1.455,.903,-1.421),Vector3(s*1.455,.903,.88),.084,.082,STEEL)
		k.beam(Vector3(s*1.455,.903,-1.421),Vector3(s*1.078,1.193,-1.421),.086,.082,STEEL)
		k.beam(Vector3(s*1.455,.903,.88),Vector3(s*1.078,1.193,.88),.086,.082,STEEL)
	k.tube(Vector3(0.,2.443,-3.628),Vector3(0.,3.474,-9.292),.573,hull,8,F.ENAMEL,true,.194)
	k.tube(Vector3(0.,3.139,-7.425),Vector3(0.,3.243,-7.978),.345,stripe_color,8,F.ENAMEL,true,.302)
	k.beam(Vector3(.0,3.303,-8.933),Vector3(.0,4.978,-9.691),.195,.897,hull)
	k.beam(Vector3(.0,4.867,-9.637),Vector3(.0,5.08,-9.738),.207,.921,stripe_color)
	k.box(Vector3(.0,3.28,-8.514),Vector3(2.911,.112,.753),trim)
	var tail:=Vector3(-.345,4.208,-9.274)
	k.tube(tail-X*.098,tail+X*.458,.172,STEEL,8)
	k.cylinder(Y*3.453,.518,.595,GRAPHITE,12)
	k.cylinder(Y*3.994,.129,.693,STEEL,8)
	k.cylinder(Y*4.284,.412,.202,INK,10)
	if airborne:return
	for i in 4:
		var arm:=Y.rotated(X,PI*.5*i+.39)
		k.beam(tail,tail+arm*1.031,.092,.155,INK)
		k.beam(tail+arm*1.026,tail+arm*1.189,.135,.155,SALT)
	for i in 5:
		k.push(Y*4.32,TAU*i/5+.03)
		k.beam(Vector3.ZERO,Z*1.133,.147,.141,STEEL)
		k.beam(Z*1.114,Z*7.312-Y*.283,.398,.067,INK)
		k.beam(Z*7.31-Y*.283,Z*7.611-Y*.307,.398,.067,AMBER)
		k.pop()

func _pad(k:Kit)->void:
	k.push(Vector3(26.59,1.38,-34.58))
	k.box(-Y*.554,Vector3(20.764,1.108,23.896),GRAPHITE,F.CAST)
	k.box(-Y*.173,Vector3(20.772,.133,23.901),AMBER)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*8.775,-14.,0.),Vector3(1.568,26.24,21.165),INK,F.CAST)
		k.beam(Vector3(-8.022,-11.601,s*7.152),Vector3(9.081,-1.014,s*7.152),1.03,.886,STEEL)
		k.beam(Vector3(8.022,-11.601,s*7.152),Vector3(-9.081,-1.014,s*7.152),1.03,.886,STEEL)
		_stripe(k,s*1.392,0.,.647,5.532,SALT)
		_stripe(k,s*9.962,.0,.211,23.44,SALT)
		_stripe(k,.0,s*11.432,19.735,.332,SALT)
		for i in 7:
			k.box(Vector3(10.179*s,.115,-10.44+i*3.48),Vector3(.211,.23,.211),"f2793f",F.LIT)
	_stripe(k,.0,.0,2.294,.641,SALT)
	k.orient(Y*.012,Basis(X,-PI*.5))
	k.ring(Vector3.ZERO,6.608,6.957,AMBER,40,F.PAINT)
	k.pop()
	k.push(Vector3(-.19,0.,.158),-1.62)
	_helicopter(k)
	k.pop()
	k.pop()

func _gallery(k:Kit)->void:
	# The inspection catwalk is anchored to the support ring
	# outside the radome skin.
	k.push(Vector3(25.74,0.,-61.3))
	k.cylinder(Y*5.116,10.824,.245,GRAPHITE,32,F.RIB)
	k.cylinder(Y*5.242,10.955,.127,SALT,32)
	for i in 24:
		var u:=Z.rotated(Y,i*TAU/24)
		var v:=u.rotated(Y,TAU/24)
		var a:=u*10.829+Y*5.242
		var b:=v*10.829+Y*5.242
		k.beam(a,a+Y*1.126,.084,.071,STEEL)
		k.beam(a+Y*1.126,b+Y*1.126,.092,.089,AMBER)
		k.beam(u*9.08+Y*3.326,a-Y*.236,.173,.173,STEEL)
		if k.tier:
			k.beam(a+Y*.548,b+Y*.548,.053,.052,GRAPHITE)
			k.beam(u*9.146+Y*3.4,u*9.146+Y*.33,.35,.35,GRAPHITE)
		if i%4==0:
			k.box(a+Y*1.247,Vector3(.194,.257,.198),"fd4d25",F.LIT)
			k.halo(a+Y*1.258,"ff5a2b",.32)
	k.push(Vector3.ZERO,-.259*PI)
	k.box(Vector3(.0,3.049,9.126),Vector3(4.865,2.909,.317),BLUE)
	k.text("R",Vector3(-.67,3.072,9.293),1.996,SALT)
	k.text("03",Vector3(.928,2.892,9.293),1.084,AMBER)
	k.pop()
	k.pop()

func _cabinet_trim(k:Kit,w:float,h:float,d:float)->void:
	# Lifting eyes and the service hatch live inside the generator's
	# solid footprint, leaving its square corners useful for blind cover.
	for s:float in [-1.,1.]:
		var x:=s*(w*.5-.104)
		k.box(Vector3(x,h*.5,.0),Vector3(.204,h-.13,d-.021),INK)
		k.box(Vector3(.0,h-.211,s*(d*.5-.037)),Vector3(w-.318,.071,.077),STEEL)
		k.box(Vector3(s*w*.224,h+.012,0.),Vector3(w*.278,.024,d*.649),STEEL)
		k.face(X*s*w*.224+Y*(h+.027),X*w*.227,-Z*d*.578,INK,F.GRILLE)
		for i in 3:
			k.box(Vector3(s*(w*.5-.105),.638+i*.248,s*d*.501),Vector3(.093,.077,.023),STEEL)
		for z in [-1.,1.]:
			k.box(Vector3(x,h-.108,z*(d*.5-.218)),Vector3(.233,.226,.208),STEEL)
			k.face(Vector3(x,h+.009,z*(d*.5-.218)),X*.111,-Z*.128,INK)
		k.box(Vector3(s*w*.447,h*.58,d*.5),Vector3(.074,h*.374,.044),GRAPHITE)
	k.text("维修专用",Vector3(-w*.155,.401,d*.5-.017),.141,SALT)

func _conduit(k:Kit)->void:
	# Power run from the substation to the underground hoist. The visible
	# cables follow the seaward rail so they never sweep the shooting lane.
	for i in 2:
		var y:=.486+i*.402
		var x:=16.441+i*.11
		k.tube(Vector3(x,y,-86.446),Vector3(x,y,-114.584),.097,ORANGE if i==0 else INK,8)
		k.tube(Vector3(16.24,y,-86.446),Vector3(x,y,-86.446),.103,GRAPHITE,8)
		k.tube(Vector3(15.93,y,-114.584),Vector3(x,y,-114.584),.103,GRAPHITE,8)
		for j in 9:
			k.box(Vector3(x,y,-89.24-j*3.086),Vector3(.225,.242,.159),STEEL)
	for i in 2:
		var z:=-86.3-i*.45
		var x:=12.216
		k.cylinder(Vector3(x-.231,3.739,z),.139,.741,INK,8)
		k.tube(Vector3(x-.231,4.074,z),Vector3(16.257,4.074,z),.126,ORANGE if i==0 else GRAPHITE,8)
		k.cylinder(Vector3(16.257,2.01,z),.124,4.21,ORANGE if i==0 else GRAPHITE,8)
		for j in 4:
			k.box(Vector3(x+.227+j*1.12,4.074,z),Vector3(.109,.284,.287),STEEL)
	k.box(Vector3(16.257,1.974,-86.546),Vector3(.318,3.931,1.146),GRAPHITE,F.RIB)
	k.box(Vector3(16.266,2.918,-86.546),Vector3(.336,.369,1.169),AMBER,F.CAUTION)
	k.box(Vector3(9.826,3.687,-86.824),Vector3(3.139,.266,1.03),STEEL,F.RIB)
	k.box(Vector3(9.826,3.866,-86.824),Vector3(3.221,.101,1.072),INK)

func build(k:Kit,layout:Dictionary)->void:
	k.rng.seed=178904
	for i in SITE.size():
		var m:Array=SITE[i]
		var b:Dictionary=layout.blocks[i]
		var w:float=b.rect.size.x
		var d:float=b.rect.size.y
		var h:float=b.h
		k.push(Vector3(m[0],0.,m[1]))
		match m[6]:
			"lock":_glazed(k,w,h,d,"01" if i==0 else "02")
			"relay":_glazed(k,w,h,d,"R")
			"baffle":_baffle(k,w,h,d)
			"stores":_stores(k,w,h,d,"687060" if i%2 else "566971")
			"starter":
				_starter(k,w,h,d)
				if k.tier:_cabinet_trim(k,w,h,d)
			"carrier":
				k.push(Vector3.ZERO,PI*.5 if w>d else .0)
				_carrier(k,"415859" if w>d else "5b6754")
				k.pop()
			"freight":_freight(k,w,h,d,BLUE if i%2==0 else "9c5038",m[7])
			"array":_booth(k,w,h,d,true)
			"switchgear":_booth(k,w,h,d,false)
		k.pop()
	_vault(k)
	_plinth(k,PIVOTS[0],RADII[0],5.65)
	_plinth(k,PIVOTS[1],RADII[1],.0)
	k.layer=k.background
	_radome(k)
	_gallery(k)
	k.layer=k.structure
	_cape(k)
	_perimeter(k)
	_pad(k)
	_road(k)
	_lock(k)
	if k.tier:_conduit(k)
