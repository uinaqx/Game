## Side-loading coastal ferry. All permanent fittings share one rigid batch.
## The two warps, loading door and prop wash have different moving frames.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const Coach=preload("res://front/motor_coach.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const INK:="142931"
const PLATE:="344957"
const SALT:="f7f6e9"
const BLUE:="126880"
const RED:="e94f29"
const AMBER:="f6ae30"
const LAMP:="ffedbd"
const DOOR:=Vector3(7.42,.123,-9.5)
# Local frame of the rear sliding pane on the right side of ambulance 07.
# Coordinates remain relative to the ramp, even after yawing out of the slip.
const PANE:=Vector3(3.72+1.107,2.023,-2.41+1.12+.111)
const ELBOW:=Vector3(.23,-.199,.115)
const GAZE:=Vector3(-.087,.018,.082)
var patient:MeshInstance3D
var wave:MeshInstance3D
var _window:=Transform3D(Basis(Y,PI*.5),PANE)
var _response:=-1.
var _safe:=false
var _steady:=false
var origin:Vector3
var hull:MeshInstance3D
var bridge:MeshInstance3D
var wake:MeshInstance3D
var lines:MeshInstance3D
var k:Kit
var rich:bool

func _new_batch()->void:
	k=Kit.new()
	k.layer=k.background

func _part(root:Node3D,paint:Material,label:String)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=k.background.mesh()
	part.layers=2|16
	part.material_override=paint
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	k=null
	return part

func mount(root:Node3D,paint:Material,tier:int,at:Vector3)->void:
	origin=at
	rich=tier>0
	_new_batch()
	_keel()
	_house()
	_outfit()
	_fittings()
	_cargo()
	hull=_part(root,paint,"EvacuationFerry")
	if rich:hull.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_survivor(root,paint)
	_new_batch()
	_gate()
	bridge=_part(root,paint,"CarRamp")
	_new_batch()
	for z in [18.5,-23.7]:
		for offset in [-.13,.13]:
			var end:=Vector3(13.16,.59,z+offset)
			var first:=Vector3(6.9 if z>0. else 4.61,1.37,z+offset+signf(z)*2.4)
			var low:=(first+end)*.5-Y*.28
			k.beam(first,low,.075,.075,"ceae7d")
			k.beam(low,end,.075,.075,"ceae7d")
	lines=_part(root,paint,"Moorings")
	_new_batch()
	k.rng.seed=5234
	for i in (112 if rich else 52):
		var u:=k.rng.randf()
		var p:=Vector3(k.rng.randf_range(-1.,1.)*(4.+u*7.),k.rng.randf_range(-.037,.044),23.+u*41.)
		k.push(p,k.rng.randf_range(-.25,.25))
		k.tri(-X*k.rng.randf_range(.7,3.),X*.96,Z*-k.rng.randf_range(.58,4.26),"b7e5de" if i%2 else "68a3aa",F.FAIR)
		k.pop()
	for dir in [-1.,1.]:
		for i in 23:
			k.push(Vector3(dir*(7.51+.14*i),k.rng.randf_range(.0,.096),-19.+i*2.13),dir*.12)
			k.tri(-X*1.1,X*.7,-Z*4.,"b0d8cf",F.FAIR)
			k.pop()
	wake=_part(root,paint,"PropWash")
	seek(0.,-1.)

func _keel()->void:
	# Along each station the shell tapers in two axes. The bow flare,
	# rubbing strake and enclosed forepeak follow that same profile.
	const SECTIONS:=[[24.8,5.4,1.06],[21.,7.54,1.06],[-19.8,7.54,1.06],[-24.,6.3,1.73],[-28.7,3.6,2.37],[-31.,.24,2.79]]
	for i in SECTIONS.size()-1:
		var a:Array=SECTIONS[i]
		var b:Array=SECTIONS[i+1]
		var forward:=i>=2
		for dir in [-1.,1.]:
			var p:=Vector3(dir*a[1],.0,a[0])
			var q:=Vector3(dir*b[1],.0,b[0])
			var l:=p*.91-Y*3.39
			var r:=q*.91-Y*3.39
			var up:Vector3=Y*a[2] if forward else O
			var tip:Vector3=Y*b[2] if forward else O
			var u:=l.lerp(p,.449)
			var v:=r.lerp(q,.449)
			if dir>0.:
				_quad(l,r,v,u,RED)
				_quad(u,v,q+tip,p+up,BLUE)
				_quad(p+up,q+tip,Vector3(0.,tip.y,q.z),Vector3(0.,up.y,p.z),PLATE)
			else:
				_quad(r,l,u,v,RED)
				_quad(v,u,p+up,q+tip,BLUE)
				_quad(q+tip,p+up,Vector3(0.,up.y,p.z),Vector3(0.,tip.y,q.z),PLATE)
			k.beam(p+up-Y*.32,q+tip-Y*.32,.22,.27,INK)
			k.beam(p+up-Y*.74,q+tip-Y*.74,.14,.114,SALT)
	_quad(Vector3(-4.914,-3.39,22.568),Vector3(4.914,-3.39,22.568),Vector3(5.4,0.,24.8),Vector3(-5.4,0.,24.8),BLUE)
	k.box(Vector3(.0,-.096,.0),Vector3(14.9,.25,41.),PLATE)
	k.box(Vector3(0.,.448,-20.37),Vector3(14.56,1.04,1.29),BLUE)
	for dir in [-1.,1.]:
		for i in 36:
			var z:=-19.62+i*1.148
			if dir>0. and absf(z+9.5)<3.91:continue
			k.push(Vector3(7.34*dir,.0,z))
			k.box(Y*.12,Vector3(.27,.24,1.15),SALT)
			k.box(Y*1.12,Vector3(.088,.088,1.15),SALT)
			k.box(Y*.56,Vector3(.075,1.16,.083),SALT)
			if rich:k.box(Y*.65,Vector3(.073,.061,1.15),SALT)
			if i%7==0:
				k.box(Vector3(.22*dir,-.72,.0),Vector3(.36,1.76,.82),INK,F.RUBBER)
				k.box(Vector3(.22*dir,-.41,.0),Vector3(.39,.21,.88),AMBER)
			k.pop()
	for z in [20.9,-26.1]:
		for dir in [-1.,1.]:
			k.cylinder(Vector3(dir*(6.9 if z>.0 else 4.61),.92,z),.24,1.84,INK,8)
			k.cylinder(Vector3(dir*(6.9 if z>.0 else 4.61),1.82,z),.36,.14,AMBER,8)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint)->void:
	k.quad(a,b,c,d,(b-a).cross(d-a).normalized(),k.shade(tint,F.ENAMEL))

func _house()->void:
	# Open vehicle lane below the bridge. The after shelter is carried by
	# the port service trunk and four deep knees on the seaward side.
	k.box(Vector3(-6.11,2.31,-.5),Vector3(2.48,4.71,37.),SALT,F.RIB)
	for z in [-18.,-14.6,-3.,5.,14.,17.]:
		k.box(Vector3(6.42,2.34,z),Vector3(.77,4.7,1.23),SALT)
		k.beam(Vector3(6.42,2.68,z),Vector3(4.,4.67,z),1.14,.36,SALT)
		k.box(Vector3(6.42,.46,z),Vector3(.79,.92,1.28),BLUE)
		k.box(Vector3(6.42,2.72,z),Vector3(.81,.27,1.32),AMBER)
	k.box(Vector3(-.5,4.72,.0),Vector3(13.3,.43,37.8),INK)
	k.box(Vector3(-.42,5.01,.0),Vector3(13.92,.49,38.3),SALT)
	k.box(Vector3(-.42,5.22,.0),Vector3(14.,.23,38.32),RED)
	for i in 10:
		k.box(Vector3(.0,4.44,-17.2+i*3.64),Vector3(10.56,.09,.18),LAMP,F.LIT)
	k.box(Vector3(-.87,6.52,-.23),Vector3(11.83,2.79,35.8),SALT,F.ENAMEL,.23)
	k.box(Vector3(-.87,7.08,-.23),Vector3(11.93,1.27,35.89),BLUE)
	k.box(Vector3(-.87,8.,-.23),Vector3(12.61,.27,36.61),SALT)
	for dir in [-1.,1.]:
		k.push(Vector3(-.87+dir*5.98,7.08,-.23),dir*PI*.5)
		for i in 21:
			var x:=(i-10.)*1.66
			k.box(X*x,Vector3(1.36,1.04,.091),LAMP if i%8==0 else INK,F.FAIR if i%8==0 else F.GLASS)
			if rich:k.box(X*x+.062*Z,Vector3(.071,1.04,.052),PLATE)
		k.pop()
		for y in [5.59,6.16]:
			k.box(Vector3(-.42+dir*6.77,y,.0),Vector3(.067,.087,37.9),SALT)
		for j in 19:
			k.box(Vector3(-.42+dir*6.77,5.69,j*2.-18.),Vector3(.075,1.,.071),SALT)
	for z in [17.73,-18.21]:
		for j in 7:k.box(Vector3(-5.64+j*1.58,7.,z),Vector3(1.26,.99,.13),INK,F.GLASS)
	# Pilot house, slanted windscreen, horn, radio mast and navigation lights.
	k.push(Vector3(-.45,8.07,-11.31))
	k.box(Y*.68,Vector3(12.75,1.32,9.58),SALT)
	k.box(Y*2.,Vector3(13.03,1.55,9.66),PLATE)
	k.box(Y*2.92,Vector3(14.25,.44,10.63),SALT)
	k.box(Y*3.17,Vector3(14.22,.16,10.62),BLUE)
	for dir in [-1.,1.]:
		for j in 7:
			k.beam(Vector3(dir*6.37,1.21,j*1.56-4.68),Vector3(dir*6.93,2.86,j*1.56-4.68),.105,.127,SALT)
			k.beam(Vector3(j*2.-6.,1.21,dir*4.74),Vector3(j*2.-6.,2.86,dir*5.1),.136,.157,SALT)
		k.cylinder(Vector3(dir*6.,3.58,.0),.175,.71,RED if dir<0. else "7dffb4",10,F.LIT)
		k.tube(Vector3(dir*2.4,3.19,1.),Vector3(.0,7.5,1.),.157,SALT,8)
		k.tube(Vector3(dir*1.5,3.46,-2.),Vector3(dir*1.5,3.46,-4.),.125,PLATE,10,F.STEEL,true,.43)
	k.tube(Vector3(.0,3.12,1.),Vector3(.0,10.6,1.),.167,INK,8,F.STEEL,true,.053)
	for y in [5.37,7.81,9.43]:
		k.box(Vector3(.0,y,1.),Vector3(5.8-y*.3,.105,.22),INK)
		k.cylinder(Vector3(.0,y+.28,1.),.176,.33,LAMP,8,F.LIT)
	k.pop()
	for dir in [-1.,1.]:
		k.push(Vector3(-.55+dir*3.7,8.03,10.6))
		k.orient(O,Basis(X,.21))
		k.box(Y*2.4,Vector3(2.24,5.13,3.38),RED,F.ENAMEL,.22)
		k.box(Y*3.44,Vector3(2.29,.59,3.44),SALT)
		k.box(Y*4.89,Vector3(2.38,.82,3.53),INK,F.GRILLE)
		k.pop()
		k.pop()
		for j in 3:
			var p:=Vector3(dir*5.38-.86,9.,-.18+j*6.8)
			k.tube(p-Z*2.,p+Z*2.,.73,RED,10,F.ENAMEL)
			for e in [-1.,1.]:
				k.tube(p+Z*2.*e,p+Z*2.79*e,.73,RED,10,F.ENAMEL,true,.18)
				k.box(p+Z*1.54*e-Y*.23,Vector3(1.61,1.35,.13),SALT)

func _outfit()->void:
	# Fluted rubber fenders, life rings and a recessed stairwell interrupt
	# the long car deck when looking outwards through the loading opening.
	for z in [-3.,5.,14.]:
		k.push(Vector3(6.89,1.83,z),PI*.5)
		k.ring(O,.261,.476,RED,20,F.FAIR)
		for i in 4:
			k.orient(O,Basis(Z,i*PI*.5))
			k.face(Vector3(.367,.0,.016),X*.221,Y*.132,SALT,F.FAIR)
			k.pop()
		k.pop()
	k.box(Vector3(-4.83,2.4,-9.5),Vector3(.24,3.98,6.36),INK,F.GRILLE)
	for j in 13:
		k.box(Vector3(-4.29,.27+j*.314,-12.18+j*.39),Vector3(1.23,.12,.44),SALT)
	k.beam(Vector3(-3.78,1.29,-12.24),Vector3(-3.78,5.06,-7.38),.075,.085,AMBER)
	for j in 5:
		k.box(Vector3(-3.78,.714+j*.94,-12.24+j*1.17),Vector3(.081,1.19,.087),AMBER)
	for j in 3:
		k.box(Vector3(-4.82,3.76,-12.73-j*1.57),Vector3(.16,.18,.79),LAMP,F.LIT)
	# Visible plate seams and contrasting windows on all four faces of
	# the bridge. The overhanging pilot house stands clear of the ramp.
	k.push(Vector3(-.45,10.1,-11.31))
	for i in 4:
		k.push(O,i*PI*.5)
		var spacing:=2. if i%2==0 else 1.56
		var reach:=4.82 if i%2==0 else 6.52
		for j in 6:
			var p:=Vector3(spacing*(j-2.5),.0,reach)
			k.orient(p,Basis(X,.20))
			k.box(Z*.174,Vector3(spacing-.13,1.36,.084),BLUE,F.GLASS)
			k.box(Z*.231,Vector3(spacing-.28,1.19,.054),INK)
			k.box(Z*.279+Y*.37,Vector3(spacing-.28,.28,.049),PLATE)
			k.pop()
		k.pop()
	k.pop()
	for dir in [-1.,1.]:
		# Folded derricks and life raft davits.
		for z in [-16.,-1.34,13.82]:
			k.push(Vector3(dir*5.04-.87,8.03,z))
			k.beam(O,Vector3(.0,1.74,.0),.135,.139,SALT)
			k.beam(Vector3(.0,1.74,.0),Vector3(dir*1.26,2.23,.0),.127,.13,SALT)
			k.pop()
		for z in [-18.2,19.26]:
			k.push(Vector3(dir*4.61,.0,z))
			k.box(Vector3(.0,.56,.0),Vector3(.83,1.12,1.41),PLATE)
			k.tube(Vector3(-.46,.97,.0),Vector3(.46,.97,.0),.51,AMBER,10)
			k.pop()
		for j in 4:
			var p:=Vector3(dir*[7.46,6.28,3.6,.24][j],[1.,1.72,2.35,2.78][j],[-19.8,-24.,-28.7,-31.][j])
			k.box(p+Y*.48,Vector3(.1,1.04,.1),SALT)
			if j==3:continue
			var q:=Vector3(dir*[7.46,6.28,3.6,.24][j+1],[1.,1.72,2.35,2.78][j+1],[-19.8,-24.,-28.7,-31.][j+1])
			k.beam(p+Y,q+Y,.1,.08,SALT)
			k.beam(p+Y*.5,q+Y*.5,.1,.08,SALT)
	for j in 5:
		var p:=Vector3(j*2.1-4.2,.45,23.91)
		k.box(p,Vector3(.08,.92,.08),INK)
		k.box(p+Y*.46,Vector3(2.11,.086,.11),AMBER,F.CAUTION)
	# Starboard funnel gets an original split-chevron company mark.
	k.orient(Vector3(4.296,10.01,11.02),Basis(X,.21)*Basis(Y,PI*.5))
	for j in 2:
		var x:=-.97+j*.91
		k.beam(Vector3(x,.49,.0),Vector3(x+.51,.0,.0),.074,.22,SALT,F.FAIR)
		k.beam(Vector3(x+.51,.0,.0),Vector3(x,-.49,.0),.074,.22,SALT,F.FAIR)
	k.pop()

# Starboard is seen close-up across the apron. Leave the side gate and
# the sightline into the sliding ambulance window completely clear.
func _fittings()->void:
	# Twin hose cabinets, pipework and emergency equipment along the trunk.
	for z:float in [-16.,-4.67,6.67,15.]:
		k.push(Vector3(-4.82,1.54,z),PI*.5)
		k.box(O,Vector3(1.28,1.64,.32),RED,F.ENAMEL)
		k.face(Z*.175,X*1.04,Y*1.39,INK,F.RIB)
		k.ring(Y*.16+Z*.19,.286,.389,SALT,12)
		k.face(-Y*.447+Z*.19,X*.56,Y*.069,AMBER)
		k.box(Y*1.337,Vector3(1.71,.063,.32),LAMP,F.LIT)
		k.pop()
	for h:float in [3.62,3.95]:
		k.tube(Vector3(-4.68,h,-18.),Vector3(-4.68,h,18.),.097,PLATE,6)
		for j in 9:k.box(Vector3(-4.67,h,-16.+4.*j),Vector3(.32,.247,.087),SALT)
	for x:float in [-2.76,.0,2.76,5.52]:
		k.box(Vector3(x,4.32,.0),Vector3(.126,.226,37.5),PLATE)
	for z:float in [-18.,-14.6,-3.,5.,14.,17.]:
		k.push(Vector3(6.865,2.09,z),PI*.5)
		k.box(Y*1.479,Vector3(.867,.637,.106),INK,F.GRILLE)
		k.box(Y*1.996,Vector3(1.07,.14,.196),LAMP,F.LIT)
		k.box(-Y*1.17,Vector3(1.26,.169,.107),PLATE)
		for edge:float in [-1.,1.]:
			k.box(X*edge*.559+Y*.052,Vector3(.081,2.36,.116),PLATE)
		k.pop()
	for edge:float in [-1.,1.]:
		# Deck drains and a hull stripe following the starboard rubbing rail.
		for i in 5:
			var p:=Vector3(edge*7.392,-1.11,16.72-i*6.42)
			k.box(p,Vector3(.087,.241,.677),INK)
			k.box(p-Y*.19,Vector3(.064,.081,.798),SALT)
		var arm:=Vector3(edge*5.75-.45,11.49,-11.31)
		k.beam(arm,Vector3(.0,16.74,-10.31),.057,.061,PLATE)
		k.beam(arm,Vector3(edge*3.61,2.36,-28.62),.039,.043,PLATE)
	# Tensioned davits carry the raft canisters over their saddles.
	if rich:
		for j in 3:
			var p:=Vector3(4.52,9.,-.18+j*6.8)
			for e:float in [-1.,1.]:
				var anchor:=p+Z*1.56*e
				k.beam(anchor-X*.86-Y*.95,anchor-X*.856+Y*1.156,.107,.116,PLATE)
				k.beam(anchor-X*.856+Y*1.156,anchor+X*1.096+Y*1.412,.122,.138,SALT)
				k.beam(anchor+X*1.096+Y*1.412,anchor+X*.32+Y*.52,.056,.056,PLATE)
				k.box(anchor+X*.81-Y*.547,Vector3(.103,.626,.186),PLATE)
			k.box(p+X*.746,Vector3(.086,.17,2.941),SALT)
			k.box(p+X*.755+Y*.3,Vector3(.101,.106,1.17),INK)

func _cargo()->void:
	for i in 9:
		var x:float=[-3.34,.19,3.72][i%3]
		var z:=float(i/3)*7.09-2.41
		k.push(Vector3(x,.0,z))
		# The two cars followed in the optical feed remain recognisable
		# on deck through the last shot. Keep the body in the ferry batch.
		if i in [2,5]:
			Coach.new().parked(k,false,7 if i==2 else 12)
			k.pop()
			continue
		var color:String=[SALT,AMBER,BLUE,SALT][i%4]
		k.box(Y*.49,Vector3(2.43,.37,5.81),INK)
		k.box(Y*1.03,Vector3(2.39,.88,5.85),color)
		k.box(Y*1.77+Z*.35,Vector3(2.22,.71,4.98),INK,F.GLASS)
		k.box(Y*2.23+Z*.35,Vector3(2.33,.27,5.07),color)
		if i%2==0:
			k.box(Y*1.71+Z*1.1,Vector3(2.29,.79,3.64),BLUE)
			k.box(Y*2.43-Z*.84,Vector3(1.45,.18,.32),"82cacf",F.LIT)
		for dz in [-1.99,1.99]:
			k.tube(Vector3(-1.26,.453,dz),Vector3(1.26,.453,dz),.42,INK,8,F.RUBBER)
			if rich:
				k.tube(Vector3(1.25,.453,dz),Vector3(1.293,.453,dz),.236,PLATE,8)
				k.tube(Vector3(1.284,.453,dz),Vector3(1.324,.453,dz),.118,SALT,6)
				k.box(Vector3(1.23,.14,dz+signf(dz)*.418),Vector3(.298,.234,.19),AMBER)
			for sx in [-1.,1.]:
				k.box(Vector3(sx*.94,.91,dz*1.475),Vector3(.31,.26,.083),LAMP if dz<0. else RED,F.FAIR)
		k.pop()

# A quiet alternative to a cutaway. Both moving parts share the deck paint
# and can be seen in either sight. There is no hit target or trigger here.
func _survivor(root:Node3D,paint:Material)->void:
	const CLOTH:="427475"
	const HAIR:="382423"
	const SKIN:="ecae7b"
	_new_batch()
	k.box(Vector3(-.008,-.192,.044),Vector3(.51,.096,.117),CLOTH,F.RUBBER,.012)
	k.beam(Vector3(-.251,-.207,.088),Vector3(-.183,-.118,.078),.096,.075,CLOTH,F.RUBBER)
	k.box(Vector3(-.085,-.126,.078),Vector3(.148,.06,.071),SKIN,F.RUBBER)
	k.beam(Vector3(.008,-.159,.07),ELBOW,.073,.102,CLOTH,F.RIB)
	k.box(Vector3(.166,-.186,.118),Vector3(.051,.071,.078),SALT,F.FAIR)
	k.box(Vector3(-.145,-.185,.12),Vector3(.048,.079,.033),SALT,F.FAIR)
	k.orient(GAZE,Basis(Y,.114)*Basis(Z,-.063))
	k.box(O,Vector3(.286,.277,.105),SKIN,F.RUBBER,.012)
	k.box(Y*.125,Vector3(.318,.079,.154),HAIR,F.RUBBER,.014)
	k.box(Vector3(-.069,.092,.068),Vector3(.138,.065,.041),HAIR)
	k.box(Vector3(.026,.12,.078),Vector3(.102,.043,.036),HAIR)
	for sign_:float in [-1.,1.]:
		k.box(X*sign_*.145+Y*.059,Vector3(.035,.144,.137),HAIR)
		k.box(X*sign_*.153-Y*.025,Vector3(.033,.069,.08),SKIN)
		var eye:=X*sign_*.063+Z*.055
		k.face(eye,X*.062,Y*.037,"fff6df",F.FAIR)
		k.face(eye+Z*.003+X*.006,X*.029,Y*.039,INK)
		k.face(eye+Z*.004+X*.012+Y*.006,X*.009,Y*.012,SALT,F.LIT)
		k.face(eye+Z*.003+Y*.046,X*.069-Y*sign_*.014,Y*.012,HAIR)
	k.box(Vector3(-.09,-.051,.059),Vector3(.075,.033,.009),SALT,F.FAIR)
	k.face(Vector3(.006,-.079,.057),X*.071,Y*.012,"793832")
	k.pop()
	patient=_part(root,paint,"SideWindow07")
	_new_batch()
	k.box(Y*.095,Vector3(.063,.202,.068),CLOTH,F.RUBBER,.009)
	k.box(Y*.172,Vector3(.071,.038,.078),SALT,F.FAIR)
	k.box(Y*.251,Vector3(.101,.114,.058),SKIN,F.RUBBER,.007)
	k.box(Y*.234-X*.055,Vector3(.038,.055,.05),SKIN,F.RUBBER,.007)
	for j in 4:
		k.box(Y*(.316+.01*(1.5-absf(j-1.5)))+X*(j-1.5)*.025,Vector3(.021,.046,.043),SKIN,F.FAIR)
	wave=_part(root,paint,"Wave07")

func answer(success:bool,age:float,steady:bool)->void:
	_safe=success
	_steady=steady
	_response=age
	_gesture()

func _gesture()->void:
	var shiver:=.0 if _steady else .004*sin(maxf(.0,_response)*4.1)
	var step:=maxf(.0,_response)
	var duck:=smoothstep(.0,.18,step) if not _safe and not _steady else float(not _safe and step>.0)
	patient.visible=duck<.98
	wave.visible=patient.visible
	var start:=smoothstep(.11,.6,step)
	var value:=1.36
	if _safe:
		var cycle:=sin(maxf(.0,step-.58)*6.14)
		value=lerpf(value,.052+(.0 if _steady else cycle*.294),start)
	patient.transform=hull.transform*_window*Transform3D(Basis.IDENTITY,Y*(shiver-.207*duck))
	wave.transform=patient.transform*Transform3D(Basis(Z,value),ELBOW)

func _gate()->void:
	k.box(Vector3(3.49,-.13,.0),Vector3(6.98,.26,6.7),PLATE,F.RIB)
	for dir in [-1.,1.]:
		k.box(Vector3(3.49,.074,dir*3.17),Vector3(6.98,.22,.33),AMBER,F.CAUTION)
		k.box(Vector3(3.49,-.28,dir*2.14),Vector3(6.98,.18,.31),BLUE)
		k.box(Vector3(3.49,.023,dir*1.49),Vector3(6.98,.046,1.08),INK,F.GRILLE)
		k.tube(Vector3(0.,.0,dir*2.9),Vector3(.0,.0,dir*3.56),.28,AMBER,10)
	for i in 12:k.box(Vector3(.45+.54*i,.055,.0),Vector3(.064,.054,5.92),PLATE)
	k.box(Vector3(3.49,-.269,.0),Vector3(6.38,.09,5.99),SALT)
	for i in 8:k.box(Vector3(.89+i*.737,-.328,.0),Vector3(.051,.035,5.75),PLATE)
	for edge:float in [-1.,1.]:
		k.box(Vector3(3.49,-.363,edge*2.179),Vector3(6.41,.114,.22),PLATE)
		k.box(Vector3(3.49,-.421,edge*2.178),Vector3(6.41,.118,.132),BLUE)
		k.box(Vector3(.327,-.354,edge*2.87),Vector3(.273,.171,.43),AMBER)
		if rich:
			for i in 4:
				var p:=Vector3(1.21+i*1.38,-.418,edge*2.181)
				k.box(p,Vector3(.156,.162,.34),PLATE)
				k.box(p-Y*.092,Vector3(.081,.032,.125),SALT)
	k.box(Vector3(5.946,-.389,.0),Vector3(1.358,.156,2.13),BLUE,F.ENAMEL)
	for i in 2:
		var x:=5.43+.482*i
		for side:float in [-1.,1.]:k.beam(Vector3(x,-.497,side*.721),Vector3(x+.371,-.497,.0),.187,.067,SALT,F.FAIR)
	k.box(Vector3(2.73,-.333,.0),Vector3(.66,.05,5.97),RED)

func seek(clock:float,age:float)->void:
	var release:=smoothstep(.23,1.49,age)
	var travel:=maxf(0.,age-2.41)
	# Accelerate out of the slip, then yaw to port only after the stern
	# clears the bollards. All transforms are absolute for replays.
	var distance:=7.25*(travel-3.12*(1.-exp(-travel/3.12)))
	var run:=minf(155.,distance)+30.*(1.-exp(-maxf(.0,distance-155.)/30.))
	var turn:=smoothstep(.0,8.9,travel)
	var sway:=sin(clock*.82)*.077
	var p:=origin+Vector3(-.64*run-.85*turn,sway,-.79*run)
	var heading:=Basis(Y,.68*turn)
	hull.transform=Transform3D(heading*Basis(Z,sin(clock*.81)*.005),p)
	if age<.0:
		_response=-1.
		_safe=false
	_gesture()
	bridge.transform=hull.transform*Transform3D(Basis(Z,lerpf(-.008-sway/7.,1.58,smoothstep(.04,2.29,age))),DOOR)
	lines.visible=release<1.
	lines.transform=Transform3D(Basis.from_scale(Vector3(1.-.95*release,1.,1.)),origin+Vector3(12.502*release,-.53*release,0.))
	wake.visible=travel>.05 and run<182.
	var scale:=maxf(.03,smoothstep(.04,5.,travel)*(1.-smoothstep(156.,182.,run)))
	var center:=p+heading*Z*(23.*(1.-scale)+sin(clock*3.)*.54)
	center.y=origin.y-2.071
	wake.transform=Transform3D(heading.scaled_local(Vector3(scale,1.,scale)),center)
