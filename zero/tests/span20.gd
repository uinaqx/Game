## godot --headless --path game --script ../tests/span20.gd
## Survey, live fire, cover and winch regression at the first bridge crossing.
extends SceneTree

const Routes=preload("res://front/routes.gd")
const Map=preload("res://front/span.gd")
const Car=preload("res://front/span_saloon.gd")
const Kit=preload("res://world/fabric.gd")
const Space=preload("res://combat/sim_space.gd")
const Stage=preload("res://combat/stage.gd")
const Ops=preload("res://front/operation.gd")
const Surface=preload("res://combat/impact_surface.gd")
const DT:=1./60.
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var checked:=0
var failed:=0

func _initialize()->void:_run.call_deferred()

func _check(ok:bool,tag:String)->void:
	checked+=1
	if not ok:
		if failed<16:printerr("FAIL ",tag)
		failed+=1

func _geometry()->void:
	for kind:String in ["estate","wreck","taxi"]:
		for q in [0,3]:
			var draw:=Kit.new()
			draw.configure(1,q)
			Car.new().draw(draw,kind,q>0,kind=="estate")
			_check(draw.layer==draw.structure and (q!=0 or draw.fine.points.is_empty()),"battery visibility and batch restore "+kind)
			var box:=AABB()
			var window:=AABB()
			for sheet in draw.components:
				for j in sheet.points.size():
					var p:Vector3=sheet.points[j]
					box=box.expand(p)
					if p.y>1.14 and roundi(sheet.colors[j].a*255.)==Kit.Finish.GLASS:
						window=window.expand(p)
			_check(box.position.y>=-.001 and box.end.y<=1.647 and box.position.x>=-1.001 and box.end.x<=1.001 and box.position.z>=-2.401 and box.end.z<=2.401,"%s tier %d: body exceeds movement footprint %s"%[kind,q,box])
			_check(is_equal_approx(window.end.z,Car.TOP[1]) and is_equal_approx(window.position.z,Car.TOP[0]),"mirrored glass bounds "+kind)
			_check(is_equal_approx(window.end.x,.81) and is_equal_approx(window.position.x,-.81),"mirrored roof width "+kind)

func _traces(plan:Dictionary,space:Space)->void:
	var fx:=Surface.new()
	fx.load_map(plan,null,3)
	_check(space.used_bake,"route cache must remain valid")
	var count:=0
	for i in Map.TRAFFIC.size():
		var row:Array=Map.TRAFFIC[i]
		if not plan.blocks[i].has("cabin"):continue
		count+=1
		var pose:=Transform3D(Basis(Y,Car.angle(row)),Vector3(row[0],.0,row[1]))
		for sign_x:float in [-1.,1.]:
			var side:Vector3=X*sign_x
			var origin:=pose*(side*1.31+Y*1.22)
			var hit:=space.cast(origin,pose*(Y*1.22))
			_check(hit.zone=="cover" and hit.material=="glass" and hit.normal.dot(pose.basis*side)>.95,"side glazing %d"%i)
			var surface:=fx.contact(hit.point,origin,hit)
			_check(surface.get("key")=="glass" and surface.stain and surface.point==hit.point,"glass impact %d"%i)
			var end:=Z*sign_x*2.57
			var wind:=space.cast(pose*(end+Y*1.29),pose*(Y*1.29))
			_check(wind.material=="glass" and wind.normal.dot(pose.basis*Z*sign_x)>.50 and wind.normal.y>.35,"windscreen normal %d"%i)
			var bonnet:=Z*1.68
			_check(space.cast(pose*(bonnet+Y*1.23+side*1.28),pose*(bonnet+Y*1.23-side*1.28)).zone=="miss","clear over bonnet %d"%i)
			for wheel:float in [-Car.AXLE,Car.AXLE]:
				var hub:=Y*.129+Z*wheel
				# The wreck on the left is only 3 cm from the van.
				hit=space.cast(pose*(hub+side*1.015),pose*hub)
				_check(hit.material=="soft" and absf(hit.point.distance_to(pose*hub)-.974)<.002,"tyre alignment %d"%i)
				var rubber:=fx.contact(hit.point,pose*(hub+side*1.015),hit)
				_check(rubber.get("key")=="soft" and not rubber.stain,"rubber feedback %d"%i)
				hub.y=Car.TIRE
				hit=space.cast(pose*(hub+side*1.015),pose*hub)
				_check(hit.material=="steel" and absf(hit.point.distance_to(pose*hub)-.99)<.002,"steel rim %d"%i)
		for height:float in [.092,1.67]:
			_check(space.cast(pose*(X*1.23+Y*height),pose*(-X*1.23+Y*height)).zone=="miss","open ray %d at %.2f"%[i,height])
		var a:=pose*(Z*1.8+Y*2.)
		var b:=pose*(Z*1.8)
		var cap:=space.cast(a,b)
		_check(cap.zone=="cover" and cap.material=="steel" and cap.normal.y>.90 and cap.point.y>.83 and cap.point.y<1.04,"bonnet hit %d"%i)
		var brass:=fx.sweep(a,b)
		_check(not brass.is_empty() and brass.position.is_equal_approx(cap.point),"ejected shell hits hood %d"%i)
		_surface_check(fx,cap,a)
	_check(count==12,"all parked passenger vehicles")
	var center:=Vector3(5.8,.0,-4.)
	var hood:=center+X*1.72
	_check(not space.clear(center) and not space.clear(hood),"solid parked estate")
	_check(not space.can_shoot(center+Z*2.,center-Z*2.),"passenger cabin occludes hostile aim")
	_check(space.can_shoot(hood+Z*2.,hood-Z*2.),"standing fire over bonnet")
	_check(space.shield_from(hood+Z*3.,hood-Z*1.6).is_finite(),"low bonnet protects crouch")
	for side:float in [-1.,1.]:
		var base:=center+Z*side*1.57
		_check(space.can_run(base-X*2.91,base+X*2.91),"walk both sides")
		_check(space.can_run(center+X*side*2.91-Z*2.,center+X*side*2.91+Z*2.),"walk past both bumpers")
		var stop:=space.slide(base,-Z*side*4.)
		_check(absf(stop.distance_to(center)-1.-Space.R)<.002,"lateral collision")
		stop=space.slide(center+X*side*2.91,-X*side*5.)
		_check(absf(stop.distance_to(center)-2.4-Space.R)<.002,"end collision")

func _surface_check(fx:Surface,cap:Dictionary,a:Vector3)->void:
	var effect:=fx.contact(cap.point,a,cap)
	_check(effect.get("key")=="steel" and effect.stain and effect.point==cap.point,"steel impact on bonnet")

func _tick(sim:Ops,count:int,move:=Vector2.ZERO,buttons:Dictionary={})->void:
	for i in count:sim.tick(DT,move,Vector3.INF,buttons)

func _cover(plan:Dictionary)->void:
	var sim:=Ops.new()
	sim.setup(15,1,{},plan,88)
	sim.partner.take_control(sim,true)
	for foe in sim.foes:foe.stun=10.
	sim.player.pos=Vector3(5.8,0.,-2.43)
	sim.player.yaw=.0
	sim.set_aim_ray(Vector3(5.8,1.52,-1.25),Vector3.FORWARD)
	sim.brace()
	_tick(sim,20)
	_check(sim.wall.active() and sim.wall.block==2 and not sim.wall.low and sim.player.in_cover,"Z attaches to door")
	sim.press("attack")
	_tick(sim,21,Vector2.ZERO,{"aim":true})
	_check(sim.stats.shot==0 and sim.wall.peek==.0,"no shooting through cabin")
	_tick(sim,41,Vector2.RIGHT)
	_check(sim.wall.active() and sim.wall.low and sim.player.pos.x>7.11 and sim.player.in_cover,"Z slide from high door to low hood")
	sim.set_aim_ray(sim.player.pos+Y*1.53+Z*1.14,Vector3.FORWARD)
	sim.press("attack")
	_tick(sim,15,Vector2.ZERO,{"aim":true})
	_check(sim.stats.shot==1 and not sim.aim_muzzle_blocked,"shooting over bonnet")
	_tick(sim,55,Vector2.LEFT,{"aim":true})
	_check(sim.wall.active() and not sim.wall.low and sim.player.pos.x<6.58 and sim.wall.peek==.0,"return behind door with held sights")
	_tick(sim,105,Vector2.LEFT)
	_check(sim.wall.active() and not sim.wall.low and sim.wall.side<.0,"reach rear corner")

func _checkpoints(plan:Dictionary)->void:
	# Existing saves identify a station and casualties by ticket, not mesh ID.
	for step in [1,2]:
		var pos:Vector3=plan.stations[step-1][0]
		var lost:=5 if step==1 else 15
		var legacy:={"task":step,"mask":(1<<lost)-1,"x":pos.x,"z":pos.z,"seconds":23.}
		var sim:=Ops.new()
		sim.setup(15,1,{"patrol":legacy},plan,88)
		_check(sim.task==step and sim.player.pos==pos and sim.space.clear(pos),"legacy checkpoint position")
		_check(sim.total==15 and sim.kills==lost and sim.lost_mask==legacy.mask and sim.foes.size()==15-lost,"legacy casualty tickets")
		_check(sim.complete==(step==2) and sim.space.can_run(sim.player.pos,pos),"legacy task state")
		_check(sim.snapshot()==legacy,"checkpoint round trip does not serialize collision meshes")

func _field()->void:
	var field:=Stage.new()
	var camera:=Camera3D.new()
	root.add_child(camera)
	root.add_child(field)
	field.begin_setup(camera,15,0,true,{})
	# First assembly phase creates the real map, camera limits and crane.
	while field._assembly==0:field.setup_step(15,1,{},88,Callable())
	var rear:=Vector3(5.8,1.4,-2.)
	var front:=Vector3(7.56,1.4,-2.)
	_check(field._sweep(rear,rear-Z*4.)<1.,"camera cannot go through glass")
	_check(field._sweep(front,front-Z*4.)>3.99,"no camera snap over engine")
	var map:Map=field.scene._map
	var initial:=map._load.position
	map.react(1,false)
	map.seek(1.55)
	_check(is_equal_approx(initial.y-map._load.position.y,Map.DROP) and absf(map._spool.rotation.x)>2.,"winch releases on joint action")
	map.react(0,false)
	map.seek(1.56)
	_check(is_equal_approx(map._load.position.y,initial.y) and is_zero_approx(map._spool.rotation.x),"retry resets crane")
	field.free()
	camera.free()

func _run()->void:
	var plan:=Routes.plan(15)
	_geometry()
	_traces(plan,Space.new(plan))
	_cover(plan)
	_checkpoints(plan)
	_field()
	print("Tidal Span: ",checked," checks, ",failed," failures")
	quit(int(failed>0))
