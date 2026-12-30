## Isolation 03. Child of the offline mesh workbench. Each function appends
## hardware to its host's draw batch, in metres and local mounting axes.
extends "vault_forms.gd"

const AIR:=Color("beebee")
const MILK:=Color("c5cec5")
const STONE:=Color("647876")
const ENAMEL:=Color("79918b")
const SMOKE:=Color("455762")
const PLATE:=Color("31404a")
const DEEP:=Color("1a252f")
const INK:=Color("10181d")
const DARK:=Color("080f14")
const BARE:=Color("9badad")
const SEAL:=Color("15272a")
const LAKE:=Color("166163")
const COLD:=Color("449197")
const CYAN:=Color("6ed2cb")
const RUST:=Color("95452e")
const BRONZE:=Color("b27139")
const GOLD:=Color("e19e4e")
const HONEY:=Color("ffb465")
const IVORY:=Color("f6eed4")
const WINE:=Color("7c3431")
const HALF:=PI*.5
const I:=Basis.IDENTITY

# Face of a punched steel vent and extruded lip. Deep outer band is the
# rubber seal under the frame. The louvers are tilted to catch ceiling light.
func _vent(at:Vector3,width:float,pitch:float,slats:int,colour:Color=PLATE)->void:
	var h:=pitch*(slats+.62)
	box(at,Vector3(width+pitch,h+pitch,.024),colour,STEEL)
	tile(at+Z*.0127,X*width,Y*h,DARK,SHADE)
	for j in slats:
		var center:=at+Y*((j-.5*(slats-1))*pitch)+Z*.018
		tile(center,X*(width-.014),Vector3(0.,pitch*.53,-.011),colour,STEEL)

func _tag(at:Vector3,width:float,height:float,colour:Color=MILK)->void:
	tile(at,X*width,Y*height,colour,PAPER)
	for i in 11:
		tile(at+Vector3((float(i)-5.)*width*.075,0.,.0006),X*width*(.052 if (23*i)%7>2 else .019),Y*(height*.59),DEEP,SHADE)

func _valve(at:Vector3,r:float,colour:Color=RUST)->void:
	barrel(at,Z,r*.46,r*.85,PLATE,STEEL,8)
	barrel(at+Z*r*.57,Z,r*.27,r*.54,BARE,STEEL,8)
	var mid:=at+Z*r*.88
	hoop(mid,Z,r,.102*r,colour,PAINT,16,4)
	for k in 3:
		var d:=Vector3(cos(float(k)*2.094),sin(float(k)*2.094),0.)
		beam(mid,mid+d*r,r*.161,r*.11,colour)
	barrel(mid+Z*.012,Z,r*.236,.031,SMOKE,STEEL,6)

func _dial(at:Vector3,r:float,angle:float)->void:
	barrel(at,Z,r,.047,DEEP,STEEL,16)
	disc(at+Z*.024,Z,r*.899,MILK,PAINT,18)
	ring(at+Z*.025,Z,r*.76,r*.038,STONE,PAINT,18)
	var needle:=Basis(Z,angle)
	tile(at+Z*.026+needle.x*r*.281,needle.x*r*.89,needle.y*r*.09,WINE,PAINT)

func entry()->void:
	# A hydraulic bypass manifold on each jamb, with pressure dials, incoming
	# supply and e-stop. Keep clear of the scanner camera at its inmost point.
	for sig in [-1,1]:
		var s:=float(sig)
		origin(Vector3(3.16*s,0.,1.326))
		box(Y*1.515-Z*.02,Vector3(1.098,.675,.138),DEEP,STEEL)
		plate(Y*1.515+Z*.042,Vector3(1.05,.621,.069),.048,SMOKE,STEEL,I,1)
		box(Y*1.466+Z*.078,Vector3(.933,.368,.045),PLATE,STEEL)
		for k in [-1,1]:
			var tap:=Vector3(float(k)*.256,1.459,.118)
			_valve(tap,.119,RUST if k==sig else DEEP)
			_dial(tap+Vector3(0,.273,-.024),.063,.93*k)
			rod(tap-Y*.141,tap-Y*.649,.027,BARE,STEEL,7)
			rod(tap-Y*.641,tap-Y*.641-Z*.076,.028,STONE,STEEL,7)
			for h in [.217,.433]:barrel(tap-Y*h,Y,.041,.065,BRONZE,BRASS,7)
		_tag(Vector3(0.,1.746,.08),.257,.05)
		_vent(Vector3(s*1.024,1.728,-.016),.562,.043,13)
		for k in 2:
			var head:=Vector3(s*(.902+k*.144),2.128,-.01)
			var line:=DEEP if k==0 else SMOKE
			wire([head,head+Y*.42,head+Vector3(.146*s,.575,0),head+Vector3(.146*s,1.227,0)],.042,line)
			box(head+Y*.131,Vector3(.123,.067,.112),BARE,STEEL)
		# C-channel cable tray at floor level.
		box(Vector3(0,.239,.097),Vector3(1.517,.079,.162),INK,STEEL)
		for k in 14:
			tile(Vector3(-.681+k*.104,.239,.182),X*.064,Y*.041,GOLD,PAINT)
		reset()
		for k in 2:
			var x:=(2.317+.84*k)*s
			tile(Vector3(x,.003,3.467),X*.543,-Z*3.714,PLATE,STEEL)
			for h in 39:
				tile(Vector3(x,.004,1.689+.093*h),X*.497,-Z*.028,INK,SHADE)
		# Upper service shutter and the rectangular track guides.
		for k in 3:
			var p:=Vector3(s*(1.911+.551*k),3.881,1.273)
			box(p,Vector3(.473,.349,.126),SMOKE,STEEL)
			_vent(p+Z*.07,.383,.036,6,PLATE)
		for k in 4:
			var z:=.979+k*.67
			tile(Vector3(1.655*s,.004,z),X*.116,-Z*.028,STONE)
		# Outer fixed gussets at knee and shoulder. Handwheel access between.
		for h in [.316,3.354]:
			box(Vector3(2.361*s,h,1.35),Vector3(.417,.165,.091),INK,STEEL)
			for k in 3:
				var p:=Vector3(s*(2.234+k*.127),h,1.404)
				tile(p,Vector3(.043*s,.116,0),X*.064,GOLD)
				if k==0 or k==2:disc(p+Z*.009,Z,.019,DEEP,SHADE,6)

func leaf(sig:int)->void:
	var s:=float(sig)
	var center:=Vector3(0,1.86,.665)
	# Recessed turbine blades, registration scale and paint witness line.
	half_band(center,.568,.018,.013,sig,BARE,STEEL,32)
	half_band(center,.269,.045,.022,sig,INK,SHADE,24)
	half_band(center+Z*.008,.164,.018,.031,sig,BRONZE,BRASS,22)
	for i in 35:
		var a:=PI*((i+.5)/35.-.5)+(0. if s>0. else PI)
		var d:=Basis(Z,a)
		var r:=.038 if i%5==2 else .019
		tile(center+d.x*(.548-.5*r)+Z*.007,d.x*r,d.y*.008,GOLD if i%5==2 else STONE)
	for i in 14:
		var a:=PI*((i+.5)/14.-.5)+(0. if s>0. else PI)
		var d:=Basis(Z,a)
		tile(center+d.x*.345+Z*.029,d.x*.138,d.y*.012,INK,SHADE)
		tile(center+d.x*.73+Z*.005,d.y*.058,d.x*.014,STONE,STEEL)
	for h in [.508,1.04,2.681,3.245]:
		var p:=Vector3(.503*s,h,.696)
		# Receiving collar of the exposed bolt. Two ribbed retainer clamps.
		box(p+Vector3(.148*s,0,-.035),Vector3(.197,.222,.114),PLATE,STEEL)
		for k in [-1,1]:
			var q:=p+Vector3((.153+.071*k)*s,0.,.014)
			box(q,Vector3(.027,.191,.045),BARE,STEEL)
			for v in [-1,1]:disc(q+Vector3(0,.068*v,.024),Z,.011,INK,SHADE,6)
		for k in 4:
			tile(p+Vector3(s*(.283+.029*k),.0,-.031),Y*.093,X*.012,INK,SHADE)
		for k in [-1,1]:
			tile(p+Vector3(-.192*s,.104*k,-.066),X*.512,Y*.013,BARE)
	for h in [.687,2.975]:
		plate(Vector3(1.376*s,h,.514),Vector3(.692,.196,.028),.019,PLATE,STEEL,I,1)
		for i in 8:tile(Vector3((1.132+i*.067)*s,h,.532),Vector3(.061*s,.121,0.),X*.039,GOLD if i%3 else BRONZE)
	for h in [1.227,2.453]:
		box(Vector3(1.373*s,h,.52),Vector3(.828,.06,.054),INK,STEEL)
		tile(Vector3(1.381*s,h,.551),X*.644,Y*.009,BARE,STEEL)
	for h in [.312,3.335]:
		_tag(Vector3(1.435*s,h,.552),.294,.076)
	# Hinged locking dog on the outer rail.
	for h in [1.13,1.844,2.574]:
		var p:=Vector3(1.844*s,h,.525)
		plate(p,Vector3(.227,.405,.124),.021,PLATE,STEEL,I,1)
		barrel(p+Z*.083,Y,.054,.292,SMOKE,STEEL,8)
		for k in [-1,1]:
			barrel(p+Y*.094*k+Z*.083,Y,.063,.067,BRONZE,BRASS,8)

func piston(sig:int)->void:
	var s:=float(sig)
	var axis:=X*s
	for h in [.508,1.04,2.681,3.245]:
		var c:=Vector3(0,h,.653)
		for x in [.024,.101,.201,.443]:
			sleeve(c+axis*x,axis,.0715,.006,INK,SHADE,18 if h>.55 else 24)
		for x in [.031,.085]:
			sleeve(c+axis*x,axis,.08,.006,BARE,CYLINDER,18 if h>.55 else 24)
		sleeve(c+axis*.068,axis,.0794,.003,BRONZE,SHADE,18 if h>.55 else 24)
		# Numbered witness marks on the linear travel band.
		for k in 9:
			var p:=c+axis*(.241+.019*k)+Z*.0693
			tile(p,X*.0029,Y*(.022 if k%4==0 else .012),DEEP,SHADE)
		disc(c+axis*.162+Z*.071,Z,.013,INK,SHADE,8)
		disc(c+axis*.162+Z*.072,Z,.008,BRONZE,BRASS,6)
		tile(c+axis*.162+Z*.073,X*.009,Y*.0022,INK,SHADE)

func iris()->void:
	# Air fins on both side panels, an illuminated seal and a real aperture
	# beneath the front glass. Status lines are evaluated by the screen shader.
	for signum in [-1,1]:
		var s:=float(signum)
		for k in 9:
			var p:=Vector3(s*.212,.035+.021*k,-.041)
			box(p,Vector3(.027,.013,.134),PLATE,STEEL)
			tile(p+s*X*.014,Y*.005,Z*.116,STONE,STEEL)
		var edge:=X*s*.155
		rod(edge+Vector3(0.,-.326,-.016),edge+Vector3(0.,-.399,-.016),.019,INK,STEEL,8)
		for k in 4:barrel(edge+Vector3(0.,-.326-.012*k,-.016),Y,.022,.006,SMOKE,STEEL,8)
		# Corner glyphs around the physical screen pocket.
		for y in [-1,1]:
			var c:=Vector3(.164*s,-.149+.103*y,.119)
			tile(c-X*.013*s,X*.029,Y*.0024,CYAN,SCAN)
			tile(c-Y*.009*y,X*.0024,Y*.019,CYAN,SCAN)
		for k in 3:
			var a:=Vector3((.125+.006*k)*s,-.096,.121)
			tile(a,X*.003,Y*(.004+.003*k),CYAN,STATUS)
		for k in 6:
			var y:=-.237+k*.008
			tile(Vector3(.148*s,y,.121),X*.007,Y*.0036,SMOKE,SCAN)
	# Secondary emitter windows in two corners reflect the reader status.
	var center:=Vector3(0,.089,.119)
	for k in 10:
		var a:=Basis(Z,k*TAU/10.)
		var c:=center+a.x*.025+Z*.0608
		tile(c,(a.x*.016+a.y*.012),a.y*.0067,SMOKE,OPTIC)
	for k in 54:
		var a:=Basis(Z,k*TAU/54.)
		tile(center+a.x*.1202+Z*.031,a.x*.003,a.y*.0024,SMOKE,STEEL)
	ring(center+Z*.0601,Z,.032,.0009,LAKE,SCAN,44)
	ring(center+Z*.0621,Z,.0131,.0014,AIR,SCAN,34)
	for y in [-.295,.273]:
		for k in 13:
			tile(Vector3((k-6)*.012,y,.095),X*.005,Y*.018,DARK,SHADE)
	for k in 2:
		var q:=Vector3(-.023+.046*k,-.262,.118)
		tile(q,X*.035,Y*.0034,CYAN,STATUS)
	# Dual optics symbol, etched on the lower lip.
	var c:=Vector3(0.,-.123,.122)
	for k in [-1,1]:
		var prev:=c-.018*X
		for i in range(1,11):
			var p:=c+Vector3((i-5)*.0036,k*.0064*sin(i*PI*.1),0)
			beam(prev,p,.0012,.0012,CYAN,SIGN)
			prev=p
	disc(c,Z,.004,CYAN,STATUS,12)

func tunnel()->void:
	# The return path remains visible when he takes off the visor.
	for side in [-1,1]:
		origin(Vector3(side*4.904,0,4.79),Basis(Y,-side*HALF))
		for k in 3:
			var x:=(k-1)*1.96
			box(Vector3(x,2.048,.0),Vector3(1.669,3.337,.131),PLATE,STEEL)
			_vent(Vector3(x,2.647,.083),1.471,.104,8,SMOKE)
			tile(Vector3(x,1.566,.071),X*1.614,Y*.18,BRONZE)
			tile(Vector3(x,1.437,.071),X*1.614,Y*.024,BARE)
			box(Vector3(x,1.211,.101),Vector3(.979,.08,.245),INK,STEEL)
		reset()
		var s:=float(side)
		for k in 4:
			var p:=Vector3(s*(1.156+k*.586),1.988,7.543)
			box(p,Vector3(.518,3.04,.116),SMOKE,STEEL)
			tile(p-Z*.061,Y*2.731,X*.026,AIR,LAMP)
		for k in 5:
			var z:=1.68+k*1.32
			beam(Vector3(4.3*s,3.249,z),Vector3(2.99*s,4.57,z),.163,.177,SMOKE,STEEL)
			tile(Vector3(4.121*s,.002,z),X*.321,-Z*.083,BRONZE)

# Tactical overlay folds around the same aisle and is removed by the EMP.
func seal()->void:
	for side in [-1,1]:
		var s:=float(side)
		# Two mounting struts form a chamfered inset around the rear gate.
		for k in 3:
			var z:=-4.609+.091*k
			var a:=Vector3(s*(1.573+.083*k),2.617,z)
			var b:=Vector3(s*(1.002+.076*k),3.203,z)
			beam(a,b,.102,.099,[PLATE,BARE,INK][k],STEEL)
			beam(a,a-Y*2.563,.1,.097,[PLATE,BARE,INK][k],STEEL)
			if k==2:
				beam(a+Z*.052,b+Z*.052,.035,.017,HONEY,LAMP)
				beam(a+Z*.052,a-Y*1.377+Z*.052,.035,.017,HONEY,LAMP)
		var shaft:=Vector3(.294*s,1.612,-4.621)
		box(shaft,Vector3(.14,2.817,.16),PLATE,STEEL)
		barrel(shaft+Z*.107,Y,.042,2.756,SMOKE,STEEL,8)
		for k in 5:
			var c:=shaft+Z*.145+Y*(k-2)*.548
			box(c,Vector3(.142,.105,.071),DEEP,STEEL)
			tile(c+Z*.039,X*.074,Y*.017,BRONZE)
		for k in 6:
			var q:=Vector3(1.344*s,.417+.484*k,-4.711)
			for i in 3:
				tile(q+Vector3(.0,.056*(i-1),0),X*.061,Y*.016,BRONZE if i==0 else STONE)
		# Armoured hard cases, each pair protected by a rubber foot and latch.
		for k in 3:
			var z:=-1.758-1.176*k
			origin(Vector3(1.318*s,0,z),Basis(Y,-s*HALF))
			var xwidth:=.501
			plate(Vector3(0,.461,-.023),Vector3(.961,.794,.049),.043,PLATE,STEEL,I,1)
			plate(Vector3(0,.344,-.002),Vector3(.872,.451,.037),.041,DEEP,STEEL,I,1)
			for r in 3:
				box(Vector3(0,.244+.105*r,.018),Vector3(.747,.063,.043),SMOKE,STEEL)
			box(Vector3(0,.677,.017),Vector3(.422,.112,.041),INK,SHADE)
			box(Vector3(0,.697,.041),Vector3(.359,.041,.044),BARE,STEEL)
			_tag(Vector3(.313,.694,.023),.135,.066)
			for j in [-1,1]:
				var x:=(xwidth-.057)*float(j)
				box(Vector3(x,.47,.026),Vector3(.063,.846,.046),INK)
				box(Vector3(x,.763,.042),Vector3(.083,.161,.038),STONE,STEEL)
				tile(Vector3(x,.791,.063),X*.057,Y*.037,GOLD)
				box(Vector3(x,.104,.032),Vector3(.081,.131,.041),PLATE,STEEL)
			for r in 5:
				box(Vector3((r-2)*.176,.874,-.291),Vector3(.071,.031,.473),SMOKE,STEEL)
			reset()
			for i in 2:
				var p:=Vector3(1.977*s,1.13+.163*i,z)
				rod(p-Z*.573,p+Z*.573,.053,[INK,SMOKE][i],STEEL,8)
			var start:=Vector3(s*2.049,2.641,z-.382)
			wire([start,start+Vector3(-.09*s,.31,.244),start+Vector3(-.122*s,.38,.72),start+Vector3(-.27*s,.55,.93)],.031,INK)
			var a:=Vector3(1.982*s,2.762,z-.54)
			beam(a,a+Vector3(-.533*s,.548,0.),.125,.158,SMOKE,STEEL)
		for k in 3:
			var p:=Vector3(s*(1.618+.104*k),3.271,-2.83)
			barrel(p,Z,.044,3.784,INK,STEEL,8)
		# Keep the midline clear behind the trigger hand and the visor.
		tile(Vector3(s*1.134,.002,-3.028),X*.037,Z*3.418,BRONZE)
		for k in 10:
			var p:=Vector3(s*1.032,.003,-1.375-.34*k)
			tile(p,X*.129,Z*.026,STONE)

func _bedside(at:Vector3)->void:
	# Light bed, rolled blanket and a privacy curtain pushed to its foot.
	# The counter near the pillow is the one warm island in this room.
	origin(at,Basis(Y,-.16))
	for s in [-1,1]:
		for k in [-1,1]:
			var p:=Vector3(s*.427,.078,k*.891)
			barrel(p,X,.071,.048,INK,PAINT,8)
			box(p+Y*.189,Vector3(.066,.331,.066),SMOKE,STEEL)
		box(Vector3(s*.435,.271,0),Vector3(.054,.056,1.826),STONE,STEEL)
	plate(Y*.466,Vector3(1.081,2.166,.123),.079,BARE,STEEL,Basis(X,-HALF),1)
	plate(Y*.585,Vector3(1.047,2.143,.171),.093,STONE,CLOTH,Basis(X,-HALF),2)
	plate(Y*.711-Z*1.056,Vector3(1.079,.693,.096),.088,SMOKE,STEEL,I,2)
	tile(Y*.912-Z*.983,X*.846,Y*.071,LAKE,PAINT)
	for x in [-.449,.449]:
		rod(Vector3(x,.522,1.081),Vector3(x,.868,1.081),.055,SMOKE,STEEL,8)
	rod(Vector3(-.449,.872,1.081),Vector3(.449,.872,1.081),.036,BARE,STEEL,8)
	plate(Vector3(.015,.778,-.713),Vector3(.737,.458,.181),.124,IVORY,CLOTH,Basis(Y,.082)*Basis(X,-1.461),3)
	# Sewn cover, top folds and stripes curve down with the fabric.
	var r:=[-.574,-.553,-.525,-.466,-.311,-.154,.004,.161,.296,.424,.508,.551,.586]
	for j in 16:
		var lines:=[]
		for k in 2:
			var z:=-.455+float(k+j)*.089
			var line:=[]
			for x in r:
				var y:float=.741+.031*sin(x*11.+z*3.41)+.019*cos(x*17.+z*7.14)-maxf(.0,absf(x)-.499)*4.66
				line.append(Vector3(x,y,z))
			lines.append(line)
		for i in r.size()-1:
			var a:Vector3=lines[0][i]
			var b:Vector3=lines[0][i+1]
			var c:Vector3=lines[1][i+1]
			var d:Vector3=lines[1][i]
			var colour:=WINE if j in [3,12] else (MILK if j in [2,13] else LAKE)
			quad(a,d,c,b,colour,CLOTH)
			if j==0:quad(b,a,a-Y*.095,b-Y*.095,STONE,CLOTH)
			elif j==15:quad(d,c,c-Y*.104,d-Y*.104,SEAL,CLOTH)
	for k in range(2):
		var m:=Vector3(.138-.236*k,.062,1.311+.039*k)
		plate(m,Vector3(.144,.266,.044),.064,SMOKE,PAINT,Basis(Y,.17*k)*Basis(X,-HALF),2)
		plate(m+Vector3(0,.034,.052),Vector3(.154,.139,.054),.051,LAKE,CLOTH,Basis(Y,.17*k)*Basis(X,-HALF),1)
	# A duffel pushed under the cot.
	plate(Vector3(-.008,.217,.632),Vector3(.534,.323,.771),.117,PLATE,CLOTH,I,2)
	for k in [-1,1]:
		box(Vector3(.156*k,.218,1.027),Vector3(.048,.291,.041),STONE,CLOTH)
	wire([Vector3(-.155,.29,1.038),Vector3(-.097,.21,1.077),Vector3(.089,.212,1.076),Vector3(.155,.29,1.038)],.019,DEEP)
	# Curtain track and the pulled-back curtain. Pleats have real silhouettes.
	barrel(Vector3(.751,2.352,-.017),Z,.024,2.579,BARE,STEEL,8)
	for k in [-1,1]:
		barrel(Vector3(.747,1.373,k*1.223),Y,.025,1.954,STONE,STEEL,8)
		barrel(Vector3(.747,.36,k*1.223),Y,.066,.722,PLATE,STEEL,8)
	var pleats:=[]
	for j in 18:
		var z:=-1.201+.091*j
		var fold:=.057*cos(2.468*j)
		var q:=[]
		for h in [.287,.394,1.364,1.421,2.091,2.244]:
			var y:float=h
			var d:=sin(y*1.36+.114*j)
			var x:=.748+fold+.061*d
			q.append(Vector3(x,y+.023*cos(j*1.62),z-.11*d))
		if j>0:
			for k in 5:quad(pleats[k],q[k],q[k+1],pleats[k+1],LAKE if k in [0,2,4] else ENAMEL,CLOTH)
		if j%3==0:barrel(q[-1]+Y*.052,Y,.022,.149,STONE,STEEL,6)
		pleats=q
	reset()
	# Amber task lamp, mug and slightly askew notebooks.
	origin(Vector3(2.91,0.,-7.256),Basis(Y,-.211))
	box(Vector3(0,.393,0),Vector3(.651,.736,.633),PLATE,STEEL)
	for k in 3:
		box(Vector3(0,.197+.216*k,.308),Vector3(.591,.192,.063),STONE,STEEL)
		box(Vector3(0,.217+.216*k,.348),Vector3(.297,.026,.044),DEEP)
	box(Y*.811,Vector3(.711,.091,.705),MILK)
	var foot:=Vector3(.127,.897,-.136)
	barrel(foot,Y,.121,.052,DEEP,STEEL,14)
	wire([foot,foot+Vector3(.017,.327,-.01),foot+Vector3(-.024,.447,.027),foot+Vector3(-.179,.492,.168)],.021,SMOKE)
	var bulb:=foot+Vector3(-.201,.446,.183)
	var pole:=Vector3(-.223,-.907,.312).normalized()
	barrel(bulb,pole,.053,.131,BRONZE,STEEL,16,.161)
	disc(bulb+pole*.067,pole,.147,HONEY,LAMP,18)
	oval(bulb+pole*.069,Vector3(.061,.043,.062),IVORY,LAMP,9,4)
	for k in 3:
		box(Vector3(-.113,.878+.029*k,.184),Vector3(.211,.027,.31),[WINE,MILK,LAKE][k],PAPER,Basis(Y,-.083+.092*k))
	barrel(Vector3(.154,.941,.17),Y,.053,.167,IVORY,PAINT,10)
	hoop(Vector3(.211,.948,.167),Z,.042,.008,STONE,PAINT,10,4)
	reset()

func _observation()->void:
	# The light on the far side of the observation glass recedes behind
	# the ceiling, with anti-glare fins ahead of the sill.
	for i in 3:
		var x:=(i-1)*1.417
		var head:=Vector3(x,3.198,-10.726)
		box(head,Vector3(1.389,.278,.226),PLATE,STEEL)
		_vent(head+Z*.117,1.283,.039,4,SMOKE)
		tile(head+Vector3(0,-.129,.119),X*1.253,Y*.013,AIR,LAMP)
		box(Vector3(x,.636,-10.816),Vector3(1.386,.873,.514),PLATE,STEEL)
		_vent(Vector3(x,.599,-10.533),1.16,.047,8,SMOKE)
	for k in 6:
		var p:=Vector3(-1.846+k*.74,1.915,-10.789)
		box(p-Y*.072,Vector3(.522,.117,.112),PLATE,STEEL)
		tile(p-Y*.069+Z*.06,X*.41,Y*.017,CYAN,LAMP)
		wire([p-Y*.154,p-Y*.326+Z*.107,p+Vector3(.056,.0,.146)-Y*.426,p+Vector3(.118,.0,.146)-Y*.61],.016,SMOKE)
	box(Vector3(0,1.124,-10.629),Vector3(4.497,.132,.537),SMOKE,STEEL)
	tile(Vector3(0,1.115,-10.355),X*4.324,Y*.027,COLD,LAMP)
	for s in [-1,1]:
		var x:float=2.298*s
		box(Vector3(x,2.246,-10.788),Vector3(.163,2.573,.287),PLATE,STEEL)
		tile(Vector3(x,2.237,-10.64),X*.046,Y*2.14,AIR,LAMP)
		box(Vector3(x,3.788,-10.8),Vector3(.489,.293,.211),PLATE,STEEL)
		tile(Vector3(x,3.784,-10.689),X*.383,Y*.065,CYAN,LAMP)
	# Long setback so the text reads against a plain dark surface.
	box(Vector3(0,3.802,-10.919),Vector3(3.682,.544,.154),DEEP,STEEL)
	tile(Vector3(0,3.67,-10.831),X*2.95,Y*.01,COLD)

func _pendant()->void:
	# Existing examination lamp is a six-petal head. Tilt the emitting face
	# toward the bed, separate reflectors and feed it from the ceiling arm.
	var lamp:=Vector3(-1.36,2.003,-5.834)
	var spin:=Basis.from_euler(Vector3(.59,-.126,.441))
	origin(lamp,spin)
	ring(Z*.098,Z,.394,.014,STONE,STEEL,32)
	barrel(Z*.128,Z,.111,.078,PLATE,STEEL,16)
	for k in 6:
		var dir:=Basis(Z,k*TAU/6.)
		var p:=dir.x*.226+Z*.113
		ring(p,Z,.11,.016,DEEP,PAINT,14)
		ring(p+Z*.002,Z,.085,.012,BARE,STEEL,14)
		disc(p+Z*.004,Z,.067,AIR,LAMP,12)
		for i in 3:
			var axis:=Basis(Z,i*TAU/3.)
			disc(p+Z*.005+axis.x*.04,Z,.013,IVORY,LAMP,6)
		if k%2==0:
			var a:=dir.x*.389+dir.y*.071
			var b:=dir.x*.478+dir.y*.071
			wire([a,b,b-dir.y*.129,a-dir.y*.129],.012,DEEP)
	reset()
	# Coiled supply is a separate dark profile inside the bright ceiling.
	wire([Vector3(-2.845,3.942,-5.579),Vector3(-2.764,2.686,-5.417),Vector3(-2.16,2.534,-5.302),Vector3(-1.781,2.67,-5.227),Vector3(-1.418,2.315,-5.661)],.023,INK)
	for k in [-1,1]:
		var x:float=-.75+.384*k
		box(Vector3(x,.759,-7.364),Vector3(.056,.116,1.02),PLATE,STEEL)
		rod(Vector3(x,.826,-7.814),Vector3(x,.958,-7.814),.031,BARE,STEEL,8)
		rod(Vector3(x,.945,-7.806),Vector3(x,.945,-7.072),.031,BARE,STEEL,8)
		plate(Vector3(x,.975,-7.377),Vector3(.141,.588,.094),.032,SEAL,CLOTH,Basis(X,-HALF),1)
	for k in 2:
		var p:=Vector3(-.925+.35*k,.802,-6.333)
		plate(p,Vector3(.264,.597,.111),.061,LAKE,CLOTH,Basis(X,-1.441),1)
		box(p+Y*.063,Vector3(.232,.017,.039),SMOKE,PAINT,Basis(X,.13))
	plate(Vector3(-.75,1.127,-8.014),Vector3(.46,.333,.153),.093,MILK,CLOTH,Basis(X,-1.104),2)

func _drip(at:Vector3)->void:
	origin(at)
	barrel(Y*1.001,Y,.028,1.944,BARE,STEEL,8)
	barrel(Y*.507,Y,.056,.842,PLATE,STEEL,8)
	for i in 4:
		var axis:=Basis(Y,i*HALF)
		var p:=axis.x*.274+Y*.061
		rod(Y*.14,p+Y*.031,.028,SMOKE,STEEL,6)
		barrel(p,axis.z,.056,.049,DEEP,PAINT,7)
	rod(Vector3(-.212,1.945,0),Vector3(.212,1.945,0),.019,BARE,STEEL,8)
	for i in [-1,1]:
		var x:=float(i)*.14
		barrel(Vector3(x,1.887,0),Y,.013,.126,STONE,STEEL,6)
		var p:=Vector3(x,1.698,0)
		plate(p,Vector3(.143,.245,.094),.041,ENAMEL,GLASS,I,2)
		tile(p+Z*.049,X*.116,Y*.086,MILK,PAPER)
		tile(p+Z*.051,X*.066,Y*.014,GOLD if i>0 else LAKE,PAINT)
		barrel(p-Y*.143,Y,.023,.071,SEAL,STEEL,6)
		wire([p-Y*.179,p-Y*.428+X*.012,Vector3(.059,.913,.041),Vector3(.037,.834,.129)],.006,DEEP)
	plate(Vector3(.0,1.021,.013),Vector3(.261,.349,.144),.032,STONE,PAINT,I,1)
	box(Vector3(.0,1.069,.087),Vector3(.226,.166,.012),DEEP,STEEL)
	tile(Vector3(.0,1.069,.094),X*.167,Y*.096,LAKE,TRACE)
	for i in 4:tile(Vector3(-.079+.049*i,.924,.088),X*.031,Y*.026,GOLD if i==3 else STONE,SIGN)
	reset()

func _hub(at:Vector3)->void:
	# Bedside electrograph mounted on a suspended arm.
	origin(at,Basis(Y,-.367))
	barrel(Y*.924,Y,.047,1.764,SMOKE,STEEL,8)
	box(Vector3(.0,1.931,.106),Vector3(.787,.648,.131),STONE,STEEL)
	plate(Vector3(.0,1.931,.184),Vector3(.764,.621,.059),.047,DEEP,STEEL,I,2)
	for k in 3:
		var m:=Vector3(-.071,1.744+k*.181,.218)
		tile(m,X*.531,Y*.154,Color("173234"),TRACE)
		for j in 2:
			tile(m+Vector3(.342,.031-.069*j,0.),X*(.107-.039*j),Y*.024,CYAN if k<2 else GOLD,LAMP)
	for k in [-1,1]:
		var p:=Vector3(.281*k,1.527,0.)
		box(p,Vector3(.262,.171,.107),MILK)
		tile(p+Z*.058,X*.174,Y*.054,PLATE,PAINT)
		wire([p-Y*.073,p+Vector3(.029,-.319,-.071),p+Vector3(-.046,-.415,.013),p+Vector3(-.219*k,-.511,.031)],.013,SEAL)
	barrel(Y*.082,Y,.248,.161,SMOKE,STEEL,9)
	reset()

func sanctuary()->void:
	_bedside(Vector3(1.254,.0,-8.371))
	_observation()
	# A hanging wayfinder sits beneath the ceiling rails so the name is
	# readable immediately after the shell is gone.
	var signboard:=Vector3(0,3.085,-6.749)
	plate(signboard,Vector3(2.981,.409,.147),.052,DEEP,STEEL,I,1)
	tile(signboard+Vector3(0,-.143,.076),X*1.966,Y*.012,CYAN,LAMP)
	for k in [-1,1]:
		rod(signboard+X*1.114*k,signboard+X*1.114*k+Y*1.319,.025,STONE,STEEL,6)
		tile(signboard+Vector3(1.246*k,0,.076),X*.22,Y*.039,LAKE,SIGN)
		tile(signboard+Vector3(1.246*k,0,.077),X*.039,Y*.22,LAKE,SIGN)
	_pendant()
	_drip(Vector3(-1.643,0.,-6.347))
	_hub(Vector3(.104,0.,-7.343))
	# A wall rail and small equipment shelves running the length of the room.
	for signum in [-1,1]:
		var s:=float(signum)
		for h in [1.527,3.271]:
			box(Vector3(5.274*s,h,-6.18),Vector3(.124,.076,10.073),PLATE,STEEL)
		for k in 4:
			var z:=-1.657-k*2.628
			box(Vector3(4.727*s,2.729,z),Vector3(1.193,.188,.186),PLATE,STEEL)
			box(Vector3(4.467*s,2.739,z+.119),Vector3(.479,.246,.091),SMOKE,STEEL)
			tile(Vector3(4.467*s,2.747,z+.167),X*.427,Y*.048,AIR,LAMP)
		# Continuous rail at the back entrance, past the gate leaf.
		var p:=Vector3(s*3.866,1.884,-1.209)
		box(p,Vector3(2.719,.136,.101),PLATE,STEEL)
		tile(p-Z*.057,X*2.269,Y*.049,CYAN,LAMP)
		for k in 5:
			box(Vector3((2.686+.547*k)*s,2.278,-1.136),Vector3(.06,2.831,.122),STONE,STEEL)
	origin(Vector3(-4.352,0.,-4.429),Basis(Y,HALF))
	for k in 2:
		var x:=(k-.5)*2.327
		box(Vector3(x,1.961,-.272),Vector3(2.191,.463,.319),PLATE,STEEL)
		_vent(Vector3(x+.65,1.97,-.089),.485,.043,7,SMOKE)
		tile(Vector3(x,1.728,-.081),X*2.033,Y*.042,AIR,LAMP)
		for i in 3:
			box(Vector3(x-.827+i*.447,1.96,-.097),Vector3(.438,.362,.083),ENAMEL)
			tile(Vector3(x-.829+i*.447,1.852,-.054),X*.303,Y*.027,DEEP,SHADE)
	reset()

func _centrifuge(pos:Vector3)->void:
	var lid:=Basis(X,-.414)
	plate(pos+Y*.131,Vector3(.634,.266,.513),.062,MILK,PAINT,I,1)
	box(pos+Vector3(0,.154,.257),Vector3(.541,.143,.021),SEAL,STEEL)
	tile(pos+Vector3(-.094,.154,.274),X*.257,Y*.095,COLD,TRACE)
	for k in 2:barrel(pos+Vector3(.091+.109*k,.147,.296),Z,.038,.056,BARE,STEEL,8)
	barrel(pos+Y*.269,Y,.243,.036,DEEP,STEEL,16)
	barrel(pos+Y*.283,Y,.187,.076,SMOKE,STEEL,16,.094)
	for k in 8:
		var dir:=Basis(Y,k*TAU/8.)
		var r:=pos+dir.x*.143+Y*.334
		barrel(r+Y*.013,(Y+.21*dir.x).normalized(),.021,.077,GOLD if k%3==0 else LAKE,PAINT,7)
	plate(pos+Vector3(0,.467,-.249),Vector3(.614,.439,.078),.096,ENAMEL,PAINT,lid,2)
	disc(pos+Vector3(0,.486,-.209),lid.z,.174,SMOKE,GLASS,16)

func _scope(p:Vector3)->void:
	plate(p+Y*.041,Vector3(.338,.082,.443),.033,ENAMEL,PAINT,I,1)
	var vertex:=p+Vector3(0,.454,-.148)
	rod(p+Y*.042-Z*.148,vertex,.056,MILK,STEEL,10)
	rod(vertex,vertex+Vector3(.0,.043,.211),.056,ENAMEL,STEEL,8)
	var pivot:=vertex+Vector3(0.,.034,.214)
	barrel(pivot,Y,.067,.114,PLATE,STEEL,9)
	box(p+Vector3(.0,.237,.04),Vector3(.364,.051,.277),DEEP,STEEL)
	tile(p+Vector3(.0,.264,.049),X*.197,-Z*.086,COLD,GLASS)
	for j in [-1,1]:
		var dir:=Vector3(.061*j,.95,.529).normalized()
		rod(pivot,pivot+dir*.212,.033,BARE,STEEL,8)
		barrel(pivot+dir*.218,dir,.043,.076,DEEP,STEEL,8)
		barrel(pivot+Vector3(.036*j,-.097,0.),Y,.024,.12,BARE,STEEL,7)
	barrel(p+Vector3(.072,.271,-.145),X,.067,.215,PLATE,STEEL,10)

func microscopy()->void:
	origin(Vector3(-4.131,1.017,-3.411),Basis(Y,HALF))
	_scope(Vector3(.511,0.,.0))
	_centrifuge(Vector3(-.412,.0,.052))
	reset()
	# Cell racks, amber glass and sealed sample carriers.
	origin(Vector3(-4.163,1.017,-5.729),Basis(Y,HALF))
	for k in 3:
		var x:=(k-1)*.729
		box(X*x+Y*.074,Vector3(.567,.149,.361),SEAL)
		box(X*x+Y*.139,Vector3(.579,.046,.373),ENAMEL)
		for j in 6:
			var p:=Vector3(x-.192+.076*j,.224,.089-.053*(j%2))
			barrel(p,Y,.031,.133,SMOKE,GLASS,6)
			barrel(p+Y*.079,Y,.034,.048,LAKE if k==0 else (GOLD if k==1 else MILK),PAINT,6)
		_tag(Vector3(x,.067,.183),.191,.073)
	reset()
	# Bring back a sense of use near the floor. Swivel stool and a torn-open
	# first-aid bag are the only objects outside the permanent work surfaces.
	origin(Vector3(-3.461,0.,-3.369),Basis(Y,.364))
	for k in 5:
		var axis:=Basis(Y,k*TAU/5.)
		var p:=axis.x*.276+Y*.064
		rod(Y*.163,p+Y*.024,.029,STONE,STEEL,6)
		barrel(p,axis.z,.063,.041,DEEP,PAINT,8)
	barrel(Y*.327,Y,.042,.419,BARE,STEEL,9)
	barrel(Y*.516,Y,.238,.111,DEEP,CLOTH,16)
	barrel(Y*.564,Y,.246,.07,LAKE,CLOTH,16,.211)
	rod(Y*.468-Z*.174,Y*.718-Z*.237,.028,BARE,STEEL,7)
	plate(Vector3(0,.784,-.239),Vector3(.413,.217,.078),.058,SEAL,CLOTH,Basis(X,-.132),2)
	reset()
	origin(Vector3(-2.492,.0,-5.246),Basis(Y,.276))
	plate(Y*.142,Vector3(.472,.284,.339),.056,WINE,CLOTH,I,2)
	plate(Y*.281-Z*.1,Vector3(.453,.049,.359),.027,WINE,CLOTH,Basis(X,-.65),1)
	for k in [-1,1]:box(Vector3(.165*k,.131,.162),Vector3(.041,.225,.027),PLATE,CLOTH)
	tile(Vector3(0.,.146,.173),X*.124,Y*.036,MILK)
	tile(Vector3(0.,.146,.174),X*.036,Y*.124,MILK)
	reset()
	for p in [Vector3(-2.443,0.,-4.669),Vector3(-3.842,0.,-6.918),Vector3(3.842,0.,-6.918)]:
		origin(p,Basis(Y,.566 if p.x== -2.443 else (.346 if p.x>.0 else -.346)))
		for h in [.277,.603]:
			var tray:=Vector3(-.083,h,.112)
			box(tray,Vector3(.537,.033,.251),SMOKE,STEEL)
			for k in 4:
				var offset:=tray+Vector3(-.219+k*.117,.081,.041)
				barrel(offset,Y,.041,.139,BARE if k==2 else BRONZE,GLASS,7)
				barrel(offset+Y*.087,Y,.031,.041,DEEP,PAINT,7)
		wire([Vector3(.366,.844,.199),Vector3(.533,.809,.218),Vector3(.611,.598,.241),Vector3(.578,.454,.172),Vector3(.464,.443,.093),Vector3(.348,.629,.011)],.011,INK)
		reset()


func _paperwork()->void:
	var desk_space:=frame
	frame=desk_space*Transform3D(Basis(Y,-.183),Vector3(-.757,1.001,.326))
	# Carbon-copy rules, blank signature field, barcode, folded page corner.
	var ink:=Color("48585a")
	var dormant:=Color("b2b2a0")
	for k in [-1,1]:
		tile(Vector3(.177*k,.0013,.004),Z*.457,X*.0011,dormant,PAPER)
	for k in 3:
		var p:=Vector3(-.176,.0013,-.151+.036*k)
		tile(p,X*.009,Z*.0014,LAKE)
	for k in 3:
		tile(Vector3(.0,.0011,-.087+.034*k),X*.339,Z*.0007,dormant,PAPER)
	tile(Vector3(.151,.0017,-.119),X*.021,Z*.032,LAKE,PAPER)
	tile(Vector3(.151,.0019,-.127),X*.012,Z*.003,IVORY,PAPER)
	tile(Vector3(.151,.0019,-.121),X*.012,Z*.003,IVORY,PAPER)
	tile(Vector3(.151,.0019,-.115),X*.007,Z*.003,IVORY,PAPER)
	for j in 24:
		var p:=Vector3(-.157+j*.0045,.0015,.235)
		tile(p,X*(.0014 if j%3==0 else .003),Z*.018,ink,PAPER)
	for j in 4:
		var p:=Vector3(.064+j*.027,.0014,.238)
		tile(p,X*.024,Z*.014,LAKE if j==0 else dormant,PAPER)
	for k in [-1,1]:
		tile(Vector3(-.046,.00155,.177+.032*k),X*.181,Z*.0025,WINE,PAPER)
		tile(Vector3(-.046+.09*k,.00155,.177),Z*.066,X*.0025,WINE,PAPER)
	var crease:=Vector3(.138,.0012,.272)
	var paper_edge:=Vector3(.197,.0012,.21)
	tri(crease,paper_edge,Vector3(.137,.013,.208),Color("d8d7c9"),PAPER)
	# Actual spring clip with two visible ears and a steel wire handle.
	for k in [-1,1]:
		var x:float=.036*k
		barrel(Vector3(x,.013,-.232),X,.006,.029,DEEP,STEEL,10)
		barrel(Vector3(x,.016,-.232),X,.004,.023,BARE,STEEL,10)
		barrel(Vector3(x,.013,-.221),Y,.004,.004,INK,STEEL,6)
	wire([Vector3(-.035,.017,-.231),Vector3(-.034,.029,-.258),Vector3(-.023,.031,-.264),Vector3(.023,.031,-.264),Vector3(.034,.029,-.258),Vector3(.035,.017,-.231)],.0022,STONE)
	# Two coloured tabs are just visible below the top copy.
	for j in 2:
		var p:=Vector3(-.196,-.007,-.062+.129*j)
		box(p,Vector3(.061,.003,.088),BRONZE if j>0 else LAKE,PAPER)
		tile(p+Vector3(-.018,.002,0),Z*.056,X*.005,IVORY,PAPER)
	frame=desk_space

func _pen()->void:
	# A fountain pen, uncapped and laid aside next to the empty field.
	var axis:=Vector3(.715,0.,-.699).normalized()
	var at:=Vector3(-.543,.966,.463)
	barrel(at+axis*.092,axis,.0107,.167,LAKE,STEEL,14)
	barrel(at+axis*.041,axis,.0115,.049,DEEP,STEEL,14)
	barrel(at+axis*.01,axis,.0032,.016,BARE,STEEL,12,.0097)
	barrel(at+axis*.004,axis,.0014,.008,BRONZE,BRASS,8,.0035)
	for x in [.023,.065,.079,.081,.161,.172]:
		barrel(at+axis*x,axis,.0119,.0021,GOLD,BRASS,14)
	for j in 5:
		barrel(at+axis*(.031+.004*j),axis,.0118,.001,SMOKE,STEEL,14)
	rod(at+axis*.115+Y*.013,at+axis*.164+Y*.013,.0029,BARE,STEEL,6)
	var detached:=Vector3(-.424,.968,.464)
	barrel(detached,X,.013,.058,SEAL,STEEL,12)
	barrel(detached-X*.022,X,.0134,.004,GOLD,BRASS,12)
	disc(detached-X*.03,-X,.009,INK,SHADE,12)

func _controls()->void:
	# Keyboard with spacebar and navigation block. Varying the key sizes
	# and edge legends makes its scale legible in the paper close-up.
	var key_origin:=Vector3(-.324,1.001,.092)
	for j in 5:
		var k:=0
		while k<19:
			var n:=1
			if j==4 and k==4:n=6
			elif (j==1 and k==13) or (j==2 and k==0) or (j==3 and k==13):n=2
			var loc:=key_origin+Vector3(.0358*(k+.5*(n-1)),0.,.037*j)
			var shade:=SMOKE if k<15 else PLATE
			if k==0 or k in [14,15]:shade=STONE
			if (j==1 and k==13):shade=LAKE
			if k==18 and j==0:shade=BRONZE
			box(loc,Vector3(.0358*n-.004,.011,.031),shade)
			var mark:=loc+Vector3(-.008,.0065,-.006)
			if n>1:mark.x-=.008
			if n!=6:tile(mark,X*(.005 if n==1 else .016),-Z*.003,MILK,PAPER)
			k+=n
	for j in 3:tile(Vector3(.354,1.0,.19+.019*j),X*.012,Z*.005,CYAN if j==0 else STONE,SIGN)
	box(Vector3(.529,.955,.148),Vector3(.234,.003,.266),SMOKE,CLOTH)
	tile(Vector3(.529,.959,.148),X*.223,Z*.257,PLATE,CLOTH)
	wire([Vector3(.529,.972,.085),Vector3(.481,.966,.041),Vector3(.427,.966,.034),Vector3(.389,.965,-.026),Vector3(.313,.965,-.048),Vector3(.269,.958,-.189)],.0034,DEEP)
	rod(Vector3(.529,1.023,.069),Vector3(.529,1.025,.126),.0019,INK,PAINT,6)
	barrel(Vector3(.528,1.022,.118),X,.012,.011,STONE,STEEL,8)
	for i in 7:
		var p:=Vector3(.774,1.161+.136*i,-.136)
		box(p,Vector3(.045,.085,.075),PLATE,STEEL)
		tile(p+Z*.041,X*.026,Y*.051,COLD if i==5 else INK,SHADE)

func _memorabilia()->void:
	# She stuck this print here with two pieces of tape. Preserve the faces,
	# the open lighter and both corners of the evidence sheet.
	var angle:=Basis(X,-.215)
	var mid:=Vector3(-.589,1.091,-.033)
	for k in [-1,1]:
		var local:=angle*Basis(Z,-.635)
		var p:=mid+angle*Vector3(.115*k,.117*k,.019)
		tile(p,local.x*.093,local.y*.022,Color("b4a386"),PAPER)
		for j in 3:tile(p+local.y*(.006-.006*j)+local.z*.0006,local.x*.081,local.y*.001,Color("c1b294"),PAPER)
	# A faded fabric bracelet looped through the cap of the first folder.
	var pin:=Vector3(-.956,1.266,.081)
	barrel(pin,Z,.017,.029,PLATE,STEEL,8)
	hoop(pin+Z*.019,Z,.024,.003,BRONZE,BRASS,12,4)
	var a:=pin+Vector3(-.018,.007,.02)
	for h in 13:
		var t:=float(h+1)/13.
		var b:=pin+Vector3(.024*sin(6.8*t)-.018,-.267*t,.02+.061*t)
		rod(a,b,.0047,WINE,CLOTH,5)
		a=b
	hoop(a-Y*.014,Z,.018,.0031,GOLD,BRASS,12,4)
	# Three stems kept in an empty sample tube behind the photograph.
	var base:=Vector3(-.414,.954,-.012)
	barrel(base+Y*.049,Y,.029,.095,LAKE,GLASS,12)
	barrel(base+Y*.096,Y,.031,.007,GOLD,BRASS,12)
	disc(base+Y*.1,Y,.021,INK,SHADE,12)
	barrel(base+Y*.019,Y,.0297,.013,BRONZE,BRASS,12)
	for k in 3:
		var pivot:=base+Y*.091
		var axis:=Basis(Z,-.68+.27*k)
		var tip:=pivot+axis.y*(.087+.022*k)
		rod(pivot,tip,.002,BRONZE,PAINT,5)
		for j in 3:
			var p:=pivot.lerp(tip,.319+.247*j)
			var b:=axis*Basis(Z,.91 if j%2==0 else -.91)
			oval(p+b.y*.021,Vector3(.009,.025,.003),BRONZE if k%2 else Color("8a8859"),PAPER,6,4,b)
		oval(tip,Vector3(.01,.016,.009),WINE if k==1 else GOLD,CLOTH,7,4,axis)

func desk()->void:
	origin(Vector3(3.428,0,-4.46),Basis(Y,-HALF))
	_paperwork()
	_controls()
	_pen()
	_memorabilia()
	# Desk rail, data housings and bezel screws.
	for signum in [-1,1]:
		var s:=float(signum)
		for k in 7:
			var p:=Vector3(.978*s,1.216+.116*k,-.159)
			tile(p+X*.052,X*.154,Y*.008,STONE,STEEL)
			tile(p+X*.051+Y*.022,X*.157,Y*.007,LAKE if k%3 else GOLD)
		for h in [1.153,2.081]:
			barrel(Vector3(.738*s,h,-.116),Z,.018,.011,DEEP,STEEL,10)
			disc(Vector3(.738*s,h,-.109),Z,.008,BARE,STEEL,6)
		var wall:=Vector3(.981*s,2.383,-.469)
		box(wall,Vector3(.278,.061,.051),PLATE,STEEL)
		tile(wall+Z*.028,X*.231,Y*.016,CYAN,LAMP)
		for k in 4:
			tile(Vector3(.73*s,.747-.141*k,.173),X*.476,Y*.018,DEEP,STEEL)
	# A sealed stack with split bands. Never obstruct the form on the left.
	for j in 2:
		var p:=Vector3(.768+.156*j,1.034,.46)
		box(p,Vector3(.024,.014,.34),WINE,CLOTH,Basis(Y,.223))
	_tag(Vector3(.651,1.002,.652),.098,.027,MILK)
	reset()

func port()->void:
	# A subdermal housing with a visible plunger. The fixed metering tube
	# goes dark from right to left as the brass slider pushes in.
	var tube:=Vector3(0,.004,.015)
	barrel(tube,X,.0054,.042,Color("50463b"),INJECTOR,18)
	for n in 9:
		var p:=tube+Vector3(-.016+.0031*n,.0008,.00554)
		tile(p,X*.00038,Y*(.00286 if n%3==0 else .0016),INK,SHADE)
	for side in [-1,1]:
		var x:float=.022*side
		var p:=tube+X*x
		barrel(p,X,.0065,.0042,PLATE,STEEL,12)
		barrel(p-X*.0019*side,X,.0068,.0011,BRONZE,BRASS,12)
		for k in 3:
			var a:=Vector3(side*(.026+.0011*k),-.0015,.0092)
			tile(a,X*.00053,Y*.006,INK,SHADE)
		var edge:=Vector3(side*.03,-.001,-.001)
		plate(edge,Vector3(.013,.028,.0072),.0047,SEAL,PAINT,I,2)
		for h in [-.008,.008]:
			var foot:Vector3=edge+Y*h+X*side*.004+Z*.004
			barrel(foot,Z,.0027,.0011,BARE,STEEL,8)
			disc(foot+Z*.0008,Z,.0012,DEEP,SHADE,6)
	tile(Vector3(.0,-.009,.0118),X*.0151,Y*.0023,GOLD,BACKLIGHT)
	for k in 5:
		var pos:=Vector3(-.006+.003*k,-.013,.0116)
		tile(pos,X*.0021,Y*.0013,INK,SHADE)
	for k in 3:
		var p:=Vector3(-.012+.011*k,.0132,.0116)
		tile(p,X*.006,Y*.0012,SMOKE,STEEL)
		tile(p+Y*.0001+Z*.0003,X*.004,Y*.0003,DEEP,SHADE)
