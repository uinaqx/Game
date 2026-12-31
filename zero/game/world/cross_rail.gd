## Service walks and loading berth above the pump station.
extends "res://world/link_landings.gd"
const Track=preload("res://crossing/gondola_rig.gd")

# Floor footprints in XZ. Both crosswalks overlap the centre and outer
# runs so the inset used by the walker leaves their junctions open.
const SIDE_WALKS:=[
	Rect2(-7.8,-7.2,7.8,3.4),
	Rect2(-7.8,-16.2,3.1,12.4),
	Rect2(-7.8,-16.2,7.8,3.4),
	Rect2(.0,-14.8,5.8,5.4)
]
const PANEL_AT:=Vector3(5.31,1.12,-12.35)
const LAMP_AT:=Vector3(5.1,1.24,-25.67)
const SAFFRON:=Color("daa341")
const LINE:=Color("edbc55")
const BLUE_IRON:=Color("344449")
const PUMP_BLUE:=Color("387672")
const CAST:=Color("505c61")
const WASH:=Color("96a39e")
const ANODE:=Color("af573d")
const PIPE_RED:=Color("8e3f2d")
const LOW_BEAM:=Color("2b3539")
const ROOF:=Color("667276")

func build(link:int,tier:int,alerted:bool,path:Array[Vector3],w:float)->void:
	_id=link
	_tier=tier
	_alarm=alerted
	_span=w
	_stop=path.back()
	_walks()
	_lights_panel()
	_bank()
	if joined:
		# The operative boards the actual simulation cabin. No second
		# railway or false receiver behind the entrance platform.
		_doorframe(Z*4.47,-Z,_span+.51,CAST,"",true)
		for side:float in PAIR:
			_box(Vector3(side*9.6,1.8,-7.5),Vector3(.66,18.,24.),CAST)
			for i in 6:
				var post:=Vector3(side*9.21,1.8,2.9-i*3.9)
				_box(post,Vector3(.414,18.,.31),LOW_BEAM)
				_box(post-X*side*.247,Vector3(.125,3.177,.115),FROST,.46,.73)
		_box(Vector3(.0,1.8,5.1),Vector3(21.,18.,.74),WASH)
		_box(Vector3(.0,-6.,-7.),Vector3(21.,.6,24.),SLATE,WATER)
		_box(Vector3(.0,9.,-7.),Vector3(21.,.53,24.),CAST)
		_box(_stop-Z*.127-Y*.097,Vector3(2.37,.19,.37),CAST,PIER_STEEL)
		return
	_railway()
	_cage()
	_house()
	_pumps()
	_next_berth()

# A single painted mark, measured in full widths along its two axes.
func _tile(p:Vector3,u:Vector3,v:Vector3,tone:Color,polish:float=.32,lit:float=.0)->void:
	var a:=u*.5
	var b:=v*.5
	_quad(p-a-b,p+a-b,p+a+b,p-a+b,tone,polish,lit)

# Each steel tread has its own four corners for the lamps in the shader.
func _plates(left:float,right:float,front:float,back:float,c:Color)->void:
	var length:=back-front
	var wide:=right-left
	var middle:=Vector3((left+right)*.5,.0,(front+back)*.5)
	var rows:=ceili(length/1.55)
	var cols:=ceili(wide/2.2)
	var step:=length/rows
	var pitch:=wide/cols
	_box(middle-Y*.132,Vector3(wide,.237,length),BLUE_IRON)
	for i in rows:
		for j in cols:
			var p:=Vector3(left+pitch*(.5+j),.0,front+step*(.5+i))
			_tile(p,X*(pitch-.014),-Z*(step-.012),c if (i+j)%3 else c.lightened(.033),PIER_STEEL)
			if _tier==0:continue
			for s:float in PAIR:
				var bolt:=p+X*s*(pitch*.5-.08)-Z*(step*.5-.076)
				_tile(bolt+Y*.003,X*.082,-Z*.061,INK)
				_tile(bolt+Y*.005,X*.051,-Z*.045,TIN,.68)

func _walks()->void:
	var w:=_span
	var end:=_stop.z
	_plates(-w,w,end,4.47,CAST)
	_plates(-7.8,-w,-7.2,-3.8,GLOSS)
	_plates(-7.8,-4.7,-12.8,-7.2,BLUE_IRON)
	_plates(-7.8,-w,-16.2,-12.8,GLOSS)
	_plates(w,5.8,-14.8,-9.4,GLOSS)
	for s:float in PAIR:
		var side:=X*s
		var a:=side*(w-.38)+Y*.007
		_tile(a+Z*(end+4.47)*.5,X*.071,-Z*(4.47-end),SAFFRON,.35,.12)
		_tile(a+side*.109+Z*(end+4.47)*.5,X*.021,-Z*(4.47-end),SALT)
		for i in 12:
			var p:=a-side*.126+Z*(3.68-i*1.972)
			_tile(p,X*.081,-Z*.286,SALT)
			if _tier>0:
				for j in 4:_tile(p+side*.283-Z*j*.127,X*.153,-Z*.066,INK)
		_box(side*(w-.12)+Z*(end+4.47)*.5-Y*.301,Vector3(.221,.314,4.47-end),LOW_BEAM)
	# Outer edge, return, and the four sides of the open pump well.
	_guard_run([Vector2(-w,4.19),Vector2(-w,-3.8),Vector2(-7.8,-3.8),
		Vector2(-7.8,-16.2),Vector2(-w,-16.2),Vector2(-w,end)])
	_guard_run([Vector2(w,end),Vector2(w,-14.8),Vector2(5.8,-14.8),
		Vector2(5.8,-9.4),Vector2(w,-9.4),Vector2(w,4.19)])
	_guard_run([Vector2(-w,-7.2),Vector2(-w,-12.8),Vector2(-4.7,-12.8),Vector2(-4.7,-7.2)],true)
	for depth:float in [-5.5,-14.5]:
		_tile(Vector3(-4.967,.006,depth),X*5.28,-Z*.046,WASH)
		for x:float in [-6.25,-2.58]:
			for s:float in PAIR:
				_tile(Vector3(x,.007,depth+s*.129),X*.069,-Z*.148,WASH)
	for depth:float in [-1.67,-8.31,-16.87]:
		# Both halves face up so the overhead lamps light them equally.
		for i in 2:
			var mark:=Z*(depth+.026+i*.274)+Y*.009
			for s:float in PAIR:
				_tile(mark+X*s*.219,X*.438+Z*s*.338,-Z*.116,LETTER,.38,.138)
	# The yellow safety stripe finishes at the leading edge of the station.
	var sill:=_stop+Z*.315
	_box(sill-Y*.044,Vector3(2.*w,.085,.625),GRAPHITE)
	_tile(sill+Y*.01,X*3.483,-Z*.363,INK)
	for j in 15:
		_tile(sill+X*(j-7)*.217+Y*.015,X*.115,X*.139-Z*.354,LINE,.32,.205)
	_tile(sill+Y*.01+Z*.35,X*3.66,-Z*.121,LINE,.32,.226)
	_box(_stop-Y*.056+Z*.043,Vector3(3.253,.16,.153),DUST,BRUSHED)
	for s:float in PAIR:
		var post:=_stop+X*s*1.547+Z*.21
		walls.append(Rect2(post.x-.171,end,.342,.57))
		_chamfer(post+Y*.529,Vector3(.317,1.067,.41),.038,.036,CAST)
		_box(post+Y*.719+Z*.194,Vector3(.247,.527,.073),INK)
		_box(post+Y*.752+Z*.238,Vector3(.103,.339,.028),GLOW_WARM,.47,.79)
		_box(post+Y*1.078,Vector3(.328,.06,.434),SAFFRON)
		if _tier>0:
			_cyl(post+Y*.318+Z*.185,post+Y*.318+Z*.274,.088,GRAPHITE,9)
			for j in 3:_box(post+Y*(.13+.038*j)+Z*.216,Vector3(.198,.017,.029),INK)

# Offset each right-angle corner along both inward normals. Adjacent
# rail sections now meet on the same upright, including around the well.
func _guard_run(points:Array[Vector2],closed:bool=false)->void:
	var line:Array[Vector3]=[]
	for q:Vector2 in points:line.append(Vector3(q.x,.0,q.y))
	var segments:=line.size() if closed else line.size()-1
	for i in segments:
		var j:=(i+1)%line.size()
		var delta:=points[j]-points[i]
		var offset:=Vector3(-delta.y,.0,delta.x).normalized()*.064
		line[i]+=offset
		line[j]+=offset
	for i in segments:_guard(line[i],line[(i+1)%line.size()],not closed and i==segments-1)

# Square tubing with yellow enamel on the top member. Keep the bars open
# below the hand so the water and lower plant can be seen through them.
func _guard(a:Vector3,b:Vector3,include_tip:bool)->void:
	var length:=a.distance_to(b)
	var along:=(b-a)/length
	var inside:=along.cross(Y)
	var count:=ceili(length/1.825)
	_stick(a-Y*.189,b-Y*.189,.184,.378,LOW_BEAM)
	_stick(a+Y*.09,b+Y*.09,.078,.174,ASH)
	_stick(a+Y*.568,b+Y*.568,.041,.043,COAT)
	_stick(a+Y*1.074,b+Y*1.074,.084,.069,SAFFRON,.54)
	if _tier>0:
		_stick(a+Y*.317,b+Y*.317,.026,.032,TIN)
		_stick(a+Y*.178,b+Y*.178,.093,.018,BRASS)
		_stick(a-Y*.354,b-Y*.354,.256,.059,CAST)
	for i in count+int(include_tip):
		var p:=a.lerp(b,float(i)/count)
		_box(p+Y*.536,Vector3(.073,1.086,.073),DUST,.46)
		_box(p+Y*.114,Vector3(.143,.229,.141),GRAPHITE)
		_box(p+Y*.953,Vector3(.094,.209,.093),SAFFRON)
		if _tier>0:
			_box(p+Y*.843,Vector3(.087,.054,.089),GRAPHITE)
			_box(p+Y*.045,Vector3(.193,.098,.187),TIN)
			for s:float in PAIR:
				var pin:=p+along*s*.072+inside*.068
				_cyl(pin+Y*.087,pin+Y*.113,.016,ZINC,6)

func _lights_panel()->void:
	var p:=PANEL_AT
	walls.append(Rect2(p.x-.106,p.z-.523,.599,1.046))
	_box(p+X*.221-Y*.483,Vector3(.346,1.268,.804),BLUE_IRON)
	_box(p+X*.185-Y*.994,Vector3(.492,.25,1.014),GRAPHITE)
	_chamfer(p+X*.172+Y*.021,Vector3(.383,.747,.954),.046,.021,SAFFRON)
	_box(p-X*.024,Vector3(.052,.636,.827),LOW_BEAM)
	_box(p-X*.049+Y*.197,Vector3(.032,.133,.559),INK)
	_box(p-X*.064+Y*.198,Vector3(.014,.067,.379),BRASS,.33,.52)
	_box(p-X*.061-Z*.137-Y*.075,Vector3(.038,.196,.262),GRAPHITE)
	for j in 3:
		var key:=p-X*.083-Z*(.062+j*.071)-Y*.078
		_box(key,Vector3(.019,.113,.041),TIN)
		_box(key+Y*.026-X*.018,Vector3(.027,.031,.042),SALT)
	var button:=p+Z*.159-Y*.071
	_cyl(button-X*.042,button-X*.087,.129,INK,13)
	_cyl(button-X*.085,button-X*.138,.093,RED,13,.077)
	_box(p+X*.137+Y*.43,Vector3(.532,.064,1.028),CAST)
	_box(p+X*.137+Y*.471,Vector3(.473,.03,.926),SAFFRON)
	for s:float in PAIR:
		var conn:=p+Z*s*.295
		_cyl(conn-Y*.98,conn-Y*.32,.044,INK,7)
		_cyl(conn-Y*.451,conn-Y*.347,.058,METAL,8)
		_box(p+Z*s*.478+Y*.036,Vector3(.203,.409,.033),ASH)
		_box(p+Z*s*.497+Y*.118,Vector3(.126,.16,.026),SALT)
	# Size both lenses for the same polygon count on low power.
	var post:=p+Z*.354+X*.209
	_cyl(post+Y*.462,post+Y*.824,.036,INK,7)
	_cyl(post+Y*.756,post+Y*.821,.111,CAST,11)
	_cyl(post+Y*.818,post+Y*.968,.09,BRASS,12,-1.,.35,.54)
	_cyl(post+Y*.968,post+Y*1.008,.101,GRAPHITE,11)
	_glow(post+Y*.9,BRASS,.596)

func panel_light()->ArrayMesh:
	_box(-X*.075+Y*.198,Vector3(.034,.067,.379),PROBE,.13,.96)
	var post:=Z*.354+X*.209
	_cyl(post+Y*.815,post+Y*.972,.096,GREEN,12,-1.,.38,.94)
	return finish()

# The nine pitched blades turn inside the static finger guard. All blade
# sections are local to the axle, including the coloured index at the tip.
func impeller()->ArrayMesh:
	var steps:=3 if _tier==0 else 6
	for j in 9:
		var u:=X.rotated(Z,TAU*j/9.)
		var a:=u*.562-Z.cross(u)*.144-Z*.132
		var b:=u*.562+Z.cross(u)*.166+Z*.113
		for k in steps:
			var f:=(k+1.)/steps
			var radial:=u.rotated(Z,.215*f*f)
			var tangent:=Z.cross(radial)
			var width:=.163+.493*f
			var rise:=.125+.09*f
			var c:=radial*(.562+2.867*f)-tangent*width-Z*rise
			var d:=radial*(.562+2.672*f)+tangent*width+Z*rise
			var strip:=c.lerp(d,.104)+Z*.024
			var last:=a.lerp(b,.104)+Z*.024
			_quad(a,c,strip,last,WASH,.58)
			if k==steps-1:
				var fraction:=.056*steps
				var lip:=strip.lerp(last,fraction)
				var heel:=d.lerp(b,fraction)
				_quad(last,lip,heel,b,METAL,.54)
				_quad(lip,strip,d,heel,SAFFRON if j%3==0 else BLUE_IRON)
			else:_quad(last,strip,d,b,CAST.lightened(.089*f),.54)
			a=c
			b=d
	_cyl(-Z*.365,Z*.239,.786,LOW_BEAM,22,.731)
	_cyl(Z*.231,Z*.358,.711,ANODE,22,.596)
	_cyl(Z*.347,Z*.409,.494,WASH,16,.42)
	_cyl(Z*.402,Z*.468,.286,BLUE_IRON,14,.212)
	if _tier>0:
		for i in 12:
			var p:=Y.rotated(Z,TAU*i/12.)*.56+Z*.344
			_cyl(p,p+Z*.062,.048,DUST,6)
	return finish()

# Concentric flanges and the deep intake are rings, not solid end caps.
func _shroud(c:Vector3,r:float,back:float,front:float,lip:float,tint:Color)->void:
	var n:=24 if _tier==0 else 40
	for i in n:
		var u:=X.rotated(Z,TAU*i/n)
		var v:=X.rotated(Z,TAU*(i+1)/n)
		var a:=c+u*r+Z*front
		var b:=c+v*r+Z*front
		_quad(a,b,c+v*r+Z*back,c+u*r+Z*back,tint.darkened(.32))
		_quad(b,a,a+u*lip,b+v*lip,tint,.52)
		_quad(b+v*lip,a+u*lip,c+u*(r+lip)+Z*back,c+v*(r+lip)+Z*back,tint.darkened(.15))

func _bank()->void:
	var c:=LAMP_AT
	_box(c-Z*2.249,Vector3(9.668,10.31,3.084),PUMP_BLUE)
	_box(c-Z*1.995-Y*8.173,Vector3(9.421,6.793,2.31),LOW_BEAM)
	_cyl(c-Z*1.02,c-Z*.612,4.112,SHADE,32)
	_shroud(c,3.89,-.812,.133,.596,CAST)
	_shroud(c,3.523,-.658,.463,.377,LOW_BEAM)
	_shroud(c,3.844,.151,.539,.179,ANODE)
	_shroud(c,3.557,.46,.568,.141,METAL)
	for i in 6:
		var radial:=X.rotated(Z,(i+.5)*PI/3.)
		_stick(c+radial*.924+Z*.604,c+radial*3.749+Z*.538,.078,.089,BLUE_IRON)
	_rim(c+Z*.594,Z,.923,.073,CAST,24)
	_rim(c+Z*.623,Z,2.371,.042,CAST,32)
	for s:float in PAIR:
		var side:=X*s
		var pad:=c+side*4.341+Y*3.625-Z*.426
		_box(pad,Vector3(.61,1.718,.881),BLUE_IRON)
		_box(pad+Z*.469,Vector3(.239,1.301,.079),GLOW_WARM,.42,.68)
		var base:=c+side*3.87-Y*3.776
		_box(base-Z*.531,Vector3(1.114,2.239,1.446),DUST)
		_box(base+Z*.243,Vector3(.673,1.481,.193),PIPE_RED)
		_box(base+Z*.36,Vector3(.564,.243,.051),SAFFRON)
		var uptake:=c+side*2.164+Y*3.77-Z*1.647
		_cyl(uptake,uptake+Y*13.68,.68,BLUE_IRON,15)
		for j in 3:
			var joint:=uptake+Y*(2.324+j*3.17)
			_cyl(joint,joint+Y*.237,.794,ANODE,15)
	if _tier>0:
		for j in 24:
			var bolt:=c+Y.rotated(Z,TAU*j/24.)*4.256+Z*.131
			_cyl(bolt,bolt+Z*.133,.078,METAL,6)
		_rim(c+Z*.617,Z,1.628,.026,INK,32)
		_rim(c+Z*.588,Z,3.063,.026,INK,38)

func _railway()->void:
	# The 06 trolley rides twin I-beams. A cross brace reaches the roof
	# above each ten-metre expansion joint, clear of both running faces.
	var axis:=X-Y*Track.SLOPE
	var start:=_stop+Y*5.475-Z*1.269
	for s:float in PAIR:
		var a:=start+Z*(s*.625)-axis*14.
		var b:=start+Z*(s*.625)+axis*49.
		_stick(a,b,.145,.38,CAST)
		_stick(a+Y*.215,b+Y*.215,.323,.084,LOW_BEAM)
		_stick(a-Y*.174,b-Y*.174,.334,.075,LOW_BEAM)
		_stick(a+Z*.082,b+Z*.082,.039,.045,BRASS)
	for i in range(-1,5):
		var anch:=start+axis*(i*10.-.49)+Y*.353
		_box(anch,Vector3(.31,.322,2.311),LOW_BEAM)
		for s:float in PAIR:
			var p:=anch+Z*s*.74
			_stick(p,p+Y*5.27-Z*(2.34+.74*s),.219,.243,CAST)
			_box(p+Z*s*.231,Vector3(.387,.348,.36),INK)
			_box(p+Z*s*.418,Vector3(.259,.126,.128),GLOW_WARM,.42,.69)
			if _tier>0:
				_stick(p+Y*.328,p+X*2.471+Y*4.63-Z*1.24,.067,.073,DUST)
		var top:=anch+Y*5.27-Z*2.34
		_box(top,Vector3(5.894,.42,2.141),LOW_BEAM)
		_box(top+Y*.22,Vector3(6.12,.146,2.274),CAST)
		_stick(top,Vector3(top.x,16.05,top.z),.385,.512,BLUE_IRON)
		_box(anch+Z*.896,Vector3(.975,.227,.223),CAST)
		_box(anch+Z*1.009,Vector3(.673,.046,.024),ANODE)
	for i in range(-3,10):
		var p:=start+axis*(i*3.276)+Z*.737
		_box(p,Vector3(.112,.224,.134),LOW_BEAM)
		_box(p+Z*.084,Vector3(.074,.128,.058),SALT)
	# The wheel carriage follows the grade. Its four suspension cables
	# run to the corners of the level cabin below it.
	var roll:=Basis(Z,-atan(Track.SLOPE))
	var first:=_p.size()
	_box(-Y*.409,Vector3(2.971,.48,2.185),BLUE_IRON)
	_box(-Y*.638,Vector3(2.467,.166,1.943),INK)
	_box(-Y*.809,Vector3(1.45,.385,1.12),CAST)
	_box(-Y*.376+Z*1.101,Vector3(2.876,.218,.069),SAFFRON)
	_box(-Y*.376+Z*1.16,Vector3(.354,.113,.067),RED,.27,.61)
	_cyl(-X*.571-Y*.738+Z*.863,X*.571-Y*.738+Z*.863,.311,CAST,12)
	for s:float in PAIR:
		var end:=X*s*1.205
		_box(end-Y*.293+Z*.978,Vector3(.559,.551,.238),INK)
		for t:float in PAIR:
			var wheel:=end+Y*.489+Z*t*.67
			_cyl(wheel-Z*t*.139,wheel+Z*t*.251,.303,GRAPHITE,12)
			_cyl(wheel+Z*t*.246,wheel+Z*t*.443,.243,SAFFRON,12)
			_cyl(wheel+Z*t*.435,wheel+Z*t*.532,.097,DUST,8)
			_stick(wheel+Z*t*.311,wheel-Z*t*.026-X*s*.285-Y*.819,.174,.137,CAST)
		_cyl(end-Y*.821+Z*.895,end-Y*.821+Z*1.127,.198,DUST,11)
		_cyl(end-Y*.821+Z*1.121,end-Y*.821+Z*1.158,.106,SAFFRON,10)
		var face:=X*s*.552-Y*.738+Z*.863
		_cyl(face,face+X*s*.109,.383,SAFFRON,12)
	if _tier>0:
		for j in 10:
			var x:=X*(j-4.5)*.104-Y*.738+Z*.863
			_cyl(x-X*.038,x+X*.038,.33,ANODE if j%4==0 else METAL,12)
	for k in range(first,_p.size()):
		_p[k]=start+roll*_p[k]
		_n[k]=roll*_n[k]
	for s:float in PAIR:
		for t:float in PAIR:
			var socket:=_stop+Vector3(1.506*s,2.544,t*1.028-1.269)
			var end:=start+roll*Vector3(1.188*s,-.748,.65*t)
			_cyl(socket,end,.043,DUST,7)
			_cyl(socket,socket+Y*.202,.092,GRAPHITE,8)
			_cyl(end-Y*.099,end+Y*.175,.106,SAFFRON,8)
			if _tier>0:_cyl(socket+Z*.043,end+Z*.043,.016,SALT,5)

# Match the 06 cage in the gallery at its parked height. The side nearest
# the player has a gap between the guard panels until the rider is aboard.
func _cage()->void:
	var p:=_stop-Z*1.269-Y*.335
	_chamfer(p+Y*.136,Vector3(3.49,.273,2.32),.061,.018,GRAPHITE)
	_chamfer(p+Y*.237,Vector3(3.554,.131,2.369),.052,.019,CAST)
	_box(p+Y*.181+Z*1.193,Vector3(3.386,.174,.036),SAFFRON)
	_box(p+Y*.048+Z*1.156,Vector3(3.23,.054,.11),DUST)
	for j in 12:
		_box(p+Y*.312+X*(j-5.5)*.254,Vector3(.216,.053,2.191),CAST if j%2 else BLUE_IRON,PIER_STEEL)
		_tile(p+Y*.185+X*(j-5.5)*.267+Z*1.216,X*.14,Y*.169+X*.083,INK)
	_box(p+Y*2.944-Z*.19,Vector3(3.21,.091,1.709),CAST)
	for j in 5:_box(p+Y*2.989-Z*.191+X*.511*(j-2),Vector3(.065,.121,1.798),LOW_BEAM)
	for s:float in PAIR:
		var side:=X*s
		var a:=p+side*1.61
		for t:float in PAIR:
			var leg:=a+Z*(1.05*t)
			_box(leg+Y*1.493,Vector3(.135,2.735,.135),SAFFRON,.48)
			_box(leg+Y*.33,Vector3(.321,.451,.265),INK)
			_box(leg+Y*1.45,Vector3(.155,1.055,.165),LOW_BEAM)
			_box(leg+Y*1.58,Vector3(.165,.28,.17),LETTER)
			_box(leg+Y*2.21,Vector3(.157,.278,.151),PIPE_RED)
			_box(leg+Y*2.835-side*.15,Vector3(.516,.242,.285),INK)
			_box(leg+Y*2.802-side*.056+Z*.16*t,Vector3(.278,.16,.102),SAFFRON)
			_box(leg+Y*.302+Z*.151*t,Vector3(.202,.151,.069),GLOW_WARM,.34,.89)
			_stick(leg+Y*2.363,leg-side*.443+Y*2.805,.09,.093,CAST)
			_stick(leg+Y*2.347,leg-Z*t*.444+Y*2.802,.087,.097,CAST)
			if _tier>0:
				_cyl(leg+Y*2.782+Z*.2*t,leg+Y*2.782+Z*.259*t,.061,DUST,7)
				var joint:=leg-side*.103+Y*2.952
				_box(joint,Vector3(.227,.189,.254),LOW_BEAM)
				_box(joint+Y*.1,Vector3(.245,.068,.268),SAFFRON)
				for i in 2:
					var heel:=leg+Y*(.642+.452*i)+Z*t*.093
					_box(heel,Vector3(.186,.072,.102),DUST)
					_cyl(heel+Z*.051*t,heel+Z*.073*t,.029,INK,6)
		_box(a+Y*2.825,Vector3(.165,.201,2.187),CAST)
		_box(a+Y*.593,Vector3(.112,.469,2.009),LOW_BEAM)
		_box(a+Y*.463+side*.081,Vector3(.093,.165,2.143),SAFFRON)
		_cyl(a-Z*1.05+Y*1.362,a+Z*1.05+Y*1.362,.062,SAFFRON,8)
		_cyl(a-Z*1.05+Y*.853,a+Z*1.05+Y*.853,.047,DUST,8)
		var beam:=p+Y*2.786+Z*1.043*s
		_box(beam,Vector3(3.31,.233,.162),SAFFRON)
		_box(beam+Y*.115,Vector3(3.361,.053,.224),BRASS)
		_box(beam-Y*.118,Vector3(3.16,.057,.188),INK)
		_box(beam-Y*.178,Vector3(1.591,.066,.168),FROST,.28,.942)
		# Threaded catches at both ends of the opening.
		var gate:=p+side*.637+Z*1.085
		_box(gate+Y*.791,Vector3(.073,.938,.143),CAST)
		_box(gate+Y*1.249,Vector3(.116,.181,.182),INK)
		_box(gate+Y*1.29+Z*.094,Vector3(.092,.061,.039),PROBE,.27,.766)
		_cyl(gate+Y*1.26,gate+Y*1.26+side*.972,.052,SAFFRON,8)
		_box(gate+Y*.533+side*.482,Vector3(.956,.408,.123),BLUE_IRON)
	var rear:=p-Z*1.068
	_box(rear+Y*.508,Vector3(3.131,.373,.115),LOW_BEAM)
	_cyl(rear-X*1.608+Y*1.26,rear+X*1.608+Y*1.26,.05,SAFFRON,8)
	for j in 7:_box(rear+X*.421*(j-3)+Y*.937,Vector3(.052,.644,.061),DUST)
	var plate:=p+Vector3(-1.097,.951,1.115)
	_box(plate,Vector3(.866,.858,.151),LOW_BEAM)
	_box(plate+Z*.093,Vector3(.803,.792,.056),SAFFRON)
	_print(plate+Z*.125,X,Y,"06",.428,BLACK)
	var tag:=p+Vector3(-.064,2.786,1.158)
	_box(tag,Vector3(1.561,.298,.041),SAFFRON)
	_print(tag+Z*.031,X,Y,"XM 1326",.199,BLACK)
	var fuse:=p+Vector3(1.171,.801,1.118)
	_box(fuse,Vector3(.681,.616,.152),INK)
	_box(fuse+Z*.091+Y*.061,Vector3(.532,.091,.033),PROBE,.34,.865)
	_box(fuse+Y*.327,Vector3(.754,.225,.187),DUST)
	for j in 5:_box(fuse+X*(j-2)*.098+Z*.09-Y*.124,Vector3(.043,.153,.045),CAST)
	for j in 3:
		var dot:=fuse+X*(j-1)*.153+Y*.321+Z*.091
		_cyl(dot,dot+Z*.032,.051,BRASS if j==2 else GRAPHITE,8,-1.,.36,.678 if j==2 else .0)
	# Brake lever and inboard desk, on the same side as the pilot's hands.
	var controls:=p+Vector3(.844,.915,.21)
	_box(controls,Vector3(.432,1.23,.598),LOW_BEAM)
	_box(controls+Y*.527-X*.084,Vector3(.597,.214,.651),SAFFRON)
	_box(controls+Y*.836+X*.111,Vector3(.128,.468,.504),INK)
	_box(controls+Y*.831+X*.039,Vector3(.043,.396,.434),GLASS,SCREEN)
	_cyl(controls-X*.263+Y*.554+Z*.16,controls-X*.379+Y*.73+Z*.161,.038,INK,7)
	_box(controls-X*.379+Y*.716+Z*.161,Vector3(.139,.153,.136),RED)
	_chamfer(p+Vector3(-1.106,.582,-.349),Vector3(.691,.548,1.033),.077,.028,INK)
	for x:float in [-1.352,-.868]:
		_box(p+Vector3(x,.611,-.349),Vector3(.077,.532,1.069),CAST)
	if _tier>0:
		for x:float in [-1.,1.]:
			for y:float in [-1.,1.]:
				var q:=plate+X*x*.337+Y*y*.331+Z*.117
				_cyl(q,q+Z*.022,.024,LOW_BEAM,6)
		var wire:=p+Vector3(-1.724,1.99,.822)
		_box(wire,Vector3(.206,.508,.317),LOW_BEAM)
		_box(wire-X*.106,Vector3(.023,.33,.188),SAFFRON)
		_lead(wire,wire-Z*1.49+Y*.658,.186,.024)
	_glow(p+Y*2.513+Z*1.149,FROST,1.265)

# The service gallery opens into a wider, much deeper transverse hall.
# The track and overhead pipes continue past the right side of the berth.
func _house()->void:
	_box(Vector3(18.,-11.43,-19.),Vector3(67.,.641,51.),SLATE,WATER)
	_box(Vector3(18.,2.4,-44.),Vector3(67.,29.,.577),BLUE_IRON)
	_box(Vector3(-14.637,2.4,-19.),Vector3(.68,29.,51.),CAST)
	_box(Vector3(50.428,2.4,-19.),Vector3(.68,29.,51.),BLUE_IRON)
	_box(Vector3(-1.,2.4,5.019),Vector3(28.,29.,.631),CAST)
	_box(Vector3(12.23,2.4,-6.52),Vector3(.863,29.,22.71),LOW_BEAM)
	_box(Vector3(31.105,2.4,-17.402),Vector3(37.94,29.,.707),CAST)
	_box(Vector3(18.,16.226,-19.),Vector3(67.,.546,51.),LOW_BEAM)
	_doorframe(Z*4.47,-Z,_span+.51,CAST,"",true)
	# Deep reveal on the concrete rear wall. The stock door leaves close
	# inside it so the player sees the back of a real threshold when turning.
	for s:float in PAIR:
		var side:=X*s
		var stile:=side*2.44+Y*2.32+Z*4.393
		_box(stile,Vector3(.416,5.17,.798),LOW_BEAM)
		_box(stile-Z*.438,Vector3(.268,4.922,.136),PUMP_BLUE)
		var stem:=stile+side*.418-Z*.239
		_cyl(stem-Y*13.829,stem+Y*13.967,.158,PIPE_RED,10)
		for j in 4:
			var v:=stem+Y*(2.33-j*2.12)
			_cyl(v,v+Y*.142,.218,METAL,10)
		_box(stile+side*3.852-Z*.029,Vector3(6.908,3.547,.721),LOW_BEAM)
		for j in 6:
			var pane:=stile+side*(.911+1.063*j)-Z*.403
			_box(pane,Vector3(.971,3.199,.09),GLOSS,GLASS_PANEL)
		_box(stile+side*3.908-Z*.493+Y*.478,Vector3(6.876,.109,.16),CAST)
	_box(Vector3(0.,4.31,4.326),Vector3(5.394,.896,.782),BLUE_IRON)
	_box(Vector3(0.,3.983,3.916),Vector3(4.911,.091,.123),SAFFRON)
	for i in 6:
		var x:=-8.634+i*10.906
		var bay:=Vector3(x,1.918-x*.071,-43.471)
		_box(bay,Vector3(10.764,24.659,1.31),CAST if i%2 else GLOSS)
		_box(bay+Y*5.334+Z*.806,Vector3(10.79,1.032,.366),PUMP_BLUE)
		_box(bay-Y*7.498+Z*.862,Vector3(10.79,.68,.522),LOW_BEAM)
		_box(bay+X*5.373+Z*1.124,Vector3(.637,26.373,1.078),BLUE_IRON)
		_box(bay+Z*.707+Y*2.39,Vector3(9.933,3.11,.127),INK)
		for j in 5:
			var panel:=bay+X*(j-2)*1.887+Y*2.39+Z*.818
			_box(panel,Vector3(1.713,2.754,.115),COAT if (i+j)%3 else CAST,GLASS_PANEL,.06)
		if _tier>0:
			_box(bay+Z*.908+Y*2.942,Vector3(9.923,.105,.127),LOW_BEAM)
			var pipe:=bay+X*4.229+Z*1.341
			_cyl(pipe-Y*12.889,pipe+Y*14.619,.384,BLUE_IRON,11)
			for j in 4:
				var p:=pipe+Y*(6.867-j*4.043)
				_cyl(p,p+Y*.227,.49,PIPE_RED,11)
	# Paired crane rails, transverse roof trusses, and drop lights.
	for s:float in PAIR:
		var wall_x:=11.79 if s>0. else -14.25
		var sill:=Vector3(wall_x,4.862,-6.445)
		_box(sill-X*s*.211,Vector3(.566,.639,22.50),PUMP_BLUE)
		_box(sill-X*s*.341-Y*8.113,Vector3(.911,.524,22.56),BLUE_IRON)
		_box(sill-X*s*.772-Y*8.057,Vector3(.123,.266,22.511),PIPE_RED)
		for i in 5:
			var bay:=Vector3(wall_x,1.118,2.32-i*4.394)
			_box(bay-X*s*.149,Vector3(.429,6.098,4.287),CAST if i%2 else ROOF)
			_box(bay-X*s*.246+Z*2.134,Vector3(.626,24.29,.381),BLUE_IRON)
			_box(bay-X*s*.422+Y*6.209,Vector3(.186,3.819,4.081),INK)
			for j in 3:
				var window:=bay-X*s*.549+Y*6.206+Z*1.292*(j-1)
				_box(window,Vector3(.103,3.673,1.151),WASH if (i+j)%3 else CAST,GLASS_PANEL,.12)
			_box(bay-X*s*.637+Y*6.861,Vector3(.131,.137,4.098),BLUE_IRON)
			if _tier>0:
				_box(bay-X*s*.597+Z*2.134,Vector3(.134,23.766,.213),METAL,BRUSHED)
				for j in 4:
					_box(bay-X*s*.39+Y*(1.872+j*.167),Vector3(.12,.071,3.831),INK)
			if i%2==0:
				var strip:=bay-X*s*.437+Z*1.043
				_box(strip,Vector3(.518,3.118,.577),LOW_BEAM)
				_box(strip-X*s*.29,Vector3(.14,2.314,.181),FROST,.36,.743)
		var channel:=Vector3(s*2.334,9.77,-6.82)
		_box(channel,Vector3(.234,.287,23.477),BLUE_IRON)
		for j in 5:_box(channel+Y*.361+Z*(10.782-j*5.186),Vector3(.29,.559,.329),CAST)
		var rail:=Vector3(s*8.4,9.83,-6.82)
		_box(rail,Vector3(.431,.962,23.477),LOW_BEAM)
		_box(rail-Y*.474,Vector3(.669,.137,23.621),ANODE)
	for i in 5:
		var girder:=Vector3(-1.,10.488,3.962-i*5.186)
		for h:float in [0.,1.73]:_box(girder+Y*h,Vector3(26.28,.256,.397),CAST)
		for j in 9:
			var rib:=girder+X*(j-4)*2.876
			var d:=X*1.438*(1. if j%2 else -1.)
			_stick(rib-d,rib+d+Y*1.73,.193,.194,ROOF)
		var mount:=girder+Y*3.725
		_box(mount,Vector3(.416,4.183,.438),BLUE_IRON)
	for i in 3:
		var light:=Vector3(.0,4.124+(.816 if i==2 else .0),1.493-i*7.478)
		_box(light+Y*.337,Vector3(5.138,.354,.314),LOW_BEAM)
		_box(light+Y*.176,Vector3(5.197,.109,.486),CAST)
		for s:float in PAIR:
			var end:=light+X*2.334*s
			_box(end+Y*(9.77-light.y)*.5,Vector3(.121,9.77-light.y,.173),BLUE_IRON)
			_stick(end+Y*1.194,end+Y*.323-X*s*.956,.1,.106,DUST)
			_box(end+Y*.345,Vector3(.258,.457,.426),SAFFRON)
		_grid_light(light+Y*.071,2.091,GLOW_WARM if i==0 else FROST)
		if _tier>0 and i<2:
			var rise:=Y*.816 if i==1 else Vector3.ZERO
			_lead(light+Y*.619+X*2.268,light+Y*.619+X*2.268-Z*7.478+rise,.787,.027)
			_lead(light+Y*.681+X*2.292,light+Y*.681+X*2.292-Z*7.478+rise,.531,.024)
	# The lit operator's booth is opposite the berth, behind the moving
	# trolley's envelope. A narrow maintenance landing runs below it.
	var booth:=Vector3(-6.351,1.77,-27.779)
	_box(booth,Vector3(8.616,4.784,5.374),BLUE_IRON)
	_box(booth+Y*2.541,Vector3(9.383,.487,6.537),CAST)
	_box(booth-Y*2.207+Z*2.689,Vector3(8.837,.514,.737),PUMP_BLUE)
	for i in 7:
		var pane:=booth+X*(i-3)*1.172+Z*2.714+Y*.454
		_box(pane,Vector3(1.079,2.776,.209),DUST if i in [1,4,5] else GLOSS,GLASS_PANEL,.211 if i in [1,4,5] else .014)
		if _tier>0:_box(pane+Z*.111+Y*.566,Vector3(1.158,.067,.062),INK)
		if i%3==1:_box(pane+Y*1.134+Z*.143,Vector3(.896,.071,.041),GLOW_WARM,.51,.63)
	_box(booth+Z*2.961-Y*.979,Vector3(8.703,.143,.55),ROOF)
	_box(booth+Z*2.622-Y*3.309,Vector3(10.119,.429,3.997),LOW_BEAM)
	_box(booth+Z*4.643-Y*3.137,Vector3(10.13,.172,.109),SAFFRON)
	for j in 7:
		var foot:=booth+X*(j-3)*1.655-Y*3.147+Z*4.512
		_box(foot+Y*.537,Vector3(.078,1.102,.071),DUST)
	for h:float in [.479,1.082]:
		_box(booth+Z*4.51-Y*(3.147-h),Vector3(9.996,.071,.071),BRASS)
	for s:float in PAIR:
		var pier:=booth+X*s*3.473-Y*7.964
		_box(pier,Vector3(.794,11.233,1.518),CAST)
		_stick(pier-Y*.121+Z*.61,pier+Y*4.616+Z*4.106,.468,.534,BLUE_IRON)
		_box(pier+Y*3.968+Z*2.119,Vector3(.611,.589,4.406),CAST)
	_box(Vector3(-6.341,8.627,-27.735),Vector3(1.49,8.969,1.636),LOW_BEAM)

# The loop surrounds the first intake. The second can be seen from the balcony.
func _pump_motor(p:Vector3)->void:
	var side:=X*signf(p.x)
	var n:=11 if _tier==0 else 18
	_cyl(Vector3(p.x,-11.41,p.z),p-Y*2.061,.638,BLUE_IRON,n)
	_cyl(p-Y*2.769,p-Y*1.222,1.138,PUMP_BLUE,n)
	_cyl(p-Y*2.093,p-Y*1.872,1.195,CAST,n)
	_cyl(p-Y*1.421,p-Y*1.194,1.157,ANODE,n)
	_cyl(p-Y*1.192,p-Y*.926,.679,LOW_BEAM,n)
	_cyl(p-Y*.926,p+Y*.662,.877,CAST,n)
	_cyl(p-Y*.923,p-Y*.722,.996,METAL,n)
	_cyl(p+Y*.53,p+Y*.753,.988,PUMP_BLUE,n)
	_cyl(p+Y*.753,p+Y*.945,.859,LOW_BEAM,n,.697)
	_cyl(p+Y*.938,p+Y*.981,.573,BLACK,n)
	_rim(p+Y*.999,Y,.597,.034,ANODE,n)
	for i in n:
		var rad:=X.rotated(Y,TAU*i/n)
		_prism(p+rad*.877-Y*.069,rad*.086,Y*.657,rad.cross(Y)*.041,DUST,.49)
		if _tier>0:
			var bolt:=p+rad*.927+Y*.748
			_cyl(bolt,bolt+Y*.068,.047,INK,6)
			_cyl(bolt-Y*1.52,bolt-Y*1.412,.052,METAL,6)
	for i in 7:
		var stripe:=p+Y*.994+Z*(i-3)*.143
		var length:=sqrt(.335-pow((i-3)*.143,2.))
		_box(stripe,Vector3(length*2.,.026,.047),DUST)
	var outflow:=p-Y*1.689
	_cyl(outflow,outflow+side*(8.081 if side.x>.0 else 11.225),.49,PUMP_BLUE,n)
	for i in 3:
		var union:=outflow+side*(1.46+3.017*i)
		_cyl(union,union+side*.203,.631,CAST,n)
		if _tier>0:
			_cyl(union+side*.072,union+side*.124,.644,ANODE,n)
	var elbow:=p+side*.472+Z*1.488
	var points:=[elbow-Y*2.334,elbow+Y*.272]
	for k in 5:
		var phi:=(k+1)*PI*.1
		points.append(elbow+Y*(.272+.513*sin(phi))-side*.513*(1.-cos(phi)))
	points.append(p-side*.39+Z*1.488+Y*.785)
	_tube(points,Z,.124,PIPE_RED,8)
	_cyl(elbow-Y*1.99,elbow-Y*1.824,.152,TIN,8)
	_cyl(elbow-Y*2.341,elbow-Y*2.341-Z*.877,.161,PIPE_RED,9)
	var tap:=p+Y*.785-side*.357+Z*1.488
	_cyl(tap,tap-Y*.426,.104,BLUE_IRON,8)
	_cyl(tap-Y*.403,tap-Y*.403-Z*.92,.106,BLUE_IRON,8)
	_pressure(tap+Z*.167,Z,.212,.714)
	var junction:=p-side*.884
	_box(junction,Vector3(.32,.641,.726),BLUE_IRON)
	_box(junction-side*.159,Vector3(.097,.523,.614),DUST)
	_box(junction-side*.209,Vector3(.032,.278,.341),INK)
	for i in 4:
		_box(junction-side*.227+Y*(i-1.5)*.064,Vector3(.018,.034,.216),DUST)
	if _tier>0:
		_cyl(junction-side*.178,junction-side*.412,.058,DUST,8)
		_wheel(junction-side*.483,-side,.289,ANODE)

# Bordering the pump station are two full-height standpipes. The red
# supply rounds a swept bend to feed the headers behind the turbine.
func _standpipe(hub:Vector3)->void:
	var n:=10 if _tier==0 else 16
	var side:=X*signf(hub.x)
	var start:=hub-Y*11.39
	var top:=hub+Y*5.146
	var bend:=[start,top]
	for i in 6:
		var angle:=(i+1)*PI/12.
		bend.append(top+Y*(sin(angle)*1.38)-Z*(1.-cos(angle))*1.38)
	bend.append(Vector3(top.x,top.y+1.38,-43.891))
	_tube(bend,X,.647,PIPE_RED,n)
	for j in 5:
		var flange:=hub+Y*(4.575-3.147*j)
		_cyl(flange,flange+Y*.21,.794,LOW_BEAM,n)
		_cyl(flange+Y*.06,flange+Y*.16,.812,DUST,n)
		if _tier>0:
			for i in 10:
				var bolt:=flange+X.rotated(Y,i*TAU*.1)*.726
				_cyl(bolt-Y*.063,bolt+Y*.261,.037,METAL,6)
	for j in 5:
		var p:=top+Y*1.38-Z*(2.441+j*6.479)
		_cyl(p,p-Z*.239,.775,CAST,n)
		_box(p+Y*4.968,Vector3(.189,9.112,.323),LOW_BEAM)
	var tap:=hub-side*.663+Y*.877
	_cyl(tap,tap-side*.317,.121,DUST,9)
	_cyl(tap-side*.216,tap-side*.314,.268,LOW_BEAM,10)
	_wheel(tap-side*.42,-side,.473,ANODE)
	if _tier>0:
		_pressure(tap-side*.074+Y*1.172,-side,.264,1.928)
		var tail:=hub+Z*1.028
		_cyl(tail-Y*11.136,tail+Y*16.13,.169,CAST,10)
		for j in 6:
			var q:=tail+Y*(6.773-j*2.462)
			_cyl(q,q+Y*.128,.221,METAL,10)
			_box(q-Z*.33,Vector3(.111,.086,.659),LOW_BEAM)

func _pumps()->void:
	_pump_motor(Vector3(-3.273,.202,-10.216))
	_pump_motor(Vector3(4.263,-1.236,-6.547))
	_standpipe(Vector3(-9.721,.0,-7.926))
	_standpipe(Vector3(7.834,.0,-2.876))
	# Outboard worklights on the loop and console contribute to the deck reflections.
	for row:Array in [[-7.682,-12.219],[5.681,-10.174]]:
		var base:=Vector3(row[0],.0,row[1])
		var side:=-X*signf(base.x)
		var bulb:=base+Y*2.69+side*.581
		_box(base+Y*1.338,Vector3(.093,2.881,.126),BLUE_IRON)
		_stick(base+Y*2.224,bulb+Y*.119,.069,.061,DUST)
		_box(bulb+Y*.116,Vector3(1.347,.107,.321),LOW_BEAM)
		_box(bulb+Y*.032,Vector3(1.049,.069,.254),CAST)
		_box(bulb-Y*.029,Vector3(.923,.076,.153),GLOW_WARM,.201,.911)
		_glow(bulb-Y*.111,GLOW_WARM,.937)
	# Transverse floor joists, trussed legs and a low return pipe are
	# visible between the catwalk edges from any point on the outer loop.
	for i in 5:
		var joist:=Vector3(-.967,-.521,1.72-i*5.034)
		_box(joist,Vector3(15.117,.378,.384),CAST)
		_box(joist-Y*.213,Vector3(15.121,.093,.498),BLUE_IRON)
		for s:float in PAIR:
			var post:=joist+X*s*5.968
			_box(post-Y*5.403,Vector3(.388,10.663,.411),BLUE_IRON)
			_box(post-Y*3.123,Vector3(.559,.667,.619),CAST)
			_stick(post-Y*3.047,post-X*s*2.169,.207,.183,TIN)
			if _tier>0:
				_box(post-Y*5.141+Z*.219,Vector3(.21,10.293,.066),CAST)
				_box(post-Y*8.743,Vector3(.618,.381,.621),PIPE_RED)
				if i!=4:
					_stick(post-Y*6.575,post-Z*5.034-Y*2.936,.176,.132,DUST)
	for s:float in PAIR:
		var pipe:=Vector3(7.26*s,-5.554,4.797)
		_cyl(pipe,pipe-Z*29.81,.644,BLUE_IRON,13)
		_cyl(pipe+Y*.834,pipe+Y*.834-Z*29.81,.166,ANODE,9)
		for i in 6:
			var brace:=pipe-Z*(2.934+5.014*i)
			_cyl(brace,brace-Z*.237,.742,CAST,12)
			_box(brace-Y*.784,Vector3(1.72,.221,.447),CAST)
			if i%2:
				_box(brace-Y*.779-X*s*.875,Vector3(.072,.116,.349),FROST,.242,.753)
	# A lower station catches the trolley for overhaul. Nothing rises in
	# front of the yellow line or through the floor of the live cabin.
	var pad:=_stop-Y*2.774-Z*1.269
	_box(pad,Vector3(5.512,.414,3.231),LOW_BEAM)
	for s:float in PAIR:
		_box(pad+X*s*2.658,Vector3(.33,.492,3.367),SAFFRON)
		var beam:=pad+Z*s*1.265-Y*.966
		_box(beam,Vector3(12.197,.532,.352),CAST)
		_box(beam+Y*.256,Vector3(12.193,.113,.432),LOW_BEAM)
		_box(pad+X*s*4.576-Y*4.783,Vector3(.696,7.896,2.881),BLUE_IRON)
		_stick(beam+X*s*4.526-Y*3.37,beam+X*s*1.829,.36,.432,CAST)
	for j in 12:
		_box(pad+X*(j-5.5)-Y*1.253,Vector3(.282,.238,2.927),LOW_BEAM)

# Seen past the pilot light, the first receiver and its service ladder sit
# a full span away. The descending grade matches the wheel beams above.
func _next_berth()->void:
	var p:=_stop+Vector3(Track.SPAN,-2.775-Track.SPAN*Track.SLOPE,-1.269)
	_box(p-Y*.241,Vector3(5.472,.475,3.182),CAST)
	_box(p-Z*1.608-Y*.152,Vector3(5.508,.211,.104),SAFFRON)
	for s:float in PAIR:
		var pad:=p+X*2.672*s
		_box(pad,Vector3(.311,.387,3.505),BRASS)
		_box(pad-Z*1.216+Y*.689,Vector3(.142,1.577,.132),LOW_BEAM)
		_box(pad-Z*1.216+Y*1.539,Vector3(.201,.312,.194),GLOW_WARM,.34,.963)
		_box(p+Z*1.213*s-Y*1.051,Vector3(12.127,.393,.307),LOW_BEAM)
		_box(p+Z*1.213*s-Y*.894,Vector3(12.229,.09,.388),DUST)
		var pier:=p+X*4.579*s-Y*3.117
		_box(pier,Vector3(.709,4.633,2.695),BLUE_IRON)
		_box(pier-Z*3.42+Y*1.467,Vector3(.721,.511,9.837),CAST)
		_stick(pier+Y*1.392,pier-Z*6.923-Y*1.81,.431,.476,CAST)
	# The deep wall at the far end of the rail has a green inspection
	# band. Amber lamps follow the busway around its inner corner.
	for j in 4:
		var cell:=Vector3(49.613,1.134,-19.853-j*6.113)
		_box(cell,Vector3(1.074,25.763,.721),LOW_BEAM)
		_box(cell-X*.569,Vector3(.258,25.764,.431),CAST)
		_box(cell-X*.596-Y*3.021,Vector3(.736,3.417,.748),INK)
		_box(cell-X*.981-Y*3.024,Vector3(.071,2.471,.238),GLOW_WARM,.4,.885)
	for h:float in [-5.711,3.844]:
		_box(Vector3(49.92,h,-30.814),Vector3(.781,.786,25.971),PUMP_BLUE)
		_box(Vector3(49.37,h+.378,-30.814),Vector3(.527,.184,25.971),DUST)
	for j in 3:
		var pylon:=Vector3(11.886+12.472*j,-3.379,-34.023)
		_box(pylon,Vector3(1.244,16.342,1.296),CAST)
		_box(pylon+Y*3.034,Vector3(1.672,1.581,1.764),BLUE_IRON)
		_box(pylon+Y*6.726,Vector3(1.627,2.961,1.717),BLUE_IRON)
		_box(pylon+Y*6.726+Z*.921,Vector3(.162,2.233,.135),FROST,.251,.663)
		_box(pylon+Y*6.726-X*.863,Vector3(.119,2.261,.184),FROST,.251,.663)
		_stick(pylon+Y*3.314,pylon+Y*6.259+X*4.156,.244,.297,DUST)
		_box(pylon+Y*6.294+X*6.071,Vector3(12.48,.566,.936),BLUE_IRON)
		if _tier>0:
			_box(pylon+Y*6.541+X*6.071,Vector3(12.489,.113,1.241),ANODE)
			_lead(pylon+Y*6.261+Z*.439,pylon+Y*6.261+Z*.439+X*12.469,1.034,.064)
	_cyl(Vector3(9.44,4.508,-34.246),Vector3(50.281,4.508,-34.246),.719,PUMP_BLUE,12)
	_cyl(Vector3(9.44,.078,-34.246),Vector3(50.136,.078,-34.246),.542,PIPE_RED,12)
	for j in 6:
		var ring:=Vector3(12.631+j*6.237,4.508,-34.246)
		_cyl(ring,ring+X*.25,.819,CAST,12)
		if _tier>0:_cyl(ring-Y*4.43,ring-Y*4.43+X*.228,.637,METAL,12)
	var ladder:=Vector3(11.886,.0,-33.273)
	for s:float in PAIR:
		_box(ladder+X*s*.546-Y*.883,Vector3(.087,8.647,.121),BRASS)
	for j in 22:_box(ladder+Y*(3.3-j*.392),Vector3(1.117,.064,.093),DUST)
