## North terminal plant. The coarse mesh defines the mass and the contact
## surface. Covers, couplings and other small parts use a shorter draw range.
extends RefCounted
const K=preload("res://crossing/roofs_mesh.gd")
const Route=preload("res://crossing/roofs_path.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BASE:=Color("262a29")
const DIM:=Color("323532")
const RUBBER:=Color("16181a")
const RAIL:=Color("505652")
const INNER:=Color("454a4a")
const IVORY:=Color("bcbeb1")
const EDGE:=Color("a49f98")
const PEWTER:=Color("777770")
const COPPER:=Color("844f3e")
const OXIDE:=Color("984238")
const ORANGE:=Color("b59566")
const ICE:=Color("bdcec3")
const PALE:=Color("adaf9e")
const GLASS:=Color("465348")
const JACKETS:=[Color("435a47"),Color("7c6c4e"),Color("425451"),Color("814338")]
const SKINS:=[Color("7f9489"),Color("948e7c"),Color("8c9c96"),Color("75796d")]
const STEPS:=[14,18,24,32]
var quality:int

func _init(detail:int):
	quality=detail

func make(k:K,fine:K,s:Route.Surface)->void:
	k.fixture=s.id
	fine.fixture=s.id
	match s.type:
		Route.CABINET:_cooler(k,fine,s)
		Route.TANK:_reservoir(k,fine,s)
		Route.CRATE:_freight(k,fine,s)
		Route.DUCT:_duct(k,fine,s)

func _skid(k:K,base:Vector3,w:float,d:float)->void:
	k.box(base+Y*.037,Vector3(w+.075,.074,d+.074),RUBBER,K.RUBBER)
	k.box(base+Y*.098,Vector3(w-.026,.071,d-.024),RAIL)
	for side:float in [-1.,1.]:
		k.box(base+X*side*(w-.22)*.5+Y*.139,Vector3(.17,.115,d),BASE)

func _cooler(k:K,f:K,s:Route.Surface)->void:
	var w:=s.width
	var d:=s.depth
	var h:=s.top-s.bottom
	var top:=s.center
	var base:=top-Y*h
	var shell:Color=SKINS[Route.sector(s.id)%4]
	var units:=maxi(1,roundi(d/w))
	var height:=h-.447
	_skid(k,base,w,d)
	k.rimmed(base+Y*(h*.5+.036),Vector3(w-.172,h-.228,d-.18),shell,.05,K.TIN)
	k.box(top-Y*.198,Vector3(w-.045,.139,d-.044),DIM)
	k.rimmed(top-Y*.086,Vector3(w,.17,d),shell.lightened(.095),.038)
	for i in units:
		var center:=top+Z*d*((i+.5)/units-.5)
		var radius:=minf(w,d/units)*.403
		_impeller(k,f,center,radius,i)
		if i>0:
			k.tile(center+Y*.01+Z*d*.5/units,X*(w-.133),-Z*.033,RAIL)
		for side:float in [-1.,1.]:
			var half:=side*(w*.5-.079)
			var wall:=center-Y*(h*.5+.035)+X*half
			var out:=X*side
			var along:=-Z*side
			var breadth:=d/units-.23
			var coil:=wall+out*.023
			k.tile(wall,along*(breadth+.077),Y*height,DIM,K.RUBBER)
			k.tile(coil,along*breadth,Y*(height-.11),INNER,K.INTAKE,ceili(height*18.))
			for face:float in [-1.,1.]:
				k.box(wall+Z*face*(breadth+.063)*.5+out*.019,Vector3(.115,height+.06,.077),PEWTER)
				k.box(wall+Y*face*(height-.041)*.5+out*.023,Vector3(.114,.091,breadth+.047),shell)
			if quality>0:
				f.box(coil+out*.031,Vector3(.057,height-.107,.064),RAIL)
				for j in 4:
					var cap:=coil+Y*(height-.118)*(float(j+1)/5.-.5)+out*.034
					f.tile(cap,along*breadth,Y*.023-out*.027,PEWTER,K.METAL)
				var lockout:=coil+along*(breadth*.5-.227)+Y*(height*.5-.224)+out*.036
				f.tile(lockout,along*.237,Y*.161,ORANGE,K.PAINT)
				f.print_tag(lockout+out*.006,along*.212,Y*.109,"危险",IVORY)
	for side:float in [-1.,1.]:
		var out:=Z*side
		var across:=X*side
		var face:=base+out*(d*.5-.071)+Y*(h*.5-.025)
		var air:=face-across*w*.133
		k.tile(face,across*(w-.171),Y*height,BASE,K.METAL)
		k.tile(air+out*.018,across*(w*.562),Y*(height-.118),RAIL,K.INTAKE,ceili(height*12.))
		for dx:float in [-1.,1.]:
			k.box(face+X*dx*(w-.174)*.5,Vector3(.099,height+.143,.131),RAIL)
			k.box(face+X*dx*(w-.087)*.5+Y*(.32-h*.5),Vector3(.099,.31,.144),PEWTER)
			k.tile(face+X*dx*(w-.091)*.5+out*.077+Y*(.326-h*.5),across*.072,Y*.182,ORANGE,K.PAINT)
		var service:=face+across*w*.282+out*.024
		k.box(service,Vector3(w*.255,height-.069,.061),K.MID)
		k.tile(service+out*.035,across*w*.244,Y*(height-.094),shell,K.RIVETED)
		var display:=service+out*.048+Y*height*.203
		k.tile(display,across*w*.197,Y*(height*.26),DIM,K.PLATE)
		k.tile(display+out*.013+Y*.034,across*w*.135,Y*.042,ICE,K.GLOW)
		var sign_at:=air+out*.063-Y*(height*.294)
		k.box(sign_at,Vector3(w*.435,.199,.061),DIM)
		k.print_tag(sign_at+out*.036,across*w*.315,Y*.136,"0.72 MPa",IVORY)
		var light:=face+Y*(h*.5-.119)+out*.081
		k.box(light,Vector3(w*.61,.103,.12),BASE)
		k.tile(light+out*.066-Y*.007,across*w*.523,Y*.039,ICE,K.GLOW)
		if quality>0:
			f.tile(display-Y*.063+out*.014,across*.086,Y*.025,ORANGE,K.GLOW)
			f.box(service-across*w*.079+out*.054-Y*.077,Vector3(.046,.231,.048),DIM)
			for row in 5:
				var louver:=air+Y*(row-2)*height*.153+out*.056
				f.tile(louver,across*w*.554,Y*.038-out*.067,PEWTER,K.METAL)
			for j in 2:
				var jack:=service+across*(j-.5)*.143-Y*(height*.292)+out*.067
				f.pipe(jack-out*.04,jack+out*.026,.061,RAIL,K.METAL,6)
				var q:=jack+out*.051
				f.conduit([jack,q,q-Y*.101,q-Y*.204+across*.042,q-Y*.343+across*.033,Vector3(q.x,base.y+.108,q.z)-out*.12],.023,COPPER if j else RUBBER,K.METAL,5)

func _impeller(k:K,f:K,at:Vector3,r:float,index:int)->void:
	var sides:int=STEPS[quality]
	k.tile(at+Y*.007,X*(r*2.),-Z*(r*2.),PEWTER,K.AIR,index)
	k.hoop(at+Y*.013,r*.951,.057,BASE,K.RUBBER,sides)
	k.hoop(at+Y*.022,r*1.043,r*.095,RAIL,K.METAL,sides)
	if quality==0:return
	f.barrel(at+Y*.029,Y,r*.151,.041,PEWTER,K.METAL,10,r*.12)
	f.barrel(at+Y*.018,Y,r*1.039,.033,PEWTER,K.STAINLESS,sides,r*.992,false)
	for j in 3:
		var dir:=X.rotated(Y,PI*j/3.)
		f.beam(at+Y*.036-dir*r*.977,at+Y*.036+dir*r*.977,.021,.016,RAIL)
	if quality>=2:
		for j in 6:
			var b:=at+Y*.033+X.rotated(Y,TAU*j/6.)*r
			f.tile(b,X*.048,-Z*.048,EDGE,K.METAL)

func _reservoir(k:K,f:K,s:Route.Surface)->void:
	var top:=s.center
	var h:=s.top-s.bottom
	var r:=s.width*.5
	var base:=top-Y*h
	var steps:int=STEPS[quality]+4
	var skin:=Color("6e7264") if s.id%2 else Color("7a776e")
	var stripe:=Color("903932") if s.id in [0,4,13,23] else Color("587264")
	# Rolled shoulders and a low plinth keep the working diameter aligned
	# with the motor's circular support and its camera boom.
	k.barrel(base+Y*.082,Y,r+.019,.164,BASE,K.METAL,steps,r-.009)
	k.barrel(base+Y*.221,Y,r-.09,.142,PEWTER,K.STAINLESS,steps,r-.023,false)
	k.barrel(base+Y*.131,Y,r+.024,.033,RAIL,K.STAINLESS,steps,-1.,false)
	if quality>0:
		for j in 8:
			var foot:=Z.rotated(Y,TAU*j/8.)
			var brace:=base+foot*(r+.029)
			f.box(brace+Y*.079,Vector3(.217,.146,.108),RAIL,K.METAL,Basis(Y,TAU*j/8.))
			f.tile(brace+foot*.056+Y*.087,Y.cross(foot)*.178,Y*.101,PEWTER,K.RIVETED)
	k.barrel(base+Y*(h*.5+.052),Y,r-.023,h-.448,skin,K.STAINLESS,steps,-1.,false)
	k.barrel(top-Y*.139,Y,r-.023,.098,PEWTER,K.STAINLESS,steps,r-.126,false)
	k.barrel(top-Y*.047,Y,r-.096,.094,RAIL,K.METAL,steps,r-.135)
	for y:float in [.29,h*.402,h*.779,h-.174]:
		k.barrel(base+Y*y,Y,r+.006,.07,DIM,K.METAL,steps,-1.,false)
		if quality>0:
			f.barrel(base+Y*(y+.013),Y,r+.009,.026,EDGE,K.STAINLESS,steps,-1.,false)
	k.barrel(base+Y*h*.71,Y,r-.014,.32,stripe,K.PAINT,steps,-1.,false)
	k.barrel(base+Y*(h*.71-.217),Y,r-.013,.047,IVORY,K.PAINT,steps,-1.,false)
	k.hoop(top+Y*.009,r-.191,.067,EDGE,K.METAL,steps)
	k.barrel(top+Y*.013,Y,.489,.032,BASE,K.METAL,steps)
	k.barrel(top+Y*.041,Y,.449,.042,PEWTER,K.STAINLESS,steps,.406)
	k.print_tag(top+Y*.069,X*.48,-Z*.217,"R2",PALE)
	var ladder_direction:=Z.rotated(Y,-.443)
	var ladder_width:=Y.cross(ladder_direction)
	var ladder:=base+ladder_direction*(r+.031)
	for dx:float in [-.228,.228]:
		var rail:=ladder+ladder_width*dx
		k.beam(rail+Y*.168,rail+Y*(h-.013),.051,.061,RAIL)
		if quality>0:
			for y:float in [.315,h*.402,h*.779,h-.201]:
				f.beam(rail+Y*y-ladder_direction*.125,rail+Y*y,.064,.072,PEWTER)
			f.beam(rail+Y*(h-.816),rail+Y*(h-.198),.058,.067,ORANGE,K.PAINT)
	var count:=floori((h-.274)/.31)
	for j in count:
		var rung:=ladder+Y*(.247+j*(h-.448)/(count-1))+ladder_direction*.016
		k.beam(rung-ladder_width*.24,rung+ladder_width*.24,.041,.045,EDGE)
	# Service markings sit clear of the ladder on a tangential bracket.
	var out:=Z.rotated(Y,.248)
	var across:=Y.cross(out)
	var mount:=Basis(across,Y,out)
	var notice:=base+out*(r+.028)+Y*(h*.573)
	k.box(notice,Vector3(.946,.368,.061),BASE,K.METAL,mount)
	k.print_tag(notice+out*.036,across*.772,Y*.192,"0.72 MPa",IVORY)
	k.box(notice+Y*.215,Vector3(.522,.091,.129),RAIL,K.METAL,mount)
	k.tile(notice+Y*.214+out*.067,across*.377,Y*.041,ICE,K.GLOW)
	for side:float in [-1.,1.]:
		var weld:=notice+across*side*.407
		k.beam(weld,weld-out*.176,.058,.26,RAIL)
	var riser:=Z.rotated(Y,1.21)
	var manifold:=base+riser*(r+.018)
	k.pipe(manifold+Y*.338,manifold+Y*(h-.251),.067,COPPER,K.STAINLESS,7)
	if quality==0:return
	for y:float in [.377,h*.402,h*.779,h-.306]:
		f.barrel(manifold+Y*y,Y,.095,.084,RAIL,K.METAL,8)
	var panel:=base+out*(r+.061)+Y*1.211
	f.box(panel-out*.051,Vector3(.648,.478,.092),RAIL,K.METAL,mount)
	f.barrel(panel+out*.019,out,.16,.07,DIM,K.METAL,18)
	f.barrel(panel+out*.061,out,.154,.02,EDGE,K.STAINLESS,18,.146)
	f.dial(panel+out*.076,across*.137,Y*.137,K.LENS)
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			var screw:=panel+out*.012+across*sx*.267+Y*sy*.183
			f.dial(screw,across*.018,Y*.018,K.STAINLESS,6)
	f.print_tag(panel-Y*.193+out*.012,across*.37,Y*.066,"0.72 MPa",IVORY)
	f.pipe(panel-Y*.23,panel-Y*.704,.059,EDGE,K.STAINLESS,7,false)
	var elbow:=panel-Y*.61
	f.barrel(elbow,out,.096,.11,RAIL,K.STAINLESS,9)
	f.barrel(elbow+out*.073,out,.064,.088,OXIDE,K.PAINT,8)
	var stick:=elbow+out*.136
	f.beam(stick-across*.183,stick+across*.183,.039,.041,OXIDE,K.PAINT)
	var sight_dir:=Z.rotated(Y,.849)
	var sight_x:=Y.cross(sight_dir)
	var sight:=base+sight_dir*(r+.021)+Y*h*.47
	f.tile(sight,sight_x*.173,Y*h*.573,BASE,K.RUBBER)
	f.tile(sight+sight_dir*.015,sight_x*.062,Y*h*.549,GLASS,K.METAL)
	f.tile(sight+sight_dir*.019-Y*h*.09,sight_x*.057,Y*h*.358,ICE,K.PAINT)
	for j in 15:
		f.tile(sight+sight_dir*.024+Y*(j-7)*h*.036+sight_x*.048,sight_x*(.092 if j%3==0 else .041),Y*.022,IVORY,K.PAINT)
	if quality<2:return
	for j in 8:
		var bolt:=top+X.rotated(Y,PI*j*.25)*.36+Y*.067
		f.barrel(bolt,Y,.031,.023,RAIL,K.METAL,6)
	for side:float in [-1.,1.]:
		var hook:=top+X*side*.279+Y*.071
		f.conduit([hook-Z*.104-Y*.023,hook-Z*.104+Y*.02,hook+Z*.104+Y*.02,hook+Z*.104-Y*.023],.018,DIM,K.METAL,5)

func _duct(k:K,f:K,s:Route.Surface)->void:
	var top:=s.center
	var w:=s.width
	var d:=s.depth
	var h:=s.top-s.bottom
	var mid:=top-Y*(h*.5-.059)
	var base:=top-Y*h
	_skid(k,base,w,d)
	k.rimmed(mid-Y*.015,Vector3(w-.079,h-.131,d-.046),PEWTER,.067,K.TIN)
	var seams:=maxi(1,roundi(d/1.091))
	for i in seams+1:
		var rib:=mid+Z*(d-.111)*(float(i)/seams-.5)
		k.rimmed(rib-Y*.011,Vector3(w,h-.098,.079),RAIL,.044,K.METAL)
		if quality>0:
			f.tile(rib+Y*(h*.5-.052),X*(w-.123),-Z*.026,EDGE,K.METAL)
	for side:float in [-1.,1.]:
		var end:=mid+Z*side*(d*.5+.002)
		k.tile(end,X*side*(w-.123),Y*(h-.161),BASE,K.METAL)
		k.tile(end+Z*side*.007,X*side*(w-.211),Y*(h-.219),INNER,K.INTAKE,9.)
		for sign_x:float in [-1.,1.]:
			var post:=end+Z*side*.014+X*sign_x*w*.294
			k.box(post,Vector3(.056,h-.191,.053),PEWTER)
		if quality>0:
			for row in 3:
				var blade:=end+Z*side*.022+Y*(row-1)*(h-.224)*.26
				f.tile(blade,X*side*(w-.206),Y*.014-Z*side*.044,EDGE,K.METAL)
		if quality>0:
			var run:=mid+X*side*(w*.5-.029)
			f.tile(run,-Z*side*(d-.151),Y*.036,EDGE,K.METAL)
			for i in seams:
				var cover:=run+Z*d*((float(i)+.5)/seams-.5)
				f.tile(cover,-Z*side*(d/seams-.159),Y*(h-.267),PEWTER,K.RIVETED)
	var panel:=top+Y*.014+Z*(d-.128)*(.5-.5/seams)
	k.rimmed(panel,Vector3(minf(w*.69,1.38),.054,.681),RAIL,.013)
	k.tile(panel+Y*.033,X*minf(w*.55,1.28),-Z*.53,DIM,K.INTAKE,11.)
	k.print_tag(panel+Y*.042,X*.41,-Z*.168,"R2",PALE)
	if quality>0 and seams>1:
		for i in range(1,seams):
			var center:=top+Z*(d-.111)*(.5-(i+.5)/seams)+Y*.012
			var spine:=X*(w-.207)*.5
			var corner:=Z*(d/seams-.156)*.5
			for side:float in [-1.,1.]:
				f.beam(center-spine+side*corner,center+spine-side*corner,.023,.014,EDGE)
	for side:float in [-1.,1.]:
		k.tile(panel+Y*.051+Z*side*.283,X*.59,-Z*.044,ORANGE,K.PAINT)

func _freight(k:K,f:K,s:Route.Surface)->void:
	var w:=s.width
	var d:=s.depth
	var h:=s.top-s.bottom
	var top:=s.center
	var at:=top-Y*h
	var center:=at+Y*(.5*h+.052)
	var covered:=s.id in [0,4,7,13,19,22,24]
	var skin:Color=JACKETS[s.id%4] if covered else Color("606953")
	var body:=Color("4c5042") if not covered else Color("615440")
	var straps:=Color("a89673") if covered and s.id%2==0 else RUBBER
	k.box(at+Y*.054,Vector3(w,.098,d),BASE,K.RUBBER)
	k.rimmed(center,Vector3(w-.047,h-.117,d-.049),body,.07,K.CONCRETE)
	k.rimmed(top-Y*.132,Vector3(w,.264,d),skin,.061,K.CANVAS if covered else K.METAL)
	for side:float in [-1.,1.]:
		var end:=center+Z*side*(d*.5-.013)
		k.tile(end,X*side*(w-.111),Y*(h-.289),body,K.RIVETED)
		var flank:=center+X*side*(w*.5-.014)
		k.tile(flank,-Z*side*(d-.133),Y*(h-.317),body,K.RIVETED)
		k.box(flank-Y*.079+X*side*.027,Vector3(.071,.139,d*.315),BASE,K.RUBBER)
		k.box(flank-Y*.066+X*side*.061,Vector3(.044,.044,d*.264),PEWTER)
		for x:float in [-1.,1.]:
			var clip:=at+X*x*(w-.163)*.5+Z*side*(d-.127)*.5
			k.box(clip+Y*.147,Vector3(.19,.244,.182),DIM)
	if covered:
		_skirt(k,top,w,d,h,skin,s.id)
	else:
		for i in 3:
			var stiff:=top+Z*(i-1)*d*.285
			k.box(stiff+Y*.012,Vector3(w-.16,.046,.072),body)
	for side:float in [-1.,1.]:
		var strap:=center+X*side*w*.32
		k.box(strap,Vector3(.086,h-.06,d+.102),straps,K.CANVAS)
		var latch:=strap+Z*(d*.5+.057)+Y*.016
		k.rimmed(latch,Vector3(.141,.195,.056),RAIL,.02)
		k.tile(latch+Z*.032,X*.096,Y*.083,RUBBER,K.RUBBER)
		k.box(latch+Z*.041+Y*.006,Vector3(.116,.03,.041),EDGE)
		if quality>0:
			var loop:=latch-Y*.089
			f.strip([loop,loop-Y*.116+Z*.063,loop-Y*.183+Z*.058,loop-Y*.23+Z*.016],-X*.074,straps,K.CANVAS)
			var band:=top+X*side*w*.32
			f.tile(band+Y*.028,X*.014,-Z*(d-.135),EDGE,K.METAL)
			if quality>=2 and covered:
				for sign_z:float in [-1.,1.]:
					var eyelet:=center+X*side*w*.443+Z*sign_z*(d*.5+.042)+Y*h*.137
					f.barrel(eyelet,Z,.032,.027,EDGE,K.METAL,7)
					f.barrel(eyelet+Z*sign_z*.015,Z,.014,.013,BASE,K.RUBBER,6)
					var edge:=eyelet+Z*sign_z*.016
					f.conduit([edge,edge+X*side*.033-Y*.126,edge+X*side*.024-Y*.19,at+X*side*w*.417+Z*sign_z*d*.471+Y*.139],.013,IVORY,K.CANVAS,4)
	var label:=center+Z*(d*.5+.056)-Y*.046
	k.tile(label,X*.536,Y*.25,Color("c2bda6"),K.PAINT)
	k.print_tag(label+Z*.005+Y*.032,X*.486,Y*.103,"KGTU 824391",IVORY)
	k.tile(label+Z*.009-Y*.071,X*.382,Y*.056,DIM,K.RIBS)
	var corner:=top+Y*.04-Z*d*.217
	k.print_tag(corner,X*minf(.788,w*.433),-Z*.161,"B07-32",PALE)
	if quality>0 and s.id in [0,7,20,24]:
		_manifest(f,top+Y*.049+Z*d*.117)

## Overlapping, triangular skirt pleats sit below the two tie-down straps.
func _skirt(k:K,top:Vector3,w:float,d:float,h:float,skin:Color,id:int)->void:
	var folds:=6+quality*3
	for side in 4:
		var out:=Z.rotated(Y,side*PI*.5)
		var across:=Y.cross(out)
		var width:=w if side%2==0 else d
		var depth:=d if side%2==0 else w
		var rim:=top+out*depth*.5
		var previous:=Vector3.ZERO
		var hem:=Vector3.ZERO
		for i in folds+1:
			var u:=float(i)/folds
			var t:=u-.5
			var wave:=sin(u*19.83+.723*side+float(id))
			var corner:=absf(t)>.49
			var high:=rim+across*t*width-Y*.091+out*(.006 if corner else .016+.011*wave)
			var drop:=h*(.448+.055*wave)
			var low:=rim+across*(t*width+.025*wave)+out*(.014+.019*absf(wave))-Y*drop
			if corner:low=rim+across*t*(width+.05)+out*.025-Y*h*.503
			if i:
				k.triangle(hem,low,high,skin.darkened(.055),K.CANVAS)
				k.triangle(hem,high,previous,skin,K.CANVAS)
				if quality>0:
					var a:=hem+out*.005
					var b:=low+out*.005
					k.quad(a,b,b+Y*.024,a+Y*.024,skin.lightened(.124),K.CANVAS)
			previous=high
			hem=low

func _manifest(k:K,where:Vector3)->void:
	var u:=X.rotated(Y,.163)
	var v:=-Z.rotated(Y,.163)
	k.tile(where,u*.286,v*.386,DIM,K.RUBBER)
	k.tile(where+Y*.005,u*.242,v*.335,Color("b6b6a2"),K.PAINT)
	k.print_tag(where+Y*.014+v*.093,u*.171,v*.043,"值班记录",IVORY)
	k.tile(where+Y*.013+v*.153,u*.146,v*.046,EDGE,K.METAL)
	for j in 5:
		k.tile(where+Y*.015-v*(.031*j-.016),u*.185,v*.009,RAIL,K.PAINT)
	k.tile(where+Y*.018+u*.063-v*.117,u*.058,v*.061,OXIDE,K.PAINT)
