## godot --headless --path game --script ../tests/pilotage19.gd
## Test the reticle and breech against both the combat survey and the actual
## triangles. Include the opposite shoulder and the diagonal to the far post.
extends SceneTree
const Map=preload("res://front/pilotage.gd")
const Space=preload("res://combat/sim_space.gd")
const Ballistics=preload("res://combat/sim_ballistics.gd")
const Engagement=preload("res://combat/engagement.gd")
const Field=preload("res://front/field_scene.gd")
var plan:=Map.plan()
var space:=Space.new(plan,false)
var checks:=0
var mistakes:=0
var foes:=[]
var surfaces:={}
var shots:=Ballistics.new()

func _initialize()->void:
	_run.call_deferred()

func _check(test:bool,tag:String)->void:
	checks+=1
	if test:return
	mistakes+=1
	if mistakes<20:printerr("FAIL ",tag)

func _walk(start:Vector3,dest:Vector3)->void:
	_check(space.clear(dest),"footprint "+str(dest))
	var point:=start
	for i in 24:
		var next:=space.corner(point,dest)
		if not space.can_run(point,next):break
		if next==dest:return
		point=next
	_check(false,"walk %s to %s"%[start,dest])

func _sight(a:Vector3,b:Vector3)->void:
	for surface in surfaces:
		var contact:Dictionary=surfaces[surface].intersect_segment(a,b)
		_check(contact.is_empty(),"%s from %s to %s near %s"%[surface,a,b,contact.get("position",null)])

func _targets(at:Vector3,ids:Array)->void:
	for id:int in ids:
		var body:=shots.targets.pose(foes[id])
		for point:Vector3 in [body.sternum,body.head*Vector3(0.,.121,0.)]:
			var forward:=at.direction_to(point.slide(Vector3.UP))
			var side:=forward.cross(Vector3.UP)
			for hand:float in [-1.,1.]:
				var shoulder:=at+Vector3.UP*2.12+side*.91*hand-forward*2.48
				var eye:=at+Vector3.UP*1.575+side*.145*hand
				for camera:Vector3 in [shoulder,eye]:
					_check(space.cast(camera,point).zone=="miss","clear camera from %s to %s"%[camera,point])
					_sight(camera,point)
				var player:={"pos":at,"hand":"sniper","mount":hand,"yaw":.0}
				shots.prepare(space,foes,player,eye,eye.direction_to(point),-1,Vector3.INF)
				var hit:=shots.trace(space,foes)
				_check(hit.target==id and not hit.obstructed,"hit %d from %s, got %s"%[id,at,hit.zone])
				_sight(shots._start,hit.point)

func _covered(at:Vector3)->void:
	for id in [6,7]:
		var body:=shots.targets.pose(foes[id])
		for point:Vector3 in [body.sternum,body.head*Vector3(0.,.125,0.)]:
			var forward:=at.direction_to(point.slide(Vector3.UP))
			var side:=forward.cross(Vector3.UP)
			for hand:float in [-1.,1.]:
				var shoulder:=at+Vector3.UP*2.12+side*.91*hand-forward*2.48
				var eye:=at+Vector3.UP*1.575+side*.145*hand
				for camera:Vector3 in [shoulder,eye]:
					var hidden:bool=space.cast(camera,point).zone=="cover"
					_check(hidden,"second guard exposed to camera from %s to %s"%[camera,point])
					var hit:Dictionary=surfaces[&"Shell"].intersect_segment(camera,point)
					_check(not hit.is_empty(),"mesh silhouette from %s to %s"%[camera,point])
				var player:={"pos":at,"hand":"sniper","mount":hand,"yaw":.0}
				shots.prepare(space,foes,player,Vector3.INF,Vector3.ZERO,id,point)
				_check(shots.trace(space,foes).zone=="cover","early shot from %s to %s"%[at,id])

func _motion()->void:
	var field:=Field.new()
	root.add_child(field)
	field.setup(20,3,Map.new())
	field.split_view(true)
	field.seek(8.7)
	field.react(1,false)
	var radar:Basis=field.get_node("PilotRadar").basis
	_check(field.get_node("Halt").visible,"red signal while waiting")
	field.seek(9.4)
	_check(not radar.is_equal_approx(field.get_node("PilotRadar").basis),"radar sweeping")
	field.react(2,false)
	field.seek(10.15)
	var partway:float=field.get_node("Barrier").rotation.z
	_check(partway>.04 and partway<1.5,"barrier easing")
	_check(field.get_node("Halt").visible,"stop traffic during lift")
	field.set_quality(0)
	_check(is_equal_approx(field.get_node("Barrier").rotation.z,partway),"angle survives battery rebuild")
	field.reduced=true
	field.seek(10.37)
	_check(is_equal_approx(field.get_node("Barrier").rotation.z,smoothstep(.0,1.9,10.37-9.4)*1.51),"boom still easing in steady mode")
	_check(field.get_node("Halt").visible,"no early green signal")
	var rig:Vector3=field.get_node("Spreader").position
	field.seek(11.6)
	_check(rig==field.get_node("Spreader").position,"stationary spreader")
	_check(field.get_node("Barrier").rotation.z>1.5 and field.get_node("Proceed").visible,"clear road in steady mode")
	_check(is_zero_approx(field.get_node("PilotRadar").rotation.y),"steady radar")
	field.reduced=false
	field.set_quality(3)
	field.seek(12.2)
	_check(field.get_node("Proceed").visible and not field.get_node("Halt").visible,"opened after rebuild")
	_check(field.get_node("Barrier").rotation.z>1.5,"open on both screens")
	var bar:=field.get_node("Barrier") as MeshInstance3D
	var extent:AABB=bar.transform*bar.get_aabb()
	_check(extent.end.x<Map.ROAD_X-1.65,"boom clears rescue vehicle")
	field.seek(10.15)
	_check(is_equal_approx(bar.rotation.z,partway),"deterministic rewind")
	field.react(0,false)
	_check(is_zero_approx(bar.rotation.z) and field.get_node("Halt").visible,"retry locks gate")
	field.free()

func _run()->void:
	for group in plan.groups:
		for at:Vector3 in group:
			_check(space.clear(at),"guard footing "+str(at))
			_walk(at,plan.exit)
			var f:=Engagement._person(foes.size()+1,"guard",at,90.,"sniper")
			f.kind="marksman"
			f.action="aim"
			foes.append(f)
	for slot in 2:
		_walk(plan.spawn,plan.stations[0][slot])
		_walk(plan.stations[0][slot],plan.relay[slot])
		_walk(plan.relay[slot],plan.stations[1][slot])
		_walk(plan.stations[1][slot],plan.exit)
	for tier in [0,3]:
		var survey:=Field.survey(20,tier,Map.new())
		var meshes:Dictionary=survey.kit.bake()
		surfaces.clear()
		for key in meshes:
			if key==&"Detail" and tier==0:continue
			var surface:=TriangleMesh.new()
			_check(surface.create_from_faces(meshes[key].get_faces()),"build "+str(key))
			surfaces[key]=surface
		for pair in plan.handles:
			for grip:Vector3 in pair:
				var found:=false
				for sheet in surfaces.values():
					var top:=grip+Vector3.BACK*.08
					var base:=grip-Vector3.BACK*.08
					var hit:Dictionary=sheet.intersect_segment(top,base)
					if not hit.is_empty():found=true
				_check(found,"grip geometry at %s tier %d"%[grip,tier])
		# Keep the entire travelling envelope clear of bridge supports, masts
		# and signal lamps, even on the approach outside the squad area.
		for offset:float in [-1.52,-.85,.0,.85,1.52]:
			for h:float in [.12,1.35,2.48,3.31]:
				var p:=Vector3(Map.ROAD_X+offset,Map.ROAD_Y+h,0.)
				_sight(p+Vector3.BACK*43.,p+Vector3.FORWARD*182.)
		for place:Vector3 in [plan.spawn,plan.spawn+Vector3(-2.05,0.,-1.42),plan.stations[0][0],plan.stations[0][1]]:
			_targets(place,[0,1])
			for other in plan.groups[2]:
				_check(not space.can_shoot(place,other),"watch room covers %s to %s"%[place,other])
		for lane:Vector3 in plan.stations[0]:
			for z in 38:
				var at:=lane-Vector3.BACK*z
				if space.clear(at):_covered(at)
		for place:Vector3 in plan.relay:
			_targets(place,[6,7])
	_motion()
	print("Pilot station: ",checks," checks, ",mistakes," issues")
	quit(int(mistakes>0))
