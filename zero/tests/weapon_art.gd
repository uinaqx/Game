## Mechanical and aiming contacts run headless. With a display, pass a
## directory after -- for close-ups from the same rig used by combat.
extends SceneTree

const Actor=preload("res://cast/operator.gd")
const Sight=preload("res://cast/op_sight.gd")
const ITEMS:=["sniper","shotgun","smg","lmg"]
var hero:=Actor.new()
var checks:=0
var errors:=0
var camera:=Camera3D.new()
var folder:=""

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<12:printerr("Weapon art: ",note)

func _inspect(id:String,level:int)->int:
	hero.setup("hero",level)
	hero.weapon(id)
	var mesh:=hero._gun.mesh
	_check(hero.loadout==id and hero._gun.visible and mesh.get_surface_count()==1,id+" batch")
	hero.weapon("knife")
	hero.weapon(id)
	_check(mesh==hero._gun.mesh,id+" mesh reuse")
	var attrs:=mesh.surface_get_arrays(0)
	var uv:PackedVector2Array=attrs[Mesh.ARRAY_TEX_UV]
	var points:PackedVector3Array=attrs[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=attrs[Mesh.ARRAY_INDEX]
	var bounds:={}
	var front:=Sight.tip(id)
	var ring:=Vector3.ZERO
	var samples:=0
	for i in points.size():
		var j:=roundi(uv[i].x)
		var p:=points[i]
		_check(j>=23 and j<=25 and uv[i]==Vector2(j,j),id+" rigid joint")
		if not bounds.has(j):bounds[j]=AABB(p,Vector3.ZERO)
		bounds[j]=bounds[j].expand(p)
		if j==23 and absf(p.z-front.z)<.0001:
			ring+=p
			samples+=1
	_check(bounds.size()==3 and bounds[24].has_point(hero._m._mag_pivot()),id+" magazine pivot")
	_check(samples>=8 and (ring/samples).distance_to(front)<.0001 and absf(bounds[23].position.z-front.z)<.0001,id+" terminal rim")
	for i in range(0,faces.size(),3):
		var a:=faces[i]
		var b:=faces[i+1]
		var c:=faces[i+2]
		_check(uv[a]==uv[b] and uv[b]==uv[c],id+" torn triangle")
		_check((points[b]-points[a]).cross(points[c]-points[a]).length_squared()>1.e-19,id+" zero area")
	return faces.size()/3

func _motion(id:String)->void:
	hero.weapon(id)
	hero.magazine(false,.0)
	var worst:=Vector3.ZERO
	var lever:=.0
	var travel:=.0
	for side:float in [-1.,-.4,.0,.4,1.]:
		hero.shoulder(side)
		for pitch:float in [-1.3,-.91,-.43,.0,.43,.91,1.3]:
			for n in 21:
				var t:=n*.05
				hero.pose("shoot",t,1.,pitch)
				var weapon:Transform3D=hero.bones.weapon
				var slide:Transform3D=hero.bones.slide
				var at:=weapon*hero._m._under_rail().origin
				worst.x=maxf(worst.x,hero.point("hand_l").distance_to(at))
				travel=maxf(travel,(weapon.inverse()*slide).origin.z)
				if id=="sniper" and n>=6 and n<=15:
					lever=maxf(lever,(slide*Sight.KNOB).distance_to(hero.point("hand_r")))
				if n==0 or n==20:
					worst.y=maxf(worst.y,hero.point("muzzle").distance_to(Sight.muzzle(id,pitch,side)))
					var eye:Vector3=weapon.inverse()*(hero.bones.head*Vector3(.068*side,.105,-.1505))
					worst.z=maxf(worst.z,eye.distance_to(Sight.OPTIC))
	print(id," maximum errors (support, muzzle, eye) ",worst," lever ",lever," stroke ",travel)
	_check(worst.x<.001 and worst.y<.0002 and worst.z<.0002,id+" ADS")
	_check(lever<.001 and travel>.042,id+" moving bolt")
	hero.shoulder(1.)
	if id in ["sniper","shotgun"]:
		hero.rapid_fire=true
		hero.pose("shoot",.5)
		_check(hero.bones.slide.is_equal_approx(hero.bones.weapon),id+" special burst")
		hero.rapid_fire=false
	hero.magazine(true,.0)
	hero.pose("reload",.45)
	var palm:=hero._m._mag_pivot()+hero._m._mag_grip().origin
	_check((hero.bones.magazine*palm).distance_to(hero.point("hand_l"))<.0002,id+" mag in palm")
	_check((hero.bones.weapon*palm).distance_to(hero.point("hand_l"))>.3,id+" box clears well")
	hero.pose("reload",1.)
	_check(hero.bones.slide.is_equal_approx(hero.bones.weapon) and hero.bones.magazine.is_equal_approx(hero.bones.weapon),id+" reseat")
	# A reload interrupted by a dodge remains attached on both sides of
	# the transition, then the empty-chamber cycle must reach its stop.
	hero.magazine(true,.45)
	hero.pose("dodge",.27)
	_check((hero.bones.magazine*palm).distance_to(hero.point("hand_l"))<.0002,id+" mag retained")
	hero.blend_step(1./60.)
	hero.pose("reload",.45)
	_check((hero.bones.magazine*palm).distance_to(hero.point("hand_l"))<.0002,id+" mag reacquired")
	hero.pose("reload",.88 if id in ["sniper","shotgun"] else .817)
	var action:Transform3D=hero.bones.weapon.inverse()*hero.bones.slide
	_check(action.origin.z>.036,id+" reload action")
	if id=="sniper":
		_check((hero.bones.slide*Sight.KNOB).distance_to(hero.point("hand_r"))<.001,id+" reload lever")
	elif id=="shotgun":
		_check((hero.bones.slide*Vector3(.0,.018,-.245)).distance_to(hero.point("hand_l"))<.001,id+" reload pump")
	hero.magazine(false,.0)

func _studio()->void:
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("243442")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d0deeb")
	env.ambient_light_energy=.56
	camera.environment=env
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	root.add_child(camera)
	for i in 2:
		var light:=DirectionalLight3D.new()
		light.light_color=Color("ffebdb") if i==0 else Color("bedfff")
		light.light_energy=.98 if i==0 else .72
		light.rotation_degrees=Vector3(-44.,48.,.0) if i==0 else Vector3(-24.,-133.,.0)
		root.add_child(light)

func _frame(stem:String,center:Vector3,eye:Vector3,height:float)->void:
	var aim:Vector3=hero.bones.weapon*center
	camera.size=height
	camera.look_at_from_position(aim+hero.bones.weapon.basis*eye,aim,Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	_check(image.save_png(folder+"/"+stem+".png")==OK,stem+" capture")

func _photos(id:String)->void:
	hero.weapon(id)
	hero.pose("aim",.0)
	var front:=Sight.tip(id).z
	var length:=.269-front
	hero._art.visible=false
	hero.face.visible=false
	await _frame(id+"-profile",Vector3(.0,.0 if id=="smg" else .026,(front+.269)*.5),Vector3(3.,.34,-.59),length*.62)
	hero._art.visible=true
	hero.face.visible=true
	await _frame(id+"-aim",Vector3(.0,.031,front*.23),Vector3(2.33,.38,-2.05),.74)
	hero.pose("shoot",.49 if id in ["sniper","shotgun"] else .104)
	await _frame(id+"-cycle",Vector3(.0,.04,-.067),Vector3(2.5,.74,-.68),.395)
	hero.magazine(true,.0)
	hero.pose("reload",.305)
	await _frame(id+"-reload",Vector3(.0,-.01,-.07),Vector3(2.,.17,-1.8),.55)
	hero.magazine(false,.0)
	if id=="lmg" or id=="shotgun":
		hero.pose("aim",.0)
		await _frame(id+"-left",Vector3(.0,.041,-.124),Vector3(-2.7,.89,-.96),.446)
	if id=="sniper":
		hero.pose("aim",.0)
		await _frame("sniper-objective",Vector3(.0,.112,-.207),Vector3(.85,.77,-2.9),.317)

func _run()->void:
	root.add_child(hero)
	for id:String in ITEMS:
		var low:=_inspect(id,0)
		var high:=_inspect(id,2)
		print(id," triangles ",high," / ",low)
		_check(low<high*.55,id+" low-detail budget")
		_motion(id)
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		_studio()
		for id:String in ITEMS:
			if args.size()==1 or id in args:await _photos(id)
	else:camera.free()
	hero.free()
	print("Weapon art ",checks," checks ",errors," failures")
	quit(int(errors>0))
