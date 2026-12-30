## The three open-air approaches. Keep the connections in the background
## batch, clear of the collision mesh, camera sweeps and reinforcement gates.
extends "res://world/dressing.gd"

const RAIL:="a57d43"
const RUBBER:="13191a"
const STEEL_BLUE:="495656"
const SIDES:=[-1.,1.]

func build(kit:K,plan:Dictionary)->void:
	k=kit
	k.layer=k.background
	match plan.deck:
		0:_inspection_link()
		2:_pump_house()
		4:_landing()
	k.layer=k.structure

# The two warehouse wings end at different stations. The covered aerial
# inspection lane crosses on the bias and rests on the scanner canopy.
func _inspection_link()->void:
	k.push(Vector3(.41,5.657,-14.731),.146)
	k.box(Vector3(.0,.0,.0),Vector3(29.266,.331,2.076),STEEL,F.ENAMEL)
	k.box(Y*2.463,Vector3(29.291,.202,2.326),INK,F.RIB)
	for s:float in SIDES:
		k.push(Z*s*.983,PI if s<.0 else .0)
		k.face(Vector3(.0,.02,.061),X*29.05,Y*.124,"a18f72",F.ENAMEL)
		k.box(Y*.397,Vector3(28.881,.471,.154),"6a4139",F.ENAMEL)
		k.face(Y*.552+Z*.084,X*28.739,Y*.039,TIN,F.INOX)
		k.box(Y*2.284,Vector3(29.,.327,.128),STEEL,F.RIB)
		k.face(Y*2.217+Z*.076,X*28.638,Y*.053,"949686",F.LIT)
		for j in 10:
			var x:=(j-4.5)*2.891
			var live:=posmod(j+int(s),4) in [0,1]
			k.box(Vector3(x-1.442,1.331,.0),Vector3(.154,2.414,.15),STEEL)
			# Dark overlights, with unglazed openings in the middle run.
			k.face(Vector3(x,1.941,.005),X*2.785,Y*.407,"293337",F.GLASS)
			k.face(Vector3(x,1.747,.021),X*2.736,Y*.065,TIN)
			if j<3 or j>6:
				k.face(Vector3(x,1.177,-.691),X*2.894,Y*1.412,"928268" if live else "344141",F.LIT if live else F.GLASS)
				k.face(Vector3(x,1.63,-.633),X*2.411,Y*.071,"d8c9ab" if live else "8d9184",F.LIT)
			var dir:=1. if j%2 else -1.
			k.beam(Vector3(x-dir*1.412,.153,.019),Vector3(x+dir*1.412,2.309,.019),.112,.133,STEEL_BLUE,F.INOX)
			k.layer=k.fine
			k.face(Vector3(x,.947,.045),X*2.838,Y*.083,INK)
			k.face(Vector3(x+.017,1.237,.062),X*2.849,Y*.057,STEEL)
			if j%3==0:
				k.face(Vector3(x,1.297,-.134),X*2.807,Y*.928,STEEL_BLUE,F.ROLLER)
			k.layer=k.background
		k.pop()
	for j in 5:
		var x:=(j-2.)*5.782
		k.box(Vector3(x,-.233,.0),Vector3(.286,.178,2.238),STEEL)
		k.face(Vector3(x+.513,-.173,.0),X*.143,Z*1.677,"c4c1ac",F.LIT)
		if j%2==1:
			k.box(Vector3(x,.0,-.121),Vector3(.229,1.821,.184),INK)
			k.box(Vector3(x,-.806,-.091),Vector3(.518,.179,.635),STEEL)
	k.pop()

# The utility shed steps up behind the dock office. Two return flues on
# the eastern bank stay visible above the bridge from either landing.
func _pump_house()->void:
	k.push(Vector3(7.07,0.,-40.31))
	k.box(Vector3(.0,3.125,.0),Vector3(14.752,10.637,6.322),STEEL_BLUE,F.CAST)
	k.box(Vector3(.0,8.337,.0),Vector3(15.414,.363,6.933),STEEL,F.ENAMEL)
	k.box(Vector3(.0,9.775,.0),Vector3(13.746,2.637,6.119),INK,F.GRILLE)
	k.box(Vector3(.0,11.171,.0),Vector3(14.384,.237,6.502),TIN,F.INOX)
	for j in 8:
		var x:=(j-3.5)*1.689
		k.face(Vector3(x,9.746,3.073),X*1.491,Y*1.789,"364643",F.GLASS)
		k.face(Vector3(x,10.374,3.101),X*1.444,Y*.097,"cab998" if j%3!=1 else "74786c",F.LIT)
		k.layer=k.fine
		k.box(Vector3(x,8.921,3.563),Vector3(.065,1.036,.078),TIN)
		k.layer=k.background
	k.box(Vector3(.0,9.469,3.557),Vector3(14.15,.088,.091),TIN)
	k.pop()
	for i in 2:
		k.push(Vector3(26.578+i*5.514,0.,-51.003+i*2.081))
		var top:=22.637-i*3.171
		k.tube(-Y*3.115,Y*(top-6.21),1.819,"867d71",10,F.CAST,false,1.069)
		for j in 3:
			var y:=top-6.212+j*2.068
			k.tube(Y*y,Y*(y+2.073),1.067,"994139" if j%2==0 else "bcaea2",10,F.ENAMEL,false)
		k.tube(Y*(top-.124),Y*(top+.064),1.147,INK,10,F.INOX)
		k.box(Vector3(.0,top+.242,.995),Vector3(.229,.356,.225),STOP,F.LIT)
		k.pop()
	# Two sweeping intake elbows sit directly on the crane house roof and
	# continue to the red and grey pressure heads in the next room.
	for i in 2:
		var tone:="88443b" if i==0 else "6a8583"
		var base:=Vector3(2.187+i*2.767,7.128,-30.11)
		k.push(base)
		k.box(Y*.237,Vector3(1.612,.482,1.673),INK,F.ENAMEL)
		k.tube(Y*.399,Y*2.347,.591,tone,14,F.INOX,false)
		k.bend(Vector3(.0,2.347,-1.284),Z,Y,1.284,.591,tone,6,12,F.INOX)
		k.tube(Vector3(.0,3.631,-1.284),Vector3(.0,3.631,-7.75),.591,tone,12,F.INOX,false)
		k.tube(Y*.614,Y*.904,.728,STEEL,12,F.INOX,false)
		k.tube(Y*1.971,Y*2.091,.647,TIN,12,F.INOX,false)
		k.layer=k.fine
		for j in 2:
			var p:=Vector3(.0,3.631,-3.55-j*2.141)
			k.tube(p-Z*.111,p+Z*.111,.692,INK,12,F.ENAMEL,false)
		k.layer=k.background
		k.pop()
	# Only the last metre of the transverse footbridge is visible inside
	# the fender. The rest is seen beyond the preceding customs gate.
	k.push(Vector3(2.959,.0,17.583),PI)
	k.box(Vector3(.0,.038,.568),Vector3(3.681,.082,1.145),STEEL_BLUE,F.GRILLE)
	for s:float in SIDES:
		k.face(Vector3(s*1.521,.083,.587),X*.069,-Z*1.106,LIGHT,F.PAINT)
		for z:float in [.167,1.051]:
			k.box(Vector3(s*1.817,.604,z),Vector3(.071,1.118,.103),LIGHT,F.INOX)
		k.box(Vector3(s*1.817,.177,.575),Vector3(.091,.198,1.146),STEEL_BLUE)
		k.box(Vector3(s*1.817,1.158,.575),Vector3(.104,.077,1.146),RAIL,F.ENAMEL)
		k.layer=k.fine
		for y:float in [.494,.823]:
			k.tube(Vector3(s*1.817,y,.103),Vector3(s*1.817,y,1.118),.018,TIN,6,F.INOX,false)
		k.layer=k.background
	k.pop()

# The suspended shuttle now stops opposite the control room. Its doors
# meet the raised landing at 2.44 m. The platform joins the office block
# beyond the carriage and does not cross the playable colonnade.
func _landing()->void:
	k.push(Vector3(17.293,2.439,-19.189),-.5*PI)
	k.box(Vector3(-.34,-.279,.0),Vector3(21.728,.538,4.164),STEEL_BLUE,F.CAST)
	k.box(Vector3(-.34,-.517,.0),Vector3(21.824,.176,4.282),INK)
	k.face(Vector3(-.34,-.143,2.096),X*21.43,Y*.164,"8e4c46",F.ENAMEL)
	k.face(Vector3(-.34,-.361,2.094),X*21.558,Y*.047,"c0c3ac",F.LIT)
	k.face(Vector3(-.34,.003,-1.69),X*21.488,-Z*.233,GOLD,F.CAUTION)
	_handrail(Vector3(-11.132,.0,2.016),21.549,1.071,STEEL_BLUE)
	for i in 6:
		var x:=-10.653+4.142*i
		k.box(Vector3(x,1.778,1.282),Vector3(.156,3.614,.257),TIN,F.INOX)
		k.beam(Vector3(x,2.472,1.314),Vector3(x,3.353,-.779),.114,.166,STEEL)
		k.box(Vector3(x,3.439,.0),Vector3(.123,.142,4.282),INK)
		if i%2==0:
			k.box(Vector3(x,-9.64,.0),Vector3(.916,18.31,1.311),STEEL,F.CAST)
			k.beam(Vector3(x,-2.762,.0),Vector3(x,-.549,1.921),.419,.327,STEEL_BLUE)
			k.beam(Vector3(x,-2.762,.0),Vector3(x,-.549,-1.921),.419,.327,STEEL_BLUE)
		if i==5:break
		k.box(Vector3(x+2.071,3.578,.0),Vector3(4.133,.134,4.319),STEEL,F.RIB)
		k.face(Vector3(x+2.071,3.507,.0),X*3.971,Z*1.73,"777e75",F.LIT)
		k.box(Vector3(x+2.071,3.302,1.978),Vector3(4.146,.537,.227),STEEL_BLUE,F.ENAMEL)
		k.face(Vector3(x+2.071,3.183,2.097),X*3.712,Y*.061,"e0dbb7",F.LIT)
		# Route panels are above the bogie doors, preserving lateral
		# sightlines across the deck to the windows and the bridge.
		if i in [1,3]:
			k.box(Vector3(x+2.071,2.687,1.413),Vector3(2.345,.782,.193),INK)
			k.text("R2",Vector3(x+2.071,2.681,1.519),.444,BONE,1.18,.0,true)
			k.face(Vector3(x+1.238,2.68,1.526),X*.097,Y*.514,"b25848",F.LIT)
		if i in [0,2,4]:
			k.box(Vector3(x+2.071,.54,.691),Vector3(2.712,.126,.688),"876948",F.ENAMEL)
			k.box(Vector3(x+2.071,.986,.437),Vector3(2.706,.551,.111),"806549",F.ENAMEL)
			for s:float in SIDES:
				k.box(Vector3(x+2.071+s*.986,.49,.518),Vector3(.096,.988,.108),INK)
			k.layer=k.fine
			for j in 5:
				k.box(Vector3(x+.998+j*.533,.606,.691),Vector3(.042,.038,.689),STEEL)
			k.layer=k.background
		k.layer=k.fine
		for edge:float in SIDES:
			k.box(Vector3(x+.092*edge,1.638,1.321),Vector3(.076,3.263,.11),STEEL)
			k.box(Vector3(x+.162*edge,.213,1.336),Vector3(.236,.461,.481),STEEL)
		for j in 3:
			k.box(Vector3(x+1.042*j,3.665,.0),Vector3(.091,.078,4.293),TIN)
		k.layer=k.background
	k.pop()
	# Continuous trussed connection to the first tower, beyond the train.
	k.push(Vector3(21.486,2.441,-29.312))
	k.box(Vector3(.0,-.217,.0),Vector3(12.354,.431,2.109),STEEL_BLUE,F.CAST)
	for s:float in SIDES:
		_handrail(Vector3(-6.122,.0,s*.994),12.271,1.066,TIN)
		for j in 4:
			var x:=-6.066+j*3.034
			var y:=1. if j%2==0 else -1.
			k.beam(Vector3(x,-1.116-y*.753,s*.979),Vector3(x+3.034,-1.116+y*.753,s*.979),.193,.203,STEEL)
	k.box(Vector3(.0,-1.872,.0),Vector3(12.354,.212,2.153),STEEL)
	k.pop()
	_recorder_case()

# The recorder itself belongs to People. Soft packing, a spare tape and
# the dull brass lid surround leave its transport keys and reels clear.
func _recorder_case()->void:
	k.push(Vector3(4.13,1.105,-.7),-.637)
	k.face(Y*.003,X*.822,-Z*.469,"aa936c",F.FAIR)
	k.face(Y*.005,X*.736,-Z*.384,RUBBER,F.RUBBER)
	for s:float in SIDES:
		k.face(X*s*.39+Y*.008,X*.026,-Z*.394,"d8cbaa",F.LIT)
	k.pop()
	k.push(Vector3(4.364,1.108,-1.091),.312)
	k.box(Y*.016,Vector3(.277,.031,.174),INK,F.RUBBER)
	k.face(Y*.036,X*.252,-Z*.147,"b6b397",F.FAIR)
	k.face(Y*.039,X*.196,-Z*.063,STEEL,F.GLASS)
	k.layer=k.fine
	for s:float in SIDES:
		k.cylinder(Vector3(.066*s,.041,.0),.023,.012,BONE,8,F.FAIR)
		k.cylinder(Vector3(.066*s,.047,.0),.009,.007,INK,6,F.RUBBER)
	k.pop()
	k.layer=k.background
	# A marker on the existing flight case points to its receiver.
	k.push(Vector3(4.25,.886,-.229))
	k.face(Vector3.ZERO,X*.657,Y*.093,"c2ae83",F.ENAMEL)
	for i in 9:
		var a:=.069-.029*absf(sin(i*2.124))
		k.face(Vector3((i-4.)*.033,.0,.003),X*.018,Y*a,INK,F.RUBBER)
	k.pop()
