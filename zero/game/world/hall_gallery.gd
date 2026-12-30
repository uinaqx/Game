## Architectural elements above or behind the action lane. All return their
## kit transform and active batch to the caller. Local +Z faces the hall.
extends "res://world/dressing.gd"

const LONG:=46.
const FRONT:=-28.96
const REAR:=17.86
const PITCH:=5.94
const IRON:="5e635e"
const RECESS:="141a16"
const HAZE:="859087"
const SCREEN:="96b095"
var inner:=12.
var roof:=10.4

# A narrow inhabited space between the back of the bay and the window
# frame. Casements, lowered blinds, equipment and lamps are at separate
# depths, so the view changes as the player runs past.
func _observation(p:Vector3,w:float,h:float,panes:int,id:int,office:bool=false)->void:
	var prior:=k.layer
	k.layer=k.background
	k.push(p)
	var warm:=not after and id%5 in [0,2]
	var live:=office or id%4!=1
	var spill:=("8b7762" if warm else k.swap("5c6a5a","85928c")) if live else k.swap("273940","3b5059")
	var lights:=("f2dec5" if warm else "dcded8") if live else "506773"
	var dark:=k.swap("192931","263d45")
	var bay:=w/panes
	var corner:=w*.5
	var floor_y:=-h*.5
	var sill:=floor_y+.086
	var lintel:=h*.5-.133
	var depth:=minf(.91,p.z-.084)
	k.face(Vector3(0,0,-depth),X*w,Y*h,spill,F.GLASS if not live else F.FAIR)
	# Side reveals, ceiling and floor of the bay, viewed at a grazing angle.
	for s in [-1.,1.]:
		k.face(Vector3(s*corner,0.,-depth*.5),Z*depth*s,Y*h,dark)
		k.face(Vector3(0.,h*.5*s,-depth*.5),X*w,Z*depth*s,dark)
		k.box(Vector3(s*corner,0,.0),Vector3(.102,h+.161,.167),STEEL)
	k.box(Vector3(0.,floor_y,.015),Vector3(w+.151,.147,.197),IRON)
	k.box(Vector3(0.,h*.5,.0),Vector3(w+.157,.163,.171),INK)
	k.box(Vector3(0.,h*.242,.0),Vector3(w,.078,.072),STEEL)
	k.face(Vector3(.0,h*.243,.042),X*w,Y*.025,TIN)
	for j in range(1,panes):
		k.box(Vector3(-corner+j*bay,0.,0.),Vector3(.079,h,.077),INK)
	k.face(Vector3(0.,floor_y+h*.209,-depth*.928),X*w,Y*(h*.383),IRON if live else STEEL,F.TILE)
	if live:
		var bar_w:=w*.52 if panes<=5 else w*.234
		var dx:=w*.08*(id%3-1)
		var row:=Vector3(dx,lintel-.243,-depth*.667)
		k.box(row,Vector3(bar_w,.113,.221),STEEL)
		k.face(row+Vector3(0,-.028,.115),X*(bar_w-.173),Y*.046,lights,F.LIT)
		k.face(row-Y*.059,X*(bar_w-.113),Z*.179,lights,F.LIT)
		k.halo(row+Z*.447,lights,1.043)
	k.layer=k.fine
	var datum:=floor_y+h*.316
	if office:
		k.layer=k.background
		# Duty desk and monitors. These are mostly silhouetted through the
		# coloured lower glazing. The screen backs face the combat floor.
		k.box(Vector3(0.,datum,-depth*.467),Vector3(w-.086,.093,.347),IRON)
		k.face(Vector3(0.,datum-.291,-depth*.364),X*(w-.151),Y*.505,dark,F.RIB)
		for n in range(maxi(1,panes/2)):
			var x:=bay*(.886+1.94*n)-corner
			k.push(Vector3(x,datum+.391,-depth*.503),.209*cos(n+id))
			k.box(Vector3(0.,-.217,0.),Vector3(.082,.37,.089),dark)
			k.box(Vector3(.0,.04,0.),Vector3(bay*.663,.441,.094),dark)
			k.face(Vector3(-bay*.159,.061,.052),X*(bay*.196),Y*.102,STEEL,F.GRILLE)
			k.face(Vector3(bay*.217,-.108,.054),X*.043,Y*.019,SCREEN,F.LIT)
			k.pop()
		var sx:=1. if id%2 else -1.
		var cx:=sx*(corner-.311)
		k.box(Vector3(cx,sill+h*.286,-depth*.584),Vector3(.454,h*.561,.415),INK)
		k.face(Vector3(cx,sill+h*.32,-depth*.582+.211),X*.358,Y*(h*.411),STEEL,F.GRILLE)
		for j in 3:
			k.face(Vector3(cx-.093,sill+.936+j*.082,-depth*.582+.218),X*.102,Y*.022,SCREEN if j!=1 else WARM,F.LIT)
	else:
		# Braced utility corridor behind the windows at high level.
		for n in range(0,panes,2):
			var x:=bay*(n+.5)-corner
			k.box(Vector3(x,0.,-depth*.758),Vector3(.138,h,.171),STEEL)
			if n+1<panes:k.beam(Vector3(x,sill,-depth*.705),Vector3(x+bay*1.111,lintel,-depth*.705),.069,.117,STEEL)
		k.box(Vector3(.0,datum,-depth*.517),Vector3(w,.083,.093),INK)
		k.box(Vector3(.0,datum+.272,-depth*.52),Vector3(w,.045,.064),STEEL)
	k.layer=k.fine
	# Partial blind, running with the headbox. Avoid a repeating orange
	# checkerboard across every window.
	if id%3!=0:
		var closed:=mini(panes,2 if id%2 else 1)
		var span:=closed*bay
		var drop:=h*.516 if live else h*.898
		var offset:float=(corner-span*.5)*(1. if id%4==1 else -1.)
		k.face(Vector3(offset,lintel-drop*.5,-.126),X*span,Y*drop,IRON if live else STEEL,F.ROLLER)
		k.face(Vector3(offset,lintel-drop,-.118),X*span,Y*.044,TIN)
	k.face(Vector3(.0,floor_y+.257,.051),X*w,Y*.106,stripe,F.ENAMEL)
	k.face(Vector3(.0,floor_y+.343,.053),X*w,Y*.022,TIN)
	k.pop()
	k.layer=prior

func _jamb(x:float,index:int)->void:
	k.push(X*x)
	var light_tint:=ICE if after or index%3 else "ffbc75"
	k.box(Vector3(0.,roof*.5,.334),Vector3(.516,roof,.569),STEEL)
	k.box(Vector3(0.,roof*.5,.548),Vector3(.723,roof,.163),IRON)
	k.box(Vector3(0.,.294,.512),Vector3(.837,.588,.621),INK)
	k.face(Vector3(0.,.951,.639),X*.424,Y*1.624,INK,F.ENAMEL)
	k.face(Vector3(0.,1.114,.645),X*.269,Y*1.204,GOLD if not after else LIGHT,F.CAUTION)
	k.face(Vector3(0.,.254,.828),X*.606,Y*.219,IRON,F.ENAMEL)
	k.box(Vector3(0.,5.33,.671),Vector3(.407,.801,.325),INK)
	k.face(Vector3(.0,5.33,.838),X*.211,Y*.497,light_tint,F.LIT)
	k.halo(Vector3(.0,5.33,1.048),light_tint,1.229)
	k.layer=k.fine
	for sx in [-1.,1.]:
		k.box(Vector3(.301*sx,2.581,.638),Vector3(.052,3.917,.051),TIN)
		k.face(Vector3(.227*sx,.254,.834),X*.058,Y*.058,INK)
	for dy in [-.168,0.,.168]:
		k.face(Vector3(0.,5.33+dy,.843),X*.247,Y*.048,IRON)
	k.face(Vector3(0.,3.473,.639),X*.313,Y*1.934,INK,F.GRILLE)
	if index%3==1:
		k.box(Vector3(.0,2.153,.671),Vector3(.317,.369,.156),STEEL)
		k.face(Vector3(.0,2.168,.758),X*.176,Y*.201,IRON,F.ENAMEL)
		k.face(Vector3(.0,2.197,.766),X*.081,Y*.028,GREEN if after else AMBER_GATE,F.LIT)
	k.layer=k.structure
	k.pop()

const AMBER_GATE:="c2ab83"

func _gallery(side:float)->void:
	# Both catwalks sit outside the camera and action volumes. A break in
	# the rail leads to a ladder on a structural pier, clear of doorways.
	var anchor:float=(1.5 if side>0 else -.5)*PITCH
	var reach:=22.885
	k.box(Vector3(0.,4.67,1.056),Vector3(LONG,.217,1.959),STEEL)
	k.box(Vector3(.0,4.602,2.021),Vector3(LONG,.284,.137),INK)
	k.face(Vector3(.0,4.72,2.094),X*LONG,Y*.045,TIN,F.INOX)
	k.layer=k.background
	_handrail(Vector3(-reach,4.744,1.949),reach+anchor-.493,1.018,accent)
	_handrail(Vector3(anchor+.493,4.744,1.949),reach-anchor-.493,1.018,accent)
	_ladder(Vector3(anchor,.008,2.193),5.789,accent)
	k.layer=k.fine
	k.face(Vector3(0.,4.553,1.228),X*LONG,Z*1.394,INK,F.GRILLE)
	k.box(Vector3(0.,4.337,1.748),Vector3(LONG,.094,.243),STEEL)
	k.box(Vector3(0.,4.387,1.861),Vector3(LONG,.094,.055),IRON)
	# Alternating work lights leave dark bays beside the lit service points.
	for i in 8:
		var x:float=(i-3.5)*PITCH
		k.beam(Vector3(x,3.395,.525),Vector3(x,4.575,1.972),.149,.163,IRON)
		k.box(Vector3(x,4.465,1.416),Vector3(.164,.193,1.31),STEEL)
		k.face(Vector3(x,4.591,2.095),X*.354,Y*.17,IRON,F.ENAMEL)
		if i not in [0,7] and i%2==int(side>0):
			var center:=Vector3(x-PITCH*.5,4.374,1.979)
			var shade:=k.swap("ffbc7f","a9d8e3")
			k.box(center,Vector3(2.231,.14,.259),INK)
			k.face(center+Vector3(0.,-.036,.134),X*1.961,Y*.051,shade,F.LIT)
			k.face(center-Y*.071,X*1.961,Z*.173,shade,F.LIT)
			k.halo(center+Vector3(0.,-.179,.123),shade,1.489)
	# Kick stops in the ladder frame and cleats into the pier.
	for s in [-1.,1.]:
		k.box(Vector3(anchor+.386*s,.086,2.166),Vector3(.172,.171,.198),STEEL)
		for rise in [1.737,3.069]:
			k.box(Vector3(anchor+.386*s,rise,1.408),Vector3(.057,.069,1.554),STEEL)
	k.face(Vector3(anchor,4.591,2.101),X*.925,Y*.142,GOLD,F.CAUTION)
	k.layer=k.structure

func _floor_services(plan:Dictionary)->void:
	# Recessed feed channels only. All points on walkable ground sit below
	# the game telegraphs and outside the floor-plane depth tolerance.
	k.layer=k.fine
	for i in plan.blocks.size():
		var row:Dictionary=plan.blocks[i]
		var bounds:Rect2=row.rect
		var p:=bounds.get_center()
		var side:=signf(p.x)
		var x:=p.x+bounds.size.x*.5*side
		var d:=bounds.size.y
		var z:=p.y
		if row.type in ["console","rack","pump","panel"]:
			var dist:=width-absf(x)-.716
			var center:=x+side*dist*.5
			k.face(Vector3(center,.006,z),X*dist,-Z*.247,INK)
			k.face(Vector3(center,.009,z),X*dist,-Z*.172,IRON,F.RIB)
			for end in [x+side*.214,width*side-side*.89]:
				k.face(Vector3(end,.012,z),X*.348,-Z*.335,STEEL,F.ENAMEL)
				k.face(Vector3(end,.016,z),X*.167,-Z*.152,INK,F.RIB)
		if row.type in ["vent","container","pump","rack","panel"]:
			var y:=.019
			for dir in [-1.,1.]:
				var near:float=p.y+dir*(d*.5+.267)
				var dx:=p.x+side*(bounds.size.x*.5-.5)
				k.face(Vector3(dx,y,near),X*.949,-Z*.078,accent,F.PAINT)
				k.face(Vector3(dx+.419*side,y-.001,near+dir*.233),X*.084,-Z*.391,accent,F.PAINT)
			if i in [0,2,4]:
				k.orient(Vector3(x-side*.71,.014,p.y+d*.5+.696),Basis(X,-PI*.5))
				k.text("A07" if deck==1 else ("P4" if deck==3 else "B07"),Vector3.ZERO,.265,"8c998e",.811)
				k.pop()
		if i in [1,5] and deck!=3:
			# A few work slips trapped against one foot of the cover.
			for j in (3 if i==1 else 1):
				k.push(Vector3(p.x-side*(bounds.size.x*.232-.154*j),.021+.003*j,z+d*.5+.127+.113*j),.43-.816*j)
				k.face(Vector3.ZERO,X*.207,-Z*.293,"adb1a6",F.PAINT)
				k.face(Vector3(.0,.001,-.072),X*.117,-Z*.045,IRON,F.GRILLE)
				k.face(Vector3(.044,.001,.009),X*.067,-Z*.063,OXIDE_SLIP)
				k.pop()
	# Fine expansion joint and the wide sill plates at either end.
	for z in [FRONT+1.54,REAR-1.492]:
		k.face(Vector3(0,.007,z),X*7.743,-Z*1.237,INK,F.RIB)
		for s in [-1.,1.]:
			k.face(Vector3(0,.012,z+s*.557),X*7.712,-Z*.077,TIN)
			k.face(Vector3(s*2.823,.015,z+.693),X*1.296,-Z*.132,accent,F.PAINT)
	for s in [-1.,1.]:
		var x:float=s*(width-.796)
		for n in 5:
			var z:=2.995-n*5.94
			k.face(Vector3(x,.007,z),X*.544,-Z*.351,INK,F.GRILLE)
			k.face(Vector3(x,.012,z),X*.482,-Z*.271,IRON,F.RIB)
		if deck==3:
			for n in 13:
				k.face(Vector3(s*1.43,.017,3.967-n*2.392),X*.317,-Z*.048,IRON)
	k.layer=k.structure

const OXIDE_SLIP:="805948"

func _bridge(back:bool)->void:
	for j in [-1.,0.,1.]:
		_observation(Vector3(j*7.181,8.47,1.033),7.012,3.025,5,int(j+4.)+int(back),j==0.)
	k.box(Vector3(0.,5.588,.917),Vector3(inner*1.91,.198,2.479),INK)
	k.face(Vector3(0.,5.63,2.161),X*(inner*1.896),Y*.072,TIN,F.INOX)
	var clear_span:=inner-1.931
	_handrail(Vector3(-clear_span,5.706,2.016),clear_span*2.,1.201,accent)
	k.layer=k.background
	# Short companionways take the side galleries up to the office bridge.
	for s in [-1.,1.]:
		var x:float=(inner-1.34)*s
		for j in 5:
			var y:=5.613-j*.193
			var z:=2.267+j*.274
			k.box(Vector3(x,y,z),Vector3(1.133,.171,.293),IRON)
			k.face(Vector3(x,y+.092,z+.082),X*1.129,-Z*.067,accent,F.PAINT)
		k.beam(Vector3(x,5.506,2.158),Vector3(x,4.658,3.441),.921,.16,STEEL)
		k.beam(Vector3(x+s*.544,6.896,2.036),Vector3(x+s*.544,5.789,3.688),.057,.078,accent)
		k.beam(Vector3(s*clear_span,6.896,2.016),Vector3(s*clear_span,5.763,3.688),.057,.078,accent)
		k.box(Vector3(x+s*.544,6.287,2.036),Vector3(.061,1.247,.061),accent)
		k.box(Vector3(x+s*.544,5.268,3.668),Vector3(.061,1.092,.061),accent)
		for start in [3.954,8.527]:
			k.box(Vector3(s*start,5.468,1.166),Vector3(.274,.244,1.975),IRON)
			k.beam(Vector3(s*start,4.636,.112),Vector3(s*start,5.46,1.874),.146,.147,IRON)
	k.layer=k.structure

func _gate_posts(side:float)->void:
	for pos in [side*(inner-.75),side*4.703]:
		k.box(Vector3(pos,roof*.5,.391),Vector3(.628,roof,.733),STEEL)
		k.box(Vector3(pos,2.124,.762),Vector3(.321,3.447,.14),INK)
		k.face(Vector3(pos,2.117,.838),X*.109,Y*3.206,lamp,F.LIT)
		k.box(Vector3(pos,.243,.642),Vector3(.732,.478,.633),INK)
		k.face(Vector3(pos,.251,.967),X*.407,Y*.137,IRON,F.ENAMEL)
		k.layer=k.fine
		for y in [.632,2.083,3.603]:
			k.box(Vector3(pos,y,.843),Vector3(.336,.079,.062),IRON)
		k.layer=k.structure
	# Isolator on the latch side of the gate and its descending conduit.
	if side>0:
		k.layer=k.fine
		k.box(Vector3(3.587,2.531,.294),Vector3(.078,2.698,.119),INK)
		k.box(Vector3(3.79,1.139,.318),Vector3(.396,.988,.31),IRON,F.ENAMEL)
		k.face(Vector3(3.79,1.149,.481),X*.304,Y*.816,STEEL,F.GRILLE)
		k.box(Vector3(3.62,1.515,.639),Vector3(.34,.072,.178),STEEL)
		k.layer=k.structure

func _ceiling()->void:
	k.layer=k.background
	var center_z:=(FRONT+REAR)*.5
	var run:=REAR-FRONT
	k.box(Vector3(0.,roof+.239,center_z),Vector3(inner*2.2,.482,run+.31),k.swap("394752","526570"),F.TILE if deck==5 else F.RIB)
	for s in [-1.,1.]:
		var x:float=s*(5.388 if deck==5 else 5.743)
		var w:float=2.14 if deck==1 else 1.36
		# Opaque roof glazing and standing-seam caps between the main trusses.
		k.box(Vector3(x,roof-.16,center_z),Vector3(w+.208,.154,run),INK)
		k.face(Vector3(x,roof-.241,center_z),X*w,Z*run,k.swap("708c96","a1bcc9"),F.LIT)
		k.layer=k.fine
		k.box(Vector3(x,roof-.253,center_z),Vector3(.067,.073,run),STEEL)
		for j in 31:
			k.box(Vector3(x,roof-.269,15.955-1.475*j),Vector3(w+.052,.087,.077),STEEL)
		for dx in [-1.,1.]:
			k.box(Vector3(x+.508*dx*w,roof-.27,center_z),Vector3(.083,.12,run),IRON)
		k.layer=k.background
		if deck!=5:
			for j in 2:
				var radius:float=.174 if deck==1 else .267
				var dx:float=(7.63+j*.711)*s
				k.tube(Vector3(dx,roof-.456,FRONT),Vector3(dx,roof-.456,REAR),radius,paint if j==0 else stripe,12,F.INOX,false)
		else:
			k.box(Vector3(s*8.57,roof-.326,center_z),Vector3(1.713,.538,run),IRON,F.ENAMEL)
			k.face(Vector3(s*8.57,roof-.601,center_z),X*1.398,Z*run,INK,F.RIB)
	k.layer=k.structure
	# Match the seven principal members used by the shadow silhouette.
	for i in 7:
		var z:=10.-i*6.028
		k.box(Vector3(0,roof-.525,z),Vector3(inner*2.,.731,.329),STEEL)
		k.box(Vector3(0,roof-.917,z),Vector3(inner*2.,.132,.698),IRON)
		k.layer=k.fine
		k.box(Vector3(0,roof-.105,z),Vector3(inner*2.,.147,.544),INK)
		k.face(Vector3(0,roof-.986,z),X*(inner*2.),Z*.379,STEEL,F.RIB)
		for s in [-1.,1.]:
			var knee:=Vector3(s*(inner-.387),roof-3.327,z)
			k.beam(Vector3(s*(inner-2.816),roof-.932,z),knee,.221,.343,IRON)
			k.box(knee,Vector3(.691,.428,.583),STEEL)
			for j in [3.541,7.116,10.308]:
				k.box(Vector3(s*j,roof-.505,z),Vector3(.103,.709,.547),IRON)
		k.layer=k.structure
		for s in [-1.,1.]:
			if deck==1 and i==4:continue # crane, at the same station
			if deck==5 and i in [3,6]:continue # ring and video wall
			var x:float=s*(4.182 if deck==5 else (3.562 if deck==3 else 3.135))
			var shade:=ICE if after or i%4 else "ffd398"
			var drop:=1.477 if deck==5 else 1.937
			var w:=2.347 if deck==5 else 2.656
			_strip(Vector3(x,roof-drop,z),w,drop-.936,shade)
	match deck:
		1:_crane()
		3:_headers(center_z,run)
		5:_ceiling_ring()
	k.layer=k.structure

func _strip(at:Vector3,w:float,drop:float,shade:String)->void:
	k.push(at)
	k.layer=k.background
	for sx in [-1.,1.]:
		k.box(Vector3(w*.373*sx,drop*.5,0),Vector3(.059,drop+.121,.061),INK)
	k.box(Vector3.ZERO,Vector3(w,.169,.446),STEEL)
	k.face(Vector3(.0,-.011,.225),X*(w-.292),Y*.076,shade,F.LIT)
	k.face(Vector3(.0,-.011,-.225),-X*(w-.292),Y*.076,shade,F.LIT)
	k.face(-Y*.086,X*(w-.243),Z*.271,shade,F.LIT)
	k.halo(Vector3(.0,-.116,.081),shade,minf(2.17,w*.819))
	k.layer=k.fine
	for s in [-1.,1.]:
		k.box(Vector3((w*.5-.091)*s,.003,0.),Vector3(.179,.197,.464),IRON)
	k.face(-Y*.09,X*(w-.265),Z*.04,STEEL)
	k.layer=k.structure
	k.pop()

func _crane()->void:
	var load:=k.swap("a95636","3d727d")
	var xrun:=inner-2.54
	k.layer=k.background
	# Bearings run on two continuous inward ledges above the side gallery.
	for side in [-1.,1.]:
		var axis:float=xrun*side
		k.box(Vector3(axis,8.957,-5.55),Vector3(.385,.491,REAR-FRONT),STEEL)
		k.box(Vector3(axis,9.164,-5.55),Vector3(.645,.107,REAR-FRONT),IRON)
		for i in 8:
			var z:float=-6.+(i-3.5)*PITCH
			k.beam(Vector3(side*(inner-.506),7.346,z),Vector3(axis,8.885,z),.183,.224,IRON)
			k.box(Vector3(side*(inner-1.506),8.75,z),Vector3(2.756,.208,.299),STEEL)
	# Suspended load block holds the hook above the camera clearance.
	k.push(Vector3(0.,9.675,-14.712))
	_truss(Vector3(-xrun,.417,0.),2.*xrun,.801,.569,STEEL)
	k.layer=k.structure
	k.box(Vector3.ZERO,Vector3(2.*xrun,.68,.841),load,F.ENAMEL,.026)
	for sx in [-1.,1.]:
		k.box(Vector3(xrun*sx,.038,0.),Vector3(1.31,.998,1.645),load,F.ENAMEL)
		k.box(Vector3(xrun*sx,0.,0.),Vector3(.794,.581,1.74),IRON)
		k.box(Vector3(xrun*sx,.573,0.),Vector3(.634,.143,1.189),STEEL)
		k.face(Vector3(xrun*sx,.011,.875),X*.628,Y*.343,GOLD,F.CAUTION)
		k.face(Vector3(0.,.189,.424*sx),X*sx*(2.*xrun-2.051),Y*.139,GOLD if not after else LIGHT,F.CAUTION)
		k.box(Vector3(0.,.348*sx,0.),Vector3(2.*xrun+.158,.102,.936),IRON)
	k.layer=k.fine
	for j in 12:
		k.box(Vector3((j-5.5)*1.587,.0,.429),Vector3(.052,.581,.057),IRON)
	# Loose festoon cable in wide arcs, visible in silhouette.
	var start:=Vector3(-xrun,-.471,.126)
	for j in range(1,29):
		var u:=j/28.
		var p:=Vector3(lerpf(-xrun,2.368,u),-.471-.643*absf(sin(u*3.*PI)),.126+.092*u)
		k.beam(start,p,.044,.052,BLACK,F.RUBBER)
		start=p
	for j in 4:
		k.box(Vector3(lerpf(-xrun,2.368,j/3.),-.437,.127),Vector3(.291,.235,.243),IRON)
	k.layer=k.structure
	k.push(Vector3(2.325,.0,.496))
	k.box(Vector3(0.,.0,.0),Vector3(2.065,1.168,.598),INK,F.ENAMEL,.064)
	k.box(Vector3(.0,-.592,.0),Vector3(1.737,.198,.678),IRON)
	k.face(Vector3(.0,.0,.301),X*1.884,Y*.931,STEEL,F.ENAMEL)
	k.face(Vector3(.0,-.373,.31),X*1.655,Y*.117,accent,F.CAUTION)
	k.text("24 t",Vector3(.0,.034,.315),.431,BONE,1.445,0.,true)
	k.layer=k.background
	for s in [-1.,1.]:
		k.tube(Vector3(.443*s,-.574,.0),Vector3(.181*s,-1.451,.0),.034,BLACK,6,F.RUBBER,false)
		k.tube(Vector3(.251*s,-.608,.004),Vector3(.132*s,-1.451,.0),.026,TIN,6,F.INOX,false)
		k.face(Vector3(.835*s,.328,.314),X*.109,Y*.066,WARM if s>0 else GREEN,F.LIT)
	k.box(Vector3(.0,-1.48,.0),Vector3(.542,.392,.351),load,F.ENAMEL,.042)
	k.face(Vector3(.0,-1.45,.181),X*.45,Y*.17,GOLD,F.CAUTION)
	k.tube(Vector3(.0,-1.668,.0),Vector3(.0,-1.826,.0),.097,IRON,10,F.INOX)
	k.ring(Vector3(.0,-1.992,.038),.104,.194,TIN,18,F.INOX)
	k.ring(Vector3(.0,-1.992,-.038),.104,.194,TIN,18,F.INOX)
	k.tube(Vector3(.0,-1.992,-.038),Vector3(.0,-1.992,.038),.194,TIN,18,F.INOX,false)
	k.pop()
	for sx in [-1.,1.]:_strip(Vector3(sx*7.843,-.588,.015),1.943,.317,"ffc482" if not after else ICE)
	k.pop()

func _headers(center_z:float,run:float)->void:
	k.layer=k.background
	# Return pipes are on twin hanging collars with cross-braced beds.
	for s in [-1.,1.]:
		var x:float=.666*s
		var y:=roof-1.617
		var tone:=stripe if s<0 else IRON
		k.tube(Vector3(x,y,FRONT+2.43),Vector3(x,y,REAR-2.43),.465,tone,16,F.INOX,false)
		k.box(Vector3(x*2.731,y+.187,center_z),Vector3(.257,.516,run-5.134),STEEL)
		for end in [-1.,1.]:
			var elbow:=Vector3(x,y+.836,center_z+end*(run*.5-2.43))
			var exit_pos:Vector3=elbow+end*Z*.836
			k.bend(elbow,-Y,end*Z,.836,.465,tone,5,12,F.INOX)
			k.tube(exit_pos,exit_pos+Y*.833,.465,tone,12,F.INOX,false)
			k.cylinder(exit_pos+Y*.658,.559,.176,STEEL,12)
		for j in 7:
			var z:=10.-j*6.028
			k.layer=k.fine
			k.tube(Vector3(x,y,z-.091),Vector3(x,y,z+.091),.497,STEEL,14,F.STEEL,false)
			k.layer=k.background
			k.box(Vector3(x*2.247,y,z),Vector3(.117,1.512,.144),IRON)
			k.beam(Vector3(x*2.22,y-.487,z),Vector3(x*4.996,roof-.922,z),.088,.097,IRON)
			if s>0:
				k.box(Vector3(0.,y-.54,z),Vector3(3.294,.111,.281),IRON)
				k.face(Vector3(.0,y-.545,z+.146),X*2.778,Y*.085,GOLD,F.CAUTION)
		k.layer=k.background
	k.layer=k.structure

func _ceiling_ring()->void:
	# The hanging light follows the painted circle on the floor of the
	# watch room. Collar and sockets provide a strong shape from below.
	k.push(Vector3(.0,8.012,-10.))
	k.layer=k.background
	k.tube(Y*.045,Y*.364,3.414,INK,32,F.STEEL,false)
	k.orient(Vector3.ZERO,Basis(X,PI*.5))
	k.ring(Vector3.ZERO,2.708,3.412,STEEL,32,F.ENAMEL)
	k.ring(Z*.017,2.813,3.22,k.swap("9fbfca","a5c2cd"),32,F.LIT)
	k.ring(Z*.021,2.661,2.734,IRON,32)
	k.pop()
	for j in 16:
		k.push(Vector3.ZERO,TAU*j/16.)
		k.box(Vector3(0.,.162,3.057),Vector3(.133,.408,.791),INK)
		if j%2==0:
			k.box(Vector3(0.,1.239,3.119),Vector3(.077,2.187,.077),STEEL)
			k.box(Vector3(0.,2.221,3.119),Vector3(.347,.131,.391),IRON)
			k.face(Vector3(0.,.193,3.459),X*.113,Y*.146,SCREEN,F.LIT)
		else:
			k.halo(Vector3(.0,-.088,3.116),ICE,.954)
		k.pop()
	k.layer=k.fine
	for n in 16:
		k.push(Vector3.ZERO,(n+.5)*TAU/16.)
		k.box(Vector3(0,.169,3.368),Vector3(1.342,.359,.12),STEEL)
		k.box(Vector3(0,.123,2.664),Vector3(1.061,.262,.106),IRON)
		k.face(Vector3(0,.147,3.432),X*.904,Y*.047,k.swap("ffbb74","83c8ca"),F.LIT)
		k.pop()
	k.layer=k.structure
	k.pop()
