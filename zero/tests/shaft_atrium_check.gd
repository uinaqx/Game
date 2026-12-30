## godot --headless --path game --script ../tests/shaft_atrium_check.gd [-- full]
## Exercise the rendered slab, lifting gear and three real approaches to the lock.
extends SceneTree

const Location=preload("res://world/location.gd")
const Layout=preload("res://world/layout.gd")
const Yard=preload("res://combat/infiltration.gd")
const Pilot=preload("pilot.gd")
const AXES:=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
const EAST:=[
	[7.37,3.15],[7.47,-3.53],[9.98,-4.64],[10.,-13.46],[9.51,-17.01],[9.41,-28.88],
	[9.83,-30.72],[2.01,-30.57],[2.,-35.05],[-5.98,-35.18],[-5.98,-42.1]]
const WEST:=[
	[-1.,-5.12],[-9.44,-5.12],[-9.19,-15.88],[-9.54,-29.59],[-6.44,-30.3],[-6.5,-40.93]]
var checks:=0
var problems:=0
var passes:=0

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		problems+=1
		if problems<16:printerr("FAIL ",note)

func session(level:int)->Yard:
	var sim:=Yard.new()
	sim.setup(8,level,{},Layout.map(8),773)
	return sim

func slab(site:Location)->void:
	var sim:=session(1)
	var holes:Array=site.plan.holes
	var deck:Mesh=site.get_node("Slab").mesh
	var footprint:=deck.get_aabb().size
	var expected:=footprint.x*footprint.z
	check(holes.size()==4,"four lift apertures")
	for rect:Rect2 in holes:
		expected-=rect.get_area()
		var c:=rect.get_center()
		check(not sim.space.clear(Vector3(c.x,.0,c.y)),"open shaft not walkable")
		check(not sim.space.can_run(Vector3(.0,.0,c.y),Vector3(signf(c.x)*9.5,.0,c.y)),"no sprint over shaft")
	for x:float in [-.91,-.54]:
		check(sim.space.can_run(Vector3(x,.0,-5.1),Vector3(x,.0,-29.8)),"continuous weighbridge")
	check(sim.space.can_run(Vector3(-10.,.0,-17.97),Vector3(10.,.0,-17.97)),"cross link")
	var actual:=.0
	var faces:=deck.get_faces()
	for i in range(0,faces.size(),3):
		var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
		actual+=(b-a).cross(c-a).length()*.5
		var p:=(a+b+c)/3.
		for hole:Rect2 in holes:
			check(not hole.has_point(Vector2(p.x,p.z)),"slab hides lift opening")
	check(absf(expected-actual)<.01,"complete walking deck")

func load_test(site:Location)->void:
	var spreader:=site.get_node_or_null("TransferHoist/Spreader") as Node3D
	var ropes:=site.get_node_or_null("TransferHoist/Ropes") as MeshInstance3D
	check(spreader!=null and ropes!=null,"travelling hoist mounted")
	if spreader==null or ropes==null:return
	site.seek(.0)
	var base:=spreader.position.y
	var top:=ropes.position.y+ropes.scale.y
	var low:=INF
	var rim:Rect2=site.plan.holes.front()
	for child in spreader.get_children():
		if child is MeshInstance3D:
			var box:AABB=child.global_transform*child.get_aabb()
			low=minf(low,box.position.y)
			check(rim.encloses(Rect2(box.position.x,box.position.z,box.size.x,box.size.z)),"load stays over well")
	check(low>site.plan.cam_y+.3 and low<INF,"suspended cargo clears camera at bottom stop")
	for quality in 3:
		site.set_quality(quality)
		for t in [5.2,1.6,6.8,9.21,13.2,14.5,3.01]:
			site.seek(t)
			check(ropes.scale.y>1. and is_equal_approx(ropes.position.y+ropes.scale.y,top),"head sheaves fixed")
			check(spreader.position.y>=base and spreader.position.y<top-3.5,"spreader within rail envelope")
		site.seek(5.2)
		check(spreader.position.y>base+2.5,"lifting stroke")
		site.reduced=true
		site.seek(5.2)
		check(is_equal_approx(spreader.position.y,base),"reduced motion")
		site.reduced=false
		site.seek(.0)
		check(is_equal_approx(spreader.position.y,base),"rewind")

func slip(level:int,hz:int,label:String,path:Array,delay:=.0)->void:
	var sim:=session(level)
	var waypoint:=0
	var peak:=.0
	sim.low=true
	for tick in 43*hz:
		if sim.at_exit():
			sim.use()
			break
		if sim.alert or sim.lost:break
		var move:=Vector2.ZERO
		var p:Vector3=sim.player.pos
		while tick>=roundi(delay*hz) and waypoint<path.size():
			var delta:=Vector2(path[waypoint][0]-p.x,path[waypoint][1]-p.z)
			if delta.length()<.23:
				waypoint+=1
				continue
			for axis:Vector2 in AXES:
				if delta.normalized().dot(axis)>.382:move+=axis
			break
		sim.tick(1./hz,move,Vector3.INF,{})
		peak=maxf(sim.suspicion,peak)
	var mark:="%s level=%d hz=%d %.2fs peak=%.2f"%[label,level,hz,sim.elapsed,peak]
	check(sim.won and sim.escaped and sim.alarms==0,mark+" spotted at "+str(sim.player.pos))
	check(sim.stats.shot==0 and sim.kills==0,mark+" silent")
	if sim.escaped:passes+=1
	print(mark," escaped=",sim.escaped)

func fight(level:int,hz:int,inherited:bool)->void:
	var sim:=session(level)
	var pilot:=Pilot.new()
	if inherited:
		sim.mobilize()
		check(sim.inherited and sim.breached and sim.alert and not sim.at_exit(),"alert carried to shaft")
	for tick in 65*hz:
		pilot.step(sim,1./hz)
		if sim.won or sim.lost:break
	var label:="fight level=%d hz=%d inherited=%s %.2fs kills=%d/%d"%[level,hz,inherited,sim.elapsed,sim.kills,sim.total]
	check(sim.won and sim.breached and not sim.escaped and sim.kills==sim.total,label)
	print(label," won=",sim.won)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var site:=Location.new()
	root.add_child(site)
	site.setup(8,1)
	slab(site)
	load_test(site)
	site.free()
	var full:bool="full" in OS.get_cmdline_user_args()
	for level in [1,2]:
		for hz in ([24,30,60] if full else [30]):
			slip(level,hz,"bridge",Layout.map(8).line)
			slip(level,hz,"east",EAST)
			# Let the crossing guard leave before turning at the switchboard.
			slip(level,hz,"west",WEST,3.2)
			fight(level,hz,false)
			fight(level,hz,true)
	print("Shaft atrium ",passes," quiet crossings, ",checks," checks, ",problems," failures")
	quit(int(problems>0))
