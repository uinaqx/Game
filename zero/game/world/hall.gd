## Three buildings on the inner ring. The outer branch doubles as logistics,
## the corresponding inner branch operates as the cold-storage plant.
extends "res://world/hall_gallery.gd"

const Wings=preload("res://world/hall_wings.gd")
var stations:Array[Dictionary]=[]

func build(kit:K,plan:Dictionary)->void:
	_start(kit,plan)
	_floor_services(plan)
	stations=plan.blocks
	inner=width+2.79
	roof=10.32 if deck==5 else (13.17 if deck==3 else 11.73)
	for side in [-1.,1.]:
		k.push(Vector3(side*inner,0.,-6.),-side*PI*.5)
		_wall(side)
		match deck:
			1:_store(side)
			3:_pump_gallery(side)
			5:_control(side)
		k.pop()
	_end(false)
	_end(true)
	_ceiling()

func _wall(side:float)->void:
	Wings.new().wall(k,deck,side,LONG,roof,paint,stripe,PITCH)
	k.box(Vector3(0.,.182,.157),Vector3(LONG,.36,.29),INK)
	k.face(Vector3(.0,.506,.038),X*LONG,Y*.363,IRON,F.ENAMEL)
	for i in 8:_jamb((i-3.5)*PITCH,i)
	if deck!=5:_gallery(side)
	if deck==1:
		for i in 7:
			_observation(Vector3((i-3)*PITCH,8.852,.946),5.128,2.495,4,i+int(side)+2)

func _store(side:float)->void:
	for i in 7:
		if Wings.in_bay(deck,side,i):continue
		k.push(X*((i-3)*PITCH)+Z*.125)
		if i==2 or i==5:
			_dock(4.266,3.794,"0"+str(i+1),i==2)
			if i==2 and side>0:_pallet_truck()
		elif i==1:
			_gate(Vector3.ZERO,3.01,3.711,"02")
		else:
			_shelf(i+int(side)+2,4.92,1.42)
		k.pop()
	# Continuous insulated conduits below the inspection windows.
	for n in 3:
		var y:=6.18+n*.273
		k.tube(Vector3(-23.886,y,.817),Vector3(23.886,y,.817),.116,accent if n==0 else IRON,10,F.INOX)
	k.layer=k.fine
	for j in 8:
		var x:=(j-3.5)*PITCH
		k.box(Vector3(x,6.451,.962),Vector3(.136,.973,.104),TIN)
		for high in [-1.,1.]:
			k.box(Vector3(x,6.451+high*.414,.788),Vector3(.118,.102,.414),STEEL)
	k.layer=k.background
	if side==1.:
		k.box(Vector3(.163,6.67,.996),Vector3(5.164,1.166,.146),STEEL)
		_notice(Vector3(.16,6.661,1.117),k.swap("A07","B07"),4.961,.937,stripe)
	else:
		k.box(Vector3(5.94,6.67,.996),Vector3(4.984,1.16,.145),STEEL)
		_notice(Vector3(5.94,6.661,1.117),"24 t",4.783,.935,INK)
	k.layer=k.structure

func _dock(w:float,h:float,word:String,local_switch:bool=true)->void:
	_shutter(Vector3.ZERO,w,h,word)
	k.layer=k.fine
	k.box(Vector3(0,.089,.217),Vector3(w,.162,.147),RECESS)
	k.box(Vector3(0,h-.222,.266),Vector3(w-.045,.096,.197),IRON)
	k.face(Vector3(0,h-.416,.182),X*(w-.123),Y*.175,STEEL,F.GRILLE)
	for s in [-1.,1.]:
		var dx:float=s*(w*.5+.133)
		k.box(Vector3(dx,h*.684,.355),Vector3(.114,h*.452,.083),INK)
		k.face(Vector3(dx,h*.821,.398),X*.045,Y*.402,TIN)
		k.box(Vector3(s*w*.434,.072,.81),Vector3(.349,.144,.346),STEEL)
		k.face(Vector3(s*w*.434,.94,.889),X*.117,Y*.042,LIGHT)
		k.box(Vector3(s*w*.359,.43,.211),Vector3(.311,.118,.089),INK)
		k.box(Vector3(s*w*.359,.467,.268),Vector3(.236,.051,.046),TIN,F.INOX)
		if s==1. and local_switch:_box_switch(Vector3(dx,1.569,.462))
	k.face(Vector3(.0,.018,1.),X*(w+.348),-Z*1.172,IRON,F.RIB)
	k.face(Vector3(.0,.021,1.533),X*(w+.287),-Z*.147,accent,F.PAINT)
	k.layer=k.structure

# A single hand truck in the loading recess. Its axle stays behind the
# striped curb. Leave the through-route empty, even on a diagonal approach.
func _pallet_truck()->void:
	k.push(Vector3(.214,0.,1.525),PI*.54)
	var body:=k.swap("97493c","5c7366")
	k.box(Vector3(.0,.254,-.543),Vector3(.797,.289,.298),body,F.ENAMEL,.044)
	k.box(Vector3(.0,.198,-.78),Vector3(.371,.143,.32),STEEL)
	k.box(Vector3(.0,.432,-.563),Vector3(.573,.126,.27),body)
	k.layer=k.background
	for s in [-1.,1.]:
		k.box(Vector3(.281*s,.127,.253),Vector3(.209,.122,1.56),body,F.ENAMEL,.031)
		k.tube(Vector3(.194*s,.075,.874),Vector3(.368*s,.075,.874),.074,BLACK,8,F.RUBBER)
		k.tube(Vector3(.028*s,.131,-.796),Vector3(.147*s,.131,-.796),.131,RECESS,12,F.RUBBER)
		k.beam(Vector3(.083*s,1.034,-1.013),Vector3(.184*s,1.132,-1.045),.036,.043,BLACK)
		k.beam(Vector3(.184*s,1.132,-1.045),Vector3(.164*s,1.274,-1.077),.037,.042,BLACK)
	k.box(Vector3(0.,1.272,-1.077),Vector3(.361,.044,.052),BLACK,F.RUBBER)
	k.beam(Vector3(0.,.25,-.746),Vector3(0.,1.071,-1.021),.067,.084,STEEL)
	k.cylinder(Vector3(0.,.33,-.764),.107,.281,IRON,10)
	k.box(Vector3(.0,1.071,-1.017),Vector3(.226,.049,.046),INK)
	k.layer=k.fine
	k.box(Vector3(.0,1.201,-1.057),Vector3(.241,.026,.029),TIN)
	k.tube(Vector3(.0,.417,-.754),Vector3(.0,.562,-.754),.041,TIN,8,F.INOX)
	for s in [-1.,1.]:
		k.tube(Vector3(.146*s,.131,-.796),Vector3(.153*s,.131,-.796),.073,TIN,10,F.INOX)
		k.face(Vector3(.281*s,.191,.368),X*.078,-Z*.921,IRON,F.PAINT)
		k.face(Vector3(.396*s,.126,.638),-Z*s*.391,Y*.071,STEEL,F.PAINT)
		k.box(Vector3(.291*s,.336,-.557),Vector3(.081,.193,.105),IRON)
	k.layer=k.structure
	k.pop()

func _shelf(id:int,w:float,d:float)->void:
	var rail:=k.swap("72433b","596b66")
	var body:=k.swap("927c60","93a5a4")
	var box_depth:=d*.707
	var edge:=w*.5-.066
	for sx in [-1.,1.]:
		for z in [.087,d-.063]:
			k.box(Vector3(sx*edge,2.083,z),Vector3(.116,4.166,.112),IRON)
			k.box(Vector3(sx*edge,.073,z),Vector3(.227,.146,.221),STEEL)
		k.layer=k.fine
		k.beam(Vector3(sx*edge,.3,.094),Vector3(sx*edge,1.566,d-.092),.063,.073,TIN)
		k.beam(Vector3(sx*edge,1.566,d-.092),Vector3(sx*edge,2.929,.094),.063,.073,TIN)
		k.box(Vector3(sx*edge,.329,d+.042),Vector3(.149,.646,.121),accent)
		k.face(Vector3(sx*edge,.338,d+.107),X*.119,Y*.244,GOLD,F.CAUTION)
		k.layer=k.structure
	k.box(Vector3(0.,4.182,.11),Vector3(w,.147,.117),STEEL)
	var space:=(w-.307)/3.
	for j in 3:
		var base:=.246+j*1.296
		k.box(Vector3(0.,base,d*.5),Vector3(w,.154,d),rail)
		k.face(Vector3(0.,base+.044,d+.002),X*w,Y*.026,IRON,F.INOX)
		k.face(Vector3(0.,base,d+.007),X*.519,Y*.117,INK)
		k.text("A07" if (id+j)%2 else "B07",Vector3(0.,base,d+.011),.09,LIGHT,.309)
		for n in 3:
			var code:=(id*3+n*4+5*j)%11
			if code in [1,7]:continue
			var height:=k.rng.randf_range(.673,1.033)
			var z:=d-k.rng.randf_range(.058,.229)
			var x:=space*(n-1)+k.rng.randf_range(-.041,.041)
			var length:=space-.133-k.rng.randf_range(.0,.275)
			var tint:=body if code in [2,3,4] else (paint if code%2 else k.swap("49585a","507179"))
			k.push(Vector3(x,base+.077,z))
			var finish:=F.RIB if code==0 else (F.ENAMEL if code>4 or after else F.RUBBER)
			k.box(Vector3(0.,height*.5,-box_depth*.5),Vector3(length,height,box_depth),tint,finish)
			k.face(Vector3(length*.189,height*.423,.006),X*.218,Y*.159,LIGHT)
			k.layer=k.background
			k.face(Vector3(length*.189,height*.423+.027,.011),X*.183,Y*.068,IRON,F.GRILLE)
			k.face(Vector3(length*.163,height*.423-.041,.011),X*.109,Y*.026,stripe)
			k.layer=k.fine
			if after or code in [0,5,6,10]:
				k.box(Vector3(.0,height-.093,-box_depth*.5),Vector3(length+.032,.132,box_depth+.031),IRON)
				for sx in [-1.,1.]:
					k.face(Vector3(length*sx*.346,height-.172,.023),X*.073,Y*.137,TIN,F.ENAMEL)
					k.face(Vector3(length*sx*.346,height-.173,.027),X*.049,Y*.047,BLACK)
				k.face(Vector3(-length*.251,height*.512,.009),X*.219,Y*.087,INK,F.RUBBER)
			else:
				k.face(Vector3(0.,height-.081,.004),X*length,Y*.093,"b69a70",F.PAINT)
				k.face(Vector3(-length*.229,height*.5,.008),X*.054,Y*height,INK,F.RUBBER)
				k.face(Vector3(-length*.229,height+.005,-box_depth*.5),X*.054,-Z*box_depth,INK,F.RUBBER)
				if code==3:k.face(Vector3(.0,height*.516,.011),X*length,Y*.018,STEEL)
			k.layer=k.structure
			k.pop()
	# Inventory scanner and hang-tag at the open end of selected racks.
	if id%2==0:
		_box_switch(Vector3(-edge,1.471,d+.111))
		k.layer=k.background
		Service.clipboard(k,Vector3(-edge+.528,1.563,d+.044),k.swap("货物编码","封签"))
		k.layer=k.structure

func _pump_gallery(side:float)->void:
	# Long supply and return headers. Flanges are open sleeves around the
	# carry pipe. Their hidden caps never enter the shadow pass.
	k.layer=k.background
	for j in 3:
		var height:=8.477+j*1.07
		k.tube(Vector3(-23.886,height,1.075),Vector3(23.886,height,1.075),.477,stripe if j==0 else paint,16,F.INOX,false)
		k.layer=k.fine
		for i in 7:
			var x:=(i-3)*PITCH
			k.tube(Vector3(x-.091,height,1.075),Vector3(x+.091,height,1.075),.517,STEEL,14,F.STEEL,false)
		k.layer=k.background
	for i in 8:
		var x:=(i-3.5)*PITCH
		k.box(Vector3(x,9.577,1.602),Vector3(.132,3.632,.119),STEEL)
		for y in [7.897,11.245]:
			k.box(Vector3(x,y,1.013),Vector3(.147,.169,1.347),IRON)
	k.layer=k.structure
	for i in 7:
		if Wings.in_bay(deck,side,i):continue
		k.push(Vector3((i-3)*PITCH,0.,.11))
		if i==5 or i==1:
			_dock(4.256,3.889,"P4",i==1)
		else:_riser(side,i)
		k.pop()

func _riser(side:float,id:int)->void:
	var material:=k.swap("6a7e82","81a6a5")
	var number:="0"+str(id+2)
	k.box(Vector3(0.,.311,.794),Vector3(5.169,.622,1.596),INK,F.CAST)
	k.box(Vector3(0.,.629,.811),Vector3(5.237,.102,1.613),IRON)
	k.face(Vector3(0.,.364,1.603),X*4.786,Y*.187,STEEL,F.GRILLE)
	for sign_x in [-1.,1.]:
		var x:float=sign_x*1.465
		var upright:=Vector3(x,.0,.836)
		k.tube(upright+Y*.677,upright+Y*6.42,.495,material,16,F.INOX,false)
		k.layer=k.background
		k.bend(upright+Y*6.42-X*sign_x,X*sign_x,Y,1.,.495,material,4,10,F.INOX)
		k.tube(upright-X*sign_x+Y*7.42,Vector3(0.,7.42,.836),.495,material,12,F.INOX,false)
		k.layer=k.fine
		for y in [.923,3.638,5.981]:
			k.tube(upright+Y*(y-.082),upright+Y*(y+.082),.561,STEEL,14,F.STEEL,false)
		k.layer=k.background
		k.tube(upright+Y*.674,upright+Y*.892,.632,IRON,14,F.STEEL,false,.5)
		k.tube(upright+Y*2.707,upright+Y*2.969,.502,stripe,16,F.STEEL,false)
		k.face(Vector3(x,2.841,1.342),X*.261,Y*.103,LIGHT,F.PAINT)
		k.layer=k.fine
		# Service tubes, close to the main return pipe.
		k.tube(Vector3(x+sign_x*.672,.668,.819),Vector3(x+sign_x*.672,4.567,.819),.077,IRON,7,F.INOX,false)
		for y in [1.249,3.272]:
			k.box(Vector3(x+sign_x*.609,y,.902),Vector3(.423,.105,.123),INK)
			k.face(Vector3(x+sign_x*.704,y,.972),X*.057,Y*.056,TIN,F.INOX)
		k.layer=k.structure
		k.tube(Vector3(x,1.838,1.186),Vector3(x,1.838,1.465),.294,STEEL,12,F.INOX,true,.167)
		k.ring(Vector3(x,1.838,1.586),.252,.317,accent,16,F.ENAMEL)
		k.layer=k.fine
		k.tube(Vector3(x,1.838,1.54),Vector3(x,1.838,1.585),.317,accent,16,F.STEEL,false)
		k.layer=k.background
		k.tube(Vector3(x,1.838,1.43),Vector3(x,1.838,1.626),.096,TIN,8,F.INOX)
		for n in 3:
			var axis:=X.rotated(Z,n*PI/3.+.314)
			k.face(Vector3(x,1.838,1.58),axis*.552,axis.rotated(Z,PI*.5)*.044,accent)
		k.layer=k.structure
	if id==3 or (id==4 and side>0):_gauges(side,id)
	k.box(Vector3(0.,2.537,.296),Vector3(1.296,3.806,.526),STEEL,F.GRILLE)
	k.box(Vector3(0.,1.706,.643),Vector3(1.212,1.442,.237),INK,F.ENAMEL)
	k.face(Vector3(.0,1.772,.768),X*.996,Y*.721,RECESS,F.GLASS)
	k.face(Vector3(-.038,1.919,.776),X*.748,Y*.046,SCREEN,F.LIT)
	k.text("0.72 MPa",Vector3(-.002,1.672,.776),.146,ICE,.875,0.,true)
	k.text(number,Vector3(.0,3.247,.573),.606,LIGHT,1.085)
	k.layer=k.fine
	for n in 4:
		k.box(Vector3(-.37+n*.183,1.251,.768),Vector3(.118,.088,.052),TIN)
		k.face(Vector3(-.37+n*.183,1.251,.797),X*.093,Y*.069,AMBER_GATE if n==id%4 else RECESS,F.LIT if n==id%4 else F.STEEL)
	k.face(Vector3(.319,1.261,.77),X*.268,Y*.101,IRON,F.GRILLE)
	k.layer=k.structure
	_lamp(Vector3(0.,4.09,.791),1.113,ICE if side>0 or after else "ffcc88")

func _gauges(side:float,id:int)->void:
	# One pair of local analogue gauges per active bank. The left pair is
	# close to the condensation plume and the emergency stop.
	k.layer=k.background
	for sx in [-1.,1.]:
		var dx:float=sx*1.465
		k.push(Vector3(dx,2.427,1.391))
		k.tube(-Z*.21,Z*.096,.206,STEEL,16)
		k.ring(Z*.101,.0,.168,LIGHT,16)
		k.ring(Z*.105,.174,.203,TIN,16,F.INOX)
		k.text("0",Vector3(-.089,-.055,.113),.036,RECESS,.028)
		k.text("1",Vector3(.089,-.055,.113),.036,RECESS,.028)
		k.text("0.72 MPa",Vector3(.0,-.096,.113),.019,RECESS,.126)
		for n in 11:
			var dir:=X.rotated(Z,-.648+n*.443)
			k.face(dir*.134+Z*.111,dir*(.026 if n%2 else .041),dir.rotated(Z,PI*.5)*.012,RUST if n<2 else BLACK)
		var needle:=X.rotated(Z,-.648+4.43*(1.-.72)+.028*sx+.016*(id-2))
		k.face(needle*.039+Z*.118,needle*.174,needle.rotated(Z,PI*.5)*.014,OXIDE_SLIP)
		k.face(Z*.12,X*.03,Y*.03,BLACK)
		k.pop()
	if side<0.:
		k.layer=k.fine
		# Copper drain and lockout tag next to the plume at (-11.34,-4.43).
		k.tube(Vector3(-1.543,.368,1.489),Vector3(-1.543,.368,1.797),.121,STEEL,12)
		k.bend(Vector3(-1.543,.527,1.793),-Y,Z,.159,.084,"976e4d",5,9,F.INOX)
		k.tube(Vector3(-1.543,.527,1.952),Vector3(-1.543,.711,1.952),.084,"976e4d",9,F.INOX)
		k.cylinder(Vector3(-1.543,.71,1.952),.092,.045,IRON,10)
		k.face(Vector3(-1.543,.736,1.952),X*.097,-Z*.097,INK)
		k.box(Vector3(-1.255,1.64,1.622),Vector3(.063,.083,.052),TIN)
		k.orient(Vector3(-1.254,1.499,1.626),Basis(Z,-.17))
		k.face(Vector3.ZERO,X*.129,Y*.214,RUST,F.ENAMEL)
		k.face(Vector3(.0,.037,.006),X*.102,Y*.034,LIGHT)
		k.pop()
	k.layer=k.structure

func _switchroom(sign_x:float,back:bool)->void:
	k.push(Vector3(sign_x*7.676,0,.24))
	k.box(Vector3(0,.181,.656),Vector3(4.551,.359,1.455),INK,F.CAST)
	k.box(Vector3(0,2.118,.471),Vector3(4.25,3.54,1.024),STEEL,F.RIB)
	k.box(Vector3(0,4.048,.513),Vector3(4.449,.319,1.201),IRON)
	for j in 3:
		k.push(Vector3((j-1)*1.37,0.,1.033))
		k.box(Vector3(0.,2.139,.0),Vector3(1.298,3.377,.127),paint,F.ENAMEL)
		k.face(Vector3(0.,.984,.068),X*1.144,Y*.832,INK,F.GRILLE)
		k.face(Vector3(0.,3.49,.068),X*1.144,Y*.392,STEEL,F.GRILLE)
		k.face(Vector3(.0,2.667,.068),X*1.03,Y*.639,INK)
		k.face(Vector3(.159,2.703,.075),X*.562,Y*.367,RECESS,F.GLASS)
		k.face(Vector3(.135,2.753,.081),X*.387,Y*.053,SCREEN,F.LIT)
		k.layer=k.fine
		for pos in [-1.,1.]:
			k.face(Vector3(-.298,2.693+pos*.109,.075),X*.101,Y*.087,AMBER_GATE if j%2 else GREEN,F.LIT)
		k.box(Vector3(.481,1.981,.089),Vector3(.105,.446,.106),TIN,F.INOX)
		k.layer=k.background
		k.face(Vector3(-.038,1.872,.07),X*.381,Y*.128,INK,F.ENAMEL)
		k.text("10 kV",Vector3(-.038,1.872,.077),.076,LIGHT,.292)
		k.layer=k.structure
		k.pop()
	_lamp(Vector3(0.,4.078,1.142),2.217,ICE if after or sign_x>0 else AMBER_GATE)
	_notice(Vector3(.0,4.76,.487),"10 kV" if sign_x>0 or back else "0.72 MPa",4.173,.774,INK)
	k.pop()

func _control(side:float)->void:
	k.box(Vector3(0,3.877,.631),Vector3(45.81,.436,1.288),INK)
	k.box(Vector3(0,7.627,.486),Vector3(45.81,.653,.975),STEEL)
	k.face(Vector3(0,7.58,.994),X*45.58,Y*.227,stripe)
	k.face(Vector3(0,3.98,1.282),X*45.58,Y*.063,IRON)
	k.face(Vector3(.0,4.319,.213),X*45.886,Y*.409,IRON,F.GRILLE)
	for i in 7:
		if Wings.in_bay(deck,side,i):continue
		k.push(Vector3((i-3)*PITCH,0.,.077))
		_observation(Vector3(0,5.783,.921),5.013,2.512,4,i+int(side)+3,i in [1,3,5])
		k.layer=k.fine
		for sx in [-1.,1.]:
			k.box(Vector3(2.254*sx,4.324,.466),Vector3(.19,.487,1.061),STEEL)
		if i%2==0:
			k.box(Vector3(.0,8.829,.19),Vector3(4.98,1.173,.26),IRON)
			for n in 3:
				k.face(Vector3((n-1)*1.568,8.829,.327),X*1.46,Y*.986,DARK_C,F.GRILLE)
		k.layer=k.structure
		if i==2 or i==5:
			_gate(Vector3(0,0,.08),2.392,2.87,"0"+str(i+1))
		elif side<0 and i==3:
			_logbook()
		elif (side>0 and i in [0,3,6]) or (side<0 and i==4):
			k.box(Vector3(0,1.971,.411),Vector3(4.892,2.859,.56),INK,F.ENAMEL,.04)
			_display(Vector3(0,1.971,.702),4.543,2.542,i)
			_lamp(Vector3(0.,3.467,.863),2.317,ICE if after or i%2 else "ffd19f")
			for sx in [-1.,1.]:
				k.box(Vector3(2.132*sx,.423,.412),Vector3(.21,.676,.241),STEEL)
		else:_servers(i+int(side)+3)
		k.pop()

func _servers(code:int)->void:
	k.box(Vector3(0,.211,.564),Vector3(5.019,.419,.988),INK)
	k.box(Vector3(0.,3.399,.559),Vector3(5.034,.278,1.004),STEEL)
	k.face(Vector3(.0,3.415,1.071),X*4.778,Y*.113,INK,F.GRILLE)
	for n in 4:
		var x:float=(n-1.5)*1.24
		k.push(Vector3(x,0.,.986))
		k.box(Vector3(.0,1.795,-.447),Vector3(1.186,2.856,.874),IRON,F.ENAMEL)
		k.face(Vector3(0.,1.747,.005),X*1.087,Y*2.599,RECESS,F.GRILLE)
		k.face(Vector3(.0,3.124,.008),X*1.049,Y*.109,INK)
		k.face(Vector3(-.308,3.124,.012),X*.289,Y*.029,SCREEN if n!=code%4 else AMBER_GATE,F.LIT)
		k.layer=k.fine
		for sx in [-1.,1.]:
			k.box(Vector3(sx*.527,1.769,.021),Vector3(.079,2.519,.088),STEEL)
		k.face(Vector3(-.033,.646,.021),X*.873,Y*.169,STEEL,F.RIB)
		for j in 7:
			var y:=.967+j*.298
			var on:=posmod(j+code+n*2,5)
			k.layer=k.background
			k.face(Vector3(0.,y,.024),X*.923,Y*.208,"344750",F.ENAMEL)
			var status:=(GREEN if on!=2 else AMBER_GATE) if on else STEEL
			for l in 3:
				k.layer=k.background if l==0 else k.fine
				k.face(Vector3(-.374+l*.058,y+.026,.03),X*.039,Y*.042,status,F.LIT if on else F.STEEL)
			k.face(Vector3(.039,y,.027),X*.428,Y*.127,INK,F.GRILLE)
			k.face(Vector3(.372,y,.029),X*.068,Y*.123,INK)
		k.layer=k.structure
		k.pop()

func _logbook()->void:
	# The half-finished handover on the consoles belongs to the same bay
	# as the lit key locker and its paper register.
	k.box(Vector3(0.,1.608,.439),Vector3(4.892,3.186,.823),IRON,F.ENAMEL)
	k.box(Vector3(0.,.46,.704),Vector3(4.91,.895,1.246),STEEL)
	k.box(Vector3(.0,.922,.829),Vector3(4.971,.114,1.232),TIN,F.INOX)
	k.face(Vector3(-.675,1.953,.858),X*3.082,Y*1.737,"243b44",F.RUBBER)
	k.face(Vector3(.0,2.991,.861),X*4.617,Y*.299,INK)
	k.box(Vector3(1.642,1.927,.917),Vector3(1.301,1.782,.303),INK,F.ENAMEL,.04)
	k.face(Vector3(1.642,1.947,1.076),X*1.118,Y*1.553,STEEL,F.GRILLE)
	k.text("24 V",Vector3(1.642,2.536,1.084),.124,ICE,.721)
	_lamp(Vector3(-.063,3.257,1.035),3.078,"c1e1e9" if after else "ffd098")
	k.layer=k.background
	for shelf in 4:
		var y:=2.308-shelf*.226
		k.face(Vector3(1.642,y,1.082),X*.919,Y*.149,BLACK)
		for n in 5:
			var live:bool=(shelf*3+n)%4!=1
			k.face(Vector3(1.312+n*.171,y,1.086),X*.051,Y*.044,SCREEN if live else AMBER_GATE,F.LIT)
	for n in 6:
		var x:float=-1.873+(n%3)*.592
		var y:float=2.336-(n/3)*.722
		var clipped:=n==0 or n==4
		k.orient(Vector3(x,y,.881 if clipped else .864),Basis(Z,.091*cos(n*7.36)))
		if clipped:
			var title:=k.swap("值班记录","当班人员") if n==0 else k.swap("门  禁","检疫登记")
			Service.clipboard(k,Vector3.ZERO,title)
		else:
			var paper:="b7c1ba" if n!=2 else "c9b88f"
			var title:=k.swap("运载许可","气密检验") if n==1 or n==5 else k.swap("安全检查","门禁扫描")
			k.face(Vector3.ZERO,X*.412,Y*.542,paper)
			k.text(title,Vector3(-.031,.169,.007),.044,INK,.281)
			k.face(Vector3(.0,.109,.004),X*.347,Y*.014,IRON)
			for j in 5:
				var bar_width:=.141+.16*absf(cos(j*3.86+n*1.39))
				k.face(Vector3(bar_width*.5-.155,.054-.041*j,.006),X*bar_width,Y*.012,IRON)
			k.face(Vector3(.076,-.188,.009),X*.124,Y*.046,OXIDE_SLIP)
		k.box(Vector3(.0,.242,.058 if clipped else .017),Vector3(.036,.043,.028),RUST)
		k.pop()
	for n in 8:
		var x:=.003+n*.097
		k.box(Vector3(x,1.261,1.121),Vector3(.081,.564,.364),RECESS if n%3 else stripe)
		k.face(Vector3(x,1.422,1.307),X*.043,Y*.207,BONE)
		k.face(Vector3(x,1.438,1.311),X*.031,Y*.121,IRON,F.GRILLE)
		k.face(Vector3(x,1.064,1.306),X*.076,Y*.024,TIN)
	for x in [-1.76,-.579,.603,1.78]:
		k.face(Vector3(x,.483,1.332),X*1.102,Y*.693,IRON,F.ENAMEL)
		k.box(Vector3(x,.652,1.348),Vector3(.451,.063,.072),BLACK)
	k.layer=k.structure

# Faceted operations wall. Align the sweep to coating.gdshader's UV centre.
# The floor plan on its left reproduces the actual surveyed workstations.
const PHOSPHOR:="b4d593"
const TRACE:="87a76d"
const GRID:="566c50"

func _display(p:Vector3,w:float,h:float,id:int)->void:
	var large:=w>7.
	k.push(p)
	k.face(Vector3.ZERO,X*w,Y*h,"102c38",F.SCAN)
	var title:=k.swap("19:42","04:06") if large else ("PWR" if id%2 else "24 V")
	var unit:="0"+str(id+1)
	# Dividers, label ribbon, unit number and a live status column.
	k.face(Vector3(-w*.294,h*.294,.009),X*w*.323,Y*(h*.009),TRACE,F.LIT)
	k.text(title,Vector3(-w*.329,h*.382,.013),h*.078,PHOSPHOR,w*.26,0.,true)
	k.text(unit,Vector3(w*.403,h*.303,.013),h*.149,PHOSPHOR,w*.133,0.,true)
	k.face(Vector3(-w*.451,h*.383,.014),X*(w*.01),Y*(h*.087),AMBER_GATE,F.LIT)
	k.face(Vector3(-w*.097,-h*.023,.007),X*(w*.0027),Y*(h*.783),GRID,F.LIT)
	k.face(Vector3(w*.404,h*.173,.012),X*(w*.101),Y*(h*.009),TRACE,F.LIT)
	for j in 4:
		k.face(Vector3(w*.406,h*(.105-.066*j),.012),X*(w*(.074-.012*j)),Y*(h*.017),TRACE if j!=id%4 else AMBER_GATE,F.LIT)
	if large:
		_console_plan(Vector3(-w*.36,-h*.082,.012),h*.605)
		k.text(k.swap("K-07","063"),Vector3(-w*.188,h*.147,.017),h*.058,TRACE,w*.138,0.,true)
		_strip_chart(Vector3(-w*.185,-h*.112,.016),w*.141,h*.324,id)
	else:
		k.text("0.72 MPa" if id%2 else "24 V",Vector3(-w*.294,h*.151,.016),h*.072,PHOSPHOR,w*.276,0.,true)
		_strip_chart(Vector3(-w*.295,-h*.174,.016),w*.287,h*.393,id)
	var radius:float=h*.352 if large else h*.304
	var center:=Vector3(w*.107,.0,.012)
	for f in [.542,.998]:
		k.ring(center,radius*f-h*.004,radius*f+h*.004,TRACE,32,F.LIT)
	k.layer=k.fine
	for f in [.231,.786]:
		k.ring(center,radius*f-h*.002,radius*f+h*.002,GRID,32,F.LIT)
	for j in 32:
		var axis:=X.rotated(Z,TAU*j/32.)
		var normal:=axis.rotated(Z,PI*.5)
		k.face(center+axis*radius*.919+Z*.004,axis*radius*(.092 if j%4==0 else .042),normal*radius*.014,TRACE,F.LIT)
		if j%8==0:
			k.face(center+axis*radius*.54+Z*.008,axis*radius*.994,normal*radius*.012,GRID,F.LIT)
	for n in 5:
		var axis:=Y.rotated(Z,n*1.994+id*.628)
		var target:=center+axis*(radius*(.191+.141*n))+Z*.017
		k.face(target,X*radius*.053,Y*radius*.053,AMBER_GATE if n%3==0 else PHOSPHOR,F.LIT)
	k.face(Vector3(.426*w,-.29*h,.013),X*(w*.075),Y*(h*.151),GRID,F.GRILLE)
	for side in [-1.,1.]:
		k.box(Vector3(w*.504*side,0.,.009),Vector3(.077,h+.171,.124),IRON)
		k.box(Vector3(0.,h*.505*side,.007),Vector3(w,.056,.088),IRON)
	k.layer=k.structure
	k.pop()

func _console_plan(pos:Vector3,scale:float)->void:
	k.push(pos)
	var unit:=scale/32.
	k.face(Vector3.ZERO,X*unit*20.,Y*scale,"173440",F.LIT)
	for sx in [-1.,1.]:
		k.face(Vector3(sx*unit*10.,0.,.004),X*.021,Y*scale,TRACE,F.LIT)
		k.face(Vector3(0.,sx*scale*.5,.004),X*unit*20.,Y*.029,TRACE,F.LIT)
	for row in stations:
		var rect:Rect2=row.rect
		var center:=rect.get_center()
		var pos3:=Vector3(center.x,-center.y-10.,0)*unit+Z*.011
		k.face(pos3,X*unit*rect.size.x,Y*unit*rect.size.y,TRACE if row.type=="console" else HAZE,F.LIT)
	for j in 5:
		k.face(Vector3(.0,(-11.+5.5*j)*unit,.015),X*.029,Y*2.81*unit,GRID,F.LIT)
	k.ring(Vector3(0.,0.,.019),unit*1.981,unit*2.289,AMBER_GATE,18,F.LIT)
	k.pop()

func _strip_chart(pos:Vector3,w:float,h:float,id:int)->void:
	k.push(pos)
	for j in 4:
		k.face(Vector3(0.,(j-1.5)*.282*h,0.),X*w,Y*h*.014,GRID,F.LIT)
	var last:=Vector3(-w*.5,.0,.006)
	for j in range(1,15):
		var pt:=Vector3(w*(j/14.-.5),.15*h*sin(j*1.527+id)+.081*h*cos(j*1.739),.006)
		k.face((last+pt)*.5,pt-last,Y*h*.035,PHOSPHOR if j<12 else AMBER_GATE,F.LIT)
		last=pt
	k.pop()

func _end(back:bool)->void:
	k.push(Vector3(0.,0.,REAR if back else FRONT),PI if back else 0.)
	if back and k.arrival in [0,2,4]:
		for side:float in [-1.,1.]:
			k.box(Vector3(side*(inner+1.401)*.5,roof*.5,-.39),Vector3(inner-1.401,roof,.849),paint,F.CAST)
			k.box(Vector3(side*1.384,1.513,-.21),Vector3(.17,3.092,.81),STEEL)
			k.face(Vector3(side*1.394,1.45,.205),X*.075,Y*2.7,accent,F.LIT)
		k.box(Vector3(.0,(roof+3.11)*.5,-.39),Vector3(3.,roof-3.11,.849),paint,F.CAST)
		k.pop()
		return
	k.box(Vector3(0,roof*.5,-.39),Vector3(inner*2.+.4,roof,.849),paint,F.TILE if deck==5 else F.CAST)
	k.box(Vector3(0,.22,.219),Vector3(inner*2.,.438,.398),INK)
	k.face(Vector3(0.,1.412,.071),X*inner*1.99,Y*.67,stripe)
	_gate(Vector3(0,0,.199),5.463,4.141,"")
	for s in [-1.,1.]:
		var dx:float=s*4.703
		_gate_posts(s)
		if deck==3:_switchroom(s,back)
		elif deck==1:
			k.push(Vector3(s*7.86,0.,.318))
			_dock(4.17,4.31,"")
			k.pop()
		else:
			_observation(Vector3(s*7.681,2.06,1.011),4.566,2.572,3,int(s+2.)+int(back)*3,true)
		if deck==1 and s>0:_pots(1.117,dx)
		Service.surveillance(k,Vector3(dx,4.414,.831),-s*.524)
		if s<0:Service.extinguish(k,Vector3(-3.717,.0,1.052))
	if deck==3:
		_turbine(Vector3(0.,8.916,.772),3.071)
		for s in [-1.,1.]:_turbine(Vector3(7.268*s,8.324,.749),2.041)
	elif deck==5:
		k.box(Vector3(0.,7.618,.581),Vector3(13.,4.595,.986),INK)
		_display(Vector3(0,7.679,1.112),12.361,4.168,4 if back else 1)
		for side in [-1.,1.]:
			_observation(Vector3(side*8.718,6.87,1.007),2.67,2.274,2,int(side+2.)+int(back))
			k.text("0"+str(6 if side>0. else 5),Vector3(side*8.692,9.038,1.131),.676,LIGHT,2.168)
	else:
		_bridge(back)
	k.pop()

# Terminal fans have a recessed blade plane, an annular return, a stationary
# guard and a fixed motor cap. Only the blades use the rotating UV pivot.
func _turbine(p:Vector3,r:float)->void:
	k.push(p)
	var finish:=k.swap("5f767a","769896")
	k.box(Vector3(0.,0.,-.361),Vector3(r*2.264,r*2.244,.674),STEEL,F.ENAMEL)
	k.layer=k.background
	# The recessed plate needs one triangle per sector, not a
	# zero-radius annulus behind a spinning fan.
	var arc:=28 if r<2.5 else 36
	for i in arc:
		k.tri(Vector3.ZERO,X.rotated(Z,TAU*i/arc)*r,X.rotated(Z,TAU*(i+1)/arc)*r,RECESS,F.RUBBER)
	k.tube(Z*.019,Z*.327,r,INK,arc,F.STEEL,false)
	k.ring(Z*.335,r*.85,r*1.011,finish,arc)
	k.ring(Z*.342,r*.904,r*.929,accent,arc)
	for i in 9:
		var a:=TAU*i/9.
		var axis:=X.rotated(Z,a)
		var tangent:=axis.rotated(Z,PI*.5)
		var sweep:=(axis*.638-tangent*.138)*r
		var blade:=(tangent*.213+axis*.116)*r
		k.vane(Vector3.ZERO,axis*r*.493+Z*.054,sweep,blade,"576b70")
		k.vane(Vector3.ZERO,axis*r*.493+Z*.061+blade*.407,sweep*.971,blade*.171,"7f9294")
	k.tube(Z*.049,Z*.391,r*.192,IRON,14,F.INOX,true,r*.146)
	k.ring(Z*.396,.0,r*.107,INK,16)
	k.layer=k.fine
	for j in [1.,2.]:
		var size:float=(.126+j*.249)*r
		k.ring(Z*.361,size-.012,size+.012,INK,32)
	for i in 6:
		var radial:=X.rotated(Z,i*PI/6.)
		var across:=radial.rotated(Z,PI*.5)
		k.face(Z*.357,radial*r*1.748,across*.047,INK)
		for sign_n in [-1.,1.]:
			var center:Vector3=Z*.35+radial*r*.959*sign_n
			k.face(center,radial*.083,across*.081,LIGHT,F.INOX)
	for sx in [-1.,1.]:
		k.box(Vector3(sx*r*1.081,0,.034),Vector3(.092,r*2.113,.122),TIN)
		k.box(Vector3(0.,sx*r*1.092,.021),Vector3(r*2.131,.098,.141),INK)
		k.face(Vector3(sx*r*.926,-.918*r,.052),X*(.238*r),Y*.149,IRON,F.GRILLE)
	k.layer=k.structure
	k.pop()
