## Run with --headless --path game --script ../tests/cistern_check.gd.
## Add -- full for all frame rates, weapon variants and inherited alarms.
extends SceneTree
const Cistern=preload("res://world/cistern.gd")
const Map=preload("res://world/layout.gd")
const Stage=preload("res://world/location.gd")
const Pressure=preload("res://combat/infiltration.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Surface=preload("res://combat/impact_surface.gd")
const Pilot=preload("pilot.gd")
const AXES:=[Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]
# Let the western sentry clear the first lock, slip between the
# condensers and round the outside of the live switchgear on the east.
const SERVICE_ROUTE:=[
	[-2.875,.45],[-2.99,-2.29],[-4.43,-3.55],[-4.12,-6.69],[-3.12,-8.81],
	[-2.42,-12.9],[-.42,-17.61],[.39,-20.74],[.35,-22.34],[1.23,-24.29],
	[1.14,-26.91],[3.618,-27.743],[5.522,-28.19],[5.622,-31.7],
	[7.831,-31.552],[8.721,-32.024],[9.122,-34.91],[8.66,-36.42],
	[6.22,-36.46],[2.146,-39.7]
]
var checks:=0
var errors:=0
var passed:=0
var contacts:=0
var full:=false
var layout:=Map.map(9)

func _initialize()->void:run.call_deferred()
func test(pass_condition:bool,detail:String)->void:
	checks+=1
	if not pass_condition:
		if errors<18:printerr("FAIL cistern ",detail)
		errors+=1

func survey()->void:
	var sample:=Stage.survey(9)
	var k=sample.kit
	test(k._stack.is_empty() and k.frame.is_equal_approx(Transform3D.IDENTITY),"transforms restored")
	test(k.layer==k.structure and k.components.size()==4,"batch count")
	test(sample.indices>0 and sample.indices<=Surface.MAX_FACES*3,"contact budget")
	test(k.structure.idx.size()/3<=27000,"shadow budget")
	var count:=0
	for part in k.components:
		test(part.points.size()==part.normals.size() and part.points.size()==part.colors.size() and part.points.size()==part.uv.size(),"attribute count")
		test(part.idx.size()%3==0 and part.points.size()>0,"complete triangles")
		count+=part.idx.size()/3
	test(count<=69500 and count-k.fine.idx.size()/3<=41300,"room geometry limits")
	equipment(sample)
	if full:camera_clear()
	test(k.lamps.size()<138 and k.lamps.size()>20,"practical lights")
	for lamp in k.lamps:test(lamp[0].is_finite() and lamp[2]>0.,"practical coordinates")
	var s:=Pressure.new()
	s.setup(9,1,{},layout,753)
	test(layout.exit.is_equal_approx(s.exit_point()),"power terminal")
	test(layout.blocks.size()>=18 and s.paths.size()==4,"rooms and loops")
	test(s.space.clear(layout.spawn) and s.space.clear(layout.exit),"free endpoints")
	test(not s.space.can_run(layout.spawn,layout.exit),"dog-leg route")
	# Both pressure leaves in each transverse wall lead to a real branch.
	for g:Vector2 in [Vector2(-5.47,-5.13),Vector2(6.23,-5.13),Vector2(-9.13,-15.27),
			Vector2(-.638,-15.27),Vector2(-8.325,-29.68),Vector2(6.095,-29.68)]:
		var v:=Vector3(g.x,.0,g.y)
		test(s.space.can_run(v+Vector3.BACK*1.287,v+Vector3.FORWARD*1.287),"threshold blocked %s"%g)
	for i in layout.blocks.size():
		var a:Rect2=layout.blocks[i].rect
		for j in i:test(not a.grow(-.001).intersects(layout.blocks[j].rect),"overlap %s/%s"%[i,j])
	for loop in s.paths:
		for j in loop.size():
			test(loop[j].distance_to(loop[j-1])>1. and s.space.can_run(loop[j],loop[j-1]),"blocked patrol")
	var doors:=Plan.entrances(layout)
	for i in doors.size():
		var d:=doors[i]+Plan.inward(i)*2.51
		test(s.space.can_run(doors[i],d) and s.space.clear(d),"side door "+str(i))
	for route in [layout.line,SERVICE_ROUTE]:
		var prev:Vector3=layout.spawn
		for v in route:
			var dest:=Vector3(v[0],.0,v[1])
			test(s.space.can_run(prev,dest),"bad corner %s to %s"%[prev,dest])
			prev=dest
	print("Cistern triangles ",count," battery ",count-k.fine.idx.size()/3," patrol nodes ",s.space.corners.size())

func equipment(sample:Dictionary)->void:
	var site:=Stage.new()
	root.add_child(site)
	Stage.commit(site.geography,sample)
	site.setup(9,1)
	var drops:=site.get_node_or_null("Condensate") as Cistern.Drips
	test(drops!=null and drops.cast_shadow==0,"transparent batch")
	if drops:
		test(drops.mesh.surface_get_array_index_len(0)==(7*Cistern.SEEPS.size()+4)*6,"one pane and water sheet")
		for point:Vector4 in Cistern.SEEPS:
			test(drops.custom_aabb.has_point(Vector3(point.x,point.y,point.z)),"pipe bounds")
			test(drops.custom_aabb.has_point(Vector3(point.x,.0,point.z)),"splash bounds")
		site.seek(.91)
		drops._process(.0)
		test(is_equal_approx(drops.last,.91),"clock stays with room")
		site.reduced=true
		site.seek(4.23)
		drops._process(.0)
		test(drops.last==.0 and drops.old_motion==.0,"reduced motion")
		site.reduced=false
		drops._process(.0)
		test(is_equal_approx(drops.last,4.23) and drops.old_motion==1.,"resume")
	var projection:=Surface.new()
	projection.load_map(layout,site,1)
	test(projection._faces!=null,"ray mesh allocated")
	for mark in [
		[Vector3(.9,2.32,-4.64),"concrete"],
		[Vector3(-4.36,1.62,-19.23),"steel"],
		[Vector3(-2.57,1.78,-32.5),"glass"],
		[Vector3(.46,1.84,-32.5),"glass"],
		[Vector3(6.7,.63,-32.49),"steel"]]:
		var p:Vector3=mark[0]
		var shot:=projection.contact(p,p+Vector3.BACK*2.,{})
		test(shot.get("key")==mark[1] and shot.get("stain",false),"contact response %s at %s"%[mark[1],p])
		test(shot.get("point",Vector3.INF).distance_to(p)<.3,"impact projection at %s"%p)
	projection.quality(0)
	test(projection._faces==null,"battery releases ray mesh")
	site.free()

func camera_clear()->void:
	# Only the hand-built pressure walls and machinery are in this batch.
	# No fitting at eye height may stand outside the camera's standoff.
	var k:=Cistern.K.new()
	k.configure(9,1)
	Cistern.new().build(k,layout.duplicate(true))
	var safe:Array[Rect2]=[]
	for b in layout.blocks:safe.append(b.rect.grow(.18))
	for layer in k.components:
		for point:Vector3 in layer.points:
			if point.y<=.047 or point.y>layout.cam_y:continue
			var p:=Vector2(point.x,point.z)
			if not layout.bounds.has_point(p):continue
			var near:=false
			for box:Rect2 in safe:
				if box.has_point(p):
					near=true
					break
			if not near:
				test(false,"free-standing camera obstruction at %s"%point)
				return
	test(true,"camera standoff")

func stealth(level:int,hz:int,blade:bool,service:bool)->void:
	var sim:=Pressure.new()
	sim.setup(9,level,{},layout,753)
	var path:Array=SERVICE_ROUTE if service else layout.line
	var hold:=ceili(1.2*hz) if service else 0
	var step:=0
	var peak:=.0
	if blade:sim.press("knife")
	sim.low=true
	for tick in 34*hz:
		if sim.alert or sim.lost:break
		if sim.at_exit():
			test(not sim.prompt().is_empty() and sim.gate_near(),"prompt")
			sim.use()
			break
		var axis:=Vector2.ZERO
		var p:Vector3=sim.player.pos
		while tick>=hold and step<path.size():
			var delta:=Vector2(path[step][0]-p.x,path[step][1]-p.z)
			if delta.length()<.23:step+=1;continue
			for v in AXES:
				if delta.normalized().dot(v)>.382:axis+=v
			break
		sim.tick(1./hz,axis,Vector3.INF,{})
		peak=maxf(peak,sim.suspicion)
	test(sim.won and sim.escaped and sim.alarms==0 and not sim.breached,"silent arrival %s/%s service %s at %s peak %s"%[hz,level,service,sim.player.pos,peak])
	test(sim.kills==0 and sim.stats.shot==0,"no contact")
	test(sim.elapsed>=19. and sim.elapsed<33. and peak<.86,"time and exposure margin")
	if sim.won:passed+=1

func front(level:int,inherited:bool)->void:
	var sim:=Pressure.new()
	sim.setup(9,level,{},layout,753)
	if inherited:
		sim.mobilize()
		test(sim.alert and sim.breached and sim.notice_left>.0,"inherited lock")
	var pilot:=Pilot.new()
	var previous:=0
	var back:=0
	for t in 3600:
		pilot.step(sim,1./30.)
		if sim.foes.size()>previous and previous>0:back+=1
		previous=sim.foes.size()
		if sim.won or sim.lost:break
	test(sim.won and sim.kills==sim.total and sim.kills==11,"clear %s inherited %s pos %s"%[level,inherited,sim.player.pos])
	test(sim.breached and back==7 and not sim.escaped,"alarm, reserves, and gate")
	test(sim.alerts_cleared==0 and sim.inherited==inherited,"no stealth reset")
	if sim.won:contacts+=1

func run()->void:
	full="full" in OS.get_cmdline_user_args()
	survey()
	for level in ([0,1,2] if full else [1,2]):
		for rate in ([24,30,60] if full else [30]):
			for service in [false,true]:
				for knife in ([false,true] if full else [false]):stealth(level,rate,knife,service)
		front(level,false)
		if full or level==2:front(level,true)
	print("Cistern ",checks," checks, ",passed," full bypasses, ",contacts," assaults, ",errors," errors")
	quit(int(errors!=0))
