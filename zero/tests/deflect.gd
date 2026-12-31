## Real guard and weapon events, isolated from each operation's layout.
## Run headless or append -- OUTPUT_PATH on a renderer to capture the
## corresponding timed frames, including the reduced-light profile.
extends SceneTree

const Impact=preload("res://combat/impact.gd")
const Rig=preload("res://cast/operator.gd")
const Sim=preload("res://combat/engagement.gd")
const Tactics=preload("res://combat/sim_ai.gd")
const Batch=preload("res://combat/impact_batch.gd")
const Space=preload("res://combat/sim_space.gd")
const Blade=preload("res://combat/impact_deflect.gd")
const Layout=preload("res://world/layout.gd")

var checks:=0
var errors:=0
var cam:Camera3D
var fx:Impact
var op:Rig
var guard:Rig
var marks:=[]
var sounds:=[]
var output:=""
var peak:=0
var render_count:=0
var target:Dictionary
var sim:Sim

func _initialize()->void:begin.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	if errors<15:printerr("FAIL ",why)
	errors+=1

func make(quality:int,reduced:bool,ranged:bool,obstacle:=false)->void:
	fx.clear()
	var layout:={"bounds":Rect2(-11.,-15.,22.,25.),"blocks":[],"spawn":Vector3.ZERO,
		"spots":[Vector3(0.,.0,-6.5),Vector3(-5.,.0,-4.),Vector3(5.,.0,-4.)],"deck":1}
	if obstacle:layout.blocks.append({"rect":Rect2(-2.,-3.,4.,.47),"type":"wall","h":1.91})
	sim=Sim.new()
	sim.setup(1,1,{},layout,617)
	for f in sim.foes:
		if f.kind==("sentry" if ranged else "blade"):target=f
	sim.foes.assign([target])
	target.pos=Vector3(0.,.0,-6.5 if ranged else -1.2)
	target.yaw=PI
	target.misfire=false
	fx.setup(quality,reduced);fx.survey(layout);fx.bind_survey(sim.space)
	fx.bind_actor(0,op)
	fx.bind_actor(target.uid,guard)
	fx.mark(sim.player,sim.foes)
	sim.fx.connect(fx.fx)
	sim.cue.connect(func(key,_gain,_pitch):sounds.append(key))
	marks.clear();sounds.clear()
	op.position=sim.player.pos
	op.rotation.y=.0
	op.weapon("knife")
	op.pose("parry",.0)
	guard.position=target.pos
	guard.rotation.y=PI
	guard.weapon(target.hand)
	guard.pose("aim" if ranged else "slash",.0 if ranged else .34)

func action(ranged:bool)->void:
	sim.guarding=true
	sim.parry_left=.155
	check(Tactics._telegraph(sim,target,"shot" if ranged else "slash",target.pos.length()),"ordinary enemy attack")
	target.warning_left=.001
	check(target.warning==("gun" if ranged else "gold"),"unmarked bullet or gold blade may be parried")
	Tactics._watch(sim,target,1./60.)
	fx.tick(.0)

func intercept(ranged:bool,tier:int,reduced:bool)->void:
	make(tier,reduced,ranged)
	action(ranged)
	var key:="deflect" if ranged else "parry"
	check(sim.stats.parries==1 and sim.player.hp==sim.player.max_hp and sim.perfects==1,"successful "+key)
	check(sim.stats.shot==0 and target.hp==target.max_hp,"no invented player round or counter damage")
	check(sounds.count("parry")==1,"one retained parry cue")
	check(fx._active.size()==(2 if ranged else 1),"batch count "+key)
	if fx._active.is_empty():return
	var pulse:=fx._active[-1]
	check(pulse.key==key,"correct event "+key)
	check(pulse.mat.get_shader_parameter("reduced")==reduced,"reduced flag")
	check(pulse.mat.get_shader_parameter("quality")==(0 if reduced else tier),"coverage budget")
	var edge:=Blade.edge(op)
	var on_edge:=Geometry3D.get_closest_point_to_segment(pulse.position,edge[0],edge[1])
	check(on_edge.distance_to(pulse.position)<.049,"strikes posed edge")
	check(pulse.basis.is_conformal() and absf(pulse.basis.determinant()-1.)<.001,"orthonormal tangents")
	if tier>=1 and not reduced:
		check(fx._lights.any(func(l):return l.visible and l.light_color.b>l.light_color.r),"cold glint")
	else:
		check(fx._lights.all(func(l):return not l.visible),"no point light")
	if ranged and pulse.key==key:
		var shot:=fx._active[0]
		var contact:Vector3=shot.transform*Vector3(shot.mat.get_shader_parameter("shift"))
		var origin:Vector3=pulse.transform*Vector3(pulse.mat.get_shader_parameter("socket"))
		check(shot.key=="shot" and shot.mat.get_shader_parameter("intercepted"),"single inbound trace")
		check(contact.distance_to(on_edge)<.003 and shot.position.distance_to(origin)<.004,"both endpoints registered")
		var dst:Vector3=pulse.transform*Vector3(pulse.mat.get_shader_parameter("shift"))
		var length:=pulse.position.distance_to(dst)
		check(absf(dst.y-.005)<.002 and absf(dst.x)>1. and length<10.,"slanted return reaches floor")
		check(pulse.custom_aabb.has_point(pulse.to_local(dst)),"culling bound")
		var delay:=pulse.arrival
		fx.tick(.0)
		check(marks.is_empty() and pulse.age==.0 and fx._scars._used==0,"pause")
		fx.tick(delay-.002)
		check(marks.is_empty(),"no early contact")
		fx.tick(.003)
		check(marks.size()==1 and marks[0][0]=="skip" and marks[0][1].distance_to(dst)<.001,"ordered landing")
		check(fx._scars._used==1,"one decal")
		fx.tick(.1)
		check(marks.size()==1,"one surface cue")
	else:
		fx.tick(.14)
		check(marks.is_empty() and fx._scars._used==0,"blade-only effect")
	fx.tick(1.6)
	check(fx._active.is_empty(),"expiry")
	fx.clear()
	check(not fx._scars.visible and not fx._guide.visible,"clear")

func protected()->void:
	make(1,false,true,true)
	action(true)
	check(sim.stats.absorbed==0 and sim.stats.parries==0,"wall stops the attack")
	check(not fx._active.any(func(b):return b.key=="deflect"),"no reflection on miss")
	make(1,false,true)
	var gate:={"bounds":Rect2(-13.,-14.,26.,22.),"blocks":[{"type":"wall","h":2.,"rect":Rect2(-6.,-1.21,12.,.3)}]}
	var next:=Space.new(gate)
	fx.survey(gate);fx.bind_survey(next)
	fx.fx("deflect",Vector3(.0,1.22,-.5),Vector3(.0,1.45,-6.),Sim.MINT)
	fx.tick(.0)
	var ring:=fx._active[-1]
	check(not ring.landing.is_empty() and ring.landing.key=="concrete","hard target")
	var at:Vector3=ring.transform*Vector3(ring.mat.get_shader_parameter("shift"))
	check(absf(at.z+.91)<.0003 and at.y>.0,"stops at first plane")
	fx.tick(.032)
	fx.clear()
	fx.tick(.5)
	check(marks.is_empty() and not fx._scars.visible,"no stale impacts after changing stage")
	make(2,false,true)
	fx.fx("shot",Vector3(.0,1.4,.0),Vector3(.0,1.4,-10.),Sim.ALLY)
	fx.fx("deflect",Vector3(.0,1.3,-.5),Vector3(.0,1.4,-6.),Sim.MINT)
	fx.tick(.0)
	check(not fx._active[0].mat.get_shader_parameter("intercepted"),"friendly round is not re-aimed")
	fx.tick(3.)
	check(fx._active.is_empty() and marks.is_empty(),"a seek skips transient and sound but retains the mark")

func open_decks()->void:
	# Navigation barriers close lift shafts and the harbour basin. They
	# cannot support a floating impact mark, splash or spent cartridge.
	make(1,false,true)
	var inlet:=Rect2(-6.,-6.,12.,12.)
	var source:=Vector3(.0,1.6,.61)
	var aim:=Vector3(.0,.62,-.25)
	var clinks:=[]
	var listen:=func(p,_strength):clinks.append(p)
	fx.casing.connect(listen)
	for sea in [false,true]:
		var kind:="berth" if sea else "pit"
		var layout:={"deck":1,"bounds":Rect2(-11.,-15.,22.,25.),"holes":[inlet],
			"blocks":[{"rect":inlet,"h":.62,"type":kind}]}
		if sea:layout.water_level=-.93
		fx.clear();marks.clear()
		fx.survey(layout);fx.bind_survey(Space.new(layout))
		var report:={"origin":source,"target":-1,"material":kind,"zone":"cover","weapon":"rifle"}
		var hit:=fx._world.contact(aim,source,report)
		check(hit.key==("wet" if sea else "void") and not hit.get("stain",false),"opening at "+kind)
		check(absf(hit.point.y-(-.911 if sea else -1.42))<.002,"below deck plane")
		check(fx._world.aperture(aim,source,{"material":"cutter"}).is_empty(),"real metal inside basin")
		check(fx._world.aperture(aim,source,{"target":3}).is_empty(),"do not move actor contact")
		fx.fx("shot",source,aim,Sim.ALLY)
		fx.fx("metal",aim,source,Sim.GOLD)
		fx.shot(report)
		fx.tick(.0)
		var tracer:=fx._active[0]
		var destination:Vector3=tracer.transform*Vector3(tracer.mat.get_shader_parameter("shift"))
		check(destination.distance_to(hit.point)<.001,"tracer over "+kind)
		check(fx._active.size()==(2 if sea else 1) and fx._scars._used==0,"no midair impact")
		check(marks.size()==int(sea) and (not sea or marks[0][0]=="wet"),"splash only in water")
		check(fx._cases._cases.size()==1,"ejected")
		fx.tick(1.14);fx.tick(.016)
		check(fx._cases._cases.is_empty() and clinks.is_empty(),"cartridge falls through "+kind)
		if sea:
			layout.blocks.append({"rect":Rect2(-1.2,-.95,2.4,.31),"type":"cutter","h":2.1})
			fx.survey(layout)
			var hull:=fx._world.contact(aim,source,report)
			check(hull.key=="steel" and absf(hull.point.z+.64)<.001,"gunwale stops a grazing shot")
	fx.casing.disconnect(listen)

func surveyed_shaft()->void:
	# Verify all four edges, looking over each guard wall and directly
	# down into the opening. Navigation keeps the entire solid footprint.
	for sector in [8,10]:
		var layout:=Layout.map(sector)
		var space:=Space.new(layout)
		var walls:=0
		fx.survey(layout)
		for item in layout.blocks:
			if item.type!="pit":continue
			walls+=4
			var box:Rect2=item.rect
			var mid:=Vector3(box.get_center().x,.0,box.get_center().y)
			var deep:=mid+Vector3.DOWN*2.9
			var straight:=space.cast(mid+Vector3.UP*3.,deep)
			check(straight.zone=="miss" and straight.point==deep,"no invisible floor")
			check(not space.clear(mid),"pit still impassable")
			for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				var edge:Vector3=mid+axis*.5*(box.size.x if axis.x else box.size.y)
				var outside:Vector3=edge+axis*.59
				var low:=space.cast(outside+Vector3.UP*.72,mid+Vector3.UP*.72)
				check(low.material=="pit" and low.normal.is_equal_approx(axis),"outside of rail")
				check(not space.can_run(outside,mid) and not space.can_cut(outside,mid),"closed route")
				check(space.crouchable(outside) and space.shield_from(mid,outside).is_finite(),"protects player")
				var p:Vector3=edge-axis*.086
				var cap:=space.cast(p+Vector3.UP*2.,p)
				check(cap.material=="pit" and absf(cap.point.y-item.h)<.001,"guard cap")
				var fx_hit:=fx._world.contact(cap.point,p+Vector3.UP*2.,cap)
				check(fx_hit.key=="steel" and absf(fx_hit.point.y-item.h)<.001,"real railing flash")
				var angled:=space.cast(outside+Vector3.UP*2.81,deep)
				check(angled.zone=="miss","downward sightline over the handrail")
				var rear:=space.cast(mid+Vector3.DOWN,outside+Vector3.DOWN)
				check(rear.material=="pit" and rear.normal.is_equal_approx(-axis),"inside of shaft")
				var solid:=space.cast(outside+Vector3.UP*1.61,outside+Vector3.DOWN)
				check(solid.material=="floor" and absf(solid.point.y)<.001,"solid deck beside well")
		check(walls>0 and space._surface.count("pit")==walls,"four walls per pit")

	var port:=Layout.map(6)
	var water:=Space.new(port)
	fx.survey(port)
	for hole:Rect2 in port.holes:
		var mid:=Vector3(hole.get_center().x,.0,hole.position.y+.91)
		var source:=mid+Vector3.UP*1.46
		var short:=water.cast(source,mid+Vector3.DOWN*.21)
		check(short.zone=="miss","empty space above basin")
		var wet:=water.cast(source,mid+Vector3.DOWN*3.)
		check(wet.material=="water" and absf(wet.point.y-port.water_level)<.001,"actual water surface")
		var hit:=fx._world.contact(wet.point,source,wet)
		check(hit.key=="wet" and absf(hit.point.y-port.water_level)<.001 and not hit.stain,"splash matches waterline")
		check(not water.clear(mid),"nobody walks on water")
	var cabin:=water.cast(Vector3(4.52,1.77,-6.07),Vector3(12.,1.77,-6.07))
	check(cabin.material=="cutter" and absf(cabin.point.x-6.975)<.01,"metal cabin within basin")
	var seam:=water.cast(Vector3(5.6,.37,-2.27),Vector3(5.6,.37,-10.47))
	check(seam.zone=="miss","no walls between berth sections")

func stress()->void:
	for tier in [2,0,1]:
		make(tier,false,true)
		for i in 129:
			var dir:=Vector3(cos(i*.12),.0,sin(i*.12))
			var from:=Vector3.UP*1.26+dir*7.1
			fx.fx("shot",from,Vector3.UP*1.25,Sim.ENEMY)
			fx.fx("deflect" if i%3 else "parry",Vector3.UP*1.25+dir*.52,from,Sim.MINT)
			if i==24:fx.setup(tier,true)
			if i==83:fx.setup(tier,false)
			fx.tick(1./60.)
			var used:=fx._active.size()
			peak=maxi(peak,used)
			check(used<=Impact.LIMITS[tier] and fx.get_child_count()<=27,"pool bounds")
			if i>=24 and i<83:
				check(fx._lights.all(func(l):return not l.visible),"live light switch")
			for pulse in fx._active:
				check(pulse.transform.is_finite() and pulse.basis.is_conformal(),"finite flight")
				if pulse.key not in ["shot","parry","deflect"]:
					check(not pulse.mat.get_shader_parameter("intercepted"),"cleared material")
		fx.tick(3.)
		check(fx._active.is_empty() and fx._landings.is_empty(),"drain without trailing nodes")
func render()->void:
	cam.look_at_from_position(Vector3(1.79,1.84,1.12),Vector3(.0,1.19,-.56),Vector3.UP)
	cam.fov=41.
	for ranged in [false,true]:
		for reduced in [false,true]:
			make(1,reduced,ranged)
			action(ranged)
			for ms in [0,42,42,37]:
				fx.tick(float(ms)*.001)
				await RenderingServer.frame_post_draw
				var file:="%02d_%s_%s.jpg"%[render_count,"deflect" if ranged else "parry","reduced" if reduced else "full"]
				check(root.get_texture().get_image().save_jpg(output+"/"+file,.924)==OK,"capture")
				render_count+=1
func begin()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0]!="full" and DisplayServer.get_name()!="headless":
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	cam=Camera3D.new();root.add_child(cam);cam.current=true
	fx=Impact.new();root.add_child(fx)
	fx.surface_struck.connect(func(k,p):marks.append([k,p]))
	op=Rig.new();guard=Rig.new()
	root.add_child(op);root.add_child(guard)
	op.setup("hero",1);guard.setup("guard",1)
	for kind in ["parry","deflect"]:
		var batch:=Batch.new()
		var geometry:=batch.build(kind)
		check(geometry.get_surface_count()==1 and geometry.surface_get_array_len(0)<=252,"one bounded batch")
		var active:=0
		for idx in range(0,batch._shape.size(),16):
			if int(batch._shape[idx])%16==(Batch.SWEEP if kind=="parry" else Batch.RETURN_LINE):active+=1
		check(active>0,"distinct primitive")
	for level in 3:
		for dim in [false,true]:
			intercept(false,level,dim)
			intercept(true,level,dim)
	protected()
	open_decks()
	surveyed_shaft()
	stress()
	if output!="":await render()
	op.free();guard.free();fx.free();cam.free()
	print("Deflections ",checks," checks, peak ",peak," effects, ",render_count," frames, ",errors," failures")
	quit(int(errors>0))
