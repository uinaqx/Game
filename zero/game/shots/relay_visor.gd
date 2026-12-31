## Recovered ballistic visor. The housing measurements and twin amber lamps
## follow face_visor. The severed band leaves both sides of the glass open.
extends Node3D
const Kit=preload("res://shots/field_kit.gd")
const Coating=preload("res://shots/relay_lens.gdshader")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const RIM:="1b2836"
const RUBBER:="0e151e"
const ALLOY:="536978"
const FRONT:=.0253
var _strap:MeshInstance3D
var _debris:=Kit.Rigid.new()
var _highlight:=Kit.Rigid.new()
var _rng:=RandomNumberGenerator.new()

func build()->void:
	_rng.seed=792931
	var case:=Kit.Rigid.new()
	case.panel(0.,0.,-.005,.347,.09,.034,RUBBER,.006)
	case.panel(0.,.041,.012,.325,.008,.014,"637584",.002)
	case.panel(0.,-.042,.012,.292,.008,.013,"1d3442",.002)
	case.panel(0.,-.041,.021,.052,.014,.009,RIM,.002)
	case.panel(0.,-.036,.026,.019,.003,.003,"9fb7be")
	case.panel(0.,.036,-.026,.335,.012,.012,"222c39",.003)
	for s in [-1.,1.]:
		case.panel(.171*s,-.003,.0,.038,.078,.056,"243642",.005)
		case.panel(.170*s,-.001,.021,.033,.052,.013,RUBBER,.003)
		case.panel(.169*s,-.006,.029,.017,.01,.003,"d0853c" if s<0 else "704535",.001)
		case.panel(.169*s,-.005,.031,.011,.005,.001,"ffd28a" if s<0 else "472921",.001)
		case.panel(.184*s,.0,-.036,.026,.049,.046,RIM,.003)
		case.panel(.191*s,.0,-.036,.027,.056,.03,ALLOY,.003)
		case.bolt(.171*s,.015,.027,.0027)
		case.bolt(.171*s,-.018,.027,.0022)
		for j in 4:case.panel(.185*s,.028-.003*j,.024,.012,.001,.008,"495763",.0004)
		# Latch fins and grit along the retaining clip.
		for i in range(4,13):
			case.panel(.012*s*i,.042,.017,.004,.003,.009,"344754",.001)
	var body:=case.spawn(self)
	body.name="RecoveredVisor"
	var pane:=Kit.Rigid.new()
	pane.panel(.0,.0,.0175,.320,.076,.015,"1b4251",.004)
	pane.panel(.0,.0,-.0245,.318,.065,.009,"1b4251",.004)
	var coating:=ShaderMaterial.new()
	coating.shader=Coating
	pane.spawn(self).material_override=coating
	# A star break with a battered rim and dark recess below each bright edge.
	for path in [
		[-56,6,-64,11,-70,14,-86,29,-97,36],
		[-56,6,-63,-1,-76,-4,-83,-13,-122,-27,-141,-24,-151,-26],
		[-56,6,-51,-8,-58,-21,-53,-25,-59,-36],
		[-56,6,-43,10,-31,19,-12,17,18,32,37,33,41,37],
		[-56,6,-24,-3,-16,-15,19,-16,37,-33,64,-36],
		[-56,6,-50,22,-53,27,-49,36],
		[-56,6,-75,5,-96,10,-126,4,-153,12],
		[-70,14,-75,5,-76,-4,-62,-15,-51,-8,-42,-11,-38,-6,-24,-3,-31,19,-44,27,-50,22,-63,25,-64,11],
		[-86,29,-95,18,-96,10,-105,-7,-99,-18],
		[-16,-15,-9,-18,-11,-26,4,-36],
		[141,-34,134,-26,130,-8,121,-3,117,23,125,35],
		[130,-8,147,-5,151,1],
		[121,-3,109,7,92,9]
	]:
		_fracture(path)
	for i in 27:
		var p:=Vector3(-.056,.006,FRONT+_rng.randf_range(.0002,.0007))
		var k:=_rng.randf_range(.0006,.0032)
		p+=Vector3(_rng.randfn(.0,.006),_rng.randfn(.0,.005),.0)
		_highlight.rect(p,Vector3(k,k*.61,.0002),Color("d0ece5") if i%3 else Color("527785"))
	for i in 134:
		var x:=_rng.randf_range(-.184,.184)
		var y:=_rng.randf_range(.031,.044)*(1. if i%3 else -1.)
		var w:=_rng.randf_range(.001,.008)
		var tint:String=["615142","4b372c","493528","896848"][i%4]
		_debris.panel(x,y,.026,w,.48*w,.46*w,tint,w*.11)
		if i%5==0:_debris.panel(x,y-.001,.028,w*.43,w*.27,.0009,"977852")
	# Hang the torn buckle from a separate hinge on the right temple.
	var band:=Kit.Rigid.new()
	for i in 9:
		var h:=.137+_rng.randf_range(-.017,.011)
		band.panel(-.012+.003*i,-h*.5,.0,.0031,h,.006,"222128" if i%2 else "302d31")
	band.panel(.0,-.082,.003,.037,.014,.008,ALLOY,.002)
	band.panel(.0,-.082,.008,.03,.008,.004,RUBBER,.001)
	_strap=band.spawn(self,false,.115)
	_strap.position=Vector3(.184,.0,-.057)
	_debris.spawn(self,false,.124)
	_highlight.spawn(self,true)
	_debris=null
	_highlight=null

func settle(t:float,lifted:float,quiet:bool)->void:
	# The clasp stays plumb when turned sideways. A damped pendulum
	# transient during the reach is evaluated directly on the shot clock.
	var age:=maxf(.0,t-1.67)
	var sway:=.0 if quiet else .31*sin(8.72*age)*exp(-1.97*age)+.037*sin(2.25*t)*lifted
	var hang:=Vector3(-sway,-1.,.181-.098*lifted).normalized()
	_strap.basis=Basis(Quaternion(-Y,global_basis.inverse()*hang))

func _fracture(line:Array)->void:
	for j in range(2,line.size(),2):
		var a:=Vector3(line[j-2]*.001,line[j-1]*.001,FRONT)
		var b:=Vector3(line[j]*.001,line[j+1]*.001,FRONT)
		var width:=_rng.randf_range(.00041,.00113)
		_debris.strip(a,b,width*2.14,Color("0a151f"))
		var offset:=(a-b).cross(Z).normalized()*width*.56+Z*.00025
		var tint:=Color("c4dad7") if j%4 else Color("81a9b5")
		_highlight.strip(a+offset,b+offset,width,tint)
