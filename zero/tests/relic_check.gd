## Physical/deterministic tests, or real 3D insert frame extraction.
## godot --headless --path game --script ../tests/relic_check.gd
## godot --path game --resolution 1280x720 --script ../tests/relic_check.gd -- <folder> [keys] [quality]
extends SceneTree
const Film=preload("res://shots/insert.gd")
const Relic=preload("res://shots/relic.gd")
const PICKS:={
	"habit":[.11,.48,.72,.97,1.67,2.05,2.46,2.89],
	"slash":[.16,.41,.555,.81,1.43],
	"reload":[.14,.28,.74,1.27,2.08,3.45],
	"lighter":[.24,.49,.62,.93,1.24,1.7,2.09,2.79,3.55,4.21],
	"take":[.072,.41,.81,1.17,1.44,1.72],
	"scar":[.088,.785,1.35,2.16],
	"pocket":[.28,1.17,2.03,2.44,2.61,3.28,3.87]
}
var cam:Camera3D
var film
var checks:=0
var failures:=0
var frame_count:=0
var worst_motion:=0.
var worst_grip:=0.
var lowest_finger:=1.
var _last:={}
var _failure_log:={}
var target:=""
var selected:=PackedStringArray()
var ticks:=0

func _initialize()->void:_start.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if not _failure_log.has(what):
			push_error("Relic "+what)
			_failure_log[what]=true

func sample(key:String,t:float)->void:
	film.frame(key,t,t/float(Film.DURATIONS[key]),"",0.)
	ticks+=1

func project(p:Vector3)->Vector2:
	var f:=cam.to_local(p)
	var k:=2.*(-f.z)*tan(deg_to_rad(cam.fov)*.5)
	var aspect:=root.get_visible_rect().size.aspect()
	return Vector2(.5+f.x/(aspect*k),.5-f.y/k)

func in_frame(p:Vector3,what:String)->void:
	var pos:=project(p)
	check(pos.is_finite() and pos.x>.018 and pos.x<.982 and pos.y>.032 and pos.y<.788,what+" framing")

func controls()->void:
	for kind in ["helmet","knife","glass","goggles","detonator","jammer","palm_l","palm_r","bare_r","lighter"]:
		var prop=Relic.new()
		root.add_child(prop)
		prop.setup(kind,1)
		prop.state(.4,.7,.0,.4)
		check(prop.get_child_count()>0,kind+" mesh")
		if kind=="jammer":
			check(prop.blink.visible,"jammer on")
			prop.state(0.)
			check(not prop.blink.visible,"jammer off")
		if kind=="lighter":
			var pivot:Vector3=prop.cap.position
			prop.state(1.)
			check(prop.cap.position.is_equal_approx(pivot),"pinned hinge")
			check(prop.cap.to_global(Vector3(.02,.01,0)).x<-.022,"open to left")
		prop.free()

func validate(key:String,t:float)->void:
	check(cam.transform.is_finite() and absf(cam.basis.determinant()-1.)<.0001,key+" orthogonal camera")
	check(cam.fov>8. and cam.fov<115.,key+" fov")
	if is_instance_valid(film._hand):
		var h=film._hand.hand
		check(h._fingers.size()==4 and h._thumb.size()==3,key+" finger count")
		for i in 5:
			var pt:Vector3=h.endpoint(i)
			check(pt.is_finite(),key+" finite fingertip")
			if _last.has(i):worst_motion=maxf(worst_motion,pt.distance_to(_last[i]))
			_last[i]=pt
			if key=="take":
				lowest_finger=minf(lowest_finger,pt.y)
				# Once the lighter leaves the tile, it stays between the
				# right thumb and the fingertips. It never teleports.
				if t>1.155 and i<2:
					var rel:Vector3=film._object.to_local(pt)
					check(rel.x<-.018 and rel.x>-.031 and rel.z<.012,key+" fingertip grip")
		if key in ["slash","reload","scar"]:
			check(h._side>0 and not h._skin,key+" anatomical left glove")
			check(h._segments.size()==14,key+" stitched seam")
			if key!="slash" or t>.65:
				check(h._last_wound==14,key+" continuous split")
				in_frame(film._hand.to_global(Film.CUT_A),key+" outside")
				in_frame(film._hand.to_global(Film.CUT_B),key+" inside")
			elif t<.26:check(h._last_wound==0,"uncut opening")
		else:
			check(h._side<0,key+" anatomical right")
		if key=="reload" and t<.7:
			var magazine:Transform3D=film._assault.global_transform*Transform3D(Basis(Vector3.RIGHT,.123)*Basis(Vector3.UP,-PI*.5),Vector3(0,-.065+film._rig[73].w,-.111))
			for i in 5:
				var tip:Vector3=magazine.affine_inverse()*h.endpoint(i)
				var distance:=tip.abs()-Vector3(.034,.075,.017)
				check(distance[distance.max_axis_index()]>=0.,"fingers clear magazine")
			var angle:float=h.global_basis.y.angle_to(h._sleeve.global_basis.y)
			check(angle<deg_to_rad(61.),"reload wrist")
		if key=="pocket" and t>1.63 and t<2.38:
			var gap:float=film._object.to_local(h.endpoint(4)).distance_to(Vector3(.019,.04,.007))
			worst_grip=maxf(worst_grip,gap)
			check(gap<.0145,"press reaches cap")
	if key in ["habit","lighter","pocket"] or (key=="take" and t<1.3):
		in_frame(film._object.to_global(Vector3(0,.02,.007)),key+" emblem")
	if key=="habit":
		check(film._object.stain.visible==false,"clean before incident")
		check(film._hand.hand._skin,"bare fingers")
	if key in ["pocket","take"]:check(film._object.stain.visible,"stain after incident")
	if key=="lighter":
		check(bool(film._object.flame.visible)==(t>1.32 and t<3.71) or (t>=1.29 and t<=1.36) or (t>=3.7 and t<=3.78),"wick interval")
		if t>1.304 and t<3.69:
			var axis:Vector3=film._object._fire_anchor.global_basis.y
			check(axis.dot(Vector3.UP)>.955,"upward flame")
		if t>=1.31:
			check(film._object.stain.visible,"stain in lab")
			check(film._object.cap.rotation.z>2.15,"cap stays open")

func check_timing()->void:
	sample("habit",.12)
	var hand=film._hand.hand
	var chains:Array=hand._fingers.duplicate()
	chains.append(hand._thumb)
	var palm:=hand.get_node("Metacarpus") as MeshInstance3D
	var contact:=palm.material_override as ShaderMaterial
	check(contact!=null and contact.get_shader_parameter("contact"),"lighter contact shading")
	var pieces:Array[MeshInstance3D]=[]
	var poses:Array[Transform3D]=[]
	for chain in chains:
		for bone in chain:
			var piece:=bone.get_node("Phalanx") as MeshInstance3D
			var mesh:Mesh=piece.mesh
			pieces.append(piece)
			poses.append(piece.global_transform)
			var bounds:=mesh.get_aabb()
			check(bounds.size.x>.012 and bounds.size.z>.012,"thick finger block")
			check(piece.material_override==contact,"contact across articulated pieces")
	check(pieces.size()==15,"fifteen rigid phalanges")
	sample("habit",.48)
	var moved:=0
	for i in pieces.size():
		if not poses[i].is_equal_approx(pieces[i].global_transform):moved+=1
	check(moved==15,"articulated flip")
	sample("habit",.12)
	for i in pieces.size():
		check(poses[i].is_equal_approx(pieces[i].global_transform),"rigid finger pose after seek")
	for i in range(2):
		var rel:Vector3=film._object.to_local(hand.endpoint(i))
		check(rel.y>.0 and rel.y<.039 and rel.z>.006 and rel.z<.022,"habit fingers straddle the emblem")
	for t in [.48,.97,1.83,2.46]:
		sample("habit",t)
		var angle:float=film._object.cap.rotation.z
		check(absf(angle-(2.3387 if t==.48 or t==1.83 else .0))<.001,"habit sync")
	sample("reload",.28)
	check(is_zero_approx(film._rig[73].w) and film._grip.visible,"magazine seated")
	sample("lighter",0.)
	var origin:Vector3=film._object.to_global(Film.BASE)
	check(absf(origin.y-.080)<.0002,"vault handoff height")
	check(film._object.global_basis.y.x<-.89,"vault handoff orientation")
	for t in [.24,.62,.98,1.24]:
		sample("lighter",t)
		var center:Vector3=film._object.to_global(Film.BASE)
		var support:float=film._base_lift(film._object.basis)
		check(absf(center.y-support)<.0001,"floor touch")
	sample("lighter",1.24)
	check(film._object.cap.rotation.z>2.33,"ground click")
	sample("lighter",4.18)
	check(not film._object.flame.visible and not film._object.glow.visible,"wick out")
	sample("pocket",.0)
	check(film._object.to_global(Vector3(0,.02,.007)).y<.01,"pocket hides engraving")
	sample("pocket",1.93)
	check(film._object.to_global(Vector3(0,.02,.007)).y>.018,"etched emblem exposed")
	sample("pocket",2.44)
	check(film._object.cap.rotation.z>.71,"last click")
	sample("pocket",3.74)
	check(film._object.cap.rotation.z<.02 and not film._object.glow,"last cap closed")
	var a:=Vector2.ZERO
	for key in ["slash","reload","scar"]:
		sample(key,Film.DURATIONS[key])
		var p:=project(film._hand.to_global(Film.CUT_A))
		var q:=project(film._hand.to_global(Film.CUT_B))
		check(p.x<q.x and p.y<q.y,key+" slash direction")
		if a==Vector2.ZERO:a=(q-p).normalized()
		else:check((q-p).normalized().dot(a)>.999,key+" slash axis")

func seek(key:String)->void:
	var span:float=Film.DURATIONS[key]
	sample(key,span*.565)
	var camera_transform:=cam.global_transform
	var anchor:Vector3=film._object.global_position if is_instance_valid(film._object) else film._hand.global_position
	var point:Vector3=film._hand.hand.endpoint(4) if is_instance_valid(film._hand) else film._object.cap.global_position
	sample(key,span*.984)
	sample(key,span*.056)
	sample(key,span*.565)
	var actual:Vector3=film._object.global_position if is_instance_valid(film._object) else film._hand.global_position
	var new_pt:Vector3=film._hand.hand.endpoint(4) if is_instance_valid(film._hand) else film._object.cap.global_position
	check(camera_transform.is_equal_approx(cam.global_transform),key+" seek camera")
	check(anchor.is_equal_approx(actual) and point.is_equal_approx(new_pt),key+" seek grip")

func _start()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		target=args[0].trim_suffix("/")
		DirAccess.make_dir_recursive_absolute(target)
	if args.size()>1:selected=args[1].split(",")
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	if target=="":controls()
	var quality:int=clampi(int(args[2]),0,2) if args.size()>2 else 2
	for q in ([quality] if target!="" else [0,1,2]):
		film=Film.new()
		root.add_child(film)
		film.setup(cam,q,q==0,"inserts")
		for key in Film.DURATIONS:
			if not selected.is_empty() and key not in selected:continue
			_last.clear()
			var span:float=Film.DURATIONS[key]
			if target!="":
				for t in PICKS[key]:
					sample(key,t)
					await RenderingServer.frame_post_draw
					var name:=target+"/%s-%04d.jpg"%[key,roundi(t*1000.)]
					check(root.get_texture().get_image().save_jpg(name,.954)==OK,"save "+name)
					frame_count+=1
					validate(key,t)
			else:
				var n:=roundi(span*60.)
				for j in range(n+1):
					var t:=j*span/float(n)
					sample(key,t)
					validate(key,t)
				seek(key)
		if target=="":check_timing()
		film.free()
	if target=="":
		check(worst_motion<.011,"finger velocity discontinuity")
		check(lowest_finger>=0.,"finger below floor")
	cam.free()
	print("Relic inserts ",ticks," ticks, ",checks," checks, ",frame_count," renders, thumb centre offset ",snappedf(worst_grip*1000.,.01),"mm, failures ",failures)
	quit(0 if failures==0 else 1)
