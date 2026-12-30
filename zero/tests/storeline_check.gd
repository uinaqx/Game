## godot --headless --path game --script ../tests/storeline_check.gd
## Follow the markings without a waypoint overlay. Also exercise the service
## aisle, then fight the same route with and without a previous alarm.
extends SceneTree

const Sim=preload("res://combat/infiltration.gd")
const Supply=preload("res://combat/sim_plan.gd")
const Pilot=preload("pilot.gd")
const Map=preload("res://world/layout.gd")
const Store=preload("res://world/storeline.gd")
const Kit=preload("res://world/fabric.gd")
const Fixtures=preload("res://world/fixtures.gd")

var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<=16:printerr("FAIL f07 ",label)

func fresh(level:int)->Sim:
	var s:=Sim.new()
	s.setup(7,level,{},Map.map(7),753)
	return s

func survey()->void:
	var s:=fresh(1)
	var l:=s.layout
	var upper:=Map.map(1)
	check(l.spawn==upper.spawn,"same approach")
	for i in 4:check(l.blocks[i]==upper.blocks[i],"recognition prop %d"%i)
	check(l.blocks[4]!=upper.blocks[4] and l.bounds.position.y<upper.bounds.position.y-15.,"new survey after the elbow")
	check(s.space.clear(Vector3(4.846,.0,-4.904)),"kneeling clearance")
	for eye in [Vector3(2.195,2.12,.92),Vector3(3.7,1.65,-2.15),Vector3(3.8,1.81,-1.93)]:
		check(s.space.cast(eye,Vector3(5.31,1.443,-5.208)).zone=="miss","camera sees scrape")
	check(s.space.clear(Vector3(.0,.0,5.59)),"space behind arrival")
	check(s.space.clear(s.exit_point()),"exit landing")
	var ports:=Supply.entrances(l)
	check(ports.size()==4,"four shutters")
	for i in ports.size():
		var start:=ports[i]
		var landing:=start+Supply.inward(i)*2.5
		check(s.space.clear(start) and s.space.can_run(start,landing),"shutter %d"%i)
	for z in [-10.,-23.]:
		var seam:=s.space.cast(Vector3(.0,1.43,z),Vector3(.0,1.43,z-6.))
		check(seam.material=="cold","crossfire blocked at %.2f"%z)
	var rack_count:=0
	var belt_count:=0
	for b in l.blocks:
		var rect:Rect2=b.rect
		var c:=rect.get_center()
		if b.type=="shelf":
			rack_count+=1
			for side in [-1.,1.]:
				var x:float=c.x+2.63*side
				var a:=Vector3(x,.0,rect.end.y+.74)
				var end:=Vector3(x,.0,rect.position.y-.74)
				check(s.space.clear(a) and s.space.clear(end) and s.space.can_run(a,end),"both aisles passable "+str(c))
			check(not s.space.can_shoot(Vector3(c.x-1.5,.0,c.y),Vector3(c.x+1.5,.0,c.y)),"no shots through rack")
		if b.type=="belt":
			belt_count+=1
			var front:=Vector3(c.x,.0,rect.end.y+.64)
			var back:=Vector3(c.x,.0,rect.position.y-.64)
			check(s.space.clear(front) and s.space.clear(back) and s.space.crouchable(front),"usable transfer cover")
			for y in [.84,1.41]:
				var hit:=s.space.cast(front+Vector3.UP*y,back+Vector3.UP*y)
				check(hit.material==("belt" if y<1. else "air"),"low cover height")
	check(rack_count==3 and belt_count==3,"all splits and transfer points")
	var last:Vector3=l.spawn
	for next:Vector3 in Store.TRACK:
		if next.z>=l.spawn.z:continue
		check(s.space.clear(next) and s.space.can_run(last,next),"floor arrow leads to free space "+str(next))
		last=next
	check(s.space.can_run(last,l.exit),"final arrow reaches console")

func geometry()->void:
	var l:=Map.map(7)
	var k:=Kit.new()
	k.configure(7,1)
	Fixtures.new().build(k,l)
	Store.new().build(k,l)
	check(k.frame.is_equal_approx(Transform3D.IDENTITY) and k.layer==k.structure,"restore kit state")
	check(k.components.size()==4 and not k.lamps.is_empty(),"batched geometry and practical lights")
	# The camera retracts against the padded solids in Stage. A hanging
	# load or an unregistered wall trim below its cap would cross the lens.
	var padded:Array[AABB]=[]
	for b in l.blocks:
		var r:Rect2=b.rect
		padded.append(AABB(Vector3(r.position.x,.0,r.position.y),Vector3(r.size.x,b.h,r.size.y)).grow(.19))
	var lens:=AABB(Vector3(l.bounds.position.x-.30,.046,l.bounds.position.y-.71),
		Vector3(l.bounds.size.x+.60,l.cam_y+.12,l.bounds.size.y+.71-.22+.12))
	var total:=0
	for sheet:Kit.Sheet in k.components:
		var count:=sheet.points.size()
		check(count>0 and sheet.normals.size()==count and sheet.colors.size()==count and sheet.uv.size()==count,"complete vertex streams")
		check(sheet.idx.size()%3==0,"whole triangles")
		var valid:=true
		var unregistered:=Vector3.ZERO
		for i in count:
			var pt:=sheet.points[i]
			if not pt.is_finite() or not sheet.normals[i].is_normalized():
				valid=false
				break
			if not lens.has_point(pt):continue
			var covered:=false
			for solid in padded:
				if solid.has_point(pt):
					covered=true
					break
			if not covered:unregistered=pt
		check(unregistered==Vector3.ZERO,"detail enters free camera volume "+str(unregistered))
		for vertex in sheet.idx:
			if vertex<0 or vertex>=count:
				valid=false
				break
		check(valid,"finite vertices and triangle indices")
		total+=sheet.idx.size()
	check(total<150000*3 and total-k.fine.idx.size()<85000*3,"site triangle budget")
	print("f07 triangles ",total/3," low ",(total-k.fine.idx.size())/3)

func walk(level:int,service:bool)->void:
	var s:=fresh(level)
	var route:Array[Vector3]=[]
	for pos:Vector3 in Store.TRACK:
		if pos.z>=s.player.pos.z:continue
		if service and is_equal_approx(pos.z,-34.39):
			route.append_array([Vector3(-8.62,.0,-25.56),Vector3(-8.62,.0,-34.65)])
		route.append(pos)
	route.append(s.exit_point())
	if service:
		check(route.size()>Store.TRACK.size(),"second route actually enters the service aisle")
	s.low=true
	var i:=0
	for tick in 35*30:
		if s.at_exit():
			s.use()
			break
		if s.alert or i>=route.size():break
		var delta:Vector3=route[i]-s.player.pos
		if delta.length()<.18:
			i+=1
			continue
		s.tick(1./30.,Vector2(delta.x,delta.z).normalized(),Vector3.INF,{})
	var label:="walk level %d service=%s @%.2fs"%[level,service,s.elapsed]
	check(s.won and s.escaped and not s.breached and s.alarms==0,label+" guard="+str(s.seen_by))
	check(s.kills==0 and s.stats.shot==0 and s.elapsed>=20. and s.elapsed<=35.,label+" pace")
	print("f07 ",label," alarms ",s.alarms)

func fight(level:int,inherited:bool)->void:
	var s:=fresh(level)
	if inherited:s.mobilize()
	var pilot:=Pilot.new()
	var furthest:float=s.player.pos.z
	for tick in 75*30:
		if s.won or s.lost:break
		pilot.step(s,1./30.)
		furthest=minf(furthest,s.player.pos.z)
	var label:="fight level %d inherited=%s @%.2fs"%[level,inherited,s.elapsed]
	check(s.breached and s.inherited==inherited and not s.escaped and s.alarms==1,label+" alarm persists")
	check(s.won and s.kills==s.total and s.total==10,label+" defeat garrison")
	check(furthest< -20.8,label+" combat continues beyond first bend")
	print("f07 ",label," guards ",s.kills,"/",s.total)

func _initialize()->void:
	survey()
	geometry()
	for level in 3:
		for alternate in [false,true]:
			walk(level,alternate)
			fight(level,alternate)
	print("Storeline ",checks," checks, ",failures," failures")
	quit(int(failures>0))
