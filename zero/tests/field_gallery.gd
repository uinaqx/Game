## --script ../tests/field_gallery.gd -- runway.gd /tmp/runway 2 4
## First four views match entry, both pairs of controls and the exit.
## Extra views survey the whole field, reverse, each group and a scoped lane.
## To inspect a particular line, replace count with x,y,z,x2,y2,z2[,fov[,t]].
## Use --headless --script ../tests/field_gallery.gd -- verify to exercise
## both loading paths, switch all four tiers and inspect every contact map.
extends SceneTree
const Field=preload("res://front/field_scene.gd")
var _checks:=0
var _errors:=0

func _initialize()->void:
	_run.call_deferred()

func _geometry(node:Node3D)->Vector3i:
	var tally:=Vector3i.ZERO
	if not node.visible:return tally
	if node is MeshInstance3D and node.mesh:
		var m:=node.mesh as Mesh
		var faces:=2
		if m is ArrayMesh:
			faces=0
			for i in m.get_surface_count():faces+=m.surface_get_array_index_len(i)/3
		if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			tally.x+=faces
			tally.z+=1
		if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:tally.y+=faces
	for child in node.get_children():
		if child is Node3D:tally+=_geometry(child)
	return tally

func _check(ok:bool,site:int,task:String)->void:
	_checks+=1
	if ok:return
	_errors+=1
	if _errors<=12:printerr("Field ",site," failed ",task)

func _verify()->void:
	for id in range(Field.Ops.FIRST,Field.Ops.LAST+1):
		var scene:=Field.new()
		root.add_child(scene)
		var data:=Field.survey(id,1)
		var domain:Vector4=data.light.domain
		var atlas:Image=data.light.image
		for item in data.plan.blocks:
			if item.get("movable",false):continue # Dynamic shadow only.
			var p:Vector2=item.rect.get_center()
			var x:=floori((p.x-domain.x)*domain.z*atlas.get_width())
			var z:=floori((p.y-domain.y)*domain.w*atlas.get_height())
			var sample:=atlas.get_pixel(x,z)
			_check(sample.r>.73 and sample.g>.53,id,"contact at "+str(p))
		Field.commit(scene.geography,data)
		scene.setup(id,1)
		var key:=scene.environment()
		scene.combat_key()
		var lights:=scene.get_child_count()
		scene.combat_key()
		_check(scene.get_child_count()==lights and scene.get_node("ApronFill").light_cull_mask==(1|2048|4096),id,"one fill for shared and both split actor layers")
		scene.seek(2.2)
		scene.react(1,false)
		scene.seek(3.4)
		scene.react(2,true)
		scene.seek(7.78)
		var renders:=[]
		for q in [1,3,0,2]:
			scene.reduced=q==0
			scene.set_quality(q)
			scene.tick(.05)
			_check(scene.quality==q and scene._sun.shadow_enabled==(q>0),id,"sun tier")
			_check(scene.environment()==key and scene._step==2 and scene._complete,id,"state restore")
			_check((scene.geography.tier==0)==(q==0),id,"geometry cache")
			_check(scene._paint.get_shader_parameter("atlas")==scene.geography.atlas and scene._ground.get_shader_parameter("atlas")==scene.geography.atlas,id,"shared texture")
			_check(scene._shell.layers&3==2 and scene.get_node("Slab").layers==2,id,"lighting layers")
			_check((scene._proxy and scene._proxy.visible)==(q==1),id,"proxy tier")
			var tally:=_geometry(scene)
			_check(tally.x>0 and tally.z>=3,id,"visible geometry")
			renders.append(tally)
			if q==0:
				_check(scene._phase==.0 and scene._weather._reduced,id,"reduced effects")
				if scene._climate=="storm":_check(scene._sky.get_shader_parameter("flash")==.0,id,"lightning suppression")
		_check(renders[2].x<renders[3].x,id,"battery geometry reduction")
		var cache:=scene.geography
		var shell:=scene._shell.mesh
		scene.free()
		scene=Field.new()
		root.add_child(scene)
		scene.geography=cache
		scene.setup(id,2)
		_check(scene._shell.mesh==shell and scene._step==0 and not scene._complete,id,"retry cache and controls")
		scene.free()
		print("Site ",id," [q1,q3,q0,q2] triangles, potential casters and draws ",renders)
	print("Outdoor lighting: ",_checks," checks, ",_errors," issues")
	quit(int(_errors>0))

func _views(plan:Dictionary)->Array:
	var shots:=[["start",plan.spawn+Vector3(.91,2.12,2.48),plan.spawn+Vector3(0,1.52,-12),52.5,0]]
	for i in plan.stations.size():
		var pair:Array=plan.stations[i]
		var center:Vector3=(pair[0]+pair[1])*.5
		var direction:Vector3=(pair[1]-pair[0]).normalized().cross(Vector3.UP)
		if direction.z<-.05:direction=-direction
		var offset:float=clampf(pair[0].distance_to(pair[1])*.87+2.,4.,10.)
		var eye:=center+direction*offset+Vector3.UP*2.29
		var opposite:=center-direction*offset+Vector3.UP*2.29
		var blocked:=[0,0]
		for b in plan.blocks:
			var r:Rect2=b.rect
			var box:=AABB(Vector3(r.position.x,0,r.position.y),Vector3(r.size.x,b.h,r.size.y))
			for j in 2:
				for p in pair:
					if box.intersects_segment([eye,opposite][j],p+Vector3.UP)!=null:blocked[j]+=1
		if blocked[1]<blocked[0]:eye=opposite
		shots.append(["station%d"%(i+1),eye,center+Vector3.UP*1.06,56.,i])
	shots.append(["exit",plan.exit+Vector3(.74,2.2,6.),plan.exit+Vector3.UP*1.59,57.,2])
	var bounds:Rect2=plan.bounds
	var center:=Vector3(0.,0.,bounds.get_center().y)
	shots.append(["survey",center+Vector3(bounds.size.y*.60,bounds.size.y*.73,8.),center,52.,0])
	shots.append(["reverse",plan.exit+Vector3(-.61,2.12,-1.),plan.exit+Vector3(.0,1.52,13.),52.5,2])
	var points:=[]
	for group in plan.groups:
		points.append_array(group)
		var mid:Vector3=group[0]
		for n in range(1,group.size()):mid+=group[n]
		mid/=group.size()
		shots.append(["group%d"%shots.size(),mid+Vector3(1.,3.,7.),mid+Vector3.UP*1.39,52.5,0])
	for i in plan.snipers:
		shots.append(["scope%d"%i,plan.spawn+Vector3(.145,1.575,0),points[i]+Vector3.UP*1.39,8.,0])
	return shots

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()==1 and args[0]=="verify":
		_verify()
		return
	if args.size()<2:
		printerr("Specify map.gd and output directory")
		quit(1)
		return
	var path:=args[0] if args[0].contains("/") else "res://front/"+args[0]
	if not path.ends_with(".gd"):path+=".gd"
	var source=load(path)
	if not source or not source.can_instantiate():
		quit(1)
		return
	var directory:=args[1]
	DirAccess.make_dir_recursive_absolute(directory)
	var tier:=clampi(int(args[2]),0,3) if args.size()>2 else 1
	var count:=int(args[3]) if args.size()>3 else 4
	var plan:Dictionary=source.plan()
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.near=.076
	cam.far=340.
	var scene:=Field.new()
	root.add_child(scene)
	var time:=Time.get_ticks_usec()
	scene.setup(plan.site,tier,source.new())
	var elapsed:=(Time.get_ticks_usec()-time)*.001
	cam.environment=scene.environment()
	var tally:=_geometry(scene)
	print("%s q%d in %.1fms: %d visible triangles, %d shadow triangles per split, %d opaque + transparent draws"%[path.get_file(),tier,elapsed,tally.x,tally.y if tier else 0,tally.z])
	var shots:=_views(plan)
	if args.size()>3 and args[3].contains(","):
		var line:=args[3].split_floats(",")
		if line.size()<6:
			printerr("Expected eye and target coordinates x,y,z,x2,y2,z2[,fov[,t]]")
			quit(1)
			return
		var eye:=Vector3(line[0],line[1],line[2])
		var target:=Vector3(line[3],line[4],line[5])
		shots=[["custom",eye,target,line[6] if line.size()>6 else 52.5,0]]
		if line.size()>7:time=int(line[7]*1000.)
		else:time=1830
		count=1
	else:time=1830
	for i in mini(shots.size(),count):
		var shot:Array=shots[i]
		cam.fov=shot[3]
		cam.look_at_from_position(shot[1],shot[2],Vector3.UP)
		scene.react(shot[4],shot[0]=="exit")
		scene.seek(time*.001+1.42*i)
		if DisplayServer.get_name()=="headless":continue
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var out:=directory.path_join("%s-q%d-%02d-%s.jpg"%[path.get_file().get_basename(),tier,i,shot[0]])
		var result:=root.get_texture().get_image().save_jpg(out,.96)
		if result!=OK:
			printerr(error_string(result))
			quit(1)
			return
		print(out)
	cam.free()
	scene.free()
	quit()
