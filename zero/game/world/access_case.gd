## The armourer's field trunk. The lid, stay hinges and weapon mounts share
## a hinge line. Keep the open assembly within the walkable crate footprint.
extends "res://world/fabric.gd"
const F=Finish
const SHELL="596045"
const EDGE="788064"
const SEAL="191d18"
const BUCKLE="a6a592"
const FELT="b8b390"
const HOOK="363f34"
const MARK="e0dcc2"
const HINGE=Vector3(0,.939,-.368)
const ANGLE=-.134
const RIFLE=Vector3(-.048,.405,.143)
const PISTOL=Vector3(.452,.19,.108)

func _catch(x:float)->void:
	push(Vector3(x,.611,.423))
	box(Vector3.ZERO,Vector3(.153,.333,.047),SEAL,F.RUBBER,.019)
	box(Vector3(0,-.043,.027),Vector3(.126,.209,.024),BUCKLE,F.INOX,.008)
	box(Vector3(0,-.033,.043),Vector3(.093,.145,.028),"555853",F.ENAMEL,.009)
	box(Vector3(0,.116,.031),Vector3(.131,.065,.047),BUCKLE,F.INOX,.009)
	for s:float in [-1.,1.]:
		tube(Vector3(.054*s,.118,.056),Vector3(.054*s,.005,.065),.009,"73766a",6)
		tube(Vector3(.054*s,-.12,.033),Vector3(.054*s,-.12,.044),.009,SEAL,6)
	for h:float in [.11,.008,-.09]:
		tube(Vector3(-.061,h,.063),Vector3(.061,h,.063),.013,BUCKLE,8,F.INOX)
	box(Vector3(.0,-.044,.062),Vector3(.073,.082,.014),BUCKLE,F.INOX,.006)
	pop()

func _grip(width:float)->void:
	box(Vector3.ZERO,Vector3(width+.134,.193,.035),SEAL,F.RUBBER,.015)
	for side:float in [-1.,1.]:
		var x:=side*width*.5
		box(Vector3(x,.018,.023),Vector3(.086,.143,.044),HOOK,F.ENAMEL,.016)
		for y:float in [-.028,.068]:tube(Vector3(x,y,.046),Vector3(x,y,.053),.012,BUCKLE,6)
		tube(Vector3(x,.023,.04),Vector3(x,-.046,.105),.017,BUCKLE,8,F.INOX)
	tube(Vector3(-width*.5,-.046,.105),Vector3(width*.5,-.046,.105),.017,BUCKLE,8,F.INOX)
	box(Vector3(.0,-.046,.105),Vector3(width-.054,.067,.062),"30342f",F.RUBBER,.016)
	for i in 7:
		box(Vector3((i-3)*(width-.085)/7.,-.046,.136),Vector3(.009,.041,.006),"464944",F.RUBBER)

func _trunk()->void:
	# Reinforced corners carry the weight onto two elastomer skids.
	for s:float in [-1.,1.]:
		box(Vector3(.588*s,.055,0),Vector3(.3,.11,.789),SEAL,F.RUBBER,.024)
	box(Vector3(0,.424,0),Vector3(1.578,.682,.797),SHELL,F.ENAMEL,.065)
	for y:float in [.14,.707]:
		box(Vector3(0,y,0),Vector3(1.622,.076,.836),HOOK,F.ENAMEL,.021)
		box(Vector3(0,y+.021,0),Vector3(1.626,.015,.84),EDGE,F.STEEL)
	for s:float in [-1.,1.]:
		push(Vector3(s*.79,.453,.0),s*PI*.5)
		_grip(.369)
		pop()
		for z:float in [-1.,1.]:
			box(Vector3(s*.76,.423,z*.361),Vector3(.128,.648,.132),HOOK,F.RUBBER,.033)
			for y:float in [.181,.681]:
				box(Vector3(s*.755,y,z*.355),Vector3(.159,.124,.161),EDGE,F.ENAMEL,.024)
				tube(Vector3(s*.755,y,z*.436),Vector3(s*.755,y,z*.443),.018,BUCKLE,6,F.INOX)
		for x:float in [.294,.417,.608]:
			box(Vector3(x*s,.432,.396),Vector3(.071,.479,.061),EDGE,F.ENAMEL,.02)
		_catch(.521*s)
	# Identification plate, pressure relief and recessed carrying bail.
	push(Vector3(0,.546,.4))
	_grip(.344)
	pop()
	box(Vector3(0,.294,.403),Vector3(.392,.179,.019),"383f30",F.RUBBER,.009)
	text("R2",Vector3(.0,.298,.418),.115,MARK,.218)
	for s:float in [-1.,1.]:
		tube(Vector3(.155*s,.291,.41),Vector3(.155*s,.291,.42),.013,BUCKLE,6)
	tube(Vector3(-.52,.301,.392),Vector3(-.52,.301,.442),.076,SEAL,12,F.RUBBER)
	tube(Vector3(-.52,.301,.442),Vector3(-.52,.301,.455),.05,"696f5e",10,F.ENAMEL)
	for i in 3:box(Vector3(-.52,.283+.018*i,.456),Vector3(.066,.009,.005),SEAL)
	box(Vector3(0,.754,0),Vector3(1.63,.047,.849),SEAL,F.RUBBER,.016)
	box(Vector3(0,.838,0),Vector3(1.689,.143,.887),SHELL,F.ENAMEL,.051)
	box(Vector3(0,.901,0),Vector3(1.701,.052,.91),EDGE,F.ENAMEL,.021)
	box(Vector3(0,.924,0),Vector3(1.642,.035,.85),SEAL,F.RUBBER,.014)
	box(Vector3(.0,.94,0),Vector3(1.551,.022,.764),"494c3c",F.RUBBER,.009)
	for x:float in [-.657,-.37,.37,.657]:
		box(Vector3(x,.843,.437),Vector3(.087,.12,.044),HOOK,F.ENAMEL,.013)
		tube(Vector3(x,.84,.451),Vector3(x,.84,.465),.016,BUCKLE,6,F.INOX)
	box(Vector3(0,.843,.447),Vector3(.587,.092,.042),SEAL,F.RUBBER,.016)
	box(Vector3(0,.843,.467),Vector3(.476,.036,.01),"ebefcd",F.LIT)

func _pocket(origin:Vector3,outline:PackedVector2Array)->void:
	# Recessed die-cut profiles are visible even after the guns are taken.
	var order:=Geometry2D.triangulate_polygon(outline)
	for i in range(0,order.size(),3):
		var v:Array[Vector3]=[]
		for j in 3:
			var p:=outline[order[i+j]]
			v.append(Vector3(origin.x+p.x,origin.y+p.y,.074))
		if (v[1]-v[0]).cross(v[2]-v[0]).z<0.:v.reverse()
		tri(v[0],v[1],v[2],"625f47",F.RUBBER)
	for i in outline.size():
		var a:=Vector3(origin.x+outline[i-1].x,origin.y+outline[i-1].y,.077)
		var b:=Vector3(origin.x+outline[i].x,origin.y+outline[i].y,.077)
		beam(a,b,.007,.009,"958f6d" if a.x<b.x else "776f55",F.RUBBER)

func _lining()->void:
	# Pressed foam around the centre insert. Stagger the domes, shade their
	# shoulders separately and leave a clear field behind the silhouettes.
	box(Vector3(0,.399,.043),Vector3(1.597,.713,.052),"877f64",F.RUBBER,.019)
	box(Vector3(.048,.392,.064),Vector3(1.259,.562,.015),FELT,F.RUBBER,.007)
	for row in 10:
		for col in 22:
			var v:=Vector3(-.746+.069*col+.034*(row%2),.09+.068*row,.0695)
			if absf(v.x-.048)<.656 and absf(v.y-.392)<.299:continue
			for i in 4:
				var axis:=X.rotated(Z,PI*.5*i)
				var side:=Z.cross(axis)
				tri(v+.037*axis,v+.037*side,v+Z*.019,"a9a381" if i<2 else "958e70",F.RUBBER)
	_pocket(RIFLE,PackedVector2Array([
		Vector2(-.294,-.057),Vector2(-.294,.108),Vector2(-.074,.108),Vector2(-.055,.213),
		Vector2(.164,.213),Vector2(.19,.135),Vector2(.367,.135),Vector2(.387,.177),
		Vector2(.466,.177),Vector2(.487,.114),Vector2(.627,.106),Vector2(.627,.026),
		Vector2(.331,.013),Vector2(.31,-.024),Vector2(.188,-.024),Vector2(.196,-.166),
		Vector2(.063,-.173),Vector2(.049,-.058),Vector2(.017,-.101),Vector2(-.081,-.101),
		Vector2(-.051,.004),Vector2(-.135,.004),Vector2(-.212,-.057)]))
	_pocket(PISTOL,PackedVector2Array([
		Vector2(-.072,-.097),Vector2(-.061,.113),Vector2(.185,.113),Vector2(.185,-.031),
		Vector2(.055,-.031),Vector2(.032,-.097)]))
	# A captured inventory tag and two stitching rows keep the exposed
	# lower corner legible when the recesses are empty.
	box(Vector3(-.419,.214,.076),Vector3(.247,.104,.013),HOOK,F.RUBBER,.006)
	box(Vector3(-.419,.214,.084),Vector3(.222,.078,.005),MARK,F.RUBBER)
	text("XM 1326",Vector3(-.419,.198,.089),.023,SEAL,.166)
	for i in 19:
		var x:float=-.509+.01*i
		box(Vector3(x,.232,.088),Vector3(.007 if i%3==1 else .003,.026,.003),SEAL,F.RUBBER)
	for seat:Vector3 in [RIFLE+Vector3(-.203,-.031,0),RIFLE+Vector3(.33,.014,0),
			PISTOL+Vector3(.117,-.012,0)]:
		var p:=Vector3(seat.x,seat.y-.01,.115)
		box(p,Vector3(.048,.026,.117),HOOK,F.RUBBER,.005)
		box(p+Vector3(0,.012,.051),Vector3(.046,.047,.016),EDGE,F.ENAMEL,.006)
		tube(p+Z*.058,p+Z*.061,.008,BUCKLE,6)

func _lid()->void:
	orient(HINGE,Basis(X,ANGLE))
	box(Vector3(.0,.402,-.035),Vector3(1.683,.814,.11),SHELL,F.ENAMEL,.039)
	box(Vector3(.0,.397,.014),Vector3(1.654,.76,.048),SEAL,F.RUBBER,.02)
	_lining()
	for s:float in [-1.,1.]:
		box(Vector3(s*.798,.4,.039),Vector3(.073,.695,.083),HOOK,F.ENAMEL,.019)
		for y:float in [.094,.701]:
			tube(Vector3(s*.794,y,.075),Vector3(s*.794,y,.092),.022,BUCKLE,8,F.INOX)
		for x:float in [.31,.57,.767]:
			box(Vector3(s*x,.392,-.102),Vector3(.087,.718,.051),EDGE,F.ENAMEL,.018)
		box(Vector3(s*.522,.797,.014),Vector3(.135,.113,.093),HOOK,F.ENAMEL,.019)
		tube(Vector3(s*.522-.051,.821,.056),Vector3(s*.522+.051,.821,.056),.013,BUCKLE,8,F.INOX)
	# Weather hood and embedded lamp, directed down along the felt.
	box(Vector3(0,.773,.072),Vector3(.82,.064,.139),HOOK,F.ENAMEL,.019)
	box(Vector3(0,.744,.112),Vector3(.746,.026,.077),"fff0c4",F.LIT,.009)
	for x:float in [-.24,.24]:
		box(Vector3(x,.747,.109),Vector3(.018,.04,.093),BUCKLE,F.INOX)
	pop()
	for s:float in [-1.,1.]:
		var pin:=Vector3(.769*s,.977,.169)
		var lug:=HINGE+Basis(X,ANGLE)*Vector3(.769*s,.469,.066)
		var tip:=pin.lerp(lug,.597)
		tube(pin,tip,.023,SEAL,10,F.RUBBER)
		tube(tip,lug,.012,BUCKLE,8,F.INOX)
		tube(tip.lerp(pin,.083),tip,.026,EDGE,8,F.ENAMEL)
		for end:Vector3 in [pin,lug]:
			tube(end-X*.023,end+X*.023,.034,HOOK,10)
			tube(end-X*.026,end+X*.026,.014,BUCKLE,6,F.INOX)
		for i in 3:
			var x:float=s*(.494+.067*i)
			tube(Vector3(x-.032,.94,-.335),Vector3(x+.032,.94,-.335),.036,BUCKLE if i==1 else HOOK,10)

func _rag()->void:
	# Loose folded cleaning cloth with a lifted corner and a stitched hem.
	push(Vector3(-.541,.984,.061),.124)
	box(Vector3(.0,-.014,.0),Vector3(.294,.039,.332),"777154",F.RUBBER,.014)
	var prev:=PackedVector3Array()
	for row in 9:
		var line:=PackedVector3Array()
		for i in 12:
			var x:float=i/11.
			var y:float=row/8.
			var sag:=.017*sin(x*14.-y*.86)+.008*cos(y*8.+x*23.)
			var v:=Vector3((x-.5)*.327,.014+sag+.022*x*x*y*y,(y-.5)*.36-.063*x*x*y*y)
			line.append(v)
			if i>0 and row>0:
				var col:="898260" if i==2 else "c3b896"
				tri(prev[i-1],line[i-1],v,col,F.RUBBER)
				tri(prev[i-1],v,prev[i],col,F.RUBBER)
			if i>0 and row==8:
				var a:=line[i-1]
				var b:=Vector3(a.x,-.016,a.z)
				var c:=Vector3(v.x,-.016,v.z)
				tri(a,b,v,"847d61",F.RUBBER)
				tri(v,b,c,"847d61",F.RUBBER)
			if i in [0,11] and row>0:
				var a:=prev[i] if i==0 else v
				var b:=v if i==0 else prev[i]
				var c:=Vector3(a.x,-.016,a.z)
				var d:=Vector3(b.x,-.016,b.z)
				tri(a,c,b,"a39a78",F.RUBBER)
				tri(c,d,b,"a39a78",F.RUBBER)
		prev=line
	pop()

func _stores()->void:
	_rag()
	# Webbing-lined tray, recessed magazine wells and a rolled shoulder sling.
	for i in 3:
		var x:=.224+i*.147
		box(Vector3(x,.954,.095),Vector3(.128,.011,.353),SEAL,F.RUBBER,.005)
		box(Vector3(x,.983,.092),Vector3(.097,.055,.294),"34372f",F.ENAMEL,.011)
		box(Vector3(x,.984,.231),Vector3(.114,.066,.028),SEAL,F.RUBBER,.006)
		for j in 3:box(Vector3(x-.029+.029*j,1.011,.106),Vector3(.012,.007,.184),"5d6152",F.STEEL)
		box(Vector3(x,.989,.037),Vector3(.12,.068,.041),"797453",F.RUBBER,.007)
	for x:float in [-.246,-.044]:
		push(Vector3(x,0,.083),-.218 if x<-.1 else .393)
		cylinder(Vector3(0,.991,0),.089,.081,"484d36",14,F.RUBBER)
		for i in 6:
			cylinder(Vector3(0,1.032+i*.001,0),.076-.011*i,.003,SEAL if i%2==0 else "5e634b",14,F.RUBBER)
		box(Vector3(0,1.043,.0),Vector3(.056,.012,.192),"61533f",F.RUBBER)
		for s:float in [-1.,1.]:
			box(Vector3(0,.998,s*.089),Vector3(.056,.087,.012),"61533f",F.RUBBER)
			box(Vector3(.031*s,1.05,.035),Vector3(.008,.013,.051),BUCKLE,F.INOX)
			box(Vector3(0,1.05,.035+.023*s),Vector3(.064,.013,.008),BUCKLE,F.INOX)
		pop()
	box(Vector3(.112,.981,.092),Vector3(.033,.071,.413),SEAL,F.RUBBER,.007)

func build(parent:Node3D,scene)->Node3D:
	_trunk()
	_lid()
	_stores()
	flush(parent,scene._paint,scene._print)
	var rack:=Node3D.new()
	rack.name="Rack"
	parent.add_child(rack)
	rack.transform=Transform3D(Basis(X,ANGLE),HINGE)
	var metal:=StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo=true
	metal.roughness=.55
	metal.metallic=.19
	for i in 2:
		var model:=MeshInstance3D.new()
		model.mesh=load("res://cast/op_"+("rifle" if i==0 else "pistol")+".res")
		model.material_override=metal
		rack.add_child(model)
		model.rotation.y=-PI*.5
		model.position=RIFLE if i==0 else PISTOL
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("fff2cb")
	lamp.position=HINGE+Vector3(.02,.675,.302)
	lamp.omni_range=1.04
	lamp.light_energy=.57
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=9.
	lamp.distance_fade_length=3.
	parent.add_child(lamp)
	return rack
