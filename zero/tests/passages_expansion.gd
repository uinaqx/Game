## The walk animations, weapon simulation and shoulder rig all run here.
## Supply a directory as the first user argument to save in-game views.
extends SceneTree
const Passage=preload("res://world/passage.gd")
const Driver=preload("campaign_keys.gd")
const Store=preload("res://story/storage.gd")
const Loadout=preload("res://combat/loadout.gd")
const UP:=Vector2.UP
const Y:=Vector3.UP
const DT:=1./30.
var p:Passage
var camera:Camera3D
var out:=""
var tier:=0
var total:=0
var failed:=0

func _initialize()->void:run.call_deferred()

func cue(_name:String,_gain:float,_pitch:float)->void:pass

func load_walk(ward:bool,opened:=false)->void:
	if p:p.free()
	p=Passage.new()
	root.add_child(p)
	var start:=Time.get_ticks_msec()
	p.setup(camera,ward,tier,out.is_empty(),cue,opened)
	var tris:=0
	for child in p.get_children():
		if child is MeshInstance3D:
			tris+=child.mesh.surface_get_array_index_len(0)/3
	print("ward=",ward," opened=",opened," triangles=",tris," build ms=",Time.get_ticks_msec()-start)

func capture(id:String)->void:
	if out.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"/"+id+".jpg",.94)
	print(id," at ",p.pos," heading ",p.yaw," camera ",camera.position)

func check(ok:bool,label:String)->void:
	total+=1
	if ok:return
	failed+=1
	if failed<20:push_error(label+" at "+(str(p.pos) if is_instance_valid(p) else "story checkpoint"))

func main_route(ward:bool)->void:
	load_walk(ward)
	var name:="ward" if ward else "tower"
	await capture(name+"-start")
	for step in 260:
		p.advance(1./30.,UP,Vector2.ZERO,false)
		if step in [40,78,102,131,158]:await capture(name+str(step))
		if p.ready_at():
			if ward and not p.open:
				await capture("ward-gate")
				check(not p.handle(),"opening the ward door")
			else:
				await capture(name+"-goal")
				break
	check(p.ready_at() and p.handle(),"can go straight through")
	check(p.pos.z< -28. if ward else p.pos.y>8.7,"arrived at destination")

func weapon_and_slide()->void:
	turn(.0)
	# Headless Godot defaults to a square viewport. The same rig adds a
	# proportional offset for narrow windows, including phone portrait.
	var narrow:=1.-smoothstep(.48,1.27,camera.get_viewport().get_visible_rect().size.aspect())
	for i in 7:p.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(absf(camera.fov-52.5-narrow*23.3)<.09,"low ready field of view")
	check(absf(camera.position.y-p.pos.y-2.12-narrow*.27)<.071,"shoulder height")
	var sim:=p.arms.sim
	p.arms.press("shoulder")
	for i in 21:p.advance(1./60.,Vector2.ZERO,Vector2.ZERO,false,{"aim":true,"attack":true})
	check(sim.stats.shot>=2 and sim.last_shot.point.is_finite(),"live rifle and impact")
	check(sim.aiming and p.arms.scope>.92 and p.arms.mount<-.91,"aim from opposite shoulder")
	for i in 15:p.advance(1./60.,Vector2.ZERO,Vector2.ZERO,false)
	p.arms.press("dodge")
	for i in 16:
		p.advance(1./60.,UP,Vector2.ZERO,true)
		verify_view()
	check(sim.player.action=="slide" and sim.slide_lag()>1.1,"slide near edge")
	for i in 35:p.advance(1./60.,UP,Vector2.ZERO,true)
	check(p.pos.z>=(-30.28 if p.medical else -26.23),"cannot slide through final threshold")

func verify_view()->void:
	var eye:=p.pos+Y*1.47
	check(camera.position.is_finite() and camera.transform.is_finite(),"finite camera")
	var hit:=p.arms.route.cast(eye,camera.position)
	check(hit.zone=="miss","camera occluded at "+str(hit.point))
	check(p._fits(p.pos,p.BODY),"inside route")

func turn(yaw:float,pitch:float=.0)->void:
	p.yaw=yaw
	p.pitch=pitch
	for i in 11:p.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	verify_view()

func walk(x:float,z:float)->void:
	var delta:=Vector2(x-p.pos.x,z-p.pos.z)
	p.yaw=atan2(-delta.x,-delta.y)
	p.pitch=.0
	for k in ceili(delta.length()*6.9)+17:
		delta=Vector2(x-p.pos.x,z-p.pos.z)
		if delta.length()<.043 and p.velocity.length()<.25:break
		var move:=delta.rotated(p.yaw).limit_length(1.)
		move=move.normalized()*minf(1.,delta.length()*1.915)
		p.advance(DT,move,Vector2.ZERO,false)
		if k%5==0:verify_view()
	check(Vector2(x-p.pos.x,z-p.pos.z).length()<.091,"walk to "+str(Vector2(x,z)))
	print("reached ",p.pos)

# The trigger and the moving mesh must open the same gap. Use both
# sides of the seam so the narrow rubber seal cannot give a false pass.
func ward_gate(road:Passage,clear:bool)->void:
	var center:=Vector3(.0,1.25,-11.994)
	for x:float in [-.56,.56]:
		var line:=center+Vector3.RIGHT*x
		var hit:=road.arms.route.cast(line+Vector3.BACK*.56,line-Vector3.BACK*.56)
		check((hit.zone=="miss")==clear,"live door shot at "+str(x))
		check(road._fits(line,road.BODY)==clear,"door walking clearance at "+str(x))
	check(not road._fits(center+Vector3.RIGHT*1.2,road.BODY),"jamb blocks shoulder")

func walk_tower()->void:
	load_walk(false)
	walk(-2.06,.0)
	turn(1.281,-.121)
	await capture("pumps")
	walk(7.61,.0)
	turn(.0,.126)
	await capture("lower-flight")
	check(p.runner_z< -13.4 and p.runner_z> -14.,"runner checks lower landing")
	walk(7.61,-8.18)
	turn(.647,.072)
	await capture("cross-braces")
	walk(7.61,-13.39)
	turn(1.391)
	await capture("middle")
	check(absf(p.pos.y-4.4)<.008,"middle landing height")
	walk(-7.61,-13.39)
	turn(.0,.17)
	await capture("upper-flight")
	check(p.runner_z> -24. and p.other.visible,"runner still visible")
	var waiting:=p.runner_z
	for i in 45:p.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(waiting,p.runner_z) and not p.open,"detour never sends runner ahead")
	walk(-7.61,-24.867)
	turn(-.662,.187)
	await capture("lookout")
	check(absf(p.pos.y-8.8)<.008 and not p.ready_at(),"outer left landing")
	check(p.open and not p.other.visible and not p.handle(),"runner exits, no remote roof prompt")
	walk(6.624,-24.867)
	turn(1.163,.044)
	await capture("high-return")
	walk(.0,-24.867)
	turn(.0)
	check(p.ready_at() and p.handle(),"side route reaches roof")

func walk_ward()->void:
	load_walk(true)
	walk(.0,-2.47)
	turn(1.571,-.09)
	await capture("duty-door")
	walk(-9.315,-2.47)
	turn(-.327,-.087)
	await capture("duty-room")
	walk(-9.315,-6.046)
	turn(-1.326,-.277)
	await capture("nursing-station")
	walk(-9.315,-9.617)
	turn(-.396,-.042)
	await capture("clinic-window")
	walk(.0,-9.617)
	turn(.0)
	for i in 26:p.advance(DT,UP,Vector2.ZERO,true)
	check(p.pos.z> -11.402 and p.ready_at(),"ward door stops a sprint")
	ward_gate(p,false)
	var before:=p.arms.sim
	var launch:=p.boat
	check(not p.handle() and p.open,"opened door after side route")
	for i in 23:p.advance(DT,Vector2.ZERO,Vector2.ZERO,false)
	ward_gate(p,true)
	check(not p.ready_at() and not p.handle(),"opening the door cannot board remotely")
	walk(.0,-20.35)
	check(p.boat==launch and p.arms.sim==before and p._light_mix==1.,"ward and pier share one boat, light rig and player")
	turn(1.187)
	await capture("davit")
	walk(-4.497,-20.35)
	turn(-.149,-.105)
	await capture("launch-deck")
	walk(-4.497,-33.334)
	turn(-1.384,-.251)
	await capture("launch-boat")
	check(not p.ready_at(),"no remote boarding")
	walk(-4.497,-28.193)
	walk(.0,-28.193)
	walk(.0,-29.147)
	turn(.0,-.059)
	check(p.ready_at() and p.handle(),"return to boarding")
	p.refresh_detail(1 if tier==0 else 0,false)
	check(p.open and p.ready_at() and p.boat==launch and p.arms.sim==before,"quality change keeps location")
	ward_gate(p,true)
	load_walk(true,true)
	check(p.pos.z< -12. and p.open and p.open_t==1.,"resume outside")
	await capture("restored-deck")
	walk(.0,-9.854)
	check(p.pos.z> -10. and p.open and p._light_mix==.0,"can re-enter ward")
	ward_gate(p,true)
	# Loop through the two workroom doors in reverse after a cold resume.
	walk(-9.315,-9.617)
	walk(-9.315,-2.47)
	walk(.0,-2.47)
	check(not p.ready_at() and not p.handle(),"workroom cannot bypass boarding point")

# Verify collision against the rendered solids, independent of the rectangles
# defining travel. Walkable samples must have floor within one riser and must
# never have a desk, handrail or bulkhead passing through the player's body.
func survey()->void:
	var ground:=0
	var cells:={}
	for i in range(-58,51):
		for j in range(-182,24):
			var at:=Vector3(i*.2+.032,.0,j*.2+.051)
			if not p._fits(at,p.BODY):continue
			cells[Vector2i(i,j)]=true
			if not p.medical:at.y=p.kit.rise(at.z)
			var trace:=p.arms.route.cast(at+Y*1.74,at-Y*.296)
			if trace.zone=="miss" or absf(trace.point.y-at.y)>.23:
				check(false,"geometry at "+str(at)+" surface "+str(trace.point))
			else:ground+=1
	var count:=cells.size()
	var queue:Array[Vector2i]=[Vector2i.ZERO]
	cells.erase(Vector2i.ZERO)
	while not queue.is_empty():
		var last:Vector2i=queue.pop_back()
		for direction:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var cell:=last+direction
			if cells.erase(cell):queue.append(cell)
	print("ward=",p.medical," supported ",ground," of ",count," sampled points, unreachable=",cells.size()," area m2=",count*.04)
	check(cells.is_empty(),"all areas connected to spawn")
	check(count*.04>(215. if p.medical else 285.),"extended area")

# Drive the real campaign dispatcher as well as the mesh fixture. Save
# after opening the ward, round-trip the JSON and re-enter via the menu.
func story_checkpoint()->void:
	var g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=tier
	g.apply()
	var driver:=Driver.new(g)
	g.run=Store.start(6687)
	g.run.choice=1
	g.run.armed=true
	g.run.loadout=Loadout.fresh("rifle","smg")
	g.run.loadout.magazines.rifle[0]=16
	g.enter(g.lookup.infirmary)
	var first:Passage=g.passage
	check(g.mode=="passage" and first.medical and not first.open and g.prompt()=="","initial ward")
	driver.tap(KEY_F)
	check(not first.open and not g.shelf.slot.pier,"no remote opening")
	driver.tap(KEY_4)
	for j in 18:g.advance(DT)
	driver.steer(UP,true)
	for j in 72:g.advance(DT)
	driver.steer(Vector2.ZERO,false)
	check(g.prompt()=="开门" and first.arms.sim.player.hand=="smg","switch and reach door")
	ward_gate(first,false)
	driver.tap(KEY_F)
	for j in 24:g.advance(DT)
	check(first==g.passage and first.open and g.shelf.slot.pier and g.prompt()=="","real F opens ward, not a new scene")
	ward_gate(first,true)
	var saved:String=g.shelf.dump()
	g.menu()
	check(g.shelf.read(saved),"read ward checkpoint")
	g.resume()
	var live:Passage=g.passage
	check(not is_instance_valid(first) and live.open and live.open_t==1. and live.pos.z< -12.,"resume outside open door")
	check(live.arms.sim.player.hand=="smg" and g.run.loadout.magazines.rifle[0]==16,"carry both magazines through checkpoint")
	ward_gate(live,true)
	driver.steer(Vector2.DOWN,false)
	for j in 34:g.advance(DT)
	check(live.pos.z> -10. and live._light_mix==.0 and not g.transfer.active,"re-enter after resume")
	driver.steer(UP,true)
	for j in 140:
		g.advance(DT)
		if live.ready_at():break
	driver.steer(Vector2.ZERO,false)
	check(g.passage==live and live.open and g.prompt()=="登艇" and live.pos.z< -28.,"return to the boat")
	driver.tap(KEY_F)
	check(g.mode=="work" and g.job_id=="skiff" and g.shelf.slot.at==g.lookup.skiff,"manual boarding advances campaign")
	check(g.run.loadout.hand=="smg" and g.run.loadout.magazines.rifle[0]==16,"boarding preserves selected gun and ammo")
	g.purge()
	g.free()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.is_valid_int():tier=clampi(int(arg),0,3)
		elif arg!="sides" and DisplayServer.get_name()!="headless":
			out=arg
			DirAccess.make_dir_recursive_absolute(out)
	camera=Camera3D.new()
	root.add_child(camera)
	if not "sides" in args:
		for ward:bool in [false,true]:
			await main_route(ward)
			survey()
			weapon_and_slide()
	await walk_tower()
	await walk_ward()
	camera.environment=null
	p.free()
	camera.free()
	story_checkpoint()
	for i in 3:await process_frame
	print("Walking passages ",total," checks ",failed," failures")
	quit(int(failed>0))
