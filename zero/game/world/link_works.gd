## Architectural kit for the walkable interlocks. Static detail is a single
## draw surface. Separate leaves and machinery move about their real pivots.
extends "res://world/passage_kit.gd"
const PAIR:=[-1.,1.]
const FROST:=Color("bdd4c8")
const GLOW_WARM:=Color("f9e7c7")
const PROBE:=Color("b1ebc2")
const GLOSS:=Color("586566")
const LETTER:=Color("dfdece")
const OAK:=Color("95644e")
const OCEAN:=Color("495755")
const LACQUER:=Color("e0ded1")
const NAVY:=Color("2a363b")
const ALERT:=Color("e64a3d")
const KELP:=Color("536758")
const BERRY:=Color("772f33")
const DUST:=Color("707776")
const COURT:=Color("b8b4a5")
# UV.y normally holds polish. Special finishes get a separate surface model.
const PIER_STEEL:=2.
const SCREEN:=3.
const BRUSHED:=4.
const WATER:=5.
const GLASS_PANEL:=6.
const RUNNING_LIGHT:=7.
const FLOOR_STONE:=8.
const ALARM_LAMP:=9.
const SCANNER:=10.
const READOUT:=11.
const TILES:=12.
const OPEN_ENDS:=[1,3,9]
var walls:Array[Rect2]=[]
var lamps:Array=[]
var _tier:=1
var _id:=0
var _alarm:=false
var _span:=2.
var _stop:=Vector3.ZERO
var joined:=false

# On low power spend segments on the silhouettes of large fans and
# pressure seals. The much smaller fittings retain their end caps.
func _cyl(a:Vector3,b:Vector3,r:float,col:Color,n:int=8,top:float=-1.,polish:float=.25,lamp:float=.0)->void:
	if _tier==0:n=mini(n,5 if r<.089 else (7 if r<.41 else 11))
	super._cyl(a,b,r,col,n,top,polish,lamp)

func _rim(p:Vector3,normal:Vector3,r:float,w:float,col:Color,n:int=18,trim:bool=false,lamp:float=.0)->void:
	if _tier==0:n=mini(n,9 if r<.588 else (14 if r<1.59 else 22))
	super._rim(p,normal,r,w,col,n,trim,lamp)

func build(link:int,tier:int,alerted:bool,path:Array[Vector3],w:float)->void:
	_tier=tier;_id=link;_span=w;_alarm=alerted
	_stop=path.back()
	match link:
		0:_warehouse()
		1:_bridge()
		2:_sluice(path)
		4:_atrium(path)
		6:_airlock()
		8:_blowdown(path)
		9:_service(path)
		10:_observatory()
	# Back of the door just walked through. Far enough behind the shoulder
	# camera for the initial look over the first room.
	if link==3:return
	if link!=4:
		_doorframe(Vector3(.0,.0,4.47),-Z,w+.51,Color("363f40"),"",true)
	else:_doorframe(Vector3(.0,.0,4.47),-Z,2.2,TIN,"",true)
	if link in OPEN_ENDS:return
	var color:Color={0:KELP,2:OXIDE,4:OXIDE,6:SURGICAL,8:TEAL,10:NAVY}[link]
	var name:String={0:"07",2:"P4",4:"F2",6:"B1",8:"B2",10:"03"}[link]
	_doorframe(_stop+(-Z if link!=4 else Z)*.31,-Z if link==4 else Z,w+.65,color,name,false,true)
const TravelSurface=preload("res://world/travel_surface.gd")
var _tree:TriangleMesh
func prepare_hits()->void:
	_tree=TravelSurface.build(_p,_faces)

func finish()->ArrayMesh:
	var result:=_out()
	TravelSurface.attach(result,_tree)
	_tree=null
	return result
func leaf(sign_x:float,last:bool)->ArrayMesh:
	var clean:=_id in [6,10]
	var tone:Color=(Color("ced2c9") if _id==6 else Color("697775")) if clean else KELP
	if _id==4:tone=Color("8a4039")
	if _id==2:tone=OXIDE
	if _id==8:tone=TEAL
	var size:float=.625
	_chamfer(Y*1.444,Vector3(2.*size-.006,2.882,.137),.021,.016,tone)
	# A rebated seal overlaps the clearance between the two moving leaves.
	if sign_x<.0:_box(Y*1.444+X*size-Z*.052,Vector3(.047,2.878,.079),INK)
	_box(Y*1.438-X*sign_x*.602+Z*.076,Vector3(.041,2.875,.027),INK)
	_box(Y*.212+Z*.081,Vector3(1.19,.353,.028),TIN,.77)
	_box(Y*2.735+Z*.081,Vector3(1.19,.093,.022),ASH)
	if clean:
		# Smooth stainless skins, a seam with magnetic contacts, and an
		# engraved stripe visible at ground level during approach.
		_box(Y*1.708+Z*.074,Vector3(1.223,1.016,.021),tone.darkened(.37),BRUSHED)
		_box(Y*1.727+Z*.092,Vector3(1.162,.804,.025),NAVY,.73)
		_box(Y*1.727+Z*.109,Vector3(1.114,.753,.008),GLASS,GLASS_PANEL)
		_box(Y*1.588+Z*.119,Vector3(1.112,.033,.012),FROST,.44,.22)
		_box(Y*.747+Z*.071,Vector3(1.217,.065,.016),NAVY)
		_box(Y*.624+Z*.072,Vector3(1.217,.013,.016),NAVY)
		for h:float in [.231,.943,2.437]:
			var a:=Y*h-X*sign_x*.511+Z*.083
			_box(a,Vector3(.107,.135,.072),TIN,BRUSHED)
			_box(a+Z*.041,Vector3(.072,.084,.027),ASH)
		_box(X*sign_x*.525+Y*1.72+Z*.121,Vector3(.024,.741,.014),PROBE,.11,.92)
	else:
		var q:=Y*1.892+Z*.085
		_box(q,Vector3(.717,.811,.043),GRAPHITE)
		_box(q+Z*.025,Vector3(.633,.743,.029),TIN,BRUSHED)
		_box(q+Z*.043,Vector3(.574,.699,.018),GLASS,GLASS_PANEL)
		for i in 5:
			_box(q+X*(i-2)*.107+Z*.058,Vector3(.012,.698,.012),TIN,.46)
		for i:float in [.457,1.31,2.41]:
			_box(Y*i+Z*.07,Vector3(1.186,.068,.048),tone.darkened(.39))
			_box(Y*i+Z*.097,Vector3(1.036,.016,.009),METAL,.63)
		var handle:=Y*1.195-X*sign_x*.388+Z*.122
		for t:float in PAIR:
			_box(handle+Y*t*.169,Vector3(.092,.118,.14),GRAPHITE,.34)
		_cyl(handle+Y*.191+Z*.091,handle-Y*.191+Z*.091,.029,ZINC,9,-1.,.76)
		if _tier>0:
			for a:float in PAIR:
				for b:float in PAIR:
					_cyl(q+X*a*.325+Y*b*.378,q+X*a*.325+Y*b*.378+Z*.04,.014,ZINC,6)
	if last:
		var lash:=X*sign_x*.31+Y*2.553+Z*.095
		_box(lash,Vector3(.316,.071,.031),SHADE)
		_box(lash+Z*.019,Vector3(.283,.048,.009),PROBE,READOUT,.81)
	return _out()

# Place locally modelled fittings at arbitrary headings. The entry portal,
# stair landings and safety windows reuse these pieces on opposite faces.
func _to_world(start:int,at:Vector3,normal:Vector3)->void:
	var side:=Y.cross(normal)
	for i in range(start,_p.size()):
		var p:=_p[i]
		_p[i]=at+side*p.x+Y*p.y+normal*p.z
		var n:=_n[i]
		_n[i]=side*n.x+Y*n.y+normal*n.z

func _glow(p:Vector3,color:Color,r:float)->void:
	lamps.append([p,color,r])

func _indicator(p:Vector3,axis:Vector3,tone:Color,alarm:bool=false)->void:
	_cyl(p-axis*.082,p+axis*.041,.16,INK,10)
	_cyl(p+axis*.039,p+axis*.083,.136,TIN,10,-1.,.7)
	_cyl(p+axis*.081,p+axis*.145,.113,tone,10,.096,ALARM_LAMP if alarm else .56,.84)
	_rim(p+axis*.087,axis,.119,.015,GRAPHITE,12)
	if _tier>0:
		for t:float in PAIR:
			var side:=Y.cross(axis)
			_cyl(p+axis*.144+side*t*.061-Y*.099,p+axis*.144+side*t*.061+Y*.099,.007,DUST,5)
	_glow(p+axis*.172,tone,.618)

func _doorframe(at:Vector3,normal:Vector3,w:float,tone:Color,code:String,closed:bool,terminal:bool=false)->void:
	var start:=_p.size()
	if terminal:
		# The pressure casing continues past both jambs. The other side of
		# the transition must never be visible outside the doorway.
		for sign_x:float in PAIR:
			_box(X*sign_x*(w+2.15)+Y*1.22-Z*.14,Vector3(4.32,6.54,.34),tone.darkened(.43))
			_box(X*sign_x*(w+.071)+Y*1.91+Z*.058,Vector3(.147,4.43,.088),GRAPHITE)
			_box(X*sign_x*(w+.301)+Y*1.924+Z*.054,Vector3(.223,3.776,.073),tone.darkened(.31))
			for k in 6:_box(X*sign_x*(w+.311)+Y*(.312+k*.617)+Z*.116,Vector3(.059,.104,.057),TIN)
	for sign_x:float in PAIR:
		var side:=X*sign_x
		var flange:=w-1.25
		var center:=side*(1.25+flange*.5)
		_box(center+Y*2.06-Z*.317,Vector3(flange,4.14,.115),ASH)
		_box(center+Y*2.06+Z*.239,Vector3(flange,4.14,.095),tone)
		_box(center+Y*.164+Z*.293,Vector3(flange,.331,.042),tone.darkened(.41))
		for j in 6:
			_box(center+Y*(.428+.113*j)+Z*.29,Vector3(flange,.011,.014),tone.darkened(.34))
		if closed:_box(side*.63+Y*1.46,Vector3(1.26,2.96,.26),tone.darkened(.21))
		var runner:=side*1.202
		_box(runner+Y*1.49-Z*.184,Vector3(.126,2.998,.091),TIN)
		_box(runner+Y*1.51+Z*.206,Vector3(.163,3.01,.094),GRAPHITE)
		_box(runner+Y*2.205+Z*.26,Vector3(.054,.826,.026),LIGHT,.34,.77)
	_box(Y*3.534,Vector3(w*2.,1.239,.54),tone.darkened(.24))
	_frame(Vector3.ZERO,1.262,tone.lightened(.063))
	# A recessed sill, dust curtains and a back panel show through the
	# split doors while the next interior is being unloaded and loaded.
	if terminal and not joined:
		_box(-Y*.143-Z*1.274,Vector3(2.71,.282,2.98),GRAPHITE)
		_box(Y*1.52-Z*2.594,Vector3(3.01,3.212,.294),INK)
		for side:float in PAIR:
			_box(X*side*1.307+Y*1.52-Z*1.34,Vector3(.128,3.135,2.327),VENT)
			_box(X*side*1.225+Y*1.52-Z*1.074,Vector3(.043,2.794,.087),FROST,.38,.617)
			_box(X*side*.772+Y*.009-Z*1.383,Vector3(.067,.012,2.674),TIN)
	if code!="":
		var board:=Y*3.467+Z*.314
		_box(board,Vector3(2.059,.534,.095),GRAPHITE)
		_box(board+Z*.044,Vector3(2.017,.491,.025),tone.darkened(.24))
		_print(board+Z*.061,X,Y,code,.319,PEARL)
		for sign_x:float in PAIR:
			var s:=X*sign_x
			_box(board+s*.811+Z*.066,Vector3(.094,.409,.02),PROBE,READOUT,.74)
		if _tier>0:
			for a:float in PAIR:
				for b:float in PAIR:
					var q:=board+X*a*.94+Y*b*.201+Z*.064
					_cyl(q,q+Z*.017,.014,ZINC,6)
	_to_world(start,at,normal)
	_glow(at+Y*3.47+normal*.42,PROBE,.924)
	if not closed:_indicator(at+Y*3.43+Y.cross(normal)*1.47+normal*.31,normal,ALERT if _alarm else PROBE,true)

func _arrow(p:Vector3,forward:Vector3,w:float,col:Color,light:float=.0)->void:
	var side:=forward.cross(Y)
	for s:float in PAIR:
		var b:=p+side*s*w*.544-forward*w*.17
		var a:=p+forward*w*.25
		_quad(a,b,b-forward*w*.145,a-forward*w*.145,col,.381,light)

func _rail(a:Vector3,b:Vector3,side:Vector3,tone:Color,rails:int=2)->void:
	var count:=ceili(a.distance_to(b)/1.88)
	var slope:=b-a
	_stick(a+Y*.108,b+Y*.108,.065,.169,ASH)
	_stick(a+Y*.179,b+Y*.179,.076,.019,tone)
	for i in count+1:
		var p:=a+slope*(float(i)/count)
		_box(p+Y*.079,Vector3(.151,.157,.137),INK)
		if _tier==0:
			_box(p+Y*.666,Vector3(.062,1.122,.062),tone)
			continue
		_cyl(p+Y*.167,p+Y*1.196,.036,tone,8)
		_cyl(p+Y*.16,p+Y*.306,.057,GLOSS,8)
		_cyl(p+Y*1.057,p+Y*1.193,.049,DUST,8)
		_cyl(p+Y*1.133,p+Y*1.237,.047,ZINC,8)
		_box(p+Y*.468+side*.038,Vector3(.083,.171,.069),tone.darkened(.23))
		if _tier>0:
			for offset:float in PAIR:_cyl(p+Y*.136+side*offset*.057,p+Y*.172+side*offset*.057,.011,TIN,5)
	for j in rails:
		var h:=.314+.59*(j+.5)/rails
		_cyl(a+Y*h,b+Y*h,.019,tone,7)
	_cyl(a+Y*1.198,b+Y*1.198,.041,ZINC,8,-1.,.71)

func _slab(x0:float,x1:float,z0:float,z1:float,h:float,tone:Color,gloss:float=FLOOR_STONE)->void:
	var center:=Vector3(.5*(x0+x1),h-.118,.5*(z0+z1))
	var w:=absf(x1-x0)
	var depth:=absf(z1-z0)
	_box(center-Y*.017,Vector3(w,.225,depth),ASH)
	_box(center+Y*.092,Vector3(w,.052,depth),tone,gloss)

func _flight(a:Vector3,b:Vector3,width:float,tone:Color)->void:
	var rise:=b.y-a.y
	var count:=roundi(absf(rise)/.185)
	var forward:=(b-a).slide(Y).normalized()
	var side:=forward.cross(Y)
	var total:=b-a
	var depth:=total.slide(Y).length()/count
	var sign_y:=signf(rise)
	var tread:=(total/count)
	_stick(a-Y*.211,b-Y*.211,2.*width,.3,GRAPHITE)
	for i in count:
		var center:=a+tread*(i+.5)
		var plate:=center-Y*.081
		var first:=_p.size()
		_prism(plate,side*width,Y*.081,forward*depth*.5,STEEL,.37)
		_prism(center-Y*.018,side*(width-.08),Y*.018,forward*(depth*.5-.011),tone,.53)
		# Contact darkening at the actual riser of each flight. It travels
		# with the geometry and survives the battery shadow-map cutoff.
		for corner in range(first,_p.size()):
			var back:=clampf(.5+(_p[corner]-center).dot(forward)*sign_y/depth,.0,1.)
			var occlusion:=.35*back if _n[corner].y>.5 else .12+.19*back
			_c[corner]=_c[corner].darkened(occlusion)
		var front:=center-forward*(depth*.5-.023)*sign_y
		_prism(front-Y*.017,side*(width-.086),Y*.022,forward*.042,METAL,.762)
		_prism(front+forward*.068*sign_y+Y*.004,side*(width-.137),Y*.006,forward*.023,INK)
		for s:float in PAIR:
			var guard:=center+side*s*(width-.26)
			_prism(guard+Y*.006,side*.113,Y*.008,forward*(depth*.5-.033),DUST.darkened(.31))
			_prism(guard+Y*.016-forward*.073*sign_y,side*.101,Y*.006,forward*.044,LIGHT,.56,.355)
	for s:float in PAIR:
		var foot:=side*s*(width-.074)
		var light:=side*s*(width-.166)+Y*.139
		_stick(a+foot-Y*.05,b+foot-Y*.05,.136,.39,ASH)
		_stick(a+light,b+light,.026,.037,GLOW_WARM,.397,.863)
		_rail(a+foot,b+foot,-side*s,RAIL if rise>0. else KELP)

func _grid_light(p:Vector3,wide:float,col:Color)->void:
	_box(p,Vector3(wide+.087,.126,.237),GRAPHITE)
	_box(p-Y*.046,Vector3(wide+.062,.079,.226),TIN,.419)
	for i:float in PAIR:
		_box(p-Y*.087+Z*i*.048,Vector3(wide,.024,.076),col,.51,.948)
		_box(p+X*i*(wide*.5-.066)-Y*.044,Vector3(.053,.135,.237),ASH)
	_glow(p-Y*.166,col,wide*.67)

func _wheel(at:Vector3,normal:Vector3,r:float,tone:Color)->void:
	_cyl(at-normal*.143,at+normal*.033,.137*r,ZINC,8)
	_rim(at,normal,r,.071*r,tone,18)
	var side:=Y.cross(normal)
	for i in 5:
		var a:=TAU*i/5.
		_cyl(at,at+(Y*sin(a)+side*cos(a))*r,.048*r,tone,6)
	_cyl(at+normal*.075,at+normal*.129,.134*r,INK,7)
	_box(at+normal*.113,Vector3(.046,.046,.046),ZINC,.41)

func _pressure(p:Vector3,n:Vector3,r:float,rot:float)->void:
	var side:=Y.cross(n)
	_cyl(p-n*r*.721,p+n*r*.078,r*1.14,GRAPHITE,18)
	_cyl(p+n*r*.087,p+n*r*.226,r,LINEN,18)
	_rim(p+n*r*.25,n,r*1.08,r*.073,TIN,18)
	var q:=p+n*r*.243
	for i in (11 if _tier>0 else 5):
		var angle:=i*PI*1.39/(10. if _tier>0 else 4.)-.69*PI
		var dir:=side*sin(angle)+Y*cos(angle)
		_stick(q+dir*r*.781,q+dir*r*.913,.015,.014,GRIME)
	var needle:=side*sin(rot)+Y*cos(rot)
	_cyl(q+n*.015,q+n*.015+needle*r*.773,r*.028,OXIDE,4)
	_cyl(q+n*.017,q+n*.029,r*.076,INK,6)

func _box_bank(p:Vector3,normal:Vector3,count:int,shade:Color)->void:
	var start:=_p.size()
	for i in count:
		var q:=X*(i-.5*(count-1))*.685
		_box(q+Y*1.08,Vector3(.684,2.16,.353),shade.darkened(.20))
		_box(q+Y*1.101+Z*.184,Vector3(.644,2.026,.036),shade,.382)
		_box(q+Y*1.708+Z*.206,Vector3(.544,.427,.028),GRAPHITE)
		var screen:=q+Y*1.776+Z*.224
		_box(screen,Vector3(.417,.209,.011),Color("405451"),SCREEN,.54)
		for j in 4:
			var led:=q+X*(j-1.5)*.091+Y*1.549+Z*.221
			_box(led,Vector3(.045,.021,.013),PROBE if (j+i)%4 else ALERT,.22,.78)
		_box(q+X*.222+Y*1.068+Z*.226,Vector3(.053,.279,.052),ASH)
		_box(q+X*.222+Y*1.068+Z*.262,Vector3(.033,.198,.043),ZINC,.87)
		_box(q+X*.041+Y*1.289+Z*.203,Vector3(.21,.105,.016),COURT)
		_box(q+X*.044+Y*1.303+Z*.216,Vector3(.117,.023,.007),INK)
		for j in (8 if _tier>0 else 4):
			var vent:=q+Y*(.21+.026*j)+Z*.207
			_box(vent,Vector3(.393,.015,.014),SHADE)
	_to_world(start,p,normal)


func _mark_turn(p:Vector3,along:Vector3,across:Vector3)->void:
	var q:=p+Y*1.677
	var x:=Y.cross(across)
	_prism(q,x*.862,Y*.418,across*.046,ASH)
	_prism(q+across*.047,x*.814,Y*.38,across*.024,GRAPHITE)
	# Directional route tape on the end wall is visible around the bend.
	for k in 3:
		var apex:=q+along*(.505-k*.416)+across*.086
		for s:float in PAIR:
			_stick(apex,apex+Y*s*.23-along*.215,.076,.069,FROST,.32,.793)
	_prism(p+Y*2.158,x*.913,Y*.032,across*.082,TIN)
	_glow(q+across*.18,PROBE,.654)

func _locker_wall(p:Vector3,n:Vector3,count:int,tone:Color)->void:
	var start:=_p.size()
	for i in count:
		var col:=tone.darkened(.028*((i*3)%4))
		var t:=X*(i-.5*(count-1))*.677
		_box(t+Y*1.27,Vector3(.671,2.54,.45),col,.57)
		_box(t+Y*1.269+Z*.231,Vector3(.588,2.379,.028),col.lightened(.115),.5)
		_box(t+Y*1.393+Z*.261+X*.194,Vector3(.091,.268,.061),INK,.68)
		_box(t+Y*1.411+Z*.296+X*.194,Vector3(.043,.196,.043),ZINC,.58)
		for h:float in [.271,2.099]:
			for j in 5:_box(t+Y*(h+.04*j)+Z*.25,Vector3(.372,.017,.011),STEEL)
		_box(t+Y*1.895+Z*.249,Vector3(.19,.097,.021),ASH)
		_box(t+Y*1.895+Z*.264,Vector3(.143,.066,.006),TIN)
		if _tier>0:
			for h:float in [.259,2.271]:
				_box(t-X*.297+Y*h+Z*.254,Vector3(.064,.102,.062),TIN)
	_to_world(start,p,n)

func _shutter(p:Vector3,n:Vector3,width:float,h:float)->void:
	var first:=_p.size()
	for i:float in PAIR:
		var q:=X*i*(width*.5+.1)
		_box(q+Y*h*.5,Vector3(.197,h,.316),STEEL)
		_box(q+Y*h*.5+Z*.168,Vector3(.051,h,.041),INK)
		_box(q+Y*.521+Z*.208,Vector3(.156,1.042,.15),OXIDE)
	var plates:=ceili(h/.166)
	for k in plates:
		var cell:=Y*(h/plates*(k+.5))
		_box(cell,Vector3(width,h/plates,.121),STEEL.darkened(.038*(k%4)),.422)
		_box(cell+Z*.063-Y*.056,Vector3(width,.033,.048),ASH)
		_box(cell+Z*.079-Y*.031,Vector3(width,.019,.041),TIN,.68)
	_box(Y*h,Vector3(width+.26,.226,.381),GRAPHITE)
	_box(Y*.058,Vector3(width,.102,.161),INK)
	for i in 6:
		var q:=X*(i-2.5)*width/6.+Y*.622+Z*.117
		_quad(q-X*.161,q+X*.121,q+X*.246+Y*.217,q-X*.036+Y*.217,OXIDE)
	_to_world(first,p,n)

func _warehouse()->void:
	var w:=_span
	var a:=4.2
	var bend:=-7.2
	var low:=bend-w
	var high:=bend+w
	var last:=-16.12
	_slab(-w,w,high,4.75,.0,Color("7a7971"))
	_slab(-w,a+w,low,high,.0,Color("7a7971"))
	_slab(a-w,a+w,last,low,.0,Color("7a7971"))
	# An inspection sorter pushes freight left as the agent turns right.
	var belt:=Vector3(.13,.76,low+.311)
	_box(belt-Y*.431-Z*.334,Vector3(3.67,.87,.592),SHADE)
	_box(belt-Y*.017,Vector3(3.74,.168,.47),ASH)
	for i in (30 if _tier else 18):
		var spacing:=3.52/(30. if _tier else 18.)
		var axle:=belt+X*(-1.76+spacing*(i+.5))+Y*.073
		_cyl(axle+Z*.234,axle-Z*.234,spacing*.397,TIN,7,-1.,.64)
	for i in 3:
		var parcel:=belt+X*(-1.296+i*.92)+Y*.121
		_case(parcel,.677,.513 if i!=1 else .753,.398,PLY if i%2==0 else PINE)
	walls.append(Rect2(-1.793,low,3.814,.622))
	for side:float in PAIR:
		var p:=Vector3(w*side,0.,.5*(4.53+high))
		_box(p+X*side*.194+Y*2.477,Vector3(.288,5.291,4.53-high),CEMENT.darkened(.198))
		_box(p+Y*.69,Vector3(.103,1.376,4.53-high),PINE)
		_box(p+Y*1.254-X*side*.054,Vector3(.066,.033,4.53-high),TIN)
		_box(p+Y*.125-X*side*.036,Vector3(.064,.237,4.53-high),GRAPHITE)
		var q:=Vector3(a+w*side,.0,.5*(low+last))
		_box(q+Y*2.441+X*side*.102,Vector3(.182,4.98,low-last),PINE)
		for j in 13:
			_box(q+Z*(j-6)*.502+Y*2.45,Vector3(.081,4.8,.062),STEEL)
		_box(q+Y*.696-X*side*.142,Vector3(.227,.054,low-last),RAIL)
		_box(q+Y*1.03-X*side*.117,Vector3(.183,.026,low-last),TIN)
		_box(q+Y*.106-X*side*.104,Vector3(.22,.226,low-last),INK)
		if side>0.:
			_shutter(Vector3(a+w-.034,0.,-12.15),-X,4.73,3.42)
			_box_bank(Vector3(w+.084,0.,-.78),-X,4,STEEL)
		else:
			_locker_wall(Vector3(-w-.12,.0,-.614),X,5,PINE)
			_box_bank(Vector3(a-w+.021,.0,-12.99),X,4,DUST)
		_cyl(p+X*side*(-.32)+Y*4.553+Z*5.,p+X*side*(-.32)+Y*4.553-Z*8.8,.156,TIN,12)
		for j in 6:
			_box(p-X*side*.32+Y*4.553+Z*(4.-2.44*j),Vector3(.373,.364,.097),GRIME)
		_box(p-X*side*.76+Y*.008,Vector3(.065,.013,4.53-high),PEARL,.17,.084)
		_box(q-X*side*.476+Y*.008,Vector3(.069,.013,low-last),PEARL,.17,.084)
	_box(Vector3(2.1,4.993,-5.961),Vector3(9.,.322,21.541),VENT)
	_box(Vector3(-w-.133,2.458,bend),Vector3(.25,5.,4.491),PINE)
	_box(Vector3(a+w+.119,2.458,bend),Vector3(.249,5.,4.491),CEMENT)
	_box(Vector3(.0,2.487,low-.133),Vector3(w*2.,5.,.24),CEMENT.darkened(.29))
	_box(Vector3(a,2.487,high+.124),Vector3(w*2.,5.,.24),TARP)
	_shutter(Vector3(-w+.012,.0,bend),X,3.612,3.399)
	_mark_turn(Vector3(.0,.53,low+.046),X,Z)
	_arrow(Vector3(.38,.017,bend),X,.94,LETTER,.175)
	_arrow(Vector3(a,.017,bend-.68),-Z,.94,LETTER,.175)
	# Overhead rail and transfer hook outside the pedestrian lane.
	for z:float in [-8.76,-6.91]:
		_box(Vector3(2.1,4.337,z),Vector3(8.725,.357,.117),OXIDE)
		_box(Vector3(2.1,4.166,z),Vector3(8.725,.095,.391),ASH)
		for k in 6:_box(Vector3(-1.661+k*1.351,4.597,z),Vector3(.14,.561,.142),TIN)
	var trolley:=Vector3(5.69,4.317,-7.827)
	_box(trolley,Vector3(.449,.45,2.381),STEEL)
	_box(trolley-Y*.288,Vector3(.691,.414,.994),RAIL)
	for i:float in PAIR:_cyl(trolley+X*i*.226-Y*.41,trolley+X*i*.226-Y*1.668,.028,GRIME,6)
	_box(trolley-Y*1.698,Vector3(.56,.28,.36),ASH)
	_rim(trolley-Y*1.958,Z,.176,.041,TIN,9)
	_doorframe(Vector3(.0,.0,-3.96),Z,w+.043,STEEL,"02",false)
	for p:Vector3 in [Vector3(0.,3.89,.74),Vector3(.28,3.916,-6.52),Vector3(4.2,3.825,-11.886),Vector3(4.2,3.82,-15.37)]:
		_grid_light(p,1.681,GLOW_WARM)
	for j in 4:
		var position:=Vector3(a+(w-.191),1.28+j*.19,-6.73)
		_cyl(position+Z*1.41,position-Z*1.66,.046,ASH,7)
		_cyl(position-Z*.935,position-Z*1.035,.079,DUST,7)
	_indicator(Vector3(a+w-.063,2.165,bend),-X,PROBE)

# The bridge overlooks the pier from several floors up. Retain dock
# silhouettes there, but omit the individual bolts, cable turns and
# guardrail posts used when standing directly next to the same equipment.
func _dock_reel(p:Vector3,size:float)->void:
	if _id!=1 and _tier>0:
		super._dock_reel(p,size)
		return
	var r:=.415*size
	var a:=p+Y*r
	_cyl(a-Z*r*.7,a+Z*r*.7,r*.82,GRIME,8)
	for s:float in PAIR:
		var end:=a+s*Z*r*.732
		_cyl(end-Z*r*.082,end+Z*r*.082,r,PLY,9)
		_cyl(end,end+Z*r*.172*s,r*.292,ASH,6)

func _plant_tank(p:Vector3,h:float,r:float,tone:Color)->void:
	if _id!=1 and _tier>0:
		super._plant_tank(p,h,r,tone)
		return
	var crown:=p+Y*h
	_cyl(p,crown,r,tone,10)
	_cyl(crown-Y*.331,crown,r+.159,GRAPHITE,10)
	_cyl(crown,crown+Y*.718,r,TIN,10,r*.181)
	_cyl(crown+Y*.624,crown+Y*1.522,r*.166,ASH,7)

func _bridge()->void:
	var width:=_span
	var foot:=Vector3(.0,.0,-3.2)
	var crest:=Vector3(.0,1.34,-11.8)
	var final:=Vector3(.0,1.34,-18.49)
	_slab(-width,width,-3.2,4.66,.0,STEEL,PIER_STEEL)
	_stick(foot-Y*.12,crest-Y*.12,width*2.,.235,STEEL,PIER_STEEL)
	_slab(-width,width,final.z,crest.z,1.34,STEEL,PIER_STEEL)
	# Three structural spans with expansion joints and storm drainage.
	for l in [[Vector3(.0,.0,4.6),foot],[foot,crest],[crest,final]]:
		var low:Vector3=l[0]
		var high:Vector3=l[1]
		var d:=high-low
		var count:=ceili(d.length()/.542)
		for j in count+1:
			var step:=low+d*(float(j)/count)
			_box(step-Y*.021,Vector3(3.642,.053,.043),DUST,.677)
		for sign_x:float in PAIR:
			var s:=X*sign_x
			var edge:=s*(width-.109)
			_rail(low+edge,high+edge,-s,STEEL,3)
			_stick(low+edge-Y*.322,high+edge-Y*.322,.416,.47,ASH)
			_stick(low+edge-s*.066+Y*.15,high+edge-s*.066+Y*.15,.066,.054,GLOW_WARM,.21,.75)
			_stick(low+edge-s*.325+Y*.014,high+edge-s*.325+Y*.014,.069,.014,LETTER,.142)
	for j in 7:
		var z:=3.68-j*3.52
		var rise:=clampf((-z-3.2)/8.6,.0,1.)*1.34
		for side:float in PAIR:
			var post:=Vector3(side*2.128,rise,z)
			_box(post+Y*1.777,Vector3(.189,4.73,.173),OXIDE)
			for f:float in PAIR:
				_box(post+Y*1.789+Z*.101*f,Vector3(.357,4.768,.033),RAIL)
				_stick(post+Y*2.966,post+Y*4.071-X*side*1.069,.134,.126,OXIDE)
			if j<6:
				var lift:=clampf((-(z-3.52)-3.2)/8.6,.0,1.)*1.34-rise
				var end:=post-Z*3.52+Y*lift
				_stick(post+Y*.321,end+Y*3.692,.096,.071,STEEL)
				_stick(post+Y*3.692,end+Y*.321,.096,.071,STEEL)
				_stick(post+Y*3.76,end+Y*3.76,.187,.217,OXIDE)
				if j%2==0:
					_stick(post+Y*4.111,end+Y*4.111,.345,.387,ASH)
					_box(post+Y*4.585+X*side*.16,Vector3(.171,.736,.189),INK)
					_cyl(post+Y*4.973+X*side*.16,post+Y*5.19+X*side*.16,.103,ALERT,8,.081,.4,.98)
			_box(post+Y*.621,Vector3(.34,.977,.292),STEEL)
			if j in [1,4,6]:
				_box(Vector3(post.x,(rise-6.15)*.5,z),Vector3(.391,rise+6.08,.407),ASH)
				_box(post-Y*.447,Vector3(.739,.19,.844),TIN)
				_box(post+Y*3.241-X*side*.156,Vector3(.201,.507,.317),INK)
				var lit:=post+Y*3.218-X*side*.268
				_box(lit,Vector3(.026,.392,.263),FROST,.18,.98)
				_glow(lit-X*side*.17,FROST,.83)
		_box(Vector3(.0,rise+4.059,z),Vector3(4.696,.201,.316),RAIL)
	for j in 2:
		var z:float=2.06-17.66*j
		var climb:float=1.34*j
		_box(Vector3(.0,climb+4.261,z),Vector3(5.292,.234,5.6),GRAPHITE)
		for k in 15:_box(Vector3(.0,climb+4.087,z+(k-7)*.344),Vector3(5.31,.121,.061),TIN)
		_grid_light(Vector3(.0,climb+3.797,z),2.471,GLOW_WARM)
	for j in 3:
		_arrow(Vector3(.02,.0,-2.02 if j==0 else -12.91-j)+Y*(.018+1.34*minf(j,1.)),-Z,.792,LETTER,.145)
	# Looking down between the trusses reveals a wet working port. Rows of
	# tractors and bonded containers sit well below the crossing, under a crane.
	_box(Vector3(.0,-5.734,-6.27),Vector3(73.,.47,56.),SLATE,WATER)
	for sign_x:float in PAIR:
		var s:=X*sign_x
		_box(s*11.36-Y*5.61-Z*9.87,Vector3(14.692,.493,57.),TARP,PIER_STEEL)
		# The inspection yard supplies its own cargo, lamps and perimeter.
		for j in (7 if joined else 9):
			var q:=s*9.41-Z*(3.92*j-7.6)-Y*5.33
			_box(q+s*5.8+Y*2.703,Vector3(.22,5.41,3.431),SLATE)
			var count:=1+int(abs(sin(j*2.197+sign_x))*3.5)
			for m in count:
				var col:Color=[PINE,OXIDE,TIN,COAT,ASH][posmod(j+2*m,5)]
				var box:=q+s*(1.777 if j%2 else -.418)+Y*(1.205+2.362*m)
				_box(box,Vector3(6.34,2.34,2.62),col)
				for ang:float in PAIR:
					_box(box+Y*ang*1.117,Vector3(6.39,.079,2.746),col.darkened(.199))
					_box(box+X*ang*3.113,Vector3(.119,2.365,2.746),col.lightened(.116))
				if _tier:
					for k in 18:_box(box+X*.328*(k-8.5)+Z*1.343,Vector3(.071,2.238,.049),col.darkened(.121))
		var st:=_p.size()
		_factory(s)
		_to_world(st,Vector3(.0,-3.617,3.749)+(s*4. if joined else Vector3.ZERO),Z)
		for j in (3 if joined else 4):
			var pole:=s*5.123-Y*5.49-Z*(8.441*j-1.683)
			_cyl(pole,pole+Y*11.2,.161,STEEL,8,.084)
			_box(pole+Y*11.341,Vector3(.577,.472,.751),GRAPHITE)
			_box(pole+Y*11.108,Vector3(.525,.036,.694),LIGHT,.47,.89)
			_glow(pole+Y*11.052,LIGHT,.87)
	if joined:return
	_gantry(Vector3(.0,1.33,-31.7),10.12,RAIL)
	_gantry(Vector3(9.51,-2.63,-39.1),7.24,OCEAN)
	_port_skyline()
# Steel flights wind around a moving counterweight. The support girders
# line up with each real landing; infill windows reveal the entire shaft.
func _atrium(path:Array[Vector3])->void:
	var w:=_span
	_slab(-w,w,-2.8,4.59,.0,CEMENT)
	_slab(-w,5.4+w,-11.-w,-8.8,3.,CEMENT)
	_slab(5.4-w,5.4+w,-2.8,_stop.z+.4,6.,CEMENT)
	_flight(path[1],path[2],w,Color("928e84"))
	_flight(path[5],path[6],w,Color("9e9383"))
	# A grid of backlit prismatic glass looks over the harbour.
	var wall_color:=Color("7d736a")
	var stone:=Color("948778")
	for side:float in PAIR:
		var s:=X*side
		var x:=2.7+side*5.32
		var mid:=Vector3(x,2.65,-4.257)
		_box(mid+s*.136,Vector3(.26,22.66,19.745),wall_color)
		for k in 7:
			var q:=mid+Z*(k*2.791-8.583)
			_box(q-s*.183,Vector3(.329,22.636,.216),STEEL,.36)
			_box(q-s*.363,Vector3(.103,22.638,.339),TIN,.46)
			for j in 5:
				var cell:=q+Y*(j*4.187-8.374)+Z*1.393
				_box(cell-s*.071,Vector3(.159,4.029,2.568),NAVY)
				if side<0.:
					_box(cell-s*.185,Vector3(.185,3.562,2.478),GLOSS,GLASS_PANEL)
					for rib in 3:
						_box(cell-s*.295+Z*.618*(rib-1.),Vector3(.057,3.723,.052),DUST)
					_box(cell-s*.312+Y*.56,Vector3(.083,.062,2.469),METAL,.72)
				else:
					var tint:=wall_color if k%2 else stone
					_box(cell-s*.184,Vector3(.12,3.94,2.373),tint,.46)
					_box(cell-s*.257-Y*1.463,Vector3(.071,.061,2.273),GRIME)
					_box(cell-s*.273-Y*1.543,Vector3(.072,.051,2.293),METAL,.57)
					if (j+k)%3!=0:
						_box(cell-s*.307+Y*.174,Vector3(.18,2.726,.128),GRAPHITE)
						_box(cell-s*.405+Y*.174,Vector3(.047,2.606,.072),GLOW_WARM,.41,.96)
						_glow(cell-s*.473+Y*.55,GLOW_WARM,.583)
		for j in 5:
			var runner:=mid-s*.411+Y*(j*4.187-6.287)
			_box(runner,Vector3(.232,.241,20.136),STEEL)
			_box(runner-Y*.112,Vector3(.29,.061,20.163),TIN)
	# Landing shields and trim wrap the edge of each distinct slab.
	for side:float in PAIR:
		var bank:=Vector3(2.7+side*4.433,3.,-8.88)
		_rail(bank,bank-Z*3.819,-X*side,RAIL)
		_rail(X*(side*1.756)+Z*4.43,X*(side*1.756)-Z*2.8,-X*side,RAIL)
		_rail(Vector3(5.4+side*1.756,6.,-2.8),Vector3(5.4+side*1.756,6.,_stop.z-.16),-X*side,RAIL)
		_box(bank-Z*1.93-Y*.392,Vector3(.226,.622,4.11),ASH)
	_rail(Vector3(1.76,3.,-8.936),Vector3(3.64,3.,-8.936),-Z,RAIL)
	_rail(Vector3(-1.74,3.,-12.59),Vector3(7.09,3.,-12.59),Z,RAIL)
	# Worn terrazzo landings with perimeter inlays and heel plates.
	for j in 3:
		var slab:Vector3=[Vector3(.0,.0,-1.46),Vector3(2.7,3.,-10.67),Vector3(5.4,6.,-.669)][j]
		for side:float in PAIR:
			var edge:Vector3=(Z*side*1.509 if j==1 else X*side*1.437)
			var length:=8.35 if j==1 else 2.67
			var along:=X if j==1 else Z
			var a:=slab+edge+Y*.006
			_stick(a+along*length*.493,a-along*length*.493,.042,.015,OXIDE)
			_stick(slab+edge*.927+Y*.006+along*length*.493,slab+edge*.927+Y*.006-along*length*.493,.019,.013,INK)
	# Tight central shaft, riveted cage and separated return rails.
	for sign_x:float in PAIR:
		for sign_z:float in PAIR:
			var p:=Vector3(2.7+sign_x*.571,-6.,-2.97+sign_z*1.069)
			_box(p+Y*9.77,Vector3(.114,19.54,.123),GRAPHITE)
			_box(p+X*.056*sign_x+Y*9.77,Vector3(.053,19.54,.201),TIN,.653)
			for j in 7:
				var point:=p+Y*2.854*j
				_box(point,Vector3(.219,.193,.199),STEEL)
				_box(point-X*sign_x*.562,Vector3(1.104,.097,.111),VENT)
		for j in 6:
			var p:=Vector3(2.7+sign_x*.581,j*2.854-6.,-2.97)
			_stick(p+Z*1.06,p-Z*1.06+Y*2.832,.071,.069,STEEL)
			_stick(p-Z*1.06,p+Z*1.06+Y*2.832,.053,.081,ASH)
			_box(p,Vector3(.14,.131,2.201),DUST)
		for j in 3:
			var cable:=Vector3(2.7+sign_x*.383,-6.,-2.97+(j-1)*.345)
			_cyl(cable,cable+Y*19.51,.025,INK,6)
	var enclosure:=Vector3(2.7,3.08,-13.94)
	_box(enclosure,Vector3(11.5,22.,.41),STONE_COLOR)
	_box(enclosure+Y*1.738+Z*.281,Vector3(10.77,.389,.431),RAIL)
	_box(enclosure+Y*3.184+Z*.237,Vector3(10.74,.189,.376),DUST)
	_print(enclosure+Y*2.41+Z*.221,X,Y,"F2",1.021,LETTER)
	_mark_turn(enclosure-X*2.618+Z*.539+Y*.48,X,Z)
	# The turn board stands clear of the horizontal fire main.
	for offset:float in PAIR:
		_box(enclosure-X*(2.618+offset*.647)+Z*.391+Y*2.301,Vector3(.083,.551,.258),ASH)
	_arrow(Vector3(2.43,3.009,-10.8),X,.903,LETTER,.23)
	_arrow(Vector3(5.4,3.009,-10.04),Z,.941,LETTER,.23)
	_arrow(Vector3(.0,.009,-1.71),-Z,.941,LETTER,.23)
	for j in 7:
		var bank:=enclosure+X*(j-3)*1.579
		_box(bank-Y*4.526+Z*.268,Vector3(.244,11.82,.71),STEEL)
		_box(bank+Y*6.199+Z*.268,Vector3(.208,5.786,.48),ASH)
		_box(bank+Y*5.117+Z*.469,Vector3(.088,2.78,.25),GLOW_WARM,.68,.86)
		_glow(bank+Y*5.76+Z*.711,GLOW_WARM,1.149)
	# The floor several storeys below and the skylight high above it.
	if joined:
		_box(Vector3(.255,.0,5.371),Vector3(6.61,31.,.52),TARP)
		_box(Vector3(7.845,.0,5.371),Vector3(1.21,31.,.52),TARP)
		_box(Vector3(5.4,-4.75,5.371),Vector3(3.68,21.5,.52),TARP)
		_box(Vector3(5.4,12.55,5.371),Vector3(3.68,5.9,.52),TARP)
		_grid_light(Vector3(5.4,9.451,4.918),1.84,GLOW_WARM)
		_arrow(Vector3(5.4,6.009,2.54),Z,1.,LETTER,.23)
	else:_box(Vector3(2.7,.0,5.371),Vector3(11.5,31.,.52),TARP)
	_box(Vector3(2.7,-6.31,-4.7),Vector3(14.5,.41,21.3),ASH)
	_box(Vector3(2.7,12.224,-4.7),Vector3(12.75,.423,21.5),Color("a1a8ac"),GLASS_PANEL)
	for k in 8:
		var a:=Vector3(2.7,11.82,4.21-k*2.53)
		_box(a,Vector3(11.72,.414,.282),STEEL)
		_box(a-Y*.21,Vector3(11.91,.092,.453),DUST)
	for k in 5:_box(Vector3(2.7+2.35*(k-2),11.5,-4.587),Vector3(.188,.227,19.81),TIN)
	for i in 3:
		var bank:Vector3=[Vector3(.0,4.31,-1.86),Vector3(2.7,7.42,-10.555),Vector3(5.4,10.177,.23)][i]
		_grid_light(bank,2.028,GLOW_WARM)
		for sign_x:float in PAIR:_cyl(bank+X*sign_x*.81,Vector3(bank.x+sign_x*.81,11.81,bank.z),.019,INK,6)
	for k in 2:
		var q:=Vector3(-2.112 if k==0 else 7.491,2.813+3.*k,.677)
		_box(q,Vector3(.306,.826,.357),ASH)
		_indicator(q+Z*.176,Z,ALERT if _alarm else GLOW_WARM,true)

const STONE_COLOR:=Color("817969")
func counterweight()->ArrayMesh:
	_chamfer(Vector3.ZERO,Vector3(.904,2.93,1.771),.072,.065,STEEL)
	for j in 13:
		_box(Y*(j-6)*.171,Vector3(.94,.112,1.798),TIN)
	for sign_x:float in PAIR:
		_box(X*sign_x*.379,Vector3(.101,3.418,1.671),OXIDE)
		_rim(X*sign_x*.341+Y*1.722,X,.289,.082,TIN,14)
		_cyl(X*sign_x*.247+Y*1.722,X*sign_x*.444+Y*1.722,.093,GRAPHITE,8)
		_box(Z*sign_x*.851,Vector3(.6,2.237,.151),OXIDE)
		for j in 5:_box(Z*sign_x*.911+Y*(j-2)*.419,Vector3(.461,.171,.027),GLOW_WARM,.2,.25)
	return _out()

func _service(path:Array[Vector3])->void:
	var w:=_span
	_slab(-w,w,-2.5,4.76,.0,STEEL,PIER_STEEL)
	_slab(-2.2,w,-9.1-w,-6.94,-2.22,DUST,PIER_STEEL)
	_slab(-9.58-w,-7.38,-15.61,-9.1+w,-4.81,STEEL,PIER_STEEL)
	_flight(path[1],path[2],w,DUST)
	_flight(path[4],path[5],w,DUST)
	for sign_x:float in PAIR:
		var x:=sign_x*(w-.091)
		_rail(Vector3(x,.0,4.51),Vector3(x,.0,-2.5),-X*sign_x,TIN,3)
		_rail(Vector3(-9.58+x,-4.81,-10.788),Vector3(-9.58+x,-4.81,-15.33),-X*sign_x,TIN,3)
		_rail(Vector3(x,-2.22,-6.94),Vector3(x,-2.22,-10.752) if sign_x>0. else Vector3(x,-2.22,-7.443),-X*sign_x,TIN)
	_rail(Vector3(1.66,-2.22,-10.732),Vector3(-2.2,-2.22,-10.732),Z,TIN)
	_rail(Vector3(-11.23,-4.81,-7.476),Vector3(-11.23,-4.81,-10.791),X,TIN)
	_rail(Vector3(-11.23,-4.81,-7.479),Vector3(-7.38,-4.81,-7.479),-Z,TIN)
	_rail(Vector3(-7.844,-4.81,-10.81),Vector3(-7.388,-4.81,-10.81),-Z,TIN)
	_arrow(Vector3(.0,.012,-2.14),-Z,.967,PEARL,.26)
	_arrow(Vector3(-.356,-2.206,-9.121),-X,.892,PEARL,.26)
	_arrow(Vector3(-9.545,-4.797,-9.589),-Z,.895,PEARL,.26)
	# Two racks of flanged hydraulic supply lines frame the inspection cut.
	for j in 4:
		var p:=Vector3(-4.16+j*.13,-8.7,-4.28+j*2.18)
		_plant_tank(p,9.313-j*.666,.796 if j>1 else .917,KELP if j%2==0 else STEEL)
	for j in 5:
		var line:=Vector3(3.21+(j%2)*.31,-2.77+j*1.198,.0)
		var c:=OAK if j==3 else TIN
		_cyl(line+Z*5.596,line-Z*13.691,.303,c,14,-1.,.61)
		for k in 7:
			var axle:=line+Z*(4.63-k*2.883)
			_cyl(axle+Z*.085,axle-Z*.085,.381,ASH,10)
			_cyl(axle+Z*.036,axle-Z*.036,.405,METAL,12,-1.,.647)
			if _tier:
				for r in 5:
					var q:=axle+X*cos(r*TAU/5.)*.334+Y*sin(r*TAU/5.)*.334
					_cyl(q-Z*.137,q+Z*.138,.029,DUST,5)
	for j in 4:
		var q:=Vector3(2.784,1.21-j*.67,.53-3.006*j)
		_cyl(q-X*.451,q+X*.443,.142,GLOSS)
		_wheel(q-X*.446,-X,.343,OXIDE)
		_pressure(q+Y*.594-X*.221,-X,.213,-.48+.266*j)
		_box(q-Z*.512+Y*.317,Vector3(.476,1.517,.126),STEEL)
		_box(q-Z*.466+Y*.694-X*.212,Vector3(.175,.099,.227),PROBE,.4,.79)
	# A long cable sweep feeds the lower level via the original wall valves.
	for j in 3:
		var r:=.285+j*.033
		var low:=Vector3(-15.,.211+j*.932,-12.16-j*.704)
		var high:=Vector3(4.217,low.y,low.z)
		_cyl(low,high,r,PLY if j==2 else STEEL,12)
		for i in 7:
			var flange:=low+X*(1.577+2.761*i)
			_cyl(flange-X*.088,flange+X*.088,r+.068,TIN,10)
			_cyl(flange-X*.044,flange+X*.044,r+.087,GRIME,10)
			if i==4:_wheel(flange+Z*(r+.274),Z,.294,OXIDE)
		var u:=Vector3(-9.58,low.y,low.z)
		# The lower walkway passes underneath the supply lines. Keep over
		# four metres of clear space above the landing and upper camera.
		# Actual risers around the hatch sit outside the handrails.
		for side:float in PAIR:
			var riser:=u+X*side*2.69
			_cyl(riser,riser-Y*(u.y+7.838),.147,DUST)
			for m in 3:
				var collar:=riser-Y*(.611+m*1.283)
				_cyl(collar+Y*.061,collar-Y*.061,.189,ASH)
	# Leave the return stair landing and exit clear of the fan banks.
	for m in 2:
		var box:=Vector3(-3.152-m*2.285,-1.91-m*.456,-11.387)
		_box(box,Vector3(2.236,7.116,.438),PINE,.213)
		_box(box+Z*.238,Vector3(2.174,6.739,.099),STEEL,.314)
		for i in 3:
			var q:=box+Y*(i-1)*1.981+Z*.306
			_box(q,Vector3(1.815,1.75,.087),DUST.darkened(.34))
			_box(q+Y*.322+Z*.059,Vector3(1.571,.808,.041),GRAPHITE)
			for k in 8:_box(q+Y*(.029+.085*k)+Z*.098,Vector3(1.505,.051,.056),TIN)
			for side:float in PAIR:
				_box(q+X*side*.411-Y*.371+Z*.084,Vector3(.511,.151,.041),ASH)
				_box(q+X*side*.411-Y*.371+Z*.113,Vector3(.394,.071,.045),FROST,.25,.836)
	_mark_turn(Vector3(.0,-2.22,-11.618),-X,Z)
	_box(Vector3(.0,.0,-11.817),Vector3(3.134,8.664,.426),KELP)
	var end_z:=_stop.z if joined else -16.782
	_box(Vector3(-12.058,-1.719,(end_z-.79)*.5),Vector3(.393,10.13,-.79-end_z),VENT)
	# Damp well floor, cantilever supports, runway and maintenance lamps.
	_box(Vector3(-4.481,-8.812,-6.061),Vector3(23.121,.571,28.004),GLOSS,WATER)
	_box(Vector3(-4.517,4.95,-5.681),Vector3(23.076,.391,27.73),ASH)
	# Cut the wall all the way through to the lower archive landing.
	var opening:=_stop if joined else Vector3(-9.58,-4.81,-16.872)
	_box(opening+Y*6.791,Vector3(30.2,6.413,.391),GRAPHITE)
	_box(opening-Y*2.184,Vector3(30.2,4.361,.391),GRAPHITE)
	for s:float in PAIR:
		_box(opening+X*s*(w+6.89)+Y*1.79,Vector3(13.78,3.59,.391),STEEL)
	_box(Vector3(5.233,-1.793,-5.978),Vector3(.268,13.516,24.366),SHADE)
	_box(Vector3(-4.644,-1.841,5.611),Vector3(21.824,13.422,.288),STEEL)
	for k in 7:
		var beam:=Vector3(-4.541,4.471,4.528-k*3.493)
		_box(beam,Vector3(23.166,.594,.193),STEEL)
		_box(beam-Y*.284,Vector3(23.189,.081,.52),DUST)
		if k%2:
			_grid_light(beam+X*4.47-Y*.492,2.02,FROST)
	for p:Vector3 in [Vector3(-1.994,1.791,-4.049),Vector3(1.942,-.285,-9.766),Vector3(-5.112,-1.382,-6.821),Vector3(-11.567,-2.221,-11.77),Vector3(-7.38,-2.115,-13.716)]:
		var root:=Vector3(p.x,-8.68,p.z)
		var post:=Vector3(p.x,p.y-.24,p.z)
		_box((post+root)*.5,Vector3(.233,post.y-root.y,.286),STEEL)
		_box(post,Vector3(.373,.494,.374),GRIME)
		_box(p+Y*.104,Vector3(.284,.341,.284),GLOW_WARM,.384,.938)
		_box(p+Y*.351,Vector3(.431,.149,.431),TIN)
		_glow(p+Y*.096,GLOW_WARM,.911)
		var along:=Vector3(p.x,p.y+.511,p.z)
		_cyl(along,Vector3(p.x,4.511,p.z),.019,INK,5)
	_cyl(Vector3(-7.51,-4.675,-10.91),Vector3(-7.51,3.935,-10.91),.112,DUST)
	_indicator(Vector3(-7.51,-2.617,-10.787),Z,ALERT if _alarm else FROST,true)

# Along the drain trench the chamber floods light in short sections as
# the two pressure leaves withdraw. Jets, mesh and nozzles stay behind their
# stainless guards. The player can keep walking while the portal opens.
func _airlock()->void:
	var w:=_span
	_slab(-w-.051,w+.051,-14.5,4.54,.0,Color("79908b"),TILES)
	_box(Vector3(.0,4.033,-5.02),Vector3(5.19,.231,19.183),LACQUER)
	var color:=Color("9ea69e")
	for side:float in PAIR:
		var s:=X*side
		_box(s*(w+.372)+Y*1.99-Z*4.957,Vector3(.236,4.16,19.034),Color("90978d"))
		_box(s*(w+.211)+Y*.169-Z*4.957,Vector3(.095,.334,19.041),GLOSS,BRUSHED)
		_box(s*(w+.061)+Y*.297-Z*4.957,Vector3(.094,.076,19.018),TIN,.676)
		_box(s*(w-.547)+Y*.003-Z*4.961,Vector3(.294,.013,18.973),ASH)
		_box(s*(w-.773)+Y*.009-Z*4.961,Vector3(.029,.011,18.977),OXIDE)
		for j in 155:
			_box(s*(w-.547)+Y*.019+Z*(4.354-.121*j),Vector3(.267,.019,.049),DUST,.733)
		for j in 7:
			var panel:=s*(w+.207)+Z*(3.049-2.662*j)
			_box(panel+Y*1.999,Vector3(.17,3.974,2.633),color,.49)
			_box(panel+Y*.779-s*.108,Vector3(.09,.961,2.601),WET_GREEN,.568)
			_box(panel+Y*.534-s*.171,Vector3(.089,.041,2.526),ZINC,.846)
			_box(panel+Y*1.262-s*.181,Vector3(.068,.084,2.61),GLOSS,BRUSHED)
			_box(panel+Y*1.517-s*.123,Vector3(.058,.041,2.597),KELP)
			_box(panel+Y*3.107-s*.097,Vector3(.039,.512,2.267),TIN)
			for i in 6:_box(panel+Y*(3.014+i*.034)-s*.122,Vector3(.031,.024,2.053),GLOSS)
			if j in [1,4] or j==5 and side>0.:
				_box(panel+Y*2.156-s*.167,Vector3(.107,1.102,1.883),GLOSS,BRUSHED)
				_box(panel+Y*2.156-s*.217,Vector3(.037,.991,1.772),GRAPHITE)
				_box(panel+Y*2.156-s*.236,Vector3(.029,.913,1.694),NAVY,GLASS_PANEL)
				_box(panel+Y*2.231-s*.262,Vector3(.017,.052,1.638),PROBE,.44,.16)
				for i in 17:
					_box(panel+Y*2.234-s*.274+Z*.09*(i-8),Vector3(.017,.076,.017),TARP)
			elif j in [2,5]:
				_cyl(panel+Y*1.673,panel+Y*1.673-s*.319,.067,ASH,8)
				_cyl(panel+Y*1.637-s*.21,panel+Y*1.991-s*.21,.053,TIN,7)
				_pressure(panel-s*.221+Y*2.168,-s,.303,.218 if side>0 else -.566)
				_wheel(panel-s*.343+Y*1.673,-s,.176,BERRY)
			else:
				var q:=panel-s*.191+Y*2.284
				_box(q,Vector3(.137,.719,1.324),TARP)
				_box(q-s*.081,Vector3(.031,.571,1.199),TEAL,SCREEN,.492)
				_box(q-s*.089-Y*.262,Vector3(.049,.036,1.19),LIGHT,.34,.78)
			for k in 3:
				var pipe:=panel-s*.295+Y*(3.517+k*.123)
				_cyl(pipe-Z*1.33,pipe+Z*1.33,.037,TIN,7,-1.,.732)
				_cyl(pipe-Z*.826,pipe-Z*.653,.063,GRAPHITE,8)
		for j in 2:
			var led:=X*(.96+j*.23)*side+Y*3.834-Z*5.
			_box(led,Vector3(.159,.239,19.143),ASH)
			_box(led-Y*.111,Vector3(.118,.035,19.126),FROST,.197,.856)
		for j in 3:
			var z:float=[-2.42,-4.85,-11.766][j]
			var sprayer:=s*(w-.066)+Z*z
			_box(sprayer+Y*1.857,Vector3(.27,3.638,.292),ASH)
			_box(sprayer+Y*1.851-s*.145,Vector3(.069,3.633,.232),ZINC,BRUSHED)
			_box(sprayer+Y*1.851-s*.189,Vector3(.028,3.571,.127),PROBE,SCANNER,.64)
			for k in 5:
				var q:=sprayer+Y*(.553+k*.572)-s*.133
				_cyl(q,q-s*.117,.086,TIN,10,.06,.69)
				_cyl(q-s*.117,q-s*.142,.049,GRAPHITE,8,.037,.42)
				_cyl(q-s*.14,q-s*.151,.017,WHITE,6,-1.,.9,.8)
			_box(sprayer+Y*3.351-s*.225,Vector3(.178,.279,.206),GRIME)
			_indicator(sprayer+Y*3.358-s*.227+Z*.094,Z,ALERT if _alarm else PROBE,true)
			if side>0.:
				_box(Z*z+Y*3.694,Vector3(4.112,.356,.361),STEEL,.591)
				_box(Z*z+Y*3.505,Vector3(3.872,.032,.127),FROST,SCANNER,.84)
				_box(Z*z+Y*.014,Vector3(3.469,.026,.164),ASH)
				_box(Z*z+Y*.031,Vector3(3.451,.017,.054),FROST,SCANNER,.64)
	# The lower-pressure chamber has a heavy double gasket on either side.
	var bulk:=Vector3(.0,.0,-6.71)
	_doorframe(bulk,Z,w+.362,Color("70867d"),"01",false)
	for j in 6:
		var p:=Y*3.831+Z*(2.736-j*2.883)
		var span:=1.51
		_box(p,Vector3(span,.186,1.429),DUST)
		for i in 12:_box(p-Y*.096+Z*(i-5.5)*.102,Vector3(1.282,.04,.046),GRIME)
		for side:float in PAIR:_box(p+X*side*.719-Y*.093,Vector3(.038,.034,1.36),TIN)
	for z:float in [-1.26,-5.74,-8.89,-12.92]:
		_arrow(Vector3(.0,.015,z),-Z,.681,LACQUER,.212)
		_glow(Vector3(-1.12,3.654,z),FROST,1.136)
		_glow(Vector3(1.12,3.654,z),FROST,1.136)

const WET_GREEN:=Color("576d67")

func _specimen(p:Vector3,heading:Vector3,style:int)->void:
	var panel:=_p.size()
	_box(Y*.235,Vector3(2.184,.47,1.687),ASH,BRUSHED)
	_box(Y*.487,Vector3(2.216,.099,1.731),TIN,.736)
	_box(Y*2.631,Vector3(2.224,.327,1.738),TIN,BRUSHED)
	_box(Y*2.599+Z*.858,Vector3(1.845,.047,.051),PAPER_LAMP,.56,.856)
	_box(Y*1.48-Z*.671,Vector3(1.942,2.091,.228),GLOSS,SCREEN,.43)
	for sign_x:float in PAIR:
		_box(X*sign_x*.981+Y*1.546+Z*.761,Vector3(.117,2.177,.158),INK)
		_box(X*sign_x*.978+Y*1.557+Z*.848,Vector3(.045,1.836,.041),PROBE,.74,.761)
		_cyl(X*sign_x*.372+Y*.557-Z*.523,X*sign_x*.372+Y*2.497-Z*.532,.033,ZINC,8)
	var count:=2 if style==0 else 3
	for k in count:
		var q:=X*(k-.5*(count-1))*.511+Y*.491+Z*.067
		_cyl(q,q+Y*.168,.24,GLOSS,12,.207)
		_cyl(q+Y*.161,q+Y*1.681,.17,Color("5e8c83") if style else DUST,12,-1.,.662)
		for i in [0.,.132,1.286,1.478]:
			_cyl(q+Y*(i+.176),q+Y*(i+.239),.196,TIN,12)
		_cyl(q+Y*1.694,q+Y*1.783,.151,STEEL,10,.061)
		_cyl(q+Y*1.766,q+Y*1.976,.042,DUST,8)
		_box(q+Y*.989+Z*.183,Vector3(.114,.939,.044),FROST if style else GLOW_WARM,.12,.763)
		_box(q+Y*1.101+Z*.206,Vector3(.146,.211,.011),TIN,.54)
	_to_world(panel,p,heading)

const PAPER_LAMP:=Color("eee9db")
func manipulator()->ArrayMesh:
	# Actual joints are visible inside paired yokes. The entire inspection
	# arm slews slowly on its base and casts a shadow in the viewing bay.
	_cyl(Y*.02,Y*.258,.341,TIN,16,.295)
	_cyl(Y*.248,Y*.374,.301,GRAPHITE,16)
	_cyl(Y*.368,Y*.482,.298,LACQUER,16,.217)
	var first:=Y*.592
	var elbow:=Y*1.497-Z*.511
	var wrist:=Y*1.282+Z*.744
	for side:float in PAIR:
		var strut:=X*side*.149
		_stick(strut+first,strut+elbow,.141,.163,PLASTER,.69)
		_stick(strut+elbow,strut+wrist,.113,.135,TIN,.626)
		_stick(strut+first+Z*.034,strut+elbow+Z*.034,.039,.186,LACQUER)
	_stick(first+Y*.041,elbow-Y*.039,.179,.141,ASH)
	_stick(elbow+Y*.026,wrist-Y*.011,.16,.19,PEARL)
	for point:Vector3 in [first,elbow,wrist]:
		_cyl(point-X*.247,point+X*.247,.191,GLOSS,12,-1.,.56)
		for side:float in PAIR:
			var p:=point+X*.237*side
			_cyl(p,p+X*side*.047,.146,TIN,11,.162)
			_cyl(p+X*side*.047,p+X*side*.063,.099,INK,12)
			_cyl(p+X*side*.064,p+X*side*.071,.068,PROBE,9,-1.,.309,.726)
	var end:=wrist+Z*.266-Y*.517
	_cyl(wrist,end,.118,LACQUER,12,.086)
	_cyl(end,end-Y*.132,.098,INK,9)
	for side:float in PAIR:
		var corner:=end+X*.136*side-Y*.187
		_stick(end-Y*.085,corner,.047,.046,STEEL)
		_stick(corner,corner-Y*.114-X*.06*side,.036,.031,TIN)
	return _out()

func _observatory()->void:
	var w:=_span
	_slab(-w,w,-4.,4.67,.0,Color("9e9a92"),TILES)
	_stick(Vector3(.0,-.115,-4.),Vector3(.0,-.955,-10.4),w*2.,.231,Color("98958e"),TILES)
	_slab(-w,w,-17.54,-10.4,-.84,Color("98958e"),TILES)
	# The central route is edged with dark skirting; skip one rib at the
	# observation alcoves so the neighbouring machines remain in view.
	for side:float in PAIR:
		var s:=X*side
		for band in [[4.51,-4.,.0,.0],[-4.,-10.4,.0,-.84],[-10.4,-17.54,-.84,-.84]]:
			var start:=Vector3(.0,band[2],band[0])
			var end:=Vector3(.0,band[3],band[1])
			for step:float in [1.107,2.177]:
				var offset:=s*step+Y*.006
				_stick(start+offset,end+offset,.031,.013,NAVY)
			var clearance:=s*(w-.127)
			_stick(start+clearance+Y*.367,end+clearance+Y*.367,.365,.734,NAVY,.62)
			_stick(start+clearance+Y*.677,end+clearance+Y*.677,.43,.141,TIN,BRUSHED)
			_stick(start+clearance+Y*.069,end+clearance+Y*.069,.396,.047,PROBE,RUNNING_LIGHT,.317)
			_stick(start+clearance+Y*1.047,end+clearance+Y*1.047,.158,.078,METAL,BRUSHED)
			_stick(start+clearance+Y*1.131,end+clearance+Y*1.131,.149,.032,INK)
			_stick(start+clearance+Y*3.68,end+clearance+Y*3.68,.414,.671,NAVY)
		var end_z:=_stop.z if joined else -18.539
		_box(s*8.917+Y*1.69+Z*((5.591+end_z)*.5),Vector3(.334,11.87,5.591-end_z),NAVY)
		for j in 8:
			var z:=3.057-j*2.713
			var drop:=-.84*smoothstep(4.,10.4,-z)
			var strut:=s*(w-.014)+Z*z+Y*drop
			_box(strut+Y*2.155,Vector3(.431,4.31,.378),LACQUER,.518)
			_box(strut+Y*2.112-s*.226,Vector3(.077,2.341,.252),GLOSS,BRUSHED)
			_box(strut+Y*2.103-s*.273,Vector3(.049,2.241,.081),PAPER_LAMP,.517,.914)
			_box(strut+Y*1.529-s*.292,Vector3(.081,.083,.278),NAVY)
			_box(strut+Y*3.619-s*.22,Vector3(.552,.131,.507),TIN,.52)
			_box(strut+Y*.87,Vector3(.583,.417,.497),NAVY)
			_glow(strut+Y*2.572-s*.353,PAPER_LAMP,.969)
			var recess:=s*8.558+Z*z
			_box(recess+Y*1.499,Vector3(.167,5.222,2.687),GLOSS,.684)
			_box(recess+Y*1.584-s*.1,Vector3(.098,2.329,2.364),DUST,GLASS_PANEL)
			if (j==2 and side<0.) or (j==5 and side>0.):
				var base:=s*4.91+Z*z
				_cyl(base-Y*1.214,base-Y*.342,.91,TIN,16,.671)
				_cyl(base-Y*.346,base-Y*.207,.646,GRAPHITE,16)
				_cyl(base-Y*.208,base,.552,DUST,16)
				_box(base-Y*.133,Vector3(1.346,.171,1.031),LACQUER)
				var bench:=s*3.897+Z*z-Y*.146
				_box(bench-Y*.593,Vector3(.66,.887,2.21),INK)
				_box(bench-Y*.042,Vector3(.971,.198,2.41),TIN,BRUSHED)
				for i in 6:
					var tray:=bench+Z*(i-2.5)*.36+Y*.083
					_box(tray,Vector3(.622,.029,.231),GLOSS)
					_cyl(tray,tray+Y*.18,.066,FROST,8,.044,.47,.47)
			elif j%2==0 or _tier>0 and j in [3,5]:
				_specimen(s*6.271-Y*1.196+Z*z,-s,j%3)
			else:
				_box_bank(s*6.581-Y*1.193+Z*z,-s,3,DUST)
			if j%3==1:
				_indicator(strut-s*.14+Y*3.014+Z*.166,Z,ALERT if _alarm else PROBE,true)
		_box(s*5.663-Y*1.391-Z*6.735,Vector3(6.29,.347,23.16),STEEL,BRUSHED)
		for j in 4:
			var tube:=s*(5.158+j*.482)+Y*3.63
			_cyl(tube+Z*4.671,tube-Z*17.797,.156,TIN if j%2 else INK,11)
			for k in 6:
				_cyl(tube+Z*(3.73-k*3.672),tube+Z*(3.619-k*3.672),.184,TIN,9)
		_box(s*5.744-Y*.041+Z*(_stop.z if joined else -17.641),Vector3(5.741,8.811,.316),GLOSS)
		_box(s*5.744-Y*.041+Z*4.777,Vector3(5.741,8.811,.316),GLOSS)
		for j in 6:_grid_light(s*4.393+Y*3.168+Z*(2.8-j*3.618),2.244,FROST)
	_box(Vector3(.0,4.565,-6.229),Vector3(18.125,.302,23.271),GRAPHITE)
	for k in 8:
		var z:=4.296-k*2.686
		var arch:=Y*(3.663-.84*smoothstep(3.,11.,-z))+Z*z
		_box(arch,Vector3(5.26,.249,.239),PEARL,.38)
		_box(arch+Y*.007+Z*.139,Vector3(5.28,.134,.132),NAVY)
		_grid_light(arch-Y*.113,2.838,PAPER_LAMP)
		for side:float in PAIR:
			var foot:=X*side*2.688
			_stick(arch+foot-Y*1.067,arch+foot*.71,.22,.278,LACQUER,.581)
			_stick(arch+foot-Y*.935-Z*.157,arch+foot*.71-Z*.157,.094,.104,NAVY,.708)
	# Only the upper part of each ring is wider than the lane. Keep
	# walking feet within the narrower chord at floor level.
	for offset:float in PAIR:
		walls.append(Rect2(Vector2(1.46 if offset>0. else -2.96,-17.38),Vector2(1.5,3.45)))
	# Three massive rolling pressure seals wait just outside the vault.
	for j in 3:
		var ring:=Vector3(.0,.996,-14.317-j*.96)
		_rim(ring,Z,2.599,.193,INK,26)
		_rim(ring+Z*.207,Z,2.603,.064,METAL,26)
		_rim(ring+Z*.283,Z,2.578,.04,PROBE if j==2 else PEARL,26,false,.75)
		_box(ring+Y*2.668,Vector3(5.314,.481,.427),ASH)
		_box(ring-Y*2.495,Vector3(5.46,1.314,.469),NAVY)
	for k in 4:
		var p:=Vector3(.0,.013-.84*smoothstep(4.,10.4,1.226+3.523*k),-1.226-3.523*k)
		p.y=-.84*clampf((-p.z-4.)/6.4,.0,1.)+.019
		if k in [0,3]:_arrow(p,-Z,.744,OXIDE,.05)

# Rising span above the sluice. The moving deck bridges two fixed platforms.
func _sluice(path:Array[Vector3])->void:
	var w:=_span
	var foot:=path[1]
	var tip:=path[2]
	var high:=tip.y
	var roof:=Color("595653")
	var clay:=Color("813a31")
	var pit:=Color("262d2e")
	var stone:=Color("7a7369")
	_box(Vector3(.0,-3.26,-6.44),Vector3(52.,.55,69.),OCEAN,WATER)
	_slab(-w,w,foot.z,4.78,.0,STEEL,PIER_STEEL)
	_slab(-w,w,_stop.z-.36,tip.z,high,STEEL,PIER_STEEL)
	var spans:Array[Vector3]=[Z*4.4,foot,tip,_stop]
	for j in [0,2]:
		var a:=spans[j]
		var b:=spans[j+1]
		var n:=ceili((b-a).length()/.317)
		for k in n:
			var center:=a.lerp(b,k/float(n))
			_box(center,Vector3(w*2.-.164,.024,.063),TIN,.43)
		for s:float in PAIR:
			var edge:=X*(w-.103)*s
			_rail(a+edge,b+edge,-X*s,Color("ae8460"),3)
			_stick(a+edge-Y*.366,b+edge-Y*.366,.379,.659,pit)
			_stick(a+edge-X*s*.349+Y*.022,b+edge-X*s*.349+Y*.022,.091,.016,LACQUER,.13)
			_stick(a+edge-X*s*.057+Y*.183,b+edge-X*s*.057+Y*.183,.069,.054,GLOW_WARM,.22,.77)
	# Slide gates span the channel. Their grease-black combs carry the
	# load from the stem to massive side guides. The channel opens to sea.
	for j in 2:
		var z:float=1.36-j*14.33
		var y:float=j*high
		_box(Vector3(.0,y-2.687,z),Vector3(18.57,4.61,.506),KELP)
		for t in 15:
			var q:=Vector3((t-7)*1.245,y-2.674,z)
			_box(q,Vector3(.217,4.76,1.033),pit)
			_box(q+Z*.51,Vector3(.414,4.65,.103),RAIL)
		for s:float in PAIR:
			var side:=X*s
			var p:=side*3.09+Z*z
			_box(p+Y*(y-.355),Vector3(2.392,7.238,2.083),clay)
			for sign_z:float in PAIR:
				var face:=p+Z*1.086*sign_z
				_box(face+Y*(y-.266),Vector3(1.226,6.951,.112),GRAPHITE)
				_cyl(face-Y*2.8,face+Y*(y+.866),.331,ASH,12)
				_cyl(face+Y*(y-1.324),face+Y*(y+2.773),.139,ZINC,10,-1.,.84)
				for h in 8:
					_box(face+Y*(y+2.474-h*.637),Vector3(2.38,.108,.183),OXIDE)
			_box(p+Y*(y+3.486),Vector3(2.598,.346,2.3),TIN)
			_cyl(p+Y*(y+3.66),p+Y*(y+4.757),.833,INK,12)
			_cyl(p+Y*(y+4.747),p+Y*(y+4.838),.919,OXIDE,12)
			for r in 5:
				var h:=y+3.783+r*.169
				_cyl(p+Y*h,p+Y*(h+.048),.878,GRIME,12)
			var top:=p+Y*(y+4.84)
			_cyl(top,top+Y*.341,.117,ALERT,8,.094,.24,.94)
			_rail(p+side*1.043+Y*(y+3.71)-Z*1.041,p+side*1.043+Y*(y+3.71)+Z*1.041,-side,RAIL)
		_box(Vector3(.0,4.24+y,z),Vector3(5.073,.672,.467),clay)
		_box(Vector3(.0,3.917+y,z),Vector3(4.97,.102,.719),ASH)
		_grid_light(Vector3(.0,3.74+y,z),2.283,GLOW_WARM)
	for s:float in PAIR:
		var side:=X*s
		_box(side*13.51-Z*5.2-Y*2.4,Vector3(6.97,6.84,55.),stone)
		var line:=side*9.87-Y*1.474-Z*5.48
		for j in 15:
			var at:=line+Z*(j-7.)*3.561
			_box(at,Vector3(.269,4.917,3.425),ASH)
			_box(at-side*.156,Vector3(.071,4.24,.631),INK)
			_box(at+Y*2.336,Vector3(.723,.388,3.432),OAK)
			if j%3==1:_dock_reel(at+Y*2.547+side*1.761,1.371)
			if j%4==0:_plant_tank(at+Y*2.528+side*4.56,6.+j*.52,2.056,SLATE)
		for i in 2:
			var stem:=side*(13.821+i*4.1)+Z*(6.6-i*19.4)
			_box(stem+Y*10.12,Vector3(1.34,24.2,1.21),clay)
			_box(stem+Y*16.4-side*4.165,Vector3(14.6,1.119,1.56),OXIDE)
			_stick(stem+Y*21.76,stem+Y*16.83-side*10.785,.122,.143,INK)
			for z:float in [-.36,.36]:
				_cyl(stem+Y*15.741+Z*z-side*8.72,stem+Y*5.94+Z*z-side*8.72,.028,GRAPHITE,5)
			_box(stem+Y*5.842-side*8.72,Vector3(1.748,.436,2.118),OAK)
		# Pressure pipe elbow emerging from the water.
		var mid:=side*5.81-Z*6.72
		_cyl(mid-Y*3.91,mid+Y*1.719,.841,RAIL,14)
		_cyl(mid+Y*1.183,mid+Y*1.86,.887,OXIDE,14)
		_wheel(mid+Y*1.927,side,.52,OXIDE)
		for j in 3:
			var q:=mid+Y*(1.012-1.34*j)
			_cyl(q,q+Y*.124,.968,GRIME,14)
		var post:=Vector3(s*(w+.111),high,-14.55)
		_box(post+Y*1.662,Vector3(.297,3.772,4.27),roof)
		_box(post+Y*3.53,Vector3(.418,.75,4.287),OXIDE)
		_box(post-side*.17+Y*1.767,Vector3(.064,.897,2.179),STEEL)
		for j in 13:_box(post-side*.214+Y*1.776+Z*.151*(j-6.),Vector3(.026,.731,.085),INK)
		_box(post-side*.181+Y*2.746,Vector3(.057,.075,2.671),GLOW_WARM,.33,.91)
	_box(Vector3(.0,high+4.13,-14.52),Vector3(4.36,.475,4.28),roof)
	if not joined:_box(_stop+Y*.831-Z*1.442,Vector3(15.5,10.86,1.48),Color("5d5953"))
	_arrow(Z*(-2.47)+Y*.025,-Z,.842,LETTER)
	_arrow(Z*(-11.55)+Y*(high+.025),-Z,.842,LETTER)
	_glow(Vector3(.0,3.785,-6.452),GLOW_WARM,.71)

# A pair of counter-rotating fans sit in a wall of curved return vanes.
# The fan axes lie along local Z. They share a single mesh and material.
func blower()->ArrayMesh:
	_cyl(-Z*.234,Z*.369,.493,INK,16,.371)
	_cyl(Z*.365,Z*.439,.318,TIN,12)
	_cyl(Z*.437,Z*.512,.243,OXIDE,12)
	for j in 10:
		var a:float=j*.2*PI
		var arm:=X*cos(a)+Y*sin(a)
		var tangent:=Vector3(-sin(a),cos(a),.0)
		var center:=arm*1.227
		_prism(center,arm*.841,(tangent*.224+Z*.118),(.025*Z-.016*tangent),RAIL,.646)
		_prism(center+arm*.749+tangent*.221,arm*.085,tangent*.181+Z*.107,Z*.028,OXIDE)
		_stick(arm*.498+tangent*.243-Z*.062,arm*1.949+tangent*.464+Z*.071,.129,.117,TIN,.731)
	return finish()

func _blowdown(path:Array[Vector3])->void:
	var w:=_span
	var pit:=Color("292f30")
	var patina:=Color("446461")
	var enamel:=Color("9baca2")
	var hue:=Color("394645")
	var glow:=Color("bdccc1")
	var h:=path[2].y
	_slab(-w,w,path[1].z,4.78,.0,patina,PIER_STEEL)
	_slab(-w,w,_stop.z-.4,path[2].z,h,patina,PIER_STEEL)
	_box(Vector3(.0,-6.688,-7.4),Vector3(21.33,.428,27.335),pit,WATER)
	for s:float in PAIR:
		var side:=X*s
		var end_z:=_stop.z if joined else -18.674
		_box(side*6.18+Y*2.216+Z*((6.814+end_z)*.5),Vector3(.432,17.725,6.814-end_z),hue)
		_rail(Vector3((w-.105)*s,.0,4.24),path[1]+side*(w-.105),-side,TIN,3)
		_rail(path[2]+side*(w-.105),_stop+side*(w-.105),-side,TIN,3)
		# Riveted blower casings, physical safety wire and free-running shafts.
		var center:=side*3.25+Y*.515-Z*10.871
		_cyl(center+side*.34,center+side*2.51,2.254,INK,24)
		for j in 3:
			_rim(center+side*(.307-j*.236),side,2.246-.062*j,.126,TIN if j==0 else patina,28)
		_rim(center-side*.51,side,2.132,.125,enamel,32)
		_rim(center-side*.469,side,2.531,.382,OXIDE,26)
		_rim(center-side*.383,side,2.514,.415,hue,26)
		_rim(center-side*.536,side,.555,.063,TIN,16)
		for j in 8:
			var theta:=j*PI*.25
			var axis:=Y*cos(theta)+Z*sin(theta)
			_stick(center-side*.625-axis*.514,center-side*.625-axis*2.205,.087,.052,STEEL)
			if _tier>0:
				var a:=center-side*.631+axis*2.349
				_cyl(a,a-side*.077,.063,TIN,6)
		for j in range(0,9,2 if _tier==0 else 1):
			_rim(center-side*.607,side,.63+j*.176,.013,GRIME,24)
		for n in 5:
			var y:=n*2.815-4.27
			var bar:=side*4.46-Z*(3.35 if joined else 5.16)+Y*y
			_box(bar,Vector3(2.63,.546,24.66),INK)
			_box(bar+Y*.384-side*.863,Vector3(.85,.232,24.654),STEEL)
			_box(bar+Y*.475-side*1.296,Vector3(.092,.061,24.343),glow,.46,.729)
		for j in 5:
			var z:=3.378-j*2.238
			var pipe:=Vector3(3.818*s,.0,z)
			_cyl(pipe-Y*6.66,pipe+Y*8.392,.603,hue,12)
			for k in 4:
				var at:=pipe+Y*(k*2.462-4.53)
				_cyl(at,at+Y*.168,.692,STEEL,12)
			var key:=pipe-side*.718+Y*(.994-j*.335)
			_wheel(key,-side,.353,OXIDE)
			_pressure(key+Y*.516,-side,.132,j*.77)
			if j%2==0:
				_box(pipe-side*.531+Y*2.681,Vector3(.927,5.357,.172),GRAPHITE)
				_box(pipe-side*.912+Y*2.681,Vector3(.196,4.239,.176),glow,.27,.948)
		var edge:=side*2.224+Z*(-13.9 if joined else -14.41)
		_box(edge+Y*.043,Vector3(.436,6.915,3.72),patina)
		_box(edge+Y*.823,Vector3(.561,1.162,3.718),STEEL)
		_box(edge-Y*1.256-side*.241,Vector3(.156,1.55,2.176),ASH)
		for j in 7:
			_box(edge-side*.329+Y*(-.676-j*.2),Vector3(.037,.067,1.787),INK)
		_indicator(edge-side*.465+Z*1.031+Y*.238,-side,ALERT if _alarm else glow,true)
	for j in (7 if joined else 8):
		var z:=4.121-j*2.819
		var top:=Vector3(.0,5.35-clampf((-z-3.38)/5.92,.0,1.)*2.31,z)
		_box(top,Vector3(12.56,.487,.239),STEEL)
		for s:float in PAIR:
			var post:=top+X*s*2.457
			_box(post-Y*4.589,Vector3(.317,9.53,.43),hue)
			_box(post-Y*.863,Vector3(.571,1.762,.51),GRAPHITE)
			_stick(post-Y*2.144,top-X*(-.634*s)-Y*.266,.132,.12,TIN,.51)
			if j%2==0:
				_box(post-Y*1.421-X*s*.312,Vector3(.103,1.338,.227),GLOW_WARM,.26,.82)
		_grid_light(top-Y*.487,1.55,glow)
	_box(Vector3(.0,5.76,-6.1),Vector3(13.35,.339,26.145),pit)
	if not joined:_box(Vector3(.0,-.416,_stop.z-1.31),Vector3(13.31,14.418,1.12),hue)
	_box(_stop-Z*.328+Y*5.754,Vector3(12.995,3.692,.442),patina)
	_arrow(-Z*2.167+Y*.029,-Z,.854,LETTER)
	_arrow(-Z*13.427+Y*(h+.029),-Z,.888,LETTER)
