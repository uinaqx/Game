## Shared local modelling frame for the coast and the highway works.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const SIDES:=[-1.,1.]
const INK:="1c2526"
const RUBBER:="191b1c"
const SHALE:="374342"
const STEEL:="667575"
const CEMENT:="96988d"
const SALT:="d3d5c6"
const OCHRE:="e4a32e"
const RED:="bf3723"
const STRIPE:="df612d"
const PINE:="486052"
const GREEN:="20625c"
const CHALK:="edebce"
const LAMP:="ffe1a6"
const BEACON:="ff421a"
const OPEN:="60f6bb"
const SEA:=-3.4
var k:Kit
var rich:=false

func set_kit(kit:Kit)->void:
	k=kit
	rich=k.tier>0

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint,finish:int=0)->void:
	var f:=k.frame
	k.quad(f*a,f*b,f*c,f*d,f.basis*(b-a).cross(d-a).normalized(),k.shade(tint,finish))

func rnd(a:float,b:float)->float:
	return k.rng.randf_range(a,b)

# Aircraft, winch and lifeboat tires have local axle +Z.
func wheel(r:float,depth:float,hub:String,count:int=12)->void:
	k.tube(-Z*depth,Z*-.03,r,RUBBER,count,F.RUBBER)
	k.tube(-Z*.04,O,r*.91,"292929",count,F.RUBBER,true,r*.74)
	k.tube(-Z*.04,Z*.014,r*.58,hub,count,F.INOX)
	k.tube(Z*.01,Z*.052,r*.24,INK,8)
	if rich:
		k.ring(Z*.016,r*.462,r*.525,STEEL,count)
		for i in 6:
			var v:=X.rotated(Z,TAU*i/6.)
			k.face(v*r*.35+Z*.017,v*r*.088,Z.cross(v)*r*.094,INK)

func chevron(p:Vector3,w:float,h:float,tint)->void:
	var a:=p-X*w*.5-Y*h*.5
	var b:=p+X*w*.5
	var c:=p-X*w*.5+Y*h*.5
	var d:=X*w*.465
	quad(a,a+d,b,b-d,tint,F.PAINT)
	quad(b-d,b,c+d,c,tint,F.PAINT)

func fixture(root:Node3D,paint:Material,label:String,pos:Vector3,shadow:bool=true)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=k.background.mesh()
	node.material_override=paint
	node.layers=2|16
	node.position=pos
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	k.background=Kit.Sheet.new()
	k.layer=k.background
	return node
