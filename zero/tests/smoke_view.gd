## godot --headless --path game --script ../tests/smoke_view.gd
## For stills, launch on GL and append -- <folder> [quality] [site].
extends SceneTree
const Stage=preload("res://combat/stage.gd")
const Mist=preload("res://front/smoke_view.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
var out:=""
var key:=""
var failed:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func silent(_id:String,_gain:float,_pitch:float)->void:pass

func check(ok:bool,task:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<14:printerr(key,task)

func _picture(label:String,port:Viewport=null)->void:
	if out.is_empty():return
	if not port:port=root
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path:=out.path_join(key+label+".jpg")
	check(port.get_texture().get_image().save_jpg(path,.971)==OK,label)
	print(path)

func _pixel()->Color:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	return image.get_pixelv(image.get_size()/2)

func _depth(stage:Stage,cloud:Dictionary)->void:
	# Sample an unshaded paint chip on a known ray. The trigger is in
	# front of the haze first, then hidden in the same volume.
	var cam:=stage.camera
	var lens:=cam.global_transform
	var chip:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3.ONE*.28
	chip.mesh=box
	chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var swatch:=StandardMaterial3D.new()
	swatch.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	swatch.albedo_color=Color("fa0f10")
	chip.material_override=swatch
	stage.add_child(chip)
	cam.look_at_from_position(cloud.center+Z*8.,cloud.center,Y)
	stage.mist.present(stage,.0)
	chip.position=cloud.center+Z*6.6
	var visible:=await _pixel()
	chip.position=cloud.center-Z*2.
	var obscured:=await _pixel()
	check(visible.r-visible.g>.63,"near opaque geometry")
	check(obscured.r-obscured.g<.26,"distant geometry hidden")
	# At arm's reach the same cloud must still permit a rescue.
	var home:Vector3=stage.sim.player.pos
	stage.sim.player.pos=Vector3(cloud.center.x,.0,cloud.center.z)
	cam.look_at_from_position(cloud.center,cloud.center-Z,Y)
	stage.mist.present(stage,.0)
	var close:=await _pixel()
	check(close.r-close.g>.51,"contact inside the cloud")
	stage.sim.player.pos=home
	chip.free()
	cam.global_transform=lens
	stage.mist.present(stage,.0)

func _second_view(stage:Stage,cloud:Dictionary)->void:
	var port:=SubViewport.new()
	port.size=Vector2i(408,320)
	port.gui_disable_input=true
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	port.world_3d=root.world_3d
	var cam:=Camera3D.new()
	cam.environment=stage.camera.environment
	cam.far=stage.camera.far
	cam.fov=61.
	port.add_child(cam)
	cam.current=true
	stage.split_view(true)
	cam.look_at_from_position(cloud.center+Vector3(-7.1,1.58,4.2),cloud.center,Y)
	check(cam.get_world_3d()==stage.camera.get_world_3d(),"shared smoke world")
	check((cam.cull_mask&stage.mist._clouds.layers)!=0,"second seat layer")
	await _picture("second",port)
	stage.split_view(false)
	port.free()

func _exercise(id:int,q:int)->void:
	key="site%d-q%d-"%[id,q]
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.near=.06
	cam.far=340.
	var stage:=Stage.new()
	root.add_child(stage)
	stage.setup(cam,id,1,{"weapon":"rifle"},817,q,false,silent)
	var mist:=stage.mist as Mist
	var sim=stage.sim
	var smoke=sim.smoke
	var home:Vector3=sim.player.pos
	check(mist and not mist.visible,"idle")
	var nodes:=mist.get_child_count()
	check(nodes<=4,"draw batch limit")
	for batch in mist.get_children():
		check((batch.layers&16)==0,"no mirror depth pass")
		check(batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no shadow pass")
	check(sim.toss_screen(0,cam),"player throw")
	if smoke.clouds.is_empty():
		stage.free()
		cam.free()
		return
	var c:Dictionary=smoke.clouds[0]
	var air:float=c.duration
	smoke.tick(sim,air*.38)
	stage._redraw(.0,true)
	check(c.flight and mist.visible and mist._cans.multimesh.visible_instance_count==1,"can in flight")
	check(not mist._clouds.visible and mist._trails.visible,"short exposure")
	await _picture("flight")
	stage.reduced=true
	mist.present(stage,.0)
	check(not mist._trails.visible,"reduced trail")
	stage.reduced=false
	smoke.tick(sim,air*.62+.276)
	stage._redraw(.0,true)
	check(not c.flight and mist._clouds.visible and not mist._trails.visible,"ignition")
	await _picture("release")
	smoke.tick(sim,1.46)
	stage._redraw(.0,true)
	check(mist._clouds.multimesh.visible_instance_count==1 and c.radius>=4.59,"full volume")
	check(smoke.blocks(home,Vector3(c.center.x,.0,c.center.z-8.)),"simulated sight block")
	check(not smoke.blocks(c.pos,c.pos+Z*2.4),"close contact exemption")
	await _picture("screen")
	if not out.is_empty():await _depth(stage,c)
	await _second_view(stage,c)
	smoke.tick(sim,.64)
	sim.player.pos=Vector3(c.center.x,.0,c.center.z+1.)
	stage._redraw(.0,true)
	await _picture("entry")
	if not out.is_empty():
		cam.look_at_from_position(c.center,c.center-Z,Y)
		mist.present(stage,.0)
		await _picture("inside")
	sim.player.pos=home
	smoke.tick(sim,5.22)
	stage._redraw(.0,true)
	check(c.density>.0 and c.density<.3,"dispersing")
	await _picture("dispersion")
	smoke.tick(sim,.6)
	stage._redraw(.0,true)
	check(not mist.visible and mist._clouds.multimesh.visible_instance_count==0,"no residual cloud")
	sim.partner.take_control(sim,true)
	for i in Mist.LIMIT:
		smoke.refill(sim)
		check(smoke.throw_at(sim,i%2,cam.global_position,Vector3.FORWARD.rotated(Y,(i-2.5)*.133)),"simultaneous throw")
		smoke.tick(sim,.12)
	mist.present(stage,.0)
	check(mist._cans.multimesh.visible_instance_count==Mist.LIMIT,"six shells")
	smoke.tick(sim,2.7)
	stage.refresh_detail(0 if q else 2,true)
	check(mist==stage.mist and mist._clouds.multimesh.visible_instance_count==Mist.LIMIT,"live detail switch")
	for detail in 4:
		stage.tier=detail
		stage.reduced=detail%2==0
		mist.present(stage,.0)
		check(mist._tier==detail and mist._reduced==stage.reduced,"quality and motion")
		check(mist._clouds.multimesh.visible_instance_count==Mist.LIMIT,"six overlapping volumes")
		check(mist.get_child_count()==nodes,"stable draw batches")
	smoke.tick(sim,10.)
	mist.present(stage,.0)
	check(not mist.visible and smoke.clouds.is_empty(),"cleanup")
	stage.free()
	cam.free()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and not args[0].is_empty() and DisplayServer.get_name()!="headless":
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	var q:=clampi(int(args[1]),0,3) if args.size()>1 else 2
	var id:=int(args[2]) if args.size()>2 else 16
	await _exercise(id,q)
	if out.is_empty():await _exercise(17,0)
	print("Tactical smoke ",checks," checks, ",failed," failures")
	quit(int(failed>0))
