## Part of the chase takes place in an exposed pump tower. The infirmary
## opens straight onto the launch pier, with a single view through both doors.
extends "res://crossing/skiff_kit.gd"
const X=Vector3.RIGHT
const Z=Vector3.BACK
const Y=Vector3.UP
const PLASTER=Color("bbb9ab")
const PINE=Color("414f46")
const PEARL=Color("dad9ca")
const OXIDE=Color("843832")
const TARP=Color("626454")
const TIN=Color("70726e")
const ASH=Color("363b39")
const GRIME=Color("232725")
const GRAPHITE=Color("1c2121")
const SHADE=Color("0f1414")
const LIGHT=Color("eceacf")
const COAT=Color("7c8881")
const PLY=Color("8a6950")
const GREENLIT=Color("a3cca3")
const VENT=Color("404340")

func _case(p:Vector3,w:float,h:float,d:float,tone:Color)->void:
	_chamfer(p+Y*h*.488,Vector3(w,h*.94,d),.039,.025,tone)
	_box(p+Y*h,Vector3(w+.038,.062,d+.024),tone.darkened(.17))
	for side:float in [-1.,1.]:
		var a:=p+X*side*w*.354
		_box(a+Y*h*.504,Vector3(.073,h,d+.034),ASH)
		_box(a+Z*d*.53+Y*h*.69,Vector3(.092,.104,.043),METAL)
	_box(p+Y*h*.64+Z*(d*.5+.018),Vector3(.173,.075,.018),PEARL)
	_box(p+Y*h*.801+Z*(d*.5+.018),Vector3(.238,.044,.018),GRAPHITE)


# Swept hose or bent tubing. The lateral basis is fixed along one axis.
func _tube(points:Array,axis:Vector3,r:float,col:Color,count:int=6)->void:
	var prev:=Vector3.ZERO
	for k in points.size():
		var v:Vector3=(points[mini(k+1,points.size()-1)]-points[maxi(0,k-1)]).normalized()
		var side:=v.cross(axis).normalized()
		if k>0:
			var u:=axis*r
			var w:=u
			for j in count:
				var t:=TAU*(j+1)/count
				var radial:=axis*r*cos(t)
				var u1:=radial+prev*r*sin(t)
				var w1:=radial+side*r*sin(t)
				_quad(points[k-1]+u,points[k-1]+u1,points[k]+w1,points[k]+w,col,.34)
				u=u1
				w=w1
		prev=side

func _lead(a:Vector3,b:Vector3,dip:float,r:float=.012,col:Color=GRAPHITE)->void:
	var points:=[]
	for j in 10:
		var t:=j/9.
		points.append(a.lerp(b,t)-Y*(4.*t*(1.-t)*dip))
	_tube(points,(b-a).cross(Y).normalized(),r,col,5)

func _track_light(p:Vector3,w:float)->void:
	_box(p,Vector3(w+.12,.14,.31),ASH)
	_box(p-Y*.075,Vector3(w+.062,.038,.291),TIN,.48)
	for j:float in [-1.,1.]:
		var e:=p+X*j*w*.47
		_box(e+Y*.141,Vector3(.037,.24,.1),GRIME)
		_box(p+Z*j*.073-Y*.111,Vector3(w,.05,.107),LIGHT,.1,.86)
		_box(e-Y*.11,Vector3(.036,.076,.3),TIN,.48)

func _frame(p:Vector3,w:float,tone:Color)->void:
	# Both leaves retract into 27 cm wall cavities. The grab bars,
	# glazing and kick plates pass behind the front jambs.
	for j:float in [-1.,1.]:
		var b:=p+X*j*(w+.129)+Z*.245
		_box(b+Y*1.48,Vector3(.256,3.,.125),tone)
		_box(b+Y*.57+Z*.066,Vector3(.17,1.03,.023),METAL,.55)
		_box(b+Y*2.25+Z*.07,Vector3(.105,.594,.037),GRAPHITE)
		_box(b+Y*2.25+Z*.091,Vector3(.049,.46,.013),GREENLIT,.23,.79)
		_box(b-X*j*.101+Y*1.47+Z*.064,Vector3(.028,2.88,.015),GRIME)
	_box(p+Y*3.+Z*.247,Vector3(2.*w+.64,.322,.129),tone)
	_box(p+Y*2.91+Z*.311,Vector3(2.*w+.43,.037,.05),METAL)
	_box(p+Y*2.982+Z*.324,Vector3(.408,.116,.094),GRAPHITE)
	_box(p+Y*2.981+Z*.378,Vector3(.069,.035,.023),GREENLIT,.15,.82)
	_box(p+Y*.015,Vector3(w*2.,.03,.67),TIN,.58)
	for j in 3:_box(p+Vector3(0.,.032,.195-.195*j),Vector3(w*2.,.008,.026),GRIME)
	var pad:=p+X*(w+.16)+Y*1.261+Z*.332
	_box(pad,Vector3(.244,.392,.17),GRAPHITE)
	_box(pad+Y*.092+Z*.088,Vector3(.163,.062,.01),GREENLIT,.1,.81)
	for j in 3:
		for k in 3:_box(pad+Vector3(.05*(k-1),.004-.049*j,.091),Vector3(.039,.028,.025),COAT)

func slider(inside:bool,hand:float=1.)->ArrayMesh:
	# Build a real aperture. Embossed rubber seals and a pair of safety
	# bars sit inside the pressing. The view through the leaves is live.
	var tint:=Color("617367") if inside else Color("40564e")
	_box(Y*.765,Vector3(1.246,1.53,.125),tint,.31)
	_box(Y*2.643,Vector3(1.246,.47,.125),tint,.31)
	for edge:float in [-1.,1.]:
		_box(X*.473*edge+Y*1.969,Vector3(.300,.878,.125),tint,.31)
		_box(X*.303*edge+Y*1.969,Vector3(.084,.928,.177),GRAPHITE)
		_box(X*.286*edge+Y*1.969,Vector3(.033,.889,.189),METAL,.66)
		_box(Y*(1.969+edge*.42),Vector3(.657,.061,.181),GRAPHITE)
		_box(Y*(1.969+edge*.404)+Z*.089,Vector3(.571,.023,.015),METAL,.63)
	if not inside:
		for x:float in [-.109,.109]:_box(Vector3(x,1.974,.028),Vector3(.012,.806,.013),STEEL)
	for y:float in [1.638,1.744]:
		_cyl(Vector3(-.304,y,.04),Vector3(.304,y,.04),.017,STEEL,5)
	_box(Y*.272+Z*.067,Vector3(1.19,.431,.02),TIN,.64)
	_box(Y*1.113+Z*.067,Vector3(1.193,.061,.018),JADE if inside else RAIL,.37)
	for h:float in [.145,1.019,2.718]:
		_box(Vector3(.0,h,.078),Vector3(1.181,.046,.052),tint.darkened(.38))
		_box(Vector3(.0,h+.022,.104),Vector3(1.181,.011,.017),METAL,.62)
	var p:=Vector3(.395*hand,1.281,.081)
	_box(p,Vector3(.134,.566,.081),ASH)
	for j:float in [-1.,1.]:
		_cyl(p+Y*.197*j,p+Y*.197*j+Z*.059,.027,GRIME)
	_cyl(p+Y*.212+Z*.059,p-Y*.212+Z*.059,.024,ZINC,8,-1.,.72)
	_box(X*.598*hand+Y*1.45+Z*.067,Vector3(.043,2.898,.018),GRIME)
	return _out()


const LINEN:=Color("c9c9ba")
const JADE:=Color("5e8076")
const SURGICAL:=Color("73938b")
func _bed(c:Vector3,bay:int)->void:
	# Adjustable base with braked rubber castors and telescoping struts.
	for i:float in [-1.,1.]:
		for j:float in [-1.,1.]:
			var s:=c+Vector3(i*.458,.0,j*.863)
			_cyl(s-X*.058+Y*.103,s+X*.058+Y*.103,.103,GRAPHITE)
			_cyl(s+Y*.103,s+X*i*.075+Y*.103,.048,TIN)
			_box(s+Y*.198,Vector3(.149,.104,.124),TIN)
			_cyl(s+Y*.211,s+Y*.526,.048,METAL)
		_box(c+X*i*.461+Y*.273,Vector3(.082,.091,1.74),STEEL)
		var end:=c+Z*i*1.051
		_box(end+Y*.831,Vector3(1.184,.468,.081),PEARL)
		_box(end+Z*i*.043+Y*.965,Vector3(.51,.071,.018),PINE)
		_box(end+Y*1.051,Vector3(1.217,.069,.109),JADE)
		_box(end+Y*.56,Vector3(1.253,.116,.146),ASH)
		for q:float in [-1.,1.]:
			_box(end+Y*.828+X*q*.551,Vector3(.077,.453,.108),COAT)
		var base:=c+X*i*.592
		var h:=.794 if bay%3==1 else .988
		_tube([base+Z*.716+Y*.539,base+Z*.716+Y*(h-.051),base+Z*.68+Y*h,base-Z*.68+Y*h,base-Z*.716+Y*(h-.051),base-Z*.716+Y*.539],X,.026,METAL,7)
		for j in 6:
			var s:=base+Z*(j*.212-.53)
			_cyl(s+Y*.566,s+Y*h,.015,METAL,5)
		_box(base+Y*.669,Vector3(.063,.056,1.42),TIN)
	_box(c+Y*.55,Vector3(1.232,.106,2.177),ASH)
	_box(c+Y*.491,Vector3(1.122,.051,2.016),COAT)
	_chamfer(c+Y*.706,Vector3(1.141,.211,2.065),.064,.041,LINEN,.085)
	_chamfer(c+Y*.855-Z*.726,Vector3(.847,.141,.472),.075,.051,PEARL,.072)
	_chamfer(c+Y*.913-Z*.726,Vector3(.722,.059,.38),.075,.027,Color("dcdacc"),.051)
	# Ribbed cotton drapes over the mattress sides. Vary the folded edge.
	var start:=.282 if bay==1 or bay==6 else -.411+.095*sin(3.86*bay)
	var tone:=SURGICAL if bay%3==2 else Color("788982")
	for i in 14:
		var z1:=lerpf(start,.985,i/14.)
		var z2:=lerpf(start,.985,(i+1)/14.)
		var a:=c+Z*z1+Y*(.852+.011*sin(3.771*i))
		var b:=c+Z*z2+Y*(.852+.011*sin(3.771*(i+1)))
		var fabric:=LINEN if i<2 else tone
		_quad(a-X*.512,a+X*.512,b+X*.512,b-X*.512,fabric)
		for j:float in [-1.,1.]:
			var offset:=X*j*.512
			var edge:=X*j*.581-Y*.045
			_quad(a+offset,a+edge,b+edge,b+offset,fabric)
			_quad(a+edge,a+edge-Y*.142,b+edge-Y*.142,b+edge,fabric.darkened(.111))
	_box(c+Y*.831+Z*start,Vector3(1.077,.077,.058),PEARL)
	if bay%3==1:
		var clip:=c+Z*1.114+Y*.848-X*.219
		_box(clip,Vector3(.319,.326,.032),PLY)
		_box(clip+Z*.021,Vector3(.275,.294,.019),PEARL)
		_box(clip+Y*.143+Z*.026,Vector3(.117,.066,.033),METAL)
		for n in 4:_box(clip+Y*(.062-n*.049)+Z*.034,Vector3(.204,.009,.011),TIN)

func _ecg(q:Vector3,s:Vector3,active:bool)->void:
	# Jointed bed mount, coiled sensor lead, recessed monitor bezel.
	var post:=q+s*.16-Y*.132-Z*.038
	_cyl(post,post-Y*.736,.028,METAL)
	_box(post-Y*.677,Vector3(.108,.141,.143),ASH)
	_box(q-Y*.247,Vector3(.559,.053,.259),STEEL)
	_box(q,Vector3(.657,.465,.217),PEARL,.49)
	_box(q+Z*.108,Vector3(.593,.413,.042),GRIME)
	var glass:=q+Z*.133
	_box(glass,Vector3(.542,.324,.019),Color("112021") if active else GRAPHITE,.74)
	for j in 5:
		_box(glass+X*(j*.09-.186)+Y*.185,Vector3(.054,.01,.01),TIN)
	_box(glass+X*.252+Y*.184,Vector3(.022,.023,.011),GREENLIT if active else GOLD,.04,.78)
	_cyl(glass+Y*.105+X*.322,glass+Y*.105+X*.322+Z*.023,.031,ASH)
	if active:
		for n in 2:
			var a:=glass+Vector3(-.251,.07-.123*n,.017)
			var ink:=GREEN if n==0 else GOLD
			for i in 32:
				var phase:=i%15
				var dy:=.0
				if n==0:
					if phase==4:dy=.069
					if phase==5:dy=-.046
					if phase==8 or phase==9:dy=.018
				else:dy=.039*sin(phase*.417)*(.88+.13*cos(2.37*phase))
				var b:=glass+Vector3(-.251+(i+1)*.012,.07-.123*n+dy,.017)
				_quad(a-Y*.006,b-Y*.006,b+Y*.006,a+Y*.006,ink,5.+i/32.,.84)
				a=b
			for k in 4:
				var b:=glass+Vector3(.154+k*.027,.024-.123*n,.014)
				_box(b+Y*(.009*(k+1)),Vector3(.014,.018*(k+1),.007),ink,.1,.45)
	else:
		_box(glass+Z*.011-Y*.126,Vector3(.407,.011,.01),STEEL)
	var mount:=q+s*.128-Y*.682+Z*.542
	_box(mount,Vector3(.066,.112,.151),STEEL)
	_lead(q-s*.311,mount+Y*.041,.22,.011,GRIME)
	_lead(q-s*.281,mount+Y*.027-Z*.043,.301,.008,COAT)

func _iv_stand(p:Vector3,s:Vector3,bay:int)->void:
	_cyl(p+Y*.076,p+Y*1.062,.024,STEEL)
	_cyl(p+Y*.776,p+Y*2.316,.016,METAL)
	_cyl(p+Y*1.014,p+Y*1.09,.039,GRIME)
	for k in 4:
		var arm:=X*cos(k*PI*.5+.65)+Z*sin(k*PI*.5+.65)
		var caster:=p+arm*.257
		_stick(p+Y*.137,caster+Y*.059,.039,.037,STEEL)
		_cyl(caster+Y*.033-X*.018,caster+Y*.033+X*.018,.039,GRAPHITE,6)
	_cyl(p+Y*2.306-X*.223,p+Y*2.306+X*.223,.016,TIN)
	for j:float in [-1.,1.]:
		var nozzle:=p+Y*2.306+X*j*.197
		_cyl(nozzle,nozzle+Y*.042,.015,TIN,5)
	if bay==4 or bay==2:return
	var bag:=p+Y*2.031-s*.151
	_rim(bag+Y*.217,Z,.061,.009,TIN,10)
	_chamfer(bag,Vector3(.181,.32,.083),.024,.024,Color("c4c7b4"),.68)
	_box(bag-Y*.084,Vector3(.178,.117,.094),Color("978b5d") if bay%2 else COAT)
	_box(bag+Y*.046+Z*.043,Vector3(.126,.095,.012),PEARL)
	_box(bag+Y*.063+Z*.054,Vector3(.077,.017,.009),JADE)
	_cyl(bag-Y*.155,bag-Y*.209,.037,STEEL)
	_cyl(bag-Y*.19,bag-Y*.271,.023,PEARL,7)
	# Drip line runs through the clamp, loops below the pump, and
	# terminates at a capped port on the bedside.
	var clamp_pos:=p+Y*1.37
	_tube([bag-Y*.255,bag-Y*.38-s*.043,clamp_pos-s*.161+Y*.12,clamp_pos-s*.076],Z,.008,LINEN,5)
	_box(clamp_pos,Vector3(.185,.212,.201),PEARL)
	_box(clamp_pos+Z*.103,Vector3(.144,.103,.014),STEEL)
	_box(clamp_pos+Z*.114+Y*.021,Vector3(.094,.027,.015),GREENLIT,.12,.64)
	_lead(clamp_pos-Y*.094,p+s*.349+Y*.685+Z*.261,.472,.01,LINEN)

func _privacy(c:Vector3,s:Vector3,length:float)->void:
	var track:=c-Z*1.502
	_box(track+Y*3.242,Vector3(2.526,.079,.085),TIN)
	_box(track+Y*3.212,Vector3(2.472,.031,.048),GRIME)
	for j:float in [-1.,1.]:
		var stay:=track+X*1.113*j
		_cyl(stay+Y*3.247,stay+Y*3.976,.019,METAL,6)
		_box(stay+Y*3.923,Vector3(.168,.065,.16),TIN)
	var edge:=track+s*1.163
	# Pleats flare towards the hem. The header remains pinched between
	# gliders and the weighted bottom edge follows a shallower wave.
	var last:=[]
	var falls:=int(ceil(length/.137))
	for j in 4*falls+1:
		var t:=j/(4.*falls)
		var fold:=cos(j*PI*.5+.236*sin(j))
		var pt:=edge-s*length*t
		var head:=pt+Z*.044*fold
		var middle:=pt-s*.043*t+Z*(.061*fold+.017*sin(j*.75))
		var foot:=pt-s*.128*t+Z*(.073*fold+.036*sin(j*.61))
		var hem:=.346+.029*sin(j*.642)
		var row:=[head+Y*3.116,head+Y*3.014,middle+Y*2.392,middle+Y*2.357,foot+Y*(hem+.082),foot+Y*hem]
		var cloth:=[COAT,Color("9eb1a6"),JADE,Color("809b91"),JADE]
		if j%4==0:_cyl(pt+Y*3.234,head+Y*3.041,.015,ASH,5)
		if j!=0:
			for k in 5:
				var dye:Color=cloth[k]
				_quad(last[k],row[k],row[k+1],last[k+1],dye.darkened(.105*(1.-fold)))
		last=row

func _window(s:Vector3,z:float)->void:
	var w:=s*4.833+Z*z+Y*2.64
	_box(w,Vector3(.145,1.177,2.577),STEEL)
	for j in 3:
		var glass:=w-s*.086+Z*.825*(j-1)
		_box(glass,Vector3(.032,1.004,.781),LINEN,.6,.18)
		_box(glass-Z*.411-s*.048,Vector3(.074,1.058,.043),TIN)
	_box(w-s*.098-Y*.553,Vector3(.21,.085,2.571),COAT)
	_box(w-s*.067+Y*.535,Vector3(.15,.13,2.57),TIN)
	for n in 4:
		var slat:=w-s*.132+Y*(.454-.084*n)
		_stick(slat-Z*1.218,slat+Z*1.218,.087,.024,COAT)
	# Wall services strip, oxygen outlets and call button.
	var gas:=s*4.708+Z*z+Y*1.542
	_box(gas,Vector3(.158,.267,2.257),LINEN)
	_box(gas-s*.079+Y*.075,Vector3(.023,.04,2.173),TIN)
	for k in 5:
		var tap:=gas+Z*(k*.165-.863)-s*.065-Y*.031
		_cyl(tap,tap-s*.064,.061,GRIME)
		_cyl(tap-s*.055,tap-s*.077,.042,JADE if k<2 else GOLD)
	_box(gas-s*.083+Z*.783,Vector3(.054,.116,.173),ASH)
	_box(gas-s*.106+Z*.783,Vector3(.04,.083,.094),OXIDE)
	_lead(gas-Z*.81-s*.143,gas-Z*.31-s*.141,.61,.019,JADE)

func _trolley(p:Vector3,width:float=1.)->void:
	var begin:=_p.size()
	for i:float in [-1.,1.]:
		for j:float in [-1.,1.]:
			var q:=p+X*.332*i+Z*j*.183
			_cyl(q+Y*.064-X*.031,q+Y*.064+X*.031,.065,GRAPHITE)
			_cyl(q+Y*.064,q+Y*1.043,.023,METAL)
		_cyl(p+X*i*.332+Y*.997-Z*.18,p+X*i*.332+Y*.997+Z*.183,.023,METAL)
	_box(p+Y*.522,Vector3(.658,.669,.383),JADE)
	for j in 4:
		var drawer:=p+Y*(.287+.148*j)+Z*.195
		_box(drawer,Vector3(.619,.128,.036),LINEN)
		_box(drawer+Z*.035,Vector3(.227,.027,.061),STEEL)
	_chamfer(p+Y*.877,Vector3(.761,.074,.489),.024,.019,METAL)
	for j in 4:
		var bottle:=p+X*(-.233+.103*j)+Y*.914
		var h:=.121 if j%2 else .198
		_cyl(bottle,bottle+Y*h,.045,PEARL if j%2 else PLY)
		_cyl(bottle+Y*h,bottle+Y*(h+.053),.028,JADE)
		_cyl(bottle+Y*.024,bottle+Y*.082,.046,TIN if j%2 else PEARL)
	_box(p+Y*.947+X*.207,Vector3(.162,.064,.256),STEEL)
	_box(p+Y*.983+X*.207,Vector3(.122,.039,.202),LINEN)
	if width!=1.:
		for j in range(begin,_p.size()):
			_p[j].x=lerpf(p.x,_p[j].x,width)

func _oxygen(p:Vector3)->void:
	_cyl(p,p+Y*.13,.184,GRIME,12)
	_cyl(p+Y*.114,p+Y*1.053,.172,JADE,12)
	_cyl(p+Y*1.053,p+Y*1.211,.173,PEARL,12,.062)
	_cyl(p+Y*1.202,p+Y*1.373,.049,PLY)
	_rim(p+Y*1.375,Y,.086,.02,OXIDE,12)
	var gauge:=p+X*.101+Y*1.269
	_box(gauge-X*.056,Vector3(.12,.043,.046),TIN)
	_cyl(gauge,gauge+Z*.061,.083,STEEL,12)
	_cyl(gauge+Z*.058,gauge+Z*.069,.066,PEARL,12)
	_stick(gauge+Z*.073,gauge+Z*.073+X*.026+Y*.036,.012,.009,ASH)
	_cyl(p+Y*.687,p+Y*.781,.18,ASH,12)
	_lead(gauge+X*.044,p+X*.181+Y*.733+Z*.103,.474,.017,GRIME)

func _ward_exit()->void:
	var p:=Z*-11.994
	for i:float in [-1.,1.]:
		var s:=X*i
		_box(p+s*3.125+Y*2.058-Z*.217,Vector3(3.75,4.154,.254),PLASTER)
		var face:=p+s*3.125+Z*.219
		_box(face+Y*1.986,Vector3(3.75,3.972,.075),PLASTER)
		_box(face+Y*.634+Z*.04,Vector3(3.75,1.266,.027),PINE)
		_box(face+Y*1.273+Z*.04,Vector3(3.75,.069,.052),TIN)
		_box(face+Y*.063+Z*.056,Vector3(3.75,.127,.047),GRIME)
		_box(p+s*3.125+Y*.634-Z*.085,Vector3(3.75,1.266,.068),PINE)
		_box(p+s*3.125+Y*1.273-Z*.077,Vector3(3.75,.069,.13),TIN)
		_box(p+s*3.125+Y*.063-Z*.047,Vector3(3.75,.127,.137),GRIME)
	_box(p+Y*3.54-Z*.203,Vector3(2.51,1.219,.251),PLASTER)
	_box(p+Y*3.461+Z*.148,Vector3(2.51,1.013,.203),PLASTER)
	_frame(p,1.25,ASH)
	p+=Z*.267
	# A recessed first aid cupboard and a mechanical clock are only
	# mounted on one side each, keeping the destination clear.
	var kit:=p-X*2.348+Y*1.931
	_box(kit,Vector3(.764,.938,.149),JADE)
	_box(kit+Z*.085,Vector3(.708,.877,.031),PINE)
	_box(kit+Z*.116+Y*.071,Vector3(.43,.129,.039),PEARL)
	_box(kit+Z*.115+Y*.071,Vector3(.13,.42,.032),PEARL)
	_box(kit+Z*.118+Y*-.301,Vector3(.245,.041,.044),METAL)
	var clock:=p+X*2.587+Y*2.648
	_cyl(clock-Z*.121,clock+Z*.046,.354,GRIME,32)
	_cyl(clock+Z*.044,clock+Z*.061,.322,PEARL,32)
	for k in 12:
		var axis:=X*sin(k*PI/6.)+Y*cos(k*PI/6.)
		_stick(clock+axis*.287+Z*.072,clock+axis*.231+Z*.072,.016,.019,ASH)
	_stick(clock+Z*.079,clock+Z*.079+X*.161+Y*.056,.028,.028,GRIME)
	_stick(clock+Z*.075,clock+Z*.075-X*.093+Y*.212,.019,.019,GRIME)
	var rack:=p+X*2.339+Y*1.696
	_box(rack,Vector3(.728,.662,.129),TARP)
	for j in 3:
		_box(rack+X*(j-1)*.208+Z*.077+Y*.054*(j%2),Vector3(.186,.347,.036),LINEN)
		_box(rack+X*(j-1)*.208+Z*.108+Y*.1,Vector3(.135,.016,.026),TIN)
	_trolley(p+X*2.592+Z*.357)
	_oxygen(p-X*2.391+Z*.368)
	_oxygen(p-X*2.751+Z*.349)

func _ward_partition(s:Vector3,start:float,end:float)->void:
	var wall:=s*5.+Z*((start+end)*.5)
	var length:=end-start
	_box(wall+Y*2.1,Vector3(.218,4.21,length),PLASTER)
	_box(wall-s*.157+Y*.761,Vector3(.16,1.521,length),PINE)
	_box(wall-s*.192+Y*1.217,Vector3(.172,.091,length),COAT)
	_box(wall-s*.218+Y*.105,Vector3(.146,.211,length),STEEL)

func medical()->ArrayMesh:
	_box(Vector3(0.,-.148,-3.3),Vector3(10.,.268,17.72),TIN)
	for n in 17:
		for m in 10:
			var p:=Vector3(m-4.5,-.028,4.503-n)
			var tile:=Color("919e95").darkened(.009*((m*5+n*3)%4))
			_box(p,Vector3(1.,.056,1.),tile,.505)
	for i:float in [-1.,1.]:
		var s:=X*i
		if i<.0:
			# Two open cross aisles to the port-side duty station.
			_ward_partition(s,-12.09,-11.08)
			_ward_partition(s,-8.12,-3.98)
			_ward_partition(s,-1.02,5.19)
		else:_ward_partition(s,-12.09,5.19)
		_box(s*1.923+Vector3(0.,.003,-4.499),Vector3(.076,.009,14.629),PINE)
		_box(s*1.866+Vector3(0.,.003,-4.499),Vector3(.021,.009,14.629),LINEN)
		for j in 4:
			var z:=1.05-j*3.55
			var c:=s*3.548+Z*z
			var bay:=j+(4 if i>0. else 0)
			if bay in [1,3]:continue
			_bed(c,bay)
			if bay in [0,2,4,5,6]:
				_ecg(c+Vector3(-i*.718,1.364,-.846),s,bay in [0,4,6])
			_iv_stand(c-s*.937-Z*.475,s,bay)
			if i>.0:_privacy(c,s,[.739,1.201,1.794,.939][j])
			_window(s,z)
			if bay in [0,2,5,7]:_trolley(c+s*.906+Z*.694,.668)
			else:_oxygen(c+s*.831+Z*.833)
		_box(s*1.688+Y*3.814-Z*3.437,Vector3(.218,.228,17.188),TIN)
		for j in 4:
			var vent:=s*2.68+Y*3.924+Z*(.82-3.55*j)
			_box(vent,Vector3(.939,.085,.661),ASH)
			for k in 6:_box(vent+Z*(.092*k-.23)-Y*.046,Vector3(.864,.024,.053),METAL)
	# Suspended acoustic grid and flush extraction vents.
	_box(Vector3(.0,4.09,-3.378),Vector3(10.,.28,17.464),COAT)
	for k in 15:_box(Y*3.947+Z*(4.944-1.191*k),Vector3(9.97,.022,.024),TIN)
	for k in 8:_box(X*(k-3.5)*1.194+Y*3.948-Z*3.392,Vector3(.023,.021,17.171),TIN)
	for i in 5:_track_light(Vector3(.0,3.714,2.7-3.17*i),2.05)
	_box(Vector3(.0,2.06,5.13),Vector3(10.,4.12,.283),PINE)
	_ward_exit()
	return _out()


func _gantry(p:Vector3,span:float,tone:Color)->void:
	# Feet extend below waterline on cast caissons. Paired flange plates and
	# diagonal knees transfer the load from the hoist track to each leg.
	for j:float in [-1.,1.]:
		var s:=X*j
		var at:=p+s*(span-.11)
		var low:=Vector3(at.x,-3.8,at.z)
		_box((low+at)*.5+Y*.82,Vector3(1.241,at.y-low.y+1.64,1.407),TIN)
		_box(at+Y*1.528,Vector3(1.34,.234,1.49),COAT)
		_box(at+Y*1.713,Vector3(.981,.135,.965),ASH)
		_box(at+Y*4.9,Vector3(.187,6.49,.549),tone.darkened(.24))
		_stick(at+Y*5.61,at+Y*7.93-s*2.17,.241,.335,tone)
		for sign_z:float in [-1.,1.]:
			var a:=at+Z*sign_z*.277
			_box(a+Y*4.92,Vector3(.553,6.44,.076),tone)
			_box(a+Y*7.883,Vector3(.891,.782,.182),tone.darkened(.21))
			for k in 4:
				_box(a+Y*(2.12+k*1.658),Vector3(.602,.117,.138),STEEL)
			for u:float in [-1.,1.]:
				_cyl(a+X*.334*u+Y*1.756,a+X*.334*u+Y*1.863,.064,METAL,6)
		_box(at+Y*8.992,Vector3(1.122,.2,.868),ASH)
		_cyl(at+Y*9.033,at+Y*9.361,.138,RED,8,.101,.31,.56)
	_box(p+Y*8.,Vector3(span*2.+1.3,.38,.41),tone)
	_box(p+Y*7.839,Vector3(span*2.+1.48,.098,.57),ASH)
	_box(p+Y*8.79,Vector3(span*2.+1.3,.33,.38),tone)
	var count:=roundi(span*1.65)
	for j in count:
		_stick(p+Vector3(lerpf(-span,span,float(j)/count),8.+(j%2)*.79,0.),p+Vector3(lerpf(-span,span,float(j+1)/count),8.79-(j%2)*.79,0.),.129,.167,tone)
	var hoist:=p-X*span*.473+Y*7.697
	_box(hoist,Vector3(1.394,.474,.822),STEEL)
	_cyl(hoist-Z*.516,hoist+Z*.514,.319,GRIME,12)
	_cyl(hoist+Z*.518,hoist+Z*.673,.252,GOLD,10)
	for j:float in [-1.,1.]:
		var line:=hoist+X*.156*j
		_cyl(line,line-Y*1.806,.024,GRIME,5)
	_box(hoist-Y*1.823,Vector3(.516,.473,.379),ASH)
	_rim(hoist-Y*2.226,Z,.219,.067,TIN,12)

func _pipe_rack(s:Vector3)->void:
	for j in 8:
		var q:=s*8.097-Z*(10.+5.*j)
		if j<2 and s.x<.0:continue
		_cyl(q-Y*3.,q+Y*.343,.522,TIN)
		_cyl(q+Y*.229,q+Y*.341,.627,ASH)
		_box(q+Y*2.182,Vector3(.292,3.704,.273),STEEL)
		for i in 3:
			var h:=1.817+i*1.048
			var pt:=q+Y*h
			var tube:=pt-s*.62
			var col:=Color("96866e") if i==0 else Color("737971")
			_box(pt-Y*.346,Vector3(2.411,.146,.442),STEEL)
			_stick(pt-Y*1.046,pt-s*1.051-Y*.365,.131,.139,STEEL)
			_box(tube-Y*.288,Vector3(.6,.113,.338),TIN)
			if j<7:_cyl(tube,tube-Z*5.,.265,col,12)
			_cyl(tube+Z*.081,tube-Z*.121,.318,ASH,10)
			_cyl(tube-Z*.033,tube-Z*.096,.335,METAL,10)
			if j==7:
				_tube([tube,tube-Z*.521,tube-Z*.89+s*.139,tube-Z*1.217+s*.533,tube-Z*1.35+s*.923,tube-Z*1.35+s*3.991],Y,.264,col,12)
			if j==3 and i==1:
				_cyl(tube,tube-s*.629,.142,ASH)
				_rim(tube-s*.623,s,.417,.048,OXIDE,16)
				for k in 3:
					var radial:=Y*cos(k*PI/3.)+Z*sin(k*PI/3.)
					_cyl(tube-s*.623+radial*.422,tube-s*.623-radial*.422,.027,RAIL,5)

func _dock_reel(p:Vector3,size:float)->void:
	var r:=.415*size
	var a:=p+Y*r
	for j:float in [-1.,1.]:
		var q:=a+Z*j*r*.731
		_cyl(q-Z*r*.071,q+Z*r*.071,r,PLY,16)
		_rim(q+Z*j*r*.069,Z,r*.967,r*.047,STEEL,16)
		_cyl(q,q+Z*j*r*.161,r*.314,TIN,10)
		_cyl(q+Z*j*r*.157,q+Z*j*r*.179,r*.169,GRIME,10)
		for k in 6:
			var b:=q+(X*cos(k*PI/3.)+Y*sin(k*PI/3.))*r*.652
			_cyl(b,b+Z*j*r*.092,r*.057,GRAPHITE,6)
		for k:float in [-1.,1.]:
			_box(p+X*k*r*.651+Z*r*.731*j+Y*r*.109,Vector3(r*.668,r*.214,r*.412),ASH)
	for k in 11:
		var b:=a+Z*r*(.118*k-.65)
		_cyl(b,b+Z*.121*r,r*(.776+.019*(k%2)),GRIME if k%2 else VENT,16)

func _pier_edge(s:Vector3)->void:
	var start:=s*2.916-Z*12.531
	# The west edge opens twice onto the separate launch finger.
	for run in ([[0,3],[5,7]] if s.x<.0 else [[0,8]]):
		var a:Vector3=start-Z*(2.085*run[0])
		var b:Vector3=start-Z*(2.085*run[1])
		_box((a+b)*.5+Y*.099,Vector3(.166,.199,a.z-b.z+.059),STEEL)
		for h in [.547,1.054]:
			_cyl(a+Y*h,b+Y*h,.041,METAL,8)
	for n in 9:
		if s.x<.0 and n==4:continue
		var p:=start-Z*(2.085*n)
		if n==8:_cyl(p+Y*.711,p+Y*.821,.073,GRIME)
		_box(p+Y*.184,Vector3(.197,.132,.197),GRIME)
		_cyl(p,p+Y*1.073,.045,STEEL,7)
		if n%2:continue
		_cyl(p-Y*3.2,p+Y*.467,.164,TARP,9)
		_cyl(p+Y*.428,p+Y*.576,.173,PEARL,9)
		_cyl(p+Y*.561,p+Y*.644,.181,ASH,9)
		var light:=p+Y*1.076
		_cyl(light,light+Y*.108,.131,GRIME)
		_cyl(light+Y*.101,light+Y*.281,.098,LIGHT,8,.084,.2,.75)
		_cyl(light+Y*.274,light+Y*.322,.128,STEEL)
		if n!=8:_lead(p+Y*.79,p+Y*.79-Z*2.085,.218,.021,Color("665649"))
		if n==2 or n==6:
			# Spare life buoys hang on a pair of steel clips.
			var ring:=p-s*.195+Y*.692
			_rim(ring,s,.365,.086,RAIL,32,true)
			for j:float in [-1.,1.]:
				_box(ring+Z*j*.147+Y*.356+s*.084,Vector3(.392,.171,.045),GRIME)
				_lead(ring+Y*.184+Z*j*.344,ring-Y*.281,.166,.017,PLASTER)
	# Outboard end post and hanging fender clear the launch's motors.
	var end:=s*2.74-Z*30.32
	_cyl(end-Y*3.,end+Y*.517,.229,PLY,10)
	_cyl(end+Y*.514,end+Y*.64,.233,PEARL,10)
	_cyl(end+Y*.64,end+Y*.687,.239,STEEL,10)
	var tyre:=end-Z*.362-Y*.189
	_rim(tyre,Z,.472,.166,GRAPHITE,20)
	_rim(tyre+Z*.114,Z,.467,.082,GRIME,20)
	for j:float in [-1.,1.]:
		_cyl(end+Y*.471,tyre+X*.325*j+Y*.228,.041,TIN)
	var bollard:=s*1.42-Z*30.29
	_box(bollard+Y*.036,Vector3(.518,.074,.447),ASH)
	_cyl(bollard,bollard+Y*.287,.135,GRIME,12)
	_cyl(bollard+Y*.25,bollard+Y*.331,.196,STEEL,12)
	for j in 3:_rim(bollard+Y*(.098+.047*j),Y,.156,.031,PLY,12)
	_lead(bollard+Y*.126,end+Y*.43,.185,.031,PLY)
	_lead(end+Y*.432,start-Z*16.68+Y*.76,.237,.032,PLY)

func _factory(s:Vector3)->void:
	var setback:=4.84 if s.x<.0 else .0
	_box(s*18.-Z*(31.+setback)-Y*1.637,Vector3(16.31,5.174,45.3),TIN)
	_box(s*9.871-Z*(31.+setback)+Y*.868,Vector3(.52,.312,45.44),COAT)
	_box(s*9.821-Z*(31.+setback)-Y*.558,Vector3(.253,.464,45.3),GRIME)
	for j in 10:
		var p:=s*9.786-Z*(10.+setback+4.657*j)
		_box(p-Y*.271,Vector3(.334,2.63,.477),STEEL)
		_box(p+Y*1.4,Vector3(.115,.981,.125),ASH)
	for h in [1.42,1.882]:
		_box(s*9.78+Y*h-Z*(31.+setback),Vector3(.072,.078,42.251),STEEL)
	for j in 5:
		var q:=s*(17.61+1.67*(j%2))-Z*(12.+setback+8.71*j)+Y*.95
		var h:=5.82+2.67*sin(1.76*j+s.x)
		_box(q+Y*(h*.5),Vector3(9.667,h,7.362),TARP)
		for m in 6:
			_wall_window(q+Y*(h-1.487)-s*4.855+Z*(1.157*(m-2.5)),true)
			_wall_window(q+Y*(h-1.487)+Z*3.698+X*(1.42*(m-2.5)),false)
		_box(q+Y*h,Vector3(10.251,.244,7.82),ASH)
		_box(q+Y*(h+.61),Vector3(3.761,1.16,2.662),TIN)
		for k in 3:
			var vent:=q+Y*(h+1.138)+X*1.288*(k-1)
			_cyl(vent,vent+Y*.731,.441,ASH)
			_cyl(vent+Y*.731,vent+Y*.785,.519,TIN)
		if j%2==0 and (j>0 or s.x>.0):
			_case(q-s*6.336+Z*2.168,2.046,1.581,2.582,OXIDE if j==2 else PINE)
			_dock_reel(q-s*6.415-Z*1.33,1.825)
	for j in 6:
		var q:=s*(24.57+float(j%3)*6.564)-Z*(16.+j*6.035)
		_plant_tank(q-Y*3.,14.+sin(j*2.+s.x)*4.11,3.074,COAT)
	# A staggered pair of ringed exhaust stacks behind the pipe bridges.
	var foot:=s*17.74-Z*(58.3+3.41*s.x)
	var h:=23.7+5.*s.x
	_box(foot-Y*1.5,Vector3(13.,7.,13.),TARP)
	_cyl(foot+Y*2.,foot+Y*h,1.178,TIN,14,.743)
	for n in 3:
		var pt:=foot+Y*(h-2.922*n-1.42)
		_cyl(pt,pt+Y*1.466,.912,OXIDE,12)
	_cyl(foot+Y*h,foot+Y*(h+.461),.956,GRIME,12)
	_rim(foot+Y*(h-8.909),Y,1.237,.392,ASH)
	_cyl(foot+Y*(h+.456),foot+Y*(h+.83),.121,RED,6,.102,.14,.69)

func _wall_window(p:Vector3,side:bool)->void:
	_box(p,Vector3(.083,1.134,1.094) if side else Vector3(1.271,1.134,.083),STEEL)
	_box(p,Vector3(.111,.878,.922) if side else Vector3(1.116,.878,.111),GLASS,.719)

func _port_skyline()->void:
	_box(Vector3(0.,-1.7,-88.),Vector3(148.,7.,12.5),STEEL)
	for j in 17:
		var h:=6.644+sin(j*1.67)*3.296+cos(j*2.663)*2.44
		var p:=Vector3((j-8.)*6.56,.0,-92.+sin(j*2.47)*4.)
		_box(p+Y*h*.5,Vector3(7.031,h,7.581),PINE if j%2 else TARP)
		_box(p+Y*(h+.57),Vector3(4.221,1.134,3.52),TIN)
		if j%3==1:_cyl(p+Y*h,p+Y*(h+7.),.522,TIN)
	for j in 3:
		var bottom:=Vector3(-22.+j*19.,1.76,-83.+.377*j)
		var apex:=bottom+Y*(14.5+j*3.52)
		var end:=apex+X*13.-Y*3.
		_box(bottom+Y*2.61,Vector3(2.66,5.22,3.162),GRIME)
		for side:float in [-1.,1.]:
			_stick(bottom+X*3.72*side,apex,.598,.647,STEEL)
		_box(end-X*11.522,Vector3(23.128,.855,1.31),OXIDE)
		_box(end-X*21.087-Y*1.189,Vector3(3.852,2.178,2.317),GRIME)
		_stick(end,apex,.146,.17,ASH)
		_stick(end-X*22.34,apex,.166,.178,ASH)
		_box(end-X*8.251-Y*3.086,Vector3(.141,6.12,.152),GRIME)
		_box(end-X*8.251-Y*6.029,Vector3(.62,.634,.64),ASH)

func landing()->ArrayMesh:
	_box(Vector3(.0,-.282,-21.364),Vector3(6.06,.456,18.692),ASH)
	for i in 44:
		var at:=Vector3(0.,-.048,-12.333-i*.422)
		var join:=1.874*sin(i*7.6)
		for j:float in [-1.,1.]:
			var tone:=Color("897259").darkened(.028*float((i*7+int(j)+2)%6))
			var plank:=at+X*(join+j*3.)*.5
			_box(plank,Vector3(3.-join*j,.096,.422),tone,.31)
			for k in 2:
				var end:=at+X*(j*2.631 if k==0 else join+j*.142)
				_box(end+Y*.045,Vector3(.039,.012,.044),STEEL)
			var scratch:=plank+Y*.049+Z*.137*cos(i*3.721+j)
			_tri(scratch-X*.502,scratch+Z*.013,scratch+X*.498,tone.darkened(.164))
	_gantry(Vector3(.0,-.6,-16.24),8.952,Color("894936"))
	_gantry(Vector3(.0,-.4,-42.2),8.819,Color("a64b3b"))
	for i:float in [-1.,1.]:
		var s:=X*i
		_pier_edge(s)
		_pipe_rack(s)
		_factory(s)
	_port_skyline()
	var case_at:=Vector3(2.228,.0,-26.2)
	_case(case_at,.905,.808,1.366,PINE)
	_dock_reel(case_at+Y*.839,.862)
	_box(Vector3(.0,-.84,-57.),Vector3(238.,.152,131.),COAT,2.)
	return _out()


func rise(z:float)->float:
	return clampf((-z-4.)*.55,0.,4.4)+clampf((-z-15.)*.55,0.,4.4)

# Each flight ends flush with its landing. Half a tread of overrun keeps the
# tops of the steps close to the continuous walking surface used by the actor.
const CEMENT:=Color("938f82")
const RAIL:=Color("ac5945")
func _steps(a:Vector3)->void:
	var run:=Vector3(.0,4.4,-8.)
	_stick(a-Y*.22,a+run-Y*.22,4.34,.38,ASH)
	for n in 24:
		var p:=a+Vector3(.0,(n+1)*4.4/24.,-(n+.5)/3.)
		var colour:=CEMENT.darkened(.025*float((7*n)%5))
		_box(p-Y*.125,Vector3(4.36,.25,.334),colour.darkened(.26))
		_box(p-Y*.028+Z*.009,Vector3(4.37,.056,.342),colour,.19)
		# Recessed shadow line and a serrated anti-slip insert on the nosing.
		_box(p-Y*.069+Z*.167,Vector3(4.34,.031,.008),ASH)
		_box(p-Y*.014+Z*.153,Vector3(4.34,.036,.072),TIN,.42)
		_box(p+Z*.124+Y*.006,Vector3(3.46,.013,.066),GRIME)
		for side:float in [-1.,1.]:
			var mark:=p+X*side*1.827+Z*.124+Y*.007
			_box(mark,Vector3(.183,.018,.065),LIGHT if n%6==5 else GOLD,.15,.14)
			_box(mark+X*side*.22-Z*.136-Y*.011,Vector3(.31,.029,.314),colour.darkened(.23))
	for side:float in [-1.,1.]:
		var base:=a+X*side*2.05
		var line:=base-X*side*.077+Y*.174
		_stick(line,line+run,.047,.031,GRIME)
		_stick(line-X*side*.023,line+run-X*side*.023,.026,.023,Color("ffce86"),.37,.634)
		_stick(base+X*side*.123,base+X*side*.123+run,.147,.356,SLATE)
		_stick(base+X*side*.126+Y*.216,base+X*side*.126+run+Y*.216,.159,.041,TIN,.48)
		for j in 9:
			var foot:=base+run*(j/8.)
			_box(foot+Y*.121,Vector3(.148,.245,.139),ASH)
			_box(foot+Y*.246,Vector3(.168,.027,.162),METAL,.48)
			_cyl(foot+Y*.219,foot+Y*1.164,.035,RAIL,7)
			_cyl(foot+Y*.251,foot+Y*.385,.046,GRIME,7)
		_cyl(base+Y*.672,base+run+Y*.672,.026,RAIL)
		# Extend the grab rail horizontally then round it back to its post.
		var rail:=[]
		for j in 7:
			var t:=PI*j/6.
			rail.append(base+Z*(.25+.137*sin(t))+Y*(1.022-.137*cos(t)))
		rail.push_front(base+Y*.885)
		rail.append(base+Y*1.159)
		rail.append(base+run+Y*1.159)
		for j in 7:
			var t:=PI*j/6.
			rail.append(base+run-Z*(.25+.137*sin(t))+Y*(1.022+.137*cos(t)))
		rail.append(base+run+Y*.885)
		_tube(rail,X,.045,RAIL,9)
		for end in [base,base+run]:
			_cyl(end+Y*1.159-Z*.031,end+Y*1.159+Z*.031,.053,STEEL,8)

func _stair_column(p:Vector3,s:Vector3)->void:
	var h:=p.y+5.35
	var m:=Vector3(p.x,(h-5.4)*.5,p.z)
	_box(m,Vector3(.13,h+5.4,.5),VENT)
	for j:float in [-1.,1.]:_box(m+Z*.243*j,Vector3(.375,h+5.4,.049),STEEL,.41)
	_box(p+Y*1.32-s*.136,Vector3(.167,.78,.553),ASH)
	var lamp:=p+Y*1.39-s*.249
	_box(lamp,Vector3(.18,.286,.565),GRIME)
	_box(lamp+Y*.123,Vector3(.206,.059,.609),TIN,.52)
	_box(lamp-s*.069-Y*.026,Vector3(.121,.132,.581),LIGHT,.08,.82)
	_box(lamp-s*.131-Y*.026,Vector3(.017,.15,.039),ASH)
	for j:float in [-1.,1.]:
		var plate:=p+Y*(1.32+.326*j)-s*.095+Z*.296
		_box(plate,Vector3(.191,.167,.076),TIN)
		_cyl(plate,plate+Z*.078,.047,GRIME,6)
	_stick(p+Y*4.1,p+Y*5.15-s*1.13,.147,.199,STEEL)
	_box(p+Y*5.18,Vector3(.441,.418,.566),ASH)

func _risers(s:Vector3,z:float,height:float)->void:
	# Valved service mains return through the pump-room floor.
	for n in 3:
		var p:=s*(3.44+.617*n)+Z*z
		var shade:=Color("64776a") if n!=1 else Color("865441")
		_cyl(p-Y*5.5,p+Y*height,.259,shade,10)
		for j in range(-1,ceili((height-.52)/3.2)):
			var pt:=p+Y*(j*3.2+.27)
			_cyl(pt,pt+Y*.187,.314,ASH,10)
			_cyl(pt+Y*.059,pt+Y*.112,.338,METAL,10)
		_cyl(p+Y*height,p+Y*(height+.217),.312,GRIME,10)
		_cyl(p+Y*(height+.2),p+Y*(height+.5),.277,STEEL,10,.144)
	for j in range(-1,ceili(height/3.2)):
		var at:=s*3.824+Z*(z+.303)+Y*(j*3.2+.346)
		_box(at-s*1.343-Z*.15,Vector3(.256,.218,.499),STEEL)
		_box(at,Vector3(2.75,.114,.187),STEEL)
		_stick(at-s*1.341-Y*1.16,at,.136,.131,STEEL)
	# Return valves face the ascending flight. A stopcock and a short
	# feed lead to the cream dial above each flanged stem.
	var valve:=s*4.057+Z*(z+.616)+Y*(height-3.376)
	_cyl(valve-Z*.454,valve+Z*.097,.127,ASH,9)
	_cyl(valve-Z*.262,valve-Z*.182,.177,TIN,10)
	_rim(valve,Z,.417,.038,RAIL,16)
	for j in 5:
		var angle:=j*TAU/5.
		_cyl(valve,valve+X*cos(angle)*.405+Y*sin(angle)*.405,.027,RAIL,5)
	_cyl(valve+Z*.086,valve+Z*.122,.084,METAL,7)
	var dial:=valve+Y*.782-Z*.133
	_cyl(dial-Y*.785,dial,.041,TIN,6)
	_cyl(dial-Z*.149,dial+Z*.063,.263,INK,16)
	_cyl(dial+Z*.057,dial+Z*.093,.229,PEARL,16,-1.,.319,.241)
	_rim(dial+Z*.092,Z,.234,.018,METAL,16)
	for j in 11:
		var phase:=(j*.1-.5)*4.166
		var needle:=X*sin(phase)+Y*cos(phase)
		_stick(dial+Z*.101+needle*.163,dial+Z*.101+needle*.208,.013,.013,INK)
	_cyl(dial+Z*.113,dial+Z*.113+Y*.137-s*.085,.014,OXIDE,5)

func _plant_tank(p:Vector3,h:float,r:float,tone:Color)->void:
	var crown:=p+Y*h
	_cyl(p,crown,r,tone,16)
	for i in 4:
		var q:=p+Y*h*(i+.75)/4.
		_cyl(q,q+Y*.091,r+.049,tone.darkened(.28),16)
	_cyl(crown-Y*.521,crown,r+.079,ASH,16)
	_cyl(crown,crown+Y*.63,r,TIN,16,r*.17)
	_cyl(crown+Y*.617,crown+Y*1.48,r*.132,STEEL)
	_cyl(crown+Y*1.44,crown+Y*1.56,r*.219,ASH)
	for j in 16:
		var at:=crown+Vector3(cos(j*TAU/16.),0.,sin(j*TAU/16.))*r
		_box(at+Y*.483,Vector3(.047,1.04,.047),ASH)
	_rim(crown+Y*.96,Y,r,.048,ASH,16)

func _stair_floor(z:float,h:float,len:float,w:float)->void:
	var p:=Vector3(0.,h,z-len*.5)
	_box(p-Y*.198,Vector3(w,.384,len),STEEL)
	# Cast panels with dark expansion joints and covered side channels.
	var count:=ceili(len/1.5)
	var depth:=len/count
	for j in count:
		for k in 3:
			var slab:=p+Vector3((k-1)*w/3.,-.041,(j+.5)*depth-.5*len)
			_box(slab,Vector3(w/3.-.016,.082,depth-.016),CEMENT.darkened(.041*((j+2*k)%4)),.28)
	for side:float in [-1.,1.]:
		var b:=p+X*side*1.908
		_box(b,Vector3(.215,.021,len),ASH)
		for j in int(len*7.):_box(b+Z*(len*.5-(j+.5)/7.)+Y*.009,Vector3(.211,.017,.061),METAL,.52)

func _stair_exit()->void:
	var door:=Vector3(.0,8.8,-26.91)
	_stair_floor(-23.,8.8,3.91,9.44)
	_stair_floor(-26.91,8.8,6.09,9.44)
	# Separate wall returns physically bracket the 2.5 m opening.
	for side:float in [-1.,1.]:
		var s:=X*side
		var wall:=door+s*2.985-Z*.331
		_box(wall+Y*2.121,Vector3(3.47,5.212,.411),Color("65796f"))
		_box(wall+Y*.454+Z*.21,Vector3(3.47,.897,.064),STEEL)
		_box(wall+Y*.966+Z*.21,Vector3(3.47,.048,.064),METAL)
		_box(wall+Y*2.169+Z*.224+s*.332,Vector3(.122,4.381,.119),SLATE)
		var face:=door+s*2.985+Z*.219
		_box(face+Y*2.156,Vector3(3.47,4.544,.079),Color("65796f"))
		_box(face+Y*.454+Z*.042,Vector3(3.47,.897,.032),STEEL)
		_box(face+Y*.966+Z*.055,Vector3(3.47,.048,.031),METAL)
		_box(face+Y*2.169+Z*.066+s*.332,Vector3(.122,4.381,.119),SLATE)
		var vent:=face+Y*2.022+Z*.096-s*.077
		_box(vent,Vector3(.653,1.264,.121),ASH)
		_box(vent+Z*.061,Vector3(.574,1.156,.044),SHADE)
		for j in 11:_box(vent+Z*.089+Y*(j-5)*.101,Vector3(.602,.044,.088),TIN,.524)
		_box(vent+Y*.69,Vector3(.726,.121,.226),ASH)
		_box(vent+Y*.661+Z*.116,Vector3(.57,.042,.039),LIGHT,.411,.891)
		# Hinged lock covers sit beside the rubber seal.
		for j in 3:
			var block:=door+s*1.673+Y*(.634+.934*j)+Z*.314
			_box(block,Vector3(.306,.157,.126),STEEL)
			_box(block+Z*.069,Vector3(.276,.109,.063),METAL,.637)
			_cyl(block+Z*.093,block+Z*.143,.037,GRIME,6)
		var trunk:=door+s*2.178+Z*.309
		_cyl(trunk,trunk+Y*4.128,.054,METAL)
		_cyl(trunk-s*.122,trunk-s*.122+Y*4.128,.034,GRIME)
		for j in 4:
			_box(trunk-s*.063+Y*(.61+j),Vector3(.33,.052,.123),TIN)
		_box(trunk+Y*1.53,Vector3(.377,.515,.244),STEEL)
		_box(trunk+Y*1.562+Z*.126,Vector3(.312,.353,.05),ASH)
		_box(trunk+Y*1.601+Z*.155,Vector3(.143,.04,.021),GOLD,.14,.54)
		_box(door+s*2.412+Z*.339+Y*2.19,Vector3(.22,4.41,.322),ASH)
		_box(door+s*4.57-Z*3.13+Y*.539,Vector3(.248,1.091,5.94),COAT)
		_box(door+s*4.57-Z*3.13+Y*1.115,Vector3(.31,.121,5.94),GRIME)
	_box(door+Y*3.838-Z*.116,Vector3(2.5,1.764,.732),Color("65796f"))
	_box(door+Y*4.71-Z*.054,Vector3(9.68,.168,.893),ASH)
	_box(door+Y*3.654+Z*.33,Vector3(4.99,.163,1.326),ASH)
	for i in 2:
		var lamp:=door+X*(2.*i-1.)*1.436+Y*3.287+Z*.381
		_cyl(lamp,lamp+Z*.161,.132,GRIME,10)
		_cyl(lamp+Z*.152,lamp+Z*.23,.101,GOLD,10,.085,.422,.837)
		_rim(lamp+Z*.198,Z,.109,.013,STEEL,12)
	_track_light(door+Y*3.433+Z*.582,1.49)
	_frame(door,1.25,STEEL)
	_plant_tank(Vector3(-6.5,-5.41,-41.),13.3,3.59,SLATE)
	_plant_tank(Vector3(10.81,-5.41,-46.),14.,4.94,TARP)

func tower()->ArrayMesh:
	_box(Vector3(.0,-5.6,-17.),Vector3(62.,.44,74.),ASH)
	_stair_floor(4.6,0.,8.6,4.43)
	_stair_floor(-12.,4.4,3.,4.43)
	for i in 2:
		var a:=Vector3(0.,i*4.4,-4.-i*11.)
		_steps(a)
		for n in 3:
			var p:=a+Vector3(.0,2.2*n,-4.*n)
			_box(p+Y*5.185,Vector3(5.374,.283,.265),STEEL)
			_box(p+Y*5.355,Vector3(5.42,.086,.358),ASH)
			_track_light(p+Y*4.91,2.23)
			# An intake louvre slides behind the overhead inspection strip.
			_box(p+Y*5.081-Z*.291,Vector3(3.421,.296,.562),ASH)
			for k in 13:_box(p+Y*4.929+X*(k-6)*.249-Z*.319,Vector3(.111,.036,.461),TIN,.552)
			for side:float in [-1.,1.]:
				var s:=X*side
				_stair_column(p+s*2.481,s)
				if n!=2:
					var at:=p+s*2.509
					var run:=Vector3(0.,2.2,-4.)
					_stick(at-Y*.521,at+run-Y*.521,.218,.856,ASH)
					_stick(at+Y*4.983,at+run+Y*4.983,.203,.314,ASH)
					_stick(at+Y*.022,at+run+Y*4.94,.164,.172,STEEL)
					_stick(at+Y*4.94,at+run+Y*.024,.164,.172,STEEL)
					_lead(at+Y*4.41,at+run+Y*4.41,.802,.057)
					_lead(at+Y*4.39,at+run+Y*4.42,1.053,.034)
				if n==0:_risers(s,p.z,p.y+5.27)
	for side:float in [-1.,1.]:
		var s:=X*side
		# The new crosswalks occupy the near tank row. Stagger the vessels
		# to leave a view from both outer flights to the neighbouring roofs.
		for i in 4:
			var t:=Vector3(side*(15.12+fmod(2.711*i,4.32)),-5.424,-1.6-i*8.672)
			_plant_tank(t,14.557+sin(i*5.+side)*4.75,3.466,Color("697365") if i%2 else Color("75756e"))
			_box(t+s*4.+Y*5.81,Vector3(6.44,11.72,8.683),PINE)
			var feed:=t-s*3.744
			_tube([feed,feed+Y*9.611,feed+s*.124+Y*9.912,feed+s*.392+Y*10.012,feed+s*.854+Y*10.012],Z,.163,OXIDE,8)
			_cyl(feed+s*.248+Y*10.012,feed+s*.391+Y*10.012,.239,STEEL)
	_stair_exit()
	return _out()
