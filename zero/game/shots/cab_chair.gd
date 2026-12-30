## Neural chair. All dimensions in metres. The moving helmet and glass
## remain on the shot rig, this mesh contains their stationary docks only.
extends RefCounted

const Forge=preload("res://shots/cab_forge.gd")
const MET=Forge.METAL
const RUB=Forge.SOFT
const EM=Forge.LIT
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SHELL=Color("8b9fa5")
const STEEL=Color("71848c")
const BLACK=Color("0f181e")
const SOFT=Color("26363f")
const PAINT=Color("4c646f")
const WELD=Color("2f414b")
const INSET=Color("26353d60")
const DIAL=Color("8dd8d2")
const BRASS=Color("c58d51")
const ORANGE=Color("ce7436")

var _f:Forge

func _init(builder:Forge)->void:
	_f=builder
	_base()
	_headrest()
	for s in [-1.,1.]:
		_arm(s)
		_pod(s)
	_dock(Vector3(.53,.815,.174),true)
	_dock(Vector3(.578,.863,-.963),false)

func _base()->void:
	_f.part("液压座")
	_f.turn(Vector3.ZERO,Y,[Vector2(.344,.018),Vector2(.344,.055),Vector2(.319,.081),Vector2(.219,.081),Vector2(.193,.12),Vector2(.193,.213)],WELD,MET,22)
	_f.turn(Vector3.ZERO,Y,[Vector2(.196,.134),Vector2(.199,.183),Vector2(.194,.197)],STEEL,MET,22)
	var flat:=Basis(X,PI*.5)
	_f.pad(Vector3(0,.279,-.122),Vector3(.67,.838,.136),SHELL,.117,.025,0,flat)
	_f.pad(Vector3(0,.357,-.109),Vector3(.691,.763,.098),WELD,.092,.017,0,flat)
	_f.part("软垫")
	_f.pad(Vector3(.0,.412,-.106),Vector3(.544,.672,.086),INSET,.089,.029,RUB,flat)
	_f.part("靠背")
	var tilted:=Basis(X,.077)
	_f.pad(Vector3(.0,.837,.245),Vector3(.611,.987,.164),SHELL,.126,.034,0,tilted)
	_f.pad(Vector3(.0,.813,.177),Vector3(.574,.964,.126),WELD,.122,.024,0,tilted)
	for i in 4:
		var h:=.521+i*.159
		_f.pad(Vector3(.0,h,.113+.009*i),Vector3(.466,.156,.121),INSET,.047,.023,RUB,tilted)

func _headrest()->void:
	_f.part("头枕")
	# Recessed yoke and two stitched bolsters keep the face on a quiet field.
	_f.pad(Vector3(.0,1.306,.261),Vector3(.471,.43,.139),PAINT,.108,.023)
	_f.pad(Vector3(.0,1.324,.207),Vector3(.424,.37,.082),BLACK,.094,.019,RUB)
	_f.pad(Vector3(.0,1.328,.174),Vector3(.338,.319,.091),INSET,.071,.015,RUB)
	_f.pad(Vector3(.0,1.093,.162),Vector3(.323,.133,.129),SOFT,.044,.023,RUB)
	for side in [-1.,1.]:
		var s:float=side
		_f.pad(Vector3(.128*s,1.324,.137),Vector3(.081,.291,.067),SOFT,.04,.021,RUB,Basis(Y,-s*.189))
		var seam:=[]
		for j in 8:
			var u:=j/7.
			seam.append(Vector3(s*(.118-.021*pow(u*2.-1.,4.)),1.193+.269*u,.099+.024*pow(u*2.-1.,4.)))
		_f.cable(seam,.0014,Color("5c7176"),RUB,5)
	_f.pad(Vector3(.0,1.484,.16),Vector3(.156,.024,.012),WELD,.011,.003)
	_f.box(Vector3(.0,1.484,.153),Vector3(.093,.003,.002),DIAL,0,EM)

func _screw(p:Vector3,size:=.006)->void:
	_f.pin(p,p-Z*.002,size,BLACK,0,10)
	_f.pin(p-Z*.002,p-Z*.003,size*.768,STEEL,MET,9)
	_f.pin(p-Z*.003,p-Z*.0035,size*.467,BLACK,0,6)

func _pod(s:float)->void:
	_f.part("接线架 · "+("R" if s>0 else "L"))
	_f.frame(Vector3(.222*s,1.289,.1),Basis(Y,.193*s))
	# The two halves of the shield meet along a recessed rubber gasket.
	_f.pad(Vector3(0.,0.,.083),Vector3(.133,.392,.166),WELD,.059,.016)
	_f.pad(Vector3(.0,.009,.016),Vector3(.116,.38,.19),BLACK,.057,.014,RUB)
	_f.pad(Vector3(.0,.012,-.043),Vector3(.112,.374,.114),SHELL,.055,.011)
	_f.pad(Vector3(.0,.027,-.101),Vector3(.084,.27,.013),PAINT,.042,.003,MET)
	_f.pad(Vector3(.0,.027,-.106),Vector3(.076,.263,.012),BLACK,.038,.003,RUB)
	# Segmented optical witness strip. The low end is numbered by grouping
	# the tick marks around the central probe instead of a floating label.
	_f.pad(Vector3(-s*.011,.026,-.113),Vector3(.026,.169,.008),Color("18343d"),.012,.003)
	_f.pad(Vector3(-s*.011,.026,-.117),Vector3(.011,.151,.004),DIAL,.005,.001,EM)
	_f.box(Vector3(-s*.011,.03,-.1195),Vector3(.004,.123,.001),Color("bcefe7"),0,EM)
	for i in 13:
		var y:=-.047+i*.0119
		_f.box(Vector3(.013*s,y,-.113),Vector3(.014 if i%3==0 else .007,.0026,.002),Color("86a8b2") if i<9 else STEEL)
	for h in [-.079,.134]:
		var p:=Vector3(0.,h,-.111)
		_f.pin(p,p-Z*.005,.0141,PAINT,MET,16)
		_f.pin(p-Z*.005,p-Z*.007,.01,BLACK,RUB,15)
		_f.pin(p-Z*.007,p-Z*.008,.005,BRASS if h<.0 else Color("63a99f"),EM,12)
	_screw(Vector3(.0,.176,-.099))
	for i in 3:
		_f.pad(Vector3(.0,-.119-i*.009,-.101),Vector3(.046-i*.007,.005,.006),BLACK,.002,.001,0,Basis.IDENTITY,2)
	_f.box(Vector3(.0,-.151,-.101),Vector3(.027,.004,.003),ORANGE)
	_f.frame()
	# Torqued bayonet ring at the axis of the side clamp.
	_f.part("旋锁 · "+("R" if s>0 else "L"))
	var hub:=Vector3(.251*s,1.313,.071)
	var side:=X*s
	_f.turn(hub,side,[Vector2(.094,.0),Vector2(.094,.02),Vector2(.089,.025),Vector2(.082,.026),Vector2(.081,.038),Vector2(.074,.043),Vector2(.0,.043)],WELD,MET,26)
	_f.turn(hub,side,[Vector2(.086,.018),Vector2(.091,.023),Vector2(.091,.03),Vector2(.086,.035),Vector2(.081,.035)],STEEL,MET,26)
	_f.turn(hub,side,[Vector2(.065,.041),Vector2(.064,.049),Vector2(.057,.052),Vector2(.0,.052)],BLACK,RUB,24)
	_f.turn(hub,side,[Vector2(.044,.051),Vector2(.042,.054),Vector2(.037,.055)],BRASS,MET,22)
	_f.pin(hub+side*.052,hub+side*.06,.028,STEEL,MET,12,.023)
	_f.pin(hub+side*.06,hub+side*.061,.014,BLACK,0,6)
	for i in 16:
		var theta:=TAU*i/16.
		var rim:=Y*cos(theta)+Z*sin(theta)
		_f.box(hub+rim*.093+side*.015,Vector3(.017,.005,.008),BLACK,0,RUB,Basis(X,theta))
	# Two lines terminate in crimped sockets on the stationary shroud.
	# Their entire return stays clear of the cut to the rear display.
	_f.part("信号管 · "+("R" if s>0 else "L"))
	var top:=Vector3(.254*s,1.456,.185)
	_f.hose([top-Y*.049,top,top+Vector3(.023*s,.053,.018),Vector3(.34*s,1.532,.21),Vector3(.398*s,1.481,.228),Vector3(.415*s,1.332,.248),Vector3(.406*s,1.05,.258),Vector3(.361*s,.953,.241),Vector3(.287*s,.92,.231)],.0123,BLACK,RUB,8,4)
	_f.hose([Vector3(.187*s,1.413,.236),Vector3(.215*s,1.493,.278),Vector3(.279*s,1.509,.289),Vector3(.349*s,1.464,.286),Vector3(.37*s,1.349,.275),Vector3(.36*s,1.173,.265),Vector3(.33*s,1.083,.244),Vector3(.276*s,1.059,.212)],.0073,STEEL,MET)
	_f.pin(top-Y*.036,top+Y*.018,.021,STEEL,MET,12)
	_f.pin(top,top+Y*.012,.022,BRASS,MET,12)
	for h in [.0,.024,.172]:
		var collar:=Vector3(.412*s,1.119+h,.253)
		_f.pin(collar,collar+Y*.012,.015,BRASS if h==.0 else PAINT,MET,10)

func _arm(s:float)->void:
	_f.part("扶手 · "+("R" if s>0 else "L"))
	var x:=.318*s
	var flat:=Basis(X,PI*.5)
	_f.pad(Vector3(.217*s,.8,.115),Vector3(.117,.57,.123),SOFT,.056,.029,RUB,Basis(X,.096))
	_f.pad(Vector3(.313*s,.498,-.135),Vector3(.377,.28,.109),PAINT,.05,.014,0,Basis(Y,PI*.5))
	_f.pad(Vector3(.345*s,.578,-.171),Vector3(.127,.603,.148),SHELL,.057,.019,0,flat)
	_f.pad(Vector3(x,.637,-.182),Vector3(.172,.613,.078),BLACK,.073,.017,RUB,flat)
	_f.pad(Vector3(x,.673,-.181),Vector3(.158,.59,.063),SOFT,.064,.021,RUB,flat)
	_f.pad(Vector3(x,.698,-.182),Vector3(.125,.552,.016),INSET,.059,.006,RUB,flat)
	for j in [-1.,1.]:
		var seam:=Vector3(x+j*.064,.699,-.178)
		_f.cable([seam+Z*.21,seam-Z*.213,seam-Z*.239-X*j*.008,seam-Z*.256-X*j*.029],.0014,STEEL,RUB,5)
	_f.pad(Vector3(.345*s,.59,-.474),Vector3(.087,.042,.012),WELD,.019,.004)
	_f.pad(Vector3(.345*s,.59,-.481),Vector3(.073,.027,.006),BLACK,.013,.002)
	_f.box(Vector3(.345*s,.59,-.484),Vector3(.041,.005,.003),DIAL,0,EM)
	for j in [-1.,1.]:_screw(Vector3(.345*s+j*.029,.59,-.484),.004)
	_f.part("束带 · "+("R" if s>0 else "L"))
	for i in 2:
		var z:=-.036-i*.162
		_f.pad(Vector3(x,.648,z),Vector3(.184,.137,.046),Color("141e24"),.034,.004,RUB)
		for j in [-1.,1.]:
			_f.box(Vector3(x,.716,z+j*.017),Vector3(.142,.002,.002),Color("51656a"),0,RUB)
		for j in 4:
			_f.box(Vector3(x-s*.034,.716,z-.009+j*.006),Vector3(.027,.003,.002),WELD,0,RUB)
		_f.pad(Vector3(x+s*.088,.656,z),Vector3(.043,.09,.018),STEEL,.013,.005,MET,Basis(Y,PI*.5))
		_f.box(Vector3(x+s*.097,.666,z),Vector3(.008,.025,.034),ORANGE,.004)
		_f.pad(Vector3(x+s*.038,.718,z),Vector3(.053,.038,.009),STEEL,.012,.002,MET,flat)
		_f.box(Vector3(x+s*.038,.724,z),Vector3(.026,.005,.028),WELD,.002)
		_f.box(Vector3(x+s*.038,.727,z),Vector3(.015,.003,.003),BRASS)
	_f.pad(Vector3(.312*s,.75,.132),Vector3(.064,.246,.062),WELD,.026,.009,MET)
	_f.pin(Vector3(.334*s,.784,.13),Vector3(.363*s,.784,.13),.051,STEEL,MET,16)
	_f.pin(Vector3(.363*s,.784,.13),Vector3(.373*s,.784,.13),.038,BLACK,RUB,14)
	_f.pin(Vector3(.373*s,.784,.13),Vector3(.376*s,.784,.13),.016,DIAL,EM,14)
	_f.hose([Vector3(.334*s,.73,.164),Vector3(.34*s,.682,.222),Vector3(.353*s,.61,.249),Vector3(.363*s,.563,.235),Vector3(.365*s,.533,.124),Vector3(.365*s,.531,.01)],.011,BLACK)

func _dock(p:Vector3,helmet:bool)->void:
	_f.part("头盔托盘" if helmet else "杯架")
	var axle:=Vector3(p.x,.03,p.z+.051)
	_f.turn(axle,Y,[Vector2(.176,.0),Vector2(.171,.028),Vector2(.089,.044),Vector2(.061,.061),Vector2(.05,.178)],WELD,MET,17)
	_f.pin(axle+Y*.173,p+Vector3(.0,-.028,.051),.034,STEEL,MET,15)
	_f.turn(axle+Y*.157,Y,[Vector2(.045,.0),Vector2(.047,.056),Vector2(.036,.064)],STEEL,MET,16)
	if helmet:
		var flat:=Basis(X,PI*.5)
		_f.pad(p-Y*.03,Vector3(.348,.348,.051),STEEL,.071,.011,MET,flat)
		_f.pad(p-Y*.013,Vector3(.325,.325,.024),WELD,.057,.005,0,flat)
		_f.pad(p,Vector3(.308,.308,.013),INSET,.048,.003,RUB,flat)
		for s in [-1.,1.]:
			for t in [-1.,1.]:
				var corner:=p+Vector3(.111*s,.007,.111*t)
				_f.box(corner+X*.009*s,Vector3(.04,.002,.006),BRASS)
				_f.box(corner-Z*.009*t,Vector3(.006,.002,.026),BRASS)
		_f.box(p+Vector3(.0,-.022,-.174),Vector3(.059,.005,.002),DIAL,0,EM)
	else:
		_f.turn(p,Y,[Vector2(.0,-.056),Vector2(.115,-.051),Vector2(.127,-.034),Vector2(.127,-.011),Vector2(.119,.004),Vector2(.0,.004)],STEEL,MET,22)
		_f.turn(p,Y,[Vector2(.117,.001),Vector2(.112,.007),Vector2(.047,.007),Vector2(.043,.01),Vector2(.0,.01)],SOFT,RUB,22)
		_f.turn(p,Y,[Vector2(.103,.007),Vector2(.102,.009),Vector2(.099,.009)],BRASS,MET,22)
