## godot --headless --path game --script ../tests/bunker_paths.gd [-- full]
## Walk the survey with digital directions, crouch and F. No warping,
## invulnerability, suppressing guards or altering their clocks.
extends SceneTree

const Yard=preload("res://combat/infiltration.gd")
const Map=preload("res://world/layout.gd")
const Patrol=preload("res://combat/bunker_routes.gd")
const Axes:=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
const KINDS:={
	6:["sentry","blade","sentry","marksman"],
	7:["blade","sentry","shield","marksman"],
	8:["shield","sentry","marksman","blade"],
	9:["sentry","marksman","shield","blade"],
	10:["sentry","blade","shield","warden"],
	11:["blade","sentry","marksman","shield","anchor"]
}
var checks:=0
var failures:=0
var label:=""
var escapes:=0

func check(value:bool,what:String)->void:
	checks+=1
	if value:return
	failures+=1
	if failures<25:printerr("FAIL ",label," ",what)

func fresh(index:int,level:int)->Yard:
	var sim:=Yard.new()
	sim.setup(index,level,{},Map.map(index),753)
	return sim

func survey(index:int)->void:
	var sim:=fresh(index,1)
	var roster:Array=KINDS[index]
	check(sim.layout.patrol.size()==roster.size(),"patrol count")
	check(sim.foes.size()==roster.size(),"initial roster")
	for i in roster.size():
		var points:=Patrol.route(index,i)
		check(points.size()>=2,"nonempty patrol")
		var guard:=sim.foes[i]
		check(guard.kind==roster[i] and guard.pos==points[0],"guard and spawn "+str(i))
		check(Yard.forward(guard).dot(points[0].direction_to(points[1]))>.999,"initial facing")
		for j in points.size():
			var a:=points[j-1]
			var b:=points[j]
			check(sim.space.clear(b) and b.y==0. and b.is_finite(),"waypoint on floor")
			check(a.distance_to(b)>1. and sim.space.can_run(a,b),"clear leg %d/%d including closure"%[i,j])
	check(not sim.lamp_on() and sim.lights.is_empty(),"no customs searchlight")
	sim.use()
	check(not sim.won and sim.knock<0,"no interaction from spawn")

func idle(index:int,difficulty:int,hz:int)->void:
	var sim:=fresh(index,difficulty)
	for tick in 12*hz:
		sim.tick(1./hz,Vector2.ZERO,Vector3.INF,{})
		if sim.alert:break
	check(sim.alarms==0 and sim.player.pos==sim.layout.spawn,"idle alarm at %.2fs from %d"%[sim.elapsed,sim.seen_by])

func walk(index:int,difficulty:int,hz:int,blade:bool)->void:
	var sim:=fresh(index,difficulty)
	var path:Array=sim.layout.line
	var wait_left:=.0
	var step:=0
	var peak:=.0
	var grabbed:=false
	var hand:="knife" if blade else "rifle"
	if blade:sim.press("knife")
	sim.low=true
	for tick in 54*hz:
		var p:Vector3=sim.player.pos
		peak=maxf(peak,sim.suspicion)
		if sim.alert or sim.lost:break
		if sim.at_exit():
			check(not sim.prompt().is_empty() and sim.exit_point().distance_to(p)<1.82,"F within reach")
			sim.use()
			break
		if index==10 and not grabbed and sim.behind()==sim.boss:
			check(sim.boss==3 and sim.prompt()=="无声制服","approach behind warden")
			var gap:float=sim.foes[sim.boss].pos.distance_to(sim.layout.exit)
			check(gap>=1. and gap<=15.,"warden in rear aisle")
			sim.use()
			grabbed=true
		var axis:=Vector2.ZERO
		wait_left=maxf(.0,wait_left-1./hz)
		while not grabbed and step<path.size() and wait_left<=.0:
			var target:=Vector2(path[step][0],path[step][1])
			var delta:=target-Vector2(p.x,p.z)
			if delta.length()<.23:
				if path[step].size()>2:wait_left=path[step][2]
				step+=1
				continue
			for v in Axes:
				if delta.normalized().dot(v)>.382:axis+=v
			break
		sim.tick(1./hz,axis,Vector3.INF,{})
	check(sim.player.hand==hand,"selected "+hand)
	check(sim.won and sim.escaped and sim.alarms==0,"escape %.2fs at %s, guard %d, step %d"%[sim.elapsed,sim.player.pos,sim.seen_by,step])
	check(sim.stats.shot==0 and sim.stats.quiet==int(index==10) and sim.kills==int(index==10),"only the warden is subdued")
	if index==11:check(sim.foes[4].hp>0.,"anchor avoided")
	if sim.escaped:escapes+=1
	print(label," ",hand," ",snappedf(sim.elapsed,.01),"s peak ",snappedf(peak,.01)," alarms ",sim.alarms," escapes ",sim.escaped)

func _initialize()->void:
	var full:bool="full" in OS.get_cmdline_user_args()
	var picked:=OS.get_cmdline_user_args()
	for i in range(6,12):
		if picked.size()>0 and picked[-1].is_valid_int() and int(picked[-1])!=i:continue
		label="f%02d"%i
		survey(i)
		for level in 3:
			for hz in ([24,30,60] if full else [[24,30,60][level]]):
				label="f%02d level %d @ %d Hz"%[i,level,hz]
				idle(i,level,hz)
				for blade in [false,true]:walk(i,level,hz,blade)
	print("Bunker paths ",escapes," escapes, ",checks," checks, ",failures," failures")
	quit(int(failures>0))
