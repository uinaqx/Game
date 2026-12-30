## godot --headless --path game --script ../tests/range_arms.gd
## Exercise real input edges, the muzzle ray, and the normal 60 Hz spring.
extends SceneTree
const Training=preload("res://combat/range_sim.gd")
const Faces=preload("res://combat/range_targets.gd")
const Survey=preload("res://combat/range_plan.gd")
const Builder=preload("res://combat/range_build.gd")
const Kit=preload("res://world/fabric.gd")
const EYE:=Vector3(.54,1.68,5.95)
const LOADS:={"pistol":9,"rifle":20,"sniper":5,"shotgun":6,"smg":32,"lmg":60}
var checked:=0
var failed:=0

func check(ok:bool,reason:String)->void:
	checked+=1
	if not ok:
		failed+=1
		printerr("FAIL ",reason)

func start()->Training:
	var s:=Training.new()
	s.setup(12,1,{},s.map())
	return s

func advance(s:Training,n:int)->void:
	for i in n:s.tick(s.DT,Vector2.ZERO,Vector3.INF,{"aim":true})

func fire(s:Training,point:Vector3)->Dictionary:
	var number:int=s.stats.shot
	s.set_aim_ray(EYE,EYE.direction_to(point))
	s.press("attack")
	advance(s,1)
	check(s.stats.shot==number+1,"single trigger "+s.player.hand)
	return s.last_shot

func weapons()->void:
	var s:=start()
	for gun in ["sniper","shotgun","smg","lmg","pistol","rifle"]:
		s.press("switch")
		advance(s,21)
		check(s.player.hand==gun and s.player.ammo==LOADS[gun],"cycle "+gun)
		var hit:=fire(s,s.foes[0].panel*Faces.BODY_CENTER)
		check(hit.weapon==gun and hit.target==0 and hit.damage>0.,"practice contact "+gun)
		check(s.player.ammo==LOADS[gun]-1,"single round "+gun)
		if gun=="shotgun":
			var marks:=0
			var damage:=0.
			for pellet in hit.pellets:
				if pellet.target==0:marks+=1
				damage+=pellet.damage
			check(hit.pellets.size()==9 and marks>=2 and is_equal_approx(hit.damage,damage),"independent pellet contacts")
			check(s.foes[0].chips.size()==marks,"plate holds pellet pattern")
		advance(s,105)
	check(s.practice.shots==6 and s.practice.hits==6 and s.practice.points==0,"one accuracy sample per discharge")
	s.press("knife")
	advance(s,24)
	check(s.player.hand=="rifle","training excludes melee")
	s.press("reverse")
	advance(s,24)
	check(s.player.hand=="pistol" and s.player.ammo==8,"reverse and retained rounds")
	s.press("lmg")
	advance(s,24)
	check(s.player.hand=="lmg" and s.player.ammo==59,"direct selection")
	s.press("reload")
	advance(s,73)
	s.press("smg")
	advance(s,24)
	check(s.player.hand=="smg" and s.player.ammo==31,"stowed magazine")
	s.press("lmg")
	advance(s,2)
	check(s.player.reload_saved>.3 and s.player.reload>0.,"resume heavy reload")
	s.press("special")
	check(s.foes.size()==8 and s.player.hand=="lmg" and s.player.ammo==60 and s.player.reload==0.,"timed reset")
	for gun in LOADS:
		check(s.magazines[gun]==[LOADS[gun],0.],"all magazines loaded "+gun)
		s.press(gun)
		advance(s,28)
		var hit:=fire(s,s.foes[0].panel*Faces.HEAD_CENTER)
		check(hit.weapon==gun and hit.killed and hit.get("points",0)==10,"timed head "+gun)
		advance(s,105)
	check(s.lap.shots==6 and s.lap.hits==6 and s.lap.heads==6 and s.lap.points==60,"timed per-plate totals")
	advance(s,s.remaining)
	check(s.record==60 and s.foes.size()==10 and s.practice.shots==6,"practice and timed records independent")

func long_lane()->void:
	var s:=start()
	s.press("sniper")
	advance(s,24)
	check(s.foes.size()==10 and s.foes[9].moving and not s.foes[8].moving,"two distant stations")
	var near:Vector3=s.foes[8].panel*Faces.BODY_CENTER
	var first:=fire(s,near)
	check(first.target==8 and first.killed and first.origin.distance_to(first.point)>35.,"fixed plate through the open bay")
	advance(s,71)
	var far:Vector3=s.foes[9].panel*Faces.HEAD_CENTER
	var last:=fire(s,far)
	check(last.target==9 and last.killed and last.origin.distance_to(last.point)>55. and last.zone=="head","moving long shot")
	check(s.practice.shots==2 and s.practice.hits==2 and s.practice.heads==1,"long lane counted in free practice")
	s.press("special")
	var stopped:=fire(s,near)
	check(stopped.target==-1 and stopped.zone=="cover" and not stopped.exact and is_equal_approx(stopped.point.z,Survey.DOCK),"challenge closes gallery")
	check(s.lap.points==0 and s.lap.hits==0 and s.lap.shots==1,"closed bay never scores")
	s.press("special")
	advance(s,72)
	var again:=fire(s,near)
	check(again.target==8 and s.foes.size()==10 and s.record==0,"cancel restores practice gallery")
	s.press("rifle")
	advance(s,23)
	var short_shot:=fire(s,s.foes[9].panel*Faces.BODY_CENTER)
	check(short_shot.target!=9,"ordinary round cannot reach 55 metres")

func sightlines()->void:
	# The original ladder and wall stood directly across the new lane.
	# Sweep both camera shoulders against actual drawn triangles, including
	# the optional trim, at both ends of the long trolley's travel.
	var k:=Kit.new()
	k.configure(1,1)
	var builder:=Builder.new()
	builder.build(k)
	var walls:=TriangleMesh.new()
	var faces:=k.structure.mesh().get_faces()
	faces.append_array(k.fine.mesh().get_faces())
	faces.append_array(k.background.mesh().get_faces())
	check(walls.create_from_faces(faces),"assembled checkpoint triangles")
	var gate:=TriangleMesh.new()
	check(gate.create_from_faces(builder.shutter().get_faces()),"assembled gate triangles")
	for i in [8,9]:
		var row:Array=Survey.STATIONS[i]
		for offset in [-1.,0.,1.] if row[3]>0. else [0.]:
			var base:=Vector3(row[0]+offset*row[3],row[1],row[2])
			for from in [EYE,Vector3(-EYE.x,EYE.y,EYE.z)]:
				for zone in [Faces.BODY_CENTER,Faces.HEAD_CENTER]:
					var point:Vector3=base+zone
					check(walls.intersect_segment(from,point).is_empty(),"visible plate "+str(point))
					check(not gate.intersect_segment(from,point).is_empty(),"covered by timed gate "+str(point))

func _initialize()->void:
	sightlines()
	long_lane()
	weapons()
	print("Range arms ",checked," checks, ",failed," issues")
	quit(int(failed>0))
