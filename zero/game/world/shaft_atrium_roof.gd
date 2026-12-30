## Paired overhead travelling cranes. Profiled ribs clear the crane rails by
## 1.2 m even at the spring line. Keep the high architecture in Horizon so
## there is no additional shadow traversal on the balanced preset.
extends "res://world/shaft_atrium_gallery.gd"

func _deck_rail(p:Vector3,w:float,span:float=2.6)->void:
	_far()
	var count:=ceili(w/span)
	k.box(p+Y*.11,Vector3(w,.209,.096),IRON)
	k.box(p+Y*1.041,Vector3(w,.078,.09),RED)
	k.box(p+Y*.658,Vector3(w,.046,.052),STEEL)
	for j in count+1:
		var x:float=(j*1./count-.5)*w
		k.box(p+Vector3(x,.521,.0),Vector3(.069,1.061,.072),SLATE)
		if j%4==1:k.face(p+Vector3(x,.821,.038),X*.055,Y*.164,MILK,F.LIT)

func _side_mast(p:Vector3,id:int)->void:
	_far()
	_channel(p+Y*6.755,Vector3(.84,13.51,.616),CONCRETE,F.CAST)
	_channel(p+Vector3(.0,7.59,.375),Vector3(.75,11.73,.224),SLATE,F.ENAMEL)
	for i in 2:
		var x:float=.32*(2*i-1)
		_channel(p+Vector3(x,7.63,.514),Vector3(.093,11.53,.136),IRON)
	k.box(p+Y*.338,Vector3(1.041,.676,.903),STEEL,F.ENAMEL)
	for y:float in [4.83,10.91,14.03]:
		var a:=p+Y*y
		k.box(a+Z*.41,Vector3(1.05,.522,1.37),STEEL,F.CAST)
		k.beam(a-Y*.731+Z*.361,a-Y*.22+Z*2.296,.50,.423,CONCRETE,F.CAST)
		k.box(a+Z*1.49,Vector3(.87,.391,2.74),IRON,F.STEEL)
		k.face(a+Vector3(.0,.0,2.862),X*.723,Y*.15,RUST,F.ENAMEL)
	k.face(p+Vector3(.0,1.603,.319),X*.722,Y*1.616,SAGE,F.ENAMEL)
	k.text("0"+str(id),p+Vector3(.0,1.517,.339),.259,ECRU,.487)
	for i in 2:
		_light(p+Vector3(.0,3.456+6.169*i,.546),.473,MINT,.77)
	_fine()
	for i in 7:
		var a:=p+Y*(2.21+1.578*i)
		k.box(a+Z*.61,Vector3(.287,.113,.059),CHROME)
		for x in [-.09,.09]:k.face(a+Vector3(x,.0,.642),X*.046,Y*.047,INK)
	_far()

func _windows(p:Vector3,width:float,height:float,id:int)->void:
	_far()
	k.face(p,X*width,Y*height,INK,F.GLASS)
	var count:=ceili(width/1.83)
	var pitch:=width/count
	for j in count:
		var at:=p+X*((j+.5)*pitch-width*.5)
		var tint:=MINT if j%3 else MILK
		var col:=STEEL if (j+id)%3 else "78887d"
		k.face(at+Z*.017,X*(pitch-.089),Y*(height-.103),col,F.GLASS)
		if (j+id)%4!=2:
			k.face(at+Y*height*.301+Z*.035,X*(pitch-.227),Y*.096,tint,F.LIT)
		k.face(at+Y*(height*.35)+Z*.038,X*(pitch-.091),Y*.032,STEEL)
		k.face(at+Y*(height*-.26)+Z*.039,X*(pitch-.091),Y*.053,INK)
		if (j+id)%5==0:k.face(at+X*.22+Z*.046,X*.374,Y*(height-.18),IRON)
	k.box(p-Y*height*.5+Z*.064,Vector3(width+.178,.152,.173),STEEL)
	k.box(p+Y*height*.5+Z*.064,Vector3(width+.256,.166,.178),IRON)

# The room is a service trench cut below a broad ring gallery. Beam
# pockets turn into dark side landings; the small rails never float free.
func _wall(side:float,ports:Array)->void:
	k.push(Vector3(side*SIDE_X,.0,SIDE_Z),-side*PI*.5)
	_far()
	_gallery(side)
	for i in 7:
		var az:float=i*8.-24.
		var port_dist:=minf(absf(az*side-(ports[0]+17.)),absf(az*side-(ports[1]+17.)))
		if port_dist<2.08:az+=2.68 if az<0. else -2.68
		_side_mast(X*az,i+1)
	for j in 8:
		var az:float=(j-3.5)*6.15
		k.face(Vector3(az,12.17,.014),X*5.56,Y*2.71,SLATE,F.RIB)
		k.face(Vector3(az,12.71,.049),X*5.12,Y*.33,INK,F.GRILLE)
		k.face(Vector3(az,12.969,.08),X*5.12,Y*.06,RUST)
		if j%3!=1:
			k.face(Vector3(az,12.003,.088),X*4.916,Y*1.184,"b29872" if side<.0 else "7c9b9b",F.LIT)
			for n in 4:
				k.face(Vector3(az+(n-1.5)*1.258,12.003,.13),X*.106,Y*1.247,INK)
			k.face(Vector3(az,11.8,.114),X*4.935,Y*.082,STEEL)
		var bot:=Vector3(az,4.43,2.47)
		k.box(bot,Vector3(3.707,.178,.376),STEEL)
		k.face(bot+Vector3(.0,-.055,.189),X*3.46,Y*.097,MILK,F.LIT)
		k.face(bot-Y*.094,X*3.46,Z*.222,MILK,F.LIT)
		k.halo(bot+Vector3(.0,-.151,.285),MILK,.964)
	for i in 2:
		var elev:float=[5.061,10.646][i]
		var out:float=2.511 if i==0 else 1.78
		var p:=Vector3(.0,elev,.5*out)
		k.box(p,Vector3(53.3,.34,out),STEEL,F.ENAMEL)
		k.box(p+Z*(out*.5),Vector3(53.2,.66,.147),IRON)
		k.face(p+Z*(out*.5+.077)+Y*.094,X*53.04,Y*.133,RUST,F.ENAMEL)
		_deck_rail(p+Z*(out*.5-.163)+Y*.29,52.94,2.63)
	for y in [9.18,9.59]:
		k.tube(Vector3(-26.,y,.773),Vector3(26.,y,.773),.162,IRON if y>9.3 else RUST,8,F.ENAMEL)
	_fine()
	for i in 28:
		var p:=Vector3((i-13.5)*1.858,8.914,.577)
		_channel(p+Y*.463,Vector3(.07,1.085,.89),STEEL)
		_channel(p+Vector3(.0,.463,.515),Vector3(.155,.988,.137),CHROME)
		k.face(p+Vector3(.0,.394,.586),X*.081,Y*.825,IRON,F.GRILLE)
	# Pipe drops at the rear of the gallery. Exit leaves are supplied by
	# Access, so keep the opposite side of the reveal clear.
	for z in [-14.838,-11.748,13.71] if side<.0 else [-14.838,-7.419,6.386]:
		var p:=Vector3(z,4.72,.227)
		var gap:=minf(absf(z*side-(ports[0]+17.)),absf(z*side-(ports[1]+17.)))
		if gap<1.97:continue
		for i in 3:
			var x:float=i*.193
			k.tube(p+X*x,p+X*x-Y*4.5,.081,SLATE if i else RUST,8)
		for y in [.55,1.47,3.99]:k.box(p-Y*y+Vector3(.193,.0,.08),Vector3(.677,.071,.108),CHROME)
	_far()
	k.pop()

func _truss(z:float)->void:
	# Warren truss, arched over the service crown. The input station
	# spacing is uniform so alternate webs meet at the same nodes.
	_far()
	k.push(Z*z)
	var span:=13.448
	var prev:=Vector3.ZERO
	var above:=Vector3.ZERO
	for j in 13:
		var t:=float(j-6)/6.
		var base:=Vector3(t*span,19.7-5.45*t*t,.0)
		var top:=base+Y*(1.251-.257*absf(t))
		if j>0:
			k.beam(prev,base,.44,.321,SLATE)
			k.beam(above,top,.385,.231,STEEL)
			k.beam(prev if j%2 else above,top if j%2 else base,.19,.164,IRON)
			_fine()
			k.beam(prev-Y*.157,base-Y*.157,.57,.062,CHROME)
			for s in [-1.,1.]:
				k.face(base+Z*.26*s,X*.423*s,Y*.483,SLATE)
			_far()
		k.beam(base,top,.167,.158,STEEL)
		if j in [3,9]:
			k.box(base-Y*.27,Vector3(1.694,.319,.562),INK)
			k.face(base-Y*.437,X*1.47,Z*.48,MILK,F.LIT)
			k.face(base-Y*.254+Z*.284,X*1.47,Y*.147,MILK,F.LIT)
		if j%6==0:k.box(base,Vector3(.852,.58,.735),STEEL)
		prev=base;above=top
	k.pop()

func _vault()->void:
	_far()
	k.box(Vector3(.0,TOP+.221,-17.11),Vector3(32.24,.426,54.31),INK)
	for side:float in [-1.,1.]:
		k.box(Vector3(side*13.386,13.757,-17.11),Vector3(1.075,.688,53.17),STEEL)
		k.box(Vector3(side*13.386,14.126,-17.11),Vector3(.707,.251,53.17),IRON)
		k.box(Vector3(side*13.386,13.328,-17.11),Vector3(.735,.155,53.17),RUST)
		for j in 5:
			var u:float=.2*j
			var v:float=u+.199
			var a:=Vector3((5.11+10.94*u)*side,21.827-5.78*u,-17.11)
			var b:=Vector3((5.11+10.94*v)*side,21.827-5.78*v,-17.11)
			k.face((a+b)*.5,b-a,Z*(53.76*side),STEEL if j%2 else SLATE,F.RIB)
			k.box(a,Vector3(.18,.269,53.73),IRON)
		k.box(Vector3(side*5.1,21.427,-17.11),Vector3(.49,.829,53.73),STEEL)
		k.box(Vector3(side*4.911,21.706,-17.11),Vector3(.087,.121,53.73),MILK,F.LIT)
	for i in 14:
		var z:float=-42.15+i*3.804
		for j in 6:
			var x:float=(j-2.5)*1.65
			k.face(Vector3(x,22.34,z),X*1.58,Z*3.54,"e9ead9" if (i+j)%5 else "ccd0c6",F.LIT)
		k.box(Vector3(0.,22.161,z+1.823),Vector3(10.71,.237,.191),SLATE)
	for j in 6:_truss(-40.54+j*9.39)
	_near()

func _cab(p:Vector3,yaw:float)->void:
	k.push(p,yaw)
	_far()
	k.box(Y*.36,Vector3(2.31,.72,2.51),RUST,F.ENAMEL,.065)
	k.box(Y*1.689,Vector3(2.19,2.14,2.36),SLATE,F.ENAMEL)
	k.box(Y*2.76,Vector3(2.55,.177,2.685),INK)
	for i in 4:
		k.push(Vector3.ZERO,i*PI*.5)
		var z:float=1.186 if i%2==0 else 1.1
		k.face(Vector3(.0,1.729,z),X*2.07,Y*1.867,"1f3630",F.GLASS)
		k.face(Vector3(.0,2.411,z+.017),X*1.77,Y*.109,MINT,F.LIT)
		k.box(Vector3(.363,1.744,z+.024),Vector3(.071,1.864,.041),INK)
		k.box(Vector3(.0,1.317,z+.026),Vector3(2.21,.063,.051),IRON)
		k.face(Vector3(.0,.409,z+.079),X*1.463,Y*.124,ECRU,F.PAINT)
		k.pop()
	k.pop()

func _crane(p:Vector3,first:bool)->void:
	_far()
	k.push(p)
	for s:float in [-1.,1.]:
		var at:=Z*3.317*s
		k.box(at,Vector3(28.05,1.27,.713),RUST,F.ENAMEL)
		for sy in [-1.,1.]:
			k.box(at+Y*.598*sy,Vector3(28.32,.141,.977),DARK_RED)
		k.push(at,.0 if s>0. else PI)
		var base:=Z*.36
		k.face(base-Y*.264,X*27.7,Y*.081,ECRU,F.PAINT)
		k.text("24 t" if first else "80 t",base+X*7.623+Y*.077,.616,ECRU,3.8)
		for j in 13:
			var a:=X*((j-6)*2.263)
			k.box(a+Z*.368,Vector3(.08,1.043,.092),RED)
			_fine()
			k.box(a+Y*.273+Z*.461,Vector3(.177,.247,.056),DARK_RED)
			for dx in [-.051,.051]:
				k.face(a+Vector3(dx,.273,.492),X*.054,Y*.061,CHROME)
			_far()
		_deck_rail(Y*.652+Z*.415,27.69)
		k.pop()
		k.box(Vector3(s*13.51,.31,.0),Vector3(.897,.818,8.22),SLATE,F.ENAMEL)
		for dz in [-3.85,-2.75,2.75,3.85]:
			var wheel:=Vector3(s*13.44,.043,dz)
			k.tube(wheel-X*.376,wheel+X*.376,.451,IRON,10)
			for sx:float in [-1.,1.]:
				k.push(wheel+X*(.381*sx),sx*PI*.5)
				_disc(Vector3.ZERO,.299,10,CHROME)
				k.pop()
		for x in [-8.54,-2.05,4.43,10.48]:
			k.box(at+X*x-Y*.809,Vector3(1.308,.288,.66),INK)
			k.face(at+X*x-Y*.96,X*1.11,Z*.48,MILK,F.LIT)
			k.face(at+X*x-Y*.872+Z*.339*s,X*1.11*s,Y*.094,MILK,F.LIT)
			k.halo(at+X*x-Y*.968+Z*.361*s,MILK,.67)
	for n in 2:
		var x:float=5.225*(1. if n==1 else -1.)
		var side:=X*x
		k.box(side,Vector3(5.43,.528,7.08),SLATE)
		for dx in [-2.51,2.51]:
			var track:Vector3=side+X*dx
			k.box(track-Y*1.107,Vector3(.307,2.21,7.32),STEEL)
			k.box(track-Y*2.185,Vector3(.553,.331,7.41),RED)
			k.tube(track,-Y*2.798+track,.257,IRON,8,F.ENAMEL,false)
			for dz in [-3.31,3.31]:
				var drive:Vector3=track-Y*2.19+Z*dz
				k.tube(drive-X*.18,drive+X*.18,.541,INK,12)
				for sx:float in [-1.,1.]:
					k.push(drive+X*(sx*.184),sx*PI*.5)
					_disc(Vector3.ZERO,.331,10,RUST)
					_disc(Z*.004,.219,9,CHROME)
					k.pop()
		for sign_z:float in [-1.,1.]:
			var axle:=side+Vector3(.0,.677,sign_z*2.51)
			k.tube(axle-X*2.49,axle+X*2.49,.462,IRON,8)
			for dx in [-2.16,2.16]:
				k.tube(axle-X*(dx-.19),axle-X*(dx+.19),.641,RUST,8)
		_fine()
		for j in 8:k.box(side+X*((j-3.5)*.68),Vector3(.052,.13,6.916),STEEL)
		_far()
	var sign_x:=1. if first else -1.
	k.box(X*(10.25*sign_x)+Y*-.97,Vector3(2.03,2.83,2.67),IRON)
	_cab(Vector3(10.25*sign_x,-4.68,.0),sign_x*-1.09)
	k.pop()
	_near()

# Moving freight hardware is made once outside the static hall batch.
# The two rigid packets share the existing paint shader, with no physics
# body, animation player, per-frame mesh regeneration or extra light.
func payload(kit:K)->void:
	k=kit
	_far()
	_cargo(6.15,2.71,2.76,"864334","24 t")
	k.box(Vector3(.0,2.88,.0),Vector3(6.53,.366,2.81),IRON)
	k.box(Vector3(.0,.014,.0),Vector3(5.91,.123,2.47),STEEL,F.RIB)
	for j in 6:
		k.box(Vector3((j-2.5)*1.095,-.115,.0),Vector3(.131,.174,2.48),INK)
	for s:float in [-1.,1.]:
		k.box(Vector3(.0,3.151,s*1.175),Vector3(6.679,.246,.52),STEEL)
		for sx:float in [-1.,1.]:
			var socket:=Vector3(sx*2.866,3.385,s*1.176)
			k.box(socket-Y*.317,Vector3(.422,.812,.413),RED,F.ENAMEL)
			k.face(socket-Y*.359+Z*s*.228,X*.283*s,Y*.553,ECRU,F.CAUTION)
			k.face(socket-Y*.319+X*sx*.214,-Z*.227*sx,Y*.1,MILK,F.LIT)
