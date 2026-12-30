## godot --headless --path game --script ../tests/innerlab_check.gd
## tests/bunker_paths.gd -- full 11 exercises the silent path at 24/30/60 Hz.
## Here we also test the other approaches and arrival after a floor alarm.
extends SceneTree

const Site=preload("res://world/location.gd")
const Lab=preload("res://world/innerlab.gd")
const Map=preload("res://world/layout.gd")
const Sim=preload("res://combat/infiltration.gd")
const Pilot=preload("pilot.gd")
var checks:=0
var errors:=0

func check(valid:bool,label:String)->void:
	checks+=1
	if not valid:
		errors+=1
		printerr("Inner lab: ",label)

func path(sim:Sim,label:String,points:Array)->void:
	var start:Vector3=sim.layout.spawn
	for point:Vector2 in points:
		var end:=Vector3(point.x,0.,point.y)
		check(sim.space.clear(end) and sim.space.can_run(start,end),label+" blocked leg "+str(start)+" to "+str(end))
		start=end
	check(sim.space.can_run(start,sim.layout.exit),label+" cannot reach reader")

func routes(sim:Sim)->void:
	var west:=[]
	for p in sim.layout.line:west.append(Vector2(p[0],p[1]))
	path(sim,"service aisle",west)
	var entry:=[Vector2(-1.,1.6),Vector2(-1.,-6.2)]
	var rear:=[Vector2(3.25,-29.36),Vector2(1.45,-29.6),Vector2(1.45,-36.4)]
	path(sim,"inside ring",entry+[Vector2(3.25,-9.6),Vector2(3.25,-26.4)]+rear)
	path(sim,"east aisle",entry+[Vector2(11.68,-7.98),Vector2(11.68,-28.54)]+rear)
	check(not sim.space.can_run(sim.layout.spawn,sim.layout.exit),"unobstructed straight shortcut")
	for i in sim._ports.size():
		var a:Vector3=sim._ports[i]
		check(sim.space.clear(a) and sim.space.can_run(a,a+Vector3.RIGHT*signf(-a.x)*2.55),"support door "+str(i))
	var muzzle:=Vector3(0.,1.36,-9.4)
	var hit:=sim.space.cast(muzzle,Vector3(0.,1.36,-29.))
	check(hit.zone=="cover" and is_equal_approx(hit.point.z,Lab.HUB.z+2.27),"archive shields opposite side")
	check(sim.space.cast(muzzle-Vector3.UP*.54,Vector3(0.,.82,-14.)).point.z>-11.,"low bench shields crouching player")
	check(sim.space.cast(Vector3(1.45,1.5,-30.),Vector3(1.45,1.5,-35.)).zone=="miss","primary door")
	check(sim.space.cast(Vector3(-9.14,1.5,-30.),Vector3(-9.14,1.5,-35.)).zone=="miss","service door")

func visual()->void:
	var survey:=Site.survey(11)
	var k=survey.kit
	check(k._stack.is_empty(),"unbalanced mesh frame")
	var count:=0
	for sheet in k.components:
		count+=sheet.idx.size()/3
		var finite:=true
		for v:Vector3 in sheet.points:
			if not v.is_finite():finite=false;break
		check(finite,"nonfinite vertex")
	check(k.structure.idx.size()<85000*3 and count<150000,"mesh budget")
	check(survey.indices>=23*36 and survey.indices<k.structure.idx.size(),"hit face range")
	var site:=Site.new()
	Site.commit(site.geography,survey)
	root.add_child(site)
	site.setup(11,0)
	var cart:=site.get_node_or_null("TransferCart") as MeshInstance3D
	check(cart!=null and cart.mesh!=null,"moving archive carrier")
	if cart:
		var start:=cart.position
		site.seek(3.8)
		cart._process(.0)
		var mid:=cart.position
		check(start.distance_to(mid)>2.,"shuttle leaves station")
		check(is_equal_approx(Vector2(mid.x,mid.z-Lab.HUB.z).length(),5.188),"rail radius")
		cart._process(.42)
		check(cart.position==mid,"paused without simulation ticks")
		site.reduced=true
		site.seek(11.)
		cart._process(.1)
		check(cart.position==start,"parked in reduced motion")
	site.free()

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var sim:=Sim.new()
	sim.setup(11,1,{},Map.map(11),753)
	routes(sim)
	visual()
	for level in 3:
		sim=Sim.new()
		sim.setup(11,level,{},Map.map(11),753)
		sim.mobilize()
		check(sim.alert and sim.breached and sim.inherited and sim.notice_left>0.,"carried alarm")
		var pilot:=Pilot.new()
		for frame in 1800:
			pilot.step(sim,1./30.)
			if sim.won or sim.lost:break
		check(sim.won and not sim.lost and not sim.escaped,"combat, difficulty "+str(level))
		print("Inner lab combat ",level,"  ",snappedf(sim.elapsed,.01),"s  kills ",sim.kills)
	print("Inner lab ",checks," checks, ",errors," failures")
	quit(int(errors>0))
