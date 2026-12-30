extends "res://world/fabric.gd"
const F=Finish
const Y=Vector3.UP
const H:=3.64
const FRONT:=-6.45
const EAST:=3.14
const BLACK:="171d1d"
const GUN:="343c3c"
const MINT:="a6e9c2"
const BONE:="d9d7c7"
const OXIDE:="a54132"
const NICKEL:="949c98"
const DARK:="203033"
const ORANGE:="edab46"


const Kit=preload("res://world/fabric.gd")
# One draw per protective kit. Ties sit behind the visor arms, the
# elastic at the hem tucks the cap underneath the pleats of the crown.
static func protection(parent:Node3D,scene,slot:int)->void:
	var k:=Kit.new()
	k.layer=k.fine
	var cloth:=_cap(slot)
	var trim:="c2d5d2" if slot==0 else "adc6d5"
	k.box(Y*.246,Vector3(.406,.165,.414),cloth,F.FAIR,.031)
	k.box(Y*.175,Vector3(.413,.029,.422),trim,F.RIB,.012)
	k.box(Vector3(.0,.108,.128),Vector3(.393,.138,.13),cloth,F.FAIR,.022)
	k.box(Vector3(.0,.049,.13),Vector3(.391,.024,.131),trim,F.FAIR,.011)
	for j in 6:
		var x:float=.055*(j-2.5)
		k.beam(Vector3(x,.186,-.208),Vector3(x*.9,.302,-.207),.006,.005,trim,F.FAIR)
		k.beam(Vector3(x,.189,.207),Vector3(x*1.1,.302,.207),.006,.005,trim,F.FAIR)
	# Pleated filter, sprung nose bridge and piping.
	k.box(Vector3(.0,.012,-.166),Vector3(.308,.128,.087),trim,F.FAIR,.022)
	for j in 3:
		k.box(Vector3(.0,-.025+.027*j,-.211),Vector3(.252,.012,.011),cloth,F.FAIR)
	k.box(Vector3(.0,.068,-.204),Vector3(.241,.013,.018),BONE,F.FAIR)
	k.box(Vector3(.0,.124,-.188),Vector3(.072,.013,.025),DARK)
	if slot:
		# The inspector's brow shield and twin cartridges have a different
		# silhouette from the lighter paper mask on the intake attendant.
		k.box(Vector3(.0,.172,-.213),Vector3(.407,.026,.078),cloth,F.ENAMEL,.01)
		k.box(Vector3(.0,.173,-.252),Vector3(.342,.012,.007),ORANGE,F.ENAMEL)
		for s:float in [-1.,1.]:
			var seat:=Vector3(s*.118,.004,-.188)
			k.tube(seat,seat-Z*.056,.045,cloth,10,F.RUBBER)
			k.tube(seat-Z*.055,seat-Z*.061,.038,NICKEL,10,F.INOX)
			k.tube(seat-Z*.06,seat-Z*.064,.028,GUN,10,F.GRILLE)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*.18,.101,-.012),Vector3(.031,.16,.24),cloth,F.FAIR,.011)
		for y:float in [-.019,.065]:
			k.beam(Vector3(s*.148,y,-.171),Vector3(s*.197,.077,.014),.011,.011,BONE,F.FAIR)
		k.box(Vector3(s*.19,.128,-.084),Vector3(.016,.024,.241),DARK,F.RUBBER)
		k.box(Vector3(s*.191,.126,-.147),Vector3(.024,.031,.036),ORANGE if slot==1 else MINT,F.ENAMEL)
		for y:float in [.066,.155]:
			k.box(Vector3(s*.093,y,-.196),Vector3(.162,.012,.021),DARK,F.RUBBER)
		for x:float in [.017,.169]:
			k.box(Vector3(s*x,.109,-.196),Vector3(.012,.082,.021),DARK,F.RUBBER)
	k.flush(parent,scene._paint,scene._print)

func reader(at:Vector3,yaw:float,index:int)->void:
	# Worktop register with a rubber boot, two tactile keys, one hinged
	# scanner back and a row of sample vials on the stainless steel tray.
	layer=fine
	push(at,yaw)
	box(Vector3(.0,.018,-.659),Vector3(.482,.032,.145),BLACK,F.RUBBER)
	orient(Vector3(.0,.041,-.61),Basis(X,-1.462))
	box(Vector3.ZERO,Vector3(.546,.325,.048),BLACK,F.RUBBER,.013)
	box(Z*.016,Vector3(.521,.305,.031),NICKEL,F.ENAMEL,.011)
	box(Z*.03,Vector3(.486,.27,.013),DARK,F.GLASS)
	var light:=MINT if index==0 else "ffbc7a"
	face(Vector3(.0,.115,.038),X*.451,Y*.014,light,F.LIT)
	for j in 5:
		var w:=.232-.071*absf(sin(1.94*j))
		face(Vector3(-.223+w*.5,.076-j*.04,.038),X*w,Y*.014,light,F.LIT)
	for i in 2:
		for j in 3:
			var c:=Vector3(.096+.085*i,.066-.07*j,.038)
			box(c,Vector3(.072,.055,.008),GUN,F.RUBBER)
			face(c+Z*.005,X*.049,Y*.02,light if i+j!=1 else "db6149",F.LIT)
	pop()
	var s:=1. if index else -1.
	box(Vector3(s*.437,.027,-.613),Vector3(.268,.051,.279),NICKEL,F.INOX,.015)
	box(Vector3(s*.437,.049,-.613),Vector3(.247,.019,.257),DARK,F.RUBBER)
	for i in 3:
		var p:=Vector3((.369+i*.069)*s,.0,-.638)
		var h:=.113+.037*i
		cylinder(p+Y*(.055+h*.5),.027,h,"384e53",8,F.GLASS)
		cylinder(p+Y*(.036+h*.49),.028,h*.34,BONE,8,F.FAIR)
		cylinder(p+Y*(.055+h),.031,.028,OXIDE if i==1 else _cap(index),8,F.RIB)
	pop()
	layer=structure

static func _cap(slot:int)->String:
	return "77a7a6" if slot==0 else "3f6982"

var _leaf:Node3D
const EDGE:=.735
const PIER:=-4.65
const STOP:=-12.96

func _rail(a:Vector3,b:Vector3,posts:int)->void:
	var run:=a.direction_to(b)
	for j in posts+1:
		var p:=a.lerp(b,float(j)/posts)
		box(p+Y*.046,Vector3(.11,.102,.11),BLACK,F.RUBBER)
		tube(p+Y*.08,p+Y*.926,.028,ORANGE,7,F.ENAMEL)
		tube(p+Y*.636,p+Y*.736,.031,GUN,7,F.ENAMEL)
		tube(p+Y*.888,p+Y*.947,.036,NICKEL,7,F.INOX)
	beam(a+Y*.073,b+Y*.073,.052,.132,OXIDE,F.ENAMEL)
	for y:float in [.456,.922]:
		tube(a+Y*y-run*.024,b+Y*y+run*.024,.021 if y<.5 else .037,ORANGE,8,F.ENAMEL)
	# Double return on the stringer and replacement tread strips.
	beam(a-Y*.125,b-Y*.125,.111,.224,GUN,F.ENAMEL)
	for y:float in [-.024,-.218]:
		beam(a+Y*y,b+Y*y,.14,.039,NICKEL,F.INOX)
	for j in posts:
		var p:=a.lerp(b,(j+.5)/posts)
		beam(p-run*.312-Y*.123,p+run*.312-Y*.123,.116,.058,ORANGE if j%2 else BONE,F.LIT)

func _grating(a:Vector3,b:Vector3,count:int)->void:
	var cross:=Y.cross(a.direction_to(b))
	beam(a-Y*.077,b-Y*.077,EDGE*2.,.153,"626a64",F.GRILLE)
	for j in count:
		var p:=a.lerp(b,float(j)/count)
		beam(p-cross*EDGE+Y*.002,p+cross*EDGE+Y*.002,.023,.007,NICKEL,F.INOX)
		if j%4==0:beam(p-cross*EDGE-Y*.164,p+cross*EDGE-Y*.164,.14,.114,GUN,F.STEEL)

func gantry(stage)->void:
	var a:=Vector3(PIER,H,FRONT)
	var b:=Vector3(EAST,H,FRONT)
	var c:=Vector3(EAST,H,STOP)
	var right:=Vector3(5.20,H,-11.70)
	_grating(a-X*EDGE,b+X*EDGE,26)
	_grating(b-Z*EDGE,c,17)
	_rail(a-X*EDGE+Z*EDGE,b+(Z+X)*EDGE,6)
	_rail(a-(X+Z)*EDGE,b-(Z+X)*EDGE,5)
	_rail(a-(X+Z)*EDGE,a+(Z-X)*EDGE,1)
	_rail(b-(Z+X)*EDGE,c-X*EDGE,4)
	_rail(b+(Z+X)*EDGE,c+X*EDGE,5)
	# The first and last load paths terminate directly on the motor caps.
	for p:Vector3 in [a-Z*.165,right-Z*.215]:
		cylinder(p-Y*.356,.473,.24,GUN,12,F.STEEL)
		cylinder(p-Y*.249,.514,.089,NICKEL,12,F.INOX)
		box(p-Y*.194,Vector3(1.066,.138,.815),GUN,F.STEEL)
	beam(right-Y*.182,Vector3(EAST,H-.182,right.z),.481,.227,GUN,F.ENAMEL)
	# Hangers and warm under-deck marker lamps. Keep the clear gap across
	# the upper body of the runner on the player-facing side.
	for p:Vector3 in [a-X*EDGE+Z*EDGE,b+(Z+X)*EDGE,b-(Z+X)*EDGE]:
		tube(p+Y*.935,p+Y*9.13,.028,NICKEL,8,F.INOX)
		tube(p+Y*1.09,p+Y*1.83,.061,GUN,8,F.RIB)
		for y:float in [1.082,1.816]:
			tube(p+Y*y,p+Y*(y+.073),.071,ORANGE,8,F.ENAMEL)
	for j in 3:
		var p:=a.lerp(b,.22+.342*j)-Y*.254+Z*.361
		box(p,Vector3(1.14,.094,.216),BLACK,F.ENAMEL)
		face(p-Y*.048,X*1.046,Z*.156,"ffe4bc",F.LIT)
	# Recessed lift to the roof, with an actual guillotine leaf.
	push(c)
	box(Vector3(.0,1.31,-1.383),Vector3(2.071,2.62,.194),BLACK,F.RUBBER)
	box(Vector3(.0,-.09,-.697),Vector3(2.071,.18,1.423),GUN,F.GRILLE)
	box(Vector3(.0,2.617,-.676),Vector3(2.112,.217,1.574),GUN,F.ENAMEL)
	box(Vector3(.0,2.444,.0),Vector3(2.131,.477,.26),OXIDE,F.ENAMEL,.031)
	text("北楼连廊",Vector3(.0,2.459,.133),.234,BONE,1.286,.0,true)
	for s:float in [-1.,1.]:
		box(Vector3(s*.905,1.181,-.713),Vector3(.235,2.467,1.481),GUN,F.ENAMEL)
		box(Vector3(s*.895,1.16,.009),Vector3(.247,2.314,.146),NICKEL,F.INOX,.012)
		face(Vector3(s*.895,1.794,.087),X*.072,Y*.694,MINT,F.LIT)
		face(Vector3(s*.895,.524,.087),X*.184,Y*.638,ORANGE,F.CAUTION)
	pop()
	var door:=Kit.new()
	door.layer=door.fine
	door.box(Y*1.116,Vector3(1.587,2.232,.061),GUN,F.GRILLE)
	for j in 9:
		var p:=Vector3(.0,.124+j*.248,.036)
		door.box(p,Vector3(1.565,.232,.038),OXIDE if j==5 else "676e6a",F.ENAMEL)
		door.face(p-Y*.085+Z*.021,X*1.49,Y*.021,NICKEL,F.INOX)
	_leaf=Node3D.new()
	stage.add_child(_leaf)
	_leaf.position=c
	door.flush(_leaf,stage.scene._paint,stage.scene._print)
	for section:Array in [[a-(X+Z)*EDGE,b+(X+Z)*EDGE],[c-X*EDGE,b+(X-Z)*EDGE]]:
		stage._obstacles.append(AABB(section[0]-Y*.26,section[1]-section[0]+Y*.26).grow(.137))
	stage._obstacles.append(AABB(c-Vector3(1.065,.16,1.45),Vector3(2.13,2.89,1.59)).grow(.12))

func hatch(weight:float)->void:
	_leaf.position.y=H+2.223*weight
	_leaf.scale.y=maxf(.004,1.-weight)
	_leaf.visible=weight<.999

# Portable field recorder. A mechanically latched key, two reel hubs and
# the analogue output meter move only while the optional take is playing.
var _reels:Array[Node3D]=[]
var _meter:Node3D
var _button:Node3D
var _playing:=false
var _time:=.0

func _spindle(deck:Node3D,scene,pos:Vector3)->void:
	var reel:=Node3D.new()
	deck.add_child(reel)
	reel.position=pos
	_reels.append(reel)
	var k:=Kit.new()
	k.layer=k.fine
	k.tube(Vector3.ZERO,Z*.005,.027,BONE,16,F.ENAMEL)
	k.tube(Z*.005,Z*.009,.009,BLACK,8,F.RUBBER)
	for i in 3:
		var v:=X.rotated(Z,TAU*i/3.)
		k.face(v*.019+Z*.006,v*.012,Z.cross(v)*.013,BLACK,F.ENAMEL)
	k.flush(reel,scene._paint,scene._print)

func tape(parent:Node3D,scene)->Vector3:
	var deck:=Node3D.new()
	parent.add_child(deck)
	deck.position=Vector3(4.13,1.108,-.70)
	deck.rotation.y=-.637
	var k:=Kit.new()
	k.layer=k.fine
	# Roll bar and elastomer feet sit outside the replaceable aluminium lid.
	k.box(Y*.17,Vector3(.564,.31,.193),BLACK,F.RUBBER,.016)
	k.box(Y*.17+Z*.009,Vector3(.555,.303,.201),BONE,F.ENAMEL,.012)
	k.box(Y*.166+Z*.014,Vector3(.541,.281,.201),GUN,F.ENAMEL,.009)
	for s:float in [-1.,1.]:
		k.box(Vector3(.222*s,.013,.0),Vector3(.062,.026,.169),BLACK,F.RUBBER,.007)
		k.box(Vector3(.289*s,.291,.0),Vector3(.022,.241,.041),NICKEL,F.INOX,.006)
		k.tube(Vector3(.275*s,.207,.0),Vector3(.305*s,.207,.0),.029,GUN,12,F.ENAMEL)
		k.tube(Vector3(.301*s,.207,.0),Vector3(.308*s,.207,.0),.015,NICKEL,10,F.INOX)
		k.box(Vector3(.277*s,.074,.0),Vector3(.019,.087,.196),ORANGE,F.ENAMEL,.004)
		for t:float in [-1.,1.]:
			k.tube(Vector3(.257*s,.164+.126*t,.112),Vector3(.257*s,.164+.126*t,.118),.006,NICKEL,6,F.INOX)
	k.box(Y*.408,Vector3(.599,.022,.041),NICKEL,F.INOX,.007)
	k.box(Y*.411,Vector3(.352,.041,.051),BLACK,F.RIB,.009)
	# Speaker louvers follow the driver, with a foil serial strip below.
	k.box(Vector3(-.166,.175,.117),Vector3(.173,.237,.008),BLACK,F.GRILLE)
	for j in 14:
		var y:=.188+(j-6.5)*.014
		var span:=.151-.0028*pow(absf(j-6.5),1.56)
		k.box(Vector3(-.166,y,.122),Vector3(span,.005,.01),NICKEL,F.INOX)
	k.face(Vector3(-.166,.074,.124),X*.152,Y*.026,OXIDE,F.ENAMEL)
	k.text("B07-6691",Vector3(-.166,.074,.126),.017,BONE,.136,.0,true)
	# A smoked inspection window exposes both hubs and the wound tape.
	k.box(Vector3(.091,.136,.118),Vector3(.299,.176,.015),NICKEL,F.INOX,.006)
	k.box(Vector3(.091,.136,.125),Vector3(.278,.155,.009),DARK,F.GLASS,.003)
	k.box(Vector3(.091,.135,.13),Vector3(.246,.13,.006),"bf713a",F.ENAMEL)
	k.face(Vector3(.091,.174,.134),X*.234,Y*.031,"f6dfac",F.FAIR)
	k.face(Vector3(.091,.123,.135),X*.231,Y*.073,BLACK,F.RUBBER)
	for s:float in [-1.,1.]:
		var hub:=Vector3(.091+s*.067,.124,.136)
		k.ring(hub,.026,.036 if s<.0 else .031,"654332",16,F.ENAMEL)
		_spindle(deck,scene,hub)
		for t:float in [-1.,1.]:
			var p:=Vector3(.091+s*.113,.135+t*.056,.133)
			k.tube(p,p+Z*.003,.004,GUN,6,F.INOX)
	k.face(Vector3(.091,.124,.137),X*.046,Y*.011,"f2c57d",F.LIT)
	k.text("07",Vector3(.089,.175,.138),.018,BLACK,.061)
	# Backlit VU dial and record warning lens.
	var pivot:=Vector3(.017,.238,.127)
	k.box(pivot+Vector3(.0,.019,-.009),Vector3(.145,.065,.014),BLACK,F.RUBBER)
	k.face(pivot+Y*.021,X*.123,Y*.046,"ffd383",F.LIT)
	for j in 11:
		var ray:=Y.rotated(Z,(j-5)*.195)
		k.face(pivot+ray*.037+Z*.001,ray*.01,Z.cross(ray)*.003,"ac3124" if j<3 else BLACK)
	_meter=Node3D.new()
	deck.add_child(_meter)
	_meter.position=pivot
	var needle:=Kit.new()
	needle.layer=needle.fine
	needle.face(Y*.017+Z*.002,X*.003,Y*.036,BLACK)
	needle.flush(_meter,scene._paint,scene._print)
	_meter.rotation.z=.86
	for j in 2:
		var p:=Vector3(.126+.067*j,.258,.118)
		k.tube(p,p+Z*.031,.026,BLACK,12,F.RUBBER)
		k.tube(p+Z*.026,p+Z*.033,.022,NICKEL,12,F.INOX)
		k.face(p+Y*.013+Z*.034,X*.004,Y*.014,BLACK)
	# Individual piano keys on top. The lamp shares the moving key.
	for j in 6:
		var p:=Vector3(-.011+.043*j,.333,.033)
		if j==2:
			_button=Node3D.new()
			deck.add_child(_button)
			_button.position=p
			var play:=Kit.new()
			play.layer=play.fine
			play.box(Vector3.ZERO,Vector3(.038,.04,.089),ORANGE,F.ENAMEL,.004)
			play.tri(Vector3(-.011,.021,-.02),Vector3(-.011,.021,.02),Vector3(.012,.021,.0),BLACK)
			play.face(Z*.046,X*.028,Y*.011,MINT,F.LIT)
			play.flush(_button,scene._paint,scene._print)
		else:k.box(p,Vector3(.038,.039,.089),"be3926" if j==5 else GUN,F.ENAMEL,.004)
	k.cylinder(Vector3(-.19,.331,.0),.036,.025,BLACK,12,F.RUBBER)
	k.cylinder(Vector3(-.19,.346,.0),.03,.011,"ff703e",12,F.LIT)
	k.flush(deck,scene._paint,scene._print)
	return deck.position+Y*.349

func transport(dt:float,running:bool)->void:
	if running!=_playing:
		_playing=running
		_button.position.y=.316 if running else .333
		if not running:_meter.rotation.z=.86
	if not running:return
	_time+=dt
	_reels[0].rotate_z(-dt*2.44)
	_reels[1].rotate_z(-dt*3.17)
	_meter.rotation.z=.06+.39*sin(18.7*_time)+.28*sin(8.2*_time)
