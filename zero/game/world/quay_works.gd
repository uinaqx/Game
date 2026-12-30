## Shared ironwork and port infrastructure, in metres. Each helper returns
## to the incoming rigid batch. Local fronts always point along positive Z.
extends "res://world/dressing.gd"

# Flush slotted channels follow the outer gutter. Covers and expansion
# joints sit below combat markers and never intersect the camera survey.
func _drainage()->void:
	var prev:=k.layer
	k.layer=k.fine
	var rail:=k.swap("655f50","576a71")
	for side in [-1.,1.]:
		var verge:float=side*(width+.219)
		for n in 12:
			var z:=10.03-3.284*n
			k.face(Vector3(verge,.014,z),X*.362,-Z*.053,TIN,F.INOX)
			k.face(Vector3(verge,.017,z-.063),X*.354,-Z*.056,BLACK)
			for s in [-1.,1.]:
				k.face(Vector3(verge+s*.117,.019,z),X*.033,-Z*.032,BLACK)
		if deck in [2,4]:
			var x:float=side*(1.098 if deck==2 else 1.43)
			for n in 21:
				var z:=11.147-1.864*n
				k.face(Vector3(x,.013,z),X*.392,-Z*.186,rail)
				k.face(Vector3(x,.017,z),X*.122,-Z*.188,BLACK)
				for s in [-1.,1.]:
					k.face(Vector3(x+s*.118,.021,z),X*.042,-Z*.048,BLACK)
		if deck==4:
			for i in 8:
				var z:=8.64-4.027*i
				var x:float=side*(width-1.012)
				k.face(Vector3(x,.013,z),X*.193,-Z*.276,INK)
				k.face(Vector3(x,.017,z),X*.127,-Z*.148,"969a91" if not after else "a5b4a8",F.LIT)
		else:
			for z in ([2.676,-8.843,-16.717] if deck==0 else [2.481,-10.53,-16.437]):
				var x:float=side*(width-2.392)
				k.face(Vector3(x,.014,z),X*4.389,-Z*.322,rail,F.ENAMEL)
				k.face(Vector3(x,.018,z),X*4.35,-Z*.28,BLACK)
				for n in 39:
					k.face(Vector3(x-2.112+n*.111,.022,z),X*.038,-Z*.276,"66747a",F.INOX)
				k.face(Vector3(x,.024,z),X*4.35,-Z*.026,TIN)
	if deck==0:
		for p in [Vector2(-2.817,2.847),Vector2(7.21,-2.843),Vector2(-4.946,-8.547),Vector2(1.973,-17.453)]:
			_hatch(p)
		# Parking delimiters, broad stop line and a traction patch in the
		# delivery lay-by. Through traffic keeps the original clear lane.
		k.face(Vector3(-12.216,.011,-5.937),X*2.693,-Z*6.793,"333d40",F.CAST)
		for z in [-2.401,-9.475]:
			k.face(Vector3(-12.216,.013,z),X*2.617,-Z*.138,accent,F.PAINT)
		for s in [-1.,1.]:
			var x:float=6.486*s
			k.face(Vector3(x,.017,1.538),X*5.062,-Z*.076,ghost,F.PAINT)
			k.face(Vector3(x+2.52*s,.017,-.494),X*.078,-Z*4.116,ghost,F.PAINT)
	if deck==2:
		for p in [Vector2(-4.54,.64),Vector2(5.783,-3.521),Vector2(-3.692,-10.93),Vector2(3.12,-19.833)]:
			_hatch(p)
		for s in [-1.,1.]:
			for n in 6:
				var z:=6.07-n*5.733
				k.face(Vector3(9.163*s,.021,z),X*1.114,-Z*.393,"39464a",F.RIB)
				k.face(Vector3(9.163*s,.023,z),X*.796,-Z*.116,accent,F.PAINT)
	if deck==4:
		for z in [2.145,-3.36,-9.619,-15.586,-21.655]:
			for s in [-1.,1.]:
				k.face(Vector3(5.541*s,.012,z),X*7.862,-Z*.04,INK)
				k.face(Vector3(5.541*s,.016,z-.031),X*7.862,-Z*.022,TIN,F.INOX)
	k.layer=prev

func _hatch(p:Vector2)->void:
	k.orient(Vector3(p.x,.012,p.y),Basis(X,-PI*.5)*Basis(Z,p.x*.338))
	k.ring(Vector3.ZERO,0.,.453,BLACK,20,F.RUBBER)
	k.ring(Z*.002,.399,.437,"576267",20,F.INOX)
	k.ring(Z*.004,0.,.381,"3e474a",20,F.GRILLE)
	k.ring(Z*.006,.209,.239,TIN,14)
	k.ring(Z*.008,.0,.211,"525957",14,F.CAST)
	for i in 8:
		var x:=X.rotated(Z,TAU*i/8.)
		k.face(x*.418+Z*.005,X*.037,Y*.036,BLACK)
	for s in [-1.,1.]:
		k.face(X*.291*s+Z*.008,X*.063,Y*.157,BLACK)
		k.face(X*.291*s+Z*.011,X*.026,Y*.109,STEEL)
	k.pop()

# Low-contrast recessed offices replace flat fields of light. Each bay has
# a return, sill, ceiling and a desk behind the glass line. Keep the louvres
# thin, so close and oblique shots retain parallactic depth.
func _office(p:Vector3,w:float,h:float,depth:float,seed_no:int,occupied:bool,medical:bool=false)->void:
	k.push(p)
	var prev:=k.layer
	var wall:=k.swap("705b47","739194") if occupied else k.swap("2a3e4c","445e6c")
	var glow:=k.swap("edba83","b2d5d8") if occupied else k.swap("74909f","81a2ad")
	var glass:=k.swap("494640","43727c") if occupied else "223844"
	k.box(Vector3(0.,0.,-depth),Vector3(w,h,.07),wall,F.TILE)
	k.box(Vector3(0.,-.5*h,-depth*.471),Vector3(w+.132,.114,depth+.165),TIN,F.ENAMEL)
	k.box(Vector3(0.,h*.5,-depth*.474),Vector3(w+.096,.137,depth+.155),INK)
	for s in [-1.,1.]:
		k.box(Vector3(s*w*.5,0.,-depth*.472),Vector3(.11,h+.124,depth+.141),STEEL)
	# Broad overlights and daylight blinds shelter the occupied room. A
	# narrow luminous cove is visible on a reverse angle from the floor.
	k.face(Vector3(0.,h*.364,.013),X*w,Y*h*.236,glass,F.GLASS)
	k.face(Vector3(.0,h*.251,.018),X*w,Y*.083,BLACK)
	k.face(Vector3(.0,-h*.376,.011),X*w,Y*h*.225,glass,F.GLASS)
	k.face(Vector3(.0,-h*.245,.019),X*w,Y*.062,STEEL)
	# Keep lit shades above the desk, so the lit return is visible behind
	# the equipment without turning the whole opening into a bright tile.
	var view:=k.frame.origin
	var layout:=posmod(roundi(view.x*.8+view.z*.593+view.y*.707)+seed_no,4)
	var sign_side:=1. if seed_no%2 else -1.
	var back_tint:=Color(glow).darkened(.327 if layout%2 else .115)
	k.face(Vector3(w*.083*sign_side,.114,-depth+.042),X*w*.708,Y*h*.475,back_tint if occupied else Color(glass),F.LIT if occupied else F.GLASS)
	for i in 3:
		var x:float=sign_side*w*(.19*i-.18)
		k.face(Vector3(x,.109,-depth+.049),X*.039,Y*h*.491,wall)
	if occupied:
		k.face(Vector3(.0,h*.169,-depth+.055),X*w*.767,Y*.084,glow,F.LIT)
	var sections:=maxi(3,roundi(w/1.436))
	for i in range(1,sections):
		var x:=w*(float(i)/sections-.5)
		k.box(Vector3(x,0.,.024),Vector3(.061,h,.084),INK)
	k.layer=k.fine
	for i in sections:
		var span:=w/sections
		var x:=span*(i+.5)-w*.5
		var count:=2+posmod(seed_no*103+i*47,5)
		for n in count:
			k.face(Vector3(x,h*.237-.081*n,-.121),X*(span-.057),Y*.039-Z*.027,BLUE_STEEL)
		k.face(Vector3(x+span*.406,.0,-.126),X*.016,Y*h*.793,TIN)
	if h>1.72:
		k.box(Vector3(0.,h*.399,-depth*.523),Vector3(w*.713,.11,.365),INK)
		k.face(Vector3(0.,h*.399-.06,-depth*.523),X*w*.647,Z*.256,glow,F.LIT)
		k.face(Vector3(0.,h*.399,-depth*.523+.186),X*w*.647,Y*.052,glow,F.LIT)
	# Individual workstations, a sample carriage or a long monitoring
	# screen. The same room layout is recognizable through either filter.
	var work_top:=-h*.179
	k.box(Vector3(w*.121*sign_side,work_top,-depth*.54),Vector3(w*.61,.109,depth*.34),STEEL)
	k.face(Vector3(w*.121*sign_side,work_top-.121,-depth*.385),X*w*.526,Y*.212,INK)
	if medical and layout in [2,3]:
		k.push(Vector3(.083*w*sign_side,work_top+.092,-depth*.523))
		k.box(Y*.083,Vector3(1.885,.185,.452),INK,F.ENAMEL)
		k.box(Y*.874,Vector3(1.934,.113,.495),TIN,F.INOX)
		for i in 5:
			var x:float=.368*(i-2)
			k.box(Vector3(x,.481,.0),Vector3(.197,.731,.287),STEEL)
			k.face(Vector3(x,.506,.154),X*.129,Y*.486,"74bbb4",F.LIT if occupied else F.GLASS)
			k.face(Vector3(x,.323,.158),X*.181,Y*.047,BLACK)
		k.pop()
	else:
		var pair:=layout in [0,2]
		var wide:=1.475 if layout==3 else .799
		for i in (2 if pair else 1):
			var x:float=((.227*i-.046) if pair else .079)*w*sign_side
			k.push(Vector3(x,work_top,-depth*.511),(-.174 if i==1 else .137)*sign_side)
			k.box(Y*.13,Vector3(.088,.262,.095),BLACK)
			k.box(Y*.43,Vector3(wide,.47,.081),INK)
			k.face(Y*.428+Z*.045,X*(wide-.107),Y*.374,"295263" if occupied else DARK_C,F.GLASS)
			if occupied:
				k.face(Vector3(-.127,.506,.049),X*.342,Y*.046,"77c4bc",F.LIT)
				k.face(Vector3(-.05,.427,.049),X*.49,Y*.023,TIN,F.LIT)
			k.pop()
		# Architectural ledgers on the works desk, backed by a filing stack.
		if layout==1:
			for j in 4:
				var binder:=Vector3(w*.283*sign_side+j*.109,work_top+.201,-depth*.543)
				k.box(binder,Vector3(.103,.329,.314),[TIN,STEEL,stripe,INK][j])
				k.face(binder+Vector3(.0,.087,.16),X*.063,Y*.047,BONE)
	var cabinet:=Vector3(-w*.338*sign_side,-.091,-depth*.652)
	if medical:
		k.cylinder(cabinet,.251,h*.584,"597d81",8,F.INOX)
		for y in [-.636,.412]:
			k.cylinder(cabinet+Y*y,.284,.139,INK,8)
		k.face(cabinet+Z*.255,X*.122,Y*.723,"82ced2",F.LIT)
	else:
		k.box(cabinet,Vector3(w*.18,h*.702,.682),STEEL,F.ENAMEL)
		k.face(cabinet+Z*.343,X*w*.143,Y*h*.567,INK,F.GRILLE)
		for i in 3:
			k.face(cabinet+Vector3(-.136,.174+.093*i,.346),X*.183,Y*.031,glow,F.LIT if occupied else F.STEEL)
	k.layer=prev
	k.pop()

const BLUE_STEEL:="697069"

# Commercial marque, cut from three skewed blades above a waterline. It
# recurs on the loading canopy, the shipping office and a skyline fascia.
func _marque(p:Vector3,w:float,h:float,label:String,hue:String,base:String=INK)->void:
	var prev:=k.layer
	k.push(p)
	k.box(Vector3.ZERO,Vector3(w,h,.184),base,F.ENAMEL)
	k.face(Vector3(0.,-.423*h,.098),X*w*.96,Y*.027,hue,F.PAINT)
	var cx:=-w*.5+h*.586
	for i in 3:
		var x:=cx+(i-1.)*h*.161
		var line:=h*(.27+i*.119)
		k.face(Vector3(x,line*.5-h*.158,.099),X*h*.112,Vector3(.158*h,line,0.),hue,F.LIT)
	k.face(Vector3(cx-.062*h,-.257*h,.098),X*h*.617,Y*h*.053,hue,F.LIT)
	k.text(label,Vector3(h*.444,.034*h,.104),h*.451,LIGHT,w-1.264*h)
	k.layer=k.fine
	k.box(Vector3(.0,h*.496,.042),Vector3(w+.116,.097,.337),TIN,F.INOX)
	for s in [-1.,1.]:
		k.box(Vector3(w*.477*s,0.,-.244),Vector3(.098,h*.74,.335),STEEL)
	k.layer=prev
	k.pop()

func _downpipe(p:Vector3,h:float,tint:String,r:float=.091)->void:
	var prev:=k.layer
	k.push(p)
	k.tube(Y*.332,Y*(h-.316),r,tint,8,F.INOX,false)
	k.layer=k.fine
	k.bend(Vector3(0.,h-.316,-.309),Z,Y,.309,r,tint,4,8,F.INOX)
	k.bend(Vector3(.0,.332,.213),-Z,-Y,.213,r,tint,4,8,F.INOX)
	k.tube(Vector3(.0,.119,.21),Vector3(.0,.119,.354),r,tint,8,F.INOX,false)
	for i in ceili(h/2.549):
		var y:=.666+i*2.549
		k.tube(Y*y,Y*(y+.114),r+.026,INK,8)
		k.box(Vector3(0.,y+.048,-.12),Vector3(.287,.076,.267),STEEL)
	k.layer=prev
	k.pop()

func _flood(p:Vector3,turn:float,hue:String,span:float=.98)->void:
	var prev:=k.layer
	k.orient(p,Basis(Y,turn)*Basis(X,.443))
	k.box(Vector3.ZERO,Vector3(span,.554,.286),BLACK,F.ENAMEL)
	k.face(Vector3(0.,0.,.148),X*span*.881,Y*.418,hue,F.LIT)
	k.halo(Vector3(.0,.0,.196),hue,span*1.39)
	k.layer=k.fine
	for s in [-1.,1.]:
		k.box(Vector3(.521*s*span,.054,-.177),Vector3(.069,.096,.624),TIN)
		k.face(Vector3(s*span*.143,.0,.151),X*.037,Y*.43,INK)
	k.box(Vector3(0.,.293,.062),Vector3(1.052*span,.061,.436),TIN)
	k.layer=prev
	k.pop()

func _bridge(p:Vector3,yaw:float,tower:float,span:float)->void:
	# Cable-stayed crossing with paired planes of stays. The deck acts as
	# a horizontal landmark behind the cranes and the elevated north tower.
	var prev:=k.layer
	k.layer=k.background
	k.push(p,yaw)
	var len:=span*2.273
	var concrete:=k.swap("48505a","73868d")
	var dark:=k.swap("303842","526875")
	k.box(Vector3(0.,-.501,0.),Vector3(len,1.217,5.485),concrete,F.CAST)
	k.box(Vector3(0.,.112,2.672),Vector3(len,.557,.425),dark)
	k.face(Vector3(0.,.093,2.891),X*len,Y*.082,k.swap("e4ae7c","acced3"),F.LIT)
	for s in [-1.,1.]:
		var x:float=span*.5*s
		k.box(Vector3(x,-9.49,0.),Vector3(2.893,16.907,5.464),dark,F.CAST)
		k.box(Vector3(x,-1.939,0.),Vector3(5.019,1.96,6.161),concrete)
		for t in [-1.,1.]:
			k.beam(Vector3(x,-1.,t*3.611),Vector3(x,tower,t*.577),1.292,.993,concrete,F.CAST)
		k.box(Vector3(x,tower,.0),Vector3(1.686,.683,2.332),concrete)
		k.box(Vector3(x,tower+.614,.0),Vector3(.322,.547,.422),STOP,F.LIT)
		k.layer=k.fine
		for t in [-1.,1.]:
			for n in 8:
				var top:=tower*(.616+.043*n)
				var anchor:=span*(.076+.055*n)
				k.beam(Vector3(x,top,1.487),Vector3(x+t*anchor,.192,2.482),.102,.101,dark)
		k.layer=k.background
		for t in [-1.,1.]:
			k.beam(Vector3(x,tower*.96,1.134),Vector3(x+t*.443*span,.22,2.556),.154,.156,dark)
	for i in 20:
		var x:=len*(float(i)-9.5)/20.
		k.face(Vector3(x,.572,2.949),X*.352,Y*.234,k.swap(WARM,ICE),F.LIT)
	k.pop()
	k.layer=prev

func _cooler(p:Vector3,reverse:bool)->void:
	# Roof-mounted heat exchanger. Spin is in world XY, so these fans are
	# installed on end elevations. The plant plinth carries both pipe legs.
	var prev:=k.layer
	k.push(p,PI if reverse else 0.)
	k.box(Vector3(0.,.206,0.),Vector3(8.523,.39,3.213),INK)
	k.box(Vector3(-1.151,1.944,.0),Vector3(5.712,3.202,2.717),paint,F.RIB)
	k.box(Vector3(-1.151,3.54,.0),Vector3(6.14,.206,2.986),STEEL)
	k.face(Vector3(-1.151,1.913,1.364),X*5.479,Y*2.893,STEEL,F.GRILLE)
	for s in [-1.,1.]:
		var axis:=Vector3(-1.151+s*1.357,1.901,1.397)
		k.ring(axis,.0,1.24,BLACK,16)
		k.ring(axis+Z*.019,1.107,1.244,TIN,16,F.INOX)
		for j in 6:
			var u:=X.rotated(Z,TAU*j/6.)
			var v:=u.rotated(Z,PI*.5)
			k.vane(axis+Z*.041,u*.589,u*.821+v*.34,v*.321,"5c6d76")
		k.tube(axis+Z*.052,axis+Z*.14,.217,INK,10)
		k.layer=k.fine
		for j in 3:
			var u:=X.rotated(Z,PI*j/3.)
			k.face(axis+Z*.147,u*2.211,u.rotated(Z,PI*.5)*.061,TIN)
		k.layer=prev
	for j in 2:
		var x:=2.67+j*.865
		var y:=2.887-j*1.473
		var col:=accent if j==1 else TIN
		k.tube(Vector3(x,.294,.0),Vector3(x,y-.527,.0),.265,col,10)
		k.bend(Vector3(x-.527,y-.527,.0),X,Y,.527,.265,col,5,8)
		k.tube(Vector3(x-.527,y,.0),Vector3(1.499,y,.0),.265,col,8)
		k.tube(Vector3(x,.494,.0),Vector3(x,.697,.0),.313,STEEL,8)
	k.pop()
	k.layer=prev

func _skyline()->void:
	var tint:=k.swap("293741","566b78")
	var high:=deck==4
	var sea:=deck==2
	var count:=42 if high else 28
	for i in count:
		var radius:=k.rng.randf_range(71.,114.)
		var angle:float=TAU*i/count
		if sea and sin(angle)>.22:continue
		var p:=Vector3(cos(angle)*radius,0.,sin(angle)*radius)
		var size:=Vector3(k.rng.randf_range(10.,19.),k.rng.randf_range(10.,38.),k.rng.randf_range(10.,21.))
		var top:=size.y*(1.7 if high else (.47 if sea else .73))
		var h:=top+31.
		k.push(p,-angle-PI*.5)
		k.box(Vector3(0.,top-h*.5,.0),Vector3(size.x,h,size.z),tint,F.RIB if i%2==1 else F.TILE)
		k.box(Vector3(.0,top+.87,.0),Vector3(size.x*.69,1.94,size.z*.66),STEEL)
		if i%4==0:
			k.box(Vector3(.0,top+3.89,.0),Vector3(.25,6.66,.25),STEEL)
			k.box(Vector3(.0,top+7.34,.0),Vector3(.52,.49,.52),STOP,F.LIT)
		if i%3==1:
			k.layer=k.fine
			k.box(Vector3(size.x*.362,top-.427,0.),Vector3(size.x*.297,4.174,size.z*.744),STEEL,F.GRILLE)
			k.face(Vector3(0.,top-.777,size.z*.5+.103),X*size.x*.92,Y*.141,"b6c1c4",F.LIT)
			k.layer=k.background
		if high:
			for j in range(int(h/4.82)):
				var y:=top-2.68-j*4.82
				k.face(Vector3(.0,y,size.z*.5+.047),X*size.x*.94,Y*1.481,"1d2b33",F.GLASS)
				var per:=1+int(k.rng.randf()*2.)
				for light in per:
					var x:=size.x*(k.rng.randf()-.5)*.78
					k.face(Vector3(x,y,size.z*.5+.121),X*size.x*.125,Y*1.42,"df9364" if (i+j+light)%5 else "89d5cf",F.LIT)
		else:
			k.layer=k.fine
			if i%3==2:
				for s in [-1.,1.]:
					k.box(Vector3(size.x*.431*s,top*.533,size.z*.497),Vector3(.744,top*.985,1.252),INK)
				k.box(Vector3(.0,top+2.145,-.891),Vector3(.417,7.636,.482),STEEL)
				k.box(Vector3(.0,top+6.011,-.891),Vector3(.319,.377,.343),STOP,F.LIT)
			for floor_id in int(top/3.99):
				var y:=top-1.945-floor_id*3.99
				k.face(Vector3(.0,y,size.z*.5+.049),X*size.x*.925,Y*1.31,"20323d",F.GLASS)
				if (floor_id+i)%4==0:continue
				for pane in 3:
					var sx:float=(posmod(i*37+floor_id*19+pane*29,9)-4)*.096*size.x
					var tone:="c59067" if (floor_id+pane)%3 else "85a7ae"
					k.face(Vector3(sx,y,size.z*.5+.124),X*size.x*.079,Y*1.162,tone,F.LIT)
			k.layer=k.background
		k.pop()
	for i in 6:
		var p:=Vector3((i-2.5)*25.,-16. if deck==4 else -4.,-59.-k.rng.randf()*17.)
		k.push(p)
		var h:=k.rng.randf_range(12.,25.)
		k.tube(Vector3.ZERO,Y*h,1.516,paint,10,F.CAST,true,.92)
		for j in 4:
			var y:float=h-1.527-j*1.23
			var r:=.936+(h-y)*.6/h
			k.tube(Y*y,Y*(y+.596),r,stripe if j%2 else ghost,10)
		k.cylinder(Y*h,1.053,.292,STEEL)
		k.cylinder(Y*(h+.55),.236,.267,STOP,6,F.LIT)
		k.pop()

func _wire(start:Vector3,end:Vector3,bow:float=.93,thick:float=.038)->void:
	var prev:=start
	for j in 10:
		var t:float=(j+1)*.1
		var point:=start.lerp(end,t)-Y*(4.*t*(1.-t)*bow)
		k.beam(prev,point,thick,thick,INK)
		prev=point

func _pole(p:Vector3,left:bool,wide:bool=false)->void:
	k.push(p,PI if not left else 0.)
	var h:=8.921 if not wide else 9.219
	k.cylinder(Y*.514,.154,1.028,STEEL,8)
	k.cylinder(Y*(h*.5),.081,h,TIN,7)
	k.beam(Y*(h-1.349),X*1.176+Y*h,.067,.084,TIN)
	k.box(Vector3(.94,h,0.),Vector3(2.079,.091,.129),STEEL)
	k.box(Vector3(1.917,h-.042,0.),Vector3(1.378,.221,.596),STEEL,F.STEEL,.048)
	k.halo(Vector3(2.036,h-.31,0.),lamp,1.917)
	k.box(Vector3(2.036,h-.188,0.),Vector3(.97,.132,.496),lamp,F.LIT)
	var prev:=k.layer
	k.layer=k.fine
	k.box(Y*.099,Vector3(.416,.197,.418),INK,F.ENAMEL)
	k.cylinder(Y*1.078,.163,.159,STEEL,8)
	k.cylinder(Y*.95,.176,.066,accent,8)
	k.box(Vector3(.092,.664,.0),Vector3(.218,.381,.253),STEEL,F.ENAMEL)
	k.face(Vector3(.206,.687,.0),-Z*.172,Y*.219,INK,F.GRILLE)
	for i in 4:
		k.box(Vector3(1.67+i*.229,h-.257,.0),Vector3(.048,.073,.496),INK)
	k.layer=prev
	if wide:
		k.push(Vector3(0.,h-.341,.0))
		k.box(Vector3(-1.331,.312,0.),Vector3(2.84,.094,.112),TIN)
		k.box(Vector3(-2.564,.269,0.),Vector3(.901,.179,.476),INK)
		k.box(Vector3(-2.671,.137,0.),Vector3(.684,.078,.372),ICE,F.LIT)
		k.pop()
	k.pop()

func _mullion(h:float,d:float)->void:
	k.box(Vector3(.0,h*.5,0),Vector3(.498,h,d),STEEL)
	k.box(Vector3(.0,h*.5,d*.5),Vector3(.736,h,.121),TIN)
	k.face(Vector3(0.,.944,d*.5+.066),X*.57,Y*1.425,GOLD,F.CAUTION)

func _shed(p:Vector3,yaw:float,bays:int,floors:int,sign_side:float=1.)->void:
	k.push(p,yaw)
	var pitch:=5.919
	var len:=bays*pitch
	var h:=4.967+3.584*floors
	# Set back the main wall behind exterior steel, distinct loading doors
	# and deep office openings. Floor bands continue round both returns.
	k.box(Vector3(0,h*.5,-4.988),Vector3(len,h,6.371),paint,F.CAST)
	k.box(Vector3(0.,h+.132,-3.892),Vector3(len+.587,.39,9.101),STEEL)
	k.box(Vector3(0.,h+.268,.627),Vector3(len+.373,.192,.345),stripe,F.ENAMEL)
	k.box(Vector3(0.,4.472,-.319),Vector3(len,.471,1.428),stripe)
	k.box(Vector3(0.,4.639,.461),Vector3(len+.131,.237,1.435),INK)
	k.box(Vector3(0.,4.71,1.152),Vector3(len+.218,.183,.127),TIN)
	for s in [-1.,1.]:
		k.box(Vector3(s*len*.5,h*.5,-.968),Vector3(.412,h,2.),STEEL,F.RIB)
	for i in bays:
		var x:=pitch*(i-(bays-1)*.5)
		k.push(Vector3(x,0,0))
		var roll:=i%3!=0 or sign_side<0
		var unload:=bays==8 and i in [1,6]
		if unload:
			_transfer_bay(i)
		elif roll:
			k.box(Vector3(0.,2.135,-1.037),Vector3(pitch,4.289,1.943),paint,F.CAST)
			_shutter(Vector3(0.,0.,-.163),4.137,3.874,"0"+str(i+1))
		else:
			k.box(Vector3(.0,.676,-.827),Vector3(pitch,1.361,1.512),paint,F.CAST)
			k.box(Vector3(.0,3.824,-.82),Vector3(pitch,.901,1.58),paint,F.CAST)
			_office(Vector3(.0,2.393,-.036),4.867,1.981,1.643,i,true,after)
		if not unload:k.face(Vector3(0.,.29,-.041),X*(pitch-.372),Y*.463,INK)
		for j in floors:
			var y:=6.426+j*3.587
			var live:=posmod(i*5+j*3+floors,7) in [0,2]
			if j==0 and (live or bays<=4):
				_office(Vector3(0.,y,-.019),5.036,2.288,1.54,i+floors,live)
			else:
				k.box(Vector3(0.,y,-.524),Vector3(5.514,2.632,.48),STEEL,F.RIB)
				_windows(Vector3(.0,y,-.216),4.87,2.185,4,.0 if j==0 else .09,"23313b")
				k.face(Vector3(0.,y+.748,-.143),X*4.72,Y*.059,"f1bb84" if not after else "acd2d1",F.LIT if live else F.GLASS)
			k.box(Vector3(0.,y+1.616,-.441),Vector3(pitch,.882,1.041),paint,F.RIB)
			k.layer=k.fine
			k.box(Vector3(0.,y+1.319,.141),Vector3(pitch,.105,.426),TIN)
			k.box(Vector3(.0,y-1.284,.093),Vector3(pitch,.186,.597),STEEL)
			for s in [-1.,1.]:
				k.box(Vector3(s*2.602,y,-.134),Vector3(.246,2.387,.566),TIN,F.ENAMEL)
			k.layer=k.structure
		k.push(Vector3(2.934,0,.083))
		_mullion(h,.407)
		k.layer=k.fine
		k.beam(Vector3(0.,3.598,.121),Vector3(0.,4.607,1.073),.118,.115,STEEL)
		k.box(Vector3(.0,2.018,.204),Vector3(.492,.793,.266),INK,F.ENAMEL)
		k.face(Vector3(.0,2.113,.347),X*.384,Y*.309,BLUE_STEEL,F.GRILLE)
		k.box(Vector3(.0,h*.492,.238),Vector3(.091,h*.945,.139),TIN)
		k.layer=k.structure
		k.pop()
		k.pop()
	if bays>=5:
		k.tube(Vector3(-len*.5,5.075,.494),Vector3(len*.5,5.075,.494),.122,STEEL,8)
		k.tube(Vector3(-len*.5,5.367,.486),Vector3(len*.5,5.367,.486),.074,accent,7)
	var ladder_x:=sign_side*(len*.5-1.073)
	_access_ladder(Vector3(ladder_x,0.,1.371),h+.744,accent)
	k.layer=k.fine
	for i in ceili(h/2.572):
		var y:=.469+2.572*i
		k.box(Vector3(ladder_x,y,.657),Vector3(.163,.115,1.437),STEEL)
	k.layer=k.structure
	for x in [-len*.5+.351,len*.5-.327]:
		_downpipe(Vector3(x,0.,.411),h,"647379")
	if sign_side<0:
		k.push(Vector3(0.,h+.425,-1.818))
		var n:=mini(3,bays)
		for j in n:
			var x:=3.268*(j-(n-1)*.5)
			k.box(Vector3(x,1.02,.0),Vector3(2.879,2.15,2.544),STEEL,F.GRILLE)
			k.face(Vector3(x,1.026,1.279),X*2.516,Y*1.573,INK,F.GRILLE)
		k.pop()
	k.pop()

func _tower(p:Vector3,h:float)->void:
	var prev:=k.layer
	k.push(p)
	k.box(Vector3(0.,h*.5,-1.),Vector3(4.057,h,4.376),paint,F.CAST)
	k.box(Vector3(0.,h+.046,-1.),Vector3(6.785,.49,6.241),STEEL)
	k.box(Vector3(0.,h+1.531,-1.),Vector3(5.018,2.886,4.739),paint,F.CAST)
	k.box(Vector3(0.,h+2.951,-1.),Vector3(6.137,.383,5.244),INK)
	k.box(Vector3(0.,h+3.166,-1.),Vector3(6.054,.181,4.975),stripe)
	_windows(Vector3(0.,h+1.563,1.417),4.575,1.84,4,.612)
	_handrail(Vector3(-3.165,h+.271,2.024),6.32,1.08,LIGHT)
	for side in [-1.,1.]:
		k.push(Vector3(side*2.569,h+1.533,-1.),side*PI*.5)
		_windows(Vector3.ZERO,3.934,1.817,3,.347)
		k.pop()
	k.box(Vector3(.681,h+4.25,-1.87),Vector3(1.102,2.69,.421),TIN)
	k.cylinder(Vector3(-.64,h+5.745,-.41),.085,5.333,TIN,8)
	k.box(Vector3(-.64,h+8.482,-.41),Vector3(.202,.21,.21),STOP,F.LIT)
	for n in 4:
		k.box(Vector3(-.64,h+7.754-n*.427,-.41),Vector3(1.875,.045,.047),TIN)
	k.layer=k.fine
	for s in [-1.,1.]:
		k.beam(Vector3(1.636*s,h-1.25,.923),Vector3(3.177*s,h,1.881),.232,.224,TIN)
		k.box(Vector3(2.433*s,h+1.474,1.431),Vector3(.166,2.895,.185),INK)
	k.face(Vector3(.0,h+2.646,1.396),X*4.73,Y*.116,STEEL,F.GRILLE)
	k.cylinder(Vector3(1.668,h+3.903,-1.84),.089,1.488,TIN,6)
	k.cylinder(Vector3(1.668,h+4.739,-1.84),.227,.317,STOP,8,F.LIT)
	k.layer=prev
	k.pop()

func _tanks(p:Vector3,count:int)->void:
	k.push(p)
	for i in count:
		var x:=i*5.71
		var h:=k.rng.randf_range(9.6,14.1)
		k.cylinder(Vector3(x,h*.5,0.),2.81,h,paint,16,F.CAST)
		k.cylinder(Vector3(x,h*.74,0.),2.82,.63,stripe,16)
		k.cylinder(Vector3(x,h,0.),2.94,.328,STEEL,16)
		k.tube(Vector3(x,h,.0),Vector3(x,h+1.06,.0),2.8,TIN,16,F.STEEL,true,.42)
		k.cylinder(Vector3(x,h+1.482,0.),.222,.891,STEEL,10)
		k.cylinder(Vector3(x,h+1.951,0.),.134,.152,STOP,6,F.LIT)
	k.pop()

func _crane(p:Vector3,yaw:float,factor:float)->void:
	k.orient(p,Basis(Y,yaw).scaled(Vector3.ONE*factor))
	for side in [-1.,1.]:
		for sz in [-1.,1.]:
			k.beam(Vector3(side*5.178,-7.,sz*3.857),Vector3(side*2.389,17.725,sz*2.592),.897,.889,stripe)
		k.beam(Vector3(side*3.665,3.,-3.52),Vector3(side*2.592,15.712,2.752),.46,.47,stripe)
		k.beam(Vector3(side*3.665,3.,3.52),Vector3(side*2.592,15.712,-2.752),.46,.47,stripe)
	k.box(Vector3(0.,17.953,0.),Vector3(8.431,1.539,7.319),STEEL)
	k.cylinder(Vector3(.0,19.,0.),2.983,1.61,stripe,12)
	k.box(Vector3(-.73,20.322,0.),Vector3(11.866,2.643,5.273),stripe)
	k.box(Vector3(2.492,19.953,3.428),Vector3(3.061,3.079,2.052),STEEL)
	_windows(Vector3(2.46,20.362,4.492),2.801,1.615,3,.58)
	k.orient(Vector3(1.389,20.982,0.),Basis(Z,.19))
	_truss(Vector3(-8.,0.,0.),29.63,2.271,2.02,stripe)
	k.box(Vector3(3.619,.173,0.),Vector3(29.7,.53,1.804),stripe)
	k.box(Vector3(21.437,2.439,.0),Vector3(.39,.34,.367),STOP,F.LIT)
	k.pop()
	k.beam(Vector3(-1.,21.,-1.8),Vector3(.58,29.83,.0),.52,.619,stripe)
	k.beam(Vector3(-1.,21.,1.8),Vector3(.58,29.83,.0),.52,.619,stripe)
	k.beam(Vector3(-5.73,20.529,0.),Vector3(.58,29.83,.0),.263,.269,stripe)
	k.beam(Vector3(.58,29.83,.0),Vector3(22.195,27.378,.0),.14,.143,STEEL)
	k.beam(Vector3(.58,29.83,.0),Vector3(9.698,24.262,.0),.086,.082,INK)
	k.box(Vector3(.58,30.04,.0),Vector3(.376,.38,.366),STOP,F.LIT)
	for x in [15.11,16.75]:
		k.box(Vector3(x,17.386,0.),Vector3(.065,13.546,.068),INK)
	k.box(Vector3(15.93,10.397,.0),Vector3(2.085,.882,.878),accent)
	k.pop()

const LIFT_WALL:=19.25
const GLASS_WALL:=14.85

func _enclosure(shaft:bool)->void:
	# On the inner run the concrete plan has not changed, but instead of open
	# air one sees the freight well and the observation gallery behind it.
	var wall:=LIFT_WALL if shaft else GLASS_WALL
	var top:=23.77 if shaft else 13.752
	var deep:=19.726 if shaft else 8.045
	var span:=wall*2.+1.
	var hue:="3f5c65" if shaft else "779498"
	k.box(Vector3(.0,-deep,-6.),Vector3(span,.72,54.),INK)
	k.box(Vector3(.0,top,-6.),Vector3(span,1.,56.),STEEL,F.RIB)
	for s in [-1.,1.]:
		k.push(Vector3(s*wall,0.,-6.),-s*PI*.5)
		k.box(Vector3(0.,.5*(top-deep),-.42 if shaft or s<0. else -2.758),Vector3(53.98,top+deep,.988),hue,F.TILE)
		k.pop()
		k.push(Vector3(.0,0.,-6.+26.33*s),PI if s>0. else 0.)
		k.box(Vector3(0.,(top-deep)*.5,-.372),Vector3(span,top+deep,.915),hue,F.RIB)
		for j in 5:
			var h:=j*5.+2.
			if h>top:break
			k.box(Vector3(.0,h,.173),Vector3(span,.41,.658),INK)
			k.face(Vector3(.0,h,.534),X*(span-.813),Y*.166,TIN)
			_windows(Vector3(.0,h-2.531,.378),span*.853,2.939,13,.28,DARK_C)
		k.pop()
	for index in 7:
		var z:=12.-6.32*index
		k.box(Vector3(0.,top-.935,z),Vector3(span,.724,.669),TIN)
		for s in [-1.,1.]:
			k.box(Vector3(wall*.5*s,top-.57,z-3.),Vector3(3.597,.21,4.21),"6993a4",F.LIT)
			k.beam(Vector3(s*(wall-3.588),top-1.096,z),Vector3(s*(wall-.492),top-4.347,z),.711,.71,STEEL)
			_lamp(Vector3(s*3.508,top-1.352,z-.28),3.412,ICE)

func _transfer_bay(id:int)->void:
	# An interrupted unload. The partly raised curtain leaves a glimpse of
	# stacked freight and the steel shelving through the protected opening.
	k.box(Vector3(.0,2.322,-1.643),Vector3(5.866,4.611,.191),INK,F.RIB)
	k.box(Vector3(.0,.11,-.611),Vector3(5.524,.223,1.984),paint,F.CAST)
	for s in [-1.,1.]:
		k.box(Vector3(2.392*s,2.121,-.613),Vector3(.568,4.246,1.866),STEEL,F.ENAMEL)
		k.face(Vector3(s*2.393,1.126,.325),X*.316,Y*1.683,accent,F.CAUTION)
		k.box(Vector3(s*1.903,.546,.543),Vector3(.172,1.093,.179),accent)
		k.face(Vector3(s*1.903,.863,.636),X*.172,Y*.181,INK)
	k.box(Vector3(0.,3.425,.038),Vector3(4.413,1.743,.357),paint,F.ROLLER)
	k.box(Vector3(0.,2.565,.073),Vector3(4.551,.133,.428),INK)
	k.face(Vector3(0.,3.344,.227),X*4.266,Y*.519,stripe,F.ROLLER)
	k.text("0"+str(id+1),Vector3(.0,3.331,.236),.397,BONE,1.612)
	_lamp(Vector3(0.,3.954,.511),1.58,lamp)
	k.box(Vector3(-.927,1.308,-.791),Vector3(1.831,.084,1.383),TIN)
	k.box(Vector3(-.927,.732,-.795),Vector3(1.731,1.046,1.242),STEEL,F.RIB)
	k.box(Vector3(.94,.955,-.809),Vector3(1.718,1.465,1.253),k.swap("80634a","568388"),F.RIB)
	k.face(Vector3(.94,1.216,-.175),X*1.418,Y*.303,INK)
	k.text(k.swap("HKL","B07"),Vector3(.94,1.214,-.168),.161,BONE,1.148)
	k.layer=k.fine
	for j in 4:
		var x:float=-1.581+j*.437
		k.box(Vector3(x,1.678,-.717),Vector3(.413,.646,1.11),stripe if j%2 else TIN,F.ENAMEL)
		k.face(Vector3(x,1.772,-.156),X*.255,Y*.131,BONE)
	for x in [-1.931,.0]:
		k.box(Vector3(x,1.356,-.259),Vector3(.084,2.302,.119),TIN,F.INOX)
	k.box(Vector3(-.927,.456,-.152),Vector3(1.577,.132,.083),BLACK)
	for i in [-1.,1.]:
		k.box(Vector3(.94+i*.551,.948,-.173),Vector3(.075,1.447,.079),BLACK)
	k.face(Vector3(-.987,2.384,-1.532),X*1.817,Y*.076,lamp,F.LIT)
	k.layer=k.structure

func _portal(p:Vector3,w:float,h:float,number:String)->void:
	_gate(p,w,h,number)
	var prev:=k.layer
	k.push(p)
	k.layer=k.fine
	for s in [-1.,1.]:
		var x:float=w*.248*s
		k.box(Vector3(w*.022*s,h*.475,.173),Vector3(.074,h*.871,.141),BLACK,F.RUBBER)
		k.face(Vector3(x,h*.807,.23),X*w*.356,Y*.157,INK,F.GRILLE)
		k.face(Vector3(x,h*.762,.232),X*w*.36,Y*.029,TIN,F.INOX)
		k.face(Vector3(x,h*.266,.23),X*w*.331,Y*.069,STEEL,F.ENAMEL)
		k.box(Vector3(w*.058*s,h*.369,.254),Vector3(.129,.551,.091),INK,F.ENAMEL)
		k.box(Vector3(w*.058*s,h*.37,.303),Vector3(.048,.376,.082),TIN,F.INOX)
		for y in [.137,.224,.716,.856]:
			k.box(Vector3(w*.439*s,y*h,.233),Vector3(.178,.091,.093),TIN,F.INOX)
			k.face(Vector3(w*.439*s,y*h,.283),X*.069,Y*.041,BLACK)
		var frame_x:float=(.5*w+.226)*s
		for y in [.329,h-.453]:
			k.face(Vector3(frame_x,y,.728),X*.379,Y*.125,INK)
			k.face(Vector3(frame_x,y,.734),X*.284,Y*.064,BLUE_STEEL,F.GRILLE)
	k.box(Vector3(.0,.021,.387),Vector3(w,.04,.581),BLACK)
	k.face(Vector3(.0,.042,.569),X*(w-.068),-Z*.139,TIN,F.RIB)
	k.layer=prev
	k.pop()

func _access_ladder(p:Vector3,h:float,hue:String)->void:
	# Keep the narrow rungs and the long stiles in a single visible batch
	# when switching into battery mode halfway through the approach.
	var prev:=k.layer
	k.layer=k.background
	_ladder(p,h,hue)
	k.layer=prev
