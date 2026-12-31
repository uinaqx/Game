## Exercise every engagement against the real animated operator rigs.
## Run with --headless or append -- /path/to/images on a graphical host to
## sample four engagements using preset cameras (no production HUD or saves).
extends SceneTree
const FX=preload("res://combat/impact.gd")
const Sim=preload("res://combat/engagement.gd")
const Map=preload("res://world/layout.gd")
const Pilot=preload("res://../tests/pilot.gd")
const Body=preload("res://cast/operator.gd")
const Location=preload("res://world/location.gd")
var ordnance:Node3D
var library:Dictionary={}
var effects
var actor_map:Dictionary={}
var stage:Node3D
var cam:Camera3D
var captures:=""
var scenery
var missed:int=0
var problems:=0
var seeks:=0
var wins:=0
var tests:=0
var warnings:=0
var high:=0
var peak_geom:=0
var reports:=0

func _initialize()->void:start.call_deferred()

func event(kind:String,a:Vector3,b:Vector3,tint:Color,sim:Sim)->void:
	library[kind]=library.get(kind,0)+1
	if kind=="metal" and a.y<.18:missed+=1
	if kind=="blast":
		if not a.is_finite() or not b.is_finite() or a.distance_to(b)<=.0:problems+=1
		return
	if kind=="shot" and not sim.round_source.is_empty():
		effects.incoming(a,b,tint,sim.round_source)
	else:effects.fx(kind,a,b,tint)
	if not FX.ORDER.has(kind):problems+=1

func annotate(report:Dictionary)->void:
	reports+=1
	effects.shot(report)
	var rounds:=0
	var hits:=0
	for pending in effects._events:
		if not is_same(pending[4],report):continue
		if pending[0]=="shot":rounds+=1
		else:hits+=1
	if rounds!=1 or hits!=int(report.zone!="miss")+int(report.broken):problems+=1

func assemble(id:int,level:int)->void:
	if stage:stage.free()
	actor_map.clear()
	stage=Node3D.new()
	root.add_child(stage)
	cam=Camera3D.new()
	stage.add_child(cam)
	cam.fov=58.
	cam.current=true
	cam.position=Vector3(0.,4.,7.)
	if captures!="":
		scenery=Location.new()
		stage.add_child(scenery)
		scenery.setup(id,level)
		cam.environment=scenery.environment()
	effects=FX.new()
	stage.add_child(effects)
	effects.setup(level,false)
	effects.survey(Map.map(id),scenery)
	ordnance=preload("res://combat/battery_fx.gd").new()
	stage.add_child(ordnance)
	ordnance.setup(effects._guide.material_override)

func pose(unit:Dictionary)->void:
	var id:int=unit.uid
	if not actor_map.has(id):
		var actor:=Body.new()
		stage.add_child(actor)
		actor.setup(unit.role,1)
		effects.bind_actor(id,actor)
		actor_map[id]=actor
	var actor=actor_map[id]
	actor.position=unit.pos
	actor.rotation.y=unit.yaw
	actor.weapon("knife" if unit.action in ["heavy","slash"] else unit.hand)
	actor.pose(unit.action,unit.phase,unit.amount,unit.pitch)
	for key in ["chest","muzzle","hand_r","blade"]:
		var point:Vector3=actor.point(key)
		if not point.is_finite():problems+=1

func snapshot(id:int,tag:String,unit:Dictionary)->void:
	if captures=="":return
	var file:=captures+"/%02d-%s.jpg"%[id,tag]
	var p:Vector3=unit.pos
	var dir:=Vector3.FORWARD.rotated(Vector3.UP,unit.yaw)
	var toward:=p+Vector3.UP*1.07+dir*1.97
	var from:=p+Vector3.UP*2.88-dir*3.86+dir.cross(Vector3.UP)*.96
	if tag in ["skip","wet"]:
		from+=Vector3.UP*.5-dir*1.11
		toward=p+Vector3.UP*.72+dir*.95
	cam.look_at_from_position(from,toward,Vector3.UP)
	effects.tick(0.)
	scenery.tick(.01)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(file,.923)!=OK:problems+=1
	seeks+=1

func start()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:
		captures=args[0]
		DirAccess.make_dir_recursive_absolute(captures)
	var levels:=[0,1,2,3,4,5,6,7,8,9,10,11] if captures=="" else [0,5,6,10]
	for idx in levels:
		var level:int=idx%3 if captures=="" else 1
		assemble(idx,level)
		var sim:=Sim.new()
		var pilot:=Pilot.new()
		sim.setup(idx,1,{"sight":1,"plate":1,"guard":1,"flow":1,"reserve":1},Map.map(idx))
		effects.bind_survey(sim.space)
		sim.fx.connect(event.bind(sim))
		sim.shot.connect(annotate)
		var initial:=reports
		var dt:=1./30.
		var seen:Dictionary={}
		for frame in 4500:
			pilot.step(sim,dt)
			pose(sim.player)
			for q in sim.foes:
				if q.hp>0. or q.death_age<=.62:pose(q)
				elif actor_map.has(q.uid):
					actor_map[q.uid].free()
					actor_map.erase(q.uid)
			effects.mark(sim.player,sim.foes)
			effects.tick(dt)
			ordnance.refresh(dt,cam,{},[],{},level,false)
			for row in sim.foes:
				if row.hp>.0 and row.warning!="" and row.pattern in ["grenade","rocket"]:
					var anchor:Vector3=actor_map[row.uid].point("muzzle" if row.pattern=="rocket" else "hand_r")
					ordnance.charge(row,anchor)
				for shell in row.munitions:
					var t:=clampf(1.-(shell.left-(.0 if shell.kind=="rocket" else .32))/shell.flight,.0,1.)
					ordnance.flight(shell,t)
			ordnance.finish()
			var tele:=""
			for q in sim.foes:
				if q.hp>0. and q.warning!="" and q.pattern!="shot" and (q.pattern!="rocket" or not q.munitions.is_empty()):
					warnings+=1
					if q.pattern in ["grenade","rocket"]:
						if not ordnance.visible:problems+=1
					elif not effects._guide.visible:problems+=1
					if q.wind>.65:tele="aim-"+str(q.pattern)
			high=maxi(high,effects._active.size())
			peak_geom=maxi(peak_geom,effects._guide.vertices)
			tests+=1
			if captures!="":
				if tele!="" and not seen.has(tele):
					await snapshot(idx,tele,sim.player)
					seen[tele]=true
				for burst in effects._active:
					if burst.age>.02 or seen.has(burst.key):continue
					if burst.key not in ["skip","wet","guard","break","parry","shot","metal","perfect","steel","glass","head","concrete"]:continue
					await snapshot(idx,burst.key,sim.player)
					seen[burst.key]=true
					break
			if sim.won or sim.lost:break
		print("Engagement ",idx," ",sim.won," elapsed ",snappedf(sim.elapsed,.1)," active ",effects._active.size())
		if reports-initial!=sim.stats.shot:problems+=1
		wins+=int(sim.won)
		effects.clear()
	stage.free()
	if reports==0 or warnings==0 or not library.has("shot") or not library.has("hit"):problems+=1
	print("Combat VFX signals ",library," player reports ",reports," ground skips ",missed)
	print("Combat VFX wins ",wins," ticks ",tests," warnings ",warnings," peak ",high," dynamic ",peak_geom," shots ",seeks," problems ",problems)
	quit(1 if problems else 0)
