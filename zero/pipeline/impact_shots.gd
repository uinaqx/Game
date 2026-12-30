## Posed action stills using the game rigs, scenery and VFX. These are selected
## moments on preset cameras for art review, not captured player input.
## godot --path game --resolution 1920x1080 --script ../pipeline/impact_shots.gd -- /path/to/images
## Append a comma-separated list of shot indices 1..7 to select frames.
extends SceneTree

const Stage=preload("res://world/location.gd")
const Body=preload("res://cast/operator.gd")
const Effects=preload("res://combat/impact.gd")
const HERO:=Color("ffe0a8")
const FOE:=Color("f27659")
const COUNTER:=Color("87ded0")
const LABELS:=["01-转运仓","02-冷藏区","03-格挡","04-短点射","05-偏离","06-重斩","07-侧闪"]
const DECK:=[1,7,5,7,1,3,9]

var room:Node3D
var scenery:Stage
var fx:Effects
var cam:Camera3D
var hero:Dictionary
var foe:Dictionary
var output:String

func _initialize()->void:
	begin.call_deferred()

func _cast(id:int,role:String,weapon:String)->Dictionary:
	var rig:=Body.new()
	room.add_child(rig)
	rig.setup(role,2)
	rig.weapon(weapon)
	fx.bind_actor(id,rig)
	return {"uid":id,"hp":100.,"pos":Vector3.ZERO,"action":"idle","hand":weapon,
		"actor":rig,"warning":"","yaw":.0}

func _init_scene(index:int)->void:
	room=Node3D.new()
	root.add_child(room)
	cam=Camera3D.new()
	room.add_child(cam)
	cam.current=true
	scenery=Stage.new()
	room.add_child(scenery)
	scenery.setup(DECK[index],2)
	cam.environment=scenery.environment()
	fx=Effects.new()
	room.add_child(fx)
	fx.setup(2,false)
	fx.survey(scenery.plan,scenery)
	hero=_cast(0,"hero",["knife","rifle","knife","rifle","knife","knife","rifle"][index])
	foe=_cast(1,["guard","guard","chief","guard","guard","heavy","heavy"][index],
		["rifle","rifle","knife","rifle","rifle","knife","rifle"][index])
	fx.mark(hero,[foe])

func _pose(who:Dictionary,pos:Vector3,yaw:float,action:String,phase:float,pitch:float=.0)->void:
	who.pos=pos
	who.action=action
	who.actor.position=pos
	who.actor.rotation.y=yaw
	who.yaw=yaw
	who.actor.pose(action,phase,1.,pitch)

func _lens(pos:Vector3,tgt:Vector3,fov:float,tilt:float=.0)->void:
	cam.fov=fov
	cam.look_at_from_position(pos,tgt,Vector3.UP)
	cam.rotate_object_local(Vector3.FORWARD,tilt)
	scenery.seek(1.53)

func _survey(inner:bool)->void:
	_lens(Vector3(1.43,1.81,3.14),Vector3(1.49,1.28,-4.81),50.)
	_pose(hero,Vector3(.81,0.,1.25),-.13,"aim" if inner else "guard",.57)
	_pose(foe,Vector3(1.89,0.,-4.72),PI+.15,"aim" if inner else "hesitate",.41)
	if inner:
		foe.merge({"aim":hero.pos,"reach":13.91,"radius":.44,"wind":.78,"locked":true,
			"warning":"red","pattern":"shot"},true)
	fx.tick(.016)

func _deflect()->void:
	var focus:=Vector3(.0,.0,-7.72)
	_lens(focus+Vector3(-.09,1.31,2.34),focus+Vector3(.075,1.4,.16),36.,-.046)
	for i in 15:
		_pose(hero,focus+Vector3.LEFT*.68,-PI/2,"parry",float(i)/175.)
		_pose(foe,focus+Vector3(.829,0.,.34),PI/2,"slash",float(i)/43.)
		fx.tick(1./120.)
	var blades:=Geometry3D.get_closest_points_between_segments(
		hero.actor.point("hand_r"),hero.actor.point("blade"),
		foe.actor.point("hand_r"),foe.actor.point("blade"))
	print("Gap between blocking edges ",blades[0].distance_to(blades[1])," m")
	var catch:=blades[0].lerp(blades[1],.5)
	fx.fx("parry",catch,foe.actor.point("chest"),COUNTER)
	fx.tick(.0)
	fx.tick(.056)

func _fire()->void:
	var focus:=Vector3(.0,.0,-10.51)
	_lens(focus+Vector3(.77,1.36,1.66),focus+Vector3(.0,1.38,.0),34.,.056)
	_pose(hero,focus+Vector3.LEFT*.54,-PI/2,"shoot",.026)
	_pose(foe,Vector3(-6.52,.0,-2.7),2.15,"run",.08)
	var muzzle:Vector3=hero.actor.point("muzzle")
	fx.fx("shot",muzzle,muzzle+Vector3(5.14,.04,0),HERO)
	fx.tick(.0)
	fx.tick(.012)

func _miss()->void:
	var point:=Vector3(.83,.04,1.86)
	var from:=Vector3(1.45,.0,-3.73)
	var d:=point-from
	_lens(Vector3(.17,.91,4.51),Vector3(.55,.86,-.51),46.,-.051)
	_pose(hero,Vector3(-.76,0.,1.06),-.51,"run",.213)
	_pose(foe,from,atan2(-d.x,-d.z),"shoot",.034,-.225)
	var barrel:Vector3=foe.actor.point("muzzle")
	fx.fx("metal",point,barrel,Color("ffbc60"))
	fx.fx("shot",barrel,point,FOE)
	fx.tick(.0)
	fx.tick(.032)

func _heavy()->void:
	var focus:=Vector3(.2,0.,-9.04)
	_lens(focus+Vector3(-1.26,1.84,1.97),focus+Vector3(.0,1.22,.0),41.,.084)
	for i in 20:
		_pose(hero,focus+Vector3.LEFT*.695,-PI/2,"heavy",float(i)/42.)
		_pose(foe,focus+Vector3.RIGHT*.63,PI/2,"guard",.86)
		fx.tick(1./60.)

func _evade()->void:
	var target:=Vector3(.32,.0,-3.43)
	var enemy:=Vector3(.0,.0,-10.68)
	_lens(Vector3(.45,1.1,.14),Vector3(.04,.83,-4.1),44.,.085)
	_pose(hero,target+Vector3.LEFT*1.41,-.32,"dodge",.42,.12)
	_pose(foe,enemy,PI,"guard",.79)
	foe.merge({"aim":target,"reach":9.12,"radius":.97,"wind":.91,"locked":true,
		"warning":"red","pattern":"charge"},true)
	fx.fx("dodge",target+Vector3.LEFT*.49,hero.pos,COUNTER)
	fx.fx("perfect",hero.pos,hero.pos,COUNTER)
	fx.tick(.0)
	fx.tick(.099)

func begin()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Specify stills output directory")
		quit(1)
		return
	output=args[0].simplify_path()
	DirAccess.make_dir_recursive_absolute(output)
	root.msaa_3d=Viewport.MSAA_4X
	var picks:=args[1].split(",",false) if args.size()>1 else PackedStringArray()
	var issues:=0
	for index in LABELS.size():
		if not picks.is_empty() and str(index+1) not in picks:continue
		_init_scene(index)
		match index:
			0,1:_survey(index==1)
			2:_deflect()
			3:_fire()
			4:_miss()
			5:_heavy()
			6:_evade()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var file:=output.path_join(LABELS[index]+".jpg")
		var status:=root.get_texture().get_image().save_jpg(file,.964)
		print(file," ",error_string(status))
		if status!=OK:issues+=1
		room.free()
	quit(1 if issues else 0)
