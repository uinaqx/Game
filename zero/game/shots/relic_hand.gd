## The insert hand keeps its anatomical handedness and millimetre-scale rig.
## The palm and finger plates are rigid pieces carried by the existing joints.
extends Node3D

const Finish=preload("res://shots/relic_skin.gd")
const Parts=preload("res://shots/relic_parts.gd")
const O:=Vector3.ZERO
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BARE:=Color("dca583")
const SAND:=Color("c18b73")
const BONE:=Color("ebbc99")
const DARK:=Color("15222b")
const GLOVE:=Color("273844")
const SOLE:=Color("455b65")
const GRIP:=Color("192931")
const COAT:=Color("405762")
const CUFF:=Color("243440")
const HONEY:=Color("d69054")
const IVORY:=Color("dedacb")
const INK:=Color("111a22")
const CUT_FROM:=Vector2(-31.5,68.5)
const CUT_TO:=Vector2(27.,30.3)
const STARTS:=[Vector3(29.7,88,0),Vector3(9.2,91.4,1),Vector3(-11.5,87.3,2),Vector3(-30.6,80.2,4.6)]
const LENS:=[Vector3(37,23,19),Vector3(42,25,20),Vector3(38.5,23.6,18.5),Vector3(30,19,16)]
const RADII:=[10.88,11.,10.35,9.62]

var _p:=Parts.new()
var _surface:Finish
var _side:=1.
var _skin:=false
var _fingers:Array=[]
var _thumb:Array=[]
var _tip_positions:Array=[]
var _thumb_end:=O
var _segments:Array=[]
var _last_wound:=-1
var _scale:=1.
var _sleeve:Node3D

func _child(parent:Node3D,id:String,at:Vector3)->Node3D:
	var n:=Node3D.new()
	n.name=id
	parent.add_child(n)
	n.position=at*.001
	return n

func setup(kind:String,quality:int)->void:
	_side=1. if kind.ends_with("_l") else -1.
	_skin=kind.begins_with("bare")
	_scale=.905 if _skin else 1.
	scale=Vector3.ONE*_scale
	var links:=Parts.reuse(kind,quality,self)
	if links.is_empty():
		_make_palm()
		_make_sleeve()
		_make_digits()
		_make_thumb()
		Parts.retain(kind,self)
	else:
		_sleeve=links["Cuff"]
		for i in 4:
			var joints:=[]
			for j in 3:joints.append(links["Segment%d%d"%[i,j]])
			_fingers.append(joints)
			_tip_positions.append(O)
		for i in 3:_thumb.append(links["Thenar"+str(i)])
		while links.has("Split"+str(_segments.size())):
			_segments.append(links["Split"+str(_segments.size())])
	if _skin:
		_surface=Finish.new()
		_surface.mount(self.get_node("Metacarpus"))
		for digit in _fingers:
			for bone in digit:_surface.mount(bone.get_node("Phalanx"))
		for bone in _thumb:
			_surface.mount(bone.get_node("Phalanx"))
	state(1.,0.)

func _block(at:Vector3,size:Vector3,color:Color,edge:float=1.,finish:int=Finish.BODY)->void:
	Finish.block(_p,at,size,color,edge,finish)

func _flush(parent:Node3D,id:String,shadows:bool=true)->void:
	var model:=_p.flush(parent,id,shadows)
	model.mesh.surface_set_material(0,Finish.finish())

func _square(x:float,y:float,z:float,w:float,h:float,color:Color)->void:
	_block(Vector3(x*_side,y,z),Vector3(w,h,.94),color,.21,Finish.PANEL)

func _make_palm()->void:
	var main:=BARE if _skin else GLOVE
	var wrist:=SAND if _skin else DARK
	_block(Vector3(_side*1.,-.5,-.2),Vector3(63.,79.,30.),wrist,3.)
	_block(Vector3(0.,43.,-.2),Vector3(80.,84.,32.),main,3.3)
	if _skin:
		# Flat color tiles on a warm painted surface.
		_square(19.,23.,15.8,27.,12.,BARE.lightened(.065))
		_square(24.,32.,15.8,17.,6.,BARE.lightened(.065))
		_square(-23.,50.,15.8,19.,9.,SAND.lerp(BARE,.65))
		_square(-27.,59.,15.8,11.,9.,SAND.lerp(BARE,.65))
		_square(-19.,18.,15.8,13.,9.,SAND.lerp(BARE,.65))
		_square(12.,65.,15.8,24.,9.,BONE)
		_square(16.,56.,15.8,16.,9.,BONE)
		_square(10.,40.,-16.15,27.,16.,BARE.lightened(.09))
		_square(4.,52.,-16.15,15.,8.,BARE.lightened(.09))
	else:
		_square(0.,51.,16.05,65.,53.,GRIP)
		_square(-1.,54.,16.54,55.,39.,SOLE)
		for i in 3:
			_square(-11.,58.+6.*i,17.12,33.,2.5,DARK)
		_square(11.,46.,17.13,24.,12.,SOLE.lightened(.12))
		_square(19.,37.,17.13,8.,6.,SOLE.lightened(.12))
		_square(-16.,30.,17.1,22.,7.,GRIP)
		_square(-20.,24.,16.12,14.,6.,GRIP)
		_square(24.,65.,17.13,5.,4.,HONEY)
		for i in 4:
			var start:Vector3=STARTS[i]
			_block(Vector3(start.x*_side,start.y-12.,-17.),Vector3(17.,19.,6.8),GRIP,1.8,Finish.PANEL)
			_square(start.x,start.y-12.,-20.48,11.,4.,SOLE)
		_block(Vector3(0.,46.,-17.),Vector3(69.,23.,6.5),SOLE,1.7,Finish.PANEL)
		_square(0.,46.,-20.73,53.,15.,DARK)
		for i in 3:
			_square(-7.+7.*i,46.,-21.29,3.4,9.,IVORY if i<2 else HONEY)
	_flush(self,"Metacarpus")
	if not _skin and _side>0.:_make_wound()

func _make_wound()->void:
	# The step corners follow the filmed knife path. Visibility still advances
	# on the same fourteen animation cues, including across a cached hard cut.
	var delta:=(CUT_TO-CUT_FROM)/14.
	for i in 14:
		var root_node:=_child(self,"Split"+str(i),O)
		_segments.append(root_node)
		var cell:=CUT_FROM+delta*i
		var edge:=1.65 if i in [0,13] else 3.2
		var red:=Color("903e37") if i in [1,4,7,8,11] else Color("632c31")
		_square(cell.x+delta.x*.5,cell.y,17.64,delta.x+.7,edge+.7,Color("8a5148"))
		_square(cell.x+delta.x,cell.y+delta.y*.5,17.64,edge+.7,absf(delta.y)+.75,Color("8a5148"))
		_square(cell.x+delta.x*.5,cell.y,18.02,delta.x+.3,edge,Color("321d27"))
		_square(cell.x+delta.x,cell.y+delta.y*.5,17.84,edge,absf(delta.y)+.3,red)
		if i in [3,8,10]:
			_square(cell.x-1.7,cell.y-3.1,17.82,2.,2.,red)
		_flush(root_node,"Edge",false)
		root_node.visible=false

func _make_sleeve()->void:
	_sleeve=_child(self,"Cuff",O)
	var fabric:=Color("813b45") if _skin else COAT
	var jacket:=Color("672939") if _skin else CUFF
	_block(Vector3(0,-248.,0),Vector3(108.,388.,88.),fabric,7.5)
	_block(Vector3(0,-76.,0),Vector3(99.,53.,82.),fabric.darkened(.13),5.)
	_block(Vector3(0,-48.,0),Vector3(79.,47.,61.),jacket,4.)
	_block(Vector3(0,-30.5,0),Vector3(76.,20.,55.),jacket,3.7)
	_square(29.,-99.,44.1,16.,19.,fabric.lightened(.10))
	_square(21.,-86.,44.1,16.,7.,fabric.lightened(.10))
	_square(-33.,-121.,44.1,12.,26.,fabric.darkened(.18))
	_square(-24.,-111.,44.1,6.,12.,fabric.darkened(.18))
	if not _skin:
		_block(Vector3(0.,-36.,28.6),Vector3(57.,25.,7.6),DARK,2.5,Finish.PANEL)
		_block(Vector3(0.,-36.,33.),Vector3(50.,19.,2.9),SOLE,1.5,Finish.PANEL)
		for i in 4:
			_square(-16.+7.*i,-36.,34.7,3.5,11.5,IVORY if i<3 else HONEY)
		if _side>0.:
			_block(Vector3(0.,-30.,-30.),Vector3(43.,34.,11.),GRIP,3.,Finish.PANEL)
			_block(Vector3(0.,-30.,-36.),Vector3(34.,26.,6.),SOLE,2.,Finish.PANEL)
			_block(Vector3(0.,-30.,-39.4),Vector3(28.,19.,2.8),INK,1.,Finish.PANEL)
			_block(Vector3(8.,-30.,-41.),Vector3(4.5,4.5,1.),HONEY,.25,Finish.INDICATOR)
	_flush(_sleeve,"Sleeve")

func _link(node:Node3D,r:float,length:float,index:int,thumb:bool=false)->void:
	var base:=SAND if _skin else DARK
	var body:=BARE if _skin else GLOVE
	var final:=index==2
	var width:=r*(1.86 if _skin else 1.94)
	var depth:=r*1.62
	if thumb and index==0:
		width*=1.22
		depth*=1.16
	# A narrow square knuckle spans the hinge. A wider solid shell supplies
	# the flat contact surface and stops precisely at the original fingertip.
	_block(Vector3(0,-.9,0),Vector3(width*.76,r*1.38,depth*.76),base,1.65)
	_block(Vector3(0,length*.5+1.05,0),Vector3(width,length-2.1,depth),body,1.6 if final else 1.9)
	if _skin:
		var accent:=BONE if final else SAND.lerp(BARE,.46)
		_block(Vector3(0,length*.63,-depth*.5-.25),Vector3(width*.61,length*.39,.8),accent,.25,Finish.PANEL)
		if final:
			_block(Vector3(width*.126,length*.71,-depth*.5-.72),Vector3(width*.22,length*.17,.35),BONE.lightened(.22),.12,Finish.PANEL)
		else:
			_block(Vector3(-width*.135,length*.36,depth*.5+.21),Vector3(width*.45,length*.17,.69),BONE,.23,Finish.PANEL)
	else:
		_block(Vector3(0,length*.52,-depth*.5-.66),Vector3(width*.77,length*.64,3.2),GRIP,1.,Finish.PANEL)
		_block(Vector3(0,length*.59,-depth*.5-2.35),Vector3(width*.58,length*.37,1.),SOLE,.4,Finish.PANEL)
		_block(Vector3(0,length*.44,depth*.5+.36),Vector3(width*.72,length*.58,1.9),GRIP,.58,Finish.PANEL)
		for i in 2:
			_block(Vector3(0,length*(.39+i*.16),depth*.5+1.49),Vector3(width*.51,1.2,.8),SOLE,.23,Finish.PANEL)
	_flush(node,"Phalanx")

func _make_digits()->void:
	for i in 4:
		var digit:Array=[]
		var parent:Node3D=self
		var pos:Vector3=STARTS[i]
		pos.x*=_side
		for j in 3:
			var node:=_child(parent,"Segment%d%d"%[i,j],pos)
			digit.append(node)
			var r:=float(RADII[i])*(1.-.092*j)
			var length:float=LENS[i][j]
			_link(node,r,length,j)
			parent=node
			pos=Y*length
		_fingers.append(digit)
		_tip_positions.append(O)

func _make_thumb()->void:
	for j in 3:
		var bone:=_child(self,"Thenar"+str(j),O)
		_thumb.append(bone)
		var r:float=[12.8,12.3,11.4][j]
		var length:float=[30.,29.,28.55][j]
		_link(bone,r,length,j,true)

func _towards(bone:Node3D,a:Vector3,b:Vector3,side:Vector3,length:float)->void:
	var d:=(b-a).normalized()
	var horiz:=side.cross(d).normalized()
	if horiz.length()<.01:horiz=Y.cross(d).normalized()
	var deep:=horiz.cross(d).normalized()
	var len_mul:=a.distance_to(b)/length
	bone.transform=Transform3D(Basis(horiz,d*len_mul,deep),a*.001)

# The thumb pad can hit a small lever whilst the other four fingers
# independently curl around the casing. Pole stays on the radial side.
func thumb(target:Vector3,base:Vector3=O)->void:
	var b:=base
	if base.length()<.01:
		var raised:=clampf((target.y-64.)*.014,0.,1.)
		b=Vector3(_side*42.,43.+11.*raised,12.+.17*target.z)
	var heel:=Vector3(_side*11.,19.,6.) if _skin else Vector3(_side*23.,17.,4.)
	var aim:=(target-b).normalized()
	var span:=clampf(b.distance_to(target),24.,59.)
	var target_tip:=b+aim*span
	var axis:=Vector3(_side*.86,-.43,.54)
	var pole:=(axis-aim*axis.dot(aim)).normalized()
	if pole.length()<.1:pole=aim.cross(Z)
	var arm:=29.
	var tip:=28.55
	var joint_distance:=clampf((arm*arm-tip*tip+span*span)/maxf(1.,2.*span),1.,arm)
	var joint:=b+aim*joint_distance+pole*sqrt(maxf(.03,arm*arm-joint_distance*joint_distance))
	var surface:=Vector3(_side*.39,-.52,.81).normalized()
	_towards(_thumb[0],heel,b,surface,30.)
	_towards(_thumb[1],b,joint,surface,arm)
	_towards(_thumb[2],joint,target_tip,surface,tip)
	_thumb_end=target_tip

func fingers(curl:Vector4,spread:float,inner:Vector4=Vector4.ZERO,bends:Vector4=Vector4.ZERO)->void:
	for i in 4:
		var bend:=clampf(curl[i],-.1,1.22)
		var angle:=_side*deg_to_rad(float([-8.54,-1.75,5.51,13.57][i])*spread)
		var digit:Array=_fingers[i]
		var twist:=float([-3.,-1.,2.,8.][i])*_side
		digit[0].basis=Basis(Z,angle)*Basis(Y,deg_to_rad(twist))*Basis(X,bend*1.24+inner[i])
		digit[1].basis=Basis(X,bend*1.44+.06+bends[i])
		digit[2].basis=Basis(X,bend*1.06+.044)
		_tip_positions[i]=digit[0].transform*digit[1].transform*digit[2].transform*(Y*float(LENS[i][2])*.001)

func contact(item:Node3D,cover:Node3D)->void:
	if _skin:_surface.near_prop(item,cover)

func endpoint(digit:int)->Vector3:
	var v:Vector3=_tip_positions[digit] if digit<4 else _thumb_end*.001
	return to_global(v)

func state(open:float,wound:float,_fire:float=0.,_t:float=0.)->void:
	var value:=1.-clampf(open,0.,1.)
	var grip:=Vector4(.063,.075,.105,.13).lerp(Vector4(.884,.925,.947,.932),value)
	fingers(grip,.94-.72*value)
	thumb(Vector3(_side*70.,90.,18.).lerp(Vector3(-_side*2.,54.,51.),value))
	show_wound(wound)

func show_wound(value:float)->void:
	if _segments.is_empty():return
	var current:=roundi(clampf(value,0.,1.)*_segments.size())
	if current==_last_wound:return
	_last_wound=current
	for i in _segments.size():_segments[i].visible=i<current


func wrist(reach:Vector3,value:float)->void:
	var desired:=global_basis.orthonormalized().inverse()*reach.normalized()
	var flex:=Quaternion(Y,desired)
	var bend:=Basis(Quaternion.IDENTITY.slerp(flex,value))
	var pivot:=Vector3(0,-.019,0)
	_sleeve.transform=Transform3D(bend,pivot-bend*pivot)
