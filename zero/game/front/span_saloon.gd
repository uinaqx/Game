## One local drawing, +Z at the headlights. The same sections make the
## raycast hull on the CPU. Cosmetic trim never changes the line of fire.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDES:=[-1.,1.]
const BLACK:="121a20"
const RUBBER:="151a20"
const RIM:="bfc4be"
const GRILLE:="26323c"
const GLASS:="112531"
const STRUT:="313e4a"
const O:=Vector3.ZERO
const ZINC:="72848c"
const DEEP:="1c3746"
const SALT:="ece9dc"
const INK:="0e1418"
const RUST:="7a2a23"
const RED:="ff4327"
const WHITE:="fff1ca"
const ARCH:=.415
const TIRE:=.364
const AXLE:=1.54
const SILL:=.938
const HEAD:=1.453
const BOTTOM:=[-2.055,1.174]
const TOP:=[-1.801,.57]

var k:Kit
var detail:=false
var near:=false
var taxi:=false
var dent:=false
var paint:=""
var cap:=""
var plate:="B07-32"

static func angle(r:Array)->float:
	var turn:=PI*.5 if r[2]>r[3] else .0
	return turn+(PI if r[0]+r[1]*.2<.0 else .0)

# The vehicle stays a single continuous obstacle for movement, pathfinding
# and sliding along cover. Only the passenger cell blocks standing fire.
static func annotate(block:Dictionary,r:Array)->void:
	var basis:=Basis(Y,angle(r))
	var bounds:Rect2=block.rect
	var center:=bounds.get_center()
	var direction:=basis.z
	# Project the 1.3 m slice of the windscreen onto the road.
	var cut:=(1.3-SILL)/(HEAD-SILL)
	var rear:=lerpf(BOTTOM[0],TOP[0],cut)
	var front:=lerpf(BOTTOM[1],TOP[1],cut)
	var d:=Vector2(direction.x,direction.z).round()
	var origin:=center+d*(rear+front)*.5
	var size:=d.abs()*(front-rear)+Vector2(absf(d.y),absf(d.x))*2.
	block.cabin=Rect2(origin-size*.5,size)
	var hood_length:=2.4-front-.17
	var hood_size:=d.abs()*hood_length+Vector2(absf(d.y),absf(d.x))*2.
	block.hood=Rect2(center+d*(2.4-hood_length*.5)-hood_size*.5,hood_size)
	block.lip=SILL
	block.h=1.646 if r[6]=="taxi" else 1.553 if r[6]=="estate" else 1.522

func survey(traffic:Array,blocks:Array)->Dictionary:
	# One acceleration structure for all parked cars; the moving wreck
	# above the road is deliberately excluded. No frame or GPU readback.
	var forms:={}
	var faces:=PackedVector3Array()
	var finishes:=PackedStringArray()
	for i in traffic.size():
		var r:Array=traffic[i]
		var kind:String=r[6]
		if kind not in ["estate","wreck","taxi"]:continue
		annotate(blocks[i],r)
		if not forms.has(kind):
			var shell:=Kit.new()
			shell.layer=shell.background
			draw(shell,kind,false,false,true)
			var sheet:=shell.background
			var points:=PackedVector3Array()
			var materials:=PackedStringArray()
			points.resize(sheet.idx.size())
			materials.resize(points.size()/3)
			for j in sheet.idx.size():
				var id:=sheet.idx[j]
				points[j]=sheet.points[id]
				if j%3==0:
					match roundi(sheet.colors[id].a*255.):
						F.GLASS:materials[j/3]="glass"
						F.RUBBER:materials[j/3]="soft"
						_:materials[j/3]="steel"
			forms[kind]=[points,materials]
		var frame:=Transform3D(Basis(Y,angle(r)),Vector3(r[0],0.,r[1]))
		faces.append_array(frame*PackedVector3Array(forms[kind][0]))
		finishes.append_array(forms[kind][1])
	var tree:=TriangleMesh.new()
	if not tree.create_from_faces(faces):return {}
	return {"faces":tree,"materials":finishes}

func draw(kit:Kit,kind:String,trim:bool,hero:bool,collision:=false)->void:
	k=kit
	detail=trim
	near=trim and hero
	# The battery preset hides the shared Detail batch. Preserve all
	# structural pillars and door mirrors so the silhouette stays closed.
	var base_layer:=k.layer
	var parked:=base_layer==k.structure
	if not collision and not detail and parked:k.layer=k.background
	taxi=kind=="taxi"
	dent=kind=="wreck"
	paint="287872" if taxi else "9f3b31" if dent else "e3e5dd" if hero else "a1b0b9"
	cap="ded9be" if taxi else paint
	# Floor pan tucked between the wheels. Clear under it, solid at tyres.
	k.box(Y*.428,Vector3(1.38,.456,4.29),BLACK,F.RUBBER)
	k.box(Y*.512,Vector3(1.788,.405,2.26),paint,F.ENAMEL)
	for s:float in SIDES:
		k.box(Vector3(0.,.526,s*2.127),Vector3(1.824,.42,.413),paint,F.ENAMEL)
		k.box(Vector3(0.,.419,s*2.346),Vector3(1.87,.165,.103),GRILLE,F.RUBBER)
		k.box(Vector3(0.,.322,s*2.324),Vector3(1.832,.047,.119),BLACK,F.RUBBER)
	# Upper body spans the wheel wells. Its continuous top ends at the
	# cowl, never behind the glass as on the old mirrored windscreen.
	k.box(Y*.735,Vector3(1.844,.121,4.668),paint,F.ENAMEL)
	k.box(Vector3(.0,.863,-.55),Vector3(1.868,.15,3.482),paint,F.ENAMEL)
	k.box(Vector3(.0,.814,-2.181),Vector3(1.86,.226,.307),paint,F.ENAMEL)
	var nose:=.824 if not dent else .804
	var cowl:=.983 if dent else SILL
	var crest:=1.023 if dent else .887
	for s:float in SIDES:
		var a:=Vector3(.934*s,cowl,1.185)
		var b:=Vector3(.935*s,nose,2.333)
		var c:=Vector3(.70*s,crest,1.882)
		_quad(a,b,Vector3(.698*s,nose+.01,2.333),c,Y,paint,F.ENAMEL)
		_quad(a,c,Vector3(.0,crest,1.882),Vector3(.0,cowl+.014,1.185),Y,paint,F.ENAMEL)
		_quad(c,Vector3(.70*s,nose+.01,2.333),Vector3(0.,nose+.01,2.333),Vector3(0.,crest,1.882),Y,paint,F.ENAMEL)
		_quad(a,Vector3(.934*s,.755,1.185),Vector3(.935*s,.755,2.333),b,X*s,paint,F.ENAMEL)
		k.box(Vector3(.932*s,.671,.0),Vector3(.038,.247,2.291),paint,F.ENAMEL)
		k.box(Vector3(.931*s,.413,.0),Vector3(.041,.281,2.284),paint,F.ENAMEL)
		for axle:float in SIDES:
			_wheel(s,axle*AXLE,collision)
	# A folded apron behind both light clusters closes the lamp gaps.
	k.face(Vector3(.0,.739,2.334),X*1.818,Y*.155,GRILLE)
	k.face(Vector3(.0,.741,-2.336),-X*1.818,Y*.175,STRUT)
	k.box(Vector3(.0,1.481,-.6155),Vector3(1.682,.081,2.441),cap,F.ENAMEL)
	for s:float in SIDES:
		var window:=1 if s>0. else 0
		_quad(_corner(-1.,window,0.),_corner(1.,window,0.),_corner(1.,window,1.),_corner(-1.,window,1.),Z*s,GLASS,F.GLASS)
		_quad(_corner(s,0,0.),_corner(s,1,0.),_corner(s,1,1.),_corner(s,0,1.),X*s,GLASS,F.GLASS)
		# Structural pillars on both sides share the exact glass corners.
		for i in 2:
			var breadth:=.078 if i==1 else .102
			k.beam(_corner(s,i,.0),_corner(s,i,1.),breadth,breadth,cap,F.ENAMEL)
		k.beam(_bar(s,.0),_bar(s,1.),.091,.078,BLACK,F.RUBBER)
		k.box(Vector3(.725*s,.693,2.335),Vector3(.406,.163,.062),WHITE if not dent else BLACK,F.LIT if not dent else F.RUBBER)
		k.box(Vector3(.746*s,.769,-2.349),Vector3(.39,.138,.05),RED,F.LIT)
	if taxi:k.box(Vector3(0.,1.583,-.203),Vector3(.62,.126,.226),WHITE,F.LIT)
	elif not dent:
		for s:float in SIDES:
			k.box(Vector3(.678*s,1.532,-.621),Vector3(.038,.041,1.981),BLACK,F.RUBBER)
	if collision:
		k=null
		return
	_trim(parked)
	k.layer=base_layer
	k=null

# Orient by outward direction, so mirroring swaps only the winding. The
# longitudinal coordinates of the two passenger windows remain identical.
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,out:Vector3,tint:String,finish:int)->void:
	var n:=(b-a).cross(d-a).normalized()
	if n.dot(out)<.0:
		var temp:=b
		b=d
		d=temp
		n=-n
	k.quad(k.frame*a,k.frame*b,k.frame*c,k.frame*d,k.frame.basis*n,k.shade(tint,finish))

func _corner(side:float,end:int,t:float)->Vector3:
	return Vector3(side*lerpf(.916,.81,t),lerpf(SILL,HEAD,t),lerpf(BOTTOM[end],TOP[end],t))

func _bar(s:float,t:float)->Vector3:
	var pt:=_corner(s,0,t)
	pt.z=lerpf(-.258,-.342,t)
	return pt

func _wheel(s:float,z:float,collision:bool)->void:
	var side:=X*s
	var center:=Z*z+Y*TIRE
	var p:=center+side*.974
	var steps:=16 if near else 12
	k.tube(center+side*.69,p,TIRE,RUBBER,steps,F.RUBBER)
	# Faceted arch panels close the wheel well and include a real dark lip.
	var a:=Z*ARCH
	var divisions:=6 if detail else 5
	for j in divisions:
		var b:=(Z*cos((j+1)*PI/divisions)+Y*sin((j+1)*PI/divisions))*ARCH
		var low:=center+side*.95
		var high:=low+Y*(.79-TIRE)
		_quad(low+a,low+b,high+Z*b.z,high+Z*a.z,side,paint,F.ENAMEL)
		if not collision:
			var ring:=center+side*.968
			_quad(ring+a,ring+b,ring+b*.854,ring+a*.854,side,GRILLE,F.RUBBER)
		a=b
	if collision:
		# A round near the hub strikes the metal rim before the rubber.
		k.tube(p,p+side*.016,.207,RIM,8,F.INOX)
		return
	if not detail:
		k.tube(p,p+side*.019,.202,RIM,8,F.INOX)
		for j in 5:
			var radial:=Y.rotated(X,j*TAU/5.)
			k.face(p+side*.021+radial*.125,radial*.105,side.cross(radial)*.084,GRILLE,F.RUBBER)
		k.face(p+side*.022,-Z*s*.076,Y*.076,STRUT)
		return
	k.tube(p,p+side*.014,.227,STRUT,steps,F.INOX)
	k.push(p+side*.015,s*PI*.5)
	k.ring(O,.204,.225,RIM,steps,F.INOX)
	for i in 5:
		var spoke:=Vector3.RIGHT.rotated(Z,i*TAU/5.)
		k.face(spoke*.13+Z*.003,spoke*.145,Z.cross(spoke)*.059,RIM,F.INOX)
		if near:
			k.face(spoke*.146+Z*.005,spoke*.124,Z.cross(spoke)*.014,"e5e5da",F.INOX)
			k.face(spoke*.068+Z*.011,spoke*.016,Z.cross(spoke)*.016,BLACK,F.RUBBER)
	k.tube(Z*.001,Z*.01,.078,ZINC,8,F.INOX)
	k.face(Z*.011,X*.051,Y*.039,BLACK)
	k.pop()

func _trim(parked:bool)->void:
	if taxi:k.text("07",Vector3(0.,1.581,-.088),.1,BLACK)
	for s:float in SIDES:
		var side:=X*s
		# Waist trim, window seals, and a short folded mirror.
		k.face(side*.942+Y*.915-Z*.439,-Z*s*3.305,Y*.037,BLACK,F.RUBBER)
		k.box(Vector3(.961*s,1.003,1.001),Vector3(.076,.119,.221),BLACK,F.RUBBER)
		k.face(Vector3(.962*s,1.015,.887),-X*.062,Y*.07,RIM,F.GLASS)
		k.face(side*.954+Y*.474,-Z*s*2.219,Y*.081,GRILLE,F.RUBBER)
		k.face(side*.955+Y*.293,-Z*s*2.229,Y*.046,STRUT,F.INOX)
		k.face(Vector3(.939*s,.921,-.492),-Z*s*3.127,Y*.023,RIM,F.INOX)
		k.beam(_corner(s,0,0.).lerp(_corner(s,1,0.),.173),_corner(s,0,1.).lerp(_corner(s,1,1.),.151),.053,.051,STRUT)
		for seam:float in [-1.493,-.258,.962]:
			k.face(Vector3(.937*s,.848,seam),-Z*s*.014,Y*.149,STRUT)
			if seam> -1.2:k.face(Vector3(.952*s,.548,seam),-Z*s*.014,Y*.537,STRUT)
		for handle:float in [-1.255,-.053]:
			k.face(Vector3(.937*s,.852,handle),-Z*s*.226,Y*.059,STRUT)
			k.face(Vector3(.938*s,.865,handle),-Z*s*.201,Y*.029,RIM,F.INOX)
		# Number plate surrounds, bumper, indicators and rear windscreen.
		k.box(Vector3(.0,.661,2.351*s),Vector3(.483,.16,.038),BLACK,F.RUBBER)
		k.face(Vector3(.0,.661,2.372*s),X*.464*s,Y*.145,DEEP)
		if parked:k.text(plate,Vector3(0.,.661,s*2.383),.091,SALT,.42,.0 if s>0. else PI)
		k.face(Vector3(.848*s,.694,2.369),X*.071,Y*.141,"ffbc55",F.LIT)
		k.face(Vector3(.743*s,.731,-2.377),-X*.273,Y*.034,WHITE,F.LIT)
		k.face(Vector3(.735*s,.43,2.399),X*.167,Y*.052,"bbcac3",F.GLASS)
		k.face(Vector3(.737*s,.404,-2.399),-X*.162,Y*.055,"ec6834",F.LIT)
		if not detail:continue
		k.beam(Vector3(.851*s,.955,1.166),Vector3(.723*s,1.001,1.109),.023,.017,GRILLE)
		k.beam(Vector3(.723*s,1.001,1.109),Vector3(.04*s,.976,1.143),.021,.018,BLACK)
		k.face(Vector3(.67*s,.783,2.368),X*.275,Y*.02,ZINC,F.INOX)
		k.face(Vector3(.806*s,.691,2.369),X*.126,Y*.041,WHITE,F.LIT)
		k.face(Vector3(.73*s,.818,-2.375),-X*.323,Y*.022,"ff6235",F.LIT)
		if near:
			k.face(side*.958+Y*.516,-Z*s*2.216,Y*.013,ZINC,F.INOX)
			if s>.0:
				k.face(Vector3(.953,.82,-1.72),-Z*.21,Y*.123,STRUT,F.RUBBER)
				k.face(Vector3(.954,.82,-1.72),-Z*.194,Y*.104,paint,F.ENAMEL)
			# Crimped corner indicators sit just outside the fender skin.
			for j in 4:
				k.face(Vector3(.937*s,.83,1.81-.05*j),-Z*s*.019,Y*.046,STRUT)
			var a:=Vector3(.663*s,.95,1.226)
			k.beam(a,Vector3(.67*s,.891,1.872),.011,.011,ZINC,F.INOX)
			k.beam(Vector3(.67*s,.891,1.872),Vector3(.665*s,.837,2.328),.011,.011,ZINC,F.INOX)
			k.face(Vector3(.937*s,.806,2.135),-Z*s*.218,Y*.046,"ec8331",F.LIT)
			# Rain gutters, rear demister and a narrow chrome window gasket.
			k.beam(_corner(s,0,.954),_corner(s,1,.954),.031,.038,RIM,F.INOX)
			k.beam(_corner(s,0,.014),_corner(s,1,.014),.023,.033,ZINC,F.INOX)
			k.beam(_corner(s,0,.44),_corner(s,0,.91),.115,.131,cap)
			k.face(Vector3(.936*s,.718,-2.199),-Z*s*.208,Y*.107,"b2321c",F.LIT)
			# Air intakes below the bumper and rear lamp ribs.
			k.face(Vector3(.421*s,.431,2.396),X*.332,Y*.065,INK,F.GRILLE)
			for j in 4:
				k.face(Vector3((.677+j*.055)*s,.787,-2.378),-X*.013,Y*.074,RUST)
	if dent:
		# An unlatched, creased bonnet. The damage stays inside the bumper.
		k.beam(Vector3(-.737,.323,2.325),Vector3(.789,.419,2.30),.137,.143,STRUT)
		for j in 4:
			k.beam(Vector3(.485,1.2,.876),Vector3(.412-.234*j,.961,1.163),.009,.009,RIM,F.INOX)
	k.face(Vector3(.0,.673,2.341),X*1.038,Y*.275,BLACK,F.GRILLE)
	k.face(Vector3(.0,.744,-2.342),-X*1.061,Y*.198,STRUT,F.RUBBER)
	if near:
		for j in 4:
			k.face(Vector3(.0,.819+j*.021,-2.343),-X*.78,Y*.009,ZINC,F.INOX)
	if detail:
		k.beam(Vector3(-.539,1.036,-2.015),Vector3(.073,.985,-2.039),.024,.024,BLACK)
		k.box(Vector3(.0,1.443,-1.84),Vector3(1.613,.059,.142),cap)
		k.face(Vector3(.0,1.432,-1.918),-X*.471,Y*.036,RED,F.LIT)
