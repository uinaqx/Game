## Verify fire, split designation, cover and checkpoint restoration for
## the assault on the last ferry. The unmarked path stays finishable.
extends SceneTree
const Mission=preload("res://front/operation.gd")
const Map=preload("res://front/routes.gd")
const Slot=preload("res://combat/loadout.gd")
const Store=preload("res://story/storage.gd")
const Optic=preload("res://combat/sim_targets.gd")
const DT:=1./60.
const UP:=Vector3.UP
var checks:=0
var fails:=0
var feed:=[]
var noise:=[]
var g
var out:=""
var store=Store.new()
var route:Dictionary

func _initialize()->void:run.call_deferred()

func verify(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	if fails<16:printerr("FAIL ",label)
	fails+=1

func position()->Dictionary:
	return {"task":2,"mask":(1<<36)-1,"x":-22.,"z":-108.,"seconds":56.,
		"armor":3,"alarm":false,"pair":2,"doubles":2,"age0":8.,"age1":17.,"route_time":.0,"van":7.}

func start(data:Dictionary,level:=1):
	feed.clear()
	noise.clear()
	var sim:=Mission.new()
	sim.setup(22,level,{"patrol":data},Map.plan(22),7389)
	sim.event.connect(func(e):feed.append(e))
	sim.cue.connect(func(key,_v,_p):noise.append(key))
	Slot.restore(sim,Slot.fresh("rifle","sniper","sniper"))
	return sim

func checkpoint(sim)->Dictionary:
	var snap:Dictionary=Store.start(703)
	snap.at=store.cuts.find_custom(func(r):return r.id=="f22")
	snap.choice=1
	snap.armed=true
	snap.patrol=sim.snapshot()
	verify(store.good(snap),"bad flight state "+str(snap.patrol))
	var recovered:Dictionary=store.restore(JSON.stringify(snap))
	verify(not recovered.is_empty() and JSON.stringify(recovered.patrol)==JSON.stringify(snap.patrol),"flight state did not survive")
	return recovered.get("patrol",{})

func pass_time(sim,n:int)->void:
	for i in n:sim.tick(DT,Vector2.ZERO,Vector3.INF,{})

func test_route(level:int,tag:bool)->void:
	var sim=start(position(),level)
	# A checkpoint only restores positions within reach of the switch.
	# Step out of its shadow on the exposed path.
	if not tag:sim.player.pos=Vector3(-18.,.0,-104.)
	var b=sim.battle
	var h=b.flight
	var previous:Vector3
	for i in 178:
		pass_time(sim,1)
		if i>0:verify(previous.distance_to(h.center())<.92,"discontinuous track")
		previous=h.center()
	verify(sim.space.airborne and not sim.complete and not sim.won and h.can_hit(),"preloaded unit")
	verify("rotor" in feed and noise.count("rotorpass")==1,"single audio approach")
	var eye:Vector3=sim.player.pos+UP*1.42
	var line:=eye.direction_to(h.center())
	var shot:Dictionary=Optic.new().trace(sim.space,[],eye,eye+line*150.)
	verify(shot.get("airframe",false) and shot.zone=="cover" and shot.material=="steel" and not shot.has("machine"),"nearest surface "+str(shot))
	verify(not h.pointed(sim,eye,Vector3.UP),"wrong facing")
	var wall:=Vector3(-19.,1.3,-57.)
	verify(not h.pointed(sim,wall,wall.direction_to(h.center())),"a tower is not a sight")
	if tag:
		if level==1:
			sim.partner.take_control(sim,true)
			verify(b.command(sim,1,eye,line),"shared designation")
		else:sim.command(eye,line)
		verify(h.support and h.mark>=.0,"mark from live key path")
		pass_time(sim,107)
		verify(h.route=="signal" and not sim.space.airborne and "repel" in feed,"delayed intercept")
		verify(sim.stats.air_defense==1 and not sim.complete,"ferry still moving")
		verify(sim.stats.injury==0. or level==2,"incoming rocket avoided")
		verify(not h.command(sim,0,eye,line),"no duplicate tag")
	else:
		pass_time(sim,30)
		verify(h.incoming>.0,"launched at an exposed target")
		pass_time(sim,170)
		verify(sim.stats.near_shells>=1 and sim.stats.injury>0.,"danger ignored must deal damage")
		pass_time(sim,368)
		verify(h.route=="missed" and not sim.complete and "grazed" in feed,"longer trip if missed")
	pass_time(sim,724)
	verify(sim.complete and sim.won and not sim.lost and h.resolved(),"finish")
	verify(noise.count("rotorpass")==1,"single flyby")
	verify(not h.pictured() and h.center().is_finite(),"left the field")
	var save:=checkpoint(sim)
	var mode:String=h.route
	sim=start(save)
	verify(sim.battle.flight.route==mode and sim.complete,"completed state")
	pass_time(sim,9)
	verify(not sim.space.airborne and not "rotor" in feed,"no replay on resume")

func cover()->void:
	var sim=start(position())
	var h=sim.battle.flight
	var progress:=.0
	for i in 1000:
		pass_time(sim,1)
		var next:float=h.progress()
		verify(next>=progress and next<=1.,"turn advanced")
		progress=next
		if i==365:verify(sim.stats.near_shells>0 and sim.stats.injury==.0,"steel lip blocks shell")
	verify(sim.complete and h.route=="missed" and not h.pictured(),"missed pass left")
	verify(h.supporting_hits>0 and h._last_round,"flanks provide limited fire without completing the task")
func smoke()->void:
	# The screen obscures the protected operator. Other visible teams can
	# now draw the gunship, so isolate this line-of-sight test.
	var data:=position()
	data.section=[0,0,0,0,0,0,0,0,0,0,0,0]
	var sim=start(data)
	sim.ally.down=true
	sim.partner._bandage=12.
	sim.player.pos=Vector3(-18.,.0,-104.)
	var eye:Vector3=sim.player.pos+UP*1.5
	var h=sim.battle.flight
	verify(sim.smoke.throw_at(sim,0,eye,Vector3(-.86,-.4,-.55)),"throw in front")
	pass_time(sim,189)
	verify(h.incoming<=.0 and not h.pointed(sim,eye,eye.direction_to(h.center())),"screen blinds the pilot and the observer")
	pass_time(sim,162)
	verify(sim.stats.injury==.0 and sim.stats.near_shells==0,"screen prevented acquisition")
func fire()->void:
	var sim=start(position())
	var h=sim.battle.flight
	pass_time(sim,162)
	var first:=false
	var x:Dictionary
	for i in 197:
		var eye:Vector3=sim.player.pos+UP*1.58
		var aim:Vector3=h.center()
		sim.set_aim_ray(eye,eye.direction_to(aim))
		if i==17 or i==100:sim.press("attack")
		sim.tick(DT,Vector2.ZERO,aim,{"aim":true})
		if not first and sim.stats.shot==1 and h.hp<.75:
			first=true
			x=checkpoint(sim)
			verify(h.hp>.0 and sim.last_shot.has("airframe") and sim.player.ammo==4,"first round, real bore test")
		if h.route!="":break
	verify(first and h.route=="guns" and sim.stats.air_defense==1 and sim.stats.shot==2,"two sniper hits "+str([sim.last_shot,h.hp,h.route]))
	if first:
		var old=start(x)
		verify(is_equal_approx(old.battle.flight.hp,x.hull) and old.battle.flight.can_hit(),"restored pressure")
	var recent:=position()
	recent.route_time=12.
	var older=start(recent)
	verify(older.complete and not older.battle.flight.can_hit(),"don't reopen an old clear")

func shot(label:String)->void:
	g.hud.queue_redraw()
	for i in 2:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	verify(img.save_jpg(out+"/"+label+".jpg",.965)==OK,"save still "+label)

func visual()->void:
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.desktop=true
	root.add_child(g)
	g.set_process(false);g.sound.set_process(false)
	g.shelf.prefs.quality=3
	g.apply()
	g.run=Store.start(103)
	g.run.at=g.lookup.f22
	g.run.choice=1
	g.run.armed=true
	g.run.patrol=position()
	g.run.weapon="rifle"
	g.run.loadout=Slot.fresh()
	g.enter(g.lookup.f22)
	var s=g.fight.sim
	var f=s.battle.flight
	for i in 397:
		var st=g.fight
		var p:Vector3=f.center()
		if i>237:p=Vector3(-65.,4.,-114.)
		var dir:Vector3=st.camera.global_basis.transposed()*(p-st.camera.global_position).normalized()
		st.yaw+=atan2(-dir.x,-dir.z)*.93
		st.pitch+=asin(dir.y)*.94
		g.age+=1./30.
		st.drive(1./30.,Vector2.ZERO,Vector2.ZERO,{"aim":i>144 and i<204,"free_sight":true},Vector2.INF)
		g.line_left=maxf(.0,g.line_left-1./30.)
		g.field_radio.tick(g,s,1./30.)
		if i==155:g.action("command")
		if i in [82,144,165,198,230,318]:
			await shot("pursuit%03d"%i)
			print("view ",i," ",f.center()," ",f.mark," ",f.route)
	verify(f.route=="signal","actual stage command")
	g.purge()
	g.free()
	await process_frame

func run()->void:
	route=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	store.cuts=route.cuts
	store.testing=true
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[0].is_absolute_path():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
		await visual()
	else:
		for i in 3:
			test_route(i,true)
			test_route(i,false)
		cover()
		smoke()
		fire()
	print("Ferry interception ",checks," checks ",fails," failures")
	quit(int(fails>0))
