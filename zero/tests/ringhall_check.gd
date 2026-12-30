## godot --headless --path game --script ../tests/ringhall_check.gd [-- full]
## The usual bunker_paths walk uses the west files. This test also slips
## behind the desk guard and follows the eastern observation windows.
extends SceneTree

const Site=preload("res://world/ringhall.gd")
const Map=preload("res://world/layout.gd")
const Kit=preload("res://world/fabric.gd")
const Fixtures=preload("res://world/fixtures.gd")
const Sim=preload("res://combat/infiltration.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Pilot=preload("pilot.gd")
const AXES:=[Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]
const EAST:=[[4.18,2.2],[4.27,-8.06],[5.66,-11.58],[5.66,-27.52],
		[1.28,-27.52],[1.92,-32.24],[7.14,-35.6],[9.02,-35.6]]
var layout:=Map.map(10)
var checks:=0
var failures:=0

func check(ok:bool,reason:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<16:printerr("FAIL f10 ",reason)

func fresh(difficulty:int)->Sim:
	var sim:=Sim.new()
	sim.setup(10,difficulty,{},layout,457)
	return sim

func survey()->void:
	var s:=fresh(1)
	var sp:=s.space
	check(s.boss==3 and s.foes[3].kind=="warden","warden is the fourth patrol")
	check(s.exit_point()==s.foes[3].pos and not s.at_exit(),"receiver belongs to the warden")
	check(sp.clear(layout.spawn) and sp.clear(layout.exit),"clear endpoints")
	check(not sp.can_shoot(layout.spawn,s.foes[3].pos),"warden cannot be sniped through the lobby")
	check(layout.holes.size()==1 and Site.SHAFT.encloses(layout.holes[0]),"well is below a guarded rim")
	check(not sp.can_run(Vector3(.0,.0,-11.45),Vector3(.0,.0,-27.33)),"no movement across the void")
	for x in [-10.15,-5.46,5.68,10.87]:
		var a:=Vector3(x,.0,-12.035)
		var b:=Vector3(x,.0,-26.667)
		check(sp.clear(a) and sp.clear(b) and sp.can_run(a,b),"long gallery at x="+str(x))
	for side:float in [-1.,1.]:
		var lip:=Site.SPLIT+Vector3.RIGHT*side*(Site.SHAFT.size.x*.5+.682)
		var desk:=Vector3(0.,.0,-1.4+side*1.318)
		check(sp.clear(lip) and sp.crouchable(lip),"usable balustrade")
		check(sp.clear(desk) and sp.crouchable(desk),"usable reception desk")
	for gallery in [[-10.15,-5.46],[5.68,10.87]]:
		var a:=Vector3(gallery[0],1.51,-16.)
		var b:=Vector3(gallery[1],1.47,-16.)
		check(sp.cast(a,b).zone=="cover","private aisle has opaque cover")
	for height:float in [.8,1.5]:
		var a:=Vector3(-5.46,height,-17.)
		var b:=Vector3(5.68,height,-17.)
		check(sp.cast(a,b).zone==("miss" if height>1.14 else "cover"),"height of gallery crossfire")
	for i in layout.blocks.size():
		var r:Rect2=layout.blocks[i].rect
		for j in i:check(not r.grow(-.001).intersects(layout.blocks[j].rect),"overlapping blocks")
		var c:=Vector2(Site.WARDEN_MARK.x,Site.WARDEN_MARK.z)
		check(c.distance_to(c.clamp(r.position,r.end))>4.2,"clear floor for the receiver cinematic")
	var ports:=Plan.entrances(layout)
	check(ports.size()==4,"four shutters")
	for i in ports.size():
		var dest:=ports[i]+Plan.inward(i)*2.5
		check(sp.clear(ports[i]) and sp.can_run(ports[i],dest),"unobstructed arrival "+str(i))
	for path in [layout.line,EAST]:
		var prev:Vector3=layout.spawn
		for waypoint in path:
			var next:=Vector3(waypoint[0],.0,waypoint[1])
			check(sp.clear(next) and sp.can_run(prev,next),"blocked approach "+str(next))
			prev=next

func geometry()->void:
	var k:=Kit.new()
	k.configure(10,1)
	Fixtures.new().build(k,layout)
	var starts:=[]
	for part in k.components:starts.append(part.points.size())
	Site.new().build(k,layout)
	check(k.frame.is_equal_approx(Transform3D.IDENTITY) and k._stack.is_empty(),"no transform leak")
	check(k.layer==k.structure and k.lamps.size()<=40,"restored kit and practical count")
	var tris:=0
	var low:float=INF
	var high:float=-INF
	var seen:={}
	var bad:=0
	var solids:Array[Rect2]=[]
	for b in layout.blocks:solids.append(b.rect.grow(.123))
	for i in k.components.size():
		var part:Kit.Sheet=k.components[i]
		tris+=part.idx.size()/3
		check(part.idx.size()%3==0 and not part.idx.is_empty(),"complete triangles")
		check(part.points.size()==part.normals.size() and part.colors.size()==part.uv.size() and part.uv.size()==part.points.size(),"matching vertex data")
		# A separate decorative prop may not obstruct movement or the
		# shoulder camera in an aisle that the collision survey calls clear.
		for n in range(starts[i],part.points.size()):
			var p:Vector3=part.points[n]
			low=minf(low,p.y)
			high=maxf(high,p.y)
			if p.y<=.041 or p.y>=2.811:continue
			var flat:=Vector2(p.x,p.z)
			if not layout.bounds.has_point(flat):continue
			var found:=false
			for j in solids.size():
				if not solids[j].has_point(flat):continue
				seen[j]=true
				found=true
				break
			if not found:
				if bad<3:printerr("geometry outside cover ",p)
				bad+=1
	for j in layout.blocks.size():
		if layout.blocks[j].type!="planter":check(seen.has(j),"collision block "+str(j)+" has visible geometry")
	check(bad==0,"occupied aisle vertices "+str(bad))
	check(low< -12. and high>=13.,"deep well and skylight")
	var economy:=tris-k.fine.idx.size()/3
	check(economy<=30000 and tris<=51000,"triangle budgets")
	print("f10 geometry ",tris," triangles, battery ",economy,", ceiling ",high,", depth ",low)

func approach(difficulty:int,hz:int,east:bool)->void:
	var s:=fresh(difficulty)
	var path:Array=EAST if east else layout.line
	var step:=0
	var grabbed:=false
	var detail:="approach %s d%d @ %dHz "%["east" if east else "west",difficulty,hz]
	s.low=true
	for t in 38*hz:
		if s.alert or s.lost:break
		if s.at_exit():
			check(s.prompt()==s.TASK[4] and s.gate_near(),detail+"receiver prompt")
			s.use()
			break
		if not grabbed and s.behind()==s.boss:
			check(s.prompt()=="无声制服",detail+"grapple prompt")
			s.use()
			grabbed=true
		var dir:=Vector2.ZERO
		# Leave just as the lobby guard turns north.
		if east and t<roundi(2.733*hz):
			s.tick(1./hz,dir,Vector3.INF,{})
			continue
		while not grabbed and step<path.size():
			var at:=Vector2(s.player.pos.x,s.player.pos.z)
			var delta:=Vector2(path[step][0],path[step][1])-at
			if delta.length()<.23:
				step+=1
				continue
			for axis in AXES:
				if delta.normalized().dot(axis)>.382:dir+=axis
			break
		s.tick(1./hz,dir,Vector3.INF,{})
	check(grabbed and s.escaped and s.won and not s.breached and s.alarms==0,detail+"alarm at "+str(s.player.pos))
	check(s.kills==1 and s.stats.quiet==1 and s.stats.shot==0,detail+"only subdue the warden")
	check(s.exit_point().distance_to(Site.WARDEN_MARK)<(4.2 if east else .55),detail+"cinematic clearance")
	print("f10 ",detail,snappedf(s.elapsed,.01),"s ",s.exit_point())

func fight(difficulty:int,hz:int,inherited:bool)->void:
	var s:=fresh(difficulty)
	if inherited:s.mobilize()
	var pilot:=Pilot.new()
	var furthest:float=s.player.pos.z
	for t in 95*hz:
		if s.won or s.lost:break
		pilot.step(s,1./hz)
		furthest=minf(furthest,s.player.pos.z)
	var detail:="fight d%d @ %dHz inherited=%s "%[difficulty,hz,inherited]
	check(s.won and not s.escaped and s.kills==s.total,detail+"clear the hall")
	check(s.alarms==1 and s.breached and s.inherited==inherited,detail+"lockdown")
	check(furthest<Site.SHAFT.end.y,detail+"push through the lobby")
	print("f10 ",detail,snappedf(s.elapsed,.01),"s furthest ",snappedf(furthest,.01))

func _initialize()->void:
	survey()
	geometry()
	var full:bool="full" in OS.get_cmdline_user_args()
	for level in ([0,1,2] if full else [1]):
		for hz in ([24,30,60] if full else [30]):
			for alt in [false,true]:
				approach(level,hz,alt)
				fight(level,hz,alt)
	print("Ringhall ",checks," checks, ",failures," failures")
	quit(int(failures>0))
