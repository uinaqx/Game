## Apartment 502. The unlit cage in the kitchen is a story detail.
## Leave the center of the table free for the hands in the reverse angle.
extends RefCounted

const Forge=preload("res://shots/cab_forge.gd")
const Atmos=preload("res://shots/cab_air.gd")
const MET=Forge.METAL
const RUB=Forge.SOFT
const EM=Forge.LIT
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const WELD=Color("343e46")
const DARK=Color("192128")
const VOID=Color("10161a")
const SIGNAL=Color("ffc066")
const AMBER=Color("dfa459")
const STEEL=Color("667580")
const BONE=Color("d6d6bf80")
const JADE=Color("34747580")
const OAK=Color("76493740")

var _f:Forge
var light:Atmos

func _init(builder:Forge,atmos:Atmos)->void:
	_f=builder
	light=atmos

func _chair(p:Vector3,yaw:float,cushion:Color)->void:
	_f.part("餐椅 · "+("R" if p.z<-.6 else "L"))
	_f.frame(p,Basis(Y,yaw))
	var oak:=OAK
	for i in [-1.,1.]:
		_f.strip(Vector3(i*.199,.02,-.197),Vector3(i*.183,.416,-.155),.036,.036,oak,0,.004)
		_f.strip(Vector3(i*.212,.02,.207),Vector3(i*.18,.88,.263),.035,.043,oak,0,.004)
		_f.box(Vector3(i*.18,.364,0),Vector3(.021,.07,.416),oak)
	_f.box(Vector3(0,.382,.0),Vector3(.449,.069,.43),oak,.014)
	_f.pad(Vector3(0,.424,-.016),Vector3(.44,.416,.046),cushion,.067,.017,RUB,Basis(X,PI*.5))
	for i in 3:
		_f.box(Vector3(0,.583+i*.107,.219+.015*i),Vector3(.388,.068,.031),oak,.009)
	_f.box(Vector3(0,.89,.26),Vector3(.411,.096,.048),oak,.015)
	_f.frame()

func _houseplant(c:Vector3,size:float)->void:
	_f.part("窗台绿植 · %d"%roundi(c.x*100))
	var r:=size
	var end:=c+Y*r*.34
	_f.pin(c,end,r*.183,Color("8e4e37"),0,18,r*.25)
	_f.pin(end-Y*.058*r,end+Y*.024*r,r*.267,Color("ba6341"),0,18)
	_f.pin(end+Y*.024*r,end+Y*.029*r,r*.228,Color("392e22"),0,18)
	_f.pin(c,c+Y*.039*r,r*.252,Color("7c3e30"),0,18)
	# Bow the leaves over a central rib and give the reverse a darker tint.
	for i in 12:
		var rim:=Vector3(sin(i*2.398),.0,cos(i*2.398))
		var sweep:=rim.cross(Y)
		var low:=i/12.
		var stem:=end+r*(Y*(.61-.56*low)+rim*(.09+.16*low))
		_f.pin(end,stem,r*.011,Color("4f633b"),RUB,5,.002,false)
		var old:Vector3=stem
		var width:=r*_f.rand(.092,.155)
		var leaf:=Color("739342").lerp(Color("1c5346"),_f.rand(.0,.88))
		var last:=r*.013
		for j in range(1,6):
			var u:=j/5.
			var drop:=.13*low*u*u
			var p:=stem+r*(Y*(.333*u*(1.-low)+.123*sin(PI*u)-drop)+rim*(.266+.115*low)*u)
			var span:float=width*pow(maxf(.001,sin(PI*u)),.64)
			for sign_x in [-1.,1.]:
				var edge:Vector3=sweep*sign_x+Y*.173
				var a:=old+edge*last
				var b:=p+edge*span
				var up:=(old-p).cross(sweep).normalized()
				if up.y<.0:up=-up
				var tint:=leaf if sign_x>0. else leaf.darkened(.19)
				_f.patch(old,p,b,a,up,tint,RUB)
				_f.patch(old,p,b,a,-up,tint.darkened(.25),RUB)
			old=p
			last=span

func _cup(c:Vector3,color:Color,yaw:float)->void:
	_f.part("杯 · "+("R" if c.x>0 else "L"))
	_f.frame(c,Basis(Y,yaw))
	var tint:=Color(color,.5)
	var foot:=Color("8f664580")
	_f.turn(Vector3.ZERO,Y,[Vector2(.0,.0),Vector2(.038,.0),Vector2(.039,.004),Vector2(.041,.009),Vector2(.043,.041),Vector2(.047,.081),Vector2(.048,.096),Vector2(.046,.098),Vector2(.044,.097),Vector2(.043,.067)],tint,0,26)
	_f.turn(Vector3.ZERO,Y,[Vector2(.038,.001),Vector2(.0413,.008),Vector2(.042,.019)],foot,0,26)
	_f.turn(Vector3.ZERO,Y,[Vector2(.0469,.081),Vector2(.0476,.083),Vector2(.0477,.086)],JADE,0,26)
	_f.turn(Vector3.ZERO,Y,[Vector2(.0479,.092),Vector2(.0485,.096),Vector2(.046,.099),Vector2(.0436,.097),Vector2(.0437,.094)],JADE,0,26)
	_f.pin(Y*.076,Y*.079,.0438,Color("4b221280"),0,26)
	_f.hose([Vector3(.041,.079,0),Vector3(.063,.082,0),Vector3(.076,.074,0),Vector3(.078,.058,0),Vector3(.069,.04,0),Vector3(.041,.022,0)],.0064,tint,0,8)
	# A small porcelain motif repeated in relief on both cups.
	for i in 11:
		var angle:=i*TAU/11.
		var direction:=Vector3(sin(angle),.0,-cos(angle))
		var p:=direction*.0439+Y*.063
		_f.pin(p,p+direction*.0007,.0042,Color("b35c3a"),0,7)
	_f.frame()

func _dinnerware(c:Vector3,rot:float)->void:
	_f.part("碗 · "+("R" if c.x>0 else "L"))
	_f.frame(c,Basis(Y,rot))
	# Separate throwing foot, glaze, flared rim, and dipping line. The
	# inside of the bowl comes back down to the surface of the broth.
	_f.turn(Vector3.ZERO,Y,[Vector2(0.,0.),Vector2(.039,0.),Vector2(.041,.012),Vector2(.055,.018),Vector2(.077,.038),Vector2(.089,.055),Vector2(.092,.067),Vector2(.089,.071),Vector2(.086,.068),Vector2(.081,.05)],BONE,0,32)
	_f.turn(Vector3.ZERO,Y,[Vector2(.0397,.0),Vector2(.0415,.011),Vector2(.056,.018),Vector2(.068,.029)],JADE,0,32)
	_f.turn(Vector3.ZERO,Y,[Vector2(.088,.053),Vector2(.09,.055),Vector2(.0905,.058)],JADE,0,32)
	_f.turn(Vector3.ZERO,Y,[Vector2(.0919,.064),Vector2(.0925,.068),Vector2(.0904,.071),Vector2(.0873,.071),Vector2(.086,.067)],JADE,0,32)
	_f.pin(Y*.052,Y*.056,.083,Color("9e553480"),0,32)
	_f.part("番茄鸡蛋面 · "+("R" if c.x>0 else "L"))
	for i in 4:
		var strand:=[]
		for j in 21:
			var angle:=i*.84+j*.248
			var r:=.043+i*.0086+.004*sin(angle*5.)
			strand.append(Vector3(r*cos(angle),.055+.0028*sin(angle*4.1+1.4*i),r*sin(angle)))
		_f.cable(strand,.0024,Color("edd29680"),0,5)
	var egg:=Vector3(.022,.053,-.013)
	_f.turn(egg,Y,[Vector2(.031,.0),Vector2(.028,.006),Vector2(.016,.009),Vector2(.0,.009)],Color("f6e7c780"),0,23)
	_f.turn(egg+X*.003,Y,[Vector2(.016,.008),Vector2(.014,.011),Vector2(.009,.013),Vector2(.0,.014)],Color("ffad3180"),0,17)
	for i in 16:
		var a:=_f.rand(1.,4.34)
		var offset:=Vector3(cos(a),0,sin(a))*_f.rand(.014,.066)
		var d:=offset+Y*.056
		var grade:=_f.rand(.32,.89)
		if i<5:
			_f.turn(d,Y,[Vector2(.015,0.),Vector2(.012,.004),Vector2(.008,.009),Vector2(.0,.011)],Color("e04d2580").darkened(.26*grade),0,8)
		else:
			_f.pin(d,d+Y*.007+X*.004,.0046,Color("7f9d3980"),0,7,.0039)
	_f.part("筷子 · "+("R" if c.x>0 else "L"))
	_f.pad(Vector3(.125,.009,-.048),Vector3(.051,.023,.016),BONE,.009,.005,0,Basis(X,PI*.5))
	for j in [-1.,1.]:
		var x:float=.124+j*.006
		var a:=Vector3(x,.025,-.109)
		var b:=Vector3(x+.024,.0046,.115)
		_f.pin(a,b,.0025,Color("50281a40"),0,9,.0042)
		_f.pin(a.lerp(b,.75),b,.0042,Color("88342980"),0,9,.0047)
		for band in [.78,.81,.968]:_f.pin(a.lerp(b,band),a.lerp(b,band+.012),.0048,AMBER,MET,9)
	_f.frame()

func _mandarins()->void:
	_f.part("果盘")
	var p:=Vector3(.688,.74,-.814)
	_f.turn(p,Y,[Vector2(0.,0.),Vector2(.073,.0),Vector2(.109,.014),Vector2(.121,.028),Vector2(.12,.034),Vector2(.114,.035),Vector2(.105,.023),Vector2(.074,.012),Vector2(0.,.012)],BONE,0,25)
	for i in 3:
		var v:=Vector3(cos(2.*i),.0,sin(2.*i))
		var at:=p+v*.046+Y*.014
		var orange:=Color("de713180").lerp(Color("fdad3880"),i*.36)
		_f.turn(at,Y,[Vector2(.013,0.),Vector2(.029,.006),Vector2(.038,.021),Vector2(.04,.036),Vector2(.033,.052),Vector2(.021,.061),Vector2(.011,.062),Vector2(.0,.059)],orange,0,15)
		_f.pin(at+Y*.059,at+Y*.067+v*.004,.004,Color("4b7029"))
		if i!=0:
			var bud:=at+Y*.064
			var ext:=bud+v*.052+Y*.017
			var edge:=v.cross(Y)*.013
			_f.patch(bud,bud.lerp(ext,.42)+edge,ext,bud.lerp(ext,.74)-edge,Y,Color("506e3a"))

func kitchen()->void:
	_f.part("厨房 · 瓷砖")
	_f.frame(Vector3(2.334,0,-.83),Basis(Y,PI*.5))
	var tile:=Color("aab3a0")
	var side:=Color("526963")
	_f.box(Vector3(0,1.31,.15),Vector3(3.36,2.67,.09),Color("384241"))
	for i in 13:
		for j in 5:
			_f.box(Vector3(-1.37+i*.219+j%2*.109,.938+j*.109,.095),Vector3(.216,.106,.027),tile.lerp(side,_f.rand(.17,.41)),.002)
	_f.box(Vector3(.0,.415,-.087),Vector3(2.96,.84,.477),side,.017)
	_f.part("厨房 · 柜门")
	_f.box(Vector3(.0,.846,-.073),Vector3(3.06,.064,.496),Color("afa08a"),.009,MET)
	for i in 5:
		var x:=-1.24+.526*i
		_f.box(Vector3(x,.51,-.343),Vector3(.507,.576,.052),side.lightened(.087),.012)
		_f.box(Vector3(x,.491,-.373),Vector3(.455,.498,.015),side,.003)
		_f.box(Vector3(x,.722,-.393),Vector3(.186,.024,.036),Color("3d352d"),.007,MET)
		_f.box(Vector3(x,1.946,.006),Vector3(.509,.625,.205),OAK,.007)
		_f.box(Vector3(x,1.948,-.096),Vector3(.418,.552,.017),Color("59403640"),.007)
		_f.box(Vector3(x-.149,1.74,-.128),Vector3(.019,.097,.05),Color("b29873"),.007,MET)
	_f.part("厨房 · 壁架")
	_f.box(Vector3(.0,1.59,-.035),Vector3(2.86,.078,.311),OAK,.009)
	_f.box(Vector3(-.04,1.541,-.077),Vector3(1.84,.017,.061),Color("ffbf69"),0,EM)
	_f.box(Vector3(-.42,1.31,-.122),Vector3(1.127,.035,.316),OAK,.006)
	_f.part("调料罐")
	for j in 4:
		var x:=-.466+j*.132
		var color:Color=[Color("843f2a"),tile,Color("c4a375"),Color("648676")][j]
		var jar:=Vector3(x,1.327,-.174)
		_f.turn(jar,Y,[Vector2(.039,0),Vector2(.052,.01),Vector2(.052,.095),Vector2(.041,.11),Vector2(.041,.121)],Color(color,.5),0,11)
		_f.pin(jar+Y*.118,jar+Y*.139,.047,DARK,0,11)
		_f.pad(jar+Vector3(0,.056,-.052),Vector3(.051,.034,.003),BONE,.008,.001)
		_f.box(jar+Vector3(0,.056,-.054),Vector3(.037,.008,.001),OAK)
	_f.part("汤勺与砧板")
	_f.pin(Vector3(.149,1.297,-.11),Vector3(.897,1.297,-.11),.009,STEEL)
	for j in 3:
		var x:=.583+j*.103
		_f.hose([Vector3(x,1.061,-.16),Vector3(x,1.244,-.13),Vector3(x,1.304,-.127),Vector3(x,1.312,-.106),Vector3(x,1.287,-.093)],.007,WELD,MET)
		_f.pin(Vector3(x,1.153,-.145),Vector3(x,1.261,-.139),.011,Color("a9804a40"))
		if j==1:
			_f.pad(Vector3(x,1.036,-.157),Vector3(.067,.094,.014),STEEL,.019,.005,MET)
		else:
			_f.turn(Vector3(x,1.04,-.163),-Z,[Vector2(.0,-.009),Vector2(.041,.012),Vector2(.044,.027),Vector2(.038,.022),Vector2(.0,-.002)],STEEL,MET,12)
	_f.pad(Vector3(-.483,1.06,.016),Vector3(.237,.386,.026),Color("ae815540"),.04,.006,0,Basis(X,.139))
	_f.pin(Vector3(-.48,1.171,.0),Vector3(-.481,1.172,.047),.025,OAK,0,11)
	_f.part("汤锅")
	var pot:=Vector3(.321,.891,-.104)
	_f.pad(pot-Y*.005,Vector3(.433,.342,.019),DARK,.03,.007,0,Basis(X,PI*.5))
	_f.turn(pot,Y,[Vector2(.11,0),Vector2(.135,.014),Vector2(.138,.113),Vector2(.146,.132)],Color("375d6580"),0,22)
	_f.turn(pot,Y,[Vector2(.143,.126),Vector2(.145,.136),Vector2(.14,.144),Vector2(.126,.146),Vector2(.09,.174),Vector2(.0,.183)],STEEL,MET,22)
	_f.pin(pot+Y*.178,pot+Y*.209,.021,DARK,0,14,.034)
	for s in [-1.,1.]:
		_f.hose([pot+Vector3(s*.126,.102,-.049),pot+Vector3(s*.19,.112,-.05),pot+Vector3(s*.199,.112,.042),pot+Vector3(s*.132,.103,.054)],.014,DARK)
	_f.part("玻璃瓶")
	for i in 3:
		var p:=Vector3(-.844+i*.087,.878,-.166)
		_f.turn(p,Y,[Vector2(.03,0.),Vector2(.034,.018),Vector2(.033,.154),Vector2(.016,.183),Vector2(.014,.265)],Color("495c3680"),0,12)
		_f.pin(p+Y*.244,p+Y*.266,.018,DARK,0,9)
		_f.pin(p+Y*.058,p+Y*.119,.0345,Color("c7b381"),0,12)
	_f.part("门套")
	for i in [-1.,1.]:
		_f.box(Vector3(i*1.006,1.317,-.828),Vector3(.116,2.65,.11),OAK,.007)
		_f.box(Vector3(i*1.57,1.31,-.768),Vector3(.974,2.63,.076),Color("76685a"))
		_f.box(Vector3(i*1.124,1.31,-.809),Vector3(.06,2.64,.049),OAK,.004)
	_f.frame()
	_houseplant(Vector3(2.065,.879,-.614),.304)
	# The task light on the cooker is on, but the caged bulb is cold.
	_f.part("旧灯泡")
	var bulb:=Vector3(1.713,1.522,-.938)
	_f.pin(bulb+Y*1.19,bulb,.008,VOID)
	_f.turn(bulb,Y,[Vector2(.026,-.022),Vector2(.037,.0),Vector2(.039,.047),Vector2(.023,.067),Vector2(.017,.104),Vector2(.0,.104)],DARK,0,16)
	_f.turn(bulb,-Y,[Vector2(.017,.015),Vector2(.018,.04),Vector2(.031,.061),Vector2(.044,.089),Vector2(.045,.109),Vector2(.032,.129),Vector2(.017,.136),Vector2(.0,.139)],Color("60777c"),MET,18)
	for i in 8:
		var spoke:=Vector3(cos(i*PI/4.),0,sin(i*PI/4.))
		_f.cable([bulb+spoke*.022,bulb+spoke*.1-Y*.059,bulb+spoke*.105-Y*.108,bulb+spoke*.048-Y*.178],.003,DARK)
	_f.turn(bulb,Y,[Vector2(.048,-.185),Vector2(.047,-.174)],WELD,MET)
	_f.turn(bulb,Y,[Vector2(.103,-.072),Vector2(.102,-.065)],WELD,MET)
	light.corona(Vector3(1.96,1.53,-.764),Vector2(1.4,.42),Color("fbc17b"),.34)

func _picture()->void:
	# A four-color landscape of the same ferry crossing seen in the menu.
	_f.part("墙面与挂画")
	_f.box(Vector3(.0,1.28,-3.),Vector3(5.1,2.64,.1),Color("7d7162"))
	_f.box(Vector3(.15,1.265,-2.915),Vector3(1.73,1.08,.056),Color("3a332940"),.01)
	_f.box(Vector3(.15,1.265,-2.875),Vector3(1.66,1.02,.026),Color("d0b594"))
	_f.box(Vector3(.15,1.265,-2.852),Vector3(1.518,.879,.022),Color("99a295"))
	_f.pin(Vector3(.373,1.464,-2.837),Vector3(.373,1.464,-2.834),.123,Color("d87245"),0,32)
	for j in 4:
		var old:=Vector3.ZERO
		var col:Color=[Color("769092"),Color("506d73"),Color("3c5a66"),Color("253e48")][j]
		for i in 32:
			var x:=-.605+i*.0487
			var y:=1.336-j*.09+(.127-.023*j)*sin(x*4.6+2.*j)+.061*cos(x*13.+j)+.018*sin(i*2.8)
			var p:=Vector3(x,y,-2.831+j*.007)
			if i>0:_f.patch(Vector3(old.x,.835,p.z),old,p,Vector3(p.x,.835,p.z),Z,col)
			old=p
	for i in 3:
		var p:=Vector3(.528+i*.08,1.552+.027*sin(i*4.12),-2.798)
		_f.strip(p,p+Vector3(-.021,.019,0),.007,.006,DARK)
		_f.strip(p,p+Vector3(.026,.014,0),.007,.006,DARK)
	_f.part("书橱")
	_f.box(Vector3(1.51,1.03,-2.897),Vector3(.893,2.06,.111),Color("49312540"),.014)
	for x in [1.072,1.948]:_f.box(Vector3(x,1.031,-2.762),Vector3(.052,2.069,.348),OAK,.01)
	for i in 5:
		var bottom:=.374*i+.25
		_f.box(Vector3(1.51,bottom,-2.707),Vector3(.84,.035,.345),OAK,.004)
		for j in (3 if i==3 else 12):
			var span:=_f.rand(.185,.309)
			var col:Color=[Color("644736"),Color("657065"),Color("903d31"),Color("c5aa8c"),Color("32414a")][(i*8+j)%5]
			var spine:=Vector3(1.15+j*.064,bottom+.017+span*.5,-2.614+_f.rand(-.023,.027))
			_f.box(spine,Vector3(.061,span,.136),col)
			for sign_y in [-1.,1.]:_f.box(spine+Vector3(0,sign_y*(span*.5-.032),.069),Vector3(.058,.009,.003),Color("be985b"))
			_f.box(spine+Z*.069,Vector3(.026,.059,.003),col.lightened(.37))
	_f.part("座钟")
	var center:=Vector3(1.428,1.533,-2.578)
	_f.pin(center-Z*.046,center+Z*.046,.113,AMBER,MET,23)
	_f.pin(center+Z*.044,center+Z*.051,.099,BONE,0,23)
	for j in 12:
		var direction:=Vector3(cos(PI*j/6.),sin(PI*j/6.),.0)
		var p:=center+Z*.053
		_f.strip(p+direction*.074,p+direction*.093,.006,.004,WELD)
	_f.strip(center+Z*.054,center+Vector3(-.054,-.016,.054),.009,.004,WELD)
	_f.strip(center+Z*.057,center+Vector3(-.017,.079,.057),.006,.004,WELD)
	for side in [-1.,1.]:
		_f.strip(center+X*side*.043,center+Vector3(side*.083,-.146,.004),.022,.026,WELD)
	_f.part("收音机")
	_f.pad(Vector3(-.949,.837,1.30),Vector3(.313,.262,.16),OAK,.03,.009)
	_f.pin(Vector3(-1.,.833,1.23),Vector3(-1.,.833,1.201),.093,DARK,0,23)
	_f.turn(Vector3(-1.,.833,1.2),-Z,[Vector2(.087,0.),Vector2(.088,.007),Vector2(.082,.007)],AMBER,MET,22)
	for j in range(-5,6):
		var len_y:=.15*sqrt(1.-j*j*.03)
		_f.box(Vector3(-1.+j*.014,.833,1.191),Vector3(.006,len_y,.006),WELD)
	_f.box(Vector3(-.86,.901,1.211),Vector3(.073,.028,.01),SIGNAL,0,EM)
	for j in 2:
		var p:=Vector3(-.86,.775+.061*j,1.22)
		_f.pin(p,p-Z*.034,.023,STEEL,MET,15)
	_f.pin(Vector3(-1.054,.964,1.28),Vector3(-1.266,1.22,1.283),.004,STEEL)

func decorate()->void:
	var cypress:=OAK
	# Mixed warm and cold panes. Split sash and the brass roller blind cord.
	_f.part("木地板")
	_f.box(Vector3(0,-.069,-1.2),Vector3(6.8,.135,6.0),Color("9a7555"))
	for i in 23:_f.box(Vector3(-3.+i*.261,.001,-1.2),Vector3(.004,.002,6.),Color("624b3b"))
	_f.part("窗框")
	_f.box(Vector3(0,.286,1.48),Vector3(6.,.572,.12),Color("988879"))
	_f.box(Vector3(0,.64,1.468),Vector3(5.92,.128,.28),cypress,.013)
	_f.box(Vector3(0,2.45,1.48),Vector3(6.,.34,.12),Color("9f9685"))
	for i in range(-2,3):
		_f.box(Vector3(.93*i+.35,1.5,1.507),Vector3(.055,1.9,.069),WELD,.003,MET)
		_f.box(Vector3(.93*i+.32,1.5,1.50),Vector3(.008,1.9,.097),STEEL,.002,MET)
	_f.box(Vector3(.0,1.813,1.52),Vector3(5.84,.042,.071),WELD,.007,MET)
	_f.part("百叶帘")
	for i in 9:
		_f.box(Vector3(0.,2.36-i*.054,1.41),Vector3(5.76,.022,.073),Color("9f9d84"),0,0,Basis(X,.42))
	for i in [-1.,1.]:
		_f.pin(Vector3(i*.71,2.3,1.35),Vector3(i*.71,1.14,1.35),.003,Color("ccb799"),RUB,5)
		_f.pin(Vector3(i*.71,1.14,1.35),Vector3(i*.71,1.09,1.35),.009,Color("c6824d"),0,8)
		_f.box(Vector3(i*2.33,1.28,1.43),Vector3(1.21,2.64,.13),Color("9e896c"))
		_f.box(Vector3(i*2.56,1.29,-1.13),Vector3(.09,2.65,5.37),Color("786858"))
	_f.part("窗外灯火")
	var glints:=[]
	for i in 61:
		var p:=Vector3(_f.rand(-1.85,2.784),_f.rand(.645,2.026),_f.rand(2.72,4.71))
		var hue:=Color("ffad57") if i%4!=1 else Color("8dc7e8")
		var size:=_f.rand(.071,.192)
		glints.append([p,Vector2(size,size*1.09),Color(hue,_f.rand(.23,.74))])
		if i%15==0:light.corona(p-Z*.044,Vector2(.469,.461),hue,.59,_f.rand(.643,1.83))
	light.highlights(glints)
	_picture()
	_houseplant(Vector3(1.083,.704,1.358),.441)
	_houseplant(Vector3(-1.254,.704,1.275),.351)
	_houseplant(Vector3(1.413,.705,1.276),.267)
	# Two half-finished bowls. Leave the second chair in frame after the cut.
	_chair(Vector3(0,-.025,0),.0,Color("9a5540"))
	_chair(Vector3(.334,.0,-1.605),PI,Color("5a6250"))
	_f.part("餐桌")
	_f.box(Vector3(.09,.687,-.812),Vector3(1.68,.078,.773),Color("5f372540"),.021)
	for i in 7:_f.box(Vector3(-.629+i*.236,.726,-.812),Vector3(.23,.012,.768),Color("83513b40").lerp(Color("513a2b40"),_f.rand(.05,.42)),.004)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:_f.box(Vector3(.086+.746*sx,.329,-.815+.307*sz),Vector3(.059,.656,.062),cypress,.005)
	_f.part("桌旗")
	_f.box(Vector3(.093,.735,-.805),Vector3(1.702,.008,.276),Color("50675c"),.003,RUB)
	for s in [-1.,1.]:
		for band in [.09,.098,.116,.127]:
			_f.box(Vector3(.093,.7397,-.805+s*band),Vector3(1.69,.001,.006 if band==.116 else .0027),Color("beac8a") if band!=.09 else Color("984831"),0,RUB)
		for i in 24:
			var p:=Vector3(.091+s*.843,.736,-.928+i*.011)
			_f.strip(p,p+Vector3(s*.035,-.019,_f.rand(-.004,.004)),.0045,.004,Color("dad2ac") if i%5 else OAK,RUB)
	_mandarins()
	_dinnerware(Vector3(.018,.733,-.562),.045)
	light.steam(Vector3(.018,.789,-.562))
	light.steam(Vector3(.302,.789,-1.067),2.81)
	_dinnerware(Vector3(.302,.733,-1.067),PI-.094)
	_cup(Vector3(.299,.733,-.586),Color("dac9a6"),-.38)
	_cup(Vector3(-.185,.733,-1.019),Color("91b7b1"),PI-.048)
	# Warm pool near her shoulder. Wired shade, enamel dome, hot filament.
	_f.part("餐厅吊灯")
	var base:=Vector3(-.669,1.659,.633)
	_f.pin(base+Y*.069,base+Y*1.07,.006,VOID,RUB,8)
	_f.turn(base,Y,[Vector2(.034,.067),Vector2(.034,.142),Vector2(.029,.168),Vector2(.016,.169),Vector2(.013,.194),Vector2(.0,.194)],AMBER,MET,17)
	_f.turn(base,Y,[Vector2(.186,-.043),Vector2(.191,-.037),Vector2(.184,-.025),Vector2(.163,-.011),Vector2(.121,.04),Vector2(.087,.069),Vector2(.044,.086),Vector2(.028,.087)],Color("943f2680"),0,31)
	_f.pin(base-Y*.037,base-Y*.043,.184,Color("ffc979"),EM,31)
	_f.turn(base,-Y,[Vector2(.057,.043),Vector2(.051,.074),Vector2(.032,.095),Vector2(.0,.104)],Color("ffdc99"),EM,19)
	light.corona(base-Y*.086-Z*.079,Vector2(1.063,.954),Color("ffad59"),1.19)

# Two paper ferries left on the sill. Their halves are folded from contrasting
# paper, so they still read as a pair behind the empty chair on the last cut.
func _paper_ferry(p:Vector3,length:float,yaw:float,hue:Color)->void:
	_f.frame(p,Basis(Y,yaw))
	for side in [-1.,1.]:
		var front:Vector3=-Z*side
		var keel:=front*.102*length
		var rim:Vector3=front*.19*length+Y*.143*length
		var tip:Vector3=Y*.341*length
		for end in [-1.,1.]:
			var bow:Vector3=(X*end*.5+Y*.283)*length
			_f.patch(keel,keel+X*end*.273*length,bow,rim,(front+Y*.23).normalized(),hue if end>0 else hue.darkened(.19))
			_f.patch(rim,bow,X*end*.18*length+Y*.15*length,tip,(front+Y).normalized(),hue.lightened(.36))
	_f.frame()

func keepsakes()->void:
	_paper_ferry(Vector3(-.256,.704,1.399),.247,.17,Color("f2ac63"))
	_paper_ferry(Vector3(-.489,.704,1.401),.196,-.21,Color("94c8c7"))
	# Taped ferry photographs on the narrow kitchen partition. Match the
	# sun and mountains in the framed print on the opposite wall.
	for n in 2:
		var paper:=Color("e9d5ad")
		var scene:=Vector3(1.525,1.298-.245*n,.834-.133*n)
		_f.frame(scene,Basis(Y,PI*.5)*Basis(Z,-.106+.235*n))
		_f.box(Vector3.ZERO,Vector3(.197,.218,.005),paper)
		_f.box(-Z*.004+Y*.013,Vector3(.173,.166,.003),Color("71a4ad") if n==0 else Color("e59966"))
		_f.pin(Vector3(.035,.05,-.005),Vector3(.035,.05,-.008),.031,Color("ffb86e") if n==0 else paper,0,13)
		var hills:=Color("395963")
		if n==0:
			_f.patch(Vector3(-.086,-.007,-.009),Vector3(-.039,.056,-.009),Vector3(.061,-.03,-.009),Vector3(-.086,-.03,-.009),-Z,hills)
		else:
			_f.box(Vector3(-.036,.018,-.008),Vector3(.026,.082,.003),hills)
			_f.box(Vector3(-.036,.059,-.009),Vector3(.039,.015,.003),paper)
			_f.box(Vector3(-.036,.072,-.009),Vector3(.046,.012,.003),hills)
		_f.box(Vector3(.0,-.044,-.009),Vector3(.173,.051,.003),hills.lightened(.14))
		_f.box(Vector3(.027,-.035,-.011),Vector3(.069,.012,.002),paper)
		_f.box(Vector3(.031,-.024,-.011),Vector3(.037,.011,.002),paper)
		_f.box(Vector3(.0,.107,-.008),Vector3(.081,.032,.004),Color("bc955e"),0,0,Basis(Z,.14))
	_f.frame()
