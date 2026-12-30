## Three sets: rain at a loading dock, apartment 502, the trailer-mounted rig.
## All positions are in metres; +Z is the wall behind the subject in each set.
extends RefCounted

const Builder=preload("res://shots/cab_forge.gd")
const Atmos=preload("res://shots/cab_air.gd")
const MET=Builder.METAL
const RUB=Builder.SOFT
const EM=Builder.LIT
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const STEEL=Color("667580")
const WELD=Color("343e46")
const DARK=Color("192128")
const VOID=Color("10161a")
const SIGNAL=Color("ffc066")
const AMBER=Color("dfa459")
const DIAL=Color("8bd5c7")
const RUBBER=Color("222a30")
const PEARL=Color("dae4e7")

var light:Atmos
var env:Environment
var _f:Builder
var _host:Node3D
var _gauge:MeshInstance3D
var _sweep:SpotLight3D
var _screens:Array[ShaderMaterial]=[]
var _overhead:Array[MeshInstance3D]=[]

func _init(host:Node3D,group:String,quality:int,reduced:bool,bake:MeshLibrary=null)->void:
	_host=host
	var tag:="wake" if group=="repeat" else group
	var path:="res://shots/cab_"+tag+".res"
	var cache:MeshLibrary=bake
	if cache==null and ResourceLoader.exists(path):cache=load(path)
	_f=Builder.new(_host,quality,cache,bake!=null)
	light=Atmos.new(_host,quality,reduced)
	match group:
		"title":_dock()
		"home":_apartment()
		_:_rig()

func tick(t:float,look_up:=false)->void:
	light.tick(t)
	for flare in _overhead:flare.visible=look_up
	var sec:=t if not light.lower else 0.
	if _gauge:_gauge.position.x=.503-.663*fposmod(sec*.26,1.)
	for panel in _screens:panel.set_shader_parameter("sec",sec)
	if _sweep:_sweep.light_energy=.59+sin(sec*.89)*.081

func _i_beam(at:Vector3,h:float,w:float,paint:Color)->void:
	_f.box(at,Vector3(w*.23,h,w),paint.darkened(.12),.0,MET)
	for a in [-1.,1.]:
		_f.box(at+Z*w*.41*a,Vector3(w,h,w*.16),paint,.0,MET)

func _tread(cx:Vector3,n:int,length:float,space:float)->void:
	for i in n:
		_f.box(cx+X*i*space,Vector3(space*.49,length,.009),AMBER.darkened(.2),0,0,Basis(Z,-.56))

func _skyline(z:float,lo:float,hi:float,reach:float,lit:bool)->void:
	_f.part("天际线 · %d"%int(z))
	var x:=-reach
	var step:=1.4 if lit else 3.6
	while x<reach:
		var w:=_f.rand(.72,1.4)*step
		var top:=_f.rand(lo,hi)
		var shade:=Color("202c35").lerp(Color("0b131c"),_f.rand(.2,.86)) if lit else Color("415562").lerp(Color("658796"),_f.rand(.25,.84))
		var c:=Vector3(x,(top-7.)*.5,z)
		_f.box(c,Vector3(w,top+7.,.41),shade,0,EM)
		if _f.rand(0,1)>.46:_f.box(Vector3(x,top+.25,z),Vector3(.052,.58,.052),shade,0,EM)
		if lit:
			var count:=floori(w/.235)
			for j in range(count):
				for y in range(3):
					if _f.rand(0.,1.)>.25:continue
					var col:=Color("ffb260") if _f.rand(.0,1.)<.28 else Color("b0d4e8")
					_f.box(Vector3(x-w*.35+j*.211,top-.4-y*.64,z-.225),Vector3(.118,.21,.012),col.darkened(_f.rand(.1,.66)),0,EM)
		x+=w+_f.rand(.08,.4)

func _crane(base:Vector3,w:float,color:Color,builder:Builder=null)->void:
	var f:=builder if builder else _f
	f.part("塔吊 · "+("R" if base.x>0 else "L"))
	f.frame(base)
	for s in [-1.,1.]:
		f.strip(Vector3(s*w*.55,-4.,0),Vector3(s*w*.16,1.94,0),.23,.37,color,EM)
		f.strip(Vector3(s*w*.27,2.,0),Vector3(0,4.812,0),.11,.24,color,EM)
	f.box(Vector3(0,1.97,0),Vector3(w*.79,.21,.58),color,0,EM)
	f.box(Vector3(w*.39,2.84,0),Vector3(w*2.24,.157,.52),color,0,EM)
	f.box(Vector3(w*.39,3.18,0),Vector3(w*2.24,.068,.41),color,0,EM)
	var pitch:=w*2.21/23.
	for i in 23:
		var x:=-w*.71+i*pitch
		var y:=.153 if i%2 else -.153
		f.strip(Vector3(x,3.+y,0),Vector3(x+pitch,3.-y,0),.03,.12,color,EM)
	f.box(Vector3(-w*.53,2.54,0),Vector3(w*.32,.75,.78),color,0,EM)
	f.box(Vector3(-.36,3.35,0),Vector3(.72,.56,.71),color,0,EM)
	f.box(Vector3(-.39,3.39,-.37),Vector3(.55,.14,.012),AMBER.darkened(.3),0,EM)
	for arm in [-.69,.74,1.45]:
		f.strip(Vector3(0,4.85,0),Vector3(w*arm,3.19,0),.037,.07,color,EM)
	for arm in [.91,1.]:
		f.strip(Vector3(w*arm,2.7,0),Vector3(w*arm,.74,0),.023,.2,color,EM)
	f.box(Vector3(w*.955,.69,0),Vector3(w*.28,.19,.31),color,0,EM)
	f.box(Vector3(.0,4.91,0),Vector3(.097,.1,.11),Color("ff7652"),0,EM)
	f.frame()

func _dock()->void:
	# The near rollers frame the menu. The suspended load cuts into a band
	# of sodium mist between the muzzle and the blue shoulder light.
	env=light.env(Color("3b5867"),Color("7eacc1"),.212,Color("2d5767"),.022)
	_skyline(44.,2.,5.37,24.,false)
	_skyline(23.,.36,2.94,12.,true)
	_crane(Vector3(-3.86,.13,16.),4.65,Color("0b1920"))
	_crane(Vector3(2.56,.151,19.2),3.43,Color("0f1b24"))
	_f.part("高架栈桥")
	var haze:=Color("1f3644")
	for side in [-1.,1.]:
		var x:float=side*3.14
		_f.strip(Vector3(x*1.27,-1.5,29.),Vector3(x,7.97,29.),.274,.436,haze,EM)
		_f.box(Vector3(x,7.98,29.),Vector3(.09,.113,.11),Color("fc7950"),0,EM)
	for i in 13:
		var x:=-5.1+i*.863
		_f.strip(Vector3(x,2.11,29.),Vector3(3.14*signf(x),7.64,29.),.029,.05,haze,EM)
	_f.box(Vector3(.0,2.04,29.),Vector3(24.,.28,.63),haze,0,EM)
	_f.build("Fog line",null,false)
	light.puddles(Vector3(1.,-.022,7.5),Vector2(21.,32.))
	_f.part("栈桥栏杆")
	for y in [.516,1.036]:
		_f.pin(Vector3(-5.,y,6.3),Vector3(6.,y,6.3),.027,WELD)
	for i in 8:
		var c:=Vector3(-5.2+i*1.53,.0,6.3)
		_f.pin(c,c+Y*1.066,.029,WELD)
		_f.pin(c+Y*.74,c+Y*.897,.032,AMBER)
	_f.part("航标")
	var glints:=[]
	for i in 48:
		var z:=_f.rand(6.8,14.7)
		var p:=Vector3(_f.rand(-3.12,4.28),_f.rand(.82,2.11),z)
		var warm:=i%4!=1
		var tint:=Color("ffb16a") if warm else Color("a3e2fb")
		var r:=_f.rand(.13,.47)
		glints.append([p,Vector2(r,r*1.08),Color(tint,_f.rand(.193,.771))])
		if i%7==1:
			_f.pin(Vector3(p.x,0.,p.z),p,.014,DARK)
			_f.box(p,Vector3(.13,.04,.09),tint,0,EM)
	for c in [Vector3(2.56,5.06,19.1),Vector3(-3.86,5.03,15.88)]:
		glints.append([c,Vector2(.46,.46),Color("ff583db1")])
	_f.part("缆绳")
	for j in 2:
		var line:=[]
		for i in 15:
			var u:=i/14.
			line.append(Vector3(-2.4+5.54*u,3.02-(.39+j*.126)*sin(u*PI)+u*1.668,7.75+j*.212))
		_f.cable(line,.009 if j==1 else .018,DARK)
	# Chain guides, sector tracks, door and intake grilles.
	for s in [-1,1]:
		_f.part("液压导轨 · "+("R" if s>0. else "L"))
		var dx:=float(s)*1.423+.04
		_i_beam(Vector3(dx,1.75,2.8),3.5,.29,STEEL)
		_f.box(Vector3(dx,1.84,2.484),Vector3(.088,3.48,.17),WELD,.018,MET)
		_f.pad(Vector3(dx,1.6,2.4),Vector3(.205,.32,.056),DARK,.027,.011)
		_f.pin(Vector3(dx+.11,1.22,2.68),Vector3(dx+.11,3.07,2.68),.036,WELD,MET)
		for i in 9:
			_f.box(Vector3(dx,.944+.146*i,2.366),Vector3(.104,.066,.011),AMBER.darkened(.59),0,0,Basis(Z,-.44))
		_f.box(Vector3(dx+.84*s,1.65,2.96),Vector3(1.6,3.3,.124),DARK)
		for i in 12:
			_f.box(Vector3(dx+s*(.28+.206*i),1.42,2.798),Vector3(.124,3.1,.148),WELD,.008,MET)
	_f.part("防火门")
	_f.box(Vector3(.0,2.94,2.83),Vector3(3.9,.61,.42),DARK,.02)
	for i in 3:_f.box(Vector3(.0,2.69+i*.16,2.566),Vector3(3.9,.108,.073),WELD)
	for h in [1.11,2.41]:
		_f.box(Vector3(2.98,h,2.685),Vector3(3.19,.124,.09),WELD)
	_tread(Vector3(.0,2.75,2.5),8,.114,.105)
	_f.hose([Vector3(1.29,3.,2.1),Vector3(.91,2.73,2.23),Vector3(.52,2.61,2.49),Vector3(.21,2.55,2.56),Vector3(-.14,2.54,2.64),Vector3(-.58,2.62,2.8),Vector3(-1.,2.81,2.89)],.012,DARK)
	_f.part("卷扬机")
	_f.pad(Vector3(2.09,1.72,2.426),Vector3(.81,.78,.232),RUBBER,.063,.021)
	for i in 8:_f.box(Vector3(2.10,1.45+.046*i,2.302),Vector3(.67,.024,.038),WELD)
	_f.box(Vector3(2.08,1.95,2.29),Vector3(.44,.014,.01),Color("365163"),0,EM)
	_f.part("钠灯")
	_f.pad(Vector3(1.277,.988,2.51),Vector3(.144,.957,.14),DARK,.054,.024)
	_f.pad(Vector3(1.277,.984,2.432),Vector3(.067,.822,.032),Color("d18545"),.033,.011,EM)
	for i in 7:_f.box(Vector3(1.277,.652+i*.115,2.403),Vector3(.116,.022,.042),WELD,.004,MET)
	light.corona(Vector3(1.277,.962,2.388),Vector2(.91,2.67),Color("ff7527"),.894,1.61)
	_f.hose([Vector3(1.317,1.442,2.39),Vector3(1.321,2.38,2.48),Vector3(1.04,2.59,2.52),Vector3(1.0,2.73,2.5)],.012,DARK)
	_f.part("泊位灯带")
	for i in 11:
		var p:=Vector3(1.31-i*.21,1.17,4.94)
		_f.box(p,Vector3(.041,.032,.033),Color("e4894a"),.004,EM)
		glints.append([p-Z*.031,Vector2(.15,.15),Color("ff7b3296")])
	_f.part("远端泛光")
	for i in 3:
		var p:=Vector3(-.566+float(i)*.12,1.939,3.38)
		_f.box(p+Z*.09,Vector3(.114,.133,.14),WELD)
		_f.pin(p,p-Z*.051,.034,Color("88c0d2"),EM,14)
		glints.append([p-Z*.064,Vector2(.34,.34),Color("c9f8ff67")])
	_f.pin(Vector3(-.47,.0,3.61),Vector3(-.47,1.941,3.61),.026,DARK)
	light.corona(Vector3(-.468,1.913,3.2),Vector2(2.36,1.83),Color("87dcff"),.94)
	light.corona(Vector3(-.468,1.914,3.2),Vector2(3.11,.216),Color("90ebff"),.513)
	light.highlights(glints)
	light.corona(Vector3(.475,1.582,.61),Vector2(1.158,1.108),Color("eb6e28"),.65)
	light.corona(Vector3(-.19,1.707,.547),Vector2(.95,1.01),Color("429dc4"),.66)
	_f.build("Transit shed",null,false)
	light.precipitation(Vector3(.41,1.39,1.69),Vector2(3.48,4.26),true,1746)
	# Opposed practicals draw a narrow edge on hair, glass and soft armour.
	light.lamp(Vector3(-1.46,2.69,-.83),Vector3(0,1.57,0),Color("8bc5e9"),1.29,6.,52.,true)
	light.lamp(Vector3(1.24,2.09,.19),Vector3(.0,1.57,0),Color("ffbc71"),4.68,3.64)
	light.lamp(Vector3(-.981,2.298,1.039),Vector3(.0,1.4,0),Color("73d3ff"),6.46,4.31)
	light.pool(Vector3(.886,1.74,2.16),Color("ff993f"),.634,1.69)
	_sweep=light.lamp(Vector3(.341,1.879,-1.46),Vector3(.0,1.55,0),Color("bddff6"),.69,3.1)

# Re-use the title's exact gantry profile in the strip of harbour visible
# beyond the apartment. A separate batch preserves the editable mesh library.
func _quay_view()->void:
	var props:=Builder.new(_host,light.quality)
	_crane(Vector3.ZERO,4.65,Color("0a161d"),props)
	var dock:=props.build("Distant quayside",null,false)
	dock.scale=Vector3.ONE*.314
	dock.position=Vector3(2.864,.521,5.71)
	light.corona(Vector3(2.61,1.43,6.2),Vector2(5.914,2.56),Color("67acba"),.49)
	light.corona(Vector3(2.864,2.066,5.63),Vector2(.382,.372),Color("ff9254"),.59)
	light.wet_window()
	props.interior=Builder.Interior.HOME
	preload("res://shots/cab_apartment.gd").new(props,light).keepsakes()
	props.build("Ferry keepsakes",null,false)

# A flow clamp on the drip chamber, backlit by the service light between
# the racks. The clamp and its lead stay behind the helmet tray.
func _medical_rail()->void:
	var f:=Builder.new(_host,light.quality)
	f.interior=Builder.Interior.COMMAND
	var c:=Vector3(1.094,1.405,.982)
	for y in [.073,.091,.107,.192,.212]:
		var p:Vector3=c+Y*y
		f.turn(p,Y,[Vector2(.0674,0.),Vector2(.0675,.003)],Color("3d747f"),0,17)
	f.box(c+Vector3(.0,-.073,-.005),Vector3(.057,.062,.043),DARK,.006)
	f.box(c+Vector3(.0,-.071,-.028),Vector3(.044,.045,.007),STEEL,.003,MET)
	f.box(c+Vector3(.0,-.065,-.033),Vector3(.028,.009,.004),SIGNAL,.0,EM)
	f.hose([c+Vector3(.025,-.071,0),c+Vector3(.072,-.098,.0),Vector3(1.21,1.308,1.082),Vector3(1.224,1.259,1.137)],.0038,WELD,MET,5,2)
	for side in [-1.,1.]:
		var x:float=-.824 if side<0. else .765
		f.box(Vector3(x,1.36,1.326),Vector3(.034,.743,.134),WELD,.008,MET)
		f.box(Vector3(x,1.36,1.257),Vector3(.023,.689,.009),DARK,.003)
		for h in [1.100,1.577]:
			f.box(Vector3(x,h,1.251),Vector3(.013,.165,.006),Color("eaa056"),0,EM)
	# The chart's amber lamp sits on the existing trim.
	for z in [-.58,.337,1.254]:
		f.box(Vector3(1.857,2.029,z),Vector3(.046,.064,.678),DARK,.005)
		f.box(Vector3(1.827,2.029,z),Vector3(.018,.014,.59),Color("efab62"),0,EM)
	# Locking bar at the edge of the right-hand cabinet. Two slashes
	# in the same amber as the bay, kept below the chart.
	for row in 2:
		var y:=.547+row*.668
		f.box(Vector3(1.676,y,-.968),Vector3(.024,.254,.046),WELD,.004,MET)
		for j in 2:
			f.box(Vector3(1.660,y+.019*j,-.968),Vector3(.01,.011,.038),AMBER,0,0,Basis(X,-.45))
	f.build("Infusion and service rail",null,false)

# Without the separate shadow pass the compatibility renderer gives the
# key a darker response. Match the two interiors without another light.
func _key(origin:Vector3,target:Vector3,color:Color,power:float,reach:float,angle:float)->void:
	if light.quality==0:
		power*=1.96
		env.ambient_light_energy*=1.31
	light.lamp(origin,target,color,power,reach,angle,true)

func _apartment()->void:
	_f.interior=Builder.Interior.HOME
	env=light.env(Color("112631"),Color("91abc2"),.204,Color("305267"),.017)
	var apartment:=preload("res://shots/cab_apartment.gd").new(_f,light)
	apartment.kitchen()
	_skyline(12.,2.18,4.73,11.,true)
	_skyline(7.,1.14,2.04,7.,true)
	_f.build("Window lights",null,false)
	apartment.decorate()
	_f.build("Apartment 502")
	_quay_view()
	light.precipitation(Vector3(.0,1.3,1.96),Vector2(3.52,.72),true,179)
	_key(Vector3(-1.332,2.244,-.837),Vector3(0.,1.13,-.41),Color("ffdbac"),1.298,3.6,66.)
	light.lamp(Vector3(.633,1.953,1.155),Vector3(-.2,1.21,-1.04),Color("71c7ed"),3.27,4.8,54.)
	light.pool(Vector3(-.562,1.591,.594),Color("ffb16e"),.645,1.987)
	light.pool(Vector3(.371,1.464,-1.193),Color("ffca96"),.244,2.41)
	light.pool(Vector3(1.731,2.27,-1.8),Color("ffb979"),.62,2.77)
	light.lamp(Vector3(.864,1.872,-.387),Vector3(-.356,1.508,.174),Color("ffdeb3"),.451,2.54,33.)
	light.pool(Vector3(1.996,1.433,-.83),Color("ffb468"),1.39,1.55)

func _cabinet(side:float,x:float,z:float)->void:
	_f.part("器材柜 · "+("R" if side>0 else "L"))
	_f.frame(Vector3(x,0,z),Basis(Y,side*PI*.5))
	_f.box(Vector3(0,1.19,.21),Vector3(1.44,2.25,.26),WELD,.027)
	for i in 3:
		var y:=.547+i*.668
		_f.box(Vector3(.0,y,.066),Vector3(1.39,.634,.184),Color("b7c7ca"),.023)
		_f.box(Vector3(.0,y,-.034),Vector3(1.25,.545,.046),PEARL.darkened(.09),.016)
		_f.box(Vector3(.0,y+.132,-.063),Vector3(.337,.067,.016),WELD,.006)
		_f.box(Vector3(.0,y+.142,-.078),Vector3(.217,.028,.023),STEEL,.004,MET)
		for s in [-1.,1.]:
			_f.box(Vector3(.641*s,y,-.038),Vector3(.045,.219,.063),STEEL,.012,MET)
		for j in 7:
			_f.box(Vector3(-.39+.062*j,y-.129,-.059),Vector3(.035,.088,.006),WELD)
		_f.box(Vector3(.324,y-.117,-.061),Vector3(.242,.09,.015),STEEL)
		_f.box(Vector3(.227,y-.117,-.071),Vector3(.014,.054,.009),AMBER,0,EM)
	_f.frame()

func _monitor(where:Vector3,yaw:float,main:bool)->void:
	var axis:=Basis(Y,yaw)
	_f.part("心电屏外框" if main else "路线图外框")
	_f.frame(where,axis)
	_f.pad(Vector3.ZERO,Vector3(1.209,.767,.12),Color("657982"),.059,.019,MET)
	_f.pad(-Z*.037,Vector3(1.19,.743,.104),RUBBER,.05,.019,RUB)
	_f.pad(-Z*.087,Vector3(1.143,.651,.009),Color("527276"),.019,.003,MET)
	_f.box(-Z*.091,Vector3(1.128,.637,.008),Color("081720"),.003,EM)
	_f.part("按键与旋钮" if main else "航路仪")
	for s in [-1.,1.]:
		for edge in [-1.,1.]:
			var screw:=Vector3(.558*s,.343*edge,-.089)
			_f.pin(screw,screw-Z*.004,.008,STEEL,MET,10)
			_f.pin(screw-Z*.004,screw-Z*.005,.004,DARK,0,6)
	for j in 12:
		_f.box(Vector3(-.343+.016*j,.342,-.088),Vector3(.01,.022,.008),VOID,.002,RUB)
	for j in 4:
		var p:=Vector3(-.461+.052*j,-.343,-.089)
		_f.pad(p,Vector3(.039,.024,.013),STEEL,.008,.003,MET, Basis.IDENTITY,2)
		_f.box(p-Z*.007,Vector3(.019,.003,.002),DIAL if j==0 else WELD)
	var knob:=Vector3(-.512,-.343,-.089)
	_f.turn(knob,-Z,[Vector2(.021,.0),Vector2(.019,.009),Vector2(.018,.023),Vector2(.014,.026),Vector2(0.,.026)],STEEL,MET,15)
	_f.box(knob+Vector3(.0,.009,-.0264),Vector3(.002,.008,.001),SIGNAL,0,EM)
	for j in 3:_f.box(Vector3(-.491+j*.033,.342,-.091),Vector3(.023,.006,.005),DIAL if j==0 else WELD,0,EM)
	_f.pad(Vector3(.197,-.341,-.093),Vector3(.69,.011,.012),VOID,.005,.002,RUB)
	if not main:
		for i in 23:
			_f.box(Vector3(.513-i*.029,-.341,-.1),Vector3(.016,.006,.002),DIAL if i<7 else WELD,0,EM)
		_f.hose([Vector3(-.514,-.321,.027),Vector3(-.518,-.43,.043),Vector3(-.431,-.566,.063),Vector3(-.353,-.596,.156),Vector3(-.335,-.602,.218)],.008,VOID)
	else:
		_f.hose([Vector3(.378,-.321,.027),Vector3(.388,-.463,.07),Vector3(.464,-.527,.116),Vector3(.539,-.752,.192)],.012,VOID)
	_f.frame()
	# The LCD itself stays out of the static library so a single clock can
	# advance both the recorded traces and the route marker on either visit.
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shots/cab_screen.gdshader")
	material.set_shader_parameter("artwork",load("res://shots/cab_instruments.webp"))
	material.set_shader_parameter("panel",.0 if main else 1.)
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.12,.63)
	quad.material=material
	var screen:=MeshInstance3D.new()
	_host.add_child(screen)
	screen.mesh=quad
	screen.name="Recording" if main else "Route"
	screen.transform=Transform3D(axis*Basis(Y,PI),where-axis.z*.096)
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_screens.append(material)

func _couch()->void:
	if not _f.has_meshes():preload("res://shots/cab_chair.gd").new(_f)
	_f.build("Chair and restraint")

func _ceiling()->void:
	_f.part("顶灯 · 导轨")
	var flat:=Basis(X,PI*.5)
	for side in [-1.,1.]:
		var s:float=side
		var rail:=Vector3(s*.554,2.441,-.305)
		_f.box(rail,Vector3(.107,.114,3.95),WELD,.012,MET)
		_f.box(rail-Y*.057,Vector3(.056,.018,3.9),VOID,.005,RUB)
		_f.box(rail-Y*.061,Vector3(.026,.021,3.89),STEEL,.007,MET)
		for t in [-1.,1.]:
			var p:Vector3=rail+Z*.366*t
			_f.pad(p-Y*.057,Vector3(.161,.208,.074),STEEL,.026,.011,MET,flat)
			_f.box(p-Y*.091,Vector3(.138,.089,.023),DARK,.006,RUB)
			_f.box(p-Y*.129,Vector3(.073,.021,.005),AMBER,0,EM)
			_f.strip(p-Y*.042,p-Y*.038-X*.201*s,.071,.052,STEEL,MET,.007)
		for j in 14:
			var mark:=rail-Y*.018+X*.109*s-Z*.631+Z*.096*j
			_f.box(mark,Vector3(.073 if j%4==1 else .036,.149,.011),STEEL)
		for j in 3:
			var strip:=Vector3(s*.881,2.428,.941-1.257*j)
			_f.pad(strip,Vector3(.173,1.239,.061),WELD,.053,.009,0,flat)
			_f.pad(strip-Y*.026,Vector3(.115,1.177,.028),Color("bee5ee"),.051,.006,EM,flat)
	_f.part("顶灯 · 灯盘")
	# Seen first through a white wash, then again after the last chapter.
	# A common axis aligns the ceiling reflector, diffuser and sensor eye.
	var eye:=Vector3(.0,2.486,-.307)
	for z in [-1.46,.846]:
		_f.pad(Vector3(.0,2.438,z),Vector3(.762,.953,.109),WELD,.086,.028,MET,flat)
		_f.pad(Vector3(.0,2.382,z),Vector3(.687,.861,.041),Color("d5f3f4"),.066,.012,EM,flat)
	_f.pad(eye-Y*.039,Vector3(.941,1.024,.106),STEEL,.192,.018,MET,flat,6)
	_f.pad(eye-Y*.086,Vector3(.915,.998,.057),Color("8da0a8"),.185,.023,0,flat,6)
	_f.turn(eye,-Y,[Vector2(.431,.103),Vector2(.431,.127),Vector2(.413,.142),Vector2(.362,.142),Vector2(.354,.131)],WELD,MET,48)
	_f.turn(eye,-Y,[Vector2(.402,.139),Vector2(.4,.145),Vector2(.391,.145),Vector2(.39,.138)],STEEL,MET,48)
	_f.turn(eye,-Y,[Vector2(.363,.135),Vector2(.352,.151),Vector2(.296,.156),Vector2(.293,.133)],Color("e8ffff"),EM,48)
	_f.turn(eye,-Y,[Vector2(.292,.127),Vector2(.292,.152),Vector2(.279,.158),Vector2(.269,.151)],STEEL,MET,48)
	_f.turn(eye,-Y,[Vector2(.271,.146),Vector2(.256,.156),Vector2(.135,.166),Vector2(.083,.167)],Color("f8ffff"),EM,48)
	_f.turn(eye,-Y,[Vector2(.088,.151),Vector2(.088,.173),Vector2(.074,.187),Vector2(.0,.187)],STEEL,MET,24)
	_f.pin(eye-Y*.184,eye-Y*.19,.063,DARK,0,24)
	_f.pin(eye-Y*.189,eye-Y*.194,.033,Color("3b828c"),MET,24,.03)
	_f.pin(eye-Y*.195,eye-Y*.197,.014,Color("b0f2f5"),EM,16)
	for i in 12:
		var turn:=TAU*i/12.
		var spanner:=X*cos(turn)+Z*sin(turn)
		var p:=eye+spanner*.38
		_f.pin(p-Y*.14,p-Y*.145,.008,STEEL,MET,8)
		_f.pin(p-Y*.145,p-Y*.146,.004,DARK,0,6)
		_f.box(eye+spanner*.33-Y*.151,Vector3(.077,.012,.009),Color("8da5ad"),.002,0,Basis(Y,-turn))
		if i%3==0:_f.box(eye+spanner*.223-Y*.163,Vector3(.119,.008,.017),Color("adbdc3"),.002,0,Basis(Y,-turn))
	_overhead.append(light.corona(eye-Y*.209,Vector2(1.561,1.38),Color("c5ecff"),.45))
	_overhead.append(light.corona(eye-Y*.224,Vector2(1.772,.186),Color("a9e2f2"),.31))

func _rack(s:float)->void:
	_f.part("数据柜 · "+("R" if s>0 else "L"))
	var x:=.462*s
	_f.box(Vector3(x,.944,1.664),Vector3(.188,1.561,.244),Color("435660"),.013)
	_f.pin(Vector3(x,.336,1.433),Vector3(x,1.685,1.433),.035,Color("7c8b91"),MET)
	var cx:=s*1.24
	_f.pad(Vector3(cx,.72,1.496),Vector3(.846,1.409,.416),WELD,.054,.019)
	for edge in [-1.,1.]:
		_f.box(Vector3(cx+edge*.395,.785,1.211),Vector3(.039,1.246,.077),STEEL,.009,MET)
		_f.box(Vector3(cx+edge*.395,.799,1.173),Vector3(.015,1.171,.012),DARK,.003)
	for j in 6:
		var q:=Vector3(cx,.252+.143*j,1.256)
		_f.box(q,Vector3(.739,.131,.157),Color("45555e"),.009,MET)
		_f.box(q-Z*.079,Vector3(.691,.105,.024),DARK,.006)
		var tab:=q+Vector3(-.097,0,-.096)
		if j%3==1:
			for k in 12:
				_f.box(tab+X*(.0268*k-.143),Vector3(.011,.067,.011),Color("394954"))
		else:
			_f.box(tab,Vector3(.303,.041,.011),WELD,.004)
			_f.box(tab-Z*.006,Vector3(.263,.021,.005),VOID)
			_f.box(tab-Z*.009+X*.137,Vector3(.041,.016,.007),AMBER)
		for v in 5:
			var hue:=DIAL if (v+j)%4 else AMBER
			if _f.rand(.0,1.)<.46:hue=hue.darkened(.76)
			_f.box(q+Vector3(.266-.03*v,.004,-.096),Vector3(.014,.012,.009),hue,0,EM)
	_f.part("端子与压力表 · "+("R" if s>0 else "L"))
	var shelf:=Vector3(cx,1.214,1.237)
	_f.pad(shelf,Vector3(.742,.293,.181),STEEL,.031,.017,MET)
	_f.pad(shelf-Z*.087,Vector3(.682,.243,.022),DARK,.027,.009)
	for j in 3:
		var jack:=shelf+Vector3(s*(.045+j*.093),.053,-.091)
		_f.pin(jack,jack-Z*.029,.031,STEEL,MET,12)
		_f.pin(jack-Z*.028,jack-Z*.038,.022,VOID,0,12)
		_f.box(jack-Y*.069,Vector3(.04,.009,.016),DIAL if j!=1 else AMBER,0,EM)
		_f.hose([jack-Z*.036,jack-Z*.092,jack+Vector3(s*.036,-.124,-.149),jack+Vector3(s*(.185-j*.05),-.136-j*.059,-.087),jack+Vector3(s*(.221-j*.059),-.112-j*.041,.094)],.0075,WELD if j%2 else DARK)
	for j in 2:
		var plate:=shelf+Vector3(-s*(.093+j*.138),.012,-.103)
		_f.pin(plate+Z*.012,plate-Z*.016,.061,STEEL,MET,20)
		_f.pin(plate-Z*.016,plate-Z*.02,.052,Color("738e92"),0,20)
		var center:=plate-Z*.021
		_f.strip(center,center+Vector3(-s*.023+j*.044,.033,0),.004,.003,VOID)
		_f.pin(center,center-Z*.004,.006,DARK,0,8)
		for k in 8:
			var a:=.124+k*.41
			var d:=X*cos(a)+Y*sin(a)
			_f.strip(center+d*.037,center+d*.048,.005,.006,WELD if k else AMBER)

func _infusion()->void:
	_f.part("散热窗")
	_f.pad(Vector3(1.19,1.519,1.286),Vector3(.818,.399,.127),DARK,.033,.017)
	for i in 7:
		_f.box(Vector3(1.19,1.656-.04*i,1.212),Vector3(.73,.022,.031),STEEL,.004,MET,Basis(X,-.432))
	_f.part("输液架")
	_f.pin(Vector3(1.127,.651,1.118),Vector3(1.127,1.727,1.118),.022,STEEL,MET)
	_f.hose([Vector3(1.127,1.697,1.118),Vector3(1.127,1.742,1.117),Vector3(1.127,1.754,1.038),Vector3(1.097,1.71,.989),Vector3(1.07,1.739,.996)],.008,WELD,MET)
	var c:=Vector3(1.094,1.405,.982)
	_f.turn(c,Y,[Vector2(.024,.0),Vector2(.058,.034),Vector2(.067,.058),Vector2(.067,.24),Vector2(.058,.268),Vector2(.042,.278),Vector2(.0,.283)],Color("79a8b280"),0,17)
	_f.turn(c,Y,[Vector2(.064,.197),Vector2(.067,.222),Vector2(.065,.251),Vector2(.052,.275)],Color("aac0c780"),0,17)
	_f.turn(c,Y,[Vector2(.069,.118),Vector2(.069,.184)],Color("d3d9cf"),0,17)
	for j in 4:
		_f.box(c+Vector3(.007,.131+j*.012,-.069),Vector3(.039 if j<3 else .057,.005,.003),STEEL)
	_f.pin(c-Y*.014,c+Y*.01,.026,STEEL,MET,12)
	_f.pin(c-Y*.026,c-Y*.011,.023,AMBER,0,12)
	_f.pin(c-Y*.089,c-Y*.026,.012,Color("9abac4"),0,10)
	_f.pin(c-Y*.097,c-Y*.086,.009,WELD,0,10)
	for s in [-1.,1.]:
		_f.strip(c+Vector3(.054*s,.265,.0),c+Y*.306,.008,.007,STEEL,MET)
	_f.hose([c-Y*.094,c-Y*.227,Vector3(1.208,.931,.752),Vector3(1.19,.724,.662),Vector3(.923,.584,.691),Vector3(.594,.618,.59),Vector3(.439,.738,.342),Vector3(.341,.775,.139)],.0054,Color("7da0a7"),0,6,4)
	_f.pin(Vector3(1.127,1.293,1.118),Vector3(1.127,1.426,1.118),.027,STEEL,MET,11)

func _rig()->void:
	_f.interior=Builder.Interior.COMMAND
	env=light.env(Color("48606b"),Color("97bcd0"),.229,Color("6b8da1"),.0061)
	var wall:=Color("849aa5")
	# Blue-grey liner with interlocking uprights, underhung cove and clips.
	_f.part("骨架")
	_f.box(Vector3(0,-.084,-.49),Vector3(4.14,.15,5.0),WELD)
	_f.box(Vector3(0,2.671,-.49),Vector3(4.41,.093,5.06),WELD)
	_f.box(Vector3(0,1.31,1.917),Vector3(4.43,2.66,.072),WELD)
	_f.box(Vector3(0,1.31,-2.7),Vector3(4.41,2.66,.091),WELD)
	_f.part("内衬板")
	for i in range(-3,4):
		for z in [1.865,-2.611]:
			_f.box(Vector3(i*.611,1.28,z),Vector3(.601,2.49,.095),wall,.016)
			for y in [.146,1.764,2.276]:_f.box(Vector3(i*.612,y,z-.047*signf(z)),Vector3(.578,.014,.019),STEEL)
		_f.box(Vector3(i*.577,2.565,-.47),Vector3(.568,.145,4.61),wall,.021)
		_f.box(Vector3(i*.577,.005,-.47),Vector3(.567,.027,4.56),Color("3c515c"),.008)
	for right in [-1.,1.]:
		_f.part("壁灯 · "+("R" if right>0 else "L"))
		var s:float=right
		_f.box(Vector3(s*2.089,1.27,-.39),Vector3(.092,2.58,4.78),WELD)
		_f.box(Vector3(s*1.907,2.268,-.39),Vector3(.227,.604,4.85),wall,.03,0,Basis(Z,s*.665))
		for i in 5:
			var z:=1.324-i*.917
			_f.box(Vector3(s*2.,1.13,z),Vector3(.139,2.3,.899),Color("97acb5"),.011)
			_f.box(Vector3(s*1.872,1.098,z+.38),Vector3(.19,2.12,.113),STEEL,.017,MET)
			_f.box(Vector3(s*1.772,1.099,z+.378),Vector3(.023,2.077,.061),WELD,.006)
			_f.box(Vector3(s*1.715,2.229,z),Vector3(.143,.117,.908),WELD,.013)
			_f.box(Vector3(s*1.676,2.184,z),Vector3(.109,.056,.859),Color("afdae4"),.016,EM)
			_f.box(Vector3(s*1.894,2.029,z-.07),Vector3(.041,.042,.667),Color("b8753a"),.003)
			_f.box(Vector3(s*1.908,1.22,z-.056),Vector3(.044,1.491,.621),Color("6c858f"),.016)
			for j in 3:
				_f.box(Vector3(s*1.896,1.835+j*.023,z-.065),Vector3(.032,.012,.389),WELD)
			for h in [.22,.887,1.66,1.883]:
				_f.box(Vector3(s*1.765,h,z+.378),Vector3(.051,.086,.117),STEEL,.004)
				_f.pin(Vector3(s*1.741,h,z+.38),Vector3(s*1.732,h,z+.38),.02,DARK,MET,6)
		_f.box(Vector3(.811*s,.023,-.21),Vector3(.029,.005,3.55),Color("ad784f"))
		_f.box(Vector3(1.42*s,.027,-.21),Vector3(.146,.012,3.58),DARK)
		for j in 11:
			var p:=Vector3(.753*s,.023,-1.861+j*.303)
			_f.box(p,Vector3(.049,.004,.017),Color("b38351"))
		light.corona(Vector3(s*1.54,2.073,.12),Vector2(1.3,.53),Color("81c6df"),.274)
	_ceiling()
	_f.part("诊断灯架")
	_f.box(Vector3(.0,1.815,1.54),Vector3(3.384,.129,.39),WELD,.024)
	_f.pad(Vector3(.0,1.786,1.296),Vector3(3.285,.107,.151),STEEL,.039,.011,MET)
	_f.pad(Vector3(.0,1.79,1.21),Vector3(3.14,.061,.041),DARK,.023,.007)
	for i in 5:
		_f.pad(Vector3(-1.237+i*.62,1.79,1.191),Vector3(.593,.027,.016),Color("9cd7ea"),.011,.003,EM)
	_f.pad(Vector3(.0,2.013,1.796),Vector3(3.314,.257,.039),Color("2d4855"),.036,.006)
	for s in [-1.,1.]:
		for i in 12:
			_f.box(Vector3(s*(.551+.033*i),2.013,1.766),Vector3(.016,.142,.021),Color("49636e"),0,0,Basis(Z,.231))
		_f.box(Vector3(s*1.032,2.013,1.77),Vector3(.016,.217,.017),Color("b48251"))
	light.corona(Vector3(-.35,1.784,1.024),Vector2(3.75,.37),Color("a6eaff"),.44)
	_cabinet(-1.,-1.653,-.938)
	_cabinet(1.,1.741,-1.52)
	light.reflector(_f.build("Mobile bulkheads",null,false))
	for side in [-1.,1.]:_rack(side)
	_f.part("显示屏支座")
	_f.pad(Vector3(-.232,1.265,1.638),Vector3(1.26,.879,.28),Color("607886"),.081,.029)
	_f.pad(Vector3(1.856,1.501,.48),Vector3(1.266,.855,.142),WELD,.069,.026,MET,Basis(Y,PI*.5))
	_monitor(Vector3(-.195,1.263,1.395),.0,true)
	_monitor(Vector3(1.739,1.497,.48),PI*.5,false)
	_f.build("Recorder")
	_f.part("波形光标")
	_f.box(Vector3(-.195,.922,1.293),Vector3(.026,.006,.003),Color("81e9cd"),0,EM)
	_gauge=_f.build("Scanner",null,false)
	_f.label("02",Vector3(1.332,2.014,1.764),.186,Color("96b2b7"))
	_f.label("NEURAL    /    04",Vector3(.0,2.013,1.765),.08,Color("8db5b9"))
	_infusion()
	_f.build("Maintenance panels")
	_medical_rail()
	_couch()
	# A slanted key clears the visor rim. Cooler fill comes from the rear
	# monitor, with a low amber return from the lamp over the map.
	_key(Vector3(-.986,2.114,-1.391),Vector3(.163,1.046,-.246),Color("fee7cf"),1.744,4.34,63.)
	light.lamp(Vector3(.532,2.237,.952),Vector3(.137,1.233,-.224),Color("83d4f5"),2.36,3.73,53.)
	light.lamp(Vector3(1.584,1.832,-1.497),Vector3(.146,1.187,.267),Color("bee8fa"),.838,3.37,53.)
	light.pool(Vector3(-.831,1.312,.73),Color("73d5eb"),.785,2.21)
	light.pool(Vector3(-.24,1.611,-2.014),Color("badbfa"),.475,1.91)
	light.lamp(Vector3(1.47,2.054,.148),Vector3(.745,1.465,-.546),Color("ffb677"),1.286,2.57,38.)

