## Exercise the thirteen physical vault shots on the actual rigs and materials.
## Run from the repository's zero directory, after importing the Godot project.
## godot --headless --path game --script ../tests/vault_check.gd
extends SceneTree

const Vault=preload("res://shots/vault.gd")
const SIZES:=[Vector2i(1280,720),Vector2i(320,720),Vector2i(390,844),Vector2i(768,1024),Vector2i(844,390),Vector2i(1024,768)]
var scene:Vault
var camera:Camera3D
var screen:SubViewport
var events:Dictionary={}
var checks:=0
var faults:=0
var clips:=0
var time_spans:Dictionary={}
var dots:=0
var measured:=0
var max_jump:=.0
var where:=""
var size:Vector2
var corners:Dictionary={}

func _initialize()->void:check_film.call_deferred()

func verify(ok:bool,reason:String)->void:
	checks+=1
	if ok:return
	faults+=1
	if faults<=18:print("FAIL ",where," ",reason)

func plan()->void:
	var story:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	for clip in story.cuts:
		if clip.get("group")!="vault":continue
		var name:String=clip.id
		events[name]=clip
		var span:float=clip.span
		if span<=.0:
			for line in clip.lines:span+=line.seconds
		time_spans[name]=span
		verify(span>0.,"%s duration"%name)
	verify(events.keys()==Vault.KEYS,"vault chronology")
	for mark in [["open","latch",.18],["open","endstop",3.29],["trigger","finalshot",.20],["trigger","emp",1.63],["clear","burn",.05],["reach","drop",.69],["needle","inject",.7]]:
		var ok:=false
		for event in events[mark[0]].fx:
			if event[1]==mark[1] and is_equal_approx(event[0],mark[2]):ok=true
		verify(ok,"missing synchronous cue %s"%mark[1])
	for item in [["open",3.6],["trigger",2.2],["clear",2.85],["reach",3.4],["needle",2.0]]:
		verify(is_equal_approx(time_spans[item[0]],item[1]),"retime "+item[0])

func focus(tag:String,pos:Vector3,box:=Rect2(.042,.073,.916,.72))->void:
	var xy:=camera.unproject_position(pos)/size
	var r:Rect2=corners.get(tag,Rect2(xy,Vector2.ZERO))
	corners[tag]=r.expand(xy)
	verify(not camera.is_position_behind(pos) and box.has_point(xy),tag+" at "+str(xy))
	dots+=1

func sample(key:String,u:float)->void:
	scene.frame(key,u*time_spans[key],u,"周恪",.089)
	clips+=1
	where="%s %s %.3f"%[str(size),key,u]

func pose(key:String,u:float)->void:
	sample(key,u)
	verify(camera.global_transform.is_finite() and camera.fov<117.,"invalid camera")
	verify(absf(camera.global_basis.determinant()-1.)<.004,"invalid optical axis")
	verify(scene._power>.0 and scene._power<=1.,"practical lighting")
	for a in [scene.hero,scene.heavy,scene.doctor]:
		if a.visible:verify(a.bones.head.is_finite() and a.point("eyes").y>.06,"finite cast "+a.role)
	match key:
		"iris":
			if u<.465:
				focus("reader",scene._scanner.to_global(Vector3(.0,.089,.163)),Rect2(.005,.05,.99,.72))
				focus("eye",scene.hero.point("eyes"),Rect2(.005,.05,.99,.72))
			else:
				focus("admit",scene._scan_label.global_position)
				verify(scene._scan_label.text=="欢迎回家","missing door phrase")
		"open":
			if u<.136/3.6:verify(is_zero_approx(scene.stage.get_node("East").position.x),"stuck bolts")
			if u>=.97:verify(scene.stage.get_node("East").position.x>=2.07,"gate not open")
		"threat","trigger":
			if (key=="threat" and u>.578) or (key=="trigger" and u<.093):
				verify(scene.box.visible and scene.heavy.loadout=="none","leader's right hand")
				focus("marked",scene._view,Rect2(.11,.113,.785,.581))
				verify((scene.threat_point()-camera.unproject_position(scene._view)).length()<.002,"HUD registration")
				verify(scene.box.position.distance_to(scene.heavy.point("hand_r"))<.064,"box slipping")
				var thumb:Transform3D=scene.heavy.global_transform*scene.heavy.bones.thumb_r
				var pad:Vector3=thumb*Vault.Raised.PAD_REST
				var button:=scene.box.to_global(Vector3(0.,Vault.Raised.SWITCH_Y,0.))
				verify(absf(pad.distance_to(button)-Vault.Raised.PAD_RADIUS)<.0038,"thumb tip / button mismatch")
			if key=="trigger" and u>.77:
				verify(scene.hero.visible and not scene.heavy.visible,"reverse angle")
				focus("visor",scene.hero.point("eyes"))
		"clear":
			if u<.08:verify(scene.heavy.visible and scene.stage.get_node("Veil").visible,"late false cover")
			if u>.751:
				verify(scene.doctor.visible and not scene.stage.get_node("Veil").visible,"real laboratory")
				focus("brass",scene.lighter.to_global(Vector3(0,.029,0)))
				if u>.999:
					verify(absf(scene.lighter.to_global(Vector3(0,.029,0)).y-.08)<.003,"match to floor insert")
					verify(scene.lighter.global_basis.z.y>.89,"engraving rolls up")
				verify(scene.doctor.stain>.93 and scene.lighter.visible,"cloth or lighter")
		"recognise":
			focus("recognition",(scene.hero if u<.476 else scene.doctor).point("eyes"))
		"reach":
			if u>.25:verify(scene.hero.loadout=="none" and scene.sidearm.visible,"pistol not dropped")
			if u>.057 and u<.29:
				focus("released weapon",scene.sidearm.global_position)
				verify(not scene._sleeves.visible,"release stays free of first-person sleeves")
			if u>.25:
				verify(scene.sidearm.global_position.y>=.021,"sidearm clipped floor")
		"hold":
			focus("embraced",scene.doctor.point("eyes"),Rect2(.01,.025,.98,.808))
			focus("kneeling",scene.hero.point("eyes"),Rect2(.01,.025,.98,.752))
			if u>.84:
				verify(scene.hero.point("hand_l").distance_to(scene.doctor.point("neck"))<.158,"missing head support")
		"proof":
			var paper:=Vector3(-.757,1.005,.352)
			var screen_at:=Vector3(.0,1.571,-.056)
			var photo:=Vector3(-.589,1.102,-.017)
			focus("evidence",scene._vitals.to_global(screen_at if u<.456 else (paper if u<.623 else photo)))
		"grief":focus("cry",scene.hero.point("eyes"),Rect2(.018,.117,.964,.631))
		"needle":
			focus("implant",scene._implant.global_position)
			verify(camera.global_basis.y.dot(scene._implant.global_basis.y)>.82,"lens rolls off implant")

func verify_doorway(q:int)->void:
	# Effects are sampled at the gunshot, independent of frame rate and of
	# whether the player arrived on foot or restored the middle of the clip.
	var duration:float=time_spans.trigger
	sample("trigger",.199/duration)
	verify(scene._fx._active.is_empty(),"premature shot")
	verify(scene.sidearm.mesh==Vault.Sidearm and scene._sleeves.visible and scene.hero.loadout=="pistol","sidearm grip")
	verify(scene._jacket._jacket.mesh==scene.sidearm.get_child(0).mesh,"same suppressor")
	sample("trigger",.2/duration)
	var muzzle:=scene.sidearm.to_global(Vault.TIP)
	verify(scene._firing_at.distance_to(muzzle)<.0005,"muzzle / burst registration")
	var local:=scene.sidearm.to_local(scene._struck_at)
	verify(Vector2(local.x,local.y-Vault.TIP.y).length()<.0005 and local.z< -2.,"pistol not trained on chest")
	verify(not scene._fx._active.is_empty(),"missing .20 shot")
	sample("trigger",.248/duration)
	verify(scene._firing_at.distance_to(muzzle)<.0005,"smoke following recoil")
	var age:=scene._fx._active[0].age
	sample("clear",.874)
	verify(scene._fx._active.is_empty(),"old burst on reverse")
	verify(scene._hand.visible and scene._hand.hand._skin,"close-up hand substitution")
	var root_joint:=scene.doctor.point("wrist_r")
	verify(scene._hand.global_position.distance_to(root_joint)<.0001,"cuff contact")
	verify(scene.doctor.point("neck").y<.136,"head suspended above floor")
	verify(scene.stage.get_node("Outpost").visible==(q>0),"laboratory tier")
	sample("trigger",.248/duration)
	verify(is_equal_approx(scene._fx._active[0].age,age),"seek changed the burst")
	for progress in [.0,.192,.322,.407,.767,1.]:
		sample("hold",progress)
		var cradle:=scene.doctor.point("neck")+Vector3(-.007,-.074,.081)
		verify(scene.hero.point("hand_l").distance_to(cradle)<.018,"neck not supported during lift")
	scene.frame("before",2.97,.9,"",.0)
	verify(scene.doctor.visible and not scene.heavy.visible and not scene.box.visible,"unfiltered replay")
	verify(scene.lighter.visible and scene._fx._active.is_empty(),"lighter hidden on replay")

func sample_state(key:String,u:float)->Array:
	sample(key,u)
	var vals:Array=[camera.global_transform,camera.fov,scene._power,scene._truth,scene._emp,scene._scan]
	for c in [scene.hero,scene.heavy,scene.doctor]:
		vals.append(c.visible)
		if c.visible:
			for part in ["head","eyes","chest","hand_l","hand_r"]:
				vals.append(c.bones[part])
	for piece in [scene._implant,scene._sparks,scene.box,scene.lighter,scene.sidearm,scene._needle,scene.stage.get_node("West"),scene.stage.get_node("PinsE")]:
		vals.append(piece.visible)
		if piece.visible:vals.append(piece.global_transform)
	return vals

func jump_check()->void:
	for key in Vault.KEYS:
		var prev:Dictionary={}
		var n:int=ceili(time_spans[key]*30.)
		for i in n+1:
			sample(key,float(i)/n)
			var row:Dictionary={}
			for c in [scene.hero,scene.heavy,scene.doctor]:
				if not c.visible:continue
				for part in ["eyes","chest","hand_l","hand_r"]:
					var tag:String=c.role+"/"+part
					var p:Vector3=c.point(part)
					row[tag]=p
					if tag in prev:
						measured+=1
						var diff:=p.distance_to(prev[tag])
						max_jump=maxf(max_jump,diff)
						verify(diff<.198,"jump %s %.3f"%[tag,diff])
			prev=row

func test_aspect(dim:Vector2i,q:int)->void:
	screen.size=dim
	size=Vector2(dim)
	verify_doorway(q)
	for key in Vault.KEYS:
		for u in [.0,.08,.124,.249,.407,.51,.616,.72,.81,.858,.96,1.]:pose(key,u)
	if q==2:
		for n in 66:pose("threat",.582+.418*n/65.)
		for n in 37:pose("trigger",.091*n/36.)

func check_film()->void:
	plan()
	screen=SubViewport.new()
	root.add_child(screen)
	screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
	screen.own_world_3d=true
	camera=Camera3D.new()
	screen.add_child(camera)
	camera.current=true
	for q in [2,1,0]:
		scene=Vault.new()
		screen.add_child(scene)
		scene.setup(camera,q,q==0,"vault")
		for dim in SIZES:test_aspect(dim,q)
		if q==2:jump_check()
		for key in Vault.KEYS:
			for u in [.089,.628,.812,.928]:
				var first:=sample_state(key,u)
				sample("trigger",.911)
				sample("iris",.237)
				sample("clear",.846)
				sample("grief",.934)
				var replay:=sample_state(key,u)
				verify(first==replay,"random seek changed the composition")
		scene.free()
	screen.free()
	print("Vault projections ",corners)
	print("Vault keys ",Vault.KEYS.size()," views ",SIZES.size()," levels 3 positions ",dots," samples ",clips," trajectory ",measured," max step ",max_jump," checks ",checks," failures ",faults)
	quit(1 if faults else 0)
