## Common industrial details. Local fronts always look towards positive Z.
extends RefCounted
const Service=preload("res://world/service.gd")
const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const LIGHT:="b4beb9"
const BLACK:="1d211f"
const INK:="282e2b"
const STEEL:="424643"
const TIN:="82847c"
const BONE:="dddcd0"
const GOLD:="ae9767"
const TEAL:="586d60"
const RUST:="813b33"
const WARM:="e9ceb1"
const ICE:="dedfd6"
const STOP:="ec4539"
const GREEN:="9fca92"

var k:K
var deck:=0
var after:=false
var width:=10.5
var paint:=""
var stripe:=""
var lamp:=""
var accent:=""
var ghost:=""

func _start(kit:K,plan:Dictionary)->void:
	k=kit
	deck=plan.deck
	after=k.pass2
	width=plan.bounds.size.x*.5
	paint=k.swap(["7c7e72","817e69","726865","756d60","63646a","5c6557"][deck],
		["a8a799","adb5ae","928779","849888","989c91","a8a39b"][deck])
	stripe=k.swap(["77443d","695b38","954442","7f3932","764c51","6c7a60"][deck],
		["4b604b","50626a","833a35","465f48","714442","573e42"][deck])
	ghost=k.swap("afa997","c7c4ad")
	lamp=k.swap(["e4d4b9","e4debe","edc5b0","ebc5a8","d4d7df","cbdbbd"][deck],
		["deded2","c3d3d6","e5c4ad","d2decc","e3e1d5","ded6dc"][deck])
	accent=k.swap("bca777","939a8a")
	_floor()

func _floor()->void:
	var prior:=k.layer
	k.layer=k.structure
	# Lane borders and spill gutters follow the edges of the walkable deck.
	for sign_side in [-1.,1.]:
		var x:float=sign_side*(width-.29)
		k.face(Vector3(x,.007,-9.),X*.09,-Z*41.8,accent,F.CAST)
		k.face(Vector3(x+sign_side*.51,.009,-9.),X*.354,-Z*41.8,INK,F.GRILLE)
		k.face(Vector3(x+sign_side*.803,.006,-9.),X*.102,-Z*41.8,TIN)
		for n in 7:
			var z:=7.93-n*6.
			k.face(Vector3(x-sign_side*.348,.009,z),X*.46,-Z*.086,accent,F.CAST)
		var trace:float=sign_side*(1.43 if deck not in [0,2] else 1.098)
		if deck in [2,3,4]:
			# Inset service rails with thin lip highlights.
			for i in [-1.,1.]:
				k.face(Vector3(trace+i*.104,.006,-6.),X*.046,-Z*44.,TIN)
			k.face(Vector3(trace,.009,-6.),X*.15,-Z*44.,BLACK)
		else:
			for j in 9:
				var cnt:=11.8-j*4.1
				k.face(Vector3(trace,.008,cnt),X*.066,-Z*3.49,ghost if deck==5 else accent,F.PAINT)
			if deck==0:
				k.face(Vector3(trace*1.149,.006,-6.),X*.041,-Z*43.1,ghost,F.CAST)
		for j in 4:
			var z:=2.7-j*8.21
			k.face(Vector3(sign_side*(width-1.1),.012,z),X*.465,-Z*.469,STEEL,F.GRILLE)
	if deck==0:
		for j in 14:
			var x:=.986*(j-6.5)
			k.face(Vector3(x,.013,-3.427),X*.52,-Z*2.13,"bdc6c2",F.PAINT)
		k.face(Vector3(0,.009,-2.136),X*14.01,-Z*.064,BONE,F.CAST)
		k.face(Vector3(0,.008,-5.02),X*14.01,-Z*.115,"888d82",F.CAST)
	if deck==5:
		k.orient(Vector3(0.,.013,-10.),Basis(X,-PI*.5))
		k.ring(Vector3.ZERO,2.07,2.148,accent,52,F.CAST)
		k.ring(Vector3.ZERO,2.36,2.384,ghost,54)
		for a in 12:
			k.push(Vector3.ZERO)
			k.frame.basis=k.frame.basis*Basis(Z,TAU*a/12.)
			k.face(Vector3(0,2.274,0.),X*.047,Y*.126,accent)
			k.pop()
		k.pop()
	for j in 6:
		if j==3 and deck==5:continue
		var z:=10.18-j*6.71
		# Worn rectangular arrows, always point at the through-line.
		for side in [-1.,1.]:
			k.face(Vector3(side*.209,.016,z),Vector3(.418,0.,side*.4),-Z*.184,"a7aaa0",F.PAINT)
		if deck in [0,2,3]:k.face(Vector3(0,.016,z+.402),X*.148,-Z*.436,"a7aaa0",F.PAINT)
	# End-of-floor warnings and parking guide strip.
	for z in [-24.521,5.833]:
		k.face(Vector3(0.,.012,z),X*(width*2.-.64),-Z*.159,accent,F.CAST)
		if deck!=4:
			k.face(Vector3(0.,.011,z-.459),X*(width*1.68),-Z*.506,"a58b5d" if not after else "819f9f",F.CAUTION)
	k.layer=prior

func _notice(p:Vector3,word:String,w:float,h:float,back:String=INK,lit:bool=false)->void:
	k.box(p,Vector3(w,h,.086),back,F.STEEL,.024)
	k.face(p+Vector3(-w*.435,0,.047),X*(w*.052),Y*(h*.75),GOLD if not after else GREEN,F.LIT if lit else F.STEEL)
	k.text(word,p+Vector3(0.,0.,.05),h*.48,LIGHT,w*.61)

func _windows(p:Vector3,w:float,h:float,count:int,ratio:float=.29,dark:String="24343f")->void:
	k.box(p,Vector3(w+.187,h+.17,.127),INK)
	var a:float=w/count
	for i in count:
		var x:=a*(i+.5)-w*.5
		var lit:=k.rng.randf()<ratio
		var color:Color=(Color(k.swap("a99476","a4afa7")).lightened(k.rng.randf()*.23) if lit else Color(dark).lightened(k.rng.randf()*.13))
		k.face(p+Vector3(x,0.,.068),X*(a-.064),Y*h,color,F.LIT if lit else F.GLASS)
	k.box(p+Vector3(0,h*.229,.076),Vector3(w+.083,.054,.041),STEEL)
	k.box(p+Vector3(0,-h*.5,.049),Vector3(w+.29,.065,.202),TIN)

func _handrail(start:Vector3,length:float,h:float=1.075,tint:String=GOLD)->void:
	var n:=maxi(1,ceili(length/2.36))
	var span:=length/n
	k.box(start+Vector3(length*.5,.06,0),Vector3(length,.123,.086),STEEL)
	for i in n+1:
		var at:=start+X*(span*i)
		k.box(at+Y*h*.5,Vector3(.071,h,.071),tint)
	for height in [.48,1.]:
		k.box(start+Vector3(length*.5,h*height,0.),Vector3(length+.043,.064,.067),tint)

func _truss(p:Vector3,length:float,h:float,depth:float,tint:String=STEEL)->void:
	k.push(p)
	for offset in [-1.,1.]:
		for high in [0.,h]:
			k.box(Vector3(length*.5,high,offset*depth*.5),Vector3(length,.156,.137),tint)
	var n:=ceili(length/(1.7*h))
	var step:=length/n
	for i in n:
		var a:=step*i
		var b:=step*(i+1)
		for offset in [-1.,1.]:
			var z:float=offset*depth*.5
			k.beam(Vector3(a,.0,z),Vector3(b,h,z),.091,.118,tint)
			k.beam(Vector3(a,h,z),Vector3(b,.0,z),.091,.118,tint)
		k.box(Vector3(a,h*.5,0.),Vector3(.16,h,.104),tint)
		k.box(Vector3(a,h,0.),Vector3(.122,.166,depth),tint)
	k.pop()

func _ladder(p:Vector3,h:float,tint:String)->void:
	k.push(p)
	for sign_side in [-1.,1.]:
		k.box(Vector3(.383*sign_side,h*.5,0),Vector3(.072,h,.08),tint)
		for y in [h-.366,.52]:
			k.box(Vector3(.383*sign_side,y,-.092),Vector3(.067,.084,.22),tint)
	var count:=int(h/.38)
	for i in count:
		k.box(Vector3(.0,h*(i+.5)/count,0),Vector3(.76,.05,.058),tint)
	k.pop()

func _lamp(p:Vector3,w:float,tint:String=WARM)->void:
	k.box(p,Vector3(w,.215,.344),INK)
	k.box(p+Vector3(0,-.059,.074),Vector3(w*.89,.112,.246),tint,F.LIT)
	k.halo(p+Vector3(0.,-.19,.282),tint,minf(2.241,w*.793+.291))

func _box_switch(p:Vector3)->void:
	k.box(p,Vector3(.359,.618,.24),INK,F.STEEL,.029)
	k.face(p+Vector3(0,.112,.126),X*.267,Y*.194,"29606b",F.GLASS)
	k.face(p+Vector3(0,.132,.128),X*.116,Y*.024,GREEN,F.LIT)
	k.face(p+Vector3(0,-.174,.126),X*.181,Y*.048,WARM,F.LIT)

func _shutter(p:Vector3,w:float,h:float,word:String)->void:
	k.push(p)
	k.box(Vector3(0,h*.5,0.),Vector3(w+.679,h,.337),INK)
	k.face(Vector3(0,h*.493,.174),X*w,Y*(h*.972),paint,F.ROLLER)
	k.face(Vector3(0,h*.561,.184),X*w,Y*.65,stripe,F.ROLLER)
	for s in [-1.,1.]:
		var x:float=s*(w*.5+.133)
		k.box(Vector3(x,h*.5,.19),Vector3(.25,h,.292),STEEL)
		k.face(Vector3(x,.907,.34),X*.204,Y*1.5,GOLD,F.CAUTION)
		k.box(Vector3(w*s*.434,.48,.81),Vector3(.141,.96,.141),GOLD)
		k.face(Vector3(w*s*.434,.764,.892),X*.145,Y*.132,BLACK)
	if not word.is_empty():k.text(word,Vector3(-w*.31,h*.56,.191),.309,LIGHT,w*.29)
	k.box(Vector3(0,h,.248),Vector3(w+.88,.379,.77),STEEL)
	_lamp(Vector3(0,h+.081,.67),1.58,lamp)
	k.pop()

func _gate(p:Vector3,w:float,h:float,number:String)->void:
	# Main doors terminate the corridor on the negative Z side.
	k.push(p)
	k.box(Vector3(0,h*.5,-.297),Vector3(w+.81,h+.212,.702),BLACK)
	for s in [-1.,1.]:
		var x:float=s*(w*.248)
		k.box(Vector3(x,h*.489,.033),Vector3(w*.487,h*.973,.208),paint,F.STEEL,.057)
		var tint:=k.swap("425057","566f75")
		k.box(Vector3(x,h*.514,.145),Vector3(w*.437,h*.743,.131),tint,F.RIB,.033)
		k.face(Vector3(x,h*.559,.221),X*(w*.43),Y*.633,stripe)
		k.face(Vector3(x,.321,.246),X*(w*.43),Y*.243,GOLD if not after else LIGHT,F.CAUTION)
		k.box(Vector3(s*(w*.5+.226),h*.5,.308),Vector3(.562,h,.81),STEEL,F.STEEL,.058)
		if deck%2==0:k.face(Vector3(s*(w*.5+.226),h*.65,.714),X*.135,Y*h*.524,lamp,F.LIT)
		k.halo(Vector3(s*(w*.5+.226),h*.65,.89),lamp,.98)
		k.face(Vector3(s*(w*.5+.226),.72,.714),X*.337,Y*.776,GOLD,F.CAUTION)
		# The inner pair close onto a rubber pressure seal. Keep the front
		# winding on both leaves when mirroring the alignment arrows.
		if deck%2:
			var z:=.229
			var dx:float=s*(w*.5+.226)
			k.face(Vector3(x,h*.56,z),X*(w*.425),Y*.042,LIGHT,F.PAINT)
			k.face(Vector3(x,h*.424,z),X*(w*.291),Y*.071,"62727a",F.GRILLE)
			k.box(Vector3(s*w*.024,h*.493,.161),Vector3(.063,h*.944,.152),DARK_C,F.RUBBER)
			k.face(Vector3(x,h*.837,z),X*(w*.321),Y*.101,STEEL,F.GRILLE)
			k.face(Vector3(dx,h*.635,.718),X*.206,Y*(h*.526),INK)
			k.face(Vector3(dx,h*.65,.723),X*.073,Y*(h*.433),lamp,F.LIT)
			k.layer=k.fine
			for y in [.316,h*.332,h*.73,h*.934]:
				k.box(Vector3(s*w*.055,y,.224),Vector3(.144,.147,.066),TIN,F.INOX)
				k.face(Vector3(s*w*.055,y,.261),X*.056,Y*.076,INK)
				k.face(Vector3(dx+s*.192,y,.719),X*.043,Y*.057,LIGHT)
			k.box(Vector3(s*w*.125,h*.364,.233),Vector3(.132,.458,.039),INK)
			k.box(Vector3(s*w*.125,h*.364,.278),Vector3(.053,.321,.063),TIN,F.INOX)
			k.face(Vector3(x,h*.196,.232),X*(w*.363),Y*.061,"62727a",F.ENAMEL)
			var h_arrow:=minf(.331,w*.088)
			var mid:=h*.559
			k.layer=k.structure
			k.face(Vector3(x,mid+.125,z+.007),Vector3(h_arrow,s*.25,0.),Y*.139,BONE,F.PAINT)
			k.face(Vector3(x,mid-.125,z+.007),Vector3(h_arrow,-s*.25,0.),Y*.139,BONE,F.PAINT)
		else:
			k.face(Vector3(x,h*.467,.232),Vector3(.362,.407*s,0.),Y*.222,LIGHT)
			k.face(Vector3(x,h*.364,.232),Vector3(.362,-.407*s,0.),Y*.222,LIGHT)
	k.box(Vector3(0,h+.289,.209),Vector3(w+1.713,.886,1.121),INK,F.STEEL,.076)
	# The main shutter already carries its route code on the moving leaf.
	if number.is_empty():
		k.face(Vector3(0.,h+.311,.779),X*(w*.88),Y*.413,STEEL,F.GRILLE)
	else:
		k.face(Vector3(-w*.367,h+.321,.783),X*(w*.216),Y*.731,stripe)
		k.text(number,Vector3(-w*.367,h+.316,.791),.449,BONE,w*.18)
		k.face(Vector3(w*.103,h+.311,.779),X*(w*.6),Y*.413,STEEL,F.GRILLE)
	k.box(Vector3(0,h+.732,.614),Vector3(w+2.,.174,.717),TIN)
	_box_switch(Vector3(w*.5+.654,1.31,.529))
	if deck%2:
		k.box(Vector3(0.,.022,.361),Vector3(w,.041,.509),INK)
		k.face(Vector3(0.,.044,.543),X*(w-.12),-Z*.139,TIN,F.RIB)
		k.layer=k.fine
		for s in [-1.,1.]:
			for n in 3:
				k.face(Vector3(s*(w*.5+.437),h+.422-.103*n,.776),X*.311,Y*.039,TIN if n>0 else accent)
			k.box(Vector3(s*w*.45,h-.129,.312),Vector3(.379,.194,.426),STEEL)
			k.face(Vector3(s*w*.45,h-.121,.527),X*.172,Y*.057,GREEN if after else WARM,F.LIT)
		k.layer=k.structure
	for sign_side in [-1.,1.]:
		_lamp(Vector3(sign_side*w*.212,h-.155,.63),1.236,lamp)
	k.pop()

func _pots(wall_z:float,x:float)->void:
	k.push(Vector3(x,0,wall_z))
	for i in range(2):
		k.push(Vector3(i*.73,0.,i*.384))
		k.cylinder(Vector3(0,.488,0),.339,.975,k.swap("98583a","588588"),10)
		for height in [.061,.773,.901]:
			k.cylinder(Vector3(0,height,0),.35,.052,DARK_C,10)
		k.pop()
	k.pop()

const DARK_C:="223039"
