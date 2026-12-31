## Shared road positions, suspension, moving track and gun line.
## For optional captures, pass an output directory, route and tier after --.
extends SceneTree
const Field=preload("res://front/field_scene.gd")
const Pool=preload("res://front/motor_pool.gd")
const Armor=preload("res://front/motor_armor.gd")
var checks:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<20:printerr("FAIL ",label)

func parked()->void:
	var kit:=Pool.Fabric.new()
	var sheet:=kit.layer
	kit.push(Vector3(-22.6,.0,-90.5))
	var at:=kit.frame
	Pool.Coach.new().parked(kit,true)
	check(kit.frame==at and kit.layer==sheet,"parked writer")
	var area:=kit.mesh().get_aabb()
	check(absf(area.position.y)<.01 and area.get_center().distance_squared_to(at.origin+Vector3.UP*1.6)<.02,"parked position")
	var quiet:=true
	for c in sheet.colors:
		if roundi(c.a*255.)==Pool.Fabric.F.LIT:quiet=false
	check(quiet,"all lamps off after parking")
	kit.pop()

func links()->void:
	for i in 300:
		var s:=i*Armor.LOOP/300.
		var a:=Armor.link(s)
		var b:=Armor.link(s+.01)
		var dir:=b.origin-a.origin
		check(absf(dir.length()-.01)<.0001 and dir.normalized().dot(a.basis.z)>.999,"belt tangent")
		check(a.origin.y>.047 and a.origin.y<.934,"track above pavement")
		check(a.is_equal_approx(Armor.link(s+Armor.LOOP)),"closed belt")
	for t in 90:
		var front:=Pool.tank_at(22,0,.0)
		var rear:=Pool.tank_at(22,1,t)
		check(front.z-rear.z>=10.,"first wreck clear of second gun")
	check(Pool.tank_at(21,0,10.)==Vector3(35.,0.,-55.),"cape gun post")
	check(Pool.tank_at(22,0,11.)==Vector3(36.,0.,-43.),"ferry first gun")
	check(Pool.tank_at(22,1,14.)==Vector3(36.,0.,-101.),"ferry second gun")

func convoy(stage:Dictionary,motor:Pool)->void:
	var sim:Dictionary=stage.sim
	var battle:Dictionary=sim.battle
	var lead:=motor._rescue[0]
	var loc:=Vector3(18.5,-3.25,-91.5) if sim.index==20 else Vector3(-25.,0.,-38.)
	check(lead.node.position.is_equal_approx(loc),"coach stop")
	check(lead.body.material_override==stage.scene._paint and lead.body.layers==18,"paint and reflection")
	check(lead.wheels.instance_count==4,"four tyres")
	if sim.index==21:
		check(motor._rescue.size()==2 and motor._rescue[1].node.position.z==loc.z+11.,"trailing coach")
	var wheel:=lead.wheels.get_instance_transform(0)
	for j in 60:
		battle.ambulance_z-=.082
		sim._stage_time+=1./60.
		motor.sync(stage,1./60.)
	check(lead.speed< -4.7,"acceleration")
	if DisplayServer.get_name()!="headless":check(lead.wheels.get_instance_transform(0)!=wheel,"rotating tyre")
	for j in 8:motor.sync(stage,1./60.)
	check(lead.pitch<-.007,"nose dips under braking")
	for j in 75:motor.sync(stage,1./60.)
	check(absf(lead.pitch)<.0003,"suspension at rest")
	battle.ambulance_z=-137.
	stage.reduced=true
	motor.sync(stage,.0)
	check(lead.node.position.z== -137. and lead.body.rotation==Vector3.ZERO,"instant escort restore")
	stage.reduced=false

func guns(stage:Dictionary,motor:Pool)->void:
	var sim:Dictionary=stage.sim
	var battle:Dictionary=sim.battle
	check(motor._tracks.size()==4,"armoured column")
	check(motor._armed==battle.tanks.size(),"live gun count")
	for j in 121:
		for a:Dictionary in battle.tanks:a.age=j*.25
		motor.sync(stage,.25)
		for i in motor._tracks.size():
			var rig:=motor._tracks[i]
			var p:=rig.node.position
			if i>0:check(motor._tracks[i-1].node.position.z-p.z>9.,"carrier spacing")
			if i>=motor._armed:continue
			var a:Dictionary=battle.tanks[i]
			check(p.is_equal_approx(Pool.tank_at(sim.index,i,a.age)),"body follows clock")
			var sight:Vector3=(a.aim-rig.head.global_position).normalized()
			check(rig.gun.global_basis.z.dot(sight)>.998,"barrel aligned")
	for i in motor._armed:
		var rig:=motor._tracks[i]
		var a:Dictionary=battle.tanks[i]
		var intact:=rig.body.mesh
		a.flash=1.
		motor.sync(stage,.0)
		check(rig.flash.visible and rig.gun.position.z<-.14,"shot kick")
		stage.reduced=true
		a.age+=1.
		a.aim=Vector3(-6.,1.612,-89.)
		motor.sync(stage,.0)
		check(not rig.flash.visible and rig.gun.position==Vector3.ZERO,"reduced flashes")
		check(rig.gun.global_basis.z.dot((a.aim-rig.head.global_position).normalized())>.999,"steady sight")
		stage.reduced=false
		var stop:=rig.node.position
		a.down=true
		sim._stage_time+=3.
		motor.sync(stage,.016)
		check(rig.hit.visible and not rig.flash.visible and rig.body.mesh!=intact,"damaged engine")
		check(rig.node.position==stop and rig.gun.rotation.x>.21,"disabled gun")
		a.flash=.0
		a.down=false
		motor.sync(stage,.016)
		check(rig.body.mesh==intact and not rig.hit.visible,"intact repaint")

func triangles(motor:Pool)->int:
	var count:=0
	for node:MeshInstance3D in motor.find_children("*","MeshInstance3D",true,false):
		if node.visible:count+=node.mesh.surface_get_array_index_len(0)/3
	for node:MultiMeshInstance3D in motor.find_children("*","MultiMeshInstance3D",true,false):
		count+=node.multimesh.instance_count*node.multimesh.mesh.surface_get_array_index_len(0)/3
	return count

func run()->void:
	links()
	parked()
	var args:=OS.get_cmdline_user_args()
	var photos:=not args.is_empty() and DisplayServer.get_name()!="headless"
	for site in [20,21,22]:
		if args.size()>1 and args[1].to_int()!=site:continue
		var tier:=args[2].to_int() if args.size()>2 else 3
		var battle:={"tanks":[],"ambulance_z":-91.5 if site==20 else -38.}
		for i in (2 if site==22 else 1 if site==21 else 0):
			battle.tanks.append({"down":false,"age":15.,"flash":.0,"aim":Vector3(10.,1.35,-24.)})
		var sim:={"index":site,"battle":battle,"_stage_time":15.}
		var scene:=Field.new()
		var stage:={"tier":tier,"reduced":false,"scene":scene,"sim":sim}
		root.add_child(scene)
		var camera:=Camera3D.new()
		root.add_child(camera)
		scene.setup(site,tier)
		camera.environment=scene.environment()
		var motor:=Pool.new()
		root.add_child(motor)
		var begin:=Time.get_ticks_usec()
		motor.setup(stage)
		var full:=triangles(motor)
		print("Motor ",site," ms ",.001*(Time.get_ticks_usec()-begin)," triangles ",full)
		if photos:await inspect(args[0],stage,camera,motor)
		if site!=22:convoy(stage,motor)
		if site!=20:guns(stage,motor)
		scene.split_view(true)
		stage.reduced=true
		stage.tier=0 if tier>0 else 3
		scene.set_quality(stage.tier)
		motor.sync(stage,.0)
		var alt:=triangles(motor)
		print("Rebuilt for split at ",stage.tier," triangles ",alt)
		check(alt<full if tier>0 else alt>full,"low geometry")
		if site!=22:check(motor._rescue[0].node.position.z==battle.ambulance_z,"coach distance preserved")
		if site!=20:check(motor._tracks[0].node.position==Pool.tank_at(site,0,battle.tanks[0].age),"gun location preserved")
		sim.battle=null
		motor.sync(stage,.0)
		motor.free()
		camera.free()
		scene.free()
	print("Motor ",checks," checks, ",errors," errors")
	quit(1 if errors else 0)

func inspect(dest:String,stage:Dictionary,camera:Camera3D,motor:Pool)->void:
	DirAccess.make_dir_recursive_absolute(dest)
	var battle:Dictionary=stage.sim.battle
	var site:int=stage.sim.index
	if site!=22:
		var p:=motor._rescue[0].node.position
		var back:=Vector3(3.261,2.931,8.146) if site==20 else Vector3(-5.16,3.025,7.17)
		await frame(dest,stage,camera,"side",p,Vector3(8.65,2.65,-3.446),Vector3(0.,1.43,0.),29.)
		await frame(dest,stage,camera,"rear",p,back,Vector3(0.,1.43,.08),30.)
		await frame(dest,stage,camera,"driver",p,Vector3(-.69,2.22,-5.971),Vector3(0.,1.77,-1.72),32.)
		if site==21:
			await frame(dest,stage,camera,"pair",p,Vector3(7.87,4.153,-10.32),Vector3(0.,1.453,2.77),30.)
			await frame(dest,stage,camera,"second",motor._rescue[1].node.position,Vector3(7.31,2.81,5.33),Vector3(.0,1.55,.12),29.)
		else:await frame(dest,stage,camera,"boom",p,Vector3(-4.827,6.356,5.855),Vector3(.0,1.652,.136),34.)
	if site!=20:
		if site==22:stage.scene.react(1,false)
		var p:=motor._tracks[0].node.position
		var angle:=Vector3(-5.076,3.163,9.164) if site==22 else Vector3(-8.48,2.918,7.535)
		await frame(dest,stage,camera,"tank",p,angle,Vector3(-.6,1.59,.51),27.)
		await frame(dest,stage,camera,"tail",p,Vector3(-9.46,4.82,-5.992),Vector3(-.35,1.53,.18),28.)
		battle.tanks[0].flash=.85
		motor.sync(stage,.016)
		await frame(dest,stage,camera,"blast",p,Vector3(-11.615,1.932,3.505),Vector3(-.6,1.42,.33),24.)
		battle.tanks[0].down=true
		motor.sync(stage,.016)
		await frame(dest,stage,camera,"wreck",p,Vector3(-9.46,4.82,-5.992),Vector3(-.35,1.53,.18),28.)
		battle.tanks[0].down=false
		battle.tanks[0].flash=.0
		motor.sync(stage,.016)
		if site==22:p=motor._tracks[1].node.position
		await frame(dest,stage,camera,"column",p,Vector3(-10.16,5.216,12.814),Vector3(.0,1.533,-4.531),29.)

func frame(dest:String,stage:Dictionary,camera:Camera3D,label:String,base:Vector3,offset:Vector3,aim:Vector3,fov:float)->void:
	camera.fov=fov
	camera.look_at_from_position(base+offset,base+aim,Vector3.UP)
	stage.scene.seek(stage.sim._stage_time)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path:=dest.path_join("%d-%d-%s.jpg"%[stage.sim.index,stage.tier,label])
	check(root.get_texture().get_image().save_jpg(path,.96)==OK,path)
