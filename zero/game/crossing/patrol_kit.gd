## River works, moving contacts and the bow station. All tinted metal and
## emissive fittings share the quay material. One mesh per moving part.
extends "res://crossing/skiff_kit.gd"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const TREAD=Color("1b1b1c")
const OLIVE=Color("60604b")
const FOLD=Color("393b30")
const SPALL=Color("42463e")
const RAIL=Color("acb1a6")
const REDOX=Color("923d32")
const FLARE=Color("ff4a37")
const PLATE=Color("50544f")
const MARK=Color("dddbcd")
const OIL=Color("131411")

const PATINA=Color("796051")
const CONCRETE=Color("828079")
const JACKET=Color("676951")
const DRAB=Color("898567")
const EDGE=Color("aaa387")
const HOSE=Color("292c2c")
const BAKED=Color("a84b36")
const SIGNAL=Color("ec553d")
const CONTAINERS:=[OLIVE,Color("864336"),STEEL,Color("6d6652"),Color("6e7063")]

# Eight-sided cross sections. Each station describes height, half beam,
# front and back edges, cut corners and the paint below the seam.
func _shell(origin:Vector3,rows:Array,polish:float=.41)->void:
	var prev:=PackedVector3Array()
	for i in rows.size():
		var r:Array=rows[i]
		var w:float=r[1]
		var f:float=r[2]
		var b:float=r[3]
		var cut:float=r[4]
		var p:Vector3=origin+Y*r[0]
		var layer:=PackedVector3Array()
		for side:float in [1.,-1.]:
			var a:=f if side>0. else b
			var z:=b if side>0. else f
			layer.append(p+Vector3((w-cut)*side,0.,a))
			layer.append(p+Vector3(w*side,0.,a+cut*side))
			layer.append(p+Vector3(w*side,0.,z-cut*side))
			layer.append(p+Vector3((w-cut)*side,0.,z))
		var mid:=p+Z*((f+b)*.5)
		for k in 8:
			var j:=(k+1)%8
			if i==0:_tri(mid,layer[k],layer[j],r[5],polish)
			else:_quad(prev[j],prev[k],layer[k],layer[j],r[5],polish)
			if i+1==rows.size():_tri(mid,layer[j],layer[k],r[5],polish)
		prev=layer

func _patch(p:Vector3,u:Vector3,v:Vector3,color:Color,gloss:float=.36,lit:float=.0)->void:
	_quad(p-u-v,p+u-v,p+u+v,p-u+v,color,gloss,lit)

func _chips(p:Vector3,axis:Vector3,width:float,n:int)->void:
	for i in n:
		var m:=sin(i*17.53+width)
		var q:=p+axis*((float(i)+.5+.3*m)/n-.5)*width+Y*.037*m
		var arm:=axis*(.048+.037*m)
		_tri(q-arm,q+arm,q+Y*(.018+.021*absf(m)),PATINA if i%3 else RAIL,.38)

# A single shared section is instanced on both sides of the canal. Keep
# repeated fittings light, using flat faces for clips and rubbing strips.
func quay_strip()->ArrayMesh:
	_box(Y*.18,Vector3(5.81,1.72,12.48),PLATE,4.)
	_box(Y*.86,Vector3(5.96,.2,12.46),HOSE,.42)
	_box(Y*1.05,Vector3(5.94,.22,12.33),CONCRETE,4.)
	for s:float in [-1.,1.]:
		var out:=X*s
		_box(out*2.92+Y*.936,Vector3(.151,.114,12.35),PATINA,.63)
		_patch(out*2.73+Y*1.166,Z*5.51,X*.055,EDGE)
		for j in 4:
			var p:=Vector3(s*2.938,.514,j*3.05-4.57)
			_box(p,Vector3(.24,1.34,.38),TREAD,.34)
			_rim(p+out*.166,out,.42,.137,HOSE,9)
			_patch(p+out*.126+Y*.542,Z*.093,Y*.078,STEEL)
			_patch(p+out*.13+Y*.545,Z*.034,Y*.034,RAIL)
			_patch(p+Y*.552+out*.042,Z*.89,Y*.024,METAL)
		for j:float in [-1.,1.]:
			var p:=out*2.27+Z*(5.26*j)+Y*1.155
			_box(p,Vector3(.53,.114,.58),PATINA)
			_cyl(p,p+Y*.513,.162,TREAD,7)
			_cyl(p+Y*.493,p+Y*.611,.213,EDGE,7,.201,.43)
			_stick(p+Y*.411-Z*.36,p+Y*.411+Z*.36,.12,.084,STEEL)
	# Strapped service lines and their saddles run down the centre.
	for j in 3:
		var at:=Vector3(.0,1.541,4.11*(j-1))
		_cyl(at-Z*2.045,at+Z*2.045,.342,SPALL if j!=1 else PATINA)
		for k:float in [-1.,1.]:
			var p:=at+Z*1.493*k
			_box(p-Y*.262,Vector3(1.331,.26,.264),FOLD)
			_cyl(p-Z*.093,p+Z*.093,.367,HOSE,7)
	_box(Vector3(.652,1.367,.0),Vector3(.164,.204,12.32),STEEL,.69)
	return _out()

func _container(center:Vector3,w:float,s:float,variant:int)->void:
	var paint:Color=CONTAINERS[variant%CONTAINERS.size()]
	var frame:=paint.lightened(.135)
	var side:=X*s
	_box(center,Vector3(w,1.779,2.084),paint,2.)
	for i:float in [-1.,1.]:
		var rail:=center+Y*i*.854
		_box(rail,Vector3(w+.058,.118,2.183),frame,.4)
		_box(center+X*i*(w*.5-.062),Vector3(.147,1.844,2.21),paint.darkened(.23),.48)
		for j:float in [-1.,1.]:
			var latch:=rail+X*(j*(w*.5-.061))+Z*1.114
			_patch(latch,X*.063,Y*.05,METAL)
			_patch(latch+Z*.005,X*.037,Y*.028,TREAD)
	for i in range(1,floori(w/.487)):
		var x:float=(i*.487-w*.5)
		_box(center+Vector3(x,.0,1.059),Vector3(.127,1.605,.068),paint.lightened(.052),.47)
		_patch(center+Vector3(x+.077,.0,1.073),X*.016,Y*.794,paint.darkened(.29))
	# The exposed end opens toward the gap. Door leaves, hasps, gaskets.
	var door:=center-side*(w*.5+.067)
	_box(door,Vector3(.048,1.597,2.08),TREAD)
	for k:float in [-1.,1.]:
		var q:=door+Z*k*.495-side*.037
		_box(q,Vector3(.045,1.535,.954),paint,.3)
		for i:float in [-1.,1.]:
			var shaft:=q+Z*i*.277-side*.052
			_box(shaft,Vector3(.059,1.64,.051),METAL,.59)
			_box(shaft-Y*.391-side*.023-Z*i*.074,Vector3(.046,.062,.209),EDGE,.55)
			_box(q+Z*k*.48+Y*.447*i-side*.058,Vector3(.061,.122,.174),STEEL)
	var seal:=center+Vector3(-s*(w*.5-.49),.576,1.106)
	_patch(seal,X*.255,Y*.115,Color("b1a589"))
	for j in 3:_patch(seal+Vector3(-.07,j*.052-.036,.005),X*(.151-.024*j),Y*.011,SPALL)
	if variant%2==0:
		var band:=center+X*(s*(w*.5-.41))+Z*1.113
		_patch(band,X*.161,Y*.776,paint.darkened(.32))
		_patch(band+Z*.007,X*.067,Y*.776,BAKED)
	_chips(center+Vector3(0.,.854,1.123),X,w-.19,9)

static func cargo_span(width:float)->Vector2:
	# Centre from the gap edge, then half-width. Short pontoons only
	# carry a pair of bollards and have no reflected container.
	if width<=4.1:return Vector2.ZERO
	var cargo:=minf(6.3,width-1.87)
	return Vector2(width*.5+minf((width-cargo)*.31,1.56),cargo*.5)

func blocker(width:float,sign_x:float,variant:int)->ArrayMesh:
	var side:=X*sign_x
	var front:=width*.5
	_chamfer(Y*.319,Vector3(width,1.41,2.73),.139,.08,PLATE,4.)
	_box(Y*1.093,Vector3(width+.018,.183,2.83),HOSE,.45)
	_box(Y*1.18,Vector3(width-.125,.068,2.645),STEEL,6.4)
	_box(Vector3(0.,.965,1.423),Vector3(width,.055,.099),METAL,.56)
	var count:=maxi(1,floori(width/.904))
	for n in count:
		var p:=Vector3(width*((n+.5)/count-.5),.714,1.393)
		var half:=width/count*.5-.024
		_box(p,Vector3(2.*half,.438,.067),BAKED if n%2==0 else Color("d4c8ac"),.35)
		for j:float in [-1.,1.]:_patch(p+Vector3(j*(half-.06),.138,.04),X*.026,Y*.026,HOSE)
		if n%2:
			var q:=p-Y*.265+Z*.119
			_rim(q,Z,.335,.109,TREAD,10)
			for i:float in [-1.,1.]:
				_stick(q+X*i*.19+Y*.259,q+X*i*.261+Y*.643-Z*.119,.045,.048,STEEL)
	_chips(Vector3(.0,.773,1.434),X,width,2*count)
	# Rubber corners and the gently flared cap of the collision post.
	for j:float in [-1.,1.]:
		var p:=side*(.103-front)+Vector3(.0,.73,j*1.185)
		_box(p,Vector3(.269,1.203,.33),TREAD)
		_box(p+Y*.334,Vector3(.283,.153,.346),EDGE)
	var cargo:=cargo_span(width)
	if cargo.y>0.:
		var center:=side*(cargo.x-front)+Y*2.132
		_container(center,cargo.y*2.,sign_x,variant)
	else:
		for n in 2:
			var q:=side*.298+Vector3(0.,1.23,.591-n*1.156)
			_box(q,Vector3(1.02,.096,.67),PATINA,.31)
			_cyl(q,q+Y*.475,.194,HOSE,7)
			_cyl(q+Y*.461,q+Y*.593,.27,METAL,7)
	var edge:=side*(.363-front)+Vector3(0.,1.194,.757)
	_box(edge,Vector3(.477,.146,.452),SPALL)
	_cyl(edge,edge+Y*1.625,.122,HOSE,8)
	for n in 3:_cyl(edge+Y*(.23+n*.47),edge+Y*(.432+n*.47),.129,MARK,8,-1.,.13,.24)
	_cyl(edge+Y*1.549,edge+Y*1.709,.162,STEEL,8,.263)
	_cyl(edge+Y*1.708,edge+Y*1.947,.191,SIGNAL,8,.167,.38,1.)
	_cyl(edge+Y*1.946,edge+Y*2.017,.195,TREAD,8,.153)
	_box(edge+Y*1.834+Z*.165,Vector3(.182,.086,.05),Color("ff9476"),.33,1.)
	return _out()

func outcrop(type:String)->ArrayMesh:
	var size:=7.745 if type=="tank" else 3.977
	var high:=2.39 if type=="tank" else 1.96
	_chamfer(Y*(high*.5-.556),Vector3(5.85,high+.644,size-.291),.173,.061,Color("63645e"),4.)
	_box(Y*(high-.331),Vector3(5.981,.139,size-.152),SPALL,.51)
	_chamfer(Y*(high-.139),Vector3(6.193,.278,size),.14,.043,CONCRETE,4.)
	var face:=Vector3(0.,high-.167,size*.5+.004)
	_patch(face,X*2.865,Y*.102,DRAB,5.43)
	_chips(face+Y*.019+Z*.005,X,5.693,14)
	# Steel pile jackets and horizontal rebar ties. Concrete keeps the same
	# salt line as the wall and ends at the exact foot plane of each actor.
	for j:float in [-1.,1.]:
		var side:=X*j
		for i in 3:
			var p:=Vector3(j*2.982,.0,(i-1)*size*.371)
			_cyl(p-Y*.36,p+Y*(high-.043),.239,HOSE,8)
			_cyl(p+Y*(high-.355),p+Y*(high-.182),.26,PATINA,8)
			_cyl(p+Y*(high-.182),p+Y*.005+Y*high,.241,METAL,8,.223)
		_box(side*2.987+Y*(high-.457),Vector3(.17,.143,size-.464),PLATE,.65)
		var f:=Vector3(j*2.18,high-.916,size*.5-.138)
		_box(f,Vector3(.319,1.415,.223),HOSE)
		_box(f+Z*.12+Y*.394,Vector3(.235,.432,.075),REDOX)
		_patch(f+Z*.161+Y*.512,X*.064,Y*.031,EDGE,.42,.3)
		_stick(f-Z*.079-Y*.487,f+side*.536+Y*.646,.127,.111,PATINA)
		for n in 3:
			var p:=f-side*(.569+n*.615)+Z*.012
			_patch(p,X*.038,Y*.037,SPALL)
			_tri(p-X*.042,p+X*.038,p-Y*(.212+.26*sin(n+.16)),PLATE)
		if type=="tank":
			# An extended reinforced cap takes the rotating track corners.
			var ledge:=side*3.351+Y*(high-.161)
			_box(ledge,Vector3(.527,.321,size-.164),CONCRETE,4.)
			_box(ledge+side*.217-Y*.166,Vector3(.176,.111,size-.19),STEEL,.4)
			_patch(ledge+side*.268,Z*(size*.5-.126),Y*.075,DRAB,5.42)
			for k in 3:
				var abutment:=ledge+Z*((k-1)*size*.371)
				_stick(abutment-side*.309-Y*1.21,abutment+side*.203-Y*.171,.241,.173,PATINA)
				_box(abutment+side*.127-Y*.327,Vector3(.301,.231,.367),SPALL)
				_patch(abutment+side*.284-Y*.324,Z*.061,Y*.046,METAL)
		else:
			var crate:=Vector3(j*1.961,high+.298,-1.06)
			_chamfer(crate,Vector3(.94,.578,1.218),.06,.028,FOLD)
			_box(crate+Y*.294,Vector3(.963,.081,1.237),JACKET)
			for k:float in [-1.,1.]:
				_box(crate+X*k*.319,Vector3(.066,.683,1.256),HOSE,.44)
				_box(crate+X*k*.319+Y*.173+Z*.637,Vector3(.122,.125,.052),METAL)
	return _out()

# Track pads follow the arc around both idlers, then flatten under the
# weight of the road wheels. Upper runs sit behind the skirt plates.
func _tracks(s:float)->void:
	var side:=X*s
	var axis:=side*1.408
	_box(axis+Y*.615,Vector3(.527,.95,4.656),TREAD,.18)
	for i in 7:
		var end:=i==0 or i==6
		var q:=axis+side*.224+Y*(.727 if end else .482)+Z*((i-3)*.768)
		_cyl(q-side*.35,q+side*.071,.367,TREAD,10)
		_cyl(q+side*.064,q+side*.129,.294,OLIVE if i%2 else PLATE,10,.232,.57)
		_cyl(q+side*.129,q+side*.154,.116,HOSE,7,.091)
		_patch(q+side*.158,Z*.043,Y*.044,METAL)
	var strip:=[
		[2.822,1.07],[2.867,.748],[2.733,.446],[2.069,.02],
		[-2.063,.02],[-2.745,.467],[-2.897,.728],[-2.823,1.09]]
	for i in range(1,strip.size()):
		var a:=axis+Vector3(0.,strip[i-1][1],strip[i-1][0])
		var b:=axis+Vector3(0.,strip[i][1],strip[i][0])
		var u:=a.direction_to(b)
		var normal:=u.cross(X)
		var steps:=ceili(a.distance_to(b)/.224)
		var run:=u*(a.distance_to(b)/steps*.493)
		for j in steps:
			var p:=a.lerp(b,(j+.5)/steps)
			_prism(p-normal*.048,-X*.381,run,normal*.057,HOSE if j%3 else PLATE,.31)
			if i!=4:
				_prism(p+normal*.019,-X*.272,run*.65,normal*.024,TREAD,.37)
				_patch(p+normal*.045,X*.351,run*.118,STEEL,.43)
				for fastener:float in [-1.,1.]:
					_patch(p+X*fastener*.328+normal*.011,X*.032,run*.613,PATINA)
			_patch(p+side*.384-normal*.052,run*.41,normal*.025,PATINA)
	_box(axis+Y*1.181,Vector3(.848,.209,5.624),FOLD,.36)
	for i in 6:
		var p:=axis+side*.414+Y*1.082+Z*(.871*i-2.196)
		_box(p,Vector3(.119,.488,.837),JACKET if i%2 else OLIVE,.44)
		_stick(p-Z*.418+Y*.252,p+Z*.418+Y*.252,.161,.085,DRAB,.44)
		for j:float in [-1.,1.]:
			_patch(p+side*.063+Z*j*.29+Y*.112,Z*.033,Y*.034,EDGE)
		if i==1:
			for k in 2:
				_patch(p+side*.064+Z*(.16*k-.071),Z*.05,Y*.22-Z*.071,BAKED)
	var fender:=axis+Vector3(.0,1.193,-2.782)
	_box(fender,Vector3(.847,.335,.367),OLIVE,.52)
	var lamp:=fender-Z*.211
	_box(lamp,Vector3(.544,.271,.155),TREAD,.27)
	for j in 2:
		var q:=lamp+side*(.227*j-.107)-Z*.077
		_cyl(q,q-Z*.041,.105,METAL,8,.098,.63)
		_cyl(q-Z*.042,q-Z*.056,.079,LAMP if j==0 else GOLD,8,-1.,.22,.89 if j==0 else .444)
	_stick(lamp+Y*.125-X*.26-Z*.104,lamp+Y*.125+X*.26-Z*.104,.039,.046,DRAB)
	_box(fender-Z*.176-Y*.232,Vector3(.756,.173,.091),HOSE)
	_box(fender-Z*.227-Y*.206,Vector3(.321,.052,.029),EDGE)

func _cupola()->void:
	var hatch:=Vector3(-.527,2.447,.164)
	_cyl(hatch,hatch+Y*.171,.477,HOSE,12,.459)
	_cyl(hatch+Y*.155,hatch+Y*.237,.446,DRAB,12,.377)
	_cyl(hatch+Y*.229,hatch+Y*.291,.352,SPALL,12,.338)
	for i in 6:
		var p:=hatch+Vector3(.422*cos(i*PI/5.),.185,-.42*sin(i*PI/5.))
		_box(p,Vector3(.18,.143,.157),JACKET)
		_patch(p-Z*.081,X*.07,Y*.034,BLACK,.67)
	_box(hatch+Vector3(-.13,.361,.02),Vector3(.087,.174,.242),FOLD)
	_box(hatch+Vector3(-.184,.442,-.038),Vector3(.203,.077,.419),HOSE)
	var eye:=Vector3(.643,2.598,-.477)
	_chamfer(eye,Vector3(.63,.421,.561),.061,.048,FOLD)
	_box(eye-Z*.285,Vector3(.52,.284,.063),TREAD,.49)
	_box(eye-Z*.073+Y*.182,Vector3(.686,.092,.64),DRAB,.58)
	_cyl(eye-Z*.321-X*.107,eye-Z*.368-X*.107,.108,METAL,9)
	_cyl(eye-Z*.368-X*.107,eye-Z*.381-X*.107,.081,SIGNAL,9,-1.,.27,.85)
	_patch(eye-Z*.319+X*.117,X*.081,Y*.064,Color("738d83"),.8)
	_patch(eye-Z*.321+X*.117+Y*.031,X*.079,Y*.014,RAIL,.87)
	# Rod aerial and a short spring mount on the rear bustle.
	var antenna:=Vector3(.967,2.297,.877)
	_cyl(antenna,antenna+Y*.398,.076,INK,6,.051)
	_cyl(antenna+Y*.394,antenna+Vector3(.153,1.702,.311),.022,METAL,5,.011)
	_cyl(antenna-X*1.861,antenna-X*1.861+Vector3(-.039,1.104,.206),.027,STEEL,5,.014)

# The wreck uses the same deck contact and draw call. Collapse the mount
# around its own bearing and bend the barrel down at the trunnions.
func _wreck(turret:int,barrel:int)->void:
	var ring:=Vector3(0.,1.641,0.)
	var hinge:=Vector3(0.,2.073,-1.781)
	var jam:=Basis(Y,-.56)*Basis(Z,.148)*Basis(X,-.049)
	var drop:=Basis(X,-.226)
	for i in _p.size():
		var p:=_p[i]
		var n:=_n[i]
		if i>=barrel:
			p=hinge+drop*(p-hinge)
			n=drop*n
		if i>=turret:
			if p.y>3.1:
				p.x+=.821*(p.y-3.1)
				p.y=3.1+.167*(p.y-3.1)
			p=ring+Vector3(.174,.128,.148)+jam*(p-ring)
			n=jam*n
		_p[i]=p
		_n[i]=n
		_uv[i]=Vector2(.0,.093)
		var soot:=clampf(.39+.117*sin(p.x*4.6+p.z*3.9)-.096*p.y,.08,.41)
		_c[i]=Color("10100f").lerp(_c[i],soot)
	var hole:=Vector3(-.409,1.623,-.399)
	_cyl(hole-Y*.157,hole+Y*.141,.775,OIL,9,.483)
	for i in 9:
		var d:=Vector3(sin(i*2.4),0.,cos(i*2.4))
		var edge:=hole+d*.847
		_tri(edge-X*.14,edge+Z*.172,edge+d*.245+Y*(.21+.436*absf(d.x)),TREAD)
		_tri(edge,edge+d*.22,edge+Y*.263,Color("db6028"),.16,.71)

func tank(wrecked:bool=false)->ArrayMesh:
	for s:float in [-1.,1.]:_tracks(s)
	# Sloped nose with a recessed lower plate and two towing eyes.
	_shell(Vector3.ZERO,[
		[.382,.994,-2.491,2.479,.17,TREAD],
		[.916,1.364,-2.989,2.797,.211,FOLD],
		[1.022,1.543,-3.033,2.801,.208,JACKET],
		[1.462,1.622,-2.297,2.724,.231,OLIVE],
		[1.543,1.553,-1.95,2.651,.26,JACKET]])
	for s:float in [-1.,1.]:
		var side:=X*s
		var tow:=side*.795+Vector3(0.,.827,-2.944)
		_box(tow,Vector3(.22,.231,.168),HOSE)
		_rim(tow-Z*.084-Y*.067,Z,.112,.041,PATINA,8)
		for i in 3:
			var patch:=Vector3(s*(i*.306+.24),1.247,-2.663)
			_prism(patch,X*.145,Vector3(0.,.156,.261),Vector3(0.,-.026,.016),SPALL,.44)
			_patch(patch+Vector3(0.,.034,-.021),X*.097,Y*.117+Z*.195,OLIVE)
		var grille:=Vector3(.0,.672,-2.795)
		_stick(tow-Y*.039+Z*.123,grille,.045,.039,PLATE)
		_patch(tow-Z*.087+Y*.066,X*.066,Y*.018,METAL)
		var vent:=side*1.194+Vector3(.0,1.536,2.079)
		_box(vent,Vector3(.47,.079,1.027),TREAD)
		for k in 6:_box(vent+Y*.059+Z*(k*.153-.371),Vector3(.477,.061,.043),STEEL,.68)
	_box(Vector3(.0,1.011,-3.033),Vector3(2.135,.068,.064),DRAB)
	_chips(Vector3(.0,1.007,-3.073),X,2.051,11)
	_chamfer(Vector3(-.557,1.533,-1.97),Vector3(.688,.196,.609),.119,.062,FOLD)
	_patch(Vector3(-.557,1.535,-2.277),X*.169,Y*.048,BLACK,.68)
	_cyl(Y*1.508,Y*1.751,1.246,HOSE,14,1.172)
	var turret:=_p.size()
	_shell(Vector3.ZERO,[
		[1.649,1.259,-1.452,1.464,.415,FOLD],
		[1.924,1.572,-1.671,1.538,.602,OLIVE],
		[2.127,1.579,-1.652,1.534,.609,JACKET],
		[2.419,1.289,-1.187,1.376,.371,DRAB],
		[2.479,1.191,-1.126,1.34,.314,OLIVE]])
	for s:float in [-1.,1.]:
		var side:=X*s
		# Offset cheek blocks and external smoke dischargers.
		var cheek:=side*.799+Vector3(.0,2.075,-1.699)
		var u:=side*.356+Z*.148
		var v:=Y*.303+Z*.149
		_prism(cheek,u,v,Z*.163,OLIVE,.55)
		_patch(cheek-Z*.169,u*.942,v*.638,JACKET)
		_patch(cheek-Z*.174,u*.942,v*.093,BAKED)
		_patch(cheek-Z*.175+v*.61,u*.87,v*.033,DRAB)
		_patch(cheek-Z*.175-v*.722,u*.821,v*.047,FOLD)
		for i:float in [-1.,1.]:
			_patch(cheek-Z*.176+u*i*.729+v*.391,u*.077,v*.087,EDGE)
		var loop:=side*.869+Vector3(0.,2.49,-.812)
		_stick(loop-side*.143,loop+side*.143,.053,.052,FOLD)
		for k:float in [-1.,1.]:
			_stick(loop+side*.122*k,loop+side*.122*k-Y*.132,.049,.051,DRAB)
		var plate:=side*1.512+Vector3(.0,2.021,.39)
		_box(plate,Vector3(.198,.479,1.367),FOLD)
		for k in 3:
			_box(plate+side*.103+Z*(k*.44-.434),Vector3(.063,.397,.412),OLIVE if k else PATINA,.34)
			var base:=side*1.18+Vector3(0.,2.221,-.641+k*.216)
			var end:=base+Vector3(s*.452,.214,-.311)
			_cyl(base,end,.092,SPALL,7,.103,.52)
			_cyl(end,end+(end-base)*.056,.084,TREAD,7,.076)
		_chamfer(Vector3(.764*s,2.038,1.625),Vector3(.829,.553,.455),.072,.049,JACKET)
	_cupola()
	# A cast mantlet, segmented thermal jacket and bored muzzle brake.
	var barrel:=_p.size()
	var gun:=Y*2.073
	_chamfer(gun-Z*1.619,Vector3(.846,.692,.741),.14,.102,FOLD,.57)
	_cyl(gun-Z*1.897,gun-Z*2.197,.357,HOSE,12,.251)
	_cyl(gun-Z*2.196,gun-Z*4.874,.211,OLIVE,12,.139,.54)
	for d:float in [2.271,2.551,3.186,3.822,4.721]:
		_cyl(gun-Z*d,gun-Z*(d+.072),.283-.026*d,SPALL,12,-1.,.58)
	_cyl(gun-Z*3.132,gun-Z*3.769,.241,JACKET,12,.237)
	_cyl(gun-Z*4.811,gun-Z*5.055,.217,HOSE,12)
	_cyl(gun-Z*5.054,gun-Z*5.106,.223,METAL,12,.205,.66)
	_cyl(gun-Z*5.107,gun-Z*5.112,.153,BLACK,12,-1.,.0)
	if wrecked:_wreck(turret,barrel)
	return _out()

func _gunwale(s:float)->void:
	var side:=X*s
	# Beam, sheer and chine narrow independently towards the stem. Soft
	# collars stop short of the twin engines, leaving a flat stern step.
	var points:=[
		[-2.95,.074,.933],[-2.723,.603,.893],[-2.342,1.038,.833],
		[-1.561,1.351,.739],[-.618,1.419,.682],[.43,1.423,.63],
		[1.444,1.423,.603],[2.281,1.344,.584]]
	var prev:=Vector3.ZERO
	var rail:=Vector3.ZERO
	for i in points.size():
		var r:Array=points[i]
		var p:=Vector3(s*r[1],r[2],r[0])
		var below:=Vector3(p.x*.813,-.231,p.z+.049)
		var center:=Vector3(.0,p.y,p.z)
		if i==0:
			_quad(center,p,below,Vector3(.0,below.y,below.z),SPALL,.52)
			_box(center+side*.044,Vector3(.098,.321,.162),HOSE,.4)
		if i>0:
			var keel:=Vector3(prev.x*.813,-.231,prev.z+.049)
			_quad(prev,p,below,keel,PLATE,.56)
			_quad(prev.lerp(keel,.156)+side*.013,prev.lerp(keel,.347)+side*.013,p.lerp(below,.347)+side*.013,p.lerp(below,.156)+side*.013,SPALL,.64)
			if i>3:
				var start:=prev.lerp(keel,.372)+side*.018
				var end:=p.lerp(below,.372)+side*.018
				_stick(start,end,.035,.039,STEEL,.53)
			_quad(center,Vector3(.0,prev.y,prev.z),prev,p,STEEL,.46)
			var join:=p.direction_to(prev)
			_cyl(prev+join*.023,p-join*.024,.166,HOSE,8,-1.,.48)
			_cyl(p+join*.068,p-join*.032,.178,TREAD,8)
			_stick(prev+Y*.171,p+Y*.171,.196,.073,OLIVE,.51)
			_stick(prev+side*.166,p+side*.166,.052,.083,FOLD,.64)
			if i in [3,6]:
				_cyl(p.lerp(prev,.279),p.lerp(prev,.457),.18,BAKED,8)
				_cyl(p.lerp(prev,.482),p.lerp(prev,.549),.177,EDGE,8)
		if i in [1,2,3,5,6,7]:
			var top:=p+Y*(.566 if i<4 else .617)-side*.041
			_stick(p,top,.044,.039,METAL,.7)
			if i!=1 and i!=5:
				_stick(rail,top,.042,.049,RAIL,.73)
				_stick(rail-Y*.207,top-Y*.207,.026,.029,STEEL,.57)
			rail=top
		if i==points.size()-1:
			_quad(p,center,Vector3(.0,below.y,below.z),below,SPALL,.7)
			_box(p+Y*.192,Vector3(.31,.217,.138),HOSE)
			_box(p+Y*.192+Z*.079,Vector3(.22,.128,.073),REDOX,.62)
			_patch(p+Y*.194+Z*.12,X*.093,Y*.032,SIGNAL,.29,.96)
			_stick(rail,rail-side*.491,.051,.058,RAIL,.64)
			_stick(rail-side*.491,p-side*.491,.061,.055,STEEL,.73)
		prev=p
	# Cleats and a strap rail with raised lashing eyes.
	var cleat:=Vector3(s*1.207,.875,-1.627)
	_box(cleat,Vector3(.11,.13,.204),TREAD)
	_box(cleat+Y*.079,Vector3(.129,.064,.336),METAL,.72)
	for k in 2:
		_rim(Vector3(1.414*s,.887,-.747+.943*k),side,.076,.024,METAL,7)

func _launch_motor(s:float)->void:
	var side:=X*s
	var p:=Vector3(s*.551,.621,2.637)
	_box(p-Z*.368-Y*.235,Vector3(.558,.519,.301),HOSE)
	_box(p-Y*.464,Vector3(.326,.773,.402),TREAD)
	_box(p-Y*.521,Vector3(.394,.113,.49),METAL)
	_shell(p,[
		[-.421,.233,-.316,.225,.093,HOSE],
		[-.315,.302,-.347,.324,.101,STEEL],
		[-.254,.309,-.359,.332,.101,HOSE],
		[-.221,.31,-.353,.332,.109,METAL],
		[.05,.359,-.383,.411,.129,INK],
		[.113,.36,-.381,.412,.126,BAKED],
		[.166,.361,-.376,.412,.124,EDGE],
		[.26,.347,-.372,.392,.103,HOSE],
		[.399,.294,-.373,.267,.09,PLATE],
		[.43,.231,-.305,.166,.073,STEEL]],.67)
	var grill:=p+Vector3(.0,.268,.377)
	_prism(grill,X*.207,Y*.073-Z*.049,Z*.023,BLACK,.25)
	for k in 3:
		_box(grill+Y*(.041*k-.041)+Z*(.072-.026*k),Vector3(.349,.018,.021),METAL,.58)
	var latch:=p+Vector3(.0,-.241,.346)
	_box(latch,Vector3(.104,.078,.038),STEEL,.61)
	_patch(latch+Z*.024,X*.031,Y*.015,TREAD)
	var panel:=p+Vector3(.0,-.088,.388)
	_prism(panel,X*.189,Y*.107+Z*.031,Z*.018,HOSE,.47)
	for i in 3:
		_patch(panel+X*(.074*i-.074)+Z*.021,X*.023,Y*.068+Z*.018+X*.031,EDGE)
	var loom:=p+Vector3(s*.242,-.259,.27)
	_cyl(loom,loom+side*.134,.065,METAL,7)
	_stick(loom+side*.134,loom+side*.379+Y*.271-Z*.513,.073,.077,TREAD)
	_stick(p-Y*.312-side*.235,p-Y*.205-side*.567,.049,.057,RAIL,.75)

func _wheelhouse()->void:
	var at:=Vector3(0.,0.,-.581)
	_shell(at,[
		[.585,1.135,-1.441,1.182,.281,FOLD],
		[1.12,1.215,-1.307,1.158,.296,JACKET],
		[1.186,1.21,-1.284,1.157,.292,BAKED],
		[1.343,1.137,-1.117,1.091,.254,OLIVE],
		[1.432,1.085,-1.039,1.046,.223,DRAB]])
	_shell(at,[
		[1.412,1.053,-1.021,1.034,.214,TREAD],
		[1.534,1.043,-.959,1.021,.217,HOSE],
		[1.932,.994,-.684,.97,.188,INK],
		[2.016,.986,-.657,.96,.199,FOLD]],.78)
	for s:float in [-1.,1.]:
		var side:=X*s
		# Directly fitted rear and side glazing, deep gaskets and pillars.
		var rear:=at+Vector3(.499*s,1.742,1.004)
		_patch(rear,X*.276,Y*.195-Z*.024,Color("41544f"),.82)
		_patch(rear+Y*.131-Z*.01,X*.255,Y*.026-Z*.003,Color("677974"),.87)
		_stick(rear+X*.289*s-Y*.286+Z*.031,rear+X*.289*s+Y*.292-Z*.037,.096,.079,OLIVE)
		_stick(rear-X*.319*s-Y*.266+Z*.036,rear-X*.319*s+Y*.28-Z*.036,.087,.069,JACKET)
		var pane:=at+Vector3(1.029*s,1.746,.093)
		_patch(pane,Z*.621,Y*.19-side*.025,Color("364540"),.76)
		_stick(pane-Y*.28+side*.034,pane+Y*.31-side*.045,.082,.072,OLIVE)
		var rim:=at+Vector3(1.224*s,1.079,.086)
		_patch(rim,Z*.704,Y*.053,REDOX)
		for k in 4:
			_stick(rim+Z*(.159*k-.61)-Y*.112,rim+Z*(.159*k-.54)+Y*.163-side*.031,.051,.081,HOSE)
		for j in 4:
			_patch(rim+Vector3(.029*s,-.055,.067+j*.221),Z*.023,Y*.029,METAL,.71)
		var frame:=at+Vector3(.73*s,1.73,-.839)
		_stick(frame-Y*.287-Z*.174,frame+Y*.308+Z*.182,.077,.077,DRAB)
		var stay:=at+Vector3(1.107*s,1.349,.727)
		_stick(stay,stay+Y*.715-side*.059,.06,.062,RAIL)
		var nav:=at+Vector3(1.095*s,2.071,.591)
		_box(nav,Vector3(.229,.165,.317),HOSE)
		_box(nav+side*.072,Vector3(.134,.092,.248),SIGNAL if s<0. else GREEN,.43,.84)
		_box(nav+Z*.164,Vector3(.14,.069,.026),SIGNAL,.52,.91)
	_stick(at+Vector3(.0,1.39,-1.051),at+Vector3(.0,2.039,-.674),.073,.087,OLIVE)
	_chamfer(at+Vector3(.0,2.048,.153),Vector3(2.241,.133,2.06),.173,.052,DRAB)
	_box(at+Vector3(.0,2.01,1.161),Vector3(1.81,.084,.179),FOLD)
	var hatch:=at+Vector3(.0,2.127,-.316)
	_chamfer(hatch,Vector3(.922,.062,.678),.097,.017,SPALL)
	_patch(hatch+Y*.038,X*.374,Z*.282,JACKET)
	_stick(hatch+Vector3(-.136,.064,-.143),hatch+Vector3(.136,.064,-.143),.057,.048,METAL)
	for i in 2:
		var wiper:=at+Vector3(.41*i*2.-.646,1.766,-.873)
		_stick(wiper-Y*.249-Z*.158,wiper+Y*.136+Z*.086+X*.18,.027,.026,HOSE)
		_stick(wiper-Y*.11-Z*.073+X*.07,wiper+Y*.135+Z*.083+X*.181,.053,.032,TREAD)
	# An offset searchlight and a short radar arch with a swept whip.
	var lamp:=at+Vector3(-.694,2.184,.669)
	_box(lamp,Vector3(.316,.263,.293),TREAD)
	_cyl(lamp+Z*.11,lamp+Z*.241,.142,STEEL,9,.159,.68)
	_cyl(lamp+Z*.239,lamp+Z*.247,.122,LAMP,9,-1.,.44,.74)
	_box(lamp+Y*.155,Vector3(.328,.052,.426),JACKET)
	var mast:=at+Vector3(.209,2.103,.247)
	for s:float in [-1.,1.]:
		_stick(mast+X*.424*s,mast+Y*.427+X*.181*s+Z*.164,.067,.067,HOSE)
	_box(mast+Y*.406+Z*.164,Vector3(.581,.092,.201),METAL)
	_cyl(mast+Y*.452+Z*.162,mast+Y*.606+Z*.162,.211,EDGE,10,.174)
	_cyl(mast+X*.492,mast+Vector3(.579,1.28,.418),.024,HOSE,5,.014)
	_box(mast+Vector3(.579,1.252,.406),Vector3(.046,.103,.044),METAL)
	_rim(Vector3(-.768,1.104,.648),Z,.314,.078,BAKED,16,true)
	_box(Vector3(.741,1.029,.789),Vector3(.516,.679,.359),FOLD)
	for j in 4:
		_box(Vector3(.741,.866+.118*j,.977),Vector3(.406,.059,.091),PLATE,.49)

func _stern_gun()->void:
	var base:=Vector3(0.,.568,1.471)
	_cyl(base,base+Y*.194,.439,HOSE,10,.329)
	_cyl(base+Y*.193,base+Y*.731,.192,FOLD,8,.137)
	_cyl(base+Y*.732,base+Y*.847,.264,METAL,10,.221)
	_cyl(base+Y*.332,base+Y*.441,.221,SPALL,8,.206)
	for j:float in [-1.,1.]:
		_stick(base+Y*.119+X*j*.319,base+Y*.501+X*j*.132,.066,.067,STEEL)
	var gun:=Vector3(.0,1.632,1.512)
	_chamfer(gun,Vector3(.516,.475,.914),.091,.071,HOSE)
	_chamfer(gun+Y*.225,Vector3(.32,.168,.411),.033,.04,OLIVE)
	_cyl(gun+Z*.365,gun+Z*1.358,.097,TREAD,8,.063)
	_cyl(gun+Z*.441,gun+Z*.839,.137,STEEL,8,.106)
	_box(gun+Z*.798+Y*.119,Vector3(.063,.142,.077),HOSE)
	_cyl(gun+Z*.783,gun+Z*.857,.139,FOLD,8,.127)
	_cyl(gun+Z*1.241,gun+Z*1.397,.103,HOSE,8)
	_cyl(gun+Z*1.397,gun+Z*1.4,.064,BLACK,8)
	for s:float in [-1.,1.]:
		var plate:=gun+Vector3(.448*s,-.009,.422)
		_prism(plate,X*.303+Z*.066*s,Y*.261+Z*.055,Z*.052,JACKET,.42)
		_patch(plate+Z*.059,X*.266+Z*.058*s,Y*.052+Z*.011,BAKED)
		_stick(plate-X*.082*s-Z*.119,base+Y*.729,.117,.118,FOLD)
		for j:float in [-1.,1.]:
			_patch(plate+Vector3(.198*s*j,-.168,.067+.043*j),X*.021+Z*.004*s,Y*.022+Z*.004,EDGE)
		_box(plate+Y*.26+Z*.052,Vector3(.363,.055,.119),DRAB)
	_box(gun+Vector3(.382,.341,.234),Vector3(.271,.314,.371),HOSE)
	_cyl(gun+Vector3(.382,.387,.416),gun+Vector3(.382,.387,.454),.088,SIGNAL,8,-1.,.37,.928)

func launch()->ArrayMesh:
	for s:float in [-1.,1.]:
		_gunwale(s)
		_launch_motor(s)
	_box(Vector3(0.,.486,2.263),Vector3(2.71,.357,.136),PLATE)
	_box(Vector3(0.,.584,2.345),Vector3(2.38,.078,.041),PATINA)
	_chamfer(Vector3(.0,.861,-2.419),Vector3(1.011,.198,.65),.098,.031,PLATE)
	_cyl(Vector3(.0,.932,-2.593),Vector3(.0,1.167,-2.593),.113,HOSE,8)
	_box(Vector3(.0,1.145,-2.593),Vector3(.441,.081,.149),METAL)
	_wheelhouse()
	_stern_gun()
	return _out()

func _helmet()->void:
	# A low cheek weld and an opening in the balaclava for the eyes.
	var h:=Vector3(.034,1.641,-.145)
	_chamfer(h,Vector3(.438,.412,.423),.053,.048,HOSE,.16)
	_box(h-Z*.213+Y*.024,Vector3(.396,.163,.043),BLACK)
	_box(h-Z*.235+Y*.021,Vector3(.359,.118,.023),Color("c28d6e"),.11,.16)
	for s:float in [-1.,1.]:
		var side:=X*s
		var eye:=h+side*.094+Y*.018-Z*.249
		_patch(eye,X*.054,Y*.021+side*.005,Color("c8ba9c"))
		_patch(eye-Z*.003-side*.005,X*.024,Y*.025,BLACK)
		_patch(eye-Z*.006-X*.012+Y*.01,X*.007,Y*.007,WHITE,.44,.38)
		_stick(eye+side*.066+Y*.052-Z*.005,eye-side*.051+Y*.023-Z*.005,.016,.023,TREAD)
		var ear:=h+side*.229
		_box(ear,Vector3(.078,.23,.159),TREAD)
		_box(ear+side*.045,Vector3(.045,.166,.127),FOLD,.57)
		_patch(ear+side*.069,Z*.043,Y*.057,PLATE)
		_patch(ear+side*.073,Z*.016,Y*.021,METAL)
		_stick(ear+side*.044+Y*.022,ear+side*.064+Y*.171-Z*.016,.033,.039,STEEL)
		_stick(ear-Y*.076,ear-side*.088-Y*.161-Z*.156,.051,.03,SPALL)
	var mask:=h-Y*.097-Z*.192
	_chamfer(mask,Vector3(.355,.173,.166),.049,.036,INK,.22)
	for i in 3:
		_patch(mask-Z*.086+Y*(i*.036-.041),X*(.076+.022*i),Y*.009,STEEL)
	_stick(mask-X*.252+Z*.217,mask-X*.158-Z*.117,.019,.019,HOSE)
	_box(mask-X*.126-Z*.117,Vector3(.098,.046,.042),TREAD)
	_shell(h,[
		[.082,.253,-.304,.258,.055,HOSE],
		[.121,.269,-.311,.263,.062,DRAB],
		[.178,.259,-.274,.27,.064,JACKET],
		[.209,.259,-.271,.27,.063,FOLD],
		[.253,.232,-.237,.258,.073,OLIVE],
		[.285,.169,-.149,.203,.067,JACKET]],.22)
	var mount:=h+Vector3(.0,.185,-.29)
	_box(mount,Vector3(.132,.159,.064),SPALL)
	_box(mount-Z*.033+Y*.011,Vector3(.088,.084,.036),TREAD)
	_patch(mount-Z*.054+Y*.018,X*.032,Y*.022,FLARE,.29,.92)
	for s:float in [-1.,1.]:
		_box(h+Vector3(s*.148,.162,-.283),Vector3(.143,.043,.048),SIGNAL,.28,.62)

func _fatigues(s:float)->void:
	var side:=X*s
	var ankle:=Vector3(s*.232,.184,.167*s)
	var knee:=Vector3(s*.196,.528,.133*s-.132)
	var hip:=Vector3(s*.136,.889,.038)
	_chamfer(ankle-Y*.144-Z*.059,Vector3(.243,.08,.404),.043,.016,TREAD,.11)
	_chamfer(ankle-Y*.065-Z*.062,Vector3(.235,.108,.392),.034,.031,HOSE,.31)
	_box(ankle+Y*.026,Vector3(.208,.187,.222),TREAD,.19)
	for i in 3:
		_box(ankle+Vector3(.0,i*.036,-.109),Vector3(.133,.014,.019),PLATE)
	_stick(ankle+Y*.049,knee,.197,.197,FOLD)
	_stick(ankle.lerp(knee,.332),ankle.lerp(knee,.451),.207,.221,OLIVE)
	_stick(knee,hip,.232,.261,SPALL)
	_box(knee,Vector3(.228,.216,.237),HOSE)
	_chamfer(knee-Z*.113,Vector3(.193,.194,.093),.022,.016,OLIVE,.34)
	_patch(knee-Z*.162,X*.064,Y*.036,PLATE)
	var thigh:=knee.lerp(hip,.556)+side*.122
	_chamfer(thigh,Vector3(.093,.202,.239),.024,.018,OLIVE,.18)
	_box(thigh+Y*.071,Vector3(.111,.071,.241),JACKET)
	_patch(thigh+side*.058+Y*.068,Z*.024,Y*.022,TREAD)
	var shoulder:=Vector3(s*.349,1.329,s*.057-.047)
	var elbow:=Vector3(.446,1.177,-.267) if s>0. else Vector3(-.256,1.128,-.468)
	var wrist:=Vector3(.108,1.307,-.453) if s>0. else Vector3(.049,1.341,-.706)
	_chamfer(shoulder+Y*.061,Vector3(.232,.137,.211),.027,.026,JACKET,.22)
	_stick(shoulder,elbow,.206,.228,OLIVE)
	_stick(shoulder.lerp(elbow,.166),shoulder.lerp(elbow,.482),.225,.241,BAKED,.17,.27)
	_box(elbow,Vector3(.188,.188,.193),SPALL)
	_box(elbow+side*.083,Vector3(.05,.143,.147),HOSE)
	_patch(elbow+side*.111,Z*.05,Y*.045,OLIVE)
	_stick(elbow,elbow.lerp(wrist,.829),.171,.184,JACKET)
	_stick(elbow.lerp(wrist,.536),elbow.lerp(wrist,.817),.183,.19,FOLD)
	_stick(elbow.lerp(wrist,.816),wrist,.142,.142,TREAD)
	_chamfer(wrist,Vector3(.154,.144,.159),.026,.023,HOSE,.14)
	for i in 3:
		_box(wrist+Vector3(-.039+i*.042,.029,-.074),Vector3(.036,.078,.036),PLATE)

func _carbine()->void:
	var sight:=Vector3(.102,1.414,-.511)
	_stick(sight+Z*.056,sight+Z*.501+X*.128-Y*.026,.111,.132,HOSE)
	_box(sight+Z*.095,Vector3(.123,.158,.318),TREAD,.43)
	_box(sight+Y*.089,Vector3(.091,.039,.44),STEEL,.51)
	_box(sight-Y*.127-Z*.054,Vector3(.094,.181,.139),HOSE,.49)
	_cyl(sight+Y*.147+Z*.106,sight+Y*.147-Z*.052,.059,TREAD,7)
	_cyl(sight+Y*.147-Z*.052,sight+Y*.147-Z*.059,.041,REDOX,7,-1.,.58,.45)
	_box(sight-Z*.197,Vector3(.119,.123,.277),PLATE)
	for i in 4:
		_box(sight-Z*(.13+i*.052),Vector3(.128,.132,.026),HOSE,.47)
	_cyl(sight-Z*.317,sight-Z*.49,.038,BLACK,7)
	_box(sight-Z*.346+Y*.061,Vector3(.046,.094,.048),TREAD)
	_cyl(sight-Z*.456,sight-Z*.527,.056,STEEL,8)
	_cyl(sight-Z*.527,sight-Z*.534,.043,BLACK,8,-1.,.0)

func rifleman()->ArrayMesh:
	_chamfer(Y*.849,Vector3(.523,.216,.341),.044,.031,SPALL,.21)
	_shell(Vector3.ZERO,[
		[.898,.24,-.132,.213,.046,FOLD],
		[1.211,.291,-.236,.191,.052,OLIVE],
		[1.389,.29,-.264,.149,.056,JACKET],
		[1.472,.218,-.24,.127,.037,OLIVE]],.18)
	_chamfer(Vector3(.0,1.183,-.217),Vector3(.492,.428,.131),.034,.041,HOSE,.21)
	_box(Y*.939,Vector3(.542,.118,.419),TREAD,.21)
	_box(Y*.927-Z*.219,Vector3(.148,.079,.033),METAL,.5)
	_chamfer(Vector3(.0,1.169,.232),Vector3(.479,.507,.267),.061,.041,FOLD,.19)
	_box(Vector3(-.232,1.387,.241),Vector3(.162,.253,.188),HOSE)
	_cyl(Vector3(-.263,1.487,.231),Vector3(-.296,1.869,.286),.016,TREAD,5,.009)
	for s:float in [-1.,1.]:
		_stick(Vector3(s*.189,1.437,.167),Vector3(s*.186,1.431,-.198),.113,.077,FOLD)
		_stick(Vector3(s*.186,1.431,-.198),Vector3(s*.162,1.159,-.292),.113,.068,SPALL)
		_box(Vector3(s*.171,1.342,-.263),Vector3(.118,.056,.067),DRAB)
		_fatigues(s)
	for i in 3:
		var ammo:=Vector3((i-1)*.143,1.086,-.303)
		_chamfer(ammo,Vector3(.136,.219,.11),.014,.016,FOLD,.19)
		_box(ammo+Vector3(0.,.077,-.043),Vector3(.137,.078,.052),OLIVE)
		_box(ammo+Vector3(0.,.0,-.055),Vector3(.037,.142,.021),JACKET)
	_helmet()
	_carbine()
	return _out()

func mount()->ArrayMesh:
	_cyl(Y*.475,Y*1.46,.124,INK,12)
	_cyl(Y*.616,Y*.759,.446,PLATE,12,.32)
	for j in [-1.,1.]:
		_stick(Y*.65+X*.394*j,Y*1.14,.076,.096,PLATE)
	_cyl(Y*1.33,Y*1.462,.266,RAIL,12,.24)
	return _out()

func mount_head()->ArrayMesh:
	_chamfer(Vector3(0.,.0,.077),Vector3(.464,.379,.877),.048,.051,SPALL,.51)
	_box(Vector3(.0,.151,.038),Vector3(.411,.167,.996),TREAD,.71)
	_box(Vector3(.0,.226,.0),Vector3(.303,.038,.68),METAL,.82)
	for i in 11:_box(Vector3(.0,.252,.31-i*.058),Vector3(.278,.024,.031),INK,.42)
	_cyl(-Z*.35,-Z*1.486,.073,BLACK,12,.049,.8)
	_cyl(-Z*.43,-Z*.933,.124,PLATE,12,-1.,.62)
	for i in 5:_cyl(-Z*(.526+.082*i),-Z*(.55+.082*i),.129,INK,12)
	_cyl(-Z*1.42,-Z*1.666,.093,TREAD,12,-1.,.7)
	_box(-Z*.991+Y*.104,Vector3(.071,.151,.067),INK)
	_box(Vector3(.0,.303,.117),Vector3(.276,.147,.312),INK,.64)
	_box(Vector3(.0,.314,.285),Vector3(.198,.097,.035),GLASS,.74)
	_box(Vector3(.0,.318,.305),Vector3(.128,.017,.022),FLARE,.32,.76)
	_chamfer(Vector3(-.48,-.066,.0),Vector3(.512,.631,.571),.056,.032,FOLD)
	_box(Vector3(-.48,.265,.0),Vector3(.539,.052,.633),OLIVE)
	_box(Vector3(-.48,.006,.294),Vector3(.271,.134,.025),MARK)
	_print(Vector3(-.48,.006,.308),X,Y,"24 V",.084,INK)
	for j:float in [-1.,1.]:
		_box(Vector3(.302*j,.0,.51),Vector3(.182,.091,.129),INK)
		_cyl(Vector3(.31*j,-.156,.51),Vector3(.31*j,.211,.51),.054,TREAD)
		for i in 4:_cyl(Vector3(.31*j,-.119+i*.047,.51),Vector3(.31*j,-.1+i*.047,.51),.057,PLATE)
		_box(Vector3(.311*j,.121,-.29),Vector3(.132,.335,.12),SPALL)
		_stick(Vector3(.32*j,.08,-.34),Vector3(.683*j,.094,-.241),.077,.089,METAL)
		_chamfer(Vector3(.619*j,.069,-.295),Vector3(.617,.413,.077),.027,.01,OLIVE)
		_box(Vector3(.619*j,-.041,-.239),Vector3(.578,.034,.022),FOLD)
		for i in 4:_box(Vector3(j*(.382+.155*i),.207,-.244),Vector3(.049,.042,.026),METAL)
	_cyl(Vector3(.454,.0,.223),Vector3(.454,.0,-1.108),.174,OLIVE,12)
	_cyl(Vector3(.454,.0,.268),Vector3(.454,.0,.187),.191,METAL,12)
	_cyl(Vector3(.454,.0,.281),Vector3(.454,.0,.264),.142,BLACK,12)
	_cyl(Vector3(.454,.0,-1.061),Vector3(.454,.0,-1.178),.192,INK,12)
	for i in 8:
		var a:=Vector3(-.72+i*.071,.306+.071*sin(i*.36),.041)
		_cyl(a+Z*.064,a-Z*.155,.026,Color("b2995d"),7,.021,.78)
		_cyl(a-Z*.155,a-Z*.223,.022,Color("8a4337"),7,.004,.6)
	return _out()

func blast_cone()->ArrayMesh:
	for j in 7:
		var r:=Vector3(cos(j*.898),sin(j*.898),.0)
		_cyl(Vector3.ZERO,r*.322-Z*(.493+.243*sin(j*7.54)),.095,Color("ffd595"),5,.002,.03,1.)
	_cyl(Vector3.ZERO,-Z*1.1,.127,Color("fffed7"),7,.007,.0,1.)
	return _out()
