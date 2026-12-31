## Headless regression tests for transient bursts, timing and trajectory markers.
## godot --headless --path game --script ../tests/impact_check.gd
extends SceneTree
const Impact = preload("res://combat/impact.gd")
const Batch = preload("res://combat/impact_batch.gd")
const Marks = preload("res://combat/impact_marks.gd")
const Fabric = preload("res://world/fabric.gd")
const EYE := Color("ffe0a8")
var checks:=0
var issues:=0
var max_us:=0
var elapsed_us:=0
var total_ticks:=0
var peak_visible:=0
var peak_marks:=0
var peak_meshes:=0

class Dummy extends Node3D:
	var loadout:="pistol"
	var tip:=Vector3(.31,1.28,-.61)
	var hand:=Vector3(.32,1.22,-.42)
	func point(key:String)->Vector3:
		match key:
			"muzzle":return to_global(Vector3(.23,1.26,-.71))
			"hand_r":return to_global(hand)
			"blade":return to_global(tip)
			_:return to_global(Vector3.UP*1.23)

func _initialize() -> void:
	begin.call_deferred()

func insist(ok:bool,message:String) -> void:
	checks+=1
	if ok:return
	issues+=1
	if issues<15:push_error(message)

func foe(uid:int) -> Dictionary:
	var az:=uid*.89
	var at:=Vector3(4.*sin(az),0.,4.*cos(az))
	return {"uid":uid,"hp":80.,"hand":"knife","action":"idle","pos":at,"yaw":az,"aim":Vector3.ZERO,
		"pattern":["slash","smash","shot","charge"][uid%4],"reach":5.,"radius":1.18,
		"wind":.39,"locked":false,"warning":"red" if uid%2 else "gold"}

func _blueprints() -> void:
	var largest:=0
	for key in Impact.ORDER:
		var batch:=Batch.new()
		var geometry:=batch.build(key)
		insist(geometry!=null and geometry.get_surface_count()==1,key+" requires exactly one draw batch")
		insist(geometry.custom_aabb.size.length()>=5. and batch.span>0. and batch.span<2.,key+" timing or bounds")
		var indices:=geometry.surface_get_array_index_len(0)
		var vertices:=geometry.surface_get_array_len(0)
		insist(indices>0 and indices%6==0 and indices*2==vertices*3,key+" quad indices")
		insist(vertices<256,key+" exceeds burst budget")
		largest=maxi(largest,vertices)
		for value in batch._shape:insist(is_finite(value),key+" shape")
		for value in batch._move:insist(is_finite(value),key+" flight")
		for uv in batch._u:insist(uv.x>0. and uv.y>0. and uv.x<1. and uv.y<1.,key+" uv")
	print("Impact library ",Impact.ORDER.size()," templates, largest ",largest," vertices")

func _player() -> Dictionary:
	return {"uid":0,"action":"idle","hand":"rifle","hp":120.,"pos":Vector3.ZERO}

func _pose(fx:Impact,hero:Dictionary,foes:Array) -> void:
	var actor:=Dummy.new()
	root.add_child(actor)
	fx.bind_actor(0,actor)
	fx.mark(hero,foes)
	var grip:=actor.point("muzzle")
	fx.fx("shot",grip-Vector3.UP*.32,Vector3(4.,1.,-4.),EYE)
	fx.tick(.016)
	insist(fx._active.size()==1,"shot")
	insist(fx._active[0].position.is_equal_approx(grip),"muzzle attachment")
	insist(fx._active[0].mat.get_shader_parameter("sidearm"),"sidearm port")
	var delta:Vector3=fx._active[0].mat.get_shader_parameter("shift")
	insist((fx._active[0].transform*delta).is_equal_approx(Vector3(4.,1.,-4.)),"tracer must end at simulated contact")
	fx.tick(.10)
	var stalled:float=fx._active[0].age
	for _i in 4:fx.tick(.0)
	insist(fx._active[0].age==stalled,"pause")
	fx.tick(1.4)
	insist(fx._active.is_empty() and not fx._guide.visible,"shot expiry")
	hero.action="heavy"
	hero.hand="knife"
	fx.fx("heavy",Vector3.UP,Vector3.FORWARD,EYE)
	for i in 8:
		actor.hand=Vector3(-.4+i*.13,1.04,-.42)
		actor.tip=actor.hand+Vector3(.0,.187,-.23)
		fx.tick(.016)
	insist(fx._active.is_empty(),"no fallback ribbon for a bound rig")
	insist(fx._guide.vertices>=12 and fx._guide.visible,"knife edge")
	hero.action="idle"
	fx.tick(.25)
	insist(fx._guide.vertices==0 and not fx._guide.visible,"residual knife")
	# A rig may be destroyed after the presentation step but before unbinding.
	actor.free()
	fx.tick(.01)
	fx.bind_actor(0,null)
	fx.clear()

func _warnings(fx:Impact,hero:Dictionary) -> void:
	var enemy:=foe(2)
	enemy.pos=Vector3(0,0,-3.)
	enemy.aim=Vector3(0,0,0.)
	enemy.radius=.7
	enemy.reach=4.
	fx.mark(hero,[enemy])
	for type in ["shot","charge","slash","smash"]:
		enemy.pattern=type
		var minimum:=INF
		var maximum:=-INF
		for w in [0.,.45,.85,1.]:
			enemy.wind=w
			enemy.locked=w>.75
			fx.tick(.015)
			if type=="shot":
				insist(not fx._guide.visible and fx._guide.vertices==0,"no aiming stripe")
				continue
			insist(fx._guide.visible and fx._guide.vertices>=18 and fx._guide.vertices<=700,"warnings "+type)
			var surface:=fx._guide.mesh.surface_get_arrays(0)
			var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
			insist(points.size()==fx._guide.vertices,"warning batch shape")
			for p in points:
				insist(p.is_finite(),"finite telegraph geometry")
				if absf(p.y-Marks.FLOOR)>.005:continue
				minimum=minf(p.z,minimum)
				maximum=maxf(p.z,maximum)
				var xz:=Vector2(p.x,p.z)
				match type:
					"charge":insist(absf(p.x)<.8,"lane width")
					"smash":insist(xz.length()<=.76,"smash radius")
					"slash":insist((xz-Vector2(0,-3.)).length()<4.1,"slash reach")
		if type=="shot":continue
		var min_z:float=-.70 if type=="smash" else -3.
		var max_z:float=.70 if type=="smash" else 1.
		insist(minimum>=min_z-.1 and minimum<=min_z+.17,type+" bounds near")
		insist(maximum>=max_z-.13 and maximum<=max_z+.1,type+" bounds far")
	enemy.hp=.0
	fx.tick(.01)
	insist(not fx._guide.visible,"dead foe warning")
	enemy.hp=100.
	enemy.warning=""
	fx.tick(.01)
	insist(not fx._guide.visible,"ended warning")
	fx.clear()

func _exercise(fx:Impact,quality:int,reduced:bool) -> void:
	fx.setup(quality,reduced)
	var hero:=_player()
	_pose(fx,hero,[])
	_warnings(fx,hero)
	for key in Impact.ORDER:fx.fx(key,Vector3.UP,Vector3.FORWARD,EYE)
	fx.tick(.01)
	var cap:int=Impact.LIMITS[quality]
	insist(fx._active.size()==mini(Impact.ORDER.size(),cap),"all signals")
	fx.tick(2.)
	insist(fx._active.is_empty(),"expired signals")
	for _i in 80:fx.fx("hit",Vector3.UP,Vector3.ZERO,EYE)
	fx.tick(.012)
	insist(fx._active.size()==cap,"pool cap")
	fx.fx("parry",Vector3.UP,Vector3.RIGHT,EYE)
	fx.tick(.012)
	insist(fx._active[-1].key=="parry","priority interception")
	fx.clear()
	fx.fx("shot",Vector3.INF,Vector3.FORWARD,EYE)
	fx.fx("bogus",Vector3.ZERO,Vector3.FORWARD,EYE)
	fx.tick(.03)
	insist(fx._active.is_empty(),"unexpected events")
	fx.fx("metal",Vector3(1.,.04,.0),Vector3(0.,1.,-5.),EYE)
	fx.tick(.01)
	insist(fx._active.size()==1 and fx._active[0].key=="skip","surface kick on intentional miss")
	fx.tick(2.)
	var group:Array[Dictionary]=[]
	for j in 4:group.append(foe(j+1))
	fx.mark(hero,group)
	for frame in 180:
		for j in group.size():
			var unit:=group[j]
			unit.wind=fmod(j*.26+float(frame)/50.,1.)
			unit.locked=unit.wind>.75
		if frame%3==0:
			fx.fx("shot",Vector3.UP*1.21,group[0].pos+Vector3.UP,EYE)
			fx.fx("metal",group[0].pos+Vector3.UP,Vector3.UP,EYE)
		if frame%8==0:fx.fx("dodge",Vector3.ZERO,Vector3.RIGHT*2.,EYE)
		var before:=Time.get_ticks_usec()
		fx.tick(1./60.)
		var time:=Time.get_ticks_usec()-before
		elapsed_us+=time
		total_ticks+=1
		max_us=maxi(time,max_us)
		peak_visible=maxi(peak_visible,fx._active.size())
		peak_marks=maxi(peak_marks,fx._guide.vertices)
		peak_meshes=maxi(peak_meshes,fx.get_child_count())
		insist(fx._active.size()<=cap,"capacity exceeded")
		insist(fx._guide.vertices<1800,"warning vertex cap")
		if reduced or quality==0:
			for lamp in fx._lights:insist(not lamp.visible,"restricted lighting")
	insist(fx._guide.visible,"active warnings")
	fx.clear()
	insist(fx._active.is_empty() and not fx._guide.visible,"reset")
	for child in fx.get_children():insist(not child.visible,"inactive batch on screen")

class Prop extends Node3D:
	var fixture_indices:=0

func _metadata(fx:Impact)->void:
	fx.setup(2,false)
	var actor:=Dummy.new()
	root.add_child(actor)
	fx.bind_actor(0,actor)
	var a:=actor.point("muzzle")
	var b:=a+Vector3.FORWARD*5.
	for zone in ["head","body","shield"]:
		var shield:bool=zone=="shield"
		fx.fx("shot",a,b,EYE)
		fx.fx("metal" if shield else "hit",b,a,EYE)
		if shield:fx.fx("break",b,b,EYE)
		fx.shot({"zone":zone,"origin":a,"point":b,"normal":Vector3.BACK,"material":"shield" if shield else "flesh","broken":shield})
	fx.tick(.0)
	insist(fx._active.size()==6,"a plate break replaces its coincident metal flash")
	insist(fx._active[1].key=="head" and fx._active[3].key=="hit" and fx._active[5].key=="break","queued reports stay separate")
	insist(not fx._scars.visible,"no floating scars on animated actors")
	var flash:=fx._active[0]
	var first:float=fx._lights[0].light_energy
	actor.position+=Vector3(.0,.056,.03)
	fx.tick(.016)
	var offset:Vector3=flash.mat.get_shader_parameter("socket")
	var tracer:Vector3=flash.mat.get_shader_parameter("shift")
	insist((flash.transform*offset).is_equal_approx(actor.point("muzzle")),"flash follows the recoiling gun")
	insist((flash.transform*tracer).is_equal_approx(b),"recoil must not move the trace")
	insist(first>0. and fx._lights[0].light_energy<first,"light decay")
	actor.free()
	fx.tick(.01)
	fx.tick(.11)
	for lamp in fx._lights:insist(not lamp.visible,"lights persist too long")
	fx.clear()
	actor=Dummy.new()
	root.add_child(actor)
	fx.bind_actor(0,actor)
	var start:=a+Vector3.BACK*.38
	fx.fx("shot",start,start+Vector3.FORWARD*.04,EYE)
	fx.shot({"origin":start,"obstructed":true})
	fx.tick(.0)
	insist(fx._active[0].position==start,"occluded bore must not attach through cover")
	actor.free()
	fx.clear()

func _brass(fx:Impact)->void:
	var sounds:Array=[]
	var listen:=func(at:Vector3,strength:float):sounds.append([at,strength])
	fx.casing.connect(listen)
	var p:=Vector3(.1,1.43,-.7)
	var end:=p+Vector3.FORWARD*6.
	var seed_pose:=Transform3D.IDENTITY
	for level in [2,0,1]:
		fx.setup(level,false)
		fx.fx("shot",p,end,EYE)
		fx.tick(.0)
		var brass:=fx._cases
		insist(brass.visible and brass.multimesh.visible_instance_count==1,"one model per fired round")
		insist(brass.multimesh.mesh.get_surface_count()==1 and brass.multimesh.mesh.surface_get_array_index_len(0)<768,"lathed brass draw budget")
		var c:=brass._cases[0]
		var rest:=c.pos
		insist(rest.is_equal_approx(p+Vector3(.029,-.002,.518)),"receiver ejector")
		fx.tick(.0)
		insist(c.pos==rest,"stopped clock must also freeze ejection")
		fx.tick(.032)
		var pose:=Transform3D(c.frame,c.pos)
		if level==2:seed_pose=pose
		else:insist(seed_pose.is_equal_approx(pose),"reset preserves casing seed at every tier")
		insist(c.pos.x>rest.x and c.pos.y>rest.y and c.frame!=Basis.IDENTITY,"brass tumbles up and right")
		var rebound:=false
		for i in 166:
			fx.tick(1./120.)
			insist(c.pos.is_finite() and c.pos.y>=.006,"brass fell through deck")
			if c.struck==1 and c.pos.y>.068:rebound=true
		insist(rebound and c.settled and absf(c.frame.z.y)<.001,"brass must bounce and lie flat")
		insist(sounds.size()==2 and sounds[0][1]>sounds[1][1] and sounds[1][1]>.0,"two diminishing casing cues")
		sounds.clear()
		fx.tick(4.5)
		insist(not brass.visible and brass._cases.is_empty(),"spend expired cases")
		for i in 44:
			fx.fx("shot",p,end,EYE)
			fx.tick(.016)
		insist(brass.multimesh.visible_instance_count==Impact.Cases.LIMITS[level],"casing instance ceiling")
		insist(brass._cases.size()+brass._reserve.size()<=18,"casing pool remains bounded")
		fx.clear()
		sounds.clear()
		fx.tick(1.)
		insist(sounds.is_empty() and not brass.visible,"reset kills pending casing cues")
	fx.casing.disconnect(listen)
	fx.setup(0,false)
	fx.survey({"blocks":[{"rect":Rect2(.38,-1.,.25,2.),"h":2.,"type":"case"}]})
	fx.fx("shot",p,end,EYE)
	fx.tick(.0)
	fx.tick(.195)
	var brass_case:=fx._cases._cases[0]
	insist(brass_case.pos.x<.38 and brass_case.velocity.x<.0,"a fast casing rebounds from the cover wall")
	fx.clear()

func _surfaces(fx:Impact)->void:
	var site:=Prop.new()
	root.add_child(site)
	var layout:={"deck":1,"blocks":[],"bounds":Rect2(-5.,-5.,10.,10.)}
	var kit:=Fabric.new()
	kit.configure(1,2)
	var types:=["case","road","booth","rack"]
	var keys:=["steel","concrete","glass","soft"]
	var finishes:=[Fabric.Finish.STEEL,Fabric.Finish.CAST,Fabric.Finish.GLASS,Fabric.Finish.RUBBER]
	for i in 4:
		var x:=float(i)*2.-3.
		layout.blocks.append({"rect":Rect2(x-.8,-2.,1.6,1.),"h":2.,"type":types[i]})
		kit.face(Vector3(x,1.,-1.11),Vector3.RIGHT*1.6,Vector3.UP*2.,"829099",finishes[i])
	site.fixture_indices=kit.structure.idx.size()
	# An unrelated foreground sheet following the last fixture must be ignored.
	kit.face(Vector3(.0,1.,-1.005),Vector3.RIGHT*8.,Vector3.UP*2.,"596974")
	kit.flush(site,null,null)
	fx.setup(2,false)
	fx.survey(layout,site)
	insist(fx._world._faces!=null and fx._world._paint.size()==8,"index only survey triangles")
	for i in 4:
		var point:=Vector3(float(i)*2.-3.,1.,-1.)
		var from:=point+Vector3.BACK*3.
		fx.fx("metal",point,from,EYE)
		fx.tick(.0)
		var pulse:=fx._active[-1]
		insist(pulse.key==keys[i],"surface response "+keys[i])
		insist(absf(pulse.position.z+1.11)<.003 and pulse.basis.z.is_equal_approx(Vector3.BACK),"surface point and normal")
	insist(fx._scars._used==3,"glass, steel and concrete retain marks")
	var shifted:=fx._world.contact(Vector3(-3.,1.,-1.),Vector3(-3.,1.,2.),{"material":"steel","exact":true})
	insist(absf(shifted.point.z+1.11)<.003,"a verified contact still conforms to visible trim")
	var before:=fx._scars._used
	fx.fx("metal",Vector3(-3.,1.,-1.),Vector3(-3.,1.,2.),EYE)
	fx.tick(.0)
	insist(fx._scars._used==before,"overlapping marks are coalesced")
	fx.fx("metal",Vector3(0.,.04,.0),Vector3.UP,EYE)
	fx.tick(.0)
	insist(fx._active[-1].key=="skip","dry interior floor")
	fx.tick(2.)
	insist(fx._scars.visible and fx._active.is_empty(),"contact scars persist past debris")
	fx.clear()
	layout.deck=0
	fx.survey(layout,site)
	for level in [2,1,0]:
		fx.setup(level,false)
		insist((fx._world._faces==null)==(level==0),"low preset releases triangle index")
		for i in 54:
			var at:=Vector3(-2.+i*.067,.04,.0)
			fx.fx("metal",at,at+Vector3.UP,EYE)
			fx.tick(.01)
		insist(fx._active[-1].key=="wet","wet exterior floor")
		insist(fx._scars.multimesh.visible_instance_count==Impact.Scars.CAPACITY[level],"decal draw limit")
		fx.clear()
	var a:=Vector3(.0,1.1,2.)
	var b:=Vector3(.0,1.,-2.)
	fx.fx("shot",a,b,EYE)
	fx.fx("metal",b,a,EYE)
	fx.shot({"origin":a,"zone":"cover","material":"glass","normal":Vector3.BACK,"exact":true})
	fx.tick(.0)
	insist(fx._scars._used==1 and fx._active[-1].key=="glass","exact range surfaces support marks without geometry")
	fx.clear()
	fx.survey({"deck":-1,"second":true,"impact_bounds":Rect2(-6.,-22.,12.,27.)})
	var n:=Vector3(.14,.0,1.).normalized()
	fx.fx("shot",a,b,EYE)
	fx.fx("metal",b,a,EYE)
	fx.shot({"origin":a,"zone":"head","plate":true,"normal":n,"material":"armor"})
	fx.tick(.0)
	insist(fx._active[-1].key=="steel" and fx._active[-1].basis.z.is_equal_approx(n),"range plate keeps the actual steel normal")
	insist(fx._scars._used==0,"moving plate owns its own attached mark")
	fx.fx("metal",Vector3(.0,.0,-19.),a,EYE)
	fx.tick(.0)
	insist(fx._scars._used==1 and fx._active[-1].key=="skip","range floor extends beyond player bounds")
	fx.clear()
	fx.survey({})
	site.free()

class Walker extends Node3D:
	var bones:={
		"hip":Transform3D(Basis.IDENTITY,Vector3.UP*.93),
		"chest":Transform3D(Basis.IDENTITY,Vector3.UP*1.32),
		"foot_l":Transform3D(Basis.IDENTITY,Vector3(-.16,.084,-.06)),
		"foot_r":Transform3D(Basis.IDENTITY,Vector3(.16,.084,.06))}

func _footprints(fx:Impact)->void:
	var actor:=Walker.new()
	root.add_child(actor)
	fx.bind_actor(0,actor)
	fx.mark(_player(),[])
	for level in [0,1,2]:
		fx.setup(level,false)
		actor.visible=true
		actor.bones.foot_r.origin.y=.084
		fx.tick(.016)
		insist(fx._scars.visible and fx._scars._count==3,"body and grounded feet share the contact draw")
		actor.bones.foot_r.origin.y=.47
		fx.tick(.016)
		insist(fx._scars._count==2,"raised foot leaves the ground")
		actor.visible=false
		fx.tick(.016)
		insist(not fx._scars.visible,"hidden actor has no shadow")
	actor.free()
	fx.tick(.0)
	fx.clear()

func begin() -> void:
	_blueprints()
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.position=Vector3(1.,3.,6.)
	cam.current=true
	var fx:=Impact.new()
	root.add_child(fx)
	for level in [0,1,2]:
		for reduced in [false,true]:_exercise(fx,level,reduced)
	insist(peak_meshes<=27,"too many nodes")
	_metadata(fx)
	_brass(fx)
	_surfaces(fx)
	_footprints(fx)
	fx.free()
	cam.free()
	print("Impact stress ",total_ticks," ticks, mean ",elapsed_us/total_ticks," us, peak ",max_us," us, max ",peak_visible," effects, ",peak_marks," guide vertices, ",peak_meshes," nodes")
	print("Impact checks ",checks," failures ",issues)
	quit(1 if issues>0 else 0)
