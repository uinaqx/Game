## The north wall is the maintenance gallery of the freight hoist.
## Near the players, recess all controls and handles inside their surveyed
## footprints. The 08 indicator sits above the end of the tracks.
extends "res://world/shaft_atrium_roof.gd"

const Service=preload("res://world/service.gd")

func _plate(at:Vector3,size:Vector2,color:String,face:String,lit:=false)->void:
	k.box(at,Vector3(size.x,size.y,.029),color,F.ENAMEL)
	k.text(face,at+Z*.017,size.y*.676,ECRU,size.x*.833,.0,lit)

func _fasteners(p:Vector3,w:float,h:float)->void:
	var prior:=k.layer
	_fine()
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			var at:=p+Vector3(sx*w*.5,sy*h*.5,.0)
			k.face(at,X*.042,Y*.042,CHROME,F.INOX)
			k.face(at+Z*.003,X*.027,Y*.009,INK)
	k.layer=prior

func _electrical(width:float,height:float,serial:int)->void:
	# A latching breaker panel, numbered dial, indicator test and conduit
	# drop. Keep the red master lever a distinct silhouette on battery.
	_near()
	var center:=Y*height*.5
	k.box(center,Vector3(width,height,.138),SLATE,F.ENAMEL,.025)
	k.face(center+Z*.071,X*(width-.082),Y*(height-.105),INK,F.RUBBER)
	k.box(center+Z*.077,Vector3(width-.114,height-.143,.019),STEEL,F.ENAMEL)
	k.face(center+Z*.092-Y*.233,X*(width-.233),Y*.24,IRON,F.GRILLE)
	_fasteners(center+Z*.096,width-.182,height-.211)
	k.push(Vector3(-width*.172,height*.681,.12))
	k.tube(-Z*.026,Z*.021,.103,INK,12,F.STEEL)
	k.face(Z*.025,X*.123,Y*.124,ECRU,F.FAIR)
	k.face(Z*.029,Vector3(.012,.006,.0),Vector3(-.041,.076,.0),RUST)
	k.pop()
	for j in 3:
		var p:=Vector3(width*(.011+.104*j),height*.718,.094)
		k.face(p,X*.071,Y*.076,INK)
		k.face(p+Z*.004,X*.047,Y*.043,MINT if (j+serial)%3 else RED,F.LIT)
	k.push(Vector3(width*.217,height*.45,.09),.0)
	k.box(Z*.016,Vector3(.136,.146,.047),INK)
	k.box(Vector3(.0,.021,.061),Vector3(.161,.047,.068),RUST,F.ENAMEL)
	k.pop()
	_fine()
	k.text("24 V" if serial%2 else "10 kV",Vector3(-width*.141,height*.461,.099),.069,ECRU,.308)
	for n in 2:
		var d:float=2.*n-1.
		k.tube(X*.223*d,X*.223*d-Y*.176,.038,CHROME,7)
		k.tube(X*.223*d-Y*.086,X*.223*d-Y*.627,.023,INK,6,F.RUBBER)
		k.box(Vector3(-width*.426,height*(.276+.467*n),.096),Vector3(.038,.118,.024),CHROME)
	_near()

func _bank(w:float,h:float,tint:String,stacked:bool)->void:
	_near()
	k.face(Vector3(.0,h*.493,.0),X*w,Y*(h*.96),tint,F.ENAMEL)
	k.box(Vector3(.0,.289,.041),Vector3(w,.396,.16),STEEL)
	k.face(Vector3(.0,.401,.122),X*w,Y*.082,RED,F.PAINT)
	for y in [1.108,h-.536]:
		k.box(Vector3(.0,y,.052),Vector3(w,.149,.107),IRON)
		k.face(Vector3(.0,y+.032,.106),X*(w-.182),Y*.048,CHROME)
	var count:=maxi(1,floori(w/1.172))
	for j in count:
		var x:float=((j+.5)/count-.5)*w
		k.face(Vector3(x,.783,.02),X*(w/count-.088),Y*.423,SLATE,F.GRILLE)
		if stacked:
			k.face(Vector3(x,h-1.172,.032),X*(w/count-.088),Y*1.094,SLATE,F.GRILLE)
			k.face(Vector3(x,h-1.172,.038),X*.036,Y*1.089,INK)
	k.box(Vector3(.0,h-.073,.046),Vector3(w,.128,.158),CHROME)

func _service_door(w:float,h:float,color:String)->void:
	_near()
	var width:=w*.464
	k.face(Y*(h*.5)+Z*.005,X*w,Y*h,INK,F.RUBBER)
	for sign_x:float in [-1.,1.]:
		var x:=w*.247*sign_x
		k.box(Vector3(x,h*.5,.038),Vector3(width,h-.136,.055),color,F.ENAMEL)
		k.face(Vector3(x,h*.619,.067),X*width*.768,Y*h*.56,STEEL,F.PAINT)
		k.face(Vector3(x,h*.68,.072),X*width*.614,Y*h*.35,BLACK,F.GLASS)
		k.face(Vector3(x,h*.831,.074),X*width*.47,Y*.044,MINT,F.LIT)
		k.box(Vector3(x,h*.18,.087),Vector3(width*.83,.292,.027),INK,F.GRILLE)
		k.tube(Vector3(x*.43,h*.44,.106),Vector3(x*.43,h*.51,.106),.021,CHROME,6,F.INOX)
		k.box(Vector3(.486*w*sign_x,h*.5,.08),Vector3(.095,h+.108,.136),IRON)
		k.face(Vector3(.486*w*sign_x,h*.5,.149),X*.058,Y*h*.691,ECRU,F.CAUTION)
	k.box(Y*(h+.108)+Z*.06,Vector3(w+.07,.155,.148),IRON)

# Rotors turn in the global XY plane. A grille remains between the fan
# and the moving actor, and cap bolts stay on the same local face.
func _fan(radius:float,live:bool)->void:
	_disc(Z*.017,radius,24,INK)
	k.ring(Z*.054,radius*.819,radius,STEEL,24)
	k.ring(Z*.056,radius*.891,radius*.932,CHROME,24)
	for i in 7:
		var arm:=Y.rotated(Z,i*TAU/7.)
		var arc:=arm.cross(Z)
		var p:=arm*(radius*.49)+Z*.023
		if live:
			k.vane(Vector3.ZERO,p,arc*radius*.268,(arm+arc*.287)*radius*.546,SLATE)
		else:
			k.face(p,arc*radius*.268,(arm+arc*.287)*radius*.546,SLATE,F.ENAMEL)
	if live:
		_disc(Z*.091,radius*.19,12,RUST,F.ENAMEL)
		_disc(Z*.104,radius*.091,9,CHROME,F.INOX)
	else:
		k.tube(Z*.024,Z*.091,radius*.19,RUST,10,F.ENAMEL)
		k.tube(Z*.091,Z*.104,radius*.091,CHROME,7,F.INOX)
	_fine()
	for i in 13:
		var v:=float(i-6)/7.5
		var width:=2.*sqrt(1.-v*v)*radius*.826
		k.face(Y*(radius*.84*v)+Z*.11,X*width,Y*.015,IRON)
	for i in 14:
		var p:=X.rotated(Z,i*TAU/14.)*radius*.961
		k.face(p+Z*.062,X*.034,Y*.034,INK)
	for i in 3:
		var r:float=radius*(.298+i*.223)
		k.ring(Z*.113,r-.009,r+.009,IRON,24)
	_near()

func _cabinet(w:float,h:float,bay:int)->void:
	var short:=w<3.1
	_near()
	_bank(w,h,"757b68",h>4.)
	if short:
		k.push(Vector3(-.445,.807,.041))
		_electrical(.716,1.276,bay)
		k.pop()
		k.push(Vector3(.406,1.858,.033))
		_fan(.41,false)
		k.pop()
		_plate(Vector3(.367,1.23,.041),Vector2(.62,.18),IRON,"PWR")
		if h>4.:
			_plate(Vector3(0.,h-2.27,.069),Vector2(1.71,1.024),RUST,"08")
			_light(Vector3(.0,2.491,.071),1.615,MILK,.822)
		return
	if bay==0:
		# Observer's booth looking straight down the south apron.
		_windows(Vector3(-.967,1.955,.037),w-2.54,1.307,bay)
		_service_door_at(w*.5-1.193,1.735,2.87,SAGE)
		_near()
		_sill(Vector3(-.962,1.215,.08),w-2.54,.097,.22,IRON)
		_light(Vector3(-1.339,3.029,.041),3.129,MILK,1.31)
		_plate(Vector3(w*.5-1.168,3.412,.087),Vector2(1.67,.429),INK,"B2")
		_far()
		Service.clipboard(k,Vector3(-.417,1.841,.123),"值班记录")
		# A folded shift pass and a half-finished cup sit on the sill.
		var pass_at:=Vector3(-2.092,1.279,.102)
		k.box(pass_at,Vector3(.228,.027,.154),SAGE)
		k.box(pass_at+Y*.017,Vector3(.222,.008,.133),MILK)
		k.face(pass_at+Vector3(-.04,.024,.0),X*.081,-Z*.108,INK,F.GRILLE)
		k.face(pass_at+Vector3(.052,.024,.013),X*.071,-Z*.044,RUST,F.PAINT)
		Service.mug(k,Vector3(-1.633,1.269,.11))
		_near()
	elif bay==1:
		var capacity:=mini(4,floori(w/1.146))
		for j in capacity:
			var p:float=(float(j)+.5-capacity*.5)*1.138
			k.push(Vector3(p,.749,.029))
			_electrical(.932,1.51,j)
			k.pop()
		_light(Vector3(.0,2.553,.052),w*.622,MINT,1.1)
		k.box(Vector3(.0,2.851,.012),Vector3(w-.298,.193,.112),IRON)
	elif bay==2:
		_windows(Vector3(.0,4.987,.036),w-.363,1.713,bay)
		_near()
		k.face(Vector3(.0,1.84,.011),X*(w-.596),Y*3.108,IRON,F.ROLLER)
		k.face(Vector3(.0,1.12,.018),X*(w-.627),Y*.152,ECRU,F.CAUTION)
		k.text("P4",Vector3(.0,2.28,.031),1.114,CHROME,w*.48)
		for sign_x:float in [-1.,1.]:
			k.box(Vector3(sign_x*(w*.5-.334),1.741,.051),Vector3(.29,3.331,.248),RUST)
			k.face(Vector3(sign_x*(w*.5-.334),1.831,.177),X*.118,Y*2.45,MILK,F.LIT)
		_light(Vector3(.0,3.712,.047),w*.685,MILK,1.1)
	else:
		for side:float in [-1.,1.]:
			k.push(Vector3(w*.239*side,1.784,.04))
			_fan(minf(w*.206,.833),false)
			k.pop()
		_light(Vector3(.0,2.676,.067),w*.7,MILK,.78)

func _service_door_at(x:float,w:float,h:float,color:String)->void:
	k.push(Vector3(x,.053,.027))
	_service_door(w,h,color)
	k.pop()

# The loading apron is a vehicle scale. Flush rails and recessed tread
# pads line up with the tyre marks in the concrete, with sealed cargo on
# opposite sides of the plate. Keep the actual turning area unobstructed.
func _apron(layout:Dictionary)->void:
	_far()
	for side:float in [-1.,1.]:
		var p:=Vector3(side*1.11,.006,-.73)
		k.face(p,X*.796,-Z*6.578,IRON,F.RUBBER)
		for j in 5:
			var at:=p+Vector3(.0,.003,1.308*(j-2))
			k.face(at,X*.715,-Z*1.257,STEEL,F.TILE)
			k.face(at+Y*.002,X*.462,-Z*1.218,"555748",F.CAST)
			for sign_z:float in [-1.,1.]:
				for sign_x:float in [-1.,1.]:
					k.face(at+Vector3(sign_x*.285,.004,sign_z*.518),X*.043,-Z*.061,CHROME,F.INOX)
		var edge:=p+X*(side*.491)
		k.face(edge,X*.068,-Z*6.561,RUST,F.PAINT)
		for dist:float in [-2.883,.0,2.883]:
			k.face(edge+Z*dist+Y*.002,X*.068,-Z*.798,ECRU,F.PAINT)
	# The northbound consignment has inspection seals and a return label.
	# Same fitted cases and collision dimensions as the first passage.
	for i in 2:
		var stack:Dictionary=layout.blocks[i]
		var rect:Rect2=stack.rect
		var width:=rect.size.x*.5-.085
		var depth:=rect.size.y-.089
		var h:float=stack.h
		var shade:=SAGE if i==0 else RUST
		for j in 2:
			var x:=rect.position.x+(.25+.5*j)*rect.size.x
			k.push(Vector3(x,.0,rect.get_center().y))
			k.face(Vector3(.0,h*.554,depth*.5+.014),X*(width*.497),Y*.374,shade,F.ENAMEL)
			var label:String=[["K-07","B07-32"],["09-14","12-18"]][i][j]
			k.text(label,Vector3(-width*.04,h*.55,depth*.5+.021),.108,MILK,width*.28)
			for n in 3:
				var q:=Vector3(width*.158+float(n)*.038,h*.56,depth*.5+.018)
				k.face(q,X*.021,Y*.169,ECRU,F.PAINT)
			var seal:=Vector3(.0,h-.082,depth*.5+.012)
			k.face(seal,X*(width*.628),Y*.082,shade,F.PAINT)
			k.face(seal+Z*.003,X*(width*.351),Y*.021,CHROME)
			k.face(Vector3(.0,h+.003,-.256),X*width*.469,-Z*.125,shade,F.PAINT)
			var dir:=1. if i==0 else -1.
			k.push(X*dir*(width*.5+.002),PI*.5*dir)
			for side:float in [-1.,1.]:
				k.face(Vector3(side*.509,.592,.0),X*.119,Y*.667,shade,F.PAINT)
			k.face(Vector3(.0,.914,.012),X*.462,Y*.064,shade,F.PAINT)
			k.pop()
			k.pop()
	_near()

func _machines(layout:Dictionary)->void:
	_apron(layout)
	var bay:=0
	for b in layout.blocks:
		if b.type!="wall":continue
		var r:Rect2=b.rect
		var c:=r.get_center()
		var h:float=b.h
		var wall:=r.size-Vector2(.39,.39)
		k.push(Vector3(c.x,.0,c.y))
		_near()
		k.box(Vector3(.0,h*.5,.0),Vector3(wall.x,h,wall.y),STEEL,F.ENAMEL)
		k.box(Y*.12,Vector3(r.size.x,.24,r.size.y),INK,F.RUBBER)
		k.box(Y*(h-.19),Vector3(r.size.x,.37,r.size.y),IRON)
		for edge in 4:
			var w:float=wall.x if edge%2==0 else wall.y
			var depth:float=wall.y if edge%2==0 else wall.x
			k.push(Z.rotated(Y,edge*PI*.5)*depth*.5,edge*PI*.5)
			# Each side is serviced from an actual aisle. Avoid unreachable
			# gauges on the back walls facing the plant perimeter.
			var near_side:bool=edge==0 or (edge==1 and c.x<0.) or (edge==3 and c.x>0.)
			if near_side:_cabinet(w,h,[0,1,1,2,3][bay])
			else:
				_bank(w,h,STEEL,h>4.)
				var height:=h*.508
				k.face(Y*height+Z*.031,X*(w-.244),Y*height,INK,F.GRILLE)
				k.face(Y*height+Z*.078,X*(w*.816),Y*.111,ECRU,F.CAUTION)
				for dx in [-.306,.306]:k.box(Vector3(w*dx,height,.109),Vector3(.105,h*.926,.11),SLATE)
			k.pop()
		for sx:float in [-1.,1.]:
			for sz:float in [-1.,1.]:
				k.box(Vector3((wall.x*.5+.026)*sx,h*.5,(wall.y*.5+.026)*sz),Vector3(.177,h,.174),SLATE)
		k.pop()
		bay+=1

func _elevator(p:Vector3,width:float,number:String)->void:
	k.push(p)
	_far()
	k.box(Y*6.98,Vector3(width,13.96,.536),STEEL,F.RIB)
	k.face(Y*5.8+Z*.27,X*(width-.69),Y*10.82,INK,F.ROLLER)
	for side:float in [-1.,1.]:
		k.box(Vector3((width*.5-.413)*side,7.28,.411),Vector3(.61,14.56,.576),SLATE)
		k.box(Vector3((width*.5-.555)*side,7.28,.72),Vector3(.207,14.53,.136),IRON)
		k.face(Vector3((width*.5-.557)*side,8.8,.789),X*.11,Y*9.18,MILK,F.LIT)
		k.box(Vector3((width*.5-.291)*side,6.815,.724),Vector3(.323,2.483,.11),RUST)
	k.face(Y*7.61+Z*.277,X*(width-1.62),Y*2.712,SAGE,F.ENAMEL)
	k.face(Y*6.36+Z*.281,X*(width-1.62),Y*.081,CHROME)
	k.text(number,Y*7.71+Z*.288,2.031,ECRU,width*.51)
	k.face(Y*2.278+Z*.29,X*(width-1.17),Y*.237,RED,F.PAINT)
	k.face(Y*2.608+Z*.29,X*(width-1.17),Y*.121,ECRU,F.PAINT)
	k.box(Vector3(.0,12.63,.473),Vector3(width-.79,1.217,.416),RUST,F.ENAMEL)
	_light(Vector3(.0,12.35,.762),width*.79,MILK,1.113)
	_fine()
	for j in 11:
		var pt:=Vector3((j-5)*width*.069,11.064,.344)
		k.box(pt,Vector3(.087,.46,.071),SLATE)
		for i in 2:k.face(pt+Vector3(.0,(i-.5)*.279,.04),X*.041,Y*.041,CHROME)
	k.pop()
	_far()

func _stairs(a:Vector3,dir:float)->void:
	# Landings riveted into the piers, with the full stair envelope above
	# the walkable floor. These steps rise from service level +5 to +10.
	_far()
	var delta:=Vector3(7.97*dir,5.585,.0)
	var b:=a+delta
	for side:float in [-1.,1.]:
		var off:=Z*(side*.647)
		k.beam(a+off,b+off,.138,.212,SLATE)
		k.beam(a+off+Y,b+off+Y,.072,.069,RUST)
		k.beam(a+off+Y*.46,b+off+Y*.46,.048,.046,STEEL)
		for i in 8:
			var p:=a+delta*(i/7.)+off
			k.box(p+Y*.497,Vector3(.057,1.049,.065),IRON)
	for j in 28:
		var p:=a+delta*((j+.5)/28.)
		k.face(p-Y*.032,X*.313,Z*1.29,IRON,F.STEEL)
		for side:float in [-1.,1.]:
			k.face(p+X*(side*.1565),-Z*(1.29*side),Y*.064,CHROME,F.INOX)

func _bearing_wall(front:bool)->void:
	var origin:=Z*(LOCK_Z if front else CONTROL.z)
	k.push(origin,PI if front else .0)
	_far()
	if front:
		k.face(Y*13.725,X*32.42,Y*17.67,CONCRETE,F.CAST)
		for sign_x:float in [-1.,1.]:
			k.face(Vector3(sign_x*9.17,2.445,.0),X*14.08,Y*4.89,CONCRETE,F.CAST)
		if k.arrival!=14:_boarding()
	else:
		_wheelhouse()
	k.face(Y*18.315+Z*.011,X*31.49,Y*7.8,"616763",F.RIB)
	k.face(Y*15.607+Z*.024,X*30.79,Y*.47,RUST,F.PAINT)
	for sign_x:float in [-1.,1.]:
		k.box(Vector3(sign_x*13.33,7.39,.342),Vector3(.869,14.78,.693),STEEL,F.ENAMEL)
	for i in 5:
		var pos:=Vector3((i-2)*6.11,17.979,.498)
		k.push(pos)
		_fan(1.608,true)
		k.pop()
		_far()
		k.face(pos-Y*1.984,X*4.386,Y*.181,MILK,F.LIT)
	k.box(Vector3(.0,10.64,1.17),Vector3(31.97,.338,2.32),STEEL,F.ENAMEL)
	_deck_rail(Vector3(.0,10.802,2.228),31.84)
	for x in [-13.,-8.,-3.,2.,7.,12.]:
		k.beam(Vector3(x,8.611,.41),Vector3(x,10.54,2.04),.349,.305,STEEL)
	if front:
		_elevator(Vector3(-7.95,.0,.029),9.38,"B2")
		_elevator(Vector3(7.964,.0,.029),9.33,"01")
		k.box(Vector3(.61,4.99,1.011),Vector3(30.55,.317,2.13),SLATE)
		_deck_rail(Vector3(.61,5.176,2.051),30.54)
		k.push(Vector3(15.29,5.25,1.65))
		_stairs(Vector3(.0,.0,.0),-1.)
		k.pop()
	else:
		# The security gate and keypad are mounted independently. The
		# craneway's red facade above them remains visible from the bridge.
		_elevator(Vector3(7.73,.0,.33),9.78,"04")
		k.box(Vector3(-6.04,5.074,1.212),Vector3(17.73,.405,2.421),IRON)
		_deck_rail(Vector3(-6.04,5.269,2.401),17.71)
		for x in [-11.86,-8.21,-.96,2.03]:
			k.beam(Vector3(x,3.134,.262),Vector3(x,5.058,2.309),.256,.276,STEEL)
		_stairs(Vector3(-12.949,5.23,2.87),1.)
		k.box(Vector3(-4.55,4.169,.444),Vector3(7.374,.96,.65),SAGE,F.ENAMEL)
		k.text("B2",Vector3(-6.979,4.16,.781),.646,MINT,1.223,.0,true)
		k.text("气密门",Vector3(-4.579,4.142,.781),.42,ECRU,2.531)
		for j in 3:
			var x:=float(j)*.335
			var pt:=Vector3(-2.888+x,4.137,.784)
			k.face(pt,Vector3(.097,.0,.0),Vector3(.0,.41,.0),MINT,F.LIT)
		for x in [-7.18,-1.92]:
			k.box(Vector3(x,2.026,.35),Vector3(.33,3.597,.423),IRON)
			k.face(Vector3(x,2.187,.564),X*.18,Y*2.522,MINT,F.LIT)
			k.halo(Vector3(x,2.186,.613),MINT,.82)
		_light(Vector3(-4.54,4.749,.47),4.297,MILK,1.265)
		_fine()
		Service.surveillance(k,Vector3(-6.83,3.45,.217),.25)
		Service.extinguish(k,Vector3(-2.27,.012,.411))
		_far()
	# Cable hangers above the observation gallery.
	for i in 3:
		var y:=13.467+i*.317
		k.tube(Vector3(-15.09,y,.965),Vector3(15.09,y,.965),.114,SLATE if i else RED,9)
	for x:float in [-10.6,10.6]:
		_light(Vector3(x,14.453,.811),2.33,MINT,.906)
	k.pop()
	_near()
