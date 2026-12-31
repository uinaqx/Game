## Inflatable collars follow a rising gunwale. The twin outboards, racks,
## handles, floor mats and console share a single draw call.
extends "res://crossing/skiff_kit.gd"
const SHELL:=Color("424e50")
const WEB:=Color("627061")
const RUBBER:=Color("263238")
const RUB:=Color("354045")
const SKIN:=Color("af8166")
const THUMB:=Color("282b2b")
const CARBON:=Color("171e23")
const ASH:=Color("b5bdab")
const STATIONS:=[
	[-3.58,.013,.764,.296],[-3.52,.42,.722,.305],[-3.291,.864,.641,.329],
	[-2.765,1.166,.55,.36],[-1.93,1.242,.482,.377],
	[-.982,1.257,.467,.392],[-.137,1.26,.442,.399],[.73,1.26,.424,.389],
	[1.543,1.26,.414,.376],[2.017,1.26,.392,.363],[2.357,1.26,.353,.351],
	[2.521,1.26,.303,.266],[2.722,1.26,.212,.058]]
const HANDLE:=Vector3(0.,1.429,-.344)

const MARINE:=Color("285965")
const BRASS:=Color("ee9630")
const HIDE:=Color("37464c")
const CREAM:=Color("e4dfcb")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var _quality:=1

func _init(quality:int=1)->void:
	_quality=quality

# Two open rings share a cross section throughout the tube. Thin laminated
# reinforcing strips follow that exact surface, including around the taper.
func _skin(a:Vector3,b:Vector3,r:float,q:float,s:float,color:Color,gloss:float=.39)->void:
	var count:int=[12,16,18,24][_quality]
	var dir:=Vector3(s,0,0)
	var slope:=clampf((r-q)/maxf(.033,b.z-a.z),-.8,1.6)
	for i in count:
		var angle:=float(i+1)*TAU/count
		var next:=Vector3(s*cos(angle),sin(angle),0)
		var paint:=color.darkened(maxf(.0,-next.y)*.32)
		_quad(a+dir*r,b+dir*q,b+next*q,a+next*r,paint,gloss)
		var j:=_n.size()-4
		var left:=(dir+Z*slope).normalized()
		var right:=(next+Z*slope).normalized()
		_n[j]=left
		_n[j+1]=left
		_n[j+2]=right
		_n[j+3]=right
		dir=next

func _collar(s:float) -> void:
	var prev:=Vector3.ZERO
	var rope:=Vector3.ZERO
	for i in STATIONS.size():
		var station:Array=STATIONS[i]
		var p:=Vector3(s*station[1],station[2],station[0])
		var r:float=station[3]
		var tether:=p+Vector3(s*r*.336,r*.97,0.)
		if i>=3 and i<=9:
			_box(tether-Y*.019,Vector3(.157,.065,.228),CARBON,.44)
			_cyl(tether-Z*.072,tether+Z*.072,.041,METAL,6,.041,.74)
		if i>0:
			var a:float=STATIONS[i-1][3]
			_skin(prev,p,a,r,s,HIDE if i<=10 else RUBBER)
			if i<=10:
				_skin(prev,prev.lerp(p,.092),a+.008,lerpf(a,r,.092)+.008,s,CARBON,.52)
			if i>2 and i<=10:
				var ext:=X*s
				_stick(prev+ext*(a-.016),p+ext*(r-.018),.131,.115,CARBON,.54)
				_stick(prev+ext*(a+.047),p+ext*(r+.049),.032,.023,METAL,.47)
				if i==4 or i==8 or i==10:
					for strip in [[.319,.609,BRASS],[.666,.789,CREAM]]:
						var start:float=strip[0]
						var end:float=strip[1]
						_skin(prev.lerp(p,start),prev.lerp(p,end),lerpf(a,r,start)+.005,lerpf(a,r,end)+.005,s,strip[2],.47)
			if i>3 and i<=9:
				var dip:=tether.lerp(rope,.501)+Vector3(s*.021,-.014,.0)
				_cyl(rope,dip,.021,ASH,5,.021,.19)
				_cyl(dip,tether,.021,ASH,5,.021,.19)
			if i<10:
				var outer:Vector3=p-Y*r*.337
				var inner:Vector3=prev-Y*a*.337
				var p1:=outer+Vector3(-p.x*.22,-.391,0.)
				var a1:=inner+Vector3(-prev.x*.22,-.391,0.)
				_quad(inner,outer,p1,a1,THUMB,.48)
				_quad(p1,a1,Vector3(0.,a1.y-.397,prev.z),Vector3(0.,p1.y-.397,p.z),BLACK,.29)
				_quad(outer,inner,Vector3(0.,inner.y,inner.z),Vector3(0.,outer.y,outer.z),RUB,.29)
		prev=p
		rope=tether
	var cap:=Vector3(1.26*s,.255,2.607)
	_cyl(cap-Z*.068,cap+Z*.116,.237,CARBON,12,.183,.4)
	_cyl(cap+Z*.114,cap+Z*.123,.142,HIDE,12,.135,.42)
	_cyl(cap+Z*.125,cap+Z*.161,.092,INK,8,.073,.54)
	_cyl(cap+Z*.161,cap+Z*.176,.056,METAL,6,.049,.75)
	_rim(cap+Z*.129,Z,.154,.015,BRASS,12)
	# Bases of both aft lamp stays are seated on the reinforced collar.
	var base:=Vector3(1.037*s,.748,1.982)
	_chamfer(base,Vector3(.302,.178,.613),.046,.016,CARBON,.45)
	for end in [-1.,1.]:
		_box(base+Z*.207*end+Y*.09,Vector3(.243,.042,.136),METAL,.68)
		_cyl(base+Z*.207*end+Y*.112,base+Z*.207*end+Y*.152,.069,RUBBER,8,.061,.58)

# A lofted, swept cowling. The sides are crowned but the aft face stays flat
# to carry the intake, serial plate and flush latch. Each row is height,
# half beam, depth radius, aft offset, paint and gloss.
func _powerhead(p:Vector3)->void:
	const PROFILE:=[
		[-.399,.194,.214,-.034,CARBON,.57],
		[-.315,.263,.304,.0,RUB,.56],
		[-.248,.292,.341,.019,INK,.74],
		[-.201,.296,.348,.021,METAL,.79],
		[-.154,.312,.359,.029,CARBON,.74],
		[.062,.328,.382,.029,MARINE,.76],
		[.092,.329,.384,.027,CREAM,.68],
		[.137,.33,.384,.021,BRASS,.59],
		[.162,.332,.386,.019,BLACK,.4],
		[.29,.338,.378,.014,SLATE,.83],
		[.391,.302,.324,-.019,HIDE,.8],
		[.443,.256,.246,-.038,METAL,.73],
		[.451,.223,.226,-.044,INK,.6],
		[.468,.203,.198,-.057,MARINE,.71]]
	const SECTION:=[Vector2(-.656,1.),Vector2(.656,1.),Vector2(.891,.893),Vector2(1.,.547),
		Vector2(.965,-.554),Vector2(.692,-.927),Vector2(.176,-1.),
		Vector2(-.176,-1.),Vector2(-.692,-.927),Vector2(-.965,-.554),
		Vector2(-1.,.547),Vector2(-.891,.893)]
	var ring:=PackedVector3Array()
	for k in PROFILE.size():
		var row:Array=PROFILE[k]
		var next:=PackedVector3Array()
		var center:=p+Vector3(0,row[0],row[3])
		for point in SECTION:next.append(center+Vector3(point.x*row[1],0.,point.y*row[2]))
		for i in next.size():
			var j:=(i+1)%next.size()
			if k==0:_tri(center,next[j],next[i],CARBON)
			else:_quad(ring[i],ring[j],next[j],next[i],row[4],row[5])
			if k==PROFILE.size()-1:_tri(center,next[i],next[j],SLATE,.69)
		ring=next

func _motor(p:Vector3,sign_x:float)->void:
	_powerhead(p)
	if _quality>0:
		# Flush top inlet and steel latches, readable over the stern wake.
		var cap:=p+Vector3(.0,.473,-.066)
		_chamfer(cap,Vector3(.281,.024,.273),.032,.008,CARBON,.24)
		for i in 4:
			_box(cap+Y*.015+Z*(i-1.5)*.052,Vector3(.235,.016,.026),SLATE,.64)
		for side:float in [-1.,1.]:
			var latch:=p+Vector3(.193*side,.303,.389)
			_box(latch,Vector3(.048,.081,.017),BLACK,.51)
			_box(latch+Y*.012+Z*.012,Vector3(.035,.039,.016),ZINC,.79)
	var vent:=p+Vector3(.0,.228,.408)
	_box(vent,Vector3(.389,.121,.037),BLACK,.27)
	for i in 3:
		_box(vent+Vector3(.0,i*.034-.032,.023),Vector3(.332,.013,.016),METAL,.71)
	var serial:=p+Vector3(.0,-.049,.411)
	_box(serial,Vector3(.422,.176,.029),BLACK,.53)
	_print(serial+Z*.017,X,Y,"250",.119,CREAM)
	_box(p+Vector3(.0,-.184,.399),Vector3(.11,.027,.042),ZINC,.64)
	for j in [-1.,1.]:
		var cheek:=p+Vector3(j*.327,.227,.031)
		_box(cheek,Vector3(.028,.126,.384),CARBON,.67)
		if _quality>0:
			for i in 5:
				var fin:=cheek+Vector3(.016*j,.0,.063*(i-2))
				_stick(fin-Y*.056-Z*.027,fin+Y*.056+Z*.027,.014,.017,METAL,.76)
			for i in 2:
				var slash:=p+Vector3(j*.329,-.05,.083*i)
				_stick(slash-Y*.081+Z*.037,slash+Y*.081-Z*.037,.011,.046,CREAM,.34)
			_stick(p+Vector3(.172*j,.469,-.183),p+Vector3(.172*j,.469,.037),.017,.012,METAL,.81)
	# Transom bracket, jack plate, steering ram and articulated control loom.
	_stick(p+Vector3(sign_x*.252,-.25,-.101),p+Vector3(sign_x*.393,.137,-.631),.067,.062,METAL,.56)
	_box(p-Z*.409,Vector3(.451,.451,.169),INK,.52)
	_cyl(p-Z*.561,p-Z*.293,.162,RUB,8)
	var neck:=p-Y*.481-Z*.048
	_chamfer(neck,Vector3(.294,.524,.455),.071,.026,STEEL,.62)
	_chamfer(neck-Y*.088+Z*.029,Vector3(.384,.036,.552),.071,.011,INK,.71)
	var launch:=p+Vector3(sign_x*.214,-.236,.312)
	var joint:=p+Vector3(sign_x*.221,-.247,.398)
	_cyl(launch,joint,.068,ZINC,8,-1.,.79)
	_cyl(joint,joint+Z*.004,.053,BLACK,8)
	var axis:=Vector3(p.x,-.158,p.z)
	_cyl(axis-Z*.362,axis+Z*.142,.109,SLATE,9,.091,.79)
	_cyl(axis-Z*.446,axis-Z*.311,.012,STEEL,8,.11,.56)
	_cyl(axis+Z*.124,axis+Z*.336,.094,METAL,8,.059,.89)
	_cyl(axis+Z*.337,axis+Z*.352,.041,CARBON,6,-1.,.74)
	_stick(axis-Z*.109,axis+Z*.09-Y*.289,.047,.138,SLATE,.59)
	for blade in 3:
		var out:=Y.rotated(Z,TAU*blade/3.)
		var roll:=out.cross(Z)*sign_x
		var hub:=axis+Z*.244
		var lip:=hub+out*.218+roll*.068
		var corners:=[hub+out*.054-roll*.047,lip-roll*.097-Z*.044,
			lip+out*.033-roll*.031-Z*.024,lip+out*.017+roll*.037,
			lip+roll*.052+Z*.029,hub+out*.053+roll*.061+Z*.046]
		var root:=hub+out*.146+roll*.027
		var depth:=Z*.021+roll*.008
		for i in corners.size():
			var a:Vector3=corners[i]
			var b:Vector3=corners[(i+1)%corners.size()]
			_tri(root,a,b,ZINC,2.)
			_tri(root-depth,b-depth,a-depth,METAL,2.)
			_quad(a,a-depth,b-depth,b,STEEL,2.)
	if _quality>0:
		var a:=p+Vector3(sign_x*.301,.062,-.111)
		var b:=p+Vector3(sign_x*.397,.146,-.354)
		var c:=p+Vector3(sign_x*.339,.237,-.671)
		var cable:=a
		for i in range(1,6):
			var t:=i*.2
			var end:=a.lerp(b,t).lerp(b.lerp(c,t),t)
			_cyl(cable,end,.036,CARBON,6)
			cable=end

func wheel()->ArrayMesh:
	_rim(Vector3.ZERO,Vector3.BACK,.214,.027,CARBON,16)
	_cyl(Vector3.FORWARD*.077,Vector3.BACK*.039,.057,METAL,8,-1.,.82)
	_cyl(Vector3.BACK*.039,Vector3.BACK*.042,.043,INK,8,-1.,.71)
	for i in 3:
		var p:=Vector3(cos(i*TAU/3.),sin(i*TAU/3.),0)
		_stick(Vector3.ZERO,p*.203,.017,.027,METAL,.81)
	return _out()

func _stowage()->void:
	# Recovery rope, radio and strapped emergency kit. The side benches and
	# footwell leave the pilot's steering and crouch envelopes unobstructed.
	var coil:=Vector3(.786,.973,1.415)
	for j in 3:_rim(coil+Y*(.037*j),Y,.149-.016*j,.022,ASH,12)
	_box(coil+Y*.117,Vector3(.057,.024,.355),CARBON,.31)
	var med:=Vector3(-.758,1.027,1.417)
	_chamfer(med,Vector3(.35,.207,.503),.046,.031,RED,.33)
	_box(med+Y*.015,Vector3(.356,.029,.511),FIRE,.24)
	_box(med+Y*.109,Vector3(.171,.009,.053),CREAM)
	_box(med+Y*.109,Vector3(.053,.009,.171),CREAM)
	for i in [-1.,1.]:
		_box(med+Z*.181*i+Y*.031,Vector3(.362,.162,.048),CARBON,.22)
		_box(Vector3(i*.312,.57,1.466),Vector3(.056,.326,.584),BLACK)
		_box(Vector3(i*.312,.741,1.411),Vector3(.091,.033,.104),METAL,.64)
		var box:=Vector3(.484*i,1.21,-.603)
		_box(box,Vector3(.188,.219,.095),INK,.49)
		for row in 3:
			var switch:=box+Y*(row-1)*.058+Z*.06
			_box(switch,Vector3(.132,.042,.027),STEEL)
			_box(switch+Vector3(-.029,.0,.026),Vector3(.047,.02,.027),AMBER if row==1 else SKY,.42,.76)
		var stay:=Vector3(.744*i,1.378,-.966)
		var handle:=stay+Vector3(.127*i,-.065,.57)
		_cyl(stay,handle,.025,STEEL)
		_cyl(handle,handle-Y*.34,.027,STEEL)
		_cyl(handle.lerp(stay,.18),handle.lerp(stay,.69),.038,CARBON)
		_cyl(handle-Y*.337,handle-Y*.481,.031,METAL,7)
		_cyl(handle-Y*.48,handle-Y*.547,.061,CARBON,7)
	var radio:=Vector3(.482,1.533,-.741)
	_box(radio,Vector3(.281,.163,.16),INK,.36)
	_box(radio+Y*.02+Z*.086,Vector3(.202,.069,.015),TEAL,.51,.54)
	_box(radio+Y*.021+Z*.098,Vector3(.131,.021,.014),GREEN,.46,.72)
	_cyl(radio+X*.09,radio+Vector3(.09,.26,-.033),.013,RUBBER,6)

func _rescue_ring()->void:
	# The throwable buoy clips to two posts ahead of the motor wells.
	var p:=Vector3(.0,1.039,1.841)
	var normal:=(Z+Y*.312).normalized()
	var up:=normal.cross(X)
	_rim(p,normal,.201,.055,RED,24,true)
	_rim(p,normal,.273,.011,ASH,24)
	for j:float in [-1.,1.]:
		var base:=Vector3(.147*j,.774,1.949)
		var clip:=p+X*.147*j+up*.137
		_cyl(base,clip-normal*.057,.019,METAL,6)
		_cyl(clip-normal*.057,clip+normal*.067,.022,CARBON,6)
		_cyl(clip+normal*.067,clip+normal*.083,.032,STEEL,6)
		for axis:Vector3 in [X,up]:
			_cyl(p+axis*.238*j,p+axis*.281*j,.014,CREAM,5)

func hull()->ArrayMesh:
	_box(Vector3(.0,.305,.214),Vector3(2.05,.127,3.861),SLATE,.73)
	for i in range(-5,6):
		_box(Vector3(.164*i,.379,.205),Vector3(.151,.056,3.311),INK,.45)
	_box(Vector3(.0,.347,-2.127),Vector3(1.826,.21,1.53),INK,.44)
	_chamfer(Vector3(.0,.485,-2.231),Vector3(1.43,.275,1.31),.209,.067,SHELL)
	_stick(Vector3(-.52,.628,-2.811),Vector3(.52,.628,-1.71),.071,.033,INK)
	_stick(Vector3(.52,.637,-2.811),Vector3(-.52,.637,-1.71),.071,.033,INK)
	_cyl(Vector3(0,.69,-3.12),Vector3(0,1.041,-3.12),.029,METAL)
	_cyl(Vector3(0,1.041,-3.12),Vector3(0,1.117,-3.12),.076,LAMP,6,-1.,.53,.92)
	# Manual console, angled glass and wiper.
	_chamfer(Vector3(.0,.87,-.983),Vector3(1.38,1.091,.693),.104,.075,HIDE,.42)
	_chamfer(Vector3(.0,1.392,-.974),Vector3(1.5,.146,.757),.124,.034,CARBON)
	_prism(Vector3(.0,1.659,-1.059),X*.722,Y*.209+Z*.051,Z*.022,GLASS,.71)
	_box(Vector3(.0,1.871,-1.006),Vector3(1.567,.039,.063),CARBON,.84)
	_stick(Vector3(-.461,1.446,-1.067),Vector3(.214,1.817,-.98),.024,.021,CARBON)
	_cyl(Vector3(0,1.212,-.743),HANDLE,.057,CARBON)
	_box(Vector3(.071,1.441,-.517),Vector3(.42,.273,.19),BLACK,.64)
	_box(Vector3(.071,1.441,-.409),Vector3(.357,.227,.041),TEAL,.89,.47)
	for i in 4:
		_box(Vector3(.0,1.506-.041*i,-.386),Vector3(.11,.009,.015),GREEN,.39,.67)
		_box(Vector3(.128,1.506-.041*i,-.386),Vector3(.071,.009,.015),GOLD,.34,.59)
	_box(Vector3(.0,1.21,-.606),Vector3(.837,.229,.093),BLACK,.56)
	_box(Vector3(.0,.488,1.85),Vector3(2.06,.571,.19),CARBON,.57)
	_box(Vector3(.0,.746,1.976),Vector3(1.871,.051,.184),METAL,.76)
	_box(Vector3(.0,.767,-.624),Vector3(1.083,.496,.054),CARBON,.29)
	_box(Vector3(.0,.768,-.588),Vector3(.958,.387,.022),RUB,.32)
	_box(Vector3(.0,.911,-.561),Vector3(.231,.043,.039),ZINC,.51)
	_box(Vector3(.0,.395,.436),Vector3(.842,.032,.669),CARBON,.28)
	_chamfer(Vector3(.0,.514,1.472),Vector3(.81,.248,.542),.054,.033,INK,.38)
	_chamfer(Vector3(.0,.664,1.472),Vector3(.82,.095,.559),.051,.027,MARINE,.42)
	for i in 3:_box(Vector3(.0,.722,1.478+.082*(i-1)),Vector3(.527,.017,.031),RUBBER,.21)
	if _quality>0:
		_stowage()
		_rescue_ring()
	for j in [-1.,1.]:
		_collar(j)
		_motor(Vector3(.453*j,.573,2.353),j)
		var p:=Vector3(.744*j,1.33,-.981)
		var a:=p+Vector3.UP*.539
		var b:=p+Vector3(0,.0,-.45)
		_cyl(p,a,.039,SLATE,7,-1.,.63)
		_cyl(b,a,.033,SLATE,7,-1.,.72)
		_box(p+Vector3(.0,.111,.116),Vector3(.167,.148,.241),RUB,.58)
		_box(p+Vector3(.0,.162,.116),Vector3(.177,.047,.25),GREEN if j>0 else FIRE,.42,.97)
		var support:=Vector3(.832*j,.357,-.362)
		var arm:=support+Vector3(0.,.918,-.039)
		_cyl(support,arm,.031,INK,6)
		_cyl(arm,p,.032,INK,6)
		var bench:=Vector3(.829*j,.646,1.397)
		_chamfer(bench,Vector3(.576,.49,.806),.043,.033,HIDE)
		_chamfer(bench+Vector3.UP*.241,Vector3(.597,.094,.83),.049,.018,RUBBER)
		_box(bench+Y*.177,Vector3(.583,.033,.819),CARBON)
		_box(bench+Y*.074+Z*.409,Vector3(.147,.163,.031),INK)
		_box(bench+Y*.082+Z*.434,Vector3(.102,.08,.019),METAL,.61)
		for off in [-.252,.252]:
			_box(bench+Vector3(0.,.256,off),Vector3(.604,.084,.061),BLACK)
			_box(bench+Vector3(.283*j,.118,off),Vector3(.046,.266,.073),BLACK)
			_box(bench+Vector3(.0,.297,off),Vector3(.071,.043,.052),ZINC)
		var base:=Vector3(1.037*j,.87,1.775)
		var top:=Vector3(1.011*j,1.461,1.996)
		_cyl(base,top,.045,STEEL,7,-1.,.66)
		var brace:=base+Z*.414
		_cyl(brace,top,.034,STEEL,7,-1.,.61)
		_cyl(brace.lerp(top,.24),brace.lerp(top,.62),.042,INK,6)
		_box(top-Y*.082,Vector3(.221,.052,.222),CARBON,.37)
		_box(top,Vector3(.192,.155,.191),RUB,.61)
		_box(top+Y*.088,Vector3(.209,.035,.211),CARBON,.36)
		_box(top+Z*.102,Vector3(.141,.078,.035),FIRE,.62,1.)
		_box(top+Z*.122,Vector3(.104,.027,.008),Color("ffbea1"),.62,.98)
		if _quality>0:
			for side:float in [-1.,1.]:
				var eye:=top+X*.085*side+Z*.112
				_cyl(eye-Y*.084,eye+Y*.09,.011,STEEL,5)
				_cyl(eye+Y*.09,eye+Y*.098-Z*.203,.009,SLATE,5)
		if j<0.:
			_cyl(top,top+Vector3(.0,1.329,.113),.016,CARBON,5,.008,.4)
			_cyl(top,top+Vector3.UP*.287,.031,CARBON,5,.021,.4)
		else:
			_cyl(top,top+Vector3.UP*.298,.024,INK,6)
			_cyl(top+Vector3.UP*.298,top+Vector3.UP*.426,.057,LAMP,6,.043,.45,.92)
		var dial:=Vector3(.272*j,1.22,-.564)
		_cyl(dial,dial+Vector3.BACK*.044,.099,STEEL,12,-1.,.58)
		_cyl(dial+Z*.044,dial+Z*.046,.083,CARBON,12)
		for i in range(-3,4):
			var q:=Y.rotated(Z,i*.582)
			_stick(dial+Z*.048+q*.059,dial+Z*.048+q*.081,.008,.013,GLOW,.35,.44)
		_stick(dial+Vector3.BACK*.046,dial+Vector3(.059*j,.044,.047),.017,.019,FIRE)
	return _out()

func torso()->ArrayMesh:
	# Twin ash stripes identify the pilot from the chase camera.
	_box(Vector3(0.,.235,.0),Vector3(.416,.562,.267),SHELL,.23)
	_box(Vector3(0.,.094,.0),Vector3(.369,.176,.251),CARBON,.22)
	_box(Vector3(0.,.341,.078),Vector3(.396,.331,.195),RUBBER,.24)
	_box(Vector3(0.,.563,-.016),Vector3(.167,.145,.151),CARBON,.21)
	_box(Vector3(0.,.334,.144),Vector3(.309,.244,.085),INK,.24)
	for side in [-1.,1.]:
		_box(Vector3(side*.161,.508,.0),Vector3(.105,.072,.282),WEB,.19)
		_box(Vector3(side*.161,.421,.154),Vector3(.067,.169,.043),WEB,.18)
		_box(Vector3(side*.161,.449,.182),Vector3(.067,.052,.017),METAL,.48)
		_box(Vector3(side*.145,.170,.144),Vector3(.111,.101,.091),INK,.24)
		_box(Vector3(side*.145,.198,.195),Vector3(.113,.039,.02),WEB,.21)
		_box(Vector3(side*.123,.468,.168),Vector3(.049,.113,.042),BRASS,.39)
		_box(Vector3(side*.123,.468,.191),Vector3(.052,.047,.009),CREAM,.52)
		for i in 3:
			_box(Vector3(side*.078,.267+.033*i,.19),Vector3(.115,.014,.018),WEB,.12)
	for i in 2:
		_box(Vector3(.121+.056*i,.547,.02),Vector3(.022,.009,.247),ASH,.26)
	_box(Vector3(.0,.116,.134),Vector3(.351,.063,.074),RUBBER,.21)
	_box(Vector3(.0,.117,.176),Vector3(.093,.043,.019),METAL,.42)
	var radio:=Vector3(-.177,.401,.158)
	_box(radio,Vector3(.066,.137,.07),BLACK)
	_box(radio+Vector3(.0,.047,.039),Vector3(.039,.018,.009),GREEN,.3,.61)
	_stick(radio+Y*.061,radio+Y*.223-Z*.026,.012,.014,SLATE,.29)
	return _out()

func head()->ArrayMesh:
	# Forward is -Z. The helmet keeps a flat visor and squared ear protection.
	_box(Vector3(.0,.116,-.007),Vector3(.323,.27,.286),SKIN,.29)
	_box(Vector3(.0,.255,.006),Vector3(.36,.09,.33),BLACK,.27)
	_box(Vector3(.0,.193,.112),Vector3(.345,.102,.116),INK,.25)
	_box(Vector3(.0,.046,.129),Vector3(.326,.168,.083),CARBON,.28)
	_box(Vector3(.0,.166,-.143),Vector3(.333,.081,.032),CARBON,.31)
	_box(Vector3(.0,.166,-.162),Vector3(.277,.05,.013),GLASS,.84)
	_box(Vector3(.0,.107,-.148),Vector3(.041,.038,.026),SKIN.darkened(.08),.28)
	_box(Vector3(.0,.05,-.152),Vector3(.057,.01,.008),SKIN.darkened(.39),.28)
	for side in [-1.,1.]:
		_box(Vector3(.162*side,.122,.043),Vector3(.036,.127,.138),SLATE,.23)
		_box(Vector3(.168*side,.124,.05),Vector3(.024,.076,.09),INK,.32)
		_box(Vector3(.082*side,.303,.046),Vector3(.026,.006,.165),RUB,.26)
		_box(Vector3(.082*side,.262,.178),Vector3(.053,.026,.029),ASH,.41)
		if _quality==3:
			_box(Vector3(.129*side,.169,.179),Vector3(.031,.091,.014),RUBBER,.36)
			_box(Vector3(.129*side,.151,.188),Vector3(.022,.014,.008),METAL,.67)
	return _out()

func leg(lower:bool)->ArrayMesh:
	# Bone meshes extend from Y = 0 to Y = 1 in their articulated frames.
	if lower:
		_box(Vector3(0.,.48,0.),Vector3(.163,.96,.17),RUBBER,.22)
		_box(Vector3(0.,.926,0.),Vector3(.174,.185,.183),INK,.26)
	else:
		_box(Vector3(0.,.49,0.),Vector3(.18,1.02,.183),SHELL,.25)
		_box(Vector3(0.,.827,0.),Vector3(.183,.217,.188),RUBBER,.25)
	return _out()

func arm(lower:bool)->ArrayMesh:
	if lower:
		_box(Vector3(0.,.504,0.),Vector3(.145,.99,.143),SHELL,.24)
		_box(Vector3(0.,.895,0.),Vector3(.147,.147,.148),INK,.19)
	else:
		_box(Vector3(0.,.45,0.),Vector3(.162,1.07,.164),SHELL,.25)
		_box(Vector3(0.,.13,0.),Vector3(.173,.377,.174),WEB,.21)
		_box(Vector3(0.,.916,0.),Vector3(.147,.194,.147),INK,.24)
	return _out()

func glove()->ArrayMesh:
	_box(Vector3(0.,.0,-.013),Vector3(.112,.135,.117),CARBON,.21)
	_box(Vector3(0.,.018,.042),Vector3(.102,.077,.028),SHELL,.24)
	_box(Vector3(0.,-.037,-.062),Vector3(.076,.056,.049),THUMB,.21)
	return _out()

func boot()->ArrayMesh:
	_box(Vector3(0.,.058,-.052),Vector3(.164,.101,.289),CARBON,.24)
	_box(Vector3(0.,.126,-.001),Vector3(.167,.141,.166),INK,.24)
	_box(Vector3(0.,.019,-.054),Vector3(.169,.032,.295),BLACK,.19)
	return _out()
