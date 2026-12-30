## godot --headless --path game --script ../tests/new_impacts.gd
## On GL, append -- /path/to/stills to inspect the discharge and pellet fan.
extends SceneTree

const Fx=preload("res://combat/impact.gd")
const Routes=preload("res://front/routes.gd")
const SRC:=Vector3(.19,1.41,-.87)
const HUE:=Color("ffe0a8")
const WALL:=Rect2(-3.,-13.,6.,1.)
const FIELD:=Rect2(-34.,-165.,68.,176.)
var fx:Fx
var problems:=0
var checks:=0

class Gun extends Node3D:
	var bones:={"weapon":Transform3D(Basis.IDENTITY,Vector3(.19,1.34,-.32))}
	var loadout:="sniper"
	func point(key:String)->Vector3:
		if key=="muzzle":return global_transform*bones.weapon*Fx.Sight.tip(loadout)
		return global_position

func _initialize()->void:
	start.call_deferred()

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok:
		problems+=1
		if problems<=12:push_error(reason)

func field(wet:bool=false)->Dictionary:
	return {"operation":true,"site":19,"wet":wet,"bounds":FIELD,"impact_bounds":FIELD,
		"blocks":[{"rect":WALL,"h":3.,"type":"concrete"}]}

func pellet(p:Vector3,mat:String="concrete",zone:String="cover")->Dictionary:
	return {"point":p,"origin":SRC,"normal":Vector3.BACK,"zone":zone,"material":mat,"target":-1,"uid":-1}

func volley()->Dictionary:
	var points:=[]
	points.append(pellet(Vector3(.0,1.4,-12.)))
	for i in 8:
		var radius:=.47+.16*sin(i*1.52)
		var offset:=Vector3(cos(i*.785),sin(i*.785),0.)*radius
		points.append(pellet(points[0].point+offset))
	var report:Dictionary=points[0].duplicate()
	report.pellets=points
	report.weapon="shotgun"
	return report

func queue(report:Dictionary)->void:
	fx.fx("shot",report.origin,report.point,HUE)
	if report.zone!="miss":fx.fx("metal",report.point,report.origin,HUE)
	fx.shot(report)
	fx.tick(.0)

func exercise(quality:int,reduced:bool)->void:
	fx.setup(quality,reduced)
	var site:=Node3D.new()
	root.add_child(site)
	for wet in [false,true]:
		fx.survey(field(wet),site)
		var p:=Vector3(-27.,.0,-150.)
		var ground:=fx._world.contact(p,SRC,pellet(p,"floor","floor"))
		check(not fx._world.interior and ground.stain,"outdoor floor bounds")
		check(ground.key==("wet" if wet else "skip"),"outdoor surface class")
	site.free()
	var report:=volley()
	queue(report)
	var shot:=fx._active[0]
	var ends:PackedVector4Array=shot.mat.get_shader_parameter("pellet_hits")
	check(shot.mesh.get_surface_count()==1 and shot.mesh.surface_get_array_len(0)<256,"single discharge draw budget")
	check(fx._active.size()==2 and fx._cases._cases.size()==1 and fx._cases._cases[0].shell,"one trigger, one casing")
	check(fx._scars._used==mini(9,Fx.Scars.CAPACITY[quality]),"bounded marks for all pellets")
	check(ends.size()==8,"secondary count")
	for i in ends.size():
		var point:=Vector3(ends[i].x,ends[i].y,ends[i].z)
		check(shot.custom_aabb.has_point(point),"spread bounds")
		check((shot.transform*point).is_equal_approx(report.pellets[i+1].point) and ends[i].w==2.,"spread point")
	fx.tick(1.3)
	var shell:=fx._cases._cases[0]
	check(shell.settled and shell.pos.y>.01 and shell.pos.y<.012,"hull radius on floor")
	fx.clear()
	report.pellets[1]=pellet(Vector3(1.,1.,-26.),"air","miss")
	report.pellets[2]=pellet(Vector3(1.,1.,-4.),"flesh","arm")
	report.pellets[3]=pellet(Vector3(-1.,1.,-7.),"armor","head")
	report.pellets[3].plate=true
	report.pellets[4]=pellet(Vector3(-2.,1.,-9.),"glass")
	queue(report)
	ends=fx._active[0].mat.get_shader_parameter("pellet_hits")
	check(ends[0].w==0. and ends[1].w==4. and ends[2].w==1. and ends[3].w==3.,"miss, flesh, plate and glass")
	check(fx._scars._used==5,"no midair or moving scars")
	fx.clear()
	var rig:=Gun.new()
	root.add_child(rig)
	for hand:String in ["sniper","shotgun","smg","lmg"]:
		fx.bind_actor(0,rig)
		rig.loadout=hand
		var hit:=volley() if hand=="shotgun" else pellet(Vector3(16.,1.5,-150.),"steel")
		hit.weapon=hand
		queue(hit)
		shot=fx._active[0]
		var ray:Vector3=shot.mat.get_shader_parameter("shift")
		check(shot.custom_aabb.has_point(ray) and (shot.transform*ray).distance_to(hit.point)<.001,"trace extent")
		check(shot.position.is_equal_approx(rig.point("muzzle")),"posed barrel")
		check(shot.mat.get_shader_parameter("gas")==Fx.GAS[hand],"weapon profile")
		if hand in ["sniper","shotgun"]:
			check(fx._cases._cases.is_empty(),"manual extraction delayed")
			rig.position.x+=.23
			fx.tick(.4*Fx.Arsenal.GUNS[hand].pose+.002)
		var c:=fx._cases._cases[0]
		check(c.pos.is_equal_approx(rig.global_transform*rig.bones.weapon*Fx.PORT[hand]),"ejector follows shoulder")
		check(c.size==Fx.Cases.SIZES[hand],"case dimensions")
		fx.clear()
	rig.free()
	for i in 32:
		queue(report)
		fx.tick(.013)
	check(fx._active.size()<=Fx.LIMITS[quality] and fx.get_child_count()<=27,"pooled pulses")
	check(fx._cases._cases.size()<=Fx.Cases.LIMITS[0 if reduced else quality],"brass capacity")
	if reduced or quality==0:
		for lamp in fx._lights:check(not lamp.visible,"restricted lighting")
	fx.clear()
	fx.survey({"deck":1})
	check(fx._world.interior and not fx._world.operation,"restore legacy survey")

func outdoor()->void:
	var partner:=Gun.new()
	root.add_child(partner)
	partner.position=Vector3(-2.,0.,-.34)
	partner.loadout="rifle"
	fx.setup(2,false)
	fx.survey(field())
	fx.bind_actor(-17,partner)
	fx.fx("shot",partner.position+SRC,Vector3(.0,1.,-12.),Color("70b2ae"))
	fx.tick(.0)
	check(fx._active[0].position.is_equal_approx(partner.point("muzzle")),"partner muzzle")
	check(fx._cases._cases[0].pos.is_equal_approx(partner.global_transform*partner.bones.weapon*Fx.PORT.rifle),"partner brass")
	fx.clear()
	partner.free()
	# A marksman on a distant roof must paint the full lane.
	var foe:={"uid":1,"hp":80.,"hand":"rifle","action":"aim","kind":"marksman",
		"pos":Vector3(0.,.0,-109.),"aim":Vector3.ZERO,"pattern":"shot","reach":111.,"warning":"red"}
	fx.mark({},[foe])
	fx.tick(.016)
	var vertices:PackedVector3Array=fx._guide.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far_z:=-INF
	for v in vertices:far_z=maxf(far_z,v.z)
	check(far_z>=1.99,"distant warning reaches target")
	foe.aim_ally=true
	foe.aim=Vector3(.0,.0,-7.)
	fx.mark({"uid":0,"action":"idle","hp":80.,"pos":Vector3(0.,.0,-22.)},[foe])
	fx.tick(.016)
	vertices=fx._guide.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	far_z=-INF
	for v in vertices:
		if v.y>1.:far_z=maxf(far_z,v.z)
	check(absf(far_z+7.)<.05,"warning aimed at partner stops at partner")
	fx.clear()
	var site:=Node3D.new()
	for i in range(Routes.FIRST,Routes.LAST+1):
		var survey:=Routes.plan(i)
		fx.survey(survey,site)
		check(not fx._world.interior and fx._world._wet==survey.wet and fx._world._floor==survey.bounds,"field "+survey.name)
		for block in survey.blocks:
			var r:Rect2=block.rect
			var p:=Vector3(r.get_center().x,block.h*.5,r.end.y)
			var contact:=fx._world.contact(p,p+Vector3.BACK*10.,pellet(p,block.type))
			check(contact.point.is_equal_approx(p) and contact.normal.is_normalized() and contact.key in ["steel","glass","concrete"],"cover "+survey.name)
	site.free()

func render(path:String)->void:
	DirAccess.make_dir_recursive_absolute(path)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=42.
	cam.current=true
	cam.look_at_from_position(Vector3(.97,1.72,1.55),Vector3(.12,1.46,-5.),Vector3.UP)
	var wall:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(10.,6.,1.)
	wall.mesh=mesh
	root.add_child(wall)
	wall.position=Vector3(.0,1.42,-12.5)
	var light:=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-43.,32.,.0)
	fx.setup(2,false)
	fx.survey(field())
	for hand:String in ["sniper","shotgun","smg","lmg"]:
		var hit:=volley() if hand=="shotgun" else pellet(Vector3(.0,1.4,-12.))
		hit.weapon=hand
		queue(hit)
		for frame in 2:
			fx.tick(.011 if frame==0 else .043)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_jpg(path+"/%s-%d.jpg"%[hand,frame],.96)==OK,"render")
		fx.clear()
	cam.free()
	wall.free()
	light.free()

func start()->void:
	fx=Fx.new()
	root.add_child(fx)
	for tier in 3:
		for reduced in [false,true]:exercise(tier,reduced)
	outdoor()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():await render(args[0])
	fx.free()
	print("Outdoor impacts ",checks," checks, ",problems," failures")
	quit(1 if problems else 0)
