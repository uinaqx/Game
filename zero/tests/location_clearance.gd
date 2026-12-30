## Survey all twelve actual locations. Check paths, doors, exterior walls,
## the actor volume, the precomputed graph and visible collision surfaces.
extends SceneTree
const Layout=preload("res://world/layout.gd")
const Site=preload("res://world/location.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Space=preload("res://combat/sim_space.gd")
var passed:=0
var failed:=0
var faces:=0
var index:int
var sample:Dictionary={}
func _initialize()->void:
	for i in 12:
		index=i
		var plan:=Layout.map(i)
		var paired:=Layout.map((i+6)%12)
		_check(plan.blocks!=paired.blocks and plan.bounds!=paired.bounds,"repeated footprint")
		_check(plan.spots.size()>=10,"spawn marks")
		var s:=Space.new(plan)
		var full:=Space.new(plan,false)
		_check(s.used_bake and not full.used_bake,"native precomputation")
		_check(s.costs==full.costs and s.corners==full.corners,"stored vs live paths")
		_check(s.clear(plan.spawn) and s.clear(plan.exit),"safe endpoints")
		var changed:=plan.duplicate(true)
		changed.blocks[0].rect.position.x+=.08
		_check(not Space.new(changed).used_bake,"layout change must invalidate graph")
		var depth:=4.
		var seen:Array[Vector3]=[]
		for p in plan.spots:
			_check(p.z<=(plan.spawn.z-6.) and p.z<=depth,"unordered start")
			depth=p.z
			_check(plan.bounds.grow(-1.).has_point(Vector2(p.x,p.z)),"spot clearance")
			for q in seen:_check(q.distance_to(p)>2.26,"spot overlap")
			seen.append(p)
			for b in plan.blocks:
				_check(not b.rect.grow(1.).has_point(Vector2(p.x,p.z)),"spawn inside object")
		var ports:=Plan.entrances(plan)
		for j in ports.size():
			var p:=ports[j]
			_check(s.clear(p) and s.can_run(p,p+Plan.inward(j)*2.1),"gate exit "+str(j))
		for j in plan.blocks.size():
			var b:Dictionary=plan.blocks[j]
			for k in j:
				var other:Dictionary=plan.blocks[k]
				_check(b.rect.intersection(other.rect).get_area()<.0001,"overlap %s / %s"%[b.type,other.type])
		var result:=Site.survey(i)
		var world=result.kit
		_check(world.frame.is_equal_approx(Transform3D.IDENTITY),"frame restored")
		_check(world.layer==world.structure,"current draw layer")
		_check(result.indices>0 and result.indices<=3*12288 and result.indices<=world.structure.idx.size(),"bullet surface budget")
		# An open floor can have grates and signs. At torso level every solid
		# triangle must live behind the boundary or a known blocking fixture.
		var inside:Rect2=plan.bounds.grow(-.33)
		var bad:=0
		var floor_count:=0
		var example:={}
		for bin in world.components:
			_check(bin.points.size()==bin.uv.size() and bin.normals.size()==bin.points.size() and bin.colors.size()==bin.points.size(),"vertex arrays")
			_check(bin.idx.size()%3==0,"triangles")
			for j in range(0,bin.idx.size(),3):
				faces+=1
				floor_count+=1
				var a:Vector3=bin.points[bin.idx[j]]
				var b:Vector3=bin.points[bin.idx[j+1]]
				var c:Vector3=bin.points[bin.idx[j+2]]
				var center:=(a+b+c)/3.
				if not center.is_finite():bad+=1;continue
				if center.y<.135 or center.y>1.85:continue
				var flat:=Vector2(center.x,center.z)
				if not inside.has_point(flat):continue
				if not plan.blocks.any(func(v):return v.rect.grow(.33).has_point(flat)):
					bad+=1
					example[Vector3i(center)]=true
		_check(bad==0,"obstruction "+str(example.keys().slice(0,4)))
		print("Location ",index," triangles ",floor_count," bullet surfaces ",result.indices/3," intrusions ",bad)
	print("Survey ",passed+failed," checks. Verified ",faces," architectural triangles, ",failed," issues.")
	quit(int(failed>0))

func _check(test:bool,why:String)->void:
	if test:passed+=1;return
	failed+=1
	if failed<27:printerr("FAIL ",index," ",why)
