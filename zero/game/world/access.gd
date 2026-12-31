## Four working shutters set into the perimeter, plus the through door.
## The physical thresholds are shared with the encounter director.
extends Node3D
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const Case=preload("res://world/access_case.gd")
const Gate=preload("res://world/access_gate.gd")
const Plan=preload("res://combat/sim_plan.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SHALE="373d37"
const PALE="b4b4a6"
const DARK="161916"
var doors:Array[Node3D]=[]
var signals:Array[Node3D]=[]
var _site
# Four identical side frames share immutable buffers, with separate
# shutters, number plates and warning lamps on the encounter clock.
var _side_meshes:Array[Dictionary]=[]
var pickup:Node3D
var key_light:MeshInstance3D
var terminal:Node3D
var mount:Node3D
var crate:=Vector3(1.48,0.,-22.28)

func _leaf(scene,index:int,width:float,home:Vector3,yaw:float,code:String,main:bool)->Node3D:
	var door:=Node3D.new()
	add_child(door)
	door.position=home
	door.rotation.y=yaw
	var gate:=Gate.new()
	gate.init(index,width,main,code)
	var first:=_side_meshes.is_empty()
	if main:
		gate.frame_parts()
		gate.flush(door,scene._paint,scene._print)
	else:
		if first:
			gate.frame_parts()
			_side_meshes.append(gate.bake())
		var number:=Gate.new()
		number.init(index,width,false,code)
		number.number_plate()
		Kit.mount(_side_meshes[0].merged(number.bake()),door,scene._paint,scene._print)
		var warning:=Node3D.new()
		door.add_child(warning)
		warning.visible=false
		signals.append(warning)
		var lamp:=Gate.new()
		lamp.init(index,width,main,code)
		lamp.signals()
		lamp.flush(warning,scene._paint,scene._print)
	var moving:=Node3D.new()
	door.add_child(moving)
	for i in 3:
		var panel:=Node3D.new()
		moving.add_child(panel)
		panel.position.y=i*Gate.BAND_HEIGHT
		if first or main:
			var slat:=Gate.new()
			slat.init(index,width,main,code)
			slat.curtain(i)
			var meshes:=slat.bake()
			if not main:_side_meshes.append(meshes)
			Kit.mount(meshes,panel,scene._paint,scene._print)
		else:
			Kit.mount(_side_meshes[i+1],panel,scene._paint,scene._print)
	return moving

func _lift(leaf:Node3D,height:float)->void:
	if is_equal_approx(leaf.position.y,height):return
	leaf.position.y=height
	for i in 3:
		var panel:=leaf.get_child(i) as Node3D
		var remaining:float=3.-i-height/Gate.BAND_HEIGHT
		panel.visible=remaining>.005
		panel.scale.y=clampf(remaining,.005,1.)

func _display(k:Kit,index:int)->void:
	# Four physically distinct tasks share the same impact-resistant head.
	k.box(Vector3(.0,.0,.0),Vector3(.849,.632,.271),SHALE,F.ENAMEL,.046)
	k.box(Vector3(.0,.0,.119),Vector3(.781,.551,.066),"606356",F.INOX,.027)
	k.box(Vector3(.0,.0,.147),Vector3(.732,.494,.041),DARK,F.RUBBER,.019)
	k.box(Vector3(.0,.0,.169),Vector3(.65,.412,.019),"1c281d",F.RUBBER,.008)
	for x:float in [-.362,.362]:
		for y:float in [-.232,.232]:
			k.tube(Vector3(x,y,.153),Vector3(x,y,.169),.01,DARK,6)
	for h:float in [-.136,.147]:
		k.box(Vector3(.0,h,.18),Vector3(.58,.005,.004),"798265",F.LIT)
	for i in 4:
		var x:float=-.216+.144*i
		k.box(Vector3(x,-.169,.179),Vector3(.106,.017,.004),"a9b59b" if i<3 else "51604d",F.LIT)
		if index==8:
			k.box(Vector3(x,.003,.185),Vector3(.121,.195,.02),"34382f",F.ENAMEL,.009)
			k.box(Vector3(x,.006,.197),Vector3(.096,.144,.009),["b54844","e3d9aa","889b88","c9d1a4"][i],F.LIT)
		elif index==7:
			for row in i+2:k.box(Vector3(x,-.078+.042*row,.183),Vector3(.104,.03,.006),"afc9a5",F.LIT)
	if index==9:
		for i in 3:
			var c:=Vector3(-.198+.199*i,.0,.183)
			k.ring(c,.072,.084,"9baf91",26,F.LIT)
			k.beam(c,c+X.rotated(Z,2.-.569*i)*.061,.004,.011,"ded8ba",F.LIT)
	elif index==11:
		k.text("03",Vector3(.0,.003,.185),.166,"cadcb3",.313,.0,true)
		for s:float in [-1.,1.]:
			for i in 4:k.box(Vector3(s*.226,-.052+i*.039,.182),Vector3(.085,.014,.006),"99af81",F.LIT)
	k.box(Vector3(.0,.307,.107),Vector3(.854,.056,.297),SHALE,F.ENAMEL,.021)
	k.box(Vector3(.0,.274,.216),Vector3(.534,.01,.037),"dce5c5",F.LIT)

func _console(scene,index:int,goal:Vector3)->void:
	var k:=Kit.new()
	k.push(goal+Vector3.FORWARD*.69)
	k.box(Vector3(0,.065,0),Vector3(.663,.13,.572),DARK,F.RUBBER,.023)
	k.box(Vector3(0,.132,0),Vector3(.594,.077,.501),"737560",F.ENAMEL,.017)
	k.box(Vector3(0,.598,-.036),Vector3(.491,.903,.346),SHALE,F.ENAMEL,.037)
	k.box(Vector3(0,.52,.143),Vector3(.411,.599,.042),"565948",F.ENAMEL,.013)
	k.box(Vector3(0,.452,.171),Vector3(.31,.265,.019),DARK,F.GRILLE)
	k.box(Vector3(0,.704,.172),Vector3(.262,.089,.022),DARK,F.RUBBER)
	k.text("24 V",Vector3(0,.708,.187),.044,PALE,.204)
	for sign_x:float in [-1.,1.]:
		var x:=sign_x*.229
		k.tube(Vector3(x,.169,.102),Vector3(x,.926,.102),.029,"737367",10,F.INOX)
		k.tube(Vector3(x,.954,-.062),Vector3(x,1.243,-.062),.079,DARK,10,F.RUBBER)
		k.cylinder(Vector3(sign_x*.26,.164,.209),.026,.039,"9b9e8f",6,F.INOX)
	# Sloped keyboard shelf protrudes slightly below the screen.
	k.orient(Vector3(0,.963,.1),Basis(X,.217))
	k.box(Vector3.ZERO,Vector3(.677,.114,.432),SHALE,F.ENAMEL,.023)
	k.box(Vector3(.0,.063,.081),Vector3(.556,.021,.201),DARK,F.RUBBER,.009)
	for i in 6:
		for j in 3:
			k.box(Vector3(-.215+.059*i,.081,.019+.059*j),Vector3(.048,.021,.043),PALE,F.INOX,.006)
	k.cylinder(Vector3(.192,.084,.078),.068,.037,"a44a3a",12,F.ENAMEL)
	k.pop()
	k.orient(Vector3(.0,1.363,.0),Basis(X,-.125))
	_display(k,index)
	k.pop()
	k.pop()
	k.flush(self,scene._paint,scene._print)

func setup(scene,sim)->void:
	while not setup_step(scene,sim):pass

func setup_step(scene,sim)->bool:
	_site=scene
	var plan:Dictionary=sim.layout
	var points:=Plan.entrances(plan)
	if doors.size()<points.size():
		var i:=doors.size()
		var dir:=Plan.inward(i)
		var at:=points[i]-dir*.983
		# The local face is +Z. Both jambs must face the run-in lane.
		doors.append(_leaf(scene,sim.index,1.031,at,PI*.5*dir.x,"0"+str(i+1),false))
		return false
	var num:String="K" if sim.index==13 else ["07","02","04","R2","05","K","B1","P4","A07","K-07","B2","03"][sim.index]
	terminal=_leaf(scene,sim.index,1.745,Vector3(plan.get("gate_x",.0),0.,plan.bounds.position.y-.681),.0,num,true)
	if sim.index==11:terminal.get_parent().visible=false
	if sim.index in [7,8,9,11]:_console(scene,sim.index,plan.exit)
	if sim.index==0:
		pickup=Node3D.new()
		add_child(pickup)
		pickup.position=crate
		mount=Case.new().build(pickup,scene)
	return true

func update(sim,acquired:bool,leave:float=0.)->void:
	var lockdown:bool=sim.index>=6 and sim.index<=11 and sim.get("breached")==true and not sim.won
	var pulse:bool=lockdown and _site.reduced
	if lockdown and not pulse:pulse=fmod(sim.elapsed,2.16)<1.38
	for i in doors.size():
		var t:float=sim.door_times[i]
		var open:=smoothstep(.0,.26,t)*(1.-smoothstep(1.32,1.57,t))
		_lift(doors[i],open*2.64)
		signals[i].visible=t>.0 or pulse
	_lift(terminal,leave*2.77)
	if mount:mount.visible=not acquired
