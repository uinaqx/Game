## Seen from the hall, +Z faces the player and the lift is behind the
## closed observation doors. Distances measured from the inner fanlight.
extends "res://world/shaft_atrium_wells.gd"

const LOCK_Z:=9.97
const LEAF_X:=1.079
const PANE_Y:=2.34
const PANE_W:=1.868
const PANE_X:=1.02
const PANE_H:=2.63
const VESTIBULE:=5.28
const CRADLE:=VESTIBULE+10.23
const BRIDGE_START:=VESTIBULE+1.036
const BRIDGE_END:=CRADLE-1.487
const OCHRE:="c5a465"
const LIME:="a4e49f"
const WASH:="d2dacf"
const TEAL:="577466"

func _boarding()->void:
	_far()
	# The sliding leaves have closed behind the player. Keep the panes
	# and the panel joint on the fixed shot plane, beyond the floor curb.
	k.face(Y*2.41-Z*.011,X*.077,Y*4.82,BLACK,F.RUBBER)
	for sign_x:float in [-1.,1.]:
		var x:=sign_x*LEAF_X
		var bottom:=PANE_Y-.5*PANE_H
		var top:=PANE_Y+.5*PANE_H
		k.push(X*x)
		_ledge(Y*bottom*.5,Vector3(2.094,bottom,.127),TEAL,1.,F.ENAMEL)
		_ledge(Y*((top+4.89)*.5),Vector3(2.094,4.89-top,.127),TEAL,-1.,F.ENAMEL)
		for sx:float in [-1.,1.]:
			var border:=.172 if sign_x==sx else .054
			_channel(Vector3(sx*(1.047-border*.5),PANE_Y,.0),Vector3(border,PANE_H,.127),TEAL,F.ENAMEL)
		k.push(X*((PANE_X-LEAF_X)*sign_x))
		for sx:float in [-1.,1.]:
			_channel(Vector3(sx*.933,PANE_Y,.03),Vector3(.045,PANE_H,.104),INK,F.RUBBER)
		for sy:float in [-1.,1.]:
			k.box(Vector3(.0,PANE_Y+sy*1.292,.031),Vector3(PANE_W,.072,.105),IRON)
		k.face(Vector3(.0,1.352,.015),X*PANE_W,Y*.028,ECRU,F.FAIR)
		k.face(Vector3(.0,1.402,.015),X*PANE_W,Y*.011,MINT,F.FAIR)
		k.box(Vector3(.0,1.202,.035),Vector3(1.894,.128,.137),TEAL,F.ENAMEL)
		k.pop()
		k.face(Vector3(.0,.734,.068),X*1.862,Y*.272,STEEL,F.GRILLE)
		k.face(Vector3(.0,4.231,.07),X*1.732,Y*.827,SAGE,F.RIB)
		k.box(Vector3(.0,.489,.075),Vector3(2.077,.108,.111),SLATE,F.INOX)
		k.face(Vector3(.0,4.585,.076),X*1.07,Y*.069,WASH,F.LIT)
		_fine()
		for sy:float in [.938,3.739]:
			for n in 5:
				var pt:=Vector3((n-2)*.416,sy,.069)
				k.face(pt,X*.042,Y*.042,CHROME)
				k.face(pt+Z*.003,X*.01,Y*.022,BLACK)
		_far()
		k.pop()
		var p:=Vector3(sign_x*2.335,2.432,.137)
		k.box(p,Vector3(.41,4.864,.316),IRON,F.ENAMEL)
		k.face(p+Z*.16,X*.171,Y*4.257,INK,F.RUBBER)
		k.face(p+Z*.163,X*.082,Y*4.11,LIME,F.LIT)
		k.halo(p+Z*.194,LIME,.59)
		k.box(p+X*(.34*sign_x),Vector3(.293,4.86,.251),STEEL,F.CAST)
		k.box(p+Y*1.74+Z*.077,Vector3(.425,.308,.19),SLATE)
		k.face(p+Y*1.742+Z*.176,X*.27,Y*.117,STOP,F.LIT)
		_fine()
		var lock:=p+Vector3(sign_x*.376,-1.018,.212)
		k.box(lock,Vector3(.327,.658,.195),INK,F.ENAMEL)
		k.face(lock+Y*.08+Z*.1,X*.232,Y*.301,TEAL,F.GLASS)
		k.face(lock-Y*.182+Z*.1,X*.169,Y*.061,STOP,F.LIT)
		_far()
	k.box(Vector3(.0,.274,.313),Vector3(5.76,.543,.396),IRON)
	k.face(Vector3(.0,.459,.514),X*5.68,Y*.151,OCHRE,F.CAUTION)
	k.box(Vector3(.0,4.747,.211),Vector3(5.17,.166,.312),IRON)
	# The faded alignment paint carries from the gangway to the scale.
	for s:float in [-1.,1.]:
		_stripe(Vector3(s*1.601,.0,4.039),.091,6.396,OCHRE)
		_stripe(Vector3(s*1.348,.0,1.419),.39,.116,OCHRE)
		_stripe(Vector3(s*1.348,.0,6.635),.39,.116,OCHRE)
	_vestibule()
	_gangway()
	_parked_lift()
	_far()

func _vestibule()->void:
	_far()
	k.face(Vector3(.0,.012,-2.661),X*7.37,-Z*5.43,STEEL,F.TILE)
	k.face(Vector3(.0,5.665,-2.661),X*7.37,Z*5.43,IRON,F.RIB)
	for s:float in [-1.,1.]:
		k.face(Vector3(s*3.519,2.8,-2.661),Z*(s*5.43),Y*5.716,TEAL,F.CAST)
		k.face(Vector3(s*2.29,.022,-2.625),X*.148,-Z*5.26,OCHRE,F.PAINT)
	for j in 4:
		var p:=-Z*(VESTIBULE-.44-j*1.488)
		_ledge(p+Y*5.49,Vector3(7.1,.383,.449),INK,-1.)
		k.face(p+Y*5.29,X*3.07,Z*.277,WASH,F.LIT)
		k.face(p+Y*.028,X*5.632,-Z*.226,SLATE,F.INOX)
		for s:float in [-1.,1.]:
			var b:=p+X*(3.337*s)
			_channel(b+Y*2.798,Vector3(.345,5.596,.338),IRON)
			k.face(b+Y*3.1-X*(s*.176),Z*(s*.289),Y*2.392,WASH,F.LIT)
			k.face(b+Y*3.1+Z*.171,X*.236,Y*2.392,"78857e",F.ENAMEL)
			k.face(p+X*(s*1.209)+Y*.033,X*.347,-Z*.139,LIME,F.LIT)
	# Raised shutter, looking back out over the deployed ramp.
	var mouth:=-Z*VESTIBULE
	k.face(mouth+Y*9.45,X*32.,Y*7.596,STEEL,F.ROLLER)
	_ledge(mouth+Y*5.759,Vector3(7.37,.427,.316),INK,-1.)
	k.face(mouth+Y*5.77+Z*.16,X*7.37,Y*.278,OCHRE,F.CAUTION)
	for side:float in [-1.,1.]:
		k.face(mouth+Y*2.821+X*(9.838*side),X*12.327,Y*5.673,SLATE,F.CAST)
		_channel(mouth+Vector3(3.613*side,2.9,.162),Vector3(.269,5.798,.371),INK)
		k.face(mouth+Vector3(3.602*side,2.9,.352),X*.09,Y*4.311,TEAL,F.LIT)
		k.tube(mouth+Vector3(3.937*side,.0,.35),mouth+Vector3(3.937*side,5.653,.35),.164,RUST,8,F.ENAMEL,false)

func _gangway()->void:
	var length:=BRIDGE_END-BRIDGE_START
	var mid:=-Z*(BRIDGE_END+BRIDGE_START)*.5
	k.face(-Z*(BRIDGE_START-.514),X*7.37,-Z*1.28,STEEL,F.TILE)
	k.face(-Z*BRIDGE_START+Y*.012,X*7.37,-Z*.184,OCHRE,F.CAUTION)
	k.face(mid+Y*.021,X*2.348,-Z*length,IRON,F.TILE)
	k.face(mid+Y*.029,X*.061,-Z*length,OCHRE,F.PAINT)
	for j in 21:
		var p:=-Z*(BRIDGE_START+(j+.5)*length/21.)
		k.face(p+Y*.023,X*2.167,-Z*.306,SLATE if j%3==1 else STEEL,F.GRILLE)
		if j%3==0:k.face(p+Y*.025,X*.556,-Z*.078,OCHRE,F.PAINT)
	for s:float in [-1.,1.]:
		var p:=mid+X*(s*1.13)
		k.box(p,Vector3(.124,.123,length),OCHRE)
		k.box(p+Y*.453,Vector3(.084,.078,length),IRON)
		k.box(p+Y*.938,Vector3(.093,.079,length),ECRU)
		for j in 5:
			var a:=p+Z*((.461-j*.223)*length)
			k.box(a+Y*.439,Vector3(.098,1.032,.099),STEEL)
			k.box(a+Y*.749,Vector3(.129,.147,.184),LIME,F.LIT)

func _parked_lift()->void:
	# An empty cage on station 03. Seen through the lowered rear guard,
	# the control box is on the viewer's left. The rider has disembarked.
	k.push(-Z*CRADLE)
	k.box(-Y*.247,Vector3(5.56,.467,3.359),STEEL)
	k.face(Y*.008,X*5.54,-Z*3.334,SLATE,F.TILE)
	k.face(-Y*.272+Z*1.682,X*5.54,Y*.238,OCHRE,F.CAUTION)
	k.box(Y*.148,Vector3(3.55,.301,2.365),IRON)
	k.face(Y*.306,X*3.51,-Z*2.323,"767770",F.GRILLE)
	k.box(Vector3(.0,.327,1.506),Vector3(3.116,.076,.93),STEEL,F.GRILLE)
	k.box(Vector3(.0,.325,1.96),Vector3(3.161,.116,.113),OCHRE)
	for s:float in [-1.,1.]:
		var x:=1.61*s
		for sz:float in [-1.,1.]:
			var a:=Vector3(x,.0,sz*1.05)
			k.box(a+Y*1.49,Vector3(.135,2.698,.135),OCHRE,F.ENAMEL)
			k.box(a+Y*1.45,Vector3(.155,1.055,.165),IRON)
			k.box(a+Y*2.831,Vector3(.516,.242,.285),INK)
			k.box(a+Y*.33,Vector3(.321,.451,.265),INK)
			k.face(a+Y*1.58+Z*.087,X*.165,Y*.28,MILK,F.PAINT)
			k.face(a+Y*2.872+Z*.146,X*.134,Y*.113,WASH,F.LIT)
			k.beam(a+Y*2.335,a+Y*2.789-X*(s*.445),.077,.076,CHROME)
			var upper:=Vector3(1.188*s,7.492,.65*sz)
			k.tube(Vector3(1.506*s,2.876,1.028*sz),upper,.056,STEEL,6,F.STEEL,false)
		k.box(Vector3(x,.754,.0),Vector3(.114,.852,2.009),IRON,F.GRILLE)
		k.box(Vector3(x,1.36,.0),Vector3(.111,.131,2.108),OCHRE)
		k.box(Vector3(.0,2.786,1.043*s),Vector3(3.31,.233,.162),OCHRE,F.ENAMEL)
		k.face(Vector3(.0,2.626,1.043*s+.088),X*1.62,Y*.069,WASH,F.LIT)
		k.face(Vector3(.0,2.781,1.043*s+.088),X*1.42,Y*.128,INK,F.RUBBER)
		k.face(Vector3(.0,2.791,1.043*s+.099),X*1.217,Y*.099,OCHRE,F.CAUTION)
		k.face(Vector3(2.351*s,.018,.0),X*.126,-Z*2.99,OCHRE,F.PAINT)
		k.box(Vector3(2.682*s,.725,-.936),Vector3(.148,1.55,.152),INK)
		k.box(Vector3(2.682*s,1.484,-.936),Vector3(.201,.314,.212),LIME,F.LIT)
	k.box(Y*2.945,Vector3(3.32,.091,1.992),IRON)
	k.box(Vector3(.0,.597,-1.077),Vector3(3.14,.551,.066),INK,F.GRILLE)
	k.box(Vector3(.0,1.268,-1.077),Vector3(3.14,.103,.081),OCHRE)
	k.box(Vector3(1.055,.982,-1.015),Vector3(.897,.916,.157),OCHRE)
	k.text("06",Vector3(1.055,.987,-.925),.565,INK,.713)
	k.box(Vector3(-.844,.915,-.21),Vector3(.432,1.23,.598),INK)
	k.box(Vector3(-.813,1.431,-.284),Vector3(.619,.208,.641),OCHRE)
	k.box(Vector3(-.932,1.721,-.143),Vector3(.105,.46,.507),IRON)
	k.face(Vector3(-.779,1.424,.042),X*.237,Y*.104,MINT,F.LIT)
	k.box(Vector3(.0,7.794,.0),Vector3(2.961,.741,2.209),IRON)
	k.face(Vector3(.0,7.684,1.107),X*2.829,Y*.224,OCHRE,F.CAUTION)
	for s:float in [-1.,1.]:
		k.beam(Vector3(-16.,6.992,s*.625),Vector3(16.,9.488,s*.625),.319,.395,IRON)
	# A receding steel wall and strip windows behind the track guarantee
	# a closed vista even with the shoulder camera against the rear curb.
	k.face(Vector3(.0,1.234,-9.),X*32.04,Y*24.537,"394544",F.CAST)
	k.face(Vector3(.0,13.238,.0),X*32.04,Z*19.144,IRON,F.RIB)
	k.face(Vector3(.0,-10.76,.0),X*32.04,-Z*19.144,BLACK)
	for s:float in [-1.,1.]:
		k.face(Vector3(s*16.,1.234,.0),Z*(s*19.144),Y*24.537,INK,F.RIB)
	for j in 7:
		var p:=Vector3((j-3)*4.44,.0,-8.91)
		_channel(p+Y*2.,Vector3(.544,21.,.72),IRON)
		k.face(p+X*2.22+Y*3.11,X*3.48,Y*5.723,"88a59e",F.LIT)
		for i in 5:
			k.face(p+Vector3(2.22,.91+i*1.141,.062),X*3.764,Y*.141,IRON)
		_fine()
		k.face(p+Vector3(2.22,3.11,.054),X*.122,Y*5.85,INK)
		_far()
	for y in [.0,6.53]:
		_ledge(Vector3(.0,y,-7.878),Vector3(31.97,.489,2.19),RUST)
		k.face(Vector3(.0,y+1.104,-6.836),X*31.94,Y*.094,IRON)
		for j in 17:
			k.face(Vector3((j-8)*1.974,y+.629,-6.84),X*.093,Y*1.079,STEEL)
	k.pop()
