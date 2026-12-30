## Adjacent halls seen through two open bays of the perimeter wall.
## Local X follows the gallery and -Z runs away from the active deck.
extends "res://world/dressing.gd"

const WIDTH:=11.88
const HALF:=WIDTH*.5
const STAINLESS:="888f87"
const IRON:="535c56"
const OIL:="181c1c"
const GLASS:="273d3f"
const SIPHON:="678281"

# The old feed wall stays in front of the grated drains and catwalk.
# Pairs of openings line up with the unobstructed sightline at each bend.
static func first(deck_id:int,side:float)->int:
	match deck_id:
		1:return 3 if side>0. else 4
		3:return 1 if side>0. else 4
		_:return 1 if side>0. else 4

static func in_bay(deck_id:int,side:float,slot:int)->bool:
	var start:=first(deck_id,side)
	return slot==start or slot==start+1

# A low partition marks the same fender and reinforces the closed perimeter.
func wall(kit:K,deck_id:int,side:float,long:float,height:float,surface:String,band:String,pitch:float)->void:
	k=kit
	deck=deck_id
	stripe=band
	var x:=(first(deck,side)-2.5)*pitch
	var high:=7.25 if deck==5 else 7.512
	var low:=.862 if deck==5 else 1.025
	var kind:=F.TILE if deck==5 else F.CAST
	for sign_x:float in [-1.,1.]:
		var span:=.5*long-HALF-sign_x*x
		var dx:=sign_x*(long-span)*.5
		k.box(Vector3(dx,height*.5,-.406),Vector3(span,height,.848),surface,kind)
		k.face(Vector3(dx,1.45,.034),X*span,Y*.72,band)
		k.face(Vector3(dx,2.04,.034),X*span,Y*.064,LIGHT)
	k.push(X*x)
	k.box(Vector3(0.,low*.5,-.406),Vector3(WIDTH,low,.848),surface,kind)
	k.box(Vector3(0.,(high+height)*.5,-.406),Vector3(WIDTH,height-high,.848),surface,kind)
	k.box(Vector3(0.,low,.052),Vector3(WIDTH,.146,.418),STAINLESS,F.INOX)
	k.face(Vector3(0.,low-.176,.029),X*WIDTH,Y*.131,band,F.ENAMEL)
	for sign_x:float in [-1.,1.]:
		k.box(Vector3(sign_x*(HALF-.083),high*.5,-.183),Vector3(.31,high,.536),INK)
	k.layer=k.background
	match deck:
		1:_shipping(side)
		3:_well(side)
		5:_operations(side)
	k.pop()
	k.layer=k.structure

# Paint a diffuse gradient across a distant opening. Only one quad, with
# edge colours interpolated by the existing facade shader.
func _fade(at:Vector3,u:Vector3,v:Vector3,lo:String,hi:String,kind:=F.FAIR)->void:
	k.face(at,u,v,lo,kind)
	var top:=k.shade(hi,kind)
	k.layer.colors[-2]=top
	k.layer.colors[-1]=top

func _rail(at:Vector3,span:float,tint:String)->void:
	k.push(at)
	k.box(Y*.521,Vector3(span,.044,.047),IRON)
	k.box(Y*1.031,Vector3(span,.083,.078),tint,F.ENAMEL)
	var count:=ceili(span/2.)
	for j in count+1:
		var point:=X*span*(float(j)/count-.5)
		k.face(point+Y*.515,X*.076,Y*1.03,tint,F.ENAMEL)
		k.layer=k.fine
		k.box(point+Y*.512,Vector3(.067,1.018,.063),IRON)
		k.layer=k.background
	k.pop()

# Visible setbacks at each side of the opening extend into the adjoining
# building, wider than the two structural bays of the wall.
func _reveal(depth:float,span:float,roof:float,sky:String,soffit:String)->void:
	_fade(Vector3(0.,roof*.5,-depth),X*span,Y*roof,"2b3332",sky)
	_fade(Vector3(0.,roof,-depth*.5),X*span,Z*depth,soffit,"292d29",F.RIB)
	for sign_x:float in [-1.,1.]:
		var dx:=sign_x*span*.5
		_fade(Vector3(dx,roof*.5,-depth*.5),Z*depth*sign_x,Y*roof,"202423",soffit,F.CAST)
		for j in 3:
			var point:=Vector3(dx-sign_x*.073,roof*.5,-depth*(.17+j*.314))
			k.box(point,Vector3(.235,roof,.42),STEEL)
			k.face(point-X*.121*sign_x,Z*.18*sign_x,Y*(roof*.42),"b7b9a4",F.LIT)
		k.face(Vector3(sign_x*(HALF+span*.5)*.5,roof*.5,-.824),-X*(span*.5-HALF),Y*roof,INK,F.CAST)

# Pallet cross-feed. The running rails carry on into a second loading hall.
# Warehouse shutters are up here. The fixed side gates stay on the deck.
func _shipping(side:float)->void:
	_reveal(17.7,25.,10.35,"6d7467","666563")
	_fade(Vector3(0.,.11,-8.85),X*25.,-Z*17.7,"313430","696458",F.CAST)
	_rail(Vector3(0.,1.031,.113),WIDTH,"ab9263")
	for s:float in [-1.,1.]:
		k.box(Vector3(s*2.985,4.261,.111),Vector3(5.15,.453,.506),INK,F.ENAMEL)
		k.face(Vector3(s*2.985,4.245,.368),X*4.528,Y*.116,"c5b386",F.CAUTION)
		k.face(Vector3(s*2.985,4.023,.136),X*4.603,Z*.22,"e8d5ab",F.LIT)
		k.box(Vector3(s*1.196,.132,-8.9),Vector3(.165,.046,17.493),TIN,F.INOX)
		k.face(Vector3(s*1.714,.137,-8.9),X*.107,-Z*17.45,GOLD,F.PAINT)
		for j in 3:
			var c:=Vector3(s*6.71,.0,-3.74-j*5.79)
			k.box(c+Y*5.14,Vector3(.697,10.29,.688),STEEL)
			k.face(c+Y*1.171+Z*.347,X*.63,Y*2.132,GOLD,F.CAUTION)
			if s<.0:continue
			k.box(Vector3(0.,8.152,c.z),Vector3(19.939,.527,.416),IRON,F.ENAMEL)
			k.face(Vector3(0.,7.875,c.z),X*10.862,Z*.364,"daccae",F.LIT)
			for a:float in [-1.,1.]:
				k.beam(Vector3(a*6.71,6.63,c.z),Vector3(a*4.957,8.025,c.z),.22,.32,IRON)
				k.face(Vector3(a*3.792,8.172,c.z+.218),X*4.042,Y*.119,"dacbad",F.LIT)
	# Light from the covered freight bridge. Pillars and hooks are in front
	# of the distant facade, giving parallax along the whole cross-aisle.
	for j in 6:
		var c:=Vector3((j-2.5)*3.89,4.851,-17.68)
		_fade(c,X*3.745,Y*6.612,"555d58","afa790" if side<0. else "afa993",F.LIT)
		k.face(c+Y*.431+Z*.033,X*3.873,Y*.122,STEEL)
		k.face(c+Y*2.264+Z*.036,X*3.873,Y*.221,STEEL)
	k.box(Vector3(.0,3.432,-13.581),Vector3(24.63,.347,2.477),STEEL,F.ENAMEL)
	_rail(Vector3(.0,3.586,-12.381),24.48,STAINLESS)
	for j in 2:
		var s:=1. if j else -1.
		var point:=Vector3(s*3.757,1.361,-9.+s*side*1.507)
		k.box(point,Vector3(3.286,2.503,4.91),"713e34" if s==side else "485e55",F.RIB)
		k.face(point+Z*2.463,X*2.973,Y*2.219,"5c665f" if s==side else "32483e",F.ROLLER)
		for edge:float in [-1.,1.]:
			k.box(point+Vector3(edge*1.233,0.,2.489),Vector3(.085,2.49,.114),TIN,F.INOX)
	# Front shelf stops at a break in the guide rail. The sprung hook
	# supports a covered load at the other end of the same runway.
	k.push(Vector3(.453*side,.0,-5.878))
	k.box(Y*7.203,Vector3(14.415,.783,1.074),"854537",F.ENAMEL)
	k.face(Y*7.362+Z*.543,X*12.727,Y*.092,GOLD,F.CAUTION)
	k.box(Y*6.819,Vector3(2.916,.861,1.406),INK)
	k.face(Y*6.885+Z*.708,X*2.481,Y*.125,"d4c39e",F.LIT)
	k.box(Y*3.892,Vector3(3.231,.239,1.509),"ae8a4f",F.ENAMEL)
	k.face(Y*3.874+Z*.763,X*3.083,Y*.133,GOLD,F.CAUTION)
	k.box(Y*2.611,Vector3(2.947,2.243,1.93),"96856c",F.RIB)
	k.face(Y*2.826+Z*.973,X*1.418,Y*.519,"c9bfaa",F.PAINT)
	k.text("A07" if side>0. else "B07",Y*2.837+Z*.981,.331,INK,1.136)
	for s:float in [-1.,1.]:
		k.beam(Vector3(.953*s,6.46,.352),Vector3(1.295*s,3.95,.376),.06,.056,INK)
		k.box(Vector3(1.073*s,2.651,.0),Vector3(.136,2.424,2.013),INK,F.RUBBER)
		k.layer=k.fine
		k.beam(Vector3(.953*s,6.46,-.363),Vector3(1.295*s,3.95,-.376),.06,.056,INK)
		k.box(Vector3(.0,1.516,.73*s),Vector3(3.02,.186,.319),INK)
		k.face(Vector3(1.073*s,2.334,1.011),X*.132,Y*.185,TIN,F.INOX)
		k.layer=k.background
	k.pop()

# Open wet well, with a transverse valve deck and a deep return channel.
# Keep the water outside the floor plane and the inner rail behind the sill.
func _well(side:float)->void:
	_reveal(18.8,25.8,13.82,"838478","64635d")
	k.face(Vector3(.0,-.973,-18.793),X*25.82,Y*2.013,"253738",F.CAST)
	for s:float in [-1.,1.]:
		k.face(Vector3(12.897*s,-.973,-9.346),Z*18.911*s,Y*2.052,"253738",F.CAST)
	k.face(Vector3(.0,-1.61,-11.6),X*25.8,-Z*14.39,"234b4b",F.SEA)
	k.box(Vector3(0.,-.423,-2.191),Vector3(25.8,1.037,4.483),IRON,F.CAST)
	_rail(Vector3(0.,1.026,.075),WIDTH,GOLD)
	k.box(Vector3(.0,4.474,-13.331),Vector3(25.667,.387,2.773),STEEL,F.GRILLE)
	k.face(Vector3(.0,4.447,-11.927),X*25.441,Y*.107,STAINLESS,F.INOX)
	_rail(Vector3(.0,4.667,-12.051),25.517,STAINLESS)
	for j in 5:
		var p:=Vector3((j-2)*4.797,.0,-18.648)
		_fade(p+Y*6.472,X*4.184,Y*10.286,"34423e","97a194",F.LIT)
		k.face(p+Y*7.045+Z*.017,X*4.225,Y*.165,INK)
		k.face(p+Y*10.237+Z*.019,X*4.221,Y*.127,INK)
		k.box(p+X*2.384+Y*6.224,Vector3(.378,12.557,.781),IRON,F.CAST)
	# Pair of intake bells. A painted return stripe repeats at the large
	# head inside the S bend. Short elbows disappear into the service wall.
	for s:float in [-1.,1.]:
		var h:=5.817+side*s*.583
		var stem:=Vector3(3.419*s,.0,-7.825+s*side*1.24)
		var metal:=SIPHON if side*s<.0 else "72433b"
		k.push(stem)
		k.tube(-Y*1.851,Y*h,.837,metal,12,F.INOX,false)
		k.tube(Y*.084,Y*1.07,1.435,IRON,12,F.ENAMEL,false,.838)
		k.bend(Vector3(s*1.717,h,.0),-s*X,Y,1.717,.837,metal,4,10,F.INOX)
		var end:=Vector3(s*1.717,h+1.717,.0)
		k.tube(end,end+s*X*8.,.837,metal,12,F.INOX,false)
		for y:float in [1.107,4.53]:
			k.tube(Y*(y-.144),Y*(y+.144),.96,INK,12,F.ENAMEL,false)
		k.tube(Y*2.611,Y*3.089,.852,STAINLESS,12,F.ENAMEL,false)
		k.layer=k.fine
		for j in 5:
			var y:=1.473+.244*j
			k.face(Vector3(.0,y,.841),X*(.367 if j%2==0 else .195),Y*.056,LIGHT,F.PAINT)
		k.box(Vector3(-s*1.226,2.283,.188),Vector3(.179,7.691,.168),IRON,F.INOX)
		k.box(Vector3(-s*.687,1.182,.136),Vector3(1.334,.116,.184),IRON)
		k.layer=k.background
		k.pop()
		var x:=s*4.942
		k.box(Vector3(x,1.313,-4.921),Vector3(.309,6.069,.428),STEEL)
		k.box(Vector3(x,4.26,-5.26),Vector3(1.921,.228,3.552),IRON,F.GRILLE)
		k.face(Vector3(x,4.385,-3.691),X*1.691,Y*.117,"e1d8b7",F.LIT)
	# Illuminated gauging tube rising from the channel between manifolds.
	k.push(Vector3(.0,.0,-10.2))
	k.box(Vector3(.0,3.263,.0),Vector3(1.386,10.182,1.529),STEEL,F.RIB)
	k.face(Vector3(.0,3.511,.778),X*.975,Y*7.41,INK)
	k.face(Vector3(.0,1.925,.787),X*.356,Y*3.955,"a5b9a1",F.LIT)
	for j in 13:
		k.face(Vector3(-.353,.889+j*.481,.802),X*(.266 if j%2 else .139),Y*.063,STAINLESS,F.INOX)
	k.face(Vector3(.0,3.933,.812),X*.978,Y*.133,"ce8b61",F.LIT)
	k.pop()

# The duty room backs onto a harbour watch balcony. A stack of files, a
# seat tucked under the desk and uneven blinds suggest the end of a shift.
func _operations(side:float)->void:
	_reveal(14.35,27.6,9.83,"5c6767","59665d")
	_fade(Vector3(0.,.147,-7.18),X*27.59,-Z*14.35,"393f38","88887b",F.TILE)
	for s:float in [-1.,1.]:
		k.box(Vector3(2.969*s,3.484,.025),Vector3(5.287,.208,.335),STEEL)
		k.face(Vector3(2.969*s,3.368,.116),X*4.731,Z*.144,"c0c6b8",F.LIT)
		for i in 3:
			var x:=s*(i*1.793+1.195)
			k.box(Vector3(x,3.989,.051),Vector3(.097,6.651,.169),IRON,F.INOX)
			k.face(Vector3(x,3.078,.143),X*1.756,Y*.594,GLASS,F.GLASS)
			k.face(Vector3(x,2.766,.154),X*1.787,Y*.047,TIN)
			k.face(Vector3(x,1.222,.148),X*1.785,Y*.147,stripe,F.PAINT)
			k.layer=k.fine
			for j in 2+(i*3+int(s*side))%4:
				k.face(Vector3(x,2.692-.097*j,-.122),X*1.789,Y*.05-Z*.058,STAINLESS)
			k.layer=k.background
		k.box(Vector3(s*6.49,4.875,-4.688),Vector3(.721,9.754,.747),IRON,F.CAST)
		k.face(Vector3(s*6.49,2.547,-4.309),X*.161,Y*2.882,"adb4a4",F.LIT)
	# Lower dispatch room overlooking the harbour, with another gallery
	# along the back of the upper level and staggered clerestory lights.
	k.box(Vector3(.0,4.097,-5.379),Vector3(27.477,.408,10.827),IRON,F.TILE)
	k.face(Vector3(.0,3.876,-4.348),X*17.715,Z*1.226,"b8beb1",F.LIT)
	k.face(Vector3(.0,4.078,.047),X*20.,Y*.068,STAINLESS,F.INOX)
	_rail(Vector3(.0,4.321,-3.491),15.551,TIN)
	for j in 7:
		var d:=Vector3((j-3)*3.859,.0,-14.15)
		_fade(d+Y*4.909,X*3.846,Y*9.817,"f6dfba" if side>0. else "dde0c0","5f7477",F.LIT)
		k.face(d+Vector3(1.928,4.91,.009),X*.144,Y*9.81,IRON)
		k.face(d+Vector3(.0,3.487,.014),X*3.868,Y*.093,STEEL)
		k.face(d+Vector3(.0,7.417,.017),X*3.868,Y*.135,STEEL)
		var h:=.554+.913*absf(cos(j*2.122+side))
		k.box(d+Vector3(.0,h*.5,1.023),Vector3(3.29,h,1.471),"344042",F.RIB)
		for i in 6:
			if posmod(j*3+i*5,7)>3:continue
			k.face(d+Vector3((i-2.5)*.463,h*.712,1.766),X*.261,Y*.139,"d6c19d",F.LIT)
	# The familiar triangular arms of the dockyard cranes read through
	# the slanted window stays when crossing the entrance from either side.
	var pivot:=Vector3(-side*3.063,5.581,-11.667)
	k.box(pivot-Y*2.841,Vector3(.561,5.944,.673),"524544")
	k.box(pivot,Vector3(3.684,.635,.91),"754744")
	k.box(pivot+Y*1.157,Vector3(.159,2.633,.264),STEEL)
	k.beam(pivot+X*.45*side,pivot+Vector3(5.872*side,1.156,.0),.29,.243,"694744")
	k.beam(pivot+Y*2.467,pivot+Vector3(5.872*side,1.156,.0),.049,.036,STEEL)
	k.beam(pivot+Y*2.467,pivot+Vector3(-1.736*side,.234,.0),.047,.048,STEEL)
	k.box(pivot+Y*2.48,Vector3(.21,.179,.214),"c98870",F.LIT)
	for sign_x:float in [-1.,1.]:
		var a:=Vector3(3.47*sign_x,.35,-1.424)
		k.push(a)
		k.box(Y*.659,Vector3(3.916,.136,1.234),"947d61",F.ENAMEL)
		for s:float in [-1.,1.]:
			k.box(Vector3(1.57*s,.289,-.073),Vector3(.56,.938,.886),STEEL)
			k.face(Vector3(1.57*s,.593,.373),X*.428,Y*.099,IRON,F.INOX)
		k.push(Vector3(-.368*side,.737,-.108),.416*sign_x*side)
		k.box(Y*.061,Vector3(.473,.077,.344),INK)
		k.box(Y*.217,Vector3(.115,.373,.115),IRON)
		k.box(Y*.552,Vector3(1.3,.744,.139),INK)
		k.face(Y*.554+Z*.076,X*1.215,Y*.659,GLASS,F.GLASS)
		k.face(Y*.776+Z*.079,X*1.095,Y*.051,"94ad8f",F.LIT)
		for j in 4:
			k.face(Vector3(-.139,.638-.099*j,.081),X*(.776-j*.107),Y*.024,"8d9c78",F.LIT)
		k.box(Vector3(.0,.027,.374),Vector3(.776,.049,.269),OIL,F.GRILLE)
		k.pop()
		k.box(Vector3(1.048*side,.896,.097),Vector3(.674,.337,.428),IRON,F.GRILLE)
		k.layer=k.fine
		for j in 4:
			var p:=Vector3(1.149*side+j*.078,1.287,.0)
			k.box(p,Vector3(.07,.431,.301),INK if j%2 else stripe,F.RIB)
			k.face(p+Z*.157,X*.039,Y*.214,BONE)
		Service.files(k,Vector3(-1.378*side,.731,.178),.126)
		k.layer=k.background
		k.pop()
		k.push(Vector3(sign_x*2.516,.155,-2.437),-.411*sign_x)
		k.box(Y*.27,Vector3(.13,.536,.149),IRON)
		k.box(Y*.491,Vector3(.713,.146,.647),INK,F.RUBBER)
		k.box(Vector3(.0,.963,-.329),Vector3(.67,.93,.152),INK,F.RUBBER)
		k.box(Vector3(.0,1.219,-.309),Vector3(.697,.327,.234),IRON,F.RIB)
		k.pop()
