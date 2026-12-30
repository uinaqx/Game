## godot --headless --path game --script ../tests/lockport_check.gd [-- full]
## Check both foot routes, the water cutouts, the four reinforcement gates
## and a full firefight using only player input after the simulation starts.
extends SceneTree
const Port=preload("res://world/lockport.gd")
const Site=preload("res://world/location.gd")
const Map=preload("res://world/layout.gd")
const Mission=preload("res://combat/infiltration.gd")
const Pilot=preload("pilot.gd")
const EAST:=[[1.,-11.5],[4.33,-14.22],[8.21,-16.76],[11.655,-17.48],[11.844,-21.26],
	[9.125,-21.362],[9.02,-25.99],[5.69,-25.99],[5.84,-36.1],[5.6,-42.16]]
const AXES:=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
var checks:=0
var failures:=0
var escapes:=0
var fights:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<20:printerr("FAIL ",what)
	failures+=1

func mission(level:int)->Mission:
	var sim:=Mission.new()
	sim.setup(6,level,{},Map.map(6),753)
	return sim

func geometry()->void:
	var sim:=mission(1)
	var layout:=sim.layout
	check(layout.holes.size()==3 and layout.water_level==Port.SEA,"three sea passages")
	var deck:=Site._deck(layout.holes)
	var faces:=deck.get_faces()
	var dry:=.0
	var wet:=.0
	for j in range(0,faces.size(),3):
		dry+=.5*(faces[j+1]-faces[j]).cross(faces[j+2]-faces[j]).length()
	for r:Rect2 in layout.holes:
		wet+=r.get_area()
		for i in 7:
			for j in 9:
				var uv:=r.position+Vector2((i+.5)/7.,(j+.5)/9.)*r.size
				var at:=Vector3(uv.x,.0,uv.y)
				check(not sim.space.clear(at),"walking on water at "+str(at))
	check(absf(32.*64.-wet-dry)<.002,"dry area tracks water cuts")
	check(sim._ports.size()==4,"four working side shutters")
	for i in sim._ports.size():
		var p:Vector3=sim._ports[i]
		check(sim.space.clear(p) and sim.space.can_run(p,p+sim.Plan.inward(i)*2.5),"reinforcement gate "+str(i))
	var center:=Vector3(Port.GATE,.0,-39.4)
	for i in 32:
		var eye:=center+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/32.)*2.4
		check(sim.space.can_run(center,eye),"splinter camera clearance")
	var site:=Site.survey(6)
	check(site.kit._stack.is_empty() and site.kit.frame==Transform3D.IDENTITY,"restored model matrix")
	check(site.indices>0 and site.indices<=12288*3,"impact mesh budget")
	# Verify deck and water together, including the clock used in cutscenes.
	var shell:=Site.new()
	shell._paint=ShaderMaterial.new()
	shell._paint.shader=Site.Coating
	var surface:=Port.sea(shell) as Port.Tide
	var water_faces:=surface.mesh.get_faces()
	check(is_equal_approx(surface.position.y,layout.water_level),"water and impacts share the same elevation")
	var footprint:=.0
	for j in range(0,water_faces.size(),3):
		var mid:=(water_faces[j]+water_faces[j+1]+water_faces[j+2])/3.
		if Rect2(-16.,-54.,32.,64.).has_point(Vector2(mid.x,mid.z)):
			footprint+=.5*(water_faces[j+1]-water_faces[j]).cross(water_faces[j+2]-water_faces[j]).length()
	check(absf(wet-footprint)<.002,"open water covers exactly the cut portion of deck")
	for tier in [1,0,2]:
		shell.quality=tier
		surface.seek(2.14,false)
		check(surface.paint.get_shader_parameter("economy")==(tier==0),"water detail level")
		check(surface.paint.get_shader_parameter("tide")>2.,"water motion")
		surface.seek(2.415,true)
		check(surface.paint.get_shader_parameter("tide")==.0,"reduced motion")
	shell.free()
	var base:=water_faces.size()/3
	var fine:=0
	for layer in site.kit.components:
		if layer==site.kit.fine:fine=layer.idx.size()/3
		else:base+=layer.idx.size()/3
	check(base<=36000 and base+fine<=64000,"harbor mesh budget")
	print("Deck ",snappedf(dry,.01)," m², sea ",snappedf(wet,.01)," m², faces ",base," / ",base+fine)

func silent(level:int,hz:int,east:bool)->void:
	var sim:=mission(level)
	var route:Array=EAST if east else sim.layout.line
	var step:=0
	var peak:=.0
	sim.low=true
	for tick in 34*hz:
		if sim.alert or sim.lost:break
		if sim.at_exit():
			check(not sim.prompt().is_empty(),"F at personnel hatch")
			sim.use()
			break
		var pos:Vector3=sim.player.pos
		var axis:=Vector2.ZERO
		while step<route.size():
			var delta:=Vector2(route[step][0]-pos.x,route[step][1]-pos.z)
			if delta.length()<.23:
				step+=1
				continue
			for v in AXES:
				if v.dot(delta.normalized())>.382:axis+=v
			break
		sim.tick(1./hz,axis,Vector3.INF,{})
		peak=maxf(peak,sim.suspicion)
	var tag:="%s d%d %d Hz %.2fs @ %s"%["east" if east else "west",level,hz,sim.elapsed,sim.player.pos]
	check(sim.won and sim.escaped and sim.alarms==0 and not sim.breached,tag+" undetected")
	check(sim.stats.shot==0 and sim.kills==0,tag+" no fire or takedowns")
	check(sim.elapsed>19. and sim.elapsed<30.,tag+" route duration")
	if sim.escaped:escapes+=1
	print(tag," peak ",snappedf(peak,.01)," alarms ",sim.alarms)

func firefight(level:int,inherited:bool)->void:
	var sim:=mission(level)
	if inherited:sim.mobilize()
	var pilot:=Pilot.new()
	for tick in 30*84:
		pilot.step(sim,1./30.)
		if sim.lost or sim.won:break
	var tag:="combat d%d inherited %s %.2fs"%[level,inherited,sim.elapsed]
	check(sim.won and sim.breached and sim.inherited==inherited and not sim.escaped,tag+" reached ceasefire")
	check(sim.alarms==1 and sim.alerts_cleared==0,tag+" persistent alarm")
	check(sim.kills>4 and sim.stats.shot>0,tag+" fight reserves")
	if sim.won:fights+=1
	print(tag," kills ",sim.kills," HP ",sim.player.hp)

func _initialize()->void:
	var full:bool="full" in OS.get_cmdline_user_args()
	geometry()
	for level in ([0,1,2] if full else [1,2]):
		for hz in ([24,30,60] if full else [30]):
			for east in [false,true]:silent(level,hz,east)
		firefight(level,false)
		if full:firefight(level,true)
	print("Lockport ",checks," checks, ",escapes," undetected, ",fights," firefights, ",failures," failures")
	quit(int(failures>0))
