## One instanced sheet for all shafts, steel plates and pivot pins.
## A second instanced sheet holds scars in the tilting plate's local space.
extends Node3D
const K=preload("res://world/fabric.gd")
const Faces=preload("res://combat/range_targets.gd")
const Paper=preload("res://combat/range_plate.gdshader")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var _panels:MultiMesh
var _marks:MultiMesh

func setup(count:int,guided:bool=false)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=Paper
	if guided:mat.set_shader_parameter("guided_drill",true)
	mat.set_shader_parameter("grain",load("res://world/weave.png"))
	_panels=_batch(_silhouette(),mat,count,true)
	# A grazing pattern can leave marks from more than one shell before
	# a plate falls. Allow 52 HP / 2.97 minimum plus the rest of a shell.
	_marks=_batch(_scar(),mat,count*26,false)
	_marks.visible_instance_count=0

func _batch(sheet:ArrayMesh,mat:Material,count:int,shadow:bool)->MultiMesh:
	var list:=MultiMesh.new()
	list.transform_format=MultiMesh.TRANSFORM_3D
	list.use_custom_data=true
	# Compatibility multiplies the vertex finish by the per-instance colour.
	list.use_colors=true
	list.mesh=sheet
	list.instance_count=count
	for i in count:list.set_instance_color(i,Color.WHITE)
	var holder:=MultiMeshInstance3D.new()
	holder.multimesh=list
	holder.material_override=mat
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.layers=2
	add_child(holder)
	return list

func _silhouette()->ArrayMesh:
	var k:=K.new()
	k.layer=k.background
	var plate:=PackedVector3Array()
	for v in Faces.RIM:plate.append(Vector3(v.x,v.y,0.))
	var order:=Geometry2D.triangulate_polygon(PackedVector2Array(Faces.RIM))
	var thick:=Z*.027
	for i in range(0,order.size(),3):
		var a:=plate[order[i]]
		var b:=plate[order[i+1]]
		var c:=plate[order[i+2]]
		k.tri(a,b,c,"ffffff",1)
		k.tri(c-thick,b-thick,a-thick,"374655")
	for i in plate.size():
		var a:=plate[i-1]
		var b:=plate[i]
		k.quad(a-thick,b-thick,b,a,(b-a).cross(Z).normalized(),k.shade("9e9890"))
	k.box(Vector3(0.,.739,-.064),Vector3(.094,.99,.056),"455760")
	k.box(Vector3(0.,.462,-.035),Vector3(.067,.22,.016),"212c34")
	k.box(Vector3(0.,.56,-.024),Vector3(.061,.022,.015),"58c3d7",2)
	for side in [-1.,1.]:
		var p:=Vector3(.181*side,.955,-.061)
		k.beam(p,Vector3(.013*side,.581,-.061),.028,.034,"778493")
		k.tube(Vector3(p.x,p.y,-.03),Vector3(p.x,p.y,.009),.014,"79807a",6)
	var pivot:=Faces.PIVOT
	k.tube(pivot-X*.228,pivot+X*.228,.084,"1d3038",12)
	k.tube(pivot-X*.127,pivot+X*.127,.087,"546470",12)
	for side in [-1.,1.]:
		var x:float=side*.197
		k.tube(pivot+X*(x-.022),pivot+X*(x+.022),.097,"52616a",12)
		k.tube(pivot+X*(x-.012),pivot+X*(x+.012),.098,"b18e4e",12)
		k.tube(pivot+X*x+Z*.055,pivot+X*x+Z*.103,.016,"25353e",6)
	return k.layer.mesh()

func _scar()->ArrayMesh:
	var k:=K.new()
	k.layer=k.background
	var a:=X
	for i in 13:
		var b:=X.rotated(Z,TAU*(i+1)/13.)
		var p:=a*(.017+.002*cos(i*5.))
		var q:=b*(.017+.002*cos((i+1)*5.))
		var u:=a*(.029+.008*sin(i*4.))
		var v:=b*(.029+.008*sin((i+1)*4.))
		k.tri(Vector3.ZERO,p,q,"101a1d",3)
		k.quad(p,u,v,q,Z,k.shade("c2b592" if i%3 else "746652",3))
		a=b
	return k.layer.mesh()

func present(foes:Array,steady:bool)->void:
	if _panels.visible_instance_count!=foes.size():_panels.visible_instance_count=foes.size()
	var count:=0
	for i in foes.size():
		var f:Dictionary=foes[i]
		var pose:Transform3D=f.panel
		_panels.set_instance_transform(i,pose)
		var strike:=0. if steady else smoothstep(.14,.32,f.hit)
		_panels.set_instance_custom_data(i,Color(float(f.moving),strike,float(f.hp>0.)))
		for j in f.chips.size():
			var local:Vector3=f.chips[j]
			if count>=_marks.instance_count:break
			var offset:=Transform3D(Basis(Z,local.y*91.),local+Z*(.001+.0002*j))
			_marks.set_instance_transform(count,pose*offset)
			count+=1
	_marks.visible_instance_count=count
