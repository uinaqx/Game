## godot --headless --path game --script ../tests/firefx18.gd
## Optional render check on a GL host: append -- /tmp/fire-frames
extends SceneTree
const Fx=preload("res://combat/impact.gd")
const Sights=preload("res://ui/sights.gd")
const Ordnance=preload("res://combat/battery_fx.gd")
const Deck=preload("res://crossing/deck_fire.gd")
const Skiff=preload("res://crossing/skiff.gd")
const Stage=preload("res://combat/stage.gd")
const AI=preload("res://combat/sim_ai.gd")
var checks:=0
var failures:=0
var heard:Array[String]=[]
var folder:=""

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if failures<12:push_error(msg)
		failures+=1

func listen(key:String,_gain:float,_pitch:float)->void:
	heard.append(key)

func capture(key:String)->void:
	if folder=="":return
	for _n in 2:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder+"/"+key+".png")==OK,"capture")

func telegraph(fx:Fx)->void:
	var f:={"uid":3,"kind":"shield","hp":90.,"action":"aim","pattern":"shot","warning":"red",
		"aim":Vector3.ZERO,"pos":Vector3(1.,.0,-5.),"radius":.86,"reach":6.,"munitions":[]}
	fx.mark({},[f])
	for seat in [false,true]:
		f.aim_ally=seat
		for kind in ["sentry","marksman","gunner","shield","smg","shotgun","chief","warden"]:
			f.kind=kind
			for key in ["gun","red","gold"]:
				f.warning=key
				f.pattern="shot"
				fx.tick(.01)
				check(not Sights.has_tell(f,seat) and not fx._guide.visible and fx._guide.vertices==0,"sight lane "+kind)
		for action in ["charge","slash","smash"]:
			f.pattern=action
			f.warning="gold" if action=="slash" else "red"
			fx.tick(.01)
			check(Sights.has_tell(f,seat) and not Sights.has_tell(f,not seat) and fx._guide.visible,"shared melee "+action)
		f.pattern="grenade"
		check(Sights.has_tell(f,seat),"grenade warn")
		f.pattern="rocket"
		check(not Sights.has_tell(f,seat),"launcher pre-fire")
	var ordnance:=Ordnance.new()
	root.add_child(ordnance)
	ordnance.setup(fx._guide.material_override)
	f.volley=0
	f.phase=.5
	f.release=.6
	f.salvo=[{"kind":"rocket","radius":1.9,"target":Vector3.ZERO,"left":.7,"start":f.pos,"pos":f.pos,"dir":Vector3.BACK}]
	ordnance.refresh(.0,null,{},[],{},1,false)
	ordnance.charge(f,f.pos)
	ordnance.finish()
	check(not ordnance.visible,"no pre-launch rocket laser")
	ordnance.flight(f.salvo[0],.1)
	ordnance.finish()
	check(ordnance.visible and ordnance.vertices>36,"rocket landing after release")
	ordnance.refresh(.0,null,{},[],{},1,false)
	f.salvo[0].kind="grenade"
	ordnance.charge(f,f.pos)
	ordnance.finish()
	check(ordnance.visible and ordnance.vertices>36,"grenade landing during throw")
	ordnance.free()
	fx.clear()

class Rig extends Node3D:
	func point(_socket:String)->Vector3:return global_position

func project(fx:Fx)->void:
	var w:={"rect":Rect2(-2.,-4.,4.,1.),"h":5.,"type":"concrete"}
	var space:=Fx.Space.new({"bounds":Rect2(-9.,-12.,18.,21.),"blocks":[w]})
	fx.bind_survey(space)
	var a:=Vector3(.0,1.55,-1.)
	var b:=Vector3(.0,1.2,-7.)
	var f:={"uid":7,"kind":"sentry","hand":"rifle","trace":true,"pos":Vector3.ZERO}
	var rig:=Rig.new()
	var nearer:=Rig.new()
	root.add_child(rig)
	root.add_child(nearer)
	rig.position=a+Vector3.RIGHT*.22
	nearer.position=a
	fx.bind_actor(7,rig)
	fx.bind_actor(3,nearer)
	fx.mark({},[{"uid":3,"hp":0.,"pos":a-Vector3.UP*1.17},f])
	f.hp=.0
	fx.incoming(a,b,AI.BULLET,f)
	f.trace=false
	fx.incoming(a,b,AI.BULLET,f)
	fx.tick(.0)
	check(fx._active.size()==2,"two shots same draw")
	for i in 2:
		var p:=fx._active[i]
		var local:Vector3=p.mat.get_shader_parameter("shift")
		var hit:=p.transform*local
		check(p.position.is_equal_approx(rig.position),"identified shooter socket")
		check(absf(hit.z+3.)<.001,"wall intercept from final pose")
		check(p.mat.get_shader_parameter("traced")==(i==0),"per-round trace")
		check(p.mat.get_shader_parameter("incoming")==true,"incoming variant")
	fx.tick(1.)
	fx.fx("shot",a,b,Color.WHITE)
	fx.tick(.0)
	check(fx._active[0].mat.get_shader_parameter("incoming")==false and fx._active[0].mat.get_shader_parameter("traced")==true,"no pool state leak")
	rig.free()
	nearer.free()
	fx.clear()

func crew()->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var stage:=Stage.new()
	root.add_child(stage)
	stage.setup(cam,0,1,{},18,1,false,listen)
	var s=stage.sim
	s.foes.clear()
	s.staged.clear()
	s._reinforcements.clear()
	s.player.pos=Vector3(.0,.0,3.)
	s.player.hp=2000.
	s.player.max_hp=2000.
	stage.actors[0].visible=false
	var place:=Vector3(.0,.0,-3.8)
	for kind in ["smg","shotgun","marksman","gunner","sentry"]:
		for old in s.foes:
			old.hp=.0
			stage.actors[old.uid].visible=false
		s._join(kind,place,0,-1)
		s.total=s.foes.size()
		var f:Dictionary=s.foes.back()
		f.sight=1.
		f.wait=.0
		f.misfire=false
		f.yaw=PI
		f.seat_yaw=PI
		f.action="aim"
		stage._pose(f,.0)
		stage.battery_view.warm(stage,f)
		stage.battery_view.present(stage,.0)
		stage.sparks.mark(s.player,s.foes)
		cam.look_at_from_position(place+Vector3(-1.8,1.65,4.),place+Vector3.UP*1.08)
		cam.fov=36.
		heard.clear()
		check(AI._telegraph(s,f,"shot",7.),kind+" can wind up")
		check(f.warning=="gun" and not Sights.has_tell(f),kind+" silent aim")
		AI._watch(s,f,f.warning_left-.13)
		check(not heard.has("red") and not heard.has("warn") and not heard.has("charge"),kind+" no audio warning")
		AI._watch(s,f,.14)
		stage._pose(f,.0)
		stage.battery_view.present(stage,.0)
		stage.sparks.tick(.01)
		check(s.round_source.is_empty(),kind+" scoped shot metadata")
		var fired:=false
		for p in stage.sparks._active:
			if p.key!="shot" or p.age>.001:continue
			fired=true
			check(p.position.is_equal_approx(stage.actors[f.uid].point("muzzle")),kind+" posed discharge")
			check(p.mat.get_shader_parameter("incoming")==true and p.mat.get_shader_parameter("traced")==true,kind+" first tracer")
			if kind=="shotgun":
				var pellets:PackedVector4Array=p.mat.get_shader_parameter("pellet_hits")
				check(pellets.size()==8 and p.mesh==Fx._buckshot,"nine separate pellet contacts")
		check(fired,kind+" single trigger")
		if kind in ["shotgun","smg"]:
			var gear:="rig" if kind=="smg" else "bandolier"
			check(stage.battery_view._objects.has(gear+str(f.uid)),kind+" equipment")
			await capture(kind)
			if not folder.is_empty():
				cam.look_at_from_position(s.player.pos+Vector3(1.24,2.04,2.14),place+Vector3.UP*1.29)
				cam.fov=52.
				await capture(kind+"-over")
				cam.look_at_from_position(place+Vector3(-5.48,2.24,3.2),place+Vector3(.0,1.4,3.2))
				cam.fov=51.
				await capture(kind+"-across")
		stage.sparks.tick(1.)
	for pattern in ["rocket","grenade"]:
		var soldier:Dictionary=s.foes.back()
		soldier.kind="warden"
		soldier.pattern=pattern
		soldier.pos=place
		check(AI.Special.aim(s,soldier),"clear throw "+pattern)
		AI.Special.commit(soldier)
		heard.clear()
		AI.Special.launch(s,soldier,soldier.release-.03)
		check(heard.is_empty(),"no advance launch sound "+pattern)
		AI.Special.launch(s,soldier,.05)
		check(heard.has("wind" if pattern=="rocket" else "gear"),"release cue "+pattern)
		soldier.hp=.0
		if pattern=="grenade":
			var landing_time:float=soldier.munitions[0].flight
			AI.Special.flight(s,soldier,landing_time+.02)
			AI.Special.flight(s,soldier,.01)
			check(heard.count("bounce")==1,"one sound on grenade ground contact after death")
		soldier.munitions.clear()
	stage.free()
	cam.free()

func deck()->void:
	var boat:=Skiff.new()
	boat.difficulty=1
	boat.setup(null,0,3)
	boat.cue.connect(listen)
	boat.tick(.0)
	var c:=boat.cannon
	var u:=c.units[0]
	u.wait=.0
	heard.clear()
	c._respond(boat,u,.01)
	check(heard.is_empty() and u.flash==0. and c.traces.is_empty(),"silent coast aim")
	c._respond(boat,u,.55)
	var frozen:Vector3=c.traces[0].a
	check(frozen.is_equal_approx(Deck.Effects.muzzle_point(u,boat.clock)),"deck shot uses physical socket")
	c._respond(boat,u,.116)
	c._respond(boat,u,.116)
	check(c.traces.size()==2 and heard.size()==3,"deck burst cadence")
	c._damage(boat,u,18.)
	check(u.trail==1. and u.hp<u.max,"boat health hold")
	c._locate(boat,u,.59)
	check(is_equal_approx(u.trail,u.hp/u.max),"boat health drain")
	check(not Deck.clear_channel(Vector3(38.,1.,-706.),Vector3(-35.,1.,-742.)),"bank blocks blind fire")
	boat.free()

func run()->void:
	var fx:=Fx.new()
	root.add_child(fx)
	fx.setup(1)
	telegraph(fx)
	project(fx)
	fx.free()
	deck()
	await crew()
	print("Field fire effects ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
