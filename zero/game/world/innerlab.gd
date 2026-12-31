## Lab 03. A sterile transfer lane opens into the automated archive. Behind
## the cold stacks, a service airlock bypasses the guarded iris. Only the
## final ID reader is shared by both routes.
extends RefCounted

const K=preload("res://world/fabric.gd")
const Bay=preload("res://world/inner_bay.gd")
const F=K.Finish
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const ORIGIN=Vector3.ZERO
const HUB=Vector3(.0,.0,-19.44)
const HEIGHT:=13.8
const DOOR:=1.45
const HALF:=13.75
const DEPTH:=40.75
const PORTS:=[-8.42,-9.21,-29.35,-28.95]

static func plan()->Dictionary:
	return {
		"bounds":Rect2(-HALF,-DEPTH,2.*HALF,DEPTH+6.),"spawn":Vector3(0.,0.,4.),"gate_x":DOOR,
		"ports":PORTS,"ceiling":HEIGHT,"cam_y":2.94,"holes":[],
		"rows":[
			# Funnel through the twin sterilisation banks.
			[-8.95,.45,9.60,11.1,4.8,"filter"],
			[9.10,1.02,9.30,9.96,4.8,"filter"],
			[1.68,-.23,3.9,1.21,1.17,"hood"],
			[-2.89,-4.15,2.22,.88,1.13,"hood"],
			# The sample distributor, outer cabinets and loading benches.
			[.0,-19.44,4.54,4.54,11.9,"drum"],
			[-5.06,-13.65,2.50,2.65,3.83,"bank"],
			[5.06,-13.65,2.50,2.65,3.83,"bank"],
			[-5.06,-25.23,2.50,2.65,3.83,"bank"],
			[5.06,-25.23,2.50,2.65,3.83,"bank"],
			[-.31,-11.34,3.55,1.22,1.16,"hood"],
			[1.05,-27.54,3.28,1.21,1.16,"hood"],
			[-9.66,-16.38,1.58,9.38,3.59,"stack"],
			[-9.66,-24.03,1.58,5.0,3.59,"stack"],
			[9.65,-20.52,1.58,8.22,3.59,"stack"],
			[-5.71,-20.42,2.76,1.14,1.08,"hood"],
			[5.31,-18.83,2.78,1.14,1.08,"hood"],
			# Interlock. There are two genuine cuts through the wall.
			[-12.32,-32.67,2.86,2.42,5.5,"seal"],
			[-4.25,-32.67,7.52,2.42,5.5,"seal"],
			[8.56,-32.67,10.38,2.42,5.5,"seal"],
			[-11.87,-37.315,3.76,6.87,4.95,"cab"],
			[10.56,-37.315,6.38,6.87,4.95,"cab"],
			[-4.87,-36.29,4.64,1.78,2.79,"safe"],
			[4.99,-36.47,2.75,1.18,1.14,"console"]
		],
		"patrol":[
			[[-3.15,-7.1],[8.66,-7.1],[8.66,-10.1],[-6.78,-10.1],[-6.78,-7.1]],
			[[11.62,-13.89],[11.62,-25.83],[11.62,-18.86],[11.62,-11.14]],
			[[-7.96,-16.46],[-3.17,-16.46],[-3.17,-22.37],[-7.96,-22.37]],
			[[3.29,-22.93],[8.33,-22.93],[8.33,-29.58],[3.29,-29.58]],
			[[4.27,-29.68],[-7.64,-29.68],[.91,-29.68],[.91,-34.74],[.91,-29.68]]
		],
		"line":[[-1.11,1.48],[-1.03,-6.32],[-6.64,-7.21],[-11.43,-10.11],[-11.8,-27.64],[-9.14,-29.15],[-9.14,-37.48],[-7.2,-39.19],[.02,-39.79]]
	}

# A repeating red ceramic grip, the laminated glazing and narrow neutral
# luminaires tie the archive to the steel ID reader beyond it.
const COAL="23262b"
const SEAL="13171b"
const FRAME="3d4649"
const SLATE="606963"
const SHELL="babdb4"
const LINEN="e3e0d8"
const PANEL="989e9a"
const NICKEL="8a9394"
const MILK="f7f7ef"
const ZINC="adb9b8"
const RED="8d3939"
const WINE="532f36"
const LED="eb6255"
const PALE="f2eadc"
const SIGNAL="b7d9c2"
const GLASS="393645"
const LO=PI*.5
var k:K

func build(kit:K,layout:Dictionary)->void:
	k=kit
	# Keep the contact surfaces at the front of the shell for the brass
	# and bullet decal queries. Off-axis fasteners follow the main bodies.
	for b in layout.blocks:
		var r:Rect2=b.rect
		var c:=r.get_center()
		k.push(Vector3(c.x,.0,c.y))
		k.layer=k.structure
		match b.type:
			"hood":k.box(Y*(b.h*.501),Vector3(r.size.x-.135,b.h-.219,r.size.y-.113),SHELL,F.ENAMEL,.051)
			"bank":k.box(Y*(b.h*.5),Vector3(r.size.x-.125,b.h-.24,r.size.y-.138),PANEL,F.ENAMEL,.059)
			"filter":k.box(Y*(b.h*.5),Vector3(r.size.x-.083,b.h,r.size.y-.123),PANEL,F.TILE,.065)
			"stack":k.box(Y*(b.h*.504),Vector3(r.size.x-.16,b.h-.271,r.size.y-.131),SLATE,F.ENAMEL,.068)
			"drum":k.box(Y*(b.h*.5),Vector3(r.size.x-.17,b.h-.34,r.size.y-.17),FRAME,F.ENAMEL,.081)
			"seal":k.box(Y*(b.h*.5),Vector3(r.size.x-.112,b.h,r.size.y-.144),SLATE,F.CAST,.053)
			"cab":k.box(Y*(b.h*.5),Vector3(r.size.x-.112,b.h,r.size.y-.109),FRAME,F.TILE)
			"safe":k.box(Y*(b.h*.5),Vector3(r.size.x-.104,b.h-.094,r.size.y-.134),FRAME,F.INOX,.074)
		k.pop()
	layout.surface_limit=k.structure.idx.size()
	for b in layout.blocks:
		var r:Rect2=b.rect
		var c:=r.get_center()
		var w:float=r.size.x
		var d:float=r.size.y
		var h:float=b.h
		k.layer=k.structure
		k.push(Vector3(c.x,.0,c.y))
		match b.type:
			"filter":_filter(w,d,h,signf(c.x))
			"hood":_hood(w,d,h)
			"bank":_bank(w,d,h,signf(c.x),c.y<HUB.z)
			"stack":_stack(w,d,h,signf(c.x))
			"seal":_interlock(w,d,h)
			"safe":_safe(w,d,h)
			"cab":_cab(w,d,h,signf(c.x))
			"drum":_distributor(w,d,h)
		k.pop()
	k.layer=k.structure
	_clean_lane()
	_vault()
	_shell()
	_iris()
	_aisle()
	_intake()
	k.layer=k.structure

# Horizontal, open-centred annuli. The top side is lit only when visible.
func _rim(p:Vector3,r:float,lip:float,tint:String,finish:int,n:int=36,bottom:bool=false)->void:
	k.orient(p,Basis(X,LO if bottom else -LO))
	k.ring(ORIGIN,r-lip,r,tint,n,finish)
	k.pop()

func _eye(p:Vector3,r:float,tint:String)->void:
	k.push(p)
	k.ring(ORIGIN,r*.81,r,NICKEL,16,F.INOX)
	k.ring(Z*.004,r*.36,r*.80,SEAL,16,F.GLASS)
	k.ring(Z*.006,r*.025,r*.36,tint,12,F.LIT)
	k.pop()

# One-way optical divider. Mullions sit on the silhouette, with a heat film
# and registration lines confined to the front plane rather than UI text.
func _screen(w:float,h:float,hot:bool,segments:int)->void:
	k.face(ORIGIN,X*w,Y*h,GLASS,F.GLASS)
	var pitch:=w/segments
	for i in segments:
		var dx:float=(i+.5)*pitch-w*.5
		var panel:=Vector3(dx,0.,.011)
		k.face(panel,X*(pitch-.082),Y*(h-.052),WINE if hot else "324041",F.GLASS)
		k.face(panel+Z*.006,X*(pitch-.092),Y*.041,"b4776f" if hot else PANEL,F.FAIR if hot else F.ENAMEL)
		k.face(panel+Y*.079+Z*.006,X*(pitch-.092),Y*.013,RED if hot else PANEL,F.ENAMEL)
		k.face(panel-Y*(h*.5-.197)+Z*.008,X*(pitch-.085),Y*.047,RED if hot else FRAME,F.ENAMEL)
		if i+1<segments:k.box(panel+X*(pitch*.5),Vector3(.055,h,.048),FRAME,F.INOX)
	for sign_y:float in [-1.,1.]:
		k.box(Vector3(.0,sign_y*h*.5,.009),Vector3(w+.08,.062,.052),NICKEL,F.INOX)
		k.face(X*sign_y*(w*.5-.137)+Z*.021,Y*.195,-X*.024,LINEN)
		k.face(X*sign_y*(w*.5-.137)+Z*.021,X*.158,Y*.025,LINEN)

func _plate(word:String,w:float,light:bool=false)->void:
	k.box(ORIGIN,Vector3(w,.315,.038),FRAME,F.ENAMEL)
	k.text(word,Z*.021,.159,PALE,w-.062,.0,light)
	for s:float in [-1.,1.]:k.face(X*(w*.5-.044)*s+Z*.023,X*.022,Y*.021,NICKEL,F.INOX)

# Pair of filter galleries. On the right a dark pressure window catches
# a narrow registration stripe. Left, two horizontal HEPA returns.
func _filter(w:float,d:float,h:float,s:float)->void:
	k.push(-X*s*(w*.5-.046),-s*LO)
	var pitch:float=d/5.
	for j in 5:
		var xx:=pitch*(j-2.)
		k.push(Vector3(xx,.0,.0))
		k.box(Y*2.32,Vector3(pitch-.036,4.49,.075),SHELL if j!=3 else NICKEL,F.ENAMEL,.031)
		k.face(Vector3(.0,3.107,.047),X*(pitch-.25),Y*.181,FRAME,F.GRILLE)
		k.face(Vector3(.0,.473,.048),X*(pitch-.266),Y*.378,SLATE,F.GRILLE)
		if s<0. and j in [1,2,3]:
			k.face(Vector3(.0,1.89,.042),X*(pitch-.268),Y*1.79,"444c4d",F.GRILLE)
			for q:float in [-.53,.0,.53]:
				k.face(Vector3(.0,1.89+q,.046),X*(pitch-.269),Y*.154,NICKEL,F.RIB)
			k.face(Vector3(.0,1.89,.05),X*.072,Y*1.87,PANEL)
			if j==2:
				k.push(Vector3(.0,1.886,.079));_plate("B2",.621);k.pop()
		elif s>0. and j in [1,2]:
			k.push(Vector3(.0,1.916,.046));_screen(pitch-.239,1.68,false,1);k.pop()
			_airlock_station(j)
		else:
			k.face(Vector3(.0,1.855,.047),X*(pitch-.386),Y*1.966,NICKEL,F.ENAMEL)
			k.face(Vector3(.0,1.853,.049),X*(pitch-.442),Y*1.921,LINEN,F.ENAMEL)
			k.face(Vector3(-.157,1.971,.052),X*(pitch-.767),Y*.851,FRAME,F.GRILLE)
			k.face(Vector3(-.157,1.973,.058),X*(pitch-.801),Y*.186,PANEL,F.RIB)
			k.face(Vector3(.0,1.019,.053),X*(pitch-.451),Y*.061,RED,F.ENAMEL)
			k.push(Vector3(pitch*.5-.465,1.961,.062))
			_eye(Y*.213,.107,SIGNAL)
			_eye(-Y*.031,.107,LED if j==3 else RED)
			k.pop()
			k.face(Vector3(.0,2.608,.052),X*(pitch-.714),Y*.051,SEAL)
			k.face(Vector3(.0,2.608,.058),X*(pitch-.759),Y*.027,PALE,F.LIT)
		if j%2==0:
			k.box(Vector3(.0,3.67,.012),Vector3(pitch-.374,.964,.091),FRAME,F.GRILLE)
			k.face(Vector3(.0,3.28,.062),X*(pitch-.472),Y*.082,MILK,F.LIT)
		k.pop()
	k.box(Vector3(.0,.151,.031),Vector3(d,.31,.051),COAL,F.RUBBER)
	k.box(Vector3(.0,.81,.034),Vector3(d,.116,.063),RED,F.ENAMEL)
	k.box(Vector3(.0,3.49,.032),Vector3(d,.082,.067),RED,F.ENAMEL)
	k.box(Vector3(.0,h-.266,.011),Vector3(d,.522,.147),COAL,F.RIB)
	k.pop()
	# Rear of the airlock faces the archive. Keep a crisp silhouette when
	# seen from the outer patrol lane or in the security camera's view.
	k.push(-Z*(d*.5-.061),PI)
	k.face(Vector3(.0,1.982,.013),X*(w-.235),Y*3.67,FRAME,F.GRILLE)
	k.push(Vector3(.0,1.91,.024));_screen(w-1.23,1.63,true,5);k.pop()
	k.face(Vector3(.0,3.85,.028),X*(w-.28),Y*.281,SHELL,F.ENAMEL)
	k.face(Vector3(.0,.618,.038),X*(w-.273),Y*.077,RED,F.FAIR)
	for a:float in [-1.,1.]:
		k.box(X*(w*.5-.43)*a+Y*2.027,Vector3(.226,4.047,.092),COAL)
		k.face(X*(w*.5-.43)*a+Y*2.+Z*.057,X*.093,Y*1.826,SHELL,F.LIT)
	k.pop()

func _clean_lane()->void:
	# A high key strip and two hollow sterile rinse arches open into space.
	k.layer=k.background
	k.box(Vector3(0.,4.91,.71),Vector3(29.35,.4,11.71),FRAME,F.TILE)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*3.32,4.31,.53),Vector3(1.767,.67,11.13),NICKEL,F.RIB)
		k.box(Vector3(s*2.76,3.927,.49),Vector3(.32,.132,11.17),SEAL)
		k.face(Vector3(s*2.76,3.86,.53),X*.161,Z*10.94,MILK,F.LIT)
		k.box(Vector3(s*3.82,4.03,.51),Vector3(.393,.651,11.18),SHELL)
		k.tube(Vector3(s*1.66,4.3,6.),Vector3(s*1.66,4.3,-5.12),.099,RED,10,F.ENAMEL)
		k.tube(Vector3(s*1.39,4.4,6.),Vector3(s*1.39,4.4,-5.12),.072,PANEL,10,F.INOX)
	for i in 5:
		var z:float=4.726-i*2.177
		k.box(Vector3(.0,4.003,z),Vector3(6.58,.423,.203),SHELL,F.ENAMEL)
		k.face(Vector3(.0,3.787,z),X*2.73,Z*.164,MILK,F.LIT)
		k.face(Vector3(.0,3.876,z+.106),X*2.7,Y*.061,"d1d6c9",F.LIT)
		if i%2==0:k.halo(Vector3(.0,3.62,z),MILK,1.55)
		for s:float in [-1.,1.]:
			k.beam(Vector3(s*3.04,3.85,z),Vector3(s*4.08,3.057,z),.113,.139,SEAL)
			k.beam(Vector3(s*3.13,3.83,z+.082),Vector3(s*4.09,3.10,z+.082),.067,.081,LINEN)
	k.push(Vector3(.0,.0,-4.7))
	k.box(Y*4.42,Vector3(10.56,1.062,.67),COAL,F.TILE)
	k.box(Y*3.89,Vector3(8.278,.139,.684),SHELL)
	k.face(Vector3(.0,4.383,.339),X*7.83,Y*.709,FRAME,F.GRILLE)
	k.push(Vector3(.0,4.252,.349));_plate("生物防护",1.66,true);k.pop()
	for s:float in [-1.,1.]:
		for j in 4:k.face(Vector3(s*(1.17+j*.297),4.253,.347),X*.142,Y*.082,MILK if j else LED,F.LIT)
	k.pop()
	k.layer=k.structure

# Low sample carriers have lock levers, colour-coded caps and a perforated
# air return integrated into the side of the aluminium tray.
func _hood(w:float,d:float,h:float)->void:
	k.box(Y*.087,Vector3(w-.172,.174,d-.162),COAL,F.RUBBER)
	k.box(Y*(h-.135),Vector3(w-.054,.115,d-.038),WINE,F.ENAMEL,.032)
	k.box(Y*(h-.045),Vector3(w,.09,d),ZINC,F.INOX,.026)
	k.face(Y*(h+.003),X*(w-.13),-Z*(d-.18),FRAME,F.GRILLE)
	k.face(Y*(h+.004),X*(w-.267),-Z*(d-.311),NICKEL,F.ENAMEL)
	for sign_x:float in [-1.,1.]:
		k.face(X*(w*.5-.065)*sign_x+Y*(h*.47),-Z*sign_x*(d-.22),Y*(h-.39),FRAME,F.GRILLE)
		k.face(X*(w*.5-.062)*sign_x+Y*(h*.47),-Z*sign_x*(d-.36),Y*.122,PANEL,F.ENAMEL)
		k.push(Z*(d*.5-.055)*sign_x,0. if sign_x>0. else PI)
		for i in 3:
			var c:=X*(i-1)*(w-.34)/3.+Y*(h*.49)
			k.face(c+Z*.007,X*((w-.37)/3.-.042),Y*.523,FRAME,F.RUBBER)
			k.face(c+Z*.012,X*((w-.37)/3.-.083),Y*.487,LINEN,F.ENAMEL)
			k.face(c+Z*.017+Y*.091,X*(w-.51)*.184,Y*.109,NICKEL)
			k.face(c+Z*.021+Y*.102,X*(w-.51)*.148,Y*.033,SEAL)
			k.layer=k.fine
			k.box(c+Z*.026+Y*.091,Vector3((w-.51)*.124,.039,.072),ZINC,F.INOX)
			k.face(c+Z*.019-Y*.117,X*.128,Y*.053,WINE)
			for j in 4:k.face(c+Z*.025-Y*.114+X*(j-1)*.021,X*.009,Y*.026,PALE)
			k.layer=k.structure
		for s:float in [-1.,1.]:
			k.box(Vector3(s*(w*.5-.101),h-.293,.018),Vector3(.090,.416,.059),FRAME,F.RUBBER)
			k.face(Vector3(s*(w*.5-.101),h-.175,.049),X*.059,Y*.124,LED if s<0. else SIGNAL,F.LIT)
		k.pop()
	k.layer=k.fine
	for i in 3:
		var x:float=(i-1)*w*.251
		k.face(Vector3(x,h+.007,.0),X*(w*.217),Z*(-d*.487),SHELL,F.ENAMEL)
		for j in 2:k.face(Vector3(x-.17+j*.09,h+.01,-.037),X*.051,-Z*(d*.19),SLATE if j else RED)
	k.layer=k.structure

# Someone left the intake bench mid-transfer. One of the four recesses
# in the ampoule tray is empty. Accessories share the optional detail mesh.
func _intake()->void:
	k.layer=k.fine
	k.push(Vector3(1.68,1.181,-.23))
	# A folded sterile cloth hangs over one edge of the worktop.
	k.face(Vector3(.829,.004,.19),X*.754,-Z*.855,"5b756f",F.FAIR)
	k.face(Vector3(.829,-.108,.617),X*.754,Y*.232,"506963",F.FAIR)
	for s:float in [-1.,1.]:
		k.face(Vector3(.829+s*.328,.006,.19),X*.019,-Z*.855,"abbcb1",F.FAIR)
		k.face(Vector3(.829+s*.328,-.108,.62),X*.019,Y*.232,"abbcb1",F.FAIR)
	k.push(Vector3(.825,.007,.129),-.196)
	k.box(Y*.024,Vector3(.596,.048,.362),ZINC,F.INOX,.018)
	k.face(Y*.025+Z*.183,X*.352,Y*.021,WINE)
	k.face(Y*.049,X*.564,-Z*.332,FRAME,F.RUBBER)
	for i in 4:
		var c:=X*(i-1.5)*.133
		k.face(c+Y*.052,X*.095,-Z*.286,SEAL,F.RUBBER)
		if i==2:continue
		var p:=c+Y*.072
		k.tube(p-Z*.081,p+Z*.127,.036,GLASS,8,F.GLASS)
		k.tube(p-Z*.119,p-Z*.078,.024,ZINC,8,F.INOX)
		k.tube(p-Z*.139,p-Z*.101,.036,RED,8,F.ENAMEL)
		k.tube(p-Z*.014,p+Z*.077,.038,LINEN,8,F.FAIR)
		k.face(p+Y*.039+Z*.028,X*.039,-Z*.034,COAL,F.GRILLE)
	k.pop()
	preload("res://world/service.gd").files(k,Vector3(-.213,.009,.189),.14)
	# The loose security strap curls off the clipboard.
	var strap:=Vector3(-.39,.018,.208)
	k.beam(strap,strap+Vector3(-.223,.004,.104),.033,.007,WINE,F.FAIR)
	k.beam(strap+Vector3(-.223,.004,.104),strap+Vector3(-.45,.002,-.028),.033,.007,RED,F.FAIR)
	k.push(strap+Vector3(-.56,.004,-.081),-.45)
	k.box(ORIGIN,Vector3(.204,.012,.128),COAL,F.RUBBER)
	k.face(Y*.007,X*.188,-Z*.114,LINEN)
	k.face(Y*.009-Z*.043,X*.188,-Z*.027,RED)
	k.face(Y*.009-X*.053+Z*.014,X*.064,-Z*.066,FRAME,F.GRILLE)
	k.face(Y*.009+X*.041+Z*.014,X*.074,-Z*.045,SLATE,F.RIB)
	k.pop()
	k.pop()
	# Packed specimen cassettes staged for collection by the carousel.
	for pos:Vector3 in [Vector3(-1.15,1.172,-11.45),Vector3(5.997,1.092,-18.964)]:
		k.push(pos,-.122 if pos.x<.0 else .253)
		k.box(Y*.058,Vector3(.678,.116,.395),FRAME,F.ENAMEL,.016)
		k.box(Y*.107,Vector3(.683,.023,.401),NICKEL,F.INOX)
		k.face(Y*.121,X*.498,-Z*.275,COAL,F.GRILLE)
		k.face(Y*.124,X*.228,-Z*.103,LINEN)
		k.face(Y*.126,X*.185,-Z*.085,SLATE,F.RIB)
		for s:float in [-1.,1.]:
			k.box(X*.262*s+Y*.062,Vector3(.045,.138,.409),RED,F.RUBBER)
			k.box(X*.262*s+Y*.065+Z*.21,Vector3(.069,.042,.019),ZINC,F.INOX)
		k.pop()
	for z:float in [-4.995,2.914]:
		k.face(Vector3(.121,.014,z),X*8.091,-Z*.294,FRAME,F.GRILLE)
		for s:float in [-1.,1.]:
			k.face(Vector3(.121,.016,z+s*.147),X*8.091,-Z*.026,NICKEL,F.INOX)
	k.layer=k.structure

# Insulated specimen cassettes in a modular front-loading archive.
func _cabinet(width:float,rows:int,count:int,trim:String,serial:int)->void:
	var dx:=width/count
	var dy:=2.33/rows
	k.face(Y*1.533,X*width,Y*2.49,COAL,F.RUBBER)
	for i in count:
		var x:float=(i+.5)*dx-width*.5
		for j in rows:
			var y:float=.351+(j+.5)*dy
			var tone:=PANEL if (i*11+j*7+serial)%13<5 else SHELL
			if j==0:tone=SLATE
			var size:=Vector2(dx-.042,dy-.047)
			k.face(Vector3(x,y,.014),X*size.x,Y*size.y,tone,F.ENAMEL)
			k.face(Vector3(x,y+.011,.016),X*(size.x-.056),Y*(size.y-.072),NICKEL if j==0 else LINEN,F.ENAMEL)
			var spot:=Vector3(x-dx*.343,y+dy*.166,.02)
			k.face(spot,X*.081,Y*.07,trim if (i+j)%3 else FRAME)
			var code:=Vector3(x,y-.052,.018)
			k.face(code,X*(dx*.449),Y*.127,COAL,F.RUBBER)
			k.face(code+Y*.038+Z*.002,X*(dx*.41),Y*.031,ZINC,F.INOX)
			if (i+j+serial)%4==0:k.face(spot+Y*.006+Z*.002,X*.045,Y*.016,SIGNAL,F.LIT)
			k.layer=k.fine
			for n in 3:k.face(spot+X*(.126+n*.041)+Z*.002,X*.023,Y*(.041 if n else .03),FRAME)
			# A bent pull projects from the rubber recess. Its ends and
			# the return behind the door front are below pixel resolution.
			k.face(code+Z*.068,X*(dx*.37),Y*.047,SLATE,F.ENAMEL)
			k.face(code+Y*.023+Z*.034,X*(dx*.37),-Z*.069,NICKEL,F.INOX)
			k.face(code+Z*.071,X*(dx*.299),Y*.018,NICKEL,F.INOX)
			k.layer=k.structure
		k.face(Vector3(x,2.643,.026),X*(dx-.17),Y*.049,NICKEL,F.GRILLE)
	for s:float in [-1.,1.]:k.box(X*(width*.5+.062)*s+Y*1.54,Vector3(.092,2.51,.114),FRAME,F.INOX)

func _stack(w:float,d:float,h:float,s:float)->void:
	k.box(Y*.115,Vector3(w,.23,d-.07),SEAL,F.RUBBER,.024)
	k.box(Y*(h-.138),Vector3(w,.276,d),NICKEL,F.INOX,.055)
	for a:float in [-1.,1.]:
		k.push(X*(w*.5-.082)*a,LO*a)
		var bays:=3 if d>7. else 2
		var dx:=d/bays
		for j in bays:
			k.push(X*((j+.5)*dx-d*.5))
			if a*s<0. or j==0:
				_cabinet(dx-.27,4,3,RED if j%2 else SLATE,j)
			else:
				k.box(Y*1.57+Z*.02,Vector3(dx-.163,2.527,.068),PANEL,F.TILE)
				k.face(Y*1.67+Z*.057,X*(dx-.336),Y*1.973,FRAME,F.GRILLE)
				k.face(Y*1.67+Z*.058,X*.219,Y*2.133,NICKEL,F.RIB)
				k.text("B"+str(j) if j==1 else "P4",Vector3(dx*.25,1.48,.063),.25,PALE,.56)
				for q:float in [-1.,1.]:
					k.box(X*q*(dx*.5-.235)+Y*1.57+Z*.035,Vector3(.134,2.55,.074),SHELL)
				k.face(Vector3(.0,1.001,.061),X*(dx-.422),Y*.09,RED,F.ENAMEL)
			k.box(Y*3.05,Vector3(dx-.077,.438,.125),COAL,F.GRILLE)
			k.face(Y*3.189+Z*.067,X*(dx-.42),Y*.075,PALE,F.LIT)
			k.face(Y*2.839+Z*.014,X*(dx-.158),Y*.092,WINE,F.ENAMEL)
			k.pop()
		k.pop()
		k.push(Z*(d*.5-.058)*a,.0 if a>0. else PI)
		k.box(Y*1.823,Vector3(w-.061,3.16,.083),SHELL,F.ENAMEL,.029)
		k.face(Y*1.769+Z*.044,X*(w-.224),Y*2.838,SLATE,F.GRILLE)
		k.face(Y*1.728+Z*.046,X*(w-.231),Y*.966,COAL)
		k.text("A" if s<0. else "B",Y*1.891+Z*.052,.48,MILK,.662)
		k.face(Y*1.342+Z*.051,X*(w-.246),Y*.104,RED)
		k.text("12-18",Y*1.506+Z*.055,.095,SHELL,.658)
		k.pop()
	# Overhead guide, supported at the ends by return-air columns.
	for z:float in [d*.5-.186,-d*.5+.186]:
		k.box(Vector3(.174*s,4.079,z),Vector3(.68,1.35,.29),FRAME,F.INOX)
		k.face(Vector3(-.17*s,4.046,z),Z*s*.2,Y*.874,NICKEL,F.GRILLE)
	k.box(Vector3(.17*s,4.817,.0),Vector3(.96,.314,d+.36),NICKEL,F.RIB)
	k.box(Vector3(-.25*s,4.617,.0),Vector3(.146,.151,d+.174),RED,F.ENAMEL)
	k.box(Vector3(.434*s,5.46,.0),Vector3(.21,1.001,d-.312),FRAME,F.GLASS)

func _bank(w:float,d:float,h:float,s:float,rear:bool)->void:
	k.box(Y*.13,Vector3(w,.26,d),FRAME,F.RUBBER,.05)
	k.box(Y*(h-.081),Vector3(w,.16,d),NICKEL,F.INOX,.043)
	for side:float in [-1.,1.]:
		k.push(Z*(d*.5-.069)*side,PI if side<0. else .0)
		if side<0. and not rear or side>0. and rear:
			_cabinet(w-.386,4,3,WINE,1 if s<0. else 2)
		else:
			k.push(Y*1.713);_screen(w-.36,1.773,true,2);k.pop()
			k.face(Vector3(.0,.531,.008),X*(w-.38),Y*.42,COAL,F.GRILLE)
			k.face(Vector3(.0,.531,.011),X*1.432,Y*.067,NICKEL,F.INOX)
			k.face(Vector3(.0,2.702,.007),X*(w-.318),Y*.081,COAL)
		k.box(Y*3.236,Vector3(w-.284,.802,.088),COAL,F.ENAMEL)
		k.box(Vector3(-.787,3.224,.042),Vector3(.482,.78,.032),RED,F.ENAMEL)
		var no:int=(2 if rear else 0)+(1 if s<0. else 2)
		k.text("0"+str(no),Vector3(-.814,3.254,.061),.237,MILK,.376)
		k.face(Vector3(.235,3.226,.047),X*1.326,Y*.661,SLATE,F.GRILLE)
		k.face(Vector3(.235,3.381,.05),X*1.047,Y*.052,MILK,F.LIT)
		k.pop()
		k.push(X*(w*.5-.064)*side,LO*side)
		k.face(Y*1.924+Z*.006,X*(d-.22),Y*3.423,FRAME,F.GRILLE)
		k.face(Y*1.928+Z*.012,X*(d-.455),Y*3.28,NICKEL,F.ENAMEL)
		k.face(Y*1.889+Z*.014,X*(d-.59),Y*2.94,COAL,F.GRILLE)
		for i in 4:
			var x:float=.486*(i-1.5)
			k.box(X*x+Y*1.936+Z*.026,Vector3(.373,2.71,.039),PANEL,F.ENAMEL)
			k.face(Vector3(x,.627,.05),X*.352,Y*.083,RED,F.ENAMEL)
			k.face(Vector3(x,1.79,.05),X*.241,Y*1.291,SLATE,F.GLASS)
			k.face(Vector3(x,1.86,.052),X*.038,Y*.935,PALE if i!=2 else LED,F.LIT)
		k.pop()
	k.cylinder(Y*(h+.17),.596,.428,COAL,14,F.INOX)
	k.cylinder(Y*(h+.387),.504,.166,RED,14,F.ENAMEL)
	k.tube(Y*(h+.427),Y*(h+2.511),.384,FRAME,16,F.RIB,false)
	k.cylinder(Y*(h+2.594),.616,.264,NICKEL,14,F.ENAMEL)
	k.cylinder(Y*(h+2.818),.691,.164,PALE,16,F.LIT)
	k.cylinder(Y*(h+3.13),.796,.461,COAL,14,F.GRILLE)
	k.cylinder(Y*(h+4.04),.551,1.44,ZINC,12,F.INOX)
	k.halo(Y*4.16,PALE,1.63)
	for q:float in [-1.,1.]:
		var p:=Vector3(s*.824,h,q*.236)
		k.tube(p,p+Y*2.923,.147,RED if q<0. else SLATE,10,F.ENAMEL,false)
		for dy:float in [.233,1.281,2.779]:
			k.cylinder(p+Y*dy,.177,.116,NICKEL,10,F.INOX)

# The spindle is an octagonal dark core with slots inset between raised
# ceramic piers. A narrow ring of touchscreens sits at operator height.
func _distributor(w:float,d:float,h:float)->void:
	k.box(Y*.145,Vector3(w,.285,d),COAL,F.RUBBER,.077)
	var side:=w*.5
	for j in 4:
		k.push(ORIGIN,LO*j)
		k.push(Z*(side-.082))
		k.box(Y*5.29,Vector3(w-.18,9.96,.08),COAL,F.RIB)
		for s:float in [-1.,1.]:
			k.box(X*s*1.967+Y*5.244,Vector3(.39,10.067,.113),SHELL,F.ENAMEL,.035)
			k.box(X*s*1.735+Y*5.306,Vector3(.109,10.12,.098),SLATE,F.RUBBER)
			k.face(X*s*1.852+Y*5.539+Z*.061,X*.055,Y*8.51,PALE,F.LIT)
			k.face(X*s*1.993+Y*1.391+Z*.063,X*.15,Y*.94,RED,F.ENAMEL)
		if j==0:_pickup_hatch()
		else:
			k.push(Y*1.514+Z*.041);_screen(3.229,1.505,false,3);k.pop()
		k.push(Y*2.693+Z*.045);_plate("样本冷藏",1.419);k.pop()
		k.face(Y*.477+Z*.045,X*3.19,Y*.322,SEAL,F.GRILLE)
		k.box(Y*3.14+Z*.017,Vector3(3.31,.197,.134),ZINC,F.INOX,.036)
		for row in 7:
			var y:=3.735+row*.91
			k.face(Y*y+Z*.046,X*3.15,Y*.843,SEAL,F.GLASS)
			for col in 4:
				var pos:=X*((col-1.5)*.767)+Y*y+Z*.048
				var open:bool=(col+row*11+j*3)%9==0
				k.face(pos,X*.701,Y*.726,RED if open else FRAME,F.ENAMEL)
				k.face(pos+Z*.004,X*.599,Y*.591,WINE if open else COAL,F.GRILLE)
				k.face(pos+Z*.007+Y*.179,X*.433,Y*.053,LED if open else ZINC,F.LIT if open else F.INOX)
				k.face(pos+Z*.009-Y*.109,X*.235,Y*.044,MILK if open else SLATE,F.LIT if open else F.ENAMEL)
			k.face(Y*(y-.402)+Z*.079,X*3.244,Y*.062,NICKEL,F.INOX)
			k.face(Y*(y-.433)+Z*.044,X*3.244,Z*.071,FRAME,F.ENAMEL)
		k.face(Y*9.98+Z*.044,X*3.44,Y*.188,RED,F.ENAMEL)
		k.pop();k.pop()
	# Suspended on a damper above walking headroom.
	for level:float in [3.4,9.933]:
		k.cylinder(Y*level,3.098,.216,COAL,32,F.RUBBER)
		k.cylinder(Y*(level+.124),3.147,.093,ZINC,32,F.INOX)
		_rim(Y*(level-.111),2.996,.093,MILK,F.LIT,48,true)
		for ix in 16:
			k.push(Y*level,TAU*ix/16.)
			k.face(Vector3(.0,.011,3.099),X*.781,Y*.073,RED if ix%4 else MILK,F.LIT)
			k.pop()
	k.cylinder(Y*10.943,3.438,1.403,FRAME,32,F.GRILLE)
	k.cylinder(Y*10.623,3.46,.237,SHELL,32,F.INOX)
	k.cylinder(Y*11.429,3.485,.194,MILK,32,F.LIT)
	k.cylinder(Y*12.47,2.396,2.15,SEAL,32,F.RIB)
	k.cylinder(Y*13.415,3.076,.77,PANEL,28,F.INOX)
	for sector in 4:
		k.push(ORIGIN,LO*sector)
		k.halo(Vector3(.0,3.194,2.799),PALE,1.635)
		_arm(Vector3(.0,8.39,2.31),.0,sector%2==0)
		k.pop()

# A paired linkage, shoulder reduction gear, jaw and flexible supply.
func _arm(base:Vector3,yaw:float,closed:bool)->void:
	k.push(base,yaw)
	var joint:=Vector3(.0,-2.465 if closed else -1.63,1.62)
	var tip:=Vector3(.0,-1.81 if closed else -2.35,3.19 if closed else 3.71)
	var drop:=Vector3(.0,-2.81 if closed else -3.12,tip.z)
	k.box(ORIGIN,Vector3(1.1,1.2,.32),PANEL,F.ENAMEL,.049)
	for p:Vector3 in [ORIGIN,joint,tip]:
		var scale:=.71 if p==tip else 1.
		k.tube(p-X*.527*scale,p+X*.527*scale,.45*scale,COAL,14,F.INOX)
		for s:float in [-1.,1.]:
			k.tube(p+X*(s*.526*scale),p+X*(s*.593*scale),.381*scale,ZINC,16,F.INOX)
			k.tube(p+X*(s*.588*scale),p+X*(s*.61*scale),.281*scale,RED,12,F.ENAMEL)
			k.tube(p+X*(s*.61*scale),p+X*(s*.631*scale),.181*scale,FRAME,10,F.GRILLE)
	for s:float in [-1.,1.]:
		var a:=X*.357*s
		k.beam(a,joint+a,.223,.437,SHELL,F.ENAMEL)
		k.beam(joint+a,tip+a*.71,.194,.36,LINEN,F.ENAMEL)
		k.beam(tip+a*.71,drop+a*.61,.116,.223,NICKEL,F.INOX)
		k.tube(Y*.393+a,joint+Y*.33+a,.082,WINE,8,F.ENAMEL)
		k.tube(joint+Y*.31+a,tip+Y*.346+a*.71,.073,FRAME,8,F.RUBBER)
	k.tube(joint*.761+Y*.22,tip*.572+joint*.428+Y*.132,.143,NICKEL,10,F.INOX)
	k.box(drop,Vector3(.848,.291,.72),FRAME,F.ENAMEL,.028)
	for s:float in [-1.,1.]:
		var q:=X*.324*s+drop
		k.beam(q,q+X*s*.129-Y*.493,.135,.143,SHELL,F.ENAMEL)
		k.beam(q+X*s*.129-Y*.493,q-X*s*.081-Y*.463,.123,.094,COAL,F.RUBBER)
	k.face(drop+Z*.364,X*.536,Y*.064,LED,F.LIT)
	k.layer=k.fine
	var from:=ORIGIN
	for j in 10:
		var t:float=(j+1)*.1
		var p:=joint*t+Y*(.304*sin(TAU*t))+Z*.324*sin(PI*t)
		k.tube(from,p,.074,COAL,7,F.RUBBER,false)
		from=p
	k.layer=k.structure
	k.pop()

# Two passages in a single bank of lead-lined walls. The left channel,
# sized for two people with a trolley, fronts the closed maintenance room.
func _interlock(w:float,d:float,h:float)->void:
	for s:float in [-1.,1.]:
		k.push(Z*(d*.5-.076)*s,.0 if s>0. else PI)
		k.box(Y*.163,Vector3(w-.074,.323,.122),COAL,F.RUBBER)
		k.box(Y*3.83,Vector3(w-.137,.287,.14),NICKEL,F.GRILLE)
		k.box(Y*4.389,Vector3(w-.166,.795,.078),FRAME,F.GRILLE)
		k.face(Y*.572+Z*.012,X*(w-.311),Y*.256,RED,F.ENAMEL)
		k.push(Y*2.232+Z*.012);_screen(w-.316,1.88,s>.0,maxi(1,roundi(w/1.85)));k.pop()
		for sx:float in [-1.,1.]:
			k.box(Vector3((w*.5-.124)*sx,2.16,.023),Vector3(.145,3.79,.077),LINEN,F.ENAMEL)
			k.face(Vector3((w*.5-.122)*sx,2.264,.062),X*.065,Y*1.95,FRAME)
			k.face(Vector3((w*.5-.122)*sx,2.364,.065),X*.036,Y*1.67,SIGNAL,F.LIT)
		k.pop()
		k.push(X*(w*.5-.045)*s,s*LO)
		k.box(Y*1.86,Vector3(d-.327,3.704,.069),FRAME,F.ENAMEL)
		k.face(Y*1.42+Z*.041,X*(d-.435),Y*2.561,SHELL,F.ENAMEL)
		k.face(Y*.59+Z*.046,X*(d-.721),Y*.466,COAL,F.GRILLE)
		k.face(Y*2.129+Z*.043,X*(d-.441),Y*.171,RED,F.ENAMEL)
		k.face(Y*1.89+Z*.048,X*(d-.457),Y*.018,RED)
		for zz:float in [-.68,.68]:
			k.face(Y*1.656+Z*.047+X*zz,X*.158,Y*1.776,FRAME)
			k.face(Y*1.656+Z*.05+X*zz,X*.057,Y*1.615,PALE,F.LIT)
		_eye(Vector3(.0,1.529,.047),.176,SIGNAL)
		k.pop()

func _cab(w:float,d:float,h:float,s:float)->void:
	k.push(X*(-s*(w*.5-.062)),-s*LO)
	k.box(Y*.242,Vector3(d-.07,.481,.105),COAL,F.RUBBER)
	k.face(Y*.813+Z*.008,X*(d-.21),Y*.481,SLATE,F.GRILLE)
	k.push(Y*2.247+Z*.013);_screen(d-.185,2.211,false,4);k.pop()
	k.face(Y*3.696+Z*.035,X*(d-.118),Y*.181,WINE,F.ENAMEL)
	k.box(Y*4.316,Vector3(d-.133,.409,.093),SHELL,F.RIB)
	for i in 3:
		var x:float=(i-1)*d*.305
		k.face(X*x+Z*.019+Y*4.183,X*1.77,Y*.097,PALE,F.LIT)
		k.face(X*x+Z*.037+Y*3.7,X*1.54,Y*.039,"b97864",F.FAIR)
	k.pop()

func _safe(w:float,d:float,h:float)->void:
	k.box(Y*(h-.097),Vector3(w,.194,d),PANEL,F.ENAMEL,.038)
	for s:float in [-1.,1.]:
		k.push(Z*(d*.5-.064)*s,.0 if s>0. else PI)
		for j in 5:
			var x:float=(j-2)*(w-.167)/5.
			k.box(X*x+Y*1.41+Z*.006,Vector3((w-.166)/5.-.037,2.277,.066),SHELL,F.ENAMEL,.022)
			k.face(X*x+Y*1.663+Z*.042,X*.429,Y*.657,COAL,F.RUBBER)
			k.face(X*x+Y*1.697+Z*.044,X*.363,Y*.366,GLASS,F.GLASS)
			k.face(X*x+Y*.577+Z*.042,X*.53,Y*.359,SLATE,F.GRILLE)
			k.face(X*x+Y*2.207+Z*.042,X*.613,Y*.126,RED,F.ENAMEL)
			k.text(str(3+j),Vector3(x,2.213,.046),.081,PALE,.326)
			k.layer=k.fine
			k.box(Vector3(x+.241,1.095,.042),Vector3(.097,.426,.041),COAL)
			k.box(Vector3(x+.241,1.095,.057),Vector3(.045,.345,.02),NICKEL,F.INOX)
			k.face(X*x+Y*1.431+Z*.046,X*.11,Y*.041,SIGNAL,F.LIT)
			k.layer=k.structure
		k.pop()
		k.push(X*s*(w*.5-.043),s*LO)
		k.face(Y*1.399,X*(d-.228),Y*2.185,COAL,F.GRILLE)
		k.face(Y*1.759+Z*.008,X*(d-.237),Y*.253,SHELL)
		k.face(Y*1.423+Z*.01,X*(d-.229),Y*.094,RED,F.ENAMEL)
		k.pop()

func _valve(at:Vector3,s:float)->void:
	k.push(at)
	k.tube(-Y*1.914,Y*2.696,.119,PANEL,12,F.INOX)
	for h:float in [-1.78,2.57]:
		k.cylinder(Y*h,.258,.178,COAL,12,F.INOX)
		k.cylinder(Y*h,.273,.057,RED,12,F.ENAMEL)
	for dy:float in [-1.102,.762,1.514]:
		k.box(Y*dy-Z*.224,Vector3(.67,.086,.492),FRAME,F.INOX)
		k.box(Y*dy-Z*.329,Vector3(.702,.214,.116),COAL,F.GRILLE)
	for j in 3:
		var p:=Y*(j-1)
		k.cylinder(p,.143,.17,COAL,12,F.RUBBER)
		k.cylinder(p+Y*.073,.158,.033,ZINC,12,F.INOX)
	k.tube(ORIGIN,Z*.263,.056,SLATE,8,F.INOX)
	k.ring(Z*.274,.188,.224,RED,28,F.ENAMEL)
	k.ring(Z*.279,.198,.217,LED,24,F.ENAMEL)
	for j in 4:k.beam(Z*.261,Z*.27+X.rotated(Z,j*LO)*.214,.023,.021,WINE,F.ENAMEL)
	k.tube(Z*.256,Z*.304,.079,RED,10,F.ENAMEL)
	k.tube(Z*.304,Z*.321,.035,NICKEL,6,F.INOX)
	k.box(Vector3(.311*s,.386,.125),Vector3(.227,.174,.122),FRAME,F.INOX,.016)
	k.box(Vector3(.17*s,.39,.05),Vector3(.199,.11,.097),NICKEL)
	_eye(Vector3(.311*s,.392,.188),.062,PALE)
	k.pop()

# The entrance to Lab 03 repeats the opposed pistons, hand wheel,
# split numerals and low striping seen in the subsequent close-up.
func _vault()->void:
	k.push(Vector3(DOOR,.0,-DEPTH-.207))
	var cut:float=DEPTH-32.67
	k.layer=k.background
	k.box(Vector3(.0,5.167,3.33),Vector3(27.93,.341,9.58),FRAME,F.TILE)
	for s:float in [-1.,1.]:
		k.tube(Vector3(s*4.012,4.579,-.33),Vector3(s*4.012,4.579,cut),.188,RED,12,F.ENAMEL)
		k.tube(Vector3(s*3.682,4.686,-.33),Vector3(s*3.682,4.686,cut),.113,NICKEL,10,F.INOX)
		k.tube(Vector3(s*3.422,4.652,-.33),Vector3(s*3.422,4.652,cut),.061,COAL,8,F.RUBBER)
		for j in 5:
			var z:=j*1.699+.392
			k.box(Vector3(3.782*s,4.279,z),Vector3(1.154,.078,.192),ZINC)
			k.box(Vector3(3.18*s,4.682,z),Vector3(.079,.728,.166),NICKEL)
			k.box(Vector3(4.38*s,4.682,z),Vector3(.079,.728,.166),NICKEL)
	for j in 3:
		var z:=1.011+2.362*j
		k.box(Vector3(.0,4.568,z),Vector3(5.415,.35,.762),COAL,F.GRILLE)
		k.face(Vector3(.0,4.386,z),X*4.87,Z*.606,MILK,F.LIT)
		k.halo(Vector3(.0,4.236,z),PALE,1.621)
	k.layer=k.structure
	# Each sill has its own light lock. West channel is the quiet shortcut.
	for index in 2:
		var x:=.0 if index==0 else -10.9
		var width:=3.86 if index==0 else 2.88
		k.push(Vector3(x,.0,cut+.207))
		k.box(Y*4.508,Vector3(width+.154,1.965,2.404),FRAME,F.GRILLE)
		k.box(Y*3.536,Vector3(width-.094,.268,2.313),SHELL,F.TILE)
		k.face(Y*3.398,X*(width-.447),Z*.763,MILK,F.LIT)
		k.halo(Y*3.236,PALE,1.566)
		for s:float in [-1.,1.]:
			k.push(Z*1.188*s,.0 if s>0. else PI)
			k.box(Y*3.611,Vector3(width+.279,.423,.215),COAL,F.ENAMEL,.041)
			k.face(Vector3(.0,3.486,.111),X*(width-.23),Y*.052,RED,F.ENAMEL)
			for q:float in [-1.,1.]:
				k.face(Vector3(q*(width*.5-.41),3.656,.115),X*.411,Y*.051,PALE,F.LIT)
				k.beam(Vector3(q*(width*.5-.065),3.093,.0),Vector3(q*(width*.5-.501),3.582,.0),.238,.254,NICKEL,F.INOX)
			k.text("03" if index==0 else "R2",Vector3(.0,3.697,.123),.196,PALE,.621,.0,true)
			k.pop()
		for j in 3:
			k.face(Vector3(.0,.013,.38*(j-1)),X*(width-.19),-Z*.241,FRAME,F.GRILLE)
		k.pop()
	k.box(Vector3(-DOOR,6.439,cut+.207),Vector3(29.515,1.89,2.483),COAL,F.RIB)
	k.box(Vector3(-DOOR,7.419,cut+.207),Vector3(29.514,.279,2.974),NICKEL,F.INOX)
	k.push(Vector3(.0,6.332,cut+1.467))
	k.box(ORIGIN,Vector3(6.683,1.539,.109),FRAME,F.ENAMEL)
	k.face(Vector3(.0,-.61,.06),X*6.313,Y*.097,RED,F.FAIR)
	# The security seal is seen first in the reading hall. Keep the ID
	# on the actual door, where it belongs to the reader interaction.
	k.face(Z*.059,X*2.563,Y*.906,COAL,F.GRILLE)
	k.text("气密检验",Z*.068,.322,LINEN,1.959,.0,true)
	for s:float in [-1.,1.]:
		for i in 5:k.face(X*s*(1.66+i*.22)+Z*.064,X*.109,Y*(.75-i*.106),PANEL,F.INOX)
	k.pop()
	k.push(Vector3(-DOOR,7.633,cut+1.458))
	k.layer=k.background
	Bay.interior(k,26.167,3.328,5.168,FRAME,COAL)
	Bay.sash(k,26.167,3.328,12,NICKEL,SLATE)
	for j in 6:
		var x:=4.312*(j-2.5)
		k.face(Vector3(x,1.712,-5.146),X*4.147,Y*2.896,"8a9089" if j%3 else "a89c98",F.LIT)
		k.face(Vector3(x,1.971,-5.135),X*4.139,Y*.191,COAL,F.ENAMEL)
		k.box(Vector3(x,.867,-2.161),Vector3(3.857,1.729,1.483),SLATE,F.RIB)
		k.face(Vector3(x,1.154,-1.409),X*3.611,Y*.137,WINE,F.PAINT)
		Bay.strip(k,Vector3(x,3.136,-2.384),3.241,"c4d4cb")
	k.layer=k.structure
	k.pop()
	k.box(Vector3(-DOOR,12.667,cut+1.314),Vector3(29.532,3.36,.129),COAL,F.GRILLE)
	k.box(Vector3(-DOOR,11.56,cut+1.478),Vector3(29.486,.413,.411),PANEL,F.ENAMEL)
	# Closed, ten-ton inner door. The keypad is part of Access, not a decal.
	k.box(Vector3(-DOOR,2.319,-.968),Vector3(29.3,5.646,.267),SLATE,F.TILE)
	for s:float in [-1.,1.]:
		var width:=2.35 if s>.0 else 7.68
		for j in (1 if s>.0 else 3):
			var at:=Vector3((5.277+j*2.351)*s,.0,-.796)
			k.box(at+Y*2.373,Vector3(2.217,4.628,.084),PANEL,F.ENAMEL,.027)
			k.face(at+Y*2.343+Z*.049,X*2.044,Y*4.308,FRAME,F.GRILLE)
			k.face(at+Y*2.353+Z*.056,X*1.894,Y*2.633,COAL,F.RUBBER)
			k.face(at+Y*2.334+Z*.072,X*1.781,Y*2.449,SLATE,F.ENAMEL)
			k.face(at+Y*2.631+Z*.081,X*1.349,Y*1.51,FRAME,F.GRILLE)
			k.face(at+Y*1.523+Z*.086,X*1.412,Y*.147,RED,F.ENAMEL)
			k.face(at+Y*3.671+Z*.054,X*1.276,Y*.073,MILK,F.LIT)
			k.face(at+Y*1.199+Z*.089,X*1.323,Y*.057,NICKEL,F.INOX)
			k.face(at+Y*1.832+Z*.085,X*1.672,Y*.136,COAL,F.RIB)
			k.face(at+Y*2.631+Z*.094,X*.621,Y*.211,PANEL,F.ENAMEL)
			k.text("R" if s<0. else "B",at+Y*2.621+Z*.097,.161,COAL,.548)
			for i in 4:k.face(at+Vector3((i-1.5)*.154,1.755,.099),X*.11,Y*.047,SIGNAL if i==1 else WINE,F.LIT)
		k.box(Vector3((4.191+width*.5)*s,.311,-.622),Vector3(width,.518,.418),FRAME,F.RIB)
		k.box(Vector3(3.44*s,2.293,-.716),Vector3(.79,4.45,.211),SEAL,F.GRILLE)
		k.box(Vector3(3.431*s,.403,-.479),Vector3(.68,.781,.323),FRAME,F.ENAMEL)
		k.face(Vector3(3.428*s,.417,-.311),X*.59,Y*.356,NICKEL,F.GRILLE)
		k.face(Vector3(3.438*s,3.681,-.602),X*.546,Y*.112,MILK,F.LIT)
	k.box(Vector3(.0,2.113,-.198),Vector3(6.029,4.261,.392),COAL,F.ENAMEL,.108)
	k.box(Vector3(.0,1.925,.026),Vector3(4.917,3.813,.107),SEAL,F.RUBBER,.046)
	k.box(Vector3(.0,1.925,.083),Vector3(4.668,3.623,.049),"49535a",F.ENAMEL,.019)
	for s:float in [-1.,1.]:
		k.push(X*s*1.135)
		k.box(Vector3(.0,1.929,.118),Vector3(2.224,3.548,.036),FRAME,F.ENAMEL)
		k.face(Vector3(.0,1.854,.139),X*2.09,Y*.806,"586269",F.ENAMEL)
		k.text("0" if s<0. else "3",Vector3(.393*s,1.871,.146),.617,LINEN,.612)
		k.face(Vector3(.37*s,1.461,.146),X*.717,Y*.072,SEAL,F.RUBBER)
		for iy:float in [.481,.953,2.891,3.368]:
			k.box(Vector3(.0,iy,.176),Vector3(2.231,.345,.091),COAL,F.RUBBER,.023)
			k.box(Vector3(.0,iy,.208),Vector3(1.971,.294,.083),NICKEL,F.INOX,.019)
			k.face(Vector3(.0,iy,.252),X*1.793,Y*.227,FRAME,F.ENAMEL)
			k.tube(Vector3(.42*s,iy,.271),Vector3(-1.167*s,iy,.271),.057,ZINC,12,F.INOX)
			k.tube(Vector3(.54*s,iy,.271),Vector3(-.318*s,iy,.271),.129,COAL,12,F.INOX)
			k.tube(Vector3(-.439*s,iy,.27),Vector3(-.315*s,iy,.27),.144,NICKEL,12,F.INOX)
			k.tube(Vector3(-.404*s,iy,.27),Vector3(-.381*s,iy,.27),.153,RED,12,F.ENAMEL)
			k.box(Vector3(-.679*s,iy,.193),Vector3(.229,.374,.227),FRAME,F.INOX,.025)
			k.box(Vector3(-.677*s,iy,.317),Vector3(.067,.219,.021),ZINC,F.INOX)
			k.face(Vector3(.841*s,iy,.252),X*.25,Y*.097,ZINC,F.CAUTION)
		k.pop()
		k.box(Vector3(s*2.537,2.0,.051),Vector3(.281,3.919,.176),NICKEL,F.INOX,.035)
		k.box(Vector3(s*2.567,1.963,.138),Vector3(.16,2.822,.101),COAL,F.RUBBER,.013)
		k.face(Vector3(s*2.567,1.936,.193),X*.063,Y*2.472,"ecab64",F.LIT)
		k.box(Vector3(s*2.155,1.93,.135),Vector3(.135,2.807,.098),SEAL,F.RUBBER)
		for dy:float in [.87,1.55,2.31,2.919]:
			k.box(Vector3(s*2.157,dy,.15),Vector3(.149,.291,.153),SLATE,F.INOX,.019)
			k.face(Vector3(s*2.157,dy,.231),X*.134,Y*.068,"efd393",F.LIT)
			k.face(Vector3(s*2.157,dy-.103,.231),X*.127,Y*.042,FRAME)
		k.beam(Vector3(s*1.811,3.902,.051),Vector3(s*2.478,3.234,.051),.149,.228,NICKEL,F.INOX)
		_valve(Vector3(3.863*s,1.874,-.426),s)
		# Strip in the floor at the edge of the two expansion joints.
		k.face(Vector3(2.249*s,.013,3.352),X*.066,-Z*6.18,FRAME)
		k.face(Vector3(2.368*s,.014,3.367),X*.086,-Z*6.24,PANEL,F.CAUTION)
	var axis:=Y*1.913
	k.tube(axis+Z*.142,axis+Z*.243,.875,COAL,48,F.INOX)
	k.ring(axis+Z*.245,.811,.869,ZINC,48,F.INOX)
	k.ring(axis+Z*.246,.704,.799,FRAME,48,F.ENAMEL)
	k.ring(axis+Z*.249,.659,.688,"ffbb7a",48,F.LIT)
	k.ring(axis+Z*.245,.293,.643,SEAL,48,F.RUBBER)
	for i in 24:
		k.orient(axis+Z*.253,Basis(Z,TAU*i/24.))
		k.face(Y*.485,X*.079,Y*.332,NICKEL,F.INOX)
		k.face(Y*.389+Z*.006,X*.041,Y*.158,FRAME)
		if i%2==0:
			k.tube(Vector3(.0,.747,.0),Vector3(.0,.747,.036),.035,COAL,6,F.RUBBER)
			k.ring(Vector3(.0,.747,.042),.016,.03,PANEL,7,F.INOX)
		k.pop()
	k.tube(axis+Z*.249,axis+Z*.312,.338,ZINC,26,F.INOX)
	k.ring(axis+Z*.314,.187,.305,SEAL,28,F.RUBBER)
	k.ring(axis+Z*.317,.127,.233,"eb9c57",28,F.LIT)
	k.ring(axis+Z*.316,.101,.134,NICKEL,24,F.INOX)
	k.tube(axis+Z*.289,axis+Z*.358,.108,COAL,24,F.RUBBER)
	k.box(Y*4.01+Z*.023,Vector3(4.933,.312,.188),NICKEL,F.INOX,.033)
	k.face(Vector3(.0,4.011,.119),X*4.47,Y*.127,MILK,F.LIT)
	k.halo(Y*3.902+Z*.457,PALE,1.334)
	k.pop()

# Multi-storey service corridor around the drum. All large elements here
# are clear of the navigation footprint, leaving the four shutter approaches.
func _wall_segment(start:float,end:float,n:int,wing:float=.0)->void:
	if end-start<.12:return
	var w:=end-start
	k.push(X*((start+end)*.5))
	if wing!=.0:
		k.face(Vector3(.0,.492,.079),X*w,Y*.984,PANEL,F.TILE)
		k.face(Vector3(.0,3.829,.079),X*w,Y*.642,PANEL,F.TILE)
		_processing_wing(w,wing<.0)
	else:k.box(Vector3(.0,2.071,-.04),Vector3(w,4.146,.237),PANEL,F.TILE)
	k.box(Y*.246+Z*.105,Vector3(w,.492,.174),FRAME,F.RUBBER)
	k.box(Y*.663+Z*.094,Vector3(w,.171,.123),WINE,F.ENAMEL)
	k.box(Y*3.918+Z*.171,Vector3(w,.471,.221),COAL,F.GRILLE)
	if wing!=.0:
		k.pop()
		return
	var bays:=maxi(1,roundi(w/2.62))
	var size:=w/bays
	for j in bays:
		var x:float=(j+.5)*size-w*.5
		var pos:=X*x+Y*2.135+Z*.099
		k.push(pos)
		if (j+n)%4==0 and size>1.557:
			k.face(ORIGIN,X*(size-.34),Y*2.446,FRAME,F.RUBBER)
			k.face(Z*.007,X*(size-.422),Y*2.277,SHELL,F.ENAMEL)
			k.face(Z*.014+Y*.177,X*(size-.55),Y*1.419,COAL,F.GRILLE)
			k.face(Z*.022+Y*.181,X*.444,Y*.76,SLATE,F.ENAMEL)
			_eye(Y*.174+Z*.027,.186,SIGNAL)
			k.face(Vector3(.0,-.942,.016),X*(size-.563),Y*.078,RED,F.ENAMEL)
			k.face(Vector3(.0,-.73,.018),X*(size-.58),Y*.236,NICKEL,F.GRILLE)
		elif size>.68:
			k.push(ORIGIN);_screen(size-.156,2.336,n%2==0,1);k.pop()
			k.face(Vector3(.0,-.756,.023),X*(size-.237),Y*.353,FRAME,F.GRILLE)
			k.face(Vector3(.0,.791,.023),X*(size-.29),Y*.057,SLATE)
			k.face(Vector3(.0,.894,.023),X*(size-.29),Y*.019,PANEL)
		k.pop()
		k.box(X*(x-size*.5+.056)+Y*2.078+Z*.137,Vector3(.109,3.998,.159),ZINC,F.INOX)
		if size>1.04:
			k.face(Vector3(x,3.629,.096),X*(size-.74),Y*.116,LINEN,F.ENAMEL)
			k.face(Vector3(x,3.632,.103),X*(size-.848),Y*.053,PALE,F.LIT)
	k.pop()

func _shell()->void:
	k.layer=k.background
	# The roof never cuts off a view of the raised crown.
	k.box(Vector3(.0,HEIGHT+.267,-16.574),Vector3(31.9,.534,54.84),SEAL,F.GRILLE)
	if k.arrival==10:
		for s:float in [-1.,1.]:
			k.box(Vector3(s*8.6305,6.916,9.816),Vector3(14.581,14.,.42),FRAME,F.TILE)
		k.box(Vector3(.0,8.528,9.816),Vector3(2.68,10.776,.42),FRAME,F.TILE)
	else:k.box(Vector3(.0,6.916,9.816),Vector3(31.842,14.,.42),FRAME,F.TILE)
	k.box(Vector3(.0,7.326,-42.07),Vector3(31.822,14.678,.25),FRAME,F.RIB)
	var span:=HALF+1.284
	for s:float in [-1.,1.]:
		k.push(X*(span+.071)*s+Z*(-15.857),-s*LO)
		var side_index:=0 if s<0. else 1
		var a:float=(PORTS[side_index]+15.857)*s
		var b:float=(PORTS[side_index+2]+15.857)*s
		var cut:=Rect2(minf(a,b)+1.531,.984,absf(a-b)-3.062,2.524)
		Bay.reveal(k,53.21,-.438,13.932,.054,cut,FRAME,F.TILE)
		_wall_segment(-24.66,minf(a,b)-1.531,1)
		_wall_segment(cut.position.x,cut.end.x,0,s)
		_wall_segment(maxf(a,b)+1.531,21.73,2)
		for mark:float in [a,b]:
			k.push(X*mark)
			k.box(Y*3.99+Z*.239,Vector3(3.097,.554,.669),COAL,F.GRILLE)
			k.face(Y*3.972+Z*.578,X*2.988,Y*.146,WINE,F.ENAMEL)
			for sx:float in [-1.,1.]:
				k.box(X*(sx*1.504)+Y*2.155+Z*.324,Vector3(.236,4.267,.55),FRAME,F.INOX)
				k.face(Vector3(sx*1.476,2.21,.611),X*.097,Y*2.55,NICKEL,F.GRILLE)
			k.pop()
		k.box(Vector3(.0,5.012,.763),Vector3(47.21,.287,1.833),COAL,F.RIB)
		k.box(Vector3(.0,5.184,1.64),Vector3(47.542,.12,.109),NICKEL,F.INOX)
		k.box(Vector3(.0,5.729,1.619),Vector3(47.511,.994,.031),GLASS,F.GLASS)
		k.box(Vector3(.0,6.263,1.625),Vector3(47.571,.097,.129),SHELL,F.ENAMEL)
		k.box(Vector3(.0,6.114,1.652),Vector3(47.511,.068,.048),RED,F.ENAMEL)
		for j in 16:
			var p:=Vector3((j-7.5)*2.966,.0,.097)
			k.push(p)
			k.face(Vector3(.0,7.479,.043),X*2.771,Y*4.22,COAL,F.RUBBER)
			k.face(Vector3(.0,8.197,.061),X*2.598,Y*2.327,"51585b" if j%3 else "404647",F.GLASS)
			k.face(Vector3(.0,9.113,.067),X*2.087,Y*.086,ZINC if j%5==0 else FRAME,F.LIT if j%5==0 else F.INOX)
			k.face(Vector3(.0,6.148,.061),X*2.615,Y*1.412,SLATE,F.GRILLE)
			k.face(Vector3(.0,9.772,.069),X*2.721,Y*.221,RED,F.ENAMEL)
			k.box(Vector3(-1.436,7.82,.172),Vector3(.101,6.031,.215),ZINC,F.INOX)
			k.box(Vector3(.0,5.792,1.541),Vector3(.092,1.19,.094),PANEL,F.INOX)
			if j%2:
				for sx:float in [-1.,1.]:
					k.box(Vector3(.79*sx,4.618,1.033),Vector3(.063,.529,.143),FRAME,F.INOX)
				k.box(Vector3(.0,4.268,1.033),Vector3(2.046,.227,.645),SEAL,F.RUBBER)
				k.face(Vector3(.0,4.177,1.364),X*1.856,Y*.056,MILK,F.LIT)
				k.face(Vector3(.0,4.149,1.073),X*1.74,Z*.373,MILK,F.LIT)
				k.halo(Vector3(.0,4.024,1.088),MILK,1.247)
			k.pop()
		k.pop()
	k.push(Vector3(.0,.0,9.431),PI)
	if k.arrival==10:k.entry_wall(11.272,4.16,PANEL)
	else:_wall_segment(-5.636,5.636,0)
	k.box(Vector3(.0,7.378,.072),Vector3(29.431,6.637,.142),PANEL,F.TILE)
	k.box(Vector3(.0,4.63,.173),Vector3(28.977,.856,.596),COAL,F.RIB)
	k.box(Vector3(.0,9.656,.428),Vector3(29.964,.266,1.088),FRAME,F.INOX)
	k.push(Y*6.986+Z*.186);_screen(26.003,3.643,false,12);k.pop()
	k.pop()
	# Raised facade of the incoming filter block, returning against the dome.
	k.push(Vector3(.0,.0,-4.721),PI)
	k.box(Y*7.516,Vector3(29.476,5.062,.64),FRAME,F.TILE)
	k.push(Y*7.559+Z*.337);_screen(26.846,3.79,false,13);k.pop()
	k.box(Y*5.366+Z*.333,Vector3(29.646,.311,.412),ZINC,F.ENAMEL)
	for i in 9:
		var x:float=(i-4)*3.23
		k.face(X*x+Y*5.375+Z*.548,X*2.131,Y*.096,MILK,F.LIT)
		if i%3==1:k.halo(Vector3(x,5.166,.685),PALE,1.379)
	k.pop()
	for s:float in [-1.,1.]:
		k.box(Vector3(s*10.712,4.956,-3.919),Vector3(7.984,.607,1.716),FRAME,F.TILE)
	k.layer=k.structure

# Folded aluminium petals rise from a ring beam. Each arch casts a separate
# bar across the archive, leaving a circle of indirect light on the drum.
func _iris()->void:
	k.push(HUB)
	k.layer=k.background
	for i in 32:
		var a:=i*TAU/32.
		var b:=(i+1)*TAU/32.
		var inner_a:=Y*12.773+X.rotated(Y,a)*3.165
		var inner_b:=Y*12.773+X.rotated(Y,b)*3.165
		var outer_a:=Y*8.966+X.rotated(Y,a)*11.99
		var outer_b:=Y*8.966+X.rotated(Y,b)*11.99
		var cross:Vector3=(inner_b-inner_a).cross(outer_a-inner_a).normalized()
		k.quad(HUB+inner_a,HUB+inner_b,HUB+outer_b,HUB+outer_a,cross,k.shade(FRAME if i%2 else SLATE,F.RIB))
		var rim_a:=outer_a+X.rotated(Y,a)*.978
		var rim_b:=outer_b+X.rotated(Y,b)*.978
		var l:=inner_a.lerp(outer_a,.179)
		var r:=inner_b.lerp(outer_b,.179)
		var t:=inner_a.lerp(outer_a,.823)
		var u:=inner_b.lerp(outer_b,.823)
		k.quad(HUB+l-Y*.029,HUB+r-Y*.029,HUB+u-Y*.029,HUB+t-Y*.029,cross,k.shade("626865" if i%2 else "abb6b5",F.FAIR))
		k.layer=k.structure
		k.beam(inner_a-Y*.09,outer_a-Y*.078,.228,.377,PANEL,F.INOX)
		k.beam(outer_a-Y*.058,rim_a+Y*.741,.281,.29,COAL,F.ENAMEL)
		k.layer=k.background
		if i%2==0:
			k.beam(t-Y*.223,l-Y*.223,.085,.071,MILK,F.LIT)
			k.beam(rim_a-Y*.124,rim_b-Y*.124,.367,.128,NICKEL,F.INOX)
			k.beam(outer_a-Y*.505,outer_b-Y*.505,.172,.096,MILK,F.LIT)
		else:
			k.beam(rim_a-Y*.124,rim_b-Y*.124,.367,.128,RED,F.ENAMEL)
			k.beam(outer_a-Y*.505,outer_b-Y*.505,.172,.096,SLATE,F.INOX)
		if i%4==2:
			k.beam(Y*4.911+X.rotated(Y,a)*13.36,outer_a-Y*.239,.498,.48,NICKEL,F.INOX)
			k.beam(Y*4.911+X.rotated(Y,a)*13.27,outer_a-Y*.466,.187,.099,COAL,F.INOX)
		# Three isolated service rings carry the robotic pickers.
	for level:Vector3 in [Vector3(7.51,11.66,.146),Vector3(8.754,8.963,.283),Vector3(10.625,6.39,.218)]:
		var p:=Y*level.x
		k.tube(p-Y*level.z,p+Y*level.z,level.y,FRAME,48,F.GRILLE,false)
		_rim(p-Y*level.z,level.y,.366,SHELL,F.ENAMEL,48,true)
		_rim(p-Y*(level.z+.007),level.y-.134,.051,MILK,F.LIT,48,true)
	# The claws hand a cassette to a trolley riding two concentric tracks.
	# A diffuse strip lights the return aisle instead of hanging under the jaws.
	for r:float in [5.013,5.368]:
		k.tube(Y*4.436,Y*4.607,r,FRAME,64,F.INOX,false)
		_rim(Y*4.432,r,.106,ZINC,F.INOX,64,true)
		_rim(Y*4.611,r,.106,SHELL,F.ENAMEL,64)
	_rim(Y*4.463,5.256,.084,MILK,F.LIT,64,true)
	for j in 8:
		k.push(ORIGIN,PI*.25*j+.29)
		for s:float in [-1.,1.]:
			k.tube(Vector3(.17*s,4.518,5.197),Vector3(.17*s,12.114,5.197),.029,NICKEL,7,F.INOX,false)
		k.box(Vector3(.0,4.579,5.189),Vector3(.62,.142,.672),COAL,F.GRILLE)
		if j%2==0:k.halo(Vector3(.0,4.171,5.076),MILK,1.868)
		k.pop()
	k.pop()
	k.layer=k.structure

func _aisle()->void:
	# Interrupt the polished floor with brass-free running tracks. The
	# aisle colour continues through the opening into the reader close-up.
	k.push(HUB)
	for r:float in [3.298,8.281,8.531]:
		_rim(Y*.012,r,.059,FRAME if r<8.5 else RED,F.PAINT,72)
	for j in 32:
		var a:=TAU*j/32.
		var pt:=X.rotated(Y,a)
		k.face(pt*8.098+Y*.018,Z.rotated(Y,a)*.109,pt*.316,PANEL if j%4 else LINEN,F.PAINT)
		k.face(pt*3.517+Y*.018,Z.rotated(Y,a)*.062,pt*.176,SLATE,F.PAINT)
	k.pop()
	for s:float in [-1.,1.]:
		for z_length:Vector2 in [Vector2(.56,10.821),Vector2(-10.15,9.329),Vector2(-29.547,8.235)]:
			var x:=s*(2.559 if z_length.y<9. else 2.623)+(DOOR if z_length.y<9. else .0)
			k.face(Vector3(x,.021,z_length.x),X*.086,-Z*z_length.y,FRAME,F.PAINT)
			k.face(Vector3(x+.13*s,.021,z_length.x),X*.051,-Z*z_length.y,RED,F.PAINT)
		k.face(Vector3(s*12.984,.019,-19.411),X*.067,-Z*25.177,NICKEL,F.PAINT)
		k.face(Vector3(s*12.86,.019,-19.411),X*.054,-Z*25.177,RED,F.PAINT)
		for j in 6:
			var z:float=-11.256-3.115*j
			k.face(Vector3(s*12.714,.021,z),X*.182,-Z*.616,RED,F.PAINT)
			k.face(Vector3(s*12.71,.022,z+.459),X*.172,-Z*.089,SIGNAL,F.LIT)
	# Along-track ground ducts mark the servicing side of the long cabinets.
	for x:float in [-10.861,10.861]:
		k.face(Vector3(x,.016,-19.389),X*.358,-Z*15.604,FRAME,F.GRILLE)
		for s:float in [-1.,1.]:
			k.face(Vector3(x+.209*s,.017,-19.394),X*.036,-Z*15.643,SLATE,F.INOX)
	for z:float in [-5.973,-31.098]:
		for j in 23:
			var x:float=(j-11)*1.091
			k.face(Vector3(x,.018,z),X*.759,-Z*.088,SHELL,F.PAINT)
	k.face(Vector3(-9.485,.017,-29.86),X*.076,-Z*3.933,RED,F.PAINT)

# One rigid moving batch. The hoist follows the game's pause and fixed
# recording clock. Reduced motion leaves it parked at the transfer stop.
class Carrier extends MeshInstance3D:
	var sampled:float=-1.
	func _process(_delta:float)->void:
		var site:=get_parent()
		var t:float=site.get("_clock") if not site.get("reduced") else .0
		if t==sampled:return
		if site.get("quality")==0 and absf(t-sampled)<.05:return
		sampled=t
		var trip:=t/6.
		var stop:=floorf(trip)
		var shift:=smoothstep(.21,.974,trip-stop)
		var phase:=PI*.5*(stop+shift)+PI*.5
		rotation.y=phase
		position=HUB+Vector3(sin(phase)*5.188,4.375,cos(phase)*5.188)

static func shuttle(location:Node3D)->void:
	var c:=Carrier.new()
	c.name="TransferCart"
	var f:=K.new()
	f.layer=f.background
	f.box(ORIGIN,Vector3(1.483,.232,.646),COAL,F.GRILLE)
	f.box(-Y*.204,Vector3(.921,.181,.535),NICKEL,F.INOX)
	f.box(-Y*.565,Vector3(1.132,.671,.615),RED,F.ENAMEL,.052)
	f.box(-Y*.618,Vector3(1.171,.084,.642),FRAME,F.RUBBER)
	for s:float in [-1.,1.]:
		f.push(ORIGIN,.0 if s>.0 else PI)
		f.face(Vector3(.0,-.461,.318),X*.737,Y*.151,WINE,F.ENAMEL)
		f.face(Vector3(.0,-.441,.321),X*.485,Y*.063,PALE,F.LIT)
		f.face(Vector3(.0,-.796,.318),X*.51,Y*.069,COAL,F.GRILLE)
		f.box(Vector3(.574,-.504,.0),Vector3(.132,.801,.514),LINEN,F.ENAMEL,.026)
		f.face(Vector3(.644,-.487,.0),-Z*.373,Y*.127,LED,F.LIT)
		f.pop()
	f.face(-Y*.907,X*.821,Z*.356,"c5bdb3",F.LIT)
	c.mesh=f.background.mesh()
	c.material_override=location.get("_paint")
	c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	location.add_child(c)
	c._process(.0)


# The west gallery faces the incoming specimen scanner. In the east
# the same return lines drop to glass pressure vessels. Distinctive
# equipment remains in the main batch through quality changes.
func _processing_wing(w:float,west:bool)->void:
	k.push(Vector3(.0,.984,.099))
	Bay.interior(k,w,2.524,5.838,"7b8a85" if west else "786c69",COAL)
	Bay.sash(k,w,2.524,9,ZINC,"426056" if west else "655761")
	var pitch:=w/6.
	for i in 6:
		var x:float=(i-2.5)*pitch
		k.face(Vector3(x,1.329,-5.816),X*(pitch-.102),Y*2.246,"9aaea0" if west else "c3afa4",F.LIT)
		k.face(Vector3(x,1.619,-5.802),X*(pitch-.092),Y*.079,FRAME)
		k.face(Vector3(x,1.33,-5.791),X*.104,Y*2.242,FRAME)
		k.box(Vector3(x-pitch*.5+.092,1.26,-3.822),Vector3(.178,2.523,.594),FRAME,F.ENAMEL)
		if i%2==0:
			Bay.strip(k,Vector3(x+pitch*.5,2.413,-2.631),pitch*1.641,"d2e0d3" if west else PALE)
	if west:
		_sorter(w)
	else:_pressure_lab(w)
	k.pop()

func _sorter(w:float)->void:
	k.box(Vector3(.0,.426,-1.856),Vector3(w,.838,1.395),FRAME,F.TILE)
	k.box(Vector3(.0,.884,-1.857),Vector3(w,.159,1.622),ZINC,F.GRILLE)
	k.face(Vector3(.0,.817,-1.037),X*w,Y*.096,RED,F.PAINT)
	k.face(Vector3(.0,.966,-1.861),X*w,-Z*1.335,COAL,F.RUBBER)
	for z:float in [-3.729,-4.189]:
		k.tube(Vector3(-w*.5,2.206,z),Vector3(w*.5,2.206,z),.142,SLATE if z< -4. else RED,10,F.INOX,false)
	for x:float in [-6.53,-1.37,5.931]:
		k.push(X*x)
		k.box(Vector3(.0,2.138,-1.848),Vector3(1.642,.679,2.331),SHELL,F.ENAMEL)
		k.face(Vector3(.0,2.124,-.678),X*1.514,Y*.471,FRAME,F.GRILLE)
		k.face(Vector3(.0,2.047,-.667),X*1.238,Y*.071,SIGNAL,F.LIT)
		k.box(Vector3(.0,1.82,-1.847),Vector3(1.453,.141,2.39),WINE,F.ENAMEL)
		k.face(Vector3(.0,1.746,-1.845),X*1.149,Z*1.421,SIGNAL,F.LIT)
		k.box(Vector3(.0,.923,-2.954),Vector3(1.133,1.844,.461),PANEL,F.RIB)
		k.box(Vector3(.0,1.214,-2.695),Vector3(.894,.617,.134),WINE)
		k.face(Vector3(.0,1.219,-2.621),X*.727,Y*.061,LINEN,F.LIT)
		k.layer=k.fine
		for s:float in [-1.,1.]:
			k.box(Vector3(.871*s,1.675,-2.031),Vector3(.13,1.436,.321),FRAME,F.ENAMEL)
			k.box(Vector3(.593*s,1.302,-1.875),Vector3(.127,.67,.067),SLATE,F.INOX)
			k.face(Vector3(.591*s,1.274,-1.831),X*.067,Y*.516,SIGNAL,F.LIT)
		k.layer=k.background
		k.pop()
	for x:float in [-6.53,-5.205,-2.794,-1.365,1.144,2.338,5.941]:
		Bay.transit_case(k,Vector3(x,.972,-1.738),.0,x< -1.4)
	k.layer=k.fine
	for i in 18:
		k.face(Vector3((i-8.5)*w/18.,.514,-1.151),X*.798,Y*.361,COAL,F.GRILLE)
		k.face(Vector3((i-8.5)*w/18.,.583,-1.141),X*.488,Y*.047,SHELL,F.ENAMEL)
	k.layer=k.background

func _pressure_lab(w:float)->void:
	k.box(Vector3(.0,.41,-3.811),Vector3(w,.82,2.325),SLATE,F.RIB)
	k.box(Vector3(.0,.82,-3.814),Vector3(w,.109,2.468),ZINC,F.ENAMEL)
	k.tube(Vector3(-w*.5,2.351,-2.163),Vector3(w*.5,2.351,-2.163),.163,"547363",10,F.ENAMEL,false)
	for i in 4:
		var x:float=(i-1.5)*3.754
		k.push(Vector3(x,.0,-2.039))
		k.tube(Y*.062,Y*.716,.741,FRAME,14,F.ENAMEL,false)
		k.tube(Y*.681,Y*.967,.813,NICKEL,14,F.INOX)
		k.tube(Y*.946,Y*1.887,.601,"517a6b",16,F.GLASS,false)
		k.tube(Y*1.87,Y*2.161,.752,SHELL,14,F.ENAMEL)
		k.tube(Y*2.129,Y*2.411,.237,"547363",10,F.ENAMEL,false)
		k.face(Vector3(.0,1.439,.606),X*.073,Y*.876,SIGNAL,F.LIT)
		k.layer=k.fine
		for s:float in [-1.,1.]:
			k.tube(Vector3(s*.729,.947,.0),Vector3(s*.729,1.971,.0),.046,ZINC,7,F.INOX,false)
			k.tube(Vector3(s*.383,.841,.591),Vector3(s*.383,1.974,.591),.028,FRAME,6,F.INOX,false)
			for y:float in [1.121,1.299,1.476,1.654]:
				k.face(Vector3(.117*s,y,.618),X*.094,Y*.031,LINEN,F.FAIR)
		k.layer=k.background
		k.pop()

# Low loading hatch below the picker track. Three gasketed slots line up
# with the small cassette trays. The open socket has its own task light.
func _pickup_hatch()->void:
	var old:=k.layer
	k.layer=k.background
	k.push(Vector3(.0,1.578,.053))
	k.box(ORIGIN,Vector3(3.22,1.562,.069),FRAME,F.INOX)
	k.face(Z*.037,X*3.062,Y*1.391,NICKEL,F.RIB)
	for i in 3:
		var x:=float(i-1)*.968
		k.push(X*x+Z*.049)
		k.face(ORIGIN,X*.924,Y*1.262,COAL,F.RUBBER)
		k.face(Y*.051+Z*.004,X*.823,Y*.964,SEAL if i==1 else SHELL,F.ROLLER if i==1 else F.ENAMEL)
		k.face(Y*.525+Z*.008,X*.792,Y*.046,SIGNAL if i==1 else SLATE,F.LIT if i==1 else F.INOX)
		if i==1:
			k.face(Y*.147+Z*.01,X*.721,Y*.493,"526960",F.GLASS)
			k.face(Y*.278+Z*.012,X*.586,Y*.063,"a7bbaa",F.LIT)
			k.box(Vector3(.0,-.336,.038),Vector3(.737,.191,.196),LINEN,F.ENAMEL)
			k.face(Vector3(.0,-.361,.143),X*.502,Y*.068,RED,F.FAIR)
			k.box(Vector3(.0,-.473,.046),Vector3(.938,.079,.218),ZINC,F.INOX)
		else:
			k.face(Z*.011,X*.729,Y*.294,WINE,F.ENAMEL)
			k.face(Z*.013,X*.658,Y*.196,FRAME,F.GRILLE)
			k.box(Vector3(.0,-.028,.054),Vector3(.493,.062,.099),COAL,F.RUBBER)
			k.face(Vector3(.0,-.016,.104),X*.486,Y*.042,ZINC,F.INOX)
			k.face(Vector3(.0,-.336,.016),X*.713,Y*.052,RED,F.ENAMEL)
		k.pop()
	k.pop()
	k.layer=old

# A pressure gauge and recorder recessed into the first washable panels.
# Keep the moving staff's head and hand silhouettes against a quiet field.
func _airlock_station(n:int)->void:
	var old:=k.layer
	k.layer=k.background
	k.push(Y*1.928+Z*.095)
	k.box(ORIGIN,Vector3(1.113,1.227,.082),FRAME,F.ENAMEL)
	k.face(Z*.047,X*.992,Y*1.144,"31463f",F.GLASS)
	if n==2:
		k.face(Z*.058,X*.903,Y*.884,"24433a",F.SCAN)
		for j in 4:
			k.face(Vector3(-.288,.281-j*.099,.062),X*.199,Y*.039,SIGNAL,F.FAIR)
		for j in 2:
			k.ring(Vector3(.117,.025,.061),.183+j*.109,.201+j*.109,"8db499",24,F.FAIR)
		k.face(Vector3(.108,.025,.063),X*.619,Y*.016,SIGNAL,F.FAIR)
	else:
		for j in 4:
			var x:float=(j-1.5)*.237
			var y:float=[.434,.504,.277,.392][j]
			k.face(Vector3(x,.062,.052),X*.169,Y*.859,COAL,F.RUBBER)
			k.face(Vector3(x,y*.5-.303,.057),X*.071,Y*y,"729b86",F.FAIR)
			k.face(Vector3(x,y-.296,.061),X*.116,Y*.043,SIGNAL,F.LIT)
			k.face(Vector3(x,-.471,.051),X*.164,Y*.096,SLATE,F.ENAMEL)
	k.pop()
	k.layer=old
