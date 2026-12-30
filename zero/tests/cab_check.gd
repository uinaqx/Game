## Run headless from the project directory to validate both matched wakings,
## actor contact, camera clearance and the phone-specific shot coverage.
extends SceneTree
const Scene=preload("res://shots/cabin.gd")
const Keys=preload("res://../tests/cab_frames.gd")
var checks:=0
var cuts:=0
var failed:=0
var pairs:=0
var vp:SubViewport
var cam:Camera3D
var scene
var films:={}
var key:=""
var u:=0.
var size:=Vector2.ZERO

func _initialize()->void:main.call_deferred()

func check(condition:bool,label:String)->void:
	checks+=1
	if condition:return
	if failed<30:print("FAIL ",vp.size," ",key," at ",u," ",label)
	failed+=1

func inside(p:Vector3,bounds:=Rect2(.072,.104,.856,.592))->bool:
	return not cam.is_position_behind(p) and bounds.has_point(cam.unproject_position(p)/size)

func _screen(node:String,uv:Vector2)->Vector3:
	# Project the printed text and map pins on the physical screen.
	var panel:MeshInstance3D=scene.get_node(node)
	var xy:Vector2=(uv-Vector2(.5,.5))*panel.mesh.size
	return panel.global_transform*Vector3(xy.x,-xy.y,0.)

func inspect()->void:
	var hero:Vector3=scene.hero.point("eyes")
	var other:Vector3=scene.other.point("eyes") if scene.other else Vector3.ZERO
	var p:Vector2=cam.unproject_position(hero)/size
	var q:Vector2=cam.unproject_position(other)/size
	check(cam.global_transform.is_finite() and cam.fov>12. and cam.fov<75.,"camera")
	check(hero.is_finite() and other.is_finite(),"actors")
	check(cam.global_position.distance_to(hero)>.157,"hero lens clearance")
	if scene.other!=null and scene.other.visible:check(cam.global_position.distance_to(other)>.145,"support lens clearance")
	var focal:bool=inside(hero) or (scene.other and scene.other.visible and inside(other))
	match key:
		"title":
			var x:=lerpf(.727,.501,scene._narrow)
			check(absf(p.x-x)<.014 and p.y<.44,"title area "+str(p))
			if size.aspect()<1.12:check(p.y<.284,"eyes under stacked logo")
			check(inside(scene.hero.point("muzzle"),Rect2(.012,.019,.974,.415)),"muzzle clipped")
		"fidget":
			check(inside(hero,Rect2(.055,.08,.89,.603)) and inside(other,Rect2(.055,.08,.89,.603)),"two figures "+str([p,q]))
		"farewell":
			if u>.938:focal=inside(Vector3(.021,.937,-.302))
			elif u>=.692:focal=inside(scene.other.point("hand_l").lerp(scene.hero.point("hand_r"),.38))
		"awake","awake2":
			if u*3.15<.52:focal=inside(Vector3(.013,2.412,-.308))
			var guide:=[cam.global_transform,cam.fov,scene.hero.bones.eyes,scene.other.bones.hand_l,scene._helmet.transform]
			var i:=roundi(u*10000.)
			if key=="awake":films[i]=guide
			else:
				check(guide==films[i],"match cut")
				pairs+=1
		"helmet","water":
			if u*(5.1 if key=="water" else 3.65)<1.61:
				focal=focal or inside(scene._helmet.global_position)
			elif key=="water":focal=focal or inside(scene._glass.global_position)
		"explain":
			if u>=.6 and u<.755:
				focal=inside(Vector3(-.165,1.264,1.32))
				check(inside(_screen("Recording",Vector2(.83,.435)),Rect2(.03,.07,.94,.691)),"rating cropped")
				check(inside(_screen("Recording",Vector2(.834,.71)),Rect2(.03,.07,.94,.691)),"readout cropped")
		"orders":
			if u>=.197 and u<.556:
				focal=inside(Vector3(1.727,1.497,.475))
				for pin in [Vector2(.14,.738),Vector2(.44,.602),Vector2(.789,.458)]:
					check(inside(_screen("Route",pin),Rect2(.025,.064,.95,.702)),"route marker cropped")
		"kit":
			var sec:=3.1*u
			check(scene._optic.visible!=scene.hero.face.visor.visible,"double visor")
			check(scene._optic.mesh==scene.hero.face.visor.mesh,"visor changed at the cut")
			if sec>=1.758:
				var slide:Transform3D=scene.hero.bones.weapon.affine_inverse()*scene.hero.bones.slide
				if sec<2.387:check(slide.origin.z>.043,"bolt already closed")
				elif sec>2.448:check(absf(slide.origin.z)<.001,"bolt still open")
		"cover":
			# The tilt is meant to leave the face and travel across the collar
			# and shoulder strap before landing on the injured hand.
			for marker in ["neck","shoulder_l","shoulder_r","chest","hand_l"]:
				if inside(scene.hero.point(marker)):focal=true
			if u>=.926:check(inside(scene.hero.point("hand_l"),Rect2(.015,.135,.97,.648)),"left hand lost")
	check(focal,"subject not framed "+str([p,q]))

func _contacts()->void:
	key="helmet"
	for sec in [1.9,2.47,3.04]:
		scene.frame(key,sec,sec/3.65,"",.0)
		check(scene.other.point("hand_l").distance_to(scene.other.point("hand_r"))<.056,"palms not together on clap")
	for sec in [.0,.16,.5,.77,1.11,1.39]:
		scene.frame(key,sec,sec/3.65,"",.0)
		var handle:Vector3=scene._helmet.global_transform*Scene.SHELL_HANDLE
		check((scene._anchor(scene.other,"hand_l")*Scene.RAIL_OFFSET).distance_to(handle)<.001,"helmet released early")

	# Last handheld instant and first worn instant have the same origin
	# in head space. The later cut to the rifle clears the charging handle.
	key="kit"
	for sec in [1.1,1.121,1.123]:
		scene.frame(key,sec,sec/3.1,"",0.)
		var gap:Vector3=scene._optic.global_position-scene.hero.face.visor.global_position
		check(gap.length()<.001,"visor popped at latch")
	scene.frame(key,2.404,2.404/3.1,"",0.)
	var bolt:Transform3D=scene.hero.bones.weapon.affine_inverse()*scene.hero.bones.slide
	check(bolt.origin.z>.001 and bolt.origin.z<.043,"bolt not moving on cue")
	scene.frame("helmet",1.1,1.1/3.65,"",0.)
	check(scene.hero.charging==.0 and not scene._optic.visible,"gear state leaked on seek")

func _repeat_contacts()->void:
	key="water"
	scene.frame(key,2.14,2.14/5.1,"",0.)
	check(scene.other.point("hand_l").distance_to(scene.hero.point("shoulder_r"))<.087,"missed shoulder")
	for sec in [3.217,3.71,4.41,4.9]:
		scene.frame(key,sec,sec/5.1,"",0.)
		check(scene._glass.global_position.distance_to(scene._anchor(scene.other,"hand_r")*(-Scene.CUP_OFFSET))<.001,"glass detached")
		check(scene._glass.global_position.y>=.866,"glass below table")
		check(scene._glass.get_child(0).global_position.y>=.866,"foot of glass below table")

	key="report"
	for i in 31:
		var t:=i*.01
		scene.frame(key,t*36.,t,"",0.)
		var foot:Vector3=scene._glass.get_child(0).global_position
		check(foot.y>=.872,"return below holder")
		check(scene._glass.global_basis.y.is_equal_approx(Vector3.UP),"cup tipped")
		if t<.241:check(scene._glass.global_position.distance_to(scene._anchor(scene.other,"hand_r")*(-Scene.CUP_OFFSET))<.001,"cup detached on return")
		else:check(foot.distance_to(Vector3(.578,.873,-.963))<.001,"missed cup holder")

func main()->void:
	vp=SubViewport.new()
	vp.own_world_3d=true
	root.add_child(vp)
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	cam=Camera3D.new()
	vp.add_child(cam)
	cam.current=true
	var screens:=[Vector2i(1280,720),Vector2i(1024,768),Vector2i(390,844),Vector2i(844,390),Vector2i(640,794),Vector2i(320,740),Vector2i(970,1124)]
	for resolution in screens:
		vp.size=resolution
		size=Vector2(resolution)
		films={}
		for group in Keys.KEYS:
			scene=Scene.new()
			vp.add_child(scene)
			scene.setup(cam,screens.find(resolution)%4,resolution.x<370,group)
			for id in Keys.KEYS[group]:
				key=id
				for i in 25:
					u=i/24.
					var seconds:float=u*float(Keys.SPAN.get(key,13.))
					scene.frame(key,seconds,u,"周恪" if i%2 else "许棠",.23)
					inspect()
					cuts+=1
			match group:
				"wake":_contacts()
				"repeat":_repeat_contacts()
				"home":
					key="fidget"
					scene.frame(key,.794,.2,"",.0)
					check(scene.other.point("hand_l").distance_to(scene.hero.point("neck"))<.159,"collar")
					key="farewell"
					scene.frame(key,9.66,.912,"",.0)
					check(scene.other.point("hand_l").distance_to(scene.hero.point("hand_r"))<.177,"fingertips")
			scene.free()
	print("Cabin ",screens.size()," screens, ",cuts," shot samples, ",pairs," matched wake poses, ",checks," checks, ",failed," failures")
	quit(int(failed!=0))
