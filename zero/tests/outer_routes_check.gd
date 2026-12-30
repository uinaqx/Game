## Check every real reinforcement gate, player turn, fixture, lens and route.
## -- full exercises three fighting styles at all three difficulty settings.
extends SceneTree
const Layout=preload("res://world/layout.gd")
const Site=preload("res://world/location.gd")
const Sim=preload("res://combat/engagement.gd")
const Pilot=preload("pilot.gd")
const Surface=preload("res://combat/impact_surface.gd")
const Access=preload("res://world/access.gd")
const Outer=preload("res://world/outer_routes.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Kit=preload("res://world/fabric.gd")
const Space=preload("res://combat/sim_space.gd")
var errors:=0
var checks:=0
var fights:=0
var index:=0
func check(ok:bool,where:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=18:printerr("FAIL f%02d  "%index,where)

func route(space:Space,a:Vector3,b:Vector3)->float:
	var p:=a
	var distance:=.0
	for j in 16:
		var q:=space.corner(p,b)
		if not space.can_run(p,q):break
		distance+=q.distance_to(p)
		p=q
		if p.is_equal_approx(b):return distance
	check(false,"no route from %s to %s"%[a,b])
	return INF

# Compare actual, solid walkable edges with the routing graph. A new wing
# must never cut off a small pocket of traversable floor behind a fixture.
func reachability(space:Space,goal:Vector3)->void:
	var points:=space.corners.duplicate()
	var r:=space.floor_area
	for x in range(ceili(r.position.x),floori(r.end.x)+1):
		for z in range(ceili(r.position.y),floori(r.end.y)+1):
			var p:=Vector3(x,.0,z)
			if space.clear(p):points.append(p)
	for p:Vector3 in points:
		check(space.can_run(p,space.corner(p,goal)),"isolated floor behind fixture %s"%p)

func shape(full:bool)->void:
	var plan:=Layout.map(index)
	var space:=Space.new(plan)
	var turns:=Outer.rows(index)
	check(plan.blocks.size()==Layout.SURVEY[index].size()+turns.size(),"all props registered")
	check(plan.spots.size()>=10,"spawn count %d"%plan.spots.size())
	check(not space.can_run(plan.spawn,plan.exit),"uninterrupted central lane")
	var stops:Array[Vector3]=[plan.spawn,plan.exit]
	stops.append_array(plan.spots)
	var ports:=Plan.entrances(plan)
	stops.append_array(ports)
	for i in ports.size():
		var point:=ports[i]
		check(space.clear(point) and space.can_run(point,point+Plan.inward(i)*2.27),"closed port %d"%i)
	var exclusion:Array[AABB]=[]
	for i in plan.blocks.size():
		var b:Dictionary=plan.blocks[i]
		for j in i:check(not b.rect.intersects(plan.blocks[j].rect),"overlap %d and %d"%[i,j])
		if b.type!="outer":continue
		# The lens sweep in stage.gd pads physical boxes by .19 m.
		var r:Rect2=b.rect
		var obstacle:=AABB(Vector3(r.position.x,.0,r.position.y),Vector3(r.size.x,b.h,r.size.y))
		exclusion.append(obstacle.grow(.17))
		var pt:Vector2=b.rect.get_center()
		check(not space.clear(Vector3(pt.x,.0,pt.y)),"missing collider")
		var elevated:=Vector3(pt.x,b.h+.66,pt.y)
		var ray:=space.cast(elevated,elevated-Vector3.UP*1.53)
		check(ray.zone=="cover" and absf(ray.point.y-b.h)<.008,"collision height")
		if index in [0,5]:
			var mark:=Vector2(.0,-10.)
			check(mark.distance_to(mark.clamp(b.rect.position,b.rect.end))>=4.,"cinema clearance")
	for p in stops:
		check(space.clear(p),"blocked start %s"%p)
		for q in stops:
			if q!=p:route(space,p,q)
	if index==0:
		var object:=Access.new()
		check(space.clear(object.crate),"weapon pickup")
		route(space,plan.spawn,object.crate)
		route(space,object.crate,plan.exit)
		object.free()
	if full:reachability(space,plan.exit)
	var path:=route(space,plan.spawn,plan.exit)
	var kit:=Kit.new()
	kit.configure(index,1)
	Outer.new().build(kit,plan)
	check(kit.frame.is_equal_approx(Transform3D.IDENTITY) and kit.layer==kit.structure,"mesh stack")
	var triangles:=0
	for sheet in kit.components:
		triangles+=sheet.idx.size()/3
		var vertices:PackedVector3Array=sheet.points
		var indices:PackedInt32Array=sheet.idx
		for point in vertices:
			var safe:bool=point.y>plan.cam_y+.07
			if not safe:
				for volume in exclusion:
					if volume.has_point(point):
						safe=true
						break
			check(point.is_finite() and safe,"lens overhang %s"%point)
		for j in range(0,indices.size(),3):
			var a:=vertices[indices[j]]
			var b:=vertices[indices[j+1]]
			var c:=vertices[indices[j+2]]
			check((b-a).cross(c-a).length_squared()>1.e-15,"degenerate face at %s"%a)
	var site:=Site.new()
	root.add_child(site)
	site.setup(index,0)
	var surface:=Surface.new()
	surface.load_map(plan,site,1)
	check(surface._faces!=null and site.fixture_indices<=Surface.MAX_FACES*3,"impact projection prefix")
	if index==4:
		var eye:=Vector3(7.021,1.893,-2.87)
		var hit:=space.cast(eye,eye-Vector3.BACK*4.2)
		var strike:=surface.contact(hit.point,eye,hit)
		check(strike.get("key","")=="glass","glazed baffle hit projection")
	var census:=[]
	for tier in [0,1,2]:
		site.set_quality(tier)
		var base:=0
		var caster:=0
		var calls:=0
		for child in site.get_children():
			if not child is MeshInstance3D or not child.visible:continue
			var faces:int=child.mesh.surface_get_array_index_len(0)/3 if child.mesh is ArrayMesh else 2
			if child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				if tier>0:caster+=faces
				continue
			calls+=1
			base+=faces
			if tier>0 and child.cast_shadow:caster+=faces
		census.append([base,caster])
		check(base<=(30000 if tier==0 else 55500),"triangle budget %d on %d"%[base,tier])
		check(caster<=[0,1000,27000][tier] and calls<=9,"shadow or draw count")
	site.free()
	print("f%02d  %.2fm "%[index,path],turns.size()," new blockers, ",triangles," triangles, totals ",census)

func play(level:int,style:int,hz:int,number:int)->void:
	var sim:=Sim.new()
	var pilot:=Pilot.new()
	pilot.style=style
	sim.setup(index,level,{},Layout.map(index),number)
	for k in hz*70:
		pilot.step(sim,1./hz)
		if k%12==0:
			check(sim.space.clear(sim.player.pos),"hero left floor")
			for f in sim.foes:check(sim.space.clear(f.pos),"foe left floor")
		if sim.won or sim.lost:break
	fights+=1
	check(sim.won and sim.kills==sim.total,"pilot %d style %d Hz %d seed %d stopped %s time %.2f hp %.2f"%[level,style,hz,number,sim.player.pos,sim.elapsed,sim.player.hp])
	if sim.won:route(sim.space,sim.player.pos,sim.layout.exit)

func _initialize()->void:run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	for i in 6:
		index=i
		shape("full" in args)
		if "shapes" in args:continue
		play(1,0,30,23)
		if "full" in args:
			for d in 3:
				for s in 3:
					play(d,s,[24,30,60][(s+d)%3],337+d*79+s)
			if index==2:play(2,2,24,5503)
	print("Outer route checks ",checks," fights ",fights," failures ",errors)
	quit(int(errors>0))
