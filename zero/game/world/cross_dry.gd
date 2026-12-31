## The light footbridge and the pump gallery share the same plate level.
## Everything except the hand lever and the impeller is a single surface.
extends "res://world/link_landings.gd"

const GALLERY_X:=7.2
const GALLERY_HALF:=1.45
const NEAR_Z:=-6.
const FAR_Z:=-18.
const PUMP_AT:=Vector3(3.8,-1.52,-12.)
const LEVER_AT:=Vector3(8.23,1.03,-12.)
const CATWALK:=Color("606a70")
const DEEP_TEAL:=Color("36595c")
const MARIGOLD:=Color("d4954d")
const VERMILION:=Color("bd4b2e")
const LIVER:=Color("68342b")
const HULL_BLUE:=Color("304452")
const SHADOW:=Color("14191e")
const MORTAR:=Color("706761")
const PORCELAIN:=Color("c6c2b4")
const GUNMETAL:=Color("444d50")
const LILAC:=Color("645961")
const SCRUB:=Color("978977")

func build(link:int,tier:int,alerted:bool,path:Array[Vector3],w:float)->void:
	_id=link
	_tier=tier
	_span=w
	_alarm=alerted
	_stop=path.back()
	_crossing()
	_pump()
	_hood()
	_customs()
	_drydock()
	_freighter()
	if not joined:
		_apron()
		_skyline()

# Decals, inset faces and open shafts share a double-sided material.
func _panel(p:Vector3,u:Vector3,v:Vector3,col:Color,polish:float=.23,lamp:float=.0)->void:
	u*=.5
	v*=.5
	_quad(p-u-v,p+u-v,p+u+v,p-u+v,col,polish,lamp)

func _sleeve(a:Vector3,b:Vector3,r:float,c:Color,n:int=8,r2:float=-1.,polish:float=.37)->void:
	if r2<.0:r2=r
	var dir:=(b-a).normalized()
	var u:=dir.cross(Z if absf(dir.y)>.9 else Y).normalized()
	var v:=dir.cross(u)
	var prev:=u
	for i in n:
		var t:=(i+1.)*TAU/n
		var curr:=u*cos(t)+v*sin(t)
		_quad(a+prev*r,a+curr*r,b+curr*r2,b+prev*r2,c,polish)
		prev=curr

func _collar(p:Vector3,n:Vector3,inner:float,outer:float,col:Color,count:int=16)->void:
	var u:=n.cross(Z if absf(n.y)>.9 else Y).normalized()
	var v:=n.cross(u)
	var prev:=u
	for i in count:
		var t:=(i+1.)*TAU/count
		var curr:=u*cos(t)+v*sin(t)
		if inner>0.:_quad(p+prev*outer,p+curr*outer,p+curr*inner,p+prev*inner,col,.43)
		else:_tri(p,p+prev*outer,p+curr*outer,col,.43)
		prev=curr

func _catenary(a:Vector3,b:Vector3,drop:float,r:float,col:Color=SHADOW)->void:
	var count:=5 if _tier==0 else 8
	var points:=[]
	for j in count+1:
		var u:=float(j)/count
		points.append(a.lerp(b,u)-Y*(4.*u*(1.-u)*drop))
	_tube(points,(b-a).cross(Y).normalized(),r,col,4 if _tier==0 else 6)

# Four independent deck rectangles are joined at their edges. All turns
# below use the same centre lines and offsets as the walking volumes.
func _crossing()->void:
	var inner:=GALLERY_X-GALLERY_HALF
	var outer:=GALLERY_X+GALLERY_HALF
	var z0:=NEAR_Z+GALLERY_HALF
	var z1:=NEAR_Z-GALLERY_HALF
	var z2:=FAR_Z+GALLERY_HALF
	var z3:=FAR_Z-GALLERY_HALF
	# Cut the plate at actual joints. These vertices pick up light from
	# opposite sides of the lane even without per-pixel shadowing.
	var sections:=[4.8,.0,z0,z1,-11.4,-14.1,z2,z3,-22.5,_stop.z]
	for i in range(1,sections.size()):
		var a:float=sections[i-1]
		var b:float=sections[i]
		var plate:=CATWALK.darkened(.07 if i%3==0 else .0)
		_slab(-_span,_span,b,a,.0,plate,PIER_STEEL)
		if i>1:_joint(Vector3(.0,.006,a),X,2.*_span-.31,i in [2,5,9])
	for z:float in [NEAR_Z,FAR_Z]:
		_slab(_span,inner,z-GALLERY_HALF,z+GALLERY_HALF,.0,DEEP_TEAL.lightened(.12),PIER_STEEL)
		_joint(Vector3(_span,.006,z),Z,2.*GALLERY_HALF-.33,true)
		_joint(Vector3(inner,.006,z),Z,2.*GALLERY_HALF-.33,false)
	for j in 5:
		var step:=(z0-z3)/5.
		_slab(inner,outer,z0-step*(j+1),z0-step*j,.0,DEEP_TEAL.lightened(.12-.051*(j%2)),PIER_STEEL)
		if j>0:_joint(Vector3(GALLERY_X,.006,z0-j*step),X,GALLERY_HALF*2.-.34,j%2==0)
	# Each run is ordered with the footpath to the right of the guard.
	# There is no bar or toe plate across either arm of the loop.
	var perimeter:=[
		Vector3(-_span,0,4.36),Vector3(-_span,0,_stop.z),Vector3(_span,0,_stop.z),
		Vector3(_span,0,z3),Vector3(outer,0,z3),Vector3(outer,0,z0),
		Vector3(_span,0,z0),Vector3(_span,0,4.36)]
	var pump_hole:=[Vector3(_span,0,z1),Vector3(inner,0,z1),Vector3(inner,0,z2),
		Vector3(_span,0,z2),Vector3(_span,0,z1)]
	for i in range(1,perimeter.size()):
		if i!=2:_guard(perimeter[i-1],perimeter[i],false,i in [1,7])
	for i in range(1,pump_hole.size()):_guard(pump_hole[i-1],pump_hole[i],true,false)
	for z:float in [-2.65,-8.83,-20.96]:
		_chevron(Z*z+Y*.012,-Z,PORCELAIN,.78)
	for s:float in PAIR:
		_chevron(Vector3(3.3,.011,-12.+6.*s),s*X,MARIGOLD,.57)
	# A short, painted lead-in line turns onto the service route.
	for j in 2:
		var z:=NEAR_Z if j==0 else FAR_Z
		var side:=1. if j==0 else -1.
		var a:=Vector3(.85,.013,z+side*1.05)
		var b:=Vector3(2.35,.013,z)
		for k in 3:
			var q:=a.lerp(b,float(k)/3.)
			_panel(q,(b-a)*.203,(a-b).normalized().cross(Y)*.08,MARIGOLD)
	_mast_lamp(Vector3(-_span-.09,.0,-1.93))
	_mast_lamp(Vector3(_span+.09,.0,-20.04))
	_edge_fittings()
	# Two riveted lower trusses span the empty basin. The service spur is
	# carried by transverse girders, not by the removable pump housing.
	for s:float in PAIR:
		var at:=X*s*(_span-.179)
		_box(at-Y*1.16-Z*10.19,Vector3(.178,.201,29.62),GUNMETAL)
		for i in 12:
			var start:=at+Z*(4.52-i*2.465)
			_stick(start-Y*(.25 if i%2==0 else 1.16),start-Z*2.465-Y*(1.16 if i%2==0 else .25),.124,.131,STEEL)
		for z:float in [NEAR_Z,FAR_Z]:
			var q:=X*3.4+Z*(z+s*1.304)
			_box(q-Y*.54,Vector3(10.4,.581,.108),HULL_BLUE)
			_box(q-Y*.824,Vector3(10.43,.095,.27),STEEL)

func _joint(p:Vector3,side:Vector3,width:float,heavy:bool)->void:
	var front:=side.cross(Y)
	var depth:=.151 if heavy else .047
	_panel(p,side*width,-front*depth,SHADOW)
	_panel(p+Y*.0017+front*depth*.288,side*width,-front*depth*.278,METAL,.63)
	if not heavy:return
	_panel(p+Y*.003-front*.025,side*width,-front*.044,GUNMETAL)
	if _tier:
		for i in 8:
			var q:=p+side*(width*.122*(i-3.5))+Y*.006+front*.04
			_collar(q,Y,.0,.021,ASH,6)

func _chevron(p:Vector3,forward:Vector3,paint:Color,size:float)->void:
	var along:=forward*size
	var side:=along.cross(Y)
	for i in 2:
		var tip:=p+along*(.45-.33*i)
		for s:float in PAIR:
			var end:=tip+side*s*.48-along*.339
			if s>0.:_quad(tip-along*.136,end-along*.136,end,tip,paint)
			else:_quad(tip,end,end-along*.136,tip-along*.136,paint)

func _guard(a:Vector3,b:Vector3,pit:bool,end_post:bool)->void:
	var span:=a.distance_to(b)
	var f:=(b-a)/span
	var inward:=f.cross(Y)
	var base:=a+inward*.054
	var tip:=b+inward*.054
	var count:=ceili(span/1.86)
	var coating:=MARIGOLD if not pit else PORCELAIN
	_stick(base-Y*.141,tip-Y*.141,.174,.386,SHADOW)
	_stick(base+Y*.105,tip+Y*.105,.078,.154,GUNMETAL,.31)
	_stick(base+Y*.176,tip+Y*.176,.086,.026,coating)
	_sleeve(base+Y*1.12-f*.052,tip+Y*1.12+f*.052,.046,coating,6 if _tier==0 else 10,-1.,.57)
	if end_post:
		_collar(tip+Y*1.12+f*.053,f,.0,.047,SHADOW,8)
		_collar(base+Y*1.12-f*.053,-f,.0,.047,SHADOW,8)
	for h:float in [.426,.764]:_sleeve(base+Y*h,tip+Y*h,.0155,METAL,4 if _tier==0 else 6)
	# Drains and turned-up edges leave a plain centre strip underfoot.
	var middle:=(base+tip)*.5
	_panel(middle+inward*.158+Y*.008,f*(span-.21),-inward*.211,GRIME)
	_panel(middle+inward*.31+Y*.009,f*(span-.395),-inward*.054,coating if pit else PORCELAIN)
	var slats:=roundi((span-.29)/(.182 if _tier==0 else .114))
	for i in slats:
		var t:=(i+.5)/slats
		var g:=middle+inward*.157+Y*.011+f*((span-.29)*(t-.5))
		_panel(g,f*.046,-inward*.174,GUNMETAL,.65)
	for j in count+int(end_post):
		var pos:=base+f*(span*j/count)
		var q:=pos+inward*.043
		_box(pos+Y*.154,Vector3(.128,.306,.128),ASH)
		_box(pos+Y*.677,Vector3(.071,.874,.071),Color("9ca5a0"),BRUSHED)
		_box(pos+Y*1.079,Vector3(.102,.089,.102),HULL_BLUE)
		_panel(q+Y*.893,f*.072,inward.cross(f)*.093,MARIGOLD)
		if _tier>0:
			_stick(pos+Y*.033-f*.122,pos+Y*.033+f*.122,.274,.067,STEEL,.57)
			_sleeve(pos+Y*.226,pos+Y*.294,.087,METAL,8)
			_sleeve(pos+Y*1.12-f*.069,pos+Y*1.12+f*.069,.057,GUNMETAL,9)
			for h:float in [.426,.764]:_sleeve(pos+Y*h-f*.056,pos+Y*h+f*.056,.029,TIN,6)
			for s:float in PAIR:
				var bolt:=q+f*.079*s+inward*.038+Y*.068
				_collar(bolt,Y,.0,.026,ZINC,6)

func _mast_lamp(at:Vector3)->void:
	var inside:=-X*signf(at.x)
	_box(at+Y*.161,Vector3(.274,.768,.247),DEEP_TEAL)
	_sleeve(at+Y*.477,at+Y*4.808,.079,GLOSS,8,.057)
	var tip:=at+Y*4.807+inside*.694
	_stick(at+Y*4.814-inside*.13,tip,.11,.1,TIN)
	_stick(at+Y*4.214,tip-inside*.22,.065,.066,GUNMETAL)
	_box(tip,Vector3(.521,.139,.338),GRAPHITE)
	_panel(tip-Y*.072,X*.443,Z*.248,GLOW_WARM,.06,.82)
	_glow(tip-Y*.162,GLOW_WARM,1.09)
	if _tier>0:
		for h:float in [.52,.64,2.46,3.05]:
			_cyl(at+Y*h,at+Y*(h+.039),.091,INK,8)
		_catenary(tip+inside*.231,at+Y*4.244,.197,.014)

# The service brake swings in a notch between two cast bearing cheeks.
# Pivots are local so quality changes can reuse scene transforms.
func pump_lever()->ArrayMesh:
	var vermilion:=Color("d44130")
	_cyl(-Z*.171,Z*.171,.111,OXIDE,14)
	_cyl(-Z*.243,Z*.243,.048,ZINC,8,-1.,.61)
	_cyl(Y*.05,Y*.45,.038,ZINC,8,-1.,.72)
	_cyl(Y*.101,Y*.26,.057,vermilion,8,.039)
	_cyl(Y*.446-Z*.197,Y*.446+Z*.197,.067,vermilion,10)
	for s:float in PAIR:
		var base:=Y*.446+Z*.147*s
		_sleeve(base,base+Z*s*.024,.069,PEARL,10)
		_cyl(base+Z*s*.047,base+Z*s*.065,.073,LIVER,10,.054)
	return _out()

func _vane(t:float,theta:float,edge:float)->Vector3:
	var h:=.128-.256*edge
	var x:=.315+t*(1.453-.315)
	var k:=theta+.41*t*t+.445*(edge-.45)
	return Vector3(cos(k)*x,h*(1.-.28*t)+.026*t,sin(k)*x)

func pump_rotor()->ArrayMesh:
	var n:=12 if _tier==0 else 20
	_cyl(-Y*.54,Y*.227,.38,HULL_BLUE,n,.37)
	_cyl(Y*.221,Y*.35,.365,MARIGOLD,n,.235)
	_cyl(Y*.349,Y*.379,.242,GUNMETAL,n)
	_cyl(Y*.379,Y*.428,.116,ZINC,6)
	var cuts:=3 if _tier==0 else 6
	for i in 8:
		var t:=i*TAU/8.
		for j in cuts:
			var a:=float(j)/cuts
			var b:=float(j+1)/cuts
			var u:=_vane(a,t,.0)
			var v:=_vane(b,t,.0)
			var w:=_vane(b,t,1.)
			var h:=_vane(a,t,1.)
			var col:=Color("a06643").lerp(Color("536367"),a*.76)
			_quad(u,h,w,v,col,.77)
			_quad(v,w,w-Y*.069,v-Y*.069,OXIDE)
			_quad(v-Y*.069,u-Y*.069,u,v,RED,.32)
			if _tier:
				_quad(u+Y*.004,_vane(a,t,.12)+Y*.004,_vane(b,t,.12)+Y*.004,v+Y*.004,PORCELAIN)
		if _tier:
			var bolt:=Vector3(cos(t)*.187,.38,sin(t)*.187)
			_cyl(bolt,bolt+Y*.032,.024,TIN,6)
	return _out()

func _pump()->void:
	# The raised circular coaming sits below the sight line from either
	# side of the gallery. Nothing spans the exposed inspection aperture.
	var p:=PUMP_AT
	var n:=20 if _tier==0 else 36
	var edge:=p+Y*.39
	_sleeve(p-Y*4.81,edge,1.538,SHADOW,n)
	_sleeve(p-Y*4.81,edge,1.754,DEEP_TEAL,n)
	_collar(edge,Y,1.524,1.816,SCRUB,n)
	_sleeve(edge-Y*.1,edge,1.818,STEEL,n)
	_collar(edge+Y*.007,Y,1.525,1.608,Color("af7e48"),n)
	_collar(p-Y*.708,Y,.0,1.539,SHADOW,n)
	_collar(p-Y*.594,Y,.51,1.31,DEEP_TEAL,n)
	_sleeve(p-Y*.71,p-Y*.35,.486,METAL,n)
	for i in 16:
		var u:=X*cos(i*TAU/16.)+Z*sin(i*TAU/16.)
		var foot:=edge+u*1.698
		if i%4==0:
			_box(foot-Y*.11,Vector3(.284,.398,.284),GUNMETAL)
			_box(foot+Y*.108,Vector3(.29,.047,.29),DEEP_TEAL)
		else:_cyl(foot,foot+Y*.052,.061,ASH,6)
		if _tier:_stick(p+u*.396-Y*.598,p+u*1.52-Y*.598,.048,.053,GRIME)
	for s:float in PAIR:
		var start:=p+Z*s*1.562-Y*1.191
		var elbow:=start+Z*s*1.872
		var end:=elbow+Z*s*.812-Y*.817
		_tube([start,elbow,elbow+Z*s*.527-Y*.212,end,end-Y*4.411],X,.593,HULL_BLUE,8 if _tier==0 else 14)
		for reach:float in [.431,1.541]:
			var joint:=start+Z*s*reach
			_cyl(joint-Z*.083,joint+Z*.083,.688,STEEL,12)
			_sleeve(joint-Z*.046,joint+Z*.046,.712,RED,10)
		# Caged inspection lamps mounted underneath the bridge edges.
		var lamp:=p+X*1.846*s+Y*.986
		_box(lamp+X*.076*s,Vector3(.158,.148,1.713),GRAPHITE)
		_box(lamp-X*.032*s,Vector3(.069,.089,1.456),FROST,.37,.94)
		_glow(lamp-X*.126*s,FROST,.817)
		var riser:=p+Z*s*3.04+X*1.09
		_sleeve(riser-Y*6.01,riser+Y*.157,.207,TIN,8)
		_cyl(riser-Y*.121,riser+Y*.094,.294,GUNMETAL,11)
		_cyl(riser,riser+Y*.51,.083,METAL,8)
		_rim(riser+Y*.477,Y,.376,.049,VERMILION,16)
		for j in 3:
			_stick(riser+Y*.472,riser+Y*.472+X.rotated(Y,j*TAU/3.)*.377,.041,.04,RED)
		if _tier:
			_tube([riser-X*.131,riser-X*.58,riser-X*.764+Y*.107,riser-X*.892+Y*.831],Z,.044,STEEL)
			_pressure(riser-X*.892+Y*.927,-Z*s,.201,s*.635)
			for j in 4:
				var hose:=p+s*Z*(2.54+j*.158)-X*1.753
				_catenary(hose+Y*.777,hose+X*3.565+Y*.663,.643+.111*j,.039,INK if j%2 else OAK)
	_brake()

func _brake()->void:
	var p:=LEVER_AT
	walls.append(Rect2(8.11,-12.43,.63,.86))
	_box(p+X*.193-Y*.952,Vector3(.632,.17,.816),INK)
	_box(p+X*.198-Y*.528,Vector3(.56,.817,.72),DEEP_TEAL)
	_box(p+X*.166-Y*.168,Vector3(.588,.132,.775),GUNMETAL)
	_box(p+X*.342+Y*.073,Vector3(.203,.418,.682),STEEL)
	_panel(p-X*.086-Y*.559,Z*.568,Y*.548,DEEP_TEAL.lightened(.084),BRUSHED)
	for s:float in PAIR:
		var q:=p+Z*s*.188
		_box(q-Y*.068,Vector3(.222,.184,.047),TIN)
		_cyl(q-Z*.027,q+Z*.027,.141,MARIGOLD,14)
		_cyl(q+Z*s*.027,q+Z*s*.038,.089,GRAPHITE,12)
		_cyl(q+Z*s*.047,q+Z*s*.072,.042,TIN,6)
		_box(q+X*.089-Y*.101+Z*s*.138,Vector3(.431,.104,.058),LIVER)
		for j in 3:
			var v:=p+Z*s*(.313-.07*j)
			_panel(v-X*.091-Y*.337,Y*.092+Z*.043,Z*.047,MARIGOLD)
		if _tier:
			var hose:=p+Z*.33*s-X*.028
			_tube([hose-Y*.682,hose+Z*.118*s-Y*.697,hose+Z*.184*s-Y*.752,
				hose+Z*.214*s-Y*1.246,hose+Z*.214*s-X*2.797-Y*1.37],Vector3(1.,.0,1.).normalized(),.038,OIL)
	# Twin mechanical manometers turn towards the operator. Clear the
	# entire travel of the red handle on the centreline.
	_box(p+X*.518+Y*.409,Vector3(.149,.792,.786),INK)
	_box(p+X*.431+Y*.499,Vector3(.087,.52,.806),GUNMETAL)
	_box(p+X*.419+Y*.787,Vector3(.283,.058,.891),PORCELAIN)
	for s:float in PAIR:
		var dial:=p+X*.384+Z*s*.192+Y*(.506-.041*s)
		_cyl(dial,dial-X*.083,.159,ASH,14)
		_collar(dial-X*.086,-X,.0,.134,LINEN,14)
		_collar(dial-X*.089,-X,.129,.148,METAL,14)
		var u:=Y.rotated(-X,.748 if s>0. else .231)
		_panel(dial-X*.092+u*.04,u*.127,u.cross(X)*.014,RED)
		_collar(dial-X*.095,-X,.0,.018,INK,6)
		for j in range(-4,5):
			var q:=Y.rotated(-X,.484*j)
			_panel(dial-X*.091+q*.107,q*.018,q.cross(X)*.01,INK)
	for j in 5:_panel(p-X*.093-Y*(.575+j*.044),Z*.33,Y*.018,SHADOW)
	_box(p+X*.315+Y*.75,Vector3(.094,.044,.671),GLOW_WARM,.1,.77)
	_glow(p+X*.19+Y*.696,GLOW_WARM,.421)

# A shallow barrel-vault hood keeps driven rain off the pump controls.
# The standing seams and gutters follow the crown above the camera boom.
func _hood()->void:
	var base:=Vector3(GALLERY_X,.0,-11.8)
	var crest:=base+Y*5.324
	for s:float in PAIR:
		var eave:=base+X*s*1.896+Y*4.648
		_box(eave,Vector3(.198,.183,7.387),STEEL)
		_box(eave+X*s*.099,Vector3(.077,.137,7.41),LIVER)
		for t:float in PAIR:
			var pier:=base+X*s*1.441+Z*t*3.294
			_box(pier+Y*2.1685,Vector3(.134,5.588,.167),DEEP_TEAL)
			_box(pier+Y*.303,Vector3(.173,1.314,.214),ASH)
			_box(pier+Y*1.159,Vector3(.162,.314,.209),MARIGOLD)
			_stick(pier+Y*4.513,pier+Y*5.067-X*s*.592,.091,.123,TIN)
			if _tier:
				_box(pier+Y*2.65-X*s*.069,Vector3(.028,2.487,.094),TIN,.57)
				_sleeve(pier+X*.186*s-Y*.44,pier+X*.186*s+Y*4.754,.046,STEEL,8)
				for h:float in [1.347,3.221]:
					_box(pier+X*.095*s+Y*h,Vector3(.326,.074,.186),GUNMETAL)
	for i in 9:
		var u:=float(i-4)*.25
		var q:=crest+X*u*1.888-Y*u*u*.659
		if i>0:
			var v:=u-.25
			var prev:=crest+X*v*1.888-Y*v*v*.659
			_stick(prev,q,7.266,.092,Color("756961") if i in [1,8] else GUNMETAL,.52)
			for z:float in [-3.599,-3.302,-.169,3.302,3.599]:
				_stick(prev+Z*z,q+Z*z,.083,.205,OXIDE if absf(z)>3.5 else DEEP_TEAL)
		if _tier:_box(q-Y*.058,Vector3(.034,.05,7.229),TIN)
	for s:float in PAIR:
		var lamp:=crest+X*s*.141+Z*s*1.736-Y*.354
		_grid_light(lamp,1.431,GLOW_WARM)
		for w:float in PAIR:
			_stick(lamp+X*w*.55,lamp+X*w*.55+Y*.32,.041,.05,GRIME)
		_catenary(lamp+X*.642,base+X*1.474+Z*s*3.255+Y*4.673,.297,.023)

# Reverse elevation of the customs scale. The sill is kept behind the
# shoulder camera and the leaf, guides and counterweight are all modelled.
func _customs()->void:
	var gate:=Z*4.47
	_box(gate+Z*3.45-Y*.249,Vector3(31.,15.5,6.63),MORTAR)
	_box(gate+Y*1.566+Z*.055,Vector3(3.81,3.132,.202),GUNMETAL)
	_box(gate+Y*1.402,Vector3(3.51,2.806,.117),Color("696c65"),BRUSHED)
	for i in 18:
		_panel(gate+Y*(.159*i+.047)-Z*.065,-X*3.5,Y*.021,ASH)
	_panel(gate+Y*1.068-Z*.071,-X*3.5,Y*.293,DEEP_TEAL)
	_panel(gate+Y*1.211-Z*.079,-X*3.5,Y*.031,SALT)
	_box(gate+Y*2.976,Vector3(4.533,.357,.588),STEEL)
	_box(gate+Y*.073,Vector3(3.478,.147,.27),GRAPHITE)
	_box(gate+Y*5.161,Vector3(6.26,4.26,.379),DEEP_TEAL)
	for j in range(-14,15):
		_panel(gate+X*.213*j+Y*5.244-Z*.194,-X*.068,Y*4.19,GUNMETAL)
	_box(gate+Y*7.578,Vector3(31.43,.47,1.764),OXIDE)
	_box(gate+Y*5.038-Z*2.627,Vector3(4.917,.16,5.433),GUNMETAL)
	_box(gate+Y*5.054-Z*5.341,Vector3(5.146,.303,.18),OXIDE)
	_grid_light(gate+Y*4.856-Z*3.532,2.09,GLOW_WARM)
	for s:float in PAIR:
		var side:=X*s
		var jamb:=gate+side*1.879
		_box(jamb+Y*1.629,Vector3(.24,3.257,.381),GRAPHITE)
		_box(jamb+Y*1.603-Z*.228,Vector3(.123,3.187,.091),TIN)
		_box(jamb+side*.27+Y*2.393,Vector3(.367,4.825,.476),STEEL)
		_box(jamb+side*.27+Y*4.91-Z*2.6,Vector3(.211,.211,5.1),TIN)
		_stick(jamb+side*.27+Y*2.133,jamb+side*.27+Y*4.9-Z*2.412,.157,.131,STEEL)
		_stick(jamb+side*.27+Y*6.933,jamb+side*.27+Y*5.13-Z*4.899,.086,.088,TIN)
		var wall:=gate+side*9.228
		_box(wall-Y*.289-Z*.118,Vector3(12.691,15.116,.626),HULL_BLUE)
		_box(wall+Y*3.902-Z*.638,Vector3(12.483,.318,1.292),TIN)
		_box(wall+Y*1.175-Z*.449,Vector3(12.496,.311,.211),LIVER)
		_box(wall+Y*9.437+Z*1.115,Vector3(11.533,3.452,4.74),GUNMETAL)
		_box(wall+Y*11.345+Z*.81,Vector3(12.003,.281,5.893),SHADOW)
		_windows(wall+Y*9.451-Z*1.273,-Z,10.475,1.812,7,2)
		_windows(wall+Y*2.549-Z*.463,-Z,9.324,1.963,6,4 if s<0. else 6)
		for x:float in [-5.496,.639,5.479]:
			var leg:=wall+side*x-Z*.553
			_box(leg-Y*.248,Vector3(.39,15.017,.32),STEEL)
		var start:=wall-side*5.521+Y*7.211-Z*.737
		_catenary(start,start+side*10.98,1.41,.034)
		if _tier:
			_catenary(start,start+side*10.98,1.193,.022)
			for j in 7:
				var rib:=gate+Y*4.913-Z*(.218+j*.806)
				_box(rib+side*1.209,Vector3(2.412,.121,.063),STEEL)
			for x:float in [-4.67,4.67]:
				var pipe:=wall+side*x-Z*.606
				_sleeve(pipe-Y*6.,pipe+Y*7.343,.122,OXIDE,8)
				for j in 4:_sleeve(pipe+Y*j*1.77,pipe+Y*(j*1.77+.097),.152,TIN,8)
	walls.append(Rect2(-2.44,4.378,4.88,.438))

func _windows(p:Vector3,n:Vector3,width:float,h:float,bays:int,inside:int)->void:
	var u:=Y.cross(n)
	_panel(p,u*width,Y*h,GRAPHITE)
	for i in bays:
		var q:=p+u*((i+.5)/bays-.5)*width+n*.029
		var lit:=i==inside or i==inside-1
		_panel(q,u*(width/bays-.091),Y*(h-.11),Color("947556") if lit else NAVY,GLASS_PANEL,.37 if lit else .0)
		if lit:_panel(q+Y*h*.317+n*.019,u*(width/bays-.231),Y*.071,GLOW_WARM,.22,.71)
	_stick(p-u*width*.51-Y*h*.51,p+u*width*.51-Y*h*.51,.281,.135,TIN)

func _hatch(p:Vector3,side:Vector3,h:float,w:float,n:int,base:Color=MARIGOLD)->void:
	var pitch:=w/n
	var q:=p+side.cross(Y)*.016
	_panel(p,side*w,Y*h,GRAPHITE)
	for j in n:
		var center:=q+side*pitch*(j+.5-n*.5)
		_panel(center,side*pitch*.5,Y*h+side*pitch*.438,base)

func _drydock()->void:
	# Below the bridge the graving floor is almost drained. Rust-coloured
	# witness marks and sloping shores lead the eye down to the keel blocks.
	_box(Vector3(-5.,-8.41,-29.),Vector3(53.,1.046,75.),GUNMETAL)
	_panel(Vector3(66.,-2.791,-26.),X*104.,-Z*174.,OCEAN,WATER)
	_panel(Vector3(8.1,-7.867,-10.),X*12.7,-Z*30.,OCEAN,WATER)
	_box(Vector3(-4.74,-5.237,6.865),Vector3(41.99,7.323,4.977),MORTAR)
	for x:float in [-23.7,14.69]:
		var p:=Vector3(x,-4.987,-10.12)
		var s:=signf(x)
		_box(p+X*s*3.07,Vector3(6.112,8.39,32.264),MORTAR)
		_box(p+Y*4.186,Vector3(1.171,.387,32.16),TIN)
		_box(p+Y*1.234,Vector3(.234,.624,32.028),LIVER)
		for j in 8:
			var q:=p+Z*(3.12-p.z-3.967*j)
			_box(q-X*s*.271,Vector3(.539,8.364,.833),ASH)
			_box(q-X*s*.348+Y*3.894,Vector3(.711,.453,1.152),HULL_BLUE)
			if _tier:
				_box(q+Y*1.052-X*s*.504,Vector3(.146,4.934,.437),SHADOW)
				_stick(q-X*s*.514-Y*2.32,q-X*s*2.884-Y*2.81,.231,.212,OXIDE)
		_sleeve(p-X*s*.764+Y*2.728+Z*15.,p-X*s*.764+Y*2.728-Z*15.,.262,DEEP_TEAL,8)
	for j in 4:
		var post:=Vector3(9.237,-3.587,-5.7-4.487*j)
		_box(post-Y*.46,Vector3(.714,7.68,.783),HULL_BLUE)
		_box(post-Y*3.384,Vector3(1.095,1.684,1.131),MORTAR)
		_box(post+Y*3.174-X*.529,Vector3(2.163,.533,.718),STEEL)
		_box(post+Y*3.457-X*.549,Vector3(2.204,.084,.73),ASH)
		_stick(post+Y*2.942-X*1.373,post+Y*.193,.218,.24,RED)
		if j<3:
			_stick(post+Y*.516,post+Y*2.887-Z*4.487,.15,.211,TIN)
			_stick(post+Y*2.887,post+Y*.516-Z*4.487,.15,.211,STEEL)
	_shore_crane()

# The traversing hoist is above the outer arm of the loop. Two shoes
# run on the dock walls, leaving the entire width clear below the girder.
func _shore_crane()->void:
	var c:=Vector3(-4.43,.0,-17.801)
	var head:=c+Y*15.88
	var red:=Color("b45236")
	for s:float in PAIR:
		var base:=c+X*20.166*s
		var root:=head+X*17.767*s
		_box(base-Y*.487,Vector3(2.214,.898,12.114),GUNMETAL)
		_box(base+Y*.017,Vector3(1.74,.383,11.526),LIVER)
		_box(root-Y*.433,Vector3(2.784,1.584,5.663),ASH)
		for t:float in PAIR:
			var foot:=base+Z*t*4.903
			var shoulder:=root+Z*t*1.635
			_stick(foot,shoulder,1.271,1.388,red)
			_stick(foot+Y*.972-X*s*.39,root-Z*t*1.498-Y*1.014,.279,.282,GUNMETAL)
			_box(foot+Y*.513,Vector3(1.957,1.016,2.682),OXIDE)
			var shoe:=foot+Y*.608-X*s*.989
			_hatch(shoe,Z*s,.409,2.194,7)
			for h:float in [.231,.708]:
				var band:=foot.lerp(shoulder,h)
				_box(band,Vector3(1.732,.326,1.993),GUNMETAL)
				_box(band+Y*.172,Vector3(1.765,.106,2.023),GOLD)
			if _tier:
				for q:float in PAIR:
					var off:=Z*t*.638+X*q*.518
					_stick(foot+off,shoulder+off,.182,.184,LIVER)
					var wheel:=foot+Z*q*.732-X*.83*s-Y*.38
					_cyl(wheel-X*.273,wheel+X*.273,.489,SHADOW,10)
		_box(base-X*.724*s+Y*4.563,Vector3(.813,.79,8.499),OXIDE)
		_hatch(base-X*1.144*s+Y*4.56,Z*s,.528,7.714,14)
	_box(head,Vector3(46.8,2.368,3.975),red)
	_box(head-Y*1.27,Vector3(47.271,.241,4.125),STEEL)
	_box(head+Y*1.197,Vector3(47.09,.217,4.198),GUNMETAL)
	for s:float in PAIR:
		_box(head+Z*s*.994-Y*1.564,Vector3(46.923,.177,.254),TIN)
		_box(head+Z*s*1.933+Y*2.284,Vector3(46.73,.088,.094),MARIGOLD)
		for j in 17:
			var post:=head+Z*1.972*s+X*(j-8)*2.868
			_panel(post,X*s*.117,Y*2.321,LIVER)
			_panel(post+Y*1.783,X*s*.104,Y*1.067,METAL)
	# Operator's glazing and looped trolley feed from the festoon rail.
	var cab:=head+Vector3(16.108,-2.815,1.419)
	_box(cab,Vector3(2.879,2.778,2.386),GUNMETAL)
	_box(cab-Y*1.366,Vector3(3.157,.212,2.764),red)
	_windows(cab+Z*1.212,Z,2.615,2.136,3,1)
	_windows(cab-X*1.46,-X,2.174,2.14,2,-1)
	var trolley:=head+X*7.791-Y*1.949
	_box(trolley,Vector3(4.823,.872,3.021),ASH)
	_box(trolley-Y*.377,Vector3(4.306,.278,2.716),PORCELAIN)
	for i in 5:
		var u:=trolley+X*(2.027+1.092*i)+Z*1.131+Y*.449
		_catenary(u,u+X*1.092,.775+.098*i,.041)
	var block:=trolley-Y*8.212
	_box(block,Vector3(1.459,.719,1.007),OXIDE)
	_box(block-Y*.267,Vector3(1.178,.437,1.112),RED)
	for s:float in PAIR:
		var axle:=block+X*s*.511+Y*.238
		_cyl(axle-Z*.496,axle+Z*.496,.319,GUNMETAL,10)
		for t:float in PAIR:
			var line:=axle+Z*t*.359
			_sleeve(line+X*s*.279,trolley+X*s*1.615+Z*t*.739,.037,SHADOW,5)
			_sleeve(line-X*s*.281,trolley+X*s*.616+Z*t*.718,.036,ASH,5)
		_hatch(block+Z*s*.574-Y*.103,X*s,.512,1.085,4)
		_cyl(block+Y*.52+X*s*.551,block+Y*.665+X*s*.551,.068,GLOW_WARM,6,-1.,.21,.71)
	var neck:=block-Y*.513
	_cyl(neck+Y*.14,neck-Y*.303,.191,STEEL,10)
	var arc:=[neck-Y*.25,neck-Y*.437-X*.07,neck-Y*.659-X*.27,neck-Y*.878-X*.293,
		neck-Y*1.071-X*.142,neck-Y*1.125+X*.11,neck-Y*.988+X*.308,neck-Y*.728+X*.368]
	_tube(arc,Z,.109,MARIGOLD,7)
	_stick(neck-Y*.511,neck-Y*.876+X*.289,.061,.052,ASH)


# Stations along the ship's keel, measured from the stripped bay.
# Each station records local z, half beam and sheer. The bow flares
# outward above the waterline while the keel turns up at both ends.
const FRAMES:=[
	Vector3(-40.,4.111,4.46),Vector3(-37.,5.25,4.28),Vector3(-30.,5.68,4.28),
	Vector3(-19.,5.68,4.28),Vector3(-11.,5.68,4.28),Vector3(-5.,5.68,4.28),
	Vector3(1.6,5.68,4.28),Vector3(6.9,5.68,4.54),Vector3(9.5,5.26,4.83),
	Vector3(12.5,4.19,5.34),Vector3(14.8,2.77,5.86),Vector3(16.38,1.25,6.18),
	Vector3(17.31,.073,6.411)]

func _plating(p:Vector3,row:int,s:float)->Vector3:
	var bow:=maxf(.0,p.x-6.91)
	match row:
		0:return Vector3(s*p.y*.521,-6.413,p.x*.925-bow*.179)
		1:return Vector3(s*p.y*.826,-4.741,p.x*.962-bow*.198)
		2:return Vector3(s*p.y*.967,-2.033,p.x*.988-bow*.119)
		3:return Vector3(s*p.y,-.812,p.x-bow*.081)
		4:return Vector3(s*p.y,.007,p.x)
		5:return Vector3(s*p.y,3.688,p.x)
		6:return Vector3(s*p.y,p.z-.202,p.x)
	return Vector3(s*p.y,p.z,p.x)

func _freighter()->void:
	var idx:=_p.size()
	var primer:=Color("a14a36")
	var paint:=[LIVER,primer,OXIDE,Color("76443c"),HULL_BLUE,HULL_BLUE,Color("a5a394")]
	for i in range(1,FRAMES.size()):
		var a:Vector3=FRAMES[i-1]
		var b:Vector3=FRAMES[i]
		_quad(_plating(a,7,-1.),_plating(b,7,-1.),_plating(b,7,1.),_plating(a,7,1.),GUNMETAL)
		for s:float in PAIR:
			for j in 7:
				if j==4 and i==6 and s>0.:continue
				var tone:Color=paint[j]
				if (i+j*3)%4==3:tone=tone.darkened(.065)
				var v:=_plating(a,j,s)
				var w:=_plating(b,j,s)
				var r:=_plating(a,j+1,s)
				var t:=_plating(b,j+1,s)
				if s>0.:_quad(v,r,t,w,tone,.25)
				else:_quad(v,w,t,r,tone,.25)
				if _tier and s>0. and j in [3,4,5]:
					_stick(v,r,.017,.021,ASH)
			if s<0. and i<9:continue
			var rail:=_plating(a,7,s)
			var end:=_plating(b,7,s)
			_stick(rail,end,.159,.169,GUNMETAL)
			_stick(rail+Y*.953,end+Y*.953,.056,.054,METAL)
			if _tier:_stick(rail+Y*.46,end+Y*.46,.034,.033,TIN)
			var cuts:=ceili((end-rail).length()/2.28)
			for j in cuts:
				var q:=rail.lerp(end,float(j)/cuts)
				_stick(q,q+Y*.965,.064,.062,TIN)
			if s<0.:continue
			_stick(_plating(a,3,s),_plating(b,3,s),.243,.218,SHADOW)
			_stick(_plating(a,5,s),_plating(b,5,s),.215,.171,INK)
			if _tier:_stick(_plating(a,5,s)+Y*.088,_plating(b,5,s)+Y*.088,.203,.047,STEEL)
	for j in 7:
		for station:Vector3 in [FRAMES.front(),FRAMES.back()]:
			_quad(_plating(station,j,1.),_plating(station,j+1,1.),
				_plating(station,j+1,-1.),_plating(station,j,-1.),paint[j])
	# The red antifouling paint sits a full two storeys above the dry blocks.
	for j in 8:
		var p:=Vector3(.0,-7.187,10.162-6.343*j)
		_box(p,Vector3(5.032,1.426,1.313),MORTAR)
		_box(p+Y*.697,Vector3(5.137,.21,1.351),PLY)
		var foot:=p+X*7.37
		_box(foot,Vector3(2.226,1.271,1.923),HULL_BLUE)
		_stick(foot,foot-X*2.041+Y*3.743,.498,.41,RED)
		_stick(foot+X*.486,foot-X*2.086+Y*3.631,.17,.161,TIN)
		_box(foot-X*2.12+Y*3.628,Vector3(.756,.584,1.666),PLY)
	# Plimsoll line, open scuppers and a faded diagonal paint band.
	var mark:=Vector3(5.697,1.097,3.044)
	_collar(mark,X,.284,.323,PORCELAIN,16)
	_panel(mark+X*.009,-Z*1.164,Y*.055,PORCELAIN)
	for j in 9:
		_panel(mark-Z*.664-Y*(.107*j)+X*.014,-Z*(.311 if j%3==0 else .166),Y*.046,SALT)
	for j in 10:
		var p:=Vector3(5.687,2.412,-6.58-2.703*j)
		_collar(p,X,.0,.316,SHADOW,12)
		_collar(p+X*.009,X,.234,.308,STEEL,12)
		_panel(p+Y*1.475,-Z*.714,Y*.14,SHADOW)
		if _tier:
			_cyl(p,p+X*.031,.213,NAVY,12,-1.,GLASS_PANEL)
			_stick(p+Y*.347+Z*.322,p+Y*.347-Z*.322,.153,.071,TIN)
	var stripe:=Vector3(5.689,1.854,4.607)
	_panel(stripe,-Z*.984,Y*3.661+Z*1.747,VERMILION)
	_panel(stripe+Z*.675,-Z*.127,Y*3.661+Z*1.747,PORCELAIN)
	for j in 3:
		var q:=Vector3(5.68,3.52,1.978+1.79*j)
		_box(q,Vector3(.14,.184,.632),ASH)
		_panel(q+X*.072,-Z*.486,Y*.104,SHADOW)
	_hawse()
	_repair_yard()
	_bridge_house()
	# Keep the diagonal stern outboard of the dry dock's western walkway.
	_to_world(idx,Vector3(-16.73 if joined else -12.73,.0,-18.),Z.rotated(Y,.32))

func _hawse()->void:
	# The flukes sit on a shell-following plate. Profiled faces keep the
	# stockless anchor legible from the end of the catwalk.
	var start:=_p.size()
	_panel(Y*1.918+Z*.014,X*1.726,Y*3.257,Color("293d48"))
	_collar(Y*2.876+Z*.071,Z,.0,.566,SHADOW)
	_collar(Y*2.876+Z*.111,Z,.637,.681,SALT)
	_rim(Y*2.876+Z*.103,Z,.579,.088,TIN,18)
	var eye:=Y*2.417+Z*.417
	_rim(eye,Z,.265,.081,GRAPHITE,14)
	_rim(eye+Y*.243,X,.266,.073,GUNMETAL,14)
	_cyl(eye+Y*.299,eye+Y*.469-Z*.447,.087,ASH,8)
	var foot:=Y*.513+Z*.428
	_stick(eye-Y*.212,foot,.211,.268,GUNMETAL,.48)
	_stick(eye-Y*.212+Z*.131,foot+Z*.131,.143,.041,TIN,.57)
	_cyl(foot-X*.441,foot+X*.441,.226,GRAPHITE,10)
	for s:float in PAIR:
		var elbow:=foot+X*.673*s+Y*.181
		_stick(foot,elbow,.252,.268,GUNMETAL,.57)
		var tip:=foot+X*.911*s+Y*.998
		_stick(elbow,tip-X*.077*s-Y*.228,.204,.216,GUNMETAL)
		var a:=elbow-X*.178*s+Y*.304
		var b:=elbow+X*.426*s+Y*.232
		_tri(a,tip,b,HULL_BLUE)
		_tri(a,tip,elbow+Z*.199,STEEL)
		_tri(elbow+Z*.199,tip,b,GUNMETAL)
		_tri(a,b,elbow+Z*.199,ASH)
		_cyl(foot+X*.394*s,foot+X*.496*s,.122,TIN,8)
		_stick(X*.882*s+Y*.132,X*.882*s+Y*3.61,.043,.069,STEEL)
	for j in 12:
		var q:=X*1.17-Y*(.132*j+.162)+Z*.027
		_panel(q,X*(.323 if j%3==0 else .151),Y*.054,SALT)
	_to_world(start,Vector3(4.732,.0,11.),Vector3(1.,.0,.356667).normalized())


func _repair_yard()->void:
	# A plate has been cut away. Look through the staging to see each
	# frame and the pipe run inside the empty compartment.
	var p:=Vector3(5.68,.0,-1.7)
	_box(p-X*2.15+Y*1.831,Vector3(.165,4.535,7.832),SHADOW)
	_box(p-X*1.062-Y*.079,Vector3(2.159,.162,7.352),ASH)
	_box(p-X*1.066+Y*3.774,Vector3(2.19,.189,7.372),ASH)
	for s:float in PAIR:
		_box(p-X*.938+Y*1.876+Z*s*3.438,Vector3(2.48,3.886,.312),GUNMETAL)
		_box(p+Y*1.841+Z*s*3.393,Vector3(.162,3.896,.162),OXIDE)
		var pipe:=p+Y*(2.164+.209*s)-X*1.658
		_sleeve(pipe-Z*3.514,pipe+Z*3.514,.147,RED if s<.0 else TIN,8)
		for y:float in [.51,1.183,2.73,3.037]:
			var joint:=p+Y*y+Z*s*3.403+X*.083
			_panel(joint,-Z*.146,Y*.061,MARIGOLD)
	for j in 6:
		var rib:=p+Z*(j-2.5)*1.127
		_box(rib-X*.727+Y*1.837,Vector3(.193,3.714,.133),GUNMETAL)
		_stick(rib-X*.718+Y*2.894,rib-X*1.583+Y*3.678,.143,.145,TIN)
		_stick(rib-X*.718+Y*.622,rib-X*1.583,.153,.147,ASH)
		if _tier:
			_box(rib-X*.643+Y*1.841,Vector3(.04,3.733,.228),SCRUB)
			for h:float in [.643,1.161,2.821]:
				_collar(rib-X*.622+Y*h,X,.0,.061,INK,8)
	# Suspended repair platform, two winch heads and temporary work lamps.
	var deck:=p+X*.784-Y*.083
	_box(deck,Vector3(1.431,.168,7.468),LIVER)
	_box(deck+X*.666,Vector3(.17,.376,7.564),GUNMETAL)
	_hatch(deck+X*.756,-Z,.167,7.41,16)
	var lip:=deck+X*.644
	for h:float in [.491,.987]:
		_stick(lip+Y*h-Z*3.623,lip+Y*h+Z*3.623,.049,.049,MARIGOLD)
	for j in 5:
		var post:=lip+Z*(j-2)*1.799
		_stick(post,post+Y*1.036,.074,.071,STEEL)
	for s:float in PAIR:
		var davit:=p+Z*s*3.816+Y*4.397
		var foot:=deck+Z*s*3.504
		_stick(davit-X*.983,davit+X*1.563,.21,.241,RED)
		_stick(davit-X*.678-Y*.883,davit+X*.936,.101,.151,TIN)
		_box(foot+Y*.303,Vector3(.857,.584,.327),STEEL)
		_cyl(foot+Y*.712+Z*.171,foot+Y*.712-Z*.171,.313,OXIDE,10)
		_sleeve(foot+X*.516,davit+X*1.3,.033,GRAPHITE,6)
		_sleeve(foot-X*.471,davit+X*.357,.033,GRAPHITE,6)
		var fixture:=p+Z*1.86*s+Y*3.516
		_box(fixture,Vector3(.196,.17,1.219),GRAPHITE)
		_panel(fixture+X*.102,-Z*1.032,Y*.094,GLOW_WARM,.147,.845)
		_catenary(foot-X*.459+Y*.508,lip-Z*s*1.143+Y*.917,1.477,.043)
		if _tier:
			_catenary(davit-X*.517+Y*.152,foot+Y*.27,1.171,.054,ASH)
			for j in 5:
				var t:=davit+X*(.167+j*.273)
				_panel(t+Z*.111,Z.cross(Y)*.127+Y*.07,Y*.109,PORCELAIN)
			for j in 8:
				var q:=p+X*.183+Z*s*4.355+Y*(.278+j*.382)
				_stick(q-Z*.274,q+Z*.274,.041,.049,SCRUB)
			for t:float in PAIR:
				_stick(p+X*.179+Z*(4.356*s+.274*t),p+X*.179+Z*(4.356*s+.274*t)+Y*4.422,.064,.041,TIN)
	# Jarred jack stands take up the weight under the bilges.
	for z:float in [-8.9,-2.66,3.354]:
		var foot:=Vector3(7.66,-7.906,z)
		_box(foot+Y*.396,Vector3(1.668,.807,1.441),ASH)
		_stick(foot+Y*.687,foot-X*2.043+Y*5.662,.372,.392,OXIDE)
		_stick(foot+Y*1.093-X*.825,foot-X*1.456+Y*4.28,.178,.193,STEEL)
		_box(foot+Y*5.661-X*2.083,Vector3(.632,1.118,1.114),PLY)

func _bridge_house()->void:
	# The pilothouse has a forward-raked windscreen and wraps around
	# both bridge wings. It is visible past the bow from the first landing.
	var q:=Vector3(-.446,4.211,-13.892)
	_box(q+Y*1.736,Vector3(8.337,3.527,11.593),PORCELAIN)
	_box(q+Y*3.393,Vector3(10.927,.281,12.596),GUNMETAL)
	_box(q+Y*4.046,Vector3(9.935,1.119,9.93),SALT)
	_box(q+Y*5.098,Vector3(9.681,1.828,9.353),HULL_BLUE)
	_box(q+Y*6.121,Vector3(11.05,.342,10.923),PORCELAIN)
	_box(q+Y*6.377,Vector3(11.24,.244,11.022),OXIDE)
	_windows(q+X*4.171+Y*2.137,X,9.847,1.024,8,2)
	_windows(q+Z*5.811+Y*2.137,Z,7.512,1.232,5,4)
	for normal:Vector3 in [Z,X]:
		var u:=Y.cross(normal)
		var seam:=q+normal*4.987+Y*5.21
		for j in 7:
			var pane:=seam+u*(j-3)*1.395
			_panel(pane,u*1.371,Y*1.486+normal*.316,NAVY,GLASS_PANEL)
			_stick(pane-u*.701-Y*.75-normal*.162,pane-u*.701+Y*.751+normal*.162,.091,.11,LINEN)
			if _tier:
				_stick(pane-u*.535-Y*.693-normal*.09,pane+u*.078+Y*.136+normal*.064,.036,.039,SHADOW)
				_panel(pane+Y*.536+normal*.124,u*1.016,Y*.054,GLOW_WARM,.16,.486)
		_stick(seam+u*4.981-Y*.752-normal*.174,seam-u*4.981-Y*.752-normal*.174,.32,.146,TIN)
	var mast:=q+Y*6.453+Z*2.046
	_box(mast+Y*.796,Vector3(3.532,1.593,2.767),GUNMETAL)
	_sleeve(mast+Y*1.503,mast+Y*7.986,.221,PORCELAIN,8,.108)
	for s:float in PAIR:
		_stick(mast+X*s*1.134,mast+Y*4.989,.124,.119,TIN)
		_stick(mast+Y*2.917,mast+X*2.224*s+Y*4.289,.078,.071,TIN)
		_catenary(mast+Y*6.812,mast+X*s*4.773-Z*5.638,.418,.035)
	for y:float in [4.261,6.308]:_box(mast+Y*y,Vector3(5.163,.178,.321),GLOSS)
	_cyl(mast+Y*7.803,mast+Y*8.154,.153,RED,7)
	_box(mast+Y*7.613,Vector3(.313,.246,3.631),LINEN)
	# Orange enclosed lifeboat in a two-arm cradle.
	var boat:=q+Vector3(5.163,1.194,-1.431)
	_cyl(boat-Z*2.497,boat+Z*2.497,.729,VERMILION,10)
	_box(boat+Y*.531,Vector3(1.04,1.194,2.456),RED)
	_panel(boat+X*.526+Y*.843,-Z*1.984,Y*.442,NAVY,GLASS_PANEL)
	for s:float in PAIR:
		_cyl(boat+Z*2.483*s,boat+Z*3.442*s+Y*.147,.728,VERMILION,9,.196)
		_sleeve(boat+Z*1.638*s,boat+Z*1.833*s,.757,LINEN,10)
		var hook:=boat+Z*2.349*s
		_stick(hook-X*.627-Y*1.137,hook+X*.911-Y*.417,.193,.142,STEEL)
		_stick(hook-X*.635-Y*1.137,hook-X*.841+Y*1.517,.186,.141,STEEL)
		_stick(hook-X*.844+Y*1.513,hook+X*.117+Y*1.842,.154,.157,TIN)
		_sleeve(hook+Y*.58,hook+X*.116+Y*1.912,.031,ASH,5)
	var funnel:=q-Z*8.999
	_box(funnel+Y*2.513,Vector3(5.096,5.478,3.982),RED)
	_box(funnel+Y*4.131,Vector3(5.138,.678,4.037),PORCELAIN)
	_box(funnel+Y*5.177,Vector3(5.141,.975,4.043),SHADOW)
	for j in 2:
		var stack:=funnel+X*(j*2.-1.)+Y*5.42
		_cyl(stack,stack-Z*.547+Y*1.774,.797,GUNMETAL,8)
	for j in 4:
		var p:=Vector3(.0,5.553,-25.68-j*2.822)
		var tint:Color=[OXIDE,HULL_BLUE,DEEP_TEAL,OAK][j]
		_box(p,Vector3(8.618,2.521,2.723),tint)
		_panel(p+X*4.324,-Z*2.371,Y*2.278,tint.darkened(.12))
		if _tier:
			_box(p+Y*1.196,Vector3(8.694,.135,2.763),GUNMETAL)
			for i in 7:
				var q1:=p+X*4.363+Z*(i-3)*.326
				_box(q1,Vector3(.071,2.068,.064),GUNMETAL)


# Project the first apron from the same origin used for the transfer.
# The approach never ends in a solid facade. The open gantry frames
# the cutter, lying between the two cable drums on the next quay.
func _apron()->void:
	var station:=_stop-Z*5.17
	var lip:=_stop
	_box(lip-Y*3.929+X*3.312-Z*.395,Vector3(21.629,7.782,.742),GUNMETAL)
	_slab(-7.5,14.33,-38.12,_stop.z,.0,Color("584f4d"))
	_slab(-11.63,14.33,-63.,-38.12,.0,Color("514b4a"))
	_panel(Vector3(3.48,-2.818,-70.06),X*23.1,-Z*83.76,OCEAN,WATER)
	for s:float in PAIR:
		var edge:=lip+X*s*1.824
		var span:=5.257 if s<.0 else 12.113
		var end:=edge+X*span*s
		_stick(edge+Y*.211,end+Y*.211,.306,.422,ASH)
		_stick(edge+Y*.352,end+Y*.352,.318,.062,MARIGOLD)
		for j in ceili(span*.43):
			var q:=edge+X*s*(.65+2.346*j)
			_box(q+Y*.436,Vector3(.224,.875,.243),GUNMETAL)
			_box(q+Y*.848,Vector3(.238,.071,.252),TIN)
			_panel(q+Y*.728+Z*.126,X*.176,Y*.083,GLOW_WARM,.214,.712)
		# Rail grooves and corner lamps continue through the transfer.
		var track:=lip+X*.921*s-Z*14.5
		_panel(track+Y*.013,X*.192,-Z*28.9,INK)
		_panel(track+Y*.016+X*.084*s,X*.051,-Z*28.9,SALT)
		for i in 13:
			var joint:=track+Y*.019+Z*(i-6)*2.222
			_panel(joint,X*.17,-Z*.059,GUNMETAL)
		var pole:=station+X*s*9.7-Z*(9.01 if s>0. else 11.58)
		_sleeve(pole,pole+Y*6.674,.117,TIN,6,.078)
		_box(pole+Y*6.612,Vector3(3.733,.118,.187),GUNMETAL)
		for t:float in PAIR:
			var light:=pole+Y*6.459+X*t*1.679
			_box(light,Vector3(1.134,.196,.618),STEEL)
			_panel(light-Y*.101,X*.917,Z*.406,GLOW_WARM,.17,.851)
	_chevron(lip-Z*1.984+Y*.014,-Z,SALT,.97)
	# The near cases are visible at the first shoulder-height sightline.
	for x:float in [2.561,4.239]:
		var q:=station+Vector3(x,.0,.15)
		_panel(q+Y*.012+X*.082+Z*.063,X*1.97,-Z*1.551,Color("352f2e"))
		if _tier:
			_case(q,1.651,1.142,1.312,Color("695842"))
		else:
			_box(q+Y*.55,Vector3(1.663,1.1,1.319),Color("685843"))
			_box(q+Y*1.117,Vector3(1.689,.092,1.341),ASH)
			for s:float in PAIR:_box(q+X*s*.624+Y*.555,Vector3(.071,1.116,1.371),INK)
		_panel(q+Y*.637+Z*.697,X*.845,Y*.414,Color("302722"))
		_panel(q+Y*.641+Z*.706,X*.278,Y*.048,SCRUB)
		_box(q+Y*.091,Vector3(1.679,.185,1.391),SHADOW)
		_box(q+Y*.958,Vector3(1.676,.086,1.372),INK)
		if _tier:
			for s:float in PAIR:
				_box(q+X*s*.749+Y*.587,Vector3(.093,.932,1.364),GRAPHITE)
				_box(q+X*s*.719+Y*.184+Z*.69,Vector3(.186,.19,.052),SHADOW)
				_panel(q+X*s*.784+Y*1.19,X*.092,-Z*.846,ASH)
				_panel(q+X*s*.814+Y*.019+Z*.843,X*.341,-Z*.046,SALT)
				_panel(q+X*s*.956+Y*.019+Z*.705,X*.049,-Z*.296,SALT)
		if _tier:
			for s:float in PAIR:
				var latch:=q+X*.657*s+Y*.947+Z*.683
				_box(latch,Vector3(.178,.233,.089),GRAPHITE)
				_box(latch+Z*.058,Vector3(.113,.124,.045),METAL)
	for row:Vector3 in [Vector3(-6.8,.0,-3.),Vector3(7.6,.0,-20.5)]:
		var q:=station+row
		_panel(q+Y*.014+Z*.044,X*2.792,-Z*5.974,Color("302928"))
		_box(q+Y*1.358,Vector3(2.5,2.711,5.7),OXIDE)
		for s:float in PAIR:
			_box(q+Y*1.371+X*s*1.179,Vector3(.181,2.746,5.812),LIVER)
			_box(q+Y*(1.362+s*1.292),Vector3(2.561,.154,5.826),LIVER)
			var face:=q+Z*2.917+Y*1.359+X*s*.563
			_panel(face,X*1.013,Y*2.142,Color("542621"))
			_panel(face+Z*.019,X*.071,Y*2.393,METAL)
			for j in 4:_panel(face+Z*.012+Y*(j-1.5)*.566,X*.912,Y*.107,LIVER)
			if _tier:
				for j in 2:
					_box(face+Z*.011+X*(j-.5)*.691,Vector3(.054,2.224,.081),TIN)
				for h:float in [.831,-.961]:
					_box(face+Z*.048+Y*h,Vector3(.979,.076,.043),ASH)
		if _tier:
			var inward:=X*(-1. if row.x>0. else 1.)
			for h:float in [.334,1.062,1.708,2.374]:
				var q1:=q+inward*1.313+Z*2.513+Y*h
				_box(q1,Vector3(.048,.126,.267),ASH)
				_panel(q1+inward*.033,Y.cross(inward)*.131,Y*.061,METAL)
		for j in 16:
			var x:=1.279 if row.x<0. else -1.279
			var rib:=q+X*x+Y*1.355+Z*(j-7.5)*.333
			if _tier:_box(rib,Vector3(.094,2.426,.087),LIVER)
			else:_panel(rib,-Z*signf(x)*.127,Y*2.417,Color("422423"))
	var barrier:=station+Vector3(-2.85,.0,-6.1)
	_panel(barrier+Y*.012,X*3.281,-Z*1.102,Color("332c29"))
	_box(barrier+Y*.16,Vector3(2.951,.314,.866),ASH)
	_box(barrier+Y*.631,Vector3(2.856,.76,.546),MORTAR)
	_hatch(barrier+Y*.678+Z*.281,X,.274,2.704,8,SALT)
	_boatyard_winch(station+Vector3(6.,.0,-8.))
	_boatyard_winch(station+Vector3(-5.8,.0,-13.))
	_skiff_blocks(station+Vector3(2.39,.0,-12.39))
	_last_gantry(station-Z*19.37)
	_bay_parts(station)
	_crane_shop(station-Z*29.071)

func _boatyard_winch(p:Vector3)->void:
	_panel(p+Y*.011,X*3.821,-Z*3.041,Color("352f2e"))
	_box(p+Y*.198,Vector3(3.456,.396,2.72),HULL_BLUE)
	_box(p+Y*.532,Vector3(3.377,.331,2.607),LIVER)
	_hatch(p+Y*.517+Z*1.317,X,.206,3.214,13)
	var mid:=p+Y*1.496
	_cyl(mid-X*1.377,mid+X*1.377,.623,GUNMETAL,12)
	var turns:=17 if _tier else 10
	for j in turns:
		var coil:=mid+X*2.467*((j+.5)/turns-.5)
		_sleeve(coil-X*.051,coil+X*.051,.656,INK,9)
	for s:float in PAIR:
		var axle:=mid+X*s*1.284
		_cyl(axle-X*.071,axle+X*.071,.867,OXIDE,16)
		_cyl(axle,axle+X*s*.468,.341,TIN,10)
		_box(axle+X*.221*s-Y*.471,Vector3(.257,1.064,1.005),ASH)
		if _tier:
			_rim(axle+X*s*.076,X,.789,.038,METAL,16)
			_cyl(axle+X*s*.412,axle+X*s*.473,.206,STEEL,7)
			for z:float in PAIR:
				var root:=axle+X*s*.178
				_stick(root,root+Z*z*.947-Y*1.017,.243,.237,RED)

func _skiff_blocks(p:Vector3)->void:
	# Shallow red chine and dark gunwale of the rescue cutter.
	for s:float in PAIR:_box(p+X*s*2.447+Y*.22,Vector3(.677,.444,2.342),GUNMETAL)
	_panel(p+Y*.018,X*7.346,-Z*2.436,Color("302a27"))
	var stations:=[Vector3(-4.21,1.022,1.879),Vector3(-1.8,1.282,1.695),
		Vector3(1.681,1.316,1.807),Vector3(3.417,.854,2.047),Vector3(4.166,.131,2.262)]
	for j in range(1,stations.size()):
		var a:Vector3=stations[j-1]
		var b:Vector3=stations[j]
		var edge:=p+Vector3(a.x,a.z,a.y)
		var end:=p+Vector3(b.x,b.z,b.y)
		var keel:=p+Vector3(a.x*.833,.389,a.y*.427)
		var tip:=p+Vector3(b.x*.833,.389,b.y*.427)
		_quad(keel,tip,tip.lerp(end,.471),keel.lerp(edge,.471),LIVER)
		_quad(keel.lerp(edge,.471),tip.lerp(end,.471),end,edge,PORCELAIN)
		_stick(edge-Y*.041,end-Y*.041,.223,.267,RED)
		_stick(edge+Y*.114,end+Y*.114,.241,.149,GRAPHITE)
		_quad(edge,end,end-Z*2.*b.y,edge-Z*2.*a.y,GUNMETAL)
	_box(p+Y*1.933,Vector3(4.974,.409,1.916),ASH)
	_box(p+Y*2.098,Vector3(4.886,.156,1.838),GUNMETAL)
	_collar(p+Y*1.896+Z*1.431,Z,.197,.341,VERMILION,14)

func _last_gantry(origin:Vector3)->void:
	var top:=origin+Y*14.856
	var red:=Color("9e4b41")
	_box(top,Vector3(31.3,2.265,3.662),red)
	_box(top-Y*1.223,Vector3(33.021,.334,3.83),GUNMETAL)
	_box(top+Y*1.183,Vector3(31.4,.184,3.855),OXIDE)
	_box(top+Y*2.235+Z*1.898,Vector3(31.129,.081,.086),BRASS)
	_hatch(top-X*7.763+Z*1.841,X,.617,4.43,10)
	for j in 12:
		var post:=top+Y*1.699+Z*1.901+X*(j-5.5)*2.8
		_box(post,Vector3(.074,1.178,.074),GUNMETAL)
	for s:float in PAIR:
		var q:=origin+X*s*12.56
		_box(q+X*1.38*s-Y*1.541,Vector3(2.123,3.086,11.314),GUNMETAL)
		_box(q+Y*13.24,Vector3(2.315,1.773,5.89),ASH)
		_box(q+X*s*1.567+Y*.343,Vector3(2.17,.748,11.211),GUNMETAL)
		_box(q+X*s*1.256+Y*2.822,Vector3(.641,.439,7.935),red)
		for t:float in PAIR:
			var foot:=q+X*s*1.958+Z*t*4.782-Y*.948
			var shoulder:=q-X*s*.438+Z*t*1.829+Y*13.743
			_stick(foot,shoulder,1.271,1.098,red)
			_stick(foot+Y*3.264-X*s*.814-Z*t*1.261,shoulder-Z*t*3.664,.221,.223,STEEL)
			for n in [2,5,9,12]:
				var v:=foot.lerp(shoulder,n/13.)
				_box(v,Vector3(1.746,.214,1.874),ASH)
				if _tier:_box(v+Y*.13,Vector3(1.781,.1,1.926),GOLD)
		_box(q+Y*11.921+Z*2.966,Vector3(2.346,.532,1.185),ASH)
		_panel(q+Y*11.863+Z*3.574,X*2.109,Y*.249,GLOW_WARM,.18,.888)
	var cab:=top-X*6.125-Y*2.394
	_box(cab,Vector3(3.366,2.394,2.719),GUNMETAL)
	_windows(cab+Z*1.37,Z,2.92,1.626,3,1)
	_box(cab-Y*1.217,Vector3(3.765,.273,3.162),SHADOW)
	var trolley:=origin+Vector3(2.017,13.11,1.11)
	var spreader:=trolley-Y*4.11
	_box(trolley,Vector3(5.316,.611,2.431),GRAPHITE)
	_box(spreader,Vector3(5.173,.576,1.281),TIN)
	_hatch(spreader+Z*.65,X,.446,4.933,16,SALT)
	for s:float in PAIR:
		var pulley:=spreader+X*s*1.628+Y*.442
		_cyl(pulley-Z*.422,pulley+Z*.434,.341,GUNMETAL,10)
		_collar(pulley+Z*.439,Z,.126,.228,MARIGOLD,10)
		for t:float in PAIR:
			_stick(pulley+X*t*.327,trolley+X*s*1.874+X*t*.35,.048,.054,INK)
		_box(spreader+X*s*2.342-Y*.438,Vector3(.32,.524,.36),GRAPHITE)
		_cyl(spreader+X*s*2.342-Y*.571,spreader+X*s*2.342-Y*.963,.108,SCRUB,6)

func _crane_shop(p:Vector3)->void:
	_box(p-Y*.286-Z*2.629,Vector3(25.29,14.461,4.442),MORTAR)
	_box(p+Y*5.68-Z*.973,Vector3(25.199,.974,3.13),OXIDE)
	_box(p+Y*6.724-Z*1.218,Vector3(25.471,.877,3.821),GUNMETAL)
	_box(p+Y*7.199-Z*1.22,Vector3(26.074,.239,4.981),TIN)
	_box(p+Y*2.412,Vector3(6.172,4.823,.847),GUNMETAL)
	for i in 13:_panel(p+Y*(.172+.345*i)+Z*.436,X*5.538,Y*.054,ASH)
	for s:float in PAIR:
		var office:=p+X*8.347*s
		_box(office+Y*2.751-Z*.148,Vector3(6.986,4.598,.445),GUNMETAL)
		_windows(office+Y*3.058+Z*.088,Z,6.728,2.463,5,2 if s<0. else -1)
		_box(office+Y*4.745+Z*.406,Vector3(6.911,.237,1.62),ASH)
		_panel(office+Y*4.702+Z*1.224,X*4.483,Y*.082,GLOW_WARM,.242,.788)
		_box(p+X*s*1.417+Y*4.123+Z*.512,Vector3(1.665,.089,.163),GLOW_WARM,.41,.77)
		_box(office+Y*6.737+X*2.176*s+Z*.899,Vector3(2.122,.561,.704),ASH)
		_panel(office+Y*6.721+X*2.176*s+Z*1.271,X*1.784,Y*.281,GLOW_WARM,.214,.831)

# A cable-stayed viaduct cuts across the outer harbour. The deck runs
# behind the stack pair so all three depth planes separate as one walks.
func _skyline()->void:
	var bridge:=Vector3(41.4,5.71,-22.)
	_box(bridge,Vector3(8.821,1.196,163.089),LILAC)
	_box(bridge+Y*.616,Vector3(8.945,.171,162.7),MORTAR)
	_box(bridge-X*4.423,Vector3(.178,.174,162.7),OXIDE)
	for z:float in [-36.41,18.24]:
		var p:=bridge+Z*z
		var crown:=p+Y*23.418
		_box(p-Y*4.897,Vector3(12.183,9.293,4.712),STEEL)
		_box(p-Y*1.436,Vector3(13.437,2.12,5.134),GUNMETAL)
		for s:float in PAIR:
			_stick(p+X*s*5.583-Y*.797,crown+X*s*.492,1.458,1.845,LILAC)
			for j in 8:
				var high:=crown-X*.643-Y*(j*.776+.957)
				var low:=p+Z*s*(11.644+(7-j)*3.014)-X*4.22
				_stick(high,low,.097,.104,ASH)
				if _tier:_stick(high+X*.984,low+X*8.613,.063,.067,ASH)
		_box(crown,Vector3(2.22,1.687,2.081),GUNMETAL)
		_box(crown+Y*.92,Vector3(.899,.211,.883),RED)
	for j in range(-3,4):
		var foot:=bridge+Z*(22.107*j-4.631)
		_box(foot-Y*4.997,Vector3(4.612,9.283,2.957),GUNMETAL)
		_box(foot-Y*1.287,Vector3(7.637,1.791,3.692),ASH)
	if _tier:
		for j in range(-13,14):
			var q:=bridge-X*4.143+Z*(j*5.915)
			_stick(q,q+Y*2.873,.108,.11,GUNMETAL)
			_box(q+Y*2.86,Vector3(.657,.273,.136),LINEN)
	# The paired red-white stacks are visible through the customs yard
	# opening. Only the service bands change radius up the taper.
	var plant:=Vector3(30.282,.0,-55.9)
	_box(plant-Y*1.652,Vector3(17.97,3.874,25.385),ASH)
	_box(plant+Y*3.618,Vector3(14.039,7.497,18.3),MORTAR)
	_box(plant+Y*7.352,Vector3(14.427,.481,18.673),GUNMETAL)
	_windows(plant+Z*9.177+Y*4.825,Z,13.118,2.023,8,4)
	_windows(plant-X*7.046+Y*4.825,-X,16.937,2.031,11,6)
	for i in 2:
		var p:=plant+X*(i-.5)*7.337+Z*(i*5.291-1.815)
		var height:=23.89-1.183*i
		var n:=10 if _tier==0 else 18
		for j in 5:
			var a:=p+Y*(height*j/5.)
			var b:=p+Y*(height*(j+1)/5.)
			var r:=1.813-.162*j
			_sleeve(a,b,r,OXIDE if j%2==0 else PORCELAIN,n,r-.162)
			_sleeve(b-Y*.156,b+Y*.013,r-.051,GUNMETAL,n)
			if _tier and j in [2,4]:
				_collar(b,Y,r-.09,r+.362,TIN,n)
				_rim(b+Y*.804,Y,r+.353,.043,MARIGOLD,n)
				for k in 10:
					var post:=b+X.rotated(Y,k*TAU/10.)*(r+.371)
					_stick(post,post+Y*.817,.062,.071,ASH)
		_cyl(p+Y*height,p+Y*(height+.377),1.189,GRAPHITE,n)
		var ladder:=p-X*1.576
		_stick(ladder+Y*7.23,ladder+Y*(height+.727),.182,.178,STEEL)
		_box(ladder+Y*(height+.68),Vector3(.281,.285,.286),RED,.22,.55)
		var tank:=plant+Vector3(3.923-5.733*i,.0,10.682)
		_cyl(tank,tank+Y*4.368,1.758,HULL_BLUE,n)
		_cyl(tank+Y*4.345,tank+Y*4.991,1.768,GUNMETAL,n,.82)
		if _tier:
			for h:float in [.517,3.785]:_sleeve(tank+Y*h,tank+Y*(h+.187),1.787,OXIDE,n)
	# Near bank, refinery and picket lights across the water.
	_box(Vector3(63.4,-1.688,-13.21),Vector3(24.466,4.091,151.),GUNMETAL)
	for i in range(-3,4):
		var h:=11.83+sin(1.767*i)*4.773
		var q:=Vector3(59.56+cos(1.418*i)*.833,.0,-19.+20.076*i)
		_box(q+Y*h*.484,Vector3(14.357,h,19.364),HULL_BLUE if i%2 else GUNMETAL)
		_box(q+Y*h*.976,Vector3(15.218,.674,19.667),LILAC)
		_windows(q-X*7.264+Y*(h-2.474),-X,17.673,1.871,8,posmod(i*5,7))
		for j in 3:
			var door:=q-X*7.205+Z*5.86*(j-1)
			_panel(door+Y*2.214,Z*5.113,Y*4.392,SHADOW)
			_panel(door-X*.028+Y*2.033,Z*4.843,Y*3.981,STEEL if (i+j)%3 else LIVER)
			_panel(door-X*.036+Y*4.463,Z*2.683,Y*.114,GLOW_WARM,.23,.636)
			_panel(door-X*.041+Y*1.056,Z*4.781,Y*.313,OXIDE)
			if _tier:
				for k in 4:_panel(door-X*.073+Y*(1.662+.596*k),Z*4.795,Y*.067,ASH)
		if _tier:
			for j in 5:
				var q1:=q+Z*(j-2)*3.652-X*7.338
				_box(q1+Y*h*.456,Vector3(.463,h*.866,.348),SHADOW)
				_panel(q1+Y*2.944-X*.293,Z*2.572,Y*.146,GLOW_WARM,.132,.694)
	_box(Vector3(26.165,-1.734,9.936),Vector3(15.333,3.814,14.481),ASH)
	for i in 3:
		var p:=Vector3(21.799+4.129*i,.0,9.53-1.262*i)
		var h:=5.051+1.359*i
		_cyl(p,p+Y*h,2.02,STEEL,10)
		_cyl(p+Y*h,p+Y*(h+.96),2.019,TIN,10,.681)
		_sleeve(p+Y*(h-.622),p+Y*(h-.218),2.042,OXIDE,10)
	# Far docks close the horizon, above and beyond the dry basin.
	var east:=Vector3(2.94,-.418,-76.813)
	var shade:=[GUNMETAL,HULL_BLUE,LILAC,ASH]
	for j in range(-5,6):
		var h:=7.012+7.813*(.5+.5*cos(j*4.671)) if absi(j)>1 else 6.26
		var base:=east+X*j*13.442+Z*(2.873*cos(1.49*j))
		_box(base+Y*(h*.5-5.),Vector3(13.638,h+10.,13.688),shade[posmod(j,4)])
		if _tier:
			_windows(base+Y*(h-2.2)+Z*6.911,Z,12.31,1.46,6,posmod(j*3,7))
			_box(base+Y*(h+.622),Vector3(8.124,2.74,7.991),ASH)
	for i in 2:
		var pivot:=Vector3(-27.316-6.179*i,.0,-62.51+49.019*i)
		_box(pivot-Y*2.01,Vector3(17.641,6.946,13.915),GUNMETAL)
		_box(pivot+Y*9.417,Vector3(2.392,18.834,2.638),OXIDE)
		var cab:=pivot+Y*17.857
		var end:=cab+X*28.945+Y*(4.926+8.632*i)
		_box(cab,Vector3(6.642,3.612,5.385),HULL_BLUE)
		_stick(cab-X*6.152,end,1.283,1.168,RED)
		_stick(cab,cab+Y*6.771,.678,.814,OXIDE)
		_stick(cab+Y*6.573,end,.111,.132,ASH)
		_stick(cab+Y*6.631,cab-X*6.092,.127,.128,ASH)
		if _tier:
			_stick(cab+Y*2.514,end+Y*1.124,.327,.431,RED)
			for j in 10:
				var lo:=cab.lerp(end,j*.091)
				var hi:=cab.lerp(end,(j+1)*.091)
				_stick(lo,hi+Y*(2.451-j*.111),.165,.25,OXIDE)
				_stick(lo+Y*(2.591-j*.111),hi,.165,.25,OXIDE)


func _edge_fittings()->void:
	# Keep the grab ropes and belaying clips on the outside of the rail.
	# Between the two service stations a feed hangs in the lower clips.
	_buoy(Vector3(-_span-.073,.746,-9.33),X)
	_buoy(Vector3(GALLERY_X+GALLERY_HALF+.086,.713,-7.08),-X)
	for j in 3:
		var a:=Vector3(-_span-.012,.523,-12.162-j*3.672)
		var b:=a-Z*3.672
		_catenary(a,b,.281,.031,HULL_BLUE)
		if _tier:_catenary(a+Y*.043,b+Y*.043,.376,.023,OAK)
		for s:float in PAIR:
			var join:=a+Z*s*.127
			_box(join,Vector3(.121,.158,.051),STEEL)
			_panel(join+X*.063,-Z*.03,Y*.077,SALT)
	if _tier:
		for s:float in PAIR:
			var at:=Vector3(8.714,.483,-12.)
			var end:=at+Z*3.422*s
			_catenary(at,end,.271,.046,INK)
			_box(end,Vector3(.239,.314,.217),GUNMETAL)
			_box(end+Y*.107,Vector3(.247,.037,.224),MARIGOLD)
			_catenary(end+Y*.18,end+Z*s*1.668,.282,.044,SHADOW)
		var guide:=Vector3(7.194,.012,-12.)
		for j in 4:
			var q:=guide+Z*(j-1.5)*.233+X*.579
			_panel(q,X*.376,Z*.094+X*.064,MARIGOLD.darkened(.127))
		for z:float in [-1.93,-20.04]:
			var pos:=Vector3(-_span-.091 if z> -5. else _span+.091,.0,z)
			_box(pos+Y*.362,Vector3(.314,.257,.337),SHADOW)
			_box(pos+Y*.517,Vector3(.327,.067,.357),METAL,BRUSHED)
			_box(pos+Y*1.874,Vector3(.181,.446,.277),GUNMETAL)
			_panel(pos+Y*1.817+Z*.141,X*.177,Y*.118,PORCELAIN)

func _buoy(p:Vector3,normal:Vector3)->void:
	var x:=Y.cross(normal)
	var segments:=16 if _tier==0 else 32
	var u:=x
	for j in segments:
		var t:=TAU*(j+1.)/segments
		var v:=x*cos(t)+Y*sin(t)
		var a:=p+u*.318
		var b:=p+v*.318
		var tone:=PORCELAIN if (4*j)%segments<segments*.236 else VERMILION
		var band_a:=[a-u*.084,a+normal*.064,a+u*.084,a-normal*.064]
		var band_b:=[b-v*.084,b+normal*.064,b+v*.084,b-normal*.064]
		for k in 4:
			_quad(band_a[k],band_a[(k+1)%4],band_b[(k+1)%4],band_b[k],tone,.21)
		u=v
	_box(p+Y*.339,Vector3(.186,.072,.187),STEEL)
	_box(p+Y*.322+normal*.052,Vector3(.085,.17,.082),ASH)
	if _tier:
		for i in 4:
			var phi:=(.5+i)*PI*.5
			var loop:=[]
			for j in 6:
				var t:=phi+PI*j*.1
				loop.append(p+(x*cos(t)+Y*sin(t))*(.391+.083*sin(PI*.2*j)))
			_tube(loop,normal,.014,SCRUB,5)
			var q:=p+(x*cos(phi)+Y*sin(phi))*.383
			_cyl(q-normal*.037,q+normal*.037,.022,ASH,6)


func _bay_parts(p:Vector3)->void:
	# Handrails, extractor stacks and the near access cabinet share the
	# outlines of the dressed combat bay as the camera crosses the seam.
	var roof:=p+Vector3(.0,7.32,-28.118)
	_box(roof+Y*1.086,Vector3(24.799,.082,.076),STEEL)
	_box(roof+Y*.443,Vector3(24.821,.064,.057),STEEL)
	for j in 10:
		_panel(roof+Y*.544+X*(j-4.5)*2.719,X*.086,Y*1.137,TIN)
	for s:float in PAIR:
		var stack:=roof+X*(2.827+s*1.017)-Z
		_cyl(stack,stack+Y*2.263,.491,OXIDE if s<0. else SALT,8)
		_cyl(stack+Y*2.139,stack+Y*2.612,.574,GUNMETAL,8,.413)
		if _tier:
			var back:=stack+Y*2.521
			_box(back+Y*1.346,Vector3(.063,2.697,.076),GUNMETAL)
			_box(back+Y*1.097,Vector3(1.244,.093,.078),TIN)
		var edge:=p+X*12.36*s
		_box(edge-Y*.068-Z*12.82,Vector3(.451,.717,25.537),GUNMETAL)
		for j in 9:
			var q:=edge+Y*.198-X*.234*s-Z*(1.382+j*2.796)
			_panel(q,Y.cross(-X*s)*.542,Y*.046,GLOW_WARM,.119,.537)
	var cab:=p+Vector3(13.18,.0,-7.326)
	_box(cab+Y*1.531,Vector3(2.604,3.044,2.956),GUNMETAL)
	_box(cab+Y*3.107,Vector3(2.821,.193,3.211),TIN)
	_panel(cab+Y*1.623+Z*1.493,X*1.88,Y*2.18,STEEL)
	_panel(cab+Y*1.462-X*1.331,Z*2.45,Y*2.052,HULL_BLUE)
	for j in 7:_panel(cab+Y*(.734+.246*j)+Z*1.527,X*1.622,Y*.064,SHADOW)
	_panel(cab+Y*2.803+Z*1.531,X*1.459,Y*.082,GLOW_WARM,.264,.795)
	if _tier:
		var q:=cab-X*1.403
		_collar(q+Y*1.517,-X,.0,.808,GRAPHITE,16)
		_collar(q+Y*1.517-X*.01,-X,.722,.827,ASH,16)
		for j in 8:
			var blade:=Y.rotated(X,j*TAU/8.)
			_panel(q+Y*1.517-X*.034+blade*.393,blade*.582,blade.cross(X)*.211,TIN)
		var drain:=p+Vector3(-4.722,.031,.836)
		_collar(drain,Y,.0,.437,INK,14)
		_collar(drain+Y*.004,Y,.328,.399,GUNMETAL,14)
		for i in 7:_panel(drain+Y*.006+X*.078*(i-3),X*.034,-Z*.448,STEEL)

