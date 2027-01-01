## Run headless to survey passages, control faces and departure. Supply an
## output folder after -- on a display for optional inspection frames.
extends SceneTree
const Site=preload("res://front/whitecap.gd")
const Space=preload("res://combat/sim_space.gd")
const Joint=preload("res://front/joint_action.gd")
const Kit=preload("res://world/fabric.gd")
const Field=preload("res://front/field_scene.gd")
var errors:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<20:printerr("FAIL ",label)

func path(s:Space,at:Vector3,goal:Vector3)->bool:
	if not s.clear(at) or not s.clear(goal):return false
	for step in 24:
		var turn:=s.corner(at,goal)
		if not s.can_run(at,turn):return false
		if turn.is_equal_approx(goal):return true
		at=turn
	return false

func walk(p:Dictionary)->void:
	var s:=Space.new(p,false)
	var baked:=Space.new(p)
	check(baked.used_bake and baked.costs==s.costs and baked.corners==s.corners,"saved routes match the measured quay")
	var count:=0
	for group in p.groups:
		for pos:Vector3 in group:
			check(path(s,pos,p.spawn),"post %s at %s"%[count,pos])
			count+=1
	for row in p.flank_posts:
		check(path(s,row[2],p.spawn),"flank post "+str(count))
		count+=1
	check(count==31,"defenders")
	for group in p.groups:
		for pos:Vector3 in group:check(pos.x!=27.,"retired east row")
	for i in 2:
		var station:Vector3=p.stations[i][0]
		var next:Vector3=p.exit if i==1 else p.stations[1][0]
		for point:Vector3 in p.stations[i]:
			check(path(s,p.spawn,point) and path(s,point,next),"station "+str(point))
		var stance:=Joint.stance({"layout":p,"task":i,"space":s})
		check(s.clear(stance) and stance.distance_to(station)<.58,"reach")
	for z in [-39.,-44.,-47.,-97.,-102.,-106.]:
		check(s.cast(Vector3(0,1.5,z),Vector3(96,2.6,z)).zone=="miss","east sight line "+str(z))
	for n in p.blocks.size():
		for m in n:check(not p.blocks[n].rect.intersects(p.blocks[m].rect),"blocks %d / %d"%[n,m])
	print("Navigation ",s.corners.size()," nodes")

func run()->void:
	var p:=Site.plan()
	walk(p)
	for tier in [0,1]:
		var kit:=Kit.new()
		kit.configure(8,tier)
		Site.new().build(kit,p)
		check(kit.frame.is_equal_approx(Transform3D.IDENTITY) and kit.layer==kit.structure,"model stack")
		var bad:=0
		var triangles:=0
		for sheet in kit.components:
			triangles+=sheet.idx.size()/3
			check(sheet.points.size()==sheet.normals.size() and sheet.uv.size()==sheet.colors.size(),"vertex fields")
			for n in range(0,sheet.idx.size(),3):
				var c:Vector3=(sheet.points[sheet.idx[n]]+sheet.points[sheet.idx[n+1]]+sheet.points[sheet.idx[n+2]])/3.
				var flat:=Vector2(c.x,c.z)
				if c.y<.135 or c.y>1.85 or not p.bounds.grow(-.33).has_point(flat):continue
				if not p.blocks.any(func(b):return b.rect.grow(.33).has_point(flat)):
					if bad<4:printerr("Intrusion ",c)
					bad+=1
		check(bad==0,"torso intrusions "+str(bad))
		print("Tier ",tier," triangles ",triangles)
	var host:=Field.new()
	root.add_child(host)
	host.setup(22,2)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":await inspect(host,args[0])
	motion(host)
	host.free()
	print("Whitecap ",checks," checks, ",errors," errors")
	quit(int(errors!=0))

func inspect(host:Field,folder:String)->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.environment=host.environment()
	cam.current=true
	DirAccess.make_dir_recursive_absolute(folder)
	var shots:=[
		["entrance",Vector3(0.,1.76,4.),Vector3(-4.,4.,-44.),57.],
		["sun",Vector3(5.,2.,-22.),Vector3(-13.,7.,-52.),54.],
		["card",Vector3(-6.,4.4,-7.),Vector3(-16.,17.,-57.),44.],
		["release",Vector3(6.,1.79,-51.),Vector3(18.,1.86,-51.),56.],
		["gate",Vector3(-2.,1.7,-43.),Vector3(-3.,3.,-67.),52.],
		["wreck",Vector3(5.,1.7,-72.),Vector3(-17.,2.,-77.),53.],
		["van",Vector3(-16.,1.6,-89.),Vector3(-22.,1.5,-90.),55.],
		["boarding",Vector3(-13.,2.,-101.),Vector3(-40.,4.,-92.),53.],
		["winch",Vector3(-18.,1.9,-110.),Vector3(-36.,3.11,-106.),55.],
		["exit",Vector3(1.,1.78,-109.),Vector3(4.,3.2,-133.),54.],
		["raise",Vector3(-16.,2.,-108.),Vector3(-39.,3.7,-102.),53.],
		["departure",Vector3(-18.,2.,-108.),Vector3(-51.,4.,-108.),53.],
		["away",Vector3(-21.,2.,-108.),Vector3(-72.,3.,-124.),47.]]
	for i in shots.size():
		var frame:Array=shots[i]
		cam.position=frame[1]
		cam.look_at(frame[2])
		cam.fov=frame[3]
		if i==4:host.react(1,false)
		if i==9:host.react(2,false)
		host.seek([.0,.04,1.37,1.4,1.44,1.48,1.52,1.56,1.60,1.64,2.81,6.88,11.88][i])
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		check(img.save_jpg(folder+"/"+frame[0]+".jpg",.94)==OK,"render "+frame[0])
	cam.free()

func motion(host:Field)->void:
	host.react(0,false)
	host.seek(.0)
	var rig:=host._map as Site
	var ship:=rig._ship
	var ray:=rig._beam.basis
	check(ship.patient.visible and ship.wave.visible,"passenger on board")
	ship.answer(true,1.31,false)
	var passenger:Transform3D=ship.patient.transform
	var wrist:Transform3D=ship.wave.transform
	ship.answer(true,1.62,false)
	check(not ship.wave.transform.basis.is_equal_approx(wrist.basis),"visible signal")
	check(ship.wave.position.distance_to(ship.patient.transform*ship.ELBOW)<.00005,"fixed elbow")
	ship.answer(true,1.62,true)
	wrist=ship.wave.transform
	ship.answer(true,2.31,true)
	check(ship.wave.transform.is_equal_approx(wrist),"steady signal")
	ship.answer(false,.44,false)
	check(not ship.patient.visible and not ship.wave.visible,"down after a near miss")
	ship.answer(true,1.31,false)
	check(ship.patient.transform.is_equal_approx(passenger),"restore gesture")
	ship.seek(.0,-1.)
	var drum:=rig._spool.basis
	check(ship.hull.position.is_equal_approx(Site.FERRY) and ship.lines.visible,"moored")
	check(not ship.wake.visible and not rig._buttons.visible,"idle propeller")
	check(rig._net.position.y>4.,"landing open")
	var net_box:AABB=rig._net.transform*rig._net.get_aabb()
	check(net_box.size.x>11. and net_box.size.z<.6 and is_equal_approx(net_box.get_center().z,Site.NET_Z),"crosses the road, not along its side")
	host.seek(4.25)
	check(not rig._beam.basis.is_equal_approx(ray),"rotating lighthouse")
	host.react(1,false)
	host.seek(6.)
	check(rig._net.position.y<.3 and rig._levers.rotation.z>1.9,"landing net latched")
	check(ship.lines.visible and not rig._buttons.visible,"wait for both hands")
	host.seek(17.)
	host.react(2,false)
	host.seek(18.2)
	check(ship.bridge.basis.x.y>.5 and rig._buttons.visible,"loading door swings")
	check(ship.hull.position.x==Site.FERRY.x,"still alongside")
	check(not rig._spool.basis.is_equal_approx(drum),"winch takes in both warps")
	host.seek(19.31)
	check(ship.bridge.basis.x.y>.99 and not ship.lines.visible,"ready for sea")
	host.seek(27.)
	var off:=ship.hull.transform
	var inside:=ship.hull.transform.affine_inverse()*ship.patient.position
	check(inside.distance_to(ship.PANE)<.021,"traveller follows hull")
	check(off.origin.x< -65. and off.origin.z< -112. and ship.wake.visible,"under way")
	host.seek(78.)
	check(not ship.wake.visible,"wake dissipated")
	host.seek(27.)
	host.react(2,true)
	check(ship.hull.transform.is_equal_approx(off),"completion cannot restart launch")
	host.seek(18.)
	host.seek(27.)
	check(ship.hull.transform.is_equal_approx(off),"deterministic rewind")
	for tier in [0,1]:
		host.set_quality(tier)
		rig=host._map as Site
		check(rig._ship.hull.transform.is_equal_approx(off),"quality rebuild %s"%tier)
	host.reduced=true
	host.seek(18.2)
	check(rig._ship.hull.position.is_equal_approx(Site.FERRY) and rig._ship.lines.visible,"steady mode must not skip launch")
	var light:=rig._beam.basis
	host.seek(27.)
	var steady:=rig._ship.hull.transform
	check(is_equal_approx(steady.origin.x,off.origin.x) and is_equal_approx(steady.origin.z,off.origin.z),"matched sailing clock")
	host.seek(39.)
	check(steady.origin.x< -65. and rig._ship.hull.position.x<steady.origin.x and not rig._ship.lines.visible,"steady sailing")
	check(light.is_equal_approx(rig._beam.basis) and is_zero_approx(rig._ship.hull.basis.x.y) and is_equal_approx(rig._ship.hull.position.y,Site.FERRY.y),"no wave motion")
	host.reduced=false
	host.seek(27.)
	check(rig._ship.hull.transform.is_equal_approx(off),"resume motion")
	host.react(0,false)
	host.seek(.0)
	check(rig._ship.hull.position.is_equal_approx(Site.FERRY) and rig._ship.lines.visible and rig._net.position.y>4.,"retry")

